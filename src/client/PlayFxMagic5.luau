--[[
	PLAYS OF SHOT AND SPELL, DRAWN: a third part (BitLeveling, ORIGINAL). server/HunterLive/PlaysMagic5 does
	them. Installed by client/PlayFxMagic, with what that one and the others made for all of them (M).

	What each is, in one picture: rings of sound piled up before a runner; lances of wind out of both sides; a
	cord from foe to foe; a ball of fire and small fires on whoever it touched; a line on the floor where two
	sounds meet; a great open hand; an eye, and a mark on one foe; a ring of blades that circles somebody.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random
	local round, out, look, stood, orb, nip, tap, self_, hand, floorOf = M.round, M.out, M.look, M.stood, M.orb, M.nip, M.tap, M.self_, M.hand, M.floorOf
	local onFoe, stance, span, rim, crown = M.onFoe, M.stance, M.span, M.rim, M.crown

	-- ══ what these share ══════════════════════════════════════════════════════
	-- a ring that stands in the air, across a way: n bars. put(cf, r, spin): its middle, and the way it faces
	local function hoopOf(n: number, w: number, color: Color3, life: number, tr: number?): ({ BasePart }, (CFrame, number, number?) -> ())
		local parts = {}
		n = M.fewer(n)
		for i = 1, n do
			parts[i] = T.bar(V(0, -60, 0), V(0, -60, 1), w, color, life, NEON, tr or 0.1)
		end
		return parts, function(cf: CFrame, r: number, spin: number?)
			for i = 1, n do
				local a, b = i / n * 2 * pi + (spin or 0), (i + 0.7) / n * 2 * pi + (spin or 0)
				T.layBar(parts[i], (cf * F(cos(a) * r, sin(a) * r, 0)).Position, (cf * F(cos(b) * r, sin(b) * r, 0)).Position)
			end
		end
	end
	M.hoopOf = hoopOf
	local function join(list: { BasePart }, more: { BasePart })
		for _, p in more do
			table.insert(list, p)
		end
	end
	M.join = join
	-- a list of places in a beat, in the world
	local function places(list: any): { Vector3 }
		local got = {}
		for _, t in list or {} do
			local p = K.v3(t)
			if p then
				table.insert(got, p)
			end
		end
		return got
	end
	M.places = places
	-- somewhere up a body: 0 its feet, 1 where a blow is said to land (its middle, high up on a tall one)
	local function up_(I: any, p: Vector3, k: number): Vector3
		local g = I.ground(p)
		return V(p.X, g.Y + max(0.6, (p.Y - g.Y) * k), p.Z)
	end
	M.up_ = up_

	-- ══ tread: at a run ══════════════════════════════════════════════════════
	ON.tread = {
		run = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 4
			local parts, puts = {}, {}
			local many = 5
			for i = 1, many do
				local bars, put = hoopOf(8, 0.16 + i * 0.03, if i % 2 == 0 then I.pal.glow else I.pal.core, left, 0.1)
				puts[i] = put
				join(parts, bars)
			end
			local h
			h = T.stand(d, "cone", parts, left, function(s, dt, t)
				local cf = stance(I)
				s.k += (s.goal - s.k) * min(1, dt * 5)
				local come = out(min(1, t / 0.3))
				-- (the faster, the closer they lie, one behind another: a cone of them before you)
				for i = 1, many do
					local gap = 1.5 - 1 * s.k
					local r = (1.1 + i * 0.62) * come * (1 + s.k * 0.35 + sin(t * 24 + i) * 0.04 * (1 + s.k * 2))
					puts[i](cf * F(0, 0.1, -(2.6 + (many - i) * gap)), r, t * (1.2 + i * 0.3) * (if i % 2 == 0 then 1 else -1))
				end
				s.next -= dt
				if s.next <= 0 and s.k > 0.1 then
					s.next = math.max(s.next + 0.05, 0)
					-- (what you run past is a streak)
					local from = (cf * F((rnd() - 0.5) * 6, (rnd() - 0.4) * 5, -2)).Position
					X.line(P, from, from - cf.LookVector * (3 + 8 * s.k), 0.26, 0.04, 0.22, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2 })
				end
			end)
			h.k, h.goal, h.next = 0, 0, 0
			X.ring(P, I.ground(I.at), 4)
			X.dust(P, I.ground(I.at), 3, { n = 5 })
			K.sound("cast", I.at, 0.5, 0.9)
		end,
		pile = function(d, I)
			local h = T.held(d, "cone")
			if h then
				h.goal = d.k or 0
			end
			X.dust(K.lookOf(I), I.ground(I.at), 2, { n = 2 })
			K.sound("cast", I.at, 0.2 + 0.25 * (d.k or 0), 0.8 + 0.7 * (d.k or 0))
		end,
		-- (as fast as sound: they all lie on one another, and it is about to break)
		full = function(_d, I)
			local P = K.lookOf(I)
			local cf = stance(I)
			for i = 1, 3 do
				M.hoop(P, (cf * F(0, 0.2, -3.2)).Position, cf.LookVector, 2 + i * 1.3, 0.3, i * 0.03, 0.3)
			end
			X.sparks(P, (cf * F(0, 0.4, -3.4)).Position, 4, { n = 12, dir = -cf.LookVector })
			K.sound("cast", I.at, 0.6, 1.6)
		end,
		boom = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = I.ground(I.at), I.radius, d.k or 0.5
			local way = K.flat(I.dir)
			T.drop(d.n, "cone", 0.05)
			-- (it breaks a step before you, never on you)
			T.land(I, I.at + way * 4, r * 0.7, 0.5 + 0.7 * k)
			for i = 1, 3 do
				X.ring(P, g, r * (0.45 + i * 0.22), { t0 = (i - 1) * 0.07 })
			end
			-- (and the sky ahead of you is full of rings, each as wide as a house)
			for i = 1, 2 + math.floor(3 * k) do
				M.hoop(P, I.at + way * (2 + i * 2.6) + UP * 0.6, way, 2 + i * 1.5 * (0.6 + k * 0.6), 0.42, i * 0.045, 0.34)
			end
			X.shockwall(P, g, r, { h = 1.4 + k })
			X.dust(P, g, r, { n = 9 })
		end,
		-- seven lances of wind wait at each side of you, like the feathers of two wings; pair by pair they go
		gale = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3.6
			local parts = {}
			for i = 1, 14 do
				parts[i] = T.made(I, V(0.75, 5.4, 0.75), F(I.at - UP * 40), left, "double")
			end
			local h
			h = T.stand(d, "fan", parts, left, function(s, dt, t)
				local cf = stance(I)
				for i, p in s.parts do
					local k = (i + 1) // 2
					local side = if i % 2 == 0 then 1 else -1
					if k <= s.went then
						s.off[i] = min(1, (s.off[i] or 0) + dt * 12)
						p.Transparency = s.off[i]
						continue
					end
					local come = out(clamp((t - k * 0.03) / 0.25, 0, 1))
					-- (the next pair to go stands lowest and leans out: you see what comes)
					local j = k - s.went
					local q = (0.05 + (j - 1) * 0.21) * come + sin(t * 5 + k) * 0.03
					local way = V(side * cos(q), sin(q), 0.28)
					local mid = V(side * 1.1, 0.7, 0.9) + way * (2.6 + 1.1 * come)
					p.CFrame = look((cf * F(mid)).Position, cf:VectorToWorldSpace(way)) * LAY
				end
			end)
			h.went, h.off = 0, {}
			for j = 1, 3 do
				local a0, r, y = j * 2.1, 2.6 + j * 0.4, -2.4 + j * 0.8
				X.tail(P, function(t)
					return I.caster() + round(a0 + t * (6 + j * 0.4)) * r * min(1, t * 4) + UP * y
				end, left - 0.2, { w = 0.4, lag = 0.24, color = P.hue, color1 = P.hot, bright = 1.6 })
			end
			X.ring(P, I.ground(I.at), 5)
			K.sound("cast", I.at, 0.55, 1)
		end,
		lance = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "fan")
			if h then
				h.went = d.k or h.went + 1
			end
			local from, ends = places(d.from), places(d.ends)
			for i, a in from do
				local b = ends[i] or a
				local way = b - a
				if way.Magnitude < 0.5 then
					continue
				end
				local u = way.Unit
				-- (a long spearhead of wind, rings where it left you, and the air it tore, for a while)
				local p = T.made(I, V(1.7, 10, 1.7), look(a, u) * LAY, 0.6, "double")
				K.tween(p, 0.2, { CFrame = look(b - u * 3, u) * LAY }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.tween(p, 0.2, { Transparency = 1, Size = V(0.2, 14, 0.2) }, nil, nil, 0.24)
				for k = -1, 1, 2 do
					X.line(P, a, b, 0.16, 0.9, 0.46, { grow = true, fold = true, bend = V(-u.Z, 0.5, u.X) * k * 1.7, color = P.hue, color1 = P.hot, bright = 1.6 })
				end
				for k = 1, 3 do
					M.hoop(P, a + u * (k * 4 - 2.4), u, 2.4 - k * 0.35, 0.42, k * 0.04, 0.26)
				end
				X.dust(P, I.ground(b), 2.6, { n = 3 })
			end
			for i, at in I.targets do
				if i <= 4 then
					X.later(0.14, function()
						nip(I, up_(I, at, 0.7), 1.4)
					end)
				end
			end
			K.sound("cast", I.at, 0.4, 0.9 + (d.k or 1) * 0.07)
		end,
		gone = function(_d, I)
			X.dust(K.lookOf(I), I.ground(I.at), 3, { n = 4 })
		end,
	}
	BODY.tread = { run = self_(3, 0.8), gale = self_(3, 0.8) }

	-- ══ bundle: tied together ════════════════════════════════════════════════
	local function cordOf(I: any): Color3
		return I.pal.core:Lerp(WHITE, 0.25)
	end
	ON.bundle = {
		-- three weights on one cord, turning as they fly
		throw = function(d, I)
			local P = K.lookOf(I)
			local time = max(0.08, d.time or 0.3)
			local parts = {}
			for i = 1, 3 do
				parts[i] = T.solid({ Name = "Weight", Gem = "boulder", Size = V(1, 1, 1), CFrame = F(I.at), Color = Color3.fromRGB(70, 72, 82), Material = Enum.Material.Slate }, time + 0.2) -- art: a lead weight
				parts[i + 3] = T.bar(I.at, I.at + UP, 0.18, cordOf(I), time + 0.2, NEON, 0)
			end
			T.stand(d, "bolas", parts, time + 0.02, function(s, _dt, t)
				local u = min(1, t / time)
				local mid = I.at:Lerp(I.to, u) + UP * (0.6 + sin(u * pi) * 1.4)
				for i = 1, 3 do
					local a = i / 3 * 2 * pi + t * 22
					local p = mid + round(a) * (1.3 + u * 0.7) + UP * sin(a) * 0.4
					s.parts[i].CFrame = F(p) * A(t * 9, i, 0)
					T.layBar(s.parts[i + 3], mid, p)
				end
			end)
			X.tail(P, function(t)
				return I.at:Lerp(I.to, min(1, t / time)) + UP * 0.8
			end, time, { w = 0.7, lag = 0.12 })
			K.sound("cast", I.at, 0.5, 1)
		end,
		-- wrapped: two turns of cord round it, and a line to the first of them
		tie = function(d, I)
			local P = K.lookOf(I)
			local k, left = d.k or 1, d.left or 2.6
			local hub, own = onFoe(I.at), onFoe(I.to)
			local parts, puts = {}, {}
			for j = 1, 2 do
				local bars, put = rim(9, 0.2, cordOf(I), left + 0.5, 0)
				puts[j] = put
				join(parts, bars)
			end
			local line_ = T.bar(I.at, I.to, 0.2, cordOf(I), left + 0.5, NEON, 0)
			table.insert(parts, line_)
			local h
			h = T.stand(d, "cord" .. k, parts, left + 0.4, function(s, dt, t)
				local me, mid = up_(I, own(), 0.5), up_(I, hub(), 0.6)
				local tight = out(min(1, t / 0.16))
				for j = 1, 2 do
					puts[j](me + UP * (-0.7 + j * 0.9 + sin(t * 3 + j) * 0.05), 3.4 - 1.7 * tight + s.pull * 0.2, t * (if j == 1 then 9 else -9) * (1 - tight) + j)
				end
				s.pull = max(0, s.pull - dt * 4)
				-- (it hums like a string that was plucked)
				local a, b = me + UP * 0.5, mid
				if s.to then
					b = s.to()
				end
				T.layBar(line_, a, b)
			end)
			h.pull = 1
			X.line(P, up_(I, I.to, 0.6), up_(I, I.at, 0.6), 0.6, 0.1, 0.22, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 3 })
			X.ring(P, I.ground(I.to), 2.6, { inward = true })
			nip(I, up_(I, I.to, 0.5), 1)
			if k > 1 then
				X.dust(P, I.ground(I.to), 2.4, { n = 4 })
			end
			K.landSound(I, I.to, 0.35)
		end,
		drag = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.34
			-- (all the ends are in your hand)
			for k = 1, 5 do
				local h = T.held(d, "cord" .. k)
				if h then
					h.to = function()
						return (stance(I) * F(1.2, 0.4, -1)).Position
					end
				end
			end
			for i, at in I.targets do
				if i <= 5 then
					-- (heels in the floor: two furrows and the dust of them)
					local a, b = I.ground(at), I.ground(I.to)
					local side = (b - a).Unit:Cross(UP) * 0.5
					for k = -1, 1, 2 do
						X.line(P, a + side * k + UP * 0.12, b + side * k + UP * 0.12, 0.34, 0.34, time + 0.5, { grow = true, fold = true, color = P.deep, color1 = P.deep, bright = 1 })
					end
					X.dust(P, a:Lerp(b, 0.35), 3, { n = 4 })
					X.dust(P, a:Lerp(b, 0.75), 3, { n = 4 })
				end
			end
			X.gather(P, function()
				return (stance(I) * F(1.2, 0.4, -1)).Position
			end, time, { R = 3 })
			K.sound("cast", I.at, 0.55, 0.8)
		end,
		slam = function(d, I)
			local P = K.lookOf(I)
			local g, k = floorOf(I, I.at), d.k or 1
			-- (they come down on one heap: floor and dust, no light: it is a cord with weights)
			X.ring(P, g, 4 + k * 0.8)
			X.dust(P, g, 5 + k, { n = 9 })
			K.debrisAt(I, g, 4 + k)
			X.shockwall(P, g, 4 + k * 0.7, { h = 1 })
			for i = 1, 5 do
				local w = round(i * 1.257 + 0.4)
				X.line(P, g + w * 1.2 + UP * 1.4, g + w * (4 + k * 0.5) + UP * 0.3, 0.7, 0.08, 0.26, { grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 1.6 })
			end
			for i, at in I.targets do
				if i <= 4 then
					nip(I, up_(I, at, 0.5), 1.1)
				end
			end
			K.landSound(I, I.at, 0.6)
			for j = 1, 5 do
				T.drop(d.n, "cord" .. j, 0.35)
			end
		end,
		snap = function(d, I)
			local P = K.lookOf(I)
			for j = 1, 5 do
				T.drop(d.n, "cord" .. j, 0.1)
			end
			for i, at in I.targets do
				if i <= 5 then
					local way = round(i * 1.9)
					local m = up_(I, at, 0.5)
					X.line(P, m + way * 2.4 + UP * 0.6, m - way * 2.4, 0.5, 0.06, 0.2, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 3 })
					nip(I, m, 1.2)
				end
			end
			K.landSound(I, I.at, 0.45)
		end,
	}
	BODY.bundle = { throw = hand(1), drag = hand(0.8) }

	-- ══ kindle: set alight ═══════════════════════════════════════════════════
	-- small fires on somebody, for as long as they burn
	local lit = 0
	local function alight(d: any, I: any, at: Vector3, left: number)
		lit = (lit + 1) % 60
		local put = onFoe(at)
		local parts = {}
		local n = 5
		for i = 1, n do
			parts[i] = T.made(I, V(1, 2.4, 0.7), F(at - UP * 40), left, "petal")
		end
		T.stand(d, "lit" .. lit, parts, left, function(s, dt, t)
			local me = put()
			local low = I.ground(me)
			local fade = clamp((left - t) / 0.4, 0, 1)
			for i = 1, n do
				local a = i / n * 2 * pi + t * 0.9
				local tall = (1.7 + sin(t * 14 + i * 2.1) * 0.5 + (i % 2) * 0.7) * fade + 0.05
				s.parts[i].Size = V(tall * 0.46, tall, tall * 0.3)
				s.parts[i].CFrame = stood(low + round(a) * 1.5 + UP * ((i % 3) * 1.1), tall, round(a + 2) * 0.3)
			end
			s.next = (s.next or 0.1) - dt
			if s.next <= 0 then
				s.next = 0.16
				X.air("ember", low + UP * 2.4, 1.6, 2, I.pal.glow)
			end
		end)
	end
	M.alight = alight
	ON.kindle = {
		ball = function(d, I)
			local P = K.lookOf(I)
			local time = max(0.05, d.time or 0.3)
			local a, b = I.at + UP * 0.6 + I.dir * 1.8, I.to + UP * 0.8
			local way = (b - a).Unit
			local parts = {}
			local heart = orb(I, 1.5, time + 0.1, I.pal.glow)
			K.light(heart, I.pal.core, 18, 2)
			for i = 1, 7 do
				parts[i] = T.made(I, V(0.9, 3, 0.7), F(a), time + 0.1, "petal")
			end
			parts[8] = heart
			T.stand(d, "ball", parts, time + 0.02, function(s, _dt, t)
				local u = min(1, t / time)
				local at = a:Lerp(b, u) + UP * sin(u * pi) * 0.8
				local grow = min(1, 0.4 + t / 0.12)
				local r = 1.6 * grow * (1 + sin(t * 40) * 0.05)
				heart.Size, heart.CFrame = V(r, r, r), F(at)
				-- (its flames blow back off it)
				for i = 1, 7 do
					local q = i / 7 * 2 * pi + t * 9
					local off = (look(at, way) * F(cos(q) * 0.7, sin(q) * 0.7, 0)).Position
					local L = (2.4 + sin(t * 31 + i * 2) * 0.7) * grow
					span(s.parts[i], off + way * 0.8, off - way * L + (off - at) * 0.4, 0.95 * grow, 0.6)
				end
			end)
			for k = 1, 3 do
				X.tail(P, function(t)
					local u = min(1, t / time)
					return a:Lerp(b, u) + UP * (sin(u * pi) * 0.8 + sin(t * 26 + k * 2) * 0.5) + I.right * cos(t * 26 + k * 2) * 0.5
				end, time, { w = if k == 1 then 1.3 else 0.5, lag = 0.2, color = I.pal.glow, color1 = I.pal.core })
			end
			K.sound("cast", I.at, 0.5, 1)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "ball", 0.02)
			T.land(I, I.at, r, 0.85)
			-- (tongues of it all round, each where the fire runs out)
			for i = 1, K.Q(9) do
				local w = round(i / 9 * 2 * pi + 0.3)
				local tall = 2.4 + rnd() * 1.6
				local p = T.made(I, V(tall * 0.5, tall, tall * 0.3), stood(g + w * 1.2 - UP, tall, w * 0.3), 0.7, "petal")
				K.tween(p, 0.2, { CFrame = stood(g + w * r * 0.75, tall, w * 0.7) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.3, { CFrame = stood(g + w * r - UP * tall, tall, w), Transparency = 1 }, nil, nil, 0.24)
			end
			X.embers(P, g, r, 1.2)
			for i, at in I.targets do
				if i <= 5 then
					alight(d, I, at, 3)
				end
			end
		end,
		-- it burned already: it goes up like a torch, and a spark of it goes to each of the others
		blow = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			X.blow(P, I.at + UP, 4, { R = r * 0.7, quiet = true })
			crown(I, g, r * 0.6, 7, K.Q(9), "petal")
			X.ring(P, g, r)
			for i = 1, K.Q(6) do
				local w = round(i * 2.4) * (0.6 + rnd())
				X.line(P, g + w, g + w * 1.5 + UP * (8 + rnd() * 6), 1, 0.08, 0.4, { t0 = i * 0.015, grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bright = 3 })
			end
			for i, at in I.targets do
				if i <= 6 then
					X.missile(P, I.at + UP * 2, at + UP, 0.24, "seed", { size = 1.5, arc = UP * 4 })
					X.later(0.22, function()
						nip(I, at, 1.2)
						alight(d, I, at, 3)
					end)
				end
			end
			K.landSound(I, I.at, 0.8)
			K.debrisAt(I, g, 5)
		end,
	}
	BODY.kindle = { ball = hand(1) }

	-- ══ crossing: where they meet ════════════════════════════════════════════
	ON.crossing = {
		-- a fork of sound stands behind them (for a spell of anything else, the second ball of light), and a line on
		-- the floor half way: that is where to have them
		note = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3
			local g = I.ground(I.to)
			local parts = {}
			local sound = I.def == nil or I.def.element == "sound"
			for i = 1, 2 do
				parts[i] = T.made(I, if sound then V(0.9, 7, 0.9) else V(0.7, 2.8, 0.7), F(g - UP * 20), left, "double")
			end
			parts[3] = if sound then T.made(I, V(1, 3.4, 1), F(g - UP * 20), left, "double") else T.solid({ Name = "Heart", Shape = Enum.PartType.Ball, Pal = I.pal, Size = V(2.8, 2.8, 2.8), CFrame = F(g - UP * 20), Color = P.hue, Material = NEON }, left)
			for i = 1, 3 do
				parts[i].Color = P.hue
			end
			local hum, putHum = hoopOf(10, 0.18, P.hue, left, 0.1)
			join(parts, hum)
			local bars = {}
			for i = 1, 9 do
				bars[i] = T.bar(g, g + UP, 0.34, if i % 2 == 0 then P.hue else P.accent, left, NEON, 0.05)
				table.insert(parts, bars[i])
			end
			local h
			h = T.stand(d, "fork", parts, left, function(s, dt, t)
				s.ring = max(0, s.ring - dt * 2.5)
				local come = out(min(1, t / 0.25))
				local me = I.caster()
				local way = K.flat(g - me)
				local side = V(-way.Z, 0, way.X)
				local shake = sin(t * 60) * 0.16 * s.ring
				local base = g + UP * (3 * come - 3)
				for k = 0, 1 do
					local x = side * (k * 2 - 1) * (0.95 + shake)
					s.parts[k + 1].CFrame = if sound then F(base + x + UP * 5.6) else F(base + UP * 5.4 + round(t * 3.4 + k * pi) * (2.5 + s.ring)) * A(0.5, -t * 3.4 - k * pi, 0)
				end
				s.parts[3].CFrame = if sound then F(base + UP * 1.4) else F(base + UP * (5.4 + sin(t * 3) * 0.3))
				putHum(look(base + UP * 5.4, way), 1.9 + s.ring * 1.2 + sin(t * 9) * 0.1, t * 2)
				-- (where the two meet: a broken line across, half way; it moves as you do)
				local mid = I.ground((me + g) / 2)
				for i, p in bars do
					local x = (i - 5) * 2.5
					T.layBar(p, mid + side * (x - 0.75) + UP * 0.1, mid + side * (x + 0.75) + UP * 0.1)
				end
			end)
			h.ring = 1
			X.missile(P, I.at + UP, g + UP * 5, 0.2, "seed", { size = 1.6, arc = UP * 3 })
			X.ring(P, g, 3.4)
			K.sound("cast", I.at, 0.5, 0.8)
		end,
		ring = function(d, I)
			local r, time = I.radius, d.time or 0.4
			local h = T.held(d, "fork")
			if h then
				h.ring = 1
			end
			local apart = max(1, (I.ground(I.at) - I.ground(I.to)).Magnitude)
			local speed = apart * 0.5 / time
			local life = min(1, r / speed)
			local P = K.lookOf(I)
			for i, at in { I.at, I.to } do
				local g = I.ground(at)
				-- (yours is one colour, the other note's another: you see which is which when they cross)
				local own = if i == 1 then P.accent else P.hue
				local parts, put = rim(26, 0.5, own, life + 0.1, 0)
				local inner, put2 = rim(18, 0.24, own:Lerp(WHITE, 0.4), life + 0.1, 0.1)
				join(parts, inner)
				T.stand(d, "ring" .. i .. tostring(d.k), parts, life, function(s, _dt, t)
					local u = min(1, t / life)
					put(g + UP * 0.12, max(0.4, r * u), t * 0.5)
					put2(g + UP * 0.12, max(0.3, r * u - 1.4), -t * 0.5)
					for _, p in s.parts do
						p.Transparency = clamp((u - 0.75) / 0.25, 0, 0.94)
					end
				end)
				for j = 1, 3 do
					M.hoop(P, at + UP * (j - 1), UP, 1 + j * 0.5, 0.25, j * 0.03, 0.2)
				end
			end
			K.sound("cast", I.at, 0.4, 0.8 + (d.k or 1) * 0.15)
		end,
		-- they meet: the whole line stands up, jagged
		grind = function(d, I)
			local P = K.lookOf(I)
			local g = floorOf(I, I.at)
			local way = K.flat(I.dir)
			local side = V(-way.Z, 0, way.X)
			local half = min(12, d.radius or 10)
			local was = g - side * half
			local n = 12
			for i = 1, n do
				local x = -half + i / n * half * 2
				local p = g + side * x + UP * (if i % 2 == 0 then 0.3 else 3 + rnd() * 4) * (1 - math.abs(x) / half * 0.6)
				X.line(P, was, p, 0.7, 0.7, 0.42, { t0 = math.abs(i - n / 2) * 0.012, color = if i % 2 == 0 then P.hue else P.accent, color1 = P.hue, bright = 1.8 })
				was = p
			end
			for i, at in I.targets do
				if i <= 4 then
					-- (and it goes through whoever stands there: jagged, from both sides at once)
					local m = up_(I, at, 0.6)
					for k = -1, 1, 2 do
						local a = m + way * k * 4.4
						for j = 1, 4 do
							local b = m + way * k * (4.4 - j * 1.1) + UP * (if j % 2 == 0 then -1.3 else 1.5) * (1 - j / 5)
							X.line(P, a, b, 0.6, 0.6, 0.36, { t0 = j * 0.015, color = if k == 1 then P.hue else P.accent, color1 = if k == 1 then P.hue else P.accent, bright = 2 })
							a = b
						end
					end
					M.hoop(P, m, UP, 2.6, 0.32, 0.05, 0.34)
					nip(I, m, 1.3)
				end
			end
			X.sparks(P, g + UP, 5, { n = 10 })
			K.landSound(I, I.at, if #I.targets > 0 then 0.7 else 0.3)
		end,
	}
	BODY.crossing = { note = hand(1) }

	-- ══ shove: a great open hand ═════════════════════════════════════════════
	-- put(cf, open): its palm's middle and the way it faces; open 1 spread, 0 a fist
	local function handOf(I: any, s: number, life: number): ({ BasePart }, (CFrame, number) -> ())
		local parts = {}
		local P = K.lookOf(I)
		for i = 1, 5 do
			parts[i] = T.made(I, V(1.5, 4.6, 1) * s, F(I.at - UP * 40), life, "double")
		end
		for i = 1, 5 do
			parts[5 + i] = T.made(I, V(1.05, 3.2, 0.9) * s, F(I.at - UP * 40), life, "double")
			parts[10 + i] = T.made(I, V(0.95, 2.7, 0.8) * s, F(I.at - UP * 40), life, "double")
		end
		-- (its edge: knuckles and wrist, a line of light each)
		for i = 1, 6 do
			parts[15 + i] = T.bar(I.at, I.at + UP, 0.24 * s, P.hot, life, NEON, 0)
		end
		return parts, function(cf: CFrame, open_: number)
			for i = 1, 5 do
				parts[i].CFrame = cf * F((i - 3) * 0.95 * s, -0.2 * s, 0) * A(0, 0, (3 - i) * 0.09)
			end
			local curl = (1 - open_) * 1.1
			local tops = {}
			for i = 1, 5 do
				-- (four fingers over the palm, spread; a thumb out at its side)
				local thumb = i == 5
				local x = if thumb then -2.3 else -1.85 + (i - 1) * 1.23
				local root = cf * F(x * s, (if thumb then -0.9 else 1.75) * s, 0) * A(0, 0, if thumb then 0.95 else (2.5 - i) * 0.17 * open_)
				local first = root * A(-curl, 0, 0) * F(0, 1.3 * s, 0)
				parts[5 + i].CFrame = first
				parts[10 + i].CFrame = first * F(0, 1.3 * s, 0) * A(-curl * 1.1, 0, 0) * F(0, 1.05 * s, 0)
				tops[i] = root.Position
			end
			for i = 1, 3 do
				T.layBar(parts[15 + i], tops[i], tops[i + 1])
			end
			local low = { cf * F(-1.7 * s, -2.3 * s, 0), cf * F(0, -2.7 * s, 0), cf * F(1.7 * s, -2.3 * s, 0) }
			T.layBar(parts[19], low[1].Position, low[2].Position)
			T.layBar(parts[20], low[2].Position, low[3].Position)
			T.layBar(parts[21], low[1].Position, tops[5])
		end
	end
	M.handOf = handOf
	-- (only the Hand of Command has such a hand. A gust or a clap of thunder is a wall of it, bowed the way it goes,
	-- a smaller one before it; a crossbow sends one great bolt)
	local function pusherOf(I: any, s: number, life: number): ({ BasePart }, (CFrame, number) -> ())
		if I.def == nil or I.def.group == "hand_of_command" then
			return handOf(I, s, life)
		elseif M.flies(I) == "arrow" then
			local bolt, put = M.dart(I, s * 1.35, life)
			local bars, ring_ = hoopOf(12, 0.3, I.pal.glow, life, 0)
			local list = table.clone(bolt) -- (`put` lays out every piece of its own table)
			join(list, bars)
			return list, function(cf: CFrame, open_: number)
				put(cf * A(-pi / 2, 0, 0))
				ring_(cf * F(0, 0, -1.6 * s), (1.1 + 0.9 * open_) * s, open_ * 6)
			end
		end
		local parts, spots = {}, {}
		for row, r in { { 7, 2.5, 3.1, 0 }, { 5, 1.7, 2.2, 1.1 } } do -- (how many, how wide, how tall, how far before the other)
			for i = 1, r[1] do
				local q = (i - (r[1] + 1) / 2) / (r[1] - 1) * 2
				table.insert(parts, T.made(I, V(1.15, r[3] * (1.12 - math.abs(q) * 0.3), 0.6) * s, F(I.at - UP * 40), life, "petal"))
				table.insert(spots, { sin(q * 1.15) * r[2], (1 - cos(q * 1.15)) * r[2] * 0.9 - r[4], q * 1.15, row })
			end
		end
		return parts, function(cf: CFrame, open_: number)
			local wide = 0.62 + 0.38 * open_
			for i, p in parts do
				local at = spots[i]
				p.CFrame = cf * F(at[1] * s * wide, -0.5 * s, at[2] * s) * A(0, -at[3], 0) * A(-0.42, 0, 0)
			end
		end
	end
	ON.shove = {
		push = function(d, I)
			local P = K.lookOf(I)
			local g, far = I.ground(I.at), d.range or 17
			local way = K.flat(I.dir)
			local parts, put = pusherOf(I, 1.75, 0.9)
			local from = I.at + UP * 2.6
			T.stand(d, "palm", parts, 0.62, function(s, _dt, t)
				local u = out(min(1, t / 0.4))
				put(look(from + way * (2.5 + (far - 5) * u), way) * F(0, 0.6, 0), 1)
				local gone = clamp((t - 0.36) / 0.24, 0, 1)
				for _, p in s.parts do
					p.Transparency = gone
				end
			end)
			-- (the air it pushes: ribs of it, wider the further)
			for i = 1, 4 do
				local at = from + way * (i * far * 0.23)
				M.hoop(P, at, way, 2 + i * 1.2, 0.34, i * 0.06, 0.3)
			end
			for i = -3, 3 do
				local w = T.turn(way, i * 0.17)
				X.line(P, g + w * 3 + UP * (0.4 + (i % 2) * 2), g + w * far + UP * (0.4 + (i % 2) * 2.6), 0.9, 0.08, 0.36, { t0 = math.abs(i) * 0.02, grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2 })
			end
			X.wave(P, g + way * 2, way, far, 4, { speed = 70 })
			X.dust(P, g + way * far * 0.6, 6, { n = 8 })
			for i, at in I.targets do
				if i <= 4 then
					nip(I, at, 1.2)
				end
			end
			K.landSound(I, I.at, 0.5)
		end,
		bump = function(d, I)
			local P = K.lookOf(I)
			tap(I, I.at + UP * 0.6, if d.k == 2 then 4 else 2.8)
			X.dust(P, I.ground(I.at), 3, { n = 5 })
			if d.k == 2 then
				X.ring(P, I.ground(I.at), 4)
			end
			K.landSound(I, I.at, 0.4)
		end,
		-- the hand is out there, and closes; everything comes with it
		pull = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.36
			local way = K.flat(I.dir)
			local a, b = I.at + way * 19 + UP * 3, I.to + UP * 3.4
			local parts, put = pusherOf(I, 1.75, time + 0.4)
			T.stand(d, "fist", parts, time + 0.2, function(s, _dt, t)
				local u = min(1, t / time)
				-- (its palm to you, and it shuts on the way)
				put(look(a:Lerp(b, u * u) + UP * 0.6, -way), 1 - u)
				local gone = clamp((t - time) / 0.18, 0, 1)
				for _, p in s.parts do
					p.Transparency = gone
				end
			end)
			for i, at in I.targets do
				if i <= 8 then
					X.line(P, at + UP, b, 0.1, 0.8, time + 0.05, { grow = true, fold = true, bend = UP * 2, color = I.pal.glow, color1 = I.pal.core, bright = 2.4 })
				end
			end
			X.ring(P, I.ground(I.to), 9, { inward = true })
			K.sound("cast", I.at, 0.6, 0.7)
		end,
		heap = function(d, I)
			local P = K.lookOf(I)
			local g, k = floorOf(I, I.at), d.k or 1
			X.blow(P, g + UP * 2, 3, { R = I.radius * (0.7 + 0.06 * k), quiet = true })
			X.ring(P, g, I.radius)
			X.ring(P, g, I.radius * 0.6, { t0 = 0.07 })
			X.shockwall(P, g, I.radius * 0.9, { h = 1.2 })
			X.dust(P, g, 6, { n = 8 })
			K.debrisAt(I, g, 3 + k)
			K.landSound(I, I.at, 0.7)
		end,
	}
	BODY.shove = { push = hand(1.2), pull = hand(1) }

	-- ══ weakspot: an eye, and a mark ═════════════════════════════════════════
	ON.weakspot = {
		open = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local r = I.radius
			-- (it opens over your head: two lids, a round of light, and it looks round)
			local parts = {}
			local lids = 14
			for i = 1, lids do
				parts[i] = T.bar(g, g + UP, 0.3, I.pal.core, 1.5, NEON, 0)
			end
			local heart = orb(I, 1, 1.5, I.pal.glow)
			table.insert(parts, heart)
			local iris, putIris = hoopOf(10, 0.18, I.pal.glow, 1.5, 0.05)
			join(parts, iris)
			T.stand(d, "eye", parts, 1.3, function(s, _dt, t)
				local me = I.caster() + UP * 6.2
				local cf = look(me, K.flat(I.dir))
				local wide = min(1, t / 0.3) * (1 - clamp((t - 1.05) / 0.25, 0, 1))
				local half = lids / 2
				for i = 1, lids do
					local up = if i <= half then 1 else -1
					local j = (i - 1) % half
					local function on(q: number): Vector3
						local x = -1 + 2 * q
						return (cf * F(x * 3.6, up * (1 - x * x) * 1.7 * wide, 0)).Position
					end
					T.layBar(s.parts[i], on(j / half), on((j + 1) / half))
				end
				local look_ = sin(t * 5) * 0.9 * wide
				local b = 0.9 * wide + 0.05
				heart.Size, heart.CFrame = V(b, b, b), cf * F(look_, 0, 0)
				putIris(cf * F(look_, 0, 0), 1.1 * wide + 0.05, t * 2)
			end)
			-- (and what it sees goes slow: one ring, out to the end of it)
			X.later(0.25, function()
				X.ring(P, g, r)
				X.ring(P, g, r * 0.6, { t0 = 0.12 })
			end)
			for i, at in I.targets do
				if i <= 6 then
					local own = onFoe(at)
					local bars, put = rim(8, 0.16, I.pal.core, 3.8, 0.25)
					T.stand(d, "slow" .. i, bars, 3.6, function(_s, _dt, t)
						put(I.ground(own()) + UP * 0.12, 2 + sin(t * 1.5) * 0.2, t * 0.5)
					end)
				end
			end
			X.dim(P, 0.35, 1.2)
			K.sound("cast", I.at, 0.55, 0.9)
		end,
		-- four points close on one spot of its body
		lit = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 1.9
			T.drop(d.n, "mark", 0.05)
			X.missile(P, I.at + UP * 1.5, I.to + UP, 0.14, "seed", { size = 1.4 })
			local own = onFoe(I.to)
			local parts = {}
			for i = 1, 4 do
				parts[i] = T.made(I, V(0.75, 2.2, 0.6), F(I.to), left + 0.2, "fang")
			end
			local heart = orb(I, 0.8, left + 0.2, WHITE)
			K.light(heart, I.pal.glow, 10, 1.6)
			parts[5] = heart
			local bars, put = hoopOf(12, 0.18, I.pal.glow, left + 0.2, 0)
			join(parts, bars)
			T.stand(d, "mark", parts, left, function(s, _dt, t)
				local at = own()
				local me = I.caster()
				local to = K.flat(me - at)
				local spot = at + to * 1.5 + UP * 0.7
				local cf = look(spot, to)
				local near = 1.5 + 2.2 * (1 - out(min(1, t / 0.18))) + sin(t * 9) * 0.12
				for i = 1, 4 do
					local a = i / 4 * 2 * pi + pi / 4 + t * 0.8
					local p = (cf * F(cos(a) * near, sin(a) * near, 0)).Position
					s.parts[i].CFrame = look(p, spot - p) * LAY
				end
				local b = 0.7 + sin(t * 12) * 0.14
				heart.Size, heart.CFrame = V(b, b, b), F(spot)
				put(cf, 1.15 + 0.5 * (1 - min(1, t / 0.18)), -t * 1.6)
			end)
			K.sound("cast", I.to, 0.4, 1.2 + (d.k or 0) * 0.08)
		end,
		found = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			T.drop(d.n, "mark", 0.04)
			local at = I.at + UP * 0.7
			local way = K.flat(I.dir)
			-- (right through it, and out behind)
			X.line(P, at - way * 3, at + way * (7 + k), 1.3, 0.08, 0.26, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 4 })
			M.hoop(P, at + way * 1.6, way, 2.2, 0.3, 0, 0.32)
			M.hoop(P, at + way * 3.6, way, 1.5, 0.3, 0.04, 0.26)
			X.blow(P, at, 3, { R = 4.2 + k * 0.3, quiet = true, dir = way })
			X.sparks(P, at, 5, { n = 12, dir = way, spread = 34 })
			K.landSound(I, I.at, 0.5 + k * 0.05)
		end,
		gone = function(d, I)
			T.drop(d.n, "mark", 0.2)
			X.air("mote", I.at, 2, K.Q(6), I.pal.glow)
		end,
	}
	BODY.weakspot = { open = self_(3, 0.8) }

	-- ══ circler: a ring of blades ════════════════════════════════════════════
	-- put(cf, spin): its middle, and what it lies across
	local function ringOf(I: any, s: number, life: number): ({ BasePart }, (CFrame, number) -> ())
		local steel = Color3.fromRGB(196, 204, 220) -- art: polished steel
		local parts = {}
		for i = 1, 8 do
			parts[i] = T.solid({ Name = "Blade", Gem = "fang", Size = V(0.7, 1.7, 0.42) * s, CFrame = F(I.at - UP * 40), Color = steel, Material = METAL }, life)
		end
		local bars, put = hoopOf(10, 0.2 * s, I.pal.core, life, 0)
		join(parts, bars)
		return parts, function(cf: CFrame, spin: number)
			for i = 1, 8 do
				local a = i / 8 * 2 * pi + spin
				parts[i].CFrame = cf * F(cos(a) * 1.35 * s, sin(a) * 1.35 * s, 0) * A(0, 0, a - pi / 2 + 0.75)
			end
			put(cf, 1.05 * s, spin)
		end
	end
	M.ringOf = ringOf
	-- (who throws axes sends an axe, turning over and over; a spell is a ball of its own light in a ring of splinters)
	local function sentOf(I: any, s: number, life: number): ({ BasePart }, (CFrame, number) -> ())
		local kind = M.flier(I)
		if kind == "axe" then
			local list, put = M.dart(I, s * 0.95, life)
			return list, function(cf: CFrame, spin: number)
				put(cf * A(0, pi / 2, spin * 0.5))
			end
		elseif kind ~= "shard" and kind ~= "star" then
			return ringOf(I, s, life)
		end
		local parts = { T.solid({ Name = "Heart", Shape = Enum.PartType.Ball, Pal = I.pal, Size = V(1.5, 1.5, 1.5) * s, CFrame = F(I.at - UP * 40), Color = I.pal.core, Material = Enum.Material.Neon }, life) }
		for i = 1, 6 do
			parts[i + 1] = T.made(I, V(0.55, 1.6, 0.5) * s, F(I.at - UP * 40), life, "double")
		end
		local bars, put = hoopOf(10, 0.2 * s, I.pal.glow, life, 0)
		join(parts, bars)
		return parts, function(cf: CFrame, spin: number)
			parts[1].CFrame = cf
			for i = 1, 6 do
				local a = i / 6 * 2 * pi + spin * 0.35
				parts[i + 1].CFrame = cf * F(cos(a) * 1.6 * s, sin(a) * 1.6 * s, 0) * A(0, 0, a - pi / 2)
			end
			put(cf, 1.15 * s, -spin * 0.35)
		end
	end
	ON.circler = {
		go = function(d, I)
			local P = K.lookOf(I)
			local time = max(0.06, d.time or 0.3)
			local h = T.held(d, "ring")
			if not h then
				local parts, put = sentOf(I, 1.5, 9)
				h = T.stand(d, "ring", parts, 9, function(s, dt, t)
					local spin = -t * 30
					if s.own and s.since >= s.time then
						-- (round and round it, so near that it shaves it)
						s.a += dt * 11
						local mid = s.own()
						local goal = up_(I, mid, 0.62) + round(s.a) * 3.3 + UP * sin(s.a * 0.7) * 0.8
						s.at = s.at:Lerp(goal, min(1, dt * 24))
						put(look(s.at, UP + round(s.a) * 0.9), spin)
					else
						s.since += dt
						local u = min(1, s.since / s.time)
						s.at = s.from:Lerp(s.goal(), u)
						put(look(s.at, UP + V(0.5, 0, 0.5)), spin)
					end
				end)
				h.at, h.a = I.at, 0
				-- (its light runs behind it wherever it goes)
				X.tail(P, function()
					return h.at
				end, 6.8, { w = 0.9, lag = 0.2, color = I.pal.glow, color1 = I.pal.core })
			end
			local to = I.to
			h.from, h.since, h.time, h.own = h.at, 0, time, nil
			h.goal = function()
				return to
			end
			M.hoop(P, I.at + I.dir * 1.5, I.dir, 1.8, 0.24, 0, 0.24)
			if (d.k or 0) > 0 then
				X.line(P, I.at, I.to, 0.3, 0.8, 0.26, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 3 })
			end
			K.sound("cast", I.at, 0.5, 1 + (d.k or 0) * 0.1)
		end,
		round = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "ring")
			if h then
				h.own = onFoe(I.at)
				h.since = h.time
				h.a = math.atan2(h.at.Z - I.at.Z, h.at.X - I.at.X)
			end
			local own = onFoe(I.at)
			local bars, put = rim(10, 0.18, I.pal.core, 2.2, 0.2)
			T.drop(d.n, "track", 0.05)
			T.stand(d, "track", bars, d.left or 2, function(_s, _dt, t)
				put(I.ground(own()) + UP * 0.12, 3.1, -t * 4)
			end)
			tap(I, I.at + UP, 3)
			X.ring(P, I.ground(I.at), 3.6)
			K.landSound(I, I.at, 0.5)
		end,
		cut = function(_d, I)
			local P = K.lookOf(I)
			local a = rnd() * 6.3
			local way = round(a)
			X.line(P, I.at - way * 2.2 + UP * (rnd() * 2.4 - 0.4), I.at + way * 2.2 + UP * (rnd() * 2.4 - 0.4), 0.6, 0.05, 0.2, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 3 })
			nip(I, I.at, 0.9)
		end,
		back = function(d, I)
			local P = K.lookOf(I)
			local time = max(0.08, d.time or 0.3)
			local h = T.held(d, "ring")
			T.drop(d.n, "track", 0.1)
			if h then
				h.from, h.since, h.time, h.own = h.at, 0, time, nil
				h.goal = function()
					return I.caster() + UP * 0.6
				end
			end
			X.later(time, function()
				T.drop(d.n, "ring", 0.05)
				M.hoop(P, I.caster() + UP * 0.6, I.dir, 2, 0.24, 0, 0.24)
				X.sparks(P, I.caster() + UP * 0.6, 2.4, { n = 6 })
			end)
			K.sound("cast", I.at, 0.4, 1.3)
		end,
	}
	BODY.circler = { go = hand(1) }

	-- ══ taps: a light over each, and all of them at once ═════════════════════
	-- (what stays over them belongs to earlier casts: the third one takes them all down)
	local stars: { [string]: { any } } = {}
	local function shaft(I: any, at: Vector3, w: number, high: number)
		local P = K.lookOf(I)
		local g = I.ground(at)
		X.line(P, g + UP * high, g, w * 0.5, w, 0.42, { grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 2 })
		X.line(P, g + UP * high * 0.9, g, w * 0.16, w * 0.3, 0.5, { t0 = 0.03, grow = true, color = WHITE, color1 = P.hot, bright = 3 })
		for k = 1, 3 do
			M.hoop(P, g + UP * (k * 2.6 - 1.4), UP, w * (1.7 - k * 0.3), 0.36, k * 0.03, 0.22)
		end
		X.ring(P, g, w * 2.6)
	end
	ON.taps = {
		tap = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at) + I.dir * 1.8
			X.ring(P, g, 3)
			X.ring(P, g, 5, { t0 = 0.08 })
			X.sparks(P, g, 3, { n = 6 })
			if d.to then
				-- (it runs to them through the floor)
				local b = I.ground(I.to)
				local was, n = g, 6
				local side = K.flat(b - g):Cross(UP)
				for i = 1, n do
					local p = g:Lerp(b, i / n) + side * (if i == n then 0 elseif i % 2 == 0 then 0.8 else -0.8) + UP * 0.12
					X.line(P, was, p, 0.42, 0.42, 0.34, { t0 = i * 0.018, color = P.hot, color1 = P.hue, bright = 2 })
					was = p
				end
			end
			K.sound("cast", I.at, 0.5, 0.9 + (d.k or 1) * 0.12)
		end,
		light = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			shaft(I, I.at, 1.7, 22)
			nip(I, up_(I, I.at, 0.7), 1.3)
			K.landSound(I, I.at, 0.5)
			-- (and a small star of it stays over its head)
			local id = tostring(d.player)
			stars[id] = stars[id] or {}
			table.insert(stars[id], d.n)
			local own = onFoe(I.at)
			local left = d.left or 5
			local parts = {}
			for i = 1, 4 do
				parts[i] = T.made(I, V(0.5, 1.7, 0.5), F(I.at), left + 0.3, "double")
			end
			local heart = orb(I, 0.7, left + 0.3, P.hot)
			parts[5] = heart
			local bars, put = hoopOf(8, 0.14, P.hue, left + 0.3, 0)
			join(parts, bars)
			T.stand(d, "star", parts, left, function(s, _dt, t)
				local at = own() + UP * (2.6 + sin(t * 2.4 + k) * 0.25)
				local cf = look(at, K.flat(I.caster() - at)) * A(0, 0, t * 0.8)
				for i = 1, 4 do
					local a = i / 4 * 2 * pi
					local off = V(cos(a), sin(a), 0) * 1.1 * out(min(1, t / 0.2))
					s.parts[i].CFrame = cf * F(off) * A(0, 0, a - pi / 2)
				end
				heart.CFrame = cf
				put(cf, 1.7, -t)
			end)
		end,
		chord = function(d, I)
			local P = K.lookOf(I)
			local id = tostring(d.player)
			for _, n in stars[id] or {} do
				T.drop(n, "star", 0.12)
			end
			stars[id] = nil
			for i, at in I.targets do
				if i > 4 then
					break
				end
				shaft(I, at, 3.2, 34)
				X.blow(P, up_(I, at, 0.7), 3, { R = I.radius, quiet = true })
				X.dust(P, I.ground(at), 4, { n = 5 })
				local b = I.targets[i % #I.targets + 1]
				if b and #I.targets > 1 then
					local a_, b_ = I.ground(at) + UP * 0.14, I.ground(b) + UP * 0.14
					X.line(P, a_, b_, 0.6, 0.6, 0.6, { grow = true, color = P.hot, color1 = P.hue, bright = 2 })
				end
			end
			K.landSound(I, I.at, 0.8)
		end,
	}
	BODY.taps = { tap = self_(2.4, 0.7) }

	-- ══ kneel: a crown that weighs, and the sceptre ══════════════════════════
	-- put(foot, tall): it stands there, its head up
	local function sceptreOf(I: any, tall: number, life: number): ({ BasePart }, (CFrame) -> ())
		local P = K.lookOf(I)
		local gold = Color3.fromRGB(232, 178, 74) -- art: a king's gold
		local s = tall / 12
		local parts = {}
		local far = F(I.at - UP * 60)
		parts[1] = T.solid({ Name = "Shaft", Gem = "double", Size = V(1.1 * s, tall * 0.86, 1.1 * s), CFrame = far, Color = gold, Material = METAL }, life)
		for i = 1, 6 do
			parts[1 + i] = T.solid({ Name = "Prong", Gem = "fang", Size = V(1 * s, 3 * s, 0.6 * s), CFrame = far, Color = gold, Material = METAL }, life)
		end
		parts[8] = T.solid({ Name = "Foot", Gem = "boulder", Size = V(1.5, 1.2, 1.5) * s, CFrame = far, Color = gold, Material = METAL }, life)
		local heart = orb(I, 1.9 * s, life, P.hot)
		K.light(heart, P.hue, 16, 2)
		parts[9] = heart
		local bars, put = hoopOf(10, 0.22 * s, P.hot, life, 0)
		join(parts, bars)
		return parts, function(cf: CFrame)
			parts[1].CFrame = cf * F(0, tall * 0.43, 0)
			parts[8].CFrame = cf * F(0, 0.3 * s, 0)
			local top = cf * F(0, tall * 0.86, 0)
			for i = 1, 6 do
				local a = i / 6 * 2 * pi
				parts[1 + i].CFrame = top * A(0, a, 0) * F(0, 0.8 * s, 1.35 * s) * A(-0.35, 0, 0)
			end
			heart.CFrame = top * F(0, 1.5 * s, 0)
			put(top * F(0, -0.6 * s, 0) * A(pi / 2, 0, 0), 1.5 * s, 0)
		end
	end
	M.sceptreOf = sceptreOf
	ON.kneel = {
		-- the great sceptre hangs in the air beside you, and leans where you point
		raise = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3
			local parts, put = sceptreOf(I, 9, left)
			local h
			h = T.stand(d, "sceptre", parts, left, function(s, dt, t)
				local cf = stance(I)
				s.lean += (s.goal - s.lean) * min(1, dt * 9)
				s.goal = max(0.25, s.goal - dt * 1.6)
				local come = out(min(1, t / 0.25))
				put(cf * F(2.8, -2.4 + (1 - come) * -4 + sin(t * 2.6) * 0.15, 0.6) * A(-s.lean, 0, 0))
			end)
			h.lean, h.goal = 0, 0.25
			X.ring(P, I.ground(I.at), 4)
			K.sound("cast", I.at, 0.5, 0.8)
		end,
		kneel = function(d, I)
			local P = K.lookOf(I)
			local k, left = d.k or 1, d.left or 3
			local h = T.held(d, "sceptre")
			if h then
				h.goal = 1.1
			end
			local own = onFoe(I.to)
			-- (what it points with)
			X.line(P, (stance(I) * F(2.8, 5.4, -3)).Position, I.to + UP, 0.7, 0.1, 0.26, { grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 2.4 })
			-- (a crown comes down on it, and weighs; it goes down under it)
			local parts = {}
			for i = 1, 6 do
				parts[i] = T.made(I, V(0.7, 1.7, 0.5), F(I.to), left + 0.4, "fang")
			end
			local bars, put = hoopOf(10, 0.26, P.hot, left + 0.4, 0)
			join(parts, bars)
			local low, putLow = rim(12, 0.22, P.hue, left + 0.4, 0.05)
			join(parts, low)
			T.stand(d, "crown" .. k, parts, left + 0.2, function(s, _dt, t)
				local at = own()
				local press = out(min(1, t / 0.2))
				local top = at + UP * (6 - 4.2 * press + sin(t * 3 + k) * 0.08)
				for i = 1, 6 do
					local a = i / 6 * 2 * pi + t * 0.5
					s.parts[i].CFrame = look(top + round(a) * 1.7 + UP * 0.7, UP + round(a) * 0.25) * LAY
				end
				put(F(top) * A(pi / 2, 0, 0), 1.7, t * 0.5)
				putLow(I.ground(at) + UP * 0.12, 3.2 - press * 0.6, -t * 0.7)
			end)
			for i = 1, 4 do
				local w = round(i * 1.57 + 0.6) * 1.5
				X.line(P, I.to + w + UP * 11, I.ground(I.to) + w, 0.5, 0.16, 0.36, { t0 = i * 0.02, grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 1.8 })
			end
			X.ring(P, I.ground(I.to), 4)
			X.dust(P, I.ground(I.to), 3, { n = 5 })
			K.landSound(I, I.to, 0.45)
		end,
		fall = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.36
			local g = I.ground(I.at)
			T.drop(d.n, "sceptre", 0.1)
			local parts, put = sceptreOf(I, 24, time + 1.3)
			T.stand(d, "great", parts, time + 1.2, function(s, _dt, t)
				local u = min(1, t / time)
				put(F(g + UP * (34 * (1 - u * u * u) - 0.6 * u)) * A(0, 0.4, 0))
				local gone = clamp((t - time - 0.75) / 0.4, 0, 1)
				if gone > 0 then
					for _, p in s.parts do
						p.Transparency = gone
					end
				end
			end)
			X.mark(P, g, I.radius, time + 0.05)
			K.sound("cast", I.at, 0.6, 0.6)
		end,
		crash = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 1
			for j = 1, 6 do
				T.drop(d.n, "crown" .. j, 0.12)
			end
			T.land(I, I.at, r, 0.7 + k * 0.1)
			X.shockwall(P, g, r, { h = 1.6 })
			X.ring(P, g, r * 1.15)
			X.dust(P, g, r, { n = 8 })
			K.debrisAt(I, g, 4 + k)
			for i, at in I.targets do
				if i <= 3 then
					nip(I, up_(I, at, 0.6), 1.4)
				end
			end
		end,
	}
	BODY.kneel = { raise = self_(2.6, 0.7) }

	-- ══ turnover: a glass of sand ════════════════════════════════════════════
	local SAND, DUNE = Color3.fromRGB(246, 206, 120), Color3.fromRGB(196, 150, 84) -- art: sand, lit and lying
	ON.turnover = {
		stand = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left, time = d.left or 3, d.time or 2.6
			local R, tall = min(I.radius * 0.78, 8), 17
			local parts = {}
			local glass = Color3.fromRGB(226, 240, 255) -- art: glass
			-- (its two ends and its waist, and six ribs that bend in from end to end)
			local ends = {}
			for j = 1, 2 do
				local bars, put = hoopOf(14, 0.5, P.hue, left + 0.8, 0)
				ends[j] = put
				join(parts, bars)
			end
			local waist, putWaist = hoopOf(6, 0.34, P.hot, left + 0.8, 0)
			join(parts, waist)
			local ribs = {}
			for i = 1, 6 do
				ribs[i] = {}
				for j = 1, 6 do
					local b = T.bar(g, g + UP, 0.24, glass, left + 0.8, NEON, 0.12)
					ribs[i][j] = b
					table.insert(parts, b)
				end
			end
			-- (what is still up there, and what lies on them down here)
			local up = {}
			for i = 1, 5 do
				up[i] = T.solid({ Name = "Sand", Gem = "boulder", Size = V(3, 3, 3), CFrame = F(g - UP * 40), Color = SAND, Material = Enum.Material.Slate }, left + 0.8)
				table.insert(parts, up[i])
			end
			local heap = {}
			for i = 1, 9 do
				heap[i] = T.solid({ Name = "Dune", Gem = "boulder", Size = V(3.4, 1.6, 3.4), CFrame = F(g - UP * 40), Color = if i % 2 == 0 then SAND else DUNE, Material = Enum.Material.Slate }, left + 0.8)
				table.insert(parts, heap[i])
			end
			local mid = g + UP * tall / 2
			local base = look(mid, K.flat(I.dir))
			local h
			h = T.stand(d, "glass", parts, left + 0.6, function(s, dt, t)
				local come = out(min(1, t / 0.3))
				if s.turning then
					s.spin = min(1, s.spin + dt / 0.3)
				end
				local a = s.spin * s.spin * (3 - 2 * s.spin) * pi
				local cf = base * A(0, 0, a)
				local function at(q: number, y: number, r: number): Vector3
					return (cf * F(cos(q) * r, y, sin(q) * r)).Position
				end
				local H2 = tall / 2 * come
				ends[1](cf * F(0, H2, 0) * A(pi / 2, 0, 0), R * come, 0)
				ends[2](cf * F(0, -H2, 0) * A(pi / 2, 0, 0), R * come, 0)
				putWaist(cf * A(pi / 2, 0, 0), 0.9, t)
				for i = 1, 6 do
					local q = i / 6 * 2 * pi + 0.3
					for j = 1, 6 do
						-- (from its lower end up: wide, narrow, wide)
						local y0, y1 = -1 + (j - 1) / 3, -1 + j / 3
						local function wide(y: number): number
							local w = math.abs(y)
							return 0.9 + (R - 0.9) * (1 - (1 - w) ^ 2.2)
						end
						T.layBar(ribs[i][j], at(q, y0 * H2, wide(y0) * come), at(q, y1 * H2, wide(y1) * come))
					end
				end
				-- (sand: it sinks above as it rises below)
				s.ran += (s.goal - s.ran) * min(1, dt * 6)
				local full = 1 - s.ran
				for i, p in up do
					local q = i * 2.51
					local r = R * 0.42 * (0.3 + 0.7 * full) * (if i == 1 then 0 else 1)
					local size = (1.5 + 2.6 * full) * come * (if s.turning then 1.25 else 1)
					p.Size = V(size, size * 0.9, size)
					p.CFrame = F((base * F(cos(q) * r, 1.6 + 3 * full, sin(q) * r)).Position) * A(q, i, 0)
					p.Transparency = if full < 0.06 or s.empty then 1 else 0
				end
				for i, p in heap do
					local q = i * 2.4
					local r = R * 0.72 * math.sqrt((i - 0.5) / 9)
					local high = (0.5 + 2.4 * s.ran) * (1 - r / R * 0.6)
					p.Size = V(R * 0.55, max(0.6, high * 1.5), R * 0.55)
					p.CFrame = F(g + round(q) * r + UP * (high * 0.45 - 0.6)) * A(0, q, 0)
				end
				-- (the thread of it, down on their heads)
				s.next -= dt
				if s.next <= 0 and s.ran < 0.97 and not s.turning and t > 0.2 then
					s.next = math.max(s.next + 0.07, 0)
					local o = round(rnd() * 6.3) * rnd() * 0.5
					X.line(P, mid + o, g + o * 5 + UP, 0.7, 1, 0.24, { grow = true, fold = true, color = SAND, color1 = DUNE, bright = 1.3 })
				end
			end)
			h.ran, h.goal, h.spin, h.next, h.turning = 0, 0.05, 0, 0, false
			X.ring(P, g, R)
			X.dust(P, g, R, { n = 6 })
			K.landSound(I, I.at, 0.4)
			local _ = time
		end,
		sand = function(d, I)
			local h = T.held(d, "glass")
			if h then
				h.goal = d.k or h.goal
			end
			for i, at in I.targets do
				if i <= 3 then
					X.dust(K.lookOf(I), I.ground(at) + UP * 1.5, 2.2, { n = 3 })
				end
			end
		end,
		turn = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "glass")
			if h then
				h.turning = true
			end
			local mid = I.ground(I.at) + UP * 8.5
			local across = K.flat(I.dir)
			for i = 1, 3 do
				M.hoop(P, mid, across, 5 + i * 1.6, 0.34, i * 0.05, 0.4)
			end
			K.sound("cast", I.at, 0.6, 0.7)
		end,
		-- all of it at once: a pillar of sand, and a dune thrown up round it
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 0.5
			local h = T.held(d, "glass")
			if h then
				h.empty = true
			end
			T.drop(d.n, "glass", 0.3)
			T.land(I, I.at, r, 0.5 + 0.5 * k)
			for i = 1, K.Q(12) do
				local o = round(i * 2.4) * (i % 4) * 1.2
				X.line(P, g + o * 0.4 + UP * (15 + i % 2 * 3), g + o, 1.4 + k, 3 + k * 1.6, 0.55, { t0 = i * 0.012, grow = true, fold = true, linger = 0.1, color = SAND, color1 = DUNE, bright = 1.4 })
			end
			crown(I, g, r * 0.75, 3 + 3 * k, K.Q(11))
			X.ring(P, g, r)
			X.shockwall(P, g, r, { h = 1.4 + k })
			X.dust(P, g, r, { n = 14 })
			K.debrisAt(I, g, 5 + math.floor(4 * k))
			for i, at in I.targets do
				if i <= 4 then
					nip(I, up_(I, at, 0.6), 1.4)
				end
			end
			K.landSound(I, I.at, 0.6 + 0.4 * k)
		end,
		gone = function(d, I)
			T.drop(d.n, "glass", 0.5)
			X.dust(K.lookOf(I), I.ground(I.at), 5, { n = 6 })
		end,
	}
	BODY.turnover = { stand = hand(1) }
	local _ = BLACK
end
