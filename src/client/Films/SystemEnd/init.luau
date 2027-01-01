--!native
--!optimize 2
--[[
	AUTHORITY BROKEN, the ending of the dungeon beneath (client/Films; the owner's text: docs/films/DUNGEON_BENEATH.txt). First
	the last way up (Climb, 3.6 seconds: its fist, its arm, over its head), and then the owner's ten seconds, told here on a
	clock of their own that is 0 at the end of the climb: the last blow goes into the open core, a white fracture runs over all of THE SYSTEM and everything stops; one
	knee, the great rings come down, its guardians are stone again; a hand that opens, and what lies in it; the place goes to
	dust, and somebody stands alone in the dark.
	The bodies are the fight's own (client/Beneath/Anim), the place is the opening film's (System/Void, System/Stage).

		Film.new(kit, o) -> film     film.at(t), film.length, film.beats
]]
local Films = script.Parent
local System = Films:WaitForChild("System")
local F = require(Films:WaitForChild("FilmMath"))
local Hunter = require(Films:WaitForChild("Hunter"))
local Actor = require(Films:WaitForChild("Actor"))
local Bodies = require(Films:WaitForChild("Bodies"))
local Stage = require(System:WaitForChild("Stage"))
local Void = require(System:WaitForChild("Void"))
local White = require(script:WaitForChild("White"))
local Remains = require(System:WaitForChild("Remains"))
local Climb = require(script:WaitForChild("Climb"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, floor, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.floor, math.clamp, math.exp, math.sqrt
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local PRE = Climb.LONG -- (the film's second at which the clock of everything below is 0)
local Film: any = { LENGTH = PRE + 10, PRE = PRE }
Film.beats = {
	{ 0.03, "start" }, { 0.34, "pierce" }, { 1.2, "still" }, { 2.0, "knee" }, { 2.74, "impact" }, { 2.95, "rings" }, { 3.6, "guards" }, { 4.5, "reach" }, { 5.3, "open" }, { 5.62, "core" },
	{ 6.2, "judge" }, { 7.0, "dissolve" }, { 8.15, "alone" }, { 8.3, "down" }, { 8.95, "asks" },
}
for _, q in Climb.BEATS do
	table.insert(Film.beats, q)
end
table.sort(Film.beats, function(a: any, b: any): boolean
	return a[1] < b[1]
end)
for _, q in Film.beats do
	q[1] += PRE
end
local HIT, STILL, LOOSE, FLOOR = 0.34, 1.15, 2.0, 2.74
local C = V(0, 0, -20) -- where it stands; the Hunter ends in the middle of the plate
local TALL = 32

-- ── the body ──
local THRUST = { rx = -14, ty = 22, la = 104, lc = -22, ls = 2, ra = 100, rc = -14, rs = 2, ll = -8, rl = -38, lo = 4, ro = 5, hx = 14, wx = 84 }
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local CROUCH = { rx = -30, ty = -12, la = 60, ls = 22, ra = -20, rs = 34, ll = 92, rl = -10, lo = 8, ro = 9, hx = 22, hy = 8, wx = 30 }
local WARY = { rx = -7, ty = -16, ll = 22, rl = -20, lo = 5, ro = 6, la = 30, ls = 12, ra = 42, rs = 16, wx = 34, hx = 22, hy = 12 }
local STAND = { rx = 1, ty = -4, ll = 5, rl = -5, lo = 4, ro = 4, la = 4, ls = 8, ra = 6, rs = 10, hx = 20, hy = 2, wx = 8 }
local POSES = {
	-- (out of the air, from over its head)
	{ 0, { rx = -66, ty = 12, la = 120, lc = -18, ls = 4, ra = 118, rc = -12, rs = 4, ll = -20, rl = -44, lo = 4, ro = 6, hx = 30, wx = 84 } },
	{ 0.24, { rx = -50, ty = 4, la = 124, lc = -18, ls = 4, ra = 122, rc = -12, rs = 4, ll = 10, rl = -40, lo = 4, ro = 6, hx = 26, wx = 84 } },
	{ 0.34, THRUST }, { 0.44, like(THRUST, { rx = -18, ty = 28 }) }, { 1.0, like(THRUST, { rx = -16, ty = 26, ll = -2, rl = -34 }) }, { 2.0, like(THRUST, { rx = -16, ty = 26, ll = -2, rl = -34 }) },
	{ 2.14, { rx = 16, ty = 6, la = 110, ls = 40, ra = 92, rs = 30, ll = 46, rl = 20, lo = 8, ro = 9, hx = -6, wx = 56 } }, { 2.5, { rx = 20, ty = -6, la = 70, ls = 74, ra = 64, rs = 66, ll = 30, rl = 44, lo = 9, ro = 10, hx = -16, wx = 50 } },
	{ 2.72, { rx = -8, la = 46, ls = 60, ra = 40, rs = 60, ll = 60, rl = 22, lo = 8, ro = 9, hx = -14, wx = 40 } }, { 2.84, CROUCH }, { 3.1, like(CROUCH, { rx = -32, hx = 34 }) },
	{ 3.5, like(WARY, { hx = 34, hy = 6 }) }, { 4.5, WARY }, { 4.75, like(WARY, { rx = -3, ra = 58, la = 44, hx = 20 }) }, { 5.1, like(WARY, { rx = 2, ra = 54, la = 40, hx = 18, ll = 12, rl = -26 }) }, { 5.55, like(WARY, { rx = -2, ra = 24, la = 20, hx = 22 }) },
	{ 5.95, like(STAND, { hx = 24, ty = -8, la = 14, ls = 12 }) }, { 6.5, like(STAND, { hx = 20, la = 22, ls = 14 }) }, { 7.2, like(STAND, { hx = 16, hy = -18, la = 12 }) }, { 7.9, like(STAND, { hx = 18, hy = 16 }) }, { 8.6, like(STAND, { hx = 8 }) }, { 10, like(STAND, { hx = 6 }) },
}

-- ── the camera: always from the same side of them ──
local SHOTS, CUTS = Stage.shots({
	{ from = 0, -- with him, into it
		at = { { 0, V(11, 25, -1) }, { 0.34, V(8.6, 20.5, -5) }, { 1.02, V(10.2, 21.4, -3) } },
		to = { { 0, V(1, 27, -11) }, { 0.3, V(0.4, 22, -14.6) }, { 1.02, V(0, 22.6, -15.4) } },
		fov = { { 0, 62 }, { 0.34, 54 }, { 0.5, 58 }, { 1.02, 52 } } },
	{ from = 1.02, -- all of it, and nothing moves; then it goes down, and what stood over it comes after
		at = { { 1.02, V(13, 2.6, 11) }, { 2.0, V(11.6, 2.6, 11) }, { 2.74, V(10, 2.5, 17) }, { 3.58, V(7.4, 2.3, 19.5) } },
		to = { { 1.02, V(-0.6, 17, -18) }, { 2.0, V(-0.6, 17, -18) }, { 2.72, V(-1, 11.5, -18) }, { 3.0, V(-1, 15, -20) }, { 3.58, V(0, 21, -26) } },
		fov = { { 1.02, 72 }, { 2.0, 69 }, { 2.74, 68 }, { 3.58, 76 } } },
	{ from = 3.58, -- the ones that guarded it
		at = { { 3.58, V(43, 3.4, 7) }, { 4.5, V(40, 3.2, 6) } },
		to = { { 3.58, V(10, 9, -17) }, { 4.5, V(8, 7, -17) } },
		fov = { { 3.58, 60 }, { 4.5, 57 } } },
	{ from = 4.5, -- over his shoulder: the hand, and what comes out of it; round to the side of both
		at = { { 4.5, V(5.4, 4.2, 16) }, { 5.3, V(5.8, 4.6, 14.4) }, { 5.62, V(9.6, 5.9, 11.4) }, { 6.0, V(13.6, 7.0, 6.6) }, { 7.05, V(12.2, 6.4, 7.4) } },
		to = { { 4.5, V(-2.2, 11.5, -18) }, { 5.3, V(-2.2, 9.6, -12) }, { 5.62, V(-2.0, 8.2, -8) }, { 6.0, V(-1.6, 7.3, -3.6) }, { 7.05, V(-1.4, 7.0, -2.6) } },
		fov = { { 4.5, 64 }, { 5.3, 60 }, { 6.0, 58 }, { 7.05, 55 } } },
	{ from = 7.05, -- from high: the place goes; then down to the one who is left
		at = { { 7.05, V(34, 27, 46) }, { 7.9, V(29, 24, 41) }, { 9.0, V(10, 9, 20) }, { 10, V(6, 5.4, 15) } },
		to = { { 7.05, V(0, 2, -14) }, { 7.9, V(0, 4, -12) }, { 9.0, V(0, 5.6, -5) }, { 10, V(0, 5.2, -4) } },
		fov = { { 7.05, 66 }, { 8.2, 64 }, { 10, 60 } } },
})
Film.SHOTS = SHOTS
local SHAKES = { { HIT, 1.1, 0.16 }, { 0.5, 0.35, 0.4 }, { FLOOR, 1.5, 0.28 }, { 3.2, 0.4, 0.4 }, { 3.6, 0.3, 0.3 }, { 4.1, 0.5, 0.3 }, { 7.1, 0.25, 0.8 } }

local LOOK = {
	-- (the white space the end of the fight is fought in: bright all round, and what stands in it is black)
	open = { ambient = rgb(206, 204, 224), ambientLow = rgb(168, 162, 194), ambientPower = 1.9, sun = V(0.45, 0.66, 0.5), sunColor = rgb(244, 244, 255), sunPower = 4.6, haze = rgb(188, 184, 206), fogNear = 120, fogFar = 1700, exposure = 0.27 },
	fight = { ambient = rgb(166, 170, 208), ambientLow = rgb(108, 100, 142), ambientPower = 1.7, sun = V(0.45, 0.66, 0.5), sunColor = rgb(226, 230, 252), sunPower = 4.4, haze = rgb(42, 42, 64), fogNear = 110, fogFar = 1500, exposure = 0.28 },
	white = { ambient = rgb(196, 200, 226), ambientLow = rgb(120, 116, 150), ambientPower = 1.7, sun = V(0.3, 0.5, 0.6), sunColor = rgb(236, 240, 255), sunPower = 4.4, haze = rgb(58, 58, 86), fogNear = 90, fogFar = 1300, exposure = 0.27 },
	after = { ambient = rgb(160, 164, 204), ambientLow = rgb(104, 96, 140), ambientPower = 1.6, sun = V(0.5, 0.6, 0.4), sunColor = rgb(220, 226, 252), sunPower = 4.2, haze = rgb(40, 40, 62), fogNear = 90, fogFar = 1400, exposure = 0.27 },
	alone = { ambient = rgb(150, 152, 196), ambientLow = rgb(96, 84, 134), ambientPower = 1.25, sun = V(0.5, 0.5, 0.5), sunColor = rgb(206, 212, 250), sunPower = 2.6, haze = rgb(22, 21, 36), fogNear = 40, fogFar = 420, exposure = 0.24 },
}
local WHEN: { any } = { { 0, "open" }, { 0.34, "open" }, { 1.5, "white" }, { 2.0, "white" }, { 2.8, "after" }, { 7.1, "after" }, { 9.0, "alone" }, { 10, "alone" } }

function Film.new(kit: any, o: any): any
	local X = Stage.new(kit, o)
	local low, pile = X.low, X.pile
	local Lay = X.Lay
	X.P, X.eye = V(0, 3, 2), V(0, 10, 30)
	-- the time of all that only floats: it stops with the blow
	function X.still(t: number): number
		return if t < STILL then t elseif t < LOOSE then STILL + 0.03 * (t - STILL) else t - (LOOSE - STILL) * 0.97
	end

	-- ═════ DUST ═════ what a thing of stone is once it lets go: its own splinters, thousands of them
	local swarm = { pile({ mesh = "swarm1", n = 40, mat = "Basalt", color = rgb(176, 174, 206), cast = false, fixed = true }), pile({ mesh = "swarm2", n = 68, mat = "Basalt", color = rgb(176, 174, 206), cast = false, fixed = true }) }
	local spark = pile({ mesh = "swarm2", n = if low then 14 else 30, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local function dust(kind: number, p: Vector3, size: Vector3, t0: number, t: number, id: number)
		local u = t - t0
		if u <= 0 then
			return
		end
		local k = E.out(F.span(0, 2.6, u))
		local clear = 1 - F.bump(0, 0.12, 1.8, 3.2, u) * 0.96
		-- (never so near that one splinter fills the picture)
		local d = X.eye - p - V(0, 2 + 14 * k + 5 * u, 0)
		local out = max(abs(d.X) - size.X * 0.68, abs(d.Y) - size.Y * (0.5 + 2.5 * k), abs(d.Z) - size.Z * 0.68)
		clear = 1 - (1 - clear) * F.span(1, 9, out)
		if clear < 0.99 then
			-- (they rise, slowly, and drift apart; every cloud turns its own way)
			local cf = CF(p + V(2 * sin(u + id), 2 + 14 * k + 5 * u, 2 * cos(u * 0.8 + id))) * A(0.1 * hs(id, 1) * u, 0.14 * hs(id, 2) * u, 0.1 * hs(id, 3) * u)
			swarm[kind].add(cf, V(size.X * (1 + 0.35 * k), size.Y * (1 + 5 * k), size.Z * (1 + 0.35 * k)), nil, clear)
		end
	end
	-- from the edge of the world inwards, until only he is left
	local function goes(p: Vector3, id: number): number
		local d = (p * V(1, 0, 1)).Magnitude
		return 6.95 + 1.05 * (1 - clamp(d / 150, 0, 1)) + 0.28 * h(id, 31)
	end
	local function tile(q: any, t: number): (number?, CFrame?, number?)
		local t0 = goes(V(q.x, 0, q.z), q.i)
		local u = t - t0
		if u <= 0 then
			return 0, nil, nil
		end
		dust(1, V(q.x, -3, q.z), V(40, 7, 40), t0, t, q.i)
		if u > 0.5 then
			return nil, nil, nil
		end
		return 1.6 * u, A(0.1 * hs(q.i, 1) * u, 0, 0.1 * hs(q.i, 2) * u), E.io(u / 0.5)
	end
	local function melt(p: Vector3, size: number, t: number, id: number): number
		-- (a chain goes link after link, from its upper end)
		local t0 = 6.9 + 0.7 * (if size > 0 then h(id, 32) else id)
		if size > 0 and t > t0 then
			dust(2, p, V(1, 1, 1) * size * 1.3, t0, t, id)
		end
		return E.io(F.span(t0, t0 + 0.5, t))
	end
	local sky = White.new(X)
	local void = Void.new(X, { from = -PRE - 1, tile = tile, melt = melt, bare = function(p: Vector3, t: number): boolean
		return t > 6.9 and t > goes(p, 1) + 0.1
	end, motes = function(t: number): number
		return 34 + 150 * F.bump(7, 8, 10, 11, t)
	end })
	X.void = void
	-- (what the fight has left in the floor)
	for i, q in { { 26, 22, 9 }, { -30, 6, 12 }, { -12, -52, 10 }, { 48, -12, 8 }, { 14, 40, 7 }, { -2, -8, 14 } } do
		void.hit(-6, V(q[1], 0, q[2]), q[3], { chips = 0, arms = 4 })
	end
	void.hit(FLOOR, C + V(4, 0, 6), 15, { chips = 22, arms = 7, ring = 0.35, dust = 0.5 })
	void.hit(2.84, V(0.4, 0, 1), 4.5, { chips = 6, quiet = true, whole = true, dust = 0.15 })

	-- ═════ THE SYSTEM ═════
	local sys = Actor.new(kit, "the_system", { tall = TALL })
	local pose = sys.pose
	do
		local open = pose("open_chest", 2)
		-- (it goes into him from below: the chest thrown back, both arms flung out, the head after them; and like that it stays)
		local struck = pose("open_chest", 2, { Body = { 16, 0, 2, 0, -1.6, -2.2 }, Torso = { 15, 0, 0 }, Chest = { 24, 0, 2 }, Head = { 40, 6, 6 }, R = { 0.78, -0.24, 0.12, 20 }, L = { 0.84, -0.06, 0.02, 20 }, F = { 0.1, 0.16, 0.3, 0.1 }, open = 1, look = 0 })
		local knee = pose("one_knee", 2)
		local last = pose("offer", 3, { PR = { 1.4, 3, 5, 0 }, R = { 0.04, -0.36, 0.86 }, HR = { 20, -80, 0 }, FR = { 0.8, 0.84, 0.9, 0.6 } })
		local gives = pose("offer", 3, { PR = { 1.4, 3, 5, 0 }, R = { 0.06, -0.30, 0.92 }, HR = { 44, -92, 0 }, FR = { 0.1, 0.13, 0.2, 0.04 } })
		sys:line({
			{ 0, open }, { 0.3, open }, { 0.42, struck }, { 0.95, pose("open_chest", 2, { Body = { 14, 0, 2, 0, -1.8, -2.2 }, Torso = { 14, 0, 0 }, Chest = { 24, 0, 2 }, Head = { 38, 6, 6 }, R = { 0.76, -0.22, 0.14, 20 }, L = { 0.82, -0.05, 0.04, 20 }, F = { 0.2, 0.26, 0.4, 0.2 }, open = 1, look = 0 }) },
			{ 2.0, pose("open_chest", 2, { Body = { 14, 0, 2, 0, -1.8, -2.2 }, Torso = { 14, 0, 0 }, Chest = { 24, 0, 2 }, Head = { 38, 6, 6 }, R = { 0.76, -0.22, 0.14, 20 }, L = { 0.82, -0.05, 0.04, 20 }, F = { 0.2, 0.26, 0.4, 0.2 }, open = 1, look = 0 }) },
			{ 2.36, pose("one_knee", 1, { Body = { 2, 0, 4, 0, -2.6, -0.6 }, Head = { 6, 0, 4 } }) }, { FLOOR, knee }, { 2.9, pose("one_knee", 2, { Body = { -14, 8, 3, 0, -7.9, 0 }, Head = { -32, 0, 4 } }) }, { 3.3, knee }, { 4.5, knee },
			-- (slowly: it has to lift an arm that weighs as much as a house)
			{ 4.95, pose("offer", 2, { PR = { 1.4, 3, 5, 0 } }) }, { 5.35, last }, { 5.66, gives }, { 6.9, gives }, { 7.5, pose("offer", 3, { PR = { 1.4, 3, 5, 0 }, Head = { -20, 0, 0 }, look = 0.3 }) }, { 10, pose("offer", 3, { PR = { 1.4, 3, 5, 0 }, Head = { -20, 0, 0 }, look = 0.3 }) },
		})
	end
	local HOME = CF(C) * A(0, pi, 0)
	local cracks = Bodies.cracks("the_system", sys.r.design.points and sys.r.design.points.Heart.at or V(0, 20, 0), if low then 46 else 84, 6)
	-- (the longest pieces are there on every computer, the last ones only where there is room)
	local white = pile({ mesh = "shardLine", n = #cracks, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local ray = pile({ mesh = "shardLine", n = if low then 26 else 54, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local heart = V(0, 22, -16)
	local heart0 = heart
	local turns = { 0.4, 1.5, 2.6, 3.7 }
	local remains = Remains.new(sys)
	local function scatter(t: number)
		if t > 7.4 then
			remains(t, function(i: number): number
				return E.io(F.span(7.45 + 0.6 * h(i, 51), 8.9 + 0.7 * h(i, 51), t))
			end, t - 7.4)
		end
	end
	local function system(t: number)
		local r = sys.r
		r:form("broken")
		local wild = F.hit(t - HIT, 0.35)
		local dim = 1 - 0.75 * E.io(F.span(2.1, 3.0, t)) + 0.5 * F.bump(4.5, 5.3, 6.6, 7.4, t) * 0.6
		r:lit(clamp(dim + wild, 0, 1))
		-- (blinding: for a moment the stone itself is white)
		r:tint(rgb(236, 242, 255), 0.16 * F.bump(HIT, 0.8, 1.4, 2.5, t))
		for i = 1, 4 do
			turns[i] = i * 1.1 + 0.5 * (if i % 2 == 0 then -1 else 1) * X.still(t) * (1 - F.span(2.6, 3.4, t))
		end
		sys:at(t, HOME, { rings = turns, look = X.P + V(0, 2, 0), breath = X.still(t) })
		scatter(t)
		heart = sys:point("Heart")
		-- the fracture: from the core over all of it, along the edges of its own stones
		local run = (t - HIT) * 34
		local on = 1 - 0.8 * E.io(F.span(2.3, 3.4, t))
		if t > HIT and t < 9 then
			local w0 = (0.1 + 0.16 * F.bump(HIT, 0.9, 1.9, 2.6, t)) * on
			local clear = 1 - (1 - E.io(F.span(7.4, 8.4, t))) * (0.35 + 0.65 * on)
			for _, c in cracks do
				if c.far < run then
					local j = r:at(c.joint)
					local a, b = j * (c.a * r.s), j * (c.b * r.s)
					local k = clamp((run - c.far) / max(0.5, (c.b - c.a).Magnitude), 0, 1)
					b = a:Lerp(b, k)
					local d = b - a
					if d.Magnitude > 0.02 then
						white.add(CFrame.lookAt((a + b) / 2, b), V(w0 * (1.25 - 0.13 * c.step), w0, d.Magnitude * 1.1), nil, clear)
					end
				end
			end
		end
		-- what shines out of the wound: thin rays, never the same two moments, still when all is still
		local out = F.bump(HIT, 0.5, 1.9, 2.3, t)
		if out > 0 then
			local s = X.still(t)
			for i = 1, if low then 26 else 54 do
				local tick = floor(s * 9 + h(i, 1))
				local d = (hv(i * 7 + tick) + V(0, 0.1, 0.9)).Unit
				local len = (3 + 15 * h(i + tick, 2) ^ 2) * out
				local from = heart + d * 1.2
				ray.add(CFrame.lookAt(from + d * len / 2, from + d * len), V(0.16, 0.05, len), nil, 0.35 + 0.6 * h(i + tick, 3))
			end
		end
	end

	-- ═════ THE GREAT RINGS ═════ over and behind it; then each bow lets go by itself, turns, falls
	local RINGS = { { 27, V(0, 21, -30), 0.05, 0.1, { 1, 1, 2, 1 } }, { 41, V(0, 24, -40), -0.16, 0.12, { 3, 2, 3 } }, { 66, V(0, 26, -58), 0.1, -0.3, { 1, 3, 1, 2 } }, { 104, V(0, 30, -84), -0.1, 0.24, { 3, 3, 2, 3 } } }
	local BOWS: { any } = {}
	for i, q in RINGS do
		local a, free = 0, 2 * pi
		for _, b in q[5] do
			free -= X.BOWS[b]
		end
		free /= #q[5]
		for k, b in q[5] do
			a += X.BOWS[b] / 2 + free / 2
			table.insert(BOWS, { ring = i, kind = b, a = a, id = i * 10 + k, at = 2.5 + 1.1 * ((k * 0.37 + i * 0.29) % 1) })
			a += X.BOWS[b] / 2 + free / 2
		end
	end
	local function bowAt(b: any, t: number): (CFrame, Vector3)
		local q = RINGS[b.ring]
		local s = X.still(min(t, b.at))
		local cf = CF(q[2]) * A(q[3] + 0.05 * sin(s * 0.6 + b.ring), q[4], 0) * A(0, 0, b.a + (if b.ring % 2 == 0 then -0.16 else 0.2) * s)
		return cf, cf * V(q[1], 0, 0)
	end
	local G = 62
	for _, b in BOWS do
		-- (those that come down on the plate hit it; the others go past it, down and down)
		local _, mid = bowAt(b, b.at)
		b.go = V((if mid.X < 0 then -1 else 1) * (3 + 7 * h(b.id, 1)), 4 * h(b.id, 2), 7 * hs(b.id, 3)) * (0.5 + b.ring * 0.25)
		local high = mid.Y - 2
		local land = (b.go.Y + sqrt(b.go.Y ^ 2 + 2 * G * max(0, high))) / G
		local p = mid + V(b.go.X, 0, b.go.Z) * land
		b.mid = mid
		if b.ring == 1 and p.Z > -34 and abs(p.X) < 17 then
			b.go += V((if mid.X < 0 then -1 else 1) * 17, 0, 0) / land -- (not onto it)
			p = mid + V(b.go.X, 0, b.go.Z) * land
		end
		if high > 0 and X.onPlate(p) then
			b.land = land
			b.place = V(p.X, 0, p.Z)
			void.hit(b.at + land, b.place, 10, { chips = 12, arms = 3, dust = 0.3, ring = 0.25 })
		end
	end
	local ember = pile({ mesh = "split1", n = if low then 84 else 190, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local function rings(t: number)
		local lit = 0.55 + 0.45 * F.bump(HIT, 0.7, 2, 3, t)
		for _, b in BOWS do
			local q = RINGS[b.ring]
			local cf, mid = bowAt(b, t)
			local u = t - b.at
			local R = q[1]
			local t0 = goes(b.place or mid, b.id)
			local gone = E.io(F.span(t0, t0 + 0.5, t))
			if u > 0 then
				local w = if b.land then min(u, b.land) else u
				local p = b.mid + b.go * w - V(0, G / 2 * w * w, 0)
				local turn
				if b.land then
					-- (it comes down nearly flat, and rocks once where it fell)
					local s = max(0, u - b.land)
					local flat = A(0, b.id * 1.7, 0) * A(pi / 2 + 0.16 * hs(b.id, 4) + 0.09 * exp(-s * 4) * sin(s * 12), 0, 0)
					turn = cf.Rotation:Lerp(flat, (w / b.land) ^ 1.3)
				else
					turn = cf.Rotation * A(0.9 * w * hs(b.id, 4), 0.7 * w * hs(b.id, 5), 1.3 * w * hs(b.id, 6))
				end
				cf = CF(p) * turn * CF(-R, 0, 0)
				mid = p
			end
			if gone < 1 and mid.Y > -320 then
				X.bow(b.kind, cf, V(R, R, R * (if b.ring < 3 then 0.62 else 0.42)), if b.ring < 3 then rgb(176, 174, 206) else rgb(150, 148, 184), lit * (1 - 0.85 * F.span(0.1, 1.2, u)), gone)
			end
			if t > t0 and mid.Y > -320 then
				dust(2, mid, V(0.8, 0.8, 0.8) * R, t0, t, b.id)
			end
			-- what was in it: bright splinters, and they fall slower than the stone
			if u > 0 and u < 2.2 then
				for c = 1, if low then 7 else 15 do
					local k = b.id * 31 + c
					local a = ((c * 0.618) % 1 - 0.5) * X.BOWS[b.kind]
					local from = b.mid + (V(cos(a) - 1, sin(a), 0) * R * 0.9)
					local v = hv(k) * (6 + 12 * h(k, 1)) + b.go * 0.4
					local p = from + v * (1 - exp(-u * 1.2)) - V(0, 17 * u * u, 0)
					if p.Y > 0.4 or not X.onPlate(p) then
						local d = V(v.X * 0.3, -34 * u - 4, v.Z * 0.3)
						ember.add(CFrame.lookAt(p, p + d) * A(0, 0, u * 5 * hs(k, 2)), V(1, 1, 1.8 + 3 * u) * (0.8 + 2 * h(k, 3) ^ 2) * (0.7 + 0.35 * b.ring), if c % 3 == 0 then rgb(168, 138, 255) else nil, E.into(u / 2.2))
					end
				end
			end
		end
	end

	-- ═════ THE GUARDIANS ═════
	local GUARDS: { any } = {}
	for i, q in { { "sentinel", 3.42, 29, -20 }, { "hollow", 3.3, -26, -27 }, { "architect", 3.56, -30, -6 }, { "judicator", 3.36, 27, -45 } } do
		local a = Actor.new(kit, "sys_" .. q[1], { tall = Lay.TALL[q[1]] })
		local p = V(q[3], 0, q[4])
		local g = { a = a, p = p, at = q[2], id = 200 + i, tall = Lay.TALL[q[1]], cf = CF(p) * A(0, math.atan2(p.X, p.Z - 3), 0) }
		local stand = a.pose("idle", nil, { look = 1 })
		local t0 = g.at
		a:line({ { 0, stand }, { t0, stand }, { t0 + 0.16, a.pose("fall", 1) }, { t0 + 0.5, a.pose("fall", 2, { crumble = 0 }) }, { t0 + 0.56, a.pose("fall", 2, { crumble = 0.02 }) }, { t0 + 2.2, a.pose("fall", 2, { crumble = 1 }) } })
		void.hit(t0 + 0.95, p, g.tall * 0.6, { chips = 16, arms = 4, quiet = true, whole = true, dust = 1.2 })
		GUARDS[i] = g
	end
	local function guards(t: number)
		for _, g in GUARDS do
			local r = g.a.r
			local t0 = goes(g.p, g.id)
			local gone = E.io(F.span(t0, t0 + 0.5, t))
			if gone >= 1 then
				g.a:off()
			else
				local cold = E.io(F.span(g.at - 0.2, g.at + 0.5, t))
				r:fade(gone)
				r:lit(0.6 * (1 - cold) + 0.01)
				r:tint(rgb(150, 150, 166), 0.62 * cold)
				g.a:at(t, g.cf, { look = X.P, breath = X.still(t) })
			end
			dust(2, g.p + V(0, 3, 0), V(1, 0.6, 1) * g.tall * 1.3, t0, t, g.id)
		end
	end

	-- ═════ THE CORE ═════ small, and too bright to look at
	local gem = pile({ mesh = "coreGem", n = 2, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local cage = pile({ mesh = "coreCage", n = 3, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local halo = kit:beam({ emission = 1, fade = 0.5 })
	local needle = pile({ mesh = "shardLine", n = 14, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local function core(t: number)
		local k = (E.out3(F.span(5.62, 6.0, t)) + 0.35 * F.bump(5.62, 5.74, 5.76, 6.0, t))
		if k <= 0 then
			halo:off()
			X.core = nil
			return
		end
		local palm = sys:point("Palm")
		local up = palm + V(0, 0.6 + 2.0 * E.io(F.span(5.62, 6.6, t)) + 0.12 * sin(t * 2), 0)
		local p = up:Lerp(V(0, 4.9 + 0.15 * sin(t * 1.7), -4.6), E.io(F.span(7.2, 9.2, t)))
		X.core = p
		local s = 0.62 * k
		gem.add(CF(p) * A(0.3, t * 1.4, 0), s)
		cage.add(CF(p) * A(0.2, -t * 0.9, 0.3), s * 1.5, nil, 0.1)
		cage.add(CF(p) * A(1.3, t * 0.6, 0.9), s * 2.3, rgb(168, 140, 255), 0.45)
		local right = X.cam.RightVector
		local up2 = X.cam.UpVector
		local glow = (0.8 + 0.2 * sin(t * 9) * sin(t * 5.3)) * min(1, k) + 1.2 * F.hit(t - 5.62, 0.2)
		halo:set(p - right * 5, p + right * 5, V(0, 0, 0), V(0, 0, 0), 0.22, 0.22, X.WHITE, 1 - 0.5 * min(1, glow))
		for i = 1, 12 do
			local a = i / 12 * 2 * pi + t * 0.25 * (if i % 2 == 0 then 1 else -0.6)
			local d = right * cos(a) + up2 * sin(a)
			local len = (1.1 + 1.6 * h(i, 3) + 0.5 * sin(t * 6 + i * 2)) * min(1.4, glow)
			needle.add(CFrame.lookAt(p + d * (0.9 + len / 2), p + d * (1.9 + len)), V(0.09, 0.03, len), nil, 0.35)
		end
	end

	-- ═════ WHAT IT WEIGHS ═════ 6.2 on: is he the one? Thin rings round him, a thread from the core to his chest
	local function wires(mesh: string, n: number): any
		return pile({ mesh = mesh, n = n, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	end
	local ring, fine, six, marks = wires("lineRing", 4), wires("lineRingFine", 6), wires("lineHex", 4), wires("lineMarks", 3)
	local hair = pile({ shape = "block", n = 24, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local function judge(t: number)
		local k = E.out3(F.span(6.2, 6.9, t))
		if k <= 0 or not X.core then
			return
		end
		local P = X.P
		local VIO = rgb(160, 130, 255)
		local y = 2.9 * cos((t - 6.2) * 2.2)
		ring.add(CF(P + V(0, y, 0)) * A(pi / 2, 0, 0), 2.3 * (0.5 + 0.5 * k), nil, 1 - 0.7 * k)
		fine.add(CF(P + V(0, -y * 0.7, 0)) * A(pi / 2, 0, 0), 2.7, VIO, 1 - 0.55 * k)
		marks.add(CF(P) * A(0, t * 0.5, 0) * A(0.12, 0, t * 0.35), 4.4 * (1.3 - 0.3 * k), nil, 1 - 0.55 * k)
		marks.add(CF(P) * A(0, -t * 0.4 + 1.3, 0) * A(-0.1, 0, -t * 0.3), 5.8 * (1.3 - 0.3 * k), VIO, 1 - 0.35 * k)
		-- (and where his feet are, a thin circle: the only floor there is)
		six.add(CF(P + V(0, -2.96, 0)) * A(pi / 2, 0, t * 0.3), 3.4 * k, nil, 1 - 0.7 * k)
		fine.add(CF(P + V(0, -2.97, 0)) * A(pi / 2, 0, 0), 4.6 * k, nil, 1 - 0.5 * k)
		fine.add(CF(P + V(0, -2.98, 0)) * A(pi / 2, 0, 0), 7.4 * k, VIO, 1 - 0.3 * k)
		local a, b = X.core, P + V(0, 0.4, -0.5)
		for i = 0, 7 do
			local x = (i + (t * 0.9) % 1) / 8
			local p = a:Lerp(b, x) + V(0, 0.5 * sin(x * pi), 0)
			local d = (b - a).Unit
			hair.add(F.along(p, d, V(0.2, 1, 0.1)), V(0.045, 0.45, 0.045), if i % 2 == 0 then nil else VIO, 1 - 0.8 * k * sin(x * pi))
		end
	end

	-- ═════ STONES OF THE BLOW ═════ they fly, they stop in the air with everything else, and then they fall
	local function stones(t: number)
		if t < HIT or t > 8 then
			return
		end
		local s = X.still(t) - HIT
		for i = 1, if low then 30 else 70 do
			local d = (hv(i + 500) + V(0, 0.15, 0.75)).Unit
			local far = 3 + 20 * h(i, 21)
			local p = heart0 + d * far * (1 - exp(-min(s, LOOSE) * 4))
			local fall = max(0, t - LOOSE)
			local y0 = p.Y - 0.3
			local land = sqrt(2 * y0 / 80)
			local w = min(fall, land)
			p -= V(0, 40 * w * w, 0)
			if y0 > 0 and X.onPlate(p) then
				void.scrap(CF(X.aside(p, 1, 1)) * CFrame.fromAxisAngle(hv(i), i + s * 1.6 + w * 5), 0.35 + 1.7 * h(i, 22) ^ 2.5, nil, E.io(F.span(7.2, 7.7, t)))
			end
		end
	end

	-- ── the Hunter ──
	local hunter = Hunter.new(kit, POSES, {})
	X.hunter = hunter
	local path: any = nil
	local hold = V(0, 0, 0)
	local function body(t: number)
		local p = path(t)
		local more: any = { rx = 1.2 * F.bump(2.9, 3.3, 5, 5.6, t) * sin(t * 6) }
		if t > 7 then
			-- (nothing under him: he hardly sways)
			more.rz, more.la = 0.8 * sin(t * 0.9), 2 * sin(t * 1.1)
		end
		local root = CF(p) * A(0, 0, 0)
		X.P, X.root = p, root
		hunter.at(root, t, more)
		local held = F.bump(0.24, HIT, LOOSE, 2.06, t)
		if held > 0 then
			-- (whatever he fights with, the end of it is in there)
			local on = if hunter.long > 1.5 then hunter.grip.Position:Lerp(hunter.tip, 0.8) else hunter.tip
			local to = heart - on
			root += to * held
			X.P, X.root = root.Position, root
			hunter.at(root, t, more)
		end
	end
	function X.ready()
		-- (where the open core is, and so where he has to be: worked out once)
		X.cam = CF(X.eye)
		system(0.9)
		heart0 = heart
		local S = heart + V(0.6, -1.6, 4.6)
		path = F.at({
			{ 0, S + V(1.2, 10, 5), V(-2, -40, -16) }, { HIT, S, V(0, -12, -8) }, { LOOSE, S, V(0, 0, 0) }, { 2.14, S + V(0.1, 0.4, 2.4), V(0, 2, 22) }, { 2.4, V(0.5, S.Y - 2.4, -5.4), V(0, -26, 20) }, { 2.8, V(0.4, 1.75, 1.2), V(0, -52, 9) }, { 2.84, V(0.4, 1.6, 1.6), V(0, 0, 8) }, { 3.15, V(0.3, 1.7, 2.9), V(0, 0, 0) },
			{ 3.5, V(0.2, 2.86, 2.9) }, { 4.5, V(0.1, 2.86, 2.8) }, { 5.0, V(0, 2.88, 3.5) }, { 5.5, V(0, 2.9, 3.5) }, { 6.0, V(0, 2.97, 3.1) }, { 7, V(0, 3, 3) }, { 10, V(0, 3, 3) },
		})
		sys:off()
		X.flush()
	end

	-- ── the light ──
	local key, rim, lamp = kit:light(), kit:light(), kit:light()
	X.key, X.rim = key, rim
	X.LOOK = { duel = LOOK.open }
	local climb = Climb.new(X, {
		sys = sys, home = HOME,
		show = function(a: any, w: number, t: number, at: CFrame)
			local r = sys.r
			r:form("broken")
			r:lit(1)
			for i = 1, 4 do
				turns[i] = i * 1.1 + 0.5 * (if i % 2 == 0 then -1 else 1) * X.still(t)
			end
			a:at(w, at, { rings = turns, look = X.P + V(0, 1, 0), breath = X.still(t) })
		end,
		-- (it is bright here already: a blow darkens more than it whitens)
		lit = function(s: any, white: number)
			s.exposure = LOOK.open.exposure + 0.12 * white
			s.saturation, s.contrast, s.bright, s.bloom = 0.04, 0.05 + 0.12 * white, 0.02 * white, 0.16 + 0.1 * white
			s.shadow = 150
		end,
		sky = function(t: number)
			X.dome.add(CF(X.eye), V(960, 960, 960), rgb(38, 38, 60))
			X.haze(t, 0.15 * (1 - sky(t)))
		end,
	})
	X.clash = climb
	local blaze, small = X.glow(17, rgb(226, 232, 255)), X.glow(5.4, rgb(206, 212, 255))
	local function light(t: number)
		local s = X.light(LOOK, WHEN, t)
		local bright = sky(t)
		local hit = F.hit(t - HIT, 0.1)
		local hush = F.bump(STILL, STILL + 0.1, LOOSE - 0.05, LOOSE + 0.1, t)
		local seen = F.hit(t - 5.62, 0.16)
		s.exposure += (0.5 - 0.42 * bright) * hit + 0.1 * hush + 0.25 * seen
		s.saturation = 0.04 - 0.45 * hush
		s.contrast = 0.03 + 0.05 * hush
		s.bright = (0.12 - 0.1 * bright) * hit
		s.bloom = 0.5 - 0.34 * bright * (1 - F.span(HIT, 0.6, t)) + (0.8 - 0.6 * bright) * hit + 0.1 * F.bump(HIT, 0.6, 1.9, 2.4, t) + 0.3 * seen
		s.focus = X.P
		s.shadow = if t < 1 then 60 elseif t < 4.5 then 150 elseif t < 7 then 60 else 150
		kit:env(s)
		local black = E.io(F.span(7.6, 9.2, t))
		X.dome.add(CF(X.eye), V(960, 960, 960), F.mix(rgb(38, 38, 60), rgb(20, 18, 32), black))
		X.haze(t, (0.15 - 0.08 * black) * (1 - bright))
		local P = X.P
		local toCam = (X.eye - P) * V(1, 0, 1)
		toCam = if toCam.Magnitude > 0.1 then toCam.Unit else V(0, 0, 1)
		key:set(P + V(2, 9, 3), rgb(226, 234, 255), 0.9 + 0.5 * black, 28)
		rim:set(P - toCam * 5.5 + V(toCam.Z, 0, -toCam.X) * 3 + V(0, 4, 0), rgb(176, 166, 255), 0.8 + 0.5 * black, 18)
		blaze(heart, 1.15 * F.bump(HIT - 0.02, HIT + 0.05, 1.9, 2.5, t), 3)
		small(X.core, F.bump(5.58, 5.7, 20, 21, t), 0.8)
		if t < 2.6 then
			lamp:set(heart + V(0, 0, 3), X.WHITE, 1.1 * F.bump(HIT - 0.02, HIT + 0.06, 1.9, 2.6, t) + 0.7 * hit, 60)
		elseif X.core then
			lamp:set(X.core, rgb(214, 220, 255), 1.5 * F.bump(5.6, 5.8, 7.5, 9, t) + 0.55 * F.span(7.5, 9, t) + 1.5 * seen, 26)
		else
			lamp:off()
		end
	end

	-- ── what it writes ──
	local W = X.Words
	local down = { { text = W.DOWN[1], from = 8.3, kind = "line" }, { text = W.DOWN[2], from = 8.95, kind = "line" } }
	local function page(t: number)
		kit:panel(if t > 8.25 then { { lines = down, t = t, leaves = 11.6, x = 0.5, y = 0.2, rot = 0.5 * F.hit(t - 8.95, 0.06) } } else {}, if t > 8.25 then 1.9 else nil)
	end

	X.ready()
	local cuts = { PRE }
	for _, at in climb.cuts do
		table.insert(cuts, at + PRE)
	end
	for _, at in CUTS do
		table.insert(cuts, at + PRE)
	end
	table.sort(cuts)
	local film: any = { length = Film.LENGTH, beats = Film.beats, cuts = cuts, X = X, before = PRE }
	local climbing = false
	function film.at(second: number)
		local t = second - PRE
		X.t = t
		if t < 0 then
			climbing = true
			climb.at(t)
			rings(t)
			guards(t)
			void.at(t)
			core(t)
			X.was = t
			X.flush()
			return
		elseif climbing then
			climbing = false
			climb.off()
			for _, k in climb.takes do
				k.sys:off()
			end
		end
		if t < 0.9 then
			system(t) -- (the core first: his hands go to it)
		end
		body(t)
		X.shoot(SHOTS, SHAKES, t, { calm = 1 - 0.85 * F.bump(STILL, STILL + 0.1, LOOSE - 0.05, LOOSE, t) })
		if t >= 0.9 then
			system(t)
		end
		rings(t)
		guards(t)
		stones(t)
		void.at(t)
		core(t)
		judge(t)
		light(t)
		page(t)
		X.was = t
		X.flush()
	end
	function film.trial(): number
		local clock = os.clock()
		film.at(0.9)
		film.at(PRE + 1.5)
		film.at(PRE + 7.9)
		local cost = (os.clock() - clock) / 3
		X.was = 0
		film.at(0)
		return cost
	end
	return film
end
return Film
