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
	-- (a dozen and a half strokes are as round as thirty, and each is five pieces: long rings are drawn with fewer)
	local function fewer(n: number): number
		return if n <= 10 then n else math.ceil(10 + (n - 10) * 0.45)
	end
	M.fewer = fewer
	-- a ring that lies on the floor and can grow or shrink: n bars, laid out again as often as you like
	local function rim(n: number, w: number, color: Color3, life: number, tr: number?): ({ BasePart }, (Vector3, number, number?) -> ())
		local parts = {}
		n = fewer(n)
		for i = 1, n do
			parts[i] = T.bar(V(0, -60, 0), V(0, -60, 1), w, color, life, NEON, tr or 0.1)
		end
		return parts, function(g: Vector3, r: number, spin: number?)
			for i = 1, n do
				local p = parts[i]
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
			-- (it goes into the floor whole, and small: seen through, a splinter of ice is a pane)
			K.tween(p, 0.34, { CFrame = stood(g + way * r - UP * h * 0.9, h, way * 1.5), Size = V(h * 0.26, h, h * 0.2) * 0.35 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.22)
		end
	end
	M.crown = crown
	local LOOSE = { grave = "mote", water = "drop", wind = "leaf", fire = "ember", frost = "flake", venom = "bubble", life = "leaf", earth = "chip", holy = "mote", mana = "mote", void = "mote", lightning = "spark", sound = "mote", physical = "spark" }
	local function loose(I: any, g: Vector3, r: number, n: number)
		X.air(LOOSE[I.el or ""] or "mote", g, r, K.Q(n), I.pal.core)
	end
	M.loose = loose
	-- ice and crystal: solid, faceted, in a colour of its own (a plain solid of light would be a glow)
	local function facet(I: any, size: Vector3, cf: CFrame, life: number, gem: string, tone: Color3): BasePart
		return T.solid({ Name = "Facet", Gem = gem, Size = size, CFrame = cf, Color = tone, Material = Enum.Material.Ice }, life)
	end
	M.facet = facet
	-- a leaf of the element that keeps its colour (the usual one has a white heart: many together are only white)
	local function leaf(I: any, size: Vector3, cf: CFrame, life: number): BasePart
		local c = I.pal.core
		return T.solid({ Name = "Leaf", Gem = "petal", Pal = { core = c:Lerp(I.pal.dark, 0.25), glow = c, dark = I.pal.dark }, Size = size, CFrame = cf, Color = c }, life)
	end
	M.leaf = leaf
	-- how much bigger than life something has to be, that a whole street is to see (1 to about 2.6)
	local function broad(I: any): number
		return clamp((I.radius or 14) / 14, 1, 2.6)
	end
	M.broad = broad
	-- round whoever does it: everything goes outward, and the middle, where they stand, stays open
	local function outward(I: any, at: Vector3, r: number, n: number)
		local P = K.lookOf(I)
		local g = I.ground(at)
		X.ring(P, g, r, { color = I.pal.core:Lerp(I.pal.dark, 0.35) })
		X.dust(P, g, r, { n = 8 })
		-- (long strokes at every height, that run outward and are gone; no white in them, so you see who stands there)
		for i = 1, n * 2 do
			local a = (i + rnd() * 0.5) / n * pi
			local way, side = round(a), round(a + pi / 2)
			local h = 0.4 + (i % 4) * 1.25
			X.line(P, g + way * 3.8 + UP * h, g + round(a + 0.22) * r + UP * h * 0.7, 1.1, 0.12, 0.36, { t0 = (i % 3) * 0.03, grow = true, fold = true, bend = side * -1.6, color = I.pal.core:Lerp(I.pal.dark, 0.25), color1 = I.pal.dark, bright = 1 })
		end
	end
	M.outward = outward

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
					s.next = math.max(s.next + 0.08, 0)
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
			local n = K.Q(if all then 34 else 10)
			local parts, seat = {}, {}
			for i = 1, n do
				local far = r * math.sqrt((i - 0.4) / n) * 0.94
				local s = (if all then 2.5 else 1.5) * (0.6 + rnd() * 0.75)
				local lump = i % 3 == 0 and not all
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
	-- a cloud: lumps of smoke and nothing else, so no edge of it is ever hard. (There was a solid body in each: a
	-- cloud of balls.) lit: how far it shines by itself, a white one
	local function puffs(I: any, n: number, size: number, color: Color3, life: number, o: any): { BasePart }
		local parts = {}
		for i = 1, n do
			local wide = (o.wide or size) * (0.8 + (i * 0.37) % 0.4)
			local c = if i % 3 == 0 then color:Lerp(I.pal.core, o.tint or 0.3) else color:Lerp(BLACK, (i % 2) * 0.12)
			local p = K.part({ Name = "Cloud", Size = V(wide, (o.flat or size * 0.5) * (0.8 + (i * 0.61) % 0.4), wide * 0.9), CFrame = F(I.at), Color = c, Transparency = 1 }, life)
			X.fog(K.lookOf(I), p, c, max(size, wide), { thick = o.thick or 0.75, rate = (o.rate or 7) * 1.5 })
			local smoke = p:FindFirstChild("Fog") :: any
			if smoke and o.lit then
				smoke.LightEmission, smoke.LightInfluence = o.lit, 0
			end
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
			local parts = puffs(I, n, 9, dark, left, { thick = 0.9, tint = 0.12, wide = r * 0.46, flat = r * 0.34, rate = 6 })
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
					local parts = puffs(I, 5, 5, green, 7, { thick = 0.72, tint = 0.5, wide = 2.8, flat = 2.2, rate = 6 })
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

	-- ══ pitfall: the floor under them ════════════════════════════════════════
	-- a pool that lies there: rounds of one colour, one over the edge of another, so it has no straight side.
	-- lay(g, k): there, so far open
	-- (always deep: a pale round you see through is a sheet lying there, a dark one is wet ground or a hole)
	local function pool(I: any, n: number, r: number, color: Color3, life: number): ({ BasePart }, (Vector3, number) -> ())
		local parts, seat = {}, {}
		local top = max(color.R, color.G, color.B)
		if top > 0.29 then
			color = color:Lerp(BLACK, 1 - 0.29 / top)
		end
		for i = 1, n do
			local far = if i == 1 then 0 else r * (0.5 + (i * 0.29) % 0.2)
			local s = if i == 1 then r * 1.35 else r * (0.62 + (i * 0.37) % 0.36)
			parts[i] = T.solid({ Name = "Pool", Shape = Enum.PartType.Cylinder, Size = V(0.14, s, s), CFrame = F(I.at - UP * 40), Color = color:Lerp(BLACK, (i % 3) * 0.12), Material = Enum.Material.SmoothPlastic }, life)
			seat[i] = { round(i * 2.4) * far, s }
		end
		return parts, function(g: Vector3, k: number)
			for i, q in seat do
				local p, s = parts[i], q[2] * max(0.02, k)
				p.Size = V(0.14, s, s)
				p.CFrame = F(g + seat[i][1] * k + UP * (0.04 + i * 0.012)) * A(0, 0, pi / 2)
			end
		end
	end
	M.pool = pool
	-- slabs of the floor that stand up round a spot and lean over it (or away from it)
	local function teeth(I: any, g: Vector3, r: number, n: number, tall: number, lean: number, life: number, t0: number?)
		for i = 1, n do
			local way = round((i + rnd() * 0.4) / n * 2 * pi)
			local h = tall * (0.75 + rnd() * 0.5)
			local foot = g + way * r
			local p = stone(I, V(h * 0.62, h, h * 0.3), stood(foot - UP * (h + 1), h, way * lean), life, if i % 2 == 0 then "slabA" else "slabB")
			K.tween(p, 0.12, { CFrame = stood(foot - UP * h * 0.12, h, way * lean) }, Enum.EasingStyle.Back, nil, (t0 or 0) + i * 0.012)
			K.tween(p, 0.3, { CFrame = stood(foot - UP * (h + 1), h, way * lean) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, life - 0.35)
		end
	end
	M.teeth = teeth
	ON.pitfall = {
		mud = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 4
			local sand = I.def ~= nil and I.def.family == "hourglass"
			local brown = X.floorColor(I.at):Lerp(if sand then Color3.fromRGB(120, 92, 44) else Color3.fromRGB(74, 48, 28), 0.78) -- art: deep sand, or wet earth
			local lump = if sand then Color3.fromRGB(196, 160, 98) else brown:Lerp(BLACK, 0.25) -- art: dry sand
			local dry = X.floorColor(I.at):Lerp(BLACK, 0.12)
			local n = K.Q(10)
			local parts, lay = pool(I, n, r, brown, left)
			local lumps = K.Q(9)
			for i = 1, lumps do
				parts[n + i] = T.solid({ Name = "Lump", Gem = "boulder", Size = V(1, 1, 1), CFrame = F(g - UP * 5), Color = lump, Material = Enum.Material.Slate }, left)
			end
			local h
			h = T.stand(d, "mud", parts, left + 0.6, function(s, _dt, t)
				lay(g, out(min(1, t / 0.45)))
				local hard = s.hard and min(1, (t - s.hard) / 0.2) or 0
				for i, p in s.parts do
					if i <= n then
						p.Color = brown:Lerp(BLACK, (i % 3) * 0.12):Lerp(dry, hard)
					else
						-- (it heaves and pops, until it sets)
						local u = (t * 0.55 + i * 0.37) % 1
						local at = g + round(i * 2.4 + math.floor(t * 0.55 + i * 0.37)) * r * 0.82 * math.sqrt((i * 0.31) % 1)
						local big = (1.1 + (i % 3) * 0.6) * (1 - hard)
						local up = sin(u * pi) * big * 0.55
						p.Size = V(big, big, big) * (0.6 + u * 0.5)
						p.CFrame = F(at + UP * (up - big * 0.35))
					end
				end
			end)
			T.stand(d, "edge", T.edge(I, I.at, r, left), left)
			X.ring(P, g, r)
			X.dust(P, g, r * 0.7, { n = 6 })
			X.air("drop", g + UP, r * 0.6, K.Q(14), (if sand then lump else brown):Lerp(I.pal.core, 0.3))
			K.sound("cast", I.at, 0.5, 0.8)
			return h
		end,
		-- (it closes over them, and is stone)
		set = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "mud")
			if h then
				h.hard = h.t
			end
			for i, at in I.targets do
				if i <= 5 then
					teeth(I, I.ground(at), 2.5, 6, 4.4, -0.32, 0.55)
					X.line(P, I.ground(at) + UP * 0.3, I.ground(at) + UP * 5.5, 0.9, 0.1, 0.4, { fold = true, color = I.pal.glow, color1 = I.pal.core, bright = 2.5 })
				end
			end
			X.ring(P, floorOf(I, I.at), I.radius, { inward = true })
			K.landSound(I, I.at, 0.4)
		end,
		burst = function(d, I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "mud", 0.35)
			T.drop(d.n, "edge", 0.2)
			T.land(I, I.at, r, if d.k == 1 then 1.1 else 0.7)
			-- (what had set flies up in pieces)
			for i = 1, K.Q(12) do
				local way = round(i * 2.4)
				local far = r * math.sqrt((i - 0.5) / 12)
				local s = 1.2 + rnd() * 1.3
				local at = g + way * far
				local p = stone(I, V(s, s * 1.3, s * 0.5), F(at) * A(i, i * 2, 0), 0.8, if i % 2 == 0 then "slabA" else "slabB")
				K.tween(p, 0.24, { CFrame = F(at + way * 1.6 + UP * (3 + rnd() * 4)) * A(i * 2, i, 1) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.36, { CFrame = F(at + way * 3 - UP * 1.6) * A(i * 3, i, 2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.24)
			end
		end,
		-- a round of the street that is far too heavy: black, and everything over it pulled down into it
		heavy = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 4
			local n = K.Q(7)
			local parts, lay = pool(I, n, r * 0.96, I.pal.dark:Lerp(BLACK, 0.72), left)
			local rings, sets = {}, {}
			for j = 1, 3 do
				local bars, put = rim(12, 0.24, I.pal.core, left, 0.1)
				rings[j], sets[j] = bars, put
				for _, p in bars do
					table.insert(parts, p)
				end
			end
			T.stand(d, "well", parts, left + 0.3, function(s, dt, t)
				lay(g, out(min(1, t / 0.35)))
				-- (rings that run in, and lie lower the further in they are)
				for j = 1, 3 do
					local u = (t * (s.back and -1.6 or 0.7) + j / 3) % 1
					sets[j](g + UP * (0.24 + (s.back and u * 5 or 0)), max(0.4, r * (1 - u)), t * 0.7 + j)
					for _, p in rings[j] do
						p.Transparency = 0.1 + 0.8 * math.abs(u - 0.5) ^ 2 * 3
					end
				end
				s.next = (s.next or 0) - dt
				if s.next <= 0 and not s.back then
					s.next = math.max(s.next + 0.07, 0)
					local at = g + round(rnd() * 6.3) * r * math.sqrt(rnd())
					X.line(P, at + UP * (5 + rnd() * 3), at, 0.05, 0.34, 0.2, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2.5 })
				end
			end)
			T.stand(d, "edge", T.edge(I, I.at, r, left), left)
			X.dust(P, g, r, { n = 8, inward = true })
			X.ring(P, g, r, { inward = true })
			K.sound("cast", I.at, 0.5, 0.6)
		end,
		flip = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local h = T.held(d, "well")
			if h then
				h.back = true
			end
			for i = 1, K.Q(14) do
				local at = g + round(i * 2.4) * r * math.sqrt((i - 0.5) / 14)
				X.line(P, at, at + UP * (7 + rnd() * 5), 0.5, 0.06, 0.42, { t0 = rnd() * 0.1, grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bright = 3 })
			end
			for i = 1, K.Q(8) do
				local at = g + round(i * 2.4 + 1) * r * math.sqrt((i - 0.5) / 8)
				local s = 0.9 + rnd() * 1.1
				local p = stone(I, V(s, s * 1.3, s * 0.5), F(at) * A(i, 0, i), 0.75, "slabA")
				K.tween(p, 0.46, { CFrame = F(at + UP * (6 + rnd() * 5)) * A(i * 2, i, 0) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.15, { CFrame = F(at - UP) * A(i * 2, i, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.5)
			end
			X.ring(P, g, r, { lift = 3 })
			K.sound("cast", I.at, 0.55, 1.3)
		end,
		slam = function(d, I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "well", 0.25)
			T.drop(d.n, "edge", 0.2)
			T.land(I, I.at, r, if d.k == 1 then 1.1 else 0.7)
			X.ring(K.lookOf(I), g, r * 1.2, { t0 = 0.05 })
		end,
		-- a stamp: a crack in the floor from your foot to each of them
		stamp = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			T.land(I, I.at, 5, 0.7)
			local n = 0
			for i, at in I.targets do
				if i <= 6 then
					n += 1
					local to = I.ground(at)
					X.split(P, g + K.flat(to - g) * 2, to + K.flat(to - g) * 1.5, { w = 1.7, speed = 150, life = d.left or 1.6 })
					teeth(I, to, 2.4, 5, 2.4, 0.6, (d.left or 1.6), (to - g).Magnitude / 150)
				end
			end
			-- (and to where nobody is: it was a stamp, not a shot)
			for i = n + 1, 5 do
				local way = round(i * 2.4 + 0.8)
				X.split(P, g + way * 2, g + way * I.radius * (0.5 + (i % 3) * 0.14), { w = 1.1, speed = 150, life = 0.9 })
			end
			X.ring(P, g, I.radius)
			X.dust(P, g, I.radius * 0.6, { n = 8 })
		end,
		-- (it opens under each of them, dark and deep, and shuts again)
		gape = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 6 then
					local g = I.ground(at)
					local parts, lay = pool(I, 3, 2.7, Color3.fromRGB(14, 11, 13), 0.7) -- art: a hole is black
					T.stand(d, "hole" .. i, parts, 0.75, function(_h, _dt, t)
						lay(g, out(min(1, t / 0.1)) * (1 - clamp((t - 0.5) / 0.12, 0, 1)))
					end)
					teeth(I, g, 3.1, 8, 3.2, 0.75, 0.75)
					X.line(P, g, g + UP * 6, 1.3, 0.2, 0.36, { fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2 })
					X.later(0.52, function()
						tap(I, at, 3.4)
						X.ring(P, g, 4)
						X.dust(P, g, 3, { n = 5 })
					end)
				end
			end
			T.land(I, I.targets[1] or I.at, 3.6, if (d.k or 0) > 0.5 then 0.9 else 0.6)
			K.landSound(I, I.at, 0.5)
		end,
	}
	BODY.pitfall = { mud = hand(0.8), heavy = hand(0.8), stamp = self_(3, 0.7) }

	-- ══ catcher: what is sent at you ═════════════════════════════════════════
	ON.catcher = {
		blast = function(d, I)
			local P = K.lookOf(I)
			local g, left = I.ground(I.at), d.left or 2.6
			if d.form == "gust" then
				outward(I, I.at, I.radius * 1.1, K.Q(12))
				K.landSound(I, I.at, 0.6)
			else
				T.land(I, I.at, I.radius, 0.7)
				X.ring(P, g, I.radius * 1.15)
			end
			local n = K.Q(9)
			for i = 1, n do
				local way = round(i / n * 2 * pi)
				if d.form ~= "gust" then
					X.line(P, g + way * 2.5 + UP * 2.4, g + way * I.radius * 1.05 + UP * 1.6, 0.5, 0.1, 0.32, { grow = true, fold = true, bend = UP * 1.4, color = I.pal.core, color1 = I.pal.glow, bright = 2.2 })
				end
			end
			if d.form == "gust" then
				-- (six blades of wind go round you, outside your arm's reach)
				local parts = {}
				for i = 1, 6 do
					parts[i] = leaf(I, V(1.3, 4.4, 0.45), F(I.at), left)
				end
				T.stand(d, "wheel", parts, left, function(s, dt, t)
					local me = I.caster()
					for i, p in s.parts do
						local a = i / 6 * 2 * pi + t * 7
						local r = 4.6 + sin(t * 3 + i * 2) * 0.5
						local at = me + round(a) * r + UP * sin(a * 2 + t * 2) * 0.9
						p.CFrame = look(at, round(a + pi / 2) + UP * 0.12) * LAY * A(0, pi / 2, 0)
					end
					s.next = (s.next or 0) - dt
					if s.next <= 0 then
						s.next = 0.1
						local a0 = rnd() * 6
						X.tail(P, function(u)
							return I.caster() + round(a0 + u * 9) * 5.4 + UP * (rnd() * 0.1 - 1.4 + (a0 % 3))
						end, 0.4, { w = 0.35, lag = 0.2, color = I.pal.core, color1 = I.pal.core, bright = 1.6 })
					end
				end)
				T.stand(d, "edge", T.edge(I, I.at, 6, left), left, function(s, _dt, _t)
					local me = I.ground(I.caster())
					for i, p in s.parts do
						local a, b = i / #s.parts * 2 * pi, (i + 0.55) / #s.parts * 2 * pi
						T.layBar(p, me + round(a) * 6 + UP * 0.06, me + round(b) * 6 + UP * 0.06)
					end
				end)
				return
			end
			-- (stones hang before your open hand, and a round of light holds them)
			local parts = {}
			local many = K.Q(8)
			for i = 1, many do
				local s = 0.7 + rnd() * 0.7
				parts[i] = stone(I, V(s, s, s * 0.6), F(g - UP * 3), left + 0.3, if i % 2 == 0 then "boulder" else "slabA")
			end
			local bars = {}
			for i = 1, 12 do
				bars[i] = T.bar(g, g + UP, 0.24, I.pal.glow, left + 0.3, NEON, 0.05)
				table.insert(parts, bars[i])
			end
			local h
			h = T.stand(d, "hand", parts, left + 0.3, function(s, _dt, t)
				local cf = stance(I) * F(0, 0.8, -4.4)
				local come = out(min(1, t / 0.35))
				s.kick = max(0, s.kick - 0.05)
				for i = 1, many do
					local a = i / many * 2 * pi + t * 0.9
					local r = 2.6 + (i % 3) * 0.5
					local goal = (cf * F(cos(a) * r, sin(a) * r * 0.8, sin(t * 2 + i) * 0.4)).Position
					s.parts[i].CFrame = F((g + round(a) * 4 - UP * 2):Lerp(goal, come)) * A(t + i, i, t * 0.7)
				end
				local R = (1.7 + sin(t * 9) * 0.08 + s.kick) * come
				for i, p in bars do
					local a, b = i / 12 * 2 * pi - t * 1.4, (i + 0.7) / 12 * 2 * pi - t * 1.4
					T.layBar(p, (cf * F(cos(a) * R, sin(a) * R, 0)).Position, (cf * F(cos(b) * R, sin(b) * R, 0)).Position)
				end
			end)
			h.kick = 0
		end,
		-- (a shot comes in, and stops)
		catch = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "hand")
			local cf = stance(I) * F(0, 0.8, -4.4)
			local k = d.k or 1
			if h then
				h.kick = 1.2
			end
			X.missile(P, I.to + UP, cf.Position, 0.12, "shard", { size = 1.4 })
			M.hoop(P, cf.Position, I.dir, 2.4, 0.3)
			local shot = T.made(I, V(0.7, 2.6, 0.7), cf, 3, "double")
			local a = k / 4 * 2 * pi
			T.stand(d, "shot" .. k, { shot }, 3, function(s, _dt, t)
				local now = stance(I) * F(cos(a + t) * 1.3, 0.8 + sin(a + t) * 1.3, -4.2 + sin(t * 40) * 0.05)
				s.parts[1].CFrame = now * LAY
			end)
			X.sparks(P, cf.Position, 3, { n = 8 })
			K.sound("cast", I.at, 0.45, 1.3)
		end,
		throw = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.3
			T.drop(d.n, "hand", 0.08)
			local cf = stance(I) * F(0, 0.8, -4.4)
			for i = 1, 4 do
				T.drop(d.n, "shot" .. i, 0.05)
			end
			for i = 1, K.Q(7) do
				local off = (cf * F(cos(i * 0.9) * 2.6, sin(i * 0.9) * 2, 0)).Position
				local s = 0.9 + rnd() * 0.8
				local p = stone(I, V(s, s, s * 0.7), F(off) * A(i, i, 0), time + 0.2, if i % 2 == 0 then "boulder" else "slabA")
				K.tween(p, time, { CFrame = F(I.to + round(i * 2) * 1.4 + UP * (i % 3)) * A(i * 4, i * 3, 2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.tween(p, 0.08, { Transparency = 1 }, nil, nil, time)
				X.tail(P, function(t)
					local u = min(1, t / time)
					return off:Lerp(I.to + UP, u * u)
				end, time, { w = 0.6, lag = 0.12 })
			end
			for i = 1, d.k or 0 do
				X.missile(P, (cf * F(i - 2, 1, 0)).Position, I.to + UP * i * 0.5, time, "arrow", { size = 1.5 })
			end
			M.hoop(P, cf.Position, I.dir, 2.6, 0.3)
			X.ring(P, cf.Position, 3.4, { normal = I.dir })
			K.sound("cast", I.at, 0.55, 1)
		end,
		smash = function(d, I)
			T.land(I, I.at, I.radius, 0.8 + (d.k or 0) * 0.1)
			K.debrisAt(I, floorOf(I, I.at), 6)
		end,
		-- (it goes round behind you, and back)
		turn = function(d, I)
			local P = K.lookOf(I)
			local me, far = I.caster(), I.to + UP
			local time = d.time or 0.4
			local way = K.flat(far - me)
			local side = V(-way.Z, 0, way.X)
			local function path(t: number): Vector3
				local u = clamp(t / time, 0, 1)
				if u < 0.3 then
					return (me + way * 14 + UP):Lerp(me + side * 4.6 + UP, u / 0.3)
				elseif u < 0.55 then
					local a = (u - 0.3) / 0.25 * pi
					return me + side * cos(a) * 4.6 - way * sin(a) * 4.6 + UP
				end
				return (me - side * 4.6 + UP):Lerp(far, ((u - 0.55) / 0.45) ^ 1.4)
			end
			local shot = T.made(I, V(0.8, 3, 0.8), F(path(0)), time + 0.1, "double")
			T.stand(d, "shot" .. tostring(math.floor(os.clock() * 100) % 1000), { shot }, time + 0.02, function(s, _dt, t)
				local a, b = path(t), path(t + 0.03)
				if (b - a).Magnitude > 0.02 then
					s.parts[1].CFrame = look(a, b - a) * LAY
				end
			end)
			X.tail(P, path, time, { w = 0.9, lag = 0.2 })
			M.hoop(P, me + side * 4.6 + UP, way, 1.8, 0.3)
			X.later(time, function()
				tap(I, I.to, 3)
			end)
			K.sound("cast", I.at, 0.5, 1.4)
		end,
		off = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 4 then
					local way = K.flat(at - I.at)
					X.airBlade(P, I.at + way * 2, at + way * 4, 3, { time = 0.16 })
					nip(I, at, 1.1)
				end
			end
			K.landSound(I, I.at, 0.3)
		end,
		blow = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "wheel", 0.12)
			T.drop(d.n, "edge", 0.1)
			outward(I, I.at, I.radius * 1.2, K.Q(16))
			-- (what went round you lets go: six long blades of it, all outward)
			for i = 1, 6 do
				local way = round(i / 6 * 2 * pi)
				X.airBlade(P, I.at + way * 4.4, I.at + way * I.radius * 1.1, 4, { time = 0.2 })
			end
			X.ring(P, I.ground(I.at), I.radius * 0.6, { t0 = 0.08, color = I.pal.core })
			K.landSound(I, I.at, 0.6)
		end,
	}
	BODY.catcher = { blast = self_(3.4, 0.8), throw = hand(1) }

	-- ══ overhead: it hangs there ═════════════════════════════════════════════
	-- a round weight, as thick as a man's leg: dark iron, a line of light round it
	local function weightOf(I: any, w: number, thick: number, life: number): { BasePart }
		local iron = I.pal.dark:Lerp(Color3.fromRGB(38, 36, 46), 0.7) -- art: iron is nearly black
		local out_ = { T.solid({ Name = "Weight", Shape = Enum.PartType.Cylinder, Size = V(thick, w, w), CFrame = F(I.at + UP * 40), Color = iron, Material = Enum.Material.Metal }, life) }
		for i = 1, 2 do
			table.insert(out_, T.solid({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = V(0.16, w * (if i == 1 then 1.05 else 0.62), w * (if i == 1 then 1.05 else 0.62)), CFrame = F(I.at + UP * 40), Color = if i == 1 then I.pal.core else I.pal.glow, Material = NEON }, life))
		end
		return out_
	end
	-- the burning rock comes down, a tail of fire behind it
	-- (what hangs up there: of light it is the moon, silver out of a night sky; else it has the move's own colours)
	local MOON = { core = Color3.fromRGB(158, 182, 255), glow = Color3.fromRGB(228, 236, 255), dark = Color3.fromRGB(22, 30, 84) } -- art: moonlight
	local function skyOf(I: any): any
		return if I.def and I.def.element == "holy" then MOON else I.pal
	end
	local function tongue(I: any, size: Vector3, cf: CFrame, life: number): BasePart
		local pal = skyOf(I)
		if pal == I.pal then
			return T.made(I, size, cf, life, "petal")
		end
		local body = K.body(I, 1)
		return T.solid({ Name = "Flame", Gem = "petal", Pal = pal, Size = size, CFrame = cf, Color = pal.core, Material = body.material or Enum.Material.SmoothPlastic, Transparency = body.transparency or 0 }, life)
	end
	local function rockFall(d: any, I: any)
		local P, pal = K.lookOf(I), skyOf(I)
		local time = max(0.1, d.time or 0.5)
		local h = T.held(d, "tear")
		local g = floorOf(I, I.at)
		local big = h and h.big or 8
		local sky = h and h.sky or g + UP * 22
		local rock = h and h.rock
		T.drop(d.n, "tear", 0.3)
		if rock then
			T.stand(d, "rock", { rock }, time + 0.02, function(_s, _dt, t)
				local u = min(1, t / time)
				rock.Size = V(big, big, big)
				rock.CFrame = F(sky:Lerp(g + UP * big * 0.2, u * u)) * A(t * 9, t * 3, 0.3)
			end)
		end
		for i = 1, 5 do
			local off = if i == 1 then Vector3.zero else round(i * 1.57) * big * 0.36
			X.tail(P, function(t)
				local u = min(1, t / time)
				return sky:Lerp(g, u * u) + off * (1 + (1 - u) * 0.3) + UP * big * 0.3
			end, time, { w = if i == 1 then big * 0.5 else big * 0.24, lag = 0.26, color = if i % 2 == 1 then pal.glow else pal.core, color1 = pal.core })
		end
		T.stand(d, "mark", T.edge(I, I.at, I.radius, time, pal.core), time)
		X.ring(P, g, I.radius, { inward = true })
		X.dust(P, g, I.radius, { n = 8, inward = true })
		K.sound("cast", I.at, 0.6, 0.7)
	end
	-- and it is down: pieces of it, waves of the floor, and a burning floor
	local function rockCrash(d: any, I: any)
		local P = K.lookOf(I)
		local g, r, k = floorOf(I, I.at), I.radius, d.k or 1
		T.drop(d.n, "rock", 0.02)
		T.land(I, I.at, r, 0.8 + k * 0.6)
		teeth(I, g, r * 0.5, 7, 4.8 * (0.6 + 0.4 * k), 0.75, 1.9)
		teeth(I, g, r * 0.88, 9, 3, 0.95, 1.6, 0.06)
		K.debrisAt(I, g, 10)
		for i = 1, K.Q(10) do
			local way = round(i * 2.4)
			local s = 1.3 + rnd() * 2.1
			local p = stone(I, V(s, s * 1.2, s * 0.8), F(g + UP * 2) * A(i, i, i), 1, if i % 3 == 0 then "boulder" else "slabA")
			K.tween(p, 0.34, { CFrame = F(g + way * r * (0.5 + rnd() * 0.4) + UP * (5 + rnd() * 6)) * A(i * 3, i, 0) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.4, { CFrame = F(g + way * r * (0.95 + rnd() * 0.4) - UP * 1.6) * A(i * 4, i, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.34)
		end
		X.mark(P, g, r * 0.8, 3.4, { embers = true })
		-- (and it burns there for a while: tongues of fire that come up and go)
		for i = 1, K.Q(11) do
			local at = g + round(i * 2.4) * r * 0.62 * math.sqrt((i - 0.5) / 11)
			local tall = 3 + rnd() * 3.4
			local p = tongue(I, V(tall * 0.42, tall, tall * 0.3), stood(at - UP * tall, tall, round(i) * 0.22), 2.2)
			local t0 = 0.25 + (i % 6) * 0.22
			K.tween(p, 0.22, { CFrame = stood(at, tall, round(i) * 0.22) }, Enum.EasingStyle.Back, nil, t0)
			K.tween(p, 0.4, { CFrame = stood(at - UP * tall, tall * 0.9, round(i) * 0.3), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t0 + 0.7)
		end
	end
	ON.overhead = {
		drop = function(d, I)
			local P = K.lookOf(I)
			local k, time, left = d.k or 1, d.time or 0.2, d.left or 1.6
			local g = floorOf(I, I.at)
			local w = I.radius * (1.05 + k * 0.1)
			local thick = 0.9 + k * 0.35
			local y = ({ 5.6, 6.9, 8.6 })[k] or 8
			local parts = weightOf(I, w, thick, left + 1.5)
			local put = onFoe(I.at)
			T.stand(d, "w" .. k, parts, left + 1.4, function(s, _dt, t)
				local u = min(1, t / time)
				local at = put()
				-- (they lie on one another, and press each other down)
				local down = (s.sunk or 0)
				local base = V(at.X, g.Y + y - down, at.Z)
				s.parts[1].CFrame = F(base + UP * 15 * (1 - u * u)) * A(0, k, pi / 2)
				s.parts[2].CFrame = s.parts[1].CFrame
				s.parts[3].CFrame = s.parts[1].CFrame * F(thick * 0.5 + 0.02, 0, 0)
				s.base = base
			end)
			for j = 1, 5 do
				local at = g + round(j * 1.26) * w * 0.5
				X.line(P, at + UP * 17, at + UP * y, 0.06, 0.5, 0.24, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 2.5 })
			end
			X.ring(P, g, w * 0.7, { inward = true })
			K.sound("cast", I.at, 0.4, 0.7 + k * 0.1)
		end,
		land = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local g = floorOf(I, I.at)
			for j = 1, k do
				local h = T.held(d, "w" .. j)
				if h then
					h.sunk = (k - j + 1) * 0.7
				end
			end
			tap(I, I.at + UP * 3, I.radius * 0.8)
			X.ring(P, g, I.radius * 1.1)
			X.dust(P, g, I.radius, { n = 6 })
			X.mark(P, g, I.radius * 0.6, 2, { embers = false })
			K.landSound(I, I.at, 0.45)
		end,
		crash = function(d, I)
			local P = K.lookOf(I)
			local g = floorOf(I, I.at)
			if d.form == "arrow" then
				T.land(I, I.at, I.radius, 0.7 + (d.k or 1) * 0.6)
				X.pins(P, g, I.radius * 0.5, K.Q(5), { life = 1.6 })
				crown(I, g, I.radius, 6, K.Q(11))
				K.debrisAt(I, g, 8)
				return
			end
			if d.form == "rock" then
				rockCrash(d, I)
				return
			end
			-- (flat: all three of them go into the floor)
			for j = 1, 3 do
				local h = T.held(d, "w" .. j)
				if h then
					h.sunk = 4.3 + (j - 1) * 0.15
				end
			end
			T.land(I, I.at, I.radius * 1.1, 1)
			teeth(I, g, I.radius * 0.85, 9, 2.6, 0.8, 1.1)
			K.debrisAt(I, g, 7)
			X.later(0.7, function()
				for j = 1, 3 do
					T.drop(d.n, "w" .. j, 0.4)
				end
			end)
		end,
		raise = function(d, I)
			local P = K.lookOf(I)
			local g, left = I.ground(I.at), d.left or 3
			local big = (I.radius or 3.4) * 1.75
			local parts = { T.solid({ Name = "Stone", Gem = "boulder", Pal = I.pal, Size = V(big, big, big), CFrame = F(g - UP * 6), Color = X.floorColor(I.at):Lerp(BLACK, 0.3), Material = Enum.Material.Slate }, left + 1) }
			for i = 1, 6 do
				local s = 1 + (i % 3) * 0.35
				table.insert(parts, stone(I, V(s, s * 1.5, s * 0.5), F(g - UP * 6), left + 1, if i % 2 == 0 then "slabA" else "slabB"))
			end
			local bars, put = rim(12, 0.26, I.pal.core, left + 1, 0.1)
			for _, p in bars do
				table.insert(parts, p)
			end
			local h
			h = T.stand(d, "stone", parts, left + 0.6, function(s, dt, t)
				if s.fired then
					return
				end
				local cf = stance(I) * F(0, 1.2, -5.2)
				local come = out(min(1, t / 0.32))
				local at = (cf.Position - UP * 8):Lerp(cf.Position + UP * sin(t * 2.4) * 0.2, come)
				s.spin += dt * s.fast
				s.parts[1].CFrame = look(at, I.right) * A(s.spin, 0.4, s.spin * 0.3)
				for i = 1, 6 do
					local a = i / 6 * 2 * pi + s.spin * 0.6
					s.parts[i + 1].CFrame = (cf * F(cos(a) * (big * 0.78), sin(a) * (big * 0.62), 0)) * A(s.spin, i, 0)
				end
				put(I.ground(at) + UP * 0.1, big * 0.6, s.spin * 0.4)
				s.at = at
			end)
			h.spin, h.fast = 0, 4
			teeth(I, I.ground((stance(I) * F(0, 0, -5.2)).Position), 3, 7, 2.6, 0.7, 0.9)
			X.dust(P, I.ground((stance(I) * F(0, 0, -5)).Position), 4, { n = 7 })
			K.sound("cast", I.at, 0.5, 0.7)
		end,
		took = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "stone")
			if h then
				h.fast += 5
				tap(I, h.at or I.at, 3)
				X.sparks(P, h.at or I.at, 5, { n = 10, dir = I.to - I.at })
			end
			K.landSound(I, I.at, 0.4)
		end,
		fire = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "stone")
			local time = max(0.08, d.time or 0.4)
			local from, to = (stance(I) * F(0, 1.2, -5.2)).Position, I.to + UP * 1.4
			if h then
				h.fired = true
				local p = h.parts[1]
				local at0 = p.CFrame.Position
				T.stand(d, "shot", { p }, time + 0.05, function(_s, _dt, t)
					local u = min(1, t / time)
					p.CFrame = look(at0:Lerp(to, u * (0.7 + 0.3 * u)), I.right) * A(-t * 26, 0, 0)
				end)
				for i = 2, #h.parts do
					K.tween(h.parts[i], 0.25, { Transparency = 1 })
				end
			end
			X.wave(P, I.ground(from), I.dir, max(4, (I.ground(to) - I.ground(from)).Magnitude), 3, { speed = 95 })
			for k = -1, 1, 2 do
				X.tail(P, function(t)
					return from:Lerp(to, min(1, t / time)) + I.right * k * 2.4 + UP * sin(t * 30) * 0.6
				end, time, { w = 1.1, lag = 0.16 })
			end
			M.hoop(P, from, I.dir, 4, 0.35)
			X.dust(P, I.ground(from), 5, { n = 8 })
			K.sound("cast", I.at, 0.6, 0.9)
		end,
		burst = function(d, I)
			local g = floorOf(I, I.at)
			T.drop(d.n, "shot", 0.05)
			T.drop(d.n, "stone", 0.05)
			T.land(I, I.at, I.radius, 1.1)
			K.debrisAt(I, g, 10)
			for i = 1, K.Q(10) do
				local way = (I.dir * 0.7 + round(i * 2.4)).Unit
				local s = 1.3 + rnd() * 1.4
				local p = stone(I, V(s, s * 1.2, s * 0.7), F(I.at + UP) * A(i, i, i), 0.8, if i % 3 == 0 then "boulder" else "slabA")
				K.tween(p, 0.26, { CFrame = F(I.at + way * (4 + rnd() * 4) + UP * (3 + rnd() * 3)) * A(i * 3, i, 0) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.34, { CFrame = F(g + way * (7 + rnd() * 4) - UP * 1.4) * A(i * 4, i, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.26)
			end
			X.mark(K.lookOf(I), g, I.radius * 0.7, 3)
		end,
		-- an arrow goes up, and is a star there: it grows, and a thread hangs down from it
		up = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5
			local wide = broad(I)
			local sky = I.ground(I.to) + UP * 17
			X.missile(P, I.at + UP * 2, sky, 0.34, M.flies(I), { size = 1.4 + wide * 0.4 })
			X.tail(P, function(t)
				local u = min(1, t / 0.34)
				return (I.at + UP * 2):Lerp(sky, u)
			end, 0.34, { w = 1, lag = 0.25 })
			X.ring(P, I.ground(I.at), 4)
			local parts = {}
			for i = 1, 6 do
				parts[i] = T.made(I, V(1, 5, 1), F(sky - UP * 80), left, "double")
			end
			local thread = T.bar(sky, sky - UP * 16, 0.12, I.pal.core, left, NEON, 0.45)
			table.insert(parts, thread)
			local heart = orb(I, 1, left, I.pal.glow)
			K.light(heart, I.pal.glow, 26, 1.4)
			table.insert(parts, heart)
			local spot, put = rim(10, 0.22, I.pal.core, left, 0.15)
			for _, p in spot do
				table.insert(parts, p)
			end
			T.stand(d, "star", parts, left, function(s, _dt, t)
				if s.gone then
					return
				end
				local k = min(1, max(0, t - 0.3) / (d.time or 2.5))
				local big = (if t < 0.3 then 0 else 0.45 + k * 0.75) * (0.4 + wide * 0.6)
				for i = 1, 6 do
					local a = i / 6 * 2 * pi + t * 0.8
					local way = (look(sky, I.dir) * F(cos(a), sin(a), 0)).Position - sky
					local L = (2.6 + (i % 2) * 2.2) * big * (1 + sin(t * 8 + i) * 0.08)
					s.parts[i].Size = V(0.8 * big + 0.1, L + 0.2, 0.8 * big + 0.1)
					s.parts[i].CFrame = look(sky + way * L * 0.5, way) * LAY
				end
				T.layBar(thread, sky - UP * 2 * big, sky - UP * 16)
				local b = 0.3 + big * 1.5 + sin(t * 11) * 0.12
				heart.Size, heart.CFrame = V(b, b, b), F(sky)
				put(sky - UP * 16.85, (2 + k * 2.2) * (0.5 + wide * 0.5) + sin(t * 5) * 0.2, t)
			end)
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		-- a sky that isn't there: a burning tear, and out of it a rock that grows
		hang = function(d, I)
			local P = K.lookOf(I)
			local g, left, full = floorOf(I, I.at), d.left or 4, d.time or 3
			local n = K.Q(16)
			local most = clamp(I.radius * 0.42, 6, 15) -- (how big it gets)
			local high = 12.5 + most * 0.5
			local parts = {}
			-- (burnt stone out of a red sky; of light, a pale moon out of the night; else a piece of the ground)
			local el, pal = I.def and I.def.element, skyOf(I)
			local rock = T.solid({ Name = "Rock", Gem = "boulder", Pal = pal, Size = V(3, 3, 3), CFrame = F(g + UP * high), Color = if el == "holy" then Color3.fromRGB(236, 228, 200) elseif el == "fire" then Color3.fromRGB(58, 40, 36) else Color3.fromRGB(104, 90, 78), Material = Enum.Material.Slate }, left + 1.5) -- art: a moon, burnt stone, a boulder
			K.light(rock, pal.glow, 34, 2.2)
			for i = 1, n do
				parts[i] = tongue(I, V(3, 6, 1), F(g + UP * 90), left + 1)
			end
			local lumps = 5
			for i = 1, lumps do
				parts[n + i] = stone(I, V(1, 1, 1), F(g + UP * 90), left + 1.5, if i % 2 == 0 then "slabA" else "slabB")
			end
			local hole, lay = pool(I, 6, 1, if el == "holy" then Color3.fromRGB(12, 20, 70) elseif el == "fire" then Color3.fromRGB(74, 14, 14) else Color3.fromRGB(44, 34, 26), left + 1) -- art: another sky behind the tear, night blue, dark red or dust
			local spot, put = rim(16, 0.3, pal.core, left + 1, 0.05)
			for _, p in hole do
				table.insert(parts, p)
			end
			for _, p in spot do
				table.insert(parts, p)
			end
			local h
			h = T.stand(d, "tear", parts, left, function(s, dt, t)
				local at = M.glide(s, dt)
				local u = min(1, t / full)
				local open = out(min(1, t / 0.45))
				local R = I.radius
				local top = at + UP * (high + most * 0.62)
				local w = most * (0.72 + 0.1 * sin(t * 2)) * open
				-- (the edge of the tear burns, and turns)
				for i = 1, n do
					local a = i / n * 2 * pi + t * 0.7
					local L = (0.5 + (i % 3) * 0.16 + sin(t * 9 + i * 2) * 0.07) * most * open
					local foot = top + round(a) * w
					local way = (round(a + 0.7) * 0.9 + UP * 0.6).Unit
					span(s.parts[i], foot - way * L * 0.25, foot + way * L * 0.75, L * 0.42, 0.6)
				end
				lay(top, w)
				local big = most * (0.28 + 0.72 * u) * (1 + sin(t * 7) * 0.012)
				s.big = big
				s.sky = top - UP * (0.6 + big * 0.5)
				rock.Size = V(big, big * 0.94, big * 1.04)
				rock.CFrame = F(s.sky) * A(t * 0.5, t * 0.8, 0.3)
				for i = 1, lumps do
					local a = t * (1.1 + i * 0.13) + i * 1.26
					local q = (0.7 + (i % 3) * 0.35) * most * 0.12
					s.parts[n + i].Size = V(q, q * 1.5, q * 0.7)
					s.parts[n + i].CFrame = F(s.sky + round(a) * (big * 0.72) + UP * sin(a * 1.7) * big * 0.25) * A(t * 2, i, t)
				end
				put(I.ground(at) + UP * 0.1, R * (0.6 + 0.4 * u), t * 0.5)
				s.next = (s.next or 0) - dt
				if s.next <= 0 then
					s.next = math.max(s.next + 0.06, 0)
					-- (flames lick up off it, and sparks drop)
					local a = rnd() * 6.3
					local from = s.sky + round(a) * big * 0.42 + UP * (rnd() - 0.3) * big * 0.4
					X.line(P, from, from + UP * (2.5 + big * 0.5) + round(a) * 0.6, 0.2 + big * 0.07, 0.04, 0.32, { grow = true, fold = true, color = pal.glow, color1 = pal.core, bright = 3 })
					local drop = s.sky + round(rnd() * 6.3) * big * 0.4 * rnd()
					X.line(P, drop, drop - UP * (5 + rnd() * 6), 0.05, 0.16, 0.36, { grow = true, fold = true, color = pal.glow, color1 = pal.core })
				end
			end)
			h.rock = rock
			M.begin(h, g)
			K.sound("cast", I.at, 0.6, 0.6)
		end,
		go = function(d, I)
			local h = T.held(d, "tear")
			if h then
				M.send(h, floorOf(I, I.to), 0.22)
			end
		end,
		fall = function(d, I)
			local P = K.lookOf(I)
			if d.form == "rock" then
				rockFall(d, I)
				return
			end
			local time, k = d.time or 0.38, d.k or 1
			local h = T.held(d, "star")
			local sky = I.ground(I.to) + UP * 17
			local g = floorOf(I, I.at)
			if h then
				h.gone = true
			end
			T.drop(d.n, "star", 0.15)
			local big = (0.6 + k * 0.7) * (0.6 + broad(I) * 0.4)
			local p = T.made(I, V(2 * big, 11 * big, 2 * big), look(sky, g - sky) * LAY, time + 0.2, "spire")
			K.tween(p, time, { CFrame = look(g + (sky - g).Unit * 3, g - sky) * LAY }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			K.tween(p, 0.12, { Transparency = 1 }, nil, nil, time)
			for i = 1, 3 do
				local off = round(i * 2.1) * 1.1 * big
				X.tail(P, function(t)
					local u = min(1, t / time)
					return sky:Lerp(g, u * u) + off * (1 - u * 0.6)
				end, time, { w = 1.3 * big, lag = 0.2, color = if i == 1 then I.pal.glow else I.pal.core })
			end
			T.stand(d, "mark", T.edge(I, I.at, I.radius, time), time)
			X.ring(P, g, I.radius, { inward = true })
			K.sound("cast", I.at, 0.5, 0.8)
		end,
	}
	BODY.overhead = { drop = hand(0.7), raise = self_(3, 0.7), up = hand(1) }

	-- ══ cell: shut in ════════════════════════════════════════════════════════
	-- something that stands: its foot on a spot, its face to `in_`, leaning that way by `tilt`
	local function upright(foot: Vector3, in_: Vector3, h: number, tilt: number, turn_: number?): CFrame
		return look(foot, in_) * A(-tilt, turn_ or 0, 0) * F(0, h / 2, 0)
	end
	M.upright = upright
	ON.cell = {
		-- walls of ice all round, walking inward: the closer, the higher
		walls = function(d, I)
			local P = K.lookOf(I)
			local g, r, left, shut = floorOf(I, I.at), I.radius, d.left or 3.6, d.time or 1.6
			local n = 16
			local parts = {}
			for i = 1, n do
				parts[i] = facet(I, V(4, 6, 1.5), F(g - UP * 14), left + 0.3, if i % 2 == 0 then "slabA" else "slabB", I.pal.core:Lerp(WHITE, (i % 3) * 0.16))
				parts[n + i] = facet(I, V(1.3, 4, 1.1), F(g - UP * 14), left + 0.3, "spire", I.pal.core:Lerp(I.pal.dark, 0.3))
			end
			-- (and under it a flower of frost, six arms and their branches, as wide as the ring was)
			local arms = {}
			for i = 1, 6 do
				for j = 0, 4 do
					local p = T.bar(g, g + UP, if j == 0 then 0.42 else 0.26, if j == 0 then I.pal.glow else I.pal.core:Lerp(WHITE, 0.35), left + 0.3, NEON, 0.05)
					table.insert(arms, { p, i, j })
					table.insert(parts, p)
				end
			end
			local function lay(at: Vector3, k: number)
				for _, x in arms do
					local a = x[2] / 6 * 2 * pi + 0.26
					local way = round(a)
					local up = UP * 0.1
					if x[3] == 0 then
						T.layBar(x[1], at + up, at + way * r * 0.96 * k + up)
					else
						local out_ = (if x[3] <= 2 then 0.45 else 0.72) * r * k
						local side = if x[3] % 2 == 0 then 0.75 else -0.75
						T.layBar(x[1], at + way * out_ + up, at + way * out_ + round(a + side) * r * (if x[3] <= 2 then 0.3 else 0.2) * k + up)
					end
				end
			end
			local h
			h = T.stand(d, "walls", parts, left, function(s, dt, t)
				local u = min(1, t / shut)
				local now = r * (1 - 0.66 * u)
				s.now = now
				lay(g, out(min(1, t / 0.3)))
				for i = 1, n do
					local rise = out(clamp((t - (i % 3) * 0.05) / 0.22, 0, 1))
					local way = round(i / n * 2 * pi)
					local tall = 5.6 + (i % 3) * 0.9 + 3 * u
					-- (never a flat sheet: as thick as a third of its width)
					local wide = clamp(2 * pi * now / n * 1.12, 2.4, 4.2)
					s.parts[i].Size = V(wide, tall, max(1.3, wide * 0.37))
					s.parts[i].CFrame = upright(g + way * now - UP * (tall * (1 - rise) + 0.3), -way, tall, 0.05 + 0.3 * u, (i % 2) * 0.12)
					-- (a splinter before each gap)
					local w2 = round((i + 0.5) / n * 2 * pi)
					local t2 = tall * 0.62
					s.parts[n + i].Size = V(1.3, t2, 1.1)
					s.parts[n + i].CFrame = upright(g + w2 * (now + 0.9) - UP * (t2 * (1 - rise) + 0.3), -w2, t2, -0.24)
				end
				s.next = (s.next or 0) - dt
				if u < 1 and s.next <= 0 then
					s.next = math.max(s.next + 0.09, 0)
					local a = rnd() * 6.3
					X.sparks(P, g + round(a) * now + UP * 0.4, 2.6, { n = 3, dir = -round(a) })
					X.line(P, g + round(a) * (now + 3) + UP * 0.12, g + round(a) * now + UP * 0.12, 0.05, 0.6, 0.4, { grow = true, fold = true, color = WHITE, color1 = I.pal.glow })
				elseif u >= 1 and not s.shut then
					-- (shut: it rings, and the light runs up all of them)
					s.shut = true
					X.ring(P, g, now + 4)
					X.dust(P, g, now + 2, { n = 6 })
					for i = 1, n do
						local way = round(i / n * 2 * pi)
						X.line(P, g + way * (now + 0.8), g + way * now * 0.5 + UP * 9, 0.5, 0.06, 0.35, { t0 = i * 0.012, grow = true, fold = true, color = WHITE, color1 = I.pal.glow, bright = 3 })
					end
					K.landSound(I, I.at, 0.4)
				end
			end)
			X.dust(P, g, r, { n = 7 })
			K.sound("cast", I.at, 0.5, 0.9)
			return h
		end,
		snap = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 1
			local h = T.held(d, "walls")
			local from = h and h.now or r * 0.6
			T.drop(d.n, "walls", 0.06)
			T.land(I, I.at, r, 0.6 + k * 0.6)
			-- (the walls go off in pieces, each outward from where it stood)
			for i = 1, K.Q(22) do
				local way = round(i * 2.4)
				local tall = 1.7 + rnd() * 2.6
				local at = g + way * from + UP * (0.8 + rnd() * 6)
				local p = facet(I, V(tall * 0.42, tall, tall * 0.3), F(at) * A(rnd() * 3, rnd() * 3, 0), 0.95, if i % 3 == 0 then "icicle" else "slabA", I.pal.core:Lerp(WHITE, rnd() * 0.45))
				local far = (3 + rnd() * 5) * (0.5 + 0.7 * k)
				K.tween(p, 0.26, { CFrame = F(at + way * far + UP * (1.5 + rnd() * 3)) * A(i, i * 2, 0) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.38, { CFrame = F(g + way * (from + far * 1.9) - UP * 1.4) * A(i * 2, i * 3, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.26)
			end
			X.spikes(P, g, r * 0.7, "ice", { life = 1.1 })
			K.debrisAt(I, g, 6)
		end,
		-- a ball of water with whoever it swallowed in it
		ball = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 4
			local n = K.Q(18)
			local parts = {}
			for i = 1, n do
				parts[i] = T.made(I, V(1, 1, 1), F(g - UP * 30), left + 0.2, if i % 3 == 0 then "petal" else "double")
			end
			local shade, lay = pool(I, 5, r * 0.8, I.pal.dark:Lerp(BLACK, 0.2), left + 0.2)
			local bars, put = rim(14, 0.24, I.pal.glow, left + 0.2, 0.15)
			for _, list in { shade, bars } do
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local h
			h = T.stand(d, "ball", parts, left, function(s, dt, t)
				local at = M.glide(s, dt)
				local open = out(min(1, t / 0.45))
				local R = r * open * (1 + sin(t * 5) * 0.025)
				local mid = at + UP * (R * 0.82 + 0.4 + sin(t * 1.7) * 0.25)
				s.mid, s.R = mid, R
				-- (streams that run round it, each on a ring of its own)
				for i = 1, n do
					local ring = i % 4
					local q = A(0.35 + ring * 0.8, ring * 1.3, 0)
					local a = math.floor(i / 4) / math.max(1, n / 4) * 2 * pi + t * (1.9 + ring * 0.35) * (if ring % 2 == 0 then 1 else -1)
					local a2 = a + 0.62 * (if ring % 2 == 0 then 1 else -1)
					local from, to = mid + q * V(cos(a) * R, 0, sin(a) * R), mid + q * V(cos(a2) * R, 0, sin(a2) * R)
					span(s.parts[i], from, to, (0.75 + 0.3 * sin(t * 6 + i)) * open + 0.05, 0.4)
				end
				lay(at, open)
				put(at + UP * 0.12, R * 0.9, t * 0.8)
				s.next = (s.next or 0.2) - dt
				if s.next <= 0 then
					s.next = 0.12
					X.air("bubble", mid - UP * R * 0.6, R * 0.8, 3, I.pal.glow)
					local a = rnd() * 6.3
					X.line(P, mid + round(a) * R * 0.95 - UP * 1, at + round(a) * R * 1.1, 0.3, 0.06, 0.3, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core })
				end
			end)
			M.begin(h, g)
			h.mid, h.R = g + UP * r, r * 0.3
			-- (its skin is bands of water that run round it, each its own way: you see who is in it)
			for i = 1, K.Q(12) do
				local q = A(i * 0.9, i * 1.7, 0)
				local sp = (2.6 + (i % 3) * 0.5) * (if i % 2 == 0 then 1 else -1)
				X.tail(P, function(t)
					local a = i * 1.3 + t * sp
					return h.mid + q * V(cos(a) * h.R, 0, sin(a) * h.R)
				end, left - 0.05, { w = 1.5, lag = 0.62, tr = 0.12, color = if i % 3 == 0 then I.pal.glow else I.pal.core, color1 = I.pal.core, bright = 1.6 })
			end
			crown(I, g, r * 0.8, 4.5, K.Q(9), "double")
			K.sound("cast", I.at, 0.5, 0.9)
		end,
		go = function(d, I)
			local h = T.held(d, "ball")
			if h then
				M.send(h, floorOf(I, I.to), 0.22)
			end
		end,
		-- crystal round one foe: small at its feet, and one more, bigger, for every blow it keeps
		grow = function(d, I)
			local P = K.lookOf(I)
			local g, left, most = floorOf(I, I.at), d.left or 4, d.of or 5
			local put = onFoe(I.at)
			local n = 7
			local parts = {}
			for i = 1, n + most do
				parts[i] = facet(I, V(1.7, 5, 1.6), F(g - UP * 30), left + 0.2, if i <= n then "cluster" else "spire", if i <= n then I.pal.core:Lerp(I.pal.dark, 0.3) else I.pal.core:Lerp(WHITE, 0.1 + (i % 3) * 0.14))
			end
			local heart = orb(I, 1, left + 0.2, I.pal.glow)
			K.light(heart, I.pal.glow, 16, 0.8)
			local bars, ring_ = rim(12, 0.22, I.pal.core, left + 0.2, 0.15)
			table.insert(parts, heart)
			for _, p in bars do
				table.insert(parts, p)
			end
			local h
			h = T.stand(d, "crystal", parts, left, function(s, dt, t)
				local at = put()
				local foot = V(at.X, g.Y, at.Z)
				s.flash = max(0, s.flash - dt * 3)
				for i = 1, n do
					local up = out(clamp((t - i * 0.03) / 0.2, 0, 1))
					local way = round(i / n * 2 * pi)
					local tall = 3.2 + (i % 3) * 0.9
					s.parts[i].Size = V(tall * 0.55, tall, tall * 0.5)
					s.parts[i].CFrame = upright(foot + way * 2.2 - UP * (tall * (1 - up) + 0.3), -way, tall, 0.28, i)
				end
				for i = 1, most do
					local born = s.born[i]
					local up = if born then out(min(1, (t - born) / 0.16)) else 0
					local way = round((i * 2 % most) / most * 2 * pi + 0.3)
					local tall = 5.6 + i * 0.8
					s.parts[n + i].Size = V(2.1, tall, 1.9)
					s.parts[n + i].CFrame = if up <= 0 then F(g - UP * 30) else upright(foot + way * 1.75 - UP * (tall * (1 - up) + 0.3), -way, tall, 0.2, i)
				end
				local b = 0.7 + s.n * 0.32 + s.flash * 1.4 + sin(t * 8) * 0.08
				heart.Size, heart.CFrame = V(b, b, b), F(foot + UP * (2.6 + s.n * 0.55))
				ring_(foot + UP * 0.12, 3 + (s.n * 0.5) + s.flash, t * (0.6 + s.n * 0.5))
			end)
			h.n, h.born, h.flash = 0, {}, 0.5
			X.ring(P, g, 4)
			X.dust(P, g, 3.4, { n = 5 })
			K.sound("cast", I.at, 0.5, 1)
		end,
		feed = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local h = T.held(d, "crystal")
			if h then
				h.n, h.flash = k, 1
				h.born[k] = h.t
			end
			local g = floorOf(I, I.at)
			X.ring(P, g, 3 + k * 0.5, { inward = true })
			X.sparks(P, g + UP * (2 + k * 0.6), 3.4, { n = 6 + k })
			K.sound("cast", I.at, 0.35, 0.9 + k * 0.12)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 1
			if d.form == "crystal" then
				T.drop(d.n, "crystal", 0.05)
				for i = 1, K.Q(14) do
					local way = round(i / K.Q(14) * 2 * pi + 0.2)
					X.missile(P, g + UP * 2.4, g + way * r * (0.75 + rnd() * 0.25) + UP * 0.4, 0.16 + rnd() * 0.08, "line", { size = 0.6 + 0.4 * k })
				end
				T.land(I, I.at, r, 0.7 + k * 0.6)
				-- (it is in pieces: each kept a blow, and carries it off)
				for i = 1, K.Q(16) do
					local way = round(i * 2.4)
					local tall = 1.8 + rnd() * 2.4
					local at = g + way * 1.6 + UP * (1 + rnd() * 5)
					local p = facet(I, V(tall * 0.42, tall, tall * 0.38), F(at) * A(rnd() * 3, rnd() * 3, 0), 0.9, "spire", I.pal.core:Lerp(WHITE, rnd() * 0.4))
					K.tween(p, 0.24, { CFrame = F(at + way * r * (0.35 + rnd() * 0.3) + UP * (1 + rnd() * 3)) * A(i, i * 2, 0) }, Enum.EasingStyle.Quad)
					K.tween(p, 0.36, { CFrame = F(g + way * r * (0.8 + rnd() * 0.4) - UP * 1.4) * A(i * 2, i * 3, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.24)
				end
				K.debrisAt(I, g, 6)
				return
			end
			-- (the ball breaks: water stands up all round, and runs off)
			T.drop(d.n, "ball", 0.05)
			crown(I, g, r * 1.05, 8, K.Q(13), "double")
			crown(I, g, r * 0.55, 10.5, K.Q(7), "double")
			T.land(I, I.at, r, 1)
			X.air("drop", g + UP * 4, r, K.Q(26), I.pal.glow)
			local wet, lay = pool(I, 7, r * 0.95, I.pal.core:Lerp(I.pal.dark, 0.35), 1.7)
			lay(g, 0.4)
			for i, p in wet do
				local s = p.Size.Y / 0.4
				local far = p.CFrame.Position - g
				K.tween(p, 0.3, { Size = V(0.14, s, s), CFrame = F(g + V(far.X, 0, far.Z) / 0.4 + UP * (0.04 + i * 0.012)) * A(0, 0, pi / 2) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.7, { Transparency = 1 }, nil, nil, 0.9)
			end
		end,
	}
	BODY.cell = { walls = hand(1), ball = hand(0.9), grow = hand(0.9) }

	-- ══ stormeye: calm where you stand ═══════════════════════════════════════
	-- WHAT FLIES AND FALLS, seen from the end of the street: an arrow (a shaft, its head alight, a feather) for who
	-- has a bow in hand, a javelin, knives and axes for those who throw them, and for a spell a splinter of what it
	-- is made of. `put` sets it down pointing up its own Y.
	local THROWS: { [string]: string } = {
		arbalest = "arrow", blowgun = "arrow", bow = "arrow", compound = "arrow", crossbow = "arrow", handbows = "arrow", longbow = "arrow", recurve = "arrow",
		throwingaxes = "axe", kunai = "knife", shuriken = "knife", javelin = "spear", chakram = "ring", boomerang = "ring",
	}
	local function flier(I: any): string
		local ab = I.def or {}
		local g = tostring(ab.group)
		return THROWS[ab.family] or (if g == "knife_dance" then "knife" elseif g == "star_magic" then "star" elseif ab.class == "ranger" or g == "archery" then "arrow" elseif ab.element == "physical" then "knife" else "shard")
	end
	M.flier = flier
	-- (the same, thrown small and fast: client/FxPieces.missile's word for it)
	M.flies = function(I: any): string
		local kind = flier(I)
		return if kind == "arrow" or kind == "spear" then "arrow" elseif kind == "knife" or kind == "axe" then "knife" elseif kind == "ring" then "ring" else "shard"
	end
	local STEEL_ = Color3.fromRGB(206, 214, 226) -- art: a clean blade
	local GRIP = Color3.fromRGB(62, 46, 40) -- art: wrapped leather
	local function dart(I: any, size: number, life: number, tumbles: boolean?): ({ BasePart }, (CFrame) -> ())
		local L = 4.6 * size
		local away = F(I.at + UP * 70)
		local kind = flier(I)
		if kind == "axe" then
			-- (whoever throws axes has a storm of axes: client/PlayFxTimber. One that doesn't tumble shows its face)
			local parts, put = M.axe(I, size, life, tumbles)
			return parts, if tumbles then put else function(cf: CFrame)
				put(cf * A(0, pi / 2, 0))
			end
		end
		local function metal(v: Vector3, color: Color3, gem: string?): BasePart
			return T.solid({ Name = "Head", Gem = gem or "double", Size = v, CFrame = away, Color = color, Material = Enum.Material.Metal }, life)
		end
		local parts, off
		if kind == "arrow" then
			parts = {
				T.made(I, V(0.3 * size, L, 0.3 * size), away, life, "double"),
				metal(V(0.55 * size, 1.4 * size, 0.55 * size), I.pal.core:Lerp(WHITE, 0.35)),
				metal(V(min(1, 0.72 * size), 1.5 * size, 0.24), I.pal.core),
			}
			off = { F(), F(0, L * 0.5, 0), F(0, -L * 0.42, 0) }
		elseif kind == "spear" then
			parts = {
				T.made(I, V(0.36 * size, L * 1.35, 0.36 * size), away, life, "double"),
				metal(V(0.8 * size, 2.1 * size, 0.4 * size), STEEL_:Lerp(I.pal.core, 0.2)),
				metal(V(0.5 * size, 0.9 * size, 0.5 * size), I.pal.core),
			}
			off = { F(0, -L * 0.1, 0), F(0, L * 0.52, 0), F(0, L * 0.3, 0) }
		elseif kind == "knife" then
			parts = {
				metal(V(0.85 * size, 3.1 * size, 0.3 * size), STEEL_:Lerp(I.pal.core, 0.12)),
				metal(V(0.4 * size, 1.5 * size, 0.4 * size), GRIP),
				T.solid({ Name = "Glint", Gem = "double", Size = V(0.2, 2.7 * size, 0.36 * size), CFrame = away, Color = I.pal.core, Material = NEON }, life),
			}
			off = { F(0, L * 0.18, 0), F(0, -L * 0.24, 0), F(0, L * 0.18, 0) }
		elseif kind == "star" then
			parts = {
				T.made(I, V(0.72 * size, L * 0.95, 0.42 * size), away, life, "double"),
				T.made(I, V(0.72 * size, L * 0.95, 0.42 * size), away, life, "double"),
				T.made(I, V(0.55 * size, L * 0.56, 0.36 * size), away, life, "double"),
			}
			off = { F(), A(0, 0, pi / 2), A(0, 0, pi / 4) }
		else
			parts = {
				T.made(I, V(0.8 * size, L, 0.52 * size), away, life, "double"),
				T.solid({ Name = "Core", Gem = "double", Size = V(0.24, L * 0.8, min(0.36, 0.6 * size)), CFrame = away, Color = I.pal.glow, Material = NEON }, life),
				T.made(I, V(0.42 * size, L * 0.46, 0.36 * size), away, life, "double"),
			}
			off = { F(), F(0, L * 0.04, 0), F(0.52 * size, -L * 0.2, 0) * A(0, 0, -0.3) }
		end
		return parts, function(cf: CFrame)
			for i, p in parts do
				p.CFrame = cf * off[i]
			end
		end
	end
	M.dart = dart
	-- (how near what falls there comes past your own eyes: 0 right before them, 1 well away. A streak from the sky
	-- drawn right before the camera is a bar across the whole screen)
	local function clearOf(foot: Vector3): number
		local ok, eye = pcall(function()
			return (game:GetService("Workspace") :: any).CurrentCamera.CFrame.Position
		end)
		if not ok or not eye then
			return 1
		end
		local x, z = eye.X - foot.X, eye.Z - foot.Z
		return clamp((math.sqrt(x * x + z * z) - 5) / 13, 0, 1)
	end
	M.clearOf = clearOf
	-- out of the sky into the floor, and it stands there for a while
	local function falls(I: any, foot: Vector3, t0: number, stay: number, size: number)
		local lean = V(-I.dir.X, 0, -I.dir.Z) * 0.3 + round(rnd() * 6) * 0.12
		local up = (UP + lean).Unit
		local L = 4.6 * size
		local cf = look(foot + up * L * 0.42, -up) * LAY
		local parts, put = dart(I, size, t0 + stay + 0.7)
		put(cf)
		local goal = {}
		for i, p in parts do
			goal[i] = p.CFrame
		end
		put(cf + up * 40)
		for i, p in parts do
			K.tween(p, 0.15, { CFrame = goal[i] }, Enum.EasingStyle.Linear, nil, t0)
			K.tween(p, 0.35, { Transparency = 1 }, nil, nil, t0 + 0.2 + stay)
		end
		local far = clearOf(foot)
		X.line(K.lookOf(I), foot + up * (6 + 17 * far), foot, 0.04, 0.12 + 0.2 * far, 0.24, { t0 = t0, grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
	end
	M.falls = falls
	ON.stormeye = {
		-- a flower of light on the floor, open: its middle mends, its petals burn
		rise = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 5
			local inner = d.range or r * 0.62
			local n = 12
			local parts = {}
			for i = 1, n * 2 do
				parts[i] = T.made(I, V(1, 1, 1), F(g - UP * 30), left + 0.3, "petal")
			end
			local bars, put = rim(16, 0.26, I.pal.glow, left + 0.3, 0.05)
			for _, p in bars do
				table.insert(parts, p)
			end
			local h
			h = T.stand(d, "flower", parts, left + 0.2, function(s, dt, t)
				local open = out(min(1, t / 0.7))
				local shut = clamp((t - left + 0.4) / 0.4, 0, 1)
				s.flash = max(0, s.flash - dt * 2.5)
				for i = 1, n * 2 do
					local back = i > n
					local a = (i + (if back then 0.5 else 0)) / n * 2 * pi + t * 0.14
					local way = round(a)
					local pitch = (if back then 0.72 else 1.28) * open * (1 - shut * 0.7) + 0.24 + sin(t * 1.8 + i) * 0.04
					local L = (r - inner) * (if back then 0.8 else 1.04) * open * (1 - shut * 0.5) + 0.3
					local foot = g + way * inner * (if back then 1.12 else 1) * open + UP * 0.12
					local up = way * sin(min(pitch, 1.5)) + UP * cos(min(pitch, 1.5))
					span(s.parts[i], foot, foot + up * L, L * (0.62 + s.flash * 0.1), 0.24)
				end
				put(g + UP * 0.14, inner * open * 0.96, -t * 0.3)
				s.next = (s.next or 0) - dt
				if s.next <= 0 and shut <= 0 then
					s.next = math.max(s.next + 0.06, 0)
					-- (light goes up all along its edge: that is the wall of it)
					local at = g + round(rnd() * 6.3) * r * (0.94 + rnd() * 0.08)
					X.line(P, at, at + UP * (3.5 + rnd() * 5), 0.32, 0.05, 0.45, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bright = 2.6 })
				end
			end)
			h.flash = 0.6
			T.stand(d, "edge", T.edge(I, I.at, r, left), left)
			X.ring(P, g, r)
			X.air("mote", g + UP, inner, K.Q(18), I.pal.glow)
			K.sound("cast", I.at, 0.5, 1.1)
		end,
		shine = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "flower")
			if h then
				h.flash = 1
			end
			for i, at in I.targets do
				if i <= 5 then
					local g = I.ground(at)
					X.line(P, g, g + UP * 7, 0.8, 0.08, 0.3, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bright = 3.5 })
					nip(I, at, 1)
				end
			end
			for i, at in I.healed or {} do
				if i <= 5 then
					local g = I.ground(at)
					for j = 1, 3 do
						local off = round(j * 2.1 + i) * 1.5
						X.line(P, g + off, g + off + UP * 4.6, 0.2, 0.04, 0.5, { t0 = j * 0.06, grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core })
					end
				end
			end
			if #I.targets > 0 then
				K.landSound(I, I.at, 0.2)
			end
		end,
		-- fire goes round you, wider and wider; where you stand nothing moves
		ring = function(d, I)
			local P = K.lookOf(I)
			local r, left, full = I.radius, d.left or 4, d.time or 3
			local n = K.Q(33)
			local big = broad(I)
			local parts = {}
			for i = 1, n do
				parts[i] = T.made(I, V(3, 6, 2), F(I.at - UP * 40), left + 0.2, if i % 3 == 0 then "double" else "petal")
			end
			local calm, put = rim(14, 0.2, WHITE, left + 0.2, 0.15)
			local edge, put2 = rim(20, 0.3, I.pal.glow, left + 0.2, 0.05)
			for _, list in { calm, edge } do
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local h
			h = T.stand(d, "fire", parts, left, function(s, dt, t)
				local g = I.ground(I.caster())
				local u = min(1, t / full)
				local now = r * (0.4 + 0.6 * u)
				s.now, s.turn = now, s.turn + dt * (2.2 + 1.6 * u)
				local open = out(min(1, t / 0.3))
				for i = 1, n do
					local row = i % 3
					local far = now * (1 - row * 0.13)
					local a = i / n * 2 * pi + s.turn * (1 - row * 0.12)
					local tall = (4.6 + 3 * u - row * 0.9 + sin(t * 13 + i * 1.9) * 1.1) * open * big
					local foot = g + round(a) * far
					-- (blown back by its own speed, and a little outward)
					local way = (UP + round(a - pi / 2) * 0.8 + round(a) * 0.22).Unit
					span(s.parts[i], foot - way * 0.5, foot + way * tall, tall * 0.5, tall * 0.26)
				end
				put(g + UP * 0.12, 4.2 + sin(t * 3) * 0.1, -t * 0.5)
				put2(g + UP * 0.12, now, s.turn * 0.6)
				s.next = (s.next or 0) - dt
				if s.next <= 0 then
					s.next = math.max(s.next + 0.05, 0)
					local a = rnd() * 6.3
					local at = g + round(a) * now * (0.75 + rnd() * 0.3)
					X.line(P, at, at + UP * (6 + rnd() * 6) * big + round(a + 1.6) * 3, 0.36, 0.04, 0.42, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bright = 3 })
				end
			end)
			h.turn = 0
			-- (ribbons of it, one above another, all the way round)
			for j = 1, 4 do
				X.tail(P, function(t)
					local now = r * (0.4 + 0.6 * min(1, t / full))
					return I.ground(I.caster()) + round(j * 1.57 + t * 3.4) * now * (1 + j * 0.03) + UP * (1.5 + j * 1.9) * big
				end, left - 0.1, { w = 1.7, lag = 0.4, color = I.pal.glow, color1 = I.pal.core })
			end
			X.ring(P, I.ground(I.at), r * 0.5)
			K.sound("cast", I.at, 0.6, 0.8)
		end,
		blast = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 1
			T.drop(d.n, "fire", 0.05)
			T.land(I, I.at, r, 0.8 + 0.6 * k)
			-- (all of it goes outward at once: a wall of flames that runs away from you)
			local n = K.Q(20)
			for i = 1, n do
				local way = round(i / n * 2 * pi)
				local tall = (6 + rnd() * 4) * broad(I) * 0.9
				local p = T.made(I, V(tall * 0.5, tall, tall * 0.3), upright(g + way * 5, way, tall, 0.2), 0.8, "petal")
				K.tween(p, 0.3, { CFrame = upright(g + way * r * 0.95, way, tall, 0.75) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.25, { CFrame = upright(g + way * r * 1.08 - UP * tall * 0.8, way, tall, 1.1), Transparency = 1 }, nil, nil, 0.3)
			end
			X.ring(P, g, r * 1.05, { t0 = 0.05 })
			X.embers(P, g, r, 1.8)
			K.debrisAt(I, g, 8)
		end,
		-- arrows go round over your head, and all round you they come down
		storm = function(d, I)
			local P = K.lookOf(I)
			local r, left = I.radius, d.left or 6
			local n = K.Q(if I.def and I.def.family == "throwingaxes" then 15 else 20) -- (an axe is of more pieces)
			local big = broad(I)
			local parts, puts = {}, {}
			for i = 1, n do
				local list, put_ = dart(I, 0.7 + big * 0.42, left + 0.3, true)
				puts[i] = put_
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local calm, put = rim(14, 0.22, I.pal.glow, left + 0.3, 0.1)
			local edge, put2 = rim(20, 0.26, I.pal.core, left + 0.3, 0.1)
			for _, list in { calm, edge } do
				for _, p in list do
					table.insert(parts, p)
				end
			end
			T.stand(d, "arrows", parts, left, function(s, dt, t)
				local g = I.ground(I.caster())
				local open = out(min(1, t / 0.5))
				for i = 1, n do
					local row = i % 3
					local a = i / n * 2 * pi + t * (1.9 - row * 0.3)
					local far = r * (0.72 - row * 0.16) * (0.3 + 0.7 * open)
					local at = g + round(a) * far + UP * (12 + row * 2.6 + sin(t * 2 + i) * 0.7) * open
					-- (each flies the way it goes, nose a little down)
					puts[i](look(at, round(a + pi / 2) - UP * 0.16) * LAY)
				end
				put(g + UP * 0.12, 4.4, -t * 0.5)
				put2(g + UP * 0.12, r * open, t * 0.3)
				s.next = (s.next or 0.2) - dt
				if s.next <= 0 then
					s.next = math.max(s.next + 0.05, 0)
					-- (between the big ones it never stops)
					local at = g + round(rnd() * 6.3) * (5.5 + (r - 5.5) * math.sqrt(rnd()))
					local far = clearOf(at)
					X.line(P, at + (UP * 16 + I.right * 2) * (0.3 + 0.7 * far), at, 0.05, 0.1 + 0.2 * far, 0.2, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
				end
			end)
			-- (and the wind they make up there: that is the storm)
			for j = 1, 7 do
				X.tail(P, function(t)
					return I.ground(I.caster()) + round(j * 2.4 + t * 2.3) * r * (0.34 + j * 0.06) + UP * (10.5 + j * 1.1)
				end, left - 0.1, { w = 0.4, lag = 0.5, tr = 0.15, color = I.pal.core, color1 = I.pal.core, bright = 2 })
			end
			X.ring(P, I.ground(I.at), r)
			K.sound("cast", I.at, 0.6, 1)
		end,
		rain = function(_d, I)
			local g, r = floorOf(I, I.at), I.radius
			for i, at in I.targets do
				if i <= 4 then
					falls(I, I.ground(at) + round(i * 2) * 0.8, (i - 1) * 0.03, 0.5, 1.3)
					nip(I, at, 0.8)
				end
			end
			for i = 1, K.Q(5) do
				local at = g + round(rnd() * 6.3) * (5.6 + (r - 6) * math.sqrt(rnd()))
				falls(I, at, 0.03 + i * 0.05, 0.7, 1.3)
			end
			K.landSound(I, I.at, 0.25)
		end,
		-- every so often all of them at once
		volley = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local last = (d.k or 1) >= 3
			local n = K.Q(if last then 30 else 20)
			for i = 1, n do
				local far = 5.4 + (r - 5.4) * math.sqrt((i - 0.5) / n)
				falls(I, g + round(i * 2.4) * far, (i % 5) * 0.02, if last then 1.6 else 0.9, 1.2 + rnd() * 0.6)
			end
			T.land(I, I.at, r, if last then 1.3 else 0.8)
			X.ring(P, g, r)
			X.dust(P, g, r, { n = if last then 12 else 7 })
		end,
		gone = function(d, _I)
			for _, key in { "flower", "arrows", "edge" } do
				T.drop(d.n, key, 0.3)
			end
		end,
	}
	BODY.stormeye = { rise = self_(4, 0.8) }
end
