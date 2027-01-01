--!native
--!optimize 2
--[[
	THE DUNGEON BENEATH, the opening film (client/Films; the owner's text: docs/films/DUNGEON_BENEATH.txt). 30 seconds: a
	gate, a cathedral of black stone, watchers that turn their heads, THE SYSTEM, the floor that breaks, the plate beneath,
	the first blows, two fingers on a blade; and then the fight, from where the camera stands.
	This file: the clock of it all, the Hunter, the camera, the light. Beside it: Hall (the cathedral), Void (the plate and
	what floats round it), Cast (who is in it), Signs (thin lines, rings, the wave, the armor), Forms (the shapes).

		Film.new(kit, o) -> film     film.at(t), film.length, film.beats
		Film.END = { cam, fov, root }     the last picture: the camera as seen from the Hunter's root, its lens, and where
		                                  the Hunter stands (Beneath/Lay.START), so the game's own camera takes over there
	Places are the arena's own (Beneath/Lay); the cathedral stands HIGH studs over it.
]]
local Films = script.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Piles = require(Films:WaitForChild("Piles"))
local Hunter = require(Films:WaitForChild("Hunter"))
local Bodies = require(Films:WaitForChild("Bodies"))
local Forms = require(script:WaitForChild("Forms"))
local Hall = require(script:WaitForChild("Hall"))
local Void = require(script:WaitForChild("Void"))
local Cast = require(script:WaitForChild("Cast"))
local Signs = require(script:WaitForChild("Signs"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, floor, rad, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.floor, math.rad, math.exp, math.sqrt
local E, h, hs = F.ease, F.h, F.hs

local Film: any = { LENGTH = 30 }
-- (the owner's beats, and the smaller ones between them)
Film.beats = {
	{ 0.12, "locks" }, { 1.1, "climb" }, { 2.5, "unlock" }, { 3.1, "doors" }, { 4.4, "pulse" }, { 5.35, "watch" }, { 6.35, "bar" }, { 6.86, "barred" }, { 7.1, "drive" }, { 7.5, "reach" },
	{ 8.0, "dark" }, { 8.85, "eyes" }, { 9.3, "rise" }, { 9.7, "rings" }, { 11.0, "hand" }, { 11.45, "scan" }, { 12.05, "corrupt" }, { 12.2, "found" }, { 12.75, "trial" }, { 12.95, "kneel" },
	{ 13.5, "close" }, { 13.6, "shatter" }, { 15.05, "fall" }, { 16.0, "land" }, { 16.5, "descend" }, { 17.5, "guard1" }, { 17.85, "guard2" }, { 18.15, "guard3" }, { 18.4, "guard4" },
	{ 19.05, "charge" }, { 19.74, "swing" }, { 19.95, "slide" }, { 20.56, "counter" }, { 20.75, "leap" }, { 21.24, "turn" }, { 22.0, "there" }, { 22.35, "strike" }, { 22.78, "catch" }, { 23.65, "flick" },
	{ 24.2, "wreck" }, { 24.4, "tumble" }, { 25.05, "arms" }, { 25.9, "weight" }, { 26.1, "rebuild" }, { 27.2, "armor" }, { 28.0, "stand" }, { 28.35, "title" }, { 29.9, "fight" },
}
local HIGH = 400
Film.HIGH = HIGH

-- ── where the Hunter is: in the hall (over HIGH), then on the plate ──
local inHall = F.at({ { 0, V(0, 3, 46) }, { 2.55, V(0, 3, 46) }, { 3.0, V(0, 2.96, 43.6), V(0, 0, -7.4) }, { 5.0, V(0, 2.96, 28), V(0, 0, -7.8) }, { 6.6, V(0, 2.96, 15.6), V(0, 0, -7.4) }, { 7.1, V(0, 2.9, 12.2), V(0, 0, -5) }, { 7.45, V(0, 2.62, 11), V(0, 0, 0) }, { 8, V(0, 2.55, 11) }, { 11, V(0, 2.6, 11) }, { 12.9, V(0, 2.6, 11) }, { 13.55, V(0, 2.42, 11) }, { 13.75, V(0, 3.4, 10.9) }, { 14.5, V(0.5, 8.5, 10) }, { 15.05, V(0.6, 10, 9), V(0, 0, 0) } })
-- (then he falls: all of the way down in a second)
local function falling(t: number): Vector3
	local k = F.span(15.05, 16.0, t)
	local a, b = V(0.6, 10 + HIGH, 9), V(0, 1.72, 6)
	return V(F.lerp(a.X, b.X, k), a.Y + (b.Y - a.Y) * (0.12 * k + 0.88 * k ^ 2.1), F.lerp(a.Z, b.Z, k))
end
local below = F.at({
	{ 16.0, V(0, 1.72, 6), V(0, -3, 0) }, { 16.1, V(0, 1.5, 6) }, { 17.3, V(0, 1.56, 6) }, { 18.3, V(0, 1.7, 6) }, { 18.95, V(0, 2.85, 6) }, { 19.3, V(0.1, 2.65, 6.1) }, { 19.58, V(0.6, 2.45, 6.3), V(1, -2, 1) },
	-- (under the blade, past it under its arm, up into its side: toward the picture's left, and never behind it)
	{ 19.76, V(0.2, 1.75, 6.6), V(-12, -3, 1) }, { 19.95, V(-3.6, 1.35, 7.2), V(-24, 0, 3) }, { 20.2, V(-9.4, 1.35, 8.6), V(-18, 0, 2) }, { 20.36, V(-11.6, 1.7, 8.6), V(-4, 2, -3) }, { 20.46, V(-11.6, 2.1, 8.0), V(2, 9, -7) },
	{ 20.56, V(-10.6, 5.0, 6.2), V(9, 14, -10) }, { 20.72, V(-9.9, 5.9, 5.4), V(1, 0, -3) }, { 20.98, V(-9.6, 2.4, 5.6), V(0, -3, 0) }, { 21.12, V(-9.7, 2.25, 5.7) }, { 21.24, V(-9.4, 2.35, 5.7), V(4, 0, 0) }, { 21.4, V(-8.0, 2.35, 4.6), V(10, 0, -6) },
	{ 21.7, V(-4.4, 2.6, 5.4), V(10, 0, 2) }, { 21.95, V(-1.4, 2.8, 7), V(4, 0, 0) }, { 22.1, V(-0.9, 2.85, 6.8), V(0, 0, 0) }, { 22.3, V(-0.8, 2.1, 6.0), V(0, -2, -5) }, { 22.42, V(-0.9, 3.6, 3.6), V(-1, 46, -26) },
	{ 22.64, V(-2.4, 14.4, -2.6), V(-7, 34, -24) }, { 22.78, V(-3.3, 17, -5.2), V(0, 0, 0) }, { 22.84, V(-3.3, 17, -5.2) }, { 23.64, V(-3.3, 17, -5.2) }, { 23.69, V(-3.2, 17.3, -4), V(2, 6, 90) },
	{ 23.85, V(-2.4, 16.4, 17), V(4, -12, 142) }, { 24.1, V(-1.4, 11, 46), V(2, -26, 86) }, { 24.38, V(-1, 1.6, 63), V(0, -38, 56) }, { 24.4, V(-1, 1.7, 64), V(0, 20, 56) }, { 24.56, V(-0.9, 3.6, 73), V(0, 0, 50) }, { 24.74, V(-0.7, 1.4, 81), V(0, -14, 38) }, { 24.78, V(-0.65, 1.2, 82.4), V(0, 0, 34) },
	{ 25.2, V(-0.2, 0.9, 91), V(0, 0, 6) }, { 25.45, V(0, 0.8, 92) }, { 25.9, V(0, 0.84, 92) }, { 25.97, V(0, 0.66, 92) }, { 26.6, V(0, 0.8, 92) }, { 27.6, V(0, 0.92, 92) }, { 28.15, V(0, 1.45, 92) }, { 28.6, V(0, 1.62, 92) }, { 29.3, V(0, 2.75, 92) }, { 29.7, V(0, 3, 92) }, { 30, V(0, 3, 92) },
})
-- (his own front: 0 looks along -Z)
local yaw = F.at({
	{ 0, 0 }, { 18.5, 0 }, { 19.05, 0.55 }, { 19.4, 0.75 }, { 19.62, 0.95 }, { 19.8, 1.35 }, { 19.97, 1.5 }, { 20.2, 1.45 }, { 20.34, 0.5, -9 }, { 20.46, -0.7 }, { 20.56, -0.85 }, { 20.72, -0.3, 4 }, { 20.98, 0.9, 4 },
	{ 21.1, 1.35 }, { 21.24, 1.62 }, { 21.45, 1.35 }, { 21.7, 0.5 }, { 21.95, 0 }, { 30, 0 },
})
-- (how far he has turned over backwards, head over heels, in turns)
local spin = F.at({ { 14.0, 0 }, { 15.0, 0.06 }, { 15.4, 0.02 }, { 16, 0 }, { 23.66, 0 }, { 23.8, 0.14, 1.9 }, { 24.1, 0.72, 2.2 }, { 24.38, 1.35, 2.2 }, { 24.56, 1.68, 1.8 }, { 24.76, 2.0, 1.4 }, { 25.1, 2.7, 0.2 }, { 25.2, 2.74 }, { 25.5, 2.755 }, { 27.7, 2.77 }, { 28.15, 2.86 }, { 28.6, 2.955 }, { 29.2, 2.99 }, { 29.6, 3 }, { 30, 3 } })

-- ── the body ──
local GUARD = { rx = -7, ty = -14, ll = 20, rl = -18, lo = 5, ro = 6, la = 34, ls = 10, ra = 46, rs = 14, wx = 34, hx = 6, hy = 12 }
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local REACH = { rx = -15, ty = -20, ll = 32, rl = -24, lo = 6, ro = 8, la = 32, ls = 24, ra = 172, rs = 12, hx = 12, hy = 16 }
local DOWN = { rx = -36, ty = 8, la = 66, ls = 14, ra = -38, rs = 30, ll = 104, rl = -8, lo = 7, ro = 6, hx = -12, wx = 20 }
local HELD = { rx = -4, ty = 6, la = 96, lc = -24, ls = 2, ra = 96, rc = -16, rs = 2, ll = 34, rl = -22, lo = 3, ro = 3, hx = 8, wx = 64 }
local FLAT = { rx = 0, la = 148, ls = 24, ra = 156, rs = 30, ll = -3, rl = 4, lo = 7, ro = 6, hx = 8, hy = 20, wx = 84 }
local POSES = {
	{ 0, { hx = 12 } }, { 1.0, { hx = 24 } }, { 2.35, { hx = 34, rx = 3 } }, { 2.55, { hx = 20, rx = 5, ls = 12, rs = 12 } }, { 3.0, { hx = 8, rx = -4 } }, { 4.4, { hx = 10, hy = 8, rx = -4 } },
	{ 5.1, { hx = 20, hy = -6, rx = -3 } }, { 5.7, { hx = 16, hy = -42, rx = -4 } }, { 6.3, { hx = 18, hy = 38, rx = -4 } }, { 6.72, { hx = 10, hy = -18, rx = -5 } }, { 7.08, { hx = 6, hy = -24, rx = -5 } },
	{ 7.2, { rx = 3, ls = 22, rs = 24, la = 12, ra = 22, hx = 6, hy = -28, ty = 6 } }, { 7.55, REACH }, { 8.0, REACH }, { 8.8, like(REACH, { hx = 16, hy = 20 }) }, { 9.1, like(REACH, { hx = 26, hy = 19, rx = -12 }) }, { 11.0, like(REACH, { hx = 25, hy = 19, rx = -12 }) },
	{ 11.6, like(REACH, { hx = 10, hy = 30, la = 52, ls = 30 }) }, { 12.3, like(REACH, { hx = 14, hy = 4, la = 44, ls = 26 }) }, { 12.86, like(REACH, { hx = 20, ra = 168 }) },
	{ 13.04, { rx = -13, ty = -26, ll = 30, rl = -24, lo = 7, ro = 8, la = 36, ls = 24, ra = 96, rs = 24, wx = 60, hx = 14, hy = 22 } }, { 13.3, like(GUARD, { ro = 8, hx = 18 }) }, { 13.56, like(GUARD, { rx = -12, hx = 4 }) },
	{ 13.75, { rx = 8, la = 40, ls = 62, ra = 34, rs = 66, ll = 22, rl = -14, lo = 8, ro = 9, wx = 40, hx = -12 } }, { 14.4, { rx = 16, rz = -8, la = 24, ls = 84, ra = 44, rs = 70, ll = 34, rl = -6, lo = 10, ro = 10, wx = 46, hx = 2, hy = 14 } },
	{ 15.0, { rx = 6, rz = 7, la = 60, ls = 74, ra = 24, rs = 86, ll = 8, rl = 26, lo = 10, ro = 9, wx = 50, hx = -14 } }, { 15.25, { rx = 20, la = 120, ls = 46, ra = 128, rs = 40, ll = 36, rl = 6, lo = 8, ro = 8, wx = 30, hx = -20 } },
	{ 15.7, { rx = 10, la = 136, ls = 40, ra = 118, rs = 50, ll = 16, rl = 34, lo = 9, ro = 8, wx = 34, hx = -26 } }, { 15.92, { rx = -6, la = 92, ls = 40, ra = 60, rs = 46, ll = 52, rl = 18, wx = 20, hx = -24 } },
	{ 16.0, like(DOWN, { rx = -24, hx = -16 }) }, { 16.12, DOWN }, { 17.2, like(DOWN, { rx = -34, hx = -4 }) }, { 17.7, like(DOWN, { rx = -30, hx = 34 }) }, { 18.3, like(DOWN, { rx = -28, hx = 38, hy = 8 }) },
	{ 18.95, GUARD }, { 19.3, like(GUARD, { rx = -12, ll = 30, rl = -28, hx = 12, hy = 24 }) }, { 19.58, like(GUARD, { rx = -16, rz = -10, ll = 36, rl = -30, hx = 16, hy = 26, ra = 30 }) },
	{ 19.78, { rx = 24, rz = -24, ty = -16, la = 50, ls = 40, ra = -10, rs = 34, ll = 74, rl = 26, lo = 6, ro = 10, hx = -6, hy = 20, wx = 46 } },
	{ 19.95, { rx = 52, rz = -14, ty = -10, la = 20, ls = 62, ra = -24, rs = 40, ll = 42, rl = 96, lo = 5, ro = 6, hx = -34, hy = 14, wx = 60 } }, { 20.16, { rx = 46, rz = -8, ty = -22, la = 10, ls = 58, ra = -30, rs = 46, ll = 46, rl = 88, lo = 5, ro = 6, hx = -28, hy = -10, wx = 62 } },
	{ 20.34, { rx = -14, rz = 4, ty = -46, la = 60, ls = 16, ra = -46, rs = 34, ll = 64, rl = -30, lo = 6, ro = 8, hx = 4, hy = 36, wx = 44 } }, { 20.46, { rx = -12, ty = -58, la = 66, ls = 12, ra = -52, rs = 30, ll = 40, rl = -36, lo = 5, ro = 7, hx = 12, hy = 44, wx = 50 } },
	{ 20.56, { rx = 6, ty = 30, la = -14, ls = 26, ra = 112, rs = 6, ll = -14, rl = 46, lo = 4, ro = 5, hx = 12, hy = -18, wx = 74 } }, { 20.61, { rx = 8, ty = 36, la = -18, ls = 30, ra = 122, rs = 8, ll = -16, rl = 46, lo = 4, ro = 5, hx = 12, hy = -22, wx = 76 } },
	{ 20.76, { rx = 12, ty = 62, la = -36, ls = 50, ra = 158, rs = 24, ll = -22, rl = 24, lo = 7, ro = 7, hx = 2, hy = -40, wx = 80 } }, { 20.98, { rx = -20, ty = 24, la = 10, ls = 36, ra = 70, rs = 40, ll = 52, rl = -18, lo = 7, ro = 7, hx = 8, hy = -46, wx = 40 } },
	{ 21.12, { rx = -14, ty = -26, la = 62, ls = 8, ra = 74, rs = 26, ll = 38, rl = -26, lo = 7, ro = 9, hx = 20, hy = 10, wx = 66 } }, { 21.24, { rx = -4, ty = -6, la = 84, lc = -20, ra = 88, rc = -8, ll = 34, rl = -30, lo = 7, ro = 9, hx = 20, wx = 70 } },
	{ 21.4, { rx = -16, rz = 12, ty = 44, la = 40, ls = 20, ra = 46, rc = -44, ll = 30, rl = -34, lo = 9, ro = 12, hx = 4, hy = -30, wx = 40 } }, { 21.7, { rx = -14, rz = 5, ty = 16, la = 36, ls = 30, ra = 24, rs = 26, ll = 26, rl = -24, lo = 7, ro = 9, hx = 6, wx = 36 } },
	{ 21.96, GUARD }, { 22.1, like(GUARD, { rx = 4, hx = 32, hy = 14, ls = 26, rs = 24 }) }, { 22.3, { rx = -24, ty = -34, la = 50, ls = 12, ra = -36, rs = 20, ll = 46, rl = -30, lo = 6, ro = 7, hx = 36, hy = 24, wx = 40 } },
	{ 22.46, { rx = -4, ty = -22, la = 96, ls = 14, ra = 120, rs = 24, ll = -12, rl = 48, lo = 4, ro = 5, hx = 26, hy = 10, wx = 30 } }, { 22.64, { rx = 18, ty = -6, la = 168, lc = -12, ra = 186, rc = -8, ll = -16, rl = -44, lo = 5, ro = 6, hx = 6, wx = 20 } },
	{ 22.78, HELD }, { 22.82, like(HELD, { rx = -6, ll = 40, rl = -16 }) }, { 22.9, HELD }, { 23.64, HELD },
	{ 23.7, { rx = 0, la = 96, ls = 30, ra = 110, rs = 34, ll = 82, rl = 74, lo = 8, ro = 9, hx = -40, wx = 40 } }, { 23.9, { rx = 0, la = 84, ls = 58, ra = 70, rs = 62, ll = 58, rl = 36, lo = 14, ro = 12, hx = -18, wx = 50 } }, { 24.15, { la = 40, ls = 88, ra = 100, rs = 58, ll = 18, rl = 64, lo = 15, ro = 14, hx = 16, wx = 50 } },
	{ 24.38, { la = 110, ls = 36, ra = 60, rs = 58, ll = 66, rl = 30, lo = 10, ro = 12, hx = -20, wx = 50 } }, { 24.58, { la = 46, ls = 72, ra = 112, rs = 44, ll = 24, rl = 58, lo = 13, ro = 10, hx = 10, wx = 60 } }, { 24.78, { la = 120, ls = 40, ra = 96, rs = 50, ll = 30, rl = 10, lo = 12, ro = 9, hx = 0, wx = 80 } },
	{ 25.15, like(FLAT, { ls = 44, rs = 52 }) }, { 25.45, FLAT }, { 25.88, like(FLAT, { hx = 14 }) }, { 25.96, like(FLAT, { hx = -4, ls = 40, rs = 44 }) }, { 26.6, like(FLAT, { hx = 30 }) }, { 27.6, like(FLAT, { hx = 42, la = 128, ra = 136 }) },
	{ 28.15, { la = 100, ls = 12, ra = 88, rs = 22, ll = 40, rl = 0, lo = 6, ro = 5, hx = 30, wx = 70 } }, { 28.6, { rx = -12, ty = 6, la = 58, ls = 12, ra = 22, rs = 34, ll = 92, rl = -14, lo = 6, ro = 6, hx = 24, wx = 66, wz = -34 } },
	{ 29.1, { rx = -16, ty = -6, la = 26, ls = 16, ra = 14, rs = 30, ll = 40, rl = -22, lo = 5, ro = 6, hx = 16, wx = 56, wz = -40 } }, { 29.6, { rx = -3, la = 6, ls = 8, ra = 12, rs = 20, ll = 6, rl = -6, hx = 4, wx = 46, wz = -40 } }, { 30, { ra = 10, rs = 16, ls = 6, wx = 44, wz = -38 } },
}

-- ── the camera: shots. Each has a place, something it looks at, a lens, a lean; `near`: both told from the Hunter ──
-- the last picture: behind his shoulders, where the game's own camera hangs
local LAST_AT, LAST_TO = V(0, 1.5 + 12.5 * sin(rad(12)), 12.5 * cos(rad(12))), V(0, 1.5, 0)
local LAST = V(0, 3, 92)
-- (S: where it stands for the fight; told from there when `there`)
local SHOTS: { any } = {
	{ from = 0, near = true, hall = true, -- the gate: behind him, along the floor, and up, up; through it with him
		at = { { 0, V(9.5, 4.5, 33) }, { 1.2, V(5.4, 0.2, 21) }, { 2.5, V(2.2, -1.9, 12.4) }, { 3.3, V(1.2, 0.4, 12.6) }, { 4.6, V(-1.6, 2.6, 12.6) }, { 5.25, V(-2.6, 3.0, 13.6) } },
		to = { { 0, V(0, 20, -20) }, { 1.1, V(0, 28, -22) }, { 2.5, V(0, 18, -14) }, { 3.2, V(0, 8, -14) }, { 4.6, V(0, 8, -24) }, { 5.25, V(0, 10, -24) } },
		fov = { { 0, 64 }, { 1.1, 78 }, { 2.5, 82 }, { 3.4, 70 }, { 5.25, 66 } } },
	{ from = 5.25, hall = true, -- from the doorway, low: how small he is, and what stands on both sides of him and turns its heads
		at = { { 5.25, V(11, 2.4, 61) }, { 6.4, V(6, 2.1, 51) } },
		to = { { 5.25, V(-4, 37, -50) }, { 6.4, V(-3, 39, -50) } },
		fov = { { 5.25, 80 }, { 6.4, 77 } } },
	{ from = 6.4, hall = true, -- from in front of him: the doors close, and across them comes a blade as long as a house
		at = { { 6.4, V(13, 2.6, -26) }, { 7.02, V(10, 3.0, -21) } },
		to = { { 6.4, V(-15, 30, 18) }, { 6.86, V(-11, 17, 20) }, { 7.02, V(-10, 14, 20) } },
		fov = { { 6.4, 80 }, { 7.02, 74 } } },
	{ from = 7.0, hall = true, -- over his shoulder: another drives its weapon into the floor, and the floor splits, up to his feet; his hand goes to the hilt
		at = { { 7.0, V(-11, 3.4, 17.5) }, { 7.3, V(-10.6, 3.4, 17.8) }, { 8.0, V(-6.2, 4.4, 21.4) }, { 9.2, V(-6.2, 4.5, 21.8) }, { 9.7, V(-9, 9, 33) }, { 10.9, V(-25, 47, 101) }, { 11.72, V(-26.5, 51, 107) } },
		to = { { 7.0, V(34, 30, -50) }, { 7.3, V(30, 22, -46) }, { 7.65, V(12, 9, -18) }, { 8.0, V(3.4, 8.1, -7) }, { 8.8, V(3.2, 10.2, -12) }, { 9.3, V(1.5, 24, -46) }, { 10.0, V(0, 56, -130) }, { 11.0, V(0, 76, -200) }, { 11.72, V(0, 80, -200) } },
		fov = { { 7.0, 76 }, { 7.4, 74 }, { 8.0, 61 }, { 9.2, 60 }, { 10.9, 52 }, { 11.72, 49 } } },
	{ from = 11.72, near = true, hall = true, -- the lines that read him
		at = { { 11.72, V(6.4, 1.2, -10.4) }, { 12.3, V(3.0, 1.0, -11) }, { 12.9, V(-3.5, 1.2, -10.4) } },
		to = { { 11.72, V(0, 0.6, 0) }, { 12.9, V(0, 0.9, 0) } }, fov = { { 11.72, 50 }, { 12.9, 54 } } },
	{ from = 12.9, near = true, hall = true, -- they kneel; it closes its hand; the floor goes; all round him, and down after him
		at = { { 12.9, V(5.2, 1.4, 16.5) }, { 13.5, V(4.4, 2.0, 15.5) }, { 13.75, V(5.8, 2.4, 13.6), V(12, -2, -8) }, { 14.1, V(12.5, 1.2, 4), V(8, 3, -30) }, { 14.5, V(9.5, 4, -10), V(-22, 9, -18) }, { 14.85, V(-3.4, 7, -11.5), V(-26, 6, 10) }, { 15.15, V(-7.5, 11, -2), V(0, 20, 22) }, { 15.4, V(-2, 15, 4.5), V(6, 0, 4) }, { 15.8, V(0.5, 12.5, 7) }, { 16.02, V(1.5, 7.4, 11) } },
		to = { { 12.9, V(0, 17, -40) }, { 13.5, V(0, 17, -40) }, { 13.8, V(0, 5, -16) }, { 14.1, V(0, 1, 0) }, { 15.0, V(0, 0, 0) }, { 15.3, V(0, -4, 0) }, { 15.8, V(0, -3, -1) }, { 16.02, V(0, -0.5, -1) } },
		fov = { { 12.9, 68 }, { 13.5, 66 }, { 14.1, 74 }, { 15.0, 78 }, { 15.5, 94 }, { 16.02, 84 } }, lean = { { 12.9, 0 }, { 13.6, 0 }, { 14.2, 0.13 }, { 14.9, -0.1 }, { 15.4, 0.16 }, { 16.02, 0 } } },
	{ from = 16.02, -- the plate, the dark round it, what comes down after him
		at = { { 16.02, V(1.5, 9.1, 17) }, { 16.2, V(2.2, 7.6, 18) }, { 16.9, V(15, 21, 58) }, { 17.42, V(20, 27, 74) } },
		to = { { 16.02, V(0, 1.2, 5) }, { 16.25, V(0, 2, 2) }, { 16.9, V(0, 30, -50) }, { 17.42, V(0, 36, -70) } },
		fov = { { 16.02, 84 }, { 16.3, 72 }, { 17.42, 68 } } },
	{ from = 17.42, -- close to the floor behind him. They land before him, one after another; the first one comes; and all of it from one side, to the end
		at = { { 17.42, V(4.5, 2.6, 27) }, { 18.5, V(3.4, 3.0, 26) }, { 19.0, V(1, 3.8, 29) }, { 19.4, V(-4, 4.4, 31) }, { 19.8, V(-5.5, 3.4, 27.5) }, { 20.2, V(-9.5, 3.2, 27) }, { 20.56, V(-11, 3.8, 24) }, { 20.9, V(-10.5, 4.6, 25.5) }, { 21.24, V(-12, 3.8, 25) }, { 21.6, V(-9, 4.4, 20.5) }, { 21.95, V(-5.4, 5.0, 23.5) }, { 22.06, V(-5.2, 5.2, 24.4) }, { 22.3, V(-5.2, 4.0, 23.4) }, { 22.5, V(-10, 7, 16), V(-34, 24, -52) }, { 22.78, V(-21, 14.5, 0.5), V(-8, 4, -14) }, { 22.92, V(-21, 15, -1.2) }, { 23.62, V(-14.6, 15.6, -3.4) },
			-- (and along with him, all across the plate)
			{ 23.72, V(-17, 16.4, 1), V(-60, 2, 80) }, { 23.95, V(-31, 15, 26), V(-30, -10, 124) }, { 24.2, V(-32, 10, 52), V(14, -14, 104) }, { 24.45, V(-24, 6, 76) }, { 24.85, V(-12, 3.6, 99) }, { 25.3, V(-6.5, 3.4, 106.5) } },
		to = { { 17.42, V(0, 15, -20) }, { 18.5, V(-1, 14, -20) }, { 19.0, V(-7, 9, -6) }, { 19.4, V(-7, 7.6, 1) }, { 19.8, V(-5, 6.4, 3) }, { 20.2, V(-8.4, 6.2, 4) }, { 20.56, V(-7.6, 6.4, 3) }, { 20.9, V(-9, 6.6, 2) }, { 21.24, V(-14, 5.6, 6) }, { 21.6, V(-8, 6, 0) }, { 21.95, V(-1, 9, -12) }, { 22.08, V(0, 15, -20) }, { 22.35, V(0, 14.5, -18) }, { 22.55, V(-1, 15, -12) }, { 22.78, V(-1.4, 19.4, -11) }, { 23.62, V(-1.7, 20.9, -11.0) },
			{ 23.72, V(-3, 17.4, -1), V(0, 0, 90) }, { 23.95, V(-2, 14, 30), V(0, -12, 110) }, { 24.2, V(0, 9, 51) }, { 24.45, V(0, 4, 69) }, { 24.85, V(0, 4, 80) }, { 25.3, V(0, 9, 40) } },
		fov = { { 17.42, 70 }, { 18.5, 68 }, { 19.4, 62 }, { 20.56, 58 }, { 21.24, 56 }, { 21.95, 66 }, { 22.2, 70 }, { 22.78, 58 }, { 23.0, 53 }, { 23.62, 48 }, { 23.8, 66 }, { 24.2, 74 }, { 25.3, 62 } },
		lean = { { 17.42, 0 }, { 19.5, 0 }, { 19.9, 0.05 }, { 20.3, -0.04 }, { 20.9, 0 }, { 23.7, 0 }, { 23.95, -0.09 }, { 24.5, 0 }, { 25.3, 0 } } },
	{ from = 25.3, there = true, -- at its feet: the arms, the rings, the weight of everything
		at = { { 25.3, V(-13, 2.2, 27) }, { 25.9, V(-10.5, 2.0, 27) }, { 26.72, V(-6.5, 2.6, 27) } },
		to = { { 25.3, V(0, 20, 0) }, { 25.9, V(0, 21, 0) }, { 26.72, V(0, 21.5, 0) } },
		fov = { { 25.3, 76 }, { 25.88, 72 }, { 26.0, 78 }, { 26.72, 74 } } },
	{ from = 26.72, -- the broken ones put themselves together again
		at = { { 26.72, V(-27, 2.6, -4) }, { 27.38, V(-31, 3.4, -7) } },
		to = { { 26.72, V(-51, 9, -50) }, { 27.38, V(-51, 11, -50) } },
		fov = { { 26.72, 62 }, { 27.38, 58 } } },
	{ from = 27.38, there = true, face = true, -- the face, and the plates that close round it
		at = { { 27.38, V(5.4, -3.4, 15) }, { 28.06, V(2.2, -0.6, 10.5) } },
		to = { { 27.38, V(0, -1.6, 0) }, { 28.06, V(0, -0.2, 0) } },
		fov = { { 27.38, 54 }, { 28.06, 48 } } },
	{ from = 28.06, -- behind his shoulder, and there it stays
		at = { { 28.06, V(-5.4, 2.2, 101.4) }, { 28.7, V(-3.6, 2.9, 102.6) }, { 29.55, LAST_AT + LAST }, { 30, LAST_AT + LAST } },
		to = { { 28.06, V(0, 7.5, 70) }, { 28.7, V(0, 6.5, 74) }, { 29.55, LAST_TO + LAST }, { 30, LAST_TO + LAST } },
		fov = { { 28.06, 60 }, { 28.7, 62 }, { 29.5, 69.4 }, { 29.7, 70 }, { 30, 70 } } },
}
for _, s: any in SHOTS do
	s.at, s.to, s.fov, s.lean = F.at(s.at), F.at(s.to), F.at(s.fov), if s.lean then F.at(s.lean) else nil
end
Film.SHOTS = SHOTS
local SHAKES = { { 0.12, 0.1, 0.5 }, { 2.5, 0.5, 0.25 }, { 3.0, 0.16, 1.2 }, { 6.88, 0.7, 0.2 }, { 7.1, 1.1, 0.28 }, { 7.3, 0.5, 0.2 }, { 8.85, 0.12, 0.5 }, { 13.5, 0.4, 0.2 }, { 13.6, 1.3, 0.35 }, { 14.1, 0.5, 0.5 }, { 15.1, 0.5, 0.5 }, { 16.0, 2.0, 0.24 }, { 17.5, 1.3, 0.25 }, { 17.85, 0.9, 0.25 }, { 18.15, 0.9, 0.22 }, { 18.4, 0.9, 0.22 }, { 19.4, 0.25, 0.3 }, { 19.93, 0.9, 0.16 }, { 20.56, 1.5, 0.14 }, { 21.24, 1.2, 0.16 }, { 22.0, 0.5, 0.1 }, { 23.66, 2.4, 0.3 }, { 24.39, 1.1, 0.14 }, { 24.76, 0.6, 0.14 }, { 25.9, 1.9, 0.4 }, { 26.3, 0.5, 0.5 } }

Film.END = { cam = CFrame.lookAt(LAST_AT, LAST_TO), fov = 70, root = CF(LAST) }

-- ── the light: the gate, the hall, the dark, the hall by its own light, the place beneath ──
-- (black stone is seen by what is behind it: a pale air a hundred studs on, and a light that comes from there)
local LOOK = {
	gate = { ambient = rgb(176, 184, 208), ambientLow = rgb(112, 116, 134), ambientPower = 1.5, sun = V(0.62, 0.55, 0.62), sunColor = rgb(214, 224, 250), sunPower = 3.6, haze = rgb(56, 64, 86), fogNear = 50, fogFar = 760, exposure = 0.3 },
	hall = { ambient = rgb(168, 176, 202), ambientLow = rgb(104, 108, 128), ambientPower = 1.75, sun = V(0.5, 0.74, -0.45), sunColor = rgb(216, 226, 252), sunPower = 4.6, haze = rgb(66, 76, 102), fogNear = 50, fogFar = 660, exposure = 0.28 },
	dark = { ambient = rgb(120, 128, 164), ambientLow = rgb(64, 68, 92), ambientPower = 0.3, sun = V(0.1, 0.7, -0.7), sunColor = rgb(190, 206, 250), sunPower = 0.5, haze = rgb(20, 23, 36), fogNear = 40, fogFar = 460, exposure = 0.15 },
	wake = { ambient = rgb(156, 164, 200), ambientLow = rgb(92, 94, 122), ambientPower = 1.6, sun = V(-0.3, 0.6, -0.74), sunColor = rgb(208, 218, 252), sunPower = 4.6, haze = rgb(62, 69, 98), fogNear = 60, fogFar = 800, exposure = 0.26 },
	falls = { ambient = rgb(160, 166, 206), ambientLow = rgb(96, 94, 132), ambientPower = 1.7, sun = V(-0.3, 0.66, -0.66), sunColor = rgb(214, 224, 255), sunPower = 4.8, haze = rgb(44, 46, 74), fogNear = 90, fogFar = 1500, exposure = 0.28 },
	below = { ambient = rgb(166, 170, 208), ambientLow = rgb(108, 100, 142), ambientPower = 1.7, sun = V(-0.45, 0.66, -0.5), sunColor = rgb(226, 230, 252), sunPower = 4.6, haze = rgb(42, 42, 64), fogNear = 110, fogFar = 1500, exposure = 0.28 },
}
local WHEN: { any } = { { 0, "gate" }, { 2.6, "gate" }, { 4.6, "hall" }, { 7.95, "hall" }, { 8.0, "dark" }, { 9.4, "dark" }, { 10.7, "wake" }, { 13.55, "wake" }, { 14.0, "falls" }, { 15.3, "falls" }, { 16.0, "below" }, { 30, "below" } }

function Film.new(kit: any, o: any): any
	local low = kit.tier == "low"
	local X: any = { kit = kit, low = low, n = if low then 0.42 elseif kit.tier == "high" then 1 else 0.7, t = 0, Forms = Forms, Bodies = Bodies, HALL = CF(0, HIGH, 0) }
	X.BREAK, X.LAND, X.BACK, X.DRIVE, X.KNEEL, X.EYES, X.THERE, X.FLICK, X.SLAM, X.ARMOR, X.SCAN = 13.6, 16.0, 11.42, 7.1, 12.95, 8.85, 22.0, 23.65, 25.9, 27.6, 11.45
	X.PALE, X.WHITE, X.BLUE = rgb(206, 220, 250), rgb(242, 247, 255), rgb(150, 196, 255)
	X.Lay = o and o.Lay or require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Lay")) :: any
	X.Words = o and o.Words or require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Words")) :: any
	Forms.shapes(kit.Shapes)
	local pile, flush = Piles.new(kit, X)
	X.pile = pile

	-- bows of rings with a thin light in them; rings of pressed air
	X.BOWS = { Forms.BOW[1][1], Forms.BOW[2][1], Forms.BOW[3][1] }
	local bow, glow = {}, {}
	for i, n in { 26, 16, 22 } do
		bow[i] = pile({ mesh = "bow" .. i, n = n, mat = "Basalt", color = rgb(150, 146, 176), cast = false, fixed = true })
		glow[i] = pile({ mesh = "bow" .. i .. "Light", n = n, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	end
	function X.bow(i: number, cf: CFrame, s: any, c: Color3?, lit: number?)
		bow[i].add(cf, s, c)
		if (lit or 0) > 0.04 then
			glow[i].add(cf, s, F.mix(rgb(14, 15, 20), X.PALE, lit :: number))
		end
	end
	local hoop = pile({ mesh = "hoop", n = if low then 36 else 64, mat = "Neon", cast = false, fixed = true })
	function X.ring(cf: CFrame, w: number, thick: number, c: Color3, s: number, much: number?)
		w = min(w, 990)
		for i = 0, 2 do
			hoop.add(cf, V(w * (1 - 0.04 * i), thick * (1 + 0.5 * i), w * (1 - 0.04 * i)), c, 1 - (1 - s) ^ 1.3 * (0.4 - 0.1 * i) * (much or 1))
		end
	end
	local spark = pile({ shape = "ball", n = 8, mat = "Neon", cast = false, fixed = true })
	local dome = pile({ mesh = "dome", n = 1, mat = "Neon", color = rgb(4, 4, 7), cast = false, fixed = true })

	-- one beat of a heart, far down in the stone
	function X.pulse(t: number): number
		return F.hit(t - 4.4, 0.16) * 0.7 + F.hit(t - 4.66, 0.22) * 0.5
	end
	function X.sick(t: number): number
		return E.io(F.span(12.0, 12.5, t))
	end
	-- the time of everything that only floats: at the catch it stands still with the rest of the world
	function X.still(t: number): number
		return if t < 22.8 then t elseif t < 23.66 then 22.8 + 0.02 * (t - 22.8) else t - 0.84
	end
	local REACH_ = X.Lay.REACH - 6
	function X.onPlate(p: Vector3): boolean
		return p.X * p.X + p.Z * p.Z < REACH_ * REACH_ and X.Lay.tileAt(p.X, p.Z) ~= nil
	end

	local hall = Hall.new(X)
	X.hall = hall
	local cast = Cast.new(X)
	X.cast = cast
	-- lightning: when, from, to, how thick, how bright
	local BOLTS = {
		{ 16.6, V(-420, 320, -380), V(-300, -160, -420), 2.2, 0.35 }, { 17.2, V(380, 300, -420), V(520, -140, -300), 2.2, 0.3 },
		{ 25.9, V(60, 420, -210), V(140, -60, -170), 2.2, 1 }, { 25.98, V(-90, 430, -180), V(-190, -90, -120), 2.2, 1 }, { 26.12, V(220, 380, 20), V(190, -120, -60), 2, 0.8 }, { 26.24, V(-240, 400, 40), V(-170, -100, -10), 2, 0.8 },
		{ 26.44, V(20, 440, -320), V(-60, -80, -300), 2.4, 0.9 }, { 26.8, V(260, 400, -260), V(200, -100, -330), 2, 0.6 }, { 27.14, V(-230, 420, -300), V(-280, -90, -240), 2, 0.6 }, { 27.5, V(110, 420, -360), V(60, -120, -380), 2.4, 0.6 },
		{ 28.5, V(-330, 420, -330), V(-260, -120, -380), 2.2, 0.35 }, { 29.2, V(360, 420, -300), V(300, -120, -380), 2.2, 0.35 },
	}
	local PILLARS = {}
	for i, q in { { -96, -150 }, { 98, -156 }, { -196, -60 }, { 200, -70 }, { -46, -214 }, { 52, -222 } } do
		PILLARS[i] = { 27.9 + 0.14 * i, V(q[1], -70, q[2]), 9 + 2 * (i % 3), 460 }
	end
	local S = V(X.Lay.STAND[1], 0, X.Lay.STAND[2])
	local void = Void.new(X, { from = 13.8, slam = X.SLAM, flick = X.FLICK, bolts = BOLTS, pillars = PILLARS })
	X.void = void
	void.hit(16.0, V(0, 0, 6), 9, { chips = 26, dust = 0.45 })
	for _, g in cast.G do
		void.hit(g.lands, g.post, g.tall * 1.05, { chips = 24 })
	end
	void.hit(19.93, V(-3, 0, -9), 8, { chips = 14, arms = 5 })
	void.hit(21.25, V(-16.2, 0, 7.4), 8, { chips = 18, arms = 6, dust = 0.3 })
	void.hit(24.39, V(-1, 0, 63.5), 6, { chips = 14, arms = 5, dust = 0.5 })
	void.hit(24.77, V(-0.7, 0, 82), 4.5, { chips = 9, arms = 4, quiet = true, dust = 0.3 })
	void.hit(X.SLAM, S, 24, { chips = 30, arms = 9 })
	local signs = Signs.new(X)
	X.signs = signs
	cast.ready()

	-- ── the Hunter ──
	local hunter = Hunter.new(kit, POSES, { draw = 12.92 })
	X.hunter = hunter
	local function place(t: number): Vector3
		if t < 15.05 then
			return inHall(t) + V(0, HIGH, 0)
		elseif t < 16 then
			return falling(t)
		end
		return below(t)
	end
	X.place = place
	local function walk(t: number): (any, number)
		-- careful steps: each leg down for half of its way, the arms hardly swing
		local k = F.bump(2.6, 3.0, 6.95, 7.25, t)
		if k <= 0 then
			return nil, 0
		end
		local ph = (46 - inHall(t).Z) / 4.3 * 2 * pi
		return { ll = 27 * k * sin(ph), rl = -27 * k * sin(ph), la = -13 * k * sin(ph), ra = 13 * k * sin(ph), ty = 4 * k * sin(ph) }, k * 0.17 * abs(sin(ph))
	end
	local function body(t: number)
		local p = place(t)
		local more: any, bob = walk(t)
		more = more or {}
		if t < 15.05 then
			more.hx = (more.hx or 0) + 0.8 * sin(t * 2.1)
			more.la = (more.la or 0) + 0.8 * sin(t * 1.9)
		end
		-- (hurt: he breathes with his whole back)
		local heavy = F.bump(16.3, 17, 18.4, 19, t) + F.bump(25.6, 26.6, 28.9, 29.7, t)
		more.rx = (more.rx or 0) + 1.6 * heavy * sin(t * 6.2)
		if t >= 20.56 and t < 20.62 then
			more.ra = 1.4 * sin(t * 170)
		end
		local turn = spin(t) % 1
		local root = CF(p - V(0, bob, 0)) * A(0, yaw(t), 0) * A(turn * 2 * pi, 0, 0)
		X.P = p
		X.root = root
		hunter.at(root, t, more)
		local held = F.bump(22.6, 22.78, 23.62, 23.68, t)
		if held > 0 then
			-- (whatever he fights with: it ends between those two fingers)
			local grip, tip = hunter.grip.Position, hunter.tip
			local on = if hunter.long > 1.5 then grip:Lerp(tip, 0.74) else tip
			root += (cast.catch - on) * held
			X.P, X.root = root.Position, root
			hunter.at(root, t, more)
		end
	end

	-- ── what the Hunter's own blow looks like: white, sharp, gone ──
	local blades = pile({ mesh = "shardLine", n = 26, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local torn = { pile({ mesh = "plateA1", n = 14, mat = "Slate", color = rgb(138, 142, 158), fixed = true }), pile({ mesh = "plateA2", n = 14, mat = "Slate", color = rgb(124, 128, 144), fixed = true }) }
	local wisps = pile({ mesh = "shardLine", n = 26, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local flash = kit:emitter({ tex = "star", colors = { rgb(255, 255, 255), rgb(190, 206, 255) }, size = { { 0, 1.5 }, { 1, 0.1 } }, clear = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }, life = { 0.2, 0.55 }, speed = { 14, 52 }, spread = { 180, 180 }, drag = 2.4, accel = V(0, -26, 0), emission = 0.9, box = V(1, 1, 1) })
	local HITS: { any } = { { 20.56, V(-8.8, 6.6, 3.2), V(1, 0.35, -0.7), 1.25 }, { 21.24, V(-12.2, 4.4, 6.4), V(-1, 0.2, 0.3), 0.8 }, { 22.79, cast.catch, V(0, 0.2, 1), 0.5 } }
	local function sparks(t: number)
		for i, q in HITS do
			local u = t - q[1]
			if u >= 0 and (X.was or 0) < q[1] and u < 0.2 then
				flash.at = CF(q[2])
				flash:burst(floor(26 * q[4]))
			end
			if u > 0 and u < 0.34 then
				local k = 1 - u / 0.34
				local d = q[3].Unit
				local x = d:Cross(V(0, 1, 0.1)).Unit
				local y = d:Cross(x).Unit
				for c = 1, 8 do
					local a = c / 8 * 2 * pi + 0.5 * hs(c, i)
					local dir = (x * cos(a) + y * sin(a) + d * 0.5 * hs(c, i + 4)).Unit
					local len = (3.5 + 6 * h(c, i + 2)) * q[4] * (0.4 + 0.6 * E.out3(u / 0.12))
					local off = (0.8 + 7 * E.out(u / 0.3)) * q[4]
					blades.add(CFrame.lookAt(q[2] + dir * (off + len * 0.35), q[2] + dir * (off + len)), V(0.5 * k * q[4], 0.2 * k, len), nil, 1 - k)
				end
				spark.add(CF(q[2]), 2.6 * q[4] * (1 - E.out(u / 0.12) * 0.9) + 0.01, X.WHITE, 0.1 + 0.9 * u / 0.34)
				X.ring(F.along(q[2], q[3], V(0, 1, 0.1)), (1 + 9 * E.out3(u / 0.3)) * q[4], 0.16, X.WHITE, u / 0.34, 0.8)
			end
		end
		-- plates of its armor: they fly, turn, fall, lie there
		if t > 20.56 and t < 26.5 then
			for c = 1, 20 do
				local u = t - 20.56
				local a = h(c, 2) * 2 * pi
				local v = V(6 + 17 * h(c, 5) + cos(a) * 8, 10 + 20 * h(c, 4), -4 - 9 * h(c, 3) + sin(a) * 9)
				local y0 = 7 + 3 * hs(c, 6)
				local g = 70
				local land = (v.Y + sqrt(v.Y * v.Y + 2 * g * (y0 - 0.3))) / g
				local w = min(u, land)
				local p = V(-8.6, y0, 2.6) + V(v.X * w, v.Y * w - g / 2 * w * w, v.Z * w)
				torn[c % 2 + 1].add(CF(p) * A(w * 9 * hs(c, 7), a, w * 8 * hs(c, 8)), 1.0 + 2.1 * h(c, 9) ^ 1.5)
			end
		end
		-- it runs out of him: thin pale threads from his back and his arm
		local hurt = F.bump(24.5, 25.4, 29.3, 29.95, t)
		if hurt > 0 and hunter.limbs then
			for c = 1, 22 do
				local life = 0.7 + 0.6 * h(c, 1)
				local ph = (t / life + h(c, 2)) % 1
				local host = if c % 3 == 0 then hunter.limbs.right elseif c % 3 == 1 then hunter.limbs.torso else hunter.limbs.left
				local from = host * V(0.9 * hs(c, 3), 0.9 * hs(c, 4), 0.5 * hs(c, 5))
				local p = from + V(0.7 * sin(ph * 5 + c), ph * (2.2 + 2.4 * h(c, 6)), 0.5 * cos(ph * 4 + c))
				local d = V(0.5 * cos(ph * 5 + c), 1, -0.4 * sin(ph * 4 + c))
				wisps.add(CFrame.lookAt(p, p + d), V(0.1, 0.1, 0.5 + 0.9 * h(c, 7)) * (1 - ph * 0.6), if c % 4 == 0 then rgb(150, 120, 255) else X.PALE, 1 - hurt * 0.85 * sin(ph * pi))
			end
		end
	end

	-- ── the camera ──
	X.FACE = S + V(0, 0.93 * X.Lay.TALL.system, 0)
	local function camera(t: number)
		local shot: any = SHOTS[1]
		for _, s: any in SHOTS do
			if t >= s.from then
				shot = s
			end
		end
		local eye, look = shot.at(t), shot.to(t)
		if shot.near then
			-- (its weight: it follows a little late)
			local late = place(max(0, t - 0.05))
			local p = if t > 15.05 and t < 16.02 then X.P else X.P:Lerp(late, 0.6)
			eye, look = eye + p, look + p
		elseif shot.hall then
			eye, look = eye + V(0, HIGH, 0), look + V(0, HIGH, 0)
		elseif shot.there then
			local p = if shot.face then X.FACE else S
			eye, look = eye + p, look + p
		end
		local s = 0
		for _, k in SHAKES do
			if t >= k[1] then
				s += k[2] * exp(-(t - k[1]) / k[3])
			end
		end
		-- (the catch: not even the hand that holds the camera moves)
		local still = 1 - F.bump(22.8, 22.86, 23.6, 23.65, t)
		local calm = still * (1 - E.io(F.span(29.3, 29.7, t)))
		s *= calm
		local hold = 0.05 * calm
		local n = V(math.noise(t * 14, 1), math.noise(t * 14, 2), math.noise(t * 14, 3)) * s * 1.1 + V(math.noise(t * 0.9, 4), math.noise(t * 0.9, 5), math.noise(t * 0.9, 6)) * hold * 6
		local cf = CFrame.lookAt(eye + n, look + n * 0.4)
		local lean = (if shot.lean then shot.lean(t) else 0) + 0.02 * s * math.noise(t * 12, 9)
		cf *= A(0, 0, lean)
		kit:cam(cf, shot.fov(t))
		X.cam, X.eye = cf, cf.Position
	end

	-- ── air ── wide soft sheets of pale haze between what is near and what is far: dark shapes stand out before them
	local sheets = {}
	for i = 1, if low then 5 else 7 do
		sheets[i] = kit:beam({ emission = 0.35, fade = 0.3 })
	end
	local function mists(t: number)
		for i, b in sheets do
			local k, p, wide, high, c
			if t < 16 then
				local z = ({ -88, -150, -222, -300, -380, -196, -60 })[i]
				local wakes = t > 9.5
				if wakes then
					z = -262 - 34 * i
				end
				p, wide, high = V((if i % 2 == 0 then 30 else -30) + 8 * sin(t * 0.15 + i), HIGH + (if wakes then 128 else 34) + 7 * i, z), 620 + 40 * i, (if wakes then 250 else 130) + 24 * i
				c = rgb(120, 140, 184)
				k = 0.095 * (0.45 * F.bump(2.6, 3.6, 7.94, 8.0, t) + 0.55 * F.bump(2.6, 3.6, 7.94, 8.0, t) * (1 - 0.1 * i) + 2.6 * F.bump(9.7, 11.0, 14, 15.2, t) + 0.16 * F.bump(7.95, 8.02, 9.5, 11, t))
			else
				local a = -0.5 + i * 0.9
				p = X.eye + V(sin(a) * 760, -60 + 50 * hs(i, 3), -cos(a) * 760)
				p = V(p.X, 30 + 50 * hs(i, 3), p.Z)
				wide, high, c, k = 900, 260 + 60 * (i % 3), if i % 3 == 0 then rgb(110, 92, 180) else rgb(96, 108, 168), 0.15 + 0.1 * (void.flash or 0)
			end
			if k > 0.01 then
				local across = if t < 16 then V(1, 0, 0) else ((p - X.eye) * V(1, 0, 1)).Unit:Cross(V(0, 1, 0))
				b:set(p - across * wide / 2, p + across * wide / 2, V(0, 0, 0), V(0, 0, 0), high, high, c, 1 - k)
			else
				b:off()
			end
		end
	end

	-- nothing between the lens and him: what floats there is pushed aside, as far as it is large
	function X.aside(p: Vector3, size: number, k: number): Vector3
		local a = X.eye
		local d = X.P - a
		local s = math.clamp((p - a):Dot(d) / max(1, d:Dot(d)), -0.15, 1)
		local off = p - (a + d * s)
		local r, need = off.Magnitude, 2.6 + 0.75 * size + 2 * (1 - s)
		if r >= need or k <= 0 then
			return p
		end
		return p + (if r > 0.01 then off / r else V(1, 0, 0)) * (need - r) * k
	end

	-- ── the light ──
	local key, rim, glare = kit:light(), kit:light(), kit:light()
	local lamp = { kit:beam({ emission = 0.7, fade = 0.4 }), kit:beam({ emission = 0.7, fade = 0.4 }) }
	local state: any = {}
	local function light(t: number)
		local i = 1
		while WHEN[i + 1] and WHEN[i + 1][1] <= t do
			i += 1
		end
		local a: any, b: any = LOOK[WHEN[i][2]], LOOK[(WHEN[i + 1] or WHEN[i])[2]]
		local k = if WHEN[i + 1] then E.io(F.span(WHEN[i][1], WHEN[i + 1][1], t)) else 0
		for name, x in a do
			local y = b[name]
			state[name] = if typeof(x) == "Color3" then F.mix(x, y, k) else x + (y - x) * k
		end
		state.sun = state.sun.Unit
		local flashes = (void.flash or 0)
		local white = 0.9 * F.hit(t - 20.56, 0.05) + 0.5 * F.hit(t - 21.24, 0.04) + 0.3 * F.hit(t - 22.0, 0.05) + 1.0 * F.hit(t - X.FLICK, 0.06) + 0.35 * F.hit(t - X.SLAM, 0.12) + 0.5 * F.hit(t - 16.0, 0.05)
		-- (the stillness: the color goes out of the world)
		local hush = F.bump(22.79, 22.86, 23.6, 23.66, t)
		state.exposure += 0.85 * white + 0.35 * flashes + 0.12 * hush
		state.ambientPower += 0.3 * flashes
		state.saturation = 0.04 - 0.5 * hush
		state.contrast = 0.03 + 0.05 * hush
		state.bright = 0.1 * white
		state.bloom = 0.5 + 0.7 * white + 0.25 * flashes
		state.fog = { state.fogNear, state.fogFar }
		state.top, state.horizon, state.below = state.haze, state.haze, state.haze
		state.clouds, state.stars = 0, 0
		state.focus = X.P
		state.shadow = if t < 2.6 then 130 elseif t < 8 then 150 elseif t < 16 then 190 elseif t < 19 then 150 elseif t < 23.6 then 46 else 150
		state.clock, state.latitude = 11.2, 18
		state.air = { 0.28, 0, 0.9, 0 }
		kit:env(state)
		-- (far off: pale along the edge of the world, black over and under it)
		local void_ = F.span(13.6, 14, t)
		-- (while he falls, the pale edge of the world is under him)
		dome.add(CF(X.eye) * A(1.25 * (if t < 16.02 then E.io(F.span(13.8, 14.8, t)) else 0), 0, 0), V(960, 960, 960), F.mix(state.haze, rgb(38, 38, 60), void_))
		mists(t)
		-- the lamp over him, which never goes out; a rim from behind, so that he stands off the stone
		local P = X.P
		local dark = F.bump(7.98, 8.02, 10.4, 11.4, t)
		local hallway = if t < 16 then 1 else 0
		key:set(P + V(1.5, 9 + 2 * dark, 2), rgb(226, 234, 255), 0.55 + 0.75 * dark + 0.5 * (1 - hallway), 26)
		local toCam = (X.eye - P) * V(1, 0, 1)
		toCam = if toCam.Magnitude > 0.1 then toCam.Unit else V(0, 0, 1)
		rim:set(P - toCam * 5.5 + V(toCam.Z, 0, -toCam.X) * 3 + V(0, 4, 0), rgb(176, 186, 255), 0.75 * (1 - 0.55 * dark) + 0.35 * F.bump(25, 26, 29.5, 30, t), 18)
		if t < 8 then
			-- the light of the signs on the stone in front of him
			if t > 6.3 and t < 7.0 then
				glare:set(V(-4, HIGH + 24, -4), rgb(190, 206, 255), 2.6, 60) -- (what the doors shut out is lit from in here)
			else
				glare:set(V(0, HIGH + 12 + 30 * F.span(0, 2.4, t), 40), rgb(150, 190, 255), 0.9 * F.bump(0.1, 1.6, 3.6, 5.2, t), 60)
			end
		elseif t > 11.4 and t < 13.7 then
			glare:set(P + V(0, 0.5, 0) + toCam * 3.4, rgb(196, 206, 255), 0.26 * F.bump(11.45, 11.8, 13.3, 13.65, t), 16)
		elseif t > 20.5 and t < 24 then
			local q = if t < 21.2 then HITS[1] elseif t < 22.5 then HITS[2] else HITS[3]
			glare:set(q[2], X.WHITE, 1.5 * q[4] * F.hit(t - q[1], 0.09) + (if t > X.FLICK then 3 * F.hit(t - X.FLICK, 0.15) else 0), 40)
		elseif t > 25.9 then
			glare:set(S + V(0, 40, -16), rgb(206, 212, 255), 0.9 * E.io(F.span(25.9, 26.8, t)), 60)
		else
			glare:off()
		end
		if dark > 0.02 then
			lamp[1]:set(P + V(2, 90, 4), P + V(0, -14, 0), V(0, 0, 0), V(0, 0, 0), 2, 24, rgb(196, 210, 250), 1 - 0.05 * dark)
			lamp[2]:set(P + V(2, 90, 4), P + V(0, -14, 0), V(0, 0, 0), V(0, 0, 0), 1, 10, rgb(220, 230, 255), 1 - 0.045 * dark)
		else
			lamp[1]:off()
			lamp[2]:off()
		end
	end

	-- ── what it writes ──
	local W = X.Words
	local STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "luck" }
	local facts = kit.facts or {}
	local stats = {}
	for i, k in STATS do
		-- (his own numbers; where nobody told them, a number it makes up itself)
		local v = tonumber(facts[k]) or floor(60 + 340 * h(i, 77))
		stats[i] = { text = (if k == "willpower" then "MANA" else string.upper(k)) .. "   " .. floor(v), from = 11.5 + 0.035 * i, kind = "stat" }
	end
	local found = { { text = W.FOUND[1], from = 12.2, kind = "line" }, { text = W.FOUND[2], from = 12.75, kind = "line" } }
	local title = { { text = W.NAME, from = 28.35, kind = "head" }, { text = W.TITLE, from = 28.6, kind = "line" }, { text = table.concat(W.THREAT, " "), from = 29.0, kind = "line" } }
	local function page(t: number)
		local list = {}
		if t > 11.5 and t < 12.5 then
			table.insert(list, { lines = stats, t = t, leaves = 12.22, x = 0.07, y = 0.42, side = "left", plain = true, rot = 1.1 * F.span(11.98, 12.25, t) })
		end
		if t > 12.2 and t < 13.9 then
			table.insert(list, { lines = found, t = t, leaves = 13.5, x = 0.73, y = 0.22 })
		end
		if t > 28.3 then
			-- (beside it, never before it; it stands a moment longer, over the first step of the fight)
			table.insert(list, { lines = title, t = t, leaves = 30.4, x = 0.235, y = 0.3, rot = 0.8 * F.hit(t - 29.62, 0.05) })
		end
		kit:panel(list, if t > 28.3 then 0.7 else nil)
	end

	local cuts = {}
	for i = 2, #SHOTS do
		cuts[i - 1] = SHOTS[i].from
	end
	local film: any = { length = Film.LENGTH, beats = Film.beats, cuts = cuts, X = X, END = Film.END }
	function film.at(t: number)
		X.t = t
		body(t)
		camera(t)
		cast.at(t)
		hall.at(t)
		void.at(t)
		signs.at(t)
		sparks(t)
		light(t)
		page(t)
		X.was = t
		flush()
	end
	function film.trial(): number
		-- (its two heaviest moments: how long this computer needs for the sums)
		local clock = os.clock()
		film.at(14.4)
		film.at(26.3)
		local cost = (os.clock() - clock) / 2
		X.was = 0
		film.at(0)
		return cost
	end
	return film
end
return Film
