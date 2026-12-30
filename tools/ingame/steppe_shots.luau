--[[
	PICTURES OF THE HOLLOW STEPPE (BitLeveling), without a whole game: the client's own shapes (client/SteppeWorld,
	SteppeGrass) laid over the land, some of the server's blocks, and what tools/ingame/draw.js needs to draw them.

		lune run tools/ingame/steppe_shots OUTDIR [shot,shot...] [blocks]
		THREE_DIR=... node tools/ingame/draw.js OUTDIR          OUTDIR/pic/0000.jpg...
	blocks: the server's blocks alone, as a device without meshes sees them.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I, V3, CF, C3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local dir = process.args[1]
local only = process.args[2]
local plain = process.args[3] == "blocks"
local workspace = I.new("Folder")
workspace.Name = "Workspace"
local moved: any = {}
-- (parts are light here: only what is read of them; a mesh is a number)
local task = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end, wait = function() return 0 end }
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = C3, Enum = roblox.Enum, Font = roblox.Font, workspace = workspace, task = task, warn = print,
}
local _ = moved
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
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Land = Loader.require(shared.Hunter.SteppeLand)
local World = Loader.require(client.SteppeWorld)
local Moods = Loader.require(shared.Hunter.WorldMoods)

Loader.require(shared.Hunter.SteppeMood).tell(Moods)
local shapes: { any } = {}
World.make = function(s: any, _mat: any): any
	if #s.tri == 0 then
		return nil
	end
	local lo, hi = s.pos[1], s.pos[1]
	for _, p in s.pos do
		lo = V3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
		hi = V3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
	end
	local p = I.new("MeshPart")
	table.insert(shapes, { s = s, mid = (lo + hi) / 2, size = V3.new(math.max(hi.X - lo.X, 0.01), math.max(hi.Y - lo.Y, 0.01), math.max(hi.Z - lo.Z, 0.01)) })
	p:SetAttribute("Shape", #shapes)
	p:SetAttribute("Mid", (lo + hi) / 2)
	p.Size = shapes[#shapes].size
	return p
end
Loader.require(client.SteppeGrass).move = function(parts: any, frames: any)
	for i, p in parts do
		p.CFrame = frames[i]
	end
end
if plain then
	World.make = function() return nil end
end
local t0 = os.clock()
local function say(...)
	print(string.format("[%5.1f s]", os.clock() - t0), ...)
end

-- the cameras: { name, x, z, up, look x, look z, look up, field, clock }
local SHOTS = {
	{ "arrive", -2700, 24, 9, -2200, -60, 14, 70 },
	{ "camp", -2700, 6, 8, -2560, -10, 9, 75 },
	{ "yard", -2520, 10, 7, -2590, -40, 9, 75 },
	{ "boards", -2536, -20, 8, -2546, -70, 7, 80 },
	{ "stall", -2592, -22, 7, -2606, -42, 5, 70 },
	{ "lantern", -2584, -36, 9, -2584, -30, 9.4, 70 },
	{ "goods", -2596, -48, 7, -2600, -62, 3, 80 },
	{ "arms", -2536, -72, 6, -2540, -84, 4, 75 },
	{ "drum", -2562, 40, 6, -2576, 40, 4, 80 },
	{ "penin", -2500, 40, 8, -2520, 66, 3, 80 },
	{ "wagons", -2380, 60, 10, -2430, 84, 12, 60 },
	{ "wheel", -2412, 60, 5, -2432, 74, 5, 60 },
	{ "tent", -2590, -60, 7, -2622, -78, 7, 80 },
	{ "out", -2470, -4, 9, -2200, -60, 10, 70 },
	{ "grass", -1960, -210, 11, -1500, -330, 6, 70 },
	{ "deepgrass", -1330, -470, 9, -1050, -640, 8, 70 },
	{ "hole", -1290, -60, 30, -1540, 60, -60, 70 },
	{ "crest", -2050, 380, 24, -1000, 200, 6, 65 },
	{ "lake", 60, -1010, 14, 640, -1190, -4, 70 },
	{ "lakelow", 250, -1060, 8, 900, -1260, 14, 70 },
	{ "crown", 470, -1100, 12, 580, -1152, 8, 70 },
	{ "slices", 500, -900, 16, 640, -960, 6, 70 },
	{ "wallfar", -900, -560, 12, -1700, -420, 60, 70 },
	{ "wallnear", -1330, -470, 9, -1700, -420, 60, 80 },
	{ "wallcamp", -2470, 20, 12, -2800, 20, 90, 80 },
	{ "wallside", -1200, 900, 60, -1900, 0, 60, 70 },
	{ "isles", -2500, 200, 30, -3400, 900, 60, 50 },
	{ "ribs", 230, 560, 14, 900, 470, 50, 70 },
	{ "air", -2600, 900, 900, -400, -200, 0, 60 },
	{ "inribs", 880, 474, 12, 1500, 560, 30, 75 },
	{ "skull", 2330, 330, 10, 1900, 560, 60, 60 },
	{ "skullside", 1960, 860, 14, 1880, 560, 66, 65 },
	{ "neck", 1700, 566, 10, 1960, 552, 30, 75 },
	{ "bones", 900, 1000, 90, 1500, 560, 60, 65 },
	{ "canyon", -330, 1380, 14, -60, 1600, -30, 75, "lantern" },
	{ "canyonlong", -560, 1420, 40, 300, 1600, -30, 70, "lantern" },
	{ "leap", 200, 1400, 12, 200, 1660, 4, 70, "lantern" },
	{ "leapstone", 640, 1400, 12, 630, 1660, 2, 70, "lantern" },
	{ "down", -1190, 1400, 12, -960, 1530, -30, 75, "lantern" },
	{ "shelf", -940, 1540, -26, -700, 1562, -66, 75, "lantern" },
	{ "shelfup", -790, 1550, -62, -560, 1562, 0, 80, "lantern" },
	{ "great", -470, 1440, 10, -520, 1510, 12, 70, "lantern" },
	{ "herd", 1560, -1340, 14, 1980, -1140, 8, 70 },
	{ "herdin", 1900, -1230, 6, 2060, -1080, 8, 74 },
	{ "herdfront", 2260, -960, 9, 1980, -1120, 8, 66 },
	{ "edge", 2350, 60, 40, 2900, 260, 10, 70, "dusk" },
	{ "edgeway", 2690, 252, 13, 2976, 280, 8, 70, "dusk" },
	{ "edgeside", 2760, 470, 34, 2960, 290, -26, 70, "dusk" },
	{ "bell", 2918, 262, 6, 2990, 286, 12, 75, "dusk" },
	{ "edgeback", 3060, 330, 22, 2800, 250, 0, 72, "dusk" },
	{ "over", 2990, 196, 7, 2968, 330, 4, 78, "dusk" },
}
local list = {}
for _, s in SHOTS do
	if not only or only == "all" or string.find("," .. only .. ",", "," .. s[1] .. ",", 1, true) then
		table.insert(list, s)
	end
end
local held = I.new("Folder")
held.Name = "HollowSteppe"
held.Parent = workspace
Loader.require(server.HunterLive.SteppeCamp).raise(held)
World.dress(Land.at(list[1][2], list[1][3], 6))
-- (the great lanterns, two of them lit)
for k, q in Land.CANYON.lamps do
	local from = World.shape("lampfire")
	if from then
		local p = from:Clone()
		p.CFrame = CF.new(Land.ORIGIN + V3.new(q.ox, q.oy, q.oz)) * CF.new(from:GetAttribute("Mid"))
		p.Color = if k % 2 == 1 then World.LAMP.gold else World.LAMP.out
		p.CastShadow = false
		p.Parent = workspace
	end
end
-- (what the Hollow Rider does to the lake, each at its place)
for _, q in { { "crown", 580, -1152, 0 }, { "skyshard", 505, -1118, 0.2 }, { "skyshard", 540, -1090, 1.4 }, { "slice", 640, -960, 0 }, { "slice", 640, -960, 1.571 }, { "slice", 640, -960, 3.142 }, { "slice", 640, -960, -1.571 } } do
	local from = World.shape(q[1])
	if from then
		local p = from:Clone()
		p.CFrame = CF.new(Land.at(q[2], q[3], 0.4)) * CF.Angles(0, q[4], 0) * CF.new(from:GetAttribute("Mid"))
		p.Parent = workspace
	end
end
-- (the broken rock at the Edge; one slab is gone, some of the lost herd runs, a rope lies there)
do
	local N = Land.EDGE
	local at = Land.ORIGIN + V3.new(N.x, N.y, N.z)
	local function lay(kind: string, cf: any, k: number?)
		local from = World.shape(kind)
		if from then
			local p = from:Clone()
			p.Size = from.Size * (k or 1)
			p.CFrame = CF.new(at) * cf * CF.new(from:GetAttribute("Mid") * (k or 1))
			p.Parent = workspace
		end
	end
	lay("plate", CF.new())
	for k = 0, N.n - 1 do
		if k ~= 3 or not (only and string.find(only, "over", 1, true)) then
			lay("plateslab", CF.Angles(0, -k * math.pi / 4, 0))
		end
	end
	lay("crook", CF.Angles(0, math.pi / 2, 0))
	lay("crookglow", CF.Angles(0, math.pi / 2, 0))
	if only and string.find(only, "over", 1, true) then
		for i = -4, 4 do
			if i ~= -1 and i ~= 2 then
				for r = 0, 2 do
					lay("ghost" .. ((i + r) % 4 + 1), CF.new(i * 15 + r * 4, 0.5, 20 + (i * 7 % 5) * 2 + r * 19), 0.85)
				end
			end
		end
		lay("lightgap", CF.new(-13, 0.25, 0))
		lay("noose", CF.new(-30, 0.2, -40))
	end
end
-- (STORM=x: the storm wall with its front there)
local storm = tonumber(process.env.STORM)
if storm then
	for k = 0, 7 do
		for _, back in { false, true } do
			local from = World.shape(if (k + (if back then 1 else 0)) % 2 == 0 then "stormwall1" else "stormwall2")
			if from then
				local p = from:Clone()
				p.CFrame = CF.new(Land.ORIGIN + V3.new(storm - (if back then 880 else 0), -30, (k - 3.5) * 640)) * CF.Angles(0, if back then math.pi / 2 else -math.pi / 2, 0) * CF.new(from:GetAttribute("Mid"))
				p.CastShadow = false
				p.Parent = workspace
			end
		end
	end
end
say("dressed", World.state.tiles, "tiles", World.state.meshes, "meshes", World.state.why)
if plain then
	local Tiles = Loader.require(server.HunterLive.SteppeTiles)
	for i = 0, Land.TILES.x - 1 do
		for j = 0, Land.TILES.z - 1 do
			Tiles.build(workspace, i, j)
		end
	end
	say("the blocks")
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
local tris, faces = 0, 0
-- (what the client hid: LocalTransparencyModifier isn't kept by a part here)
local function seen(p: any): boolean
	return p.Transparency < 0.98 and (plain or p.Parent.Name ~= "Stand")
end
local before = 0
for n, s in list do
	local eye = Land.at(s[2], s[3], s[4])
	local at = Land.at(s[5], s[6], s[7])
	local G = World.parts()
	if G and G.grass then
		G.grass.step(eye, 3.1, 0.03, true)
		G.grass.step(eye, 3.1, 0.03, nil, Land.at(s[2] + 20, s[3], 0))
	end
	local back = (eye - at).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	local cf = CF.fromMatrix(eye, right, back:Cross(right), back)
	local parts = {}
	tris = 0
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and seen(p) and p.CFrame.Position.Y > -3000 then
			table.insert(parts, p)
			local id = p:GetAttribute("Shape")
			tris += if id then #shapes[id].s.tri / 3 else 12
		end
	end
	local b = buffer.create(#parts * 23 * 4 + before * 4)
	local o = 0
	local function f(x: number)
		buffer.writef32(b, o, x)
		o += 4
	end
	for i, p in parts do
		f(i)
		local id = p:GetAttribute("Shape")
		f(if id then 9 + id elseif p.ClassName == "WedgePart" then 3 elseif p.Shape == roblox.Enum.PartType.Cylinder then 2 elseif p.Shape == roblox.Enum.PartType.Ball then 1 else 0)
		f(mat(p.Material.Name))
		f(if p.CastShadow then 1 else 0)
		for _, v in { p.CFrame:GetComponents() } do
			f(v)
		end
		f(p.Size.X)
		f(p.Size.Y)
		f(p.Size.Z)
		f(p.Color.R)
		f(p.Color.G)
		f(p.Color.B)
		f(p.Transparency)
	end
	-- (every picture is drawn by itself: what the one before had more of goes)
	local gone = math.max(0, before - #parts)
	for i = 1, gone do
		f(#parts + i)
	end
	table.insert(frames, { total, #parts, gone })
	table.insert(chunks, buffer.tostring(b):sub(1, o))
	total += o
	before = #parts
	local function rgb(c: any)
		return { c.R, c.G, c.B }
	end
	local line: any = { t = n, cam = { cf:GetComponents() }, fov = s[8] or 70, em = {}, bu = {}, be = {}, tr = {}, li = {} }
	do
		local stage = Moods.outdoor("steppe", 14, "clear", s[9] or "steppe")
		line.env = {
			clock = stage.clock, lat = 41, ambient = rgb(stage.ambient), outdoor = rgb(stage.outdoor), brightness = stage.brightness, exposure = stage.exposure, fog = { 0.7, 0.8, 0.95 }, fogStart = 0, fogEnd = 100000, shadows = true,
			top = { 0, 0, 0 }, diffuse = stage.diffuse, specular = stage.specular, atmo = { density = stage.air.density, offset = stage.air.offset, color = rgb(stage.air.color), decay = rgb(stage.air.decay), glare = stage.air.glare, haze = stage.air.haze },
			post = { { "cc", stage.grade.brightness, stage.grade.contrast, stage.grade.saturation, rgb(stage.grade.tint) }, { "bloom", stage.bloom.intensity, stage.bloom.size, stage.bloom.threshold } },
		}
	end
	table.insert(lines, serde.encode("json", line, false))
	say(s[1], #parts, "parts", tris, "triangles")
end
fs.writeFile(dir .. "/parts.bin", table.concat(chunks))
fs.writeFile(dir .. "/fx.jsonl", table.concat(lines, "\n"))
local index = {}
faces = 0
for _, m in shapes do
	table.insert(index, { faces, #m.s.tri / 3 })
	faces += #m.s.tri / 3
end
local b = buffer.create(math.max(4, faces * 3 * 36))
local o = 0
for _, m in shapes do
	local s = m.s
	for i = 1, #s.tri, 3 do
		local a, c, d = s.pos[s.tri[i]], s.pos[s.tri[i + 1]], s.pos[s.tri[i + 2]]
		local flat = (c - a):Cross(d - a)
		for k = 0, 2 do
			local v = s.tri[i + k]
			local p = s.pos[v] - m.mid
			local nn = if s.nrm then s.nrm[v] else flat
			nn = V3.new(nn.X * m.size.X, nn.Y * m.size.Y, nn.Z * m.size.Z)
			nn = if nn.Magnitude > 1e-9 then nn.Unit else V3.new(0, 1, 0)
			local col = s.col[v]
			for _, x in { p.X / m.size.X, p.Y / m.size.Y, p.Z / m.size.Z, nn.X, nn.Y, nn.Z, col.R, col.G, col.B } do
				buffer.writef32(b, o, x)
				o += 4
			end
		end
	end
end
fs.writeFile(dir .. "/shapes.bin", b)
fs.writeFile(dir .. "/head.json", serde.encode("json", { mats = mats, shapes = index, frames = frames, lives = {}, fps = 24 }, false))
say("written", faces, "faces of shapes")
