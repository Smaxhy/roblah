--[[
	WHAT YOU REMEMBER OF A DUNGEON (BitLeveling, server; DungeonBuilder calls it). The rooms' floors
	have to stay clear for the fighting, so every hall was the same open box with its dressing
	against the walls. This hangs one great thing of the place's own over each hall or lets it lean
	in from the walls, and makes the boss's room an arena:

	  a cave        a natural bridge of rock across the hall, crystals under it
	  a mine        a trestle with its rails and a cart, lanterns along it
	  a forest      a fallen giant of a tree from wall to wall, moss and vines down
	  a beast's     the ribs of something that died there, closing over your head
	  fire          lava coming down the walls into glowing pools, broken black shelves
	  a tomb, a court   a pair of stone guardians twice a house high, swords grounded
	  the drowned   the hull of a ship overhead, light coming down through the water
	  the open sky  a broken ring of standing stones above the walls
	  under the city   a snapped overpass, its rebar and its road lights
	  a boss room   a seal laid in the floor, a colonnade with fires round the ring, a crown
	                of the place's stone over the boss with light coming down on it

	Everything above is out of reach, touches nobody and lets the camera through; what stands on the
	floor stands within BAND of a wall. It is the first thing a poor part budget leaves out.

		Landmarks.hall(b, room, S, spare)   Landmarks.arena(b, room, S, spare)   spare: parts it may use
		Landmarks.KIND[theme]
]]

local Landmarks = {}

local V3, rgb, M, A = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

Landmarks.KIND = {
	cavern = "bridge", quarry = "bridge", crevasse = "bridge", burrows = "bridge", ice = "bridge", ridge = "bridge",
	mine = "trestle", forge = "trestle", clockwork = "trestle",
	nest = "tree", roots = "tree", jungle = "tree", grove = "tree", bamboo = "tree", thornmaze = "tree", mushroom = "tree", bog = "tree",
	den = "ribs", hive = "ribs", slime = "ribs", roost = "ribs", giant = "ribs", warcamp = "ribs",
	lair = "lava", lavatube = "lava", obsidian = "lava", caldera = "lava", bastion = "lava",
	crypt = "guardians", tomb = "guardians", graveyard = "guardians", lichtower = "guardians", cathedral = "guardians", sanctum = "guardians", library = "guardians",
	manor = "guardians", throne = "guardians", fort = "guardians", citadel = "guardians", mirror = "guardians", colosseum = "guardians", toybox = "guardians",
	ruin = "hull", coral = "hull", drowned = "hull",
	snowfield = "stones", saltflat = "stones", skyisle = "stones", starfall = "stones", stormpeak = "stones", celestial = "stones", rift = "stones",
	street = "overpass", market = "overpass", subway = "overpass",
}
-- the place's second light: what a cold place burns, what a hot one freezes
local WARM, COLD = rgb(255, 178, 96), rgb(140, 206, 255)
local function second(c: Color3): Color3
	return if c.R > c.B then COLD else WARM
end
Landmarks.second = second

local function dark(c: Color3, k: number): Color3
	return c:Lerp(BLACK, k)
end
local function pale(c: Color3, k: number): Color3
	return c:Lerp(WHITE, k)
end
local function trim(S: any): (Color3, Enum.Material)
	if S.trim then
		return S.trim[1], S.trim[2]
	end
	return dark(S.wall[1], 0.2), S.wall[2]
end

-- THE FLOOR STAYS CLEAR: whatever a landmark draws below head height inside the room, away from its
-- walls, is lifted over it, or left out (tests/dungeon_build_check holds every room to this).
local CLEAR, EDGE = 14.4, 11.3
-- (its own rolls, from where the room is: the builder's go on as they would have, so the same Gate's
-- rooms are dressed the same with or without this)
local function rolls(room: any): (number?, number?) -> number
	local s = (math.floor(room.W * 131 + room.D * 17 + math.abs(room.zNear) * 7 + (room.index or 1) * 977) % 2147483646) + 1
	return function(from: number?, to: number?): number
		local a, c = from or 0, to or 1
		s = (s * 48271) % 2147483647
		return a + (c - a) * s / 2147483647
	end
end
local function held(b: any, room: any, draw: () -> ())
	local class = getmetatable(b).__index
	b.deco = function(self: any, ...): BasePart
		local p = class.deco(self, ...)
		local h = p.Size / 2
		local low, high, inside = math.huge, -math.huge, false
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local at = p.CFrame * V3(sx * h.X, sy * h.Y, sz * h.Z)
					low, high = math.min(low, at.Y), math.max(high, at.Y)
					if at.Y < room.floorY + CLEAR and math.abs(at.X - room.cx) < room.W / 2 - EDGE and room.zNear - at.Z > EDGE and room.zNear - at.Z < room.D - EDGE then
						inside = true
					end
				end
			end
		end
		if inside and p.Transparency < 0.6 and high > room.floorY + 0.5 then
			local lift = room.floorY + CLEAR - low
			if lift <= 9 then
				p.CFrame += V3(0, lift, 0)
			else
				p.Parent = nil
				self.count -= 1
			end
		end
		return p
	end
	local rand = b.rand
	b.rand = rolls(room)
	draw()
	b.rand = rand
	b.deco = nil
end

local HALL: { [string]: (any, any, any, any) -> () } = {}

