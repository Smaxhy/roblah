--[[
	PICTURES OUT OF THE WINDOWS OF A HOME (BitLeveling), without a whole game: the home as the server builds it
	(server/HunterLive/Homes), the city the client lays outside a high one (client/HighView, Hunter/HighCity), and what
	tools/ingame/draw.js needs to draw them.

		lune run tools/ingame/home_shots OUTDIR [home,...] [shot,...|all] [hour,...] [high|medium|low] [clear|rain|fog]
		THREE_DIR=... node tools/ingame/draw.js OUTDIR          OUTDIR/pic/0000.jpg...
	home: its number (Hunter/HomePlans: 5 is the penthouse), or guild:tower:2, place:guild_tower:3 (kind and level).
	A shot eye:x:y:z:tx:ty:tz is any other place to look from. SHOTS below has where each picture is taken from.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I, V3, CF, C3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local dir = process.args[1]
local tier: any = tonumber(process.args[2]) or process.args[2] or 5
local only = process.args[3] or "all"
local hours = string.split(process.args[4] or "13,21.5", ",")
local quality = process.args[5] or "high"
local weather = process.args[6] or "clear"
fs.writeDir(dir)
local workspace = I.new("Folder")
workspace.Name = "Workspace"
local task = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end, wait = function() return 0 end }
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = C3, Enum = roblox.Enum, Font = roblox.Font, workspace = workspace, task = task, warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function() return shared end, FindFirstChild = function() return nil end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Moods = Loader.require(shared.Hunter.WorldMoods)
local Homes = Loader.require(server.HunterLive.Homes)
local High: any = nil
pcall(function()
	High = Loader.require(shared.Hunter.HighCity)
end)

-- the cameras: { name, eye, look at, field }
local SHOTS: { [number]: { any } } = {
	[5] = {
		{ "hall", V3.new(0, 7.5, 6), V3.new(0, 5, -30), 70 },
		{ "hallside", V3.new(20, 6, -6), V3.new(-14, 3, -40), 70 },
		{ "bed", V3.new(-36, 19, 6), V3.new(-60, 16.5, 1), 70 },
		{ "terrace", V3.new(0, 10, -24), V3.new(2, 4.5, -56), 72 },
		{ "rail", V3.new(12, 6.4, -49.6), V3.new(30, -22, -90), 72 },
		{ "down", V3.new(-20, 6.6, -51.6), V3.new(-24, -60, -66), 78 },
		{ "straight", V3.new(-20, 7, -53), V3.new(-20.5, -132, -72), 80 },
		{ "corner", V3.new(-48.6, 6.6, -50.4), V3.new(-110, -26, -20), 74 },
		{ "back", V3.new(48, 7, -50), V3.new(96, -10, 10), 74 },
		{ "up", V3.new(0, 6, -40), V3.new(30, 40, -90), 80 },
		{ "kitchen", V3.new(-34, 6, -8), V3.new(-60, 3, -12), 70 },
		{ "wide", V3.new(0, 9, -50), V3.new(0, 1, -100), 100 },
	},
	[1] = {
		{ "hall", V3.new(0, 7, 8), V3.new(40, 5, 8), 70 }, { "rail", V3.new(31, 6.4, 8), V3.new(60, -22, -10), 74 }, { "down", V3.new(31.6, 6.6, 4), V3.new(46, -50, 0), 78 },
	},
}
SHOTS[2] = { { "hall", V3.new(0, 7, 8), V3.new(40, 5, 8), 70 }, { "rail", V3.new(31, 6.4, 8), V3.new(60, -22, -10), 74 }, { "down", V3.new(31.6, 6.6, 4), V3.new(46, -50, 0), 78 }, { "loft", V3.new(6, 15, -4), V3.new(6, 13, -40), 70 } }
SHOTS[3] = { { "balcony", V3.new(0, 7, -22), V3.new(4, -4, -60), 72 }, { "down", V3.new(-10, 6.6, -29.4), V3.new(-12, -50, -44), 78 }, { "side", V3.new(20, 6, 9), V3.new(60, 2, 9), 70 } }

if type(tier) == "string" then
	local which, kind, lv = table.unpack(string.split(tier, ":"))
	local build = Loader.require(if which == "guild" then shared.Hunter.GuildPlace else shared.Hunter.PlaceInside).build
	build(workspace, V3.new(0, 0, 0), kind, tonumber(lv) or 2, {})
	local z = High.read(High.find(workspace))
	local at = z.cf.Position
	SHOTS[tier] = {
		{ "north", at + V3.new(0, 7, z.hz - 6), at + V3.new(0, 6, -60), 74 }, { "south", at + V3.new(0, 7, -z.hz + 6), at + V3.new(0, 6, 60), 74 }, { "east", at + V3.new(-z.hx + 6, 7, 0), at + V3.new(60, 5, -10), 74 },
		{ "up", at + V3.new(z.hx * 0.5, 19, 0), at + V3.new(30, 4, -50), 74 }, { "edge", at + V3.new(2, 19, -z.hz + 1.6), at + V3.new(8, -40, -60), 78 },
	}
else
	Homes.build(workspace, tier, V3.new(0, 0, 0), 3, { finish = 2, crest = C3.fromRGB(196, 74, 66), owner = "MINA" })
end
local built = #workspace:GetDescendants()
local city: any = nil
if High then
	local spot = High.find(workspace)
	if spot then
		city = High.raise(workspace, High.read(spot), { quality = quality, clock = 12 })
	end
end
print("the home", built, "the city", if city then city.count else "-")
if city and process.args[7] == "count" then
	local by, names = {}, {}
	for _, e in city.list do
		if not by[e.p.Name] then
			by[e.p.Name] = 0
			table.insert(names, e.p.Name)
		end
		by[e.p.Name] += 1
	end
	table.sort(names, function(a, z)
		return by[a] > by[z]
	end)
	for _, k in names do
		print("  ", k, by[k])
	end
end

local list = {}
-- (eye:x:y:z:tx:ty:tz: from there, looking there: tests/room_camera_check one ... gives them)
for _, h in hours do
	for _, w in string.split(only, ",") do
		local q = string.split(w, ":")
		if q[1] == "eye" then
			local n = {}
			for i = 2, 7 do
				n[i - 1] = tonumber(q[i]) or 0
			end
			table.insert(list, { "eye", V3.new(n[1], n[2], n[3]), V3.new(n[4], n[5], n[6]), 70, tonumber(h) })
		end
	end
	for _, s in SHOTS[tier] or SHOTS[5] do
		if only == "all" or string.find("," .. only .. ",", "," .. s[1] .. ",", 1, true) then
			table.insert(list, { s[1], s[2], s[3], s[4], tonumber(h) })
		end
	end
end
local mats, matOf = {}, {}
local function mat(name: string): number
	if not matOf[name] then
		table.insert(mats, name)
		matOf[name] = #mats - 1
	end
	return matOf[name]
end
local chunks, total, frames, lines = {}, 0, {}, {}
local before = 0
local function rgb(c: any)
	return { c.R, c.G, c.B }
end
for n, s in list do
	local eye, at = s[2], s[3]
	local back = (eye - at).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	local cf = CF.fromMatrix(eye, right, back:Cross(right), back)
	local mood = Moods.interior("home")
	if city then
		High.time(city, s[5], weather)
		High.step(city, 40 + n * 0.5)
		mood = High.mood(Moods, s[5], weather)
	end
	local parts, lamps = {}, {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.98 then
			table.insert(parts, d)
		elseif d:IsA("PointLight") and d.Parent:IsA("BasePart") then
			local q = d.Parent.CFrame.Position
			table.insert(lamps, { #lamps + 1, q.X, q.Y, q.Z, d.Range, d.Brightness * (if city then High.lamps(city) else 1), rgb(d.Color) })
		end
	end
	local b = buffer.create(#parts * 23 * 4 + before * 4)
	local o = 0
	local function f(x: number)
		buffer.writef32(b, o, x)
		o += 4
	end
	for i, d in parts do
		local cls, size, shape = d.ClassName, d.Size, 0
		if cls == "WedgePart" then
			shape = 3
		elseif cls == "CornerWedgePart" then
			shape = 4
		elseif d.Shape == roblox.Enum.PartType.Cylinder then
			shape = 2
		elseif d.Shape == roblox.Enum.PartType.Ball then
			shape = 1
		end
		for _, k in d:GetChildren() do
			if k:IsA("SpecialMesh") then
				shape = if k.MeshType == roblox.Enum.MeshType.Sphere then 1 elseif k.MeshType == roblox.Enum.MeshType.Cylinder then 2 else shape
				size = V3.new(size.X * k.Scale.X, size.Y * k.Scale.Y, size.Z * k.Scale.Z)
			end
		end
		f(i)
		f(shape)
		f(mat(d.Material.Name))
		f(if d.CastShadow then 1 else 0)
		for _, v in { d.CFrame:GetComponents() } do
			f(v)
		end
		f(size.X)
		f(size.Y)
		f(size.Z)
		f(d.Color.R)
		f(d.Color.G)
		f(d.Color.B)
		f(d.Transparency)
	end
	local gone = math.max(0, before - #parts)
	for i = 1, gone do
		f(#parts + i)
	end
	table.insert(frames, { total, #parts, gone })
	table.insert(chunks, buffer.tostring(b):sub(1, o))
	total += o
	before = #parts
	local a = mood.air
	table.insert(lines, serde.encode("json", {
		t = n, cam = { cf:GetComponents() }, fov = s[4], em = {}, bu = {}, be = {}, tr = {}, li = lamps,
		env = {
			clock = mood.clock, lat = 41, ambient = rgb(mood.ambient), outdoor = rgb(mood.outdoor), brightness = mood.brightness, exposure = mood.exposure, fog = { 0.7, 0.8, 0.95 }, fogStart = mood.fogStart, fogEnd = mood.fogEnd, shadows = true,
			top = { 0, 0, 0 }, diffuse = mood.diffuse, specular = mood.specular, atmo = { density = a.density, offset = a.offset, color = rgb(a.color), decay = rgb(a.decay), glare = a.glare, haze = a.haze },
			post = { { "cc", mood.grade.brightness, mood.grade.contrast, mood.grade.saturation, rgb(mood.grade.tint) }, { "bloom", mood.bloom.intensity, mood.bloom.size, mood.bloom.threshold } },
		},
	}, false))
	print(n - 1, s[1], s[5], #parts, "parts")
end
fs.writeFile(dir .. "/parts.bin", table.concat(chunks))
fs.writeFile(dir .. "/fx.jsonl", table.concat(lines, "\n"))
fs.writeFile(dir .. "/shapes.bin", buffer.create(4))
fs.writeFile(dir .. "/head.json", serde.encode("json", { mats = mats, shapes = {}, frames = frames, lives = {}, fps = 24 }, false))
