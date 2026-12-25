--!native
--!optimize 2
--[[
	GARB FAR: a figure as it's drawn from across the street. Up close a person in full armour is a
	hundred meshes and up to 35,000 triangles; with a full server and a crowd that is more than a
	laptop can draw. So past a few dozen studs what each limb wears (its body, clothes, trims, the
	hair and the face) is ONE mesh, in the colours it's worn in, made of simpler shapes packed for it
	(tools/blender/garb/lod.py, in Hunter/GarbPack):
		level 1, mid range   about a quarter of the triangles: stitches, folds, studs and hair-thin
		                     lines are gone; what glows is a second mesh
		level 2, far         under a tenth: the masses, the broad trims, the hair, the eyes
		level 3, a crowd     a block a limb, the hair, the outline's big shapes (Low and Medium)
	A figure goes from about a hundred draws to six or so.

	This is the geometry only (plain data, so tests and tools run it); Hunter/GarbClient decides who
	is drawn how, and builds the meshes a little at a time.
		GarbFar.read(model) -> look      what the rig wears, from the tagged parts it carries
		GarbFar.key(look, level)         the same for two people dressed alike: they share the meshes
		GarbFar.join(look, level, breathe?) -> { limb = { mesh, glow } }, each { pos, col, tri, nt, mid, size }
]]
local KitCodec = require(script.Parent:WaitForChild("KitCodec"))
local function garb(): any return (require :: any)(script.Parent:WaitForChild("Garb")) end

local GarbFar = {}

local V3 = Vector3.new
local readu8, readu16 = buffer.readu8, buffer.readu16

local index: any = nil
local function pack(): any
	if index == nil then
		local ok, idx = pcall(function()
			return (require :: any)(script.Parent:FindFirstChild("GarbPack"))
		end)
		index = if ok and type(idx) == "table" then idx else {}
	end
	return index
end
local PackParts = (require :: any)(script.Parent:WaitForChild("PackParts"))
local gone: boolean? = nil
local function away(): boolean
	if gone == nil then
		local ok, v = pcall(function()
			return PackParts.away(script.Parent:FindFirstChild("GarbPack"))
		end)
		gone = ok and v
	end
	return gone == true
end
local modules: { [string]: any } = {}
local function text(key: string, mod: string, size: number?): string?
	if away() then
		return PackParts.text("GarbPack", mod, key, size)
	end
	if modules[mod] == nil then
		local ok, d = pcall(function()
			return (require :: any)((script.Parent:FindFirstChild("GarbPack") :: any):FindFirstChild(mod))
		end)
		modules[mod] = if ok and type(d) == "table" then d else false
	end
	return modules[mod] and modules[mod][key] or nil
end

function GarbFar.has(name: string): boolean
	local far = pack().far
	return far ~= nil and far[name] ~= nil
