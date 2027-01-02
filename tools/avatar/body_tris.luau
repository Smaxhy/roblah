--[[
	EVERY TRIANGLE SOMEBODY WEARS, in the world: real rigs (Hunter/R6Rig) with the meshes the game itself
	unpacks (Hunter/Garb, GarbFar, GarbWedges), for tools/avatar/body_fit.py to draw and to measure.
		lune run tools/avatar/body_tris -- <looks.json> <out>      -> out.json, out.bin
	looks.json: { { label, look, opts?, crown?, set?, far = 1|2?, near = triangles?, box = parts? } ... }  (as garb_scene's)
	out.json: a cell each: { label, parts = { { n, limb, garb, c, glow, t, at, nt, cf, s } } }; at: its first
	triangle in out.bin. A triangle there: three places, three normals, three shades (27 floats).
]]
local roblox: any = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local V3 = roblox.Vector3.new
local req = Loader.require
local Looks, R6Rig, Garb, GarbFar, GarbWedges = req(shared.Hunter.Looks), req(shared.Hunter.R6Rig), req(shared.Hunter.Garb), req(shared.Hunter.GarbFar), req(shared.Hunter.GarbWedges)
GarbFar.use(Garb.row, Garb.bend)
local args = {}
for _, a in process.args do
	if a ~= "--" then table.insert(args, a) end
end

local chunks, total = {}, 0
local shapes: { [string]: any } = {}
local function triangles(nt: number, each: (number) -> ({ any }, { any }, { any }))
	local b = buffer.create(nt * 108)
	local o = 0
	for t = 1, nt do
		local p, n, c = each(t)
		for _, set in { p, n } do
			for k = 1, 3 do
				local v = set[k]
				buffer.writef32(b, o, v.X) buffer.writef32(b, o + 4, v.Y) buffer.writef32(b, o + 8, v.Z)
				o += 12
			end
		end
		for k = 1, 3 do
			local v = c[k]
			buffer.writef32(b, o, v.R) buffer.writef32(b, o + 4, v.G) buffer.writef32(b, o + 8, v.B)
			o += 12
		end
	end
	table.insert(chunks, buffer.tostring(b))
	local at = total
	total += nt
	return at
end
local WHITE = roblox.Color3.new(1, 1, 1)
local BOX = { pos = {}, tri = { 1, 3, 2, 1, 4, 3, 5, 6, 7, 5, 7, 8, 1, 2, 6, 1, 6, 5, 4, 7, 3, 4, 8, 7, 1, 5, 8, 1, 8, 4, 2, 3, 7, 2, 7, 6 } }
for i, p in { { -1, -1, -1 }, { 1, -1, -1 }, { 1, 1, -1 }, { -1, 1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 } } do BOX.pos[i] = V3(p[1] / 2, p[2] / 2, p[3] / 2) end
local WEDGE = { pos = {}, tri = { 1, 2, 4, 1, 4, 3, 1, 5, 6, 1, 6, 2, 3, 4, 6, 3, 6, 5, 1, 3, 5, 2, 6, 4 } }
for i, p in { { -1, -1, -1 }, { 1, -1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { -1, 1, 1 }, { 1, 1, 1 } } do WEDGE.pos[i] = V3(p[1] / 2, p[2] / 2, p[3] / 2) end
local BALL = { pos = {}, tri = {} }
do
	local n, m = 12, 8
	for r = 0, m do
		for i = 0, n - 1 do
			local a, e = i / n * math.pi * 2, (r / m - 0.5) * math.pi
			table.insert(BALL.pos, V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)) * 0.5)
		end
	end
	for r = 0, m - 1 do
		for i = 0, n - 1 do
			local a, b, c, d = r * n + i + 1, r * n + (i + 1) % n + 1, (r + 1) * n + i + 1, (r + 1) * n + (i + 1) % n + 1
			for _, v in { a, c, b, b, c, d } do table.insert(BALL.tri, v) end
		end
	end
end
local ROD = { pos = {}, tri = {} } -- (along X)
do
	local n = 14
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		table.insert(ROD.pos, V3(-0.5, math.cos(a) / 2, math.sin(a) / 2))
		table.insert(ROD.pos, V3(0.5, math.cos(a) / 2, math.sin(a) / 2))
	end
	for i = 0, n - 1 do
		local a, b, c, d = i * 2 + 1, i * 2 + 2, (i + 1) % n * 2 + 1, (i + 1) % n * 2 + 2
		for _, v in { a, b, c, b, d, c } do table.insert(ROD.tri, v) end
		if i > 0 and i < n - 1 then
			for _, v in { 1, a, c, 2, d, b } do table.insert(ROD.tri, v) end
		end
	end
