--[[
	HOW A HALL LOOKS (BitLeveling, server; DungeonBuilder calls it before DungeonLandmarks). A hall was a
	box: one tone from floor to roof, flat walls, and one great thing overhead that many places shared.
	The places met most at E to B rank each have a scene of their own here, made the same way:

	  the shape      the corners under a roof are cut off by slanting rock (or iron ribs, or a canopy);
	                 under a sky, crowns stand on the walls and hills behind them
	  the ground     a track from the way in to the way on, in another stone, and banks along the walls
	  the thing      one great thing in the middle distance that only this place has
	  the way on     dressed and lit, so the eye goes there first: warm where the hall is cold

	The floor stays clear: what is solid isn't here, what hangs is out of reach (DungeonLandmarks.held
	sees to it), what stands is within the walls' band. Each piece says what it costs in parts and is
	left out when the hall has no room for it, the smallest things first.

		Scenes.hall(b, room, S, spare) -> parts used, or nil if this place has no scene
		Scenes.skyline(b, mid, size, floorY, o)   hills, a moon and clouds for a place under a sky
		Scenes.KIND[theme]                        the scene, by place
]]

local Scenes = {}

local V3, rgb, M, A = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local pi = math.pi

local function dark(c: Color3, k: number): Color3
	return c:Lerp(BLACK, k)
end
local function pale(c: Color3, k: number): Color3
	return c:Lerp(WHITE, k)
end

-- ── what a scene draws with ─────────────────────────────────────────────────
-- c = { W, D, H, r, part, flat, wall, free, lamp, room, b, S }
Scenes.FINE = { ElderSpot = true, Tooth = true, Socket = true, Cheek = true, Rope = true, WheelHub = true, Thorn = true, Rose = true, Mullion = true, ClockRod = true,
	CanopyRope = true, ShackProp = true, Spray = true, RoseLeaf = true, Bank = true, WillowFall = true, FarStalk = true, Shelf = true, CraneHead = true }
local DW, DH = 20, 17 -- (a way through: how wide, how high)
local TURN = { left = pi / 2, right = -pi / 2, far = 0, near = pi }

