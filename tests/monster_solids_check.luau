--[[
	EVERY MONSTER WHERE A PLACE MAY NOT BUILD MESHES (Hunter/MonsterSolids, tools/blender/mk_solids.py).
		lune run tests/monster_solids_check              the check
		lune run tests/monster_solids_check -- --table   each design's numbers
		lune run tests/monster_solids_check -- only=goblin,skeleton
	The owner, play after play: "alottt of them are still blocks". So, for every kind, boss, summoned beast
	and ride, with no mesh at all:
	  1. it has a list of shapes, and none of the server's plain blocks is seen under them
	  2. enough shapes to be somebody, few enough for its device; each held to a joint, none that stops a player
	  3. its OUTLINE, from the front and from the side, is its mesh's
	  4. no plain box is more than a fair share of it (but for what is a box: a gate of stone, a crate)
	  5. every limb that has a mesh has a shape, so what it swings is seen swinging
	  6. it is painted as its mesh is
	  7. from afar, and on a weak device, it is still itself, at a fraction of the triangles
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, CF, V3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = print,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function()
		return { IsClient = function()
			return true
		end }
	end },
}
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
local MonsterSolids = Loader.require(shared.Hunter.MonsterSolids)
local Monsters = Loader.require(shared.Hunter.Monsters)

local TABLE, ONLY = false, nil :: { [string]: boolean }?
for _, a in process.args do
	TABLE = TABLE or a == "--table"
	if string.sub(a, 1, 5) == "only=" then
		ONLY = {}
		for x in string.gmatch(string.sub(a, 6), "[^,]+") do
			(ONLY :: any)[x] = true
		end
	end