end
local function solid(p: any): any
	local sm = p:FindFirstChildWhichIsA("SpecialMesh")
	if sm then
		return if sm.MeshType.Name == "Sphere" then BALL elseif sm.MeshType.Name == "Cylinder" then ROD elseif sm.MeshType.Name == "Head" then BALL elseif sm.MeshType.Name == "Wedge" then WEDGE else BOX, sm.Scale
	end
	if p:IsA("WedgePart") then return WEDGE, nil end
	if p:IsA("Part") then
		if p.Shape.Name == "Ball" then return BALL, nil end
		if p.Shape.Name == "Cylinder" then return ROD, nil end
		if p.Shape.Name == "Wedge" then return WEDGE, nil end
	end
	return BOX, nil
end
local function list(c: any): { number }
	local out = {}
	for i, x in { c:GetComponents() } do out[i] = math.floor(x * 1e5 + 0.5) / 1e5 end
	return out
end
local function limbOf(p: any): any
	for _ = 1, 8 do
		if GarbFar.limbOf(p) then return GarbFar.limbOf(p) end
		local w = p:FindFirstChildWhichIsA("WeldConstraint") or p:FindFirstChildWhichIsA("Weld") or p:FindFirstChildWhichIsA("Motor6D")
		if not w or not w.Part0 or w.Part0 == p then return nil end
		p = w.Part0
		if table.find(GarbFar.LIMBS, p.Name) then return p end
	end
	return nil
end

