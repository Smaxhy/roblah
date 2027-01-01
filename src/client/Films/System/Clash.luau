--!native
--!optimize 2
--[[
	THE FIRST FIGHT (film "system", from Clash.FROM on): the Hunter against the four guardians, one after another, and then
	against THE SYSTEM itself. Told in TAKES: each is a camera of its own, a place of its own on the plate, its own clock.

		Clash.new(X) -> c      c.at(t) (the film's seconds), c.from, c.to, c.cuts, c.hunter
		Clash.LONG             how many seconds all of it takes;  Clash.BEATS: the film's seconds of what is heard
		Clash.start(id)        when a take begins
		Clash.new(X, set)      other takes, told the same way (SystemEnd/Climb): { FROM, TAKES, LONG }, set.lit(state) for a
		                       light of its own, set.sky(t) for what is round it. Clash.lay(set) says when each begins
	A take: len, cam { at, to, fov, lean } over its own seconds u (near = true: told from the Hunter).
		warp { { u, w } }      its action goes by w: slow where it should be seen, still where a blow lands
		pos, yaw, flip, cart   the Hunter's middle, his front (0 looks along -Z, pi along +Z), turns over backwards, sideways
		poses                  client/Films/Hunter's, over w;  run { w0, w1, stride }: his legs run there
		foes { name = { at, turn, keys(a), lit } }, sys { at, keys(a) }    who else is in it, over w
		hits { { w, place, size, more } }   blows on the floor (System/Void);  flash { { w, how much } }
		sun                    the light comes from there: always from behind what is looked at, so it stands off the dark
		fx(w, u, S)            what flies, over the action's clock; S: the tools below
	Nobody is where he was in the take before by more than a cut can hide, and every blow is seen coming, landing, and what
	it does.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Hunter = require(script.Parent.Parent:WaitForChild("Hunter"))
local Actor = require(script.Parent.Parent:WaitForChild("Actor"))
local ClashForms = require(script.Parent:WaitForChild("ClashForms"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local UP = V(0, 1, 0)

-- (how tall the boss and its four are)
local TALL: { [string]: number } = { system = 32, sentinel = 19, judicator = 17, hollow = 13, architect = 16 }
local Clash: any = { FROM = 18.95 }

-- ── how he stands, now and again ──
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local GUARD = { rx = -7, ty = -14, ll = 20, rl = -18, lo = 5, ro = 6, la = 34, ls = 10, ra = 46, rs = 14, wx = 34, hx = 6, hy = 12 }
local LOW = { rx = -16, ty = -34, ll = 44, rl = -40, lo = 6, ro = 9, la = 52, ls = 14, ra = -28, rs = 36, wx = 46, hx = 18, hy = 32 }
local SLIDE = { rx = 54, rz = -12, ty = -12, la = 14, ls = 66, ra = 150, rs = 20, ll = 40, rl = 92, lo = 5, ro = 6, hx = -36, hy = 14, wx = 30, wz = 60 }
local COIL = { rx = -24, ty = -64, la = 66, ls = 8, ra = -56, rs = 30, ll = 62, rl = -40, lo = 6, ro = 8, hx = 24, hy = 48, wx = 52 }
local RISE = { rx = 12, ty = 44, la = -24, ls = 42, ra = 168, rs = 12, ll = -22, rl = 44, lo = 5, ro = 6, hx = 22, hy = -24, wx = 74 }
local LUNGE = { rx = -30, ty = -42, ll = 58, rl = -56, lo = 7, ro = 9, la = -34, ls = 44, ra = 26, rs = 104, wx = 78, hx = 26, hy = 32 }
local LEAP = { rx = -22, ty = -10, ll = 66, rl = -44, lo = 6, ro = 6, la = 84, ls = 30, ra = -30, rs = 44, hx = 24, hy = 6, wx = 40 }
local LEAP2 = { rx = -18, ty = 14, ll = -46, rl = 62, lo = 6, ro = 6, la = -30, ls = 50, ra = 64, rs = 40, hx = 22, hy = -6, wx = 50 }
local OVER = { rx = 20, ty = -6, la = 172, lc = -12, ra = 188, rc = -8, ll = -18, rl = 52, lo = 5, ro = 6, hx = 26, wx = 64 }
local CROUCH = { rx = -34, ty = 10, la = 58, ls = 24, ra = -12, rs = 84, ll = 98, rl = -14, lo = 9, ro = 8, hx = -14, wx = 66 }
local HELD = { rx = -4, ty = 6, la = 96, lc = -24, ls = 2, ra = 96, rc = -16, rs = 2, ll = 34, rl = -22, lo = 3, ro = 3, hx = 8, wx = 64 }

local function toward(a: Vector3, b: Vector3): number
	local d = b - a
	return math.atan2(-d.X, -d.Z)
end

local TAKES: { any } = {
	-- ═══ he gets up ═══ the floor jumps with its steps; he takes his weapon low
	{ id = "ready", len = 1.0, sun = V(-0.5, 0.42, 0.75), key = 0.75,
		cam = { at = { { 0, V(4.6, 2.1, -4.4) }, { 1.0, V(3.0, 2.7, -1.4) } }, to = { { 0, V(-0.6, 3.1, 6) }, { 1.0, V(-0.4, 3.75, 6) } }, fov = { { 0, 52 }, { 1.0, 46 } }, lean = { { 0, 0.05 }, { 1.0, -0.03 } } },
		shakes = { { 0.2, 0.25, 0.09 }, { 0.5, 0.4, 0.09 }, { 0.8, 0.6, 0.1 } },
		pos = { { 0, V(0, 2.7, 6) }, { 0.45, V(0, 2.85, 6) }, { 0.8, V(0, 2.5, 6) }, { 1, V(0, 2.45, 6) } }, yaw = { { 0, -0.15 }, { 1, 0.05 } },
		poses = { { 0, like(GUARD, { hx = -8 }) }, { 0.2, GUARD }, { 0.42, { rx = -2, ty = 16, ll = 18, rl = -16, lo = 5, ro = 6, la = 28, ls = 10, ra = 104, rs = -6, rc = 30, wx = 14, wz = -40, hx = 6, hy = -10 } }, { 0.74, LOW }, { 1, like(LOW, { rx = -19, hx = 22 }) } },
		fx = function(w: number, _: number, S: any)
			S.pebbles({ 0.2, 0.5, 0.8 }, w, V(0, 0, 4), 9)
			S.gleam(w, 0.56, 0.8)
		end },
	-- ═══ it comes ═══ over his hip: a door that falls, running
	{ id = "charge", len = 0.95, sun = V(0.35, 0.5, -0.8), key = 0.5,
		cam = { at = { { 0, V(4.6, 1.5, 15) }, { 0.95, V(3.5, 1.2, 13) } }, to = { { 0, V(2.6, 6, -20) }, { 0.7, V(3, 7.6, -20) }, { 0.95, V(3, 9.6, -14) } }, fov = { { 0, 50 }, { 0.95, 66 } }, lean = { { 0, -0.03 }, { 0.95, 0.06 } } },
		shakes = { { 0.16, 0.3, 0.07 }, { 0.32, 0.42, 0.07 }, { 0.48, 0.55, 0.07 }, { 0.64, 0.7, 0.07 }, { 0.8, 0.9, 0.08 } },
		pos = { { 0, V(0.4, 2.5, 6) }, { 0.7, V(0.4, 2.4, 6) }, { 0.95, V(0.5, 2.3, 5.2) } }, yaw = { { 0, 0 }, { 1, 0 } },
		poses = { { 0, LOW }, { 0.7, like(LOW, { rx = -20 }) }, { 0.95, like(LOW, { rx = -30, ll = 54, rl = -50 }) } },
		foes = { sentinel = { at = { { 0, V(12, 0, -56), V(-6, 0, 46) }, { 0.95, V(5.6, 0, -9), V(-6, 0, 54) } }, turn = { { 0, pi - 0.16 }, { 0.95, pi - 0.26 } }, lit = 1, keys = function(a: any, S: any): any
			local out = {}
			for k = 0, 5 do
				S.stride(a, out, k * 0.16, if k % 2 == 0 then "L" else "R", if k >= 5 then a.pose("sweep", 1) else nil)
			end
			return out
		end } },
		hits = { { 0.16, V(10.6, 0, -45), 5, { whole = true, chips = 8 } }, { 0.32, V(9.4, 0, -37), 5, { whole = true, chips = 8 } }, { 0.48, V(8.4, 0, -29), 6, { arms = 4, chips = 10 } }, { 0.64, V(7.4, 0, -21), 7, { arms = 5, chips = 12 } }, { 0.8, V(6.4, 0, -12), 8, { arms = 6, chips = 14 } } },
		fx = function(w: number, _: number, S: any)
			S.glare(S.foe("sentinel"):point("Heart") + V(-5, 2, 7), 1.1)
		end },
	-- ═══ under the blade ═══ from the side; the world slows down while it goes over his face
	{ id = "under", len = 1.05, sun = V(0.42, 0.4, 0.82), key = 1.0, rim = 1.3,
		warp = { { 0, 0 }, { 0.3, 0.3 }, { 0.42, 0.37 }, { 1.12, 0.545 }, { 1.2, 0.6 }, { 1.36, 0.74 } },
		cam = { at = { { 0, V(-3.4, 2.6, -4.6) }, { 0.36, V(-2.6, 1.5, -5.4) }, { 1.12, V(-1.5, 1.15, -6.2) }, { 1.36, V(-1.9, 1.5, -6.6) } }, to = { { 0, V(2.0, 3.0, 9) }, { 0.36, V(2.0, 2.9, 2) }, { 1.12, V(2.4, 2.2, -1.6) }, { 1.24, V(3.0, 2.0, -3.6) }, { 1.36, V(3.4, 1.8, -7.6) } }, fov = { { 0, 62 }, { 0.36, 64 }, { 1.12, 60 }, { 1.36, 66 } }, lean = { { 0, -0.03 }, { 0.5, 0.05 }, { 1.12, 0.1 }, { 1.36, 0 } } },
		shakes = { { 0, 0.5, 0.1 }, { 1.2, 0.35, 0.15 } },
		pos = { { 0, V(2.0, 2.5, 15), V(2, 0, -40) }, { 0.2, V(2.6, 2.2, 7.6), V(2, -4, -34) }, { 0.31, V(3.0, 1.4, 4.0), V(2, -2, -30) }, { 0.44, V(3.2, 1.25, 0.6), V(1, 0, -26) }, { 0.54, V(3.4, 1.25, -2.2), V(1, 0, -30) }, { 0.68, V(3.6, 1.35, -7.4), V(0, 1, -34) }, { 0.88, V(3.6, 2.0, -13), V(0, 2, -14) } },
		yaw = { { 0, 0 }, { 0.6, 0 }, { 0.72, 0.5 }, { 0.88, 1.9 } },
		poses = { { 0, like(LOW, { rx = -30 }) }, { 0.16, like(LOW, { rx = -26, ll = -30, rl = 40 }) }, { 0.26, like(SLIDE, { rx = 24, ll = 60, rl = 80 }) }, { 0.36, SLIDE }, { 0.56, like(SLIDE, { rx = 58 }) }, { 0.68, like(SLIDE, { rx = 20, ty = -30, ra = 40, ll = 70, rl = 30, hx = 0 }) }, { 0.88, COIL } },
		run = { 0, 0.22, 5 },
		foes = { sentinel = { at = { { 0, V(0, 0, -16), V(0, 0, 40) }, { 0.3, V(0, 0, -9.4), V(0, 0, 3) }, { 0.9, V(0, 0, -8.6) } }, turn = { { 0, pi - 0.2 }, { 0.3, pi - 0.1 }, { 0.9, pi + 0.1 } }, lit = 1, keys = function(a: any): any
			return { { 0, a.pose("sweep", 1) }, { 0.24, a.pose("sweep", 1, { Body = { -4, -54, 0, 0, -3.0, -0.6 } }) }, { 0.44, a.pose("sweep", 2, { Body = { -12, 6, 0, 0, -4.6, 1.4 }, R = { -0.02, -0.56, 0.78 }, GR = { -14, 4, -84 } }) }, { 0.58, a.pose("sweep", 3, { Body = { -12, 50, 0, 0, -5.2, 0.8 }, R = { -0.5, -0.54, 0.5 }, GR = { -8, 40, -84 } }) }, { 0.9, a.pose("sweep", 4) } }
		end } },
		hits = { { 0.3, V(-1, 0, -10), 7, { chips = 8, arms = 4, dry = true, dust = 0 } } },
		fx = function(w: number, u: number, S: any)
			-- (his own weapon lies against the underside of it as it goes over: a seam of sparks)
			local on = F.bump(0.38, 0.4, 0.54, 0.57, w)
			if on > 0 then
				S.grind(u, S.hunter.grip:Lerp(CF(S.hunter.tip), 0.7).Position, V(0.5, 0.4, 0.2), on)
			end
			S.trail(w, 0.62, 0.9)
			S.rush(w, 0.1, 0.62, V(0, 0, -1))
			S.scrape(w, 0.3, 0.5)
		end },
	-- ═══ the counter ═══ from low: up its side, and its armor goes
	{ id = "counter", len = 1.3, sun = V(-0.6, 0.5, -0.62), key = 0.6, rim = 1.2,
		warp = { { 0, 0 }, { 0.3, 0.3 }, { 0.335, 0.335 }, { 0.43, 0.338 }, { 0.5, 0.39 }, { 0.95, 0.66 }, { 1.3, 1.02 } },
		cam = { at = { { 0, V(14, 1.7, 5) }, { 0.35, V(12.6, 1.5, 6) }, { 0.95, V(13.4, 2.6, 9) }, { 1.3, V(13, 3.2, 11) } }, to = { { 0, V(4, 4, -5) }, { 0.35, V(1.6, 9.2, -6) }, { 0.95, V(-1, 10.2, -7) }, { 1.3, V(-2, 7, -7) } }, fov = { { 0, 60 }, { 0.35, 66 }, { 0.43, 62 }, { 1.3, 64 } }, lean = { { 0, -0.05 }, { 0.35, 0.1 }, { 1.3, 0.02 } } },
		shakes = { { 0.335, 1.5, 0.16 }, { 0.43, 0.9, 0.2 }, { 1.1, 0.7, 0.2 } },
		pos = { { 0, V(8.6, 2.0, -5) }, { 0.2, V(8.4, 1.8, -5) }, { 0.28, V(7.2, 3.6, -5), V(-16, 52, 0) }, { 0.335, V(5.6, 9.2, -5), V(-22, 84, 0) }, { 0.45, V(4.6, 13.4, -4.6), V(-4, 14, 0) }, { 0.62, V(4.4, 14.2, -4.2), V(0, -2, 0) }, { 0.84, V(4.8, 8.6, -3.8), V(1, -42, 0) }, { 0.99, V(5, 1.9, -3.6), V(0, -30, 0) }, { 1.02, V(5, 1.8, -3.6) } },
		yaw = { { 0, pi / 2 - 0.2 }, { 0.3, pi / 2 }, { 0.5, pi / 2 + 0.3 }, { 1.02, pi / 2 + 0.5 } },
		flip = { { 0.4, 0 }, { 0.52, 0.16, 2.6 }, { 0.84, 1 }, { 1.02, 1 } },
		poses = { { 0, COIL }, { 0.22, like(COIL, { rx = -30, ty = -70 }) }, { 0.29, like(COIL, { ra = 40, ty = -10, rx = -6 }) }, { 0.335, RISE }, { 0.45, like(RISE, { ty = 62, ra = 196 }) }, { 0.64, { rx = 10, ty = 30, la = 60, ls = 40, ra = 70, rs = 60, ll = 84, rl = 62, lo = 7, ro = 7, hx = 10, wx = 60 } }, { 0.84, { rx = -6, la = 60, ls = 60, ra = 20, rs = 80, ll = 40, rl = 10, hx = -14, wx = 60 } }, { 1.0, CROUCH } },
		foes = { sentinel = { at = { { 0, V(0, 0, -7) }, { 0.338, V(0, 0, -7) }, { 0.5, V(-5, 0.6, -7.6), V(-26, 0, -2) }, { 0.9, V(-13, 0, -8.6), V(-10, 0, -1) }, { 1.02, V(-13.8, 0, -8.7) } }, turn = { { 0, pi + 0.25 }, { 0.335, pi + 0.1 }, { 0.6, pi - 0.7 }, { 1.02, pi - 1.1 } }, lit = 1, out = { 0.338, 0.7 }, keys = function(a: any): any
			return { { 0, a.pose("sweep", 4) }, { 0.24, a.pose("sweep", 4, { Head = { 2, 50, 0 } }) }, { 0.338, a.pose("sweep", 4, { Head = { -4, 60, 0 } }) },
				{ 0.42, a.pose("stagger", 1, { Body = { 18, 20, -16, 0, 1.2, -1.6 }, two = 0, R = { 0.8, 0.3, 0.2 }, GR = { 40, -60, -30 }, L = { 0.8, 0.5, 0.2 }, hang = 0.7, crumble = 0.05 }) },
				{ 0.66, a.pose("stagger", 2, { Body = { 32, 16, -20, 0, 0.6, -2.4 }, two = 0, R = { 0.9, 0.5, 0 }, GR = { 50, -80, -30 }, L = { 0.9, 0.4, 0 }, hang = 0.8, crumble = 0.12 }) }, { 1.0, a.pose("fall", 2, { crumble = 0.42, look = 0 }) }, { 1.02, a.pose("fall", 2, { crumble = 0.46, look = 0 }) } }
		end } },
		hits = { { 0.94, V(-13, 0, -8.6), 12, { chips = 24 } }, { 1.0, V(5, 0, -3.6), 5, { chips = 8, quiet = true } } },
		flash = { { 0.335, 1.1 } },
		fx = function(w: number, u: number, S: any)
			local at = V(2.8, 9.6, -4.6)
			S.trail(w, 0.24, 0.46)
			S.arc(w - 0.33, CF(at) * A(0.2, 0, 0) * A(0, 0, -pi / 2 - 0.35), 8.4, 0.34, 1)
			S.star(w - 0.335, 1, at, V(-1, 0.5, 0.5), 1.7)
			S.plates(w - 0.338, at, V(-26, 16, 6), 20, 1)
			S.stone(w - 0.338, at, V(-30, 10, 2), 26, 1.3, 2)
			S.ghost(w, 0.28, 0.42)
			S.shock(w - 0.338, CF(at) * A(0, 0, pi / 2), 13)
			S.sparks(u, 0.34, at, 30, 1)
		end },
	-- ═══ the lines ═══ he runs, and light eats the floor behind him; over the last of them
	{ id = "lines", len = 1.55, near = true, sun = V(0.3, 0.45, -0.84), key = 0.6, rim = 1.1,
		warp = { { 0, 0 }, { 0.62, 0.62 }, { 0.74, 0.71 }, { 1.2, 0.86 }, { 1.3, 0.94 }, { 1.55, 1.2 } },
		cam = { at = { { 0, V(7, 0.6, 12) }, { 0.6, V(4.5, 0.2, 12.5) }, { 0.78, V(4, -1.6, 12) }, { 1.2, V(1, -3.6, 12.6) }, { 1.55, V(-5, 0.6, 13) } }, to = { { 0, V(-2, 2.5, -4) }, { 0.6, V(-2.5, 2.8, -4) }, { 1.2, V(-1, 1.2, -3) }, { 1.55, V(2, 1, -4) } }, fov = { { 0, 62 }, { 0.6, 66 }, { 1.2, 60 }, { 1.55, 66 } }, lean = { { 0, -0.05 }, { 0.6, -0.07 }, { 1.2, 0.06 }, { 1.55, 0 } } },
		shakes = { { 0.12, 0.35, 0.08 }, { 0.26, 0.4, 0.08 }, { 0.4, 0.5, 0.08 }, { 0.54, 0.6, 0.1 }, { 1.36, 0.5, 0.12 } },
		pos = { { 0, V(-34, 2.6, 2), V(46, 0, 0) }, { 0.6, V(-6, 2.6, 2), V(46, 2, 0) }, { 0.68, V(-2.2, 3.2, 2), V(44, 20, 0) }, { 0.82, V(3.6, 6.6, 2), V(40, 4, 0) }, { 0.94, V(8.4, 5.2, 2), V(40, -22, 0) }, { 1.03, V(12, 2.3, 2), V(40, -6, 0) }, { 1.2, V(17, 2.1, 2), V(14, 0, 0) } },
		yaw = { { 0, -pi / 2 }, { 1.0, -pi / 2 }, { 1.2, -pi / 2 + 1.1 } },
		flip = { { 0.64, 0 }, { 0.8, -0.34, -3.4 }, { 1.0, -1 }, { 1.2, -1 } },
		poses = { { 0, { rx = -26, ty = -14, ra = -40, rs = 30, wx = 40, hx = 22, hy = 20 } }, { 0.58, { rx = -28, ty = -16, ra = -44, rs = 32, wx = 40, hx = 22, hy = 24 } }, { 0.68, { rx = -20, la = 120, ls = 20, ra = 30, rs = 60, ll = -30, rl = 60, hx = 20, wx = 50 } }, { 0.82, { rx = -12, la = 150, ls = 50, ra = 60, rs = 96, ll = -8, rl = 16, lo = 10, ro = 14, hx = 24, hy = 10, wx = 70 } }, { 0.96, { rx = -10, la = 90, ls = 50, ra = 20, rs = 70, ll = 80, rl = 56, lo = 8, ro = 8, hx = 0, wx = 60 } }, { 1.04, CROUCH }, { 1.2, like(LOW, { rx = -26 }) } },
		run = { 0, 0.62, 6.4 },
		foes = { judicator = { at = { { 0, V(-2, 0, -44) } }, turn = { { 0, pi } }, lit = 1, face = true, keys = function(a: any): any
			return { { 0, a.pose("turn_beam", 1) }, { 0.1, a.pose("turn_beam", 2) }, { 0.6, a.pose("turn_beam", 3) }, { 0.66, a.pose("turn_beam", 1, { Body = { 0, -24, 0 } }) }, { 0.9, a.pose("turn_beam", 2, { Body = { 0, 20, 0 } }) }, { 1.2, a.pose("turn_beam", 3) } }
		end } },
		fx = function(w: number, u: number, S: any)
			local from = S.foe("judicator"):point("Palm")
			-- three of them, each a step nearer to his heels
			for i, t0 in { 0.06, 0.2, 0.34, 0.48 } do
				local a = V(-39 + 46 * t0 - 5, 0, -5 + 3 * (i % 3))
				local b = a + V(4.5, 0, 15)
				local k = F.span(t0, t0 + 0.13, w)
				S.beam(i, w - t0, 0.16, from, a:Lerp(b, k), 0.5)
				S.scorch(w - t0, a, b, k, t0)
			end
			-- the last one comes along the floor, as long as the place is wide
			if w > 0.6 and w < 1.0 then
				local x = 30 - 82 * (w - 0.52)
				local a, b = V(x + 10, 3.1, -44), V(x, 2.6, 40)
				S.beam(5, w - 0.6, 0.4, from, b, 0.7)
				S.glare(a:Lerp(b, 0.55), 1.2 * F.bump(0.6, 0.66, 0.9, 1.0, w))
			end
			S.ghost(w, 0.04, 0.6)
			S.rush(w, 0, 1.2, V(1, 0, 0))
			S.scrape(w, 1.03, 1.18)
		end },
	-- ═══ through it ═══ he is there, and then he is here; it finds out a moment later
	{ id = "through", len = 1.75, sun = V(-0.35, 0.42, -0.84), key = 1.0, rim = 1.4,
		warp = { { 0, 0 }, { 0.36, 0.36 }, { 1.0, 0.72 }, { 1.05, 0.77 }, { 1.75, 1.3 } },
		cam = { at = { { 0, V(1.5, 2.4, 13.5) }, { 0.36, V(1.3, 2.3, 13) }, { 1.0, V(0.7, 2.2, 12) }, { 1.75, V(-0.2, 2.1, 11.6) } }, to = { { 0, V(-1, 7, -12) }, { 0.36, V(-0.4, 6, -10) }, { 1.0, V(-0.9, 6.0, -10) }, { 1.75, V(-1.2, 6.6, -10) } }, fov = { { 0, 58 }, { 0.36, 64 }, { 1.0, 58 }, { 1.75, 60 } }, lean = { { 0, 0.02 }, { 0.36, -0.06 }, { 1.75, 0 } } },
		shakes = { { 0.3, 0.9, 0.12 }, { 1.05, 1.3, 0.25 } },
		pos = { { 0, V(3.4, 2.3, -70) }, { 0.24, V(3.4, 2.1, -69) }, { 0.3, V(3.5, 2.1, -1), V(0, 0, 90) }, { 0.38, V(3.6, 2.05, 2.4), V(0, 0, 14) }, { 0.72, V(3.6, 2.05, 3.2), V(0, 0, 0.6) }, { 1.0, V(3.6, 2.1, 3.3) }, { 1.3, V(3.6, 2.9, 3.3) } },
		yaw = { { 0, pi }, { 1.3, pi } },
		poses = { { 0, LOW }, { 0.24, like(LOW, { rx = -34, ll = 56, rl = -56 }) }, { 0.3, like(LUNGE, { rs = 60, ra = 60 }) }, { 0.36, LUNGE }, { 0.72, like(LUNGE, { rx = -26, hx = 20 }) }, { 0.8, like(LUNGE, { rx = -24, ra = 10, rs = 70 }) }, { 1.0, { rx = -12, ty = -24, ll = 34, rl = -34, lo = 6, ro = 8, la = 8, ls = 14, ra = -14, rs = 34, wx = 40, hx = 10, hy = 14 } }, { 1.3, { rx = -2, ty = -10, ll = 12, rl = -14, lo = 5, ro = 6, la = 4, ls = 10, ra = 2, rs = 20, wx = 24, hx = -4, hy = 10 } } },
		foes = { judicator = { at = { { 0, V(-3.4, 0, -13) }, { 0.77, V(-3.4, 0, -13) }, { 1.3, V(-4.6, 0, -15) } }, turn = { { 0, 0.15 }, { 0.3, 0 }, { 1.3, -0.3 } }, lit = 1, out = { 0.74, 0.8 }, look = false, keys = function(a: any): any
			return { { 0, a.pose("cage", 2) }, { 0.28, a.pose("cage", 2) }, { 0.33, a.pose("stagger", 1, { look = 0 }) }, { 0.4, a.pose("press", 1, { look = 0, B = { 0.7, 0.3, 0.4 }, Head = { 10, 0, 0 } }) }, { 0.76, a.pose("press", 1, { look = 0, B = { 0.72, 0.26, 0.4 }, Head = { 12, 0, 0 } }) },
				{ 0.86, a.pose("fall", 1, { crumble = 0.16, look = 0, Body = { 14, 0, 6, 0, -1, -1 } }) }, { 1.3, a.pose("fall", 2, { crumble = 0.9, look = 0 }) } }
		end } },
		hits = { { 0.34, V(3.4, 0, -4), 5, { chips = 7, arms = 3, quiet = true } }, { 0.84, V(-3.8, 0, -13.6), 13, { chips = 26 } } },
		flash = { { 0.29, 0.5 }, { 0.77, 1.0 } },
		fx = function(w: number, u: number, S: any)
			-- the way he went: one line, as straight as a ruler, that stays a moment
			local k = w - 0.27
			if k > 0 and k < 0.5 then
				S.line(V(3.3, 3.2, -66 * (1 - E.out3(k / 0.05))), V(3.5, 3.0, 1), 0.34 * (1 - k / 0.5) ^ 2 + 0.03, if k < 0.06 then 0 else 0.25 + 0.75 * k / 0.5)
				S.line(V(2.4, 4.4, -60), V(3.0, 3.8, -2), 0.12 * (1 - k / 0.5), 0.4 + 0.6 * k / 0.5, S.VIOLET)
			end
			S.ghost(w, 0.29, 0.4)
			S.scrape(w, 0.3, 0.44)
			-- three cuts that were there all along
			local C = V(-2.2, 8.4, -9.4)
			for i, q in { { 0.0, 0.5, 0.4 }, { 0.035, -0.75, -0.8 }, { 0.07, 1.25, 1.4 } } do
				local c = w - 0.69 - q[1]
				if c > 0 and c < 0.4 then
					local d = V(cos(q[2]), sin(q[2]), 0)
					local m = C + V(0, q[3], 0)
					local L = 12 * E.out5(c / 0.05)
					S.line(m - d * L, m + d * L, 0.42 * (1 - c / 0.4) ^ 1.5 + 0.03, E.into(c / 0.4))
				end
			end
			S.star(w - 0.77, 2, C, V(0, 0.2, 1), 2.1)
			S.shock(w - 0.77, CF(C) * A(pi / 2, 0, 0), 20)
			S.stone(w - 0.77, C, V(0, 8, 12), 34, 1.3, 3)
			S.plates(w - 0.77, C, V(0, 12, 10), 16, 3)
			S.sparks(u, 1.05, C, 40, 2)
			S.sparks(u, 0.3, V(3.5, 1, 1), 12, 3)
		end },
	-- ═══ the shadow ═══ it opens behind him, and he doesn't look round
	{ id = "shadow", len = 0.95, sun = V(0.5, 0.45, -0.75), key = 0.9, rim = 1.2,
		warp = { { 0, 0 }, { 0.62, 0.62 }, { 0.7, 0.7 }, { 0.8, 0.704 }, { 0.95, 0.8 } },
		cam = { at = { { 0, V(-3.6, 3.0, 15.5) }, { 0.66, V(-3.0, 2.5, 13.8) }, { 0.95, V(-3.0, 2.4, 13.2) } }, to = { { 0, V(0.6, 4.2, 5) }, { 0.4, V(0.9, 5.2, 4) }, { 0.66, V(0.8, 5.1, 4) }, { 0.95, V(0.8, 4.8, 4) } }, fov = { { 0, 46 }, { 0.66, 56 }, { 0.95, 54 } }, lean = { { 0, 0 }, { 0.66, -0.06 }, { 0.95, -0.02 } } },
		shakes = { { 0.7, 1.1, 0.16 } },
		pos = { { 0, V(0, 2.95, 6) }, { 0.62, V(0, 2.9, 6) }, { 0.72, V(0, 2.35, 6.3) }, { 0.8, V(0, 2.35, 6.4) } }, yaw = { { 0, pi + 0.1 }, { 0.8, pi + 0.16 } },
		poses = { { 0, { rx = -2, ty = -10, ll = 12, rl = -14, lo = 5, ro = 6, la = 4, ls = 10, ra = 2, rs = 20, wx = 24, hx = -4, hy = 10 } }, { 0.34, { rx = -3, ty = -12, ll = 12, rl = -14, lo = 5, ro = 6, la = 6, ls = 12, ra = 0, rs = 22, wx = 26, hx = -2, hy = -14 } }, { 0.54, { rx = -4, ty = -10, ll = 20, rl = -20, lo = 6, ro = 8, la = 20, ls = 22, ra = 60, rs = 40, wx = 20, hx = -2, hy = -30 } },
			{ 0.66, { rx = -16, ty = 12, ll = 40, rl = -34, lo = 8, ro = 10, la = 30, ls = 40, ra = 196, rs = -14, rc = 12, wx = -8, wz = 84, hx = -8, hy = -26 } }, { 0.72, { rx = -24, ty = 14, ll = 50, rl = -40, lo = 9, ro = 11, la = 34, ls = 46, ra = 190, rs = -14, rc = 12, wx = -8, wz = 84, hx = -14, hy = -26 } }, { 0.8, { rx = -24, ty = 14, ll = 50, rl = -40, lo = 9, ro = 11, la = 34, ls = 46, ra = 190, rs = -14, rc = 12, wx = -8, wz = 84, hx = -14, hy = -26 } } },
		foes = { hollow = { at = { { 0, V(1.6, 0, -3.4) }, { 0.5, V(1.6, 0, -3.2) }, { 0.7, V(1.2, 0, -1.6) }, { 0.8, V(1.2, 0, -1.6) } }, turn = { { 0, pi } }, lit = 1, keys = function(a: any): any
			return { { 0, a.pose("sink", 2) }, { 0.16, a.pose("sink", 2) }, { 0.44, a.pose("cross_cut", 1, { B = { 0.5, 0.86, 0.0, 14 }, G = { 110, -10, -10 }, Body = { 4, 0, 0, 0, -0.6, -0.6 } }) }, { 0.6, a.pose("cross_cut", 1, { B = { 0.44, 0.94, -0.1, 14 }, G = { 120, -10, -10 }, Body = { 8, 0, 0, 0, 0.2, -0.8 } }) },
				{ 0.7, a.pose("cross_cut", 2, { B = { 0.0, 0.16, 0.92 }, G = { 24, 10, -10 }, Body = { -18, 0, 0, 0, -3.0, 2.0 } }) }, { 0.8, a.pose("cross_cut", 2, { B = { 0.0, 0.14, 0.9 }, G = { 22, 10, -10 }, Body = { -19, 0, 0, 0, -3.2, 2.0 } }) } }
		end } },
		hits = { { 0.7, V(0, 0, 6), 6, { chips = 12, arms = 6, dust = 0.5 } } },
		flash = { { 0.7, 0.7 } },
		fx = function(w: number, u: number, S: any)
			S.pool(w, 0, 0.55, V(1.4, 0, -2.4), 9)
			local at = S.hunter.grip:Lerp(CF(S.hunter.tip), 0.55).Position
			S.star(w - 0.7, 3, at, V(0, 0.3, 1), 1.2)
			S.shock(w - 0.7, CF(at) * A(pi / 2, 0, 0), 9)
			S.sparks(u, 0.7, at, 40, 1)
			S.glare(at, 2.2 * F.hit(w - 0.7, 0.05))
		end },
	-- ═══ blade to blade ═══ faster than it can be counted
	{ id = "blades", len = 1.2, sun = V(-0.8, 0.45, -0.3), key = 0.9, rim = 1.2,
		warp = { { 0, 0 }, { 0.14, 0.14 }, { 0.17, 0.142 }, { 0.34, 0.31 }, { 0.37, 0.312 }, { 0.52, 0.46 }, { 0.55, 0.462 }, { 0.8, 0.7 }, { 0.86, 0.705 }, { 1.2, 0.98 } },
		cam = { at = { { 0, V(14, 2.6, 4) }, { 0.5, V(12, 3.0, 1.5) }, { 0.86, V(11, 2.2, 3) }, { 1.2, V(10.6, 2.2, 4.2) } }, to = { { 0, V(0, 4.8, 0.5) }, { 0.5, V(0, 5.2, 0.4) }, { 0.86, V(0, 3.6, 1) }, { 1.2, V(0, 4.2, 1.2) } }, fov = { { 0, 56 }, { 0.5, 54 }, { 0.86, 52 }, { 1.2, 54 } }, lean = { { 0, 0.05 }, { 0.3, -0.06 }, { 0.5, 0.06 }, { 0.86, -0.05 }, { 1.2, 0.02 } } },
		shakes = { { 0.14, 0.6, 0.07 }, { 0.34, 0.7, 0.07 }, { 0.52, 0.8, 0.07 }, { 0.8, 1.3, 0.16 } },
		pos = { { 0, V(0, 2.6, 4.6) }, { 0.14, V(0, 2.6, 5.0) }, { 0.3, V(0, 2.5, 5.0) }, { 0.36, V(0, 2.5, 5.6) }, { 0.46, V(0, 2.5, 5.4) }, { 0.54, V(0, 2.5, 5.9) }, { 0.66, V(-0.8, 2.4, 5.2) }, { 0.72, V(-1.2, 2.2, 4.6) }, { 0.98, V(-1.0, 2.0, 3.6) } },
		yaw = { { 0, 0.3 }, { 0.14, 0 }, { 0.3, -0.25 }, { 0.46, 0.2 }, { 0.6, 0.1 }, { 0.72, -0.35 }, { 0.98, -0.1 } },
		poses = { { 0, { rx = -6, ty = 40, ll = 30, rl = -30, lo = 6, ro = 8, la = 30, ls = 20, ra = 70, rs = 50, wx = 30, hx = 10, hy = -30 } }, { 0.13, { rx = 4, ty = 26, ll = 34, rl = -30, lo = 6, ro = 8, la = 50, ls = 14, ra = 128, rc = 26, wx = 6, wz = 70, hx = 18, hy = -14 } }, { 0.2, { rx = 6, ty = 20, ll = 36, rl = -28, lo = 6, ro = 8, la = 46, ls = 20, ra = 132, rc = 20, wx = 6, wz = 70, hx = 18, hy = -10 } },
			{ 0.3, { rx = -6, ty = -46, ll = 30, rl = -36, lo = 7, ro = 9, la = 40, ls = 30, ra = 78, rs = 44, wx = 4, wz = 20, hx = 14, hy = 34 } }, { 0.38, { rx = 2, ty = -36, ll = 34, rl = -34, lo = 7, ro = 9, la = 40, ls = 36, ra = 84, rs = 52, wx = 2, wz = 20, hx = 14, hy = 28 } },
			{ 0.46, { rx = -8, ty = 36, ll = 36, rl = -30, lo = 7, ro = 9, la = 60, ls = 10, ra = 96, rc = 44, wx = 0, wz = -20, hx = 12, hy = -24 } }, { 0.55, { rx = 2, ty = 30, ll = 38, rl = -28, lo = 7, ro = 9, la = 60, ls = 14, ra = 100, rc = 38, wx = 0, wz = -20, hx = 12, hy = -20 } },
			{ 0.66, { rx = -2, ty = -20, ll = 30, rl = -26, lo = 7, ro = 9, la = 110, lc = -10, ra = 130, rc = -6, wx = 20, hx = 12, hy = 10 } }, { 0.71, { rx = -24, rz = 10, ty = 34, ll = 44, rl = -38, lo = 9, ro = 12, la = 40, ls = 22, ra = 44, rc = -30, wx = 50, hx = 10, hy = -26 } }, { 0.98, { rx = -28, rz = 8, ty = 24, ll = 52, rl = -44, lo = 8, ro = 10, la = 40, ls = 26, ra = 10, rs = 20, wx = 50, hx = 24, hy = -18 } } },
		foes = { hollow = { at = { { 0, V(0, 0, -4) }, { 0.14, V(0, 0, -2.4) }, { 0.34, V(0, 0, -1.8) }, { 0.52, V(0, 0, -1.4) }, { 0.64, V(0, 0.4, -2.2) }, { 0.7, V(0, 0, -2.0) }, { 0.98, V(0, 0, -2.0) } }, turn = { { 0, pi } }, lit = 1, keys = function(a: any): any
			local top = { B = { 0.5, 0.86, 0, 14 }, G = { 110, -10, -10 } }
			return { { 0, a.pose("cross_cut", 1, top) },
				{ 0.13, a.pose("cross_cut", 2, { R = { -0.1, 0.0, 0.9 }, GR = { 20, 30, -50 }, L = { 0.7, 0.5, -0.2 }, GL = { 70, -40, 40 } }) }, { 0.2, a.pose("cross_cut", 2, { R = { -0.1, 0.1, 0.86 }, GR = { 30, 20, -50 }, L = { 0.8, 0.4, -0.3 }, GL = { 70, -60, 60 }, Chest = { -10, -20, 0 } }) },
				{ 0.305, a.pose("cross_cut", 2, { L = { 0.0, -0.06, 0.92 }, GL = { 4, -10, 80 }, R = { 0.8, 0.3, -0.4 }, GR = { 60, -80, -60 }, Chest = { -14, -26, 0 } }) }, { 0.38, a.pose("cross_cut", 2, { L = { 0.1, 0, 0.86 }, GL = { 8, 0, 80 }, R = { 0.8, 0.4, -0.4 }, GR = { 60, -80, -60 }, Chest = { -12, 20, 0 } }) },
				{ 0.455, a.pose("cross_cut", 2, { R = { 0.0, -0.1, 0.92 }, GR = { 2, 10, -84 }, L = { 0.8, 0.4, -0.3 }, GL = { 70, 60, 60 }, Chest = { -14, 26, 0 } }) }, { 0.54, a.pose("cross_cut", 2, { R = { 0.1, 0, 0.86 }, GR = { 6, 0, -80 }, L = { 0.8, 0.5, -0.3 }, GL = { 70, 60, 60 } }) },
				{ 0.64, a.pose("cross_cut", 1, { B = { 0.3, 0.96, 0.0, 14 }, G = { 116, 0, 0 }, Body = { 8, 0, 0, 0, 1.0, -0.6 } }) },
				{ 0.7, a.pose("cross_cut", 2, { Body = { -36, 0, 0, 0, -5.4, 2.6 }, Torso = { -24, 0, 0 }, R = { 0.05, -0.56, 0.8 }, L = { 0.2, -0.5, 0.78 }, G = { -30, 6, -10 }, deep = 2.4, FootR = { 1.2, 0, -4.4, -24, -10 }, FootL = { 1.2, 0, 3.4, 0, -6 } }) },
				{ 0.98, a.pose("cross_cut", 2, { Body = { -38, 4, 4, 0, -5.8, 2.6 }, Torso = { -24, 0, 0 }, R = { 0.05, -0.56, 0.8 }, L = { 0.2, -0.5, 0.78 }, G = { -30, 6, -10 }, deep = 2.4, FootR = { 1.2, 0, -4.4, -24, -10 }, FootL = { 1.2, 0, 3.4, 0, -6 } }) } }
		end } },
		hits = { { 0.7, V(0.4, 0, 3.4), 7, { chips = 18, arms = 7, dust = 0.4 } } },
		flash = { { 0.14, 0.3 }, { 0.31, 0.3 }, { 0.46, 0.35 }, { 0.7, 0.5 } },
		fx = function(w: number, u: number, S: any)
			local at = S.hunter.grip:Lerp(CF(S.hunter.tip), 0.62).Position
			for i, q in { { 0.14, 0.14, 0.8 }, { 0.31, 0.34, 0.9 }, { 0.46, 0.52, 1.0 } } do
				S.star(w - q[1], 10 + i, at, V(1, 0.3, 0.4 * hs(i, 3)), q[3])
				S.sparks(u, q[2], at, 26, i)
				S.shock(w - q[1], CF(at) * A(0, 0, pi / 2) * A(0.3 * hs(i, 4), 0, 0), 5)
				S.glare(at, 1.6 * F.hit(w - q[1], 0.04))
			end
			S.trail(w, 0.02, 0.14)
			S.trail(w, 0.2, 0.31)
			S.trail(w, 0.38, 0.47)
			S.trail(w, 0.62, 0.74)
			S.sparks(u, 0.8, V(0.4, 1, 3), 30, 3)
		end },
	-- ═══ over it ═══ up its own blades, over its head, and down through the mask
	{ id = "over", len = 1.15, sun = V(-0.3, 0.5, -0.8), key = 0.7, rim = 1.3,
		warp = { { 0, 0 }, { 0.3, 0.3 }, { 0.72, 0.52 }, { 0.78, 0.57 }, { 0.88, 0.574 }, { 1.15, 0.84 } },
		cam = { at = { { 0, V(10, 1.6, 9) }, { 0.72, V(8.6, 1.8, 9.6) }, { 1.15, V(8.2, 2.0, 10.4) } }, to = { { 0, V(0, 4, 1) }, { 0.3, V(0, 8, -1) }, { 0.72, V(0, 11.4, -3) }, { 0.88, V(0, 7.4, -4) }, { 1.15, V(0, 5, -4) } }, fov = { { 0, 58 }, { 0.72, 60 }, { 1.15, 60 } }, lean = { { 0, -0.04 }, { 0.72, 0.08 }, { 1.15, 0 } } },
		shakes = { { 0.78, 1.5, 0.2 } },
		pos = { { 0, V(-0.6, 2.4, 5), V(0, 10, -18) }, { 0.1, V(-0.4, 4.6, 3.2), V(0, 26, -18) }, { 0.22, V(-0.2, 8.0, 1.2), V(0, 34, -18) }, { 0.38, V(0, 14.2, -1.8), V(0, 20, -12) }, { 0.5, V(0, 15.4, -3.2), V(0, -4, -10) }, { 0.57, V(0, 11.6, -4.6), V(0, -80, -10) }, { 0.64, V(0, 5, -6.4), V(0, -90, -14) }, { 0.7, V(0, 1.8, -8) }, { 0.84, V(0, 1.75, -8.6) } },
		yaw = { { 0, 0 }, { 0.84, 0 } },
		flip = { { 0.24, 0 }, { 0.38, -0.4, -4 }, { 0.53, -1 }, { 0.84, -1 } },
		poses = { { 0, LEAP }, { 0.1, LEAP2 }, { 0.2, LEAP }, { 0.34, { rx = -10, la = 70, ls = 40, ra = 80, rs = 50, ll = 84, rl = 70, lo = 7, ro = 7, hx = -10, wx = 50 } }, { 0.49, OVER }, { 0.575, { rx = -26, ty = 0, la = 80, lc = -12, ra = 92, rc = -8, ll = 30, rl = -20, lo = 6, ro = 6, hx = 0, wx = 60 } }, { 0.7, like(CROUCH, { ra = 34, la = 40, rs = 10 }) }, { 0.84, like(CROUCH, { ra = 30, la = 30, rs = 30 }) } },
		foes = { hollow = { at = { { 0, V(0, 0, -3) }, { 0.84, V(0, 0, -3) } }, turn = { { 0, pi } }, lit = 1, out = { 0.58, 0.74 }, keys = function(a: any): any
			local stuck = a.pose("cross_cut", 2, { Body = { -34, 4, 4, 0, -5.2, 2.6 }, Torso = { -20, 0, 0 }, R = { 0.05, -0.56, 0.8 }, L = { 0.2, -0.5, 0.78 }, G = { -30, 6, -10 }, deep = 2.4, FootR = { 1.2, 0, -4.4, -24, -10 }, FootL = { 1.2, 0, 3.4, 0, -6 } })
			return { { 0, stuck }, { 0.3, like(stuck, { Head = { 50, 0, 0 } }) }, { 0.57, like(stuck, { Head = { 66, 0, 0 } }) }, { 0.66, a.pose("fall", 1, { crumble = 0.1, look = 0 }) }, { 0.84, a.pose("fall", 2, { crumble = 0.55, look = 0 }) } }
		end } },
		hits = { { 0.6, V(0, 0, -4), 11, { chips = 24, arms = 7 } } },
		flash = { { 0.57, 1.0 } },
		fx = function(w: number, u: number, S: any)
			local at = V(0, 8.6, -2.6)
			S.trail(w, 0.51, 0.68)
			S.arc(w - 0.55, CF(0, 8.4, -4) * A(0, pi / 2, 0) * A(0, 0, -0.5), 8, 0.32, 2)
			S.star(w - 0.57, 20, at, V(0.6, 0.3, 1), 1.6)
			S.stone(w - 0.574, at, V(6, 10, 14), 26, 1.1, 5)
			S.plates(w - 0.574, at, V(8, 14, 12), 12, 5)
			S.shock(w - 0.574, CF(at) * A(pi / 2, 0, 0.4), 12)
			S.ghost(w, 0.06, 0.5)
			S.sparks(u, 0.78, at, 36, 1)
		end },
	-- ═══ the columns ═══ the floor stands up under him, and he runs up it
	{ id = "columns", len = 1.5, near = true, sun = V(0.55, 0.5, -0.66), key = 0.7, rim = 1.1, fillOn = 1.3,
		cam = { at = { { 0, V(12, 0.5, 8) }, { 0.45, V(12, -4, 4) }, { 0.95, V(11, -2, -6) }, { 1.5, V(7, -5, -10) } }, to = { { 0, V(-2, 3, -4) }, { 0.45, V(-1, 1.4, -3) }, { 0.95, V(-0.5, 0.6, -1) }, { 1.5, V(0, 1.6, 3) } }, fov = { { 0, 62 }, { 0.5, 66 }, { 1.0, 64 }, { 1.5, 60 } }, lean = { { 0, 0.04 }, { 0.5, -0.08 }, { 1.0, 0.1 }, { 1.5, 0 } } },
		shakes = { { 0.1, 0.9, 0.16 }, { 0.38, 0.8, 0.16 }, { 0.7, 0.8, 0.16 }, { 1.0, 0.8, 0.16 } },
		pos = { { 0, V(-2, 2.7, 6), V(0, 2, -34) }, { 0.14, V(-2.6, 4.4, 1.2), V(-2, 34, -26) }, { 0.3, V(-3, 14.4, -4), V(0, 54, -28) }, { 0.44, V(-1, 20, -8.4), V(18, 20, -34) }, { 0.6, V(3, 19, -14.6), V(16, -6, -34) }, { 0.66, V(3.6, 18.9, -16), V(6, 20, -30) }, { 0.8, V(1.4, 24.8, -20.6), V(-20, 26, -34) }, { 0.95, V(-2.8, 25.4, -26.4), V(-16, -6, -36) }, { 1.01, V(-3.2, 25.3, -28), V(0, 22, -32) }, { 1.2, V(-1.6, 32, -34), V(6, 26, -34) }, { 1.5, V(0, 35.6, -44), V(4, 4, -32) } },
		yaw = { { 0, 0 }, { 0.44, -0.35 }, { 0.8, 0.35 }, { 1.2, -0.1 }, { 1.5, 0 } },
		cart = { { 0.68, 0 }, { 0.8, 0.5, 7 }, { 0.94, 1 }, { 1.5, 1 } },
		poses = { { 0, { rx = -24, ra = -40, rs = 30, wx = 40, hx = 20 } }, { 0.14, like(CROUCH, { ra = -30 }) }, { 0.3, like(CROUCH, { ra = -36, rx = -20, hx = 20 }) }, { 0.44, LEAP }, { 0.62, LEAP2 }, { 0.7, CROUCH }, { 0.82, { rx = 0, la = 70, ls = 90, ra = 60, rs = 96, ll = 20, rl = -20, lo = 20, ro = 20, wx = 70 } }, { 0.97, CROUCH }, { 1.14, LEAP }, { 1.5, like(OVER, { ty = -34, ra = 150, rs = 40, la = 120, ls = 10 }) } },
		run = { 0, 0.12, 5 },
		foes = { architect = { at = { { 0, V(0, 0, -66) } }, turn = { { 0, pi } }, lit = 1, keys = function(a: any): any
			return { { 0, a.pose("build", 1) }, { 0.1, a.pose("build", 2) }, { 0.3, a.pose("build", 1) }, { 0.4, a.pose("build", 2) }, { 0.62, a.pose("build", 1) }, { 0.72, a.pose("build", 2) }, { 1.0, a.pose("build", 3) }, { 1.5, a.pose("drop_block", 1) } }
		end } },
		hits = { { 0.1, V(-3, 0, -5), 9, { chips = 16, arms = 6 } }, { 0.36, V(3.6, 0, -16), 9, { chips = 16, arms = 6 } }, { 0.68, V(-3.2, 0, -28), 9, { chips = 16, arms = 6 } } },
		fx = function(w: number, _: number, S: any)
			-- where, when, how high, how wide, a lean
			for i, q in {
				{ V(-3, 0, -4.6), 0.08, 11.4, 7.4, 0, 0 }, { V(3.6, 0, -16), 0.34, 16, 7.4, 0, 0 }, { V(-3.2, 0, -28), 0.66, 22.4, 7.4, 0, 0 },
				{ V(-15, 0, -8), 0.2, 9, 6, 0.1, -0.1 }, { V(15, 0, -24), 0.46, 13, 6.6, -0.08, 0.12 }, { V(-17, 0, -33), 0.78, 24, 7, 0.06, -0.1 }, { V(13, 0, -41), 0.94, 20, 6, -0.1, 0.1 }, { V(-9, 0, -49), 1.06, 28, 7, 0, -0.06 }, { V(21, 0, -6), 0.14, 6, 6, -0.1, 0.1 },
			} do
				S.column(w - q[2], CF(q[1]) * A(q[5], i * 0.7, q[6]), q[4], q[3], i)
			end
			S.ghost(w, 0.3, 0.62)
			S.ghost(w, 0.7, 0.96)
		end },
	-- ═══ the block ═══ seen from behind it: nothing but stone; a line; and he comes through
	{ id = "block", len = 1.65, sun = V(0.12, 0.42, 0.9), key = 0.8, rim = 1.5, fill = { V(-16, 48, -76), 3.2, 60 },
		warp = { { 0, 0 }, { 0.42, 0.42 }, { 0.5, 0.45 }, { 0.58, 0.455 }, { 0.68, 0.5 }, { 1.4, 0.74 }, { 1.65, 0.95 } },
		cam = { at = { { 0, V(2.4, 27, -76) }, { 0.5, V(1.8, 26, -73) }, { 1.4, V(0.6, 26.4, -70) }, { 1.65, V(0.2, 27, -69) } }, to = { { 0, V(0, 34, -52) }, { 0.5, V(0, 32.5, -50) }, { 1.65, V(0, 31, -50) } }, fov = { { 0, 66 }, { 0.5, 60 }, { 1.4, 62 }, { 1.65, 70 } }, lean = { { 0, 0.03 }, { 0.5, 0 }, { 1.4, -0.05 }, { 1.65, -0.08 } } },
		shakes = { { 0.46, 1.4, 0.2 }, { 1.5, 0.4, 0.15 } },
		pos = { { 0, V(0, 32, -32), V(0, 6, -20) }, { 0.4, V(0, 34, -42), V(0, 2, -34) }, { 0.5, V(0, 33.4, -46), V(0, -6, -44) }, { 0.74, V(0, 31.0, -56.4), V(0, -10, -42) }, { 0.95, V(-1.6, 28.4, -66), V(-10, -12, -46) } },
		yaw = { { 0, 0 }, { 0.95, 0 } },
		poses = { { 0, LEAP }, { 0.3, OVER }, { 0.4, like(OVER, { rx = 28 }) }, { 0.47, { rx = -24, la = 84, lc = -10, ra = 96, rc = -8, ll = 30, rl = -24, lo = 6, ro = 6, hx = 14, wx = 50 } }, { 0.56, { rx = -34, ty = -10, la = 30, lc = -6, ra = 34, rs = 6, ll = 46, rl = -40, lo = 7, ro = 8, hx = 26, wx = 50 } }, { 0.74, { rx = -36, ty = -34, la = 62, ls = 24, ra = -20, rs = 60, ll = 60, rl = -46, lo = 7, ro = 9, hx = 28, hy = 26, wx = 56 } }, { 0.95, { rx = -30, ty = -44, la = 70, ls = 20, ra = -40, rs = 64, ll = 50, rl = -50, lo = 7, ro = 9, hx = 24, hy = 34, wx = 56 } } },
		flash = { { 0.455, 1.3 } },
		fx = function(w: number, u: number, S: any)
			-- it comes down turning a little; cut, its halves go apart and fall away to both sides
			local c = max(0, w - 0.455)
			local y = 33 + 13 * (1 - E.io(w / 0.42)) - 5 * c
			local open = 15 * (1 - exp(-c * 5)) + 9 * c
			local base = CF(0, y, -50 + 2 * c) * A(0.05 * sin(w * 2), 0.06 * (1 - w), 0)
			S.half(1, base * CF(-open, -22 * c * c, 0) * A(0.25 * c, 0.5 * c, 0.9 * c), V(25, 27, 10))
			S.half(2, base * CF(open, -18 * c * c, 0) * A(-0.2 * c, -0.45 * c, -0.8 * c), V(25, 27, 10))
			-- the line: from the top of it to the bottom, and light behind it
			local k = w - 0.425
			if k > 0 and k < 0.3 then
				local a, b = base * V(1.8, 15, -5.4), base * V(-1.6, -15, -5.4)
				local e = E.out(k / 0.03)
				S.line(a, a:Lerp(b, e), 0.5 * (1 - k / 0.3) ^ 1.4 + 0.04, E.into(k / 0.3))
			end
			-- (what it was made with is still written on it, until it is cut)
			for i = 1, 3 do
				local r, turn = 2.6 + 3.1 * i, i * 0.5 + w * (if i % 2 == 0 then 0.5 else -0.4)
				for e = 0, 5 do
					local a0, a1 = turn + e * pi / 3, turn + (e + 1) * pi / 3
					if w < 0.455 then
						S.line(base * V(cos(a0) * r, sin(a0) * r, -5.3), base * V(cos(a1) * r, sin(a1) * r, -5.3), 0.09, 0.25, if i == 2 then VIOLET else PALE)
					end
				end
			end
			S.star(w - 0.455, 30, V(0, 32, -55), V(0, 0.1, -1), 2)
			S.shock(w - 0.455, CF(0, 32, -49) * A(pi / 2, 0, 0), 26)
			S.stone(w - 0.455, V(0, 33, -52), V(0, 4, -16), 44, 1.5, 7)
			S.arc(w - 0.44, CF(0, 32, -48) * A(0, pi / 2 - 0.5, 0) * A(0, 0, 0.2), 13, 0.4, 3)
			S.trail(w, 0.4, 0.58)
			S.glare(V(0, 34, -44), 3 * F.hit(w - 0.45, 0.1) + 0.8 * F.bump(0.45, 0.5, 0.8, 1, w))
			S.sparks(u, 0.52, V(0, 33, -54), 40, 2)
		end },
	-- ═══ down ═══ everything he has, from up there, into its crown
	{ id = "down", len = 1.1, sun = V(-0.6, 0.5, -0.6), key = 0.6, rim = 1.2,
		warp = { { 0, 0 }, { 0.3, 0.3 }, { 0.42, 0.304 }, { 1.1, 0.9 } },
		cam = { at = { { 0, V(26, 3, -44) }, { 0.3, V(25, 2.6, -43) }, { 1.1, V(27, 4, -40) } }, to = { { 0, V(1, 22, -60) }, { 0.3, V(0, 13, -62) }, { 1.1, V(0, 9, -62) } }, fov = { { 0, 66 }, { 0.3, 60 }, { 1.1, 64 } }, lean = { { 0, 0.05 }, { 0.3, -0.07 }, { 1.1, 0 } } },
		shakes = { { 0.3, 2.2, 0.28 } },
		pos = { { 0, V(0.4, 40, -48), V(0, -40, -22) }, { 0.2, V(0.2, 26, -56), V(0, -96, -40) }, { 0.3, V(0, 16.6, -60.4), V(0, -90, -30) }, { 0.36, V(0, 12, -61.6), V(0, -60, -8) }, { 0.5, V(0, 7.4, -62.2), V(0, -14, 0) }, { 0.9, V(0, 6.6, -62.4) } },
		yaw = { { 0, 0 }, { 0.9, 0 } },
		poses = { { 0, OVER }, { 0.16, like(OVER, { rx = 8, ll = 30, rl = 10 }) }, { 0.28, { rx = -20, la = 88, lc = -20, ra = 88, rc = -16, ll = 60, rl = 10, lo = 6, ro = 6, hx = -10, wx = 150 } }, { 0.5, { rx = -26, la = 66, lc = -20, ra = 66, rc = -16, ll = 84, rl = -10, lo = 8, ro = 8, hx = -16, wx = 130 } }, { 0.9, { rx = -24, la = 60, lc = -20, ra = 60, rc = -16, ll = 84, rl = -10, lo = 8, ro = 8, hx = -6, wx = 130 } } },
		foes = { architect = { at = { { 0, V(0, 0, -63) } }, turn = { { 0, pi } }, lit = 1, out = { 0.34, 0.6 }, keys = function(a: any): any
			return { { 0, a.pose("drop_block", 1, { Head = { 30, 0, 0 } }) }, { 0.28, a.pose("drop_block", 1, { Head = { 40, 0, 0 } }) }, { 0.34, a.pose("fall", 1, { crumble = 0.06, look = 0, Body = { -10, 0, 0, 0, -5, 0 } }) }, { 0.5, a.pose("fall", 2, { crumble = 0.36, look = 0 }) }, { 0.9, a.pose("fall", 2, { crumble = 0.5, look = 0 }) } }
		end } },
		hits = { { 0.32, V(0, 0, -62), 22, { chips = 40, arms = 9, dust = 1.3 } } },
		flash = { { 0.3, 1.2 } },
		fx = function(w: number, u: number, S: any)
			local at = V(0, 13.5, -61.5)
			S.line(V(0.3, 60, -48), at, 0.5 * F.bump(0.04, 0.2, 0.3, 0.6, w) + 0.02, 0.25 + 0.75 * F.span(0.3, 0.6, w) + (if w < 0.06 then 0.75 else 0))
			S.ghost(w, 0.06, 0.3)
			S.star(w - 0.3, 40, at, V(0.9, 0.3, 0.6), 2.4)
			S.shock(w - 0.3, CF(at), 24)
			S.shock(w - 0.34, CF(0, 3, -62), 40)
			S.stone(w - 0.304, V(0, 9, -62), V(4, 22, 6), 46, 1.7, 9)
			S.plates(w - 0.304, at, V(6, 26, 6), 16, 9)
			S.sparks(u, 0.3, at, 50, 1)
			S.glare(at, 4 * F.hit(w - 0.3, 0.08))
			for i, q in { { V(-15, 0, -52), 15, 7, 0.1, -0.1 }, { V(17, 0, -74), 22, 7, -0.06, 0.1 }, { V(-13, 0, -78), 28, 7, 0, -0.06 } } do
				S.column(2 - 1.4 * E.into(F.span(0.36, 0.9, w)), CF(q[1]) * A(q[4], i, q[5] * (1 + 3 * E.into(F.span(0.34, 0.9, w)))), q[3], q[2], i + 20)
			end
		end },
	-- ═══ four of them lie there ═══ he gets up, and what he doesn't see is behind him
	{ id = "stands", len = 1.75, sun = V(-0.4, 0.42, -0.8), key = 1.0, rim = 1.5,
		cam = { at = { { 0, V(-3.4, 1.3, 18) }, { 1.15, V(-2.0, 1.9, 15.4) }, { 1.75, V(-1.5, 1.7, 14.4) } }, to = { { 0, V(0.4, 3.0, 6) }, { 1.0, V(0.5, 4.6, 5) }, { 1.3, V(0.5, 9.6, 0) }, { 1.75, V(0.4, 10.6, 0) } }, fov = { { 0, 50 }, { 1.0, 50 }, { 1.22, 74 }, { 1.75, 77 } }, lean = { { 0, 0.03 }, { 1.1, 0 }, { 1.75, -0.03 } } },
		shakes = { { 1.16, 0.8, 0.16 } },
		pos = { { 0, V(0, 1.75, 6) }, { 0.25, V(0, 1.8, 6) }, { 0.85, V(0, 2.9, 6) }, { 1.75, V(0, 2.95, 6) } }, yaw = { { 0, pi - 0.1 }, { 1.75, pi - 0.06 } },
		poses = { { 0, like(CROUCH, { ra = 30, rs = 30 }) }, { 0.25, like(CROUCH, { ra = 20, rs = 40, hx = -6 }) }, { 0.55, { rx = -10, ty = 20, la = 10, ls = 16, ra = 60, rs = 70, rc = 0, ll = 30, rl = -22, lo = 6, ro = 7, hx = 0, hy = -10, wx = 40 } }, { 0.72, { rx = -4, ty = -18, la = 8, ls = 14, ra = -16, rs = 52, ll = 14, rl = -12, lo = 5, ro = 7, hx = 4, hy = 10, wx = 50 } }, { 1.12, { rx = 0, ty = -10, la = 4, ls = 10, ra = -4, rs = 30, ll = 8, rl = -8, lo = 4, ro = 6, hx = 4, hy = 6, wx = 40 } }, { 1.3, { rx = -2, ty = -8, la = 6, ls = 14, ra = 0, rs = 32, ll = 8, rl = -8, lo = 4, ro = 6, hx = 2, hy = 2, wx = 36 } }, { 1.6, { rx = -4, ty = 4, la = 10, ls = 18, ra = 8, rs = 30, ll = 12, rl = -12, lo = 5, ro = 7, hx = 0, hy = -38, wx = 30 } }, { 1.75, { rx = -6, ty = 14, la = 12, ls = 20, ra = 12, rs = 30, ll = 16, rl = -16, lo = 5, ro = 7, hx = 4, hy = -52, wx = 30 } } },
		heaps = { sentinel = { V(-15, 0, -7), 2.4, 0.7 }, judicator = { V(14, 0, -10), -2.2, 0.86 }, hollow = { V(-27, 0, -24), 1.9, 0.8 }, architect = { V(27, 0, -27), -2.0, 0.74 } },
		sys = { from = 1.14, at = CF(0.6, 0, -19) * A(0, pi, 0), keys = function(a: any): any
			return { { 0, a.pose("idle", nil, { look = 1, Head = { -14, 0, 0 } }) }, { 1.75, a.pose("idle", nil, { look = 1, Head = { -16, 0, 0 } }) } }
		end },
		fx = function(w: number, _: number, S: any)
			S.trail(w, 0.5, 0.74)
			S.settle(w)
			S.slip(w - 1.14, V(0.6, 15, -12))
		end },
	-- ═══ everything he has ═══ it lets him
	{ id = "assault", len = 2.0, sun = V(-0.45, 0.5, -0.74), key = 0.7, rim = 1.2,
		warp = { { 0, 0 }, { 1.0, 1.0 }, { 1.5, 1.3 }, { 2.0, 1.74 } },
		cam = { at = { { 0, V(20, 4, 11) }, { 0.5, V(18, 13, 9) }, { 1.0, V(17, 21, 12) }, { 1.5, V(14, 30, 15) }, { 2.0, V(9, 25, 11) } }, to = { { 0, V(1, 6, -12) }, { 0.3, V(0, 11, -14) }, { 0.6, V(0, 19, -14) }, { 0.86, V(0, 23, -13) }, { 1.16, V(0, 33, -8) }, { 1.5, V(0, 35, -8) }, { 2.0, V(-3, 19, -9) } }, fov = { { 0, 62 }, { 1.0, 62 }, { 1.5, 64 }, { 2.0, 58 } }, lean = { { 0, -0.05 }, { 0.5, 0.05 }, { 1.0, 0.08 }, { 2.0, -0.05 } } },
		shakes = { { 0.2, 0.5, 0.07 }, { 0.36, 0.5, 0.07 }, { 0.52, 0.6, 0.07 }, { 0.68, 0.7, 0.07 }, { 0.84, 0.9, 0.1 } },
		pos = { { 0, V(0, 2.3, 6) }, { 0.12, V(0, 2.1, 5.6) }, { 0.2, V(5.6, 7, -12.4) }, { 0.28, V(6.8, 9, -11.6) }, { 0.36, V(-6.4, 15.6, -12.6) }, { 0.44, V(-7.6, 17, -12) }, { 0.52, V(7, 19.6, -13) }, { 0.6, V(8.2, 21.6, -12.6) }, { 0.68, V(-5.6, 25.6, -12.8) }, { 0.76, V(-6.6, 27, -12) }, { 0.84, V(0.6, 21, -11.6) }, { 0.94, V(0.4, 25, -7), V(-2, 50, 18) }, { 1.16, V(-0.6, 38, -2.6), V(-3, 20, 6) }, { 1.34, V(-1.6, 40.6, -1.6), V(-4, 0, 0) }, { 1.5, V(-2.4, 36, -2.2), V(-4, -66, -6) }, { 1.74, V(-3.3, 17.6, -5), V(0, -90, -10) } },
		yaw = { { 0, 0 }, { 0.2, 0.5 }, { 0.36, -0.6 }, { 0.52, 0.5 }, { 0.68, -0.5 }, { 0.84, 0 }, { 1.74, 0 } },
		flip = { { 0.86, 0 }, { 1.0, 0.4, 4 }, { 1.2, 1 }, { 1.74, 1 } },
		poses = { { 0, LOW }, { 0.13, like(LOW, { rx = -34 }) }, { 0.19, like(LUNGE, { ra = 40, rs = -10, rc = 40, ty = 40 }) }, { 0.24, like(LUNGE, { ra = 60, rs = 110, ty = -40 }) }, { 0.35, like(RISE, { ra = 60 }) }, { 0.4, RISE }, { 0.51, like(LUNGE, { ra = 50, rs = -10, rc = 40, ty = 44 }) }, { 0.56, like(LUNGE, { ra = 70, rs = 110, ty = -46 }) }, { 0.67, like(RISE, { ra = 40 }) }, { 0.72, like(RISE, { ty = 60 }) }, { 0.83, like(HELD, { ra = 40, la = 40 }) }, { 0.88, like(HELD, { rx = -16, ra = 92 }) }, { 1.06, { rx = 10, la = 60, ls = 40, ra = 70, rs = 50, ll = 80, rl = 64, hx = 6, wx = 60 } }, { 1.3, OVER }, { 1.48, like(OVER, { rx = 30, ra = 200, la = 186 }) }, { 1.74, HELD } },
		sys = { from = 0, at = CF(0, 0, -20) * A(0, pi, 0), keys = function(a: any): any
			local take = a.pose("catch", 1, { Chest = { 2, 10, 0 }, Head = { -4, -6, 0 }, R = { 0.0, -0.62, 0.62 }, HR = { 26, 8, 24 }, FR = { 0.5, 0.5, 0.95, 0.5 }, aimR = 0, look = 0.9 })
			local stand = a.pose("idle", nil, { look = 1 })
			return { { 0, stand }, { 1.3, stand }, { 1.66, take }, { 1.74, take } }
		end },
		flash = { { 0.2, 0.25 }, { 0.36, 0.25 }, { 0.52, 0.25 }, { 0.68, 0.3 }, { 0.84, 0.45 } },
		fx = function(w: number, u: number, S: any)
			for i, q in {
				{ 0.2, V(3.6, 8, -15), 0.5 }, { 0.36, V(-4.4, 16.4, -15.4), 2.5 }, { 0.52, V(4.6, 20, -15.6), 0.2 }, { 0.68, V(-3.4, 26, -15.4), 2.2 }, { 0.84, V(0.2, 21, -14.4), 1.2 },
			} do
				S.ward(w - q[1], q[2], if i == 5 then 7 else 4.6, i)
				S.arc(w - q[1] + 0.02, CF(q[2] + V(0, 0, 2)) * A(0, 0, q[3]), if i == 5 then 8 else 6, 0.26, 10 + i)
				S.sparks(u, q[1], q[2] + V(0, 0, 1), 18, i)
				S.glare(q[2] + V(0, 0, 3), 1.6 * F.hit(w - q[1], 0.05))
			end
			S.hop(w, { 0.13, 0.28, 0.44, 0.6, 0.76 }, 0.08)
			S.ghost(w, 0.14, 0.9)
			S.gather(w, 1.08, 1.5)
			S.trail(w, 1.46, 1.74)
		end },
	-- ═══ two fingers ═══ and everything stands still
	{ id = "catch", len = 1.5, still = { 0.08, 1.2 }, sun = V(-0.7, 0.45, -0.2), key = 0.75, rim = 1.2,
		cam = { at = { { 0, V(7.4, 18.9, -1.6) }, { 0.14, V(5.8, 18.7, -4) }, { 1.16, V(3.4, 18.3, -5.4) }, { 1.3, V(6.5, 16.4, -1) }, { 1.5, V(11, 14, 3) } }, to = { { 0, V(-3.8, 18.2, -8.4) }, { 0.14, V(-3.8, 18.1, -7.8) }, { 1.16, V(-3.7, 17.5, -7.2) }, { 1.3, V(-3.2, 17.4, 4) }, { 1.5, V(-2, 15.8, 24) } }, fov = { { 0, 62 }, { 0.14, 52 }, { 1.16, 47 }, { 1.3, 62 }, { 1.5, 74 } }, lean = { { 0, 0.08 }, { 1.16, 0.02 }, { 1.5, -0.08 } } },
		shakes = { { 0, 1.0, 0.05 }, { 1.2, 1.8, 0.2 } },
		pos = { { 0, V(-3.3, 17, -5.2) }, { 1.2, V(-3.3, 17, -5.2) }, { 1.24, V(-3.2, 17.3, -3), V(2, 6, 120) }, { 1.5, V(-2.4, 16.4, 34), V(2, -6, 146) } }, yaw = { { 0, 0 }, { 1.5, 0 } },
		flip = { { 1.22, 0 }, { 1.36, 0.16, 1.9 }, { 1.5, 0.5 } },
		poses = { { 0, HELD }, { 0.04, like(HELD, { rx = -6, ll = 40, rl = -16 }) }, { 0.1, HELD }, { 1.2, HELD }, { 1.26, { rx = 0, la = 96, ls = 30, ra = 110, rs = 34, ll = 82, rl = 74, lo = 8, ro = 9, hx = -40, wx = 40 } }, { 1.5, { rx = 0, la = 84, ls = 58, ra = 70, rs = 62, ll = 58, rl = 36, lo = 14, ro = 12, hx = -14, wx = 50 } } },
		caught = { 0, 1.22 },
		sys = { from = 0, at = CF(0, 0, -20) * A(0, pi, 0), keys = function(a: any): any
			local take = a.pose("catch", 1, { Chest = { 2, 10, 0 }, Head = { -4, -6, 0 }, R = { 0.0, -0.62, 0.62 }, HR = { 26, 8, 24 }, FR = { 0.5, 0.5, 0.95, 0.5 }, aimR = 0, look = 0.9 })
			return { { 0, take }, { 1.04, take }, { 1.15, a.pose("catch", 1, { Chest = { 2, 12, 0 }, Head = { -4, -6, 0 }, R = { 0.06, -0.58, 0.58 }, HR = { 44, 10, 30 }, FR = { 0.62, 0.62, 0.9, 0.5 }, look = 0.9 }) }, { 1.23, a.pose("flick", 3, { Chest = { -1, 18, 0 }, R = { 0.12, -0.34, 0.86 }, HR = { -24, 60, 0 }, aimR = 0, look = 0.6 }) }, { 1.5, a.pose("flick", 4, { R = { 0.14, -0.38, 0.84 }, aimR = 0, look = 0.6 }) } }
		end },
		flash = { { 0, 0.4 }, { 1.2, 1.3 } },
		fx = function(w: number, u: number, S: any)
			local at = S.caughtAt
			S.star(w, 50, at, V(0, 0.2, 1), 0.7)
			S.sparks(u, 0, at, 24, 1)
			S.shock(w, CF(at) * A(pi / 2, 0, 0), 9)
		end },
	-- ═══ he flies ═══ ahead of him as he comes, backwards, with the wave behind him and ruins in his way
	{ id = "flies", len = 1.05, near = true, sun = V(0.3, 0.5, -0.8), key = 0.9, rim = 1.3,
		cam = { at = { { 0, V(20, 0, 10) }, { 0.5, V(19, -1.5, 12) }, { 1.05, V(15, 2.5, 15) } }, to = { { 0, V(0, 0.5, 2) }, { 1.05, V(0, 0, 0) } }, fov = { { 0, 62 }, { 0.3, 54 }, { 1.05, 52 } }, lean = { { 0, 0.14 }, { 0.5, -0.08 }, { 1.05, 0.05 } } },
		shakes = { { 0, 0.9, 0.3 }, { 0.3, 1.5, 0.14 }, { 0.62, 1.7, 0.16 } },
		pos = { { 0, V(-2.4, 17, 0), V(1, 4, 120) }, { 0.3, V(-2, 17.6, 30), V(1, 0, 86) }, { 0.62, V(-1.4, 15.4, 55), V(1, -16, 70) }, { 1.05, V(-1, 3.0, 80), V(0, -40, 54) } }, yaw = { { 0, 0 }, { 1.05, 0.2 } },
		flip = { { 0, 0.05 }, { 0.3, 0.2, 0.9 }, { 0.64, 0.72, 2.2 }, { 1.05, 1.66, 2.2 } },
		poses = { { 0, { rx = 0, la = 96, ls = 40, ra = 110, rs = 44, ll = 78, rl = 66, lo = 10, ro = 10, hx = -30, wx = 40 } }, { 0.3, { rx = -10, la = 130, ls = 50, ra = 140, rs = 52, ll = 70, rl = 84, lo = 12, ro = 10, hx = -40, wx = 50 } }, { 0.4, { rx = 20, la = 20, ls = 90, ra = 40, rs = 96, ll = -10, rl = 30, lo = 16, ro = 14, hx = 20, wx = 60 } }, { 0.7, { la = 110, ls = 40, ra = 60, rs = 66, ll = 66, rl = 24, lo = 12, ro = 14, hx = -20, wx = 50 } }, { 1.05, { la = 110, ls = 36, ra = 60, rs = 58, ll = 66, rl = 30, lo = 10, ro = 12, hx = -20, wx = 50 } } },
		sys = { from = 0, at = CF(0, 0, -20) * A(0, pi, 0), keys = function(a: any): any
			local q = a.pose("flick", 4, { R = { 0.14, -0.38, 0.84 }, aimR = 0, look = 0.6 })
			return { { 0, q }, { 1.05, q } }
		end },
		flash = { { 0.3, 0.35 }, { 0.62, 0.4 } },
		fx = function(w: number, u: number, S: any)
			S.wreck(1, w - 0.3, V(-2, 18, 30), 15)
			S.wreck(2, w - 0.62, V(-1.4, 15, 55), 18)
			S.rush(w, 0, 1.05, V(0, 0, 1))
			S.wave(w + 0.28)
			S.sparks(u, 0.3, V(-2, 17.6, 30), 20, 1)
		end },
	-- ═══ the edge ═══ he hits, he rolls, he drives his weapon into the floor and it holds
	{ id = "edge", len = 1.9, sun = V(0.5, 0.42, -0.75), key = 1.0, rim = 1.4,
		warp = { { 0, 0 }, { 0.62, 0.62 }, { 1.3, 1.06 }, { 1.9, 1.62 } },
		cam = { at = { { 0, V(-8.4, 1.3, 88) }, { 0.3, V(-7.6, 1.3, 95) }, { 0.7, V(-6, 1.4, 101) }, { 1.3, V(-4.6, 1.5, 103) }, { 1.9, V(-3.8, 1.9, 101.6) } }, to = { { 0, V(0, 4, 72) }, { 0.35, V(-0.5, 3, 80) }, { 0.9, V(0, 3.2, 90) }, { 1.9, V(0.3, 4.0, 90) } }, fov = { { 0, 62 }, { 0.6, 60 }, { 1.3, 54 }, { 1.9, 48 } }, lean = { { 0, 0.08 }, { 0.6, -0.05 }, { 1.9, 0 } } },
		shakes = { { 0.06, 1.8, 0.16 }, { 0.3, 1.1, 0.14 }, { 0.56, 0.8, 0.3 } },
		pos = { { 0, V(-1, 3.4, 70), V(0, -40, 54) }, { 0.06, V(-1, 1.5, 73), V(0, 22, 50) }, { 0.18, V(-0.8, 4.0, 78.4), V(0, 0, 42) }, { 0.3, V(-0.6, 1.5, 82.6), V(0, 12, 30) }, { 0.42, V(-0.4, 2.4, 85.4), V(0, 0, 20) }, { 0.54, V(-0.2, 1.8, 87.6), V(0, 0, 14) }, { 0.9, V(0, 1.75, 91), V(0, 0, 5) }, { 1.1, V(0, 1.75, 91.6) }, { 1.62, V(0, 1.85, 91.6) } }, yaw = { { 0, 0.2 }, { 0.5, 0 }, { 1.62, 0 } },
		flip = { { 0, 0.6 }, { 0.06, 0.74, 2.2 }, { 0.3, 1.34, 2.2 }, { 0.52, 2, 0.8 }, { 1.62, 2 } },
		poses = { { 0, { la = 110, ls = 36, ra = 60, rs = 58, ll = 66, rl = 30, lo = 10, ro = 12, hx = -20, wx = 50 } }, { 0.18, { la = 46, ls = 72, ra = 112, rs = 44, ll = 24, rl = 58, lo = 13, ro = 10, hx = 10, wx = 60 } }, { 0.36, { rx = -20, la = 100, ls = 40, ra = 90, rs = 50, ll = 84, rl = 70, lo = 9, ro = 9, hx = -20, wx = 60 } }, { 0.54, { rx = -30, ty = 8, la = 74, lc = -18, ra = 74, rc = -14, ll = 96, rl = -20, lo = 9, ro = 8, hx = 8, wx = 128 } }, { 0.9, { rx = -38, ty = 8, la = 86, lc = -18, ra = 86, rc = -14, ll = 98, rl = -26, lo = 9, ro = 8, hx = 4, wx = 124 } }, { 1.1, { rx = -34, ty = 6, la = 80, lc = -18, ra = 80, rc = -14, ll = 96, rl = -18, lo = 9, ro = 8, hx = -22, wx = 124 } }, { 1.36, { rx = -32, ty = 6, la = 78, lc = -18, ra = 78, rc = -14, ll = 96, rl = -18, lo = 9, ro = 8, hx = 10, wx = 124 } }, { 1.62, { rx = -28, ty = 6, la = 74, lc = -18, ra = 74, rc = -14, ll = 94, rl = -16, lo = 9, ro = 8, hx = 26, wx = 122 } } },
		sys = { from = 0, at = CF(0, 0, -20) * A(0, pi, 0), keys = function(a: any): any
			local q = a.pose("idle", nil, { look = 0.8 })
			return { { 0, q }, { 1.62, q } }
		end },
		hits = { { 0.06, V(-1, 0, 73), 7, { chips = 18, arms = 6, dust = 0.5 } }, { 0.3, V(-0.6, 0, 82.6), 5, { chips = 12, arms = 5, quiet = true, dust = 0.3 } } },
		flash = { { 0.06, 0.4 } },
		fx = function(w: number, u: number, S: any)
			-- (a furrow, from where the point went in to where it held)
			local k = F.span(0.52, 0.95, w)
			if k > 0 then
				local z = S.hunter.tip.Z
				S.furrow(V(0.2, 0, 83.6), V(0.3, 0, z), w, 0.52)
				S.grind(u, V(0.3, 0.3, z), V(0.1, 0.9, -0.5), (1 - F.span(0.8, 1.0, w)) * 1.2)
			end
			S.hurt(w, 0.1, 1.62)
		end },
}

-- (lightning behind them: take, its own second, from, to, how thick, how bright)
local LIGHTNING = {
	{ "under", 0.02, V(-300, 360, -260), V(-240, -60, -300), 2.2, 0.5 }, { "through", 1.06, V(-120, 420, -330), V(-60, -80, -380), 2.4, 0.9 }, { "over", 0.8, V(-180, 420, -300), V(-120, -80, -340), 2.4, 0.7 },
	{ "columns", 0.7, V(-240, 420, -200), V(-300, -80, -260), 2.2, 0.6 }, { "block", 0.5, V(-60, 420, 210), V(-20, -90, 260), 2.6, 1 }, { "block", 0.74, V(90, 420, 240), V(130, -90, 200), 2.4, 0.9 }, { "down", 0.3, V(-260, 420, -120), V(-320, -60, -60), 2.4, 1 },
	{ "stands", 1.14, V(60, 420, -300), V(130, -80, -340), 2.2, 0.6 }, { "assault", 1.5, V(-170, 430, -260), V(-120, -80, -330), 2.4, 0.9 }, { "flies", 0.02, V(-60, 420, -300), V(-130, -80, -260), 2.6, 1 }, { "flies", 0.4, V(190, 420, -240), V(150, -80, -300), 2.4, 0.8 },
}
-- one take after another
function Clash.lay(set: any): any
	local long = 0
	for _, q in set.TAKES do
		q.from = long
		long += q.len
	end
	set.LONG = long
	return set
end
Clash.TAKES = TAKES
Clash.lay(Clash)
function Clash.start(id: string): number
	for _, q in TAKES do
		if q.id == id then
			return Clash.FROM + q.from
		end
	end
	error("no take " .. id)
end
Clash.BOLTS = {}
for i, q in LIGHTNING do
	Clash.BOLTS[i] = { Clash.start(q[1] :: any) + (q[2] :: any), q[3], q[4], q[5], q[6] }
end
-- what is heard, and when: { take, its own second, name }
local HEARD = {
	{ "ready", 0.05, "ready" }, { "charge", 0.0, "charge" }, { "under", 0.3, "swing" }, { "under", 0.5, "slide" }, { "counter", 0.0, "coil" }, { "counter", 0.33, "counter" }, { "counter", 1.14, "fallen1" },
	{ "lines", 0.05, "lines" }, { "lines", 0.68, "over_line" }, { "through", 0.25, "through" }, { "through", 1.0, "burst" }, { "shadow", 0.05, "leap" }, { "shadow", 0.7, "turn" },
	{ "blades", 0.14, "parry1" }, { "blades", 0.34, "parry2" }, { "blades", 0.52, "parry3" }, { "blades", 0.8, "pinned" }, { "over", 0.1, "over" }, { "over", 0.78, "mask" },
	{ "columns", 0.08, "columns" }, { "block", 0.05, "block" }, { "block", 0.5, "split" }, { "down", 0.05, "dive" }, { "down", 0.3, "crater" }, { "stands", 0.2, "hush" }, { "stands", 1.14, "there" },
	{ "assault", 0.12, "strike" }, { "assault", 1.1, "gather" }, { "catch", 0.0, "catch" }, { "catch", 1.2, "flick" }, { "flies", 0.3, "wreck" }, { "flies", 0.62, "wreck2" }, { "edge", 0.06, "tumble" }, { "edge", 0.52, "dig" }, { "edge", 1.4, "breath" },
}
Clash.BEATS = {}
for i, q in HEARD do
	Clash.BEATS[i] = { Clash.start(q[1]) + q[2], q[3] }
end

-- ═════════════════════════════════════════════════════════════════════════════════════════════════════════════
function Clash.new(X: any, other: any?): any
	local kit, pile, low = X.kit, X.pile, X.low
	ClashForms.shapes(kit.Shapes)
	local set: any = other or Clash
	local Q: any = { from = set.FROM, to = set.FROM + set.LONG, cuts = if other then {} else { set.FROM } }
	local function some(n: number): number
		return if other then 1 else n -- (what only the first fight needs)
	end
	local cast, void, signs = X.cast, X.void, X.signs
	local WHITE, PALE, VIOLET = X.WHITE, X.PALE, rgb(150, 122, 255)
	local many = if low then 0.5 else 1

	-- ── what it is made of ──
	local bows = pile({ mesh = "clashBow", n = 6, mat = "Neon", color = WHITE, cast = false, fixed = true })
	local torn = pile({ mesh = "clashTorn", n = 8, mat = "Neon", color = PALE, cast = false, fixed = true })
	local lines = pile({ mesh = "clashLine", n = if low then 90 else 200, mat = "Neon", color = WHITE, cast = false, fixed = true })
	local blades = pile({ mesh = "shardLine", n = if low then 40 else 70, mat = "Neon", color = WHITE, cast = false, fixed = true })
	local cut = { pile({ mesh = "plateA1", n = some(14), mat = "Slate", color = rgb(138, 142, 158), fixed = true }), pile({ mesh = "plateA2", n = some(14), mat = "Slate", color = rgb(124, 128, 144), fixed = true }) }
	local column = pile({ mesh = "clashColumn", n = some(12), mat = "Basalt", color = rgb(150, 146, 176), fixed = true })
	local half = { pile({ mesh = "clashHalfL", n = 1, mat = "Basalt", color = rgb(146, 142, 170), fixed = true }), pile({ mesh = "clashHalfR", n = 1, mat = "Basalt", color = rgb(146, 142, 170), fixed = true }) }
	local wreck = { pile({ mesh = "ruin1", n = 1, mat = "Basalt", color = rgb(150, 146, 172), fixed = true }), pile({ mesh = "ruin3", n = 1, mat = "Basalt", color = rgb(150, 146, 172), fixed = true }) }
	local scorch = pile({ mesh = "shardLine", n = 40, mat = "Slate", color = rgb(12, 12, 17), cast = false, fixed = true })
	local embers = pile({ mesh = "shardLine", n = 40, mat = "Neon", color = PALE, cast = false, fixed = true })
	local ghosts = pile({ shape = "block", n = if low then 12 else 24, mat = "Neon", color = rgb(150, 156, 235), cast = false, fixed = true })
	local heads = pile({ shape = "cyl", n = if low then 2 else 4, mat = "Neon", color = rgb(150, 156, 235), cast = false, fixed = true })
	local wire = pile({ mesh = "lineRing", n = 12, mat = "Neon", color = PALE, cast = false, fixed = true })
	local hex = pile({ mesh = "lineHex", n = some(12), mat = "Neon", color = PALE, cast = false, fixed = true })
	local ink = pile({ mesh = "shardLine", n = 30, mat = "SmoothPlastic", color = rgb(8, 6, 15), cast = false, fixed = true })
	local wisps = pile({ mesh = "shardLine", n = some(26), mat = "Neon", color = PALE, cast = false, fixed = true })
	local rays = {}
	for i = 1, 5 do
		rays[i] = { kit:beam({ emission = 1, fade = 0.02 }), kit:beam({ emission = 0.9, fade = 0.02 }) }
	end
	local puff = kit:emitter({ tex = "smoke", color = rgb(150, 154, 176), size = { { 0, 0.8 }, { 0.4, 2.6 }, { 1, 4.6 } }, clear = { { 0, 0.5 }, { 0.3, 0.7 }, { 1, 1 } }, life = { 0.35, 0.8 }, speed = { 2, 9 }, spread = { 60, 60 }, drag = 2, accel = V(0, 3, 0) })
	local glare, fill = kit:light(), kit:light()
	local key, rim = X.key, X.rim

	-- where the blade was: a strip along its way, bright at the point
	local ROWS = if low then 10 else 18
	local sheet: any = { v = {}, t = {}, c = {} }
	for i = 0, ROWS do
		for j = 1, 2 do
			table.insert(sheet.v, V(j * 0.01, i * 0.01, 0))
			table.insert(sheet.c, Color3.new(1, 1, 1))
		end
		if i > 0 then
			local a = i * 2
			for _, x in { a - 1, a, a + 2, a - 1, a + 2, a + 1, a, a - 1, a + 1, a, a + 1, a + 2 } do
				table.insert(sheet.t, x)
			end
		end
	end
	local edge = kit:live("clashEdge", sheet, { mat = "Neon", box = V(44, 44, 44), grid = { ROWS + 1, 2 } })
	local corners = table.create(#sheet.v)

	-- ── the takes, made ready ──
	local rigOf = { system = cast.sys.r }
	for _, g in cast.G do
		rigOf[g.name] = g.a.r
	end
	local S: any = { WHITE = WHITE, PALE = PALE, VIOLET = VIOLET }
	local function line(k: any): any
		return if k then F.at(k) else nil
	end
	local SWING = { Body = { -24, 26, 0, 0, -3.4, 1.6 } }
	-- a step of its charge: that foot is down then, and both are in the air a moment later
	function S.stride(a: any, out: any, t: number, lead: string, last: any)
		if last then
			table.insert(out, { t, last })
			return
		end
		local run = a.pose("charge", 2, SWING)
		local front, rear = { 0.5, 0, 7.5, 12, -6 }, { 0.5, 2.2, -7.5, -44, -6 }
		run.FootR, run.FootL = if lead == "R" then front else rear, if lead == "R" then rear else front
		table.insert(out, { t, run })
		local air = table.clone(run)
		air.FootR, air.FootL = if lead == "R" then { 0.5, 0, -1, 0, -6 } else { 0.5, 4, 2, -10, -6 }, if lead == "R" then { 0.5, 4, 2, -10, -6 } else { 0.5, 0, -1, 0, -6 }
		air.Body = { -24, 26, 0, 0, -1.8, 1.6 }
		table.insert(out, { t + 0.08, air })
	end
	local takes = {}
	for i, q in set.TAKES do
		local k: any = { q = q, from = set.FROM + q.from, hunter = Hunter.new(kit, q.poses), foes = {} }
		k.actors = {}
		k.at, k.to, k.fov, k.lean = F.at(q.cam.at), F.at(q.cam.to), F.at(q.cam.fov), line(q.cam.lean)
		k.warp, k.pos, k.yaw, k.flip, k.cart = line(q.warp), F.at(q.pos), F.at(q.yaw), line(q.flip), line(q.cart)
		if k.warp and q.warp then
			-- (a straight line from key to key: a freeze is a freeze)
			local w = q.warp
			k.warp = function(u: number): number
				local j = 1
				while w[j + 1] and w[j + 1][1] < u do
					j += 1
				end
				local a, b = w[j], w[j + 1]
				return if b then a[2] + (b[2] - a[2]) * F.span(a[1], b[1], u) else a[2] + (u - a[1])
			end
		end
		-- (the take's second at which its action is at w)
		function k.real(w: number): number
			if not k.warp then
				return w
			end
			local a, b = 0, q.len
			for _ = 1, 24 do
				local m = (a + b) / 2
				if k.warp(m) < w then
					a = m
				else
					b = m
				end
			end
			return b
		end
		for name, f in q.foes or {} do
			local a = Actor.on(rigOf[name], "sys_" .. name, 1)
			a:line(f.keys(a, S))
			k.actors[name] = a
			k.foes[name] = { a = a, q = f, at = F.at(f.at), turn = F.at(f.turn) }
		end
		for name, p in q.heaps or {} do
			local a = Actor.on(rigOf[name], "sys_" .. name, 1)
			local down = a.pose("fall", 2, { crumble = p[3], look = 0 })
			a:line({ { 0, down }, { q.len, down } }, { still = true })
			k.foes[name] = { a = a, q = { lit = 0.05 }, at = F.at({ { 0, p[1] } }), turn = F.at({ { 0, p[2] } }) }
		end
		if q.sys then
			local a = Actor.on(rigOf.system, "the_system", 1)
			a:line(q.sys.keys(a))
			k.sys, k.actors.sys = a, a
		end
		for _, b in q.hits or {} do
			local more = b[4] and table.clone(b[4]) or {}
			more.dust, more.ring = 0.35 * (more.dust or 1), 0.4 * (more.ring or 1)
			more.till = if more.stay then nil else k.from + q.len + 0.02 -- (the next take looks at another place)
			void.hit(k.from + k.real(b[1]), b[2], b[3], more)
		end
		if i > 1 then
			table.insert(Q.cuts, k.from)
		end
		takes[i] = k
	end
	Q.takes = takes

	-- ── the Hunter at a second of a take ──
	local take: any = takes[1]
	local function rootAt(k: any, w: number): (CFrame, any)
		local more: any = nil
		local run = k.q.run
		local p = k.pos(w)
		if run and w < run[2] then
			local on = F.bump(run[1] - 0.04, run[1], run[2] - 0.06, run[2], w)
			local gone = (p - k.pos(run[1])) * V(1, 0, 1)
			local ph = gone.Magnitude / run[3] * pi + 0.6
			more = { ll = 58 * on * sin(ph), rl = -58 * on * sin(ph), la = -46 * on * sin(ph), ty = 7 * on * sin(ph) }
			p += V(0, 0.35 * on * (abs(cos(ph)) - 0.4), 0)
		end
		local root = CF(p) * A(0, k.yaw(w), 0)
		if k.flip then
			root *= A((k.flip(w) % 1) * 2 * pi, 0, 0)
		end
		if k.cart then
			root *= A(0, 0, (k.cart(w) % 1) * 2 * pi)
		end
		return root, more
	end

	-- ═════ THE TOOLS ═════
	function S.foe(name: string): any
		return take.foes[name].a
	end
	function S.line(a: Vector3, b: Vector3, w: number, clear: number, c: Color3?)
		local d = b - a
		if clear < 1 and d.Magnitude > 0.01 then
			lines.add(F.along((a + b) / 2, d, (X.eye - a)), V(w, d.Magnitude, w), c or WHITE, clamp(clear, 0, 1))
		end
	end
	-- a cut that stands in the air: a thin white bow, and what it tore off behind it
	function S.arc(c: number, cf: CFrame, r: number, life: number, seed: number)
		if c <= 0 or c > life then
			return
		end
		local k = c / life
		local grown = r * (0.72 + 0.28 * E.out5(min(1, k * 4)) + 0.16 * k)
		local turn = A(0, 0, 0.5 * (1 - E.out3(min(1, k * 3))))
		bows.add(cf * turn, V(grown, grown, r * 0.9 * (1 - 0.6 * k)), WHITE, E.into(k))
		torn.add(cf * turn * CF(0, 0, 0.05), V(grown * 0.99, grown * 0.99, r * 0.7), F.mix(PALE, VIOLET, 0.3 + 0.5 * k), 0.25 + 0.75 * k)
		torn.add(cf * turn * A(0, 0, 0.14 + 0.2 * k) * CF(0, 0, -0.1), V(grown * 1.06, grown * 1.02, r * 0.5), VIOLET, 0.55 + 0.45 * k ^ 0.6)
		for i = 1, floor(12 * many) do
			local a = (h(i, seed) - 0.5) * 2.9
			local d = (cf * turn):VectorToWorldSpace(V(sin(a), cos(a), 0))
			local away = (cf * turn):VectorToWorldSpace(V(cos(a), -sin(a), 0))
			local p = cf.Position + d * grown * (1 + (0.1 + 0.5 * h(i, seed + 3)) * E.out(k))
			S.line(p, p + (d * 0.5 + away * 0.9) * r * (0.1 + 0.24 * h(i, seed + 5)) * (1 - k), 0.11 * (1 - k), k ^ 1.5)
		end
	end
	-- where steel meets something: splinters of light out of one point, and a spark that is gone at once
	function S.star(c: number, seed: number, p: Vector3, way: Vector3, size: number)
		if c <= 0 or c > 0.32 then
			return
		end
		local k = 1 - c / 0.32
		local d = way.Unit
		local x = d:Cross(V(0, 1, 0.1)).Unit
		local y = d:Cross(x).Unit
		for i = 1, floor(11 * (0.4 + 0.6 * many)) do
			local a = i / 11 * 2 * pi + 0.6 * hs(i, seed)
			local dir = (x * cos(a) + y * sin(a) + d * 0.6 * hs(i, seed + 4)).Unit
			local len = (2.6 + 6.4 * h(i, seed + 2) ^ 1.6) * size * (0.4 + 0.6 * E.out3(c / 0.1))
			local off = (0.5 + 6.5 * E.out(c / 0.28)) * size
			blades.add(CFrame.lookAt(p + dir * (off + len * 0.35), p + dir * (off + len)), V(0.42 * k * size, 0.18 * k, len), nil, 1 - k)
		end
		X.spark.add(CF(p), 1.3 * size * (1 - E.out(c / 0.08) * 0.94) + 0.01, WHITE, 0.05 + 0.95 * c / 0.32)
	end
	-- (cf: its axis is y) air pushed aside: rings as thin as a hair, one in another
	function S.shock(c: number, cf: CFrame, r: number)
		if c > 0 and c < 0.42 then
			local k = c / 0.42
			for i = 0, 2 do
				local R = r * (1 - 0.13 * i) * (0.12 + 0.88 * E.out3(min(1, k * (1.15 - 0.14 * i))))
				wire.add(cf * CF(0, 0.05 * r * i * k, 0) * A(pi / 2, 0, i), V(R, R, 1 + R * 0.1), if i == 1 then VIOLET else WHITE, 1 - (1 - k) ^ 1.6 * (0.8 - 0.22 * i))
			end
		end
	end
	-- hot splinters of steel: each a short bright line along its own way, slowed by the air, pulled down, cooling
	local function splinter(c: number, life: number, p: Vector3, v: Vector3, w: number)
		if c <= 0 or c >= life then
			return
		end
		local drag = 3.2
		local function at(s: number): Vector3
			return p + v * ((1 - exp(-s * drag)) / drag) - V(0, 34 * s * s, 0)
		end
		local a, b = at(c), at(max(0, c - 0.024))
		if a.Y > 0.05 then
			local k = c / life
			S.line(a, b + (a - b).Unit * -0.12, w * (1 - 0.5 * k), 0.05 + 0.95 * k ^ 2.2, F.mix(WHITE, VIOLET, k * 0.8))
		end
	end
	function S.sparks(u: number, t0: number, p: Vector3, n: number, seed: number)
		local c = u - t0
		if c > 0 and c < 0.75 then
			for i = 1, floor(n * (0.4 + 0.6 * many)) do
				local d = hv(i * 3 + seed * 41)
				splinter(c, 0.25 + 0.5 * h(i, seed), p, (d + V(0, 0.35, 0)) * (18 + 62 * h(i, seed + 2) ^ 1.5), 0.13)
			end
		end
	end
	-- steel drawn along something: a stream of them out of one place
	function S.grind(u: number, p: Vector3, way: Vector3, k: number)
		if k <= 0 then
			return
		end
		local d = way.Unit
		for i = 1, floor(34 * many) do
			local life = 0.16 + 0.24 * h(i, 1)
			local n = floor(u / life + h(i, 2))
			local c = (u / life + h(i, 2)) % 1 * life
			splinter(c, life, p, (d + hv(i + n * 13) * 0.45) * (22 + 46 * h(i + n * 7, 3)), 0.12 * min(1, k))
		end
		S.glare(p, 0.9 * k)
	end
	local dusty, dustAt = 0, CF()
	function S.scrape(w: number, a: number, b: number)
		if w > a and w < b then
			local p = X.P
			dusty, dustAt = 70 * many, CF(p.X, 0.4, p.Z)
		end
	end
	local glareOn, glareP = 0, V(0, 0, 0)
	function S.glare(p: Vector3, k: number)
		if k > glareOn then
			glareOn, glareP = k, p
		end
	end
	-- the blade's own way through the air, as long as it took a moment ago
	local trailed = false
	function S.trail(w: number, a: number, b: number)
		local on = F.bump(a, a + 0.03, b, b + 0.05, w)
		if on <= 0 or trailed or not take.hunter.armed then
			return
		end
		trailed = true
		local mid = X.P
		local span = 0.085
		for i = 0, ROWS do
			local k = i / ROWS
			local s = w - span * k
			local root, more = rootAt(take, max(s, 0))
			local L = take.hunter.pose(root, max(s, 0), more)
			local tip, grip = L.weapon * V(0, take.hunter.long, 0), L.weapon.Position
			corners[i * 2 + 1] = tip + (tip - grip) * 0.03 - mid
			corners[i * 2 + 2] = tip:Lerp(grip, (1 - k) ^ 1.2 * 0.62) - mid
		end
		edge:set(CF(mid), corners, F.mix(PALE, WHITE, 0.6), 1 - 0.62 * on)
	end
	-- where he was: thin pale bodies, gone in a blink. Never nearer than a body to him
	local SIZES = { torso = V(1.9, 1.9, 0.9), left = V(0.9, 1.9, 0.9), right = V(0.9, 1.9, 0.9), leftLeg = V(0.9, 1.9, 0.9), rightLeg = V(0.9, 1.9, 0.9) }
	function S.ghost(w: number, a: number, b: number)
		for i = 1, if low then 2 else 4 do
			local s = w - 0.028 * i
			if s > a and s < b then
				local root, more = rootAt(take, s)
				if (root.Position - X.P).Magnitude > 1.3 * i ^ 0.5 then
					local L = take.hunter.pose(root, s, more)
					local clear = 0.8 + 0.045 * i
					local c = F.mix(rgb(176, 186, 255), VIOLET, i / 4)
					for name, size in SIZES do
						ghosts.add(L[name], size * (1 - 0.05 * i), c, clear)
					end
					heads.add(L.head * A(0, 0, pi / 2), V(1.1, 1.15, 1.15) * (1 - 0.05 * i), c, clear)
				end
			end
		end
	end
	-- what flies past him when he goes that fast
	function S.rush(w: number, a: number, b: number, way: Vector3)
		local on = F.bump(a - 0.05, a + 0.03, b - 0.05, b, w)
		if on <= 0 then
			return
		end
		local side = way:Cross(UP)
		for i = 1, floor(22 * many) do
			local life = 0.22 + 0.16 * h(i, 1)
			local n = floor(w / life + h(i, 2))
			local ph = (w / life + h(i, 2)) % 1
			local r = 3.4 + 6.5 * h(i + n * 7, 3)
			local ang = h(i + n * 7, 4) * 2 * pi
			local p = X.P + side * cos(ang) * r + UP * sin(ang) * r * 0.7 + way * (14 - 30 * ph)
			if p.Y > 0.3 then
				S.line(p, p - way * (3 + 5 * h(i, 5)), 0.055, 1 - 0.5 * on * sin(ph * pi))
			end
		end
	end
	function S.pebbles(times: { number }, w: number, p: Vector3, r: number)
		for i = 1, floor(30 * many) do
			for j, t0 in times do
				local c = w - t0
				local vy = (9 + 9 * h(i, 3)) * (0.5 + 0.25 * j)
				if c > 0 and c < 2 * vy / 70 then
					local a = h(i, 1) * 2 * pi
					local at = p + V(sin(a), 0, cos(a)) * r * h(i, 2) ^ 0.5 + V(0, vy * c - 35 * c * c, 0)
					void.scrap(CF(X.aside(at, 0.4, 1)) * A(c * 12 * hs(i, 4), i, c * 9), 0.2 + 0.5 * h(i, 5) ^ 2)
				end
			end
		end
	end
	-- light that runs down the blade once
	function S.gleam(w: number, t0: number, long_: number)
		local k = F.span(t0, t0 + long_ * 0.3, w)
		if k > 0 and k < 1 and take.hunter.armed then
			local p = take.hunter.grip.Position:Lerp(take.hunter.tip, k)
			local toUs = (X.eye - p).Unit
			local x = toUs:Cross(UP).Unit
			local s = sin(k * pi)
			S.line(p - x * 1.7 * s + toUs * 0.5, p + x * 1.7 * s + toUs * 0.5, 0.09 * s, 0.1)
			S.line(p - UP * 1.1 * s + toUs * 0.5, p + UP * 1.1 * s + toUs * 0.5, 0.07 * s, 0.1)
		end
	end
	-- plates of armor off a body, pieces of stone out of it: they fly, turn, fall, lie
	function S.plates(c: number, from: Vector3, way: Vector3, n: number, seed: number)
		if c <= 0 or c > 1.4 then
			return
		end
		for i = 1, floor(n * (0.5 + 0.5 * many)) do
			local v = way * (0.5 + 0.8 * h(i, seed)) + hv(i * 7 + seed) * 17
			local g = 62
			local land = (v.Y + math.sqrt(max(0, v.Y * v.Y + 2 * g * (from.Y - 0.3)))) / g
			local s = min(c, land)
			local p = from + hv(i + seed * 3) * 2.4 + V(v.X * s, v.Y * s - g / 2 * s * s, v.Z * s)
			local size = 0.9 + 2.3 * h(i, seed + 2) ^ 1.5
			cut[i % 2 + 1].add(CF(X.aside(V(p.X, max(0.2, p.Y), p.Z), size, 1)) * A(s * 10 * hs(i, seed + 3), i * 1.7, s * 9 * hs(i, seed + 4)), size)
		end
	end
	function S.stone(c: number, from: Vector3, way: Vector3, n: number, size: number, seed: number)
		if c <= 0 or c > 1.5 then
			return
		end
		for i = 1, floor(n * (0.5 + 0.5 * many)) do
			local v = way * (0.3 + 0.9 * h(i, seed + 1)) + hv(i * 5 + seed) * (10 + 20 * h(i, seed))
			local y = from.Y + v.Y * c - 34 * c * c
			if y > 0.1 then
				local s = (0.35 + 1.9 * h(i, seed + 6) ^ 2.2) * size
				local p = V(from.X + v.X * c, y, from.Z + v.Z * c) + hv(i + seed) * 1.6
				void.scrap(CF(X.aside(p, s, 1)) * CFrame.fromAxisAngle(hv(i + 90), c * 9 * hs(i, seed + 7) + i), s, nil, E.into(F.span(1.1, 1.5, c)))
			end
		end
	end
	-- a straight light from its hand to the floor: a white core, violet round it
	function S.beam(i: number, c: number, life: number, a: Vector3, b: Vector3, w: number)
		local r = rays[i]
		if c <= 0 or c > life then
			r[1]:off()
			r[2]:off()
			return
		end
		local k = F.bump(0, 0.02, life - 0.05, life, c)
		local z = V(0, 0, 0)
		r[1]:set(a, b, z, z, w * (0.5 + 0.5 * k), w * (0.5 + 0.5 * k), WHITE, 1 - k)
		r[2]:set(a, b, z, z, w * 4.5, w * 4.5, VIOLET, 1 - 0.5 * k)
		S.line(a, b, w * 0.34 * k, 1 - k)
	end
	-- where it ran over the floor: a black seam, hot at first, and stone thrown up along it
	function S.scorch(c: number, a: Vector3, b: Vector3, k: number, seed: number)
		if c <= 0 then
			return
		end
		local n = 6
		for i = 1, n do
			local k0, k1 = (i - 1) / n, i / n
			if k >= k1 - 0.01 then
				local p, q = a:Lerp(b, k0) + V(0.5 * hs(i, seed * 50), 0, 0), a:Lerp(b, k1) + V(0.5 * hs(i + 1, seed * 50), 0, 0)
				local cf = CFrame.lookAt((p + q) / 2, q) + V(0, 0.07, 0)
				scorch.add(cf, V(1.3, 0.12, (q - p).Magnitude * 1.2))
				local hot = F.hit(c - 0.13 * k1, 0.25)
				if hot > 0.05 then
					embers.add(cf + V(0, 0.06, 0), V(0.5, 0.1, (q - p).Magnitude), F.mix(rgb(20, 18, 34), PALE, hot))
				end
				local s = c - 0.13 * k1
				if s > 0 and s < 0.8 then
					for j = 1, 3 do
						local id = i * 5 + j + floor(seed * 100)
						local vy = 18 + 20 * h(id, 1)
						local y = vy * s - 40 * s * s
						if y > 0 then
							void.scrap(CF(X.aside((p + q) / 2 + V(9 * hs(id, 2) * s, y, 9 * hs(id, 3) * s), 1, 1)) * A(s * 9, id, s * 7), 0.4 + 1.1 * h(id, 4) ^ 2)
						end
					end
				end
			end
		end
	end
	function S.column(c: number, cf: CFrame, w: number, high: number, seed: number)
		if c <= 0 then
			return
		end
		local k = E.out5(c / 0.34)
		local up = high * k + 0.6 * sin(min(c, 1) * 26) * exp(-c * 9)
		column.add(cf * CF(0, up - high - 2, 0), V(w, high + 2, w), F.mix(rgb(158, 154, 184), rgb(128, 124, 150), h(seed, 2)))
		-- (what falls off its edge as it stops)
		for i = 1, floor(8 * many) do
			local s = c - 0.1 - 0.16 * h(i, seed)
			if s > 0 and s < 0.9 then
				local a = h(i, seed + 1) * 2 * pi
				local p = (cf * CF(sin(a) * w * 0.55, up - 1, cos(a) * w * 0.55)).Position + V(sin(a) * 5 * s, 6 * s - 36 * s * s, cos(a) * 5 * s)
				if p.Y > 0 then
					void.scrap(CF(X.aside(p, 1, 1)) * A(s * 8, i, s * 6), 0.5 + 1.1 * h(i, seed + 2) ^ 2)
				end
			end
		end
	end
	function S.half(i: number, cf: CFrame, size: Vector3)
		half[i].add(cf, size)
	end
	-- it opens in the floor: black, ragged, a thin violet edge that runs round it
	function S.pool(w: number, a: number, b: number, p: Vector3, r: number)
		local k = E.out3(F.span(a, b, w))
		if k <= 0 then
			return
		end
		for i = 1, 15 do
			local ang = i / 15 * 2 * pi + 0.12 * sin(w * 9 + i)
			local len = r * k * (0.75 + 0.35 * h(i, 5) + 0.06 * sin(w * 13 + i * 2))
			local d = V(sin(ang), 0, cos(ang))
			ink.add(CFrame.lookAt(p + d * len * 0.42 + V(0, 0.07 + 0.004 * i, 0), p + d * len + V(0, 0.07 + 0.004 * i, 0)), V(r * 0.62 * k, 0.1, len * 1.25))
			local e = p + d * len * 0.98
			S.line(e + V(0, 0.1, 0), e + V(0, 0.1 + (1.2 + 2.6 * h(i, 6)) * k, 0), 0.07, 0.35 + 0.4 * h(i, floor(w * 24)), VIOLET)
		end
	end
	-- the blow goes against something nobody sees: six-cornered, thin, gone
	function S.ward(c: number, p: Vector3, r: number, seed: number)
		if c <= 0 or c > 0.34 then
			return
		end
		local k = c / 0.34
		local cf = CFrame.lookAt(p, p + V(0.25 * hs(seed, 1), 0.2 * hs(seed, 2), 1))
		for i = 0, 1 do
			hex.add(cf * A(0, 0, i * 0.5 + 0.4 * k) * CF(0, 0, -0.4 * i), r * (0.5 + 0.12 * i + 0.5 * E.out3(k)) * (1 - 0.35 * i), if i == 0 then WHITE else VIOLET, 0.15 + 0.85 * k)
		end
		S.shock(c, cf * A(pi / 2, 0, 0), r * 1.5)
	end
	-- from one blow to the next: a line, no way in between
	function S.hop(w: number, from: { number }, secs: number)
		for _, t0 in from do
			local c = w - t0
			if c > 0.01 and c < 0.26 then
				local a, b = take.pos(t0), take.pos(t0 + secs)
				local k = (c - 0.01) / 0.25
				S.line(a, a:Lerp(b, E.out(c / secs)), 0.3 * (1 - k) ^ 2 + 0.02, 0.1 + 0.9 * k)
				S.line(a + V(0.3, -0.9, 0), (a + V(0.3, -0.9, 0)):Lerp(b, E.out(c / secs)), 0.12 * (1 - k), 0.4 + 0.6 * k, VIOLET)
			end
		end
	end
	-- everything that is left of the light runs into his blade
	function S.gather(w: number, a: number, b: number)
		if w < a or w > b + 0.1 then
			return
		end
		local to = take.hunter.grip.Position:Lerp(take.hunter.tip, 0.7)
		for i = 1, floor(34 * many) do
			local life = 0.16 + 0.12 * h(i, 1)
			local born = a + (b - a - life) * h(i, 2)
			local k = (w - born) / life
			if k > 0 and k < 1 then
				local from = to + hv(i * 3) * (7 + 7 * h(i, 3))
				local p = from:Lerp(to, E.into(k))
				S.line(p, p + (from - to).Unit * 2.6 * (1 - k * 0.5), 0.1, 1 - 0.8 * sin(k * pi), if i % 3 == 0 then VIOLET else WHITE)
			end
		end
		S.glare(to, 2 * F.span(a, b, w))
	end
	-- reality slips: three pictures of nothing but lines, and it is there
	function S.slip(c: number, p: Vector3)
		if c > -0.1 and c < 0.4 then
			local k = F.span(-0.1, 0.4, c)
			for i = 0, 2 do
				local r = 4 + 26 * E.out3(k) + i * 4
				local cf = CF(p) * A(0, 0, i * 0.5 + c * 3)
				for e = 0, 5 do
					local a0, a1 = e * pi / 3, (e + 1) * pi / 3
					signs.stroke(cf * V(cos(a0) * r, sin(a0) * r, 0), cf * V(cos(a1) * r, sin(a1) * r, 0), 0.12, if i == 1 then rgb(160, 130, 255) else PALE, 1 - 0.8 * (1 - k))
				end
			end
			if c < 0.14 then
				for i = 1, 9 do
					local y, x = -15 + i * 3.6, 24 * hs(i, 1)
					signs.stroke(CF(p) * V(x - 10 * h(i, 2), y, 3), CF(p) * V(x + 10 * h(i, 4), y, 3), 0.08, PALE, 0.3 + 4 * abs(c))
				end
			end
		end
	end
	-- dust that still comes down after all of it
	function S.settle(w: number)
		for i = 1, floor(26 * many) do
			local p = V(34 * hs(i, 1), (9 + 16 * h(i, 2)) - (3 + 5 * h(i, 3)) * w, 2 - 30 * h(i, 4))
			if p.Y > 0.2 then
				void.scrap(CF(X.aside(p, 0.5, 1)) * CFrame.fromAxisAngle(hv(i), w * 2 + i), 0.16 + 0.5 * h(i, 5) ^ 2)
			end
		end
	end
	function S.wreck(i: number, c: number, p: Vector3, size: number)
		if c < 0 then
			wreck[i].add(CF(p) * A(0.3 * i, 1.1 * i, 0.2), size)
			return
		end
		if c < 1.2 then
			for j = 1, floor(40 * (0.5 + 0.5 * many)) do
				local v = hv(j * 3 + i * 50) * size * (0.7 + 1.8 * h(j, i)) + V(0, 4, 42 * h(j, i + 2))
				local s = size * (0.05 + 0.2 * h(j, i + 4) ^ 2.2)
				local at = p + hv(j + i * 9) * size * 0.28 + v * c - V(0, 17 * c * c, 0)
				void.scrap(CF(X.aside(at, s, 1)) * CFrame.fromAxisAngle(hv(j), c * 7 * hs(j, 2) + j), s, nil, E.into(F.span(0.8, 1.2, c)))
			end
			S.shock(c * 0.8, CF(p) * A(pi / 2, 0, 0), size * 1.7)
		end
	end
	function S.wave(c: number)
		signs.wave(c, cast.catch + V(0, 0, 2))
	end
	function S.furrow(a: Vector3, b: Vector3, w: number, t0: number)
		local d = b - a
		local n = clamp(floor(d.Magnitude / 1.5) + 1, 1, 10)
		for i = 1, n do
			local p, q = a + d * ((i - 1) / n), a + d * (i / n)
			local cf = CFrame.lookAt((p + q) / 2, q + V(0.1 * hs(i, 3), 0, 0)) + V(0, 0.07, 0)
			scorch.add(cf, V(0.9 + 0.5 * h(i, 4), 0.14, (q - p).Magnitude * 1.5))
			embers.add(cf + V(0, 0.06, 0), V(0.3, 0.1, (q - p).Magnitude * 1.2), F.mix(rgb(20, 18, 34), PALE, max(0.12, F.hit(w - t0 - 0.04 * i, 0.5))))
		end
	end
	-- it runs out of him: thin pale threads
	function S.hurt(w: number, a: number, b: number)
		local on = F.span(a, a + 0.3, w) * (if w > b then 0 else 1)
		local limbs = take.hunter.limbs
		if on <= 0 or not limbs then
			return
		end
		for c = 1, 22 do
			local life = 0.7 + 0.6 * h(c, 1)
			local ph = (w / life + h(c, 2)) % 1
			local host = if c % 3 == 0 then limbs.right elseif c % 3 == 1 then limbs.torso else limbs.left
			local from = host * V(0.9 * hs(c, 3), 0.9 * hs(c, 4), 0.5 * hs(c, 5))
			local p = from + V(0.7 * sin(ph * 5 + c), ph * (2.2 + 2.4 * h(c, 6)), 0.5 * cos(ph * 4 + c))
			local d = V(0.5 * cos(ph * 5 + c), 1, -0.4 * sin(ph * 4 + c))
			wisps.add(CFrame.lookAt(p, p + d), V(0.1, 0.1, 0.5 + 0.9 * h(c, 7)) * (1 - ph * 0.6), if c % 4 == 0 then VIOLET else PALE, 1 - on * 0.85 * sin(ph * pi))
		end
	end

	-- ═════ THE LIGHT ═════ a dark place, a strong light from behind what matters, a soft one on him
	local duel = X.LOOK.duel
	local state: any = {}
	local function light(k: any, w: number, u: number)
		local q = k.q
		for name, x in duel do
			state[name] = x
		end
		local white = 0
		for _, f in q.flash or {} do
			white += f[2] * F.hit(w - f[1], 0.045)
		end
		local hush = if q.still then F.bump(q.still[1], q.still[1] + 0.06, q.still[2] - 0.05, q.still[2], u) else 0
		local flashes = void.flash or 0
		state.sun = (q.sun :: Vector3).Unit
		state.exposure += 0.9 * white + 0.35 * flashes + 0.1 * hush
		state.ambientPower += 0.3 * flashes
		state.saturation = 0.08 - 0.6 * hush
		state.contrast = 0.12 + 0.06 * hush
		state.bright = 0.1 * white
		state.bloom = 0.5 + 0.7 * white + 0.25 * flashes
		state.focus = X.P
		state.fog = { state.fogNear, state.fogFar }
		state.top, state.horizon, state.below = state.haze, state.haze, state.haze
		state.clouds, state.stars = 0, 0
		state.clock, state.latitude = 11.2, 18
		state.air = { 0.28, 0, 0.9, 0 }
		state.shadow = if q.sys then 90 else 70
		if set.lit then
			set.lit(state, white)
		end
		kit:env(state)
		if set.sky then
			set.sky(take.from + u)
		else
			X.dome.add(CF(X.eye), V(960, 960, 960), F.mix(state.haze, rgb(20, 20, 36), 0.6))
			X.haze(0, 0.17 + 0.1 * flashes)
		end
		local P = X.P
		local toCam = (X.eye - P) * V(1, 0, 1)
		toCam = if toCam.Magnitude > 0.1 then toCam.Unit else V(0, 0, 1)
		-- (from beside the lens, a little over him; and a cold edge from behind)
		key:set(P + toCam * 5 + V(-toCam.Z, 0, toCam.X) * 3.5 + V(0, 3.5, 0), rgb(232, 236, 255), 0.95 * (q.key or 0.6), 20)
		rim:set(P - toCam * 4.5 + V(toCam.Z, 0, -toCam.X) * 3 + V(0, 4, 0), rgb(170, 172, 255), 1.0 * (q.rim or 1), 16)
		-- (and one on whoever he fights, from our side and above: big, cold, soft; without it they are holes in the dark)
		local at, tall = nil, 0
		for name, f in k.foes do
			if f.q.keys then
				at, tall = f.at(w), TALL[name]
				if f.q.out then
					tall *= 1 - 0.3 * F.span(f.q.out[1], f.q.out[2], w)
				end
			end
		end
		if q.sys and u >= q.sys.from then
			at, tall = q.sys.at.Position, TALL.system
		end
		if q.fill then
			fill:set(q.fill[1], rgb(220, 220, 250), q.fill[2], q.fill[3])
		elseif at then
			local out = (X.eye - at) * V(1, 0, 1)
			out = if out.Magnitude > 0.1 then out.Unit else V(0, 0, 1)
			fill:set(at + out * tall * 0.85 + V(out.Z, 0, -out.X) * tall * 0.55 + V(0, tall * 1.05, 0), rgb(214, 216, 250), q.fillOn or 2.6, min(60, tall * 2.6))
		else
			fill:off()
		end
		if glareOn > 0.03 then
			glare:set(glareP, rgb(214, 222, 255), min(4, 1.1 * glareOn), 30)
		else
			glare:off()
		end
	end

	-- ═════ EVERY PICTURE ═════
	function Q.take(t: number): any
		local found = takes[1]
		for _, k in takes do
			if t >= k.from then
				found = k
			end
		end
		return found
	end
	function Q.at(t: number)
		take = Q.take(t)
		local q = take.q
		local u = t - take.from
		local w = if take.warp then take.warp(u) else u
		Q.w, Q.u, Q.actors = w, u, take.actors
		-- him
		local root, more = rootAt(take, w)
		local man = take.hunter
		X.P, X.root = root.Position, root
		man.at(root, w, more)
		S.hunter, Q.hunter, S.caughtAt = man, man, cast.catch
		if q.caught and u < q.caught[2] then
			-- (whatever he fights with: it ends between those two fingers)
			local on = if man.long > 1.5 then man.grip.Position:Lerp(man.tip, 0.74) else man.tip
			root += cast.catch - on
			X.P, X.root = root.Position, root
			man.at(root, w, more)
		end
		-- the camera
		local calm = if q.still then 1 - F.bump(q.still[1], q.still[1] + 0.05, q.still[2] - 0.04, q.still[2], u) else 1
		local shot: any = { from = 0, at = take.at, to = take.to, fov = take.fov, lean = take.lean, near = q.near }
		-- (its weight: it follows a little late)
		local late = if q.near then X.P:Lerp(take.pos(max(0, w - 0.05)), 0.5) else nil
		X.shoot({ shot }, q.shakes or {}, u, { calm = calm, from = function()
			return late
		end })
		-- who else is there
		for _, g in cast.G do
			local f = take.foes[g.name]
			if f then
				local pos, turn = f.at(w), f.turn(w)
				local lit = f.q.lit or 0.6
				if f.q.out then
					lit *= 1 - 0.95 * F.span(f.q.out[1], f.q.out[2], w)
				end
				f.a.r:lit(clamp(lit, 0.04, 1))
				f.a:at(w, CF(pos) * A(0, turn, 0), { look = if f.q.look == false then nil else X.P + V(0, 1, 0), aim = X.P, breath = t })
				g.foot = pos
			else
				g.a:off()
			end
		end
		local s = q.sys
		if s and u >= s.from then
			cast.here(take.sys, t, if q.still and u < q.still[2] then min(u, q.still[1]) + 0.05 * max(0, u - q.still[1]) else t, w, s.at)
		elseif s then
			cast.sys:off()
		else
			cast.watching(t)
			signs.fragments(t, V(0, 26, -112), 84, 0.7, 1, 0)
		end
		-- what flies
		trailed, dusty, glareOn = false, 0, 0
		if q.fx then
			q.fx(w, u, S)
		end
		if not trailed then
			edge:off()
		end
		puff.rate = dusty
		if dusty > 0 then
			puff.at = dustAt
		end
		if q.id ~= "lines" then
			for _, r in rays do
				r[1]:off()
				r[2]:off()
			end
		end
		light(take, w, u)
	end
	-- (the film goes on without it)
	function Q.off()
		edge:off()
		glare:off()
		fill:off()
		puff.rate = 0
		for _, r in rays do
			r[1]:off()
			r[2]:off()
		end
	end
	return Q
end
return Clash