end
-- the triangles of a piece at a level (0 when it's left out there)
function GarbFar.count(name: string, level: number): number
	local far = pack().far
	local row = far and far[name]
	return if row and row[level + 1] then row[level + 1][4] else 0
end

-- ── the simple shapes a part can be (a face's ovals and bars, plain hair) ─────
export type Far = { nv: number, nt: number, x: { number }, y: { number }, z: { number }, col: { number }, tri: { number } }
local function solid(points: { { number } }, tri: { number }): Far
	local x, y, z, col = {}, {}, {}, {}
	for i, p in points do
		x[i], y[i], z[i], col[i] = p[1], p[2], p[3], 0xFFFF
	end
	return { nv = #points, nt = #tri // 3, x = x, y = y, z = z, col = col, tri = tri }
end
local PRIMS: { [string]: Far } = {}
do
	PRIMS.box = solid(
		{ { -0.5, -0.5, -0.5 }, { 0.5, -0.5, -0.5 }, { 0.5, 0.5, -0.5 }, { -0.5, 0.5, -0.5 }, { -0.5, -0.5, 0.5 }, { 0.5, -0.5, 0.5 }, { 0.5, 0.5, 0.5 }, { -0.5, 0.5, 0.5 } },
		{ 1, 3, 2, 1, 4, 3, 5, 6, 7, 5, 7, 8, 1, 2, 6, 1, 6, 5, 4, 7, 3, 4, 8, 7, 1, 5, 8, 1, 8, 4, 2, 3, 7, 2, 7, 6 }
	)
	-- (a wedge: its slope runs from the bottom at the front to the top at the back)
	PRIMS.wedge = solid(
		{ { -0.5, -0.5, -0.5 }, { 0.5, -0.5, -0.5 }, { -0.5, -0.5, 0.5 }, { 0.5, -0.5, 0.5 }, { -0.5, 0.5, 0.5 }, { 0.5, 0.5, 0.5 } },
		{ 1, 2, 4, 1, 4, 3, 1, 5, 6, 1, 6, 2, 3, 4, 6, 3, 6, 5, 1, 3, 5, 2, 6, 4 }
	)
	PRIMS.bar = solid({ { -0.5, -0.5, -0.5 }, { 0.5, -0.5, -0.5 }, { 0.5, 0.5, -0.5 }, { -0.5, 0.5, -0.5 } }, { 1, 3, 2, 1, 4, 3 })
	local pts, tri = {}, {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		pts[i + 1] = { math.cos(a) * 0.5, math.sin(a) * 0.5, -0.5 }
	end
	for i = 2, 7 do
		for _, v in { 1, i + 1, i } do table.insert(tri, v) end
	end
	PRIMS.oval = solid(pts, tri)
	pts, tri = { { 0, 0.5, 0 }, { 0, -0.5, 0 } }, {}
	for r = 1, 2 do
		local la = (if r == 1 then 1 else -1) * math.pi * 0.14
		for i = 0, 5 do
			local a = (i + r * 0.5) / 6 * math.pi * 2
			table.insert(pts, { math.cos(a) * math.cos(la) * 0.5, math.sin(la) * 0.5, math.sin(a) * math.cos(la) * 0.5 })
		end
	end
	for i = 0, 5 do
		local a, b, c, d = 3 + i, 3 + (i + 1) % 6, 9 + i, 9 + (i + 1) % 6
		for _, v in { 1, b, a, a, b, c, b, d, c, 2, c, d } do table.insert(tri, v) end
	end
	PRIMS.ball = solid(pts, tri)
end

-- ── a packed far shape ────────────────────────────────────────────────────────
local shapes: { [string]: any } = {}
function GarbFar.shape(name: string, level: number, breathe: (() -> ())?): Far?
	if PRIMS[name] then
		return PRIMS[name]
	end
	if level == 3 then
		local r = pack().far and pack().far[name]
		if not (r and r[4]) then level = 2 end
	end
	local k = name .. "@" .. level
	local s = shapes[k]
	if s ~= nil then
		return s or nil
	end
	local far = pack().far
	local row = far and far[name]
	local e = row and row[level + 1]
	local t = e and text(k, row[1], e[1])
	if not e or not t then
		if not (e and away()) then
			shapes[k] = false -- (one that's still with the server may come later)
		end
		return nil
	end
	local b = KitCodec.inflate(KitCodec.fromText(t), e[1], e[2], breathe)
	local nv, nt = readu16(b, 0), readu16(b, 2)
	local x, y, z, col, tri = table.create(nv), table.create(nv), table.create(nv), table.create(nv), table.create(nt * 3)
	for i = 0, nv - 1 do
		x[i + 1] = (readu8(b, 4 + i) / 255 - 0.5) * 1.125
		y[i + 1] = (readu8(b, 4 + nv + i) / 255 - 0.5) * 1.125
		z[i + 1] = (readu8(b, 4 + nv * 2 + i) / 255 - 0.5) * 1.125
		col[i + 1] = readu16(b, 4 + nv * 3 + i * 2)
	end
	local at = 4 + nv * 5
	for i = 0, nt * 3 - 1 do
		tri[i + 1] = (if nv < 256 then readu8(b, at + i) else readu16(b, at + i * 2)) + 1
	end
	local out = { nv = nv, nt = nt, x = x, y = y, z = z, col = col, tri = tri }
	shapes[k] = out
	return out
end

-- ── what a rig wears ──────────────────────────────────────────────────────────
GarbFar.LIMBS = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local LIMB: { [string]: boolean } = {}
for _, n in GarbFar.LIMBS do LIMB[n] = true end

-- the limb a part of the rig is welded to
function GarbFar.limbOf(p: Instance): BasePart?
	for _, w in p:GetChildren() do
		if w:IsA("WeldConstraint") or w:IsA("Weld") then
			local a = (w :: any).Part0
			if a and a ~= p and LIMB[a.Name] then
				return a
			end
		end
	end
	return nil
end

export type Bit = { part: BasePart, limb: string, shape: string, flip: boolean, fem: boolean, cf: CFrame, size: Vector3, color: Color3, glow: boolean, face: string?, tint: string? }
export type Look = { bits: { Bit }, limbs: { [string]: BasePart } }

-- the plain face and the hair, which a joined mesh draws itself
function GarbFar.small(p: Instance): boolean
	return p.Name == "FaceBit" or string.sub(p.Name, 1, 4) == "Hair"
end

local function round(v: number): number
	return math.floor(v * 100 + 0.5) / 100
end

function GarbFar.read(model: Instance): Look
	local bits: { Bit } = {}
	local limbs: { [string]: BasePart } = {}
	local kids = model:GetChildren()
	for _, p in kids do
		if LIMB[p.Name] and p:IsA("BasePart") then
			limbs[p.Name] = p
		end
	end
	-- (a sculpted haircut stands in for the plain pieces under it: Hunter/R6Rig's HairShell)
	local shell = model:FindFirstChild("HairShell")
	for _, p in kids do
		if not p:IsA("BasePart") or limbs[p.Name] == p then
			continue
		end
		local mesh = p:GetAttribute("GarbMesh")
		local shape, flip, fem, face = nil, false, false, nil
		if type(mesh) == "string" then
			if (p:GetAttribute("GarbClear") or 0) >= 0.35 then
				continue
			end
			shape = string.match(mesh, "^([^~]+)")
			flip = string.find(mesh, "~m", 1, true) ~= nil
			fem = string.find(mesh, "~f", 1, true) ~= nil
		elseif p.Name == "FaceBit" then
			if p.Transparency > 0.5 and not p:GetAttribute("KitHidden") then
				continue
			end
			face = tostring(p:GetAttribute("FaceKind"))
			shape = if p:FindFirstChildWhichIsA("SpecialMesh") then "oval" else "bar"
		elseif GarbFar.small(p) then
			if p:IsA("MeshPart") or p:GetAttribute("KitRole") then
				continue -- (the kit's own mesh over it)
			end
			local style = p:GetAttribute("MeshStyle") or p:GetAttribute("MeshRole")
			if type(style) == "string" and GarbFar.has(style) then
				shape = style
			elseif shell and p:GetAttribute("CoveredBy") then
				continue
			elseif p:IsA("WedgePart") then
				shape = "wedge"
			else
				shape = if p:FindFirstChildWhichIsA("SpecialMesh") or (p :: any).Shape == Enum.PartType.Ball then "ball" else "box"
			end
		else
			continue
		end
		local limb = GarbFar.limbOf(p)
		if shape and limb and limbs[limb.Name] == limb then
			table.insert(bits, {
				part = p, limb = limb.Name, shape = shape :: string, flip = flip, fem = fem, cf = limb.CFrame:ToObjectSpace(p.CFrame),
				size = p.Size, color = p.Color, glow = p.Material == Enum.Material.Neon, face = face, tint = p:GetAttribute("GarbTint"),
			})
		end
	end
	return { bits = bits, limbs = limbs }
end

function GarbFar.key(look: Look, level: number): string
	local t = table.create(#look.bits)
	for i, b in look.bits do
		local c, s, p = b.color, b.size, b.cf.Position
		t[i] = b.shape .. (b.tint or "") .. (if b.flip then "~" else "") .. (if b.glow then "*" else "") .. b.limb:sub(1, 1)
			.. string.format("%02x%02x%02x", c.R * 255, c.G * 255, c.B * 255)
			.. "," .. round(s.X) .. "," .. round(s.Y) .. "," .. round(s.Z) .. "," .. round(p.X) .. "," .. round(p.Y) .. "," .. round(p.Z)
	end
	table.sort(t)
	return level .. "|" .. table.concat(t, ";")
end

-- everything a look needs at a level, asked for in one go and waited for -> is it all here?
function GarbFar.fetch(look: Look, level: number, prio: number?): boolean
	if not away() then
		return true
	end
	local far = pack().far or {}
	local rows, seen = {}, {}
	local function add(name: string, lv: number)
		local row = far[name]
		if PRIMS[name] or not row then
			return
		end
		local at = if lv == 3 and not row[4] then 2 else lv
		local k = name .. "@" .. at
		if row[at + 1] and shapes[k] == nil and not seen[k] then
			seen[k] = true
			table.insert(rows, { row[1], k, row[at + 1][1] })
		end
	end
	for _, b in look.bits do
		add(b.shape, level)
		if level == 3 then
			add(b.shape, 2) -- (what a block stands for is measured on it)
		end
	end
	PackParts.want("GarbPack", rows, prio)
	local all = true
	for _, r in rows do
		all = PackParts.text("GarbPack", r[1], r[2], r[3], prio) ~= nil and all
	end
	return all
end

-- ── joined, a limb at a time ──────────────────────────────────────────────────
export type Joined = { pos: { Vector3 }, col: { number }, tri: { number }, nt: number, mid: Vector3, size: Vector3 }
-- the face's parts worth a pixel far away
local FAR_FACE = { white = true, iris = true, pupil = true, mark = true, glow = true, brow = true }

local rowOf: any, bend: any = nil, nil
-- (from Hunter/Garb: a slot's row in the index, and the feminine figure's bend)
function GarbFar.use(row: (string) -> any, bender: (number) -> (number, number))
	rowOf, bend = row, bender
end

-- LEVEL 3, for a crowd on a weak device: a block a limb in the clothes' colour, the hair or the hat,
-- and the few big shapes that make the outline (a coat's skirt, a cape, great shoulders)
-- (a sleeve, a jacket, trousers: what goes round most of its limb is a block in its colour)
local covers: { [string]: number } = {}
local function cover(shape: string): number
	local c = covers[shape]
	if not c then
		c = 0
		local s = GarbFar.shape(shape, 2)
		for t = 1, if s then s.nt * 3 else 0, 3 do
			local a, b2, d = s.tri[t], s.tri[t + 1], s.tri[t + 2]
			local p = V3(s.x[a], s.y[a], s.z[a])
			c += (V3(s.x[b2], s.y[b2], s.z[b2]) - p):Cross(V3(s.x[d], s.y[d], s.z[d]) - p).Magnitude / 2
		end
		covers[shape] = c
	end
	return c
end
local function wraps(b: Bit): boolean
	local s, p = b.size, b.cf.Position
	local w = if b.limb == "Torso" then 2 else 1
	return s.Y > 1.1 and s.Y < 2.4 and math.abs(p.Y) < 0.55 and s.X > 0.72 * w and s.X < 1.5 * w and s.Z > 0.72 and s.Z < 1.7
		and math.abs(p.X) < 0.3 and math.abs(p.Z) < 0.2 and cover(b.shape) > 2.2 -- (of a box's 6: not a strap or a trim)
end

local BARE: { [string]: boolean } = {}
for _, n in { "undercut", "mohawk", "topknot", "liberty", "curly_fade", "high_top", "frohawk", "locs_hawk", "viking", "swept_undercut", "undercut_tail", "undercut_long", "comb_over", "flat_top", "crew", "french_crop", "curly_undercut", "locs_side", "cornrows", "cornrow_tail" } do BARE["hair_" .. n .. ".main"] = true end
local FAR_EYES = { ["fk_war_mask.main"] = true, ["fk_war_hand.main"] = true }
local function masses(look: Look): ({ [Bit]: boolean }, { [Bit]: boolean }, { Bit })
	local keep: { [Bit]: boolean } = {}
	local blocks: { [Bit]: boolean } = {}
	local more: { Bit } = {}
	local hood = false -- (under a hood or a helmet nobody sees the crown)
	for _, b in look.bits do
		if b.limb == "Head" and string.sub(b.shape, 1, 2) == "h_" and math.min(b.size.X, b.size.Y, b.size.Z) > 0.95 then hood = true end
	end
	local byLimb: { [string]: { Bit } } = {}
	for _, b in look.bits do
		local s = b.size
		local wide = s.X * s.Y + s.Z * s.Y
		if string.sub(b.shape, 1, 5) == "body_" then
			keep[b] = string.sub(b.shape, -5) ~= "under"
		elseif b.face then
			keep[b] = b.face == "pupil" -- (two eyes: it's somebody)
		elseif string.sub(b.shape, 1, 1) == "f" and string.sub(b.shape, 3, 3) == "_" then
			keep[b] = FAR_EYES[b.shape] or (string.sub(b.shape, 1, 3) == "fe_" and string.sub(b.shape, -5) == ".dark")
		elseif b.limb == "Head" then
			keep[b] = wide > 0.7
			if string.find(b.shape, "hair_", 1, true) == 1 and wide > 2 and not hood and not BARE[b.shape] then
				-- (the hair is thin that far off: the crown under it in its colour)
				local crown = table.clone(b)
				crown.shape, crown.cf, crown.size, crown.flip, crown.fem = "box", CFrame.new(0, 0.27, 0.13), V3(1.22, 0.72, 1.08), false, false
				table.insert(more, crown)
			end
		elseif wraps(b) then
			keep[b] = true
			blocks[b] = true
		elseif wide > 1.6 then
			byLimb[b.limb] = byLimb[b.limb] or {}
			table.insert(byLimb[b.limb], b)
		end
	end
	for _, l in byLimb do
		table.sort(l, function(a, b)
			local p, q = a.size, b.size
			return p.X * p.Y * p.Z > q.X * q.Y * q.Z
		end)
		for i = 1, math.min(2, #l) do keep[l[i]] = true end
	end
	return keep, blocks, more
end

function GarbFar.join(look: Look, level: number, breathe: (() -> ())?): { [string]: { Joined? } }
	local out: any = {}
	local worth: any, blocks: any = nil, nil
	local bits = look.bits
	if level == 3 then
		local keep, block, more = masses(look)
		worth, blocks = keep, block
		if #more > 0 then
			bits = table.clone(bits)
			for _, b in more do
				table.insert(bits, b)
				keep[b] = true
			end
		end
	end
	for _, b in bits do
		if worth and not worth[b] then
			continue
		end
		if b.face and level >= 2 and (not FAR_FACE[b.face] or b.size.X * b.size.Y < 0.008) then
			continue
		end
		-- (a mouth, a freckle: under a pixel there)
		if level >= 2 and b.size.X * b.size.Y < 0.012 and string.sub(b.shape, 1, 1) == "f" and string.sub(b.shape, 3, 3) == "_" then
			continue
		end
		local block = worth ~= nil and (blocks[b] or string.sub(b.shape, 1, 5) == "body_")
		local s = GarbFar.shape(if block then "box" else b.shape, level, breathe)
		if not s then
			continue
		end
		if breathe then breathe() end
		local g = out[b.limb]
		if not g then
			g = {}
			out[b.limb] = g
		end
		local lane = if b.glow and level == 1 then 2 else 1
		local m = g[lane]
		if not m then
			m = { pos = {}, col = {}, tri = {}, nt = 0, lo = V3(math.huge, math.huge, math.huge), hi = V3(-math.huge, -math.huge, -math.huge) }
			g[lane] = m
		end
		local e = if b.fem and rowOf and not block then rowOf(b.shape) else nil
		local fem = e ~= nil and e[13] ~= nil
		local flip = if b.flip then -1 else 1
		local sx, sy, sz = b.size.X, b.size.Y, b.size.Z
		if string.sub(b.shape, 1, 5) == "body_" then
			-- (the skin under simplified clothes: drawn in a little, so it never comes through them)
			sx, sz = sx * 0.92, sz * 0.92
		end
		local cr, cg, cb = b.color.R * 255, b.color.G * 255, b.color.B * 255
		if b.glow and level >= 2 then
			-- (joined with the cloth it can't shine: a touch brighter instead)
			cr, cg, cb = cr + (255 - cr) * 0.25, cg + (255 - cg) * 0.25, cb + (255 - cb) * 0.25
		end
		local hair = not block and string.sub(b.shape, 1, 5) == "hair_"
		local mode, second = nil, nil
		local tintAt: any = nil
		if hair and b.tint then
			mode, second = garb().tintOf(b.tint)
			tintAt = garb().tintAt
		end
		local base = #m.pos
		local lo, hi = m.lo, m.hi
		local pos, col, tri = m.pos, m.col, m.tri
		for i = 1, s.nv do
			local x, y, z = s.x[i], s.y[i], s.z[i]
			if fem then
				local py = e[8] + y * e[11]
				local kx, kz = bend(py)
				x, y, z = ((e[7] + x * e[10]) * kx - e[13]) / e[16], (py - e[14]) / e[17], ((e[9] + z * e[12]) * kz - e[15]) / e[18]
			end
			local at = b.cf * V3(x * flip * sx, y * sy, z * sz)
			pos[base + i] = at
			lo, hi = lo:Min(at), hi:Max(at)
			local c = s.col[i]
			if hair then
				-- (a haircut's paint: its shade, how much of a tip, whether of a streak: Hunter/Garb)
				local k, w = (c // 2048) / 31, 0
				if mode and second then
					w = tintAt(mode, at.X, at.Y, at.Z, b.cf.Position.Y - sy / 2, b.cf.Position.Y + sy / 2, (c // 32 % 64) / 63, if c % 32 > 15 then 1 else 0)
				end
				local r2, g2, b2 = cr, cg, cb
				if w > 0 then
					r2, g2, b2 = cr + ((second :: Color3).R * 255 - cr) * w, cg + ((second :: Color3).G * 255 - cg) * w, cb + ((second :: Color3).B * 255 - cb) * w
				end
				col[base + i] = (r2 * k // 4 * 4) * 65536 + (g2 * k // 4 * 4) * 256 + (b2 * k // 4 * 4)
				continue
			end
			-- (5, 6 and 5 bits of shade over the part's colour; steps of 4, so the mesh has few tints)
			local r = cr * (c // 2048) / 31 // 4 * 4
			local gg = cg * (c // 32 % 64) / 63 // 4 * 4
			local bb = cb * (c % 32) / 31 // 4 * 4
			col[base + i] = r * 65536 + gg * 256 + bb
		end
		m.lo, m.hi = lo, hi
		local n = #tri
		for t = 1, s.nt * 3, 3 do
			local a, bb, c = s.tri[t], s.tri[t + 1], s.tri[t + 2]
			if b.flip then bb, c = c, bb end
			tri[n + t], tri[n + t + 1], tri[n + t + 2] = base + a, base + bb, base + c
		end
		m.nt += s.nt
	end
	for _, g in out do
		for lane = 1, 2 do
			local m = g[lane]
			if m then
				m.mid = (m.lo + m.hi) / 2
				m.size = (m.hi - m.lo):Max(V3(0.01, 0.01, 0.01))
			end
		end
	end
	return out
end

-- how many triangles a look is at a level (for the tests and tools)
function GarbFar.triangles(look: Look, level: number): number
	local n = 0
	for _, g in GarbFar.join(look, level) do
		for lane = 1, 2 do
			if g[lane] then n += (g[lane] :: any).nt end
		end
	end
	return n
end

return GarbFar
