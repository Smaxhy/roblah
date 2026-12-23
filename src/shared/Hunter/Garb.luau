--[[
	GARB: the modelled body, clothes and gear of the R6 characters (made by tools/blender/garb, carried
	in Hunter/GarbPack).

	A piece rides one limb (a jacket on the torso, a boot on a leg) and is one mesh for each colour
	slot: "main", "trim", "metal", "glow"... so the game gives each its colour and material and every
	garment can be dyed. The paint (lighter edges, darker creases) is in the mesh, as a colour for
	each vertex that multiplies the part's own.

	The rig makes one plain unseen Part for each slot's mesh, sized and placed for the build and the
	figure, welded to the limb and tagged GarbPiece. That runs anywhere (the server too). Each client
	builds the meshes it meets (EditableMesh, only the ones it needs, a few milliseconds a frame) and
	lays them over the tagged parts. A client that can't build meshes shows the pieces that are
	near enough boxes as their plain parts, over limbs in the clothes' colours.

	BUILD AND FIGURE. The rig's six parts and its joints never change (an R6 rig animates and collides
	as it always did); what is drawn on them does. A slim build has a narrower chest and thinner arms
	and legs, a heavy one is wide and deep; the limbs are moved so they still meet the torso. The
	feminine figure narrows the waist and brings the shoulders in a little, and the torso's clothes
	bend with it (the same bend the pack was measured with: FIGURE is garb/make.py's FEM).

		Garb.put(ctx, limb, piece, paints, o)  -- from R6Rig/Outfit: a piece on a limb -> its parts
		    -- paints: { slot = Color3 | { color, material?, reflect?, glow? } }
		Garb.wear(ctx, recipe)                 -- a recipe's pieces (Hunter/GarbSets), both sides
		Garb.body(build, figure)               -- the scales of a build
		Garb.startClient()                     -- on each client, once
		Garb.info(piece)                       -- its index entry
]]

local KitCodec = require(script.Parent:WaitForChild("KitCodec"))
local GarbSets = require(script.Parent:WaitForChild("GarbSets"))

local function service(name: string): any
	local ok, s = pcall(function() return game:GetService(name) end)
	return if ok then s else nil
end
local CollectionService = service("CollectionService")
local RunService = service("RunService")
local function onClient(): boolean
	local ok, v = pcall(function() return RunService:IsClient() end)
	return ok and v == true
end