-- a bridge of rock from wall to wall, in broken blocks that rise to the middle
function HALL.bridge(b, room, S, r)
	local z = room.D * r(0.62, 0.72)
	local rock, mat = pale(S.wall[1], 0.12), S.wall[2]
	local n = 7
	local top = math.min(room.H - 7, 34)
	for k = 1, n do
		local t = (k - 0.5) / n
		local x = (t - 0.5) * (room.W + 4)
		local arch = math.sin(t * math.pi)
		local thick = 11 - arch * 6
		local y = math.max(21, top - 9 + arch * 8)
		b:deco(V3(room.W / n + 5, thick, 17 - arch * 5 + r(0, 3)), room:cf(x, y, z + math.sin(t * 5) * 3) * A(r(-0.08, 0.08), r(-0.2, 0.2), (0.5 - t) * 0.5), dark(rock, r(0, 0.16)), mat, { name = "RockBridge", shadow = true, role = false })
		if k == 2 or k == n - 1 then
			-- (its foot, down the wall)
			b:deco(V3(12, y, 14), room:cf(x + (if k == 2 then -room.W / n else room.W / n) * 0.9, y / 2, z), dark(rock, 0.1), mat, { name = "RockBridge", shadow = true, role = false })
		end
	end
	for k = -1, 1 do
		b:crystals((room:cf(k * room.W * 0.16, top - 6, z)).Position, 6 + (k == 0 and 2 or 0), if k == 0 then second(S.light) else S.light, if k == 0 then 46 else nil, false, true)
	end
end

-- a timber trestle down the hall's side to the far wall, rails, a cart left on it
function HALL.trestle(b, room, S, r)
	local wood = rgb(112, 80, 54)
	local iron = rgb(70, 72, 78)
	local y = math.min(room.H - 10, 24)
	local z = room.D * 0.66
	b:deco(V3(room.W + 2, 1.4, 9), room:cf(0, y, z), wood, M.WoodPlanks, { name = "Trestle", shadow = true, role = false })
	for s = -1, 1, 2 do
		b:deco(V3(room.W + 2, 0.6, 0.7), room:cf(0, y + 1, z + s * 2.6), iron, M.Metal, { name = "Rail", role = false })
		for k = 0, 1 do
			local x = s * (room.W / 2 - 4 - k * 5)
			b:deco(V3(1.6, y, 1.6), room:cf(x, y / 2, z + (if k == 0 then 3.4 else -3.4)) * A(0, 0, s * 0.05), wood, M.Wood, { name = "TrestleLeg", role = false })
		end
		b:deco(V3(room.W * 0.24, 1.2, 1.2), room:cf(s * room.W * 0.37, y - 5.4, z) * A(0, 0, s * 0.66), dark(wood, 0.2), M.Wood, { name = "TrestleBrace", role = false })
		-- lanterns hung from it
		b:deco(V3(0.3, 4, 0.3), room:cf(s * room.W * 0.2, y - 2.6, z + 4), iron, M.Metal, { name = "Chain", role = false })
		b:glow((room:cf(s * room.W * 0.2, y - 5.4, z + 4)).Position, 1.8, WARM, 46, 1.9, nil, "lantern_cage")
	end
	local x = r(-0.2, 0.2) * room.W
	b:deco(V3(9, 5, 6), room:cf(x, y + 4.4, z), dark(iron, 0.1), M.CorrodedMetal, { name = "Cart", shadow = true, role = false })
	b:deco(V3(8, 2, 5), room:cf(x, y + 7, z), S.light, M.Slate, { name = "CartLoad", role = false })
end

-- a tree that came down across the hall long ago, still growing
function HALL.tree(b, room, S, r)
	local bark = if S.floor[2] == M.Wood then rgb(98, 70, 50) else rgb(92, 72, 56)
	local moss = rgb(92, 142, 74)
	local z = room.D * 0.66
	-- (it leans a few studs from wall to wall, however wide the hall: never into the floor)
	local lean = math.min(r(0.1, 0.2), 9 / room.W) * (if room.index % 2 == 0 then -1 else 1)
	local y = math.min(room.H - 9, 28)
	local len = room.W + 16
	local trunk = room:cf(0, y, z) * A(0, r(-0.24, 0.24), lean)
	b:deco(V3(len, 9, 9), trunk, bark, M.Wood, { shape = CYL, name = "FallenGiant", shadow = true, role = false })
	b:deco(V3(len * 0.94, 2.4, 7.4), trunk * CFrame.new(0, 3.9, 0), moss, M.Grass, { name = "Moss", role = false })
	for k = 1, 5 do
		local x = (k / 6 - 0.5) * len
		b:deco(V3(r(12, 19), 2.6, 2.6), trunk * CFrame.new(x, -2, (k % 2 - 0.5) * 12) * A(0, r(0.6, 1.2) * (k % 2 == 0 and 1 or -1), r(-0.7, -0.3)), dark(bark, 0.12), M.Wood, { shape = CYL, name = "Limb", role = false })
		local drop = r(5, 9)
		b:deco(V3(0.7, drop, 0.5), CFrame.new((trunk * CFrame.new(x + 4, -4, 0)).Position - V3(0, drop / 2, 0)), moss:Lerp(rgb(140, 170, 90), r()), M.Grass, { name = "Vine", role = false })
	end
	for s = -1, 1, 2 do
		b:glow((trunk * CFrame.new(s * len * 0.2, -5.6, 0)).Position, 1.7, second(S.light), 46, 1.7, BALL, "mushroom_cap")
	end
end

-- the ribs of something enormous, up out of both walls and nearly meeting over the way
function HALL.ribs(b, room, S, r)
	local bone = rgb(206, 194, 166)
	local h = math.min(room.H - 5, 38)
	local reach = room.W / 2
	for k = 0, 2 do
		local z = room.D * (0.46 + k * 0.15)
		for s = -1, 1, 2 do
			b:deco(V3(3.4, h * 0.66, 4), room:cf(s * (reach - 3.4), h * 0.33, z) * A(0, 0, s * 0.1), bone, M.Limestone, { name = "Rib", shadow = true, role = false })
			b:deco(V3(3, reach * 0.52, 3.4), room:cf(s * (reach * 0.76), h * 0.8, z) * A(0, 0, s * 0.98), dark(bone, 0.05), M.Limestone, { name = "Rib", shadow = true, role = false })
			b:deco(V3(2.2, reach * 0.4, 2.6), room:cf(s * (reach * 0.36), h * 0.985, z) * A(0, 0, s * 1.42), dark(bone, 0.1), M.Limestone, { name = "Rib", role = false })
		end
	end
	b:deco(V3(4.4, 4.4, room.D * 0.48), room:cf(0, h + 1, room.D * 0.61), dark(bone, 0.14), M.Limestone, { name = "Spine", shadow = true, role = false })
	b:glow((room:cf(0, h - 4, room.D * 0.61)).Position, 2, second(S.light), 52, 2, BALL, "lantern_cage")
