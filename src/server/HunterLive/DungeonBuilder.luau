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

-- THE PART BUDGET: the most one room may take (walls, roof, lamps, dressing, terrain and what its
-- event brings), by the Gate's rank; a Gate's budget is its rooms' together
-- (DungeonBuilder.budget(stages, rank); tests/dungeon_build_check holds every build to it). The
-- longest S-rank raid (a Red Gate: eleven halls and its boss room) comes to about 2,900 parts.
DungeonBuilder.ROOM_BUDGET = {
	halls = { 345, 365, 385, 405, 425, 445 }, -- (a hall is a run of spaces: server/HunterLive/DungeonSpaces)
	boss = { 620, 635, 650, 665, 680, 695 },
	["break"] = { 185, 185, 185, 185, 185, 185 },
}
-- A laid-out Gate's rooms cost a little more (four walls each, a frame on every way through, the
-- stairs and ramps between them): LAYOUT_EXTRA a room; the other side of a fork is a hall's
-- budget again, a maze's dead end ANNEX; an arena is its one great room (a boss room's and a
-- hall's budgets together).
DungeonBuilder.LAYOUT_EXTRA = { linear = 30, gauntlet = 30, descent = 50, climb = 60, maze = 40, branch = 45, islands = 45, double = 80, hub = 45, loop = 45, field = 45, shaft = 45 }
DungeonBuilder.ANNEX = 150
function DungeonBuilder.budget(stages: { any }, rank: number): number
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local B = DungeonBuilder.ROOM_BUDGET
	local kind = type(stages[1]) == "table" and type(stages[1].layout) == "string" and stages[1].layout or "linear"
	if kind == "arena" then
		return B.boss[r] + B.halls[r]
	end
	local total = 0
	for _, st in stages do
		local k = if st.kind == "boss" or st.kind == "break" then st.kind else "halls"
		total += B[k][r] + (DungeonBuilder.LAYOUT_EXTRA[kind] or 0)
		if type(st.branch) == "table" then
			total += B.halls[r] + (DungeonBuilder.LAYOUT_EXTRA[kind] or 0)
		end
		if type(st.annexes) == "number" then
			total += st.annexes * DungeonBuilder.ANNEX
		end
	end
	return total
end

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
-- WHAT YOU WALK ON IS READABLE: a floor is never darker than FLOOR_MIN (its brightness as written,
-- 0..1), whatever its theme asks for. The walls and the roof stay as dark as they like: the floor, and
-- what stands on it, read against them (Hunter/WorldMoods.FLOOR; tests/world_light_check).
local FLOOR_MIN = 0.44
local FLOORS = { Floor = true, Ledge = true, Ramp = true, Stair = true, Step = true, Island = true, Bridge = true, Deck = true }
local function walkable(c: Color3, least: number?): Color3
	local want = least or FLOOR_MIN
	local y = c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722
	if y >= want then
		return c
	end
	-- (its hue kept, a little of its strength let go: scaled up, and only the last of it toward white)
	local grey = Color3.new(y, y, y)
	c = c:Lerp(grey, 0.25)
	local k = math.min(want / math.max(y, 0.02), 0.92 / math.max(c.R, c.G, c.B, 0.02))
	local up = Color3.new(c.R * k, c.G * k, c.B * k)
	local y2 = up.R * 0.2126 + up.G * 0.7152 + up.B * 0.0722
	return if y2 >= want then up else up:Lerp(Color3.new(1, 1, 1), (want - y2) / (1 - y2))
end
DungeonBuilder.FLOOR_MIN, DungeonBuilder.FLOORS, DungeonBuilder.walkable = FLOOR_MIN, FLOORS, walkable
local BAND = 10 -- how far from a wall anything may stand
local INSET = 18 -- how far from a wall a monster may be put
DungeonBuilder.BAND = BAND

