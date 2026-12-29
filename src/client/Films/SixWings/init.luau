--!native
--!optimize 2
--[[
	SIX WINGS (client/Films; the owner's text: docs/films/SIX_WINGS.txt). 18.5 seconds, one shot: a Hunter on
	an empty plain grows six wings, one of every element, falls out of the sky and breaks the plain into six
	living lands; their powers come back as wings; the wings open, gigantic; one beat sweeps it all away.
	This file: the clock of it all, the body, the camera, the sky, the plain and its cracks. Beside it:
	Wings (the six wings), Lands (the six lands and what they can do), Crown (streams, bud, wheel, wind).
	Everything is a function of the time (FilmMath); client/Films/Kit puts it on the screen.

		Film.new(kit, o) -> film     film.at(t), film.length, film.beats (times and names, for sounds)
	Directions: angle a looks along (sin a, 0, cos a). The Hunter starts at 0, looking along -Z.
]]
local F = require(script.Parent:WaitForChild("FilmMath"))
local Wings = require(script:WaitForChild("Wings"))
local Lands = require(script:WaitForChild("Lands"))
local Crown = require(script:WaitForChild("Crown"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp
local E, h, hs = F.ease, F.h, F.hs

local Film = { LENGTH = 18.5 }
Film.beats = {
	{ 1.05, "jump" }, { 1.4, "sprout" }, { 2.05, "beat" }, { 3.3, "dive" }, { 4.15, "crash" }, { 4.3, "shatter" },
	{ 6.2, "sand" }, { 6.95, "water" }, { 7.55, "ice" }, { 8.45, "fire" }, { 9.0, "leaf" }, { 9.8, "stone" },
	{ 8.25, "wing" }, { 8.85, "wing" }, { 9.45, "wing" }, { 10.05, "wing" }, { 10.6, "wing" }, { 11.1, "wing" },
	{ 11.4, "close" }, { 12.3, "breath" }, { 12.6, "burst" }, { 13.2, "pulse" }, { 13.7, "pulse" }, { 14.2, "sweep" }, { 15.1, "horizon" }, { 16.7, "land" },
}

-- the elements, in the order the camera passes their lands
local KIND = { "sand", "water", "ice", "fire", "leaf", "stone" }
local GLOW = {
	sand = rgb(255, 204, 112), water = rgb(70, 190, 255), ice = rgb(178, 240, 255), fire = rgb(255, 120, 28), leaf = rgb(150, 235, 110), stone = rgb(176, 96, 255),
}
Film.KIND, Film.GLOW = KIND, GLOW

-- ── where the camera stands ──
local W = (pi / 3) / 0.75 -- (a land every three quarters of a second)
local C58 = pi + 0.6
local L0 = C58 + W * 0.55 - pi -- (sand is behind the Hunter at 6.35)
local camA = F.at({ { 0, 0 }, { 1.5, 0 }, { 1.95, 0.42 }, { 2.25, 1.5 }, { 2.62, 2.75 }, { 2.95, pi - 0.12 }, { 3.6, pi + 0.05 }, { 4.15, pi + 0.16 }, { 4.7, pi + 0.24 }, { 5.8, C58, W }, { 10.6, C58 + W * 4.8, W }, { 11.4, 10.98, 0.08 }, { 12.6, 11.02 }, { 12.95, 10.72 }, { 13.7, 11.16 }, { 14.2, 11.1 }, { 15.3, 11.35 }, { 16.75, 4 * pi }, { 18.5, 4 * pi } })
local camD = F.at({ { 0, 13.5 }, { 1.05, 12.4 }, { 1.4, 13.6 }, { 1.9, 23 }, { 2.3, 30 }, { 2.7, 24 }, { 3.05, 22 }, { 3.5, 34 }, { 4.1, 28 }, { 4.55, 34 }, { 5.0, 62 }, { 5.42, 120 }, { 5.62, 108 }, { 6.12, 25 }, { 6.35, 23 }, { 10.6, 23 }, { 11.4, 31 }, { 12.3, 33 }, { 12.58, 28 }, { 12.8, 60 }, { 13.05, 70 }, { 13.45, 80 }, { 13.7, 77 }, { 14.17, 73 }, { 14.5, 108 }, { 15.0, 134 }, { 15.5, 108 }, { 16.75, 15 }, { 17.1, 13.5 }, { 18.5, 13.5 } })
local camH = F.at({ { 0, 5.4 }, { 1.05, 4.7 }, { 1.4, 5.2 }, { 1.95, 20 }, { 2.4, 58 }, { 2.95, 106 }, { 3.25, 117 }, { 3.55, 103 }, { 3.85, 56 }, { 4.08, 14 }, { 4.2, 8.5 }, { 4.55, 12 }, { 5.0, 96 }, { 5.42, 296 }, { 5.6, 286 }, { 5.92, 70 }, { 6.2, 10.5 }, { 6.35, 8 }, { 8.5, 9 }, { 10.6, 13 }, { 11.4, 21 }, { 12.3, 27 }, { 12.58, 29 }, { 12.85, 22 }, { 13.1, 26 }, { 13.7, 58 }, { 14.17, 54 }, { 14.5, 84 }, { 14.95, 122 }, { 15.25, 104 }, { 15.6, 78 }, { 16.2, 44 }, { 16.75, 8 }, { 17.1, 5.4 }, { 18.5, 5.4 } })
local camUp = F.at({ { 0, 1.5 }, { 1.05, 1.3 }, { 1.4, 0.6 }, { 2.2, 2 }, { 2.95, 2.5 }, { 3.6, -4 }, { 4.1, 2 }, { 4.5, 4 }, { 5.4, 0 }, { 5.9, 3 }, { 6.35, 6.5 }, { 8.6, 7 }, { 10.6, 7.5 }, { 11.4, 2.5 }, { 12.3, 1 }, { 12.9, 5 }, { 13.7, 2 }, { 14.2, 3 }, { 14.7, -9 }, { 15.0, 6 }, { 15.25, 12 }, { 15.6, 4 }, { 16.1, -1 }, { 16.75, 1.4 }, { 17.1, 1.5 }, { 18.5, 1.5 } })
local camF = F.at({ { 0, 60 }, { 1.05, 57 }, { 1.4, 70 }, { 2.1, 80 }, { 2.95, 66 }, { 4.05, 86 }, { 4.4, 72 }, { 5.8, 70 }, { 10.6, 70 }, { 11.4, 62 }, { 12.58, 52 }, { 12.72, 86 }, { 13.1, 75 }, { 13.7, 73 }, { 14.17, 68 }, { 14.35, 84 }, { 15.0, 78 }, { 16.75, 60 }, { 18.5, 60 } })
local SHAKES = { { 1.05, 0.25, 0.16 }, { 1.42, 0.5, 0.22 }, { 2.05, 0.9, 0.3 }, { 4.15, 2.6, 0.4 }, { 6.45, 0.35, 0.5 }, { 7.35, 0.6, 0.4 }, { 7.6, 0.3, 0.4 }, { 8.5, 0.7, 0.5 }, { 9.9, 0.55, 0.5 }, { 12.6, 3, 0.42 }, { 13.2, 1.3, 0.2 }, { 13.7, 1.8, 0.22 }, { 14.2, 3.6, 0.55 } }

-- ── where the Hunter is, and which way they look ──
local upA = F.at({ { 0, 3 }, { 0.6, 3 }, { 1.0, 2.2 }, { 1.05, 2.45, 22 }, { 1.4, 10 }, { 1.6, 11.4 }, { 1.95, 13 }, { 2.2, 32 }, { 2.6, 86 }, { 2.95, 115 }, { 3.15, 118.5 }, { 3.4, 111 }, { 3.7, 80 }, { 3.98, 32 }, { 4.15, 1.62, -190 } })
local upB = F.at({ { 4.15, 1.62 }, { 5.2, 1.66 }, { 5.65, 3.8 }, { 6.35, 6.8 }, { 8.5, 12.5 }, { 10.6, 18 }, { 11.4, 25 }, { 12.3, 32 }, { 12.6, 32.6 }, { 12.85, 38 }, { 13.7, 40.5 }, { 14.15, 45 }, { 14.22, 43.6 }, { 14.42, 49 }, { 15.0, 46 }, { 15.6, 37 }, { 16.3, 13.5 }, { 16.7, 3.05, -3.4 }, { 16.86, 2.72 }, { 17.15, 3 }, { 18.5, 3 } })
local yaw = F.at({ { 0, pi }, { 5.0, pi }, { 6.1, C58 + W * 0.3 - 0.45, W }, { 7.6, C58 + W * 1.8 - 0.3, W }, { 9.1, C58 + W * 3.3 + 0.32, W }, { 10.6, C58 + W * 4.8 + 0.1, W * 0.8 }, { 11.4, 11.0 }, { 12.6, 11.02 }, { 13.7, 11.1 }, { 14.3, 11.1 }, { 15.0, 11.15 }, { 16.5, 3 * pi }, { 18.5, 3 * pi } })

-- ── the body: poses in degrees, one smooth line per joint through all of them ──
-- rx whole body back(+)/forward(-) · la ra arms forward · ls rs arms out · ll rl legs forward · lo ro legs out · hx head up · hy head round
local STAND = { rx = 0, la = 3, ra = 3, ls = 4, rs = 4, ll = 0, rl = 0, lo = 2, ro = 2, hx = 0, hy = 0 }
local POSES = {
	{ 0, {} }, { 0.55, {} },
	{ 0.98, { rx = -26, la = -44, ra = -38, ls = 15, rs = 15, ll = 58, rl = -4, hx = 20 } },
	{ 1.12, { rx = -3, la = 158, ra = 150, ls = 13, rs = 13, ll = -10, rl = -18, hx = 24 } },
	{ 1.4, { rx = 11, la = 34, ra = 40, ls = 74, rs = 78, ll = -14, rl = 26, lo = 6, ro = 6, hx = 22 } },
	{ 1.86, { rx = -9, la = 64, ra = 60, ls = 118, rs = 118, ll = 34, rl = 16, lo = 4, ro = 4, hx = 12 } },
	{ 2.14, { rx = 6, la = -30, ra = -30, ls = 36, rs = 36, ll = -12, rl = -22, hx = 28 } },
	{ 2.65, { rx = 3, la = -16, ra = -20, ls = 54, rs = 50, ll = -8, rl = -15, hx = 22, hy = 8 } },
	{ 3.05, { rx = 15, la = 22, ra = 24, ls = 94, rs = 90, ll = 16, rl = -7, lo = 7, ro = 7, hx = 4 } },
	{ 3.32, { rx = -72, la = 54, ra = 90, ls = 24, rs = 20, ll = 34, rl = 24, hx = -12 } },
	{ 3.58, { rx = -178, la = -8, ra = 170, ls = 8, rs = 4, ll = -3, rl = 3, hx = 30 } },
	{ 3.99, { rx = -186, la = -12, ra = 174, ls = 6, rs = 3, ll = -6, rl = 0, hx = 34 } },
	{ 4.15, { rx = -388, la = -74, ra = 30, ls = 44, rs = 3, ll = 92, rl = -58, lo = 6, ro = 4, hx = -16 } },
}
local POSES2 = {
	{ 4.15, { rx = -28, la = -74, ra = 30, ls = 44, rs = 3, ll = 92, rl = -58, lo = 6, ro = 4, hx = -16 } },
	{ 4.27, { rx = -37, la = -52, ra = 41, ls = 52, rs = 3, ll = 100, rl = -50, lo = 6, ro = 4, hx = -24 } },
	{ 4.75, { rx = -27, la = -44, ra = 30, ls = 40, rs = 3, ll = 90, rl = -58, lo = 6, ro = 4, hx = -2 } },
	{ 5.15, { rx = -22, la = -20, ra = 26, ls = 30, rs = 6, ll = 82, rl = -52, lo = 5, ro = 4, hx = 20 } },
	{ 5.65, { rx = 2, la = 14, ra = 18, ls = 30, rs = 30, ll = 24, rl = -14, lo = 4, ro = 4, hx = 14 } },
	{ 6.35, { rx = 9, la = 6, ra = 10, ls = 80, rs = 76, ll = 10, rl = -16, lo = 5, ro = 5, hx = 12, hy = 6 } },
	{ 7.4, { rx = 5, la = 14, ra = 4, ls = 86, rs = 84, ll = 18, rl = -10, lo = 6, ro = 5, hx = 16, hy = -8 } },
	{ 8.2, { rx = 7, la = 4, ra = 12, ls = 76, rs = 82, ll = 4, rl = 14, lo = 5, ro = 6, hx = 10, hy = 8 } },
	{ 9.2, { rx = 4, la = 16, ra = 8, ls = 88, rs = 80, ll = 16, rl = -12, lo = 6, ro = 6, hx = 14, hy = -5 } },
	{ 10.3, { rx = 8, la = 6, ra = 14, ls = 82, rs = 90, ll = -4, rl = 16, lo = 6, ro = 6, hx = 18, hy = 5 } },
	{ 11.3, { rx = 12, la = 0, ra = 0, ls = 96, rs = 96, ll = -8, rl = 6, lo = 8, ro = 8, hx = 24 } },
	{ 11.95, { rx = -14, la = 78, ra = 82, ls = -14, rs = -14, ll = 46, rl = 32, lo = 0, ro = 0, hx = -26 } },
	{ 12.3, { rx = -18, la = 84, ra = 88, ls = -20, rs = -20, ll = 54, rl = 42, lo = 0, ro = 0, hx = -34 } },
	{ 12.58, { rx = -28, la = 92, ra = 94, ls = -26, rs = -26, ll = 72, rl = 62, lo = 0, ro = 0, hx = -44 } },
	{ 12.72, { rx = 30, la = -34, ra = -34, ls = 104, rs = 104, ll = -30, rl = -14, lo = 15, ro = 15, hx = 44 } },
	{ 13.1, { rx = 13, la = -6, ra = -10, ls = 84, rs = 86, ll = 10, rl = -18, lo = 9, ro = 9, hx = 20 } },
	{ 13.24, { rx = 22, la = -20, ra = -20, ls = 98, rs = 98, ll = -6, rl = -20, lo = 11, ro = 11, hx = 32 } },
	{ 13.55, { rx = 8, la = 6, ra = 6, ls = 86, rs = 88, ll = 14, rl = -10, lo = 7, ro = 7, hx = 14 } },
	{ 13.76, { rx = 20, la = -18, ra = -18, ls = 100, rs = 100, ll = -4, rl = -16, lo = 9, ro = 9, hx = 30 } },
	{ 14.13, { rx = 17, la = 156, ra = 160, ls = 26, rs = 26, ll = 62, rl = 50, lo = 4, ro = 4, hx = 30 } },
	{ 14.29, { rx = -34, la = -40, ra = -40, ls = 46, rs = 46, ll = -24, rl = -32, lo = 6, ro = 6, hx = 20 } },
	{ 14.65, { rx = -6, la = -20, ra = -16, ls = 62, rs = 64, ll = -6, rl = -18, lo = 7, ro = 7, hx = 4 } },
	{ 15.3, { rx = 7, la = 8, ra = 4, ls = 66, rs = 62, ll = 14, rl = -8, lo = 5, ro = 5, hx = -8, hy = 7 } },
	{ 16.1, { rx = 3, la = 12, ra = 12, ls = 46, rs = 48, ll = 8, rl = -10, lo = 4, ro = 4, hx = -20 } },
	{ 16.68, { rx = -3, la = 12, ra = 12, ls = 27, rs = 27, ll = 9, rl = -7, lo = 3, ro = 3, hx = -14 } },
	{ 16.88, { rx = -11, la = 14, ra = 14, ls = 15, rs = 15, ll = 22, rl = -8, lo = 3, ro = 3, hx = -8 } },
	{ 17.3, {} }, { 18.5, {} },
}
local function lines(list: any): any
	local out = {}
	for joint, still in STAND do
		local keys = {}
		for _, p in list do
			table.insert(keys, { p[1], p[2][joint] or still })
		end
		out[joint] = F.at(keys)
	end
	return out
end
local before, after = lines(POSES), lines(POSES2)
-- how much of the breath of the air is in the body (still on the ground, alive above it)
local loose = F.at({ { 0, 0 }, { 1.2, 0 }, { 2.6, 0.6 }, { 3.1, 1 }, { 3.5, 0 }, { 4.6, 0 }, { 6.0, 1 }, { 12.2, 0.6 }, { 12.6, 0 }, { 13.2, 1 }, { 14.0, 0.3 }, { 14.8, 1 }, { 16.4, 0.4 }, { 16.8, 0 }, { 18.5, 0 } })

function Film.new(kit: any, o: any): any
	local low = kit.tier == "low"
	local X: any = { kit = kit, low = low, n = if low then 0.45 elseif kit.tier == "high" then 1 else 0.75, KIND = KIND, GLOW = GLOW, L0 = L0, t = 0 }
	local at0 = 4.15
	X.CRASH, X.BURST, X.SWEEP = 4.15, 12.6, 14.2
	function X.landAngle(k: number): number
		return L0 + (k - 1) * pi / 3
	end
	function X.dir(a: number): Vector3
		return V(sin(a), 0, cos(a))
	end
	-- how far the feathers of wing k have come, and the wall of wind: the same time for every ring of plates
	local RATIO, R1, RINGS = kit.Shapes.RATIO, 2.6, 24
	function X.front(k: number, t: number): number
		local s = (t - at0 - 0.08 * (k - 1)) / 1.02
		return if s <= 0 then 0 else R1 * RATIO ^ (RINGS * min(s, 1.2) ^ 0.92)
	end
	function X.frontAt(k: number, r: number): number -- when it gets there
		return at0 + 0.08 * (k - 1) + 1.02 * (max(0, math.log(r / R1) / math.log(RATIO)) / RINGS) ^ (1 / 0.92)
	end
	local ln = math.log
	local far = F.at({ { 14.25, ln(3) }, { 14.32, ln(24) }, { 14.44, ln(58) }, { 14.6, ln(118) }, { 14.8, ln(300) }, { 15.0, ln(860) }, { 15.3, ln(3900) } })
	function X.wall(t: number): number
		return if t < 14.25 then 0 else exp(far(t))
	end
	function X.wallAt(r: number): number
		local lo, hi, want = 14.25, 15.3, ln(max(3, r))
		for _ = 1, 18 do
			local m = (lo + hi) / 2
			if far(m) < want then
				lo = m
			else
				hi = m
			end
		end
		return (lo + hi) / 2
	end
	-- piles: whatever asks for a piece this frame gets the next one; the rest is put away
	local piles = {}
	function X.pile(d: any): any
		d.n = math.ceil(d.n * (if d.fixed then 1 else X.n))
		local p = kit:pool(d)
		local q: any = { n = 0, last = 0, lost = 0, def = d }
		function q.add(cf: CFrame, s: any, c: any?, t: number?)
			if q.n >= d.n then
				q.lost += 1
				return
			end
			q.n += 1
			p:set(q.n, cf, s, c, t)
		end
		function q.flush()
			for i = q.n + 1, q.last do
				p:off(i)
			end
			q.last, q.n = q.n, 0
		end
		table.insert(piles, q)
		return q
	end
	X.piles = piles

	-- ── the body ──
	local function rootAt(t: number): CFrame
		local crashed = t >= at0
		local P = if crashed then after else before
		local sway = loose(t)
		local rx = P.rx(t) + sway * 2.2 * sin(t * 1.7 + 0.4)
		local y = (if crashed then upB(t) else upA(t)) + sway * 0.35 * sin(t * 1.35)
		-- (it lands with weight: down, and a little up again)
		if crashed then
			y -= 0.32 * F.hit(t - at0, 0.09) * sin((t - at0) * 26) * (if t < 5 then 1 else 0)
		end
		local spin = 0
		if t > 3.42 and not crashed then
			spin = 3 * 2 * pi * E.into(F.span(3.42, 4.0, t)) ^ 0.85
		end
		-- the shoulder goes with each stream that comes into the back
		local cf = CF(0, y, 0) * CFrame.Angles(0, yaw(t) - pi, 0) * CFrame.Angles(0, 0, rad(sway * 2.6 * sin(t * 1.1 + 1))) * CFrame.Angles(rad(rx), 0, 0)
		return cf * CFrame.Angles(0, spin, 0)
	end
	X.rootAt = rootAt
	function X.backAt(t: number): CFrame
		return rootAt(t) * CF(0, 0.35, 0.55)
	end
	local JERK = { 8.25, 8.85, 9.45, 10.05, 10.6, 11.1 }
	local function body(t: number)
		local P = if t >= at0 then after else before
		local root = X.root
		local sway = loose(t)
		local chest = 0
		for _, j in JERK do
			chest += 9 * F.hit(t - j, 0.16) * E.io((t - j) / 0.06)
		end
		-- a breath while standing
		local breath = sin(t * 2.1) * 1.2
		-- (the hips give way first: everything above follows a moment later)
		local function a(joint: string, lag: number, amp: number, rate: number): number
			return P[joint](if t >= at0 then max(at0, t - lag) else min(t - lag, at0)) + sway * amp * sin(t * rate + #joint + string.byte(joint))
		end
		local torso = root * CFrame.Angles(rad(chest), 0, 0)
		local head = torso * CF(0, 1, 0) * CFrame.Angles(rad(a("hx", 0.03, 3, 1.3) + chest * 1.2 + breath * 0.4), rad(a("hy", 0.02, 4, 0.8)), 0) * CF(0, 0.5, 0)
		local function arm(s: number, p: string, q: string): CFrame
			return torso * CF(s, 0.5, 0) * CFrame.Angles(0, 0, s * rad(a(q, 0.02, 5, 1.5) + breath * 0.5 + chest * 0.8)) * CFrame.Angles(rad(a(p, 0.02, 5, 1.2)), 0, 0) * CF(s * 0.5, -0.5, 0)
		end
		local function leg(s: number, p: string, q: string): CFrame
			return torso * CF(s * 0.5, -1, 0) * CFrame.Angles(0, 0, s * rad(a(q, 0, 1.5, 1.1))) * CFrame.Angles(rad(a(p, 0.03, 6, 1.4)), 0, 0) * CF(0, -1, 0)
		end
		kit:body({ torso = torso, head = head, left = arm(-1, "la", "ls"), right = arm(1, "ra", "rs"), leftLeg = leg(-1, "ll", "lo"), rightLeg = leg(1, "rl", "ro") })
		X.torso = torso
		X.fist = torso * CF(1, 0.5, 0) * CFrame.Angles(rad(P.ra(t)), 0, 0) * CF(0.5, -1.5, 0)
	end

	-- ── the camera ──
	local function camera(t: number)
		local a, d, y = camA(t), camD(t), camH(t)
		local eye = X.dir(a) * d + V(0, y, 0)
		-- (what it looks at follows the Hunter with a little weight)
		local p = X.root.Position
		local late = if t > 1.05 and t < 4.15 then rootAt(t - 0.045).Position elseif t > 4.2 then rootAt(max(4.15, t - 0.05)).Position else p
		local look = p:Lerp(late, 0.7) + V(0, camUp(t), 0)
		if t < 1.05 or t > 17.1 then
			look = V(0, 3 + camUp(t), 0)
		end
		local s = 0
		for _, k in SHAKES do
			if t >= k[1] then
				s += k[2] * exp(-(t - k[1]) / k[3])
			end
		end
		-- a hand holds it: never quite still, except where the film starts and ends
		local hold = 0.12 * F.bump(1.2, 2.2, 16, 17, t)
		local n = V(math.noise(t * 14, 1), math.noise(t * 14, 2), math.noise(t * 14, 3)) * s * 1.3 + V(math.noise(t * 0.9, 4), math.noise(t * 0.9, 5), math.noise(t * 0.9, 6)) * hold * 6
		local cf = CFrame.lookAt(eye + n, look + n * 0.5)
		local roll = -0.05 * F.bump(1.5, 2.2, 2.4, 3, t) + 0.05 * F.bump(5.8, 6.4, 10, 11, t) + 0.16 * F.bump(3.3, 3.8, 3.95, 4.15, t) + 0.02 * s * math.noise(t * 12, 9)
		kit:cam(cf * CFrame.Angles(0, 0, roll), camF(t))
		X.cam, X.eye = cf, eye
	end

	-- ── the sky and the light ──
	local dusk = F.at({ { 0, 0 }, { 1.45, 0 }, { 2.2, 0.55 }, { 2.95, 1 }, { 14.7, 1 }, { 15.25, 0.72 }, { 16.1, 0.08 }, { 16.7, 0 }, { 18.5, 0 } })
	local DAY = { top = rgb(74, 128, 205), horizon = rgb(196, 215, 232), below = rgb(170, 178, 186), sunColor = rgb(255, 247, 232), ambient = rgb(168, 180, 200), ambientLow = rgb(140, 140, 142), haze = rgb(200, 215, 230) }
	local GOLD = { top = rgb(98, 104, 178), horizon = rgb(255, 190, 128), below = rgb(150, 120, 120), sunColor = rgb(255, 206, 150), ambient = rgb(168, 150, 180), ambientLow = rgb(140, 110, 110), haze = rgb(248, 186, 140) }
	local DUSK = { top = rgb(58, 38, 116), horizon = rgb(255, 146, 92), below = rgb(92, 58, 98), sunColor = rgb(255, 190, 136), ambient = rgb(186, 164, 214), ambientLow = rgb(150, 116, 136), haze = rgb(206, 124, 142) }
	local function sky(t: number)
		local d = dusk(t)
		local s: any = {}
		for key, c in DAY do
			s[key] = if d < 0.5 then F.mix(c, GOLD[key], d * 2) else F.mix(GOLD[key], DUSK[key], d * 2 - 1)
		end
		local suck = E.into(F.span(12.3, 12.58, t)) * (if t < 12.6 then 1 else 0)
		local white = max(F.hit(t - 4.15, 0.05), 0.55 * F.hit(t - 12.6, 0.03))
		local flare = 0.5 * F.hit(t - 13.2, 0.16) + 0.75 * F.hit(t - 13.7, 0.18) + 0.8 * F.hit(t - 14.2, 0.2) + 0.5 * F.hit(t - 12.6, 0.6)
		local hour = 13.6 + (17.2 - 13.6) * d
		local w = (hour / 24) * 2 * pi
		s.sun = V(sin(w), -cos(w), 0.34 * (1 - d) + 0.06).Unit
		s.clock = hour
		s.sunPower = F.lerp(2.5, 2.3, d) * (1 - 0.7 * suck)
		s.ambientPower = F.lerp(0.85, 1.42, d) * (1 - 0.62 * suck) + 0.12 * flare
		s.hazeDensity = F.lerp(0.00042, 0.00062, d)
		s.exposure = F.lerp(0.02, 0.26, d) - 0.95 * suck + 1.3 * white + 0.22 * flare + 0.18 * F.bump(12.7, 12.9, 14.6, 15.6, t)
		s.saturation = 0.12 + 0.16 * d - 0.45 * suck
		s.contrast = 0.05 + 0.08 * d + 0.12 * suck
		s.bright = 0.16 * white
		s.bloom = 0.42 + 0.25 * d + 0.9 * white + 0.18 * flare
		s.clouds = 0.36 + 0.14 * d
		s.stars = 0.5 * max(0, d - 0.6)
		s.focus = V(X.root.Position.X, min(30, X.root.Position.Y), X.root.Position.Z)
		s.shadow = if t < 1.6 or t > 16.3 then 60 elseif t > 4.5 and t < 5.9 then 330 elseif t > 12.6 then 260 else 190
		kit:env(s)
		X.dusk, X.white, X.flare, X.suck = d, white, flare, suck
	end

	-- ── the plain: rings of plates to the horizon, and the stone the Hunter stands on ──
	local N = kit.Shapes.PLATES
	local plates = kit:pool({ mesh = "plate", n = N * RINGS, mat = "Concrete", color = rgb(163, 166, 171), fixed = true })
	local hub = kit:pool({ shape = "cyl", n = 1, mat = "Concrete", color = rgb(163, 166, 171), fixed = true })
	local GREY = rgb(163, 166, 171)
	local plate = {}
	for ring = 1, RINGS do
		for i = 1, N do
			-- (three plates to a land, their seams on its borders)
			local a = L0 - pi / 6 + (i - 0.5) * 2 * pi / N
			local k = floor((i - 1) / (N / 6)) + 1
			local r = R1 * RATIO ^ (ring - 1)
			local id = (ring - 1) * N + i
			plate[id] = { a = a, k = k, r = r, mid = r * 1.18, id = id, go = X.frontAt(k, r) + 0.11 * h(id, 2), back = X.wallAt(r * 1.1), state = "" }
		end
	end
	local THICK = 26 -- (0.06 of it is 1.5 studs)
	local function plain(t: number)
		for _, p in plate do
			if t < p.go or t >= p.back + 0.16 then
				if p.state ~= "whole" then
					p.state = "whole"
					plates:set(p.id, CFrame.Angles(0, p.a, 0), V(p.r, THICK, p.r), GREY, 0)
				end
			elseif t >= p.back then
				p.state = "back"
				plates:set(p.id, CF(0, -3.2 * (1 - E.out(F.span(p.back, p.back + 0.16, t))), 0) * CFrame.Angles(0, p.a, 0), V(p.r, THICK, p.r), GREY, 0)
			else
				local s = (t - p.go) / 0.34
				if s < 1 then
					p.state = "breaks"
					-- it lifts, tips outwards, crumbles away
					local out = X.dir(p.a)
					local w = p.r * 0.36
					local k = 1 - 0.8 * E.into(s)
					local lift = w * (0.22 * sin(min(1, s * 1.6) * pi) - 0.55 * s * s)
					local cf = CF(out * p.mid + V(0, min(lift, 40), 0)) * CFrame.Angles(0, p.a + 0.3 * s * hs(p.id, 4), 0) * CFrame.Angles(-1.5 * s * (h(p.id, 5) - 0.25), 0, 1.1 * s * hs(p.id, 6)) * CF(0, 0, -p.mid * k)
					plates:set(p.id, cf, V(p.r * k, THICK * k, p.r * k), F.mix(GREY, GLOW[KIND[p.k]], 0.25 + 0.4 * s), E.into3(s))
				elseif p.state ~= "gone" then
					p.state = "gone"
					plates:off(p.id)
				end
			end
		end
		if t < at0 + 0.06 or t > X.SWEEP + 0.12 then
			hub:set(1, CF(0, -0.75, 0) * CFrame.Angles(0, 0, pi / 2), V(1.5, R1 * 2.02, R1 * 2.02), GREY, 0)
		else
			local s = F.span(at0 + 0.06, 5.4, t)
			if s < 1 then
				hub:set(1, CF(0, -0.75 - 6 * E.into(s), 0) * CFrame.Angles(0, 0, pi / 2), V(1.5, R1 * 2.02 * (1 - 0.3 * s), R1 * 2.02 * (1 - 0.3 * s)), GREY, 0)
			else
				hub:off(1)
			end
		end
	end

	-- ── the cracks: six ragged lines of light, that stay as the faint borders of the lands ──
	local steps = if low then 18 else 34
	local cracks = kit:pool({ shape = "block", n = 6 * steps * 2, mat = "Neon", cast = false, fixed = true })
	local line = {}
	for b = 1, 6 do
		local a = L0 - pi / 6 + (b - 1) * pi / 3
		local last = V(0, 0, 0)
		for i = 1, steps do
			local r = 1.2 * 1.36 ^ (i * (22 / steps))
			local p = X.dir(a + 0.05 * hs(b, i) * min(1, i * (20 / steps) / 4)) * r
			local mid, len = (last + p) / 2, (p - last).Magnitude
			table.insert(line, { cf = CFrame.lookAt(mid, p), len = len, r = r, b = b, w = min(9, 0.16 + r * 0.02), t0 = at0 + 0.16 * (i / steps) ^ 0.8, back = X.wallAt(r), id = #line + 1 })
			last = p
		end
	end
	local function crack(t: number)
		if t < at0 or t > 15.5 then
			if X.cracked then
				X.cracked = false
				for i = 1, #line * 2 do
					cracks:off(i)
				end
			end
			return
		end
		X.cracked = true
		for i, l in line do
			local s = (t - l.t0) / 0.07
			if s <= 0 or t > l.back then
				cracks:off(i)
				cracks:off(i + #line)
			else
				s = min(1, s)
				local hot = F.hit(t - l.t0, 0.35)
				local calm = 0.42 + 0.1 * sin(t * 2 + l.b + i)
				local lower = E.io((t - X.frontAt((l.b - 1) % 6 + 1, l.r)) / 0.25)
				local c1, c2 = GLOW[KIND[(l.b + 4) % 6 + 1]], GLOW[KIND[l.b]]
				local w = l.w * s * (0.3 + 1.1 * hot)
				local y = 0.03 + 0.02 * (l.b % 2) - 5.1 * lower
				cracks:set(i, l.cf * CF(0, y, 0), V(w, 0.12, l.len * 1.02), F.mix(F.mix(c1, c2, 0.5 + 0.5 * sin(i * 2.2)), rgb(255, 246, 224), 0.75 * hot), 0.12 + (1 - hot) * (1 - calm) * 0.85)
				cracks:set(i + #line, l.cf * CF(0, y - 0.05, 0), V(w * 3.4, 0.08, l.len * 1.02), F.mix(c1, c2, 0.5), 0.72 + 0.2 * (1 - hot))
			end
		end
	end

	-- ── the lights, the dust, the ring of pressure, the burning trail ──
	local spark = X.pile({ shape = "ball", n = 26, mat = "Neon", cast = false, fixed = true })
	X.spark = spark
	local hoop = X.pile({ mesh = "hoop", n = 16, mat = "Neon", cast = false, fixed = true })
	-- a push of air: rings close behind each other, each fainter (s 0..1 its life)
	function X.ring(cf: CFrame, w: number, thick: number, c: Color3, s: number)
		w = math.min(w, 990) -- (Roblox draws no part longer than 2,048 studs)
		for i = 0, 3 do
			hoop.add(cf, V(w * (1 - 0.035 * i), thick * (1 + 0.5 * i), w * (1 - 0.035 * i)), c, 1 - (1 - s) ^ 1.3 * (0.36 - 0.075 * i))
		end
	end
	local puffs = X.pile({ mesh = "billow1", n = 90, mat = "SmoothPlastic", cast = false })
	X.puffs = puffs
	local seedGlow = {}
	for k = 1, 6 do
		seedGlow[k] = kit:emitter({ tex = "glow", color = GLOW[KIND[k]], size = { { 0, 2.6 }, { 1, 0.4 } }, clear = { { 0, 0.45 }, { 1, 1 } }, life = { 0.18, 0.3 }, speed = { 0, 0.6 }, spread = { 180, 180 }, emission = 0.75 })
	end
	local dust = kit:emitter({ tex = "smoke", color = rgb(206, 204, 200), size = { { 0, 2 }, { 0.3, 5 }, { 1, 9 } }, clear = { { 0, 0.72 }, { 0.2, 0.66 }, { 1, 1 } }, life = { 0.6, 1.2 }, speed = { 26, 60 }, side = true, spread = { 180, 6 }, drag = 3, accel = V(0, 3, 0), spin = { -60, 60 }, emission = 0.1, box = V(3, 0.5, 3) })
	local trail = kit:emitter({ tex = "fire", colors = { rgb(255, 206, 110), rgb(255, 128, 30), rgb(214, 48, 18), rgb(70, 26, 30) }, size = { { 0, 3 }, { 0.4, 5.5 }, { 1, 2 } }, clear = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } }, life = { 0.35, 0.8 }, speed = { 1, 7 }, spread = { 60, 60 }, spin = { -160, 160 }, emission = 0.55, box = V(2.5, 1, 2.5) })
	local embers = kit:emitter({ tex = "star", colors = { rgb(255, 240, 190), rgb(255, 150, 50) }, size = { { 0, 0.7 }, { 1, 0.1 } }, clear = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.5, 1.2 }, speed = { 4, 18 }, spread = { 80, 80 }, accel = V(0, -8, 0), emission = 0.8, box = V(3, 2, 3) })
	local tail = {}
	for i = 1, 7 do
		tail[i] = kit:beam({ emission = 0.3, fade = 0 })
	end
	local key = kit:light()
	local rimlight = kit:light()
	X.key, X.rimlight = key, rimlight
	local flames = X.pile({ mesh = "flame", n = 330, mat = "Neon", cast = false })
	X.flames = flames
	local function air(t: number)
		-- six lights at the back, one after the other; they burst into the wings
		for k = 1, 6 do
			local t0 = 0.62 + (k - 1) * 0.07
			local e = seedGlow[k]
			if t > t0 and t < 1.46 then
				local s = F.settle(t - t0, 2.2, 7) * (1 + 1.6 * E.into(F.span(1.32, 1.42, t)))
				local slot = Wings.SLOT[KIND[k]]
				local p = X.root * V(slot.side * (0.75 + 0.35 * abs(slot.tier - 2) * 0.4), 1.15 - (slot.tier - 1) * 0.85, 0.95 + 0.08 * sin(t * 9 + k))
				spark.add(CF(p), 0.42 * s, F.mix(GLOW[KIND[k]], C3(1, 1, 1), 0.35), 0)
				e.at, e.rate = CF(p), 26
			else
				e.rate = 0
			end
		end
		if t > 0.62 and t < 1.46 then
			key:set(X.root * V(0, 0.6, 2.2), rgb(214, 208, 255), 1.2 * F.span(0.62, 1.2, t), 12)
		elseif t >= 1.4 and t < 4.1 then
			key:set(X.root * V(0, 1, -7), rgb(255, 226, 206), 1.1 + 2.6 * F.hit(t - 1.4, 0.14), 26)
		end
		-- the jump: a ring of dust, a push of air
		local function push(t0: number, r: number, tall: number, n: number, life: number, c: Color3)
			local s = (t - t0) / life
			if s <= 0 or s >= 1 then
				return
			end
			for i = 1, math.ceil(n * X.n) do
				local a = i / math.ceil(n * X.n) * 2 * pi + 0.2 * hs(i, 3)
				local out = E.out3(s) * r * (0.85 + 0.3 * h(i, 4))
				local size = (0.25 + E.out(s)) * tall * (0.7 + 0.6 * h(i, 5))
				puffs.add(CF(X.dir(a) * (1.5 + out) + V(0, size * 0.28 + tall * 0.25 * s, 0)) * CFrame.Angles(-s * 3 + i, a, i), V(size * 1.5, size * 0.75, size), c, 0.62 + 0.38 * s ^ 1.2)
			end
		end
		push(1.05, 14, 1.5, 34, 0.75, rgb(214, 215, 216))
		push(4.15, 74, 13, 60, 1.05, rgb(206, 196, 190))
		if X.once("jump", 1.05) then
			dust.at = CF(0, 0.4, 0)
			dust:burst(26)
		end
		if X.once("crash", 4.15) then
			dust.at = CF(0, 1, 0)
			dust:burst(90)
			embers.at = CF(0, 1.5, 0)
			embers:burst(70)
		end
		for _, r in { { 1.05, 20, 0.45, rgb(236, 240, 246), 0.35 }, { 2.05, 42, 0.5, rgb(255, 224, 206), 11 }, { 4.15, 210, 0.7, rgb(255, 224, 190), 1.6 } } do
			local s = (t - r[1]) / r[3]
			if s > 0 and s < 1 then
				local w = E.out3(s) * r[2]
				X.ring(CF(0, r[5], 0), w, 6 + w * 0.22, r[4], s)
			end
		end
		-- the dive burns
		local hot = F.bump(3.36, 3.7, 4.13, 4.16, t)
		local v = if t > 3.3 and t < 4.16 then rootAt(t).Position.Y - rootAt(t - 0.02).Position.Y else 0
		trail.rate = 170 * hot
		embers.rate = 150 * hot
		if hot > 0.01 then
			local p = X.root.Position
			trail.at = CF(p + V(0, 2, 0))
			embers.at = CF(p + V(0, 3, 0))
			local long = clamp(-v * 50 * 0.36, 6, 70) * hot
			for i, b in tail do
				local a = i / #tail * 2 * pi + t * 17
				local w = 0.9 + 0.7 * h(i, 2)
				local q = p + V(cos(a) * w, 1.5, sin(a) * w)
				local l = long * (0.7 + 0.6 * h(i, 3))
				b:set(q, q + V(cos(a + 1.8) * 1.6, l, sin(a + 1.8) * 1.6), V(-sin(a) * 3, l * 0.3, cos(a) * 3), V(sin(a) * 4, l * 0.3, -cos(a) * 4), 1.7, 0.1, F.mix(rgb(255, 170, 66), rgb(236, 66, 20), h(i, 5)), 1 - 0.5 * hot)
			end
			-- tongues of it, licking back along the body
			for i = 1, math.ceil(34 * X.n) do
				local s = (t * 3.1 + h(i, 1)) % 1
				local a = h(i, 2) * 2 * pi + t * 15
				local w = 1.5 + 0.8 * s
				local q = p + V(cos(a) * w, -2.6 + s * (7 + long * 0.55), sin(a) * w)
				flames.add(F.along(q, V(cos(a + 1.4) * 0.35, 1, sin(a + 1.4) * 0.35), V(cos(a), 0, sin(a))), V(3, 5.5 * (1 - s * 0.6), 4) * (0.7 + 0.4 * h(i, 6)), F.ramp({ rgb(255, 232, 140), rgb(255, 160, 44), rgb(240, 72, 22), rgb(150, 26, 22) }, s), 0.15 + 0.75 * s ^ 2 + (1 - hot) * 0.8)
			end
			key:set(p + V(0, 3, 0), rgb(255, 156, 70), 3.4 * hot, 44)
		else
			for _, b in tail do
				b:off()
			end
		end
		if t >= 4.15 and t < 5.8 then
			key:set(V(0, 5, 0) + X.root.Position * 0.5, rgb(255, 230, 196), 7 * F.hit(t - 4.15, 0.22) + 1.2, 60)
		end
	end

	-- ── the ceiling of clouds, over the dusk: heaps of billows, lit from the side by the low sun ──
	local clouds = {}
	local HEAPS, EACH = if low then 9 else 18, if low then 5 else 11
	local pool = kit:pool({ mesh = "billow3", n = HEAPS * EACH, mat = "SmoothPlastic", cast = false, fixed = true })
	for i = 1, HEAPS do
		local a, r = i * 2.39996 + 0.4 * h(i, 1), 130 + 760 * ((i - 1) / HEAPS) ^ 0.8
		local y, big = 236 + 70 * h(i, 2) + r * 0.02, (0.75 + 0.6 * h(i, 3)) * (0.75 + r / 1100)
		for j = 1, EACH do
			local w = j * 2.39996 + i
			local far = math.sqrt((j - 1) / EACH)
			local d = 58 * big * far
			-- (flat below, heaped up in the middle, small shreds at the rim)
			local p = X.dir(a) * r + V(cos(w) * d * 1.8, big * (20 * h(i, j) * (1 - far) + 5 * hs(j, i)), sin(w) * d)
			local flat = V(p.X, 0, p.Z)
			local s = big * (92 - 46 * far) * (0.7 + 0.5 * h(i * 9, j))
			table.insert(clouds, { a = math.atan2(p.X, p.Z), r = flat.Magnitude, y = y + p.Y, s = V(s * 1.6, s * 0.5, s * 1.15), t0 = 1.75 + 0.5 * h(i, 5) + 0.02 * j, id = #clouds + 1 })
		end
	end
	local function ceiling(t: number)
		if t < 1.7 or t > 15.9 then
			if X.ceiling then
				X.ceiling = false
				for i in clouds do
					pool:off(i)
				end
			end
			return
		end
		X.ceiling = true
		local tear = E.out3(F.span(12.62, 14.6, t)) * 300 + 70 * E.io(F.span(14.2, 14.9, t))
		local away = E.into(F.span(14.95, 15.8, t)) * 1500
		local fade = E.io(F.span(15.2, 15.8, t))
		for i, c in clouds do
			-- (they gather out of the haze as the day goes)
			local born = E.io((t - c.t0) / 0.9)
			if born <= 0 then
				pool:off(i)
				continue
			end
			local near = math.exp(-(c.r / 460) ^ 2)
			local push = tear * near * (1 + 50 / (c.r + 40))
			local a = c.a + t * 0.004 + 0.3 * E.out(F.span(12.6, 14.4, t)) * near
			local p = X.dir(a) * (c.r + push + away) + V(0, c.y + push * 0.15, 0)
			local lit = F.mix(rgb(168, 112, 158), rgb(255, 214, 176), 0.85 * math.exp(-(c.r / 230) ^ 2) * F.bump(12.6, 13, 14.4, 15.4, t))
			pool:set(i, CF(p) * CFrame.Angles(0, a + i, 0), c.s * (0.55 + 0.45 * born), F.mix(rgb(236, 238, 243), lit, X.dusk), 1 - born * (1 - fade))
		end
	end

	-- a thing that happens once, in the frame its time is reached
	local done = {}
	function X.once(name: string, when: number): boolean
		if X.t >= when and not done[name] then
			done[name] = true
			return X.t - when < 0.25
		end
		return false
	end

	Wings.new(X)
	Lands.new(X)
	Crown.new(X)

	local film: any = { length = Film.LENGTH, beats = Film.beats, X = X }
	function film.at(t: number)
		t = clamp(t, 0, Film.LENGTH)
		X.dt = t - X.t
		X.t = t
		X.root = rootAt(t)
		X.back = X.root * CF(0, 0.35, 0.55)
		X.yaw = yaw(t)
		body(t)
		camera(t)
		sky(t)
		plain(t)
		crack(t)
		key:off()
		rimlight:off()
		air(t)
		ceiling(t)
		X.lands(t)
		X.wings(t)
		X.crown(t)
		for _, p in piles do
			p.flush()
		end
	end
	-- how long the heaviest moment takes to work out here (seconds), before the film starts
	function film.trial(): number
		film.at(13.92)
		local c = os.clock()
		film.at(13.94)
		film.at(13.96)
		local cost = (os.clock() - c) / 2
		table.clear(done)
		for _, e in kit.emitters do
			e.owed, e.rate = 0, 0
		end
		X.unstand()
		film.at(0)
		return cost
	end
	return film
end
return Film
