--!native
--!optimize 2
--[[
	THE BLENDER KITS' MESHES, UNPACKED (BitLeveling). tools/blender/pack_kit.py packs every mesh of
	the character kit (out/kit_mesh.json) and the world kit (out/world_mesh.json.gz) into Luau
	modules the place carries (Hunter/KitPack: an index and the data modules beside it), so a
	client can build them itself with EditableMesh (Hunter/KitFromData) and nothing is uploaded.

	One mesh is: 85 printable characters standing for its bytes (five for each four), which are
	deflated (RFC 1951), which hold (little-endian):
		u8 version (1), u8 flags (1 world UVs by box projection, 2 UVs stored, 4 bone weights), u16 0,
		u32 vertices, u32 triangles,
		flags 1: f32 x 6 (the mesh's size and middle in studs), flags 2: f32 x 4 (u0, u span, v0, v span),
		positions as u16 (X for every vertex, then Y, then Z; (p + 0.5) * 65535 in the unit box),
		normals octahedral as u8 (x for every vertex, then y), flags 2: UVs as u16 (u, then v),
		flags 4: four u8 per vertex (bone 1, weight 1, bone 2, weight 2; weights / 255, for each
		vertex in turn as four planes), flags 64: a colour as u8 (red, then green, then blue: the paint,
		which multiplies the part's colour), then 3 varints per triangle (0: the next new vertex; k: that
		vertex minus k).
	The weapons (Hunter/WeaponPack, from tools/blender/wk_pack.py) are version 2, tighter: positions
	on a grid of 4096 as steps from one vertex to the next, no normals (every face is flat: its own),
	a painted colour a triangle, their size in studs, and only one of each pair of faces that mirror
	each other across X. unpack gives them whole, with flags 8 (flat), 16 (painted), 32 (size).
	Nothing here touches a Roblox global when it loads or runs but Vector3/Vector2 in arrays():
	buffers, bit32 and strings only, so the tests (Lune) run it as the client does.

		KitCodec.index()                       -- the index (Hunter/KitPack/init), or nil if the place hasn't it
		KitCodec.entries(kitName)              -- { { name, module, packed, raw, nv, nt, tier, bones? }... }
		KitCodec.arms()                        -- [mesh name] = its row: the weapons' (Hunter/WeaponPack)
		KitCodec.text(entry)                   -- a mesh's packed text (requires its data module; in a
		                                       -- running game it's asked for: Hunter/PackParts)
		KitCodec.unpack(text, packed, raw)     -- -> mesh: { buf, nv, nt, flags, size?, mid?, off... }
		KitCodec.load(entry)                   -- text + unpack, for one index entry
		KitCodec.position(mesh, i)             -- x, y, z of vertex i (0-based) in the unit box
		KitCodec.normal(mesh, i)               -- its normal, x, y, z
		KitCodec.triangles(mesh)               -- buffer of u32: 3 vertex indices (0-based) per triangle
		KitCodec.faceAxis(mesh, a, b, c)       -- world UVs: the axis a face is projected along (0, 1, 2)
		KitCodec.uv(mesh, i, axis)             -- world UVs: u, v of vertex i projected along that axis
		KitCodec.storedUV(mesh, i)             -- u, v stored for vertex i (flags 2)
		KitCodec.color(mesh, i)                -- r, g, b (0..1) of vertex i (white if it carries none)
		KitCodec.faceNormal(mesh, a, b, c)     -- a face's own normal, at the mesh's size in studs
		KitCodec.paint(mesh)                   -- (painted) colours { { r, g, b } }, buffer of u8: a colour a triangle
		KitCodec.weights(mesh, i)              -- b1, w1, b2, w2 (bones 1-based into the entry's bones; w 0: unused)
		KitCodec.arrays(mesh)                  -- plain tables (tests, previews): positions, normals, triangles
		KitCodec.inflate(src, n, outLen)       -- raw deflate -> buffer
		KitCodec.fromText(text)                -- the 85-character text -> buffer
]]

local KitCodec = {}

local band, bor, lshift, rshift = bit32.band, bit32.bor, bit32.lshift, bit32.rshift
local readu8, readu16, readu32, readf32 = buffer.readu8, buffer.readu16, buffer.readu32, buffer.readf32
local writeu8, writeu32 = buffer.writeu8, buffer.writeu32

KitCodec.FLAG_PROJECTED = 1
KitCodec.FLAG_UV = 2
KitCodec.FLAG_BONES = 4
KitCodec.FLAG_COLORS = 64
KitCodec.FLAG_FLAT = 8
KitCodec.FLAG_PAINT = 16
KitCodec.FLAG_SIZE = 32
KitCodec.UV_TILE = 8

-- ── the 85 characters: '#'..'Z' then '^'..'z' (no quote, backslash or bracket) ───────────────
local VALUE = table.create(256, 0)
do
	local v = 0
	for c = 35, 90 do
		VALUE[c + 1] = v
		v += 1
	end
	for c = 94, 122 do
		VALUE[c + 1] = v
		v += 1
	end
end
KitCodec.ALPHABET_SIZE = 85

-- (rest: called every little while by the slow ones, so whoever unpacks on a frame can wait for the
-- next one: KitFromData.build)
function KitCodec.fromText(text: string, rest: (() -> ())?): buffer
	local groups = #text // 5
	local out = buffer.create(groups * 4)
	local byte = string.byte
	local V = VALUE
	local o = 0
	for i = 1, groups * 5, 5 do
		local a, b, c, d, e = byte(text, i, i + 4)
		writeu32(out, o, (((V[a + 1] * 85 + V[b + 1]) * 85 + V[c + 1]) * 85 + V[d + 1]) * 85 + V[e + 1])
		o += 4
		if rest and o % 4096 == 0 then
			rest()
		end
	end
	return out
end

-- ── inflate (RFC 1951): stored, fixed and dynamic Huffman blocks ───────────────────────────
local LBASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LEXT = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DBASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DEXT = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CLORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }
local FAST = 9 -- (codes this long or shorter are looked up at once; longer ones a bit at a time)
local FASTN = lshift(1, FAST)

type Huff = { count: { number }, symbol: { number }, fast: { number } }

-- a canonical Huffman code from its lengths (lengths[1..n]: symbol 0..n-1)
local function huffman(lengths: { number }, n: number): Huff
	local count = table.create(16, 0) -- count[len + 1]
	for i = 1, n do
		local l = lengths[i]
		count[l + 1] += 1
	end
	count[1] = 0
	-- (offs[len]: where the codes of that length start among the symbols)
	local offs = table.create(16, 0)
	for len = 1, 14 do
		offs[len + 1] = offs[len] + count[len + 1]
	end
	local symbol = table.create(n, 0)
	for i = 1, n do
		local l = lengths[i]
		if l > 0 then
			offs[l] += 1
			symbol[offs[l]] = i - 1
		end
	end
	-- the fast table: the first FAST bits (read low bit first) -> symbol * 16 + length
	local fast = table.create(FASTN, 0)
	local code = 0
	local nextCode = table.create(16, 0)
	for len = 1, 15 do
		code = lshift(code + count[len], 1)
		nextCode[len + 1] = code
	end
	for i = 1, n do
		local l = lengths[i]
		if l > 0 then
			local c = nextCode[l + 1]
			nextCode[l + 1] = c + 1
			if l <= FAST then
				-- (the code's bits reversed: deflate sends a code's top bit first)
				local r = 0
				for _ = 1, l do
					r = bor(lshift(r, 1), band(c, 1))
					c = rshift(c, 1)
				end
				local step = lshift(1, l)
				local e = (i - 1) * 16 + l
				for k = r, FASTN - 1, step do
					fast[k + 1] = e
				end
			end
		end
	end
	-- count by length for the slow path: count[len] (1-based len)
	local byLen = table.create(15, 0)
	for len = 1, 15 do
		byLen[len] = count[len + 1]
	end
	return { count = byLen, symbol = symbol, fast = fast }
end

local fixedLit: Huff? = nil
local fixedDist: Huff? = nil
local function fixedTables(): (Huff, Huff)
	if not fixedLit then
		local l = table.create(288, 0)
		for i = 0, 143 do
			l[i + 1] = 8
		end
		for i = 144, 255 do
			l[i + 1] = 9
		end
		for i = 256, 279 do
			l[i + 1] = 7
		end
		for i = 280, 287 do
			l[i + 1] = 8
		end
		fixedLit = huffman(l, 288)
		local d = table.create(30, 5)
		fixedDist = huffman(d, 30)
	end
	return fixedLit :: Huff, fixedDist :: Huff
end

function KitCodec.inflate(src: buffer, n: number, outLen: number, rest: (() -> ())?): buffer
	local out = buffer.create(outLen)
	local o = 0
	local pos = 0
	local bitbuf, bitcnt = 0, 0
	local pause = if rest then 1024 else math.huge -- (the output byte it rests at next)

	local function fill(want: number)
		while bitcnt < want do
			local b = if pos < n then readu8(src, pos) else 0
			pos += 1
			bitbuf = bor(bitbuf, lshift(b, bitcnt))
			bitcnt += 8
		end
	end
	local function bits(k: number): number
		if k == 0 then
			return 0
		end
		if bitcnt < k then
			fill(k)
		end
		local v = band(bitbuf, lshift(1, k) - 1)
		bitbuf = rshift(bitbuf, k)
		bitcnt -= k
		return v
	end
	local function decode(h: Huff): number
		if bitcnt < 16 then
			fill(16)
		end
		local e = h.fast[band(bitbuf, FASTN - 1) + 1]
		if e > 0 then
			local l = band(e, 15)
			bitbuf = rshift(bitbuf, l)
			bitcnt -= l
			return rshift(e, 4)
		end
		-- (a code longer than the table: one bit at a time)
		local count, symbol = h.count, h.symbol
		local code, first, index = 0, 0, 0
		for len = 1, 15 do
			code = bor(code, band(bitbuf, 1))
			bitbuf = rshift(bitbuf, 1)
			bitcnt -= 1
			local c = count[len]
			if code - c < first then
				return symbol[index + (code - first) + 1]
			end
			index += c
			first = lshift(first + c, 1)
			code = lshift(code, 1)
		end
		error("KitCodec: a bad Huffman code", 0)
	end

	local final = 0
	repeat
		final = bits(1)
		local kind = bits(2)
		if kind == 0 then
			-- stored: to the next byte, then LEN, NLEN and LEN bytes as they are
			local drop = bitcnt % 8
			bits(drop)
			pos -= bitcnt // 8
			bitbuf, bitcnt = 0, 0
			local len = readu16(src, pos)
			pos += 4
			buffer.copy(out, o, src, pos, len)
			pos += len
			o += len
		elseif kind == 1 or kind == 2 then
			local lit, dist
			if kind == 1 then
				lit, dist = fixedTables()
			else
				local hlit = bits(5) + 257
				local hdist = bits(5) + 1
				local hclen = bits(4) + 4
				local cl = table.create(19, 0)
				for i = 1, hclen do
					cl[CLORDER[i] + 1] = bits(3)
				end
				local clh = huffman(cl, 19)
				local lengths = table.create(hlit + hdist, 0)
				local i = 1
				while i <= hlit + hdist do
					local sym = decode(clh)
					if sym < 16 then
						lengths[i] = sym
						i += 1
					else
						local rep, val = 0, 0
						if sym == 16 then
							val = lengths[i - 1]
							rep = 3 + bits(2)
						elseif sym == 17 then
							rep = 3 + bits(3)
						else
							rep = 11 + bits(7)
						end
						for _ = 1, rep do
							lengths[i] = val
							i += 1
						end
					end
				end
				local ll = table.create(hlit, 0)
				table.move(lengths, 1, hlit, 1, ll)
				local dl = table.create(hdist, 0)
				table.move(lengths, hlit + 1, hlit + hdist, 1, dl)
				lit, dist = huffman(ll, hlit), huffman(dl, hdist)
			end
			while true do
				if o >= pause then
					pause = o + 1024;
					(rest :: any)()
				end
				local sym = decode(lit)
				if sym < 256 then
					writeu8(out, o, sym)
					o += 1
				elseif sym == 256 then
					break
				else
					local li = sym - 256
					local len = LBASE[li] + bits(LEXT[li])
					local ds = decode(dist) + 1
					local d = DBASE[ds] + bits(DEXT[ds])
					local from = o - d
					if d >= len then
						buffer.copy(out, o, out, from, len)
					else
						for k = 0, len - 1 do
							writeu8(out, o + k, readu8(out, from + k))
						end
					end
					o += len
				end
			end
		else
			error("KitCodec: a bad deflate block", 0)
		end
	until final == 1
	return out
end

-- ── one mesh ────────────────────────────────────────────────────────────────
export type Mesh = {
	buf: buffer,
	nv: number,
	nt: number,
	flags: number,
	size: { number }?,
	mid: { number }?,
	uvRange: { number }?,
	offX: number,
	offY: number,
	offZ: number,
	scale: { number }?,
	offNX: number?,
	offNY: number?,
	tri: buffer?,
	colours: { { number } }?,
	which: buffer?,
	offU: number?,
	offV: number?,
	offW: number?,
	offI: number,
}

-- a weapon's mesh (version 2), made whole: its mirrored faces added, its places as u16
local function parseWeapon(buf: buffer, rest: (() -> ())?): Mesh
	local pairs_, nv, nt = readu16(buf, 2), readu16(buf, 4), readu16(buf, 6)
	local size = { readf32(buf, 8), readf32(buf, 12), readf32(buf, 16) }
	local off = 20
	local at = { table.create(nv, 0), table.create(nv, 0), table.create(nv, 0) }
	for k = 1, 3 do
		local a, q = at[k], 0
		local lo, hi = off + (k - 1) * nv, off + (k + 2) * nv
		for i = 0, nv - 1 do
			q = (q + readu8(buf, lo + i) + readu8(buf, hi + i) * 256) % 4096
			a[i + 1] = q
		end
		if rest then
			rest()
		end
	end
	off += 6 * nv
	local tri = buffer.create((nt + pairs_) * 12)
	local nextNew = 0
	for k = 0, nt * 3 - 1 do
		local code = readu8(buf, off)
		off += 1
		if code >= 128 then
			code = code - 128 + readu8(buf, off) * 128 -- (at most two bytes: under 16384 vertices back)
			off += 1
		end
		local idx
		if code == 0 then
			idx = nextNew
			nextNew += 1
		else
			idx = nextNew - code
		end
		writeu32(tri, k * 4, idx)
		if rest and k % 3000 == 2999 then
			rest()
		end
	end
	local n = readu8(buf, off)
	local colours = table.create(n)
	for i = 0, n - 1 do
		colours[i + 1] = { readu8(buf, off + 1 + i * 3), readu8(buf, off + 2 + i * 3), readu8(buf, off + 3 + i * 3) }
	end
	off += 1 + n * 3
	local which = buffer.create(nt + pairs_)
	buffer.copy(which, 0, buf, off, nt)
	-- the mirrors: the same corners the other way round, a vertex on the middle line shared
	local X, Y, Z = at[1], at[2], at[3]
	local made: { [number]: number } = {}
	local count = nv
	local function other(i: number): number
		local x = X[i + 1]
		if math.abs(2 * x - 4095) <= 1 then
			return i
		end
		local m = made[i]
		if not m then
			m = count
			count += 1
			made[i] = m
			X[m + 1], Y[m + 1], Z[m + 1] = 4095 - x, Y[i + 1], Z[i + 1]
		end
		return m
	end
	for k = 0, pairs_ - 1 do
		local o = (nt + k) * 12
		writeu32(tri, o, other(readu32(tri, k * 12)))
		writeu32(tri, o + 8, other(readu32(tri, k * 12 + 4)))
		writeu32(tri, o + 4, other(readu32(tri, k * 12 + 8)))
		writeu8(which, nt + k, readu8(which, k))
		if rest and k % 500 == 499 then
			rest()
		end
	end
	local out = buffer.create(6 * count)
	for k = 1, 3 do
		local a, o = at[k], (k - 1) * 2 * count
		for i = 0, count - 1 do
			buffer.writeu16(out, o + 2 * i, math.floor(a[i + 1] * 65535 / 4095 + 0.5))
		end
	end
	return {
		buf = out, nv = count, nt = nt + pairs_, flags = 8 + 16 + 32, scale = size,
		offX = 0, offY = 2 * count, offZ = 4 * count, offI = 0,
		tri = tri, colours = colours, which = which,
	} :: any
end

function KitCodec.parse(buf: buffer, rest: (() -> ())?): Mesh
	local version = readu8(buf, 0)
	if version == 2 then
		return parseWeapon(buf, rest)
	end
	if version ~= 1 then
		error("KitCodec: an unknown mesh format (" .. tostring(version) .. ")", 0)
	end
	local flags = readu8(buf, 1)
	local nv = readu32(buf, 4)
	local nt = readu32(buf, 8)
	local off = 12
	local m: any = { buf = buf, nv = nv, nt = nt, flags = flags }
	if band(flags, 1) ~= 0 then
		m.size = { readf32(buf, off), readf32(buf, off + 4), readf32(buf, off + 8) }
		m.mid = { readf32(buf, off + 12), readf32(buf, off + 16), readf32(buf, off + 20) }
		off += 24
	end
	if band(flags, 2) ~= 0 then
		m.uvRange = { readf32(buf, off), readf32(buf, off + 4), readf32(buf, off + 8), readf32(buf, off + 12) }
		off += 16
	end
	m.offX = off
	m.offY = off + 2 * nv
	m.offZ = off + 4 * nv
	off += 6 * nv
	m.offNX = off
	m.offNY = off + nv
	off += 2 * nv
	if band(flags, 2) ~= 0 then
		m.offU = off
		m.offV = off + 2 * nv
		off += 4 * nv
	end
	if band(flags, 4) ~= 0 then
		m.offW = off
		off += 4 * nv
	end
	if band(flags, 64) ~= 0 then
		m.offC = off
		off += 3 * nv
	end
	m.offI = off
	return m
end

function KitCodec.unpack(text: string, packed: number, raw: number, rest: (() -> ())?): Mesh
	local bytes = KitCodec.fromText(text, rest)
	local plain = KitCodec.inflate(bytes, packed, raw, rest)
	return KitCodec.parse(plain, rest)
end

local Q = 1 / 65535
function KitCodec.position(m: Mesh, i: number): (number, number, number)
	local b = m.buf
	return readu16(b, m.offX + 2 * i) * Q - 0.5, readu16(b, m.offY + 2 * i) * Q - 0.5, readu16(b, m.offZ + 2 * i) * Q - 0.5
end

function KitCodec.normal(m: Mesh, i: number): (number, number, number)
	if not m.offNX then
		return 0, 1, 0 -- (a flat mesh: its faces have their own, faceNormal)
	end
	local x = readu8(m.buf, (m.offNX :: number) + i) / 255 * 2 - 1
	local y = readu8(m.buf, (m.offNY :: number) + i) / 255 * 2 - 1
	local z = 1 - math.abs(x) - math.abs(y)
	if z < 0 then
		local sx = if x >= 0 then 1 else -1
		local sy = if y >= 0 then 1 else -1
		x, y = (1 - math.abs(y)) * sx, (1 - math.abs(x)) * sy
	end
	local l = math.sqrt(x * x + y * y + z * z)
	if l < 1e-9 then
		return 0, 1, 0
	end
	return x / l, y / l, z / l
end

-- a vertex's paint (flags 64), each 0..1; white without it
function KitCodec.color(m: Mesh, i: number): (number, number, number)
	local at = m.offC
	if not at then
		return 1, 1, 1
	end
	local nv = m.nv
	return readu8(m.buf, at + i) / 255, readu8(m.buf, at + nv + i) / 255, readu8(m.buf, at + 2 * nv + i) / 255
end

function KitCodec.triangles(m: Mesh): buffer
	if m.tri then
		return m.tri
	end
	local n = m.nt * 3
	local out = buffer.create(n * 4)
	local b, o = m.buf, m.offI
	local nextNew = 0
	for k = 0, n - 1 do
		local byte = readu8(b, o)
		o += 1
		local code = byte
		if byte >= 128 then
			code = band(byte, 127)
			local shift = 7
			repeat
				byte = readu8(b, o)
				o += 1
				code += band(byte, 127) * 2 ^ shift
				shift += 7
			until byte < 128
		end
		local idx
		if code == 0 then
			idx = nextNew
			nextNew += 1
		else
			idx = nextNew - code
		end
		writeu32(out, k * 4, idx)
	end
	return out
end

-- a flat mesh's face, its normal worked out at the mesh's size
function KitCodec.faceNormal(m: Mesh, a: number, b: number, c: number): (number, number, number)
	local s = m.scale or { 1, 1, 1 }
	local ax, ay, az = KitCodec.position(m, a)
	local bx, by, bz = KitCodec.position(m, b)
	local cx, cy, cz = KitCodec.position(m, c)
	local ux, uy, uz = (bx - ax) * s[1], (by - ay) * s[2], (bz - az) * s[3]
	local vx, vy, vz = (cx - ax) * s[1], (cy - ay) * s[2], (cz - az) * s[3]
	local x, y, z = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
	local l = math.sqrt(x * x + y * y + z * z)
	if l < 1e-12 then
		return 0, 1, 0
	end
	return x / l, y / l, z / l
end

-- a painted mesh's colours, and which one each triangle wears (0-based)
function KitCodec.paint(m: Mesh): ({ { number } }?, buffer?)
	return m.colours, m.which
end

-- (world UVs) the axis world.py projected a face along: the biggest part of its normal in studs
function KitCodec.faceAxis(m: Mesh, a: number, b: number, c: number): number
	local s = m.size :: { number }
	local ax, ay, az = KitCodec.position(m, a)
	local bx, by, bz = KitCodec.position(m, b)
	local cx, cy, cz = KitCodec.position(m, c)
	local ux, uy, uz = (bx - ax) * s[1], (by - ay) * s[2], (bz - az) * s[3]
	local vx, vy, vz = (cx - ax) * s[1], (cy - ay) * s[2], (cz - az) * s[3]
	local nx = math.abs(uy * vz - uz * vy)
	local ny = math.abs(uz * vx - ux * vz)
	local nz = math.abs(ux * vy - uy * vx)
	local axis, best = 0, nx
	if ny > best then
		axis, best = 1, ny
	end
	if nz > best then
		axis = 2
	end
	return axis
end

local PAIRS = { { 3, 2 }, { 1, 3 }, { 1, 2 } }
function KitCodec.uv(m: Mesh, i: number, axis: number): (number, number)
	local s, mid = m.size :: { number }, m.mid :: { number }
	local x, y, z = KitCodec.position(m, i)
	local p = { x * s[1] + mid[1], y * s[2] + mid[2], z * s[3] + mid[3] }
	local pr = PAIRS[axis + 1]
	return p[pr[1]] / KitCodec.UV_TILE, p[pr[2]] / KitCodec.UV_TILE
end

function KitCodec.storedUV(m: Mesh, i: number): (number, number)
	local r = m.uvRange :: { number }
	return r[1] + readu16(m.buf, (m.offU :: number) + 2 * i) * Q * r[2], r[3] + readu16(m.buf, (m.offV :: number) + 2 * i) * Q * r[4]
end

function KitCodec.weights(m: Mesh, i: number): (number, number, number, number)
	local o, nv, b = m.offW :: number, m.nv, m.buf
	return readu8(b, o + i) + 1, readu8(b, o + nv + i) / 255, readu8(b, o + 2 * nv + i) + 1, readu8(b, o + 3 * nv + i) / 255
end

-- plain tables (1-based triangles), for the tests and previews
function KitCodec.arrays(m: Mesh): any
	local positions, normals = table.create(m.nv), table.create(m.nv)
	for i = 0, m.nv - 1 do
		local x, y, z = KitCodec.position(m, i)
		positions[i + 1] = { x, y, z }
		local a, b, c = KitCodec.normal(m, i)
		normals[i + 1] = { a, b, c }
	end
	local tb = KitCodec.triangles(m)
	local triangles = table.create(m.nt)
	for t = 0, m.nt - 1 do
		triangles[t + 1] = { readu32(tb, t * 12) + 1, readu32(tb, t * 12 + 4) + 1, readu32(tb, t * 12 + 8) + 1 }
	end
	return { positions = positions, normals = normals, triangles = triangles }
end

-- ── the index and the data modules ───────────────────────────────────────────
-- (the weapons have a pack of their own, Hunter/WeaponPack: its rows are apart, KitCodec.arms, since a
-- client builds a weapon's meshes only once it sees that weapon: Hunter/KitFromData.arm)
local weaponFolder: any = nil
local function weapons(): any
	if weaponFolder == nil then
		local ok, f = pcall(function()
			return script.Parent:FindFirstChild("WeaponPack")
		end)
		weaponFolder = if ok and f then f else false
	end
	return weaponFolder or nil
end
local armRows: { [string]: any }? = nil
function KitCodec.arms(): { [string]: any }
	if armRows == nil then
		local rows = {}
		local f = weapons()
		local ok, own = pcall(function()
			return f and require(f)
		end)
		if ok and type(own) == "table" and own.format == 2 then
			local i, m = 0, 1
			for line in string.gmatch(own.meshes, "[^;]+") do
				i += 1
				while own.modules[m + 1] and own.modules[m + 1][2] <= i do
					m += 1
				end
				local packed, raw, nv, nt = string.match(line, "(%d+),(%d+),(%d+),(%d+)")
				local name = "w" .. i
				rows[name] = { name, own.modules[m][1], tonumber(packed), tonumber(raw), tonumber(nv), tonumber(nt), 2, pack = "WeaponPack" }
			end
		end
		armRows = rows
	end
	return armRows :: { [string]: any }
end
local cachedIndex: any = nil
local packFolder: any = nil
local function folder(): any
	if packFolder == nil then
		local ok, f = pcall(function()
			return script.Parent:FindFirstChild("KitPack")
		end)
		packFolder = if ok and f then f else false
	end
	return packFolder or nil
end

-- (tests: a stand-in for the KitPack folder)
function KitCodec.setPack(f: any)
	packFolder = f or nil
	cachedIndex = nil
end

function KitCodec.index(): any
	if cachedIndex == nil then
		cachedIndex = false
		local f = folder()
		if f then
			local ok, idx = pcall(require, f)
			if ok and type(idx) == "table" and idx.format == 1 then
				cachedIndex = idx
			end
		end
	end
	return cachedIndex or nil
end

function KitCodec.entries(kitName: string): { any }
	local idx = KitCodec.index()
	return (idx and idx[kitName]) or {}
end

local modules: { [string]: any } = {}
-- in a running game the server keeps the packed text: Hunter/PackParts asks it for a mesh's
local PackParts: any = nil
local awayOf: { [string]: boolean } = {}
local function parts(entry: any): (any, string?)
	if entry.make then
		return nil, nil
	end
	local name = if entry.pack == "WeaponPack" then "WeaponPack" else "KitPack"
	local away = awayOf[name]
	if away == nil then
		local f = if name == "WeaponPack" then weapons() else folder()
		if not f then
			return nil, nil
		end
		local ok, P = pcall(function()
			return require(script.Parent:FindFirstChild("PackParts")) :: any
		end)
		away = ok and P.away(f)
		awayOf[name] = away
		PackParts = if ok then P else nil
	end
	return if away then PackParts else nil, name
end
-- is this one's data somewhere else? then `came` says when it's here (or isn't coming for now), and
-- `want` asks for a list ahead of time (level: PackParts.YOU, NEAR, LATER)
function KitCodec.away(entry: any): boolean
	return (parts(entry)) ~= nil
end
function KitCodec.came(entry: any): boolean
	local P, pack = parts(entry)
	return P == nil or P.settled(pack, entry[2], entry[1])
end
function KitCodec.want(entries: { any }, level: number?)
	for _, e in entries do
		local P, pack = parts(e)
		if P then
			P.want(pack, { { e[2], e[1], e[3] } }, level)
		end
	end
end
function KitCodec.drop(entry: any)
	local P, pack = parts(entry)
	if P then
		P.drop(pack, entry[2], entry[1])
	end
end
function KitCodec.text(entry: any): string?
	local name, modName = entry[1], entry[2]
	local P, pack = parts(entry)
	if P then
		return P.text(pack, modName, name, entry[3])
	end
	local data = modules[modName]
	if data == nil then
		data = false
		local f = folder()
		local w = weapons()
		local mod = (f and f:FindFirstChild(modName)) or (w and w:FindFirstChild(modName))
		if mod then
			local ok, d = pcall(require, mod)
			if ok and type(d) == "table" then
				data = d
			end
		end
		modules[modName] = data
	end
	return data and data[name] or nil
end

function KitCodec.load(entry: any, rest: (() -> ())?): Mesh
	if entry.make then
		return entry.make() -- (a monster's: Hunter/MonsterKit puts it together itself)
	end
	local text = KitCodec.text(entry)
	if type(text) ~= "string" then
		error("KitCodec: no packed data for " .. tostring(entry[1]), 0)
	end
	return KitCodec.unpack(text, entry[3], entry[4], rest)
end

-- (frees the data modules' strings once a kit is built: the meshes live in their EditableMeshes)
function KitCodec.forget()
	table.clear(modules)
end

return KitCodec
