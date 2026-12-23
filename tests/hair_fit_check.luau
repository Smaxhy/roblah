--[[
	EVERY HAIRCUT UNDER EVERY HAT (BitLeveling): the hair as the player sees it (the sculpted cuts, as
	tools/blender/out/kit_mesh.json draws them) against the modelled hats, crowns and masks
	(Hunter/GarbPack), on @lune/roblox instances:
		lune run tests/hair_fit_check
	  1. a hat with a brim or a cap shows the cut made for it (hair_hat, hair_hat_long), a helm or a
	     hood the close crop or none: never the look's own cut, which would come through
	  2. no hair, and no head, comes out through a hat: from the middle of the head outward, no point
	     of it is further than the hat's own outside where the hat covers that way
	  3. a band round the head (a circlet, a crown, a wreath) is seen on every cut: at least a quarter of
	     it stands clear of the hair
	  4. the eyes are seen under every cut, bare-headed or under a hat: at least one of them clear
	     (a lock's point may cross its top), and the other never wholly covered
	  5. a halo floats clear above every cut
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
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbSets = Loader.require(shared.Hunter.GarbSets)

local fails = 0
local function check(ok: boolean, what: string, detail: string?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail then "\n        " .. detail else ""))
	end
end

local meshJson = serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json"))
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
MeshLibrary.setKit(kit)

-- the hair a rig shows: its role and its triangles in the head's space
local function hairOf(rig: any): (string?, { any }?, { number }?)
	local head = rig:FindFirstChild("Head")
	for _, d in rig:GetDescendants() do
		local r = d:GetAttribute("KitRole")
		if d:IsA("MeshPart") and type(r) == "string" and string.sub(r, 1, 5) == "hair_" and d.Transparency < 1 then
			local m, rel, s = meshJson.roles[r], head.CFrame:ToObjectSpace(d.CFrame), d.Size
			local pts = {}
			for i = 1, #m.v, 3 do
				table.insert(pts, rel * V3.new(m.v[i] * s.X, m.v[i + 1] * s.Y, m.v[i + 2] * s.Z))
			end
			return r, pts, m.t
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
local THROUGH = 0.05 -- (what a cell's width lets through on a slope)
local wrongCut, through, pairings = {}, {}, 0
local done: { [string]: boolean } = {}
local function hat(label: string, look: any, recipe: any, hides: boolean)
	local worn = names(recipe)
	local map = nil
	for _, h in cuts do
		local l = table.clone(look)
		l.hair = h.id
		local rig = R6Rig.build(l, { weapon = false })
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
	local rig = R6Rig.build({ hair = h.id }, { weapon = false })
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
		local b = R6Rig.build({ hair = h.id, headwear = id }, { weapon = false })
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
		elseif all == 0 or seen / all < 0.25 then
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
MeshLibrary.setKit(nil)
print(if fails == 0 then "\nHair and hats: all good." else string.format("\n%d check(s) failed.", fails))
process.exit(if fails == 0 then 0 else 1)
