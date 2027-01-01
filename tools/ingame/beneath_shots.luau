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
Loader.globals.game = { GetService = function(_, name)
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
	local p = make({ pos = m.v, col = m.c, tri = m.t })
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
	local back = (eye - at).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	local cf = CF.fromMatrix(eye, right, back:Cross(right), back)
	local parts = {}
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 and (what ~= "stone" or math.abs(p.CFrame.Position.X - at.X) < 1900) then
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
