--!native
--!optimize 2
--[[
	THE DUNGEON BENEATH, the opening film (client/Films; the owner's text: docs/films/DUNGEON_BENEATH.txt). A
	gate, a cathedral of black stone, watchers that turn their heads, THE SYSTEM, the floor that breaks, the plate beneath,
	the first blows, two fingers on a blade; and then the fight, from where the camera stands.
	This file: the clock of it all, the Hunter, the camera, the light. Beside it: Stage (what all three films down here
	share), Hall (the cathedral), Void (the plate and what floats round it), Cast (who is in it), Signs (thin lines, rings,
	the wave, the armor), Forms (the shapes).

		Film.new(kit, o) -> film     film.at(t), film.length, film.beats
		Film.END = { cam, fov, root }     the last picture: the camera as seen from the Hunter's root, its lens, and where
		                                  the Hunter stands (Beneath/Lay.START), so the game's own camera takes over there
	Places are the arena's own (Beneath/Lay); the cathedral stands HIGH studs over it.
]]
local Films = script.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Hunter = require(Films:WaitForChild("Hunter"))
local Stage = require(script:WaitForChild("Stage"))
local Hall = require(script:WaitForChild("Hall"))
local Void = require(script:WaitForChild("Void"))
local Cast = require(script:WaitForChild("Cast"))
local Signs = require(script:WaitForChild("Signs"))
local Clash = require(script:WaitForChild("Clash"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, floor, rad, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.floor, math.rad, math.exp, math.sqrt
local E, h, hs = F.ease, F.h, F.hs

local Film: any = {}
-- (the owner's beats, and the smaller ones between them)
Film.beats = {
	{ 0.12, "locks" }, { 1.1, "climb" }, { 2.5, "unlock" }, { 3.1, "doors" }, { 4.4, "pulse" }, { 5.35, "watch" }, { 6.35, "bar" }, { 6.86, "barred" }, { 7.1, "drive" }, { 7.5, "reach" },
	{ 8.0, "dark" }, { 8.85, "eyes" }, { 9.3, "rise" }, { 9.7, "rings" }, { 11.0, "hand" }, { 11.45, "scan" }, { 12.05, "corrupt" }, { 12.2, "found" }, { 12.75, "trial" }, { 12.95, "kneel" },
	{ 13.5, "close" }, { 13.6, "shatter" }, { 15.05, "fall" }, { 16.0, "land" }, { 16.5, "descend" }, { 17.5, "guard1" }, { 17.85, "guard2" }, { 18.15, "guard3" }, { 18.4, "guard4" },
}
-- (how it goes on after the first fight; the whole film is longer by what that fight takes)
local AFTER = {
	{ 25.3, "arms" }, { 25.9, "weight" }, { 26.1, "rebuild" }, { 27.2, "armor" }, { 28.0, "stand" }, { 28.35, "title" }, { 29.9, "fight" },
}
local LATER = Clash.FROM + Clash.LONG - 25.3
Film.LATER, Film.LENGTH = LATER, 30 + LATER
for _, q in Clash.BEATS do
	table.insert(Film.beats, q)
end
for _, q in AFTER do
	table.insert(Film.beats, { q[1] + LATER, q[2] })
end
local CAUGHT, FREED = Clash.start("catch") + 0.08, Clash.start("catch") + 1.2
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
	{ 16.0, V(0, 1.72, 6), V(0, -3, 0) }, { 16.1, V(0, 1.5, 6) }, { 17.3, V(0, 1.56, 6) }, { 18.3, V(0, 1.7, 6) }, { 18.95, V(0, 2.85, 6) },
	-- (the first fight: System/Clash. Then: on a knee at the rim, until the weight of everything comes down on him)
	{ 25.2, V(0, 1.85, 91.6) }, { 25.88, V(0, 1.8, 91.6) }, { 25.98, V(0, 0.66, 92) }, { 26.6, V(0, 0.8, 92) }, { 27.6, V(0, 0.92, 92) }, { 28.15, V(0, 1.45, 92) }, { 28.6, V(0, 1.62, 92) }, { 29.3, V(0, 2.75, 92) }, { 29.7, V(0, 3, 92) }, { 30, V(0, 3, 92) },
})
-- (how far he has turned over backwards, head over heels, in turns)
local spin = F.at({ { 14.0, 0 }, { 15.0, 0.06 }, { 15.4, 0.02 }, { 16, 0 }, { 25.88, 0 }, { 25.98, -0.235 }, { 27.7, -0.23 }, { 28.15, -0.14 }, { 28.6, -0.045 }, { 29.2, -0.01 }, { 29.6, 0 }, { 30, 0 } })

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
local KNEE = { rx = -28, ty = 6, la = 74, lc = -18, ra = 74, rc = -14, ll = 94, rl = -16, lo = 9, ro = 8, hx = 26, wx = 122 } -- (as the first fight leaves him: both hands on a weapon that stands in the floor)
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
	{ 18.95, GUARD },
	{ 25.2, KNEE }, { 25.7, like(KNEE, { hx = 32 }) }, { 25.88, like(KNEE, { rx = -24, hx = 34, ls = 12 }) }, { 25.97, like(FLAT, { hx = -4, ls = 40, rs = 44 }) }, { 26.6, like(FLAT, { hx = 30 }) }, { 27.6, like(FLAT, { hx = 42, la = 128, ra = 136 }) },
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
	{ from = 17.42, -- close to the floor behind him. They land before him, one after another
		at = { { 17.42, V(4.5, 2.6, 27) }, { 18.5, V(3.4, 3.0, 26) }, { 19.0, V(2.4, 3.2, 25.4) } },
		to = { { 17.42, V(0, 15, -20) }, { 18.5, V(-1, 14, -20) }, { 19.0, V(-1.4, 13, -20) } },
		fov = { { 17.42, 70 }, { 18.5, 68 }, { 19.0, 66 } } },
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
local _, CUTS = Stage.shots(SHOTS)
Film.SHOTS = SHOTS
local SHAKES = { { 0.12, 0.1, 0.5 }, { 2.5, 0.5, 0.25 }, { 3.0, 0.16, 1.2 }, { 6.88, 0.7, 0.2 }, { 7.1, 1.1, 0.28 }, { 7.3, 0.5, 0.2 }, { 8.85, 0.12, 0.5 }, { 13.5, 0.4, 0.2 }, { 13.6, 1.3, 0.35 }, { 14.1, 0.5, 0.5 }, { 15.1, 0.5, 0.5 }, { 16.0, 2.0, 0.24 }, { 17.5, 1.3, 0.25 }, { 17.85, 0.9, 0.25 }, { 18.15, 0.9, 0.22 }, { 18.4, 0.9, 0.22 }, { 25.9, 1.9, 0.4 }, { 26.3, 0.5, 0.5 } }

Film.END = { cam = CFrame.lookAt(LAST_AT, LAST_TO), fov = 70, root = CF(LAST) }

-- ── the light: the gate, the hall, the dark, the hall by its own light, the place beneath ──
-- (black stone is seen by what is behind it: a pale air a hundred studs on, and a light that comes from there)
local LOOK = {
	gate = { ambient = rgb(176, 184, 208), ambientLow = rgb(112, 116, 134), ambientPower = 1.5, sun = V(0.62, 0.55, 0.62), sunColor = rgb(214, 224, 250), sunPower = 3.6, haze = rgb(56, 64, 86), fogNear = 50, fogFar = 760, exposure = 0.33 },
	hall = { ambient = rgb(168, 176, 202), ambientLow = rgb(104, 108, 128), ambientPower = 1.75, sun = V(0.5, 0.74, -0.45), sunColor = rgb(216, 226, 252), sunPower = 4.6, haze = rgb(66, 76, 102), fogNear = 50, fogFar = 660, exposure = 0.3 },
	dark = { ambient = rgb(120, 128, 164), ambientLow = rgb(64, 68, 92), ambientPower = 0.3, sun = V(0.1, 0.7, -0.7), sunColor = rgb(190, 206, 250), sunPower = 0.5, haze = rgb(20, 23, 36), fogNear = 40, fogFar = 460, exposure = 0.18 },
	wake = { ambient = rgb(156, 164, 200), ambientLow = rgb(92, 94, 122), ambientPower = 1.6, sun = V(-0.3, 0.6, -0.74), sunColor = rgb(208, 218, 252), sunPower = 4.6, haze = rgb(62, 69, 98), fogNear = 60, fogFar = 800, exposure = 0.3 },
	falls = { ambient = rgb(160, 166, 206), ambientLow = rgb(96, 94, 132), ambientPower = 1.7, sun = V(-0.3, 0.66, -0.66), sunColor = rgb(214, 224, 255), sunPower = 4.8, haze = rgb(44, 46, 74), fogNear = 90, fogFar = 1500, exposure = 0.28 },
	below = { ambient = rgb(166, 170, 208), ambientLow = rgb(108, 100, 142), ambientPower = 1.7, sun = V(-0.45, 0.66, -0.5), sunColor = rgb(226, 230, 252), sunPower = 4.6, haze = rgb(42, 42, 64), fogNear = 110, fogFar = 1500, exposure = 0.28 },
	-- (the first fight: a dark place, and one strong light from behind: what is fought over stands out before it)
	duel = { ambient = rgb(146, 144, 176), ambientLow = rgb(84, 76, 110), ambientPower = 1.5, sun = V(-0.45, 0.5, -0.74), sunColor = rgb(222, 228, 255), sunPower = 6.4, haze = rgb(42, 40, 60), fogNear = 50, fogFar = 760, exposure = 0.34 },
}
local WHEN: { any } = { { 0, "gate" }, { 2.6, "gate" }, { 4.6, "hall" }, { 7.95, "hall" }, { 8.0, "dark" }, { 9.4, "dark" }, { 10.7, "wake" }, { 13.55, "wake" }, { 14.0, "falls" }, { 15.3, "falls" }, { 16.0, "below" }, { 30, "below" } }

function Film.new(kit: any, o: any): any
	local X = Stage.new(kit, o)
	local low, pile, spark, dome = X.low, X.pile, X.spark, X.dome
	X.HALL = CF(0, HIGH, 0)
	X.BREAK, X.LAND, X.BACK, X.DRIVE, X.KNEEL, X.EYES, X.SLAM, X.ARMOR, X.SCAN = 13.6, 16.0, 11.42, 7.1, 12.95, 8.85, 25.9, 27.6, 11.45
	X.LOOK = LOOK

	-- one beat of a heart, far down in the stone
	function X.pulse(t: number): number
		return F.hit(t - 4.4, 0.16) * 0.7 + F.hit(t - 4.66, 0.22) * 0.5
	end
	function X.sick(t: number): number
		return E.io(F.span(12.0, 12.5, t))
	end
	-- the time of everything that only floats: at the catch it stands still with the rest of the world
	function X.still(t: number): number
		return if t < CAUGHT then t elseif t < FREED then CAUGHT + 0.02 * (t - CAUGHT) else t - 0.98 * (FREED - CAUGHT)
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
	for i = 3, #BOLTS do
		BOLTS[i][1] += LATER
	end
	for _, q in Clash.BOLTS do
		table.insert(BOLTS, q)
	end
	local PILLARS = {}
	for i, q in { { -96, -150 }, { 98, -156 }, { -196, -60 }, { 200, -70 }, { -46, -214 }, { 52, -222 } } do
		PILLARS[i] = { 27.9 + LATER + 0.14 * i, V(q[1], -70, q[2]), 9 + 2 * (i % 3), 460 }
	end
	local S = V(X.Lay.STAND[1], 0, X.Lay.STAND[2])
	local void = Void.new(X, { from = 13.8, slam = X.SLAM + LATER, bolts = BOLTS, pillars = PILLARS })
	X.void = void
	void.hit(16.0, V(0, 0, 6), 9, { chips = 26, dust = 0.45 })
	for _, g in cast.G do
		void.hit(g.lands, g.post, g.tall * 1.05, { chips = 24 })
	end
	void.hit(X.SLAM + LATER, S, 24, { chips = 30, arms = 9 })
	local signs = Signs.new(X)
	X.signs = signs
	cast.ready()
	local key, rim, glare = kit:light(), kit:light(), kit:light()
	X.key, X.rim = key, rim
	local clash = Clash.new(X)
	X.clash = clash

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
		local turn = spin(t) % 1
		local root = CF(p - V(0, bob, 0)) * A(turn * 2 * pi, 0, 0)
		X.P = p
		X.root = root
		hunter.at(root, t, more)
	end

	-- ── it runs out of him: thin pale threads from his back and his arm ──
	local wisps = pile({ mesh = "shardLine", n = 26, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local function hurts(t: number)
		local hurt = F.bump(24.5, 25.2, 29.3, 29.95, t)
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
		local calm = 1 - E.io(F.span(29.3, 29.7, t))
		X.shoot(SHOTS, SHAKES, t, { calm = calm, from = function(shot: any): Vector3?
			if shot.near then
				-- (its weight: it follows a little late)
				return if t > 15.05 and t < 16.02 then X.P else X.P:Lerp(place(max(0, t - 0.05)), 0.6)
			end
			return if shot.hall then V(0, HIGH, 0) elseif shot.there then (if shot.face then X.FACE else S) else nil
		end })
	end

	-- ── air ── wide soft sheets of pale haze between what is near and what is far: dark shapes stand out before them
	local function mists(t: number)
		if t >= 16 then
			X.haze(t, 0.15 + 0.1 * (void.flash or 0))
			return
		end
		for i = 1, X.SHEETS do
			-- (when it wakes they draw back from before the watchers to behind them: slowly, never from one picture to the next)
			local w = E.io(F.span(9.1, 10.6, t))
			local z = F.lerp(({ -88, -150, -222, -300, -380, -196, -60 })[i], -262 - 34 * i, w)
			local p, wide = V((if i % 2 == 0 then 30 else -30) + 8 * sin(t * 0.15 + i), HIGH + F.lerp(34, 128, w) + 7 * i, z), 620 + 40 * i
			local k = 0.095 * (0.45 * F.bump(2.6, 3.6, 7.94, 8.0, t) + 0.55 * F.bump(2.6, 3.6, 7.94, 8.0, t) * (1 - 0.1 * i) + 2.6 * F.bump(9.7, 11.0, 14, 15.2, t) + 0.16 * F.bump(7.95, 8.02, 9.5, 11, t))
			X.sheet(i, p - V(wide / 2, 0, 0), p + V(wide / 2, 0, 0), F.lerp(130, 250, w) + 24 * i, rgb(120, 140, 184), k)
		end
	end

	-- ── the light ──
	local lamp = { kit:beam({ emission = 0.7, fade = 0.4 }), kit:beam({ emission = 0.7, fade = 0.4 }) }
	local function light(t: number)
		local state = X.light(LOOK, WHEN, t)
		local flashes = (void.flash or 0)
		local white = 0.35 * F.hit(t - X.SLAM, 0.12) + 0.5 * F.hit(t - 16.0, 0.05)
		state.exposure += 0.85 * white + 0.35 * flashes
		state.ambientPower += 0.3 * flashes
		state.saturation = 0.04
		state.contrast = 0.03
		state.bright = 0.1 * white
		state.bloom = 0.5 + 0.7 * white + 0.25 * flashes
		state.focus = X.P
		state.shadow = if t < 2.6 then 130 elseif t < 8 then 150 elseif t < 16 then 190 else 150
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
		-- (while it is weighed he is seen from the front, and the doors are close behind him: no spot of light on them)
		rim:set(P - toCam * 5.5 + V(toCam.Z, 0, -toCam.X) * 3 + V(0, 4, 0), rgb(176, 186, 255), 0.75 * (1 - 0.55 * dark) * (1 - 0.75 * F.bump(11.4, 11.42, 12.94, 12.96, t)) + 0.35 * F.bump(25, 26, 29.5, 30, t), 18)
		if t < 8 then
			-- the light of the signs on the stone in front of him
			if t > 6.3 and t < 7.0 then
				glare:set(V(-4, HIGH + 24, -4), rgb(190, 206, 255), 2.6, 60) -- (what the doors shut out is lit from in here)
			else
				glare:set(V(0, HIGH + 12 + 30 * F.span(0, 2.4, t), 40), rgb(150, 190, 255), 0.9 * F.bump(0.1, 1.6, 3.6, 5.2, t), 60)
			end
		elseif t > 11.4 and t < 13.7 then
			glare:set(P + V(0, 0.5, 0) + toCam * 3.4, rgb(196, 206, 255), 0.26 * F.bump(11.45, 11.8, 13.3, 13.65, t), 16)
		elseif t > 25.2 and t < 26.88 then
			-- (it throws its arms open: black before a black sky, it is lit from the front)
			glare:set(S + V(-15, 30, 27), rgb(214, 216, 250), 4.8 * F.span(25.2, 25.5, t), 60)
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

	-- (every cut there is: its own, and the first fight's)
	local cuts = table.clone(clash.cuts)
	for _, at in CUTS do
		table.insert(cuts, if at < clash.from then at else at + LATER)
	end
	table.sort(cuts)
	local film: any = { length = Film.LENGTH, beats = Film.beats, cuts = cuts, X = X, END = Film.END }
	-- (t: the film's own seconds. What comes after the first fight is told in the seconds it would have without it)
	function film.at(t: number)
		if t >= clash.from and t < clash.to then
			X.t = t
			clash.at(t)
			void.at(t)
			page(0)
		else
			local o = if t < clash.from then t else t - LATER
			X.t = o
			clash.off()
			body(o)
			camera(o)
			cast.at(o)
			hall.at(o)
			void.at(t)
			signs.at(o)
			hurts(o)
			light(o)
			page(o)
		end
		X.was = t
		X.flush()
	end
	function film.trial(): number
		-- (its heaviest moments: how long this computer needs for the sums)
		local clock = os.clock()
		film.at(14.4)
		film.at(Clash.start("through") + 1.1)
		film.at(26.3 + LATER)
		local cost = (os.clock() - clock) / 3
		X.was = 0
		film.at(0)
		return cost
	end
	return film
end
return Film
