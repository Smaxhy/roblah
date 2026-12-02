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

local DungeonBuilder = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

DungeonBuilder.OPENING_WIDTH = 20
DungeonBuilder.OPENING_HEIGHT = 16
local OW, OH = DungeonBuilder.OPENING_WIDTH, DungeonBuilder.OPENING_HEIGHT
local WT = 6 -- the side walls' thickness
local T = 8 -- the wall between two rooms, and at both ends
local GAIN = 1.3 -- how much lighter than written everything unlit is made
local BAND = 10 -- how far from a wall anything may stand
local INSET = 18 -- how far from a wall a monster may be put
DungeonBuilder.BAND = BAND

-- the pack's own table of bosses (their rooms, how tall they stand); a pack without one still builds
local BossScenes: any = nil
pcall(function()
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
	BossScenes = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BossScenes"))
end)

-- the world kit (Hunter/WorldKit): Blender meshes over the parts, now or when the kit arrives
local WorldKit: any = nil
pcall(function()
	WorldKit = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldKit"))
end)

local RANK_LIGHT ={ rgb(170, 180, 205), rgb(96, 214, 136), rgb(92, 164, 255), rgb(172, 116, 255), rgb(255, 152, 64), rgb(255, 84, 72) }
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

local function dark(c: Color3, k: number): Color3
	return c:Lerp(BLACK, k)
end
local function pale(c: Color3, k: number): Color3
	return c:Lerp(WHITE, k)
end

-- ── the world kit's roles (Hunter/WorldKit lays a Blender mesh over each part that has one) ──
-- By a part's name, unless the builder asks for one (o.role; false for none). A role on a
-- cylinder or a post is modelled along the part's own X, the way Roblox draws a cylinder. A part
-- with o.cover is drawn by the mesh of a role around it (a brazier's bowl, an arch's jambs).
local ROLE_BY_NAME: { [string]: string } = {
	RoofRock = "rock_mass", Crystal = "crystal_shard", RoofCrystal = "crystal_shard", GreatCrystal = "crystal_shard", Seam = "crystal_shard",
	Stalactite = "stalactite", Crate = "crate", EggSac = "egg_sac", GlowSac = "egg_sac", Strand = "rope_strand", Cocoon = "cocoon",
	Log = "palisade_log", Torch = "torch_sconce", Truss = "timber_beam", Barrel = "barrel", Rack = "weapon_rack", Shield = "shield_round",
	Chain = "chain", Tusk = "tusk", Pier = "pier_stone", Niche = "niche", Skull = "skull", Bones = "bone_pile", Moss = "moss_hang",
	Relief = "relief_panel", RoofBlock = "ruin_block", GlowBloom = "glow_bloom", Trunk = "tree_giant", Canopy = "foliage_mass", Charm = "shide",
	IcePillar = "ice_pillar", Icicle = "icicle", Ingots = "ingot_stack", Pipe = "pipe", Chimney = "pipe", Grate = "bar_post", Cell = "hive_cell",
	RoofSwell = "wax_swell", Pod = "larva_pod", Stalk = "resin_stalk", ResinDrop = "resin_drop", RoyalCell = "royal_cell", Dais = "dais_step",
	SnowCap = "snow_cap", Spire = "rock_spire", Nest = "stick_bundle", GreatNest = "stick_bundle", Egg = "egg", Basalt = "basalt_column",
	Horn = "horn_rock", Pavement = "curb", Awning = "awning", Barrier = "barrier_jersey", Rubble = "rubble_chunk", Anvil = "anvil",
	Crucible = "crucible", Glowcap = "mushroom_stem",
}
local ROLE_BY_THEME: { [string]: { [string]: string } } = {
	fort = { Drum = "war_drum" }, ruin = { Drum = "column_drum" }, crypt = { Rib = "vault_rib" }, hive = { Rib = "resin_rib" },
	throne = { Window = "window_lancet" }, grove = { Rope = "shimenawa" },
}
-- each place's arch over the way through its walls (the DoorFrame and the EntryFrame)
local ARCH = {
	cavern = "arch_rock", mine = "arch_timber", nest = "arch_rock", fort = "arch_timber", crypt = "arch_stone", ruin = "arch_stone",
	grove = "arch_shrine", ice = "arch_ice", forge = "arch_stone", hive = "arch_organic", throne = "arch_stone", snowfield = "arch_ice",
	ridge = "arch_rock", lair = "arch_rock", street = "arch_steel",
}
local function roleOf(name: string, material: Enum.Material, theme: string?): string?
	if name == "Rock" then
		return if material == M.Glacier or material == M.Ice then "ice_mass" elseif material == M.Sandstone then "ruin_block" else "rock_mass"
	end
	local own = theme and ROLE_BY_THEME[theme]
	return (own and own[name]) or ROLE_BY_NAME[name]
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
	-- (a dungeon has no light but its own lamps: what they fall on is kept a shade lighter than it
	-- would be under a sun, or a lit floor would still read as black)
	p.Color = if material == M.Neon then color else Color3.new(math.min(1, color.R * GAIN), math.min(1, color.G * GAIN), math.min(1, color.B * GAIN))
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
		if o.turn then
			p:SetAttribute("WorldTurn", o.turn)
		end
		if o.cover then
			p:SetAttribute("WorldCover", true)
		end
	end
	-- what the world kit draws it as (Hunter/WorldKit): asked for, or by its name and material
	local role = if o and o.role ~= nil then o.role else roleOf(p.Name, p.Material, self.theme)
	if role then
		p:SetAttribute("WorldRole", role)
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

