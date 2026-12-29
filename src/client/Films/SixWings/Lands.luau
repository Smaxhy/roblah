--!native
--!optimize 2
--[[
	THE SIX LANDS and what each can do. The ground itself (hills, sea bed, water) is laid under the plain
	before the film starts (X.kit:land: Roblox's own terrain, never less than 4 studs down); what stands on it
	comes up behind the feathers and goes when the wall of wind reaches it. Then the powers, each seen behind
	the Hunter as the camera passes: storm, wave, spears, volcanoes, tree, floating rocks.
		Lands.new(X) -> X.lands(t)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, rad, floor, sqrt, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.rad, math.floor, math.sqrt, math.exp
local E, h, hs = F.ease, F.h, F.hs
local noise = math.noise

local Lands = {}

-- ═════ THE GROUND ═════
-- (y of the floor, its color in the preview, the water's height or nil, Roblox's material)
local TOP = -4.3
function Lands.ground(L0: number): (number, number) -> (number, Color3, number?, string)
	local function one(k: number, x: number, z: number, r: number): (number, Color3, number?, string)
		if k == 1 then
			-- dunes, one behind the other, ripples over them
			local w = x * 0.035 + 1.4 * noise(x * 0.012, z * 0.012, 3)
			local s = (w + z * 0.018) % 1
			local y = -10.2 + 5 * (if s < 0.72 then (s / 0.72) ^ 1.6 else ((1 - s) / 0.28) ^ 1.3) + 0.9 * noise(x * 0.03, z * 0.03, 8)
			return min(y, TOP), F.mix(rgb(196, 146, 84), rgb(244, 204, 138), clamp((y + 10) / 6, 0, 1)), nil, "Sand"
		elseif k == 2 then
			return -20 + 4 * noise(x * 0.02, z * 0.02, 1), rgb(38, 96, 104), -6.2, "Sand"
		elseif k == 3 then
			local crack = abs(noise(x * 0.022, z * 0.022, 5))
			local y = -8.6 + 3.4 * noise(floor(x / 9) * 0.31, floor(z / 9) * 0.31, 2) + 1.6 * noise(x * 0.03, z * 0.03, 4)
			if crack < 0.035 then
				return -14, rgb(48, 134, 190), nil, "Glacier"
			end
			local snow = noise(x * 0.018, z * 0.018, 9) > 0.02
			return min(y, TOP), if snow then rgb(232, 240, 250) else rgb(158, 208, 236), nil, if snow then "Snow" else "Glacier"
		elseif k == 4 then
			local river = abs(noise(x * 0.016, z * 0.016, 6) + 0.25 * noise(x * 0.05, z * 0.05, 2))
			if river < 0.055 then
				return -9.4, rgb(255, 112, 24), nil, "CrackedLava"
			end
			local y = -8 + 3.6 * abs(noise(x * 0.05, z * 0.05, 3)) + 1.5 * noise(x * 0.11, z * 0.11, 7)
			return min(y, TOP), F.mix(rgb(30, 25, 27), rgb(74, 40, 34), clamp((0.13 - river) / 0.08, 0, 1)), nil, "Basalt"
		elseif k == 5 then
			local y = -7.4 + 2.6 * noise(x * 0.018, z * 0.018, 2) + 0.7 * noise(x * 0.06, z * 0.06, 5)
			local bare = noise(x * 0.02, z * 0.02, 12) > 0.3
			return min(y, TOP), if bare then rgb(104, 150, 58) else rgb(72, 138, 48), nil, if bare then "LeafyGrass" else "Grass"
		end
		local crack = abs(noise(x * 0.03, z * 0.03, 15))
		local y = -8.4 + 4.6 * noise(floor(x / 7) * 0.43, floor(z / 7) * 0.43, 21)
		if crack < 0.03 then
			return -13, rgb(26, 23, 32), nil, "Basalt"
		end
		return min(y, TOP), F.mix(rgb(62, 58, 72), rgb(104, 98, 112), clamp((y + 10) / 5, 0, 1)), nil, if y > -7.6 then "Slate" else "Basalt"
	end
	return function(x: number, z: number)
		local r = sqrt(x * x + z * z)
		local a = math.atan2(x, z)
		-- the borders run ragged
		local rag = (0.09 * noise(r * 0.03, a * 3, 2) + 0.05 * noise(r * 0.11, 4, a)) * min(1, 30 / (r + 1) + 0.6)
		local s = ((a + rag - L0) / (pi / 3) + 0.5) % 6
		local k = floor(s) + 1
		local edge = min(s % 1, 1 - s % 1) * (pi / 3) * r -- (studs from the border)
		local y, c, w, m = one(k, x, z, r)
		if w then
			-- (a shore, so the sea ends somewhere)
			if edge < 7 then
				y = F.lerp(-5.6, y, E.io(edge / 7))
				if edge < 2.5 then
					w, c, m = nil, rgb(196, 170, 120), "Sand"
				end
			end
		elseif edge < 4 then
			y = F.lerp(-7.2, y, edge / 4)
		end
		if r < 9 then
			y = min(y, F.lerp(-9, y, r / 9))
		end
		return y, c, w, m
	end
end

-- ═════ WHAT EACH LAND LOOKS LIKE FAR OUT ═════
local FAR = {
	sand = { mat = "Sand", c = rgb(226, 178, 108), low = 128 }, water = { mat = "Glass", c = rgb(26, 110, 138), low = 24, clear = 0.05 },
	ice = { mat = "Ice", c = rgb(176, 216, 242), low = 292 }, fire = { mat = "Basalt", c = rgb(58, 40, 40), low = 248 },
	leaf = { mat = "Grass", c = rgb(72, 128, 58), low = 152 }, stone = { mat = "Slate", c = rgb(82, 77, 94), low = 206 },
}

function Lands.new(X: any)
	local kit, KIND, GLOW, low = X.kit, X.KIND, X.GLOW, X.low
	local dir, angle = X.dir, X.landAngle
	local ground = Lands.ground(X.L0)
	kit:land(ground, { reach = if low then 280 else 520, step = 4 })

	-- ═════ WHAT STANDS ON THE LANDS ═════
	-- one row for all of them: where, how large, when it comes, and how it goes
	local stand = {}
	local pools: { [string]: any } = {}
	local function want(name: string, d: any)
		pools[name] = { def = d, list = {} }
	end
	want("dune", { mesh = "dune", mat = "Sand", color = rgb(232, 186, 116) })
	want("snow", { mesh = "dune", mat = "Snow", color = rgb(236, 242, 250) })
	want("hill", { mesh = "billow2", mat = "Grass", color = rgb(88, 146, 56) })
	want("swell", { mesh = "ripple", mat = "Glass", color = rgb(28, 126, 150), clear = 0.25, shine = 0.4, cast = false })
	want("spear", { mesh = "spear", mat = "Ice", color = rgb(176, 220, 246), shine = 0.4 })
	want("rock", { mesh = "rock1", mat = "Basalt", color = rgb(48, 40, 42) })
	want("tongue", { mesh = "flame", mat = "Neon", color = rgb(255, 128, 34), clear = 0.12, cast = false })
	want("tuft", { mesh = "tuft", mat = "Grass", color = rgb(98, 168, 62), cast = false })
	want("bloom", { mesh = "blossom", mat = "SmoothPlastic", color = rgb(255, 186, 208) })
	want("trunk", { mesh = "trunk", mat = "Wood", color = rgb(104, 72, 56) })
	want("limb", { mesh = "limb", mat = "Wood", color = rgb(104, 72, 56) })
	want("column", { mesh = "column", mat = "Basalt", color = rgb(74, 69, 86) })
	want("stone", { mesh = "rock2", mat = "Slate", color = rgb(88, 82, 102) })
	want("cone", { mesh = "cone", mat = "Basalt", color = rgb(98, 78, 78) })
	want("lava", { mesh = "coneLava", mat = "Neon", color = rgb(255, 122, 28), cast = false })

	-- (r studs out in land k, `side` studs to one side of its middle)
	local function put(pool: string, k: number, r: number, side: number, s: Vector3, o: any?)
		o = o or {}
		local a = angle(k) + math.atan2(side, r)
		local rr = sqrt(r * r + side * side)
		local p = dir(a) * rr
		local gy = ground(p.X, p.Z)
		local z: any = { pool = pool, k = k, r = rr, a = a, p = V(p.X, o.y or gy, p.Z), s = s, yaw = o.yaw or (a + pi + 0.5 * hs(rr, k)), tilt = o.tilt or 0, lean = o.lean or 0, c = o.c, t0 = o.t0 or (X.frontAt(k, rr) + 0.1 + 0.25 * h(rr, 3)), rise = o.rise or 0.7, sink = o.sink or s.Y * 1.1 + 6, style = o.style, clear = o.clear, stab = o.stab }
		z.t1 = X.wallAt(rr)
		table.insert(pools[pool].list, z)
		z.id = #pools[pool].list
		table.insert(stand, z)
		return z
	end
	local function many(n: number): number
		return math.ceil(n * X.n)
	end
	-- (what is wide keeps to the middle of its land, so its border stays ragged and free)
	local function within(q: number, r: number, wide: number): number
		return math.sign(q) * min(abs(q) * r * 0.42, max(0, r * 0.54 - wide))
	end
	-- (near the middle nothing stands high: the camera flies there)
	local function tall(r: number, y: number): number
		return if r < 34 then min(y, 2.6) elseif r < 60 then min(y, 9) else y
	end
	for i = 1, many(30) do
		local r = 20 + 430 * (i / many(30)) ^ 1.5
		local y = tall(r, 4 + r * 0.075) * (0.7 + 0.6 * h(i, 1))
		put("dune", 1, r, within(hs(i, 2), r, y * 3.4), V(y * 2.1, y, y * 1.9), { yaw = angle(1) + pi + 0.5 * hs(i, 3), y = -6.5, c = F.mix(rgb(222, 172, 102), rgb(250, 212, 148), h(i, 4)), style = "sand" })
	end
	for i = 1, many(34) do
		-- (long low crests, across the way they run)
		local r = 26 + 420 * (i / many(34)) ^ 1.35
		put("swell", 2, r, hs(i, 2) * r * 0.4, V(9 + r * 0.12, tall(r, 2 + r * 0.012), 4 + r * 0.028), { yaw = angle(2) + pi + 0.24 * hs(i, 3), y = -6.9, style = "swell", c = F.mix(rgb(36, 128, 150), rgb(120, 206, 208), h(i, 4)) })
	end
	for i = 1, many(20) do
		local r = 24 + 400 * (i / many(20)) ^ 1.4
		local y = tall(r, 3 + r * 0.05) * (0.7 + 0.5 * h(i, 1))
		put("snow", 3, r, within(hs(i, 7), r, y * 3.8), V(y * 2.4, y, y * 2.2), { y = -6.6, style = "ice" })
	end
	for i = 1, many(44) do
		local r = 18 + 420 * (i / many(44)) ^ 1.4
		local y = tall(r, 5 + r * 0.09) * (0.5 + 0.8 * h(i, 1))
		put("spear", 3, r, hs(i, 9) * r * 0.46, V(y * 0.75, y, y * 0.75), { tilt = 0.3 * hs(i, 4), lean = 0.3 * hs(i, 5), style = "ice", c = F.mix(rgb(120, 186, 230), rgb(222, 244, 255), h(i, 6)), rise = 0.3 })
	end
	for i = 1, many(30) do
		local r = 17 + 380 * (i / many(30)) ^ 1.3
		local y = tall(r, 5 + r * 0.05) * (0.5 + 0.9 * h(i, 1))
		put("rock", 4, r, hs(i, 11) * r * 0.46, V(y * 1.3, y * 1.2, y * 1.2), { sink = y + 9, style = "fire", c = F.mix(rgb(34, 29, 31), rgb(74, 52, 48), h(i, 2)) })
	end
	for i = 1, many(64) do
		local r = 15 + 300 * (i / many(64)) ^ 1.4
		local y = (2.4 + r * 0.035) * (0.6 + 0.9 * h(i, 1))
		put("tongue", 4, r, hs(i, 13) * r * 0.44, V(y * 1.3, y, y), { style = "tongue", c = F.mix(rgb(255, 184, 60), rgb(255, 92, 22), h(i, 2)) })
	end
	for i = 1, many(26) do
		-- (round mounds, sunk to their waist)
		local r = 46 + 400 * (i / many(26)) ^ 1.3
		local y = tall(r, 5 + r * 0.05) * (0.7 + 0.6 * h(i, 2))
		put("hill", 5, r, hs(i, 15) * r * 0.42, V(y * 6, y * 1.7, y * 5), { y = -5.2 - y * 0.45, style = "leaf", c = F.mix(rgb(108, 160, 74), rgb(142, 184, 92), h(i, 3)) })
	end
	for i = 1, many(130) do
		local r = 9 + 130 * (i / many(130)) ^ 1.1
		local y = 1.6 + 1.6 * h(i, 1)
		put("tuft", 5, r, hs(i, 17) * r * 0.5, V(y * 1.3, y, y * 1.3), { style = "leaf", rise = 0.5, c = F.mix(rgb(78, 150, 52), rgb(150, 206, 84), h(i, 2)) })
	end
	for i = 1, many(70) do
		local r = 11 + 150 * (i / many(70)) ^ 1.1
		local s = 0.8 + 0.7 * h(i, 1)
		local z = put("bloom", 5, r, hs(i, 19) * r * 0.5, V(s, s, s), { style = "leaf", rise = 0.6, sink = 5, c = F.mix(rgb(255, 150, 190), rgb(255, 244, 214), h(i, 2)) })
		z.p += V(0, 1.2 + 0.8 * h(i, 3), 0)
	end
	-- small cherry trees
	for i = 1, many(16) do
		local r = 74 + 330 * ((i - 1) / many(16)) ^ 1.1
		local side = hs(i, 21) * r * 0.44
		if abs(side) < 34 and r < 190 then
			side = 40 * (if side < 0 then -1 else 1)
		end
		local y = 15 + 13 * h(i, 1) + r * 0.03
		local z = put("trunk", 5, r, side, V(y * 0.8, y * 0.7, y * 0.8), { style = "leaf", t0 = X.frontAt(5, r) + 0.06, rise = 0.5, c = rgb(96, 68, 56) })
		for j = 1, 4 do
			local s = y * (0.62 + 0.2 * h(i, j))
			local b = put("bloom", 5, r + y * 0.26 * hs(i * 7, j), side + y * 0.3 * hs(i * 5, j), V(s, s * 0.8, s), { style = "leaf", t0 = z.t0 + 0.08 + 0.04 * j, rise = 0.5, sink = 3, c = F.mix(rgb(255, 156, 194), rgb(255, 214, 226), h(i, j + 9)) })
			b.p = V(b.p.X, z.p.Y + y * (0.66 + 0.16 * j * 0.6), b.p.Z)
			b.grow = true
		end
	end
	for i = 1, many(74) do
		local r = 16 + 380 * (i / many(74)) ^ 1.35
		local y = tall(r, 7 + r * 0.1) * (0.35 + 1.1 * h(i, 1)) + 1
		local w = 3.4 + r * 0.02
		put("column", 6, r, hs(i, 23) * r * 0.46, V(w, y + 4, w), { yaw = i, style = "stone", sink = y + 9, c = F.mix(rgb(56, 52, 66), rgb(112, 104, 128), h(i, 2)) })
	end
	for i = 1, many(16) do
		local r = 26 + 330 * (i / many(16)) ^ 1.3
		local y = tall(r, 5 + r * 0.04) * (0.6 + 0.7 * h(i, 1))
		put("stone", 6, r, hs(i, 25) * r * 0.44, V(y * 1.2, y, y * 1.2), { sink = y + 8, style = "stone" })
	end

	-- ═════ THE POWERS THAT STAND: spears, volcanoes, the great tree, the keys of basalt ═════
	local stabs = {}
	for i = 1, many(40) do
		local q = i / many(40)
		local r = 38 + 235 * q ^ 1.25
		local y = (20 + r * 0.36) * (0.75 + 0.5 * h(i, 31))
		if i % 4 == 0 then
			y *= 1.25
		end
		local z = put("spear", 3, r, hs(i, 33) * (12 + r * 0.3) - r * 0.13, V(y * 0.62, y, y * 0.62), { t0 = 7.32 + 0.66 * q + 0.05 * h(i, 32), stab = true, style = "ice", tilt = -0.16 - 0.3 * h(i, 34), lean = 0.34 * hs(i, 35), yaw = angle(3), c = F.mix(rgb(128, 196, 240), rgb(232, 248, 255), h(i, 36)), y = -9 })
		table.insert(stabs, z)
	end
	local peaks = {}
	for i, q in { { 168, 8, 96 }, { 238, -92, 128 }, { 262, 104, 118 }, { 372, 20, 176 } } do
		local z = put("cone", 4, q[1], q[2], V(q[3] * 0.98, q[3], q[3] * 0.98), { t0 = 7.3 + 0.09 * i, rise = 0.85, style = "cone", yaw = i * 2.1, sink = q[3] * 1.06, y = -9 })
		z.fire = 7.86 + 0.08 * i
		put("lava", 4, q[1], q[2], V(q[3] * 0.98, q[3], q[3] * 0.98), { t0 = z.t0, rise = 0.85, style = "cone", yaw = i * 2.1, sink = q[3] * 1.06, y = -9 })
		table.insert(peaks, z)
	end
	X.peaks = peaks
	-- the tree: r, height of its trunk
	local TREE = { r = 118, trunk = 62 }
	local TA = 0.2 -- (it stands a little to one side: out of the last camera's way)
	local treeAt = dir(angle(5) + TA) * TREE.r + V(0, -8, 0)
	X.treeAt = treeAt
	put("trunk", 5, TREE.r * cos(TA), TREE.r * sin(TA), V(66, TREE.trunk, 66), { t0 = 8.72, rise = 0.5, sink = TREE.trunk * 1.05, style = "tree", y = -8, yaw = 0.6, c = rgb(92, 62, 52) }).grow = true
	local crown = {}
	for i = 1, 11 do
		local w = i * 2.39996
		local up = 0.72 + 0.24 * (i / 11)
		local d = (V(cos(w), 0.62 + 0.55 * (i / 11), sin(w))).Unit
		local base = treeAt + V(0, TREE.trunk * up - 2, 0)
		local len = 40 - 10 * (i / 11)
		local z = put("limb", 5, TREE.r, 0, V(len * 1.15, len, len * 1.15), { t0 = 8.98 + 0.018 * i, rise = 0.32, style = "tree", c = rgb(92, 62, 52) })
		z.frame, z.grow = F.along(base, d, V(0, 1, 0)), true
		table.insert(crown, { base = base, d = d, len = len })
	end
	for i = 1, many(104) do
		local c = crown[(i - 1) % #crown + 1]
		local k = 0.42 + 0.72 * h(i, 41)
		local p = c.base + c.d * (c.len * k) + F.hv(i * 3) * V(13, 8, 13) * (0.5 + 0.5 * h(i, 42))
		local s = 13 + 10 * h(i, 43)
		local z = put("bloom", 5, TREE.r, 0, V(s * 1.15, s * 0.86, s * 1.15), { t0 = 9.1 + 0.3 * k + 0.16 * h(i, 44), rise = 0.42, style = "tree", yaw = i, c = F.mix(F.mix(rgb(240, 112, 164), rgb(255, 186, 212), h(i, 45)), rgb(255, 236, 240), clamp((p.Y - 58) / 40, 0, 0.7)) })
		z.p, z.grow, z.sway = p, true, 0.5 + 0.02 * p.Y
	end
	-- keys: they come up like a run over a piano
	local keys = 0
	for row = 0, 9 do
		for col = -7, 7 do
			local r = 48 + row * 11.4
			local side = (col + 0.5 * (row % 2)) * 12.6
			if abs(side) < r * 0.62 + 10 and (not low or (row + col) % 2 == 0) then
				keys += 1
				local y = (7 + row * 6.4) * (0.62 + 0.7 * h(row * 20 + col, 51)) + 8 * max(0, noise(row * 0.4, col * 0.3, 2))
				put("column", 6, r, side, V(12.4, y + 5, 12.4), { yaw = angle(6), t0 = 9.55 + 0.034 * (col + 7) + 0.026 * row, rise = 0.42, style = "keys", sink = y + 10, y = -9, c = F.mix(rgb(50, 46, 60), rgb(122, 114, 140), h(row * 20 + col, 52)) })
			end
		end
	end

	for name, p in pools do
		p.def.n, p.def.fixed = max(1, #p.list), true
		p.pool = kit:pool(p.def)
	end
	-- (in the order in which they come, so a frame only looks at what is due)
	table.sort(stand, function(a, b)
		return a.t0 < b.t0
	end)

	-- (after a trial: nothing stands yet)
	function X.unstand()
		for _, z in stand do
			z.still, z.done = nil, nil
			pools[z.pool].pool:off(z.id)
		end
	end
	local function standing(t: number)
		if t < X.CRASH or t > 15.9 then
			return
		end
		for _, z in stand do
			if t < z.t0 then
				break
			end
			if z.done then
				continue
			end
			local pool = pools[z.pool].pool
			local a = t - z.t0
			local s, up, more = z.s, 0, CF()
			local c, clear = z.c, z.clear
			local p = z.p
			local moving = false
			if t < z.t1 then
				if z.stab then
					-- it stabs and stops dead
					up = -z.sink * (1 - E.out5(a / 0.1))
					moving = a < 0.12
				elseif z.grow then
					local g = F.settle(a / z.rise, 0.95, 4.2)
					s = s * max(0.02, g)
					moving = a < z.rise * 1.6
				else
					local g = F.settle(a / z.rise, 0.85, 4)
					up = -z.sink * (1 - g)
					moving = a < z.rise * 1.7
				end
				if z.style == "swell" then
					-- the sea runs towards the shore, one wave after the other
					local run = (a * 13 + z.id * 31) % 60 - 30
					local on = 1 - (run / 30) ^ 2
					p -= dir(z.a) * run
					s = V(s.X, s.Y * on, s.Z)
					moving = true
				elseif z.style == "tongue" then
					local f = sin(t * 11 + z.id * 1.7) * 0.16 + sin(t * 23 + z.id * 3.1) * 0.1
					s = V(s.X * (1 - f), s.Y * (1 + f * 1.6), s.Z)
					more = CFrame.Angles(0, t * 0.8, 0.12 * sin(t * 7 + z.id))
					moving = true
				elseif z.sway then
					p += V(sin(t * 1.5 + p.X * 0.05), 0.4 * sin(t * 2.1 + z.id), cos(t * 1.3 + p.Z * 0.05)) * z.sway * 0.7
					moving = true
				end
				if z.still and not moving then
					continue
				end
				z.still = not moving
			else
				-- the wall of wind has it: each goes its own way
				local b = t - z.t1
				local life = if z.style == "tree" then 0.75 elseif z.style == "cone" then 0.7 else 0.5
				if b >= life then
					z.done = true
					pool:off(z.id)
					continue
				end
				local q = b / life
				local out = dir(z.a)
				local go = 60 + z.r * 1.3
				if z.style == "sand" or z.style == "swell" then
					-- peeled off, rolled away in a sheet
					p += out * (go * q * q) + V(0, s.Y * 1.2 * q, 0)
					s = V(s.X * (1 + 0.4 * q), s.Y * (1 - q) ^ 0.8, s.Z * (1 + 1.4 * q))
					more = CFrame.Angles(-0.5 * q, 0, 0)
				elseif z.style == "ice" then
					p += out * (go * 0.4 * q) + V(0, 4 * q, 0)
					s = s * (1 - E.out(q))
				elseif z.style == "tree" then
					-- it bends with the gust first, then comes apart from the top
					local rel = p - treeAt
					local bend = E.io(q * 1.6)
					p += out * (rel.Y * 0.75 * bend + go * 0.55 * q ^ 3) - V(0, rel.Y * 0.2 * bend, 0)
					s = s * (1 - E.into(clamp(q * 1.35 - 0.35 * (1 - rel.Y / 95), 0, 1)))
				elseif z.style == "cone" then
					p += V(0, -s.Y * 0.35 * q, 0)
					s = V(s.X * (1 - 0.75 * E.into(q)), s.Y * (1 - 0.8 * E.into(q)), s.Z * (1 - 0.75 * E.into(q)))
					c = F.mix(z.c or pools[z.pool].def.color, rgb(255, 110, 30), E.out(q))
					more = CFrame.Angles(0, 0.5 * q, 0)
				else
					p += out * (go * q * q) + V(0, 16 * q * (1 - q) * 2, 0)
					more = CFrame.Angles(-2.4 * q, 1.4 * q * hs(z.id, 2), 1.2 * q * hs(z.id, 3))
					s = s * (1 - E.into(q))
				end
				clear = (clear or 0) + (1 - (clear or 0)) * E.into3(q)
			end
			local cf
			if z.frame then
				cf = z.frame + (p - z.p)
			else
				cf = CF(p + V(0, up, 0)) * CFrame.Angles(0, z.yaw, 0) * CFrame.Angles(z.tilt, 0, z.lean) * more
			end
			pool:set(z.id, cf, s, c, clear)
		end
	end

	-- ═════ FAR OUT, TO THE HORIZON ═════
	local far = {}
	for k, kind in KIND do
		local f = FAR[kind]
		local four = {}
		for piece = 1, 4 do
			four[piece] = kit:pool({ mesh = "far_" .. kind .. piece, n = 1, mat = f.mat, color = f.c, clear = f.clear, fixed = true, cast = false })
		end
		far[k] = { four = four, f = f, k = k, t0 = X.frontAt(k, 470), t1 = X.wallAt(430) }
	end
	local WIDE = if low then 0.56 else 1
	local function horizon(t: number)
		for _, q in far do
			local a = t - q.t0
			if a <= 0 or t > q.t1 + 0.32 then
				if q.on then
					q.on = false
					for _, p in q.four do
						p:off(1)
					end
				end
				continue
			end
			if q.still and t < q.t1 then
				continue
			end
			q.on = true
			local g = F.settle(a / 0.9, 0.7, 3.8)
			q.still = a > 1.7
			local b = max(0, (t - q.t1) / 0.3)
			-- (far things go down into the dust the wall leaves)
			local y = -q.f.low * (1 - min(g, 1.06)) - q.f.low * E.into(min(1, b))
			for _, p in q.four do
				p:set(1, CF(0, y, 0) * CFrame.Angles(0, angle(q.k), 0), V(WIDE, 1, WIDE), q.f.c, q.f.clear)
			end
		end
	end

	-- ═════ THE STORM ═════
	local storm = X.pile({ mesh = "billow2", n = 640, mat = "Sand", cast = false })
	X.storm = storm
	local STORM = { rgb(74, 46, 24), rgb(132, 84, 42), rgb(202, 142, 74), rgb(250, 204, 122), rgb(255, 228, 164) }
	local sandair = kit:emitter({ tex = "smoke", colors = { rgb(214, 160, 92), rgb(238, 194, 124) }, size = { { 0, 16 }, { 0.4, 27 }, { 1, 36 } }, clear = { { 0, 1 }, { 0.25, 0.7 }, { 0.6, 0.76 }, { 1, 1 } }, life = { 0.9, 1.7 }, speed = { 6, 26 }, spread = { 12, 30 }, spin = { -50, 50 }, emission = 0.12 })
	local streak = {}
	for i = 1, if low then 6 else 14 do
		streak[i] = kit:beam({ emission = 0.15, fade = 0.35 })
	end
	local function tempest(t: number)
		local mid, out = angle(1), dir(angle(1))
		local side = V(out.Z, 0, -out.X)
		-- it rolls in, stands behind the Hunter, is drawn out into the stream; later its curtain flies up
		local here = F.bump(5.5, 6.0, 8.5, 9.3, t)
		if here > 0.004 then
			local R = F.at({ { 5.4, 300 }, { 6.0, 172 }, { 6.35, 128 }, { 6.8, 104 }, { 7.6, 100 }, { 9.3, 190 } })(t)
			local cols, rows, deep = if low then 11 else 21, if low then 5 else 9, 2
			local gap, lift = (if low then 19 else 10.5), (if low then 16 else 9.6)
			for d = 1, deep do
				for i = 1, cols do
					local u = (i - (cols + 1) / 2) / ((cols - 1) / 2)
					local top = (0.8 + 0.42 * noise(i * 0.5, t * 0.35, d)) * (1 - 0.22 * u * u)
					for j = 1, rows do
						local id = i * 40 + j * 3 + d
						-- each billow turns over, up the face and forward over the top
						local w = t * 2.5 + h(id, 1) * 2 * pi
						local y = (j - 0.62) * lift * top + 5.5 * sin(w)
						local r = R + 16 * u * u + (d - 1) * 17 + 6 * cos(w) - 13 * E.io(j / rows) * (1 - j / rows * 0.4)
						local p = out * r + side * (u * (cols - 1) / 2 * gap * (0.72 + r / 420) + 4 * hs(id, 2)) + V(0, y - 7, 0)
						local s = (lift * 1.7 + 11 * h(id, 3) ^ 2) * (0.55 + 0.45 * here)
						local shade = clamp((j - 1) / (rows - 1) * 0.86 + 0.16 * sin(w) + 0.1 * hs(id, 4), 0, 1)
						storm.add(CF(p) * CFrame.Angles(0, mid, 0) * CFrame.Angles(w * 0.55, 0, 0) * CFrame.Angles(0, id, id * 2), V(s * 1.2, s, s), F.ramp(STORM, shade), (if j >= rows - 1 then 0.18 else 0) + (1 - here) * 0.95)
					end
				end
			end
			sandair.at = CFrame.lookAt(out * (R - 12) + V(0, 36, 0), V(0, 36, 0)) * CFrame.Angles(-pi / 2, 0, 0)
			sandair.def.box = V(210, 4, 84)
			sandair.rate = 190 * F.bump(5.3, 5.7, 8.3, 9, t)
			for i, b in streak do
				local s = (t * (1.5 + 0.5 * h(i, 1)) + h(i, 2)) % 1
				local r = R - 8 - s * (R - 24)
				local w = hs(i, 3) * (20 + r * 0.4)
				local p = out * r + side * w + V(0, -3 + 5 * h(i, 4), 0)
				local len = 26 + 20 * h(i, 5)
				b:set(p, p + out * len + side * (6 * hs(i, 6)), side * 4, V(0, 3, 0), 1.2 + 2 * h(i, 7), 4.5, rgb(244, 200, 130), 1 - 0.42 * here * sin(s * pi))
			end
		else
			sandair.rate = 0
			for _, b in streak do
				b:off()
			end
		end
		-- 12.7: the answer. A curtain of sand, thrown up and falling back
		local a = t - 12.7
		if a > 0 and a < 1.75 then
			for i = 1, 64 do
				local v = 78 + 46 * h(i, 11)
				local late = 0.12 * h(i, 12)
				local b = max(0, a - late)
				local y = v * b - 46 * b * b
				local w = hs(i, 13)
				local r = 104 + 22 * hs(i, 14) + 16 * b
				local s = (12 + 22 * E.out(b / 0.8)) * (0.7 + 0.5 * h(i, 15))
				storm.add(CF(out * r + side * (w * 86) + V(0, y - 6, 0)) * CFrame.Angles(b * 2, i, b), V(s, s * 1.5, s), F.ramp(STORM, 0.35 + 0.65 * h(i, 16)), clamp(0.05 + (b / 1.6) ^ 2.4, 0, 1))
			end
		end
	end

	-- ═════ THE WAVE ═════ one closed sheet of water, worked out anew every frame
	local NU, NV = if low then 17 else 29, if low then 14 else 21
	local sheet = { v = {}, t = {}, c = {} }
	do
		for i = 0, NU do
			for j = 0, NV do
				local s = j / NV
				-- deep at the foot, clear in the crest, foam on the lip
				local c = F.ramp({ rgb(6, 48, 78), rgb(10, 80, 112), rgb(26, 132, 150), rgb(120, 214, 214), rgb(250, 255, 255), rgb(222, 248, 246), rgb(40, 158, 162), rgb(8, 86, 112), rgb(4, 44, 74) }, s)
				-- (the falling lip is water too, torn white in streaks: never one white sheet)
				if s > 0.44 and s < 0.76 then
					c = F.mix(c, rgb(58, 168, 180), clamp(0.42 + 0.75 * noise(i * 0.83, s * 1.3, 9) + 0.4 * hs(i, 21), 0, 0.92) * F.bump(0.44, 0.54, 0.66, 0.76, s))
				end
				-- (streaks where the water is drawn up)
				c = F.times(c, 0.84 + 0.42 * noise(i * 1.7, j * 0.22, 4) + 0.12 * h(i, 3))
				table.insert(sheet.v, V(0, 0, 0))
				table.insert(sheet.c, c)
			end
		end
		local function id(i: number, j: number): number
			return i * (NV + 1) + j + 1
		end
		for i = 0, NU - 1 do
			for j = 0, NV - 1 do
				for _, q in { id(i, j), id(i, j + 1), id(i + 1, j + 1), id(i, j), id(i + 1, j + 1), id(i + 1, j) } do
					table.insert(sheet.t, q)
				end
			end
		end
	end
	local wave = kit:live("wave", sheet, { mat = "Glass", shine = 0.3, color = rgb(255, 255, 255), grid = { NU + 1, NV + 1 }, box = V(620, 330, 620) })
	-- (across the wave: x forward to the Hunter, y up, in heights; first a hump, then a breaker)
	local HUMP = { { -2.1, 0 }, { -1.35, 0.16 }, { -0.72, 0.52 }, { -0.28, 0.86 }, { 0, 1 }, { 0.24, 0.86 }, { 0.56, 0.5 }, { 1.0, 0.15 }, { 1.55, 0 } }
	local BREAK = { { -1.9, 0 }, { -1.15, 0.2 }, { -0.6, 0.62 }, { -0.16, 0.96 }, { 0.36, 1.04 }, { 0.82, 0.72 }, { 0.3, 0.74 }, { -0.02, 0.3 }, { 0.75, 0 } }
	local FALL = { { -1.6, 0 }, { -1.0, 0.2 }, { -0.5, 0.5 }, { 0, 0.68 }, { 0.62, 0.66 }, { 1.12, 0.44 }, { 1.4, 0.05 }, { 0.8, 0.12 }, { 1.7, 0 } }
	local function along(list: any, s: number): (number, number)
		local x = s * (#list - 1)
		local i = clamp(floor(x), 0, #list - 2)
		local k = x - i
		local function at(n: number): any
			return list[clamp(n, 0, #list - 1) + 1]
		end
		local a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
		local function cr(n: number): number
			return 0.5 * (2 * b[n] + (c[n] - a[n]) * k + (2 * a[n] - 5 * b[n] + 4 * c[n] - d[n]) * k * k + (3 * b[n] - a[n] - 3 * c[n] + d[n]) * k * k * k)
		end
		return cr(1), cr(2)
	end
	local foam = X.pile({ mesh = "billow1", n = 240, mat = "Snow", cast = false })
	X.foam = foam
	local spray = kit:emitter({ tex = "smoke", color = rgb(226, 246, 250), size = { { 0, 2.5 }, { 0.4, 6 }, { 1, 9 } }, clear = { { 0, 0.5 }, { 0.5, 0.68 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { 10, 34 }, spread = { 40, 60 }, accel = V(0, -34, 0), spin = { -60, 60 }, emission = 0.2 })
	local drops = kit:emitter({ tex = "glow", color = rgb(232, 250, 255), size = { { 0, 1.1 }, { 1, 0.4 } }, clear = { { 0, 0.1 }, { 1, 0.8 } }, life = { 0.6, 1.3 }, speed = { 16, 50 }, spread = { 50, 70 }, accel = V(0, -60, 0), emission = 0.35 })
	local jet = X.pile({ mesh = "ripple", n = 190, mat = "Glass", color = rgb(110, 206, 226), clear = 0.12, cast = false })
	X.jet = jet
	local tallAt = F.at({ { 6.0, 2 }, { 6.5, 26 }, { 6.95, 66 }, { 7.25, 72 }, { 7.5, 64 }, { 7.85, 26 }, { 8.4, 5 }, { 8.9, 0 } })
	local wayAt = F.at({ { 6.0, 230 }, { 6.6, 158 }, { 7.1, 104 }, { 7.5, 82 }, { 8.0, 72 }, { 8.9, 66 } })
	local curlAt = F.at({ { 6.5, 0 }, { 7.0, 0.72 }, { 7.2, 1 }, { 7.55, 2 }, { 9, 2 } })
	local function breaker(t: number)
		local out = dir(angle(2))
		local side = V(out.Z, 0, -out.X)
		if t > 6.02 and t < 8.9 then
			local H, R = tallAt(t), wayAt(t)
			local v = {}
			local lip = {}
			for i = 0, NU do
				local u = i / NU * 2 - 1
				local own = E.io((1 - abs(u)) / 0.62)
				-- (the middle breaks first, the ends follow)
				local late = 0.16 * u * u
				local curl = clamp(curlAt(t - late), 0, 2)
				local tallHere = H * (0.05 + 0.95 * own ^ 0.8) * (1 + 0.05 * sin(u * 7 + t * 2) + 0.09 * noise(u * 6, t * 0.8, 3))
				local back = 34 * u * u
				local x0 = u * 104
				for j = 0, NV do
					local s = j / NV
					local ax, ay = along(HUMP, s)
					local bx, by = along(BREAK, s)
					local x, y
					if curl <= 1 then
						local k = E.io(curl)
						x, y = F.lerp(ax, bx, k), F.lerp(ay, by, k)
					else
						local cx, cy = along(FALL, s)
						local k = E.io(curl - 1)
						x, y = F.lerp(bx, cx, k), F.lerp(by, cy, k)
					end
					-- ripples run up its face
					local rip = 0.9 * sin(s * 26 - t * 9 + x0 * 0.13) * min(1, y * 3) + 1.5 * noise(x0 * 0.07, s * 5, t * 0.9)
					local r = R + back - x * tallHere * 0.62 + rip * 0.4
					local p = out * r + side * x0 + V(0, max(-9, y * tallHere - 7.5 + rip * 0.5), 0)
					v[i * (NV + 1) + j + 1] = p
					if j == floor(NV * 0.58 + 0.5) then
						lip[i] = p
					end
				end
			end
			wave:set(CF(), v, nil, if t > 8.3 then E.io((t - 8.3) / 0.6) else 0.04)
			-- foam: torn along the lip, thrown up where it falls
			local wild = F.span(6.75, 7.2, t) * (1 - F.span(8.0, 8.7, t))
			if wild > 0 then
				for i = 1, NU - 1 do
					for q = 1, 3 do
						local id = i * 5 + q
						local p = lip[i]
						local s = (5 + 7 * h(id, 1)) * (0.35 + 0.65 * (1 - abs(i / NU * 2 - 1))) * wild * (0.8 + 0.3 * sin(t * 9 + id))
						foam.add(CF(p + V(hs(id, 2) * 3, 1.4 * hs(id, 3) - q * 1.1 + 1, hs(id, 4) * 3)) * CFrame.Angles(t * 3 + id, id, 0), V(s * 1.5, s * 0.8, s), F.mix(rgb(214, 240, 244), rgb(255, 255, 255), h(id, 5)), 0.08)
					end
				end
				local down = F.bump(7.3, 7.55, 7.9, 8.4, t)
				if down > 0.01 then
					for i = 1, 44 do
						local u = hs(i, 11)
						local s = (6 + 9 * h(i, 12)) * down
						local a = (t * 1.4 + h(i, 13)) % 1
						foam.add(CF(out * max(46, R - 26 - 12 * a + 34 * u * u) + side * (u * 74) + V(0, -7 + 20 * sin(a * pi) * down * h(i, 14), 0)) * CFrame.Angles(i, t * 2, 0), V(s * 1.5, s, s), rgb(238, 250, 252), 0.1 + 0.8 * a ^ 2)
					end
				end
			end
			spray.at = CF(out * (R - H * 0.36) + V(0, H * 0.72 - 4, 0)) * CFrame.Angles(0, angle(2), 0)
			spray.def.box = V(130, H * 0.35, 8)
			spray.rate = 170 * wild
			drops.at = spray.at
			drops.def.box = spray.def.box
			drops.rate = 150 * wild
		else
			wave:off()
			spray.rate, drops.rate = 0, 0
		end
		-- 12.78: a crown of water
		local a = t - 12.78
		if a > 0 and a < 1.7 then
			local mid = out * 118
			for i = 1, 26 do
				local w = i / 26 * 2 * pi
				local o = V(cos(w), 0, sin(w))
				local b = max(0, a - 0.05 * h(i, 21))
				local tall = max(0, (112 * b - 66 * b * b) * (0.8 + 0.35 * h(i, 22)))
				local wide = 26 + 26 * E.out(b)
				if tall > 0.5 then
					jet.add(F.along(mid + o * wide + V(0, -8, 0), V(0, 1, 0) + o * 0.42, o), V(tall * 0.7, tall, tall * 0.5), F.mix(rgb(60, 168, 206), rgb(186, 240, 246), h(i, 23)), 0.1 + 0.9 * (b / 1.7) ^ 4)
					local s = 7 + 6 * h(i, 24)
					foam.add(CF(mid + o * (wide + tall * 0.42) + V(0, tall * 0.94 - 8, 0)) * CFrame.Angles(b * 3, i, 0), s, rgb(244, 252, 255), 0.1 + 0.9 * (b / 1.7) ^ 3)
				end
			end
			if X.once("crown", 12.78) then
				drops.at = CF(mid)
				drops.def.box = V(50, 4, 50)
				drops:burst(120)
			end
		end
	end

	-- ═════ THE BLIZZARD, THE SPLINTERS ═════
	local splint = X.pile({ mesh = "shard", n = 230, mat = "Glass", color = rgb(206, 238, 255), clear = 0.06, shine = 0.4, cast = false })
	X.splint = splint
	local snow = kit:emitter({ tex = "glow", color = rgb(240, 248, 255), size = { { 0, 0.9 }, { 1, 0.6 } }, clear = { { 0, 0.25 }, { 0.8, 0.3 }, { 1, 1 } }, life = { 0.9, 1.7 }, speed = { 40, 80 }, spread = { 24, 24 }, accel = V(0, -8, 0), emission = 0.4, squash = 0.5 })
	local mist = kit:emitter({ tex = "smoke", color = rgb(206, 226, 246), size = { { 0, 6 }, { 0.5, 11 }, { 1, 14 } }, clear = { { 0, 1 }, { 0.25, 0.7 }, { 0.7, 0.8 }, { 1, 1 } }, life = { 1, 1.9 }, speed = { 26, 48 }, spread = { 16, 30 }, spin = { -40, 40 }, emission = 0.2 })
	local function winter(t: number)
		local out = dir(angle(3))
		local side = V(out.Z, 0, -out.X)
		local wild = F.bump(7.2, 7.6, 9.2, 10.2, t)
		snow.at = CF(out * 90 - side * 70 + V(0, 34, 0)) * CFrame.Angles(0, angle(3), 0) * CFrame.Angles(0, 0, -pi / 2)
		snow.def.box = V(60, 40, 130)
		snow.rate = 260 * wild
		mist.at = snow.at
		mist.def.box = V(50, 40, 120)
		mist.rate = 46 * wild
		-- splinters fly where a spear comes up
		for n, z in stabs do
			local a = t - z.t0
			if a > 0 and a < 0.8 and n % (if low then 2 else 1) == 0 then
				for i = 1, 5 do
					local id = n * 9 + i
					local d = (V(hs(id, 1), 1.1 + h(id, 2), hs(id, 3)) - out * 0.4).Unit
					local v = 42 + 40 * h(id, 4)
					local p = z.p + V(0, 6 + z.s.Y * 0.16 * i, 0) + d * (v * a) - V(0, 62 * a * a, 0)
					local s = (1.6 + z.s.Y * 0.035) * (1 - (a / 0.8) ^ 3)
					splint.add(CF(p) * CFrame.Angles(a * 11 + id, a * 8 * hs(id, 5), id), V(s * 1.3, s * 2.4, s * 1.3), nil, 0.04)
				end
			end
		end
		-- 12.86: a sun of spears
		local a = t - 12.86
		if a > 0 and a < 1.7 then
			local mid = out * 124 + V(0, 6, 0)
			for i = 1, 40 do
				local w = (i / 40) * pi * 1.24 - 0.12 * pi
				local d = (side * cos(w) + V(0, sin(w), 0) + out * (0.24 * hs(i, 21))).Unit
				local len = (64 + 46 * h(i, 22)) * (1 - max(0, a - 0.95) / 0.75) ^ 0.7
				local go = E.out5((a - 0.05 * h(i, 23)) / 0.2)
				splint.add(F.along(mid + d * (10 + 6 * go), d, out), V(len * 0.42, len * go, len * 0.42), F.mix(rgb(150, 212, 248), rgb(244, 252, 255), h(i, 24)), 0.05 + 0.6 * max(0, a - 1.1))
			end
		end
	end

	-- ═════ THE VOLCANOES ═════
	local ash = X.pile({ mesh = "billow1", n = 420, mat = "Slate", cast = false })
	X.ash = ash
	local head = X.pile({ mesh = "drop", n = 150, mat = "Neon", cast = false })
	X.lavaDrop = head
	local tails = {}
	for i = 1, if low then 9 else 24 do
		tails[i] = kit:beam({ emission = 0.35, fade = 0 })
	end
	local fount = {}
	for i = 1, 3 do
		fount[i] = kit:emitter({ tex = "fire", colors = { rgb(255, 226, 130), rgb(255, 140, 34), rgb(220, 50, 16), rgb(80, 24, 20) }, size = { { 0, 9 }, { 0.4, 15 }, { 1, 5 } }, clear = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }, life = { 0.8, 1.7 }, speed = { 70, 140 }, spread = { 12, 12 }, accel = V(0, -62, 0), spin = { -120, 120 }, emission = 0.45, box = V(12, 2, 12) })
	end
	local reek = {} -- (soft smoke between the billows)
	for i = 1, 3 do
		reek[i] = kit:emitter({ tex = "smoke", colors = { rgb(214, 92, 40), rgb(84, 62, 66), rgb(66, 58, 68) }, size = { { 0, 16 }, { 0.4, 34 }, { 1, 56 } }, clear = { { 0, 0.5 }, { 0.3, 0.45 }, { 1, 1 } }, life = { 1.6, 2.6 }, speed = { 40, 66 }, spread = { 12, 12 }, drag = 0.4, spin = { -40, 40 }, box = V(16, 2, 16) })
	end
	local cinder = kit:emitter({ tex = "star", colors = { rgb(255, 226, 150), rgb(255, 110, 30) }, size = { { 0, 1.8 }, { 1, 0.2 } }, clear = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 1, 2.2 }, speed = { 6, 26 }, spread = { 70, 70 }, accel = V(0, 5, 0), emission = 0.75 })
	local HOT = { rgb(255, 244, 178), rgb(255, 200, 70), rgb(255, 122, 26), rgb(222, 46, 16) }
	-- a glowing rock of lava on its arc: where it is `a` seconds after it left peak z
	local G = 58
	local function thrown(z: any, id: number, a: number, more: number): Vector3
		local w = h(id, 1) * 2 * pi
		local v = (74 + 44 * h(id, 2)) * more
		local o = (18 + 46 * h(id, 3)) * more
		-- (some come over the Hunter's land, never at the Hunter)
		return z.p + V(cos(w) * o * a, z.s.Y * 0.96 + v * a - G * a * a * 0.5 * 1.5, sin(w) * o * a)
	end
	local function eruption(t: number)
		local alive = t > 7.8 and t < 14.9
		if not alive then
			for i, f in fount do
				f.rate = 0
				reek[i].rate = 0
			end
			cinder.rate = 0
			for _, b in tails do
				b:off()
			end
			return
		end
		-- (half strength once it was seen; all of them at once, and higher, at 12.94)
		local force = F.bump(7.86, 8.1, 9.4, 10.4, t) * 0.75 + 0.25 * F.span(7.9, 8.1, t)
		local answer = F.bump(12.94, 13.02, 14.1, 14.6, t)
		local power = max(force, answer * 1.35)
		for i, f in fount do
			local z = peaks[i]
			local up = -z.sink * (1 - min(1, F.settle((t - z.t0) / z.rise, 0.85, 4)))
			f.at = CF(z.p + V(0, z.s.Y * 0.9 + up, 0))
			f.rate = if t > z.fire and t < z.t1 then 170 * power else 0
			local m = reek[i]
			m.at = CF(z.p + V(0, z.s.Y * 1.02 + up, 0))
			m.rate = if t > z.fire and t < z.t1 then 34 * power else 0
		end
		cinder.at = CF(dir(angle(4)) * 120 + V(0, 24, 0))
		cinder.def.box = V(170, 40, 170)
		cinder.rate = 70 * power
		-- the smoke: black above, lit from below by what burns in the crater
		for i, z in peaks do
			local n = if low then 14 else 64
			for j = 1, n do
				local span = 3.2
				local born = z.fire - 0.5 + j / n * span
				local a = (t - born)
				if a < 0 or t < z.fire then
					continue
				end
				a = a % span
				if t - a > z.t1 or t > z.t1 + 0.5 then
					continue
				end
				local id = i * 100 + j
				local y = 62 * a - 7 * a * a
				local s = (13 + 25 * a) * (z.s.Y / 120) * (0.6 + 0.9 * h(id, 1))
				local w = h(id, 2) * 2 * pi + a * 0.7
				local d = (7 + 19 * a) * (0.2 + 1.1 * h(id, 3))
				local glow = clamp(1.05 - y / 46, 0, 1) ^ 1.3 * (0.55 + 0.45 * power) * (0.8 + 0.2 * sin(t * 19 + id))
				local gone = if t > z.t1 then (t - z.t1) / 0.5 else 0
				local c = F.mix(F.mix(rgb(34, 28, 32), rgb(84, 66, 74), clamp(y / 150, 0, 1)), rgb(255, 106, 34), glow * 0.8)
				ash.add(CF(z.p + V(cos(w) * d + 9 * a * a, z.s.Y * 0.92 + y, sin(w) * d)) * CFrame.Angles(a * 0.9 + id, a * 0.6, id), V(s * 1.1, s, s), c, clamp(0.06 + 0.16 * h(id, 5) + (a / span) ^ 2 * 0.85 + gone, 0, 1))
			end
		end
		-- glowing rocks like meteors, from the crater to where they land
		local b = 0
		for i = 1, if low then 22 else 56 do
			local z = peaks[(i - 1) % 3 + 1]
			local cyc = 2.5
			local first = z.fire + (if i <= 26 then 0.014 * i else 0.05 * (i - 18))
			local a = t - first
			local more = 1
			if t > 12.94 then
				a, more = t - 12.94 - 0.008 * i, 1.35
			elseif a < 0 or t > 11 and i % 3 > 0 then
				continue
			else
				a = a % cyc
			end
			if a < 0 or t - a > z.t1 then
				continue
			end
			local p, q = thrown(z, i, a, more), thrown(z, i, a - 0.03, more)
			if p.Y < -8 or a > 3.2 then
				continue
			end
			local v = p - q
			local s = 3.4 + 3.4 * h(i, 7)
			local cf = F.along(p, v.Unit, V(0.3, 0, 1))
			head.add(cf, V(s, s * 1.75, s), F.ramp(HOT, 0.12 + 0.12 * h(i, 8)), 0)
			-- its tail burns out behind it
			for j = 1, if low then 2 else 3 do
				local back = max(0, a - 0.075 * j)
				local e = thrown(z, i, back, more)
				local fl = 1 - j * 0.2
				X.flames.add(F.along(e, -v.Unit + F.hv(i * 5 + j) * 0.12, V(0.2, 0.3, 1)), V(s * 2.6, s * 4.4, s * 2.6) * fl, F.ramp(HOT, 0.3 + 0.24 * j), 0.18 + 0.2 * j)
			end
			if b < #tails and a > 0.12 then
				b += 1
				local e = thrown(z, i, max(0, a - 0.5), more)
				local m = thrown(z, i, max(0, a - 0.25), more)
				local bend = (m - (p + e) / 2) * 1.33
				tails[b]:set(p, e, (e - p) / 3 + bend, (e - p) / 3 - bend, s * 1.15, 0.3, rgb(255, 124, 34), 0.5)
			end
		end
		for i = b + 1, #tails do
			tails[i]:off()
		end
		if t < 11 or answer > 0 then
			X.rimlight:set(peaks[1].p + V(0, peaks[1].s.Y + 10, 0), rgb(255, 130, 50), 3 * power, 60)
		end
	end

	-- ═════ THE PETALS ═════
	local petal = X.pile({ mesh = "petal", n = 520, mat = "SmoothPlastic", cast = false })
	X.petal = petal
	local PINK = { rgb(255, 140, 184), rgb(255, 186, 210), rgb(255, 224, 232) }
	X.PINK = PINK
	local breeze = kit:emitter({ tex = "glow", color = rgb(255, 198, 216), size = { { 0, 0.8 }, { 1, 0.4 } }, clear = { { 0, 0.3 }, { 0.7, 0.35 }, { 1, 1 } }, life = { 1.2, 2.4 }, speed = { 8, 26 }, spread = { 90, 90 }, accel = V(4, -5, 0), emission = 0.25 })
	local function petals(t: number)
		local wild = F.bump(9.05, 9.5, 14.4, 15.0, t)
		if wild < 0.004 then
			breeze.rate = 0
			return
		end
		breeze.at = CF(treeAt + V(0, 56, 0))
		breeze.def.box = V(90, 50, 90)
		breeze.rate = 130 * F.bump(9.05, 9.5, 11, 12, t) + 30 * wild
		local n = if t < 11.5 then 300 else 130
		for i = 1, math.ceil(n * X.n) do
			-- they go round the tree, up and down as the storm has it
			local r = 24 + 44 * h(i, 1) + 5 * sin(t * 1.3 + i)
			local w = h(i, 2) * 2 * pi + t * (1.3 + 26 / r)
			local y = 8 + 86 * h(i, 3) + 10 * sin(t * 1.7 + i * 1.3)
			local s = (1.5 + 1.3 * h(i, 4)) * wild
			petal.add(CF(treeAt + V(cos(w) * r, y, sin(w) * r)) * CFrame.Angles(t * (3 + 2 * h(i, 5)) + i, t * 2.4 * hs(i, 6), i), s, F.ramp(PINK, h(i, 7)), 0)
		end
		-- 13.02: a fountain of them out of the crown
		local a = t - 13.02
		if a > 0 and a < 1.8 then
			for i = 1, math.ceil(170 * X.n) do
				local v = 70 + 70 * h(i, 11)
				local b = max(0, a - 0.16 * h(i, 12))
				local w = h(i, 13) * 2 * pi
				local o = 14 + 44 * h(i, 14)
				local p = treeAt + V(cos(w + b) * o * (0.3 + b * 1.2), 58 + v * (1 - exp(-1.7 * b)) / 1.1 - 13 * b * b, sin(w + b) * o * (0.3 + b * 1.2))
				local s = (2.2 + 2.2 * h(i, 15)) * (1 - (b / 1.8) ^ 4)
				petal.add(CF(p) * CFrame.Angles(b * 7 + i, b * 5 * hs(i, 16), i), s, F.ramp(PINK, h(i, 17)), 0)
			end
		end
	end

	-- ═════ THE ROCKS THAT TEAR LOOSE ═════
	local big = kit:pool({ mesh = "rock1", n = many(17), mat = "Slate", color = rgb(74, 69, 86), fixed = true })
	local vein = kit:pool({ mesh = "rockVein1", n = many(17), mat = "Neon", color = GLOW.stone, fixed = true, cast = false })
	local rubble = X.pile({ mesh = "pebble", n = 240, mat = "Slate", color = rgb(92, 86, 106), cast = false })
	X.rubble = rubble
	local grit = kit:emitter({ tex = "smoke", color = rgb(134, 124, 150), size = { { 0, 4 }, { 0.4, 9 }, { 1, 13 } }, clear = { { 0, 0.6 }, { 0.5, 0.72 }, { 1, 1 } }, life = { 0.9, 1.8 }, speed = { 8, 26 }, spread = { 80, 80 }, accel = V(0, 3, 0), spin = { -40, 40 }, emission = 0.1 })
	local house = {}
	for i = 1, many(17) do
		local q = i / many(17)
		local r = 62 + 96 * h(i, 61)
		local s = 15 + 17 * h(i, 62) + (if i % 5 == 0 then 8 else 0)
		house[i] = { p = dir(angle(6) + 0.46 * hs(i, 63)) * r, s = s, up = 16 + 74 * q, t0 = 9.72 + 0.42 * h(i, 64), r = r }
	end
	local function rocks(t: number)
		if t < 9.7 or t > 15.4 then
			grit.rate = 0
			if X.rocked then
				X.rocked = false
				for i in house do
					big:off(i)
					vein:off(i)
				end
			end
			return
		end
		X.rocked = true
		grit.at = CF(dir(angle(6)) * 96 + V(0, -4, 0))
		grit.def.box = V(120, 4, 110)
		grit.rate = 70 * F.bump(9.7, 9.9, 10.5, 11.2, t)
		for i, q in house do
			local a = t - q.t0
			local t1 = X.wallAt(q.r)
			if a <= 0 or t > t1 + 0.55 then
				big:off(i)
				vein:off(i)
				continue
			end
			-- heavy: it strains, breaks free, slows down and hangs
			local g = E.into(clamp(a / 0.22, 0, 1)) * 0.1 + 0.9 * F.settle(max(0, a - 0.16) / 1.5, 0.55, 3)
			local y = -q.s * 0.75 + g * q.up + 1.6 * sin(t * 0.9 + i)
			-- 13.1: thrown into the sky, and they come down again
			local b = t - 13.1
			if b > 0 then
				y += max(-4, (96 * b - 62 * b * b)) * (0.75 + 0.5 * h(i, 65))
			end
			local p, s, clear = q.p + V(0, y, 0), q.s, 0
			local spin = a * 0.24 + max(0, b) * 1.1
			if t > t1 then
				local c = (t - t1) / 0.55
				p += q.p.Unit * (110 * c * c) + V(0, 14 * c, 0)
				s *= 1 - E.into(c)
				spin += c * 3
			end
			local cf = CF(p) * CFrame.Angles(spin * hs(i, 66) + i, spin * (if i % 2 == 0 then 1 else -1), i * 2)
			local size = V(s * 1.15, s, s)
			big:set(i, cf, size, F.mix(rgb(62, 57, 74), rgb(104, 97, 120), h(i, 67)), clear)
			vein:set(i, cf, size * 1.012, F.mix(rgb(150, 70, 255), rgb(206, 150, 255), 0.5 + 0.5 * sin(t * 2.2 + i)), 0.05)
			-- gravel trickles off its underside
			for j = 1, if low then 2 else 6 do
				local c = (t * 0.8 + h(i * 9, j)) % 1
				if a > 0.25 and t < t1 then
					local w = h(i * 7, j) * 2 * pi
					rubble.add(CF(p + V(cos(w) * s * 0.36, -s * 0.36 - 44 * c * c * min(1, a), sin(w) * s * 0.36)) * CFrame.Angles(c * 6 + j, c * 5, j), (0.9 + 1.7 * h(i, j)) * (1 - c * c), nil, 0)
				end
			end
		end
	end

	function X.lands(t: number)
		standing(t)
		horizon(t)
		tempest(t)
		breaker(t)
		winter(t)
		eruption(t)
		petals(t)
		rocks(t)
	end
end
return Lands
