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
local give = (require(script.Parent:WaitForChild("Breath")) :: any).give -- (a long search goes on in the next frame)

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
-- (the newer places: one of these too, whichever suits it best)
for id, kind in {
	orchard = "tree", pantry = "trestle", luggage = "trestle", lilypond = "tree", papergarden = "tree", leviathan = "ribs", upturned = "overpass",
	funfair = "trestle", carnival = "trestle", lastshow = "trestle", nightschool = "trestle", wreck = "hull", opera = "guardians", observatory = "stones", hourglass = "stones",
	eclipse = "stones", glasswood = "tree", worldspine = "ribs", glasssea = "hull", choir = "guardians", dyingstar = "stones", kingsroad = "guardians", firstgate = "stones",
} do
	Landmarks.KIND[id] = kind
end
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
-- is p, on the floor, within `gap` of where a box stands? (Something leaning or lying down: the floor
-- under all of it, not the side it happens to call X)
local function over(box: any, p: Vector3, gap: number): boolean
	local cf, half = box.cf, box.half
	if math.abs(cf.UpVector.Y) > 0.9 then
		local l = cf:PointToObjectSpace(p)
		return math.abs(l.X) < half.X + gap and math.abs(l.Z) < half.Z + gap
	end
	local r, u, f = cf.RightVector, cf.UpVector, cf.LookVector
	local wide = math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(f.X) * half.Z
	local deep = math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(f.Z) * half.Z
	local off = p - cf.Position
	return math.abs(off.X) < wide + gap and math.abs(off.Z) < deep + gap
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

Landmarks.held = held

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
			-- (joint to joint, whatever the hall's width and height: written as angles, in a wide hall they were three loose slabs)
			local P = { { reach - 2.4, 0 }, { reach - 5, h * 0.6 }, { reach * 0.62, h * 0.9 }, { 1.4, h + 0.6 } }
			for q = 1, 3 do
				local x0, y0, x1, y1 = P[q][1], P[q][2], P[q + 1][1], P[q + 1][2]
				local long = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
				local w = 3.9 - q * 0.5
				b:deco(V3(w, long + w * 0.7, w + 0.6), room:cf(s * (x0 + x1) / 2, (y0 + y1) / 2, z) * A(0, 0, s * math.atan2(x0 - x1, y1 - y0)), dark(bone, (q - 1) * 0.05), M.Limestone, { name = "Rib", shadow = q < 3, role = false })
			end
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

-- the gates of a ring of standing stones, older than the hall: two great uprights and the stone that lies across them, each
-- side of the way, and the greatest over the way itself (they were ten slabs with nothing under them)
function HALL.stones(b, room, S, r)
	local stone, mat = pale(select(1, trim(S)), 0.24), M.Slate
	local mid = room:at(0, math.min(room.H + 6, 42), room.D * 0.64)
	local out = room.W / 2 - 4 -- (inside its own walls: behind them may lie another hall)
	local n = 0
	local function slab(size: Vector3, cf: CFrame, name: string)
		n += 1
		b:deco(size, cf, dark(stone, (n % 3) * 0.06), mat, { name = name, shadow = true, role = false })
	end
	for s = -1, 1, 2 do
		local h = math.min(room.H * 0.8, 30)
		for k, f in { 0.28, 0.78 } do
			local z = room.D * f
			for q = -1, 1, 2 do
				slab(V3(6, h, 5.4), room:cf(s * out, h / 2, z + q * 9) * A(0, r(-0.1, 0.1), q * 0.02), "Megalith")
			end
			slab(V3(7, 5.4, 27), room:cf(s * out, h + 2.4, z) * A(r(-0.03, 0.03), r(-0.05, 0.05), 0), "RingStone")
			b:deco(V3(0.5, 0.9, 12), room:cf(s * (out - 3.5), h + 2.4, z), S.light, M.Neon, { name = "Rune", role = false })
			local _ = k
		end
		slab(V3(8, room.H + 14, 7), room:cf(s * out, (room.H + 14) / 2, room.D * 0.52) * A(0, 0, s * -0.02), "Megalith")
	end
	slab(V3(room.W + 2, 7, 7.6), room:cf(0, room.H + 16.6, room.D * 0.52) * A(0, 0, 0.012), "RingStone")
	b:deco(V3(room.W * 0.3, 1, 0.5), room:cf(0, room.H + 16.6, room.D * 0.52 - 3.9), S.light, M.Neon, { name = "Rune", role = false })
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

-- ── the boss's own thing, seen from the door ────────────────────────────────
-- the light on a boss: one strong colour from its end of the room, the rest left dark
Landmarks.KEY = {
	cavern = rgb(80, 190, 255), mine = rgb(255, 176, 84), nest = rgb(160, 255, 96), fort = rgb(255, 132, 56), crypt = rgb(255, 160, 80),
	ruin = rgb(70, 236, 210), grove = rgb(255, 110, 70), ice = rgb(140, 214, 255), forge = rgb(255, 104, 34), throne = rgb(196, 96, 255),
	colosseum = rgb(255, 204, 130),
}
-- the hue a boss room's stone is turned to, where its own is too near the colour of what glows in it
Landmarks.STONE = { cavern = rgb(128, 88, 62), ice = rgb(88, 92, 124), ruin = rgb(140, 118, 88), nest = rgb(104, 84, 108) }
-- what stands against the far wall (throne, tomb, furnace, nest: a theme's `boss`) made `k` times as big
-- about the foot of that wall. Nothing goes through the roof; what stood wide of it keeps inside the walls.
function Landmarks.grow(b: any, room: any, parts: { any }, k: number)
	local foot = room:at(0, 0, room.D)
	local most = room.H - 1
	local set = { x = 0, deep = 0, top = 0 }
	local wide = room.W / 2 - 15
	for _, p in parts do
		local cf, size = p.CFrame, p.Size
		local at = cf.Position - foot
		-- (how far it reaches along the room's axes)
		local function reach(s: Vector3): Vector3
			local r, u, l = cf.RightVector * s.X / 2, cf.UpVector * s.Y / 2, cf.LookVector * s.Z / 2
			return V3(math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z))
		end
		local e = reach(size)
		local ky = if (at.Y + e.Y) * k > most then math.max(1, most / math.max(1, at.Y + e.Y)) else k
		if at.Y + e.Y > most then
			ky = 1
		end
		local function long(a: Vector3): number
			return V3(a.X * k, a.Y * ky, a.Z * k).Magnitude
		end
		p.Size = V3(size.X * long(cf.RightVector), size.Y * long(cf.UpVector), size.Z * long(cf.LookVector))
		local e2 = reach(p.Size)
		local x = math.clamp(at.X * k, -math.max(0, wide - e2.X), math.max(0, wide - e2.X))
		p.CFrame = CFrame.new(foot + V3(x, at.Y * ky, at.Z * k)) * cf.Rotation
		p:SetAttribute("SetPiece", true)
		-- (a small glowing thing, grown, is a big bright surface: Hunter/NeonRule)
		if p.Material == M.Neon and not p:GetAttribute("NeonOK") then
			b.neon(p)
		end
		if p.CanCollide and at.Y * ky - e2.Y < 14 then
			local front = at.Z * k + e2.Z
			set.x = math.max(set.x, math.abs(x) + e2.X)
			set.deep = math.max(set.deep, front)
			set.top = math.max(set.top, at.Y * ky + e2.Y)
			if front > 8 then
				p:SetAttribute("Terrain", true)
				set.part = if set.part and set.part.Size.Magnitude > p.Size.Magnitude then set.part else p
			end
		end
	end
	if set.part then
		-- (one block for the whole of it: pillars, marks and monsters keep clear)
		table.insert(room.blocks, { cf = CFrame.new(foot + V3(0, 10, set.deep / 2)), half = V3(set.x, 10, set.deep / 2), part = set.part, long = true })
	end
	room.set = set
end

-- a soft shaft of light: three beams one inside the other, so its edge fades
local function ray(b: any, host: BasePart, from: Vector3, to: Vector3, wide: number, color: Color3, clear: number)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "RayTop", "RayFoot"
	a0.CFrame, a1.CFrame = host.CFrame:ToObjectSpace(CFrame.new(from)), host.CFrame:ToObjectSpace(CFrame.new(to))
	a0.Parent, a1.Parent = host, host
	for k = 1, 3 do
		local m = Instance.new("Beam")
		m.Name = "LightShaft"
		m.Attachment0, m.Attachment1 = a0, a1
		m.Width0, m.Width1 = wide * 0.55 * (1.15 - k * 0.27), wide * (1.15 - k * 0.27)
		m.Color = ColorSequence.new(color)
		m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.55, clear + (1 - clear) * 0.45), NumberSequenceKeypoint.new(1, 1) })
		m.LightEmission, m.LightInfluence = 0.8, 0
		m.FaceCamera = true
		m.Segments = 1
		m.Parent = host
	end
