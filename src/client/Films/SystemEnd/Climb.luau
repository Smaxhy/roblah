--!native
--!optimize 2
--[[
	THE LAST WAY UP (film "systemend", before its last blow): THE SYSTEM strikes once more, its fist goes into the floor, and
	he goes up along the arm, over its shoulder, over its head, and from up there down into the open core.
	Three takes, told like those of the first fight (System/Clash: what a take is made of is written there), on the ending's
	own clock: they end at 0, and there the ending begins.

		Climb.LONG                     how many seconds
		Climb.new(X, how) -> c         c.at(t) for t < 0;  how = { sys, show(a, w, t, at), home, lit(state, white), sky(t) }
		Climb.BEATS                    { the ending's second, name }
]]
local Films = script.Parent.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Clash = require(Films:WaitForChild("System"):WaitForChild("Clash"))
local V, CF = Vector3.new, CFrame.new
local A = CFrame.Angles
local pi, sin = math.pi, math.sin
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local LOW = { rx = -16, ty = -34, ll = 44, rl = -40, lo = 6, ro = 9, la = 52, ls = 14, ra = -28, rs = 36, wx = 46, hx = 18, hy = 32 }
local SINK = { rx = -30, ty = -20, ll = 84, rl = -6, lo = 9, ro = 10, la = 40, ls = 34, ra = -40, rs = 44, hx = 30, hy = 18, wx = 46 }
local TUCK = { rx = -6, ty = 10, ll = 92, rl = 70, lo = 8, ro = 9, la = 70, ls = 50, ra = -36, rs = 60, hx = -16, wx = 40 }
local CLIMB = { rx = -34, ty = -12, ll = 20, rl = -20, lo = 5, ro = 6, la = 30, ls = 18, ra = -52, rs = 30, hx = 26, hy = 4, wx = 30 }
local SPRING = { rx = -20, ty = 16, ll = 70, rl = -46, lo = 6, ro = 7, la = 120, ls = 30, ra = -30, rs = 50, hx = 20, wx = 40 }
local HIGH = { rx = 22, ty = -16, la = 158, lc = -12, ls = 6, ra = 196, rc = -10, rs = 8, ll = -24, rl = 58, lo = 8, ro = 9, hx = -24, wx = 70 }
local DIVE = { rx = -58, ty = 12, la = 120, lc = -18, ls = 4, ra = 118, rc = -12, rs = 4, ll = -20, rl = -44, lo = 4, ro = 6, hx = 30, wx = 84 }

-- its right fist over its head; that fist in the floor
local UPHELD = { Body = { 9, 14, 0, 0, 1.0, -1.0 }, Torso = { 8, 12, 0 }, Chest = { 12, 20, 0 }, Head = { -22, -20, 0 }, R = { 0.34, 0.92, 0.1, 30 }, FR = { 1, 1, 1, 1 }, L = { 0.62, -0.5, 0.4 }, FL = { 0.3, 0.4, 0.5, 0.3 }, FootR = { 1.4, 0, 2.6, 0, -20 }, FootL = { 1.6, 0, -3.6, 0, -14 }, look = 0.9, open = 1 }
local DOWN = { Body = { -34, -14, 0, 0, -8.2, 2.6 }, Torso = { -20, -14, 0 }, Chest = { -14, -14, 0 }, Head = { 40, 10, 0 }, PR = { 3.6, 2.6, 17, 1 }, R = { 0.1, -0.6, 0.7, 40 }, FR = { 1, 1, 1, 1 }, L = { 0.9, 0.1, -0.5, 20 }, FL = { 0.2, 0.3, 0.4, 0.2 }, FootR = { 2.2, 0, 2.6, 0, -24 }, FootL = { 2.2, 0, -6.0, -20, -18 }, look = 0.9, open = 1 }

local GRAB = like(DOWN, { L = { -0.7, 0.55, 0.42, 30 }, FL = { 0.8, 0.8, 0.8, 0.5 }, Chest = { -8, -24, 4 }, Head = { 46, 20, 0 } })

local set: any = { FROM = 0, TAKES = {
	-- ═══ it strikes ═══ from low beside him: the fist comes down where he was
	{ id = "strike", len = 1.15, sun = V(0.45, 0.66, 0.5), key = 0.7, rim = 0.8,
		warp = { { 0, 0 }, { 0.56, 0.56 }, { 0.62, 0.61 }, { 0.95, 0.7 }, { 1.15, 0.86 } },
		cam = { at = { { 0, V(-13, 1.8, 7) }, { 0.5, V(-15, 1.7, 7) }, { 0.95, V(-16.5, 2.6, 6) }, { 1.15, V(-16, 4, 5) } }, to = { { 0, V(-4, 10, -9) }, { 0.42, V(-4, 11.5, -9) }, { 0.6, V(-4.6, 7.2, -6) }, { 1.15, V(-5, 9, -6) } }, fov = { { 0, 74 }, { 0.42, 78 }, { 0.6, 72 }, { 1.15, 66 } }, lean = { { 0, -0.05 }, { 0.6, 0.07 }, { 1.15, 0.03 } } },
		shakes = { { 0.57, 2.0, 0.2 } },
		pos = { { 0, V(-6.4, 2.5, -4.4) }, { 0.36, V(-6.4, 2.1, -4.2) }, { 0.46, V(-6.4, 3.6, -2.6), V(0, 30, 14) }, { 0.57, V(-6.4, 7.6, -0.6), V(0, 26, 6) }, { 0.7, V(-6.6, 11.2, -0.8), V(0, 10, -10) }, { 0.86, V(-6.8, 10.2, -2.8), V(0, -8, -12) } }, yaw = { { 0, 0.1 }, { 0.86, 0 } },
		poses = { { 0, LOW }, { 0.34, SINK }, { 0.46, SPRING }, { 0.57, TUCK }, { 0.72, TUCK }, { 0.86, like(SPRING, { ll = 50, rl = -20, ra = -44, la = 40 }) } },
		sys = { from = 0, keys = function(a: any): any
			local up, down = a.pose("open_chest", 2, UPHELD), a.pose("open_chest", 2, DOWN)
			return { { 0, a.pose("open_chest", 2, like(UPHELD, { R = { 0.3, 0.7, 0.3, 20 }, Chest = { 4, 6, 0 } })) }, { 0.3, up }, { 0.42, up }, { 0.56, down }, { 0.86, down } }
		end },
		hits = { { 0.56, V(-6.9, 0, -4.8), 15, { chips = 30, arms = 8, stay = true, dust = 1.2 } } },
		flash = { { 0.57, 0.6 } },
		fx = function(w: number, _: number, c: any)
			c.stone(w - 0.56, V(-6.9, 1, -4.6), V(0, 26, 6), 40, 1.3, 3)
			c.shock(w - 0.56, CF(-6.9, 0.8, -4.8), 22)
			c.ghost(w, 0.4, 0.62)
			c.scrape(w, 0.3, 0.46)
		end },
	-- ═══ up the arm ═══ beside him all the way
	{ id = "arm", len = 1.1, near = true, sun = V(0.45, 0.66, 0.5), key = 0.7, rim = 0.8,
		cam = { at = { { 0, V(-9, -3, 8) }, { 0.5, V(-8, -1.5, 9.4) }, { 1.1, V(-4, 1.6, 11) } }, to = { { 0, V(1.6, 3, -2) }, { 0.6, V(1.8, 2.4, -2) }, { 1.1, V(1.4, 1.4, -2) } }, fov = { { 0, 70 }, { 0.5, 66 }, { 1.1, 70 } }, lean = { { 0, 0.14 }, { 0.5, 0.05 }, { 1.1, -0.08 } } },
		shakes = { { 0.05, 0.7, 0.1 }, { 0.62, 0.9, 0.14 } },
		pos = { { 0, V(-6.8, 10.2, -2.8) }, { 0.5, V(-6.5, 14.4, -5.9) }, { 0.66, V(-6.4, 18.6, -6.0) }, { 0.8, V(-6.1, 19.4, -8.6) }, { 0.94, V(-6.0, 19.0, -9.8) }, { 1.1, V(-5.8, 20.6, -9.6) } }, yaw = { { 0, 0 }, { 0.9, 0 }, { 1.1, -0.5 } },
		poses = { { 0, CLIMB }, { 0.5, CLIMB }, { 0.6, TUCK }, { 0.7, TUCK }, { 0.8, CLIMB }, { 0.96, SINK }, { 1.06, SPRING } },
		run = { 0.02, 0.54, 3.2 },
		sys = { from = 0, keys = function(a: any): any
			-- (its other hand comes for him, across its own chest: he is over it already)
			local down = a.pose("open_chest", 2, DOWN)
			local comes = a.pose("open_chest", 2, like(DOWN, { L = { 0.3, 0.5, 0.75, 30 }, FL = { 0, 0, 0.1, 0 }, Chest = { -12, -4, 0 } }))
			return { { 0, down }, { 0.34, comes }, { 0.62, a.pose("open_chest", 2, GRAB) }, { 1.1, a.pose("open_chest", 2, GRAB) } }
		end },
		fx = function(w: number, _: number, c: any)
			c.ghost(w, 0.05, 1.0)
			c.rush(w, 0.0, 1.05, V(0, 0.8, -0.6))
			c.sparks(w, 0.62, V(-6, 15.6, -9.6), 22, 4)
			c.stone(w - 0.62, V(-6, 15.6, -9), V(-4, 10, 8), 16, 0.6, 5)
		end },
	-- ═══ over it ═══ higher than its head, and everything slows down; then down
	{ id = "over", len = 1.35, sun = V(0.45, 0.66, 0.5), key = 0.9, rim = 1,
		warp = { { 0, 0 }, { 0.34, 0.34 }, { 0.44, 0.41 }, { 1.0, 0.56 }, { 1.12, 0.64 }, { 1.35, 0.88 } },
		cam = { at = { { 0, V(8, 30, 6) }, { 0.4, V(7, 41, 7) }, { 1.0, V(4.6, 42.6, 5.6) }, { 1.35, V(6, 38, 5) } }, to = { { 0, V(-1, 30, -14) }, { 0.4, V(0, 34, -12) }, { 1.0, V(0.4, 33, -12) }, { 1.35, V(0.6, 27, -12) } }, fov = { { 0, 68 }, { 0.4, 66 }, { 1.0, 60 }, { 1.35, 70 } }, lean = { { 0, -0.1 }, { 0.5, 0.05 }, { 1.35, 0.08 } } },
		shakes = { { 0, 0.5, 0.1 }, { 1.06, 0.7, 0.2 } },
		pos = { { 0, V(-5.6, 21.6, -9.4), V(8, 56, 12) }, { 0.3, V(-1.6, 36.6, -6.5), V(10, 30, 6) }, { 0.5, V(0.6, 40, -5.6), V(6, 2, 2) }, { 0.62, V(1.2, 39.6, -5.2), V(3, -16, -2) }, { 0.88, V(1.8, 32, -6.6), V(-2, -48, -10) } }, yaw = { { 0, -0.5 }, { 0.3, 0 }, { 0.88, 0 } },
		flip = { { 0.04, 0 }, { 0.24, -0.6, -3 }, { 0.42, -1 }, { 0.88, -1 } },
		poses = { { 0, SPRING }, { 0.1, TUCK }, { 0.3, TUCK }, { 0.44, HIGH }, { 0.6, like(HIGH, { rx = 28, ra = 204, la = 166 }) }, { 0.72, DIVE }, { 0.88, like(DIVE, { rx = -66 }) } },
		sys = { from = 0, keys = function(a: any): any
			local down = a.pose("open_chest", 2, GRAB)
			local open = a.pose("open_chest", 2)
			return { { 0, down }, { 0.1, down }, { 0.5, a.pose("open_chest", 2, { Head = { 44, 0, 0 } }) }, { 0.88, open } }
		end },
		fx = function(w: number, u: number, c: any)
			c.gather(w, 0.34, 0.6)
			c.trail(w, 0.58, 0.88)
			c.ghost(w, 0.02, 0.34)
			c.rush(w, 0.66, 0.88, V(0, -1, -0.2))
			c.star(w - 0.6, 5, c.hunter.tip, V(0, 1, 0.2), 0.8)
		end },
} }
Clash.lay(set)
set.FROM = -set.LONG

local Climb: any = { LONG = set.LONG, TAKES = set.TAKES, SET = set }
local function at(id: string, u: number): number
	for _, q in set.TAKES do
		if q.id == id then
			return set.FROM + q.from + u
		end
	end
	error("no take " .. id)
end
Climb.BEATS = { { at("strike", 0.02), "strike" }, { at("strike", 0.56), "fist" }, { at("arm", 0.02), "arm" }, { at("over", 0), "over" }, { at("over", 0.42), "high" }, { at("over", 1.06), "fall" } }
function Climb.new(X: any, how: any): any
	set.lit, set.sky = how.lit, how.sky
	for _, q in set.TAKES do
		q.sys.at = how.home
	end
	X.cast = {
		G = {}, sys = how.sys, catch = V(0, 0, 0),
		here = function(a: any, t: number, _: number, w: number, home: CFrame)
			how.show(a, w, t, home)
		end,
		watching = function() end,
	}
	return Clash.new(X, set)
end
return Climb
