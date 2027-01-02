--!native
--!optimize 2
--[[
	WHO DOES IT (film "volcano"): Korvane, the Waker, a huge man out of THE SYSTEM (client/Films/Waker). He comes out of
	a line of pale light in front of the Hunter's rock, looks at them, turns his back and lays a palm on the sea. When the
	wave is stone he looks round once more, and folds away into the same line of light.
		Man.new(X)     adds X.man(t), and X.palm (where his arm ends), X.HE (his place), X.PALM (where it meets the water)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Waker = require(script.Parent.Parent:WaitForChild("Waker"))
local V, CF, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.new
local sin, cos, rad, max, min, abs, noise, pi = math.sin, math.cos, math.rad, math.max, math.min, math.abs, math.noise, math.pi
local E, h, hs = F.ease, F.h, F.hs
local Man = {}

-- rx whole body back(+)/forward(-) · la ra arms forward · ls rs arms out · ll rl legs forward · lo ro legs out · hx head up · hy head round
local STAND = { rx = 0, la = 2, ra = 4, ls = 9, rs = 9, ll = 2, rl = -3, lo = 6, ro = 6, hx = 0, hy = 0 }
local POSES = {
	-- (facing the Hunter, and down at them)
	{ 0, { rx = -6, la = -14, ra = -12, ls = 20, rs = 20, ll = 10, rl = -10, hx = -14 } }, { 0.45, { rx = -9, la = -18, ra = -14, ls = 24, rs = 22, ll = 20, rl = -12, hx = -14 } },
	{ 0.75, { rx = -3, ls = 14, rs = 14, hx = -20 } }, { 0.98, { la = 14, ra = -12, ll = 22, rl = -10, hx = -6 } }, { 1.2, { rx = -2, la = -8, ra = 6, ll = 12, rl = -12 } },
	-- down, and the arm goes to the water
	{ 1.66, { rx = -34, la = 20, ra = 46, ls = 16, rs = 8, ll = 80, rl = -10, hx = 2 } },
	{ 1.98, { rx = -66, la = -2, ra = 94, ls = 26, rs = 3, ll = 126, rl = 6, hx = 24 } },
	{ 2.14, { rx = -68, la = -6, ra = 96, ls = 26, rs = 3, ll = 128, rl = 8, hx = 26 } },
	-- it comes up with him, as heavy as it is: both arms low, then slowly up
	{ 2.55, { rx = -50, la = 40, ra = 50, ls = 16, rs = 16, ll = 104, rl = -6, lo = 7, ro = 7, hx = 30 } },
	{ 3.2, { rx = -32, la = 48, ra = 50, ls = 24, rs = 24, ll = 78, rl = -20, lo = 10, ro = 10, hx = 26 } },
	{ 4.2, { rx = -9, la = 66, ra = 68, ls = 29, rs = 29, ll = 42, rl = -28, lo = 15, ro = 15, hx = 18 } },
	{ 4.82, { rx = 1, la = 88, ra = 90, ls = 32, rs = 32, ll = 20, rl = -22, lo = 17, ro = 17, hx = 20 } },
	{ 5.02, { rx = 12, la = 158, ra = 160, ls = 26, rs = 26, ll = 2, rl = -18, lo = 13, ro = 13, hx = 24 } },
	{ 5.4, { rx = 9, la = 146, ra = 148, ls = 34, rs = 34, ll = 10, rl = -18, lo = 14, ro = 14, hx = 24 } },
	{ 6.4, { rx = 7, la = 134, ra = 138, ls = 38, rs = 38, ll = 10, rl = -16, lo = 13, ro = 13, hx = 22 } },
	-- the wave parts on him: he doesn't even look. One arm, held against it
	{ 6.84, { rx = -5, la = 10, ra = 92, ls = 22, rs = 6, ll = 26, rl = -20, lo = 11, ro = 11, hx = 2 } },
	{ 7.12, { rx = -3, la = 4, ra = 84, ls = 20, rs = 10, ll = 22, rl = -18, lo = 11, ro = 11, hx = 4 } },
	{ 7.45, { rx = 1, la = 12, ra = 12, ls = 18, rs = 18, ll = 8, rl = -8, lo = 11, ro = 11, hx = 14 } },
	{ 7.95, { rx = -6, la = -22, ra = -22, ls = 24, rs = 24, ll = 20, rl = -8, lo = 20, ro = 20, hx = 16 } },
	{ 8.36, { rx = -15, la = -42, ra = -42, ls = 28, rs = 28, ll = 36, rl = -4, lo = 21, ro = 21, hx = 22 } },
	{ 8.53, { rx = 15, la = 164, ra = 164, ls = 22, rs = 22, ll = -6, rl = -20, lo = 14, ro = 14, hx = 28 } },
	{ 8.75, { rx = 11, la = 156, ra = 156, ls = 28, rs = 28, ll = 2, rl = -18, lo = 14, ro = 14, hx = 26 } },
	{ 9.6, { rx = 9, la = 142, ra = 146, ls = 38, rs = 38, ll = 6, rl = -16, lo = 14, ro = 14, hx = 24, hy = 5 } },
	{ 10.7, { rx = 7, la = 120, ra = 126, ls = 52, rs = 50, ll = 6, rl = -14, lo = 14, ro = 14, hx = 20, hy = -8 } },
	{ 11.4, { rx = 3, la = 36, ra = 52, ls = 42, rs = 36, ll = 8, rl = -11, lo = 13, ro = 13, hx = 14, hy = -2 } },
	-- one arm up to it, and he closes it off
	{ 11.95, { rx = -4, la = -10, ra = 100, ls = 26, rs = 8, ll = 24, rl = -20, lo = 11, ro = 11, hx = 14 } },
	{ 12.4, { rx = -7, la = -20, ra = 112, ls = 28, rs = 5, ll = 28, rl = -22, lo = 11, ro = 11, hx = 16 } },
	{ 12.52, { rx = -12, la = -28, ra = 86, ls = 32, rs = -6, ll = 34, rl = -24, lo = 12, ro = 12, hx = 12 } },
	{ 12.72, { rx = -9, la = -24, ra = 93, ls = 30, rs = -2, ll = 31, rl = -23, lo = 12, ro = 12, hx = 13 } },
	-- he looks round
	{ 13.0, { rx = -2, la = -6, ra = 40, ls = 18, rs = 10, ll = 16, rl = -14, hx = 4, hy = 24 } }, { 13.22, { la = 12, ra = 8, ll = -12, rl = 16, hx = -6, hy = 10 } },
	{ 13.5, { rx = -5, la = -4, ra = -2, ls = 14, rs = 14, ll = 8, rl = -8, hx = -18 } }, { 13.75, { rx = -5, la = -4, ra = -2, ls = 14, rs = 14, ll = 8, rl = -8, hx = -20 } },
	{ 14.05, { rx = 2, la = 30, ra = 30, ls = -14, rs = -14, ll = 2, rl = -2, lo = 0, ro = 0, hx = -6 } }, { 15.5, { rx = 2, la = 30, ra = 30, ls = -14, rs = -14, ll = 2, rl = -2, lo = 0, ro = 0, hx = -6 } },
}
local joint = {}
for name, still in STAND do
	local keys = {}
	for _, p in POSES do
		table.insert(keys, { p[1], p[2][name] or still })
	end
	joint[name] = F.at(keys)
end
-- how high the hips are over the floor when the foot that reaches lowest stands on it (all in degrees)
function Man.hips(rx: number, ll: number, rl: number, lo: number, ro: number): number
	local function drop(l: number, out: number): number
		local w = rad(l + rx)
		return 2 * cos(w) * cos(rad(out)) + 0.46 * abs(sin(w))
	end
	return cos(rad(rx)) + max(drop(ll, lo), drop(rl, ro))
end

function Man.new(X: any)
	local kit = X.kit
	local S = Waker.SIZE
	local FOOT = 1.5
	X.HE = V(11.5, FOOT, -15.5)
	local he = Waker.new(kit)
	local LIGHT = Waker.LIGHT
	if not kit.Shapes.has("wakerTear") then
		-- a tear in the air: 1 high, as wide as it is asked to be, with teeth
		kit.Shapes.add("wakerTear", function()
			local m = kit.Shapes.tools.new()
			local n, l, r = 14, {}, {}
			for i = 0, n do
				local y = i / n - 0.5
				local w = (1 - (2 * abs(y)) ^ 1.7) * 0.5
				l[i] = V(-w * (0.55 + 0.5 * h(i, 1)) + 0.12 * sin(i * 2.3) * w, y + 0.02 * hs(i, 3), 0)
				r[i] = V(w * (0.55 + 0.5 * h(i, 2)) + 0.12 * sin(i * 2.3) * w, y + 0.02 * hs(i, 4), 0)
			end
			for i = 0, n - 1 do
				kit.Shapes.tools.flat(m, { l[i], r[i], r[i + 1], l[i + 1] }, C3(1, 1, 1))
				kit.Shapes.tools.flat(m, { l[i + 1], r[i + 1], r[i], l[i] }, C3(1, 1, 1))
			end
			return m
		end)
	end
	local tear = X.pile({ mesh = "wakerTear", n = 2, mat = "Neon", color = LIGHT, cast = false, fixed = true, only = true })
	local shard = X.pile({ mesh = "pebble", n = 54, mat = "Slate", color = C3(0.16, 0.16, 0.19) })
	local lamp = kit:light()
	local strain = F.at({ { 0, 0 }, { 2.1, 0 }, { 2.7, 0.4 }, { 4.2, 0.9 }, { 4.9, 1.5 }, { 5.06, 0 }, { 7.6, 0 }, { 8.34, 1 }, { 8.5, 0 }, { 11.7, 0 }, { 12.4, 0.9 }, { 12.52, 0 }, { 15.5, 0 } })
	local yaw = F.at({ { 0, 150 }, { 0.74, 150 }, { 1.22, 30 }, { 1.7, 44 }, { 2.25, 44 }, { 3.1, 0 }, { 11.6, 0 }, { 12, 3 }, { 12.84, 3 }, { 13.38, 152 }, { 15.5, 152 } })
	-- how much of him is there: out of the light, and back into it
	local there = F.at({ { 0, 0.3 }, { 0.2, 0.86 }, { 0.36, 1.02 }, { 0.5, 1 }, { 13.86, 1 }, { 13.98, 0.94 }, { 14.3, 0 }, { 15.5, 0 } })
	local open = F.at({ { 0, 1 }, { 0.16, 1.25 }, { 0.52, 0.18 }, { 0.7, 0 }, { 13.74, 0 }, { 13.95, 0.5 }, { 14.2, 1.2 }, { 14.42, 0.3 }, { 14.6, 0 }, { 15.5, 0 } })
	local halo = F.at({ { 0, 4.4 }, { 0.3, 2.0 }, { 0.62, 1 }, { 8.4, 0.92 }, { 8.54, 1.5 }, { 9.2, 1.15 }, { 12.44, 0.9 }, { 12.56, 1.7 }, { 13.2, 1 }, { 13.8, 1 }, { 14.1, 1.6 }, { 15.5, 1.6 } })
	local lit = F.at({ { 0, 1.1 }, { 0.6, 0.9 }, { 1.9, 0.8 }, { 2.04, 1.1 }, { 2.6, 0.85 }, { 4.9, 1.1 }, { 7.4, 0.8 }, { 8.4, 1.1 }, { 9.4, 0.85 }, { 11.8, 0.85 }, { 12.48, 1.15 }, { 13, 0.9 }, { 13.8, 0.9 }, { 14, 1.15 }, { 15.5, 1.15 } })
	local step = F.at({ { 0, 0.1 }, { 0.34, 1 }, { 14.2, 1 }, { 14.85, 0 }, { 15.5, 0 } }) -- (the plate he stands on: it comes up, and goes under)

	local function limbs(t: number): any
		local s = strain(t)
		local function a(name: string, lag: number, amp: number): number
			return joint[name](max(0, t - lag)) + noise(t * 12, #name + string.byte(name) * 0.37) * s * amp
		end
		local wind = X.gust or 0
		local sway = wind * (1.1 * sin(t * 6.3) + 0.8 * sin(t * 9.1 + 1))
		local breath = sin(t * 1.5) * 1.2 * (1 - 0.5 * min(1, s))
		local rx, ll, rl, lo, ro = joint.rx(t) + 0.25 * sway, a("ll", 0, 0), a("rl", 0, 0), joint.lo(t), joint.ro(t)
		local reach = F.bump(1.3, 1.9, 2.2, 3.2, t)
		local torso = CF(0, Man.hips(rx, ll, rl, lo, ro), -0.55 * reach) * A(rad(rx), 0, rad(noise(t * 9, 8) * s))
		local function arm(k: number, p: string, q: string): CFrame
			return torso * CF(k, 0.5, 0) * A(0, 0, k * rad(a(q, 0.05, 3) + breath + sway * 0.4)) * A(rad(a(p, 0.05, 3) + sway * 0.5 * k), 0, 0) * CF(k * 0.5, -0.5, 0)
		end
		local function leg(k: number, l: number, o: number): CFrame
			return torso * CF(k * 0.5, -1, 0) * A(0, 0, k * rad(o)) * A(rad(l), 0, 0) * CF(0, -1, 0)
		end
		return {
			torso = torso, head = torso * CF(0, 1, 0) * A(rad(a("hx", 0.06, 1.5) + breath * 0.4), rad(a("hy", 0.04, 1.5)), 0) * CF(0, 0.5, 0),
			left = arm(-1, "la", "ls"), right = arm(1, "ra", "rs"), leftLeg = leg(-1, ll, lo), rightLeg = leg(1, rl, ro),
		}
	end
	local function at(t: number): (any, CFrame)
		local k = there(t)
		local base = CF(X.HE) * A(0, rad(yaw(t)), 0)
		-- (folding: everything of him is drawn to a line over his feet)
		return Waker.spread(base * CF(0, 2.9 * S * (1 - k), 0), S * max(0.02, k), limbs(t)), base
	end
	-- where his arm meets the water, worked out from how he kneels
	X.PALM = (at(2.06).right * V(0, -1.05 * S, 0)) * V(1, 0, 1) + V(0, -0.1, 0)

	function X.man(t: number)
		local w = F.bump(5.05, 5.4, 6.7, 7.4, t) + F.bump(8.52, 8.7, 11.4, 12.4, t) + 0.8 * F.bump(12.5, 12.6, 12.9, 13.5, t)
		X.gust = w
		local k, o, up = there(t), open(t), step(t)
		local body, base = at(t)
		X.palm = body.right * V(0, -1.05 * body.size, 0)
		he.set(t, body, {
			wind = w * 1.1 + 0.9 * F.bump(0, 0.05, 0.3, 0.9, t) + 0.35 * F.bump(13, 13.2, 13.4, 13.8, t) + 1.2 * F.bump(13.8, 14, 14.3, 14.4, t), lit = lit(t), halo = halo(t), floor = FOOT,
			fade = if k < 0.06 then 1 else 0, step = if up > 0.02 then CF(X.HE - V(0, 4.5 * (1 - up), 0)) * A(0, 0.35, 0) else nil,
		})
		local heart = X.HE + V(0, 2.9 * S, 0)
		if o > 0.01 then
			local face = CFrame.lookAt(heart, V(X.eye and X.eye.X or 3, heart.Y, X.eye and X.eye.Z or 15))
			local high = S * (4.6 + 3.2 * min(1, o))
			tear.add(face * CF(0, 0, 2.4), V(S * 1.1 * o * (0.9 + 0.1 * sin(t * 40)), high, 1), C3(1, 1, 1), 0)
			tear.add(face * CF(0.2, 0, 2.6) * A(0, 0, 0.05), V(S * 2.0 * o, high * 0.86, 1), LIGHT, 0.62)
			lamp:set(heart + V(-2, 2, 5), LIGHT, 1.5 * min(1, o), 46)
		else
			-- (a little light of his own, so that black stone is never one black shape)
			local near = F.bump(0.3, 0.7, 1.8, 2.4, t) + 1.6 * F.bump(6.2, 6.8, 8.3, 8.5, t) + F.bump(11.8, 12.2, 13.7, 14, t)
			if near > 0.01 then
				lamp:set(X.HE + V(-9, 12, 13), LIGHT, 1.5 * near, 42)
			else
				lamp:off()
			end
		end
		-- pieces of stone: they fly together into him, and off him again
		local a, b = 1 - F.span(0, 0.55, t), F.span(13.84, 14.75, t)
		local q = if t < 1 then a else b
		if q > 0.01 and q < 0.99 then
			for i = 1, X.many(54) do
				local w2 = i * 2.4 + q * 1.5
				local r = (2 + 26 * h(i, 1)) * (if t < 1 then q ^ 1.3 else E.out(q))
				local y = (h(i, 2) * 5.6) * S + (if t < 1 then 6 * q * hs(i, 3) else 8 * q * hs(i, 3) - 26 * q * q * h(i, 4))
				local p = V(X.HE.X + cos(w2) * r, FOOT + y, X.HE.Z + sin(w2) * r * 0.7)
				if p.Y > -0.5 then
					shard.add(CF(p) * A(i + q * 9, i * 2 + q * 6, 0), (0.5 + 1.1 * h(i, 5)) * min(1, 5 * (1 - q)) * min(1, q * 8), nil, 0)
				end
			end
		end
	end
end
return Man