end

local function spot(b: any, from: Vector3, to: Vector3, color: Color3, angle: number, bright: number, range: number?)
	local h = b:deco(V3(1, 1, 1), CFrame.lookAt(from, to), WHITE, M.SmoothPlastic, { transparency = 1, name = "KeyLight", role = false })
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Color = color
	l.Angle = angle
	l.Range = range or 60
	l.Brightness = bright
	l.Shadows = false
	l:SetAttribute("DungeonLamp", true)
	l:SetAttribute("KeepLamp", true)
	l:SetAttribute("KeyLight", true) -- (client/DungeonMood leaves its brightness as it is)
	l.Parent = h
	b.lights += 1
	return h
end

local function keyOf(b: any, S: any): Color3
	return S.key or Landmarks.KEY[b.theme] or pale(S.light, 0.1)
end

-- the light's falloff, laid into the room's own stone so it holds on every device: warm and pale by the
-- boss, darker and colder the further off. What you walk on and what glows is left as it is.
function Landmarks.bake(b: any, room: any, S: any, holder: Instance)
	if not room.bossSpot or room.islands then
		return
	end
	local key = keyOf(b, S)
	local from = V3(room.bossSpot.X, room.floorY + 14, room.bossSpot.Z)
	local reach = math.max(70, room.D * 0.55)
	local cold = rgb(20, 24, 44)
	local own = Landmarks.STONE[b.theme] -- (stone that must part from what glows in it)
	local function tone(c: Color3, at: Vector3): Color3
		local t = math.clamp(((at - from).Magnitude - 34) / reach, 0, 1)
		if t < 0.25 then
			return c:Lerp(key, 0.12 * (1 - t * 4))
		end
		return c:Lerp(cold, (t - 0.25) / 0.75 * 0.5)
	end
	for _, p in holder:GetDescendants() do
		if p:IsA("BasePart") and p.Material ~= M.Neon and p.Transparency < 0.9 and not p:GetAttribute("Floor") and p.Name ~= "Sleeping" and p.Name ~= "Floor" and p.Name ~= "Ledge" and p.Name ~= "Ramp" and p.Name ~= "Crowd" and p.Name ~= "ArenaSeal" and p.Name ~= "Pool" then
			local c = p.Color
			if own and (p.Material == S.wall[2] or p.Material == M.Rock or p.Material == M.Slate) and p.Name ~= "Ground" then
				local y = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
				local o = own.R * 0.3 + own.G * 0.59 + own.B * 0.11
				local k = y / o * 0.9
				c = Color3.new(math.min(1, own.R * k), math.min(1, own.G * k), math.min(1, own.B * k))
			end
			p.Color = tone(c, p.CFrame.Position)
		end
	end
	local wall = holder:GetAttribute("WallTint")
	if typeof(wall) == "Color3" then
		holder:SetAttribute("WallTint", wall:Lerp(cold, 0.3))
	end