end

-- lava down both walls into pools, black shelves broken off above them
function HALL.lava(b, room, S, r)
	local hot, deep = rgb(255, 122, 40), rgb(196, 62, 26)
	local black = rgb(62, 54, 60)
	for s = -1, 1, 2 do
		for k = 1, 2 do
			local z = room.D * (if k == 1 then 0.36 else 0.7) + r(-5, 5)
			if not b:freeWall(room, if s < 0 then "left" else "right", z, 9) then
				continue
			end
			local w = r(5, 8)
			b:deco(V3(1.2, room.H - 6, w), room:cf(s * (room.W / 2 - 0.9), (room.H - 6) / 2, z), deep, M.CrackedLava, { name = "Lavafall", role = false })
			for k2 = -1, 1 do
				b:deco(V3(0.6, (room.H - 8) * r(0.7, 1), 1), room:cf(s * (room.W / 2 - 1.7), (room.H - 8) / 2, z + k2 * w * 0.28), hot, M.Neon, { name = "Lavafall", role = false })
			end
			local pool = b:deco(V3(0.14, 13, 13), room:cf(s * (room.W / 2 - 4), 0.14, z) * A(0, 0, math.pi / 2), deep, M.CrackedLava, { shape = CYL, name = "LavaPool", role = false })
			b:light(pool, hot, 48, 2)
			b:deco(V3(9, 5, w + 9), room:cf(s * (room.W / 2 - 4), room.H - 7, z) * A(0, 0, s * 0.16), black, M.Basalt, { name = "Shelf", shadow = true, role = false })
		end
	end
	-- a cooled bridge between them
	local z = room.D * 0.66
	local y = math.min(room.H - 8, 27)
	for k = -2, 2 do
		b:deco(V3(room.W / 5 + 5, 6 - math.abs(k) * -0.9, 12), room:cf(k * room.W / 5, y - math.abs(k) * 1.8, z + r(-2, 2)) * A(r(-0.05, 0.05), r(-0.15, 0.15), k * -0.09), black, M.Basalt, { name = "RockBridge", shadow = true, role = false })
	end
	b:deco(V3(room.W * 0.5, 0.5, 1.2), room:cf(0, y - 3.3, z), hot, M.Neon, { name = "Seam", role = false })
end

-- two guardians of stone against the walls, a sword grounded before each
function HALL.guardians(b, room, S, r)
	local stone, mat = pale(select(1, trim(S)), 0.26), M.Slate
	local h = math.min(room.H - 4, 40)
	local u = h / 20
	local z = room.D * 0.62
	for s = -1, 1, 2 do
		if not b:freeWall(room, if s < 0 then "left" else "right", z, 8 * u) then
			continue
		end
		local base = room:cf(s * (room.W / 2 - 4.4), 0, z) * A(0, s * math.pi / 2, 0)
		local function p(name, w, hh, d, x, y, zz, rot, c)
			return b:deco(V3(w * u, hh * u, math.min(8, d * u)), base * CFrame.new(x * u, y * u, zz) * (rot or CFrame.new()), c or stone, mat, { name = name, shadow = true, role = false })
		end
		b:solid(V3(8.6 * u, 2.2 * u, 8), base * CFrame.new(0, 1.1 * u, 0), dark(stone, 0.2), mat, { name = "Plinth", role = false })
		p("Guardian", 6, 7, 3.4, 0, 5.6, 0.4, nil, dark(stone, 0.06)) -- the robe
		p("Guardian", 5.4, 5.4, 3, 0, 11.4, 0.4)
		p("Guardian", 7.8, 2, 3.2, 0, 13.6, 0.4, nil, pale(stone, 0.06)) -- the shoulders
		p("Guardian", 2.6, 3.2, 2.4, 0, 16.2, 0.2) -- the helm
		p("Guardian", 0.5, 2.2, 2.7, 0, 18.4, 0.2, nil, dark(stone, 0.1))
		for k = -1, 1, 2 do
			p("Guardian", 1.5, 6.4, 1.8, k * 3, 10.6, -0.6, A(0.32, 0, k * -0.34))
		end
		p("Sword", 0.8, 12, 0.6, 0, 7, -2.6, nil, pale(stone, 0.2))
		p("Sword", 3.4, 0.7, 0.7, 0, 10.8, -2.6, nil, S.light:Lerp(stone, 0.5))
		-- its eyes, and the fire at its feet
		b:deco(V3(1.5 * u, 0.28 * u, 0.3), base * CFrame.new(0, 16.3 * u, -1.3 * u + 0.1), second(S.light), M.Neon, { name = "Eyes", role = false })
		b:light(b:deco(V3(1, 1, 1), base * CFrame.new(0, 13 * u, -9), WHITE, M.SmoothPlastic, { transparency = 1, name = "GuardLight" }), second(S.light), 44, 1.5)
	end
end

