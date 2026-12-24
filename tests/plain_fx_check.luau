--[[
	EFFECTS WITHOUT OUR OWN PICTURES AND MESHES: what a player sees where Roblox doesn't give the
	client editable memory (seen in a real play-test: "vfx dont work, it's just blocks"):
	  - every picture name the effect code asks for has a stand-in made of what ships with Roblox
	    (client/FxShipped), and only files that are really in the client are named
	  - every move there is, cast and landed: something of light is drawn, no lit (Neon) block, no
	    plain cube, and the caps hold
	    (a summoned figure is built like the players: its own blocks are its body)
	  - a basic hit, a kill, a dash and a shot by every kind of staff the same
	Run: lune run tests/plain_fx_check [part/of]       (e.g. 1/4: every fourth move)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local blocks = require("./block_look")
local V = roblox.Vector3.new
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local h = H.new({ tier = "base", step = 1 / 30, noImages = true })
local Shipped, Sprites, A = h.optional("FxShipped"), h.FxSprites, h.Abilities
check(Shipped ~= nil, "client/FxShipped loads")

-- 1. names
local IN_CLIENT = {}
for _, n in { "common_alpha.dds", "explosion_alpha.dds", "explosion_color.dds", "explosion01_core_main.dds", "explosion01_implosion_main.dds", "explosion01_shockwave_main.dds", "explosion01_smoke_main.dds", "fire_main.dds", "fire_sparks_main.dds", "forcefield_glow_main.dds", "forcefield_vortex_main.dds", "smoke_main.dds", "sparkles_main.dds", "SquareParticle.png" } do
	IN_CLIENT["rbxasset://textures/particles/" .. n] = true
end
local unknown = {}
for name, id in Shipped.TEX do
	if not IN_CLIENT[id] then
		table.insert(unknown, name .. " = " .. id)
	end
end
check(#unknown == 0, "only textures every Roblox client has", table.concat(unknown, ", "))
local none, asked = {}, 0
for _, file in fs.readDir("src/client") do
	if string.match(file, "%.luau$") then
		local src = fs.readFile("src/client/" .. file)
		for _, pat in { "%.emit%(\"([%w_]+)\"", "%.plane%(\"([%w_]+)\"", "%.burst%(\"([%w_]+)\"", "spr%(\"([%w_]+)\"", "pics%(\"([%w_]+)\"", "picture%(\"([%w_]+)\"" } do
			for name in string.gmatch(src, pat) do
				if not (file == "FxTextures.luau") then
					asked += 1
					if not Sprites.can(name) and not Sprites.can(name, "plane") then
						none[file .. " " .. name] = true
					end
				end
			end
		end
	end
end
local list = {}
for k in none do
	table.insert(list, k)
end
check(asked > 100 and #list == 0, "every picture asked for has a stand-in", table.concat(list, ", "))

-- 2. every move
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = h.onError
local me = h.rig("plain_katana", V(0, 3, 5), 2)
h.casterModel = me
local own: { [any]: boolean } = {}
local function theirs(d: any): boolean
	local m = d:FindFirstAncestorOfClass("Model")
	return m ~= nil and m == h.unwrap(me)
end
local lit, cubes, dark, over = {}, {}, {}, {}
local function look(name: string)
	for _, b in blocks(h.workspace, function(d)
		return theirs(d) or own[d]
	end) do
		(if b.kind == "lit" then lit else cubes)[name] = b.text
	end
	local c = Shipped.counts()
	local caps = Shipped.CAPS.base
	if c.emitters > caps.emitters or c.beams > caps.beams then
		over[name] = c.emitters .. " emitters, " .. c.beams .. " beams"
	end
end
for _, d in h.workspace:GetDescendants() do
	own[d] = true
end
local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local at, to = V(0, 3, 5), V(0, 3, -7)
local part, of = string.match(process.args[1] or "", "(%d+)/(%d+)")
local moves = 0
local made = { emitters = 0, beams = 0 }
h.onEmit = function(_, n)
	made.emitters += n or 1
end
for i, ab in A.list do
	if not ab.play and ab.shape and (not of or i % tonumber(of) == tonumber(part) - 1) then
		moves += 1
		local class = if ab.class == "any" then "fighter" else ab.class
		local d = {
			fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class,
			player = 1, rank = 4, at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 1), to = P(to),
			targets = { P(to), P(to + V(5, 0, 2)) }, healed = { P(at) }, cast = 0.3, grade = 0,
		}
		local e0, j0 = made.emitters, Shipped.drawn
		local t0 = h.now()
		pcall(function()
			d.fx = "abilityCast"
			h.SkillFx.cast(d)
		end)
		h.advance(t0 + 0.2)
		look(ab.id)
		h.advance(t0 + 0.32)
		d.fx = "ability"
		local ok, err = pcall(h.SkillFx.play, d)
		if not ok then
			table.insert(errors, ab.id .. ": " .. tostring(err))
		end
		for _, t in { 0.08, 0.2, 0.45 } do
			h.advance(t0 + 0.32 + t)
			look(ab.id)
		end
		if made.emitters - e0 + Shipped.drawn - j0 < 3 then
			dark[ab.id] = tostring(made.emitters - e0 + Shipped.drawn - j0)
		end
		h.advance(t0 + 2.4)
		h.reset()
	end
end
local function say(t: any): string
	local l, n = {}, 0
	for k, v in t do
		n += 1
		if n <= 14 then
			table.insert(l, k .. ": " .. v)
		end
	end
	return n .. ": " .. table.concat(l, "; ")
end
check(moves > 20, "the moves are cast", moves)
check(#errors == 0, "nothing fails", #errors .. ": " .. tostring(errors[1]))
check(next(dark) == nil, "every move draws light", say(dark))
check(next(lit) == nil, "no move shows a lit block", say(lit))
check(next(cubes) == nil, "no move shows a plain cube", say(cubes))
check(next(over) == nil, "the caps hold", say(over))

-- 3. ordinary blows, dashes, staff shots
lit, cubes = {}, {}
local F = h.CombatFx
local t0 = h.now()
for _, el in { "physical", "fire", "frost", "lightning", "earth", "holy", "void", "venom", "wind", "water", "life", "mana", "sound" } do
	for w = 0, 3 do
		pcall(F.impact, V(0, 3, 0), { element = el, weight = w, dir = V(0, 0, -1), me = true, floor = 0 })
		h.advance(h.now() + 0.1)
		look("hit " .. el .. " " .. w)
		h.advance(h.now() + 0.9)
	end
	pcall(F.decal, V(0, 0, 0), el, 4, 1)
	h.advance(h.now() + 0.2)
	look("mark " .. el)
	h.advance(h.now() + 1.5)
end
check(next(lit) == nil and next(cubes) == nil, "no ordinary blow shows a block", say(lit) .. " / " .. say(cubes))
lit, cubes = {}, {}
local MB = h.optional("MageBeamFx")
local Specs = require("./loader").require(h.shared.Hunter.MageBeams)
local specs = {}
for fam in Specs.FAMILY do
	table.insert(specs, Specs.spec(fam, 5, "none"))
end
for el in Specs.ELEMENT do
	table.insert(specs, Specs.spec("staff", 4, el))
end
for _, spec in specs do
	local root = roblox.Instance.new("Folder")
	root.Parent = h.workspace
	pcall(MB.draw, h.wrap(root), V(0, 4, 5), V(0, 3, -18), spec, 2)
	h.advance(h.now() + 0.05)
	look("shot " .. tostring(spec.pattern))
	h.advance(h.now() + 0.8)
	root:Destroy()
end
check(next(lit) == nil and next(cubes) == nil, "no staff's shot shows a block", say(lit) .. " / " .. say(cubes))
print(failed == 0 and "\nplain effects: all good" or ("\nplain effects: " .. failed .. " failed"))
process.exit(if failed == 0 then 0 else 1)
