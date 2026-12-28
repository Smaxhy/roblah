--[[
	CHESTS, WEAPON CASES AND CRYSTALS AS A PLAYER SEES THEM, inside a real Gate's hall, for tools/front/film.py:
		lune run tools/bench/chest_view -- <outdir> row|boss|open|plain [design,design]
		<venv>/bin/python tools/front/film.py <outdir> <out.png> --across 3
	row: every design side by side on the floor of a hall     boss: the boss's hall, from the way in, up to it, open
	open: one opening in six frames                           plain: the same where the place builds no meshes
	drops: weapon boxes and crystals of every rank, and the vein     case: a box comes down, stands up, opens (RANK)
	break: a crystal, a vein, taken          stones: the crystals a place is built with (THEME=mine)
	THEME=crypt   RANK=4   PRIZE=w_moonlit_katana_4   PLAIN=1: no meshes   GRADE=5: how good what is in it is
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox") :: any
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, WHAT = args[1], args[2] or "row"
local THEME, RANK = process.env.THEME or "crypt", tonumber(process.env.RANK) or 4
local PLAIN = process.env.PLAIN ~= nil or WHAT == "plain"
local clock = 0
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return clock
end)
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = "pc", loud = true })
Dump.kit(env)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Hunter = env.shared.Hunter
local Looks = Loader.require(Hunter.ChestLooks)
local Codec = Loader.require(Hunter.KitCodec)
local Moods = Loader.require(Hunter.WorldMoods)
local Stand = Loader.require(server.HunterLive.ChestStand)
local DB = Loader.require(server.HunterLive.DungeonBuilder)

-- ── the meshes, as files for the drawer ──
local function r4(x: number): number
	return math.floor(x * 1e4 + 0.5) / 1e4
end
local wrote: { [string]: string } = {}
local function file(name: string): string
	if not wrote[name] then
		local m = Looks.mesh(name)
		local v, c, t = {}, {}, {}
		for k = 0, m.nv - 1 do
			local x, y, z = Codec.position(m, k)
			table.insert(v, r4(x))
			table.insert(v, r4(y))
			table.insert(v, r4(z))
		end
		for k = 0, m.nt - 1 do
			local col = m.colours[buffer.readu8(m.which, k) + 1] or { 200, 200, 200 }
			for q = 1, 3 do
				table.insert(c, col[q])
				table.insert(t, buffer.readu32(m.tri, k * 12 + (q - 1) * 4))
			end
		end
		fs.writeDir(Dump.meshes)
		wrote[name] = Dump.meshes .. "/" .. name .. ".json"
		fs.writeFile(wrote[name], serde.encode("json", { v = v, t = t, c = c }))
	end
	return wrote[name]
end
local function give(id: string)
	if PLAIN or Looks.pieces(id) then
		return
	end
	local list = {}
	for _, m in Looks.design(id).meshes do
		local p = roblox.Instance.new("Part")
		p.Name = "Mesh"
		p.Size, p.Color, p.Material, p.Transparency = m.size, m.colour, Looks.MATERIAL[m.kind], m.clear
		p.Anchored = true
		p:SetAttribute("ShotMesh", file(m.mesh))
		table.insert(list, { part = p, joint = m.joint, cf = CF.new(m.at), slot = m.slot, colour = m.colour })
	end
	Looks.give(id, list)
end

