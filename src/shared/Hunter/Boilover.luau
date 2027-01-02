--[[
	THE BOILOVER (BitLeveling, shared): the last wave that came out of Kettlehorn, as the great film ends with it
	(client/Films "volcano"): a wave of lava higher than a house that somebody turned to stone with one closed hand. It
	stands on the island's south shore for good, curling over a rock in the water, and where the hand was it hangs lower,
	with a way through under it.
		Boilover.frame              the film's own place on the island: its middle is the rock, -Z is where the wave came from
		Boilover.rock               where the Hunter stands when the film is over, and which way they look
		Boilover.point(u, s)        the stone's skin: u across it (-1..1), s from its back (0) over the lip to its foot (1)
		Boilover.slabs(rest?) -> { { size, cf } }    what you can stand on and walk under (server/HunterLive/Kettlehorn)
		Boilover.shapes(low) -> { { name, mat, b, shine?, color? } }   what is seen (client/LavaWorld), b as Hunter/LandSkin's
		Boilover.covers(x, z, more) -> bool          is a place of the island under it
	All of it is worked out from the same few lines, so the server's blocks lie right under the skin.
]]
local V, CF = Vector3.new, CFrame.new
local sin, cos, exp, floor, abs, min, max, pi = math.sin, math.cos, math.exp, math.floor, math.abs, math.min, math.max, math.pi
local noise = math.noise

local Wave: any = {}
Wave.WIDE = 262 -- (half of it)
local SEA = -0.5
Wave.frame = CF(-420, SEA, 786) * CFrame.Angles(0, math.rad(-9), 0)
Wave.rock = Wave.frame * CF(0, 3.9, 0)
Wave.DOOR = { x = 14, half = 9.5, high = 16, from = -56, to = -122 } -- the way under it: across, half as wide, along

local STONE, PALE, WET = Color3.fromRGB(66, 66, 76), Color3.fromRGB(112, 110, 122), Color3.fromRGB(34, 34, 42) -- art: lava gone cold, where it shines, where it is wet
local CRUST = { Color3.fromRGB(54, 48, 54), Color3.fromRGB(84, 74, 76), Color3.fromRGB(38, 36, 44) } -- art: the plates that rode on it

local function h(a: number, b: number, c: number?): number
	local x = sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return x - floor(x)
end
local function hs(a: number, b: number): number
	return h(a, b) * 2 - 1
