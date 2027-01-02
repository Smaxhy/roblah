--!native
--!optimize 2
--[[
	THE FILMS' HANDS IN ROBLOX (client/Films): everything a film sets goes through here and onto the screen.
	The film itself is only sums (client/Films/SixWings, Volcano); offline the same calls are drawn by
	tools/films/previewkit. Only this player sees it, and nothing of it stays: destroy() takes the stage, the
	ground, the sky, the camera and the screen back to what they were.

		local kit = Kit.new({ tier = "low" | "mid" | "high", origin = Vector3?, character = Model? })
		    bare = true: only its pieces, out in the world, round a fight: no figure, sky or camera (client/ArchFx)
		film = require(...).new(kit)            the film says what it needs (pools, emitters, beams, ...)
		kit:build(say?)                         makes it all, a little a frame (yields); false when it can't
		film.at(t); kit:flush()                 every frame
		kit:destroy()

		kit:pool(def) -> p : p:set(i, cf, scale, color?, clear?) ; p:off(i)
		kit:emitter(def) -> e : e.at, e.rate, e.def.box, e:burst(n)
		kit:beam(def) -> b : b:set(p0, p1, bend0, bend1, w0, w1, color, clear) ; b:off()
		kit:light() -> l : l:set(pos, color, bright, range) ; l:off()
		kit:live(name, shape, def) -> m : m:set(cf, { Vector3 }, color?, clear?) ; m:off()
		kit:env(state), kit:cam(cf, fov), kit:body(list), kit:land(fn, o)

	MESHES. Each of the film's shapes is an EditableMesh for a moment: it is turned into opaque content, a
	MeshPart is made of that, and the EditableMesh goes again, so hardly any is alive at once. The pieces are
	copies of that MeshPart. A shape that can't be made is stood in for by a part of the same size, rounded.
	THE STAGE stands high over whatever map there is, moved only (never turned), so the sun stays the sun.
]]
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")