-- an upright post (a cylinder stood on its end); o.deco: nobody can touch it
function Builder:post(at: Vector3, height: number, diameter: number, color: Color3, material: Enum.Material?, o: any?): BasePart
	local opts = table.clone(o or {})
	opts.shape = CYL
	local fn = if opts.deco then self.deco else self.solid
	return fn(self, V3(height, diameter, diameter), CFrame.new(at + V3(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) * (opts.tilt or CFrame.new()), color, material, opts)
end

-- a flat round mark on the floor (never in anyone's way)
function Builder:disc(at: Vector3, diameter: number, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	self.flats = (self.flats or 0) + 1
	return self:deco(V3(0.1, diameter, diameter), CFrame.new(at + V3(0, 0.06 + (self.flats % 7) * 0.012, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material or M.Neon, { shape = CYL, transparency = transparency, name = "FloorMark" })
end

-- a flat mark on a room's floor: a path, a rug, a crack, a line (never in anyone's way)
function Builder:flat(room: any, x: number, z: number, sx: number, sz: number, color: Color3, material: Enum.Material?, transparency: number?, yaw: number?): BasePart
	self.flats = (self.flats or 0) + 1
	return self:deco(V3(sx, 0.1, sz), room:cf(x, 0.06 + (self.flats % 7) * 0.012, z) * CFrame.Angles(0, yaw or 0, 0), color, material or M.SmoothPlastic, { transparency = transparency, name = "FloorMark" })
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
function Builder:glow(at: Vector3, size: number, color: Color3, range: number, brightness: number?, shape: Enum.PartType?, role: string?): BasePart
	local p = self:deco(V3(size, size * (if shape then 1 else 1.3), size), CFrame.new(at), color, M.Neon, { shape = shape, name = "Light", role = role })
	self:light(p, pale(color, 0.25), range, brightness)
	return p
end

-- a faint column of light through the air (it can be walked through, and seen through)
function Builder:shaft(at: Vector3, height: number, width: number, color: Color3, lean: number?): BasePart
	return self:deco(V3(width, height, width), CFrame.new(at + V3(0, height / 2, 0)) * CFrame.Angles(lean or 0, 0, (lean or 0) * 0.6), color, M.Neon, { transparency = 0.86, name = "Shaft" })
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
function Builder:ends(room: any, every: number, fn: (CFrame, number, number, string) -> (), clear: number?)
	for _, side in { "far", "near" } do
		self:along(room, side, every, function(base, i, n)
			fn(base, i, n, side)
		end, clear)
	end
end
function Builder:allWalls(room: any, every: number, fn: (CFrame, number, number, string) -> ())
	self:sides(room, every, fn)
	self:ends(room, every, fn)
end

-- a rough mass of rock (or ice, or earth) against a wall
function Builder:mass(base: CFrame, w: number, h: number, d: number, color: Color3, material: Enum.Material, transparency: number?): BasePart
	local r = self.rand
	return self:solid(V3(w, h, d), base * CFrame.new(r(-1.5, 1.5), h / 2 - 1.5, -(d / 2) + 1) * CFrame.Angles(r(-0.09, 0.09), r(-0.22, 0.22), r(-0.08, 0.08)), color, material, { transparency = transparency, name = "Rock" })
end

-- shards of something that glows, in a cluster (three parts, one light)
function Builder:crystals(at: Vector3, size: number, color: Color3, range: number?, solid: boolean?, down: boolean?)
	local r = self.rand
	for k = 1, 3 do
		local h = size * (if k == 1 then 1 else r(0.45, 0.75))
		local w = size * (if k == 1 then 0.28 else 0.2)
		local cf = CFrame.new(at) * CFrame.Angles(if down then math.pi else 0, k * 2.1 + r(0, 0.6), 0) * CFrame.Angles(if k == 1 then r(-0.12, 0.12) else r(0.35, 0.6), 0, 0) * CFrame.new(0, h / 2 - 0.4, 0)
		local fn = if solid and k == 1 then self.solid else self.deco
		local p = fn(self, V3(w, h, w), cf, pale(color, r(0, 0.3)), M.Neon, { transparency = 0.06, name = "Crystal" })
		if k == 1 and range then
			self:light(p, color, range, 1.4)
		end
	end
end

-- a fire in an iron bowl on a stand (three parts, one light): solid
function Builder:brazier(base: CFrame, color: Color3, inset: number?, height: number?)
	local h = height or 5
	local at = (base * CFrame.new(0, 0, -(inset or 4))).Position
	self:post(at, h, 0.9, rgb(34, 32, 34), M.Metal, { name = "Brazier", role = "brazier" })
	self:solid(V3(1.2, 3.2, 3.2), CFrame.new(at + V3(0, h + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 36, 36), M.Metal, { shape = CYL, shadow = false, name = "Brazier", cover = true })
	self:glow(at + V3(0, h + 1.9, 0), 1.9, color, 38, 1.7, BALL, "flame")
end

-- a torch on the wall (two parts, one light)
function Builder:torch(base: CFrame, color: Color3, y: number?, out: number?)
	local cf = base * CFrame.new(0, y or 11, -(out or 0.9))
	self:deco(V3(0.7, 2.6, 0.7), cf * CFrame.Angles(math.rad(-20), 0, 0), rgb(40, 34, 30), M.Wood, { name = "Torch" })
	self:glow((cf * CFrame.new(0, 1.9, -0.6)).Position, 1.3, color, 36, 1.5, BALL, "flame")
end

-- cloth hung on a wall, with a mark on it
function Builder:banner(base: CFrame, width: number, length: number, color: Color3, y: number, mark: Color3?, out: number?)
	self:deco(V3(width, length, 0.3), base * CFrame.new(0, y - length / 2, -(out or 0.5)), color, M.Fabric, { name = "Banner", role = "banner_cloth" })
	if mark then
		self:deco(V3(width * 0.5, width * 0.5, 0.2), base * CFrame.new(0, y - length * 0.4, -(out or 0.5) - 0.22) * CFrame.Angles(0, 0, math.rad(45)), mark, M.Neon, { name = "Banner" })
	end
end

-- a box of something against a wall (a crate, a block of stone, an anvil's foot)
function Builder:box(base: CFrame, w: number, h: number, d: number, color: Color3, material: Enum.Material?, inset: number?, yaw: number?, name: string?, role: string?): BasePart
	return self:solid(V3(w, h, d), base * CFrame.new(0, h / 2, -(inset or (d / 2 + 0.6))) * CFrame.Angles(0, yaw or 0, 0), color, material, { name = name or "Crate", role = role })
end

-- ── the shell: floor, walls, roof, the way on ───────────────────────────────
-- S = the theme: floor / wall / roof = { color, material }, sky = true (a place under a sky)
local function trimOf(S: any): (Color3, Enum.Material)
	if S.trim then
		return S.trim[1], S.trim[2]
	end
	return dark(S.wall[1], 0.35), S.wall[2]
end

-- an arch's look in parts alone: an impost block on each jamb under the lintel, and a keystone
-- standing proud of it (three untouchable parts; the world kit's arch draws them itself). At z,
-- `depth` deep. The street (its walls are shopfronts) has none.
local function archTrim(b: any, room: any, S: any, z: number, depth: number)
	if S.sideWalls then
		return
	end
	local color, mat = trimOf(S)
	for side = -1, 1, 2 do
		b:deco(V3(4.4, 1.2, depth + 0.6), room:cf(side * (OW / 2 + 1.5), OH - 0.6, z), dark(color, 0.12), mat, { name = "Impost", cover = true, shadow = true })
	end
	b:deco(V3(3.2, 4.4, depth + 0.8), room:cf(0, OH + 1.3, z), dark(color, 0.08), mat, { name = "Keystone", cover = true, shadow = true })
end

local function shell(b: any, room: any, S: any, nextRoom: any?)
	local W, D, H = room.W, room.D, room.H
	local floor = b:solid(V3(W + WT * 2, 4, D + T), room:cf(0, -2, D / 2), S.floor[1], S.floor[2], { name = "Floor" })
	floor:SetAttribute("Floor", true)
	if S.sideWalls then
		S.sideWalls(b, room)
	else
		for side = -1, 1, 2 do
			b:solid(V3(WT, H + 2, D + T), room:cf(side * (W / 2 + WT / 2), H / 2 - 1, D / 2), S.wall[1], S.wall[2], { name = "Wall" })
		end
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
		local color, mat = trimOf(S)
		for side = -1, 1, 2 do
			b:solid(V3(3, OH + 3, T + 2), room:cf(side * (OW / 2 + 1.5), (OH + 3) / 2, D + T / 2), color, mat, { name = "DoorFrame", cover = true })
		end
		b:solid(V3(OW + 6, 3, T + 2), room:cf(0, OH + 1.5, D + T / 2), color, mat, { name = "DoorFrame", role = ARCH[b.theme] or "arch_stone" })
		archTrim(b, room, S, D + T / 2, T + 2)
	else
		b:solid(V3(W + WT * 2, H + 2, T), room:cf(0, H / 2 - 1, D + T / 2), S.wall[1], S.wall[2], { name = "Wall" })
	end
	-- a course of another stone (or of metal) round the walls of a built place: { y (from the roof
	-- when negative), height, color, material }
	for _, band in S.bands or {} do
		local y = if band[1] < 0 then H + band[1] else band[1]
		for side = -1, 1, 2 do
			b:deco(V3(0.6, band[2], D), room:cf(side * (W / 2 - 0.3), y, D / 2), band[3], band[4], { name = "Course" })
		end
		for _, z in { 0.3, D - 0.3 } do
			if y - band[2] / 2 > OH + 3.2 then
				b:deco(V3(W, band[2], 0.6), room:cf(0, y, z), band[3], band[4], { name = "Course" })
			else
				local piece = (W - OW - 8) / 2
				for side = -1, 1, 2 do
					b:deco(V3(piece, band[2], 0.6), room:cf(side * (OW / 2 + 4 + piece / 2), y, z), band[3], band[4], { name = "Course" })
				end
			end
		end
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

-- the barrier across the way on. One part to destroy (what is on it and its light are its
-- children). "bars": the Gate's light behind bars; "slab": a slab with the seal burning in it;
-- "light": a wall of the Gate's light and nothing else.
local function door(b: any, room: any, S: any): BasePart
	local color = b.accent
	local style = S.door or "bars"
	local cf = room:cf(0, (OH + 1) / 2, room.D + T / 2)
	local slab = style == "slab"
	local d = b:solid(V3(OW + 2, OH + 1, if slab then 3 else 1.6), cf, if slab then (S.doorColor or rgb(52, 50, 56)) else color, if slab then (S.doorMaterial or M.Slate) else M.Neon, { transparency = if slab then (S.doorTransparency or 0) else 0.4, name = "Door", role = if slab then "door_slab" else false })
	d:SetAttribute("Door", true)
	local into = b.into
	b.into = d
	if slab then
		for side = -1, 1, 2 do
			b:deco(V3(5, 5, 0.3), cf * CFrame.new(0, 1, side * 1.6) * CFrame.Angles(0, 0, math.rad(45)), color, M.Neon, { name = "Seal" })
			b:deco(V3(OW - 2, 0.5, 0.3), cf * CFrame.new(0, -3.4, side * 1.6), color, M.Neon, { name = "Seal" })
		end
	elseif style == "bars" then
		local bar, mat = S.doorColor or rgb(26, 26, 30), S.doorMaterial or M.Metal
		for k = -2, 2 do
			b:deco(V3(1, OH + 1, 2.2), cf * CFrame.new(k * 4.2, 0, 0), bar, mat, { name = "Bar", role = "bar_post" })
		end
		b:deco(V3(OW + 2, 1, 2.4), cf * CFrame.new(0, 2.5, 0), bar, mat, { name = "Bar", role = "bar_rail" })
	else
		b:deco(V3(OW + 2, 0.5, 2), cf * CFrame.new(0, -(OH + 1) / 2 + 0.3, 0), pale(color, 0.5), M.Neon, { name = "Seal" })
		b:deco(V3(OW + 2, 0.5, 2), cf * CFrame.new(0, (OH + 1) / 2 - 0.3, 0), pale(color, 0.5), M.Neon, { name = "Seal" })
	end
	b:light(d, color, 30, 1.4)
	b.into = into
	return d
end

-- where the Hunters come in: the way back behind them, sealed, and a mark on the floor
local function entryDressing(b: any, room: any, S: any)
	local color, mat = trimOf(S)
	for side = -1, 1, 2 do
		b:solid(V3(3, OH + 3, 2), room:cf(side * (OW / 2 + 1.5), (OH + 3) / 2, 1), color, mat, { name = "EntryFrame", cover = true })
	end
	b:solid(V3(OW + 6, 3, 2), room:cf(0, OH + 1.5, 1), color, mat, { name = "EntryFrame", role = ARCH[b.theme] or "arch_stone" })
	archTrim(b, room, S, 1, 2)
	b:deco(V3(OW, OH, 0.4), room:cf(0, OH / 2, 0.25), rgb(8, 8, 12), M.SmoothPlastic, { name = "EntryDark" })
	b:disc(room:at(0, 0, 7), 12, b.accent, M.Neon, 0.55)
end

-- lamps overhead, on an even grid (a ceiling hangs its own kind; a sky's are unseen)
local function overhead(b: any, room: any, S: any)
	local nx = math.max(2, math.floor(room.W / 42 + 0.5))
	local nz = math.max(2, math.floor(room.D / 42 + 0.5))
	local y = math.min(room.H - 5, math.max(22, (room.tall or 0) + 4))
	for i = 1, nx do
		for j = 1, nz do
			local at = room:at((i - 0.5) / nx * room.W - room.W / 2, y, (j - 0.5) / nz * room.D)
			local holder
			if S.sky or not S.hang then
				holder = b:deco(V3(1, 1, 1), CFrame.new(at.X, room.floorY + math.min(room.H - 2, 34), at.Z), WHITE, M.SmoothPlastic, { transparency = 1, name = "SkyLight" })
			else
				holder = S.hang(b, room, at)
			end
			local up = holder.CFrame.Position.Y - room.floorY
			b:light(holder, pale(S.light, 0.4), 60, (S.bright or 2.6) * math.clamp((up / 24) ^ 2, 1, 2.4))
		end
	end
end

-- where monsters can be put: a loose grid well inside the walls, away from the way in
local function spawnsFor(room: any, rand: any): { Vector3 }
	local W, D = room.W, room.D
	local x0, x1 = -(W / 2 - INSET), W / 2 - INSET
	local z0, z1 = (if room.index == 1 then 46 else INSET + 2), D - INSET
	local cols = if room.kind == "break" then 3 else 4
	local rows = math.clamp(math.floor((z1 - z0) / 13), 3, if room.kind == "break" then 6 else 4)
	local cw, ch = (x1 - x0) / cols, (z1 - z0) / rows
	local jx, jz = math.clamp((cw - 9) / 2, 0, 4), math.clamp((ch - 9) / 2, 0, 4)
	local out = {}
	for j = 1, rows do
		for i = 1, cols do
			local p = room:at(x0 + (i - 0.5) * cw + rand(-1, 1) * jx, 0, z0 + (j - 0.5) * ch + rand(-1, 1) * jz)
			if not room.bossSpot or (p - room.bossSpot).Magnitude >= 16 then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- a sky for a whole dungeon: a dark box far above and around every room, lit from within (it
-- never needs the server's own sky, and keeps the server's sun off the floor)
local function skybox(b: any, rooms: { any }, color: Color3, horizon: Color3?): (Vector3, Vector3)
	local first, last = rooms[1], rooms[#rooms]
	local zN, zF = first.zNear + T, last.zNear - last.D - T
	local half, top = 0, 0
	for _, room in rooms do
		half, top = math.max(half, room.W / 2 + WT), math.max(top, room.H)
	end
	local margin = 90
	local y0 = first.floorY
	local mid = V3(first.cx, y0 + top + 60, (zN + zF) / 2)
	local size = V3(half * 2 + margin * 2, 2, (zN - zF) + margin * 2)
	local plane = b:deco(size, CFrame.new(mid), color, M.Neon, { shadow = true, name = "Sky" })
	plane:SetAttribute("Roof", true)
	local hz = horizon or pale(color, 0.12)
	local hgt = 74
	for side = -1, 1, 2 do
		b:deco(V3(2, hgt, size.Z), CFrame.new(mid.X + side * size.X / 2, mid.Y - hgt / 2, mid.Z), hz, M.Neon, { shadow = true, name = "Sky" })
		b:deco(V3(size.X, hgt, 2), CFrame.new(mid.X, mid.Y - hgt / 2, mid.Z + side * size.Z / 2), hz, M.Neon, { shadow = true, name = "Sky" })
	end
	return mid, size
end

-- ── the places ──────────────────────────────────────────────────────────────
-- A theme: names, the shell's colours, what lights it, dress(b, room): everything along its
-- walls and overhead, hang(b, room, at): the lamp it hangs from its roof (it hands back what
-- the light sits in), boss(b, room): what stands at the far end of its boss room, sky(b,
-- rooms): its sky, for a place under one.
local THEMES: { [string]: any } = {}

-- a boss room's own mark: a ring of the Gate's light on the floor where the boss stands
local function bossRing(b: any, room: any, diameter: number?)
	local at = room.bossSpot
	local d = diameter or 40
	b:deco(V3(0.1, d, d), CFrame.new(at + V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), b.accent, M.Neon, { shape = CYL, transparency = 0.25, name = "BossRing" })
	b:deco(V3(0.1, d - 2.4, d - 2.4), CFrame.new(at + V3(0, 0.26, 0)) * CFrame.Angles(0, 0, math.rad(90)), dark(room.S.floor[1], 0.25), room.S.floor[2], { shape = CYL, name = "BossRing" })
end

-- CAVERN: limestone, stalactites, crystal growing out of every wall
THEMES.cavern = {
	names = { halls = { "The Lower Galleries", "The Dripping Hall", "The Crystal Vein", "The Long Dark" }, boss = "The Warren's Heart", ["break"] = "The Hollow" },
	floor = { rgb(84, 76, 70), M.Slate },
	wall = { rgb(60, 55, 58), M.Slate },
	roof = { rgb(40, 38, 46), M.Slate },
	light = rgb(96, 208, 255),
	dress = function(b: any, room: any)
		local r = b.rand
		local rock, deep = rgb(76, 70, 68), rgb(46, 43, 52)
		local glow = room.S.light
		-- the walls are rock, not masonry: masses of it down both sides and across the ends
		b:allWalls(room, 15, function(base, i, _n, side)
			local tall = side == "left" or side == "right"
			b:mass(base, r(10, 14), if tall then r(12, room.H * 0.8) else r(8, 18), r(5, 8), rock:Lerp(deep, r()), M.Slate)
			if (i + room.index) % 3 == 0 then
				b:crystals((base * CFrame.new(r(-4, 4), r(0, 2), -r(5, 6.5))).Position, r(6, 9), glow, 36, true)
			end
		end)
		-- veins of crystal in the rock above them
		b:sides(room, 28, function(base)
			b:deco(V3(r(12, 22), 0.8, 0.5), base * CFrame.new(r(-4, 4), r(18, room.H - 6), -0.4) * CFrame.Angles(0, 0, r(-0.5, 0.5)), glow, M.Neon, { name = "Vein" })
		end)
		-- the roof comes down at its edges, and drips stone
		for side = -1, 1, 2 do
			b:deco(V3(room.W * 0.36, 9, room.D * 0.9), room:cf(side * room.W * 0.36, room.H - 2.5, room.D / 2) * CFrame.Angles(0, 0, side * 0.16), deep, M.Slate, { name = "RoofRock" })
		end
		for _ = 1, 8 do
			local len = r(6, 13)
			local w = r(2.4, 4.6)
			b:deco(V3(w, len, w), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), room.H - len / 2 - 1, r(8, room.D - 8)) * CFrame.Angles(r(-0.08, 0.08), r(0, 1.5), r(-0.08, 0.08)), deep:Lerp(rock, r()), M.Slate, { name = "Stalactite" })
		end
		-- pools of darker stone on the floor
		for _ = 1, 3 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), r(16, 30), dark(room.S.floor[1], 0.22), M.Slate, 0)
		end
		-- and something warm growing among the crystal
		b:sides(room, 44, function(base)
			local at = (base * CFrame.new(r(-7, 7), 0, -r(8, 9.4))).Position
			local h = r(2.4, 4.4)
			b:post(at, h, 0.9, rgb(214, 200, 180), M.SmoothPlastic, { deco = true, name = "Glowcap" })
			b:glow(at + V3(0, h + 0.5, 0), 3, rgb(255, 120, 170), 30, 1.3, BALL, "mushroom_cap")
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a growth of crystal in the roof
		local top = room.floorY + room.H
		b:deco(V3(8, top - at.Y - 6, 8), CFrame.new(at.X, (top + at.Y + 6) / 2, at.Z) * CFrame.Angles(0, b.rand(0, 1.5), 0), rgb(46, 43, 52), M.Slate, { name = "RoofRock" })
		b:deco(V3(1.6, 5, 1.6), CFrame.new(at + V3(1.6, 4.4, 0.8)) * CFrame.Angles(0.5, 0, 0.3), pale(room.S.light, 0.3), M.Neon, { name = "RoofCrystal" })
		return b:deco(V3(2.4, 8, 2.4), CFrame.new(at + V3(0, 3, 0)) * CFrame.Angles(b.rand(-0.15, 0.15), 0.6, b.rand(-0.15, 0.15)), pale(room.S.light, 0.15), M.Neon, { name = "RoofCrystal" })
	end,
	boss = function(b: any, room: any)
		-- the heart of it: a fan of great crystals against the far wall
		local r = b.rand
		for k = -3, 3 do
			local h = (room.H - 6) * (1 - math.abs(k) * 0.17) + r(-2, 2)
			b:solid(V3(3.6, h, 3.6), room:cf(k * 4.6, 0, room.D - 4.5) * CFrame.Angles(0, 0.78, 0) * CFrame.Angles(0, 0, -k * 0.07) * CFrame.new(0, h / 2 - 1, 0), room.S.light:Lerp(if k % 2 == 0 then WHITE else b.accent, 0.25), M.Neon, { transparency = 0.1, name = "GreatCrystal" })
		end
		local heart = b:deco(V3(1, 1, 1), room:cf(0, 12, room.D - 12), WHITE, M.SmoothPlastic, { transparency = 1, name = "HeartLight" })
		b:light(heart, room.S.light, 56, 2.2)
		bossRing(b, room)
	end,
}

-- MINE: the kobolds' diggings: timber frames down a tunnel, rails, carts, lanterns, seams of ore
THEMES.mine = {
	names = { halls = { "The Upper Drift", "The Cart Road", "The Timbered Gallery", "The Ore Face" }, boss = "The Deep Cut", ["break"] = "The Diggings" },
	floor = { rgb(88, 68, 50), M.Ground },
	wall = { rgb(74, 58, 46), M.Rock },
	roof = { rgb(46, 36, 30), M.Rock },
	trim = { rgb(96, 64, 36), M.Wood },
	light = rgb(255, 190, 104),
	doorColor = rgb(84, 56, 32),
	doorMaterial = M.Wood,
	dress = function(b: any, room: any)
		local r = b.rand
		local wood, rock = rgb(104, 70, 40), rgb(82, 64, 50)
		local seam = rgb(90, 230, 190)
		-- timber frames: a post each side, a beam across the roof between them
		b:along(room, "left", 18, function(base)
			local z = room.zNear - base.Position.Z
			for side = -1, 1, 2 do
				b:solid(V3(2.6, room.H, 2.6), room:cf(side * (room.W / 2 - 1.8), room.H / 2, z), wood, M.Wood, { name = "Timber", role = "timber_post" })
				b:deco(V3(9, 2, 2), room:cf(side * (room.W / 2 - 5), room.H - 5, z) * CFrame.Angles(0, 0, side * 0.7), dark(wood, 0.15), M.Wood, { name = "Timber", role = "timber_beam" })
			end
			b:deco(V3(room.W, 2.6, 2.6), room:cf(0, room.H - 1.3, z), dark(wood, 0.1), M.Wood, { name = "Timber", role = "timber_beam" })
		end)
		-- the rock between the frames, ore in some of it
		b:sides(room, 18, function(base, i, n)
			local off = base * CFrame.new(room.D / n / 2, 0, 0)
			if math.abs((room.zNear - off.Position.Z) - room.D / 2) < room.D / 2 - 4 then
				b:mass(off, r(9, 12), r(8, 20), r(4, 7), rock:Lerp(BLACK, r(0, 0.25)), M.Rock)
				if (i + room.index) % 2 == 0 then
					b:crystals((off * CFrame.new(r(-3, 3), r(1, 6), -r(5, 7))).Position, r(4, 7), seam, 30, false)
				end
			end
		end)
		b:ends(room, 16, function(base, i)
			b:mass(base, r(9, 13), r(8, 16), r(4, 7), rock:Lerp(BLACK, r(0, 0.25)), M.Rock)
			if i % 2 == 0 then
				b:box(base * CFrame.new(r(-3, 3), 0, -5), 3.6, 3.6, 3.6, dark(wood, 0.1), M.WoodPlanks, 2, r(0, 0.6))
			end
		end)
		-- the cart road down the middle, and a cart by the wall
		for side = -1, 1, 2 do
			b:flat(room, side * 3, room.D / 2, 0.7, room.D - 4, rgb(60, 58, 60), M.Metal)
		end
		for k = 1, math.floor(room.D / 20) do
			b:flat(room, 0, k * 20 - 8, 9, 1.4, dark(wood, 0.3), M.Wood)
		end
		for side = -1, 1, 2 do
			local base = room:cf(side * (room.W / 2 - 5.5), 0, room.D * (if side < 0 then 0.3 else 0.68))
			b:solid(V3(5, 3.4, 8), base * CFrame.new(0, 2.5, 0), rgb(70, 62, 58), M.CorrodedMetal, { name = "Cart", role = "mine_cart" })
			b:deco(V3(4, 1.6, 7), base * CFrame.new(0, 4.6, 0), seam, M.Neon, { transparency = 0.1, name = "Cart", role = "ore_heap" })
		end
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		local top = room.floorY + room.H
		b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(30, 28, 28), M.Metal, { name = "Chain" })
		b:deco(V3(3.4, 0.6, 3.4), CFrame.new(at + V3(0, 2, 0)), rgb(40, 34, 30), M.Metal, { name = "Lantern", cover = true })
		return b:deco(V3(2.4, 3.4, 2.4), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { name = "Lantern", role = "lantern_cage" })
	end,
	boss = function(b: any, room: any)
		local r = b.rand
		local wood, seam = rgb(104, 70, 40), rgb(90, 230, 190)
		-- the ore face: a great seam up the far wall behind a scaffold
		for k = -2, 2 do
			local h = r(14, room.H - 8)
			b:solid(V3(5, h, 3), room:cf(k * 7 + r(-1, 1), h / 2, room.D - 2.5) * CFrame.Angles(0, r(-0.3, 0.3), k * 0.06), seam:Lerp(b.accent, 0.2), M.Neon, { transparency = 0.08, name = "Seam" })
		end
		for side = -1, 1, 2 do
			b:solid(V3(2, 20, 2), room:cf(side * 24, 10, room.D - 8), wood, M.Wood, { name = "Scaffold", role = "timber_post" })
			b:solid(V3(2, 20, 2), room:cf(side * 24, 10, room.D - 2), wood, M.Wood, { name = "Scaffold", role = "timber_post" })
			b:solid(V3(12, 1, 8.5), room:cf(side * 24, 20, room.D - 5), dark(wood, 0.1), M.WoodPlanks, { name = "Scaffold", role = "plank_deck" })
		end
		local heart = b:deco(V3(1, 1, 1), room:cf(0, 12, room.D - 11), WHITE, M.SmoothPlastic, { transparency = 1, name = "HeartLight" })
		b:light(heart, seam, 56, 2)
		bossRing(b, room)
	end,
}

-- NEST: the spiders' cave: sheets of web from wall to wall, egg sacs, things wrapped and hung
THEMES.nest = {
	names = { halls = { "The Outer Web", "The Larder", "The Spinning Hall", "The Egg Gallery" }, boss = "The Brood Chamber", ["break"] = "The Web" },
	floor = { rgb(58, 50, 64), M.Slate },
	wall = { rgb(46, 39, 52), M.Slate },
	roof = { rgb(28, 24, 34), M.Slate },
	light = rgb(190, 255, 120),
	doorColor = rgb(228, 232, 226),
	doorMaterial = M.Fabric,
	dress = function(b: any, room: any)
		local r = b.rand
		local rock, web = rgb(54, 46, 60), rgb(232, 236, 230)
		local sac = rgb(214, 220, 190)
		b:allWalls(room, 19, function(base, i, _n, side)
			b:mass(base, r(9, 13), r(8, if side == "left" or side == "right" then room.H * 0.7 else 16), r(4, 7), rock:Lerp(BLACK, r(0, 0.3)), M.Slate)
			-- egg sacs at the foot of the rock, one of them lit from inside
			if (i + room.index) % 2 == 0 then
				local at = base * CFrame.new(r(-5, 5), 0, -r(6.2, 7.6))
				b:solid(V3(4.4, 4.4, 4.4), at * CFrame.new(0, 1.6, 0), sac, M.SmoothPlastic, { shape = BALL, name = "EggSac" })
				b:deco(V3(3, 3, 3), at * CFrame.new(2.6, 1.1, 0.8), dark(sac, 0.15), M.SmoothPlastic, { shape = BALL, name = "EggSac" })
				b:glow((at * CFrame.new(-0.4, 2.2, -0.2)).Position, 2.2, room.S.light, 30, 1.3, BALL, "egg_sac")
			end
		end)
		-- sheets of web across the corners, floor to roof
		for sx = -1, 1, 2 do
			for sz = 0, 1 do
				local z = if sz == 0 then 4.6 else room.D - 4.6
				b:deco(V3(12.4, room.H, 0.3), room:cf(sx * (room.W / 2 - 4.6), room.H / 2, z) * CFrame.Angles(0, sx * (if sz == 0 then -1 else 1) * math.rad(45), 0), web, M.Fabric, { transparency = 0.45, name = "Web", role = "web_sheet" })
			end
		end
		-- a canopy of it overhead, strands down to the walls, and what the brood has wrapped
		for k = 1, 3 do
			local z = room.D * (k - 0.5) / 3
			b:deco(V3(room.W * r(0.5, 0.8), 0.3, room.D * 0.26), room:cf(r(-8, 8), room.H - r(7, 11), z) * CFrame.Angles(r(-0.08, 0.08), r(-0.3, 0.3), r(-0.1, 0.1)), web, M.Fabric, { transparency = 0.6, name = "Web", role = "web_canopy" })
			for side = -1, 1, 2 do
				b:deco(V3(0.35, room.W * 0.4, 0.35), room:cf(side * room.W * 0.3, room.H - 14, z + r(-6, 6)) * CFrame.Angles(0, 0, side * 1.05), web, M.Fabric, { transparency = 0.3, name = "Strand" })
			end
		end
		for _ = 1, 5 do
			local at = room:cf(r(-room.W / 2 + 12, room.W / 2 - 12), 0, r(12, room.D - 12))
			local drop = r(8, 14)
			b:deco(V3(0.3, drop, 0.3), at * CFrame.new(0, room.H - drop / 2, 0), web, M.Fabric, { name = "Strand" })
			b:deco(V3(6.5, 3, 3), at * CFrame.new(0, room.H - drop - 3, 0) * CFrame.Angles(0, 0, math.rad(90)), pale(sac, 0.2), M.Fabric, { shape = CYL, name = "Cocoon" })
		end
		for _ = 1, 3 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), r(14, 26), web, M.Fabric, 0.72)
		end
		-- what the brood caught, picked clean, by the end walls
		b:ends(room, 30, function(base)
			local at = base * CFrame.new(r(-6, 6), 0, -r(6, 7.6))
			b:deco(V3(2.4, 2.4, 2.4), at * CFrame.new(0, 1.0, 0), rgb(214, 206, 186), M.SmoothPlastic, { shape = BALL, name = "Skull" })
			b:deco(V3(2.6, 2.6, 2.6), at * CFrame.new(2.0, 0.8, 0.4), rgb(196, 188, 168), M.SmoothPlastic, { shape = BALL, name = "Bones" })
		end, 22)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		local top = room.floorY + room.H
		b:deco(V3(0.35, top - at.Y, 0.35), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(232, 236, 230), M.Fabric, { name = "Strand" })
		return b:deco(V3(4, 4, 4), CFrame.new(at), pale(room.S.light, 0.1), M.Neon, { shape = BALL, transparency = 0.15, name = "GlowSac" })
	end,
	boss = function(b: any, room: any)
		local web, sac = rgb(232, 236, 230), rgb(214, 220, 190)
		-- the great web across the far wall, and the brood's eggs heaped under it
		local c = room:cf(0, room.H * 0.5, room.D - 0.9)
		for k = 0, 5 do
			b:deco(V3(0.5, room.H * 1.1, 0.3), c * CFrame.Angles(0, 0, k * math.pi / 6), web, M.Fabric, { name = "Web" })
		end
		for k = 1, 3 do
			b:deco(V3(0.25, k * room.H * 0.3, k * room.H * 0.3), c * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, math.rad(90), 0), web, M.Fabric, { shape = CYL, transparency = 0.78, name = "Web" })
		end
		for k = -3, 3 do
			local s = 7 - math.abs(k) * 1.1
			b:solid(V3(s, s, s), room:cf(k * 5.4, s * 0.3, room.D - 4.6), if k % 2 == 0 then sac else dark(sac, 0.14), M.SmoothPlastic, { shape = BALL, name = "EggSac" })
		end
		b:glow(room:at(0, 9, room.D - 5), 3, room.S.light, 56, 2, BALL, "egg_sac")
		bossRing(b, room)
	end,
}

-- FORT: the goblins' and the orcs' timber hall: a palisade, roof trusses, banners, fire
THEMES.fort = {
	names = { halls = { "The Outer Yard", "The Barracks", "The Mess Hall", "The Armoury" }, boss = "The War Hall", ["break"] = "The Stockade" },
	floor = { rgb(98, 78, 56), M.Ground },
	wall = { rgb(104, 72, 44), M.WoodPlanks },
	roof = { rgb(50, 36, 26), M.Wood },
	trim = { rgb(58, 40, 26), M.Wood },
	light = rgb(255, 160, 80),
	doorColor = rgb(70, 46, 26),
	doorMaterial = M.Wood,
	dress = function(b: any, room: any)
		local r = b.rand
		local log, cloth = rgb(90, 60, 36), rgb(150, 36, 30)
		local fire = room.S.light
		-- the palisade: a log post every few strides, a torch on every other, a banner between
		b:allWalls(room, 17, function(base, i, _n, side)
			b:post((base * CFrame.new(0, 0, -1.4)).Position, room.H, 4.6, log:Lerp(BLACK, r(0, 0.2)), M.Wood, { name = "Log" })
			if i % 3 == 0 then
				b:torch(base * CFrame.new(0, 0, -2.8), fire, 12)
			elseif (side == "left" or side == "right") and i % 3 == 1 then
				b:banner(base * CFrame.new(7, 0, 0), 5, 12, cloth, 25, b.accent, 0.6)
			end
		end)
		-- the roof: trusses on king posts
		for k = 1, math.max(2, math.floor(room.D / 30)) do
			local z = room.D * (k - 0.5) / math.max(2, math.floor(room.D / 30))
			b:deco(V3(room.W, 2.8, 2.8), room:cf(0, room.H - 7, z), dark(log, 0.2), M.Wood, { name = "Truss" })
			for side = -1, 1, 2 do
				b:deco(V3(room.W * 0.54, 2.2, 2.2), room:cf(side * room.W * 0.25, room.H - 3.6, z) * CFrame.Angles(0, 0, side * -0.26), dark(log, 0.25), M.Wood, { name = "Truss" })
			end
		end
		-- a plank road down the middle, and what an army leaves along its walls
		b:flat(room, 0, room.D / 2, 16, room.D - 6, rgb(112, 84, 54), M.WoodPlanks)
		b:sides(room, 34, function(base, i)
			local kind = (i + room.index) % 3
			if kind == 0 then
				b:box(base * CFrame.new(-5, 0, 0), 5, 5, 5, rgb(112, 82, 50), M.WoodPlanks, 3.6, r(-0.2, 0.2))
				b:box(base * CFrame.new(-0.5, 0, 0), 3.6, 3.6, 3.6, rgb(96, 70, 44), M.WoodPlanks, 3, r(-0.4, 0.4))
			elseif kind == 1 then
				for k = 0, 1 do
					b:post((base * CFrame.new(-5 + k * 4, 0, -3.4)).Position, 4.6, 3.4, rgb(86, 58, 34), M.Wood, { name = "Barrel" })
				end
			else
				-- a rack of round shields
				b:box(base * CFrame.new(-4, 0, 0), 10, 6, 1.2, dark(log, 0.2), M.Wood, 2, 0, "Rack")
				for k = -1, 1 do
					b:deco(V3(0.5, 3.6, 3.6), base * CFrame.new(-4 + k * 3.4, 4, -2.9) * CFrame.Angles(0, math.rad(90), 0), if k == 0 then cloth else rgb(64, 70, 84), M.Metal, { shape = CYL, name = "Shield" })
				end
			end
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a fire basket on a chain
		local top = room.floorY + room.H
		b:deco(V3(1.6, 5.4, 5.4), CFrame.new(at + V3(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(36, 32, 30), M.Metal, { shape = CYL, name = "FireBasket", role = "fire_basket" })
		local flame = b:deco(V3(3.6, 3.6, 3.6), CFrame.new(at + V3(0, 1.4, 0)), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "FireBasket", role = "flame" })
		-- (its chain is the flame's own child: one fewer thing to count for the same look)
		local chain = Instance.new("Part")
		chain.Name = "Chain"
		chain.Anchored, chain.CanCollide, chain.CanQuery, chain.CanTouch, chain.CastShadow = true, false, false, false, false
		chain.Material = M.Metal
		chain.Color = rgb(30, 28, 28)
		chain.Size = V3(0.5, top - at.Y, 0.5)
		chain.CFrame = CFrame.new(at.X, (top + at.Y) / 2, at.Z)
		chain.Parent = flame
		b.count += 1
		return flame
	end,
	boss = function(b: any, room: any)
		local log, cloth, hide = rgb(90, 60, 36), rgb(150, 36, 30), rgb(120, 96, 70)
		-- the war seat: a platform of logs, a high back of timbers, tusks, standards and drums
		b:solid(V3(32, 2.4, 9), room:cf(0, 1.2, room.D - 5), dark(log, 0.15), M.WoodPlanks, { name = "WarSeat", role = "plank_deck" })
		b:solid(V3(11, 7, 5), room:cf(0, 5.9, room.D - 4), hide, M.Fabric, { name = "WarSeat", role = "hide_seat" })
		b:solid(V3(13, 24, 2.4), room:cf(0, 14, room.D - 1.6), dark(log, 0.25), M.Wood, { name = "WarSeat", role = "log_wall" })
		for side = -1, 1, 2 do
			b:deco(V3(2.2, 16, 2.2), room:cf(side * 8.5, 16, room.D - 2.4) * CFrame.Angles(0, 0, side * -0.42), rgb(226, 214, 190), M.SmoothPlastic, { name = "Tusk" })
			b:post(room:at(side * 20, 0, room.D - 3.5), 30, 1.2, dark(log, 0.2), M.Wood, { name = "Standard", role = "banner_pole" })
			b:deco(V3(7, 13, 0.3), room:cf(side * 20, 22, room.D - 4.4), cloth, M.Fabric, { name = "Standard", role = "banner_cloth" })
			b:deco(V3(3.4, 3.4, 0.25), room:cf(side * 20, 23, room.D - 4.6) * CFrame.Angles(0, 0, math.rad(45)), b.accent, M.Neon, { name = "Standard" })
			b:post(room:at(side * 29, 0, room.D - 5), 4.4, 6.4, hide, M.Fabric, { name = "Drum" })
			b:brazier(room:cf(side * 38, 0, room.D) * CFrame.Angles(0, math.pi, 0), room.S.light, 5, 6)
		end
		bossRing(b, room)
	end,
}

-- CRYPT: vaults on square piers, stone coffins down the walls, candles, a cold light
THEMES.crypt = {
	names = { halls = { "The Ossuary", "The Hall of Lids", "The Long Vault", "The Quiet Rows" }, boss = "The Captain's Tomb", ["break"] = "The Open Vault" },
	floor = { rgb(72, 76, 90), M.Cobblestone },
	wall = { rgb(98, 102, 116), M.Brick },
	roof = { rgb(50, 52, 64), M.Slate },
	trim = { rgb(58, 60, 72), M.Slate },
	bands = { { 17, 1.6, rgb(62, 64, 78), M.Slate } },
	light = rgb(130, 232, 204),
	door = "slab",
	dress = function(b: any, room: any)
		local r = b.rand
		local stone, bone = rgb(84, 88, 102), rgb(178, 180, 170)
		for side = -1, 1, 2 do
			b:brazier(room:cf(side * 21, 0, room.D) * CFrame.Angles(0, math.pi, 0), room.S.light, 5, 6)
		end
		local candle = rgb(255, 190, 110)
		-- piers down both sides, a rib across the vault between each pair
		b:along(room, "left", 19, function(base)
			local z = room.zNear - base.Position.Z
			for side = -1, 1, 2 do
				b:solid(V3(4.5, room.H, 6), room:cf(side * (room.W / 2 - 2.25), room.H / 2, z), stone, M.Slate, { name = "Pier" })
			end
			b:deco(V3(room.W, 3, 3.4), room:cf(0, room.H - 1.5, z), dark(stone, 0.2), M.Slate, { name = "Rib" })
		end)
		-- between the piers: a coffin, a niche in the wall, bones
		b:sides(room, 19, function(base, i, n)
			local off = base * CFrame.new(room.D / n / 2, 0, 0)
			if math.abs((room.zNear - off.Position.Z) - room.D / 2) < room.D / 2 - 4 then
				local kind = (i + room.index) % 3
				if kind == 0 then
					b:solid(V3(11, 3.2, 5), off * CFrame.new(0, 1.6, -4.5), dark(stone, 0.15), M.Slate, { name = "Coffin", role = "coffin" })
					b:solid(V3(11.6, 0.9, 5.6), off * CFrame.new(r(-0.6, 0.6), 3.6, -4.5) * CFrame.Angles(0, r(-0.08, 0.08), 0), bone:Lerp(stone, 0.5), M.Slate, { shadow = false, name = "Coffin", role = "coffin_lid" })
					b:glow((off * CFrame.new(r(-3, 3), 4.8, -4.5)).Position, 0.8, candle, 26, 1.3, nil, "candle")
				elseif kind == 1 then
					b:deco(V3(8, 13, 0.5), off * CFrame.new(0, 8.5, -0.3), rgb(20, 22, 28), M.Slate, { name = "Niche" })
					b:deco(V3(2.6, 2.6, 2.6), off * CFrame.new(0, 4.2, -1.4), bone, M.SmoothPlastic, { shape = BALL, name = "Skull" })
					b:glow((off * CFrame.new(0, 9, -1)).Position, 0.9, room.S.light, 28, 1.4, nil, "candle")
				else
					for _ = 1, 3 do
						local s = r(1.8, 2.9)
						b:deco(V3(s, s, s), off * CFrame.new(r(-3, 3), 0.9, -r(1.5, 5)), bone:Lerp(stone, r(0, 0.4)), M.SmoothPlastic, { shape = BALL, name = "Bones" })
					end
				end
			end
		end)
		-- a way of worn flags down the middle
		b:flat(room, 0, room.D / 2, 14, room.D - 4, rgb(92, 96, 108), M.Slate)
		b:ends(room, 22, function(base)
			b:glow((base * CFrame.new(0, 10, -1)).Position, 1, candle, 28, 1.3, nil, "candle")
			b:deco(V3(8, 13, 0.5), base * CFrame.new(0, 9, -0.3), rgb(20, 22, 28), M.Slate, { name = "Niche" })
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- an iron ring of candles on a chain
		local top = room.floorY + room.H
		b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(30, 30, 34), M.Metal, { name = "Chain" })
		b:deco(V3(0.8, 9, 9), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(30, 30, 34), M.Metal, { shape = CYL, name = "CandleRing", role = "candle_ring" })
		return b:deco(V3(0.9, 6.4, 6.4), CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(room.S.light, 0.3), M.Neon, { shape = CYL, transparency = 0.15, name = "CandleRing", role = "flame_ring" })
	end,
	boss = function(b: any, room: any)
		local stone, bone = rgb(72, 76, 90), rgb(178, 180, 170)
		-- the great tomb against the far wall, two watchers of stone, a round window of cold light
		b:solid(V3(22, 5, 9), room:cf(0, 2.5, room.D - 5), dark(stone, 0.2), M.Slate, { name = "Tomb", role = "sarcophagus" })
		b:solid(V3(18, 3, 6.5), room:cf(0, 6.5, room.D - 5), bone:Lerp(stone, 0.4), M.Slate, { name = "Tomb", cover = true })
		for side = -1, 1, 2 do
			b:solid(V3(7, 4, 7), room:cf(side * 22, 2, room.D - 5), stone, M.Slate, { name = "Watcher", role = "plinth" })
			b:solid(V3(5, 17, 4.4), room:cf(side * 22, 12.5, room.D - 5), bone:Lerp(stone, 0.55), M.Slate, { name = "Watcher", role = "statue_guardian" })
			b:deco(V3(3.6, 3.6, 3.6), room:cf(side * 22, 22.6, room.D - 5.4), bone:Lerp(stone, 0.4), M.Slate, { shape = BALL, shadow = true, name = "Watcher", cover = true })
		end
		local y = math.min(room.H - 9, 27)
		b:deco(V3(0.6, 15, 15), room:cf(0, y, room.D - 0.4) * CFrame.Angles(0, math.rad(90), 0), room.S.light, M.Neon, { shape = CYL, name = "Window", role = "rose_window" })
		local glass = b:deco(V3(0.8, 11, 11), room:cf(0, y, room.D - 0.6) * CFrame.Angles(0, math.rad(90), 0), b.accent, M.Neon, { shape = CYL, transparency = 0.2, name = "Window", role = false })
		b:light(glass, room.S.light, 60, 2)
		bossRing(b, room)
	end,
}

-- RUIN: a drowned temple: black water over the floor, broken columns, light coming up through it
THEMES.ruin = {
	names = { halls = { "The Sunken Court", "The Drowned Stair", "The Colonnade", "The Tide Hall" }, boss = "The Altar of the Deep", ["break"] = "The Flooded Court" },
	floor = { rgb(96, 104, 98), M.Limestone },
	wall = { rgb(126, 124, 106), M.Sandstone },
	roof = { rgb(54, 62, 62), M.Slate },
	trim = { rgb(92, 92, 80), M.Sandstone },
	bands = { { -7, 3, rgb(88, 86, 72), M.Sandstone } },
	light = rgb(90, 232, 214),
	door = "slab",
	doorColor = rgb(108, 108, 94),
	doorMaterial = M.Sandstone,
	dress = function(b: any, room: any)
		local r = b.rand
		local stone, moss = rgb(140, 138, 118), rgb(66, 104, 72)
		local water = room.S.light
		-- water over everything, ankle deep (it is only seen)
		b:deco(V3(room.W, 0.12, room.D), room:cf(0, 0.28, room.D / 2), rgb(26, 70, 78), M.Glass, { transparency = 0.45, name = "Water" })
		-- columns down both sides, some standing, some broken, a drum fallen beside them
		b:sides(room, 16, function(base, i)
			local whole = (i + room.index) % 3 ~= 0
			local h = if whole then room.H else r(7, 18)
			b:post((base * CFrame.new(0, 0, -4.4)).Position, h, 5.4, stone:Lerp(BLACK, r(0, 0.18)), M.Sandstone, { name = "Column", role = if whole then "column_round" else "column_broken" })
			b:solid(V3(7.4, 1.6, 7.4), base * CFrame.new(0, 0.8, -4.4), dark(stone, 0.12), M.Sandstone, { shadow = false, name = "Column", role = "plinth" })
			if not whole then
				b:solid(V3(7, 4.6, 4.6), base * CFrame.new(r(4, 6), 2.3, -r(3.4, 5)) * CFrame.Angles(0, r(-0.4, 0.4), 0), stone:Lerp(BLACK, 0.1), M.Sandstone, { shape = CYL, name = "Drum" })
				-- something that glows has grown where the stone broke
				b:glow((base * CFrame.new(0, h + 1.2, -4.4)).Position, 2, water, 34, 1.6, BALL, "glow_bloom")
			elseif i % 2 == 0 then
				b:deco(V3(5.6, r(6, 12), 0.5), base * CFrame.new(0, room.H - 6, -7.2), moss, M.Grass, { name = "Moss" })
			end
		end)
		b:ends(room, 20, function(base)
			b:mass(base, r(10, 14), r(5, 10), r(5, 7), stone:Lerp(BLACK, r(0.05, 0.25)), M.Sandstone)
			b:deco(V3(9, 16, 0.5), base * CFrame.new(0, 17, -0.3), dark(stone, 0.35), M.Sandstone, { name = "Relief" })
		end)
		-- light coming up through the water, and down through the broken roof
		for _ = 1, 4 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0.12, r(18, room.D - 18)), r(8, 16), water, M.Neon, 0.55)
		end
		for _ = 1, 2 do
			b:shaft(room:at(r(-room.W / 4, room.W / 4), 0, r(24, room.D - 24)), room.H, r(8, 12), pale(water, 0.5), r(-0.1, 0.1))
		end
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a block of the old roof, hung with what glows down here
		local top = room.floorY + room.H
		b:deco(V3(9, top - at.Y - 4, 9), CFrame.new(at.X, (top + at.Y + 4) / 2, at.Z), rgb(54, 62, 62), M.Slate, { name = "RoofBlock" })
		b:deco(V3(1.2, 6, 1.2), CFrame.new(at + V3(2, 1, 1.6)), rgb(66, 104, 72), M.Grass, { name = "Moss" })
		return b:deco(V3(3.4, 3.4, 3.4), CFrame.new(at + V3(0, 2, 0)), pale(room.S.light, 0.15), M.Neon, { shape = BALL, name = "GlowBloom" })
	end,
	boss = function(b: any, room: any)
		local stone = rgb(140, 138, 118)
		-- the altar on its stair against the far wall, the feet of two colossi, the great seal
		b:solid(V3(42, 1.6, 10), room:cf(0, 0.8, room.D - 5), dark(stone, 0.15), M.Sandstone, { name = "Altar", role = "dais_step" })
		b:solid(V3(30, 1.6, 7), room:cf(0, 2.4, room.D - 3.5), dark(stone, 0.08), M.Sandstone, { name = "Altar", role = "dais_step" })
		b:solid(V3(12, 4.4, 4), room:cf(0, 5.4, room.D - 2.6), stone, M.Sandstone, { name = "Altar", role = "altar_block" })
		b:glow(room:at(0, 8.6, room.D - 2.6), 2.4, room.S.light, 50, 2, BALL, "glow_bloom")
		for side = -1, 1, 2 do
			b:solid(V3(9, 26, 8), room:cf(side * 30, 13, room.D - 4.6), stone:Lerp(BLACK, 0.12), M.Sandstone, { name = "Colossus", role = "colossus_leg" })
			b:solid(V3(11, 3, 9.6), room:cf(side * 30, 1.5, room.D - 5), dark(stone, 0.2), M.Sandstone, { name = "Colossus", role = "plinth" })
		end
		local y = math.min(room.H - 10, 28)
		b:deco(V3(0.6, 17, 17), room:cf(0, y, room.D - 0.4) * CFrame.Angles(0, math.rad(90), 0), dark(stone, 0.3), M.Sandstone, { shape = CYL, name = "Seal" })
		b:deco(V3(0.8, 12, 12), room:cf(0, y, room.D - 0.6) * CFrame.Angles(0, math.rad(90), 0), b.accent, M.Neon, { shape = CYL, transparency = 0.15, name = "Seal" })
		bossRing(b, room)
	end,
}

-- GROVE: a shrine in a forest that has no sky: great trunks, a red gate, stone lanterns
THEMES.grove = {
	names = { halls = { "The Root Path", "The Lantern Walk", "The Hollow Wood", "The Mossed Court" }, boss = "The Shrine Clearing", ["break"] = "The Clearing" },
	floor = { rgb(48, 70, 46), M.Grass },
	wall = { rgb(20, 30, 26), M.LeafyGrass },
	roof = { rgb(16, 30, 22), M.LeafyGrass },
	trim = { rgb(176, 44, 36), M.Wood },
	light = rgb(255, 208, 130),
	door = "light",
	dress = function(b: any, room: any)
		local r = b.rand
		local bark, leaf, stone = rgb(70, 50, 36), rgb(34, 70, 44), rgb(128, 130, 124)
		-- trunks all round, as thick as a house
		b:allWalls(room, 13, function(base, i, _n, side)
			local dia = r(5, 8.5)
			b:post((base * CFrame.new(r(-1.5, 1.5), -1, -(dia / 2 + r(0, 1.6)))).Position, room.H + 1, dia, bark:Lerp(BLACK, r(0, 0.3)), M.Wood, { name = "Trunk" })
			if (side == "left" or side == "right") and (i + room.index) % 3 == 1 then
				-- a stone lantern between two of them
				local at = base * CFrame.new(6.5, 0, -8.2)
				b:solid(V3(2.2, 4.4, 2.2), at * CFrame.new(0, 2.2, 0), stone, M.Slate, { name = "Lantern", role = "stone_lantern" })
				b:glow((at * CFrame.new(0, 5.6, 0)).Position, 2, room.S.light, 34, 1.6)
				b:deco(V3(3.8, 0.8, 3.8), at * CFrame.new(0, 7.2, 0), dark(stone, 0.2), M.Slate, { name = "Lantern", cover = true })
			end
		end)
		-- the canopy: masses of leaf under the dark, light coming down between them
		for k = 1, 6 do
			local s = r(22, 38)
			b:deco(V3(s, r(5, 9), s * r(0.7, 1.1)), room:cf(r(-room.W / 2 + 10, room.W / 2 - 10), room.H - r(2, 6), room.D * (k - 0.5) / 6) * CFrame.Angles(r(-0.1, 0.1), r(0, 1.5), r(-0.1, 0.1)), leaf:Lerp(BLACK, r(0.1, 0.5)), M.LeafyGrass, { name = "Canopy" })
		end
		for _ = 1, 3 do
			b:shaft(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), room.H, r(6, 10), rgb(190, 240, 200), r(-0.12, 0.12))
		end
		-- the shrine's path of stone, and its rope from trunk to trunk
		for k = 1, math.floor(room.D / 11) do
			b:flat(room, r(-1.5, 1.5), k * 11 - 4, r(7, 9), r(5.5, 7), rgb(92, 98, 90):Lerp(rgb(58, 84, 58), r(0, 0.5)), M.Slate, 0, r(-0.12, 0.12))
		end
		for side = -1, 1, 2 do
			b:deco(V3(0.5, 0.5, room.D - 16), room:cf(side * (room.W / 2 - 4.5), 11, room.D / 2), rgb(214, 200, 160), M.Fabric, { name = "Rope" })
			for k = 1, 3 do
				b:deco(V3(0.2, 2.4, 1.6), room:cf(side * (room.W / 2 - 4.5), 9.6, room.D * k / 4), rgb(240, 240, 232), M.SmoothPlastic, { name = "Charm" })
			end
		end
		-- glowcaps at the roots of the trunks
		b:sides(room, 48, function(base)
			local at = (base * CFrame.new(r(-6, 6), 0, -r(7, 8.4))).Position
			local h = r(1.6, 2.8)
			b:post(at, h, 0.6, rgb(220, 206, 186), M.SmoothPlastic, { deco = true, name = "Glowcap" })
			b:deco(V3(2.2, 2.2, 2.2), CFrame.new(at + V3(0, h + 0.3, 0)), rgb(255, 170, 110), M.Neon, { shape = BALL, name = "Cap", role = "mushroom_cap" })
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a paper lantern on a line from the canopy
		local top = room.floorY + room.H
		b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(214, 200, 160), M.Fabric, { name = "Rope", role = "rope_strand" })
		b:deco(V3(3.2, 0.6, 3.2), CFrame.new(at + V3(0, 2.4, 0)), rgb(60, 30, 26), M.Wood, { name = "PaperLantern", cover = true })
		return b:deco(V3(4.4, 3, 3), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 150, 90), M.Neon, { shape = CYL, transparency = 0.1, name = "PaperLantern", role = "paper_lantern" })
	end,
	boss = function(b: any, room: any)
		local red, wood, stone = rgb(176, 44, 36), rgb(60, 40, 30), rgb(128, 130, 124)
		-- the shrine itself under its roof, and the great red gate in front of it
		b:solid(V3(24, 2, 9), room:cf(0, 1, room.D - 5), stone, M.Slate, { name = "Shrine", role = "dais_step" })
		b:solid(V3(14, 9, 6), room:cf(0, 6.5, room.D - 4), wood, M.Wood, { name = "Shrine", role = "shrine" })
		b:deco(V3(22, 1.4, 11), room:cf(0, 12, room.D - 5), dark(red, 0.25), M.Wood, { shadow = true, name = "Shrine", cover = true })
		b:deco(V3(16, 1.2, 8), room:cf(0, 13.6, room.D - 5), dark(red, 0.4), M.Wood, { name = "Shrine", cover = true })
		b:deco(V3(5, 5, 0.3), room:cf(0, 6.5, room.D - 7.2), b.accent, M.Neon, { transparency = 0.1, name = "Shrine" })
		for side = -1, 1, 2 do
			b:post(room:at(side * 19, 0, room.D - 8.6), 24, 2.8, red, M.Wood, { name = "ShrineGate", cover = true })
			b:glow(room:at(side * 30, 5.6, room.D - 6), 2.2, room.S.light, 40, 1.8)
			b:solid(V3(2.4, 4.4, 2.4), room:cf(side * 30, 2.2, room.D - 6), stone, M.Slate, { name = "Lantern", role = "stone_lantern" })
		end
		b:deco(V3(48, 2.2, 3.2), room:cf(0, 24.6, room.D - 8.6), red, M.Wood, { shadow = true, name = "ShrineGate", role = "torii" })
		b:deco(V3(40, 1.6, 2.4), room:cf(0, 20, room.D - 8.6), red, M.Wood, { name = "ShrineGate", cover = true })
		bossRing(b, room)
	end,
}

-- ICE: a hall cut by nothing but cold: pillars of ice, icicles, a fall frozen as it fell
THEMES.ice = {
	names = { halls = { "The Blue Gallery", "The Hall of Breath", "The Frozen Stair", "The Rime Vault" }, boss = "The Frozen Fall", ["break"] = "The Ice Field" },
	floor = { rgb(150, 188, 218), M.Glacier },
	wall = { rgb(118, 164, 204), M.Glacier },
	roof = { rgb(74, 112, 156), M.Glacier },
	trim = { rgb(206, 230, 246), M.Ice },
	light = rgb(150, 220, 255),
	door = "slab",
	doorColor = rgb(190, 224, 246),
	doorMaterial = M.Ice,
	doorTransparency = 0.25,
	dress = function(b: any, room: any)
		local r = b.rand
		local ice, deep = rgb(170, 212, 240), rgb(84, 130, 180)
		-- pillars of clear ice down the sides, leaning as they froze; masses of it between
		b:sides(room, 17, function(base, i)
			if (i + room.index) % 2 == 0 then
				local h = r(room.H * 0.6, room.H)
				local w = r(4.6, 6.2)
				b:solid(V3(w, h, w), base * CFrame.new(0, h / 2 - 1, -4.6) * CFrame.Angles(r(-0.07, 0.07), 0.78, r(-0.07, 0.07)), pale(ice, r(0, 0.3)), M.Ice, { transparency = 0.22, name = "IcePillar" })
				b:glow((base * CFrame.new(0, r(4, 9), -4.6)).Position, 1.4, room.S.light, 30, 1.4, BALL)
			else
				b:mass(base, r(10, 14), r(9, 22), r(5, 8), ice:Lerp(deep, r(0.2, 0.7)), M.Glacier)
			end
		end)
		b:ends(room, 16, function(base, i)
			b:mass(base, r(10, 14), r(8, 18), r(5, 8), ice:Lerp(deep, r(0.2, 0.7)), M.Glacier)
			if i % 2 == 0 then
				b:crystals((base * CFrame.new(r(-3, 3), 0, -r(5.5, 7))).Position, r(5, 8), pale(room.S.light, 0.3), 30, true)
			end
		end)
		-- icicles from the roof, snow blown in drifts, cold lying on the floor
		for _ = 1, 12 do
			local len = r(5, 12)
			b:deco(V3(1.8, len, 1.8), room:cf(r(-room.W / 2 + 6, room.W / 2 - 6), room.H - len / 2, r(6, room.D - 6)) * CFrame.Angles(r(-0.05, 0.05), 0.78, r(-0.05, 0.05)), pale(ice, 0.3), M.Ice, { transparency = 0.15, name = "Icicle" })
		end
		for _ = 1, 4 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 28), rgb(232, 240, 248), M.Snow, 0)
		end
		b:deco(V3(room.W, 0.1, room.D), room:cf(0, 0.34, room.D / 2), WHITE, M.Neon, { transparency = 0.93, name = "Frost" })
		-- frost grown in clusters at the foot of the walls
		b:sides(room, 46, function(base)
			b:crystals((base * CFrame.new(r(-6, 6), 0, -r(5.5, 6.5))).Position, r(4, 6), pale(room.S.light, 0.4), nil, false)
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		local top = room.floorY + room.H
		for k = -1, 1, 2 do
			b:deco(V3(2, top - at.Y - 3, 2), CFrame.new(at.X + k * 2.2, (top + at.Y + 3) / 2, at.Z + k) * CFrame.Angles(0, 0.78, 0), rgb(190, 222, 244), M.Ice, { transparency = 0.2, name = "Icicle" })
		end
		return b:deco(V3(2.6, top - at.Y, 2.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.78, 0), pale(room.S.light, 0.35), M.Neon, { transparency = 0.1, name = "Icicle" })
	end,
	boss = function(b: any, room: any)
		local r = b.rand
		local ice = rgb(170, 212, 240)
		-- the fall: sheets of ice down the far wall, light behind them, the pool frozen under it
		for k = -3, 3 do
			local h = room.H - r(0, 6)
			b:solid(V3(7.4, h, r(2, 4.5)), room:cf(k * 7, h / 2, room.D - 2.4) * CFrame.Angles(r(-0.03, 0.03), r(-0.15, 0.15), 0), pale(ice, r(0, 0.4)), M.Ice, { transparency = 0.25, name = "Fall", role = "ice_fall" })
		end
		local core = b:deco(V3(40, room.H - 6, 0.4), room:cf(0, room.H / 2, room.D - 0.4), pale(room.S.light, 0.2), M.Neon, { transparency = 0.2, name = "Fall" })
		b:light(core, room.S.light, 60, 2)
		b:disc(room:at(0, 0, room.D - 11), 30, pale(room.S.light, 0.3), M.Neon, 0.6)
		for side = -1, 1, 2 do
			local h = r(18, 26)
			b:solid(V3(6, h, 6), room:cf(side * 32, h / 2 - 1, room.D - 5) * CFrame.Angles(0, 0.78, side * 0.08), pale(ice, 0.2), M.Ice, { transparency = 0.2, name = "IcePillar" })
		end
		bossRing(b, room)
	end,
}

