--[[
	WHAT STANDS ON THE ARC ISLANDS (BitLeveling, server): trees, rocks, houses, boats, tents,
	walls and towers out of a few chunky blocks each, in the city's own mountain style
	(server/HunterLive/Mountains). Every one takes a B (IslandLand.builder) and the place its foot
	stands, in the island's own coordinates; `turn` is in radians. The same place gives the same prop.

	WHAT A HUNTER WALKS RIGHT PAST IS A REAL MODEL: beside a way, in a place and in a hall (B.close) a part
	carries the world kit's role for it (Hunter/WorldKit: trees, rocks, crates, lamps, tents...), and
	client/KitDresser lays that mesh near the camera. Out in the wild, and past the dresser's reach, the blocks
	stay. KIT says which mesh each thing wears; tests/island_props_check counts them (900 on an island, 250
	round one player on a phone).
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))

local Props = {}
local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local hash = Land.hash

local WOOD, DARKWOOD = C(126, 90, 62), C(82, 60, 46)
local UP = A(0, 0, pi / 2) -- (a cylinder's own axis is its X: this stands it up)
local CYL = Enum.PartType.Cylinder

-- a part's options with the kit's mesh for it, where it is near enough to a way to wear one
local function kit(near: boolean, role: string, o: any?, turn: number?): any
	if not near then
		return o
	end
	local q = if o then table.clone(o) else {}
	q.role, q.turn = role, turn
	return q
end
Props.kit = kit
-- a trunk: a square one out in the wild; round, with roots, where it is walked past
local function trunk(B: any, near: boolean, mid: Vector3, w: number, tall: number, color: Color3, rot: CFrame?, role: string?, o: any?)
	if near then
		local q = if o then table.clone(o) else {}
		q.shape, q.role = CYL, role or "tree_trunk"
		return B.put("Trunk", mid, V(tall, w, w), color, M.Wood, true, (rot or CFrame.identity) * UP, q)
	end
	return B.put("Trunk", mid, V(w, tall, w), color, M.Wood, true, rot, o)
end
Props.trunk = trunk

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
	local near = B.close(at, 28)
	trunk(B, near, at + V(0, h * 0.17, 0), h * 0.09, h * 0.4, C(96, 72, 52))
	for k = 1, 3 do
		local w = h * (0.54 - k * 0.125)
		B.put("Pine", at + V(0, h * (0.24 + k * 0.215), 0), V(w, h * (if near then 0.33 else 0.28), w), tint:Lerp(C(150, 190, 120), (k - 1) * 0.09), M.LeafyGrass, false, A(0, t + k * 0.7, 0), { shadow = k == 1 }) -- (its real shape: Hunter/LandSkin)
	end
end
-- a broad crown of two turned blocks on a leaning trunk
function Props.leafy(B: any, at: Vector3, h: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	local lean = (hash(at.Z, at.X) - 0.5) * 0.22
	local near = B.close(at, 28)
	trunk(B, near, at + V(-lean * h * 0.22, h * 0.26, 0), h * 0.1, h * 0.6, C(104, 78, 58), A(0, t, lean))
	local top = at + V(-lean * h * 0.5, h * 0.7, 0)
	if near and hash(at.X, at.Z, 5) < 0.45 then
		-- (one round crown; the others are two clumps, one on the other)
		B.put("Crown", top + V(0, h * 0.08, 0), V(h * 0.74, h * 0.5, h * 0.7), tint:Lerp(C(176, 206, 118), hash(at.Z, at.X, 5) * 0.2), M.LeafyGrass, false, A(0, t, 0), { shadow = true, role = "foliage_mass" })
		return
	end
	B.put("Crown", top, V(h * 0.72, h * 0.32, h * 0.66), tint, M.LeafyGrass, false, A(0, t, 0), kit(near, "crown_block", { shadow = true }))
	B.put("Crown", top + V(h * 0.06, h * 0.2, -h * 0.05), V(h * 0.5, h * 0.28, h * 0.52), tint:Lerp(C(176, 206, 118), 0.2), M.LeafyGrass, false, A(0.05, t + 0.7, 0), kit(near, "crown_block"))
end
-- a jungle giant, of four kinds: an umbrella, clouds of leaves on bare arms, a tower of shelves, a
-- leaning one with a skirt of vines. Buttress roots on all of them
function Props.giant(B: any, at: Vector3, h: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	local kind = math.floor(hash(at.Z, at.X, 7) * 4)
	if kind > 0 then
		local bark = C(112, 88, 66):Lerp(C(88, 82, 70), hash(at.X, at.Z, 3))
		local lean = if kind == 3 then 0.16 else 0.03
		local dir = V(math.cos(t), 0, math.sin(t))
		B.put("Trunk", at + V(0, h * 0.36, 0) + dir * h * 0.36 * lean, V(h * 0.1, h * 0.76, h * 0.09), bark, M.Wood, true, CFrame.fromAxisAngle(V(dir.Z, 0, -dir.X), lean) * A(0, t, 0))
		for k = 0, 2 do
			local a = t + k * 2.1
			B.put("Root", at + V(math.cos(a) * h * 0.09, h * 0.05, math.sin(a) * h * 0.09), V(h * 0.17, h * 0.14, h * 0.04), bark:Lerp(BLACK, 0.12), M.Wood, false, A(0, -a, -0.35))
		end
		local top = at + V(0, h * 0.72, 0) + dir * h * 0.72 * lean
		if kind == 1 then
			-- (clouds: each on the end of an arm, none level with another)
			for k = 0, 3 do
				local a = t + k * 1.7
				local r, up = h * (0.17 + hash(k, at.X) * 0.1), h * (k * 0.085 - 0.06)
				local tip = top + V(math.cos(a) * r, up, math.sin(a) * r)
				local from = top + V(0, -h * 0.14, 0)
				do
					B.put("Arm", (from + tip) / 2, V(h * 0.035, h * 0.035, (tip - from).Magnitude), bark, M.Wood, false, CFrame.lookAt(Vector3.zero, tip - from))
				end
				local w = h * (0.36 - k * 0.03)
				B.put("Canopy", tip + V(0, h * 0.05, 0), V(w, h * 0.17, w * 0.88), tint:Lerp(C(150, 200, 96), k * 0.09), M.LeafyGrass, false, A(0.06, a, 0.05), { shadow = k < 2 })
			end
			B.put("Canopy", top + V(math.cos(t + 5.1) * h * 0.12, h * 0.33, math.sin(t + 5.1) * h * 0.12), V(h * 0.24, h * 0.13, h * 0.25), tint:Lerp(C(170, 210, 104), 0.34), M.LeafyGrass, false, A(0, t + 0.5, 0))
		elseif kind == 2 then
			-- (shelves up a tall trunk, small to large and small again)
			B.put("Arm", at + V(0, h * 0.82, 0), V(h * 0.06, h * 0.3, h * 0.06), bark, M.Wood, false, A(0, t, 0))
			for k = 0, 4 do
				local w = h * ({ 0.34, 0.5, 0.42, 0.3, 0.17 })[k + 1]
				local a = t + k * 0.8
				B.put("Canopy", at + V(math.cos(a) * h * 0.05, h * (0.42 + k * 0.135), math.sin(a) * h * 0.05), V(w, h * 0.095, w * 0.9), tint:Lerp(C(140, 186, 90), k * 0.08), M.LeafyGrass, false, A(0.04, a, -0.05), { shadow = k == 1 })
			end
		else
			B.put("Canopy", top + V(0, h * 0.06, 0), V(h * 0.56, h * 0.2, h * 0.5), tint, M.LeafyGrass, false, A(0.05, t, 0.1), { shadow = true })
			B.put("Canopy", top + dir * h * 0.16 + V(0, h * 0.19, 0), V(h * 0.36, h * 0.16, h * 0.38), tint:Lerp(C(150, 200, 96), 0.2), M.LeafyGrass, false, A(0, t + 0.7, 0.06))
			for k = 0, 3 do
				local a = t + k * 1.57 + 0.4
				local len = h * (0.2 + hash(k, at.Z) * 0.22)
				B.put("Vine", top + V(math.cos(a) * h * 0.22, h * 0.01 - len / 2, math.sin(a) * h * 0.2), V(1.4, len, 0.5), tint:Lerp(BLACK, 0.2 + k * 0.05), M.LeafyGrass, false, A(0, -a, 0))
			end
		end
		return
	end
	B.put("Trunk", at + V(0, h * 0.36, 0), V(h * 0.1, h * 0.76, h * 0.1), C(112, 88, 66), M.Wood, true, A(0, t, 0))
	for k = 0, 2 do
		local a = t + k * 2.1
		B.put("Root", at + V(math.cos(a) * h * 0.09, h * 0.05, math.sin(a) * h * 0.09), V(h * 0.16, h * 0.13, h * 0.04), C(98, 76, 58), M.Wood, false, A(0, -a, -0.35))
	end
	B.put("Canopy", at + V(0, h * 0.77, 0), V(h * 0.94, h * 0.12, h * 0.86), tint, M.LeafyGrass, false, A(0, t, 0), { shadow = true })
	B.put("Canopy", at + V(h * 0.07, h * 0.88, h * 0.05), V(h * 0.62, h * 0.13, h * 0.66), tint:Lerp(C(150, 200, 96), 0.22), M.LeafyGrass, false, A(0, t + 0.6, 0))
	B.put("Vine", at + V(math.cos(t) * h * 0.34, h * 0.56, math.sin(t) * h * 0.3), V(0.7, h * 0.36, 0.7), tint:Lerp(BLACK, 0.25), M.LeafyGrass)
end
local function palm(B: any, at: Vector3, h: number)
	local t = hash(at.X, at.Z) * 6
	if B.close(at, 46) and Land.has("palm_trunk") then
		-- (the kit's own, leaning a little; its crown where the trunk ends)
		local up = A(0, t, 0) * A(0, 0, -0.08 - hash(at.Z, at.X) * 0.06)
		B.put("PalmFoot", at + up:PointToWorldSpace(V(0, h * 0.5 - 0.5, 0)), V(h * 0.105, h + 1, h * 0.105), C(150, 120, 86), M.Wood, true, up, { role = "palm_trunk" })
		B.put("PalmCrown", at + up:PointToWorldSpace(V(0, h * 1.02, 0)), V(h * 0.84, h * 0.34, h * 0.84), C(100, 158, 80), M.LeafyGrass, false, up, { role = "palm_crown", shadow = true })
		return
	end
	local lean = 0.1 + hash(at.Z, at.X) * 0.1
	local dir = V(math.cos(t), 0, math.sin(t))
	local prev = at
	for k = 1, 3 do
		local q = at + V(0, h * k / 3, 0) + dir * (h * lean * (k / 3) ^ 2 * 1.6)
		B.put(if k == 1 then "PalmFoot" else "Palm", (prev + q) / 2, V((q - prev).Magnitude + 1.2, 2.3 - k * 0.3, 2.3 - k * 0.3), C(158, 128, 92):Lerp(C(120, 92, 66), (k % 2) * 0.3), M.Wood, k == 1, CFrame.lookAt(Vector3.zero, q - prev) * A(0, pi / 2, 0), { shape = CYL })
		prev = q
	end
	-- (each leaf goes up and out, then bends and hangs, to a point)
	for k = 0, 6 do
		local a = t + k * pi * 2 / 7
		local tint = if k % 2 == 0 then C(92, 150, 78) else C(116, 172, 86)
		local out = V(math.cos(a), 0, math.sin(a))
		local bend = prev + out * h * 0.2 + V(0, h * (0.05 + (k % 3) * 0.025), 0)
		local tip = bend + out * h * 0.17 - V(0, h * (0.13 + (k % 2) * 0.05), 0)
		B.put("Frond", (prev + bend) / 2, V(h * 0.075, 0.35, (bend - prev).Magnitude + 0.5), tint, M.LeafyGrass, false, CFrame.lookAt(Vector3.zero, bend - prev), { shadow = k % 3 == 0 })
		B.put("Frond", (bend + tip) / 2, V(0.35, h * 0.085, (tip - bend).Magnitude + 0.6), tint:Lerp(C(150, 190, 100), 0.2), M.LeafyGrass, false, CFrame.lookAt(Vector3.zero, tip - bend) * A(0, 0, pi / 2), { wedge = true })
	end
	B.put("Nut", prev - V(0, h * 0.035, 0) + dir * h * 0.03, V(h * 0.07, h * 0.07, h * 0.07), C(112, 82, 56), M.Wood, false, nil, { shape = Enum.PartType.Ball })
	B.put("Nut", prev - V(0, h * 0.045, 0) - dir * h * 0.03, V(h * 0.06, h * 0.06, h * 0.06), C(126, 94, 62), M.Wood, false, nil, { shape = Enum.PartType.Ball })
end
Props.palm = palm
function Props.bush(B: any, at: Vector3, w: number, tint: Color3)
	local t = hash(at.X, at.Z) * 6
	if B.close(at, 24) then
		-- (one clump of leaves, of two kinds)
		local wide = hash(at.X, at.Z, 5) < 0.5
		B.put("Bush", at + V(0, w * 0.27, 0), V(w, w * (if wide then 0.62 else 0.72), w * 0.92), tint:Lerp(C(170, 206, 110), hash(at.Z, at.X, 5) * 0.2), M.LeafyGrass, false, A(0, t, 0), { role = if wide then "foliage_mass" else "shrub" })
		return
	end
	B.put("Bush", at + V(0, w * 0.2, 0), V(w, w * 0.48, w * 0.8), tint:Lerp(BLACK, 0.08), M.LeafyGrass, false, A(0, t, 0))
	B.put("Bush", at + V(math.cos(t) * w * 0.12, w * 0.42, math.sin(t) * w * 0.12), V(w * 0.62, w * 0.4, w * 0.6), tint:Lerp(C(170, 206, 110), 0.12), M.LeafyGrass, false, A(0.06, t + 0.7, 0.08))
end
-- azaleas: a low clump of small ones (n), each dark leaves with a cap of flowers and a bud beside it
function Props.azalea(B: any, at: Vector3, w: number, bloom: Color3, n: number?)
	local t = hash(at.X, at.Z) * 6
	for k = 1, n or 3 do
		local a = t + k * 2.4
		local r = if k == 1 then 0 else w * (0.36 + hash(k, at.X) * 0.16)
		local s = w * (0.46 - k * 0.045)
		local p = at + V(math.cos(a) * r, 0, math.sin(a) * r)
		B.put("Bush", p + V(0, s * 0.3, 0), V(s, s * 0.74, s * 0.9), C(84, 126, 74):Lerp(C(64, 104, 62), hash(k, at.Z)), M.LeafyGrass, false, A(0, a, 0))
		B.put("Bloom", p + V(0, s * 0.72, 0), V(s * 0.8, s * 0.3, s * 0.72), bloom:Lerp(WHITE, (k % 3) * 0.12), M.LeafyGrass, false, A(0.12, a + 0.5, 0.1))
		if k % 2 == 1 then
			B.put("Bloom", p + V(math.cos(a + 1) * s * 0.42, s * 0.46, math.sin(a + 1) * s * 0.42), V(s * 0.4, s * 0.32, s * 0.4), bloom:Lerp(C(250, 214, 226), 0.3), M.LeafyGrass, false, A(0.2, a, 0.3))
		end
	end
end
-- (flat ground, r round it: a model with a broad foot stands on nothing where the land steps down)
function Props.level(B: any, at: Vector3, r: number): (boolean, number)
	local land = B.land
	if not land then
		return true, at.Y
	end
	local low, high = math.huge, -math.huge
	for k = 0, 7 do
		local y = land.floor(at.X + math.cos(k * math.pi / 4) * r, at.Z + math.sin(k * math.pi / 4) * r)
		low, high = math.min(low, y), math.max(high, y)
	end
	return high - low < 0.5, low
end
-- a tuft of grass: blades that run to a point, each leaning its own way (n of them), and a flower on it
function Props.tuft(B: any, at: Vector3, w: number, tint: Color3, bloom: Color3?, n: number?)
	local t = hash(at.X, at.Z) * 6
	if B.close(at, 3) and hash(at.X, at.Z, 7) < 0.4 and Land.has("grass_tuft") and Props.level(B, at, w) then
		B.put("Tuft", at + V(0, w * 0.6, 0), V(w * 1.3, w * 1.3, w * 1.3), tint, M.Grass, false, A(0, t, 0), { wedge = true, role = "grass_tuft" })
		if bloom then
			B.put("Bloom", at + V(0, w * 1.05, 0), V(w * 0.36, w * 0.22, w * 0.36), bloom, M.SmoothPlastic, false, A(0.1, t + 0.6, 0.1))
		end
		return
	end
	-- (at a step in the ground it grows from the foot of it)
	local even, low = Props.level(B, at, w * 0.4)
	if not even and at.Y - low < 2.6 then
		at = V(at.X, math.min(at.Y, low + 0.2), at.Z)
	end
	for k = 0, (n or 2) - 1 do
		local a = t + k * pi * 2 / (n or 2) + (hash(k, at.X) - 0.5) * 0.7
		local tall = w * (0.86 + hash(k, at.Z) * 0.5)
		-- (a wedge standing on its long side: its slope is the blade's back)
		B.put("Tuft", at + V(math.cos(a) * w * 0.16, tall * 0.44, math.sin(a) * w * 0.16), V(w * 0.2, tall, w * 0.42), tint:Lerp(C(190, 210, 120), k * 0.13), M.Grass, false, A(0, -a - pi / 2, 0) * A(-0.3, 0, 0), { wedge = true })
	end
	if bloom then
		B.put("Bloom", at + V(0, w * 0.84, 0), V(w * 0.36, w * 0.22, w * 0.36), bloom, M.SmoothPlastic, false, A(0.1, t + 0.6, 0.1))
	end
end
-- a fern: long leaves arching out of one place (n of them)
function Props.fern(B: any, at: Vector3, w: number, tint: Color3, n: number?)
	local t = hash(at.X, at.Z) * 6
	if B.close(at, 16) and Land.has("fern") then
		B.put("Fern", at + V(0, w * 0.24, 0), V(w, w * 0.5, w), tint, M.LeafyGrass, false, A(0, t, 0), { wedge = true, role = "fern" })
		return
	end
	for k = 0, (n or 3) - 1 do
		local a = t + k * pi * 2 / (n or 3)
		local d = V(math.cos(a), 0.42 + (k % 2) * 0.3, math.sin(a)).Unit
		-- (a leaf: broad where it leaves the ground, a point at its end)
		B.put("Fern", at + d * w * 0.42, V(0.22, w * 0.36, w * 0.92), tint:Lerp(C(160, 200, 100), (k % 2) * 0.18), M.LeafyGrass, false, CFrame.lookAt(Vector3.zero, d) * A(0, 0, if k % 2 == 0 then pi / 2 else -pi / 2), { wedge = true })
	end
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
	local near = B.close(at, 22)
	B.put("Boulder", at + V(0, w * 0.26, 0), V(w, w * 0.8, w * 0.82), rock, M.Slate, solid ~= false, A(0.08, t, 0.1), kit(near, if hash(at.X, at.Z, 5) < 0.2 and w > 6 then "horn_rock" else "rock_mass", { shadow = w > 9 }))
	B.put("Boulder", at + V(math.cos(t) * w * 0.58, w * 0.1, math.sin(t) * w * 0.5), V(w * 0.6, w * 0.5, w * 0.56), rock:Lerp(BLACK, 0.12), M.Slate, solid ~= false, A(-0.12, t + 0.9, 0.06), kit(near and w > 8, "rock_mass"))
	if top and not near then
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
	B.put("Foam", at + V(0, -0.35, 0), V(w * 1.5, 0.5, w * 1.35), C(222, 242, 244), M.SmoothPlastic, false, A(0, t, 0), { clear = 0.42 })
end
-- two stacks and a lintel: a natural arch
function Props.arch(B: any, at: Vector3, span: number, h: number, turn: number, rock: Color3, top: Color3?)
	local f = frame(at, turn)
	for s = -1, 1, 2 do
		B.put("ArchFoot", f(V(s * span / 2, h * 0.4 - 5, 0)), V(span * 0.36, h * 0.86 + 10, span * 0.42), rock:Lerp(BLACK, if s == 1 then 0.08 else 0), M.Slate, true, A(0, turn + s * 0.14, s * 0.07), { shadow = true })
		B.put("Foam", f(V(s * span / 2, -0.35, 0)), V(span * 0.62, 0.5, span * 0.68), C(222, 242, 244), M.SmoothPlastic, false, A(0, turn, 0), { clear = 0.42 })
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
-- an army tent of the relief force: canvas over a ridge pole, its back laced shut, its flaps tied open,
-- ropes to their pegs, two cots and a lamp on the ground sheet
function Props.tent(B: any, at: Vector3, turn: number, cloth: Color3, cross: boolean?)
	local f = frame(at, turn)
	local R = A(0, turn, 0)
	B.within("Tent", function()
		B.put("TentMesh", f(V(0, 5.6, 0)), V(17.6, 11.2, 18), cloth, M.Fabric, false, R, { ghost = true, role = "tent_canvas" })
		B.put("TentFloor", f(V(0, 0.16, 0)), V(15.4, 0.4, 17), cloth:Lerp(BLACK, 0.55), M.Fabric, false, R)
		for s = -1, 1, 2 do
			B.put("Tent", f(V(s * 4.6, 6, 0)), V(12.6, 0.6, 18), cloth:Lerp(BLACK, if s == 1 then 0.1 else 0), M.Fabric, true, R * A(0, 0, -s * 0.86), { shadow = true, cover = true })
			-- (the hem, and the seam where two lengths of canvas meet)
			B.put("TentSeam", f(V(s * 8.4, 1.6, 0)), V(1.6, 0.8, 18.3), cloth:Lerp(BLACK, 0.3), M.Fabric, false, R * A(0, 0, -s * 0.86), { cover = true })
			B.put("TentSeam", f(V(s * 4.7, 6.3, 0)), V(12.4, 0.3, 0.7), cloth:Lerp(BLACK, 0.22), M.Fabric, false, R * A(0, 0, -s * 0.86), { cover = true })
			-- (the back: two halves of a triangle; the front: a flap each side, tied back)
			local out = R * CFrame.lookAt(Vector3.zero, V(s, 0, 0))
			B.put("TentBack", f(V(s * 4.2, 5.7, -8.5)), V(0.5, 9.8, 8.4), cloth:Lerp(BLACK, 0.2), M.Fabric, true, out, { wedge = true, cover = true })
			B.put("TentFlap", f(V(s * 6.1, 3.4, 8.7)), V(0.5, 5.4, 4.6), cloth:Lerp(WHITE, 0.08), M.Fabric, false, out * A(0, s * -0.35, 0), { wedge = true, cover = true })
			B.put("TentPole", f(V(0, 5.5, s * 9)), V(0.7, 11.4, 0.7), DARKWOOD, M.Wood, false, R, { cover = true })
			for e = -1, 1, 2 do
				local from, to = f(V(s * 8, 2.2, e * 7)), f(V(s * 12, 0.2, e * 9.6))
				B.put("TentRope", (from + to) / 2, V(0.18, 0.18, (to - from).Magnitude), C(206, 190, 150), M.Fabric, false, CFrame.lookAt(Vector3.zero, to - from), { cover = true })
			end
			B.put("Cot", f(V(s * 4.4, 0.94, -2.4)), V(3.2, 1.2, 8.4), C(196, 188, 164), M.Fabric, true, R)
			B.put("Pillow", f(V(s * 4.4, 1.86, -5.6)), V(2.6, 0.7, 1.6), C(240, 238, 228), M.Fabric, false, R)
		end
		B.put("TentRidge", f(V(0, 11, 0)), V(0.6, 0.6, 19.6), DARKWOOD, M.Wood, false, R, { cover = true })
		if cross then
			for k = 0, 1 do
				B.put("Cross", f(V(-5, 6.35, 0)), if k == 0 then V(4.6, 0.4, 1.4) else V(1.4, 0.44, 4.6), C(222, 66, 66), M.SmoothPlastic, false, R * A(0, 0, 0.86))
			end
		end
		B.put("TentLamp", f(V(0, 9.8, 1)), V(1.5, 1.8, 1.5), C(255, 214, 140), M.Neon, false, R, { role = "lantern_cage" })
	end)
end
-- the camp's ring: sandbags in courses, and sharpened stakes before them
function Props.barricade(B: any, at: Vector3, turn: number, w: number)
	local f = frame(at, turn)
	local R = A(0, turn, 0)
	B.within("Barricade", function()
		B.put("BagMesh", f(V(0, 2.4, 0)), V(w, 5, 4.4), C(182, 166, 128), M.Fabric, false, R, { ghost = true, role = "sandbags" })
		for row = 0, 2 do
			local n = math.max(1, math.floor(w / 4.2) - row)
			for k = 1, n do
				local x = (k - (n + 1) / 2) * 4.1 + (hash(k, row, at.X) - 0.5) * 0.5
				B.put("Sandbags", f(V(x, 0.8 + row * 1.5, (hash(row, k, at.Z) - 0.5) * 0.7)), V(4.3, 1.7, 3.6 - row * 0.4), C(182, 166, 128):Lerp(C(150, 132, 98), hash(k, row, at.Z)), M.Fabric, row < 2, R * A(0.05, (hash(k, at.Z, row) - 0.5) * 0.22, 0.04 * (k % 2 * 2 - 1)), { shadow = row == 0, cover = true, loose = row > 0 })
			end
		end
	end)
	B.put("Stake", f(V(0, 2.4, 4.2)), V(w * 0.9, 5, 3.4), DARKWOOD, M.Wood, false, R, { role = "spike_barricade" })
end
function Props.crates(B: any, at: Vector3, turn: number, n: number?)
	local f = frame(at, turn)
	B.put("Crate", f(V(0, 2.2, 0)), V(4.4, 4.4, 4.4), C(142, 108, 72), M.WoodPlanks, true, A(0, turn, 0), { shadow = true, role = "crate" })
	if (n or 3) > 1 then
		B.put("Crate", f(V(4.9, 1.7, 0.6)), V(3.4, 3.4, 3.4), C(74, 104, 96), M.Metal, true, A(0, turn + 0.3, 0), { role = "crate" })
	end
	if (n or 3) > 2 then
		B.put("Crate", f(V(0.4, 5.8, 0.2)), V(3, 2.8, 3), C(156, 120, 80), M.WoodPlanks, true, A(0, turn + 0.5, 0), { role = "crate", loose = true })
		Props.barrel(B, f(V(-4.4, 0, 1)), if at.X % 2 < 1 then C(92, 116, 136) else C(142, 96, 62))
	end
end
function Props.barrel(B: any, at: Vector3, tint: Color3)
	B.put("Barrel", at + V(0, 2.1, 0), V(4.2, 3.2, 3.2), tint, if tint.R > tint.B then M.Wood else M.Metal, true, UP, { shape = CYL, role = "barrel" })
end
-- a post and rail fence between two points of the ground (n bays)
function Props.fence(B: any, a: Vector3, b: Vector3, tint: Color3, posts: boolean?)
	local dir = (b - a).Unit
	local turn = math.atan2(-dir.Z, dir.X)
	local pitch = math.asin(math.clamp(dir.Y, -1, 1))
	local rot = A(0, turn, 0) * A(0, 0, pitch)
	for k = 0, 1 do
		B.put("FenceRail", (a + b) / 2 + V(0, 1.7 + k * 1.7, 0), V((b - a).Magnitude, 0.55, 0.45), tint, M.Wood, false, rot)
	end
	for _, p in if posts == false then { a } else { a, b } do
		B.put("Post", p + V(0, 2.1, 0), V(0.9, 5, 0.9), tint:Lerp(BLACK, 0.08), M.Wood)
	end
end
-- a pole with a flag of cloth on it
function Props.flag(B: any, at: Vector3, h: number, turn: number, cloth: Color3)
	B.put("FlagPole", at + V(0, h / 2, 0), V(h, 0.7, 0.7), C(214, 210, 200), M.Metal, false, UP, { shape = CYL, role = "banner_pole" })
	local rot = A(0, turn, 0)
	B.put("Flag", at + V(0, h * 0.76, 0) + rot:PointToWorldSpace(V(h * 0.135 + 0.2, 0, 0)), V(h * 0.27, h * 0.4, 0.3), cloth, M.Fabric, false, rot * A(0, 0, 0.03), { role = "banner_cloth", shadow = true })
end
-- a post with a warm lamp on it; `light`: a real one (few of them)
function Props.lantern(B: any, at: Vector3, color: Color3, light: number?)
	-- (the kit's lamp: a turned iron post, and a cage of iron round the light)
	B.put("LanternPost", at + V(0, 4.6, 0), V(9.4, 0.8, 0.8), C(58, 52, 50), M.Metal, false, UP, { shape = CYL, role = "lamp_post" })
	B.put("LanternCap", at + V(0, 11, 0), V(2.8, 0.6, 2.8), C(52, 48, 50), M.Metal, false, nil, { cover = true })
	local p = B.put("Lantern", at + V(0, 9.9, 0), V(1.7, 1.9, 1.7), color, M.Neon, false, nil, { role = "lantern_cage" })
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
-- a prow: two halves that come to an edge. from: its foot's middle; w across, tall, long
local function prow(B: any, cf: CFrame, name: string, w: number, tall: number, long: number, color: Color3, mat: any, solid: boolean?, o: any?)
	local q = if o then table.clone(o) else {}
	q.wedge = true
	for s = -1, 1, 2 do
		B.put(name, cf:PointToWorldSpace(V(s * w / 4, 0, -long / 2)), V(tall, w / 2, long), color:Lerp(BLACK, if s == 1 then 0 else 0.05), mat, solid, cf.Rotation * A(0, 0, -s * pi / 2), q)
	end
end
Props.prow = prow
-- a small cutter: a hull that comes to an edge, bulwarks that rise to the bow, a wheelhouse with glass
-- round it, a mast and its boom, tyres down her sides. tilt: wrecked
function Props.boat(B: any, at: Vector3, turn: number, hull: Color3, tilt: number?)
	local cf = CFrame.new(at) * A(0, turn, tilt or 0)
	local R = cf.Rotation
	local lamp: BasePart? = nil
	B.within("Boat", function()
		local function put(name: string, p: Vector3, size: Vector3, col: Color3, mat: any, solid: boolean?, rot: CFrame?, o: any?): BasePart
			local q = if o then table.clone(o) else {}
			if q.cover == nil then
				q.cover = true
			end
			return B.put(name, cf:PointToWorldSpace(p), size, col, mat, solid, R * (rot or CFrame.identity), q)
		end
		local WHITEP, dark = C(238, 236, 226), hull:Lerp(BLACK, 0.42)
		B.put("BoatMesh", cf:PointToWorldSpace(V(0, 6.6, -3)), V(13.6, 17, 40), hull, M.Metal, false, R, { ghost = true, role = "boat_cutter" })
		put("Hull", V(0, 1.6, 5), V(13, 7, 24), hull, M.Metal, true, nil, { shadow = true })
		put("Keel", V(0, -1.2, 5), V(10, 3, 23), dark, M.Metal, true)
		prow(B, cf * CFrame.new(0, 1.6, -7), "Bow", 13, 7, 15, hull, M.Metal, true, { shadow = true, cover = true })
		prow(B, cf * CFrame.new(0, -1.2, -6.5), "Keel", 10, 3, 12, dark, M.Metal, false, { cover = true })
		prow(B, cf * CFrame.new(0, 4.3, -7), "Stripe", 13.5, 1.1, 15.6, C(236, 238, 236), M.SmoothPlastic, false, { cover = true })
		put("Stripe", V(0, 4.3, 5), V(13.5, 1.1, 24.4), C(236, 238, 236), M.SmoothPlastic)
		put("Deck", V(0, 5.2, 4.6), V(12, 0.6, 23), C(160, 126, 92), M.WoodPlanks, true)
		prow(B, cf * CFrame.new(0, 5.2, -6.9), "Deck", 11.6, 0.6, 13, C(160, 126, 92), M.WoodPlanks, true, { cover = true })
		for s = -1, 1, 2 do
			-- (the bulwark: level along her side, and up to the bow)
			put("Bulwark", V(s * 6.1, 6.6, 5), V(0.7, 2.6, 24), hull:Lerp(WHITE, 0.06), M.Metal, true)
			local a, b = V(s * 6.1, 6.9, -7), V(s * 0.5, 7.9, -21)
			put("Bulwark", (a + b) / 2, V(0.7, 3.2, (b - a).Magnitude), hull:Lerp(WHITE, 0.06), M.Metal, true, CFrame.lookAt(Vector3.zero, b - a))
			for k = 0, 2 do
				put("Tyre", V(s * 6.9, 2.4, -4 + k * 8.4), V(1.2, 3.6, 3.6), C(42, 42, 46), M.Rubber or M.Fabric, false, nil, { shape = CYL })
			end
		end
		put("Bulwark", V(0, 6.6, 16.7), V(12.6, 2.6, 0.7), hull:Lerp(WHITE, 0.06), M.Metal, true)
		put("Wheelhouse", V(0, 9.2, 8), V(8.6, 7.6, 9), WHITEP, M.Metal, true, nil, { shadow = true })
		put("BridgeGlass", V(0, 10.9, 8), V(8.9, 2.5, 9.3), C(60, 92, 110), M.Glass)
		put("WheelRoof", V(0, 13.4, 7.6), V(10, 0.7, 11), hull, M.Metal, true)
		put("BoatDoor", V(2, 8.6, 12.6), V(2.8, 5.6, 0.4), hull:Lerp(BLACK, 0.2), M.Metal)
		put("Mast", V(0, 18.6, 6), V(10, 0.7, 0.7), C(66, 70, 78), M.Metal, false, UP, { shape = CYL })
		put("Boom", V(0, 9.7, -4.6), V(0.5, 0.5, 17), C(66, 70, 78), M.Metal, false, A(0.5, 0, 0))
		put("Winch", V(0, 6.5, -4), V(4, 2, 2), C(80, 88, 98), M.Metal, true, nil, { shape = CYL })
		lamp = put("MastLamp", V(0, 24.2, 6), V(1.4, 1.4, 1.4), C(255, 206, 120), M.Neon, false, nil, { cover = false })
		-- (what lies on her deck is there whichever way she is drawn)
		B.put("Crate", cf:PointToWorldSpace(V(-3.4, 7, 14.6)), V(3, 3, 3), C(142, 108, 72), M.WoodPlanks, false, R * A(0, 0.2, 0), { role = "crate", loose = true })
		B.put("Net", cf:PointToWorldSpace(V(3.4, 6.4, -7)), V(4.6, 2, 4), C(74, 128, 120), M.Fabric, false, R * A(0.1, 0.4, 0.1), { role = "wax_swell" })
	end)
	return lamp
end
-- the small things of a quay: a rowing boat, a crab pot, a handcart (the kit's; nothing where it has none)
function Props.rowboat(B: any, at: Vector3, turn: number, hull: Color3, tilt: number?)
	if Land.has("boat_row") then
		B.put("RowBoat", at + V(0, 1.2, 0), V(5, 2.6, 13), hull, M.Wood, true, A(0, turn, tilt or 0), { role = "boat_row", shadow = true })
	end
end
function Props.crabpot(B: any, at: Vector3, turn: number, tint: Color3)
	if Land.has("crab_pot") then
		B.put("CrabPot", at + V(0, 1.2, 0), V(4, 2.4, 4), tint, M.Fabric, false, A(0, turn, 0), { role = "crab_pot", clear = 0 })
	end
end
function Props.handcart(B: any, at: Vector3, turn: number)
	if Land.has("handcart") then
		B.put("Handcart", at + V(0, 2.3, 0), V(5, 4.6, 10), C(140, 104, 70), M.WoodPlanks, false, A(0, turn, 0), { role = "handcart", shadow = true })
	end
end
-- a windmill: a round tower, a thatched cap, a hub and four sails of cloth on their lattice, turned to `face`
-- (radians). o = { h, w, wall, cap, cloth, roll }
function Props.mill(B: any, at: Vector3, face: number, o: any)
	local f = frame(at, face)
	local R = A(0, face, 0)
	local near = B.close(at, 60)
	local h, w = o.h or 34, o.w or 15
	local wall, cap = o.wall or C(248, 244, 234), o.cap or C(176, 88, 66)
	B.drum("MillFoot", at + V(0, h * 0.29, 0), w, h * 0.62, wall, M.Plaster, true, { shadow = true })
	B.drum("MillBand", at + V(0, h * 0.61, 0), w * 0.94, 1.2, cap:Lerp(BLACK, 0.3), M.Wood)
	B.drum("MillBody", at + V(0, h * 0.77, 0), w * 0.8, h * 0.34, wall:Lerp(BLACK, 0.03), M.Plaster, true)
	B.put("MillCap", at + V(0, h * 1.01, 0), V(w * 1.02, h * 0.26, w * 1.02), cap, M.Slate, false, R, kit(near, "pine_tier", { shadow = true }))
	B.put("MillCap", at + V(0, h * 1.13, 0), V(w * 0.5, h * 0.12, w * 0.5), cap:Lerp(BLACK, 0.1), M.Slate, false, R * A(0, pi / 4, 0), kit(near, "pine_tier"))
	B.put("MillDoor", f(V(0, 3.9, w * 0.49)), V(4, 7.6, 0.8), o.door or C(92, 120, 132), M.Wood, false, R)
	B.put("MillStep", f(V(0, 0.5, w * 0.49 + 1.4)), V(6, 1.2, 3), C(150, 144, 136), M.Slate, true, R)
	for s = -1, 1, 2 do
		B.put("MillWindow", f(V(s * w * 0.34, h * 0.46, w * 0.35)), V(2.2, 3, 0.7), C(58, 70, 84), M.Glass, false, R * A(0, s * 0.78, 0))
	end
	local hub = V(0, h * 0.9, w * 0.4 + 2.2)
	B.put("MillHub", f(hub), V(4.6, 3, 3), DARKWOOD, M.Wood, false, R * A(0, pi / 2, 0), { shape = CYL })
	local long = h * 0.66
	for q = 0, 3 do
		local a = q * pi / 2 + (o.roll or 0.35)
		local lie = A(0, 0, a - pi / 2)
		-- (an arm, the bars across it and the cloth laced to them: all on one side of the arm, as they are)
		local function sail(p: Vector3): Vector3
			return f(hub + V(0, 0, 1.6) + lie:PointToWorldSpace(p))
		end
		B.within("Sail", function()
			local _ = near and B.put("SailMesh", sail(V(1.7, long * 0.54, 0)), V(5.4, long, 0.9), o.cloth or C(252, 244, 224), M.Fabric, false, R * lie, { ghost = true, role = "mill_sail" })
			B.put("MillArm", sail(V(0, long * 0.52, -0.3)), V(0.9, long * 1.04, 0.7), DARKWOOD, M.Wood, false, R * lie, { cover = true })
			B.put("MillSail", sail(V(2.2, long * 0.58, 0.1)), V(4, long * 0.78, 0.25), o.cloth or C(252, 244, 224), M.Fabric, false, R * lie, { shadow = true, cover = true })
			for k = 0, 1 do
				B.put("SailBar", sail(V(1.9, long * (0.36 + k * 0.42), 0.3)), V(5, 0.4, 0.4), C(120, 92, 66), M.Wood, false, R * lie, { cover = true })
			end
		end)
	end
end
-- a quay crane: a lattice mast, a jib over the water with its cab, weights and hook
function Props.crane(B: any, at: Vector3, turn: number, h: number, jib: number, tint: Color3)
	local f = frame(at, turn)
	B.put("CraneFoot", at + V(0, 0.8, 0), V(9, 2.6, 9), C(150, 146, 140), M.Concrete, true, A(0, turn, 0), { shadow = true })
	B.put("CraneMast", at + V(0, h / 2 + 1.6, 0), V(3.6, h, 3.6), tint, M.Metal, true, A(0, turn, 0), { shadow = true, role = "crane_mast" })
	B.put("CraneArm", f(V(jib * 0.3, h + 2, 0)), V(jib, 3.6, 3.6), tint, M.Metal, false, A(0, turn, 0), { shadow = true, role = "crane_jib" })
end
-- a market stall: a counter with sacks before it, trays of what the boats brought, a striped awning
function Props.stall(B: any, at: Vector3, turn: number, cloth: Color3, wares: { Color3 })
	local f = frame(at, turn)
	local R = A(0, turn, 0)
	B.put("Counter", f(V(0, 1.7, 0)), V(10, 3.4, 4.6), C(130, 96, 64), M.Wood, true, R, { shadow = true, role = "stall_counter" })
	for k, c in wares do
		B.put("Tray", f(V((k - (#wares + 1) / 2) * 2.9, 3.85, -0.6)), V(2.7, 0.9, 3), c, M.SmoothPlastic, false, R, { role = "stall_tray" })
	end
	for s = -1, 1, 2 do
		B.put("StallPole", f(V(s * 4.7, 4.2, 2)), V(0.45, 8.2, 0.45), DARKWOOD, M.Wood, false, R)
	end
	B.put("Canopy", f(V(0, 8.3, 0)), V(12, 0.4, 6.4), cloth, M.Fabric, false, R, { shadow = true, role = "stall_canopy" })
end
-- nets hung over a rail to dry
function Props.nets(B: any, a: Vector3, b: Vector3, tints: { Color3 })
	local dir = (b - a).Unit
	local turn = math.atan2(-dir.Z, dir.X)
	local len = (b - a).Magnitude
	local n = #tints
	if Land.has("net_rack") then
		-- (the kit's racks, end to end; from afar a rail with nets on it)
		for k, c in tints do
			B.within("NetRack", function()
				local mid, R = a:Lerp(b, (k - 0.5) / n), A(0, turn, 0)
				B.put("RackMesh", mid + V(0, 4.5, 0), V(len / n * 0.94, 9, 3), c, M.Fabric, false, R, { ghost = true, role = "net_rack" })
				for s = -1, 1, 2 do
					B.put("RackPost", mid + R:PointToWorldSpace(V(s * len / n * 0.44, 4.4, 0)), V(0.8, 9, 0.8), DARKWOOD, M.Wood, false, R, { cover = true })
				end
				B.put("DryingNet", mid + V(0, 5.6, 0), V(len / n * 0.84, 5.6, 0.3), c, M.Fabric, false, R * A(0.12, 0, 0), { cover = true, clear = 0.25 })
			end)
		end
		return
	end
	for k = 0, n do
		B.put("RackPost", a:Lerp(b, k / n) + V(0, 4.6, 0), V(0.8, 9.6, 0.8), DARKWOOD, M.Wood)
	end
	B.put("RackRail", (a + b) / 2 + V(0, 8.8, 0), V(len + 2, 0.6, 0.6), DARKWOOD, M.Wood, false, A(0, turn, 0))
	for k, c in tints do
		local mid = a:Lerp(b, (k - 0.5) / n)
		B.put("DryingNet", mid + V(0, 7.6, 0), V(len / n * 0.9, 1.6, 4.6), c, M.Fabric, false, A(0, turn, 0), { role = "web_canopy" })
	end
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
		land.breathe()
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

-- ── the ground along the ways ────────────────────────────────────────────────────
-- A path is one flat slab; this is what feet and weather have done to it: a worn track down its
-- middle, turf creeping over its edges, stones, and what grows beside it.
-- o = { step, turf = fn(x, z) -> Color3, track = Color3?, stone = Color3, grow = fn(at, h, x, z), skip = { [id] } }
function Props.trail(B: any, land: any, o: any)
	local up3 = V(0, 1, 0)
	for pi2, p in land.paths do
		if p.cave or p.bridge or o.skip and o.skip[p.id] then
			continue
		end
		local wide = p.w > 40
		for i = 1, #p.nodes - 1 do
			local a, b = p.nodes[i], p.nodes[i + 1]
			local flat = V(b[1] - a[1], 0, b[3] - a[3])
			local len = flat.Magnitude
			local dir = flat.Unit
			local side = V(dir.Z, 0, -dir.X)
			local n = math.max(1, math.floor(len / o.step + 0.5))
			for k = 1, n do
				land.breathe()
				local t = (k - 0.5) / n
				local h = hash(k, i, pi2 * 7)
				local function on(q: number, lat: number): Vector3
					local x, z = a[1] + (b[1] - a[1]) * q + side.X * lat, a[3] + (b[3] - a[3]) * q + side.Z * lat
					local _, y = Land.onPath(p, a[1] + (b[1] - a[1]) * q, a[3] + (b[3] - a[3]) * q)
					return V(x, y, z)
				end
				local e = math.min(0.4, 5 / len)
				local fore, back = on(math.min(1, t + e), 0), on(math.max(0, t - e), 0)
				local lay = CFrame.lookAt(Vector3.zero, fore - back)
				local nrm = lay.UpVector
				local mid = on(t, 0)
				-- another path crosses here: leave the crossing alone
				local crossed = false
				for _, other in land.paths do
					if other ~= p and not other.cave and not other.bridge and Land.onPath(other, mid.X, mid.Z) < other.w / 2 + p.w / 2 then
						crossed = true
						break
					end
				end
				-- (one trodden line that wanders: each piece goes on where the last one ends)
				local sway = math.noise((i * 9 + k) * 0.37, pi2 * 7.3) * p.w * (if wide then 0.5 else 0.3)
				local base = p.look or C(150, 126, 92)
				B.put("Track", on(t, sway) + nrm * (0.01 + (k % 2) * 0.06), -- (no two level where they overlap)
					 V(p.w * (if wide then 0.2 else 0.36) * (0.94 + h * 0.12), 0.2, len / n * 1.04), base:Lerp(C(74, 58, 44), 0.1 + h * 0.02), p.mat or M.Ground, false, lay)
				if crossed then
					continue
				end
				for s = -1, 1, 2 do
					local hs = hash(k * s, i, pi2)
					local lat = s * (p.w / 2 - 0.6 + hs * 2.2)
					local x, z = mid.X + side.X * lat, mid.Z + side.Z * lat
					local level = math.abs(land.ledge(x + side.X * s * 6, z + side.Z * s * 6) - mid.Y) < 3.4
					-- (turf over the edge where the ground is level with it; fallen stone where it isn't)
					-- (loose ground, sand or salt, has no turf: o.turf says nil)
					local turf = o.turf(x, z)
					if level or hs < 0.45 then
						if turf and hs < 0.62 then
							B.put("Verge", on(t + (hs - 0.5) * 0.4 / n, lat) - nrm * 0.02, V(2.6 + hs * 3.4, 0.3, 11 + hash(i, k, s) * 9), turf, M.Grass, false, lay * A(0, (hash(s, k, i) - 0.5) * 0.3, 0))
						end
					else
						local r = 1.6 + hs * 2.6
						if hash(i, k * s, 19) < 0.5 then
							o.grow(on(t - (hs - 0.5) * 0.7 / n, lat - s * 3.4), hash(i, k * s, 23), x, z) -- (at the foot of a wall)
						end
						r *= if o.rocks then 0.66 else 1
						B.put(if o.rocks then "Boulder" else "Pebble", on(t + (hs - 0.5) * 0.5 / n, lat - s * 1.6) + up3 * r * 0.24, V(r * 1.5, r, r * 1.2), o.stone:Lerp(BLACK, hs * 0.2), M.Slate, false, A(0.2, hs * 9, 0.1))
					end
					if level and hash(i * s, k, 13) < 0.66 then
						local far = s * (p.w / 2 + 4 + hash(k, i * s, 3) * 9)
						local gx, gz = mid.X + side.X * far, mid.Z + side.Z * far
						gx, gz = land.settle(gx, gz, 3)
						local gy = land.top(gx, gz)
						-- (not on the lip of a drop: what grows there is a few studs wide)
						local firm = land.isLand(gx, gz) and not land.roofed(gx, gz) and math.abs(gy - mid.Y) < 3.6
						for q = 0, 3 do
							firm = firm and gy - land.ledge(gx + (q % 2 * 2 - 1) * 5, gz + (math.floor(q / 2) * 2 - 1) * 5) < 9
						end
						if firm then
							o.grow(V(gx, gy, gz), hash(gx, gz, 17), gx, gz)
						end
					end
				end
				if h < (if wide then 0.8 else 0.26) then
					local r = 0.8 + h * 1.7
					B.put(if o.rocks then "Boulder" else "Pebble", on(t, -sway * 1.5 + (h - 0.3) * p.w * 0.4) + up3 * r * 0.2, V(r * 1.5, r, r * 1.3), o.stone:Lerp(WHITE, h * 0.2), M.Slate, false, A(0.1, h * 20, 0.2))
				end
			end
		end
	end
end

-- ── a chamber's bones ────────────────────────────────────────────────────────────
-- Ribs that spring from the floor and meet under the vault, steps round the wall, and between the
-- ribs whatever `bay` puts there. Nothing stands in a way in.
-- o = { ribs, color, vein = Color3?, thick, steps = { { r, h, d } }, stepColor, mat, bay = fn(at, turn, k, a) }
function Props.vault(B: any, land: any, room: any, o: any)
	local function open(x: number, z: number, m: number): boolean
		for _, p in land.paths do
			if p.cave and Land.onPath(p, x, z) < p.w / 2 + m then
				return false
			end
		end
		return land.roofed(x, z)
	end
	local H = room.height
	local n = o.ribs
	local thick = o.thick or 7
	for k = 0, n - 1 do
		land.breathe()
		local a = k / n * pi * 2 + (o.turn or 0)
		local c, s = math.cos(a), math.sin(a)
		local function at(r: number, y: number): Vector3
			return V(room.x + c * room.rx * r, room.floor + H * y, room.z + s * room.rz * r)
		end
		local foot = at(0.93, 0)
		if open(foot.X, foot.Z, thick) then
			local pts = { at(0.95, -0.03), at(0.85, 0.5), at(0.6, 0.76), at(0.32, 0.95) }
			for i = 1, 3 do
				local p, q = pts[i], pts[i + 1]
				local w = thick * (1.25 - i * 0.22)
				local cf = CFrame.lookAt(Vector3.zero, q - p)
				-- (a rib with its joints: the mesh stands along its Y, so the part does too)
				B.put("Rib", (p + q) / 2, V(w, (q - p).Magnitude + w * 0.7, w * 1.25), o.color:Lerp(WHITE, i * 0.05), o.mat or M.Slate, i == 1, cf * A(pi / 2, 0, 0), kit(i < 3, "vault_rib"))
				if o.vein and i < 3 then
					B.put("RibVein", (p + q) / 2 - cf.UpVector * (if cf.UpVector.X * c + cf.UpVector.Z * s > 0 then w * 0.6 else -w * 0.6), V(w * 0.22, w * 0.3, (q - p).Magnitude * 0.86), o.vein, M.Neon, false, cf)
				end
			end
		end
		-- the bay between this rib and the next
		local b = a + pi / n
		local bx, bz = room.x + math.cos(b) * room.rx * 0.92, room.z + math.sin(b) * room.rz * 0.92
		if o.bay and open(bx, bz, 13) then
			o.bay(V(bx, room.floor, bz), math.atan2(room.x - bx, room.z - bz), k, b)
		end
	end
	for _, st in o.steps or {} do
		local m = math.ceil((room.rx + room.rz) * pi * st[1] / 30)
		for k = 0, m - 1 do
			local a = (k + 0.5) / m * pi * 2
			local x, z = room.x + math.cos(a) * room.rx * st[1], room.z + math.sin(a) * room.rz * st[1]
			if open(x, z, 15) and land.floor(x, z) <= room.floor + 0.5 then
				B.put("RoomStep", V(x, room.floor + st[2] / 2 - 0.5, z), V(33, st[2] + 1, st[3]), o.stepColor:Lerp(BLACK, hash(k, st[2]) * 0.16), o.mat or M.Slate, true, A(0, math.atan2(room.x - x, room.z - z), 0))
			end
		end
	end
end

-- ── a tunnel's frames ── a rib up each wall and one across the roof, every so many studs of a way
-- under ground, wherever it isn't in a chamber. o = { every, color, vein, mat }
function Props.tunnels(B: any, land: any, o: any)
	for _, p in land.paths do
		if not p.cave then
			continue
		end
		for i = 1, #p.nodes - 1 do
			local a, b = p.nodes[i], p.nodes[i + 1]
			local flat = V(b[1] - a[1], 0, b[3] - a[3])
			local dir = flat.Unit
			local side = V(dir.Z, 0, -dir.X)
			local n = math.floor(flat.Magnitude / o.every)
			for k = 1, n do
				land.breathe()
				local t = (k - 0.5) / n
				local x, z = a[1] + (b[1] - a[1]) * t, a[3] + (b[3] - a[3]) * t
				local y, roof = a[2] + (b[2] - a[2]) * t, land.ceiling(x, z)
				local inRoom = false
				for _, r in land.spec.rooms or {} do
					inRoom = inRoom or ((x - r.x) / (r.rx + 6)) ^ 2 + ((z - r.z) / (r.rz + 6)) ^ 2 < 1
				end
				if not roof or inRoom or roof - y < 10 or roof - y > 60 then
					continue
				end
				local wide = {}
				for s = -1, 1, 2 do
					local q = p.w / 2 - 1
					while q < p.w / 2 + 22 and land.roofed(x + side.X * s * (q + 1.5), z + side.Z * s * (q + 1.5)) do
						q += 1.5
					end
					wide[s] = q
				end
				local turn = math.atan2(dir.X, dir.Z)
				for s = -1, 1, 2 do
					local at = V(x, 0, z) + side * s * wide[s]
					B.put("RibPost", V(at.X, (y + roof) / 2 - 1, at.Z), V(4, roof - y + 5, 4.6), o.color, o.mat, false, A(0, turn, 0))
					if k % 2 == 0 then
						B.put("RibVein", V(at.X, y + (roof - y) * 0.5, at.Z) - side * s * 2, V(0.7, (roof - y) * 0.55, 1), o.vein, M.Neon, false, A(0, turn, 0))
					end
				end
				local mid = V(x, roof - 0.6, z) + side * (wide[1] - wide[-1]) / 2
				B.put("TunnelRib", mid, V(wide[1] + wide[-1] + 4, 3.4, 4.2), o.color:Lerp(BLACK, 0.1), o.mat, false, A(0, turn, 0))
			end
		end
	end
end

-- ── the sea round an island ────────────────────────────────────────────────────
-- the water to the horizon, a shelf under it you can wade, the reef that rings the shallows
-- (rocks, with a gap where the boats come in), stacks beyond it and far headlands in the haze.
-- o = { color, shelf, rock, top, gap = { x, z, r }, stacks = n, east = the water's own east edge, free = function(x, z) -> true
-- where none of it stands }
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
			-- (o.hole = { x0, z0, x1, z1 }: no sea there. An island's own basin, ringed by its land, whose
			-- water is not the sea's: SaltwindIsland's drowned town)
			local h = o.hole
			local list = { { x0, z0, x1, z1 } }
			if h and h[1] > x0 and h[3] < x1 and h[2] > z0 and h[4] < z1 then
				list = { { x0, z0, x1, h[2] }, { x0, h[4], x1, z1 }, { x0, h[2], h[1], h[4] }, { h[3], h[2], x1, h[4] } }
			end
			for _, q in list do
				if q[3] - q[1] > 40 and q[4] - q[2] > 40 then
					B.put("Water", V((q[1] + q[3]) / 2, -0.75, (q[2] + q[4]) / 2), V(q[3] - q[1], 0.5, q[4] - q[2]), o.color, M.SmoothPlastic, false)
					B.put("SeaBed", V((q[1] + q[3]) / 2, -6.5, (q[2] + q[4]) / 2), V(q[3] - q[1], 5, q[4] - q[2]), o.shelf, M.Sand, true)
				end
			end
		end
	end
	-- (every sheet of water is one colour and not see-through, so no join shows from the air; the
	-- shallows are a thin lighter skin over it, in steps that follow the coast. A group of their own:
	-- they come and go with whoever is near, the sea is always there)
	B.group("Shallows")
	for band = 1, 2 do
		local cell = 56
		for j = -math.ceil((hz + 150) / cell), math.ceil((hz + 150) / cell) do
			land.breathe()
			local from = nil
			for i = -math.ceil((hx + 150) / cell), math.ceil((hx + 150) / cell) + 1 do
				local d = spec.inside(i * cell, j * cell) + (hash(i, j, 31) - 0.5) * 26
				local wet = d > (if band == 1 then -112 else -52) and d < 34
				if wet and not from then
					from = i
				elseif from and not wet then
					B.put("Shallows", V((from + i - 1) / 2 * cell, -0.52 + band * 0.12, j * cell), V((i - from) * cell, 0.1, cell), o.color:Lerp(C(150, 226, 214), band * 0.17), M.SmoothPlastic, false)
					from = nil
				end
			end
		end
	end
	-- open water beyond, as far as anybody can see (no bed: nobody gets there); where the water has
	-- to stop, on the city's side, the mainland's hills stand in the haze
	B.group("Offing")
	local xs = { -8925, -6925, -4925, -2925, -975, 975, math.min(2925, o.east or 2925) }
	local zs = { -6925, -4925, -2925, -975, 975, 2925, 4925, 6925, 8925 }
	for i = 1, #xs - 1 do
		for j = 1, #zs - 1 do
			local z0, z1 = zs[j], zs[j + 1]
			if o.north then
				z0 = math.max(z0, o.north)
			end
			local inner = i >= 4 and j >= 3 and j <= 5
			if not inner and z1 - z0 > 40 and xs[i + 1] > xs[i] then
				B.put("Water", V((xs[i] + xs[i + 1]) / 2, -0.75, (z0 + z1) / 2), V(xs[i + 1] - xs[i], 0.5, z1 - z0), o.color, M.SmoothPlastic, false)
			end
		end
	end
	local haze = C(150, 172, 196)
	-- (mountains: great blocks standing on an edge, so their outline is slopes; a step or two on the
	-- shoulders; the further back, the paler)
	local function hills(x0: number, z0: number, x1: number, z1: number, seed: number, tall: number)
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local turn = math.atan2(x1 - x0, z1 - z0)
		local out = V(math.cos(turn), 0, -math.sin(turn))
		local function peak(t: number, back: number, h: number, tilt: number, tint: Color3, mat: any)
			local s = h * 1.7
			local reach = s / 2 * (math.cos(tilt) + math.sin(tilt)) -- (from its middle to its top corner)
			local at = V(x0 + (x1 - x0) * t, h - reach, z0 + (z1 - z0) * t) + out * back
			B.put("FarHill", at, V(50, s, s), tint, mat, false, A(0, turn, 0) * A(tilt, 0, 0))
		end
		local n = math.floor(len / 410)
		for k = 0, n do
			local t = (k + (hash(k, seed) - 0.5) * 0.5) / n
			local h = (150 + hash(k, seed, 5) ^ 2 * 230) * tall
			local tilt = 0.5 + hash(k, seed, 7) * 0.55
			local blue = o.rock:Lerp(haze, 0.7 + hash(k, seed, 8) * 0.08)
			peak(t, 85, h, tilt, blue, M.Slate)
			-- its shoulders, each a step lower and a little nearer
			for s2 = -1, 1, 2 do
				peak(t + s2 * h * (0.42 + hash(k, s2, seed) * 0.2) / len, 60 + s2 * 6, h * (0.5 + hash(k, s2, seed + 3) * 0.2), 0.4 + hash(k, s2, seed + 5) * 0.75, blue:Lerp(o.rock, 0.1), M.Slate)
			end
			-- wooded hills in front of them
			peak(t + (hash(k, seed, 2) - 0.5) * 160 / len, 16, (60 + hash(k, seed, 3) * 50) * tall, 0.6 + hash(k, seed, 4) * 0.4, o.top:Lerp(haze, 0.5 + hash(k, seed, 6) * 0.12), M.Grass)
			peak(t + 150 / len, 0, (44 + hash(k, seed, 9) * 34) * tall, 0.55 + hash(k, seed, 10) * 0.45, o.top:Lerp(haze, 0.42 + hash(k, seed, 11) * 0.12), M.Grass)
		end
		-- the shore they stand on, in low steps
		local m = math.floor(len / 420)
		for k = 0, m do
			local t = k / m
			local h = (16 + hash(k, seed, 12) * 20) * math.sqrt(tall)
			B.put("FarHill", V(x0 + (x1 - x0) * t, h / 2 - 8, z0 + (z1 - z0) * t) - out * (12 + hash(k, seed, 13) * 26), V(70, h + 16, 440), o.top:Lerp(haze, 0.38), M.Grass, false, A(0, turn + (hash(k, seed, 14) - 0.5) * 0.12, 0))
		end
	end
	if o.east then
		hills(o.east - 110, o.north or -6925, o.east - 110, 8925, 61, 0.5)
	end
	if o.north then
		hills(-8925, o.north + 110, o.east or 2925, o.north + 110, 62, 1)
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
		land.breathe()
		while r > 60 and spec.inside(c * r, s * r) < -off do
			r -= 12
		end
		local x, z = c * r, s * r
		if o.gap and (x - o.gap.x) ^ 2 + (z - o.gap.z) ^ 2 < o.gap.r ^ 2 or o.free and o.free(x, z) or o.east and x > o.east - 40 or o.north and z < o.north + 40 then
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
				B.put("Foam", V(x, -0.35, z), V(w * 1.7, 0.5, w * 1.2), C(222, 242, 244), M.SmoothPlastic, false, A(0, -a + 1.4, 0), { clear = 0.45 })
			end
		end
	end
	B.group("Horizon")
	for k = 1, o.stacks or 16 do
		local a = k / (o.stacks or 16) * pi * 2 + hash(k, 8) * 0.3
		local r = math.max(hx, hz) + 420 + hash(k, 9) * 700
		local x, z = math.cos(a) * r, math.sin(a) * r
		if o.east and x > o.east - 200 or o.north and z < o.north + 160 or o.gap and math.abs(x - o.gap.x) < 150 and z > 0 or o.free and o.free(x, z) then
			continue
		end
		local big = k % 4 == 0
		local w = if big then 170 + hash(k, 1) * 90 else 34 + hash(k, 1) * 40
		local h = if big then 90 + hash(k, 2) * 80 else 30 + hash(k, 2) * 60
		local col = o.rock:Lerp(C(150, 172, 196), 0.42 + hash(k, 3) * 0.16)
		-- (an islet far out: blocks standing on an edge in the water, so its outline is slopes)
		local turn = hash(k, 4) * 3
		local side = V(math.cos(turn), 0, -math.sin(turn))
		for q = 0, if big then 2 else 1 do
			local hq = h * (1 - q * 0.3) * (if big then 1.1 else 1.25)
			local tilt = 0.52 + hash(k, q, 6) * 0.5
			local s2 = hq * (if big then 2.1 else 1.5)
			local reach = s2 / 2 * (math.cos(tilt) + math.sin(tilt))
			B.put("FarRock", V(x, hq - reach, z) + side * ((q % 2 * 2 - 1) * math.min(q, 1) * w * 0.42), V(w * 0.55, s2, s2), col:Lerp(WHITE, q * 0.05), M.Slate, false, A(0, turn, 0) * A(tilt, 0, 0))
		end
	end
end
-- surf along the shore: pale strips where the sand meets the water
function Props.surf(B: any, land: any, every: number)
	local c = land.cell
	local n = 0
	for j = -land.nz, land.nz - 1 do
		land.breathe()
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
