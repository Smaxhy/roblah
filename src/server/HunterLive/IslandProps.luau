--[[
	WHAT STANDS ON THE ARC ISLANDS (BitLeveling, server): trees, rocks, houses, boats, tents,
	walls and towers out of a few chunky blocks each, in the city's own mountain style
	(server/HunterLive/Mountains). Every one takes a B (IslandLand.builder) and the place its foot
	stands, in the island's own coordinates; `turn` is in radians. The same place gives the same prop.
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))

local Props = {}
local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local hash = Land.hash

local WOOD, DARKWOOD = C(126, 90, 62), C(82, 60, 46)

-- a frame at a foot, turned: things are placed in it
local function frame(at: Vector3, turn: number?): (Vector3) -> Vector3
	local cf = CFrame.new(at) * A(0, turn or 0, 0)
	return function(p: Vector3): Vector3
		return cf:PointToWorldSpace(p)
	end
end

-- ── green ─────────────────────────────────────────────────────────────────────
function Props.pine(B: any, at: Vector3, h: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	B.put("Trunk", at + V(0, h * 0.17, 0), V(h * 0.09, h * 0.4, h * 0.09), C(96, 72, 52), M.Wood, true)
	for k = 1, 3 do
		local w = h * (0.54 - k * 0.125)
		B.put("Pine", at + V(0, h * (0.24 + k * 0.215), 0), V(w, h * 0.28, w), tint:Lerp(C(150, 190, 120), (k - 1) * 0.09), M.LeafyGrass, false, A(0, t + k * 0.7, 0), { shadow = k == 1 })
	end
end
-- a broad crown of two turned blocks on a leaning trunk
function Props.leafy(B: any, at: Vector3, h: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	local lean = (hash(at.Z, at.X) - 0.5) * 0.22
	B.put("Trunk", at + V(-lean * h * 0.22, h * 0.26, 0), V(h * 0.11, h * 0.6, h * 0.11), C(104, 78, 58), M.Wood, true, A(0, t, lean))
	local top = at + V(-lean * h * 0.5, h * 0.7, 0)
	B.put("Crown", top, V(h * 0.72, h * 0.3, h * 0.66), tint, M.LeafyGrass, false, A(0, t, 0), { shadow = true })
	B.put("Crown", top + V(h * 0.06, h * 0.2, -h * 0.05), V(h * 0.5, h * 0.26, h * 0.52), tint:Lerp(C(176, 206, 118), 0.2), M.LeafyGrass, false, A(0.05, t + 0.7, 0))
end
-- a jungle giant: buttress roots, a high flat canopy, a hanging vine
function Props.giant(B: any, at: Vector3, h: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	B.put("Trunk", at + V(0, h * 0.36, 0), V(h * 0.1, h * 0.76, h * 0.1), C(112, 88, 66), M.Wood, true, A(0, t, 0))
	for k = 0, 2 do
		local a = t + k * 2.1
		B.put("Root", at + V(math.cos(a) * h * 0.09, h * 0.05, math.sin(a) * h * 0.09), V(h * 0.16, h * 0.13, h * 0.04), C(98, 76, 58), M.Wood, false, A(0, -a, -0.35))
	end
	B.put("Canopy", at + V(0, h * 0.77, 0), V(h * 0.94, h * 0.12, h * 0.86), tint, M.LeafyGrass, false, A(0, t, 0), { shadow = true })
	B.put("Canopy", at + V(h * 0.07, h * 0.88, h * 0.05), V(h * 0.62, h * 0.13, h * 0.66), tint:Lerp(C(150, 200, 96), 0.22), M.LeafyGrass, false, A(0, t + 0.6, 0))
	B.put("Vine", at + V(math.cos(t) * h * 0.34, h * 0.56, math.sin(t) * h * 0.3), V(0.7, h * 0.36, 0.7), tint:Lerp(BLACK, 0.25), M.LeafyGrass)
end
function Props.palm(B: any, at: Vector3, h: number)
	local t = hash(at.X, at.Z) * 6
	local lean = 0.1 + hash(at.Z, at.X) * 0.1
	local dir = V(math.cos(t), 0, math.sin(t))
	local prev = at
	for k = 1, 3 do
		local q = at + V(0, h * k / 3, 0) + dir * (h * lean * (k / 3) ^ 2 * 1.6)
		B.put(if k == 1 then "PalmFoot" else "Palm", (prev + q) / 2, V(1.9 - k * 0.25, 1.9 - k * 0.25, (q - prev).Magnitude + 1.6), C(150, 120, 86), M.Wood, k == 1, CFrame.lookAt(Vector3.zero, q - prev))
		prev = q
	end
	for k = 0, 5 do
		local a = t + k * pi / 3
		local f = V(math.cos(a), -0.36, math.sin(a)).Unit
		B.put("Frond", prev + f * h * 0.23, V(2.8, 0.5, h * 0.48), if k % 2 == 0 then C(92, 150, 78) else C(112, 168, 84), M.LeafyGrass, false, CFrame.lookAt(Vector3.zero, f))
	end
end
function Props.bush(B: any, at: Vector3, w: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	B.put("Bush", at + V(0, w * 0.26, 0), V(w, w * 0.62, w * 0.86), tint, M.LeafyGrass, false, A(0, t, 0))
end
-- a citrus tree: a round crown of blocks with fruit in it
function Props.citrus(B: any, at: Vector3, h: number)
	local t = hash(at.X, at.Z) * 6
	B.put("Trunk", at + V(0, h * 0.22, 0), V(h * 0.1, h * 0.46, h * 0.1), C(104, 80, 58), M.Wood, true)
	B.put("Crown", at + V(0, h * 0.62, 0), V(h * 0.78, h * 0.5, h * 0.74), C(58, 118, 66), M.LeafyGrass, false, A(0, t, 0), { shadow = true })
	B.put("Crown", at + V(0, h * 0.86, 0), V(h * 0.52, h * 0.26, h * 0.54), C(74, 138, 74), M.LeafyGrass, false, A(0, t + 0.7, 0))
	for k = 0, 3 do
		local a = t + k * pi / 2 + 0.4
		B.put("Fruit", at + V(math.cos(a) * h * 0.4, h * (0.48 + (k % 2) * 0.2), math.sin(a) * h * 0.38), V(1.5, 1.5, 1.5), C(255, 150, 44), M.SmoothPlastic, false, A(0.4, a, 0.3))
	end
end

-- ── rock ──────────────────────────────────────────────────────────────────────
function Props.rocks(B: any, at: Vector3, w: number, rock: Color3, top: Color3?, solid: boolean?)
	local t = hash(at.X, at.Z) * 6
	B.put("Boulder", at + V(0, w * 0.26, 0), V(w, w * 0.8, w * 0.82), rock, M.Slate, solid ~= false, A(0.08, t, 0.1), { shadow = w > 9 })
	B.put("Boulder", at + V(math.cos(t) * w * 0.58, w * 0.1, math.sin(t) * w * 0.5), V(w * 0.6, w * 0.5, w * 0.56), rock:Lerp(BLACK, 0.12), M.Slate, solid ~= false, A(-0.12, t + 0.9, 0.06))
	if top then
		B.put("Moss", at + V(0, w * 0.67, 0), V(w * 0.76, w * 0.09, w * 0.6), top, M.Grass, false, A(0.08, t, 0.1))
	end
end
-- a stack standing out of the sea: turned blocks, a green top, foam at its foot
function Props.stack(B: any, at: Vector3, w: number, h: number, rock: Color3, top: Color3?)
	local t = hash(at.X, at.Z) * 6
	B.put("SeaStack", at + V(0, h * 0.26 - 5, 0), V(w, h * 0.55 + 10, w * 0.86), rock, M.Slate, true, A(0, t, 0.02), { shadow = true })
	B.put("SeaStack", at + V(w * 0.05, h * 0.68, -w * 0.04), V(w * 0.74, h * 0.52, w * 0.7), rock:Lerp(WHITE, 0.07), M.Slate, true, A(0.03, t + 0.5, 0), { shadow = true })
	if top then
		B.put("Turf", at + V(w * 0.05, h * 0.95, -w * 0.04), V(w * 0.8, 2.4, w * 0.76), top, M.Grass, true, A(0.03, t + 0.5, 0))
	end
	B.put("Surf", at + V(0, -0.35, 0), V(w * 1.5, 0.5, w * 1.35), C(222, 242, 244), M.SmoothPlastic, false, A(0, t, 0), { clear = 0.42 })
end
-- two stacks and a lintel: a natural arch
function Props.arch(B: any, at: Vector3, span: number, h: number, turn: number, rock: Color3, top: Color3?)
	local f = frame(at, turn)
	for s = -1, 1, 2 do
		B.put("ArchFoot", f(V(s * span / 2, h * 0.4 - 5, 0)), V(span * 0.36, h * 0.86 + 10, span * 0.42), rock:Lerp(BLACK, if s == 1 then 0.08 else 0), M.Slate, true, A(0, turn + s * 0.14, s * 0.07), { shadow = true })
		B.put("Surf", f(V(s * span / 2, -0.35, 0)), V(span * 0.62, 0.5, span * 0.68), C(222, 242, 244), M.SmoothPlastic, false, A(0, turn, 0), { clear = 0.42 })
	end
	B.put("ArchTop", f(V(0, h * 0.92, 0)), V(span * 1.44, h * 0.26, span * 0.46), rock:Lerp(WHITE, 0.05), M.Slate, true, A(0, turn, 0.03), { shadow = true })
	if top then
		B.put("Turf", f(V(0, h * 1.06, 0)), V(span * 1.4, 2.2, span * 0.44), top, M.Grass, true, A(0, turn, 0.03))
	end
end
-- a crag on a mountain's flank: a turned block and a smaller one on it
function Props.crag(B: any, at: Vector3, w: number, h: number, rock: Color3, mat: Enum.Material?, cap: Color3?)
	local t = hash(at.X, at.Z) * 6
	B.put("Crag", at + V(0, h * 0.3, 0), V(w, h, w * 0.8), rock, mat or M.Slate, true, A(0.05, t, 0.07), { shadow = true })
	B.put("Crag", at + V(math.cos(t) * w * 0.2, h * 0.72, math.sin(t) * w * 0.2), V(w * 0.62, h * 0.7, w * 0.54), rock:Lerp(BLACK, 0.12), mat or M.Slate, true, A(-0.06, t + 0.8, 0.05), { shadow = true })
	if cap then
		B.put("CragCap", at + V(math.cos(t) * w * 0.2, h * 1.07, math.sin(t) * w * 0.2), V(w * 0.64, 3, w * 0.56), cap, M.Snow, false, A(-0.06, t + 0.8, 0.05))
	end
end
-- a rank of basalt columns against a cliff
function Props.columns(B: any, at: Vector3, n: number, w: number, h: number, turn: number, rock: Color3)
	local f = frame(at, turn)
	for k = 1, n do
		local q = h * (0.62 + hash(at.X + k, at.Z) * 0.5)
		B.put("Basalt", f(V((k - (n + 1) / 2) * w * 0.92, q / 2 - 4, (hash(k, at.X) - 0.5) * w * 0.8)), V(w, q + 8, w), rock:Lerp(WHITE, hash(k, at.Z) * 0.13), M.Basalt, true, A(0, turn + hash(k, 3) * 0.5, 0), { shadow = true })
	end
end

-- ── built ─────────────────────────────────────────────────────────────────────
-- a house: walls, a pitched roof of two slabs, a door, lit or boarded windows. o = { w, d, h, wall, roof, lit, broken }
function Props.house(B: any, at: Vector3, turn: number, o: any)
	local w, d, h = o.w or 26, o.d or 20, o.h or 13
	local f = frame(at, turn)
	local wall, roof = o.wall or C(238, 226, 200), o.roof or C(166, 84, 62)
	B.put("Footing", f(V(0, 0, 0)), V(w + 2.4, 3, d + 2.4), C(128, 122, 116), M.Slate, true, A(0, turn, 0))
	B.put("House", f(V(0, h / 2 + 1, 0)), V(w, h, d), wall, M.Plaster, true, A(0, turn, 0), { shadow = true })
	for s = -1, 1, 2 do
		local slab = V(w + 4, 1.5, d * 0.62 + 2)
		if o.broken and s == 1 then
			slab = V(w * 0.52, 1.5, d * 0.62 + 2)
		end
		B.put("Roof", f(V(if o.broken and s == 1 then -w * 0.22 else 0, h + 3.4, s * d * 0.27)), slab, roof:Lerp(BLACK, if s == 1 then 0 else 0.1), M.Slate, true, A(0, turn, 0) * A(s * 0.5, 0, 0), { shadow = true })
		for e = -1, 1, 2 do
			B.put("Gable", f(V(e * (w / 2 - 0.6), h + 2.6, s * d * 0.18)), V(1, 4.6, d * 0.34), wall:Lerp(BLACK, 0.06), M.Plaster, false, A(0, turn, 0) * A(s * 0.42, 0, 0))
		end
	end
	B.put("Ridge", f(V(0, h + 6.1, 0)), V(w + 4.4, 1.4, 1.8), roof:Lerp(BLACK, 0.28), M.Slate, false, A(0, turn, 0))
	B.put("Door", f(V(-w * 0.12, 5, d / 2 + 0.1)), V(4.4, 8, 0.6), o.door or C(96, 66, 50), M.Wood, false, A(0, turn, if o.broken then 0.18 else 0))
	for k = -1, 1, 2 do
		local x = if k == -1 then -w * 0.36 else w * 0.24
		B.put("Frame", f(V(x, 7.6, d / 2 + 0.05)), V(5.4, 5, 0.5), C(250, 244, 230), M.Wood, false, A(0, turn, 0))
		B.put("Window", f(V(x, 7.6, d / 2 + 0.25)), V(4.2, 3.8, 0.5), if o.lit then C(255, 214, 132) else C(58, 70, 84), if o.lit then M.Neon else M.Glass, false, A(0, turn, 0))
		if o.boarded then
			B.put("Board", f(V(x, 7.6, d / 2 + 0.6)), V(5.8, 1.1, 0.4), WOOD, M.WoodPlanks, false, A(0, turn, 0.35 * k))
		end
	end
	if o.chimney then
		B.put("Chimney", f(V(w * 0.3, h + 6.5, -d * 0.2)), V(3, 7, 3), C(140, 120, 110), M.Brick, false, A(0, turn, 0))
	end
end
-- an army tent of the relief force, open at the front
function Props.tent(B: any, at: Vector3, turn: number, cloth: Color3, cross: boolean?)
	local f = frame(at, turn)
	for s = -1, 1, 2 do
		B.put("Tent", f(V(s * 4.6, 6, 0)), V(12.6, 0.7, 18), cloth:Lerp(BLACK, if s == 1 then 0.1 else 0), M.Fabric, true, A(0, turn, 0) * A(0, 0, -s * 0.86), { shadow = true })
		B.put("TentPole", f(V(0, 5.4, s * 8.6)), V(0.7, 10.8, 0.7), DARKWOOD, M.Wood, false, A(0, turn, 0))
	end
	B.put("TentBack", f(V(0, 4, -8.4)), V(11, 7.4, 0.5), cloth:Lerp(BLACK, 0.2), M.Fabric, true, A(0, turn, 0))
	if cross then
		B.put("Cross", f(V(-5, 6.35, 0)), V(4.6, 0.4, 1.4), C(222, 66, 66), M.SmoothPlastic, false, A(0, turn, 0) * A(0, 0, 0.86))
		B.put("Cross", f(V(-5, 6.35, 0)), V(1.4, 0.44, 4.6), C(222, 66, 66), M.SmoothPlastic, false, A(0, turn, 0) * A(0, 0, 0.86))
	end
	B.put("Cot", f(V(0, 1.2, -2)), V(4, 1.4, 9), C(214, 208, 190), M.Fabric, false, A(0, turn, 0))
end
-- a low wall of sandbags and stakes; o.tall for the gate side
function Props.barricade(B: any, at: Vector3, turn: number, w: number)
	local f = frame(at, turn)
	B.put("Sandbags", f(V(0, 1.4, 0)), V(w, 3, 4), C(176, 160, 124), M.Fabric, true, A(0, turn, 0), { shadow = true })
	B.put("Sandbags", f(V(0.6, 3.6, -0.4)), V(w * 0.8, 1.8, 3), C(190, 174, 138), M.Fabric, true, A(0, turn, 0))
	for k = -1, 1 do
		B.put("Stake", f(V(k * w * 0.36, 4, 2.6)), V(1.1, 9.4, 1.1), DARKWOOD, M.Wood, false, A(0, turn, 0) * A(0.62, 0, k * 0.1))
	end
end
function Props.crates(B: any, at: Vector3, turn: number, n: number?)
	local f = frame(at, turn)
	B.put("Crate", f(V(0, 2.2, 0)), V(4.4, 4.4, 4.4), C(142, 108, 72), M.WoodPlanks, true, A(0, turn, 0), { shadow = true })
	if (n or 3) > 1 then
		B.put("Crate", f(V(4.9, 1.7, 0.6)), V(3.4, 3.4, 3.4), C(74, 104, 96), M.Metal, true, A(0, turn + 0.3, 0))
	end
	if (n or 3) > 2 then
		B.put("Crate", f(V(0.4, 5.8, 0.2)), V(3, 2.8, 3), C(156, 120, 80), M.WoodPlanks, true, A(0, turn + 0.5, 0))
	end
end
-- a post with a warm lamp on it; `light`: a real one (few of them)
function Props.lantern(B: any, at: Vector3, color: Color3, light: number?)
	B.put("LanternPost", at + V(0, 4.6, 0), V(0.8, 9.4, 0.8), DARKWOOD, M.Wood)
	B.put("LanternCap", at + V(0, 11, 0), V(2.8, 0.6, 2.8), C(52, 48, 50), M.Metal)
	local p = B.put("Lantern", at + V(0, 9.8, 0), V(1.7, 1.9, 1.7), color, M.Neon)
	if light then
		B.lamp(p, color, light)
	end
	return p
end
-- a wooden pier from a to b
function Props.pier(B: any, a: Vector3, b: Vector3, w: number)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(Vector3.zero, b - a)
	B.put("Pier", (a + b) / 2 - V(0, 0.8, 0), V(w, 1.6, len), C(140, 104, 74), M.WoodPlanks, true, cf, { shadow = true })
	local n = math.max(2, math.floor(len / 18))
	for k = 0, n do
		for s = -1, 1, 2 do
			local at = a:Lerp(b, k / n) + cf.RightVector * s * (w / 2 - 0.4)
			B.put("Pile", at - V(0, 3, 0), V(1.7, 11, 1.7), DARKWOOD, M.Wood, true)
		end
	end
end
-- a small cutter: hull of three blocks, a wheelhouse, a mast lamp. tilt: wrecked
function Props.boat(B: any, at: Vector3, turn: number, hull: Color3, tilt: number?)
	local cf = CFrame.new(at) * A(0, turn, tilt or 0)
	local function f(p: Vector3): Vector3
		return cf:PointToWorldSpace(p)
	end
	local R = cf.Rotation
	B.put("Hull", f(V(0, 1.6, 2)), V(13, 7, 30), hull, M.Metal, true, R, { shadow = true })
	B.put("Bow", f(V(0, 1.8, -16)), V(9.2, 6.6, 9.2), hull, M.Metal, true, R * A(0, pi / 4, 0), { shadow = true })
	B.put("Stripe", f(V(0, 4.4, 2)), V(13.4, 1.1, 30.4), C(236, 238, 236), M.SmoothPlastic, false, R)
	B.put("Deck", f(V(0, 5.3, 1)), V(12, 0.5, 30), C(156, 122, 88), M.WoodPlanks, true, R)
	B.put("Wheelhouse", f(V(0, 9.4, 6)), V(9, 8, 10), C(238, 236, 226), M.Metal, true, R, { shadow = true })
	B.put("BridgeGlass", f(V(0, 10.8, 0.8)), V(8, 3, 0.5), C(66, 98, 116), M.Glass, false, R)
	B.put("Mast", f(V(0, 18, 7)), V(0.7, 10, 0.7), C(66, 70, 78), M.Metal, false, R)
	return B.put("MastLamp", f(V(0, 23.4, 7)), V(1.4, 1.4, 1.4), C(255, 206, 120), M.Neon, false, R)
end
-- a round tower with bands and a lamp room: a lighthouse
function Props.lighthouse(B: any, at: Vector3, h: number, band: Color3, lit: boolean)
	local n = 5
	for k = 0, n - 1 do
		B.drum("Lighthouse", at + V(0, h * (k + 0.5) / n, 0), h * (0.36 - k * 0.03), h / n + 0.2, if k % 2 == 0 then C(242, 238, 226) else band, M.Concrete, true, { shadow = true })
	end
	B.drum("Gallery", at + V(0, h + 1, 0), h * 0.32, 2, C(58, 64, 72), M.Metal, true)
	local lamp = B.drum("LampRoom", at + V(0, h + 5.5, 0), h * 0.15, 7, if lit then C(255, 226, 150) else C(70, 78, 86), if lit then M.Neon else M.Glass)
	B.drum("LampCap", at + V(0, h + 10, 0), h * 0.21, 2.4, band, M.Metal)
	return lamp
end
-- a dry stone wall between two points on the ground
function Props.wall(B: any, land: any, x1: number, z1: number, x2: number, z2: number, tint: Color3)
	local len = math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
	local n = math.max(1, math.floor(len / 22))
	local yaw = math.atan2(x2 - x1, z2 - z1)
	for k = 1, n do
		local t = (k - 0.5) / n
		local x, z = x1 + (x2 - x1) * t, z1 + (z2 - z1) * t
		B.put("DryStone", V(x, land.top(x, z) + 1.3, z), V(3.6, 5 + hash(x, z) * 1.6, len / n + 0.6), tint:Lerp(BLACK, hash(z, x) * 0.18), M.Slate, true, A(0, yaw + (hash(k, x) - 0.5) * 0.06, 0))
	end
end
-- a signboard on two posts. sign: Map's own way of putting words on a face
function Props.sign(B: any, at: Vector3, turn: number, words: string, sign: any, tint: Color3?)
	local f = frame(at, turn)
	for s = -1, 1, 2 do
		B.put("SignPost", f(V(s * 6.6, 4.4, 0)), V(0.9, 9, 0.9), DARKWOOD, M.Wood, false, A(0, turn, 0))
	end
	local face = B.put("Sign", f(V(0, 7.4, 0)), V(15, 3.4, 0.8), C(30, 42, 56), M.Wood, false, A(0, turn, 0))
	if sign then
		pcall(sign, face, Enum.NormalId.Back, words, tint or C(255, 226, 160), C(30, 42, 56), Vector2.new(600, 136))
		pcall(sign, face, Enum.NormalId.Front, words, tint or C(255, 226, 160), C(30, 42, 56), Vector2.new(600, 136))
	end
	return face
end
-- a weathered chest (what opens it is the operation's business)
function Props.chest(B: any, at: Vector3, turn: number): BasePart
	local f = frame(at, turn)
	local box = B.put("ChestBody", f(V(0, 1.5, 0)), V(5.4, 3, 3.6), C(110, 78, 52), M.WoodPlanks, true, A(0, turn, 0))
	B.put("ChestLid", f(V(0, 3.5, 0)), V(5.6, 1.2, 3.8), C(128, 92, 62), M.WoodPlanks, false, A(0, turn, 0))
	B.put("ChestLock", f(V(0, 2.9, 1.95)), V(1.1, 1.3, 0.4), C(255, 206, 110), M.Neon, false, A(0, turn, 0))
	return box
end

-- ── scattering: n tries over a box, each at its own hashed place ─────────────────
-- fn(x, y, z, h): h is that place's own number; return nothing. ok(x, z, y) says whether to
function Props.scatter(land: any, x0: number, z0: number, x1: number, z1: number, n: number, seed: number, ok: ((number, number, number) -> boolean)?, fn: (number, number, number, number) -> ())
	for k = 1, n do
		local x = x0 + (x1 - x0) * hash(k, seed, 1)
		local z = z0 + (z1 - z0) * hash(k, seed, 2)
		x, z = land.settle(x, z, 7)
		if land.isLand(x, z) and not (land.roofed(x, z) and land.ledge(x, z) < 0) then
			local y = land.ledge(x, z)
			local free = true
			for _, p in land.paths do
				if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 7 then
					free = false
					break
				end
			end
			if free then
				for _, p in land.spec.pads or {} do
					if not p.wild and (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.r - 3) ^ 2 then
						free = false
						break
					end
				end
			end
			if free and (not ok or ok(x, z, y)) then
				fn(x, y, z, hash(x, z, seed))
			end
		end
	end
end

-- ── the sea round an island ────────────────────────────────────────────────────
-- the water to the horizon, a shelf under it you can wade, the reef that rings the shallows
-- (rocks, with a gap where the boats come in), stacks beyond it and far headlands in the haze.
-- o = { color, shelf, rock, top, gap = { x, z, r }, stacks = n, east = the water's own east edge }
function Props.sea(B: any, land: any, o: any)
	local spec = land.spec
	local hx, hz = spec.half[1], spec.half[2]
	B.group("Sea")
	for i = -1, 1 do
		for j = -1, 1 do
			local x0, x1 = i * 1950 - 975, i * 1950 + 975
			if o.east then
				x1 = math.min(x1, o.east)
			end
			local z0, z1 = j * 1950 - 975, j * 1950 + 975
			if o.north then
				z0 = math.max(z0, o.north)
			end
			if x1 - x0 > 40 and z1 - z0 > 40 then
				B.put("Water", V((x0 + x1) / 2, -0.75, (z0 + z1) / 2), V(x1 - x0, 0.5, z1 - z0), o.color, M.SmoothPlastic, false, nil, { clear = 0.2 })
				B.put("SeaBed", V((x0 + x1) / 2, -6.5, (z0 + z1) / 2), V(x1 - x0, 5, z1 - z0), o.shelf, M.Sand, true)
			end
		end
	end
	-- the reef: just off the shore all the way round
	B.group("Reef")
	local n = 116
	for k = 1, n do
		local a = k / n * pi * 2 + (hash(k, 11) - 0.5) * 0.05
		-- (in knots, with open water between: a reef, not a fence)
		if hash(math.floor(k / 5), 12) < 0.3 then
			continue
		end
		local c, s = math.cos(a), math.sin(a)
		local r = math.max(hx, hz) * 1.36
		local off = 60 + hash(math.floor(k / 5), 5) * 70 + hash(k, 5) * 70
		while r > 60 and spec.inside(c * r, s * r) < -off do
			r -= 12
		end
		local x, z = c * r, s * r
		if o.gap and (x - o.gap.x) ^ 2 + (z - o.gap.z) ^ 2 < o.gap.r ^ 2 then
			continue
		end
		local w = 20 + hash(k, 1) ^ 2 * 40
		local h = if k % 7 == 0 then 34 + hash(k, 2) * 26 elseif k % 3 == 0 then 15 + hash(k, 2) * 9 else 6 + hash(k, 2) * 6
		local tone = o.rock:Lerp(BLACK, hash(k, 3) * 0.2)
		if h > 14 then
			Props.stack(B, V(x, 0, z), w * 0.8, h, tone, if h > 24 then o.top else nil)
		else
			B.put("ReefRock", V(x, h / 2 - 4, z), V(w * 1.2, h + 8, w * 0.7), tone, M.Slate, true, A(0.05, -a + 1.4 + hash(k, 4) * 0.5, 0.06))
			if k % 2 == 0 then
				B.put("Surf", V(x, -0.35, z), V(w * 1.7, 0.5, w * 1.2), C(222, 242, 244), M.SmoothPlastic, false, A(0, -a + 1.4, 0), { clear = 0.45 })
			end
		end
	end
	B.group("Horizon")
	for k = 1, o.stacks or 16 do
		local a = k / (o.stacks or 16) * pi * 2 + hash(k, 8) * 0.3
		local r = math.max(hx, hz) + 420 + hash(k, 9) * 700
		local x, z = math.cos(a) * r, math.sin(a) * r
		if o.east and x > o.east - 200 or o.north and z < o.north + 160 or o.gap and math.abs(x - o.gap.x) < 150 and z > 0 then
			continue
		end
		local big = k % 4 == 0
		local w = if big then 170 + hash(k, 1) * 90 else 34 + hash(k, 1) * 40
		local h = if big then 90 + hash(k, 2) * 80 else 30 + hash(k, 2) * 60
		local col = o.rock:Lerp(C(150, 172, 196), 0.42 + hash(k, 3) * 0.16)
		B.put("FarRock", V(x, h / 2 - 8, z), V(w, h + 16, w * 0.7), col, M.SmoothPlastic, false, A(0, hash(k, 4) * 3, 0))
		B.put("FarRock", V(x, h * 1.02, z), V(w * 0.62, h * 0.5, w * 0.48), col:Lerp(WHITE, 0.1), M.SmoothPlastic, false, A(0, hash(k, 6) * 3, 0))
	end
end
-- surf along the shore: pale strips where the sand meets the water
function Props.surf(B: any, land: any, every: number)
	local c = land.cell
	local n = 0
	for j = -land.nz, land.nz - 1 do
		for i = -land.nx, land.nx - 1 do
			local x, z = (i + 0.5) * c, (j + 0.5) * c
			if not land.isLand(x, z) then
				local side = if land.isLand(x + c, z) then 1 elseif land.isLand(x - c, z) then -1 elseif land.isLand(x, z + c) then 2 elseif land.isLand(x, z - c) then -2 else 0
				if side ~= 0 then
					n += 1
					if n % every == 0 then
						local off = c * 0.36
						local p = if math.abs(side) == 1 then V(x + side * off, -0.4, z) else V(x, -0.4, z + side / 2 * off)
						B.put("Surf", p, if math.abs(side) == 1 then V(5 + hash(x, z) * 5, 0.5, c * 1.5) else V(c * 1.5, 0.5, 5 + hash(x, z) * 5), C(228, 246, 246), M.SmoothPlastic, false, A(0, (hash(z, x) - 0.5) * 0.3, 0), { clear = 0.35 })
					end
				end
			end
		end
	end
end

return Props