local Shapes = require(script.Parent:WaitForChild("Shapes"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local abs, max, min, clamp, floor, ceil, rad = math.abs, math.max, math.min, math.clamp, math.floor, math.ceil, math.rad

local Kit: any = {}
Kit.__index = Kit
Kit.HEIGHT = 3000 -- (over the map; a multiple of four: the ground is laid in cells of four studs)
Kit.PATIENCE = 12 -- (seconds a film waits for the game's great bodies)
Kit.BUDGET = 0.006 -- (seconds of a frame that building may take)
Kit.WHY = nil :: string? -- why the last mesh couldn't be made

local DIR = "rbxasset://textures/particles/"
local TEX = {
	glow = DIR .. "explosion01_implosion_main.dds", ring = DIR .. "explosion01_shockwave_main.dds", smoke = DIR .. "smoke_main.dds",
	fire = DIR .. "fire_main.dds", star = DIR .. "sparkles_main.dds",
}
local TIER = {
	low = { rate = 0.35, land = 0, shadows = false }, mid = { rate = 0.7, land = 1, shadows = true }, high = { rate = 1, land = 1, shadows = true },
}
local PARK = V(0, 5000, 0) -- (where a piece waits that isn't in the picture: straight up, small)

-- ═════ MESHES ═════
local made: { [string]: any } = {} -- shape -> its MeshPart, or false (kept for the next film)
local function content(em: any): any
	return (Content :: any).fromObject(em)
end
local function fill(em: any, m: any): { any }
	local ids, cols = {}, {}
	local colorOf: { [string]: any } = {}
	for i, p in m.v do
		ids[i] = em:AddVertex(p)
		local c = m.c[i] or C3(1, 1, 1)
		local key = string.format("%d,%d,%d", c.R * 255, c.G * 255, c.B * 255)
		if colorOf[key] == nil then
			colorOf[key] = em:AddColor(c, 1)
		end
		cols[i] = colorOf[key]
	end
	local t = m.t
	for i = 1, #t, 3 do
		local a, b, c = t[i], t[i + 1], t[i + 2]
		local face = em:AddTriangle(ids[a], ids[b], ids[c])
		em:SetFaceColors(face, { cols[a], cols[b], cols[c] })
	end
	return ids
end
local OPTS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
Kit.refused = false -- (this game or device isn't allowed to make meshes at all: no use asking again)
local worked, short = false, false
-- (the whole game shares one small memory for editable meshes: with none left for a moment Roblox gives nil, and a moment
-- later there is room. Hunter/MeshTry asks again; a film also runs in a place without it)
local Try: any = nil
local function editable(): any
	if Try == nil then
		local ok, m = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MeshTry"))
		end)
		Try = if ok and m then m else false
	end
	local function ask(): any
		return (AssetService :: any):CreateEditableMesh()
	end
	if Try then
		-- (one that had no room in spite of waiting for it: the rest doesn't wait for theirs one after the other, or a
		-- Hunter stood there half a minute without wings. Kit:heal asks for them again later)
		local em, why, msg = Try.make(ask, { worked = worked, tries = if short then 1 else 4, front = not short })
		short = em == nil
		if em == nil then
			Kit.refused = why == "refused"
			Kit.WHY = if why == "short" then "no memory left for editable meshes" else tostring(msg)
		end
		return em
	end
	local ok, em = pcall(ask)
	if not ok or em == nil then
		Kit.refused = not ok
		Kit.WHY = if ok then "no memory left for editable meshes" else tostring(em)
		return nil
	end
	return em
end
local function meshPart(m: any, keep: boolean?): (any, any, any)
	local em = editable()
	if em == nil then
		return nil
	end
	local okF, ids = pcall(fill, em, m)
	if not okF then
		Kit.WHY = tostring(ids)
		pcall(em.Destroy, em)
		return nil
	end
	local part = nil
	if not keep then
		local ok, result, opaque = pcall(function()
			return (AssetService :: any):CreateDataModelContentAsync(content(em))
		end)
		if ok then
			if opaque == nil and typeof(result) ~= "EnumItem" then
				opaque = result
			end
			if opaque ~= nil and (typeof(result) ~= "EnumItem" or result.Name == "Success") then
				local okP, p = pcall(function()
					return (AssetService :: any):CreateMeshPartAsync(opaque, OPTS)
				end)
				if okP and p then
					part = p
					pcall(em.Destroy, em)
					em = nil
				end
			end
		end
	end
	if part == nil then
		local okP, p = false, nil :: any
		for i = 1, 3 do
			okP, p = pcall(function()
				return (AssetService :: any):CreateMeshPartAsync(content(em), OPTS)
			end)
			if okP and p then
				break
			end
			task.wait(0.15 * i)
		end
		if not okP or not p then
			Kit.WHY = tostring(p)
			pcall(em.Destroy, em)
			return nil
		end
		part = p
	end
	pcall(function()
		part.DoubleSided = true -- (Hunter/MeshTry.both; a film also runs in a place without it)
	end)
	worked = true
	return part, em, ids
end
local function make(name: string)
	-- (a shape that can't be worked out is a stand-in, and not the end of the whole film)
	local ok, part = pcall(function()
		return (meshPart(Shapes.get(name)))
	end)
	if not ok then
		warn("[Films] the shape " .. name .. ": " .. tostring(part))
	end
	made[name] = if ok and part then part else false
	Shapes.drop(name)
end
-- a shape's own colours lie in its corners; what stands in for it has none, and would be white: it gets the mean of them
local tones: { [string]: Color3 } = {}
local function toneOf(name: string): Color3
	local tone = tones[name]
	if not tone then
		local r, g, b, n = 0, 0, 0, 0
		pcall(function()
			for _, c in Shapes.get(name).c do
				r, g, b, n = r + c.R, g + c.G, b + c.B, n + 1
			end
		end)
		tone = if n > 0 then C3(r / n, g / n, b / n) else C3(1, 1, 1)
		tones[name] = tone
		Shapes.drop(name)
	end
	return tone
end
-- what stands in for a shape when no mesh can be made: rounded, thin or tall, never a bare block.
-- def.like: what it is most like ("column", "ball", "Wedge", "CornerWedge"). def.only: nothing stands in for it (cracks full
-- of light, a cut, a sheet of air: as anything else they would be a glowing lump over the thing they lie on).
-- def.instead = the name of a shape: these pieces are only there where that shape could NOT be made (a car of a few plain
-- blocks, in place of the car's mesh, which says only = true)
local ROUND = { plate = false, column = false, trunk = false, limb = false }
local function standIn(d: any): any
	local wedge = d.like or d.shape
	if wedge == "Wedge" or wedge == "CornerWedge" then
		return Instance.new(if wedge == "Wedge" then "WedgePart" else "CornerWedgePart")
	end
	local p = Instance.new("Part")
	local name = d.like or d.mesh or d.shape
	if d.shape == "Cylinder" or d.shape == "cyl" or d.shape == "Ball" then -- (a cylinder lies along X)
		p.Shape = (Enum.PartType :: any)[if d.shape == "Ball" then "Ball" else "Cylinder"]
	elseif name == "trunk" or name == "limb" or name == "column" then
		local m = Instance.new("CylinderMesh")
		m.Parent = p
	elseif d.shape == "block" or d.shape == "Block" or ROUND[name] == false then
		-- (a plate of the floor, a line of light)
	else
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	return p
end
local function plainPart(p: any)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	-- (a film says itself how bright it is: client/LightGuard would turn its light into plain plastic. Said here, for
	-- what moves by its corners too: the Gate over the bridge stood there lit by the sun, a brown plate)
	p:SetAttribute("NeonToned", true)
end
-- forget the kept shapes (their memory)
function Kit.forget()
	for name, p in made do
		if p then
			p:Destroy()
		end
		made[name] = nil
	end
end

-- ═════ A KIT ═════
function Kit.new(o: any?): any
	o = o or {}
	local tier = if TIER[o.tier] then o.tier else "mid"
	local origin = o.origin or V(0, Kit.HEIGHT, 0)
	origin = V(floor(origin.X / 4 + 0.5) * 4, floor(origin.Y / 4 + 0.5) * 4, floor(origin.Z / 4 + 0.5) * 4)
	local folder = Instance.new("Folder")
	folder.Name = "Film"
	local k = setmetatable({
		Shapes = Shapes, tier = tier, T = TIER[tier], O = origin, folder = folder, character = o.character, bare = o.bare == true, pools = {}, emitters = {}, beams = {}, lights = {}, lives = {},
		mp = {}, mc = {}, n = 0, last = 0, built = false, report = { meshes = 0, standIns = 0, parts = 0, why = nil },
	}, Kit)
	return k
end

local function move(k: any, part: any, cf: CFrame)
	local n = k.n + 1
	k.n = n
	k.mp[n], k.mc[n] = part, cf
end

function Kit:pool(d: any): any
	local k = self
	local size = if d.mesh then Shapes.box(d.mesh).size else V(1, 1, 1)
	local mid = if d.mesh then Shapes.box(d.mesh).mid else V(0, 0, 0)
	local centred = mid.Magnitude < 1e-4
	local base, baseT = d.color or C3(1, 1, 1), d.clear or 0
	local O = self.O
	local p: any = { def = d, parts = {}, on = {}, size = size, mid = mid }
	local parts, on = p.parts, p.on
	local lastS, lastC, lastT = {}, {}, {}
	p.lastS, p.lastC, p.lastT = lastS, lastC, lastT
	local waiting: any = {} -- (set before it was built)
	p.waiting = waiting
	function p:set(i: number, cf: CFrame, s: any, c: Color3?, t: number?)
		local part = parts[i]
		local scale: Vector3 = if type(s) == "number" then V(s, s, s) else s
		if part == nil then
			if not k.built then
				waiting[i] = { cf, scale, c, t }
			end
			return
		end
		if not k.built then
			waiting[i] = nil
		end
		on[i] = true
		move(k, part, (if centred then cf else cf * CF(mid * scale)) + O)
		-- (a change of size is dear: only when one can see it)
		local was = lastS[i]
		if was == nil or abs(scale.X - was.X) > 0.035 * was.X or abs(scale.Y - was.Y) > 0.035 * was.Y or abs(scale.Z - was.Z) > 0.035 * was.Z then
			lastS[i] = scale
			part.Size = size * scale
		end
		local color = c or base
		local tone = p.tone
		if tone then
			p.raw[i] = color -- (what its mesh will wear, should it still come: Kit:heal)
			color = C3(color.R * tone.R, color.G * tone.G, color.B * tone.B)
		end
		local old = lastC[i]
		if old ~= color and (old == nil or abs(color.R - old.R) + abs(color.G - old.G) + abs(color.B - old.B) > 0.035) then
			lastC[i] = color
			part.Color = color
		end
		local clear = clamp(t or baseT, 0, 1)
		local before = lastT[i]
		if before == nil or abs(clear - before) > 0.025 or (clear ~= before and (clear == 0 or clear == 1)) then
			lastT[i] = clear
			part.Transparency = clear
		end
	end
	function p:off(i: number)
		waiting[i] = nil
		if on[i] then
			on[i] = false
			move(k, parts[i], CF(O + PARK))
		end
	end
	table.insert(self.pools, p)
	return p
end

local function numbers(list: any, scale: number?): NumberSequence
	local m = scale or 1
	if type(list) == "number" then
		return NumberSequence.new(list * m)
	end
	local keys = {}
	for i, q in list do
		local at = if i == 1 then 0 elseif i == #list then 1 else q[1]
		keys[i] = NumberSequenceKeypoint.new(at, q[2] * m)
	end
	return NumberSequence.new(keys)
end
local function colors(list: any): ColorSequence
	if typeof(list) == "Color3" then
		return ColorSequence.new(list)
	end
	local keys = {}
	for i, c in list do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / max(1, #list - 1), c)
	end
	return ColorSequence.new(keys)
end
function Kit:emitter(d: any): any
	local e: any = { def = d, at = d.at, rate = d.rate or 0, owed = 0, was = -1 }
	function e:burst(n: number)
		e.owed += n
	end
	table.insert(self.emitters, e)
	return e
end
local SIDE = CFrame.fromMatrix(V(0, 0, 0), V(0, 1, 0), V(1, 0, 0)) -- (its +Y lies flat, its +X stands up: a spread round X is a flat ring)
local function makeEmitter(k: any, e: any)
	local d = e.def
	local host = Instance.new("Part")
	plainPart(host)
	host.Transparency, host.CastShadow = 1, false
	host.Size = d.box or V(0.2, 0.2, 0.2)
	host.CFrame = CF(k.O + V(0, -200, 0))
	local p = Instance.new("ParticleEmitter")
	p.Enabled = false
	p.Texture = TEX[d.tex or "glow"] or TEX.glow
	p.Color = colors(d.colors or d.color or C3(1, 1, 1))
	p.Size = numbers(d.size or 1)
	p.Transparency = numbers(d.clear or 0)
	p.Lifetime = NumberRange.new(d.life[1], d.life[2])
	p.Speed = NumberRange.new(d.speed[1], d.speed[2])
	local spread = d.spread or { 0, 0 }
	p.SpreadAngle = if d.ball then Vector2.new(180, 180) elseif d.side then Vector2.new(180, spread[2]) else Vector2.new(spread[1], spread[2])
	p.EmissionDirection = Enum.NormalId.Top
	p.Drag = d.drag or 0
	p.Acceleration = d.accel or V(0, 0, 0)
	p.RotSpeed = if d.spin then NumberRange.new(d.spin[1], d.spin[2]) else NumberRange.new(0)
	p.Rotation = if d.rot then NumberRange.new(d.rot[1], d.rot[2]) else NumberRange.new(0, 360)
	-- (full emission turns orange white before a bright sky: a third keeps the color)
	p.LightEmission = min(1, (d.emission or 0) * 0.85)
	p.LightInfluence = if d.tex == "smoke" and (d.emission or 0) < 0.3 then 0.55 else 0
	p.Brightness = d.bright or (if (d.emission or 0) > 0.3 then 1.6 else 1)
	if d.squash then
		p.Squash = numbers(d.squash)
	end
	-- (a device that won't draw them that big gets more of them)
	local want, most = 0, 0
	for _, q in (if type(d.size) == "table" then d.size else { { 0, d.size or 1 } }) do
		want = max(want, q[2])
	end
	for _, q in p.Size.Keypoints do
		most = max(most, q.Value)
	end
	e.more = if want > most + 0.5 then min(2.5, (want / max(1, most)) ^ 1.2) else 1
	p.Parent = host
	host.Parent = k.folder
	e.host, e.p = host, p
	if d.side then
		host.Size = V(0.2, 0.2, 0.2)
	end
end

function Kit:beam(d: any): any
	local b: any = { def = d or {}, now = nil }
	function b:set(p0: Vector3, p1: Vector3, c0: Vector3, c1: Vector3, w0: number, w1: number, color: Color3, clear: number)
		b.now = true
		b.p0, b.p1, b.c0, b.c1, b.w0, b.w1, b.color, b.clear = p0, p1, c0, c1, w0, w1, color, clear or 0
	end
	function b:off()
		b.now = nil
	end
	table.insert(self.beams, b)
	return b
end
local function makeBeam(k: any, b: any)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = k.anchor, k.anchor
	local i = Instance.new("Beam")
	i.Attachment0, i.Attachment1 = a0, a1
	i.FaceCamera, i.Segments = true, if k.tier == "low" then 5 else 10
	i.Texture, i.TextureMode, i.TextureLength, i.TextureSpeed = TEX.glow, Enum.TextureMode.Stretch, 1, 0
	i.LightEmission, i.LightInfluence, i.Brightness = b.def.emission or 0.5, 0, 1.5
	i.Enabled = false
	i.Parent = k.anchor
	b.i, b.a0, b.a1 = i, a0, a1
end
-- the frame of an attachment: its +X along d
local function along(p: Vector3, d: Vector3): CFrame
	local x = if d.Magnitude > 1e-4 then d.Unit else V(1, 0, 0)
	local y = if abs(x.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)
	local z = x:Cross(y).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end
local function layBeam(b: any)
	local i = b.i
	if not b.now or b.clear > 0.985 then
		if b.shown then
			b.shown = false
			i.Enabled = false
		end
		return
	end
	-- (the picture is soft at both ends: a line that must run on without a gap is laid a little longer)
	local more = max(0, 0.3 - (b.def.fade or 0))
	local p0, p1 = b.p0 - b.c0 * more, b.p1 + b.c1 * more
	if b.c0.Magnitude < 0.05 then
		p0 = b.p0 - (b.p1 - b.p0) * more
		p1 = b.p1 + (b.p1 - b.p0) * more
	end
	local L = 1 + more
	b.a0.CFrame, b.a1.CFrame = along(p0, if b.c0.Magnitude < 0.05 then p1 - p0 else b.c0), along(p1, if b.c1.Magnitude < 0.05 then p1 - p0 else b.c1)
	i.CurveSize0, i.CurveSize1 = b.c0.Magnitude * L, b.c1.Magnitude * L
	i.Width0, i.Width1 = b.w0 * 1.6, b.w1 * 1.6
	if b.wasC ~= b.color then
		b.wasC = b.color
		i.Color = ColorSequence.new(b.color)
	end
	if b.wasT == nil or abs(b.wasT - b.clear) > 0.015 then
		b.wasT = b.clear
		i.Transparency = NumberSequence.new(clamp(b.clear, 0, 1))
	end
	if not b.shown then
		b.shown = true
		i.Enabled = true
	end
end

function Kit:light(): any
	local l: any = {}
	function l:set(p: Vector3, c: Color3, b: number, r: number)
		l.on, l.p, l.c, l.b, l.r = b > 0.01, p, c, b, r
	end
	function l:off()
		l.on = false
	end
	table.insert(self.lights, l)
	return l
end

-- a surface whose corners move: one mesh kept alive; without it, thin tiles over the same grid
-- (def.grid = { across, up, gap? }: the shape's corners run row by row, and after row `gap` another sheet begins, which
-- no tile may reach over to; def.box: the room it moves in)
function Kit:live(name: string, shape: any, d: any): any
	local m: any = { name = name, shape = shape, def = d or {}, ready = false }
	-- (still = true: its corners are where they were, nothing to write)
	function m:set(cf: CFrame, v: { Vector3 }, c: Color3?, t: number?, still: boolean?)
		m.on, m.cf, m.v, m.c, m.t = true, cf, v, c, t or 0
		m.still = still == true and m.laid == true
	end
	function m:off()
		m.on = false
	end
	table.insert(self.lives, m)
	return m
end
local function makeLive(k: any, m: any)
	local box = m.def.box or V(400, 160, 200)
	local s = { v = table.clone(m.shape.v), t = table.clone(m.shape.t), c = table.clone(m.shape.c) }
	-- (two specks in opposite corners hold the mesh's box still while the rest moves)
	for _, q in { V(-0.5, -0.5, -0.5), V(0.5, 0.5, 0.5) } do
		local at = box * q
		local n = #s.v
		for j = 1, 3 do
			s.v[n + j], s.c[n + j] = at - q * 0.02 * j, C3(1, 1, 1)
		end
		for j = 1, 3 do
			table.insert(s.t, n + j)
		end
	end
	local part, em, ids = meshPart(s, true)
	if part then
		plainPart(part)
		part.CastShadow = false
		part.Size = box
		pcall(function()
			part.Material = (Enum.Material :: any)[m.def.mat or "SmoothPlastic"]
		end)
		part.Reflectance = (m.def.shine or 0) * 0.3
		part.CFrame = CF(k.O + PARK)
		part.Parent = k.folder
		m.part, m.em, m.ids = part, em, ids
		return
	end
	m.tiles = {}
	local grid = m.def.grid
	if not grid then
		return
	end
	local step = if k.tier == "low" then 4 else 2
	for i = 1, grid[1] - step, step do
		if grid[3] and i <= grid[3] and i + step > grid[3] then
			continue
		end
		for j = 1, grid[2] - 1 do
			local p = Instance.new("Part")
			plainPart(p)
			p.CastShadow = false
			pcall(function()
				p.Material = (Enum.Material :: any)[m.def.mat or "SmoothPlastic"]
			end)
			p.CFrame = CF(k.O + PARK)
			p.Parent = k.folder
			local a = (i - 1) * grid[2] + j
			table.insert(m.tiles, { p = p, a = a, b = a + 1, c = a + step * grid[2], d = a + step * grid[2] + 1, col = m.shape.c[a] })
		end
	end
end
local function layLive(k: any, m: any)
	if not m.on then
		if m.shown then
			m.shown = false
			if m.part then
				move(k, m.part, CF(k.O + PARK))
			end
			for _, q in m.tiles or {} do
				move(k, q.p, CF(k.O + PARK))
			end
		end
		return
	end
	m.shown = true
	if m.part then
		move(k, m.part, m.cf + k.O)
		local em, ids = m.em, m.ids
		if not m.still then
			for i, p in m.v do
				em:SetPosition(ids[i], p)
			end
			m.laid = true
		end
		m.part.Transparency = m.t
		if m.c and m.c ~= m.wasC then
			m.wasC = m.c
			m.part.Color = m.c
		end
	elseif m.tiles and not (m.still and m.laid) then
		m.laid = true
		for _, q in m.tiles do
			local a, b, c, d = m.v[q.a], m.v[q.b], m.v[q.c], m.v[q.d]
			local mid = (a + b + c + d) / 4
			local x, y = (c + d - a - b) / 2, (b + d - a - c) / 2
			if x.Magnitude > 0.05 and y.Magnitude > 0.05 then
				local n = x:Cross(y)
				if n.Magnitude > 1e-3 then
					q.p.Size = V(x.Magnitude * 1.15, y.Magnitude * 1.2, 0.6)
					q.p.Color = q.col
					q.p.Transparency = m.t
					move(k, q.p, m.cf * CFrame.fromMatrix(mid, x.Unit, n.Unit:Cross(x.Unit)) + k.O)
				end
			end
		end
	end
end

function Kit:cam(cf: CFrame, fov: number)
	self.camera, self.fov = cf + self.O, fov
end
function Kit:env(s: any)
	self.state = s
end
function Kit:land(fn: any, o: any)
	self.landFn, self.landO = fn, o
end

-- ═════ THE HUNTER ═════ a copy of the player's own body, moved by the film; the real one waits where it is
local LIMB = {
	["Torso"] = "torso", ["UpperTorso"] = "torso", ["LowerTorso"] = "torso", ["Head"] = "head", ["Left Arm"] = "left", ["Right Arm"] = "right", ["Left Leg"] = "leftLeg", ["Right Leg"] = "rightLeg",
	LeftUpperArm = "left", LeftLowerArm = "left", LeftHand = "left", RightUpperArm = "right", RightLowerArm = "right", RightHand = "right",
	LeftUpperLeg = "leftLeg", LeftLowerLeg = "leftLeg", LeftFoot = "leftLeg", RightUpperLeg = "rightLeg", RightLowerLeg = "rightLeg", RightFoot = "rightLeg",
}
-- where each group's own middle is, in a body that stands straight (R6's measures, from the torso's middle)
local REST = { torso = V(0, 0, 0), head = V(0, 1.5, 0), left = V(-1.5, 0, 0), right = V(1.5, 0, 0), leftLeg = V(-0.5, -2, 0), rightLeg = V(0.5, -2, 0) }
local function bodyOf(k: any): any
	local who = k.character
	if not who then
		return nil
	end
	local was = who.Archivable
	who.Archivable = true
	local ok, copy = pcall(function()
		return who:Clone()
	end)
	who.Archivable = was
	if not ok or not copy then
		return nil
	end
	copy.Name = "FilmHunter"
	-- (the clothes are in the copy already. With its tags on, Hunter/GarbClient takes it for somebody new and dresses it a
	-- second time, and WholeBody, who finds no joints in it, puts plain limbs through it)
	for _, x in copy:GetDescendants() do
		for _, tag in x:GetTags() do
			x:RemoveTag(tag)
		end
	end
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	-- the still pose: every joint of the body at rest
	local groups: { [any]: string } = {}
	local at: { [any]: CFrame } = {}
	for _, p in copy:GetDescendants() do
		if p:IsA("BasePart") and LIMB[p.Name] and p.Parent == copy then
			groups[p] = LIMB[p.Name]
		elseif p:IsA("LuaSourceContainer") or p:IsA("Sound") or p:IsA("BillboardGui") or p:IsA("ForceField") or p:IsA("BodyMover") then
			p:Destroy()
		end
	end
	local torso = copy:FindFirstChild("Torso") or copy:FindFirstChild("UpperTorso")
	if not torso then
		copy:Destroy()
		return nil
	end
	local r15 = torso.Name == "UpperTorso"
	at[torso] = CF()
	local links: { [any]: { any } } = {}
	local function link(a: any, b: any, cf: CFrame)
		links[a], links[b] = links[a] or {}, links[b] or {}
		table.insert(links[a], { b, cf })
		table.insert(links[b], { a, cf:Inverse() })
	end
	for _, j in copy:GetDescendants() do
		if j:IsA("JointInstance") and j.Part0 and j.Part1 then
			if (j :: any).Enabled ~= false then -- (a weapon hangs from two joints, hand and back: only one of them is on)
				link(j.Part0, j.Part1, j.C0 * j.C1:Inverse())
			end
		elseif j:IsA("WeldConstraint") and j.Part0 and j.Part1 then
			link(j.Part0, j.Part1, j.Part0.CFrame:ToObjectSpace(j.Part1.CFrame))
		end
	end
	local list, i = { torso }, 1
	while list[i] do
		local p = list[i]
		for _, l in links[p] or {} do
			local q = l[1]
			if at[q] == nil then
				at[q] = at[p] * l[2]
				groups[q] = groups[q] or groups[p]
				table.insert(list, q)
			end
		end
		i += 1
	end
	-- a film that swings the weapon itself (Kit:gear): what hangs from each wrist is told from the grip, its line up (+Y), its
	-- flat side to +X; what isn't pointed at anybody (a shield, a bow, a book, gauntlets) stays with its arm
	local held: { [any]: CFrame } = {}
	if k.armed then
		for _, side in { "Right", "Left" } do
			local wrist = copy:FindFirstChild("WeaponWrist" .. side, true)
			if wrist then
				local axis, flat = wrist:GetAttribute("GripAxis"), wrist:GetAttribute("GripFlat")
				local aims = wrist:GetAttribute("GripAims") == true and axis ~= nil
				local W = CF()
				if aims then
					local x = flat or V(1, 0, 0)
					x -= axis * x:Dot(axis)
					x = if x.Magnitude > 0.05 then x.Unit else (if abs(axis.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)):Cross(axis).Unit
					W = CFrame.fromMatrix(V(0, 0, 0), x, axis.Unit)
				end
				local g = if aims then (if side == "Right" then "weapon" else "weaponL") elseif side == "Right" then "right" else "left"
				local home = if aims then W:Inverse() else CF(0, -1, 0)
				held[wrist] = home
				local open, n = { wrist }, 1
				while open[n] do
					for _, l in links[open[n]] or {} do
						local q = l[1]
						if held[q] == nil and not LIMB[q.Name] and q.Name ~= "HumanoidRootPart" then
							held[q] = held[open[n]] * l[2]
							groups[q] = g
							table.insert(open, q)
						end
					end
					n += 1
				end
				groups[wrist] = g
			end
		end
	end
	-- (an R15 body is taller or shorter: each group hangs from its own first joint, at R6's place)
	local own: { [string]: Vector3 } = {}
	if r15 then
		local sum, n = {}, {}
		for p, g in groups do
			if at[p] and LIMB[p.Name] then
				local half = p.Size.Y / 2
				local lo, hi = at[p].Position.Y - half, at[p].Position.Y + half
				sum[g] = { lo = min(sum[g] and sum[g].lo or 1e9, lo), hi = max(sum[g] and sum[g].hi or -1e9, hi), x = at[p].Position.X, z = at[p].Position.Z }
				n[g] = (n[g] or 0) + 1
			end
		end
		for g, s in sum do
			own[g] = V(s.x, (s.lo + s.hi) / 2, s.z)
		end
	end
	local parts = {}
	for _, p in copy:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			local g = groups[p] or "torso"
			if p.Name == "HumanoidRootPart" then
				p.Transparency = 1
			end
			local rest = own[g] or REST[g]
			if g == "head" and not r15 then
				rest = REST.head
			end
			if held[p] then
				table.insert(parts, { p, g, held[p] })
			elseif at[p] then
				table.insert(parts, { p, g, CF(-rest) * at[p] })
			else
				p.Transparency = 1
			end
		end
	end
	for _, j in copy:GetDescendants() do
		if j:IsA("JointInstance") or j:IsA("WeldConstraint") or j:IsA("Constraint") then
			j:Destroy()
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		-- (kept, so shirts and trousers are drawn; it does nothing)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		pcall(function()
			hum.EvaluateStateMachine = false
			hum.BreakJointsOnDeath = false
			hum.RequiresNeck = false
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end)
	end
	copy.Parent = k.folder
	return parts
end
-- (nobody's body to copy: a figure in a dark coat with a light edge)
local function standFigure(k: any): any
	local parts = {}
	local function part(g: string, size: Vector3, at: CFrame, c: Color3, round: boolean?)
		local p = Instance.new("Part")
		plainPart(p)
		p.Size, p.Color, p.Material = size, c, Enum.Material.Fabric
		if round then
			local m = Instance.new("SpecialMesh")
			m.MeshType, m.Scale = Enum.MeshType.Head, V(1.25, 1.25, 1.25)
			m.Parent = p
			p.Material = Enum.Material.SmoothPlastic
		end
		p.Parent = k.folder
		table.insert(parts, { p, g, at })
	end
	local coat, edge, leg = C3(0.1, 0.11, 0.15), C3(0.86, 0.72, 0.42), C3(0.15, 0.15, 0.2)
	part("torso", V(2, 2, 1), CF(), coat)
	part("torso", V(2.06, 0.22, 1.06), CF(0, -0.78, 0), edge)
	part("torso", V(0.5, 1.5, 0.06), CF(0, 0.2, -0.5), C3(0.86, 0.87, 0.9))
	part("head", V(2, 1, 1), CF(), C3(0.93, 0.78, 0.66), true)
	for _, g in { "left", "right" } do
		part(g, V(1, 2, 1), CF(), coat)
		part(g, V(1.04, 0.22, 1.04), CF(0, -0.8, 0), edge)
	end
	part("leftLeg", V(1, 2, 1), CF(), leg)
	part("rightLeg", V(1, 2, 1), CF(), leg)
	return parts
end
function Kit:body(list: any)
	self.limbs = list
end
-- what the Hunter holds: { hold = how (Hunter/WeaponGrips), tip, tail = studs from the grip, left = a second one in the other
-- hand }. Asked for before it is built, it also means: the film moves it by itself (limbs.weapon, limbs.weaponL)
function Kit:gear(): any
	self.armed = true
	local who = self.character
	local function wrist(side: string): any
		return who and who:FindFirstChild("WeaponWrist" .. side, true)
	end
	local out: any = { hold = "fist", tip = 0, tail = 0, left = false }
	pcall(function()
		local grips: any = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WeaponGrips"))
		local family = who and who:GetAttribute("WeaponFamily")
		if family and family ~= "" then
			out.hold = grips.of(family).hold
		end
	end)
	local r, l = wrist("Right"), wrist("Left")
	if r and r:GetAttribute("GripAims") == true then
		out.tip, out.tail = r:GetAttribute("GripTip") or 0, r:GetAttribute("GripTail") or 0
	end
	out.left = l ~= nil and l:GetAttribute("GripAims") == true
	return out
end
-- what is written on the screen now: a list of blocks (client/Films/Lettering), or nothing. after: seconds its last words
-- may still stand when the film is over and the game goes on under them
function Kit:panel(list: any?, after: number?)
	self.words, self.after = list, after
end
-- (the screen it is written on)
function Kit:screen(): Vector2
	local cam = Workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end
local function write(k: any)
	local list = k.words
	local ui = k.page
	if list == nil or #list == 0 then
		if ui and ui.gui.Enabled then
			ui.gui.Enabled = false
		end
		return
	end
	local L: any = require(script.Parent:WaitForChild("Lettering"))
	if ui == nil then
		local who = game:GetService("Players").LocalPlayer
		local home = who and who:FindFirstChildOfClass("PlayerGui")
		if not home then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.ZIndexBehavior = "FilmWords", true, false, 88, Enum.ZIndexBehavior.Sibling
		gui.Parent = home
		ui = { gui = gui, texts = {}, rules = {}, strips = {}, font = Font.new("rbxasset://fonts/families/Jura.json", Enum.FontWeight.Bold), plain = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium) }
		k.page = ui
	end
	ui.gui.Enabled = true
	local size = k:screen()
	local nt, nr, ns = 0, 0, 0
	local function frame(into: any, n: number, q: any, z: number): any
		local f = into[n]
		if not f then
			f = Instance.new("Frame")
			f.AnchorPoint, f.BorderSizePixel, f.ZIndex = Vector2.new(0.5, 0.5), 0, z
			if z == 1 then
				local g = Instance.new("UIGradient")
				g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.24, 0), NumberSequenceKeypoint.new(0.76, 0), NumberSequenceKeypoint.new(1, 1) })
				g.Parent = f
			end
			f.Parent = ui.gui
			into[n] = f
		end
		f.Visible, f.BackgroundColor3, f.BackgroundTransparency = true, q.color, q.clear
		f.Position, f.Size = UDim2.fromOffset(q.x, q.y), UDim2.fromOffset(q.w, q.h)
		return f
	end
	for _, b in list do
		local p = L.at(b, size.X, size.Y)
		if p.strip then
			ns += 1
			frame(ui.strips, ns, p.strip, 1)
		end
		for _, q in p.rules do
			nr += 1
			frame(ui.rules, nr, q, 2)
		end
		for _, q in p.texts do
			nt += 1
			local l = ui.texts[nt]
			if not l then
				l = Instance.new("TextLabel")
				l.BackgroundTransparency, l.FontFace, l.RichText, l.TextWrapped, l.ZIndex = 1, ui.font, true, false, 3
				local e = Instance.new("UIStroke")
				e.Thickness, e.Transparency = 1.5, 0.5
				e.Parent = l
				l.Parent = ui.gui
				ui.texts[nt] = l
			end
			local left = q.side == "left"
			l.AnchorPoint = Vector2.new(if left then 0 else 0.5, 0.5)
			l.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
			l.Position, l.Size = UDim2.fromOffset(q.x, q.y), UDim2.fromOffset(floor(size.X * 0.92), q.size + 8)
			l.TextSize, l.TextColor3, l.Visible = q.size, q.color, true
			l.FontFace = if q.font == "plain" then ui.plain else ui.font
			l.UIStroke.Color = q.edge
			if l.Text ~= q.text then
				l.Text = q.text
			end
		end
	end
	for i, x in { { ui.texts, nt }, { ui.rules, nr }, { ui.strips, ns } } do
		for n = x[2] + 1, #x[1] do
			x[1][n].Visible = false
		end
	end
end
-- one of the game's great bodies (client/Films/Bodies); how it moves: client/Films/Actor
function Kit:rig(id: string, o: any): any
	self.moulds = true
	local r = (require(script.Parent:WaitForChild("Bodies")) :: any).rig(self, id, o)
	if r then
		self.rigs = self.rigs or {}
		table.insert(self.rigs, r)
	end
	return r
end

-- the first piece of a pool: out of its mesh, or what stands in for it
function Kit:piece(p: any, from: any): any
	local d = p.def
	local first = if from then from:Clone() else standIn(d)
	plainPart(first)
	first.Name = d.mesh or d.shape or "piece"
	pcall(function()
		first.Material = (Enum.Material :: any)[d.mat or "SmoothPlastic"]
	end)
	first.Color = d.color or C3(1, 1, 1)
	first.Transparency = d.clear or 0
	first.Reflectance = (d.shine or 0) * 0.25
	first.CastShadow = d.cast ~= false and self.T.shadows
	first.Size = V(0.2, 0.2, 0.2)
	first.CFrame = CF(self.O + PARK)
	return first
end
-- what had no room for its mesh gets it as soon as there is some, while it is worn (client/ArchFx: a wing of balls for the
-- rest of the visit was the worst of it). Yields; over when all of them have theirs
function Kit:heal()
	local poor = self.poor or {}
	local i = 0
	while #poor > 0 and not self.dead and not Kit.refused and i < 20 do
		i += 1
		task.wait(1 + 0.5 * i)
		for n = #poor, 1, -1 do
			if self.dead then
				return
			end
			local p = poor[n]
			local name = p.def.mesh
			if not made[name] then
				make(name)
			end
			if made[name] and not self.dead then
				local first = self:piece(p, made[name])
				if p.none then -- (nothing stood in for it: it is there from its next p:set on)
					p.none = nil
					for k = 1, p.def.n do
						local q = first:Clone()
						q.Parent = self.folder
						p.parts[k] = q
					end
				end
				for k, old in if p.tone then p.parts else {} do
					local q = first:Clone()
					q.Color, q.Transparency, q.Size, q.CFrame = p.raw[k] or first.Color, old.Transparency, old.Size, old.CFrame
					q.Parent = self.folder
					p.parts[k] = q
					old:Destroy()
				end
				first:Destroy()
				p.tone, p.raw = nil, nil
				table.clear(p.lastC)
				table.remove(poor, n)
				self.report.standIns -= 1
				self.report.meshes += 1
			end
		end
	end
end

-- ═════ BUILDING IT ═════ a little a frame. early = so many of its pools come first, whole, and soon() is called: from then
-- on it may be moved and flushed, and the rest comes in behind it
function Kit:build(say: ((number) -> ())?): boolean
	local k = self
	local began = os.clock()
	local function rest(always: boolean?)
		if always or os.clock() - began > (self.budget or Kit.BUDGET) then
			RunService.Heartbeat:Wait()
			began = os.clock()
		end
	end
	self.folder.Parent = Workspace
	-- the great bodies: the game makes their meshes itself (Hunter/MonsterKit); a body it can't make comes in plain shapes
	if self.rigs then
		local MK: any = nil
		pcall(function()
			MK = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MonsterKit"))
		end)
		if MK then
			for _, r in self.rigs do
				MK.mould(r.id) -- (asks for them)
			end
		end
		local till = os.clock() + Kit.PATIENCE
		for _, r in self.rigs do
			while MK and not MK.mould(r.id) and not MK.off() and os.clock() < till do
				rest(true)
				if self.stop then
					return
				end
			end
			local of: { [string]: any } = {}
			for _, q in MK and MK.mould(r.id) or {} do
				of[q.g.name] = q.part
			end
			local whole = true
			for _, q in r.pools do
				q.p.mould = of[q.group]
				whole = whole and q.p.mould ~= nil
			end
			if not whole then
				for _, q in r.pools do
					q.p.none = true
				end
				r.solids()
				self.report.why = self.report.why or ("no meshes of " .. r.id)
			end
			rest()
		end
	end
	local total = 0
	for _, p in self.pools do
		total += p.def.n
		if p.def.mesh and made[p.def.mesh] == false and not Kit.refused then
			made[p.def.mesh] = nil -- (there was no room the last time)
		end
	end
	local seen, asked, kinds = {}, 0, 0
	for _, p in self.pools do
		if p.def.mesh and not p.none and not p.mould and not seen[p.def.mesh] then
			seen[p.def.mesh] = true
			kinds += 1
		end
	end
	seen = {}
	-- the shapes some pools need, four at a time (fewer beside surfaces that stay alive: a game has room for eight)
	local together = clamp(8 - #self.lives, 1, 4)
	local function shapes(list: { any })
		local busy = 0
		for _, p in list do
			local name = p.def.mesh
			if p.none or p.mould or not name or seen[name] then
				continue
			end
			seen[name] = true
			while busy >= together do
				rest(true)
			end
			if made[name] == nil then
				busy += 1
				task.spawn(function()
					make(name)
					busy -= 1
				end)
			end
			asked += 1
			if say then
				say(0.45 * asked / kinds)
			end
			rest()
		end
		while busy > 0 do
			rest(true)
		end
	end
	-- and their pieces
	local count = 0
	local poor: { any } = {}
	self.poor = poor
	local function pieces(list: { any })
		for _, p in list do
			if p.none then
				continue
			end
			local d = p.def
			if d.instead and made[d.instead] then
				p.none = true
				continue
			end
			local from = p.mould or d.mesh and made[d.mesh]
			if d.only and not from then
				p.none = true
				self.report.standIns += 1
				table.insert(poor, p)
				continue
			elseif d.mesh and not from then
				self.report.standIns += 1
				p.tone, p.raw = toneOf(d.mesh), {}
				table.insert(poor, p)
			else
				self.report.meshes += 1
			end
			local first = self:piece(p, from)
			for i = 1, d.n do
				local q = if i == 1 then first else first:Clone()
				q.Parent = self.folder
				p.parts[i] = q
				p.lastC[i], p.lastT[i] = first.Color, first.Transparency
				count += 1
				if count % 20 == 0 then
					if say then
						say(0.45 + 0.35 * count / total)
					end
					rest()
					if self.stop then
						return
					end
				end
			end
		end
	end
	-- (what is asked for first, whole, before anything else of it: a Hunter's wings before their moves)
	local later = self.pools
	local early = self.early
	if early and early > 0 then
		local now = {}
		later = {}
		for i, p in self.pools do
			table.insert(if i <= early then now else later, p)
		end
		shapes(now)
		if self.stop then
			return
		end
		pieces(now)
		if self.stop then
			return
		end
		if self.soon then
			self.soon()
		end
	end
	-- (what moves by itself first: it is the one that must have a mesh)
	for _, m in self.lives do
		makeLive(self, m)
		rest()
		if self.stop then -- (nobody wants it any more: whoever builds it puts it away)
			return
		end
	end
	shapes(later)
	if self.stop or self.only then
		return
	end
	pieces(later)
	if self.stop then
		return
	end
	self.report.parts = count
	self.report.why = Kit.WHY
	-- particles, lines of light, lamps
	local anchor = Instance.new("Part")
	plainPart(anchor)
	anchor.Name, anchor.Transparency, anchor.Size, anchor.CastShadow = "Lines", 1, V(0.2, 0.2, 0.2), false
	anchor.CFrame = CF(self.O)
	anchor.Parent = self.folder
	self.anchor = anchor
	for _, e in self.emitters do
		makeEmitter(self, e)
		rest()
		if self.stop then
			return
		end
	end
	for _, b in self.beams do
		makeBeam(self, b)
		rest()
		if self.stop then
			return
		end
	end
	for _, l in self.lights do
		local host = Instance.new("Part")
		plainPart(host)
		host.Transparency, host.Size, host.CastShadow = 1, V(0.2, 0.2, 0.2), false
		host.CFrame = CF(self.O)
		l.i = Instance.new("PointLight")
		l.i.Enabled, l.i.Shadows = false, false
		l.i.Parent = host
		host.Parent = self.folder
		l.host = host
	end
	self.figure = if self.bare then {} else bodyOf(self) or standFigure(self)
	-- the ground under the plain
	if self.landFn then
		self:lay(rest, say)
	end
	self.built = true
	for _, p in self.pools do
		for i, w in p.waiting do
			p:set(i, w[1], w[2], w[3], w[4])
			p.waiting[i] = nil
		end
	end
	-- (the pictures on this device before they are needed)
	pcall(function()
		local ask = {}
		for _, t in TEX do
			local i = Instance.new("ImageLabel")
			i.Image = t
			table.insert(ask, i)
		end
		task.spawn(function()
			game:GetService("ContentProvider"):PreloadAsync(ask)
		end)
	end)
	if say then
		say(1)
	end
	return true
end

-- THE GROUND: real terrain, written in squares of 64 studs, under the plain until the plain breaks
function Kit:lay(rest: any, say: any)
	local fn, reach = self.landFn, self.landO.reach
	local terrain = Workspace.Terrain
	local O = self.O
	local LOW, HIGH = -32, 0
	local ny = (HIGH - LOW) / 4
	local AIR, WATER = Enum.Material.Air, Enum.Material.Water
	local mats: { [string]: any } = {}
	local function material(name: string): any
		if mats[name] == nil then
			local ok, m = pcall(function()
				return (Enum.Material :: any)[name]
			end)
			mats[name] = if ok and m then m else Enum.Material.Ground
		end
		return mats[name]
	end
	self.laid = {}
	local SQ = 64
	local n = ceil(reach / SQ)
	local all, done = (2 * n) ^ 2, 0
	self.water = { terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed }
	for bx = -n, n - 1 do
		for bz = -n, n - 1 do
			done += 1
			local cx, cz = (bx + 0.5) * SQ, (bz + 0.5) * SQ
			if cx * cx + cz * cz > (reach + SQ * 0.5) ^ 2 then
				continue
			end
			local side = SQ / 4
			local M, Oc = table.create(side), table.create(side)
			for i = 1, side do
				local mx, ox = table.create(ny), table.create(ny)
				for j = 1, ny do
					mx[j], ox[j] = table.create(side, AIR), table.create(side, 0)
				end
				local x = bx * SQ + (i - 0.5) * 4
				for l = 1, side do
					local z = bz * SQ + (l - 0.5) * 4
					local y, _, w, name = fn(x, z)
					local m = material(name)
					for j = 1, ny do
						local foot = LOW + (j - 1) * 4
						local o = clamp((y - foot) / 4, 0, 1)
						if w and o < 0.5 then
							local wet = clamp((w - foot) / 4, 0, 1)
							if wet > 0 then
								mx[j][l], ox[j][l] = WATER, wet
							end
						elseif o > 0 then
							mx[j][l], ox[j][l] = m, if w then 1 else o
						end
					end
				end
				M[i], Oc[i] = mx, ox
				rest()
			end
			local region = Region3.new(O + V(bx * SQ, LOW, bz * SQ), O + V((bx + 1) * SQ, HIGH, (bz + 1) * SQ))
			local ok, why = pcall(function()
				terrain:WriteVoxels(region, 4, M, Oc)
			end)
			if ok then
				table.insert(self.laid, region)
			else
				self.report.why = tostring(why)
			end
			if say then
				say(0.8 + 0.2 * done / all)
			end
			rest()
		end
	end
	pcall(function()
		terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance = Color3.fromRGB(24, 112, 142), 0.35, 0.6
		terrain.WaterWaveSize, terrain.WaterWaveSpeed = 0.32, 16
	end)
end

-- ═════ THE SKY ═════ taken over while the film runs, given back as it was
local LIGHT = { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "ColorShift_Top", "ColorShift_Bottom", "FogStart", "FogEnd", "FogColor", "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
function Kit:take()
	if self.taken then
		return
	end
	local was: any = { props = {}, off = {}, gone = {} }
	self.taken = was
	for _, p in LIGHT do
		was.props[p] = (Lighting :: any)[p]
	end
	local cam = Workspace.CurrentCamera
	for _, host in { Lighting, cam } do
		for _, x in host:GetChildren() do
			if x:IsA("PostEffect") then
				was.off[x] = (x :: any).Enabled
			elseif x:IsA("Atmosphere") or x:IsA("Sky") then
				was.gone[x] = host
				x.Parent = nil
			end
		end
	end
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		was.gone[clouds] = Workspace.Terrain
		clouds.Parent = nil
	end
	was.cam = { type = cam.CameraType, subject = cam.CameraSubject, cf = cam.CFrame, fov = cam.FieldOfView }
	local own = {}
	self.own = own
	local function put(class: string, parent: any): any
		local x = Instance.new(class :: any)
		x.Name = "Film" .. class
		table.insert(own, x)
		x.Parent = parent
		return x
	end
	local sky = put("Sky", Lighting)
	sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount = 14, 0, 3000
	self.air = put("Atmosphere", Lighting)
	self.grade = put("ColorCorrectionEffect", Lighting)
	self.bloom = put("BloomEffect", Lighting)
	self.bloom.Size, self.bloom.Threshold = 26, 1.35
	self.rays = put("SunRaysEffect", Lighting)
	self.rays.Intensity, self.rays.Spread = 0.05, 0.6
	pcall(function()
		self.clouds = put("Clouds", Workspace.Terrain)
	end)
	Lighting.GlobalShadows = self.T.shadows
	Lighting.FogStart, Lighting.FogEnd = 0, 1e6
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.6, 0.7
	Lighting.ColorShift_Bottom = C3(0, 0, 0)
end
local function times(c: Color3, k: number): Color3
	return C3(min(1, c.R * k), min(1, c.G * k), min(1, c.B * k))
end
-- THE SUN WHERE A FILM WANTS IT (env { sun = direction, aim = true }). Roblox only takes an hour and a latitude. The hour
-- alone says how far east or west it stands; the latitude turns that round the east-west line, and how it is counted is
-- asked of the engine itself (two latitudes tried, the third worked out from them). Kept for the next time.
local aimed: { [string]: { number } } = {}
local function aim(to: Vector3): (number, number)
	to = to.Unit
	local key = string.format("%.2f %.2f %.2f", to.X, to.Y, to.Z)
	local kept = aimed[key]
	if kept then
		return kept[1], kept[2]
	end
	local L: any = Lighting
	local hour = 12 - math.asin(clamp(to.X, -1, 1)) * 12 / math.pi
	local want = math.deg(math.atan2(to.Z, to.Y))
	local best, far = { hour, 23.5 - want }, 1e9
	pcall(function()
		local function try(h: number, lat: number): Vector3
			L.ClockTime, L.GeographicLatitude = h, lat
			local d = L:GetSunDirection()
			local off = math.deg(math.acos(clamp(d:Dot(to), -1, 1)))
			if off < far then
				best, far = { h, lat }, off
			end
			return d
		end
		local function lean(d: Vector3): number
			return math.deg(math.atan2(d.Z, d.Y))
		end
		local a, b = lean(try(hour, 0)), lean(try(hour, 10))
		local each = ((b - a + 180) % 360 - 180) / 10
		if abs(each) > 0.1 then
			try(hour, ((want - a + 180) % 360 - 180) / each)
		end
		-- (should it be counted in some other way after all: all round, and the nearest of them)
		if far > 8 then
			for h = 6.5, 17.5, 0.5 do
				for lat = -180, 180, 15 do
					try(h, lat)
				end
			end
		end
	end)
	aimed[key] = best
	return best[1], best[2]
end
local SETTLES = { "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ExposureCompensation" }
function Kit:sky()
	local s = self.state
	if not s or not self.taken then
		return
	end
	local L: any = Lighting
	for x in self.taken.off do
		if x.Enabled then
			x.Enabled = false
		end
	end
	local hour, latitude = s.clock or 14, s.latitude or 12
	if s.aim then
		hour, latitude = aim(s.sun)
	end
	-- (the sun's own path is due west; the latitude leans it to the side the film wants)
	L.ClockTime, L.GeographicLatitude = hour, latitude
	L.Brightness = (s.sunPower or 2.5) * 1.05
	local low = times(s.ambient, 0.62 * (s.ambientPower or 1))
	L.OutdoorAmbient, L.Ambient = low, low
	L.ColorShift_Top = times(s.sunColor, 0.28)
	L.ExposureCompensation = clamp(s.exposure or 0, -3, 3)
	-- (its last second, when the game goes on from its last picture: its light becomes the place's own, Films.play)
	local own = self.settle or 0
	if own > 0 then
		local was = self.taken.props
		for _, p in SETTLES do
			local a, b = L[p], was[p]
			L[p] = if typeof(a) == "Color3" then a:Lerp(b, own) else a + (b - a) * own
		end
	end
	local a = self.air
	-- (in the day hardly anything; at dusk the haze carries the colors of the sky)
	local dusk = clamp(((s.hazeDensity or 0.0004) - 0.0004) / 0.00022, 0, 1)
	a.Density, a.Offset = 0.2 + 0.09 * dusk, 0.1 + 0.15 * dusk
	a.Color, a.Decay = s.horizon, s.top
	a.Haze, a.Glare = 0.8 + 1.6 * dusk, 0.35 * dusk
	-- (a film may say it all itself: { density, offset, haze, glare })
	local own = s.air
	if own then
		a.Density, a.Offset, a.Haze, a.Glare = own[1], own[2], own[3], own[4]
		a.Color, a.Decay = s.haze or s.horizon, s.top
		dusk = 0
	end
	-- (fog from so far to so far, { first, whole }: then there is no Atmosphere, whose haze can't be told where to begin)
	local fog = s.fog
	if fog then
		if a.Parent then
			a.Parent = nil
		end
		L.FogStart, L.FogEnd, L.FogColor = fog[1], fog[2], s.haze
		dusk = 0
	end
	local g = self.grade
	g.Saturation, g.Contrast, g.Brightness = s.saturation or 0, s.contrast or 0, s.bright or 0
	g.TintColor = s.tint or C3(1, 1, 1):Lerp(s.horizon, 0.12 * dusk)
	self.bloom.Intensity = (s.bloom or 0.4) * 0.8
	if self.clouds then
		local c = self.clouds
		c.Cover, c.Density = s.clouds or 0.4, 0.45
		c.Color = s.cloudColor or C3(1, 1, 1):Lerp(s.haze or s.horizon, 0.75 * dusk)
	end
	-- the sea: { color, opacity, waves 0..1, speed, reflect }
	local w = s.water
	if w and self.water then
		local t: any = Workspace.Terrain
		local was = self.wet or {}
		self.wet = was
		local function put(name: string, x: any, near: number)
			local old = was[name]
			if old == nil or (if typeof(x) == "Color3" then abs(x.R - old.R) + abs(x.G - old.G) + abs(x.B - old.B) else abs(x - old)) > near then
				was[name] = x
				t[name] = x
			end
		end
		put("WaterColor", w.color, 0.012)
		put("WaterTransparency", clamp(1 - (w.opacity or 0.7), 0, 1), 0.02)
		put("WaterReflectance", clamp(w.reflect or 0.6, 0, 1), 0.02)
		put("WaterWaveSize", clamp((w.waves or 1) * 0.22, 0, 1), 0.01)
		put("WaterWaveSpeed", clamp(w.speed or 12, 0, 100), 0.5)
	end
end

-- ═════ EVERY FRAME ═════
function Kit:flush()
	local O = self.O
	for _, e in self.emitters do
		local p, at = e.p, e.at
		if p == nil then
			e.owed = 0 -- (still being built, behind what is on the screen already: Kit.early)
			continue
		end
		if at then
			move(self, e.host, (if e.def.side then at * SIDE else at) + O)
		end
		local rate = min(400, (e.rate or 0) * self.T.rate * e.more)
		if abs(rate - e.was) > 0.04 * max(1, e.was) or (rate == 0 and e.was ~= 0) then
			e.was = rate
			p.Rate = rate
			p.Enabled = rate > 0.05
		end
		local box = e.def.box
		if box and box ~= e.box and not e.def.side then
			if e.box == nil or (box - e.box).Magnitude > 1 then
				e.box = box
				e.host.Size = box
			end
		end
		if e.owed > 0 then
			e.late = (e.late or 0) + 1
			-- (one frame later: its place has to have arrived first)
			if e.late >= 2 then
				p:Emit(max(1, floor(e.owed * self.T.rate * e.more + 0.5)))
				e.owed, e.late = 0, 0
			end
		end
	end
	for _, b in self.beams do
		if b.i then
			layBeam(b)
		end
	end
	for _, m in self.lives do
		layLive(self, m)
	end
	for _, l in self.lights do
		if l.i == nil then
			continue
		end
		if l.on then
			move(self, l.host, CF(l.p + O))
			l.i.Color, l.i.Brightness, l.i.Range = l.c, l.b * 1.5, min(60, l.r)
		end
		if l.i.Enabled ~= (l.on == true) then
			l.i.Enabled = l.on == true
		end
	end
	local limbs = self.limbs
	if limbs then
		for _, q in self.figure do
			local cf = limbs[q[2]]
			if cf then
				move(self, q[1], cf * q[3] + O)
			end
		end
	end
	-- everything that moved, in one call
	local n = self.n
	for i = n + 1, self.last do
		self.mp[i], self.mc[i] = nil, nil
	end
	self.last, self.n = n, 0
	if n > 0 then
		Workspace:BulkMoveTo(self.mp, self.mc, Enum.BulkMoveMode.FireCFrameChanged)
	end
	self:sky()
	write(self)
	local cam = Workspace.CurrentCamera
	if cam and self.camera and self.taken then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame, cam.FieldOfView = self.camera, self.fov
	end
end

function Kit:destroy()
	if self.page then
		local page, list, left = self.page, self.words, if self.finished then self.after or 0 else 0
		if left > 0 and list and #list > 0 then
			self.page = nil
			task.spawn(function()
				local k = { words = list, page = page }
				local now = os.clock()
				local till = now + left
				while now < till and page.gui.Parent and #k.words > 0 do
					local dt = task.wait()
					now += dt
					for _, b in k.words do
						b.t += dt
					end
					if not pcall(write, k) then
						break
					end
				end
				page.gui:Destroy()
			end)
		else
			page.gui:Destroy()
			self.page = nil
		end
	end
	if self.dead then
		return
	end
	self.dead = true
	local was = self.taken
	if was then
		self.taken = nil
		for _, x in self.own or {} do -- (it may have stopped halfway through the taking)
			x:Destroy()
		end
		for x, host in was.gone do
			pcall(function()
				x.Parent = host
			end)
		end
		for x, on in was.off do
			pcall(function()
				x.Enabled = on
			end)
		end
		for p, v in was.props do
			(Lighting :: any)[p] = v
		end
		local cam: any = Workspace.CurrentCamera
		if cam and was.cam then
			for p, v in { CFrame = was.cam.cf, FieldOfView = was.cam.fov, CameraSubject = was.cam.subject, CameraType = was.cam.type } do
				pcall(function()
					cam[p] = v
				end)
			end
		end
	end
	local terrain: any = if self.laid or self.water then Workspace.Terrain else nil
	for _, r in self.laid or {} do
		pcall(function()
			terrain:FillRegion(r, 4, Enum.Material.Air)
		end)
	end
	local w = self.water
	if w and w[1] then
		terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed = w[1], w[2], w[3], w[4], w[5]
	end
	for _, m in self.lives do
		if m.em then
			pcall(m.em.Destroy, m.em)
		end
	end
	self.folder:Destroy()
	table.clear(self.mp)
	table.clear(self.mc)
end

-- a guess at what this computer can do: phones and slow pictures low, the rest by the frames of the last moments
-- quick: by what is known alone. While the game is still loading every picture is slow, on the best computer too
function Kit.guess(quick: boolean?): string
	local input = game:GetService("UserInputService")
	if input.TouchEnabled and not input.KeyboardEnabled then
		return "low"
	end
	if quick then
		local set = 0
		pcall(function()
			set = (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel.Value
		end)
		return if set == 0 then "mid" elseif set <= 3 then "low" elseif set >= 8 then "high" else "mid"
	end
	local n, t0 = 0, os.clock()
	while os.clock() - t0 < 0.5 do
		RunService.RenderStepped:Wait()
		n += 1
	end
	local fps = n / (os.clock() - t0)
	local level = 0
	pcall(function()
		level = (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if fps < 38 or (level > 0 and level <= 3) then
		return "low"
	end
	return if fps > 57 and (level == 0 or level >= 8) then "high" else "mid"
end
return Kit
