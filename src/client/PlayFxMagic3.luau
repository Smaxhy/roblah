--[[
	PLAYS OF SHOT AND SPELL, DRAWN: the third part (BitLeveling, ORIGINAL). server/HunterLive/PlaysMagic3
	does them. Installed by client/PlayFxMagic, with what that one and the second made for all of them (M).

	What each is, in one picture: a stream with arrows of water in it; the floor in pieces in the air; you, see
	through, with yourself behind you; a thread of fire that goes white; a black cloud; two blades that shut.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random
	local round, out, look, stood, orb, nip, tap, self_, hand, floorOf = M.round, M.out, M.look, M.stood, M.orb, M.nip, M.tap, M.self_, M.hand, M.floorOf
	local onFoe, stance = M.onFoe, M.stance

	-- ══ what these share ══════════════════════════════════════════════════════
	-- a gem whose length runs from one point to another
	local function span(p: BasePart, a: Vector3, b: Vector3, w: number, thick: number?)
		local way = b - a
		local L = way.Magnitude
		p.Size = V(w, max(0.2, L), thick or w)
		p.CFrame = look((a + b) / 2, if L > 0.01 then way else UP) * LAY
	end
	M.span = span
	-- a piece of the floor itself, in its own colour
	local function stone(I: any, size: Vector3, cf: CFrame, life: number, kind: string?): BasePart
		return T.solid({ Name = "Slab", Gem = kind or "slabA", Size = size, CFrame = cf, Color = X.floorColor(I.at):Lerp(BLACK, 0.18 + rnd() * 0.25), Material = Enum.Material.Slate }, life)
	end
	M.stone = stone
	-- a ring that lies on the floor and can grow or shrink: n bars, laid out again as often as you like
	local function rim(n: number, w: number, color: Color3, life: number, tr: number?): ({ BasePart }, (Vector3, number, number?) -> ())
		local parts = {}
		for i = 1, n do
			parts[i] = T.bar(V(0, -60, 0), V(0, -60, 1), w, color, life, NEON, tr or 0.1)
		end
		return parts, function(g: Vector3, r: number, spin: number?)
			for i, p in parts do
				local a, b = i / n * 2 * pi + (spin or 0), (i + 0.62) / n * 2 * pi + (spin or 0)
				T.layBar(p, g + round(a) * r, g + round(b) * r)
			end
		end
	end
	M.rim = rim
	-- thrown up all round in a crown, and down again
	local function crown(I: any, g: Vector3, r: number, tall: number, n: number, gem: string?)
		for i = 1, n do
			local way = round((i + rnd() * 0.3) / n * 2 * pi)
			local h = tall * (0.75 + (i % 3) * 0.2)
			local p = T.made(I, V(h * 0.26, h, h * 0.2), stood(g + way * r * 0.25 - UP * h, h, way * 0.25), 0.72, gem or "double")
			K.tween(p, 0.17, { CFrame = stood(g + way * r * 0.62, h, way * 0.75) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.34, { CFrame = stood(g + way * r - UP * h * 0.9, h, way * 1.5), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.22)
		end
	end
	M.crown = crown
	local LOOSE = { water = "drop", wind = "leaf", fire = "ember", frost = "flake", venom = "bubble", life = "leaf", earth = "chip", holy = "mote", mana = "mote", void = "mote", lightning = "spark", sound = "mote", physical = "spark" }
	local function loose(I: any, g: Vector3, r: number, n: number)
		X.air(LOOSE[I.el or ""] or "mote", g, r, K.Q(n), I.pal.core)
	end
	M.loose = loose

	-- ══ current: a stream ════════════════════════════════════════════════════
	ON.current = {
		flow = function(d, I)
			local P = K.lookOf(I)
			local a, b = I.ground(I.at), I.ground(I.to)
			local dir, len = K.flat(b - a), max(4, (b - a).Magnitude)
			local side = V(-dir.Z, 0, dir.X)
			local w, left = d.width or 5, d.left or 3
			local wet = d.form == "lash"
			local n = K.Q(14)
			local parts = {}
			-- (arrows of it, one behind another, all going the way it runs)
			for i = 1, n * 2 do
				parts[i] = T.made(I, V(1, w, 0.5), F(a - UP * 40), left, if wet then "double" else "petal")
			end
			local banks = {}
			for k = -1, 1, 2 do
				local p = T.bar(a, a + dir, 0.26, I.pal.glow, left, NEON, 0.15)
				banks[k] = p
				table.insert(parts, p)
			end
			local h
			h = T.stand(d, "stream", parts, left + 0.2, function(s, dt, t)
				local open = out(min(1, t / 0.34)) * len
				s.fast += (s.way * s.speed - s.fast) * min(1, dt * 10)
				s.run += dt * s.fast
				local ahead = if s.fast < 0 then -1 else 1
				for i = 1, n do
					local u = (i / n * len + s.run) % len
					local k = if u > open then 0.02 else clamp(min(u / 4, (len - u) / 4), 0.05, 1)
					local mid = a + dir * u + V(0, 0.4 + 0.3 * sin(u * 0.8 + t * 5), 0)
					local nose = mid + dir * ahead * 2.1 * k + V(0, 0.7 * k, 0)
					for j = 0, 1 do
						local out_ = side * (j * 2 - 1) * w * 0.92 * k
						span(s.parts[i * 2 - j], nose, mid + out_ - dir * ahead * 1.7 * k, (if wet then 1.35 else 1.6) * k, (if wet then 0.9 else 0.4) * k)
					end
				end
				for k = -1, 1, 2 do
					T.layBar(banks[k], a + side * k * w + V(0, 0.12, 0), a + dir * open + side * k * w + V(0, 0.12, 0))
				end
				s.next -= dt
				if s.next <= 0 then
					s.next = 0.08
					local from = a + dir * rnd() * max(1, open - 7) + side * (rnd() - 0.5) * 1.8 * w + V(0, 0.5 + rnd() * 1.1, 0)
					X.line(P, if ahead > 0 then from else from + dir * 7, if ahead > 0 then from + dir * 7 else from, 0.08, 0.5, 0.36, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core })
				end
			end)
			h.run, h.way, h.speed, h.fast, h.next = 0, 1, if wet then 17 else 22, 17, 0
			-- (its first wave, standing up as it goes)
			for i = -2, 2 do
				local x = side * i * w * 0.44
				local tall = 4.6 - math.abs(i) * 0.8
				local from, to = a + x + dir * 2 - UP * 2, b + x - dir * 2
				local p = T.made(I, V(2.2, tall, 1), stood(from, tall, dir * 0.4), 0.8, if wet then "double" else "petal")
				K.tween(p, 0.34, { CFrame = stood(to, tall, dir * 0.9) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.25, { CFrame = stood(to + dir * 1.5 - UP * tall, tall, dir * 1.4), Transparency = 1 }, nil, nil, 0.34)
			end
			X.dust(P, a + dir * 3, 5, { n = 5 })
			X.later(0.32, function()
				loose(I, b, w, 12)
				X.ring(P, b, w)
			end)
			K.sound("cast", I.at, 0.5, 1)
		end,
		turn = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "stream")
			if h then
				h.way, h.speed = -1, 52
			end
			-- (it stands up at its far end, and comes back over everything)
			local a, b = I.ground(I.at), I.ground(I.to)
			local dir = K.flat(b - a)
			local side = V(-dir.Z, 0, dir.X)
			local w, time = d.width or 5, 0.82
			for row = 0, 1 do
				for i = -2, 2 do
					local x = side * i * w * 0.46
					local tall = (8.4 - math.abs(i) * 1.3) * (1 - row * 0.32)
					local from = a + x + dir * (row * 2.6) - UP * tall
					local p = T.made(I, V(3, tall, 1.1), stood(from, tall, dir * 0.1), time + 0.4, if d.form == "lash" then "double" else "petal")
					K.tween(p, 0.14, { CFrame = stood(from + UP * tall, tall, dir * 0.15) }, Enum.EasingStyle.Quad)
					K.tween(p, time - 0.14, { CFrame = stood(b + x + dir * (row * 2.6 - 3), tall, dir * 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.14)
					K.tween(p, 0.2, { Transparency = 1 }, nil, nil, time)
				end
			end
			-- (foam along its top)
			X.tail(P, function(t)
				local u = min(1, t / time)
				return a:Lerp(b, u * u) + side * sin(t * 30) * w * 0.8 + V(0, 7.2, 0)
			end, time, { w = 0.7, lag = 0.12, color = I.pal.glow })
			for k = -1, 1, 2 do
				X.tail(P, function(t)
					local u = min(1, t / time)
					return a:Lerp(b, u * u) + side * k * w + V(0, 3.4, 0)
				end, time, { w = 0.8, lag = 0.2 })
			end
			X.ring(P, a, w * 1.3, { inward = true })
			K.sound("cast", I.at, 0.55, 0.8)
		end,
		crash = function(d, I)
			local g = floorOf(I, I.at)
			T.drop(d.n, "stream", 0.3)
			T.land(I, I.at, I.radius, 1)
			crown(I, g, I.radius, 5.5, K.Q(11), if d.form == "lash" then "double" else "petal")
			loose(I, g + UP * 2, I.radius * 0.7, 18)
		end,
		bite = function(_d, I)
			for i, at in I.targets do
				if i <= 4 then
					nip(I, at, 1)
					loose(I, I.ground(at) + UP, 1.6, 4)
				end
			end
		end,
	}
	BODY.current = { flow = hand(0.9) }

	-- ══ upturn: the floor in pieces in the air ════════════════════════════════
	ON.upturn = {
		-- (the wind falls on them before it throws them up)
		weigh = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			for i = 1, K.Q(9) do
				local at = g + round(i * 2.4) * r * math.sqrt(i / 9) * 0.9
				X.line(P, at + UP * 13, at, 0.05, 0.45, 0.3, { t0 = i * 0.02, grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2.5 })
			end
			X.later(0.12, function()
				X.ring(P, g, r)
				X.dust(P, g, r * 0.8, { n = 8 })
			end)
			T.stand(d, "edge", T.edge(I, I.at, r, 0.5), 0.5)
			K.sound("cast", I.at, 0.5, 0.7)
		end,
		rise = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local left, top = d.left or 1.5, d.time or 0.95
			local all = d.form == "all"
			local high = if all then 15 else 11
			local n = K.Q(if all then 24 else 10)
			local parts, seat = {}, {}
			for i = 1, n do
				local far = r * math.sqrt((i - 0.4) / n) * 0.94
				local s = (if all then 2.5 else 1.5) * (0.6 + rnd() * 0.75)
				local lump = i % 3 == 0
				parts[i] = stone(I, if lump then V(s, s * 0.9, s) else V(s * 1.1, s * 1.5, s * 0.5), F(g - UP * 5), left + 0.8, if lump then "boulder" else (if i % 3 == 1 then "slabA" else "slabB"))
				seat[i] = { at = g + round(i * 2.4) * far, up = high * (0.2 + rnd() * 0.75), lean = A(rnd() * 0.9 - 0.45, rnd() * 6, rnd() * 0.9 - 0.45), spin = (rnd() - 0.5) * 1.6, late = if all then far / r * 0.7 else far / r * 0.15 }
			end
			-- two rings: one lies still, one comes in on it. When they meet is the moment
			local still, setStill = rim(if all then 16 else 10, 0.22, I.pal.core, left, 0.25)
			local shut, setShut = rim(if all then 20 else 12, 0.4, I.pal.glow, left, 0)
			setStill(g + UP * 0.12, r * 0.36)
			T.stand(d, "rings", still, left + 0.1)
			T.stand(d, "shut", shut, left + 0.1, function(s, _dt, t)
				local k = min(1, t / top)
				setShut(g + UP * 0.2, r * (1.25 - 0.89 * k), t * 0.5)
				if k >= 1 and not s.rang then
					s.rang = true
					X.ring(P, g, r * 0.55)
					for _, p in s.parts do
						p.Color = WHITE:Lerp(I.pal.glow, 0.25)
					end
				end
			end)
			T.stand(d, "up", parts, left + 0.9, function(h, _dt, t)
				for i, p in h.parts do
					local s = seat[i]
					local u = max(0, t - s.late)
					if h.fell then
						local k = min(1, (t - h.fell) / 0.16)
						p.CFrame = F(s.at + UP * (s.y or 0) * (1 - k * k)) * s.now
					else
						s.y = s.up * out(min(1, u / (if all then top else 0.6))) + sin(t * 2.4 + i) * 0.3
						s.now = s.lean * A(u * s.spin * 0.6, u * s.spin, 0)
						p.CFrame = F(s.at + UP * (s.y - (if u <= 0 then 3 else 0))) * s.now
					end
				end
			end)
			-- (light where it was torn out, and threads up to each of them)
			X.cool(P, g, r * 0.55, left * 0.7, { flat = true })
			X.dust(P, g, r * 0.7, { n = 7 })
			X.ring(P, g, r)
			for i, at in I.targets do
				if i <= 5 then
					for j = 1, 3 do
						local x = round(i + j * 2.1) * 1.2
						X.line(P, I.ground(at) + x, I.ground(at) + x * 0.4 + UP * (high + 1), 0.5, 0.05, 0.9, { grow = true, linger = true, t0 = j * 0.05, color = I.pal.core, color1 = I.pal.glow })
					end
				end
			end
			for i = 1, K.Q(if all then 12 else 6) do
				local at = g + round(i * 2.4) * r * math.sqrt(i / 12)
				X.line(P, at, at + UP * (3 + rnd() * high * 0.7), 0.24, 0.02, 0.8, { t0 = rnd() * 0.5, grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core })
			end
			K.sound("cast", I.at, 0.5, 1.1)
		end,
		join = function(_d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.4)
			local me = I.ground(I.caster())
			for i = 1, 3 do
				X.tail(P, function(t)
					local k = min(1, t / 0.3)
					return me + round(i * 2.1 + t * 14) * (3 - k) + UP * k * 15
				end, 0.34, { w = 0.9, lag = 0.2 })
			end
			X.ring(P, me, 5)
			K.sound("cast", I.at, 0.5, 1.4)
		end,
		down = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local h = T.held(d, "up")
			if h then
				h.fell = h.t
			end
			T.drop(d.n, "shut", 0.05)
			T.drop(d.n, "rings", 0.05)
			for i = 1, K.Q(if d.form == "all" then 16 else 8) do
				local at = g + round(i * 2.4) * r * math.sqrt(i / 16) * 0.95
				X.line(P, at + UP * 13, at, 0.08, if d.good then 0.6 else 0.4, 0.24, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 3 })
			end
			if d.form == "wind" then
				-- (a wheel of wind comes down with you)
				local parts, put = M.moon(I, 0.4, r * 0.28)
				T.stand(d, "wheel", parts, 0.4, function(s, _dt, t)
					local k = min(1, t / 0.16)
					put(F(g + UP * (14 * (1 - k * k) + 0.8)) * A(0, t * 22, 0))
					if k >= 1 then
						for _, p in s.parts do
							p.Transparency = clamp((t - 0.16) * 7, 0, 1)
						end
					end
				end)
			end
		end,
		land = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "up", 0.5)
			T.land(I, I.at, r, if d.good then 1.15 else 0.75)
			K.debrisAt(I, g, if d.good then 8 else 4)
			if d.good then
				crown(I, g, r, 4.4, K.Q(10))
				X.ring(P, g, r * 1.35, { t0 = 0.06 })
			end
			for i, at in I.targets do
				if i <= 4 then
					X.sparks(P, at, 3, { n = 5 })
				end
			end
		end,
	}
	BODY.upturn = { rise = hand(0.8), weigh = hand(0.8) }

	-- ══ phase: half out of the world ═════════════════════════════════════════
	-- the shape of a Hunter, a little bigger than one: worn over whoever is half out of the world
	local SHELL = {
		{ V(2.2, 2.15, 1.2), F(0, 0, 0) }, { V(1.35, 1.3, 1.3), F(0, 1.55, 0) }, { V(1.15, 2.15, 1.15), F(-1.5, 0, 0) },
		{ V(1.15, 2.15, 1.15), F(1.5, 0, 0) }, { V(1.15, 2.1, 1.15), F(-0.5, -2, 0) }, { V(1.15, 2.1, 1.15), F(0.5, -2, 0) },
	}
	-- a tear in the air: two tall blades of light that part
	local function tear(I: any, at: Vector3, way: Vector3, tall: number, closes: boolean)
		local side = V(-way.Z, 0, way.X)
		for k = -1, 1, 2 do
			local p = T.made(I, V(1, tall, 0.4), F(at + side * k * (if closes then 2.4 else 0.2)), 0.5, "double")
			K.tween(p, 0.22, { CFrame = F(at + side * k * (if closes then 0.1 else 2)), Size = V(if closes then 0.3 else 0.7, tall * 1.15, 0.3) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.22, { Transparency = 1 }, nil, nil, 0.2)
		end
		X.cut(K.lookOf(I), at, UP, tall * 0.55, 0.7, 0.34)
	end
	ON.phase = {
		out = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 2.4
			tear(I, I.at, I.dir, 7, false)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.6)
			K.ghost(look(I.at:Lerp(I.to, 0.5), I.dir), I.pal.core, 0.45)
			for y = -1, 1 do
				X.line(P, I.at + V(0, y * 1.5, 0), I.to + V(0, y * 1.5, 0), 0.2, 1.2, 0.36, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
			end
			local parts = {}
			for _, g in SHELL do
				table.insert(parts, T.solid({ Name = "Figure", Size = g[1], CFrame = F(I.to), Color = I.pal.core, Material = Enum.Material.ForceField, Transparency = 0.1 }, left))
			end
			local rimParts, setRim = rim(9, 0.2, I.pal.glow, left, 0.2)
			T.stand(d, "shell", parts, left + 0.05, function(h, dt, t)
				local cf = stance(I)
				for i, p in h.parts do
					p.CFrame = cf * SHELL[i][2] * F(sin(t * 31 + i) * 0.05, 0, 0)
				end
				h.next = (h.next or 0) - dt
				-- (you were there, and there, and there)
				local at = cf.Position
				if h.next <= 0 and (h.was == nil or (at - h.was).Magnitude > 1.6) then
					h.next = 0.09
					K.ghost(cf, if (h.n or 0) % 2 == 0 then I.pal.core else I.pal.glow, 0.42)
					if h.was then
						X.line(P, h.was, at, 0.3, 1.5, 0.4, { fold = true, color = I.pal.core, color1 = I.pal.glow, tr = 0.2 })
					end
					h.was, h.n = at, (h.n or 0) + 1
				end
			end)
			T.stand(d, "rim", rimParts, left + 0.05, function(_h, _dt, t)
				-- (how far the burst will reach, closing as the time runs out)
				setRim(I.ground(I.caster()) + UP * 0.1, I.radius * (0.35 + 0.65 * max(0, 1 - t / left)), t * 1.4)
			end)
			K.sound("cast", I.at, 0.5, 1.3)
		end,
		cut = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 3 then
					local way = (I.dir + round(i * 2) * 0.5).Unit
					X.cut(P, at + V(0, 0.8, 0), way, 3.2, 0.8, 0.36)
					X.cut(P, at + V(0, 0.8, 0), (I.right + UP * 0.5).Unit, 2.4, 0.5, 0.3, { t0 = 0.06 })
					nip(I, at, 1.2)
				end
			end
		end,
		back = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "shell", 0.12)
			T.drop(d.n, "rim", 0.1)
			local g = I.ground(I.at)
			tear(I, I.at, I.dir, 7, true)
			-- (the pieces of you come in from all sides, and out goes the air)
			for i = 1, K.Q(8) do
				local way = round(i / 8 * 2 * pi)
				local p = T.made(I, V(0.8, 2.6, 0.6), look(I.at + way * 5, -way) * LAY, 0.45, "double")
				K.tween(p, 0.12, { CFrame = look(I.at + way * 0.8, -way) * LAY }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.tween(p, 0.26, { CFrame = look(I.at + way * I.radius, way) * LAY, Transparency = 1 }, Enum.EasingStyle.Quad, nil, 0.13)
			end
			X.later(0.12, function()
				T.land(I, I.at, I.radius, 0.8)
				X.ring(P, g, I.radius * 1.15)
			end)
			K.sound("cast", I.at, 0.5, 0.9)
		end,
	}
	BODY.phase = { out = self_(3, 0.7) }

	-- ══ burnin: a thread of fire that goes white ══════════════════════════════
	-- its colour by its heat, whatever it is made of: its own, then pale, then white
	local function heated(I: any, k: number): Color3
		return if k < 0.5 then I.pal.core:Lerp(I.pal.glow, k * 2) else I.pal.glow:Lerp(WHITE, (k - 0.5) * 1.7)
	end
	ON.burnin = {
		lit = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 1.9
			local parts = {}
			for i, x in { { 0.55, 0.5 }, { 0.2, 1 } } do
				parts[i] = T.solid({ Name = "Tube", Shape = Enum.PartType.Cylinder, Size = V(4, 0.4, 0.4), CFrame = F(I.at - UP * 50), Color = if i == 1 then I.pal.core else I.pal.glow, Material = NEON, Transparency = x[1] }, left)
			end
			local ball = orb(I, 1, left)
			table.insert(parts, ball)
			K.light(ball, I.pal.glow, 16, 1.6)
			-- (ten coals round the place it burns: one lights with every tenth of the way)
			for _ = 1, 8 do
				table.insert(parts, T.made(I, V(0.7, 1.7, 0.7), F(I.at - UP * 50), left, "double"))
			end
			local h
			h = T.stand(d, "beam", parts, left, function(s, dt, t)
				s.k += (s.want - s.k) * min(1, dt * 9)
				local cf = stance(I)
				local from = (cf * F(1.4, 0.4, -1.6)).Position
				local goal = s.put and s.put() + V(0, 0.6, 0) or s.to
				s.at = if s.at then s.at:Lerp(goal, min(1, dt * 16)) else goal
				local c = heated(I, s.k)
				local wide = 0.35 + s.k * 1.15 + sin(t * 40) * 0.07 * (1 + s.k)
				for i = 1, 2 do
					local p = s.parts[i]
					local w = wide * (if i == 1 then 1 else 0.45)
					p.Size = V(p.Size.X, w, w)
					T.layBar(p, from, s.at)
					p.Color = if i == 1 then c else c:Lerp(WHITE, 0.5)
				end
				local b = 1 + s.k * 2 + sin(t * 30) * 0.15
				ball.Size, ball.CFrame, ball.Color = V(b, b, b), F(s.at), c:Lerp(WHITE, 0.3)
				for i = 1, 8 do
					local p = s.parts[i + 3]
					local on = s.k * 8.2 >= i
					local a = i / 8 * 2 * pi + t * 1.6
					local r = 3.4 - s.k * 1
					p.CFrame = if on then look(s.at + round(a) * r + UP * 0.6, round(a) * -1 + UP * 0.5) * LAY else F(s.at - UP * 60)
				end
				s.next -= dt
				if s.next <= 0 then
					s.next = 0.12 - s.k * 0.06
					X.sparks(P, s.at, 2 + s.k * 2, { n = 4, dir = (from - s.at) + UP * 6 })
					local side = round(rnd() * 6) * (0.5 + s.k)
					X.line(P, from + side * 0.3, s.at + side, 0.1, 0.4, 0.2, { grow = true, fold = true, color = c, color1 = WHITE })
				end
			end)
			h.k, h.want, h.to, h.next = 0, 0, I.at + I.dir * (d.range or 40) * 0.6, 0
			K.sound("cast", I.at, 0.5, 1)
		end,
		heat = function(d, I)
			local h = T.held(d, "beam")
			if not h then
				return
			end
			h.want = d.k or 0
			h.to = I.to + V(0, 0.6, 0)
			-- (while it is on somebody it stays on them between two beats)
			h.put = if d.of == 1 then onFoe(I.to) else nil
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			T.drop(d.n, "beam", 0.12)
			local g = floorOf(I, I.at)
			T.land(I, I.at, I.radius, 0.5 + k * 0.7)
			X.embers(P, g, I.radius, 1 + k)
			if k > 0.9 then
				-- (white hot, all of it at once: spears of it go out flat along the floor)
				for i = 1, K.Q(9) do
					local way = round(i / 9 * 2 * pi + 0.2)
					local p = T.made(I, V(1.3, 5.5, 1.1), look(g + way * 1.5 + UP, way + UP * 0.25) * LAY, 0.6, "double")
					K.tween(p, 0.2, { CFrame = look(g + way * I.radius * 0.95 + UP * 1.6, way + UP * 0.1) * LAY }, Enum.EasingStyle.Quad)
					K.tween(p, 0.3, { Transparency = 1, Size = V(0.4, 6.5, 0.4) }, nil, nil, 0.16)
				end
				X.ring(P, g, I.radius * 1.2, { t0 = 0.05 })
				loose(I, g + UP, I.radius * 0.7, 20)
			end
		end,
	}

	-- ══ weather ══════════════════════════════════════════════════════════════
	-- a cloud: soft lumps of it (one body each, so it is there whatever the smoke does), and smoke about them
	local function puffs(I: any, n: number, size: number, color: Color3, life: number, o: any): { BasePart }
		local parts = {}
		for i = 1, n do
			local wide = (o.wide or size) * (0.8 + (i * 0.37) % 0.4)
			local c = if i % 3 == 0 then color:Lerp(I.pal.core, o.tint or 0.3) else color:Lerp(BLACK, (i % 2) * 0.12)
			local p = T.solid({ Name = "Cloud", Gem = "boulder", Size = V(wide, (o.flat or size * 0.5) * (0.8 + (i * 0.61) % 0.4), wide * 0.9), CFrame = F(I.at), Color = c, Material = if o.dark then Enum.Material.Slate else Enum.Material.SmoothPlastic, Transparency = o.tr or 0 }, life)
			X.fog(K.lookOf(I), p, c, size, { thick = o.thick or 0.75, rate = o.rate or 7 })
			p.Transparency = o.tr or 0 -- (fog hides what it hangs on: this one is the cloud's own body)
			parts[i] = p
		end
		return parts
	end
	M.puffs = puffs
	ON.weather = {
		gather = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 6
			local high = 18
			local dark = I.pal.dark:Lerp(Color3.fromRGB(44, 46, 60), 0.6) -- art: a storm cloud is nearly black
			local n = K.Q(16)
			local parts = puffs(I, n, 9, dark, left, { thick = 0.9, tint = 0.12, wide = r * 0.46, flat = r * 0.34, rate = 6, dark = true })
			local seat, lean = {}, {}
			for i = 1, n do
				local far = math.sqrt((i - 0.5) / n)
				seat[i] = round(i * 2.4) * r * 0.86 * far + UP * (1 - far) * 2.6
				lean[i] = A(0, i * 1.7, 0)
			end
			local lamp = K.part({ Name = "Lamp", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = F(g + UP * high), Color = I.pal.glow, Material = NEON, Transparency = 1 }, left + 1)
			K.light(lamp, I.pal.glow, r * 2.6, 0)
			table.insert(parts, lamp)
			local h
			h = T.stand(d, "cloud", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.5))
				for i, p in s.parts do
					if i <= n then
						-- (it comes together from outside, and turns slowly)
						local at = CFrame.Angles(0, t * 0.12, 0) * (seat[i] * V(2 - come, 1, 2 - come))
						p.CFrame = F(g + at + UP * (high + sin(t * 1.3 + i) * 0.4)) * lean[i]
						-- (it is lit from inside when it strikes)
						p.Color = s.skin[i]:Lerp(I.pal.glow, min(0.6, s.glow * 0.4))
					end
				end
				s.glow = max(0, s.glow - dt * 5)
				lamp.CFrame = F(g + s.lit + UP * (high - 3))
				local lit_ = lamp:FindFirstChildOfClass("PointLight")
				if lit_ then
					lit_.Brightness = s.glow * 5
				end
				-- (flickers inside it, and rain under it)
				s.next -= dt
				if s.next <= 0 then
					s.next = 0.3 + rnd() * 0.35
					local a = g + round(rnd() * 6) * r * 0.6 * rnd() + UP * high
					X.bolt(P, a, a + round(rnd() * 6) * (4 + rnd() * 5) - UP * rnd() * 2, { w = 0.4, life = 0.16 })
					s.lit, s.glow = a - g - UP * high, max(s.glow, 0.45)
				end
				s.rain -= dt
				if s.rain <= 0 then
					s.rain = 0.07
					local a = g + round(rnd() * 6.3) * r * math.sqrt(rnd())
					X.line(P, a + UP * high, a, 0.05, 0.12, 0.3, { grow = true, fold = true, tr = 0.35, color = I.pal.glow, color1 = I.pal.core })
				end
			end)
			h.glow, h.lit, h.next, h.rain, h.high, h.skin = 0, Vector3.zero, 0.5, 0.3, high, {}
			for i = 1, n do
				h.skin[i] = parts[i].Color
			end
			T.stand(d, "edge", T.edge(I, I.at, r, left), left)
			X.dust(P, g, r * 0.6, { n = 6, inward = true })
			K.sound("cast", I.at, 0.55, 0.6)
		end,
		bolt = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "cloud")
			local g = floorOf(I, I.at)
			local top = g + UP * 16 + round(rnd() * 6) * 2.5
			if h then
				h.glow = 1.4
			end
			X.bolt(P, top, g, { w = 1.3, life = 0.28 })
			X.bolt(P, top + round(rnd() * 6) * 2, g + round(rnd() * 6) * 1.5, { w = 0.5, life = 0.22, t0 = 0.05 })
			tap(I, I.at, 3)
			X.ring(P, g, 3.4)
			X.sparks(P, g + UP * 0.6, 4, { n = 9 })
			K.landSound(I, I.at, 0.4)
		end,
		rumble = function(d, I)
			local h = T.held(d, "cloud")
			if h then
				h.glow = 0.9
			end
			K.sound("cast", I.at, 0.25, 0.5)
		end,
		puff = function(_d, I)
			local P = K.lookOf(I)
			X.missile(P, I.at + V(0, 1, 0), I.to + V(0, 2, 0), 0.2, "seed", { size = 1.6, arc = V(0, 3, 0) })
			X.later(0.16, function()
				loose(I, I.ground(I.to) + UP, 3, 10)
				X.dust(P, I.ground(I.to), 4, { n = 6 })
			end)
			K.sound("cast", I.at, 0.45, 0.8)
		end,
		cling = function(d, I)
			local green = I.pal.core:Lerp(BLACK, 0.25)
			for i, at in I.targets do
				local key = "fog" .. i
				local h = T.held(d, key)
				if not h then
					local from = if i == 1 then at else I.targets[1] or at
					local parts = puffs(I, 5, 5, green, 7, { thick = 0.72, tint = 0.5, wide = 2.8, flat = 2.2, rate = 6, tr = 0.42 })
					local eyes = {}
					for j = 1, 4 do
						local p = T.made(I, V(0.6, 1.2, 0.6), F(from), 7, "fang")
						eyes[j] = p
						table.insert(parts, p)
					end
					h = T.stand(d, key, parts, d.left or 1.2, function(s, dt, t)
						local goal = s.put()
						s.at = s.at:Lerp(goal, min(1, dt * 6))
						for j = 1, 5 do
							s.parts[j].CFrame = F(s.at + round(t * 1.1 + j * 1.26) * 2.1 + UP * (-3.1 + (j * 1.7) % 3.6 + sin(t * 2 + j) * 0.3)) * A(0, j + t, 0)
						end
						-- (it has teeth: they turn round whoever is in it, points down)
						for j, p in eyes do
							local a = t * 2.2 + j / 4 * 2 * pi
							p.CFrame = F(s.at + round(a) * 2.9 + UP * (0.2 + sin(t * 3 + j) * 0.5)) * A(pi, -a, 0)
						end
						s.next = (s.next or 0.2) - dt
						if s.next <= 0 then
							s.next = 0.4
							loose(I, I.ground(s.at) + UP * 0.4, 2.2, 5)
						end
					end)
					h.at = from
					X.ring(K.lookOf(I), I.ground(at), 3.4)
					if i > 1 then
						K.sound("cast", at, 0.35, 1.1)
					end
				end
				h.put = onFoe(at)
				h.untilT = os.clock() + (d.left or 1.2)
				nip(I, at, 0.9)
			end
		end,
	}
	BODY.weather = { gather = hand(0.9), puff = hand(0.7) }

	-- ══ scissor: two blades that shut ════════════════════════════════════════
	ON.scissor = {
		close = function(d, I)
			local P = K.lookOf(I)
			local L, time = d.range or 20, d.time or 0.24
			local g = I.ground(I.at) + UP * 2.2
			-- (each blade: a long one, a short one before it, a guard of light at the hinge)
			local parts = {}
			for _ = 1, 2 do
				table.insert(parts, T.made(I, V(2.3, L, 0.7), F(I.at), 0.6, "double"))
				table.insert(parts, T.made(I, V(1.1, L * 0.62, 0.5), F(I.at), 0.6, "double"))
			end
			T.stand(d, "blades", parts, 0.62, function(h, _dt, t)
				local k = min(1, t / time)
				local a = 1.25 * (1 - k * k)
				for i = 1, 2 do
					local s = if i == 1 then 1 else -1
					local way = T.turn(I.dir, s * a)
					local edge = V(-way.Z, 0, way.X) * -s
					h.parts[i * 2 - 1].CFrame = look(g + way * L * 0.5 + UP * s * 0.35, way) * LAY * A(0, pi / 2, 0)
					h.parts[i * 2].CFrame = look(g + way * L * 0.52 + edge * 1.2 + UP * s * 0.35, way) * LAY * A(0, pi / 2, 0)
				end
				if t > time + 0.12 then
					for _, p in h.parts do
						p.Transparency = clamp((t - time - 0.12) * 4.5, 0, 1)
					end
				end
			end)
			for s = -1, 1, 2 do
				for j = 1, 3 do
					X.tail(P, function(t)
						local k = min(1, t / time)
						return g + T.turn(I.dir, s * 1.25 * (1 - k * k)) * L * (0.52 + j * 0.16) + UP * s * 0.35
					end, time, { w = 0.5 + j * 0.35, lag = 0.16, color = if j == 3 then I.pal.glow else I.pal.core })
				end
			end
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		meet = function(d, I)
			local P = K.lookOf(I)
			local L = d.range or 20
			local g = I.ground(I.at) + UP * 2.2
			-- (they ring as they shut: light down the whole length of them)
			X.line(P, g + I.dir * 2, g + I.dir * L * 1.1, 0.6, 1.6, 0.4, { grow = true, linger = true, color = I.pal.glow, color1 = I.pal.core, bright = 4 })
			M.hoop(P, g + I.dir * L * 0.98, I.dir, 2.6, 0.35)
			M.hoop(P, g + I.dir * L * 0.98, I.dir, 4.4, 0.4, 0.06)
			for i, at in I.targets do
				if i <= 3 then
					if i == 1 then
						T.land(I, at, 5, 0.9)
					else
						tap(I, at, 3)
					end
					X.cut(P, at + V(0, 0.8, 0), (I.right + UP * 0.7).Unit, 4.4, 0.9, 0.4)
					X.cut(P, at + V(0, 0.8, 0), (I.right - UP * 0.7).Unit, 4.4, 0.9, 0.4, { t0 = 0.03 })
					-- (what it wore comes off it in pieces)
					for j = 1, K.Q(6) do
						local way = round(j / 6 * 2 * pi)
						local p = T.solid({ Name = "Armor", Gem = "slabB", Size = V(0.9, 1.3, 0.3), CFrame = F(at + way * 0.8 + V(0, 1, 0)) * A(j, j * 2, 0), Color = Color3.fromRGB(150, 158, 176), Material = Enum.Material.Metal }, 0.8) -- art: broken steel
						K.tween(p, 0.22, { CFrame = F(at + way * 3.4 + V(0, 3.4, 0)) * A(j * 2, j, 2) }, Enum.EasingStyle.Quad)
						K.tween(p, 0.34, { CFrame = F(I.ground(at) + way * 5) * A(j, 3, j), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.22)
					end
				end
			end
			K.sound("cast", I.at, 0.5, 1.6)
		end,
	}
	BODY.scissor = { close = hand(1) }
end