-- FORGE: the dwarves' deep hall: rune pillars, channels of molten metal, a furnace mouth
THEMES.forge = {
	names = { halls = { "The Ingot Road", "The Hammer Hall", "The Quench", "The Chain Gallery" }, boss = "The Great Furnace", ["break"] = "The Foundry" },
	floor = { rgb(54, 50, 54), M.Basalt },
	wall = { rgb(76, 60, 56), M.Brick },
	roof = { rgb(30, 27, 30), M.Basalt },
	trim = { rgb(136, 100, 52), M.Metal },
	bands = { { 13, 1.2, rgb(110, 80, 42), M.Metal } },
	light = rgb(255, 142, 60),
	doorColor = rgb(60, 46, 36),
	dress = function(b: any, room: any)
		local r = b.rand
		local iron, bronze = rgb(48, 46, 50), rgb(136, 100, 52)
		local molten = rgb(255, 120, 36)
		-- a channel of molten metal down each side (it runs under a grating: only its light is felt)
		for side = -1, 1, 2 do
			b:flat(room, side * (room.W / 2 - 7.6), room.D / 2, 4.4, room.D - 6, rgb(30, 26, 26), M.Basalt)
			b:flat(room, side * (room.W / 2 - 7.6), room.D / 2, 2.6, room.D - 8, molten, M.Neon)
		end
		-- rune pillars, and a dwarf's tools between them
		b:sides(room, 21, function(base, i, n)
			b:solid(V3(5, room.H, 4.6), base * CFrame.new(0, room.H / 2, -2.3), iron, M.Metal, { name = "RunePillar", role = "pillar_dwarf" })
			b:deco(V3(1.2, room.H * 0.5, 0.3), base * CFrame.new(0, room.H * 0.42, -4.75), molten, M.Neon, { name = "Rune" })
			b:deco(V3(6.2, 1.6, 5.6), base * CFrame.new(0, room.H * 0.74, -2.4), bronze, M.Metal, { name = "RunePillar", role = "capital_block" })
			local off = base * CFrame.new(room.D / n / 2, 0, 0)
			if math.abs((room.zNear - off.Position.Z) - room.D / 2) < room.D / 2 - 5 then
				local kind = (i + room.index) % 3
				if kind == 0 then
					b:box(off, 4.4, 2.6, 3.4, iron, M.Metal, 3, 0, "Anvil")
					b:solid(V3(7, 1.8, 3), off * CFrame.new(0, 3.5, -3), dark(iron, 0.2), M.Metal, { shadow = false, name = "Anvil", role = false, cover = true })
				elseif kind == 1 then
					b:box(off, 6, 3, 4, rgb(86, 62, 40), M.WoodPlanks, 3.2, r(-0.15, 0.15))
					b:deco(V3(5, 0.8, 3), off * CFrame.new(0, 3.4, -3.2), bronze, M.Foil, { name = "Ingots" })
				else
					-- a great gear on the wall
					b:deco(V3(1.2, 11, 11), off * CFrame.new(0, 14, -0.8) * CFrame.Angles(0, math.rad(90), 0), dark(bronze, 0.3), M.Metal, { shape = CYL, name = "Gear", role = "gear" })
					b:deco(V3(1.6, 4, 4), off * CFrame.new(0, 14, -0.9) * CFrame.Angles(0, math.rad(90), 0), iron, M.Metal, { shape = CYL, name = "Gear", cover = true })
				end
			end
		end)
		b:ends(room, 24, function(base)
			b:solid(V3(5, room.H, 4.6), base * CFrame.new(0, room.H / 2, -2.3), iron, M.Metal, { name = "RunePillar", role = "pillar_dwarf" })
			b:deco(V3(1.2, room.H * 0.5, 0.3), base * CFrame.new(0, room.H * 0.42, -4.75), molten, M.Neon, { name = "Rune" })
		end)
		-- chains from the roof, a pipe along each wall
		for _ = 1, 5 do
			local len = r(8, 16)
			b:deco(V3(0.7, len, 0.7), room:cf(r(-room.W / 2 + 14, room.W / 2 - 14), room.H - len / 2, r(10, room.D - 10)), iron, M.Metal, { name = "Chain" })
		end
		for side = -1, 1, 2 do
			b:deco(V3(room.D, 2.6, 2.6), room:cf(side * (room.W / 2 - 2), room.H - 8, room.D / 2) * CFrame.Angles(0, math.rad(90), 0), dark(bronze, 0.35), M.Metal, { shape = CYL, name = "Pipe" })
		end
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a crucible on chains
		local top = room.floorY + room.H
		b:deco(V3(0.6, top - at.Y, 0.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(40, 38, 42), M.Metal, { name = "Chain" })
		b:deco(V3(3.4, 7, 7), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 38, 42), M.Metal, { shape = CYL, name = "Crucible" })
		return b:deco(V3(0.5, 5.6, 5.6), CFrame.new(at + V3(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 170, 70), M.Neon, { shape = CYL, name = "Crucible", role = false })
	end,
	boss = function(b: any, room: any)
		local iron, bronze, molten = rgb(48, 46, 50), rgb(136, 100, 52), rgb(255, 120, 36)
		-- the furnace: a mouth of fire in the far wall behind a grate, its chimneys, its crucibles
		local h = math.min(room.H - 8, 26)
		local fire = b:deco(V3(26, h, 0.5), room:cf(0, h / 2, room.D - 0.4), molten, M.Neon, { name = "Furnace" })
		b:light(fire, molten, 60, 2.4)
		for side = -1, 1, 2 do
			b:solid(V3(6, h + 4, 6), room:cf(side * 16, (h + 4) / 2, room.D - 3), iron, M.Metal, { name = "Furnace", role = "pillar_dwarf" })
			b:deco(V3(room.H - h, 5, 5), room:cf(side * 16, (room.H + h) / 2 + 2, room.D - 3) * CFrame.Angles(0, 0, math.rad(90)), dark(bronze, 0.3), M.Metal, { shape = CYL, name = "Chimney" })
			b:post(room:at(side * 27, 0, room.D - 5), 6, 7, iron, M.Metal, { name = "Crucible" })
			b:deco(V3(0.4, 5.6, 5.6), room:cf(side * 27, 6, room.D - 5) * CFrame.Angles(0, 0, math.rad(90)), molten, M.Neon, { shape = CYL, name = "Crucible", role = false })
		end
		b:solid(V3(38, 5, 6.4), room:cf(0, h + 4.5, room.D - 3), bronze, M.Metal, { name = "Furnace", role = "furnace_lintel" })
		for k = -2, 2 do
			b:solid(V3(1.4, h, 1.4), room:cf(k * 4.6, h / 2, room.D - 1.6), iron, M.Metal, { shadow = false, name = "Grate" })
		end
		bossRing(b, room)
	end,
}

-- HIVE: wax and resin: walls of cells, ribs like the inside of something alive, amber light
THEMES.hive = {
	names = { halls = { "The Outer Comb", "The Nursery", "The Honey Vault", "The Soldiers' Run" }, boss = "The Royal Cell", ["break"] = "The Broken Comb" },
	floor = { rgb(124, 94, 46), M.Sand },
	wall = { rgb(156, 110, 40), M.Sandstone },
	roof = { rgb(94, 62, 24), M.Sandstone },
	trim = { rgb(78, 48, 20), M.Wood },
	light = rgb(255, 190, 80),
	door = "slab",
	doorColor = rgb(214, 150, 50),
	doorMaterial = M.Glass,
	doorTransparency = 0.3,
	dress = function(b: any, room: any)
		local r = b.rand
		local wax, resin = rgb(196, 138, 48), rgb(84, 50, 20)
		local honey = rgb(255, 176, 50)
		-- cells in the walls, in two rows: some capped, some lit with what's inside them
		b:sides(room, 11, function(base, i)
			local y = if i % 2 == 0 then 8.5 else 18
			local lit = (i + room.index) % 3 == 0
			local cell = b:deco(V3(1.4, 10, 10), base * CFrame.new(0, y, -0.5) * CFrame.Angles(0, math.rad(90), 0), if lit then honey else (if i % 4 < 2 then dark(wax, 0.3) else resin), if lit then M.Neon else M.Sandstone, { shape = CYL, name = "Cell" })
			if lit then
				b:light(cell, honey, 30, 1.3)
			end
		end)
		-- ribs of resin leaning in from both sides, meeting overhead
		b:along(room, "left", 24, function(base)
			local z = room.zNear - base.Position.Z
			for side = -1, 1, 2 do
				b:solid(V3(4.4, room.H * 0.8, 5), room:cf(side * (room.W / 2 - 4), room.H * 0.38, z) * CFrame.Angles(0, 0, side * 0.2), resin, M.Wood, { name = "Rib" })
				b:deco(V3(room.W * 0.5, 4, 4.4), room:cf(side * room.W * 0.235, room.H - 5.5, z) * CFrame.Angles(0, 0, side * -0.24), dark(resin, 0.1), M.Wood, { name = "Rib", role = "resin_beam" })
			end
		end)
		-- the roof swells; pods along the foot of the walls; honey pooled on the floor
		for k = 1, 4 do
			local s = r(16, 26)
			b:deco(V3(s, s, s), room:cf(r(-room.W / 3, room.W / 3), room.H + s * 0.22, room.D * (k - 0.5) / 4), dark(wax, r(0.25, 0.5)), M.Sandstone, { shape = BALL, name = "RoofSwell" })
		end
		b:allWalls(room, 26, function(base, i)
			local at = base * CFrame.new(r(4, 8), 0, -r(4.5, 6))
			b:solid(V3(7.5, 4, 4), at * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, r(-0.5, 0.5), 0), rgb(232, 214, 160), M.SmoothPlastic, { shape = CYL, transparency = 0.15, name = "Pod" })
			if i % 2 == 0 then
				b:glow((at * CFrame.new(0, 2, 0)).Position, 1.6, honey, 28, 1.3, BALL)
			end
			b:disc((base * CFrame.new(r(-6, 0), 0, -r(5, 7))).Position, r(6, 9), honey, M.Neon, 0.35)
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a drop of resin on its stalk, lit
		local top = room.floorY + room.H
		b:deco(V3(1.4, top - at.Y, 1.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(84, 50, 20), M.Wood, { name = "Stalk" })
		return b:deco(V3(5, 5, 5), CFrame.new(at), rgb(255, 196, 84), M.Neon, { shape = BALL, transparency = 0.1, name = "ResinDrop" })
	end,
	boss = function(b: any, room: any)
		local wax, resin, honey = rgb(196, 138, 48), rgb(84, 50, 20), rgb(255, 176, 50)
		-- the royal cell: a great dome of amber in the far wall, lit from inside, cells all round it
		local dome = b:solid(V3(20, 20, 20), room:cf(0, 9, room.D), honey, M.Neon, { shape = BALL, transparency = 0.25, name = "RoyalCell" })
		b:light(dome, honey, 60, 2.4)
		for k = 0, 6 do
			local a = math.pi * k / 6
			b:deco(V3(1.4, 8.5, 8.5), room:cf(math.cos(a) * 19, 9 + math.sin(a) * 19, room.D - 0.5) * CFrame.Angles(0, math.rad(90), 0), if k % 2 == 0 then wax else honey, if k % 2 == 0 then M.Sandstone else M.Neon, { shape = CYL, name = "Cell" })
		end
		for side = -1, 1, 2 do
			b:solid(V3(5.4, room.H * 0.9, 6), room:cf(side * 30, room.H * 0.42, room.D - 4.4) * CFrame.Angles(0, 0, side * 0.14), resin, M.Wood, { name = "Rib" })
		end
		bossRing(b, room)
	end,
}

-- THRONE: a hall at the top of a tower: black marble, pillars to the dark, a carpet to a throne
THEMES.throne = {
	names = { halls = { "The Antechamber", "The Hall of Banners", "The Long Gallery", "The Court" }, boss = "The Throne Room", ["break"] = "The Fallen Court" },
	floor = { rgb(42, 40, 52), M.Marble },
	wall = { rgb(56, 50, 68), M.Marble },
	roof = { rgb(24, 22, 32), M.Slate },
	trim = { rgb(196, 154, 70), M.Metal },
	bands = { { -8, 1.2, rgb(160, 126, 58), M.Metal } },
	light = rgb(196, 160, 255),
	door = "slab",
	doorColor = rgb(36, 32, 46),
	doorMaterial = M.Marble,
	dress = function(b: any, room: any)
		local r = b.rand
		local marble, gold = rgb(34, 32, 44), rgb(196, 154, 70)
		local cloth = dark(b.accent, 0.55)
		-- pillars down both sides to the roof, a banner and a tall light between each pair
		b:sides(room, 20, function(base, i, n)
			b:solid(V3(7, room.H, 7), base * CFrame.new(0, room.H / 2, -3.5), marble, M.Marble, { name = "Pillar", role = "pillar_marble" })
			b:solid(V3(8.6, 2.2, 8.6), base * CFrame.new(0, 1.1, -3.6), gold, M.Metal, { shadow = false, name = "Pillar", role = "plinth" })
			b:deco(V3(8.6, 1.8, 8.6), base * CFrame.new(0, room.H - 4, -3.6), gold, M.Metal, { name = "Pillar", role = "capital_block" })
			local off = base * CFrame.new(room.D / n / 2, 0, 0)
			if math.abs((room.zNear - off.Position.Z) - room.D / 2) < room.D / 2 - 5 then
				if (i + room.index) % 2 == 0 then
					b:banner(off, 6, 17, cloth, 28, b.accent, 0.5)
				else
					b:deco(V3(3, 20, 0.4), off * CFrame.new(0, 18, -0.3), pale(room.S.light, 0.2), M.Neon, { name = "Window" })
				end
			end
		end)
		b:ends(room, 26, function(base)
			b:solid(V3(7, room.H, 5), base * CFrame.new(0, room.H / 2, -2.5), marble, M.Marble, { name = "Pillar", role = "pillar_marble" })
			b:brazier(base * CFrame.new(7, 0, 0), room.S.light, 5, 6)
		end)
		-- the carpet, edged with gold
		b:flat(room, 0, room.D / 2, 15, room.D - 2, cloth, M.Fabric)
		for side = -1, 1, 2 do
			b:flat(room, side * 8, room.D / 2, 0.8, room.D - 2, gold, M.Metal)
		end
		local _ = r
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a wheel of lights on a chain
		local top = room.floorY + room.H
		b:deco(V3(0.6, top - at.Y, 0.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(196, 154, 70), M.Metal, { name = "Chain" })
		b:deco(V3(1, 11, 11), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(196, 154, 70), M.Metal, { shape = CYL, name = "Chandelier", role = "chandelier" })
		return b:deco(V3(1.2, 8, 8), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(room.S.light, 0.35), M.Neon, { shape = CYL, transparency = 0.1, name = "Chandelier", role = "flame_ring" })
	end,
	boss = function(b: any, room: any)
		local marble, gold = rgb(34, 32, 44), rgb(196, 154, 70)
		-- the throne on its stair against the far wall, a window of the Gate's light behind it
		b:solid(V3(38, 1.6, 10), room:cf(0, 0.8, room.D - 5), marble, M.Marble, { name = "Dais" })
		b:solid(V3(28, 1.6, 7), room:cf(0, 2.4, room.D - 3.5), dark(marble, 0.1), M.Marble, { name = "Dais" })
		b:solid(V3(9, 5, 5), room:cf(0, 5.7, room.D - 3), gold, M.Metal, { name = "Throne", role = "throne" })
		b:solid(V3(11, 24, 1.8), room:cf(0, 15, room.D - 1.2), marble, M.Marble, { name = "Throne", role = "throne_back" })
		b:deco(V3(7, 16, 0.3), room:cf(0, 17, room.D - 2.2), dark(b.accent, 0.3), M.Fabric, { name = "Throne" })
		for side = -1, 1, 2 do
			b:solid(V3(3, 30, 3), room:cf(side * 7.6, 15, room.D - 1.8), gold, M.Metal, { name = "Throne", role = "throne_spire" })
			b:banner(room:cf(side * 24, 0, room.D) * CFrame.Angles(0, math.pi, 0), 9, 26, dark(b.accent, 0.5), room.H - 4, b.accent, 0.6)
		end
		local glass = b:deco(V3(16, room.H - 14, 0.4), room:cf(0, room.H / 2 + 5, room.D - 0.3), b.accent, M.Neon, { transparency = 0.25, name = "Window" })
		b:light(glass, pale(b.accent, 0.3), 60, 2)
		bossRing(b, room)
	end,
}

-- SNOWFIELD: open snow under a sky that isn't ours: cliffs of ice, dead pines, lights in the sky
-- (a Red Gate's sky is red)
local function snowSky(b: any, rooms: { any })
	local red = b.red
	local mid, size = skybox(b, rooms, if red then rgb(70, 10, 16) else rgb(12, 18, 46), if red then rgb(120, 26, 30) else rgb(30, 44, 86))
	local r = b.rand
	-- the lights in the sky, and the mountains under them
	for k = 1, 3 do
		b:deco(V3(size.X * r(0.5, 0.8), 0.4, r(10, 22)), CFrame.new(mid.X + r(-30, 30), mid.Y - 6 - k * 3, mid.Z + (k - 2) * size.Z * 0.25) * CFrame.Angles(0, r(-0.25, 0.25), r(-0.06, 0.06)), if red then rgb(255, 150, 130) else rgb(110, 255, 190), M.Neon, { transparency = 0.6, name = "SkyLights" })
	end
	for side = -1, 1, 2 do
		for k = 1, 3 do
			local h = r(70, 120)
			b:deco(V3(h * 1.1, h * 1.1, 6), CFrame.new(mid.X + side * (size.X / 2 - 22), rooms[1].floorY + h * 0.2, mid.Z + (k - 2) * size.Z * 0.3) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(45)), if red then rgb(46, 22, 30) else rgb(40, 54, 84), M.Slate, { name = "Mountain" })
		end
	end
end
THEMES.snowfield = {
	names = { halls = { "The White Approach", "The Dead Pines", "The Wind Field", "The Standing Ice" }, boss = "The Jarl's Field", ["break"] = "The Snowfield" },
	floor = { rgb(214, 224, 238), M.Snow },
	wall = { rgb(116, 148, 186), M.Glacier },
	trim = { rgb(70, 92, 124), M.Slate },
	light = rgb(196, 220, 255),
	bright = 3,
	sky = true,
	skybox = snowSky,
	door = "light",
	dress = function(b: any, room: any)
		local r = b.rand
		local ice, rock, bark = rgb(150, 190, 224), rgb(74, 86, 110), rgb(52, 44, 44)
		local snow = rgb(236, 242, 250)
		-- cliffs of ice and rock all round, snow on their shoulders
		b:allWalls(room, 16, function(base, i, _n, side)
			local h = r(14, room.H * 0.9)
			local m = b:mass(base, r(11, 14), h, r(5, 8), (if i % 2 == 0 then ice else rock):Lerp(BLACK, r(0, 0.2)), if i % 2 == 0 then M.Glacier else M.Slate)
			if i % 3 == 0 then
				b:deco(V3(m.Size.X + 1, 1.6, m.Size.Z + 1), m.CFrame * CFrame.new(0, h / 2 + 0.4, 0), snow, M.Snow, { name = "SnowCap" })
			end
			-- dead pines in front of them
			if (side == "left" or side == "right") and (i + room.index) % 3 == 1 then
				local at = base * CFrame.new(7, 0, -r(5.6, 6.6))
				local th = r(18, 26)
				b:post(at.Position, th, 1.6, bark, M.Wood, { name = "Pine", role = "pine_dead" })
				b:deco(V3(8, 0.5, 0.5), at * CFrame.new(0, th * 0.62, 0) * CFrame.Angles(0, r(0, 3), 0.16), bark, M.Wood, { name = "Pine", role = "branch_bare" })
				b:deco(V3(6, 0.5, 0.5), at * CFrame.new(0, th * 0.82, 0) * CFrame.Angles(0, r(0, 3), -0.16), bark, M.Wood, { name = "Pine", role = "branch_bare" })
			end
		end)
		-- fires where someone made camp, standing ice with the Gate's light in it, drifts
		for sx = -1, 1, 2 do
			b:brazier(room:cf(sx * (room.W / 2), 0, room.D * 0.25) * CFrame.Angles(0, sx * math.pi / 2, 0), rgb(255, 170, 90), 9, 4)
			b:brazier(room:cf(sx * (room.W / 2), 0, room.D * 0.75) * CFrame.Angles(0, sx * math.pi / 2, 0), rgb(255, 170, 90), 9, 4)
			b:crystals(room:at(sx * (room.W / 2 - 5), 0, room.D * 0.5), r(7, 10), b.accent, 40, true)
		end
		for _ = 1, 5 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 30), rgb(196, 208, 226), M.Snow, 0)
		end
		-- more dead pines along the walls, shorter ones
		b:sides(room, 52, function(base)
			local at = base * CFrame.new(r(-8, 8), 0, -r(6, 7))
			local th = r(12, 18)
			b:post(at.Position, th, 1.3, rgb(52, 44, 44), M.Wood, { name = "Pine", role = "pine_dead" })
			b:deco(V3(5, 0.45, 0.45), at * CFrame.new(0, th * 0.7, 0) * CFrame.Angles(0, r(0, 3), 0.2), rgb(52, 44, 44), M.Wood, { name = "Pine", role = "branch_bare" })
		end)
	end,
	boss = function(b: any, room: any)
		local r = b.rand
		local ice = rgb(150, 190, 224)
		-- standing ice in an arc at the far end, the tallest in the middle, the Gate's light in it
		for k = -4, 4 do
			if k ~= 0 then
				local h = (room.H + 4) * (1 - math.abs(k) * 0.14) + r(-2, 2)
				b:solid(V3(5, h, 3.4), room:cf(k * 7.4, h / 2 - 1, room.D - 3.6 - math.abs(k) * 0.4) * CFrame.Angles(r(-0.05, 0.05), -k * 0.1, k * 0.03), pale(ice, r(0, 0.4)), M.Ice, { transparency = 0.2, name = "StandingIce", role = "ice_monolith" })
			end
		end
		local seal = b:deco(V3(7, room.H * 0.7, 0.5), room:cf(0, room.H * 0.4, room.D - 0.5), b.accent, M.Neon, { transparency = 0.15, name = "StandingIce" })
		b:light(seal, b.accent, 60, 2)
		for side = -1, 1, 2 do
			b:post(room:at(side * 40, 0, room.D - 6), 26, 1.2, rgb(52, 44, 44), M.Wood, { name = "Standard", role = "banner_pole" })
			b:deco(V3(6, 12, 0.3), room:cf(side * 40, 19, room.D - 6.9), dark(b.accent, 0.4), M.Fabric, { name = "Standard", role = "banner_cloth" })
		end
		bossRing(b, room, 46)
	end,
}

-- RIDGE: an eyrie on a mountain's shoulder at dusk: spires of rock, nests, cloud below the rim
local function ridgeSky(b: any, rooms: { any })
	local mid, size = skybox(b, rooms, rgb(54, 20, 44), rgb(150, 70, 70))
	local r = b.rand
	for side = -1, 1, 2 do
		for k = 1, 3 do
			b:deco(V3(8, r(8, 14), size.Z * r(0.3, 0.5)), CFrame.new(mid.X + side * (size.X / 2 - 14 - k * 6), mid.Y - 30 - k * 9, mid.Z + r(-60, 60)), rgb(226, 170, 150), M.Neon, { transparency = 0.45, name = "Cloud" })
		end
	end
end
THEMES.ridge = {
	names = { halls = { "The Goat Path", "The Wind Stair", "The Bone Ledge", "The High Shelf" }, boss = "The Eyrie", ["break"] = "The Ledge" },
	floor = { rgb(104, 88, 84), M.Slate },
	wall = { rgb(72, 60, 62), M.Rock },
	trim = { rgb(50, 42, 44), M.Rock },
	light = rgb(255, 196, 176),
	bright = 3,
	sky = true,
	skybox = ridgeSky,
	dress = function(b: any, room: any)
		local r = b.rand
		local rock, wood = rgb(86, 72, 72), rgb(74, 58, 46)
		-- spires of rock all round, taller than the walls, leaning the way the wind goes
		b:allWalls(room, 14, function(base, i, _n, side)
			local h = r(room.H * 0.6, room.H + 14)
			local w = r(7, 11)
			b:solid(V3(w, h, r(5, 7)), base * CFrame.new(r(-1.5, 1.5), h / 2 - 2, -4) * CFrame.Angles(r(-0.04, 0.1), r(-0.25, 0.25), r(0.02, 0.12)), rock:Lerp(BLACK, r(0, 0.35)), M.Slate, { name = "Spire" })
			-- a nest in the lee of some of them, an egg or two that glows
			if (side == "left" or side == "right") and (i + room.index) % 4 == 0 then
				local at = base * CFrame.new(7, 0, -7.4)
				for k = 0, 2 do
					b:solid(V3(8, 1.3, 1.3), at * CFrame.new(0, 0.7 + k * 0.5, 0) * CFrame.Angles(0, k * 1.05, 0), wood:Lerp(BLACK, k * 0.12), M.Wood, { shadow = false, name = "Nest" })
				end
				b:glow((at * CFrame.new(0, 2.6, 0)).Position, 2.4, rgb(255, 214, 170), 34, 1.6, BALL, "egg")
			end
		end)
		-- the wind's own marks: scoured stone, a dead tree bent over
		for _ = 1, 4 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 26), dark(room.S.floor[1], 0.2), M.Slate, 0)
		end
		for sx = -1, 1, 2 do
			local at = room:cf(sx * (room.W / 2 - 5.5), 0, room.D * (if sx < 0 then 0.42 else 0.62))
			b:solid(V3(1.8, 17, 1.8), at * CFrame.Angles(0, 0, sx * 0.2) * CFrame.new(0, 8, 0), wood, M.Wood, { name = "DeadTree", role = "tree_dead" })
			b:deco(V3(8, 0.7, 0.7), at * CFrame.new(sx * -3.6, 17.5, 0) * CFrame.Angles(0, 0.4, sx * 0.4), wood, M.Wood, { name = "DeadTree", role = "branch_bare" })
		end
		-- what its hunters left: the bones and skulls of their prey at the foot of the rock
		b:sides(room, 40, function(base)
			local at = base * CFrame.new(r(-6, 6), 0, -r(6, 7.6))
			b:deco(V3(2.4, 2.4, 2.4), at * CFrame.new(0, 1.0, 0), rgb(214, 206, 186), M.SmoothPlastic, { shape = BALL, name = "Skull" })
			b:solid(V3(2.8, 2.8, 2.8), at * CFrame.new(2.2, 0.9, 0.6), rgb(196, 188, 168), M.SmoothPlastic, { shape = BALL, name = "Bones" })
		end)
	end,
	boss = function(b: any, room: any)
		local wood = rgb(74, 58, 46)
		-- the great nest against the far rock, and what is in it
		for k = 0, 5 do
			b:solid(V3(32, 2.2, 2.2), room:cf(0, 1.1 + (k % 3) * 1.1, room.D - 5) * CFrame.Angles(0, (k - 2.5) * 0.1, 0), wood:Lerp(BLACK, (k % 3) * 0.14), M.Wood, { name = "GreatNest" })
		end
		for k = -1, 1 do
			local s = 6 - math.abs(k) * 1.2
			local egg = b:solid(V3(s, s, s), room:cf(k * 6.4, 3.4 + s * 0.3, room.D - 5.4), if k == 0 then rgb(255, 214, 170) else rgb(214, 204, 190), if k == 0 then M.Neon else M.SmoothPlastic, { shape = BALL, name = "Egg" })
			if k == 0 then
				b:light(egg, rgb(255, 200, 160), 56, 2)
			end
		end
		bossRing(b, room, 46)
	end,
}

