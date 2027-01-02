--!native
--!optimize 2
--[[
	A VOLCANO IS BORN OUT OF THE SEA (client/Films; the owner's text: docs/films/VOLCANO.txt). 15.5 seconds, one
	shot: a huge man of black stone comes out of a line of light (Man: Korvane, out of THE SYSTEM), lays a palm on a calm
	sea, pulls a mountain up out of it, lets it erupt, turns the wave of lava to stone with one closed fist, and is gone.
	The Hunter stands on their rock behind him and sees it: they only ever watch, and the film ends with them there alone.
	This file: the clock of it all, the Hunter, the camera, the sky. Beside it: Man, Mount (the mountain's form and
	the film's own shapes), Sea (water, cracks under it, the burst, the ring wave, steam), Fire (lava, ash,
	lightning, burning rocks, the wave), Stone (the freeze and the end).
	Everything is a function of the time (FilmMath); client/Films/Kit puts it on the screen.

		Film.new(kit) -> film     film.at(t), film.length, film.beats (times and names, for sounds)
	The sea lies at y = 0, the Hunter's rock at (0, 0, 0); they look along -Z, at the mountain (Mount.C).
]]
local F = require(script.Parent:WaitForChild("FilmMath"))
local Piles = require(script.Parent:WaitForChild("Piles"))
local Mount = require(script:WaitForChild("Mount"))
local Man = require(script:WaitForChild("Man"))
local Sea = require(script:WaitForChild("Sea"))
local Fire = require(script:WaitForChild("Fire"))
local Stone = require(script:WaitForChild("Stone"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, rad, exp, noise = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.rad, math.exp, math.noise
local E, h, hs = F.ease, F.h, F.hs

local Film = { LENGTH = 15.5 }
Film.beats = {
	{ 0.05, "come" }, { 1.25, "kneel" }, { 2.0, "touch" }, { 3.0, "crack" }, { 4.2, "boil" }, { 5.0, "burst" }, { 6.9, "ring" }, { 7.5, "hush" }, { 7.9, "breath" }, { 8.5, "erupt" },
	{ 9.6, "rock" }, { 10.1, "rock" }, { 10.5, "rock" }, { 10.9, "rock" }, { 11.5, "fall" }, { 12.5, "fist" }, { 12.7, "stone" }, { 13.0, "wind" }, { 14.0, "calm" }, { 14.0, "gone" },
	{ 9.0, "bolt" }, { 9.5, "bolt" }, { 9.86, "bolt" }, { 10.42, "bolt" }, { 10.8, "bolt" }, { 11.2, "bolt" }, { 11.68, "bolt" }, { 12.1, "bolt" }, -- (Fire: BOLTS)
}

-- ── the Hunter: poses in degrees, one smooth line per joint through all of them ──
-- rx whole body back(+)/forward(-) · la ra arms forward · ls rs arms out · ll rl legs forward · lo ro legs out · hx head up · hy head round
local UP = 3.7 -- (the hips over the sea, standing)
local STAND = { rx = 0, la = 2, ra = 4, ls = 5, rs = 5, ll = 1, rl = -2, lo = 4, ro = 4, hx = 0, hy = 0 }
local POSES = {
	-- he is suddenly there: they start back, and look up at him
	{ 0, { rx = 5, la = 22, ra = 26, ls = 18, rs = 20, ll = 8, rl = -16, hx = 14, hy = -14 } }, { 0.3, { rx = 8, la = 34, ra = 40, ls = 22, rs = 24, ll = 10, rl = -22, hx = 20, hy = -16 } },
	{ 0.9, { rx = 3, la = 14, ra = 18, ls = 12, rs = 13, ll = 7, rl = -12, hx = 20, hy = -14 } }, { 1.6, { la = 6, ra = 9, ls = 8, rs = 8, ll = 4, rl = -7, hx = 12, hy = -14 } },
	{ 2.02, { rx = -2, la = 8, ra = 12, ls = 10, rs = 10, ll = 6, rl = -8, hx = 2, hy = -12 } },
	{ 2.3, { rx = 4, la = 20, ra = 24, ls = 22, rs = 22, ll = 10, rl = -14, hx = -12, hy = -6 } }, -- (light under the rock)
	{ 3.4, { rx = 2, la = 14, ra = 16, ls = 20, rs = 20, ll = 10, rl = -12, hx = 6 } }, { 4.7, { rx = -6, la = 26, ra = 30, ls = 26, rs = 26, ll = 20, rl = -16, lo = 9, ro = 9, hx = 12 } },
	{ 5.08, { rx = 10, la = 66, ra = 74, ls = 30, rs = 30, ll = 6, rl = -22, lo = 9, ro = 9, hx = 20 } }, { 5.6, { rx = 6, la = 40, ra = 52, ls = 26, rs = 28, ll = 8, rl = -16, lo = 9, ro = 9, hx = 24 } },
	{ 6.4, { rx = 2, la = 40, ra = 40, ls = 18, rs = 26, ll = 12, rl = -14, lo = 9, ro = 9, hx = 18 } },
	-- the wave goes by: braced, one arm before the face
	{ 6.86, { rx = -13, la = 96, ra = 52, ls = -16, rs = 34, ll = 40, rl = -28, lo = 9, ro = 9, hx = -6, hy = 8 } },
	{ 7.12, { rx = -10, la = 90, ra = 40, ls = -12, rs = 32, ll = 36, rl = -26, lo = 9, ro = 9, hx = -2, hy = 6 } },
	{ 7.5, { rx = 1, la = 14, ra = 12, ls = 14, rs = 14, ll = 8, rl = -8, lo = 7, ro = 7, hx = 20 } }, { 8.3, { rx = 2, la = 8, ra = 8, ls = 9, rs = 9, ll = 5, rl = -7, lo = 6, ro = 6, hx = 24, hy = -6 } },
	-- it goes up: thrown back, an arm over the eyes
	{ 8.58, { rx = 14, la = 104, ra = 60, ls = 2, rs = 40, ll = 2, rl = -32, lo = 9, ro = 9, hx = 18 } }, { 9.1, { rx = 4, la = 112, ra = 30, ls = -8, rs = 28, ll = 14, rl = -20, lo = 9, ro = 9, hx = 20 } },
	{ 10.6, { rx = 3, la = 96, ra = 22, ls = -4, rs = 24, ll = 12, rl = -17, lo = 9, ro = 9, hx = 22, hy = -5 } },
	-- the lava comes over: down on one knee, both arms up
	{ 11.5, { rx = 4, la = 40, ra = 30, ls = 18, rs = 22, ll = 12, rl = -18, lo = 9, ro = 9, hx = 24 } },
	{ 11.95, { rx = -10, la = 88, ra = 84, ls = -4, rs = -2, ll = 62, rl = -44, lo = 8, ro = 8, hx = 16 } }, { 12.45, { rx = -16, la = 112, ra = 108, ls = -10, rs = -8, ll = 74, rl = -46, lo = 8, ro = 8, hx = 4 } },
	{ 12.66, { rx = -18, la = 116, ra = 112, ls = -12, rs = -10, ll = 76, rl = -44, lo = 8, ro = 8, hx = -4 } },
	-- and it doesn't: they get up
	{ 13.05, { rx = -10, la = 70, ra = 64, ls = 6, rs = 8, ll = 62, rl = -38, lo = 8, ro = 8, hx = 16, hy = -10 } }, { 13.7, { rx = -2, la = 20, ra = 22, ls = 10, rs = 10, ll = 20, rl = -18, lo = 6, ro = 6, hx = 18, hy = -14 } },
	{ 14.2, { rx = 1, la = 6, ra = 10, ls = 8, rs = 8, ll = 5, rl = -6, lo = 6, ro = 6, hx = 16, hy = -4 } },
	{ 14.9, { rx = 2, la = 3, ra = 6, ls = 6, rs = 6, ll = 2, rl = -3, lo = 5, ro = 5, hx = 17 } }, { 15.5, { rx = 2, la = 3, ra = 6, ls = 6, rs = 6, ll = 2, rl = -3, lo = 5, ro = 5, hx = 17 } },
}
local joint = {}
for name, still in STAND do
	local keys = {}
	for _, p in POSES do
		table.insert(keys, { p[1], p[2][name] or still })
	end
	joint[name] = F.at(keys)
end
-- ── the camera: where it is and what it looks at ──
local eyeAt = F.at({
	{ 0, V(0.6, 4.6, 16.4) }, { 0.75, V(1.4, 4.3, 15.4) }, { 1.3, V(9, 4.4, 15.6) }, { 1.95, V(19, 4.8, 12.6) }, { 2.2, V(19, 5.6, 13.4) }, { 2.75, V(6, 21, 27) }, { 3.4, V(-3, 46, 54) }, { 4.3, V(-8, 60, 84) }, { 4.95, V(-9, 46, 78) },
	{ 5.4, V(-8, 34, 66) }, { 6.2, V(-4, 17, 42) }, { 6.7, V(-3, 11, 26) }, { 7.1, V(-1, 9, 23) }, { 7.7, V(-0.5, 5.4, 15.5) }, { 8.4, V(-2.6, 3.5, 11.8) }, { 8.6, V(-2.4, 3.6, 13.8) }, { 9.15, V(-3, 11, 46) }, { 9.9, V(-12, 19, 78) },
	{ 10.8, V(-17, 21, 84) }, { 11.45, V(-10, 15, 58) }, { 12.1, V(-0.5, 6.2, 20) }, { 12.5, V(0.4, 5.0, 16.4) }, { 13.0, V(1.2, 5.4, 18) }, { 13.5, V(2.4, 4.8, 17.4) }, { 13.95, V(3.4, 6.4, 20) }, { 14.5, V(20, 35, 76) }, { 14.95, V(36, 61.5, 137) }, { 15.2, V(39.2, 67.3, 150.6) }, { 15.5, V(39.7, 68.2, 152.6) },
})
local lookAt = F.at({
	{ 0, V(6.4, 9.6, -14) }, { 0.75, V(6.6, 10.2, -14) }, { 1.3, V(7.4, 9, -14) }, { 1.95, V(8, 5.6, -15) }, { 2.2, V(8, 5, -16) }, { 2.75, V(0, 0, -36) }, { 3.4, V(0, 4, -110) }, { 4.3, V(0, 28, -190) }, { 4.95, V(0, 47, -240) },
	{ 5.4, V(0, 56, -220) }, { 6.2, V(0, 62, -180) }, { 6.7, V(0, 62, -170) }, { 7.1, V(0, 56, -160) }, { 7.7, V(0, 38, -90) }, { 8.4, V(-1, 30, -60) }, { 8.6, V(-1, 48, -60) }, { 9.15, V(0, 88, -100) }, { 9.9, V(0, 108, -130) },
	{ 10.8, V(0, 98, -130) }, { 11.45, V(0, 60, -130) }, { 12.1, V(0, 26, -60) }, { 12.5, V(0, 21, -34) }, { 13.0, V(0, 22, -36) }, { 13.5, V(6.6, 13, -22) }, { 13.95, V(5, 17, -30) }, { 14.5, V(-3.6, 74, -190) }, { 14.95, V(-6, 106, -300) }, { 15.2, V(-6, 112, -320) }, { 15.5, V(-6, 112.8, -322) },
})
local lens = F.at({ { 0, 66 }, { 1.95, 62 }, { 2.3, 60 }, { 3.4, 68 }, { 4.9, 66 }, { 5.12, 74 }, { 6.4, 74 }, { 7.6, 68 }, { 8.4, 70 }, { 8.6, 88 }, { 9.2, 84 }, { 10.8, 82 }, { 11.5, 78 }, { 12.5, 78 }, { 13.2, 74 }, { 14.6, 72 }, { 15.5, 71.5 } })
local SHAKES = { { 2.02, 0.12, 0.2 }, { 5.0, 2.4, 0.5 }, { 5.5, 0.8, 0.9 }, { 6.88, 0.8, 0.3 }, { 8.5, 3.1, 0.42 }, { 8.62, 0.9, 1.4 }, { 11.5, 1.2, 0.6 }, { 12.5, 1.5, 0.16 } }
local rumble = F.at({ { 0, 0 }, { 2.2, 0 }, { 3.6, 0.12 }, { 4.9, 0.42 }, { 5.6, 0.5 }, { 7.2, 0.18 }, { 7.5, 0 }, { 8.1, 0.05 }, { 8.49, 0.16 }, { 9, 0.42 }, { 11.4, 0.36 }, { 12.45, 0.62 }, { 12.52, 0 }, { 15.5, 0 } })

function Film.new(kit: any): any
	Mount.shapes(kit.Shapes)
	local low = kit.tier == "low"
	local X: any = { kit = kit, low = low, n = if low then 0.42 elseif kit.tier == "high" then 1 else 0.7, t = 0, MOUNT = Mount, C = Mount.C }
	local flush = nil
	X.pile, flush = Piles.new(kit, X)
	X.TOUCH, X.BURST, X.ERUPT, X.FALL, X.FIST = 2.0, 5.0, 8.5, 11.5, 12.5
	-- a number of things, as many as this computer gets
	function X.many(n: number): number
		return math.ceil(n * X.n)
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

	-- ── how high the mountain has come (0..1), and how far it lies below its place ──
	X.grown = F.at({ { 4.6, 0 }, { 5.0, 0.055 }, { 5.25, 0.2 }, { 5.7, 0.45 }, { 6.3, 0.72 }, { 6.9, 0.92 }, { 7.35, 1.004 }, { 7.5, 1 }, { 15.5, 1 } })
	function X.sunk(t: number): number
		return -(Mount.H + 28) * (1 - X.grown(t))
	end
	-- when the cold reaches a place: from him outwards, and last into the crater
	function X.cold(p: Vector3): number
		local d = (p - X.HE).Magnitude
		return X.FIST + 0.02 + 0.4 * (d / 560) ^ 0.75 + 0.14 * clamp(p.Y / 470, 0, 1)
	end

	-- ── the Hunter ──
	local function body(t: number)
		local wind = X.gust or 0
		local breath = sin(t * 2.1) * 1.3
		local gust = wind * (1.6 * sin(t * 9.3) + 1.2 * sin(t * 14.1 + 1))
		local rx, ll, rl, lo, ro = joint.rx(t) + gust * 0.35, joint.ll(t), joint.rl(t), joint.lo(t), joint.ro(t)
		-- (their feet are on the rock whatever they do; at the end they stand as the game has them stand)
		local up = F.lerp(0.7 + Man.hips(rx, ll, rl, lo, ro), UP, F.io(14.2, 14.9, t))
		local torso = CF(0, up, 0) * CFrame.Angles(rad(rx), 0, 0)
		-- (the hips give way first: everything above follows a moment later)
		local function a(name: string, lag: number): number
			return joint[name](max(0, t - lag))
		end
		local head = torso * CF(0, 1, 0) * CFrame.Angles(rad(a("hx", 0.03) + breath * 0.4), rad(a("hy", 0.02)), 0) * CF(0, 0.5, 0)
		local function arm(k: number, p: string, q: string): CFrame
			return torso * CF(k, 0.5, 0) * CFrame.Angles(0, 0, k * rad(a(q, 0.025) + breath * 0.5 + gust * 0.6)) * CFrame.Angles(rad(a(p, 0.025) + gust * 0.8 * k), 0, 0) * CF(k * 0.5, -0.5, 0)
		end
		local function leg(k: number, l: number, o: number): CFrame
			return torso * CF(k * 0.5, -1, 0) * CFrame.Angles(0, 0, k * rad(o)) * CFrame.Angles(rad(l), 0, 0) * CF(0, -1, 0)
		end
		kit:body({ torso = torso, head = head, left = arm(-1, "la", "ls"), right = arm(1, "ra", "rs"), leftLeg = leg(-1, ll, lo), rightLeg = leg(1, rl, ro) })
		X.root = torso
	end

	-- ── the camera ──
	local function camera(t: number)
		local eye, look = eyeAt(t), lookAt(t)
		local s = rumble(t)
		for _, k in SHAKES do
			if t >= k[1] then
				s += k[2] * exp(-(t - k[1]) / k[3])
			end
		end
		-- a hand holds it: never quite still, except where the film starts and ends
		local hold = 0.1 * F.bump(0.6, 1.6, 13.6, 14.8, t)
		local far = max(8, (look - eye).Magnitude)
		local n = V(noise(t * 13, 1), noise(t * 13, 2), noise(t * 13, 3)) * s * 0.9 + V(noise(t * 0.9, 4), noise(t * 0.9, 5), noise(t * 0.9, 6)) * hold * 5
		eye += n
		-- (never under water)
		eye = V(eye.X, max(2.6, eye.Y), eye.Z)
		local cf = CFrame.lookAt(eye, look + n * 0.6 + V(noise(t * 15, 11), noise(t * 15, 12), 0) * s * far * 0.012)
		local roll = 0.035 * F.bump(2.2, 3.2, 4.4, 5, t) - 0.05 * F.bump(9.2, 10, 11, 12, t) + 0.02 * s * noise(t * 12, 9)
		kit:cam(cf * CFrame.Angles(0, 0, roll), lens(t))
		X.cam, X.eye = cf, eye
	end

	-- ── the sky, the light, the color of the sea ──
	local DAY = { top = rgb(38, 112, 205), horizon = rgb(176, 217, 240), below = rgb(120, 178, 200), sunColor = rgb(255, 246, 226), ambient = rgb(168, 196, 222), ambientLow = rgb(112, 150, 158), haze = rgb(186, 220, 238), cloudColor = rgb(255, 255, 255) }
	local STORM = { top = rgb(14, 24, 58), horizon = rgb(74, 98, 142), below = rgb(26, 44, 74), sunColor = rgb(176, 196, 240), ambient = rgb(132, 152, 198), ambientLow = rgb(92, 106, 146), haze = rgb(66, 86, 128), cloudColor = rgb(70, 82, 116) }
	local EMBER = { top = rgb(26, 18, 40), horizon = rgb(136, 66, 50), below = rgb(56, 30, 36), sunColor = rgb(255, 176, 122), ambient = rgb(142, 124, 146), ambientLow = rgb(150, 84, 62), haze = rgb(108, 56, 50), cloudColor = rgb(96, 58, 66) }
	local storm = F.at({ { 0, 0 }, { 3.2, 0 }, { 4.9, 0.16 }, { 5.4, 0.36 }, { 6.4, 0.8 }, { 7.3, 1 }, { 12.5, 1 }, { 12.68, 0.8 }, { 12.95, 0.4 }, { 13.3, 0.05 }, { 13.7, 0 }, { 15.5, 0 } })
	local ember = F.at({ { 0, 0 }, { 8.49, 0 }, { 8.6, 0.7 }, { 9.4, 0.62 }, { 11.4, 0.8 }, { 12.4, 1 }, { 12.52, 0.95 }, { 12.85, 0.15 }, { 13.1, 0 }, { 15.5, 0 } })
	local amber = F.at({ { 0, 0 }, { 2.4, 0 }, { 3.4, 0.35 }, { 4.4, 0.85 }, { 4.95, 1 }, { 5.3, 0.62 }, { 6.2, 0.12 }, { 7.4, 0.04 }, { 8.48, 0.08 }, { 8.7, 0.4 }, { 11.4, 0.42 }, { 12.4, 0.8 }, { 12.6, 0.5 }, { 13.1, 0 }, { 15.5, 0 } })
	-- (light that comes up through green water: gold first, then amber)
	local GLOW = { rgb(22, 158, 172), rgb(84, 160, 104), rgb(218, 164, 34), rgb(244, 148, 8) }
	local function sky(t: number)
		local d, e = storm(t), ember(t)
		local s: any = {}
		for key, c in DAY do
			s[key] = F.mix(F.mix(c, STORM[key], d), EMBER[key], e * d)
		end
		local flash = F.hit(t - 8.5, 0.09) + 0.35 * F.hit(t - 5.0, 0.12)
		local bolt = X.bolt or 0
		local breath = X.breath or 0
		-- (the sun stands behind the camera's left shoulder: the mountain is lit from the side)
		s.sun = V(-0.62, 0.62, 0.48).Unit
		s.clock, s.latitude = 14.7, 34
		s.sunPower = F.lerp(2.7, 1.7, d) + 0.2 * e
		s.ambientPower = F.lerp(0.82, 1.5, d) + 0.1 * e + 0.9 * F.bump(12.6, 13.0, 14.0, 14.7, t) + 1.1 * bolt
		s.hazeDensity = F.lerp(0.00026, 0.00046, d)
		s.air = { F.lerp(0.22, 0.3, d), F.lerp(0.12, 0.2, d), F.lerp(0.5, 1.8, d), 0.2 * e }
		s.exposure = F.lerp(0.06, 0.3, d * (1 - e)) + 1.5 * flash + 0.35 * bolt - 0.12 * amber(t) * (1 - d) - 0.05 * F.bump(7.4, 7.7, 8.3, 8.49, t) - 0.25 * F.bump(12.3, 12.46, 12.5, 12.6, t)
		s.saturation = 0.16 + 0.05 * e - 0.12 * d * (1 - e)
		s.contrast = 0.06 + 0.08 * d
		s.bright = 0.12 * flash
		s.bloom = 0.35 + 0.22 * d + 0.9 * flash + 0.12 * amber(t)
		s.clouds = F.lerp(0.42, 0.12, d) -- (the storm has clouds of its own)
		s.stars = 0
		s.focus = if t < 2.4 or (t > 7.3 and t < 8.5) or (t > 11.9 and t < 13.4) then V(0, 4, -20) else V(0, 60, -250)
		s.shadow = if t < 2.4 or (t > 7.3 and t < 8.5) or (t > 11.9 and t < 13.4) then 90 else 460
		-- the sea: clear turquoise; the light in it; the storm on it
		local a = amber(t)
		local still = F.bump(2.0, 2.06, 2.3, 2.7, t)
		X.still = still
		local rough = 1 * (1 - still) + 0.9 * F.bump(2.8, 4.4, 7, 7.5, t) + 0.8 * F.bump(8.6, 9.5, 12.4, 12.6, t) - 0.5 * F.bump(7.4, 7.7, 8.3, 8.5, t)
		local c = F.mix(F.ramp(GLOW, a), F.mix(rgb(16, 62, 90), rgb(120, 44, 14), a), d)
		s.water = { color = c, opacity = F.lerp(0.62, 0.86, d), waves = max(0.03, rough), speed = 11 * (1 - 0.95 * still) + 8 * d, reflect = F.lerp(0.55, 0.75, d) * (1 - 0.6 * a), glow = rgb(255, 110, 16), glowPower = 0.5 * a * (1 - 0.6 * d), time = X.tide, size = 0.42, mirror = (1 - 0.8 * a * (1 - 0.5 * d)) * (1 - 0.35 * e) }
		kit:env(s)
		X.storm, X.ember, X.amber, X.flash, X.breath = d, e, a, flash, breath
	end

	Man.new(X)
	Sea.new(X)
	Fire.new(X)
	Stone.new(X)

	-- the clock of the waves: it stands still for a moment
	local tide, last = 0, 0
	local film: any = { length = Film.LENGTH, beats = Film.beats, X = X }
	function film.at(t: number)
		t = clamp(t, 0, Film.LENGTH)
		X.dt = t - X.t
		X.t = t
		tide = if t < last then t else tide + (t - last) * (1 - 0.94 * F.bump(2.0, 2.06, 2.3, 2.7, t))
		last, X.tide = t, tide
		sky(t)
		camera(t)
		X.man(t)
		body(t)
		X.fire(t)
		X.sea(t)
		X.stone(t)
		flush()
	end
	-- how long the heaviest moment takes to work out here (seconds), before the film starts
	function film.trial(): number
		film.at(11.28)
		local c = os.clock()
		film.at(11.3)
		film.at(11.32)
		local cost = (os.clock() - c) / 2
		table.clear(done)
		for _, e in kit.emitters do
			e.owed, e.rate = 0, 0
		end
		film.at(0)
		return cost
	end
	return film
end
return Film