local function tools(b: any, room: any, S: any): any
	local c: any = { b = b, room = room, S = S, W = room.W, D = room.D, H = room.H, r = b.rand }
	-- a thing in the hall: x across, y up, z in from the way in
	function c.part(name: string, size: Vector3, x: number, y: number, z: number, rot: CFrame?, color: Color3, mat: Enum.Material?, o: any?): any
		c.gone = false
		return c.put(name, size, room:cf(x, y, z) * (rot or CFrame.identity), color, mat, o)
	end
	function c.put(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, o: any?): any
		if c.gone then
			return nil
		end
		local opt = o and table.clone(o) or {}
		opt.name = name
		-- (a small thing a weak device goes without: client/ChamberArt)
		local fine = Scenes.FINE[name]
		if opt.role == nil then
			opt.role = false
		end
		local p = b:deco(size, cf, color, mat or M.SmoothPlastic, opt)
		if fine then
			p:SetAttribute("Fine", true)
		end
		return p
	end
	-- flat on the floor: its colour is kept light enough for a warning mark to read on it
	function c.flat(x: number, z: number, sx: number, sz: number, yaw: number?, color: Color3, mat: Enum.Material?, o: any?): any
		if c.bare or room.islands and not room:onIsland(x, z, math.max(sx, sz) / 2) then
			return nil
		end
		b.flats = (b.flats or 0) + 1
		local opt = o and table.clone(o) or {}
		opt.name, opt.role = "FloorMark", false
		local cf = room:cf(x, 0.06 + (b.flats % 7) * 0.012, z) * A(0, yaw or 0, 0)
		if opt.shape == CYL then
			return b:deco(V3(0.1, sx, sz), cf * A(0, 0, pi / 2), color, mat or M.Slate, opt)
		end
		return b:deco(V3(sx, 0.1, sz), cf, color, mat or M.Slate, opt)
	end
	-- a place on a wall: s along it (left and right: in from the way in; near and far: from the left
	-- corner), its X along the wall and its Z out into the hall
	function c.wall(side: string, s: number, y: number, out: number?): CFrame
		-- (a side that is open to the next ground has no wall: what hung on it isn't drawn)
		c.gone = room.open ~= nil and room.open[side] == true
		local base
		if side == "left" or side == "right" then
			base = room:cf((if side == "left" then -1 else 1) * c.W / 2, y, s)
		else
			base = room:cf(s - c.W / 2, y, if side == "near" then 0 else c.D)
		end
		return base * A(0, TURN[side], 0) * CFrame.new(0, 0, out or 0)
	end
	function c.free(side: string, s: number, reach: number): boolean
		return b:freeWall(room, side, s, reach) and not (c.busy and c.busy(room, side, s))
	end
	-- the side wall with most room at s, or nil
	function c.side(s: number, reach: number, first: string?): string?
		local a = first or "left"
		local o = if a == "left" then "right" else "left"
		return if c.free(a, s, reach) then a elseif c.free(o, s, reach) then o else nil
	end
	function c.lamp(at: Vector3, color: Color3, range: number, bright: number): any
		local h = b:deco(V3(1, 1, 1), CFrame.new(at), WHITE, M.SmoothPlastic, { transparency = 1, name = "SceneLight", role = false })
		b:light(h, color, range, bright)
		return h
	end
	-- where you come in and where you go on
	local function mouth(way: any, side: string): (string, number)
		if type(way) == "table" and way.side then
			local across = way.side == "near" or way.side == "far"
			return way.side, (way.off or 0) + (if across then c.W / 2 else 0)
		end
		return side, c.W / 2
	end
	c.inSide, c.inAt = mouth(room.enterFrom, "near")
	c.outSide, c.outAt = mouth(room.exitTo, "far")
	return c
end

-- the corners between the walls and the roof, cut off by slabs of the place's own rock: each side in
-- runs that don't line up, so the hall reads as a vault. 2 * n parts
local function haunch(c: any, color: Color3, mat: Enum.Material, reach: number, drop: number, n: number)
	local most = c.H - DH - 7
	drop = math.min(drop, most)
	for s = -1, 1, 2 do
		for k = 1, n do
			local re, dr = reach * c.r(0.8, 1.12), drop * c.r(0.82, 1.04)
			local len = math.sqrt(re * re + dr * dr) + 5
			c.part("Haunch", V3(len, 4, c.D / n + 5), s * (c.W / 2 - re / 2 + 0.4), c.H - dr / 2 + 1, (k - 0.5) / n * c.D, A(0, c.r(-0.05, 0.05), -s * math.atan(dr / re)), dark(color, c.r(0, 0.2)), mat, { shadow = true })
		end
	end
end

-- a worn track from the way in to the way on, bending through the hall. n parts
local function track(c: any, color: Color3, mat: Enum.Material, wide: number, n: number, o: any?): { { x: number, z: number, yaw: number } }
	local function at(side: string, s: number): (number, number)
		if side == "left" or side == "right" then
			return (if side == "left" then -1 else 1) * c.W / 2, s
		end
		return s - c.W / 2, if side == "near" then 0 else c.D
	end
	local x0, z0 = at(c.inSide, c.inAt)
	local x2, z2 = at(c.outSide, c.outAt)
	local bend = (if c.room.index % 2 == 0 then 1 else -1) * c.W * 0.16
	local x1, z1 = (x0 + x2) / 2 + bend, (z0 + z2) / 2
	if c.inSide == c.outSide then
		z1 = c.D * 0.6
	end
	local out = {}
	local px, pz
	for k = 0, n do
		local t = k / n
		local x = (1 - t) ^ 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2
		local z = (1 - t) ^ 2 * z0 + 2 * t * (1 - t) * z1 + t * t * z2
		if px then
			local dx, dz = x - px, z - pz
			local yaw = math.atan2(-dx, dz)
			local len = math.sqrt(dx * dx + dz * dz)
			table.insert(out, { x = (x + px) / 2, z = (z + pz) / 2, yaw = yaw, len = len })
			if not (o and o.bare) then
				c.flat((x + px) / 2 + c.r(-1.5, 1.5), (z + pz) / 2, wide * c.r(0.9, 1.08), len + wide * 0.22, yaw + c.r(-0.05, 0.05), color:Lerp(c.S.floor[1], c.r(0.45, 0.6)), mat) -- (a trodden way, not pale slabs laid across each other)
			end
		end
		px, pz = x, z
	end
	return out
end

-- low banks of earth (rubble, moss, sand) against the walls: the floor doesn't meet them in one line.
-- up to n parts
local function banks(c: any, color: Color3, mat: Enum.Material, n: number)
	if c.room.islands then
		return
	end
	local per = math.max(1, math.floor(n / 2))
	for _, side in { "left", "right" } do
		for k = 1, per do
			local s = (k - 0.5) / per * c.D + c.r(-5, 5)
			-- (nor in the corner of an open side)
			if c.free(side, s, 16) and not (c.room.open and (s < 24 or s > c.D - 24)) then
				c.put("Bank", V3(c.r(20, 29), 3, 11), c.wall(side, s, 0.1, 4.2) * A(0.34 + c.r(-0.05, 0.05), c.r(-0.12, 0.12), c.r(-0.03, 0.03)), dark(color, c.r(0, 0.18)), mat)
			end
		end
	end
end

-- light on the way on: a pool of it on the floor and a lamp over it. 2 parts
local function beckon(c: any, color: Color3, bright: number?)
	local cf = c.wall(c.outSide, c.outAt, 0, 13)
	local p = c.room:cf(0, 0, 0):PointToObjectSpace(cf.Position)
	c.flat(p.X, -p.Z, 24, 24, 0, color, M.SmoothPlastic, { shape = CYL, transparency = 0.72 })
	c.lamp((cf * CFrame.new(0, 13, -4)).Position, color, 46, bright or 2)
end

-- a hole in the roof with the day (or the moon) coming down through it. 7 parts
local function skyhole(c: any, x: number, z: number, d: number, light: Color3, rock: Color3, mat: Enum.Material)
	local y = c.H - 0.3
	c.part("SkySlit", V3(0.6, d, d), x, y, z, A(0, 0, pi / 2), light, M.Neon, { shape = CYL })
	for k = 1, 4 do
		local a = k / 4 * pi * 2 + 0.5
		c.part("HoleRim", V3(d * 0.8, 7, 6), x + math.cos(a) * d * 0.52, c.H - 1.6, z + math.sin(a) * d * 0.52, A(c.r(-0.2, 0.2), pi / 2 - a, c.r(-0.12, 0.12)), dark(rock, c.r(0, 0.2)), mat, { shadow = true })
	end
	c.b:shaft(c.room:at(x, 0, z), c.H - 1, d * 0.62, light, 0.06)
	c.lamp(c.room:at(x, math.min(c.H - 8, 26), z), light, 60, 2.2)
end

-- an arch over the hall from wall to wall in n straight pieces
local function arch(c: any, name: string, z: number, foot: number, top: number, thick: number, deep: number, n: number, color: Color3, mat: Enum.Material, o: any?)
	local a0 = 0
	for k = 1, n do
		local t0, t1 = (k - 1) / n * pi, k / n * pi
		local xa, ya = -math.cos(t0) * c.W * 0.5, foot + math.sin(t0) * (top - foot)
		local xb, yb = -math.cos(t1) * c.W * 0.5, foot + math.sin(t1) * (top - foot)
		local len = math.sqrt((xb - xa) ^ 2 + (yb - ya) ^ 2)
		a0 = math.atan2(yb - ya, xb - xa)
		c.part(name, V3(len + thick * 0.6, thick, deep), (xa + xb) / 2, (ya + yb) / 2, z, A(0, 0, a0), color, mat, o)
	end
end

-- crowns of leaves standing on the walls, so their tops aren't one line. up to n parts
local function crowns(c: any, n: number, color: Color3, tall: number, wide: number)
	local per = math.max(1, math.floor(n / 3))
	for _, side in { "left", "right", "far" } do
		local long = if side == "far" then c.W else c.D
		for k = 1, per do
			local h = tall * c.r(0.7, 1.3)
			c.put("Crown", V3(wide * c.r(0.8, 1.25), h, wide * 0.8), c.wall(side, (k - 0.5) / per * long + c.r(-6, 6), c.H + h * 0.18, c.r(-1, 2.5)) * A(0, c.r(-0.3, 0.3), 0), color:Lerp(dark(color, 0.35), c.r()), M.LeafyGrass, { shadow = true, role = "foliage_mass" })
		end
	end
end

-- ── under a sky ─────────────────────────────────────────────────────────────
-- hills in two rows behind the walls, a moon (or a low sun) and bars of cloud, inside the sky's box.
-- o = { near, far (the hills' colours), disc, discSize, cloud, tall }. About 25 parts for a whole Gate
function Scenes.skyline(b: any, mid: Vector3, size: Vector3, floorY: number, o: any)
	local tall = o.tall or 150
	-- (a Red Gate's sky is red to its hills)
	local function tone(c: Color3): Color3
		return if o.red then c:Lerp(rgb(120, 26, 34), 0.7) else c
	end
	local seed = 7
	local function r(a: number, z: number): number
		seed = (seed * 48271) % 2147483647
		return a + (z - a) * (seed / 2147483647)
	end
	for row = 0, 1 do
		local color = tone(if row == 0 then o.far else o.near)
		for _, e in { { "x", -1 }, { "x", 1 }, { "z", -1 }, { "z", 1 } } do
			local along = if e[1] == "x" then size.Z else size.X
			local n = math.clamp(math.floor(along / 150 + 0.5), 2, 4)
			for k = 1, n do
				local w = tall * (if row == 0 then r(1.1, 1.45) else r(0.72, 1))
				local s = ((k - 0.5) / n - 0.5) * along + r(-22, 22) + (if row == 0 then 0 else along / n * 0.4)
				local out = (if e[1] == "x" then size.X else size.Z) / 2 - 7 - row * 13
				local at = if e[1] == "x" then V3(mid.X + e[2] * out, floorY, mid.Z + s) else V3(mid.X + s, floorY, mid.Z + e[2] * out)
				-- (a square stood on its corner: the half of it above the ground is a peak)
				b:deco(V3(w, w, 3), CFrame.new(at) * A(0, if e[1] == "x" then pi / 2 else 0, 0) * A(0, 0, pi / 4 + r(-0.12, 0.12)), color, M.SmoothPlastic, { name = "FarHill", role = false })
			end
		end
	end
	-- (over the far end, where you are going)
	if o.disc then
		local d = o.discSize or 58
		local at = V3(mid.X + size.X * 0.12, math.min(mid.Y - d * 0.62, floorY + tall * 1.02), mid.Z - size.Z / 2 + 4)
		b:deco(V3(1, d * 1.5, d * 1.5), CFrame.new(at) * A(0, pi / 2, 0), tone(o.disc), M.Neon, { shape = CYL, transparency = 0.82, name = "Halo", role = false })
		b:deco(V3(2, d, d), CFrame.new(at) * A(0, pi / 2, 0), tone(o.disc), M.Neon, { shape = CYL, name = "Moon", role = false })
	end
	for k = 1, o.clouds or 5 do
		b:deco(V3(r(90, 170), r(5, 9), 2), CFrame.new(mid.X + r(-0.4, 0.4) * size.X, math.min(mid.Y - 6, floorY + tall * r(0.8, 1.25)), mid.Z - size.Z / 2 + 6 + k), tone(o.cloud or WHITE), M.Neon, { transparency = 0.55, name = "Cloud", role = false })
	end
end

-- ── the places ──────────────────────────────────────────────────────────────
-- each a list of pieces { cost, draw }, the most telling first
local KIND: { [string]: { { any } } } = {}
Scenes.KIND = KIND

-- a cave with a hole in its roof: moonlight on moss, a cluster of crystal as high as a house, a stream
KIND.cavern = {
	{ 9, function(c)
		local z = c.D * 0.6
		local side = c.side(z, 16, if c.room.index % 2 == 0 then "left" else "right")
		if not side then
			return
		end
		local base = c.wall(side, z, 0, 3)
		local h = math.min(c.H - 6, 34)
		c.put("CrystalBed", V3(26, 6, 12), base * CFrame.new(0, 1, 0) * A(0.1, 0.1, 0.05), rgb(112, 104, 104), M.Limestone, { role = "rock_mass", shadow = true })
		for k, q in { { 0, 1, 0.34, 0.02 }, { -7, 0.74, 0.5, 0.3 }, { 7, 0.66, 0.44, -0.34 }, { -11, 0.44, 0.2, 0.6 }, { 12, 0.38, 0.2, -0.62 } } do
			c.put("Crystal", V3(h * 0.17, h * q[2], h * 0.17), base * CFrame.new(q[1], 2, 0) * A(q[3], 0, q[4]) * CFrame.new(0, h * q[2] * 0.46, 0) * A(0, k, 0), c.S.light:Lerp(rgb(150, 200, 255), 0.1 * k), M.Neon, { transparency = 0.12, role = "crystal_shard" })
		end
		c.lamp((base * CFrame.new(0, 14, 12)).Position, c.S.light, 60, 2.6)
	end },
	{ 8, function(c)
		haunch(c, rgb(66, 58, 62), M.Slate, 27, 17, 4)
	end },
	{ 9, function(c)
		local x, z = (if c.room.index % 2 == 0 then 0.16 else -0.16) * c.W, c.D * 0.56
		skyhole(c, x, z, 24, rgb(214, 232, 255), rgb(70, 62, 66), M.Slate)
		c.flat(x, z, 34, 30, 0.4, rgb(88, 118, 78), M.Grass, { shape = CYL })
		c.flat(x + 9, z - 9, 18, 16, 0, rgb(104, 138, 84), M.Grass, { shape = CYL })
	end },
	{ 7, function(c)
		track(c, rgb(150, 138, 120), M.Limestone, 17, 7)
	end },
	{ 2, function(c)
		beckon(c, rgb(255, 190, 116))
	end },
	{ 8, function(c)
		-- flowstone, pale as candle wax, run down the walls to the floor
		for k = 1, 4 do
			for _, side in { "left", "right" } do
				local s = (k - 0.35) / 4 * c.D
				if c.free(side, s, 9) then
					c.put("Flowstone", V3(c.r(5, 9), c.H + 2, 6), c.wall(side, s, c.H / 2, 1.6) * A(0, c.r(-0.3, 0.3), c.r(-0.04, 0.04)), rgb(140, 126, 110), M.Limestone, { shadow = true })
				end
			end
		end
	end },
	{ 8, function(c)
		banks(c, rgb(96, 84, 78), M.Slate, 8)
	end },
}

-- a wood of mushrooms with one old giant leaning over the way
KIND.mushroom = {
	{ 13, function(c)
		for k, q in { { 0.62, 27, 56, rgb(226, 92, 84), "left" }, { 0.36, 20, 34, rgb(84, 178, 172), "right" } } do
			local side = c.side(c.D * q[1], 12, if c.room.index % 2 == 0 then q[5] else (if q[5] == "left" then "right" else "left"))
			if not side then
				continue
			end
			local h = math.min(q[2], c.H - 12)
			local d = q[3] * math.min(1, c.W / 130)
			local base = c.wall(side, c.D * q[1], 0, 5)
			c.put("ElderStem", V3(h, d * 0.16, d * 0.16), base * CFrame.new(0, h / 2, 1) * A(0.12, 0, 0) * A(0, 0, pi / 2), rgb(226, 214, 194), M.Sandstone, { shape = CYL, shadow = true })
			local top = base * CFrame.new(0, h, 4) * A(0.16, 0, 0)
			c.put("ElderGills", V3(1.4, d * 0.86, d * 0.86), top * A(0, 0, pi / 2), rgb(255, 206, 150), M.Neon, { shape = CYL, transparency = 0.35 })
			c.put("ElderCap", V3(d, d * 0.3, d), top * CFrame.new(0, d * 0.07, 0), q[4], M.SmoothPlastic, { shape = BALL, shadow = true })
			if k == 1 then
				for i = 1, 5 do
					local a = i * 1.25
					c.put("ElderSpot", V3(d * 0.15, d * 0.04, d * 0.15), top * CFrame.new(math.cos(a) * d * 0.3, d * 0.19, math.sin(a) * d * 0.3) * A(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), rgb(255, 240, 222), M.SmoothPlastic, { shape = BALL })
				end
			end
			c.lamp((top * CFrame.new(0, -6, 6)).Position, rgb(255, 206, 150), 52, 2.2)
		end
	end },
	{ 8, function(c)
		haunch(c, rgb(66, 52, 74), M.Ground, 25, 16, 4)
	end },
	{ 7, function(c)
		track(c, rgb(186, 168, 146), M.Sand, 15, 7)
	end },
	{ 4, function(c)
		-- two lit mushrooms by the way on
		beckon(c, rgb(255, 214, 150))
		for s = -1, 1, 2 do
			c.put("WayCap", V3(9, 5, 9), c.wall(c.outSide, c.outAt + s * (DW / 2 + 7), 13, 4), rgb(255, 200, 120), M.Neon, { shape = BALL, transparency = 0.1, role = "mushroom_cap" })
		end
	end },
	{ 10, function(c)
		-- shelves of fungus up the walls
		for k = 1, 5 do
			for _, side in { "left", "right" } do
				local s = (k - 0.5) / 5 * c.D + c.r(-6, 6)
				local d = c.r(12, 21)
				c.put("Shelf", V3(2.2, d, d), c.wall(side, s, c.r(DH + 4, math.max(DH + 5, c.H - 12)), 0) * A(-0.12, 0, c.r(-0.1, 0.1)) * A(0, 0, pi / 2), if k % 2 == 0 then rgb(236, 170, 96) else rgb(214, 196, 176), M.Sandstone, { shape = CYL, shadow = true })
			end
		end
	end },
	{ 8, function(c)
		banks(c, rgb(74, 122, 92), M.Grass, 8)
	end },
}

-- a beast's hall: you go on between the teeth of the thing it brought down
KIND.den = {
	{ 17, function(c)
		local bone = rgb(222, 210, 182)
		local f = c.wall(c.outSide, c.outAt, 0, 0)
		local y = DH + 5
		c.put("Skull", V3(34, 15, 13), f * CFrame.new(0, y + 8, 4), bone, M.Limestone, { shape = BALL, shadow = true })
		c.put("Snout", V3(22, 9, 12), f * CFrame.new(0, y + 1, 6) * A(0.16, 0, 0), dark(bone, 0.06), M.Limestone, { shadow = true })
		for s = -1, 1, 2 do
			c.put("Socket", V3(7, 6.4, 3), f * CFrame.new(s * 8, y + 9, 9.4) * A(0, s * 0.3, s * -0.3), rgb(36, 26, 24), M.SmoothPlastic, { shape = BALL })
			c.put("SocketEmber", V3(1.8, 1.8, 1), f * CFrame.new(s * 7.6, y + 8.8, 10.8), rgb(255, 150, 70), M.Neon, { shape = BALL })
			c.put("Cheek", V3(5, 8, 7), f * CFrame.new(s * 13.4, y + 1, 3.6) * A(0, 0, s * 0.24), dark(bone, 0.1), M.Limestone)
			-- (the tusks come down on either side of the way)
			c.put("Tusk", V3(4, 11, 4), f * CFrame.new(s * (DW / 2 + 5), y - 6, 5) * A(0.1, 0, s * -0.16), pale(bone, 0.16), M.Limestone, { shadow = true })
			c.put("Tusk", V3(3, 9, 3), f * CFrame.new(s * (DW / 2 + 3.6), y - 14.4, 6.4) * A(0.32, 0, s * 0.2), pale(bone, 0.2), M.Limestone)
			c.put("Tooth", V3(2, 4.4, 2), f * CFrame.new(s * 3.4, y - 5, 9.6), pale(bone, 0.2), M.Limestone, { wedge = true })
		end
		beckon(c, rgb(255, 178, 96), 2.2)
	end },
	{ 8, function(c)
		haunch(c, rgb(84, 64, 48), M.Ground, 28, 18, 4)
	end },
	{ 8, function(c)
		-- the roof fell in here: cold light, and grass where it lands
		local x, z = (if c.room.index % 2 == 0 then -0.2 else 0.2) * c.W, c.D * 0.5
		skyhole(c, x, z, 20, rgb(190, 218, 255), rgb(84, 66, 50), M.Ground)
		c.flat(x, z, 28, 24, 0, rgb(104, 116, 72), M.Grass, { shape = CYL })
	end },
	{ 7, function(c)
		track(c, rgb(176, 148, 98), M.Fabric, 15, 7)
	end },
	{ 10, function(c)
		-- two pairs of ribs, bowed over the hall
		for k = 0, 1 do
			local z = c.D * (0.3 + k * 0.42)
			for s = -1, 1, 2 do
				local x = c.W / 2
				local P = { { x - 2.4, 0 }, { x - 5, c.H * 0.56 }, { x * 0.6, c.H * 0.84 }, { 1.4, c.H - 2.4 } } -- (joint to joint)
				for q = 1, 3 do
					local x0, y0, x1, y1 = P[q][1], P[q][2], P[q + 1][1], P[q + 1][2]
					local long = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
					c.part("Rib", V3(3.7 - q * 0.5, long + 2.4, 4 - q * 0.4), s * (x0 + x1) / 2, (y0 + y1) / 2, z, A(0, 0, s * math.atan2(x0 - x1, y1 - y0)), rgb(210 - q * 5, 198 - q * 5, 170 - q * 5), M.Limestone, { shadow = q < 3 })
				end
			end
		end
		c.part("Spine", V3(4, 3.6, c.D * 0.6), 0, c.H - 2.4, c.D * 0.5, nil, rgb(186, 174, 148), M.Limestone)
	end },
	{ 8, function(c)
		banks(c, rgb(92, 72, 52), M.Ground, 8)
	end },
}

-- a working: rails through the hall to the way on, a winding wheel, the ore still in the wall
KIND.mine = {
	{ 13, function(c)
		local z = c.D * 0.6
		local side = c.side(z, 24, if c.room.index % 2 == 0 then "right" else "left")
		if not side then
			return
		end
		-- the ore face: slabs of dark rock leaning out, the seam running through all of them
		local seam = rgb(90, 230, 190)
		local h = math.min(c.H - 4, 36)
		for k = -1, 1 do
			local cf = c.wall(side, z + k * 17, 0, 2) * CFrame.new(0, h * (0.42 - math.abs(k) * 0.07), 0) * A(0.12, k * -0.14, k * 0.07)
			c.put("OreFace", V3(19, h * (0.9 - math.abs(k) * 0.16), 9), cf, rgb(70, 66, 70):Lerp(rgb(92, 82, 78), (k + 1) / 2), M.Basalt, { shadow = true })
			for i = 0, 1 do
				c.put("Seam", V3(18, 1.7 - i * 0.5, 0.6), cf * CFrame.new(0, h * (0.06 + i * 0.16), 4.6) * A(0, 0, 0.32 - i * 0.5), seam, M.Neon, { transparency = 0.05 })
			end
			c.put("Crystal", V3(3.4, 9, 3.4), cf * CFrame.new(k * 3, h * 0.12, 5) * A(0.9, k, 0), pale(seam, 0.2), M.Neon, { transparency = 0.1, role = "crystal_shard" })
		end
		c.lamp((c.wall(side, z, 14, 14)).Position, seam, 56, 2.2)
	end },
	{ 14, function(c)
		-- the track: a bed of broken stone, rails, sleepers
		for _, q in track(c, rgb(128, 118, 106), M.Pebble, 15, 5) do
			for s = -1, 1, 2 do
				c.flat(q.x + math.cos(q.yaw) * s * 3, q.z + math.sin(q.yaw) * s * 3, 0.8, q.len + 1, q.yaw, rgb(150, 152, 160), M.Metal)
			end
		end
	end },
	{ 9, function(c)
		-- the winding wheel over the old shaft, high on the other wall
		local z = c.D * 0.42
		local side = c.side(z, 12, if c.room.index % 2 == 0 then "left" else "right")
		if not side then
			return
		end
		local cf = c.wall(side, z, math.min(c.H - 11, 25), 8)
		c.put("Wheel", V3(1.6, 21, 21), cf, rgb(98, 66, 42), M.Wood, { shape = CYL, role = "gear", shadow = true })
		c.put("WheelHub", V3(5, 5, 5), cf, rgb(80, 82, 90), M.Metal, { shape = CYL })
		for s = -1, 1, 2 do
			c.put("WheelLeg", V3(2, 28, 2), cf * CFrame.new(0, -9, s * 6) * A(s * 0.36, 0, 0) * CFrame.new(0, 2, -2), rgb(112, 78, 48), M.Wood, { shadow = true })
		end
		c.put("Rope", V3(0.6, 22, 0.6), cf * CFrame.new(0, -11, 0), rgb(196, 170, 120), M.Fabric)
	end },
	{ 8, function(c)
		haunch(c, rgb(78, 68, 62), M.Rock, 23, 15, 4)
	end },
	{ 6, function(c)
		beckon(c, rgb(255, 184, 96), 2.3)
		for s = -1, 1, 2 do
			c.put("Lantern", V3(2.6, 3.8, 2.6), c.wall(c.outSide, c.outAt + s * (DW / 2 + 5), 14, 3.4), rgb(255, 190, 104), M.Neon, { role = "lantern_cage" })
			c.put("WayPost", V3(2.4, 20, 2.4), c.wall(c.outSide, c.outAt + s * (DW / 2 + 7), 10, 2.4), rgb(122, 84, 52), M.Wood, { shadow = true })
		end
	end },
	{ 8, function(c)
		banks(c, rgb(104, 92, 80), M.Pebble, 8)
	end },
}

-- a grove with a round gate in a white wall, and the light coming down through the leaves
KIND.bamboo = {
	{ 21, function(c)
		local plaster, wood, tile = rgb(226, 220, 204), rgb(138, 58, 44), rgb(74, 92, 98)
		local f = c.wall(c.outSide, c.outAt, 0, 0)
		-- (the ring stands round the whole of the way through)
		local R, mid = 16.5, 8.6
		for k = 0, 13 do
			local a = -0.62 + k / 13 * (pi + 1.24)
			c.put("MoonGate", V3(6.5, 4.6, 4.4), f * CFrame.new(math.cos(a) * R, mid + math.sin(a) * R, 2.2) * A(0, 0, a - pi / 2), plaster, M.SmoothPlastic, { shadow = true })
		end
		for s = -1, 1, 2 do
			c.put("GateRoof", V3(24, 2, 10), f * CFrame.new(s * 11, mid + R + 6.6, 3.4) * A(0, 0, s * -0.2), tile, M.CeramicTiles, { shadow = true })
			c.put("GateLantern", V3(4, 5, 4), f * CFrame.new(s * (R + 5), 15, 5), rgb(255, 176, 104), M.Neon, { role = "paper_lantern" })
		end
		c.put("GateRidge", V3(12, 2.6, 5), f * CFrame.new(0, mid + R + 9, 3), wood, M.Wood)
		beckon(c, rgb(255, 208, 140), 2.3)
	end },
	{ 12, function(c)
		-- the grove goes on behind the walls: stalks far over their tops
		for k = 1, 6 do
			for _, side in { "left", "right" } do
				local h = c.r(26, 44)
				c.put("FarStalk", V3(h, 2.6, 2.6), c.wall(side, (k - 0.5) / 6 * c.D + c.r(-7, 7), c.H + h / 2 - 2, c.r(-2, 1)) * A(c.r(-0.08, 0.1), 0, c.r(-0.08, 0.08)) * A(0, 0, pi / 2), rgb(126, 158, 76):Lerp(rgb(84, 122, 62), c.r()), M.Grass, { shape = CYL })
			end
		end
	end },
	{ 9, function(c)
		crowns(c, 9, rgb(98, 146, 74), 15, 30)
	end },
	{ 9, function(c)
		-- stepping stones on raked gravel
		for k, q in track(c, rgb(178, 172, 152), M.Pebble, 14, 5) do
			if k < 5 then
				c.flat(q.x, q.z, 8, 7, k, rgb(120, 126, 124), M.Slate, { shape = CYL })
			end
		end
	end },
	{ 3, function(c)
		for k = 1, 3 do
			c.b:shaft(c.room:at((k - 2) * c.W * 0.24, 0, c.D * (0.3 + k * 0.14)), c.H, 9 + k * 2, rgb(232, 246, 190), 0.16)
		end
	end },
	{ 8, function(c)
		banks(c, rgb(88, 126, 68), M.Grass, 8)
	end },
}

-- a rose garden gone wild: briars as thick as trees over the way, one bloom as big as a cart
KIND.thornmaze = {
	{ 16, function(c)
		local z = c.D * 0.6
		local side = c.side(z, 13, if c.room.index % 2 == 0 then "left" else "right")
		if not side then
			return
		end
		local cf = c.wall(side, z, math.min(c.H - 12, 20), 4) * A(0.12, 0, 0)
		local red = rgb(214, 44, 66)
		for ring = 0, 1 do
			local n = 5 - ring
			for k = 1, n do
				local a = k / n * pi * 2 + ring * 0.6
				local R = 8.4 - ring * 4
				c.put("RosePetal", V3(11 - ring * 2.6, 11 - ring * 2.6, 3.6), cf * CFrame.new(math.cos(a) * R, math.sin(a) * R, ring * 2.4) * A(-math.sin(a) * 0.5, math.cos(a) * 0.5, 0), red:Lerp(rgb(255, 120, 130), ring * 0.45 + k * 0.05), M.SmoothPlastic, { shape = BALL, shadow = ring == 0 })
			end
		end
		c.put("RoseHeart", V3(5, 5, 4), cf * CFrame.new(0, 0, 5), rgb(255, 208, 150), M.Neon, { shape = BALL })
		for s = -1, 1, 2 do
			c.put("RoseLeaf", V3(17, 7, 1.4), cf * CFrame.new(s * 15, -5, -1.6) * A(0, s * 0.2, s * 0.5), rgb(66, 118, 62), M.LeafyGrass)
		end
		c.put("RoseStem", V3(3.4, 24, 3.4), cf * CFrame.new(0, -13, -1.6) * A(0, 0, 0.1), rgb(86, 62, 48), M.Wood)
		c.lamp((cf * CFrame.new(0, 0, 14)).Position, rgb(255, 150, 140), 56, 2.4)
	end },
	{ 14, function(c)
		local briar = rgb(96, 62, 54)
		arch(c, "Briar", c.D * 0.34, 8, math.min(c.H - 4, 30), 3.6, 3.6, 7, briar, M.Wood, { shadow = true })
		for k = 1, 4 do
			local t = (k - 0.5) / 4 * pi
			c.part("Thorn", V3(1.6, 5, 1.6), -math.cos(t) * c.W * 0.47, 8 + math.sin(t) * (math.min(c.H - 4, 30) - 8) - 3, c.D * 0.34 + (k % 2 - 0.5) * 3, A(0.4, 0, math.cos(t) + pi), rgb(196, 160, 128), M.Wood, { wedge = true })
		end
		for k = -1, 1 do
			c.part("Rose", V3(4.6, 4.6, 4.6), k * c.W * 0.22, math.min(c.H - 4, 30) - 2 - math.abs(k) * 4, c.D * 0.34 + 2, nil, rgb(226, 58, 78), M.SmoothPlastic, { shape = BALL })
		end
	end },
	{ 9, function(c)
		-- the hedge's clipped tops, no two the same height
		for k = 1, 3 do
			for _, side in { "left", "right", "far" } do
				local long = if side == "far" then c.W else c.D
				local h = c.r(6, 15)
				c.put("Topiary", V3(long / 3 * c.r(0.5, 0.86), h, 7), c.wall(side, (k - 0.5) / 3 * long, c.H + h / 2 - 1, -0.5), rgb(52, 98, 54):Lerp(rgb(84, 134, 66), c.r()), M.LeafyGrass, { shadow = true })
			end
		end
	end },
	{ 7, function(c)
		track(c, rgb(184, 172, 158), M.Cobblestone, 15, 7)
	end },
	{ 6, function(c)
		beckon(c, rgb(255, 206, 150), 2.2)
		for s = -1, 1, 2 do
			c.put("WayUrn", V3(6, 9, 6), c.wall(c.outSide, c.outAt + s * (DW / 2 + 7), 4.5, 4.4), rgb(196, 186, 172), M.Marble, { shadow = true })
			c.put("WayRose", V3(8, 7, 8), c.wall(c.outSide, c.outAt + s * (DW / 2 + 7), 11.4, 4.4), rgb(226, 58, 78), M.LeafyGrass, { shape = BALL })
		end
	end },
	{ 8, function(c)
		banks(c, rgb(74, 112, 58), M.Grass, 8)
	end },
}

-- a station: iron ribs and a glass roof, the great clock, the evening through tall windows
KIND.luggage = {
	{ 17, function(c)
		local iron = rgb(196, 150, 72)
		for k = 0, 2 do
			arch(c, "RoofRib", c.D * (0.2 + k * 0.3), math.max(DH + 3, c.H - 17), c.H - 1, 2, 2.6, 5, iron, M.Metal, { shadow = true })
		end
		for s = -1, 1, 2 do
			c.part("SkyLights", V3(c.W * 0.2, 0.4, c.D * 0.9), s * c.W * 0.13, c.H - 0.4, c.D * 0.5, nil, rgb(188, 222, 240), M.Neon, { transparency = 0.2 })
		end
	end },
	{ 11, function(c)
		-- the clock, hung over the middle of the hall: a face to either end
		local y, z = math.min(c.H - 11, 28), c.D * 0.52
		c.part("ClockRod", V3(1, c.H - y, 1), 0, (c.H + y) / 2, z, nil, rgb(110, 84, 46), M.Metal)
		c.part("ClockRim", V3(5, 17, 17), 0, y, z, A(0, pi / 2, 0), rgb(196, 150, 72), M.Metal, { shape = CYL, shadow = true })
		for s = -1, 1, 2 do
			c.part("ClockFace", V3(0.5, 14, 14), 0, y, z + s * 2.6, A(0, pi / 2, 0), rgb(255, 242, 214), M.Neon, { shape = CYL })
			c.part("ClockHand", V3(0.9, 6, 0.4), 0, y + 2.6, z + s * 3, nil, rgb(40, 38, 44), M.Metal)
			c.part("ClockHand", V3(4.6, 0.9, 0.4), 2, y, z + s * 3.1, nil, rgb(40, 38, 44), M.Metal)
		end
		c.lamp(c.room:at(0, y - 11, z), rgb(255, 236, 200), 56, 2)
	end },
	{ 12, function(c)
		-- tall windows down one side, and the light they throw on the floor
		local side = if c.room.index % 2 == 0 then "right" else "left"
		local s = if side == "left" then -1 else 1
		for k = 1, 3 do
			local z = (k - 0.5) / 3 * c.D
			local h = c.H - DH - 8
			c.put("MoonWindow", V3(16, h, 0.6), c.wall(side, z, DH + 4 + h / 2, 0.8), rgb(255, 216, 150), M.Neon, { transparency = 0.05 })
			for i = -1, 1, 2 do
				c.put("Mullion", V3(1, h + 2, 1.4), c.wall(side, z + i * 2.8, DH + 4 + h / 2, 1), rgb(96, 84, 74), M.Metal)
			end
			c.flat(s * c.W * 0.2, z + 6, 26, 13, 0.18 * s, rgb(255, 224, 170), M.SmoothPlastic, { transparency = 0.6 })
		end
	end },
	{ 11, function(c)
		-- a hill of cases nobody came back for
		local z = c.D * 0.64
		local side = c.side(z, 16, if c.room.index % 2 == 0 then "left" else "right")
		if not side then
			return
		end
		local cloth = { rgb(176, 70, 58), rgb(62, 98, 142), rgb(204, 164, 92), rgb(84, 122, 84), rgb(132, 86, 58) }
		local n = 0
		for level = 0, 3 do
			for k = 1, 4 - level do
				n += 1
				c.put("Case", V3(9 - level * 0.7, 5, 6.4), c.wall(side, z + (k - (5 - level) / 2) * 9.4, 2.6 + level * 5, 3.6 + (n % 2) * 0.8) * A(0, c.r(-0.24, 0.24), c.r(-0.05, 0.05)), cloth[n % 5 + 1], M.Leather, { shadow = true })
			end
		end
	end },
	{ 7, function(c)
		track(c, rgb(150, 54, 58), M.Fabric, 14, 7)
	end },
	{ 5, function(c)
		beckon(c, rgb(255, 214, 140), 2.2)
		c.put("WayBoard", V3(26, 6, 1.4), c.wall(c.outSide, c.outAt, DH + 9, 2.4), rgb(38, 44, 60), M.Metal, { shadow = true })
		for s = -1, 1, 2 do
			c.put("WayLamp", V3(4, 4, 4), c.wall(c.outSide, c.outAt + s * (DW / 2 + 6), 15, 3.4), rgb(255, 224, 160), M.Neon, { shape = BALL })
		end
	end },
}

-- ponds at dusk: willows over the walls, water coming down one of them, a lotus on its rim
KIND.lilypond = {
	{ 14, function(c)
		local z = c.D * 0.6
		local side = c.side(z, 12, if c.room.index % 2 == 0 then "left" else "right")
		if not side then
			return
		end
		for k = -1, 1 do
			c.put("Waterfall", V3(6.4, c.H + 8, 1.2), c.wall(side, z + k * 5.4, c.H / 2 - 3, 2.2 + (k + 1) * 0.3), rgb(150, 214, 236):Lerp(WHITE, (k + 1) * 0.16), M.Neon, { transparency = 0.34, role = "waterfall" })
			c.put("FallRock", V3(10, 7, 9), c.wall(side, z + k * 13, c.H - 0.5 + math.abs(k) * 2.4, 2) * A(0.1, k, 0.1), rgb(104, 112, 100), M.Slate, { role = "rock_mass", shadow = true })
			c.put("Spray", V3(9, 5, 7), c.wall(side, z + k * 6, 1.4, 5), rgb(226, 244, 250), M.Neon, { shape = BALL, transparency = 0.66 })
		end
		c.lamp((c.wall(side, z, 12, 10)).Position, rgb(170, 224, 255), 54, 2)
		-- the lotus on the other rim
		local o = if side == "left" then "right" else "left"
		for k = 0, 3 do
			local a = k * pi / 4
			c.put("Lotus", V3(26 - k * 2, 9 + k * 2, 8), c.wall(o, c.D * 0.7, c.H + 6 + k * 0.6, 1) * A(0, a, 0), rgb(250, 130, 180):Lerp(rgb(255, 236, 244), k * 0.22), M.SmoothPlastic, { shape = BALL, shadow = k == 0 })
		end
	end },
	{ 12, function(c)
		crowns(c, 12, rgb(150, 178, 92), 15, 28)
	end },
	{ 12, function(c)
		-- the willows' long leaves, down over the walls
		for k = 1, 6 do
			for _, side in { "left", "right" } do
				local l = c.r(10, c.H - DH)
				c.put("WillowFall", V3(c.r(9, 14), l, 1), c.wall(side, (k - 0.5) / 6 * c.D + c.r(-6, 6), c.H - l / 2 + 1, 1.8), rgb(150, 178, 92):Lerp(rgb(104, 144, 80), c.r()), M.LeafyGrass)
			end
		end
	end },
	{ 4, function(c)
		beckon(c, rgb(255, 206, 160), 2.2)
		for s = -1, 1, 2 do
			c.put("WayBloom", V3(7, 7, 7), c.wall(c.outSide, c.outAt + s * (DW / 2 + 7), 13, 3), rgb(255, 190, 206), M.Neon, { shape = BALL, role = "glow_bloom" })
		end
	end },
}

-- a goblin street: shacks stacked up the wall, cloths over the way, lanterns on strings
KIND.market = {
	{ 17, function(c)
		-- the shacks, one on another's shoulder
		local z0 = c.D * 0.58
		local side = if c.room.index % 2 == 0 then "right" else "left"
		local wood = { rgb(126, 84, 52), rgb(104, 92, 70), rgb(146, 104, 62) }
		local y = DH + 4
		for k, q in { { -17, 0, 15, 10 }, { 1, 3, 17, 13 }, { 19, -1, 14, 9 } } do
			local h = math.min(q[4], c.H - y - q[2] - 3)
			local cf = c.wall(side, z0 + q[1], y + q[2] + h / 2, 5) * A(0, 0, (k - 2) * 0.05)
			c.put("Shack", V3(q[3], h, 11), cf, wood[k], M.WoodPlanks, { shadow = true })
			c.put("ShackRoof", V3(q[3] + 4, 1.2, 14), cf * CFrame.new(0, h / 2 + 0.6, 1) * A(0.16, 0, 0), rgb(88, 58, 48), M.WoodPlanks, { shadow = true })
			c.put("ShackWindow", V3(4.4, 4, 0.4), cf * CFrame.new(-2.6, 0, 5.6), rgb(255, 196, 96), M.Neon)
			c.put("ShackWindow", V3(2.4, 5.6, 0.4), cf * CFrame.new(4, -1, 5.6), if k == 2 then rgb(120, 220, 170) else rgb(255, 170, 80), M.Neon)
			c.put("ShackProp", V3(1.4, 12, 1.4), cf * CFrame.new(0, -h / 2 - 3.4, 1) * A(-0.7, 0, 0), wood[k % 3 + 1], M.Wood)
		end
		c.lamp((c.wall(side, z0, y + 4, 16)).Position, rgb(255, 184, 100), 56, 2.4)
	end },
	{ 10, function(c)
		-- cloths over the street, each at its own height and slant
		local dye = { rgb(188, 62, 56), rgb(58, 132, 130), rgb(222, 172, 78), rgb(226, 212, 184), rgb(120, 76, 138) }
		for k = 1, 5 do
			local x = (if k % 2 == 0 then 0.2 else -0.2) * c.W + c.r(-5, 5)
			c.part("Canopy", V3(c.W * 0.34, 0.5, 15), x, math.min(c.H - 5, 25 + (k % 3) * 3), (k - 0.4) / 5 * c.D, A(c.r(-0.12, 0.12), c.r(-0.16, 0.16), (if k % 2 == 0 then -1 else 1) * 0.16), dye[k], M.Fabric, { shadow = true })
			c.part("CanopyRope", V3(c.W * 0.9, 0.3, 0.3), 0, math.min(c.H - 3, 27 + (k % 3) * 3), (k - 0.4) / 5 * c.D, A(0, c.r(-0.06, 0.06), 0), rgb(150, 122, 84), M.Fabric)
		end
	end },
	{ 12, function(c)
		-- two strings of lanterns, sagging
		for i = 0, 1 do
			local z = c.D * (0.3 + i * 0.34)
			for k = 1, 5 do
				local t = k / 6
				c.part("PaperLantern", V3(3.4, 4.2, 3.4), (t - 0.5) * c.W * 0.86, math.min(c.H - 4, 27) - math.sin(t * pi) * 6, z + (t - 0.5) * 16 * (if i == 0 then 1 else -1), nil, if k % 2 == 0 then rgb(255, 150, 86) else rgb(255, 206, 116), M.Neon, { role = "paper_lantern" })
			end
			c.lamp(c.room:at(0, 19, z), rgb(255, 188, 104), 50, 1.8)
		end
	end },
	{ 7, function(c)
		track(c, rgb(150, 142, 132), M.Cobblestone, 18, 7)
	end },
	{ 6, function(c)
		-- a gate of two painted posts and a coin as big as a wheel
		beckon(c, rgb(255, 196, 110), 2.2)
		for s = -1, 1, 2 do
			c.put("WayPost", V3(3, 25, 3), c.wall(c.outSide, c.outAt + s * (DW / 2 + 6), 12.5, 3), rgb(176, 58, 50), M.Wood, { shadow = true })
		end
		c.put("CoinSign", V3(1.4, 11, 11), c.wall(c.outSide, c.outAt, DH + 9, 3) * A(0, pi / 2, 0), rgb(240, 192, 82), M.Foil, { shape = CYL, shadow = true })
		c.put("CoinHole", V3(2, 3.4, 3.4), c.wall(c.outSide, c.outAt, DH + 9, 3) * A(0, pi / 2, 0) * A(pi / 4, 0, 0), rgb(74, 52, 36), M.Wood)
	end },
	{ 6, function(c)
		haunch(c, rgb(78, 66, 62), M.Rock, 20, 12, 3)
	end },
}

-- a garden cut out of paper: hills in layers, a red sun behind them, a crane as big as a boat
KIND.papergarden = {
	{ 10, function(c)
		local y, z = math.min(c.H - 9, 29), c.D * 0.56
		local white, red = rgb(246, 240, 228), rgb(206, 66, 58)
		local cf = c.room:cf(0, y, z) * A(0, 0.5 * (if c.room.index % 2 == 0 then 1 else -1), 0)
		c.put("CraneBody", V3(8, 5, 26), cf * A(0, 0, pi / 4), white, M.Cardboard, { shadow = true })
		for s = -1, 1, 2 do
			c.put("CraneWing", V3(26, 0.7, 17), cf * CFrame.new(s * 14, 4, 1) * A(0.05, s * 0.2, s * 0.32), white, M.Cardboard, { shadow = true })
			c.put("CraneWingTip", V3(15, 0.7, 9), cf * CFrame.new(s * 31, 8.6, 4) * A(0.05, s * 0.55, s * 0.12), red, M.Cardboard)
		end
		c.put("CraneNeck", V3(3, 3, 17), cf * CFrame.new(0, 4, -18) * A(0.5, 0, 0), white, M.Cardboard)
		c.put("CraneHead", V3(2.4, 2.4, 8), cf * CFrame.new(0, 7.4, -28) * A(-0.4, 0, 0), red, M.Cardboard)
		c.put("CraneTail", V3(3, 1.4, 17), cf * CFrame.new(0, 3.6, 19) * A(-0.42, 0, 0), white, M.Cardboard)
		c.lamp((cf * CFrame.new(0, -7, 0)).Position, rgb(255, 232, 196), 58, 1.8)
	end },
	{ 14, function(c)
		-- hills up the walls, one sheet behind another, and the sun at the far end
		local blue = { rgb(108, 140, 168), rgb(146, 172, 190), rgb(92, 122, 126) }
		local n = 0
		for _, side in { "left", "right", "far" } do
			local long = if side == "far" then c.W else c.D
			for k = 1, 4 do
				n += 1
				local w = c.r(24, 42)
				local s = (k - 0.5) / 4 * long + c.r(-6, 6)
				if not c.free(side, s, w * 0.62) then
					continue
				end
				c.put("PaperHill", V3(w, w, 0.8), c.wall(side, s, -1, 0.9 + (k % 2) * 0.9) * A(0, 0, pi / 4), blue[n % 3 + 1], M.Cardboard, { shadow = true })
			end
		end
		c.put("PaperSun", V3(1, 20, 20), c.wall("far", c.W * 0.3, c.H - 11, 0.5) * A(0, pi / 2, 0), rgb(230, 90, 70), M.Cardboard, { shape = CYL })
	end },
	{ 6, function(c)
		haunch(c, rgb(176, 184, 204), M.Cardboard, 24, 14, 3)
	end },
	{ 6, function(c)
		beckon(c, rgb(255, 208, 150), 2)
		for s = -1, 1, 2 do
			c.put("WayFold", V3(7, 22, 2), c.wall(c.outSide, c.outAt + s * (DW / 2 + 6), 11, 3) * A(0, s * 0.6, 0), rgb(206, 66, 58), M.Cardboard, { shadow = true })
			c.put("PaperLantern", V3(4.6, 5.6, 4.6), c.wall(c.outSide, c.outAt + s * (DW / 2 + 6), 18, 6), rgb(255, 204, 130), M.Neon, { role = "paper_lantern" })
		end
	end },
	{ 8, function(c)
		banks(c, rgb(120, 158, 120), M.Cardboard, 8)
	end },
}

-- ── drawing one ─────────────────────────────────────────────────────────────
-- (`held`: DungeonLandmarks' own, what keeps the way clear; `busy`: does the wall jut out here?)
function Scenes.hall(b: any, room: any, S: any, spare: number, held: any, busy: any): number?
	local list = KIND[b.theme]
	if not list or room.annex or room.grove or room.W < 60 or room.D < 60 or room.H < 28 then
		return nil
	end
	local start = b.count
	held(b, room, function()
		local c = tools(b, room, S)
		c.busy = busy
		-- (a hall whose floor is the riddle keeps its floor as it is)
		c.bare = room.pits ~= nil or room.event == "corridor" or room.event == "gauntlet" or room.event == "rules"
		for _, piece in list do
			if spare - (b.count - start) >= piece[1] then
				piece[2](c)
			end
		end
	end)
	return b.count - start
end

return Scenes
