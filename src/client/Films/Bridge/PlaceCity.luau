--!native
--!optimize 2
--[[
	THE CITY ROUND THE BRIDGE and its river (client/Films/Bridge/PlaceForms adds these). Three depths: towers on the near
	shore with their floors and lit windows, the town behind them, and roofs and hills that are hardly more than haze. Each
	depth is one shape in the bridge's own studs; the haze between is in its colors already (the air of the game adds to it).
	The towers have nine ways to be built and none has its double. Where the sun stands the town is low and the river opens.
		brShore               the near shore, ahead and to the left
		brTown1..3            what lies behind it: the town, the last roofs, hills, water. 1 = to the right (and the shore
		                      there), 2 = ahead, 3 = to the left. Behind the lens there is nothing: no moment of the film looks there
		brLit      the windows where somebody left the light on
		brRiver, brGlint (the sun on the water: used three times over, each lot bright in its turn)
	Roblox draws no piece longer than 2,048 studs: that is why it is cut up, and why what would stand at 3,000 studs stands at
	1,400 and is smaller (City.far). The lens moves sixty studs in all: nobody can tell.
	Directions are given as degrees from -Z (down the bridge) towards -X (the city's side): the sun stands at City.SUN.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local V, V2, C3, rgb = Vector3.new, Vector2.new, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, abs, floor, clamp, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.floor, math.clamp, math.rad, math.exp
local h, hs, mix = F.h, F.hs, F.mix

local City: any = {}
local WATER = Plan.ROAD.water
local HAZE = Plan.C.haze
local S = Plan.SUN.toward
City.SUN = math.deg(math.atan2(-S.X, -S.Z))
local function at(az: number, r: number, y: number): Vector3
	local a = rad(az)
	return V(-sin(a) * r, y, -cos(a) * r)
end
City.at = at
City.PARTS = { "brShore", "brTown1", "brTown2", "brTown3" }
City.EDGE = 1000 -- (how far the river's own piece goes)
-- what is `r` away and `tall` over the water's shore, brought to `to`: how tall it is there, seen from the bridge
local EYE = 5
local function far(r: number, to: number, tall: number): number
	local k = to / r
	return EYE + (WATER + 7 + tall - EYE) * k - (WATER + 7)
end

return function(add: any, K: any): any
	local face, box, new, dim = K.face, K.box, K.new, K.dim
	local function within(a: number, b: number): number -- (degrees between two directions)
		return abs((a - b + 180) % 360 - 180)
	end

	-- ── a building ── m: its walls, L: its lit windows; air = how much haze lies before it
	local record: { any }? = nil -- (City.blocks: where they are, how large, what color; nothing is built)
	local function town(m: any, L: any?, air: number, less: boolean?)
		local T: any = {}
		local function see(c: Color3, y: number): Color3
			local k = air + (1 - air) * 0.42 * exp(-(y - WATER) / 75)
			return mix(c, HAZE, k)
		end
		T.see = see
		local seed = 0
		-- a wall from a to b (on the ground, seen from outside: a left, b right), between two heights
		local function wall(a: Vector3, b: Vector3, y0: number, y1: number, o: any, a1: Vector3?, b1: Vector3?)
			local e = b - a
			local out = V(-e.Z, 0, e.X)
			local mid = (a + b) / 2
			if out:Dot(mid) > 0 then
				out = -out
			end
			-- (the side nobody on the bridge can see)
			if o.mid and out:Dot(mid - o.mid) < 0 then
				return
			end
			seed += 1
			local ta, tb = a1 or a, b1 or b
			local function p(u: number, v: number): Vector3
				local q = a:Lerp(b, u):Lerp(ta:Lerp(tb, u), v)
				return V(q.X, y0 + (y1 - y0) * v, q.Z)
			end
			local function patch(u0: number, u1: number, v0: number, v1: number, c: Color3, off: number, into: any?)
				local n = out.Unit * off
				local w0, w1 = y0 + (y1 - y0) * v0, y0 + (y1 - y0) * v1
				face(into or m, { p(u0, v0) + n, p(u1, v0) + n, p(u1, v1) + n, p(u0, v1) + n }, if into then c else { see(c, w0), see(c, w0), see(c, w1), see(c, w1) }, out)
			end
			local len, tall = e.Magnitude, y1 - y0
			local lift = o.lift or 1
			patch(0, 1, 0, 1, if o.kind == "fins" or o.kind == "bands" then o.glass else o.wall, 0)
			local rows, cols = max(2, floor(tall / o.floor + 0.5)), max(2, floor(len / o.room + 0.5))
			local kind = o.kind
			if kind == "bands" then
				for i = 0, rows do
					local v = i / rows
					patch(0, 1, max(0, v - 0.16 / rows), min(1, v + 0.16 / rows), o.wall, 0.5 * lift)
				end
				for i = 1, cols - 1, 3 do
					patch(i / cols - 0.006, i / cols + 0.006, 0, 1, dim(o.wall, 0.9), 0.6 * lift)
				end
			elseif kind == "fins" then
				for i = 0, cols do
					local u = i / cols
					patch(max(0, u - 0.17 / cols), min(1, u + 0.17 / cols), 0, 1, o.wall, 0.6 * lift)
				end
				for i = 1, rows - 1, 4 do
					patch(0, 1, i / rows, (i + 0.5) / rows, dim(o.wall, 0.86), 0.7 * lift)
				end
			elseif kind == "holes" then
				for i = 0, rows - 1 do
					for k = 0, cols - 1 do
						if h(seed * 31 + i, k) > 0.06 then
							patch((k + 0.24) / cols, (k + 0.76) / cols, (i + 0.22) / rows, (i + 0.78) / rows, mix(o.glass, o.wall, 0.25 * h(seed + i, k)), 0.4 * lift)
						end
					end
				end
			elseif kind == "pairs" then
				for i = 0, rows - 1 do
					for k = 0, cols - 1, 2 do
						patch((k + 0.2) / cols, min(1, (k + 1.7) / cols), (i + 0.18) / rows, (i + 0.8) / rows, o.glass, 0.4 * lift)
					end
				end
			end
			-- where the light is still on
			if L and o.lit then
				for i = 1, rows - 1 do
					local whole = h(seed * 17 + i, 5) > 0.95
					for k = 0, cols - 1 do
						if (whole and h(seed + i, k + 60) > 0.25) or h(seed * 13 + i, k + 9) < o.lit then
							local q = h(seed + i * 3, k)
							local c = if q > 0.9 then rgb(214, 226, 244) elseif q > 0.5 then rgb(255, 214, 150) else rgb(255, 190, 116)
							patch((k + 0.3) / cols, (k + 0.7) / cols, (i + 0.28) / rows, (i + 0.72) / rows, mix(c, HAZE, air * 0.6), 0.9 * lift, L)
						end
					end
				end
			end
		end
		T.wall = wall
		local function corners(x: number, z: number, w: number, d: number, turn: number): { Vector3 }
			local c, s = cos(turn), sin(turn)
			local out = {}
			for i, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
				local a, b = q[1] * w / 2, q[2] * d / 2
				out[i] = V(x + a * c - b * s, 0, z + a * s + b * c)
			end
			return out
		end
		local function round(x: number, z: number, r: number, n: number, turn: number): { Vector3 }
			local out = {}
			for i = 1, n do
				local a = turn + i / n * 2 * pi
				out[i] = V(x + cos(a) * r, 0, z + sin(a) * r)
			end
			return out
		end
		-- walls round an outline, from y0 to y1, to a second outline if it is given
		local function shell(p: { Vector3 }, y0: number, y1: number, o: any, q: { Vector3 }?)
			local mid = V(0, 0, 0)
			for _, x in p do
				mid += x / #p
			end
			o.mid = mid
			for i, a in p do
				local j = i % #p + 1
				wall(a, p[j], y0, y1, o, q and q[i], q and q[j])
			end
		end
		local function lid(p: { Vector3 }, y: number, c: Color3)
			local out = {}
			for i, q in p do
				out[i] = V(q.X, y, q.Z)
			end
			face(m, out, see(c, y), V(0, 1, 0))
		end
		local function mast(x: number, z: number, y0: number, y1: number, r: number, c: Color3)
			for _, e in { V(r, 0, 0), V(0, 0, r) } do
				face(m, { V(x, y0, z) - e, V(x, y0, z) + e, V(x, y1, z) + e * 0.25, V(x, y1, z) - e * 0.25 }, see(c, y1), V(-x, 0, -z))
			end
		end

		-- the nine ways to build one: b = { az, r, w, d, tall, turn, wall, glass, seed, lit, kind, floor, room }
		local ways: { [string]: any } = {}
		function ways.steps(b: any, o: any)
			local y, w, d = b.y, b.w, b.d
			for i, k in { 0.46, 0.27, 0.17, 0.1 } do
				shell(corners(b.x, b.z, w, d, b.turn), y, y + b.tall * k, o)
				y += b.tall * k
				if i < 4 then
					lid(corners(b.x, b.z, w, d, b.turn), y, o.wall)
				end
				w *= 0.76
				d *= 0.76
			end
			local tip = corners(b.x, b.z, 1, 1, b.turn)
			shell(corners(b.x, b.z, w, d, b.turn), y, y + b.tall * 0.07, { kind = "none", wall = dim(o.wall, 0.8), glass = o.glass, floor = 99, room = 99 }, tip)
			mast(b.x, b.z, y + b.tall * 0.04, y + b.tall * 0.24, w * 0.09, dim(o.wall, 0.6))
		end
		function ways.slab(b: any, o: any)
			shell(corners(b.x, b.z, b.w, b.d * 0.5, b.turn), b.y, b.y + b.tall, o)
			local low = table.clone(o)
			low.kind = "none"
			shell(corners(b.x, b.z, b.w * 0.5, b.d * 0.36, b.turn), b.y + b.tall, b.y + b.tall * 1.05, low)
			mast(b.x + b.w * 0.16, b.z, b.y + b.tall, b.y + b.tall * 1.16, b.w * 0.012, o.glass)
		end
		function ways.round(b: any, o: any)
			local r = b.w * 0.56
			shell(round(b.x, b.z, r, 10, b.turn), b.y, b.y + b.tall * 0.9, o)
			lid(round(b.x, b.z, r, 10, b.turn), b.y + b.tall * 0.9, o.wall)
			shell(round(b.x, b.z, r * 0.72, 10, b.turn), b.y + b.tall * 0.9, b.y + b.tall, o)
			lid(round(b.x, b.z, r * 0.72, 10, b.turn), b.y + b.tall, o.wall)
		end
		function ways.needle(b: any, o: any)
			local a, t = corners(b.x, b.z, b.w, b.d, b.turn), corners(b.x, b.z, b.w * 0.5, b.d * 0.5, b.turn)
			shell(a, b.y, b.y + b.tall * 0.84, o, t)
			local plain = table.clone(o)
			plain.kind, plain.lit = "none", nil
			shell(t, b.y + b.tall * 0.84, b.y + b.tall * 0.93, plain, corners(b.x, b.z, b.w * 0.16, b.d * 0.16, b.turn))
			mast(b.x, b.z, b.y + b.tall * 0.92, b.y + b.tall * 1.12, b.w * 0.05, o.wall)
		end
		function ways.twist(b: any, o: any)
			local n = 9
			for i = 0, n - 1 do
				local k = 1 - 0.035 * i
				local p = corners(b.x, b.z, b.w * k, b.d * k, b.turn + i * 0.1)
				local q = corners(b.x, b.z, b.w * (k - 0.035), b.d * (k - 0.035), b.turn + (i + 1) * 0.1)
				shell(p, b.y + b.tall * i / n, b.y + b.tall * (i + 1) / n, o, q)
			end
		end
		function ways.twin(b: any, o: any)
			local c, s = cos(b.turn), sin(b.turn)
			for e = -1, 1, 2 do
				local x, z = b.x + c * b.w * 0.5 * e, b.z + s * b.w * 0.5 * e
				local t = b.tall * (if e < 0 then 1 else 0.86)
				shell(corners(x, z, b.w * 0.52, b.d * 0.6, b.turn), b.y, b.y + t, o)
				shell(corners(x, z, b.w * 0.34, b.d * 0.4, b.turn), b.y + t, b.y + t * 1.06, o)
			end
			local plain = table.clone(o)
			plain.kind = "bands"
			shell(corners(b.x, b.z, b.w * 0.6, b.d * 0.22, b.turn), b.y + b.tall * 0.56, b.y + b.tall * 0.63, plain)
		end
		function ways.slope(b: any, o: any)
			local p = corners(b.x, b.z, b.w, b.d * 0.7, b.turn)
			shell(p, b.y, b.y + b.tall * 0.82, o)
			-- (its roof leans: two corners high, two low)
			local y0, y1 = b.y + b.tall * 0.82, b.y + b.tall
			local hi = { V(p[1].X, y1, p[1].Z), V(p[4].X, y1, p[4].Z) }
			local lo = { V(p[2].X, y0, p[2].Z), V(p[3].X, y0, p[3].Z) }
			face(m, { lo[1], lo[2], hi[2], hi[1] }, see(mix(o.glass, HAZE, 0.25), y1), V(0, 1, 0))
			face(m, { V(p[1].X, y0, p[1].Z), lo[1], hi[1] }, see(o.wall, y0), V(-b.x, 0, -b.z))
			face(m, { V(p[4].X, y0, p[4].Z), lo[2], hi[2] }, see(o.wall, y0), V(-b.x, 0, -b.z))
			face(m, { V(p[1].X, y0, p[1].Z), V(p[4].X, y0, p[4].Z), hi[2], hi[1] }, see(o.wall, y0), V(-b.x, 0, -b.z))
		end
		function ways.stack(b: any, o: any)
			local y = b.y
			for i = 1, 5 do
				local t = b.tall * (0.14 + 0.12 * h(b.seed, i))
				local x, z = b.x + hs(b.seed, i + 20) * b.w * 0.16, b.z + hs(b.seed, i + 30) * b.d * 0.16
				local w = b.w * (0.72 + 0.26 * h(b.seed, i + 40)) * (1 - 0.05 * i)
				local p = corners(x, z, w, w * 0.9, b.turn)
				shell(p, y, y + t, o)
				lid(p, y + t, dim(o.wall, 0.9))
				y += t
			end
			mast(b.x, b.z, y, y + b.tall * 0.12, b.w * 0.014, o.glass)
		end
		function ways.old(b: any, o: any) -- (stone, a steep roof with a lantern)
			shell(corners(b.x, b.z, b.w, b.d, b.turn), b.y, b.y + b.tall * 0.7, o)
			local plain = table.clone(o)
			plain.kind, plain.wall, plain.lit = "none", mix(o.glass, rgb(76, 92, 92), 0.6), nil
			shell(corners(b.x, b.z, b.w * 1.04, b.d * 1.04, b.turn), b.y + b.tall * 0.7, b.y + b.tall * 0.9, plain, corners(b.x, b.z, b.w * 0.34, b.d * 0.34, b.turn))
			shell(corners(b.x, b.z, b.w * 0.24, b.d * 0.24, b.turn), b.y + b.tall * 0.9, b.y + b.tall * 0.97, plain)
			mast(b.x, b.z, b.y + b.tall * 0.95, b.y + b.tall * 1.1, b.w * 0.05, plain.wall)
		end
		local WALLS = { rgb(122, 104, 98), rgb(146, 124, 108), rgb(96, 92, 104), rgb(112, 84, 74), rgb(84, 88, 104), rgb(134, 118, 114), rgb(74, 74, 92), rgb(154, 134, 116) }
		local GLASS = { rgb(48, 54, 74), rgb(58, 56, 70), rgb(40, 48, 66), rgb(66, 62, 72) }
		function T.put(b: any)
			local p = at(b.az, b.r, 0)
			b.x, b.z, b.y = p.X, p.Z, b.y or WATER + 7
			b.turn = b.turn or hs(b.seed, 3) * 0.5
			local o = {
				kind = b.kind or ({ "bands", "fins", "holes", "pairs" })[1 + floor(h(b.seed, 4) * 3.999)], wall = b.wall or WALLS[1 + floor(h(b.seed, 5) * 7.999)], glass = b.glass or GLASS[1 + floor(h(b.seed, 6) * 3.999)],
				floor = (b.floor or 1) * (11 + 6 * h(b.seed, 7)), room = (b.room or 1) * (9 + 6 * h(b.seed, 8)), lit = b.lit, lift = b.lift,
			}
			if less then
				-- (every window is too much: broad ribs and bands say "floors" too)
				o.kind = if o.kind == "holes" then "bands" elseif o.kind == "pairs" then "fins" else o.kind
				o.floor *= if o.kind == "bands" then 2.6 else 9
				o.room *= if o.kind == "fins" then 2.2 else 9
			end
			if record then
				table.insert(record, { b = b, c = see(mix(o.wall, o.glass, 0.42), b.y + b.tall * 0.6), top = see(o.wall, b.y + b.tall) })
				return
			end
			ways[b.way](b, o)
		end
		return T
	end
	City.town = town

	-- ══ THE NEAR SHORE ═════════════════════════════════════════════════
	-- (the towers that make the line of it are placed by hand: none beside its like)
	local NEAR = {
		{ "needle", 25, 890, 78, 78, 548, 0.5, "fins" }, { "steps", 14.5, 730, 74, 66, 318, 0.25, "holes" }, { "round", 31.5, 820, 62, 62, 262, 0, "bands" }, { "slab", 19.5, 760, 92, 70, 236, 0.9, "bands" },
		{ "twist", 8.6, 800, 58, 58, 352, 0.2, "bands" }, { "old", 11.4, 690, 56, 50, 170, 0.1, "holes" }, { "stack", 35.2, 905, 72, 72, 214, 0.4, "pairs" }, { "slope", 22.4, 700, 54, 54, 150, 0.7, "pairs" }, { "twin", 4.4, 905, 84, 60, 292, 0.1, "fins" },
		{ "slab", -5.5, 790, 84, 62, 212, -0.3, "fins" }, { "steps", -10.5, 860, 68, 60, 286, -0.1, "fins" }, { "slope", -15.6, 760, 60, 56, 186, -0.6, "bands" }, { "round", -20.5, 850, 54, 54, 232, 0, "fins" }, { "stack", -26, 800, 66, 60, 158, -0.5, "holes" },
		{ "twin", 66, 1010, 88, 64, 330, 1.2, "bands" }, { "needle", 74, 930, 64, 64, 404, 1, "bands" }, { "slab", 79.5, 860, 90, 66, 246, 1.5, "pairs" }, { "round", 86, 940, 66, 66, 300, 0, "fins" }, { "steps", 93, 880, 72, 64, 274, 1.5, "fins" }, { "old", 70, 870, 60, 56, 160, 1.1, "holes" },
		{ "old", 201, 790, 58, 52, 168, 0.1, "holes" }, { "twin", 210, 880, 80, 58, 262, 0.4, "fins" },
	}
	local near: any = {}
	for half = 1, 2 do
		near[half] = function(one: any, lit: any?, less: boolean?)
			local function mine(az: number): boolean
				return (az > 140 and az < 300) == (half == 2)
			end
			local T = town(one, lit, 0.24, less)
			for i, q in NEAR do
				if mine(q[2]) then
					T.put({ way = q[1], az = q[2], r = q[3], w = q[4], d = q[5], tall = q[6], turn = q[7], kind = q[8], seed = i * 7 + 2, lit = 0.035, floor = if q[8] == "holes" then 1.35 else 1, room = if q[8] == "holes" or q[8] == "pairs" then 1.25 else 1 })
				end
			end
			local see = T.see
			-- the quay and the low town along it
			local WALL, LAND = rgb(98, 86, 82), rgb(78, 70, 70)
			for _, q in { { -62, 37, 604 }, { 60, 98, 800 }, { 196, 224, 590 } } do
				if not mine(q[1]) then
					continue
				end
				local n = floor((q[2] - q[1]) / 4)
				for i = 0, n - 1 do
					local a0, a1 = q[1] + (q[2] - q[1]) * i / n, q[1] + (q[2] - q[1]) * (i + 1) / n
					local r0, r1 = q[3] + 26 * F.noise(a0 * 0.11, 3, 1), q[3] + 26 * F.noise(a1 * 0.11, 3, 1)
					local p, s = at(a0, r0, WATER - 1), at(a1, r1, WATER - 1)
					local up = V(0, 9, 0)
					face(one, { p, s, s + up, p + up }, { see(dim(WALL, 0.6), WATER), see(dim(WALL, 0.6), WATER), see(WALL, WATER + 30), see(WALL, WATER + 30) }, -p)
					face(one, { p + up, s + up, at(a1, City.EDGE, WATER + 8), at(a0, City.EDGE, WATER + 8) }, { see(LAND, WATER + 40), see(LAND, WATER + 40), HAZE, HAZE }, V(0, 1, 0))
					for k = 1, if less then 1 else 3 do
						local az = a0 + (a1 - a0) * h(i * 5 + k, q[3])
						local tall = 16 + 44 * h(i * 5 + k, 8) ^ 2
						if within(az, 0) > 4.5 and not (less and i % 2 == 0) then
							T.put({ way = if h(i, k) > 0.3 then "slab" else "slope", az = az, r = q[3] + 42 + k * 24, w = 24 + 26 * h(i + k, 9), d = 40, tall = tall, seed = i * 13 + k + q[3], kind = if k == 1 then "pairs" else "none", lit = if k == 1 then 0.06 else nil, floor = 1.3, room = 1.3 })
						end
					end
				end
			end
			if half == 2 then
				return
			end
			-- where the bridge comes ashore: the blocks that hold its cables, then arches
			do
				local e, z0 = -1, Plan.ROAD.far
				local stone = rgb(118, 104, 98)
				local function wallBox(x: number, y0: number, y1: number, z: number, w: number, d: number, c: Color3)
					local lo, hi = see(dim(c, 0.72), y0 + 30), see(c, y1 + 60)
					for s = -1, 1, 2 do
						face(one, { V(x + s * w / 2, y0, z - d / 2), V(x + s * w / 2, y0, z + d / 2), V(x + s * w / 2, y1, z + d / 2), V(x + s * w / 2, y1, z - d / 2) }, { lo, lo, hi, hi }, V(s, 0, 0))
					end
					face(one, { V(x - w / 2, y0, z - e * d / 2), V(x + w / 2, y0, z - e * d / 2), V(x + w / 2, y1, z - e * d / 2), V(x - w / 2, y1, z - e * d / 2) }, { lo, lo, hi, hi }, V(0, 0, -e))
					face(one, { V(x - w / 2, y1, z - d / 2), V(x + w / 2, y1, z - d / 2), V(x + w / 2, y1, z + d / 2), V(x - w / 2, y1, z + d / 2) }, hi, V(0, 1, 0))
				end
				for s = -1, 1, 2 do
					wallBox(s * 37, WATER, 7, z0 + e * 14, 13, 34, stone)
					wallBox(s * 37, 7, 13, z0 + e * 14, 9, 24, dim(stone, 1.15))
				end
				wallBox(0, -12, -0.05, z0 + e * 130, 66, 232, dim(stone, 0.9))
				for i = 0, 3 do
					wallBox(0, WATER, -12, z0 + e * (30 + i * 58), 58, 11, stone)
				end
			end
			-- a freight boat on its way to where it will not get today
			local b, bz = at(41, 560, WATER), 0
			box(one, CFrame.new(b) * CFrame.Angles(0, 0.9, 0) * CFrame.new(0, 2.6, bz), V(13, 5.4, 62), see(rgb(70, 46, 44), WATER + 70))
			box(one, CFrame.new(b) * CFrame.Angles(0, 0.9, 0) * CFrame.new(0, 9, 23), V(10, 8, 9), see(rgb(150, 132, 118), WATER + 70))
			for i = 1, 4 do
				box(one, CFrame.new(b) * CFrame.Angles(0, 0.9, 0) * CFrame.new(0, 7, 14 - i * 9.4), V(10, 3.6 + 2 * h(i, 3), 8.4), see(({ rgb(120, 62, 46), rgb(66, 82, 96), rgb(140, 112, 76), rgb(82, 84, 74) })[i], WATER + 70))
			end
		end
	end
	-- (which windows: those ahead and on the city's side; behind us the sun is on the walls)
	add("brShore", nil, function(less: boolean?)
		local m = new()
		near[1](m, nil, less)
		return m
	end, true)

	-- ══ THE TOWN BEHIND ════════════════════════════════════════════════
	local WAY = { "steps", "slab", "round", "needle", "slope", "stack", "old", "twin", "slab" }
	local function open(az: number): number -- (low where the sun stands, and to the right of the bridge, where the harbor is)
		return (1 - 0.8 * exp(-(within(az, City.SUN + 1) / 10) ^ 2)) * (1 - 0.45 * exp(-(within(az, -70) / 34) ^ 2))
	end
	local wet: any
	local function town2(m: any, L: any?, from: number, to: number, less: boolean?)
		local T = town(m, L, 0.56, less)
		local i, az = 0, -66
		while az < 262 do
			i += 1
			if az >= from and az < to then
				-- (the town rises and falls: two hills of towers, lanes between)
				local rise = 0.42 + 0.58 * clamp(0.5 + 0.9 * F.noise(az * 0.045, 11, 4), 0, 1)
				local tall = (110 + 330 * h(i, 21) ^ 1.6) * open(az) * rise + 24
				local r, r2 = 1160 + 420 * h(i, 23), 1050 + 250 * h(i, 23)
				T.put({ way = WAY[1 + (i * 4 + floor(h(i, 22) * 3)) % #WAY], az = az, r = r2, w = (62 + 44 * h(i, 24)) * r2 / r, d = 62 + 30 * h(i, 25), tall = far(r, r2, tall), seed = i * 11 + 5, lit = 0.02, kind = if less then "none" elseif i % 4 == 0 then "fins" elseif i % 4 == 2 then "bands" else "none", floor = 2.6, room = 2, lift = 2 })
			end
			az += 2.5 + 2.5 * h(i, 26)
		end
	end
	for part, q in { { 195, 285 }, { -75, 15 }, { 15, 100 } } do
		local from, to = q[1], q[2]
		add("brTown" .. part, nil, function(less: boolean?)
			local m = new()
			town2(m, nil, from, to, less)
			if part == 1 then
				near[2](m, nil, less)
			end
			local T = town(m, nil, 0.78)
			for i = 1, 74 do
				local az = -75 + 335 * i / 74 + hs(i, 31) * 1.6
				if az >= from and az < to and not (less and i % 2 == 0) then
					local r, r2 = 1900 + 500 * h(i, 32), 1310 + 45 * h(i, 32)
					local tall = (90 + 330 * h(i, 34) ^ 2) * (0.35 + 0.65 * open(az)) + 22
					T.put({ way = ({ "slab", "needle", "slope", "slab", "old" })[1 + i % 5], az = az, r = r2, w = (80 + 60 * h(i, 33)) * r2 / r, d = 40, tall = far(r, r2, tall), seed = i * 17 + 3, kind = "none" })
				end
			end
			-- hills, one behind the other
			for k, q in { { 2500, 1385, 150, 0.86 }, { 2900, 1408, 250, 0.93 } } do
				local last: any = nil
				local c = mix(rgb(96, 92, 120), HAZE, q[4])
				local n = math.ceil((to - from) / (if less then 9 else 5))
				for i = 0, n do
					local az = from + (to - from) * i / n
					local y = 20 + q[3] * clamp(0.55 + 0.8 * F.fbm(cos(rad(az)) * 2.1 + k * 7, sin(rad(az)) * 2.1, 5), 0.12, 1.3) * (1 - 0.35 * exp(-(within(az, City.SUN) / 14) ^ 2))
					local p = { at(az, q[2], WATER - 1), at(az, q[2], WATER + 7 + far(q[1], q[2], y)) }
					if last then
						face(m, { last[1], p[1], p[2], last[2] }, { HAZE, HAZE, c, c }, -p[1])
					end
					last = p
				end
			end
			-- and the water out there
			local n = math.ceil((to - from) / (if less then 15 else 8))
			for i = 0, n - 1 do
				local a0, a1 = from + (to - from) * i / n, from + (to - from) * (i + 1) / n
				for _, q in { { City.EDGE - 4, 1200 }, { 1200, 1412 } } do
					face(m, { at(a0, q[1], WATER), at(a1, q[1], WATER), at(a1, q[2], WATER), at(a0, q[2], WATER) }, { wet(a0, q[1]), wet(a1, q[1]), wet(a1, q[2]), wet(a0, q[2]) }, V(0, 1, 0))
				end
			end
			return m
		end, true)
	end
	add("brLit", nil, function(less: boolean?)
		local m = new()
		near[1](new(), m)
		if not less then
			town2(new(), m, -14, 104)
		end
		return m
	end, true)

	-- ══ THE RIVER ══════════════════════════════════════════════════════
	local DEEP, WARM = mix(Plan.C.water, rgb(48, 84, 138), 0.6), rgb(255, 196, 138)
	function wet(az: number, r: number): Color3
		-- (at the edge it is as light as the air)
		local k = clamp(r / 1410, 0, 1)
		local c = mix(DEEP, mix(HAZE, rgb(190, 164, 166), 0.4), 0.02 + 0.95 * k ^ 1.25)
		local sun = exp(-(within(az, City.SUN) / (9 + 15 * exp(-r / 500))) ^ 2)
		return mix(c, WARM, 0.42 * sun * clamp(r / 420, 0.25, 1))
	end
	add("brRiver", nil, function(less: boolean?)
		local m = new()
		local rings = if less then { 0, 120, 300, 600, City.EDGE } else { 0, 70, 150, 260, 390, 540, 690, 840, City.EDGE }
		local n = if less then 30 else 45
		local last = nil
		for _, r in rings do
			local id = {}
			for i = 0, n do
				local az = i * 360 / n
				id[i] = K.vert(m, at(az, r, WATER), wet(az, r))
			end
			if last then
				for i = 0, n - 1 do
					K.tri(m, last[i], id[i + 1], last[i + 1])
					K.tri(m, last[i], id[i], id[i + 1])
				end
			end
			last = id
		end
		-- the run of the water: long thin marks across the line of sight, lighter and darker than what they lie on
		for i = 1, if less then 110 else 640 do
			local r = 120 + 860 * h(i, 71) ^ 1.2
			local az = h(i, 72) * 360
			local p = at(az, r, WATER + 0.5 + 0.0012 * r)
			local w, d = (5 + 17 * h(i, 73)) * (0.5 + r / 700), (0.7 + 1.2 * h(i, 74)) * (0.7 + r / 420)
			local a = rad(az) + hs(i, 75) * 0.25
			local u, f = V(cos(a), 0, -sin(a)) * w, V(sin(a), 0, cos(a)) * d
			local c = wet(az, r)
			face(m, { p - u, p - f, p + u, p + f }, if h(i, 76) > 0.45 then mix(c, HAZE, 0.3) else dim(c, 0.8), V(0, 1, 0))
		end
		return m
	end, true)
	-- the sun on it: small bright scales in its road, closer together toward its middle
	do
		add("brGlint", WARM, function(less: boolean?)
			local m = new()
			for i = 1, if less then 110 else 270 do
				local s = i + 1000
				local r = 190 + 1030 * h(s, 81) ^ 1.2
				local wide = 3.2 + 9.5 * exp(-r / 620)
				local q = hs(s, 82)
				local az = City.SUN + q * abs(q) ^ 0.6 * wide
				local p = at(az, r, WATER + 1.2 + r * 0.002)
				local w, d = (2.6 + 8.5 * h(s, 83) ^ 2) * (0.5 + r / 600), (0.5 + 0.9 * h(s, 84)) * (0.6 + r / 380)
				local a = rad(az)
				local u, f = V(cos(a), 0, -sin(a)) * w, V(sin(a), 0, cos(a)) * d
				face(m, { p - u, p - f, p + u, p + f }, mix(WARM, rgb(255, 232, 198), h(s, 85)), V(0, 1, 0))
			end
			return m
		end, true)
	end
	-- ══ THE SAME CITY IN BLOCKS ═══ for where no mesh can be made (client/Films/Bridge/PlaceSpare). Made of the same list:
	-- { block = { { cf, size, color } .. }, Wedge = .., lit = .. }
	function City.blocks(): { [string]: { any } }
		local out: { [string]: { any } } = { block = {}, Wedge = {}, lit = {} }
		local list: { any } = {}
		record = list
		near[1](new())
		local close = #list
		town2(new(), nil, -66, 100)
		record = nil
		local function put(shape: string, cf: CFrame, size: Vector3, c: Color3)
			table.insert(out[shape], { cf, size, c })
		end
		local small = 0
		for i, q in list do
			local b = q.b
			local base = CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, -b.turn, 0)
			-- k0 .. k1 of its height, so much of its width
			local function part(k0: number, k1: number, w: number, d: number, c: Color3, x: number?)
				put("block", base * CFrame.new(x or 0, b.tall * (k0 + k1) / 2 - 2, 0), V(b.w * w, b.tall * (k1 - k0) + 4, b.d * d), c)
			end
			if i > close then
				if i % 7 < 2 then
					part(0, 0.7, 1.4, 1, q.c)
					part(0.66, 1, 0.8, 0.7, q.top)
				elseif i % 7 < 4 then
					part(0, 1, 1.5, 1, q.c)
				end
			elseif b.tall < 64 then
				small += 1
				if small % 4 == 0 then
					part(0, 1.1, 2.8, 1.4, q.c)
				end
			else
				if b.way == "steps" or b.way == "stack" then
					part(0, 0.46, 1, 1, q.c)
					part(0.44, 0.75, 0.76, 0.76, q.c)
					part(0.73, 1, 0.5, 0.5, q.top)
				elseif b.way == "needle" then
					part(0, 0.5, 0.95, 0.95, q.c)
					part(0.48, 0.84, 0.72, 0.72, q.c)
					part(0.82, 1.08, 0.22, 0.22, q.top)
				elseif b.way == "twin" then
					part(0, 1, 0.5, 0.6, q.c, -b.w * 0.5)
					part(0, 0.86, 0.5, 0.6, q.c, b.w * 0.5)
				elseif b.way == "slope" or b.way == "old" then
					part(0, 0.78, 1, 0.8, q.c)
					put("Wedge", base * CFrame.new(0, b.tall * 0.88, 0), V(b.w, b.tall * 0.2, b.d * 0.8), q.top)
				else
					part(0, 0.94, 0.95, 0.7, q.c)
					part(0.92, 1, 0.6, 0.5, q.top)
				end
				-- a few storeys where the light is on, on the side that looks at the bridge
				if i % 2 == 0 then
					local out2 = base.LookVector
					local face2 = if out2:Dot(V(b.x, 0, b.z)) < 0 then -1 else 1
					local deep = (if b.way == "slope" or b.way == "old" then 0.8 elseif b.way == "twin" then 0.6 elseif b.way == "slab" or b.way == "round" or b.way == "twist" then 0.7 else 1) * b.d / 2
					for k = 1, 2 do
						local w = b.w * (0.14 + 0.2 * h(i, k))
						put("lit", base * CFrame.new(b.w * 0.24 * hs(i, k + 2), b.tall * (0.12 + 0.3 * h(i, k + 4)), face2 * (deep + 0.6)), V(w, 2.4, 1), mix(rgb(255, 204, 136), HAZE, 0.3))
					end
				end
			end
		end
		-- the shore they stand on, and the blocks that hold the great cables
		for _, q in { { -62, 37, 620, 5 }, { 60, 100, 812, 2 } } do
			for i = 1, q[4] do
				local az = q[1] + (q[2] - q[1]) * (i - 0.5) / q[4]
				local p = at(az, (q[3] + 1000) / 2, WATER + 3)
				put("block", CFrame.lookAt(p, V(0, p.Y, 0)), V(2 * 1000 * math.tan(rad((q[2] - q[1]) / q[4] / 2)), 10, 1000 - q[3]), mix(rgb(84, 76, 76), HAZE, 0.3))
			end
		end
		local z0, stone = Plan.ROAD.far, rgb(112, 100, 96)
		for e = -1, 1, 2 do
			put("block", CFrame.new(e * 37, (WATER + 13) / 2, z0 - 14), V(12, 13 - WATER, 34), stone)
		end
		put("block", CFrame.new(0, -6, z0 - 130), V(66, 12, 232), stone)
		for i = 0, 3 do
			put("block", CFrame.new(0, (WATER - 12) / 2, z0 - 30 - i * 58), V(58, -12 - WATER, 11), dim(stone, 0.85))
		end
		-- hills far behind: two wedges back to back are one
		for i = 0, 7 do
			local az = -66 + i * 22 + 5 * hs(i, 3)
			local tall, w = 60 + 110 * h(i, 5), 260 + 120 * h(i, 6)
			local p = at(az, 1390 + 14 * (i % 3), WATER + tall / 2)
			local cf = CFrame.lookAt(p, V(0, p.Y, 0)) * CFrame.Angles(0, pi / 2, 0)
			local c = mix(rgb(96, 92, 120), HAZE, 0.84)
			put("Wedge", cf * CFrame.new(0, 0, -w / 2), V(20, tall, w), c)
			put("Wedge", cf * CFrame.new(0, 0, w / 2) * CFrame.Angles(0, pi, 0), V(20, tall, w), c)
		end
		return out
	end
	return City
end
