--[[
	PLAYS OF SONG, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysSongs does them. Installed by
	client/PlayFxMagic4, with what that one and the others made for all of them (M).

	A song is seen as notes: round heads with a stem and a flag, that fly, hop and hang in the air. Who
	sleeps has a moon and z's over them; what is about to shatter has glass round it; a walk leaves the keys
	of a glockenspiel; the ultimate is one great golden bell.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE = Color3.new(1, 1, 1)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd, floor = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random, math.floor
	local round, look, stood, tap, self_, hand = M.round, M.look, M.stood, M.tap, M.self_, M.hand
	local mended, allMended, rim, thing, pop, deep, petal = M.mended, M.allMended, M.rim, M.thing, M.pop, M.deep, M.petal

	-- ══ what these share ══════════════════════════════════════════════════════
	-- a note: a round head, a stem, a flag; twin: two of them under one beam. put(cf, how big)
	local function note(I: any, life: number, twin: boolean?, color: Color3?): ({ BasePart }, (CFrame, number) -> ())
		local P = K.lookOf(I)
		local c = color or P.hue
		local list: { any } = {}
		local function add(p: BasePart)
			table.insert(list, { p, p.CFrame })
		end
		local function head(x: number, y: number)
			add(T.solid({ Name = "Note", Shape = Enum.PartType.Ball, Size = V(1.15, 1.15, 1.15), CFrame = F(x, y, 0), Color = c, Material = NEON, Pal = { core = c, glow = P.hot, dark = P.deep } }, life))
		end
		head(0, 0)
		add(T.bar(V(0.48, 0.1, 0), V(0.48, 2.9, 0), 0.2, c, life, NEON))
		if twin then
			head(2.1, 0.3)
			add(T.bar(V(2.58, 0.4, 0), V(2.58, 3.2, 0), 0.2, c, life, NEON))
			add(T.bar(V(0.4, 2.8, 0), V(2.66, 3.1, 0), 0.38, c, life, NEON))
		else
			local p = T.made(I, V(0.7, 1.9, 0.3), F(1, 2.2, 0) * A(0, 0, 0.75), life, "petal")
			p.Color = c
			add(p)
		end
		return thing(list)
	end
	M.note = note
	-- it flies from one place to another (toFn: it may move) in a bow, turning
	local serial = 0
	local function flyNote(d: any, I: any, from: Vector3, toFn: () -> Vector3, time: number, o: any?)
		local w = o or {}
		local parts, put = note(I, time + 0.3, w.twin, w.color)
		serial += 1
		local there, bow = false, w.bow or UP * 3
		T.stand(d, "fly" .. serial, parts, time + 0.1, function(_s, _dt, t)
			local q = min(1, t / time)
			local to = toFn()
			local at = from:Lerp(to, if w.ease then q * q else q) + bow * sin(q * pi)
			put(F(at) * A(0, (w.face or 0.4) + t * (w.spin or 2), 0.2 * sin(t * 10)), (w.k or 1) * min(1, 0.35 + t * 6))
			if q >= 1 and not there then
				there = true
				if w.done then
					w.done(to)
				end
			end
		end)
	end
	M.flyNote = flyNote
	-- a ring that stands upright, looking along cf. put(cf, r)
	local function wheel(n: number, w: number, color: Color3, life: number, tr: number?): ({ BasePart }, (CFrame, number) -> ())
		local parts = {}
		for i = 1, n do
			parts[i] = T.bar(V(0, -60, 0), V(0, -60, 1), w, color, life, NEON, tr or 0)
		end
		return parts, function(cf: CFrame, r: number)
			for i, p in parts do
				local a, b = i / n * 2 * pi, (i + 0.8) / n * 2 * pi
				T.layBar(p, (cf * F(cos(a) * r, sin(a) * r, 0)).Position, (cf * F(cos(b) * r, sin(b) * r, 0)).Position)
			end
		end
	end
	M.wheel = wheel
	-- a few notes thrown up where something rang, and down again
	local function toss(d: any, I: any, at: Vector3, r: number, n: number, k: number?)
		for i = 1, n do
			local way = round(i / n * 2 * pi + rnd())
			flyNote(d, I, at + UP * 0.6, function()
				return at + way * r + UP * 0.6
			end, 0.5 + 0.15 * rnd(), { bow = UP * (4 + 2 * rnd()), k = k or 0.7, twin = i % 3 == 0, face = rnd() * 6 })
		end
	end
	M.toss = toss
	local function low(): boolean
		return X.low == true
	end

	-- ══ lull ══════════════════════════════════════════════════════════════════
	-- a z, out of three strokes
	local function zed(I: any, life: number): ({ BasePart }, (CFrame, number) -> ())
		local P = K.lookOf(I)
		local list: { any } = {}
		for _, s in { { V(-0.5, 0.6, 0), V(0.5, 0.6, 0) }, { V(0.5, 0.6, 0), V(-0.5, -0.6, 0) }, { V(-0.5, -0.6, 0), V(0.5, -0.6, 0) } } do
			local p = T.bar(s[1], s[2], 0.22, P.hot, life, NEON)
			table.insert(list, { p, p.CFrame })
		end
		return thing(list)
	end
	ON.lull = {
		sing = function(d, I)
			local left = d.left or 3
			local P = K.lookOf(I)
			local n = if low() then 5 else 11
			local parts, puts = {}, {}
			for i = 1, n do
				local list, put = note(I, left + 0.4, i % 4 == 0, if i % 3 == 0 then P.accent else nil)
				puts[i] = put
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local sides = {}
			for i = 1, 2 do
				sides[i] = T.bar(V(0, -60, 0), V(0, -60, 1), 0.16, I.pal.core, left, NEON, 0.4)
				table.insert(parts, sides[i])
			end
			T.stand(d, "song", parts, left + 0.2, function(_s, _dt, t)
				local cf = M.stance(I)
				local me = I.caster()
				local dir = K.flat(cf.LookVector)
				local side = V(-dir.Z, 0, dir.X)
				-- (they float out ahead, wider and wider, and rock as they go)
				for i, put in puts do
					local q = (t * 0.42 + i * 0.618) % 1
					local wide = ((i * 0.37) % 1 - 0.5) * 1.5
					local at = me + dir * (2 + I.range * 0.9 * q) + side * (wide * I.range * q * 0.9) + UP * (0.6 + sin(t * 2.4 + i * 2) * 0.8 + q * 1.5)
					put(CFrame.lookAt(at, at - dir) * A(0, 0, 0.3 * sin(t * 3 + i)), (0.45 + 0.75 * q) * min(1, (1 - q) * 5) * min(1, t * 4))
				end
				local g = I.ground(me)
				for i = 1, 2 do
					local way = K.flat(dir + side * (if i == 1 then 1 else -1) * 1.6)
					T.layBar(sides[i], g + way * 2.5 + V(0, 0.06, 0), g + way * I.range * 0.85 + V(0, 0.06, 0))
				end
			end)
			K.sound("cast", I.at, 0.4, 1)
		end,
		hush = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 5 then
					X.ring(P, I.ground(at), 2.6, { life = 0.45 })
				end
			end
			allMended(I, 0.25)
		end,
		sleep = function(d, I)
			local left = d.left or 5
			local where = M.onFoe(I.at)
			-- (a thin moon, on its back: thick in the middle, a point at each end)
			local P = K.lookOf(I)
			local arc: { any } = {}
			for i = 1, 9 do
				local a, b = pi * (0.95 + 0.125 * i), pi * (0.95 + 0.125 * (i + 1.05))
				local p = T.bar(V(cos(a), sin(a), 0) * 1.25, V(cos(b), sin(b), 0) * 1.25, 0.12 + 0.42 * sin(i / 10 * pi), P.hot, left + 0.3, NEON)
				table.insert(arc, { p, p.CFrame })
			end
			local moon, putMoon = thing(arc)
			local parts, puts = table.clone(moon), {}
			for i = 1, 3 do
				local list, put = zed(I, left + 0.3)
				puts[i] = put
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local turn_ = math.atan2(I.dir.X, I.dir.Z)
			T.stand(d, "sleep" .. tostring(d.k or 0), parts, left + 0.2, function(_s, _dt, t)
				local top = where() + UP * 4.2
				putMoon(F(top) * A(0, turn_, 0.45 + 0.15 * sin(t * 1.4)), pop(t, 0.4))
				for i, put in puts do
					local q = (t * 0.45 + i / 3) % 1
					put(F(top + V(cos(turn_), 0, -sin(turn_)) * (0.9 + q * 1.6) + UP * (q * 2.6 - 0.2)) * A(0, turn_, 0.25 * sin(t * 3 + i)), (0.6 + 0.8 * q) * min(1, (1 - q) * 4))
				end
			end)
			X.ring(K.lookOf(I), I.ground(I.at), 3.4)
			K.sound("cast", I.at, 0.3, 0.8)
		end,
		wake = function(d, I)
			T.drop(d.n, "sleep" .. tostring(d.k or 0), 0.08)
			if d.of == 1 then
				T.small(I, I.at)
				toss(d, I, I.at, 4, if low() then 2 else 5)
			else
				tap(I, I.at, 2.6)
			end
		end,
		last = function(d, I)
			T.drop(d.n, "song", 0.25)
			local P = K.lookOf(I)
			for i = 1, 3 do
				M.hoop(P, I.at + UP + I.dir * (3 + i * 4), I.dir, 1.6 + i * 1.3, 0.45, i * 0.06, 0.24)
			end
			K.sound("cast", I.at, 0.4, 1.4)
		end,
	}
	BODY.lull = { sing = hand(0.8), last = hand(1) }

	-- ══ pace, round ═══════════════════════════════════════════════════════════
	local HERE = 2.7 -- where a ring is shut: right round your feet
	ON.pace.count = function(d, I)
		local beat, n = d.time or 0.5, d.k or 6
		local left = beat * n + 0.3
		local P = K.lookOf(I)
		local all, puts = {}, {}
		for i = 1, 2 do -- (never more than two on their way at once)
			local parts, put = rim(K.Q(18), 0.36, if i == 1 then P.hue else P.accent, left, 0.2)
			puts[i] = { parts, put }
			for _, p in parts do
				table.insert(all, p)
			end
		end
		local here, putHere = rim(10, 0.2, WHITE, left, 0.2)
		for _, p in here do
			table.insert(all, p)
		end
		T.stand(d, "count", all, left, function(_s, _dt, t)
			local g = I.ground(I.caster())
			putHere(g + V(0, 0.05, 0), HERE, t * 0.4)
			for j, x in puts do
				-- (ring j is the next beat of its own kind: odd ones, even ones)
				local i = 2 * math.ceil((t / beat - j) / 2 - 0.12) + j
				local wait = beat * i - t
				local shown = i <= n and wait < beat * 1.7 and wait > -0.2
				local near = clamp(1 - wait / (beat * 1.7), 0, 1)
				x[2](if shown then g + V(0, 0.08, 0) else V(0, -200, 0), max(HERE, HERE + 11 * wait), i * 0.5)
				for _, p in x[1] do
					p.Transparency = 0.85 - 0.85 * near
				end
			end
		end)
	end
	ON.pace.note = function(d, I)
		local P = K.lookOf(I)
		local k, time = d.k or 1, d.time or 0.26
		local side = V(-I.dir.Z, 0, I.dir.X)
		local twice = d.of == 2
		local to = I.to
		for s = if twice then -1 else 1, 1, 2 do
			local flip = if twice then s else (if k % 2 == 0 then 1 else -1)
			flyNote(d, I, I.at + UP * 1.4 + side * flip * 2, function()
				return to
			end, time, { bow = side * flip * 5 + UP * 2, k = 0.8 + 0.07 * k, twin = twice, color = if s == -1 and twice then P.accent else nil, done = if s == 1 then function()
				X.ring(P, I.ground(to), I.radius)
				tap(I, to, if twice then 3.4 else 2.2)
				if twice then
					toss(d, I, to, 3, 2, 0.6)
				end
			end else nil })
		end
		if twice then
			X.ring(P, I.ground(I.at), 4.5, { life = 0.35 })
		end
		K.sound("cast", I.at, if twice then 0.45 else 0.25, 0.8 + k * 0.12)
	end
	ON.pace.voice = function(_d, I)
		allMended(I, 0.5)
	end
	BODY.pace.note = hand(0.5)

	-- ══ note ══════════════════════════════════════════════════════════════════
	-- glass round somebody: tall slivers that grow and shake
	local function glass(d: any, I: any, i: number, at: Vector3): any
		local parts = {}
		local n = if low() then 4 else 6
		for j = 1, n do
			parts[j] = T.made(I, V(1.3, 4, 0.9), F(at), 2.4, if j % 2 == 0 then "spire" else "fang")
		end
		local where = M.onFoe(at)
		local h = T.stand(d, "glass" .. i, parts, 2.2, function(s, _dt, t)
			local g = I.ground(where())
			for j, p in s.parts do
				local tall = (3 + (j % 3) * 1.1) * (0.35 + 0.65 * s.k)
				p.Size = V(1.3 * (0.6 + 0.4 * s.k), tall, 0.9)
				local way = round(j / n * 2 * pi + i)
				p.CFrame = stood(g + way * (1.8 + 0.06 * s.k * sin(t * 60 + j)), tall, way * (0.35 - 0.2 * s.k), 0)
			end
		end)
		h.k = 0
		return h
	end
	ON.note = {
		hop = function(d, I)
			local P = K.lookOf(I)
			local k, time = d.k or 1, d.time or 0.2
			local to = I.to
			flyNote(d, I, I.at + UP * 1.2, function()
				return to + UP * 1.2
			end, time, { bow = UP * (2.5 + k * 0.4), k = 0.8 + 0.2 * k, twin = k % 2 == 0, done = function()
				if d.of ~= 1 then
					return
				end
				X.ring(P, I.ground(to), 2.5 + k * 0.9)
				tap(I, to, 1.8 + k * 0.35)
				-- (it goes on humming round them)
				local where = M.onFoe(to)
				local parts, put = rim(K.Q(10), 0.24, if k % 2 == 0 then P.accent else P.hue, 5.4, 0)
				T.stand(d, "hum" .. k, parts, 5.2, function(_s, _dt, t)
					put(where() + UP * (0.2 + 0.5 * sin(t * 9 + k)), 2.1 + 0.25 * sin(t * 23), t * 2.4)
				end)
			end })
			X.tail(P, function(t)
				local q = min(1, t / time)
				return I.at:Lerp(to, q) + UP * (1.2 + (2.5 + k * 0.4) * sin(q * pi))
			end, time, { w = 0.35 + k * 0.08, lag = 0.14, color = P.hot, color1 = P.hue })
			K.sound("cast", I.at, 0.4, 0.8 + k * 0.13)
		end,
		over = function(d, I)
			X.ring(K.lookOf(I), I.ground(I.at), 9)
			toss(d, I, I.at, 3, 3, 0.6)
			allMended(I, 0.8)
		end,
		ring = function(d, I)
			local P = K.lookOf(I)
			for k = 1, 6 do
				T.drop(d.n, "hum" .. k, 0.1)
			end
			local was: Vector3? = nil
			for i, at in I.targets do
				if d.k == 2 then
					X.ring(P, I.ground(at), 7)
					M.hoop(P, at + UP, UP, 3.4, 0.4, 0, 0.3)
					if i <= 2 then
						T.small(I, at)
					else
						tap(I, at, 3)
					end
					toss(d, I, at, 4.5, if low() then 1 else 3)
				else
					tap(I, at, 2)
				end
				if was then
					X.line(P, was + UP * 1.5, at + UP * 1.5, 0.7, 0.7, 0.4, { grow = true, linger = true, color = P.hot, color1 = P.hue, bend = UP * 2 })
				end
				was = at
			end
			K.landSound(I, I.at, if d.k == 2 then 0.7 else 0.3)
		end,
		-- the two rings: one stands, one closes on it, and past it
		tone = function(d, I)
			local left, meet = d.left or 1.9, d.time or 1
			local P = K.lookOf(I)
			local still, putStill = wheel(K.Q(16), 0.26, WHITE, left, 0)
			local parts, put = wheel(K.Q(16), 0.34, P.hue, left, 0)
			local all = table.clone(still)
			for _, p in parts do
				table.insert(all, p)
			end
			local R0 = 2.6
			T.stand(d, "tone", all, left + 0.05, function(_s, _dt, t)
				local cf = M.stance(I)
				local dir = K.flat(cf.LookVector)
				local at = I.caster() + dir * 4.5 + UP * 1.2
				local there = CFrame.lookAt(at, at + dir)
				putStill(there, R0)
				put(there * F(0, 0, 0.1), max(0.3, R0 + 4 * (1 - t / meet)))
				local near = math.abs(t - meet) < 0.17
				for _, p in parts do
					p.Color = if near then P.accent else P.hue
				end
			end)
			K.sound("cast", I.at, 0.4, 0.8)
		end,
		grow = function(d, I)
			local seen = {}
			for i, at in I.targets do
				if i <= 6 then
					local h = T.held(d, "glass" .. i) or glass(d, I, i, at)
					h.k = d.k or 0
					seen[i] = true
				end
			end
			for i = 1, 6 do
				if not seen[i] then
					T.drop(d.n, "glass" .. i, 0.2)
				end
			end
		end,
		shatter = function(d, I)
			local P = K.lookOf(I)
			local q = d.k or 0
			T.drop(d.n, "tone", 0.1)
			for i = 1, 6 do
				T.drop(d.n, "glass" .. i, 0.03)
			end
			for i = 1, 3 do
				M.hoop(P, I.at + UP + I.dir * (4 + i * 4), I.dir, 2.2 + i * (0.8 + q * 0.6), 0.4, i * 0.05, 0.22 + q * 0.06)
			end
			for i, at in I.targets do
				if i > 6 then
					break
				end
				local g = I.ground(at)
				if q == 0 then
					-- (it only cracks)
					tap(I, at, 2)
					X.sparks(P, at, 3, { n = 6 })
				else
					local n = K.Q(if q == 2 then 11 else 7)
					for j = 1, n do
						local way = round(j / n * 2 * pi + i)
						local s = T.made(I, V(0.8, 2.2 + rnd() * 1.4, 0.5), stood(g + way * 1.6 + UP, 2.6, way * 0.4, 0), 0.8, "fang")
						K.tween(s, 0.42, { CFrame = F(g + way * (5 + 3.5 * q * rnd()) + UP * (1 + 3 * rnd())) * A(rnd() * 6, rnd() * 6, rnd() * 6) }, Enum.EasingStyle.Quad)
						K.tween(s, 0.3, { Transparency = 1 }, nil, nil, 0.3)
					end
					if i <= 3 then
						T.small(I, at)
					end
					X.sparks(P, at, 5, { n = 10 + 6 * q })
					if q == 2 then
						X.ring(P, g, 8)
					end
				end
			end
			K.landSound(I, I.at, 0.3 + 0.3 * q)
		end,
		call = function(d, I)
			local P = K.lookOf(I)
			local len = (I.to - I.at).Magnitude
			for i = 1, 5 do
				M.hoop(P, I.at + UP * 0.6 + I.dir * (2 + (len - 2) * i / 5), I.dir, 1.4 + (d.width or 8) * 0.62 * i / 5, 0.42, i * 0.045, 0.3)
			end
			for i = -1, 1 do
				local side = V(-I.dir.Z, 0, I.dir.X) * i * (d.width or 8) * 0.55
				flyNote(d, I, I.at + UP * 1.2, function()
					return I.to + side
				end, 0.34, { bow = UP * 1.5, k = 0.9, twin = i == 0 })
			end
			for i, at in I.targets do
				if i <= 4 then
					tap(I, at, 2.6)
				end
			end
			K.sound("cast", I.at, 0.6, 1)
		end,
		reply = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			X.line(P, I.at + UP * 0.8, I.to + UP * 0.8, 0.9, 0.5, 0.45, { grow = true, linger = true, color = P.accent, color1 = P.hue, bright = 3 })
			for j = 1, 2 do
				M.hoop(P, I.at:Lerp(I.to, j / 3) + UP * 0.8, I.dir, 1.5, 0.3, j * 0.05, 0.2)
			end
			flyNote(d, I, I.at + UP * 1.4, function()
				return I.caster() + UP * 0.8
			end, d.time or 0.25, { bow = UP * 1.2, k = 0.9, color = P.accent, done = function()
				X.ring(P, I.ground(I.caster()), 5, { life = 0.4 })
				allMended(I, 0.6)
			end })
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 1.8)
				end
			end
			K.sound("cast", I.at, 0.35, 0.9 + k * 0.12)
		end,
		leap = function(d, I)
			local P = K.lookOf(I)
			local a, b, time = I.at, I.to, d.time or 0.24
			K.ghost(look(a, I.dir), I.pal.core, 0.4)
			flyNote(d, I, a - UP * 1.5, function()
				return b - UP * 1.5
			end, time, { bow = UP * 6, k = 2, twin = true, spin = 0, face = math.atan2(-I.dir.Z, I.dir.X) })
			for j = -1, 1, 2 do
				local side = V(-I.dir.Z, 0, I.dir.X) * j * 0.8
				X.line(P, a + side, b + side, 0.3, 1, 0.5, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * 6 })
			end
			K.sound("cast", a, 0.5, 0.8 + (d.k or 1) * 0.2)
		end,
		land = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local g = I.ground(I.at)
			X.ring(P, g, I.radius)
			X.dust(P, g, I.radius * 0.5, { n = 5 })
			toss(d, I, I.at, I.radius * 0.6, if low() then 2 else 3 + k)
			-- (a note stays where you landed: it rings again with the next)
			local parts, put = note(I, 4.8, k == 2, if k == 2 then P.accent else nil)
			local edge, putEdge = rim(K.Q(12), 0.2, if k == 2 then P.accent else P.hue, 4.8, 0.2)
			putEdge(g + V(0, 0.07, 0), I.radius)
			for _, p in edge do
				table.insert(parts, p)
			end
			local h = T.stand(d, "spot" .. k, parts, 4.6, function(s, dt, t)
				s.jump = max(0, (s.jump or 0) - dt * 2.2)
				put(F(g + UP * (1.6 + 0.3 * sin(t * 3) + 3.5 * sin(s.jump * pi))) * A(0, t * 1.6, 0.2 * sin(t * 4)), 1.15 * pop(t, 0.35))
			end)
			h.g = g
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.2)
				end
			end
			allMended(I, 0.5)
			K.landSound(I, I.at, 0.35 + 0.12 * k)
		end,
		echo = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				local h = T.held(d, "spot" .. i)
				if h then
					h.jump = 1
				end
				X.ring(P, I.ground(at), I.radius)
				M.hoop(P, at + UP, UP, I.radius * 0.5, 0.4, 0.05, 0.24)
			end
			K.sound("cast", I.at, 0.4, 1.2)
		end,
	}
	BODY.note = { hop = hand(0.7), tone = hand(0.8), shatter = hand(1.2), call = hand(1.1), leap = self_(2.4, 0.7), land = self_(2.6, 0.8) }

	-- ══ street: the keys of a glockenspiel ════════════════════════════════════
	ON.street = {
		key = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local k = d.k or 1
			local c = if k % 4 == 1 then P.hue elseif k % 4 == 2 then P.hue:Lerp(P.accent, 0.5) else P.accent
			local across = V(-I.dir.Z, 0, I.dir.X)
			local big = if I.slot == "G" then 2.4 else 1 -- (as wide as the street, with a row of pipes at each end)
			local wide = (6.6 - 0.8 * (k % 4)) * big
			local cf = CFrame.lookAt(g + UP * 0.32, g + UP * 0.32 + I.dir)
			-- (a chime bar: a round tube of metal that lies across the street)
			local thick = 1.1 * (big * 0.6 + 0.4)
			local plate = T.solid({ Name = "Key", Shape = Enum.PartType.Cylinder, Size = V(wide, thick, thick), CFrame = cf * F(0, 0.7, 0), Color = c:Lerp(WHITE, 0.15), Material = Enum.Material.Metal }, d.left or 8)
			K.tween(plate, 0.16, { CFrame = cf }, Enum.EasingStyle.Back)
			local parts = { plate }
			-- (lit along both edges, a stud at each end)
			for s = -1, 1, 2 do
				local off = I.dir * s * 0.8 * (big * 0.6 + 0.4)
				table.insert(parts, T.bar(g + off - across * wide / 2 + UP * 0.4, g + off + across * wide / 2 + UP * 0.4, 0.14, c, d.left or 8, NEON))
				table.insert(parts, T.solid({ Name = "Pin", Shape = Enum.PartType.Ball, Size = V(0.62, 0.62, 0.62) * thick, CFrame = F(g + across * s * wide / 2 + UP * 0.34), Color = P.hot, Material = NEON }, d.left or 8))
			end
			if big > 1 then
				for s = -1, 1, 2 do
					for j = 1, if low() then 1 else 3 do
						local foot = g + across * s * (wide / 2 + j * 1.5)
						local tall = 4 + j * 2.6 + (k % 4) * 1.4
						local pipe = T.bar(foot, foot + UP * 0.2, 0.8 - j * 0.1, if j == 2 then P.hot else c, d.left or 8, NEON, 0.1)
						table.insert(parts, pipe)
						local full = pipe.Size
						K.tween(pipe, 0.22 + j * 0.05, { Size = V(full.X, full.Y, tall), CFrame = CFrame.lookAt(foot + UP * tall / 2, foot + UP * tall, I.dir) }, Enum.EasingStyle.Back, nil, 0.04 * j)
					end
				end
			end
			local h = T.stand(d, "key" .. (k % 4), parts, d.left or 8)
			h.cf = cf
			X.ring(P, g, I.radius)
			flyNote(d, I, I.at, function()
				return g + UP * 5.5 + across * (if k % 2 == 0 then 1.5 else -1.5)
			end, 0.5, { bow = UP * 1.5, k = 0.9, color = c })
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 1.8)
				end
			end
			allMended(I, 0.3)
			K.sound("cast", I.at, 0.3, 0.8 + 0.15 * (k % 4))
		end,
		chord = function(d, I)
			local P = K.lookOf(I)
			-- (every key jumps, one after another, and all of them ring)
			for i, at in I.targets do
				local g = I.ground(at)
				X.later((i - 1) * 0.05, function()
					local h = T.held(d, "key" .. i)
					if h and h.cf then
						K.tween(h.parts[1], 0.2, { CFrame = h.cf * F(0, 3, 0) * A(0.5, 0, 0.2) }, Enum.EasingStyle.Quad)
						h.untilT = os.clock() + 0.3
					end
					X.ring(P, g, I.radius * 0.45)
					toss(d, I, g, I.radius * 0.35, if low() then 1 elseif I.slot == "G" then 5 else 3, 1)
				end)
			end
			allMended(I, 0.7)
			T.land(I, I.at, I.radius, 0.6)
		end,
	}
	BODY.street = { key = self_(2, 0.4), chord = self_(3, 0.9) }

	-- ══ peal: the great bell ══════════════════════════════════════════════════
	local STROKE = 1.1
	ON.peal = {
		hang = function(d, I)
			local J = M.as(d, "holy")
			local GP = K.lookOf(J)
			local left = d.left or 4.1
			local life = left + 1.4
			-- (a skirt of broad leaves that meet at the top, a lip, a crown, and what strikes it)
			local list: { any } = {}
			local n = 10
			for i = 1, n do
				local cf = petal(UP * -10, i / n * 2 * pi, 5.4, -0.4, 11.5)
				table.insert(list, { deep(J, V(5, 11.5, 1.2), cf, life, "petal", 0.1 + 0.25 * (i % 2)), cf })
			end
			for j, x in { { -9.7, 5.7, 0.7 }, { -7.4, 4.6, 0.4 }, { -1.2, 1.7, 0.5 } } do
				for i = 1, 14 do
					local a, b = i / 14 * 2 * pi, (i + 1) / 14 * 2 * pi
					local p = T.bar(round(a) * x[2] + UP * x[1], round(b) * x[2] + UP * x[1], x[3], if j == 2 then GP.hot else GP.hue, life, NEON)
					table.insert(list, { p, p.CFrame })
				end
			end
			for i = 1, 6 do
				local a, b = i / 6 * 2 * pi, (i + 1) / 6 * 2 * pi
				local p = T.bar(V(cos(a) * 1.1, sin(a) * 1.1 + 0.9, 0), V(cos(b) * 1.1, sin(b) * 1.1 + 0.9, 0), 0.5, GP.hue, life, NEON)
				table.insert(list, { p, p.CFrame })
			end
			local parts, put = thing(list)
			local stick = T.bar(V(0, -60, 0), V(0, -60, 1), 0.4, GP.hue, life, NEON)
			local tongue = T.solid({ Name = "Tongue", Shape = Enum.PartType.Ball, Size = V(2.6, 2.6, 2.6), CFrame = F(I.at), Color = GP.hot, Material = NEON, Pal = J.pal }, life)
			table.insert(parts, stick)
			table.insert(parts, tongue)
			K.light(tongue, GP.hue, 44, 2.2)
			local face = math.atan2(-I.dir.X, -I.dir.Z)
			local h = T.stand(d, "bell", parts, life, function(s, dt, t)
				local at = I.caster()
				s.at = if s.at then s.at:Lerp(at, min(1, dt * 4)) else at
				s.beat = max(0, s.beat - dt * 2.5)
				-- (it is all the way over on one side at each stroke)
				local swing = sin(pi * t / STROKE - pi / 2) * (0.22 + 0.13 * min(3, t)) * (if t > left then max(0, 1 - (t - left)) else 1)
				local top = F(s.at + UP * (31 + 14 * (1 - pop(t, 0.7)))) * A(0, face, 0) * A(0, 0, swing)
				local big = 1.15 * (1 + 0.04 * s.beat)
				put(top, big)
				local foot = (top * A(0, 0, -swing * 1.8) * F(0, -10 * big, 0)).Position
				T.layBar(stick, (top * F(0, -2, 0)).Position, foot)
				tongue.CFrame = F(foot)
			end)
			h.beat = 0
			for _, p in parts do
				K.tween(p, 0.7, { Transparency = 1 }, nil, nil, left)
			end
			X.ring(K.lookOf(I), I.ground(I.at), I.radius, { inward = true, life = 0.9 })
			K.sound("cast", I.at, 0.6, 0.6)
		end,
		load = function(d, I)
			local h = T.held(d, "bell")
			if h then
				flyNote(d, I, I.at + UP * 1.5, function()
					return (h.at or I.at) + UP * 20
				end, 0.45, { bow = UP * 4, k = 1.1, twin = true, done = function()
					h.beat = 1
				end })
			end
		end,
		stroke = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local h = T.held(d, "bell")
			if h then
				h.beat = 1.6
			end
			local g = I.ground(I.at)
			local top = I.at + UP * 21
			for j = 0, 2 do
				M.hoop(P, top - UP * j * 1.5, UP, 9 + j * 4 + k * 2, 0.55, j * 0.07, 0.4)
				X.ring(P, g, I.radius * (0.45 + 0.27 * j), { t0 = j * 0.09 })
			end
			-- (notes roll out over the field in a circle)
			local n = if low() then 5 else 8 + 2 * k
			for i = 1, n do
				local way = round(i / n * 2 * pi + k * 0.4)
				flyNote(d, I, g + way * 5 + UP * 9, function()
					return g + way * I.radius * (0.5 + 0.15 * k) + UP * 1.5
				end, 0.8, { bow = UP * 5, k = 1.5 + 0.35 * k, twin = i % 2 == 0, color = if i % 3 == 0 then P.accent else nil })
			end
			for i, at in I.healed do
				if i <= 5 then
					if k == 3 then
						X.blessed(P, at)
					end
					mended(I, at, if k == 3 then 1 else 0.6)
				end
			end
			if k == 3 then
				K.pillar(g, 7, 50, K.lookOf(M.as(d, "holy")).hue, 0.9)
				T.land(I, I.at, I.radius, 1.3)
			else
				for i, at in I.targets do
					if i <= 3 then
						tap(I, at, 3)
					end
				end
				K.landSound(I, I.at, 0.6)
			end
		end,
		hum = function(d, I)
			toss(d, I, I.ground(I.at) + round(rnd() * 6) * I.radius * 0.3, 9, if low() then 1 else 3, 1.2)
			allMended(I, 0.35)
		end,
	}
	BEAT["peal.hang"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), R, left)
	end
	BEAT["peal.stroke"] = function(I, d, R)
		if (d.k or 1) < 3 then
			HOW.again(I, HOW.feet(I, I.at), R * (0.6 + 0.15 * (d.k or 1)))
		end
	end
end
