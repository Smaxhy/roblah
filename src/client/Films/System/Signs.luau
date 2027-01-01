--!native
--!optimize 2
--[[
	THIN LINES IN THE AIR (film "system"): what THE SYSTEM looks at the Hunter with, its broken rings, the wave it makes
	with one finger, the armor that flies to it, the weapons that turn round it.
		Signs.new(X) -> s     s.at(t)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local Signs = {}
function Signs.new(X: any): any
	local kit, pile, low = X.kit, X.pile, X.low
	local Q: any = {}
	local function wires(mesh: string, n: number): any
		return pile({ mesh = mesh, n = n, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	end
	local ring, fine, six, three, marks = wires("lineRing", 16), wires("lineRingFine", 22), wires("lineHex", 16), wires("lineTri", 10), wires("lineMarks", 8)
	local hair = pile({ shape = "block", n = 90, mat = "Neon", color = X.PALE, cast = false, fixed = true }) -- (single thin lines)
	local pane = pile({ shape = "block", n = 12, mat = "Glass", color = rgb(190, 206, 240), clear = 0.9, cast = false, fixed = true })
	local function stroke(a: Vector3, b: Vector3, w: number, c: Color3, clear: number)
		local d = b - a
		if d.Magnitude > 1e-3 then
			hair.add(F.along((a + b) / 2, d, V(0.2, 0.3, 1)), V(w, d.Magnitude, w), c, clear)
		end
	end
	Q.stroke = stroke

	-- ═════ THE SCAN ═════ 11.3 to 13.5 round the Hunter
	local function scan(t: number)
		if t < X.SCAN or t > 13.75 then
			return
		end
		local P = X.P + V(0, -0.2, 0)
		local come, go = E.out3(F.span(X.SCAN, X.SCAN + 0.4, t)), E.into(F.span(13.3, 13.6, t))
		local sick = X.sick(t) -- (how far its sums have gone wrong)
		local function jerk(i: number): number
			local q = floor(t * 22)
			return if h(q, i) < sick * 0.5 then hs(q, i + 3) * sick else 0
		end
		local a = (1 - go) * come
		local function c(k: number): number
			return 1 - a * k
		end
		local VIO = rgb(150, 118, 255)
		local col = F.mix(X.PALE, VIO, 0.3 + 0.5 * sick)
		-- one ring goes up and down the body, reading it; two stand upright round it and turn
		local y = -2.7 + 5.8 * (0.5 - 0.5 * cos((t - X.SCAN) * 4.2))
		ring.add(CF(P + V(jerk(1), y, 0)) * A(pi / 2, 0, 0), V(2.5, 2.5, 2.5) * (0.6 + 0.4 * come), col, c(0.85))
		fine.add(CF(P + V(jerk(1), y - 0.35, 0)) * A(pi / 2, 0, 0), V(2.5, 2.5, 2.5), col, c(0.6))
		marks.add(CF(P) * A(0, t * 0.8 + jerk(2), 0) * A(0.1, 0, t * 0.5), 4.1 * (1.5 - 0.5 * come), col, c(0.8))
		marks.add(CF(P) * A(0, -t * 0.5 + 1.6 + jerk(3), 0) * A(-0.12, 0, -t * 0.7), 5.2 * (1.5 - 0.5 * come), X.PALE, c(0.55))
		six.add(CF(P + V(0, -2.6, 0)) * A(pi / 2, 0, t * 0.6), 3.6 * come, col, c(0.8))
		six.add(CF(P + V(0, -2.55, 0)) * A(pi / 2, 0, -t * 0.4), 5.6 * come, X.PALE, c(0.45))
		three.add(CF(P + V(0, 3.4, 0)) * A(pi / 2, 0, -t * 1.1), 1.5 * come, col, c(0.75))
		-- a cage of corners that closes in
		local s = 3.4 + 3 * (1 - come) + 0.4 * sick * hs(floor(t * 15), 9)
		for k = 0, 7 do
			local q = V(if k % 2 == 0 then -1 else 1, if floor(k / 2) % 2 == 0 then -1 else 1, if k < 4 then -1 else 1)
			local turn = CF(P) * A(0, 0.3 * (t - X.SCAN), 0)
			local corner = V(q.X * s, q.Y * 3.4, q.Z * s)
			for d = 1, 3 do
				local e = if d == 1 then V(-q.X * 0.9, 0, 0) elseif d == 2 then V(0, -q.Y * 0.9, 0) else V(0, 0, -q.Z * 0.9)
				stroke(turn * corner, turn * (corner + e), 0.05, col, c(0.85))
			end
		end
		-- panes of glass that turn round the body, each with lines on it: one for the body, one for the weapon, one for
		-- what runs in it
		for i = 0, 3 do
			local ang = 0.5 + i * pi / 2 + (t - X.SCAN) * (if i % 2 == 0 then 0.5 else 0.42) + jerk(10 + i) * 0.3
			local r = 4.9 + 0.5 * (i % 2)
			local w, hh = 2.3 + 0.5 * (i % 3), 2.8 - 0.4 * (i % 2)
			local cf = CF(P) * A(0, ang, 0) * CF(jerk(20 + i), 0.6 + 0.7 * sin(i * 2.2), -r) * A(0, 0, 0.12 * jerk(30 + i))
			pane.add(cf, V(w, hh * come, 0.05), nil, 1 - 0.1 * a)
			local function on(x: number, yy: number): Vector3
				return cf * V(x * w / 2, yy * hh / 2 * come, 0.05)
			end
			stroke(on(-1, 1), on(1, 1), 0.035, col, c(0.8))
			stroke(on(-1, -1), on(1, -1), 0.035, col, c(0.8))
			stroke(on(-1, 1), on(-1, 0.55), 0.035, col, c(0.8))
			stroke(on(1, -1), on(1, -0.55), 0.035, col, c(0.8))
			for l = 0, if low then 2 else 4 do
				local yy = 0.72 - l * 0.34
				local long = 0.35 + 1.1 * h(i * 7 + l, 2 + floor(t * (3 + 9 * sick)))
				stroke(on(-0.82, yy), on(-0.82 + long, yy), 0.05, if sick > 0.5 and h(l, floor(t * 20)) < 0.4 then VIO else X.PALE, c(0.65))
			end
		end
	end

	-- ═════ THE RINGS BEHIND IT ═════ and how wide they get
	local R0 = { 0.34, 0.46, 0.585, 0.73 }
	local GROWN = { 34, 58, 190, 310 }
	local ROLL = { 0.34, -0.22, 0.16, -0.12 }
	local TILT = { { 0.1, 0.06 }, { -0.14, 0.1 }, { 1.18, -0.4 }, { -0.9, 0.5 } }
	local BOWS = { { 1, 1, 2, 1 }, { 3, 2, 3 }, { 1, 3, 1, 2 }, { 3, 3, 2, 3 } }
	function X.ringTurn(i: number, t: number): number
		-- (still as stone until it wakes, one after another; they jerk when it does something)
		local t0 = 9.55 + 0.16 * i
		local u = max(0, t - t0)
		return i * 1.1 + ROLL[i] * 2.1 * (u - 0.4 * (1 - exp(-u * 2.5))) + 0.5 * (1 - exp(-max(0, t - X.THERE) * 3)) + 1.6 * E.io(F.span(25.1, 26.2, t))
	end
	local own = X.cast.sys.r.J.Ring1 ~= nil
	local function rings(t: number)
		if t < 8.9 then
			return
		end
		local at, tall = X.cast.place(t)
		local chest = at * CF(0, 0.63 * tall, 0.13 * tall)
		local grow = E.io5(F.span(25.15, 26.5, t))
		if own and grow <= 0 then
			return
		end
		local lit = E.io(F.span(9.6, 10.8, t)) * (0.5 + 0.1 * sin(t * 2)) + 0.5 * F.hit(t - 13.5, 0.3) + 0.5 * F.hit(t - X.SLAM, 0.4) + 0.25 * grow
		for i = 1, 4 do
			local r = R0[i] * tall
			local big = GROWN[i]
			local R = r + (big - r) * grow
			local tl = TILT[i]
			local mid = chest.Position:Lerp(if i < 3 then chest * V(0, 4 * i, 5 * i) else V(0, 20 + 12 * i, 0), grow)
			local cf = CF(mid) * chest.Rotation * A(tl[1] * grow + 0.07 * sin(t * 0.6 + i), tl[2] * grow + 0.05 * sin(t * 0.5 + 2 * i), 0) * A(0, 0, X.ringTurn(i, t))
			local list = BOWS[i]
			local a = 0
			local free = (2 * pi - (function()
				local sum = 0
				for _, b in list do
					sum += X.BOWS[b]
				end
				return sum
			end)()) / #list
			for k, b in list do
				a += X.BOWS[b] / 2 + free * (0.7 + 0.6 * h(i, k)) / 2
				-- (broken: one piece of each ring hangs a little out of it)
				local off = if k == 2 then 0.05 else 0.01 * hs(i, k)
				local p = cf * A(0, 0, a) * CF(off * R, 0, 0.03 * R * hs(k, i)) * A(0, 0.06 * hs(i + k, 2), 0)
				X.bow(b, p, V(R, R, R * (0.9 - 0.45 * grow)), F.mix(rgb(150, 150, 176), rgb(186, 186, 214), grow), lit)
				a += X.BOWS[b] / 2 + free * (0.7 + 0.6 * h(i, k)) / 2
			end
			-- grown, each is more than a ring: a frame of lines stands in it
			if grow > 0.25 then
				-- (thin ones, far away: never a bar across the picture)
				local k = F.span(0.25, 0.9, grow)
				if i < 3 then
					local turn = cf * A(0, 0, -2 * X.ringTurn(i, t))
					for e = 1, 6 do
						local a0, a1 = e / 6 * 2 * pi, (e + 1) / 6 * 2 * pi
						stroke(turn * V(cos(a0) * R * 0.9, sin(a0) * R * 0.9, 0), turn * V(cos(a1) * R * 0.9, sin(a1) * R * 0.9, 0), 0.16, rgb(170, 166, 220), 1 - 0.45 * k)
					end
				end
			end
		end
	end

	-- ═════ WHERE REALITY SLIPS ═════ a moment before it is there; and the wave from one finger
	local function slip(t: number)
		local u = t - X.THERE
		if u > -0.12 and u < 0.5 then
			local c = CF(X.cast.place(t).Position + V(0, 15, 6))
			local k = F.span(-0.12, 0.5, u)
			-- (six-cornered, one in the other, opening: thin as hairs)
			for i = 0, 2 do
				local R = 5 + 30 * E.out3(k) + i * 5
				local turn = c * A(0, 0, i * 0.5 + u * 3)
				for e = 0, 5 do
					local a0, a1 = e * pi / 3, (e + 1) * pi / 3
					stroke(turn * V(cos(a0) * R, sin(a0) * R, 0), turn * V(cos(a1) * R, sin(a1) * R, 0), 0.14, if i == 1 then rgb(160, 130, 255) else X.PALE, 1 - 0.8 * (1 - k))
				end
			end
			-- the picture is torn in slices for a blink
			for i = 1, 7 do
				if u < 0.14 then
					local y = -14 + i * 4.4
					local x = 26 * hs(i, 1)
					stroke(c * V(x - 9 * h(i, 2), y, 2), c * V(x + 9 * h(i, 4), y, 2), 0.07, X.PALE, 0.35 + 4 * abs(u))
				end
			end
		end
		u = t - X.FLICK
		if u > 0 and u < 1.5 then
			local from = X.cast.catch + V(0, 0, 2)
			-- pressed air: thin rings, one after another, wider and wider, and a six-cornered frame that turns between them
			for i = 0, 5 do
				local w = u - 0.04 * i
				if w > 0 then
					local z = 250 * (1 - exp(-w * 1.5))
					local R = 3 + 92 * (1 - exp(-w * 2.1))
					local k = clamp(1 - w / 1.35, 0, 1)
					local cf = CF(from + V(0, z * 0.05 - 0.06 * R * (1 - k), z)) * A(0, 0.03 * i, i * 0.35 + w * 1.5)
					if i % 3 == 1 then
						for e = 0, 5 do
							local a0, a1 = e * pi / 3, (e + 1) * pi / 3
							stroke(cf * V(cos(a0) * R * 1.06, sin(a0) * R * 1.06, 0), cf * V(cos(a1) * R * 1.06, sin(a1) * R * 1.06, 0), 0.12 + R * 0.004, if i == 1 then rgb(160, 132, 255) else X.PALE, 1 - 0.75 * k)
						end
					else
						X.ring(cf * A(pi / 2, 0, 0), R, 0.5 + 3.4 * w, rgb(214, 222, 248), 1 - k, 0.8)
					end
				end
			end
			-- what it tears along: splinters of light and of stone, all one way
			for i = 1, if low then 18 else 40 do
				local w = u - 0.2 * h(i, 1)
				if w > 0 and w < 0.8 then
					local a, r = h(i, 2) * 2 * pi, (4 + 34 * h(i, 3)) * (1 - exp(-w * 4))
					local z = 210 * (1 - exp(-w * (1.6 + h(i, 4))))
					local p = from + V(sin(a) * r, cos(a) * r * 0.7 + z * 0.02, z)
					if p.Y > 1 then
						if i % 3 == 0 then
							X.void.scrap(CF(p) * CFrame.fromAxisAngle(hv(i), w * 9 + i), 0.6 + 1.8 * h(i, 5) ^ 2, nil, E.into(w / 0.8))
						else
							stroke(p, p - V(sin(a) * 0.1, 0, 1) * (5 + 9 * h(i, 6)) * (1 - w), 0.09, X.PALE, 0.35 + 0.65 * w / 0.8)
						end
					end
				end
			end
		end
	end

	-- ═════ ITS ARMOR ═════ pieces of old metal out of the dark, each to its own place
	local arm = { pile({ mesh = "plateA1", n = 30, mat = "Metal", color = rgb(126, 130, 148), fixed = true }), pile({ mesh = "plateA2", n = 30, mat = "Metal", color = rgb(108, 110, 128), fixed = true }) }
	Q.arm = arm
	local ARMOR = {
		-- { joint, side, x, y, z, across, turn about y, tilt }  in its own height
		{ "Torso", 1, 0.17, 0.79, 0, 0.2, -1.2, 0.5 }, { "Torso", -1, 0.17, 0.79, 0, 0.2, -1.2, 0.5 }, { "Torso", 1, 0.21, 0.85, 0.01, 0.15, -1.3, 0.9 }, { "Torso", -1, 0.21, 0.85, 0.01, 0.15, -1.3, 0.9 },
		{ "Torso", 1, 0.055, 0.7, -0.115, 0.13, -0.3, 0 }, { "Torso", -1, 0.055, 0.7, -0.115, 0.13, -0.3, 0 }, { "Torso", 1, 0.05, 0.57, -0.115, 0.11, -0.3, 0 }, { "Torso", -1, 0.05, 0.57, -0.115, 0.11, -0.3, 0 },
		{ "Torso", 1, 0.1, 0.43, -0.06, 0.14, -0.9, 0 }, { "Torso", -1, 0.1, 0.43, -0.06, 0.14, -0.9, 0 }, { "Torso", 1, 0.09, 0.3, -0.07, 0.15, -0.8, 0 }, { "Torso", -1, 0.09, 0.3, -0.07, 0.15, -0.8, 0 },
		{ "Torso", 1, 0.11, 0.96, 0.05, 0.09, -0.5, 1.2 }, { "Torso", -1, 0.11, 0.96, 0.05, 0.09, -0.5, 1.2 },
	}
	local function armor(t: number)
		if t < 25.9 then
			return
		end
		local at, tall = X.cast.place(t)
		local c = X.cast.sys.r
		local torso = c:at("Torso")
		local home = torso * CF(-c.J.Torso.at * c.s)
		for i, q in ARMOR do
			local land = 26.55 + 0.085 * i
			local k = F.span(land - 0.75, land, t)
			if k > 0 then
				local goal = home * CF(q[2] * q[3] * tall, q[4] * tall, q[5] * tall) * A(0, q[2] * q[7], 0) * A(0, pi, q[2] * q[8])
				local a = i * 2.4
				local start = goal.Position + V(sin(a) * 44, 26 + 20 * h(i, 1), cos(a) * 44)
				-- (it circles in, slows, snaps on)
				local e = E.io(k)
				local snap = E.into3(F.span(0.86, 1, k))
				local hover = goal.Position + (goal.Position - at.Position - V(0, 0.6 * tall, 0)).Unit * 4.5 * (1 - snap)
				local p = start:Lerp(hover, e) + V(sin(a + e * 4), 0, cos(a + e * 4)) * 12 * sin(e * pi)
				local cf = CF(p) * goal.Rotation * CFrame.fromAxisAngle(hv(i), 5 * (1 - e) ^ 2)
				local kick = 1 + 0.16 * F.hit(t - land, 0.08)
				if not own or k < 1 then
					arm[i % 2 + 1].add(cf, q[6] * tall * kick * 1.25)
				end
			end
		end
	end
	-- the weapons that turn round it, ready
	local arms = { pile({ mesh = "sBlade", n = 8, mat = "Metal", color = rgb(150, 154, 172), fixed = true }), pile({ mesh = "sSpear", n = 8, mat = "Metal", color = rgb(150, 154, 172), fixed = true }), pile({ mesh = "sHalberd", n = 8, mat = "Metal", color = rgb(150, 154, 172), fixed = true }) }
	local function armory(t: number)
		if t < 26.9 then
			return
		end
		local at, tall = X.cast.place(t)
		for i = 1, 9 do
			local k = E.out3(F.span(26.9 + 0.07 * i, 27.7 + 0.07 * i, t))
			if k > 0 then
				local a = i / 9 * 2 * pi + t * 0.55
				local r = (0.62 + 0.13 * (i % 2)) * tall * 1.25
				local y = (0.5 + 0.13 * (i % 3)) * tall + 0.6 * sin(t * 1.3 + i)
				local p = at.Position + V(sin(a) * r, y - 60 * (1 - k), cos(a) * r)
				local L = (0.5 + 0.1 * (i % 3)) * tall
				-- (points down, leaning the way they go)
				local cf = CF(p) * A(0, a, 0) * A(0, 0, pi + 0.28) * A(0, 0.5 * i + t * 0.8, 0) * CF(0, -L * 0.3, 0)
				arms[i % 3 + 1].add(cf, L)
			end
		end
	end

	-- the fragments that go round it as it comes down
	local function orbit(t: number)
		if t < 16.1 or t > 25.2 then
			return
		end
		local at, tall = X.cast.place(t)
		local now = t
		t = X.still(t)
		local n = if low then 22 else 54
		local come, go = E.io(F.span(16.2, 17.6, t)), E.into(F.span(21.85, 22.0, t))
		if now >= X.THERE then
			come, go, n = E.out3(F.span(22.1, 22.6, t)), E.into(F.span(24.3, 25.1, now)), floor(n * 0.6)
		end
		for i = 1, n do
			local a = i * 2.39996 + t * (0.5 + 0.7 * h(i, 2)) * (if i % 7 == 0 then -1 else 1)
			local r = tall * (0.55 + 0.75 * h(i, 3)) + 90 * (1 - come)
			local y = tall * (0.05 + 1.05 * h(i, 4)) + 3 * sin(t + i)
			local p = at.Position + V(sin(a) * r, y + 0.2 * r * sin(a + i % 3), cos(a) * r)
			local size = (0.8 + 4.4 * h(i, 6) ^ 2.4) * (tall / 64) ^ 0.5
			X.void.scrap(CF(X.aside(p, size * 1.5, 1)) * CFrame.fromAxisAngle(hv(i), t * (0.4 + h(i, 5)) + i), size, nil, 1 - come * (1 - go))
		end
	end

	function Q.at(t: number)
		scan(t)
		rings(t)
		slip(t)
		armor(t)
		armory(t)
		orbit(t)
	end
	return Q
end
return Signs
