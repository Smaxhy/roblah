--[[
	TAILS (BitLeveling, client). A tail is the last thing on an animal to hear about a move: it stays behind
	in a turn, streams out at a run, drops as it jumps, flies up as it falls and whips when it lands. In
	between it does what that kind of animal does with it: a cat's sways slowly and its tip flicks, a wolf's
	wags in bursts, a deer's flicks up white, a lizard's sweeps with its stride. Every piece is a small
	spring that follows the one before it, the same at every frame rate.
	For the mounts (client/BeastGait) and every monster that has one (client/MonsterAnim).

		TailMotion.new(pieces, seed, kind) -> T        kind: a key of TailMotion.KINDS
		TailMotion.step(T, dt, s)                      s: { speed 0..1, turn (rad/s), vy, pitch, stride (rad), calm? }
		TailMotion.at(T, i) -> CFrame                  the i-th piece's own turn
]]
local TailMotion = {}

local sin, clamp, exp, max, min = math.sin, math.clamp, math.exp, math.max, math.min
local TAU = math.pi * 2

-- k, c: the spring; sway, hz: at rest; swing: with the stride; hang, up: how it is held at rest and at a run
-- (above 0 is down); curl: each further piece against the first; drag: how far it stays behind;
-- flick: seconds between two flicks of the tip (and how sharp); wag: bursts of wagging
TailMotion.KINDS = {
	cat = { k = 62, c = 8.5, sway = 0.34, hz = 0.36, swing = 0.13, hang = 0.24, up = -0.10, curl = -0.17, drag = 0.62, flick = { 3.4, 9 } },
	wolf = { k = 82, c = 9.5, sway = 0.13, hz = 0.5, swing = 0.12, hang = 0.20, up = -0.06, curl = -0.05, drag = 0.5, wag = { 7.5, 2.1, 0.5 } },
	deer = { k = 150, c = 12, sway = 0.17, hz = 0.7, swing = 0.10, hang = 0.22, up = -0.42, curl = 0, drag = 0.35, flick = { 2.6, 0, -15 } },
	stub = { k = 140, c = 12, sway = 0.16, hz = 0.8, swing = 0.26, hang = 0.05, up = -0.12, curl = 0, drag = 0.3, wag = { 9, 3.2, 0.34 } },
	lizard = { k = 46, c = 8, sway = 0.24, hz = 0.27, swing = 0.32, hang = 0.10, up = 0.02, curl = -0.05, drag = 0.7, flick = { 5.5, 5 } },
	fiend = { k = 58, c = 7.5, sway = 0.32, hz = 0.45, swing = 0.16, hang = 0.12, up = -0.08, curl = -0.14, drag = 0.66, flick = { 2.8, 10 } },
	sting = { k = 110, c = 10, sway = 0.07, hz = 0.19, swing = 0.05, hang = 0, up = 0, curl = 0, drag = 0.34, flick = { 4.5, 1.6 } },
	fly = { k = 40, c = 6.5, sway = 0.24, hz = 0.35, swing = 0.22, hang = 0.10, up = -0.04, curl = -0.03, drag = 0.8 },
}

function TailMotion.new(pieces: number, seed: number?, kind: string?): any
	local T = { n = pieces, seed = seed or 0, kind = TailMotion.KINDS[kind or "cat"] or TailMotion.KINDS.cat, t = (seed or 0) * 1.7, y = {}, p = {}, vy = {}, vp = {}, next = 1.5 + (seed or 0) % 2, side = 1, run = 0, was = nil :: number?, wasPitch = nil :: number? }
	for i = 1, pieces do
		T.y[i], T.p[i], T.vy[i], T.vp[i] = 0, 0, 0, 0
	end
	return T
end