-- a ship that sank here, or what is left of it, its keel over your head
function HALL.hull(b, room, S, r)
	local wood = rgb(88, 82, 70)
	local z = room.D * 0.66
	local y = math.min(room.H - 9, 29)
	local lean = r(-0.12, 0.12)
	local cf = room:cf(0, y, z) * A(0, math.pi / 2 + r(-0.2, 0.2), lean)
	local len = math.min(room.W * 0.94, 96)
	b:deco(V3(3, 3.4, len), cf * CFrame.new(0, -5, 0), dark(wood, 0.2), M.Wood, { name = "Keel", shadow = true, role = false })
	for s = -1, 1, 2 do
		for k = 0, 1 do
			b:deco(V3(1.4, 8, len * (0.96 - k * 0.1)), cf * CFrame.new(s * (3.6 + k * 4.6), -2.6 + k * 5, 0) * A(0, 0, s * (-0.86 + k * 0.5)), dark(wood, k * 0.08), M.WoodPlanks, { name = "Hull", shadow = true, role = false })
		end
		b:shaft(room:at(s * room.W * 0.24, 0, z + s * 10), room.H - 4, 9, pale(S.light, 0.3), s * 0.12)
	end
	for k = -2, 2 do
		b:deco(V3(17, 1.2, 1.4), cf * CFrame.new(0, 3.4, k * len * 0.19), dark(wood, 0.1), M.Wood, { name = "HullRib", role = false })
	end
	local mast = b:deco(V3(room.H * 0.6, 2, 2), room:cf(-room.W * 0.3, y - 6, z + 12) * A(0, 0.5, 0.9), wood, M.Wood, { shape = CYL, name = "Mast", role = false })
	local _ = mast
	b:light(b:deco(V3(1, 1, 1), room:cf(0, y - 9, z), WHITE, M.SmoothPlastic, { transparency = 1, name = "HullLight" }), pale(S.light, 0.2), 58, 1.8)
end

-- a ring of standing stones, broken, hanging in the air over the walls
function HALL.stones(b, room, S, r)
	local stone, mat = pale(select(1, trim(S)), 0.24), M.Slate
	local R = math.min(room.W, room.D) * 0.36
	local y = math.min(room.H + 6, 42)
	local mid = room:at(0, y, room.D * 0.64)
	for k = 1, 10 do
		if k == 4 or k == 8 then
			continue
		end
		local a = k / 10 * math.pi * 2
		local drop = math.sin(k * 2.3) * 3
		b:deco(V3(R * 0.5, 7, 6), CFrame.new(mid + V3(math.cos(a) * R, drop, math.sin(a) * R)) * A(0, -a + math.pi / 2, 0) * A(r(-0.1, 0.1), 0, r(-0.12, 0.12)), dark(stone, (k % 3) * 0.06), mat, { name = "RingStone", shadow = true, role = false })
		if k % 3 == 0 then
			b:deco(V3(R * 0.3, 0.7, 0.4), CFrame.new(mid + V3(math.cos(a) * (R - 3.3), drop, math.sin(a) * (R - 3.3))) * A(0, -a + math.pi / 2, 0), S.light, M.Neon, { name = "Rune", role = false })
		end
	end
	for s = -1, 1, 2 do
		b:deco(V3(9, room.H + 14, 7), room:cf(s * (room.W / 2 + 2), (room.H + 14) / 2, room.D * 0.52) * A(0, 0, s * -0.04), stone, mat, { name = "Megalith", shadow = true, role = false })
	end
	b:light(b:deco(V3(1, 1, 1), CFrame.new(mid - V3(0, 8, 0)), WHITE, M.SmoothPlastic, { transparency = 1, name = "RingLight" }), second(S.light), 58, 1.6)
end