end

-- THE LIGHT: from high behind the boss out over the floor in front of it, another up at what it guards
-- (pale and shining stone gives its light back: there it burns at half)
local PALE = { ice = true, crevasse = true, snowfield = true, coral = true, skyisle = true, saltflat = true, citadel = true, celestial = true, sanctum = true, lavatube = true }
function Landmarks.key(b: any, room: any, S: any)
	local k0 = if PALE[b.theme] then 0.5 else 1
	local at = room.bossSpot
	local set = room.set or { x = 20, deep = 10, top = 20 }
	local color = keyOf(b, S)
	local z = room.D - math.max(6, set.deep * 0.5)
	local y = math.min(room.H - 5, 46)
	local high = room:at(0, y, z)
	spot(b, high, at + V3(0, 0, 6), color, 86, 5.5 * k0)
	for s = -1, 1, 2 do
		spot(b, room:at(s * math.min(set.x + 4, room.W / 2 - 14), y * 0.8, z), room:at(s * 12, 0, room.D * 0.62), color, 62, 3 * k0)
	end
	spot(b, room:at(0, 3, math.max(room.D * 0.7 + 6, room.D - set.deep - 26)), room:at(0, math.min(set.top, room.H) * 0.55, room.D), color, 100, 2.8 * k0) -- (the boss walks right over this one)
	-- the shafts: from behind the boss over its shoulders, and down through the crown
	local host = b:deco(V3(1, 1, 1), CFrame.new(high), WHITE, M.SmoothPlastic, { transparency = 1, name = "Rays", role = false })
	for s = -1, 1 do
		ray(b, host, room:at(s * 16, room.H - 6, room.D - 4), at + V3(s * 26, 1, 14 - math.abs(s) * 8), 20, color, 0.86)
	end
	if not S.sky then
		for k = 1, 3 do
			local a = k * 2.1
			ray(b, host, at + V3(math.cos(a) * 9, room.H - 3, math.sin(a) * 9), at + V3(math.cos(a) * 24, 0.5, math.sin(a) * 24), 15, pale(S.light, 0.4), 0.9)
		end
	end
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
	local light = pale(floor, 0.2):Lerp(keyOf(b, S), 0.2) -- (the pool of the boss's own light)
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
			for _, a in { 0.2, 0.5, 0.8, 0.04, 0.98 } do
				local lx = s * room.W * (0.21 + 0.1 * math.sin(a * math.pi))
				local p = room:at(lx, 0, room.D * (0.1 + a * 0.76))
				local clear = b.count - before < spare - 62 and math.abs(lx) >= 24 and (p - at).Magnitude >= 30
				for _, q in room.spawns or {} do
					clear = clear and (p - q).Magnitude >= 15
				end
				for _, box in room.blocks do
					clear = clear and not over(box, p, 13)
				end
				if clear then
					-- (each remembered: it can come down, server/HunterLive/Dungeon's D.arenaTurn)
					local n0 = #b.into:GetChildren()
					local b0 = #room.blocks
					stand(p)
					local parts = {}
					local wider = S.greatPillar or (if room.W >= 150 then 1.6 else 1.35)
					for k, q in b.into:GetChildren() do
						if k > n0 then
							table.insert(parts, q)
							-- (a great one: big enough to hide a party behind, seen from the door)
							if q:IsA("BasePart") then
								local cf, size = q.CFrame, q.Size
								local off = cf.Position - p
								local function long(v: Vector3): number
									return V3(v.X * wider, v.Y, v.Z * wider).Magnitude
								end
								q.Size = V3(size.X * long(cf.RightVector), size.Y * long(cf.UpVector), size.Z * long(cf.LookVector))
								q.CFrame = CFrame.new(p + V3(off.X * wider, off.Y, off.Z * wider)) * cf.Rotation
							end
						end
					end
					for k = b0 + 1, #room.blocks do
						local box = room.blocks[k]
						if box.part then
							box.cf, box.half = box.part.CFrame, box.part.Size / 2
						end
					end
					room.standing = room.standing or {}
					table.insert(room.standing, { at = p, parts = parts })
					-- (its foot: two square courses of the place's own stone, one turned on the other)
					for k = 0, 1 do
						local foot = b:deco(V3(13.5 - k * 0.6, 0.7 + k * 0.5, 13.5 - k * 0.6), CFrame.new(p + V3(0, 0.35 + k * 0.25, 0)) * A(0, k * math.pi / 4, 0), if k == 0 then dark(tone, 0.12) else tone, mat, { name = "ArenaFoot", role = false })
						foot.CanCollide = false
						table.insert(parts, foot)
					end
				end
			end
		end
	end
	-- the corners cut off: a great mass across each, so the room is a ring to fight in and not a box
	for sx = -1, 1, 2 do
		for sz = 0, 1 do
			local z = if sz == 0 then 13 else room.D - 13
			local clear = math.abs(sx * (room.W / 2 - 13)) > 34 and b:freeWall(room, if sx < 0 then "left" else "right", z, 16)
			-- (and never before a way in or out near the corner of its own wall: a tower's ramp comes in just there, and
			-- the door to the boss had a wall behind it with a foot of air beside it)
			clear = clear and b:freeWall(room, if sz == 0 then "near" else "far", room.W / 2 + sx * (room.W / 2 - 9), 22)
			for _, box in room.blocks do
				local l = box.cf:PointToObjectSpace(room:at(sx * (room.W / 2 - 12), 0, z))
				clear = clear and (V3(math.max(0, math.abs(l.X) - box.half.X), 0, math.max(0, math.abs(l.Z) - box.half.Z))).Magnitude > 20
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
		local out = if room.set and room.set.x > 0 then math.clamp(room.set.x + 7, 20, room.W / 2 - 14) else 20
		local p = (room:cf(s * out, 12.4, room.D - 5)).Position
		b:deco(V3(8, 2.4, 8), CFrame.new(p), dark(tone, 0.35), M.Metal, { name = "ArenaFire", role = false })
		b:deco(V3(1.2, 1.2, 4), CFrame.new(p) * CFrame.new(0, -0.6, -2.2), dark(tone, 0.35), M.Metal, { name = "ArenaFire", role = false })
		local g = b:glow(p + V3(0, 3.2, 0), 4, fire, 60, 5, BALL, "flame")
		local l = g:FindFirstChildWhichIsA("PointLight") or b:light(g, fire, 60, 5)
		l:SetAttribute("KeepLamp", true)
		-- and two by the door you come in at: the first thing you stand in is warm
		b:brazier(room:cf(s * 17, 0, 1) * A(0, 0, 0), fire, 5, 6, 4)
	end
	b:shaft(at, room.H - 3, R * 0.7, pale(S.light, 0.4), 0)
	b:light(b:deco(V3(1, 1, 1), CFrame.new(at + V3(0, math.min(room.H - 8, 30), 0)), WHITE, M.SmoothPlastic, { transparency = 1, name = "ArenaLight" }), pale(S.light, 0.45), 46, 1.1)
	Landmarks.key(b, room, S)
	return true
end

-- WHAT TURNS THE FIGHT: the place's own danger asleep in the boss's floor (vents, cracks, pools, thorn
-- beds, by its hazard), dark and harmless in the first phase. When the boss changes, so does the floor:
-- they light up, and now and then the ones nearest you go off, marked first (server/HunterLive/Dungeon,
-- D.arenaTurn and D.arenaStep). returns the marks.
-- WHAT THEY ARE, asleep: a real thing in the floor that tells what will come out of it. By the hazard's id:
local MARK = {
	lava = "crack", brimstone = "crack", steam = "vent", gusts = "vent", rail = "rail", marbles = "rail", blades = "slit", prism = "slit", beams = "slit",
	slick = "ice", glyphs = "rune", void = "rune", soulfire = "rune", pages = "rune", sunlance = "rune", cold = "grave", mist = "grave",
	poison = "pool", acid = "pool", sap = "pool", mud = "pool", brine = "pool", sinking = "pool", sand = "pool", undertow = "pool", whirl = "pool", moonwell = "pool",
	thorns = "briar", briar = "briar", vines = "briar", snares = "briar", spikes = "grate", coral = "growth", spores = "growth", geysers = "mound", firepots = "mound",
	tears = "star", rocks = "star", dive = "star", stars = "star", lightning = "star",
}
Landmarks.MARK = MARK
-- draws one: `size` its radius (or half its length, along local X). returns its parts and the ones that light up
local function drawMark(b: any, kind: string, cf: CFrame, size: number, wide: number, hue: Color3, floor: Color3, stone: Color3, mat: Enum.Material, rand: any): ({ any }, { any })
	local parts, core = {}, {}
	local rim, deep = pale(stone, 0.06), dark(floor, 0.72)
	local ember = hue:Lerp(BLACK, 0.62)
	local function put(sz: Vector3, at: CFrame, c: Color3, m: Enum.Material, o: any?, lit: boolean?)
		local opt = o or {}
		opt.name, opt.role = "Sleeping", false
		local p = b:deco(sz, cf * at, c, m, opt)
		table.insert(parts, p)
		if lit then
			table.insert(core, p)
		end
	end
	local function round(d: number, y: number, x: number, z: number, c: Color3, m: Enum.Material, lit: boolean?, clear: number?)
		put(V3(0.14, d, d), CFrame.new(x, y, z) * A(0, 0, math.pi / 2), c, m, { shape = CYL, transparency = clear }, lit)
	end
	if kind == "crack" then
		-- a split in the rock: jagged, wide in the middle, the glow of what is under it far down
		local n, z = 5, 0
		local step = size * 2 / n
		for k = 1, n do
			local z2 = rand(-2.6, 2.6)
			local x = -size + (k - 0.5) * step
			local w = wide * (0.62 - math.abs(k - 3) * 0.13)
			local turn = A(0, -math.atan2(z2 - z, step), 0)
			local len = math.sqrt(step * step + (z2 - z) ^ 2) + 1
			put(V3(len + 0.8, 0.3, w), CFrame.new(x, 0, (z + z2) / 2) * turn, dark(stone, 0.45), mat)
			put(V3(len, 0.34, w * 0.42), CFrame.new(x, 0.02, (z + z2) / 2) * turn, ember, M.Neon, nil, true)
			z = z2
		end
		for s = -1, 1, 2 do -- (slabs lifted at its lips)
			put(V3(5, 0.9, 2.6), CFrame.new(s * size * 0.35, 0.3, s * wide * 0.36) * A(s * 0.16, 0.3, 0.05), rim, mat)
		end
	elseif kind == "vent" or kind == "slit" then
		-- a long frame let into the floor, a slot in it: bars over a vent, teeth in a blade's slot
		local metal = rgb(74, 76, 84)
		put(V3(size * 2, 0.34, 3.4), CFrame.new(), metal, M.Metal)
		put(V3(size * 2 - 2, 0.4, 1.7), CFrame.new(0, 0.01, 0), deep:Lerp(ember, 0.5), M.Neon, nil, true)
		for k = 1, 5 do
			local x = (k - 3) * size * 0.36
			if kind == "vent" then
				put(V3(0.9, 0.6, 3), CFrame.new(x, 0.03, 0), pale(metal, 0.15), M.Metal)
			else
				put(V3(2.2, 1.1, 0.25), CFrame.new(x, 0.3, 0) * A(0, 0, math.pi / 4), rgb(196, 200, 210), M.Metal)
			end
		end
	elseif kind == "rail" then
		for s = -1, 1, 2 do
			put(V3(size * 2, 0.6, 0.6), CFrame.new(0, 0.2, s * 2), rgb(150, 154, 164), M.Metal, nil, true)
		end
		for k = 1, 6 do
			put(V3(1.4, 0.3, 6), CFrame.new((k - 3.5) * size * 0.32, 0, 0), rgb(84, 62, 44), M.WoodPlanks)
		end
	elseif kind == "ice" then
		-- a sheet of black ice: broken edges, white cracks through it
		for k = 1, 3 do
			put(V3(size * rand(1.2, 1.6), 0.2, size * rand(1, 1.4)), CFrame.new(rand(-1.5, 1.5), k * 0.015, rand(-1.5, 1.5)) * A(0, k * 1.05, 0), rgb(150, 200, 232):Lerp(WHITE, (k - 1) * 0.18), M.Ice, { transparency = 0.25 }, k == 1)
		end
		for k = 1, 3 do
			put(V3(size * rand(1, 1.5), 0.26, 0.28), CFrame.new(0, 0.05, 0) * A(0, k * 1.1 + rand(-0.2, 0.2), 0), WHITE, M.Ice)
		end
	elseif kind == "rune" then
		-- a seal cut in stone: a ring of eight blocks round a star of three strokes
		round(size * 1.86, 0, 0, 0, dark(floor, 0.4), mat)
		for k = 1, 8 do
			local a = k * math.pi / 4
			put(V3(size * 0.7, 0.5, 1.5), CFrame.new(math.cos(a) * size * 0.9, 0.12, math.sin(a) * size * 0.9) * A(0, math.pi / 2 - a, 0), rim, mat)
		end
		for k = 1, 3 do
			put(V3(size * 1.5, 0.24, 0.8), CFrame.new(0, 0.02 + k * 0.01, 0) * A(0, k * math.pi / 3, 0), ember, M.Neon, nil, true)
		end
	elseif kind == "grave" then
		-- an open grave: a deep kerb, banks of earth falling in to a coffin with its lid off and somebody
		-- in it, the dug earth heaped on one side; what glows is only the gap round the coffin
		local earth, wood, bone = rgb(74, 54, 40), rgb(92, 62, 40), rgb(206, 198, 176)
		put(V3(size * 1.7, 0.2, size * 0.9), CFrame.new(), dark(earth, 0.6), M.Ground)
		put(V3(size * 1.22, 0.3, size * 0.52), CFrame.new(0, 0.02, 0), ember, M.Neon, nil, true)
		put(V3(size * 1.12, 0.36, size * 0.42), CFrame.new(0, 0.05, 0), dark(wood, 0.62), M.WoodPlanks)
		for s = -1, 1, 2 do
			put(V3(size * 1.7, 1.5, 1.6), CFrame.new(0, 0.1, s * size * 0.4) * A(s * 0.7, 0, 0), dark(earth, 0.15 + 0.15 * s), M.Ground)
			put(V3(1.6, 1.5, size * 0.8), CFrame.new(s * size * 0.78, 0.1, 0) * A(0, 0, -s * 0.7), earth, M.Ground)
			put(V3(size * 1.95, 1.5, 1.2), CFrame.new(0, 0.6, s * size * 0.52), rim, mat)
			put(V3(1.2, 1.5, size * 1.04), CFrame.new(s * size * 0.94, 0.6, 0), rim, mat)
			put(V3(size * 1.12, 0.8, 0.35), CFrame.new(0, 0.3, s * size * 0.22), wood, M.WoodPlanks)
			-- (its arms crossed on it)
			put(V3(size * 0.34, 0.3, 0.3), CFrame.new(size * 0.12, 0.62, 0) * A(0, s * 0.6, 0), bone, M.SmoothPlastic)
		end
		put(V3(1.4, 1.3, 1.3), CFrame.new(size * 0.4, 0.8, 0), bone, M.SmoothPlastic, { shape = BALL })
		put(V3(size * 0.5, 0.5, size * 0.16), CFrame.new(-size * 0.12, 0.45, 0), dark(bone, 0.15), M.SmoothPlastic)
		put(V3(size * 1.05, 0.5, size * 0.44), CFrame.new(-size * 0.1, 1.3, size * 0.72) * A(0.55, 0.12, 0), dark(wood, 0.1), M.WoodPlanks)
		for k = 0, 2 do
			put(V3(size * (0.7 - k * 0.14), 1.6, size * 0.4), CFrame.new((k - 1) * size * 0.55, 0.4, -size * 0.82) * A(0.3, k * 0.5, 0.1), dark(earth, k * 0.12), M.Ground)
		end
	elseif kind == "pool" then
		-- a pool: three rounds of it run together, stones round its edge
		local wet = ember:Lerp(floor, 0.25)
		round(size * 1.5, 0.02, 0, 0, wet, M.Glass, true)
		round(size * 1.05, 0.05, size * 0.42, size * 0.3, wet, M.Glass, true)
		round(size * 0.95, 0.04, -size * 0.46, -size * 0.24, wet, M.Glass, true)
		for k = 1, 6 do
			local a = k * math.pi / 3 + rand(-0.2, 0.2)
			local w = rand(1.8, 3.4)
			put(V3(w, rand(0.7, 1.5), w * 0.8), CFrame.new(math.cos(a) * size * 0.95, 0.25, math.sin(a) * size * 0.86) * A(rand(-0.2, 0.2), a, 0.1), dark(stone, rand(0, 0.2)), mat)
		end
	elseif kind == "briar" then
		-- roots pushed up through the ground, thorns on them
		round(size * 1.6, 0, 0, 0, dark(floor, 0.5), M.Ground)
		for k = 1, 6 do
			local a = k * 1.05 + rand(-0.2, 0.2)
			put(V3(size * rand(0.8, 1.15), 1, 1), CFrame.new(math.cos(a) * size * 0.42, 0.5, math.sin(a) * size * 0.42) * A(0, -a, rand(0.12, 0.34)), rgb(84, 62, 42), M.Wood)
			put(V3(0.5, rand(1.8, 3), 0.5), CFrame.new(math.cos(a + 0.4) * size * 0.6, 1, math.sin(a + 0.4) * size * 0.6) * A(rand(-0.4, 0.4), 0, rand(-0.4, 0.4)), hue:Lerp(rgb(70, 60, 40), 0.45), M.Wood, nil, k <= 4)
		end
	elseif kind == "grate" then
		-- an iron grate over a pit, the points under it just showing
		put(V3(size * 1.7, 0.24, size * 1.7), CFrame.new(), deep, M.Slate, nil, true)
		for s = -1, 1, 2 do
			put(V3(size * 1.9, 0.7, 1.2), CFrame.new(0, 0.2, s * size * 0.88), rim, mat)
			put(V3(1.2, 0.7, size * 1.9), CFrame.new(s * size * 0.88, 0.2, 0), rim, mat)
		end
		for k = -1, 1 do
			put(V3(size * 1.7, 0.4, 0.5), CFrame.new(0, 0.2, k * size * 0.42), rgb(70, 70, 78), M.Metal)
			put(V3(0.7, 1.7, 0.7), CFrame.new(k * size * 0.42, 0.6, k * size * 0.2) * A(0, math.pi / 4, 0), rgb(176, 180, 190), M.Metal)
		end
	elseif kind == "growth" then
		round(size * 1.5, 0, 0, 0, dark(floor, 0.4):Lerp(hue, 0.15), M.Ground)
		for k = 1, 5 do
			local a, h = k * 1.26, rand(1.2, 2.6)
			local x, z = math.cos(a) * size * 0.5, math.sin(a) * size * 0.5
			put(V3(0.8, h, 0.8), CFrame.new(x, h / 2, z), pale(stone, 0.3), M.SmoothPlastic)
			put(V3(rand(2.4, 3.6), 1.1, rand(2.4, 3.6)), CFrame.new(x, h, z) * A(0, a, 0.1), hue:Lerp(BLACK, 0.4), M.SmoothPlastic, nil, true)
		end
	elseif kind == "mound" then
		-- a low cone of burnt rock round a hole
		round(size * 0.9, 0.3, 0, 0, ember, M.Neon, true)
		for k = 1, 8 do
			local a = k * math.pi / 4
			put(V3(size * 0.5, rand(1.2, 2.4), size * 0.46), CFrame.new(math.cos(a) * size * 0.66, 0.4, math.sin(a) * size * 0.66) * A(0, -a, 0.4), dark(stone, rand(0.2, 0.4)), mat)
		end
	else
		-- a blow's star: the floor broken by what fell here before, and will again
		for k = 1, 6 do
			local a = k * 1.05 + rand(-0.25, 0.25)
			local len = size * rand(0.7, 1.05)
			put(V3(len, 0.24, 1.3 - (k % 2) * 0.5), CFrame.new(math.cos(a) * len / 2, k * 0.01, math.sin(a) * len / 2) * A(0, -a, 0), deep, M.Slate, nil, true)
		end
		for k = 1, 5 do
			local a, w = k * 1.26 + 0.5, rand(1.5, 3.4)
			put(V3(w, w * 0.7, w * 0.9), CFrame.new(math.cos(a) * size * rand(0.25, 0.8), w * 0.25, math.sin(a) * size * rand(0.25, 0.8)) * A(rand(-0.5, 0.5), a, rand(-0.4, 0.4)), pale(stone, rand(0, 0.15)), mat)
		end
	end
	return parts, core
end

function Landmarks.sleeping(b: any, room: any, S: any, hz: any): { any }
	local out = {}
	if not room.bossSpot or room.islands or room.W < 70 then
		return out
	end
	local rand = rolls(room)
	local floor = b.floorTone or S.floor[1]
	local stone, mat = trim(S)
	local line = hz.shape == "line"
	local kind = MARK[hz.id] or (if line then "crack" else "star")
	if kind == "grate" and line then
		kind = "slit"
	end
	local want = if line then 5 elseif kind == "grave" then 4 else 6
	for _ = 1, 160 do
		if #out >= want then
			break
		end
		local x, z = rand(-room.W / 2 + 24, room.W / 2 - 24), rand(30, room.D - 24)
		local p = room:at(x, 0, z)
		local ok = (p - room.bossSpot).Magnitude > 18
		for _, m in out do
			ok = ok and (m.at - p).Magnitude > 28 and (m.near - p).Magnitude > 28
		end
		for _, box in room.blocks do
			ok = ok and not over(box, p, 11)
		end
		if ok then
			local y = 0.12 + #out * 0.008
			if line then
				local a = rand(0, math.pi)
				local len = math.min(40, room.W * 0.24)
				local dir = V3(math.cos(a), 0, math.sin(a))
				local parts, core = drawMark(b, kind, CFrame.new(p + V3(0, y, 0)) * A(0, -a, 0), len / 2, 8, hz.color, floor, stone, mat, rand)
				table.insert(out, { shape = "line", at = p - dir * len / 2, dir = dir, length = len, width = 8, parts = parts, core = core, near = p })
			else
				local r = rand(8, 10)
				local parts, core = drawMark(b, kind, CFrame.new(p + V3(0, y, 0)) * A(0, rand(0, 6.2), 0), r, 8, hz.color, floor, stone, mat, rand)
				table.insert(out, { shape = "circle", at = p, radius = r, parts = parts, core = core, near = p })
			end
		end
	end
	return out
end

-- THE GROUND of a boss's room, from the door to the far wall: laid stone with gaps, ledges of rock that ring
-- the place where the boss stands, a trodden path, split ice, ripples; and what lies about on it. All of it is
-- under a stud or so high and nobody can touch it. `kind`: the place's own floor (DungeonBuilder's DETAIL).
local LAY = {
	flags = "paving", grates = "paving", cells = "paving", stars = "paving", tiles = "loose", checker = "loose", planks = "loose", rugs = "loose",
	cracks = "rock", veins = "rock", strands = "rock", puddles = "rock", straw = "rock", moss = "path", leaves = "path", roots = "path",
	frost = "ice", ripples = "ripples", salt = "ripples", drifts = "ripples",
}
function Landmarks.ground(b: any, room: any, S: any, floorKind: string?, scatter: { string }?, scatterColors: any)
	if not room.bossSpot or room.islands or room.W < 96 then
		return
	end
	local rand = rolls(room)
	local W, D = room.W, room.D
	local floor = b.floorTone or S.floor[1]
	local mat = S.floor[2]
	local key = keyOf(b, S)
	local lay = LAY[floorKind or ""] or "paving"
	local at = room.bossSpot
	local bz = room.zNear - at.Z
	local ringR = math.min(W * 0.42, D * 0.34, 78) -- (the seal round the boss: Landmarks.arena)
	local function low(size: Vector3, x: number, y: number, z: number, yaw: number, c: Color3, m: Enum.Material, clear: number?, shape: any?)
		local cf = room:cf(x, y, z) * A(0, yaw, 0)
		b:deco(size, if shape == CYL then cf * A(0, 0, math.pi / 2) else cf, c, m, { name = "Ground", role = false, transparency = clear, shape = shape })
	end
	-- is a place on the floor clear of what stands and sleeps there?
	local function open(x: number, z: number, gap: number): boolean
		if math.abs(x) > W / 2 - 6 or z < 5 or z > D - 8 then
			return false
		end
		local p = room:at(x, 0, z)
		for _, box in room.blocks do
			if over(box, p, gap) then
				return false
			end
		end
		for _, m in room.sleeping or {} do
			if (m.near - p).Magnitude < (m.radius or 14) + gap then
				return false
			end
		end
		return true
	end
	local function shade(k: number): Color3
		return if k >= 0 then pale(floor, k) else dark(floor, -k)
	end
	if lay == "paving" then
		-- courses of big slabs, every other course set half a slab over: gaps between them, some slabs worn
		-- pale or stained dark, a few sunk at one corner
		local step = math.clamp(D / 12, 13, 17)
		local rows = math.floor((D - 14) / step)
		for k = 0, rows do
			low(V3(W - 14, 0.12, 0.7), 0, 0.02, 7 + k * step, 0, dark(floor, 0.52), mat)
		end
		for k = 0, rows - 1 do
			local n = math.floor((W - 20) / (step * 1.5))
			local z = 7 + (k + 0.5) * step
			for i = 0, n do
				local x = -W / 2 + 10 + (i + (if k % 2 == 0 then 0.5 else 0)) * step * 1.5
				if z < bz - ringR + 4 or math.abs(x) > ringR then
					if (k + i) % 2 == 0 and z < D * 0.62 then
						low(V3(0.7, 0.12, step), x, 0.02, z, 0, dark(floor, 0.52), mat)
					end
					if rand(0, 1) < 0.34 and open(x + step * 0.75, z, 2) then
						low(V3(step * 1.5 - 1, 0.2, step - 1), x + step * 0.75, 0.05, z, rand(-0.02, 0.02), shade(rand(-0.22, 0.12)), mat)
					end
				end
			end
		end
	elseif lay == "rock" then
		-- worn ledges in rings round the boss's end, each a step lighter towards it: the floor itself points at it
		for k = 1, 5 do
			local r = ringR + 8 + (k - 1) * 17
			local n = math.floor(r / 9)
			for i = 0, n do
				local a = (i / n - 0.5) * math.pi * 1.25
				local x, z = math.sin(a) * r + rand(-2, 2), bz - math.cos(a) * r + rand(-2, 2)
				if open(x, z, 1) and rand(0, 1) < 0.86 then
					low(V3(math.pi * 1.25 * r / n * rand(0.8, 1.02), rand(0.2, 0.36), rand(3, 7)), x, 0.02, z, a + rand(-0.1, 0.1), shade(rand(-0.3, -0.12) + (5 - k) * 0.05), mat)
				end
			end
		end
	elseif lay == "path" then
		-- stepping stones from the door to the boss, trodden earth between, roots across it
		local n = math.floor((bz - ringR) / 9)
		for k = 0, math.max(4, n) do
			local x, z = math.sin(k * 1.1) * 4, 9 + k * 9
			low(V3(rand(15, 19), 0.1, 11), x, 0.03, z, rand(-0.2, 0.2), rgb(104, 82, 58):Lerp(floor, 0.35), M.Ground)
			low(V3(rand(5, 8), 0.36, rand(4, 6)), x + rand(-2, 2), 0.06, z, rand(-0.5, 0.5), rgb(140, 142, 134), M.Slate)
		end
		for _ = 1, 10 do
			local x, z, yaw = rand(-W / 2 + 14, W / 2 - 14), rand(8, D * 0.66), rand(0, 6.2)
			if open(x, z, 3) then
				low(V3(rand(10, 20), 0.8, rand(1, 1.8)), x, 0.05, z, yaw, rgb(86, 64, 44), M.Wood)
				low(V3(rand(7, 13), 0.2, rand(7, 11)), x + 6, 0.02, z + 4, yaw, shade(rand(-0.25, 0.12)), mat)
			end
		end
	elseif lay == "ice" then
		-- plates of ice, a crack between each and the next
		for _ = 1, 26 do
			local x, z = rand(-W / 2 + 14, W / 2 - 14), rand(8, D * 0.7)
			if open(x, z, 3) then
				local w, yaw = rand(12, 20), rand(0, 3)
				low(V3(w + 1.6, 0.16, w * 0.7 + 1.6), x, 0.02, z, yaw, dark(floor, 0.5), mat)
				low(V3(w, 0.3, w * 0.7), x, 0.04, z, yaw, shade(rand(-0.12, 0.24)), mat)
			end
		end
	elseif lay == "ripples" then
		for k = 0, math.floor((D * 0.7) / 9) do
			local z = 8 + k * 9
			for s = -1, 1, 2 do
				local x = s * W * rand(0.1, 0.3)
				if open(x, z, 2) then
					low(V3(W * rand(0.28, 0.42), 0.34, rand(1.4, 2.6)), x, 0.02, z + rand(-2, 2), s * rand(0.02, 0.12), shade(if k % 2 == 0 then -0.18 else 0.1), mat)
				end
			end
		end
	end
	-- what lies about, thickest by the door: the place's own (bones, coins, puddles, scrap)
	local kinds = scatter or { "rubble" }
	local wet = lay == "rock" or lay == "loose"
	local done = 0
	for k = 1, 60 do
		if done >= 24 then
			break
		end
		local x, z = rand(-W / 2 + 12, W / 2 - 12), 7 + (rand(0, 1) ^ 1.5) * D * 0.62
		local what = if wet and done % 6 == 5 then "puddle" else kinds[done % #kinds + 1]
		if math.abs(x) < 7 or not open(x, z, 4) then
			continue
		end
		done += 1
		local yaw = rand(0, 6.2)
		if what == "bones" or what == "books" or what == "crates" or what == "pots" or what == "toys" then
			local colors = if what == "bones" then { rgb(210, 202, 180) } else scatterColors[what] or { rgb(116, 82, 52), rgb(92, 64, 40) }
			for i = 1, 3 do
				low(if what == "bones" then V3(rand(2.4, 4), 0.42, 0.45) else V3(rand(1.6, 3.4), 0.4, rand(1, 2)), x + rand(-1.6, 1.6), 0.16, z + rand(-1.6, 1.6), yaw + i * 1.1, colors[i % #colors + 1], if what == "bones" then M.SmoothPlastic else M.WoodPlanks)
			end
			if what == "bones" then
				low(V3(1.2, 1.2, 1.2), x + 1.8, 0.5, z, yaw, rgb(222, 214, 192), M.SmoothPlastic, nil, BALL)
			end
		elseif what == "puddle" or what == "kelp" then
			for i = 0, 1 do
				local w = rand(5, 9) * (1 - i * 0.3)
				low(V3(0.12, w, w), x + i * w * 0.5, 0.06 + i * 0.01, z + i * 1.5, 0, dark(floor, 0.55):Lerp(key, 0.12), M.Glass, 0.15, CYL)
			end
		elseif what == "coins" or what == "leaves" or what == "petals" or what == "feathers" or what == "embers" then
			local colors = if what == "coins" then { rgb(236, 190, 70) } elseif what == "embers" then { rgb(210, 84, 30) } else scatterColors[what] or { rgb(160, 110, 50) }
			for i = 1, 4 do
				low(V3(rand(0.9, 2), 0.16, rand(0.7, 1.4)), x + rand(-3, 3), 0.1, z + rand(-3, 3), yaw + i, colors[i % #colors + 1], if what == "coins" then M.Foil else M.Fabric)
			end
		elseif what == "scrap" or what == "gears" then
			low(V3(0.3, 3.4, 3.4), x, 0.18, z, 0, rgb(140, 116, 76), M.Metal, nil, CYL)
			low(V3(3.6, 0.3, 1), x + 2.4, 0.16, z + 1.4, yaw, rgb(96, 98, 106), M.DiamondPlate)
		else
			-- (stones, shards: three low ones together)
			local shine = what == "shards" or what == "glass"
			for i = 1, 3 do
				local w = rand(1, 2.8)
				low(V3(w, math.min(1.1, w * 0.5), w * 0.8), x + rand(-2, 2), 0.16, z + rand(-2, 2), yaw + i, if shine then S.light:Lerp(floor, 0.35) else shade(rand(-0.35, 0.05)), if shine then M.Ice else mat)
			end
		end
	end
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
		give()
		for _, o in solid do
			local l = o.cf:PointToObjectSpace(at)
			if math.abs(l.X) < o.half.X + gap and math.abs(l.Y) < o.half.Y + gap and math.abs(l.Z) < o.half.Z + gap then
				return false
			end
		end
		return true
	end
	local function open(from: Vector3, to: Vector3, gap: number): boolean
		give()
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
			if flatTop and p.CanCollide and math.abs(l.X) < 4 and l.Z > bz + 8 and l.Z < room.D + 6 and p.Size.X >= 6 and p.Size.Z >= 4 and top > fy + 1.5 and top < fy + 32 and (y == nil or top > y) then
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
