--!native
--!optimize 2
--[[
	THE OPENING IN SEVEN SECONDS (client/Films, film "bridge"; the owner's text: docs/films/OPENING_BRIDGE.txt, who builds
	what: docs/OPENING_SEVEN.md). This is its director: the clock with its one slow moment, every movement of the Hunter,
	the lens, the light from moment to moment, and all parts put together. Where things stand and when what happens: Plan.

		Film.new(kit) -> film     film.at(T), film.length, film.beats (one for every key of Plan.T)

	ONE UNBROKEN ACTION. The lens is carried from the first picture to the tear and through it: there is one cut, on the
	skin of the tear, and on both sides of it he hangs in the same place of the picture (behind it everything is moved by
	`SHIFT`, he and the lens alike, and nothing else changes). Every move has its coil, and ends in the coil of the next.
	What is told from the Hunter moves with `follow`, his own path with its corners rounded: he bursts away from the lens
	and the lens catches up.
	t is the picture's own time (Plan.time: slow after the cut), T the clock's.
]]
local Films = script.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Hunter = require(Films:WaitForChild("Hunter"))
local Piles = require(Films:WaitForChild("Piles"))
local Plan = require(script:WaitForChild("Plan"))
local Place = require(script:WaitForChild("Place"))
local Beast = require(script:WaitForChild("Beast"))
local Tear = require(script:WaitForChild("Tear"))
local Beyond = require(script:WaitForChild("Beyond"))
local Cut = require(script:WaitForChild("Cut"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, rad, exp, max, min = math.sin, math.cos, math.pi, math.rad, math.exp, math.max, math.min
local E = F.ease
local K = Plan.T

local Film: any = { LENGTH = Plan.LENGTH, beats = {} }
for name, when in K do
	table.insert(Film.beats, { when, name })
end
table.sort(Film.beats, function(a, b)
	return if a[1] == b[1] then a[2] < b[2] else a[1] < b[1]
end)
-- (the one cut: the skin of the tear)
local CUTS = { K.inside }

-- ── where he is: { time, his middle, how fast } ──
local W = Plan.HAND.wrist
local PATH = F.at({
	{ 0, V(0.4, 3, 2.9), V(0, 0, -10) }, { 0.3, V(0, 2.95, 0.15), V(0, 0, -2) }, { 0.44, V(0, 2.75, 0) }, { 0.56, V(-0.1, 2.5, 0.5), V(0, -1, 7) }, { 0.74, V(-0.5, 2.5, 2), V(-1, 0, 4) }, { 0.98, V(-0.7, 2.55, 2.4) },
	-- (it strikes the road where he stood: back, and down)
	{ 1.1, V(-0.7, 2.2, 2.5) }, { 1.22, V(-0.9, 2.0, 2.6), V(-4, 2, 4) }, { 1.28, V(-1.5, 2.7, 3.4), V(-15, 13, 17) }, { 1.42, V(-3.6, 3.7, 5.8), V(-12, 0, 16) }, { 1.54, V(-4.7, 2.2, 7.6), V(-6, -9, 10) }, { 1.68, V(-5.2, 1.8, 8.6), V(-1, 0, 3) },
	{ 1.95, V(-5.3, 1.95, 8.9) }, { 2.3, V(-5.1, 2.1, 8.7) }, { 2.5, V(-5.1, 1.75, 9.3), V(0, -1, 2) }, { 2.6, V(-5.0, 1.6, 9.45), V(0, 0, -4) },
	-- (off, under its claws, along under its arm)
	{ 2.7, V(-4.6, 1.75, 6.6), V(6, 1, -56) }, { 2.86, V(-3.7, 1.45, -3), V(4, 0, -60) }, { 3.0, V(-3.5, 1.75, -10.9), V(-2, 5, -52) }, { 3.1, V(-3.7, 2.6, -15.8), V(-3, 2, -46) }, { 3.33, V(-4.5, 2.15, -26), V(0, -3, -40) },
	{ 3.4, V(-4.3, 2.7, -28.4), V(9, 30, -26) }, { K.hit, W + V(-3.5, -10.5, 9), V(10, 14, -12) },
	-- (the cut carries him past; its blow throws him back)
	{ 4.06, V(2.4, 15.2, -38), V(4, 9, -2) }, { K.blast, V(2.6, 16.1, -37.2), V(-8, 1, 22) }, { 4.5, V(-0.6, 11.6, -32), V(-12, -32, 16) }, { K.land, V(-3.2, 2.3, -28.6), V(-6, -34, 18) },
	{ 4.8, V(-3.4, 1.55, -27.3), V(-3, 0, 19) }, { 4.96, V(-3.7, 1.75, -25), V(-1, 0, 8) }, { 5.08, V(-3.7, 1.55, -24.6), V(1, 0, -2) },
	{ K.off, V(-3.5, 1.75, -25.2), V(7, 10, -44) }, { 5.28, V(-1.6, 6.4, -38.4), V(13, 30, -116) }, { K.dive, V(1.2, 11.6, -66), V(8, 12, -118) },
	-- (behind it: as if the road went on)
	{ 5.58, V(1.6, 12.1, -74), V(4, 2, -84) }, { 5.8, V(2.0, 12.0, -89), V(0, -3, -58) }, { 6.05, V(1.6, 11.4, -102.5), V(-2, -1, -50) }, { 6.3, V(1.4, 11.2, -114), V(0, 0, -46) }, { 7, V(1.4, 11.2, -142) },
})
local SHIFT = Plan.BEYOND - V(1.2, 11.6, -66)
-- his own front, in degrees: 0 looks down the road, more is to his left
local YAW = F.at({
	{ 0, 14 }, { 0.3, 5 }, { 0.56, -5 }, { 0.8, -9 }, { 1.1, -6 }, { 1.5, -14 }, { 1.9, -6 }, { 2.24, 6 }, { 2.5, 10 }, { 2.7, 0 }, { 2.88, -4 }, { 3.08, 4 }, { 3.3, -12 }, { 3.42, -28 },
	{ K.turn, -50 }, { 3.7, 30, 1120 }, { K.hit, 316, 1060 }, { K.blast, 575, 600 }, { 4.5, 690, 260 }, { K.land, 722, 30 }, { 5.06, 724 }, { K.off, 720 }, { 5.3, 713 }, { 7, 713 },
})
-- how far the axis he turns about leans, and to which side: the blade comes from low behind him and goes up through the wrist
local LEAN = F.at({ { 3.44, 0 }, { 3.72, 34 }, { K.hit, 42 }, { K.blast, 30 }, { 4.56, 0 } })
local LEAN_TO = -118
-- (and about his own length, in the tunnel)
local ROLL = F.at({ { K.dive, 0 }, { 5.8, 70 }, { 6.06, 250 }, { 6.24, 352 }, { 6.5, 360 } })

-- ── the body, in the picture's own time ──
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local HILT = { rx = -19, ty = -22, ll = 42, rl = -34, lo = 8, ro = 10, la = 40, ls = 34, ra = 172, rs = 12, hx = 20, hy = 20 } -- (low, his hand at the hilt)
local COIL = { rx = -44, ty = -44, ll = 74, rl = -34, lo = 8, ro = 10, la = 62, lc = 24, ls = 8, ra = -36, rs = 34, wx = 54, hx = 30, hy = 50 }
local SKID = { rx = -40, ty = -12, ll = 92, rl = -42, lo = 12, ro = 14, la = 78, ls = 12, ra = -22, rs = 62, wx = 52, hx = 38, hy = 6 }
local DIVE = { rx = -76, ty = -14, ll = 12, rl = -16, lo = 5, ro = 6, la = 150, ls = 12, ra = -14, rs = 14, wx = 82, hx = 44 }
local POSES = {
	{ 0, { rx = -5, ll = 27, rl = -25, la = -22, ra = 24, hy = 26, hx = 4 } }, { 0.15, { rx = -6, ll = 2, rl = 2, la = 2, ra = 4, hy = 20, hx = 5 } }, { 0.29, { rx = -3, ll = -17, rl = 20, la = 14, ra = -8, hy = 2, hx = 8 } },
	{ 0.42, { rx = 3, ll = -18, rl = 22, la = 30, ls = 20, ra = 8, rs = 22, hx = 20 } }, { 0.53, { rx = 12, ty = 14, ll = 28, rl = -10, la = 78, lc = 14, ra = 14, rs = 34, lo = 6, ro = 6, hx = 10 } },
	{ 0.63, { rx = -18, ty = 20, ll = 42, rl = -32, lo = 8, ro = 9, la = 112, lc = 44, ra = 20, rs = 40, hx = -2 } }, { K.reach, { rx = -20, ty = 4, ll = 42, rl = -34, lo = 8, ro = 10, la = 100, lc = 36, ra = 100, rs = 40, hx = 8, hy = 4 } },
	{ 0.86, like(HILT, { la = 72, lc = 18 }) }, { 0.98, HILT }, { 1.1, like(HILT, { rx = -24, hx = 34 }) }, { 1.21, { rx = -30, ty = -20, ll = 64, rl = -18, lo = 7, ro = 8, la = 20, ls = 40, ra = 172, rs = 12, hx = 30, hy = 14 } },
	{ 1.38, { rx = 10, ty = -14, ll = 54, rl = 26, lo = 10, ro = 12, la = 66, ls = 50, ra = 172, rs = 12, hx = 2, hy = 14 } }, { 1.55, { rx = -26, ty = -18, ll = 72, rl = -44, lo = 10, ro = 12, la = 54, ls = 40, ra = 172, rs = 12, hx = 20, hy = 16 } },
	{ 1.69, { rx = -36, ty = -18, ll = 80, rl = -46, lo = 11, ro = 13, la = 70, ls = 16, ra = 174, rs = 12, hx = 34, hy = 14 } }, { 1.98, like(HILT, { rx = -27, ll = 62, rl = -44, hx = 34 }) }, { 2.24, like(HILT, { rx = -24, ll = 56, rl = -40, hx = 30 }) },
	-- (drawn in one line: over the shoulder, down before him, and out behind, while he sinks)
	{ K.draw, { rx = -18, ty = -32, ll = 58, rl = -40, lo = 8, ro = 10, la = 74, ls = 16, ra = 178, rs = 16, wx = 40, hx = 20, hy = 44 } }, { 2.49, { rx = -34, ty = 10, ll = 66, rl = -38, lo = 8, ro = 10, la = 34, ls = 40, ra = 84, rs = 26, wx = 26, hx = 26, hy = 14 } },
	{ 2.6, COIL }, { 2.69, { rx = -56, ty = -30, ll = -6, rl = -66, lo = 5, ro = 7, la = 24, ls = 30, ra = -50, rs = 28, wx = 64, hx = 48, hy = 20 } },
	{ K.dodge, { rx = -66, rz = 10, ty = -46, ll = 96, rl = -34, lo = 6, ro = 12, la = 10, ls = 40, ra = -62, rs = 20, wx = 74, hx = 46, hy = 30 } },
	{ 2.99, { rx = -42, ty = -26, ll = -26, rl = 70, lo = 4, ro = 4, la = 56, ls = 10, ra = -70, rs = 20, wx = 72, hx = 34, hy = 14 } }, { 3.1, { rx = -32, ty = -22, ll = 66, rl = -42, lo = 4, ro = 4, la = -24, ls = 14, ra = -60, rs = 22, wx = 70, hx = 32, hy = 10 } },
	{ 3.21, { rx = -30, ty = -28, ll = -40, rl = 64, lo = 4, ro = 4, la = 50, ls = 12, ra = -66, rs = 24, wx = 68, hx = 34, hy = 12 } }, { 3.33, { rx = -30, ty = -48, ll = 74, rl = -34, lo = 5, ro = 6, la = 66, lc = 20, ra = -54, rs = 30, wx = 62, hx = 40, hy = 30 } },
	{ 3.42, { rx = -6, ty = -52, ll = -32, rl = 56, lo = 5, ro = 6, la = 96, lc = 20, ra = -58, rs = 34, wx = 64, hx = 34, hy = 36 } }, { K.turn, { rx = 2, ty = -66, ll = 46, rl = 66, lo = 8, ro = 8, la = 76, lc = 52, ra = -42, rs = 46, wx = 66, hx = 20, hy = 50 } },
	{ 3.76, { rx = 0, ty = -34, ll = 44, rl = 18, lo = 12, ro = 14, la = 26, ls = 62, ra = 18, rs = 74, wx = 78, hx = 14, hy = 34 } }, { K.hit, { rx = 6, ty = 20, ll = -14, rl = 44, lo = 10, ro = 12, la = -26, ls = 58, ra = 96, rs = 30, wx = 80, hx = 22, hy = -14 } },
	{ K.blast, { rx = 16, ty = 54, ll = 26, rl = -26, lo = 12, ro = 14, la = -34, ls = 66, ra = 166, rs = 40, wx = 82, hx = 10, hy = -30 } }, { 4.48, { rx = -6, ty = 6, ll = 64, rl = 40, lo = 12, ro = 12, la = 52, ls = 70, ra = 52, rs = 84, wx = 64, hx = -6 } },
	{ 4.7, { rx = -14, ll = 46, rl = -8, lo = 10, ro = 12, la = 70, ls = 50, ra = -6, rs = 76, wx = 56, hx = 6 } }, { 4.8, SKID }, { 4.96, like(SKID, { rx = -34, ra = -30 }) },
	{ 5.08, like(COIL, { ty = -24, hy = 18, hx = 42 }) }, { K.off + 0.04, { rx = -54, ty = -14, ll = -34, rl = -64, lo = 4, ro = 6, la = 66, ls = 12, ra = -30, rs = 16, wx = 78, hx = 52, hy = 8 } }, { 5.3, { rx = -62, ty = -18, ll = 52, rl = -30, lo = 5, ro = 6, la = 104, ls = 12, ra = -18, rs = 12, wx = 80, hx = 50, hy = 8 } },
	{ K.dive, DIVE }, { 5.8, like(DIVE, { la = 120, ls = 40, ll = -6, rl = 14, rs = 26 }) }, { 6.02, like(DIVE, { rx = -62, la = 70, ls = 52, ll = 40, rl = 20, ra = 20, rs = 46 }) },
	{ 6.2, { rx = -30, ll = 66, rl = 48, lo = 6, ro = 6, la = 70, lc = 30, ra = 60, rc = 20, wx = 70, hx = -10 } }, { 6.34, { rx = 10, ll = 20, rl = -6, lo = 14, ro = 14, la = 60, ls = 80, ra = 60, rs = 84, wx = 70, hx = 30 } },
}

-- (with bare hands there is no hilt over his shoulder: the fist is drawn back at his hip instead, and comes forward)
local function barehanded(poses: { any }): { any }
	local out = {}
	for i, p in poses do
		local q = p[2]
		if p[1] >= K.reach and p[1] <= K.draw and q.ra and q.ra > 60 then
			q = like(q, { ra = if p[1] < 0.8 then 10 else -42, rs = 24, rc = 0 })
		end
		out[i] = { p[1], q }
	end
	return out
end

-- ── the lens: { clock, its place, the way it looks }. Places are the stage's; between two of them it is carried along with him ──
--   past the car at the height of its doors · low behind his hip, his hand at the hilt, the tear over him · down on the road, and the
--   hand falls at us · round him to his face, while it stands over him · beside him, under the claws, along the road · behind him as he
--   leaves the ground, and round to his other side: the cut, before the sunset · behind him, and after him
local LINE: { any } = {
	{ 0, V(-2, 15.5, 38), V(-9.5, -1.5, -10) }, { 0.11, V(1.2, 9, 29.2), V(-6.2, -0.4, -10) }, { K.pass, V(3.0, 3.3, 20.9), V(-2.2, 1.0, -10) }, { 0.36, V(2.3, 2.1, 11.8), V(-0.6, 2.8, -10) }, { 0.52, V(2.6, 1.7, 8.2), V(-1.1, 4.4, -10) }, { 0.72, V(2.5, 1.5, 7.6), V(-1.5, 4.9, -10) }, { 0.95, V(2.0, 1.2, 8.0), V(-1.5, 5, -10) },
	{ 1.1, V(1.5, 0.9, 9), V(-1, 6.4, -10) }, { 1.24, V(1.1, 0.72, 10.4), V(-0.8, 7.2, -10) }, { K.slam, V(0.6, 0.68, 12), V(-0.9, 4.6, -10) }, { 1.54, V(-2.8, 0.66, 14.8), V(0.9, 3.5, -10) }, { K.eyes, V(-6.4, 0.68, 14.6), V(2.6, 4.2, -10) }, { 1.86, V(-8.5, 0.72, 13), V(4.2, 4.5, -9.5) },
	{ 2.04, V(-10.0, 0.8, 10), V(7.4, 3.6, -6.6) }, { 2.2, V(-10.5, 0.92, 7.2), V(9.6, 3.0, -2.2) }, { 2.36, V(-10.7, 1.05, 5.4), V(10, 2.9, 0.4) }, { 2.5, V(-10.9, 1.05, 4.2), V(10, 2.6, 1.3) }, { 2.62, V(-11.1, 1.0, 3.4), V(10, 2.0, 1.6) },
	{ 2.72, V(-11.3, 0.8, 0.9), V(10, 2.2, 1.2) }, { K.dodge, V(-11.2, 0.7, -4.0), V(10, 2.4, -0.4) }, { K.charge, V(-11.6, 1.0, -14.6), V(10, 1.9, -1.4) }, { 3.24, V(-12, 1.3, -23.6), V(10, 1.8, -2.4) }, { 3.4, V(-11.4, 1.4, -23.6), V(9, 3, -5) },
	{ 3.55, V(-5.6, 2.1, -17), V(3.2, 5.8, -10) }, { 3.69, V(3.6, 3.8, -17), V(-1.6, 6.6, -10) }, { 3.81, V(11.2, 6, -20.5), V(-5, 5.6, -9) }, { K.hit, V(14, 8.4, -26.2), V(-7, 5, -7.9) }, { K.fast, V(16.8, 8.8, -29.8), V(-8.5, 4.8, -6.4) }, { K.blast, V(17.2, 8.7, -29.2), V(-8.4, 5, -6.8) },
	{ 4.4, V(13.5, 6, -21.5), V(-5.4, 5, -9.2) }, { 4.56, V(2.6, 3.8, -17.2), V(-1.6, 4.0, -10) }, { K.land, V(-4.8, 2.3, -15.8), V(0.4, 2.7, -10) }, { 4.94, V(-6.4, 2.0, -14), V(1.5, 2.1, -10) }, { K.off, V(-5.4, 2.7, -14.6), V(1.5, 1.6, -10) }, { 5.34, V(-1.6, 7.6, -31.5), V(0.5, 0.5, -10) }, { K.dive, V(1.5, 13, -56.4), V(0, -0.4, -10) },
	{ 5.8, V(-2, 13.6, -80.5), V(2.4, -1, -10) }, { 6.08, V(-1.6, 9, -95), V(2.3, 1.8, -10) }, { 6.3, V(1.4, 10.4, -106.5), V(0, 0.5, -10) }, { 7, V(1.4, 11.2, -133), V(0, 0, -10) },
}
local LENS = F.at({ { 0, 76 }, { 0.3, 78 }, { 0.55, 80 }, { 1.0, 80 }, { K.slam, 84 }, { 1.7, 84 }, { 2.05, 78 }, { 2.3, 70 }, { 2.55, 70 }, { K.dodge, 80 }, { 3.2, 72 }, { 3.5, 74 }, { K.hit, 66 }, { K.fast, 62 }, { K.blast, 70 }, { 4.5, 76 }, { K.land, 72 }, { K.off, 72 }, { 5.36, 88 }, { K.dive, 92 }, { 5.9, 90 }, { 6.24, 74 }, { 7, 74 } })
local TILT = F.at({ { 0, -5 }, { 0.3, -2 }, { 0.6, 2 }, { 1.2, 1 }, { 1.5, -3 }, { 2.3, 3 }, { K.dodge, 6 }, { 3.2, 2 }, { 3.6, -6 }, { K.hit, 5 }, { K.fast, 3 }, { 4.5, 4 }, { K.land, 2 }, { K.off, 0 }, { K.dive, -5 }, { 5.8, 14 }, { 6.1, -8 }, { 6.3, 0 } })
-- (when, how much, how long)
local SHAKES = { { K.tear, 0.35, 0.1 }, { K.wave, 0.5, 0.12 }, { K.burst, 0.4, 0.1 }, { K.slam, 1.15, 0.13 }, { K.crush, 0.5, 0.12 }, { K.push, 0.3, 0.12 }, { K.launch, 0.35, 0.08 }, { K.dodge, 0.35, 0.1 }, { K.blast, 1.2, 0.14 }, { K.land, 0.5, 0.09 }, { K.off, 0.3, 0.08 } }

-- ── the light: the sunset, what the tear makes of it, the cut, the tunnel, the dark ──
local S, C = Plan.SUN, Plan.C
local LOOKS: any = {
	dusk = { top = rgb(84, 96, 150), horizon = rgb(255, 190, 132), below = rgb(120, 104, 112), haze = C.haze, sunColor = S.color, ambient = rgb(190, 170, 190), ambientLow = rgb(176, 146, 138), sunPower = 2.5, ambientPower = 1.7, hazeDensity = 0.0011, exposure = 0.12, saturation = 0.08, contrast = 0.03, bright = 0 },
	torn = { top = rgb(70, 78, 142), horizon = rgb(244, 172, 124), below = rgb(106, 92, 112), haze = rgb(222, 172, 148), sunColor = S.color, ambient = rgb(172, 168, 206), ambientLow = rgb(160, 142, 158), sunPower = 2.3, ambientPower = 1.65, hazeDensity = 0.0012, exposure = 0.12, saturation = 0.08, contrast = 0.05, bright = 0 },
	cut = { top = rgb(54, 64, 130), horizon = rgb(190, 160, 170), below = rgb(90, 90, 120), haze = rgb(170, 160, 190), sunColor = rgb(232, 206, 196), ambient = rgb(186, 204, 255), ambientLow = rgb(130, 140, 200), sunPower = 1.5, ambientPower = 1.7, hazeDensity = 0.0012, exposure = 0.06, saturation = 0.02, contrast = 0.1, bright = 0 },
	dark = { top = rgb(7, 8, 14), horizon = rgb(10, 11, 19), below = rgb(5, 5, 9), haze = rgb(9, 10, 17), sunColor = rgb(160, 176, 230), ambient = rgb(70, 76, 110), ambientLow = rgb(40, 40, 60), sunPower = 0.7, ambientPower = 0.6, hazeDensity = 0.006, exposure = 0, saturation = 0, contrast = 0.1, bright = 0 },
}
local WHEN = { { 0, "dusk" }, { K.tear, "dusk" }, { K.open, "torn" }, { K.hit - 0.06, "torn" }, { K.hit + 0.04, "cut" }, { K.blast + 0.08, "cut" }, { 4.6, "torn" }, { K.title, "torn" }, { K.title + 0.03, "dark" } }

function Film.new(kit: any): any
	local low = kit.tier == "low"
	local X: any = { kit = kit, low = low, n = if low then 0.42 elseif kit.tier == "high" then 1 else 0.7, pal = C, t = 0, T = 0 }
	local pile, flush = Piles.new(kit, X)
	X.pile, X.flush = pile, flush

	-- light round a thing that burns, soft to its edge (the running game holds every bloom down: client/LightGuard)
	function X.glow(size: number, c: Color3, much: number?): (Vector3?, number, number?) -> ()
		local a = 1 - 0.42 * (much or 1)
		local e = kit:emitter({ tex = "glow", color = c, size = { { 0, size * 0.9 }, { 0.5, size }, { 1, size * 0.94 } }, clear = { { 0, 1 }, { 0.3, a }, { 0.6, a }, { 1, 1 } }, life = { 0.14, 0.22 }, speed = { 0, 0 }, emission = 0.9 })
		local share = kit.T and kit.T.rate or 1
		return function(p: Vector3?, k: number, near: number?)
			if p and k > 0.02 then
				e.at, e.rate = CF(p + (X.eye - p).Unit * (near or 0)), 26 * k / max(0.1, share)
			else
				e.rate = 0
			end
		end
	end

	-- ── him ──
	function X.way(t: number): Vector3
		return PATH(t)
	end
	function X.root(t: number): CFrame
		local lean = rad(LEAN(t))
		local to = rad(LEAN_TO)
		local root = CF(PATH(t))
		if lean > 0 then
			root *= A(0, to, 0) * A(-lean, 0, 0) * A(0, -to, 0)
		end
		return root * A(0, rad(YAW(t)), 0)
	end
	local function rolled(t: number): CFrame
		-- (about the line he flies along, which is his own length: he lies in it)
		local r = ROLL(t)
		return if r == 0 then CFrame.identity else A(0, 0, rad(r))
	end
	local gear = if kit.gear then kit:gear() else nil
	local bare = gear ~= nil and (gear.tip or 0) <= 0.5 -- (fists, an orb: nothing to reach for and nothing to point)
	local poses = if bare then barehanded(POSES) else POSES
	local hunter = Hunter.new(kit, poses, { draw = K.draw })
	X.hunter = hunter
	-- (where his blade is at any moment, without drawing him: for everything it leaves behind. Of a bare hand: as if one
	-- stood out of his fist)
	local ghost = Hunter.new({ gear = function()
		return gear
	end, body = function() end }, poses, { draw = K.draw })
	function X.blade(t: number): (Vector3, Vector3)
		ghost.at(X.root(t), t)
		local grip = ghost.grip
		return grip.Position, if bare then grip * V(0, -2.6, 0) else ghost.tip
	end
	-- a weapon for two hands: the other one lies on it as well, wherever it can reach it
	local second = if gear and not bare and not gear.left and (gear.hold == "two" or gear.hold == "pole") then (if gear.hold == "two" then -0.7 else 1.5) else nil
	local function bothHands(L: any, t: number)
		if second and t > K.draw + 0.09 then
			local shoulder = L.torso * V(-1, 0.5, 0)
			local to = L.weapon * V(0, second, 0) - shoulder
			local k = E.io(F.span(3.1, 2.3, to.Magnitude))
			if k > 0 then
				local y = -to.Unit
				local z = L.torso.ZVector
				local x = y:Cross(z)
				if x.Magnitude > 0.2 then
					x = x.Unit
					local arm = CFrame.fromMatrix(shoulder, x, y, x:Cross(y)) * CF(-0.5, -0.5, 0)
					L.left = L.left:Lerp(arm, k)
					kit:body(L)
				end
			end
		end
	end
	local function inside(T: number): boolean
		return T >= K.inside
	end
	local function body(t: number, T: number)
		local root = X.root(t)
		local more: any = nil
		if t > 1.6 and t < 2.3 then -- (he breathes, and the road shakes under him)
			more = { rx = 1.2 * sin(t * 21), hx = -1 * sin(t * 21) }
		elseif t > 5.5 then
			root *= rolled(t)
			more = { ll = 7 * sin(t * 23), rl = -7 * sin(t * 23), la = 5 * sin(t * 19) }
		end
		if inside(T) then
			-- (after the white the dark is empty but for the pieces: he is behind the lens)
			root += if T > K.title + 0.03 then SHIFT + V(0, 0, 90) else SHIFT
		end
		bothHands(hunter.at(root, t, more), t)
		X.P = root.Position
	end

	-- ── the lens ──
	local function follow(T: number): Vector3
		local p, w = V(0, 0, 0), 0
		for i = 0, 7 do
			local k = 1 - 0.09 * i
			p += PATH(Plan.time(max(0, T + 0.03 - i * 0.03))) * k
			w += k
		end
		return p / w
	end
	local eyes, looks = {}, {}
	for i, k in LINE do
		eyes[i], looks[i] = { k[1], k[2] - follow(k[1]) }, { k[1], k[3].Unit }
	end
	local eyeAt, lookAt = F.at(eyes), F.at(looks)
	local function camera(T: number)
		local eye, way = follow(T) + eyeAt(T), lookAt(T)
		if inside(T) then
			eye += SHIFT
		end
		local s = 0
		for _, k in SHAKES do
			if T >= k[1] then
				s += k[2] * exp(-(T - k[1]) / k[3])
			end
		end
		if T < K.inside and eye.Y < 0.55 then -- (never in the road)
			eye = V(eye.X, 0.55, eye.Z)
		end
		local n = V(math.noise(T * 15, 1), math.noise(T * 15, 2), math.noise(T * 15, 3)) * s * 1.1 + V(math.noise(T * 1.7, 4), math.noise(T * 1.7, 5), math.noise(T * 1.7, 6)) * 0.3
		local cf = CFrame.lookAt(eye + n, eye + way * 20 + n * 0.3) * A(0, 0, rad(TILT(T)) + 0.03 * s * math.noise(T * 13, 9))
		kit:cam(cf, LENS(T))
		X.cam, X.eye = cf, cf.Position
	end

	-- ── the light ──
	local state: any = {}
	local fill, cold = kit:light(), kit:light()
	local BEFORE = Plan.GATE.at * V(1, 0, 1)
	local function light(t: number, T: number)
		local i = 1
		while WHEN[i + 1] and WHEN[i + 1][1] <= T do
			i += 1
		end
		local a: any, b: any = LOOKS[WHEN[i][2]], LOOKS[(WHEN[i + 1] or WHEN[i])[2]]
		local k = if WHEN[i + 1] then E.io(F.span(WHEN[i][1], WHEN[i + 1][1], T)) else 0
		for name, x in a do
			local y = b[name]
			state[name] = if typeof(x) == "Color3" then F.mix(x, y, k) else x + (y - x) * k
		end
		local beyond = inside(T)
		-- (the sun stands exactly there: Kit looks for the hour and the latitude)
		state.aim, state.sun, state.air, state.clock, state.latitude, state.tint = true, if beyond then V(-0.4, 0.6, 0.7).Unit else S.toward, nil, nil, nil, nil -- (in the dark at the end: from behind the lens)
		if beyond and T < K.title + 0.03 then
			-- (behind the tear the light is the lightning's: Beyond says what it is)
			state.aim = nil
			for name, x in Beyond.light(t) do
				state[name] = x
			end
		end
		-- (a breath of cold light with the tear, with the cut, with its blow; the skin of the tear as he goes through)
		local flash = 0.1 * F.hit(T - K.tear, 0.07) + 0.06 * F.hit(T - K.burst, 0.06) + 0.1 * F.hit(T - K.hit, 0.05) + 0.3 * F.hit(T - K.blast, 0.025) + 0.34 * F.hit(math.abs(T - K.inside), 0.03)
		local white = if T < K.title + 0.04 then E.into(F.span(K.gather + 0.1, K.title - 0.01, T)) else (1 - F.span(K.title + 0.04, K.title + 0.16, T)) ^ 3
		state.bright = min(1, flash + white)
		if T > K.title + 0.04 then
			-- (the white doesn't turn gray on its way to the dark: what still burns in it stays white to the last)
			state.exposure += 2.4 * white ^ 0.5
		end
		state.clouds, state.stars, state.bloom = if inside(T) then 0 else 0.34, 0, if beyond then 0.45 else 0.4
		state.focus, state.shadow = X.P, if beyond then 60 elseif T < 1 then 90 else 120
		kit:env(state)
		-- the sun is ahead of the lens: what we see of him is his shadow side. A soft light goes along on the lens's side of
		-- him, warm on the bridge; from the moment the tear stands open it is the other light, cold, from the front
		local dark = F.span(K.title, K.title + 0.1, T)
		local near = X.P + (X.eye - X.P).Unit * 6.5 + V(0, 3.4, 0)
		fill:set(near, if inside(T) then rgb(178, 190, 255) else rgb(255, 214, 184), 1.15 * (1 - dark), 17)
		local k = 0.4 * F.hit(T - K.tear, 0.15) + F.span(K.tear, K.open, T)
		if k > 0 and T < K.inside then
			local from = BEFORE - X.P
			cold:set(X.P + from.Unit * min(15, from.Magnitude * 0.5) + V(0, 9, 0), C.rim, 2.1 * k, 46)
		else
			cold:off()
		end
	end

	-- ── all of it ──
	local place = Place.new(kit, X)
	local beyond = Beyond.new(kit, X)
	local beast = Beast.new(kit, X)
	local tear = Tear.new(kit, X)
	X.beast, X.tear = beast, tear
	local cut = Cut.new(kit, X)
	local BY = { place = place, beyond = beyond, beast = beast, tear = tear, cut = cut }
	for name, x in BY do
		X[name] = x
	end

	local film: any = { length = Film.LENGTH, beats = Film.beats, cuts = CUTS, X = X }
	function film.at(T: number)
		local t = Plan.time(T)
		X.t, X.T = t, T
		body(t, T)
		camera(T)
		place.at(t, T)
		beyond.at(t, T, F.span(K.inside, K.title, T))
		beast.at(t, T)
		tear.at(t, T)
		cut.at(t, T)
		light(t, T)
		X.was = T
		flush()
	end
	function film.trial(): number
		-- (its two heaviest moments: how long this computer needs for the sums)
		local clock = os.clock()
		film.at(1.5)
		film.at(4.3)
		local cost = (os.clock() - clock) / 2
		X.was = 0
		film.at(0)
		return cost
	end
	return film
end
return Film
