--!optimize 2
--!native
--[[
	THE EFFECT TEXTURES, INSIDE THE PLACE (BitLeveling): the 35 pictures tools/vfx/make_textures.py
	draws (sparks, smoke, glows, slashes, rings, runes...), shipped as data so the game has them
	with no upload and no Open Cloud key. tools/vfx/pack_textures.py writes Index (each texture's
	size, planes, checksum) and Data1..N (the planes deflated, in base64); this module turns one
	back into RGBA pixels, ready for EditableImage:WritePixelsBuffer. client/FxTextures builds
	them at start, a few a frame, within the device's memory budget.

		local Pack = require(Hunter.FxTexturePack)
		Pack.names()                       -- the build order (the most used first)
		Pack.info("glow")                  -- { w, h, mode = "A" | "LA", raw, sum, grid, chunk }
		local px, w, h = Pack.decode("glow", { pause = fn, verify = true })
		                                   -- px: a buffer of w * h * 4 bytes (R, G, B, A)

	Each texture is one plane (alpha, the colour white) or two (alpha, then a grey level), 32
	levels of alpha and 16 of grey, deflated (RFC 1951) and written as base64. decode reads the
	base64, inflates, checks the length (and, with verify, the Adler-32), and spreads the planes
	into pixels. `pause(done)` is called every 64 KB of output: the caller yields there to spread
	the work over frames. It errors on bad data: callers pcall it.

	Pure Luau (buffers, strings, bit32): nothing here touches a Roblox service, so the tests and
	the contact sheets decode exactly what the game does.
]]

local Index = require(script:WaitForChild("Index"))

local Pack = {}
Pack.index = Index

-- ── base64 ──────────────────────────────────────────────────────────────────────
local B64 = table.create(256, 0)
do
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		B64[string.byte(alphabet, i)] = i - 1
	end
