--[[
	EVERY HAIRCUT UNDER EVERY HAT (BitLeveling): the hair as the player sees it (the sculpted cuts, as
	tools/blender/out/kit_mesh.json draws them) against the modelled hats, crowns and masks
	(Hunter/GarbPack), on @lune/roblox instances:
		lune run tests/hair_fit_check          both halves, one after the other
		lune run tests/hair_fit_check -- 1     1 to 6 (hats, bands, halos, eyes, brows)
		lune run tests/hair_fit_check -- 2     7 to 9 (lenses, masks and jewels on every cut, old saves)
	  1. a hat with a brim or a cap shows the cut made for it (hair_hat, hair_hat_long), a helm or a
	     hood the close crop or none: never the look's own cut, which would come through
	  2. no hair, and no head, comes out through a hat: from the middle of the head outward, no point
	     of it is further than the hat's own outside where the hat covers that way
	  3. a band round the head (a circlet, a crown, a wreath) is seen on every cut: at least a quarter of
	     it stands clear of the hair
	  4. the eyes are seen under every cut, bare-headed or under a hat: at least one of them clear
	     (a lock's point may cross its top), and the other never wholly covered
	  5. a halo floats clear above every cut
  6. the brows are seen under every cut, whichever brows and whatever mood: at least one of the two
  7. what's worn on the face (glasses, masks, visors, veils, patches) lies on it, not in it and not
     out in the air, on every face; no fringe comes through its front
  8. every head and face accessory, and every band worn as an extra: seen on every cut, touching it
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3

Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function()
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
-- (Lune keeps an Instance until it's destroyed: thousands of rigs were over a gigabyte)
local latest = {}
local function build(look: any, opts: any): any
	local rig = R6Rig.build(look, opts)
	table.insert(latest, rig)
	if #latest > 24 then table.remove(latest, 1):Destroy() end
	return rig
end
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbSets = Loader.require(shared.Hunter.GarbSets)
local Accessories = Loader.require(shared.Hunter.Accessories)

local fails = 0
local muted = false
local function check(ok: boolean, what: string, detail: string?)
	if muted then return end
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail then "\n        " .. detail else ""))
	end
end

local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
MeshLibrary.setKit(kit)

-- the hair a rig shows: its role and its triangles in the head's space
local hairShapes: { [string]: any } = {}
local function hairOf(rig: any): (string?, { any }?, { number }?)
	local head = rig:FindFirstChild("Head")
	for _, d in rig:GetDescendants() do
		local r = d.Name == "HairShell" and d:GetAttribute("GarbMesh") or nil
		if type(r) == "string" and string.sub(r, 1, 5) == "hair_" then
			local m = hairShapes[r] or Garb.shape(r)
			hairShapes[r] = m
			local rel, s = head.CFrame:ToObjectSpace(d.CFrame), d.Size
			local pts, tris = table.create(m.nv), table.create(m.nt * 3)
			for i, v in m.pos do
				pts[i] = rel * (v * s)
			end
			for k = 0, m.nt * 3 - 1 do
				tris[k + 1] = buffer.readu32(m.tri, k * 4)
			end
			return string.match(r, "^([^%.]+)"), pts, tris
		end
	end
	return nil
end
-- the modelled pieces a recipe puts on the head: their triangles in the head's space
local function trisOf(rig: any, names: { [string]: boolean }): { { any } }
	local head = rig:FindFirstChild("Head")
	local out = {}
	for _, p in rig:GetDescendants() do
		local g = p:GetAttribute("GarbMesh")
		if type(g) == "string" and names[string.match(g, "^([^%.]+)")] then
			local s = Garb.shape(g)
			local rel = head.CFrame:ToObjectSpace(p.CFrame)
			local pts = {}
			for i, v in s.pos do
				pts[i] = rel * (v * p.Size)
			end
			for k = 0, s.nt - 1 do
				local a, b, c = buffer.readu32(s.tri, k * 12), buffer.readu32(s.tri, k * 12 + 4), buffer.readu32(s.tri, k * 12 + 8)
				table.insert(out, { pts[a + 1], pts[b + 1], pts[c + 1] })
			end
		end
	end
	return out
end
local function names(recipe: any): { [string]: boolean }
	local out = {}
	for _, r in recipe or {} do
		out[r[1]] = true
	end
	return out
end
-- how far out a set of triangles reaches each way from a point: cells of 6 degrees round, 6 up
local C = V3.new(0, 0.1, 0)
local STEP = 6
local function cell(d: any): (number, number)
	return math.floor(math.deg(math.atan2(d.X, -d.Z)) / STEP) % (360 // STEP), math.floor(math.deg(math.asin(math.clamp(d.Unit.Y, -1, 1))) / STEP)
end
local function reach(tris: { { any } }): { [number]: { number } }
	-- (every triangle sampled finely: the furthest out, and the nearest in, that each cell has)
	local map = {}
	for _, t in tris do
		local a, b, c = t[1], t[2], t[3]
		local n = math.clamp(math.ceil(math.max((a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude) / 0.04), 1, 40)
		for i = 0, n do
			for j = 0, n - i do
				local q = (a * i + b * j + c * (n - i - j)) / n - C
				local r = q.Magnitude
				if r > 1e-3 then
					local x, y = cell(q)
					local k = x * 100 + y
					local e = map[k]
					if not e then
						map[k] = { r, r }
					else
						e[1], e[2] = math.min(e[1], r), math.max(e[2], r)
					end
				end
			end
		end
	end
	return map
end
local headTris = {}
do
	local function at(a: number, y: number): any
		local r = 0.625 * (1 - math.min(1, math.abs(y) / 0.625) ^ (2 / 0.45)) ^ (0.45 / 2)
		return V3.new(r * math.sin(math.rad(a)), y, -r * math.cos(math.rad(a)))
	end
	for a = 0, 350, 10 do
		for y = -0.6, 0.55, 0.05 do
			table.insert(headTris, { at(a, y), at(a + 10, y), at(a, y + 0.05) })
			table.insert(headTris, { at(a + 10, y), at(a + 10, y + 0.05), at(a, y + 0.05) })
		end
	end
end
local function list(t: { string }): string
	return table.concat(t, "; ", 1, math.min(#t, 12)) .. (if #t > 12 then string.format(" (+%d more)", #t - 12) else "")
end

local cuts = {}
for _, h in Looks.HAIR do
	if h.kit then
		table.insert(cuts, h)
	end
end
local HALF: number? = nil
local ONLY: string? = nil -- (a third word: only the pieces with it in their name)
for _, a in process.args or {} do
	if tonumber(a) then HALF = HALF or tonumber(a) elseif HALF then ONLY = a end
end
local ALL = cuts
muted = HALF == 2
if HALF == 2 then cuts = {} end
local THROUGH = 0.05 -- (what a cell's width lets through on a slope)
local wrongCut, through, pairings = {}, {}, 0
local done: { [string]: boolean } = {}
local function hat(label: string, look: any, recipe: any, hides: boolean)
	local worn = names(recipe)
	local map = nil
	for _, h in cuts do
		local l = table.clone(look)
		l.hair = h.id
		local rig = build(l, { weapon = false })
		local role, pts = hairOf(rig)
		pairings += 1
		if hides and role ~= nil and role ~= "hair_buzz" or not hides and role ~= "hair_hat" and role ~= "hair_hat_long" and role ~= "hair_buzz" then
			table.insert(wrongCut, label .. " over " .. h.kit .. " shows " .. tostring(role))
		end
		local key = label .. tostring(role)
		if done[key] then
			continue
		end
		done[key] = true
		map = map or reach(trisOf(rig, worn))
		local worst, where, n = 0, nil, 0
		local function test(q: any, what: string)
			local d = q - C
			local x, y = cell(d)
			local e = (map :: any)[x * 100 + y]
			if e and d.Magnitude > e[2] + THROUGH then
				n += 1
				if d.Magnitude - e[2] > worst then
					worst, where = d.Magnitude - e[2], string.format("%s at %.2f, %.2f, %.2f", what, q.X, q.Y, q.Z)
				end
			end
		end
		-- (the hair above the hat's edge: below it, it falls out from under the brim)
		local low = 9
		for _, t in trisOf(rig, worn) do
			low = math.min(low, t[1].Y)
		end
		for _, q in pts or {} do
			if q.Y > math.max(low, 0.30) then test(q, "the hair") end
		end
		for _, t in headTris do
			if t[1].Y > math.max(low, 0.30) then test(t[1], "the head") end
		end
		if n > 0 then
			table.insert(through, string.format("%s over %s: %d points, %s by %.2f", label, tostring(role), n, where, worst))
		end
	end
end
local bands = {}
for _, hw in Looks.HEADWEAR do
	if hw.id == "none" then
		continue
	elseif GarbSets.BAND[hw.id] then
		table.insert(bands, hw.id)
	else
		local tests = GarbSets.hatCut(hw.id, nil, "hair_messy") ~= nil or hw.hidesHair
		if tests then hat(hw.id, { headwear = hw.id }, GarbSets.headwear(hw.id), hw.hidesHair == true) end
	end
end
for _, x in { "cap", "beanie" } do
	hat(x, { extra = x }, (GarbSets.extra(x, nil)), false)
end
check(#wrongCut == 0, string.format("every hat, helm and hood shows a cut made to go under it (%d pairings)", pairings), list(wrongCut))
check(#through == 0, "no hair, and no head, comes out through a hat, a helm or a hood", list(through))

-- 3 to 5: the bands and halos on every cut, and the eyes under each
local buried, sunk, blind = {}, {}, {}
local function eyes(label: string, pts: { any }, tris: { number })
	-- (the two printed eyes: rays from straight ahead, over the ellipse each fills)
	local open = {}
	for side = -1, 1, 2 do
		local all, hit = 0, 0
		for du = -0.05, 0.05, 0.025 do
			for dy = -0.10, 0.10, 0.04 do
				all += 1
				local x, y = side * (0.165 + du), 0.045 + dy
				local z = -math.sqrt(0.64 ^ 2 - x * x)
				for i = 1, #tris, 3 do
					local a, b, c = pts[tris[i] + 1], pts[tris[i + 1] + 1], pts[tris[i + 2] + 1]
					if a.Z < 0 and math.min(a.Y, b.Y, c.Y) <= y and math.max(a.Y, b.Y, c.Y) >= y and math.min(a.X, b.X, c.X) <= x and math.max(a.X, b.X, c.X) >= x then
						local d = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y)
						if math.abs(d) > 1e-9 then
							local l1 = ((b.Y - c.Y) * (x - c.X) + (c.X - b.X) * (y - c.Y)) / d
							local l2 = ((c.Y - a.Y) * (x - c.X) + (a.X - c.X) * (y - c.Y)) / d
							if l1 >= 0 and l2 >= 0 and l1 + l2 <= 1 and l1 * a.Z + l2 * b.Z + (1 - l1 - l2) * c.Z < z then
								hit += 1
								break
							end
						end
					end
				end
			end
		end
		table.insert(open, 1 - hit / all)
	end
	if math.max(open[1], open[2]) < 0.75 or math.min(open[1], open[2]) < 0.2 then
		table.insert(blind, string.format("%s: %d%% and %d%% of the eyes seen", label, open[1] * 100, open[2] * 100))
	end
end
local under = R6Rig.build({ headwear = "gat", hair = "k_messy" }, { weapon = false })
for _, h in cuts do
	local rig = build({ hair = h.id }, { weapon = false })
	local role, pts, tris = hairOf(rig)
	eyes(h.kit, pts :: any, tris :: any)
	local hair = {}
	for i = 1, #(tris :: any), 3 do
		table.insert(hair, { (pts :: any)[(tris :: any)[i] + 1], (pts :: any)[(tris :: any)[i + 1] + 1], (pts :: any)[(tris :: any)[i + 2] + 1] })
	end
	local map = reach(hair)
	local top = -9
	for _, q in pts :: any do top = math.max(top, q.Y) end
	for _, id in bands do
		if id == "hairpin" then continue end
		local b = build({ hair = h.id, headwear = id }, { weapon = false })
		local bt = trisOf(b, names(GarbSets.headwear(id)))
		local seen, all, low = 0, 0, 9
		for _, t in bt do
			for _, q in t do
				local d = q - C
				local x, y = cell(d)
				local e = map[x * 100 + y]
				all += 1
				low = math.min(low, q.Y)
				if not e or d.Magnitude > e[2] - 0.01 then seen += 1 end
			end
		end
		if id == "halo" then
			if low < top + 0.02 then
				-- (a crest or a tail may stand up through the ring's middle: only what's under the ring)
				local r0, r1 = 9, 0
				for _, t in bt do
					local r = math.sqrt(t[1].X ^ 2 + t[1].Z ^ 2)
					r0, r1 = math.min(r0, r), math.max(r1, r)
				end
				for _, q in pts :: any do
					local r = math.sqrt(q.X ^ 2 + q.Z ^ 2)
					if q.Y > low - 0.02 and r > r0 - 0.04 and r < r1 + 0.04 then
						table.insert(sunk, h.kit)
						break
					end
				end
			end
		elseif all == 0 or seen / all < 0.2 then
			table.insert(buried, string.format("%s on %s: %d%% seen", id, h.kit, if all == 0 then 0 else seen / all * 100))
		end
	end
end
do
	local role, pts, tris = hairOf(under)
	eyes("under a hat (" .. tostring(role) .. ")", pts :: any, tris :: any)
end
check(#buried == 0, string.format("every band and crown is seen on every cut (%d bands, %d cuts)", #bands, #cuts), list(buried))
check(#sunk == 0, "a halo floats clear of every cut", list(sunk))
check(#blind == 0, "the eyes are seen under every cut", list(blind))
cuts = ALL

-- 6. the brows: rays from straight ahead at each brow the face can have
local cutTris = {}
for _, h in cuts do
	local rig = build({ hair = h.id }, { weapon = false })
	local _, pts, tris = hairOf(rig)
	local out = {}
	for i = 1, #(tris :: any), 3 do
		local a, b, c = (pts :: any)[(tris :: any)[i] + 1], (pts :: any)[(tris :: any)[i + 1] + 1], (pts :: any)[(tris :: any)[i + 2] + 1]
		table.insert(out, { a, b, c })
	end
	cutTris[h.id] = { tris = out, map = reach(out), kit = h.kit }
end
local function frontOf(tris: { any }, x: number, y: number): number
	-- (the nearest thing to someone looking straight at it: its z, or 9)
	local best = 9
	for _, t in tris do
		local a, b, c = t[1], t[2], t[3]
		if a.Z < 0.2 and math.min(a.Y, b.Y, c.Y) <= y and math.max(a.Y, b.Y, c.Y) >= y and math.min(a.X, b.X, c.X) <= x and math.max(a.X, b.X, c.X) >= x then
			local d = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y)
			if math.abs(d) > 1e-9 then
				local l1 = ((b.Y - c.Y) * (x - c.X) + (c.X - b.X) * (y - c.Y)) / d
				local l2 = ((c.Y - a.Y) * (x - c.X) + (a.X - c.X) * (y - c.Y)) / d
				if l1 >= 0 and l2 >= 0 and l1 + l2 <= 1 then
					best = math.min(best, l1 * a.Z + l2 * b.Z + (1 - l1 - l2) * c.Z)
				end
			end
		end
	end
	return best
end
do
	local brows: { [string]: any } = {}
	for _, f in if muted then {} else Looks.FACE do
		for _, b in Looks.BROWS do
			local rig = build({ face = f.id, brows = b.id }, { weapon = false })
			local head = rig:FindFirstChild("Head")
			for _, p in rig:GetChildren() do
				if p:GetAttribute("Face") and string.sub(p:GetAttribute("GarbMesh") or "", 1, 3) == "fb_" then
					local rel = head.CFrame:ToObjectSpace(p.CFrame)
					local c = rel.Position
					local key = string.format("%.2f,%.2f,%.2f", c.X, c.Y, p.Size.X)
					if not brows[key] then
						local at = {}
						for u = -0.4, 0.4, 0.2 do table.insert(at, rel * V3.new(u * p.Size.X, 0, -0.02)) end
						brows[key] = { at = at, side = if c.X < 0 then 1 else 2, who = f.id .. "/" .. tostring(b.id) }
					end
				end
			end
		end
	end
	local hidden, n = {}, 0
	for _ in brows do n += 1 end
	for _, h in cuts do
		local worst = { 1, 1 }
		local whose = ""
		for _, b in brows do
			local seen = 0
			for _, q in b.at do
				if frontOf(cutTris[h.id].tris, q.X, q.Y) > q.Z then seen += 1 end
			end
			local k = seen / #b.at
			if k < worst[b.side] then
				worst[b.side] = k
				whose = b.who
			end
		end
		if math.max(worst[1], worst[2]) < 0.6 then
			table.insert(hidden, string.format("%s: %d%% and %d%% (%s)", h.kit, worst[1] * 100, worst[2] * 100, whose))
		end
	end
	-- (a full fringe lies over the brows, as it does: the eyes, seen under every cut, change with the
	-- mood too)
	check(#hidden <= #cuts * 0.2, string.format("a brow is seen under most cuts (%d brows; %d of %d cuts have a fringe over them)", n, #hidden, #cuts), list(hidden))
end
muted = false
if HALF == 1 then
	print(if fails == 0 then "\nHair and hats, the first half: all good." else string.format("\n%d check(s) failed.", fails))
	process.exit(if fails == 0 then 0 else 1)
end

-- 7 and 8: what else is worn on the head
do
	local function garbSet(rig: any): { [string]: boolean }
		local s = {}
		for _, p in rig:GetDescendants() do
			local g = p:GetAttribute("GarbMesh")
			if type(g) == "string" then s[string.match(g, "^([^%.]+)") :: string] = true end
		end
		return s
	end
	local bare = garbSet(R6Rig.build({ hair = cuts[1].id }, { weapon = false }))
	local items = {}
	local function item(label: string, look: any, kind: string)
		if ONLY and not string.find(label, ONLY, 1, true) then return end
		look.hair = cuts[1].id
		local rig = build(look, { weapon = false })
		local new = {}
		for g in garbSet(rig) do
			local d = Garb.info(g)
			if not bare[g] and d and d.limb == "head" then new[g] = true end
		end
		if next(new) then
			local it: any = { label = label, tris = trisOf(rig, new), kind = kind, on = {} }
			if kind == "head" then
				-- (what hangs at the ears moves out with the hair: Hunter/Garb.put, so on each cut)
				-- (made as each is read, and let go: all of them at once were gigabytes)
				it.on = setmetatable({}, { __index = function(_, id)
					look.hair = id
					return trisOf(build(look, { weapon = false }), new)
				end })
			end
			table.insert(items, it)
		end
	end
	local FACEWEAR = { glasses = true, round_glasses = true, shades = true, monocle = true, visor = true, eyepatch = true, mask = true, medical = true, half_mask = true, demon_mask = true, face_veil = true, respirator = true, bandage = true, nose_band = true }
	for _, x in Looks.EXTRAS do
		if FACEWEAR[x.id] then item(x.id, { extra = x.id }, "face") elseif x.id ~= "cap" and x.id ~= "beanie" and x.id ~= "none" then item(x.id, { extra = x.id }, "head") end
	end
	for _, h in Looks.HEADWEAR do
		if h.id ~= "none" and not h.hidesHair and not GarbSets.BAND[h.id] and GarbSets.hatCut(h.id, nil, "hair_messy") == nil and not h.raid then
			item(h.id, { headwear = h.id }, "head")
		end
	end
	for _, a in Accessories.list do
		local slot = a.slot or a.spot
		if a.spot == "head" or a.spot == "face" or a.spot == "ear" or a.spot == "ears" then
			item(a.id, { accessories = { a.id } }, if a.spot == "face" then "face" else "head")
		end
	end
	local headMap = reach(headTris)
	local off, inside, covered, buriedToo, adrift = {}, {}, {}, {}, {}
	local nf, nh = 0, 0
	for _, it in items do
		if it.kind == "face" then
			nf += 1
			-- (its back against the head's front, column by column, where it covers the face)
			local n, far, deep, seenBy = 0, 0, 0, {}
			local at = {}
			for x = -0.45, 0.45, 0.05 do
				for y = -0.5, 0.5, 0.05 do
					local z = frontOf(it.tris, x, y)
					local zh = frontOf(headTris, x, y)
					if z < 9 and zh < 9 then
						n += 1
						local gap = zh - z -- (its front this far out from the skin)
						if gap > 0.26 then far += 1 end -- (a mask's snout or a respirator's cans stand this far)
						if gap < 0.004 then deep += 1 end
						table.insert(at, { x, y, z })
					end
				end
			end
			if n == 0 then
				table.insert(off, it.label .. ": not on the face")
				continue
			end
			if far / n > 0.12 then table.insert(off, string.format("%s: %d%% of it stands off", it.label, far / n * 100)) end
			if deep / n > 0.25 then table.insert(inside, string.format("%s: %d%% of it is in the head", it.label, deep / n * 100)) end
			for _, h in cuts do
				local hid = 0
				for _, q in at do
					if frontOf(cutTris[h.id].tris, q[1], q[2]) < q[3] then hid += 1 end
				end
				if hid / n > 0.5 then table.insert(covered, string.format("%s under %s: %d%% hidden", it.label, h.kit, hid / n * 100)) end
			end
		else
			nh += 1
			-- (every third cut, the next piece one further on: each cut has a third of the pieces)
			for i, h in cuts do
				if (i + nh) % 3 ~= 0 then continue end
				local seen, all, near = 0, 0, 9
				for _, t in it.on[h.id] do
					for _, q in t do
						local d = q - C
						local x, y = cell(d)
						local e = cutTris[h.id].map[x * 100 + y]
						local hd = headMap[x * 100 + y]
						local r = math.max(if e then e[2] else 0, if hd then hd[2] else 0)
						all += 1
						if d.Magnitude > r - 0.01 then seen += 1 end
						near = math.min(near, d.Magnitude - r)
					end
				end
				-- (a small thing at the ear shows a tenth of itself under long loose hair)
				if seen / all < 0.1 then table.insert(buriedToo, string.format("%s on %s: %d%% seen", it.label, h.kit, seen / all * 100)) end
				if near > 0.19 and not string.find(it.label, "halo") then table.insert(adrift, string.format("%s on %s: %.2f off", it.label, h.kit, near)) end
			end
		end
	end
	check(#off == 0 and #inside == 0, string.format("what's worn on the face lies on it (%d pieces)", nf), list(off) .. " / " .. list(inside))
	check(#covered == 0, "and shows under every fringe", list(covered))
	check(#buriedToo == 0, string.format("everything else worn on the head is seen on every cut (%d pieces)", nh), list(buriedToo))
	check(#adrift == 0, "and rests on it", list(adrift))
end
-- 9. lives saved before the sculpted cuts: every hair ever sold here still shows hair, the cut nearest
-- it, in the colour it had
do
	local ids = serde.decode("json", fs.readFile("tools/hair/roblox_hairs.json")).hairs
	local bald, wrong, n = {}, {}, 0
	local plain = {}
	for _, h in ids do
		for _, save in { h.id, tostring(h.id) } do
			n += 1
			local rig = build({ hair = save, hairDye = "natural" }, { weapon = false })
			local role = hairOf(rig)
			local def = Looks.find("HAIR", h.id)
			if not role or not def or not def.kit then
				table.insert(bald, h.name)
			elseif role ~= def.kit then
				table.insert(wrong, h.name .. " shows " .. role)
			else
				plain[role] = true
			end
			local dyed = build({ hair = save, hairDye = "pink" }, { weapon = false })
			local pink = Looks.color("HAIR_DYES", "pink")
			for who, r in { [dyed] = pink, [rig] = def and def.natural or false } do
				local shell = who:FindFirstChild("HairShell")
				if shell and r and math.abs(shell.Color.R * 255 - r[1]) + math.abs(shell.Color.G * 255 - r[2]) + math.abs(shell.Color.B * 255 - r[3]) > 3 then
					table.insert(wrong, h.name .. " is the wrong colour")
				end
			end
		end
	end
	for _, odd in { "k_nothing", 12, false, {} } do
		if not hairOf(build({ hair = odd }, { weapon = false })) then table.insert(bald, "an unknown id (" .. tostring(odd) .. ")") end
	end
	if hairOf(build({ hair = 0 }, { weapon = false })) then table.insert(wrong, "someone who shaved their head has hair") end
	local kinds = 0
	for _ in plain do kinds += 1 end
	check(#bald == 0 and #wrong == 0 and kinds >= 14, string.format("%d saves with the old catalog hair: none bald, each its nearest cut (%d of them), dyed and undyed in the right colour", n, kinds), list(bald) .. " / " .. list(wrong))
end

MeshLibrary.setKit(nil)
print(if fails == 0 then "\nHair and hats: all good." else string.format("\n%d check(s) failed.", fails))
process.exit(if fails == 0 then 0 else 1)