local STEP = 1 / 60
function TailMotion.step(T: any, dt: number, s: any)
	if dt <= 0 then
		return
	end
	-- (not looked at for a while, or far away: no catching up)
	if dt > 0.25 then
		T.was, T.wasPitch = nil, nil
		dt = 0.25
	end
	local K = T.kind
	T.t += dt
	local t = T.t
	T.run += (clamp(s.speed or 0, 0, 1) - T.run) * (1 - exp(-dt * 6))
	local run = T.run
	local rest = 1 - run
	local turn = clamp(s.turn or 0, -7, 7)
	-- what the body under it just did: a leap, a landing, hindquarters thrown up
	local up = s.vy or 0
	local jolt = if T.was then clamp(up - T.was, -60, 60) else 0
	local tip = if T.wasPitch then clamp((s.pitch or 0) - T.wasPitch, -0.6, 0.6) else 0
	T.was, T.wasPitch = up, s.pitch or 0
	-- its own mind: a flick of the tip, a burst of wagging
	local f = K.flick
	if f and t > T.next then
		T.next = t + f[1] * (0.6 + 0.8 * (0.5 + 0.5 * math.noise(t * 3.1, T.seed + 0.5)))
		T.side = -T.side
		T.vy[T.n] += f[2] * T.side * (0.4 + 0.6 * rest)
		T.vp[T.n] += (f[3] or -f[2] * 0.4) * (0.4 + 0.6 * rest)
	end
	local wag = 0
	if K.wag then
		local w = (t + T.seed * 3.3) % K.wag[1]
		if w < 2.2 then
			wag = sin(w / 2.2 * math.pi) * K.wag[3] * rest
		end
	end
	local idle = K.sway * (0.75 + 0.5 * math.noise(t * 0.23, T.seed + 7.5)) * rest
	local parts = max(1, math.ceil(dt / STEP - 1e-6))
	local h = dt / parts
	for i = 1, T.n do
		local far = i / T.n
		local lag = (i - 1) * 0.95
		local wantY = idle * (0.6 + 0.4 * far) * sin(TAU * K.hz * t - lag) + wag * sin(TAU * (if K.wag then K.wag[2] else 1) * t - lag * 0.6) + K.swing * run * (0.6 + 0.4 * far) * sin((s.stride or 0) - lag)
		local wantP = (if i == 1 then K.hang * rest + K.up * run else K.curl * (0.55 + 0.45 * rest)) + clamp(up * 0.011, -0.55, 0.4) / T.n + (if i > 1 then 0.07 * run * sin((s.stride or 0) * 2 - lag) else K.swing * 0.8 * run * sin((s.stride or 0) - 0.6))
		local k, c = K.k * (1 - 0.2 * (i - 1)), K.c * (1 - 0.12 * (i - 1))
		local vy, vp, y, p = T.vy[i], T.vp[i], T.y[i], T.p[i]
		-- (the tail stays where it was while the body goes: that is what it is behind by)
		local drag = K.drag / T.n * (0.8 + 0.4 * far)
		vy -= turn * drag * dt * 26
		vp += jolt * 0.075 * (0.6 + 0.6 * far) / math.sqrt(T.n)
		vp -= tip * K.drag * 7
		for _ = 1, parts do
			vy += ((wantY - y) * k - vy * c) * h
			vp += ((wantP - p) * k - vp * c) * h
			y += vy * h
			p += vp * h
		end
		-- (never through its own back, nor between its legs)
		local most = if i == 1 then 0.95 else 0.8
		if math.abs(y) > most then
			y, vy = clamp(y, -most, most), vy * 0.3
		end
		local lo, hi = if i == 1 then -1.15 else -0.75, 0.42
		if p < lo or p > hi then
			p, vp = clamp(p, lo, hi), vp * 0.3
		end
		T.vy[i], T.vp[i], T.y[i], T.p[i] = vy, vp, y, p
	end
end

function TailMotion.at(T: any, i: number): CFrame
	return CFrame.Angles(T.p[i], T.y[i], 0)
end

-- the pieces of a tail among a body's joints: { "Tail", "Tail2", ... }
function TailMotion.pieces(has: (string) -> any): { string }
	local out = {}
	for i = 1, 8 do
		local n = if i == 1 then "Tail" else "Tail" .. i
		if not has(n) then
			break
		end
		table.insert(out, n)
	end
	return out
end

return TailMotion
