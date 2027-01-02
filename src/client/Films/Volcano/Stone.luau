--!native
--!optimize 2
--[[
	THE END (film "volcano"): the fist closes, the cold runs outwards from him, a ring of wind blows the
	sky clean; a thread of smoke, and the last sparks sinking like snow.
		Stone.new(X)     adds X.stone(t)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.exp
local E, h, hs = F.ease, F.h, F.hs
local Stone = {}

function Stone.new(X: any)
	local kit, low, many, Mount, C = X.kit, X.low, X.many, X.MOUNT, X.C
	local H = Mount.H
	local thread = {}
	for i = 1, 6 do
		thread[i] = kit:beam({ emission = 0.05, fade = 0 })
	end
	local snow = kit:emitter({ tex = "star", colors = { rgb(255, 214, 130), rgb(255, 120, 40), rgb(120, 40, 24) }, size = { { 0, 0.34 }, { 0.7, 0.28 }, { 1, 0.05 } }, clear = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 1.6, 2.8 }, speed = { 0.6, 2.4 }, spread = { 40, 40 }, accel = V(0.5, -0.8, 0.3), emission = 1, box = V(60, 16, 50) })
	local wisp = kit:emitter({ tex = "smoke", color = rgb(236, 240, 244), size = { { 0, 2 }, { 1, 9 } }, clear = { { 0, 0.75 }, { 0.4, 0.82 }, { 1, 1 } }, life = { 0.7, 1.4 }, speed = { 3, 9 }, spread = { 20, 20 }, box = V(90, 1, 26) })
	local flake = X.pile({ mesh = "pebble", n = 90, mat = "Neon", cast = false })
	local lamp = kit:light()

	local function wind(t: number)
		local a = t - X.FIST
		if a < 0 or a > 1.6 then
			return
		end
		for i = 0, 3 do
			local s = (a - 0.05 - 0.07 * i) / (0.95 - 0.08 * i)
			if s > 0 and s < 1 then
				local r = 2 + (990 - 190 * i) * s ^ 1.5
				X.hoop.add(CF(X.HE.X, 1.4 + 1.5 * i, X.HE.Z), V(r, 6 + r * 0.12, r), rgb(238, 248, 255), 1 - (0.13 - 0.02 * i) * (1 - s) ^ 1.2)
			end
		end
		-- a low wall of spray runs with it
		local s = (a - 0.1) / 0.9
		if s > 0 and s < 1 then
			local n = many(84)
			local r = 6 + 700 * s ^ 1.5
			for i = 1, n do
				local w = i / n * 2 * pi + 0.03 * hs(i, 1)
				local z = (2 + r * 0.055) * (0.7 + 0.6 * h(i, 2))
				local p = V(sin(w) * r, z * 0.3 + 1, cos(w) * r)
				-- (not through the camera's own face)
				if r > 30 and (p - X.eye).Magnitude > z + 9 then
					X.puff.add(CF(p) * CFrame.Angles(-a * 9 + i, w, i), V(z * 1.6, z * 0.8, z), rgb(244, 249, 252), 0.35 + 0.65 * s ^ 1.3)
				end
			end
		end
	end

	local function calm(t: number)
		-- one thin white line of smoke out of the crater
		local k = E.io(F.span(13.1, 14.3, t))
		if k > 0.01 then
			local p = C + V(4, H - 74, 6)
			local at = p
			for i, b in thread do
				local s = i / #thread
				local q = p + V(26 * sin(s * 5.2 - t * 0.35) * s + 120 * s * s, 470 * s * (0.35 + 0.65 * k), -40 * s)
				local lean = V(18 * cos(s * 5.2 - t * 0.35), 78, 0) * (0.35 + 0.65 * k) * 0.36
				b:set(at, q, lean, lean, 10 + 34 * (s - 1 / #thread), 10 + 34 * s, rgb(252, 253, 255), 1 - k * (0.92 - 0.74 * s))
				at = q
			end
		else
			for _, b in thread do
				b:off()
			end
		end
		-- the last sparks
		local f = F.bump(12.7, 13.3, 15.1, 16.2, t)
		snow.at = CF((X.eye or V(0, 0, 0)) * 0.42 + V(0, 11, -4))
		snow.rate = 34 * f
		wisp.at = CF(0, 1, -34)
		wisp.rate = 26 * F.bump(12.58, 12.7, 13.6, 14.6, t)
		if f > 0.01 then
			for i = 1, many(90) do
				local s = (t * (0.17 + 0.1 * h(i, 1)) + h(i, 2)) % 1
				local far = h(i, 3)
				local p = V(62 * hs(i, 4) * (0.35 + far) + 3 * sin(t * 1.1 + i), 34 * (1 - s) + 0.6, -34 + 62 * hs(i, 5) * (0.35 + far) + 3 * cos(t * 0.9 + i * 2))
				local z = (0.16 + 0.2 * h(i, 6)) * f * min(1, (1 - s) * 6)
				flake.add(CF(p) * CFrame.Angles(t * 2 + i, t + i, 0), z, F.mix(rgb(255, 178, 76), rgb(200, 50, 20), s), 0)
			end
		end
	end

	function X.stone(t: number)
		wind(t)
		calm(t)
		-- the fist: a short, white spark in the hand
		local a = t - X.FIST
		if a > 0 and a < 0.4 and X.palm then
			lamp:set(X.palm, rgb(214, 232, 255), 6 * exp(-a / 0.09), 44)
		else
			lamp:off()
		end
	end
end
return Stone
