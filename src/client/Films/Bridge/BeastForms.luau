--!native
--!optimize 2
--[[
	THE SHAPES OF THE HAND THAT COMES THROUGH (film "bridge"; who moves it: Bridge/Beast). Worked out here, on the
	player's own device; no ids, nothing uploaded; an own design.
		Forms.shapes(Shapes)      adds them to the films' common ones (once)
		Forms.HAND                where its joints are and how long its bones, in studs (Beast builds its skeleton of them)
	A limb's own frame: it runs from its joint (0, 0, 0) along +Y to the next; +Z is the back of the hand, -Z the palm's
	side, +X the thumb's side. The palm's frame is its middle. Everything is as large as the middle finger's (the others
	are the same shapes, smaller).
	A limb is a dark skin with plates on it that lie like shingles: each comes out from under the one before it, has a keel
	and a worn, lighter edge, and they get smaller toward the joints. Where its hide has burst there are no plates: a
	narrow cut with a light far down in it ("...Lit", a shape of its own).
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, C3 = Vector3.new, Color3.new
local sin, cos, pi, max, min, abs, sqrt, floor, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp, math.exp
local h, hs = F.h, F.hs

local Forms: any = {}
-- the bones
local HAND = {
	long = 34, -- (the palm, from the wrist to the knuckles)
	bones = { 12.2, 9, 6.8 }, -- (a finger's)
	claw = 5, -- (where in the last bone the claw comes out)
	-- a finger: where its knuckle is in the palm, how large, how far it stands out to the side
	fingers = {
		{ name = "index", at = V(11.4, 14.4, -0.6), size = 0.95, splay = -0.14 },
		{ name = "middle", at = V(4, 16, -0.2), size = 1.03, splay = -0.03 },
		{ name = "ring", at = V(-3.9, 14.9, -0.3), size = 0.98, splay = 0.09 },
		{ name = "little", at = V(-11.3, 11.2, -0.8), size = 0.82, splay = 0.26 },
	},
	thumb = { at = V(10.5, -9.5, -3.2), size = 1, root = 14 }, -- (its first bone lies in the ball of the thumb)
	band = 13, -- (the arm is laid in bands, each so long)
}
Forms.HAND = HAND
local CLAW = { long = 18, bend = 1.05, r = 2.6 }
-- the claw's own line: y along, z toward the palm
local function clawLine(s: number): (number, number, number)
	-- (bent more and more toward its tip)
	local y, z, n = 0, 0, 24
	local a = 0
	for i = 1, n do
		local u = (i - 0.5) / n
		if u > s then
			break
		end
		a = CLAW.bend * u ^ 1.25
		y += cos(a) * CLAW.long / n
		z -= sin(a) * CLAW.long / n
	end
	return y, z, CLAW.bend * s ^ 1.25
end
do
	local y, z = clawLine(1)
	HAND.tip = V(0, y, z) -- (a claw's tip in its own frame)
end

local done: any = setmetatable({}, { __mode = "k" })
-- (coarse: for a weak computer, fewer and larger plates)
function Forms.shapes(Shapes: any, coarse: boolean?)
	if done[Shapes] == (coarse == true) then
		return
	end
	done[Shapes] = coarse == true
	local LARGE = if coarse then 2.3 else 1
	local T = Shapes.tools
	local new, vert, tri, quad, flat = T.new, T.vert, T.tri, T.quad, T.flat
	local add = Shapes.add

	-- ── a limb ──
	type Skin = (number, number) -> Vector3 -- (v: 0..1 along it, a: round it, 0 = its back, half a turn = its palm's side, + toward the thumb)
	local function normal(S: Skin, v: number, a: number): Vector3
		local n = (S(v, a + 0.02) - S(v, a - 0.02)):Cross(S(v + 0.01, a) - S(v - 0.01, a))
		return if n.Magnitude > 1e-9 then n.Unit else V(0, 0, 1)
	end
	local function skin(m: any, S: Skin, rows: { number }, na: number, shade: (number, number) -> any)
		local last: any = nil
		for i, v in rows do
			local ring = {}
			for k = 0, na - 1 do
				local a = k / na * 2 * pi
				ring[k + 1] = vert(m, S(v, a), shade(v, a))
			end
			if last then
				for k = 1, na do
					local n = k % na + 1
					quad(m, last[k], last[n], ring[n], ring[k])
				end
			end
			if i == 1 or i == #rows then
				local mid = V(0, 0, 0)
				for k = 0, na - 1 do
					mid += S(v, k / na * 2 * pi) / na
				end
				local c = vert(m, mid, shade(v, pi))
				for k = 1, na do
					local n = k % na + 1
					if i == 1 then
						tri(m, ring[n], ring[k], c)
					else
						tri(m, ring[k], ring[n], c)
					end
				end
			end
			last = ring
		end
	end
	local function wrap(a: number): number
		return (a + pi) % (2 * pi) - pi
	end
	-- where its hide has burst: lines of { v, a }, `w` half as wide as they are in the middle; zigzag, thin out to both ends
	local function burst(o: any, seed: number)
		local list = {}
		for c, path in o.cracks or {} do
			local pts = {}
			local n = #path.at
			for i = 1, n - 1 do
				local p, q = path.at[i], path.at[i + 1]
				local step = if i == n - 1 then 5 else 4
				for k = 0, step - (if i == n - 1 then 0 else 1) do
					local u = k / (if i == n - 1 then step else 4)
					local id = seed * 97 + c * 31 + i * 7 + k
					local jag = (if k == 0 and (i == 1) then 0 else 1) * (if k % 2 == 0 then 1 else -1) * (0.35 + 0.65 * h(id, 1))
					table.insert(pts, { v = p[1] + (q[1] - p[1]) * u + jag * 0.35 / o.long * hs(id, 2), a = p[2] + (q[2] - p[2]) * u + jag * (path.jag or 0.55) / o.round, k = (i - 1 + u) / (n - 1) })
				end
			end
			for i, p in pts do
				local e = if path.open == "start" then min(1, (1 - p.k) * 4) elseif path.open == "both" then 1 else min(1, p.k * 5, (1 - p.k) * 4)
				p.w = path.w * (0.12 + 0.88 * sqrt(max(0, e))) * (0.6 + 0.7 * h(seed + c * 13 + i, 5))
			end
			list[c] = pts
		end
		return list
	end
	local function toCrack(o: any, cracks: any, v: number, a: number): number
		local best = 1e9
		for _, pts in cracks do
			for i = 1, #pts - 1 do
				local p, q = pts[i], pts[i + 1]
				local ax, ay = (v - p.v) * o.long, wrap(a - p.a) * o.round
				local bx, by = (q.v - p.v) * o.long, wrap(q.a - p.a) * o.round
				local k = clamp((ax * bx + ay * by) / max(1e-6, bx * bx + by * by), 0, 1)
				local d = sqrt((ax - bx * k) ^ 2 + (ay - by * k) ^ 2) - (p.w + (q.w - p.w) * k)
				best = min(best, d)
			end
		end
		return best
	end
	-- plates like shingles over a limb, rows from v0 to v1
	local shingles2: any
	local function shingles(m: any, lit: any, S: Skin, o: any, cracks: any)
		if o.belly then -- (the palm's side has broad ones, low, one or two across it)
			local own = table.clone(o)
			local turned = {}
			for c, pts in cracks do
				turned[c] = {}
				for i, q in pts do
					turned[c][i] = { v = q.v, a = q.a + pi, w = q.w }
				end
			end
			own.belly, own.seed, own.wide, own.lift, own.step = nil, o.seed + 5, 2.2, 0.085, 0.5
			own.size = function(v)
				return o.size(v) * 0.72
			end
			own.arc = function()
				return o.belly
			end
			shingles2(m, nil, function(v, a)
				return S(v, a + pi)
			end, own, turned)
		end
		shingles2(m, lit, S, o, cracks)
	end
	shingles2 = function(m: any, lit: any, S: Skin, o: any, cracks: any)
		local v, row = o.v0, 0
		while v < o.v1 do
			row += 1
			local L = o.size(v) * LARGE
			-- (even steps round it, measured along its skin)
			local arc = if o.arc then o.arc(v) else pi
			local n = 20
			local at, len = { 0 }, 0
			for i = 1, n do
				len += (S(v, -arc + 2 * arc * i / n) - S(v, -arc + 2 * arc * (i - 1) / n)).Magnitude
				at[i + 1] = len
			end
			local wide = L * (o.wide or 0.95)
			local count = max(2, floor(len / (wide * 0.8) + 0.5))
			local gap = len / count
			for j = 0, count - 1 do
				local s = (j + 0.5 + (if row % 2 == 0 then 0.5 else 0) + 0.13 * hs(row * 53 + j, o.seed)) * gap
				if s > len then
					if arc < pi - 0.01 then
						continue
					end
					s -= len
				end
				local i = 1
				while i < n and at[i + 1] < s do
					i += 1
				end
				local a = -arc + 2 * arc * (i - 1 + (s - at[i]) / max(1e-6, at[i + 1] - at[i])) / n
				local id = o.seed * 1009 + row * 61 + j
				local edge = if arc < pi - 0.01 then clamp((arc - abs(a)) / 0.45, 0, 1) else 1 -- (smaller where they end, at the palm's side)
				local l = L * (0.88 + 0.26 * h(id, 1)) * (0.62 + 0.38 * edge)
				local w = gap * 1.27 * (0.92 + 0.16 * h(id, 2)) * (0.7 + 0.3 * edge)
				local d = toCrack(o, cracks, v + 0.1 * l / o.long, a)
				if d < w * 0.17 then
					continue -- (none where its hide has burst)
				end
				local near = clamp((d - w * 0.17) / (w * 0.6), 0, 1)
				local lift = l * (o.lift or 0.19) * (0.8 + 0.5 * h(id, 3)) * (1 + 0.5 * (1 - near)) -- (bent up along a crack)
				local N = normal(S, v, a)
				local r = max(0.6, (S(v, a + 0.05) - S(v, a - 0.05)).Magnitude / 0.1)
				local dv, da = l / o.long, w / r
				local lean = 0.12 * hs(id, 4) * da
				local function p(k: number, x: number, up: number): Vector3
					return S(min(o.v1 + 0.12, v + k * dv), a + x * da + lean * k) + N * up
				end
				local rl, rr = p(-0.5, -0.34, -0.1 * lift), p(-0.5, 0.34, -0.1 * lift)
				local sl, sr = p(0.14, -0.5, lift * 0.42), p(0.14, 0.5, lift * 0.42)
				local chip = if h(id, 6) < 0.2 then 0.5 else 0.62 -- (some have lost their tip)
				local top = p(chip, 0.04 * hs(id, 7), lift * 0.95)
				local keel = p(0, 0, lift * 1.15)
				local tone = (0.74 + 0.34 * h(id, 8)) * (0.42 + 0.58 * near)
				local cool = 0.98 + 0.1 * hs(id, 9)
				local function c(k: number): Color3
					k *= tone
					return C3(clamp(k * (2 - cool), 0, 1), clamp(k, 0, 1), clamp(k * (0.96 + 0.08 * cool), 0, 1))
				end
				flat(m, { rl, keel, top, sl }, { c(0.3), c(0.62), c(1), c(0.84) })
				flat(m, { keel, rr, sr, top }, { c(0.52), c(0.24), c(0.74), c(0.9) })
				-- (its thickness, in its own shadow)
				local down = N * (lift * 0.95)
				flat(m, { sl, top, top - down, sl - down * 0.5 }, { c(0.14), c(0.16), c(0.04), c(0.04) })
				flat(m, { top, sr, sr - down * 0.5, top - down }, { c(0.16), c(0.14), c(0.04), c(0.04) })
				-- (light under the edge of the ones at a crack)
				if lit and d < w * 0.75 and h(id, 11) < 0.6 then
					local out = N * (-lift * 0.28) + (top - keel).Unit * 0.06
					local low = down * 0.55
					local g = 0.55 * (1 - near)
					flat(lit, { sl + out, top + out, top + out - low, sl + out - low * 0.5 }, { C3(g * 0.3, g * 0.3, g * 0.3), C3(g, g, g), C3(g * 0.5, g * 0.5, g * 0.5), C3(0.05, 0.05, 0.05) })
					flat(lit, { top + out, sr + out, sr + out - low * 0.5, top + out - low }, { C3(g, g, g), C3(g * 0.3, g * 0.3, g * 0.3), C3(0.05, 0.05, 0.05), C3(g * 0.5, g * 0.5, g * 0.5) })
				end
			end
			v += L * (o.step or 0.56) / o.long
		end
	end
	-- the light far down in its cracks: a narrow band, bright in its middle
	local function glowing(lit: any, S: Skin, o: any, cracks: any)
		for c, pts in cracks do
			local last: any = nil
			for i, p in pts do
				local N = normal(S, p.v, p.a)
				local r = max(0.6, (S(p.v, p.a + 0.05) - S(p.v, p.a - 0.05)).Magnitude / 0.1)
				local q, b = pts[max(1, i - 1)], pts[min(#pts, i + 1)]
				local dx, dy = (b.v - q.v) * o.long, wrap(b.a - q.a) * r
				local l = max(1e-6, sqrt(dx * dx + dy * dy))
				-- (across the line: turned by a right angle on the skin)
				local av, aa = -dy / l / o.long, dx / l / r
				local k = 0.7 + 0.3 * h(c * 17 + i, o.seed)
				local e = min(1, (i - 1) / 2, (#pts - i) / 2)
				k *= 0.35 + 0.65 * max(0, e)
				local now = {
					vert(lit, S(p.v - av * p.w, p.a - aa * p.w) + N * 0.2, C3(0.2, 0.15, 0.26)),
					vert(lit, S(p.v, p.a) + N * (0.5 + 0.9 * p.w), C3(k, k, k)),
					vert(lit, S(p.v + av * p.w, p.a + aa * p.w) + N * 0.2, C3(0.2, 0.15, 0.26)),
				}
				if last then
					quad(lit, last[1], now[1], now[2], last[2])
					quad(lit, last[2], now[2], now[3], last[3])
				end
				last = now
			end
		end
	end
	local function both(name: string, S: Skin, o: any)
		local body: any, light: any = nil, nil
		local function build()
			body, light = new(), new()
			local cracks = if o.line then { o.line } else burst(o, o.seed)
			skin(body, S, o.rows, if coarse then max(7, floor((o.na or 14) * 0.5)) else o.na or 14, function(v, a)
				local d = toCrack(o, cracks, v, a)
				local s = (if o.shade then o.shade(v, a) else 0.34) * (if d < 0.8 then 0.22 else 1)
				return C3(s, s * 0.97, s * 1.04)
			end)
			shingles(body, light, S, o, cracks)
			glowing(light, S, o, cracks)
		end
		add(name, function()
			build()
			return body
		end)
		if o.cracks then
			add(name .. "Lit", function()
				build()
				return light
			end)
		end
	end
	local function domed(v: number, c0: number, c1: number): number
		local q = if v < 0 then -v / c0 elseif v > 1 then (v - 1) / c1 else 0
		return sqrt(max(0, 1 - q * q))
	end
	local function line(a: number, b: number, n: number): { number }
		local t = {}
		for i = 0, n do
			t[i + 1] = a + (b - a) * i / n
		end
		return t
	end
	local function rows(c0: number, c1: number, n: number): { number }
		local t = { -c0 * 0.98, -c0 * 0.8, -c0 * 0.45 }
		for _, v in line(0, 1, n) do
			table.insert(t, v)
		end
		for _, v in { 1 + c1 * 0.45, 1 + c1 * 0.8, 1 + c1 * 0.98 } do
			table.insert(t, v)
		end
		return t
	end

	-- a finger's bone: thick at its joints, a pad on the palm's side, a flat sinew along its back
	local function bone(long: number, r0: number, r1: number, pad: number): (Skin, number, number)
		local c0, c1 = r0 * 0.85 / long, r1 * 0.85 / long
		return function(v: number, a: number): Vector3
			local u = clamp(v, 0, 1)
			local r = (r0 + (r1 - r0) * u) * (1 - 0.13 * sin(pi * u)) * domed(v, c0, c1)
			local x, z = sin(a) * r * 0.97, cos(a) * r
			if z > 0 then
				z = z * (0.94 + 0.16 * exp(-(x / (r * 0.35 + 0.01)) ^ 2)) + r * 0.13 * max(0, cos(a)) * (exp(-((v - 0.02) / 0.16) ^ 2) + exp(-((v - 0.98) / 0.16) ^ 2))
			else
				z *= 1.02 + pad * (sin(pi * clamp(u * 1.05, 0, 1)) ^ 2)
			end
			return V(x, v * long, z)
		end, c0, c1
	end
	local function small(most: number, v0: number?, v1: number?)
		-- (large in the middle of a bone, small at its joints)
		return function(v: number): number
			local u = clamp((v - (v0 or 0)) / ((v1 or 1) - (v0 or 0)), 0, 1)
			return most * (0.5 + 0.5 * sin(pi * u) ^ 0.8)
		end
	end
	local function back(v: number): number -- (plates on its back and its sides; the palm's side is bare)
		return 2.25
	end
	local function belly(v: number, a: number): number -- (the palm's side: paler, creased)
		local k = clamp((-cos(a) - 0.3) * 1.6, 0, 1)
		return 0.26 + k * (0.3 + 0.1 * sin(v * 46))
	end
	do
		local S, c0, c1 = bone(HAND.bones[1], 4.05, 3.5, 0.16)
		both("bhPro", S, { seed = 3, long = HAND.bones[1], round = 3.7, rows = rows(c0, c1, 5), na = 14, v0 = -0.16, v1 = 1.02, size = small(3.9, -0.16, 1.1), wide = 0.9, arc = back, belly = 1, shade = belly, cracks = {
			{ w = 0.5, at = { { 0.1, -0.35 }, { 0.34, 0.12 }, { 0.6, -0.16 }, { 0.98, 0.2 } } },
			{ w = 0.36, at = { { 0.34, 0.12 }, { 0.52, 0.62 }, { 0.86, 0.9 } } },
			{ w = 0.34, at = { { 0.3, -1.2 }, { 0.6, -0.95 }, { 0.98, -1.3 } } },
		} })
	end
	do
		local S, c0, c1 = bone(HAND.bones[2], 3.5, 3.05, 0.14)
		both("bhMid", S, { seed = 11, long = HAND.bones[2], round = 3.2, rows = rows(c0, c1, 4), na = 14, v0 = -0.18, v1 = 1, size = small(3.3, -0.18, 1.1), wide = 0.9, arc = back, belly = 1, shade = belly, cracks = {
			{ w = 0.44, at = { { 0, 0.16 }, { 0.36, -0.14 }, { 0.64, 0.2 }, { 1, 0 } } },
			{ w = 0.32, at = { { 0.36, -0.14 }, { 0.6, -0.66 }, { 0.9, -0.8 } } },
			{ w = 0.3, at = { { 0.1, 1.1 }, { 0.6, 0.9 } } },
		} })
	end
	do
		-- (the last one: its plates come together over the claw's root)
		local S, c0, c1 = bone(HAND.bones[3], 3.05, 2.75, 0.2)
		both("bhEnd", S, { seed = 23, long = HAND.bones[3], round = 2.8, rows = rows(c0, c1, 3), na = 12, v0 = -0.2, v1 = 1.02, size = small(3, -0.35, 1.9), wide = 0.86, lift = 0.24, arc = back, belly = 1, shade = belly, cracks = {
			{ w = 0.34, at = { { 0.02, 0.1 }, { 0.4, -0.15 }, { 0.85, 0.12 } } },
		} })
	end
	do
		local S, c0, c1 = bone(HAND.thumb.root, 6.4, 4.3, 0.2)
		both("bhRoot", S, { seed = 31, long = HAND.thumb.root, round = 5.3, rows = rows(c0, c1, 5), na = 14, v0 = 0, v1 = 1.02, size = small(4.2, -0.4, 1.1), wide = 0.9, arc = back, belly = 1, shade = belly })
	end

	-- the claw: a horn bent toward the palm, edged below, ringed near its root, chipped and pale at the tip
	add("bhClaw", function()
		local m = new()
		local n, na = 13, 9
		local last: any = nil
		for i = 0, n do
			local s = (i / n) ^ 0.9
			local y, z, a = clawLine(s)
			local r = CLAW.r * ((1 - s) ^ 0.72 * 0.97 + 0.03) * (1 + 0.11 * (if i % 2 == 0 then 1 else -0.6) * (1 - s) ^ 1.6)
			local fy, fz, dy, dz = cos(a), -sin(a), sin(a), cos(a) -- (along it; toward its back)
			local ring = {}
			for k = 0, na - 1 do
				local b = k / na * 2 * pi
				local up = cos(b)
				local w = sin(b) * 0.74 * (if up < 0 then 1 - 0.62 * up * up else 1)
				local d = if up < 0 then up * 1.12 else up * (0.9 + 0.12 * exp(-(w / 0.2) ^ 2))
				local nick = if up < -0.6 and i > 3 and h(i * 7 + k, 3) < 0.35 then 0.2 * r else 0
				local p = V(w * r, y + dy * (d * r + nick) + fy * 0, z + dz * (d * r + nick) + fz * 0)
				local sh = 0.3 + 0.42 * s ^ 1.5 + (if k % 2 == 0 then 0.07 else -0.05) + 0.1 * max(0, up) + (if i % 2 == 0 then 0.1 else -0.08) * (1 - s) + (if s > 0.86 then 0.2 else 0) + (if up < -0.9 then 0.14 else 0)
				ring[k + 1] = vert(m, p, C3(clamp(sh, 0, 1), clamp(sh * 0.97, 0, 1), clamp(sh * (1.05 - 0.1 * s), 0, 1)))
			end
			if last then
				for k = 1, na do
					local q = k % na + 1
					quad(m, last[k], last[q], ring[q], ring[k])
				end
			end
			last = ring
		end
		local y, z = clawLine(1)
		local tip = vert(m, V(0.1, y, z - 0.1), 0.95)
		for k = 1, na do
			tri(m, last[k], last[k % na + 1], tip)
		end
		return m
	end)

	-- ── the palm: a heel with its two balls, sinews that fan out over its back to four knuckles ──
	local half = F.at({ { -0.2, 9 }, { 0, 9.9 }, { 0.3, 13.8 }, { 0.7, 16.4 }, { 1, 16.3 }, { 1.2, 15.6 } })
	local high = F.at({ { -0.2, 8 }, { 0, 8 }, { 0.35, 6.9 }, { 0.8, 5.6 }, { 1, 5.1 }, { 1.2, 4.8 } })
	local deep = F.at({ { -0.2, 7.4 }, { 0, 7.6 }, { 0.3, 6.6 }, { 0.62, 4.6 }, { 0.88, 5 }, { 1.2, 4.6 } })
	local function palm(v: number, a: number): Vector3
		local k = domed(v, 0.17, 0.13)
		local s, c = sin(a), cos(a)
		local x = (if s < 0 then -1 else 1) * abs(s) ^ 0.82 * half(v) * (0.84 + 0.16 * k)
		local f = abs(c) ^ 0.72
		local u = clamp(v, 0, 1)
		local y = -HAND.long / 2 + HAND.long * v - ((x - 4) / 17) ^ 2 * 5.2 * u * u
		if c > 0 then
			local z = high(v) * f * (1 - 0.2 * (x / 16) ^ 2)
			for i, q in HAND.fingers do
				local way = F.ease.io((u - 0.02) / 0.9)
				local lx = q.at.X * (0.3 + 0.7 * way)
				z += 1.9 * exp(-((x - lx) / 1.25) ^ 2) * F.bump(0.02, 0.3, 0.9, 1.05, v) * f
				z += 3.3 * exp(-((x - q.at.X) / 2.7) ^ 2 - ((y - q.at.Y + 0.6) / 3.2) ^ 2) * f
				local _ = i
			end
			return V(x, y, z * k)
		end
		local z = deep(v) * f
		z += 2.9 * exp(-((x - 9.5) / 6) ^ 2 - ((y + 7.5) / 8.5) ^ 2) * f -- (the ball of the thumb)
		z += 2.5 * exp(-((x + 9.5) / 5) ^ 2 - ((y + 6) / 10) ^ 2) * f -- (and the other side's)
		z += 1.5 * exp(-((y - 11.5 + ((x - 4) / 17) ^ 2 * 5) / 3.4) ^ 2) * f -- (pads under the knuckles)
		z -= 1.9 * exp(-((x - 0.5) / 6) ^ 2 - ((y - 1) / 7) ^ 2) * f
		return V(x, y, -z * k)
	end
	both("bhPalm", palm, { seed = 41, long = HAND.long, round = 13, rows = { -0.165, -0.13, -0.07, 0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.76, 0.86, 0.94, 1, 1.06, 1.1, 1.126 }, na = 30, v0 = -0.1, v1 = 1.02, wide = 0.98,
		size = function(v)
			return 5.3 * (0.6 + 0.4 * sin(pi * clamp((v + 0.1) / 1.14, 0, 1)) ^ 0.7)
		end,
		belly = 1.2,
		arc = function()
			return 1.86
		end,
		shade = function(v, a)
			local k = clamp((-cos(a) - 0.1) * 1.5, 0, 1)
			return 0.26 + k * (0.26 + 0.12 * math.noise(v * 9, a * 5, 3) - 0.16 * exp(-((math.noise(v * 3, a * 1.6, 8)) / 0.07) ^ 2)) -- (lines in the palm)
		end,
		cracks = {
			{ w = 0.8, jag = 1.2, at = { { -0.08, 0.12 }, { 0.16, -0.04 }, { 0.36, 0.16 }, { 0.58, 0.04 }, { 0.78, 0.26 }, { 0.98, 0.22 } } },
			{ w = 0.6, jag = 1, at = { { 0.36, 0.16 }, { 0.52, 0.5 }, { 0.72, 0.56 }, { 0.96, 0.86 } } },
			{ w = 0.6, jag = 1, at = { { 0.16, -0.04 }, { 0.38, -0.34 }, { 0.58, -0.36 }, { 0.8, -0.62 }, { 0.97, -0.58 } } },
			{ w = 0.5, jag = 0.9, at = { { 0.58, -0.36 }, { 0.74, -0.14 }, { 0.95, -0.2 } } },
			{ w = 0.42, jag = 0.8, at = { { 0.38, -0.34 }, { 0.46, -0.85 }, { 0.7, -1.15 } } },
			{ w = 0.42, jag = 0.8, at = { { 0.52, 0.5 }, { 0.46, 0.95 }, { 0.62, 1.3 } } },
			{ w = 0.46, jag = 1, at = { { 0.2, 2.9 }, { 0.45, 3.3 }, { 0.7, 3.05 } } },
		} })

	-- ── the arm, in bands one after the other: two swellings on its back, sinews on the palm's side ──
	local function arm(seed: number): Skin
		return function(v: number, a: number): Vector3
			local w = sin(2 * pi * v)
			local r = 12.4 + 1.1 * exp(-(wrap(a - 0.75) / 0.5) ^ 2) + 0.9 * exp(-(wrap(a + 0.8) / 0.42) ^ 2)
			r += 0.75 * exp(-(wrap(a - 2.75) / 0.16) ^ 2) + 0.75 * exp(-(wrap(a + 2.85) / 0.16) ^ 2) -- (two sinews)
			r += w * 0.3 * sin(a * 3 + seed)
			local c = cos(a)
			return V(sin(a) * r, v * HAND.band, c * r * (if c > 0 then 0.9 else 0.86))
		end
	end
	local function armShade(v: number, a: number): number
		local k = clamp((-cos(a) - 0.55) * 2, 0, 1)
		return 0.26 + k * 0.18
	end
	both("bhArm1", arm(1), { seed = 53, long = HAND.band, round = 12, rows = line(-0.06, 1.06, 4), na = 22, v0 = 0, v1 = 0.98, size = function()
		return 5.8
	end, wide = 0.92, step = 0.53, shade = armShade, cracks = {
			{ w = 0.85, jag = 1.3, open = "both", at = { { -0.02, 0.1 }, { 0.3, 0.32 }, { 0.62, -0.02 }, { 1.02, 0.1 } } },
			{ w = 0.6, jag = 1, at = { { 0.3, 0.32 }, { 0.5, 0.75 }, { 0.9, 1.05 } } },
			{ w = 0.7, jag = 1.1, open = "both", at = { { -0.02, -1.5 }, { 0.4, -1.3 }, { 0.7, -1.62 }, { 1.02, -1.5 } } },
			{ w = 0.55, jag = 1, at = { { 0.05, 2.4 }, { 0.5, 2.15 }, { 0.95, 2.45 } } },
		} })
	both("bhArm2", arm(3), { seed = 67, long = HAND.band, round = 12, rows = line(-0.06, 1.06, 4), na = 22, v0 = 0, v1 = 0.98, size = function()
		return 5.8
	end, wide = 0.92, step = 0.53, shade = armShade, cracks = {
			{ w = 0.8, jag = 1.3, open = "both", at = { { -0.02, 0.1 }, { 0.35, -0.14 }, { 0.7, 0.24 }, { 1.02, 0.1 } } },
			{ w = 0.55, jag = 1, at = { { 0.35, -0.14 }, { 0.6, -0.55 }, { 0.85, -0.7 } } },
			{ w = 0.7, jag = 1.1, open = "both", at = { { -0.02, -1.5 }, { 0.3, -1.72 }, { 0.65, -1.35 }, { 1.02, -1.5 } } },
			{ w = 0.55, jag = 1, at = { { 0.2, -2.6 }, { 0.6, -2.85 }, { 0.9, -2.55 } } },
		} })
	-- the wrist: small plates, it bends here
	-- (the way of the blade round it: { along, round, half as wide as the cut })
	local cutLine = {}
	for i = 0, 12 do
		local u = -1 + i / 6
		cutLine[i + 1] = { v = 0.5 - 0.3 * u, a = pi + 0.5 + u * 1.45, w = 2.1 * (1 - u * u) ^ 0.7 }
	end
	local function wrist(v: number, a: number): Vector3
		local k = domed(v, 0.3, 0.3)
		local c = cos(a)
		return V(sin(a) * 10.2 * (0.35 + 0.65 * k), v * 12 - 6, c * (if c > 0 then 8.2 else 7.8) * (0.3 + 0.7 * k))
	end
	both("bhWrist", wrist, { seed = 71, long = 12, round = 9, rows = { -0.29, -0.2, 0, 0.25, 0.5, 0.75, 1, 1.2, 1.29 }, na = 20, v0 = -0.16, v1 = 1.1, size = function()
		return 3.6
	end, wide = 1, step = 0.58, lift = 0.19, shade = armShade })
	-- (and as it is once it is cut: no plates where the blade went through, those beside it bent up)
	both("bhWristCut", wrist, { seed = 71, long = 12, round = 9, rows = { -0.29, -0.2, 0, 0.25, 0.5, 0.75, 1, 1.2, 1.29 }, na = 20, v0 = -0.16, v1 = 1.1, size = function()
		return 3.6
	end, wide = 1, step = 0.58, lift = 0.24, shade = armShade, line = cutLine })

	-- the cut across it, clean through: one straight slit from flank to flank, deep, with a white-hot line at the bottom of it
	local function cut(u: number, x: number): Vector3 -- (u -1..1 along it, x -1..1 across)
		local a = pi + 0.35 + u * 1.9
		local p = wrist(0.5 - 0.34 * u, a)
		local open = (1 - abs(u) ^ 5) ^ 0.8 * (0.82 + 0.18 * (1 - u) / 2)
		local n = V(p.X / 150, 0, p.Z / 90).Unit
		return p + V(0, x * 2.3 * open * (1 + 0.1 * hs(floor(u * 9 + 20), 3)), 0) + n * (0.15 + 1.05 * abs(x) ^ 0.7)
	end
	add("bhCut", function() -- (white along its middle, violet beside it, black to its lips)
		local m = new()
		local last: any = nil
		local LIT = { { -1, 0.02 }, { -0.62, 0.07 }, { -0.3, 0.26 }, { -0.13, 1 }, { 0.13, 1 }, { 0.3, 0.26 }, { 0.62, 0.07 }, { 1, 0.02 } }
		for i = 0, 30 do
			local u = -1 + i / 15
			local ring = {}
			for k, q in LIT do
				local s = q[2] * (if q[2] == 1 then 1 else 0.75 + 0.5 * h(i, k))
				ring[k] = vert(m, cut(u, q[1]), C3(s * (if q[2] == 1 then 1 else 0.8), s * (if q[2] == 1 then 1 else 0.62), s))
			end
			if last then
				for k = 1, #LIT - 1 do
					quad(m, last[k], ring[k], ring[k + 1], last[k + 1])
				end
			end
			last = ring
		end
		return m
	end)
	add("bhLips", function()
		local m = new()
		for _, side in { -1, 1 } do
			for i = 0, 19 do
				local u0, u1 = -1 + i / 10, -1 + (i + 1.25) / 10
				local um = (u0 + u1) / 2 + 0.03 * hs(i, side + 4)
				local out = cut(um, 0)
				out = V(out.X / 150, 0, out.Z / 90).Unit
				local a, b = cut(u0, side * 0.96), cut(min(1, u1), side * 0.96)
				local up = V(0, side, 0)
				local tall = (0.9 + 1.5 * h(i, side + 7)) * (1 - um * um * 0.7)
				local top = cut(um, side * 1.05) + out * tall + up * tall * 0.55
				local base = cut(um, side * 1.25) + up * (1.4 + tall * 0.5) - out * 0.4
				flat(m, { a, b, top }, { C3(0.5, 0.48, 0.56), C3(0.42, 0.4, 0.48), C3(1, 0.97, 1) })
				flat(m, { b, base, top }, { C3(0.3, 0.3, 0.34), C3(0.24, 0.23, 0.28), C3(0.9, 0.88, 0.95) })
				flat(m, { base, a, top }, { C3(0.24, 0.23, 0.28), C3(0.36, 0.35, 0.4), C3(0.9, 0.88, 0.95) })
			end
		end
		return m
	end)
	-- a plate that came off
	add("bhPlate", function()
		local m = new()
		local out = { V(-0.2, -0.5, 0.02), V(0.16, -0.46, 0.02), V(0.4, -0.12, -0.03), V(0.3, 0.18, 0), V(0.02, 0.56, 0.12), V(-0.33, 0.12, 0), V(-0.41, -0.16, -0.03) }
		local keel, low = { V(-0.02, -0.4, 0.07), V(0.01, 0.02, 0.17) }, V(0, -0.05, -0.05)
		for i, p in out do
			local q = out[i % #out + 1]
			local s, e = 0.62 + 0.38 * clamp(p.Y + 0.5, 0, 1), 0.62 + 0.38 * clamp(q.Y + 0.5, 0, 1)
			local a, b = if p.Y < -0.3 then keel[1] else keel[2], if q.Y < -0.3 then keel[1] else keel[2]
			if a == b then
				flat(m, { p, q, a }, { s, e, 0.7 })
			else
				flat(m, { p, q, b, a }, { s, e, 0.7, 0.55 })
			end
			flat(m, { q, p, low }, { 0.34, 0.34, 0.2 })
		end
		return m
	end)

	-- a lump of the road: a broken slab, black on top, paler where it broke
	add("bhLump", function()
		local m = new()
		local top, low = {}, {}
		for i = 1, 6 do
			local a = (i + 0.3 * hs(i, 21)) / 6 * 2 * pi
			local r = 0.5 * (0.72 + 0.28 * h(i, 22))
			top[i], low[i] = V(cos(a) * r, 0.14 + 0.05 * hs(i, 23), sin(a) * r), V(cos(a + 0.2) * r * 0.66, -0.17 - 0.09 * h(i, 24), sin(a + 0.2) * r * 0.66)
		end
		for i = 1, 6 do
			local j = i % 6 + 1
			local s = 0.75 + 0.25 * h(i, 25)
			flat(m, { top[i], top[j], low[j], low[i] }, C3(s, s * 0.94, s * 0.88))
			flat(m, { top[j], top[i], V(0, 0.18, 0) }, 0.42)
			flat(m, { low[i], low[j], V(0, -0.3, 0) }, C3(0.5, 0.46, 0.43))
		end
		return m
	end)

	-- the road where a claw goes in and is drawn through it: from there (0) along +Y (1); lies flat, +Z is up
	add("bhFurrow", function()
		local m = new()
		-- the furrow itself
		for i = 0, 7 do
			local a, b = i / 8, (i + 1) / 8
			local w0, w1 = 1.5 * (1 - 0.3 * a) * (0.8 + 0.4 * h(i, 1)), 1.5 * (1 - 0.3 * b) * (0.8 + 0.4 * h(i + 1, 1))
			flat(m, { V(-w0, a, 0.05), V(w0, a, 0.05), V(w1, b, 0.05), V(-w1, b, 0.05) }, 0.1)
		end
		-- cracks that run out from it
		for i = 1, 13 do
			local a = i / 13 * 2 * pi + 0.3 * hs(i, 2)
			local y = if i % 2 == 0 then 0.06 else 0.75
			local d = V(cos(a), 0, 0)
			local long, w = 3.5 + 4.5 * h(i, 3), 0.28 + 0.2 * h(i, 4)
			local from = V(d.X * 0.8, y, 0.06)
			local knee = V(d.X * long * 0.55, y + sin(a) * 0.3 * 0.55 + 0.03 * hs(i, 5), 0.06)
			local tip = V(d.X * long, y + sin(a) * 0.3, 0.06)
			flat(m, { from - V(0, w * 0.1, 0), knee - V(0, w * 0.06, 0), knee + V(0, w * 0.06, 0), from + V(0, w * 0.1, 0) }, 0.12)
			flat(m, { knee - V(0, w * 0.06, 0), tip, knee + V(0, w * 0.06, 0) }, 0.14)
		end
		-- lumps of it pressed up along both sides
		for i = 0, 13 do
			local s = if i % 2 == 0 then 1 else -1
			local y = (i + 0.5) / 14 + 0.03 * hs(i, 6)
			local w, l, up = 1.5 + 1.3 * h(i, 7), 0.085 + 0.05 * h(i, 8), 0.7 + 1.5 * h(i, 9)
			local x = s * (1 + 0.5 * h(i, 10))
			local a, b = V(x, y - l, up), V(x + s * 0.3, y + l * 0.8, up * 0.8)
			local c, d = V(x + s * w, y + l * 0.9, 0), V(x + s * w, y - l * 0.8, 0)
			local e, f = V(x - s * 0.4, y - l * 0.9, 0), V(x - s * 0.3, y + l * 0.7, 0)
			local sh = 0.8 + 0.2 * h(i, 11)
			local function face(p: { Vector3 }, k: number)
				if s < 0 then
					local o = {}
					for j = #p, 1, -1 do
						table.insert(o, p[j])
					end
					p = o
				end
				flat(m, p, k)
			end
			face({ a, d, c, b }, sh)
			face({ e, a, b, f }, sh * 0.42)
			face({ e, d, a }, sh * 0.6)
			face({ f, b, c }, sh * 0.7)
		end
		return m
	end)

	-- ── eyes ──
	local function almond(a: number): (number, number)
		local c, s = cos(a), sin(a)
		return (if c < 0 then -1 else 1) * abs(c) ^ 0.85 * 0.5, s * abs(s) ^ 0.35 * 0.25 * (1 - 0.35 * c)
	end
	add("bhEye", function() -- (1 wide; looks along +Z)
		local m = new()
		local n = 22
		local mid = vert(m, V(0, 0, 0.09), C3(1, 0.96, 1))
		local last: any = nil
		for r = 1, 5 do
			local ring = {}
			for k = 0, n - 1 do
				local a = k / n * 2 * pi
				local ax, ay = almond(a)
				-- (a round iris inside, the almond outside)
				local q = r / 5
				local rx, ry = cos(a) * 0.2, sin(a) * 0.2
				local x = if q <= 0.6 then rx * q / 0.6 else rx + (ax - rx) * (q - 0.6) / 0.4
				local y = if q <= 0.6 then ry * q / 0.6 else ry + (ay - ry) * (q - 0.6) / 0.4
				-- (hot round the slit, violet to the rim of the iris, the ball itself all but black)
				local sh = if r == 1 then 1 elseif r == 2 then 0.86 - 0.1 * h(k, 2) elseif r == 3 then 0.34 - 0.06 * h(k, 3) elseif r == 4 then 0.07 else 0.03
				local red, green = if r <= 1 then 1 elseif r == 2 then 0.8 else 0.66, if r <= 1 then 0.96 elseif r == 2 then 0.62 else 0.42
				ring[k + 1] = vert(m, V(x, clamp(y, -abs(ay) - 0.02, abs(ay) + 0.02), 0.09 * (1 - q * q)), C3(sh * red, sh * green, sh))
			end
			for k = 1, n do
				local q = k % n + 1
				if last then
					quad(m, last[k], ring[k], ring[q], last[q])
				else
					tri(m, mid, ring[k], ring[q])
				end
			end
			last = ring
		end
		return m
	end)
	add("bhPupil", function() -- (a slit, waisted in the middle; 1 high)
		local m = new()
		for _, s in { -1, 1 } do
			local pts = { V(0, -0.01, 0), V(0.055, -0.01, 0), V(0.1, 0.15, 0), V(0.065, 0.33, 0), V(0.012, 0.5, 0), V(-0.05, 0.33, 0), V(-0.085, 0.15, 0), V(-0.055, -0.01, 0) }
			for i = 2, #pts - 1 do
				local a, b, c = pts[1], pts[i], pts[i + 1]
				flat(m, if s > 0 then { a, b, c } else { a * V(1, -1, 1), c * V(1, -1, 1), b * V(1, -1, 1) }, 1)
			end
		end
		return m
	end)
	add("bhLid", function() -- (folds of hide round it, 1 wide like the eye)
		local m = new()
		local n = 26
		local last: any = nil
		for r = 0, 4 do
			local ring = {}
			for k = 0, n - 1 do
				local a = k / n * 2 * pi
				local x, y = almond(a)
				local q = r / 4
				local g = 1 + q * (0.5 + 0.16 * hs(k, 4)) + (if r % 2 == 1 then 0.05 else 0)
				local z = if r % 2 == 1 then 0.11 - 0.05 * q else 0.03 - 0.08 * q
				local s = (if r == 0 then 0.5 elseif r % 2 == 1 then 0.95 - 0.5 * q else 0.3 - 0.24 * q) * (0.7 + 0.3 * h(k, r))
				ring[k + 1] = vert(m, V(x * g, y * (g + q * 0.55), z), C3(s, s * 0.95, s))
			end
			if last then
				for k = 1, n do
					local q = k % n + 1
					quad(m, last[k], ring[k], ring[q], last[q])
				end
			end
			last = ring
		end
		return m
	end)
end
return Forms
