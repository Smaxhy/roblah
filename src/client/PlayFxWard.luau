--[[
	PLAYS THAT STAND BEFORE OTHERS, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysWard does them.
	Installed by client/PlayFxMagic4, with what that one and the others made for all of them (M).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local Kit: any = require(script.Parent:WaitForChild("PlayFxBladesKit"))
	local G: any = Kit.join(K, T)
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local NEON = Enum.Material.Neon
	local pi, sin, cos, min, max, clamp = math.pi, math.sin, math.cos, math.min, math.max, math.clamp
	local LAY = T.lay
	local round, look, tap, self_, hand = M.round, M.look, M.tap, M.self_, M.hand
	local allMended, thing, deep, pop, fly, onFoe, onFriend, rim, wheel, petal = M.allMended, M.thing, M.deep, M.pop, M.fly, M.onFoe, M.onFriend, M.rim, M.wheel, M.petal
	local GONE = F(0, -90, 0)

	local function taps(I: any, r: number, most: number)
		for i, at in I.targets do
			if i <= most then
				tap(I, at, r)
			end
		end
	end
	local function hits(I: any, r: number, most: number)
		for i, at in I.targets do
			if i == 1 then
				T.small(I, at)
			elseif i <= most then
				tap(I, at, r)
			end
		end
	end
	local function out(k: number): number
		return 1 - (1 - clamp(k, 0, 1)) ^ 3
	end
	local function side(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end

	-- ══ poise: a wall of shields ══════════════════════════════════════════════
	local poise = ON.poise
	poise.front = function(d, I)
		local P = K.lookOf(I)
		local left, w = d.left or 6.5, (d.width or 7) * 1.3
		local n = if X.low then 2 else 3
		local tall = w / n / 0.76
		local list, parts = {}, {}
		for i = 1, n do
			list[i] = G.make(I, "shield", left)
			for _, p in list[i].parts do
				table.insert(parts, p)
			end
		end
		local h = T.stand(d, "wall", parts, left + 0.4, function(s, dt, t)
			local cf = M.stance(I)
			s.dir = if s.dir then s.dir:Lerp(K.flat(cf.LookVector), min(1, dt * 9)) else K.flat(cf.LookVector)
			s.jolt = max(0, s.jolt - dt * 5)
			local at, dir = I.ground(cf.Position), s.dir.Unit
			local gone = 0
			if s.run then
				local u = clamp((t - s.run.t0) / s.run.time, 0, 1)
				at, dir = s.run.from:Lerp(s.run.to, u * u * (3 - 2 * u)) - s.run.dir * 3.6, s.run.dir
				gone = clamp((t - s.run.t0 - s.run.time - 0.25) / 0.3, 0, 1)
			end
			for i, x in list do
				-- (one after another out of the floor, and in a bow round them)
				local a = (i - (n + 1) / 2) * 0.62
				local way = T.turn(dir, a)
				local up = pop(t - 0.07 * (i - 1), 0.3)
				local seat = at + way * (4 - 0.35 * s.jolt) + UP * (tall * 0.5 * up - tall * 0.5 * (1 - min(1, up)) - gone * 2)
				G.set(x, CFrame.lookAt(seat, seat + way) * A(if s.run then -0.22 else -0.05, 0, 0), tall * max(0.2, min(1.08, up)))
				G.clear(x, if gone > 0 then gone elseif I.me then min(0.45, t * 1.5) else 0)
			end
		end)
		h.jolt, h.list = 0, list
		X.dust(P, I.ground(I.at + I.dir * 4), w * 0.5, { n = 6 })
		X.ring(P, I.ground(I.at), 5)
		taps(I, 2, 4)
		K.landSound(I, I.at, 0.5)
	end
	poise.clang = function(d, I)
		local h = T.held(d, "wall")
		local P = K.lookOf(I)
		if h then
			h.jolt = 1
		end
		local way = K.flat(I.to - I.at)
		M.hoop(P, I.at + way * 4.6, way, 2.8, 0.35, 0, 0.45)
		X.sparks(P, I.at + way * 4.6, 4, { n = 7, dir = way })
	end
	poise.hold = function(_d, I)
		local P = K.lookOf(I)
		taps(I, 2, 2)
		for i, at in I.healed do
			if i <= 3 then
				X.ring(P, I.ground(at), 2.4, { inward = true, life = 0.4 })
			end
		end
	end
	poise.march = function(d, I)
		local h = T.held(d, "wall")
		local P = K.lookOf(I)
		local time = d.time or 0.32
		if h then
			h.run = { from = I.ground(I.at), to = I.ground(I.to), dir = I.dir, t0 = h.t, time = time }
			h.untilT = os.clock() + time + 0.6
		end
		local w = (d.width or 7) * 0.6
		for j = -1, 1 do
			local s = side(I.dir) * w * j
			X.line(P, I.at + s - UP * 2, I.to + s - UP * 2, 0.3, 1.3, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		X.wave(P, I.ground(I.at) + I.dir * 2, I.dir, (I.to - I.at).Magnitude, w, { speed = 60, h = 1.6, n = 6 })
	end
	poise.crash = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		X.ring(P, g, (d.width or 7) * 0.9)
		X.dust(P, g, 5, { n = 6 })
		for i = -2, 2 do
			X.line(P, g + side(I.dir) * i * 1.4, g + T.turn(I.dir, i * 0.4) * 9 + UP * 4, 0.9, 0.1, 0.35, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		T.small(I, I.at)
		K.landSound(I, I.at, 0.9)
	end
	BODY.poise.front, BODY.poise.march = hand(1), hand(1.2)

	-- ══ street: their round ═══════════════════════════════════════════════════
	local street = ON.street
	street.round = function(d, I)
		local P = K.lookOf(I)
		local left, r = d.left or 9, I.radius
		local parts, put = rim(if X.low then 9 else 16, 0.32, P.hue, left, 0.15)
		local lamps = {}
		for i = 1, 3 do
			lamps[i] = T.made(I, V(0.7, 1.2, 0.7), F(I.at), left, "double")
			table.insert(parts, lamps[i])
		end
		local h = T.stand(d, "round", parts, left + 0.3, function(s, dt, t)
			local at = I.caster()
			s.at = if s.at then s.at:Lerp(at, min(1, dt * 12)) else at
			local open = pop(t, 0.35)
			put(I.ground(s.at) + UP * 0.1, r * open, t * 0.9)
			for i, p in lamps do
				local a = t * 1.8 + i / 3 * 2 * pi
				p.CFrame = F(I.ground(s.at) + round(a) * r * open + UP * (1.6 + 0.3 * sin(t * 3 + i))) * A(0, t * 2, 0)
			end
		end)
		h.marks = 0
		X.ring(P, I.ground(I.at), r)
		allMended(I, 0.3)
		K.sound("cast", I.at, 0.45, 1.1)
	end
	-- (what they carry until it comes round again: a small halo, or a flame)
	local function mark(d: any, I: any, friend: boolean)
		local h = T.held(d, "round")
		if not h then
			return
		end
		h.marks += 1
		local P = K.lookOf(I)
		local where = if friend then onFriend(I.to) else onFoe(I.to)
		local parts, put: any
		if friend then
			parts, put = wheel(8, 0.24, P.hue, 2.2, 0)
		else
			parts = {}
			for i = 1, 3 do
				parts[i] = T.made(I, V(0.55, 1.5, 0.55), F(I.to), 2.2, "petal")
			end
		end
		local s = T.stand(d, "mark" .. tostring(h.marks), parts, 2.2, function(_s, _dt, t)
			local at = where() + UP * (3.6 + 0.15 * sin(t * 4))
			local k = pop(t - 0.2, 0.25)
			if friend then
				put(F(at) * A(pi / 2 + 0.25 * sin(t * 2), 0, 0), 1.25 * max(0.05, k))
			else
				for i, p in parts do
					local a = t * 3 + i / 3 * 2 * pi
					p.CFrame = F(at + round(a) * 0.7 * k + UP * 0.2 * sin(t * 9 + i)) * A(0, -a, 0) * A(0.25, 0, 0)
				end
			end
		end)
		s.where = where
	end
	street.pass = function(d, I)
		local P = K.lookOf(I)
		local friend = d.of ~= 2
		local where = if friend then onFriend(I.to) else onFoe(I.to)
		fly(I, I.at + UP * 0.5, where, 0.2, { size = 1.1, bow = UP * 2.5 })
		if friend then
			allMended(I, 0.55)
		else
			tap(I, I.to, 2.6)
			X.line(P, I.at, I.to, 0.7, 0.15, 0.3, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		mark(d, I, friend)
	end
	street.glow = function(d, I)
		local h = T.held(d, "round")
		local P = K.lookOf(I)
		-- (the halo that hangs nearest to it goes)
		local best, key = 14, nil
		for k = 1, if h then h.marks else 0 do
			local s = T.held(d, "mark" .. tostring(k))
			if s and s.where then
				local off = (s.where() - I.at).Magnitude
				if off < best then
					best, key = off, "mark" .. tostring(k)
				end
			end
		end
		if key then
			T.drop(d.n, key, 0.08)
		end
		if d.of == 2 then
			tap(I, I.at, 2.8)
			X.petals(P, I.at + UP, 1.5, 4, { rise = 4 })
		else
			allMended(I, 0.6)
			M.hoop(P, I.at + UP * 2.6, UP, 2.4, 0.4, 0, 0.35)
		end
	end
	street.alone = function(_d, I)
		local P = K.lookOf(I)
		X.ring(P, I.ground(I.at), 3, { inward = true, life = 0.4 })
		X.petals(P, I.at, 1.6, 4, { rise = 4 })
	end
	street.ring = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		T.drop(d.n, "round", 0.12)
		X.ring(P, g, I.radius)
		X.ring(P, g, I.radius * 0.6, { t0 = 0.06 })
		K.pillar(g, 3, 22, I.pal.core, 0.5)
		for i = 1, K.Q(8) do
			local way = round(i / 8 * 2 * pi)
			X.line(P, g + way * 1.5 + UP * 2, g + way * I.radius + UP * 0.6, 0.8, 0.15, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * 3 })
		end
		hits(I, 2.6, 4)
		allMended(I, 0.7)
		K.landSound(I, I.at, 0.8)
	end
	BODY.street = BODY.street or {}
	BODY.street.round, BODY.street.ring = self_(1.8, 0.4), self_(3, 0.7)

	-- ══ signature: three of them, and then all ════════════════════════════════
	ON.signature = {
		three = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (three arcs of light turn round them: one goes out with each shape)
			local parts, puts = {}, {}
			for i = 1, 3 do
				local list, put = wheel(5, 0.5, if i <= (d.k or 0) then P.hue else P.hot, d.left or 3.5, 0.1)
				for _, p in list do
					table.insert(parts, p)
				end
				puts[i] = put
			end
			local h = T.stand(d, "arcs", parts, d.left or 3.5, function(s, _dt, t)
				local at = I.caster()
				for i, put in puts do
					if s.gone >= i then
						put(GONE, 0.1)
					else
						put(F(at + UP * (0.6 * i - 1)) * A(0, t * (1.6 + 0.5 * i) + i * 2, 0) * A(pi / 2 - 0.5 - 0.2 * i, 0, 0), (3.2 + 0.9 * i) * pop(t, 0.4))
					end
				end
			end)
			h.gone = 0
			X.ring(P, g, I.radius * 0.5)
			X.ring(P, g, I.radius * 0.5, { inward = true, life = 0.5 })
			K.pillar(g, 4, 40, I.pal.core, 0.6)
			taps(I, 2.8, 4)
		end,
		-- (one steps out of them, runs at a foe and strikes)
		shape = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "arcs")
			local k = d.k or 1
			if h then
				h.gone = k
			end
			local s = G.figure(I, 1.1)
			local arm = G.make(I, G.ownOf(T.model(d), "sword"), 1.1)
			local from, to = I.at, I.to
			local way = K.flat(to - from)
			local stop = to - way * 3
			local me = I.caster()
			T.stand(d, "shape" .. tostring(k), G.parts(s, arm), 0.85, function(_h, _dt, t)
				local u, v = out(t / 0.16), out((t - 0.1) / 0.2)
				local at = me:Lerp(from, u):Lerp(stop, v)
				local swing = 2.3 - 3.1 * out((t - 0.16) / 0.2)
				G.pose(s, at + UP * 0.4 * sin(v * pi), way, { lean = 0.15 + 0.35 * v, arm = 1.6, both = true, step = 0.8 * v })
				local tip = (way * cos(swing) + UP * sin(swing)).Unit
				local right = tip:Cross((-way * sin(swing) + UP * cos(swing)).Unit * -1)
				G.set(arm, CFrame.fromMatrix(at + way * 1.3 + UP * 0.7, right, tip), 6.5)
				local gone = clamp((t - 0.5) / 0.3, 0, 1)
				G.clear(s, 0.12 + 0.88 * gone)
				G.clear(arm, gone)
			end)
			for j = -1, 1 do
				X.line(P, from + UP * j, to + UP * j * 0.6, 0.15, 1.1, 0.35, { t0 = 0.1, grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			X.later(0.24, function()
				K.crescent(CFrame.lookAt(to - way, to) * A(0, 0, 0.9 - 0.9 * k), 6, I.pal.glow, 0.35, 10, 0.9)
				X.ring(P, I.ground(to), 8)
				hits(I, 3, 4)
				K.landSound(I, to, 0.7)
			end)
		end,
		gather = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.4
			X.ring(P, I.ground(I.at), I.radius, { inward = true, life = time })
			for i = 1, K.Q(12) do
				local way = round(i * 2.4)
				X.line(P, I.at + way * I.radius * 0.8 + UP * (i % 4) * 2, I.at + UP, 0.15, 1.1, time, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
		end,
		all = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (a star with as many points as skills were in it)
			local n = 5 + (d.k or 0)
			for i = 1, n do
				local way = round(i / n * 2 * pi)
				X.wave(P, g + way * 3, way, I.radius * 0.9, 3, { speed = 90, h = 3, n = 6 })
				X.line(P, g + way * 2 + UP * 2, g + way * I.radius + UP, 2.2, 0.3, 0.6, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			K.pillar(g, 7, 70, I.pal.glow, 0.9)
			T.land(I, I.at, I.radius, 1.2 + 0.15 * (d.k or 0))
		end,
	}
	BODY.signature = { three = self_(3, 0.8), all = self_(5, 1.4) }
	BEAT["signature.three"] = function(I, _d, R, _W, left)
		HOW.stand(I, HOW.feet(I, I.at), R * 0.6, min(left or 2.5, 2.4), { self = true, follow = true })
	end
	BEAT["signature.all"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { self = true, sky = true })
	end

	-- ══ dome: rain, feathers, a parasol ═══════════════════════════════════════
	local dome = ON.dome
	-- (drops that run down the inside of a great glass, rain within, and the ring where they reach the floor)
	dome.rain = function(d, I)
		local P = K.lookOf(I)
		local left, R = d.left or 10.8, I.radius
		local g = I.ground(I.at)
		local n, m = if X.low then 14 else 34, if X.low then 5 else 12
		local parts, runs, falls = {}, {}, {}
		for i = 1, n do
			runs[i] = T.bar(V(0, -60, 0), V(0, -60, 1), 0.5 + R * 0.008, if i % 3 == 0 then P.hot else P.hue, left, NEON, 0.12)
			table.insert(parts, runs[i])
		end
		for i = 1, m do
			falls[i] = T.bar(V(0, -60, 0), V(0, -60, 1), 0.2, P.hue, left, NEON, 0.3)
			table.insert(parts, falls[i])
		end
		local edge, putEdge = rim(if X.low then 10 else 20, 0.4, P.hue, left, 0.1)
		for _, p in edge do
			table.insert(parts, p)
		end
		local high = R * 0.72
		local function onDome(a: number, k: number): Vector3
			local th = 0.12 + k * (pi / 2 - 0.12)
			return g + round(a) * R * sin(th) + UP * (high * cos(th) + 0.1)
		end
		local h = T.stand(d, "rain", parts, left, function(s, dt, t)
			s.spin += dt * (if s.turn then 5 else 0.12)
			local open = out(t / 0.7)
			local shut = if s.turn then clamp((t - s.turn) / 0.45, 0, 1) else 0
			for i, p in runs do
				local a = i / n * 2 * pi * 2.618 + s.spin
				local k = (t * 0.5 + i * 0.382) % 1
				k = k * k * 0.6 + k * 0.4
				local a0, a1 = onDome(a, k * open), onDome(a + (if s.turn then 0.2 else 0.02), min(1, k + 0.2) * open)
				if shut > 0 then
					a0, a1 = a0:Lerp(g + round(a) * 4 + UP * 3, shut), a1:Lerp(g + round(a + 0.6) * 4 + UP * 3, shut)
				end
				T.layBar(p, a0, a1)
			end
			for i, p in falls do
				local a, r = i * 2.4, R * (0.15 + 0.7 * ((i * 0.618) % 1))
				local top = high * 0.85 * (1 - (r / R) ^ 2) ^ 0.5
				local y = top * (1 - (t * 1.7 + i * 0.27) % 1)
				local at = g + round(a) * r * (1 - shut) + UP * y
				if t < 0.4 or shut >= 1 then
					p.CFrame = GONE
				else
					T.layBar(p, at + UP * 2.4, at)
				end
			end
			putEdge(g + UP * 0.12, R * open * (1 - shut * 0.8), t * 0.2 + s.spin)
		end)
		h.spin = 0
		X.ring(P, g, R)
		taps(I, 2.6, 4)
		K.landSound(I, I.at, 0.6)
	end
	dome.fall = function(_d, I)
		local P = K.lookOf(I)
		for i, at in I.targets do
			if i <= 4 then
				X.ring(P, I.ground(at), 2.6, { life = 0.45 })
				tap(I, at, 1.8)
			end
		end
		for i, at in I.healed do
			if i <= 3 then
				X.ring(P, I.ground(at), 2, { life = 0.5 })
			end
		end
	end
	dome.turn = function(d, I)
		local h = T.held(d, "rain")
		if h then
			h.turn = h.t
			h.untilT = os.clock() + (d.time or 0.45) + 0.1
		end
		X.ring(K.lookOf(I), I.ground(I.at), I.radius, { inward = true, life = d.time or 0.45 })
	end
	dome.wave = function(_d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local big = I.slot == "G"
		-- (all the rain at once: water stands up round you and runs out to the edge)
		M.crown(I, g, I.radius * 0.6, if big then 15 else 7, K.Q(if big then 12 else 8), "double")
		X.later(0.08, function()
			M.crown(I, g, I.radius * 1.05, if big then 12 else 5.5, K.Q(if big then 20 else 14), "double")
		end)
		for j = 0, 2 do
			X.ring(P, g + UP * (0.2 + j * 0.5), I.radius * (1 - 0.22 * j), { t0 = 0.07 * j })
		end
		X.air("drop", g + UP * 3, I.radius * 0.8, K.Q(22), I.pal.glow)
		T.land(I, I.at, I.radius, if big then 1.3 else 0.3)
	end
	BODY.dome.rain, BODY.dome.turn = self_(2.4, 0.6), hand(1.4)

	-- a feather: a long leaf with a quill of light down its middle. put(cf, k): its foot at cf, its tip up
	local function feather(I: any, life: number, long: number): ({ BasePart }, (CFrame, number) -> ())
		local vane = deep(I, V(long * 0.27, long, long * 0.07), F(I.at), life, "petal", 0.35)
		local quill = T.bar(V(0, -60, 0), V(0, -60, 1), long * 0.05, I.pal.glow, life, NEON, 0)
		return { vane, quill }, function(cf: CFrame, k: number)
			local s = max(0.05, k)
			vane.Size = V(long * 0.27, long, long * 0.07) * s
			vane.CFrame = cf * F(0, long * 0.5 * s, 0)
			T.layBar(quill, (cf * F(0, -long * 0.12 * s, 0)).Position, (cf * F(0, long * 0.8 * s, 0)).Position)
		end
	end
	M.feather = feather
	dome.fan = function(d, I)
		local P = K.lookOf(I)
		local left, R = d.left or 9.5, I.radius
		local n = d.k or 12
		local ring = min(R * 0.55, 10)
		local list, parts = {}, {}
		for i = 1, n do
			local two, put = feather(I, left, 7.5)
			list[i] = { put = put, parts = two }
			for _, p in two do
				table.insert(parts, p)
			end
		end
		local h = T.stand(d, "fan", parts, left, function(s, dt, t)
			s.spin += dt * 0.55
			local at = I.caster()
			s.at = if s.at then s.at:Lerp(at, min(1, dt * 6)) else at
			local g = I.ground(s.at)
			for i, x in list do
				if not x.away then
					local a = i / n * 2 * pi + s.spin
					local up = pop(t - 0.03 * i, 0.4)
					local foot = g + round(a) * ring * (0.4 + 0.6 * min(1, up)) + UP * (1.4 + 0.5 * sin(t * 1.7 + i))
					-- (it leans out, its flat side to the middle)
					x.cf = look(foot, round(a)) * A(-0.42 - 0.12 * sin(t * 1.3 + i * 0.8), 0, 0)
					x.put(x.cf, up)
				else
					local u = clamp((t - x.t0) / x.time, 0, 1)
					local p = x.from:Lerp(x.to, u) + UP * 3 * sin(u * pi)
					if u >= 1 then
						x.put(GONE, 0.05)
					else
						x.put(look(p, (x.to - x.from).Unit) * LAY * A(0, t * 14, 0), 0.8)
					end
				end
			end
		end)
		h.spin, h.list = 0, list
		X.ring(P, I.ground(I.at), R)
		X.petals(P, I.at + UP * 2, 4, 9, { rise = 7 })
		taps(I, 2.4, 4)
		allMended(I, 0.6)
		K.landSound(I, I.at, 0.5)
	end
	-- (the feather that stands nearest to where it has to go)
	local function loose(h: any, to: Vector3, time: number): boolean
		local best, x = math.huge, nil
		for _, f in h.list do
			if not f.away and f.cf then
				local off = (f.cf.Position - to).Magnitude
				if off < best then
					best, x = off, f
				end
			end
		end
		if x then
			x.away, x.t0, x.time, x.from, x.to = true, h.t, time, x.cf.Position + UP * 2, to
		end
		return x ~= nil
	end
	dome.feather = function(d, I)
		local h = T.held(d, "fan")
		local time = d.time or 0.25
		if not (h and loose(h, I.to, time)) then
			fly(I, I.at + UP * 3, function()
				return I.to
			end, time, { size = 1.6, gem = "petal" })
		end
		X.later(time, function()
			tap(I, I.to, 2.6)
		end)
	end
	dome.fly = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local h = T.held(d, "fan")
		if h then
			local n = #h.list
			for i = 1, n do
				loose(h, g + round(i / n * 2 * pi + 0.2) * I.radius + UP * 1.5, 0.42)
			end
			h.untilT = os.clock() + 0.55
		end
		for i = 1, K.Q(10) do
			local way = round(i / 10 * 2 * pi)
			K.crescent(CFrame.lookAt(g + way * 5 + UP * 2.5, g + way * 20 + UP * 2.5) * A(0, 0, pi / 2), 5, I.pal.glow, 0.4, 7, 0.8)
		end
		X.ring(P, g, I.radius)
		X.petals(P, g + UP * 3, I.radius * 0.4, 10, { rise = 8 })
		allMended(I, 0.7)
		T.land(I, I.at, I.radius, 1 + 0.03 * (d.k or 0))
	end
	BODY.dome.fan, BODY.dome.fly = self_(2.6, 0.7), self_(4, 1.1)

	-- (a parasol as big as a house: ten leaves on ribs of light, a pole, a tip)
	-- (one of its eight panels: from the top, 4 long, as wide at its end as an eighth of the round. Built as the
	-- things of the kit are: a wide leaf made any other way is drawn as light, and eight of them are a white blur)
	function Kit.SHAPES.panel()
		local w = 1.42
		return {
			{ "wedge", V(0.05, 4, w), CFrame.lookAt(V(0, 2, w / 2), V(0, 2, w / 2 + 1), V(0, -1, 0)), 1 },
			{ "wedge", V(0.05, 4, w), CFrame.lookAt(V(0, 2, -w / 2), V(0, 2, -w / 2 - 1), V(0, -1, 0)), 1 },
		}
	end
	dome.open = function(d, I)
		local P = K.lookOf(I)
		local left, R = d.left or 9.7, I.radius
		local wide, high = min(R * 0.8, 17), 13
		local n = 8
		local parts, leaves, ribs, lights = {}, {}, {}, {}
		local long = wide * 1.06
		for i = 1, n do
			-- (cloth, one panel in the colour and one pale)
			local c = if i % 2 == 0 then P.hue:Lerp(P.deep, 0.2) else P.hot:Lerp(P.hue, 0.2)
			leaves[i] = G.make(I, "panel", left, { skin = { c, c, c, c, "Fabric" } })
			if I.me then
				G.clear(leaves[i], 0.35) -- (whoever holds it sees through it)
			end
			ribs[i] = T.bar(V(0, -60, 0), V(0, -60, 1), 0.3, I.pal.glow, left, NEON, 0)
			for _, p in leaves[i].parts do
				table.insert(parts, p)
			end
			table.insert(parts, ribs[i])
		end
		for i = 1, 6 do
			lights[i] = T.solid({ Name = "Light", Shape = Enum.PartType.Ball, Size = V(1.1, 1.1, 1.1), CFrame = GONE, Color = I.pal.glow, Material = NEON, Pal = I.pal }, left)
			table.insert(parts, lights[i])
		end
		local pole = T.solid({ Name = "Pole", Shape = Enum.PartType.Cylinder, Size = V(high, 0.5, 0.5), CFrame = F(I.at), Color = P.deep, Material = Enum.Material.Wood }, left)
		local tip = T.made(I, V(1.2, 3, 1.2), F(I.at), left, "double")
		table.insert(parts, pole)
		table.insert(parts, tip)
		local h = T.stand(d, "parasol", parts, left, function(s, dt, t)
			s.rate += ((if s.spun then 16 else 0.5) - s.rate) * min(1, dt * 7)
			s.turned += dt * s.rate
			s.jolt = max(0, s.jolt - dt * 4)
			local at = I.caster()
			s.at = if s.at then s.at:Lerp(at, min(1, dt * 7)) else at
			-- (held in one hand: the pole is at their side)
			local g = I.ground(s.at) + side(K.flat(M.stance(I).LookVector)) * 1.7
			local up = out(t / 0.3)
			local open = pop(t - 0.22, 0.4)
			local top = g + UP * (high * up + 0.6 * s.jolt * -1)
			pole.CFrame = F(g + UP * high * 0.5 * up) * A(0, 0, pi / 2)
			tip.CFrame = F(top + UP * 1.4)
			s.top = top
			for i = 1, n do
				local a = i / n * 2 * pi + s.turned
				-- (shut it hangs along the pole; open it runs out and down, like a roof)
				local flat_, down = 0.12 + 0.88 * min(1.05, open), -1 + 0.6 * min(1.05, open) - 0.1 * s.jolt
				local way = (round(a) * flat_ + UP * down).Unit
				G.set(leaves[i], look(top + UP * 0.1, way) * LAY * A(0, pi / 2, 0), long)
				local b = a + pi / n
				local way2 = (round(b) * flat_ + UP * down).Unit
				T.layBar(ribs[i], top, top + way2 * long * 0.97)
			end
			for i, p in lights do
				if i <= s.k then
					local a = i / 6 * 2 * pi + s.turned
					p.CFrame = F(top + (round(a) - UP * 0.4).Unit * long * 0.62 + UP * 1)
				end
			end
		end)
		h.rate, h.turned, h.jolt, h.k = 0.5, 0, 0, 0
		local g = I.ground(I.at)
		X.ring(P, g, R)
		X.petals(P, I.at + UP * 6, wide * 0.6, 10, { rise = 3 })
		taps(I, 2.4, 4)
		allMended(I, 0.6)
		K.landSound(I, I.at, 0.5)
	end
	dome.catch = function(d, I)
		local h = T.held(d, "parasol")
		if h then
			h.jolt = 1
			local k = d.k or 1
			-- (down out of the sky onto it, and there it stays)
			local top = h.top or I.at + UP * 13
			fly(I, top + UP * 14 + round(k * 1.7) * 7, function()
				return (h.top or top) + round(k * 1.05 + (h.turned or 0)) * 6
			end, 0.25, { size = 1.5, gem = "double", ease = true, done = function()
				h.k = max(h.k, k)
			end })
			X.ring(K.lookOf(I), top, 7, { t0 = 0.22, life = 0.4 })
		end
	end
	dome.spin = function(d, I)
		local h = T.held(d, "parasol")
		local P = K.lookOf(I)
		if h then
			h.spun = true
		end
		local g = I.ground(I.at)
		X.ring(P, g, I.radius, { inward = true, life = d.time or 0.4 })
		for i = 1, 5 do
			local a = i * 1.257
			X.line(P, g + round(a) * 9 + UP * 9, g + round(a + 1) * 11 + UP * 9.5, 0.2, 1, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = round(a + 0.5) * 3 })
		end
	end
	dome.scatter = function(d, I)
		local P = K.lookOf(I)
		local h = T.held(d, "parasol")
		local g = I.ground(I.at)
		local k = d.k or 0
		if h then
			h.k = 0
			for _, p in h.parts do
				K.tween(p, 0.3, { Transparency = 1 }, nil, nil, 0.5)
			end
			h.untilT = os.clock() + 0.85
		end
		-- (what it caught, off its edge in curves)
		for i = 1, K.Q(8 + k) do
			local a = i / (8 + k) * 2 * pi
			local from, to = g + round(a) * 12 + UP * 10, g + round(a + 0.7) * I.radius + UP * 0.6
			X.line(P, from, to, 1.5, 0.25, 0.55, { t0 = 0.02 * (i % 3), grow = true, fold = true, color = P.hue, color1 = P.hot, bend = round(a) * 6 })
		end
		X.ring(P, g, I.radius)
		allMended(I, 0.7)
		T.land(I, I.at, I.radius, 1 + 0.06 * k)
	end
	BODY.dome.open, BODY.dome.spin = hand(1.6), hand(1.8)
	BEAT["dome.rain"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.patch(I, HOW.feet(I, I.at), R, 3)
		end
	end
	for _, ev in { "wave", "fly", "scatter" } do
		BEAT["dome." .. ev] = function(I: any, _d: any, R: number)
			if I.slot == "G" then
				HOW.burst(I, HOW.feet(I, I.at), R, { self = true, sky = ev == "wave" })
			end
		end
	end

	-- ══ chalice: dew over them, a cup in their hand ═══════════════════════════
	local chalice = ON.chalice
	-- (a drop: round below, pointed above)
	local function drop(I: any, life: number): ({ BasePart }, (Vector3, number) -> ())
		local ball = T.solid({ Name = "Light", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = GONE, Color = I.pal.core, Material = NEON, Pal = I.pal, Transparency = 0.1 }, life)
		local tail = T.made(I, V(0.6, 1, 0.6), GONE, life, "fang")
		return { ball, tail }, function(at: Vector3, s: number)
			ball.Size = V(1, 1, 1) * max(0.05, s)
			ball.CFrame = F(at)
			tail.Size = V(0.62, 1.1, 0.62) * max(0.05, s)
			tail.CFrame = F(at + UP * 0.52 * s)
		end
	end
	chalice.dew = function(d, I)
		local P = K.lookOf(I)
		local left, n = d.left or 8.5, d.of or 6
		local parts, list = {}, {}
		for i = 1, n do
			local two, put = drop(I, left)
			list[i] = { put = put, k = 0 }
			for _, p in two do
				table.insert(parts, p)
			end
		end
		local h = T.stand(d, "dew", parts, left, function(s, dt, t)
			local at = I.caster() + UP * 4.4
			for i, x in list do
				local want = if i <= s.k then 1 else 0
				x.k += (want - x.k) * min(1, dt * 7)
				if x.k < 0.03 then
					x.put(V(0, -90, 0), 0.05)
				else
					local a = i / n * 2 * pi + t * 0.8
					x.put(at + round(a) * 2.3 + UP * 0.35 * sin(t * 2.2 + i * 1.3), 0.95 * x.k)
				end
			end
		end)
		h.k = d.k or 1
		X.ring(P, I.ground(I.at), 5, { inward = true, life = 0.5 })
		X.petals(P, I.at + UP, 2, 5, { rise = 5 })
		K.sound("cast", I.at, 0.45, 1.3)
	end
	chalice.drop = function(d, I)
		local h = T.held(d, "dew")
		if h then
			h.k = d.k or h.k
		end
		local a = I.at + round((d.k or 1) * 2.4) * 5 + UP * 7
		fly(I, a, function()
			return I.caster() + UP * 4.4
		end, 0.35, { size = 0.9, gem = "double", ease = true })
	end
	chalice.spill = function(d, I)
		local h = T.held(d, "dew")
		local P = K.lookOf(I)
		if h then
			h.k = d.k or 0
		end
		local way = K.flat(I.to - I.at)
		fly(I, I.at + UP * 4, function()
			return I.at + way * 2.6
		end, 0.12, { size = 1.2, gem = "double" })
		M.hoop(P, I.at + way * 2.4, way, 2.6, 0.35, 0.05, 0.4)
		X.sparks(P, I.at + way * 2.4, 3.4, { n = 7, dir = way })
	end
	chalice.shower = function(d, I)
		T.drop(d.n, "dew", 0.12)
		local n = d.k or 1
		for i = 1, n do
			local a = i / n * 2 * pi
			local to = I.ground(I.at) + round(a) * I.radius * 0.5 + UP * 11
			fly(I, I.at + UP * 4.4, function()
				return to
			end, (d.time or 0.3) * 0.9, { size = 1.3, gem = "double" })
		end
	end
	chalice.wash = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local R, k = I.radius, d.k or 1
		-- (rain for a moment, over all of them)
		for i = 1, K.Q(8 + 2 * k) do
			local at = g + round(i * 2.4) * R * (0.15 + 0.8 * ((i * 0.618) % 1))
			X.line(P, at + UP * 13, at + UP * 0.3, 0.18, 0.7, 0.32, { t0 = 0.02 * (i % 6), grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		X.ring(P, g, R)
		X.ring(P, g, R * 0.6, { t0 = 0.08 })
		for i = 1, K.Q(6) do
			local way = round(i / 6 * 2 * pi)
			X.wave(P, g + way * 2, way, R * 0.85, 3, { speed = 46, h = 1.8, n = 5 })
		end
		hits(I, 2.4, 4)
		allMended(I, 0.3 + 0.05 * k)
		K.landSound(I, I.at, 0.4 + 0.06 * k)
	end
	-- a goblet of light: six leaves, a stem, a foot, and what is in it. put(cf, size, how full)
	-- (turned, as a cup is: foot, stem, bowl and rim. 2.7 high, its middle at the origin)
	function Kit.SHAPES.goblet()
		local up = A(0, 0, pi / 2)
		return {
			{ "tube", V(0.18, 1.3, 1.3), F(0, -1.5, 0) * up, 2 },
			{ "tube", V(1.1, 0.36, 0.36), F(0, -0.95, 0) * up, 4 },
			{ "tube", V(0.5, 1.1, 1.1), F(0, -0.25, 0) * up, 1 },
			{ "tube", V(1, 1.66, 1.66), F(0, 0.45, 0) * up, 1 },
			{ "tube", V(0.22, 1.88, 1.88), F(0, 1.02, 0) * up, 4 },
			{ "glow", V(0, 0.05, -0.87), V(0, 0.85, -0.87), 0.12 },
			{ "glow", V(0, 0.05, 0.87), V(0, 0.85, 0.87), 0.12 },
		}
	end
	local function goblet(I: any, life: number): ({ BasePart }, (CFrame, number, number) -> ())
		local cup = G.make(I, "goblet", life)
		local parts = table.clone(cup.parts)
		local wine = T.solid({ Name = "Light", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = GONE, Color = I.pal.glow, Material = NEON, Pal = I.pal, Transparency = 0.05 }, life)
		table.insert(parts, wine)
		return parts, function(cf: CFrame, s: number, full: number)
			G.set(cup, cf, 4 * max(0.02, s))
			local r = (0.7 + 0.95 * full) * s
			wine.Size = V(r, r, r)
			wine.CFrame = cf * F(0, (0.5 + 0.8 * full) * s, 0)
			wine.Transparency = if full <= 0.02 then 1 else 0.05
		end
	end
	M.goblet = goblet
	chalice.bonk = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.to)
		-- (a cup as big as a barrel, upside down, on their heads: and off it hops)
		local big, putBig = goblet(I, 1)
		T.stand(d, "big", big, 0.75, function(_s, _dt, t)
			local u = clamp(t / 0.07, 0, 1)
			local hop = max(0, t - 0.09)
			local at = g + UP * (6.4 + 9 * (1 - u) + 17 * hop - 32 * hop * hop) + side(I.dir) * hop * 9
			putBig(F(at) * A(0, 0, pi + hop * 7), 2.5 * (1 - clamp((t - 0.45) / 0.28, 0, 0.98)), 0)
		end)
		X.later(0.07, function()
			X.ring(P, g, I.radius)
			for i = 1, 7 do
				local way = round(i / 7 * 2 * pi)
				X.line(P, g + way * 1.2 + UP * 5, g + way * 5 + UP * 7.4, 0.7, 0.1, 0.3, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			hits(I, 2.8, 4)
			K.landSound(I, I.to, 0.7)
		end)
		-- (and one by their shoulder, that their blows fill)
		local small_, putSmall = goblet(I, d.left or 7)
		local h = T.stand(d, "cup2", small_, d.left or 7, function(s, dt, t)
			s.show += (s.k - s.show) * min(1, dt * 7)
			s.jolt = max(0, s.jolt - dt * 4)
			local cf = M.stance(I) * F(-2.3, 1.7 + 0.15 * sin(t * 2.4), 0.2)
			local over = if s.tip then clamp((t - s.tip) / 0.2, 0, 1) else 0
			putSmall(cf * A(-over * 1.9, 0, 0) * A(0, t * 0.6, 0), pop(t - 0.1, 0.3) * (0.85 + 0.12 * s.jolt), s.show / (d.of or 4) * (1 - over))
		end)
		h.k, h.show, h.jolt = 0, 0, 0
	end
	chalice.fill = (function(before: any)
		return function(d: any, I: any)
			local h = T.held(d, "cup2")
			if not h then
				before(d, I)
				return
			end
			h.k, h.jolt = d.k or h.k + 1, 1
			fly(I, I.at + I.dir * 4 + UP, function()
				return (M.stance(I) * F(-2.3, 3, 0.2)).Position
			end, 0.2, { size = 0.9, gem = "double", bow = UP * 2.5 })
		end
	end)(chalice.fill)
	chalice.drink = function(d, I)
		local h = T.held(d, "cup2")
		local P = K.lookOf(I)
		if h then
			h.tip = h.t
			h.untilT = os.clock() + 0.6
		end
		local k = d.k or 1
		M.coil(I, I.caster, 0.7, K.Q(8), 1.8)
		X.ring(P, I.ground(I.at), 3 + k, { life = 0.45 })
		X.petals(P, I.at, 1.8, 4 + k, { rise = 7 })
		taps(I, 2.2, 3)
		allMended(I, 0.5 + 0.1 * k)
	end
	chalice.pour = (function(before: any)
		return function(d: any, I: any)
			local h = T.held(d, "cup2")
			if not h then
				before(d, I)
				return
			end
			h.tip = h.t
			h.untilT = os.clock() + 0.6
			local P = K.lookOf(I)
			local from = (M.stance(I) * F(-2.3, 3, 0.2)).Position
			-- (one long arc of it, there where they aim)
			for j = 1, 3 do
				X.line(P, from, I.to + side(I.dir) * (j - 2) * 1.6, 0.7, 1.7, d.time or 0.28, { grow = true, linger = true, color = P.hue, color1 = P.hot, bend = UP * (8 + j) })
			end
		end
	end)(chalice.pour)
	chalice.splash = (function(before: any)
		return function(d: any, I: any)
			if d.form ~= "cup" then
				if before then
					before(d, I)
				end
				return
			end
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			X.ring(P, g, I.radius)
			M.burst(I, g, I.radius * 0.55, 3 + 0.6 * (d.k or 1), K.Q(8))
			X.petals(P, g + UP * 2, 2.5, 7, { rise = 5 })
			hits(I, 2.6, 4)
			allMended(I, 0.5 + 0.1 * (d.k or 1))
			K.landSound(I, I.at, 0.6)
		end
	end)(chalice.splash)
	BODY.chalice = BODY.chalice or {}
	BODY.chalice.dew, BODY.chalice.wash, BODY.chalice.bonk = self_(2, 0.5), self_(3, 0.7), hand(0.8)

	-- ══ mercy: a flash off a mirror ═══════════════════════════════════════════
	-- a round mirror: a rim of light and its shining face. put(cf, r): it looks along -Z
	local function mirror(I: any, life: number): ({ BasePart }, (CFrame, number) -> ())
		local P = K.lookOf(I)
		local parts, put = wheel(if X.low then 8 else 12, 0.34, P.hue, life, 0)
		local face = T.solid({ Name = "Light", Shape = Enum.PartType.Cylinder, Size = V(0.14, 1, 1), CFrame = GONE, Color = P.hot, Material = NEON, Pal = I.pal, Transparency = 0.45 }, life)
		local star = T.made(I, V(0.5, 2.2, 0.2), GONE, life, "double")
		table.insert(parts, face)
		table.insert(parts, star)
		return parts, function(cf: CFrame, r: number)
			put(cf, r)
			face.Size = V(0.14, r * 1.86, r * 1.86)
			face.CFrame = cf * A(0, pi / 2, 0)
			star.Size = V(0.18, 0.9, 0.12) * r
			star.CFrame = cf * F(-0.32 * r, 0.34 * r, -0.12) * A(0, 0, 0.6)
		end
	end
	local mercy = ON.mercy
	mercy.flash = function(d, I)
		local P = K.lookOf(I)
		local way = K.flat(I.to - I.at)
		local parts, put = mirror(I, 0.8)
		T.stand(d, "glass", parts, 0.55, function(_s, _dt, t)
			local at = I.caster() + way * 2.4 + UP * 0.6
			put(CFrame.lookAt(at, at + way) * A(0.1, 0, 0), 1.9 * pop(t, 0.12) * (1 - clamp((t - 0.35) / 0.2, 0, 0.98)))
		end)
		local from = I.at + way * 2.6 + UP * 0.6
		for j = -2, 2 do
			X.line(P, from, I.to + side(way) * j * I.radius * 0.35 + UP * (1 - math.abs(j)) * 1.4, 0.4, 2, 0.32, { grow = true, linger = true, color = P.hue, color1 = P.hot })
		end
		X.ring(P, I.ground(I.to), I.radius)
		hits(I, 2.8, 4)
		-- (and what is in their eyes for a while: little mirrors, round and round)
		local left = d.left or 5
		for i, at in I.targets do
			if i <= 3 then
				local where = onFoe(at)
				local shards = {}
				for j = 1, 3 do
					shards[j] = T.made(I, V(0.7, 1, 0.16), F(at), left, "double")
				end
				T.stand(d, "eyes" .. tostring(i), shards, left, function(_s, _dt, t)
					local top = where() + UP * 3.4
					for j, p in shards do
						local a = t * 3.4 + j / 3 * 2 * pi
						p.CFrame = look(top + round(a) * 1.35, round(a)) * A(0, 0, 0.3 * sin(t * 5 + j))
					end
				end)
			end
		end
		K.landSound(I, I.to, 0.6)
	end
	mercy.mirror = function(d, I)
		local P = K.lookOf(I)
		local way = K.flat(I.to - I.at)
		for i = 1, 3 do
			T.drop(d.n, "eyes" .. tostring(i), 0.2)
		end
		local parts, put = mirror(I, 1)
		T.stand(d, "wall", parts, 0.8, function(_s, _dt, t)
			local at = I.caster() + way * 2.8 + UP * 0.4
			put(CFrame.lookAt(at, at + way), 3.1 * pop(t, 0.14) * (1 - clamp((t - 0.55) / 0.25, 0, 0.98)))
		end)
		X.later(0.1, function()
			local from = I.at + way * 3 + UP * 0.4
			for j = 1, 3 do
				X.line(P, from, I.to + UP * (j - 2), 1.2, 0.4, 0.3, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			hits(I, 2.8, 1)
			allMended(I, 0.9)
			K.landSound(I, I.to, 0.6)
		end)
	end
	BODY.mercy = BODY.mercy or {}
	BODY.mercy.flash, BODY.mercy.mirror = hand(1), self_(2.6, 0.6)
end
