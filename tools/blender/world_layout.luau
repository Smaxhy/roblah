--[[
	THE WORLD'S PART LAYOUTS FOR BLENDER (tools/blender/world.py and preview.py world read this):
	the live city (server/HunterLive/Map), every dungeon place (server/HunterLive/DungeonBuilder,
	three rooms with its boss) and the sparring hall (server/HunterLive/Arena.build), built by the
	game's own builders on real Roblox instance types, as JSON. Each part: its name, its world-kit
	attributes (WorldRole, WorldTurn, WorldCover, WorldHost), size, CFrame, colour, material, shape,
	transparency and which parent it's in (the kit hides a WorldCover part by the meshes of its
	own parent's parts); every light; the cameras the previews render from (the dungeons' are
	tools/blender/dump_layout.luau's own: before and after pictures line up).
		lune run tools/blender/world_layout.luau                 -> tools/blender/out/world_layout.json
		lune run tools/blender/world_layout.luau -- sizes         the sizes each role is built at, printed
		lune run tools/blender/world_layout.luau -- pieces OUT    every mesh of the world kit, and the size it is
		                                                          most often laid at (tools/blender/fit_props.py)
	Also: per role, how many parts play it and the sizes they come in (the meshes are modelled
	at those sizes: tools/blender/world.py REF).
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	Random = RandomStub,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Monsters = Loader.require(server.HunterLive.Monsters)
local Map = Loader.require(server.HunterLive.Map)
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Arena = Loader.require(server.HunterLive.Arena)
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	end
	if p:IsA("Part") then
		return tostring(p.Shape.Name)
	end
	return "Block"
end
-- a part's CFrame (in Roblox, setting Position moves the CFrame; @lune/roblox keeps them apart,
-- and the city places many parts by Position)
local function cframeOf(p)
	local cf = p.CFrame
	local ok, pos = pcall(function()
		return p.Position
	end)
	if ok and typeof(pos) == "Vector3" and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
		return CF.new(pos) * (cf - cf.Position)
	end
	return cf
end
local function rgb(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

-- every role's sizes (as its mesh sees them: a quarter WorldTurn swaps X and Z)
local census: { [string]: any } = {}
local WorldKit = Loader.require(shared.Hunter.WorldKit)
local piecesTo = table.find(process.args, "pieces")
local pieces: any = if piecesTo then {} else nil
local function note(p)
	local role = p:GetAttribute("WorldRole")
	if type(role) ~= "string" then
		return
	end
	for _, piece in pieces and WorldKit.pieces(p) or {} do
		local _, size = WorldKit.frameOf(p)
		local z = V3.new(size.X * piece.s.X, size.Y * piece.s.Y, size.Z * piece.s.Z)
		local have = pieces[piece.mesh] or { count = 0, sizes = {} }
		pieces[piece.mesh] = have
		have.count += 1
		table.insert(have.sizes, { z.X, z.Y, z.Z })
	end
	local s = p.Size
	local turn = p:GetAttribute("WorldTurn")
	if type(turn) == "number" and math.floor(turn / 90 + 0.5) % 2 == 1 then
		s = V3.new(s.Z, s.Y, s.X)
	end
	local c = census[role] or { count = 0, sizes = {}, shapes = {} }
	census[role] = c
	c.count += 1
	local key = string.format("%.1f %.1f %.1f", s.X, s.Y, s.Z)
	c.sizes[key] = (c.sizes[key] or 0) + 1
	c.shapes[shapeOf(p)] = true
end

-- a place's parts and lights (parents numbered: the kit's WorldCover is by parent)
local function dumpParts(root)
	local out, lights = {}, {}
	local parents: { [any]: number } = {}
	local nextId = 0
	for _, p in root:GetDescendants() do
		local sm = if p:IsA("BasePart") then p:FindFirstChildOfClass("SpecialMesh") else nil
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not (sm and sm.Scale.Magnitude < 0.02) then
			note(p)
			local role = p:GetAttribute("WorldRole")
			if p.Transparency < 0.97 or role ~= nil then
				local parent = p.Parent
				if parents[parent] == nil then
					nextId += 1
					parents[parent] = nextId
				end
				table.insert(out, {
					name = p.Name,
					mesh = if sm then sm.MeshType.Name else nil,
					size = { p.Size.X, p.Size.Y, p.Size.Z },
					cf = { cframeOf(p):GetComponents() },
					color = rgb(p.Color),
					material = p.Material.Name,
					shape = shapeOf(p),
					transparency = p.Transparency,
					castShadow = p.CastShadow,
					parent = parents[parent],
					role = role,
					turn = p:GetAttribute("WorldTurn"),
					cover = p:GetAttribute("WorldCover"),
					host = p:GetAttribute("WorldHost"),
					roof = p:GetAttribute("Roof"),
					sky = p:FindFirstAncestor("Sky") ~= nil or nil,
				})
			end
		elseif p:IsA("PointLight") or p:IsA("SpotLight") or p:IsA("SurfaceLight") then
			local host = p.Parent
			if host and host:IsA("BasePart") and p.Enabled and p.Brightness > 0.01 then
				local at = cframeOf(host).Position
				table.insert(lights, { pos = { at.X, at.Y, at.Z }, color = { p.Color.R, p.Color.G, p.Color.B }, range = p.Range, brightness = p.Brightness, spot = p:IsA("SpotLight") or nil })
			end
		end
	end
	return out, lights
end

local function cam(from, to, fov)
	-- (built from its axes: lune's own CFrame.lookAt turns some directions the wrong way)
	local back = (from - to).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	return { cf = { CF.fromMatrix(from, right, back:Cross(right), back):GetComponents() }, fov = fov or 70 }
end

local places = {}

-- ── the city ────────────────────────────────────────────────────────────────
do
	local root = I.new("Folder")
	local city = Map.build(root)
	local parts, lights = dumpParts(city)
	-- (the big city: Map.marks and the districts say where things are; `density` thins the
	-- haze for the views that look across the whole city)
	local L = Map.marks
	local plaza = L.plaza
	local hq = L.hq_entrance
	local edge = Map.BLOCK / 2
	local market = L.market_gate
	local shops = Map.blockCenter(3, 5)
	local guild = Map.blockCenter(12, 1)
	local bridge = L.grand_bridge
	local tv = L.tv_tower
	local R = Map.RIVER
	local views = {
		{ id = "overview", cam = cam(V3.new(-160, 2300, 2050), V3.new(0, 0, 60), 55), size = { 1400, 1000 }, density = 0.012 },
		{ id = "aerial", cam = cam(plaza + V3.new(-640, 420, 760), plaza + V3.new(60, 40, -140), 55), size = { 1280, 720 }, density = 0.02 },
		{ id = "skyline", cam = cam(V3.new(bridge.X - 130, 6, R.z1 - 14), V3.new(bridge.X - 20, 130, plaza.Z - 200), 62), size = { 1280, 720 }, density = 0.025 },
		{ id = "plaza", cam = cam(hq + V3.new(-60, 7, -22), plaza + V3.new(10, 26, -90), 70), size = { 960, 540 } },
		{ id = "association", cam = cam(hq + V3.new(40, 6, -70), hq + V3.new(-6, 30, 10), 70), size = { 960, 540 } },
		{ id = "market", cam = cam(market + V3.new(30, 7, 4), market + V3.new(-200, 10, 0), 70), size = { 960, 540 } },
		{ id = "street", cam = cam(shops + V3.new(edge + 19, 6, edge + 30), shops + V3.new(edge - 6, 22, -30), 70), size = { 960, 540 } },
		{ id = "guild", cam = cam(Map.crossing(12, 3) + V3.new(-8, 7, 34), guild + V3.new(10, 150, 0), 72), size = { 960, 540 }, density = 0.03 },
		{ id = "bridge", cam = cam(V3.new(bridge.X - 150, R.promY + 6, (R.wall0 + R.water0) / 2), V3.new(bridge.X, 40, bridge.Z + 20), 70), size = { 960, 540 }, density = 0.03 },
		{ id = "harbor", cam = cam(L.harbor_cranes + V3.new(-260, -50, 260), L.harbor_cranes + V3.new(60, -40, -160), 66), size = { 960, 540 }, density = 0.03 },
		{ id = "park", cam = cam(tv + V3.new(-260, 14, -170), tv + V3.new(0, 150, 0), 70), size = { 960, 540 }, density = 0.03 },
		{ id = "expressway", cam = cam(V3.new(-300, 8, Map.crossing(0, Map.EXPRESSWAY.row).Z + 60), V3.new(200, 36, Map.crossing(0, Map.EXPRESSWAY.row).Z), 70), size = { 960, 540 }, density = 0.03 },
	}
	table.insert(places, { id = "city", kind = "city", parts = parts, lights = lights, views = views, outdoor = true })
	print(string.format("  city       %4d parts %3d lights", #parts, #lights))
end

-- ── the sparring hall ────────────────────────────────────────────────────────
do
	local model, center = Arena.build(V3.new(0, 0, 0), false)
	local parts, lights = dumpParts(model)
	local views = {
		{ id = "hall", cam = cam(center + V3.new(-40, 9, 46), center + V3.new(14, 6, -20), 70), size = { 960, 540 } },
		{ id = "rack", cam = cam(center + V3.new(24, 7, -24), center + V3.new(34, 5, -57), 70), size = { 960, 540 } },
	}
	table.insert(places, { id = "hall", kind = "hall", parts = parts, lights = lights, views = views })
	print(string.format("  hall       %4d parts %3d lights", #parts, #lights))
	model:Destroy()
end

-- ── the dungeons (the same builds and cameras as dump_layout.luau -- dungeon) ──
local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
local PACK = { cavern = "goblin", mine = "kobold", nest = "spider", fort = "orc", crypt = "skeleton", ruin = "lizardman", grove = "dire_wolf", ice = "frost_wolf", forge = "dwarf_axeguard", hive = "ant_soldier", throne = "demon_soldier", snowfield = "ice_elf_hunter", ridge = "harpy", lair = "dragonkin_drakeling", street = "dire_wolf" }
-- (the other places, DungeonTypes: their own boss at the lowest rank they open at, their monsters)
for _, t in DB.Types.list do
	if not BOSS[t.id] and t.ranks and t.ranks[1] then
		BOSS[t.id] = DB.Types.bossFor(t.id, t.ranks[1], false)
	end
	if not PACK[t.id] and t.ranks and t.ranks[1] then
		PACK[t.id] = DB.monstersFor(t.id, t.ranks[1])[1]
	end
end
Monsters.MESH_LAYOUT = false
for _, theme in DB.themes do
	local world = I.new("Model")
	local street = theme == "street"
	local stages = if street then { { kind = "break" } } else { { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = BOSS[theme] } }
	local rank = if BOSS[theme] and BossScenes.bosses[BOSS[theme]] then BossScenes.bosses[BOSS[theme]].rank else 4
	local layout = DB.build({ theme = theme, rank = rank, seed = 7, origin = V3.new(0, 0, 0), parent = world, stages = stages })
	local actors = I.new("Model")
	actors.Name = "Actors"
	actors.Parent = world
	local function bounds(model): (number, number)
		local lo, hi = math.huge, -math.huge
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local h = d.Size / 2
				for sx = -1, 1, 2 do
					for sy = -1, 1, 2 do
						for sz = -1, 1, 2 do
							local y = (d.CFrame * V3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y
							lo, hi = math.min(lo, y), math.max(hi, y)
						end
					end
				end
			end
		end
		return hi - lo, lo
	end
	local function stand(model, root, pos, yaw, k, lift)
		local rootCf = root.CFrame
		local rel = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(rel, { d, rootCf:ToObjectSpace(d.CFrame) })
			end
		end
		local _, lo = bounds(model)
		local feet = (rootCf.Position.Y - lo) * k
		local to = CF.new(pos + V3.new(0, feet + (lift or 0), 0)) * CF.Angles(0, yaw, 0)
		for _, e in rel do
			local d, r = e[1], e[2]
			d.Size = d.Size * k
			d.CFrame = to * (CF.new(r.Position * k) * (r - r.Position))
		end
		model.Parent = actors
	end
	local function hunter(class, pos, yaw)
		local n = 0
		local function rnd(a, b)
			n += 1
			return a + (n * 7 + #class) % math.max(1, b - a + 1)
		end
		local look = Looks.random(rnd, { class = class })
		local preset = Looks.classPreset(class, rank)
		look = Looks.clean(if preset then Looks.applyPreset(look, preset) else look)
		local weapon = nil
		for _, w in Weapons.list do
			if w.class == class and w.grade == rank then
				weapon = { base = w.id, stars = 1, shiny = false }
				break
			end
		end
		local model = R6Rig.build(look, { name = "Hunter", npc = true, weapon = weapon or false, rank = rank })
		stand(model, model:FindFirstChild("HumanoidRootPart"), pos, yaw, 1)
	end
	local function monster(kind, pos, tall, hover)
		if not Monsters.DEFS[kind] then
			return
		end
		local model = Monsters.build(kind)
		local k = if tall then tall / math.max(0.5, (bounds(model))) else 1
		stand(model, model.PrimaryPart, pos, math.pi, k, hover)
	end
	local e = layout.entry.Position
	hunter("fighter", V3.new(e.X - 3, e.Y - 3, e.Z - 14), 0)
	local first = layout.rooms[1]
	for k = 1, math.min(5, #first.spawns) do
		monster(PACK[theme] or "goblin", first.spawns[k * 2])
	end
	local last = layout.rooms[#layout.rooms]
	local scene = BossScenes.bosses[BOSS[theme] or ""]
	if last.bossSpot and scene then
		monster(scene.kind, last.bossSpot, scene.tall, scene.hover)
		hunter("mage", last.bossSpot + V3.new(9, 0, 34), 0)
	end
	local function entryView(room, x)
		local z = room.center.Z + room.size.Y / 2
		return cam(V3.new(x, room.floorY + 6, z - 9), V3.new(0, room.floorY + 7, z - room.size.Y * 0.75))
	end
	local zNear = first.center.Z + first.size.Y / 2
	local zFar = last.center.Z - last.size.Y / 2
	local mid = V3.new(0, 0, (zNear + zFar) / 2)
	local length = zNear - zFar + 30
	local high = length / 2 / math.tan(math.rad(25)) / (1500 / 560) * 1.06 + 46
	local widest = 0
	for _, room in layout.rooms do
		widest = math.max(widest, room.size.X)
	end
	high = math.max(high, (widest + 30) / 2 / math.tan(math.rad(25)))
	local topCf = CF.fromMatrix(mid + V3.new(0, high, 0), V3.new(0, 0, -1), V3.new(-1, 0, 0), V3.new(0, 1, 0))
	local views = {
		{ id = "top", cam = { cf = { topCf:GetComponents() }, fov = 50 }, size = { 1500, 560 }, top = true },
		{ id = "entry", cam = entryView(first, 5), size = { 960, 540 } },
	}
	if #layout.rooms >= 3 then
		table.insert(views, { id = "hall", cam = entryView(layout.rooms[2], -6), size = { 960, 540 } })
	end
	if last.bossSpot then
		local z = last.center.Z + last.size.Y / 2
		table.insert(views, { id = "boss", cam = cam(V3.new(7, last.floorY + 6, z - 8), last.bossSpot + V3.new(0, (scene and scene.tall or 14) * 0.55, 0)), size = { 960, 540 } })
	elseif street then
		table.insert(views, { id = "boss", cam = cam(V3.new(-8, 6, last.center.Z + 10), V3.new(0, 12, last.center.Z - last.size.Y / 2)), size = { 960, 540 } })
	end
	local parts, lights = dumpParts(world)
	table.insert(places, { id = theme, kind = "dungeon", parts = parts, lights = lights, views = views, outdoor = DB.describe(theme).outdoors, count = layout.parts })
	print(string.format("  %-10s %4d parts %3d lights (%d built)", theme, #parts, #lights, layout.parts))
	world:Destroy()
end

-- the census: per role, its count and its sizes, most common first
local roles = {}
for role, c in census do
	local list = {}
	for key, n in c.sizes do
		local x, y, z = string.match(key, "(%S+) (%S+) (%S+)")
		table.insert(list, { tonumber(x), tonumber(y), tonumber(z), n })
	end
	table.sort(list, function(a, b)
		return a[4] > b[4]
	end)
	local shapes = {}
	for s in c.shapes do
		table.insert(shapes, s)
	end
	table.sort(shapes)
	roles[role] = { count = c.count, sizes = { table.unpack(list, 1, math.min(#list, 24)) }, kinds = #list, shapes = shapes }
end

if piecesTo then
	-- (the middle one by how big it is)
	local out = {}
	for name, c in pieces do
		table.sort(c.sizes, function(a, b)
			return a[1] * a[2] * a[3] < b[1] * b[2] * b[3]
		end)
		out[name] = { count = c.count, size = c.sizes[(#c.sizes + 1) // 2] }
	end
	fs.writeFile(process.args[piecesTo + 1], serde.encode("json", out))
	return
end

if table.find(process.args, "sizes") then
	local names = {}
	for r in roles do
		table.insert(names, r)
	end
	table.sort(names)
	for _, r in names do
		local c = roles[r]
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		for _, s in c.sizes do
			for k = 1, 3 do
				lo[k], hi[k] = math.min(lo[k], s[k]), math.max(hi[k], s[k])
			end
		end
		local top = c.sizes[1]
		print(string.format("%-22s %4d  %-9s  most %5.1f %5.1f %5.1f   x %5.1f-%-5.1f y %5.1f-%-5.1f z %5.1f-%-5.1f", r, c.count, table.concat(c.shapes, ","), top[1], top[2], top[3], lo[1], hi[1], lo[2], hi[2], lo[3], hi[3]))
	end
	return
end

if not fs.isDir("tools/blender/out") then
	fs.writeDir("tools/blender/out")
end
fs.writeFile("tools/blender/out/world_layout.json", serde.encode("json", { roles = roles, places = places }, false))
local n = 0
for _ in roles do
	n += 1
end
print(string.format("wrote tools/blender/out/world_layout.json: %d places, %d roles", #places, n))
