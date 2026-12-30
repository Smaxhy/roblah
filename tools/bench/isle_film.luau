--[[
	AN ISLAND'S FILMS AS PICTURES (client/SaltwindFilm; ISLE=jeju: client/JejuFilm; ISLE=kettlehorn: client/KettlehornFilm, with
	its skin and its lava as this client makes them, SKIN=0 without), on the real island as a client holds it from there:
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
local I = Loader.require(server.HunterLive[({ jeju = "Jeju", kettlehorn = "Kettlehorn" })[ISLE] or "SaltwindIsland"])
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
local wild = env.hunter("LandSkin").pack(root, origin) -- (what grows out there, before the far groups go)
-- (what is always there for whoever is on the island: IslandArcs. The rest only where you stand)
local ALWAYS = { Land = true, Cliffs = true, Sea = true, Offing = true, Horizon = true, Reef = true, Peak = true, Crater = true, Tide = true, Banks = true }
local KH = ISLE == "kettlehorn"
if KH then
	for _, name in { "Skillet", "Plug", "PourBridge", "Crust", "Lava", "Capes" } do
		ALWAYS[name] = true
	end
end
local NEAR = if KH then { crossing = {}, drum = { Lowharbor = true, Deep = true, Banks = true }, eruption = { Shore = true, Landing = true, Camp = true, Wild = true }, wakes = {}, rises = {}, climbs = {}, sleeps = {}, home = { Landing = true, Shore = true, Camp = true }, away = { Landing = true, Shore = true } } elseif ISLE == "jeju" then { crossing = {}, grey = { Paths = true, Village = true, Harbour = true, Grandfathers = true, Grandfather1 = true, Shore = true, Orchard = true }, stair = { Paths = true, Village = true, Grandfathers = true, Grandfather1 = true, Stair = true, Slopes = true }, home = { Harbour = true, Shore = true, Village = true, Grandfather1 = true, Paths = true, Green = true, Coast = true }, away = { Harbour = true, Shore = true, Village = true, Coast = true, Grandfather1 = true, Grandfather2 = true, Grandfather5 = true, Cape = true } } else { crossing = {}, tide = { Harbour = true, Drowned = true, Town = true, Coast = true, Shore = true }, wings = { HiveFace = true, GlassGate = true, Glasswood = true, Crown = true }, home = { Harbour = true, Town = true, Shore = true, Coast = true }, away = { Harbour = true, Town = true, Shore = true, Coast = true } }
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
for _, q in ipairs(ride.boxes or {}) do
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
if KH then
	where.drum, where.eruption, where.home, where.away = CF.new(0, 4, -700), CF.new(0, 12, 590), CF.new(0, 8, 730), CF.new(0, 8, 730)
	for _, id in { "wakes", "rises", "climbs", "sleeps" } do
		where[id] = CF.new(-4, 253, -80)
	end
end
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
-- KETTLEHORN: its ground's skin and its lava are this client's own meshes. A stand-in for Roblox's mesh maker writes
-- each to a file and gives a part that names it (Dump: "ShotMesh")
if KH then
	root:SetAttribute("Origin", V(0, 0, 0))
	root:SetAttribute("LavaT0", env.now - (tonumber(process.env.AT or "") or 5))
	if FILM == "eruption" or FILM == "wakes" or FILM == "rises" or FILM == "climbs" then
		root:SetAttribute("Drained", true)
	end
	if FILM == "sleeps" or FILM == "home" then
		root:SetAttribute("Asleep", true)
	end
	if FILM ~= "crossing" and FILM ~= "drum" then
		I.change(root, B)
		I.drain(root, 1)
		root:SetAttribute("Erupted", true)
	end
	if process.env.SKIN ~= "0" then
		local serde, count = require("@lune/serde"), 0
		local function r4(x: number): number
			return math.floor(x * 1e4 + 0.5) / 1e4
		end
		fs.writeDir(Dump.meshes)
		local assets: any = {}
		function assets:CreateEditableMesh()
			local em: any = { v = {}, c = {}, t = {}, tc = {}, lo = V(1e9, 1e9, 1e9), hi = V(-1e9, -1e9, -1e9) }
			function em:AddVertex(p)
				table.insert(em.v, p)
				em.lo, em.hi = em.lo:Min(p), em.hi:Max(p)
				return #em.v
			end
			function em:AddColor(c)
				table.insert(em.c, c)
				return #em.c
			end
			function em:AddTriangle(a, b, c)
				table.insert(em.t, { a, b, c })
				return #em.t
			end
			function em:SetFaceColors(f, q)
				local a, b, c = em.c[q[1]], em.c[q[2]], em.c[q[3]]
				em.tc[f] = { (a.R + b.R + c.R) * 85, (a.G + b.G + c.G) * 85, (a.B + b.B + c.B) * 85 }
			end
			local function nothing()
				return 1
			end
			em.AddNormal, em.AddUV, em.SetFaceNormals, em.SetFaceUVs, em.Destroy = nothing, nothing, nothing, nothing, nothing
			return em
		end
		function assets:CreateDataModelContentAsync()
			error("no")
		end
		function assets:CreateMeshPartAsync(c)
			local em = c.em
			local size = em.hi - em.lo
			size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
			local mid = (em.hi + em.lo) / 2
			local v, t, tc = {}, {}, {}
			for _, p in em.v do
				local q = (p - mid) / size
				table.insert(v, r4(q.X))
				table.insert(v, r4(q.Y))
				table.insert(v, r4(q.Z))
			end
			for i, f in em.t do
				for k = 1, 3 do
					table.insert(t, f[k] - 1)
					table.insert(tc, math.floor(em.tc[i] and em.tc[i][k] or 255))
				end
			end
			count += 1
			local path = string.format("%s/own%d.json", Dump.meshes, count)
			fs.writeFile(path, serde.encode("json", { v = v, t = t, c = tc }))
			local p = roblox.Instance.new("Part")
			p.Size, p.Color = size, roblox.Color3.new(1, 1, 1)
			p:SetAttribute("ShotMesh", path)
			return p
		end
		env.services.AssetService = assets
		Loader.globals.Content = { fromObject = function(em)
			return { em = em }
		end }
		cam.CFrame = CF.new(where[FILM].Position + V(0, 6, 14))
		local c0 = os.clock()
		-- (they rest between two meshes: in a thread of their own, or this one would stop with them)
		local LW, n = env.load("LavaWorld"), 0
		do
			-- (Lune hands out a new handle each time it is asked for a part, Roblox the same one: kept)
			local kept = LW.wanted(root)
			LW.wanted = function()
				return kept
			end
		end
		-- (how many blocks of ground each group has: IslandArcs says it, IslandSkin waits for it)
		local Lib, groups = env.hunter("LandSkin"), 0
		for _, m in root:GetChildren() do
			local k = 0
			for _, p in m:GetDescendants() do
				k += if p:IsA("BasePart") and Lib.GROUND[p.Name] then 1 else 0
			end
			if k > 0 then
				m:SetAttribute("SkinParts", k)
				groups += 1
			end
		end
		root:SetAttribute("SkinCount", groups)
		local text = roblox.Instance.new("StringValue")
		text.Name, text.Value, text.Parent = "SkinWild", wild, root:FindFirstChild("Land")
		local Skin = env.load("IslandSkin")
		Skin.BUDGET = 1e9
		Skin.watch = function()
			return {}
		end
		local eye0 = cam.CFrame.Position
		coroutine.wrap(function()
			Skin.dress(root)
			env.task.wait(1) -- (it counts the island's groups in a thread of its own first)
			local k = 0
			local ok, err = pcall(function()
				while Skin.step(eye0) and k < 900 do
					k += 1
				end
			end)
			print("  tiles", k, ok, err)
			LW.start()
		end)()
		repeat
			n += 1
			coroutine.resume(coroutine.create(env.step), 0.1)
			local g = LW.running()
		until n > 1500 or n > 60 and g and g.built and #g.queue == 0
		for _ = 1, 40 do
			coroutine.resume(coroutine.create(env.step), 0.1)
		end
		local at = (tonumber(process.env.AT or "") or 5)
		root:SetAttribute("LavaT0", env.now - at)
		local st = Skin.state()
		print("skin", st and st.refused, st and st.made, st and st.why, cam.CFrame.Position, st and st.near, st and st.far, st and st.tiles, Skin.why and Skin.why(), LW.running() and LW.running().built, LW.running() and #LW.running().queue, env.warnings[1], env.errors[1])
		print(string.format("skin and lava: %d meshes after %d frames, %.0f s", count, n, os.clock() - c0))
	end
	data.body = nil
end
if FILM == "crossing" then
	data._own = true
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
