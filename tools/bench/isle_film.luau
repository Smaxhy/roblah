--[[
	AN ISLAND'S FILMS AS PICTURES (client/SaltwindFilm; ISLE=jeju: client/JejuFilm), on the real island as a client holds it from there:
		lune run tools/bench/isle_film -- <outdir> crossing [seconds...]
		GARB_PKL=... <venv with bpy>/bin/python tools/front/film.py <outdir> <out.png> --across 3 --kit 400
	With no moments named: twelve, evenly. LOW=1: on a weak device. FRIENDS=n: that many players with you.
	The end's two (home, away): WHO=ros,birk,... for who lived, MORE=n for how many others.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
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
local OUT, FILM = args[1], args[2] or "crossing"
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = "laptop", loud = true })
Dump.kit(env)
Loader.globals.OverlapParams = Loader.globals.OverlapParams or { new = function()
	return {}
end }
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
local ISLE = process.env.ISLE or "saltwind"
local I = Loader.require(server.HunterLive[if ISLE == "jeju" then "Jeju" else "SaltwindIsland"])
local Story = Loader.require(env.shared.Games.BitLeveling.IslandStory)
Loader.require(env.shared.Games.BitLeveling.IslandArcs).light(Loader.require(env.shared.Hunter.WorldMoods)) -- (each act's own light)
local T, F = Story.ARC[ISLE], Story.ARC[ISLE].films[FILM]
assert(F, "no such film")

local world = roblox.Instance.new("Folder")
world.Name = "World"
world.Parent = env.workspace
local root = roblox.Instance.new("Model")
root.Name = "Island_" .. ISLE
root.Parent = world
local origin = V(0, 0, 0)
local B = Land.builder(root, origin)
I.build(B, function() end)
-- (what is always there for whoever is on the island: IslandArcs. The rest only where you stand)
local ALWAYS = { Land = true, Cliffs = true, Sea = true, Offing = true, Horizon = true, Reef = true, Peak = true, Crater = true, Tide = true, Banks = true }
local NEAR = if ISLE == "jeju" then { crossing = {}, grey = { Paths = true, Village = true, Harbour = true, Grandfathers = true, Grandfather1 = true, Shore = true, Orchard = true }, stair = { Paths = true, Village = true, Grandfathers = true, Grandfather1 = true, Stair = true, Slopes = true }, home = { Harbour = true, Shore = true, Village = true, Grandfather1 = true, Paths = true, Green = true, Coast = true }, away = { Harbour = true, Shore = true, Village = true, Coast = true, Grandfather1 = true, Grandfather2 = true, Grandfather5 = true, Cape = true } } else { crossing = {}, tide = { Harbour = true, Drowned = true, Town = true, Coast = true, Shore = true }, wings = { HiveFace = true, GlassGate = true, Glasswood = true, Crown = true }, home = { Harbour = true, Town = true, Shore = true, Coast = true }, away = { Harbour = true, Town = true, Shore = true, Coast = true } }
for _, m in root:GetChildren() do
	if not (ALWAYS[m.Name] or NEAR[FILM][m.Name]) then
		m:Destroy()
	end
end
-- (a mesh stands where a part of the kit is meant to be: shown, for the picture)
local function showKit(at: any)
	for _, d in at:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("WorldRole") and d.Transparency >= 1 then
			d.Transparency = 0
		end
	end
end
local ride = T.ride
local keel = CF.new(ride.at[1], ride.at[2], ride.at[3])
B.group("RideBoat")
Loader.require(env.shared.Hunter.IslandBoat).build(B, keel, { hull = roblox.Color3.fromRGB(table.unpack(ride.hull or { 58, 104, 150 })), trim = roblox.Color3.fromRGB(table.unpack(ride.trim or { 240, 238, 230 })), name = ride.boat, deck = ride.deck })
for _, q in ride.boxes or {} do
	Loader.require(env.shared.Hunter.IslandBoat).box(root:FindFirstChild("RideBoat"), keel * CF.new(q[1], ride.deck, q[2]) * CF.Angles(0, q[4], 0), q[3])
end
showKit(root)

local Actors, Cine = env.load("Actors"), env.load("Cinematics")
if process.env.LOW then
	pcall(function()
		env.load("Graphics").applied = "low"
	end)
end
local cast, extras = {}, {}
local function person(o: any, at: any): any
	local a = Actors.person(world, o)
	a:place(at)
	table.insert(cast, a)
	return a
end
local where = { stair = CF.new(-56, 34, 396), grey = CF.new(10, 10, 640), crossing = keel * CF.new(0, ride.deck, -4), tide = CF.new(60, 5, 700), wings = CF.new(138, 60, -60), home = if ISLE == "jeju" then CF.new(0, 8, 768) else CF.new(60, 5, 812), away = if ISLE == "jeju" then CF.new(0, 8, 768) else CF.new(60, 5, 812) }
local me = person({ name = "Tester", preset = "commander", weapon = { base = "moonlit_katana", stars = 4 }, rank = 6, class = "assassin" }, where[FILM])
local players = { env.services.Players.LocalPlayer }
local function body(a: any): any
	local hum = a.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	hum.Parent = a.model
	hum.Health = 100
	return a.model
end
players[1].Character = body(me)
for i = 1, tonumber(process.env.FRIENDS or "2") or 0 do
	local a = person({ name = "Friend" .. i, preset = ({ "vanguard", "ranger", "healer" })[i] or "vanguard", weapon = { base = ({ "sunforged_greatsword", "sunfire_longbow", "sage_staff" })[i] or "moonlit_katana" }, rank = 6 }, where[FILM] * CF.new(i * 4 - 6, 0, 5))
	table.insert(players, { Character = body(a), UserId = 100 + i, DisplayName = "Friend", Name = "Friend" .. i })
end
env.services.Players.GetPlayers = function()
	return players
end
env.settle(cast)
for _, make in { "double", "monster", "person" } do
	local f = Actors[make]
	Actors[make] = function(...)
		local a = f(...)
		if a then
			table.insert(extras, a)
		end
		return a
	end
end
local cam = env.camera
cam.FieldOfView = 70
local eye = me.root.CFrame.Position + V(0, 4, 12)
cam.CFrame = Stage.CF.lookAt(eye, me.root.CFrame.Position)
Cine.configure({
	root = env.workspace, clock = function()
		return env.now
	end, cast = function()
		return nil
	end, walking = function()
		return true
	end, where = function()
		return "city"
	end, settings = function()
		return { cutscenes = "full" }
	end,
})
local data = { kind = "islandFilm", film = FILM, story = ISLE, title = F.title, sub = F.sub, kicker = F.kicker, rank = 6, hold = F.seconds, origin = { 0, 0, 0 }, boat = { keel.X, keel.Y, keel.Z }, bench = true }
-- (the end: WHO=ros,birk,min lived; MORE=n others)
if FILM == "home" or FILM == "away" then
	data.who, data.more, data.light, data.bell = string.split(process.env.WHO or (if ISLE == "jeju" then "baek,boram,ko,oh,pil,sun,yuna" else "ros,birk,min,maud,tilda,hollis,corin"), ","), tonumber(process.env.MORE or "6"), true, true
	data.sub = string.format(F.sub, if ISLE == "jeju" then 18 else 51)
	data.sixth, data.cloud = process.env.SIXTH ~= "0", process.env.CLOUD ~= "0"
end
local moments = {}
for k = 0, 11 do
	table.insert(moments, F.seconds * (k + 0.4) / 12)
end
if #args > 2 then
	moments = {}
	for i = 3, #args do
		table.insert(moments, tonumber(args[i]))
	end
end
table.sort(moments)
if FILM == "grey" then
	local q = T.grey.girl
	data.girl = { q[1], I.land().floor(q[1], q[2]), q[2] } -- (the server says how high she stands)
end
print("plays", Cine.play(data))
local cur = Cine.current()
assert(cur, "nothing plays")
print("length", cur.length)
local mood = env.lighting
local t, n, slow = 0, 0, 0
for _, m in moments do
	while t < m and Cine.showing() do
		local c0 = os.clock()
		env.step(1 / 30)
		slow = math.max(slow, os.clock() - c0)
		t += 1 / 30
	end
	for i = #extras, 1, -1 do
		if extras[i].dead or not extras[i].model.Parent then
			table.remove(extras, i)
		end
	end
	env.settle(extras)
	if not Cine.showing() then
		print("over at", t, Cine.guard().last)
		break
	end
	n += 1
	local set = env.load("WorldLight").sceneMood()
	if set then
		mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient, mood.ExposureCompensation = set.clock, set.brightness, set.ambient, set.outdoor, set.exposure
		local air = mood:FindFirstChildOfClass("Atmosphere") or roblox.Instance.new("Atmosphere")
		air.Parent = mood
		air.Density, air.Haze, air.Color = set.air.density, set.air.haze, set.air.color
		-- (as client/WorldLight closes the sky)
		local ground = env.workspace:FindFirstChildOfClass("Terrain")
		local cloud = ground:FindFirstChildOfClass("Clouds") or roblox.Instance.new("Clouds")
		cloud.Parent = ground
		cloud.Cover, cloud.Color = set.cover or 0.44, set.cloud or roblox.Color3.fromRGB(255, 248, 238)
	end
	for _, c in env.workspace:GetChildren() do
		if string.sub(c.Name, 1, 9) == "Cinematic" then
			showKit(c)
		end
	end
	local name = string.format("%s_%02d", FILM, n)
	local f = Dump.write(env, string.format("%s/%s.json", OUT, name), { w = 640, h = 360 })
	Dump.gui(env, string.format("%s/%s.gui.json", OUT, name), name)
	print(name, string.format("%.2f", t), #f.parts, #f.rigs, #f.lights)
end
print(string.format("slowest step %.1f ms", slow * 1000))
for i, e in env.errors or {} do
	if i < 8 then
		print("ERR", e)
	end
end
for i, e in env.warnings do
	if i < 12 then
		print("WARN", e)
	end
end
