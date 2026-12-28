--[[
	PLAYS OF SHOT AND SPELL, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysMagic does them; this
	draws them, with the same tools as client/PlayFxBlades (its header says what they are).

	Each play is one thing you can name from sixty studs: a comet, a bird, six darts over your head, a line
	drawn on the floor, a cord between two people, a flower that opens. Its body is faceted pieces
	(client/GemMesh, T.made), its light is client/FxPieces' lines; with neither to be had both are still a
	shape (client/FxFigure), never a block.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE = Color3.new(1, 1, 1)
	local NEON = Enum.Material.Neon
	local BALL = Enum.PartType.Ball
	local LAY = T.lay -- (a gem laid along the way it looks)
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random

	-- ══ what these share ══════════════════════════════════════════════════════
	local function round(a: number): Vector3
		return V(cos(a), 0, sin(a))
	end
	local function out(k: number): number
		return 1 - (1 - k) * (1 - k)
	end
	local function look(at: Vector3, dir: Vector3): CFrame
		return CFrame.lookAt(at, at + (if dir.Magnitude > 0.01 then dir else V(0, 0, -1)), if math.abs(dir.Unit.Y) > 0.98 then V(1, 0, 0) else UP)
	end
	-- a gem standing on a foot, leaning toward `lean`
	local function stood(foot: Vector3, h: number, lean: Vector3, spin: number?): CFrame
		return look(foot, UP + lean) * LAY * A(0, spin or 0, 0) * F(0, h / 2, 0)
	end
	-- something that goes where the server says it is, in the time between two beats
	local function begin(h: any, at: Vector3)
		h.at, h.from, h.goal, h.k, h.over = at, at, at, 1, 0.16
	end
	local function send(h: any, to: Vector3, over: number?)
		h.from, h.goal, h.k, h.over = h.at, to, 0, over or 0.16
	end
	local function glide(h: any, dt: number): Vector3
		h.k = min(1, h.k + dt / h.over)
		h.at = h.from:Lerp(h.goal, h.k)
		return h.at
	end
	local function orb(I: any, r: number, life: number, color: Color3?): BasePart
		return T.solid({ Shape = BALL, Size = V(r, r, r), CFrame = F(I.at), Color = color or I.pal.glow, Material = NEON, Pal = I.pal }, life)
	end
	-- a standing hoop across a way: what a shot leaves in the air it goes through
	local function hoop(P: any, at: Vector3, dir: Vector3, r: number, life: number, t0: number?, w: number?)
		local cf = look(at, dir)
		local n = if P.low then 6 else 9
		local was = (cf * F(r, 0, 0)).Position
		for i = 1, n do
			local a = i / n * 2 * pi
			local p = (cf * F(cos(a) * r, sin(a) * r, 0)).Position
			local mid = (cf * F(cos(a - pi / n) * r * 1.12, sin(a - pi / n) * r * 1.12, 0)).Position
			X.line(P, was, p, w or 0.22, w or 0.22, life, { t0 = t0, bend = mid - (was + p) / 2, color = P.hot, color1 = P.hue, bright = 3, tr = 0.1 })
			was = p
		end
	end
	-- a bird of its element: a body, two wings of three feathers that beat, a forked tail. put(cf, lift): set
	-- down, its wings so high
	local FEATHER = { { 5.4, 0.18, 0 }, { 4.6, 0.62, 0.5 }, { 3.3, 1.08, 1 } } -- (how long, how far swept back, how far down the body)
	local function bird(I: any, life: number, s: number): ({ BasePart }, (CFrame, number) -> ())
		local body = T.made(I, V(1.15, 4.2, 1.05) * s, F(I.at), life, "double")
		local parts = { body }
		local wings, tail = {}, {}
		for side = -1, 1, 2 do
			for i, f in FEATHER do
				local p = T.made(I, V(1.5, f[1], 0.5) * s, F(I.at), life, "petal")
				table.insert(parts, p)
				table.insert(wings, { p, side, f, i })
			end
			local t = T.made(I, V(0.9, 3, 0.4) * s, F(I.at), life, "petal")
			table.insert(parts, t)
			table.insert(tail, { t, side })
		end
		local head = orb(I, 0.95 * s, life)
		table.insert(parts, head)
		return parts, function(cf: CFrame, lift: number)
			body.CFrame = cf * LAY
			head.CFrame = cf * F(0, 0.2 * s, -2.1 * s)
			for _, w in wings do
				local side, f = w[2], w[3]
				-- (the far feathers beat a little behind the first)
				local up = lift * (1 - (w[4] - 1) * 0.22)
				w[1].CFrame = cf * F(side * 0.35 * s, 0.25 * s, (f[3] - 0.7) * s) * A(0, -side * f[2], 0) * A(0, 0, side * (-pi / 2 + up)) * A(0, pi / 2, 0) * F(0, f[1] * 0.48 * s, 0)
			end
			for _, t in tail do
				t[1].CFrame = cf * F(0, 0.05 * s, 1.5 * s) * A(pi / 2 - 0.12, 0, 0) * A(0, 0, t[2] * 0.3) * F(0, 1.4 * s, 0)
			end
		end
	end
	-- what a thing in flight leaves behind it: small pieces of itself that shrink and hang
	local function shed(I: any, h: any, dt: number, every: number, size: number)
		h.shed = (h.shed or 0) - dt
		if h.shed > 0 then
			return
		end
		h.shed = every
		local B = K.body(I, 1)
		local at = h.at + V((rnd() - 0.5) * size, 0.5 + (rnd() - 0.5) * size, (rnd() - 0.5) * size)
		local spin = CFrame.Angles(rnd() * 6, rnd() * 6, 0)
		X.part(K.lookOf(I), nil, { Name = "Shed", Gem = "double", Size = V(0.5, 1.6, 0.5) * size, CFrame = F(at) * spin, Color = if rnd() < 0.4 then I.pal.glow else B.color, Material = B.material or Enum.Material.Neon }, 0.55, function(p, k)
			p.Size = V(0.5, 1.6, 0.5) * size * max(0.03, 1 - k)
			p.CFrame = F(at - V(0, k * 0.6, 0)) * spin
		end)
	end
	-- a bite: what works several times a second leaves two short cuts and a few sparks. (A whole blow drawn
	-- as often hid the thing that did it)
	local function nip(I: any, at: Vector3, k: number?)
		local P = K.lookOf(I)
		local size = k or 1
		X.sparks(P, at + V(0, 0.8, 0), 2.4 * size, { n = 5 })
		for i = 1, 2 do
			local way = round(rnd() * 6) * 1.7 * size
			local up = V(0, (rnd() - 0.2) * 1.6 * size, 0)
			X.line(P, at + V(0, 0.8, 0) + way + up, at + V(0, 0.6, 0) - way - up, 0.5 * size, 0.1, 0.2, { fold = true, t0 = (i - 1) * 0.05, color = I.pal.glow, color1 = I.pal.core })
		end
	end
	-- a hit no bigger than what made it: a point of light, a few sparks. (T.small and T.land are the whole blow
	-- of a class's own hand: one of those for a move, and never two within half a second)
	local function tap(I: any, at: Vector3, r: number?, dir: Vector3?)
		X.blow(K.lookOf(I), at + V(0, 0.6, 0), 1, { R = r or 2.4, quiet = true, dir = dir })
	end
	-- round whoever does it
	local function self_(r: number, k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.ward(P, function()
				return I.caster()
			end, r, 0.5, k)
		end
	end
	local function hand(k: number)
		return function(_d: any, I: any, P: any, B: any)
			B.muzzle(P, I.at, I.dir, k)
		end
	end

	-- ══ guided ═══════════════════════════════════════════════════════════════
	ON.guided = {
		fly = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 2.6
			local h: any
			if d.form == "bird" then
				local parts, put = bird(I, left, 1.15 + I.tier * 0.05)
				h = T.stand(d, "it", parts, left + 0.1, function(s, dt, t)
					local at = glide(s, dt) + V(0, 1, 0)
					shed(I, s, dt, 0.05, 1)
					s.way = s.way:Lerp(s.dir, min(1, dt * 14))
					-- (it leans into its turns)
					local bank = clamp(s.way.X * s.dir.Z - s.way.Z * s.dir.X, -1, 1) * 1.6
					put(look(at, s.way) * A(0, 0, -bank), 0.3 + sin(t * 13) * 0.5)
				end)
				h.way, h.dir = I.dir, I.dir
				begin(h, I.at)
				for side = -1, 1, 2 do
					X.tail(P, function()
						local s = V(-h.way.Z, 0, h.way.X) * side * 5
						return h.at + s + V(0, 2.4, 0) + h.way * -1.5
					end, left, { w = 0.6, lag = 0.26 })
				end
			elseif d.form == "comet" then
				local parts = { T.made(I, V(1.7, 3.6, 1.7), F(I.at), left, "double"), T.made(I, V(2.6, 2.6, 2.6), F(I.at), left, "cluster") }
				for i = 1, 5 do
					table.insert(parts, T.made(I, V(0.7, 2.4, 0.7), F(I.at), left, "fang"))
				end
				K.light(parts[1], I.pal.glow, 16, 2)
				local was = {}
				for i, p in parts do
					was[i] = p.Size
				end
				h = T.stand(d, "it", parts, left + 0.1, function(s, dt, t)
					local at = glide(s, dt) + V(0, 0.5, 0)
					s.way = s.way:Lerp(s.dir, min(1, dt * 12))
					local g = 0.8 + 1.1 * min(1, t / left) -- (it grows as long as it flies)
					shed(I, s, dt, 0.035, 0.9 * g)
					local cf = look(at, s.way) * A(0, 0, t * 5)
					for i, p in s.parts do
						p.Size = was[i] * g
						if i == 1 then
							p.CFrame = cf * LAY
						elseif i == 2 then
							p.CFrame = cf * F(0, 0, 0.9 * g) * A(pi / 2, 0, 0) -- (it trails its own points behind it)
						else
							p.CFrame = cf * A(0, 0, i * 2 * pi / 5) * F(0, 0.75 * g, 0.7 * g) * A(pi / 2 - 0.5, 0, 0) * F(0, 0.9 * g, 0)
						end
					end
				end)
				h.way, h.dir = I.dir, I.dir
				begin(h, I.at)
				X.tail(P, function()
					return h.at + V(0, 0.5, 0)
				end, left, { w = 2.6, lag = 0.42, tr = 0.25, bright = 2.4 })
				X.tail(P, function()
					return h.at + V(0, 0.5, 0)
				end, left, { w = 0.8, lag = 0.3 })
			elseif d.form == "swarm" then
				local n = K.Q(26)
				local parts = {}
				for i = 1, n do
					local z = 0.8 + (i % 3) * 0.28
					table.insert(parts, T.made(I, V(0.9, 2.2, 0.9) * z, F(I.at), left, if i % 3 == 0 then "double" else "fang"))
				end
				h = T.stand(d, "it", parts, left + 0.3, function(s, dt, t)
					local at = glide(s, dt)
					local go = K.flat(s.goal - s.from)
					local lean = if (s.goal - s.from).Magnitude > 0.5 then go * 1.2 else Vector3.zero
					for i, p in s.parts do
						-- (each on a round of its own, fast, some high and some low)
						local a = t * (5 + i % 4) * (if i % 2 == 0 then -1 else 1) + i * 2.4
						local r = s.r * (0.16 + 0.74 * ((i * 0.37) % 1))
						local spot = at + round(a) * r + V(0, 0.9 + sin(t * 6 + i * 1.7) * (2.6 - 1.6 * r / s.r), 0) + lean
						p.CFrame = look(spot, round(a + (if i % 2 == 0 then -1 else 1) * pi / 2)) * LAY
					end
				end)
				h.r = I.radius
				begin(h, I.at)
				local rim = T.edge(I, I.at, 1, left)
				T.stand(d, "rim", rim, left + 0.1, function(s, _dt, _t)
					local g = I.ground(h.at)
					for i, p in s.parts do
						local a, b = i / #s.parts * 2 * pi, (i + 0.55) / #s.parts * 2 * pi
						T.layBar(p, g + round(a) * h.r + V(0, 0.06, 0), g + round(b) * h.r + V(0, 0.06, 0))
					end
				end)
			else
				-- (a pillar of light, as tall as a house, with a floor of light where it stands)
				local parts = {}
				for _, x in { { I.pal.core, 0.62, 1.7 }, { I.pal.glow, 0.45, 1 }, { WHITE, 0.05, 0.4 } } do
					local p = T.solid({ Name = "Tube", Shape = Enum.PartType.Cylinder, Size = V(4, 1, 1), Color = x[1], Material = NEON, Transparency = x[2] }, left)
					table.insert(parts, p)
				end
				for _ = 1, K.Q(6) do
					table.insert(parts, T.made(I, V(0.8, 1.9, 0.5), F(I.at), left, "petal"))
				end
				K.light(parts[2], I.pal.glow, 22, 2)
				local wide = { 0.62, 0.36, 0.12 }
				h = T.stand(d, "it", parts, left + 0.1, function(s, dt, t)
					local g = I.ground(glide(s, dt))
					local open = out(min(1, t / 0.25))
					for i, p in s.parts do
						if i <= 3 then
							local w = max(0.3, s.r * wide[i] * 2 * open * (1 + sin(t * 9 + i) * 0.05))
							p.Size = V(p.Size.X, w, w)
							T.layBar(p, g, g + V(0, 30, 0))
						else
							-- (what it is made of climbs round it)
							local a = i * 1.05 + t * 2.2
							local up = (t * 5 + i * 2.6) % 12
							p.CFrame = F(g + round(a) * s.r * 0.95 + V(0, up, 0)) * A(0, -a, 0.35)
						end
					end
					s.next = (s.next or 0) - dt
					if s.next <= 0 then
						s.next = 0.5
						X.ring(P, g, s.r, { life = 0.5 })
					end
				end)
				h.r = I.radius
				begin(h, I.at)
				local rim = T.edge(I, I.at, 1, left)
				T.stand(d, "rim", rim, left + 0.1, function(s, _dt, _t)
					local g = I.ground(h.at)
					for i, p in s.parts do
						local a, b = i / #s.parts * 2 * pi, (i + 0.55) / #s.parts * 2 * pi
						T.layBar(p, g + round(a) * h.r + V(0, 0.06, 0), g + round(b) * h.r + V(0, 0.06, 0))
					end
				end)
			end
			K.sound("cast", I.at, 0.5, if d.form == "bird" then 1.3 else 0.9)
		end,
		go = function(d, I)
			local h = T.held(d, "it")
			if h then
				send(h, I.to, if d.radius then 0.18 else 0.13)
				if d.dir then
					h.dir = I.dir
				end
				if d.radius then
					h.r = d.radius
				end
			end
		end,
		pass = function(d, I)
			-- (a pass: the edge of a wing through them)
			tap(I, I.at, 2.8, I.dir)
			local side = V(-I.dir.Z, 0, I.dir.X)
			K.crescent(look(I.at + V(0, 1, 0), I.dir) * A(0, 0, if (d.k or 1) % 2 == 0 then 0.5 else -0.5), 4.5, I.pal.core, 0.22, 10, 0.7)
			K.slash(I.at + V(0, 1.4, 0) - side * 3.4, I.at + V(0, 1.4, 0) + side * 3.4, I.pal.glow, 0.4, 0.2)
			K.landSound(I, I.at, 0.35)
		end,
		eat = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 3 then
					nip(I, at)
				end
			end
			for i, at in I.healed do
				if i <= 3 then
					X.petals(P, at + V(0, -1, 0), 1.8, 3, { rise = 4, life = 0.8 })
				end
			end
			if d.form == "pillar" and #I.healed > 0 then
				K.sound("cast", I.at, 0.2, 1.4)
			end
		end,
		burst = function(d, I)
			local k = d.k or 0
			T.drop(d.n, nil, 0.03)
			local P = K.lookOf(I)
			local r = I.radius
			-- (all its points thrown outward, and what is left of it standing round the hole)
			for i = 1, K.Q(9) do
				local way = round(i * 2.4)
				K.spike(I.ground(I.at) + way * r * (0.45 + 0.3 * (i % 2)), 2.4 + 2.6 * k, 1 + k * 0.5, K.body(I, 1).color, K.body(I, 1).material or Enum.Material.Glass, 0.45, way * 0.9, i * 0.008)
			end
			X.sparks(P, I.at, r * 0.8, { n = 16 })
			T.land(I, I.at, r, 0.8 + 0.6 * k)
		end,
	}
	BODY.guided = {
		fly = function(d, I, P, B)
			B.muzzle(P, I.at, I.dir, 1.1)
			if d.form == "pillar" then
				B.beacon(P, I.at, 6, 0.6, 1)
			end
		end,
	}

	-- ══ locks: six over your head, one goes to each you mark ══════════════════
	-- one of them: its pieces, and put(cf): cf stands where it is, looking down at what it marks
	local function lock(I: any, form: string, life: number): ({ BasePart }, (CFrame, number) -> ())
		if form == "stars" then
			local a, b = T.made(I, V(0.75, 2.6, 0.75), F(I.at), life, "double"), T.made(I, V(0.75, 2.6, 0.75), F(I.at), life, "double")
			local heart = orb(I, 0.8, life)
			return { a, b, heart }, function(cf, t)
				local at = F(cf.Position) * A(0, t * 1.6, 0)
				a.CFrame, b.CFrame, heart.CFrame = at, at * A(0, 0, pi / 2), at
			end
		elseif form == "hands" then
			local claws = {}
			for i = 1, 4 do
				claws[i] = T.made(I, V(1, 3.8, 1.1), F(I.at), life, "fang")
			end
			return claws, function(cf, t)
				-- (it opens and closes while it waits)
				local grip = 0.55 + sin(t * 5) * 0.18
				for i, p in claws do
					p.CFrame = F(cf.Position) * A(0, i * pi / 2 + t * 0.7, 0) * F(0, 0.4, 1.1) * A(pi - grip, 0, 0) * A(0, pi, 0) * F(0, 1.5, 0)
				end
			end
		end
		-- (a dart: a point and a shaft; a needle is the same, thinner, with an eye of light)
		local thin = form == "stitch"
		local head = T.made(I, if thin then V(0.6, 3.6, 0.6) else V(0.85, 2.8, 0.85), F(I.at), life, "double")
		local tail = if thin then orb(I, 0.85, life) else T.made(I, V(1.1, 1.9, 0.35), F(I.at), life, "petal")
		return { head, tail }, function(cf, _t)
			head.CFrame = cf * LAY
			tail.CFrame = if thin then cf * F(0, 0, 1.9) else cf * F(0, 0, 1.6) * A(pi / 2, 0, 0)
		end
	end
	ON.locks = {
		aim = function(d, I)
			local left = d.left or 1.5
			local n = clamp(math.floor(d.of or 6), 2, 6)
			local parts, all = {}, {}
			for i = 1, n do
				local ps, put = lock(I, d.form, left + 0.4)
				for _, p in ps do
					table.insert(parts, p)
				end
				all[i] = { put = put, at = nil }
			end
			local h
			h = T.stand(d, "locks", parts, left + 0.4, function(s, dt, t)
				local me = I.caster()
				local ch = T.model(d)
				local hrp = ch and ch.PrimaryPart
				local dir = if hrp then K.flat(hrp.CFrame.LookVector) else I.dir
				local right = V(-dir.Z, 0, dir.X)
				local many: { [string]: number } = {}
				for i, one in s.all do
					local mark = s.marks and s.marks[i]
					local goal, face
					if mark then
						-- (over whoever it has chosen; those on the same one stand round it)
						local key = math.floor(mark.X) .. "," .. math.floor(mark.Z)
						local j = many[key] or 0
						many[key] = j + 1
						goal = mark + V(0, 4.4, 0) + (if j > 0 then round(j * 1.25 + t) * 1.5 + V(0, 0.5, 0) else Vector3.zero)
						face = mark - goal
					else
						local a = (i - (n + 1) / 2) * 0.42
						goal = me + right * sin(a) * 4 + V(0, 2.4 + cos(a) * 1.8, 0) - dir * 0.8
						face = dir + V(0, 0.35, 0)
					end
					one.at = if one.at then one.at:Lerp(goal, min(1, dt * 13)) else me + V(0, 1, 0)
					one.face = if one.face then one.face:Lerp(face.Unit, min(1, dt * 13)) else face.Unit
					one.put(look(one.at, one.face), t + i)
				end
				if s.thread then
					-- (the thread, from your hand through every one of them in the order you chose them)
					local from = me + V(0, 0.6, 0)
					for i, p in s.thread do
						local one = s.marks and s.marks[i] and s.all[i]
						if one then
							T.layBar(p, from, one.at)
							p.Transparency = 0.1
							from = one.at
						else
							p.Transparency = 1
						end
					end
				end
			end)
			h.all = all
			if d.form == "stitch" then
				h.thread = {}
				for i = 1, n do
					h.thread[i] = T.bar(I.at, I.at + UP, 0.24, I.pal.glow, left + 0.4, NEON, 1)
					table.insert(h.parts, h.thread[i])
				end
			end
			K.sound("cast", I.at, 0.4, 1)
		end,
		marks = function(d, I)
			local h = T.held(d, "locks")
			if not h then
				return
			end
			local was = h.marks and #h.marks or 0
			h.marks = I.targets
			if #I.targets > was then
				-- (each new mark is told: a ring at its feet, a note one step higher)
				local P = K.lookOf(I)
				local at = I.targets[#I.targets]
				local mine = d.mine and d.mine[#I.targets] == 1
				X.ring(P, I.ground(at), if mine then 3.4 else 2.6, { inward = true, life = 0.3 })
				K.sound("cast", at, 0.35, 0.9 + #I.targets * 0.12)
			end
		end,
		loose = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "locks")
			local all = h and h.all or {}
			T.drop(d.n, "locks", 0.02)
			local last = I.at + V(0, 0.6, 0)
			for i, to in I.targets do
				local from = all[i] and all[i].at or I.at + V(0, 3, 0)
				local t0 = (i - 1) * 0.05
				local mine = d.mine and d.mine[i] == 1
				if d.form == "stars" then
					X.missile(P, from + V(0, 7, 0), I.ground(to), 0.17, "shard", { size = 1.9, t0 = t0 })
					X.beam(P, to + V(0, 22, 0), I.ground(to), 0.8, { t0 = t0 + 0.1, hold = 0.1 })
				elseif d.form == "hands" then
					for j = 1, 4 do
						local way = round(j * pi / 2 + i)
						K.spike(I.ground(to) + way * 1.7, 4.2, 0.8, K.body(I, 1).color, K.body(I, 1).material or Enum.Material.Glass, 0.35, way * -0.75, t0 + j * 0.01)
					end
					X.line(P, to + V(0, 0.8, 0), I.to + V(0, 0.8, 0), 0.7, 0.2, 0.4, { t0 = t0 + 0.08, fold = true, color = I.pal.core, color1 = I.pal.glow })
				elseif d.form == "stitch" then
					X.line(P, last, to + V(0, 0.4, 0), 0.3, 0.3, 0.45, { t0 = t0, grow = true, color = I.pal.glow, color1 = I.pal.core, bright = 4 })
					last = to + V(0, 0.4, 0)
					X.missile(P, from, to + V(0, 0.4, 0), 0.13, "shard", { size = 0.8, t0 = t0 })
				else
					X.missile(P, from, to + V(0, 0.3, 0), 0.15, "arrow", { size = 1.5, t0 = t0 })
				end
				X.later(t0 + 0.15, function()
					if mine then
						X.blessed(P, to)
						X.petals(P, to, 2.6, 6, { rise = 4 })
					else
						tap(I, to, 2.6)
						if d.form == "stars" then
							X.ring(P, I.ground(to), d.radius or 4.5)
						end
					end
				end)
			end
			if d.form == "hands" then
				X.ring(P, I.ground(I.to), 7, { inward = true })
			end
			X.later(0.16 + #I.targets * 0.05, function()
				K.landSound(I, I.targets[1] or I.to, 0.6)
			end)
		end,
	}
	BODY.locks = { aim = hand(0.7), loose = hand(1.1) }

	-- ══ longshot: thin where it left you, broad where it lands ════════════════
	-- two lines that close on the middle as the aim settles. k(h, dt): how settled it is, 0 to 1
	local function sight(d: any, I: any, life: number, k: (any, number) -> number)
		local c = I.pal
		local parts = { T.bar(I.at, I.at + UP, 0.16, c.glow, life, NEON, 0.2), T.bar(I.at, I.at + UP, 0.16, c.glow, life, NEON, 0.2), T.bar(I.at, I.at + UP, 0.3, c.core, life, NEON, 1) }
		-- (and a bow of light in front of you, drawn as it settles)
		for _ = 1, 2 do
			table.insert(parts, T.made(I, V(0.5, 3.6, 0.7), F(I.at), life, "fang"))
		end
		T.stand(d, "sight", parts, life, function(h, dt, _t)
			local s = k(h, dt)
			local ch = T.model(d)
			local hrp = ch and ch.PrimaryPart
			local at = if hrp then hrp.Position else I.at
			local way = if hrp then K.flat(hrp.CFrame.LookVector) else I.dir
			local R = I.range
			for i = 1, 2 do
				local side = (i * 2 - 3) * (1 - s) * 0.3
				local dir = T.turn(way, side)
				T.layBar(h.parts[i], at + V(0, 0.5, 0) + way * 2.5, at + V(0, 0.3, 0) + dir * R)
				-- (each half of it bends back as the string comes)
				h.parts[3 + i].CFrame = look(at + V(0, 0.7, 0) + way * (2.6 + s * 0.4), way) * A(0, 0, if i == 1 then 0 else pi) * A(0.25 + s * 0.35, 0, 0) * F(0, 1.8, 0)
			end
			T.layBar(h.parts[3], at + V(0, 0.4, 0) + way * 2.5, at + V(0, 0.3, 0) + way * R)
			h.parts[3].Transparency = 1 - s * 0.8
		end)
	end
	ON.longshot = {
		draw = function(d, I)
			local life = d.left or 0.45
			sight(d, I, life + 0.1, function(h)
				return clamp(h.t / life, 0, 1)
			end)
			K.sound("cast", I.at, 0.4, 0.8)
		end,
		steady = function(d, I)
			local last: Vector3? = nil
			sight(d, I, (d.left or 3) + 0.1, function(h, dt)
				-- (as the server has it: standing still settles it, walking shakes it loose)
				local at = I.caster()
				local going = last and (V(at.X, 0, at.Z) - V(last.X, 0, last.Z)).Magnitude / max(dt, 1e-3) or 0
				last = at
				h.s = clamp((h.s or 0) + (if going > 3.5 then -2 * dt else dt / 1.3), 0, 1)
				return h.s
			end)
			K.sound("cast", I.at, 0.4, 0.7)
		end,
		loose = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 0
			T.drop(d.n, "sight", 0.04)
			local a, b = I.at + V(0, 0.4, 0) + I.dir * 2, V(I.to.X, I.at.Y + 0.4, I.to.Z)
			local L = (b - a).Magnitude
			local time = max(0.08, L / 210)
			local broad = if d.form == "lane" then 1 else 0.35 + 0.65 * k
			-- (the arrow itself, bigger the farther it is)
			local arrow = T.made(I, V(0.55, 4.4, 0.55), look(a, I.dir) * LAY, time + 0.25, "double")
			K.tween(arrow, time, { CFrame = look(b, I.dir) * LAY, Size = V(0.55, 4.4, 0.55) * (1 + 1.6 * broad) }, Enum.EasingStyle.Linear)
			K.tween(arrow, 0.12, { Transparency = 1 }, nil, nil, time + 0.05)
			X.line(P, a, b, 0.25, 0.4 + 1.5 * broad, time + 0.45, { grow = true, linger = true, color = I.pal.core, color1 = I.pal.core, bright = 2.4, tr = 0.15 })
			X.line(P, a, b, 0.08, 0.2 + 0.5 * broad, time + 0.6, { grow = true, linger = true, color = I.pal.glow, color1 = WHITE, bright = 6 })
			-- (rings it opened in the air, each wider than the one before)
			local n = clamp(math.floor(L / 13), 2, 5)
			for i = 1, n do
				local u = i / n
				hoop(P, a:Lerp(b, u), I.dir, 0.8 + 3 * u * broad, 0.3 + 0.12 * u, time * u, 0.16 + 0.2 * u)
			end
			if d.form ~= "lane" then
				X.later(time, function()
					T.land(I, b, 3.5 + 3.5 * k, 0.6 + 0.7 * k)
				end)
			end
			K.landSound(I, a, 0.4)
		end,
		through = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 0
			-- (small close by, larger the farther it has come)
			tap(I, I.at, 1.5 + 1.7 * k, I.dir)
			hoop(P, I.at + V(0, 0.5, 0), I.dir, 1.6 + 2.6 * k, 0.35, 0, 0.3 + 0.25 * k)
			X.sparks(P, I.at + V(0, 0.5, 0), 3 + 3 * k, { dir = I.dir, spread = 26, n = 6 + 10 * k })
			K.landSound(I, I.at, 0.35 + 0.3 * k)
		end,
	}
	BODY.longshot = {
		draw = hand(0.6),
		steady = hand(0.5),
		loose = function(_d, I, P, B)
			B.muzzle(P, I.at, I.dir, 1.3)
		end,
	}

	-- ══ paint: a line your aim drew on the floor ══════════════════════════════
	local function floorOf(I: any, p: Vector3): Vector3
		return I.ground(p)
	end
	local function draw(h: any, I: any, from: Vector3, to: Vector3)
		-- (a stroke: a thick one and a bright one in it, and what stands up out of it already)
		local left = max(0.4, h.last - h.t)
		local a, b = floorOf(I, from) + V(0, 0.12, 0), floorOf(I, to) + V(0, 0.12, 0)
		table.insert(h.parts, T.bar(a, b, 0.36, I.pal.glow, left, NEON, 0.05))
		local gem = T.made(I, V(0.55, 1.5, 0.55), stood(floorOf(I, to), 1.5, V(rnd() - 0.5, 0, rnd() - 0.5) * 0.5, rnd() * 6), left, "spire")
		table.insert(h.parts, gem)
		X.line(K.lookOf(I), a, b, 1.3, 1.3, min(left, 1.6), { color = I.pal.core, color1 = I.pal.core, bright = 1.8, tr = 0.35, linger = true })
	end
	ON.paint = {
		line = function(d, I)
			local at = I.targets[1] or I.at
			local parts = T.edge(I, at, 1.6, d.left or 3)
			local h = T.stand(d, "line", parts, d.left or 3)
			h.pts, h.last = { at }, d.left or 3
			-- (from your hand to the first of it: what draws it)
			K.slash(I.at + V(0, 0.6, 0), floorOf(I, at), I.pal.core, 0.4, 0.25)
			K.sound("cast", I.at, 0.45, 1)
		end,
		dots = function(d, I)
			local h = T.held(d, "line")
			if not h then
				return
			end
			for _, p in I.targets do
				draw(h, I, h.pts[#h.pts], p)
				table.insert(h.pts, p)
			end
			K.sound("cast", I.targets[#I.targets] or I.at, 0.18, 0.9 + #h.pts * 0.04)
		end,
		off = function(d, I)
			local P = K.lookOf(I)
			local B = K.body(I, 1)
			for i, p in I.targets do
				local g = floorOf(I, p)
				local t0 = (i - 1) * 0.04
				if d.form == "rain" then
					for j = 1, 2 do
						-- (they come down, and stay standing where they fell)
						local foot = g + round(i * 2.4 + j * 3) * (0.5 + rnd() * I.radius * 0.45)
						local lean = V(-I.dir.X, 0, -I.dir.Z) * 0.35 + round(rnd() * 6) * 0.12
						local cf = stood(foot, 3.6, lean, 0)
						local up = (UP + lean).Unit
						local arrow = T.made(I, V(0.42, 4.4, 0.42), cf + up * 34, t0 + 1.5, "double")
						local fletch = T.made(I, V(0.8, 1.3, 0.25), cf * F(0, 2, 0) + up * 34, t0 + 1.5, "petal")
						local fall = 0.2 + t0 + j * 0.05
						for _, a in { { arrow, cf }, { fletch, cf * F(0, 2, 0) } } do
							K.tween(a[1], 0.16, { CFrame = a[2] }, Enum.EasingStyle.Linear, nil, fall)
							K.tween(a[1], 0.35, { Transparency = 1 }, nil, nil, fall + 0.8)
						end
						X.line(P, foot + up * 30, foot, 0.1, 0.5, 0.25, { t0 = fall, grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
					end
					X.later(t0 + 0.38, function()
						if i % 2 == 1 then
							tap(I, p, 2)
						end
						X.ring(P, g, 2.6)
					end)
				else
					for j = 1, 2 do
						local way = round(i * 2.4 + j * pi)
						K.spike(g + way * 0.9, 3.4 + (i % 3) * 1.3, 1.1, B.color, B.material or Enum.Material.Glass, 0.5, way * 0.35, 0.1 + t0 + j * 0.02)
					end
					X.later(t0 + 0.12, function()
						if i % 2 == 1 then
							tap(I, p, 2)
						end
					end)
				end
			end
			local mid = I.targets[math.ceil(#I.targets / 2)] or I.at
			X.later((if d.form == "rain" then 0.36 else 0.12) + #I.targets * 0.02, function()
				T.land(I, mid, I.radius + 1.5, 0.9)
			end)
			T.drop(d.n, "line", 0.5)
		end,
		lie = function(d, I)
			local left = d.left or 4
			local P = K.lookOf(I)
			local parts = {}
			local pts = I.targets
			if d.form == "wall" then
				for i, p in pts do
					local q = pts[i + 1] or pts[i - 1] or p + I.dir
					local along = K.flat(q - p)
					local side = V(-along.Z, 0, along.X)
					local g = floorOf(I, p)
					for j, x in { { 0, 8.4, 2.7 }, { 0.9, 6, 2.1 }, { -0.9, 4.6, 1.9 } } do
						local h = x[2] * (0.88 + rnd() * 0.24)
						local cf = stood(g + side * x[1] + along * (j - 2) * 0.5, h, side * x[1] * 0.35 + along * (rnd() - 0.5) * 0.3, rnd() * 6)
						local s = T.made(I, V(x[3], h, x[3] * 0.8), cf * F(0, -h, 0), left, if j == 1 then "spire" else "slabA")
						K.tween(s, 0.22, { CFrame = cf }, Enum.EasingStyle.Back, nil, i * 0.02 + j * 0.02)
						table.insert(parts, s)
					end
				end
				T.stand(d, "lie", parts, left + 0.3)
				X.dust(P, pts[1], 4, { n = 6 })
				K.landSound(I, pts[1], 0.5)
			else
				-- (it lies there and works: pools that run into one another, and what rises out of them)
				for i, p in pts do
					local g = floorOf(I, p)
					local r = I.radius * (0.85 + rnd() * 0.3) * 2
					table.insert(parts, T.solid({ Name = "Pool", Shape = Enum.PartType.Cylinder, Size = V(0.16 + i * 0.004, r, r), CFrame = F(g + V(0, 0.08, 0)) * A(0, 0, pi / 2), Color = if i % 2 == 0 then I.pal.core else I.pal.core:Lerp(I.pal.dark, 0.3), Material = Enum.Material.Glass, Transparency = 0.25, Pal = I.pal }, left))
				end
				local n = #parts
				for i = 1, K.Q(10) do
					table.insert(parts, T.made(I, V(0.6, 1.8, 0.6), F(I.at), left, if i % 2 == 0 then "fang" else "double"))
				end
				T.stand(d, "lie", parts, left + 0.2, function(h, _dt, t)
					for i = n + 1, #h.parts do
						local p = pts[(i * 3) % #pts + 1]
						local k = (t * 0.7 + i * 0.37) % 1
						local g = floorOf(I, p) + round(i * 2.4) * I.radius * 0.6
						h.parts[i].CFrame = F(g + V(0, k * 3.4 - 0.6, 0)) * A(0.2, i + t, 0.2)
						h.parts[i].Transparency = clamp(k * 1.4 - 0.4, 0, 1)
					end
				end)
				K.landSound(I, pts[1], 0.35)
			end
			T.drop(d.n, "line", if d.form == "wall" then 0.2 else 0.6)
		end,
		bite = function(_d, I)
			for i, at in I.targets do
				if i <= 4 then
					nip(I, at, 1.2)
				end
			end
		end,
		fall = function(d, I)
			-- (the wall tips over, stone by stone, away from you)
			local h = T.held(d, "lie")
			local P = K.lookOf(I)
			local mid = I.targets[math.ceil(#I.targets / 2)] or I.at
			local over = K.flat(mid - I.caster())
			if h then
				for i, p in h.parts do
					local foot = p.CFrame * F(0, -p.Size.Y / 2, 0)
					local lean = CFrame.fromAxisAngle(V(over.Z, 0, -over.X), 1.35)
					K.tween(p, 0.3, { CFrame = F(foot.Position) * lean * (foot - foot.Position) * F(0, p.Size.Y / 2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (i % 5) * 0.02)
				end
			end
			T.drop(d.n, "lie", 0.9)
			X.later(0.3, function()
				for i, p in I.targets do
					if i % 3 == 1 then
						X.dust(P, p + over * 3, 4, { n = 6 })
					end
				end
				T.land(I, mid + over * 3, I.radius + 2, 0.7)
			end)
		end,
	}
	BODY.paint = {
		line = hand(0.8),
		off = function(_d, I, P, B)
			B.beacon(P, I.targets[1] or I.at, 5, 0.5, 0.8)
		end,
	}

	-- ══ bond: a cord between two ══════════════════════════════════════════════
	-- the small light itself: a heart with four petals round it
	local function lamp(I: any, life: number, s: number): ({ BasePart }, (Vector3, number) -> ())
		local heart = T.made(I, V(1.1, 2, 1.1) * s, F(I.at), life, "double")
		local glow = orb(I, 1 * s, life)
		local leaves = {}
		for i = 1, 4 do
			leaves[i] = T.made(I, V(0.9, 2, 0.5) * s, F(I.at), life, "petal")
		end
		K.light(heart, I.pal.glow, 14, 1.6)
		local parts = { heart, glow }
		for _, p in leaves do
			table.insert(parts, p)
		end
		return parts, function(at: Vector3, t: number)
			at += V(0, sin(t * 2.6) * 0.25, 0)
			heart.CFrame = F(at) * A(0, t * 2, 0)
			glow.CFrame = F(at)
			for i, p in leaves do
				p.CFrame = F(at) * A(0, i * pi / 2 + t * 0.8, 0) * F(0, -0.6 * s, 0.7 * s) * A(0.7 + sin(t * 3) * 0.12, 0, 0) * F(0, 0.8 * s, 0)
			end
		end
	end
	ON.bond = {
		tie = function(d, I)
			local left = d.left or 6
			local parts, put = lamp(I, left, 1.15)
			local n = #parts
			-- (three pieces of cord, hanging a little, and beads that run along it)
			for i = 1, 3 do
				table.insert(parts, T.bar(I.at, I.at + UP, 0.26, if i == 2 then I.pal.glow else I.pal.core, left, NEON, 0.05))
			end
			for _ = 1, K.Q(4) do
				table.insert(parts, orb(I, 0.62, left, I.pal.glow))
			end
			local h
			h = T.stand(d, "tie", parts, left + 0.1, function(s, dt, t)
				local me = I.caster() + V(0, 0.4, 0)
				local it = glide(s, dt)
				put(it + V(0, if s.friend then 4.2 else 1.2, 0), t)
				local to = it + V(0, if s.friend then 0.4 else 1.2, 0)
				local sag = V(0, -min(1.4, (to - me).Magnitude * 0.08) + sin(t * 3) * 0.2, 0)
				local a, b = me:Lerp(to, 0.33) + sag, me:Lerp(to, 0.67) + sag
				T.layBar(s.parts[n + 1], me, a)
				T.layBar(s.parts[n + 2], a, b)
				T.layBar(s.parts[n + 3], b, to)
				for i = n + 4, #s.parts do
					-- (when something is given, they run)
					local u = (t * (if (s.fed or 0) > t then 2.6 else 0.7) + i * 0.27) % 1
					local p = me:Lerp(to, u) + sag * (1 - math.abs(u * 2 - 1))
					s.parts[i].CFrame = F(p)
				end
			end)
			h.friend = d.k == 1
			begin(h, I.to)
			local P = K.lookOf(I)
			X.blessed(P, I.to)
			X.ring(P, I.ground(I.at), 3)
			K.sound("cast", I.at, 0.5, 1.1)
		end,
		at = function(d, I)
			local h = T.held(d, "tie")
			if h then
				h.friend = d.k == 1
				send(h, I.to, 0.5)
			end
		end,
		feed = function(d, I)
			local h = T.held(d, "tie")
			local P = K.lookOf(I)
			if h then
				h.fed = h.t + 0.5
			end
			-- (from the one struck to both of you: seeds of light, and each opens where it arrives)
			local me = I.caster()
			local from = I.at + V(0, 0.8, 0)
			if d.k == 1 then
				X.missile(P, from, me + V(0, 0.5, 0), 0.26, "seed", { size = 1, arc = V(0, 2.4, 0) })
				X.later(0.26, function()
					X.petals(P, I.caster(), 1.8, 3, { rise = 3, life = 0.7 })
				end)
			end
			X.missile(P, from, I.to + V(0, 1, 0), 0.26, "seed", { size = 1, arc = V(0, 2, 0) })
			X.later(0.26, function()
				X.petals(P, I.to, 1.8, 3, { rise = 3, life = 0.7 })
			end)
			nip(I, I.at, 1.4)
		end,
		split = function(_d, I)
			local P = K.lookOf(I)
			for _, at in { I.at, I.to } do
				X.plates(P, at + V(0, 0.6, 0), I.dir, 3, { life = 0.4 })
				X.ring(P, I.ground(at), 3)
			end
			X.line(P, I.at + V(0, 0.6, 0), I.to + V(0, 0.6, 0), 0.9, 0.9, 0.25, { grow = true, color = I.pal.glow, color1 = I.pal.core })
			K.landSound(I, I.at, 0.4)
		end,
		step = function(d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at, K.flat(I.to - I.at)), I.pal.core, 0.45)
			-- (where you went: light laid along it, and petals falling out of it)
			X.line(P, I.at + V(0, 0.2, 0), I.to + V(0, 0.2, 0), 0.4, 1.8, 0.4, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 3 })
			for i = 1, 3 do
				X.petals(P, I.at:Lerp(I.to, i / 4), 1.6, 3, { rise = 2, life = 0.9, t0 = i * 0.03 })
			end
			if d.k == 0 and d.left then
				local parts, put = lamp(I, d.left, 1)
				local here = I.at
				for _, p in T.edge(I, here, 2.4, d.left) do
					table.insert(parts, p)
				end
				local bar = T.bar(here, here + UP, 0.16, I.pal.glow, d.left, NEON, 0.35)
				table.insert(parts, bar)
				T.stand(d, "tie", parts, d.left + 0.1, function(_h, _dt, t)
					put(here + V(0, 0.8, 0), t)
					T.layBar(bar, here + V(0, 0.8, 0), I.caster() + V(0, 0.2, 0))
				end)
			elseif d.k == 2 then
				T.drop(d.n, "tie", 0.05)
			end
			K.sound("cast", I.at, 0.5, if d.k == 2 then 1.4 else 1.15)
		end,
		arrive = function(_d, I)
			local P = K.lookOf(I)
			X.blessed(P, I.at)
			for i, at in I.healed do
				if i <= 2 then
					X.blessed(P, at)
				end
			end
			for i = 1, K.Q(8) do
				local way = round(i * 2 * pi / 8)
				local g = I.ground(I.at) + way * 1.6
				local cf = stood(g, 3.2, way * 0.5, 0)
				local p = T.made(I, V(1.5, 3.2, 0.7), CFrame.lookAt(g, g + UP + way * 0.2) * LAY, 0.5, "petal")
				K.tween(p, 0.2, { CFrame = cf + way * (I.radius * 0.35) }, Enum.EasingStyle.Back)
				K.tween(p, 0.25, { Transparency = 1 }, nil, nil, 0.22)
			end
			-- (light that opens round your feet, no more than that: it is a step, not a bomb)
			X.ring(P, I.ground(I.at), I.radius)
			tap(I, I.at - UP, 2.2)
			K.landSound(I, I.at, 0.35)
		end,
		pull = function(d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at, K.flat(I.to - I.at)), I.pal.core, 0.4)
			X.chain(P, I.caster() + V(0, 0.5, 0), I.at + V(0, 0.5, 0), { hold = 0.25 })
			X.line(P, I.at + V(0, 0.4, 0), I.to + V(0, 0.4, 0), 1.4, 0.3, 0.4, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
			X.later(0.12, function()
				if d.k == 1 then
					X.blessed(P, I.to)
					X.plates(P, I.to + V(0, 0.6, 0), I.dir, 5, { life = 0.7 })
				else
					T.small(I, I.to)
				end
				X.ring(P, I.ground(I.to), 4)
			end)
			K.landSound(I, I.to, 0.5)
		end,
	}
	BODY.bond = { tie = hand(1), step = hand(1), pull = hand(1.1) }

	-- ══ garden: rings of it, one more each time it grows ══════════════════════
	-- what grows: { gem, its size, how far it leans out, how many in the first ring }
	local PLANT: { [string]: any } = {
		light = { "petal", V(2.3, 4.4, 1.1), 0.75, 7 },
		vines = { "fang", V(1, 5, 1.1), -0.3, 6 },
		frost = { "icicle", V(1.3, 4.4, 1.3), 0.5, 7 },
		coals = { "boulder", V(2.2, 1.8, 2.2), 0.2, 6 },
	}
	local function sprout(d: any, I: any, h: any, k: number, r0: number, r1: number)
		local w = PLANT[d.form] or PLANT.light
		local n = K.Q(w[4] + (k - 1) * 2)
		for i = 1, n do
			local a = i / n * 2 * pi + k * 0.5
			local way = round(a)
			local r = r0 + (r1 - r0) * (if i % 2 == 0 then 0.9 else 0.6)
			local s = w[2] * (0.75 + 0.2 * k) * (0.85 + rnd() * 0.3)
			local g = I.ground(h.mid) + way * r
			-- (a petal's bow faces out; a thorn's bend goes in)
			local cf = CFrame.lookAt(g, g - way) * A(-w[3], 0, 0) * F(0, s.Y / 2, 0)
			if w[1] == "boulder" then
				cf = F(g + V(0, s.Y * 0.3, 0)) * A(rnd() * 0.5, a * 3, rnd() * 0.5)
			end
			-- (made as big as it will be, then small: made small it would be taken for a splinter, and grow into a block)
			local p = T.made(I, s, cf * F(0, -s.Y * 0.5, 0), max(0.3, h.last - h.t), w[1])
			p.Size = s * 0.2
			K.tween(p, 0.35, { Size = s, CFrame = cf }, Enum.EasingStyle.Back, nil, i * 0.012)
			table.insert(h.parts, p)
			if w[1] == "boulder" then
				local fire = T.made(I, V(0.9, 2.6, 0.9), F(g + V(0, 1.8, 0)) * A(0, a, 0), max(0.3, h.last - h.t), "spire")
				table.insert(h.parts, fire)
				table.insert(h.fires, { fire, g, i })
			end
		end
	end
	ON.garden = {
		sow = function(d, I)
			local left = d.left or 7
			local h
			h = T.stand(d, "garden", {}, left + 0.2, function(s, _dt, t)
				-- (its rim is as wide as it is now; coals burn)
				local g = I.ground(s.mid)
				for i, p in s.rim do
					local a, b = i / #s.rim * 2 * pi, (i + 0.55) / #s.rim * 2 * pi
					T.layBar(p, g + round(a) * s.r + V(0, 0.06, 0), g + round(b) * s.r + V(0, 0.06, 0))
				end
				for _, x in s.fires do
					local k = 1 + 0.35 * sin(t * 13 + x[3] * 2)
					x[1].Size = V(0.9, 2.6 * k, 0.9)
					x[1].CFrame = F(x[2] + V(0, 1 + 1.3 * k, 0)) * A(0, t * 3 + x[3], 0)
				end
			end)
			h.mid, h.r, h.last, h.fires = I.at, I.radius, left, {}
			h.rim = T.edge(I, I.at, I.radius, left)
			for _, p in h.rim do
				table.insert(h.parts, p)
			end
			sprout(d, I, h, 1, 0, I.radius)
			local P = K.lookOf(I)
			X.ring(P, I.ground(I.at), I.radius)
			K.sound("cast", I.at, 0.5, 0.9)
		end,
		grow = function(d, I)
			local h = T.held(d, "garden")
			local P = K.lookOf(I)
			if h then
				sprout(d, I, h, d.k or 2, h.r, I.radius)
				h.r = I.radius
			end
			X.ring(P, I.ground(I.at), I.radius)
			X.petals(P, I.ground(I.at) + V(0, 0.5, 0), I.radius * 0.8, 10, { rise = 5 })
			K.sound("cast", I.at, 0.55, 0.9 + (d.k or 2) * 0.2)
			if d.k == 3 and d.form ~= "light" then
				T.land(I, I.at, I.radius, 1)
			end
		end,
		mend = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.healed do
				if i <= 4 then
					X.petals(P, at + V(0, -1.5, 0), 1.6, 2 + (d.k or 1), { rise = 4, life = 0.8 })
				end
			end
		end,
	}
	BODY.garden = {
		sow = function(_d, I, P, B)
			B.wall(P, I.at, clamp(I.radius, 4, 18), 0.8)
		end,
		grow = function(_d, I, P, B)
			B.wall(P, I.at, clamp(I.radius, 4, 20), 1)
		end,
	}

	-- ══ and the others, with the same tools ══════════════════════════════════
	local M: any = {
		round = round, out = out, look = look, stood = stood, begin = begin, send = send, glide = glide, orb = orb, hoop = hoop, bird = bird,
		shed = shed, nip = nip, tap = tap, self_ = self_, hand = hand, floorOf = floorOf, lamp = lamp,
	}
	;(require(script.Parent:WaitForChild("PlayFxMagic2")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic3")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic4")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic5")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic6")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic7")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxMagic8")) :: any)(ON, BODY, K, T, M)
end
