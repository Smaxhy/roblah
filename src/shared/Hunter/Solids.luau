--!optimize 2
--[[
	A MESH AS ROBLOX'S OWN SHAPES (BitLeveling). tools/blender/fit_solids.py turns any mesh into a short
	list of blocks, balls (drawn out long too), rods, wedges and corner wedges, what counts most first, and
	packs it into a few hundred bytes. This file reads such a list and stands it up. Nothing here needs a
	permission or an upload: it is what stands there where a place may not build meshes, while a mesh is
	still coming, and far off.

		Solids.list(buf, at?)          -> list, next      a packed list out of a buffer (at: its first byte)
		Solids.of(module, name)        -> list?           out of a module FS.write made; read once, then kept
		Solids.take(list, most)        -> list            what counts most: eyes, teeth and edges always
		Solids.build(list, opts)       -> parts, folder?  the parts, welded to what they belong to

	A solid is { shape = "Block" | "Ball" | "Cylinder" | "Wedge" | "CornerWedge", size = Vector3, cframe = CFrame,
	paint = number, colour = Color3?, look = "" | "glow" | "clear" | "metal" | "wood" | "stone" | "cloth",
	clear = number, tone = number, group = number, keep = boolean }. colour is nil where the list was packed
	without its colours: then opts.colour says what paint number `paint` is.

	opts    parent    where they go
	        weldTo    the part that carries them; or a table: group number -> part (a monster's joints)
	        at        their origin as seen from that part (CFrame; or a table by group). Without weldTo: in the world
	        scale     a number, or a Vector3 for something stretched (default 1)
	        most      no more than this many (Solids.take)
	        colour    function(solid) -> Color3?, Enum.Material?, transparency?     nil: as packed
	        anchored  true for what never moves: then nothing is welded
	        shadow    solids whose two longer sides are at least this many studs cast a shadow (default: none does)
	        folder    a name: they come in a Folder of that name, which is returned too
	        name      the parts' name (default "Solid")
]]
local Solids = {}

local V3 = Vector3.new
local readu8, readu16, readi16, readu32, readf32 = buffer.readu8, buffer.readu16, buffer.readi16, buffer.readu32, buffer.readf32

Solids.SHAPES = { "Block", "Ball", "Cylinder", "Wedge", "CornerWedge" }
Solids.LOOKS = { "", "glow", "clear", "metal", "wood", "stone", "cloth" }
local MATERIAL: { [string]: Enum.Material } = {
	glow = Enum.Material.Neon,
	metal = Enum.Material.Metal,
	wood = Enum.Material.Wood,
	stone = Enum.Material.Slate,
	cloth = Enum.Material.Fabric,
}

export type Solid = { shape: string, size: Vector3, cframe: CFrame, paint: number, colour: Color3?, look: string, clear: number, tone: number, group: number, keep: boolean }

-- a brightness on a colour: darker toward a cool shade, lighter toward a warm white (the kits' own rule)
local function shade(r: number, g: number, b: number, t: number): Color3
	if t <= 1 then
		local k = 1 - t
		r, g, b = r * (1 - 1.08 * k), g * (1 - 1.04 * k), b * (1 - 0.90 * k)
	else
		local k = math.min(1, (t - 1) * 1.15)
		r, g, b = r + (1 - r) * k, g + (0.98 - g) * k, b + (0.92 - b) * k
	end
	return Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
end
Solids.shade = shade

local ROOT = 0.70710678 / 511
local function turn(n: number): (number, number, number, number)
	local a = (bit32.extract(n, 20, 10) - 512) * ROOT
	local b = (bit32.extract(n, 10, 10) - 512) * ROOT
	local c = (bit32.extract(n, 0, 10) - 512) * ROOT
	local d = math.sqrt(math.max(0, 1 - a * a - b * b - c * c))
	local i = bit32.rshift(n, 30)
	if i == 0 then
		return d, a, b, c
	elseif i == 1 then
		return a, d, b, c
	elseif i == 2 then
		return a, b, d, c
	end
	return a, b, c, d
end

-- the other one of a pair: the first, mirrored across X
local function mirrored(s: Solid, group: number): Solid
	local p = table.clone(s)
	p.group = group
	local cf = s.cframe
	local at, x, y, z = cf.Position, cf.XVector, cf.YVector, cf.ZVector
	local function m(v: Vector3): Vector3
		return V3(-v.X, v.Y, v.Z)
	end
	if s.shape == "CornerWedge" then
		-- (its mirror image is itself, turned a quarter: X and Z change places)
		p.cframe = CFrame.fromMatrix(m(at), -m(z), m(y), -m(x))
		p.size = V3(s.size.Z, s.size.Y, s.size.X)
	else
		p.cframe = CFrame.fromMatrix(m(at), -m(x), m(y), m(z))
	end
	return p
end

function Solids.list(buf: buffer, at: number?): ({ Solid }, number)
	local o = at or 0
	local version, flags, n, step = readu8(buf, o), readu8(buf, o + 1), readu16(buf, o + 2), readf32(buf, o + 4)
	assert(version == 1, "a list of solids made by another fit_solids.py")
	o += 8
	local inks = nil
	if bit32.band(flags, 1) ~= 0 then
		inks = {}
		local k = readu8(buf, o)
		o += 1
		for i = 1, k do
			inks[i] = { readu8(buf, o) / 255, readu8(buf, o + 1) / 255, readu8(buf, o + 2) / 255, Solids.LOOKS[readu8(buf, o + 3) + 1] or "", readu8(buf, o + 4) / 255 }
			o += 5
		end
	end
	local kinds, paints = o, o + n
	o += 2 * n
	local tones = nil
	if bit32.band(flags, 2) ~= 0 then
		tones = o
		o += n
	end
	local groups, twins = o, o + n
	o += n
	for i = 0, n - 1 do
		if bit32.band(readu8(buf, kinds + i), 16) ~= 0 then
			o += 1
		end
	end
	local mid = o
	local size = mid + 6 * n
	local turns = size + 6 * n
	local out: { Solid } = {}
	for i = 0, n - 1 do
		local k = readu8(buf, kinds + i)
		local paint = readu8(buf, paints + i)
		local tone = if tones then readu8(buf, tones + i) / 126 else 1
		local ink = inks and inks[paint + 1]
		local x, y, z, w = turn(readu32(buf, turns + 4 * i))
		local s: Solid = {
			shape = Solids.SHAPES[bit32.band(k, 7) + 1] or "Block",
			size = V3(readu16(buf, size + 2 * i), readu16(buf, size + 2 * (n + i)), readu16(buf, size + 2 * (2 * n + i))) * step,
			cframe = CFrame.new(readi16(buf, mid + 2 * i) * step, readi16(buf, mid + 2 * (n + i)) * step, readi16(buf, mid + 2 * (2 * n + i)) * step, x, y, z, w),
			paint = paint,
			colour = if ink then shade(ink[1], ink[2], ink[3], tone) else nil,
			look = if ink then ink[4] else "",
			clear = if ink then ink[5] else 0,
			tone = tone,
			group = readu8(buf, groups + i),
			keep = bit32.band(k, 8) ~= 0,
		}
		table.insert(out, s)
		if bit32.band(k, 16) ~= 0 then
			table.insert(out, mirrored(s, readu8(buf, twins)))
			twins += 1
		end
	end
	return out, turns + 4 * n
end

local kept: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
function Solids.of(module: any, name: string): { Solid }?
	local rows = if typeof(module) == "Instance" then require(module) :: any else module
	local row = rows and rows[name]
	if not row then
		return nil
	end
	local mine = kept[rows]
	if not mine then
		mine = {}
		kept[rows] = mine
	end
	local l = mine[name]
	if not l then
		local Codec = require(script.Parent:WaitForChild("KitCodec")) :: any
		l = Solids.list(Codec.inflate(Codec.fromText(row[3]), row[1], row[2]))
		mine[name] = l
	end
	return l
end

function Solids.take(list: { Solid }, most: number?): { Solid }
	if not most or #list <= most then
		return list
	end
	local must = 0
	for _, s in list do
		if s.keep then
			must += 1
		end
	end
	must = math.min(must, most // 2)
	local room, out = most - must, {}
	for _, s in list do
		if s.keep and must > 0 then
			must -= 1
			table.insert(out, s)
		elseif not s.keep and room > 0 then
			room -= 1
			table.insert(out, s)
		end
	end
	return out
end

local SMOOTH = Enum.SurfaceType.Smooth
-- one solid as a part, where it belongs, held by nothing yet
function Solids.part(s: Solid, size: Vector3): BasePart
	local p = Instance.new("Part")
	size = V3(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z))
	if s.shape == "Ball" then
		local a, b = math.min(size.X, size.Y, size.Z), math.max(size.X, size.Y, size.Z)
		if b <= a * 1.06 then
			p.Shape = Enum.PartType.Ball
		else
			-- (a Ball part is always round: a longer one is a block that wears a ball)
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	elseif s.shape ~= "Block" then
		p.Shape = (Enum.PartType :: any)[s.shape]
	end
	p.Size = size
	p.TopSurface, p.BottomSurface = SMOOTH, SMOOTH
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.CastShadow = false
	return p
end

-- a solid stretched more one way than another. Its longest side goes where the stretch takes it, and it stays as thick as
-- it is across that. (Each side used to grow by itself: a strand that leaned a little in a rope pulled out to a hundred and
-- seventy studs came out as a sheet a hundred and fifty wide, from wall to wall)
local function stretched(size: Vector3, cf: CFrame, k: Vector3): (Vector3, CFrame)
	local ax = { cf.XVector, cf.YVector, cf.ZVector }
	local v = { ax[1] * size.X * k, ax[2] * size.Y * k, ax[3] * size.Z * k }
	local at = CFrame.new(cf.Position * k)
	local a = if v[1].Magnitude >= v[2].Magnitude and v[1].Magnitude >= v[3].Magnitude then 1 elseif v[2].Magnitude >= v[3].Magnitude then 2 else 3
	local b, c = a % 3 + 1, (a + 1) % 3 + 1
	if v[c].Magnitude > v[b].Magnitude then
		b, c = c, b
	end
	local long = v[a].Magnitude
	if long < 1e-4 then
		return size, at * cf.Rotation
	end
	local u = v[a] / long
	local side = v[b] - u * v[b]:Dot(u)
	local wide = side.Magnitude
	if wide < 1e-4 then
		return V3(size.X * (ax[1] * k).Magnitude, size.Y * (ax[2] * k).Magnitude, size.Z * (ax[3] * k).Magnitude), at * cf.Rotation
	end
	local w = side / wide
	local n = u:Cross(w)
	if n:Dot(ax[c]) < 0 then
		n = -n
	end
	local out, len = {}, {}
	out[a], out[b], out[c] = u, w, n
	len[a], len[b], len[c] = long, wide, math.abs(v[c]:Dot(n))
	return V3(len[1], len[2], len[3]), at * CFrame.fromMatrix(Vector3.zero, out[1], out[2], out[3])
end
function Solids.build(list: { Solid }, opts: any): ({ BasePart }, Instance?)
	local o = opts or {}
	local parent = o.parent
	local folder = nil
	if o.folder then
		folder = Instance.new("Folder")
		folder.Name = o.folder
	end
	local k = o.scale or 1
	local even = type(k) == "number"
	local hosts, ats = typeof(o.weldTo) == "table", typeof(o.at) == "table"
	local out: { BasePart } = {}
	for _, s in Solids.take(list, o.most) do
		local host = if hosts then o.weldTo[s.group] else o.weldTo
		if hosts and not host then
			continue
		end
		local cf, size = s.cframe, s.size
		if even then
			if k ~= 1 then
				cf, size = CFrame.new(cf.Position * k) * cf.Rotation, size * k
			end
		else
			size, cf = stretched(size, cf, k)
		end
		local p = Solids.part(s, size)
		p.Name = o.name or "Solid"
		local colour, material, clear = s.colour, MATERIAL[s.look] or Enum.Material.SmoothPlastic, s.clear
		if o.colour then
			local c, m, t = o.colour(s)
			colour, material, clear = c or colour, m or material, t or clear
		end
		if colour then
			p.Color = colour
		end
		p.Material = material
		if clear > 0 then
			p.Transparency = clear
		end
		if o.shadow then
			local a, b, c = size.X, size.Y, size.Z
			p.CastShadow = a + b + c - math.min(a, b, c) >= 2 * o.shadow
		end
		local at = if ats then o.at[s.group] else o.at
		if at then
			cf = at * cf
		end
		if host then
			p.CFrame = host.CFrame * cf
			if o.anchored then
				p.Anchored = true
			else
				local w = Instance.new("Weld")
				w.Part0, w.Part1, w.C0 = host, p, cf
				w.Parent = p
			end
		else
			p.CFrame = cf
			p.Anchored = o.anchored ~= false
		end
		p.Parent = folder or parent
		table.insert(out, p)
	end
	if folder then
		folder.Parent = parent
	end
	return out, folder
end

return Solids