local cells = {}
for _, e in serde.decode("json", fs.readFile(args[1])) do
	local look = table.clone(Looks.DEFAULT)
	if e.preset then look = Looks.applyPreset(look, e.preset) end
	if e.person then look = Looks.forPerson(e.person, nil, { civilian = true, crowd = true, mixed = true }) end
	if e.set then look = Looks.wearSet(look, Looks.gearSet(e.set[1], e.set[2], e.set[3])) end
	for k, v in e.look or {} do look[k] = v end
	local opts = e.opts or {}
	if opts.weapon == nil then opts.weapon = false end
	opts.npc = true
	opts.crown = e.crown
	local rig = R6Rig.build(look, opts)
	-- (diff: whose pieces are the accessories' own: what the same look has without them lacks)
	local own = e.own
	if e.diff then
		local has = {}
		local without = table.clone(opts)
		without.accessories, without.armorGear, without.bootsGear = nil, if e.diff == "armor" then nil else opts.armorGear, nil
		local bare = R6Rig.build(look, without)
		for _, p in bare:GetDescendants() do
			if p:IsA("BasePart") then has[p.Name] = true end
		end
		bare:Destroy()
		own = {}
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") and not has[p.Name] and not table.find(own, p.Name) then table.insert(own, p.Name) end
		end
	end
	local parts = {}
	local function solidPart(p: any, limb: string?)
		local m, scale = solid(p)
		local s = if scale then p.Size * scale else p.Size
		local cf = p.CFrame
		local pos = {}
		for i, v in m.pos do pos[i] = cf * (v * s) end
		local nt = #m.tri // 3
		local at = triangles(nt, function(t)
			local a, b, c = pos[m.tri[t * 3 - 2]], pos[m.tri[t * 3 - 1]], pos[m.tri[t * 3]]
			local n = (b - a):Cross(c - a)
			n = if n.Magnitude > 1e-9 then n.Unit else V3(0, 1, 0)
			return { a, b, c }, { n, n, n }, { WHITE, WHITE, WHITE }
		end)
		table.insert(parts, { n = p.Name, limb = limb, c = { p.Color.R, p.Color.G, p.Color.B }, glow = p.Material.Name == "Neon", t = p.Transparency, at = at, nt = nt, cf = list(cf), s = { s.X, s.Y, s.Z } })
	end
	local covered = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("GarbBody") then covered[GarbFar.limbOf(p).Name] = true end
	end
	local apart = nil
	if e.near then -- (woven, as near you: near = triangles)
		e.far = 1
		local read = GarbFar.read(rig)
		local lanes = GarbFar.near(read, if type(e.near) == "number" then e.near else GarbFar.NEAR.hunter)
		apart = true
		for _, lane in lanes do
			local m = GarbFar.weave(lane)
			local cf = read.limbs[lane.limb].CFrame
			local at = triangles(m.nt, function(t)
				local p, n, c = {}, {}, {}
				for k = 1, 3 do
					local i = m.tri[t * 3 - 3 + k]
					local h = m.col[i]
					p[k], n[k], c[k] = cf * m.pos[i], (cf - cf.Position) * m.nrm[i], roblox.Color3.fromRGB(h // 65536, h // 256 % 256, h % 256)
				end
				return p, n, c
			end)
			table.insert(parts, { n = "Near" .. lane.limb, limb = lane.limb, c = { 1, 1, 1 }, glow = lane.kind == "glow", t = 0, at = at, nt = m.nt, cf = list(cf), s = { 1, 1, 1 } })
		end
	elseif e.far then
		local read = GarbFar.read(rig)
		for limb, g in GarbFar.join(read, e.far) do
			for lane, m in g do
				local cf = read.limbs[limb].CFrame
				local at = triangles(m.nt, function(t)
					local p, c = {}, {}
					for k = 1, 3 do
						local i = m.tri[t * 3 - 3 + k]
						local h = m.col[i]
						p[k], c[k] = cf * m.pos[i], roblox.Color3.fromRGB(h // 65536, h // 256 % 256, h % 256)
					end
					local n = (p[2] - p[1]):Cross(p[3] - p[1])
					n = if n.Magnitude > 1e-9 then n.Unit else V3(0, 1, 0)
					return p, { n, n, n }, c
				end)
				table.insert(parts, { n = "Far" .. limb, limb = limb, c = { 1, 1, 1 }, glow = lane == 2, t = 0, at = at, nt = m.nt, cf = list(cf), s = { 1, 1, 1 } })
			end
		end
	elseif e.box then
		local box = GarbWedges.build(rig, e.box)
		for _, p in box:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.97 then solidPart(p, nil) end
		end
	end
	for _, p in rig:GetDescendants() do
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" then continue end
		local own = p.Parent == rig
		if own and covered[p.Name] then continue end
		local g = p:GetAttribute("GarbMesh")
		local limb = limbOf(p)
		local ln = if own and table.find(GarbFar.LIMBS, p.Name) then p.Name elseif limb then limb.Name else nil
		if type(g) == "string" then
			if (e.far or e.box) and not (apart and GarbFar.apart(p)) then continue end
			local tint = p:GetAttribute("GarbTint")
			local key = g .. (tint or "") .. (if tint then p.Color:ToHex() else "")
			local s = shapes[key]
			if s == nil then
				s = Garb.shape(g, nil, tint, p.Color) or false
				shapes[key] = s
			end
			local rec: any = { n = p.Name, limb = ln, garb = g, c = if tint then { 1, 1, 1 } else { p.Color.R, p.Color.G, p.Color.B }, glow = p.Material.Name == "Neon", t = p:GetAttribute("GarbClear") or 0, nt = 0, at = total, cf = list(p.CFrame), s = { p.Size.X, p.Size.Y, p.Size.Z } }
			if s then
				local cf, size = p.CFrame, p.Size
				local turn = cf - cf.Position
				local pos, nrm = {}, {}
				for i, v in s.pos do pos[i] = cf * (v * size) end
				for i, v in s.nrm do
					local n = V3(v.X / size.X, v.Y / size.Y, v.Z / size.Z)
					-- (the game's normals are the unit mesh's own, turned only: Roblox scales them like this)
					nrm[i] = turn * (if n.Magnitude > 1e-9 then n.Unit else V3(0, 1, 0))
					nrm[i] = turn * v
				end
				rec.nt = s.nt
				rec.at = triangles(s.nt, function(t)
					local o = (t - 1) * 12
					local a, b, c = buffer.readu32(s.tri, o) + 1, buffer.readu32(s.tri, o + 4) + 1, buffer.readu32(s.tri, o + 8) + 1
					if s.mirror then b, c = c, b end
					return { pos[a], pos[b], pos[c] }, { nrm[a], nrm[b], nrm[c] }, { s.col[a], s.col[b], s.col[c] }
				end)
			else
				rec.missing = true
			end
			table.insert(parts, rec)
		elseif p.Transparency < 0.97 and not ((e.far or e.box) and GarbFar.small(p)) then
			solidPart(p, ln)
			if p.Parent:IsA("Accessory") or p.Name:find("Weapon") then parts[#parts].other = true end
		end
	end
	table.insert(cells, { label = e.label or "", parts = parts, own = own, ctx = e.ctx, spot = e.spot, kind = e.kind })
	rig:Destroy()
end
fs.writeFile(args[2] .. ".json", serde.encode("json", cells))
fs.writeFile(args[2] .. ".bin", table.concat(chunks))
print(#cells .. " figures, " .. total .. " triangles")