end
local failures = 0
local function check(ok, msg, list: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and list and list[1] then ": " .. table.concat(list, "; ", 1, math.min(#list, 20)) .. (if #list > 20 then " (+" .. #list - 20 .. ")" else "") else ""))
	if not ok then
		failures += 1
	end
end

-- ── outlines ────────────────────────────────────────────────────────────────
local G = 40
local function sheet(): buffer
	return buffer.create(G * G)
end
-- a filled polygon (its corners in order, in cells)
local function fill(cells: buffer, P: { any })
	local lo, hi = math.huge, -math.huge
	for _, p in P do
		lo, hi = math.min(lo, p[2]), math.max(hi, p[2])
	end
	for y = math.max(0, math.floor(lo)), math.min(G - 1, math.floor(hi)) do
		local at = math.clamp(y + 0.5, lo, hi)
		local a, b = math.huge, -math.huge
		for i = 1, #P do
			local p, q = P[i], P[i % #P + 1]
			if (p[2] - at) * (q[2] - at) <= 0 then
				local x = if p[2] == q[2] then p[1] else p[1] + (q[1] - p[1]) * (at - p[2]) / (q[2] - p[2])
				a, b = math.min(a, x), math.max(b, x)
				if p[2] == q[2] then
					a, b = math.min(a, q[1]), math.max(b, q[1])
				end
			end
		end
		for x = math.max(0, math.floor(a)), math.min(G - 1, math.floor(b)) do
			buffer.writeu8(cells, y * G + x, 1)
		end
	end
end
local function hull(P: { any }): { any }
	table.sort(P, function(a, b)
		return if a[1] ~= b[1] then a[1] < b[1] else a[2] < b[2]
	end)
	local function half(from: number, to: number, by: number): { any }
		local h = {}
		for i = from, to, by do
			while #h >= 2 and (h[#h][1] - h[#h - 1][1]) * (P[i][2] - h[#h - 1][2]) - (h[#h][2] - h[#h - 1][2]) * (P[i][1] - h[#h - 1][1]) <= 0 do
				table.remove(h)
			end
			table.insert(h, P[i])
		end
		table.remove(h)
		return h
	end
	local a, b = half(1, #P, 1), half(#P, 1, -1)
	table.move(b, 1, #b, #a + 1, a)
	return if #a >= 3 then a else P
end
local CORNERS: { [string]: { any } } = {
	Block = { V3.new(-1, -1, -1), V3.new(1, -1, -1), V3.new(-1, 1, -1), V3.new(1, 1, -1), V3.new(-1, -1, 1), V3.new(1, -1, 1), V3.new(-1, 1, 1), V3.new(1, 1, 1) },
	Wedge = { V3.new(-1, -1, -1), V3.new(1, -1, -1), V3.new(-1, -1, 1), V3.new(1, -1, 1), V3.new(-1, 1, 1), V3.new(1, 1, 1) },
	CornerWedge = { V3.new(-1, -1, -1), V3.new(1, -1, -1), V3.new(-1, -1, 1), V3.new(1, -1, 1), V3.new(1, 1, -1) },
	Cylinder = {}, Ball = {},
}
for k = 0, 11 do
	local a = k * math.pi / 6
	table.insert(CORNERS.Cylinder, V3.new(-1, math.cos(a), math.sin(a)))
	table.insert(CORNERS.Cylinder, V3.new(1, math.cos(a), math.sin(a)))
	for _, h in { -0.8, -0.35, 0.35, 0.8 } do
		local r = math.sqrt(1 - h * h)
		table.insert(CORNERS.Ball, V3.new(r * math.cos(a), h, r * math.sin(a)))
	end
end
table.insert(CORNERS.Ball, V3.new(0, 1, 0))
table.insert(CORNERS.Ball, V3.new(0, -1, 0))
local function shapeOf(p: any): string
	for _, c in p:GetChildren() do
		if c:IsA("SpecialMesh") then
			return "Ball"
		end
	end
	return p.Shape.Name
end
local function count(cells: buffer): number
	local n = 0
	for i = 0, G * G - 1 do
		n += buffer.readu8(cells, i)
	end
	return n
end
local function same(a: buffer, b: buffer): number
	local both, any_ = 0, 0
	for i = 0, G * G - 1 do
		local x, y = buffer.readu8(a, i), buffer.readu8(b, i)
		both += x * y
		any_ += math.max(x, y)
	end
	return both / math.max(1, any_)
end

local TRIS = { Block = 12, Wedge = 8, CornerWedge = 6, Cylinder = 96, Ball = 320 } -- (tests/device_rig)
-- is a point inside a part, a little fatter than it is?
local function inside(p: any, q: any): boolean
	local l = p.CFrame:PointToObjectSpace(q)
	local x, y, z = l.X / (p.Size.X * 0.54), l.Y / (p.Size.Y * 0.54), l.Z / (p.Size.Z * 0.54)
	local sh = shapeOf(p)
	if sh == "Ball" then
		return x * x + y * y + z * z <= 1
	elseif sh == "Cylinder" then
		return math.abs(x) <= 1 and y * y + z * z <= 1
	end
	return math.max(math.abs(x), math.abs(y), math.abs(z)) <= 1 and (sh ~= "Wedge" or y <= z + 0.1) and (sh ~= "CornerWedge" or y <= math.min(x, -z) + 0.1)
end
-- what is a box in the flesh (a chest, a railway carriage, a tomb) may be one: how much of a block's faces is
-- the mesh's own flat skin?
local function flat(p: any, T: { any }): number
	local h = p.Size / 2
	local near = math.max(0.12, math.min(h.X, h.Y, h.Z) * 0.24)
	local on = 0
	for _, t in T do
		local a, b, c = p.CFrame:PointToObjectSpace(t[1]), p.CFrame:PointToObjectSpace(t[2]), p.CFrame:PointToObjectSpace(t[3])
		local m = (a + b + c) / 3
		local n = (b - a):Cross(c - a)
		local area = n.Magnitude / 2
		if area > 0 and math.abs(m.X) < h.X + near and math.abs(m.Y) < h.Y + near and math.abs(m.Z) < h.Z + near then
			n = n.Unit
			if math.abs(n.X) > 0.93 and h.X - math.abs(m.X) < near or math.abs(n.Y) > 0.93 and h.Y - math.abs(m.Y) < near or math.abs(n.Z) > 0.93 and h.Z - math.abs(m.Z) < near then
				on += area
			end
		end
	end
	return on / (8 * (h.X * h.Y + h.Y * h.Z + h.X * h.Z))
end
local missing, seen, few, many, loose, solid, shapeless, boxes, limbless, painted, afar, dear = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local worst = {}
local sums = { n = 0, near = 0, far = 0, tn = 0, tf = 0, tw = 0, o = 0, of = 0 }

for _, id in MonsterKit.ids() do
	if ONLY and not ONLY[id] then
		continue
	end
	if not MonsterSolids.has(id) then
		table.insert(missing, id)
		continue
	end
	local d = MonsterKit.design(id)
	local kind = Monsters.DEFS[id] ~= nil
	local model = I.new("Model")
	MonsterKit.body(model, id, 1)
	local root = model:FindFirstChild("HumanoidRootPart")
	-- its mesh, from the front and from the side (as it is before its second half)
	local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
	local T = {}
	local ink = { 0, 0, 0, 0 }
	local limbs: { [number]: number } = {}
	local flesh: { [number]: { any } } = {}
	for _, m in d.meshes do
		if m.phase == 2 then
			continue
		end
		local s = MonsterKit.shapeOf(m.mesh)
		local from, by = m.at - m.size / 2, m.size / 4095
		local P = table.create(s.nv)
		for i = 1, s.nv do
			local x = if m.mirror then 4095 - s.X[i] else s.X[i]
			P[i] = from + V3.new(x * by.X, s.Y[i] * by.Y, s.Z[i] * by.Z)
			lo, hi = lo:Min(P[i]), hi:Max(P[i])
		end
		for k = 1, s.nt * 3, 3 do
			local a, b, c = P[s.tri[k]], P[s.tri[k + 1]], P[s.tri[k + 2]]
			table.insert(T, { a, b, c })
			local area = (b - a):Cross(c - a).Magnitude / 2
			limbs[m.joint] = (limbs[m.joint] or 0) + area
			flesh[m.joint] = flesh[m.joint] or {}
			table.insert(flesh[m.joint], (a + b + c) / 3)
			local p = s.pal[s.which[(k + 2) // 3]]
			local col = p and d.colours[if p[1] == 255 then m.slot else p[1]]
			if col and m.what ~= 1 then
				local r, g, bl = MonsterKit.shade(col, p[2] / 126)
				for q, v in { r, g, bl } do
					ink[q] += v * area
				end
				ink[4] += area
			end
		end
	end
	local size = hi - lo
	local wide = math.max(size.X, size.Y, size.Z) * 1.04
	local mid = (lo + hi) / 2
	local function cell(p: any, v: number): { number }
		return { ((if v == 1 then p.X - mid.X else p.Z - mid.Z) / wide + 0.5) * G, ((p.Y - mid.Y) / wide + 0.5) * G }
	end
	local real = { sheet(), sheet() }
	for _, t in T do
		for v = 1, 2 do
			fill(real[v], { cell(t[1], v), cell(t[2], v), cell(t[3], v) })
		end
	end
	local out: any = { id = id }
	for _, way in { "near", "far", "weak" } do
		MonsterKit.weak = way == "weak"
		MonsterKit.strip(model)
		MonsterKit.shape(model, if way == "far" then "far" else "near")
		local own = { sheet(), sheet() }
		local n, tris, big, bigShape = 0, 0, 0, "?"
		local got = { 0, 0, 0, 0 }
		local has: { [string]: boolean } = {}
		for _, p in model:GetChildren() do
			if not p:IsA("BasePart") or p == root or p.Name == "HumanoidRootPart" then
				continue
			end
			if p:GetAttribute("KitRole") ~= "monster" then
				if p.Transparency < 1 then
					seen[#seen + 1] = id .. "'s " .. p.Name .. " (" .. way .. ")"
				end
				continue
			end
			local weld = p:FindFirstChildOfClass("Weld")
			local host = weld and weld.Part0
			if not host or host.Parent ~= model or (host.CFrame * weld.C0).Position:FuzzyEq(p.CFrame.Position, 0.01) == false then
				loose[#loose + 1] = id .. " (" .. way .. ")"
			else
				has[host.Name] = true
			end
			if p.CanCollide or p.CanTouch or p.CanQuery or not p.Massless then
				solid[#solid + 1] = id .. " (" .. way .. ")"
			end
			if p.Transparency >= 0.95 then
				continue
			end
			n += 1
			local sh = shapeOf(p)
			tris += TRIS[sh] or 12
			local h = p.Size / 2
			for v = 1, 2 do
				local P = {}
				for _, c in CORNERS[sh] do
					table.insert(P, cell(p.CFrame * V3.new(c.X * h.X, c.Y * h.Y, c.Z * h.Z), v))
				end
				P = hull(P)
				fill(own[v], P)
				if sh == "Block" then
					local alone = sheet()
					fill(alone, P)
					local share = count(alone) / math.max(1, count(real[v]))
					if share > big and (share <= 0.5 or flat(p, T) < 0.4) then
						big, bigShape = share, p.Name
					end
				end
			end
			if p.Material.Name ~= "Neon" and not p:GetAttribute("Calm") then -- (what shines, or would, isn't paint: nor is it above)
				local a = p.Size.X * p.Size.Y + p.Size.Y * p.Size.Z + p.Size.X * p.Size.Z
				for q, v in { p.Color.R, p.Color.G, p.Color.B } do
					got[q] += v * a
				end
				got[4] += a
			end
		end
		out[way] = { n = n, tris = tris, big = big, front = same(real[1], own[1]), side = same(real[2], own[2]) }
		if way == "near" then
			for j, area in limbs do
				local name = d.joints[j].name
				if not has[name] and area > math.max(0.35, 0.0012 * size:Dot(size)) then
					-- (what a robe, a shell or a belly hides nobody misses)
					local hid, n_ = 0, 0
					for k = 1, #flesh[j], math.max(1, #flesh[j] // 60) do
						n_ += 1
						for _, p in model:GetChildren() do
							if p:GetAttribute("KitRole") == "monster" and inside(p, flesh[j][k]) then
								hid += 1
								break
							end
						end
					end
					if hid < 0.6 * n_ then
						table.insert(limbless, id .. "'s " .. name)
					end
				end
			end
			local off = 0
			for q = 1, 3 do
				off += math.abs(ink[q] / math.max(1e-6, ink[4]) - got[q] / math.max(1e-6, got[4]))
			end
			out.off = off
			if off > 0.42 and ink[4] > 0 then
				table.insert(painted, string.format("%s %.2f", id, off))
			end
		end
	end
	MonsterKit.weak = false
	local a, f, w = out.near, out.far, out.weak
	sums.n += 1
	sums.near += a.n
	sums.far += f.n
	sums.tn += a.tris
	sums.tf += f.tris
	sums.tw += w.tris
	sums.o += (a.front + a.side) / 2
	sums.of += (f.front + f.side) / 2
	if a.n < 14 or f.n < 9 then
		table.insert(few, string.format("%s %d/%d", id, a.n, f.n))
	end
	local small = kind and id ~= "the_system" -- (THE SYSTEM is a boss with a row among the kinds: three looks, one at a time)
	if a.n > (if small then 80 else 150) then
		table.insert(many, string.format("%s %d", id, a.n))
	end
	if (a.front + a.side) / 2 < 0.62 or math.min(a.front, a.side) < 0.52 then
		table.insert(shapeless, string.format("%s %.0f%%/%.0f%%", id, a.front * 100, a.side * 100))
	end
	if (f.front + f.side) / 2 < 0.52 or math.min(f.front, f.side) < 0.42 or (w.front + w.side) / 2 < 0.56 then
		table.insert(afar, string.format("%s %.0f%%/%.0f%%", id, f.front * 100, f.side * 100))
	end
	if a.big > 0.5 then
		table.insert(boxes, string.format("%s %.0f%%", id, a.big * 100))
	end
	if f.tris > (if small then 2600 else 4200) or w.tris > (if small then 4600 else 7000) then
		table.insert(dear, string.format("%s %d/%d", id, f.tris, w.tris))
	end
	table.insert(worst, out)
	model:Destroy()
end
table.sort(worst, function(a, b)
	return a.near.front + a.near.side < b.near.front + b.near.side
end)
if TABLE then
	for _, o in worst do
		print(string.format("  %-24s near %3d, %5d tris, %2.0f%% %2.0f%%, box %2.0f%% | far %2d, %4d, %2.0f%% %2.0f%% | weak %5d, %2.0f%% %2.0f%% | color %.2f", o.id, o.near.n, o.near.tris, o.near.front * 100, o.near.side * 100, o.near.big * 100,
			o.far.n, o.far.tris, o.far.front * 100, o.far.side * 100, o.weak.tris, o.weak.front * 100, o.weak.side * 100, o.off or 0))
	end
end
local n = math.max(1, sums.n)
print(string.format("== %d designs without a mesh: %.0f shapes near (%.0f triangles, %.0f%% of the outline), %.0f from afar (%.0f triangles, %.0f%%), %.0f triangles near on a weak device",
	sums.n, sums.near / n, sums.tn / n, sums.o / n * 100, sums.far / n, sums.tf / n, sums.of / n * 100, sums.tw / n))
check(#missing == 0, "every design has its list of shapes", missing)
check(#seen == 0, "none of the server's plain blocks is seen", seen)
check(#few == 0, "enough shapes to be somebody: 14 near, 9 from afar", few)
check(#many == 0, "and no more than its share: 80, a boss 150", many)
check(#loose == 0, "each is held to one of its joints, where it belongs", loose)
check(#solid == 0, "none of them stops, touches or weighs anything", solid)
check(#shapeless == 0, "its outline is its mesh's, from the front and from the side", shapeless)
check(#boxes == 0, "no plain box is more than half of what one sees", boxes)
check(#limbless == 0, "every limb it moves is there", limbless)
check(#painted == 0, "it is painted as its mesh is", painted)
check(#afar == 0, "and it is still itself from afar, and on a weak device", afar)
check(#dear == 0, "at a price a weak device can pay", dear)
if failures > 0 then
	print(failures .. " failed")
	process.exit(1)
end
print("all ok")
