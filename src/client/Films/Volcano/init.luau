--!native
--!optimize 2
--[[
	A VOLCANO IS BORN OUT OF THE SEA (client/Films; the owner's text: docs/films/VOLCANO.txt). 15.5 seconds, one
	shot: a Hunter on a rock in a calm sea lays a palm on the water, pulls a mountain up out of it, lets it
	erupt, and turns the wave of lava that comes for them to stone with one closed fist.
	This file: the clock of it all, the body, the camera, the sky. Beside it: Mount (the mountain's form and
	the film's own shapes), Sea (water, cracks under it, the burst, the ring wave, steam), Fire (lava, ash,
	lightning, burning rocks, the wave), Stone (the freeze and the end).
	Everything is a function of the time (FilmMath); client/Films/Kit puts it on the screen.

		Film.new(kit) -> film     film.at(t), film.length, film.beats (times and names, for sounds)
	The sea lies at y = 0, the Hunter's rock at (0, 0, 0); they look along -Z, at the mountain (Mount.C).
]]
local F = require(script.Parent:WaitForChild("FilmMath"))
local Piles = require(script.Parent:WaitForChild("Piles"))
local Mount = require(script:WaitForChild("Mount"))
local Sea = require(script:WaitForChild("Sea"))
local Fire = require(script:WaitForChild("Fire"))
local Stone = require(script:WaitForChild("Stone"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, rad, exp, noise = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.rad, math.exp, math.noise
local E, h, hs = F.ease, F.h, F.hs

local Film = { LENGTH = 15.5 }
Film.beats = {
	{ 1.25, "kneel" }, { 2.0, "touch" }, { 3.0, "crack" }, { 4.2, "boil" }, { 5.0, "burst" }, { 6.9, "ring" }, { 7.5, "hush" }, { 7.9, "breath" }, { 8.5, "erupt" },
	{ 9.6, "rock" }, { 10.1, "rock" }, { 10.5, "rock" }, { 10.9, "rock" }, { 11.5, "fall" }, { 12.5, "fist" }, { 12.7, "stone" }, { 13.0, "wind" }, { 14.0, "calm" },
	{ 9.0, "bolt" }, { 9.5, "bolt" }, { 9.86, "bolt" }, { 10.42, "bolt" }, { 10.8, "bolt" }, { 11.2, "bolt" }, { 11.68, "bolt" }, { 12.1, "bolt" }, -- (Fire: BOLTS)
}

-- ── the body: poses in degrees, one smooth line per joint through all of them ──
-- rx whole body back(+)/forward(-) · la ra arms forward · ls rs arms out · ll rl legs forward · lo ro legs out · hx head up · hy head round
local UP = 3.7 -- (the hips over the sea, standing)
local rise = F.at({ { 0, UP }, { 1.18, UP }, { 1.36, UP - 0.12 }, { 1.72, 1.78 }, { 1.95, 1.22 }, { 2.12, 1.2 }, { 2.5, 1.56 }, { 3.2, 2.0 }, { 4.2, 2.75 }, { 4.8, 2.95 }, { 5.02, UP + 0.12 }, { 5.35, UP - 0.12 }, { 6.6, UP - 0.1 }, { 6.9, UP - 0.42 }, { 7.35, UP }, { 7.9, UP - 0.34 }, { 8.38, UP - 0.5 }, { 8.54, UP + 0.1 }, { 9.0, UP - 0.08 }, { 11.3, UP }, { 11.9, UP - 0.16 }, { 12.48, UP - 0.2 }, { 12.6, UP - 0.32 }, { 13.4, UP }, { 15.5, UP } })
local STAND = { rx = 0, la = 2, ra = 4, ls = 5, rs = 5, ll = 1, rl = -2, lo = 4, ro = 4, hx = 0, hy = 0 }
local POSES = {
	{ 0, {} }, { 1.15, {} },
	{ 1.34, { rx = 3, la = -6, ra = -10, ls = 9, rs = 9, ll = 6, rl = -6, hx = -6 } },
	-- down on the right knee, the hand goes to the water
	{ 1.7, { rx = -26, la = 22, ra = 22, ls = 12, rs = 6, ll = 84, rl = -34, hx = -4 } },
	{ 1.98, { rx = -50, la = -4, ra = 52, ls = 22, rs = 3, ll = 108, rl = -30, lo = 6, hx = 14 } },
	{ 2.14, { rx = -52, la = -8, ra = 54, ls = 22, rs = 3, ll = 110, rl = -28, lo = 6, hx = 16 } },
	-- it comes up with them, as heavy as it is: both arms low, then slowly up
	{ 2.55, { rx = -38, la = 28, ra = 34, ls = 14, rs = 14, ll = 88, rl = -26, lo = 7, ro = 7, hx = 26 } },
	{ 3.2, { rx = -25, la = 40, ra = 42, ls = 22, rs = 22, ll = 62, rl = -26, lo = 10, ro = 10, hx = 22 } },
	{ 4.2, { rx = -7, la = 66, ra = 68, ls = 27, rs = 27, ll = 28, rl = -22, lo = 15, ro = 15, hx = 18 } },
	{ 4.82, { rx = 1, la = 88, ra = 90, ls = 30, rs = 30, ll = 18, rl = -20, lo = 17, ro = 17, hx = 20 } },
	{ 5.02, { rx = 12, la = 164, ra = 166, ls = 22, rs = 22, ll = 4, rl = -14, lo = 13, ro = 13, hx = 26 } },
	{ 5.4, { rx = 9, la = 150, ra = 152, ls = 30, rs = 30, ll = 14, rl = -16, lo = 14, ro = 14, hx = 26 } },
	{ 6.4, { rx = 7, la = 138, ra = 142, ls = 34, rs = 34, ll = 12, rl = -14, lo = 13, ro = 13, hx = 24 } },
	-- the wave goes by: braced, one arm before the face
	{ 6.86, { rx = -13, la = 96, ra = 52, ls = -16, rs = 34, ll = 40, rl = -28, lo = 9, ro = 9, hx = -6, hy = 8 } },
	{ 7.12, { rx = -10, la = 90, ra = 40, ls = -12, rs = 32, ll = 36, rl = -26, lo = 9, ro = 9, hx = -2, hy = 6 } },
	{ 7.45, { rx = 1, la = 12, ra = 12, ls = 16, rs = 16, ll = 8, rl = -8, lo = 10, ro = 10, hx = 16 } },
	-- both fists to the hips
	{ 7.95, { rx = -6, la = -22, ra = -22, ls = 20, rs = 20, ll = 20, rl = -6, lo = 21, ro = 21, hx = 18 } },
	{ 8.36, { rx = -15, la = -42, ra = -42, ls = 24, rs = 24, ll = 34, rl = 6, lo = 22, ro = 22, hx = 24 } },
	{ 8.53, { rx = 17, la = 174, ra = 174, ls = 15, rs = 15, ll = -8, rl = -14, lo = 14, ro = 14, hx = 34 } },
	{ 8.75, { rx = 12, la = 166, ra = 166, ls = 21, rs = 21, ll = 4, rl = -14, lo = 14, ro = 14, hx = 30 } },
	{ 9.6, { rx = 10, la = 150, ra = 154, ls = 32, rs = 32, ll = 9, rl = -13, lo = 13, ro = 13, hx = 28, hy = 5 } },
	{ 10.7, { rx = 8, la = 126, ra = 132, ls = 46, rs = 44, ll = 9, rl = -11, lo = 13, ro = 13, hx = 24, hy = -8 } },
	{ 11.4, { rx = 3, la = 40, ra = 58, ls = 40, rs = 34, ll = 9, rl = -9, lo = 12, ro = 12, hx = 16, hy = -2 } },
	-- one open hand, and it closes
	{ 11.95, { rx = -4, la = -10, ra = 96, ls = 22, rs = 6, ll = 24, rl = -20, lo = 10, ro = 10, hx = 16 } },
	{ 12.4, { rx = -7, la = -20, ra = 106, ls = 24, rs = 3, ll = 28, rl = -22, lo = 10, ro = 10, hx = 18 } },
	{ 12.52, { rx = -12, la = -28, ra = 84, ls = 28, rs = -8, ll = 34, rl = -24, lo = 11, ro = 11, hx = 14 } },
	{ 12.72, { rx = -9, la = -24, ra = 91, ls = 26, rs = -4, ll = 31, rl = -23, lo = 11, ro = 11, hx = 15 } },
	{ 13.45, { rx = -5, la = -14, ra = 86, ls = 20, rs = 0, ll = 24, rl = -18, lo = 9, ro = 9, hx = 14 } },
	{ 14.2, { rx = 1, la = 2, ra = 20, ls = 9, rs = 7, ll = 6, rl = -6, lo = 6, ro = 6, hx = 16 } },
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
-- how hard they shake under the weight
local strain = F.at({ { 0, 0 }, { 2.1, 0 }, { 2.7, 0.5 }, { 4.2, 1.3 }, { 4.9, 2.1 }, { 5.06, 0 }, { 7.6, 0 }, { 8.34, 1.3 }, { 8.5, 0 }, { 11.7, 0 }, { 12.4, 1.2 }, { 12.52, 0 }, { 15.5, 0 } })

-- ── the camera: where it is and what it looks at ──
local eyeAt = F.at({
	{ 0, V(3.4, 5.9, 15.2) }, { 1.2, V(3.0, 5.0, 12.6) }, { 1.95, V(5.0, 3.7, 9.2) }, { 2.2, V(5.0, 4.4, 10.4) }, { 2.7, V(2.6, 22, 24) }, { 3.4, V(-3, 46, 54) }, { 4.3, V(-8, 60, 84) }, { 4.95, V(-9, 46, 78) },
	{ 5.4, V(-8, 34, 66) }, { 6.2, V(-4, 17, 42) }, { 6.7, V(-3, 11, 26) }, { 7.1, V(-1, 9, 23) }, { 7.7, V(3.4, 5.4, 15.5) }, { 8.4, V(4.0, 3.5, 11.4) }, { 8.6, V(3.8, 3.6, 13.6) }, { 9.15, V(-3, 11, 46) }, { 9.9, V(-12, 19, 78) },
	{ 10.8, V(-17, 21, 84) }, { 11.45, V(-10, 15, 58) }, { 12.1, V(2.6, 6.2, 20) }, { 12.5, V(4.6, 5.0, 16.4) }, { 13.0, V(5.2, 5.6, 18.4) }, { 13.4, V(7, 9, 24) }, { 14.1, V(20, 36, 78) }, { 14.75, V(36, 62, 138) }, { 15.05, V(39, 67, 150) }, { 15.5, V(39.7, 68.2, 152.6) },
})
local lookAt = F.at({
	{ 0, V(0, 4.9, -14) }, { 1.2, V(0, 3.7, -12) }, { 1.95, V(0.4, 1.4, -4) }, { 2.2, V(0.2, 0.9, -7) }, { 2.7, V(0, 0, -36) }, { 3.4, V(0, 4, -110) }, { 4.3, V(0, 28, -190) }, { 4.95, V(0, 47, -240) },
	{ 5.4, V(0, 56, -220) }, { 6.2, V(0, 62, -180) }, { 6.7, V(0, 62, -170) }, { 7.1, V(0, 56, -160) }, { 7.7, V(0, 38, -90) }, { 8.4, V(-1, 30, -60) }, { 8.6, V(-1, 48, -60) }, { 9.15, V(0, 88, -100) }, { 9.9, V(0, 108, -130) },
	{ 10.8, V(0, 98, -130) }, { 11.45, V(0, 60, -130) }, { 12.1, V(0, 26, -60) }, { 12.5, V(0, 21, -34) }, { 13.0, V(0, 22, -36) }, { 13.4, V(0, 28, -56) }, { 14.1, V(-4, 74, -200) }, { 14.75, V(-6, 106, -300) }, { 15.05, V(-6, 112, -320) }, { 15.5, V(-6, 112.8, -322) },
})
local lens = F.at({ { 0, 58 }, { 1.95, 54 }, { 2.3, 60 }, { 3.4, 68 }, { 4.9, 66 }, { 5.12, 74 }, { 6.4, 74 }, { 7.6, 68 }, { 8.4, 70 }, { 8.6, 88 }, { 9.2, 84 }, { 10.8, 82 }, { 11.5, 78 }, { 12.5, 78 }, { 13.2, 74 }, { 14.6, 72 }, { 15.5, 71.5 } })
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
	-- when the cold reaches a place: from the Hunter outwards, and last into the crater
	function X.cold(p: Vector3): number
		local d = p.Magnitude
		return X.FIST + 0.02 + 0.4 * (d / 560) ^ 0.75 + 0.14 * clamp(p.Y / 470, 0, 1)
	end

	-- ── the body ──
	local function body(t: number)
		local s = strain(t)
		local shake = V(noise(t * 17, 1), noise(t * 19, 2), noise(t * 16, 3)) * s * 0.09
		local wind = F.bump(5.05, 5.4, 6.7, 7.4, t) + F.bump(8.52, 8.7, 11.4, 12.4, t) + 0.8 * F.bump(12.5, 12.6, 12.9, 13.5, t)
		local breath = sin(t * 2.1) * 1.3 * (1 - 0.6 * min(1, s))
		local gust = wind * (1.6 * sin(t * 9.3) + 1.2 * sin(t * 14.1 + 1))
		-- (they stand at the front of the rock, and lean a little further out to reach the water)
		local reach = F.bump(1.3, 1.9, 2.2, 3.2, t)
		local jolt = -0.16 * F.hit(t - 12.5, 0.07) * (if t < 13 then 1 else 0)
		local root = CF(V(0, rise(t), -0.5 * reach - jolt) + shake) * CFrame.Angles(0, rad(3 * F.bump(11.6, 12, 13.2, 14, t)), 0) * CFrame.Angles(rad(joint.rx(t) + gust * 0.35 + noise(t * 13, 7) * s * 1.6), 0, rad(noise(t * 11, 8) * s * 1.4))
		-- (the hips give way first: everything above follows a moment later)
		local function a(name: string, lag: number, amp: number): number
			return joint[name](max(0, t - lag)) + noise(t * 15, #name + string.byte(name) * 0.37) * s * amp
		end
		local torso = root
		local head = torso * CF(0, 1, 0) * CFrame.Angles(rad(a("hx", 0.03, 2) + breath * 0.4), rad(a("hy", 0.02, 2)), 0) * CF(0, 0.5, 0)
		local function arm(k: number, p: string, q: string): CFrame
			return torso * CF(k, 0.5, 0) * CFrame.Angles(0, 0, k * rad(a(q, 0.025, 4) + breath * 0.5 + gust * 0.6)) * CFrame.Angles(rad(a(p, 0.025, 4) + gust * 0.8 * k), 0, 0) * CF(k * 0.5, -0.5, 0)
		end
		local function leg(k: number, p: string, q: string): CFrame
			return torso * CF(k * 0.5, -1, 0) * CFrame.Angles(0, 0, k * rad(a(q, 0, 1))) * CFrame.Angles(rad(a(p, 0.02, 1.5)), 0, 0) * CF(0, -1, 0)
		end
		local right = arm(1, "ra", "rs")
		kit:body({ torso = torso, head = head, left = arm(-1, "la", "ls"), right = right, leftLeg = leg(-1, "ll", "lo"), rightLeg = leg(1, "rl", "ro") })
		X.root, X.palm = root, right * V(0, -1.05, 0)
	end
	X.PALM = V(1.4, -0.1, -2.5) -- (where it meets the water)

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
		body(t)
		camera(t)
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
