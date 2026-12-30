--[[
	PLAYS OF SHOT AND SPELL, DRAWN: the great spells of the schools (BitLeveling, ORIGINAL).
	server/HunterLive/PlaysMagic7 does them. Installed by client/PlayFxMagic with what those before it made (M).
	The thing itself is here (a lake that stands in the street, a peak of ice you stand on, three circles as
	high as a house); what the whole place does round it is client/UltFx (its BEAT table has these names).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd, floor, sqrt = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random, math.floor, math.sqrt
	local round, out, look, stood, nip, tap, floorOf = M.round, M.out, M.look, M.stood, M.nip, M.tap, M.floorOf
	local onFoe, stance, span, rim, crown, hoopOf, join, up_ = M.onFoe, M.stance, M.span, M.rim, M.crown, M.hoopOf, M.join, M.up_
	local soft, facet, pool, puffs = M.soft, M.facet, M.pool, M.puffs
	local FAR = V(0, -60, 0)
	local SNOW = Color3.fromRGB(232, 242, 252) -- art: snow in daylight
	local ICE = Color3.fromRGB(150, 202, 240) -- art: the inside of a glacier

	-- ══ what these share ══════════════════════════════════════════════════════
	local function handOf(I: any): any
		return K.lookOf(I)
	end
	-- A SHEET that covers the floor: water, ice, snow, venom. It has no wall anywhere: three steps, each wider,
	-- lower and paler than the one inside it, so it ends the way water ends on a beach, and every step's edge
	-- wanders (small rounds of its own colour over a large one). Solid all through: one you see through is a
	-- pane lying there. lay(g, k, thick): there, so far open, so deep in the middle
	local STEPS = { { 1, 0.2, 0.42 }, { 0.84, 0.6, 0.2 }, { 0.66, 1, 0 } } -- (how wide, how high, how pale)
	local function sheet(I: any, n: number, r: number, color: Color3, life: number, deep: number, pale: Color3?): ({ BasePart }, (Vector3, number, number?) -> ())
		local parts, seat = {}, {}
		for j, step in STEPS do
			if n > 6 or j ~= 2 then
				local m = max(3, floor(n * (1.15 - j * 0.2)))
				local c = color:Lerp(pale or WHITE, step[3])
				for i = 0, m do
					local small = min(0.3, 1.9 / m) * (0.75 + (i * 0.37) % 0.5)
					local far = if i == 0 then 0 else r * step[1] * (0.97 - small * 0.8)
					local s = 2 * r * step[1] * (if i == 0 then 0.94 else small)
					table.insert(parts, T.solid({ Name = "Sheet", Shape = Enum.PartType.Cylinder, Size = V(0.1, s, s), CFrame = F(FAR), Color = c, Material = Enum.Material.Glacier }, life))
					table.insert(seat, { round(i / max(1, m) * 2 * pi + j * 1.3) * far, s, step[2] })
				end
			end
		end
		return parts, function(g: Vector3, k: number, thick: number?)
			for i, q in seat do
				local p, s = parts[i], q[2] * max(0.02, k)
				local h = max(0.05, (thick or deep) * q[3])
				p.Size = V(h, s, s)
				p.CFrame = F(g + q[1] * k + UP * (h / 2)) * A(0, 0, pi / 2)
			end
		end
	end
	-- THE FOAM on a sheet's edge: soft strokes end over end all round it, one row that lies on the edge and
	-- breathes, one that runs in over it and is gone. lay(g, wide, y, t): so wide, so high, the clock
	local function foamOf(I: any, n: number, color: Color3, life: number, w: number): ({ BasePart }, (Vector3, number, number, number) -> ())
		local parts = {}
		for i = 1, 2 * n do
			parts[i] = T.bar(FAR, FAR + UP, if i <= n then w else w * 0.5, color, life, NEON, if i <= n then 0.15 else 0.3)
		end
		return parts, function(g: Vector3, wide: number, y: number, t: number)
			for i = 1, 2 * n do
				local on = i <= n
				local a = i / n * 2 * pi + (if on then t * 0.05 else 0.6 - t * 0.09)
				local half = pi / n * (if on then 1.5 else 0.8)
				local far = wide * (if on then 0.98 + 0.03 * sin(t * 1.9 + i * 2.3) else 0.95 - 0.2 * ((t * 0.45 + (i * 0.618) % 1) % 1))
				T.layBar(parts[i], g + round(a - half) * far + UP * y, g + round(a + half) * far * (1 + 0.03 * sin(i * 5)) + UP * y)
			end
		end
	end
	M.sheet, M.foamOf = sheet, foamOf
	-- where the caster's feet are
	local function footOf(I: any): Vector3
		return I.ground(I.caster())
	end

	-- ══ flood: the water rises ════════════════════════════════════════════════
	ON.flood = {
		rise = function(d, I)
			local P = handOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5.5
			local deep, soon = d.width or 2.7, d.time or 1.3
			-- (one low sheet of water over all of the floor, no more than wet stone at its edge and over your feet in its middle;
			-- swells run round on it with the light on them, and foam lies on its edge and comes and goes)
			local bed, layBed = sheet(I, K.Q(15), R, P.deep:Lerp(P.hue, 0.55), left, deep, P.hot:Lerp(WHITE, 0.4))
			local rows = 5
			local m = K.Q(9)
			local tops = {}
			for i = 1, rows * m do
				tops[i] = T.bar(FAR, FAR + UP, 0.5 - (i % 3) * 0.1, if i % 3 == 0 then WHITE:Lerp(P.hot, 0.4) else P.hue, left, NEON, 0.12)
			end
			local surf, laySurf = foamOf(I, K.Q(22), WHITE:Lerp(P.hot, 0.2), left, 1.9)
			local parts = {}
			join(parts, bed)
			join(parts, tops)
			join(parts, surf)
			-- (spray hangs over the edge, low)
			for i = 1, K.Q(8) do
				X.fog(P, K.part({ Name = "Spray", Size = V(R * 0.5, 0.6, R * 0.5), CFrame = F(g + round(i / 8 * 2 * pi) * R * 0.95 + UP * 0.5), Transparency = 1, Color = WHITE }, left * 0.8), WHITE:Lerp(P.hot, 0.25), 3.4, { thick = 0.4, rate = 6 })
			end
			local h
			h = T.stand(d, "lake", parts, left, function(s, _dt, t)
				local k = if s.gone then clamp((t - s.gone) / s.over, 0, 1) else 0
				local e = k * k
				local mid = g:Lerp(s.hole or g, e)
				local come = out(min(1, t / soon))
				local wide = R * (0.3 + 0.7 * come) * (1 - 0.86 * e)
				local h_ = deep * come * (1 - e * 0.8)
				layBed(mid, wide / R, h_ + sin(t * 2.4) * 0.05)
				local spin = t * 0.3 + e * 7
				for i = 1, rows * m do
					local row = (i - 1) % rows
					local far = wide * (0.16 + row * 0.19)
					local a = floor((i - 1) / rows) / m * 2 * pi + row * 0.7 + spin * (1.7 - row * 0.25)
					local L = (0.6 + 0.35 * sin(i * 3)) * min(1.2, 6.5 / max(3, far))
					local y = h_ * (if row < 3 then 1 else 0.62) + 0.2 + sin(t * 3 + i * 1.9) * 0.08
					T.layBar(tops[i], mid + round(a) * far + UP * y, mid + round(a + L) * (far + 0.7) + UP * y)
				end
				laySurf(mid, wide * 1.02, h_ * 0.3 + 0.22, t)
			end)
			h.over = 0.7
			X.wave(P, g, I.dir, R, R * 0.9, { speed = 60 })
			X.ring(P, g, R)
			X.dust(P, g, R, { n = 9 })
			X.air("bubble", g + UP, R * 0.8, K.Q(16), I.pal.core)
			K.landSound(I, I.at, 0.6)
		end,
		drain = function(d, I)
			local P = handOf(I)
			local h = T.held(d, "lake")
			local hole, time = I.ground(I.at), d.time or 0.7
			if h then
				h.gone, h.hole, h.over = h.t, hole, time
			end
			-- (the hole, and the long arms of water that run down it)
			local parts, lay = pool(I, 5, I.radius * 0.24, BLACK, time + 0.4)
			T.stand(d, "hole", parts, time + 0.3, function(_s, _dt, t)
				lay(hole + UP * (1.1 * (1 - min(1, t / time) ^ 2) + 0.05), out(min(1, t / 0.3)))
			end)
			for i = 1, K.Q(12) do
				local a = i / 12 * 2 * pi
				local far = I.radius * (0.55 + (i % 3) * 0.2)
				X.tail(P, function(t)
					local k = clamp(t / time, 0, 1)
					return hole + round(a + k * k * 5) * far * (1 - k * k) + UP * (5 * (1 - k) + 0.3)
				end, time, { w = 1.1, lag = 0.22, color = P.hue, color1 = P.hot, bright = 2 })
			end
			K.sound("cast", I.at, 0.8, 0.6)
		end,
		gulp = function(d, I)
			local P = handOf(I)
			local g, r, k = I.ground(I.at), I.radius, d.k or 1
			T.drop(d.n, "lake", 0.2)
			-- (what went down comes up again: a column of it, and it falls back in a crown)
			X.blow(P, g + UP * 1.5, 4 + floor(k + 0.5), { R = r })
			crown(I, g, r * 0.95, 9 + 6 * k, K.Q(18))
			crown(I, g, r * 0.5, 16 + 9 * k, K.Q(9))
			for i = 1, 5 do
				local o = round(i * 2.5) * r * 0.16
				X.line(P, g + o, g + o * 1.6 + UP * (22 + 8 * k - i * 2), 2.4, 0.3, 0.55, { t0 = i * 0.02, grow = true, fold = true, color = P.hot, color1 = P.hue })
			end
			for i, at in I.targets do
				if i <= 6 then
					tap(I, up_(I, at, 0.6), 4)
				end
			end
			X.ring(P, g, r * 1.4)
			X.air("drop", g + UP * 8, r * 1.2, K.Q(26), I.pal.core)
			K.landSound(I, I.at, 0.8 + 0.2 * k)
			X.later(0.3, function()
				T.drop(d.n, "hole", 0.3)
			end)
		end,
	}

	-- ══ whiteout: snow that blows where you look ══════════════════════════════
	-- a body frozen in: splinters of ice round it, higher than its head
	local function iceOver(I: any, at: Vector3, life: number): { BasePart }
		local g = I.ground(at)
		local tall = clamp((at.Y - g.Y) * 2.1, 5, 13)
		local parts = {}
		for i = 1, 7 do
			local way = round(i * 2.4 + at.X)
			local h = tall * (0.62 + (i * 0.37) % 0.5)
			local p = facet(I, V(1.05, h, 1.05), stood(g + way * 0.9 - UP * h, h, way * 0.22), life, "double", ICE:Lerp(WHITE, (i % 3) * 0.26))
			K.tween(p, 0.16, { CFrame = stood(g + way * 0.9 - UP * 0.4, h, way * 0.22) }, Enum.EasingStyle.Back, nil, i * 0.012)
			parts[i] = p
		end
		return parts
	end
	-- a gust of powder: it is thrown `far` along the wind and thins out on the way
	local function powder(from: Vector3, dir: Vector3, far: number, color: Color3, n: number)
		local Fx: any = require(script.Parent:WaitForChild("CombatFx"))
		if not Fx.PRESET.powder then
			Fx.PRESET.powder = function(c: Color3, s: number): any
				return { tex = "smoke", color = ColorSequence.new(c), life = { 0.6, 1 }, speed = { 34 * s, 62 * s }, spread = 7, drag = 0.6, dirn = Enum.NormalId.Front, accel = V(0, 0.4, 0), light = 0.3, lit = 0.1, bright = 1.2, spin = { -40, 40 },
					size = { { 0, 1.4 }, { 0.3, 3.4 }, { 1, 6 } }, transp = { { 0, 1 }, { 0.12, 0.3 }, { 0.6, 0.55 }, { 1, 1 } } }
			end
		end
		Fx.emitAt("powder", look(from, dir), n, color, clamp(far / 40, 0.6, 1.8))
	end
	ON.whiteout = {
		blow = function(d, I)
			local P = handOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5.5
			local parts = {}
			-- (the ground goes white. The snow lies thin: a deep one had walls, and their shade lay on it like dirt)
			local ground, layGround = sheet(I, K.Q(13), R, SNOW:Lerp(ICE, 0.12), left, 0.16)
			join(parts, ground)
			-- (and veils of it blow across, low and long)
			local veils = puffs(I, K.Q(10), 9, SNOW, left, { thick = 0.5, tint = 0.05, wide = 7, flat = 2, rate = 9, lit = 0.35 })
			-- (low clouds of it roll along with the wind, white all through)
			local rolls = puffs(I, K.Q(7), 5, SNOW, left, { thick = 0.8, tint = 0.05, wide = 5, flat = 3, rate = 8, lit = 0.35 })
			join(parts, veils)
			join(parts, rolls)
			local h
			h = T.stand(d, "snow", parts, left, function(s, dt, t)
				s.dir = (s.dir + (s.goal - s.dir) * min(1, dt * 5))
				local dir = K.flat(s.dir)
				local side = V(-dir.Z, 0, dir.X)
				local come = out(min(1, t / 0.6))
				layGround(g, come)
				for i, p in veils do
					local across = ((i * 0.41) % 1 * 2 - 1) * R * 0.8
					local reach = sqrt(max(1, R * R * 0.9 - across * across))
					local k = (i * 0.29 + t * (0.8 + (i % 3) * 0.16)) % 1
					p.CFrame = F(g + side * across + dir * (k * 2 - 1) * reach + UP * (2 + (i % 4) * 2.6))
				end
				for i, p in rolls do
					local across = ((i * 0.618 + 0.3) % 1 * 2 - 1) * R * 0.85
					local reach = sqrt(max(1, R * R * 0.9 - across * across))
					local k = (i * 0.37 + t * (0.62 + (i % 3) * 0.12)) % 1
					local size = sin(k * pi)
					p.Size = V(5.5, 2.8, 4.6) * max(0.05, size)
					p.CFrame = F(g + side * across + dir * (k * 2 - 1) * reach + UP * (1 + (i % 3) * 0.5)) * A(0, i, 0)
				end
				-- (squalls: a gust of powder that runs from one side of the field to the other)
				s.squall -= dt
				if s.squall <= 0 then
					s.squall += if P.low then 0.7 else 0.3
					s.lane = (s.lane + 0.618) % 1
					local across = (s.lane * 2 - 1) * R * 0.85
					local reach = sqrt(max(1, R * R - across * across))
					powder(g + side * across - dir * reach + UP * 1.7, dir, reach * 2, SNOW, if P.low then 5 else K.Q(12))
				end
				s.next -= dt
				while s.next <= 0 do
					-- (it drives: long thin streaks side by side, all of them the way the wind blows, at every height. Each
					-- third one runs low along the ground, broader and blue, and winds a little like snow over ice)
					s.next += if P.low then 0.03 else 0.09 / K.Q(14)
					s.count += 1
					local low = s.count % 3 == 0
					local across = (rnd() * 2 - 1) * R * 0.9
					local reach = sqrt(max(1, R * R - across * across))
					local a = g + side * across - dir * reach * (rnd() * 1.9 - 0.9) + UP * (if low then 0.35 + rnd() * 0.4 else 0.9 + rnd() * rnd() * 12)
					local L = min(reach * 1.3, 14 + rnd() * 14)
					if low then
						X.line(P, a, a + dir * L * 1.2, 0.25, 0.6 + rnd() * 0.35, 0.5, { grow = true, brush = true, move = dir * 7, bend = side * (rnd() - 0.5) * 2.2, color = P.hue, color1 = ICE, bright = 1.2, tr = 0.12 })
					else
						X.line(P, a, a + dir * L - UP * (0.5 + rnd() * 1.2), 0.12, 0.34 + rnd() * 0.3, 0.44, { grow = true, brush = true, move = dir * 9, color = P.hue:Lerp(WHITE, 0.3), color1 = WHITE, bright = 2 })
					end
				end
			end)
			h.dir, h.goal, h.next, h.count, h.squall, h.lane = I.dir, I.dir, 0, 0, 0.1, 0.2
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			X.air("flake", g + UP * 5, R, K.Q(26), WHITE)
			X.dust(P, g, R, { n = 8 })
			K.landSound(I, I.at, 0.5)
		end,
		wind = function(d, I)
			local h = T.held(d, "snow")
			if h then
				h.goal = I.dir
			end
		end,
		ice = function(d, I)
			local P = handOf(I)
			for i, at in I.targets do
				T.stand(d, "ice" .. tostring((d.k or 1) * 10 + i), iceOver(I, at, d.left or 4), d.left or 4)
				X.ring(P, I.ground(at), 3.4)
				X.sparks(P, up_(I, at, 0.8), 3, { n = 7 })
			end
			K.sound("impact", I.at, 0.5, 1.3)
		end,
		gust = function(d, I)
			local P = handOf(I)
			local g, R, time = floorOf(I, I.at), I.radius, d.time or 0.24
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			-- (one wall of it, from one side of the field to the other)
			for j = 0, 4 do
				X.dust(P, g + dir * R * (j * 0.45 - 0.9), R * 0.8, { n = 5, t0 = j * time * 0.18 })
			end
			for i = 1, K.Q(20) do
				local across = ((i * 0.618) % 1 * 2 - 1) * R
				local reach = sqrt(max(1, R * R - across * across))
				local y = UP * (0.8 + (i % 6) * 2.1)
				X.line(P, g + side * across - dir * reach + y, g + side * across + dir * (reach + 7) + y, 1.5, 0.2, 0.34, { t0 = (i % 4) * 0.02, grow = true, fold = true, color = WHITE, color1 = P.hue, bright = 2.4 })
			end
			K.sound("cast", I.at, 0.9, 0.8)
		end,
		shatter = function(d, I)
			local P = handOf(I)
			local g, R = floorOf(I, I.at), I.radius
			for i, at in I.targets do
				if i <= 8 then
					local f = I.ground(at)
					crown(I, f, 5.5, 5, 8)
					X.spikes(P, f, 4.6, "ice")
					X.blow(P, up_(I, at, 0.7), 2, { R = 5, spikes = "ice" })
				end
			end
			X.blow(P, g + UP, 4, { R = R * 0.6, spikes = "ice" })
			X.shockwall(P, g, R, { h = 2 })
			X.air("flake", g + UP * 4, R, K.Q(30), WHITE)
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 0.9)
			T.drop(d.n, nil, 0.25)
		end,
	}

	-- ══ icepeak: up on the ice ════════════════════════════════════════════════
	ON.icepeak = {
		peak = function(d, I)
			local P = handOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 5.7
			local parts, seat = {}, {}
			-- (one in the middle, as high as you stand; those round it lower and lower, leaning in on it)
			local function add(way: Vector3, far: number, tall: number, w: number, lean: number, tone: number)
				table.insert(parts, facet(I, V(w, tall, w * 0.86), F(FAR), left, if #parts % 2 == 0 then "double" else "spire", ICE:Lerp(if tone > 0 then SNOW else P.deep, math.abs(tone))))
				table.insert(seat, { g + way * far, tall, way * lean, #parts * 1.3 })
			end
			add(V(1, 0, 0), 0, 26, 8.5, 0, 0.12)
			for i = 1, 5 do
				add(round(i / 5 * 2 * pi + 0.3), 3.6, 20 - (i % 3) * 2.4, 6.4, -0.1, (i % 3) * 0.24 - 0.2)
			end
			for i = 1, 8 do
				add(round(i / 8 * 2 * pi), 7.2, 12.5 - (i % 3) * 2.6, 5, -0.14, (i % 3) * 0.26 - 0.16)
			end
			for i = 1, K.Q(10) do
				add(round(i / 10 * 2 * pi + 0.2), clamp(r * 0.75, 9, 13), 6 - (i % 3) * 1.5, 3.2, 0.22, (i % 3) * 0.24 - 0.1)
			end
			-- (snow blows off the top, under your feet, and off its shoulders)
			local caps = #parts
			join(parts, puffs(I, 5, 3.4, SNOW, left, { thick = 0.85, tint = 0.05, wide = 3.4, flat = 1.6, rate = 9, lit = 0.35 }))
			T.stand(d, "peak", parts, left, function(s, dt, t)
				local k = min(1, t / 0.26)
				local come = 1 - (1 - k) ^ 3
				s.shake = max(0, (s.shake or 0) - dt * 1.4)
				local top = max(4, I.caster().Y - 3 - g.Y)
				for i, q in seat do
					local h = if i == 1 then top + 0.4 else q[2]
					local p = parts[i]
					p.Size = V(p.Size.X, h, p.Size.Z)
					local o = if s.shake > 0 then round(i * 5 + t * 70) * 0.16 * s.shake else V(0, 0, 0)
					p.CFrame = stood(q[1] + o - UP * (h * (1 - come) + 0.6), h, q[3], q[4])
				end
				parts[caps + 1].CFrame = F(g + UP * (top * come - 0.2))
				for i = 2, 5 do
					local q = seat[i]
					parts[caps + i].CFrame = F(q[1] + q[3] * q[2] * 0.9 + UP * (q[2] * come * 0.8 - 1))
				end
			end)
			X.shockwall(P, g, r, { h = 3.2 })
			X.blow(P, g + UP, 4, { R = r, spikes = "ice" })
			X.dust(P, g, r * 1.3, { n = 12 })
			X.air("flake", g + UP * 10, r, K.Q(22), WHITE)
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 0.9)
		end,
		slide = function(d, I)
			local P = handOf(I)
			local g, dir = floorOf(I, I.at), K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local L, w, time = d.range or 30, d.width or 9, d.time or 0.6
			local h = T.held(d, "peak")
			if h then
				h.shake = 1
			end
			-- (it breaks off up there, comes down the side, and runs out over the floor: blocks of ice in a cloud of snow)
			local n = K.Q(15)
			local parts, seat = {}, {}
			for i = 1, n do
				local s = 1.3 + (i * 0.61) % 1.7
				parts[i] = facet(I, V(0.9 + (i % 3) * 0.25, s * 1.6, 1.05), F(FAR), time + 1.8, "double", ICE:Lerp(WHITE, 0.15 + (i % 3) * 0.3))
				seat[i] = { ((i * 0.618) % 1 * 2 - 1) * w * 0.8, (i * 0.37) % 0.34, 0.72 + (i * 0.23) % 0.28 }
			end
			local haze = puffs(I, K.Q(8), 6, SNOW, time + 0.7, { thick = 0.95, tint = 0.05, wide = 5, flat = 3.4, rate = 20, lit = 0.35 })
			join(parts, haze)
			local function down(k: number, across: number): Vector3
				-- (a third of the way it is still on the peak's side)
				local far = L * k
				local y = 19 * max(0, 1 - far / 9) ^ 1.4
				return g + dir * far + side * across * min(1, 0.25 + k * 1.1) + UP * y
			end
			T.stand(d, "slide" .. tostring(d.k), parts, time + 1.3, function(_s, _dt, t)
				for i = 1, n do
					local q = seat[i]
					local k = clamp((t / time - q[2]) / (1 - q[2]), 0, 1)
					local at = down(out(k) * q[3], q[1])
					local rolling = 1 - k
					parts[i].CFrame = F(at + UP * (0.4 + math.abs(sin(t * 14 + i)) * 1.4 * rolling)) * A(t * 9 * rolling + i, i, t * 5 * rolling)
				end
				for i, p in haze do
					local k = clamp(t / time * 1.05 - (i % 3) * 0.08, 0, 1)
					local fade = clamp((t - time) / 0.5, 0, 1)
					p.CFrame = F(down(out(k) * 0.96, ((i * 0.37) % 1 * 2 - 1) * w * 0.7) + UP * 1.6)
					p.Size = V(5, 3.4, 5) * (0.5 + k * 0.8) * (1 - fade * 0.9)
				end
			end)
			X.wave(P, g + dir * 6, dir, L - 6, w * 0.8, { speed = L / time, t0 = time * 0.25 })
			X.later(time * 0.9, function()
				X.dust(P, g + dir * L * 0.9, w * 1.1, { n = 9 })
				X.shockwall(P, g + dir * L * 0.85, w, { h = 2.2 })
				K.landSound(I, g + dir * L * 0.8, 0.6)
			end)
			K.sound("cast", I.at, 0.8, 0.7)
		end,
		crack = function(d, I)
			local P = handOf(I)
			local g = floorOf(I, I.at)
			local h = T.held(d, "peak")
			if h then
				h.shake = 1.6
			end
			for i = 1, K.Q(9) do
				local way = round(i / 9 * 2 * pi)
				X.bolt(P, g + way * 9 + UP * 0.5, g + way * 3.4 + UP * (13 + (i % 3) * 3), { w = 0.7, life = (d.time or 0.22) + 0.15, color = WHITE })
			end
		end,
		["break"] = function(d, I)
			local P = handOf(I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "peak", 0.22)
			X.blow(P, g + UP * 2, 5, { R = r, spikes = "ice" })
			crown(I, g, r, 12, K.Q(16))
			crown(I, g, r * 0.55, 18, K.Q(8))
			-- (its pieces come down all round, blocks of it, and lie there a moment)
			for i = 1, K.Q(12) do
				local way = round(i * 2.4)
				local s = 1.5 + (i % 3) * 0.6
				local p = facet(I, V(1.08, s * 2, 1.08), F(g + way * 3 + UP * (6 + i % 5 * 3)) * A(i, i * 2, 0), 1.7, "double", ICE:Lerp(WHITE, (i % 3) * 0.3))
				K.tween(p, 0.34 + (i % 4) * 0.05, { CFrame = F(g + way * r * (0.5 + (i % 4) * 0.17) + UP * 0.5) * A(i * 2, i, 1.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.tween(p, 0.35, { Size = V(0.1, 0.1, 0.1) }, nil, nil, 1.3)
			end
			X.shockwall(P, g, r * 1.2, { h = 3 })
			X.air("flake", g + UP * 8, r * 1.3, K.Q(30), WHITE)
			K.debrisAt(I, g, 10)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ runes: one sets off the next ══════════════════════════════════════════
	-- a rune: a diamond of light with a mark in it, over a head. put(where, size, turn)
	local function runeOf(P: any, life: number): ({ BasePart }, (Vector3, number, number) -> ())
		local parts = {}
		for i = 1, 7 do
			parts[i] = T.bar(FAR, FAR + UP, if i <= 4 then 0.34 else 0.26, if i <= 4 then P.hue else P.hot, life, NEON, 0)
		end
		return parts, function(at: Vector3, s: number, turn: number)
			local cf = F(at) * A(0, turn, 0)
			local function p(x: number, y: number): Vector3
				return (cf * F(x * s, y * s, 0)).Position
			end
			T.layBar(parts[1], p(0, 1.35), p(1, 0))
			T.layBar(parts[2], p(1, 0), p(0, -1.35))
			T.layBar(parts[3], p(0, -1.35), p(-1, 0))
			T.layBar(parts[4], p(-1, 0), p(0, 1.35))
			T.layBar(parts[5], p(0, 0.75), p(0, -0.75))
			T.layBar(parts[6], p(0, 0.35), p(0.5, -0.05))
			T.layBar(parts[7], p(0, -0.05), p(-0.5, -0.45))
		end
	end
	ON.runes = {
		open = function(d, I)
			local P = handOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 6.4
			-- (what is written on the sky over them, slowly turning: three rings and the strokes between them)
			local ring1, put1 = rim(20, 0.34, P.hue, left, 0.05)
			local ring2, put2 = rim(12, 0.3, P.hot, left, 0.05)
			local bars = {}
			for i = 1, 12 do
				bars[i] = T.bar(FAR, FAR + UP, 0.28, if i % 2 == 0 then P.hot else P.accent, left, NEON, 0.05)
			end
			local parts = {}
			join(parts, ring1)
			join(parts, ring2)
			join(parts, bars)
			local h
			h = T.stand(d, "sky", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.7))
				s.flash = max(0, s.flash - dt * 4)
				local top = g + UP * (24 - s.flash * 1.6)
				local far = R * 0.8 * come * (1 + s.flash * 0.04)
				put1(top, far, t * 0.22)
				put2(top + UP * 0.4, far * 0.62, -t * 0.4)
				for i, p in bars do
					local a = i / 12 * 2 * pi + t * 0.22
					T.layBar(p, top + round(a) * far * 0.66, top + round(a + (if i % 2 == 0 then 0.2 else -0.12)) * far * (if i % 3 == 0 then 0.98 else 0.86))
				end
			end)
			h.flash = 0
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			X.dim(P, 0.35, 0.9)
			X.ring(P, g, R)
			K.landSound(I, I.at, 0.4)
		end,
		write = function(d, I)
			local P = handOf(I)
			local sky = T.held(d, "sky")
			for i, at in I.targets do
				local where = onFoe(at)
				local parts, put = runeOf(P, d.left or 6)
				local g = I.ground(at)
				local tall = clamp((at.Y - g.Y) * 1.1, 3, 10)
				local key = string.format("rune%d_%d", floor(at.X * 7), floor(at.Z * 7))
				local h = T.stand(d, key, parts, d.left or 6, function(s, _dt, t)
					local p = where()
					s.at = p
					local k = out(min(1, t / 0.25))
					put(p + UP * (tall + 1.6 + sin(t * 3) * 0.2 + (1 - k) * 9), 1.7 * (1.5 - 0.5 * k), t * 1.6)
				end)
				h.rune, h.at = true, at
				X.line(P, at + UP * 19, at + UP * (tall + 1), 0.1, 0.6, 0.24, { t0 = (i - 1) * 0.03, grow = true, fold = true, color = P.hot, color1 = P.hue })
			end
			if sky then
				sky.flash = 1
			end
		end,
		rune = function(d, I)
			local P = handOf(I)
			local k = d.k or 0
			-- (the one over this foe goes: the nearest of them)
			local best, near = nil, 9
			for key, h in T.kept(d) do
				if h.rune and h.at then
					local far = V(h.at.X - I.at.X, 0, h.at.Z - I.at.Z).Magnitude
					if far < near then
						best, near = key, far
					end
				end
			end
			if best then
				T.drop(d.n, best, 0.06)
			end
			local g, mid = I.ground(I.at), up_(I, I.at, 0.7)
			local r = I.radius
			X.blow(P, mid, 2 + min(2, k), { R = r })
			X.ring(P, g, r * 1.2)
			X.line(P, g, g + UP * (13 + k * 3), 1.6 + k * 0.4, 0.2, 0.36, { grow = true, fold = true, color = P.hot, color1 = P.hue })
			-- (and runs on to the next, as a fuse does)
			for i, to in I.targets do
				if i <= 6 then
					local b = up_(I, to, 0.8)
					X.line(P, mid, b, 0.9, 0.35, 0.2, { grow = true, bend = UP * 2.6, color = P.hot, color1 = P.accent, bright = 3 })
					X.bolt(P, mid, b, { w = 0.6, life = 0.2 })
				end
			end
			local sky = T.held(d, "sky")
			if sky then
				sky.flash = 1
			end
			K.landSound(I, I.at, 0.45 + min(0.3, k * 0.1))
		end,
		last = function(d, I)
			local P = handOf(I)
			local g, R = floorOf(I, I.at), I.radius
			-- (what was written up there falls, all of it)
			local sky = T.held(d, "sky")
			for i = 1, K.Q(14) do
				local at = g + round(i * 2.4) * R * 0.92 * sqrt((i - 0.5) / 14)
				X.line(P, at + UP * 24, at, 0.3, 1.1, 0.3, { t0 = (i % 5) * 0.02, grow = true, fold = true, color = P.hue, color1 = P.hot })
				X.ring(P, at, 4.5, { t0 = 0.08 + (i % 5) * 0.02 })
			end
			X.blow(P, g + UP * 2, 5, { R = R * 0.75 })
			X.shockwall(P, g, R, { h = 2.6 })
			X.dust(P, g, R, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, 1)
			if sky then
				sky.flash = 2
			end
			T.drop(d.n, nil, 0.3)
		end,
	}

	-- ══ circles: they do what you do ══════════════════════════════════════════
	local SEATS = { { 0, 8.6, 4.4, 4.6 }, { -8.2, 5.4, 3.2, 3.4 }, { 8.2, 5.4, 3.2, 3.4 } } -- (across, up, back, how wide)
	local function seatOf(I: any, k: number): (CFrame, number)
		local q = SEATS[k]
		return stance(I) * F(q[1], q[2] - 3 + 1.4, q[3]), q[4]
	end
	ON.circles = {
		open = function(d, I)
			local P = handOf(I)
			local left = d.left or 7
			local parts, rings = {}, {}
			for k = 1, 3 do
				local outer, put = hoopOf(16, 0.36, P.hue, left, 0)
				local inner, put2 = hoopOf(9, 0.28, P.hot, left, 0)
				local star = {}
				for i = 1, 8 do
					star[i] = T.bar(FAR, FAR + UP, 0.3, P.accent, left, NEON, 0)
				end
				join(parts, outer)
				join(parts, inner)
				join(parts, star)
				rings[k] = { put = put, put2 = put2, star = star, flash = 0 }
			end
			local h
			h = T.stand(d, "three", parts, left, function(s, dt, t)
				for k, q in rings do
					local come = out(clamp((t - (k - 1) * 0.12) / 0.35, 0, 1))
					q.flash = max(0, q.flash - dt * 4)
					local cf, r = seatOf(I, k)
					local wide = r * come * (1 + q.flash * 0.22) * (1 + (s.big or 0) * 0.35)
					local turn = t * (if k == 2 then -0.9 else 0.9) + q.flash
					q.put(cf, wide, turn)
					q.put2(cf * F(0, 0, -0.25), wide * 0.62, -turn * 1.7)
					-- (two squares, one across the other)
					for i, p in q.star do
						local a = floor((i - 1) / 4) * pi / 4 + (i - 1) % 4 * pi / 2 - turn * 0.6
						local b = a + pi / 2
						T.layBar(p, (cf * F(cos(a) * wide * 0.96, sin(a) * wide * 0.96, 0)).Position, (cf * F(cos(b) * wide * 0.96, sin(b) * wide * 0.96, 0)).Position)
					end
				end
				if s.goal then
					s.big = (s.big or 0) + (s.goal - (s.big or 0)) * min(1, dt * 8)
				end
			end)
			h.rings = rings
			for k = 1, 3 do
				local cf = seatOf(I, k)
				X.sparks(P, cf.Position, 4, { n = 8, t0 = k * 0.12 })
			end
			X.ring(P, footOf(I), 7)
			X.dust(P, footOf(I), 7, { n = 6 })
		end,
		echo = function(d, I)
			local P = handOf(I)
			local k = clamp(d.k or 1, 1, 3)
			local h = T.held(d, "three")
			if h then
				h.rings[k].flash = 1
			end
			local cf = seatOf(I, k)
			local to = up_(I, I.to, 0.8)
			X.beam(P, cf.Position, to, 0.7, { hold = 0.1, wind = 2 })
			tap(I, to, 3)
			K.sound("impact", to, 0.4, 1.2)
		end,
		copy = function(d, I)
			local P = handOf(I)
			local h = T.held(d, "three")
			for k = 1, 3 do
				local cf, r = seatOf(I, k)
				if h then
					h.rings[k].flash = 1.6
				end
				X.gather(P, function()
					return (seatOf(I, k)).Position
				end, 0.35, { R = r * 1.6 })
				X.core(P, cf.Position, 2.4, { t0 = 0.36 })
			end
			K.sound("cast", I.at, 0.6, 1.1)
		end,
		aim = function(d, I)
			local P = handOf(I)
			local h = T.held(d, "three")
			if h then
				h.goal = 1
			end
			for k = 1, 3 do
				local _, r = seatOf(I, k)
				X.gather(P, function()
					return (seatOf(I, k)).Position
				end, d.time or 0.4, { R = r * 2.4 })
			end
			X.dim(P, 0.6, d.time or 0.4)
			K.sound("cast", I.at, 0.8, 0.7)
		end,
		fire = function(d, I)
			local P = handOf(I)
			local dir = K.flat(I.dir)
			local L = d.range or 60
			local me = I.at
			local goal = V(me.X, footOf(I).Y + 2.6, me.Z) + dir * L
			for k = 1, 3 do
				local cf, r = seatOf(I, k)
				-- (they run side by side, and meet at the end)
				X.beam(P, cf.Position, goal, 1.9 + r * 0.28, { hold = 0.45, t0 = (k - 1) * 0.05, wind = 4 })
				X.core(P, cf.Position, r, {})
			end
			local g = I.ground(me)
			X.wave(P, g + dir * 3, dir, L - 3, d.width or 9, { speed = L / 0.22 })
			X.blow(P, goal, 5, { R = 12 })
			for i, at in I.targets do
				if i <= 6 then
					tap(I, up_(I, at, 0.7), 5)
				end
			end
			X.shockwall(P, I.ground(goal), 13, { h = 2.6 })
			K.debrisAt(I, I.ground(goal), 8)
			K.landSound(I, goal, 1)
			X.later(0.5, function()
				T.drop(d.n, "three", 0.35)
			end)
		end,
	}

	-- ══ rink: on thin ice ═════════════════════════════════════════════════════
	ON.rink = {
		freeze = function(d, I)
			local P = handOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 6
			-- (black ice: deep, with white scratches on it, and a hem of small splinters where it ends)
			local bed, lay = sheet(I, K.Q(12), R, P.deep:Lerp(ICE, 0.72), left, 0.22)
			local parts = {}
			join(parts, bed)
			local marks, m = {}, K.Q(20)
			for i = 1, m do
				marks[i] = T.bar(FAR, FAR + UP, 0.12 + (i % 3) * 0.07, if i % 2 == 0 then WHITE else P.hue:Lerp(WHITE, 0.4), left, NEON, 0.1)
				table.insert(parts, marks[i])
			end
			local hem, n = {}, K.Q(26)
			for i = 1, n do
				local h = 1.2 + (i * 0.61) % 1.7
				hem[i] = { facet(I, V(0.8, h, 0.7), F(FAR), left, "double", ICE:Lerp(WHITE, (i % 3) * 0.3)), h }
				table.insert(parts, hem[i][1])
			end
			T.stand(d, "ice", parts, left, function(_s, _dt, t)
				local k = out(min(1, t / 0.55))
				lay(g, k)
				for i, p in marks do
					local a, far = i * 2.4, R * k * 0.9 * sqrt((i - 0.4) / m)
					local at, way = g + round(a) * far + UP * 0.2, round(a * 1.7 + i)
					T.layBar(p, at - way * (1.4 + i % 3), at + way * (1.4 + i % 3))
				end
				for i, q in hem do
					local way = round(i / n * 2 * pi + sin(i * 5) * 0.06)
					q[1].CFrame = stood(g + way * R * k * (0.98 + sin(i * 3) * 0.03) - UP * 0.2, q[2], way * 0.35)
				end
			end)
			-- (your own track: two blades' worth of white, wherever you go)
			for i = -1, 1, 2 do
				X.tail(P, function()
					local cf = stance(I)
					return footOf(I) + cf.RightVector * 0.5 * i + UP * 0.25
				end, left - 0.2, { w = 0.34, lag = 1.1, color = WHITE, color1 = P.hue, bright = 2 })
			end
			X.wave(P, g, I.dir, R, R, { speed = R / 0.4 })
			X.ring(P, g, R)
			X.air("flake", g + UP * 2, R, K.Q(18), WHITE)
			K.landSound(I, I.at, 0.6)
		end,
		knock = function(d, I)
			local P = handOf(I)
			local a, b = I.ground(I.at), I.ground(I.to)
			tap(I, up_(I, I.at, 0.6), 3.4, I.dir)
			if (b - a).Magnitude > 1 then
				-- (off it goes: a long white scratch behind it, chips of ice at its sides)
				X.line(P, a + UP * 0.25, b + UP * 0.25, 0.3, 0.9, 0.9, { grow = true, color = WHITE, color1 = P.hue, linger = true })
				local where = onFoe(I.at)
				for i = -1, 1, 2 do
					X.tail(P, function()
						return I.ground(where()) + V(-I.dir.Z, 0, I.dir.X) * 0.8 * i + UP * 0.35
					end, d.time or 0.6, { w = 0.6, lag = 0.3, color = WHITE, color1 = P.hue })
				end
				X.sparks(P, a + UP * 0.6, 4, { n = 9 })
			end
			K.sound("impact", I.at, 0.5, 1.2)
		end,
		bump = function(_d, I)
			local P = handOf(I)
			X.blow(P, up_(I, I.at, 0.6), 2, { R = 4.5, quiet = true })
			X.ring(P, I.ground(I.at), 4.5)
			K.landSound(I, I.at, 0.4)
		end,
		crack = function(d, I)
			local P = handOf(I)
			local g, R, time = floorOf(I, I.at), I.radius, d.time or 0.3
			for i = 1, K.Q(10) do
				local a = i / 10 * 2 * pi
				local was = g + UP * 0.3
				for j = 1, 3 do
					local p = g + round(a + sin(i * 3 + j * 2) * 0.22) * R * j / 3 + UP * 0.3
					X.line(P, was, p, 0.7, 0.4, time + 0.35, { t0 = (j - 1) * time / 3, grow = true, linger = true, color = WHITE, color1 = P.hue, bright = 3 })
					was = p
				end
			end
			K.sound("impact", I.at, 0.7, 0.8)
		end,
		["break"] = function(d, I)
			local P = handOf(I)
			local g, R = floorOf(I, I.at), I.radius
			T.drop(d.n, "ice", 0.25)
			-- (it stands up in floes, and black water comes up between them)
			for i = 1, K.Q(20) do
				local way = round(i * 2.4)
				local far = R * 0.94 * sqrt((i - 0.4) / 20)
				local h = 3.2 + (i % 4) * 1.1
				local foot = g + way * far
				local p = facet(I, V(1.08, h, 1.08), stood(foot - UP * h, h, way * 0.4), 1.3, "double", ICE:Lerp(WHITE, (i % 3) * 0.3))
				K.tween(p, 0.12, { CFrame = stood(foot - UP * 0.4, h, way * 0.75) }, Enum.EasingStyle.Back, nil, (i % 5) * 0.02)
				K.tween(p, 0.35, { CFrame = stood(foot - UP * (h + 0.6), h, way * 1.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.75)
			end
			crown(I, g, R * 0.7, 9, K.Q(12))
			X.blow(P, g + UP, 4, { R = R * 0.8, spikes = "ice" })
			for i, at in I.targets do
				if i <= 6 then
					tap(I, up_(I, at, 0.6), 4)
				end
			end
			X.shockwall(P, g, R, { h = 2.4 })
			X.air("drop", g + UP * 3, R, K.Q(24), P.hue)
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 0.9)
		end,
	}

	-- ══ liverod: it strikes you, and leaps on ═════════════════════════════════
	ON.liverod = {
		storm = function(d, I)
			local P = handOf(I)
			local r, left = I.radius, d.left or 5.6
			local dark = P.deep:Lerp(Color3.fromRGB(44, 46, 60), 0.88) -- art: a thundercloud from below
			local n = K.Q(15)
			local parts = puffs(I, n, 8, dark, left, { thick = 0.9, tint = 0.1, wide = r * 0.5, flat = r * 0.22, rate = 5 })
			local seat = {}
			for i = 1, n do
				local far = sqrt((i - 0.5) / n)
				seat[i] = round(i * 2.4) * r * 1.15 * far + UP * ((1 - far) * 3.4 - (i % 3) * 1.1)
			end
			local edge, put = rim(18, 0.3, P.hue, left, 0.05)
			join(parts, edge)
			local h
			h = T.stand(d, "cloud", parts, left, function(s, dt, t)
				-- (it is over you wherever you go, a step behind)
				local foot = footOf(I)
				s.at = if s.at then s.at:Lerp(foot, min(1, dt * 5)) else foot
				local come = out(min(1, t / 0.5))
				s.flash = max(0, s.flash - dt * 4)
				for i = 1, n do
					parts[i].CFrame = F(s.at + A(0, t * 0.5, 0) * (seat[i] * V(2 - come, 1, 2 - come)) + UP * 21) * A(0, i * 1.7, 0)
					parts[i].Color = dark:Lerp(P.hue, min(0.6, s.flash * 0.5) + (i % 3) * 0.05)
				end
				put(foot + UP * 0.12, r, t * 0.9)
				s.next -= dt
				if s.next <= 0 then
					-- (it never leaves you alone: small ones run over you and up)
					s.next = math.max(s.next + 0.09, 0)
					local mid = I.caster()
					local a = round(rnd() * 6.3)
					X.bolt(P, mid + a * 1.2 - UP * 2.4, mid + a * (2 + rnd() * 1.6) + UP * (1 + rnd() * 3), { w = 0.3, life = 0.14 })
				end
			end)
			h.flash, h.next = 1, 0
			X.dim(P, 0.4, 1)
			K.landSound(I, I.at, 0.5)
		end,
		strike = function(d, I)
			local P = handOf(I)
			local k = d.k or 0
			local h = T.held(d, "cloud")
			if h then
				h.flash = 1.2
			end
			local foot = I.ground(I.at)
			local mid = foot + UP * 3.4
			X.bolt(P, foot + UP * 21 + round(rnd() * 6.3) * 3, mid + UP * 1.6, { w = 1.3 + k * 0.8, life = 0.28 })
			X.core(P, mid + UP * 1.4, 2.6 + k * 1.6, {})
			X.ring(P, foot, I.radius)
			for i, at in I.targets do
				if i <= 8 then
					local b = up_(I, at, 0.7)
					X.bolt(P, mid, b, { w = 0.8 + k * 0.6, life = 0.24, t0 = 0.05 })
					nip(I, at, 1 + k * 0.5)
				end
			end
			if #I.targets == 0 then
				for i = 1, 5 do
					local a = round(i * 1.26 + rnd())
					X.bolt(P, mid, foot + a * I.radius * (0.5 + rnd() * 0.4), { w = 0.5, life = 0.2, t0 = 0.05 })
				end
			end
			K.landSound(I, I.at, 0.4 + k * 0.2)
		end,
		call = function(d, I)
			local P = handOf(I)
			local time = d.time or 0.36
			local h = T.held(d, "cloud")
			if h then
				h.flash = 2
			end
			X.dim(P, 0.7, time)
			X.gather(P, function()
				return I.caster() + UP * 3
			end, time, { R = I.radius * 0.6 })
			X.mark(P, footOf(I), I.radius * 0.8, time)
			K.sound("cast", I.at, 0.9, 0.6)
		end,
		great = function(d, I)
			local P = handOf(I)
			local g, R = I.ground(I.at), I.radius
			local mid = g + UP * 3
			-- (as thick as a tree, right through you, and out along the floor to every side)
			X.bolt(P, g + UP * 24, mid, { w = 4.2, life = 0.5 })
			X.bolt(P, g + UP * 24 + round(1) * 5, mid, { w = 1.8, life = 0.42, t0 = 0.03 })
			X.bolt(P, g + UP * 24 - round(1) * 5, mid, { w = 1.8, life = 0.42, t0 = 0.05 })
			X.blow(P, mid, 5, { R = R * 0.7 })
			local n = K.Q(12)
			for i = 1, n do
				local way = round(i / n * 2 * pi + rnd() * 0.2)
				X.bolt(P, g + way * 3 + UP, g + way * R * (0.75 + rnd() * 0.25) + UP * 0.6, { w = 1.1, life = 0.36, t0 = 0.04 + (i % 3) * 0.02 })
			end
			for i, at in I.targets do
				if i <= 8 then
					X.bolt(P, mid + UP * 2, up_(I, at, 0.8), { w = 1.7, life = 0.4, t0 = 0.05 })
					tap(I, up_(I, at, 0.6), 5)
				end
			end
			X.shockwall(P, g, R, { h = 3 })
			X.dust(P, g, R, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, 1)
			X.later(0.4, function()
				T.drop(d.n, "cloud", 0.5)
			end)
		end,
	}

	-- ══ pools: what falls stays, and joins ════════════════════════════════════
	ON.pools = {
		clouds = function(d, I)
			local P = handOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5.5
			local dark = P.deep:Lerp(P.hue, 0.22)
			local n = K.Q(16)
			local parts = puffs(I, n, 8, dark, left, { thick = 0.85, tint = 0.16, wide = min(9, R * 0.36), flat = 2.6, rate = 5 })
			T.stand(d, "cloud", parts, left, function(_s, _dt, t)
				local come = out(min(1, t / 0.6))
				for i, p in parts do
					local far = sqrt((i - 0.5) / n)
					local at = round(i * 2.4 + t * 0.14) * R * 0.92 * far * (1.7 - 0.7 * come)
					p.CFrame = F(g + at + UP * (25 + (1 - far) * 3 - (i % 3) * 1.2 + sin(t + i) * 0.4)) * A(0, i * 1.7, 0)
				end
			end)
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			X.dim(P, 0.3, 0.8)
			K.landSound(I, I.at, 0.4)
		end,
		drop = function(d, I)
			local P = handOf(I)
			local g, time = I.ground(I.at), d.time or 0.32
			-- (one fat drop, drawn long as it falls)
			local p = T.made(I, V(1.1, 3.4, 1.1), F(g + UP * 24), time + 0.1, "double")
			K.tween(p, time, { CFrame = F(g + UP * 0.8) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			X.line(P, g + UP * 23, g + UP, 0.08, 0.4, time, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			X.later(time, function()
				X.sparks(P, g + UP * 0.4, 3, { n = 6 })
				X.ring(P, g, 3.4)
			end)
		end,
		pool = function(d, I)
			local P = handOf(I)
			local g, r = I.ground(I.at), I.radius
			for _, k in d.gone or {} do
				T.drop(d.n, "pool" .. tostring(k), 0.12)
			end
			local left = 5
			local parts, lay = sheet(I, 5, r, P.deep:Lerp(P.hue, 0.42), left, 0.3, P.hue)
			local n = clamp(floor(r * 2.4), 7, 20)
			local edge, put = rim(n, 0.3, P.hue, left, 0.05)
			join(parts, edge)
			local bubbles = {}
			for i = 1, clamp(floor(r * 0.8), 2, 6) do
				bubbles[i] = T.solid({ Name = "Bubble", Shape = Enum.PartType.Ball, Pal = I.pal, Size = V(1, 1, 1), CFrame = F(FAR), Color = P.hue, Material = NEON }, left)
				table.insert(parts, bubbles[i])
			end
			T.stand(d, "pool" .. tostring(d.k), parts, left, function(s, _dt, t)
				local k = out(min(1, t / 0.2))
				local hot = if s.boil then clamp((t - s.boil) / 0.36, 0, 1) else 0
				lay(g, (0.6 + 0.4 * k) * (1 + hot * 0.1))
				put(g + UP * 0.14, r * (0.6 + 0.4 * k) * (1 + 0.03 * sin(t * 5) + hot * 0.12), t * 0.4)
				for i, p in bubbles do
					-- (each comes up, swells and is gone; as it boils, all at once)
					local q = (t * (0.8 + hot * 2) + i * 0.37) % 1
					local size = (0.4 + (i % 3) * 0.3) * (1 + hot * 1.6) * sin(q * pi)
					p.Size = V(size, size, size)
					p.CFrame = F(g + round(i * 2.4) * r * 0.62 * sqrt(i / (#bubbles + 0.5)) + UP * (0.2 + q * (0.5 + hot * 2)))
				end
			end)
			if (d.of or 0) > 0.55 then
				X.ring(P, g, r)
			end
		end,
		boil = function(d, I)
			local P = handOf(I)
			for key, h in T.kept(d) do
				if string.sub(key, 1, 4) == "pool" then
					h.boil = h.t
				end
			end
			for i, q in d.pools or {} do
				X.gather(P, V(q[1], q[2] - 2, q[3]), d.time or 0.36, { R = ((d.sizes or {})[i] or 3) * 1.2 })
			end
			K.sound("cast", I.at, 0.8, 0.7)
		end,
		burst = function(d, I)
			local P = handOf(I)
			local most = 0
			for i, q in d.pools or {} do
				local g, r = I.ground(V(q[1], q[2], q[3])), (d.sizes or {})[i] or 3
				most = max(most, r)
				-- (every one of them stands up as high as it was wide)
				crown(I, g, r, 4 + r * 0.9, clamp(floor(r * 1.4), 5, math.max(5, K.Q(14))))
				X.blow(P, g + UP, if r > 7 then 4 else 3, { R = r * 1.1, t0 = i * 0.03 })
				for j = 1, clamp(floor(r * 0.5), 2, 5) do
					local o = round(j * 2.4 + i) * r * 0.45
					X.line(P, g + o, g + o * 1.5 + UP * (6 + r * 1.3), 1.5, 0.2, 0.44, { t0 = i * 0.03, grow = true, fold = true, color = P.hot, color1 = P.hue })
				end
				X.ring(P, g, r * 1.3, { t0 = i * 0.03 })
			end
			for i, at in I.targets do
				if i <= 6 then
					tap(I, up_(I, at, 0.6), 4)
				end
			end
			X.air("bubble", floorOf(I, I.at) + UP * 3, I.radius, K.Q(26), P.hue)
			X.dust(P, floorOf(I, I.at), I.radius, { n = 9 })
			K.landSound(I, I.at, 0.7 + min(0.3, most / 30))
			T.drop(d.n, nil, 0.3)
		end,
	}
end
