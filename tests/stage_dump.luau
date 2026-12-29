--[[
	A FRAME OF THE STAGE (tests/stage_env), written out as JSON for tools/blender/front_shots.py to draw
	with the game's own meshes: the camera, the light, the world's parts (with their world-kit roles),
	the rigs' parts (with their garment, kit and weapon meshes), lights, beams, bursts, signs.
		Dump.kit(env)              the mesh roles the client would have (call before building rigs)
		Dump.write(env, path, note?)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local I = roblox.Instance

local Dump = {}
local V = roblox.Vector3
local DIRS = { Top = V.new(0, 1, 0), Bottom = V.new(0, -1, 0), Front = V.new(0, 0, -1), Back = V.new(0, 0, 1), Right = V.new(1, 0, 0), Left = V.new(-1, 0, 0) }

local function r4(x: number): number
	return math.floor(x * 1e4 + 0.5) / 1e4
end
local function cf12(cf: any): { number }
	local t = { cf:GetComponents() }
	for i, v in t do
		t[i] = r4(v)
	end
	return t
end
local function c255(c: any): { number }
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
-- (what a client's own fade leaves of it)
local function tr(p: any): number
	local ok, m = pcall(function()
		return p.LocalTransparencyModifier
	end)
	return if ok and type(m) == "number" and m > 0 then 1 - (1 - p.Transparency) * (1 - m) else p.Transparency
end
local function shapeOf(p: any): string
	if p:IsA("WedgePart") then
		return "Wedge"
	elseif p:IsA("CornerWedgePart") then
		return "CornerWedge"
	end
	local sm = p:FindFirstChildWhichIsA("SpecialMesh")
	if sm then
		return sm.MeshType.Name
	end
	return if p:IsA("Part") then p.Shape.Name else "Block"
end
local function at(d: any): any?
	if d:IsA("BasePart") then
		return d.CFrame
	elseif d:IsA("Attachment") then
		local up = d.Parent and at(d.Parent)
		return up and up * d.CFrame
	end
	return nil
end
local function mid(seq: any): number
	local k, n = 0, 0
	for _, p in seq.Keypoints do
		k += p.Value
		n += 1
	end
	return if n > 0 then k / n else 0
end

-- (a beam's own fade, at eight places along it)
local function along(seq: any): { number }
	local out, ks = {}, seq.Keypoints
	for i = 0, 7 do
		local u = (i + 0.5) / 8
		local v = ks[1].Value
		for k = 1, #ks - 1 do
			local a, b = ks[k], ks[k + 1]
			if u >= a.Time then
				v = a.Value + (b.Value - a.Value) * math.clamp((u - a.Time) / math.max(1e-6, b.Time - a.Time), 0, 1)
			end
		end
		table.insert(out, math.floor((1 - v) * 1e4 + 0.5) / 1e4)
	end
	return out
end

local armNames: { string }? = nil
function Dump.kit(env: any)
	local MeshLibrary = env.hunter("MeshLibrary")
	local kit = I.new("Model")
	kit.Name = MeshLibrary.KIT_NAME
	for _, role in MeshLibrary.ROLES do
		local m = I.new("MeshPart")
		m.Name = role
		m.Parent = kit
	end
	if not armNames then
		armNames = {}
		for _, pack in { "weapon_mesh", "weapon_mesh_more" } do
			for name in serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/" .. pack .. ".json.gz"))) do
				table.insert(armNames :: any, name)
			end
		end
	end
	local arms = I.new("Folder")
	for _, name in armNames :: any do
		local m = I.new("MeshPart")
		m.Name = name
		m.Parent = arms
	end
	MeshLibrary.arms = arms
	MeshLibrary.setKit(kit)
end

-- is this part one of a rig's (a Hunter's or a monster's)?
local function rigOf(d: any, top: any): any?
	local a = d.Parent
	while a and a ~= top do
		if a:IsA("Model") and (a:GetAttribute("R6Look") or a:GetAttribute("Gait") or a:GetAttribute("Actor")) then
			return a
		end
		a = a.Parent
	end
	return nil
end

-- A MONSTER WITH A MODEL OF ITS OWN (Hunter/MonsterKit): what a client puts over its blocks. Each of
-- its meshes is written once, beside the frames (Dump.meshes: a folder), for the drawer to read.
Dump.meshes = nil :: string?
-- (false: the city's and the dungeons' parts are drawn as they stand, not as the meshes they would wear:
-- what a player sees where the place may not build any)
Dump.roles = true
local meshOf: { [string]: string } = {}
local function modelled(env: any, rig: any, out: any): boolean
	local id = rig:GetAttribute("MonsterDesign")
	local root = rig:FindFirstChild("HumanoidRootPart")
	if not Dump.meshes or type(id) ~= "string" or not root then
		return false
	end
	local Kit = env.hunter("MonsterKit")
	id = Kit.keyOf(rig) or id
	local d = Kit.design(id)
	if not d then
		return false
	end
	local s = root.Size.Y / d.root.Y
	local rank = rig:GetAttribute("MonsterRank") or 9
	-- (a Highlight over all of it: how much of its colour, over the model's own)
	local fill = nil
	for _, h in env.workspace:GetDescendants() do
		if h:IsA("Highlight") and h.Enabled and h.Adornee == rig and h.FillTransparency < 0.99 then
			fill = { r4(h.FillColor.R), r4(h.FillColor.G), r4(h.FillColor.B), r4(1 - h.FillTransparency) }
		end
	end
	local hurt = rig:GetAttribute("Enraged") == true or (tonumber(rig:GetAttribute("Phase")) or 1) >= 2
	for i, g in Kit.groups(id) do
		local host = rig:FindFirstChild(d.joints[g.joint].name)
		if not host or g.rank > rank or not Kit.shows(g.phase, hurt) then
			continue
		end
		local clear = 0
		pcall(function()
			clear = host.LocalTransparencyModifier or 0
		end)
		if clear > 0.97 then
			continue
		end
		local key = string.gsub(g.name, "[^%w_%-]", ".")
		if not meshOf[key] then
			local m = Kit.mesh(d, g)
			local v, c, t = table.create(m.nv * 3), table.create(m.nt * 3), table.create(m.nt * 3)
			for k = 0, m.nv - 1 do
				table.insert(v, r4(buffer.readu16(m.buf, m.offX + k * 2) / 65535 - 0.5))
				table.insert(v, r4(buffer.readu16(m.buf, m.offY + k * 2) / 65535 - 0.5))
				table.insert(v, r4(buffer.readu16(m.buf, m.offZ + k * 2) / 65535 - 0.5))
			end
			for k = 0, m.nt - 1 do
				local col = m.colours[buffer.readu8(m.which, k) + 1] or { 200, 200, 200 }
				for q = 1, 3 do
					table.insert(c, col[q])
					table.insert(t, buffer.readu32(m.tri, k * 12 + (q - 1) * 4))
				end
			end
			fs.writeDir(Dump.meshes)
			meshOf[key] = Dump.meshes .. "/" .. key .. ".json"
			fs.writeFile(meshOf[key], serde.encode("json", { v = v, t = t, c = c }))
		end
		local rest = d.joints[g.joint].rest
		local to = rest:ToObjectSpace(roblox.CFrame.new(g.at))
		to = roblox.CFrame.new(to.Position * s) * to.Rotation
		local slot = d.colours[g.slot]
		local lit = g.what ~= 0 and slot
		table.insert(out.rigs, {
			n = "Mesh" .. i, mesh = meshOf[key], cf = cf12(host.CFrame * to), s = { r4(g.size.X * s), r4(g.size.Y * s), r4(g.size.Z * s) },
			c = if lit then { r4(slot[1] / 255), r4(slot[2] / 255), r4(slot[3] / 255) } else { 1, 1, 1 }, own = if lit then 1 else 0, fill = fill,
			m = if g.what == 1 then "Neon" else "SmoothPlastic", r = 0, t = r4(1 - (1 - (if g.what == 2 then g.clear else 0)) * (1 - clear)),
		})
	end
	return true
end

function Dump.frame(env: any): any
	local ws = env.workspace
	local cam = env.camera
	local out: any = { cam = cf12(cam.CFrame), fov = cam.FieldOfView, parts = {}, rigs = {}, lights = {}, beams = {}, emitters = {}, signs = {} }
	local parents, nextId = {}, 0
	-- (an instance is a new value each time it is asked for here: found again by ==, not as a key)
	local rigsSeen: { any } = {}
	local hides: any = setmetatable({}, {
		__index = function(_, rig: any)
			for _, e in rigsSeen do
				if e[1] == rig then
					return e[2]
				end
			end
			return nil
		end,
		__newindex = function(_, rig: any, v: any)
			table.insert(rigsSeen, { rig, v })
		end,
	})
	for _, d in ws:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("ShotMesh") then
			-- (a mesh this client made itself, a chest's or a crystal's: its file, tools/bench/chest_view)
			if tr(d) < 0.97 then
				local lit = d.Material.Name == "Neon" or d:GetAttribute("ShotOwn") == true
				table.insert(out.rigs, { n = d.Name, mesh = d:GetAttribute("ShotMesh"), cf = cf12(d.CFrame), s = { r4(d.Size.X), r4(d.Size.Y), r4(d.Size.Z) }, c = { r4(d.Color.R), r4(d.Color.G), r4(d.Color.B) }, m = d.Material.Name, t = r4(tr(d)), r = 0, own = if lit then 1 else 0 })
			end
		elseif d:IsA("BasePart") then
			local rig = rigOf(d, ws)
			if rig then
				if not hides[rig] then
					local hide = {}
					for _, p in rig:GetDescendants() do
						if p:IsA("BasePart") and p:GetAttribute("GarbBody") then
							local w = p:FindFirstChild("Fit")
							if w and w.Part0 then
								hide[w.Part0.Name] = true
							end
						end
					end
					hides[rig] = hide
					hide["\0own"] = modelled(env, rig, out)
				end
				if hides[rig]["\0own"] and d.Parent == rig and d:GetAttribute("KitRole") == nil and not d:GetAttribute("BossPiece") and d.Name ~= "PhaseMark" then
					continue -- (its model stands over it)
				end
				if d.Name == "HumanoidRootPart" or (hides[rig][d.Name] and d.Parent == rig) then
					continue
				end
				local rec: any = { n = d.Name, cf = cf12(d.CFrame), s = { r4(d.Size.X), r4(d.Size.Y), r4(d.Size.Z) }, c = { r4(d.Color.R), r4(d.Color.G), r4(d.Color.B) }, m = d.Material.Name, t = r4(tr(d)), r = d.Reflectance }
				local g, role = d:GetAttribute("GarbMesh"), d:GetAttribute("KitRole")
				if type(g) == "string" then
					local unseen = false
					pcall(function()
						unseen = d.LocalTransparencyModifier > 0.97
					end)
					if unseen or d:GetAttribute("GarbClear") or d:GetAttribute("FaceGone") then
						continue
					end
					rec.garb, rec.t = g, 0
				elseif d:IsA("MeshPart") then
					if type(role) ~= "string" or tr(d) > 0.97 then
						continue
					end
					rec.kit = role
				else
					if tr(d) > 0.97 then
						continue
					end
					local sm = d:FindFirstChildWhichIsA("SpecialMesh")
					rec.sh = if sm then sm.MeshType.Name else shapeOf(d)
					if sm then
						rec.s = { r4(d.Size.X * sm.Scale.X), r4(d.Size.Y * sm.Scale.Y), r4(d.Size.Z * sm.Scale.Z) }
					end
				end
				table.insert(out.rigs, rec)
			elseif tr(d) < 0.97 then
				if parents[d.Parent] == nil then
					nextId += 1
					parents[d.Parent] = nextId
				end
				table.insert(out.parts, {
					d.Name, { r4(d.Size.X), r4(d.Size.Y), r4(d.Size.Z) }, cf12(d.CFrame), c255(d.Color), d.Material.Name, shapeOf(d), r4(tr(d)), parents[d.Parent],
					Dump.roles and d:GetAttribute("WorldRole") or 0, d:GetAttribute("WorldTurn") or 0, if d:GetAttribute("WorldCover") then 1 else 0, if d:GetAttribute("WorldHost") then 1 else 0,
				})
			end
		elseif d:IsA("Light") then
			local cf = d.Parent and at(d.Parent)
			if cf and d.Enabled and d.Brightness > 0.01 then
				table.insert(out.lights, { at = { cf.X, cf.Y, cf.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, range = d.Range, brightness = d.Brightness, spot = d:IsA("SpotLight"), angle = if d:IsA("SpotLight") then d.Angle else 360, dir = { cf.LookVector.X, cf.LookVector.Y, cf.LookVector.Z } })
			end
		elseif d:IsA("ParticleEmitter") then
			local cf = d.Parent and at(d.Parent)
			if cf and d.Enabled and d.Rate > 0 then
				local dir = DIRS[d.EmissionDirection.Name] or roblox.Vector3.yAxis
				local w = cf:VectorToWorldSpace(dir)
				local s = if d.Parent:IsA("BasePart") then d.Parent.Size else roblox.Vector3.zero
				table.insert(out.emitters, { cf = cf12(cf), box = { s.X, s.Y, s.Z }, dir = { w.X, w.Y, w.Z }, color = c255(d.Color.Keypoints[1].Value), rate = d.Rate, life = (d.Lifetime.Min + d.Lifetime.Max) / 2, speed = (d.Speed.Min + d.Speed.Max) / 2, size = mid(d.Size), alpha = 1 - mid(d.Transparency), light = d.LightEmission, spread = d.SpreadAngle.X, accel = { d.Acceleration.X, d.Acceleration.Y, d.Acceleration.Z }, smoke = string.find(tostring(d.Texture), "smoke") ~= nil })
			end
		elseif d:IsA("Beam") then
			local a, b = d.Attachment0, d.Attachment1
			local ca, cb = a and at(a), b and at(b)
			if ca and cb and d.Enabled then
				-- (how clear it is along its length: eight pieces)
				local clear = along(d.Transparency)
				table.insert(out.beams, { along = clear, fade = clear, soft = d.Texture ~= "" or nil, light = d.LightEmission, z = d.ZOffset, a = cf12(ca), b = cf12(cb), w0 = d.Width0, w1 = d.Width1, c0 = d.CurveSize0, c1 = d.CurveSize1, color = c255(d.Color.Keypoints[1].Value), alpha = 1 - mid(d.Transparency) })
			end
		elseif d:IsA("SurfaceGui") and d.Name == "GuildLogoSign" and d.Parent and d.Parent:IsA("BasePart") then
			-- (a guild's crest: Hunter/GuildLogo's coloured pieces, flat on the part it is on)
			local host, holder = d.Parent, d:FindFirstChild("GuildLogo")
			local pieces = {}
			for _, f in if holder then holder:GetChildren() else {} do
				if f:IsA("Frame") then
					local c, r = f.BackgroundColor3, f:FindFirstChildOfClass("UICorner")
					table.insert(pieces, { z = f.ZIndex, c = { c.R, c.G, c.B }, at = { f.Position.X.Scale, f.Position.Y.Scale, f.Size.X.Scale, f.Size.Y.Scale, f.Rotation }, round = if r then r.CornerRadius.Scale else 0 })
				end
			end
			local c = host.Color
			table.insert(out.signs, { text = "crest", pieces = pieces, color = { 1, 1, 1 }, bg = { c.R, c.G, c.B }, clear = 1, face = d.Face.Name, size = { host.Size.X, host.Size.Y, host.Size.Z }, cf = cf12(host.CFrame), canvas = { d.CanvasSize.X, d.CanvasSize.Y } })
		elseif d:IsA("SurfaceGui") and d.Parent and d.Parent:IsA("BasePart") then
			for _, label in d:GetDescendants() do
				if label:IsA("TextLabel") and label.Text ~= "" then
					local host = d.Parent
					table.insert(out.signs, { text = label.Text, color = { label.TextColor3.R, label.TextColor3.G, label.TextColor3.B }, bg = { label.BackgroundColor3.R, label.BackgroundColor3.G, label.BackgroundColor3.B }, clear = label.BackgroundTransparency, face = d.Face.Name, size = { host.Size.X, host.Size.Y, host.Size.Z }, cf = cf12(host.CFrame), canvas = { d.CanvasSize.X, d.CanvasSize.Y } })
					break
				end
			end
		end
	end
	local L = env.lighting
	local grade = { tint = { 1, 1, 1 }, brightness = 0, contrast = 0, saturation = 0 }
	local air = { color = { 0.5, 0.55, 0.65 }, density = 0.3, haze = 1 }
	for _, c in L:GetChildren() do
		if c:IsA("ColorCorrectionEffect") and c.Enabled then
			grade.tint = { grade.tint[1] * c.TintColor.R, grade.tint[2] * c.TintColor.G, grade.tint[3] * c.TintColor.B }
			grade.brightness += c.Brightness
			grade.contrast += c.Contrast
			grade.saturation += c.Saturation
		elseif c:IsA("Atmosphere") then
			air = { color = { c.Color.R, c.Color.G, c.Color.B }, density = c.Density, haze = c.Haze }
		elseif c:IsA("BloomEffect") and c.Enabled then
			out.bloom = { c.Intensity, c.Size, c.Threshold }
		elseif c:IsA("DepthOfFieldEffect") and c.Enabled then
			out.dof = { far = c.FarIntensity, near = c.NearIntensity, focus = c.FocusDistance, radius = c.InFocusRadius }
		end
	end
	local sun = L:GetSunDirection()
	-- (the sky's own clouds: client/WorldLight writes them; tools/front/film.py draws a closed sky from them)
	local clouds = nil
	pcall(function()
		local c = env.workspace:FindFirstChildOfClass("Terrain"):FindFirstChildOfClass("Clouds")
		clouds = c and { cover = c.Cover, color = { c.Color.R, c.Color.G, c.Color.B } } or nil
	end)
	out.mood = { clouds = clouds, clock = L.ClockTime, brightness = L.Brightness, ambient = { L.Ambient.R, L.Ambient.G, L.Ambient.B }, outdoor = { L.OutdoorAmbient.R, L.OutdoorAmbient.G, L.OutdoorAmbient.B }, exposure = L.ExposureCompensation, air = air, grade = grade, sun = { sun.X, sun.Y, sun.Z } }
	return out
end

function Dump.write(env: any, path: string, extra: any?)
	local f = Dump.frame(env)
	for k, v in extra or {} do
		f[k] = v
	end
	fs.writeFile(path, serde.encode("json", f))
	return f
end

-- ── the words over it: a gui-snapshot/1 for tools/gui_render/shoot.js ──
local defaults = {}
-- ── the dump (gui-snapshot/1, as tests/gui_snapshot.luau writes it) ──
local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 1000 + 0.5) / 1000
end
local function byte(x: number): number
	return math.clamp(math.floor(x * 255 + 0.5), 0, 255)
end
local ENCODE = {
	number = num,
	string = function(v)
		return v
	end,
	boolean = function(v)
		return v
	end,
	UDim2 = function(v)
		return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
	end,
	UDim = function(v)
		return { num(v.Scale), num(v.Offset) }
	end,
	Vector2 = function(v)
		return { num(v.X), num(v.Y) }
	end,
	Vector3 = function(v)
		return { num(v.X), num(v.Y), num(v.Z) }
	end,
	Color3 = function(c)
		return { byte(c.R), byte(c.G), byte(c.B) }
	end,
	EnumItem = function(e)
		return e.Name
	end,
	Font = function(f)
		return { family = f.Family, weight = f.Weight.Name, style = f.Style.Name }
	end,
	CFrame = function(cf)
		local out = {}
		for _, v in { cf:GetComponents() } do
			table.insert(out, math.floor(v * 100000 + 0.5) / 100000)
		end
		return out
	end,
}
function ENCODE.ColorSequence(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { num(k.Time), byte(k.Value.R), byte(k.Value.G), byte(k.Value.B) })
	end
	return out
end
function ENCODE.NumberSequence(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { num(k.Time), num(k.Value), num(k.Envelope) })
	end
	return out
end
local GUI = { "Visible", "Size", "Position", "AnchorPoint", "AutomaticSize", "Rotation", "ZIndex", "LayoutOrder", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "ClipsDescendants", "SizeConstraint",
	"CanvasSize", "CanvasPosition", "AutomaticCanvasSize", "ScrollingDirection", "ScrollBarThickness" }
local TEXT = { "Text", "FontFace", "TextSize", "TextScaled", "TextWrapped", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "TextTruncate", "TextStrokeColor3", "TextStrokeTransparency" }
local VIEWPORT = { "Ambient", "LightColor", "LightDirection", "ImageColor3", "ImageTransparency" }
local MODS = {
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode" },
	UIGradient = { "Color", "Transparency", "Rotation", "Offset", "Enabled" },
	UIPadding = { "PaddingTop", "PaddingRight", "PaddingBottom", "PaddingLeft" },
	UIScale = { "Scale" },
	UITextSizeConstraint = { "MaxTextSize", "MinTextSize" },
	UIListLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
	UIGridLayout = { "CellSize", "CellPadding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
}
local SCREEN = { "Enabled", "DisplayOrder", "IgnoreGuiInset", "ZIndexBehavior" }
local function propsFor(real)
	if MODS[real.ClassName] then
		return MODS[real.ClassName]
	elseif real:IsA("LayerCollector") then
		return SCREEN
	end
	local list = table.clone(GUI)
	if real:IsA("TextLabel") or real:IsA("TextButton") or real:IsA("TextBox") then
		for _, k in TEXT do
			table.insert(list, k)
		end
	elseif real:IsA("ViewportFrame") then
		for _, k in VIEWPORT do
			table.insert(list, k)
		end
	end
	return list
end
local function readAll(real)
	local out = {}
	for _, key in propsFor(real) do
		local ok, v = pcall(function()
			return real[key]
		end)
		if ok and v ~= nil then
			local e = ENCODE[typeof(v)]
			if e then
				out[key] = e(v)
			end
		end
	end
	return out
end
local function viewportOf(vp)
	local parts = {}
	for _, d in vp:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, {
				class = d.ClassName,
				shape = if d:IsA("Part") then d.Shape.Name else "Block",
				size = ENCODE.Vector3(d.Size),
				cframe = ENCODE.CFrame(d.CFrame),
				color = ENCODE.Color3(d.Color),
				material = d.Material.Name,
				transparency = num(d.Transparency),
			})
		end
	end
	local cam = vp:FindFirstChildOfClass("Camera")
	return { camera = cam and { cframe = ENCODE.CFrame(cam.CFrame), fov = num(cam.FieldOfView) }, parts = parts }
end


local function node(real)
	if defaults[real.ClassName] == nil then
		defaults[real.ClassName] = readAll(roblox.Instance.new(real.ClassName))
	end
	local out = { class = real.ClassName, name = real.Name, props = readAll(real) }
	if real:IsA("ViewportFrame") then
		out.viewport = viewportOf(real)
	elseif not MODS[real.ClassName] then
		local kids = {}
		for _, child in real:GetChildren() do
			if child:IsA("GuiObject") or MODS[child.ClassName] then
				table.insert(kids, node(child))
			end
		end
		if #kids > 0 then
			out.children = kids
		end
	end
	return out
end


function Dump.gui(env: any, path: string, name: string)
	local vp = env.camera.ViewportSize
	local guis = {}
	for _, g in env.playerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			table.insert(guis, node(g))
		end
	end
	local doc = { format = "gui-snapshot/1", state = name, note = name, device = "pc", screen = { vp.X, vp.Y }, inset = 0, defaults = defaults, guis = guis }
	fs.writeFile(path, serde.encode("json", doc, false))
end

return Dump
