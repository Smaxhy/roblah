--!native
--!optimize 2
--[[
	THE FILMS' ARITHMETIC (client/Films). Everything in a film is a function of its time: the same second
	always looks the same, whatever the frame rate, and any second can be drawn by itself (tools/films).
	Plain Luau, no Roblox services.

		F.at(keys) -> (t) -> value     keys = { { time, value, slope? } ... } numbers or vectors, one smooth
		                               line through all of them (no overshoot unless a slope asks for it)
		F.ease.<name>(x)               x 0..1 -> 0..1
		F.span(a, b, t)                0 before a, 1 after b, straight between
		F.settle(t, beats, damp)       0 -> 1, a little too far, and settled: heavy things
		F.h(i, j?) , F.hv(i)           the same "random" number (0..1) or unit vector for the same place
]]
local F = {}
local floor, sin, cos, exp, pi, clamp, abs, sqrt, max, min = math.floor, math.sin, math.cos, math.exp, math.pi, math.clamp, math.abs, math.sqrt, math.max, math.min
local V = Vector3.new

function F.span(a: number, b: number, t: number): number
	return clamp((t - a) / (b - a), 0, 1)
end
function F.lerp(a: any, b: any, k: number): any
	return a + (b - a) * k
end
local E = {}
F.ease = E
function E.io(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function E.io5(x: number): number
	x = clamp(x, 0, 1)
	return x * x * x * (x * (6 * x - 15) + 10)
end
function E.out(x: number): number
	x = 1 - clamp(x, 0, 1)
	return 1 - x * x
end
function E.out3(x: number): number
	x = 1 - clamp(x, 0, 1)
	return 1 - x * x * x
end
function E.out5(x: number): number
	x = 1 - clamp(x, 0, 1)
	return 1 - x * x * x * x * x
end
function E.into(x: number): number
	x = clamp(x, 0, 1)
	return x * x
end
function E.into3(x: number): number
	x = clamp(x, 0, 1)
	return x * x * x
end
function F.io(a: number, b: number, t: number): number
	return E.io((t - a) / (b - a))
end
-- (a window: up between a and b, down between c and d)
function F.bump(a: number, b: number, c: number, d: number, t: number): number
	return E.io((t - a) / (b - a)) * (1 - E.io((t - c) / (d - c)))
end
-- a stroke that starts at once and dies away
function F.hit(t: number, fall: number): number
	return if t < 0 then 0 else exp(-t / fall)
end
function F.settle(t: number, beats: number, damp: number): number
	return if t <= 0 then 0 else 1 - exp(-damp * t) * cos(2 * pi * beats * t)
end

function F.h(i: number, j: number?): number
	local s = sin(i * 127.1 + (j or 0) * 311.7 + 0.137) * 43758.5453
	return s - floor(s)
end
local h = F.h
function F.hs(i: number, j: number?): number -- -1..1
	return h(i, j) * 2 - 1
end
function F.hv(i: number): Vector3
	local z, a = h(i, 7) * 2 - 1, h(i, 13) * 2 * pi
	local r = sqrt(max(0, 1 - z * z))
	return V(r * cos(a), z, r * sin(a))
end
F.noise = math.noise
-- three octaves, about -1..1
function F.fbm(x: number, y: number, z: number): number
	return math.noise(x, y, z) + math.noise(x * 2.03, y * 2.03, z * 2.03 + 9) * 0.5 + math.noise(x * 4.1, y * 4.1, z * 4.1 + 23) * 0.25
end

-- one smooth line through keys (monotone where the keys are, so nothing swings past what was asked)
function F.at(keys: { any }): (number) -> any
	local n = #keys
	local ts, vs, ms = {}, {}, {}
	for i, k in keys do
		ts[i], vs[i] = k[1], k[2]
	end
	local isNum = type(vs[1]) == "number"
	local function slope(i: number): any
		if keys[i][3] ~= nil then
			return keys[i][3]
		end
		if i == 1 or i == n then
			return vs[1] * 0
		end
		local d0, d1 = (vs[i] - vs[i - 1]) / (ts[i] - ts[i - 1]), (vs[i + 1] - vs[i]) / (ts[i + 1] - ts[i])
		if isNum then
			if d0 * d1 <= 0 then
				return 0
			end
			return 2 * d0 * d1 / (d0 + d1)
		end
		local function one(a: number, b: number): number
			return if a * b <= 0 then 0 else 2 * a * b / (a + b)
		end
		return V(one(d0.X, d1.X), one(d0.Y, d1.Y), one(d0.Z, d1.Z))
	end
	for i = 1, n do
		ms[i] = slope(i)
	end
	return function(t: number): any
		if t <= ts[1] then
			return vs[1]
		elseif t >= ts[n] then
			return vs[n]
		end
		local i = 1
		while ts[i + 1] < t do
			i += 1
		end
		local w = ts[i + 1] - ts[i]
		local k = (t - ts[i]) / w
		local k2, k3 = k * k, k * k * k
		return vs[i] * (2 * k3 - 3 * k2 + 1) + ms[i] * ((k3 - 2 * k2 + k) * w) + vs[i + 1] * (3 * k2 - 2 * k3) + ms[i + 1] * ((k3 - k2) * w)
	end
end

-- colours
function F.mix(a: Color3, b: Color3, k: number): Color3
	k = clamp(k, 0, 1)
	return Color3.new(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k)
end
function F.times(a: Color3, k: number): Color3
	return Color3.new(clamp(a.R * k, 0, 1), clamp(a.G * k, 0, 1), clamp(a.B * k, 0, 1))
end
-- a colour along a row of them, x 0..1
function F.ramp(list: { Color3 }, x: number): Color3
	local n = #list - 1
	x = clamp(x, 0, 1) * n
	local i = min(floor(x), n - 1)
	return F.mix(list[i + 1], list[i + 2], x - i)
end

-- a frame at p whose +Y runs along `dir`, turned so that +Z is as near `face` as it can be
function F.along(p: Vector3, dir: Vector3, face: Vector3): CFrame
	local y = dir.Unit
	local x = y:Cross(face)
	if x.Magnitude < 1e-4 then
		x = y:Cross(V(0.31, 0.2, 0.93))
	end
	x = x.Unit
	return CFrame.fromMatrix(p, x, y, x:Cross(y))
end
return F