-- ── the hall ──
local gates = roblox.Instance.new("Folder")
gates.Name = "Dungeons"
gates.Parent = env.workspace
local stages = DB.plan({ theme = THEME, kind = "raid", rank = RANK, seed = 7, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss" } } })
local layout = DB.build({ theme = THEME, rank = RANK, seed = 7, origin = V(0, 0, 0), parent = env.workspace, stages = stages })
local rooms = {}
for i, l in layout.rooms do
	table.insert(rooms, { index = i, layout = l })
end
local inst = { rank = RANK, rooms = rooms, layout = layout }
local tint = layout.model:GetAttribute("RoomTint")
do
	local L, m = env.lighting, Moods.dungeon(THEME, tint)
	L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient, L.ExposureCompensation = m.clock, m.brightness, m.ambient, m.outdoor, m.exposure
	for _, c in L:GetChildren() do
		c:Destroy()
	end
	local air = roblox.Instance.new("Atmosphere")
	air.Color, air.Density, air.Haze = m.air.color, m.air.density, m.air.haze
	air.Parent = L
	local g = roblox.Instance.new("ColorCorrectionEffect")
	g.TintColor, g.Brightness, g.Contrast, g.Saturation = m.grade.tint, m.grade.brightness, m.grade.contrast, m.grade.saturation
	g.Parent = L
	for _, d in layout.model:GetDescendants() do
		if d:IsA("Light") then
			d.Brightness = math.min(d.Brightness * m.lamp, m.lampMost)
			d.Range = math.min(d.Range * 0.95, m.lampRange)
		end
	end
end
local cam = env.camera
cam.FieldOfView = 70
local function look(from: any, to: any)
	cam.CFrame = Stage.CF.lookAt(from, to)
end
local count = 0
local me: any = nil
local function frame(name: string)
	count += 1
	env.settle({ me })
	Dump.write(env, string.format("%s/%02d_%s.json", OUT, count, name))
end

local CHESTS = { "room1", "room2", "room3", "room4", "room5", "room6", "boss", "enchanted", "hollow", "red" }
local list = if args[3] then string.split(args[3], ",") else CHESTS
for _, id in list do
	if Looks.has(id) then
		give(id)
	end
end
give("shard1")
if WHAT == "drops" or WHAT == "case" or WHAT == "break" then
	for i = 1, 6 do
		give(Looks.crystal(i))
		give(Looks.case(i))
	end
	give("vein")
end
local liveFolder = roblox.Instance.new("Folder")
liveFolder.Name = "BitLevelingLive"
liveFolder.Parent = env.workspace
local fell = roblox.Instance.new("Folder")
fell.Name = "Crystals"
fell.Parent = liveFolder
local function put(id: string, at: any, floorY: number): any
	local rank = tonumber(string.match(id, "^room(%d)$"))
	local i = table.clone(inst)
	i.rank = rank or RANK
	return Stand.chest(i, at, floorY, id == "boss", if table.find(Looks.RARE, id) then id else nil, gates)
end

local Show = env.load("ChestShow")
local Actors = env.load("Actors")
local CombatFx = env.load("CombatFx")
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = env.workspace
pcall(function()
	CombatFx.init({ root = fxRoot, me = 1 })
end)
me = Actors.person(env.workspace, { name = "Tester", preset = "commander", weapon = { base = "moonlit_katana", stars = 4 }, rank = 3, class = "fighter" })
local player = env.services.Players.LocalPlayer
player.Character = me.model
if not env.services.Players.GetPlayers then
	env.services.Players.GetPlayers = function()
		return { player }
	end
end
-- (offline an instance is a new value each time it is asked for: found once, by hand)
local find, found = Show.look, false
Show.look = function() end
local function run(seconds: number)
	if not found then
		found = true
		find()
	end
	local n = math.max(1, math.floor(seconds * 60 + 0.5))
	for _ = 1, n do
		clock += 1 / 60
		Show.step(1 / 60)
		me:step(1 / 60)
		env.step(1 / 60)
	end
end

-- (taken: the one of that name goes)
local function gone(name: string)
	for model in table.clone(Show.all()) do
		if model.Name == name then
			Show.forget(model)
			model:Destroy()
		end
	end
end

local boss = nil
for _, r in layout.rooms do
	if r.bossSpot then
		boss = r
	end
end
if WHAT == "row" or WHAT == "plain" and not args[3] then
	-- (a hall with room for all of them)
	local r = boss or layout.rooms[1]
	local n = #list
	local wide = 9.5
	local z = r.center.Z
	me:place(CF.new(r.center.X, r.floorY, z + 14))
	for i, id in list do
		local row = if n > 5 then (i - 1) // 5 else 0
		local k = (i - 1) % 5
		local x = r.center.X + (k - (math.min(n, 5) - 1) / 2) * wide
		local m = put(id, V(x, r.floorY, z - row * 12), r.floorY)
		-- (all of them square to the lens)
		m:PivotTo(CF.new(m.PrimaryPart.CFrame.Position))
	end
	me:place(CF.new(r.center.X - wide * 2.7, r.floorY, z + 1))
	look(V(r.center.X, r.floorY + 10, z + 27), V(r.center.X, r.floorY + 1.5, z - 6))
	run(0.4)
	frame("row")
	cam.FieldOfView = 40
	for row = 0, if n > 5 then 1 else 0 do
		look(V(r.center.X + 6, r.floorY + 11, z - row * 12 + 34), V(r.center.X, r.floorY + 1.6, z - row * 12))
		run(0.1)
		frame("row" .. row + 1)
	end
elseif WHAT == "drops" then
	local r = boss or layout.rooms[1]
	local z = r.center.Z
	me:place(CF.new(r.center.X - 21, r.floorY, z))
	for i = 1, 6 do
		local x = r.center.X + (i - 3.5) * 6
		local box = Stand.case(i, V(x, r.floorY, z), fell)
		box.CFrame = CF.new(box.CFrame.Position)
		box:SetAttribute("Born", -100)
		Stand.crystal(i, V(x, r.floorY, z + 8), false, fell):SetAttribute("Born", -100)
	end
	Stand.crystal(5, V(r.center.X + 21, r.floorY, z + 8), true, fell):SetAttribute("Born", -100)
	Stand.vein(CF.new(r.center.X + 22, r.floorY, z), liveFolder)
	cam.FieldOfView = 40
	look(V(r.center.X + 3, r.floorY + 10, z + 42), V(r.center.X + 1, r.floorY + 1.6, z + 2))
	run(0.5)
	frame("all")
	look(V(r.center.X - 9, r.floorY + 6, z + 24), V(r.center.X - 9, r.floorY + 1.8, z + 2))
	run(0.1)
	frame("low")
	look(V(r.center.X + 11, r.floorY + 6, z + 26), V(r.center.X + 11, r.floorY + 1.8, z + 2))
	run(0.1)
	frame("high")
elseif WHAT == "case" then
	local r = boss or layout.rooms[1]
	local at = V(r.center.X, r.floorY, r.center.Z)
	me:place(Stage.CF.lookAt(at + V(-2.6, 0, 7), at))
	look(at + V(5, 6, 12), at + V(0, 2.4, 0))
	cam.FieldOfView = 52
	local c = Stand.case(RANK, at, fell)
	local cry = Stand.crystal(RANK, at + V(-4.6, 0, 1), false, fell)
	local now = env.workspace:GetServerTimeNow()
	c:SetAttribute("Born", now)
	cry:SetAttribute("Born", now)
	local t = 0
	for _, q in { { 0.24, "falls" }, { 0.55, "lies" }, { 0.8, "gets_up" }, { 1.6, "stands" } } do
		run(q[1] - t)
		t = q[1]
		frame(q[2])
	end
	local grade = tonumber(process.env.GRADE) or RANK
	local card = { case = Stand.card(c), rank = RANK, money = 4000, crystals = 3, list = { { kind = "item", id = process.env.PRIZE or "w_moonlit_katana_3", name = "Moonlit Katana", rank = grade } } }
	gone("WeaponCache")
	print("taken", Show.take(card, function()
		print("said")
	end))
	t = 0
	for _, q in { { 0.5, "light" }, { 0.75, "lid" }, { 1.0, "coins" }, { 1.25, "out" }, { Show.FLY + 0.12, "yours" }, { 2.6, "after" } } do
		local to = Show.BREATH[grade] + q[1]
		run(to - t)
		t = to
		frame(q[2])
	end
elseif WHAT == "break" then
	local r = boss or layout.rooms[1]
	local at = V(r.center.X, r.floorY, r.center.Z)
	me:place(Stage.CF.lookAt(at + V(-3, 0, 5), at))
	look(at + V(5, 6, 13), at + V(1, 1.6, 0))
	cam.FieldOfView = 52
	Stand.crystal(RANK, at, false, fell):SetAttribute("Born", -100)
	Stand.vein(CF.new(at + V(5, 0, -1)), liveFolder)
	run(0.4)
	frame("whole")
	gone("ManaCrystal")
	gone("CrystalVein")
	local Shards = env.load("Shards")
	for _, q in { 0.08, 0.18, 0.4 } do
		for _ = 1, math.floor(q * 60) do
			Shards.step(1 / 60)
		end
		run(1 / 60)
		frame("broken")
	end
elseif WHAT == "stones" then
	give("gem1")
	-- (as each client dresses them: client/WorldGlow)
	local Glow = env.load("WorldGlow")
	local at, big = {}, {}
	for _, d in layout.model:GetDescendants() do
		if d:IsA("BasePart") and Glow.kindOf(d) and string.find(d.Name, "Crystal", 1, true) then
			local kind = Glow.dress(d)
			if kind then
				table.insert(if d.Name == "GreatCrystal" then big else at, d.CFrame.Position)
			end
		end
	end
	print("stones", #at, "great", #big)
	cam.FieldOfView = 55
	for i, list in { big, at, at } do
		local p = list[math.max(1, math.floor(#list * (if i == 3 then 0.7 else 0.4)))]
		if p then
			local mid = nil
			for _, r in layout.rooms do
				if not mid or (V(r.center.X, 0, r.center.Z) - V(p.X, 0, p.Z)).Magnitude < (V(mid.X, 0, mid.Z) - V(p.X, 0, p.Z)).Magnitude then
					mid = V(r.center.X, r.floorY, r.center.Z)
				end
			end
			local way = (V(mid.X, 0, mid.Z) - V(p.X, 0, p.Z)).Unit
			local d = if i == 1 then 34 else 15
			look(p + way * d + V(0, if i == 1 then 2 else 3, 0), p)
			me:place(CF.new(V(p.X, mid.Y, p.Z) + way * (d - 5) + V(-way.Z, 0, way.X) * 4))
			run(0.2)
			frame("stones")
		end
	end
elseif WHAT == "boss" then
	local r = boss
	local near = r.near or V(r.center.X, r.floorY, r.center.Z + r.size.Y / 2)
	local at = V(r.center.X, r.floorY, r.center.Z)
	local m = put(list[1] == "room1" and "boss" or list[1], at, r.floorY)
	local way = (V(near.X, 0, near.Z) - V(at.X, 0, at.Z)).Unit
	for i, d in { 62, 30, 9 } do
		local p = at + way * d
		me:place(Stage.CF.lookAt(p, at))
		local side = V(-way.Z, 0, way.X)
		look(p + way * 12 + side * 3 + V(0, 7.5, 0), at + V(0, 2.5, 0))
		run(0.4)
		frame("boss_" .. d)
	end
	local _ = m
else
	local r = boss or layout.rooms[1]
	local id = if #list == 1 then list[1] else "room4"
	local at = V(r.center.X, r.floorY, r.center.Z)
	local m = put(id, at, r.floorY)
	local o = m.PrimaryPart.CFrame
	local front, side = o:VectorToWorldSpace(V(0, 0, 1)), o:VectorToWorldSpace(V(1, 0, 0))
	me:place(Stage.CF.lookAt(at + front * 7.5 - side * 2.2, at))
	local big = if id == "boss" then 1.35 else 1
	look(at + (front * 11.5 + side * 5 + V(0, 6.6, 0)) * big, at + V(0, 2.7, 0) * big)
	cam.FieldOfView = 58
	run(0.4)
	frame("shut")
	local grade = tonumber(process.env.GRADE) or 5
	local card = { chest = m:GetAttribute("ChestId"), rank = grade, money = 4000, crystals = 3, list = { { kind = "item", id = process.env.PRIZE or "w_moonlit_katana_3", name = "Moonlit Katana", rank = grade } } }
	local said = false
	print("taken", Show.take(card, function()
		said = true
	end))
	print("the thing", Show.at(at) and Show.at(at).show and Show.at(at).show.prize)
	local breath = Show.BREATH[grade]
	local t = 0
	for i, q in { { 0.42, "light" }, { 0.62, "lid" }, { 0.95, "coins" }, { 1.22, "rises" }, { Show.FLY + 0.1, "yours" } } do
		local to = breath + q[1]
		run(to - t)
		t = to
		frame(q[2])
	end
	run(1)
	print("said", said)
	frame("after")
end
print("frames", count)