end
-- base64 text (whitespace and padding ignored) -> (buffer, length in bytes)
function Pack.base64(s: string): (buffer, number)
	local clean = string.gsub(s, "[^%w%+/]", "")
	local n = #clean
	local out = buffer.create(n // 4 * 3 + 3)
	local o = 0
	local full = n - n % 4
	for i = 1, full, 4 do
		local a, b, c, d = string.byte(clean, i, i + 3)
		local v = B64[a] * 262144 + B64[b] * 4096 + B64[c] * 64 + B64[d]
		buffer.writeu8(out, o, v // 65536)
		buffer.writeu8(out, o + 1, (v // 256) % 256)
		buffer.writeu8(out, o + 2, v % 256)
		o += 3
	end
	local r = n % 4
	if r >= 2 then
		local a, b = string.byte(clean, full + 1, full + 2)
		local v = B64[a] * 262144 + B64[b] * 4096
		if r == 3 then
			v += B64[string.byte(clean, full + 3)] * 64
		end
		buffer.writeu8(out, o, v // 65536)
		o += 1
		if r == 3 then
			buffer.writeu8(out, o, (v // 256) % 256)
			o += 1
		end
	end
	return out, o
end

-- ── inflate (RFC 1951) ───────────────────────────────────────────────────────────
local LBASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LEXT = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DBASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DEXT = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CLORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

type Table = { bits: number, mask: number, t: { number } }
-- a lookup table for canonical Huffman codes of `lens` (1-based: lens[s + 1] is symbol s's
-- length): t[next `bits` input bits + 1] = symbol * 16 + its length (0: no such code)
local function build(lens: { number }, n: number): Table
	local count = table.create(16, 0)
	local maxLen = 0
	for i = 1, n do
		local l = lens[i]
		if l > 0 then
			count[l] += 1
			if l > maxLen then
				maxLen = l
			end
		end
	end
	if maxLen == 0 then
		return { bits = 1, mask = 1, t = { 0, 0 } }
	end
	local nextCode = table.create(16, 0)
	local code = 0
	for len = 1, maxLen do
		code = (code + (if len > 1 then count[len - 1] else 0)) * 2
		nextCode[len] = code
	end
	local size = bit32.lshift(1, maxLen)
	local t = table.create(size, 0)
	for s = 0, n - 1 do
		local len = lens[s + 1]
		if len > 0 then
			local c = nextCode[len]
			nextCode[len] = c + 1
			-- (deflate sends codes most-significant bit first, into a least-significant-first stream)
			local rev = 0
			for _ = 1, len do
				rev = rev * 2 + c % 2
				c = c // 2
			end
			local entry = s * 16 + len
			local step = bit32.lshift(1, len)
			for idx = rev, size - 1, step do
				t[idx + 1] = entry
			end
		end
	end
	return { bits = maxLen, mask = size - 1, t = t }
end

local fixedLit: Table? = nil
local fixedDist: Table? = nil
local function fixedTables(): (Table, Table)
	if not fixedLit then
		local l = table.create(288, 0)
		for i = 0, 287 do
			l[i + 1] = if i < 144 then 8 elseif i < 256 then 9 elseif i < 280 then 7 else 8
		end
		fixedLit = build(l, 288)
		local d = table.create(30, 5)
		fixedDist = build(d, 30)
	end
	return fixedLit :: Table, fixedDist :: Table
end

-- inflate src[0, srcLen) into a new buffer of exactly outLen bytes
function Pack.inflate(src: buffer, srcLen: number, outLen: number, pause: ((number) -> ())?): buffer
	local out = buffer.create(outLen)
	local op, ip = 0, 0
	local bitbuf, bitcnt = 0, 0
	local nextPause = 65536
	local band, rshift, lshift = bit32.band, bit32.rshift, bit32.lshift
	local readu8, writeu8 = buffer.readu8, buffer.writeu8
	local function need(n: number)
		while bitcnt < n do
			local b = if ip < srcLen then readu8(src, ip) else 0
			ip += 1
			bitbuf = bit32.bor(bitbuf, lshift(b, bitcnt))
			bitcnt += 8
		end
	end
	local function bits(n: number): number
		if n == 0 then
			return 0
		end
		need(n)
		local v = band(bitbuf, lshift(1, n) - 1)
		bitbuf = rshift(bitbuf, n)
		bitcnt -= n
		return v
	end
	local function sym(h: Table): number
		need(h.bits)
		local e = h.t[band(bitbuf, h.mask) + 1]
		if e == 0 then
			error("FxTexturePack: a bad code in the data")
		end
		local len = band(e, 15)
		bitbuf = rshift(bitbuf, len)
		bitcnt -= len
		return rshift(e, 4)
	end
	local final = 0
	while final == 0 do
		if ip > srcLen + 4 then
			error("FxTexturePack: the data ran out")
		end
		final = bits(1)
		local kind = bits(2)
		if kind == 0 then
			-- stored: to a byte boundary, a length, its complement, the bytes
			bits(bitcnt % 8)
			local len = bits(16)
			bits(16)
			if op + len > outLen then
				error("FxTexturePack: more data than the texture holds")
			end
			for _ = 1, len do
				writeu8(out, op, bits(8))
				op += 1
			end
		elseif kind == 1 or kind == 2 then
			local lit, dist
			if kind == 1 then
				lit, dist = fixedTables()
			else
				local hlit, hdist, hclen = bits(5) + 257, bits(5) + 1, bits(4) + 4
				local cl = table.create(19, 0)
				for i = 1, hclen do
					cl[CLORDER[i] + 1] = bits(3)
				end
				local clt = build(cl, 19)
				local total = hlit + hdist
				local lens = table.create(total, 0)
				local i = 1
				while i <= total do
					local s = sym(clt)
					if s < 16 then
						lens[i] = s
						i += 1
					else
						local rep, val = 0, 0
						if s == 16 then
							if i == 1 then
								error("FxTexturePack: a repeat with nothing before it")
							end
							rep, val = 3 + bits(2), lens[i - 1]
						elseif s == 17 then
							rep = 3 + bits(3)
						else
							rep = 11 + bits(7)
						end
						for _ = 1, rep do
							if i <= total then
								lens[i] = val
								i += 1
							end
						end
					end
				end
				local ll = table.create(hlit, 0)
				for k = 1, hlit do
					ll[k] = lens[k]
				end
				local dl = table.create(hdist, 0)
				for k = 1, hdist do
					dl[k] = lens[hlit + k]
				end
				lit, dist = build(ll, hlit), build(dl, hdist)
			end
			while true do
				local s = sym(lit)
				if s < 256 then
					if op >= outLen then
						error("FxTexturePack: more data than the texture holds")
					end
					writeu8(out, op, s)
					op += 1
				elseif s == 256 then
					break
				else
					local li = s - 256
					if li > 29 then
						error("FxTexturePack: a bad length code")
					end
					local len = LBASE[li] + bits(LEXT[li])
					local di = sym(dist) + 1
					if di > 30 then
						error("FxTexturePack: a bad distance code")
					end
					local d = DBASE[di] + bits(DEXT[di])
					local from = op - d
					if from < 0 or op + len > outLen then
						error("FxTexturePack: a copy out of range")
					end
					if d >= len then
						buffer.copy(out, op, out, from, len)
					else
						for k = 0, len - 1 do
							writeu8(out, op + k, readu8(out, from + k))
						end
					end
					op += len
				end
				if pause and op >= nextPause then
					nextPause = op + 65536
					pause(op)
				end
			end
		else
			error("FxTexturePack: a bad block type")
		end
	end
	if op ~= outLen then
		error(string.format("FxTexturePack: %d bytes where %d were expected", op, outLen))
	end
	return out
end

-- Adler-32 of buf[0, len)
function Pack.adler32(buf: buffer, len: number): number
	local a, b = 1, 0
	local i = 0
	while i < len do
		local stop = math.min(len, i + 3800)
		for k = i, stop - 1 do
			a += buffer.readu8(buf, k)
			b += a
		end
		a %= 65521
		b %= 65521
		i = stop
	end
	return b * 65536 + a
end

-- ── the textures ─────────────────────────────────────────────────────────────────
function Pack.names(): { string }
	return table.clone(Index.order)
end
function Pack.info(name: string): any
	return Index.textures[name]
end
local chunks: { [string]: any } = {}
local function away(): any
	local ok, P = pcall(function()
		local p = require((script.Parent :: any):FindFirstChild("PackParts")) :: any
		return if p.away(script) then p else nil
	end)
	return if ok then P else nil
end
-- ask ahead for these (client/FxTextures: the ones this device shows, the most used first)
function Pack.want(names: { string })
	local P = away()
	for _, name in if P then names else {} do
		local e = Index.textures[name]
		if e then
			P.want("FxTexturePack", { { e.chunk, name, e.raw // 4 } }, 2)
		end
	end
end
local function textOf(name: string): string?
	local e = Index.textures[name]
	if not e then
		return nil
	end
	-- (in a running game the server keeps the pictures' data: Hunter/PackParts asks it)
	local P = away()
	if P then
		return P.text("FxTexturePack", e.chunk, name, e.raw // 4, 2)
	end
	local c = chunks[e.chunk]
	if c == nil then
		local mod = script:FindFirstChild(e.chunk)
		c = if mod then require(mod) else false
		chunks[e.chunk] = c
	end
	return if c then c[name] else nil
end
-- the raw planes (alpha, then grey for "LA"): (buffer, entry)
function Pack.planes(name: string, opts: any?): (buffer, any)
	local e = Index.textures[name]
	if not e then
		error("FxTexturePack: no texture " .. tostring(name))
	end
	local text = textOf(name)
	if type(text) ~= "string" then
		error("FxTexturePack: no data for " .. name)
	end
	local z, zlen = Pack.base64(text)
	local pause = opts and opts.pause
	local raw = Pack.inflate(z, zlen, e.raw, pause)
	if opts and opts.verify and Pack.adler32(raw, e.raw) ~= e.sum then
		error("FxTexturePack: " .. name .. "'s checksum doesn't match")
	end
	return raw, e
end
-- RGBA pixels, four bytes each, rows top to bottom: (buffer, w, h)
function Pack.decode(name: string, opts: any?): (buffer, number, number)
	local raw, e = Pack.planes(name, opts)
	local w, h = e.w, e.h
	local n = w * h
	local px = buffer.create(n * 4)
	local readu8, writeu32 = buffer.readu8, buffer.writeu32
	local pause = opts and opts.pause
	if e.mode == "LA" then
		for i = 0, n - 1 do
			local l = readu8(raw, n + i)
			writeu32(px, i * 4, l + l * 256 + l * 65536 + readu8(raw, i) * 16777216)
			if pause and i % 65536 == 65535 then
				pause(i)
			end
		end
	else
		for i = 0, n - 1 do
			writeu32(px, i * 4, 16777215 + readu8(raw, i) * 16777216)
			if pause and i % 65536 == 65535 then
				pause(i)
			end
		end
	end
	return px, w, h
end

return Pack