-- HOW BIG, BY RANK. Every room is the old one times its Gate's scale (an E-rank Gate's rooms are
-- 1.6 times as wide and as deep as they were, an S-rank one's 2.5 times), and taller with it;
-- a boss room grows by BOSS_SCALE. A walked raid has HALLS[rank] halls before its boss room
-- (DungeonBuilder.plan). Dressing is spread a little thinner in a bigger room (SPREAD), so a
-- room 2.5 times the size isn't 2.5 times the parts.
DungeonBuilder.SCALE = { 1.6, 1.72, 1.86, 2.02, 2.24, 2.5 }
DungeonBuilder.BOSS_SCALE = { 1.26, 1.32, 1.4, 1.5, 1.6, 1.72 } -- (closer walls: something great near you on every side)
-- (E: two and a boss, like a life's very first. It was three; the first ranks are where somebody new is bored first)
DungeonBuilder.HALLS = { 2, 4, 5, 6, 8, 10 }
DungeonBuilder.MID_C = 0.4 -- (how many of the C-rank Gates have a mid-boss)
local SPREAD = 0.4 -- of the scale over 1: how much further apart the same things stand
-- what a hall can be (stage.shape): w, d before the rank's scale
--   hall     the plain one, wide one time and long the next
--   gallery  long and narrow       cavern   wide and shallow       pillars  a hall of pillars, with cover
--   ledge    a raised ledge down one side, ramps up to it            alcoves  deep piers along both sides
--   corridor the trap corridor: narrow, very long                   vault, rest   small rooms
--   (a laid-out Gate's own: DungeonBuilder.plan's layouts)
--   gauntlet a trapped run, narrow and longer still       cell  a room of a maze, small
--   islands  floating platforms over nothing              wing  one side of a fork, narrow
--   storey   a floor of a tower (every storey the same footprint)
local SHAPES = {
	hall = { 96, 104 }, long = { 86, 118 }, gallery = { 62, 168 }, cavern = { 136, 96 }, pillars = { 104, 116 },
	ledge = { 108, 112 }, alcoves = { 104, 122 }, corridor = { 0, 150 }, vault = { 72, 76 }, rest = { 72, 74 },
	gauntlet = { 0, 232 }, cell = { 62, 66 }, islands = { 108, 126 }, wing = { 58, 112 }, storey = { 100, 112 },
	court = { 78, 84 }, hub = { 92, 96 }, ride = { 56, 130 },
}
DungeonBuilder.GROUNDS = { "corners", "ring", "files", "high", "wall" } -- (planTerrain: what stands in a court, a maze's room, a tower's floor)
DungeonBuilder.SHAPES = { "hall", "gallery", "cavern", "pillars", "ledge", "alcoves", "corridor", "vault", "rest" }
-- (and the layouts' own shapes, which only a laid-out plan asks for)
DungeonBuilder.LAYOUT_SHAPES = { "ride", "gauntlet", "cell", "islands", "wing", "storey", "court", "hub" }

-- the pack's own table of bosses (their rooms, how tall they stand); a pack without one still builds
local BossScenes: any = nil
pcall(function()
	local shared = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
	BossScenes = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BossScenes"))
end)

-- Neon only for small accents (Hunter/NeonRule): a big bright surface is built plain instead, a
-- sky stays Neon but dimmed
local NeonRule: any = nil
pcall(function()
	NeonRule = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("NeonRule"))
end)

-- the world kit (Hunter/WorldKit): Blender meshes over the parts, now or when the kit arrives
local WorldKit: any = nil
pcall(function()
	WorldKit = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit"))
end)

local Landmarks: any = require(script.Parent:WaitForChild("DungeonLandmarks") :: ModuleScript)
local Scenes: any = require(script.Parent:WaitForChild("DungeonScenes") :: ModuleScript)
local Spaces: any = require(script.Parent:WaitForChild("DungeonSpaces") :: ModuleScript)
local Shift: any = require(script.Parent:WaitForChild("DungeonShift") :: ModuleScript)
local Stands: any = require(script.Parent:WaitForChild("DungeonStands") :: ModuleScript)
DungeonBuilder.Last = require(script.Parent:WaitForChild("DungeonLast") :: ModuleScript) :: any
DungeonBuilder.Settle = require(script.Parent:WaitForChild("DungeonSettle") :: ModuleScript) :: any
DungeonBuilder.Forks = require(script.Parent:WaitForChild("DungeonForks") :: ModuleScript) :: any
local Drops: any = require(script.Parent:WaitForChild("DungeonDrops") :: ModuleScript) :: any -- (a floor that ends in places)
DungeonBuilder.Drops = Drops
local Ride: any = require(script.Parent:WaitForChild("DungeonRide") :: ModuleScript)
local cutting: any = nil -- [style] = true (the place being built, when its halls are cut into spaces)
-- (a big place is built over many frames: server/HunterLive/Breath)
local Breath = require(script.Parent:WaitForChild("Breath")) :: any
DungeonBuilder.Breath = Breath
Breath.keep(function()
	return cutting
end, function(v)
	cutting = v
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
-- (a floor of platforms: is this point, x across and z in, on one, `margin` in from its edges?)
function Room:onIsland(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	for _, r in self.islands or {} do
		if x >= r.x0 + m and x <= r.x1 - m and z >= r.z0 + m and z <= r.z1 - m then
			return true
		end
	end
	return false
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
	if o and o.name == "FloorMark" and material ~= M.Neon and material ~= M.Grass then
		p.Color = walkable(p.Color, 0.34) -- (a darker flag or a worn path in the floor: never a hole in it)
	elseif o and FLOORS[o.name or ""] and material ~= M.Neon then
		p.Color = walkable(p.Color)
	end
	local surface=material
    if (surface==nil or surface==M.SmoothPlastic) and math.max(size.X,size.Z)>=10 and (not o or not o.transparency) then
        local materials={clockwork=M.DiamondPlate,subway=M.Concrete,library=M.WoodPlanks,manor=M.WoodPlanks,
            cathedral=M.Marble,celestial=M.Marble,coral=M.Sandstone,caldera=M.Basalt,obsidian=M.Basalt,
            jungle=M.Ground,roots=M.Wood,bamboo=M.WoodPlanks,crevasse=M.Glacier,market=M.Brick}
        surface=materials[self.theme] or (if size.Y<3 then M.Pavement else M.Slate)
    end
    p.Material = surface or M.SmoothPlastic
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
	if NeonRule and p.Material == M.Neon and not (o and o.neon) then
		NeonRule.fit(p)
	end
	p.Parent = (o and o.parent) or self.into
	self.count += 1
	Breath.give()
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
	-- (a broad patch a place is dressed with, moss or glow-water, takes some of its floor's colour:
	-- as bright as written it was a flat green coin on the ground. What the rules draw there, a
	-- hazard's edge or a seal, keeps its own.)
	if self.dressing and diameter > 5 and (material == nil or material == M.Neon) then
		color, material = color:Lerp(self.dressing, 0.5), M.Grass
	end
	return self:deco(V3(0.1, diameter, diameter), CFrame.new(at + V3(0, 0.06 + (self.flats % 7) * 0.012, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material or M.Neon, { shape = CYL, transparency = transparency, name = "FloorMark" })
end

-- a flat mark on a room's floor: a path, a rug, a crack, a line (never in anyone's way)
function Builder:flat(room: any, x: number, z: number, sx: number, sz: number, color: Color3, material: Enum.Material?, transparency: number?, yaw: number?): BasePart
	self.flats = (self.flats or 0) + 1
	return self:deco(V3(sx, 0.1, sz), room:cf(x, 0.06 + (self.flats % 7) * 0.012, z) * CFrame.Angles(0, yaw or 0, 0), color, material or M.SmoothPlastic, { transparency = transparency, name = "FloorMark" })
end

-- a round footing under something that stands in the floor
function Builder:flatAt(at: Vector3, across: number, color: Color3, material: Enum.Material)
	self:deco(V3(0.1, across, across), CFrame.new(at + V3(0, 0.055, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material, { shape = CYL, name = "FloorMark", role = false })
end

-- ── CLOTH ON THE FLOOR, AND WHAT STANDS ON IT WET ── never one bare sheet of color: a rug has a hem and a
-- pattern, a runner its hem and bands, a pool its shore. The colors are worn ones.
Builder.WORN = { Color3.fromRGB(126, 66, 52), Color3.fromRGB(86, 96, 62), Color3.fromRGB(142, 112, 70), Color3.fromRGB(82, 92, 110) }
Builder.HEM = Color3.fromRGB(168, 148, 116)
Builder.RUGS = 5 -- the most in one hall
-- (what years of boots make of a color: some of its strength gone, a little dust in it)
function Builder:worn(color: Color3): Color3
	local y = color.R * 0.2126 + color.G * 0.7152 + color.B * 0.0722
	return color:Lerp(Color3.new(y, y, y), 0.3):Lerp(Color3.fromRGB(132, 116, 96), 0.25)
end
-- (at its own height, not the next one's turn: a stripe is never under its rug)
function Builder:sheet(room: any, x: number, z: number, sx: number, sz: number, y: number, color: Color3, material: Enum.Material?, yaw: number?): BasePart
	return self:deco(V3(sx, 0.1, sz), room:cf(x, y, z) * CFrame.Angles(0, yaw or 0, 0), color, material or M.Fabric, { name = "FloorMark" })
end
-- a rug; false where it would lie half under another, over a hole or against a wall
function Builder:rug(room: any, x: number, z: number, w: number, l: number, color: Color3, yaw: number?): boolean
	local turn = yaw or 0
	local reach = math.sqrt(w * w + l * l) / 2 + 1
	local laid = room.rugs or {}
	room.rugs = laid
	if #laid >= Builder.RUGS or math.abs(x) + reach > room.W / 2 - 3 or z - reach < 4 or z + reach > room.D - 4 or (room.pits and Drops.over(room.pits, x, z, reach + 3)) then
		return false
	end
	for _, q in laid do
		if math.sqrt((q.x - x) ^ 2 + (q.z - z) ^ 2) < q.reach + reach then
			return false
		end
	end
	table.insert(laid, { x = x, z = z, reach = reach, at = room:at(x, 0, z) })
	local at = room:cf(x, 0, z) * CFrame.Angles(0, turn, 0)
	local hem, light = Builder.HEM, color:Lerp(Builder.HEM, 0.45)
	local function lay(dz: number, sx: number, sz: number, y: number, c: Color3, more: number?)
		self:deco(V3(sx, 0.1, sz), at * CFrame.new(0, y, dz) * CFrame.Angles(0, more or 0, 0), c, M.Fabric, { name = "FloorMark" })
	end
	lay(0, w, l, 0.14, hem)
	lay(0, w - 1.3, l - 1.3, 0.154, color)
	if #laid % 2 == 1 then
		-- (a diamond in the middle, a stripe at each end)
		local s = math.min(w, l) * 0.42
		lay(0, s, s, 0.168, light, math.rad(45))
		lay(l * 0.36, w - 1.3, 0.7, 0.168, hem)
		lay(-l * 0.36, w - 1.3, 0.7, 0.168, hem)
	else
		-- (three broad stripes)
		for k = -1, 1 do
			lay(k * l * 0.28, w - 1.3, l * 0.1, 0.168, if k == 0 then hem else light)
		end
	end
	return true
end
-- the long one down the middle of a hall: its hem both sides, bands across it
function Builder:runner(room: any, w: number, l: number, color: Color3, hem: Color3?, hemMaterial: Enum.Material?)
	local cloth = self:worn(color)
	local edge = hem or Builder.HEM
	self:sheet(room, 0, room.D / 2, w + 1.6, l, 0.06, edge, hemMaterial)
	self:sheet(room, 0, room.D / 2, w, l, 0.074, cloth)
	local n = math.clamp(math.floor(l / 46), 2, 6)
	for k = 1, n do
		self:sheet(room, 0, room.D / 2 + ((k - 0.5) / n - 0.5) * l, w, 1.1, 0.088, cloth:Lerp(edge, 0.6))
	end
	room.runner = true
end
-- a pool lying on the floor: a wet shore, and what stands in it
function Builder:pool(at: Vector3, across: number, color: Color3, material: Enum.Material?, transparency: number?, shore: Color3?)
	local base = self.dressing or color
	local function round(size: number, y: number, c: Color3, m: Enum.Material, t: number?)
		self:deco(V3(0.1, size, size), CFrame.new(at + V3(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, m, { shape = CYL, transparency = t, name = "FloorMark" })
	end
	round(across, 0.06, shore or color:Lerp(base, 0.6):Lerp(rgb(0, 0, 0), 0.25), M.Slate)
	round(across * 0.84, 0.076, color:Lerp(base, 0.3), material or M.Glass, transparency)
	round(across * 0.46, 0.092, color:Lerp(base, 0.12), material or M.Glass, transparency)
end

function Builder:light(holder: BasePart, color: Color3, range: number, brightness: number?): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(60, range)
	l.Brightness = brightness or 1.2
	l.Shadows = false
    l:SetAttribute("DungeonLamp",true)
	if (self.keepLamps or 0) > 0 then
		self.keepLamps -= 1
		l:SetAttribute("KeepLamp", true)
	end
	l.Parent = holder
	self.lights += 1
	return l
end

-- a small glowing thing with a light in it (a flame, a lamp, a crystal's heart). A room keeps
-- to LIGHTS_PER_ROOM of these little lights (its lamps and its door are lit whatever): past
-- that, what glows still glows, it just doesn't light the room as well.
local LIGHTS_PER_ROOM = 30
function Builder:glow(at: Vector3, size: number, color: Color3, range: number, brightness: number?, shape: Enum.PartType?, role: string?): BasePart
	-- (a small flame far off is a block, not a ball: a ball is twenty times the triangles)
	if shape == BALL and size < 3 and (role == "flame" or role == nil) then
		shape = nil
	end
	local p = self:deco(V3(size, size * (if shape then 1 else 1.3), size), CFrame.new(at), color, M.Neon, { shape = shape, name = "Light", role = role })
	self.glows = (self.glows or 0) + 1
	if self.glows <= LIGHTS_PER_ROOM then
		self:light(p, pale(color, 0.25), range, brightness)
	end
	return p
end

-- A DROP THAT IS MEANT is plain to see (tests/dungeon_floor_check holds it to this): `rim`, the ground's
-- broken edge in a light stone, standing out all round it; `depth`, the dark below with a light in it
function Builder:rimColor(S: any): Color3
	local c = pale(S.wall[1], 0.45)
	-- (never the floor's own lightness: paler than a dark floor, near white on a light one)
	local f = S.floor[1]
	local lum = f.R * 0.3 + f.G * 0.59 + f.B * 0.11
	local cl = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return if cl - lum < 0.22 then c:Lerp(WHITE, 0.6) else c
end
function Builder:rim(cf: CFrame, w: number, d: number, S: any): BasePart
	local lip = self:solid(V3(w + 3, 1.6, d + 3), cf * CFrame.new(0, -0.86, 0), self:rimColor(S), Enum.Material.Slate, { name = "Rim", role = false })
	lip:SetAttribute("Floor", true)
	lip:SetAttribute("Rim", true)
	return lip
end
function Builder:depth(room: any, x: number, z: number, w: number, d: number, S: any)
	-- (a pond's gaps are water, near enough to see your light on)
	if S.water then
		self:deco(V3(w, 0.4, d), room:cf(x, -5, z), S.water, Enum.Material.Glass, { transparency = 0.12, shadow = false, name = "Depth", role = false })
		return
	end
	self:deco(V3(w, 0.4, d), room:cf(x, -15, z), Color3.fromRGB(6, 8, 14), Enum.Material.SmoothPlastic, { transparency = 0.3, shadow = false, name = "Depth", role = false })
	for side = -1, 1, 2 do
		self:glow(room:at(x + side * w * 0.2, -13, z + side * d * 0.2), 2.4, S.light, 44, 1.6, nil, "flame")
	end
end

-- light falling from above: a real spotlight in a pale opening in the roof (it was a see-through
-- column, which stood in the hall like a glass tube). `lean` tips it a little.
-- (under a sky there is no roof to open: only the light, or the opening hangs in the air as a plate)
function Builder:shaft(at: Vector3, height: number, width: number, color: Color3, lean: number?): BasePart
	local tip = lean or 0
	local p = self:deco(V3(math.max(2, width * 0.55), 0.5, math.max(2, width * 0.55)), CFrame.new(at + V3(0, height - 0.3, 0)) * CFrame.Angles(tip, 0.4, tip * 0.6), pale(color, 0.35), M.SmoothPlastic, { name = "Shaft", role = false, transparency = if self.sky then 1 else nil })
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Color = pale(color, 0.2)
	l.Range = math.min(60, height * 1.7)
	l.Angle = math.clamp(math.deg(math.atan(width * 0.8 / math.max(8, height))) * 2 + 14, 24, 80)
	l.Brightness = 3
	l.Shadows = false
	l:SetAttribute("DungeonLamp", true)
	l.Parent = p
	self.lights += 1
	return p
end

-- along a wall: fn(base, i, n) at even steps. `base` sits on the floor at the wall's inner face
-- and looks into the room (its -Z), its X along the wall. The middle of the near and far walls
-- (the way in, the way on, where a boss's own set stands) is left alone.
function Builder:along(room: any, side: string, every: number, fn: (CFrame, number, number) -> (), clear: number?)
	local W, D = room.W, room.D
	local len = if side == "left" or side == "right" then D else W
	-- (a bigger room: the same things, a little further apart)
	local n = math.max(1, math.floor(len / (every * (room.spread or 1)) + 0.5))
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
		-- (along a side with a ledge, what stands by the wall stands on the ledge; where a pier
		-- juts out, nothing)
		-- (where the room's outline cuts a corner or pushes rock out of the wall: nothing)
		if room.outline and DungeonBuilder.outlineBusy(room, side, s) then
			continue
		end
		local lift = 0
		if room.wallAt and (side == "left" or side == "right") then
			local at = room.wallAt(side, s)
			if at == false then
				continue
			end
			lift = at or 0
		end
		-- (a room of a laid-out Gate can have ways through anywhere along its walls: nothing
		-- stands in front of one)
		local gaps = room.gaps and room.gaps[side]
		if gaps then
			local blocked = false
			for _, g in gaps do
				local along = if side == "left" or side == "right" then g else g + W / 2
				if math.abs(s - along) < OW / 2 + 9 then
					blocked = true
				end
			end
			if blocked then
				continue
			end
		end
		local centred = room.gaps == nil or room.gaps.centred ~= false
		if (side == "left" or side == "right") or not centred or math.abs(s - W / 2) >= (clear or 17) then
			fn(CFrame.new(p + V3(0, lift, 0)) * CFrame.Angles(0, yaw, 0), i, n)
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
		local p = fn(self, V3(w, h, w), cf, pale(color, r(0, 0.3)), M.Neon, { transparency = 0.32, name = "Crystal" })
		if k == 1 and range then
			self.glows = (self.glows or 0) + 1
			if self.glows <= LIGHTS_PER_ROOM then
				self:light(p, color, range, 1.4)
			end
		end
	end
end

-- a fire in an iron bowl on a stand (three parts, one light): solid
function Builder:brazier(base: CFrame, color: Color3, inset: number?, height: number?, bright: number?)
	local h = height or 5
	local at = (base * CFrame.new(0, 0, -(inset or 4))).Position
	self:post(at, h, 0.9, rgb(34, 32, 34), M.Metal, { name = "Brazier", role = "brazier" })
	self:solid(V3(1.2, 3.2, 3.2), CFrame.new(at + V3(0, h + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 36, 36), M.Metal, { shape = CYL, shadow = false, name = "Brazier", cover = true })
	self:glow(at + V3(0, h + 1.9, 0), 1.9, color, if bright then 54 else 38, bright or 1.7, BALL, "flame")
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

-- ── more of what the places are made of (the places in Themes/ use these) ───
-- `base` is a wall's foot looking into the room (Builder:along's), `at` a point on the floor.
-- a column on a plinth with a capital (three parts, solid)
function Builder:column(at: Vector3, h: number, dia: number, color: Color3, mat: Enum.Material, cap: Color3?): BasePart
	local p = self:post(at, h, dia, color, mat, { name = "Column", role = "column_round" })
	self:deco(V3(dia + 1.6, 1.4, dia + 1.6), CFrame.new(at + V3(0, 0.7, 0)), dark(cap or color, 0.15), mat, { shadow = true, name = "Column", role = "plinth" })
	self:deco(V3(dia + 1.4, 1.2, dia + 1.4), CFrame.new(at + V3(0, h - 0.6, 0)), cap or dark(color, 0.1), mat, { name = "Column", role = "capital_block" })
	return p
end
-- a mushroom: a stem and a cap (the cap lit from inside when it glows; o.solid: its stem is)
function Builder:mushroom(at: Vector3, h: number, cap: number, stem: Color3, capColor: Color3, glow: boolean?, o: any?): BasePart
	local s = self:post(at, h, math.max(0.8, cap * 0.18), stem, M.SmoothPlastic, { deco = not (o and o.solid), name = "Glowcap", role = "mushroom_stem" })
	local c = self:deco(V3(cap * 0.32, cap, cap), CFrame.new(at + V3(0, h + cap * 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), capColor, if glow then M.Neon else M.SmoothPlastic, { shape = CYL, name = "Cap", role = "mushroom_cap", transparency = if glow then 0.05 else nil })
	if glow then
		self.glows = (self.glows or 0) + 1
		if self.glows <= LIGHTS_PER_ROOM then
			self:light(c, capColor, math.min(60, 20 + cap * 2), 1.4)
		end
	end
	return s
end
-- a tree: a trunk and a mass of leaves on it, high up
function Builder:tree(at: Vector3, h: number, dia: number, bark: Color3, leaf: Color3, leafMat: Enum.Material?): BasePart
	local t = self:post(at, h, dia, bark, M.Wood, { name = "Trunk" })
	local s = dia * 3.2
	self:deco(V3(s, s, s), CFrame.new(at + V3(0, h + s * 0.2, 0)), leaf, leafMat or M.LeafyGrass, { shape = BALL, name = "Canopy" })
	return t
end
-- a clump of tall stalks (bamboo, reeds, kelp): n thin posts, leaning a little
function Builder:stalks(at: Vector3, n: number, h: number, dia: number, color: Color3, mat: Enum.Material, role: string?, solid: boolean?)
	local r = self.rand
	for k = 1, n do
		local off = V3(r(-2.4, 2.4), 0, r(-2.4, 2.4))
		local hh = h * r(0.7, 1)
		self:post(at + off, hh, dia, color:Lerp(BLACK, r(0, 0.25)), mat, { deco = not (solid and k == 1), name = "Stalk", role = role or "bamboo_stalk", tilt = CFrame.Angles(0, r(-0.06, 0.06), r(-0.06, 0.06)) })
	end
end
-- a gear on a wall, its hub proud of it
function Builder:gear(cf: CFrame, dia: number, color: Color3, mat: Enum.Material?)
	self:deco(V3(1.2, dia, dia), cf * CFrame.Angles(0, math.rad(90), 0), color, mat or M.Metal, { shape = CYL, name = "Gear", role = "gear" })
	self:deco(V3(1.6, dia * 0.34, dia * 0.34), cf * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, math.rad(90), 0), dark(color, 0.35), mat or M.Metal, { shape = CYL, name = "Gear", cover = true })
end
-- shelves against a wall, full of books (or jars, or scrolls): the case and rows of spines
function Builder:shelf(base: CFrame, w: number, h: number, color: Color3, spines: { Color3 }?, inset: number?)
	local d = 3.4
	local into = inset or 0
	self:solid(V3(w, h, d), base * CFrame.new(0, h / 2, -(d / 2 + into)), color, M.Wood, { name = "Shelf", role = "bookshelf" })
	-- (a few broad bands of spines: a tall case is not a part a book)
	local rows = math.clamp(math.floor(h / 12), 2, 3)
	for k = 1, rows do
		local c = (spines or { rgb(120, 40, 36), rgb(40, 60, 90), rgb(110, 90, 40) })[(k % 3) + 1]
		self:deco(V3(w - 1, h / rows * 0.7, 0.3), base * CFrame.new(0, (k - 0.5) * h / rows, -(d + into + 0.1)), c, M.Fabric, { name = "Books", cover = true })
	end
end
-- a headstone and the mound in front of it
function Builder:grave(base: CFrame, color: Color3, mat: Enum.Material, lean: number?)
	local r = self.rand
	local h = r(4, 6.5)
	self:solid(V3(3.6, h, 0.9), base * CFrame.new(0, h / 2 - 0.4, 0) * CFrame.Angles(lean or r(-0.12, 0.12), 0, r(-0.08, 0.08)), color, mat, { name = "Grave", role = "gravestone" })
	self:deco(V3(3.2, 0.4, 6), base * CFrame.new(0, 0.12, -3.4), dark(rgb(70, 60, 50), r(0, 0.3)), M.Ground, { name = "Mound" })
end
-- is a wall clear here (no way through within reach)? side as Builder:along's, s along it from
-- its start (the near or far wall's left end, a side wall's near end)
function Builder:freeWall(room: any, side: string, s: number, reach: number?): boolean
	local gaps = room.gaps and room.gaps[side]
	local W = room.W
	if (side == "near" or side == "far") and (room.gaps == nil or room.gaps.centred ~= false) and math.abs(s - W / 2) < (reach or 20) then
		return false
	end
	for _, g in gaps or {} do
		local along = if side == "left" or side == "right" then g else g + W / 2
		if math.abs(s - along) < OW / 2 + (reach or 12) then
			return false
		end
	end
	return true
end
-- (posts in pairs, one at each side wall: a way in or on may open in the other one. side: -1 left, 1 right; z: from the
-- near end; reach: half of how wide the post is, and a bit)
function Builder:freePost(room: any, side: number, z: number, reach: number): boolean
	return self:freeWall(room, if side < 0 then "left" else "right", z, reach)
end
-- a figure of stone on its plinth (nobody in particular)
function Builder:statue(base: CFrame, h: number, color: Color3, mat: Enum.Material, inset: number?)
	local at = base * CFrame.new(0, 0, -(inset or 4))
	self:solid(V3(5.6, 2.4, 5.6), at * CFrame.new(0, 1.2, 0), dark(color, 0.18), mat, { name = "Statue", role = "plinth" })
	self:solid(V3(3.8, h, 3), at * CFrame.new(0, 2.4 + h / 2, 0), color, mat, { name = "Statue", role = "statue_guardian" })
end
-- branching coral: a fan of limbs from one foot
function Builder:coral(at: Vector3, h: number, color: Color3, glow: boolean?)
	local r = self.rand
	for k = 1, 3 do
		local hh = h * (if k == 1 then 1 else r(0.5, 0.8))
		local cf = CFrame.new(at) * CFrame.Angles(0, k * 2.1 + r(0, 0.5), 0) * CFrame.Angles(if k == 1 then r(-0.1, 0.1) else r(0.3, 0.55), 0, 0) * CFrame.new(0, hh / 2, 0)
		self:deco(V3(1.4, hh, 1.4), cf, color:Lerp(WHITE, r(0, 0.25)), if glow and k == 1 then M.Neon else M.SmoothPlastic, { name = "Coral", role = "coral_branch" })
	end
end
-- a pole and the light at its top (a lamp post, a lantern on a stake)
function Builder:lamppost(at: Vector3, h: number, color: Color3, light: Color3, role: string?)
	self:post(at, h, 0.8, color, M.Metal, { name = "Lamp", role = role or "banner_pole" })
	self:glow(at + V3(0, h + 0.8, 0), 1.5, light, 40, 1.8, BALL, "lamp_head")
end
-- a frame on a wall with something in it (a mirror, a portrait, a window): o.glass, o.glow
function Builder:frame(base: CFrame, w: number, h: number, y: number, color: Color3, inside: Color3, o: any?)
	local cf = base * CFrame.new(0, y, -0.6)
	self:deco(V3(w + 1.4, h + 1.4, 0.6), cf, color, M.Metal, { name = "Frame", role = (o and o.role) or "mirror_frame" })
	self:deco(V3(w, h, 0.3), cf * CFrame.new(0, 0, -0.35), inside, if o and o.glow then M.Neon else (if o and o.glass then M.Glass else M.SmoothPlastic), { name = "Pane", transparency = o and o.alpha })
end
-- a block on the floor by a wall (a toy block, a salt crystal, a cut stone): turned a little
function Builder:block(base: CFrame, s: number, color: Color3, mat: Enum.Material, role: string?, inset: number?, solid: boolean?)
	local fn = if solid == false then self.deco else self.solid
	return fn(self, V3(s, s, s), base * CFrame.new(0, s / 2, -(inset or (s / 2 + 1))) * CFrame.Angles(0, self.rand(-0.4, 0.4), 0), color, mat, { name = "Block", role = role or "toy_block" })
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
	-- (a ride's walls stand off its deck: it has a tunnel to go along)
	local W, D, H = room.wide or room.W, room.D, room.H
	if not room.noFloor then
		for _, r in Drops.floor(-W / 2 - WT, W / 2 + WT, -T / 2, D + T / 2, room.pits) do
			local floor = b:solid(V3(r[2] - r[1], 4, r[4] - r[3]), room:cf((r[1] + r[2]) / 2, -2, (r[3] + r[4]) / 2), S.floor[1], S.floor[2], { name = "Floor" })
			floor:SetAttribute("Floor", true)
		end
	end
	if S.sideWalls and not room.wide then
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
		local span = math.max(W, nextRoom.wide or nextRoom.W) + WT * 2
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
local function door(b: any, room: any, S: any, at: CFrame?): BasePart
	local color = b.accent
	local style = S.door or "bars"
	-- (at: the floor in the middle of a way through, its X along the wall; else the far wall's)
	local cf = if at then at * CFrame.new(0, (OH + 1) / 2, 0) else room:cf(0, (OH + 1) / 2, room.D + T / 2)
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
	b:light(d, color, 30, 1.4):SetAttribute("KeepLamp", true) -- (client/Lamps: a way out's is never put out)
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
	-- (a lamp every 42 studs in the old rooms; a bigger room's a little further apart, and brighter)
	local every = 42 * math.min(room.spread or 1, 1.3)
	local nx = math.max(2, math.floor(room.W / every + 0.5))
	local nz = math.max(2, math.floor(room.D / every + 0.5))
	-- (never much further apart than that: a room just short of the next lamp's worth kept its
	-- middle dark)
	if room.W / nx > every * 1.2 then
		nx += 1
	end
	if room.D / nz > every * 1.2 then
		nz += 1
	end
	-- (a boss's room: nothing hangs in the line from the door to the boss, and the lamps burn low, so the
	-- light behind the boss is the strong one: DungeonLandmarks.key)
	local low = 1
	if room.kind == "boss" then
		nx += nx % 2
		low = 0.6
	end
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
			b:light(holder, pale(S.light, 0.66), 60, low * (room.kind == "boss" and S.bossBright or S.bright or 2.6) * math.clamp((up / 24) ^ 2, 1, 2.4) * math.clamp((room.spread or 1) ^ 1.6, 1, 1.75))
		end
	end
end

-- how far a point is from a box { cf, half }
local function boxDist(box: any, p: Vector3): number
	local l = box.cf:PointToObjectSpace(p)
	local dx = math.max(math.abs(l.X) - box.half.X, 0)
	local dy = math.max(math.abs(l.Y) - box.half.Y, 0)
	local dz = math.max(math.abs(l.Z) - box.half.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end
DungeonBuilder.boxDist = boxDist

-- where monsters can be put: a loose grid well inside the walls, away from the way in, clear of
-- whatever stands in the room (a cell every 24 studs or so: a bigger room has more of them)
local function spawnsFor(room: any, rand: any): { Vector3 }
	if room.wide then
		return Ride.spawns(room, rand)
	end
	local W, D = room.W, room.D
	local x0, x1 = -(W / 2 - INSET), W / 2 - INSET
	local z0, z1 = (if room.index == 1 then 46 else INSET + 2), D - INSET
	local cols, rows
	if room.kind == "break" then
		cols, rows = 3, math.clamp(math.floor((z1 - z0) / 13), 3, 6)
	else
		cols = math.clamp(math.floor((x1 - x0) / 24) + 1, 1, 9)
		rows = math.clamp(math.floor((z1 - z0) / 24) + 1, 3, 14)
	end
	local cw, ch = (x1 - x0) / cols, (z1 - z0) / rows
	local jx, jz = math.clamp((cw - 9) / 2, 0, 4), math.clamp((ch - 9) / 2, 0, 4)
	local out = {}
	for j = 1, rows do
		for i = 1, cols do
			local lx, lz = x0 + (i - 0.5) * cw + rand(-1, 1) * jx, z0 + (j - 0.5) * ch + rand(-1, 1) * jz
			local p = room:at(lx, 0, lz)
			local clear = not room.bossSpot or (p - room.bossSpot).Magnitude >= 16
			-- (never where somebody drops in)
			if room.landing and math.abs(lx - room.landing.x) < 22 and math.abs(lz - room.landing.z) < 22 then
				clear = false
			end
			-- (a floor of platforms: only on one, well in from its edge)
			if clear and room.islands and not room:onIsland(lx, lz, 5) then
				clear = false
			end
			-- (never at the edge of a hole, let alone over it)
			if clear and Drops.over(room.pits, lx, lz, 7) then
				clear = false
			end
			if clear and room.midSpot and (p - room.midSpot).Magnitude < 12 then
				clear = false
			end
			for _, q in room.shades or {} do
				if math.abs(lx - q.x) < q.hx and math.abs(lz - q.z) < q.hz then
					clear = false
				end
			end
			for _, box in room.blocks or {} do
				if boxDist(box, p) < 7 then
					clear = false
					break
				end
			end
			if clear then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- a sky for a whole dungeon: a dark box far above and around every room, lit from within (it
-- never needs the server's own sky, and keeps the server's sun off the floor)
-- (high: how much higher than usual, for a sky with hills in it)
local function skybox(b: any, rooms: { any }, color: Color3, horizon: Color3?, high: number?): (Vector3, Vector3)
	local first, last = rooms[1], rooms[#rooms]
	local zN, zF = first.zNear + T, last.zNear - last.D - T
	local half, top = 0, 0
	for _, room in rooms do
		half, top = math.max(half, room.W / 2 + WT), math.max(top, room.H)
	end
	local margin = 90
	local y0 = first.floorY
	local cx = first.cx
	local hang = 74
	if b.laid then
		-- (a laid-out Gate's rooms are anywhere: round them all, the tallest tower's top included)
		local x0, x1, lo, hi = math.huge, -math.huge, math.huge, -math.huge
		zN, zF = -math.huge, math.huge
		for _, room in rooms do
			x0, x1 = math.min(x0, room.cx - room.W / 2 - WT - 40), math.max(x1, room.cx + room.W / 2 + WT + 40)
			zN, zF = math.max(zN, room.zNear + T + 40), math.min(zF, room.zNear - room.D - T - 40)
			lo, hi = math.min(lo, room.floorY), math.max(hi, room.floorY + room.H)
		end
		cx, half, y0, top = (x0 + x1) / 2, (x1 - x0) / 2, lo, hi - lo
		hang = math.max(74, top + 60 + 20)
	end
	local up = high or 0
	hang += up
	local mid = V3(cx, y0 + top + 60 + up, (zN + zF) / 2)
	local size = V3(half * 2 + margin * 2, 2, (zN - zF) + margin * 2)
	local plane = b:deco(size, CFrame.new(mid), color, M.Neon, { shadow = true, name = "Sky" })
	plane:SetAttribute("Roof", true)
	local hz = horizon or pale(color, 0.12)
	local hgt = hang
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
	floor = { rgb(108, 88, 72), M.Slate },
	wall = { rgb(60, 46, 40), M.Slate },
	roof = { rgb(36, 28, 30), M.Slate },
	light = rgb(96, 208, 255),
	dress = function(b: any, room: any)
		local r = b.rand
		local rock, deep = rgb(74, 56, 46), rgb(40, 32, 34) -- (warm stone, so the blue crystal stands out of it)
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
			b:deco(V3(r(12, 22), 2.6, 1.2), base * CFrame.new(r(-4, 4), r(18, room.H - 6), -0.5) * CFrame.Angles(0.3, 0, r(-0.5, 0.5)), glow:Lerp(rock, 0.45), M.Slate, { name = "Vein" }) -- (ore in the rock, not a light)
		end)
		-- the roof comes down at its edges, and drips stone
		for side = -1, 1, 2 do
			b:deco(V3(room.W * 0.36, 9, room.D * 0.9), room:cf(side * room.W * 0.33, room.H - 4.5 - room.W * 0.18 * math.sin(0.11), room.D / 2) * CFrame.Angles(0, 0, side * 0.11), deep, M.Slate, { name = "RoofRock" })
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
		b:deco(V3(8, top - at.Y - 6, 8), CFrame.new(at.X, (top + at.Y + 6) / 2, at.Z) * CFrame.Angles(0, b.rand(0, 1.5), 0), rgb(34, 32, 42), M.Slate, { name = "RoofRock" })
		b:deco(V3(1.6, 5, 1.6), CFrame.new(at + V3(1.6, 4.4, 0.8)) * CFrame.Angles(0.5, 0, 0.3), pale(room.S.light, 0.3), M.Neon, { name = "RoofCrystal" })
		return b:deco(V3(2.4, 8, 2.4), CFrame.new(at + V3(0, 3, 0)) * CFrame.Angles(b.rand(-0.15, 0.15), 0.6, b.rand(-0.15, 0.15)), pale(room.S.light, 0.15), M.Neon, { transparency = 0.32, name = "RoofCrystal" })
	end,
	boss = function(b: any, room: any)
		-- the heart of it: a fan of great crystals against the far wall
		local r = b.rand
		for k = -3, 3 do
			local h = (room.H - 6) * (1 - math.abs(k) * 0.17) + r(-2, 2)
			b:solid(V3(3.6, h, 3.6), room:cf(k * 4.6, 0, room.D - 4.5) * CFrame.Angles(0, 0.78, 0) * CFrame.Angles(0, 0, -k * 0.07) * CFrame.new(0, h / 2 - 1, 0), room.S.light:Lerp(if k % 2 == 0 then WHITE else b.accent, 0.25), M.Neon, { transparency = 0.32, name = "GreatCrystal" })
		end
		local heart = b:deco(V3(1, 1, 1), room:cf(0, 12, room.D - 12), WHITE, M.SmoothPlastic, { transparency = 1, name = "HeartLight" })
		b:light(heart, room.S.light, 56, 2.2)
		bossRing(b, room)
	end,
}

-- MINE: the kobolds' diggings: timber frames down a tunnel, rails, carts, lanterns, seams of ore
THEMES.mine = {
	names = { halls = { "The Upper Drift", "The Cart Road", "The Timbered Gallery", "The Ore Face" }, boss = "The Deep Cut", ["break"] = "The Diggings" },
	floor = { rgb(98, 94, 92), M.Ground },
	wall = { rgb(74, 58, 46), M.Rock },
	roof = { rgb(46, 36, 30), M.Rock },
	trim = { rgb(96, 64, 36), M.Wood },
	light = rgb(255, 210, 148),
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
				if b:freePost(room, side, z, 3) then
					b:solid(V3(2.6, room.H, 2.6), room:cf(side * (room.W / 2 - 1.8), room.H / 2, z), wood, M.Wood, { name = "Timber", role = "timber_post" })
				end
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
	names = { halls = { "The Outer Yard", "The Barracks", "The Mess Hall", "The Armory" }, boss = "The War Hall", ["break"] = "The Stockade" },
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
	floor = { rgb(48, 50, 60), M.Cobblestone },
	wall = { rgb(64, 66, 78), M.Brick },
	roof = { rgb(32, 34, 42), M.Slate },
	trim = { rgb(40, 42, 52), M.Slate },
	bands = { { 17, 1.6, rgb(44, 46, 56), M.Slate } },
	light = rgb(130, 232, 204),
	door = "slab",
	dress = function(b: any, room: any)
		local r = b.rand
		local stone, bone = rgb(58, 60, 72), rgb(178, 180, 170)
		for side = -1, 1, 2 do
			b:brazier(room:cf(side * 21, 0, room.D) * CFrame.Angles(0, math.pi, 0), room.S.light, 5, 6)
		end
		local candle = rgb(255, 190, 110)
		-- piers down both sides, a rib across the vault between each pair
		b:along(room, "left", 19, function(base)
			local z = room.zNear - base.Position.Z
			for side = -1, 1, 2 do
				if b:freePost(room, side, z, 4) then
					b:solid(V3(4.5, room.H, 6), room:cf(side * (room.W / 2 - 2.25), room.H / 2, z), stone, M.Slate, { name = "Pier" })
				end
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
		b:flat(room, 0, room.D / 2, 14, room.D - 4, rgb(62, 64, 74), M.Slate)
		if room.kind == "boss" then
			-- (to the tomb: a long dark red cloth, the one warm thing in the stone)
			b:runner(room, 9, room.D - 14, rgb(106, 44, 42), rgb(150, 128, 92))
		end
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
		local stone, bone = rgb(50, 52, 62), rgb(178, 180, 170)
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
	floor = { rgb(60, 66, 62), M.Limestone },
	wall = { rgb(82, 80, 68), M.Sandstone },
	roof = { rgb(36, 42, 44), M.Slate },
	trim = { rgb(64, 64, 56), M.Sandstone },
	bands = { { -7, 3, rgb(60, 58, 48), M.Sandstone } },
	light = rgb(90, 232, 214),
	door = "slab",
	doorColor = rgb(78, 78, 68),
	doorMaterial = M.Sandstone,
	dress = function(b: any, room: any)
		local r = b.rand
		local stone, moss = rgb(78, 76, 64), rgb(66, 104, 72)
		local water = room.S.light
		-- water over everything, ankle deep (it is only seen)
		b:deco(V3(room.W, 0.12, room.D), room:cf(0, 0.28, room.D / 2), rgb(18, 52, 60), M.Glass, { transparency = 0.45, name = "Water" })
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
			b:shaft(room:at(r(-room.W / 4, room.W / 4), 0, r(24, room.D - 24)), room.H, r(8, 12), water, r(-0.1, 0.1))
		end
	end,
	hang = function(b: any, room: any, at: Vector3): BasePart
		-- a block of the old roof, hung with what glows down here
		local top = room.floorY + room.H
		b:deco(V3(9, top - at.Y - 4, 9), CFrame.new(at.X, (top + at.Y + 4) / 2, at.Z), rgb(36, 42, 44), M.Slate, { name = "RoofBlock" })
		b:deco(V3(1.2, 6, 1.2), CFrame.new(at + V3(2, 1, 1.6)), rgb(66, 104, 72), M.Grass, { name = "Moss" })
		return b:deco(V3(3.4, 3.4, 3.4), CFrame.new(at + V3(0, 2, 0)), pale(room.S.light, 0.15), M.Neon, { shape = BALL, name = "GlowBloom" })
	end,
	boss = function(b: any, room: any)
		local stone = rgb(78, 76, 64)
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
	floor = { rgb(46, 68, 96), M.Glacier },
	wall = { rgb(46, 68, 98), M.Glacier },
	roof = { rgb(26, 38, 60), M.Glacier },
	trim = { rgb(206, 230, 246), M.Ice },
	light = rgb(150, 220, 255),
	door = "slab",
	doorColor = rgb(190, 224, 246),
	doorMaterial = M.Ice,
	doorTransparency = 0.25,
	dress = function(b: any, room: any)
		local r = b.rand
		local ice, deep = rgb(150, 196, 232), rgb(44, 74, 112)
		-- pillars of clear ice down the sides, leaning as they froze; masses of it between
		b:sides(room, 17, function(base, i)
			if (i + room.index) % 2 == 0 then
				local h = r(room.H * 0.6, room.H)
				local w = r(4.6, 5.6)
				b:solid(V3(w, h, w), base * CFrame.new(0, h / 2 - 1, -4.2) * CFrame.Angles(r(-0.05, 0.05), 0.78, r(-0.05, 0.05)), pale(ice, r(0, 0.3)), M.Ice, { transparency = 0.22, name = "IcePillar" })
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
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 28), rgb(112, 136, 164), M.Snow, 0)
		end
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
		b:deco(V3(2.6, top - at.Y, 2.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.78, 0), pale(room.S.light, 0.35), M.Neon, { transparency = 0.1, name = "Icicle" })
		-- (its light at its tip, where it can reach the floor)
		return b:deco(V3(2.2, 2.2, 2.2), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { shape = BALL, transparency = 0.1, name = "Icicle", role = false })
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
				if b:freePost(room, side, z, 4) then
					b:solid(V3(4.4, room.H * 0.8, 5), room:cf(side * (room.W / 2 - 4), room.H * 0.38, z) * CFrame.Angles(0, 0, side * 0.2), resin, M.Wood, { name = "Rib" })
				end
				b:deco(V3(room.W * 0.5, 4, 4.4), room:cf(side * room.W * 0.235, room.H - 5.5, z) * CFrame.Angles(0, 0, side * -0.24), dark(resin, 0.1), M.Wood, { name = "Rib", role = "resin_beam" })
			end
		end)
		-- the roof swells; pods along the foot of the walls; honey pooled on the floor
		for k = 1, 4 do
			local s = r(16, 26)
			b:deco(V3(s, s, s), room:cf(r(-room.W / 3, room.W / 3), room.H + s * 0.22, room.D * (k - 0.5) / 4), dark(wax, r(0.25, 0.5)), M.Sandstone, { shape = BALL, name = "RoofSwell" })
		end
		-- (pods along the end walls keep well clear of the ways through them)
		local function pod(base: CFrame, i: number)
			local at = base * CFrame.new(r(4, 8), 0, -r(4.5, 6))
			b:solid(V3(7.5, 4, 4), at * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, r(-0.5, 0.5), 0), rgb(232, 214, 160), M.SmoothPlastic, { shape = CYL, transparency = 0.15, name = "Pod" })
			if i % 2 == 0 then
				b:glow((at * CFrame.new(0, 2, 0)).Position, 1.6, honey, 28, 1.3, BALL)
			end
			b:disc((base * CFrame.new(r(-6, 0), 0, -r(5, 7))).Position, r(6, 9), honey, M.Neon, 0.35)
		end
		b:sides(room, 26, pod)
		b:ends(room, 26, pod, 27)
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
		b:runner(room, 15, room.D - 2, cloth, gold, M.Metal)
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
	floor = { rgb(42, 48, 66), M.Snow },
	wall = { rgb(50, 66, 94), M.Glacier },
	trim = { rgb(176, 204, 236), M.Ice },
	light = rgb(176, 204, 255),
	bright = 3,
	sky = true,
	skybox = snowSky,
	door = "light",
	dress = function(b: any, room: any)
		local r = b.rand
		local ice, rock, bark = rgb(64, 88, 116), rgb(40, 46, 62), rgb(46, 38, 38)
		local snow = rgb(110, 122, 144)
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
			-- (a way in or on may open in the middle of a side: then they stand beside it, or nowhere)
			local size = r(7, 10)
			for _, along in { 0.5, 0.38, 0.62 } do
				if b:freePost(room, sx, room.D * along, 6) then
					b:crystals(room:at(sx * (room.W / 2 - 5), 0, room.D * along), size, b.accent, 40, true)
					break
				end
			end
		end
		for _ = 1, 5 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 30), rgb(62, 70, 92), M.Snow, 0)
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
	local mid, size = skybox(b, rooms, rgb(28, 12, 30), rgb(96, 44, 52))
	local r = b.rand
	for side = -1, 1, 2 do
		for k = 1, 3 do
			b:deco(V3(8, r(8, 14), size.Z * r(0.3, 0.5)), CFrame.new(mid.X + side * (size.X / 2 - 14 - k * 6), mid.Y - 30 - k * 9, mid.Z + r(-60, 60)), rgb(176, 112, 100), M.Neon, { transparency = 0.6, name = "Cloud" })
		end
	end
end
THEMES.ridge = {
	names = { halls = { "The Goat Path", "The Wind Stair", "The Bone Ledge", "The High Shelf" }, boss = "The Eyrie", ["break"] = "The Ledge" },
	floor = { rgb(32, 26, 30), M.Slate },
	wall = { rgb(30, 24, 28), M.Rock },
	trim = { rgb(156, 112, 88), M.Rock },
	light = rgb(255, 176, 150),
	bright = 3,
	sky = true,
	skybox = ridgeSky,
	dress = function(b: any, room: any)
		local r = b.rand
		local rock, wood = rgb(42, 33, 37), rgb(74, 58, 46)
		-- spires of rock all round, taller than the walls, leaning the way the wind goes
		b:allWalls(room, 14, function(base, i, _n, side)
			local h = r(room.H * 0.6, room.H + 14)
			local w = r(7, 11)
			-- (the taller, the less it leans: its foot stays by the wall)
			local lean = math.min(1, 44 / h)
			b:solid(V3(w, h, r(5, 7)), base * CFrame.new(r(-1.5, 1.5), h / 2 - 2, -4) * CFrame.Angles(r(-0.04, 0.1) * lean, r(-0.25, 0.25), r(0.02, 0.12) * lean), rock:Lerp(BLACK, r(0, 0.35)), M.Slate, { name = "Spire" })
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

-- ── terrain: what stands in a room's open floor ─────────────────────────────
-- A hall of pillars (with low cover between them), a ledge down one side with ramps up to it,
-- deep piers that make alcoves of both sides, outcrops in a wide cavern. Everything here is
-- solid, marked Terrain = true and listed in room.blocks (a box each), so spawns keep clear of
-- it, the dungeon knows where it stands (layout.rooms[i].obstacles: circles a monster steers
-- round; .ledge: the high ground and its ramps) and the checks know it is meant to be there.
-- The way through a room (12 studs either side of its middle, end to end) is always left open.
local LANE = 14
local function mark(room: any, p: BasePart): BasePart
	p:SetAttribute("Terrain", true)
	table.insert(room.blocks, { cf = p.CFrame, half = p.Size / 2, part = p })
	return p
end

-- each place's pillar (floor to roof, or standing tall under a sky) and its low cover
local PIECES: { [string]: { pillar: string, cover: string } } = {
	cavern = { pillar = "rock", cover = "rock" }, mine = { pillar = "rock", cover = "crate" }, nest = { pillar = "rock", cover = "egg" },
	fort = { pillar = "log", cover = "crate" }, crypt = { pillar = "pier", cover = "coffin" }, ruin = { pillar = "column", cover = "block" },
	grove = { pillar = "trunk", cover = "rock" }, ice = { pillar = "ice", cover = "icerock" }, forge = { pillar = "dwarf", cover = "ingots" },
	hive = { pillar = "stalk", cover = "pod" }, throne = { pillar = "marble", cover = "block" }, snowfield = { pillar = "monolith", cover = "icerock" },
	ridge = { pillar = "spire", cover = "rock" }, lair = { pillar = "basalt", cover = "rock" }, street = { pillar = "barrier", cover = "barrier" },
}
local function pillar(b: any, room: any, at: Vector3)
	local S = room.S
	local kind = (S.ownPieces and S.ownPieces.pillar) or (PIECES[b.theme] or PIECES.cavern).pillar
	local H = room.H
	local r = b.rand
	local stone, mat = trimOf(S)
	local p: BasePart
	if type(kind) == "function" then
		p = kind(b, room, at)
	elseif kind == "rock" then
		p = b:solid(V3(9, H + 2, 9), CFrame.new(at + V3(0, H / 2, 0)) * CFrame.Angles(0, r(0, 1.5), 0), pale(S.wall[1], 0.06), S.wall[2], { name = "Rock" })
	elseif kind == "log" then
		p = b:post(at, H, 6, rgb(90, 60, 36), M.Wood, { name = "Log" })
	elseif kind == "pier" then
		p = b:solid(V3(6, H, 6), CFrame.new(at + V3(0, H / 2, 0)), stone, mat, { name = "Pier" })
	elseif kind == "column" then
		p = b:post(at, H, 6.4, rgb(140, 138, 118), M.Sandstone, { name = "Column", role = "column_round" })
	elseif kind == "trunk" then
		p = b:post(at, H, 11, rgb(74, 58, 44), M.Wood, { name = "Trunk" })
	elseif kind == "ice" then
		p = b:solid(V3(7, H, 7), CFrame.new(at + V3(0, H / 2, 0)) * CFrame.Angles(0, r(0, 1.5), 0), rgb(176, 214, 236), M.Ice, { transparency = 0.15, name = "IcePillar" })
	elseif kind == "dwarf" then
		p = b:solid(V3(7, H, 7), CFrame.new(at + V3(0, H / 2, 0)), stone, mat, { name = "Pillar", role = "pillar_dwarf" })
	elseif kind == "stalk" then
		p = b:post(at, H, 6, rgb(176, 120, 44), M.SmoothPlastic, { name = "Stalk" })
	elseif kind == "marble" then
		p = b:post(at, H, 6.4, rgb(58, 52, 66), M.Marble, { name = "Pillar", role = "pillar_marble" })
	elseif kind == "monolith" then
		p = b:solid(V3(7, 26, 6), CFrame.new(at + V3(0, 13, 0)) * CFrame.Angles(0, r(0, 1.5), 0), rgb(186, 220, 240), M.Ice, { transparency = 0.1, name = "Monolith", role = "ice_monolith" })
	elseif kind == "spire" then
		p = b:solid(V3(8, 30, 8), CFrame.new(at + V3(0, 15, 0)) * CFrame.Angles(0, r(0, 1.5), 0), rgb(96, 82, 80), M.Slate, { name = "Spire" })
	elseif kind == "basalt" then
		p = b:post(at, H, 7, rgb(48, 44, 48), M.Basalt, { name = "Basalt" })
	else
		p = b:solid(V3(10, 3.4, 2.4), CFrame.new(at + V3(0, 1.7, 0)), rgb(196, 196, 190), M.Concrete, { name = "Barrier" })
	end
	return mark(room, p)
end
local function cover(b: any, room: any, at: Vector3, yaw: number)
	local S = room.S
	local kind = (S.ownPieces and S.ownPieces.cover) or (PIECES[b.theme] or PIECES.cavern).cover
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local p: BasePart
	if type(kind) == "function" then
		p = kind(b, room, cf)
	elseif kind == "crate" then
		p = b:solid(V3(8, 4.4, 4.4), cf * CFrame.new(0, 2.2, 0), rgb(112, 82, 50), M.WoodPlanks, { name = "Crate" })
	elseif kind == "egg" then
		p = b:solid(V3(5.4, 5.4, 5.4), cf * CFrame.new(0, 2.2, 0), rgb(214, 220, 190), M.SmoothPlastic, { shape = BALL, name = "EggSac" })
	elseif kind == "coffin" then
		p = b:solid(V3(11, 3.6, 5), cf * CFrame.new(0, 1.8, 0), rgb(70, 74, 88), M.Slate, { name = "Coffin", role = "coffin" })
	elseif kind == "block" then
		p = b:solid(V3(9, 4.4, 4.4), cf * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, 0.06), dark(S.wall[1], 0.1), S.wall[2], { name = "RoofBlock" })
	elseif kind == "icerock" then
		p = b:solid(V3(9, 4.4, 6), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0.08, 0, -0.06), rgb(190, 224, 240), M.Glacier, { name = "Rock" })
	elseif kind == "ingots" then
		p = b:solid(V3(7, 3.4, 4.4), cf * CFrame.new(0, 1.7, 0), rgb(150, 120, 80), M.Metal, { name = "Ingots" })
	elseif kind == "pod" then
		p = b:solid(V3(6, 4.6, 6), cf * CFrame.new(0, 2.3, 0), rgb(214, 170, 90), M.SmoothPlastic, { name = "Pod" })
	elseif kind == "barrier" then
		p = b:solid(V3(10, 3.4, 2.4), cf * CFrame.new(0, 1.7, 0), rgb(196, 196, 190), M.Concrete, { name = "Barrier" })
	else
		p = b:solid(V3(9, 4.6, 6), cf * CFrame.new(0, 1.9, 0) * CFrame.Angles(0.08, 0, -0.06), pale(S.wall[1], 0.04), S.wall[2], { name = "Rock" })
	end
	return mark(room, p)
end

-- what a room's shape puts in it, decided before it is dressed (so the dressing along a wall
-- knows to stand on a ledge, or to leave room for a pier): room.plan
local function planTerrain(room: any, rand: any)
	if room.wide then
		return -- (a ride: DungeonRide.build puts what stands on it)
	end
	local W, D = room.W, room.D
	local plan = { pillars = {}, covers = {} }
	room.plan = plan
	room.cuts = cutting ~= nil and cutting[room.S] == true
	Drops.fit(room)
	local shape = room.shape
	if room.isle then
		-- (a floor of platforms: what stands on them was laid out with them, and stands well inside their edges)
		for name, r in { pillars = 5, covers = 6 } do
			for _, q in room.isle.plan[name] do
				if math.abs(q.x) >= LANE + r - 2 and room:onIsland(q.x, q.z, r) then
					table.insert(plan[name], q)
				end
			end
		end
		return
	end
	local function free(x: number, z: number, r: number): boolean
		if math.abs(x) < LANE + r or math.abs(x) > W / 2 - BAND - 10 - r or z < 30 + r or z > D - 26 - r then
			return false
		end
		if room.index == 1 and z < 56 then
			return false
		end
		if room.midSpot then
			local m = room.zNear - room.midSpot.Z
			if math.abs(z - m) < 26 and math.abs(x) < 30 then
				return false
			end
		end
		return true
	end
	-- A FLOOR THAT ENDS IN PLACES: what stands in it stands on the floor there is, where the holes aren't
	if room.pits then
		local function firmAt(x: number, z: number, r: number): boolean
			return free(x, z, r) and Drops.over(room.pits, x, z, r + 9) == nil
		end
		for _, sx in { -1, 1 } do
			for _, k in { 0.16, 0.33, 0.5, 0.67, 0.84 } do
				local x, z = sx * W * 0.26, D * k
				if firmAt(x, z, 6) then
					table.insert(if math.abs(k - 0.5) < 0.2 and k ~= 0.5 then plan.covers else plan.pillars, { x = x, z = z, yaw = sx * 0.5 })
				end
			end
		end
		return
	end
	-- A BOSS'S ROOM: high ground down one side, two ramps up. A wave along the floor and what the floor
	-- itself does pass under whoever stands there; the boss can come up after you (server/Dungeon)
	if room.kind == "boss" and shape ~= "arena" and not room.islands and not room.annex and W >= 118 and D >= 118
		and not (room.gaps and (#(room.gaps.left or {}) > 0 or #(room.gaps.right or {}) > 0)) then
		local side = if rand() < 0.5 then 1 else -1
		-- (a wide room's stands out from the wall, with a way round behind it under an arcade)
		local wide = W >= 214
		plan.ledge = { side = side, inset = if wide then 20 else nil, depth = if wide then 24 else math.clamp(math.floor(W * 0.12), 14, 22), h = if wide then 7 else 5, run = if wide then 21 else 15, z0 = D * 0.24, z1 = D * 0.64, ramps = { D * 0.24 + 9, D * 0.64 - 9 }, plain = true }
		-- low cover between the door and the boss: something to fight round on the open floor
		for k, c in { { -0.17, 0.3 }, { 0.17, 0.3 }, { -0.21, 0.5 }, { 0.21, 0.5 } } do
			if c[1] * side < 0 or not wide then
				table.insert(plan.covers, { x = c[1] * W, z = c[2] * D, yaw = (if k % 2 == 0 then -1 else 1) * 0.5 })
			end
		end
		local wallSide = if side < 0 then "left" else "right"
		local L = plan.ledge
		room.wallAt = function(s: string, along: number): number?
			return if not L.inset and s == wallSide and along >= L.z0 and along <= L.z1 then L.h else nil
		end
		return
	end
	local function free0(x: number, z: number): boolean
		for _, h in { room.landing or false, room.hole or false } do
			if h and math.abs(x - h.x) < 24 and math.abs(z - h.z) < 24 then
				return false
			end
		end
		return true
	end
	-- THE GROUNDS (a court, a room of a maze, a floor of a tower): these are half of all halls from E to B, and each
	-- kind of them was the same room every time. Five ways to stand one up, taken in turn through a Gate, so the
	-- next hall is never the last one again: pillars at its corners, a ring of low stones, two slanting files, a
	-- high side with ramps, a broken wall across it.
	local quiet = room.event == "vault" or room.event == "rest" or room.event == "rescue" or room.annex
	if cutting and (shape == "court" or ((shape == "cell" or shape == "storey") and not (cutting[room.S] and Spaces.fits(room)))) and not quiet and not room.islands then
		cutting.turn = (cutting.turn or 0) + 1
		local way = DungeonBuilder.GROUNDS[1 + ((cutting.start or 0) + cutting.turn * (cutting.stride or 1)) % #DungeonBuilder.GROUNDS]
		local gaps = room.gaps or {}
		local sideWay = #(gaps.left or {}) > 0 or #(gaps.right or {}) > 0
		-- (a small room, as in a maze at E and D: one thing wide from the way through to the wall, so what stands
		-- there is moved in until it fits; it used to be left out, and every such room was the same bare floor)
		local snug = W < 118
		-- (and where the place has great things of its own to stand there, one side is left for one: DungeonStands)
		local kept = if snug and Stands.fits({ theme = room.place or cutting.theme }, room) then (if cutting.turn % 2 == 0 then 1 else -1) else 0
		-- (a side with no way through it can carry the high ground)
		local high: number? = nil
		if way == "high" and W >= 118 and D >= 118 then
			local first = if cutting.turn % 2 == 0 then 1 else -1
			for _, s in { first, -first } do
				if not high and #(gaps[if s < 0 then "left" else "right"] or {}) == 0 then
					high = s
				end
			end
		end
		if way == "high" and not high then
			way = "clumps"
		end
		local set = {}
		local function put(list: { any }, x: number, z: number, r: number, yaw: number?)
			if snug and x * kept > 0 then
				return
			elseif snug then
				local edge = W / 2 - BAND - 10 - r
				x = math.sign(x) * math.clamp(math.abs(x), LANE + r, math.max(LANE + r, edge))
				z = math.clamp(z, math.max(30 + r, if room.index == 1 then 56 else 0), math.max(56, D - 26 - r))
			end
			local open = if snug then #(gaps[if x < 0 then "left" else "right"] or {}) > 0 else sideWay
			if not free(x, z, r) or not free0(x, z) or (open and math.abs(z - D / 2) < 13 + r) then
				return
			end
			for _, q in set do
				if (q.x - x) ^ 2 + (q.z - z) ^ 2 < 17 ^ 2 then
					return
				end
			end
			local one = { x = x, z = z, yaw = yaw }
			table.insert(set, one)
			table.insert(list, one)
		end
		if way == "high" and high then
			local L = { side = high, depth = math.clamp(math.floor(W * 0.12), 14, 22), h = 5, run = 15, z0 = math.max(D * 0.24, if room.index == 1 then 58 else 0), z1 = D * 0.78, plain = true }
			L.ramps = { L.z0 + 10, L.z1 - 10 }
			plan.ledge = L
			local wallSide = if high < 0 then "left" else "right"
			room.wallAt = function(s: string, along: number): number?
				return if s == wallSide and along >= L.z0 and along <= L.z1 then L.h else nil
			end
			for k = -1, 1, 2 do
				put(plan.pillars, -high * W * 0.27, D / 2 + k * D * 0.22, 6)
			end
			put(plan.covers, -high * W * 0.2, D * 0.5, 5, high * 0.4)
		elseif snug and (way == "files" or way == "wall") then
			local side = if cutting.turn % 2 == 0 then 1 else -1
			for k = -1, 1 do
				if way == "files" then
					-- (one file down one side, low stones down the other)
					put(plan.pillars, side * W * 0.22, D * (0.5 + k * 0.2), 6)
					if k ~= 0 then
						put(plan.covers, -side * W * 0.22, D * (0.5 + k * 0.12), 5, k * 0.5)
					end
				elseif k ~= 0 then
					-- (a gate of two pillars, and what fell of it before it)
					put(plan.pillars, k * W * 0.2, D * (0.5 + side * 0.18), 6)
					put(plan.covers, k * W * 0.2, D * (0.5 - side * 0.14), 5, k * 0.2)
				end
			end
		elseif way == "ring" then
			local R = math.min(W, D) * 0.28
			for _, deg in { 48, 90, 132 } do
				for s = -1, 1, 2 do
					local a = math.rad(deg) * s
					put(plan.covers, math.sin(a) * R, D / 2 - math.cos(a) * R, 5, -a)
				end
			end
		elseif way == "files" then
			for k = -1, 1 do
				put(plan.pillars, -W * (0.25 + k * 0.055), D * (0.5 + k * 0.2), 6)
				put(plan.pillars, W * (0.25 - k * 0.055), D * (0.5 + k * 0.2), 6)
			end
		elseif way == "wall" then
			local z = D * (if not sideWay then 0.5 elseif cutting.turn % 2 == 0 then 0.33 else 0.67)
			for s = -1, 1, 2 do
				put(plan.covers, s * (LANE + 8), z + s * 2, 5, s * 0.12)
				put(plan.covers, s * (LANE + 26), z - s * 2, 5, -s * 0.1)
				put(plan.pillars, s * (LANE + 44), z, 6)
			end
		else -- (the corners, or two clumps of three)
			for sx = -1, 1, 2 do
				if way == "clumps" then
					local z = D * (0.5 + sx * 0.18)
					put(plan.pillars, sx * W * 0.22, z - 9, 6)
					put(plan.pillars, sx * W * 0.3, z + 9, 6)
					put(plan.covers, -sx * W * 0.24, z, 5, sx * 0.5)
				else
					for sz = -1, 1, 2 do
						put(plan.pillars, sx * W * 0.27, D / 2 + sz * D * 0.25, 6)
					end
					put(plan.covers, sx * W * 0.15, D / 2 + sx * D * 0.1, 5, sx * 0.6)
				end
			end
		end
		room.ground = way
		if shape == "court" or way == "high" then
			return
		end
		DungeonBuilder.planOutline(room, rand)
		return
	end
	if shape == "court" or shape == "hub" then
		-- (rooms with ways through on any side: four pillars well in from the walls, low cover between)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local x, z = sx * W * 0.27, D / 2 + sz * D * 0.25
				if free(x, z, 6) and free0(x, z) and rand() < 0.86 then
					table.insert(plan.pillars, { x = x, z = z })
				end
			end
			local x, z = sx * W * (0.12 + rand() * 0.06), D / 2 + (rand() - 0.5) * D * 0.3
			if free(x, z, 5) and free0(x, z) then
				table.insert(plan.covers, { x = x, z = z, yaw = sx * 0.6 })
			end
		end
		return
	end
	local open = room.kind == "halls" and not room.event and not room.midSpot and not room.annex and not room.islands
	local broad = shape == "hall" or shape == "gallery" or shape == "cavern"
	local junction = room.gaps and (#(room.gaps.left or {}) > 0 or #(room.gaps.right or {}) > 0)
	if open and not junction and (broad or shape == "long") and W >= 160 and D >= 166 and rand() < 0.34 then
		-- A freestanding terrace divides the hall into a high firing line,
		-- a sheltered back way and an open court opposite the ramps.
		local side = if rand() < 0.5 then 1 else -1
		local z0 = math.max(if room.index == 1 then 58 else 36, D * 0.2)
		local z1 = D - math.max(36, D * 0.2)
		local depth = math.min(26, math.floor(W * 0.115))
		plan.ledge = { side = side, inset = 22, depth = depth, h = 7, run = 21,
			z0 = z0, z1 = z1, ramps = { z0 + 10, z1 - 10 } }
		plan.ribs = {}
		local n = math.clamp(math.floor((z1 - z0) / 35), 2, 5)
		for j = 0, n do
			local z = z0 + (z1 - z0) * j / n
			local x = -side * (W * 0.33 - math.sin(math.pi * j / n) * 19)
			if free(x, z, 7) then
				table.insert(plan.pillars, { x = x, z = z })
				table.insert(plan.ribs, { x = x, z = z })
			end
			if j > 0 and j < n and free(x - side * 20, z, 7) then
				table.insert(plan.covers, { x = x - side * 20, z = z, yaw = side * 0.55 })
			end
		end
		return -- leave the entire outer passage clear of outline buttresses
	elseif room.cuts and Spaces.fits(room) then
		-- (walls, arches and side rooms instead of files of pillars: built by DungeonSpaces)
	elseif open and W >= 130 and D >= 150 and broad then
        -- Keep the axial lane, entrances and side junctions clear. Each buttress
        -- is registered separately to leave navigable pockets and cover.
        local mode=(room.index+math.floor(W)+room.rank)%3
        local n=math.clamp(math.floor(D/56),3,6)
        plan.ribs={}
        for j=1,n do
            local z=D*j/(n+1)
            if room.index==1 and z<56 then continue end
            local width=math.min(W*.31,28+math.abs(j-(n+1)*.5)*12)
            if mode==1 then width=if j%2==0 then W*.32 else 26 end
            for side=-1,1,2 do
                local x=side*width
                if mode==2 and (if j%2==1 then 1 else -1)==side then x=side*W*.34 end
                if free(x,z,7) then
                    table.insert(plan.pillars,{x=x,z=z})
                    if j%2==0 and free(x+side*15,z+11,7) then
                        table.insert(plan.covers,{x=x+side*15,z=z+11,yaw=side*.62})
                    end
                    table.insert(plan.ribs,{x=x,z=z})
                end
            end
        end
    elseif shape == "pillars" then
        -- two files of pillars each side of the way through, low cover between them
		local rows = math.clamp(math.floor(D / 46), 2, 6)
		local a1, a2 = math.max(LANE + 10, W * 0.2), W * 0.36
		for k = 1, rows do
			local z = D * k / (rows + 1)
			for side = -1, 1, 2 do
				for _, a in { a1, a2 } do
					if free(side * a, z, 5) then
						table.insert(plan.pillars, { x = side * a, z = z })
					end
				end
				if k % 2 == 1 and free(side * (a1 + a2) / 2, z + 10, 5) then
					table.insert(plan.covers, { x = side * (a1 + a2) / 2, z = z + 10, yaw = 0 })
				end
			end
		end
	elseif shape == "cavern" or (shape == "gallery" and room.rank >= 4) then
		-- outcrops of the floor itself: cover to fight round
		local n = math.clamp(math.floor(W * D / 9000), 2, 7)
		local tries = 0
		while #plan.covers < n and tries < 60 do
			tries += 1
			local x, z = rand(-W / 2 + 24, W / 2 - 24), rand(34, D - 30)
			local ok = free(x, z, 6)
			for _, c in plan.covers do
				if math.abs(c.x - x) < 26 and math.abs(c.z - z) < 26 then
					ok = false
				end
			end
			if ok then
				table.insert(plan.covers, { x = x, z = z, yaw = rand(0, 3) })
			end
		end
	elseif shape == "ledge" then
		-- the high ground: a ledge down one side, two ramps up from the floor
		local side = if rand() < 0.5 then -1 else 1
		local depth = math.min(26+room.rank,math.floor(W*.21))
		local h = 7 + math.floor(room.rank / 2)
		local z0, z1 = D * 0.18, D * 0.82
		local run = h * 3
        -- A parallel ground route cuts behind the broken outer colonnade.
        for i=1,4 do
            local pos=D*(.14+i*.14)
            local x=-side*(W*.5-25)
            if free(x,pos,6) then table.insert(plan.pillars,{x=x,z=pos}) end
        end
        plan.ledge = { side = side, depth = depth, h = h, z0 = z0, z1 = z1, run = run, ramps = { z0 + 10, z1 - 10 } }
		local wallSide = if side < 0 then "left" else "right"
		room.wallAt = function(s: string, along: number): number?
			if s == wallSide and along >= z0 and along <= z1 then
				return h
			end
			return nil
		end
	elseif shape == "alcoves" then
		-- deep piers out from both walls: the alcoves are the bays between them
		local every = 34 * (room.spread or 1)
		local n = math.max(2, math.floor((D - 28) / every))
		local depth = 15 + room.rank
		local fins = {}
		for k = 1, n do
			table.insert(fins, 14 + (k - 0.5) * (D - 28) / n)
		end
		plan.fins = { at = fins, depth = depth }
		room.wallAt = function(_s: string, along: number): (number | boolean)?
			for _, z in fins do
				if math.abs(along - z) < 6 then
					return false
				end
			end
			return nil
		end
	end
	DungeonBuilder.planOutline(room, rand)
end

-- ── a room's outline: not every room a box ─────────────────────────────────
-- A hall can have its corners cut (an eight-sided room), its far end drawn in (an apse), rock
-- pushed out of its walls (a cave: natural places only), or its roof springing from curved
-- haunches (a vault: built places with a roof). Everything that stands in the floor is terrain
-- (mark: listed for monsters, spawns keep clear), never across the way through, never in front of
-- a way in or out; what stands along a wall leaves the cut corners and the rock alone (along).
-- room.outline = { kind, cut = { nl, nr, fl, fr }, masses = { { side, z, w, p, h } }, haunch }
local NATURAL = {}
for _, name in { "Rock", "Slate", "Basalt", "Ground", "Glacier", "Ice", "Sand", "Sandstone", "Mud", "LeafyGrass", "Grass", "Limestone", "Pebble", "CrackedLava", "Salt", "Snow" } do
	local ok, m = pcall(function()
		return (M :: any)[name]
	end)
	if ok and m then
		NATURAL[m] = true
	end
end
DungeonBuilder.OUTLINES = { "octagon", "apse", "cave", "vault" }
local NO_OUTLINE = { court = true, hub = true, ledge = true, alcoves = true, corridor = true, gauntlet = true, islands = true, rules = true, arena = true }
-- The central lane stays clear for parties and the stone door. Trunks enter the same
-- broad phase as pillars, so the spawn sampler and steering agree on cover.
function DungeonBuilder.grove(b,room)
 local bark,needle=rgb(60,45,47),rgb(29,76,64)
 for side=-1,1,2 do
  for i=1,12 do
   local z=room.D*(i-.35)/12
   for row=1,2 do
    local x=side*(if row==1 then room.W/2-9 else 33+((i*31+side*9)%47))
    if row==2 and i%3==0 then continue end
    local pos=room:at(x,0,z+row*3-5)
    local ht=28+(i*17+row*13+side*8)%27
    local tint=needle:Lerp(rgb(80,125,80),ht%11/17)
    local trunk=mark(room,b:post(pos,ht,5+ht%4,bark,M.Wood,{name="OldCedar",cover=true}))
    for k=1,3 do
     local diam=38-6*k+ht%6
     b:deco(V3(diam,13,diam*.87),CFrame.new(pos+V3(side*(k-2)*2,ht-15+k*7,0))*CFrame.Angles(.08,k,.09*side),tint:Lerp(rgb(140,190,113),.09*k),M.LeafyGrass,{shape=BALL,name="CedarCrown",shadow=k==2})
    end
    if row==1 then
     b:deco(V3(18,ht+12,31),CFrame.new(pos+V3(side*7,ht*.44,0))*CFrame.Angles(.05,i*.09,side*.09),rgb(40,58,60),M.Rock,{name="Ravine"})
    else
     b:disc(pos,16,rgb(45,80,56),M.Grass,.08)
    end
   end
  end
 end
 for i=1,7 do
  local p=room:at((if i%2==0 then -1 else 1)*13,0,i*room.D/8)
  b:glow(p+V3(0,2,0),1.1,rgb(255,199,106),17,1,BALL)
 end
end

function DungeonBuilder.planOutline(room: any, rand: any)
	local S = room.S
	if (room.kind ~= "halls" and room.kind ~= "boss") or room.annex or room.islands or not S or S.sideWalls or NO_OUTLINE[room.shape or ""] then
		return
	end
	if room.event == "corridor" or room.event == "quiet" or room.event == "rules" or room.event == "gauntlet" then
		return
	end
	local W, D, H = room.W, room.D, room.H
	if W < 90 or D < 90 then
		return
	end
	local natural = NATURAL[S.wall[2]] == true
	local roll = rand()
	local kind
	if natural then
		kind = if roll < 0.4 then "cave" elseif roll < 0.65 then "octagon" elseif roll < 0.82 then "apse" else "cave"
	else
		kind = if roll < 0.3 then "octagon" elseif roll < 0.5 then "apse" elseif roll < 0.78 then "vault" else "octagon"
		if kind == "vault" and S.sky then
			kind = "octagon"
		end
	end
	if not kind then
		return
	end
	local base = math.clamp(math.min(W, D) * 0.2, 18, 36)
	local cut = { nl = base, nr = base, fl = base, fr = base }
	if kind == "apse" then
		local deep = math.clamp(math.min(W * 0.3, D * 0.3), 24, 48)
		cut = { nl = if rand() < 0.5 then 0 else base * 0.6, nr = 0, fl = deep, fr = deep }
		cut.nr = cut.nl
	elseif kind == "vault" then
		cut = { nl = 0, nr = 0, fl = 0, fr = 0 }
		if rand() < 0.5 then
			cut = { nl = base * 0.8, nr = base * 0.8, fl = base * 0.8, fr = base * 0.8 }
		end
	end
	-- Alternating shoulders open opposite flanking pockets. The same clearance
    -- checks below protect side entrances and reserved terrain.
    if room.kind=="halls" and not room.event and not room.midSpot and kind~="vault" and W>=114 and D>=110 then
        local deep=math.min(57,W*.32,D*.32)
        local small=math.max(12,base*.62)
        local pattern=(room.index+math.floor(W/9))%4
        if pattern==0 then
            cut={nl=deep,nr=small,fl=small,fr=deep}
        elseif pattern==1 then
            cut={nl=small,nr=deep,fl=deep,fr=small}
        elseif pattern==2 and natural then
            cut={nl=small,nr=small,fl=deep,fr=deep}
        end
    end
    -- (never in front of a way in or out: a cut stops short of every gap in its two walls)
	local gaps = room.gaps
	local function gapsOn(side: string): { number }
		if gaps then
			return gaps[side] or {}
		end
		return if side == "near" or side == "far" then { 0 } else {}
	end
	local room1 = room.index == 1
	local function limit(key: string, endSide: string, wallSide: string, sx: number, atFar: boolean)
		local c = cut[key]
		for _, g in gapsOn(endSide) do
			-- (along the end wall: the gap's distance from this corner)
			c = math.min(c, W / 2 - sx * g - OW / 2 - 9)
		end
		for _, g in gapsOn(wallSide) do
			local fromCorner = if atFar then D - g else g
			c = math.min(c, fromCorner - OW / 2 - 9)
		end
		-- (and clear of what the room's own plan stands in its floor)
		local plan = room.plan or {}
		for _, list in { plan.pillars or {}, plan.covers or {} } do
			for _, q in list do
				local edge = (W / 2 - sx * q.x) + (if atFar then D - q.z else q.z)
				c = math.min(c, edge - 9 * 1.42 - 4)
			end
		end
		cut[key] = if c >= 12 then c else 0
	end
	limit("nl", "near", "left", -1, false)
	limit("nr", "near", "right", 1, false)
	limit("fl", "far", "left", -1, true)
	limit("fr", "far", "right", 1, true)
	local masses = {}
	if natural then
		-- rock pushed out of both side walls, between the corners
		for _, sx in { -1, 1 } do
			local side = if sx < 0 then "left" else "right"
			local z0 = (if sx < 0 then cut.nl else cut.nr) + 16
			local z1 = D - (if sx < 0 then cut.fl else cut.fr) - 16
			local n = math.clamp(math.floor((z1 - z0) / 38), 1, 6)
			for k = 1, n do
				local z = z0 + (k - 0.5) * (z1 - z0) / n + rand(-6, 6)
				local w = rand(14, 24)
				local pr = rand(8, math.min(22, W * 0.12))
				local ok = true
				for _, g in gapsOn(side) do
					if math.abs(g - z) < w / 2 + OW / 2 + 8 then
						ok = false
					end
				end
				if room1 and z < 60 then
					ok = false
				end
				local plan = room.plan or {}
				for _, list in { plan.pillars or {}, plan.covers or {} } do
					for _, q in list do
						if (W / 2 - sx * q.x) < pr + 14 and math.abs(q.z - z) < w / 2 + 12 then
							ok = false
						end
					end
				end
				if ok then
					table.insert(masses, { side = side, sx = sx, z = z, w = w, p = pr, h = rand(math.min(22, H * 0.5), H * 0.85), yaw = rand(-0.2, 0.2) })
				end
			end
		end
	end
	local any = #masses > 0 or kind == "vault"
	for _, c in cut do
		if c > 0 then
			any = true
		end
	end
	if not any then
		return
	end
	room.outline = { kind = kind, cut = cut, masses = masses, haunch = if kind == "vault" then math.clamp(H * 0.24, 8, 14) else nil, natural = natural }
end
-- (along a wall: is this spot taken by the outline? s as Builder:along measures it)
local function outlineBusy(room: any, side: string, s: number): boolean
	local o = room.outline
	if not o then
		return false
	end
	local c = o.cut
	local W, D = room.W, room.D
	if side == "left" then
		if (c.nl > 0 and s < c.nl + 5) or (c.fl > 0 and s > D - c.fl - 5) then
			return true
		end
	elseif side == "right" then
		if (c.nr > 0 and s < c.nr + 5) or (c.fr > 0 and s > D - c.fr - 5) then
			return true
		end
	elseif side == "near" then
		if (c.nl > 0 and s < c.nl + 5) or (c.nr > 0 and s > W - c.nr - 5) then
			return true
		end
	else
		if (c.fl > 0 and s < c.fl + 5) or (c.fr > 0 and s > W - c.fr - 5) then
			return true
		end
	end
	for _, m in o.masses do
		if m.side == side and math.abs(s - m.z) < m.w / 2 + 5 then
			return true
		end
	end
	return false
end
DungeonBuilder.outlineBusy = outlineBusy

local function buildOutline(b: any, room: any)
	local o = room.outline
	if not o then
		return
	end
	local S = room.S
	local W, D, H = room.W, room.D, room.H
	local r = b.rand
	local stone, smat = trimOf(S)
	local t = 6
	-- (its four lamps don't count against the room's own: what it dresses after keeps its lights)
	local glows = b.glows
	-- the cut corners: a wall across each, floor to roof (rock, in a cave)
	for key, c in o.cut do
		if c > 0 then
			local sx = if key == "nl" or key == "fl" then -1 else 1
			local far = key == "fl" or key == "fr"
			local sz = if far then -1 else 1
			local zc = if far then D else 0
			local ax, az = sx * (W / 2 - c), zc
			local bx, bz = sx * W / 2, zc + sz * c
			local mx, mz = (ax + bx) / 2, (az + bz) / 2
			local inv = 1 / math.sqrt(2)
			local nx, nz = sx * inv, -sz * inv -- (toward the corner)
			local cx, cz = mx + nx * t / 2, mz + nz * t / 2
			local yaw = math.atan2(sz, sx)
			local len = c * math.sqrt(2) + t * 1.4
			local cf = room:cf(cx, H / 2 - 1, cz) * CFrame.Angles(0, yaw, 0)
			if o.kind == "cave" then
				local rock = b:solid(V3(len, H + 2, t + 4), cf * CFrame.Angles(r(-0.04, 0.04), r(-0.06, 0.06), r(-0.03, 0.03)), pale(S.wall[1], 0.03), S.wall[2], { name = "Rock" })
				mark(room, rock)
				-- (a glow in the rock: the corner isn't left in the dark)
				b:glow(room:at(mx - nx * 4, 10, mz - nz * 4), 1.2, Landmarks.second(S.light), 40, 1.6, BALL, "flame")
			else
				mark(room, b:solid(V3(len, H + 2, t), cf, S.wall[1], S.wall[2], { name = "CornerWall", role = false }))
				-- (a plinth along its foot, in the place's trim, and a light on it)
				b:deco(V3(len - t, 1.6, 1.2), room:cf(mx - nx * 0.5, 0.8, mz - nz * 0.5) * CFrame.Angles(0, yaw, 0), stone, smat, { name = "Course" })
				local face = CFrame.new(room:at(mx - nx * 0.2, 0, mz - nz * 0.2)) * CFrame.Angles(0, math.atan2(sx, sz), 0)
				b:torch(face, Landmarks.second(S.light), 12, 0.6)
			end
		end
	end
	-- rock pushed out of the walls
	for _, m in o.masses do
		local x = m.sx * (W / 2 - m.p / 2 + 1.5)
		local cf = room:cf(x, m.h / 2 - 1, m.z) * CFrame.Angles(r(-0.05, 0.05), m.yaw, r(-0.06, 0.06))
		mark(room, b:solid(V3(m.p + 3, m.h, m.w), cf, pale(S.wall[1], r(0, 0.06)), S.wall[2], { name = "Rock" }))
        -- Broken strata follow the footprint of the solid rock. Only the core collides.
        for j=1,3 do
            local band=cf*CFrame.new(-m.sx*.8,m.h*(j-2)*.31,0)*CFrame.Angles(.08*m.sx,.08*(2-j),.06*m.sx)
            b:deco(V3(m.p+4,m.h*.33,m.w*(1+j*.034)),band,if j==2 then dark(S.wall[1],.18) else pale(S.wall[1],.085*j),S.wall[2],{name="Shelf"})
            if j==2 then
                b:deco(V3(.32,.28,m.w*.9),band*CFrame.new(-m.sx*(m.p*.5+2.1),m.h*.14,0),S.light:Lerp(S.wall[1],.45),M.Slate,{name="MineralSeam"})
            end
        end
    end
    -- a vaulted roof: curved haunches down both long walls, a course at their foot
	local a = o.haunch
	if a then
		for _, sx in { -1, 1 } do
			local pos = room:at(sx * (W / 2 - a / 2), H - a / 2, D / 2)
			local cf = CFrame.fromMatrix(pos, V3(0, 0, sx), V3(0, -1, 0), V3(sx, 0, 0))
			b:deco(V3(D, a, a), cf, (S.roof or S.wall)[1], (S.roof or S.wall)[2], { wedge = true, name = "Haunch", role = false })
			b:deco(V3(1, 1.4, D), room:cf(sx * (W / 2 - 0.5), H - a - 0.7, D / 2), stone, smat, { name = "Course" })
		end
	end
	b.glows = glows
end

local function buildTerrain(b: any, room: any)
	local plan = room.plan
	if not plan then
		return
	end
	local S = room.S
	local W, D, H = room.W, room.D, room.H
	local stone, mat = trimOf(S)
	for _,rib in (if S.sky then {} else plan.ribs or {}) do -- (a vault where there is a roof: under a sky it was three slabs in the air)
        local side=math.sign(rib.x)
        local span=math.abs(rib.x)
        local rise=math.min(H*.29,15)
        local base=room:cf(rib.x,H-rise,rib.z)
        if NATURAL[S.wall[2]] then
            for j=1,3 do
                local len=rise*(1.07-.18*j)
                b:deco(V3(9,len,11),room:cf(rib.x-side*(j-1)*6,H-len*.46,rib.z)*CFrame.Angles(math.pi,j*.7,side*.27),pale(S.wall[1],j*.035),S.wall[2],{wedge=true,name="Flowstone"})
            end
            b:deco(V3(2,7,2),base*CFrame.Angles(.16,.6,side*.37),S.light,M.Neon,{name="Crystal tip",transparency=.3})
        else
            local len=math.sqrt(span*span+rise*rise)
            b:deco(V3(11,3,10),base,stone,mat,{name="Springer"})
            b:deco(V3(len+1,3.4,5),room:cf(rib.x/2,H-rise*.5-1,rib.z)*CFrame.Angles(0,0,-side*math.atan(rise/span)),stone,mat,{name="Raking vault"})
            b:deco(V3(8,.5,8),base*CFrame.new(0,-1.7,0),S.light:Lerp(stone,.4),M.SmoothPlastic,{name="Capital trim"})
        end
    end
    for k, p in plan.pillars do
        local at = room:at(p.x, 0, p.z)
		pillar(b, room, at)
		-- (every other one carries a light, turned to the way through)
		if k % 2 == 0 and b.theme ~= "street" then -- (a street's are barriers: too low for one)
			local toLane = if p.x > 0 then math.pi / 2 else -math.pi / 2
			local face = CFrame.new(at) * CFrame.Angles(0, toLane, 0) * CFrame.new(0, 0, -4.2)
			b:torch(face, if k % 4 == 0 then Landmarks.second(S.light) else S.light, 11, 0.6)
		end
	end
	for _, c in plan.covers do
		cover(b, room, room:at(c.x, 0, c.z), c.yaw)
	end
	local L = plan.ledge
	if L then
		local edge = W / 2 - (L.inset or 0)
		local x = L.side * (edge - L.depth / 2)
		local len = L.z1 - L.z0
		local top = mark(room, b:solid(V3(L.depth, L.h, len), room:cf(x, L.h / 2, (L.z0 + L.z1) / 2), S.wall[1], S.wall[2], { name = "Ledge", role = false }))
		top:SetAttribute("Ledge", true)
		-- its lip, in the place's trim
		b:deco(V3(1.2, 0.5, len), room:cf(L.side * (edge - L.depth + 0.4), L.h - 0.25, (L.z0 + L.z1) / 2), stone, mat, { name = "Course" })
		if L.inset then
			local lane = L.side * (edge + L.inset / 2)
			local cave = NATURAL[S.wall[2]]
			for j = 0, 4 do
				local z = L.z0 + j * len / 4
				local cf = room:cf(lane, 15, z)
				if cave then
					b:deco(V3(L.inset + 4, 7, 11), cf * CFrame.Angles(0, j * 0.04, L.side * 0.18), S.wall[1], S.wall[2], { wedge = true, name = "Basalt shelf" })
					b:deco(V3(3, 5, 3), cf * CFrame.new(3, -3, 0) * CFrame.Angles(0, j, 0.4), S.light, M.Neon, { wedge = true, name = "Hanging geode", transparency = 0.32 })
				else
					b:deco(V3(L.inset + 4, 2, 4), cf, stone, mat, { name = "Arcade lintel" })
					b:deco(V3(2, 8, 4), cf * CFrame.new(-L.side * L.inset / 2, -4, 0), stone, mat, { name = "Arcade pier" })
					b:deco(V3(6, 0.35, 2), cf * CFrame.new(0, -0.7, 0), S.light:Lerp(BLACK, 0.12), M.Neon, { name = "Undercroft light", transparency = 0.25 })
				end
			end
			for _, z in L.ramps do
				b:deco(V3(L.run, 0.08, 1), room:cf(L.side * (edge - L.depth - L.run * 1.5), 0.04, z), S.light, M.Neon, { name = "Ramp inlay", transparency = 0.55 })
			end
		end
		-- ramps from the floor up to it, the high end against the ledge (a wedge rises toward its +Z)
		local yaw = if L.side > 0 then math.pi / 2 else -math.pi / 2
		for _, z in L.ramps do
			local rx = L.side * (edge - L.depth - L.run / 2)
			mark(room, b:solid(V3(12, L.h, L.run), room:cf(rx, L.h / 2, z) * CFrame.Angles(0, yaw, 0), dark(S.floor[1], 0.08), S.floor[2], { wedge = true, name = "Ramp", role = false }))
		end
		-- Open bays along the elevated route, pillars against the wall only.
        for i=0,if L.plain then -1 else 4 do
            local z=L.z0+len*i/4
            local rib=room:cf(L.side*(W/2-1),L.h,z)
            b:deco(V3(3,H-L.h,4),rib*CFrame.new(0,(H-L.h)/2,0),stone,mat,{name="Wall pier"})
            b:deco(V3(L.depth+1,2,4),rib*CFrame.new(-L.side*L.depth/2, H-L.h-6,0)*CFrame.Angles(0,0,L.side*.23),S.wall[1],S.wall[2],{name="Cantilever"})
            if i<4 then
                local window=rib*CFrame.new(-L.side,10,len/8)
                b:deco(V3(.25,15,len/4-6),window,dark(stone,.48),M.Slate,{name="Recess"})
                b:deco(V3(.35,10,2),window*CFrame.new(-L.side*.16,0,0),S.light:Lerp(BLACK,.3),M.SmoothPlastic,{name="Arrow slit"})
            end
        end
        -- a light on the high ground
		b:glow(room:at(L.side * (W / 2 - 3), L.h + 13, (L.z0 + L.z1) / 2), 1.4, S.light, 50, 1.8, BALL, "flame")
	end
	buildOutline(b, room)
	local F = plan.fins
	if F then
		for _, z in F.at do
			for side = -1, 1, 2 do
				mark(room, b:solid(V3(F.depth, H, 5), room:cf(side * (W / 2 - F.depth / 2), H / 2, z), dark(S.wall[1], 0.06), S.wall[2], { name = "Buttress", role = false }))
			end
		end
		-- each bay lit, low on its back wall
		for k = 1, #F.at - 1 do
			local z = (F.at[k] + F.at[k + 1]) / 2
			for side = -1, 1, 2 do
				if (k + (if side > 0 then 1 else 0)) % 2 == 0 then
					b:glow(room:at(side * (W / 2 - 1.5), 9, z), 1.2, S.light, 34, 1.5, BALL, "flame")
				end
			end
		end
	end
	local _ = D
end

-- ── what happens in a room, and what it is dressed with for it ─────────────
-- (stage.event, chosen by DungeonBuilder.plan; server/HunterLive/Dungeon makes it happen)
--   hazard    the place's own: lava cracks in the forge and the lair, ice slicks, poison pools in
--             the nest, falling rocks in the mine and the caves... (HAZARDS), marked on the floor
--   corridor  the trap corridor: blade slots across it, end to end
--   ambush    the doors slam shut and monsters drop in      collapse  the roof is coming down
--   surge     mana surges: everyone's mana flows, the monsters' too
--   vault     a hoard, and its keepers                       rest      a quiet room to breathe in
--   rescue    a Hunter caged by the far wall, to be freed
-- and stage.mid: a mid-boss holds the room (a ring where it stands).
DungeonBuilder.EVENTS = { "hazard", "corridor", "ambush", "collapse", "surge", "vault", "rest", "rescue" }
-- (the rooms that have a name of their own, whatever the place)
local EVENT_NAMES = { corridor = "The Gauntlet", vault = "The Hoard", rest = "The Still Room", collapse = "The Breaking Hall", surge = "The Wellspring", gauntlet = "The Run", quiet = "The Quiet Hall", rules = "The Room of Three Rules" }
-- (and what only a laid-out plan brings: a run against the clock)
DungeonBuilder.LAYOUT_EVENTS = { "gauntlet", "ride" }
-- shape: "circle" (marked spots), "line" (marked cracks), "drop" (wherever you stand: it falls)
DungeonBuilder.HAZARDS = {
	forge = { id = "lava", name = "Lava cracks", shape = "line", status = "burn", color = rgb(255, 110, 30) },
	lair = { id = "lava", name = "Fire in the floor", shape = "line", status = "burn", color = rgb(255, 90, 40) },
	ice = { id = "slick", name = "Ice slicks", shape = "circle", status = "chill", color = rgb(196, 236, 255) },
	snowfield = { id = "slick", name = "Black ice", shape = "circle", status = "chill", color = rgb(186, 226, 255) },
	nest = { id = "poison", name = "Poison pools", shape = "circle", status = "poison", color = rgb(150, 255, 90) },
	hive = { id = "acid", name = "Acid pools", shape = "circle", status = "poison", color = rgb(220, 255, 80) },
	mine = { id = "rocks", name = "Falling rocks", shape = "drop", status = "stun", color = rgb(170, 140, 110) },
	cavern = { id = "rocks", name = "Falling rocks", shape = "drop", status = "stun", color = rgb(150, 140, 130) },
	ridge = { id = "rocks", name = "Rockslides", shape = "drop", status = "stun", color = rgb(150, 120, 110) },
	street = { id = "rocks", name = "Falling debris", shape = "drop", status = "stun", color = rgb(160, 160, 160) },
	crypt = { id = "cold", name = "Grave-cold", shape = "circle", status = "weaken", color = rgb(120, 255, 200) },
	throne = { id = "void", name = "Void glyphs", shape = "circle", status = "weaken", color = rgb(190, 90, 255) },
	grove = { id = "thorns", name = "Thorn beds", shape = "circle", status = "bleed", color = rgb(120, 200, 70) },
	fort = { id = "spikes", name = "Spike pits", shape = "circle", status = "bleed", color = rgb(230, 170, 110) },
	ruin = { id = "whirl", name = "Whirlpools", shape = "circle", status = "chill", color = rgb(90, 232, 214) },
}

local GROW = {
	neon = function(p: any)
		if NeonRule then
			NeonRule.fit(p)
		end
	end,
}
-- THE OPEN FLOOR STAYS OPEN: whatever a place's dressing leans out over it (a branch, a sail, a
-- petal) goes back to its wall, up to `most` studs; nobody walks into it, no camera catches on it
function GROW.tidy(b: any, room: any, from: number, far: number?)
	local inner, most = DungeonBuilder.BAND + 1.4, far or 9
	local W, D = room.W, room.D
	local mid = room:cf(0, 0, D / 2)
	for k, p in b.into:GetChildren() do
		if k > from and p:IsA("BasePart") and p.Transparency < 0.6 and p:GetAttribute("Terrain") ~= true then
			local rel = mid:ToObjectSpace(p.CFrame)
			local s, r, u, l = p.Size / 2, rel.RightVector, rel.UpVector, rel.LookVector
			local hx = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z
			local hy = math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z
			local hz = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
			local at = rel.Position
			if at.Y + hy > 0.4 and at.Y - hy < 14 then
				-- (how far it reaches past the band, from the wall it is nearest)
				local ox = (W / 2 - inner) - (math.abs(at.X) - hx)
				local oz = (D / 2 - inner) - (math.abs(at.Z) - hz)
				if ox > 0 and oz > 0 and math.min(ox, oz) <= most then
					local by = if ox <= oz then V3(ox * (if at.X < 0 then -1 else 1), 0, 0) else V3(0, 0, oz * (if at.Z < 0 then -1 else 1))
					p.CFrame = p.CFrame + mid:VectorToWorldSpace(by)
				end
			end
		end
	end
end
local function eventDress(b: any, room: any): any
	local S = room.S
	local W, D, H = room.W, room.D, room.H
	local r = b.rand
	local out: any = {}
	local ev = room.event
	-- a spot in the open floor, clear of terrain and of the way through's ends
	local function openSpot(margin: number): Vector3?
		for _ = 1, 40 do
			local x, z = r(-W / 2 + 22 + margin, W / 2 - 22 - margin), r(32 + margin, D - 30 - margin)
			local p = room:at(x, 0, z)
			local ok = not (room.index == 1 and z < 56) and (not room.islands or room:onIsland(x, z, margin + 1))
			for _, box in room.blocks do
				if boxDist(box, p) < margin + 6 then
					ok = false
				end
			end
			for _, h in out.hazards or {} do
				if h.at and (h.at - p).Magnitude < (h.radius or 10) + margin + 8 then
					ok = false
				end
			end
			if ok then
				return p
			end
		end
		return nil
	end
	if ev == "quiet" or ev == "rules" then
		-- (a Double Dungeon's two rooms: DungeonBuilder.doubleDress, further down)
		return DungeonBuilder.doubleDress(b, room, openSpot) or out
	end
	if ev == "hazard" then
		local hz = DungeonBuilder.HAZARDS[b.theme] or DungeonBuilder.HAZARDS.cavern
		out.hazards = {}
		if hz.shape == "circle" then
			local n = math.clamp(math.floor(W * D / 5200), 3, 9)
			for _ = 1, n do
				local rad = r(8, 11)
				local p = openSpot(rad)
				if p then
					b:disc(p, rad * 2, hz.color, if hz.id == "slick" then M.Glacier else M.Neon, if hz.id == "slick" then 0.15 else 0.45)
					table.insert(out.hazards, { shape = "circle", at = p, radius = rad })
				end
			end
		elseif hz.shape == "line" then
			local n = math.clamp(math.floor(W * D / 9000), 2, 6)
			for _ = 1, n do
				local p = openSpot(8)
				if p then
					local a = r(0, math.pi)
					local dir = V3(math.cos(a), 0, math.sin(a))
					local len = math.min(r(34, 60), W - 40)
					local from = p - dir * len / 2
					-- (kept inside the walls)
					local ok = true
					for _, q in { from, from + dir * len } do
						if math.abs(q.X - room.cx) > W / 2 - 14 or q.Z > room.zNear - 18 or q.Z < room.zNear - D + 18 then
							ok = false
						end
					end
					if ok then
						local crack = b:deco(V3(len, 0.12, 2.4), CFrame.new(p + V3(0, 0.08, 0)) * CFrame.Angles(0, math.atan2(-dir.Z, dir.X), 0), hz.color, M.Neon, { name = "FloorMark" })
						b:light(crack, hz.color, 30, 1.6)
						table.insert(out.hazards, { shape = "line", at = from, dir = dir, length = len, width = 8 })
					end
				end
			end
		else
			out.hazards = { { shape = "drop" } }
			-- (what has already come down, along the walls)
			b:sides(room, 46, function(base)
				b:solid(V3(r(5, 8), r(2.4, 4), r(4, 6)), base * CFrame.new(r(-6, 6), 1.2, -r(4, 6)) * CFrame.Angles(r(-0.3, 0.3), r(0, 3), r(-0.3, 0.3)), dark(S.wall[1], 0.05), S.wall[2], { name = "Rubble" })
			end)
		end
	elseif ev == "corridor" or ev == "gauntlet" then
		-- blade slots across the floor, end to end: they go off in turn, marked first (a gauntlet's
		-- closer together, and the blades' housings stand along its walls)
		out.hazards = {}
		local k = 0
		local z = 34
		local every = if ev == "gauntlet" then 20 else 26
		while z < D - 26 do
			k += 1
			local from = room:at(-W / 2, 0, z)
			b:flat(room, 0, z, W, 2.2, rgb(28, 28, 32), M.Metal)
			b:flat(room, 0, z, W, 0.5, b.accent, M.Neon, 0.2)
			table.insert(out.hazards, { shape = "line", at = from, dir = V3(1, 0, 0), length = W, width = 6, order = k })
			if ev == "gauntlet" and k % 2 == 1 then
				for side = -1, 1, 2 do
					b:solid(V3(2.4, 7, 4), room:cf(side * (W / 2 - 1.4), 3.5, z), rgb(40, 40, 46), M.DiamondPlate, { name = "BladeHousing", role = "bar_post" })
				end
			end
			z += every + (if k % 2 == 0 then 4 else 0)
		end
		if ev == "gauntlet" then
			-- (the clock: a light over the way on that burns down)
			b:glow(room:at(0, OH + 6, D - 2), 2.2, rgb(255, 80, 60), 44, 2, BALL, "ember")
		end
	elseif ev == "vault" then
		-- the hoard along the sides, a chest or two to open in the middle
		local gold = rgb(236, 190, 80)
		b:sides(room, 26, function(base, i)
			if i % 2 == 1 then
				b:solid(V3(9, 3, 6), base * CFrame.new(r(-2, 2), 1.4, -5), gold, M.Foil, { name = "Hoard", role = "hoard_pile" })
			else
				b:solid(V3(4.6, 3.2, 3), base * CFrame.new(0, 1.6, -3), rgb(110, 70, 42), M.Wood, { name = "Chest", role = "treasure_chest" })
			end
		end)
		for side = -1, 1, 2 do
			b:glow(room:at(side * (W / 2 - 4), 6, D * 0.5), 1.4, gold, 44, 1.8, BALL, "ember")
		end
		out.chestSpots = { room:at(-12, 0, D * 0.55), room:at(12, 0, D * 0.55), room:at(0, 0, D * 0.72) }
	elseif ev == "rest" then
		-- a spring of clear light in the middle, four lanterns round it
		local mid = room:at(0, 0, D / 2)
		local glow = rgb(150, 240, 220)
		local spring = b:disc(mid, 22, glow, M.Neon, 0.35)
		b:light(spring, glow, 44, 2)
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			local at = mid + V3(math.cos(a) * 15, 0, math.sin(a) * 15)
			mark(room, b:solid(V3(1.8, 5, 1.8), CFrame.new(at + V3(0, 2.5, 0)), rgb(120, 118, 110), M.Slate, { name = "Lantern", role = "stone_lantern" }))
			b:glow(at + V3(0, 5.6, 0), 1, rgb(255, 214, 150), 26, 1.2, BALL, "candle")
		end
		out.restSpot = mid
	elseif ev == "rescue" then
		-- a cage by the far wall, off to one side of the way on; it goes when they're freed
		local side = if r() < 0.5 then -1 else 1
		local cx, cz = side * (W / 2 - 16), D - 13
		local cage = Instance.new("Model")
		cage.Name = "Cage"
		cage.Parent = b.into
		local into = b.into
		b.into = cage
		local bars, metal = S.doorColor or rgb(30, 30, 34), S.doorMaterial or M.Metal
		for k = 0, 7 do
			local a = k * math.pi / 4
			local at = room:at(cx + math.cos(a) * 5, 0, cz + math.sin(a) * 5)
			mark(room, b:solid(V3(1, 12, 1), CFrame.new(at + V3(0, 6, 0)), bars, metal, { name = "Bar", role = "bar_post" }))
		end
		b:deco(V3(11, 1, 11), room:cf(cx, 12.5, cz), bars, metal, { name = "Bar", role = "bar_rail" })
		b:glow(room:at(cx, 13.6, cz), 1, b.accent, 30, 1.4, BALL, "flame")
		b.into = into
		out.cage = cage
		out.cageSpot = room:at(cx, 0, cz)
	elseif ev == "collapse" then
		-- the roof already cracked, what has come down by the walls
		if not S.sky then
			for _ = 1, 5 do
				b:deco(V3(r(20, 46), 0.3, r(1.2, 2.4)), room:cf(r(-W / 3, W / 3), H - 0.2, r(20, D - 20)) * CFrame.Angles(0, r(0, 3), 0), rgb(16, 14, 14), M.Slate, { name = "Crack" })
			end
		end
		b:sides(room, 38, function(base)
			b:solid(V3(r(5, 8), r(2.4, 4), r(4, 6)), base * CFrame.new(r(-6, 6), 1.2, -r(4, 6)) * CFrame.Angles(r(-0.3, 0.3), r(0, 3), r(-0.3, 0.3)), dark(S.wall[1], 0.05), S.wall[2], { name = "Rubble" })
		end)
	elseif ev == "surge" then
		-- the walls grow mana: crystal that glows, a mark of it on the floor
		local surge = rgb(150, 120, 255)
		b:sides(room, 40, function(base, i)
			if i % 2 == 0 then
				b:crystals((base * CFrame.new(r(-3, 3), 0, -r(5, 7))).Position, r(5, 8), surge, 34, false)
			end
		end)
		for _ = 1, 3 do
			local p = openSpot(6)
			if p then
				b:disc(p, r(14, 22), surge, M.Neon, 0.5)
			end
		end
	end
	if room.midSpot then
		-- where the mid-boss stands: a ring of the Gate's light
		b:deco(V3(0.1, 30, 30), CFrame.new(room.midSpot + V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), b.accent, M.Neon, { shape = CYL, transparency = 0.35, name = "BossRing" })
	end
	return out
end

-- ── the walk: how many rooms, what shape, what happens in each ──────────────
-- A raid card's stages are its halls and its boss room (Engine/Battle plays those as turns when
-- nobody is walking it). Walked, the halls are HALLS[rank] rooms (one more for a Red Gate or a
-- Double Dungeon): plain halls, and the rooms with something in them, more of them the higher
-- the rank; from B up, a mid-boss half way down (two at S); now and then a vault, or a quiet
-- room before the boss. Each planned room says which card stage it stands for (card), so the
-- life's raid knows where its Hunter is.
--   info = { rank, kind = "raid" | "red" | "double" | "break", seed, stages = the card's, mode? }
-- mode "crisis" (a High-Danger life's Gate): one more room with something in it, and no quiet
-- room before the boss below S. Normal plans exactly as it always has.
--   -> { { kind, boss?, name?, shape?, event?, mid?, card } }
-- A break is fought in its street, as one room; a card with no boss room is walked as it is.
local EVENT_BY_RANK = {
	{ "hazard", "ambush" },
	{ "hazard", "ambush", "corridor", "surge" },
	{ "hazard", "ambush", "corridor", "surge" },
	{ "hazard", "ambush", "corridor", "surge", "collapse" },
	{ "hazard", "ambush", "corridor", "surge", "collapse" },
	{ "hazard", "ambush", "corridor", "surge", "collapse" },
}
local EVENTS_N = { 1, 1, 2, 3, 4, 5 }
local SHAPE_BY_RANK = {
	{ "hall", "gallery", "cavern", "pillars", "ledge" },
	{ "hall", "gallery", "cavern", "pillars", "ledge", "alcoves" },
	{ "hall", "gallery", "cavern", "pillars", "ledge", "alcoves" },
	{ "hall", "gallery", "cavern", "pillars", "ledge", "alcoves" },
	{ "hall", "gallery", "cavern", "pillars", "ledge", "alcoves" },
	{ "hall", "gallery", "cavern", "pillars", "ledge", "alcoves" },
}
function DungeonBuilder.plan(info: any): { any }
	info = if type(info) == "table" then info else {}
	local card = if type(info.stages) == "table" then info.stages else {}
	local rank = math.clamp(math.floor(tonumber(info.rank) or 1), 1, 6)
	local out = {}
	local bossAt, halls = nil, {}
	for i, st in card do
		if st.kind == "boss" then
			bossAt = i
		elseif st.kind ~= "break" then
			table.insert(halls, i)
		end
	end
	if info.kind == "break" or not bossAt or bossAt ~= #card then
		for i, st in card do
			local c = table.clone(st)
			c.card = i
			table.insert(out, c)
		end
		return out
	end
	local rand = stream((tonumber(info.seed) or 1) * 17 + rank * 101 + 3)
	-- how the rooms are laid out: as asked, or one of the place's own (DungeonTypes layouts)
	-- (every stage says which: st.layout; a plan is a plain list)
	local kind = DungeonBuilder.layoutFor(info, rank)
	local n = if info.first then info.first else math.max(DungeonBuilder.hallsOf(info, rank), #halls, if info.kind == "double" then 0 else DungeonBuilder.LEAST[kind] or 0)
	local rooms = {}
	for p = 1, n do
		rooms[p] = { kind = "halls" }
	end
	-- the mid-bosses (B and up, and two C-rank Gates in five, so B isn't where they are first met): half
	-- way, or a third and two thirds of the way at S. (its own dice: what else the Gate holds is as it was)
	local dice = stream((tonumber(info.seed) or 1) * 29 + 11)
	dice() -- (the first throw of a small seed is always a small one)
	local mids = if rank == 3 and info.kind ~= "red" and not info.first and dice() < DungeonBuilder.MID_C then { math.floor(n * 0.6 + 0.5) } elseif rank >= 6 then { math.floor(n * 0.4 + 0.5), math.floor(n * 0.8 + 0.5) } elseif rank >= 4 then { math.floor(n * 0.6 + 0.5) } else {}
	-- (the Double Dungeon, at any rank: a WARDEN on each of its floors, besides its end boss)
	if info.kind == "double" then
		mids = { math.max(2, math.floor(n * 0.35 + 0.5)), math.max(3, math.floor(n * 0.75 + 0.5)) }
	end
	-- (a place with more than one who can hold the middle of it says who does, at each rank: DungeonPlaces mids)
	local places = DungeonBuilder.Types
	local own = places and places.byId and places.byId[info.theme or ""]
	own = own and own.mids and own.mids[rank]
	for k, p in mids do
		local room = rooms[math.clamp(p, 2, n)]
		room.mid = true
		if own then
			room.champion = own[(k - 1) % #own + 1]
		end
	end
	local function freeAt(lo: number, hi: number, ev: string?): number?
		local opts = {}
		for p = math.max(2, lo), math.min(n, hi) do
			-- (never the same thing twice running)
			local near = ev ~= nil and ((rooms[p - 1] and rooms[p - 1].event == ev) or (rooms[p + 1] and rooms[p + 1].event == ev))
			if not rooms[p].mid and not rooms[p].event and not near then
				table.insert(opts, p)
			end
		end
		return if #opts > 0 then opts[math.floor(rand(1, #opts + 0.999))] else nil
	end
	local crisis = info.mode == "crisis"
	-- (what the way on said is in there comes first: a hall on no map, somebody in a cage. HunterLive/DungeonWays)
	if info.event then
		local p = freeAt(math.min(n, math.max(2, math.ceil(n / 2))), if n > 2 and info.event == "rescue" then n - 1 else n) or freeAt(2, n)
		if p then
			rooms[p].event = info.event
		end
	end
	-- a quiet room before the boss (likelier the higher the rank, always at S; High-Danger: only at S)
	if rank >= 3 and rand() < (if crisis then ({ 0, 0, 0, 0, 0, 1 }) else ({ 0, 0, 0.45, 0.55, 0.7, 1 }))[rank] and not rooms[n].mid and not rooms[n].event then
		rooms[n].event = "rest"
	end
	-- a vault, now and then (after a mid-boss if there is one; not in a life's first Gate)
	if not info.first and not info.plain and info.event ~= "vault" and rand() < 0.3 + 0.06 * rank then
		local after = if #mids > 0 then math.clamp(mids[1] + 1, 2, n) else math.floor(n / 2) + 1
		local p = freeAt(after, n)
		if p then
			rooms[p].event = "vault"
		end
	end
	-- a Hunter in a cage, sometimes (D and up)
	if rank >= 2 and info.event ~= "rescue" and rand() < 0.3 then
		local p = freeAt(2, n - 1)
		if p then
			rooms[p].event = "rescue"
		end
	end
	-- and what else happens on the way: more of it, and worse, the higher the rank (each kind
	-- once before any comes round again)
	local pool = table.clone(EVENT_BY_RANK[rank])
	for i = #pool, 2, -1 do
		local j = math.floor(rand(1, i + 0.999))
		pool[i], pool[j] = pool[j], pool[i]
	end
	local want = if info.first or info.plain then 0 else EVENTS_N[rank] + (if rank == 1 and rand() < 0.5 then -1 else 0) + (if crisis then 1 else 0)
	for k = 1, want do
		local ev = pool[(k - 1) % #pool + 1]
		local p = freeAt(2, n, ev)
		if p then
			rooms[p].event = ev
		end
	end
	-- the shapes: never the same twice running; a room's event can ask for its own
	local shapes = SHAPE_BY_RANK[rank]
	local prev = nil
	for p, room in rooms do
		local shape
		if room.event == "corridor" or room.event == "vault" or room.event == "rest" then
			shape = room.event
		elseif p == 1 then
			shape = "hall"
		elseif room.mid then
			shape = if rand() < 0.5 then "cavern" else "hall"
		else
			shape = shapes[math.floor(rand(1, #shapes + 0.999))]
		end
		if shape == prev and shape ~= "corridor" then
			shape = shapes[(table.find(shapes, shape) or 0) % #shapes + 1]
		end
		prev = shape
		room.shape = shape
		-- (which of the card's halls this is: spread evenly over them)
		local hi = if #halls > 0 then halls[math.clamp(math.ceil(p / n * #halls), 1, #halls)] else bossAt
		room.card = hi
		local src = card[hi]
		room.boss = if src and src.kind ~= "boss" then src.boss else nil
		room.name = if src then src.name else nil
		table.insert(out, room)
	end
	local b = table.clone(card[bossAt])
	b.card = bossAt
	table.insert(out, b)
	-- A DOUBLE DUNGEON (walked): its first room is the place's own hall, quiet, with the black
	-- door at its far end; its second, down a long stair in the Hollow, is the room of three
	-- rules; the rest are the Hollow's halls, and its boss room (DungeonBuilder.build "double")
	if info.kind == "double" and #out >= 3 then
		out[1].event, out[1].shape, out[1].mid, out[1].branch = "quiet", "hall", nil, nil
		out[2].event, out[2].shape, out[2].mid, out[2].branch = "rules", "rules", nil, nil
		out[2].card = out[1].card
		for p, st in out do
			if p>2 and st.kind=="halls" and not st.event and not st.mid then
                local forms={"gallery","ledge","cavern","alcoves","pillars"}
                st.shape=forms[1+(p+math.floor(info.seed or 1))%#forms]
            end
            st.layout = "double"
			st.level = if p == 1 then 1 else 2
		end
		return out
	end
	-- Shape ordinary stretches only. Dedicated events and authored route shapes keep their footprints.
	local rhythms: {[string]: {string}} = {
		cavern={"gallery","cavern","alcoves"}, burrows={"alcoves","gallery","cavern"},
		mine={"gallery","pillars","cavern"}, lavatube={"long","cavern","gallery"},
		throne={"pillars","gallery","pillars"}, citadel={"gallery","pillars","alcoves"},
		market={"alcoves","long","pillars"}, street={"long","alcoves","gallery"},
	}
	local rhythm = rhythms[info.theme or ""]
    -- Alternate floor and high-ground encounters in long axial routes.
    if kind=="descent" or kind=="linear" then
        local last=0
        for i,st in out do
            if i-last>=3 and st.kind=="halls" and not st.event and not st.mid and st.shape~="corridor" then
                st.shape="ledge"
                last=i
            end
        end
    end
	if rhythm and kind == "linear" and not info.layout then
		for i, st in out do
			if st.kind=="halls" and not st.mid and not st.event and (st.shape=="hall" or st.shape=="long") then
				st.shape = rhythm[1+(i-1)%#rhythm]
			end
		end
	end
	if kind ~= "linear" then
		kind = DungeonBuilder.applyLayout(out, kind, info, rank, stream((tonumber(info.seed) or 1) * 29 + rank * 13 + 5)) or kind
	end
	if kind ~= "linear" then
		for _, st in out do
			st.layout = kind
		end
	end
	-- (and one hall of it goes somewhere: server/HunterLive/DungeonRide)
	Ride.choose(out, kind, info, rank, stream((tonumber(info.seed) or 1) * 43 + rank * 19 + 11))
	-- (its floors don't all lie on the level: stepsOf, when it is built)
	if out[1] and not info.first and (info.kind == nil or info.kind == "raid") and info.steps ~= false then
		out[1].rolls = true
	end
	-- (and the floor of another ends in places: server/HunterLive/DungeonDrops)
	Drops.choose(out, kind, info, rank, stream((tonumber(info.seed) or 1) * 47 + rank * 23 + 3))
	return out
end

-- ── the other places: one module each in Themes/ (beside this one) ──────────
-- Each is `return function(K) return theme end`: the same fields as the places above, and
--   pieces   { pillar = kind or fn(b, room, at) -> part, cover = kind or fn(b, room, cf) -> part }
--   hazard   { id, name, shape, status, color }        arch  the world kit's arch over its ways through
-- K is what a place is built with (the builder's helpers, its sizes, its colours).
local K = {
	V3 = V3, rgb = rgb, M = M, BLACK = BLACK, WHITE = WHITE, BALL = BALL, CYL = CYL, dark = dark, pale = pale,
	mark = mark, OW = OW, OH = OH, WT = WT, T = T, BAND = BAND, INSET = INSET, skybox = skybox, skyline = Scenes.skyline, bossRing = bossRing, trimOf = trimOf,
	LIGHTS_PER_ROOM = LIGHTS_PER_ROOM,
}
DungeonBuilder.K = K
-- (the catalogue of places: names, lore, ranks, who lives there: Games/BitLeveling/DungeonTypes)
local Types: any = nil
pcall(function()
	Types = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("DungeonTypes"))
end)
DungeonBuilder.Types = Types

-- ── A DOUBLE DUNGEON: THE HOLLOW BELOW (ORIGINAL) ──────────────────────────────
-- Walked, a Double Dungeon is two floors (plan's "double", build's "double"): the place's own
-- first hall, far too quiet, with a black stone door at its far end; and down a long stair, the
-- HOLLOW, a place of its own whatever the Gate opened onto: black stone, a cold light, silver
-- inlay down every pier, mist on the floor, cold lanterns on chains. Its first room is the room of
-- three rules (Games/BitLeveling/DungeonTypes.DOUBLE): the rules on a board by the way on, three
-- lamps (a moon, a star, a sun), a bell under the roof, and watchers on plinths along the walls.
-- Nothing here is a canon place: no temple, no statues that judge, no commandments.
local DOUBLE = (Types and Types.DOUBLE) or {
	name = "The Hollow Below", first = "The Quiet Hall", rulesRoom = "The Room of Three Rules", lamps = { "moon", "star", "sun" },
	palette = { floor = { 30, 32, 40 }, wall = { 22, 24, 32 }, roof = { 12, 12, 18 }, trim = { 168, 180, 200 }, light = { 150, 190, 255 }, glow = { 120, 220, 255 }, moon = { 200, 220, 255 }, star = { 255, 236, 150 }, sun = { 255, 170, 90 } },
	rules = {
		{ id = "lamps", text = "Light the lamps in order: moon, star, sun.", icon = "lamps" },
		{ id = "bell", text = "When the bell rings, stand still.", icon = "bell" },
		{ id = "watchers", text = "Never strike a watcher.", icon = "eye" },
	},
}
DungeonBuilder.DOUBLE = DOUBLE
local function pal(key: string): Color3
	local c = DOUBLE.palette[key] or { 128, 128, 128 }
	return rgb(c[1], c[2], c[3])
end
EVENT_NAMES.quiet = DOUBLE.first or EVENT_NAMES.quiet
EVENT_NAMES.rules = DOUBLE.rulesRoom or EVENT_NAMES.rules
local hollowCache: any = nil
function DungeonBuilder.hollow(_gate: any): any
	if hollowCache then
		return hollowCache
	end
	local FLOOR, WALL, ROOF, SILVER, COLD, GLOW = pal("floor"), pal("wall"), pal("roof"), pal("trim"), pal("light"), pal("glow")
	local H: any = {
		title = DOUBLE.name,
		names = { halls = { "The Cold Gallery", "The Silent Walk", "The Black Nave", "The Long Dark", "The Still Stair" }, boss = "The Bottom of the Hollow" },
		floor = { FLOOR, M.Slate },
		wall = { WALL, M.Basalt },
		roof = { ROOF, M.Basalt },
		trim = { dark(SILVER, 0.55), M.Slate },
		-- (a silver inlay round every room, at a hand's height and under the roof)
		bands = { { 4, 0.5, SILVER, M.Metal }, { -6, 0.5, SILVER, M.Metal } },
		light = COLD,
		bright = 1.7,
		door = "slab",
		doorColor = rgb(20, 20, 26),
		doorMaterial = M.Basalt,
		arch = "arch_stone",
		detail = { floor = "flags", centre = "runes", scatter = { "rubble", "candles" }, ceiling = "chains", pool = COLD, accent = SILVER },
		ownPieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a black column with a silver ring at a hand's height
				local p = b:post(at, room.H, 6.4, WALL, M.Basalt, { name = "Column", role = "column_round" })
				b:deco(V3(0.6, 7.2, 7.2), CFrame.new(at + V3(0, 5, 0)) * CFrame.Angles(0, 0, math.rad(90)), SILVER, M.Metal, { shape = CYL, name = "Inlay", role = "ring_seal" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 3.6, 4.4), cf * CFrame.new(0, 1.8, 0), dark(WALL, 0.05), M.Basalt, { name = "Block", role = "ruin_block" })
			end,
		},
	}
	H.dress = function(b: any, room: any)
		local r = b.rand
		-- black piers down the walls, a silver line up each, a cold candle in every other bay
		b:sides(room, 24, function(base, i)
			b:solid(V3(5, room.H, 4), base * CFrame.new(0, room.H / 2, -2), dark(WALL, 0.08), M.Basalt, { name = "Pier", role = "pier_stone" })
			b:deco(V3(0.5, room.H - 8, 0.3), base * CFrame.new(0, room.H / 2, -4.15), SILVER, M.Metal, { name = "Inlay" })
			if i % 2 == 0 then
				local bay = base * CFrame.new(12 * (room.spread or 1), 0, 0)
				-- (a ring of candles: a cylinder stood up, as the kit's candle_ring is modelled)
				b:deco(V3(1.4, 2.4, 2.4), bay * CFrame.new(0, 0.7, -1.6) * CFrame.Angles(0, 0, math.rad(90)), dark(SILVER, 0.4), M.Slate, { shape = CYL, name = "Candle", role = "candle_ring" })
				b:glow((bay * CFrame.new(0, 2, -1.6)).Position, 0.8, GLOW, 18, 0.9, BALL, "candle")
			end
		end)
		-- a silver line down the middle of the floor, and cold mist pooled low
		b:flat(room, 0, room.D / 2, 1, room.D - 10, SILVER, M.Metal)
		for _ = 1, 3 do
			b:disc(room:at(r(-room.W / 3, room.W / 3), 0.2, r(24, room.D - 24)), r(18, 28), pale(COLD, 0.3), M.Neon, 0.9)
		end
	end
	H.hang = function(b: any, room: any, at: Vector3): BasePart
		-- a cold lantern on a chain
		local top = room.floorY + room.H
		b:deco(V3(0.35, top - at.Y, 0.35), CFrame.new(at.X, (top + at.Y) / 2, at.Z), dark(SILVER, 0.3), M.Metal, { name = "Chain", role = "chain" })
		b:deco(V3(2.6, 3.4, 2.6), CFrame.new(at), dark(SILVER, 0.5), M.Glass, { transparency = 0.4, name = "Lantern", role = "lantern_cage" })
		return b:deco(V3(1.6, 1.6, 1.6), CFrame.new(at), GLOW, M.Neon, { shape = BALL, name = "Light", role = false })
	end
	H.boss = function(b: any, room: any)
		local D = room.D
		-- the bottom of the Hollow: a black dais, two obelisks with cold light in their tops, and a
		-- great ring of silver on the far wall, empty in the middle
		b:solid(V3(40, 1.6, 12), room:cf(0, 0.8, D - 6), dark(WALL, 0.1), M.Basalt, { name = "Dais", role = "dais_step" })
		for side = -1, 1, 2 do
			b:solid(V3(5, 26, 5), room:cf(side * 26, 13, D - 5), dark(WALL, 0.12), M.Basalt, { name = "Obelisk", role = "obelisk" })
			b:glow(room:at(side * 26, 27.5, D - 5), 2.2, GLOW, 40, 1.6, BALL, "flame")
		end
		-- (the world kit's sealed ring draws it, its dark middle too)
		local ring = b:deco(V3(0.8, 26, 26), room:cf(0, 22, D - 0.6) * CFrame.Angles(0, math.rad(90), 0), SILVER, M.Neon, { shape = CYL, transparency = 0.2, name = "Ring", role = "ring_seal" })
		b:deco(V3(0.9, 21, 21), room:cf(0, 22, D - 0.7) * CFrame.Angles(0, math.rad(90), 0), ROOF, M.Basalt, { shape = CYL, name = "Ring", cover = true })
		b:light(ring, COLD, 60, 2)
		K.bossRing(b, room)
	end
	hollowCache = H
	return H
end

-- the black door at the end of the quiet hall: one slab of black stone, a silver ring cut in it,
-- a thread of cold light down its seam (one part to destroy, like any door; DungeonBuilder's door)
function DungeonBuilder.blackDoor(b: any, room: any, at: CFrame): BasePart
	local cf = at * CFrame.new(0, (OH + 1) / 2, 0)
	local cold = pal("glow")
	local d = b:solid(V3(OW + 2, OH + 1, 3.2), cf, rgb(18, 18, 24), M.Basalt, { name = "Door", role = "door_slab" })
	d:SetAttribute("Door", true)
	d:SetAttribute("BlackDoor", true)
	local into = b.into
	b.into = d
	for side = -1, 1, 2 do
		b:deco(V3(0.3, 12, 12), cf * CFrame.new(0, 1, side * 1.7) * CFrame.Angles(0, math.rad(90), 0), pal("trim"), M.Metal, { shape = CYL, transparency = 0.1, name = "Ring", role = "ring_seal" })
		b:deco(V3(0.32, 10.6, 10.6), cf * CFrame.new(0, 1, side * 1.72) * CFrame.Angles(0, math.rad(90), 0), rgb(18, 18, 24), M.Basalt, { shape = CYL, name = "Ring", cover = true })
		b:deco(V3(0.3, OH + 1, 0.2), cf * CFrame.new(0, 0, side * 1.7), cold, M.Neon, { transparency = 0.3, name = "Seam" })
	end
	b:light(d, cold, 22, 0.7):SetAttribute("KeepLamp", true)
	b.into = into
	return d
end

-- what the Double Dungeon's two rooms hold (eventDress hands them here): the quiet hall's signs
-- that someone came this way, and the room of three rules' set. Returns the room's `extra`.
function DungeonBuilder.doubleDress(b: any, room: any, openSpot: (number) -> Vector3?): any
	local out: any = {}
	local W, D, H = room.W, room.D, room.H
	local r = b.rand
	if room.event == "quiet" then
		-- too quiet: the lamps burn low, a trail of footprints runs to the black door and stops
		-- short of it, and a lantern somebody dropped still burns on its side
		for _, l in b.into:GetDescendants() do
			if l:IsA("PointLight") then
				l.Brightness *= 0.55
			end
		end
		local n = math.floor(D / 14)
		for k = 1, n do
			local z = 40 + (k - 1) * ((D - 58) / math.max(1, n - 1))
			local side = if k % 2 == 0 then 1 else -1
			b:flat(room, side * 1.4 + math.sin(k * 0.7) * 2, z, 1.2, 2.2, dark(room.S.floor[1], 0.45), M.SmoothPlastic, 0.2, math.sin(k) * 0.2)
		end
		local p = openSpot(6) or room:at(-W / 4, 0, D * 0.4)
		b:deco(V3(1.6, 2.4, 1.6), CFrame.new(p + V3(0, 0.8, 0)) * CFrame.Angles(0, r(0, 3), math.rad(90)), rgb(90, 86, 70), M.Metal, { name = "DroppedLantern", role = "lantern_cage" })
		b:glow(p + V3(0, 0.9, 0), 0.8, rgb(255, 200, 120), 14, 0.8, BALL, "candle")
		-- the cold that comes off the black door: a thread of it across the floor in front of it
		b:flat(room, 0, D - 4, OW, 0.6, pal("glow"), M.Neon, 0.4)
		out.quiet = { door = room:at(0, 0, D - 8) }
		return out
	end
	-- THE ROOM OF THREE RULES
	local rules: any = { lamps = {}, watchers = {}, order = table.clone(DOUBLE.lamps or { "moon", "star", "sun" }) }
	out.rules = rules
    table.insert(rules.order,"tide")
    for i=#rules.order,2,-1 do
        local j=math.clamp(math.floor(r(1,i+.999)),1,i)
        rules.order[i],rules.order[j]=rules.order[j],rules.order[i]
    end
    local a,b1,c,d=table.unpack(rules.order)
    -- An adjacent middle pair and the precedence of the two ends give one solution.
    rules.clue=string.format("%s just before %s. Both in the middle. %s before %s.",b1,c,a,d)
	local SILVER, GLOW = pal("trim"), pal("glow")
	local STONE = dark(pal("wall"), 0.05)
	-- 1. the board: the rules, each with its sign, on the far wall to the left of the way on
	local bx, by = -(OW / 2 + 22), 11
	local board = b:solid(V3(28, 15, 1.2), room:cf(bx, by, D - 0.7), dark(pal("wall"), 0.2), M.Slate, { name = "RuleBoard", role = "relief_panel" })
	b:deco(V3(29.6, 16.6, 0.8), room:cf(bx, by, D - 0.4), SILVER, M.Metal, { name = "RuleFrame" })
	board:SetAttribute("RuleBoard", true)
	rules.board = board
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Rules"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board
	local head = Instance.new("TextLabel")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.Size = UDim2.fromScale(1, 0.2)
	head.Position = UDim2.fromScale(0, 0.02)
	head.Font = Enum.Font.GothamBlack
	head.TextScaled = true
	head.TextColor3 = SILVER
	head.Text = "THE RULES OF THIS ROOM"
	head.Parent = gui
	for k, rule in DOUBLE.rules do
		local row = Instance.new("TextLabel")
		row.Name = "Rule" .. k
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(0.7, 0.2)
		row.Position = UDim2.fromScale(0.27, 0.05 + k * 0.24)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = Color3.fromRGB(230, 236, 248)
		row.Text = string.format("%d. %s", k, string.upper(if rule.id=="lamps" then rules.clue else rule.text))
		row.Parent = gui
		-- its sign, in parts, standing proud of the board at the row's left
		local y = by + 7.5 - (0.05 + k * 0.24 + 0.1) * 15
		local at = room:cf(bx - 10.5, y, D - 1.6)
		if rule.icon == "lamps" then
			for j, key in {"star","sun","moon"} do
				b:deco(V3(1.1, 1.1, 1.1), at * CFrame.new((j - 2) * 1.5, 0, 0), pal(key), M.Neon, { shape = BALL, name = "Sign" })
			end
		elseif rule.icon == "bell" then
			b:deco(V3(1.6, 2, 2), at * CFrame.Angles(0, 0, math.rad(90)), SILVER, M.Metal, { shape = CYL, name = "Sign" })
			b:deco(V3(1.2, 1.2, 1.2), at * CFrame.new(0, 1.1, 0), SILVER, M.Metal, { shape = BALL, name = "Sign" })
		else
			b:deco(V3(3, 1.4, 0.3), at, rgb(236, 240, 250), M.SmoothPlastic, { shape = BALL, name = "Sign" })
			b:deco(V3(0.8, 0.8, 0.4), at * CFrame.new(0, 0, 0.1), rgb(20, 24, 40), M.SmoothPlastic, { shape = BALL, name = "Sign" })
			b:deco(V3(3.6, 0.35, 0.3), at * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, 0, math.rad(35)), rgb(255, 80, 80), M.Neon, { name = "Sign" })
		end
	end
	b:glow(room:at(bx, by + 9.5, D - 2), 0.9, GLOW, 26, 1.2, BALL, "candle")
	-- 2. the four lamps, across the room (never standing in the order they're lit in)
	local spots = { -W*.34, -W*.12, W*.12, W*.34 }
	local keys = table.clone(rules.order)
	for _ = 1, 6 do
		local i, j = math.floor(r(1, 4.999)), math.floor(r(1, 4.999))
		keys[i], keys[j] = keys[j], keys[i]
	end
	if keys[1] == rules.order[1] and keys[2] == rules.order[2] then
		keys[1], keys[3] = keys[3], keys[1]
	end
	for k, key in keys do
		local x, z = spots[k], D * (if k%2==0 then .43 else .62)
        local color = if key=="tide" then rgb(88,244,218) else pal(key)
		local base = mark(room, b:solid(V3(4, 4.5, 4), room:cf(x, 2.25, z), STONE, M.Slate, { name = "LampStand", role = "plinth" }))
		b:deco(V3(1, 4.8, 4.8), room:cf(x, 5, z) * CFrame.Angles(0, 0, math.rad(90)), dark(SILVER, 0.3), M.Metal, { shape = CYL, name = "Bowl", role = "lamp_bowl" })
		local flame = b:deco(V3(2.4, 2.4, 2.4), room:cf(x, 6.4, z), rgb(44, 48, 60), M.Glass, { shape = BALL, transparency = 0.15, name = "LampFlame", role = false })
		flame:SetAttribute("Lamp", key)
		-- its sign over it: a crescent moon, a six-pointed star, a sun with rays
		local sy = 10.5
		local sign = room:cf(x, sy, z)
		-- (the kit draws each sign as one mesh; the parts that draw it without the kit are WorldCover)
		if key == "moon" then
			-- (an unseen part the moon's mesh is laid on: its WorldAlpha keeps the mesh seen)
			local host = b:deco(V3(3.2, 3.2, 0.8), sign, color, M.Neon, { name = "LampSign", role = "sign_moon", transparency = 1 })
			host:SetAttribute("WorldAlpha", 0)
			b:deco(V3(3.2, 3.2, 0.8), sign, color, M.Neon, { shape = BALL, name = "LampSign", cover = true })
			b:deco(V3(2.9, 2.9, 1), sign * CFrame.new(1.1, 0.4, 0), dark(pal("wall"), 0.1), M.SmoothPlastic, { shape = BALL, name = "LampSign", cover = true })
		elseif key=="tide" then
            for j=-1,1 do
                b:deco(V3(4,.42,.5),sign*CFrame.new(0,j,0)*CFrame.Angles(0,0,.16),color,M.Neon,{name="Tide"})
            end
        elseif key == "star" then
			for a = 0, 2 do
				b:deco(V3(0.55, 4, 0.55), sign * CFrame.Angles(0, 0, math.rad(a * 60)), color, M.Neon, if a == 0 then { name = "LampSign", role = "sign_star" } else { name = "LampSign", cover = true })
			end
		else
			b:deco(V3(2.4, 2.4, 2.4), sign, color, M.Neon, { shape = BALL, name = "LampSign", role = "sign_sun" })
			for a = 0, 7 do
				b:deco(V3(0.4, 1.1, 0.4), sign * CFrame.Angles(0, 0, math.rad(a * 45)) * CFrame.new(0, 2, 0), color, M.Neon, { name = "LampSign", cover = true })
			end
		end
		local label = Instance.new("BillboardGui")
		label.Name = "LampName"
		label.Size = UDim2.fromOffset(110, 28)
		label.StudsOffset = Vector3.new(0, 3, 0)
		label.MaxDistance = 90
		label.Parent = flame
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.4
		t.Text = string.upper(key)
		t.Parent = label
		b:disc(room:at(x, 0, z), 12, SILVER, M.Metal, 0.3)
		table.insert(rules.lamps, { id = key, flame = flame, base = base, at = room:at(x, 6.4, z), color = color })
	end
	-- 3. the bell, hung from the roof over the middle of the room
	do
		local at = room:at(0, H - 11, D * 0.45)
		b:deco(V3(0.4, 11, 0.4), CFrame.new(at + V3(0, 5.5, 0)), dark(SILVER, 0.3), M.Metal, { name = "Chain", role = "chain" })
		local bell = b:deco(V3(5, 6, 6), CFrame.new(at - V3(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), dark(SILVER, 0.15), M.Metal, { shape = CYL, name = "Bell", role = "bell_great" })
		b:deco(V3(4.6, 4.6, 4.6), CFrame.new(at + V3(0, 1, 0)), dark(SILVER, 0.15), M.Metal, { shape = BALL, name = "Bell", cover = true })
		b:deco(V3(1.4, 1.4, 1.4), CFrame.new(at - V3(0, 4.8, 0)), SILVER, M.Metal, { shape = BALL, name = "Clapper" })
		bell:SetAttribute("Bell", true)
		b:light(bell, GLOW, 30, 0.6)
		rules.bell = bell
	end
	-- 4. the watchers' plinths, along the walls (what stands on them comes with the Gate's own)
	for _, z in { D * 0.3, D * 0.8 } do
		for side = -1, 1, 2 do
			local x = side * (W / 2 - 16)
			mark(room, b:post(room:at(x, 0, z), 1.2, 9, STONE, M.Slate, { name = "WatcherPlinth", role = "plinth" }))
			b:disc(room:at(x, 1.25, z), 7, GLOW, M.Neon, 0.75)
			table.insert(rules.watchers, room:at(x, 1.2, z))
		end
	end
	-- a cold ring on the floor in front of the way on (it opens when the lamps are lit right)
	b:flat(room, 0, D - 5, OW + 6, 0.6, GLOW, M.Neon, 0.5)
	return out
end
do
	local folder = script.Parent and script.Parent:FindFirstChild("Themes")
	for _, mod in (if folder then folder:GetChildren() else {}) do
		if mod:IsA("ModuleScript") and not THEMES[mod.Name] then
			local ok, made = pcall(function()
				local fn = require(mod :: any)
				return if type(fn) == "function" then fn(K) else fn
			end)
			if ok and type(made) == "table" and type(made.dress) == "function" then
				THEMES[mod.Name] = made
				if made.arch then
					ARCH[mod.Name] = made.arch
				end
				if made.pieces then
					PIECES[mod.Name] = made.pieces
				end
				if made.hazard then
					DungeonBuilder.HAZARDS[mod.Name] = made.hazard
				end
				if made.roles then
					ROLE_BY_THEME[mod.Name] = made.roles
				end
			else
				warn("[DungeonBuilder] the place " .. mod.Name .. " didn't load: " .. tostring(made))
			end
		end
	end
end

-- (a story's own places: no Gate of the city opens onto one, so they aren't in DungeonBuilder.themes)
DungeonBuilder.storyThemes = {} :: { [string]: boolean }
for id, file in { examhall = "ExamHall", ledgerhall = "LedgerHall", stairhall = "StairHall", measureroom = "MeasureRoom", kw_corrow = "KingsWorld", kw_isaura = "KingsWorld", kw_marrowen = "KingsWorld", kw_saverne = "KingsWorld" } do
	local ok, made = pcall(function()
		return (require(script.Parent:WaitForChild("Measure"):WaitForChild(file) :: any) :: any)(K, string.gsub(id, "^kw_", ""))
	end)
	if ok and type(made) == "table" then
		THEMES[id], ARCH[id], PIECES[id], DungeonBuilder.HAZARDS[id] = made, made.arch, made.pieces, made.hazard
		DungeonBuilder.storyThemes[id] = true
	else
		warn("[DungeonBuilder] " .. file .. " didn't load: " .. tostring(made))
	end
end

-- ── how a Gate's rooms are laid out (DungeonBuilder.plan) ──────────────────
--   linear    a chain of halls to the boss (what every Gate was)
--   branch    the way forks: two narrow halls side by side, one of them often a hoard; walking
--             into one seals the other, and both lead to the hall where they meet
--   descent   every hall lower than the last, a walled stair down between each
--   climb     a tower: the floors stacked, a ramp up the outside of each to the next
--   arena     one great room: every stage of the raid a round in it, its boss last
--   maze      a grid of small rooms: the way through, and dead ends off it (a chest in some)
--   gauntlet  long trapped runs against the clock between the fights
--   islands   floors of platforms over nothing: falling costs Health and puts you back
--   rush      a run of named champions, one a room, before the boss (A and S only)
--   hub       a great hall with a wing behind every door in its sides: any order, and the way on opens
--             when they are all done (two such halls, one after the other, in a long Gate)
--   loop      round four halls and back beside the first: the last opens a short way back to it
--   field     one great open cave of many grounds with no walls between them: any order, and once most
--             are taken there are several ways to the boss (the rest are yours to take or leave)
--   shaft     down a well: each floor's hatch opens under you and you drop to the next
-- (hub, loop, field and shaft are laid out in DungeonBuilder.placeMore; a hall you may take in any order
-- has room.group, and the doors that open when the group is done are the layout's `groups`)
-- A story or practice Gate is walked as written (always a chain), and so is a break.
local LAYOUT_OK = { linear = true, branch = true, descent = true, climb = true, arena = true, maze = true, gauntlet = true, islands = true, rush = true, hub = true, loop = true, field = true, shaft = true }
-- each rank leans its own way among what a place offers: E stays easy to read, D and C fork, B goes down
-- into something else (DungeonBuilder.TWO: the layouts a Gate of two places can have), A is wide open
DungeonBuilder.RANK_LAYOUT = {
	{ linear = 1.4, field = 1.3, maze = 0.7, gauntlet = 0.5 },
	{ branch = 1.6, maze = 1.3, loop = 1.3 },
	{ branch = 1.5, hub = 1.4, gauntlet = 1.3, islands = 1.2 },
	{ descent = 1.6, shaft = 1.4, climb = 1.3, linear = 1.3, field = 0.6, arena = 0.6 },
	{ arena = 1.8, field = 1.7, hub = 1.3, climb = 1.2 },
	{ hub = 1.4, field = 1.3, loop = 1.3, descent = 1.2, arena = 0.7 },
}
DungeonBuilder.TWO = { linear = true, branch = true, descent = true, climb = true, maze = true, gauntlet = true, shaft = true }
DungeonBuilder.LOSES = { branch = true, arena = true, gauntlet = true, field = true, rush = true }
-- (and what needs so many halls to be what it is: an E-rank Gate has two, so none of these come up there by
-- themselves. Asked for by name, the Gate gets the halls it takes)
DungeonBuilder.LEAST = { branch = 3, hub = 3, field = 3, shaft = 3, loop = 4 }
function DungeonBuilder.hallsOf(info: any, rank: number): number
	return DungeonBuilder.HALLS[rank] + (if info.kind == "red" or info.kind == "double" then 1 else 0)
end
function DungeonBuilder.layoutFor(info: any, rank: number): string
	if type(info.layout) == "string" and LAYOUT_OK[info.layout] then
		return if info.layout == "rush" and rank < 5 then "linear" elseif info.layout == "loop" and rank < 2 then "hub" else info.layout
	end
	local t = Types and type(info.theme) == "string" and Types.byId and Types.byId[info.theme]
	-- (a hall the board over the door promised: one everybody walks through, so nowhere that a fork, a run or a round
	-- on one floor would take its place)
	local sure = info.event ~= nil
	-- (a ride that was promised, a life's fifth Gate: DungeonFirst: laid out so that one fits)
	local rides = info.ride == true
	if (sure or rides) and (not t or type(t.layouts) ~= "table") then
		return "linear"
	end
	if not t or type(t.layouts) ~= "table" then
		return ({"branch","descent","climb","maze"})[1+math.abs(math.floor(info.seed or 0))%4]
	end
	local n = DungeonBuilder.hallsOf(info, rank)
	local opts, ws, total = {}, {}, 0
	for k, l in t.layouts do
		if LAYOUT_OK[l] and not (sure and DungeonBuilder.LOSES[l]) and not (rides and (not Ride.CHAINS[l] or l == "branch" or l == "gauntlet")) and not (l == "rush" and rank < 5) and (DungeonBuilder.LEAST[l] or 0) <= n then
			table.insert(opts, l)
			-- (the first a place lists is the commonest)
			local w = (if k == 1 then 2 else 1) * ((DungeonBuilder.RANK_LAYOUT[rank] or {})[l] or 1)
			table.insert(ws, w)
			total += w
		end
	end
	if #opts == 0 then
		return "linear"
	end
	local x = stream((tonumber(info.seed) or 1) * 61 + rank * 7 + #tostring(info.theme))() * total
	for i, w in ws do
		x -= w
		if x <= 0 then
			return opts[i]
		end
	end
	return opts[#opts]
end

-- what a layout does to a planned walk (out: the rooms, the boss room last)
function DungeonBuilder.applyLayout(out: { any }, kind: string, info: any, rank: number, rand: any): string?
	local n = #out - 1
	local halls = {}
	for p = 1, n do
		halls[p] = out[p]
	end
	local function plain(room: any): boolean
		return not room.mid and room.event ~= "vault" and room.event ~= "rest" and room.event ~= "corridor"
	end
	if kind == "gauntlet" then
		-- a third of the halls become runs against the clock (a trap corridor first)
		local want = math.max(1, math.floor((n - 1) / 3 + 0.5))
		local made = 0
		for _, room in halls do
			if room.event == "corridor" and made < want then
				room.event, room.shape = "gauntlet", "gauntlet"
				made += 1
			end
		end
		-- (never two of them one after the other: the second would be the same run again)
		local function alone(p: number): boolean
			return halls[p].event ~= "gauntlet" and not (halls[p - 1] and halls[p - 1].event == "gauntlet") and not (halls[p + 1] and halls[p + 1].event == "gauntlet")
		end
		for odd = 0, 1 do
			for p = 2, n do
				local room = halls[p]
				if made < want and p % 2 == odd and plain(room) and alone(p) then
					room.event, room.shape = "gauntlet", "gauntlet"
					made += 1
				end
			end
		end
	elseif kind == "arena" then
		-- every hall a round on the same floor: what needs a room of its own goes
		for _, room in halls do
			room.shape = "arena"
			if room.event ~= "hazard" and room.event ~= "surge" then
				room.event = nil
			end
		end
	elseif kind == "islands" then
		-- the fights are on platforms; a hoard, a quiet room, a cage and a mid-boss keep solid ground
		for _, room in halls do
			if room.event == "corridor" then
				room.event = "hazard"
			end
			if not room.mid and room.event ~= "vault" and room.event ~= "rest" and room.event ~= "rescue" then
				room.shape = "islands"
			elseif room.shape == "vault" or room.shape == "rest" then
				room.shape = room.event
			else
				room.shape = "hall"
			end
		end
	elseif kind == "climb" then
		for _, room in halls do
			if room.shape ~= "pillars" and room.shape ~= "ledge" and room.shape ~= "alcoves" then
				room.shape = "storey"
			end
		end
	elseif kind == "maze" then
		-- the grid: three abreast (two at E); the way through runs across a row, then on to the next
		local cols = if rank <= 1 then 2 else 3
		local path, used = {}, {}
		local r, c = 1, math.floor(rand(1, cols + 0.999))
		local left = n
		local rows = {}
		while left > 0 do
			local dir = if c <= 1 then 1 elseif c >= cols then -1 else (if rand() < 0.5 then -1 else 1)
			local room = if dir > 0 then cols - c + 1 else c
			local run = math.clamp(math.floor(rand(1, math.min(room, left) + 0.999)), 1, math.min(room, left))
			local cells = {}
			for k = 0, run - 1 do
				local cc = c + dir * k
				table.insert(path, { r, cc })
				table.insert(cells, cc)
				used[r .. ":" .. cc] = true
			end
			rows[r] = { cells = cells, dir = dir }
			left -= run
			c = c + dir * (run - 1)
			r += 1
		end
		local lastRow = r - 1
		-- dead ends: beside a row's way through, and in front of a room the way turns away from
		local annexes = {}
		for p, pos in path do
			local rr, cc = pos[1], pos[2]
			local nextPos = path[p + 1]
			local function free(r2: number, c2: number): boolean
				return r2 >= 1 and r2 <= lastRow and c2 >= 1 and c2 <= cols and not used[r2 .. ":" .. c2]
			end
			for _, dc in { -1, 1 } do
				if free(rr, cc + dc) and #annexes < 2 + math.floor(rank / 2) and rand() < 0.7 then
					used[rr .. ":" .. (cc + dc)] = true
					table.insert(annexes, { r = rr, c = cc + dc, from = p, side = if dc > 0 then "right" else "left", kind = if rand() < 0.5 then "chest" else "empty" })
				end
			end
			if nextPos and nextPos[1] == rr and free(rr + 1, cc) and #annexes < 2 + math.floor(rank / 2) and rand() < 0.5 then
				used[(rr + 1) .. ":" .. cc] = true
				table.insert(annexes, { r = rr + 1, c = cc, from = p, side = "far", kind = if rand() < 0.4 then "chest" else "empty" })
			end
		end
		for p, room in halls do
			room.shape = "cell"
			room.cell = path[p]
			if room.event == "corridor" then
				room.event = "hazard"
			end
			room.annexes = 0
			for _, a in annexes do
				if a.from == p then
					room.annexes += 1
				end
			end
		end
		out[1].maze = { cols = cols, annexes = annexes }
	elseif kind == "branch" then
		-- one fork, as far in as it fits: a plain hall before it, one after it
		-- (a C-rank Gate is too short for a guardian and a fork: the fork is its event)
		if rank == 3 and info.kind ~= "double" then
			for _, h in halls do
				h.mid = nil
			end
		end
		local opts = {}
		for p = 2, n - 1 do
			if plain(halls[p - 1]) and plain(halls[p + 1]) and not halls[p].mid and halls[p].event ~= "corridor" then
				table.insert(opts, p)
			end
		end
		if #opts == 0 then
			-- (every hall has a special one beside it: the fork takes the place of the one that matters
			-- least, a trap corridor before a hoard before a quiet room. A Gate said to fork forks)
			local COST = { corridor = 1, vault = 2, rest = 4 }
			local best = math.huge
			for p = 2, n - 1 do
				local a, b, me = halls[p - 1], halls[p + 1], halls[p]
				if not (a.mid or b.mid or me.mid) then
					local cost = (COST[a.event or ""] or 0) + (COST[b.event or ""] or 0) + (if me.event == "corridor" then 1 else 0)
					if cost < best then
						best, opts = cost, { p }
					end
				end
			end
			if #opts == 0 then
				return "linear"
			end
			local p = opts[1]
			for q = p - 1, p + 1 do
				if halls[q].event == "corridor" or (q ~= p and not plain(halls[q])) then
					halls[q].event = nil
				end
			end
		end
		local p = opts[math.floor(rand(1, #opts + 0.999))]
		local room = halls[p]
		local mine = if room.event == "vault" or room.event == "rest" then nil else room.event
		-- (a hoard on one side, an easy way on the other, and a board over each door: DungeonForks)
		local left, right = DungeonBuilder.Forks.sides(rand, mine)
		room.branch = { left, right }
		room.event = room.branch[1].event
		room.shape = "wing"
		halls[p - 1].shape = "hall"
		halls[p + 1].shape = "hall"
	elseif kind == "hub" or kind == "loop" or kind == "field" or kind == "shaft" then
		if n < 3 or (kind == "loop" and n < 4) then
			return "linear"
		end
		for _, room in halls do
			if room.event == "corridor" or room.event == "collapse" then
				room.event = "hazard"
			end
			room.shape = "court"
		end
		local function calm(room: any): boolean
			return not room.mid and room.event ~= "vault" and room.event ~= "rest" and room.event ~= "rescue"
		end
		-- (what stands at a crossing is a plain fight: anything special changes places with a plain hall)
		local function plainAt(p: number, from: number, to: number)
			if not calm(halls[p]) then
				for q = from, to do
					if calm(halls[q]) then
						halls[p].mid, halls[q].mid = halls[q].mid, halls[p].mid
						halls[p].event, halls[q].event = halls[q].event, halls[p].event
						return
					end
				end
			end
		end
		if kind == "hub" then
			local count = math.ceil(n / 5)
			local p = 1
			for c = 1, count do
				local size = math.floor((n - p + 1) / (count - c + 1) + 0.5)
				plainAt(p, p + 1, p + size - 1)
				halls[p].hub = { c = c, wings = size - 1 }
				halls[p].shape = "hub"
				for j = 1, size - 1 do
					halls[p + j].hub = { c = c, j = j, wings = size - 1 }
					halls[p + j].group = c
				end
				p += size
			end
			out[1].groups = {}
			for c = 1, count do
				local need = 0
				for _, room in halls do
					if room.group == c then
						need += 1
					end
				end
				out[1].groups[c] = { need = need, of = need }
			end
		elseif kind == "field" then
			plainAt(1, 2, n)
			for q = 2, n do
				halls[q].group = 1
			end
			-- (a mid-boss is never one of those left behind unseen: it counts like any other)
			out[1].groups = { { need = math.max(2, math.ceil((n - 1) * 0.6)), of = n - 1 } }
			if n - 1 < 2 then
				out[1].groups[1].need = n - 1
			end
		end
	elseif kind == "rush" then
		-- a champion every other hall (the place's own first), a quiet room or a hoard between
		local pool = {}
		local t = Types and Types.byId and Types.byId[info.theme or ""]
		if t then
			table.insert(pool, "mid_" .. t.id)
		end
		if Types and Types.list then
			local fam = {}
			for _, f in (t and t.families) or {} do
				fam[f] = true
			end
			local near, rest = {}, {}
			for _, o in Types.list do
				if o ~= t and not o.breakOnly then
					local shares = false
					for _, f in o.families or {} do
						if fam[f] then
							shares = true
						end
					end
					table.insert(if shares then near else rest, "mid_" .. o.id)
				end
			end
			for _, list in { near, rest } do
				for i = #list, 2, -1 do
					local j = math.floor(rand(1, i + 0.999))
					list[i], list[j] = list[j], list[i]
				end
				for _, id in list do
					table.insert(pool, id)
				end
			end
		end
		local k = 0
		for p = 1, n do
			local room = halls[p]
			if p % 2 == 0 or p == n then
				k += 1
				room.mid, room.champion, room.event = true, pool[k], nil
				room.shape = if k % 2 == 0 then "cavern" else "hall"
			elseif p > 1 and room.event ~= "vault" and room.event ~= "rest" then
				-- (High-Danger has no quiet rooms below S: DungeonBuilder.plan)
				room.event = if rand() < 0.35 and (info.mode ~= "crisis" or rank >= 6) then "rest" else nil
				room.shape = if room.event == "rest" then "rest" else room.shape
			end
		end
		-- (the place's own mid-boss may stand between two of them: no two in a row fight on the same floor)
		for p = 2, n do
			local was, room, nxt = halls[p - 1], halls[p], halls[p + 1]
			if was.mid and room.mid and was.shape == room.shape then
				for _, s in { "hall", "pillars", "cavern" } do
					if s ~= was.shape and not (nxt and nxt.mid and nxt.shape == s) then
						room.shape = s
						break
					end
				end
			end
		end
	end
end

-- ── FLOOR AND CEILING DETAIL (every place) ─────────────────────────────────
-- What keeps a hall from being a bare plane with its dressing on the walls: a pattern laid in the
-- floor (tiles, flagstones, planks, cracks, frost, moss, sand ripples, puddles, roots, glowing
-- veins, a checker, rugs), low scatter at the foot of the walls (rubble, bones, leaves, shards,
-- books, gears, candles...), a centrepiece in a hall's middle (a rune circle, a mosaic, a pool, a
-- hearth, a compass), and depth overhead (beams, ribs, chains, hanging roots, pipes, drapes, points
-- of rock or ice, shafts of light), with lanterns in the place's own colour (`pool`) throwing
-- pools of light on the floor. Nothing on the open floor stands more than 0.4 above it, nothing
-- hangs lower than 14, the scatter keeps within 11 of the wall and none of it is solid: no monster
-- has anything new to steer round (they have no pathfinding). It is laid last, out of what the
-- Gate's part budget has left up to GATE_DETAIL of it, shared out by the rooms' budgets, no room
-- past DETAIL_SHARE of its own (or the place's own `share`); in a room, the lanterns, the pattern,
-- the centrepiece, what's overhead and the scatter, each sized to its share of what there is.
local DETAIL_SHARE = 0.86
local GATE_DETAIL = 0.83
DungeonBuilder.DETAIL_SHARE = DETAIL_SHARE
DungeonBuilder.GATE_DETAIL = GATE_DETAIL
local DETAIL: { [string]: any }
DETAIL = {
	cavern = { floor = "cracks", scatter = { "rubble", "shards" }, ceiling = "points", pool = Color3.fromRGB(255, 110, 190) },
	mine = { floor = "cracks", scatter = { "rubble", "crates" }, ceiling = "beams" },
	nest = { floor = "strands", scatter = { "bones", "pebbles" }, ceiling = "webs" },
	fort = { floor = "planks", centre = "hearth", scatter = { "crates", "pots" } },
	crypt = { floor = "flags", centre = "runes", scatter = { "bones", "candles" }, ceiling = "chains", pool = Color3.fromRGB(255, 160, 80) },
	ruin = { floor = "tiles", centre = "mosaic", scatter = { "rubble", "kelp" }, pool = Color3.fromRGB(255, 196, 100) },
	grove = { floor = "moss", scatter = { "leaves", "shrooms" }, ceiling = "roots" },
	ice = { floor = "frost", centre = "pool", scatter = { "shards", "drift" }, ceiling = "ribs", pool = Color3.fromRGB(90, 170, 255) },
	forge = { floor = "grates", centre = "runes", scatter = { "scrap", "embers" }, ceiling = "chains" },
	hive = { floor = "cells", scatter = { "shards", "pebbles" }, ceiling = "drapes" },
	throne = { floor = "tiles", scatter = { "candles", "rubble" }, ceiling = "chains" },
	snowfield = { floor = "drifts", scatter = { "shards", "drift" }, pool = Color3.fromRGB(120, 150, 255) },
	ridge = { floor = "cracks", scatter = { "feathers", "pebbles" }, pool = Color3.fromRGB(255, 120, 90) },
	lair = { floor = "veins", scatter = { "coins", "embers" }, ceiling = "points" },
	toybox = { floor = "checker", centre = "mosaic", scatter = { "toys" }, ceiling = "drapes" },
	slime = { floor = "puddles", scatter = { "pebbles", "shrooms" }, ceiling = "points" },
	market = { floor = "rugs", scatter = { "crates", "pots" }, ceiling = "drapes" },
	mushroom = { floor = "veins", scatter = { "shrooms" } },
	den = { floor = "straw", centre = "hearth", scatter = { "bones", "pebbles" }, ceiling = "roots" },
	subway = { floor = "tiles", scatter = { "scrap", "puddle" }, ceiling = "pipes", pool = Color3.fromRGB(120, 220, 170) },
	graveyard = { floor = "flags", scatter = { "leaves", "candles" }, pool = Color3.fromRGB(140, 120, 255) },
	bog = { floor = "puddles", scatter = { "kelp", "pebbles" }, pool = Color3.fromRGB(255, 180, 80) },
	coral = { floor = "ripples", centre = "pool", scatter = { "kelp", "coins" }, pool = Color3.fromRGB(60, 200, 220) },
	bamboo = { floor = "leaves", scatter = { "pebbles", "leaves" }, pool = Color3.fromRGB(255, 170, 90) },
	thornmaze = { floor = "roots", scatter = { "leaves", "pebbles" }, pool = Color3.fromRGB(255, 90, 130) },
	burrows = { floor = "ripples", scatter = { "bones", "pebbles" }, ceiling = "roots", pool = Color3.fromRGB(255, 150, 60) },
	tomb = { floor = "tiles", centre = "mosaic", scatter = { "pots", "rubble" }, ceiling = "beams", pool = Color3.fromRGB(80, 170, 255) },
	quarry = { floor = "cracks", scatter = { "rubble", "pebbles" }, pool = Color3.fromRGB(255, 150, 60) },
	jungle = { floor = "moss", centre = "mosaic", scatter = { "leaves", "rubble" }, pool = Color3.fromRGB(110, 255, 150) },
	manor = { floor = "planks", scatter = { "candles", "books" }, ceiling = "beams" },
	clockwork = { floor = "grates", scatter = { "gears", "scrap" }, ceiling = "pipes" },
	roots = { floor = "roots", scatter = { "shrooms", "leaves" }, ceiling = "roots" },
	warcamp = { floor = "straw", centre = "hearth", scatter = { "crates", "rubble" } },
	colosseum = { floor = "ripples", centre = "compass", scatter = { "pebbles", "rubble" }, pool = Color3.fromRGB(255, 110, 70) },
	drowned = { floor = "tiles", scatter = { "rubble", "kelp" }, pool = Color3.fromRGB(80, 210, 220) },
	crevasse = { floor = "frost", scatter = { "shards", "drift" }, pool = Color3.fromRGB(90, 150, 255) },
	sanctum = { floor = "tiles", centre = "runes", scatter = { "petals" }, ceiling = "ribs" },
	saltflat = { floor = "salt", scatter = { "salt", "pebbles" }, pool = Color3.fromRGB(255, 150, 90) },
	library = { floor = "planks", scatter = { "books", "candles" }, ceiling = "beams" },
	citadel = { floor = "frost", centre = "runes", scatter = { "shards" }, ceiling = "ribs", pool = Color3.fromRGB(130, 140, 255) },
	lavatube = { floor = "veins", scatter = { "embers", "rubble" }, ceiling = "points" },
	cathedral = { floor = "checker", centre = "mosaic", scatter = { "candles" }, pool = Color3.fromRGB(255, 120, 210) },
	obsidian = { scatter = { "glass", "rubble" }, ceiling = "chains" },
	mirror = { floor = "checker", scatter = { "glass", "candles" }, ceiling = "chains", pool = Color3.fromRGB(190, 110, 255) },
	roost = { floor = "cracks", scatter = { "feathers", "bones" } },
	skyisle = { floor = "moss", scatter = { "pebbles", "feathers" }, pool = Color3.fromRGB(255, 210, 120) },
	giant = { floor = "planks", centre = "hearth", scatter = { "crates", "pots" }, ceiling = "beams" },
	caldera = { floor = "veins", scatter = { "embers", "rubble" } },
	stormpeak = { floor = "puddles", scatter = { "pebbles", "rubble" }, pool = Color3.fromRGB(150, 120, 255) },
	lichtower = { floor = "tiles", centre = "runes", scatter = { "candles", "bones" }, ceiling = "chains" },
	bastion = { floor = "grates", scatter = { "scrap", "gears" }, ceiling = "chains" },
	starfall = { floor = "veins", scatter = { "shards", "rubble" }, pool = Color3.fromRGB(120, 255, 210) },
	rift = { floor = "stars", scatter = { "shards" }, pool = Color3.fromRGB(255, 90, 200) },
	celestial = { floor = "tiles", centre = "compass", scatter = { "petals" }, pool = Color3.fromRGB(255, 200, 110) },
	orchard = { floor = "leaves", scatter = { "leaves", "petals" }, pool = Color3.fromRGB(255, 190, 90) },
	pantry = { floor = "planks", scatter = { "pots", "crates" }, ceiling = "beams" },
	luggage = { floor = "tiles", centre = "compass", scatter = { "scrap", "toys" }, ceiling = "pipes" },
	lilypond = { floor = "puddles", scatter = { "petals", "kelp" }, pool = Color3.fromRGB(255, 160, 200) },
	papergarden = { floor = "rugs", centre = "mosaic", scatter = { "petals", "books" }, ceiling = "drapes" },
	funfair = { floor = "planks", centre = "compass", scatter = { "toys", "straw" }, ceiling = "drapes" },
	carnival = { floor = "planks", centre = "compass", scatter = { "crates", "candles" } },
	lastshow = { floor = "planks", centre = "compass", scatter = { "crates", "candles" } },
	nightschool = { floor = "planks", scatter = { "books", "scrap" }, ceiling = "pipes" },
	wreck = { floor = "planks", scatter = { "kelp", "coins" }, ceiling = "beams", pool = Color3.fromRGB(90, 220, 200) },
	opera = { floor = "rugs", centre = "mosaic", scatter = { "petals", "candles" }, ceiling = "drapes" },
	observatory = { floor = "tiles", centre = "compass", scatter = { "gears", "glass" }, ceiling = "ribs", pool = Color3.fromRGB(120, 190, 255) },
	hourglass = { floor = "ripples", centre = "compass", scatter = { "rubble", "coins" }, pool = Color3.fromRGB(255, 214, 130) },
	leviathan = { floor = "veins", scatter = { "bones", "kelp" }, ceiling = "drapes", pool = Color3.fromRGB(90, 226, 210) },
	upturned = { floor = "flags", centre = "compass", scatter = { "rubble", "glass" }, pool = Color3.fromRGB(255, 210, 140) },
	eclipse = { floor = "tiles", centre = "compass", scatter = { "rubble", "coins" }, pool = Color3.fromRGB(255, 160, 70) },
	glasswood = { floor = "moss", scatter = { "glass", "shards" }, pool = Color3.fromRGB(196, 160, 255) },
	worldspine = { floor = "cracks", scatter = { "bones", "rubble" }, pool = Color3.fromRGB(255, 96, 70) },
	glasssea = { floor = "ripples", centre = "pool", scatter = { "coins", "shards" }, pool = Color3.fromRGB(190, 216, 255) },
	choir = { floor = "checker", centre = "mosaic", scatter = { "candles", "books" }, ceiling = "ribs", pool = Color3.fromRGB(255, 220, 130) },
	dyingstar = { floor = "veins", scatter = { "embers", "rubble" }, pool = Color3.fromRGB(255, 200, 120) },
	kingsroad = { floor = "flags", scatter = { "coins", "candles" }, ceiling = "chains", pool = Color3.fromRGB(190, 110, 255) },
	firstgate = { floor = "tiles", centre = "runes", scatter = { "shards", "rubble" }, pool = Color3.fromRGB(110, 190, 255) },
}
DungeonBuilder.DETAIL = DETAIL

local SCATTER_COLORS = {
	leaves = { rgb(96, 74, 40), rgb(120, 90, 46), rgb(70, 86, 40), rgb(138, 70, 36) },
	books = { rgb(120, 40, 36), rgb(40, 60, 110), rgb(60, 90, 50), rgb(110, 84, 40), rgb(70, 50, 80) },
	toys = { rgb(230, 70, 70), rgb(70, 140, 230), rgb(250, 200, 60), rgb(90, 200, 110), rgb(200, 100, 220) },
	petals = { rgb(240, 200, 230), rgb(255, 230, 170), rgb(210, 220, 255) },
	feathers = { rgb(70, 60, 56), rgb(150, 120, 90), rgb(190, 180, 170) },
}

DungeonBuilder.DETAIL, DungeonBuilder.SCATTER_COLORS = DETAIL, SCATTER_COLORS
-- where a rug lies: on the way to the next door, before what stands out on the floor, before a stall
function DungeonBuilder.layRugs(b: any, room: any, n: number, r: (number, number) -> number)
	local W, D = room.W, room.D
	local spots = {}
	local function spot(x: number, z: number, along: boolean?)
		table.insert(spots, { x, z, along == true })
	end
	if room.kind == "halls" and not room.runner then
		spot(0, D * 0.22)
		local to = room.exitTo
		local gap = to and to.side ~= "far" and room.gaps and room.gaps[to.side] and room.gaps[to.side][1]
		if gap then
			spot((if to.side == "left" then -1 else 1) * (W / 2 - 22), gap, true)
		else
			spot(0, D * 0.8)
		end
	end
	for _, q in room.shades or {} do
		if room.kind == "halls" and q.stand then
			spot(q.x - (if q.x < 0 then -1 else 1) * (q.hx + 1), q.z)
		end
	end
	local stalls = room.rugSpots or {}
	for k = 1, #stalls do -- (spread over the hall, not the first five of one wall)
		local q = stalls[(k * 7 + (room.index or 1)) % #stalls + 1]
		spot(q[1], q[2])
	end
	for k = 0, 3 do
		spot((if k % 2 == 0 then -1 else 1) * W * 0.32, D * (0.3 + k * 0.14))
	end
	local laid = 0
	for _, q in spots do
		if laid >= n then
			break
		end
		if b:rug(room, q[1], q[2], r(7, 9), r(10, 13), Builder.WORN[(laid + (room.index or 1)) % #Builder.WORN + 1], r(-0.1, 0.1) + (if q[3] then math.pi / 2 else 0)) then
			laid += 1
		end
	end
end
local function floorDetail(b: any, room: any, S: any, cap: number, used: () -> number, seed: number)
	local d = S.detail or DETAIL[b.theme]
	if not d or room.kind == "break" then
		return
	end
	local r = stream(seed)
	local function can(n: number): boolean
		return used() + n <= cap
	end
	-- (a small room's budget has little left over: each part of the detail is sized to its share of
	-- what there is, so there is some of every part rather than all of one)
	local A = cap - used()
	if A < 4 then
		return
	end
	local function fit(want: number, per: number, frac: number): number
		local allow = math.min(math.floor(A * frac), cap - used())
		return math.clamp(math.floor(allow / per), 0, want)
	end
	local W, D, H = room.W, room.D, room.H
	local base = S.floor[1]
	local trimColor = trimOf(S)
	local accent = d.accent or pale(S.light, 0.15)
	local onIslands = room.islands ~= nil
	local open = not onIslands and room.annex == nil
	local x0, x1, z0, z1 = -W / 2 + 13, W / 2 - 13, 12, D - 12
	if room.kind == "boss" then
		z1 = D - 26 -- (the far end is the boss's own set)
	end
	local function rx(): number
		return r(x0, x1)
	end
	local function rz(): number
		return r(z0, z1)
	end
	local mat = d.mat or S.floor[2]
	local top = H
	-- the floor's lie: darker along the walls, so the ground to
	-- fight on reads at a glance
	if open and W >= 60 and D >= 60 and can(5) then
		local cave = S.wall[2] == M.Rock or S.wall[2] == M.Basalt or S.wall[2] == M.Ground
		-- (under every other mark on the floor)
		local function lay(...: any)
			local p = b:flat(room, ...)
			p.CFrame = CFrame.new(0, -(b.flats % 7) * 0.012 - 0.008, 0) * p.CFrame
		end
		local band = math.clamp(W * 0.11, 9, 20)
		for side = -1, 1, 2 do
			lay(side * (W / 2 - band / 2 + 0.5), D / 2, band + 1, D - 1, dark(base, 0.34), mat, 0, if cave then side * 0.02 else 0)
		end
		if room.kind == "boss" then
			lay(0, D - band / 2, W - band * 2, band, dark(base, 0.34), mat)
		end
	end
	-- lanterns low over the floor (under an open sky, lamps at the foot of the walls) in the
	-- place's own colour, each with its pool of coloured light on the floor below
	if d.pool and not room.annex then
		local n = fit(if D >= 150 then 3 else 2, 3, 0.3)
		if n > 0 then
			for k = 1, n do
				local side = if k % 2 == 0 then -1 else 1
				local z = (k - 0.5) / n * D + r(-8, 8)
				if S.sky then
					local x = side * (W / 2 - 3)
					b:deco(V3(2.2, 3, 2.2), room:cf(x, 1.5, z), dark(S.wall[1], 0.45), S.wall[2], { name = "LampFoot", role = false })
					local holder = b:deco(V3(1.6, 2.2, 1.6), room:cf(x, 4.1, z), d.pool, M.Neon, { transparency = 0.05, name = "Lamp", role = false })
					b:light(holder, d.pool, 44, 3)
				else
					local x = side * (W / 2 - r(18, 26))
					local hang = 16 + r(0, 3)
					local len = math.max(3, top - hang - 2.2)
					b:deco(V3(0.3, len, 0.3), room:cf(x, top - len / 2, z), rgb(60, 60, 66), M.Metal, { name = "Chain", role = "chain" })
					-- (a lantern in a cage: a bare glowing block on a chain was a pink square in the air)
					local tint = pale(d.pool, 0.35)
					local holder = b:deco(V3(1.8, 2.2, 1.8), room:cf(x, hang + 1.1, z), tint, M.Neon, { transparency = 0.05, name = "Lantern", role = "lantern_cage" })
					b:light(holder, tint, 46, 3)
				end
			end
		end
	end
	-- ── the pattern in the floor ──
	local kind = if open then d.floor else nil
	-- (a boss's floor: only what is laid in it to be read, its seal and the marks that wake. Odd slabs and
	-- stray cracks there looked like danger, or like a floor with holes in its picture)
	if room.kind == "boss" and kind ~= "tiles" and kind ~= "checker" and kind ~= "planks" and kind ~= "rugs" then
		kind = nil
	end
	if kind == "tiles" or kind == "checker" then
		-- grout lines both ways (tiles); a checker of darker squares down the middle (checker)
		local step = d.step or (if kind == "checker" then 16 else 24)
		if kind == "tiles" then
			local L = fit(60, 1, 0.45)
			local nx = math.floor((x1 - x0) / step)
			local nz = math.floor((z1 - z0) / step)
			while nx + nz + 2 > L and step < 72 do
				step += 8
				nx, nz = math.floor((x1 - x0) / step), math.floor((z1 - z0) / step)
			end
			if nx + nz + 2 <= L then
				local g = d.tint or dark(base, 0.45)
				for i = 0, nx do
					b:flat(room, -nx * step / 2 + i * step, (z0 + z1) / 2, 1.1, z1 - z0, g, mat)
				end
				for j = 0, nz do
					b:flat(room, 0, (z0 + z1) / 2 - nz * step / 2 + j * step, x1 - x0, 1.1, g, mat)
				end
			end
		else
			local cols = math.min(6, math.floor((x1 - x0) / step))
			local rows = math.min(8, math.floor((z1 - z0) / step), math.floor(fit(24, 1, 0.45) * 2 / math.max(1, cols)))
			if rows >= 2 then
				local g = d.tint or dark(base, 0.4)
				for i = 0, cols - 1 do
					for j = 0, rows - 1 do
						if (i + j) % 2 == 0 then
							b:flat(room, (i - (cols - 1) / 2) * step, (z0 + z1) / 2 + (j - (rows - 1) / 2) * step, step, step, g, mat)
						end
					end
				end
			end
		end
	elseif kind == "flags" or kind == "drifts" or kind == "salt" then
		-- flagstones (or snowdrifts, or salt crusts): irregular slabs, a shade either side of the floor
		local n = fit(if kind == "flags" then 12 else 8, 1, if kind == "salt" then 0.3 else 0.45)
		if n >= 2 then
			for k = 1, n do
				local c = if k % 2 == 0 then dark(base, r(0.08, 0.2)) else pale(base, r(0.04, 0.1))
				if kind == "salt" then
					c = pale(base, r(0.1, 0.25))
				end
				if kind == "drifts" then
					b:disc(room:at(rx(), 0, rz()), r(14, 30), c, S.floor[2], 0)
				else
					local s = if kind == "salt" then r(14, 26) else r(11, 20)
					b:flat(room, rx(), rz(), s, s * r(0.6, 1.2), c, mat, 0, r(-0.4, 0.4))
				end
			end
			if kind == "salt" then
				-- (the crust's cracks)
				for _ = 1, fit(6, 1, 0.15) do
					b:flat(room, rx(), rz(), 0.8, r(10, 22), dark(base, 0.35), mat, 0, r(0, math.pi))
				end
			end
		end
	elseif kind == "planks" then
		local step = 9
		local L = fit(40, 1, 0.45)
		local n = math.floor((x1 - x0) / step)
		while n + 1 > L - 2 and step < 40 do
			step += 4
			n = math.floor((x1 - x0) / step)
		end
		if n + 3 <= L then
			local g = d.tint or dark(base, 0.4)
			for i = 0, n do
				b:flat(room, -n * step / 2 + i * step, (z0 + z1) / 2, 0.5, z1 - z0, g, mat)
			end
			-- (a few boards a shade off)
			for _ = 1, math.clamp(L - n - 1, 0, 4) do
				b:flat(room, -n * step / 2 + math.floor(r(0, n)) * step + step / 2, rz(), step - 0.8, r(16, 30), pale(base, 0.08), mat)
			end
		end
	elseif kind == "cracks" or kind == "veins" or kind == "roots" or kind == "strands" then
		-- a few long lines that wander: cracks (dark), veins (glowing), roots (thick, brown),
		-- strands of web (pale, faint)
		local segs = 3
		local lines = fit(5, segs, 0.45)
		if lines >= 1 then
			for _ = 1, lines do
				local x, z, yaw = rx(), rz(), r(0, math.pi * 2)
				for _ = 1, segs do
					local len = if kind == "roots" then r(10, 18) else r(6, 14)
					local mx, mz = x + math.sin(yaw) * len / 2, z + math.cos(yaw) * len / 2
					if kind == "veins" then
						b:flat(room, mx, mz, r(1, 1.6), len, accent, M.Neon, 0.3, yaw)
					elseif kind == "roots" then
						b:flat(room, mx, mz, r(2, 3.4), len, d.tint or rgb(70, 50, 34), M.Wood, 0, yaw)
					elseif kind == "strands" then
						b:flat(room, mx, mz, 0.3, len * 1.6, rgb(220, 220, 214), M.SmoothPlastic, 0.45, yaw)
					else
						b:flat(room, mx, mz, r(1, 1.6), len, d.tint or dark(base, 0.6), mat, 0, yaw)
					end
					x, z = x + math.sin(yaw) * len, z + math.cos(yaw) * len
					x, z = math.clamp(x, x0, x1), math.clamp(z, z0, z1)
					yaw += r(-0.8, 0.8)
				end
			end
		end
	elseif kind == "frost" or kind == "moss" or kind == "puddles" or kind == "cells" or kind == "leaves" or kind == "stars" then
		-- patches: frost (pale, half-seen), moss (greens), puddles (dark, glossy), wax cells,
		-- leaf litter, points of starlight
		local n = fit(if kind == "leaves" or kind == "stars" then 14 else 8, 1, 0.45)
		if n >= 2 then
			for k = 1, n do
				local at = room:at(rx(), 0, rz())
				if kind == "frost" then
					b:disc(at, r(10, 24), rgb(190, 224, 250), M.Ice, 0.55)
				elseif kind == "moss" then
					b:disc(at, r(8, 22), rgb(54, 84, 40):Lerp(rgb(90, 110, 50), r(0, 1)), M.Grass, 0)
				elseif kind == "puddles" then
					b:disc(at, r(5, 16), d.tint or dark(base, 0.55), M.Glass, 0.2)
				elseif kind == "cells" then
					b:disc(at, r(6, 10), rgb(220, 150, 40), M.Neon, 0.7)
				elseif kind == "leaves" then
					local list = SCATTER_COLORS.leaves
					b:disc(at, r(4, 9), list[k % #list + 1], M.Grass, 0)
				else
					b:disc(at, r(1.4, 3.2), accent, M.Neon, 0.1)
				end
			end
			if kind == "frost" then
				for _ = 1, fit(2, 1, 0.1) do
					b:flat(room, rx(), rz(), 0.6, r(14, 26), rgb(220, 240, 255), M.Ice, 0.4, r(0, math.pi))
				end
			end
		end
	elseif kind == "ripples" then
		local n = fit(10, 1, 0.45)
		if n >= 2 then
			for k = 1, n do
				local z = z0 + (k - 0.5) / n * (z1 - z0)
				b:flat(room, r(-6, 6), z, (x1 - x0) * r(0.6, 0.95), 1.8, d.tint or dark(base, 0.3), mat, 0, r(-0.06, 0.06))
			end
		end
	elseif kind == "grates" then
		for _ = 1, fit(5, 2, 0.45) do
			do
				local x, z = rx(), rz()
				local w, l = r(8, 14), r(6, 10)
				b:flat(room, x, z, w + 1.4, l + 1.4, rgb(54, 54, 60), M.Metal, 0)
				b:flat(room, x, z, w, l, rgb(30, 30, 34), M.DiamondPlate, 0)
			end
		end
	elseif kind == "rugs" then
		DungeonBuilder.layRugs(b, room, fit(Builder.RUGS, 5, 0.6), r)
	elseif kind == "straw" then
		do
			for _ = 1, fit(14, 1, 0.45) do
				b:flat(room, rx(), rz(), r(2, 5), r(3, 7), rgb(150, 124, 60):Lerp(rgb(110, 90, 50), r(0, 1)), M.Fabric, 0, r(0, math.pi))
			end
		end
	end
	-- ── a centrepiece in a hall's middle (flat, walked over) ──
	local cz = D / 2
	local centre = if open and room.kind == "halls" and W >= 90 and D >= 90 and room.event == nil and A >= 30 then d.centre else nil
	if centre == "runes" and can(8) then
		local at = room:at(0, 0, cz)
		b:disc(at, 30, accent, M.Neon, 0.5)
		b:disc(at, 27, dark(base, 0.15), mat, 0)
		b:disc(at, 15, accent, M.Neon, 0.5)
		b:disc(at, 12.6, dark(base, 0.25), mat, 0)
		for k = 0, 3 do
			b:flat(room, 0, cz, 1, 24, accent, M.Neon, 0.45, k * math.pi / 4)
		end
	elseif centre == "mosaic" and can(8) then
		local at = room:at(0, 0, cz)
		b:disc(at, 34, trimColor, mat, 0)
		b:disc(at, 29, dark(base, 0.3), mat, 0)
		b:disc(at, 20, d.tint or pale(trimColor, 0.1), mat, 0)
		b:disc(at, 9, accent, M.Neon, 0.35)
		for k = 0, 3 do
			b:flat(room, 0, cz, 1.4, 28, trimColor, mat, 0, k * math.pi / 4 + math.pi / 8)
		end
	elseif centre == "compass" and can(6) then
		for k = 0, 3 do
			b:flat(room, 0, cz, 2.4, if k % 2 == 0 then 40 else 26, trimColor, mat, 0, k * math.pi / 4)
		end
		b:disc(room:at(0, 0, cz), 10, trimColor, mat, 0)
		b:disc(room:at(0, 0, cz), 5, accent, M.Neon, 0.3)
	elseif centre == "pool" and can(3) then
		local at = room:at(0, 0, cz)
		b:disc(at, 30, trimColor, M.Slate, 0)
		b:disc(at, 26, dark(d.pool or S.light, 0.6), M.Glass, 0.1)
	elseif centre == "hearth" and can(7) then
		local at = room:at(0, 0, cz)
		b:disc(at, 16, rgb(60, 56, 52), M.Slate, 0)
		b:disc(at, 12, rgb(40, 36, 34), M.Basalt, 0)
		for k = 1, 4 do
			local a = k * math.pi / 2 + r(-0.3, 0.3)
			b:disc(at + V3(math.cos(a) * 3, 0, math.sin(a) * 3), r(1.4, 2.4), rgb(255, 130, 50), M.Neon, 0.25)
		end
		b:disc(at, 3, rgb(255, 180, 80), M.Neon, 0.1)
	end
	-- ── overhead: depth in the ceiling (a roof's; the open sky keeps its own) ──
	local ceil = if S.sky then nil else d.ceiling
	local cc = d.ceilColor or dark(if S.roof then S.roof[1] else S.wall[1], 0.25)
	local cm = d.ceilMat or (if S.roof then S.roof[2] else S.wall[2])
	if ceil == "beams" then
		local n = fit(math.max(2, math.floor(D / 34)), 1, 0.3)
		if n >= 2 then
			for k = 1, n do
				b:deco(V3(W, 2.4, 2.6), room:cf(0, top - 1.4, (k - 0.5) / n * D), cc, cm, { name = "Beam", role = if cm == M.Wood or cm == M.WoodPlanks then "timber_beam" else false })
			end
			for side = -1, 1, 2 do
				if can(1) and A >= 24 then
					b:deco(V3(2, 2, D), room:cf(side * W / 4, top - 3.6, D / 2), cc, cm, { name = "Beam", role = false })
				end
			end
		end
	elseif ceil == "ribs" then
		local n = fit(math.max(2, math.floor(D / 40)), 2, 0.3)
		-- (they meet under the roof and come down to the walls: in a wide hall their upper halves went through it)
		local fall = math.clamp(W * 0.077, 1, math.max(1, (top - 18) / 2))
		if n >= 1 then
			for k = 1, n do
				for side = -1, 1, 2 do
					b:deco(V3(W * 0.56, 2, 2), room:cf(side * W * 0.24, top - 1.6 - fall, (k - 0.5) / n * D) * CFrame.Angles(0, 0, side * -math.asin(fall / (W * 0.28))), cc, cm, { name = "Rib", role = false })
				end
			end
		end
	elseif ceil == "chains" or ceil == "roots" or ceil == "points" or ceil == "drapes" then
		local each = if ceil == "chains" then 2 else 1
		local n = fit(if ceil == "chains" then 5 elseif ceil == "drapes" then 5 else 9, each, 0.3)
		if n >= 1 then
			for k = 1, n do
				local x, z = r(-W / 2 + 10, W / 2 - 10), (k - 0.5) / n * D + r(-6, 6)
				local maxLen = top - 17
				if ceil == "chains" then
					local len = math.min(maxLen, r(6, 14))
					b:deco(V3(0.35, len, 0.35), room:cf(x, top - len / 2, z), rgb(60, 60, 66), M.Metal, { name = "Chain", role = "chain" })
					b:deco(V3(1.6, 1.6, 1.6), room:cf(x, top - len - 0.8, z) * CFrame.Angles(0, 0.78, 0), rgb(80, 78, 84), M.Metal, { name = "Weight", role = false })
				elseif ceil == "roots" then
					local len = math.min(maxLen, r(5, 14))
					b:deco(V3(r(0.6, 1.4), len, r(0.6, 1.4)), room:cf(x, top - len / 2, z) * CFrame.Angles(r(-0.15, 0.15), r(0, 3), r(-0.15, 0.15)), d.rootColor or rgb(84, 60, 40), M.Wood, { name = "Root", role = false })
				elseif ceil == "points" then
					local len = math.min(maxLen, r(4, 11))
					b:deco(V3(r(1.4, 2.8), len, r(1.4, 2.8)), room:cf(x, top - len / 2, z) * CFrame.Angles(0, 0.78, 0), cc, cm, { name = "Point", role = if cm == M.Ice or cm == M.Glacier then "icicle" else "stalactite" })
				else
					local len = math.min(maxLen, r(6, 12))
					local list = SCATTER_COLORS.toys
					local c = if b.theme == "toybox" then list[k % #list + 1] else (d.drapeColor or dark(S.light, 0.45))
					b:deco(V3(r(4, 7), len, 0.3), room:cf(x, top - len / 2, z) * CFrame.Angles(0, r(-0.5, 0.5), 0), c, M.Fabric, { name = "Drape", role = false })
				end
			end
		end
	elseif ceil == "pipes" then
		if fit(4, 1, 0.35) >= 4 then
			for k = -1, 1 do
				b:deco(V3(D, 2.2, 2.2), room:cf(k * W / 3, top - 2.6, D / 2) * CFrame.Angles(0, math.rad(90), 0), rgb(84, 88, 92), M.Metal, { shape = CYL, name = "Pipe", role = "pipe" })
			end
			b:deco(V3(1.2, 1.2, D), room:cf(W / 6, top - 4.2, D / 2), rgb(150, 110, 60), M.Metal, { name = "Pipe", role = false })
		end
	elseif ceil == "webs" then
		do
			for _ = 1, fit(4, 1, 0.3) do
				b:deco(V3(r(14, 24), 0.1, r(14, 24)), room:cf(r(-W / 2 + 12, W / 2 - 12), top - r(2, 6), r(10, D - 10)) * CFrame.Angles(r(-0.4, 0.4), r(0, 3), r(-0.4, 0.4)), rgb(230, 230, 226), M.SmoothPlastic, { transparency = 0.7, name = "Web", role = false })
			end
		end
	end
	-- shafts of light down through the air (faint: they can be walked through)
	if not onIslands and (d.shafts or 0) > 0 and can(d.shafts) then
		for _ = 1, d.shafts do
			b:shaft(room:at(rx() * 0.6, 0, rz()), H, r(8, 14), pale(S.light, 0.4), r(-0.12, 0.12))
		end
	end
	-- ── low scatter at the foot of the walls (out of the way: never solid) ──
	local kinds = if room.annex then nil else d.scatter
	if kinds and not onIslands then
		local count = 0
		b:allWalls(room, d.every or 15, function(wall, i, _n, _side)
			if r() < 0.3 then
				return
			end
			local what = kinds[(i + count) % #kinds + 1]
			local pieces = if what == "candles" then 3 elseif what == "bones" or what == "shrooms" then 2 else 1
			if not can(pieces) then
				return
			end
			count += 1
			local at = wall * CFrame.new(r(-4, 4), 0, -r(2.5, 6.5)) -- (all of it within 11 of the wall)
			local yaw = CFrame.Angles(0, r(0, math.pi * 2), 0)
			if what == "rubble" then
				local s = r(2, 4.4)
				b:deco(V3(s, s * r(0.5, 0.9), s * r(0.7, 1.3)), at * CFrame.new(0, s * 0.25, 0) * yaw * CFrame.Angles(r(-0.3, 0.3), 0, r(-0.3, 0.3)), dark(S.wall[1], r(0.05, 0.35)), S.wall[2], { name = "Rubble", role = "rubble_chunk" })
			elseif what == "pebbles" then
				local s = r(1, 2.4)
				b:deco(V3(s, s * 0.7, s), at * CFrame.new(0, s * 0.35, 0), dark(base, r(0.1, 0.4)), M.Slate, { shape = BALL, name = "Pebble", role = false })
			elseif what == "bones" then
				b:deco(V3(0.5, 0.5, r(2.6, 4)), at * CFrame.new(0, 0.25, 0) * yaw, rgb(212, 204, 182), M.SmoothPlastic, { name = "Bone", role = false })
				b:deco(V3(1.3, 1.3, 1.3), at * CFrame.new(r(-1.5, 1.5), 0.6, r(-1.5, 1.5)), rgb(220, 212, 190), M.SmoothPlastic, { shape = BALL, name = "Skull", role = "skull" })
			elseif what == "leaves" or what == "petals" or what == "feathers" or what == "coins" then
				local list = SCATTER_COLORS[what] or { rgb(230, 190, 70) }
				local c = if what == "coins" then rgb(236, 190, 70) else list[math.floor(r(1, #list + 0.99))]
				local m = if what == "coins" then M.Foil else M.Fabric
				if what == "feathers" then
					b:deco(V3(0.6, 0.1, r(1.8, 3.2)), at * CFrame.new(0, 0.1, 0) * yaw, c, m, { name = "Feather", role = false })
				else
					b:disc(at.Position, r(1.2, if what == "coins" then 2.2 else 3.6), c, m, 0)
				end
			elseif what == "shards" or what == "glass" or what == "salt" then
				local h = if what == "glass" then 0.3 else r(2, 5.5)
				local c = if what == "salt" then rgb(214, 210, 200) elseif what == "glass" then dark(S.light, 0.2) else pale(S.light, 0.25)
				b:deco(V3(r(0.8, 1.6), h, r(0.8, 1.6)), at * CFrame.new(0, h / 2 - 0.2, 0) * yaw * CFrame.Angles(r(-0.25, 0.25), 0, r(-0.25, 0.25)), c, if what == "salt" then M.Salt else M.Glass, { transparency = if what == "salt" then 0 else 0.2, name = "Shard", role = if what == "shards" then "crystal_shard" else false })
			elseif what == "drift" then
				b:disc(at.Position, r(6, 12), d.driftColor or pale(base, 0.12), S.floor[2], 0)
			elseif what == "puddle" then
				b:disc(at.Position, r(3, 7), dark(base, 0.55), M.Glass, 0.2)
			elseif what == "books" or what == "toys" or what == "crates" or what == "scrap" then
				local list = SCATTER_COLORS[what] or { rgb(110, 80, 50), rgb(90, 64, 40), rgb(80, 82, 90) }
				local c = list[math.floor(r(1, #list + 0.99))]
				local s = if what == "books" then V3(r(1.6, 2.4), r(0.5, 0.9), r(2.2, 3)) elseif what == "toys" then V3(1, 1, 1) * r(1.4, 2.6) elseif what == "scrap" then V3(r(1, 3), r(0.3, 0.8), r(1, 2.5)) else V3(1, 1, 1) * r(2.6, 4.2)
				local m = if what == "scrap" then M.CorrodedMetal elseif what == "crates" then M.WoodPlanks else M.SmoothPlastic
				b:deco(s, at * CFrame.new(0, s.Y / 2, 0) * yaw, c, m, { name = if what == "crates" then "Crate" else "Clutter", role = if what == "crates" then "crate" else false })
			elseif what == "pots" then
				local h = r(2, 3.4)
				b:post(at.Position, h, r(1.8, 2.8), rgb(150, 90, 56):Lerp(rgb(110, 80, 60), r(0, 1)), M.Slate, { deco = true, name = "Pot", role = false })
			elseif what == "candles" then
				local h = r(1, 2.6)
				-- (the world kit's candles draw them, lit, where a client has the kit: unseen as a
				-- part; the candle and its flame stand in for it, seen where none is drawn. The
				-- kit's candles are laid on a box the size of their flames, the wax below it down
				-- to the floor: 2.5 of it tall in all, the flames' middle 1.9 of it up)
				local k = (h + 0.6) / 2.5
				local kit = b:deco(V3(k, k, k), CFrame.new(at.Position + V3(0, 1.9 * k, 0)) * yaw, rgb(255, 200, 110), M.Neon, { name = "Candle", role = "candle", transparency = 1 })
				kit:SetAttribute("WorldAlpha", 0)
				b:post(at.Position, h, 0.5, rgb(226, 220, 196), M.SmoothPlastic, { deco = true, name = "Candle", role = false, cover = true })
				b:deco(V3(0.45, 0.6, 0.45), CFrame.new(at.Position + V3(0, h + 0.3, 0)), rgb(255, 200, 110), M.Neon, { name = "Flame", role = false, cover = true })
			elseif what == "shrooms" then
				local h = r(1, 2.4)
				b:post(at.Position, h, 0.5, rgb(214, 206, 190), M.SmoothPlastic, { deco = true, name = "Stem", role = "mushroom_stem" })
				b:deco(V3(0.5, r(1.6, 3), r(1.6, 3)), CFrame.new(at.Position + V3(0, h, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(S.light, 0.1), M.Neon, { shape = CYL, transparency = 0.15, name = "Cap", role = "mushroom_cap" })
			elseif what == "kelp" then
				local h = r(3, 7)
				b:deco(V3(0.6, h, 0.3), at * CFrame.new(0, h / 2, 0) * yaw * CFrame.Angles(r(-0.2, 0.2), 0, r(-0.2, 0.2)), rgb(60, 120, 70):Lerp(rgb(170, 70, 80), r(0, 0.4)), M.Grass, { name = "Weed", role = false })
			elseif what == "gears" then
				local s = r(2, 4.4)
				b:deco(V3(0.5, s, s), at * CFrame.new(0, 0.3, 0) * yaw * CFrame.Angles(0, 0, math.rad(90)), rgb(150, 120, 70), M.Metal, { shape = CYL, name = "Gear", role = false })
			elseif what == "embers" then
				b:disc(at.Position, r(1, 2.4), rgb(255, 120, 40), M.Neon, 0.2)
			end
		end)
	end
end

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
	-- the kind of place the Gate opened onto (Engine/HunterWorld picks one for every incident:
	-- Games/BitLeveling/DungeonTypes)
	if type(info.dungeon) == "string" and THEMES[info.dungeon] and info.dungeon ~= "street" then
		return info.dungeon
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
		if not DungeonBuilder.storyThemes[id] then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end)()
-- what a theme is called, and every room name it has (for a HUD, for the docs, for the way in)
local PLACE = {
	cavern = "The Crystal Warren", mine = "The Kobold Diggings", nest = "The Brood Caves", fort = "The War Camp", crypt = "The Bone Vaults",
	ruin = "The Drowned Temple", grove = "The Lantern Wood", ice = "The Frozen Halls", forge = "The Deep Forge", hive = "The Hive",
	throne = "The Black Tower", snowfield = "The White Waste", ridge = "The Eyrie", lair = "The Ember Lair", street = "The Broken Street",
}
function DungeonBuilder.describe(id: string): any
	local S = THEMES[known(id)]
	local t = Types and Types.byId and Types.byId[known(id)]
	local hz = DungeonBuilder.HAZARDS[known(id)]
	return {
		id = known(id), names = S.names, outdoors = S.sky == true, title = PLACE[known(id)] or (t and t.name) or S.title or "The Gate",
		lore = t and t.lore or nil, layouts = t and t.layouts or { "linear" }, hazard = hz and hz.name or nil, ranks = t and t.ranks or nil,
	}
end

-- the monsters that live in a place: the kinds (Hunter/Monsters) of the families whose home it
-- is (BossScenes.familyTheme), of the Gate's rank and a few of the one under it, so a spider nest can be
-- full of spiders. Empty when there is nothing to say (a break's street holds whatever came out).
DungeonBuilder.OLD_KIN = 3
function DungeonBuilder.monstersFor(theme: string, rank: number?): { string }
	local out = {}
	local Monsters: any = nil
	pcall(function()
		Monsters = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Monsters"))
	end)
	if not (Monsters and Monsters.DEFS and BossScenes and BossScenes.familyTheme) then
		return out
	end
	local want = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local byGap: { [number]: { string } } = {}
	-- (a place of the catalogue names its own families; the original places are their families'
	-- home in BossScenes.familyTheme)
	local t = Types and Types.byId and Types.byId[theme]
	local fams: { [string]: boolean }? = nil
	if t and type(t.families) == "table" then
		fams = {}
		for _, f in t.families do
			(fams :: any)[f] = true
		end
	end
	for _, kind in Monsters.ORDER or {} do
		local def = Monsters.DEFS[kind]
		local lives = if fams then fams[def and def.family or ""] == true else (def and BossScenes.familyTheme[def.family] == theme)
		if def and lives and type(def.rank) == "number" then
			local gap = if def.rank <= want then want - def.rank else (def.rank - want) + 10
			byGap[gap] = byGap[gap] or {}
			table.insert(byGap[gap], kind)
		end
	end
	-- its own rank's, and one you know from the rank under it for every three of those (OLD_KIN): a new
	-- rank is new monsters, not the last ones with more Health. Three at the least, whichever they are;
	-- failing those, the nearest rank it has. (S has the fewest of its own and is walked the longest: one for one)
	for _, kind in byGap[0] or {} do
		table.insert(out, kind)
	end
	local under = byGap[1] or {}
	local old = math.min(#under, math.max(3 - #out, if want >= 6 then #out else #out // DungeonBuilder.OLD_KIN))
	for i = 1, old do
		-- (spread over the list, so it isn't the same family each time)
		table.insert(out, under[1 + ((i - 1) * #under) // old])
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
-- how big a room is: a hall of its shape (SHAPES) times its Gate's scale (SCALE: 1.6 at E to 2.5
-- at S: an E hall is about 155 by 175, an S hall 240 by 270), a boss room 130 square times
-- BOSS_SCALE (about 200 at E, 290 at S), a break's street 80 by 160 (the city's own); walls
-- higher with rank, grander at A and S
local function roomSize(kind: string, rank: number, rand: any, i: number, tall: number?, shape: string?): (number, number, number)
	local k = DungeonBuilder.SCALE[rank]
	if kind == "boss" then
		local kb = DungeonBuilder.BOSS_SCALE[rank]
		local w = math.floor((130 + rank * 2) * kb + rand(0, 9))
		local d = math.floor((132 + rank * 2) * kb + rand(0, 9))
		if tall and tall <= 12 then
			w, d = math.floor(w * 1.09), math.floor(d * 1.09) -- (a low boss is a long one: room to turn)
		end
		return w, d, math.min(96, math.max(math.floor((tall or 14) + 18), 44 + rank * 4))
	elseif kind == "break" then
		return 80, 156 + rank * 2 + math.floor(rand(0, 8)), 40
	end
	-- (with no shape asked for, one hall is wide and the next long)
	local s = shape or (if (i % 2) == 1 then "hall" else "long")
	local base = SHAPES[s] or SHAPES.hall
	local w, d
	if s == "corridor" then
		w = 44 + rank * 4 + math.floor(rand(0, 4))
		d = math.floor(base[2] * k + rand(0, 10))
	elseif s == "gauntlet" then
		w = 46 + rank * 3 + math.floor(rand(0, 4))
		d = math.floor(base[2] * k + rand(0, 12))
	elseif s == "ride" then
		w, d = Ride.size(rank, rand)
	elseif s == "storey" then
		-- (every floor of a tower the same, whatever it holds)
		w = math.floor(base[1] * k)
		d = math.floor(base[2] * k)
	elseif s == "vault" or s == "rest" then
		local kk = math.min(k, if s == "vault" then 1.8 else 1.6)
		w = math.floor(base[1] * kk + rand(0, 6))
		d = math.floor(base[2] * kk + rand(0, 6))
	else
		w = math.floor(base[1] * k + rand(0, 7 * k))
		d = math.floor(base[2] * k + rand(0, 9 * k))
	end
	local h = 34 + rank * 3 + math.floor(rand(0, 6))
	if s == "cavern" or s == "pillars" or s == "islands" then
		h += 6
	elseif s == "corridor" or s == "vault" or s == "rest" or s == "gauntlet" or s == "cell" or s == "ride" then
		h -= 4
	end
	if s=="cavern" then w=math.min(378,math.floor(w*1.14)) d=math.floor(d*.91) h+=12
    elseif s=="gallery" then w=math.floor(w*.9) h+=10
    elseif s=="pillars" then w=math.floor(w*1.09) h+=14 end
    return w, d, math.max(34, h)
end
DungeonBuilder.roomSize = roomSize

-- ── laid-out Gates (DungeonBuilder.plan's layouts) ─────────────────────────
-- A linear Gate is the chain above: one wall between two rooms, the way through its middle. A
-- gauntlet, a boss rush and a floor of platforms are chains too (their rooms are what differs);
-- an arena is one great room that every stage of the raid is fought in. The others place rooms
-- where they like: a stair down between two halls (descent), the floors of a tower one above
-- another with a ramp up the outside of each (climb), a grid of small rooms with dead ends
-- (maze), two halls side by side (branch). Each of those rooms has its own four walls with
-- ways through wherever its plan says (room.gaps: offsets along each wall), and a door in each
-- way on.
local PW = OW + 4 -- a stair's or a ramp's width, wall to wall

-- the middle of a way through's floor, in the middle of its wall: X along the wall, looking out
local function gapCF(room: any, side: string, off: number): CFrame
	if side == "near" then
		return room:cf(off, 0, -WT / 2) * CFrame.Angles(0, math.pi, 0)
	elseif side == "far" then
		return room:cf(off, 0, room.D + WT / 2)
	elseif side == "left" then
		return room:cf(-room.W / 2 - WT / 2, 0, off) * CFrame.Angles(0, math.pi / 2, 0)
	end
	return room:cf(room.W / 2 + WT / 2, 0, off) * CFrame.Angles(0, -math.pi / 2, 0)
end

-- the frame round a way through (its jambs, its arch and its trim), `at` from gapCF
local function frameAt(b: any, S: any, at: CFrame)
	if S.sideWalls then
		return
	end
	local color, mat = trimOf(S)
	local depth = WT + 2
    if NATURAL[S.wall[2]] then
        for i=-2,2 do
            local span=OW*.21
            local length=3+math.abs(i)*1.25
            b:deco(V3(span,length,depth+3),at*CFrame.new(i*span,OH+2.4,0)*CFrame.Angles(math.pi,.08*i,.23*i),pale(S.wall[1],.05*(i+2)),S.wall[2],{name="Split lintel",wedge=true})
        end
    else
        for side=-1,1,2 do
            b:deco(V3(OW*.55,1.55,depth+1),at*CFrame.new(side*OW*.25,OH+4,0)*CFrame.Angles(0,0,-side*.26),color,mat,{name="Pediment"})
            b:deco(V3(.48,OH*.7,depth+.42),at*CFrame.new(side*(OW*.5+1.5),OH*.5,0),S.light,M.Neon,{name="Inlay",transparency=.27})
        end
    end
    for side = -1, 1, 2 do
		b:solid(V3(3, OH + 3, depth), at * CFrame.new(side * (OW / 2 + 1.5), (OH + 3) / 2, 0), color, mat, { name = "DoorFrame", cover = true })
		b:deco(V3(4.4, 1.2, depth + 0.6), at * CFrame.new(side * (OW / 2 + 1.5), OH - 0.6, 0), dark(color, 0.12), mat, { name = "Impost", cover = true, shadow = true })
	end
	b:solid(V3(OW + 6, 3, depth), at * CFrame.new(0, OH + 1.5, 0), color, mat, { name = "DoorFrame", role = ARCH[b.theme] or "arch_stone" })
	b:deco(V3(3.2, 4.4, depth + 0.8), at * CFrame.new(0, OH + 1.3, 0), dark(color, 0.08), mat, { name = "Keystone", cover = true, shadow = true })
end

-- one wall of a room with its ways through, and a frame round each
local function wallWithGaps(b: any, room: any, S: any, side: string, gaps: { number })
	local W, D, H = room.wide or room.W, room.D, room.H
	local across = side == "near" or side == "far"
	local lo, hi = if across then -W / 2 - WT else 0, if across then W / 2 + WT else D
	local cuts = table.clone(gaps)
	table.sort(cuts)
	local function piece(a: number, c: number, y0: number, y1: number)
		if c - a < 0.05 or y1 - y0 < 0.05 then
			return
		end
		local mid = (a + c) / 2
		if across then
			b:solid(V3(c - a, y1 - y0, WT), room:cf(mid, (y0 + y1) / 2, if side == "near" then -WT / 2 else D + WT / 2), S.wall[1], S.wall[2], { name = "Wall" })
		else
			b:solid(V3(WT, y1 - y0, c - a), room:cf(if side == "left" then -W / 2 - WT / 2 else W / 2 + WT / 2, (y0 + y1) / 2, mid), S.wall[1], S.wall[2], { name = "Wall" })
		end
	end
	local at = lo
	if room.open and room.open[side] then
		-- (no wall: a stub of rock at each end and a low brow over the way between)
		local stub = (hi - lo) * 0.12
		piece(lo, lo + stub, -1, H + 1)
		piece(hi - stub, hi, -1, H + 1)
		piece(lo + stub, hi - stub, H * 0.74, H + 1)
		return
	end
	for _, g in cuts do
		piece(at, g - OW / 2, -1, H + 1)
		piece(g - OW / 2, g + OW / 2, OH, H + 1)
		at = g + OW / 2
	end
	piece(at, hi, -1, H + 1)
	if room.open and room.open[side] then
		return
	end
	for _, g in cuts do
		frameAt(b, S, gapCF(room, side, g))
	end
end

-- a room of a laid-out Gate: its floor (unless it is platforms), its four walls with their ways
-- through, its courses, its roof (or a sky's unseen lid)
local HOLE = 20 -- (a shaft's hatch, across)
-- a floor or a roof as { x0, x1, z0, z1 } pieces: one, or the four round a hole
local function around(W: number, D: number, hole: any): { any }
	local x0, x1, z0, z1 = -W / 2 - WT, W / 2 + WT, -WT, D + WT
	if not hole then
		return { { x0, x1, z0, z1 } }
	end
	local a0, a1, c0, c1 = hole.x - HOLE / 2, hole.x + HOLE / 2, hole.z - HOLE / 2, hole.z + HOLE / 2
	return { { x0, x1, z0, c0 }, { x0, x1, c1, z1 }, { x0, a0, c0, c1 }, { a1, x1, c0, c1 } }
end
local function shellOpen(b: any, room: any, S: any)
	local W, D, H = room.wide or room.W, room.D, room.H
	if not room.islands and not room.wide then
		for _, r in if room.pits then Drops.floor(-W / 2 - WT, W / 2 + WT, -WT, D + WT, room.pits) else around(W, D, room.hole) do
			local floor = b:solid(V3(r[2] - r[1], 4, r[4] - r[3]), room:cf((r[1] + r[2]) / 2, -2, (r[3] + r[4]) / 2), S.floor[1], S.floor[2], { name = "Floor" })
			floor:SetAttribute("Floor", true)
		end
	end
	local g = room.gaps or {}
	for _, side in { "near", "far", "left", "right" } do
		wallWithGaps(b, room, S, side, g[side] or {})
	end
	-- (a course round a built place: along the walls with no way through them)
	for _, band in S.bands or {} do
		local y = if band[1] < 0 then H + band[1] else band[1]
		for _, side in { "left", "right" } do
			if not g[side] or #g[side] == 0 or y - band[2] / 2 > OH + 3.2 then
				b:deco(V3(0.6, band[2], D), room:cf((if side == "left" then -1 else 1) * (W / 2 - 0.3), y, D / 2), band[3], band[4], { name = "Course" })
			end
		end
	end
	if S.sky then
		for _, r in around(W, D, room.roofHole) do
			local lid = b:solid(V3(r[2] - r[1], 2, r[4] - r[3]), room:cf((r[1] + r[2]) / 2, H + 1, (r[3] + r[4]) / 2), BLACK, M.SmoothPlastic, { transparency = 1, shadow = false, name = "Lid" })
			lid:SetAttribute("Roof", true)
		end
	else
		for _, r in around(W, D, room.roofHole) do
			local roof = b:solid(V3(r[2] - r[1], 3, r[4] - r[3]), room:cf((r[1] + r[2]) / 2, H + 1.5, (r[3] + r[4]) / 2), S.roof[1], S.roof[2], { name = "Ceiling" })
			roof:SetAttribute("Roof", true)
		end
	end
end

-- a stair (or a ramp) straight down -Z from one way through to the next: x across, z0 > z1,
-- the floor from y0 to y1 (world). Walled and roofed, lit.
local function stair(b: any, S: any, x: number, z0: number, z1: number, y0: number, y1: number)
	local len = z0 - z1
	local rise = y1 - y0
	local yLow, yHigh = math.min(y0, y1), math.max(y0, y1)
	local mid = (z0 + z1) / 2
	if math.abs(rise) > 0.5 then
		-- (a wedge rises toward its own +Z: going down -Z, its high end is the near one)
		local w = b:solid(V3(PW, math.abs(rise), len), CFrame.new(x, yLow + math.abs(rise) / 2, mid) * (if rise < 0 then CFrame.new() else CFrame.Angles(0, math.pi, 0)), S.floor[1], S.floor[2], { wedge = true, name = "Stair", role = false })
		w:SetAttribute("Floor", true)
		-- (the treads, drawn on it)
		local n = math.max(3, math.floor(len / 9))
		for k = 1, n - 1 do
			local f = k / n
			local y = y0 + rise * f
			b:deco(V3(PW - 2, 0.3, 0.8), CFrame.new(x, y + 0.2, z0 - len * f), dark(S.floor[1], 0.3), S.floor[2], { name = "Tread", role = "stair_tread" })
		end
	else
		local f = b:solid(V3(PW, 4, len), CFrame.new(x, y0 - 2, mid), S.floor[1], S.floor[2], { name = "Stair", role = false })
		f:SetAttribute("Floor", true)
	end
	local top = yHigh + OH + 5
    -- Frames follow the slope, with a visible lit lintel on the way down.
    local bays=math.clamp(math.floor(len/27),1,5)
    for i=1,bays do
        local f=(i-.5)/bays
        local y=y0+rise*f
        local at=CFrame.new(x,y,z0-len*f)
        local lintel=OH+math.abs(rise)/math.max(1,len)*2
        for side=-1,1,2 do
            local edge=side*(PW/2-.6)
            b:deco(V3(1.8,lintel+2,2.4),at*CFrame.new(edge,lintel/2,0),dark(S.wall[1],.17),S.wall[2],{name="Rib"})
            b:deco(V3(4,4,2.6),at*CFrame.new(edge-side,lintel-1,0)*CFrame.Angles(0,0,math.pi/4),S.wall[1],S.wall[2],{name="Spandrel"})
            b:deco(V3(.25,4,.6),at*CFrame.new(edge-side,5,0),S.light,M.Neon,{name="Descent lamp"})
        end
        b:deco(V3(PW,2,2),at*CFrame.new(0,lintel+.5,0),S.wall[1],S.wall[2],{name="Portal"})
        b:deco(V3(PW*.55,.25,1),at*CFrame.new(0,lintel-.61,0),S.light,M.Neon,{name="Threshold light"})
    end
	for s = -1, 1, 2 do
		b:solid(V3(WT, top - yLow + 1, len), CFrame.new(x + s * (PW / 2 + WT / 2), (yLow - 1 + top) / 2, mid), S.wall[1], S.wall[2], { name = "Wall" })
	end
	if S.sky then
		b:solid(V3(PW + WT * 2, 2, len), CFrame.new(x, top + 1, mid), BLACK, M.SmoothPlastic, { transparency = 1, shadow = false, name = "Lid" })
	else
		b:solid(V3(PW + WT * 2, 2, len), CFrame.new(x, top + 1, mid), S.roof[1], S.roof[2], { name = "Ceiling" })
	end
	for k = 1, 2 do
		local f = (k - 0.5) / 2
		b:glow(V3(x + (if k == 1 then -1 else 1) * (PW / 2 - 0.8), y0 + rise * f + 9, z0 - len * f), 1.2, S.light, 34, 1.6, BALL, "flame")
	end
end

-- the ramp up the outside of a tower's floor to the one above it (stacked, the same footprint):
-- out of its far wall near the corner on side s, along the outside of that side wall rising
-- the whole storey, and in at the next floor's near wall at the same corner
local function spiral(b: any, S: any, room: any, rise: number, s: number, ex: number)
	local W, D = room.W, room.D
	local xIn, xOut = s * (ex - OW / 2 - 2), s * (W / 2 + WT + PW)
	local a, c = math.min(xIn, xOut), math.max(xIn, xOut)
	local xr = s * (W / 2 + WT + PW / 2)
	local wallC, wallM = S.wall[1], S.wall[2]
	local roofC, roofM = (S.roof or S.wall)[1], (S.roof or S.wall)[2]
	local function lid(size: Vector3, cf: CFrame)
		if S.sky then
			b:solid(size, cf, BLACK, M.SmoothPlastic, { transparency = 1, shadow = false, name = "Lid" })
		else
			b:solid(size, cf, roofC, roofM, { name = "Ceiling" })
		end
	end
	-- the landing outside the far wall, the ramp, the landing at the next floor's way in
	local f1 = b:solid(V3(c - a, 4, PW), room:cf((a + c) / 2, -2, D + WT + PW / 2), S.floor[1], S.floor[2], { name = "Landing", role = false })
	f1:SetAttribute("Floor", true)
	local ramp = b:solid(V3(PW, rise, D + WT * 2), room:cf(xr, rise / 2, D / 2), S.floor[1], S.floor[2], { wedge = true, name = "Ramp", role = false })
	ramp:SetAttribute("Floor", true)
	room.ramp = { foot = room:at(xr, 0, D + WT), top = room:at(xr, rise, -WT), width = PW } -- (server/HunterLive/DungeonRamp: what rolls down it)
	local f2 = b:solid(V3(c - a, 4, PW), room:cf((a + c) / 2, rise - 2, -WT - PW / 2), S.floor[1], S.floor[2], { name = "Landing", role = false })
	f2:SetAttribute("Floor", true)
	-- (treads on the ramp)
	local n = math.max(4, math.floor((D + WT * 2) / 10))
	for k = 1, n - 1 do
		local f = k / n
		b:deco(V3(PW - 2, 0.3, 0.8), room:cf(xr, rise * f + 0.2, D + WT - (D + WT * 2) * f), dark(S.floor[1], 0.3), S.floor[2], { name = "Tread", role = "stair_tread" })
	end
	-- its walls: the outer one the whole way, the ends of the landings
	local top = rise + OH + 5
	b:solid(V3(WT, top + 1, D + WT * 4 + PW * 2), room:cf(s * (W / 2 + WT + PW + WT / 2), top / 2 - 0.5, D / 2), wallC, wallM, { name = "Wall" })
	b:solid(V3(c - a + WT, OH + 6, WT), room:cf((a + c) / 2 - s * WT / 2, (OH + 4) / 2, D + WT + PW + WT / 2), wallC, wallM, { name = "Wall" })
	b:solid(V3(WT, OH + 6, PW), room:cf(xIn - s * WT / 2, (OH + 4) / 2, D + WT + PW / 2), wallC, wallM, { name = "Wall" })
	b:solid(V3(c - a + WT, OH + 6, WT), room:cf((a + c) / 2 - s * WT / 2, rise + (OH + 4) / 2, -WT - PW - WT / 2), wallC, wallM, { name = "Wall" })
	b:solid(V3(WT, OH + 6, PW), room:cf(xIn - s * WT / 2, rise + (OH + 4) / 2, -WT - PW / 2), wallC, wallM, { name = "Wall" })
	lid(V3(c - a + WT, 2, PW + WT), room:cf((a + c) / 2, OH + 6, D + WT + PW / 2))
	lid(V3(PW, 2, D + WT * 2), room:cf(xr, top + 1, D / 2))
	lid(V3(c - a + WT, 2, PW + WT), room:cf((a + c) / 2, top + 1, -WT - PW / 2))
	b:glow(room:at(xr + s * (PW / 2 - 1), 10, D + WT + PW / 2), 1.2, S.light, 36, 1.6, BALL, "flame")
	b:glow(room:at(xr + s * (PW / 2 - 1), rise * 0.5 + 10, D / 2), 1.2, S.light, 40, 1.8, BALL, "flame")
	b:glow(room:at(xr + s * (PW / 2 - 1), rise + 10, -WT - PW / 2), 1.2, S.light, 36, 1.6, BALL, "flame")
	-- (stone frames the way up, each with its lit lintel: it was one bare green box two hundred studs long)
	local bays = math.clamp(math.floor(D / 48), 2, 4)
	for i = 1, bays do
		local f = (i - 0.5) / bays
		local at = room:cf(xr, rise * f, D + WT - (D + WT * 2) * f)
		for side = -1, 1, 2 do
			local edge = side * (PW / 2 - 0.6)
			b:deco(V3(1.8, OH + 5, 2.4), at * CFrame.new(edge, OH / 2 + 1, 0), dark(wallC, 0.17), wallM, { name = "Rib" })
			b:deco(V3(4, 4, 2.6), at * CFrame.new(edge - side, OH + 2, 0) * CFrame.Angles(0, 0, math.pi / 4), wallC, wallM, { name = "Spandrel" })
			b:deco(V3(0.25, 4, 0.6), at * CFrame.new(edge - side, 5.5, 0), S.light, M.Neon, { name = "Descent lamp" })
		end
		b:deco(V3(PW, 2, 2), at * CFrame.new(0, OH + 3.4, 0), wallC, wallM, { name = "Portal" })
		b:deco(V3(PW * 0.55, 0.25, 1), at * CFrame.new(0, OH + 2.3, 0), S.light, M.Neon, { name = "Threshold light" })
	end
	-- (and one on each side of either door, on the ramp's side of it: a landing was too dark to find the way on)
	for side = -1, 1, 2 do
		local x = s * ex + side * (OW / 2 + 3)
		b:glow(room:at(x, 10, D + WT + 1.6), 1.1, S.light, 32, 1.7, BALL, "flame")
		b:glow(room:at(x, rise + 10, -WT - 1.6), 1.1, S.light, 32, 1.7, BALL, "flame")
	end
end

-- a floor of platforms: shores at both ends (the ways in and on), a strip along each wall (what
-- stands by the walls stands on it), and islands between, a jump apart (DungeonBuilder.ISLES: how they
-- lie); the middle file always there (the way through). room.islands, in the room's own x and z.
local GAPJUMP = 8
DungeonBuilder.ISLES = { "rows", "heart", "spine", "heart" } -- (rows and a spine are the two nearest alike: never side by side)
local function planIslands(room: any, rand: any)
	local W, D = room.W, room.D
	local list = {}
	local near = if room.index == 1 then 64 else 44
	local far = D - 40
	table.insert(list, { x0 = -W / 2, x1 = W / 2, z0 = -T / 2, z1 = near, shore = true })
	table.insert(list, { x0 = -W / 2, x1 = W / 2, z0 = far, z1 = D + T / 2, shore = true })
	local function strips(a: number, c: number)
		for side = -1, 1, 2 do
			local x0, x1 = side * (W / 2 - BAND), side * W / 2
			table.insert(list, { x0 = math.min(x0, x1), x1 = math.max(x0, x1), z0 = a, z1 = c, strip = true })
		end
	end
	local span = W - BAND * 2 - GAPJUMP * 2
	local iw = (span - GAPJUMP * 2) / 3
	local z0, z1 = near + GAPJUMP, far - GAPJUMP
	-- THREE PLANS, in turn through a Gate, so the next floor is never the last one again:
	--   rows    islands three abreast, one of the outer two missing here and there
	--   heart   one great platform from wall to wall, with stepping stones to it and from it
	--   spine   one long causeway down the middle, great platforms hanging off it, left and right in turn
	-- whichever it is, there is ground down the middle from door to door, and something to fight round on it
	local turn = 0
	if cutting then
		cutting.isles = (cutting.isles or (cutting.start or 0)) + 1
		turn = cutting.isles
	end
	local way = DungeonBuilder.ISLES[turn % #DungeonBuilder.ISLES + 1]
	-- (the side a spine begins on; a heart's outer stones lie on the other one, before it and after it)
	local first = if math.floor(turn / #DungeonBuilder.ISLES) % 2 == 0 then 1 else -1
	local put = { pillars = {}, covers = {} }
	room.isle = { way = way, plan = put }
	local function isle(x0: number, x1: number, a: number, c: number)
		table.insert(list, { x0 = x0, x1 = x1, z0 = a, z1 = c })
	end
	local function crossing(a: number, c: number, z: number)
		table.insert(list, { x0 = math.min(a, c), x1 = math.max(a, c), z0 = z - 4, z1 = z + 4, crossing = true })
	end
	if way == "heart" and z1 - z0 >= 78 then
		local hd = math.clamp((z1 - z0) * 0.5, 36, 112)
		local zc = (near + far) / 2
		strips(near, zc - hd / 2)
		strips(zc + hd / 2, far)
		isle(-W / 2, W / 2, zc - hd / 2, zc + hd / 2)
		-- (from each shore to it: stones a jump apart, and one way round on either side)
		for s = -1, 1, 2 do
			local from, to = if s < 0 then near else zc + hd / 2, if s < 0 then zc - hd / 2 else far
			local n = math.max(1, math.ceil((to - from - GAPJUMP) / (30 + GAPJUMP)))
			local id = (to - from - (n + 1) * GAPJUMP) / n
			local half = math.min(iw, 34) / 2
			for k = 1, n do
				local a = from + GAPJUMP + (k - 1) * (id + GAPJUMP)
				isle(-half, half, a, a + id)
				local side = -first
				isle(math.min(side * (half + GAPJUMP), side * span / 2), math.max(side * (half + GAPJUMP), side * span / 2), a, a + id)
				if id >= 12 then
					crossing(side * half, side * (half + GAPJUMP), a + id / 2)
				end
			end
		end
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				table.insert(put.pillars, { x = sx * (span / 2 - 8), z = zc + sz * (hd / 2 - 8) })
			end
			table.insert(put.covers, { x = sx * (LANE + 7), z = zc - sx * 3, yaw = sx * 0.5 })
		end
	elseif way == "spine" and z1 - z0 >= 64 then
		local half = math.max(LANE, iw * 0.72)
		strips(near, far)
		isle(-half, half, z0, z1)
		local n = math.max(2, math.floor((z1 - z0 + GAPJUMP) / 62))
		local id = (z1 - z0 - (n - 1) * GAPJUMP) / n
		for k = 1, n do
			local side = if k % 2 == 1 then first else -first
			local a = z0 + (k - 1) * (id + GAPJUMP)
			local x0, x1 = side * (half + GAPJUMP), side * span / 2
			isle(math.min(x0, x1), math.max(x0, x1), a, a + id)
			crossing(side * half, x0, a + id / 2)
			local x = (x0 + x1) / 2
			table.insert(put.pillars, { x = x + side * math.max(0, math.abs(x1 - x0) / 2 - 8), z = a + id * 0.22 })
			if id >= 30 then
				table.insert(put.covers, { x = x, z = a + id * 0.8, yaw = side * 0.4 })
			end
		end
	else
		strips(near, far)
		local rows = math.max(2, math.floor((z1 - z0) / 42))
		local id = ((z1 - z0) - (rows - 1) * GAPJUMP) / rows
		for r = 1, rows do
			local zz = z0 + (r - 1) * (id + GAPJUMP)
			-- (one side or the other, by turns)
			local drop = if rand() < 0.3 then 0 elseif r % 2 == 0 then first else -first
			-- Give the party a choice of flank each row. Keep the jumps along
			-- the middle file, and only span to an island that actually exists.
			local flank = if drop == 0 then (if r % 2 == 0 then 1 else -1) else -drop
			for c = -1, 1 do
				if c ~= 0 and c == drop then
					continue
				end
				local x = c * (iw + GAPJUMP)
				-- (a little ragged: not every island is the same)
				local shrink = if c == 0 then 0 else rand(0, 4)
				table.insert(list, { x0 = x - iw / 2 + shrink, x1 = x + iw / 2 - shrink, z0 = zz + rand(0, 2), z1 = zz + id - rand(0, 2) })
				if c == flank and id >= 15 then
					local a, b = c * iw / 2, c * (iw / 2 + GAPJUMP + shrink)
					table.insert(list, { x0 = math.min(a,b), x1 = math.max(a,b),
						z0 = zz + id / 2 - 4, z1 = zz + id / 2 + 4, crossing = true })
				elseif c ~= 0 and id >= 26 then
					-- (the one you jump to has something to stand behind)
					table.insert(put.covers, { x = x, z = zz + id / 2, yaw = c * 0.3 })
				end
			end
		end
	end
	room.islands = list
end
local function buildIslands(b: any, room: any, S: any)
	local r = b.rand
	local top, mat = S.floor[1], S.floor[2]
	local under = S.islandRock or { dark(S.wall[1], 0.15), S.wall[2] }
	for _, isl in room.islands do
		local w, d = isl.x1 - isl.x0, isl.z1 - isl.z0
		local cx, cz = (isl.x0 + isl.x1) / 2, (isl.z0 + isl.z1) / 2
		if isl.crossing then
			local deck = b:solid(V3(w, 0.8, d), room:cf(cx, -0.4, cz), dark(top, 0.18), M.WoodPlanks, { name = "Floor" })
			deck:SetAttribute("Floor", true)
			deck:SetAttribute("Island", true)
			deck:SetAttribute("Bridge", true)
			for side = -1, 1, 2 do
				local edge = cz + side * (d / 2 - 0.3)
				-- (a rail to the knee, so the edge of the bridge is seen from the side too)
				b:deco(V3(w + 3, 2.4, 0.5), room:cf(cx, 0.75, edge), dark(top, 0.4), M.Metal, { name = "Bridge girder" })
				b:deco(V3(w + 2, 0.16, 0.56), room:cf(cx, 2, edge), S.light, M.Neon, { name = "Guide strip" })
			end
			continue
		end
		local p = b:solid(V3(w, 4, d), room:cf(cx, -2, cz), top, mat, { name = "Floor" })
		p:SetAttribute("Floor", true)
		p:SetAttribute("Island", true)
		-- (its broken edge, in a light stone, a stud and a half out: where the ground ends is never in doubt)
		b:rim(room:cf(cx, 0, cz), w, d, S)
		-- (its underside: rock hanging down into the void, out of everyone's way)
		if not isl.shore then
			local deep = if isl.strip then 10 else r(12, 22)
			b:deco(V3(w * 0.86, deep, d * 0.86), room:cf(cx, -4 - deep / 2, cz) * CFrame.Angles(r(-0.04, 0.04), 0, r(-0.04, 0.04)), under[1], under[2], { name = "IslandRock", role = "rock_mass" })
		end
	end
	-- (loose stones along both shores, standing at the drop)
	for k = 1, 8 do
		local side = if k % 2 == 0 then room.islands[1].z1 - 1 else room.islands[2].z0 + 1
		local x = (k - 4.5) / 4 * (room.W / 2 - BAND)
		if math.abs(x) > OW / 2 then
			local h = r(1.6, 3)
			b:deco(V3(r(1.8, 3), h, 2), room:cf(x, h / 2 - 0.2, side) * CFrame.Angles(0, r(0, 3), r(-0.2, 0.2)), b:rimColor(S), under[2], { name = "RimStone" })
		end
	end
	b:depth(room, 0, room.D / 2, room.W, room.D, S)
	-- the void under it all (what a fall lands in: the catch is unseen, the void is seen)
	local void = S.void or { rgb(10, 10, 18), M.Neon, 0.1 }
	b:deco(V3(room.W + 120, 1, room.D + 120), room:cf(0, -30, room.D / 2), void[1], void[2], { transparency = void[3] or 0, name = "Void" })
	local catch = b:solid(V3(room.W + WT * 2, 2, room.D + T), room:cf(0, -40, room.D / 2), BLACK, M.SmoothPlastic, { transparency = 1, shadow = false, name = "Catch" })
	catch:SetAttribute("Catch", true)
	-- (this drop is meant: its place, for whoever asks)
	room.chasms = { { x0 = -room.W / 2, x1 = room.W / 2, z0 = 0, z1 = room.D } }
end

-- ── where a laid-out Gate's rooms go ─────────────────────────────────────────
-- each returns the rooms in walking order (one per stage) and the other rooms to build with
-- them (the side of a fork not taken, a maze's dead ends): units = { room, ... }
local function mkRoom(i: number, st: any, kind: string, W: number, D: number, H: number, cx: number, floorY: number, zNear: number, S: any, rank: number, spread: number, nStages: number, scene: any, tall: number?): any
	local room = setmetatable({
		index = i, kind = kind, W = W, D = D, H = H, cx = cx, floorY = floorY, zNear = zNear, tall = if kind == "boss" then (tall or 14) else nil,
		boss = st.boss, scene = scene, S = S, last = i == nStages, rank = rank, spread = if kind == "break" then 1 else spread,
		shape = st.shape or (if kind == "halls" then "hall" else kind),
		event = if kind == "halls" and type(st.event) == "string" then st.event else nil, blocks = {}, gaps = { near = {}, far = {}, left = {}, right = {} }, doorGaps = {}, drop = st.drop,
	}, Room)
	if kind == "boss" then
		room.bossSpot = room:at(0, 0, D * 0.7)
	elseif kind == "halls" and st.mid then
		room.midSpot = room:at(0, 0, D * 0.62)
	end
	return Ride.fit(room, st)
end
-- a way through between two rooms: a gap in each one's wall, the door in the first's
local function link(a: any, sideA: string, offA: number, bRoom: any, sideB: string, offB: number, withDoor: boolean?)
	table.insert(a.gaps[sideA], offA)
	table.insert(bRoom.gaps[sideB], offB)
	if withDoor ~= false then
		table.insert(a.doorGaps, { side = sideA, off = offA, to = bRoom })
	end
	a.exitTo = a.exitTo or { side = sideA, off = offA }
	bRoom.enterFrom = bRoom.enterFrom or { side = sideB, off = offB }
end

-- ── the hub, the loop, the open cave and the shaft ─────────────────────────────
-- X: what build lays rooms out with. Fills X.rooms and X.units, each room linked to the ones it opens onto.
-- A door with `late` belongs to the room's group (lateGroup): it opens when the group is done.
function DungeonBuilder.placeMore(kindOf: string, X: any)
	local stages, rooms, units, rank, rand, S = X.stages, X.rooms, X.units, X.rank, X.rand, X.S
	local ox, y, z0 = X.origin.X, X.origin.Y, X.origin.Z + 22
	local cw, cd, ch = roomSize("halls", rank, rand, 1, nil, "court")
	local n = #stages
	local function mk(i: number, W: number?, D: number?, H: number?, cx: number, zNear: number, fy: number?): any
		local st = stages[i]
		local kind = X.kindOfStage(st)
		local scene, tall = X.sceneOf(st)
		if kind == "boss" and not W then
			W, D, H = roomSize("boss", rank, rand, i, tall, nil)
		end
		local room = X.mkRoom(i, st, kind, W or cw, D or cd, (H or ch) + (if st.mid then 6 else 0), cx, fy or y, zNear, S, rank, X.spread, n, scene, tall)
		if kind == "halls" then
			room.shape = st.shape or "court"
		end
		room.group = st.group
		room.gaps.centred = false
		rooms[i], units[i] = room, room
		return room
	end
	-- a way on that waits for a group
	local function late(a: any, offA: number, to: any, offB: number, group: number)
		table.insert(a.gaps.far, offA)
		table.insert(to.gaps.near, offB)
		table.insert(a.doorGaps, { side = "far", off = offA, to = to, late = true })
		a.lateGroup = group
		to.enterFrom = to.enterFrom or { side = "near", off = offB }
	end
	if kindOf == "hub" then
		local zNear = z0
		local hub = nil
		for i, st in stages do
			local h = st.hub
			if h and h.j then
				local side = if h.j % 2 == 1 then 1 else -1
				local rows, row = math.ceil(h.wings / 2), math.ceil(h.j / 2)
				local pitch = cd + WT * 2
				local off = (hub.D - rows * pitch) / 2 + (row - 0.5) * pitch
				local room = mk(i, nil, nil, nil, hub.cx + side * (hub.W / 2 + WT * 2 + cw / 2), hub.zNear - (off - cd / 2))
				X.link(hub, if side > 0 then "right" else "left", off, room, if side > 0 then "left" else "right", cd / 2)
				room.exitTo = { side = if side > 0 then "left" else "right", off = cd / 2 }
				room.hubWing = true
			else
				local prev = hub
				if h then
					local W, D = roomSize("halls", rank, rand, i, nil, "hub")
					hub = mk(i, W, math.max(D, math.ceil(h.wings / 2) * (cd + WT * 2) + 8), ch + 12, ox, zNear)
				else
					hub = mk(i, nil, nil, nil, ox, zNear) -- (the boss's room)
				end
				if prev then
					late(prev, 0, hub, 0, h and h.c - 1 or #(stages[1].groups or {}))
					prev.exitTo = { side = "far", off = 0 }
				end
				zNear -= hub.D + WT * 2
			end
		end
	elseif kindOf == "loop" then
		local px, pz = cw + WT * 2, cd + WT * 2
		local i, row = 1, 0
		while i <= n do
			if stages[i + 3] and stages[i + 3].kind ~= "boss" then
				local a = mk(i, nil, nil, nil, ox, z0 - row * pz)
				local b1 = mk(i + 1, nil, nil, nil, ox + px, z0 - row * pz)
				local c = mk(i + 2, nil, nil, nil, ox + px, z0 - (row + 1) * pz)
				local d = mk(i + 3, nil, nil, nil, ox, z0 - (row + 1) * pz)
				if rooms[i - 1] then
					X.link(rooms[i - 1], "far", 0, a, "near", 0)
				end
				X.link(a, "right", cd / 2, b1, "left", cd / 2)
				X.link(b1, "far", 0, c, "near", 0)
				X.link(c, "left", cd / 2, d, "right", cd / 2)
				-- (the short way back: a door in the first hall that only opens from the far side of the round)
				table.insert(a.gaps.far, 0)
				table.insert(d.gaps.near, 0)
				table.insert(d.doorGaps, { side = "near", off = 0, to = a, short = true })
				i += 4
				row += 2
			else
				local by = if X.steps and stages[i].kind == "boss" and rooms[i - 1] then X.steps[i] else 0
				local run = if by ~= 0 then math.floor(by * 2.3 + 8) else 0
				if by ~= 0 then
					rooms[i - 1].stairAfter = { drop = -by, run = run, last = true }
				end
				local room = mk(i, nil, nil, nil, ox, z0 - row * pz - run, y + by)
				if rooms[i - 1] then
					X.link(rooms[i - 1], "far", 0, room, "near", 0)
				end
				i += 1
				row += 1
			end
		end
	elseif kindOf == "field" then
		-- grounds side by side, two or three abreast, the first row the short one; the boss past the last row
		local halls = n - 1
		local cols = if halls >= 8 then 3 else 2
		local rowsN = math.ceil(halls / cols)
		local px, pz = cw + WT * 2, cd + WT * 2
		local grid = {}
		local r, c = 1, 1
		local first = halls - cols * (rowsN - 1)
		local H = ch + 14
		for i = 1, halls do
			local room = mk(i, nil, nil, H, ox + (c - 1) * px, z0 - (r - 1) * pz)
			room.H = H
			room.open = {}
			grid[r .. ":" .. c] = room
			room.gridAt = { r, c }
			c += 1
			if c > (if r == 1 then first else cols) then
				r, c = r + 1, 1
			end
		end
		-- (an open side: gaps all along it, so nothing is dressed or stood against a wall that isn't there)
		local function openSide(room: any, side: string)
			room.open[side] = true
			local long = if side == "left" or side == "right" then room.D else room.W
			local at = 18
			while at < long - 10 do
				table.insert(room.gaps[side], if side == "left" or side == "right" then at else at - long / 2)
				at += 24
			end
			room.enterFrom = room.enterFrom or { side = side, off = if side == "left" or side == "right" then long / 2 else 0 }
		end
		for i = 1, halls do
			local room = rooms[i]
			local rr, cc = room.gridAt[1], room.gridAt[2]
			for _, e in { { "near", rr - 1, cc }, { "left", rr, cc - 1 }, { "right", rr, cc + 1 }, { "far", rr + 1, cc } } do
				if grid[e[2] .. ":" .. e[3]] then
					openSide(room, e[1])
				end
			end
			room.exitTo = { side = if room.open.far then "far" elseif room.open.right then "right" else "left", off = if room.open.far then 0 else cd / 2 }
		end
		rooms[1].enterFrom = { side = "near", off = 0 }
		local boss = mk(n, nil, nil, nil, ox + (cols - 1) * px / 2, z0 - rowsN * pz)
		-- (several ways in to it)
		local function way(room: any, wx: number)
			late(room, wx - room.cx, boss, wx - boss.cx, 1)
		end
		if cols == 2 then
			local t = math.clamp(boss.W * 0.26, OW / 2 + WT + 10, boss.W / 2 - OW)
			way(grid[rowsN .. ":1"], boss.cx - t)
			way(grid[rowsN .. ":2"], boss.cx + t)
		else
			local mid = grid[rowsN .. ":2"]
			local t = math.min(boss.W, mid.W) * 0.28
			way(mid, boss.cx - t)
			way(mid, boss.cx + t)
		end
		boss.enterFrom = { side = "near", off = boss.gaps.near[1] }
	elseif kindOf == "shaft" then
		-- each floor under the last: the hatch in one corner, the next floor's in the opposite one
		local cx, zNear, fy = ox, z0, y
		for i, st in stages do
			local prev = rooms[i - 1]
			local room
			if st.kind == "boss" then
				-- (the well comes down by the boss's own door)
				local wx, wz = prev.cx + prev.hole.x, prev.zNear - prev.hole.z
				room = mk(i, nil, nil, nil, wx, wz + 34, 0)
				room.landing = { x = 0, z = 34 }
			else
				room = mk(i, nil, nil, ch + 4, cx, zNear, 0)
				if prev then
					room.landing = { x = prev.hole.x, z = prev.hole.z }
				end
				local s = if i % 2 == 1 then 1 else -1
				room.hole = { x = s * cw * 0.25, z = cd * (if i % 2 == 1 then 0.7 else 0.34) }
				if i == 1 then
					room.hole.z = math.max(room.hole.z, 64)
				end
			end
			if prev then
				fy = fy - 7 - room.H
				room.roofHole = { x = prev.cx + prev.hole.x - room.cx, z = room.zNear - (prev.zNear - prev.hole.z) }
			end
			room.floorY = fy
			if room.kind == "boss" then
				room.bossSpot = room:at(0, 0, room.D * 0.7)
			elseif st.mid then
				room.midSpot = room:at(0, 0, room.D * 0.62)
			end
			room.enterFrom = { side = "near", off = 0 }
		end
	end
end

-- ── build ───────────────────────────────────────────────────────────────────
local LAID = { descent = true, climb = true, maze = true, branch = true, double = true, hub = true, loop = true, field = true, shaft = true }
local CHAIN = { linear = true, gauntlet = true, rush = true, islands = true, arena = true }
DungeonBuilder.LAYOUT_KINDS = { "linear", "branch", "descent", "climb", "arena", "maze", "gauntlet", "islands", "rush", "hub", "loop", "field", "shaft" }

local function layoutOf(spec: any, stages: any): string
	local first = type(stages) == "table" and stages[1] or nil
	local k = (type(spec.layout) == "string" and spec.layout) or (type(first) == "table" and type(first.layout) == "string" and first.layout) or "linear"
	return if LAID[k] or CHAIN[k] then k else "linear"
end

-- how far each room's floor lies over the one before it (nil: every one on the level). stages[1].flat: never.
function DungeonBuilder.stepsOf(kindOf: string, stages: any, rank: number, seed: number): { number }?
	if not DungeonBuilder.STEPPED[kindOf] or #stages < 3 or stages[1].flat or stages[1].rolls ~= true then
		return nil
	end
	local rand = stream(seed * 61 + rank * 31 + 5)
	local out = { 0 }
	local last = 0
	for i = 2, #stages do
		if stages[i].kind == "boss" then
			out[i] = if stages[i].branch or stages[i - 1].branch then 0 else math.floor(10 + rank * 0.8 + rand(0, 3))
		elseif kindOf == "linear" or kindOf == "gauntlet" then
			local x = rand()
			-- (never two alike on end)
			local up = if last > 0 then false elseif last < 0 then true else x < 0.5
			out[i] = if last == 0 or x < 0.4 then (if up then 1 else -1) * math.floor(7 + rank * 0.5 + rand(0, 4)) else 0
			last = out[i]
		else
			out[i] = 0
		end
	end
	return out
end
DungeonBuilder.STEPPED = { linear = true, gauntlet = true, branch = true, maze = true, loop = true }
function DungeonBuilder.build(spec: any): any
	assert(type(spec) == "table", "DungeonBuilder.build: a spec")
	local id = known(spec.theme)
	local S = THEMES[id]
	cutting = { theme = id }
	-- (where the grounds of its halls begin, and which comes after which: this Gate's own)
	do
		local n = math.floor(math.abs(tonumber(spec.seed) or 1))
		cutting.start, cutting.stride = n % 5, 1 + math.floor(n / 5) % 4
	end
	if Spaces.LOOK[id] then
		cutting[S] = true
	end
	local rank = math.clamp(math.floor(tonumber(spec.rank) or 1), 1, 6)
	local seed = tonumber(spec.seed) or 1
	local origin: Vector3 = spec.origin or V3(0, 0, 0)
	local stages = spec.stages
	if type(stages) ~= "table" or #stages == 0 then
		stages = { { kind = "halls" }, { kind = "boss" } }
	end
	local kindOf = layoutOf(spec, stages)
	-- A GATE OF TWO PLACES (spec.first: Dungeon.create, B-rank): its first halls are another place's, with
	-- that place's own monsters, and it opens into the one it is named for (its mid-boss and boss are there)
	local firstId = if type(spec.first) == "string" and spec.first ~= id and THEMES[spec.first] and not THEMES[spec.first].sky and DungeonBuilder.TWO[kindOf] and #stages >= 4 then spec.first else nil
	local split = 0
	if firstId then
		split = math.floor((#stages - 1) / 2)
		for i, st in stages do
			if st.mid and i <= split then
				split = i - 1
				break
			end
		end
		if Spaces.LOOK[firstId] then
			cutting[THEMES[firstId]] = true
		end
	end
	local function ownStyle(room: any)
		if firstId and (room.index or 99) <= split and room.kind ~= "boss" then
			room.S, room.place = THEMES[firstId], firstId
		end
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
	-- UP AND DOWN (a line of rooms used to be one flat floor from the Gate to the boss): some of its halls
	-- lie higher or lower than the last, with a stair between, and the boss's door is at the top of the last one
	local steps = DungeonBuilder.stepsOf(kindOf, stages, rank, seed)
	local laid = LAID[kindOf] == true or (steps ~= nil and CHAIN[kindOf] == true)

	local model = Instance.new("Model")
	model.Name = "Dungeon_" .. id
	model:SetAttribute("Theme", id)
    model:SetAttribute("RoomTint",if red then accent else S.light or accent)
	model:SetAttribute("Rank", rank)
	model:SetAttribute("Red", red) -- (client/DungeonMood: a Red Gate's own light)
	model:SetAttribute("Layout", kindOf)
	local b = setmetatable({ rand = rand, count = 0, lights = 0, accent = accent, red = red, rank = rank, theme = id, into = model, sky = S.sky == true }, Builder)
	local spread = 1 + (DungeonBuilder.SCALE[rank] - 1) * SPREAD
	local function sceneOf(st: any): (any, number?)
		local scene = BossScenes and st.boss and BossScenes.bosses and BossScenes.bosses[st.boss]
		return scene, scene and ((scene.tall or 14) + (scene.hover or 0)) or nil
	end
	local function kindOfStage(st: any): string
		return if st.kind == "boss" or st.kind == "break" then st.kind else "halls"
	end
	local function shapeOf(kind: string, st: any): string?
		return if kind == "halls" and type(st.shape) == "string" and SHAPES[st.shape] then st.shape else nil
	end

	-- the rooms, in walking order (rooms[i] is stage i), and every room to build (units)
	local rooms, units, extras = {}, {}, {}
	local arenaRoom = nil
	if kindOf == "arena" then
		-- ONE great room: every stage of the raid is fought in it, its boss at its far end
		local last = stages[#stages]
		local scene, tall = sceneOf(last)
		local W, D, H = roomSize("boss", rank, rand, #stages, tall, nil)
		W, D = math.floor(W * 1.18), math.floor(D * 1.12)
		H = math.max(H, 40 + rank * 4)
		local room = setmetatable({
			index = 1, kind = "boss", W = W, D = D, H = H, cx = origin.X, floorY = origin.Y, zNear = origin.Z + 22, tall = tall or 14,
			boss = last.boss, scene = scene, S = S, last = true, rank = rank, spread = spread, shape = "arena", blocks = {}, arena = true,
		}, Room)
		room.bossSpot = room:at(0, 0, D * 0.7)
		for i, st in stages do
			if st.mid then
				room.midSpot = room:at(0, 0, D * 0.4)
			end
			local _ = i
		end
		-- (the rounds' hazard, marked on its floor once, for every round that has one)
		for _, st in stages do
			if st.event == "hazard" then
				room.event = "hazard"
			end
		end
		arenaRoom = room
		units = { room }
	elseif steps and CHAIN[kindOf] then
		-- a line that rises and falls: each hall its own four walls, a stair where the next lies higher or lower
		local zNear, y = origin.Z + 22, origin.Y
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local W, D, H = roomSize(kind, rank, rand, i, tall, shapeOf(kind, st))
			local room = mkRoom(i, st, kind, W, D, H, origin.X, y, zNear, S, rank, spread, #stages, scene, tall)
			room.shape = shapeOf(kind, st) or (if kind == "halls" then (if (i % 2) == 1 then "hall" else "long") else kind)
			rooms[i] = room
			units[i] = room
			if i > 1 then
				link(rooms[i - 1], "far", 0, room, "near", 0)
			end
			zNear -= D + WT * 2
			local by = steps[i + 1] or 0
			if by ~= 0 then
				local run = math.floor(math.abs(by) * 2.3 + 8)
				room.stairAfter = { drop = -by, run = run, last = stages[i + 1].kind == "boss" }
				zNear -= run
				y += by
			end
		end
	elseif not laid then
		-- a chain: rooms down -Z from the entry (which stands 22 studs inside the first)
		local zNear = origin.Z + 22
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local shape = shapeOf(kind, st)
			local W, D, H = roomSize(kind, rank, rand, i, tall, shape)
			local room = setmetatable({
				index = i, kind = kind, W = W, D = D, H = H, cx = origin.X, floorY = origin.Y, zNear = zNear, tall = if kind == "boss" then (tall or 14) else nil,
				boss = st.boss, scene = scene, S = S, last = i == #stages, rank = rank, spread = if kind == "break" then 1 else spread,
				shape = shape or (if kind == "halls" then (if (i % 2) == 1 then "hall" else "long") else kind),
				event = if kind == "halls" and type(st.event) == "string" then st.event else nil, blocks = {}, drop = st.drop,
			}, Room)
			if kind == "boss" then
				room.bossSpot = room:at(0, 0, D * 0.7)
			elseif kind == "halls" and st.mid then
				room.midSpot = room:at(0, 0, D * 0.62)
			end
			if room.shape == "islands" then
				planIslands(room, rand)
			end
			Ride.fit(room, st)
			ownStyle(room)
			planTerrain(room, rand)
			Breath.give()
			rooms[i] = room
			units[i] = room
			zNear -= D + T
		end
	elseif kindOf == "descent" then
		-- down: a stair from each hall's far wall to the next one's near wall, every one lower
		local zNear, y = origin.Z + 22, origin.Y
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local W, D, H = roomSize(kind, rank, rand, i, tall, shapeOf(kind, st))
			local room = mkRoom(i, st, kind, W, D, H, origin.X, y, zNear, S, rank, spread, #stages, scene, tall)
			rooms[i] = room
			units[i] = room
			if i > 1 then
				local prev = rooms[i - 1]
				link(prev, "far", 0, room, "near", 0)
			end
			if stages[i + 1] then
				local drop = math.floor(12 + rank * 1.5 + rand(0, 6))
				local run = math.floor(drop * 2.3 + 8)
				room.stairAfter = { drop = drop, run = run }
				zNear -= D + WT * 2 + run
				y -= drop
			end
		end
	elseif kindOf == "climb" then
		-- up: a tower, every floor the same footprint, stacked; a ramp up the outside of each
		local W0, D0 = roomSize("halls", rank, rand, 1, nil, "storey")
		local y = origin.Y
		local ex = W0 / 2 - OW / 2 - 8
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local _, _, H = roomSize(kind, rank, rand, i, tall, if kind == "halls" then "storey" else nil)
			local room = mkRoom(i, st, kind, W0, D0, H, origin.X, y, origin.Z + 22, S, rank, spread, #stages, scene, tall)
			room.shape = if kind == "halls" then (if st.shape == "pillars" or st.shape == "ledge" or st.shape == "alcoves" then st.shape else "storey") else kind
			rooms[i] = room
			units[i] = room
			if i > 1 then
				local prev = rooms[i - 1]
				local s = if i % 2 == 0 then 1 else -1
				table.insert(prev.gaps.far, s * ex)
				table.insert(prev.doorGaps, { side = "far", off = s * ex, to = room })
				prev.exitTo = { side = "far", off = s * ex }
				table.insert(room.gaps.near, s * ex)
				room.enterFrom = { side = "near", off = s * ex }
				prev.climbAfter = { rise = prev.H + 4, s = s, ex = ex }
				prev.gaps.centred = false
				if room.kind ~= "boss" then
					room.gaps.centred = false
				end
			end
			y += H + 4
		end
	elseif kindOf == "maze" then
		-- a grid of small rooms: the way through (one stage a room), and dead ends off it
		local mz = stages[1].maze or {}
		local cols = mz.cols or 3
		local cw, cd, ch = roomSize("halls", rank, rand, 1, nil, "cell")
		local pitchX, pitchZ = cw + WT * 2, cd + WT * 2
		local function cellAt(r: number, c: number): (number, number)
			return origin.X + (c - (cols + 1) / 2) * pitchX, origin.Z + 22 - (r - 1) * pitchZ
		end
		local lastRow, lastCol = 1, 1
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local pos = st.cell
			local room
			if kind == "boss" or not pos then
				-- (the boss room: past the grid, in front of the last room of the way through)
				local W, D, H = roomSize(kind, rank, rand, i, tall, shapeOf(kind, st))
				local cx, z = cellAt(lastRow + 1, lastCol)
				local by = if steps and rooms[i - 1] and kind == "boss" then steps[i] else 0
				if by ~= 0 then
					local run = math.floor(by * 2.3 + 8)
					rooms[i - 1].stairAfter = { drop = -by, run = run, last = true }
					z -= run
				end
				room = mkRoom(i, st, kind, W, D, H, cx, origin.Y + by, z, S, rank, spread, #stages, scene, tall)
			else
				local cx, z = cellAt(pos[1], pos[2])
				-- (one low, the next high over you: the grid is the same width everywhere, its roofs aren't)
				local h = ch + ({ 0, 13, 5 })[(i - 1) % 3 + 1] + (if st.mid then 8 else 0)
				room = mkRoom(i, st, kind, cw, cd, h, cx, origin.Y, z, S, rank, spread, #stages, scene, tall)
				room.shape = "cell"
				room.cell = pos
				lastRow, lastCol = pos[1], pos[2]
			end
			rooms[i] = room
			units[i] = room
			if i > 1 then
				local prev = rooms[i - 1]
				local pp, here = prev.cell, room.cell
				if pp and here and pp[1] == here[1] then
					local right = here[2] > pp[2]
					link(prev, if right then "right" else "left", cd / 2, room, if right then "left" else "right", cd / 2)
				else
					link(prev, "far", 0, room, "near", 0)
				end
				prev.gaps.centred = false
			end
		end
		-- the dead ends: a room off the way through, its door opening with the room it's off
		for k, a in mz.annexes or {} do
			local from = rooms[a.from]
			if from and from.cell then
				local cx, z = cellAt(a.r, a.c)
				local room = mkRoom(a.from, { kind = "halls" }, "halls", cw, cd, ch - 4, cx, origin.Y, z, S, rank, spread, #stages, nil, nil)
				room.shape = "cell"
				room.annex = k
				room.annexKind = a.kind or "empty"
				room.last = false
				local sideA, sideB, offA, offB
				if a.side == "far" then
					sideA, sideB, offA, offB = "far", "near", 0, 0
				elseif a.side == "right" then
					sideA, sideB, offA, offB = "right", "left", cd / 2, room.D / 2
				else
					sideA, sideB, offA, offB = "left", "right", cd / 2, room.D / 2
				end
				table.insert(from.gaps[sideA], offA)
				table.insert(from.doorGaps, { side = sideA, off = offA, to = room, annex = k })
				table.insert(room.gaps[sideB], offB)
				room.enterFrom = { side = sideB, off = offB }
				room.gaps.centred = false
				from.gaps.centred = false
				table.insert(extras, room)
				from.annexes = from.annexes or {}
				table.insert(from.annexes, room)
			end
		end
	elseif kindOf == "double" then
		-- A DOUBLE DUNGEON: the place's own first hall (quiet, the black door at its far end), a long
		-- stair down from it into the Hollow (its own palette: DungeonBuilder.hollow), and the
		-- Hollow's rooms one after another, the room of three rules first and the boss room last
		local HS = DungeonBuilder.hollow(S)
		local zNear, y = origin.Z + 22, origin.Y
		for i, st in stages do
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			local shape = if st.event == "rules" then "hall" else shapeOf(kind, st)
			local W, D, H = roomSize(kind, rank, rand, i, tall, shape)
			if st.event == "rules" then
				-- (a square room, high enough for its bell)
				W, D, H = math.max(W, 150), math.max(math.min(D, W + 20), 150), math.max(H, 46)
			end
			local grove = i==1 and math.floor(seed)%2==0
            local skin=if i==1 then S else HS
            if grove then
                W,D,H=244,296,76
                skin=table.clone(S)
                skin.floor={rgb(49,74,56),M.Grass}
                skin.wall={rgb(34,54,54),M.Rock}
                skin.light=rgb(175,242,154)
                skin.bands={}
                skin.roof={rgb(22,49,48),M.LeafyGrass}
            end
            local room = mkRoom(i, st, kind, W, D, H, origin.X, y, zNear, skin, rank, spread, #stages, scene, tall)
			room.grove=grove
            room.level = if i == 1 then 1 else 2
			if st.event == "rules" then
				room.shape = "rules"
			end
			rooms[i] = room
			units[i] = room
			if i > 1 then
				link(rooms[i - 1], "far", 0, room, "near", 0)
			end
			if i == 1 then
				-- (the way down is long: the Hollow lies well under the first floor)
				local drop = math.floor(40 + rank * 3 + rand(0, 6))
				local run = math.floor(drop * 2.3 + 8)
				room.stairAfter = { drop = drop, run = run }
				room.stoneDoor = true
				zNear -= D + WT * 2 + run
				y -= drop
			else
				zNear -= D + WT * 2
			end
		end
	elseif kindOf == "branch" then
		-- a fork: two narrow halls side by side between a hall that forks and one where they meet
		local zNear, y = origin.Z + 22, origin.Y
		local i = 1
		while i <= #stages do
			local st = stages[i]
			local kind = kindOfStage(st)
			local scene, tall = sceneOf(st)
			if type(st.branch) == "table" and rooms[i - 1] then
				local prev = rooms[i - 1]
				local nextSt = stages[i + 1]
				local Wj = if nextSt then (roomSize("halls", rank, stream(seed + 9), i + 1, nil, "hall")) else prev.W
				local wing = math.floor(math.clamp(math.min(prev.W, Wj) - 46, 66, math.min(prev.W, Wj) * 0.66))
				local _, Dw, Hw = roomSize("halls", rank, rand, i, nil, "wing")
				local ox = wing / 2 + WT
				local pair = {}
				for side = -1, 1, 2 do
					local alt = st.branch[if side < 0 then 1 else 2] or {}
					local sub = table.clone(st)
					sub.event, sub.shape = alt.event, "wing"
					local room = mkRoom(i, sub, "halls", wing, Dw, Hw, origin.X + side * ox, origin.Y, zNear, S, rank, spread, #stages, nil, nil)
					room.shape = "wing"
					room.wing = side
					room.fork = alt
					link(prev, "far", side * ox, room, "near", 0)
					table.insert(pair, room)
				end
				prev.gaps.centred = false
				rooms[i] = pair[1]
				pair[1].alt = pair[2]
				pair[2].isAlt = true
				units[i] = pair[1]
				table.insert(extras, pair[2])
				zNear -= Dw + WT * 2
				i += 1
				-- (where they meet)
				if stages[i] then
					local st2 = stages[i]
					local kind2 = kindOfStage(st2)
					local scene2, tall2 = sceneOf(st2)
					local W2, D2, H2 = roomSize(kind2, rank, rand, i, tall2, if kind2 == "halls" then "hall" else nil)
					W2 = math.max(W2, Wj)
					local room = mkRoom(i, st2, kind2, W2, D2, H2, origin.X, origin.Y, zNear, S, rank, spread, #stages, scene2, tall2)
					for k, side in { -1, 1 } do
						link(pair[k], "far", 0, room, "near", side * ox)
					end
					if room.kind ~= "boss" then
						room.gaps.centred = false
					end
					rooms[i] = room
					units[i] = room
					zNear -= D2 + WT * 2
					i += 1
				end
			else
				local shape = shapeOf(kind, st)
				if stages[i + 1] and type(stages[i + 1].branch) == "table" and kind == "halls" then
					shape = "hall"
				end
				local W, D, H = roomSize(kind, rank, rand, i, tall, shape)
				local by = if steps and kind == "boss" and rooms[i - 1] then steps[i] else 0
				if by ~= 0 then
					local run = math.floor(by * 2.3 + 8)
					rooms[i - 1].stairAfter = { drop = -by, run = run, last = true }
					zNear -= run
					y += by
				end
				local room = mkRoom(i, st, kind, W, D, H, origin.X, y, zNear, S, rank, spread, #stages, scene, tall)
				if shape then
					room.shape = shape
				end
				if rooms[i - 1] then
					link(rooms[i - 1], "far", 0, room, "near", 0)
				end
				rooms[i] = room
				units[i] = room
				zNear -= D + WT * 2
				i += 1
			end
		end
	end
	if kindOf == "hub" or kindOf == "loop" or kindOf == "field" or kindOf == "shaft" then
		DungeonBuilder.placeMore(kindOf, {
			stages = stages, rooms = rooms, units = units, rank = rank, rand = rand, origin = origin, S = S, spread = spread, steps = steps,
			kindOfStage = kindOfStage, sceneOf = sceneOf, mkRoom = mkRoom, link = link,
		})
	end
	if laid then
		for _, room in units do
			if room.shape == "islands" then
				planIslands(room, rand)
			end
		end
		-- (the entry's way back, behind the Hunters: room 1's near wall, its middle)
		table.insert(rooms[1].gaps.near, 0)
		rooms[1].sealedEntry = true
		for _, room in units do
			ownStyle(room)
			planTerrain(room, rand)
			Breath.give()
		end
		for _, room in extras do
			ownStyle(room)
			planTerrain(room, rand)
			Breath.give()
		end
	end
	if arenaRoom then
		planTerrain(arenaRoom, rand)
	end

	-- build each one
	local built: { [any]: any } = {}
	local detailed = {}
	local function buildRoom(room: any, i: number, holderName: string): any
		local S = room.S or S -- (a Double Dungeon's Hollow is a place of its own)
		b.theme = room.place or id
		do -- (which of its halls this one is: in turn from anywhere, or in the place's own order)
			local names = S.names or {}
			room.nth = (i - 1 + (if names.inOrder then 0 else math.floor(seed))) % math.max(1, #(names.halls or {})) + 1
		end
		local c0 = b.count
		local holder = Instance.new("Model")
		holder.Name = holderName
		holder:SetAttribute("Kind", room.kind)
		if firstId then
			holder:SetAttribute("Theme", b.theme) -- (client/DungeonMood: the light of each half)
		end
		b.into = holder
		b.glows = 0
		local doorPart, doorParts = nil, {}
		if laid then
			shellOpen(b, room, S)
			-- (room 1's way in is the Gate's way back: dark, sealed, the entry's own frame)
			if room.sealedEntry then
				b:deco(V3(OW, OH, 0.4), room:cf(0, OH / 2, -WT + 0.3), rgb(8, 8, 12), M.SmoothPlastic, { name = "EntryDark" })
				b:solid(V3(OW + 2, OH + 1, 1), room:cf(0, (OH + 1) / 2, -WT - 0.6), S.wall[1], S.wall[2], { transparency = 1, shadow = false, name = "Wall" })
				b:disc(room:at(0, 0, 7), 12, b.accent, M.Neon, 0.55)
			end
			for _, g in room.doorGaps do
				-- (a fork's two doors burn in the colour of what is behind them, and say it)
				local accent, says = b.accent, g.to and g.to.fork and DungeonBuilder.Forks.SIDE[DungeonBuilder.Forks.KEY(g.to.fork) or ""]
				b.accent = if says then says.color else accent
				local d = if room.stoneDoor then DungeonBuilder.blackDoor(b, room, gapCF(room, g.side, g.off)) else door(b, room, S, gapCF(room, g.side, g.off))
				b.accent = accent
				if says then
					DungeonBuilder.Forks.sign(b, room, S, gapCF(room, g.side, g.off), g.to.fork, rank, mark, OW, OH, WT)
				end
				if g.late then
					-- (shut until its group of halls is done: server/HunterLive/Dungeon opens it)
					d.Name = "LateDoor"
					room.late = room.late or {}
					table.insert(room.late, d)
					continue
				end
				table.insert(doorParts, { part = d, to = g.to, annex = g.annex })
				if not doorPart and not g.annex and not g.short then
					doorPart = d
				end
			end
			if room.hole then
				-- (the hatch over the way down: a grate with the light of the next floor in it)
				local at = room.hole
				local hatch = b:solid(V3(HOLE, 1.4, HOLE), room:cf(at.x, -0.6, at.z), dark(S.wall[1], 0.2), M.DiamondPlate, { name = "Hatch", role = false })
				hatch:SetAttribute("Floor", true)
				for s = -1, 1, 2 do
					b:deco(V3(HOLE + 4, 0.5, 2), room:cf(at.x, 0.2, at.z + s * (HOLE / 2 + 1)), b:rimColor(S), S.wall[2], { name = "HatchRim", role = false })
					b:deco(V3(2, 0.5, HOLE), room:cf(at.x + s * (HOLE / 2 + 1), 0.2, at.z), b:rimColor(S), S.wall[2], { name = "HatchRim", role = false })
					b:deco(V3(HOLE - 3, 0.12, 0.5), room:cf(at.x, 0.14, at.z + s * 5), S.light, M.Neon, { name = "HatchGlow", role = false })
				end
				table.insert(room.blocks, { cf = room:cf(at.x, 4, at.z), half = V3(HOLE / 2, 4, HOLE / 2), part = hatch })
				doorPart = hatch
				table.insert(doorParts, { part = hatch, to = rooms[i + 1] })
			end
			if room.islands then
				buildIslands(b, room, S)
			end
			if room.stairAfter and rooms[i + 1] then
				local nxt = rooms[i + 1]
				local z0 = room.zNear - room.D - WT
				-- (a Double Dungeon's stair down is the Hollow's already)
				stair(b, if room.stoneDoor then (nxt.S or S) else S, room.cx, z0, nxt.zNear + WT, room.floorY, nxt.floorY)
				if nxt.kind == "boss" and not room.stoneDoor then
					room.fires = DungeonBuilder.Last.fires(b, room.cx, z0, nxt.zNear + WT, room.floorY, nxt.floorY, PW)
				end
			end
			if room.climbAfter then
				spiral(b, S, room, room.climbAfter.rise, room.climbAfter.s, room.climbAfter.ex)
			end
		else
			local nextRoom = if arenaRoom then nil else rooms[i + 1]
			if room.islands or room.wide then
				room.noFloor = true
			end
			shell(b, room, S, nextRoom)
			if i == 1 then
				entryDressing(b, room, S)
			end
			if nextRoom then
				doorPart = door(b, room, S)
			end
			if room.islands then
				buildIslands(b, room, S)
			end
		end
		local ride = room.wide ~= nil
		Drops.build(b, room, S)
		if ride then
			-- (its lamps are its own: nothing hangs still over a deck that is under way)
			local bare = table.clone(S)
			bare.hang = nil
			overhead(b, room, bare)
		else
			overhead(b, room, S)
		end
		buildTerrain(b, room)
        b.dressing = walkable(S.floor[1])
		local dressed = #b.into:GetChildren()
        if room.grove then DungeonBuilder.grove(b,room) elseif ride then Ride.build(b, room, S, mark) else S.dress(b, room) end
		if not room.grove and not room.islands and not ride then
			GROW.tidy(b, room, dressed)
		end
        b.dressing = nil
		-- (one thing to remember the room by, if its budget has the room: server/HunterLive/DungeonLandmarks)
		local spare
		local stands = Stands.fits(b, room) and Stands.PARTS or 0
		if room.cuts and Spaces.fits(room) then
			local B = DungeonBuilder.ROOM_BUDGET
			local free = math.floor((B.halls[rank] + (DungeonBuilder.LAYOUT_EXTRA[kindOf] or 0)) * 0.92) - (b.count - c0) - 34 - stands
			local ok, err = pcall(Spaces.build, b, room, S, mark, ARCH[b.theme] or "arch_stone", free)
			if not ok then
				warn("[DungeonSpaces] " .. tostring(err))
			end
		end
		-- (two or three great things of the place's own, out on the floor: server/HunterLive/DungeonStands)
		local function stand()
			local ok, err = pcall(Stands.build, b, room, mark)
			if not ok then
				warn("[DungeonStands] " .. tostring(err))
			end
		end
		if stands > 0 and room.kind == "halls" then
			stand()
		end
		do
			local B = DungeonBuilder.ROOM_BUDGET
			local bk = if room.kind == "boss" or room.kind == "break" then room.kind else "halls"
			local most = if arenaRoom then B.boss[rank] + B.halls[rank] else B[bk][rank] + (DungeonBuilder.LAYOUT_EXTRA[kindOf] or 0)
			spare = math.floor(most * 0.86) - (b.count - c0) - (if room.kind == "boss" then 42 elseif room.event then 26 else 6)
		end
		if Shift.fits(room, kindOf) and not arenaRoom and not S.noShift then
			spare -= Shift.PARTS
		end
		if room.kind == "boss" then
			spare -= stands
			b.floorTone = walkable(S.floor[1])
			if S.boss then
				-- (what stands at the boss's end is lit on every device)
				local n0, c1 = #b.into:GetChildren(), b.count
				b.keepLamps = 4
				S.boss(b, room)
				b.keepLamps = nil
				-- its throne, tomb or furnace, great enough to be seen from the door
				local set = {}
				for k, p in b.into:GetChildren() do
					if k > n0 and p:IsA("BasePart") and p.Name ~= "BossRing" and math.abs(p.CFrame.Position.Z - (room.zNear - room.D)) < 24 then
						table.insert(set, p)
					end
				end
				if room.W >= 118 and room.D >= 118 and not room.islands then
					Landmarks.grow(GROW, room, set, S.bossGrow or 2.3)
				end
				if not room.islands then
					GROW.tidy(b, room, n0, 14) -- (grown from its foot: what now leans out goes back)
				end
				spare -= b.count - c1
			end
			Landmarks.arena(b, room, S, spare, function(at: Vector3)
				pillar(b, room, at)
			end)
			if stands > 0 then
				stand()
			end
			room.sleeping = Landmarks.sleeping(b, room, S, DungeonBuilder.HAZARDS[b.theme] or DungeonBuilder.HAZARDS.cavern)
			do
				local d = S.detail or DungeonBuilder.DETAIL[b.theme] or {}
				Landmarks.ground(b, room, S, d.floor, d.scatter, DungeonBuilder.SCATTER_COLORS)
			end
		elseif room.kind == "halls" and not ride then
			-- (the places met most have a scene of their own: server/HunterLive/DungeonScenes)
			if not Scenes.hall(b, room, S, spare, Landmarks.held, room.outline and DungeonBuilder.outlineBusy) then
				Landmarks.hall(b, room, S, spare)
			end
		end
		local extra = if room.annex then {} else eventDress(b, room)
		local shift = nil
		if Shift.fits(room, kindOf) and not arenaRoom and not S.noShift then
			local t = Types and Types.byId and Types.byId[b.theme]
			local ok, list = pcall(Shift.build, b, room, S, { dist = boxDist, natural = NATURAL[S.wall[2]] == true, look = t and t.shifts })
			if ok then
				shift = list
			else
				warn("[DungeonShift] " .. tostring(list))
			end
		end
		-- (its floor and ceiling detail comes last, when every room is built: below)
		local B = DungeonBuilder.ROOM_BUDGET
		local k = if room.kind == "boss" or room.kind == "break" then room.kind else "halls"
		local det = {
			room = room,
			holder = holder,
			budget = if room.annex
				then DungeonBuilder.ANNEX
				elseif arenaRoom then B.boss[rank] + B.halls[rank]
				else B[k][rank] + (DungeonBuilder.LAYOUT_EXTRA[kindOf] or 0),
			seed = seed * 977 + i * 131 + #id + (if room.annex then 17 elseif room.wing then 29 else 0),
			own = 0,
		}
		table.insert(detailed, det)
		if room.annex and room.annexKind == "chest" then
			b:disc(room:at(0, 0, room.D / 2), 10, rgb(236, 190, 80), M.Neon, 0.6)
		end
		holder.Parent = model
		local names = S.names or {}
		local name
		if room.annex then
			name = "A Dead End"
		elseif room.kind == "boss" then
			name = names.boss or "The Boss Room"
		elseif room.kind == "break" then
			name = names["break"] or "The Street"
		elseif ride then
			name = Ride.LOOK[room.ride].name
			holder:SetAttribute("Ride", room.ride) -- (client/ChamberArt keeps its walls and corners off it)
		elseif room.event and EVENT_NAMES[room.event] then
			name = EVENT_NAMES[room.event]
		else
			local list = names.halls or { "The Halls" }
			local k = room.nth
			name = list[k]
			if i > #list then
				name ..= ", further in"
			end
			if room.wing then
				name = (if room.wing < 0 then "The Left Way" else "The Right Way") .. ": " .. list[k]
			end
		end
		if room.grove then name="Blackpine • Survive the hunt" holder:SetAttribute("Grove",true) end
        if room.level==2 and kindOf=="double" then holder:SetAttribute("Hollow",true) end
		if room.plan and room.plan.ledge and room.plan.ledge.inset then
			local low = if NATURAL[S.wall[2]] then { "The Geode Narrows", "The Undercut", "The Low Vein" } else { "The Sunken Arcade", "The Lower Gallery", "The Buried Colonnade" }
			name = low[(i - 1) % #low + 1]
		end
        holder:SetAttribute("RoomName", name)
		holder:SetAttribute("ArtCenter", room:at(0, 0, room.D / 2))
		holder:SetAttribute("ArtSize", V3(room.W, room.H, room.D))
		holder:SetAttribute("ArtSeed", seed + 701 * i)
		-- (the detail the client adds is cut from this place's own rock: client/ChamberArt, ChamberWalls)
		holder:SetAttribute("WallTint", pale(S.wall[1], 0.12))
        -- Offsets in client wall coordinates. Room:at reverses local Z.
        for _,side in {"near","far","left","right"} do
            local cuts={}
            for _,off in (room.gaps and room.gaps[side]) or {} do
                table.insert(cuts,tostring(if side=="near" or side=="far" then off else room.D/2-off))
            end
            if #cuts==0 and (side=="near" or side=="far") then cuts={"0"} end
            holder:SetAttribute("Open_"..side,table.concat(cuts,","))
        end
		-- the circles a monster steers round (server/HunterLive/MonsterAI), and the high ground
		local obstacles = {}
		for _, box in room.blocks do
			local p = box.cf.Position
			local reach = math.max(box.half.X, box.half.Z)
			if box.part and box.part.Name == "Ramp" then continue end
			if box.part and box.part.Name == "ShiftBlock" then continue end -- (its own circle, below: it comes and goes)
			if box.long or (box.part and box.part.Name == "Stand") then
				-- (a long low thing along a wall: a file of small circles, not one that reaches the middle)
				local n = (if box.long then 4 else 2) * math.max(1, math.ceil(box.half.X / box.half.Z / 2)) -- (even: one stands in the middle)
				for j = 0, n do
					local q = (box.cf * CFrame.new(-box.half.X + 2 * box.half.X * j / n, 0, 0)).Position
					table.insert(obstacles, { x = q.X, z = q.Z, r = box.half.Z })
				end
				continue
			end
			if box.pit then
				-- (a file of circles down the long way of it: what walks goes round)
				local rr = math.min(box.half.X, box.half.Z)
				local sx, sz = box.half.X - rr, box.half.Z - rr
				local n = math.max(1, math.ceil(2 * math.max(sx, sz) / rr))
				for j = 0, n do
					table.insert(obstacles, { x = p.X - sx + 2 * sx * j / n, z = p.Z - sz + 2 * sz * j / n, r = rr, pit = true })
				end
				continue
			end
			if box.part and box.part.Name == "Ledge" then
				-- One large avoidance radius used to swallow both approach lanes.
				local radius = box.half.X
				local span = math.max(0, box.half.Z - radius)
				local count = math.max(1, math.ceil(2 * span / radius))
				for j = 0, count do
					table.insert(obstacles, { x = p.X, z = p.Z - span + 2 * span * j / count, r = radius })
				end
				continue
			end
			if box.part and box.part:IsA("Part") and (box.part :: Part).Shape == CYL then
				reach = math.max(box.half.Y, box.half.Z)
			end
			local corner = box.part ~= nil and box.part.Name == "ArenaCorner"
			if corner then
				reach = 12 -- (set across the room's corner: only what sticks out of it is in anyone's way)
			end
			if corner or p.Y - room.floorY < 40 then
				table.insert(obstacles, { x = p.X, z = p.Z, r = reach })
			end
		end
		for _, o in shift or {} do
			if o.isUp then
				table.insert(obstacles, o.box)
			end
		end
		local ledge = nil
		local L = room.plan and room.plan.ledge
		if L then
			local edge = room.W / 2 - (L.inset or 0)
			local inner = room.cx + L.side * (edge - L.depth)
			local ramps = {}
			for _, z in L.ramps do
				table.insert(ramps, {
					foot = room:at(L.side * (edge - L.depth - L.run - 3), 0, z),
					top = room:at(L.side * (edge - L.depth + 4), L.h, z),
				})
			end
			ledge = {
				side = L.side,
				x0 = math.min(inner, room.cx + L.side * edge), x1 = math.max(inner, room.cx + L.side * edge),
				z0 = room.zNear - L.z1, z1 = room.zNear - L.z0,
				y = room.floorY + L.h, ramps = ramps,
			}
		end
		local high = nil
		if L then
			high = {}
			local z = L.z0 + 18
			while z < L.z1 - 8 do
				table.insert(high, room:at(L.side * (room.W / 2 - (L.inset or 0) - L.depth / 2 + 1), L.h, z))
				z += 22
			end
		end
		-- (the way in and the way on, as the dungeon sees them: where, and which way out is)
		local enter = room.enterFrom or { side = "near", off = 0 }
		local exit = room.exitTo or { side = "far", off = 0 }
		local nearCF = gapCF(room, enter.side, enter.off) * CFrame.new(0, 0, WT / 2) * CFrame.Angles(0, math.pi, 0)
		local exitCF = gapCF(room, exit.side, exit.off) * CFrame.new(0, 0, -WT / 2)
		if not laid then
			nearCF = CFrame.new(room:at(0, 0, 0))
			exitCF = CFrame.new(room:at(0, 0, room.D))
		end
		if room.landing then
			nearCF = CFrame.new(room:at(room.landing.x, 0, room.landing.z))
		end
		if room.hole then
			local at = room:at(room.hole.x, 0, room.hole.z)
			exitCF = CFrame.lookAt(at, at - V3(0, 1, 0), V3(0, 0, -1))
		end
		local islands = nil
		if room.islands then
			islands = {}
			for _, isl in room.islands do
				local a, c = room:at(isl.x0, 0, isl.z0), room:at(isl.x1, 0, isl.z1)
				table.insert(islands, { x0 = math.min(a.X, c.X), x1 = math.max(a.X, c.X), z0 = math.min(a.Z, c.Z), z1 = math.max(a.Z, c.Z) })
			end
		end
		local chasms = nil
		if room.chasms then
			chasms = {}
			for _, h in room.chasms do
				local a, c = room:at(h.x0, 0, h.z0), room:at(h.x1, 0, h.z1)
				table.insert(chasms, { x0 = math.min(a.X, c.X), x1 = math.max(a.X, c.X), z0 = math.min(a.Z, c.Z), z1 = math.max(a.Z, c.Z) })
			end
		end
		local doors = {}
		for _, d in doorParts do
			table.insert(doors, d.part)
		end
		room.rugs = room.rugs or {}
		local entry = {
			index = i,
			kind = room.kind,
			center = room:at(0, 0, room.D / 2),
			size = Vector2.new(room.W, room.D),
			floorY = room.floorY,
			height = room.H,
			spawns = spawnsFor(room, rand),
			bossSpot = room.bossSpot,
			door = doorPart,
			doors = if #doors > 1 then doors else nil,
			name = name,
			shape = room.shape,
			event = room.event,
			mid = room.midSpot ~= nil or nil,
			midSpot = room.midSpot,
			near = nearCF.Position,
			far = exitCF.Position,
			nearCF = nearCF,
			exitCF = exitCF,
			obstacles = obstacles, stands = room.stands, ground = room.ground,
			ledge = ledge,
			highSpawns = high,
			hazards = extra.hazards,
			ride = room.ride, wide = room.wide, fork = room.fork, pits = Drops.world(room), fires = room.fires, ramp = room.ramp,
			rugs = room.rugs, -- (laid last of all, when it is known what the budget has left)
			-- (a boss's room: what wakes in its floor, and the pillars that can come down)
			sleeping = room.sleeping,
			standing = room.standing,
			-- (`stage`, named spots for cutscenes, is added at the end: Landmarks.stage)
			chestSpots = extra.chestSpots,
			restSpot = extra.restSpot,
			rules = extra.rules,
			quiet = extra.quiet, grove=room.grove,
			place = room.place, -- (the first half of a Gate of two places: whose hall this is)
			shift = shift, -- (server/HunterLive/DungeonShift: what rises and sinks in it)
			level = room.level,
			group = room.group, wing = room.hubWing,
			cage = extra.cage,
			cageSpot = extra.cageSpot,
			islands = islands,
			chasms = chasms,
			holder = holder,
		}
		det.entry = entry
		built[room] = { entry = entry, doors = doorParts }
		det.own = b.count - c0
		return entry
	end

	local layoutRooms = {}
	if arenaRoom then
		-- every stage stands in the arena: the same floor, its own monsters, the boss's spot for the last
		local entry = buildRoom(arenaRoom, 1, "Room1")
		for i, st in stages do
			local e = table.clone(entry)
			e.index = i
			e.kind = kindOfStage(st)
			e.bossSpot = if i == #stages then entry.bossSpot else nil
			e.door = nil
			e.arena = true
			e.round = i
			e.mid = st.mid == true or nil
			e.midSpot = if st.mid then entry.midSpot or entry.center else nil
			e.event = if st.kind ~= "boss" then st.event else nil
			if e.kind ~= "boss" then
				-- (a round's monsters keep clear of the boss's own spot, as its pack will)
				e.spawns = entry.spawns
			end
			layoutRooms[i] = e
		end
	else
		for i, room in rooms do
			layoutRooms[i] = buildRoom(room, i, "Room" .. tostring(i))
		end
		for k, room in extras do
			if not built[room] then
				local tag = if room.isAlt then "Room" .. room.index .. "b" else "Room" .. room.index .. "x" .. tostring(room.annex or k)
				local e = buildRoom(room, room.index, tag)
				if room.isAlt then
					-- (the other side of the fork: the dungeon chooses between them when it's walked into)
					local main = rooms[room.index]
					layoutRooms[room.index].alt = e
					e.event = room.event
					local _ = main
				end
			end
		end
		-- a dead end hangs off the room it opens from (its door opens with it)
		for i, room in rooms do
			if room.annexes then
				local list = {}
				for _, a in room.annexes do
					local e = built[a].entry
					local doorOf = nil
					for _, d in built[room].doors do
						if d.to == a then
							doorOf = d.part
						end
					end
					table.insert(list, { center = e.center, size = e.size, floorY = e.floorY, kind = a.annexKind, door = doorOf, chestSpot = if a.annexKind == "chest" then e.center else nil })
				end
				layoutRooms[i].annexes = list
			end
			-- (the fork: which door is whose)
			if room.alt then
				local prev = rooms[i - 1]
				for _, d in built[prev].doors do
					if d.to == room then
						layoutRooms[i].entryDoor = d.part
					elseif d.to == room.alt then
						layoutRooms[i].alt.entryDoor = d.part
					end
				end
				for _, d in built[room.alt].doors do
					layoutRooms[i].alt.door = d.part
				end
			end
		end
	end
	b.theme = id
	if S.sky and S.skybox then
		local holder = Instance.new("Model")
		holder.Name = "Sky"
		b.into = holder
		local all = {}
		for _, r in units do
			table.insert(all, r)
		end
		for _, r in extras do
			table.insert(all, r)
		end
		table.sort(all, function(x: any, y: any): boolean
			return x.zNear > y.zNear
		end)
		b.laid = laid
		S.skybox(b, if laid then all else (if arenaRoom then { arenaRoom } else rooms))
		b.laid = nil
		holder.Parent = model
	end

	-- the floor and ceiling detail, last: what the Gate's part budget has left, to GATE_DETAIL of
	-- it, shared out by the rooms' budgets (what one room leaves goes on to the next), no room past
	-- DETAIL_SHARE of its own
	do
		local share = (S.detail or DETAIL[id] or {}).share or DETAIL_SHARE
		local spare = math.floor(DungeonBuilder.budget(stages, rank) * GATE_DETAIL) - b.count
		local total = 0
		for _, det in detailed do
			total += det.budget
		end
		local carry = 0
		for _, det in detailed do
			Breath.give()
			local allow = math.max(0, math.floor(spare * det.budget / math.max(1, total)) + carry)
			local cap = math.min(math.floor(det.budget * share), det.own + allow)
			b.into = det.holder
			b.theme = det.room.place or id
			local start = b.count
			if not det.room.wide then
				floorDetail(b, det.room, det.room.S or S, cap, function(): number
					return det.own + b.count - start
				end, det.seed)
			end
			if det.room.pits then
				b.count -= Drops.sweep(det.room, det.holder:GetDescendants())
			end
			carry = allow - (b.count - start)
			if det.room.hole then
				-- (nothing lies across the hatch: it would hang over the hole once that is open)
				local at = det.room:at(det.room.hole.x, 0, det.room.hole.z)
				for _, p in det.holder:GetDescendants() do
					if p:IsA("BasePart") and not p.CanCollide and p.Name ~= "HatchGlow" and p.Name ~= "HatchRim" then
						local q = p.CFrame.Position
						if math.abs(q.Y - at.Y) < 1.5 and math.abs(q.X - at.X) < HOLE / 2 + p.Size.Magnitude * 0.3 and math.abs(q.Z - at.Z) < HOLE / 2 + p.Size.Magnitude * 0.3 then
							p:Destroy()
							b.count -= 1
						end
					end
				end
			end
			-- (last, with everything standing: where a cutscene may put a boss and a camera)
			if det.entry and det.entry.bossSpot then
				if (det.room.S or S).settle then -- (a place that looks once more at its own light: Measure/KingsWorld)
					(det.room.S or S).settle(b, det.entry, det.holder)
				end
				Landmarks.bake(b, det.room, det.room.S or S, det.holder)
				local ok, spots = pcall(Landmarks.stage, b, det.room, det.room.S or S, det.holder)
				if ok then
					det.entry.stage = spots
					for _, e in layoutRooms do -- (an arena's rounds are copies of the one room)
						if e.bossSpot and e.holder == det.entry.holder then
							e.stage = spots
						end
					end
				else
					warn("[DungeonLandmarks.stage] " .. tostring(spots))
				end
			end
		end
	end

	-- (and nothing of it hangs in the air: server/HunterLive/DungeonSettle)
	do
		local ok, more = pcall(function()
			local all, seen = {}, {}
			for _, e in layoutRooms do
				while e and e.holder and not seen[e.holder] do
					seen[e.holder] = true
					table.insert(all, e)
					e = e.alt
				end
			end
			local less = DungeonBuilder.Settle.storeys(all)
			return DungeonBuilder.Settle.run(model) - less
		end)
		if ok then
			b.count += more
		else
			warn("[DungeonSettle] " .. tostring(more))
		end
	end

	local first = if arenaRoom then arenaRoom else rooms[1]
	local layout = {
		model = model,
		entry = CFrame.new(first:at(0, 3, 22)), -- (looking down -Z, into the room)
		exit = first:at(0, 0, 7),
		rooms = layoutRooms,
		parts = b.count,
		lights = b.lights,
		theme = id,
		red = red,
		kind = kindOf,
		-- (a Double Dungeon: which rooms are the Hollow's)
		double = if kindOf == "double" then true else nil,
		-- (the halls that can be taken in any order: how many are needed, and the doors that opens)
		groups = (function(): any
			local g = stages[1].groups
			if type(g) ~= "table" then
				return nil
			end
			local list = {}
			for c, v in g do
				list[c] = { need = v.need, of = v.of, doors = {} }
			end
			for i, room in rooms do
				for _, d in room.late or {} do
					local c = room.lateGroup or 1
					if list[c] then
						table.insert(list[c].doors, d)
					end
				end
				local _ = i
			end
			return list
		end)(),
	}
	if spec.parent and Breath.gave() then
		-- (it goes out to everybody's screen hall by hall, the first one first: in one piece that was a freeze of its own)
		local halls = model:GetChildren()
		for _, h in halls do
			h.Parent = nil
		end
		local ok, err = pcall(function()
			model.Parent = spec.parent
			for _, h in halls do
				h.Parent = model
				Breath.give(true)
			end
		end)
		if not ok then
			model:Destroy()
			error(err, 0)
		end
	elseif spec.parent then
		model.Parent = spec.parent
	end
	-- the world kit over it, now or whenever it arrives (no kit: nothing changes)
	if WorldKit then
		pcall(WorldKit.watch, model)
	end
	return layout
end

return DungeonBuilder
