--[[
	THE WALKABLE CITY (server-built, so every player and NPC shares it): a whole city you can get
	lost in, about 2,600 studs across (more than ten times the five blocks it replaced), on a grid
	of 17 x 17 blocks with a river through it. Nine districts:

		Downtown        dense glass towers round a big plaza with the news screen; the Hunter
		                Association HQ fronts it. Players spawn here (the plaza is the origin).
		Guild Quarter   the guilds' towers (original guilds only), with crowns, crests and banners
		Hillside        apartment slabs, brick walk-ups on small lanes, a playground, a station
		Market Street   a pedestrian street of stalls and awnings through rows of shops
		Harbor Yards    warehouses, a container yard, gantry and quay cranes on the river
		Riverside       the river, its three bridges (the Grand Bridge is a landmark) and the
		                embankment walk down by the water
		South Bank      homes, a school, a playground, quiet streets
		Grand Park      lawns, paths, a pond and the TV tower
		New Town        a city still being built: a big construction site and new towers
	An expressway runs over the city on pillars (east-west, with a spur north through the Guild
	Quarter), subway entrances sit in five districts, signposts name each district at its edges,
	and mountains stand all round it: cliffs, wooded hills and snowy peaks, the river coming in over
	a waterfall and going out through a water gate (server/HunterLive/Mountains).

	Everything is plain Parts (no assets to go missing), anchored, and built once. Each part a
	Blender mesh can draw carries WorldRole (and WorldTurn, WorldCover): Hunter/WorldKit lays the
	world kit over them when the place has it, now or whenever it arrives; without it the parts
	are the city. Streaming: the landmarks (HQ, guild towers, TV tower, the Grand Bridge, the
	mountains) are Persistent models every client always has, and so are the GROUND they stand on
	(the roads, the blocks, the river) and a plain block inside every building (the FarCity model):
	what is streamed out still stands as a whole city on its ground. (Before, only the landmarks
	and the engine's own stand-ins for the tall buildings were left out there, hanging in the sky.)

		local Map = require(script.Map)
		local city = Map.build(parent)        -- the Model, built at Map.ORIGIN
		Map.sites      { id, kind, pos, label, district } where Gates open (kind: a place the engine knows)
		Map.waypoints  sidewalk points civilians walk; Map.links[i] = the points they can walk to next
		Map.shelters, Map.spawns, Map.screen (the plaza's SurfaceGui label)
		Map.districts  { id, name, centre, center, size, tagline, color, i0, i1, j0, j1 } (size: Vector3 w, 400, d)
		Map.landmarks  name -> Vector3: open ground by each landmark, where something (a world boss,
		               a crowd) can stand; the name reads in a headline ("the TV tower", "the Grand Bridge")
		Map.marks      id -> Vector3: the landmarks themselves, for cameras (tv_tower, tv_tower_top, hq,
		               news_screen, grand_bridge, expressway_junction, guild_<id>, subway_<district>, ...)
		Map.roads      the street grid cars drive: nodes[key] = { pos, links = { [key] = dir }, signal }
		Map.highways   the expressway's lanes ({ points }), Map.signals, Map.lights (lit at night)
		Map.districtAt(pos), Map.district(id), Map.sitesIn(id), Map.waypointsIn(id), Map.pickSite()
		Map.closeShops(id, pos, r), Map.openShops(id)  shop shutters down round a Gate, and up again
		Map.findSpot(kind, opts)  open ground for a Gate that isn't a fixed site: a street, a park path,
		               a low roof (Map.roofStair builds its way up); Pacing.luau decides which
]]

local Map = {}

-- ── the plan ──────────────────────────────────────────────────────────────────
Map.ORIGIN = Vector3.new(0, 0, 0)
Map.N = 17 -- blocks a side
Map.BLOCKS = Map.N -- (its old name)
Map.BLOCK = 110
Map.ROAD = 38
Map.SIDEWALK = 7
Map.PITCH = Map.BLOCK + Map.ROAD
Map.LANE = 8 -- a driving lane's centre, out from its road's centre line (right-hand traffic)
local N, BLOCK, ROAD, PITCH = Map.N, Map.BLOCK, Map.ROAD, Map.PITCH
local EXTENT = N * BLOCK + (N + 1) * ROAD
Map.EXTENT = EXTENT
Map.HALF = EXTENT / 2
Map.WALL = EXTENT / 2 + 30 -- where the pavement ends: grass, then the cliffs (server/HunterLive/Mountains)
Map.OUTER = EXTENT / 2 + 620 -- how far the river runs on beyond it
Map.OLD_EXTENT = 5 * 110 + 6 * 38 -- the five-block city this replaced (778 studs)
local HALF, OUTER = Map.HALF, Map.OUTER

-- a road's centre line (road k of the N-S ones is at x = line(k); road l of the E-W ones at z = line(l))
local function line(k: number): number
	return -EXTENT / 2 + ROAD / 2 + k * PITCH
end
Map.line = line
-- the centre of block (i, j), 0-based
function Map.blockCenter(i: number, j: number): Vector3
	local start = -EXTENT / 2 + ROAD + BLOCK / 2
	return Map.ORIGIN + Vector3.new(start + i * PITCH, 0, start + j * PITCH)
end
-- the centre of the road crossing west/north of block (k, l)
function Map.crossing(k: number, l: number): Vector3
	return Map.ORIGIN + Vector3.new(line(k), 0, line(l))
end

-- the river: block rows 11 and 12 (and the road between them) are water, banks and the walk
Map.RIVER = { j0 = 11, j1 = 12, walk = 10, promenade = 18, promY = -10, waterY = -13, bedY = -15.5 }
local R = Map.RIVER
R.z0 = line(R.j0) + ROAD / 2 -- the north bank's kerb
R.z1 = line(R.j1 + 1) - ROAD / 2 -- the south bank's
R.wall0 = R.z0 + R.walk -- where the upper walk drops to the promenade
R.wall1 = R.z1 - R.walk
R.water0 = R.wall0 + R.promenade
R.water1 = R.wall1 - R.promenade
Map.BRIDGES = { 3, 9, 14 } -- the N-S roads that cross it (9: the Grand Bridge)
Map.EXPRESSWAY = { row = 4, spur = 11, y = 40, width = 36 }
local XW = Map.EXPRESSWAY

Map.DISTRICTS = {
	{ id = "downtown", name = "Downtown", i0 = 6, i1 = 10, j0 = 4, j1 = 10, busy = 3, tagline = "The Association HQ, the plaza and the towers", color = Color3.fromRGB(96, 176, 255) },
	{ id = "guild", name = "Guild Quarter", i0 = 8, i1 = 16, j0 = 0, j1 = 3, busy = 2, tagline = "Guild towers, crests and banners", color = Color3.fromRGB(255, 200, 96) },
	{ id = "hillside", name = "Hillside", i0 = 0, i1 = 7, j0 = 0, j1 = 3, busy = 1.2, tagline = "Apartment blocks, walk-ups and lanes", color = Color3.fromRGB(150, 224, 170) },
	{ id = "market", name = "Market Street", i0 = 0, i1 = 5, j0 = 4, j1 = 10, busy = 3, tagline = "Shops, stalls and awnings", color = Color3.fromRGB(255, 146, 96) },
	{ id = "harbor", name = "Harbor Yards", i0 = 11, i1 = 16, j0 = 4, j1 = 10, busy = 1, tagline = "Containers, cranes and warehouses", color = Color3.fromRGB(236, 186, 70) },
	{ id = "river", name = "Riverside", i0 = 0, i1 = 16, j0 = 11, j1 = 12, busy = 1.4, tagline = "Three bridges and the embankment walk", color = Color3.fromRGB(86, 206, 236) },
	{ id = "southbank", name = "South Bank", i0 = 0, i1 = 6, j0 = 13, j1 = 16, busy = 1.4, tagline = "Homes, a school and quiet streets", color = Color3.fromRGB(186, 166, 255) },
	{ id = "park", name = "Grand Park", i0 = 7, i1 = 12, j0 = 13, j1 = 16, busy = 1.4, tagline = "The pond, the paths and the TV tower", color = Color3.fromRGB(120, 214, 120) },
	{ id = "newtown", name = "New Town", i0 = 13, i1 = 16, j0 = 13, j1 = 16, busy = 1, tagline = "A city still being built", color = Color3.fromRGB(244, 156, 70) },
}
-- blocks joined into one place (the roads inside are paved over): no cars, one slab
Map.GROUPS = {
	{ id = "plaza", kind = "plaza", i0 = 7, i1 = 9, j0 = 7, j1 = 8 },
	{ id = "yard", kind = "yard", i0 = 12, i1 = 16, j0 = 8, j1 = 10 },
	{ id = "school", kind = "school", i0 = 2, i1 = 3, j0 = 14, j1 = 14 },
	{ id = "park", kind = "park", i0 = 7, i1 = 12, j0 = 13, j1 = 16 },
	{ id = "works", kind = "works", i0 = 14, i1 = 15, j0 = 14, j1 = 15 },
}
-- the market street: the E-W road on row 7, from road 0 to road 6, is a pedestrian street
Map.MARKET = { row = 7, k0 = 0, k1 = 6 }
-- the guilds (ORIGINAL: none of them is a guild from canon)
Map.GUILDS = {
	{ id = "skyforge", name = "SKYFORGE", initial = "S", i = 9, j = 1, h = 300, color = Color3.fromRGB(255, 150, 60) },
	{ id = "azure_tide", name = "AZURE TIDE", initial = "A", i = 12, j = 0, h = 260, color = Color3.fromRGB(70, 170, 255) },
	{ id = "ironvale", name = "IRONVALE", initial = "I", i = 13, j = 2, h = 240, color = Color3.fromRGB(196, 202, 214) },
	{ id = "silver_lynx", name = "SILVER LYNX", initial = "L", i = 15, j = 1, h = 280, color = Color3.fromRGB(200, 232, 255) },
	{ id = "morning_star", name = "MORNING STAR", initial = "M", i = 10, j = 3, h = 220, color = Color3.fromRGB(255, 222, 96) },
	{ id = "crimson_kite", name = "CRIMSON KITE", initial = "K", i = 16, j = 3, h = 250, color = Color3.fromRGB(232, 64, 84) },
}
-- blocks that are one particular thing
Map.SPECIAL = {
	["8_9"] = "hq", ["6_5"] = "construction", ["10_8"] = "station", ["6_10"] = "parking",
	["14_3"] = "station", ["2_1"] = "playground", ["5_2"] = "station", ["2_9"] = "parking", ["4_5"] = "station",
	["11_9"] = "parking", ["5_15"] = "playground", ["1_13"] = "station", ["13_13"] = "station", ["16_16"] = "parking",
	-- the lots of the places players own (Games/BitLeveling/Property.BLOCKS, CityBlocks.lots)
	["3_8"] = "lots", ["13_6"] = "lots", ["14_1"] = "lots", ["3_15"] = "lots", ["3_1"] = "lots",
}
Map.lots = {} :: { [string]: any } -- place id -> { at, mass, door }
for _, g in Map.GUILDS do
	Map.SPECIAL[g.i .. "_" .. g.j] = "guild"
end

-- ── the plan, cell by cell ──────────────────────────────────────────────────────
local function key(i: number, j: number): string
	return i .. "_" .. j
end
-- (a fixed roll per place: the city is the same every time it's built)
local function hash(i: number, j: number, salt: number?): number
	return ((i * 7919 + j * 104729 + (salt or 0) * 15485) % 9973) / 9973
end
local DISTRICT = {} :: { [string]: any }
local CELL_DISTRICT = {} :: { [string]: any }
for _, d in Map.DISTRICTS do
	DISTRICT[d.id] = d
	for i = d.i0, d.i1 do
		for j = d.j0, d.j1 do
			CELL_DISTRICT[key(i, j)] = d
		end
	end
end
local CELL_GROUP = {} :: { [string]: any }
for _, g in Map.GROUPS do
	for i = g.i0, g.i1 do
		for j = g.j0, g.j1 do
			CELL_GROUP[key(i, j)] = g
		end
	end
end
local function isRiver(i: number, j: number): boolean
	return j >= R.j0 and j <= R.j1
end
local function isBridge(k: number): boolean
	return table.find(Map.BRIDGES, k) ~= nil
end

-- what a block is
local function kindOf(i: number, j: number): string
	if isRiver(i, j) then
		return "river"
	end
	local g = CELL_GROUP[key(i, j)]
	if g then
		return g.kind
	end
	local s = Map.SPECIAL[key(i, j)]
	if s then
		return s
	end
	local d = CELL_DISTRICT[key(i, j)]
	local r = hash(i, j, 1)
	local id = d and d.id or "downtown"
	if id == "downtown" then
		return if (math.abs(i - 8) <= 1 and j >= 6) or r < 0.5 then "tower" else "office"
	elseif id == "guild" then
		return if r < 0.3 then "tower" else "office"
	elseif id == "hillside" then
		return if r < 0.45 then "apartments" else "lowrise"
	elseif id == "market" then
		if j == Map.MARKET.row - 1 or j == Map.MARKET.row then
			return "shops"
		end
		return if r < 0.5 then "shops" elseif r < 0.75 then "lowrise" else "office"
	elseif id == "harbor" then
		return "warehouse"
	elseif id == "southbank" then
		if j == R.j1 + 1 then
			return "shops"
		end
		return if r < 0.6 then "apartments" else "lowrise"
	elseif id == "newtown" then
		return "highrise"
	end
	return "office"
end
Map.kindOf = kindOf

-- which block a point is in (road centre lines are the edges), and its district
function Map.cellAt(pos: Vector3): (number, number)
	local p = pos - Map.ORIGIN
	local i = math.clamp(math.floor((p.X + HALF - ROAD / 2) / PITCH), 0, N - 1)
	local j = math.clamp(math.floor((p.Z + HALF - ROAD / 2) / PITCH), 0, N - 1)
	return i, j
end
function Map.districtAt(pos: Vector3): any
	local p = pos - Map.ORIGIN
	if math.abs(p.X) > Map.WALL or math.abs(p.Z) > Map.WALL then
		return nil
	end
	local i, j = Map.cellAt(pos)
	return CELL_DISTRICT[key(i, j)]
end
function Map.district(id: string): any
	return DISTRICT[id]
end

-- ── the street grid cars drive ───────────────────────────────────────────────────
-- nodes are the crossings (k, l), 0..N each way; a segment is gone where it's water, paved over
-- (inside a group, the market street) or where its crossing is.
local function groupOf(i: number, j: number): any
	if i < 0 or j < 0 or i >= N or j >= N then
		return nil
	end
	return CELL_GROUP[key(i, j)]
end
local function marketPaved(k: number, l: number): boolean
	-- the E-W segment from crossing k to k+1 on row l
	return l == Map.MARKET.row and k >= Map.MARKET.k0 and k < Map.MARKET.k1
end
local function nodeOpen(k: number, l: number): boolean
	if l == R.j1 then
		-- (the road between the river's two rows is water, but where a bridge crosses it)
		return isBridge(k)
	end
	local g = groupOf(k - 1, l - 1)
	if g and g == groupOf(k, l) and g == groupOf(k - 1, l) and g == groupOf(k, l - 1) then
		return false
	end
	if l == Map.MARKET.row and k > Map.MARKET.k0 and k < Map.MARKET.k1 then
		return false
	end
	return true
end
-- the segment from (k, l) to (k+1, l): "road", "paved" or "water"
local function ewSegment(k: number, l: number): string
	if l == R.j1 then
		return "water"
	end
	local north, south = groupOf(k, l - 1), groupOf(k, l)
	if north and north == south then
		return "paved"
	end
	if marketPaved(k, l) then
		return "paved"
	end
	return "road"
end
-- the segment from (k, l) to (k, l+1)
local function nsSegment(k: number, l: number): string
	if l >= R.j0 and l <= R.j1 then
		return if isBridge(k) then "bridge" else "water"
	end
	local west, east = groupOf(k - 1, l), groupOf(k, l)
	if west and west == east then
		return "paved"
	end
	return "road"
end
Map.ewSegment, Map.nsSegment, Map.nodeOpen = ewSegment, nsSegment, nodeOpen

local function planRoads(): any
	local nodes = {}
	for k = 0, N do
		for l = 0, N do
			if nodeOpen(k, l) then
				nodes[key(k, l)] = { key = key(k, l), k = k, l = l, pos = Map.crossing(k, l), links = {}, degree = 0 }
			end
		end
	end
	local function join(a: string, b: string, dir: Vector3)
		local na, nb = nodes[a], nodes[b]
		if na and nb then
			na.links[b] = dir
			nb.links[a] = -dir
			na.degree += 1
			nb.degree += 1
		end
	end
	for k = 0, N do
		for l = 0, N do
			if k < N and ewSegment(k, l) == "road" then
				join(key(k, l), key(k + 1, l), Vector3.new(1, 0, 0))
			end
			if l < N then
				local s = nsSegment(k, l)
				if s == "road" or s == "bridge" then
					join(key(k, l), key(k, l + 1), Vector3.new(0, 0, 1))
				end
			end
		end
	end
	-- (a crossing nothing reaches isn't one)
	for id, n in nodes do
		if n.degree == 0 then
			nodes[id] = nil
		end
	end
	return nodes
end

-- ── the city's tables ─────────────────────────────────────────────────────────
Map.sites = {}
Map.waypoints = {}
Map.links = {} :: { { number } }
Map.wpDistrict = {} :: { string }
Map.shelters = {}
Map.spawns = {}
Map.screen = nil :: TextLabel?
Map.districts = {}
Map.marks = {} :: { [string]: Vector3 }
Map.landmarks = {} :: { [string]: Vector3 }
Map.roads = { nodes = {} :: { [string]: any } }
Map.highways = {} :: { { points: { Vector3 } } }
Map.signals = {} :: { any }
Map.lights = {} :: { Light }
Map.buildings = {} :: { any }
Map.shops = {} :: { any } -- shop doors at street level ({ door, dir, ns, model }): their shutters come down in a Gate crisis
Map.boardSpots = nil :: any -- { ranks, hunt, missions, desk, bench, auction }: where each board stands at the Association
Map.obstacles = {} :: { any } -- round things the paths go round ({ pos, r }: the fountain, the pond)
Map.seats, Map.stalls, Map.vendings = {} :: { any }, {} :: { any }, {} :: { any } -- (where people sit, queue and get a drink: server/HunterLive/StreetLife)

local rng = Random.new(20261127)

-- the world kit (Hunter/WorldKit): meshes over the parts by their WorldRole, when there's a kit
local WorldKit: any = nil
pcall(function()
	WorldKit = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit"))
end)
-- Neon only for small accents (Hunter/NeonRule): a big bright surface is built plain instead
local NeonRule: any = nil
pcall(function()
	NeonRule = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("NeonRule"))
end)
-- a part's role for the world kit; `turn` (degrees about Y) turns the mesh to face the street
local function role(p: BasePart, name: string, turn: number?): BasePart
	p:SetAttribute("WorldRole", name)
	if turn and turn ~= 0 then
		p:SetAttribute("WorldTurn", turn)
	end
	return p
end
-- a part only there for the parts-built look: the mesh around it draws it (WorldKit hides it)
local function covered(p: BasePart): BasePart
	p:SetAttribute("WorldCover", true)
	return p
end

local V = Vector3.new
local ASPHALT = Color3.fromRGB(80, 82, 88) -- (light enough to read at night: Hunter/WorldMoods.FLOOR)
local CONCRETE = Color3.fromRGB(150, 150, 146)
local CURB = Color3.fromRGB(176, 176, 170)
local DARK = Color3.fromRGB(36, 38, 42)
local METAL = Enum.Material.Metal
local GLASS_TINTS = { Color3.fromRGB(70, 96, 130), Color3.fromRGB(56, 70, 92), Color3.fromRGB(88, 110, 136), Color3.fromRGB(42, 52, 70) }
local WALLS = { Color3.fromRGB(196, 190, 178), Color3.fromRGB(150, 146, 140), Color3.fromRGB(120, 118, 122), Color3.fromRGB(176, 160, 140), Color3.fromRGB(96, 100, 108), Color3.fromRGB(214, 210, 200) }
local NEON = { Color3.fromRGB(255, 70, 110), Color3.fromRGB(70, 200, 255), Color3.fromRGB(255, 190, 60), Color3.fromRGB(150, 110, 255), Color3.fromRGB(80, 255, 170) }

local folder: Model
local serial = 0
local function uid(name: string): string
	serial += 1
	return name .. serial
end
local function part(props: any, parent: Instance?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	if props.Position and not props.CFrame then
		p.CFrame = CFrame.new(props.Position)
	end
	if NeonRule and p.Material == Enum.Material.Neon then
		NeonRule.fit(p)
	end
	p.Parent = parent or folder
	return p
end
local function deco(props: any, parent: Instance?): BasePart
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = if props.CastShadow == nil then false else props.CastShadow
	return part(props, parent)
end
local function model(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or folder
	return m
end
-- streaming: a model every client always has (a landmark, the ground)
local function persistent(m: Model)
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
end
-- THE CITY FROM FAR OFF: one plain block just inside each building's walls, always there. Near by it
-- can't be seen (the real walls are round it: it lies and turns as they do); past the streaming radius it is the building.
local groundModel: Model? = nil
local function farCity(root: Instance)
	local m = model("FarCity", root)
	persistent(m)
	for _, b in Map.buildings do
		local mass = b.model:FindFirstChild("Mass")
		if mass and mass:IsA("BasePart") then
			b.far = deco({ Name = "FarBuilding", Size = mass.Size - V(1.4, 1, if b.model:GetAttribute("Place") then 5 else 1.4) - (if b.model:GetAttribute("Place") then V(2.6, 0, 0) else V(0, 0, 0)), CFrame = mass.CFrame * CFrame.new(0, -0.7, 0), Color = mass.Color:Lerp(Color3.fromRGB(150, 164, 184), 0.12), Material = Enum.Material.SmoothPlastic }, m)
		end
	end
end
local function night(light: Light)
	table.insert(Map.lights, light)
end

local function addSite(id: string, kind: string, pos: Vector3, label: string)
	local d = Map.districtAt(pos)
	table.insert(Map.sites, { id = id, kind = kind, pos = pos, label = label, district = d and d.id or "downtown" })
end
local function ordinal(n: number): string
	local suffix = if n % 100 >= 11 and n % 100 <= 13 then "th" else ({ "st", "nd", "rd" })[n % 10] or "th"
	return n .. suffix
end
-- the crossing's name, for a Gate's headline
local function crossingName(k: number, l: number): string
	return string.format("the %s Ave and %s St crossing", ordinal(k + 1), ordinal(l + 1))
end

local function signText(parentPart: BasePart, face: Enum.NormalId, text: string, color: Color3, bg: Color3?, canvas: Vector2?)
	local gui = Instance.new("SurfaceGui")
    gui.MaxDistance=if parentPart.Name=="Arcade" then 72 else 155
    gui.AlwaysOnTop=false
    gui.LightInfluence=.24
	gui.Face = face
	-- (the canvas has its face's own shape, so letters are never squashed or stretched)
	local side = if face == Enum.NormalId.Left or face == Enum.NormalId.Right then parentPart.Size.Z else parentPart.Size.X
	gui.CanvasSize = canvas or Vector2.new(math.clamp(math.floor(120 * side / math.max(0.5, parentPart.Size.Y)), 60, 1400), 120)
	gui.Parent = parentPart
	local label = Instance.new("TextLabel")
	label.Position=UDim2.fromScale(.055,.09)
    label.Size = UDim2.fromScale(.89,.82)
	label.BackgroundColor3 = bg or Color3.fromRGB(10, 14, 22)
	label.BackgroundTransparency = if bg then 0 else 1
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.Parent = gui
	return label
end
Map.signText = signText

-- ── pieces ────────────────────────────────────────────────────────────────────
-- a street lamp (the kit draws the whole lamp from its pole, turned the way the arm reaches)
local function streetLamp(pos: Vector3, facing: number, parent: Instance?, tall: number?)
	local m = model(uid("Lamp"), parent)
	local h = tall or 16
	role(deco({ Name = "Pole", Size = V(0.5, h, 0.5), Position = pos + V(0, h / 2, 0), Color = Color3.fromRGB(40, 42, 46), Material = METAL }, m), "lamp_street", math.deg(facing))
	local arm = covered(deco({ Name = "Arm", Size = V(0.4, 0.4, 4), CFrame = CFrame.new(pos + V(0, h - 0.2, 0)) * CFrame.Angles(0, facing, 0) * CFrame.new(0, 0, -2), Color = Color3.fromRGB(40, 42, 46), Material = METAL }, m))
	local head = covered(deco({ Name = "Lamp", Size = V(1.4, 0.4, 2), CFrame = arm.CFrame * CFrame.new(0, -0.3, -1.8), Color = Color3.fromRGB(255, 236, 200), Material = Enum.Material.Neon }, m))
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 120
	light.Range = 44
	light.Brightness = 3.4 -- (a warm pool on the pavement at night, from one lamp to the next)
	light.Color = Color3.fromRGB(255, 226, 180)
	light.Shadows = false
	light.Parent = head
	night(light)
	return m
end

local function tree(pos: Vector3, scale: number, parent: Instance?)
	role(deco({ Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = V(6 * scale, 1.1 * scale, 1.1 * scale), CFrame = CFrame.new(pos + V(0, 3 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 66, 46), Material = Enum.Material.Wood, CastShadow = true }, parent), "tree_trunk")
	for k = 0, 2 do
		role(deco({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * (5.5 - k) * scale, Position = pos + V(rng:NextNumber(-1, 1), (6.5 + k * 1.6) * scale, rng:NextNumber(-1, 1)), Color = Color3.fromRGB(60 + k * 10, 120 + k * 12, 60), Material = Enum.Material.Grass, CastShadow = true }, parent), "foliage")
	end
end

-- (cars take turns at the body styles the world kit has; a police car is asked for by name)
local CAR_STYLES = { "car_sedan", "car_hatch", "car_suv", "car_sedan", "car_van", "car_hatch" }
local carCount = 0
local function car(pos: Vector3, yaw: number, color: Color3?, style: string?, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = "Car"
	local c = color or Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.1, 0.6), rng:NextNumber(0.3, 0.9))
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	carCount += 1
	local police = style == "police"
	local kind = if police then "car_police" else (if style then "car_" .. style else CAR_STYLES[carCount % #CAR_STYLES + 1])
	role(part({ Name = "Body", Size = V(6.4, 2.4, 13), CFrame = base * CFrame.new(0, 2, 0), Color = c, Material = Enum.Material.SmoothPlastic }, m), kind)
	covered(deco({ Name = "Cabin", Size = V(5.8, 2, 7), CFrame = base * CFrame.new(0, 4.1, 0.6), Color = Color3.fromRGB(40, 50, 64), Material = Enum.Material.Glass, Transparency = 0.2 }, m))
	for _, x in { -2.9, 2.9 } do
		for _, z in { -4, 4 } do
			role(deco({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(1, 2.4, 2.4), CFrame = base * CFrame.new(x, 1.2, z), Color = Color3.fromRGB(20, 20, 22) }, m), "wheel")
		end
	end
	covered(deco({ Name = "Lights", Size = V(5, 0.4, 0.1), CFrame = base * CFrame.new(0, 2.4, -6.55), Color = Color3.fromRGB(255, 250, 230), Material = Enum.Material.Neon }, m))
	covered(deco({ Name = "Tail", Size = V(5, 0.4, 0.1), CFrame = base * CFrame.new(0, 2.4, 6.55), Color = Color3.fromRGB(200, 30, 30), Material = Enum.Material.Neon }, m))
	if police then
		-- the light bar and the Association-blue stripe
		covered(deco({ Name = "LightBar", Size = V(4.2, 0.5, 1), CFrame = base * CFrame.new(0, 5.35, 0.4), Color = Color3.fromRGB(60, 90, 255), Material = Enum.Material.Neon }, m))
		covered(deco({ Name = "Stripe", Size = V(6.5, 0.7, 13.1), CFrame = base * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(28, 60, 150) }, m))
	end
	m.Parent = parent or folder
	return m
end
Map.car = car

-- ── buildings ──────────────────────────────────────────────────────────────────
-- A building on a footprint: walls, window bands on every floor, a roof, maybe a vertical neon
-- sign, a shopfront with a door. `look` is the kind of building for the world kit's facades
-- ("office", "apartment", "brick", "shops", "warehouse"); a glass building is an office.
-- opts: style ("glass"), look, front ("n" -Z, "s", "e", "w": where its door is), hide (faces
-- that look into an alley a few studs wide: no windows there), floor (storey height), color,
-- shopfront (false: no awning and door), name.
local FACES = {
	n = { dir = V(0, 0, -1), turn = 0 },
	s = { dir = V(0, 0, 1), turn = 180 },
	e = { dir = V(1, 0, 0), turn = -90 },
	w = { dir = V(-1, 0, 0), turn = 90 },
}
local FACE_ORDER = { "n", "e", "s", "w" }
local FACE_NORMAL = { n = Enum.NormalId.Front, s = Enum.NormalId.Back, e = Enum.NormalId.Right, w = Enum.NormalId.Left }
local CityDetail = require(script.Parent.CityDetail)
local WINDOWS = { office = "windows_office", apartment = "windows_apartment", brick = "windows_brick", shops = "windows_apartment", warehouse = "windows_brick" }
local PIER_CAP = 1
-- A SHOP'S NAME over its awning: a thin board clear of the wall's own stone, on a box that reaches the wall. (Board
-- and box in one was so deep that the kit's steel rim and lamps, cut for a thin board, came out as a shelf over the words.)
-- `at` is the wall's face at the pavement, in the middle of the shop
local function shopFascia(name: string, at: Vector3, front: string, wide: number, text: string, tone: Color3, parent: Instance): BasePart
	local F = FACES[front]
	local ns = front == "n" or front == "s"
	deco({ Name = "SignBox", Size = if ns then V(wide - 0.8, 1.4, 0.85) else V(0.85, 1.4, wide - 0.8), Position = at + F.dir * 0.4 + V(0, 10.85, 0), Color = tone:Lerp(Color3.new(0, 0, 0), 0.35) }, parent)
	local fascia = deco({ Name = name, Size = if ns then V(wide, 1.9, 0.5) else V(0.5, 1.9, wide), Position = at + F.dir * 1.05 + V(0, 10.85, 0), Color = tone }, parent)
	signText(fascia, FACE_NORMAL[front], text, Color3.fromRGB(250, 243, 222), tone, Vector2.new(math.floor(72 * wide / 1.9), 72))
	return fascia
end
local function building(parent: Instance, center: Vector3, w: number, d: number, h: number, opts: any?): (Model, BasePart)
	local o = opts or {}
	local m = model(uid(o.name or "Building"), parent)
 -- Stream each facade with its windows rather than revealing loose rows.
 m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	local glass = o.style == "glass"
	local look = o.look or (if glass then "office" else "apartment")
	local wall = o.color or (if glass then GLASS_TINTS[rng:NextInteger(1, #GLASS_TINTS)] else WALLS[rng:NextInteger(1, #WALLS)])
	local district=Map.districtAt(center)
 local accent=district and district.color or Color3.fromRGB(102,184,197)
 if not o.color then wall=wall:Lerp(accent,if glass then .34 else .24) end
 if h>=72 and w>24 and d>24 then
  for j=0,1 do
   deco({Name="SkylineTerrace",Size=V(w*(.84-j*.21),6,d*(.86-j*.18)),Position=center+V(0,h+3.5+6*j,0),Color=Color3.fromRGB(33,46,63):Lerp(accent,.24),Material=Enum.Material.Metal},m)
  end
  for _,side in {-1,1} do
   deco({Name="Crown",Size=V(w*.84,1.3,.28),Position=center+V(0,h+5,side*(d*.43+.15)),Color=accent},m)
  end
 end
 local mass = role(part({ Name = "Mass", Size = V(w, h, d), Position = center + V(0, h / 2 + 0.6, 0), Color = wall, Material = if glass then Enum.Material.Glass elseif look=="brick" then Enum.Material.Brick else Enum.Material.Concrete, Reflectance = if glass then 0.08 else 0, CastShadow = true }, m), "facade_" .. look)
	mass:SetAttribute("WorldHost", true)
	local hide = o.hide or {}
	local front = o.front or "n"
	-- (does it wear a shop's name over its door?)
	local named = look == "shops" or (look == "brick" and not o.name and o.sign ~= false)
	-- window bands on every face that isn't an alley (the street floor of a shop, a walk-up or an
	-- apartment block is its shopfront; each band's mesh is turned to look out of its face)
	local storey = o.floor or 9
	local floors = math.floor(h / storey)
	local f = 0
	while f < floors do
		f += 1
		-- (a tower's upper floors are glazed two at a time: half the parts, and it reads taller)
		local double = f > (if glass then 3 else 7) and f < floors
		local y = 0.6 + f * storey - 4 + (if double then storey / 2 else 0)
		local tall = if double then 2.6 + storey * 0.62 else 2.6
		if double then
			f += 1
		end
		local lit = rng:NextNumber() < 0.55
		-- (a lit floor is a warm pane, not Neon: 4,580 glowing bands were the city's neon smear)
		local col = if lit then Color3.fromRGB(214, 186, 132) else Color3.fromRGB(30, 38, 50)
		local mat = if lit then Enum.Material.SmoothPlastic else Enum.Material.Glass
  if glass then col=col:Lerp(accent,.14) end
		local kind = if f == 1 and (look == "shops" or look == "apartment" or look == "brick") then "windows_shop" else WINDOWS[look] or "windows_apartment"
		for _, fk in FACE_ORDER do
			if not hide[fk] then
				local F = FACES[fk]
				local ns = fk == "n" or fk == "s"
				-- (a brick house has pale stones up its corners, a tenth of its width each: its windows stand between them)
				local long = (if ns then w else d) * (if look == "brick" and f > 1 then 0.785 else 1) - .78
				local size = if ns then V(long, tall, 0.2) else V(0.2, tall, long)
				local out = F.dir * ((if ns then d / 2 else w / 2) + 0.035)
				local band = role(deco({ Name = "Band", Size = size, Position = center + out + V(0, y + 0.03, 0), Color = col, Material = mat }, m), kind, F.turn)
				-- (these walls have pillars at each third or sixth of their width: six windows, or twelve, stand between them)
				if kind == "windows_apartment" and (look == "apartment" or look == "shops") and long > 18 then
					band:SetAttribute("WorldBays", if long > 66 then 12 else 6)
				end
				-- (no balconies or deep sills over a shop's name: they hung before it)
				if f == 2 and fk == (o.front or "n") and (o.fascia or o.shopfront ~= false and named) then
					band:SetAttribute("WorldBare", true)
				end
			end
		end
	end
	-- the ends of a block that stand on a street: a shutter, a service door, posters (no windows there)
	if o.ends then
		for _, fk in FACE_ORDER do
			if hide[fk] then
				local F = FACES[fk]
				local ns = fk == "n" or fk == "s"
				local wide = (if ns then w else d) - 1.6
				role(deco({ Name = "EndWall", Size = if ns then V(wide, 11, 0.5) else V(0.5, 11, wide), Position = center + F.dir * ((if ns then d else w) / 2 + 0.24) + V(0, 6.1, 0), Color = wall:Lerp(Color3.new(0, 0, 0), 0.24), Material = Enum.Material.Concrete }, m), "end_wall", F.turn)
			end
		end
	end
	role(deco({ Name = "Roof", Size = V(w + 1, 1, d + 1), Position = center + V(0, h + 1.1, 0), Color = Color3.fromRGB(70, 70, 74), Material = Enum.Material.Slate }, m), "roof_parapet")
	if rng:NextNumber() < 0.5 then
		role(deco({ Name = "Unit", Size = V(6, 4, 6), Position = center + V(rng:NextNumber(-w / 4, w / 4), h + 3.6, rng:NextNumber(-d / 4, d / 4)), Color = Color3.fromRGB(150, 150, 154), Material = METAL }, m), "roof_unit")
	end
	-- a blade sign up a face that isn't the alley's
	if not glass and h > 30 and rng:NextNumber() < 0.55 then
		local fk = if not hide.s then "s" elseif not hide.n then "n" elseif not hide.e then "e" else "w"
		if not hide[fk] then
			local c = NEON[rng:NextInteger(1, #NEON)]
			local F = FACES[fk]
			local ns = fk == "n" or fk == "s"
			local tall = math.min(h * 0.45, 26)
			local at = center + F.dir * ((if ns then d / 2 else w / 2) + 1.36) + (if ns then V(w / 2 - 3, h * 0.55, 0) else V(0, h * 0.55, d / 2 - 3))
			local sign = role(deco({ Name = "Sign", Size = if ns then V(2.6, tall, 0.6) else V(0.6, tall, 2.6), Position = at, Color = c, Material = Enum.Material.Neon }, m), "sign_blade", F.turn)
			sign:SetAttribute("NeonOK", true)
			covered(deco({ Name = "SignArm", Size = if ns then V(0.4, 0.4, 1.2) else V(1.2, 0.4, 0.4), Position = at + V(0, tall * 0.36, 0) - F.dir * 0.75, Color = DARK, Material = METAL }, m))
			local light = Instance.new("PointLight")
			light.Color = c
			light.Range = 16
			light.Brightness = 1.2
			light.Parent = sign
			night(light)
		end
	end
	-- a shop front with a door at street level (a shelter for civilians)
	local F = FACES[front]
	local nsFront = front == "n" or front == "s"
	local faceLen = if nsFront then w else d
	local depth = if nsFront then d / 2 else w / 2
	if o.shopfront ~= false then
		local aw = math.min(faceLen - 4, 18)
		role(deco({ Name = "Awning", Size = if nsFront then V(aw, 0.4, 4) else V(4, 0.4, aw), Position = center + F.dir * (depth + 2) + V(0, 8, 0), Color = o.awning or NEON[rng:NextInteger(1, #NEON)], Material = Enum.Material.Fabric }, m), "awning", F.turn)
		role(deco({ Name = "Door", Size = if nsFront then V(5, 7.5, 0.3) else V(0.3, 7.5, 5), Position = center + F.dir * (depth + 0.47) + V(0, 4.4, 0), Color = Color3.fromRGB(60, 80, 96), Material = Enum.Material.Glass, Transparency = 0.3 }, m), "door_shop", F.turn)
		-- (its name on a fascia over the awning: one clear line, its own)
		if named then
			local ci, cj = Map.cellAt(center)
			local tone = Color3.fromRGB(28, 38, 52):Lerp(accent, 0.22)
			shopFascia("ShopSign", center + F.dir * depth, front, math.min(aw + 4, faceLen - 3), CityDetail.shopName(district and district.id, ci, cj, #Map.shops), tone, m)
		end
		table.insert(Map.shelters, center + F.dir * (depth + 3) + V(0, 0.7, 0))
		table.insert(Map.shops, { door = center + F.dir * (depth + 0.1) + V(0, 0.6, 0), dir = F.dir, ns = nsFront, model = m })
	end
	-- its foot: a plinth of darker stone the walls stand on (a doorstep where the door is)
	deco({ Name = "Plinth", Size = V(w + 0.6, 1.9, d + 0.6), Position = center + V(0, 1.55, 0), Color = Color3.fromRGB(74, 78, 86):Lerp(wall, 0.3), Material = Enum.Material.Slate }, m)
	-- what the parts alone draw of a facade (the kit's facade draws them itself): a cornice under
	-- the roof, the corners, and piers up each face that part the window bands into windows
	local trim = if glass then Color3.fromRGB(84, 90, 100) else wall:Lerp(Color3.new(0, 0, 0), 0.2)
	local trimMat = if glass then METAL else Enum.Material.Concrete
	covered(deco({ Name = "Cornice", Size = V(w + 1.6, 1.2, d + 1.6), Position = center + V(0, h, 0), Color = trim, Material = trimMat, CastShadow = true }, m))
	-- (a glass tower is a curtain wall: no corners or piers of its own)
	for _, sx in if glass then {} else { -1, 1 } do
		for _, sz in if front == "n" then { -1 } elseif front == "s" then { 1 } else { -1, 1 } do
			covered(deco({ Name = "Corner", Size = V(1.4 + #Map.buildings % 3 * 0.07, h - 1.2, 1.4 + #Map.buildings % 3 * 0.07), Position = center + V(sx * w / 2, h / 2, sz * d / 2), Color = trim, Material = trimMat }, m))
		end
	end
	for _, fk in FACE_ORDER do
		if not hide[fk] and not glass then
			local ns = fk == "n" or fk == "s"
			local len = if ns then w else d
			local n = math.min(PIER_CAP, math.floor(len / 11))
			local dir = FACES[fk].dir
			for k = 1, n do
				local along = (k / (n + 1) - 0.5) * len
				-- (not across the door, under the awning)
				if not (fk == front and math.abs(along) < 4) then
					local pos = dir * ((if ns then d / 2 else w / 2) + 0.2) + (if ns then V(along, h / 2, 0) else V(0, h / 2, along))
					covered(deco({ Name = "Pier", Size = if ns then V(0.9, h - 1.2, 0.6) else V(0.6, h - 1.2, 0.9), Position = center + pos, Color = trim, Material = trimMat }, m))
				end
			end
		end
	end
	table.insert(Map.buildings, { center = center, w = w, d = d, h = h, model = m, repairable = not o.name and h>=18 })
	return m, mass
end
Map.building = building
-- Only freestanding facades can collapse. Keep shops, stations and quest markers intact.
-- what hangs on a building's walls or stands on its roof but belongs to the block (shopfronts, signs,
-- stairs, corner bricks): it goes with the building, or it would be left in the air
function Map.hangersOf(b)
    local list={}
    local parent=b.model.Parent
    if not parent then return list end
    local top=b.center.Y+b.h
    for _,c in parent:GetChildren() do
        if c==b.model or c.Name=="Reconstruction" then continue end
        if c:IsA("Model") and Map.isBuilding(c) then continue end
        local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
        local function add(p)
            local cf,size=p.CFrame,p.Size
            local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
            local half=V(math.abs(r.X)*size.X+math.abs(u.X)*size.Y+math.abs(l.X)*size.Z,math.abs(r.Y)*size.X+math.abs(u.Y)*size.Y+math.abs(l.Y)*size.Z,math.abs(r.Z)*size.X+math.abs(u.Z)*size.Y+math.abs(l.Z)*size.Z)/2
            lo,hi=lo:Min(cf.Position-half),hi:Max(cf.Position+half)
        end
        if c:IsA("BasePart") then add(c) end
        for _,p in c:GetDescendants() do if p:IsA("BasePart") then add(p) end end
        if lo.X>hi.X then continue end
        local d,e=(lo+hi)/2-b.center,(hi-lo)/2
        -- (touching its walls or over its roof, and small enough to be its own)
        if math.abs(d.X)-e.X<b.w/2+1.3 and math.abs(d.Z)-e.Z<b.d/2+1.3 and e.X<b.w/2+4 and e.Z<b.d/2+4 and d.Y+e.Y>1.4 and lo.Y<top+40 then
            table.insert(list,c)
        end
    end
    return list
end
function Map.isBuilding(m)
    return m:FindFirstChild("Mass")~=nil
end
function Map.collapseNear(at,seconds)
    local target,dist=nil,255
    for _,b in Map.buildings do
        if b.repairable and b.model.Parent and not b.repairing and not b.model:FindFirstChildWhichIsA("ProximityPrompt",true) then
            local d=(b.center-at).Magnitude
            if d<dist then target,dist=b,d end
        end
    end
    if not target then return false end
    local b=target
    local parent=b.model.Parent
    b.repairing=true
    local rubble=Instance.new("Model")
    rubble.Name="Reconstruction"
    rubble:SetAttribute("RepairAt",workspace:GetServerTimeNow()+seconds)
    rubble.Parent=parent
    local hung=Map.hangersOf(b)
    for _,c in hung do c.Parent=nil end
    b.model.Parent=nil
    if b.far then b.far.Transparency=1 end
    local rng=Random.new()
    for i=1,18 do
        local p=Instance.new("Part")
        p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
        p.Size=Vector3.new(b.w*rng:NextNumber(.1,.22),rng:NextNumber(2,8),b.d*rng:NextNumber(.1,.22))
        p.CFrame=CFrame.new(b.center+Vector3.new(b.w*rng:NextNumber(-.34,.34),1,b.d*rng:NextNumber(-.34,.34)))*CFrame.Angles(rng:NextNumber(-.5,.5),rng:NextNumber(-.6,.6),rng:NextNumber(-.6,.6))
        p.Color=Color3.fromRGB(71+i,76+i,83+i) p.Material=Enum.Material.Concrete
        p.Parent=rubble
        if i<=3 then
            local smoke=Instance.new("Smoke",p)
            smoke.Opacity=.25 smoke.Size=12 smoke.RiseVelocity=5
            game:GetService("Debris"):AddItem(smoke,20)
        end
    end
    local function repair()
        if not parent.Parent then rubble:Destroy() b.model:Destroy() for _,c in hung do c:Destroy() end return end
        for _,player in game:GetService("Players"):GetPlayers() do
            local root=player.Character and player.Character.PrimaryPart
            if root then
                local d=root.Position-b.center
                if math.abs(d.X)<b.w/2+3 and math.abs(d.Z)<b.d/2+3 and math.abs(d.Y)<b.h+6 then task.delay(5,repair) return end
            end
        end
        rubble:Destroy()
        b.model.Parent=parent
        for _,c in hung do c.Parent=parent end
        if b.far then b.far.Transparency=0 end
        b.repairing=nil
    end
    task.delay(seconds,repair)
    return true,b
end

-- ── the street furniture ──────────────────────────────────────────────────────
-- Traffic signals at the crossings, bus stops (a bus at some), hydrants, bins, vending machines,
-- planters, cones, the Association's queue posts and its patrol car. Each is a few parts (the
-- world kit draws each as one mesh: the parts behind it are WorldCover). Placed by the block's
-- place in the grid, never by the city's random rolls. Nothing here stands on the sidewalk's
-- walking line (3 studs in from the kerb).

-- a signal on a crossing's corner, its arm reaching `out` (a unit X or Z) over the road whose
-- traffic it holds; `axis` "ns" or "ew" says which traffic that is (CityLife changes its colour)
local RED_LENS, GREEN_LENS = Color3.fromRGB(255, 50, 40), Color3.fromRGB(60, 255, 130)
local function trafficSignal(pos: Vector3, out: Vector3, green: boolean, axis: string, node: string, parent: Instance)
	local m = model(uid("Signal"), parent)
	local turn = if out.Z < -0.5 then 0 elseif out.Z > 0.5 then 180 elseif out.X > 0.5 then -90 else 90
	local pole = role(deco({ Name = "Pole", Size = V(0.55, 17, 0.55), Position = pos + V(0, 8.5, 0), Color = DARK, Material = METAL }, m), if green then "traffic_signal_green" else "traffic_signal_red", turn)
	local along = math.abs(out.X) > 0.5
	covered(deco({ Name = "Arm", Size = if along then V(9, 0.35, 0.35) else V(0.35, 0.35, 9), Position = pos + V(0, 16.6, 0) + out * 4.5, Color = DARK, Material = METAL }, m))
	local lens = covered(deco({ Name = "Lens", Size = if along then V(0.75, 0.75, 1.25) else V(1.25, 0.75, 0.75), Position = pos + V(0, if green then 13.55 else 15.65, 0) + out * 8.2, Color = if green then GREEN_LENS else RED_LENS, Material = Enum.Material.Neon }, m))
	covered(deco({ Name = "Head", Size = if along then V(1.2, 4.2, 1) else V(1, 4.2, 1.2), Position = pos + V(0, 14.6, 0) + out * 8.2, Color = DARK, Material = METAL }, m))
	m:SetAttribute("SignalAxis", axis)
	m:SetAttribute("Node", node)
	table.insert(Map.signals, { model = m, pole = pole, lens = lens, axis = axis, node = node, base = pos, out = out, green = green })
end
-- (CityLife: a signal turns; its lens moves and changes colour, and the kit's lenses with it)
function Map.setSignal(s: any, green: boolean)
	if s.green == green then
		return
	end
	s.green = green
	pcall(function()
		s.pole:SetAttribute("WorldRole", if green then "traffic_signal_green" else "traffic_signal_red")
		s.lens.Color = if green then GREEN_LENS else RED_LENS
		s.lens.Position = s.base + V(0, if green then 13.55 else 15.65, 0) + s.out * 8.2
		local top = s.pole:FindFirstChild("traffic_signal__top")
		local bottom = s.pole:FindFirstChild("traffic_signal__bottom")
		local unlit, unlitMat = Color3.fromRGB(46, 34, 34), Enum.Material.SmoothPlastic
		if top and top:IsA("BasePart") then
			top.Color = if green then unlit else RED_LENS
			top.Material = if green then unlitMat else Enum.Material.Neon
		end
		if bottom and bottom:IsA("BasePart") then
			bottom.Color = if green then GREEN_LENS else unlit
			bottom.Material = if green then Enum.Material.Neon else unlitMat
		end
	end)
end

-- a bus shelter on a block's -X side (open to the road), and maybe its bus at the kerb
local function busStop(at: Vector3, withBus: boolean, parent: Instance)
	local m = model(uid("BusStop"), parent)
	role(deco({ Name = "Roof", Size = V(4.6, 0.5, 12), Position = at + V(0, 7.4, 0), Color = Color3.fromRGB(70, 76, 86), Material = METAL, CastShadow = true }, m), "bus_shelter", 90)
	covered(deco({ Name = "Back", Size = V(0.2, 7.2, 11.6), Position = at + V(1.98, 3.6, 0), Color = Color3.fromRGB(150, 180, 200), Material = Enum.Material.Glass, Transparency = 0.45 }, m))
	for _, z in { -5.7, 5.7 } do
		covered(deco({ Name = "Post", Size = V(0.35, 7.2, 0.35), Position = at + V(-2.0, 3.6, z), Color = Color3.fromRGB(70, 76, 86), Material = METAL }, m))
	end
	covered(deco({ Name = "Seat", Size = V(1.2, 0.35, 7), Position = at + V(1.3, 1.6, 0), Color = Color3.fromRGB(120, 86, 56), Material = Enum.Material.Wood }, m))
	covered(deco({ Name = "SignPost", Size = V(0.3, 9, 0.3), Position = at + V(-2.0, 4.5, 7.4), Color = Color3.fromRGB(70, 76, 86), Material = METAL }, m))
	covered(deco({ Name = "SignPlate", Size = V(0.15, 1.6, 1.6), Position = at + V(-2.0, 8.6, 7.4), Color = Color3.fromRGB(40, 120, 220) }, m))
	table.insert(Map.shelters, at + V(0.5, 0.1, 0))
	table.insert(Map.seats, { at = at + V(1.3, 0, 0), y = 1.78, bus = true })
	if withBus then
		local b = model(uid("Bus"), parent)
		local c = at + V(-10.9, 0, 0)
		c = V(c.X, 0, c.Z)
		role(part({ Name = "Body", Size = V(7, 6.6, 30), Position = c + V(0, 4.7, 0), Color = Color3.fromRGB(40, 150, 110), Material = Enum.Material.SmoothPlastic, CastShadow = true }, b), "bus")
		covered(deco({ Name = "Windows", Size = V(7.1, 2.4, 25), Position = c + V(0, 6.0, 1), Color = Color3.fromRGB(34, 44, 58), Material = Enum.Material.Glass }, b))
		covered(deco({ Name = "Windshield", Size = V(6.4, 3.4, 0.2), Position = c + V(0, 5.6, -15.05), Color = Color3.fromRGB(34, 44, 58), Material = Enum.Material.Glass }, b))
		covered(deco({ Name = "Destination", Size = V(5, 0.8, 0.1), Position = c + V(0, 7.6, -15.06), Color = Color3.fromRGB(255, 170, 40), Material = Enum.Material.Neon }, b))
		for _, x in { -3.1, 3.1 } do
			for _, z in { -9.5, 9.5 } do
				role(deco({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(1.2, 3.2, 3.2), Position = c + V(x, 1.6, z), Color = Color3.fromRGB(20, 20, 22) }, b), "wheel")
			end
		end
	end
end

local function hydrant(at: Vector3, parent: Instance)
	role(deco({ Name = "Hydrant", Size = V(0.9, 2.2, 0.9), Position = at + V(0, 1.1, 0), Color = Color3.fromRGB(200, 40, 34), CastShadow = true }, parent), "hydrant")
	covered(deco({ Name = "HydrantCap", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = at + V(0, 2.25, 0), Color = Color3.fromRGB(200, 40, 34) }, parent))
end

local function bin(at: Vector3, parent: Instance)
	role(deco({ Name = "Bin", Size = V(1.5, 2.5, 1.5), Position = at + V(0, 1.25, 0), Color = Color3.fromRGB(46, 84, 64), Material = METAL, CastShadow = true }, parent), "trash_bin")
	covered(deco({ Name = "BinLid", Size = V(1.7, 0.3, 1.7), Position = at + V(0, 2.6, 0), Color = Color3.fromRGB(36, 64, 50), Material = METAL }, parent))
end

-- a vending machine with its back to a wall; `turn` faces it (0: its front looks down -Z)
local function vending(at: Vector3, turn: number, tint: Color3, parent: Instance)
	local m = model(uid("Vending"), parent)
	table.insert(Map.vendings, { at = at, dir = CFrame.Angles(0, math.rad(turn), 0).LookVector })
	role(part({ Name = "Body", Size = V(3.2, 6.2, 2.4), CFrame = CFrame.new(at + V(0, 3.1, 0)) * CFrame.Angles(0, math.rad(turn), 0), Color = tint, Material = Enum.Material.SmoothPlastic, CastShadow = true }, m), "vending_machine")
	covered(deco({ Name = "Panel", Size = V(2.2, 3.8, 0.15), CFrame = CFrame.new(at + V(0, 3.9, 0)) * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(-0.3, 0, -1.2), Color = Color3.fromRGB(220, 240, 255), Material = Enum.Material.Neon }, m))
end

local function planter(at: Vector3, solid: boolean, parent: Instance)
	local box = { Name = "Planter", Size = V(5, 2, 5), Position = at + V(0, 1, 0), Color = Color3.fromRGB(150, 146, 138), Material = Enum.Material.Concrete, CastShadow = true }
	role(if solid then part(box, parent) else deco(box, parent), "planter")
	role(deco({ Name = "Shrub", Shape = Enum.PartType.Ball, Size = V(4.4, 4.4, 4.4), Position = at + V(0, 3.4, 0), Color = Color3.fromRGB(64, 116, 58), Material = Enum.Material.Grass, CastShadow = true }, parent), "shrub")
end

local function cone(at: Vector3, parent: Instance)
	role(deco({ Name = "Cone", Size = V(1.1, 1.7, 1.1), Position = at + V(0, 0.85, 0), Color = Color3.fromRGB(250, 120, 30), CastShadow = true }, parent), "traffic_cone")
end

local function bench(at: Vector3, alongX: boolean, parent: Instance)
	table.insert(Map.seats, { at = at, alongX = alongX })
	role(part({ Name = "Bench", Size = if alongX then V(10, 1.6, 3) else V(3, 1.6, 10), Position = at + V(0, 0.8, 0), Color = Color3.fromRGB(110, 80, 56), Material = Enum.Material.Wood }, parent), "bench_park", if alongX then 0 else 90)
end

-- the posts of a queue line, a belt between each two
local function cordon(from: Vector3, to: Vector3, n: number, parent: Instance)
	local prev = nil
	for k = 0, n - 1 do
		local at = from:Lerp(to, k / (n - 1))
		role(deco({ Name = "CordonPost", Size = V(0.45, 3.2, 0.45), Position = at + V(0, 1.6, 0), Color = Color3.fromRGB(196, 198, 204), Material = METAL }, parent), "cordon_post")
		if prev then
			local mid = (prev + at) / 2
			local len = (at - prev).Magnitude
			role(deco({ Name = "CordonBelt", Size = V(0.12, 0.3, len - 0.4), CFrame = CFrame.new(mid + V(0, 2.7, 0)) * CFrame.Angles(0, math.atan2(-(at - prev).X, -(at - prev).Z), 0), Color = Color3.fromRGB(180, 30, 40), Material = Enum.Material.Fabric }, parent), "cordon_belt")
		end
		prev = at
	end
end

-- a banner on a pole (the guilds' colours, the market's strings of flags)
local function banner(at: Vector3, height: number, color: Color3, facing: string, parent: Instance)
	role(deco({ Name = "BannerPole", Shape = Enum.PartType.Cylinder, Size = V(height, 1.2, 1.2), CFrame = CFrame.new(at + V(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(52, 48, 50), Material = METAL }, parent), "banner_pole")
	local F = FACES[facing]
	local ns = facing == "n" or facing == "s"
	role(deco({ Name = "Banner", Size = if ns then V(6, 13, 0.3) else V(0.3, 13, 6), Position = at + F.dir * 0.72 + V(0, height - 8, 0), Color = color, Material = Enum.Material.Fabric }, parent), "banner_cloth", F.turn)
end

-- a shipping container (stacked: `level` 0, 1, 2), in the paints they really have
local function container(at: Vector3, yaw: number, level: number, parent: Instance, stacked: boolean?)
	local PAINT = { Color3.fromRGB(150, 62, 48), Color3.fromRGB(44, 98, 118), Color3.fromRGB(186, 128, 50), Color3.fromRGB(58, 84, 124), Color3.fromRGB(66, 112, 84) } -- art: rust red, sea blue, ochre, navy, green
	local cf = CFrame.new(at + V(0, 4.25 + level * 8.5, 0)) * CFrame.Angles(0, yaw, 0)
	local paint = PAINT[rng:NextInteger(1, #PAINT)]
	role(part({ Name = "Container", Size = V(8, 8.5, 20), CFrame = cf, Color = paint, Material = METAL }, parent), "shipping_container")
	-- (till the kit draws it: a frame at each end, and three broad ribs where people walk past it)
	for i, r in { { 9.75, 0.6, 0.55 }, { -9.75, 0.6, 0.55 }, { -5.2, 1.7, 0.8 }, { 0, 1.7, 0.8 }, { 5.2, 1.7, 0.8 } } do
		local frame = i < 3
		if stacked and not frame then
			break
		end
		covered(deco({ Name = "ContainerRib", Size = V(if frame then 8.3 else 8.2, if frame then 8.56 else 7.7, r[2]), CFrame = cf * CFrame.new(0, 0, r[1]), Color = paint:Lerp(Color3.new(0, 0, 0), 1 - r[3]), Material = METAL }, parent))
	end
end

-- a crane: a mast and a jib (a quay crane's jib reaches out over the water along `out`)
local function crane(at: Vector3, height: number, jib: number, out: Vector3, parent: Instance, color: Color3?)
	local m = model(uid("Crane"), parent)
	local c = color or Color3.fromRGB(230, 180, 40)
	role(deco({ Name = "CraneMast", Size = V(3, height, 3), Position = at + V(0, height / 2, 0), Color = c, Material = METAL }, m), "crane_mast")
	local alongX = math.abs(out.X) > 0.5
	local turn = if alongX then (if out.X > 0 then 0 else 180) else (if out.Z > 0 then -90 else 90)
	role(deco({ Name = "CraneJib", Size = if alongX then V(jib, 3, 3) else V(3, 3, jib), Position = at + out * (jib * 0.3) + V(0, height, 0), Color = c, Material = METAL }, m), "crane_jib", turn)
	return m
end

local VENDING = { Color3.fromRGB(200, 40, 46), Color3.fromRGB(40, 110, 200), Color3.fromRGB(230, 230, 226), Color3.fromRGB(240, 150, 30) }

-- ── the blocks ─────────────────────────────────────────────────────────────────
-- each fills its block (inside the sidewalk) and may name a Gate site
local INNER = BLOCK - 2 * Map.SIDEWALK - 6 -- 90: what's inside the sidewalk
local BUILD = {} :: { [string]: (Model, Vector3, any) -> () }

local function heights(lo: number, hi: number): number
	return rng:NextInteger(lo, hi)
end

-- four buildings with alleys between them (offices, shops, flats over shops)
function BUILD.office(m,center,c)
    require(script.Parent.CityBlocks).court(m,center,c,building,deco,heights)
end

function BUILD.shops(m, center, c)
    -- Coloured lintels mark the pedestrian cut.
    local colors={Color3.fromRGB(105,208,190),Color3.fromRGB(235,162,94),Color3.fromRGB(160,172,221)}
    local ink=Color3.fromRGB(26,35,51)
    for k=-1,1,2 do
        local z=k*43
        local tone=colors[(c.i+c.j+k)%3+1]
        for side=-1,1,2 do
            deco({Name="ArcadeColumn",Size=V(.45,15,.55),Position=center+V(side*5,8,z),Color=ink},m)
        end
        local plate=deco({Name="Arcade",Size=V(11,3,.6),Position=center+V(0,15,z),Color=ink},m)
        plate.Color=tone
        deco({Name="Underlight",Size=V(10,.18,.72),Position=center+V(0,13.4,z),Color=tone},m)
    end
	-- Recess the shop fronts so the crossroads is wide enough for a party.
    -- The canopies face the interior lane and stop before the exterior pavement.
    local tint=colors[1+(c.i+c.j)%3]
    for sx=-1,1,2 do
        for sz=-1,1,2 do
            local h=heights(24,48)
            local p=center+V(28*sx,0,26*sz)
            local shop=building(m,p,34,38,h,{look="shops",front=if sz<0 then "n" else "s"})
            deco({Name="Showroom",Size=V(.3,8,32),Position=center+V(sx*10.5,5,sz*26),Color=ink,Material=Enum.Material.Glass},shop)
            deco({Name="Folded awning",Size=V(6,.45,34),CFrame=CFrame.new(center+V(sx*8,10,sz*26))*CFrame.Angles(0,0,sx*.18),Color=tint,Material=Enum.Material.Fabric},shop)
            deco({Name="Shop light",Size=V(.24,.32,33),Position=center+V(sx*5,9.45,sz*26),Color=Color3.fromRGB(255,217,142),Material=Enum.Material.Neon},shop)
            for k=-1,1 do
                deco({Name="Display frame",Size=V(.5,8,.38),Position=center+V(sx*10.27,5,sz*26+k*10),Color=tint},shop)
            end
        end
    end
    for _,z in {-29,29} do
        deco({Name="Gallery skylight",Size=V(23,.5,28),Position=center+V(0,16,z),Color=tint,Material=Enum.Material.Glass,Transparency=.55},m)
    end
	vending(center + V(-38, 0.6, -46.3), 0, VENDING[(c.i * 2 + c.j) % #VENDING + 1], m)
	vending(center + V(38, 0.6, 46.3), 180, VENDING[(c.i + c.j * 3) % #VENDING + 1], m)
end

function BUILD.tower(m, center, c)
	if hash(c.i, c.j, 2) < 0.55 then
		-- one tower on its block, glass, with planters at its feet
		local h = heights(150, if c.district.id == "downtown" then 250 else 170)
		local accent=if c.j%2==0 then Color3.fromRGB(195,114,78) else Color3.fromRGB(100,160,169)
        for k=-1,1,2 do
            for _,x in {-29,-25,25,29} do
                deco({Name="FacadeFin",Position=center+V(x,h*.5,k*34),Size=V(1.2,h,1.7),Color=accent,Material=Enum.Material.Metal},m)
            end

        end
        building(m, center, 66, 66, h, { style = "glass", front = if c.j % 2 == 0 then "n" else "s", floor = 12 })
		for _, s in { V(-38, 0, -38), V(38, 0, 38) } do
			planter(center + V(0, 0.6, 0) + s, false, m)
		end
	else
		-- Two towers with a through lane.
        require(script.Parent.CityBlocks).street(m,center,c,deco,false)
		for side = -1, 1, 2 do
			local h = heights(90, 170)
			building(m, center + V(side * 27, 0, 0), 36, INNER - 4, h, { style = if rng:NextNumber() < 0.7 then "glass" else nil, look = "office", front = if side < 0 then "w" else "e", hide = { [if side < 0 then "e" else "w"] = true }, floor = 12 })
		end
	end
end

-- Korean apartment slabs: two long blocks, blank end walls with their numbers, a courtyard
function BUILD.apartments(m, center, c, tall: boolean?)
    -- An open-front studio between the apartment blocks. The door faces the east lane.
    if not Map.home then
        local base=center+V(0,.65,0)
        Map.home=base+V(2,3,0)
        local wood=Color3.fromRGB(150,94,63)
        local slate=Color3.fromRGB(34,52,68)
        local linen=Color3.fromRGB(234,222,194)
        local jade=Color3.fromRGB(48,132,124)
        local warm=Color3.fromRGB(253,203,142)
        local oak=Color3.fromRGB(91,62,54)
        -- The shared courtyard. (Homes are server/HunterLive/PlaceRooms', guild houses Residences'.)
        local entry=model("Hillside • garden court",m)
        local function street(n,x,y,z,w,h,d,col,mat)
            return deco({Name=n,Size=V(w,h,d),Position=base+V(x,y,z),Color=col,Material=mat or Enum.Material.Metal},entry)
        end
        street("Pavers",5,.05,0,32,.12,17,linen,Enum.Material.Pavement)
        for _,s in {-1,1} do
            street("Arcade",0,10,s*7,32,1,4,slate)
            street("Cove",0,9.44,s*6,31,.14,.18,warm,Enum.Material.Neon)
            for j=-1,1 do
                local x=j*13
                street("Oak column",x,5,s*7,.9,10,.9,oak,Enum.Material.Wood)
                street("Foot",x,.6,s*7,1.5,1.2,1.5,slate)
                street("Capital",x,9,s*7,1.6,1,1.6,wood)
                street("Garden bed",x+3.6,.65,s*7,5,1.3,3,wood,Enum.Material.WoodPlanks)
                for k=-1,1 do
                    street("Boxwood",x+3.6+k*1.4,1.7,s*7,2.4,2+.5*k,2.3,Color3.fromRGB(44,112+k*14,83),Enum.Material.Grass).Shape=Enum.PartType.Ball
                end
            end
        end
        for j=-6,6 do street("Skylight rib",j*2,11.75,0,.38,.35,13,wood,Enum.Material.Wood) end
        -- (the ribs lie on two beams over the arcades, above the corner shop's name)
        for _,s in {-1,1} do street("Skylight beam",0,11.05,s*6.4,26,1.1,.4,wood,Enum.Material.Wood) end
        for j=-2,2 do
            street("Pendant",j*4,10,0,.12,3.3,.12,slate)
            street("Opal",j*4,7.8,0,1.35,1.35,1.35,warm,Enum.Material.Neon).Shape=Enum.PartType.Ball
        end
        local door=street("Concierge",1,1.4,-4,5,2.8,1.6,jade)
        street("Counter",1,2.86,-4,5.3,.2,2,oak)
        local prompt=Instance.new("ProximityPrompt",door)
        prompt.Name="CourtEntrance"
        prompt.ActionText="Homes & guild halls"
        prompt.ObjectText="Garden Court"
        prompt.RequiresLineOfSight=false
        prompt.MaxActivationDistance=12
    end
    -- (the corner shop, west in the court: a place players own like those on the lanes, with one block to
    -- walk round and one door for everybody. Each client draws whose it is: client/PlaceSets)
    if Map.home and (center+V(2,3.65,0)-Map.home).Magnitude<1 and not Map.lots.corner_shop then
        local PlaceLook=require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("PlaceLook"))
        local w,d=PlaceLook.sizeOf("corner_shop")
        local at=CFrame.new(center+V(-31,.6,-2))*CFrame.Angles(0,math.pi/2,0)
        local lot=model("Lot_corner_shop",m)
        lot.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
        lot:SetAttribute("Place","corner_shop")
        local mass,door=PlaceLook.solid(lot,at,"corner_shop")
        Map.lots.corner_shop={at=at,mass=mass,door=door}
        table.insert(Map.buildings,{center=V(at.X,center.Y,at.Z),w=d,d=w,h=PlaceLook.SOLID,model=lot,repairable=false})
    end
    -- The starter parcel retains its exact street, entry and home template.
    if (center-Map.home).Magnitude>20 then
        require(script.Parent.CityBlocks).residential(m,center,c,tall,building,part,deco,tree,bench,heights)
        if hash(c.i,c.j,5)<.35 then
            addSite("courtyard_"..c.key,"residential",center+V(0,.6,0),"an apartment courtyard in "..c.district.name)
        end
        return
    end
 local lo, hi = if tall then 110 else 60, if tall then 170 else 110
	for side = -1, 1, 2 do
		local h = heights(lo, hi)
		local at = center + V(0, 0, side * 24)
		local _, mass = building(m, at, 84, 28, h, { look = "apartment", front = if side < 0 then "n" else "s", hide = { e = true, w = true }, ends = true, color = ({Color3.fromRGB(200,218,224),Color3.fromRGB(213,176,154),Color3.fromRGB(177,196,178),Color3.fromRGB(221,211,184)})[1+(c.i*7+c.j*3+side)%4] })

	end
	-- the courtyard between: trees and benches
	for _, x in { -30, 30 } do
		if x>0 then tree(center + V(x, 0.6, 0), 0.9 + hash(c.i, c.j, x) * 0.4, m) end
	end
	bench(center + V(19, 0.6, 6), true, m)
end

function BUILD.highrise(m, center, c)
	BUILD.apartments(m, center, c, true)
end

-- walk-ups on a little cross of lanes (small streets)
function BUILD.lowrise(m, center, c)
	local w = 36
	for b = 1, 4 do
		local east = b % 2 == 0
		local south = b > 2
		local at = center + V(if east then 27 else -27, 0, if south then 27 else -27)
		local h = heights(20, 36)
		local face = if south then 1 else -1
		local tone = ({Color3.fromRGB(57,139,145),Color3.fromRGB(184,87,58),Color3.fromRGB(96,101,167),Color3.fromRGB(204,147,72)})[(b+c.i+c.j)%4+1]
		shopFascia("ShopFront", at + V(0, 0, face * 18), if south then "s" else "n", 24, CityDetail.shopName(c.district.id, c.i, c.j, b), tone, m)
		building(m, at, w, w, h, { look = if (b + c.i) % 2 == 0 then "brick" else "apartment", front = if south then "s" else "n", sign = false, fascia = true, awning = tone })
	end
	-- the lanes
	local lane = Color3.fromRGB(122, 120, 116)
	deco({ Name = "Lane", Size = V(INNER, 0.1, 12), Position = center + V(0, 0.64, 0), Color = lane, Material = Enum.Material.Concrete }, m)
	deco({ Name = "Lane", Size = V(12, 0.1, INNER), Position = center + V(0, 0.64, 0), Color = lane, Material = Enum.Material.Concrete }, m)
	c.lanes = true
	if hash(c.i, c.j, 6) < 0.3 then
		vending(center + V(-16, 0.6, -7.5), 180, VENDING[(c.i + c.j) % #VENDING + 1], m)
	end
end

function BUILD.warehouse(m, center, c)
    require(script.Parent.CityBlocks).street(m,center,c,deco,false)
    for side=-1,1,2 do
        local h=heights(23,32)
        local shed=building(m,center+V(side*28,0,side*10),34,68,h,{look="warehouse",front=if side<0 then "w" else "e"})
        for j=-1,1 do
            local z=side*10+j*21
            deco({Name="Rolling shutter",Size=V(.35,12,15),Position=center+V(side*10.8,6.6,z),Color=Color3.fromRGB(53,66,78),Material=Enum.Material.DiamondPlate},shed)
            deco({Name="Loading strip",Size=V(.48,.7,15),Position=center+V(side*10.55,13,z),Color=Color3.fromRGB(228,164,65)},shed)
            deco({Name="Sawtooth roof",Size=V(34,1,21),CFrame=CFrame.new(center+V(side*28,h+3,z))*CFrame.Angles(.21,0,0),Color=Color3.fromRGB(68,84,97),Material=Enum.Material.Metal},shed)
            deco({Name="Clerestory",Size=V(33,4.4,.52),Position=center+V(side*28,h+2.8,z-10),Color=Color3.fromRGB(129,174,181),Material=Enum.Material.Glass},shed)
        end
        container(center+V(28*side,.6,-side*35),math.pi*.5,0,m)
    end
    if hash(c.i, c.j, 3) < 0.4 then
		addSite("warehouse_" .. c.key, "industrial", center + V(0, 0.6, 46), "a warehouse row in " .. c.district.name)
	end
end

function BUILD.station(m, center, c)
    require(script.Parent.CityBlocks).station(m,center,c,building,deco,signText)
    local kiosk=part({Name="Route kiosk",Position=center+V(-12,3,-32),Size=V(4,5,.8),Color=Color3.fromRGB(22,42,60)},m)
    signText(kiosk,Enum.NormalId.Front,"TAXI",Color3.new(1,1,1),Color3.fromRGB(25,95,91))
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name="MetroRoutes" prompt.ActionText="Choose a stop" prompt.ObjectText="Taxi and ferry"
    prompt.MaxActivationDistance=10 prompt.RequiresLineOfSight=false prompt.Parent=kiosk
    table.insert(Map.shelters, center + V(0, 0.7, -30))
	addSite("station_" .. c.key, "station", center + V(0, 0.6, -40), "the subway entrance in " .. c.district.name)
	Map.marks["subway_" .. c.district.id] = center + V(0, 4, -24)
    Map.marks.lineNine=Map.marks.lineNine or center+V(0,.7,-41)
end

function BUILD.parking(m, center, c)
	deco({ Name = "Lot", Size = V(BLOCK - 6, 0.1, BLOCK - 6), Position = center + V(0, 0.62, 0), Color = Color3.fromRGB(56, 58, 62), Material = Enum.Material.Asphalt }, m)
    require(script.Parent.CityBlocks).parking(m,center,c,part,deco,car,hash)
	addSite("parking_" .. c.key, "parking", center + V(0, 0.6, 0), "the parking lot in " .. c.district.name)
end

function BUILD.construction(m, center, c)
	for x = -1, 1 do
		role(deco({ Name = "Scaffold", Size = V(1, 50, 1), Position = center + V(x * 20, 25.6, 20), Color = Color3.fromRGB(200, 160, 40), Material = METAL }, m), "scaffold_pole")
	end
	crane(center + V(-30, 0.6, 30), 90, 70, V(1, 0, 0), m)
	part({ Name = "Pit", Size = V(60, 1, 40), Position = center + V(0, 0.7, -10), Color = Color3.fromRGB(120, 96, 70), Material = Enum.Material.Ground }, m)
	for k = -2, 2 do
		role(deco({ Name = "Barrier", Size = V(10, 3, 0.5), Position = center + V(k * 11, 2, -BLOCK / 2 + 4), Color = if k % 2 == 0 then Color3.fromRGB(240, 140, 30) else Color3.fromRGB(240, 240, 240) }, m), "barrier_panel")
		cone(center + V(k * 11, 0.6, -(BLOCK / 2 - 1.4)), m)
	end
	addSite("construction_" .. c.key, "construction", center + V(0, 1.2, -10), "the construction site in " .. c.district.name)
end

-- a playground: a slide, swings, a sandpit, benches and trees (no one small is ever put in harm's
-- way: the live city has no child NPCs)
-- lots on a lane: the places players own (each client draws whose it is: client/PlaceSets)
function BUILD.lots(m, center, c)
	require(script.Parent.CityBlocks).lots(m, center, c, deco, signText, function(id: string, at: CFrame, mass: BasePart, door: BasePart, w: number, d: number, h: number)
		Map.lots[id] = { at = at, mass = mass, door = door }
		table.insert(Map.buildings, { center = V(at.X, center.Y, at.Z), w = w, d = d, h = h, model = mass.Parent, repairable = false })
	end)
end

function BUILD.playground(m, center, c)
	part({ Name = "Grass", Size = V(INNER + 6, 0.1, INNER + 6), Position = center + V(0, 0.65, 0), Color = Color3.fromRGB(78, 132, 70), Material = Enum.Material.Grass, CanCollide = false }, m)
	local soft = Color3.fromRGB(196, 110, 80)
	-- the slide
	part({ Name = "SlideDeck", Size = V(6, 0.6, 6), Position = center + V(-24, 6.6, -32), Color = Color3.fromRGB(60, 140, 220) }, m)
	for _, s in { V(-2.6, 0, -2.6), V(2.6, 0, -2.6), V(-2.6, 0, 2.6), V(2.6, 0, 2.6) } do
		deco({ Name = "SlidePost", Size = V(0.6, 6.4, 0.6), Position = center + V(-24, 3.6, -32) + s, Color = Color3.fromRGB(240, 200, 60), Material = METAL }, m)
	end
	part({ Name = "Slide", Size = V(3.4, 0.4, 14), CFrame = CFrame.new(center + V(-24, 3.8, -22)) * CFrame.Angles(math.rad(-26), 0, 0), Color = Color3.fromRGB(240, 70, 60) }, m)
	-- the swings
	for _, sx in { -1, 1 } do
		deco({ Name = "SwingLeg", Size = V(0.5, 9, 0.5), Position = center + V(18 + sx * 7, 5.1, 14), Color = Color3.fromRGB(70, 140, 200), Material = METAL }, m)
	end
	deco({ Name = "SwingBar", Size = V(15, 0.5, 0.5), Position = center + V(18, 9.6, 14), Color = Color3.fromRGB(70, 140, 200), Material = METAL }, m)
	for _, sx in { -3, 3 } do
		deco({ Name = "SwingSeat", Size = V(2.4, 0.3, 1.2), Position = center + V(18 + sx, 3, 14), Color = soft }, m)
		deco({ Name = "SwingChain", Size = V(0.12, 6.4, 0.12), Position = center + V(18 + sx, 6.3, 14), Color = Color3.fromRGB(150, 150, 154), Material = METAL }, m)
	end
	-- the sandpit
	part({ Name = "Sandpit", Size = V(16, 0.8, 16), Position = center + V(20, 1, -18), Color = Color3.fromRGB(226, 206, 150), Material = Enum.Material.Sand }, m)
	bench(center + V(-24, 0.6, 22), true, m)
	bench(center + V(24, 0.6, 30), true, m)
	for _, t in { V(-36, 0, 36), V(36, 0, -36), V(-36, 0, -36), V(36, 0, 36) } do
		tree(center + V(0, 0.6, 0) + t, 1.1, m)
	end
	c.center = true
	addSite("playground_" .. c.key, "park", center + V(0, 0.6, 0), "the playground in " .. c.district.name)
end

-- the Hunter Association's headquarters: a glass tower on the plaza, its queue and its patrol car
function BUILD.hq(m, center, c)
	local hq = model("AssociationHQ", m)
	persistent(hq)
	local w, d, h = INNER, INNER * 0.72, 190
	local at = center + V(0, 0, 6)
	local b = building(hq, at, w, d, h, { style = "glass", front = "n", floor = 12, name = "HQTower" })
	local face = at.Z - d / 2
	local plate = role(deco({ Name = "AssocSign", Size = V(48, 7, 0.4), Position = V(at.X, 16, face - 2.1), Color = Color3.fromRGB(240, 244, 255), Material = Enum.Material.SmoothPlastic }, b), "sign_frame")
	signText(plate, Enum.NormalId.Front, "HUNTER ASSOCIATION", Color3.fromRGB(28, 70, 160), Color3.fromRGB(240, 244, 255))
	-- (a board stands clear of the windows' frames, on a backing that reaches the wall)
	deco({ Name = "SignBack", Size = V(44, 5, 2), Position = V(at.X, 16, face - 0.98), Color = DARK, Material = METAL }, b)
	-- the crown: the Association's blue, lit
	local crown = role(deco({ Name = "Crown", Size = V(w + 0.8, 6, d + 0.8), Position = at + V(0, h + 3.6, 0), Color = Color3.fromRGB(60, 120, 255), Material = Enum.Material.Neon }, b), "tower_crown")
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(80, 140, 255)
	light.Range = 50
	light.Parent = crown
	night(light)
	-- its entrance: the awning is a portico on two columns
	local awning = b:FindFirstChild("Awning")
	if awning and awning:IsA("BasePart") then
		role(awning, "entrance_canopy")
		for side = -1, 1, 2 do
			covered(deco({ Name = "Column", Size = V(0.9, 8.4, 0.9), Position = awning.Position + V(side * 8.4, -4.2, -1.6), Color = Color3.fromRGB(200, 204, 212), Material = METAL }, b))
		end
	end
	local ground = center + V(0, 0.6, 0)
	local front = face - center.Z
	-- the court before the door, and a place for every board on it (server/HunterLive/CityDetail)
	Map.boardSpots = require(script.Parent.CityDetail).forecourt(hq, center, front, -BLOCK / 2, night, signText)
	for side = -1, 1, 2 do
		cordon(ground + V(side * 9.6, 0, front - 4), ground + V(side * 9.6, 0, front - 13), 3, hq)
	end
	car(center + V(30, 0, -(BLOCK / 2 + 3.5)), math.pi / 2, Color3.fromRGB(236, 238, 242), "police", m)
	table.insert(Map.spawns, center + V(0, 3, front - 24))
	Map.marks.hq = at + V(0, h / 2, 0)
	Map.marks.hq_entrance = V(at.X, 0.6, face - 6)
	local _ = c
end

-- a guild's tower: its colour lit at the crown, its crest high on the front, its banners at
-- the door, its name over the entrance
function BUILD.guild(m, center, c)
	local g = c.guild
	local tm = model("GuildTower_" .. g.id, m)
	persistent(tm)
	local side = INNER * 0.7
	local b, mass = building(tm, center, side, side, g.h, { style = "glass", front = "n", floor = 12, name = "Tower", color = GLASS_TINTS[(c.i + c.j) % #GLASS_TINTS + 1] })
	local crown = role(deco({ Name = "Crown", Size = V(side + 1.4, 6, side + 1.4), Position = center + V(0, g.h + 3.6, 0), Color = g.color, Material = Enum.Material.Neon }, b), "tower_crown")
	local light = Instance.new("PointLight")
	light.Color = g.color
	light.Range = 48
	light.Parent = crown
	night(light)
	-- the crest: the guild's own logo (the one its people and its page wear), high on the front and the back
	local logo: any = nil
	pcall(function()
		local game_ = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
		local People = require(game_:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("GuildPeople")) :: any
		local Logo = require(game_:WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
		local own = People.byId[g.id] and People.logo(People.byId[g.id])
		logo = if own then function(on: BasePart, face: Enum.NormalId)
			Logo.on(on, face, own, 420)
		end else nil
	end)
	local crest = role(deco({ Name = "Crest", Size = V(side * 0.5, side * 0.5, 0.4), Position = center + V(0, g.h - side * 0.45, -(side / 2 + 2.1)), Color = Color3.fromRGB(12, 14, 20) }, b), "sign_frame")
	if logo then
		logo(crest, Enum.NormalId.Front)
	else
		signText(crest, Enum.NormalId.Front, g.initial, g.color, nil, Vector2.new(200, 200))
	end
	local back = role(deco({ Name = "Crest", Size = V(side * 0.5, side * 0.5, 0.4), Position = center + V(0, g.h - side * 0.45, side / 2 + 2.1), Color = Color3.fromRGB(12, 14, 20) }, b), "sign_frame", 180)
	if logo then
		logo(back, Enum.NormalId.Back)
	else
		signText(back, Enum.NormalId.Back, g.initial, g.color, nil, Vector2.new(200, 200))
	end
	local plate = role(deco({ Name = "GuildSign", Size = V(32, 5, 0.4), Position = center + V(0, 13, -(side / 2 + 2.1)), Color = Color3.fromRGB(16, 20, 30) }, b), "sign_frame")
	signText(plate, Enum.NormalId.Front, g.name .. " GUILD", g.color)
	for s = -1, 1, 2 do
		deco({ Name = "SignBack", Size = V(side * 0.4, side * 0.4, 2), Position = center + V(0, g.h - side * 0.45, s * (side / 2 + 0.98)), Color = DARK, Material = METAL }, b)
	end
	deco({ Name = "SignBack", Size = V(29, 3.4, 2), Position = center + V(0, 13, -(side / 2 + 0.98)), Color = DARK, Material = METAL }, b)
	local ground = center + V(0, 0.6, 0)
	for s = -1, 1, 2 do
		-- (clear of the name over the door)
		banner(ground + V(s * 20.5, 0, -(side / 2 + 6)), 24, g.color, "n", tm)
		banner(ground + V(s * (side / 2 + 6), 0, 0), 24, g.color, if s < 0 then "w" else "e", tm)
		planter(ground + V(s * 26, 0, -(side / 2 + 10)), false, tm)
	end
	Map.marks["guild_" .. g.id] = center + V(0, g.h, 0)
	addSite("guild_" .. g.id, "plaza", center + V(0, 0.6, -(side / 2 + 14)), "the forecourt of the " .. string.lower(g.name) .. " guild tower")
	local _ = mass
end

-- ── the places that are more than one block ─────────────────────────────────────
local GROUP_BUILD = {} :: { [string]: (Model, any) -> () }

-- the plaza: the fountain, the news screen, benches and planters; players spawn by the HQ
function GROUP_BUILD.plaza(m, g)
	local c = g.center
	local ground = c + V(0, 0.6, 0)
	part({ Name = "Paving", Size = V(g.w - 4, 0.1, g.d - 4), Position = c + V(0, 0.65, 0), Color = Color3.fromRGB(190, 182, 168), Material = Enum.Material.Pavement, CanCollide = false }, m)
	-- the fountain in the middle (a bigger one than a block could hold)
	table.insert(Map.obstacles, { pos = c, r = 19 })
	role(part({ Name = "Fountain", Shape = Enum.PartType.Cylinder, Size = V(2, 34, 34), CFrame = CFrame.new(c + V(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(170, 170, 176), Material = Enum.Material.Marble }, m), "fountain")
	deco({ Name = "Water", Shape = Enum.PartType.Cylinder, Size = V(0.4, 30, 30), CFrame = CFrame.new(c + V(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 150, 200), Material = Enum.Material.Glass, Transparency = 0.3 }, m)
	-- the news screen: a big billboard on the plaza's north side, facing the HQ
	local sz = c.Z - g.d / 2 + 30
	role(part({ Name = "ScreenFrame", Size = V(66, 38, 2), Position = V(c.X, 34, sz), Color = Color3.fromRGB(20, 22, 26), Material = METAL }, m), "screen_frame")
	for side = -1, 1, 2 do
		role(part({ Name = "ScreenPost", Size = V(3, 16, 3), Position = V(c.X + side * 22, 8.6, sz), Color = Color3.fromRGB(30, 32, 36), Material = METAL }, m), "screen_post")
	end
	local screen = deco({ Name = "Screen", Size = V(64, 36, 0.2), Position = V(c.X, 34, sz + 1.1), Color = Color3.fromRGB(10, 14, 22), Material = Enum.Material.Neon }, m)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(840, 480)
	gui.LightInfluence = 0
	gui.Parent = screen
	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, 0, 0, 90)
	head.BackgroundColor3 = Color3.fromRGB(28, 70, 160)
	head.Text = "HUNTER NEWS · LIVE"
	head.TextColor3 = Color3.new(1, 1, 1)
	head.Font = Enum.Font.GothamBlack
	head.TextScaled = true
	head.Parent = gui
	local body = Instance.new("TextLabel")
	body.Name = "Headlines"
	body.Position = UDim2.fromOffset(20, 100)
	body.Size = UDim2.new(1, -40, 1, -110)
	body.BackgroundTransparency = 1
	body.TextColor3 = Color3.fromRGB(230, 236, 255)
	body.Font = Enum.Font.GothamMedium
	body.TextScaled = true
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Text = "No incidents reported."
	body.Parent = gui
	Map.screen = body
	Map.marks.news_screen = V(c.X, 34, sz + 1.1)
	-- benches round the fountain, planters along the sides, trees in the corners
	-- (off the lines people walk: the paths cross the plaza at x = 0, +-52, +-96... from the blocks)
	for _, s in { V(-28, 0, -30), V(28, 0, -30), V(-28, 0, 30), V(28, 0, 30) } do
		bench(ground + s, true, m)
	end
	for _, x in { -120, -72, 72, 120 } do
		for _, z in { -40, 40 } do
			planter(ground + V(x, 0, z), true, m)
		end
	end
	-- gardens in the square's outer thirds, each inside its own lawn: between the lines people walk
	-- (the blocks' middles and their rings), and clear of the Gate that opens by the west steps
	local BLOOM = { Color3.fromRGB(236, 128, 146), Color3.fromRGB(248, 210, 108), Color3.fromRGB(150, 170, 236), Color3.fromRGB(244, 246, 240) }
	local n = 0
	for _, bx in { -PITCH, 0, PITCH } do
		for _, bz in { -PITCH / 2, PITCH / 2 } do
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local x, z = bx + sx * 26, bz + sz * 26
					local taken = math.abs(x) < 60 and (z < 0 or math.abs(z) < 60) or (V(x, 0, z) - V(-120, 0, 30)).Magnitude < 40
					if not taken then
						n += 1
						local at = ground + V(x, 0, z)
						part({ Name = "GardenKerb", Size = V(38, 0.9, 38), Position = at + V(0, 0.25, 0), Color = Color3.fromRGB(150, 148, 142), Material = Enum.Material.Slate }, m)
						part({ Name = "GardenLawn", Size = V(36, 0.6, 36), Position = at + V(0, 0.5, 0), Color = Color3.fromRGB(88, 144, 78), Material = Enum.Material.Grass }, m)
						deco({ Name = "GardenBed", Size = V(20, 1.2, 20), CFrame = CFrame.new(at + V(0, 1.1, 0)) * CFrame.Angles(0, math.pi / 4, 0), Color = BLOOM[n % #BLOOM + 1], Material = Enum.Material.LeafyGrass }, m)
						deco({ Name = "GardenHedge", Size = V(13, 2.4, 13), CFrame = CFrame.new(at + V(0, 1.6, 0)) * CFrame.Angles(0, math.pi / 4, 0), Color = Color3.fromRGB(60, 112, 66), Material = Enum.Material.LeafyGrass }, m)
						tree(at + V(0, 0.8, 0), 1.7, m)
						if n % 2 == 0 then
							streetLamp(at + V(sx * -21, 0, sz * -15), if sx > 0 then math.pi / 2 else -math.pi / 2, m, 13)
						end
					end
				end
			end
		end
	end
	-- broad bands of darker stone from the fountain to the square's four sides
	for _, w in { { V(g.w - 40, 0.08, 9), V(0, 0, 0) }, { V(9, 0.08, g.d - 20), V(0, 0, 0) } } do
		deco({ Name = "PlazaBand", Size = w[1], Position = c + V(0, 0.67, 0) + w[2], Color = Color3.fromRGB(132, 128, 122), Material = Enum.Material.Slate }, m)
	end
	for k, d in { 78, 58 } do
		deco({ Name = "PlazaRing", Shape = Enum.PartType.Cylinder, Size = V(0.1, d, d), CFrame = CFrame.new(c + V(0, 0.71 + k * 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = if k == 1 then Color3.fromRGB(132, 128, 122) else Color3.fromRGB(204, 196, 182), Material = Enum.Material.Slate }, m)
	end
	addSite("plaza", "plaza", c + V(0, 0.6, -50), "the central plaza")
	addSite("plaza_west", "plaza", c + V(-120, 0.6, 30), "the plaza's west steps")
	Map.marks.plaza = c + V(0, 0.6, 0)
	table.insert(Map.spawns, c + V(-30, 3, 60))
	table.insert(Map.spawns, c + V(30, 3, 60))
end

-- the container yard on the river: stacks, gantry cranes, quay cranes over the water
function GROUP_BUILD.yard(m, g)
	part({ Name = "YardPaving", Size = V(g.w - 4, 0.1, g.d - 4), Position = g.center + V(0, 0.65, 0), Color = Color3.fromRGB(120, 118, 112), Material = Enum.Material.Concrete, CanCollide = false }, m)
	for i = g.i0, g.i1 do
		for j = g.j0, g.j1 do
			local c = Map.blockCenter(i, j) + V(0, 0.6, 0)
			-- two rows of stacks per block (inside the walking line)
			for row = -1, 1, 2 do
				for col = -1, 1 do
					local h = math.floor(hash(i * 3 + col, j * 3 + row, 9) * 3)
					for level = 0, h do
						container(c + V(col * 13, 0, row * 22), 0, level, m, true)
					end
				end
			end
		end
	end
	-- the gantry cranes over the stacks
	for _, i in { g.i0 + 1, g.i1 - 1 } do
		local c = Map.blockCenter(i, g.j0 + 1)
		crane(c + V(-40, 0.6, 0), 46, 90, V(1, 0, 0), m, Color3.fromRGB(220, 90, 40))
	end
	-- the quay cranes on the river bank, their jibs out over the water
	for n = 0, 2 do
		local x = Map.blockCenter(g.i0 + 1, g.j1).X + (Map.blockCenter(g.i1, g.j1).X - Map.blockCenter(g.i0 + 1, g.j1).X) * n / 2
		crane(V(x, 0.6, line(g.j1 + 1) - ROAD / 2 - 16), 96, 150, V(0, 0, 1), m, Color3.fromRGB(70, 130, 210))
	end
	addSite("yard_stacks", "industrial", Map.blockCenter(g.i0 + 1, g.j0) + V(0, 0.6, -40), "the container yard")
	addSite("yard_quay", "industrial", Map.blockCenter(g.i0 + 3, g.j1) + V(0, 0.6, 44), "the quay by the cranes")
	addSite("yard_gate", "industrial", Map.blockCenter(g.i1 - 1, g.j0 + 1) + V(52, 0.6, 0), "the yard's east gate")
	Map.marks.harbor_cranes = V(Map.blockCenter(g.i0 + 3, g.j1).X, 96, line(g.j1 + 1))
end

-- the school: its building, a sports field with a track, a sign (no child NPCs: the city has none)
function GROUP_BUILD.school(m, g)
	local c = g.center
	local left = Map.blockCenter(g.i0, g.j0)
	building(m, left + V(-4, 0, 10), 82, 40, 40, { look = "brick", front = "n", color = Color3.fromRGB(196, 170, 140), name = "School" })
	building(m, left + V(30, 0, -26), 22, 30, 30, { look = "brick", front = "e", shopfront = false, color = Color3.fromRGB(196, 170, 140), name = "SchoolWing" })
	local right = Map.blockCenter(g.i1, g.j0)
	part({ Name = "Field", Size = V(96, 0.1, 84), Position = right + V(0, 0.65, 0), Color = Color3.fromRGB(84, 140, 72), Material = Enum.Material.Grass, CanCollide = false }, m)
	local track = Color3.fromRGB(176, 84, 64)
	for _, s in { { V(0, 0, -42), V(96, 0.12, 4) }, { V(0, 0, 42), V(96, 0.12, 4) }, { V(-48, 0, 0), V(4, 0.12, 84) }, { V(48, 0, 0), V(4, 0.12, 84) } } do
		deco({ Name = "Track", Size = s[2], Position = right + V(0, 0.7, 0) + s[1], Color = track, Material = Enum.Material.Ground }, m)
	end
	for side = -1, 1, 2 do
		deco({ Name = "Goal", Size = V(0.5, 6, 14), Position = right + V(side * 40, 3.6, 0), Color = Color3.fromRGB(240, 240, 240), Material = METAL }, m)
	end
	local plate = role(deco({ Name = "SchoolSign", Size = V(20, 3.4, 0.4), Position = left + V(-4, 18, 10 - 20 - 1.5), Color = Color3.fromRGB(240, 236, 226) }, m), "sign_frame")
	deco({ Name = "SignBack", Size = V(18, 2.4, 1.4), Position = left + V(-4, 18, 10 - 20 - 0.68), Color = DARK, Material = METAL }, m)
	signText(plate, Enum.NormalId.Front, "SOUTH BANK SCHOOL", Color3.fromRGB(40, 60, 110), Color3.fromRGB(240, 236, 226))
	addSite("school_gates", "residential", left + V(-4, 0.6, -32), "the school gates on the South Bank")
	Map.marks.school = left + V(-4, 20, 10)
	local _ = c
end

-- the big park: lawns, paths, a pond, trees, benches, lamps, and the TV tower on its mound
function GROUP_BUILD.park(m, g)
	local c = g.center
	local grass = Color3.fromRGB(74, 128, 66)
	part({ Name = "Lawn", Size = V(g.w - 2, 0.1, g.d - 2), Position = c + V(0, 0.65, 0), Color = grass, Material = Enum.Material.Grass, CanCollide = false }, m)
	local path = Color3.fromRGB(176, 158, 126)
	-- the paths: a loop round the park and a cross through it (along the old roads)
	for _, l in { g.j0 + 1, g.j1 } do
		deco({ Name = "Path", Size = V(g.w - 40, 0.1, 10), Position = V(c.X, 0.68, line(l)), Color = path, Material = Enum.Material.Ground }, m)
	end
	for _, k in { g.i0 + 1, g.i0 + 3, g.i1 } do
		deco({ Name = "Path", Size = V(10, 0.1, g.d - 40), Position = V(line(k), 0.68, c.Z), Color = path, Material = Enum.Material.Ground }, m)
	end
	-- the pond
	local pond = Map.blockCenter(g.i0 + 2, g.j0 + 1) + V(0, 0, 0)
	part({ Name = "PondRim", Shape = Enum.PartType.Cylinder, Size = V(1.2, 76, 76), CFrame = CFrame.new(pond + V(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 146, 136), Material = Enum.Material.Cobblestone }, m)
	deco({ Name = "Pond", Shape = Enum.PartType.Cylinder, Size = V(0.4, 72, 72), CFrame = CFrame.new(pond + V(0, 1.45, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 120, 150), Material = Enum.Material.Glass, Transparency = 0.15 }, m)
	Map.marks.pond = pond + V(0, 1.5, 0)
	table.insert(Map.obstacles, { pos = pond, r = 41 })
	-- trees: clumps in every block of the park, but on the paths and the pond
	for i = g.i0, g.i1 do
		for j = g.j0, g.j1 do
			local bc = Map.blockCenter(i, j)
			local n = 4 + math.floor(hash(i, j, 7) * 3)
			for t = 1, n do
				local a = (t / n + hash(i, j, t)) * math.pi * 2
				local r = 22 + hash(i, t, j) * 20
				local at = bc + V(math.cos(a) * r, 0.6, math.sin(a) * r)
				if (at - pond).Magnitude > 46 then
					tree(at, 1 + hash(j, i, t) * 0.6, m)
				end
			end
		end
	end
	-- beds of flowers and clipped hedges by the paths: a colour a block
	local BLOOM = { Color3.fromRGB(232, 120, 142), Color3.fromRGB(246, 206, 98), Color3.fromRGB(168, 142, 226), Color3.fromRGB(244, 246, 240) }
	for i = g.i0, g.i1 do
		for j = g.j0, g.j1 do
			local at = Map.blockCenter(i, j) + V(if i % 2 == 0 then 38 else -38, 0.7, if j % 2 == 0 then 40 else -40)
			if (at - pond).Magnitude > 58 and not (i == g.i1 - 1 and j == g.j1 - 1) then
				deco({ Name = "FlowerBed", Size = V(15, 0.7, 7), Position = at + V(0, 0.2, 0), Color = Color3.fromRGB(92, 68, 50), Material = Enum.Material.Ground }, m)
				deco({ Name = "Flowers", Size = V(14, 1, 6), Position = at + V(0, 0.8, 0), Color = BLOOM[(i + j) % #BLOOM + 1], Material = Enum.Material.LeafyGrass }, m)
				deco({ Name = "ParkHedge", Size = V(15, 2.6, 2), Position = at + V(0, 1.2, if j % 2 == 0 then 5 else -5), Color = Color3.fromRGB(58, 108, 62), Material = Enum.Material.LeafyGrass }, m)
			end
		end
	end
	-- benches and lamps along the paths
	for n = 0, 5 do
		local x = c.X - g.w / 2 + 70 + n * (g.w - 140) / 5
		bench(V(x, 0.6, line(g.j0 + 1) - 9), true, m)
		streetLamp(V(x + 20, 0.6, line(g.j0 + 1) + 7), math.pi, m)
	end
	-- the TV tower on its mound: the tallest thing in the city
	local tv = model("TVTower", m)
	persistent(tv)
	local at = Map.blockCenter(g.i1 - 1, g.j1 - 1)
	table.insert(Map.obstacles, { pos = at, r = 24 })
	part({ Name = "Mound", Shape = Enum.PartType.Cylinder, Size = V(4, 44, 44), CFrame = CFrame.new(at + V(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 120, 62), Material = Enum.Material.Grass }, tv)
	for _, a in { 0, 120, 240 } do
		local r = math.rad(a)
		part({ Name = "Leg", Size = V(3, 60, 3), CFrame = CFrame.new(at + V(math.cos(r) * 9, 32, math.sin(r) * 9)) * CFrame.Angles(math.sin(r) * math.rad(8), 0, -math.cos(r) * math.rad(8)), Color = Color3.fromRGB(210, 212, 218), Material = Enum.Material.Concrete }, tv)
	end
	part({ Name = "Shaft", Shape = Enum.PartType.Cylinder, Size = V(300, 9, 9), CFrame = CFrame.new(at + V(0, 154, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(224, 226, 232), Material = Enum.Material.Concrete }, tv)
	part({ Name = "Deck", Shape = Enum.PartType.Cylinder, Size = V(14, 34, 34), CFrame = CFrame.new(at + V(0, 300, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(196, 200, 210), Material = METAL }, tv)
	local ring = deco({ Name = "DeckWindows", Shape = Enum.PartType.Cylinder, Size = V(4, 34.6, 34.6), CFrame = CFrame.new(at + V(0, 300, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 226, 160), Material = Enum.Material.Neon, Transparency = 0.2 }, tv)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 226, 160)
	glow.Range = 40
	glow.Parent = ring
	night(glow)
	part({ Name = "Mast", Shape = Enum.PartType.Cylinder, Size = V(110, 2.4, 2.4), CFrame = CFrame.new(at + V(0, 362, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(230, 60, 50), Material = METAL }, tv)
	local beacon = deco({ Name = "Beacon", Shape = Enum.PartType.Ball, Size = V(4, 4, 4), Position = at + V(0, 418, 0), Color = Color3.fromRGB(255, 50, 40), Material = Enum.Material.Neon }, tv)
	local bl = Instance.new("PointLight")
	bl.Color = Color3.fromRGB(255, 60, 50)
	bl.Range = 30
	bl.Parent = beacon
	Map.marks.tv_tower = at + V(0, 4, 0)
	Map.marks.tv_tower_top = at + V(0, 300, 0)
	addSite("park_pond", "park", pond + V(0, 0.6, -50), "the pond in Grand Park")
	addSite("park_tower", "park", at + V(0, 0.6, -46), "the lawn under the TV tower")
	addSite("park_gate", "park", Map.blockCenter(g.i0, g.j0) + V(0, 0.6, -40), "Grand Park's west gate")
	addSite("park_east", "park", Map.blockCenter(g.i1, g.j0 + 1) + V(0, 0.6, 0), "the east lawns of Grand Park")
end

-- New Town's big site: a tower going up, two tower cranes, the pit, the fence, the site offices
function GROUP_BUILD.works(m, g)
	local c = g.center
	part({ Name = "Dirt", Size = V(g.w - 10, 0.1, g.d - 10), Position = c + V(0, 0.66, 0), Color = Color3.fromRGB(132, 108, 80), Material = Enum.Material.Ground, CanCollide = false }, m)
	part({ Name = "Pit", Size = V(90, 1, 70), Position = Map.blockCenter(g.i0, g.j1) + V(0, 0.7, 0), Color = Color3.fromRGB(110, 88, 64), Material = Enum.Material.Ground }, m)
	-- the frame of the tower going up: columns and floor slabs
	local frame = Map.blockCenter(g.i1, g.j0)
	local steel = Color3.fromRGB(150, 110, 70)
	for _, x in { -30, -10, 10, 30 } do
		for _, z in { -30, -10, 10, 30 } do
			part({ Name = "Column", Size = V(2, 119.8, 2), Position = frame + V(x, 60.5, z), Color = steel, Material = METAL }, m)
		end
	end
	for f = 1, 6 do
		part({ Name = "FloorSlab", Size = V(64, 1.2, 64), Position = frame + V(0, f * 20, 0), Color = Color3.fromRGB(160, 158, 152), Material = Enum.Material.Concrete }, m)
	end
	crane(frame + V(44, 0.6, -44), 170, 120, V(-1, 0, 0), m)
	crane(Map.blockCenter(g.i0, g.j0) + V(-30, 0.6, 30), 130, 100, V(1, 0, 0), m)
	for k = 0, 2 do
		container(Map.blockCenter(g.i0, g.j0) + V(-30 + k * 10, 0.6, -36), 0, 0, m)
	end
	for k = -3, 3 do
		role(deco({ Name = "Barrier", Size = V(10, 3, 0.5), Position = Map.blockCenter(g.i0, g.j0) + V(k * 11, 2, -BLOCK / 2 + 4), Color = if k % 2 == 0 then Color3.fromRGB(240, 140, 30) else Color3.fromRGB(240, 240, 240) }, m), "barrier_panel")
	end
	local plate = role(deco({ Name = "Hoarding", Size = V(40, 6, 0.4), Position = Map.blockCenter(g.i0, g.j0) + V(30, 6, -BLOCK / 2 + 3.85), Color = Color3.fromRGB(240, 156, 60) }, m), "sign_frame")
	plate.Position += V(0, 0, 0.65)
	signText(plate, Enum.NormalId.Front, "NEW TOWN: BUILDING TOMORROW", Color3.fromRGB(30, 30, 34), Color3.fromRGB(240, 156, 60))
	addSite("works_pit", "construction", Map.blockCenter(g.i0, g.j1) + V(0, 1.2, 0), "the New Town building site")
	addSite("works_frame", "construction", frame + V(0, 0.6, -46), "the tower frame in New Town")
	Map.marks.new_town_site = frame + V(0, 60, 0)
	local _ = c
end

-- ── the river, its walk and its bridges ──────────────────────────────────────────
local function buildRiver(root: Model)
	local m = model("River", root)
	local waterColor = Color3.fromRGB(31, 107, 137)
    for side=-1,1,2 do
        local edge=if side<0 then R.water0 else R.water1
        for i=1,3 do
            -- (two halves: no part may be longer than 2,048 studs)
            for half=-1,1,2 do
                deco({Name="Shallows",Size=V(Map.WALL,.07,6),Position=V(half*Map.WALL/2,R.waterY+.025,edge-side*(i*6-3)),Color=Color3.fromRGB(100,202,193),Transparency=.39+.15*i,Material=Enum.Material.Glass},m)
            end
        end
        for i=1,42 do
            local x=Map.WALL*(2*i/43-1)
            deco({Name="Current",Size=V(7+i%6*3,.048,.33+i%4*.16),Position=V(x,R.waterY+.1,edge-side*(5+i*37%math.floor((R.water1-R.water0)*.46))),Color=Color3.fromRGB(176,226,226),Transparency=.63,Material=Enum.Material.Neon},m)
        end
    end
	local stone = Color3.fromRGB(140, 136, 128)
	local zMid = (R.z0 + R.z1) / 2
	-- (its bed, its water and its banks are ground too: every client always has them)
	local bank = model("RiverGround", root)
	persistent(bank)
	-- the bed and the water, on past the city: under the falls in the west, out through the gate in the east
	for side = -1, 1, 2 do
		local xMid = side * OUTER / 2
		part({ Name = "RiverBed", Size = V(OUTER, 2, R.z1 - R.z0), Position = V(xMid, R.bedY - 1, zMid), Color = Color3.fromRGB(70, 66, 58), Material = Enum.Material.Mud }, bank)
		deco({ Name = "Water", Size = V(OUTER, 0.6, R.water1 - R.water0), Position = V(xMid, R.waterY - 0.3, zMid), Color = waterColor, Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.1 }, bank)
	end
	-- the promenades down by the water (one long walk each side, under the bridges)
	local spanX = Map.WALL
	for _, z in { { R.wall0, R.water0 }, { R.water1, R.wall1 } } do
		for side = -1, 1, 2 do
			local h = R.promY - (R.bedY - 1)
			part({ Name = "Promenade", Size = V(spanX, h, z[2] - z[1]), Position = V(side * spanX / 2, R.promY - h / 2, (z[1] + z[2]) / 2), Color = Color3.fromRGB(172, 160, 140), Material = Enum.Material.Pavement }, bank)
		end
	end
	-- (both walks run on to the falls' shoulder and to the gate's towers)
	for side = -1, 1, 2 do
		for _, w in { { R.z0, R.wall0, 0.6 }, { R.wall1, R.z1, 0.6 }, { R.wall0, R.water0, R.promY }, { R.water1, R.wall1, R.promY } } do
			local h = w[3] - (R.bedY - 1)
			part({ Name = "WalkEnd", Size = V(46, h, w[2] - w[1]), Position = V(side * (Map.WALL + 23), w[3] - h / 2, (w[1] + w[2]) / 2), Color = stone, Material = Enum.Material.Slate }, bank)
		end
	end
	-- the embankments up to the street (the upper walk is their top), lower under each bridge
	local cuts = {}
	for _, k in Map.BRIDGES do
		table.insert(cuts, { line(k) - ROAD / 2 - 6, line(k) + ROAD / 2 + 6 })
	end
	table.sort(cuts, function(a, b)
		return a[1] < b[1]
	end)
	local spans = {}
	local x0 = -Map.WALL
	for _, cut in cuts do
		table.insert(spans, { x0, cut[1], true })
		table.insert(spans, { cut[1], cut[2], false })
		x0 = cut[2]
	end
	table.insert(spans, { x0, Map.WALL, true })
	local stairs = {}
	for _, s in spans do
		local len = s[2] - s[1]
		local mid = (s[1] + s[2]) / 2
		local top = if s[3] then 0.6 else -2.6
		local h = top - (R.bedY - 1)
		for _, b in { { R.z0, R.wall0, 1 }, { R.wall1, R.z1, -1 } } do
			part({ Name = if s[3] then "UpperWalk" else "Abutment", Size = V(len, h, b[2] - b[1]), Position = V(mid, top - h / 2, (b[1] + b[2]) / 2), Color = if s[3] then CONCRETE else stone, Material = if s[3] then Enum.Material.Concrete else Enum.Material.Slate }, bank)
		end
		if s[3] then
			-- stairs down to the promenade: one every few blocks, along the wall
			local n = math.max(1, math.floor(len / 360))
			for t = 1, n do
				table.insert(stairs, s[1] + t * len / (n + 1) - 11)
			end
		end
	end
	-- the stairs (a ramp along the wall) and the railings (with a gap at each stair's top)
	local run, drop = 22, 0.6 - R.promY
	for _, x in stairs do
		for _, b in { { R.wall0 + 3.5, 1 }, { R.wall1 - 3.5, -1 } } do
			local len = math.sqrt(run * run + drop * drop)
			part({ Name = "Ramp", Size = V(len, 1, 7), CFrame = CFrame.new(V(x + run / 2, (0.6 + R.promY) / 2 - 0.5, b[1])) * CFrame.Angles(0, 0, -math.atan2(drop, run)), Color = Color3.fromRGB(160, 150, 134), Material = Enum.Material.Pavement }, m)
		end
	end
	table.sort(stairs)
	for _, s in spans do
		if s[3] then
			local a = s[1]
			for _, x in stairs do
				if x > s[1] and x < s[2] then
					for _, z in { R.wall0 - 0.4, R.wall1 + 0.4 } do
						part({ Name = "Railing", Size = V(x - 1 - a, 3.2, 0.4), Position = V((a + x - 1) / 2, 2.2, z), Color = Color3.fromRGB(70, 76, 86), Material = METAL }, m)
					end
					a = x + 7
				end
			end
			for _, z in { R.wall0 - 0.4, R.wall1 + 0.4 } do
				part({ Name = "Railing", Size = V(s[2] - a, 3.2, 0.4), Position = V((a + s[2]) / 2, 2.2, z), Color = Color3.fromRGB(70, 76, 86), Material = METAL }, m)
			end
		end
	end
	for side = -1, 1, 2 do
		for _, z in { R.water0 - 0.4, R.water1 + 0.4 } do
			part({ Name = "WaterRail", Size = V(spanX, 2.6, 0.4), Position = V(side * spanX / 2, R.promY + 1.3, z), Color = Color3.fromRGB(70, 76, 86), Material = METAL }, m)
		end
	end
	-- lamps down on the promenade
	for x = -HALF + 120, HALF - 120, 296 do
		streetLamp(V(x, R.promY, R.water0 - 3), math.pi, m, 12)
		streetLamp(V(x + 148, R.promY, R.water1 + 3), 0, m, 12)
	end
	Map.stairs = stairs
	return m
end

local function bridge(root: Model, k: number, grand: boolean)
	local x = line(k)
	local m = model(if grand then "GrandBridge" else "Bridge" .. k, root)
	if grand then
		persistent(m)
	end
	local len = R.z1 - R.z0
	local zMid = (R.z0 + R.z1) / 2
	part({ Name = "Deck", Size = V(ROAD, 2.5, len), Position = V(x, -1.25, zMid), Color = ASPHALT, Material = Enum.Material.Asphalt }, m)
	deco({ Name = "Lane", Size = V(0.6, 0.05, len - 8), Position = V(x, 0.03, zMid), Color = Color3.fromRGB(230, 210, 120), Material = Enum.Material.SmoothPlastic, Transparency = 0.2 }, m)
	for side = -1, 1, 2 do
		part({ Name = "BridgeWalk", Size = V(6, 3.1, len), Position = V(x + side * (ROAD / 2 + 3), -0.95, zMid), Color = CONCRETE, Material = Enum.Material.Concrete }, m)
		part({ Name = "Parapet", Size = V(0.8, 3.4, len), Position = V(x + side * (ROAD / 2 + 6.4), 2.3, zMid), Color = Color3.fromRGB(196, 196, 190), Material = Enum.Material.Concrete }, m)
		deco({ Name = "Fascia", Size = V(1, 2, len - 0.2), Position = V(x + side * (ROAD / 2 + 6.4), -1.6, zMid), Color = if grand then Color3.fromRGB(200, 70, 60) else Color3.fromRGB(120, 124, 132), Material = METAL }, m)
	end
	for side=-1,1,2 do
        local px=x+side*(ROAD/2+6.7)
        local previous=nil
        for i=0,18 do
            local t=i/18
            local top=V(px,4+math.sin(t*math.pi)*(if grand then 13 else 23),R.z0+t*len)
            local tint=if grand then Color3.fromRGB(255,167,92) else Color3.fromRGB(118,216,229)
            if previous then
                local cf=CFrame.lookAt((previous+top)*.5,top)
                local length=(previous-top).Magnitude
                deco({Name="Arch",Size=V(1.2,1.55,length+.15),CFrame=cf,Color=Color3.fromRGB(39,59,78),Material=METAL},m)
                deco({Name="Edge strip",Size=V(1.26,.18,length+.1),CFrame=cf,Color=tint,Material=Enum.Material.Neon},m)
            end
            if i>0 and i<18 and i%2==1 then
                deco({Name="Hanger",Size=V(.32,top.Y-3,.32),Position=V(px,(top.Y+3)/2,top.Z),Color=tint,Material=METAL},m)
            end
            previous=top
        end
    end
    -- the piers in the water
	for _, z in { R.water0 + (R.water1 - R.water0) * 0.3, R.water0 + (R.water1 - R.water0) * 0.7 } do
		local h = -2.5 - (R.bedY - 1)
		part({ Name = "Pier", Size = V(if grand then 64 else ROAD + 6, h, 8), Position = V(x, -2.5 - h / 2, z), Color = Color3.fromRGB(150, 146, 140), Material = Enum.Material.Concrete }, m)
		if grand then
			-- the pylons and their cable stays: the Grand Bridge, seen from everywhere on the river
			for side = -1, 1, 2 do
				local px = x + side * 28
				part({ Name = "Pylon", Size = V(4, 112, 5), Position = V(px, 54, z), Color = Color3.fromRGB(220, 222, 228), Material = Enum.Material.Concrete }, m)
				for n = 1, 4 do
					for dirZ = -1, 1, 2 do
						local top = V(px, 104 - n * 6, z)
						local foot = V(x + side * (ROAD / 2 + 6.4), 3.6, z + dirZ * (10 + n * 14))
						local mid = (top + foot) / 2
						local span = (foot - top)
						local c = deco({ Name = "Cable", Size = V(0.4, 0.4, span.Magnitude), CFrame = CFrame.new(mid) * CFrame.Angles(math.atan2(-span.Y, math.sqrt(span.X * span.X + span.Z * span.Z)) * dirZ, 0, 0), Color = Color3.fromRGB(236, 236, 240), Material = METAL }, m)
						local _ = c
					end
				end
			end
			deco({ Name = "PylonBeam", Size = V(60, 4, 5), Position = V(x, 108, z), Color = Color3.fromRGB(220, 222, 228), Material = Enum.Material.Concrete }, m)
		end
	end
	for _, z in { R.z0 + 30, R.z1 - 30 } do
		streetLamp(V(x - ROAD / 2 - 4, 0.6, z), math.pi / 2, m)
		streetLamp(V(x + ROAD / 2 + 4, 0.6, z + 20), -math.pi / 2, m)
	end
	local name = if grand then "the Grand Bridge" elseif k < N / 2 then "the West Bridge" else "the East Bridge"
	Map.marks[if grand then "grand_bridge" elseif k < N / 2 then "west_bridge" else "east_bridge"] = V(x, 0.6, zMid)
	addSite("bridge_" .. k, "riverside", V(x, 0.6, R.z0 + 12), "the north end of " .. name)
	table.insert(Map.shelters, V(x + ROAD / 2, R.promY + 0.7, (R.wall0 + R.water0) / 2))
	table.insert(Map.shelters, V(x - ROAD / 2, R.promY + 0.7, (R.wall1 + R.water1) / 2))
	return m
end

-- ── the expressway on its pillars ───────────────────────────────────────────────
local function expressway(root: Model)
	local m = model("Expressway", root)
	local y, wid = XW.y, XW.width
	local concrete = Color3.fromRGB(168, 166, 160)
	-- (a barrier along a deck, from a to b, offset to one side)
	local function barrier(a: Vector3, b: Vector3, off: Vector3, alongX: boolean)
		local len = (b - a).Magnitude
		if len < 1 then
			return
		end
		local mid = (a + b) / 2
		part({ Name = "Barrier", Size = if alongX then V(len, 3.2, 1) else V(1, 3.2, len), Position = V(mid.X, y + 1.6, mid.Z) + off, Color = concrete, Material = Enum.Material.Concrete }, m)
	end
	local sx = line(XW.spur)
	local function deck(a: Vector3, b: Vector3)
		local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		part({ Name = "Deck", Size = if alongX then V(len, 3, wid) else V(wid, 3, len), Position = V(mid.X, y - 1.5, mid.Z), Color = concrete, Material = Enum.Material.Concrete, CastShadow = true }, m)
		deco({ Name = "Tarmac", Size = if alongX then V(len, 0.1, wid - 4) else V(wid - 4, 0.1, len), Position = V(mid.X, y + 0.04, mid.Z), Color = ASPHALT, Material = Enum.Material.Asphalt }, m)
		deco({ Name = "Lane", Size = if alongX then V(len, 0.05, 0.6) else V(0.6, 0.05, len), Position = V(mid.X, y + 0.12, mid.Z), Color = Color3.fromRGB(240, 240, 236), Material = Enum.Material.SmoothPlastic, Transparency = 0.25 }, m)
		for side = -1, 1, 2 do
			local off = if alongX then V(0, 0, side * (wid / 2 - 0.5)) else V(side * (wid / 2 - 0.5), 0, 0)
			-- (the spur joins the east-west deck from the north: an opening in its north barrier)
			if alongX and side < 0 and sx > math.min(a.X, b.X) and sx < math.max(a.X, b.X) then
				barrier(V(math.min(a.X, b.X), 0, a.Z), V(sx - wid / 2, 0, a.Z), off, true)
				barrier(V(sx + wid / 2, 0, a.Z), V(math.max(a.X, b.X), 0, a.Z), off, true)
			else
				barrier(a, b, off, alongX)
			end
		end
	end
	local function pillar(at: Vector3, alongX: boolean)
		part({ Name = "Pillar", Size = V(5, y - 4.4, 5), Position = V(at.X, (y - 4.4) / 2 + 0.6, at.Z), Color = concrete, Material = Enum.Material.Concrete, CastShadow = true }, m)
		part({ Name = "PillarCap", Size = if alongX then V(6, 2.4, wid - 2) else V(wid - 2, 2.4, 6), Position = V(at.X, y - 4.2, at.Z), Color = concrete, Material = Enum.Material.Concrete }, m)
	end
	-- east-west over row 4's road, out past both walls
	local z = line(XW.row)
	local far = Map.WALL + 80
	local x = -far
	while x < far do
		local x2 = math.min(far, x + 2 * PITCH)
		deck(V(x, 0, z), V(x2, 0, z))
		x = x2
	end
	for i = 0, N - 1 do
		pillar(V(Map.blockCenter(i, 0).X, 0, z), true)
	end
	-- the spur north through the Guild Quarter
	local zz = -far
	while zz < z - wid / 2 do
		local z2 = math.min(z - wid / 2, zz + 2 * PITCH)
		deck(V(sx, 0, zz), V(sx, 0, z2))
		zz = z2
	end
	for j = 0, XW.row - 1 do
		pillar(V(sx, 0, Map.blockCenter(0, j).Z), false)
	end
	-- lamps on the barriers
	for i = 0, N - 1, 2 do
		local px = Map.blockCenter(i, 0).X
		streetLamp(V(px, y, z - wid / 2 + 1.6), 0, m, 12)
		streetLamp(V(px + PITCH, y, z + wid / 2 - 1.6), math.pi, m, 12)
	end
	-- its lanes, for the cars on it (right-hand traffic; the spur's lanes turn onto the main deck)
	local L = Map.LANE
	table.insert(Map.highways, { points = { V(-far, y, z + L), V(far, y, z + L) } })
	table.insert(Map.highways, { points = { V(far, y, z - L), V(-far, y, z - L) } })
	table.insert(Map.highways, { points = { V(sx - L, y, -far), V(sx - L, y, z - L), V(-far, y, z - L) } })
	table.insert(Map.highways, { points = { V(far, y, z - L), V(sx + L, y, z - L), V(sx + L, y, -far) } })
	Map.marks.expressway_junction = V(sx, y, z)
	return m
end

-- ── the city ──────────────────────────────────────────────────────────────────
-- the city's road grid: lanes, crossings, signals, crosswalks
local function buildRoads(root: Model, nodes: any)
	local m = model("Roads", root)
	local yellow = Color3.fromRGB(230, 210, 120)
	for k = 0, N do
		for l = 0, N do
			-- one centre line per segment
			if k < N and ewSegment(k, l) == "road" and nodes[key(k, l)] and nodes[key(k + 1, l)] then
				deco({ Name = "Lane", Size = V(PITCH - ROAD - 18, 0.05, 0.6), Position = V((line(k) + line(k + 1)) / 2, 0.02, line(l)), Color = yellow, Material = Enum.Material.SmoothPlastic, Transparency = 0.2 }, m)
			end
			if l < N and nsSegment(k, l) == "road" and nodes[key(k, l)] and nodes[key(k, l + 1)] then
				deco({ Name = "Lane", Size = V(0.6, 0.05, PITCH - ROAD - 18), Position = V(line(k), 0.02, (line(l) + line(l + 1)) / 2), Color = yellow, Material = Enum.Material.SmoothPlastic, Transparency = 0.2 }, m)
			end
		end
	end
	local signalled = {}
	for id, n in nodes do
		local k, l = n.k, n.l
		local edge = k == 0 or k == N or l == 0 or l == N
		if n.degree >= 3 and not edge then
			local c = n.pos
			-- crosswalks on every arm of a busy crossing (where the pavements' walking lines meet it),
			-- on the south and east arms of a quiet one
			local d0 = Map.districtAt(c + V(1, 0, 1))
			local all = d0 and (d0.busy or 1) >= 2
			local arms = { { n.links[key(k, l + 1)], 0, 1 }, { n.links[key(k + 1, l)], 1, 0 }, { all and n.links[key(k, l - 1)], 0, -1 }, { all and n.links[key(k - 1, l)], -1, 0 } }
			for _, arm in arms do
				if arm[1] then
					for _, st in { -1.5, -0.5, 0.5, 1.5 } do
						local alongX = arm[2] == 0
						local out = V(arm[2], 0, arm[3]) * (ROAD / 2 + 4)
						deco({ Name = "Zebra", Size = if alongX then V(3.8, 0.05, 9) else V(9, 0.05, 3.8), Position = c + out + (if alongX then V(st * 8.4, 0.03, 0) else V(0, 0.03, st * 8.4)), Color = Color3.fromRGB(235, 235, 230) }, m)
					end
				end
			end
			-- the signals: one for the N-S traffic (its arm over the N-S road), one for the E-W
			local d = Map.districtAt(c + V(1, 0, 1))
			local busy = d and (d.busy or 1) >= 1.2
			if busy or n.degree == 4 then
				local corner = ROAD / 2 + 1.6
				local ewGreen = (k + l) % 2 == 0
				trafficSignal(c + V(-corner, 0.6, -corner), V(1, 0, 0), not ewGreen, "ns", id, m)
				trafficSignal(c + V(corner, 0.6, corner), V(0, 0, -1), ewGreen, "ew", id, m)
				n.signal = true
				table.insert(signalled, n)
			end
		end
	end
	return signalled
end

-- a block's slab, curbs, lamps and furniture (`rect`: a group's, else the block's own)
local function slab(m: Model, center: Vector3, w: number, d: number, color: Color3, material: Enum.Material)
	part({ Name = "Block", Size = V(w, 1.2, d), Position = center, Color = color, Material = material }, groundModel or m)
	for _, e in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		-- (the kerb's mesh runs along its X: turned for the kerbs that run along Z; its outer face to the road)
		local turn = if e[1] > 0 then -90 elseif e[1] < 0 then 90 elseif e[2] > 0 then 180 else 0
		role(deco({ Name = "Curb", Size = if e[1] ~= 0 then V(0.8, 1.4, d) else V(w, 1.4, 0.8), Position = center + V(e[1] * w / 2, 0.1, e[2] * d / 2), Color = CURB }, m), "curb", turn)
	end
end

local function furnish(m: Model, center: Vector3, c: any)
	local ground = center + V(0, 0.6, 0)
	local edge = BLOCK / 2
	-- lamps on the two corners the signals leave free
	streetLamp(center + V(edge - 2, 0.6, -(edge - 2)), math.atan2(1, -1), m)
	streetLamp(center + V(-(edge - 2), 0.6, edge - 2), math.atan2(-1, 1), m)
	-- between the walking line and the kerb: a hydrant and a bin
	if (c.i + c.j) % 2 == 0 then
		hydrant(ground + V(edge - 1, 0, 30), m)
	end
	bin(ground + V(30, 0, -(edge - 1)), m)
	local ordinary = c.kind == "office" or c.kind == "shops" or c.kind == "apartments" or c.kind == "tower" or c.kind == "lowrise" or c.kind == "highrise"
	if ordinary and (c.i * 3 + c.j) % 8 == 2 and nsSegment(c.i, c.j) == "road" then
		busStop(ground + V(-48.6, 0, -18), (c.i + c.j) % 2 == 0, m)
	end
	-- a car parked at the east kerb, now and then
	if ordinary and hash(c.i, c.j, 8) < 0.16 and nsSegment(c.i + 1, c.j) == "road" then
		car(center + V(edge + 3.6, 0, -20 + hash(c.j, c.i, 8) * 40), 0, nil, nil, m)
	end
end

-- Compact rail destinations are streamed independently of the central street graph.
Map.routes={}
function Map.destination(pos)
    for _,city in Map.routes do
        local half=city.size*.5
        if math.abs(pos.X-city.center.X)<=half.X and math.abs(pos.Z-city.center.Z)<=half.Z and math.abs(pos.Y-city.center.Y)<half.Y then return city end
    end
end
local function railCity(name,origin,accent,tagline,style)
    local district=model(name,folder)
    local city={id=name,name=name,center=origin,size=V(410,340,410),tagline=tagline,color=accent,order=20+#Map.routes,places={},course={}}
    table.insert(Map.routes,city)
    local rgb=Color3.fromRGB
    local mat=Enum.Material
    local coal,stone,cream=rgb(31,40,58),rgb(141,150,166),rgb(245,219,168)
    local function box(n,x,y,z,w,h,d,c,material,solid)
        return (if solid then part else deco)({Name=n,Position=origin+V(x,y,z),Size=V(w,h,d),Color=c,Material=material or mat.Concrete,CastShadow=solid==true and h>3},district)
    end
    box("Street",0,-1,0,400,2,400,rgb(53,61,72),mat.Asphalt,true)
    for _,s in {-1,1} do
        for _,k in {-1,1} do
            box("Access lane",s*119,.54,k*94,18,.1,149,coal,mat.Asphalt)
            box("Cross lane",s*78,.55,k*93,99,.08,7,coal,mat.Asphalt)
            for n=1,9 do
                box("Dash",s*119,.603,k*(10+n*16),.33,.04,6,cream)
            end
            for n=1,6 do box("Crosswalk",s*(109+n*2.8),.62,k*26,1.5,.04,6,cream) end
        end
        for _,z in {-95,95} do
            box("Sidewalk",s*103,.26,z,168,.52,152,stone,mat.Pavement,true)
        end
        for i=-6,6 do
            if s==1 and math.abs(i)>1 then
                box("Lane",0,.036,i*28,.35,.055,12,cream)
                box("Lane",i*28,.036,0,12,.055,.35,cream)
            end
        end
        for i=-3,3 do
            box("Crossing",i*4,.055,s*23,2,.07,6,cream)
            box("Crossing",s*23,.055,i*4,6,.07,2,cream)
        end
        for j=-2,2 do
            local z=j*62
            if j==0 then continue end
            local h=if style=="port" then 24+math.abs(j)*8 elseif style=="rail" then 46+(j*s+2)*12 else 76+(j*s+2)*21
            local color=if style=="ice" then rgb(69,92,111) elseif style=="dune" then rgb(188,148,93) elseif style=="future" then rgb(35,51,82) elseif style=="brick" then rgb(148,78,61) elseif style=="rail" then rgb(69,83,109) else rgb(219,201,170)
            local facade=color:Lerp(accent,.08*(j+2))
            local x=s*74
            box("Facade",x,h/2+.5,z,64,h,54,facade,if style=="brick" then mat.Brick else mat.Concrete,true)
            local inset=if style=="brick" then 7 elseif style=="future" then 17 else 10
            local capHeight=6+math.abs(j)*4
            box("Penthouse",x+s*4,h+capHeight*.5,z,60-inset,capHeight,42-inset,coal,mat.Metal,true)
            box("Roof garden",x+s*4,h+capHeight,z,62-inset,1,44-inset,accent,mat.Metal,true)
            for _,k in {-1,1} do
                box("Rear glazing",s*106.2,h*.51,z+k*13,.32,h*.73,21,coal,mat.Glass)
                box("Lantern fin",s*106.2,h*.5,z+k*24,.56,h*.93,.62,accent,mat.Neon)
                box("Side glazing",x,h*.55,z+k*27.1,48,h*.67,.28,coal,mat.Glass)
                for n=1,3 do
                    box("Balcony",x,h*(.25+n*.16),z+k*28,48,.54,3.2,cream,mat.Metal)
                end
            end
            box("Cornice",x,h+.85,z,66,.75,56,coal,mat.Metal)
            for level=1,math.floor((h-8)/11) do
                local y=level*11+4
                box("Window",s*41.82,y,z,.32,5,49,if level%4==0 then cream else rgb(46,66,87),mat.Glass)
            end
            for _,off in {-17,0,17} do
                box("Pier",s*41.5,h*.5+.5,z+off,.95,h,1.3,facade)
            end
            box("Canopy",s*39.4,9,z,5.6,.6,51,accent,mat.Metal)
            box("Display",s*41.24,4.6,z,.26,7.3,43,rgb(34,54,70),mat.Glass)
            for _,off in {-19,-5,5,19} do box("Mullion",s*41,4.6,z+off,.3,7.5,.4,cream,mat.Metal) end
            local shops={"NORI  /  KITCHEN","ORBIT  /  TECH","MINT  /  PHARMACY","LOOM  /  STUDIO","BEAN  /  COFFEE","NOVA  /  ARCADE","LUX  /  HOTEL","SORA  /  BOOKS"}
            if s==-1 and j==2 then
                shops[4]="GUILD  /  RESIDENCES"
                city.places.Home=origin+V(-34,3,z)
                local door=box("Guild reception",-39,3.6,z,1,6,7,accent)
                door.Transparency=1
                local entrance=Instance.new("ProximityPrompt",door)
                entrance.Name="CourtEntrance"
                entrance.MaxActivationDistance=11
                entrance.RequiresLineOfSight=false
                entrance.ActionText="Homes & guild halls"
                entrance.ObjectText=name.." • Guild entrance"
                for _,side in {-1,1} do
                    box("Banner",-36.4,17,z+side*10,.32,10,4,accent,mat.Fabric)
                    box("Banner edge",-36.2,13,z+side*10,.35,.55,4.1,cream,mat.Metal)
                    box("Pillar",-35,4.5,z+side*10,1.1,8.5,1.1,coal,mat.Metal,true)
                    box("Crest",-36.1,17,z+side*10,.4,2,2,cream,mat.Metal).CFrame*=CFrame.Angles(math.pi/4,0,0)
                end
                for k=0,2 do
                    box("Guild cornice",-37.6+k*.9,23+k*1.3,z,9-k*1.7,1.4,30-k*3,if k==1 then accent else coal,mat.Metal)
                end
            end
            local shop=box("Shopfront",s*36.46,10.6,z,.25,2.8,24,coal,mat.Metal)
            signText(shop,if s==1 then Enum.NormalId.Left else Enum.NormalId.Right,shops[(if s==1 then 4 else 0)+(if j<0 then j+3 else j+2)],cream,coal,Vector2.new(640,84))
            local shade=facade:Lerp(coal,.42)
            box("Door",s*40.84,3.8,z,.18,6.6,8,shade,mat.Metal)
            for _,side in {-1,1} do
                box("DoorGlass",s*40.7,4.7,z+side*2,.1,3.7,3.25,rgb(64,91,113),mat.Glass)
                box("DoorPull",s*40.55,3.9,z+side*.6,.2,1.8,.14,cream,mat.Metal)
                box("AwningLight",s*38.1,8.58,z+side*12,.36,.15,18,cream,mat.Neon)
            end
            if j*s<0 then
                local planter=box("Planter",s*36,1.4,z+14,4,1.8,14,stone,mat.Concrete,true)
                box("Hedge",s*36,2.7,z+14,3.65,1.45,13.8,rgb(56,108,76),mat.Grass)
            end
            if style=="future" then
                for _,off in {-24,24} do box("SkyLine",s*41.5,h*.5+5,z+off,.38,h-10,.6,accent,mat.Neon) end
                for level=1,3 do
                    local ring=box("Halo",x,h+5+level*3,z,1,39-level*7,39-level*7,accent,mat.Glass)
                    ring.Shape=Enum.PartType.Cylinder ring.CFrame*=CFrame.Angles(0,0,math.pi/2)
                end
                box("Antenna",x,h+12,z,.75,24,.75,cream,mat.Neon)
            elseif style=="brick" then
                for level=1,3 do box("FireEscape",s*39.6,level*11+1,z,4.8,.4,17,coal,mat.Metal) end
            elseif style=="rail" then
                box("LanternStrip",s*41.5,16,z+22,.7,12,1.2,accent,mat.Neon)
            else
                for _,off in {-12,12} do box("Balcony",s*39.5,12,z+off,5,.65,19,cream) end
            end
        end
        for _,z in {-146,-31,31,146} do
            streetLamp(origin+V(22*s,0,z),s*math.pi/2,district,false)
        end
    end
    for _,side in {-1,1} do
        for i=-3,3 do
            if i==0 then continue end
            local x,z=side*(if side==1 and i>0 then 22 else 24),(if math.abs(i)==1 then i*44 else i*49) -- (between the shop signs)
            box("TreeTrunk",x,4,z,1.2,8,1.2,rgb(87,65,56),mat.Wood)
            local crown=box("Crown",x,10,z,9,10,9,if style=="rail" then rgb(220,154,168) elseif style=="brick" then rgb(196,127,61) else rgb(58,126,97),mat.Grass)
            crown.Shape=Enum.PartType.Ball crown.CastShadow=true
        end
    end
    if style=="port" then
        box("Bay",0,-2,-395,830,2,390,rgb(34,122,158),mat.Glass)
        for _,x in {-96,96} do
            box("BridgeTower",x,38,-238,7,80,7,cream,mat.Metal)
            for i=-4,4 do
                local span=i*19
                local rope=box("Cable",x+span/2,47,-238,.48,math.sqrt(56^2+span^2),.48,cream,mat.Metal)
                rope.CFrame*=CFrame.Angles(0,0,math.atan2(span,56))
            end
        end
        box("Bridge",0,17,-238,520,4,14,stone)
    elseif style=="rail" then
        box("Viaduct",0,28,-5,398,3,14,coal,mat.Metal,true)
        for x=-160,160,40 do
            if x~=0 then box("Support",x,13,-5,3,27,4,stone,nil,true) end
        end
        for i=-2,2 do
            box("Railcar",i*34,33,-5,33,7,10,cream,mat.Metal)
            box("Glass",i*34,34,.15,31,3,.24,coal,mat.Glass)
            box("Stripe",i*34,31.7,.15,32,.65,.25,accent)
        end
    elseif style=="ice" then
        for s=-1,1,2 do
            for i=0,9 do
                local ribbon=box("Aurora",s*(10+i*16),58+7*math.sin(i*.65),-117,17,14,.32,accent:Lerp(rgb(134,117,239),i/10),mat.Neon)
                ribbon.Transparency=.68
                ribbon.CFrame*=CFrame.Angles(0,0,s*.26*math.cos(i*.65))
            end
        end
        for i=-4,4 do
            local height=31-5*math.abs(i)
            box("Organ pipe",i*3,height/2,-51,2.7,height,3,stone,mat.Metal,true)
            box("Crown",i*3,height+.3,-51,2.72,.6,3,accent,mat.Neon)
        end
    elseif style=="dune" then
        for _,side in {-1,1} do
            for j=1,6 do
                local z=-12-j*21
                box("Arcade",side*15,7,z,2,14,2,cream,mat.Sandstone,true)
                box("Brass foot",side*15,1,z,2.4,2,2.4,accent,mat.Metal)
                -- (none before the board with the square's name)
                if j<6 then box("Sun sail",side*7.5,15,z,15.4,.28,17,if j%2==0 then cream else accent,mat.Fabric).CFrame*=CFrame.Angles(0,0,-side*.19) end
            end
            for i=1,6 do
                local w=26-i*3
                box("Spire",side*177,i*16-8,0,w,16,w,if i%2==0 then accent else cream,mat.Metal,true)
            end
        end
        for i=0,15 do
            local a=i*math.pi/8
            local span=box("Sun portal",17*math.sin(a),17.6+17*math.cos(a),-149,6.9,1,2,accent,mat.Metal)
            span.CFrame*=CFrame.Angles(0,0,-a)
        end
    elseif style=="garden" then
        for _,s in {-1,1} do
            for i=1,4 do
                local x,z=s*(10+i*4),-72
                local height=13+i*5
                box("Atrium column",x,height/2,z,1.3,height,1.3,cream,mat.Marble,true)
                local petal=box("Orchid canopy",x,height,z,11,2,26,accent:Lerp(cream,i*.14),mat.Glass)
                petal.Shape=Enum.PartType.Ball
                petal.CFrame*=CFrame.Angles(0,0,s*.27)
                box("Seed light",x,height-1.6,z,.6,.8,17,accent,mat.Neon)
            end
            for i=1,6 do
                box("Terrace",s*31,1.3*i,-139+5*i,13,1.3*i,5,coal,mat.Slate,true)
                box("Moss",s*31,1.95*i+.1,-139+5*i,13,.2,5,rgb(75,150,112),mat.Grass)
            end
        end
        box("Reflecting pool",0,.14,-72,14,.28,31,rgb(61,131,165),mat.Glass)
        for i=-2,2 do box("Stepping stone",i%2*3-1,.46,-72+i*6,5,.65,4,cream,mat.Marble,true) end
    elseif style=="future" then
        for _,z in {-124,62} do
            box("SkyBridge",0,37,z,84,1,9,coal,mat.Metal,true)
            for _,s in {-1,1} do
                box("SkyBridgeRail",0,39,z+s*4.4,84,3,.32,accent,mat.Glass,true)
                box("SkyBridgeGlow",0,40.55,z+s*4.4,84,.18,.38,accent,mat.Neon)
            end
        end
        for i=1,12 do
            local angle=i*math.pi/6
            local x,z=math.sin(angle)*13,math.cos(angle)*13
            local fin=box("SolarFin",x,(10+4*math.cos(3*angle))*.46,z,.55,10+4*math.cos(3*angle),.55,accent,mat.Neon)
            fin.CFrame*=CFrame.Angles(0,angle,math.rad(22))
        end
    else
        for _,s in {-1,1} do
            local x=s*74
            local y=76+(2*s+2)*21
            local tank=box("Tank",x,y+11,124,13,13,13,rgb(116,77,51),mat.WoodPlanks)
            tank.Shape=Enum.PartType.Cylinder tank.CFrame*=CFrame.Angles(0,0,math.pi/2)
            box("TankRoof",x,y+18,124,14,.9,14,coal,mat.Metal)
            for _,dx in {-5,5} do box("Stand",x+dx,y+2.6,124,1,5,1,coal,mat.Metal) end
        end
    end
    -- the hills round it (the edge of the street plan), and a terrace rail where the avenue ends:
    -- past it the city's great landmark stands, and the bay in a harbour town
    require(script.Parent.Mountains).ring(district,origin,200,{style=style,north=if style=="port" then 600 else 330,open=if style=="port" then 1 else nil,water=style=="port"})
    for _,x in {-150,-50,50,150} do
        box("Terrace wall",x,1.6,-199,100,3.2,1.6,stone,mat.Concrete,true)
        box("Terrace rail",x,4.1,-199,100,.4,1.2,accent,mat.Metal,true)
        box("Terrace pier",x+50,2.6,-199,2.4,5.2,2.4,coal,mat.Concrete,true)
    end
    box("Terrace pier",-200,2.6,-199,2.4,5.2,2.4,coal,mat.Concrete,true)
    box("Railing stop",0,62,-201,400,116,1,coal,nil,true).Transparency=1
    local host=box("Station",0,3,99,1,1,1,accent)
    host.Transparency=1
    for _,s in {-1,1} do box("Post",s*8,5,99,.6,10,.6,coal,mat.Metal,true) end
    box("Roof",0,10.2,99,18,.65,10,coal,mat.Metal,true)
    box("Trim",0,9.8,94,18,.25,.3,accent,mat.Neon)
    local board=box("Platform",0,8.35,99,15.6,2.4,.4,coal,mat.Metal)
    for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do signText(board,face,string.upper(name),cream,coal) end
    Map.stops[name]={pos=origin+V(0,3.8,87),host=host}
    city.places.Station=Map.stops[name].pos
    city.places.Plaza=origin+V(0,2,0)
    local stall=model("BranchForge",district)
    local counter=box("Counter",-30,2,68,11,3,3.5,coal,mat.Metal,true)
    counter.Parent=stall
    city.places.Forge=counter.Position
    for i=1,10 do
        local pos=V(32+(if i%2==0 then 2 else -2),.52+1.55*i,112-i*10)
        local step=box("Course"..i,pos.X,pos.Y,pos.Z,7,.9,6,coal,mat.Metal,true)
        -- (each step stands on its own post)
        box("Course post",pos.X,(pos.Y-.4)/2,pos.Z,1.5,pos.Y-.4,1.5,stone,mat.Concrete)
        box("Course collar",pos.X,pos.Y-.75,pos.Z,3.6,.7,3.2,coal,mat.Metal)
        box("Edge",pos.X,pos.Y+.48,pos.Z+2.6,7,.075,.6,accent,mat.Neon)
        table.insert(city.course,step)
    end
    city.places.Course=city.course[1].Position
    city.places.Finish=city.course[10].Position
    city.places.Landmark=origin+V(0,3,-175)
    local ok,err=pcall(function()
        local architecture=require(script.Parent.CityArchitecture)
        architecture.rail(district,origin,style,accent)
        architecture.quarter(district,origin,style,accent)
        city.places.Promenade=origin+V(145,3,0)
        city.places.Overlook=origin+V(120,14,19)
    end)
    if not ok then warn("[Rail skyline] "..tostring(err)) end
end
local function buildRailCities()
    table.clear(Map.routes)
    railCity("Taipei",V(3600,0,-3600),Color3.fromRGB(189,147,250),"Orchid atrium and reflecting garden","garden")
    railCity("Busan",V(3600,0,0),Color3.fromRGB(66,196,192),"Harbor walk and suspension bridge","port")
    railCity("Tokyo",V(-3600,0,0),Color3.fromRGB(244,111,135),"Lantern street and elevated rail","rail")
    railCity("New York",V(0,0,3600),Color3.fromRGB(235,168,75),"Brick towers and rooftop runs","brick")
    railCity("Singapore",V(0,0,-3600),Color3.fromRGB(54,232,224),"Solar plaza and sky bridges","future")
    railCity("Reykjavik",V(-3600,0,-3600),Color3.fromRGB(100,246,199),"Aurora walk and basalt spires","ice")
    railCity("Dubai",V(3600,0,3600),Color3.fromRGB(245,174,75),"Sun market and gold towers","dune")
end
function Map.build(parent: Instance): Model
    if folder and folder.Parent then
		return folder
	end
 Map.home=nil
 CityDetail.resetNames()
 rng = Random.new(20261127)
	serial = 0
	carCount = 0
	folder = Instance.new("Model")
	folder.Name = "BitLevelingCity"
	for _, t in { Map.sites, Map.waypoints, Map.links, Map.wpDistrict, Map.shelters, Map.spawns, Map.districts, Map.highways, Map.signals, Map.lights, Map.buildings, Map.obstacles, Map.shops, Map.seats, Map.stalls, Map.vendings } do
		table.clear(t)
	end
	table.clear(Map.marks)
	table.clear(Map.landmarks)
	table.clear(Map.lots)
	local nodes = planRoads()
	Map.roads.nodes = nodes

	-- the districts, with their places in the world
	for order, d in Map.DISTRICTS do
		local x0, x1 = line(d.i0), line(d.i1 + 1)
		local z0, z1 = line(d.j0), line(d.j1 + 1)
		if d.i0 == 0 then
			x0 = -Map.WALL
		end
		if d.i1 == N - 1 then
			x1 = Map.WALL
		end
		if d.j0 == 0 then
			z0 = -Map.WALL
		end
		if d.j1 == N - 1 then
			z1 = Map.WALL
		end
		local center = Map.ORIGIN + V((x0 + x1) / 2, 0, (z0 + z1) / 2)
		table.insert(Map.districts, { id = d.id, name = d.name, tagline = d.tagline, color = d.color, busy = d.busy, order = order, i0 = d.i0, i1 = d.i1, j0 = d.j0, j1 = d.j1, center = center, centre = center, size = V(x1 - x0, 400, z1 - z0) })
	end

	-- ground: asphalt under every road (north and south of the river)
	local ground = model("Ground", folder)
	persistent(ground)
	groundModel = ground
	local function plate(name: string, x0: number, x1: number, z0: number, z1: number, color: Color3, material: Enum.Material)
		-- (no part may be longer than 2048 studs: split)
		local nx = math.ceil((x1 - x0) / 2000)
		local nz = math.ceil((z1 - z0) / 2000)
		for a = 0, nx - 1 do
			for b = 0, nz - 1 do
				local ax, bx = x0 + (x1 - x0) * a / nx, x0 + (x1 - x0) * (a + 1) / nx
				local az, bz = z0 + (z1 - z0) * b / nz, z0 + (z1 - z0) * (b + 1) / nz
				part({ Name = name, Size = V(bx - ax, 1, bz - az), Position = V((ax + bx) / 2, -0.5, (az + bz) / 2), Color = color, Material = material }, ground)
			end
		end
	end
	plate("Asphalt", -Map.WALL, Map.WALL, -Map.WALL, R.z0, ASPHALT, Enum.Material.Asphalt)
	plate("Asphalt", -Map.WALL, Map.WALL, R.z1, Map.WALL, ASPHALT, Enum.Material.Asphalt)
	-- the sidewalk round the outside of the edge roads (the grass and the cliffs past it: Mountains)
	for _, side in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		for half = -1, 1, 2 do
			local len = Map.WALL
			local along = half * len / 2
			local pos = if side[1] ~= 0 then V(side[1] * (HALF + 15), 0, along) else V(along, 0, side[2] * (HALF + 15))
			if side[1] ~= 0 then
				-- (the river cuts the east and west sidewalks: two pieces either side of it)
				local zs = if half < 0 then { -Map.WALL, R.z0 } else { R.z1, Map.WALL }
				part({ Name = "EdgeWalk", Size = V(30, 1.2, zs[2] - zs[1]), Position = V(pos.X, 0, (zs[1] + zs[2]) / 2), Color = CONCRETE, Material = Enum.Material.Concrete }, ground)
			else
				part({ Name = "EdgeWalk", Size = V(len, 1.2, 30), Position = pos, Color = CONCRETE, Material = Enum.Material.Concrete }, ground)
			end
		end
	end

	buildRiver(folder)
	for _, k in Map.BRIDGES do
		bridge(folder, k, k == 9)
	end
	expressway(folder)
	-- the bowl of mountains the city stands in: its edge, its skyline, and what closes it
	require(script.Parent.Mountains).city(folder, Map)
	local signalled = buildRoads(folder, nodes)
	local _ = signalled

	-- the blocks
	local cellInfo = {} :: { [string]: any }
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local kind = kindOf(i, j)
			local c = { i = i, j = j, key = key(i, j), kind = kind, district = CELL_DISTRICT[key(i, j)], group = CELL_GROUP[key(i, j)] }
			for _, g in Map.GUILDS do
				if g.i == i and g.j == j then
					c.guild = g
				end
			end
			cellInfo[c.key] = c
			if kind ~= "river" and not c.group then
				local center = Map.blockCenter(i, j)
				local m = model("Block_" .. c.key, folder)
				m:SetAttribute("CellX", center.X)
				slab(m, center, BLOCK, BLOCK, CONCRETE, Enum.Material.Concrete)
				local build = BUILD[kind]
				if build then
					build(m, center, c)
				end
				furnish(m, center, c)
				if Map.give then
					Map.give() -- (shared/Pause: the server's start, in bites)
				end
				if kind ~= "hq" then
					require(script.Parent.CityDetail).streets(m, center, c, BLOCK / 2, hash)
				end
			end
		end
	end
	Map.cells = cellInfo
	-- the places more than one block big
	for _, g in Map.GROUPS do
		local x0, x1 = line(g.i0) + ROAD / 2, line(g.i1 + 1) - ROAD / 2
		local z0, z1 = line(g.j0) + ROAD / 2, line(g.j1 + 1) - ROAD / 2
		g.center = V((x0 + x1) / 2, 0, (z0 + z1) / 2)
		g.w, g.d = x1 - x0, z1 - z0
		local m = model("Place_" .. g.id, folder)
		local isPark = g.kind == "park"
		slab(m, g.center, g.w, g.d, if isPark then Color3.fromRGB(70, 120, 64) else CONCRETE, if isPark then Enum.Material.Grass else Enum.Material.Concrete)
		GROUP_BUILD[g.kind](m, g)
		-- lamps at its corners
		streetLamp(g.center + V(g.w / 2 - 2, 0.6, -(g.d / 2 - 2)), math.atan2(1, -1), m)
		streetLamp(g.center + V(-(g.w / 2 - 2), 0.6, g.d / 2 - 2), math.atan2(-1, 1), m)
	end
	-- the market street: a pedestrian street of stalls under strings of banners, a gate at its end
	do
		local mk = Map.MARKET
		local m = model("MarketStreet", folder)
		local x0, x1 = line(mk.k0) + ROAD / 2, line(mk.k1) - ROAD / 2
		local z = line(mk.row)
		part({ Name = "Paving", Size = V(x1 - x0, 1.2, ROAD), Position = V((x0 + x1) / 2, 0, z), Color = Color3.fromRGB(184, 160, 132), Material = Enum.Material.Pavement }, m)
		local WARES = {
			{ Color3.fromRGB(226, 84, 62), Color3.fromRGB(240, 170, 60), Color3.fromRGB(120, 176, 80) },
			{ Color3.fromRGB(90, 132, 190), Color3.fromRGB(214, 206, 188), Color3.fromRGB(160, 96, 150) },
			{ Color3.fromRGB(232, 206, 150), Color3.fromRGB(196, 130, 74), Color3.fromRGB(240, 226, 196) },
			{ Color3.fromRGB(110, 190, 170), Color3.fromRGB(236, 120, 130), Color3.fromRGB(246, 214, 120) },
		}
		local stalls = { Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 140, 220), Color3.fromRGB(240, 180, 50), Color3.fromRGB(70, 170, 90), Color3.fromRGB(230, 120, 40) }
		local n = 0
		for k = mk.k0, mk.k1 - 1 do
			local a = line(k) + ROAD / 2 + 10
			for s = 0, 3 do
				local x = a + s * 25 + 6
				for side = -1, 1, 2 do
					n += 1
					local zz = z + side * 13
					local st = model(uid("Stall"), m)
					table.insert(Map.stalls, { at = V(x, 0.6, zz), dir = V(0, 0, -side) })
					role(part({ Name = "Counter", Size = V(10, 3.4, 5), Position = V(x, 2.3, zz), Color = Color3.fromRGB(130, 96, 64), Material = Enum.Material.Wood }, st), "stall_counter", if side < 0 then 180 else 0)
					role(deco({ Name = "Canopy", Size = V(12, 0.4, 6), Position = V(x, 8.6, zz), Color = stalls[n % #stalls + 1], Material = Enum.Material.Fabric }, st), "stall_canopy")
					role(deco({ Name = "Goods", Size = V(2.6, 2.4, 2.6), Position = V(x + 3.4, 5.2, zz + side), Color = Color3.fromRGB(150, 112, 70), Material = Enum.Material.Wood }, st), "crate")
					-- (what it sells, in trays along the counter; its cloth; a lantern under the canopy)
					local ware = WARES[n % #WARES + 1]
					for t = 0, 2 do
						role(deco({ Name = "Tray", Size = V(2.7, 0.9, 3), Position = V(x - 3.6 + t * 2.9, 4.45, zz - side * 0.7), Color = ware[t % #ware + 1], Material = Enum.Material.SmoothPlastic }, st), "stall_tray")
					end
					deco({ Name = "Cloth", Size = V(10.2, 2.2, 0.2), Position = V(x, 2.7, zz - side * 2.6), Color = stalls[(n + 2) % #stalls + 1]:Lerp(Color3.fromRGB(240, 232, 214), 0.35), Material = Enum.Material.Fabric }, st)
					deco({ Name = "StallLamp", Size = V(0.9, 1.3, 0.9), Position = V(x - 4.95, 7.4, zz - side * 2.4), Color = Color3.fromRGB(255, 196, 120), Material = Enum.Material.Neon }, st)
					for _, px in { -5.6, 5.6 } do
						for _, pz in { -2.7, 2.7 } do
							covered(deco({ Name = "StallPole", Size = V(0.4, 7.9, 0.4), Position = V(x + px, 4.55, zz + pz), Color = Color3.fromRGB(106, 76, 50), Material = Enum.Material.Wood }, st))
						end
					end
					if n % 4 == 1 then
						local glow = Instance.new("PointLight")
						glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 196, 124), 24, 1.5, false
						glow.Parent = st.StallLamp
						night(glow)
					end
				end
			end
			-- banners strung across, and lamps
			role(deco({ Name = "Pennants", Size = V(0.3, 3, ROAD - 4), Position = V(line(k + 1) - ROAD / 2 - 6, 13, z), Color = stalls[k % #stalls + 1], Material = Enum.Material.Fabric }, m), "banner_cloth", 90)
			for side = -1, 1, 2 do
				deco({ Name = "PennantPole", Size = V(0.6, 14.8, 0.6), Position = V(line(k + 1) - ROAD / 2 - 6, 8, z + side * (ROAD / 2 - 2)), Color = Color3.fromRGB(106, 76, 50), Material = Enum.Material.Wood }, m)
			end
			deco({ Name = "PennantLine", Size = V(0.24, 0.24, ROAD - 3.6), Position = V(line(k + 1) - ROAD / 2 - 6, 14.5, z), Color = Color3.fromRGB(80, 62, 46), Material = Enum.Material.Fabric }, m)
			if k > mk.k0 then
				addSite("market_" .. k, "street", V(line(k), 0.6, z), string.format("Market Street, by the %s Ave stalls", ordinal(k + 1)))
			end
		end
		-- the gate at the downtown end
		local gx = x1 - 10
		for side = -1, 1, 2 do
			part({ Name = "GatePillar", Size = V(3, 22, 3), Position = V(gx, 11.6, z + side * (ROAD / 2 - 2)), Color = Color3.fromRGB(150, 40, 40), Material = Enum.Material.Wood }, m)
		end
		local beam = role(deco({ Name = "GateSign", Size = V(0.6, 5, ROAD), Position = V(gx, 20, z), Color = Color3.fromRGB(150, 40, 40) }, m), "sign_frame", -90)
		signText(beam, Enum.NormalId.Right, "MARKET STREET", Color3.fromRGB(255, 220, 140), Color3.fromRGB(120, 30, 30))
		signText(beam, Enum.NormalId.Left, "MARKET STREET", Color3.fromRGB(255, 220, 140), Color3.fromRGB(120, 30, 30))
		Map.marks.market_gate = V(gx, 0.6, z)
		-- the weaponsmith's stall: the one nearest the gate keeps a forge (server/HunterForge
		-- puts its anvil, fire and prompt on it)
		do
			local best, bestD = nil, math.huge
			for _, st in m:GetChildren() do
				local counter = st:IsA("Model") and st:FindFirstChild("Counter")
				if counter then
					local d = (counter.Position - V(gx, counter.Position.Y, z)).Magnitude
					if d < bestD then
						best, bestD = st, d
					end
				end
			end
			if best then
				best:SetAttribute("Forge", true)
				best.Name = "ForgeStall"
				Map.marks.forge = best.Counter.Position
			end
		end
		for k = mk.k0, mk.k1 - 1 do
			streetLamp(V(line(k) + ROAD / 2 + 4, 0.6, z), math.pi / 2, m)
		end
	end
	-- CityHud identifies districts on entry. Keep the crossings clear.
	-- the street sites: a few signalled crossings in every district
	do
		local per = {}
		local list = {}
		for _, n in nodes do
			table.insert(list, n)
		end
		table.sort(list, function(a, b)
			return a.key < b.key
		end)
		for _, n in list do
			if n.signal then
				local d = Map.districtAt(n.pos + V(1, 0, 1))
				if d and (per[d.id] or 0) < 3 and hash(n.k, n.l, 11) < 0.4 then
					per[d.id] = (per[d.id] or 0) + 1
					addSite("crossing_" .. n.key, "street", n.pos, crossingName(n.k, n.l) .. " in " .. d.name)
				end
			end
		end
		-- the river walk
		for t, x in Map.stairs or {} do
			if t % 2 == 1 then
				addSite("promenade_n" .. t, "riverside", V(x + 40, R.promY, (R.wall0 + R.water0) / 2), "the riverside walk")
			else
				addSite("promenade_s" .. t, "riverside", V(x + 40, R.promY, (R.wall1 + R.water1) / 2), "the south bank's riverside walk")
			end
		end
	end

	farCity(folder)
	-- (the ground lies flat: nothing to cast, and it is always there to be drawn)
	for _, m in { folder:FindFirstChild("Ground", true), folder:FindFirstChild("RiverGround", true) } do
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Size.Y < 8 then
				p.CastShadow = false
			end
		end
	end
	-- (each district's own landmark, before the paths: they go round it)
	require(script.Parent.CityDetail).landmarks(folder, Map, night)

	-- ── where people walk ──────────────────────────────────────────────────────
	Map.buildWalks(cellInfo)
	Map.buildLandmarks()

	Map.stops={}
 for _,pair in {{"Association",Map.marks.hq_entrance},{"Market",Map.marks.market_gate or Map.marks.forge},{"Residence",Map.home},{"Plaza",Map.marks.plaza},{"Park",Map.marks.pond}} do
  local name,goal=pair[1],pair[2]
  if not goal then continue end
  local best,dist=nil,math.huge
  local c=Map.blockCenter(0,0)
  for i,pt in Map.waypoints do
   local score=(pt-goal).Magnitude
   if math.abs(pt.Y-.7)>.1 or #Map.links[i]<2 then continue end
   local z=math.abs((pt.Z-c.Z+PITCH/2)%PITCH-PITCH/2)
   local x=math.abs((pt.X-c.X+PITCH/2)%PITCH-PITCH/2)
   if x>1 or math.abs(z-(BLOCK/2-3))>1 then continue end
   for _,stop in Map.stops do if (pt-stop.pos).Magnitude<52 then score=math.huge end end
   for _,o in Map.obstacles do if (pt-o.pos).Magnitude<o.r+11 then score=math.huge end end
   if score<dist then best,dist=pt,score end
  end
  if not best then continue end
  local p=V(best.X,.65,best.Z)
  -- (the Association's own stop stands at the end of its court, never across its door and its name)
  if name=="Association" then p+=V(-34,0,0) end
  local district=Map.districtAt(p)
  local accent=district and district.color or Color3.fromRGB(80,205,190)
  local dark=Color3.fromRGB(22,35,52)
  local stop=model("CityLine_"..name,folder)
  stop.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
  local function panel(n,s,y,x,z,c)
   return deco({Name=n,Size=s,Position=p+V(x,y,z),Color=c,Material=Enum.Material.Metal},stop)
  end
  for _,side in {-1,1} do
   panel("Pillar",V(.38,10,.5),5,side*5,0,dark)
   panel("Stripe",V(.42,2,.56),3,side*5,0,accent)
  end
  panel("Canopy",V(12,.4,5),10,0,0,dark)
  panel("Line",V(12,.18,5),10.32,0,0,accent)
  -- Give each district a silhouette visible from the street, above the pedestrian lane.
  if name=="Market" then
   for j=-3,3 do
    local x=j*1.65
    local red=Color3.fromRGB(193,55,42)
    panel("Awning",V(1.64,.35,5.6),10.6,x,0,if j%2==0 then red else Color3.fromRGB(242,200,140)).Material=Enum.Material.Fabric
    panel("Lantern",V(.72,1.1,.72),10.05,x,-2.9,if j%2==0 then red else Color3.fromRGB(250,176,81)).Material=Enum.Material.Neon
   end
  elseif name=="Park" then
   for j=-4,4 do
    panel("Pergola",V(.45,.4,6),10.7,j*1.35,0,Color3.fromRGB(124,92,65)).Material=Enum.Material.Wood
    panel("Ivy",V(1.6,.8+(j%3)*.35,1.5),10.4,j*1.34,-2.6,Color3.fromRGB(49,102+6*j,69)).Material=Enum.Material.Grass
   end
  elseif name=="Residence" then
   for j=0,3 do
    panel("Tile",V(13-j*2.7,.45,6-j*.72),10.62+j*.44,0,0,Color3.fromRGB(49,67,81)).Material=Enum.Material.Slate
   end
  elseif name=="Plaza" then
   for j=1,12 do
    local a=j*math.pi/6
    panel("Clock",V(.36,1,.4),14+math.cos(a)*3,math.sin(a)*3,0,accent).CFrame=CFrame.new(p+V(math.sin(a)*3,14+math.cos(a)*3,0))*CFrame.Angles(0,0,-a)
   end
   panel("Clock face",V(6.6,6.6,.3),14,0,.4,dark)
   panel("Hand",V(.2,2.1,.5),15,0,0,accent).Material=Enum.Material.Neon
   panel("Hand",V(1.7,.2,.5),14,.85,0,accent).Material=Enum.Material.Neon
  else
   -- a plain blue fin with the Association's gate on it
   panel("Fin",V(3.4,3.4,.5),12.05,0,0,Color3.fromRGB(52,104,204))
   for _,side in {-1,1} do panel("Gate mark",V(.5,2.2,.6),11.95,side*.85,0,Color3.fromRGB(240,244,252)) end
   panel("Gate mark",V(2.2,.5,.6),12.95,0,0,Color3.fromRGB(240,244,252))
  end
  local board=panel("Station",V(10,2.1,.38),8.8,0,0,dark)
  for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
   signText(board,face,"◆   "..string.upper(name),accent,dark,Vector2.new(480,95))
  end
  local warm=Color3.fromRGB(255,215,154)
  local lightBar=panel("Shelter light",V(8,.12,.6),9.74,0,1.5,warm)
  lightBar.Material=Enum.Material.Neon
  local lamp=Instance.new("PointLight")
  lamp.Range=16 lamp.Brightness=1.3 lamp.Color=warm lamp.Parent=lightBar
  for _,side in {-1,1} do
   panel("Seat",V(3,.28,1.3),1.6,side*3.1,1.8,Color3.fromRGB(147,98,68)).Material=Enum.Material.WoodPlanks
   for _,dx in {-1,1} do panel("Support",V(.22,1.6,1),.8,side*3.1+dx,1.8,dark) end
   panel("Route marker",V(.22,.08,5),.05,side*2.7,-2,accent)
  end

  local host=panel("Stop",V(.5,.5,.5),3,0,0,accent)
  host.Transparency=1
  Map.stops[name]={pos=p+V(0,3.2,-1.55),host=host}
 end
 -- the coloured lines on the pavement and the finger posts at the corners (server/HunterLive/Wayfinding)
 do
    local okWay,way=pcall(function() return require(script.Parent.Wayfinding).build(folder,Map,signText) end)
    if okWay then Map.wayfinding=way else warn("[Wayfinding] "..tostring(way)) end
 end
 buildRailCities()
 do
    -- (the arc islands, their sea and their reefs aren't here: they are built out at sea only while
    -- their arc runs, server/HunterLive/IslandArcs)
    local built,why=pcall(function() require(script.Parent.CityArchitecture).seoul(folder,Map.marks) end)
    if not built then warn("[Seoul skyline] "..tostring(why)) end
 end
 if Map.stops.Association then Map.spawns[1]=Map.stops.Association.pos end
 local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CitySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = V(8, 1, 8)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Position = Map.spawns[1] or Map.ORIGIN + V(0, 2, 0)
	spawn.Parent = folder
	parent:SetAttribute("RiverRoute",V(Map.WALL+22,R.waterY,(R.water0+R.water1)/2))
	folder.Parent = parent
	-- the world kit's meshes for the older pieces that were plain parts
	CityDetail.roles(folder)
	-- the world kit over it: now if the place has it, else whenever it arrives (Hunter/WorldKit)
	if WorldKit then
		pcall(WorldKit.watch, folder)
	end
	return folder
end

-- the walking graph: a ring round every block's sidewalk, crosswalks between blocks, the lanes
-- through walk-up blocks, straight over the paved places, the river walks, the bridges
function Map.buildWalks(cells: { [string]: any })
	local W, L, D = Map.waypoints, Map.links, Map.wpDistrict
	local function add(pos: Vector3): number
		table.insert(W, pos)
		table.insert(L, {})
		local d = Map.districtAt(pos)
		table.insert(D, d and d.id or "downtown")
		return #W
	end
	-- (no path runs through the fountain, the pond or the tower's mound)
	local function clear(a: Vector3, b: Vector3): boolean
		for _, o in Map.obstacles do
			local ab = V(b.X - a.X, 0, b.Z - a.Z)
			local ao = V(o.pos.X - a.X, 0, o.pos.Z - a.Z)
			local t = if ab.Magnitude > 1e-6 then math.clamp(ao:Dot(ab) / ab:Dot(ab), 0, 1) else 0
			if (ao - ab * t).Magnitude < o.r + 2 then
				return false
			end
		end
		return true
	end
	local function join(a: number?, b: number?)
		if a and b and a ~= b and not table.find(L[a], b) and clear(W[a], W[b]) then
			table.insert(L[a], b)
			table.insert(L[b], a)
		end
	end
	local r = BLOCK / 2 - 3
	local rings = {} :: { [string]: { number } }
	-- (order: nw, n, ne, e, se, s, sw, w)
	local OFF = { { -r, -r }, { 0, -r }, { r, -r }, { r, 0 }, { r, r }, { 0, r }, { -r, r }, { -r, 0 } }
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local c = cells[key(i, j)]
			if c and c.kind ~= "river" then
				local center = Map.blockCenter(i, j)
				local ring = {}
				for t, o in OFF do
					ring[t] = add(center + V(o[1], 0.7, o[2]))
				end
				for t = 1, 8 do
					join(ring[t], ring[t % 8 + 1])
				end
				rings[c.key] = ring
				-- through the middle: walk-up lanes, playgrounds, the open places (but where
				-- something stands in the middle: the fountain, the pond, the TV tower, a tower frame)
				local open = c.lanes or c.center or (c.group and (c.group.kind == "plaza" or c.group.kind == "park" or c.group.kind == "school"))
				if c.crossWalk then
                    local hub=add(center+V(0,.7,0))
                    join(hub,ring[4]) join(hub,ring[8])
                elseif c.spine then
                    local hub=add(center+V(0,.7,0))
                    join(hub,ring[2]) join(hub,ring[6])
                elseif open then
                    local mid = center + V(0, 0.7, 0)
					local blocked = false
					for _, lm in { Map.marks.pond, Map.marks.tv_tower, Map.marks.plaza } do
						if lm and V(lm.X - mid.X, 0, lm.Z - mid.Z).Magnitude < 46 then
							blocked = true
						end
					end
					if c.group and c.group.kind == "school" then
						blocked = i == c.group.i0 -- (the school building)
					end
					if not blocked then
						local hub = add(mid)
						for _, t in { 2, 4, 6, 8 } do
							join(hub, ring[t])
						end
					end
				end
			end
		end
	end
	-- across the roads (at the crossings: corner to corner), and straight over paved ones
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local a = rings[key(i, j)]
			if a then
				local east = rings[key(i + 1, j)]
				if east and nsSegment(i + 1, j) ~= "water" then
					join(a[3], east[1])
					join(a[5], east[7])
					if nsSegment(i + 1, j) == "paved" then
						join(a[4], east[8])
					end
				end
				local south = rings[key(i, j + 1)]
				if south and ewSegment(i, j + 1) ~= "water" then
					join(a[7], south[1])
					join(a[5], south[3])
					if ewSegment(i, j + 1) == "paved" then
						join(a[6], south[2])
					end
				end
			end
		end
	end
	-- the river: the upper walks and the promenades along each bank, the stairs between them,
	-- the bridges across, and the blocks on the riverside roads across to the walk
	local walkN, walkS, promN, promS = {}, {}, {}, {}
	local cuts = {}
	for _, k in Map.BRIDGES do
		cuts[k] = true
	end
	for m = 0, 2 * N do
		local x = line(0) + m * PITCH / 2
		local onBridge = m % 2 == 0 and cuts[m / 2]
		if onBridge then
			-- (the walk crosses the bridge's head on its sidewalks)
			walkN[m] = add(V(x + ROAD / 2 + 3, 0.7, R.z0 + 5))
			walkS[m] = add(V(x + ROAD / 2 + 3, 0.7, R.z1 - 5))
		else
			walkN[m] = add(V(x, 0.7, R.z0 + 5))
			walkS[m] = add(V(x, 0.7, R.z1 - 5))
		end
		promN[m] = add(V(x, R.promY + 0.1, (R.wall0 + R.water0) / 2))
		promS[m] = add(V(x, R.promY + 0.1, (R.wall1 + R.water1) / 2))
		if m > 0 then
			join(walkN[m - 1], walkN[m])
			join(walkS[m - 1], walkS[m])
			join(promN[m - 1], promN[m])
			join(promS[m - 1], promS[m])
		end
	end
	-- the stairs (down the ramp: its top on the walk, onto its head, down it, its foot on the
	-- promenade; the ramp drops 10.6 studs over 22)
	for _, x in Map.stairs or {} do
		local run = 22
		local slope = (0.6 - R.promY) / run
		for _, b in { { walkN, promN, R.wall0 + 3.5, (R.wall0 + R.water0) / 2, R.z0 + 7 }, { walkS, promS, R.wall1 - 3.5, (R.wall1 + R.water1) / 2, R.z1 - 7 } } do
			local top = add(V(x + 1, 0.7, b[5]))
			local head = add(V(x + 2, 0.6 - 2 * slope + 0.1, b[3]))
			local mid = add(V(x + run / 2, 0.6 - run / 2 * slope + 0.1, b[3]))
			local foot = add(V(x + run + 4, R.promY + 0.1, b[4]))
			join(top, head)
			join(head, mid)
			join(mid, foot)
			local m = math.clamp(math.floor((x - line(0)) / (PITCH / 2) + 0.5), 0, 2 * N)
			join(top, b[1][m])
			join(foot, b[2][m])
			join(foot, b[2][math.min(2 * N, m + 1)])
		end
	end
	-- the bridges' sidewalks
	for _, k in Map.BRIDGES do
		local x = line(k) + ROAD / 2 + 3
		local prev = walkN[2 * k]
		for t = 1, 3 do
			local p = add(V(x, 0.7, R.z0 + (R.z1 - R.z0) * t / 4))
			join(prev, p)
			prev = p
		end
		join(prev, walkS[2 * k])
	end
	-- the blocks on the riverside roads, across to the walk
	for i = 0, N - 1 do
		local north = rings[key(i, R.j0 - 1)]
		local south = rings[key(i, R.j1 + 1)]
		if north then
			join(north[7], walkN[2 * i])
			join(north[5], walkN[2 * i + 2])
		end
		if south then
			join(south[1], walkS[2 * i])
			join(south[3], walkS[2 * i + 2])
		end
	end
	-- (the busier the district, the more people start there)
	Map.rings = rings
end

-- the landmarks by name: open ground by each one (on a street, a lawn, a forecourt, a bridge),
-- never inside a building or on the water: where a crowd gathers or a world boss rises
function Map.buildLandmarks()
	local M, out = Map.marks, Map.landmarks
	local function at(name: string, pos: Vector3?)
		if pos then
			out[name] = V(pos.X, 0.6, pos.Z)
		end
	end
	at("the central plaza", M.plaza and M.plaza + V(0, 0, 60))
	at("the Hunter Association HQ", M.hq_entrance and M.hq_entrance + V(0, 0, -24))
	at("the TV tower", M.tv_tower and M.tv_tower + V(0, 0, -50))
	at("the pond in Grand Park", M.pond and M.pond + V(0, 0, -52))
	at("the Grand Bridge", M.grand_bridge)
	at("the West Bridge", M.west_bridge)
	at("the East Bridge", M.east_bridge)
	at("the market gate", M.market_gate and M.market_gate + V(-30, 0, 0))
	at("the harbor cranes", M.harbor_cranes and V(M.harbor_cranes.X, 0, line(R.j0) - ROAD / 2 - 12))
	at("the school on the South Bank", M.school and Map.blockCenter(2, 14) + V(-4, 0, -32))
	at("the New Town building site", M.new_town_site and Map.blockCenter(14, 15))
	for _, g in Map.GUILDS do
		local nice = string.gsub(string.lower(g.name), "(%a)(%a*)", function(first: string, rest: string)
			return string.upper(first) .. rest
		end)
		at("the " .. nice .. " tower", Map.blockCenter(g.i, g.j) + V(0, 0, -(INNER * 0.35 + 14)))
	end
	for _, d in Map.DISTRICTS do
		local sub = M["subway_" .. d.id]
		if sub then
			at("the " .. d.name .. " subway", sub + V(0, 0, -16))
		end
	end
end

-- ── asking the city ─────────────────────────────────────────────────────────────
function Map.sitesIn(id: string): { any }
	local out = {}
	for _, s in Map.sites do
		if s.district == id then
			table.insert(out, s)
		end
	end
	return out
end
function Map.waypointsIn(id: string): { Vector3 }
	local out = {}
	for i, p in Map.waypoints do
		if Map.wpDistrict[i] == id then
			table.insert(out, p)
		end
	end
	return out
end
function Map.sitesNear(pos: Vector3, radius: number): { any }
	local out = {}
	for _, s in Map.sites do
		if (s.pos - pos).Magnitude <= radius then
			table.insert(out, s)
		end
	end
	return out
end
-- ── open ground for a Gate (not only the fixed sites) ─────────────────────────────
-- Map.findSpot(kind, opts): somewhere a Gate can open that isn't one of Map.sites, picked at
-- random and checked. kind: "street" (a road between two crossings, off the river and its
-- bridges), "park" (a path through Grand Park, a little off it onto the lawn) or "rooftop" (the
-- roof of a low building on a street, with room for a stair up its street face: Map.roofStair).
-- Every spot is inside the city's wall, clear of the pond, the fountain and the tower, and
-- `apart` studs from everything in opts.avoid (the Gates already open). opts: near (Vector3) and
-- radius keep it near a place; district keeps it in one (Map.DISTRICTS id); rand: [0, 1).
-- Returns a site-shaped table: { id, kind (a place the engine knows), pos, label, district,
-- spot = "street" | "park" | "rooftop", roof = { center, w, d, h, face } for a rooftop }.
local spotSerial = 0
local spotCache: any = nil
Map.SPOT_KINDS = { "street", "park", "rooftop" }
local function flatTo(a: Vector3, b: Vector3): number
	return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function spotLists(): any
	if spotCache and spotCache.n == #Map.waypoints then
		return spotCache
	end
	local roads, paths, roofs = {}, {}, {}
	-- the roads cars drive (each segment once), but over the river
	for k0, a in Map.roads.nodes do
		for k1 in a.links or {} do
			local b = Map.roads.nodes[k1]
			if b and k0 < k1 then
				local mid = (a.pos + b.pos) / 2
				if not (mid.Z > R.z0 - 8 and mid.Z < R.z1 + 8) then
					local ew = a.l == b.l
					table.insert(roads, { a = a.pos, b = b.pos, mid = mid, name = if ew then ordinal(a.l + 1) .. " St" else ordinal(a.k + 1) .. " Ave" })
				end
			end
		end
	end
	-- the park's own paths
	for i, list in Map.links do
		if Map.wpDistrict[i] == "park" then
			for _, j in list do
				if j > i and Map.wpDistrict[j] == "park" then
					table.insert(paths, { a = Map.waypoints[i], b = Map.waypoints[j], mid = (Map.waypoints[i] + Map.waypoints[j]) / 2 })
				end
			end
		end
	end
	-- low roofs on a street, long enough along their street face for a stair up it
	for _, bd in Map.buildings do
		local c = bd.center
		if bd.h >= 12 and bd.h <= 40 and bd.w >= 24 and bd.d >= 24 and math.abs(c.X) < HALF - 60 and math.abs(c.Z) < HALF - 60 then
			-- (the face nearest a road: its outside within a sidewalk and a bit of the road's edge)
			local bestK, bestL = math.huge, math.huge
			for k = 0, N do
				bestK = math.min(bestK, math.abs(c.X - line(k)))
				bestL = math.min(bestL, math.abs(c.Z - line(k)))
			end
			local gapX, gapZ = bestK - bd.w / 2, bestL - bd.d / 2
			local face = nil
			if gapX <= gapZ and gapX <= ROAD / 2 + Map.SIDEWALK + 6 and bd.d >= bd.h * 1.1 + 6 then
				local k = math.floor((c.X - line(0)) / PITCH + 0.5)
				face = if line(k) > c.X then V(1, 0, 0) else V(-1, 0, 0)
			elseif gapZ < gapX and gapZ <= ROAD / 2 + Map.SIDEWALK + 6 and bd.w >= bd.h * 1.1 + 6 then
				local l = math.floor((c.Z - line(0)) / PITCH + 0.5)
				face = if line(l) > c.Z then V(0, 0, 1) else V(0, 0, -1)
			end
			if face and not (c.Z > R.z0 - 20 and c.Z < R.z1 + 20) then
				table.insert(roofs, { center = c, w = bd.w, d = bd.d, h = bd.h, face = face, mid = c })
			end
		end
	end
	spotCache = { n = #Map.waypoints, roads = roads, paths = paths, roofs = roofs }
	return spotCache
end
Map.spotLists = spotLists
function Map.findSpot(kind: string?, opts: any?): any
	local o = opts or {}
	local rand: () -> number = o.rand or function()
		return math.random()
	end
	local k = kind or Map.SPOT_KINDS[math.clamp(math.floor(rand() * 3) + 1, 1, 3)]
	local L = spotLists()
	local pool = if k == "park" then L.paths elseif k == "rooftop" then L.roofs else L.roads
	local apart = o.apart or 90
	-- (narrowed to a place or a district first, so a pick is likely to pass)
	local list = {}
	for _, e in pool do
		local ok = true
		if o.near and flatTo(e.mid, o.near) > (o.radius or 520) then
			ok = false
		end
		if ok and o.district then
			local d = Map.districtAt(e.mid)
			ok = d ~= nil and d.id == o.district
		end
		if ok then
			table.insert(list, e)
		end
	end
	if #list == 0 then
		return nil
	end
	for _ = 1, 16 do
		local e = list[math.clamp(math.floor(rand() * #list) + 1, 1, #list)]
		local pos, label, roof = nil, nil, nil
		local d = Map.districtAt(e.mid)
		local dname = if d then d.name else "the city"
		if k == "rooftop" then
			pos = e.center + V(0, e.h + 1.6, 0)
			label = "a rooftop in " .. dname
			roof = { center = e.center, w = e.w, d = e.d, h = e.h, face = e.face }
		elseif k == "park" then
			local t = 0.25 + rand() * 0.5
			local along = e.b - e.a
			local side = if along.Magnitude > 1e-3 then V(-along.Z, 0, along.X).Unit else V(1, 0, 0)
			pos = e.a + along * t + side * ((rand() * 2 - 1) * 10)
			pos = V(pos.X, 0.6, pos.Z)
			label = if rand() < 0.5 then "the lawns of " .. dname else "a path in " .. dname
		else
			local t = 0.3 + rand() * 0.4
			pos = e.a + (e.b - e.a) * t
			pos = V(pos.X, 0.6, pos.Z)
			label = e.name .. " in " .. dname
		end
		local ok = math.abs(pos.X) < HALF - 30 and math.abs(pos.Z) < HALF - 30
		for _, ob in Map.obstacles do
			if ok and flatTo(pos, ob.pos) < ob.r + 14 then
				ok = false
			end
		end
		for _, a in o.avoid or {} do
			if ok and flatTo(pos, a) < apart then
				ok = false
			end
		end
		if ok and o.near and flatTo(pos, o.near) > (o.radius or 520) then
			ok = false
		end
		if ok then
			spotSerial += 1
			return {
				id = "spot_" .. spotSerial,
				kind = if k == "park" then "park" else "street",
				spot = k,
				pos = pos,
				label = label,
				district = if d then d.id else "downtown",
				roof = roof,
			}
		end
	end
	return nil
end

-- a stair up a building's street face to a rooftop Gate (a few parts: Map.roofStair(spot, parent)
-- -> the Model, its foot on the street). Gone with the Gate (its caller destroys it).
function Map.roofStair(spot: any, parent: Instance?): (Model?, Vector3?)
	local r = spot and spot.roof
	if not r then
		return nil, nil
	end
	local m = Instance.new("Model")
	m.Name = "RoofStair"
	local face: Vector3 = r.face
	local along = V(face.Z, 0, -face.X) -- (along the face)
	local half = if math.abs(face.X) > 0 then r.w / 2 else r.d / 2
	local length = if math.abs(face.X) > 0 then r.d else r.w
	local top = r.h + 0.6
	local run = math.min(length - 4, math.max(top * 1.1, 14))
	local out = r.center + face * (half + 3.4)
	local foot = out - along * (run / 2) + V(0, 0.6, 0)
	local head = out + along * (run / 2) + V(0, 0.6 + top - 0.6, 0)
	local mid = (foot + head) / 2
	local len = (head - foot).Magnitude
	local steel = Color3.fromRGB(88, 92, 100)
	local dir = (head - foot).Unit
	-- (the ramp's width runs out from the wall, its length up the slope)
	local ramp = part({ Name = "Ramp", Size = V(6, 0.8, len), CFrame = CFrame.fromMatrix(mid, face, dir:Cross(face)), Color = steel, Material = Enum.Material.DiamondPlate }, m)
	local landAt = r.center + face * (half + 1.6) + along * (run / 2 - 3)
	part({ Name = "Landing", Size = V(7.2, 0.8, 6), CFrame = CFrame.fromMatrix(V(landAt.X, top - 0.4, landAt.Z), face, V(0, 1, 0)), Color = steel, Material = Enum.Material.DiamondPlate }, m)
	deco({ Name = "Rail", Size = V(0.3, 0.3, len), CFrame = ramp.CFrame * CFrame.new(2.9, 2.6, 0), Color = Color3.fromRGB(230, 190, 40), Material = Enum.Material.Metal }, m)
	m:SetAttribute("RoofStair", true)
	m.Parent = parent or folder
	return m, foot
end

-- ── the ground round a Gate: where the tape, the cars and the people can stand ────────
-- Every building is a box on the plan (Map.buildings), so "is there a wall here" is arithmetic,
-- the same offline as in Studio (and nothing has to be streamed in to know it).
-- Map.openAt(pos, margin): not in a building (by margin), a fountain or the pond, and inside the
-- city. Map.lineOpen(a, b, margin): a straight walk a..b crosses none of those.
-- Map.standSpot(center, radius, angle): a spot about radius from center near that angle that is
-- open, with a clear line from center (a quarter turn either way at most; else nearer in).
-- Map.gateScene(center, radius): the police tape's posts (each pulled in short of a wall), the two
-- patrol cars across the street at either end and the Association's van, all on open ground.
local function nearBuildings(center: Vector3, reach: number): { any }
	local out = {}
	for _, bd in Map.buildings do
		local c = bd.center
		if math.abs(c.X - center.X) < reach + bd.w / 2 and math.abs(c.Z - center.Z) < reach + bd.d / 2 then
			table.insert(out, bd)
		end
	end
	return out
end
local function openIn(list: { any }, pos: Vector3, margin: number): boolean
	if math.abs(pos.X) > HALF - 4 or math.abs(pos.Z) > HALF - 4 then
		return false
	end
	for _, bd in list do
		local c = bd.center
		if math.abs(pos.X - c.X) < bd.w / 2 + margin and math.abs(pos.Z - c.Z) < bd.d / 2 + margin then
			return false
		end
	end
	for _, ob in Map.obstacles do
		if flatTo(pos, ob.pos) < ob.r + margin then
			return false
		end
	end
	return true
end
local function lineIn(list: { any }, a: Vector3, b: Vector3, margin: number): boolean
	local len = flatTo(a, b)
	local steps = math.max(1, math.ceil(len / 2.5))
	for k = 0, steps do
		if not openIn(list, a:Lerp(b, k / steps), margin) then
			return false
		end
	end
	return true
end
function Map.openAt(pos: Vector3, margin: number?): boolean
	local m = margin or 1.5
	return openIn(nearBuildings(pos, m + 2), pos, m)
end
function Map.lineOpen(a: Vector3, b: Vector3, margin: number?): boolean
	local m = margin or 1.5
	local mid = (a + b) / 2
	return lineIn(nearBuildings(mid, flatTo(a, b) / 2 + m + 2), a, b, m)
end
local function standIn(list: { any }, center: Vector3, radius: number, angle: number, margin: number): Vector3
	-- (near the angle asked first, then further round, then nearer in; at worst where it is)
	for _, f in { 1, 0.8, 0.6, 0.45, 0.3 } do
		for k = 0, 32 do
			local turn = (if k % 2 == 0 then 1 else -1) * math.ceil(k / 2) * (math.pi / 16)
			local a = angle + turn
			local p = center + V(math.cos(a) * radius * f, 0, math.sin(a) * radius * f)
			if openIn(list, p, margin) and lineIn(list, center, p, margin * 0.5) then
				return p
			end
		end
	end
	return center
end
function Map.standSpot(center: Vector3, radius: number, angle: number, margin: number?): Vector3
	return standIn(nearBuildings(center, radius + 8), center, radius, angle, margin or 2)
end
-- how far you can go from center along a flat direction before a wall (up to `upTo`)
local function runIn(list: { any }, center: Vector3, dir: Vector3, upTo: number, margin: number): number
	local d = 0
	while d < upTo do
		local nxt = math.min(upTo, d + 2)
		if not openIn(list, center + dir * nxt, margin) then
			return d
		end
		d = nxt
	end
	return upTo
end
function Map.gateScene(center: Vector3, radius: number?, gateSize: number?): any
	local r = radius or 24
	local list = nearBuildings(center, r + 40)
	-- the tape: 14 posts round it, each pulled in short of a wall (it runs along the walls)
	local posts = {}
	local n = 14
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local dir = V(math.cos(a), 0, math.sin(a))
		local run = runIn(list, center, dir, r, 1.2)
		table.insert(posts, center + dir * run)
	end
	-- the street's way: the axis with the longer open run through it
	local function both(dir: Vector3): number
		return runIn(list, center, dir, 90, 2) + runIn(list, center, -dir, 90, 2)
	end
	local axis = if both(V(1, 0, 0)) >= both(V(0, 0, 1)) then V(1, 0, 0) else V(0, 0, 1)
	local side = V(-axis.Z, 0, axis.X)
	local yawAlong = math.atan2(axis.X, axis.Z) -- (a car's length is its own Z)
	-- a car-sized box (7 by 13) clear of walls
	local function carFits(at: Vector3, yaw: number): boolean
		local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
		for _, o in { V(0, 0, 0), V(3.5, 0, 6.5), V(-3.5, 0, 6.5), V(3.5, 0, -6.5), V(-3.5, 0, -6.5) } do
			if not openIn(list, cf:PointToWorldSpace(o), 0.8) then
				return false
			end
		end
		return lineIn(list, center, at, 1)
	end
	local cars = {}
	for _, sgn in { 1, -1 } do
		local placed = false
		-- (across the street at an angle, a roadblock; else parked along it)
		for _, turn in { if sgn > 0 then 70 else -70, 0 } do
			for _, out in { r + 9, r + 5, r + 14, r + 2 } do
				for _, lat in { 0, 4, -4, 8, -8, 12, -12 } do
					local at = center + axis * (sgn * out) + side * lat
					local yaw = yawAlong + math.rad(turn)
					if carFits(at, yaw) then
						table.insert(cars, { pos = at, yaw = yaw })
						placed = true
						break
					end
				end
				if placed then
					break
				end
			end
			if placed then
				break
			end
		end
	end
	-- the van: along the street, inside the far car, to one side
	local van = nil
	local size = gateSize or 14
	for _, sgn in { -1, 1 } do
		for _, lat in { 9, -9, 5, -5, 12, -12 } do
			for _, out in { size + 10, size + 6, size + 14 } do
				local at = center + axis * (sgn * out) + side * lat
				local apart = true
				for _, c in cars do
					if flatTo(c.pos, at) < 12 then
						apart = false
					end
				end
				if apart and carFits(at, yawAlong) then
					van = { pos = at, yaw = yawAlong }
					break
				end
			end
			if van then
				break
			end
		end
		if van then
			break
		end
	end
	return { posts = posts, cars = cars, van = van, axis = axis }
end

-- ── shutters: the shops near a Gate close up, and open again after ───────────────
-- Map.closeShops(id, pos, radius): every shop door within radius pulls a steel shutter down
-- (one part each, at most SHUTTER_MAX for one Gate); a shop shut by two Gates stays shut until
-- both have gone. Map.openShops(id) rolls that Gate's back up. Map.shutterCount(): how many are down.
local SHUTTER_MAX = 14
local shutters: { [any]: { part: BasePart, holders: { [any]: boolean } } } = {}
local function tween(p: BasePart, t: number, goal: any): boolean
	return (pcall(function()
		local TS = game:GetService("TweenService")
		TS:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	end))
end
-- a shutter as it hangs once it's down: the world kit's roller shutter (Hunter/WorldKit, laid on
-- by each client with the kit). The one that rolls is a plain part: a world mesh is laid where its
-- part stands, so the shutter that's down is put in its place when it has rolled.
local function shutterDown(shop: any, at: Vector3, size: Vector3): BasePart
	local p = deco({ Name = "Shutter", Size = size, CFrame = CFrame.new(at), Color = Color3.fromRGB(150, 156, 164), Material = Enum.Material.Metal }, shop.model)
	p:SetAttribute("Shutter", true)
	if not shop.ns then
		p:SetAttribute("WorldTurn", 90)
	end
	p:SetAttribute("WorldRole", "shutter_roll")
	return p
end
function Map.closeShops(id: any, pos: Vector3, radius: number): number
	local list = {}
	for _, shop in Map.shops do
		local d = V(shop.door.X - pos.X, 0, shop.door.Z - pos.Z).Magnitude
		if d <= radius then
			table.insert(list, { shop = shop, d = d })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local n = 0
	for i = 1, math.min(#list, SHUTTER_MAX) do
		local shop = list[i].shop
		local s = shutters[shop]
		if s then
			s.holders[id] = true
		else
			local size = if shop.ns then V(6.4, 8.2, 0.35) else V(0.35, 8.2, 6.4)
			local at = shop.door + shop.dir * 0.45 + V(0, 4.1, 0)
			-- (it rolls down from the top of the door, then the shutter that's down takes its place)
			local start = if shop.ns then V(6.4, 0.3, 0.35) else V(0.35, 0.3, 6.4)
			local p = deco({ Name = "Shutter", Size = start, CFrame = CFrame.new(at + V(0, 3.95, 0)), Color = Color3.fromRGB(150, 156, 164), Material = Enum.Material.Metal }, shop.model)
			p:SetAttribute("Shutter", true)
			local s = { part = p, holders = { [id] = true } }
			shutters[shop] = s
			local function settle()
				if shutters[shop] == s and s.part == p and p.Parent then
					s.part = shutterDown(shop, at, size)
					p:Destroy()
				end
			end
			if tween(p, 1.4, { Size = size, CFrame = CFrame.new(at) }) then
				if not pcall(task.delay, 1.45, settle) then
					settle()
				end
			else
				settle()
			end
			n += 1
		end
	end
	return n
end
function Map.openShops(id: any): number
	local n = 0
	for shop, s in shutters do
		if s.holders[id] then
			s.holders[id] = nil
			if next(s.holders) == nil then
				shutters[shop] = nil
				n += 1
				local p = s.part
				if p:GetAttribute("WorldRole") then
					-- (the shutter that's down goes; a plain one rolls up in its place)
					local was = p
					p = deco({ Name = "Shutter", Size = was.Size, CFrame = was.CFrame, Color = was.Color, Material = was.Material }, was.Parent)
					p:SetAttribute("Shutter", true)
					was:Destroy()
				end
				local up = p.CFrame.Position + V(0, p.Size.Y / 2 - 0.15, 0)
				if tween(p, 1.2, { Size = if shop.ns then V(6.4, 0.3, 0.35) else V(0.35, 0.3, 6.4), CFrame = CFrame.new(up) }) then
					task.delay(1.3, function()
						p:Destroy()
					end)
				else
					p:Destroy()
				end
			end
		end
	end
	return n
end
function Map.shutterCount(): number
	local n = 0
	for _ in shutters do
		n += 1
	end
	return n
end

-- where the next Gate opens (server/HunterLive/Pacing.pickSite): about one in three near
-- someone walking the city, the rest away from everyone; weighted by district and the hour;
-- some on open ground (Map.findSpot). `roll` (0-1) stands in for the first roll (tests).
function Map.pickSite(roll: number?, ctx: any?): any
	local Pacing = require(script.Parent:WaitForChild("Pacing")) :: any
	local first = roll
	local P = Pacing.new(nil, function()
		if first then
			local r = first
			first = nil
			return r
		end
		return math.random()
	end)
	local x = ctx or {}
	if not x.players then
		x.players = {}
		pcall(function()
			for _, player in game:GetService("Players"):GetPlayers() do
				local ch = player.Character
				local root = ch and ch:GetAttribute("HunterLive") and ch:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and root.Position.Y > -200 then
					table.insert(x.players, root.Position)
				end
			end
		end)
	end
	return Pacing.pickSite(P, Map, x) or Map.sites[math.random(1, #Map.sites)]
end

-- THE CITY'S PIECES FOR A PLACE APART (server/HunterLive/ChildhoodPlace: the street you grew up in). The same
-- buildings, lamps, cars and street furniture; always with a parent of its own.
Map.kit = { part = part, deco = deco, role = role, covered = covered, model = model, sign = signText, streetLamp = streetLamp, tree = tree, car = car, building = building,
	busStop = busStop, hydrant = hydrant, bin = bin, vending = vending, planter = planter, cone = cone, bench = bench, banner = banner, container = container, faces = FACES, normals = FACE_NORMAL }
-- fn builds with them: none of it goes on the city's own lists (its shelters, its shops, its lamps), and the
-- same seed makes the same street. What it listed comes back with fn's answer.
function Map.apart(seed: number, fn: () -> any): (any, any)
	local LISTS = { "shelters", "lights", "buildings", "shops", "seats", "vendings", "stalls", "signals", "obstacles" }
	local was, own = {}, {}
	for _, k in LISTS do
		was[k], own[k] = Map[k], {}
		Map[k] = own[k]
	end
	local dice, ground, n, cars = rng, groundModel, serial, carCount
	rng, groundModel, carCount = Random.new(seed), nil, seed
	local ok, out = pcall(fn)
	rng, groundModel, serial, carCount = dice, ground, n, cars
	for _, k in LISTS do
		Map[k] = was[k]
	end
	if not ok then
		error(out, 0)
	end
	return out, own
end

return Map