-- LAIR: a dragon's: columns of basalt round a floor veined with fire, a hoard at the far end
THEMES.lair = {
	names = { halls = { "The Ash Road", "The Ember Gallery", "The Glass Floor", "The Cinder Vault" }, boss = "The Hoard", ["break"] = "The Burn" },
	floor = { rgb(48, 42, 44), M.Basalt },
	wall = { rgb(38, 32, 36), M.Basalt },
	roof = { rgb(22, 18, 20), M.Basalt },
	trim = { rgb(64, 52, 52), M.Basalt },
	light = rgb(255, 110, 44),
	door = "light",
	dress = function(b: any, room: any)
		local r = b.rand
		local basalt = rgb(52, 46, 50)
		local fire = rgb(255, 96, 28)
		-- basalt columns all round, in steps, an ember burning on the short ones
		b:allWalls(room, 13, function(base, i)
			local h = r(room.H * 0.5, room.H)
			b:post((base * CFrame.new(r(-1, 1), -1, -3)).Position, h, 6.4, basalt:Lerp(BLACK, r(0, 0.3)), M.Basalt, { name = "Basalt" })
			if (i + room.index) % 3 ~= 1 then
				local h2 = r(4, h * 0.5)
				b:post((base * CFrame.new(3.4, -1, -6.6)).Position, h2, 4.6, basalt:Lerp(BLACK, r(0, 0.3)), M.Basalt, { name = "Basalt" })
				if (i + room.index) % 3 == 0 then
					b:glow((base * CFrame.new(3.4, h2 + 0.2, -6.6)).Position, 1.8, fire, 34, 1.7, BALL, "ember")
				end
			end
		end)
		-- fire in the floor: it runs along the foot of the walls and in cracks across the middle (all of it
		-- under glass: nobody falls in)
		for side = -1, 1, 2 do
			b:flat(room, side * (room.W / 2 - 9.6), room.D / 2, 2.4, room.D - 20, fire, M.Neon)
		end
		for k = 1, 5 do
			local z = room.D * (k - 0.5) / 5 + r(-5, 5)
			b:flat(room, r(-room.W / 4, room.W / 4), z, r(20, 44), 0.9, fire, M.Neon, 0.1, r(-0.5, 0.5))
			b:flat(room, r(-room.W / 3, room.W / 3), z + r(-8, 8), r(16, 26), r(12, 20), rgb(90, 34, 26), M.CrackedLava, 0, r(0, 1.5))
		end
		-- gold spilled along the walls, and the skulls of what came for it
		b:sides(room, 36, function(base, i)
			local at = base * CFrame.new(r(-5, 5), 0, -r(7, 8.2))
			if (i + room.index) % 2 == 0 then
				b:solid(V3(3.6, 3.6, 3.6), at * CFrame.new(0, 0.4, 0), rgb(236, 186, 70), M.Foil, { shape = BALL, name = "Hoard", role = "hoard_pile" })
			else
				b:deco(V3(2.4, 2.4, 2.4), at * CFrame.new(0, 1.0, 0), rgb(200, 190, 170), M.SmoothPlastic, { shape = BALL, name = "Skull" })
			end
		end)
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a tooth of the roof with fire at its tip
		local top = room.floorY + room.H
		b:deco(V3(5, top - at.Y, 5), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.78, 0), rgb(34, 28, 30), M.Basalt, { name = "RoofTooth", role = "stalactite" })
		return b:deco(V3(3, 3, 3), CFrame.new(at + V3(0, -0.6, 0)), rgb(255, 130, 50), M.Neon, { shape = BALL, name = "RoofTooth", role = "ember" })
	end,
	boss = function(b: any, room: any)
		local r = b.rand
		local gold, basalt, fire = rgb(236, 186, 70), rgb(52, 46, 50), rgb(255, 96, 28)
		-- the hoard heaped against the far wall, a fall of fire behind it, two horns of rock
		local fall = b:deco(V3(12, room.H - 4, 0.5), room:cf(0, room.H / 2, room.D - 0.4), fire, M.Neon, { name = "FireFall" })
		b:light(fall, fire, 60, 2.2)
		for k = -2, 2 do
			local s = 12 - math.abs(k) * 2
			b:solid(V3(s, s, s), room:cf(k * 8.6, -s * 0.12, room.D - 4.4), gold:Lerp(BLACK, r(0, 0.15)), M.Foil, { shape = BALL, name = "Hoard", role = "hoard_pile" })
		end
		for _ = 1, 4 do
			b:box(room:cf(r(-22, 22), 0, room.D) * CFrame.Angles(0, math.pi, 0), r(2, 3.4), r(1.4, 2.4), r(2, 3.4), gold, M.Foil, r(6, 8), r(0, 1.5), "Hoard", "treasure_chest")
		end
		for side = -1, 1, 2 do
			b:solid(V3(7, room.H * 0.9, 6), room:cf(side * 34, room.H * 0.42, room.D - 4.5) * CFrame.Angles(0, 0, side * -0.22), basalt, M.Basalt, { name = "Horn" })
		end
		bossRing(b, room)
	end,
}

