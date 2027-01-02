--[[
	THE WORLD KIT (BitLeveling): Blender-made meshes (tools/blender/world.py) laid over the
	part-built city, dungeons and sparring hall, the way Hunter/MeshLibrary dresses characters.

	The places are built from Parts (server/HunterLive Map, DungeonBuilder, Arena), so they always
	work. A part the kit can draw carries attributes its builder sets:
		WorldRole  = "<role>"   what it is (a facade, a street lamp, a rock, a brazier, an arch...)
		WorldTurn  = degrees    the mesh turned about the part's Y (a facade's windows look out of
		                        its face; a car runs along the part's X); a quarter turn swaps the
		                        part's X and Z sizes for the mesh's
		WorldCover = true       a part only there for the parts-built look: the mesh of a role
		                        around it draws it, and it's hidden once that mesh is on (a car's
		                        cabin, a lamp's arm, a brazier's bowl, an arch's jambs)
		WorldHost  = true       the part a building's other pieces take the "host" look from
	With the kit, each role's mesh pieces (WorldKitMeshes, written by world.py: a piece is a mesh
	of the kit, a look and a box in the part's own size) become MeshParts the part's children,
	stretched to their boxes, anchored, with no collision, query or touch: the part keeps its
	collision and goes invisible (unless the role keeps it seen: a sign's plate, its SurfaceGui).
	A role can be a choice of variants: by the part's width (window rows with more or fewer
	bays) or by where it stands (rooftop units, rocks), the same everywhere the game draws them.
	Destroying a part (a dungeon's Door) takes its meshes with it.

	Where the kit comes from (the first that's there wins, and it can come at any time):
	  1. ReplicatedStorage.BitLevelingWorldKit: a Folder or Model of MeshParts named by mesh. Studio
	     can put it there (an import of tools/blender/out/world.fbx, or the plugin's MeshImport
	     building out/world_mesh.json) before or while the game runs, and Hunter/KitFromIds
	     makes it at start from the published ids in Hunter/MeshIds.
	  2. MeshAssets.world, an asset id (tools/blender/upload.py --kit world): load() fetches it
	     with InsertService into (1).
	  3. The data the place carries (Hunter/KitPack): with neither of those, each client builds the
	     kit with EditableMesh (Hunter/KitFromData) and hands it here (setKit); client/KitDresser
	     then dresses the places the server built, on that client.
	  4. Nothing: the parts are the places, as before.
	Every place built is watched: when the kit arrives later, or more meshes land in it, the
	city and every dungeon and hall still standing are dressed then.

		WorldKit.watch(model)    -- dress a built place now and whenever the kit (or more of it) arrives
		WorldKit.dress(model, hide?)  -- lay the kit over a built place (no kit: nothing); -> meshes laid
		                         (hide(part): how a drawn part goes unseen, instead of Transparency 1:
		                         client/KitDresser hides the server's parts on its client alone)
		WorldKit.ready()         -- is a kit here?
		WorldKit.load()          -- server: fetch the kit by asset id if it isn't here; listen for one
		WorldKit.refresh()       -- dress every watched place again (the kit's arrival does this)
		WorldKit.pieces(part)    -- the pieces a part gets ({ mesh, look, c, s }) or nil
		WorldKit.dressOne(part, hide?) / WorldKit.undressOne(part, show?)   -- one part's meshes on
		                         and off again (client/KitDresser: the live city near the camera)
]]

local WorldKit = {}

WorldKit.KIT_NAME = "BitLevelingWorldKit"

-- every role a builder may set (tools/blender/world.py makes a mesh, or a set of variants, for each)
WorldKit.ROLES = {
	-- the city: facades, window rows (by width), rooftops, shopfronts, signs
	"facade_office", "facade_apartment", "facade_brick", "facade_shops", "facade_warehouse",
	"windows_office", "windows_apartment", "windows_brick", "windows_shop",
	"roof_parapet", "roof_unit", "sign_blade", "sign_frame", "awning", "door_shop", "entrance_canopy",
	"tower_crown", "screen_frame", "screen_post", "fountain", "bench_park", "curb",
	-- the street: lamps, signals, cars, the bus, furniture
	"lamp_street", "traffic_signal_red", "traffic_signal_green", "bus_shelter", "bus",
	"car_sedan", "car_hatch", "car_suv", "car_van", "car_police", "wheel",
	"hydrant", "trash_bin", "vending_machine", "planter", "shrub", "traffic_cone", "cordon_post", "cordon_belt",
	"tree_trunk", "foliage",
	-- the yard, the site, the station
	"shipping_container", "scaffold_pole", "crane_mast", "crane_jib", "barrier_panel", "subway_entrance",
	-- every dungeon: the arch over each way through (by place), its door, what burns and hangs
	"arch_rock", "arch_timber", "arch_stone", "arch_shrine", "arch_ice", "arch_organic", "arch_steel",
	"door_slab", "bar_post", "bar_rail", "brazier", "flame", "ember", "torch_sconce", "candle", "chain", "rope_strand",
	"banner_cloth", "banner_pole", "crate", "barrel", "plinth", "capital_block", "dais_step",
	-- rock, crystal and ice (the cavern, the mine, the nest, the snowfield, the eyrie, the lair)
	"rock_mass", "rock_spire", "stalactite", "crystal_shard", "ice_mass", "ice_pillar", "icicle", "ice_fall", "ice_monolith",
	"snow_cap", "basalt_column", "horn_rock", "mushroom_stem", "mushroom_cap",
	-- the mine and the fort
	"timber_post", "timber_beam", "plank_deck", "mine_cart", "ore_heap", "lantern_cage", "palisade_log", "log_wall",
	"weapon_rack", "shield_round", "fire_basket", "tusk", "war_drum", "hide_seat",
	-- the spider nest and the hive
	"egg_sac", "web_sheet", "web_canopy", "cocoon", "hive_cell", "resin_rib", "resin_beam", "wax_swell", "larva_pod",
	"resin_stalk", "resin_drop", "royal_cell",
	-- the crypt, the drowned ruin, the throne hall
	"pier_stone", "vault_rib", "coffin", "coffin_lid", "niche", "skull", "bone_pile", "candle_ring", "flame_ring",
	"sarcophagus", "statue_guardian", "rose_window", "column_round", "column_broken", "column_drum", "moss_hang",
	"relief_panel", "ruin_block", "glow_bloom", "altar_block", "colossus_leg", "pillar_marble", "window_lancet",
	"chandelier", "throne", "throne_back", "throne_spire",
	-- the forest shrine, the dwarves' forge
	"tree_giant", "foliage_mass", "shimenawa", "shide", "stone_lantern", "paper_lantern", "shrine", "torii",
	"pillar_dwarf", "anvil", "ingot_stack", "gear", "pipe", "crucible", "furnace_lintel",
	-- the snowfield, the eyrie, the dragon's lair
	"pine_dead", "branch_bare", "tree_dead", "stick_bundle", "egg", "hoard_pile", "treasure_chest",
	-- the other places (server/HunterLive/Themes): bamboo, kelp and coral, roots, the library's
	-- shelves, the graveyard's stones, the manor's frames and clocks, the foundry's pistons, the
	-- colosseum's seats, the warcamp's stakes and tents, the storm's rods, the star's shards, toys
	"bamboo_stalk", "kelp_strand", "coral_branch", "root_coil", "root_column", "bookshelf", "gravestone",
	"mirror_frame", "portrait_frame", "clock_tall", "piston", "seat_tier", "crowd_row", "spike_barricade", "tent_hide",
	"lightning_rod", "meteorite", "toy_block",
	-- the city street of a break
	"facade_street", "shopfront", "sign_box", "lamp_post", "lamp_arm", "lamp_head", "car_wheels", "barrier_jersey", "rubble_chunk",
	-- the sparring hall
	"gym_mat", "bench_gym", "weapon_rack_wall", "practice_sword", "lamp_shade", "truss_steel", "mullion_steel", "scoreboard_frame",
	-- the Double Dungeon: its lamps' bowls and signs, the bell, the obelisks, the silver rings, the
	-- long stair's treads (DungeonBuilder.hollow, blackDoor, doubleDress, stair)
	"lamp_bowl", "sign_moon", "sign_star", "sign_sun", "bell_great", "obelisk", "ring_seal", "stair_tread",
	-- a street after a break and the shops shut against it (Events.wreck, Map.closeShops)
	"scorch_mark", "lamp_stump", "lamp_fallen", "car_wreck", "tape_barrier", "shutter_roll",
	-- the streets' trees and the rock round the city (CityDetail, Mountains)
	"crown_block", "pine_tier", "cliff_face", "cliff_bare", "waterfall", "fall_pool", "snow_drift", "end_wall", "stall_counter", "stall_tray", "stall_canopy",
	-- what the first kit left as plain parts (CityDetail.roles names them)
	"sign_fascia", "roof_saw", "post_arcade", "planter_long", "hedge_box", "lantern_ball", "turnstile",
	-- the coast (tools/blender/world_coast.py; Saltwind and the islands after it)
	"boat_cutter", "boat_row", "tent_canvas", "sandbags", "palm_crown", "palm_trunk", "fern", "grass_tuft", "shells",
	"mill_sail", "net_rack", "anchor", "crab_pot", "handcart",
}

-- the meshes (written by tools/blender/world.py; a place without them still builds)
local Data: any = { roles = {} }
pcall(function()
	local mod = script.Parent:FindFirstChild("WorldKitMeshes")
	if mod then
		Data = require(mod :: any)
	end
end)
WorldKit.DATA = Data

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local rgb = Color3.fromRGB

-- ── looks: a piece's colour, material and transparency ──────────────────────
-- "self" is the part's own; the others are a shade of it, its building's (WorldHost), or a fixed
-- material of the kind the piece is made of (glass, iron, a lens that's lit).
local function alpha(p: BasePart): number
	local a = p:GetAttribute("WorldAlpha")
	return if type(a) == "number" then a else p.Transparency
end
local function host(p: BasePart): BasePart
	local parent = p.Parent
	if parent then
		for _, s in parent:GetChildren() do
			if s:IsA("BasePart") and s:GetAttribute("WorldHost") == true then
				return s
			end
		end
	end
	return p
end
local function fixed(color: Color3, material: Enum.Material, transparency: number?): (BasePart) -> (Color3, Enum.Material, number)
	return function()
		return color, material, transparency or 0
	end
end
WorldKit.LOOKS = {
	self = function(p: BasePart)
		return p.Color, p.Material, alpha(p)
	end,
	solid = function(p: BasePart)
		return p.Color, p.Material, 0
	end,
	trim = function(p: BasePart)
		return p.Color:Lerp(BLACK, 0.22), p.Material, 0
	end,
	dark = function(p: BasePart)
		return p.Color:Lerp(BLACK, 0.5), p.Material, 0
	end,
	pale = function(p: BasePart)
		return p.Color:Lerp(WHITE, 0.3), p.Material, 0
	end,
	-- (a glow that's the part's own colour, never see-through: a lens, a sign's face)
	glow = function(p: BasePart)
		return p.Color, M.Neon, 0
	end,
	host = function(p: BasePart)
		local h = host(p)
		return h.Color, h.Material, 0
	end,
	host_trim = function(p: BasePart)
		local h = host(p)
		local glassy = h.Material == M.Glass
		return if glassy then rgb(84, 90, 100) else h.Color:Lerp(BLACK, 0.22), if glassy then M.Metal else h.Material, 0
	end,
	host_pale = function(p: BasePart)
		local h = host(p)
		local glassy = h.Material == M.Glass
		return if glassy then rgb(176, 182, 190) else h.Color:Lerp(WHITE, 0.35), if glassy then M.Metal else M.Concrete, 0
	end,
	-- (a walk-up's wall: its own colour warmed toward brick, in brick)
	brick = function(p: BasePart)
		return p.Color:Lerp(rgb(150, 80, 60), 0.6), M.Brick, 0
	end,
	glass = fixed(rgb(40, 52, 66), M.Glass, 0.15),
	window = fixed(rgb(30, 38, 50), M.Glass, 0),
	iron = fixed(rgb(42, 42, 46), M.Metal),
	steel = fixed(rgb(118, 122, 130), M.Metal),
	chrome = fixed(rgb(196, 198, 204), M.Metal),
	rubber = fixed(rgb(24, 24, 26), M.SmoothPlastic),
	concrete = fixed(rgb(164, 162, 156), M.Concrete),
	stone = fixed(rgb(132, 128, 120), M.Slate),
	wood = fixed(rgb(106, 76, 50), M.Wood),
	gold = fixed(rgb(206, 166, 76), M.Metal),
	bone = fixed(rgb(220, 212, 192), M.SmoothPlastic),
	wax = fixed(rgb(236, 226, 200), M.SmoothPlastic),
	paper = fixed(rgb(244, 240, 228), M.SmoothPlastic),
	rope = fixed(rgb(196, 176, 128), M.Fabric),
	leaf = fixed(rgb(58, 104, 52), M.Grass),
	soil = fixed(rgb(72, 54, 40), M.Ground),
	white = fixed(rgb(236, 236, 232), M.SmoothPlastic),
	black = fixed(rgb(30, 30, 34), M.SmoothPlastic),
	hazard = fixed(rgb(240, 180, 30), M.SmoothPlastic),
	flame = fixed(rgb(255, 168, 72), M.Neon),
	ember = fixed(rgb(255, 104, 36), M.Neon),
	lamp = fixed(rgb(255, 236, 200), M.Neon),
	screen = fixed(rgb(220, 240, 255), M.Neon),
	red = fixed(rgb(255, 50, 40), M.Neon),
	amber = fixed(rgb(255, 170, 40), M.Neon),
	green = fixed(rgb(60, 255, 130), M.Neon),
	blue = fixed(rgb(60, 110, 255), M.Neon),
	unlit = fixed(rgb(46, 34, 34), M.SmoothPlastic),
	police = fixed(rgb(28, 60, 150), M.SmoothPlastic),
	street_sign = fixed(rgb(30, 110, 64), M.SmoothPlastic),
	sign_blue = fixed(rgb(40, 120, 220), M.SmoothPlastic),
	lacquer = fixed(rgb(132, 36, 30), M.Wood),
	velvet = fixed(rgb(112, 22, 34), M.Fabric),
	wax_rim = fixed(rgb(150, 100, 38), M.Sandstone),
}

-- ── the kit ──────────────────────────────────────────────────────────────────
local handed: Instance? = nil
local cache: Instance? = nil
local index: { [string]: MeshPart }? = nil
local function services(name: string): any
	local ok, s = pcall(function()
		return game:GetService(name)
	end)
	return if ok then s else nil
end

function WorldKit.kit(): Instance?
	if handed then
		return handed
	end
	if cache and cache.Parent then
		return cache
	end
	local rs = services("ReplicatedStorage")
	local ok, k = pcall(function()
		return rs and rs:FindFirstChild(WorldKit.KIT_NAME)
	end)
	local found = if ok and typeof(k) == "Instance" then k else nil
	if found ~= cache then
		index = nil
	end
	cache = found
	return cache
end

-- use this kit (the tests, a Studio preview); nil goes back to the place's own
function WorldKit.setKit(kit: Instance?)
	handed = kit
	index = nil
end

-- (Hunter/SolidKit, a client's) where the place may not build meshes at all: `list[name]` is a mesh as
-- Roblox's own shapes, laid by `kit.layProp` where its mesh would be
local solidKit: any, solidList: any = nil, nil
function WorldKit.useSolids(kit: any, list: any)
	solidKit, solidList = kit, list
	index = nil
end
-- (that kit, while there are no meshes; client/KitDresser asks it how many shapes a place that far off gets)
function WorldKit.solids(): any
	return if solidList and WorldKit.kit() == nil then solidKit else nil
end

function WorldKit.ready(): boolean
	return WorldKit.kit() ~= nil or solidList ~= nil
end

-- the kit's MeshParts by name (the importer may nest them: every descendant counts)
local function meshes(): { [string]: MeshPart }
	if index then
		return index
	end
	local out = {}
	local kit = WorldKit.kit()
	if not kit and solidList then
		return solidList
	end
	if kit then
		for _, d in kit:GetDescendants() do
			if d:IsA("MeshPart") and out[d.Name] == nil then
				out[d.Name] = d
			end
		end
	end
	index = out
	return out
end

-- ── which pieces a part gets ─────────────────────────────────────────────────
-- the part's size as the mesh sees it (turned), and the mesh's frame
local function frameOf(p: BasePart): (CFrame, Vector3)
	local turn = p:GetAttribute("WorldTurn")
	local s = p.Size
	if type(turn) ~= "number" or turn == 0 then
		return p.CFrame, s
	end
	local quarter = math.floor(turn / 90 + 0.5) % 2 == 1
	return p.CFrame * CFrame.Angles(0, math.rad(turn), 0), if quarter then Vector3.new(s.Z, s.Y, s.X) else s
end
WorldKit.frameOf = frameOf

-- (the same pick everywhere: the Blender previews make it too)
local function pick(entry: any, p: BasePart, size: Vector3): string?
	local list = entry.list
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	if entry.by == "hash" then
		local at = p.CFrame.Position
		local h = math.abs(math.floor(at.X + 0.5) * 31 + math.floor(at.Y + 0.5) * 17 + math.floor(at.Z + 0.5) * 7)
		return list[h % #list + 1]
	end
	-- by the part's width along an axis: the variant whose count of bays is nearest
	local along = if entry.by == "z" then size.Z elseif entry.by == "y" then size.Y else size.X
	-- (WorldBays: as many as the wall has room for between its pillars)
	local want = tonumber(p:GetAttribute("WorldBays")) or along / (tonumber(entry.bay) or 1)
	local best, gap = nil, math.huge
	for _, opt in list do
		local d = math.abs(opt[1] - want)
		if d < gap - 1e-6 then
			best, gap = opt[2], d
		end
	end
	return best
end

-- a role's entry (variants followed): { p = pieces, covers, keep } or nil
local function resolve(role: string, p: BasePart, size: Vector3): (any, string?)
	local roles = Data.roles or {}
	local entry = roles[role]
	if entry and entry.list then
		local name = pick(entry, p, size)
		return name and roles[name], name
	end
	return entry, role
end

function WorldKit.pieces(p: BasePart): { any }?
	local role = p:GetAttribute("WorldRole")
	if type(role) ~= "string" then
		return nil
	end
	local _, size = frameOf(p)
	local entry = resolve(role, p, size)
	if not entry or not entry.p then
		return nil
	end
	local out = {}
	for _, piece in entry.p do
		table.insert(out, { mesh = piece[1], look = piece[2], c = Vector3.new(piece[3], piece[4], piece[5]), s = Vector3.new(piece[6], piece[7], piece[8]) })
	end
	return out
end

-- does the mesh a part gets draw what's round it (its WorldCover neighbours go unseen with it)?
function WorldKit.coversOf(p: BasePart): boolean
	local role = p:GetAttribute("WorldRole")
	if type(role) ~= "string" then
		return false
	end
	local _, size = frameOf(p)
	local entry = resolve(role, p, size)
	return entry ~= nil and entry.covers == true
end

-- ── dressing ────────────────────────────────────────────────────────────────
-- (each piece over the one before it is a hair larger, or their faces lie in one plane and flicker)
local function sizeOf(piece: any, size: Vector3, layer: number): Vector3
	local function one(s: number): number
		return math.max(0.01, s + math.min(0.05 * (layer - 1), s * 0.05))
	end
	return Vector3.new(one(size.X * piece[6]), one(size.Y * piece[7]), one(size.Z * piece[8]))
end
local function lay(p: BasePart, template: any, piece: any, frame: CFrame, size: Vector3, layer: number): number
	local look = WorldKit.LOOKS[piece[2]] or WorldKit.LOOKS.self
	local color, material, transparency = look(p)
	if typeof(template) ~= "Instance" then -- (a plan of plain shapes: Hunter/SolidKit)
		return solidKit.layProp(template, {
			name = piece[1], parent = p, weldTo = if p.Anchored then nil else p, color = color, material = material, transparency = transparency,
			frame = frame * CFrame.new(size.X * piece[3], size.Y * piece[4], size.Z * piece[5]),
			size = sizeOf(piece, size, layer),
			reflect = if material == M.Glass then 0.12 else 0,
			shadow = p.CastShadow and material ~= M.Neon and material ~= M.Glass and transparency < 0.3,
		})
	end
	local m = template:Clone()
	m.Name = piece[1]
	m:SetAttribute("WorldPiece", true)
	for _, c in m:GetChildren() do
		c:Destroy()
	end
	m.Anchored = p.Anchored
	m.CanCollide = false
	m.CanTouch = false
	m.CanQuery = false
	m.Massless = true
	m.Size = sizeOf(piece, size, layer)
	m.CFrame = frame * CFrame.new(size.X * piece[3], size.Y * piece[4], size.Z * piece[5])
	m.Color = color
	m.Material = material
	m.Transparency = transparency
	m.Reflectance = if material == M.Glass then 0.12 else 0
	m.CastShadow = p.CastShadow and material ~= M.Neon and material ~= M.Glass and transparency < 0.3
	if not p.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
	end
	m.Parent = p
	return 1
end

-- the meshes on one part (only those it hasn't got yet); -> how many laid, and its box when the
-- role draws what's around it (WorldCover parts inside it are hidden)
local function dressPart(p: BasePart, kit: { [string]: MeshPart }, hide: ((BasePart) -> ())?): (number, any)
	local role = p:GetAttribute("WorldRole")
	if type(role) ~= "string" then
		return 0, nil
	end
	local frame, size = frameOf(p)
	local entry = resolve(role, p, size)
	if not entry or type(entry.p) ~= "table" or #entry.p == 0 then
		return 0, nil
	end
	if p:GetAttribute("WorldAlpha") == nil then
		p:SetAttribute("WorldAlpha", p.Transparency)
	end
	-- (all of it or none: a part is only ever hidden once every mesh that takes its place is built,
	-- so a building never stands there with a wall or its windows still to come)
	for _, piece in entry.p do
		if not kit[piece[1]] and not p:FindFirstChild(piece[1]) then
			return 0, nil
		end
	end
	local laid = 0
	local main = false
	local bare = p:GetAttribute("WorldBare") == true -- (windows behind a shop's name: without their balcony or sill)
	for i, piece in entry.p do
		if bare and string.sub(piece[1], -6) == "__trim" then
			continue
		end
		local have = p:FindFirstChild(piece[1])
		if have and (have:IsA("MeshPart") or have:GetAttribute("WorldPiece")) then
			main = main or i == 1
			continue
		end
		local t = kit[piece[1]]
		if t then
			laid += lay(p, t, piece, frame, size, i)
			main = main or i == 1
		end
	end
	if not main then
		return laid, nil
	end
	if not entry.keep then
		if hide then
			hide(p)
		else
			p.Transparency = 1
		end
	end
	p:SetAttribute("WorldDressed", true)
	if entry.covers then
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		for _, piece in entry.p do
			for k = 1, 3 do
				lo[k] = math.min(lo[k], piece[2 + k] - piece[5 + k] / 2)
				hi[k] = math.max(hi[k], piece[2 + k] + piece[5 + k] / 2)
			end
		end
		local mid = Vector3.new((lo[1] + hi[1]) / 2 * size.X, (lo[2] + hi[2]) / 2 * size.Y, (lo[3] + hi[3]) / 2 * size.Z)
		local half = Vector3.new((hi[1] - lo[1]) / 2 * size.X, (hi[2] - lo[2]) / 2 * size.Y, (hi[3] - lo[3]) / 2 * size.Z)
		return laid, { cf = frame * CFrame.new(mid), half = half + Vector3.one * 0.35 }
	end
	return laid, nil
end

local function inside(box: any, at: Vector3): boolean
	local l = box.cf:PointToObjectSpace(at)
	return math.abs(l.X) <= box.half.X and math.abs(l.Y) <= box.half.Y and math.abs(l.Z) <= box.half.Z
end

-- lay the kit over a built place: every part with a WorldRole gets its pieces; -> meshes laid
function WorldKit.dress(root: Instance, hide: ((BasePart) -> ())?): number
	if not WorldKit.ready() then
		return 0
	end
	local kit = meshes()
	if kit ~= solidList and next(kit) == nil then
		return 0
	end
	local done = 0
	-- (the boxes of the roles that draw what's around them, by their parent: a WorldCover part is
	-- hidden by a box of its own parent's. Bucketed by the parent's name and matched with ==,
	-- which holds wherever an Instance is handed back as a fresh reference)
	local boxes: { [string]: { any } } = {}
	local covers = {}
	local all = root:GetDescendants()
	if root:IsA("BasePart") then
		table.insert(all, root)
	end
	for _, p in all do
		if p:IsA("BasePart") and not p:IsA("MeshPart") then
			local ok, n, box = pcall(dressPart, p, kit, hide)
			if ok then
				done += n
				local parent = p.Parent
				if box and parent then
					box.parent = parent
					local list = boxes[parent.Name] or {}
					boxes[parent.Name] = list
					table.insert(list, box)
				end
			end
			if p:GetAttribute("WorldCover") == true and not p:GetAttribute("WorldDressed") then
				table.insert(covers, p)
			end
		end
	end
	for _, p in covers do
		local parent = p.Parent
		for _, box in (parent and boxes[parent.Name]) or {} do
			if box.parent == parent and inside(box, p.CFrame.Position) then
				if p:GetAttribute("WorldAlpha") == nil then
					p:SetAttribute("WorldAlpha", p.Transparency)
				end
				if hide then
					hide(p)
				else
					p.Transparency = 1
				end
				p:SetAttribute("WorldDressed", true)
				break
			end
		end
	end
	return done
end

-- ── one part at a time (client/KitDresser dresses what's near the camera, and takes it off again
-- when it's far: the live city never wears every mesh at once) ──────────────────────────────
-- dress one part with a WorldRole; -> meshes laid, and the WorldCover parts around it it hid
-- (its siblings inside the box of a role that draws what's around it)
function WorldKit.dressOne(p: BasePart, hide: ((BasePart) -> ())?): (number, { BasePart })
	local hid = {}
	if not WorldKit.ready() then
		return 0, hid
	end
	local kit = meshes()
	if kit ~= solidList and next(kit) == nil then
		return 0, hid
	end
	local ok, n, box = pcall(dressPart, p, kit, hide)
	if not ok then
		return 0, hid
	end
	local parent = p.Parent
	if box and parent then
		for _, s in parent:GetChildren() do
			if s:IsA("BasePart") and s:GetAttribute("WorldCover") == true and not s:GetAttribute("WorldDressed") and inside(box, s.CFrame.Position) then
				if s:GetAttribute("WorldAlpha") == nil then
					s:SetAttribute("WorldAlpha", s.Transparency)
				end
				if hide then
					hide(s)
				else
					s.Transparency = 1
				end
				s:SetAttribute("WorldDressed", true)
				table.insert(hid, s)
			end
		end
	end
	return n, hid
end

-- take a part's meshes off again (what dressOne laid); `show(part)` makes it seen again (the way
-- it was hidden: KitDresser gives back its LocalTransparencyModifier). -> meshes taken off
function WorldKit.undressOne(p: BasePart, show: ((BasePart) -> ())?): number
	local n = 0
	for _, c in p:GetChildren() do
		if c:IsA("BasePart") and c:GetAttribute("WorldPiece") then
			c:Destroy()
			n += 1
		end
	end
	if p:GetAttribute("WorldDressed") then
		p:SetAttribute("WorldDressed", nil)
		if show then
			show(p)
		else
			local a = p:GetAttribute("WorldAlpha")
			p.Transparency = if type(a) == "number" then a else 0
		end
	end
	return n
end

-- is this mesh in the kit (built yet)?
function WorldKit.has(name: string): boolean
	return WorldKit.ready() and meshes()[name] ~= nil
end

-- how many meshes a part would get (0: none; the kit's pieces for its role)
function WorldKit.count(p: BasePart): number
	local pieces = WorldKit.pieces(p)
	return if pieces then #pieces else 0
end

-- ── places that wait for the kit ────────────────────────────────────────────
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local pending = false
local function redressAll()
	pending = false
	index = nil
	if not WorldKit.ready() then
		return
	end
	for m in watched do
		if m.Parent then
			pcall(WorldKit.dress, m)
		else
			watched[m] = nil
		end
	end
end
local function soon()
	if pending then
		return
	end
	pending = true
	local ok = pcall(function()
		task.delay(0.5, redressAll)
	end)
	if not ok then
		redressAll()
	end
end

-- dress every place still standing again (what the kit's arrival does; a Studio script that has
-- just put meshes in the kit can call it too)
function WorldKit.refresh()
	redressAll()
end

-- a built place (the city, a dungeon, a sparring hall): dressed now if the kit is here, and again
-- whenever it arrives or grows
function WorldKit.watch(model: Instance)
	watched[model] = true
	if WorldKit.ready() then
		WorldKit.dress(model)
	end
end

local listening = false
local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function hook(kit: Instance)
	if hooked[kit] then
		return
	end
	hooked[kit] = true
	pcall(function()
		kit.DescendantAdded:Connect(function(d)
			if d:IsA("MeshPart") then
				index = nil
				soon()
			end
		end)
	end)
end
-- watch ReplicatedStorage for the kit (Studio may put it there while the game runs)
function WorldKit.listen()
	if listening then
		return
	end
	listening = true
	local rs = services("ReplicatedStorage")
	pcall(function()
		rs.ChildAdded:Connect(function(c)
			if c.Name == WorldKit.KIT_NAME then
				cache = nil
				index = nil
				hook(c)
				soon()
			end
		end)
		local k = rs:FindFirstChild(WorldKit.KIT_NAME)
		if k then
			hook(k)
		end
	end)
end

-- the mesh names the kit is made of (what load() keeps of a fetched asset)
local function knownMeshes(): { [string]: boolean }
	local out = {}
	for _, entry in Data.roles or {} do
		for _, piece in entry.p or {} do
			out[piece[1]] = true
		end
	end
	return out
end

-- server: listen for a kit, and fetch it by asset id (MeshAssets.world) if the place hasn't one
function WorldKit.load(): boolean
	WorldKit.listen()
	if WorldKit.ready() then
		redressAll()
		return true
	end
	local okIds, ids = pcall(function()
		return require(script.Parent:WaitForChild("MeshAssets", 2) :: ModuleScript)
	end)
	local id = okIds and type(ids) == "table" and tonumber(ids.world) or 0
	if not id or id <= 0 then
		return false
	end
	local ok, asset = pcall(function()
		return game:GetService("InsertService"):LoadAsset(id)
	end)
	if not ok or not asset then
		warn("[BitLeveling] the world kit (asset " .. tostring(id) .. ") didn't load; the places stay parts: " .. tostring(asset))
		return false
	end
	local known = knownMeshes()
	local kit = Instance.new("Folder")
	kit.Name = WorldKit.KIT_NAME
	for _, d in asset:GetDescendants() do
		if d:IsA("MeshPart") and (known[d.Name] or next(known) == nil) then
			d.Anchored = true
			d.Parent = kit
		end
	end
	asset:Destroy()
	local rs = services("ReplicatedStorage")
	if rs then
		kit.Parent = rs
	end
	cache = kit
	index = nil
	redressAll()
	return true
end

return WorldKit
