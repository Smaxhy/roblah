--[[
	PLAYS OF SHOT AND SPELL, DRAWN: the last part (BitLeveling, ORIGINAL), the great ones, each of them one
	ultimate. server/HunterLive/PlaysMagic6 does them. Installed by client/PlayFxMagic with what those before
	it made (M). The thing itself is here (a book as high as a house, a bell, a black point); what the whole
	place does round it is client/UltFx (its BEAT table has these plays' names).

	Everything here is made at the size the move truly has: a street sees it, and can tell what it is.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NEON, METAL, SLATE = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Slate
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random
	local round, out, look, orb, nip, tap, floorOf = M.round, M.out, M.look, M.orb, M.nip, M.tap, M.floorOf
	local onFoe, stance, span, rim, crown, hoopOf, join, up_, places = M.onFoe, M.stance, M.span, M.rim, M.crown, M.hoopOf, M.join, M.up_, M.places
	local FAR = V(0, -60, 0)

	-- ══ what these share ══════════════════════════════════════════════════════
	-- ease in and out, 0 to 1
	local function soft(k: number): number
		k = clamp(k, 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- something solid and heavy, in a colour of its own
	local function solid(name: string, gem: string?, size: Vector3, color: Color3, life: number, mat: any?): BasePart
		return T.solid({ Name = name, Gem = gem, Size = size, CFrame = F(FAR), Color = color, Material = mat or SLATE }, life)
	end
	-- all of these grow pale together, k 0 to 1
	local function fade(parts: { BasePart }, k: number)
		for _, p in parts do
			p.Transparency = k
		end
	end
	M.soft, M.heavy = soft, solid

	-- ══ encore: the great book ═══════════════════════════════════════════════
	-- tall: how high its pages are. put(cf, wide, turn): cf its spine (it is read from where cf looks);
	-- wide 1 lies open, 0 is shut; turn 0..1: a page on its way over, from right to left
	local PAPER = Color3.fromRGB(255, 231, 184) -- art: the paper of an old book, a lamp on it
	local LAMP = Color3.fromRGB(255, 212, 146) -- art: the warm light it is read by
	local BRASS = Color3.fromRGB(226, 176, 88) -- art: brass on an old book
	local INKED = Enum.Material.Concrete
	local function bookOf(I: any, tall: number, life: number): ({ BasePart }, (CFrame, number, number?) -> (), any)
		local P = K.lookOf(I)
		local w = tall * 0.7
		local n = math.ceil(w / 1.5) -- (a page is so many strips of paper side by side, each leaning a little further over: it curves)
		local strip = w / n
		local skin = P.deep:Lerp(P.hue, 0.34) -- (leather in the move's own colour)
		local INK = P.deep:Lerp(P.hue, 0.25)
		-- (each strip and board is made small and flat, then drawn out along its Z: a long upright one would be cut to a
		-- splinter by client/FxShipped, and the pages had gaps between them)
		local UPRIGHT, ACROSS = A(pi / 2, 0, 0), CFrame.fromMatrix(V(0, 0, 0), UP, V(0, 0, 1), V(1, 0, 0))
		local parts, paper, board, stud = {}, {}, {}, {}
		for i = 1, n * 2 do
			local far = ((i - 1) % n) / (n - 1)
			paper[i] = solid("Paper", nil, V(min(1.58, strip * 1.1), 0.3, 1), PAPER:Lerp(BRASS, 0.5 * (1 - far) ^ 3), life, Enum.Material.Marble)
			paper[i].Size = V(min(1.58, strip * 1.1), 0.3, tall)
			table.insert(parts, paper[i])
		end
		-- (the cover stands out all round behind them, with a stud on every corner)
		for i = 1, 6 do
			board[i] = solid("Cover", nil, V(1.5, 0.56, 1), skin:Lerp(P.hue, (i % 3) * 0.05), life, Enum.Material.Wood)
			board[i].Size = V(1.5, 0.56, if i % 3 == 0 then tall * 1.2 else w * 1.08)
			table.insert(parts, board[i])
		end
		for i = 1, 4 do
			stud[i] = solid("Stud", "double", V(1.2, 2.2, 1.2), BRASS, life, Enum.Material.Metal)
			table.insert(parts, stud[i])
		end
		-- (its back is round, with four bands of brass over it, and a ribbon hangs out at its foot)
		local spine = T.solid({ Name = "Spine", Shape = Enum.PartType.Cylinder, Size = V(tall * 1.18, 1.9, 1.9), CFrame = F(FAR), Color = skin:Lerp(BLACK, 0.25), Material = Enum.Material.Wood }, life)
		table.insert(parts, spine)
		local band = {}
		for i = 1, 4 do
			band[i] = T.solid({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = V(0.5, 2.3, 2.3), CFrame = F(FAR), Color = BRASS, Material = Enum.Material.Metal }, life)
			table.insert(parts, band[i])
		end
		local ribbon = solid("Ribbon", nil, V(0.7, tall * 0.34, 0.14), P.accent, life, Enum.Material.Concrete)
		table.insert(parts, ribbon)
		-- (a lamp in front of it: its pages are warm and bright by night too)
		local lamp = K.part({ Name = "Lamp", Size = V(0.2, 0.2, 0.2), CFrame = F(FAR), Transparency = 1 }, life)
		K.light(lamp, LAMP, min(60, tall * 1.9), 2.6)
		table.insert(parts, lamp)
		-- (what is written on a page, and the light on its edge)
		local function page(rows: number, edges: number, ink: Color3): any
			local pg = { edge = {}, rows = {} }
			for i = 1, edges do
				pg.edge[i] = T.bar(FAR, FAR + UP, 0.24, P.hot, life, NEON, 0)
				table.insert(parts, pg.edge[i])
			end
			for i = 1, rows do
				pg.rows[i] = T.bar(FAR, FAR + UP, 0.34, ink, life, if ink == INK then INKED else NEON, 0)
				table.insert(parts, pg.rows[i])
			end
			return pg
		end
		local left, right, over = page(8, 1, INK), page(8, 1, INK), page(4, 3, P.accent)
		local h = tall * 0.47
		return parts, function(cf: CFrame, wide: number, turn: number?)
			local b = 0.16 + (1 - wide) * (pi / 2 - 0.2)
			for s = 0, 1 do
				local sign = if s == 0 then 1 else -1
				local base = cf * F(sign * 0.5, 0, 0)
				-- (up out of the fold towards who reads it, over, and down to the edge)
				local x, z = 0, 0
				local bow: { { number } } = {}
				for i = 1, n do
					local a = b + (0.6 - 1.2 * (i - 1) / (n - 1)) * wide
					local dx, dz = cos(a) * strip, -sin(a) * strip
					paper[s * n + i].CFrame = base * F(sign * (x + dx / 2), 0, z + dz / 2) * A(0, sign * a, 0) * UPRIGHT
					bow[i] = { x + dx / 2, z + dz / 2 }
					x += dx
					z += dz
				end
				local function on(k: number, y: number, off: number): Vector3
					local q = bow[clamp(math.floor(k * n + 0.5), 1, n)]
					return (base * F(sign * q[1], y, q[2] - off)).Position
				end
				local pg = if s == 0 then right else left
				T.layBar(pg.edge[1], (base * F(sign * x, h, z - 0.4)).Position, (base * F(sign * x, -h, z - 0.4)).Position)
				for i, p in pg.rows do
					local y = h * (0.92 - i * 1.7 / #pg.rows)
					local k = if (i * 7 + s * 2) % 3 == 0 then 0.62 else 0.86
					T.layBar(p, on(0.24, y, 0.75), on(k, y, 0.75))
				end
				local lid = base * A(0, sign * b, 0) * F(0, 0, 0.7)
				board[s * 3 + 1].CFrame = lid * F(sign * w * 0.54, tall * 0.54, 0) * ACROSS
				board[s * 3 + 2].CFrame = lid * F(sign * w * 0.54, -tall * 0.54, 0) * ACROSS
				board[s * 3 + 3].CFrame = lid * F(sign * w * 1.04, 0, 0) * UPRIGHT
				stud[s * 2 + 1].CFrame = lid * F(sign * w * 1.04, tall * 0.55, -0.4) * A(0, 0, sign * -0.8)
				stud[s * 2 + 2].CFrame = lid * F(sign * w * 1.04, -tall * 0.55, -0.4) * A(0, 0, sign * 0.8)
			end
			spine.CFrame = cf * F(0, 0, 1) * A(0, 0, pi / 2)
			for i = 1, 4 do
				band[i].CFrame = cf * F(0, tall * (i - 2.5) * 0.3, 1) * A(0, 0, pi / 2)
			end
			ribbon.CFrame = cf * F(0.2, -tall * 0.72, -0.1) * A(0.12, 0, 0.1)
			lamp.CFrame = cf * F(0, tall * 0.2, -tall * 0.55)
			-- (the page on its way over is light, no paper)
			local show = turn ~= nil and turn > 0 and turn < 1
			local a = b + (pi - 2 * b) * (turn or 0)
			local function at(r: number, y: number): Vector3
				return if show then (cf * A(0, a, 0) * F(r, y, if a > pi / 2 then 1 else -1)).Position else FAR + V(r, y, 0)
			end
			T.layBar(over.edge[1], at(0.4, h), at(w * 0.94, h))
			T.layBar(over.edge[2], at(w * 0.94, h), at(w * 0.94, -h))
			T.layBar(over.edge[3], at(w * 0.94, -h), at(0.4, -h))
			for i, p in over.rows do
				local y = h * (0.92 - i * 1.7 / #over.rows)
				T.layBar(p, at(w * 0.14, y), at(w * (0.55 + ((i * 7 + 2) % 5) * 0.07), y))
			end
		end, { left = left, right = right, wide = w, ink = INK }
	end
	ON.encore = {
		open = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 4.6
			local tall = 15 * M.broad(I) ^ 0.5
			local dir = K.flat(I.to - I.at)
			local g = I.ground(I.to) + dir * min(7, I.radius * 0.4)
			local parts, put, inside = bookOf(I, tall, left + 1)
			local h
			h = T.stand(d, "book", parts, left + 0.6, function(s, dt, t)
				if s.turn then
					s.turn += dt / 0.3
					if s.turn >= 1 then
						s.turn = nil
					end
				end
				s.ink = max(0, s.ink - dt * 2)
				-- (what it has just read out is still warm)
				for _, p in inside.left.rows do
					p.Color = inside.ink:Lerp(P.accent, min(1, s.ink))
				end
				if s.shut then
					-- (it lies down on them, shutting as it comes)
					local u = min(1, (t - s.shut) / s.time)
					local e = u * u
					local a = s.goal + dir * inside.wide * 0.5
					put(look(s.from:Lerp(a + UP * 1.6, e), -dir) * A(-0.3 * (1 - e), 0, pi / 2 * e), 1 - soft(u * 1.15))
				else
					local come = out(min(1, t / 0.45))
					s.at = g + UP * (tall * 0.55 + 3.4 - (1 - come) * tall * 0.9 + sin(t * 1.4) * 0.35)
					put(look(s.at, -dir) * A(-0.3, 0, 0), soft((t - 0.12) / 0.4), s.turn and soft(s.turn))
				end
			end)
			h.ink, h.at = 0, g
			X.ring(P, I.ground(I.to), I.radius)
			X.dust(P, g, I.radius * 0.6, { n = 8 })
			K.landSound(I, I.to, 0.6)
			T.stand(d, "edge", T.edge(I, I.to, I.radius, left), left)
		end,
		page = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "book")
			local from = if h then h.at else I.to + UP * 14
			if h then
				h.turn, h.ink = 0.01, if d.of == 1 then 2.4 else 1
			end
			local ends = {}
			for i, at in I.targets do
				ends[i] = up_(I, at, 0.6)
			end
			for i = #ends + 1, 3 do
				ends[i] = I.ground(I.to) + round(i * 2.1 + (d.k or 1)) * I.radius * 0.45
			end
			local dir = K.flat(I.to - I.at)
			local side = V(-dir.Z, 0, dir.X)
			X.later(0.14, function()
				for i = 1, if d.of == 1 then 1 else 3 do
					local b = ends[i]
					local a = from + side * (i - 2) * 4 + UP * (i % 2) * 2
					X.beam(P, a, b, 2.2, { hold = 0.2 })
					X.ring(P, I.ground(b), 4.5)
					tap(I, b, 4)
					X.sparks(P, b, 5, { n = 9 })
				end
				K.landSound(I, ends[1], 0.5)
			end)
			for i = 1, 3 do
				M.hoop(P, from - dir * (1 + i), -dir, 4 + i * 1.5, 0.4, i * 0.05, 0.34)
			end
			X.petals(P, from - UP * 3, 5, 6, { rise = -3, life = 0.9 })
			K.sound("cast", I.at, 0.5, 0.8 + (d.k or 1) * 0.1)
		end,
		shut = function(d, I)
			local h = T.held(d, "book")
			local g = I.ground(I.at)
			if h then
				h.shut, h.time, h.from, h.goal = h.t or 0, d.time or 0.34, h.at, g
			end
			X.mark(K.lookOf(I), g, I.radius, (d.time or 0.34) + 0.05)
			K.sound("cast", I.at, 0.6, 0.6)
		end,
		slam = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			X.dim(P, 0.4, 0.3)
			X.blow(P, g + UP * 2, 5, { R = r * 0.7 })
			X.shockwall(P, g, r, { h = 3 })
			X.dust(P, g, r, { n = 16 })
			K.debrisAt(I, g, 9)
			-- (all its loose pages, thrown out from under it)
			for i = 1, K.Q(16) do
				local w = round(i * 2.4)
				local p = T.bar(g, g + UP, 0.3, if i % 3 == 0 then P.accent else P.hot, 1.2, NEON, 0.05)
				local a = g + w * r * 0.3 + UP
				local b = g + w * r * (0.8 + rnd() * 0.3) + UP * (4 + rnd() * 7)
				T.layBar(p, a, a + round(i) * 2.4)
				K.tween(p, 0.6, { CFrame = look(b, round(i * 1.7) + UP * 0.4) * LAY }, Enum.EasingStyle.Quad)
				K.tween(p, 0.4, { Transparency = 1 }, nil, nil, 0.6)
			end
			K.landSound(I, I.at, 1)
			X.later(0.55, function()
				T.drop(d.n, "book", 0.4)
				T.drop(d.n, "edge", 0.3)
			end)
		end,
	}

	-- ══ prism: seven colours ═════════════════════════════════════════════════
	local BAND = {
		Color3.fromRGB(255, 62, 62), -- art: the seven colours of a rainbow
		Color3.fromRGB(255, 146, 40), -- art: the same
		Color3.fromRGB(255, 222, 60), -- art: the same
		Color3.fromRGB(72, 222, 96), -- art: the same
		Color3.fromRGB(60, 206, 255), -- art: the same
		Color3.fromRGB(70, 104, 255), -- art: the same
		Color3.fromRGB(186, 84, 255), -- art: the same
	}
	ON.prism = {
		rise = function(d, I)
			local P = K.lookOf(I)
			local left, far = d.left or 3, d.range or 70
			local parts = {}
			local glass = Color3.fromRGB(226, 240, 255) -- art: clear crystal
			local gem = {
				M.facet(I, V(4.4, 8, 4.4), F(FAR), left + 0.3, "double", glass),
				M.facet(I, V(1.8, 3.6, 1.8), F(FAR), left + 0.3, "double", glass:Lerp(P.hue, 0.25)),
				M.facet(I, V(1.8, 3.6, 1.8), F(FAR), left + 0.3, "double", glass:Lerp(P.hue, 0.25)),
			}
			join(parts, gem)
			local ray, heart = {}, {}
			for i = 1, 7 do
				ray[i] = T.bar(FAR, FAR + UP, 2.6, BAND[i], left + 0.3, NEON, 0.1)
				heart[i] = T.bar(FAR, FAR + UP, 0.8, BAND[i]:Lerp(WHITE, 0.6), left + 0.3, NEON, 0)
				table.insert(parts, ray[i])
				table.insert(parts, heart[i])
			end
			local lead = T.bar(FAR, FAR + UP, 0.8, WHITE, left + 0.3, NEON, 0)
			table.insert(parts, lead)
			local halo, putHalo = hoopOf(12, 0.3, P.hot, left + 0.3, 0)
			join(parts, halo)
			local lamp = orb(I, 1.6, left + 0.3, WHITE)
			K.light(lamp, P.hot, 26, 2.4)
			table.insert(parts, lamp)
			local h
			h = T.stand(d, "prism", parts, left, function(s, dt, t)
				local cf = stance(I)
				s.k += (s.goal - s.k) * min(1, dt * 6)
				local come = out(min(1, t / 0.3))
				local way = cf.LookVector
				local mid = (cf * F(0, 1.6 * come - 6 * (1 - come), -6.5)).Position
				gem[1].CFrame = F(mid) * A(0, t * 1.4, 0)
				for i = 2, 3 do
					local q = t * 2 + i * pi
					gem[i].CFrame = F(mid + round(q) * 3.4 + UP * sin(t * 3 + i) * 1.2) * A(0, -t * 2, 0.3)
				end
				lamp.CFrame = F(mid)
				putHalo(look(mid, way), 4.4 + sin(t * 5) * 0.2, t * 0.9)
				T.layBar(lead, I.caster() + UP * 0.6, mid)
				local long = far * out(clamp((t - 0.22) / 0.25, 0, 1)) + 0.2
				for i = 1, 7 do
					local a = (i - 4) / 3 * 0.85 * (1 - s.k)
					local dir = T.turn(way, a)
					-- (closed, they wind round one another like a rope)
					local q = i / 7 * 2 * pi + t * 9
					local off = (cf:VectorToWorldSpace(V(cos(q), sin(q), 0))) * 0.9 * s.k
					local from = mid + dir * 1.5
					T.layBar(ray[i], from, mid + dir * long + off + UP * 0.5 * (1 - s.k))
					T.layBar(heart[i], from, mid + dir * long + off + UP * 0.5 * (1 - s.k))
				end
			end)
			h.k, h.goal = 0, 0
			X.ring(P, I.ground(I.at), 7)
			K.sound("cast", I.at, 0.7, 1)
		end,
		beams = function(d, I)
			local h = T.held(d, "prism")
			if h then
				h.goal = d.k or 0
			end
			for i, at in I.targets do
				if i <= 3 then
					local P = K.lookOf(I)
					local c = BAND[(i * 3 + math.floor((d.k or 0) * 7)) % 7 + 1]
					local m = up_(I, at, 0.6)
					for j = 1, 2 do
						local w = round(rnd() * 6.3) * (2 + 2 * (d.k or 0))
						X.line(P, m, m + w + UP * (rnd() * 3), 0.5, 0.06, 0.24, { grow = true, fold = true, color = c, color1 = c, bright = 1.6 })
					end
				end
			end
			if (d.k or 0) >= 1 then
				K.sound("cast", I.at, 0.2, 1.5)
			end
		end,
		white = function(d, I)
			local P = K.lookOf(I)
			local dir, L, k = K.flat(I.dir), d.range or 60, d.k or 0
			local a = I.at + dir * 5 + UP * 1.2
			local b = I.at + dir * L + UP * 1.2
			T.drop(d.n, "prism", 0.12)
			X.dim(P, 0.35, 0.3)
			X.beam(P, a, b, 5 + 3 * k, { hold = 0.25 })
			-- (the seven of them wind round it, and when it is gone a rainbow stands over where it went)
			local side = V(-dir.Z, 0, dir.X)
			for i = 1, 7 do
				local q = i / 7 * 2 * pi
				local out_ = side * cos(q) + UP * sin(q)
				X.line(P, a + out_ * 0.6, b + out_ * 1.2, 0.5, 1.3 + k * 0.7, 0.5, { t0 = i * 0.012, grow = true, bend = (side * cos(q + 1.4) + UP * sin(q + 1.4)) * (5 + 4 * k), color = BAND[i], color1 = BAND[i]:Lerp(WHITE, 0.3), bright = 2 })
				local wide, mid = 17 - i * 1.1 + 3 * k, I.ground(a + dir * L * 0.42)
				X.line(P, mid - side * wide, mid + side * wide, 0.98, 0.98, 1.6, { t0 = 0.5 + i * 0.03, grow = true, bend = UP * wide * 1.15, color = BAND[i], color1 = BAND[i], bright = 1.6 })
			end
			-- (and a ring of each of them, one after another, out of it)
			for i = 1, 7 do
				local at = a + dir * (i / 7.5 * L)
				X.later(i * 0.03, function()
					local Pi = table.clone(P)
					Pi.hue, Pi.hot = BAND[i], BAND[i]:Lerp(WHITE, 0.35)
					M.hoop(Pi, at, dir, 5 + i * 0.7 + 2 * k, 0.55, 0, 0.6)
					X.ring(Pi, I.ground(at), 6 + i * 0.6)
				end)
			end
			for i, at in I.targets do
				if i <= 5 then
					X.later((at - a):Dot(dir) / L * 0.2, function()
						tap(I, up_(I, at, 0.6), 5 + 2 * k)
					end)
				end
			end
			K.landSound(I, I.at, 0.8 + 0.2 * k)
		end,
	}

	-- ══ cyclone: a storm you steer ═══════════════════════════════════════════
	ON.cyclone = {
		rise = function(d, I)
			local P = K.lookOf(I)
			local R, left = I.radius, d.left or 5
			local tall = clamp(R * 1.25, 16, 30)
			local wind = P.hue:Lerp(P.deep, 0.18)
			local parts, puts = {}, {}
			local many = 6
			for i = 1, many do
				local bars, put = rim(12, 0.26, if i % 2 == 0 then P.hot else wind, left + 0.4, 0.05)
				puts[i] = put
				join(parts, bars)
			end
			-- (what it is made of: the dust of the street, thick at its foot)
			local grey = P.deep:Lerp(P.hue, 0.45)
			local body = M.puffs(I, K.Q(11), 7, grey, left + 0.4, { thick = 0.8, rate = 7, tint = 0.3 })
			join(parts, body)
			local rocks = {}
			for i = 1, 7 do
				local s = 1.1 + (i * 0.37) % 1.1
				rocks[i] = M.stone(I, V(s, s * 1.2, s * 0.6), F(FAR), left + 0.4, if i % 2 == 0 then "slabA" else "slabB")
				table.insert(parts, rocks[i])
			end
			local h
			h = T.stand(d, "storm", parts, left, function(s, dt, t)
				s.at = s.at:Lerp(s.goal, min(1, dt * 7))
				local g = I.ground(s.at)
				local come = out(min(1, t / 0.5))
				s.mid = g
				local function wide(q: number): number
					return (1.6 + (R * 0.62 - 1.6) * q ^ 1.5) * (0.4 + 0.6 * come)
				end
				-- (it leans the way it goes, and sways)
				local function bend(q: number): Vector3
					return s.lean * q * q * 5 + round(t * 2.2 + q * 4) * q * 1.4
				end
				s.lean = s.lean:Lerp((s.goal - s.at) * 0.35, min(1, dt * 4))
				for i = 1, many do
					local q = (i - 0.6) / many
					puts[i](g + UP * (q * tall * come + 0.3) + bend(q), wide(q), -t * (7.5 - i * 0.7) + i)
				end
				s.wide, s.bend, s.high = wide, bend, tall * come
				for i, p in body do
					local q = (i - 0.5) / #body
					local r = wide(q)
					local a = i * 2.4 - t * (4.6 - q * 2)
					local size = 2.6 + r * 1.15
					p.Size = V(size, tall / #body * 2, size * 0.94)
					p.CFrame = F(g + UP * (q * tall * come + 0.8) + bend(q) + round(a) * r * 0.42) * A(0, a, 0)
				end
				for i, p in rocks do
					local q = (t * 0.16 + i / 7) % 1
					local a = i * 2.4 - t * (5 - q * 2)
					p.CFrame = F(g + UP * (q * tall * 0.9 + 0.8) + bend(q) + round(a) * (wide(q) + 0.8)) * A(t * 5 + i, t * 4, i)
				end
				-- (ribbons of it, up and round, one after another)
				s.next -= dt
				if s.next <= 0 and t < left - 0.7 then
					s.next = 0.14
					local a0, fast = rnd() * 6.3, 6.5 + rnd() * 2
					local over = 0.9 + rnd() * 0.3
					X.tail(P, function(u)
						local q = clamp(u / over, 0, 1)
						return s.mid + UP * (q * tall + 0.4) + bend(q) + round(a0 - u * fast) * wide(q) * 1.06
					end, over, { w = 1.3 + rnd() * 0.9, lag = 0.34, color = P.hot, color1 = P.hue, bright = 1.5 })
				end
				s.dust -= dt
				if s.dust <= 0 then
					s.dust = 0.3
					X.dust(P, g, 4, { n = 4 })
				end
			end)
			h.at, h.goal, h.mid, h.lean, h.next, h.dust = I.ground(I.at), I.ground(I.at), I.ground(I.at), Vector3.zero, 0, 0
			-- (its body: bands of wind that run round it, row over row, three to a row)
			for i = 1, 15 do
				local row = (i - 1) % 5
				local q0, a0, fast = (row + 0.55) / 5, i * 2.094 + row * 0.7, 6.6 - row * 0.75
				X.tail(P, function(t)
					local q = q0 + sin(t * 3 + i) * 0.03
					local r = if h.wide then h.wide(q) else 2
					return h.mid + UP * (q * (h.high or 4) + 0.6) + (if h.bend then h.bend(q) else Vector3.zero) + round(a0 - t * fast) * r
				end, left - 0.15, { w = 0.8 + row * 0.3, lag = 0.3, color = P.hot, color1 = P.hue, bright = 1.5 })
			end
			K.landSound(I, I.at, 0.6)
		end,
		at = function(d, I)
			local h = T.held(d, "storm")
			if h then
				h.goal = I.ground(I.at)
			end
		end,
		catch = function(_d, I)
			local P = K.lookOf(I)
			local a, b = I.at, I.to
			X.line(P, a, b + UP * 5, 1, 0.2, 0.35, { grow = true, fold = true, bend = UP * 2 + I.right * 3, color = P.hot, color1 = P.hue, bright = 1.6 })
			X.ring(P, I.ground(a), 3)
			X.dust(P, I.ground(a), 3, { n = 4 })
			K.sound("cast", I.at, 0.3, 1.3)
		end,
		hurl = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "storm")
			local from = (if h then h.mid else I.ground(I.at)) + UP * 9
			local time = d.time or 0.5
			T.drop(d.n, "storm", 0.3)
			local to = I.ground(I.to)
			if (d.k or 0) > 0 then
				-- (the whole storm goes with them: a rope of wind through the air)
				for i = 1, 6 do
					local a0 = i / 6 * 2 * pi
					X.tail(P, function(t)
						local u = clamp(t / time, 0, 1)
						return from:Lerp(to + UP, u) + UP * sin(u * pi) * 7 + round(a0 + t * 16) * 3.4 * (1 - u * 0.4)
					end, time + 0.05, { w = 1.4, lag = 0.2, color = P.hot, color1 = P.hue, bright = 1.6 })
				end
				X.mark(P, to, I.radius * 0.7, time)
			end
			for i = 1, 3 do
				M.hoop(P, from + UP * (i * 2 - 3), UP, 5 + i * 2, 0.4, i * 0.04, 0.5)
			end
			K.sound("cast", I.at, 0.7, 0.8)
		end,
		crash = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			X.blow(P, g + UP * 2, if (d.k or 0) > 0 then 5 else 3, { R = r * 0.7 })
			X.shockwall(P, g, r, { h = 2.6 })
			X.dust(P, g, r, { n = 14 })
			K.debrisAt(I, g, 8)
			for i, at in I.targets do
				if i <= 5 then
					X.dust(P, I.ground(at), 3, { n = 4 })
				end
			end
			K.landSound(I, I.at, if (d.k or 0) > 0 then 1 else 0.7)
		end,
	}

	-- ══ swallow: a point of nothing ══════════════════════════════════════════
	ON.swallow = {
		point = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 4.8
			local mid = g + UP * 6.5
			local parts = {}
			local ball = T.solid({ Name = "Nothing", Shape = Enum.PartType.Ball, Size = V(3, 3, 3), CFrame = F(FAR), Color = BLACK, Material = Enum.Material.Basalt }, left + 0.6)
			parts[1] = ball
			-- (what falls in glows as it goes: two rings, one flat, one tipped, and the edge of it)
			local ringA, putA = hoopOf(18, 0.55, P.hot, left + 0.6, 0)
			local ringB, putB = hoopOf(14, 0.34, P.hue, left + 0.6, 0.05)
			local edge, putEdge = hoopOf(12, 0.3, P.accent, left + 0.6, 0)
			join(parts, ringA)
			join(parts, ringB)
			join(parts, edge)
			local pit, lay = M.pool(I, 7, R * 0.42, P.deep:Lerp(BLACK, 0.55), left + 0.6)
			join(parts, pit)
			local h
			h = T.stand(d, "hole", parts, left + 0.4, function(s, dt, t)
				local come = out(min(1, t / 0.5))
				s.k += (s.fed - s.k) * min(1, dt * 8)
				s.beat = max(0, s.beat - dt * 4)
				local shut = if s.shut then clamp((t - s.shut) / s.time, 0, 1) else 0
				local size = (3.4 + 5 * s.k + s.beat * 1.2 + sin(t * 9) * 0.12) * come * (1 - soft(shut) * 0.9)
				ball.Size = V(size, size, size)
				ball.CFrame = F(mid)
				local tip = F(mid) * A(pi / 2 - 0.32, 0, 0.18)
				putA(tip, size * 0.5 + 2.1 + s.k * 1.4, -t * 3.4)
				putB(tip, size * 0.5 + 4.2 + s.k * 2 + sin(t * 2) * 0.3, -t * 2.1)
				putEdge(look(mid, K.flat(I.caster() - mid)), size * 0.5 + 0.35, t * 1.5)
				lay(g, come * (1 - shut))
				-- (light goes in, from all round, bent)
				s.next -= dt
				if s.next <= 0 and shut == 0 and t < left - 0.6 then
					s.next = math.max(s.next + 0.075, 0)
					local a0, r0 = rnd() * 6.3, R * (0.55 + rnd() * 0.45)
					local low = rnd() * 3
					local time = 0.55 + rnd() * 0.2
					X.tail(P, function(u)
						local q = clamp(u / time, 0, 1)
						local e = q * q
						return (g + UP * low):Lerp(mid, e) + round(a0 - q * 3.4) * r0 * (1 - e)
					end, time, { w = 0.8, lag = 0.16, color = P.hot, color1 = P.hue, bright = 1.8 })
				end
			end)
			h.k, h.fed, h.beat, h.next = 0, 0, 0, 0.2
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			X.dim(P, 0.4, 1)
			X.dust(P, g, R * 0.8, { n = 8, inward = true })
			K.landSound(I, I.at, 0.6)
		end,
		-- a blow it kept: a spark from there to it, and it is bigger
		feed = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "hole")
			if h then
				h.fed, h.beat = d.k or h.fed, 1
			end
			local mid = I.ground(I.to) + UP * 6.5
			X.line(P, I.at + UP, mid, 1.1, 0.2, 0.26, { grow = true, fold = true, bend = I.right * 2, color = P.accent, color1 = P.hue, bright = 2.4 })
			M.hoop(P, mid, K.flat(I.caster() - mid), 3.4 + 3 * (d.k or 0), 0.26, 0.1, 0.34)
			K.sound("cast", I.at, 0.3, 0.7 + (d.k or 0) * 0.7)
		end,
		close = function(d, I)
			local h = T.held(d, "hole")
			if h then
				h.shut, h.time = h.t or 0, d.time or 0.22
			end
			local P = K.lookOf(I)
			local mid = I.ground(I.at) + UP * 6.5
			X.dim(P, 0.6, 0.35)
			X.gather(P, function()
				return mid
			end, d.time or 0.22, { R = 9 })
			K.sound("cast", I.at, 0.7, 0.5)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 0
			local mid = g + UP * 6.5
			T.drop(d.n, "hole", 0.04)
			T.drop(d.n, "edge", 0.2)
			X.blow(P, mid, 5, { R = r * (0.6 + 0.2 * k) })
			-- (all it kept comes out at once: a wheel of it, as wide as it reached)
			local n = K.Q(14 + math.floor(8 * k))
			for i = 1, n do
				local w = round(i / n * 2 * pi)
				local far = r * (0.75 + rnd() * 0.3)
				X.line(P, mid + w * 2, g + w * far + UP * (0.6 + rnd() * 4), 2, 0.14, 0.5, { t0 = (i % 3) * 0.02, grow = true, fold = true, bend = V(-w.Z, 0, w.X) * 4, color = if i % 4 == 0 then P.accent else P.hot, color1 = P.hue, bright = 2 })
			end
			for i = 1, 3 do
				X.ring(P, g, r * (0.4 + i * 0.25), { t0 = i * 0.06 })
			end
			M.hoop(P, mid, UP, r * 0.7, 0.5, 0.02, 0.8)
			X.shockwall(P, g, r, { h = 3 })
			X.dust(P, g, r, { n = 14 })
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ toll: a bell ═════════════════════════════════════════════════════════
	ON.toll = {
		hang = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 4.6
			local beat, first = d.time or 0.95, d.k or 0.85
			local bronze = Color3.fromRGB(196, 146, 74) -- art: old bronze
			local s = clamp(R / 20, 0.8, 1.35)
			local tall = 10 * s
			local parts = {}
			local staves = {}
			for i = 1, 12 do
				-- (small and flat when it is made, then drawn out: a long one is cut to a splinter, and the bell had gaps)
				staves[i] = solid("Bell", nil, V(1, 0.3, 1), bronze:Lerp(BLACK, (i % 2) * 0.12), left + 0.6, METAL)
				staves[i].Size = V(2.7 * s, 1.5 * s, tall * 0.64)
				table.insert(parts, staves[i])
			end
			local lip = {}
			for i = 1, 14 do
				lip[i] = solid("Lip", nil, V(1, 0.3, 1), bronze:Lerp(WHITE, 0.12 - (i % 2) * 0.06), left + 0.6, METAL)
				lip[i].Size = V(2.6 * s, 1.5 * s, 1.7 * s)
				table.insert(parts, lip[i])
			end
			local cap = {}
			for i = 1, 3 do
				cap[i] = T.solid({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = V(1.5 * s, (7.4 - i * 1.9) * s, (7.4 - i * 1.9) * s), CFrame = F(FAR), Color = bronze:Lerp(BLACK, 0.1), Material = METAL }, left + 0.6)
				table.insert(parts, cap[i])
			end
			local tongue = solid("Clapper", "boulder", V(2.4, 2.8, 2.4) * s, bronze:Lerp(BLACK, 0.45), left + 0.6, METAL)
			local rod = solid("Rod", nil, V(0.7, tall * 0.7, 0.7), bronze:Lerp(BLACK, 0.45), left + 0.6, METAL)
			table.insert(parts, tongue)
			table.insert(parts, rod)
			-- (signs of light round it, and the ring it hangs from)
			local band, putBand = hoopOf(14, 0.36 * s, P.hue, left + 0.6, 0)
			local ring, putRing = hoopOf(10, 0.4 * s, P.hot, left + 0.6, 0)
			join(parts, band)
			join(parts, ring)
			local pivot = g + UP * (tall * 1.02 + 9.5)
			local facing = look(pivot, -K.flat(I.dir))
			local h
			h = T.stand(d, "bell", parts, left + 0.4, function(st, dt, t)
				local come = out(min(1, t / 0.5))
				st.ring = max(0, st.ring - dt * 1.6)
				-- (through the middle at `first`, and every `beat` after)
				local a = 0.62 * sin((t - first) / beat * pi) * min(1, t / 0.5)
				local cf = facing * F(0, (1 - come) * 16, 0) * A(0, 0, a)
				local shake = sin(t * 70) * 0.05 * st.ring
				putRing(cf * F(0, 0.9 * s, 0), 1.3 * s, 0)
				for i = 1, 3 do
					cap[i].CFrame = cf * F(0, (-1.7 + (i - 1) * 0.9) * s, 0) * A(0, 0, pi / 2)
				end
				for i = 1, 12 do
					local q = i / 12 * 2 * pi
					staves[i].CFrame = cf * A(0, q, 0) * F(0, (-2.2 - tall * 0.31) * 1, (3.6 * s) * (1 + shake)) * A(-0.2, 0, 0) * A(pi / 2, 0, 0)
				end
				for i = 1, 14 do
					local q = i / 14 * 2 * pi
					lip[i].CFrame = cf * A(0, q, 0) * F(0, -2.2 - tall * 0.66, 5 * s * (1 + shake)) * A(-0.35, 0, 0) * A(pi / 2, 0, 0)
				end
				putBand(cf * F(0, -2.2 - tall * 0.42, 0) * A(pi / 2, 0, 0), 5.2 * s * (1 + 0.12 * st.ring), t * 0.4)
				-- (its tongue lags behind it)
				local b = -a * 0.7
				local hang = cf * F(0, -2, 0) * A(0, 0, b)
				rod.CFrame = hang * F(0, -tall * 0.35, 0)
				tongue.CFrame = hang * F(0, -tall * 0.72, 0)
			end)
			h.ring = 0
			-- (where it passes the middle: a line on the floor under it, that is when to press)
			local lines, putLine = rim(14, 0.34, P.hue, left, 0.1)
			T.stand(d, "under", lines, left, function(_s, _dt, t)
				local near = 1 - min(1, math.abs(((t - first) / beat + 0.5) % 1 - 0.5) * 2)
				putLine(g + UP * 0.12, 3 + 5 * (1 - near) * s, t * 0.6)
			end)
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			X.dust(P, g, R * 0.6, { n = 6 })
			K.landSound(I, I.at, 0.5)
		end,
		toll = function(d, I)
			local P = K.lookOf(I)
			local g, r, last = floorOf(I, I.at), I.radius, d.k == d.of
			local h = T.held(d, "bell")
			if h then
				h.ring = 1
			end
			local mouth = g + UP * 10
			for i = 1, 3 do
				X.ring(P, g, r * (0.42 + i * 0.2), { t0 = i * 0.07 })
				M.hoop(P, mouth - UP * (i * 2.6 - 3), UP, 5 + i * 2.6, 0.5, i * 0.06, 0.5)
			end
			X.shockwall(P, g, r, { h = 1.6 })
			X.dust(P, g, r, { n = 7 })
			K.landSound(I, I.at, if last then 1 else 0.6)
			if last then
				X.blow(P, g + UP * 3, 5, { R = r * 0.7 })
				K.debrisAt(I, g, 7)
				X.later(0.5, function()
					T.drop(d.n, "bell", 0.5)
					T.drop(d.n, "under", 0.3)
					T.drop(d.n, "edge", 0.3)
				end)
			end
		end,
		-- in time: the sound comes down as a pillar, and stands on every one of them
		loud = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			for i = 1, K.Q(10) do
				local w = round(i / 10 * 2 * pi + (d.k or 1))
				X.line(P, g + w * 3 + UP * 11, g + w * r * 0.55, 1.4, 2.4, 0.36, { grow = true, fold = true, color = P.accent, color1 = P.hue, bright = 1.8 })
			end
			M.hoop(P, g + UP * 1.4, UP, r * 0.8, 0.5, 0, 0.9)
			X.ring(P, g, r, { color = P.accent })
			for i, at in I.targets do
				if i <= 5 then
					local m = up_(I, at, 0.6)
					for j = 1, 3 do
						M.hoop(P, m + UP * (j * 1.3 - 2.6), UP, 2.4, 0.34, j * 0.04, 0.3)
					end
					nip(I, m, 1.6)
				end
			end
			K.landSound(I, I.at, 0.8)
		end,
	}

	-- ══ orbits: three stars round you ════════════════════════════════════════
	local TURNS = { 2, -1, 1 } -- (as server/HunterLive/PlaysMagic6 has them)
	ON.orbits = {
		stars = function(d, I)
			local P = K.lookOf(I)
			local R, left, every = I.radius, d.left or 6.4, d.time or 2
			local parts = {}
			local tint = { P.accent, P.hue, P.hot }
			local star, belts = {}, {}
			for i = 1, 3 do
				-- (each a world of its own: a small quick one, one with a ring, a great slow sun)
				local size = 1.9 + i * 0.75
				local core_ = orb(I, size, left + 0.4, tint[i])
				K.light(core_, tint[i], 14 + i * 4, 1.8)
				local set = { core = core_, size = size, spikes = {} }
				table.insert(parts, core_)
				for j = 1, if i == 3 then 8 else 4 do
					set.spikes[j] = T.made(I, V(0.8, size * 1.5, 0.8), F(FAR), left + 0.4, "double")
					table.insert(parts, set.spikes[j])
				end
				if i == 2 then
					local ring, put = hoopOf(12, 0.3, P.hot, left + 0.4, 0)
					set.put = put
					join(parts, ring)
				end
				star[i] = set
				local belt, put = rim(16 + i * 4, 0.2 + i * 0.03, tint[i], left + 0.4, 0.25)
				belts[i] = put
				join(parts, belt)
			end
			local h
			h = T.stand(d, "orrery", parts, left, function(s, dt, t)
				local me = I.caster()
				local way = stance(I).LookVector
				local come = out(min(1, t / 0.5))
				s.since += dt
				local a0 = math.atan2(way.Z, way.X)
				-- (what is drawn turns after you, not at once)
				local gap = (a0 - s.a + pi) % (2 * pi) - pi
				s.a += gap * min(1, dt * 12)
				local g = I.ground(me)
				for i = 1, 3 do
					local r = R * 0.32 * i * come
					local a = s.a + s.since / every * TURNS[i] * 2 * pi
					local p = me + round(a) * r + UP * (0.8 + sin(t * 2 + i * 2) * 0.35)
					local set = star[i]
					s.at[i] = p
					local big = set.size * (1 + s.flare * 0.7)
					set.core.Size, set.core.CFrame = V(big, big, big), F(p)
					for j, q in set.spikes do
						local e = j / #set.spikes * 2 * pi + t * (3 - i * 0.6)
						local to = K.flat(p - me)
						local cf = look(p, to)
						q.CFrame = cf * A(0, 0, e) * F(0, big * 0.75, 0)
					end
					if set.put then
						set.put(F(p) * A(pi / 2 - 0.5, 0, 0.35), big * 1.15, t)
					end
					belts[i](g + UP * 0.12, r, t * 0.12 * TURNS[i])
				end
				s.flare = max(0, s.flare - dt * 3)
			end)
			h.since, h.a, h.flare, h.at = 0, math.atan2(I.dir.Z, I.dir.X), 0, {}
			for i = 1, 3 do
				X.tail(P, function()
					return h.at[i] or I.caster()
				end, left - 0.3, { w = 0.9 + i * 0.3, lag = 0.26, color = tint[i], color1 = P.hue, bright = 1.6 })
			end
			X.ring(P, I.ground(I.at), R)
			K.sound("cast", I.at, 0.7, 0.9)
		end,
		brush = function(d, I)
			local P = K.lookOf(I)
			nip(I, up_(I, I.at, 0.6), 1.3)
			X.ring(P, I.ground(I.at), 3)
			K.sound("cast", I.at, 0.22, 0.9 + (d.k or 1) * 0.2)
		end,
		-- one line: all three, and what goes through them
		line = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "orrery")
			local dir, L, k = K.flat(I.dir), d.range or 70, d.of or 1
			if h then
				h.since, h.flare = 0, 1
			end
			local a = I.at + UP * 0.8
			local w = (3 + 2.4 * k)
			X.beam(P, a + dir * 2.4, a + dir * L, w, { hold = 0.26 })
			for i = 1, 3 do
				local at = a + dir * I.radius * 0.32 * i
				M.hoop(P, at, dir, 3 + i * 1.2, 0.45, i * 0.03, 0.6)
				X.sparks(P, at, 5, { n = 8, dir = dir })
			end
			for i = 1, 4 do
				M.hoop(P, a + dir * (I.radius + (L - I.radius) * i / 4.4), dir, 3 + w * 0.4, 0.4, 0.08 + i * 0.03, 0.4)
			end
			for i, at in I.targets do
				if i <= 5 then
					X.later((at - a).Magnitude / L * 0.16, function()
						tap(I, up_(I, at, 0.6), 4.6)
						X.ring(P, I.ground(at), 5)
					end)
				end
			end
			K.landSound(I, I.at, 0.6 + 0.3 * k)
		end,
		gone = function(d, I)
			T.drop(d.n, "orrery", 0.6)
			X.air("mote", I.at, 6, K.Q(14), K.lookOf(I).hot)
		end,
	}

	-- ══ arcway: eight leaps, and a roof ══════════════════════════════════════
	-- a bolt that goes over in an arch
	local function over_(P: any, a: Vector3, b: Vector3, high: number, w: number, life: number)
		local was = a
		for i = 1, 4 do
			local q = i / 4
			local p = a:Lerp(b, q) + UP * sin(q * pi) * high
			X.bolt(P, was, p, { w = w, life = life, t0 = (i - 1) * 0.02 })
			was = p
		end
	end
	ON.arcway = {
		spark = function(_d, I)
			local P = K.lookOf(I)
			X.gather(P, function()
				return (stance(I) * F(0.9, 1.4, -1.6)).Position
			end, 0.16, { R = 4 })
			X.ring(P, I.ground(I.at), 5)
			K.sound("cast", I.at, 0.6, 1.2)
		end,
		leap = function(d, I)
			local P = K.lookOf(I)
			local k, left = d.k or 1, d.left or 3
			local g = I.ground(I.to)
			local tall = 15 * M.broad(I) ^ 0.5
			over_(P, I.at + UP * 1.5, I.to + UP, min(14, 3 + (I.to - I.at).Magnitude * 0.35), 0.9 + k * 0.16, 0.34)
			tap(I, up_(I, I.to, 0.6), 3.4 + k * 0.3)
			X.ring(P, g, 4 + k * 0.4)
			X.sparks(P, g + UP, 5, { n = 8 })
			K.landSound(I, I.to, 0.35 + k * 0.05)
			if d.of ~= 1 then
				return
			end
			-- (a pillar of it stays where it landed)
			local parts = {
				T.bar(FAR, FAR + UP, 1.5, P.hue, left + 0.4, NEON, 0.1),
				T.bar(FAR, FAR + UP, 0.6, P.hot, left + 0.4, NEON, 0),
			}
			for i = 1, 5 do
				parts[2 + i] = T.made(I, V(1.1, 4.4, 0.9), F(FAR), left + 0.4, "fang")
			end
			local top, putTop = rim(8, 0.36, P.hot, left + 0.4, 0)
			local foot, putFoot = rim(10, 0.34, P.hue, left + 0.4, 0)
			join(parts, top)
			join(parts, foot)
			T.stand(d, "pillar" .. k, parts, left, function(s, dt, t)
				local up = tall * out(min(1, t / 0.2))
				local jag = round(t * 31) * 0.22
				T.layBar(parts[1], g - UP * up * 0.1, g + UP * up * 1.22 + jag)
				T.layBar(parts[2], g + jag, g + UP * up * 1.22)
				for i = 1, 5 do
					local w = round(i * 1.257 + k)
					local high = 4.2 * out(min(1, t / 0.15))
					parts[2 + i].CFrame = M.stood(g + w * 1.6 - UP * 0.4, high, w * 0.42)
				end
				putTop(g + UP * up, 1.5 + sin(t * 20) * 0.12, t * 4)
				putFoot(g + UP * 0.12, 3, -t * 1.5)
				s.next = (s.next or 0) - dt
				if s.next <= 0 then
					s.next = 0.22 + rnd() * 0.2
					local a = g + UP * up * rnd()
					X.bolt(P, a, a + round(rnd() * 6.3) * (2 + rnd() * 2) + UP * (rnd() - 0.5) * 3, { w = 0.35, life = 0.14 })
				end
			end)
		end,
		-- ribs from pillar to pillar, and up to one stone over the middle: the roof hangs
		arch = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 1.6
			local tall = 15 * M.broad(I) ^ 0.5
			local key = g + UP * (tall + R * 0.32)
			local feet = I.targets
			local n = #feet
			local parts, ribs = {}, {}
			local function rib(a: Vector3, b: Vector3, high: number, w: number, color: Color3)
				local set = { a = a, b = b, high = high, bars = {} }
				for j = 1, 5 do
					set.bars[j] = T.bar(FAR, FAR + UP, w, color, left + 0.5, NEON, 0)
					table.insert(parts, set.bars[j])
				end
				table.insert(ribs, set)
			end
			for i, p in feet do
				if i <= 6 then
					local a = I.ground(p) + UP * tall * 0.86
					rib(a, key, 3.4, 0.7, P.hot)
					local b = feet[i % n + 1]
					if n > 2 and b then
						rib(a, I.ground(b) + UP * tall * 0.86, 3.4, 0.45, P.hue)
					end
				end
			end
			if n < 3 then
				-- (hardly any pillars: the roof stands on its own feet)
				for i = 1, 6 do
					rib(g + round(i / 6 * 2 * pi) * R * 0.8 + UP * 2, key, 5, 0.5, P.hue)
				end
			end
			local stone_ = T.made(I, V(4, 7, 4), F(key), left + 0.5, "double")
			table.insert(parts, stone_)
			K.light(stone_, P.hot, 40, 2)
			local h
			h = T.stand(d, "roof", parts, left + 0.3, function(s, dt, t)
				if s.down then
					s.fell = min(1, s.fell + dt / 0.18)
				end
				local drop = UP * -(tall + 4) * s.fell * s.fell
				local grow = out(min(1, t / 0.4))
				for _, r in ribs do
					local was = r.a + drop
					for j, p in r.bars do
						local q = j / 5 * grow
						local at = r.a:Lerp(r.b, q) + UP * sin(q * pi) * r.high + drop
						T.layBar(p, was, at)
						was = at
					end
				end
				stone_.CFrame = F(key + drop + UP * sin(t * 3) * 0.3) * A(0, t * 2, 0)
				s.next -= dt
				if s.next <= 0 and not s.down then
					s.next = 0.12
					local r = ribs[rnd(1, #ribs)]
					X.bolt(P, r.a, r.b, { w = 0.5, life = 0.16 })
				end
			end)
			h.next, h.fell, h.down = 0.3, 0, false
			X.dim(P, 0.35, left)
			K.sound("cast", I.at, 0.6, 0.8)
		end,
		fall = function(d, I)
			local h = T.held(d, "roof")
			if h then
				h.down = true
			end
			X.mark(K.lookOf(I), I.ground(I.at), I.radius, d.time or 0.2)
			K.sound("cast", I.at, 0.6, 1.4)
		end,
		roof = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "roof", 0.08)
			for i = 1, 8 do
				T.drop(d.n, "pillar" .. i, 0.25)
			end
			X.blow(P, g + UP * 2, 5, { R = r * 0.7 })
			for i = 1, K.Q(10) do
				local at = g + round(i * 2.4) * r * math.sqrt(i / 11)
				X.bolt(P, at + UP * 26 + round(i) * 4, at, { w = 1.3, life = 0.34, t0 = (i % 4) * 0.03 })
				if i % 2 == 0 then
					X.ring(P, at, 4)
				end
			end
			for i, at in I.targets do
				if i <= 5 then
					X.bolt(P, at + UP * 30, at, { w = 2, life = 0.4 })
				end
			end
			X.shockwall(P, g, r, { h = 2.8 })
			X.dust(P, g, r, { n = 12 })
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ sunrise: the sun comes up ════════════════════════════════════════════
	ON.sunrise = {
		rise = function(d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local far, W, left, cross, whole = d.range or 60, min(d.width or 30, 40), d.left or 4.6, d.time or 1.9, d.k or 4.2
			local g0 = I.ground(I.at)
			local g1 = I.ground(I.to) + dir * 10
			local size = 21
			local parts = {}
			-- (its face: bands of light one over another, red at its foot and white at its top, in a ring of its own)
			local bands = {}
			for i = 1, 11 do
				bands[i] = T.bar(FAR, FAR + UP, 2, P.hue:Lerp(P.hot, ((i - 1) / 10) ^ 0.7), left + 0.8, NEON, 0)
				parts[i] = bands[i]
			end
			K.light(bands[6], P.hue, 60, 3)
			local flames = {}
			for i = 1, 26 do
				flames[i] = T.made(I, V(3, 9, 2), F(FAR), left + 0.8, "petal")
				table.insert(parts, flames[i])
			end
			local ringA, putA = hoopOf(26, 0.38, P.hot, left + 0.8, 0)
			join(parts, ringA)
			-- (its light on the ground: a line of fire that comes toward you, and rays behind it)
			local front, rays = {}, {}
			for i = 1, 14 do
				front[i] = T.made(I, V(2, 5, 1.4), F(FAR), cross + 0.5, "petal")
			end
			for i = 1, 9 do
				rays[i] = T.bar(FAR, FAR + UP, 0.7 + (i % 3) * 0.3, if i % 2 == 0 then P.hue else P.accent, left + 0.8, NEON, 0.12)
				table.insert(parts, rays[i])
			end
			local h
			h = T.stand(d, "sun", parts, left + 0.4, function(s, dt, t)
				local k = min(1, t / whole)
				s.flare = max(0, s.flare - dt * 1.4)
				-- (it climbs fast at first, like the real one seen from a plane, and slower the higher)
				local at = g1 + UP * (-size * 0.4 + (size * 0.4 + 19) * (1 - (1 - k) ^ 1.6))
				local big = size * (1 + s.flare * 0.45) * (0.85 + 0.03 * sin(t * 6) + 0.15 * k)
				local cf = look(at, -dir)
				for i, p in bands do
					local y = ((i - 0.5) / 11 * 2 - 1) * big * 0.5
					local c = math.sqrt(max(0.01, big * big * 0.25 - y * y)) * 1.12
					local w = big / 11 * 1.3
					p.Size = V(w, w, 1)
					T.layBar(p, (cf * F(-c, y, 0)).Position, (cf * F(c, y, 0)).Position)
				end
				for i, p in flames do
					local a = i / 26 * 2 * pi + t * 0.35
					-- (no two tongues of it alike: a rim of one length is a flower)
					local L = size * (0.24 + 0.12 * sin(t * 7 + i * 1.9) + ((i * 7) % 5) * 0.09 + s.flare * 0.6)
					p.Size = V(1.6 + L * 0.2, L, 1 + L * 0.1)
					p.CFrame = cf * A(0, 0, a + 0.12 * sin(t * 3 + i * 2)) * F(0, big * 0.47 + L * 0.42, 0.8)
				end
				putA(cf, big * 0.5 + 0.5, -t * 0.4)
				local go = min(1, t / cross)
				local line_ = g1:Lerp(g0 - dir * 3, go)
				for i, p in rays do
					local x = (i - 5) / 4
					local a = g1 + side * x * size * 0.4 + UP * 0.14
					local b = V(line_.X, g0.Y, line_.Z) + side * x * W * (0.35 + 0.65 * go) + UP * 0.14
					T.layBar(p, a, b)
				end
			end)
			h.flare = 0
			T.stand(d, "front", front, cross, function(_s, _dt, t)
				local go = min(1, t / cross)
				local mid = g1:Lerp(g0 - dir * 3, go)
				for i, p in front do
					local x = (i - 7.5) / 6.5
					local tall = (3.6 + sin(t * 16 + i * 2) * 1.2) * min(1, t / 0.2) * (1 - max(0, go - 0.85) / 0.15)
					p.Size = V(tall * 0.62, max(0.1, tall), tall * 0.4)
					p.CFrame = M.stood(I.ground(V(mid.X, g0.Y + 2, mid.Z) + side * x * W * (0.35 + 0.65 * go)) + dir * math.abs(x) * 4, tall, -dir * 0.35)
				end
			end)
			X.dim(P, 0.3, 1.2)
			K.landSound(I, I.to, 0.5)
		end,
		alight = function(d, I)
			for i, at in I.targets do
				if i <= 6 then
					M.alight(d, I, at, d.left or 3)
					nip(I, up_(I, at, 0.6), 1.4)
				end
			end
		end,
		noon = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "sun")
			if h then
				h.flare = 1
			end
			X.dim(P, 0.5, d.time or 0.25)
			K.sound("cast", I.to, 0.8, 0.6)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local dir = K.flat(I.dir)
			T.drop(d.n, "sun", 0.7)
			T.drop(d.n, "front", 0.1)
			for i, at in I.targets do
				if i > 6 then
					break
				end
				X.later((i - 1) * 0.03, function()
					local g = I.ground(at)
					X.blow(P, g + UP * 2, if i == 1 then 5 else 3, { R = 7 + 4 * k, quiet = i > 1 })
					crown(I, g, 6 + 3 * k, 6 + 5 * k, K.Q(7), "petal")
					X.ring(P, g, 8 + 3 * k)
				end)
			end
			-- (the heat of it rolls over the whole field, from the sun to you)
			X.wave(P, I.ground(I.at) + dir * (d.range or 50) * 0.5, -dir, d.range or 50, min(I.radius, 26), { speed = 120 })
			K.landSound(I, I.at, 0.7 + 0.3 * k)
		end,
	}

	-- ══ flights: as many as you can loose ════════════════════════════════════
	ON.flights = {
		draw = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3
			local g, R = I.ground(I.to), I.radius
			-- (a bow of light as tall as you are twice, bent back over you; who throws knives or axes has eight of
			-- them standing open over the shoulders)
			local parts, puts = {}, {}
			local thrown = M.flies(I) == "knife"
			for i = 1, if thrown then 8 else 0 do
				local list, put_ = M.dart(I, 0.85, left + 0.3)
				puts[i] = put_
				for _, p in list do
					table.insert(parts, p)
				end
			end
			for i = 1, if thrown then 0 else 8 do
				parts[i] = T.bar(FAR, FAR + UP, 0.5 - math.abs(i - 4.5) * 0.06, P.hue, left + 0.3, NEON, 0)
			end
			for i = 9, if thrown then 0 else 10 do
				parts[i] = T.bar(FAR, FAR + UP, 0.16, P.hot, left + 0.3, NEON, 0)
			end
			local h
			h = T.stand(d, "bow", parts, left, function(s, dt, t)
				s.kick = max(0, s.kick - dt * 5)
				local come = out(min(1, t / 0.25))
				if thrown then
					local back = stance(I) * F(0, 1.4, 1.1)
					for i, put_ in puts do
						put_(back * A(0.3, 0, (i - 4.5) * 0.4 * come) * F(0, 3.2 + s.kick * 1.8 + sin(t * 3 + i) * 0.12, 0))
					end
					return
				end
				local cf = stance(I) * F(0, 1.6, -1.4) * A(1.05, 0, 0)
				local function on(q: number): Vector3
					local a = q * 1.15
					return (cf * F(sin(a) * 5.4 * come, 0, -cos(a) * 2.6 + 0.6)).Position
				end
				for i = 1, 8 do
					T.layBar(s.parts[i], on(-1 + (i - 1) / 4), on(-1 + i / 4))
				end
				local nock = (cf * F(0, 0, 0.4 + (1 - s.kick) * 2)).Position
				T.layBar(s.parts[9], on(-1), nock)
				T.layBar(s.parts[10], on(1), nock)
			end)
			h.kick = 0
			-- (what hangs up there, one row more with every press)
			local up = {}
			for i = 1, 40 do
				up[i] = T.made(I, V(0.7, 5.4, 0.7), F(FAR), left + 2.6, "double")
			end
			local s
			s = T.stand(d, "sky", up, left + 2.4, function(st, dt, t)
				for i, p in up do
					local row = (i - 1) // 5 + 1
					if row <= st.n and row > st.fell then
						local since = t - (st.since[row] or t)
						local come = soft((since - 0.25) / 0.3)
						local at = g + round(i * 2.4) * R * 0.85 * math.sqrt((i - 0.5) / 40) + UP * (24 + (i % 3) * 2 + (1 - come) * 22)
						if come > 0 then
							p.CFrame = F(at) * A(st.lean * 0.25, i, 0)
						end
					elseif row <= st.fell and p.CFrame.Position.Y > g.Y - 30 then
						p.CFrame = F(FAR)
					end
				end
				local _ = dt
			end)
			s.n, s.fell, s.since, s.lean = 0, 0, {}, 0
			K.sound("cast", I.at, 0.5, 0.8)
		end,
		flight = function(d, I)
			local P = K.lookOf(I)
			local h, s = T.held(d, "bow"), T.held(d, "sky")
			local k = d.k or 1
			if h then
				h.kick = 1
			end
			if s then
				s.n = k
				s.since[k] = s.t or 0
			end
			local cf = stance(I)
			local a = (cf * F(0, 3, -2)).Position
			for i = 1, 6 do
				local b = (cf * F((i - 3.5) * 2.6 + (rnd() - 0.5) * 2, 40 + rnd() * 8, -14 - rnd() * 8)).Position
				X.line(P, a, b, 0.7, 0.12, 0.34, { t0 = i * 0.012, grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 2 })
				X.missile(P, a, b, 0.3 + i * 0.012, M.flies(I), { size = 1.5 })
			end
			X.ring(P, I.ground(I.at), 3.4)
			X.sparks(P, a, 3, { n = 5, dir = UP })
			K.sound("cast", I.at, 0.4, 0.9 + k * 0.06)
		end,
		turn = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "bow", 0.2)
			local s = T.held(d, "sky")
			if s then
				s.lean = 1
			end
			local g = I.ground(I.to)
			X.mark(P, g, I.radius, d.time or 0.5)
			M.hoop(P, g + UP * 22, UP, I.radius * 0.6, 0.5, 0, 0.6)
			X.dim(P, 0.3, 0.4)
			K.sound("cast", I.to, 0.6, 1.4)
		end,
		fall = function(d, I)
			local P = K.lookOf(I)
			local g, R, k = floorOf(I, I.at), I.radius, d.k or 1
			local s = T.held(d, "sky")
			if s then
				s.fell = k
			end
			-- (a few stand in the floor after; the rest are only streaks)
			for i = 1, K.Q(3) do
				local at = g + round(k * 1.7 + i * 2.1) * R * (0.2 + rnd() * 0.65)
				M.falls(I, at, i * 0.02, 0.7, 1.5)
				X.dust(P, at, 2.4, { n = 2 })
			end
			for i = 1, K.Q(9) do
				local at = g + round(rnd() * 6.3) * R * math.sqrt(rnd())
				X.line(P, at + UP * 24 - I.dir * 3, at, 0.12, 0.66, 0.22, { t0 = rnd() * 0.08, grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 1.8 })
				if i % 3 == 0 then
					X.ring(P, at, 2.4, { t0 = 0.12 })
				end
			end
			for i, at in I.targets do
				if i <= 4 then
					nip(I, up_(I, at, 0.6), 1.3)
				end
			end
			K.landSound(I, I.at, if d.k == d.of then 0.9 else 0.4)
			if d.k == d.of then
				X.shockwall(P, g, R, { h = 2 })
				X.dust(P, g, R, { n = 10 })
				K.debrisAt(I, g, 6)
				X.later(0.6, function()
					T.drop(d.n, "sky", 0.2)
				end)
			end
		end,
	}

	-- ══ overcast: a sky you load ═════════════════════════════════════════════
	ON.overcast = {
		dark = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 5.6
			local high = 25
			local dark = P.deep:Lerp(Color3.fromRGB(40, 42, 54), 0.9) -- art: a sky about to break
			local pale = dark:Lerp(Color3.fromRGB(126, 132, 156), 0.42) -- art: the edge of a storm cloud
			local n = K.Q(24)
			local parts = M.puffs(I, n, 9, dark, left, { thick = 0.9, tint = 0.08, wide = r * 0.4, flat = r * 0.2, rate = 5 })
			local seat, skin = {}, {}
			for i = 1, n do
				local far = math.sqrt((i - 0.5) / n)
				-- (the pale ones hang lowest: its underside is torn, not one sheet)
				local low = i % 3
				seat[i] = round(i * 2.4) * r * 0.98 * far + UP * ((1 - far) * 4 - (if low == 0 then 2.2 else 0))
				skin[i] = if low == 0 then pale:Lerp(dark, (i % 2) * 0.35) else dark:Lerp(BLACK, (i % 4) * 0.13)
			end
			local lamp = K.part({ Name = "Lamp", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = F(g + UP * (high - 4)), Color = P.hot, Material = NEON, Transparency = 1 }, left + 1)
			K.light(lamp, P.hot, r * 2.6, 0)
			table.insert(parts, lamp)
			local h
			h = T.stand(d, "sky", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.7))
				s.k += (s.goal - s.k) * min(1, dt * 7)
				s.glow = max(0, s.glow - dt * 4)
				for i = 1, n do
					local at = CFrame.Angles(0, t * 0.16, 0) * (seat[i] * V(2.2 - 1.2 * come, 1, 2.2 - 1.2 * come))
					parts[i].CFrame = F(g + at + UP * (high + sin(t * 1.3 + i) * 0.5)) * A(0, i * 1.7, 0)
					parts[i].Color = skin[i]:Lerp(P.hue, min(0.6, s.glow * 0.45 + s.k * 0.14))
				end
				local lit_ = lamp:FindFirstChildOfClass("PointLight")
				if lit_ then
					lit_.Brightness = s.glow * 4 + s.k * 2.5
				end
				s.next -= dt
				if s.next <= 0 then
					-- (the more it is loaded, the more of this, and the lower it hangs)
					s.next = 0.3 - 0.23 * s.k + rnd() * 0.12
					local a = g + round(rnd() * 6.3) * r * 0.85 * math.sqrt(rnd()) + UP * (high - 2.6 - rnd() * 1.4)
					X.bolt(P, a, a + round(rnd() * 6.3) * (6 + rnd() * 8) - UP * rnd() * (1 + s.k * 3), { w = 0.45 + s.k * 0.5, life = 0.18 })
					s.glow = max(s.glow, 0.5)
				end
			end)
			h.k, h.goal, h.glow, h.next = 0, 0, 0, 0.4
			T.stand(d, "edge", T.edge(I, I.at, r, left), left)
			X.dim(P, 0.45, 1.4)
			X.dust(P, g, r * 0.7, { n = 7, inward = true })
			K.landSound(I, I.at, 0.5)
		end,
		bolt = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "sky")
			if h then
				h.goal, h.glow = max(h.goal, d.k or 0), 1.3
			end
			local g = I.ground(I.at)
			local top = g + UP * 19 + round(rnd() * 6.3) * 3
			X.bolt(P, top, g, { w = 1.2, life = 0.26 })
			tap(I, up_(I, I.at, 0.6), 3)
			X.ring(P, g, 3.2)
			K.landSound(I, I.at, 0.4)
		end,
		hush = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "sky")
			if h then
				h.goal, h.glow = 1, 2
			end
			local mid = I.ground(I.at) + UP * 19
			X.dim(P, 0.65, d.time or 0.3)
			X.gather(P, function()
				return mid
			end, d.time or 0.3, { R = I.radius * 0.7 })
			X.mark(P, I.ground(I.at), I.radius, d.time or 0.3)
			K.sound("cast", I.at, 0.7, 0.6)
		end,
		drop = function(d, I)
			local P = K.lookOf(I)
			local g, r, k = floorOf(I, I.at), I.radius, d.k or 0.5
			X.blow(P, g + UP * 2, 5, { R = r * 0.7 })
			local n = K.Q(10 + math.floor(8 * k))
			for i = 1, n do
				local at = g + round(i * 2.4) * r * 0.95 * math.sqrt((i - 0.5) / n)
				X.bolt(P, at + UP * 21 + round(i * 3) * 3, at, { w = 1.1 + k * 0.7, life = 0.36, t0 = (i % 5) * 0.025 })
				if i % 2 == 0 then
					X.ring(P, at, 4.4, { t0 = (i % 5) * 0.025 })
				end
			end
			for i, at in I.targets do
				if i <= 6 then
					local f = I.ground(at)
					X.bolt(P, f + UP * 22, f, { w = 2 + k, life = 0.42 })
					tap(I, up_(I, at, 0.6), 5)
				end
			end
			X.shockwall(P, g, r, { h = 3 })
			X.dust(P, g, r, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, 0.8 + 0.2 * k)
			X.later(0.45, function()
				T.drop(d.n, "sky", 0.6)
				T.drop(d.n, "edge", 0.3)
			end)
		end,
	}

	-- ══ windwall: a wall of wind ═════════════════════════════════════════════════
	ON.windwall = {
		wall = function(d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local W, L, time = d.width or 30, d.range or 70, d.time or 2.6
			local left = d.left or time + 0.3
			local g0 = I.ground(I.at)
			local tall = 15
			-- (blades of wind side by side: the front row leans over forward, like a wave about to break; the one
			-- behind it stands)
			local n = K.Q(13)
			local parts = {}
			local inner = { core = P.hue:Lerp(P.deep, 0.45), glow = P.hue:Lerp(P.deep, 0.1), dark = P.deep }
			for i = 1, n * 2 do
				parts[i] = T.solid({ Name = "Blade", Gem = "petal", Pal = inner, Size = V(5, tall, 1.6), CFrame = F(FAR), Color = inner.core, Transparency = 0.2 }, left + 0.3)
			end
			local loads = {}
			for i = 1, 9 do
				local s = 0.9 + (i * 0.37) % 0.9
				loads[i] = M.stone(I, V(s, s * 1.3, s * 0.6), F(FAR), left + 0.3, if i % 2 == 0 then "slabA" else "slabB")
				table.insert(parts, loads[i])
			end
			-- (its ends lag behind: it bows forward)
			local function front(t: number, x: number): Vector3
				return g0 + dir * (min(1, t / time) * L - x * x * 8) + side * x * W
			end
			local h
			h = T.stand(d, "wall", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.35))
				local wide = W * 2 / n * 1.55
				for i = 1, n do
					local x = (i - (n + 1) / 2) / ((n - 1) / 2)
					local at = front(t, x)
					local h1 = tall * (0.82 + 0.18 * sin(t * 7 + i * 2.1)) * come
					parts[i].Size = V(wide, h1, wide * 0.3)
					parts[i].CFrame = M.stood(at, h1, dir * (0.5 + 0.12 * sin(t * 5 + i)) + side * 0.16 * sin(t * 3 + i * 2))
					local h2 = tall * (0.62 + 0.16 * sin(t * 6 + i * 1.7)) * come
					parts[n + i].Size = V(wide, h2, wide * 0.3)
					parts[n + i].CFrame = M.stood(at - dir * 3 + side * wide * 0.3, h2, dir * -0.12)
				end
				for i, p in loads do
					local x = ((i * 0.37) % 1) * 1.8 - 0.9
					local a = i * 2 - t * (5 + i % 3)
					p.CFrame = F(front(t, x) + dir * (2 + cos(a) * 3) + UP * (6 + sin(a) * 4.4)) * A(t * 5 + i, i, t * 4)
				end
				s.next -= dt
				if s.next <= 0 then
					s.next = math.max(s.next + 0.06, 0)
					local x = rnd() * 2 - 1
					local at = front(t, x) + UP * (0.3 + rnd() * 1.6)
					X.line(P, at, at - dir * (9 + rnd() * 9), 0.7, 0.08, 0.34, { fold = true, color = P.hot, color1 = P.hue, bright = 1.6 })
					s.n += 1
					if s.n % 3 == 0 then
						X.dust(P, I.ground(at), 5, { n = 3 })
					end
				end
			end)
			h.next, h.n = 0.1, 0
			-- (and rolling along it: up its back, over its top, down its face)
			for i = 1, 20 do
				local x, r, a0, fast = (i - 10.5) / 10, tall * (0.36 + (i % 3) * 0.07), i * 2.4, 8 + (i % 4) * 0.8
				X.tail(P, function(t)
					local a = a0 - t * fast
					return front(t, x) + side * sin(t * 2 + i) * 2 + dir * (1 + cos(a) * r * 0.75) + UP * (r + 0.8 + sin(a) * r)
				end, left - 0.2, { w = 1 + (i % 3) * 0.35, lag = 0.27, color = P.hot, color1 = P.hue, bright = 1.7 })
			end
			X.dust(P, g0, W * 0.5, { n = 12 })
			K.landSound(I, I.at, 0.7)
		end,
		sweep = function(_d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			for i, at in I.targets do
				if i <= 4 then
					local m = up_(I, at, 0.6)
					nip(I, m, 1.5)
					X.line(P, m - dir * 4, m + dir * 6, 1, 0.1, 0.3, { grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 1.8 })
					X.dust(P, I.ground(at), 3, { n = 3 })
				end
			end
			K.landSound(I, I.at, 0.35)
		end,
		["break"] = function(d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local g, W = floorOf(I, I.at), d.width or 30
			T.drop(d.n, "wall", 0.25)
			X.blow(P, g + UP * 3, 5, { R = I.radius * 0.7 })
			-- (it goes up in one great wave, from end to end)
			for i = 1, K.Q(15) do
				local x = (i - 8) / 7
				local a = g + side * x * W - dir * x * x * 7
				local tall = 12 + rnd() * 9
				X.line(P, a, a + dir * (5 + rnd() * 5) + UP * tall, 2.6, 0.2, 0.55, { t0 = math.abs(x) * 0.12, grow = true, fold = true, bend = -dir * 5, color = P.hot, color1 = P.hue, bright = 1.7 })
				if i % 3 == 0 then
					X.ring(P, a, 7, { t0 = math.abs(x) * 0.12 })
					X.dust(P, a, 5, { n = 4 })
				end
			end
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 1)
		end,
	}
	local _ = { BODY, span, places, onFoe, fade, METAL }
end