-- STREET: the city, where a Gate has torn open and the cordon is up: a road between shopfronts,
-- parked cars along the kerbs, the Gate at the far end
local FACADES = { rgb(120, 112, 104), rgb(92, 96, 106), rgb(132, 104, 88), rgb(84, 80, 86), rgb(110, 116, 120), rgb(70, 76, 90) }
local SIGNS = { rgb(255, 70, 110), rgb(70, 200, 255), rgb(255, 190, 60), rgb(150, 110, 255), rgb(80, 255, 170) }
local CAR_STYLES = { "car_sedan", "car_hatch", "car_suv", "car_van" }
local function streetSky(b: any, rooms: { any })
	local mid, size = skybox(b, rooms, rgb(10, 12, 26), rgb(26, 30, 52))
	local r = b.rand
	-- the rest of the city, far off: towers with their lights on
	for side = -1, 1, 2 do
		for k = 1, 3 do
			local h = r(90, 150)
			local at = CFrame.new(mid.X + side * (size.X / 2 - r(20, 44)), rooms[1].floorY + h / 2, mid.Z + (k - 2) * size.Z * 0.3 + r(-20, 20))
			b:deco(V3(r(24, 40), h, r(24, 40)), at, rgb(20, 24, 38), M.Concrete, { name = "Tower" })
			b:deco(V3(1, h * 0.5, 14), at * CFrame.new(-side * 14, h * 0.1, 0), rgb(255, 220, 160), M.Neon, { transparency = 0.3, name = "Tower" })
		end
	end
