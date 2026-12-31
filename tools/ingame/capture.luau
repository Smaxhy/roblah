--[[
	WHAT A PICTURE NEEDS, WRITTEN DOWN (tools/ingame): everything that shows in Workspace, for every
	picture of the film: only what changed since the one before.

		local Capture = require("./capture")
		local c = Capture.new(World, dir)
		c.shot(t)        one picture: now
		c.finish(extra)  the rest (the shapes, the list of pictures, the sounds)

	parts.bin   for each picture: the parts that changed, 23 numbers each: its number, its shape, its
	            material, flags (1: casts a shadow), CFrame (12), Size (3), Color (3), Transparency, Reflectance,
	            0; then the numbers of those that went
	fx.jsonl    for each picture: the camera, the light and the air, lamps, emitters, beams, trails, pictures
	            on parts
	shapes.bin  the triangles of every mesh that showed: 9 numbers a corner (place in the unit box, normal, color)
	lives.bin   corners of the meshes that move by themselves, for each picture they moved in
	head.json   the lists: materials, shapes, pictures (where each begins in parts.bin), sounds
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Capture = {}
Capture.FAR = 620 -- (studs from the camera: past that nothing is written down)
Capture.FX_FAR = 260

local PRIM = { Block = 0, Ball = 1, Cylinder = 2, Wedge = 3, CornerWedge = 4, Head = 5, Sphere = 1, Brick = 0, Torso = 0 }

function Capture.new(World: any, dir: string): any
	local c: any = { frames = {}, mats = {}, matOf = {}, shapes = {}, shapeOf = {}, defs = {} }
	local read, keyOf = World.read, World.keyOf
	local ws = World.h.dm:GetService("Workspace")
	local Lighting = World.h.dm:GetService("Lighting")
	local out = buffer.create(1024 * 1024)
	local at = 0
	local chunks, written = {}, 0
	local function room(n: number)
		if at + n > buffer.len(out) then
			table.insert(chunks, { b = out, n = at })
			written += at
			out = buffer.create(math.max(1024 * 1024 * 4, n))
			at = 0
		end
	end
	local function f32(x: number)
		buffer.writef32(out, at, x)
		at += 4
	end
	local lines: { string } = {}
	local slots, free, top = {}, {}, 0

	local function matId(name: string): number
		if not c.matOf[name] then
			table.insert(c.mats, name)
			c.matOf[name] = #c.mats - 1
		end
		return c.matOf[name]
	end
	-- a shape's number: 0-9 Roblox's own, 10 on: a mesh that was built
	local function shapeId(mesh: number): number
		if not c.shapeOf[mesh] then
			table.insert(c.shapes, mesh)
			c.shapeOf[mesh] = 9 + #c.shapes
		end
		return c.shapeOf[mesh]
	end

	local function lookOf(r: any): any
		local real = r.real
		local col = real.Color
		local L: any = { r = col.R, g = col.G, b = col.B, mat = matId(real.Material.Name), refl = read(real, "Reflectance", 0) or 0, cast = read(real, "CastShadow", true) ~= false }
		local t, l = read(real, "Transparency", 0) or 0, read(real, "LocalTransparencyModifier", 0) or 0
		L.clear = 1 - (1 - math.clamp(t, 0, 1)) * (1 - math.clamp(l, 0, 1))
		local cls = r.cls
		if cls == "MeshPart" then
			local id = real:GetAttribute("IngameMesh")
			L.shape = if id then shapeId(id) else nil
			if not id then
				L.clear = 1 -- (a mesh by its id: not here)
			end
			if id and World.meshes[id].see then
				L.clear = math.max(L.clear, World.meshes[id].see)
			end
		elseif cls == "WedgePart" then
			L.shape = 3
		elseif cls == "CornerWedgePart" then
			L.shape = 4
		else
			L.shape = PRIM[real.Shape.Name] or 0
		end
		local sm = real:FindFirstChildOfClass("SpecialMesh")
		if sm then
			local kind = sm.MeshType.Name
			L.shape = PRIM[kind] or (if kind == "Wedge" then 3 elseif kind == "Cylinder" then 2 else 0)
			if kind == "Cylinder" then
				L.shape = 6 -- (this one stands along Y... Roblox's is along Y for the mesh)
			end
			L.scale, L.offset = sm.Scale, sm.Offset
		end
		return L
	end

	local camAt: any = nil
	local function put(r: any)
		local L = r.look
		if not L then
			L = lookOf(r)
			r.look = L
		end
		local cf = r.cf
		local dx, dy, dz = cf[1] - camAt.X, cf[2] - camAt.Y, cf[3] - camAt.Z
		local far = math.max(0, math.sqrt(dx * dx + dy * dy + dz * dz) - math.max(r.sx, r.sy, r.sz)) > Capture.FAR
		if L.clear >= 0.985 or far or not L.shape then
			if r.sent then
				table.insert(World.left, r.sent)
				r.sent = nil
			end
			r.far = far
			return
		end
		r.far = nil
		if not r.sent then
			if #free > 0 then
				r.sent = table.remove(free)
			else
				top += 1
				r.sent = top
			end
		end
		room(23 * 4)
		local sx, sy, sz = r.sx, r.sy, r.sz
		if L.shape == 1 and not L.scale then
			local s = math.min(sx, sy, sz)
			sx, sy, sz = s, s, s
		elseif L.shape == 2 and not L.scale then
			local s = math.min(sy, sz)
			sy, sz = s, s
		end
		local x, y, z = cf[1], cf[2], cf[3]
		if L.scale then
			sx, sy, sz = sx * L.scale.X, sy * L.scale.Y, sz * L.scale.Z
			if L.shape == 5 then
				-- (the classic head: as wide as it is tall)
				local w = math.min(sx, sz)
				sx, sz = w, w
			end
			local o = L.offset
			x += cf[4] * o.X + cf[5] * o.Y + cf[6] * o.Z
			y += cf[7] * o.X + cf[8] * o.Y + cf[9] * o.Z
			z += cf[10] * o.X + cf[11] * o.Y + cf[12] * o.Z
		end
		f32(r.sent)
		f32(L.shape)
		f32(L.mat)
		f32(if L.cast then 1 else 0)
		f32(x)
		f32(y)
		f32(z)
		for i = 4, 12 do
			f32(cf[i])
		end
		f32(sx)
		f32(sy)
		f32(sz)
		f32(L.r)
		f32(L.g)
		f32(L.b)
		f32(L.clear)
		c.n += 1
	end

	-- numbers short enough for the lines
	local function n3(x: number): number
		return if x ~= x or math.abs(x) == math.huge then 0 else math.floor(x * 1000 + 0.5) / 1000
	end
	local function rgb(k: any): { number }
		return { n3(k.R), n3(k.G), n3(k.B) }
	end
	local function seq(s: any): { any }
		local o = {}
		if typeof(s) == "ColorSequence" then
			for _, k in s.Keypoints do
				table.insert(o, { n3(k.Time), n3(k.Value.R), n3(k.Value.G), n3(k.Value.B) })
			end
		elseif typeof(s) == "NumberSequence" then
			for _, k in s.Keypoints do
				table.insert(o, { n3(k.Time), n3(k.Value), n3(k.Envelope) })
			end
		end
		return o
	end
	local function range(r: any, d: number): { number }
		return if typeof(r) == "NumberRange" then { n3(r.Min), n3(r.Max) } else { d, d }
	end
	local function twelve(cf: any): { number }
		local o = { cf:GetComponents() }
		for i = 1, 12 do
			o[i] = math.floor(o[i] * 10000 + 0.5) / 10000
		end
		return o
	end
	local function name(e: any): string
		return if typeof(e) == "EnumItem" then e.Name else tostring(e)
	end
	local function tex(real: any): string
		return tostring(read(real, "Texture", ""))
	end
	local DEF: { [string]: (any) -> any } = {}
	function DEF.ParticleEmitter(e)
		local acc = read(e, "Acceleration", nil)
		local spread = read(e, "SpreadAngle", nil)
		return {
			tex = tex(e), color = seq(read(e, "Color", nil)), size = seq(read(e, "Size", nil)), clear = seq(read(e, "Transparency", nil)), squash = seq(read(e, "Squash", nil)),
			life = range(read(e, "Lifetime", nil), 5), speed = range(read(e, "Speed", nil), 5), rot = range(read(e, "Rotation", nil), 0), rotSpeed = range(read(e, "RotSpeed", nil), 0),
			spread = if spread then { n3(spread.X), n3(spread.Y) } else { 0, 0 }, acc = if acc then { n3(acc.X), n3(acc.Y), n3(acc.Z) } else { 0, 0, 0 }, drag = n3(read(e, "Drag", 0) or 0),
			rate = n3(read(e, "Rate", 20) or 0), emission = n3(read(e, "LightEmission", 0) or 0), influence = n3(read(e, "LightInfluence", 1) or 0), dir = name(read(e, "EmissionDirection", "Top")), locked = read(e, "LockedToPart", false) == true,
			inherit = n3(read(e, "VelocityInheritance", 0) or 0), z = n3(read(e, "ZOffset", 0) or 0), orient = name(read(e, "Orientation", "FacingCamera")), shape = name(read(e, "Shape", "Box")), style = name(read(e, "ShapeStyle", "Volume")), inout = name(read(e, "ShapeInOut", "Outward")),
			brightness = n3(read(e, "Brightness", 1) or 1), time = n3(read(e, "TimeScale", 1) or 1), book = name(read(e, "FlipbookLayout", "None")), bookMode = name(read(e, "FlipbookMode", "Loop")),
		}
	end
	function DEF.Beam(e)
		return {
			tex = tex(e), color = seq(read(e, "Color", nil)), clear = seq(read(e, "Transparency", nil)), w0 = n3(read(e, "Width0", 1) or 1), w1 = n3(read(e, "Width1", 1) or 1), c0 = n3(read(e, "CurveSize0", 0) or 0), c1 = n3(read(e, "CurveSize1", 0) or 0),
			segs = read(e, "Segments", 10) or 10, face = read(e, "FaceCamera", false) == true, emission = n3(read(e, "LightEmission", 0) or 0), influence = n3(read(e, "LightInfluence", 0) or 0), len = n3(read(e, "TextureLength", 1) or 1), mode = name(read(e, "TextureMode", "Stretch")), speed = n3(read(e, "TextureSpeed", 1) or 0),
			brightness = n3(read(e, "Brightness", 1) or 1), z = n3(read(e, "ZOffset", 0) or 0),
		}
	end
	function DEF.Trail(e)
		return {
			tex = tex(e), color = seq(read(e, "Color", nil)), clear = seq(read(e, "Transparency", nil)), width = seq(read(e, "WidthScale", nil)), life = n3(read(e, "Lifetime", 2) or 2), face = read(e, "FaceCamera", false) == true, emission = n3(read(e, "LightEmission", 0) or 0),
			brightness = n3(read(e, "Brightness", 1) or 1), min = n3(read(e, "MinLength", 0.1) or 0.1), max = n3(read(e, "MaxLength", 0) or 0), mode = name(read(e, "TextureMode", "Stretch")), len = n3(read(e, "TextureLength", 1) or 1),
		}
	end
	local newDefs: { any } = {}
	local function defOf(o: any, cls: string): number
		if o.def and o.defV == o.v then
			return o.def
		end
		local d = DEF[cls](o.real)
		d.k = cls
		local s = serde.encode("json", d, false)
		local id = c.defs[s]
		if not id then
			c.defN = (c.defN or 0) + 1
			id = c.defN
			c.defs[s] = id
			table.insert(newDefs, { id, d })
		end
		o.def, o.defV = id, o.v
		return id
	end
	local function closeTo(p: any): boolean
		return (p - camAt).Magnitude < Capture.FX_FAR
	end
	local function on(real: any): boolean
		return read(real, "Enabled", true) ~= false
	end
	c.missed = {} :: { [string]: number }

	local function effects(line: any)
		local emitters, bursts, beams, trails, lamps, highs = {}, {}, {}, {}, {}, {}
		for k, o in World.others.ParticleEmitter do
			if on(o.real) and (read(o.real, "Rate", 20) or 0) > 0 then
				local e = World.emitterAt(o.real)
				if e and closeTo(e.cf.Position) then
					table.insert(emitters, { k, defOf(o, "ParticleEmitter"), twelve(e.cf), { n3(e.size.X), n3(e.size.Y), n3(e.size.Z) } })
				end
			end
		end
		for _, b in World.emits do
			if b.at and closeTo(b.at.cf.Position) then
				local o = World.others.ParticleEmitter[b.key] or { real = b.real, v = 0 }
				local ok, id = pcall(defOf, o, "ParticleEmitter")
				if ok then
					table.insert(bursts, { b.key, id, twelve(b.at.cf), { n3(b.at.size.X), n3(b.at.size.Y), n3(b.at.size.Z) }, math.floor(b.n) })
				end
			end
		end
		World.emits = {}
		for k, o in World.others.Beam do
			if on(o.real) then
				local a, b = o.real.Attachment0, o.real.Attachment1
				if a and b then
					local x, y = World.worldOf(a), World.worldOf(b)
					if closeTo(x.Position) or closeTo(y.Position) then
						table.insert(beams, { k, defOf(o, "Beam"), twelve(x), twelve(y) })
					end
				end
			end
		end
		for k, o in World.others.Trail do
			local a, b = o.real.Attachment0, o.real.Attachment1
			if a and b then
				local x, y = World.worldOf(a).Position, World.worldOf(b).Position
				if closeTo(x) then
					table.insert(trails, { k, defOf(o, "Trail"), { n3(x.X), n3(x.Y), n3(x.Z), n3(y.X), n3(y.Y), n3(y.Z) }, if on(o.real) then 1 else 0 })
				end
			end
		end
		for _, cls in { "PointLight", "SpotLight", "SurfaceLight" } do
			for k, o in World.others[cls] do
				local power = read(o.real, "Brightness", 1) or 1
				if on(o.real) and power > 0.01 then
					local e = World.emitterAt(o.real)
					if e and (e.cf.Position - camAt).Magnitude < 220 then
						local p = e.cf.Position
						-- (no lamp of Roblox reaches further than 60 studs, whatever is asked of it)
						local l: any = { k, n3(p.X), n3(p.Y), n3(p.Z), n3(math.min(read(o.real, "Range", 8) or 8, 60)), n3(power), rgb(read(o.real, "Color", nil)) }
						if cls ~= "PointLight" then
							local face = name(read(o.real, "Face", "Front"))
							local way = ({ Front = -e.cf.ZVector, Back = e.cf.ZVector, Top = e.cf.YVector, Bottom = -e.cf.YVector, Left = -e.cf.XVector, Right = e.cf.XVector })[face]
							l[8] = { n3(way.X), n3(way.Y), n3(way.Z), n3(read(o.real, "Angle", 90) or 90) }
						end
						table.insert(lamps, l)
					end
				end
			end
		end
		-- (a Highlight: what it lies on takes its color; its outline isn't drawn)
		for _, o in World.others.Highlight do
			local h = o.real
			local fill = 1 - (read(h, "FillTransparency", 0.5) or 0.5)
			if on(h) and fill > 0.02 then
				local who = read(h, "Adornee", nil) or h.Parent
				who = World.realOf[who] or who
				local ids = {}
				local function one(p: any)
					local r = p:IsA("BasePart") and World.parts[keyOf(p)]
					if r and r.sent then
						table.insert(ids, r.sent)
					end
				end
				if who then
					one(who)
					for _, d in who:GetDescendants() do
						one(d)
					end
				end
				if #ids > 0 then
					table.insert(highs, { rgb(read(h, "FillColor", World.h.roblox.Color3.new(1, 0, 0))), n3(fill), ids })
				end
			end
		end
		line.em, line.bu, line.be, line.tr, line.li = emitters, bursts, beams, trails, lamps
		if #highs > 0 then
			line.hi = highs
		end
		if #newDefs > 0 then
			line.defs = newDefs
			newDefs = {}
		end
	end

	local lastEnv = ""
	local function air(line: any)
		local L = Lighting
		local function g(k: string, d: any): any
			return read(L, k, d)
		end
		local C3 = World.h.roblox.Color3
		local dark = C3.new(0.27, 0.27, 0.27)
		local e: any = {
			clock = n3(g("ClockTime", nil) or 14), lat = n3(g("GeographicLatitude", 41.7)), ambient = rgb(g("Ambient", dark)), outdoor = rgb(g("OutdoorAmbient", dark)), brightness = n3(g("Brightness", 2)),
			exposure = n3(g("ExposureCompensation", 0)), fog = rgb(g("FogColor", C3.new(0.75, 0.75, 0.75))), fogStart = n3(g("FogStart", 0)), fogEnd = n3(math.min(100000, g("FogEnd", 100000))), shadows = g("GlobalShadows", true),
			top = rgb(g("ColorShift_Top", C3.new())), diffuse = n3(g("EnvironmentDiffuseScale", 0)), specular = n3(g("EnvironmentSpecularScale", 0)),
		}
		local tod = g("TimeOfDay", nil)
		if g("ClockTime", nil) == nil and type(tod) == "string" then
			local hh, mm = string.match(tod, "(%d+):(%d+)")
			e.clock = (tonumber(hh) or 14) + (tonumber(mm) or 0) / 60
		end
		e.post = {}
		for _, root in { L, ws.CurrentCamera or World.api.camera() } do
			for _, d in root:GetChildren() do
				local cls = d.ClassName
				if cls == "Atmosphere" then
					e.atmo = { density = n3(read(d, "Density", 0.395)), offset = n3(read(d, "Offset", 0)), color = rgb(read(d, "Color", C3.new(0.78, 0.67, 0.42))), decay = rgb(read(d, "Decay", C3.new(0.36, 0.24, 0.05))), glare = n3(read(d, "Glare", 0)), haze = n3(read(d, "Haze", 0)) }
				elseif cls == "ColorCorrectionEffect" and on(d) then
					table.insert(e.post, { "cc", n3(read(d, "Brightness", 0)), n3(read(d, "Contrast", 0)), n3(read(d, "Saturation", 0)), rgb(read(d, "TintColor", C3.new(1, 1, 1))) })
				elseif cls == "BloomEffect" and on(d) then
					table.insert(e.post, { "bloom", n3(read(d, "Intensity", 0.4)), n3(read(d, "Size", 24)), n3(read(d, "Threshold", 0.95)) })
				elseif cls == "BlurEffect" and on(d) then
					table.insert(e.post, { "blur", n3(read(d, "Size", 24)) })
				elseif cls == "DepthOfFieldEffect" and on(d) then
					table.insert(e.post, { "dof", n3(read(d, "FarIntensity", 0.75)), n3(read(d, "FocusDistance", 0.05)), n3(read(d, "InFocusRadius", 10)), n3(read(d, "NearIntensity", 0.75)) })
				elseif cls == "SunRaysEffect" and on(d) then
					table.insert(e.post, { "rays", n3(read(d, "Intensity", 0.25)), n3(read(d, "Spread", 1)) })
				elseif cls == "Sky" then
					e.sky = { stars = read(d, "StarCount", 3000), moon = read(d, "MoonAngularSize", 11), sun = read(d, "SunAngularSize", 21) }
				end
			end
		end
		local s = serde.encode("json", e, false)
		if s ~= lastEnv then
			lastEnv = s
			line.env = e
		end
	end

	-- meshes whose corners moved since the last picture: all their corners again (lives.bin: 3 numbers each)
	local lives, livesAt = {}, 0
	local function moving(line: any)
		local list = {}
		for id in World.changed do
			local num = c.shapeOf[id]
			if num then
				World.changed[id] = nil
				local mesh = World.meshes[id]
				local em, size, mid = mesh.em, mesh.size, mesh.mid
				local n = #em.V
				local b = buffer.create(n * 12)
				local ix, iy, iz = 1 / math.max(1e-6, size.X), 1 / math.max(1e-6, size.Y), 1 / math.max(1e-6, size.Z)
				for i, v in em.V do
					local o = (i - 1) * 12
					buffer.writef32(b, o, (v.X - mid.X) * ix)
					buffer.writef32(b, o + 4, (v.Y - mid.Y) * iy)
					buffer.writef32(b, o + 8, (v.Z - mid.Z) * iz)
				end
				if not c.liveOf then
					c.liveOf = {}
				end
				if not c.liveOf[num] then
					-- (which corner of which face each is: once)
					local flat = {}
					for _, f in em.T do
						for i = 1, 3 do
							table.insert(flat, f[i] - 1)
						end
					end
					c.liveOf[num] = flat
				end
				table.insert(lives, b)
				table.insert(list, { num, livesAt, n })
				livesAt += n * 12
			end
		end
		if #list > 0 then
			line.lv = list
		end
	end

	local count = 0
	local lookedFrom: any = nil
	function c.shot(t: number)
		local cam = World.api.camera()
		local cf = cam.CFrame
		camAt = cf.Position
		local start = written + at
		c.n = 0
		if count % 24 == 0 or not lookedFrom or (camAt - lookedFrom).Magnitude > 150 then
			-- (what was too far may have come near; at once when the camera is somewhere else: a film right after a journey
			-- was drawn in an empty red sky for eight seconds)
			lookedFrom = camAt
			for k, r in World.parts do
				if r.far ~= false and not r.sent then
					World.fresh[k] = r
				end
			end
		end
		for _, r in World.fresh do
			put(r)
		end
		table.clear(World.fresh)
		local n = c.n
		local left = World.left
		World.left = {}
		room(#left * 4)
		for _, id in left do
			f32(id)
			table.insert(free, id)
		end
		-- (a number that is free again is used from the next picture on)
		count += 1
		local line: any = { t = n3(t), cam = twelve(cf), fov = n3(read(cam, "FieldOfView", 70)) }
		air(line)
		effects(line)
		moving(line)
		table.insert(lines, serde.encode("json", line, false))
		table.insert(c.frames, { start, n, #left })
	end

	-- one shape's corners
	local function corners(mesh: any, b: any, o: number): number
		local em, size, mid = mesh.em, mesh.size, mesh.mid
		local ix, iy, iz = 1 / math.max(1e-6, size.X), 1 / math.max(1e-6, size.Y), 1 / math.max(1e-6, size.Z)
		local function corner(x: number, y: number, z: number, nx: number, ny: number, nz: number, r: number, g: number, bl: number)
			nx, ny, nz = nx * size.X, ny * size.Y, nz * size.Z
			local l = math.sqrt(nx * nx + ny * ny + nz * nz)
			l = if l > 1e-9 then 1 / l else 0
			for i, v in { (x - mid.X) * ix, (y - mid.Y) * iy, (z - mid.Z) * iz, nx * l, ny * l, nz * l, r, g, bl } do
				buffer.writef32(b, o + (i - 1) * 4, v)
			end
			o += 36
		end
		if em.codec then
			local K, m = World.Codec, em.codec
			local s = m.scale or { 1, 1, 1 }
			local tb = K.triangles(m)
			local flat = bit32.band(m.flags, K.FLAG_FLAT) ~= 0
			local tones, which = nil, nil
			if bit32.band(m.flags, K.FLAG_PAINT) ~= 0 then
				tones, which = K.paint(m)
			end
			local painted = bit32.band(m.flags, K.FLAG_COLORS) ~= 0
			for q = 0, m.nt - 1 do
				local v = { buffer.readu32(tb, q * 12), buffer.readu32(tb, q * 12 + 4), buffer.readu32(tb, q * 12 + 8) }
				local fx, fy, fz
				if flat then
					fx, fy, fz = K.faceNormal(m, v[1], v[2], v[3])
				end
				local tone = tones and which and tones[buffer.readu8(which, q) + 1]
				for _, i in v do
					local x, y, z = K.position(m, i)
					local nx, ny, nz = fx, fy, fz
					if not flat then
						nx, ny, nz = K.normal(m, i)
					end
					local r, g, bl = 1, 1, 1
					if tone then
						r, g, bl = tone[1] / 255, tone[2] / 255, tone[3] / 255
					elseif painted then
						r, g, bl = K.color(m, i)
					end
					corner(x * s[1], y * s[2], z * s[3], nx, ny, nz, r, g, bl)
				end
			end
			return o
		end
		-- (a mesh without normals of its own is smooth: every corner leans as its faces do)
		local soft = {}
		for f, t in em.T do
			if not em.TN[f] then
				local a, b2, d = em.V[t[1]], em.V[t[2]], em.V[t[3]]
				local fn = (b2 - a):Cross(d - a)
				for i = 1, 3 do
					soft[t[i]] = if soft[t[i]] then soft[t[i]] + fn else fn
				end
			end
		end
		for f, t in em.T do
			local tn, tc = em.TN[f], em.TC[f]
			for i = 1, 3 do
				local p = em.V[t[i]]
				local nn = tn and em.N[tn[i]] or soft[t[i]] or World.h.roblox.Vector3.new()
				local k = tc and em.C[tc[i]]
				corner(p.X, p.Y, p.Z, nn.X, nn.Y, nn.Z, k and k[1] or 1, k and k[2] or 1, k and k[3] or 1)
			end
		end
		return o
	end
	function c.finish(extra: any)
		table.insert(chunks, { b = out, n = at })
		-- (one file, whole)
		local total = 0
		for _, k in chunks do
			total += k.n
		end
		local all = buffer.create(total)
		local o = 0
		for _, k in chunks do
			buffer.copy(all, o, k.b, 0, k.n)
			o += k.n
		end
		fs.writeFile(dir .. "/parts.bin", all)
		fs.writeFile(dir .. "/fx.jsonl", table.concat(lines, "\n"))
		local index, tris = {}, 0
		for _, id in c.shapes do
			local em = World.meshes[id].em
			local nt = if em.codec then em.codec.nt else #em.T
			table.insert(index, { tris, nt })
			tris += nt
		end
		local b = buffer.create(tris * 3 * 36)
		o = 0
		for _, id in c.shapes do
			o = corners(World.meshes[id], b, o)
		end
		fs.writeFile(dir .. "/shapes.bin", b)
		local lb = buffer.create(livesAt)
		o = 0
		for _, q in lives do
			buffer.copy(lb, o, q)
			o += buffer.len(q)
		end
		fs.writeFile(dir .. "/lives.bin", lb)
		local head: any = { mats = c.mats, shapes = index, frames = c.frames, lives = {} }
		for num, flat in c.liveOf or {} do
			table.insert(head.lives, { num, flat })
		end
		for k, v in extra or {} do
			head[k] = v
		end
		fs.writeFile(dir .. "/head.json", serde.encode("json", head, false))
		return { bytes = total, tris = tris, shapes = #index }
	end
	return c
end

return Capture