end
local function io(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- across it, from its back to its foot: z forward, y up, in heights of that column (the film's own line)
local CURL = { { -1.55, 0.44 }, { -0.95, 0.76 }, { -0.42, 0.98 }, { 0.06, 1.06 }, { 0.46, 0.99 }, { 0.74, 0.78 }, { 0.74, 0.6 }, { 0.5, 0.68 }, { 0.2, 0.62 }, { 0.0, 0.36 }, { 0.02, 0.12 }, { 0.3, -0.05 } }
local PARTS = 13
local columns: { [number]: any } = {}
local function column(u: number): any
	local c = columns[u]
	if c then
		return c
	end
	-- (where the hand held it: lower than in the film, so that the mountain shows through from the rock)
	local dip = exp(-((u - 0.055) / 0.105) ^ 2)
	local tall = 80.5 * (1 - 0.62 * u * u) * (1 - 0.6 * dip) * (1 + 0.13 * noise(u * 4.2, 1.5, 3) + 0.06 * noise(u * 13, 18.81, 7))
	-- (at its two ends it runs out low into the sand)
	tall *= 1 - 0.93 * io((abs(u) - 0.68) / 0.32)
	local ahead = -57.5 + 30 * exp(-((abs(u - 0.05) - 0.26) / 0.17) ^ 2) - 10 * dip - 120 * max(0, abs(u) - 0.5) ^ 1.6 + 8 * noise(u * 6, 4.5, 12.54)
	local z, y = {}, {}
	z[0], y[0] = min(-236 + 60 * io((abs(u) - 0.6) / 0.4), ahead - 1.9 * tall - 16), -9
	z[1], y[1] = z[0] + (ahead - 1.55 * tall - z[0]) * 0.6, tall * 0.18 + 4
	for n = 2, PARTS do
		local p = CURL[n - 1]
		z[n], y[n] = ahead + p[1] * tall, p[2] * tall
	end
	y[PARTS] = -8 -- (its foot goes down into the sand)
	z[-1], y[-1] = z[0], y[0]
	c = {
		tall = tall, dip = dip, z = z, y = y, x = u * Wave.WIDE,
		finger = max(0, noise(u * 21, 3.3, 1)) * 1.7 + max(0, noise(u * 9, 8.3, 1)), thick = 0.35 + 0.65 * min(1, tall / 40),
	}
	columns[u] = c
	return c
end
function Wave.point(u: number, s: number): Vector3
	local c = column(u)
	local x = s * PARTS
	local n = min(PARTS - 1, floor(x))
	local k = x - n
	local lip = exp(-((s - 0.56) / 0.09) ^ 2)
	local function line(t: any): number
		local a, b, d, e = t[n - 1], t[n], t[n + 1], t[min(PARTS, n + 2)]
		return 0.5 * (2 * b + (d - a) * k + (2 * a - 5 * b + 4 * d - e) * k * k + (3 * b - a - 3 * d + e) * k * k * k)
	end
	local z, y = line(c.z), line(c.y)
	y -= c.tall * 0.2 * c.finger * lip
	z += c.tall * 0.06 * c.finger * lip
	local lumpy = (1 - 0.6 * lip) * c.thick * min(1, s * 9) * min(1, (1 - s) * 12)
	y += 3 * lumpy * noise(c.x * 0.028, s * 8 - 42.6, 2) + 0.9 * lumpy * noise(c.x * 0.08, s * 20 - 62.7, 5)
	z += 2.2 * lumpy * noise(c.x * 0.035, s * 7 - 37.6, 9)
	return V(c.x + 5 * noise(s * 6, u * 7, 3), y, z)
end

-- the way through, as a line of arches: a little rough, dark where the sun never comes
local function arch(a: number, z: number, more: number): Vector3
	local D = Wave.DOOR
	local w = (D.half + 0.6 + more) * (1 + 0.1 * noise(a * 2, z * 0.09, 4))
	local rise = (D.high + 3 + more + 9 * math.clamp((D.from - z) / (D.from - D.to), 0, 1)) * (1 + 0.07 * noise(a * 3, z * 0.12, 8))
	return V(D.x + cos(a) * w, -7 + (rise + 7) * max(0, sin(a)) ^ 0.55, z)
end
-- how high it is over a place of the way
function Wave.ceiling(x: number, z: number): number
	local D = Wave.DOOR
	return arch(math.acos(math.clamp((x - D.x) / (D.half + 0.6), -1, 1)), z, 0).Y
end

-- ── what holds you up ──
local slabs: { any }? = nil
Wave.BLOCKS = 420
-- (rest: called between the steps of the fitting, for whoever builds it a slice at a time)
function Wave.slabs(rest: (() -> ())?): { any }
	if slabs then
		return slabs
	end
	local out = {}
	local D = Wave.DOOR
	-- one block right under the skin of a piece of it (x0..x1, s0..s1 along the line that runs from the back over the lip),
	-- turned as the skin lies there and set so that it is as far under it here as over it there. off: by how much
	local function piece(x0: number, x1: number, s0: number, s1: number, thick: number): any
		local function at(x: number, s: number): Vector3
			local p = Wave.point(x / Wave.WIDE, s / PARTS)
			return V(x, p.Y, p.Z)
		end
		local a, b, c, d = at(x0, s0), at(x1, s0), at(x0, s1), at(x1, s1)
		local along, across = (c + d - a - b) / 2, (b + d - a - c) / 2
		if along.Magnitude < 1.5 or max(a.Y, b.Y, c.Y, d.Y) < -2 then
			return nil
		end
		local n = along:Cross(across).Unit
		local mid = (a + b + c + d) / 4
		local lo, hi = math.huge, -math.huge
		for i = 0, 4 do
			for k = 0, 4 do
				local q = (at(x0 + (x1 - x0) * i / 4, s0 + (s1 - s0) * k / 4) - mid):Dot(n)
				lo, hi = min(lo, q), max(hi, q)
			end
		end
		mid += n * ((lo + hi) / 2)
		-- (its crest runs aslant: a piece is a leaning four-corner, and the block has to reach all four)
		local ax = if along.Magnitude > across.Magnitude then n:Cross(along).Unit else across.Unit -- (by its longer side: that reaches over least)
		local az = ax:Cross(n)
		local wide, long = 0, 0
		for _, q in { a, b, c, d } do
			wide, long = max(wide, abs((q - mid):Dot(ax))), max(long, abs((q - mid):Dot(az)))
		end
		-- (not all the way to its farthest corner: on the steep front that stood out as a wall nobody sees. Its neighbor
		-- lies under what is left open)
		local meanW, meanL = 0, 0
		for _, q in { a, b, c, d } do
			meanW += abs((q - mid):Dot(ax)) / 4
			meanL += abs((q - mid):Dot(az)) / 4
		end
		local front = s0 >= 6.2
		local snug = if front then 0.75 else 0
		wide += (meanW - wide) * snug
		long += (meanL - long) * snug
		local cf = CFrame.fromMatrix(mid - n * (thick / 2), ax, n)
		return { x0, x1, s0, s1, thick, off = (hi - lo) / 2, wide = across.Magnitude, long = along.Magnitude, size = V(wide * 2 + (if front then 0.8 else 1.2), thick, long * 2 + (if front then 0.9 else 1.4)), cf = Wave.frame * cf }
	end
	local pieces: { any } = {}
	local function take(q: any)
		if q then
			table.insert(pieces, q)
		end
	end
	local door0, door1 = D.x - D.half - 1.5, D.x + D.half + 1.5
	for side = -1, 1, 2 do
		local from = if side < 0 then door0 else door1
		local long = Wave.WIDE - abs(from)
		for k = 0, 4 do
			local a, b = from + side * long * k / 5, from + side * long * (k + 1) / 5
			for q, s in { 0.4, 3.3, 6.2, 9 } do
				take(piece(min(a, b), max(a, b), s, ({ 3.3, 6.2, 9, 12.6 })[q], if q < 3 then 5 else 6))
			end
		end
	end
	-- (over the way through: only its roof)
	for _, q in { { door0, D.x }, { D.x, door1 } } do
		take(piece(q[1], q[2], 2.3, 4.6, 5))
		take(piece(q[1], q[2], 4.6, 6.2, 5))
		take(piece(q[1], q[2], 6.2, 9, 5))
		-- (and the shoulder of its mouth at the back)
		local out0 = if q[1] == door0 then door0 else door1 - 2.7
		take(piece(out0, out0 + 2.7, 1.3, 2.3, 3))
	end
	-- whichever fits worst becomes two, the way that fits better, until there are as many as it may have. (its face
	-- counts for less: nobody stands on that)
	while #pieces < Wave.BLOCKS - 10 do
		if rest then
			rest()
		end
		local worst, at = 0, nil
		for i, q in pieces do
			local off = q.off * (if q[3] >= 6.2 then 0.6 else 1)
			if off > worst and max(q.wide, q.long) > 6 then
				worst, at = off, i
			end
		end
		if not at then
			break
		end
		local q = pieces[at]
		local x, s = (q[1] + q[2]) / 2, (q[3] + q[4]) / 2
		local a1, a2 = piece(q[1], x, q[3], q[4], q[5]), piece(x, q[2], q[3], q[4], q[5])
		local b1, b2 = piece(q[1], q[2], q[3], s, q[5]), piece(q[1], q[2], s, q[4], q[5])
		local offA, offB = max(a1 and a1.off or 0, a2 and a2.off or 0), max(b1 and b1.off or 0, b2 and b2.off or 0)
		if q.wide < 6 or q.long > 6 and offB < offA then
			a1, a2 = b1, b2
		end
		table.remove(pieces, at)
		take(a1)
		take(a2)
	end
	for _, q in pieces do
		-- (over the way through: no corner of it hangs down into the way, where the rock you see is far over your head. It
		-- is laid thinner then, and a little smaller, until it is clear)
		local size, cf = q.size, q.cf
		if q[2] > D.x - D.half - 1 and q[1] < D.x + D.half + 1 then
			local own = Wave.frame:ToObjectSpace(cf)
			for try = 0, 7 do
				local hangs = false
				for i = -4, 4 do
					for k = -4, 4 do
						local p = own * V(size.X / 2 * i / 4, -size.Y / 2, size.Z / 2 * k / 4)
						if abs(p.X - D.x) < D.half and p.Z < D.from + 4 and p.Z > D.to - 20 then
							local roof = Wave.ceiling(p.X, p.Z)
							hangs = hangs or p.Y < roof - 2
						end
					end
				end
				if not hangs then
					break
				end
				local thin = max(1.6, size.Y - 1.2)
				own *= CF(0, (size.Y - thin) / 2, 0)
				size = if try < 4 then V(size.X, thin, size.Z) else V(size.X * 0.97, thin, size.Z * 0.97)
			end
			cf = Wave.frame * own
		end
		table.insert(out, { size = size, cf = cf })
	end
	local long = D.from - D.to
	for side = -1, 1, 2 do
		-- (all the way through, each piece as high as the stone over it: it ended halfway, and behind the lantern you could
		-- walk through the wall into the hollow of the wave)
		local x = D.x + side * (D.half + 3)
		for k = 0, 3 do
			local z = D.from - 6 - (k + 0.5) * (long + 2) / 4
			local top = -99
			for q = 4, 60 do
				local p = Wave.point(x / Wave.WIDE, q / 120)
				if abs(p.Z - z) < 3 then
					top = max(top, p.Y)
				end
			end
			top = min(26, top - 1)
			if top > 3 then
				table.insert(out, { size = V(6, top + 14, (long + 2) / 4 + 0.1), cf = Wave.frame * CF(x, (top - 14) / 2, z) })
			end
		end
	end
	-- (and its hollow is shut at both ends, a little inside the stone)
	for side = -1, 1, 2 do
		local x = side * (Wave.WIDE - 33)
		local lo, hi, top = math.huge, -math.huge, 0
		for k = 1, 11 do
			local p = Wave.point(x / Wave.WIDE, k / PARTS)
			lo, hi, top = min(lo, p.Z), max(hi, p.Z), max(top, p.Y)
		end
		table.insert(out, { size = V(6, top + 6, hi - lo - 12), cf = Wave.frame * CF(x, (top - 8) / 2 - 1, (lo + hi) / 2 + 2) })
	end
	slabs = out
	return out
end
-- its toes: the lava had run ahead as far as the Hunter's rock when it went cold. The way ashore (s: 0 at the rock, 1
-- under the wave; the same place and spread as in the film)
local function toe(s: number, k: number): Vector3
	return V(1.5 + 9 * s + k * (7 + 27 * s ^ 1.2), -0.95 + 0.7 * s, -6.5 - 43.5 * s + 3 * k * k)
end
function Wave.toes(): { any }
	local out = {}
	for i = 0, 5 do
		local s = (i + 0.5) / 6
		local p = toe(s, 0)
		local top = 0.05 + 1.7 * s
		table.insert(out, { size = V(2 * (7 + 27 * s ^ 1.2) * 0.92, 5, 9.4), cf = Wave.frame * CF(p.X, top - 2.5, p.Z + 1) })
	end
	return out
end
-- the rock in the water
Wave.PERCH = { size = V(14.4, 7, 11.2), cf = Wave.frame * CF(0.3, 0.68 - 3.5, 1.6) }

function Wave.covers(x: number, z: number, more: number?): boolean
	local p = Wave.frame:PointToObjectSpace(V(x, 0, z))
	local m = more or 0
	return abs(p.X) < Wave.WIDE + m and p.Z > -236 - m and p.Z < 6 + m
end

-- ── what is seen ──
local function new(): any
	return { pos = {}, col = {}, tri = {} }
end
local function add(b: any, p: Vector3, c: Color3): number
	table.insert(b.pos, p)
	table.insert(b.col, c)
	return #b.pos
end
local function tri(b: any, x: number, y: number, z: number)
	table.insert(b.tri, x)
	table.insert(b.tri, y)
	table.insert(b.tri, z)
end
function Wave.inDoor(p: Vector3): boolean
	local D = Wave.DOOR
	if abs(p.X - D.x) > D.half or p.Z > D.from + 6 or p.Z < D.to - 26 then
		return false
	end
	return p.Y < Wave.ceiling(p.X, p.Z) - 0.5
end
-- (a corner of the skin that would hang in the way through is moved to its wall)
local function aside(p: Vector3): Vector3
	local D = Wave.DOOR
	if abs(p.X - D.x) > D.half + 3 or p.Z > D.from + 7 or p.Z < D.to - 27 or p.Y > 40 then
		return p
	end
	local best, d = p, math.huge
	for i = 0, 24 do
		local q = arch(i / 24 * pi, p.Z, 1.9)
		local e = (q - p).Magnitude
		if e < d then
			best, d = q, e
		end
	end
	local mid = V(D.x, 4, p.Z)
	return if (p - mid).Magnitude < (best - mid).Magnitude then best else p
end
function Wave.shapes(low: boolean?): { any }
	local NU, NV = if low then 30 else 56, if low then 20 else 36
	local skin, plates, door = new(), new(), new()
	local id = 0
	local at: { any } = {}
	for i = 0, NU do
		local u = i / NU * 2 - 1
		u = 0.5 * u + 0.5 * u * u * u -- (finer in the middle)
		for j = 0, NV do
			local s = j / NV
			local p = aside(Wave.point(u, s))
			id += 1
			at[id] = p
			-- (ropes in the stone, lighter where the lip bends into the sun; dark and wet at the foot)
			local rope = 0.5 + 0.5 * sin(s * 58 + 5 * noise(u * 5, s * 3, 2))
			local c = STONE:Lerp(PALE, 0.42 * rope * exp(-((s - 0.36) / 0.24) ^ 2) + 0.1 * h(i, j))
			c = c:Lerp(WET, if s > 0.5 then 0.35 + 0.5 * io((7 - p.Y) / 8) else 0.55 * io((5 - p.Y) / 8))
			add(skin, p, c)
		end
	end
	for i = 0, NU - 1 do
		for j = 0, NV - 1 do
			local a = i * (NV + 1) + j + 1
			local b, c, d = a + 1, a + NV + 2, a + NV + 1
			if not Wave.inDoor((at[a] + at[c]) / 2) and not Wave.inDoor((at[b] + at[d]) / 2) then
				tri(skin, a, c, b)
				tri(skin, a, d, c)
			end
		end
	end
	-- plates of crust that rode up its face, sunk in for good; drops that never fell
	local n = if low then 34 else 66
	for i = 1, n do
		local ui = 2 + floor(h(i, 1) * (NU - 4))
		local j = math.clamp(floor((0.1 + 0.86 * h(i, 2)) * NV), 1, NV - 1)
		local q = ui * (NV + 1) + j + 1
		local p = at[q]
		local across, along = at[q + NV + 1] - at[q - NV - 1], at[q + 1] - at[q - 1]
		local out = across:Cross(along) * -1
		if p.Y < 3 or out.Magnitude < 1e-3 or Wave.inDoor(p) or abs(p.X - Wave.DOOR.x) < 16 and p.Y < 30 then
			continue
		end
		out = out.Unit
		local size = 5 + 11 * h(i, 3) ^ 1.6
		local f = CFrame.fromMatrix(p + out * 0.2, across.Unit, out) * CFrame.Angles(0.24 * hs(i, 6), h(i, 5) * 6, 0.24 * hs(i, 7))
		local tone = CRUST[1 + floor(h(i, 8) * 3)]
		local corners = 5 + floor(h(i, 9) * 3)
		local mid = add(plates, f * V(0, size * 0.09, 0), tone:Lerp(PALE, 0.2))
		local rim, foot = {}, {}
		for k = 1, corners do
			local a = (k + 0.5 * hs(i, k)) / corners * 2 * pi
			local r = size * (0.42 + 0.16 * h(i, k + 20))
			rim[k] = add(plates, f * V(cos(a) * r, size * (0.05 + 0.05 * h(i, k + 30)), sin(a) * r * 1.2), tone)
			foot[k] = add(plates, f * V(cos(a) * r * 1.1, -size * 0.12, sin(a) * r * 1.3), tone:Lerp(WET, 0.7))
		end
		for k = 1, corners do
			local w = k % corners + 1
			tri(plates, mid, rim[w], rim[k])
			tri(plates, rim[k], rim[w], foot[w])
			tri(plates, rim[k], foot[w], foot[k])
		end
	end
	local drops = if low then 16 else 34
	local lipJ = floor(0.56 * NV)
	for i = 1, drops do
		local p = at[floor((i - 0.5) / drops * NU) * (NV + 1) + lipJ + 1]
		if abs(p.X) < 11 or p.Y < 14 then
			continue
		end
		local long, r = 4 + 9 * h(i, 22), 1 + 1.6 * h(i, 23)
		local tip = add(plates, p - V(0, long, 0), WET)
		local ring = {}
		for k = 1, 5 do
			local a = k / 5 * 2 * pi
			ring[k] = add(plates, p + V(cos(a) * r, 1.6, sin(a) * r), STONE)
		end
		for k = 1, 5 do
			tri(plates, ring[k], ring[k % 5 + 1], tip)
		end
	end
	-- the way through: seen from inside, and a rough rim round each end. It is lit by its own cracks: two long ones, over
	-- one shoulder and low on the other side, and what is near them is warm (painted on, so a weak phone has it too)
	local D = Wave.DOOR
	local around, along = if low then 9 else 12, if low then 5 else 11
	local FROM, TO = D.from - 3, D.to - 8
	local glow = Color3.fromRGB(255, 122, 44) -- art: the last of the heat
	local WARM, HOT = Color3.fromRGB(206, 104, 58), Color3.fromRGB(255, 176, 96) -- art: stone in the light of a crack; right beside it
	local SEAMS = { { 0.7, 0.09, 1.7 }, { 0.16, 0.05, 8.3 } }
	local function seamAt(k: number, z: number): number
		local q = SEAMS[k]
		return (q[1] + q[2] * 2 * noise(z * 0.045, q[3], 1) + 0.02 * noise(z * 0.31, q[3], 5)) * pi
	end
	local function lit(a: number, p: Vector3): number
		local best = 0
		for k = 1, 2 do
			local q = arch(seamAt(k, p.Z), p.Z, 0)
			best = max(best, exp(-((p - q).Magnitude / 6.4) ^ 2))
		end
		return best
	end
	local wall: { [number]: any } = {} -- (its own corners, for what lies on it)
	for j = -1, along + 1 do
		local z = D.from + 2 + (D.to - D.from - 4) * math.clamp(j / along, 0, 1)
		local rim = j == -1 or j == along + 1
		for i = 0, around do
			local a = i / around * pi
			local p = arch(a, z, if rim then 3.4 + 2 * h(i, j + 9) else 0)
			local deep = 1 - abs(j / along * 2 - 1)
			local at = if rim then p + V(0, 0, if j < 0 then -4.5 else 4.5) else p + V(0.5 * hs(i, j), 0.4 * hs(i, j + 40), 0)
			local l = if rim then 0 else lit(a, p)
			if not rim then
				wall[j] = wall[j] or {}
				wall[j][i] = at
			end
			local cold = STONE:Lerp(PALE, 0.42 + 0.2 * h(i, j + 77)):Lerp(WET, 0.06 + 0.12 * deep + 0.12 * h(i, j + 3))
			add(door, at, cold:Lerp(WARM, math.clamp(0.1 + l * 0.9, 0, 0.86)):Lerp(HOT, 0.6 * max(0, l - 0.72)))
		end
	end
	for j = 0, along + 1 do
		for i = 0, around - 1 do
			local a = j * (around + 1) + i + 1
			local b, c, d = a + 1, a + around + 2, a + around + 1
			tri(door, a, b, c)
			tri(door, a, c, d)
		end
	end
	local ember = new()
	-- (only the side that looks into the way)
	local function inward(b: any, x: number, y: number, z: number)
		local p, q, r = b.pos[x], b.pos[y], b.pos[z]
		local mid = (p + q + r) / 3
		if (q - p):Cross(r - p):Dot(V(D.x, mid.Y - 6, mid.Z) - mid) > 0 then
			tri(b, x, y, z)
		else
			tri(b, x, z, y)
		end
	end
	-- a place on the wall as it is drawn, facets and all, a hand's breadth out of it: a crack lies on the rock everywhere
	local Z0, LONG = D.from + 2, D.to - D.from - 4
	local function onWall(a: number, z: number): Vector3
		local x, y = math.clamp(a / pi, 0, 0.9999) * around, math.clamp((z - Z0) / LONG, 0, 0.9999) * along
		local i, j = floor(x), floor(y)
		local u, v = x - i, y - j
		-- (the two three-corners of that piece: a, b, c and a, c, d)
		local p00, p10, p11, p01 = wall[j][i], wall[j][i + 1], wall[j + 1][i + 1], wall[j + 1][i]
		local p = if u > v then p00 + (p10 - p00) * u + (p11 - p10) * v else p00 + (p11 - p01) * u + (p01 - p00) * v
		local n = if u > v then (p10 - p00):Cross(p11 - p00) else (p11 - p00):Cross(p01 - p00)
		n = n.Unit
		return p + n * (if n:Dot(V(D.x, p.Y - 6, p.Z) - p) > 0 then 0.1 else -0.1)
	end
	-- a crack along the wall: from z0 to z1, at an angle that `at` says, as wide as `wide` says
	local function crack(z0: number, z1: number, n: number, at: (number, number) -> number, wide: (number) -> number)
		local last = nil
		for q = 0, n do
			local u = q / n
			local z = z0 + (z1 - z0) * u
			local a = at(z, u)
			local turn = wide(u) / (arch(a + 0.5, z, 0) - arch(a - 0.5, z, 0)).Magnitude
			local x, y = add(ember, onWall(a - turn, z), glow), add(ember, onWall(a + turn, z), glow)
			if last then
				inward(ember, last[1], last[2], y)
				inward(ember, last[1], y, x)
			end
			last = { x, y }
		end
	end
	for k = 1, 2 do
		crack(FROM, TO, if low then 16 else 48, function(z)
			return seamAt(k, z)
		end, function(u)
			return (0.12 + 0.26 * abs(noise(u * 9, k * 3.3, 2)) * 2) * min(1, 7 * u + 0.1, 7 * (1 - u) + 0.1)
		end)
	end
	-- (and what runs out of them, up and down the wall)
	for k = 1, if low then 2 else 6 do
		local of = k % 2 + 1
		local z0 = FROM + (TO - FROM) * (k - 0.5) / (if low then 2 else 6)
		local long, up = (4 + 5 * h(k, 53)) * (if h(k, 54) > 0.5 then 1 else -1), (0.1 + 0.13 * h(k, 55)) * (if h(k, 56) > 0.45 then 1 else -1) * pi
		local a0 = seamAt(of, z0)
		crack(z0, z0 + long, if low then 3 else 7, function(_, u)
			return a0 + up * u ^ 0.8 + 0.09 * noise(k * 3.1, u * 5, 1)
		end, function(u)
			return 0.2 * (1 - u) + 0.03
		end)
	end
	-- its toes, rough and rounded, one over the other
	local toes = new()
	local many, sides = if low then 13 else 28, if low then 6 else 7
	for i = 1, many do
		local s = (i - 0.5) / many
		local k = hs(i, 41)
		local p = toe(s, k) + V(0, 0, 2.4 * hs(i, 42))
		local z = (5.2 + 7 * s + 3.4 * h(i, 44)) * (if low then 1.45 else 1.22)
		local size = V(z * 1.25, z * (0.3 + 0.14 * h(i, 45)) * (1 - 0.4 * k * k), z * (1.1 + 0.5 * h(i, 46))) / 2
		local f = CF(p) * CFrame.Angles(0, 0.5 * hs(i, 47), 0)
		local tone = STONE:Lerp(PALE, 0.34 * h(i, 49))
		local top = add(toes, f * V(0, size.Y * 0.98, 0), tone:Lerp(PALE, 0.16))
		local rows = {}
		for j, q in { { 0.55, 0.82 }, { 0.9, 0.34 }, { 1, -0.35 } } do
			rows[j] = {}
			for w = 0, sides - 1 do
				local a = (w + 0.22 * hs(i, w + j * 9)) / sides * 2 * pi
				local r = q[1] * (1 + 0.09 * hs(i + j, w + 30))
				rows[j][w] = add(toes, f * V(cos(a) * r * size.X, q[2] * size.Y, sin(a) * r * size.Z), tone:Lerp(WET, if j == 1 then 0.08 elseif j == 2 then 0.35 else 0.8))
			end
		end
		for w = 0, sides - 1 do
			local n = (w + 1) % sides
			tri(toes, top, rows[1][n], rows[1][w])
			for j = 1, 2 do
				tri(toes, rows[j][w], rows[j][n], rows[j + 1][n])
				tri(toes, rows[j][w], rows[j + 1][n], rows[j + 1][w])
			end
		end
	end
	-- the rock, flat on top and broken all round (as the film has it)
	local perch = new()
	local ring = { { 0.55, 0 }, { 0.86, -0.05 }, { 1.0, -0.42 }, { 1.1, -0.75 }, { 1.22, -2.0 }, { 1.12, -7 } }
	local rows = {}
	for j, q in ring do
		rows[j] = {}
		for i = 0, 17 do
			local a = (i + 0.3 * hs(i, j)) / 18 * 2 * pi
			local r = q[1] * (1 + 0.16 * noise(cos(a) * 1.4, sin(a) * 1.4, 3) + 0.07 * hs(i, 9))
			local dark = if j <= 2 then 0.1 elseif j == 3 then 0.35 else 0.8
			rows[j][i] = add(perch, V(0.3 + cos(a) * r * 7.2, 0.68 + q[2] * (1 + 0.5 * hs(i, j + 3)), 1.6 + sin(a) * r * 5.6), STONE:Lerp(PALE, 0.25 * h(i, j)):Lerp(WET, dark))
		end
	end
	local top = add(perch, V(0.3, 0.7, 1.6), STONE:Lerp(PALE, 0.2))
	for i = 0, 17 do
		local w = (i + 1) % 18
		tri(perch, top, rows[1][w], rows[1][i])
		for j = 1, #ring - 1 do
			tri(perch, rows[j][i], rows[j][w], rows[j + 1][w])
			tri(perch, rows[j][i], rows[j + 1][w], rows[j + 1][i])
		end
	end
	return {
		{ name = "BoiloverSkin", mat = "Basalt", b = skin, shine = 0.06 }, { name = "BoiloverPlates", mat = "Slate", b = plates },
		{ name = "BoiloverDoor", mat = "Basalt", b = door }, { name = "BoiloverEmber", mat = "Neon", b = ember, color = glow },
		{ name = "BoiloverRock", mat = "Basalt", b = perch, shine = 0.04 }, { name = "BoiloverToes", mat = "Basalt", b = toes, shine = 0.05 },
	}
end

return Wave
