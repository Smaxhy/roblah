--!native
--!optimize 2
--[[
	THE SIX WINGS. Each has the build of a great bird's: an upper arm, a forearm and a hand, a row of long
	feathers fanned along them and two shorter rows over their roots, a thick front edge. All of it is worked
	out from the time: how high the wing is lifted, how far it's folded, swept back, grown and closed to the bud.
	The parts further out follow later (each point asks for the time a moment ago), so it bends.
	Worn in a fight (client/ArchFx) they follow the body instead of the film: X.worn = { lift, fold, sweep, size =
	(t) -> number, grown = (k, t) -> 0..1, heat = (k, t) -> 0..1 (dark .. lit), idle, rows = { A, B, C, D } }.
		Wings.new(X) -> X.wings(t), X.tip(k, t) (the point of wing k), X.feather(k, i, t) -> CFrame, length, width
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, rad, floor = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.rad, math.floor
local E, h, hs = F.ease, F.h, F.hs

local Wings = {}
-- side: 1 the Hunter's right; tier: 1 top, 2 middle, 3 low
local SLOT = {
	ice = { side = 1, tier = 1 }, fire = { side = -1, tier = 1 },
	leaf = { side = 1, tier = 2 }, water = { side = -1, tier = 2 },
	sand = { side = 1, tier = 3 }, stone = { side = -1, tier = 3 },
}
Wings.SLOT = SLOT
local BASE, UP, DOWN, FOLD = { 50, 11, -27 }, { 84, 70, 50 }, { -2, -34, -62 }, { -7, -13, -19 }
local LONG = { 1.05, 1, 0.94 }

local LOOK = {
	sand = { mesh = "quill", mat = "Sand", c = { rgb(214, 168, 100), rgb(238, 202, 140), rgb(255, 228, 176) }, clear = 0 },
	water = { mesh = "ripple", mat = "Glass", c = { rgb(18, 104, 176), rgb(44, 158, 214), rgb(142, 224, 246) }, clear = 0.16 },
	ice = { mesh = "crystal", mat = "Glass", c = { rgb(120, 196, 236), rgb(176, 228, 250), rgb(236, 250, 255) }, clear = 0.12, over = "crystalEdge", glow = rgb(168, 236, 255) },
	fire = { mesh = "flame", mat = "Neon", c = { rgb(255, 196, 74), rgb(255, 122, 26), rgb(214, 44, 16) }, clear = 0.1, over = "flameCore", glow = rgb(255, 226, 120) },
	leaf = { mesh = "frond", mat = "Grass", c = { rgb(58, 120, 46), rgb(92, 164, 62), rgb(160, 214, 98) }, clear = 0 },
	stone = { mesh = "slab", mat = "Slate", c = { rgb(52, 48, 62), rgb(66, 61, 78), rgb(88, 82, 102) }, clear = 0, over = "slabVein", glow = rgb(170, 84, 255) },
}
Wings.LOOK = LOOK

function Wings.new(X: any)
	local KIND, kit = X.KIND, X.kit
	local worn = X.worn
	-- ── what the wings do, over the film ──
	-- u: -1 beaten down .. 0 spread .. 1 lifted over the head
	local lift = F.at({ { 1.3, -0.4 }, { 1.52, 0.1 }, { 1.86, 0.92 }, { 2.0, 0.62, -9 }, { 2.2, -0.95 }, { 2.55, -0.25 }, { 2.85, 0.12 }, { 3.1, 0.5 }, { 3.3, 0.1 }, { 4.0, 0 }, { 4.15, -0.1 }, { 4.24, 0.66 }, { 4.6, 0.3 }, { 5.2, 0 }, { 8.1, 0 }, { 11.12, 0.0 }, { 11.4, 0.42 }, { 11.9, 0.2 }, { 12.55, 0 }, { 12.6, 0.1 }, { 12.72, 0.5 }, { 12.98, -0.1 }, { 13.18, 0.02 }, { 13.3, 0.3 }, { 13.5, 0.02 }, { 13.68, 0 }, { 13.8, 0.3 }, { 14.12, 1 }, { 14.17, 0.97, -6 }, { 14.34, -1.02 }, { 14.6, -0.62 }, { 15.1, -0.1 }, { 15.8, 0.1 } })
	local fold = F.at({ { 1.3, 1 }, { 1.4, 1 }, { 1.62, 0 }, { 1.8, 0 }, { 1.95, 0.02 }, { 2.95, 0.04 }, { 3.12, 0.02 }, { 3.42, 1 }, { 4.08, 1 }, { 4.24, 0.12 }, { 4.7, 0.2 }, { 5.2, 0.4 }, { 8.1, 0.22 }, { 11.12, 0.1 }, { 11.4, 0 }, { 12.55, 0 }, { 13.7, 0 }, { 13.95, 0.1 }, { 14.12, 0.16 }, { 14.2, 0 }, { 14.7, 0.05 }, { 15.8, 0.3 } })
	local sweep = F.at({ { 1.3, 60 }, { 1.4, 50 }, { 1.62, 6 }, { 1.86, 26 }, { 2.05, -8 }, { 2.3, -22 }, { 2.7, 12 }, { 3.1, 20 }, { 3.42, 52 }, { 4.08, 56 }, { 4.24, 20 }, { 5, 26 }, { 8.1, 26 }, { 11.12, 14 }, { 11.4, 24 }, { 12, -10 }, { 12.6, -20 }, { 12.72, 24 }, { 13.0, 6 }, { 13.68, 8 }, { 13.95, 22 }, { 14.12, 12 }, { 14.24, -20 }, { 14.4, -26 }, { 14.9, 6 }, { 15.8, 22 } })
	local size = F.at({ { 1.3, 14.5 }, { 8.1, 14.5 }, { 11.1, 15 }, { 12.3, 15.5 }, { 12.58, 14.6 }, { 12.6, 15, 260 }, { 12.76, 51 }, { 12.95, 48.5 }, { 13.2, 49.5 }, { 13.32, 52 }, { 13.68, 50.5 }, { 13.82, 54 }, { 14.12, 53 }, { 16, 52 } })
	-- closing to a bud: 0 a wing, 1 its part of the bud
	local shut = F.at({ { 11.42, 0 }, { 12.18, 1 }, { 12.59, 1 }, { 12.6, 1, -9 }, { 12.74, 0 }, { 13, 0 } })
	if worn then
		lift, fold, sweep, size = worn.lift, worn.fold, worn.sweep, worn.size
		shut = function(): number
			return 0
		end
	end
	local BORN = {} -- (when wing k starts to grow again, as its stream arrives)
	for k, t in { 8.25, 8.85, 9.45, 10.05, 10.6, 11.1 } do
		BORN[k] = t
	end
	X.BORN = BORN
	local function grown(k: number, t: number): number
		if worn then
			return worn.grown(k, t)
		end
		if t < 4.15 then
			return F.span(1.38 + 0.013 * (k - 1), 1.58 + 0.013 * (k - 1), t)
		elseif t < BORN[k] - 0.02 then
			return if t < X.CRASH + 0.08 * (k - 1) + 0.3 then 1 else 0
		end
		return F.span(BORN[k] - 0.02, BORN[k] + 0.72, t)
	end
	X.grown = grown

	-- ── the feathers of one wing ──
	local rows = {}
	local function row(kind: string, n: number, from: number, to: number)
		for i = 1, n do
			local q = from + (to - from) * (i - 1) / (n - 1)
			local len, dir, wide, front, over
			local hand = clamp((q - 0.5) / 0.5, 0, 1)
			local tip = 0.41 + 0.17 * E.io(hand) - 0.05 * hand ^ 6
			local fan = -106 + 96 * E.io(q * 0.93 + 0.02) ^ 1.15
			if kind == "A" then
				len, dir, wide, front, over = tip, fan, 1.05, 0, true
			elseif kind == "B" then
				len, dir, wide, front, over = tip * 0.56, fan + 5, 1.6, 0.016, true
			elseif kind == "C" then
				len, dir, wide, front, over = tip * 0.33, fan + 12, 2.3, 0.03, false
			else
				len, dir, wide, front, over = 0.15, nil, 2.1, 0.02, false
			end
			table.insert(rows, { kind = kind, q = q, len = len, dir = dir, wide = wide, front = front + 0.0012 * i, over = over, id = #rows + 1 })
		end
	end
	if worn then
		local n = worn.rows
		row("A", n[1], 0.04, 1)
		row("B", n[2], 0.05, 0.94)
		if n[3] > 1 then
			row("C", n[3], 0.04, 0.92)
		end
		row("D", n[4], 0.06, 0.95)
		for _, r in rows do
			r.wide *= math.min(1.9, 25 / n[1]) -- (fewer, and as close as ever)
		end
	elseif X.low then
		row("A", 15, 0.05, 1)
		row("B", 10, 0.05, 0.94)
		row("D", 7, 0.06, 0.94)
	else
		row("A", 25, 0.03, 1)
		row("B", 18, 0.04, 0.95)
		row("C", 14, 0.03, 0.92)
		row("D", 11, 0.05, 0.96)
	end
	local ROWS = #rows
	X.FEATHERS = ROWS
	-- where along the arm a feather sits: upper arm to 0.33, forearm to 0.72, hand to 1
	local ARM = { 0.17, 0.2, 0.13 }

	-- (a direction in the back's own space: elevation in degrees, how far it's swept back)
	local function way(side: number, el: number, sw: number): Vector3
		local a, s = rad(el), rad(sw)
		return V(cos(a) * cos(s) * side, sin(a), cos(a) * sin(s))
	end
	local function shape(slot: any, k: number, t: number, lag: number): (number, number, number)
		local late = t - lag
		-- (after a break in the story the past doesn't count)
		if worn then
			-- (no story here)
		elseif t >= 4.15 and late < 4.15 then
			late = 4.15
		elseif t >= 12.6 and late < 12.6 then
			late = 12.6
		end
		local u, f, s = lift(late), fold(late), sweep(late)
		local tier = slot.tier
		-- idle: slow, never two wings the same
		local idle = if worn then worn.idle else F.bump(8.3, 9.4, 11.2, 11.5, t) + 0.7 * F.bump(12.9, 13.1, 13.7, 13.9, t) + 0.5 * F.bump(14.7, 15, 15.6, 16, t)
		u += idle * 0.16 * sin(late * 3.3 + tier * 0.9 + (if slot.side > 0 then 0 else 0.4))
		s += idle * 7 * sin(late * 3.3 + tier * 0.9 + 1.2)
		local el = if u >= 0 then F.lerp(BASE[tier], UP[tier], u) else F.lerp(BASE[tier], DOWN[tier], -u)
		el = F.lerp(el, FOLD[tier], f)
		-- (this one strikes: it swings right round to the front, open, and home again)
		local j = if worn and worn.jab then worn.jab(k, late) else 0
		if j > 0.001 then
			el, f, s = F.lerp(el, 8 - 9 * tier, j), f * (1 - j), F.lerp(s, -96, j)
		end
		return el, f, s + f * 14
	end
	-- the arm's points and what each part of it is doing
	local function arm(k: number, t: number): any
		local slot = SLOT[KIND[k]]
		local L = size(t) * LONG[slot.tier]
		local side = slot.side
		local slow = 0.036 * (1 + L / 95)
		local e1, f1, s1 = shape(slot, k, t, 0)
		local e2, f2, s2 = shape(slot, k, t, slow)
		local e3, f3, s3 = shape(slot, k, t, slow * 2)
		local e4, f4, s4 = shape(slot, k, t, slow * 3.4)
		local g = clamp(grown(k, t) * 1.6, 0, 1)
		g = E.out(g)
		local root = V(side * (0.32 + 0.012 * L), 0.62 - (slot.tier - 1) * 0.62, 0.12 + 0.02 * slot.tier)
		local a1 = way(side, e1 + F.lerp(40, 58, f1), s1)
		local a2 = way(side, e2 + F.lerp(4, -84, f2), s2)
		local a3 = way(side, e3 + F.lerp(-20, -96, f3), s3)
		local p1 = root + a1 * (L * ARM[1] * g)
		local p2 = p1 + a2 * (L * ARM[2] * g)
		local p3 = p2 + a3 * (L * ARM[3] * g)
		return { L = L, side = side, slot = slot, p0 = root, p1 = p1, p2 = p2, p3 = p3, a1 = a1, a2 = a2, a3 = a3, e2 = e2, e3 = e3, e4 = e4, f = f3, f4 = f4, s2 = s2, s3 = s3, s4 = s4, slow = slow, t = t, shut = shut(t) }
	end
	-- feather r of an arm: where, along what, how long (in the back's own space)
	local function feather(A: any, r: any, k: number): (CFrame, number, number)
		local q, side, L, t = r.q, A.side, A.L, A.t
		local p, along
		if q < 0.33 then
			p, along = A.p0:Lerp(A.p1, q / 0.33), A.a1
		elseif q < 0.72 then
			p, along = A.p1:Lerp(A.p2, (q - 0.33) / 0.39), A.a2
		else
			p, along = A.p2:Lerp(A.p3, (q - 0.72) / 0.28), A.a3
		end
		-- the feather itself is later still than the arm under it
		local el = F.lerp(A.e2, A.e4, q)
		local sw = F.lerp(A.s2, A.s4, q)
		local fo = F.lerp(A.f, A.f4, q)
		local d
		if r.dir then
			local live = 2.2 * sin(t * 5.2 + r.id * 0.7 + k) * (1 - fo)
			d = way(side, el + F.lerp(r.dir, -97 + q * 6, fo) + live, sw + 6 * q * (1 - fo))
		else
			d = (along + way(side, el - 60, sw) * 0.25).Unit
		end
		local s = rad(sw)
		local face = V(sin(s) * side, 0, -cos(s))
		p += face * (r.front * L)
		return F.along(p, d, face), L * r.len, L * r.len * r.wide
	end
	-- the same feather as part of the bud: scales of six materials, points up
	local TALL, ROUND = 27, 6.4
	local function budded(r: any, k: number, t: number): (CFrame, number, number)
		-- (each wing wraps a sixth of it, in the order of its place on the back)
		local slot = SLOT[KIND[k]]
		local mid = ({ 0.52, 1.57, 2.62 })[slot.tier] * slot.side
		local suck = E.into(F.span(12.3, 12.58, t))
		local tremble = suck * 0.12 * sin(t * 95 + r.id)
		local rowY = if r.kind == "A" then 0.3 else if r.kind == "B" then 0.12 elseif r.kind == "C" then -0.06 else -0.2
		local turn = mid + (r.q - 0.5) * 1.28 + 0.1 * (rowY * 10 % 1)
		local y = (rowY + 0.12 * sin(r.q * 9)) * TALL * 0.62
		-- the outline of a bud: round low down, drawn to a point
		local v = clamp(y / TALL + 0.5, 0, 1)
		local R = ROUND * (1 - 0.13 * suck) * (0.35 + 1.45 * v ^ 0.6 * (1 - v) ^ 0.72) * (1 + 0.02 * r.front * 60) + tremble
		local out = V(sin(turn), 0, -cos(turn))
		local lean = -0.12 - 0.62 * v
		local d = V(0, 1, 0) + out * (lean + 0.55 * (1 - v) ^ 2) + V(cos(turn), 0, sin(turn)) * 0.12
		local len = (if r.kind == "A" then 14.5 elseif r.kind == "B" then 11 elseif r.kind == "C" then 9 else 7) * (1 - 0.08 * suck)
		return F.along(out * R + V(0, y - 4.5, 0.4), d, out), len, len * (if r.kind == "A" then 1.35 else 1.7)
	end
	local cache = {}
	local function armOf(k: number, t: number): any
		local c = cache[k]
		if not c or c.t ~= t then
			c = arm(k, t)
			cache[k] = c
		end
		return c
	end
	function X.featherIn(k: number, i: number, t: number): (CFrame, number, number)
		local A, r = armOf(k, t), rows[i]
		local cf, len, wide = feather(A, r, k)
		if A.shut > 0.001 then
			local b, bl, bw = budded(r, k, t)
			-- (closing: the hand first; opening: all at once, the points last)
			local own = clamp(A.shut * 1.5 - 0.5 * (if t < 12.6 then 1 - r.q else r.q), 0, 1)
			own = E.io(own)
			cf = cf:Lerp(b, own)
			-- (it bows outwards on its way round, never through the body)
			local bow = sin(own * pi) * 3.4
			cf += V(cf.Position.X, 0, cf.Position.Z).Unit * bow
			len, wide = F.lerp(len, bl, own), F.lerp(wide, bw, own)
		end
		return cf, len, wide
	end
	function X.tip(k: number, t: number): Vector3
		local n = if worn then worn.rows[1] else if X.low then 15 else 25
		local cf, len = X.featherIn(k, n - 1, t)
		return X.backAt(t) * (cf * V(0, len, 0))
	end

	-- ── the pieces ──
	local sets = {}
	for k, kind in KIND do
		local L = LOOK[kind]
		local s: any = { look = L, feather = kit:pool({ mesh = L.mesh, n = ROWS, mat = L.mat, color = L.c[2], clear = L.clear, fixed = true, shine = if kind == "ice" or kind == "water" then 0.4 else 0, cast = kind ~= "fire" }) }
		if L.over then
			s.over = kit:pool({ mesh = L.over, n = ROWS, mat = "Neon", color = L.glow, cast = false, fixed = true })
		end
		s.free = {} -- (feathers that have come off: where they were and when)
		sets[k] = s
	end
	local bloom = kit:pool({ mesh = "blossom", n = 16, mat = "SmoothPlastic", color = rgb(255, 176, 204), fixed = true })
	-- what falls off them all the time
	local fall = {
		sand = kit:emitter({ tex = "smoke", color = rgb(236, 200, 140), size = { { 0, 0.3 }, { 1, 1.1 } }, clear = { { 0, 0.6 }, { 1, 1 } }, life = { 0.7, 1.3 }, speed = { 0, 1.5 }, spread = { 90, 90 }, accel = V(3, -9, 0), emission = 0.15 }),
		water = kit:emitter({ tex = "glow", color = rgb(190, 238, 255), size = { { 0, 0.5 }, { 1, 0.15 } }, clear = { { 0, 0.15 }, { 1, 0.7 } }, life = { 0.5, 1 }, speed = { 1, 5 }, spread = { 70, 70 }, accel = V(0, -30, 0), emission = 0.3, squash = 1 }),
		ice = kit:emitter({ tex = "star", color = rgb(214, 246, 255), size = { { 0, 0.2 }, { 0.4, 0.8 }, { 1, 0 } }, clear = { { 0, 0.1 }, { 1, 0.6 } }, life = { 0.4, 1 }, speed = { 0, 2 }, spread = { 180, 180 }, accel = V(0, -3, 0), emission = 0.8 }),
		fire = kit:emitter({ tex = "fire", colors = { rgb(255, 214, 110), rgb(255, 120, 30), rgb(170, 34, 14) }, size = { { 0, 1.5 }, { 0.4, 2.2 }, { 1, 0.4 } }, clear = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 1, 4 }, spread = { 50, 50 }, accel = V(0, 12, 0), spin = { -90, 90 }, emission = 0.6 }),
		leaf = kit:emitter({ tex = "glow", color = rgb(255, 190, 214), size = { { 0, 0.35 }, { 1, 0.2 } }, clear = { { 0, 0.1 }, { 1, 0.8 } }, life = { 1, 2 }, speed = { 0, 2 }, spread = { 180, 180 }, accel = V(2, -3.5, 0), emission = 0.25 }),
		stone = kit:emitter({ tex = "glow", color = rgb(178, 108, 255), size = { { 0, 0.6 }, { 1, 0 } }, clear = { { 0, 0.2 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { 0, 2 }, spread = { 180, 180 }, accel = V(0, -6, 0), emission = 0.7 }),
	}
	local burst = {} -- (sparks that leap off the tips)
	for k, kind in KIND do
		burst[k] = kit:emitter({ tex = "star", color = X.GLOW[kind], size = { { 0, 2.6 }, { 0.5, 1.6 }, { 1, 0 } }, clear = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }, life = { 0.5, 1.3 }, speed = { 30, 95 }, spread = { 60, 60 }, drag = 2.2, accel = V(0, -10, 0), emission = 0.75 })
	end
	local PULSE = { 12.62, 13.2, 13.7 }

	local function off(s: any, i: number)
		s.feather:off(i)
		if s.over then
			s.over:off(i)
		end
	end
	function X.wings(t: number)
		local on = worn ~= nil or (t >= 1.36 and t < 4.9) or (t >= 8.2 and t < 17.05)
		if not on then
			if X.winged then
				X.winged = false
				for _, s in sets do
					for i = 1, ROWS do
						off(s, i)
					end
				end
				for i = 1, 16 do
					bloom:off(i)
				end
				for _, e in fall do
					e.rate = 0
				end
			end
			return
		end
		X.winged = true
		local back = X.back
		-- a wave of light from the roots to the points
		local wave = {}
		for _, p in if worn then worn.pulse else PULSE do
			if t > p and t < p + 0.55 then
				table.insert(wave, { at = (t - p) / 0.26, hot = 1 - (t - p) / 0.55 })
			end
		end
		for k, s in sets do
			local kind, L = KIND[k], s.look
			local g = grown(k, t)
			local breaks = if worn then nil elseif t < 6 then X.CRASH + 0.08 * (k - 1) + 0.03 else nil
			local big = size(t) / 50
			local slot = SLOT[kind]
			if g <= 0 then
				for i = 1, ROWS do
					off(s, i)
				end
				fall[kind].rate = 0
				continue
			end
			for i, r in rows do
				local reach = clamp(r.q * 0.62 + (r.len / 0.58) * 0.38, 0, 1)
				-- when it comes off, if it does
				local gone = if worn then nil elseif breaks then breaks + 0.1 * (1 - reach) + 0.03 * h(i, k) elseif t > 14.3 then 14.42 + 1.02 * (1 - reach) + 0.12 * h(i, k) else nil
				local cf, len, wide
				local clear, tone = L.clear, clamp(0.12 + r.q * 0.35 + (if r.kind == "A" then 0.34 elseif r.kind == "B" then 0.12 else 0) + 0.14 * hs(i, k), 0, 1)
				if gone and t >= gone then
					local f = s.free[i]
					if not f or f.when ~= gone then
						local c, l, w = X.featherIn(k, i, gone)
						c = X.backAt(gone) * c
						f = { when = gone, cf = c, len = l, wide = w, id = i + k * 100 }
						s.free[i] = f
					end
					local a = t - gone
					local flat = V(f.cf.Position.X, 0, f.cf.Position.Z)
					local out = if flat.Magnitude > 0.1 then flat.Unit else V(0, 0, 1)
					local life = if breaks then 0.62 else min(16.05 - gone, 0.95 + 0.6 * h(f.id, 1))
					if a > life then
						off(s, i)
						continue
					end
					local p, kk
					if breaks then
						-- swept out over its own sixth of the plain
						local dir = X.dir(X.landAngle(k) + 0.42 * hs(f.id, 2))
						p = f.cf.Position + dir * (150 * a * a + 26 * a) + V(0, 9 * a - 7 * a * a + 3 * hs(f.id, 3) * a, 0)
						kk = 1 - E.into(a / life) * 0.7
					else
						-- it floats: out on what is left of the wind, then down, swinging
						local wide = 0.4 + 1.2 * h(f.id, 8)
						p = f.cf.Position + (out + F.hv(f.id) * 0.9).Unit * (46 * wide * (1 - math.exp(-1.5 * a))) + V(2.6 * sin(a * 3.2 + f.id), 8 * a * math.exp(-2 * a) - 11 * a * a ^ 0.4, 2.6 * cos(a * 2.9 + f.id))
						kk = (1 - 0.86 * E.io(a / life)) * clamp(((p - X.eye).Magnitude - 10) / 24, 0, 1)
					end
					local turn = CFrame.Angles(a * (2.4 + 2 * h(f.id, 4)) * (if h(f.id, 5) > 0.5 then 1 else -1), a * 2.2 * hs(f.id, 6), a * 1.8 * hs(f.id, 7))
					cf, len, wide = f.cf.Rotation * turn + p, f.len * kk, f.wide * kk
					clear = clear + (1 - clear) * E.into(a / life)
				else
					cf, len, wide = X.featherIn(k, i, t)
					cf = back * cf
					-- it grows out of the arm, from the root outwards
					if g < 1 then
						local own = clamp((g * 1.55 - r.q * 0.55) / 0.75, 0, 1)
						if own <= 0 then
							off(s, i)
							continue
						end
						local e = F.settle(own, 1.05, 4.6)
						len, wide = len * e, wide * min(1.15, e)
					end
				end
				-- its material is alive
				local c
				local sx, sz = wide, wide
				if kind == "water" then
					local run = sin(r.q * 7 + tone * 5 - t * 9 + (if r.kind == "A" then 0 else 1.6))
					sx *= 1 + 0.12 * run
					c = F.ramp(L.c, clamp(tone + 0.3 * run, 0, 1))
				elseif kind == "fire" then
					local lick = sin(t * 17 + i * 2.3) * 0.09 + sin(t * 29 + i * 5.1) * 0.06
					len *= 1.06 + lick
					sx *= 1 - lick * 0.8
					c = F.ramp(L.c, clamp(tone * 0.95 + lick * 1.6, 0, 1))
				elseif kind == "sand" then
					c = F.ramp(L.c, clamp(tone + 0.12 * sin(r.q * 20 - t * 4), 0, 1))
				else
					c = F.ramp(L.c, tone)
				end
				local flash = 0
				for _, w in wave do
					flash = max(flash, w.hot * math.exp(-((reach * 1.15 - w.at) / 0.2) ^ 2))
				end
				if worn then
					-- (its element's own color from the first second, so that six can be told apart from afar; once the
					-- element was used it burns)
					local heat = worn.heat(k, t)
					c = F.times(c, 0.78 + 0.26 * heat)
					flash = max(flash, 0.32 * heat)
					-- (a feather right before the lens turns clear: a wall behind you pushes the camera into the wings)
					local d = (cf * V(0, len * 0.5, 0) - X.eye).Magnitude
					if d < 8 then
						clear += (1 - clear) * 0.92 * clamp((8 - d) / 3.5, 0, 1)
					end
				end
				if flash > 0.01 then
					c = F.mix(c, F.mix(X.GLOW[kind], C3(1, 1, 1), 0.35), 0.85 * flash)
				end
				s.feather:set(i, cf, V(sx, len, sz), c, clear)
				if s.over then
					if r.over or kind == "fire" then
						local beatOf = 0.16 * sin(t * 3.4 + i * 0.6)
						local cc = F.mix(L.glow, C3(1, 1, 1), 0.65 * flash)
						local front = if kind == "fire" then CF(0, 0, -0.012 * wide) else CF()
						s.over:set(i, cf * front, V(sx, len, sz * 1.06), cc, clamp((if kind == "fire" then 0.06 else 0.2) + (if worn then 0.5 * (1 - worn.heat(k, t)) else 0) - beatOf - flash * 0.3 + (if clear > L.clear + 0.01 then clear else 0), 0, 1))
					else
						s.over:off(i)
					end
				end
			end
			-- what trickles, drips, glitters and licks off it
			local e = fall[kind]
			local whole = (worn ~= nil or t < (breaks or 14.5)) and g > 0.5
			if whole then
				local A = armOf(k, t)
				local mid = A.p1:Lerp(A.p3, 0.62) + way(slot.side, A.e3 - 60, A.s3) * (A.L * 0.22)
				e.at = back * CF(mid)
				e.def.box = V(A.L * 0.75, A.L * 0.42, 1) * (if A.shut > 0.3 then 0.4 else 1)
				e.rate = (if kind == "fire" then 60 elseif kind == "sand" then 46 else 30) * (if worn then 0.12 + 0.45 * worn.heat(k, t) else 0.6 + 1.1 * big)
			else
				e.rate = 0
			end
			for n, p in PULSE do
				if worn then
					break
				end
				if X.once("spark" .. n .. k, p + 0.24) then
					burst[k].at = CFrame.lookAt(X.tip(k, t), X.back.Position) * CFrame.Angles(pi / 2, 0, 0)
					burst[k]:burst(26 + 14 * n)
				end
			end
		end
		-- small blossoms along the arm of the wing of leaves
		local k = 5
		local g = grown(k, t)
		if g > 0.2 and (worn ~= nil or (t < 4.4) or (t > 10 and t < 15)) then
			local A = armOf(k, t)
			for i = 1, 16 do
				local q = i / 16
				local p = if q < 0.33 then A.p0:Lerp(A.p1, q / 0.33) elseif q < 0.72 then A.p1:Lerp(A.p2, (q - 0.33) / 0.39) else A.p2:Lerp(A.p3, (q - 0.72) / 0.28)
				local cf = CF(p + V(0.03 * hs(i, 1), 0.03 * hs(i, 2) - 0.012 * (i % 3), -0.045) * A.L)
				local fade = if worn then 0 elseif t > 14.4 then E.io((t - 14.4) / 0.5) else 0
				local n = 1
				if A.shut > 0.01 then
					n = 1 - 0.75 * A.shut
				end
				bloom:set(i, back * cf * CFrame.Angles(i, i * 2, 0), A.L * (0.05 + 0.028 * h(i, 3)) * F.settle(clamp(g * 1.6 - q * 0.6, 0, 1), 1, 4.5) * n * (1 - fade), F.mix(rgb(255, 168, 200), rgb(255, 226, 236), h(i, 4)), 0)
			end
		else
			for i = 1, 16 do
				bloom:off(i)
			end
		end
	end
end
return Wings