-- an overpass that came down half way
function HALL.overpass(b, room, S, r)
	local concrete = rgb(136, 134, 130)
	local z = room.D * 0.68
	local y = math.min(room.H - 9, 25)
	for s = -1, 1, 2 do
		local w = room.W * (if s < 0 then 0.44 else 0.3)
		local cf = room:cf(s * (room.W / 2 - w / 2), y - (if s < 0 then 0 else 1), z) * A(0, 0, s * -0.07)
		b:deco(V3(w, 3.4, 20), cf, concrete, M.Concrete, { name = "Overpass", shadow = true, role = false })
		b:deco(V3(w, 0.2, 17), cf * CFrame.new(0, 1.8, 0), rgb(74, 76, 82), M.Asphalt, { name = "Overpass", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(w, 3, 1), cf * CFrame.new(0, 3, k * 9.5), concrete, M.Concrete, { name = "Overpass", role = false })
			b:deco(V3(r(5, 9), 0.4, 0.4), cf * CFrame.new(-s * (w / 2 + 2.6), 0, k * 5) * A(0, r(-0.3, 0.3), -s * r(0.1, 0.5)), rgb(120, 72, 50), M.CorrodedMetal, { name = "Rebar", role = false })
		end
		b:deco(V3(5, y, 6), room:cf(s * (room.W / 2 - 4), y / 2, z), dark(concrete, 0.1), M.Concrete, { name = "Pier", role = false })
		b:glow((cf * CFrame.new(-s * w * 0.3, -2.4, 0)).Position, 1.6, if s < 0 then WARM else S.light, 46, 1.9, nil, "lantern_cage")
	end
end

-- (what each takes at most: a budget with less room than that goes without)
Landmarks.COST = { bridge = 20, trestle = 20, tree = 20, ribs = 22, lava = 30, guardians = 34, hull = 20, stones = 18, overpass = 24 }

function Landmarks.hall(b: any, room: any, S: any, spare: number): boolean
	local kind = Landmarks.KIND[b.theme]
	local cost = kind and Landmarks.COST[kind] or 99
	-- (a trap corridor, a maze's cell, a floor of islands, a rest room: their own shape is the point)
	if not kind or spare < cost or room.annex or room.islands or room.grove or room.W < 76 or room.D < 76 or room.H < 30 or room.event == "corridor" or room.event == "gauntlet" or room.event == "rules" or room.event == "quiet" then
		return false
	end
	held(b, room, function()
		HALL[kind](b, room, S, b.rand)
	end)
	return true
end

-- ── the boss's room ──────────────────────────────────────────────────────────
function Landmarks.arena(b: any, room: any, S: any, spare: number, stand: ((Vector3) -> any)?): boolean
	if not room.bossSpot or spare < 30 or room.W < 70 then
		return false
	end
	local rand = rolls(room)
	local tone, mat = trim(S)
	-- (as the floor is really laid: DungeonBuilder.walkable; the builder lightens what it is given by a third)
	local floor = dark(b.floorTone or S.floor[1], 0.24)
	local R = math.min(room.W * 0.42, room.D * 0.34, 78)
	local at = room.bossSpot
	-- the seal: three rings and eight spokes let into the floor, in the place's own stone
	local function disc(d: number, y: number, c: Color3, m: Enum.Material)
		b:deco(V3(0.1, d, d), CFrame.new(at + V3(0, y, 0)) * A(0, 0, math.pi / 2), c, m, { shape = CYL, name = "ArenaSeal", role = false })
	end
	local light = pale(floor, 0.2)
	local ring = dark(floor, 0.5)
	disc(R * 2, 0.05, ring, mat)
	disc(R * 2 - 5, 0.075, light, S.floor[2])
	disc(R * 1.34, 0.1, ring, mat)
	disc(R * 1.34 - 3, 0.125, light, S.floor[2])
	for k = 0, 3 do
		b:deco(V3(R * 2 - 5, 0.1, 2), CFrame.new(at + V3(0, 0.11, 0)) * A(0, k * math.pi / 4 + math.pi / 8, 0), ring, mat, { name = "ArenaSeal", role = false })
	end
	-- the colonnade: pillars down both sides, a fire on every other one
	local tall = math.min(room.H - 3, 34)
	local cave = Landmarks.KIND[b.theme] == "bridge" or Landmarks.KIND[b.theme] == "lava" or Landmarks.KIND[b.theme] == "ribs" or Landmarks.KIND[b.theme] == "tree"
	local fire = second(S.light)
	if fire == WARM then
		fire = rgb(255, 150, 70) -- (deeper: in a cold hall it has to be told from the lamps)
	end
	local n = if spare > 60 then 4 else 3
	for s = -1, 1, 2 do
		for k = 1, n do
			local z = room.D * (0.16 + (k - 0.5) / n * 0.74)
			if not b:freeWall(room, if s < 0 then "left" else "right", z, 5) then
				continue
			end
			local x = s * (room.W / 2 - 5.2)
			local w = if cave then rand(5.4, 7) else 5
			b:solid(V3(w, tall, w), room:cf(x, tall / 2, z) * (if cave then A(rand(-0.05, 0.05), rand(0, 1.4), rand(-0.05, 0.05)) else CFrame.new()), pale(tone, 0.12), mat, { name = "ArenaPillar", role = false })
			if not cave then
				b:deco(V3(8, 2, 8), room:cf(x, 1, z), pale(tone, 0.2), mat, { name = "ArenaFoot", role = false })
				b:deco(V3(8, 2.4, 8), room:cf(x, tall - 1.2, z), pale(tone, 0.2), mat, { name = "ArenaCap", role = false })
			end
			if k % 2 == 1 then
				b:deco(V3(3.4, 1.4, 3.4), room:cf(x - s * 4, 10, z), dark(tone, 0.35), M.Metal, { name = "ArenaFire", role = false })
				b:glow((room:cf(x - s * 4, 11.9, z)).Position, 2.6, fire, 58, 4, BALL, "flame")
			end
		end
	end
	-- a ring of the place's own great pillars out in the floor: something near you and something far,
	-- cover from the boss, and the middle left wide for the fight
	local before = b.count -- (within what the room may still spend: the crown and the corners come after)
	if stand and not room.islands and room.W >= 96 then
		for s = -1, 1, 2 do
			for _, a in { 0.2, 0.5, 0.8, 0.98 } do
				local lx = s * room.W * (0.21 + 0.1 * math.sin(a * math.pi))
				local p = room:at(lx, 0, room.D * (0.1 + a * 0.76))
				local clear = b.count - before < spare - 62 and math.abs(lx) >= 24 and (p - at).Magnitude >= 30
				for _, q in room.spawns or {} do
					clear = clear and (p - q).Magnitude >= 15
				end
				for _, box in room.blocks do
					local l = box.cf:PointToObjectSpace(p)
					clear = clear and (math.abs(l.X) > box.half.X + 11 or math.abs(l.Z) > box.half.Z + 11)
				end
				if clear then
					-- (each remembered: it can come down, server/HunterLive/Dungeon's D.arenaTurn)
					local n0 = #b.into:GetChildren()
					stand(p)
					local parts = {}
					for k, q in b.into:GetChildren() do
						if k > n0 then
							table.insert(parts, q)
						end
					end
					room.standing = room.standing or {}
					table.insert(room.standing, { at = p, parts = parts })
					b:flatAt(p, 15, dark(floor, 0.42), mat)
				end
			end
		end
	end
	-- the corners cut off: a great mass across each, so the room is a ring to fight in and not a box
	for sx = -1, 1, 2 do
		for sz = 0, 1 do
			local z = if sz == 0 then 13 else room.D - 13
			local clear = math.abs(sx * (room.W / 2 - 13)) > 34 and b:freeWall(room, if sx < 0 then "left" else "right", z, 16)
			for _, box in room.blocks do
				local p = room:at(sx * (room.W / 2 - 12), 0, z)
				clear = clear and (V3(box.cf.Position.X - p.X, 0, box.cf.Position.Z - p.Z)).Magnitude > 20 + math.max(box.half.X, box.half.Z)
			end
			if not clear then
				continue
			end
			local high = if S.sky then math.min(room.H, 40) * 0.8 else room.H
			local turn = A(0, sx * (if sz == 0 then 1 else -1) * math.pi / 4, 0)
			local foot = room:cf(sx * (room.W / 2 - 9), 0, if sz == 0 then 9 else room.D - 9) * turn
			local mass = b:solid(V3(36, high, 13), foot * CFrame.new(0, high / 2, 0), pale(S.wall[1], 0.04), S.wall[2], { name = "ArenaCorner", role = if cave then "rock_mass" else false })
			-- (it stands in the floor: monsters steer round it, see DungeonBuilder's terrain)
			mass:SetAttribute("Terrain", true)
			table.insert(room.blocks, { cf = mass.CFrame, half = mass.Size / 2, part = mass })
			if cave then
				for k = -1, 1, 2 do
					b:deco(V3(14, high * rand(0.4, 0.66), 18), foot * CFrame.new(k * 12, high * 0.24, 0) * A(0, k * 0.4, k * 0.05), dark(S.wall[1], 0.1), S.wall[2], { name = "ArenaCorner", shadow = true, role = "rock_mass" })
				end
			else
				for k = -1, 1, 2 do
					b:deco(V3(37, 2.6, 15.4), foot * CFrame.new(0, if k < 0 then 1.3 else high - 1.3, 0), pale(S.wall[1], 0.12), S.wall[2], { name = "ArenaCourse", role = false })
					b:deco(V3(13, high * 0.5, 0.8), foot * CFrame.new(0, high * 0.36, k * 6.6), dark(S.wall[1], 0.45), S.wall[2], { name = "ArenaNiche", role = false })
				end
			end
		end
	end
	-- the crown: a ring over the boss, light falling through it
	if not S.sky then
		local r2 = R * 0.62
		local y = room.H - 4
		for k = 1, 8 do
			local a = k / 8 * math.pi * 2
			b:deco(V3(r2 * 0.84, 4.4, 3.4), CFrame.new(at + V3(math.cos(a) * r2, y, math.sin(a) * r2)) * A(0, -a + math.pi / 2, 0) * A(0.24, 0, 0), pale(tone, 0.1), mat, { name = "ArenaCrown", shadow = true, role = false })
		end
		-- eight great ribs up from the walls to the ring that holds it
		for k = 1, 8 do
			local a = (k - 0.5) / 8 * math.pi * 2
			local dx, dz = math.cos(a), math.sin(a)
			local near = V3(at.X + dx * r2, at.Y + room.H - 3.4, at.Z + dz * r2)
			-- (to the wall it runs at)
			local far = room:at(0, 0, room.D / 2)
			local tx = if math.abs(dx) > 0.01 then ((room.W / 2 - 1) * math.sign(dx) + far.X - near.X) / dx else math.huge
			local tz = if math.abs(dz) > 0.01 then ((room.D / 2 - 1) * math.sign(dz) + far.Z - near.Z) / dz else math.huge
			local len = math.min(tx, tz)
			if len > 12 then
				local out = near + V3(dx * len, -math.min(room.H * 0.34, len * 0.45, room.H - 19), dz * len)
				b:deco(V3(3.2, 4.6, (out - near).Magnitude + 3), CFrame.lookAt((near + out) / 2, out), dark(tone, 0.12), mat, { name = "ArenaRib", shadow = true, role = false })
			end
		end
		b:deco(V3(0.3, r2 * 1.7, r2 * 1.7), CFrame.new(at + V3(0, room.H - 0.4, 0)) * A(0, 0, math.pi / 2), pale(S.light, 0.35), M.SmoothPlastic, { shape = CYL, name = "ArenaOculus", role = false })
	end
	-- a warm fire (in a hot place a cold one) low behind the boss: its shape stands out against it, and a
	-- dark hall has a far end to walk towards. Two bowls on the far wall, never put out (KeepLamp: client/Lamps)
	for s = -1, 1, 2 do
		local p = (room:cf(s * 20, 11.4, room.D - 4.4)).Position
		b:deco(V3(6, 2, 6), CFrame.new(p), dark(tone, 0.35), M.Metal, { name = "ArenaFire", role = false })
		b:deco(V3(1.2, 1.2, 4), CFrame.new(p) * CFrame.new(0, -0.6, -2.2), dark(tone, 0.35), M.Metal, { name = "ArenaFire", role = false })
		local g = b:glow(p + V3(0, 2.6, 0), 3.6, fire, 60, 5, BALL, "flame")
		local l = g:FindFirstChildWhichIsA("PointLight") or b:light(g, fire, 60, 5)
		l:SetAttribute("KeepLamp", true)
		-- and two by the door you come in at: the first thing you stand in is warm
		b:brazier(room:cf(s * 17, 0, 1) * A(0, 0, 0), fire, 5, 6, 4)
	end
	b:shaft(at, room.H - 3, R * 0.7, pale(S.light, 0.4), 0)
	b:light(b:deco(V3(1, 1, 1), CFrame.new(at + V3(0, math.min(room.H - 8, 30), 0)), WHITE, M.SmoothPlastic, { transparency = 1, name = "ArenaLight" }), pale(S.light, 0.45), 60, 2.6)
	return true
end

-- WHAT TURNS THE FIGHT: the place's own danger asleep in the boss's floor (vents, cracks, pools, thorn
-- beds, by its hazard), dark and harmless in the first phase. When the boss changes, so does the floor:
-- they light up, and now and then the ones nearest you go off, marked first (server/HunterLive/Dungeon,
-- D.arenaTurn and D.arenaStep). returns the marks.
function Landmarks.sleeping(b: any, room: any, S: any, hz: any): { any }
	local out = {}
	if not room.bossSpot or room.islands or room.W < 70 then
		return out
	end
	local rand = rolls(room)
	local floor = b.floorTone or S.floor[1]
	local asleep = dark(floor, 0.62)
	local line = hz.shape == "line"
	local want = if line then 5 else 7
	for _ = 1, 90 do
		if #out >= want then
			break
		end
		local x, z = rand(-room.W / 2 + 26, room.W / 2 - 26), rand(30, room.D - 26)
		local p = room:at(x, 0, z)
		local ok = (p - room.bossSpot).Magnitude > 16
		for _, m in out do
			ok = ok and (m.at - p).Magnitude > 30
		end
		for _, box in room.blocks do
			local l = box.cf:PointToObjectSpace(p)
			ok = ok and (math.abs(l.X) > box.half.X + 11 or math.abs(l.Z) > box.half.Z + 11)
		end
		if ok then
			local y = 0.2 + #out * 0.008
			if line then
				local a = rand(0, math.pi)
				local len = math.min(44, room.W * 0.3)
				local dir = V3(math.cos(a), 0, math.sin(a))
				local from = p - dir * len / 2
				local parts = {}
				-- (a crack in three crooked pieces)
				for k = -1, 1 do
					table.insert(parts, b:deco(V3(len / 3 + 1.5, 0.12, if k == 0 then 2.2 else 1.3), CFrame.new(p + dir * k * len / 3 + V3(0, y, 0)) * A(0, -a + (if k == 0 then 0.12 else -0.1), 0), asleep, M.Slate, { name = "Sleeping", role = false }))
				end
				table.insert(out, { shape = "line", at = from, dir = dir, length = len, width = 8, parts = parts, near = p })
			else
				local r = rand(8, 10)
				local parts = {
					b:deco(V3(0.12, r * 2, r * 2), CFrame.new(p + V3(0, y, 0)) * A(0, 0, math.pi / 2), dark(asleep, 0.25), M.Slate, { shape = CYL, name = "Sleeping", role = false }),
					b:deco(V3(0.12, r * 1.3, r * 1.3), CFrame.new(p + V3(0, y + 0.05, 0)) * A(0, 0, math.pi / 2), asleep, M.Slate, { shape = CYL, name = "Sleeping", role = false }),
				}
				table.insert(out, { shape = "circle", at = p, radius = r, parts = parts, near = p })
			end
		end
	end
	return out
end

-- NAMED SPOTS for what is staged in a boss's room (cutscenes, a boss's entrance, its second phase), worked
-- out from what was really built there, so none is inside a wall or a pillar. Each is a CFrame that looks
-- where something standing there would look. On the server: layout room.stage[name]. On the client: the
-- Attachment of that name (WorldCFrame) in the unseen Part "BossStage" of the room's model.
--   Boss       the floor where it fights, looking at the door you came in by
--   Throne     behind it by the far wall: the top of what is there to sit or stand on, or the floor
--              (attribute Seat: is there something; Clear: studs of open air over it)
--   Ceiling    high over the boss, looking down, under the vault (attribute Open: only sky above)
--   WallLeft, WallRight   on a side wall 14 up, looking at the boss, nothing in the way out
--   Pit        the mark in the floor nearest the boss, the one that wakes in the second phase
--   Door       the floor just inside the way in, looking at the boss
--   CamDoor, CamLow, CamLeft, CamRight, CamHigh, CamBack   where a camera may stand: open air round it
--              and nothing between it and the boss (attribute Clear: false if no such place was found).
--              CamDoor's attribute Push: the straight way from it to CamLow is open, for one long move
Landmarks.SPOTS = { "Boss", "Throne", "Ceiling", "WallLeft", "WallRight", "Pit", "Door", "CamDoor", "CamLow", "CamLeft", "CamRight", "CamHigh", "CamBack" }
function Landmarks.stage(b: any, room: any, S: any, holder: Instance): { [string]: CFrame }
	local boss = room.bossSpot
	local solid = {}
	for _, p in holder:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.6 then
			local top = p.CFrame:VectorToWorldSpace(p.Size)
			if math.max(math.abs(top.X), math.abs(top.Y), math.abs(top.Z)) > 1 and p.CFrame.Position.Y + p.Size.Magnitude > room.floorY + 0.6 then
				table.insert(solid, { cf = p.CFrame, half = p.Size / 2, part = p })
			end
		end
	end
	-- (a small crumb or a chain is no wall: only what is a stud thick or more hides a boss)
	local function free(at: Vector3, gap: number): boolean
		for _, o in solid do
			local l = o.cf:PointToObjectSpace(at)
			if math.abs(l.X) < o.half.X + gap and math.abs(l.Y) < o.half.Y + gap and math.abs(l.Z) < o.half.Z + gap then
				return false
			end
		end
		return true
	end
	local function open(from: Vector3, to: Vector3, gap: number): boolean
		for _, o in solid do
			local a, z = o.cf:PointToObjectSpace(from), o.cf:PointToObjectSpace(to)
			local d = z - a
			local t0, t1 = 0, 1
			for _, k in { "X", "Y", "Z" } do
				local p, v, h = (a :: any)[k], (d :: any)[k], (o.half :: any)[k] + gap
				if math.abs(v) < 1e-6 then
					if math.abs(p) > h then
						t0 = 2
					end
				else
					local u, w = (-h - p) / v, (h - p) / v
					t0, t1 = math.max(t0, math.min(u, w)), math.min(t1, math.max(u, w))
				end
			end
			if t0 <= t1 then
				return false
			end
		end
		return true
	end
	local out, attrs = {} :: { [string]: CFrame }, {} :: { [string]: any }
	-- (looks along the way to `to`; straight down it keeps the room's own bearing)
	local function face(at: Vector3, to: Vector3): CFrame
		local d = to - at
		if V3(d.X, 0, d.Z).Magnitude < 0.5 then
			return CFrame.new(at) * A(if d.Y < 0 then -math.pi / 2 else math.pi / 2, 0, 0)
		end
		return CFrame.lookAt(at, to)
	end
	local bz = room.zNear - boss.Z
	local bx = boss.X - room.cx
	local fy = room.floorY
	local chest = V3(boss.X, fy + 9, boss.Z)
	local door = room:at(0, 0, 8)
	out.Boss = face(boss, V3(door.X, boss.Y, door.Z))
	out.Door = face(door, V3(boss.X, door.Y, boss.Z))
	-- the throne: the highest broad thing behind the boss that isn't up a wall
	do
		local best, y = room:at(0, 0, math.min(room.D - 9, bz + 26)), nil
		for _, o in solid do
			local p = o.part
			local l = V3(o.cf.Position.X - room.cx, 0, room.zNear - o.cf.Position.Z)
			local flatTop = math.abs(o.cf.UpVector.Y) > 0.99
			local top = o.cf.Position.Y + o.half.Y
			if flatTop and p.CanCollide and math.abs(l.X) < 4 and l.Z > bz + 8 and l.Z < room.D - 1 and p.Size.X >= 6 and p.Size.Z >= 4 and top > fy + 1.5 and top < fy + 16 and (y == nil or top > y) then
				if free(V3(o.cf.Position.X, top + 5, o.cf.Position.Z), 0.5) then
					best, y = V3(o.cf.Position.X, top, o.cf.Position.Z), top
				end
			end
		end
		local clear = 4
		while clear < 40 and best.Y + clear < fy + room.H and free(best + V3(0, clear, 0), 0.5) do
			clear += 2
		end
		out.Throne = face(best, V3(door.X, best.Y, door.Z))
		attrs.Throne = { Seat = y ~= nil, Clear = clear }
	end
	-- the vault over it
	do
		local y = math.min(room.H - 3, 60)
		while y > 14 and not free(V3(boss.X, fy + y, boss.Z), 2.5) do
			y -= 2
		end
		local up = V3(boss.X, fy + y, boss.Z)
		out.Ceiling = CFrame.new(up) * A(-math.pi / 2, 0, 0)
		attrs.Ceiling = { Open = S.sky ~= nil and S.sky ~= false, Clear = open(up, boss + V3(0, 2, 0), 1) }
	end
	for _, w in { { "WallLeft", -1 }, { "WallRight", 1 } } do
		local s = w[2] :: number
		local done = nil
		for _, off in { 0, -8, 8, -16, 16, -26, 24, -36, -46 } do
			for _, inn in { 3, 6, 10, 15 } do
				local at = room:at(s * (room.W / 2 - inn), 14, math.clamp(bz + off, 10, room.D - 10))
				if not done and free(at, 2) and open(at, chest, 1) then
					done = at
				end
			end
		end
		out[w[1] :: string] = face(done or room:at(s * (room.W / 2 - 15), 14, bz), chest)
		attrs[w[1] :: string] = { Clear = done ~= nil }
	end
	do
		local pit, near = nil, math.huge
		for _, m in room.sleeping or {} do
			local d = (m.near - boss).Magnitude
			if d < near then
				pit, near = m.near, d
			end
		end
		out.Pit = face(pit or boss, if pit and near > 1 then V3(boss.X, pit.Y, boss.Z) else door)
		attrs.Pit = { Mark = pit ~= nil }
	end
	-- cameras: the first place on each list with air round it and the boss in plain sight
	local function cam(name: string, list: { { number } }, at: Vector3)
		for tight = 1, 2 do
			for _, c in list do
				local p = room:at(math.clamp(c[1], -room.W / 2 + 6, room.W / 2 - 6), c[2], math.clamp(c[3], 5, room.D - 5))
				if free(p, if tight == 1 then 2.5 else 1.2) and open(p, at, if tight == 1 then 0.8 else 0.1) then
					out[name] = face(p, at)
					attrs[name] = { Clear = true }
					return
				end
			end
		end
		out[name] = face(room:at(bx, 10, math.max(6, bz - 30)), at)
		attrs[name] = { Clear = false }
	end
	local function spread(xs: { number }, ys: { number }, zs: { number }): { { number } }
		local list = {}
		for _, y in ys do
			for _, z in zs do
				for _, x in xs do
					table.insert(list, { x, y, z })
				end
			end
		end
		return list
	end
	local ceil = room.H - 6
	cam("CamLow", spread({ bx, bx - 6, bx + 6, bx - 12, bx + 12, bx - 18, bx + 18 }, { 3, 5, 8 }, { bz - 28, bz - 24, bz - 34, bz - 20, bz - 40 }), chest)
	cam("CamDoor", spread({ 0, -6, 6, -12, 12, -18, 18, -26, 26 }, { 7, 10, 14 }, { 12, 18, 24, 30, 38 }), chest)
	local far = { 36, 30, 42, 24, 48, 20 }
	for _, w in { { "CamLeft", -1 }, { "CamRight", 1 } } do
		local xs = {}
		for _, x in far do
			table.insert(xs, bx + (w[2] :: number) * x)
		end
		cam(w[1] :: string, spread(xs, { 9, 13, 18 }, { bz - 8, bz, bz - 16, bz + 8, bz - 24 }), chest)
	end
	cam("CamHigh", spread({ bx, bx - 10, bx + 10, bx - 20, bx + 20, bx - 30, bx + 30 }, { math.min(ceil, 40), math.min(ceil, 34), math.min(ceil, 28), 22 }, { bz - 40, bz - 32, bz - 50, bz - 24 }), chest)
	cam("CamBack", spread({ bx + 7, bx - 7, bx, bx + 12, bx - 12 }, { 15, 19, 12, 23 }, { bz + 18, bz + 14, bz + 22, bz + 10 }), chest)
	attrs.CamDoor.Push = attrs.CamDoor.Clear and attrs.CamLow.Clear and open(out.CamDoor.Position, out.CamLow.Position, 1)
	local host = b:deco(V3(1, 1, 1), CFrame.new(boss + V3(0, 1, 0)), WHITE, M.SmoothPlastic, { transparency = 1, name = "BossStage", role = false })
	host.CanQuery = false
	host.CanTouch = false
	for _, name in Landmarks.SPOTS do
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = host.CFrame:ToObjectSpace(out[name])
		for k, v in attrs[name] or {} do
			a:SetAttribute(k, v)
		end
		a.Parent = host
	end
	return out
end

return Landmarks