end
THEMES.street = {
	names = { halls = { "The Cordon", "The Shop Row", "The Crossing", "The Back Street" }, boss = "The Square", ["break"] = "The Street" },
	floor = { rgb(46, 48, 54), M.Asphalt },
	wall = { rgb(96, 96, 104), M.Concrete },
	trim = { rgb(60, 62, 70), M.Concrete },
	light = rgb(255, 214, 170),
	bright = 3,
	sky = true,
	skybox = streetSky,
	door = "light",
	-- shopfronts for walls: buildings shoulder to shoulder, none the same height
	sideWalls = function(b: any, room: any)
		local r = b.rand
		for side = -1, 1, 2 do
			local z = -T / 2
			local stop = room.D + T / 2
			local k = 0
			while z < stop - 0.01 do
				k += 1
				local len = math.min(r(24, 36), stop - z)
				if stop - z - len < 12 then
					len = stop - z
				end
				local h = room.H + 2 + r(4, 34)
				local deep = 14
				local face = FACADES[(k + (if side < 0 then 0 else 3) + room.index) % #FACADES + 1]
				b:solid(V3(deep, h, len), room:cf(side * (room.W / 2 + deep / 2), h / 2 - 1, z + len / 2), face, if k % 2 == 0 then M.Brick else M.Concrete, { name = "Wall", role = "facade_street", turn = side * 90 })
				-- its shop window, its sign, the floors above with their lights on
				local mid = z + len / 2
				if mid > 4 and mid < room.D - 4 then
					local x = side * (room.W / 2 - 0.25)
					b:deco(V3(0.4, 7.5, len - 6), room:cf(x, 4.6, mid), rgb(30, 40, 56), M.Glass, { name = "ShopWindow", role = "shopfront", turn = side * 90 })
					local sign = b:deco(V3(0.5, 2.4, math.min(len - 10, 16)), room:cf(x, 10.6, mid), SIGNS[(k + room.index + (if side < 0 then 0 else 2)) % #SIGNS + 1], M.Neon, { name = "Sign", role = "sign_box", turn = side * 90 })
					if k % 2 == 0 then
						b:light(sign, sign.Color, 30, 1.2)
					end
					b:deco(V3(0.4, 3.4, len - 8), room:cf(x, 20 + r(0, 3), mid), if k % 3 == 0 then rgb(255, 226, 170) else rgb(60, 80, 110), if k % 3 == 0 then M.Neon else M.Glass, { name = "Windows", role = "windows_apartment", turn = side * 90 })
				end
				z += len
			end
		end
	end,
	dress = function(b: any, room: any)
		local r = b.rand
		-- a kerb and a strip of pavement under each row of shopfronts (real ones, a hand high: they are
		-- against the walls, where nothing charges), and the road's own lines
		for side = -1, 1, 2 do
			b:solid(V3(4, 1.4, room.D), room:cf(side * (room.W / 2 - 2), -0.3, room.D / 2), rgb(124, 124, 122), M.Pavement, { shadow = false, name = "Pavement", turn = side * 90 })
			b:flat(room, side * (room.W / 2 - 11.6), room.D / 2, 0.5, room.D - 4, rgb(226, 226, 214), M.SmoothPlastic)
		end
		for k = 1, math.floor(room.D / 22) do
			b:flat(room, 0, k * 22 - 8, 0.8, 9, rgb(226, 226, 214), M.SmoothPlastic)
		end
		-- street lamps on the pavement and cars parked at the kerb, turn about, down both sides
		b:sides(room, 21, function(base, i)
			if (i + room.index) % 2 == 0 then
				local at = base * CFrame.new(0, 0.4, -2.6)
				b:post(at.Position, 17, 0.9, rgb(34, 36, 40), M.Metal, { name = "Lamp", role = "lamp_post" })
				b:deco(V3(0.6, 0.6, 8), at * CFrame.new(0, 16.8, -3.6), rgb(34, 36, 40), M.Metal, { name = "Lamp", role = "lamp_arm" })
				b:glow((at * CFrame.new(0, 16.2, -7.4)).Position, 1.6, room.S.light, 46, 2.2, nil, "lamp_head")
				-- an awning over the shop behind it
				b:deco(V3(13, 0.5, 4.4), base * CFrame.new(r(-3, 3), 9.4, -2) * CFrame.Angles(math.rad(-14), 0, 0), SIGNS[(i + room.index) % #SIGNS + 1]:Lerp(BLACK, 0.45), M.Fabric, { name = "Awning" })
			else
				local car = base * CFrame.new(r(-2, 2), 0, -7.7)
				local paint = FACADES[(i * 3 + room.index) % #FACADES + 1]:Lerp(SIGNS[i % #SIGNS + 1], 0.35)
				b:solid(V3(14, 2.9, 6.4), car * CFrame.new(0, 2.05, 0), paint, M.SmoothPlastic, { name = "Car", role = CAR_STYLES[(i + room.index) % #CAR_STYLES + 1], turn = 90 })
				b:solid(V3(7.4, 2.4, 5.8), car * CFrame.new(-0.6, 4.7, 0), rgb(24, 28, 36), M.Glass, { shadow = false, name = "Car", cover = true })
				b:deco(V3(10, 1.5, 6.8), car * CFrame.new(0, 0.8, 0), rgb(18, 18, 20), M.SmoothPlastic, { name = "Car", role = "car_wheels", turn = 90 })
			end
		end)
		if room.index == 1 then
			-- the cordon behind the Hunters: the Association's wall (steel, striped, floodlit), barriers,
			-- tape, a patrol car with its lights going
			b:deco(V3(room.W, 3, 0.3), room:cf(0, 7, 0.2), rgb(240, 196, 40), M.SmoothPlastic, { name = "Barricade" })
			b:deco(V3(room.W, 1.2, 0.3), room:cf(0, 20, 0.2), rgb(30, 32, 38), M.Metal, { name = "Barricade" })
			for side = -1, 1, 2 do
				b:glow(room:at(side * 26, 30, 1.2), 2.4, rgb(236, 244, 255), 56, 2.4)
				b:solid(V3(7, 3.4, 1.2), room:cf(side * 16.5, 1.7, 9.4) * CFrame.Angles(0, r(-0.1, 0.1), 0), rgb(240, 130, 30), M.SmoothPlastic, { shadow = false, name = "Barrier" })
				b:deco(V3(13, 0.5, 0.15), room:cf(side * 23.5, 4, 9.4), rgb(250, 220, 40), M.Neon, { name = "Tape" })
			end
			local car = room:cf(-25, 0, 5.2)
			b:solid(V3(13, 2.9, 6.4), car * CFrame.new(0, 2.05, 0), rgb(236, 238, 242), M.SmoothPlastic, { name = "PatrolCar", role = "car_police", turn = 90 })
			b:solid(V3(7, 2.4, 5.8), car * CFrame.new(0.5, 4.7, 0), rgb(24, 28, 36), M.Glass, { shadow = false, name = "PatrolCar", cover = true })
			b:deco(V3(13.1, 0.9, 6.5), car * CFrame.new(0, 2.2, 0), rgb(28, 60, 150), M.SmoothPlastic, { name = "PatrolCar", cover = true })
			b:glow((car * CFrame.new(0.5, 6.2, -1.4)).Position, 1, rgb(255, 50, 50), 30, 2)
			b:glow((car * CFrame.new(0.5, 6.2, 1.4)).Position, 1, rgb(50, 100, 255), 30, 2)
		end
		if room.last then
			-- the Gate itself, torn open at the far end, and what it has done to the road
			local gy = 15
			local gate = room:cf(0, gy, room.D - 1)
			b:deco(V3(1, 24, 24), gate * CFrame.Angles(0, math.rad(90), 0), rgb(16, 8, 30), M.Neon, { shape = CYL, name = "Gate" })
			for k = 0, 9 do
				local a = k / 10 * math.pi * 2
				local len = r(7, 12)
				b:deco(V3(3.4, len, r(1, 2.4)), gate * CFrame.new(math.cos(a) * 12.6, math.sin(a) * 12.6, -r(0.3, 1.6)) * CFrame.Angles(0, 0, a + math.pi / 2 + r(-0.3, 0.3)), pale(b.accent, r(0, 0.4)), M.Neon, { name = "Gate" })
			end
			local heart = b:deco(V3(1, 1, 1), room:cf(0, gy, room.D - 8), WHITE, M.SmoothPlastic, { transparency = 1, name = "GateLight" })
			b:light(heart, b.accent, 60, 2.6)
			for k = -2, 2 do
				b:flat(room, k * 6, room.D - 16 - math.abs(k) * 2, 0.9, r(18, 30), b.accent, M.Neon, 0.1, k * 0.32)
				-- the road it broke, heaped at its foot
				local w = r(5, 8)
				b:solid(V3(w, r(2, 4.4), r(3.4, 5)), room:cf(k * 6.4 + r(-1, 1), 0.6, room.D - r(3.4, 5.6)) * CFrame.Angles(r(-0.3, 0.3), r(0, 3), r(-0.3, 0.3)), if k % 2 == 0 then rgb(46, 48, 54) else rgb(124, 124, 122), if k % 2 == 0 then M.Asphalt else M.Concrete, { name = "Rubble" })
			end
		else
			for k = -1, 1, 2 do
				b:deco(V3(room.W * 0.24, 3.6, 0.4), room:cf(k * room.W * 0.31, 30, room.D - 0.25), rgb(255, 226, 170), M.Neon, { name = "Windows", role = "windows_office", turn = 180 })
			end
		end
	end,
	boss = function(b: any, room: any)
		bossRing(b, room, 46)
	end,
}

-- ── which place ─────────────────────────────────────────────────────────────
local function known(id: any): string
	if type(id) == "string" and THEMES[id] then
		return id
	end
	return "cavern"
end

-- (a Gate nobody has named a boss or a family for: by its rank, low to high)
local BY_RANK = { "cavern", "nest", "fort", "ice", "forge", "throne" }
function DungeonBuilder.themeFor(info: any): string
	info = if type(info) == "table" then info else {}
	-- a break is in the city, whatever came out of it
	if info.kind == "break" then
		return "street"
	end
	local scene = BossScenes and type(info.boss) == "string" and BossScenes.bosses and BossScenes.bosses[info.boss]
	if scene and scene.theme and THEMES[scene.theme] then
		return scene.theme
	end
	local fam = BossScenes and type(info.family) == "string" and BossScenes.familyTheme and BossScenes.familyTheme[info.family]
	if fam and THEMES[fam] then
		return fam
	end
	if info.kind == "red" then
		return "snowfield"
	elseif info.kind == "double" then
		return "ruin"
	end
	return known(BY_RANK[math.clamp(math.floor(tonumber(info.rank) or 1), 1, 6)])
end

DungeonBuilder.themes = (function(): { string }
	local out = {}
	for id in THEMES do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end)()
-- what a theme is called, and every room name it has (for a HUD, for the docs)
function DungeonBuilder.describe(id: string): any
	local S = THEMES[known(id)]
	return { id = known(id), names = S.names, outdoors = S.sky == true }
end

-- the monsters that live in a place: the kinds (Hunter/Monsters) of the families whose home it
-- is (BossScenes.familyTheme), of the Gate's rank or the one under it, so a spider nest can be
-- full of spiders. Empty when there is nothing to say (a break's street holds whatever came out).
function DungeonBuilder.monstersFor(theme: string, rank: number?): { string }
	local out = {}
	local Monsters: any = nil
	pcall(function()
		Monsters = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Monsters"))
	end)
	if not (Monsters and Monsters.DEFS and BossScenes and BossScenes.familyTheme) then
		return out
	end
	local want = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local byGap: { [number]: { string } } = {}
	for _, kind in Monsters.ORDER or {} do
		local def = Monsters.DEFS[kind]
		if def and BossScenes.familyTheme[def.family] == theme and type(def.rank) == "number" then
			local gap = if def.rank <= want then want - def.rank else (def.rank - want) + 10
			byGap[gap] = byGap[gap] or {}
			table.insert(byGap[gap], kind)
		end
	end
	-- its own rank and the one under it; failing those, the nearest rank it has
	for gap = 0, 1 do
		for _, kind in byGap[gap] or {} do
			table.insert(out, kind)
		end
	end
	if #out == 0 then
		for gap = 2, 16 do
			if byGap[gap] then
				return byGap[gap]
			end
		end
	end
	return out
end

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
	local S = THEMES[id]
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
			boss = st.boss, scene = scene, S = S, last = i == #stages,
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
		shell(b, room, S, rooms[i + 1])
		if i == 1 then
			entryDressing(b, room, S)
		end
		local doorPart = nil
		if rooms[i + 1] then
			doorPart = door(b, room, S)
		end
		overhead(b, room, S)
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
	if S.sky and S.skybox then
		local holder = Instance.new("Model")
		holder.Name = "Sky"
		b.into = holder
		S.skybox(b, rooms)
		holder.Parent = model
	end

	local first = rooms[1]
	local layout = {
		model = model,
		entry = CFrame.new(first:at(0, 3, 22)), -- (looking down -Z, into the room)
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
	-- the world kit over it, now or whenever it arrives (no kit: nothing changes)
	if WorldKit then
		pcall(WorldKit.watch, model)
	end
	return layout
end

return DungeonBuilder
