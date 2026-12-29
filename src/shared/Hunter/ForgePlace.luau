--[[
	THE FORGE AND THE ENCHANTING CIRCLE, AS PLACES (BitLeveling). One builder for everywhere they
	stand: the market smithy, your home, your own workshop (it grows with its tier), and the stage
	the Forge screen looks at (client/UI/ForgeStage). Plain parts, no meshes, no assets. The weapons
	on its wall are the game's own: here are only their hooks, client/WeaponRacks hangs them there.

		ForgePlace.forge(parent, at, tier, opts) -> set
			at: CFrame, the floor under the anvil; the open side is +Z, the back wall -Z
			tier 1..3: a brick hearth and a stump anvil; a copper hood and a stone anvil block; pillars
			    with running metal, a hoist and a great wheel
			opts: { walls = true (the back wall and floor), lights = true, far = false (a few big
			    shapes only) }
			set: { model, tier, hooks = { CFrame } (Hunter/WeaponStand's `hang`; drop: its `room`; kind: the set to pick from), anvil (CFrame of the anvil's top, X along it), smith (CFrame of the feet
			    behind it, looking out), fire, trough (Vector3), coals = { parts that glow } }
		ForgePlace.stall(parent, at, tier, { room, sign, far, lights }) -> set
			the small forge of a street stall, or of a corner of a room
		ForgePlace.circle(parent, at, opts) -> set
			opts: { slots = 1..6, lights, stones = true (the standing stones), far }
			set: { model, sockets = { CFrame }, over (CFrame where the weapon floats), ring = { parts } }
		ForgePlace.crystal(parent, at, color, level, size?) -> { parts }    a stone in a socket
		ForgePlace.SMITH, .says(kind, seed), .hammer(rig)   the smith: her name, look, lines, hammer
		ForgePlace.triangles(model) -> number      what it costs to draw

	Triangles: a forge is about 2,200 / 2,800 / 3,600 by tier, a circle about 2,600; far ones under 300.
	(One stands near you at a time: a stall's set is drawn whole only close by, client/ForgeSets.)
]]

local ForgePlace = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad

local IRON = C(52, 55, 62)
local IRON_HI = C(92, 97, 108)
local STEEL = C(142, 150, 166)
local BRICK = C(92, 56, 46)
local STONE = C(78, 78, 84)
local STONE_LO = C(50, 50, 56)
local WOOD = C(92, 62, 40)
local WOOD_LO = C(58, 38, 26)
local LEATHER = C(74, 46, 34)
local COPPER = C(178, 104, 64)
local BRASS = C(196, 150, 78)
local COAL = C(26, 22, 24)
local EMBER = { C(255, 176, 74), C(255, 122, 38), C(232, 74, 28), C(255, 208, 120) }

-- a fixed "roll" per place, so a forge is the same every time it's built
local function hash(i: number, salt: number?): number
	return ((i * 7919 + (salt or 0) * 104729 + 31) % 997) / 997
end

local function maker(model: Instance, at: CFrame)
	return function(name: string, pos: Vector3, size: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?, shape: string?, solid: boolean?): BasePart
		local p: any
		if shape == "wedge" then
			p = Instance.new("WedgePart")
		else
			p = Instance.new("Part")
			if shape == "ball" then
				p.Shape = Enum.PartType.Ball
			elseif shape == "rod" then
				p.Shape = Enum.PartType.Cylinder
			end
		end
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = solid == true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size
		p.CFrame = at * CFrame.new(pos) * (turn or CFrame.new())
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Parent = model
		return p
	end
end
local UP = CFrame.Angles(0, 0, rad(90)) -- (a cylinder stood on its end)

local function lamp(part: BasePart, color: Color3, range: number, brightness: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, brightness
	l.Shadows = false
	l.Parent = part
	return l
end

-- ── the forge ───────────────────────────────────────────────────────────────
local function anvil(b: any, tier: number): CFrame
	if tier >= 2 then
		b("AnvilBlock", V(0, 0.7, 0), V(3.2, 1.4, 2.4), STONE, M.Slate, nil, nil, true)
		b("AnvilBand", V(0, 1.25, 0), V(3.36, 0.22, 2.56), if tier >= 3 then BRASS else COPPER, M.Metal)
	else
		b("AnvilStump", V(0, 0.75, 0), V(1.5, 2.7, 2.7), WOOD, M.Wood, UP, "rod", true)
		b("AnvilBand", V(0, 1.2, 0), V(0.2, 2.82, 2.82), IRON, M.Metal, UP, "rod")
	end
	b("AnvilFoot", V(0, 1.62, 0), V(2.1, 0.32, 1.5), IRON, M.Metal, nil, nil, true)
	b("AnvilWaist", V(0, 2.02, 0), V(1.25, 0.6, 0.9), IRON, M.Metal)
	b("Anvil", V(0.1, 2.58, 0), V(3, 0.62, 1.2), IRON, M.Metal, nil, nil, true)
	b("AnvilFace", V(0.1, 2.91, 0), V(3, 0.06, 1.2), IRON_HI, M.Metal)
	-- the horn: narrowing blocks, and its point
	b("Horn", V(-1.75, 2.66, 0), V(0.8, 0.46, 0.94), IRON, M.Metal)
	b("Horn", V(-2.4, 2.72, 0), V(0.6, 0.34, 0.62), IRON, M.Metal)
	b("Horn", V(-2.85, 2.76, 0), V(0.4, 0.24, 0.34), IRON_HI, M.Metal)
	return CFrame.new(0.1, 2.94, 0)
end

-- lay: { x, z, w (how wide), d (how deep), top (how high its chimney goes) }
local function hearth(b: any, tier: number, coals: { BasePart }, lay: any?)
	local x, z = if lay then lay.x else -6.4, if lay then lay.z else -4.4
	local w = if lay then lay.w elseif tier >= 3 then 6 elseif tier == 2 then 5.4 else 4.8
	local d = if lay then lay.d else 4
	local trim = if tier >= 3 then BRASS elseif tier == 2 then COPPER else IRON
	b("HearthBase", V(x, 1.2, z), V(w, 2.4, d), BRICK, M.Brick, nil, nil, true)
	b("HearthLip", V(x, 2.52, z), V(w + 0.4, 0.3, d + 0.4), STONE, M.Slate, nil, nil, true)
	b("AshMouth", V(x, 0.8, z + d / 2 + 0.02), V(1.6, 1, 0.1), COAL, M.Slate)
	table.insert(coals, b("AshGlow", V(x, 0.55, z + d / 2 + 0.06), V(1.2, 0.3, 0.08), EMBER[2], M.Neon))
	b("FireBed", V(x, 2.7, z), V(w - 1, 0.1, d - 1.1), COAL, M.Slate)
	local n = if tier >= 2 then 12 else 9
	for i = 1, n do
		local cx = (hash(i, 1) - 0.5) * (w - 1.8)
		local cz = (hash(i, 2) - 0.5) * (d - 1.9)
		local hot = hash(i, 3)
		local s = 0.42 + hash(i, 4) * 0.4
		local p = b("Coal", V(x + cx, 2.82 + s * 0.2, z + cz), V(s, s * 0.7, s * 0.9), if hot > 0.3 then EMBER[1 + i % 3] else COAL, if hot > 0.3 then M.Neon else M.Slate, CFrame.Angles(hash(i, 5) * 2, hash(i, 6) * 3, 0.4))
		if hot > 0.3 then
			table.insert(coals, p)
		end
	end
	for i = 1, 3 do
		local hgt = 1 + hash(i, 7) * 0.9
		table.insert(coals, b("Flame", V(x + (i - 2) * w * 0.17, 2.9 + hgt / 2, z - 0.2 + (i % 2) * 0.4), V(0.34, hgt, 0.34), EMBER[1 + i % 2], M.Neon, CFrame.Angles(0, rad(45), rad((i - 2) * -7))))
	end
	-- the hood and its chimney
	for _, s in { -1, 1 } do
		b("HearthPost", V(x + s * (w / 2 - 0.25), 4, z - d / 2 + 0.4), V(0.5, 2.7, 0.7), BRICK, M.Brick)
	end
	local hood = if tier >= 2 then COPPER else IRON
	b("HoodLip", V(x, 5.45, z), V(w + 0.3, 0.42, d + 0.1), trim, M.Metal)
	b("Hood", V(x, 6.1, z - 0.1), V(w - 0.7, 0.95, d - 0.7), hood, M.Metal)
	b("Hood", V(x, 7, z - 0.3), V(math.max(1.6, w - 2), 0.95, math.max(1.6, d - 1.5)), hood, M.Metal)
	local top = if lay then lay.top else 13.4
	b("Chimney", V(x, (7.4 + top) / 2, z - 0.3), V(1.6, top - 7.4, 1.6), BRICK, M.Brick)
	b("ChimneyBand", V(x, 8, z - 0.3), V(1.85, 0.3, 1.85), trim, M.Metal)
	if lay and lay.bare then
		return V(x, 3.2, z)
	end
	-- the bellows beside it
	local bx = x + w / 2 + 1.1
	b("BellowsFrame", V(bx, 0.75, z - 0.4), V(1, 1.5, 0.3), WOOD_LO, M.Wood)
	b("BellowsLow", V(bx, 1.7, z), V(1.3, 0.16, 2.5), WOOD, M.Wood)
	b("BellowsSkin", V(bx, 2.05, z - 0.1), V(1.05, 0.6, 2), LEATHER, M.Fabric, CFrame.Angles(rad(7), 0, 0))
	b("BellowsTop", V(bx, 2.42, z - 0.05), V(1.3, 0.16, 2.5), WOOD, M.Wood, CFrame.Angles(rad(13), 0, 0))
	return V(x, 3.2, z)
end

-- the rail on the wall, and the hooks a weapon hangs from, one at each x (its upper end is at the hook,
-- a little out from the wall, its flat side to the room). floor: what it may reach down to
local function rail(b: any, at: CFrame, set: any, xs: { number }, y: number, z: number, floor: number)
	local x0, x1 = math.min(table.unpack(xs)), math.max(table.unpack(xs))
	b("BladeRail", V((x0 + x1) / 2, y, z), V(x1 - x0 + 1.2, 0.18, 0.18), IRON_HI, M.Metal)
	set.hooks, set.drop = {}, y - 0.42 - floor
	for _, x in xs do
		b("HookChain", V(x, y - 0.2, z + 0.06), V(0.07, 0.4, 0.07), IRON, M.Metal)
		b("Hook", V(x, y - 0.4, z + 0.14), V(0.34, 0.09, 0.3), BRASS, M.Metal)
		table.insert(set.hooks, at * CFrame.new(x, y - 0.42, z + 0.16) * CFrame.Angles(0, math.pi, 0))
	end
end

-- THE STANDING FIRE: what only a forge of the highest tier has, over its roof, seen from two streets
-- away. A brass bowl of flame on the chimney, and a ring of great blades hanging round it, points down.
-- at: the top of the chimney. Returns { model, coals } (the flames breathe like the hearth's).
function ForgePlace.beacon(parent: Instance?, at: CFrame, opts: any?): any
	local o = opts or {}
	local model = Instance.new("Model")
	model.Name = "StandingFire"
	local make = maker(model, at)
	local function b(name: string, pos: Vector3, size: Vector3, color: Color3, material: any, turn: CFrame?, shape: string?): BasePart
		return make(name, pos, size, color, material, turn, shape, false)
	end
	local coals: { BasePart } = {}
	b("Mast", V(0, 1.6, 0), V(1.5, 3.2, 1.5), BRICK, M.Brick)
	b("Bowl", V(0, 3.7, 0), V(1, 4.2, 4.2), BRASS, M.Metal, UP, "rod")
	table.insert(coals, b("BowlCoal", V(0, 4.28, 0), V(0.2, 3.4, 3.4), EMBER[3], M.Neon, UP, "rod"))
	table.insert(coals, b("Flame", V(0, 6.1, 0), V(1.5, 3.8, 1.5), EMBER[2], M.Neon, CFrame.Angles(0, rad(45), 0)))
	if not o.far then
		b("BowlFoot", V(0, 2.9, 0), V(0.7, 2.6, 2.6), COPPER, M.Metal, UP, "rod")
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			local h = 1.8 + (i % 2) * 0.8
			table.insert(coals, b("Flame", V(math.sin(a) * 1, 4.4 + h / 2, math.cos(a) * 1), V(0.7, h, 0.7), EMBER[1 + i % 3], M.Neon, CFrame.Angles(rad(8), a, rad(6))))
		end
		-- the ring that carries the blades
		for i = 0, 7 do
			local a = i * math.pi / 4
			b("BladeRing", V(math.sin(a) * 3.5, 7.2, math.cos(a) * 3.5), V(2.95, 0.34, 0.34), IRON_HI, M.Metal, CFrame.Angles(0, a, 0))
		end
		for i = 0, 3 do
			local a = i * math.pi / 2
			b("RingArm", V(math.sin(a) * 2.75, 5.6, math.cos(a) * 2.75), V(0.26, 3.5, 0.26), BRASS, M.Metal, CFrame.Angles(0, a, 0) * CFrame.Angles(rad(24), 0, 0))
		end
	end
	if o.far then
		for i = 0, 3 do
			local a = i * math.pi / 2 + math.pi / 8
			b("GreatBlade", V(math.sin(a) * 3.5, 5.1, math.cos(a) * 3.5), V(0.8, 3.4, 0.16), STEEL, M.Metal, CFrame.Angles(0, a, 0))
		end
	else
		-- eight great swords by their grips, the points down: the game's own (client/WeaponRacks draws them)
		local WeaponStand = require(script.Parent:WaitForChild("WeaponStand")) :: any
		local great = {}
		for _, w in (require(script.Parent:WaitForChild("Weapons")) :: any).list do
			if w.family == "greatsword" then
				table.insert(great, w.id)
			end
		end
		local ring = b("BladeHooks", V(0, 7.2, 0), V(0.4, 0.4, 0.4), IRON, M.Metal)
		ring.Transparency = 1
		local list = {}
		for i = 0, 7 do
			local a = i * math.pi / 4 + math.pi / 8
			list[i + 1] = { great[i % #great + 1], CFrame.new(math.sin(a) * 3.5, 0.1, math.cos(a) * 3.5) * CFrame.Angles(0, a + math.pi, 0) }
		end
		WeaponStand.rack(ring, list, { room = 6.6 })
	end
	if o.lights ~= false and not o.far then
		local f = b("FireLight", V(0, 6, 0), V(0.2, 0.2, 0.2), EMBER[1], M.SmoothPlastic)
		f.Transparency = 1
		lamp(f, C(255, 146, 66), 38, 2.4)
	end
	model.Parent = parent
	return { model = model, coals = coals }
end

-- THE SMALL FORGE, for where there is no hall for one: a stall in the street ("stall": its own roof,
-- a rack of blades, a sign) or a corner of a room ("room": no roof). About 14 by 9, or 9 by 7 studs.
-- What a body can bump into is the server's own (ForgePlace.solid), so none of this is solid.
ForgePlace.STALL = {
	stall = { x = -4.4, z = -2.5, w = 3.7, d = 3.4, top = 12.4, bare = true, tx = 4.5, tz = -1.6, tr = 2.4 },
	room = { x = -3.6, z = -1.2, w = 2.9, d = 2.9, top = 10.5, bare = true, tx = 3.3, tz = -0.8, tr = 1.9 },
}
ForgePlace.EMBER = EMBER
function ForgePlace.stall(parent: Instance?, at: CFrame, tier: number?, opts: any?): any
	local o = opts or {}
	local t = math.clamp(math.floor(tonumber(tier) or 1), 1, 3)
	local kind = if o.room then "room" else "stall"
	local lay = ForgePlace.STALL[kind]
	local model = Instance.new("Model")
	model.Name = "ForgeSet"
	model:SetAttribute("Tier", t)
	local make = maker(model, at)
	local function b(name: string, pos: Vector3, size: Vector3, color: Color3, material: any, turn: CFrame?, shape: string?): BasePart
		return make(name, pos, size, color, material, turn, shape, false)
	end
	local coals: { BasePart } = {}
	local trim = if t >= 3 then BRASS elseif t == 2 then COPPER else IRON
	local set: any = { model = model, tier = t, coals = coals, anvil = at * CFrame.new(0.1, 2.94, 0), smith = at * CFrame.new(1.2, 0, -2.5) * CFrame.Angles(0, math.pi, 0) }
	set.trough = (at * CFrame.new(lay.tx, 2.2, lay.tz)).Position
	if o.far then
		b("HearthBase", V(lay.x, 1.3, lay.z), V(lay.w, 2.6, lay.d), BRICK, M.Brick)
		b("Hood", V(lay.x, 6.2, lay.z), V(lay.w, 1.8, lay.d), if t >= 2 then COPPER else IRON, M.Metal)
		table.insert(coals, b("Coal", V(lay.x, 2.9, lay.z), V(lay.w - 1.4, 0.5, lay.d - 1.4), EMBER[2], M.Neon))
		if kind == "stall" then
			b("StallRoof", V(0.4, 9, -2.6), V(14.4, 0.4, 6.4), WOOD_LO, M.WoodPlanks, CFrame.Angles(rad(9), 0, 0))
			b("StallBack", V(2.6, 4.4, -5.2), V(9, 8.6, 0.3), WOOD, M.WoodPlanks)
		end
		set.fire = (at * CFrame.new(lay.x, 3.2, lay.z)).Position
		model.Parent = parent
		return set
	end
	anvil(b, t)
	set.fire = (at * CFrame.new(hearth(b, t, coals, lay))).Position
	b("Trough", V(lay.tx, 1.05, lay.tz), V(2.1, lay.tr, lay.tr), WOOD, M.Wood, UP, "rod")
	b("TroughBand", V(lay.tx, 1.5, lay.tz), V(0.22, lay.tr + 0.12, lay.tr + 0.12), IRON, M.Metal, UP, "rod")
	b("TroughWater", V(lay.tx, 2.11, lay.tz), V(0.05, lay.tr - 0.35, lay.tr - 0.35), C(44, 82, 104), M.Glass, UP, "rod")
	if kind == "stall" then
		for _, p in { { -6.7, -5 }, { 7.3, -5 }, { -6.7, 1 }, { 7.3, 1 } } do
			b("StallPost", V(p[1], if p[2] > 0 then 4.9 else 4.4, p[2]), V(0.5, if p[2] > 0 then 9.8 else 8.8, 0.5), WOOD_LO, M.Wood)
		end
		b("StallBack", V(2.6, 4.4, -5.2), V(9, 8.6, 0.3), WOOD, M.WoodPlanks)
		b("StallRoof", V(1.9, 9.35, -2.1), V(11, 0.35, 7.4), WOOD_LO, M.WoodPlanks, CFrame.Angles(rad(-9), 0, 0))
		b("StallEave", V(0.3, 9.7, 1.3), V(14.6, 0.5, 0.4), trim, M.Metal)
		local xs = {}
		for i = 1, 3 + t do
			xs[i] = 0.5 + 5.4 * (i - 1) / (2 + t)
		end
		rail(b, at, set, xs, 7.9, -4.85, 0.4)
		-- the sign: a dark board, and an anvil cut out over it
		local sign = b("ForgeSign", V(0.3, 11.1, 1.35), V(8, 1.9, 0.3), C(30, 24, 22), M.Wood)
		b("SignEdge", V(0.3, 12.15, 1.35), V(8.3, 0.22, 0.42), trim, M.Metal)
		b("SignEdge", V(0.3, 10.1, 1.35), V(8.3, 0.22, 0.42), trim, M.Metal)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.CanvasSize = Vector2.new(400, 95)
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = o.sign or "FORGE"
			label.TextScaled = true
			label.Font = Enum.Font.GothamBold
			label.TextColor3 = C(255, 196, 120)
			label.Parent = g
			g.Parent = sign
		end
	else
		-- in a room: a hood pipe is enough, and a weapon more on the wall behind with every tier
		b("BackPlate", V(-0.2, 3.6, -2.9), V(8.6, 5.4, 0.24), STONE_LO, M.Slate)
		rail(b, at, set, ({ { 0.6 }, { 0.6, 2 }, { 0.6, 2, 3.4 } })[t], 6.05, -2.66, 0.3)
	end
	if o.lights ~= false then
		local f = b("FireLight", V(lay.x + 0.4, 3.6, lay.z + 1), V(0.2, 0.2, 0.2), EMBER[1], M.SmoothPlastic)
		f.Transparency = 1
		lamp(f, C(255, 146, 66), if kind == "stall" then 20 else 14, 2)
	end
	model.Parent = parent
	return set
end

-- the part of a small forge that is the same for everybody: the anvil on its block (`block`: a part
-- that becomes it), and unseen boxes where the hearth and the trough stand. spot: the floor under the
-- anvil, open side +Z. client/ForgeSets draws the rest over it. Returns the anvil.
function ForgePlace.solid(model: Instance, spot: CFrame, block: BasePart, o: any): BasePart
	local room = o.room == true
	block.Size = V(3.2, 1.4, 2.4)
	block.CFrame = spot * CFrame.new(0, 0.7, 0)
	block.Color = Color3.fromRGB(78, 78, 84)
	block.Material = Enum.Material.Slate
	for _, d in block:GetChildren() do
		if d:IsA("DataModelMesh") then
			d:Destroy()
		end
	end
	block:SetAttribute("WorldRole", nil)
	local function piece(name: string, size: Vector3, pos: Vector3, seen: boolean): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, true, false, seen
		p.Size = size
		p.CFrame = spot * CFrame.new(pos)
		p.Color, p.Material = Color3.fromRGB(52, 55, 62), Enum.Material.Metal
		p.Transparency = if seen then 0 else 1
		p.Parent = model
		return p
	end
	local anvil = piece("Anvil", V(3, 1.2, 1.2), V(0.1, 2.28, 0), true)
	local lay = if room then { -3.6, -1.2, 2.9, 2.9, 3.3, -0.8, 1.9 } else { -4.4, -2.5, 3.7, 3.4, 4.5, -1.6, 2.4 }
	piece("HearthBody", V(lay[3], 5, lay[4]), V(lay[1], 2.5, lay[2]), false)
	piece("TroughBody", V(lay[7] * 0.85, 2.1, lay[7] * 0.85), V(lay[5], 1.05, lay[6]), false)
	block:SetAttribute("ForgeTier", o.tier or 1)
	block:SetAttribute("ForgeRoom", room)
	block:SetAttribute("ForgeSmith", o.smith == true)
	block:AddTag("ForgeSpot")
	return anvil
end

function ForgePlace.forge(parent: Instance?, at: CFrame, tier: number?, opts: any?): any
	local o = opts or {}
	local t = math.clamp(math.floor(tonumber(tier) or 1), 1, 3)
	local model = Instance.new("Model")
	model.Name = "ForgeSet"
	model:SetAttribute("Tier", t)
	local b = maker(model, at)
	local coals: { BasePart } = {}
	local set: any = { model = model, tier = t, coals = coals }
	local walls = o.walls ~= false
	if o.far then
		-- (from across the street: the hearth's shape, its glow, the anvil, the wall)
		if walls then
			b("BackWall", V(0, 5, -7.2), V(20, 10, 0.6), STONE_LO, M.Slate)
		end
		b("HearthBase", V(-6.4, 1.3, -4.4), V(5.2, 2.6, 4), BRICK, M.Brick)
		b("Hood", V(-6.4, 6.2, -4.4), V(5, 1.8, 4), if t >= 2 then COPPER else IRON, M.Metal)
		table.insert(coals, b("Coal", V(-6.4, 2.9, -4.4), V(3.2, 0.5, 2.4), EMBER[2], M.Neon))
		b("Anvil", V(0, 1.5, 0), V(3, 3, 1.4), IRON, M.Metal)
		set.anvil, set.smith = at * CFrame.new(0.1, 2.94, 0), at * CFrame.new(1.2, 0, -2.6) * CFrame.Angles(0, math.pi, 0)
		set.fire, set.trough = (at * CFrame.new(-6.4, 3.2, -4.4)).Position, (at * CFrame.new(5, 2, -2)).Position
		model.Parent = parent
		return set
	end
	if walls then
		b("ForgeFloor", V(0, -0.25, -1), V(20, 0.5, 13), STONE_LO, M.Slate, nil, nil, true)
		-- (a few slabs a shade apart: a floor somebody walks on)
		for i = 1, 6 do
			local g = 44 + math.floor(hash(i, 11) * 26)
			b("FloorSlab", V(-8 + ((i * 5) % 17), 0.02, -5.4 + (i % 4) * 3), V(3 + hash(i, 12) * 1.6, 0.06, 2.4), C(g, g, g + 6), M.Slate, CFrame.Angles(0, rad(hash(i, 13) * 8 - 4), 0))
		end
		b("BackWall", V(0, 5.6, -7.4), V(20, 11.6, 0.6), C(60, 54, 54), M.Brick, nil, nil, true)
		b("WallFoot", V(0, 0.6, -7), V(20, 1.2, 0.4), STONE, M.Slate)
		b("WallBeam", V(0, 9.4, -6.9), V(20, 0.6, 0.6), WOOD_LO, M.Wood)
		for _, x in { -9.6, 0, 9.6 } do
			b("WallPost", V(x, 5.4, -6.95), V(0.7, 10.8, 0.5), WOOD_LO, M.Wood)
		end
	end
	set.anvil = at * anvil(b, t)
	set.smith = at * CFrame.new(1.2, 0, -2.6) * CFrame.Angles(0, math.pi, 0)
	set.fire = (at * CFrame.new(hearth(b, t, coals))).Position

	-- the quench barrel
	local tx, tz = 5.2, -1.8
	b("Trough", V(tx, 1.15, tz), V(2.3, 2.7, 2.7), WOOD, M.Wood, UP, "rod", true)
	for _, y in { 0.45, 1.8 } do
		b("TroughBand", V(tx, y, tz), V(0.24, 2.82, 2.82), IRON, M.Metal, UP, "rod")
	end
	b("TroughWater", V(tx, 2.32, tz), V(0.06, 2.3, 2.3), C(44, 82, 104), M.Glass, UP, "rod")
	set.trough = (at * CFrame.new(tx, 2.4, tz)).Position

	-- the wall of blades, on an iron rail as high as the screen's picture goes (client/UI/ForgeStage). The
	-- best places come first: beside whoever stands at the anvil, then the ones behind them
	local z = -6.75
	rail(b, at, set, ({ { 4.1, 5.4, 2.8 }, { 4.1, 5.4, 2.8, 6.7, 1.1 }, { 4.1, 5.4, 2.8, 6.7, 1.1, 8 } })[t], 6, z, 1.2)
	set.kind = "hang"
	-- tools on the other side of the post: tongs, two hammers
	b("ToolBoard", V(-1.8, 4.6, z), V(2.6, 2.2, 0.16), WOOD, M.WoodPlanks)
	for i = 0, 1 do
		b("ToolHaft", V(-2.4 + i * 0.8, 4.45, z + 0.16), V(0.14, 1.6, 0.14), WOOD_LO, M.Wood)
		b("ToolHead", V(-2.4 + i * 0.8, 5.2, z + 0.2), V(0.62, 0.36, 0.36), IRON, M.Metal)
	end
	for _, s in { -1, 1 } do
		b("Tongs", V(-0.95 + s * 0.12, 4.5, z + 0.16), V(0.09, 1.7, 0.09), IRON_HI, M.Metal, CFrame.Angles(0, 0, rad(s * 6)))
	end
	-- a stack of ingots and a coal box
	for i = 0, 4 do
		b("Ingot", V(7.6 + (i % 2) * 0.75 + (if i >= 4 then -0.35 else 0), 0.24 + math.floor(i / 2) * 0.36, -4.9 + (i % 2) * 0.05), V(0.62, 0.32, 1.5), if i % 2 == 0 then STEEL else COPPER, M.Metal, CFrame.Angles(0, rad(i * 5 - 8), 0))
	end
	b("CoalBox", V(-9, 0.7, -0.4), V(1.8, 1.4, 2.2), WOOD_LO, M.WoodPlanks, nil, nil, true)
	for i = 1, 3 do
		b("CoalHeap", V(-9.4 + i * 0.35, 1.5, -1.1 + i * 0.5), V(0.8, 0.6, 0.8), COAL, M.Slate, CFrame.Angles(i, i * 2, 0))
	end

	if t >= 2 then
		-- a channel of hot metal in the floor, from the hearth to the anvil
		table.insert(coals, b("Channel", V(-3.1, 0.06, -2.3), V(4.4, 0.07, 0.2), EMBER[2], M.Neon, CFrame.Angles(0, rad(-34), 0)))
		for _, s in { -1, 1 } do
			b("ChannelRim", V(-3.1 + s * 0.14, 0.09, -2.3 + s * 0.2), V(4.4, 0.13, 0.14), STONE, M.Slate, CFrame.Angles(0, rad(-34), 0))
		end
		-- the grindstone
		b("GrindFrame", V(8.6, 0.8, 1.2), V(0.3, 1.6, 1.5), WOOD_LO, M.Wood)
		b("Grindstone", V(8.2, 1.7, 1.2), V(0.46, 2, 2), C(132, 126, 118), M.Slate, nil, "rod")
	end
	if t >= 3 then
		for _, s in { -1, 1 } do
			b("Pillar", V(s * 9.2, 5.4, -5.6), V(1.5, 10.8, 1.5), STONE, M.Slate, nil, nil, true)
			b("PillarFoot", V(s * 9.2, 0.6, -5.6), V(2, 1.2, 2), STONE_LO, M.Slate)
			b("PillarCap", V(s * 9.2, 9.9, -5.6), V(2, 0.8, 2), BRASS, M.Metal)
			table.insert(coals, b("PillarVein", V(s * 9.2, 5.2, -4.83), V(0.22, 8, 0.06), EMBER[2], M.Neon))
		end
		-- the great wheel over the blades, and a hoist with its chain
		b("WheelHub", V(5.2, 10.2, -6.7), V(0.5, 1.1, 1.1), BRASS, M.Metal, CFrame.Angles(0, rad(90), 0), "rod")
		for i = 0, 11 do
			local a = i * math.pi / 6
			b("WheelRim", V(5.2 + math.cos(a) * 1.7, 10.2 + math.sin(a) * 1.7, -6.7), V(0.36, 0.95, 0.26), if i % 2 == 0 then COPPER else IRON_HI, M.Metal, CFrame.Angles(0, 0, a))
			if i % 2 == 0 then
				b("WheelSpoke", V(5.2 + math.cos(a) * 0.95, 10.2 + math.sin(a) * 0.95, -6.7), V(0.14, 1.1, 0.12), IRON_HI, M.Metal, CFrame.Angles(0, 0, a + math.pi / 2))
			end
		end
		b("HoistBeam", V(-1, 9.8, -2.6), V(0.5, 0.6, 9), WOOD_LO, M.Wood)
		b("HoistChain", V(-1, 8.2, -3.2), V(0.12, 2.8, 0.12), IRON_HI, M.Metal)
		b("Crucible", V(-1, 6.3, -3.2), V(1.3, 1.5, 1.5), IRON, M.Metal, UP, "rod")
		table.insert(coals, b("CrucibleGlow", V(-1, 6.96, -3.2), V(0.08, 1.15, 1.15), EMBER[1], M.Neon, UP, "rod"))
	end
	if o.lights ~= false then
		local f = b("FireLight", V(-6, 3.8, -3.4), V(0.2, 0.2, 0.2), EMBER[1], M.SmoothPlastic)
		f.Transparency = 1
		lamp(f, C(255, 146, 66), if t >= 3 then 26 else 20, 2.4)
		local w = b("WorkLight", V(1.5, 8.6, 1.5), V(0.7, 0.8, 0.7), C(255, 214, 150), M.Neon)
		b("WorkLampHood", V(1.5, 9.1, 1.5), V(1.2, 0.3, 1.2), IRON, M.Metal)
		lamp(w, C(255, 206, 150), 16, 1.1)
	end
	model.Parent = parent
	return set
end

-- ── the enchanting circle ───────────────────────────────────────────────────
local MOON = C(168, 186, 226)
local RUNE = C(150, 176, 255)
local NIGHT = C(38, 40, 58)
local NIGHT_HI = C(62, 66, 92)

function ForgePlace.circle(parent: Instance?, at: CFrame, opts: any?): any
	local o = opts or {}
	local model = Instance.new("Model")
	model.Name = "EnchantSet"
	local b = maker(model, at)
	local ring: { BasePart } = {}
	local set: any = { model = model, ring = ring, sockets = {}, over = at * CFrame.new(0, 4.6, 0) }
	local slots = math.clamp(math.floor(tonumber(o.slots) or 5), 1, 6)
	b("Dais", V(0, 0.15, 0), V(0.3, 15, 15), NIGHT, M.Slate, UP, "rod", true)
	b("DaisStep", V(0, 0.42, 0), V(0.3, 11.4, 11.4), NIGHT_HI, M.Slate, UP, "rod", true)
	b("DaisTop", V(0, 0.6, 0), V(0.12, 6, 6), NIGHT, M.Marble, UP, "rod")
	if o.far then
		table.insert(ring, b("Ring", V(0, 0.68, 0), V(0.05, 4.4, 4.4), RUNE, M.Neon, UP, "rod"))
		model.Parent = parent
		return set
	end
	-- two broken rings of light set in the stone: strokes of uneven length, never a clean circle
	for i = 0, 15 do
		if i % 5 ~= 3 then
			local a = i * math.pi / 8
			table.insert(ring, b("RingStroke", V(math.sin(a) * 5.2, 0.6, math.cos(a) * 5.2), V(1.2 + (i % 3) * 0.3, 0.05, 0.12), RUNE, M.Neon, CFrame.Angles(0, a, 0)))
		end
	end
	for i = 0, 8 do
		local a = i * math.pi * 2 / 9 + 0.2
		table.insert(ring, b("RingStroke", V(math.sin(a) * 2.5, 0.69, math.cos(a) * 2.5), V(1, 0.05, 0.09), MOON, M.Neon, CFrame.Angles(0, a, 0)))
	end
	-- a line from every socket to the middle, and the sockets themselves (the first one nearest you)
	for i = 1, slots do
		local a = (i - 1) * math.pi * 2 / slots
		local dir = V(math.sin(a), 0, math.cos(a))
		local r = 4.15
		b("SocketLine", dir * 3.05 + V(0, 0.61, 0), V(0.1, 0.05, 1), MOON, M.Neon, CFrame.Angles(0, a, 0))
		b("Socket", dir * r + V(0, 0.76, 0), V(0.5, 1.7, 1.7), STONE, M.Slate, UP, "rod")
		b("SocketRim", dir * r + V(0, 1.02, 0), V(0.1, 1.45, 1.45), C(142, 150, 172), M.Metal, UP, "rod")
		b("SocketCup", dir * r + V(0, 1.05, 0), V(0.1, 1.05, 1.05), C(20, 22, 34), M.Slate, UP, "rod")
		table.insert(set.sockets, at * CFrame.new(dir * r + V(0, 1.1, 0)))
	end
	if o.stones ~= false then
		-- standing stones behind, each with its own cut line of light
		for i = -2, 2 do
			local a = math.pi + i * 0.5
			local hgt = 7.4 - math.abs(i) * 1.1
			local p = V(math.sin(a) * 8.6, hgt / 2 - 0.2, math.cos(a) * 8.6)
			b("Stone", p, V(1.7, hgt, 1), NIGHT_HI, M.Slate, CFrame.Angles(0, a + math.pi, rad(i * 1.6)), nil, true)
			b("StoneCap", p + V(0, hgt / 2 + 0.1, 0), V(1.2, 0.5, 0.8), NIGHT, M.Slate, CFrame.Angles(0, a + math.pi, rad(8 + i * 4)))
			for k = 0, 2 do
				table.insert(ring, b("StoneCut", p + V(0, hgt * 0.2 - k * 1.05, 0) + V(-math.sin(a), 0, -math.cos(a)) * 0.53, V(if k == 1 then 0.75 else 0.42, 0.09, 0.05), RUNE, M.Neon, CFrame.Angles(0, a + math.pi, rad((k - 1) * 38))))
			end
		end
		-- shards that hang in the air
		for i = 1, 5 do
			local a = i * 1.3
			b("Shard", V(math.sin(a) * 6.6, 3.4 + (i % 3) * 1.3, math.cos(a) * 6.6 - 1.4), V(0.24, 0.8 + (i % 2) * 0.4, 0.24), MOON, M.Glass, CFrame.Angles(0.3 * i, i, 0.4))
		end
	end
	if o.lights ~= false then
		local l = b("CircleLight", V(0, 2, 0), V(0.2, 0.2, 0.2), RUNE, M.SmoothPlastic)
		l.Transparency = 1
		lamp(l, C(150, 170, 255), 18, 1.8)
	end
	model.Parent = parent
	return set
end

-- a crystal in a socket: grows and gains shards with the enchant's level
function ForgePlace.crystal(parent: Instance?, at: CFrame, color: Color3, level: number?, size: number?): { BasePart }
	local lv = math.clamp(math.floor(tonumber(level) or 1), 1, 5)
	local k = (size or 1) * (0.72 + lv * 0.09)
	local holder = Instance.new("Model")
	holder.Name = "SocketStone"
	holder:SetAttribute("Level", lv)
	local b = maker(holder, at)
	local parts = {}
	local light = color:Lerp(Color3.new(1, 1, 1), 0.4)
	local function shard(x: number, z: number, lean: number, turn: number, len: number, w: number)
		local base = CFrame.new(V(x, 0, z) * k) * CFrame.Angles(0, turn, 0) * CFrame.Angles(lean, 0, 0)
		table.insert(parts, b("StoneBody", V(0, 0, 0), V(w, len, w) * k, color, M.Glass, base * CFrame.new(0, len * k / 2, 0) * CFrame.Angles(0, rad(45), 0)))
		table.insert(parts, b("StoneHeart", V(0, 0, 0), V(w * 0.45, len * 0.8, w * 0.45) * k, light, M.Neon, base * CFrame.new(0, len * k * 0.45, 0)))
		table.insert(parts, b("StoneTip", V(0, 0, 0), V(w * 0.7, w * 0.7, w * 0.7) * k, color, M.Glass, base * CFrame.new(0, len * k, 0) * CFrame.Angles(rad(45), 0, rad(35))))
	end
	shard(0, 0, 0, 0.3, 1.15, 0.44)
	for i = 1, lv - 1 do
		local a = i * 1.7
		shard(math.sin(a) * 0.3, math.cos(a) * 0.3, 0.36, a, 0.5 + (i % 2) * 0.22, 0.26)
	end
	holder.Parent = parent
	return parts
end

-- ── the smith ───────────────────────────────────────────────────────────────
-- Bex Arroway keeps the market smithy. She says little, and all of it about your blade.
ForgePlace.SMITH = {
	name = "Bex Arroway",
	title = "Smith of the market forge",
	look = {
		skin = "bronze", hair = 451220849, hairDye = "auburn", eyes = "amber", top = "apron", topColor = "charcoal", bottom = "cargo", bottomColor = "brown",
		shoes = "boots", shoesColor = "black", gloves = "work", build = "athletic", figure = "feminine", weapon = "none", gear = "none", presence = "plain",
	},
	-- what she says over the counter: by what is lying on it
	says = {
		empty = { "Put something on the anvil.", "Nothing to hit. Bring me work." },
		plain = { "Honest steel. It wants another fold.", "Good bones. Let's not waste them.", "Who sharpened this? A baker?" },
		starred = { "It's starting to listen.", "Feel the balance now? That's the work.", "This one will outlive us both." },
		best = { "Nothing left to teach it.", "Don't let anyone else near this one." },
		charged = { "It hums. Mind your sleeves.", "Somebody has been at the circle." },
		struck = { "There. Hear that?", "Clean. Again tomorrow, if you're brave.", "That took." },
		well = { "You've done this before.", "In time. Good." },
	},
}
function ForgePlace.says(kind: string, seed: number?): string
	local l = (ForgePlace.SMITH.says :: any)[kind] or ForgePlace.SMITH.says.plain
	return l[1 + math.floor(tonumber(seed) or 0) % #l]
end
-- a hammer in a hand (the right arm of an R6 body), welded to it
function ForgePlace.hammer(rig: Instance): { BasePart }
	local arm = rig:FindFirstChild("Right Arm")
	if not arm or not arm:IsA("BasePart") then
		return {}
	end
	local out = {}
	-- (held at a slant, so that with the arm out in front the head comes down flat on the anvil)
	local hold = CFrame.new(0, -0.95, 0) * CFrame.Angles(rad(-45), 0, 0)
	for _, d in {
		{ "HammerHaft", V(0.16, 0.16, 1.9), hold * CFrame.new(0, 0, -0.55), WOOD, M.Wood },
		{ "HammerHead", V(0.5, 0.95, 0.5), hold * CFrame.new(0, 0, -1.45), IRON_HI, M.Metal },
		{ "HammerBand", V(0.56, 0.24, 0.56), hold * CFrame.new(0, 0, -1.45), BRASS, M.Metal },
	} do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = d[1], d[2], d[4], d[5]
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, false
		p.CFrame = (arm :: BasePart).CFrame * d[3]
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = arm :: BasePart, p
		w.Parent = p
		p.Parent = rig
		table.insert(out, p)
	end
	return out
end

local BALL, ROD = 200, 80 -- (about what Roblox draws for a ball and a cylinder this size)
function ForgePlace.triangles(root: Instance): number
	local n = 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and (p :: BasePart).Transparency < 1 then
			if p:IsA("WedgePart") then
				n += 8
			elseif p:IsA("Part") then
				local s = (p :: Part).Shape
				n += if s == Enum.PartType.Ball then BALL elseif s == Enum.PartType.Cylinder then ROD else 12
			end
		end
	end
	return n
end

return ForgePlace