local Garb = {}
Garb.TAG = "GarbPiece"
Garb.ready = false -- (a client that has built at least one mesh)
Garb.failed = false -- (this client can't build meshes: the plain parts show)

local V = Vector3.new

-- ── the pack ──────────────────────────────────────────────────────────────────
local pack: any = nil
local function folder(): any
	local ok, f = pcall(function() return script.Parent:FindFirstChild("GarbPack") end)
	return if ok then f else nil
end
local function index(): { [string]: any }
	if pack == nil then
		local f = folder()
		local ok, idx = pcall(function() return (require :: any)(f) end)
		pack = if f and ok and type(idx) == "table" then idx.pieces else {}
	end
	return pack
end
function Garb.info(name: string): any
	return index()[name]
end
function Garb.names(): { string }
	local out = {}
	for k in index() do table.insert(out, k) end
	table.sort(out)
	return out
end

-- ── builds and figures ────────────────────────────────────────────────────────
-- chest: the torso's width and depth; arm: an arm's width; leg: a leg's depth (its width follows the hips)
Garb.BUILDS = {
	slim = { w = 0.87, d = 0.86, arm = 0.72, leg = 0.86 },
	regular = { w = 1, d = 1, arm = 0.85, leg = 0.96 },
	athletic = { w = 1.07, d = 1.08, arm = 0.94, leg = 1 },
	broad = { w = 1.14, d = 1.16, arm = 1.02, leg = 1.08 },
	heavy = { w = 1.2, d = 1.38, arm = 1.08, leg = 1.2 },
}
-- the feminine figure: { y, width, depth } on the torso (make.py's FEM)
Garb.FIGURE = { { -1.0, 0.98, 1.0 }, { -0.72, 0.86, 0.94 }, { -0.30, 0.68, 0.84 }, { 0.1, 0.76, 0.88 }, { 0.5, 0.89, 0.95 }, { 1.0, 0.91, 0.97 } }
local FEM_SHOULDER, FEM_HIP, FEM_ARM = 0.91, 0.98, 0.92
local LEG = 0.9 -- (each leg fills this much of its half of the hips: daylight between them)
local ARM_TILT = math.rad(4) -- (the arms hang a touch away from the body; the joints don't move)
local function bend(y: number): (number, number)
	local F = Garb.FIGURE
	if y <= F[1][1] then return F[1][2], F[1][3] end
	for i = 2, #F do
		if y <= F[i][1] then
			local a, b = F[i - 1], F[i]
			local t = (y - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	return F[#F][2], F[#F][3]
end
Garb.bend = bend

export type Body = { torso: Vector3, arm: Vector3, armOut: number, leg: Vector3, legOut: number, skirt: Vector3, skirtOut: number, fem: boolean, neck: Vector3 }
function Garb.body(build: string?, figure: string?): Body
	local b = Garb.BUILDS[build or "regular"] or Garb.BUILDS.regular
	local fem = figure == "feminine"
	local shoulder = b.w * (if fem then FEM_SHOULDER else 1)
	local hip = b.w * (if fem then FEM_HIP else 1)
	local arm = b.arm * (if fem then FEM_ARM else 1)
	return {
		torso = V(b.w, 1, b.d),
		-- (what sits round the neck keeps nearly its own width: the head doesn't change)
		neck = V(1 + (b.w - 1) * 0.35, 1, 1 + (b.d - 1) * 0.5),
		arm = V(arm, 1, arm + (b.d - arm) * 0.4),
		-- (each limb moved so its inner side still meets the torso, and the legs share the hips' width)
		armOut = shoulder + 0.5 * arm - 1.5,
		leg = V(hip * LEG, 1, b.leg * (if fem then 0.96 else 1)),
		legOut = hip * (1 - LEG / 2) - 0.5,
		-- (a skirt's half goes with the hips: the two still meet in the middle)
		skirt = V(hip, 1, math.max(b.leg, b.d) * (if fem then 0.98 else 1)),
		skirtOut = hip / 2 - 0.5,
		fem = fem,
	}
end

-- ── a piece on a limb ─────────────────────────────────────────────────────────
local GLOW = Enum.Material.Neon
local CLOTH = Enum.Material.SmoothPlastic

local function weld(limb: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Name = "Fit"
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
end

--[[ o: shift (Vector3, in the limb's space), scale (number or Vector3), body (its mesh takes the
	square limb's place), flip (a torso or head piece mirrored), name, skip = { slot = true } ]]
function Garb.put(ctx: any, limb: BasePart, name: string, paints: any, o: any?): { BasePart }
	local d = index()[name]
	local out: { BasePart } = {}
	if not d then
		return out
	end
	o = o or {}
	local body: Body = ctx.body or Garb.body(ctx.build, ctx.figure)
	local mirror = if d.limb == "torso" or d.limb == "head" then o.flip == true else limb.Name:sub(1, 4) == "Left"
	local side = if mirror then -1 else 1
	local scale, move, fem = Vector3.one, Vector3.zero, false
	if d.limb == "torso" then
		scale = if d.fit == "neck" then body.neck elseif d.fit == "stiff" then Vector3.one else body.torso
		fem = body.fem and d.fit ~= "stiff"
	elseif d.limb == "arm" then
		scale, move = body.arm, V(body.armOut, 0, 0)
	elseif d.limb == "leg" and d.fit == "skirt" then
		scale, move = body.skirt, V(body.skirtOut, 0, 0)
	elseif d.limb == "leg" then
		scale, move = body.leg, V(body.legOut, 0, 0)
	end
	local extra: Vector3 = if typeof(o.scale) == "number" then Vector3.one * o.scale else (o.scale or Vector3.one)
	local shift: Vector3 = o.shift or Vector3.zero
	for _, e in d do
		if type(e) ~= "table" then
			continue
		end
		local slot = e[1]
		local paint = paints[slot]
		if paint == nil or (o.skip and o.skip[slot]) then
			if paint == nil then paint = paints.main or Color3.new(1, 1, 1) else continue end
		end
		local color, material, reflect, clear = paint, nil, 0, nil
		if type(paint) == "table" then
			color, material, reflect = paint.color, paint.material, paint.reflect or 0
			clear = paint.clear
			if paint.glow then material = GLOW end
		elseif slot == "glow" then
			material = GLOW
		end
		local at = if fem and e[13] then 12 else 6
		local mid = V(e[at + 1], e[at + 2], e[at + 3])
		local size = V(e[at + 4], e[at + 5], e[at + 6])
		local c = (mid * extra + shift) * scale + move
		local p = Instance.new("Part")
		p.Name = "Garb_" .. name .. "_" .. slot
		p.Size = (size * extra * scale):Max(V(0.01, 0.01, 0.01))
		if d.limb == "arm" then
			-- (hung a few degrees out, about the shoulder)
			p.CFrame = limb.CFrame * CFrame.new(move.X * side, 0.9, 0) * CFrame.Angles(0, 0, ARM_TILT * side) * CFrame.new((c.X - move.X) * side, c.Y - 0.9, c.Z)
		else
			p.CFrame = limb.CFrame * CFrame.new(c.X * side, c.Y, c.Z)
		end
		p.Color = color
		p.Material = material or CLOTH
		p.Reflectance = reflect
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p:SetAttribute("GarbMesh", name .. "." .. slot .. (if mirror then "~m" else "") .. (if fem then "~f" else ""))
		p:SetAttribute("Dressed", true) -- (Hunter/MeshLibrary leaves it alone)
		p:SetAttribute("KitOnly", true)
		if o.body then
			p:SetAttribute("GarbBody", true) -- (its mesh takes the place of the square limb)
		end
		if clear then
			p:SetAttribute("GarbClear", clear)
		end
		if d.sway then
			p:SetAttribute("GarbSway", d.sway)
		end
		weld(limb, p)
		p.Parent = ctx.model
		if CollectionService then pcall(function() CollectionService:AddTag(p, Garb.TAG) end) end
		if onClient() and Garb.started then
			Garb.dressPart(p)
		end
		table.insert(out, p)
	end
	return out
end

-- ── a recipe on a rig (Hunter/GarbSets) ───────────────────────────────────────
local function hex(t: string): Color3
	return Color3.fromRGB(tonumber(t:sub(2, 3), 16) or 0, tonumber(t:sub(4, 5), 16) or 0, tonumber(t:sub(6, 7), 16) or 0)
end
local METAL = Enum.Material.SmoothPlastic
local FUR = hex("#b59e7e")
-- "top*0.8~m" -> { color, material, reflect } (see GarbSets)
function Garb.paint(ctx: any, text: any): any
	if type(text) ~= "string" then
		return text
	end
	local base, rest = string.match(text, "^([#%w_]+)(.*)$")
	local own = { top = ctx.col, trim = ctx.trim, bottom = ctx.bottomCol, armor = ctx.armorCol, back = ctx.backCol, skin = ctx.skin, hair = ctx.hairCol, fur = ctx.fur or FUR }
	local c: Color3 = own[base :: string]
	if not c then
		local fixed = GarbSets.COLORS[base]
		c = if fixed then Color3.fromRGB(fixed[1], fixed[2], fixed[3]) elseif base and base:sub(1, 1) == "#" then hex(base) else Color3.new(1, 1, 1)
	end
	if own[base :: string] and base ~= "skin" and base ~= "hair" and base ~= "fur" then
		-- (dark cloth is painted properly dark: the lighter edges keep its shape readable)
		local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
		if l < 0.32 then
			local d = 0.6 + 0.4 * l / 0.32
			c = Color3.new(c.R * d, c.G * d, c.B * d)
		end
	end
	local k = tonumber(string.match(rest or "", "%*([%d%.]+)")) or 1
	if k ~= 1 then
		c = Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
	end
	local fx = string.match(rest or "", "~(%a)")
	if fx == "g" then
		return { color = c, glow = true }
	elseif fx == "m" then
		return { color = c, material = METAL, reflect = 0.08 }
	elseif fx == "c" then
		return { color = c, clear = 0.68, reflect = 0.15 } -- (a lens: what's behind it shows)
	end
	return { color = c }
end

local LIMBS = { torso = { "Torso" }, head = { "Head" }, arm = { "Right Arm", "Left Arm" }, leg = { "Right Leg", "Left Leg" } }
function Garb.wear(ctx: any, recipe: { any }?): { BasePart }
	local out = {}
	for _, r in recipe or {} do
		local name, paints, side = r[1], r[2] or {}, r.side
		local d = index()[name]
		if d then
			local resolved = {}
			for slot, t in paints do resolved[slot] = Garb.paint(ctx, t) end
			for _, limbName in LIMBS[d.limb] do
				local letter = limbName:sub(1, 1)
				if side == nil or #LIMBS[d.limb] == 1 or side == letter then
					local shift = r.shift and V(r.shift[1], r.shift[2], r.shift[3])
					for _, p in Garb.put(ctx, ctx.parts[limbName], name, resolved, { skip = r.skip, shift = shift, scale = r.scale, flip = r.flip, body = r.body }) do
						table.insert(out, p)
					end
				end
			end
		end
	end
	return out
end

-- ── one mesh's shape (the pack's data, mirrored or bent as asked) ─────────────
export type Shape = { nv: number, nt: number, pos: { Vector3 }, nrm: { Vector3 }, col: { Color3 }, tri: buffer, mirror: boolean }
local modules: { [string]: any } = {}
local function textOf(key: string, modName: string): string?
	local data = modules[modName]
	if data == nil then
		local f = folder()
		local mod = f and f:FindFirstChild(modName)
		local ok, d = pcall(function() return (require :: any)(mod) end)
		data = if mod and ok and type(d) == "table" then d else false
		modules[modName] = data
	end
	return data and data[key] or nil
end

-- positions are in the mesh's unit box (as Hunter/KitFromData's), so a MeshPart's Size is its size
function Garb.shape(meshKey: string): Shape?
	local base = string.match(meshKey, "^([^~]+)") :: string
	local name, slot = string.match(base, "^(.-)%.(.+)$")
	local d = name and index()[name :: string]
	if not d then
		return nil
	end
	local e = nil
	for _, row in d do
		if type(row) == "table" and row[1] == slot then e = row end
	end
	local text = e and textOf(base, e[2])
	if not e or not text then
		return nil
	end
	local mirror = string.find(meshKey, "~m", 1, true) ~= nil
	local fem = string.find(meshKey, "~f", 1, true) ~= nil and e[13] ~= nil
	local m = KitCodec.unpack(text, e[3], e[4])
	local s = if mirror then -1 else 1
	local pos, nrm, col = table.create(m.nv), table.create(m.nv), table.create(m.nv)
	for i = 0, m.nv - 1 do
		local x, y, z = KitCodec.position(m, i)
		local nx, ny, nz = KitCodec.normal(m, i)
		if fem then
			local px, py, pz = e[7] + x * e[10], e[8] + y * e[11], e[9] + z * e[12]
			local kx, kz = bend(py)
			local kx2, kz2 = bend(py + 0.02)
			-- (the normal of what's bent: the inverse of the stretch, and the lean the taper gives)
			nx, nz = nx / kx, nz / kz
			ny -= nx * px * (kx2 - kx) / 0.02 + nz * pz * (kz2 - kz) / 0.02
			local l = math.sqrt(nx * nx + ny * ny + nz * nz)
			nx, ny, nz = nx / l, ny / l, nz / l
			x, y, z = (px * kx - e[13]) / e[16], (py - e[14]) / e[17], (pz * kz - e[15]) / e[18]
		end
		pos[i + 1] = V(x * s, y, z)
		nrm[i + 1] = V(nx * s, ny, nz)
		local r, g, b = KitCodec.color(m, i)
		col[i + 1] = Color3.new(r, g, b)
	end
	return { nv = m.nv, nt = m.nt, pos = pos, nrm = nrm, col = col, tri = KitCodec.triangles(m), mirror = mirror }
end

-- ── the client: build what's met, lay it over the tagged parts ────────────────
local AssetService = service("AssetService")
local templates: { [string]: any } = {} -- (a MeshPart, or false: it failed)
local waiting: { [string]: { BasePart } } = {}
local queue: { string } = {}
Garb.BUDGET = 0.003 -- seconds of building a frame
Garb.AT_ONCE = 3
Garb.GIVE_UP = 4 -- (this many failures before the first success: this client can't)

function Garb.fill(em: any, s: Shape): number
	local readu32 = buffer.readu32
	local vids = table.create(s.nv)
	local nids = table.create(s.nv)
	local cids = table.create(s.nv)
	local colorIds: { [string]: number } = {}
	for i = 1, s.nv do
		vids[i] = em:AddVertex(s.pos[i])
	end
	pcall(function()
		for i = 1, s.nv do nids[i] = em:AddNormal(s.nrm[i]) end
	end)
	pcall(function()
		for i = 1, s.nv do
			local c = s.col[i]
			local key = tostring(c)
			local id = colorIds[key]
			if not id then
				id = em:AddColor(c, 1)
				colorIds[key] = id
			end
			cids[i] = id
		end
	end)
	local made = 0
	for t = 0, s.nt - 1 do
		local a, b, c = readu32(s.tri, t * 12) + 1, readu32(s.tri, t * 12 + 4) + 1, readu32(s.tri, t * 12 + 8) + 1
		if s.mirror then b, c = c, b end
		local f = em:AddTriangle(vids[a], vids[b], vids[c])
		made += 1
		if nids[a] and nids[b] and nids[c] then em:SetFaceNormals(f, { nids[a], nids[b], nids[c] }) end
		if cids[a] and cids[b] and cids[c] then em:SetFaceColors(f, { cids[a], cids[b], cids[c] }) end
	end
	return made
end

local function makeMesh(key: string): any
	local s = Garb.shape(key)
	if not s then
		return nil
	end
	local em = AssetService:CreateEditableMesh()
	if not em then
		return nil
	end
	Garb.fill(em, s)
	local content = Content.fromObject(em)
	-- (baked into opaque content, so the EditableMesh can be let go: they share a small budget)
	local okO, result, opaque = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local baked = okO and opaque ~= nil and result == Enum.CreateContentResult.Success
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(if baked then opaque else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	end)
	if baked or not ok or not part then
		em:Destroy()
	end
	if not ok or not part then
		Garb.why = tostring(part)
		return nil
	end
	part.Name = key
	return part
end
Garb.makeMesh = makeMesh

Garb.swaying = {}

local function lay(p: BasePart, t: any)
	if not p.Parent or p:GetAttribute("GarbDressed") then
		return
	end
	local m = t:Clone()
	m.Name = "GarbMesh"
	m.Anchored = false
	m.CanCollide = false
	m.CanTouch = false
	m.CanQuery = false
	m.Massless = true
	m.CastShadow = p.Material ~= GLOW
	m.Size = p.Size
	m.CFrame = p.CFrame
	m.Color = p.Color
	m.Material = p.Material
	m.Reflectance = p.Reflectance
	m.Transparency = p:GetAttribute("GarbClear") or 0
	m:SetAttribute("GarbLaid", true)
	m:SetAttribute("Dressed", true)
	m:SetAttribute("KitOnly", true)
	local sway = p:GetAttribute("GarbSway")
	if sway then
		-- (hung from its top edge on a weld the sway loop turns)
		local w = Instance.new("Weld")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
		table.insert(Garb.swaying, { part = p, weld = w, top = p.Size.Y / 2, front = p.Name:find("front", 1, true) ~= nil, k = if sway == "cape" then 1 else 0.45, pitch = 0, vel = 0, seed = math.random() * 6 })
	else
		local w = Instance.new("WeldConstraint")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
	end
	local grade = Garb.grade(p.Size)
	if grade > 0 and not sway and not p:GetAttribute("GarbBody") then
		-- (a buckle, a gem, a thin trim: no shadow, and left off from far away)
		m.CastShadow = false
		table.insert(Garb.fine, { mesh = m, part = p, grade = grade, off = false })
	end
	m.Parent = p
	p:SetAttribute("GarbDressed", true)
	p.Transparency = 1
	if p:GetAttribute("GarbBody") then
		local fit = p:FindFirstChild("Fit")
		local limb = fit and fit:IsA("WeldConstraint") and fit.Part0
		if limb and limb:IsA("BasePart") then
			-- (the square limb goes unseen; a fade put on it later is shown by the mesh instead)
			local function hide()
				local tr = limb.Transparency
				if tr < 1 then
					m.Transparency = tr
					limb.Transparency = 1
				end
			end
			limb.Transparency = 1
			limb:GetPropertyChangedSignal("Transparency"):Connect(hide)
		end
	end
	p:GetPropertyChangedSignal("Color"):Connect(function() m.Color = p.Color end)
end

-- (no meshes here: what's near enough a box shows as its plain part)
local function plain(p: BasePart)
	local key = p:GetAttribute("GarbMesh")
	local name, slot = string.match(tostring(key), "^(.-)%.([^~]+)")
	local d = name and index()[name :: string]
	for _, e in d or {} do
		if type(e) == "table" and e[1] == slot and Garb.boxy(e) and not p:GetAttribute("GarbBody") then
			p.Transparency = 0
		end
	end
end
-- a slot's mesh that a plain block can stand in for: the main cloth of a limb, or a low band
function Garb.boxy(e: any): boolean
	local sx, sy, sz = e[10], e[11], e[12]
	return (e[1] == "main" and sx > 0.85 and sz > 0.85 and sy > 0.3) or (sx > 0.9 and sz > 0.9 and sy < 0.3)
end

function Garb.dressPart(p: Instance)
	if not p:IsA("BasePart") or p:GetAttribute("GarbDressed") then
		return
	end
	if Garb.failed then
		plain(p)
		return
	end
	local key = p:GetAttribute("GarbMesh")
	if type(key) ~= "string" then
		return
	end
	local t = templates[key]
	if t then
		lay(p, t)
	elseif t == nil then
		if not waiting[key] then
			waiting[key] = {}
			table.insert(queue, key)
		end
		table.insert(waiting[key], p)
	end
end

local built, lost, busy = 0, 0, 0
local function one(key: string)
	busy += 1
	local ok, m = pcall(makeMesh, key)
	busy -= 1
	if ok and m then
		templates[key] = m
		built += 1
		Garb.ready = true
		for _, p in waiting[key] or {} do
			pcall(lay, p, m)
		end
	else
		templates[key] = false
		lost += 1
		if not ok then Garb.why = tostring(m) end
		if built == 0 and lost >= Garb.GIVE_UP then
			Garb.failed = true
			warn("[BitLeveling] garb: meshes can't be made here, plain parts show: " .. tostring(Garb.why))
			for _, list in waiting do
				for _, p in list do pcall(plain, p) end
			end
		end
	end
	waiting[key] = nil
end

-- FAR AWAY, LESS: a figure in full armour is a hundred meshes, and half are buckles, gems, studs and
-- thin trims nobody can see across a street. Past Garb.near studs the smallest aren't drawn, past
-- 2.2 times that the thin trims aren't either (client/Graphics sets it: Low, Medium, High)
Garb.near = 90
Garb.fine = {}
function Garb.grade(s: Vector3): number
	local a, b, c = s.X, s.Y, s.Z
	local area = a * b * c / math.max(1e-6, math.min(a, b, c)) -- (its biggest side)
	return if area < 0.6 then 2 elseif area < 1.6 then 1 else 0
end
local cursor = 1
-- (a slice of the list a call: all of it about twice a second)
function Garb.thin(eye: Vector3, n: number?)
	local list = Garb.fine
	for _ = 1, math.min(#list, n or math.max(40, #list // 30)) do
		if cursor > #list then cursor = 1 end
		local e = list[cursor]
		if not e then
			break
		end
		if not e.mesh.Parent or not e.part.Parent then
			list[cursor] = list[#list]
			list[#list] = nil
			continue
		end
		local d = (e.part.Position - eye).Magnitude
		local limit = Garb.near * (if e.grade == 2 then 1 else 2.2)
		-- (a figure in a picture on the screen is always near; a little slack so nothing flickers)
		local off = d > limit * (if e.off then 0.94 else 1) and e.part:IsDescendantOf(workspace)
		if off ~= e.off then
			e.off = off
			e.mesh.LocalTransparencyModifier = if off then 1 else 0
		end
		cursor += 1
	end
end

-- capes and coat tails swing: back as you run, up as you fall, a slow breath of wind standing still
local function swayStep(dt: number)
	local now = os.clock()
	local list = Garb.swaying
	for i = #list, 1, -1 do
		local e = list[i]
		local part: BasePart = e.part
		if not part.Parent or not e.weld.Parent then
			table.remove(list, i)
			continue
		end
		local v = part.AssemblyLinearVelocity
		local loc = part.CFrame:VectorToObjectSpace(v)
		-- (forward is -Z: running forward lifts the back of a cape; a front panel is pressed to the legs)
		local target = math.clamp(-loc.Z * 0.045 + math.max(0, -v.Y) * 0.02, if e.front then -0.05 else -0.08, if e.front then 0.06 else 1.1) * e.k
		target += (math.sin(now * 1.7 + e.seed) * 0.035 + math.sin(now * 3.1 + e.seed * 2) * 0.012 * (1 + math.abs(loc.Z) * 0.1)) * e.k
		e.vel += ((target - e.pitch) * 60 - e.vel * 9) * dt
		e.pitch += e.vel * dt
		local roll = math.clamp(loc.X * 0.02, -0.25, 0.25) * e.k
		e.weld.C0 = CFrame.new(0, e.top, 0) * CFrame.Angles(-e.pitch, 0, roll) * CFrame.new(0, -e.top, 0)
	end
end
Garb.swayStep = swayStep

-- one frame's building (also called by the tests)
function Garb.step()
	local t0 = os.clock()
	while #queue > 0 and busy < Garb.AT_ONCE and not Garb.failed and os.clock() - t0 < Garb.BUDGET do
		local key = table.remove(queue, 1) :: string
		task.spawn(one, key)
	end
end

function Garb.startClient()
	if Garb.started or not onClient() then
		return
	end
	Garb.started = true
	RunService.RenderStepped:Connect(function(dt)
		Garb.step()
		swayStep(math.min(dt, 1 / 20))
		local camera = workspace.CurrentCamera
		if camera then Garb.thin(camera.CFrame.Position) end
	end)
	for _, p in CollectionService:GetTagged(Garb.TAG) do
		Garb.dressPart(p)
	end
	CollectionService:GetInstanceAddedSignal(Garb.TAG):Connect(function(p)
		task.defer(Garb.dressPart, p)
	end)
end

function Garb.stats(): any
	return { built = built, failed = lost, queued = #queue, why = Garb.why }
end

return Garb
