--[[
	WEAPONS AND CLOTHES ON HUNTERS, IN THE STREET AND IN A GATE, for tools/front/film.py:
		lune run tools/bench/gear_view -- <outdir> street|<a Gate's theme> <weapon,weapon,...> [wearable+wearable,...]   (ids of Hunter/Wearables or looks)
	A Hunter for each weapon, side by side, each of the class that holds it.
	PLAIN=1: where no mesh can be made (the fitted plain shapes)   LOW=1: a weak device   BACK=1: from behind
	POSE=ready: weapons up   HOUR=20   FAR=16: how far off the lens is
	THINGS=trumpet,pepper,...: things of Hunter/SchoolThings on the floor in front of them
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox") :: any
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local V, CF = roblox.Vector3.new, Stage.CF
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, place = args[1], args[2] or "street"
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = "pc", loud = true })
if process.env.LOW then
	pcall(function()
		env.load("Graphics").quality = "low"
	end)
end
if process.env.PLAIN then
	local K = env.hunter("KitFromData")
	K.notAllowed = true
	K.useSolids()
else
	Dump.kit(env)
end
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local world = roblox.Instance.new("Folder")
world.Name = "HunterLive"
world.Parent = env.workspace
local at, out, mood = V(0, 0, 0), V(0, 0, 1), nil
if place == "street" then
	local Map = Loader.require(server.HunterLive.Map)
	local city = Map.build(world)
	local s = Map.spawns and Map.spawns[1] -- (else AT=x,y,z)
	at = if typeof(s) == "Vector3" then s elseif typeof(s) == "CFrame" then s.Position else at
	local p = process.env.AT and string.split(process.env.AT, ",")
	if p then
		at = V(tonumber(p[1]), tonumber(p[2]), tonumber(p[3]))
	end
	-- (writing Position moves the CFrame in Roblox; @lune/roblox keeps the two apart)
	for _, d in city:GetDescendants() do
		if d:IsA("BasePart") and d.CFrame.Position.Magnitude < 1e-6 then
			local ok, q = pcall(function()
				return d.Position
			end)
			if ok and typeof(q) == "Vector3" and q.Magnitude > 1e-6 then
				d.CFrame = CF.new(q) * d.CFrame.Rotation
			end
		end
	end
	for _, d in city:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and d.Size.X < 300 and d.Size.Z < 300 then
			local q = d.CFrame.Position
			if (V(q.X, 0, q.Z) - V(at.X, 0, at.Z)).Magnitude > 420 then
				d:Destroy()
			end
		end
	end
	mood = env.hunter("WorldMoods").outdoor("city", tonumber(process.env.HOUR) or 15, "clear")
else
	local DB = Loader.require(server.HunterLive.DungeonBuilder)
	local stages = DB.plan({ theme = place, kind = "raid", rank = 4, seed = 11, layout = "linear", stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
	local layout = DB.build({ theme = place, rank = 4, seed = 11, origin = V(0, 0, 0), parent = world, stages = stages })
	local r = layout.rooms[tonumber(process.env.ROOM) or 1]
	at = r.center or r.at or (r.entry and r.entry.Position) or at
	local ok, m = pcall(function()
		return env.hunter("WorldMoods").dungeon(place, 4)
	end)
	mood = if ok then m else nil
	if process.env.LOUD then
		for k, v in r do
			print("room", k, v)
		end
	end
end
do
	local a = math.rad(tonumber(process.env.DIR) or 0)
	out = V(math.sin(a), 0, math.cos(a))
end
local Actors, Weapons = env.load("Actors"), env.hunter("Weapons")
local ids = string.split(args[3] or "", ",")
local worn = string.split(args[4] or "", ",")
local cast = {}
local side = V(-out.Z, 0, out.X)
local gap = tonumber(process.env.GAP) or 5.6
for k, id in ids do
	local d = Weapons.byId[id]
	local wear = {}
	for w in string.gmatch(worn[k] or "", "[^+]+") do
		local piece = env.hunter("Wearables").find(w) or env.hunter("Wearables").find("wr_" .. w)
		table.insert(wear, piece and piece.look or w)
	end
	local a = Actors.person(world, {
		name = "Holds" .. k, look = env.hunter("Looks").forPerson("gear" .. k + (tonumber(process.env.WHO) or 0), nil, { class = d and d.class or "fighter", rank = 5 }),
		weapon = if d then { base = id, stars = 3 } else nil, rank = 5, class = d and d.class or "fighter", accessories = wear,
	})
	if a then
		local spot = at + side * ((k - (#ids + 1) / 2) * gap)
		a:place(CF.lookAt(spot, spot + (if process.env.BACK then -out else out) + side * 0.25))
		if process.env.POSE and a.guard then
			pcall(a.guard, a, true)
		end
		table.insert(cast, a)
	end
end
if process.env.THINGS then
	local Things = env.hunter("SchoolThings")
	local list = string.split(process.env.THINGS, ",")
	for k, what in list do
		local m = Things.build(what)
		m:PivotTo(CF.lookAt(V(0, 0, 0), -out) + at + side * ((k - (#list + 1) / 2) * 6) + out * 3)
		m.Parent = world
	end
end
for _ = 1, 45 do
	for _, a in cast do
		a:step(1 / 30)
	end
	env.step(1 / 30)
end
env.settle(cast)
local cam = env.camera
cam.FieldOfView = 46
local FAR = tonumber(process.env.FAR) or 6 + #ids * gap * 0.62
cam.CFrame = CF.lookAt(at + out * FAR + V(0, 5.4, 0) + side * FAR * 0.12, at + V(0, 3.3, 0))
local L = env.lighting
if mood then
	L.ClockTime, L.Brightness = mood.clock or 14, mood.brightness or 2
	L.Ambient, L.OutdoorAmbient = mood.ambient or L.Ambient, mood.outdoor or mood.ambient or L.OutdoorAmbient
end
if place == "street" then
	-- (only what stands near enough to be seen: a whole city takes minutes to draw)
	local far = tonumber(process.env.REACH) or 190
	for _, d in world:GetDescendants() do
		if d:IsA("BasePart") and (d.CFrame.Position - at).Magnitude - math.min(d.Size.Magnitude / 2, 400) > far then
			d.Parent = nil
		end
	end
end
local name = string.gsub(place, "%W", "_") .. (if process.env.PLAIN then "_plain" elseif process.env.LOW then "_low" else "") .. (if process.env.BACK then "_back" else "")
local f = Dump.write(env, string.format("%s/%s.json", OUT, name), { w = 1120, h = 480 })
print(name, "parts", #f.parts, "rigs", #f.rigs, "lights", #f.lights, "at", at)
for k, e in env.errors or {} do
	if k < 8 then
		print("ERR", e)
	end
end
