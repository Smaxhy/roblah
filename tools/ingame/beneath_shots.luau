--[[
	PICTURES OF THE PLACE UNDER THE WORLD (client/Beneath/Stone, Place), without a whole game: its shapes on a table, or a
	stretch dressed by the client's own code, and what tools/ingame/draw.js needs to draw them.

		lune run tools/ingame/beneath_shots OUTDIR stone NAME,NAME...      shapes side by side (Stone.NAME)
		lune run tools/ingame/beneath_shots OUTDIR place SHOT,SHOT...      the place itself (SHOTS below)
		THREE_DIR=... node tools/ingame/draw.js OUTDIR                     OUTDIR/pic/0000.jpg...
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I, V3, CF, C3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local dir, what, only = process.args[1], process.args[2] or "stone", process.args[3]
local workspace = I.new("Folder")
workspace.Name = "Workspace"
local task = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end, wait = function() return 0 end }
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = C3, Enum = roblox.Enum, Font = roblox.Font, workspace = workspace, task = task, warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local players: { any } = {} -- (the one who stands in the picture: the light that goes along with a Hunter)
Loader.globals.game = { GetService = function(_, name)
	if name == "Players" then
		return { GetPlayers = function() return players end }
	end
	if name == "ReplicatedStorage" then
		return { WaitForChild = function() return shared end, FindFirstChild = function() return nil end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Stone = Loader.require(client.Beneath.Stone)

local shapes: { any } = {}
-- a mesh as SteppeWorld.make is asked for it: { pos, col, tri }
local function make(s: any): any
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
	p.Anchored = true
	return p
end
local function put(m: any, cf: any, color: any, mat: any): number
	local p = make({ pos = m.v, col = m.c, tri = m.t, nrm = m.n })
	if p then
		p.CFrame = cf * CF.new(p:GetAttribute("Mid"))
		p.Color, p.Material = color, mat
		p.Parent = workspace
	end
	if m.light and #m.light.t > 0 then
		local q = make({ pos = m.light.v, col = m.light.c, tri = m.light.t })
		q.CFrame = cf * CF.new(q:GetAttribute("Mid"))
		q.Color, q.Material = Stone.LOOK.crack, Stone.LOOK.light
		q.CastShadow = false
		q.Parent = workspace
	end
	return #m.t / 3
end
local list: { any } = {}
local L = Stone.LOOK
if what == "stone" then
	-- each name: what stands there, how big, from where it is looked at
	local function row(name: string, n: number, gap: number, fn: (number) -> (any, any), eye: any, at: any, fov: number?)
		if only and not string.find("," .. only .. ",", "," .. name .. ",", 1, true) then
			return
		end
		local o = V3.new(#list * 4000, 0, 0)
		local most, all = 0, 0
		for k = 1, n do
			local m, cf = fn(k)
			local t = put(m, CF.new(o + V3.new((k - (n + 1) / 2) * gap, 0, 0)) * (cf or CF.new()), L.black, L.material)
			most = math.max(most, t)
			all += t
		end
		print(string.format("%-8s %d, %d triangles at most, %d cracks' too", name, n, most, all))
		table.insert(list, { name, o + eye, o + at, fov or 60 })
	end
	row("slab", 6, 44, function(k) return Stone.slab(k) end, V3.new(30, 62, 84), V3.new(0, -4, 0), 75)
	row("under", 4, 46, function(k) return Stone.slab(k) end, V3.new(10, -46, 90), V3.new(0, -12, 0), 70)
	row("pieces", 1, 0, function()
		local m = Stone.new()
		for i, q in Stone.slabPieces(2) do
			Stone.join(m, q.mesh, CF.new(q.at * 1.35 + V3.new(0, -i * 1.5, 0)) * CF.Angles(i * 0.07, 0, -0.1))
		end
		return m
	end, V3.new(20, 40, 50), V3.new(0, -12, 0), 65)
	row("land", 1, 0, function() return Stone.land(3, { w = 92, l = 104, deep = 30, lines = 1 }) end, V3.new(50, 40, 90), V3.new(0, -8, 0), 70)
	row("stone", 3, 34, function(k) return Stone.stone(k, { r = 13 }) end, V3.new(10, 22, 52), V3.new(0, -7, 0), 70)
	row("pillar", 3, 30, function(k) return Stone.pillar(k, { high = 90, r = 6, broken = k == 3 }) end, V3.new(10, 14, 70), V3.new(0, 34, 0), 75)
	row("foot", 2, 24, function(k) return Stone.pillar(k, { high = 90, r = 6 }) end, V3.new(6, 9, 30), V3.new(0, 10, 0), 70)
	row("arch", 2, 100, function(k) return Stone.arch(k, { span = 72, broken = if k == 2 then 0.25 else nil }) end, V3.new(0, 10, 110), V3.new(0, 24, 0), 75)
	row("wall", 2, 46, function(k) return Stone.wall(k, { w = 44, high = 64, niche = if k == 1 then 15 else nil, nicheHigh = 34 }) end, V3.new(14, 14, 62), V3.new(0, 28, 0), 70)
	row("plinth", 3, 16, function(k) return Stone.plinth(k) end, V3.new(4, 11, 22), V3.new(0, 3, 0), 70)
	row("stair", 1, 0, function(k) return Stone.stair(k) end, V3.new(28, 20, 24), V3.new(0, 11, -16), 70)
	row("link", 3, 34, function(k) return Stone.link(k, { broken = k == 3 }) end, V3.new(12, 8, 62), V3.new(0, 0, 0), 70)
	row("ring", 2, 50, function(k) return Stone.ring(k, { R = 22, wide = 5.5, thick = 4, arc = if k == 2 then 2.2 else 7, teeth = k == 1 }) end, V3.new(12, 8, 52), V3.new(0, 0, 0), 75)
	row("rubble", 6, 2.6, function(k) return if k > 4 then Stone.shard(k) else Stone.rubble(k) end, V3.new(2, 4, 10), V3.new(0, 0, 0), 70)
	row("statue", 4, 6, function(k) return Stone.statue(k), CF.Angles(0, math.pi, 0) end, V3.new(2, 5, 16), V3.new(0, 4, 0), 65)
	row("ruin", 4, 240, function(k) return Stone.ruin(k, { big = 200 }) end, V3.new(80, 90, 420), V3.new(0, 20, 0), 80)
	row("sign", 8, 12, function(k) return Stone.sign(k, { big = 4 }) end, V3.new(0, 6, 40), V3.new(0, 0, 0), 70)
	row("rift", 3, 4, function(k) return Stone.rift(k) end, V3.new(0, 0, 11), V3.new(0, 0, 0), 70)
	row("mark", 2, 10, function(k) return Stone.mark(k) end, V3.new(0, 9, 10), V3.new(0, 0, 0), 70)
	row("door", 1, 0, function()
		local m = Stone.new()
		Stone.join(m, Stone.leaf(-1))
		Stone.join(m, Stone.leaf(1))
		for _, w in Stone.doorWorks() do
			Stone.join(m, Stone[w.shape](w.seed, w.o), w.at)
		end
		return m
	end, V3.new(18, 12, 92), V3.new(0, 42, 0), 75)
	row("works", 1, 0, function()
		local m = Stone.new()
		Stone.join(m, Stone.leaf(-1))
		Stone.join(m, Stone.leaf(1))
		for _, w in Stone.doorWorks() do
			Stone.join(m, Stone[w.shape](w.seed, w.o), w.at)
		end
		return m
	end, V3.new(-14, 34, 36), V3.new(0, 44, 0), 75)
end

-- ═════ THE PLACE ═════
local Moods: any = nil
local hidden: { [any]: boolean } = {}
if what == "place" then
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	Loader.globals.workspace = setmetatable({ GetServerTimeNow = function() return 0 end }, { __index = workspace })
	local stages = Loader.require(shared.Games.BitLeveling.BeneathGate).gates.beneath_1.stages
	local Lay = Loader.require(shared.Beneath.Lay)
	Moods = Loader.require(shared.Beneath.Mood)
	local built = Loader.require(server.HunterLive.Beneath.Place).layout({ origin = V3.zero, here = true, parent = workspace, seed = tonumber(process.env.SEED) or 5, rank = 6, stages = stages })
	local Place = Loader.require(client.Beneath.Place)
	Place.still, Place.level = true, process.env.LEVEL or "high"
	Place.make = function(m: any, mat: any)
		local p = make({ pos = m.v, col = m.c, tri = m.t, nrm = m.n })
		if p then
			p.Material = mat
		end
		return p
	end
	Place.veil = function(p: any, k: number)
		p:SetAttribute("Veil", k)
	end
	built.model:SetAttribute("Stand1", tonumber(process.env.WOKE) or 0) -- (WOKE=4: the plinths the server's own statues stand on are empty)
	built.model:SetAttribute("Stand3", tonumber(process.env.WOKE) or 0)
	Place.dress(built.model)
	local G = Place.parts()
	-- somebody to see it by: about a Hunter's size
	local function hunter(at: any, yaw: number)
		for _, q in { { 0, 0, 2, 2, 1, { 70, 78, 110 } }, { 0, 1.5, 1.25, 1.2, 1.2, { 224, 186, 158 } }, { -1.5, 0, 1, 2, 1, { 224, 186, 158 } }, { 1.5, 0, 1, 2, 1, { 224, 186, 158 } }, { -0.5, -2, 1, 2, 1, { 46, 48, 62 } }, { 0.5, -2, 1, 2, 1, { 46, 48, 62 } } } do
			local p = I.new("Part")
			p.Name = "Body"
			p.Size = V3.new(q[3], q[4], q[5])
			p.CFrame = CF.new(at + V3.new(0, 3, 0)) * CF.Angles(0, yaw, 0) * CF.new(q[1], q[2], 0)
			p.Color = C3.fromRGB(q[6][1], q[6][2], q[6][3])
			p.Material = roblox.Enum.Material.SmoothPlastic
			p.Parent = workspace
		end
	end
	local W = built.ways
	local P = W.plate
	local function up(k: number): any
		return W.steps[k].at
	end
	-- { name, where the Hunter stands, the eye from there, what it looks at from there, field, state of the plate }
	local SHOTS: { any } = {
		{ "hall", V3.new(0, 0, -30), V3.new(6, 7, 16), V3.new(0, 14, -60), 70 },
		{ "hallup", V3.new(4, 0, -130), V3.new(-10, 3, 14), V3.new(10, 60, -60), 80 },
		{ "statues", V3.new(18, 0, -112), V3.new(-16, 7, 12), V3.new(24, 8, -8), 70 },
		{ "hallend", V3.new(0, 0, -300), V3.new(8, 7, 16), V3.new(0, 14, -70), 70 },
		{ "well", up(5) + V3.new(0, 6, -400 - up(5).Z), V3.new(6, 9, 15), V3.new(10, -50, -90), 75 },
		{ "welldown", up(9), V3.new(10, 8, 16), V3.new(-20, -30, -40), 75 },
		{ "wellmid", up(15), V3.new(-14, 9, 14), V3.new(30, 0, -40), 80 },
		{ "gallery", V3.new(0, -186, -738), V3.new(8, 8, 15), V3.new(0, 40, -80), 75 },
		{ "side", V3.new(20, -136, -854), V3.new(-14, 8, 16), V3.new(30, 8, -40), 75 },
		{ "highg", V3.new(-36, -74, -986), V3.new(12, 10, 18), V3.new(0, 20, -70), 80 },
		{ "doors", V3.new(10, -146, -1210), V3.new(-10, 8, 20), V3.new(-10, 34, -80), 75 },
		{ "doorsnear", V3.new(6, -146, -1280), V3.new(10, 5, 16), V3.new(-10, 40, -30), 80 },
		{ "plate", P + V3.new(0, 0, 92), V3.new(8, 10, 20), V3.new(0, 10, -80), 75 },
		{ "above", P + V3.new(0, 0, 40), V3.new(0, 52, 34), V3.new(0, 0, -6), 70 },
		{ "whiteabove", P + V3.new(0, 0, 40), V3.new(0, 52, 34), V3.new(0, 0, -6), 70, "white" },
		{ "plateair", P + V3.new(0, 0, 60), V3.new(160, 190, 240), V3.new(0, -20, -90), 65 },
		{ "plateunder", P + V3.new(0, 0, 60), V3.new(150, -70, 170), V3.new(0, -20, -60), 75 },
		{ "white", P + V3.new(0, 0, 92), V3.new(8, 10, 20), V3.new(0, 14, -80), 75, "white" },
		{ "whiteair", P + V3.new(0, 0, 60), V3.new(160, 190, 240), V3.new(0, -20, -90), 65, "white" },
		{ "over", P + V3.new(0, 0, 92), V3.new(8, 10, 20), V3.new(0, 14, -80), 75, "over" },
		{ "warn", P + V3.new(0, 0, 60), V3.new(14, 26, 44), V3.new(0, -4, -50), 75 },
	}
	local now = 100
	for _, s in SHOTS do
		if not only or only == "all" or string.find("," .. only .. ",", "," .. s[1] .. ",", 1, true) then
			local eye, at = s[2] + s[3], s[2] + s[4]
			table.insert(list, { s[1], eye, at, s[5], me = s[2] + V3.new(0, 3, 0), state = s[6], ready = function()
				hunter(s[2], 0)
				players[1] = { Character = { FindFirstChild = function() return { Position = s[2] + V3.new(0, 3, 0) } end } }
				built.model:SetAttribute("SysPlace", s[6] or "dark")
				if s[1] == "warn" then
					-- (one of every kind)
					for i, q in { [3] = { "warn", 0, 0.8, 1 }, [4] = { "off", 0, 0.35, 1 }, [10] = { "off", 0, 0.9, 1 }, [5] = { "hang", 14, 0.45, 0.9 }, [6] = { "hang", 10, 3, 0.9 }, [12] = { "mend", 0, 0.7, 1.2 }, [2] = { "off", 0, 9, 1 } } do
						local m = workspace:FindFirstChild("Slab" .. i, true)
						m:SetAttribute("Y", q[2])
						m:SetAttribute("D", q[4])
						m:SetAttribute("A", if q[1] == "hang" then V3.new(9, 40, 0) else V3.zero)
						m:SetAttribute("T", now - q[3])
						m:SetAttribute("N", 1)
						m:SetAttribute("S", q[1])
						G.busy[i] = true
					end
				end
				local long = s[6] or G.w > 0 or G.v > 0
				for k = 1, if long then 120 else 3 do
					Place.step(if long then 0.1 else 0.3, if long then now + k * 0.1 else now, eye, s[2] + V3.new(0, 3, 0))
				end
			end })
		end
	end
	hidden = setmetatable({}, { __index = function(_, p)
		return p:GetAttribute("Veil") == 1
	end }) :: any
end

-- ═════ WRITTEN DOWN ═════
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
	if s.ready then
		for _, p in workspace:GetChildren() do
			if p.Name == "Body" then
				p:Destroy()
			end
		end
		s.ready()
	end
	local back = (eye - at).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	local cf = CF.fromMatrix(eye, right, back:Cross(right), back)
	local parts = {}
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 and not hidden[p] and (what ~= "stone" or math.abs(p.CFrame.Position.X - at.X) < 1900) then
			table.insert(parts, p)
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
		for _, v in { p.Size.X, p.Size.Y, p.Size.Z, p.Color.R, p.Color.G, p.Color.B, p.Transparency } do
			f(v)
		end
	end
	local gone = math.max(0, before - #parts)
	for i = 1, gone do
		f(#parts + i)
	end
	table.insert(frames, { total, #parts, gone })
	table.insert(chunks, buffer.tostring(b):sub(1, o))
	total += o
	before = #parts
	local line: any = { t = n, cam = { cf:GetComponents() }, fov = s[4] or 70, em = {}, bu = {}, be = {}, tr = {}, li = {} }
	line.env = s.env or {
		clock = 14, lat = 41, ambient = { 0.34, 0.33, 0.42 }, outdoor = { 0.34, 0.33, 0.42 }, brightness = 2.2, exposure = 0.3, fog = { 0.05, 0.05, 0.08 }, fogStart = 0, fogEnd = 100000, shadows = true,
		top = { 0, 0, 0 }, diffuse = 1, specular = 0.6, atmo = { density = 0.1, offset = 0, color = { 0.1, 0.1, 0.16 }, decay = { 0.05, 0.05, 0.1 }, glare = 0, haze = 0 },
		post = { { "cc", 0, 0.05, 0, rgb(C3.new(1, 1, 1)) }, { "bloom", 0.3, 20, 1.6 } },
	}
	if Moods then
		local m = Moods.get(s.state or ({ hall = "hall", hallup = "hall", statues = "hall", hallend = "hall", well = "well", welldown = "well", wellmid = "well", gallery = "gallery", side = "gallery", highg = "gallery", doors = "doors", doorsnear = "doors" })[s[1]] or "dark")
		line.env = {
			clock = m.clock, lat = 41, ambient = rgb(m.ambient), outdoor = rgb(m.outdoor), brightness = m.brightness, exposure = m.exposure, fog = rgb(m.air.color), fogStart = m.fogStart, fogEnd = m.fogEnd, shadows = true,
			top = { 0, 0, 0 }, diffuse = m.diffuse, specular = m.specular, atmo = { density = m.air.density, offset = m.air.offset, color = rgb(m.air.color), decay = rgb(m.air.decay), glare = m.air.glare, haze = m.air.haze },
			post = { { "cc", m.grade.brightness, m.grade.contrast, m.grade.saturation, rgb(m.grade.tint) }, { "bloom", m.bloom.intensity, m.bloom.size, m.bloom.threshold } },
		}
		local k = 0
		for _, l in workspace:GetDescendants() do
			if l:IsA("PointLight") and l.Enabled then
				k += 1
				local p = l.Parent.CFrame.Position
				table.insert(line.li, { k, p.X, p.Y, p.Z, l.Range, l.Brightness, rgb(l.Color) })
			end
		end
	end
	local defs = {}
	for _, e in workspace:GetDescendants() do
		if e:IsA("Beam") then
			local function keys(q: any, color: boolean?)
				local o = {}
				for _, k in q.Keypoints do
					table.insert(o, if color then { k.Time, k.Value.R, k.Value.G, k.Value.B } else { k.Time, k.Value, k.Envelope })
				end
				return o
			end
			local id = #defs + 1
			table.insert(defs, { id, { k = "Beam", tex = "", color = keys(e.Color, true), clear = keys(e.Transparency), w0 = e.Width0, w1 = e.Width1, c0 = 0, c1 = 0, segs = e.Segments, face = e.FaceCamera, emission = e.LightEmission, influence = e.LightInfluence, len = 1, mode = "Stretch", speed = 0, brightness = 1, z = e.ZOffset } })
			local host = e.Parent.CFrame
			table.insert(line.be, { id, id, { (host * CF.new(e.Attachment0.CFrame.Position)):GetComponents() }, { (host * CF.new(e.Attachment1.CFrame.Position)):GetComponents() } })
		end
	end
	if #defs > 0 then
		line.defs = defs
	end
	local tris = 0
	for _, p in parts do
		local id = p:GetAttribute("Shape")
		tris += if id then #shapes[id].s.tri / 3 else 12
	end
	print(string.format("%-10s %d parts, %d triangles, %d lights", s[1], #parts, tris, #line.li))
	table.insert(lines, serde.encode("json", line, false))
end
fs.writeFile(dir .. "/parts.bin", table.concat(chunks))
fs.writeFile(dir .. "/fx.jsonl", table.concat(lines, "\n"))
local index, faces = {}, 0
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
print("written", #list, "pictures,", faces, "faces of shapes")
