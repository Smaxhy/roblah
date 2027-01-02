--[[
	PICTURES OF THE STREETS (BitLeveling), without a whole game: the city as the server builds it, the places on the lots
	as each client draws them, every sign with its words, dressed with Roblox's own shapes (Hunter/SolidKit) or plain.

		lune run tools/ingame/city_shots OUTDIR [solid|plain] [shot,...|all] [owned|sale] [hour]
		THREE_DIR=... node tools/ingame/draw.js OUTDIR          OUTDIR/pic/0000.jpg...
	A shot: a name of SHOTS, or "lot:<id>[:side]", "sign:<words>", "at:x:y:z:tx:ty:tz"
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Scene = require("../../tests/city_scene")
local roblox = Scene.roblox
local V3, CF = roblox.Vector3, roblox.CFrame
local dir, look, only, whose, hour = process.args[1], process.args[2] or "solid", process.args[3] or "all", process.args[4] or "sale", tonumber(process.args[5] or "13")
fs.writeDir(dir)
Scene.lots(process.env.DETAIL or "full", whose == "owned", tonumber(process.env.LEVEL or ""))
local Map = Scene.Map
local Moods = Scene.require(Scene.shared.Hunter.WorldMoods)

local function rotOf(f: string): any
	return ({ Front = CF.new(), Back = CF.Angles(0, math.pi, 0), Left = CF.Angles(0, math.pi / 2, 0), Right = CF.Angles(0, -math.pi / 2, 0), Top = CF.Angles(-math.pi / 2, 0, 0), Bottom = CF.Angles(math.pi / 2, 0, 0) } :: any)[f]
end
local signs = {}
for _, g in Scene.root:GetDescendants() do
	if g:IsA("SurfaceGui") and g.Parent:IsA("BasePart") then
		local p, f = g.Parent, g.Face.Name
		local s = p.Size
		local across = f == "Left" or f == "Right"
		local flat = f == "Top" or f == "Bottom"
		local out = if across then s.X elseif flat then s.Y else s.Z
		-- (+Z of this frame looks out of the face)
		local cf = p.CFrame * rotOf(f) * CF.new(0, 0, -out / 2 - 0.012) * CF.Angles(0, math.pi, 0)
		local e = { cf = { cf:GetComponents() }, w = if across then s.Z else s.X, h = if flat then s.Z else s.Y, px = g.CanvasSize.X, py = g.CanvasSize.Y, labels = {}, name = p.Name, at = p.CFrame.Position, out = cf.ZVector }
		for _, l in g:GetDescendants() do
			if l:IsA("TextLabel") or l:IsA("Frame") then
				local c = l.BackgroundColor3
				local t = if l:IsA("TextLabel") then l else nil
				table.insert(e.labels, { x = l.Position.X.Scale + l.Position.X.Offset / e.px, y = l.Position.Y.Scale + l.Position.Y.Offset / e.py, w = l.Size.X.Scale + l.Size.X.Offset / e.px, h = l.Size.Y.Scale + l.Size.Y.Offset / e.py,
					bg = if l.BackgroundTransparency < 0.9 then { c.R, c.G, c.B } else nil, text = t and t.Text, color = t and { t.TextColor3.R, t.TextColor3.G, t.TextColor3.B }, size = t and not t.TextScaled and t.TextSize or nil })
				e.words = t and t.Text or e.words
			end
		end
		table.insert(signs, e)
	end
end
-- the cameras
local shots = {}
local function shot(name: string, eye: any, at: any, fov: number?)
	table.insert(shots, { name, eye, at, fov or 70 })
end
local asked = if only == "all" then { "lot:home_rooftop", "lot:home_rooftop:side", "sign:Persimmon Row", "sign:RIVER BIKES", "sign:THE RICE BOWL", "shops" } else string.split(only, ",")
local LOOSE = {}
for _, q in asked do
	local a = string.split(q, ":")
	if a[1] == "lot" then
		local lot = Map.lots[a[2]]
		local side = if a[3] == "side" then V3.new(30, 9, 22) elseif a[3] == "left" then V3.new(-30, 9, 22) else V3.new(tonumber(a[3]) or 6, 8, tonumber(a[4]) or 40)
		shot(q, lot.at * side, lot.at * V3.new(0, if a[3] then 9 else 10, 0))
	elseif a[1] == "sign" then
		local n = 0
		for _, e in signs do
			if e.words and string.find(e.words, a[2], 1, true) and n < (tonumber(a[3]) or 1) then
				n += 1
				local o = e.out
				shot(q, e.at + o * (tonumber(a[4]) or 24) + V3.new(o.Z * 5, -3, -o.X * 5), e.at, 70)
			end
		end
	elseif a[1] == "at" then
		local n = {}
		for i = 2, 7 do
			n[i] = tonumber(a[i])
		end
		shot(q, V3.new(n[2], n[3], n[4]), V3.new(n[5], n[6], n[7]))
	elseif a[1] == "shops" then
		-- (every kind of shop front, one of each block kind)
		local seen = {}
		for _, s in Map.shops do
			local m = s.model
			local mass = m:FindFirstChild("Mass")
			local r = mass and mass:GetAttribute("WorldRole")
			local k = tostring(r)
			if r and (seen[k] or 0) < (tonumber(a[2]) or 1) then
				seen[k] = (seen[k] or 0) + 1
				shot("shop " .. k, s.door + s.dir * 34 + V3.new(s.dir.Z * 10, 7, -s.dir.X * 10), s.door + V3.new(0, 12, 0))
			end
		end
	end
end
local REACH = tonumber(process.env.REACH or "") or 170
-- (each place near a camera is dressed as fine as it is there: nearest camera)
if look ~= "plain" then
	Scene.SolidKit.start()
	local laid = 0
	local list = {}
	for _, p in Scene.city:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldRole") then
			table.insert(list, p)
		end
	end
	for _, p in list do
		local d = math.huge
		for _, s in shots do
			d = math.min(d, (p.CFrame.Position - s[2]).Magnitude)
		end
		if d < REACH then
			Scene.SolidKit.most = tonumber(process.env.MOST or "") or Scene.SolidKit.detail(d)
			laid += Scene.WorldKit.dressOne(p)
		end
	end
	print("solids", laid)
end
local parts = {}
for _, d in Scene.root:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 0.98 then
		table.insert(parts, d)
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
local function rgb(c: any)
	return { c.R, c.G, c.B }
end
local chunks, total, frames, lines, before = {}, 0, {}, {}, 0
local mood = Moods.outdoor("city", hour, "clear")
for n, s in shots do
	local eye, at = s[2], s[3]
	local back = (eye - at).Unit
	local right = V3.new(0, 1, 0):Cross(back).Unit
	local cf = CF.fromMatrix(eye, right, back:Cross(right), back)
	local near = {}
	for _, d in parts do
		if (d.CFrame.Position - eye).Magnitude - d.Size.Magnitude / 2 < 420 then
			table.insert(near, d)
		end
	end
	local b, o = buffer.create((#near * 23 + before) * 4 + 4), 0
	local function f(x: number)
		buffer.writef32(b, o, x)
		o += 4
	end
	for i, d in near do
		local cls, size, shape = d.ClassName, d.Size, 0
		if cls == "WedgePart" then
			shape = 3
		elseif cls == "CornerWedgePart" then
			shape = 4
		elseif cls == "Part" then
			shape = ({ Ball = 1, Cylinder = 2, Wedge = 3, CornerWedge = 4 } :: any)[d.Shape.Name] or 0
		end
		for _, k in d:GetChildren() do
			if k:IsA("SpecialMesh") then
				shape = if k.MeshType == roblox.Enum.MeshType.Sphere then 1 else shape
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
	for i = 1, math.max(0, before - #near) do
		f(#near + i)
	end
	table.insert(frames, { total, #near, math.max(0, before - #near) })
	table.insert(chunks, buffer.tostring(b):sub(1, o))
	total += o
	before = #near
	local a = mood.air or mood.atmosphere
	table.insert(lines, serde.encode("json", {
		t = n, cam = { cf:GetComponents() }, fov = s[4], em = {}, bu = {}, be = {}, tr = {}, li = {},
		env = {
			clock = hour, lat = 41, ambient = rgb(mood.ambient), outdoor = rgb(mood.outdoor), brightness = mood.brightness, exposure = mood.exposure, fog = { 0.7, 0.8, 0.95 }, fogStart = mood.fogStart or 1000, fogEnd = mood.fogEnd or 4000, shadows = true,
			top = { 0, 0, 0 }, diffuse = mood.diffuse, specular = mood.specular, atmo = { density = a.density, offset = a.offset, color = rgb(a.color), decay = rgb(a.decay), glare = a.glare, haze = a.haze },
			post = {},
		},
	}, false))
	print(n - 1, s[1], #near, "parts")
end
local rows = {}
for _, e in signs do
	table.insert(rows, { cf = e.cf, w = e.w, h = e.h, px = e.px, py = e.py, labels = e.labels })
end
fs.writeFile(dir .. "/parts.bin", table.concat(chunks))
fs.writeFile(dir .. "/fx.jsonl", table.concat(lines, "\n"))
fs.writeFile(dir .. "/shapes.bin", buffer.create(4))
fs.writeFile(dir .. "/head.json", serde.encode("json", { mats = mats, shapes = {}, frames = frames, lives = {}, signs = rows, fps = 24 }, false))
