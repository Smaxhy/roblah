--[[
	THE DUNGEON ARCHITECT (BitLeveling, server): the inside of a Gate as a real place, built from
	plain collidable Parts for characters to walk into and fight through (HunterLive/Dungeon.luau
	runs what happens in it; this only builds).

		DungeonBuilder.themes                      every theme id
		DungeonBuilder.themeFor(info) -> string    info = { boss = bossId?, family = monster family?,
		                                           kind = "raid" | "break" | "red" | "double", rank }
		                                           by the boss (Games/BitLeveling/BossScenes), else by
		                                           the monsters' family, else by kind and rank
		DungeonBuilder.build(spec) -> layout
		  spec   = { theme, rank = 1..6, seed, origin = Vector3, parent = Instance,
		             stages = { { kind = "halls" | "break" | "boss", boss = bossId? }, ... },
		             red = boolean? }               (red: a Red Gate's light; also read off the boss)
		  layout = { model, entry = CFrame, exit = Vector3, rooms = { room }, parts = number }
		  room   = { index, kind, center = Vector3, size = Vector2 (the floor's x and z), floorY,
		             spawns = { Vector3 } (12 or more, on the floor, clear of everything),
		             bossSpot = Vector3? (boss rooms), door = BasePart? (the barrier across the way
		             to the next room: destroy it to open the way), name, height (its walls') }

	How a dungeon is laid out. Rooms run in a chain down -Z from the entry (spec.origin is the
	floor under the entry). Every room is one flat rectangle of floor with nothing standing on it
	but along its walls (within BAND studs of them): monsters steer in straight lines. Between
	two rooms is one wall T thick with a straight opening OPENING_WIDTH by OPENING_HEIGHT in its
	middle, and the door barrier in the opening. Walls are solid, 34 studs or more, with a roof on
	every room (a ceiling, or for a place under a sky an unseen lid at the walls' height and the
	sky itself far above: dark, lit from within, so the server's own sky is never seen and its sun
	never reaches the floor). The light is the place's own: PointLights on its lamps, crystals and
	fires, and neon; the Lighting service is never touched.

	Everything is anchored. Set dressing that nobody can touch (things overhead, marks on the
	floor, glows) has CanCollide, CanQuery and CanTouch off; what stands along the walls is solid.
	A three-room dungeon is under 450 parts. The same spec builds the same dungeon.
]]

local DungeonBuilder = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

DungeonBuilder.OPENING_WIDTH = 20
DungeonBuilder.OPENING_HEIGHT = 16
local OW, OH = DungeonBuilder.OPENING_WIDTH, DungeonBuilder.OPENING_HEIGHT
local WT = 6 -- the side walls' thickness
local T = 8 -- the wall between two rooms, and at both ends
local BAND = 10 -- how far from a wall anything may stand
local INSET = 18 -- how far from a wall a monster may be put
DungeonBuilder.BAND = BAND

-- the pack's own table of bosses (their rooms, how tall they stand); a pack without one still builds
local BossScenes: any = nil
pcall(function()
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
	BossScenes = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BossScenes"))
end)

local RANK_LIGHT = { rgb(170, 180, 205), rgb(96, 214, 136), rgb(92, 164, 255), rgb(172, 116, 255), rgb(255, 152, 64), rgb(255, 84, 72) }
local RED_LIGHT = rgb(255, 52, 58)

-- the same numbers for the same seed, everywhere
local function stream(seed: number): (number?, number?) -> number
	local s = (math.floor(math.abs(seed)) % 2147483646) + 1
	return function(a: number?, b: number?): number
		s = (s * 48271) % 2147483647
		local r = s / 2147483647
		if a and b then
			return a + (b - a) * r
		elseif a then
			return a * r
		end
		return r
	end
end

-- ── a room ──────────────────────────────────────────────────────────────────
local Room = {}
Room.__index = Room
-- a point in the room: x across (0 is the middle), y above the floor, z in from the near wall
function Room:at(x: number, y: number, z: number): Vector3
	return V3(self.cx + x, self.floorY + y, self.zNear - z)
end
function Room:cf(x: number, y: number, z: number): CFrame
	return CFrame.new(self.cx + x, self.floorY + y, self.zNear - z)
end

-- ── the builder: parts, lights, the pieces places share ─────────────────────
local Builder = {}
Builder.__index = Builder

local function make(self: any, class: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, o: any?): BasePart
	local p = Instance.new(class) :: BasePart
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	if o then
		if o.shape then
			(p :: any).Shape = o.shape
		end
		if o.transparency then
			p.Transparency = o.transparency
		end
		if o.name then
			p.Name = o.name
		end
	end
	p.Parent = (o and o.parent) or self.into
	self.count += 1
	return p
end

-- something solid: a wall, a pillar, a rock, a coffin
function Builder:solid(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, o: any?): BasePart
	local p = make(self, if o and o.wedge then "WedgePart" else "Part", size, cf, color, material, o)
	if o and o.shadow == false then
		p.CastShadow = false
	end
	return p
end

-- something nobody can touch: overhead, flat on the floor, a glow
function Builder:deco(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, o: any?): BasePart
	local p = make(self, if o and o.wedge then "WedgePart" else "Part", size, cf, color, material, o)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = o ~= nil and o.shadow == true
	return p
end

-- an upright post (a cylinder stood on its end)
function Builder:post(at: Vector3, height: number, diameter: number, color: Color3, material: Enum.Material?, o: any?): BasePart
	local opts = table.clone(o or {})
	opts.shape = Enum.PartType.Cylinder
	local fn = if opts.deco then self.deco else self.solid
	return fn(self, V3(height, diameter, diameter), CFrame.new(at + V3(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material, opts)
end

-- a flat round mark on the floor (never in anyone's way)
function Builder:disc(at: Vector3, diameter: number, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	return self:deco(V3(0.12, diameter, diameter), CFrame.new(at + V3(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material or M.Neon, { shape = Enum.PartType.Cylinder, transparency = transparency, name = "FloorMark" })
end

function Builder:light(holder: BasePart, color: Color3, range: number, brightness: number?): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(60, range)
	l.Brightness = brightness or 1.2
	l.Shadows = false
	l.Parent = holder
	self.lights += 1
	return l
end

-- a small glowing thing with a light in it (a flame, a lamp, a crystal's heart)
function Builder:glow(at: Vector3, size: number, color: Color3, range: number, brightness: number?, shape: Enum.PartType?): BasePart
	local p = self:deco(V3(size, size * (if shape then 1 else 1.3), size), CFrame.new(at), color, M.Neon, { shape = shape, name = "Light" })
	self:light(p, color:Lerp(WHITE, 0.25), range, brightness)
	return p
end

-- along a wall: fn(base, i, n) at even steps. `base` sits on the floor at the wall's inner face
-- and looks into the room (its -Z), its X along the wall. The middle of the near and far walls
-- (the way in, the way on, where a boss's own set stands) is left alone.
function Builder:along(room: any, side: string, every: number, fn: (CFrame, number, number) -> (), clear: number?)
	local W, D = room.W, room.D
	local len = if side == "left" or side == "right" then D else W
	local n = math.max(1, math.floor(len / every + 0.5))
	local step = len / n
	for i = 1, n do
		local s = (i - 0.5) * step
		-- (turned about Y so its look, -Z, points into the room)
		local p, yaw
		if side == "left" then
			p, yaw = room:at(-W / 2, 0, s), -math.pi / 2
		elseif side == "right" then
			p, yaw = room:at(W / 2, 0, s), math.pi / 2
		elseif side == "far" then
			p, yaw = room:at(s - W / 2, 0, D), math.pi
		else
			p, yaw = room:at(s - W / 2, 0, 0), 0
		end
		if (side == "left" or side == "right") or math.abs(s - W / 2) >= (clear or 17) then
			fn(CFrame.new(p) * CFrame.Angles(0, yaw, 0), i, n)
		end
	end
end
function Builder:sides(room: any, every: number, fn: (CFrame, number, number, string) -> ())
	for _, side in { "left", "right" } do
		self:along(room, side, every, function(base, i, n)
			fn(base, i, n, side)
		end)
	end
end
function Builder:allWalls(room: any, every: number, fn: (CFrame, number, number, string) -> ())
	for _, side in { "left", "right", "far", "near" } do
		self:along(room, side, every, function(base, i, n)
			fn(base, i, n, side)
		end)
	end
end

-- a rough mass of rock (or ice, or earth) against a wall
function Builder:mass(base: CFrame, w: number, h: number, d: number, color: Color3, material: Enum.Material, transparency: number?): BasePart
	local r = self.rand
	return self:solid(V3(w, h, d), base * CFrame.new(r(-1.5, 1.5), h / 2 - 1.5, -(d / 2) + 1) * CFrame.Angles(r(-0.1, 0.1), r(-0.28, 0.28), r(-0.09, 0.09)), color, material, { transparency = transparency, name = "Rock" })
end

-- shards of something that glows, in a cluster (three parts, one light)
function Builder:crystals(at: Vector3, size: number, color: Color3, range: number?, solid: boolean?)
	local r = self.rand
	for k = 1, 3 do
		local h = size * (if k == 1 then 1 else r(0.45, 0.75))
		local w = size * (if k == 1 then 0.28 else 0.2)
		local cf = CFrame.new(at) * CFrame.Angles(0, k * 2.1 + r(0, 0.6), 0) * CFrame.Angles(if k == 1 then r(-0.12, 0.12) else r(0.35, 0.6), 0, 0) * CFrame.new(0, h / 2 - 0.4, 0)
		local fn = if solid and k == 1 then self.solid else self.deco
		local p = fn(self, V3(w, h, w), cf, color:Lerp(WHITE, r(0, 0.3)), M.Neon, { transparency = 0.08, name = "Crystal" })
		if k == 1 and range then
			self:light(p, color, range, 1.3)
		end
	end
end

-- a fire in an iron bowl on a stand (three parts, one light): solid
function Builder:brazier(base: CFrame, color: Color3, inset: number?, height: number?)
	local h = height or 5
	local at = (base * CFrame.new(0, 0, -(inset or 4))).Position
	self:post(at, h, 0.9, rgb(34, 32, 34), M.Metal, { name = "Brazier" })
	self:solid(V3(1.2, 3.2, 3.2), CFrame.new(at + V3(0, h + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 36, 36), M.Metal, { shape = Enum.PartType.Cylinder, shadow = false, name = "Brazier" })
	self:glow(at + V3(0, h + 1.9, 0), 1.9, color, 36, 1.5, Enum.PartType.Ball)
end

-- a torch on the wall (two parts, one light)
function Builder:torch(base: CFrame, color: Color3, y: number?)
	local cf = base * CFrame.new(0, y or 11, -0.9)
	self:deco(V3(0.7, 2.6, 0.7), cf * CFrame.Angles(math.rad(-20), 0, 0), rgb(40, 34, 30), M.Wood, { name = "Torch" })
	self:glow((cf * CFrame.new(0, 1.9, -0.6)).Position, 1.3, color, 34, 1.3, Enum.PartType.Ball)
end

-- cloth hung on a wall
function Builder:banner(base: CFrame, width: number, length: number, color: Color3, y: number, mark: Color3?)
	self:deco(V3(width, length, 0.3), base * CFrame.new(0, y - length / 2, -0.5), color, M.Fabric, { name = "Banner" })
	if mark then
		self:deco(V3(width * 0.5, width * 0.5, 0.2), base * CFrame.new(0, y - length * 0.4, -0.72) * CFrame.Angles(0, 0, math.rad(45)), mark, M.Neon, { name = "Banner" })
	end
end

-- ── the shell: floor, walls, roof, the way on ───────────────────────────────
-- S = the theme: floor / wall / roof = { color, material }, sky = color (a place under a sky)
local function shell(b: any, room: any, S: any, nextRoom: any?)
	local W, D, H = room.W, room.D, room.H
	local floor = b:solid(V3(W + WT * 2, 4, D + T), room:cf(0, -2, D / 2), S.floor[1], S.floor[2], { name = "Floor" })
	floor:SetAttribute("Floor", true)
	for side = -1, 1, 2 do
		b:solid(V3(WT, H + 2, D + T), room:cf(side * (W / 2 + WT / 2), H / 2 - 1, D / 2), S.wall[1], S.wall[2], { name = "Wall" })
	end
	if room.index == 1 then
		b:solid(V3(W + WT * 2, H + 2, T), room:cf(0, H / 2 - 1, -T / 2), S.wall[1], S.wall[2], { name = "Wall" })
	end
	if nextRoom then
		-- the wall between this room and the next, with the way through its middle
		local span = math.max(W, nextRoom.W) + WT * 2
		local top = math.max(H, nextRoom.H)
		local piece = (span - OW) / 2
		for side = -1, 1, 2 do
			b:solid(V3(piece, top + 2, T), room:cf(side * (OW / 2 + piece / 2), top / 2 - 1, D + T / 2), S.wall[1], S.wall[2], { name = "Wall" })
		end
		b:solid(V3(OW, top - OH, T), room:cf(0, OH + (top - OH) / 2, D + T / 2), S.wall[1], S.wall[2], { name = "Wall" })
		-- its frame, standing proud of the wall on both faces
		local trim = S.trim or S.wall[1]:Lerp(BLACK, 0.35)
		for side = -1, 1, 2 do
			b:solid(V3(3, OH + 3, T + 2), room:cf(side * (OW / 2 + 1.5), (OH + 3) / 2, D + T / 2), trim[1] or trim, trim[2] or S.wall[2], { name = "DoorFrame" })
		end
		b:solid(V3(OW + 6, 3, T + 2), room:cf(0, OH + 1.5, D + T / 2), trim[1] or trim, trim[2] or S.wall[2], { name = "DoorFrame" })
	else
		b:solid(V3(W + WT * 2, H + 2, T), room:cf(0, H / 2 - 1, D + T / 2), S.wall[1], S.wall[2], { name = "Wall" })
	end
	if S.sky then
		-- under a sky: an unseen lid at the walls' height (the sky itself is one box for the whole dungeon)
		local lid = b:solid(V3(W + WT * 2, 2, D + T), room:cf(0, H + 1, D / 2), BLACK, M.SmoothPlastic, { transparency = 1, shadow = false, name = "Lid" })
		lid:SetAttribute("Roof", true)
	else
		local roof = b:solid(V3(W + WT * 2, 3, D + T), room:cf(0, H + 1.5, D / 2), S.roof[1], S.roof[2], { name = "Ceiling" })
		roof:SetAttribute("Roof", true)
	end
end

-- the barrier across the way on: a wall of the Gate's light behind bars. One part to destroy
-- (the bars and its light are its children).
local function door(b: any, room: any, style: string?): BasePart
	local color = b.accent
	local cf = room:cf(0, (OH + 1) / 2, room.D + T / 2)
	local slab = style == "slab"
	local d = b:solid(V3(OW + 2, OH + 1, if slab then 3 else 1.6), cf, if slab then rgb(52, 50, 56) else color, if slab then M.Slate else M.Neon, { transparency = if slab then 0 else 0.4, name = "Door" })
	d:SetAttribute("Door", true)
	local into = b.into
	b.into = d
	if slab then
		-- a slab of stone with the seal burning in it
		for side = -1, 1, 2 do
			b:deco(V3(5, 5, 0.3), cf * CFrame.new(0, 1, side * 1.6) * CFrame.Angles(0, 0, math.rad(45)), color, M.Neon, { name = "Seal" })
			b:deco(V3(OW - 2, 0.5, 0.3), cf * CFrame.new(0, -3.4, side * 1.6), color, M.Neon, { name = "Seal" })
		end
	else
		for k = -2, 2 do
			b:deco(V3(1, OH + 1, 2.2), cf * CFrame.new(k * 4.2, 0, 0), rgb(26, 26, 30), M.Metal, { name = "Bar" })
		end
		b:deco(V3(OW + 2, 1, 2.4), cf * CFrame.new(0, 2.5, 0), rgb(26, 26, 30), M.Metal, { name = "Bar" })
	end
	b:light(d, color, 30, 1.4)
	b.into = into
	return d
end

-- where the Hunters come in: the way back behind them, sealed, and a mark on the floor
local function entryDressing(b: any, room: any, S: any)
	local trim = S.trim or S.wall[1]:Lerp(BLACK, 0.35)
	local color, mat = trim[1] or trim, trim[2] or S.wall[2]
	for side = -1, 1, 2 do
		b:solid(V3(3, OH + 3, 2), room:cf(side * (OW / 2 + 1.5), (OH + 3) / 2, 1), color, mat, { name = "EntryFrame" })
	end
	b:solid(V3(OW + 6, 3, 2), room:cf(0, OH + 1.5, 1), color, mat, { name = "EntryFrame" })
	b:deco(V3(OW, OH, 0.4), room:cf(0, OH / 2, 0.25), rgb(8, 8, 12), M.SmoothPlastic, { name = "EntryDark" })
	b:disc(room:at(0, 0, 7), 12, b.accent, M.Neon, 0.55)
end

-- lamps overhead, on an even grid (a ceiling hangs its own kind; a sky's are unseen)
local function overhead(b: any, room: any, S: any, hang: ((any, any, Vector3) -> BasePart)?)
	local nx = math.max(2, math.floor(room.W / 42 + 0.5))
	local nz = math.max(2, math.floor(room.D / 42 + 0.5))
	local y = math.min(room.H - 5, math.max(22, (room.tall or 0) + 4))
	for i = 1, nx do
		for j = 1, nz do
			local at = room:at((i - 0.5) / nx * room.W - room.W / 2, y, (j - 0.5) / nz * room.D)
			local holder
			if S.sky or not hang then
				holder = b:deco(V3(1, 1, 1), CFrame.new(at.X, room.floorY + room.H - 2, at.Z), WHITE, M.SmoothPlastic, { transparency = 1, name = "SkyLight" })
			else
				holder = hang(b, room, at)
			end
			b:light(holder, S.light:Lerp(WHITE, 0.4), 60, S.bright or 2.6)
		end
	end
end

-- where monsters can be put: a loose grid well inside the walls, away from the way in
local function spawnsFor(room: any, rand: any): { Vector3 }
	local W, D = room.W, room.D
	local x0, x1 = -(W / 2 - INSET), W / 2 - INSET
	local z0, z1 = (if room.index == 1 then 48 else INSET + 4), D - INSET
	local cols = if room.kind == "break" then 3 else 4
	local rows = if room.kind == "break" then 5 else 4
	local out = {}
	for j = 1, rows do
		for i = 1, cols do
			local cw, ch = (x1 - x0) / cols, (z1 - z0) / rows
			local x = x0 + (i - 0.5) * cw + rand(-1, 1) * math.min(4, cw * 0.22)
			local z = z0 + (j - 0.5) * ch + rand(-1, 1) * math.min(4, ch * 0.22)
			local p = room:at(x, 0, z)
			if not room.bossSpot or (p - room.bossSpot).Magnitude >= 16 then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- ── the places ──────────────────────────────────────────────────────────────
-- A theme: names, the shell's colours, what lights it, and dress(b, room): everything along its
-- walls and overhead. boss(b, room): what stands at the far end of its boss room.
local THEMES: { [string]: any } = {}

-- a boss room's own mark: a ring of the Gate's light on the floor where the boss stands
local function bossRing(b: any, room: any, diameter: number?)
	local at = room.bossSpot
	local d = diameter or 40
	b:disc(at, d, b.accent, M.Neon, 0.35)
	b:disc(at + V3(0, 0.03, 0), d - 2.4, room.S.floor[1]:Lerp(BLACK, 0.25), room.S.floor[2], 0)
end

-- CAVERN: limestone, stalactites, crystal growing out of every wall
THEMES.cavern = {
	names = { halls = { "The Lower Galleries", "The Dripping Hall", "The Crystal Vein", "The Long Dark" }, boss = "The Warren's Heart", ["break"] = "The Hollow" },
	floor = { rgb(78, 72, 68), M.Slate },
	wall = { rgb(58, 54, 56), M.Slate },
	roof = { rgb(40, 38, 44), M.Slate },
	light = rgb(120, 214, 255),
	dress = function(b: any, room: any)
		local r = b.rand
		local S = room.S
		local rock, dark = rgb(70, 66, 66), rgb(44, 42, 48)
		local glow = S.light
		-- the walls are rock, not masonry: masses of it down both sides and across the ends
		b:allWalls(room, 15, function(base, i, _n, side)
			local tall = side == "left" or side == "right"
			b:mass(base, r(10, 15), if tall then r(12, room.H * 0.8) else r(8, 18), r(5, 8.5), rock:Lerp(dark, r()), M.Slate)
			if (i + room.index) % 3 == 0 then
				b:crystals((base * CFrame.new(r(-4, 4), r(0, 2), -r(6, 8.5))).Position, r(5, 9), glow, 34, true)
			end
		end)
		-- veins of crystal in the rock above them
		b:sides(room, 26, function(base)
			local len = r(12, 22)
			b:deco(V3(len, 0.7, 0.5), base * CFrame.new(r(-4, 4), r(18, room.H - 6), -0.4) * CFrame.Angles(0, 0, r(-0.5, 0.5)), glow, M.Neon, { name = "Vein" })
		end)
		-- stalactites, well over anyone's head
		for _ = 1, 9 do
			local len = r(6, 14)
			local w = r(2.4, 4.6)
			b:deco(V3(w, len, w), room:cf(r(-room.W / 2 + 6, room.W / 2 - 6), room.H - len / 2 + 0.5, r(6, room.D - 6)) * CFrame.Angles(r(-0.08, 0.08), r(0, 1.5), r(-0.08, 0.08)), dark:Lerp(rock, r()), M.Slate, { name = "Stalactite" })
		end
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a growth of crystal in the roof
		local top = room.floorY + room.H
		b:deco(V3(7, 3, 7), CFrame.new(at.X, top - 1, at.Z) * CFrame.Angles(0, b.rand(0, 1.5), 0), rgb(44, 42, 48), M.Slate, { name = "RoofRock" })
		return b:deco(V3(2.2, 7, 2.2), CFrame.new(at.X, top - 5.5, at.Z) * CFrame.Angles(b.rand(-0.15, 0.15), 0, b.rand(-0.15, 0.15)), room.S.light:Lerp(WHITE, 0.2), M.Neon, { name = "RoofCrystal" })
	end,
	boss = function(b: any, room: any)
		-- the heart of it: a fan of great crystals against the far wall
		local r = b.rand
		for k = -3, 3 do
			local h = (room.H - 6) * (1 - math.abs(k) * 0.17) + r(-2, 2)
			local base = room:cf(k * 4.6, 0, room.D - 4.5)
			b:solid(V3(3.6, h, 3.6), base * CFrame.Angles(0, 0.78, 0) * CFrame.Angles(0, 0, -k * 0.07) * CFrame.new(0, h / 2 - 1, 0), room.S.light:Lerp(if k % 2 == 0 then WHITE else b.accent, 0.25), M.Neon, { transparency = 0.1, name = "GreatCrystal" })
		end
		local heart = b:deco(V3(1, 1, 1), room:cf(0, 12, room.D - 12), WHITE, M.SmoothPlastic, { transparency = 1, name = "HeartLight" })
		b:light(heart, room.S.light, 56, 1.8)
		bossRing(b, room)
	end,
}

-- CRYPT: vaults on square piers, stone coffins down the walls, candles, a cold light
THEMES.crypt = {
	names = { halls = { "The Ossuary", "The Hall of Lids", "The Long Vault", "The Quiet Rows" }, boss = "The Captain's Tomb", ["break"] = "The Open Vault" },
	floor = { rgb(70, 74, 86), M.Cobblestone },
	wall = { rgb(96, 100, 112), M.Brick },
	roof = { rgb(52, 54, 64), M.Slate },
	trim = { rgb(60, 62, 72), M.Slate },
	light = rgb(140, 226, 206),
	door = "slab",
	dress = function(b: any, room: any)
		local r = b.rand
		local stone, pale = rgb(84, 88, 100), rgb(170, 172, 164)
		local candle = rgb(255, 196, 120)
		-- piers down both sides, a rib across the vault between each pair
		b:along(room, "left", 19, function(base, i)
			b:solid(V3(6, room.H, 4.5), base * CFrame.new(0, room.H / 2, -2.25), stone, M.Slate, { name = "Pier" })
			local z = (room.zNear - base.Position.Z)
			b:deco(V3(room.W, 3, 3.4), room:cf(0, room.H - 1.5, z), stone:Lerp(BLACK, 0.2), M.Slate, { name = "Rib" })
			b:solid(V3(6, room.H, 4.5), room:cf(room.W / 2 - 2.25, room.H / 2, z) * CFrame.Angles(0, math.rad(90), 0), stone, M.Slate, { name = "Pier" })
			local _ = i
		end)
		-- between the piers: a coffin, a niche in the wall, bones
		b:sides(room, 19, function(base, i, n)
			local off = base * CFrame.new(room.D / n / 2, 0, 0)
			if (off.Position.Z < room.zNear - 4) and (off.Position.Z > room.zNear - room.D + 4) then
				local kind = (i + room.index) % 3
				if kind == 0 then
					b:solid(V3(11, 3.2, 5), off * CFrame.new(0, 1.6, -4.5), stone:Lerp(BLACK, 0.15), M.Slate, { name = "Coffin" })
					b:solid(V3(11.6, 0.9, 5.6), off * CFrame.new(r(-0.6, 0.6), 3.6, -4.5) * CFrame.Angles(0, r(-0.08, 0.08), 0), pale:Lerp(stone, 0.5), M.Slate, { shadow = false, name = "Coffin" })
					b:glow((off * CFrame.new(r(-3, 3), 4.8, -4.5)).Position, 0.7, candle, 22, 1.1)
				elseif kind == 1 then
					b:deco(V3(8, 13, 0.5), off * CFrame.new(0, 8.5, -0.3), rgb(22, 24, 30), M.Slate, { name = "Niche" })
					b:deco(V3(2.6, 2.6, 2.6), off * CFrame.new(0, 4.2, -1.4), pale, M.SmoothPlastic, { shape = Enum.PartType.Ball, name = "Skull" })
					b:glow((off * CFrame.new(0, 9, -1)).Position, 0.9, room.S.light, 26, 1.2)
				else
					for k = 1, 3 do
						b:deco(V3(2.4, 2.4, 2.4) * r(0.7, 1.2), off * CFrame.new(r(-3, 3), 0.9, -r(1.5, 5)), pale:Lerp(stone, r(0, 0.4)), M.SmoothPlastic, { shape = Enum.PartType.Ball, name = "Bones" })
						local _ = k
					end
				end
			end
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- an iron ring of candles on a chain
		local top = room.floorY + room.H
		b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(30, 30, 34), M.Metal, { name = "Chain" })
		b:deco(V3(0.8, 9, 9), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(30, 30, 34), M.Metal, { shape = Enum.PartType.Cylinder, name = "CandleRing" })
		return b:deco(V3(0.9, 6.4, 6.4), CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), room.S.light:Lerp(WHITE, 0.3), M.Neon, { shape = Enum.PartType.Cylinder, transparency = 0.15, name = "CandleRing" })
	end,
	boss = function(b: any, room: any)
		local stone, pale = rgb(70, 74, 86), rgb(176, 178, 170)
		-- the great tomb against the far wall, two watchers of stone, a round window of cold light
		b:solid(V3(22, 5, 9), room:cf(0, 2.5, room.D - 5), stone:Lerp(BLACK, 0.2), M.Slate, { name = "Tomb" })
		b:solid(V3(18, 3, 6.5), room:cf(0, 6.5, room.D - 5), pale:Lerp(stone, 0.4), M.Slate, { name = "Tomb" })
		for side = -1, 1, 2 do
			b:solid(V3(7, 4, 7), room:cf(side * 22, 2, room.D - 5), stone, M.Slate, { name = "Watcher" })
			b:solid(V3(5, 17, 4.4), room:cf(side * 22, 12.5, room.D - 5), pale:Lerp(stone, 0.55), M.Slate, { name = "Watcher" })
			b:deco(V3(3.6, 3.6, 3.6), room:cf(side * 22, 22.6, room.D - 5.4), pale:Lerp(stone, 0.4), M.Slate, { shape = Enum.PartType.Ball, shadow = true, name = "Watcher" })
		end
		local y = math.min(room.H - 9, 26)
		b:deco(V3(0.6, 15, 15), room:cf(0, y, room.D - 0.4) * CFrame.Angles(0, math.rad(90), 0), room.S.light, M.Neon, { shape = Enum.PartType.Cylinder, name = "Window" })
		local glass = b:deco(V3(0.8, 11, 11), room:cf(0, y, room.D - 0.6) * CFrame.Angles(0, math.rad(90), 0), b.accent, M.Neon, { shape = Enum.PartType.Cylinder, transparency = 0.2, name = "Window" })
		b:light(glass, room.S.light, 60, 1.8)
		bossRing(b, room)
	end,
}

-- ── which place ─────────────────────────────────────────────────────────────
-- (a theme of the scene table that has no dungeon of its own yet stands in one that has)
local STAND_IN = { mine = "cavern", nest = "cavern", fort = "crypt", ruin = "crypt", grove = "cavern", ice = "cavern", forge = "crypt", hive = "cavern", throne = "crypt", snowfield = "cavern", ridge = "cavern", lair = "cavern", street = "crypt" }
local function known(id: any): string
	if type(id) == "string" then
		if THEMES[id] then
			return id
		end
		local s = STAND_IN[id]
		if s and THEMES[s] then
			return s
		end
	end
	return "cavern"
end

local BY_RANK = { "cavern", "nest", "fort", "ice", "forge", "throne" }
function DungeonBuilder.themeFor(info: any): string
	info = info or {}
	if info.kind == "break" then
		return known("street")
	end
	local scene = BossScenes and type(info.boss) == "string" and BossScenes.bosses and BossScenes.bosses[info.boss]
	if scene and scene.theme then
		return known(scene.theme)
	end
	local fam = BossScenes and type(info.family) == "string" and BossScenes.familyTheme and BossScenes.familyTheme[info.family]
	if fam then
		return known(fam)
	end
	if info.kind == "red" then
		return known("snowfield")
	elseif info.kind == "double" then
		return known("ruin")
	end
	return known(BY_RANK[math.clamp(math.floor(tonumber(info.rank) or 1), 1, 6)])
end

local function themeList(): { string }
	local out = {}
	for id in THEMES do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end
DungeonBuilder.themes = themeList()

-- ── build ───────────────────────────────────────────────────────────────────
-- how big a room is: halls about 90 by 110, a break's street 80 by 160, a boss room 130 square
-- or more; each a little bigger with rank, no two in a row the same shape
local function roomSize(kind: string, rank: number, rand: any, i: number, tall: number?): (number, number, number)
	if kind == "boss" then
		local w = 130 + rank * 2 + math.floor(rand(0, 9))
		local d = 132 + rank * 2 + math.floor(rand(0, 9))
		return w, d, math.clamp(math.floor((tall or 14) + 14), 40, 50)
	elseif kind == "break" then
		return 80, 156 + rank * 2 + math.floor(rand(0, 8)), 40
	end
	-- (one hall is wide, the next long)
	local wide = (i % 2) == 1
	local w = (if wide then 96 else 86) + rank * 2 + math.floor(rand(0, 7))
	local d = (if wide then 104 else 118) + rank * 2 + math.floor(rand(0, 9))
	return w, d, 35 + math.floor(rand(0, 6))
end

function DungeonBuilder.build(spec: any): any
	assert(type(spec) == "table", "DungeonBuilder.build: a spec")
	local id = known(spec.theme)
	local S0 = THEMES[id]
	local rank = math.clamp(math.floor(tonumber(spec.rank) or 1), 1, 6)
	local seed = tonumber(spec.seed) or 1
	local origin: Vector3 = spec.origin or V3(0, 0, 0)
	local stages = spec.stages
	if type(stages) ~= "table" or #stages == 0 then
		stages = { { kind = "halls" }, { kind = "boss" } }
	end
	local rand = stream(seed * 131 + rank * 7 + #id)

	-- a Red Gate burns red, whatever its rank
	local red = spec.red == true or spec.kind == "red"
	for _, st in stages do
		local scene = BossScenes and st.boss and BossScenes.bosses and BossScenes.bosses[st.boss]
		if scene and scene.red then
			red = true
		end
	end
	local accent = if red then RED_LIGHT else RANK_LIGHT[rank]

	local model = Instance.new("Model")
	model.Name = "Dungeon_" .. id
	model:SetAttribute("Theme", id)
	model:SetAttribute("Rank", rank)
	local b = setmetatable({ rand = rand, count = 0, lights = 0, accent = accent, red = red, rank = rank, theme = id, into = model }, Builder)

	-- the rooms, down -Z from the entry (which stands 22 studs inside the first)
	local rooms = {}
	local zNear = origin.Z + 22
	for i, st in stages do
		local kind = if st.kind == "boss" or st.kind == "break" then st.kind else "halls"
		local scene = BossScenes and st.boss and BossScenes.bosses and BossScenes.bosses[st.boss]
		local tall = scene and ((scene.tall or 14) + (scene.hover or 0)) or nil
		local W, D, H = roomSize(kind, rank, rand, i, tall)
		local room = setmetatable({
			index = i, kind = kind, W = W, D = D, H = H, cx = origin.X, floorY = origin.Y, zNear = zNear, tall = if kind == "boss" then (tall or 14) else nil,
			boss = st.boss, scene = scene, S = S0, last = i == #stages,
		}, Room)
		if kind == "boss" then
			room.bossSpot = room:at(0, 0, D * 0.7)
		end
		rooms[i] = room
		zNear -= D + T
	end

	local layoutRooms = {}
	for i, room in rooms do
		local holder = Instance.new("Model")
		holder.Name = "Room" .. tostring(i)
		holder:SetAttribute("Kind", room.kind)
		b.into = holder
		local S = room.S
		shell(b, room, S, rooms[i + 1])
		if i == 1 then
			entryDressing(b, room, S)
		end
		local doorPart = nil
		if rooms[i + 1] then
			doorPart = door(b, room, S.door)
		end
		overhead(b, room, S, S.hang)
		S.dress(b, room)
		if room.kind == "boss" and S.boss then
			S.boss(b, room)
		end
		holder.Parent = model
		local names = S.names or {}
		local name
		if room.kind == "boss" then
			name = names.boss or "The Boss Room"
		elseif room.kind == "break" then
			name = names["break"] or "The Street"
		else
			local list = names.halls or { "The Halls" }
			name = list[(i - 1 + math.floor(seed)) % #list + 1]
		end
		holder:SetAttribute("RoomName", name)
		table.insert(layoutRooms, {
			index = i,
			kind = room.kind,
			center = room:at(0, 0, room.D / 2),
			size = Vector2.new(room.W, room.D),
			floorY = room.floorY,
			height = room.H,
			spawns = spawnsFor(room, rand),
			bossSpot = room.bossSpot,
			door = doorPart,
			name = name,
		})
	end
	if S0.sky and S0.skybox then
		local holder = Instance.new("Model")
		holder.Name = "Sky"
		b.into = holder
		S0.skybox(b, rooms)
		holder.Parent = model
	end

	local first = rooms[1]
	local entryAt = first:at(0, 3, 22)
	local layout = {
		model = model,
		entry = CFrame.new(entryAt), -- (looking down -Z, into the room)
		exit = first:at(0, 0, 7),
		rooms = layoutRooms,
		parts = b.count,
		lights = b.lights,
		theme = id,
		red = red,
	}
	if spec.parent then
		model.Parent = spec.parent
	end
	return layout
end

return DungeonBuilder
