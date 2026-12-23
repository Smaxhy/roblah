--[[
	MAGE BEAMS (the play-test: "higher rank mage weapons need different beams, not all the same"):
		lune run tests/mage_beams_check
	  - the data (Hunter/MageBeams): every caster family (class mage or healer in Hunter/Weapons) has
	    a row; every pattern a family names is one the client draws; a spec carries no function
	  - by family: no two families look the same at any rank
	  - by rank: for every family the S-rank beam differs from the E-rank one in pattern, and is
	    thicker with more layers; the width and layers never drop from one rank to the next
	  - by element and enchant: the same weapon in two elements gives two different beams; an
	    enchant changes the colour
	  - drawn (client/MageBeamFx on @lune/roblox instances): every family at every rank draws
	    parts with no error, under MageBeamFx.MAX_PARTS; an S-rank beam is made of more parts than
	    an E-rank one and its widest piece is wider; two families' beams differ in what they are
	    made of; a lower quality draws fewer parts; Neon stays thin
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local Loader = require("./loader")

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local h = H.new({ tier = "high", step = 1 / 30 })
local MageBeams = Loader.require(h.shared.Hunter.MageBeams)
local Weapons = Loader.require(h.shared.Hunter.Weapons)
local Fx = h.optional("MageBeamFx")
check(Fx ~= nil, "client/MageBeamFx loads")
if not Fx then
	process.exit(1)
end

-- ── the data ──
local casters, missing = {}, {}
for fam, F in Weapons.FAMILIES do
	if F.class == "mage" or F.class == "healer" then
		table.insert(casters, fam)
		if not MageBeams.FAMILY[fam] then
			table.insert(missing, fam)
		end
	end
end
table.sort(casters)
check(#casters >= 20 and #missing == 0, string.format("every caster family (%d) has a beam of its own", #casters), table.concat(missing, ", "))
local badPattern = {}
for fam, F in MageBeams.FAMILY do
	for _, k in { "low", "mid", "high" } do
		if not Fx.PATTERN[F[k]] then
			table.insert(badPattern, fam .. "." .. k .. " = " .. tostring(F[k]))
		end
	end
	if F.low == F.high or F.low == F.mid or F.mid == F.high then
		table.insert(badPattern, fam .. " repeats a pattern")
	end
end
check(#badPattern == 0, "every pattern named is one the client draws, and a family's three are different", table.concat(badPattern, ", "))
local function plain(t): boolean
	for _, v in t do
		if type(v) == "function" or (type(v) == "table" and not plain(v)) then
			return false
		end
	end
	return true
end
check(plain(MageBeams.spec("staff", 6, "fire", { heavy = true })), "a spec is plain data (no functions)")

-- ── by family ──
local same = {}
for g = 1, 6 do
	local seen = {}
	for _, fam in casters do
		local S = MageBeams.spec(fam, g, "none")
		local key = S.pattern .. "/" .. S.head .. "/" .. S.strands
		if seen[key] then
			table.insert(same, string.format("%s = %s at rank %d", fam, seen[key], g))
		end
		seen[key] = fam
	end
end
check(#same == 0, "no two families look the same at any rank (pattern, head and strands)", table.concat(same, "; ", 1, math.min(5, #same)))
-- ── by rank ──
local flat = {}
for _, fam in casters do
	local e, s = MageBeams.spec(fam, 1, "none"), MageBeams.spec(fam, 6, "none")
	if e.pattern == s.pattern or not (s.width > e.width * 2) or not (s.layers > e.layers) or e.key == s.key then
		table.insert(flat, fam)
	end
	for g = 2, 6 do
		local a, b = MageBeams.spec(fam, g - 1, "none"), MageBeams.spec(fam, g, "none")
		if b.width < a.width or b.layers < a.layers or b.pieces < a.pieces then
			table.insert(flat, fam .. " drops at " .. g)
		end
	end
end
check(#flat == 0, "for every family the S-rank beam has another pattern than the E-rank one, over twice the width, more layers; nothing drops rank to rank", table.concat(flat, ", "))
-- ── by element and enchant ──
do
	local seen, dup = {}, {}
	for el in MageBeams.ELEMENT do
		if el ~= "arcane" then
			local S = MageBeams.spec("staff", 4, el)
			local key = S.sheath .. "/" .. S.accent .. "/" .. table.concat(S.color, ",")
			if seen[key] then
				table.insert(dup, el .. " = " .. seen[key])
			end
			seen[key] = el
		end
	end
	check(#dup == 0, "the same weapon in two elements gives two different beams (colour, sheath, accent)", table.concat(dup, ", "))
	local a, b = MageBeams.spec("wand", 4, "fire"), MageBeams.spec("wand", 4, "fire", { enchant = { 120, 60, 255 } })
	check(a.key ~= b.key and b.enchanted, "an enchant changes the beam's colour")
	local hv = MageBeams.spec("wand", 4, "fire", { heavy = true })
	check(hv.width > a.width and hv.layers > a.layers, "a heavy cast is thicker with one more layer")
end

-- ── drawn ──
local V = roblox.Vector3.new
local A, B = V(0, 4, 10), V(2, 5, -30)
local function drawn(fam: string, g: number, el: string, q: number?): (number, number, string, string?)
	h.reset()
	local err = nil
	h.onError = function(e)
		err = tostring(e)
	end
	local before = #h.fxRoot:GetChildren()
	local ok, n = pcall(Fx.draw, h.wrap(h.fxRoot), A, B, MageBeams.spec(fam, g, el), q)
	if not ok then
		return 0, 0, "", tostring(n)
	end
	local widest, names, neon = 0, {}, nil
	for _, p in h.fxRoot:GetChildren() do
		if p:IsA("BasePart") and string.sub(p.Name, 1, 5) == "Spell" then
			local a, c = math.max(p.Size.X, p.Size.Y, p.Size.Z), math.min(p.Size.X, p.Size.Y, p.Size.Z)
			local mid = p.Size.X + p.Size.Y + p.Size.Z - a - c
			if p.Name == "SpellTrace" then
				widest = math.max(widest, mid)
			end
			names[p.Name .. ":" .. p.Shape.Name] = (names[p.Name .. ":" .. p.Shape.Name] or 0) + 1
			if p.Material == roblox.Enum.Material.Neon and mid > 1.2 and a * mid > 24 then
				neon = string.format("%s %s", p.Name, tostring(p.Size))
			end
		end
	end
	local list = {}
	for k, v in names do
		table.insert(list, k .. "x" .. v)
	end
	table.sort(list)
	local _ = before
	return n, widest, table.concat(list, " "), err or neon
end
-- (a hoop or a head drawn as a picture is no part: every shape is counted in its solid pieces, and
-- drawn once more below as a player's machine draws it)
Fx.pictures = false
local errs, over, notMore, sigs = {}, {}, {}, {}
local sumE, sumS = 0, 0
for _, fam in casters do
	local nE, wE = 0, 0
	for g = 1, 6 do
		local n, w, sig, err = drawn(fam, g, if g % 2 == 0 then "fire" else "frost")
		if err or n == 0 then
			table.insert(errs, string.format("%s rank %d: %s", fam, g, tostring(err or "nothing drawn")))
		end
		if n > Fx.MAX_PARTS then
			table.insert(over, fam .. " " .. n)
		end
		if g == 1 then
			nE, wE = n, w
		elseif g == 6 then
			sumE += nE
			sumS += n
			if not (n >= nE and w > wE) then
				table.insert(notMore, string.format("%s: %d parts %.2f wide at E, %d parts %.2f wide at S", fam, nE, wE, n, w))
			end
			sigs[fam] = sig
		end
	end
end
check(#errs == 0, "every family draws its beam at every rank with no error, and Neon stays thin", table.concat(errs, "; ", 1, math.min(4, #errs)))
check(#over == 0, string.format("no beam is more than %d parts", Fx.MAX_PARTS), table.concat(over, ", "))
check(#notMore == 0 and sumS > sumE * 1.4, string.format("an S-rank beam's widest line is wider than an E-rank one's and it never has fewer parts (all families: %d parts at E, %d at S)", sumE, sumS), table.concat(notMore, "; ", 1, math.min(4, #notMore)))
do
	local kinds = {}
	local n = 0
	for _, sig in sigs do
		if not kinds[sig] then
			kinds[sig] = true
			n += 1
		end
	end
	check(n >= math.floor(#casters * 0.6), string.format("the families' S-rank beams are made differently (%d different makes over %d families)", n, #casters))
	local lo = drawn("staff", 6, "fire", 0)
	local hi = drawn("staff", 6, "fire", 2)
	check(lo > 0 and lo < hi, string.format("a lower quality draws fewer parts (low %d, high %d)", lo, hi))
end
Fx.pictures = true
local bare = {}
for _, fam in casters do
	local n, _, _, err = drawn(fam, 6, "fire")
	if err or n == 0 then
		table.insert(bare, fam .. ": " .. tostring(err or "nothing drawn"))
	end
end
check(#bare == 0, "with pictures on, every family still draws its beam with no error", table.concat(bare, "; ", 1, math.min(4, #bare)))
h.advance(h.now() + 2)
local left = 0
for _, p in h.fxRoot:GetChildren() do
	if string.sub(p.Name, 1, 5) == "Spell" then
		left += 1
	end
end
check(left == 0, "a beam is gone a moment after it's drawn", left)

print(if fails == 0 then "\nmage_beams_check: all passed" else "\nmage_beams_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
