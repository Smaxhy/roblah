--[[
	PLAYS OF LIGHT, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysHoly does them. Installed by
	client/PlayFxMagic4, with what that one and the others made for all of them (M).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local NEON, BALL = Enum.Material.Neon, Enum.PartType.Ball
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random
	local LAY = T.lay
	local round, look, tap, stood, self_, hand = M.round, M.look, M.tap, M.stood, M.self_, M.hand
	local allMended, thing, deep, pop, over, fly, orb = M.allMended, M.thing, M.deep, M.pop, M.over, M.fly, M.orb

	-- ══ what these share ══════════════════════════════════════════════════════
	-- a sun: a ball of light, and rays all round it. put(at, r, turned)
	local WAYS: { Vector3 } = {}
	for i = 1, 14 do
		local y = 1 - (i - 0.5) / 7
		local w = math.sqrt(1 - y * y)
		WAYS[i] = V(cos(i * 2.4) * w, y, sin(i * 2.4) * w)
	end
	local function sunOf(I: any, life: number): ({ BasePart }, (Vector3, number, number) -> ())
		local P = K.lookOf(I)
		local heart = T.solid({ Name = "Sun", Shape = BALL, Size = V(1, 1, 1), CFrame = F(I.at), Color = P.hot, Material = NEON, Pal = I.pal }, life)
		local halo = T.solid({ Name = "Sun", Shape = BALL, Size = V(1, 1, 1), CFrame = F(I.at), Color = P.hue, Material = NEON, Transparency = 0.62, Pal = I.pal }, life)
		local parts, rays = { heart, halo }, {}
		for i = 1, 14, if X.low then 2 else 1 do
			local p = deep(I, V(1, 1, 1), F(I.at), life, "fang", 0.45)
			table.insert(parts, p)
			table.insert(rays, { p, WAYS[i], if i % 2 == 0 then 1.25 else 0.8 })
		end
		K.light(heart, I.pal.glow, 34, 2)
		return parts, function(at: Vector3, r: number, turned: number)
			r = max(0.05, r)
			heart.Size, heart.CFrame = V(r * 2, r * 2, r * 2), F(at)
			halo.Size, halo.CFrame = V(r * 2.6, r * 2.6, r * 2.6), F(at)
			local spin = A(turned * 0.3, turned, 0)
			for _, x in rays do
				local way = spin:VectorToWorldSpace(x[2])
				local long = r * x[3]
				x[1].Size = V(r * 0.46, long, r * 0.46)
				x[1].CFrame = look(at + way * (r * 1.2 + long * 0.5), way) * LAY
			end
		end
	end
	M.sunOf = sunOf

	-- a lantern on a crook: a post that bends over, and under its end four leaves of glass round a flame.
	-- It is `tall`; the flame hangs at 0.36 across and 0.68 up
	local function lanternOf(I: any, life: number, tall: number): ({ BasePart }, (CFrame, number) -> ())
		local P = K.lookOf(I)
		local list: { any } = {}
		local function rod(a: Vector3, b: Vector3, w: number)
			local cf = CFrame.lookAt((a + b) / 2 * tall, b * tall) * A(0, pi / 2, 0)
			table.insert(list, { T.solid({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = V((b - a).Magnitude * tall + w * 0.5, w, w), CFrame = cf, Color = P.deep, Material = Enum.Material.Metal }, life), cf })
		end
		local at = { V(0, 0, 0), V(0, 0.45, 0), V(0, 0.86, 0), V(0.09, 0.97, 0), V(0.22, 1, 0), V(0.32, 0.95, 0), V(0.36, 0.86, 0) }
		for i = 1, #at - 1 do
			rod(at[i], at[i + 1], tall * (0.062 - 0.005 * i))
		end
		for i = 1, 4 do
			local cf = stood(round(i * pi / 2 + 0.4) * tall * 0.05, tall * 0.2, round(i * pi / 2 + 0.4) * 0.9, 0)
			table.insert(list, { T.solid({ Name = "Foot", Gem = "fang", Size = V(tall * 0.06, tall * 0.2, tall * 0.06), CFrame = cf, Color = P.deep, Material = Enum.Material.Metal }, life), cf })
		end
		local mid = V(0.36, 0.68, 0) * tall
		local roof = F(mid + UP * tall * 0.16)
		table.insert(list, { deep(I, V(tall * 0.24, tall * 0.13, tall * 0.24), roof, life, "spire", 0.2), roof })
		local heart = T.made(I, V(tall * 0.1, tall * 0.2, tall * 0.1), F(mid), life, "double")
		table.insert(list, { heart, F(mid) })
		table.insert(list, { orb(I, tall * 0.13, life), F(mid) })
		for i = 1, 4 do
			local way = round(i * pi / 2)
			local cf = CFrame.lookAt(mid + way * tall * 0.085, mid + way * tall * 0.085 + way) * A(-0.12, 0, 0)
			table.insert(list, { T.made(I, V(tall * 0.12, tall * 0.24, tall * 0.03), cf, life, "petal"), cf })
		end
		K.light(heart, I.pal.glow, 26, 2)
		return thing(list)
	end

	-- a pair of great wings behind somebody: long feathers and short ones over them. put(cf, open): 0 shut, 1 wide
	local ROWS = { { 1, 0.02 }, { 0.93, 0.3 }, { 0.8, 0.58 }, { 0.62, 0.88 }, { 0.44, 1.2 } }
	local function greatWings(I: any, life: number, long: number): ({ BasePart }, (CFrame, number) -> ())
		local parts, list = {}, {}
		for side = -1, 1, 2 do
			for row = 1, if X.low then 1 else 2 do
				for i, f in ROWS do
					local l = long * f[1] * (if row == 1 then 1 else 0.55)
					local p = deep(I, V(l * 0.2, l, l * 0.05), F(I.at), life, "petal", if row == 1 then 0.35 else 0.75)
					table.insert(parts, p)
					table.insert(list, { p, side, f[2], l, row, i })
				end
			end
		end
		return parts, function(cf: CFrame, open: number)
			for _, w in list do
				-- (its root goes up and out as it opens; the feathers fan from there)
				local side, l = w[2], w[4]
				local root = cf * F(side * (0.8 + long * 0.1 * open), 1 + long * 0.14 * open, 0.9 + w[6] * 0.12 - w[5] * 0.25)
				local up = -1.35 + 1.95 * open - w[3] * (0.35 + 0.65 * open)
				w[1].CFrame = root * A(0, -side * (0.95 - 0.7 * open), 0) * A(0, 0, side * (-pi / 2 + up)) * F(0, l * 0.5, 0)
			end
		end
	end
	M.greatWings = greatWings

	-- ══ lantern ═══════════════════════════════════════════════════════════════
	ON.lantern = {
		stand = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left = d.left or 8
			local tall = 13
			local parts, put = lanternOf(I, left, tall)
			-- (its flames: as many as there are to take)
			local flames = {}
			for i = 1, d.of or 3 do
				local p = T.made(I, V(0.9, 2, 0.7), F(g), left, "petal")
				flames[i] = p
				table.insert(parts, p)
			end
			local ring, ringPut = M.rim(if X.low then 9 else 16, 0.35, P.hue, left, 0.15)
			for _, p in ring do
				table.insert(parts, p)
			end
			local face = math.atan2(-I.dir.X, -I.dir.Z)
			local foot = g - A(0, face, 0):VectorToWorldSpace(V(0.36 * tall, 0, 0))
			local mid = g + UP * 0.68 * tall
			local due = 0.5
			local h = T.stand(d, "lamp", parts, left + 0.2, function(s, dt, t)
				put(F(foot) * A(0, face, 0) * A(0, 0, sin(t * 1.6) * 0.015), max(0.05, pop(t, 0.4)))
				for i, p in flames do
					local a = t * 1.6 + i / #flames * 2 * pi
					local on = i <= s.of
					p.CFrame = F(mid + round(a) * 2.6 + UP * (sin(t * 3 + i) * 0.4 + (if on then 0 else 80)))
				end
				ringPut(g, I.radius * min(1, t / 0.3), t * 0.12)
				-- (its light comes down on the floor under it)
				due -= dt
				if due <= 0 then
					due = 0.7
					X.petals(P, g + UP, I.radius * 0.75, 3, { rise = 4, life = 1 })
				end
			end)
			h.of, h.mid = d.of or 3, mid
			X.ring(P, g, I.radius)
			K.pillar(g, 2.4, 22, I.pal.core, 0.5)
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 2.4)
				end
			end
			K.landSound(I, I.at, 0.6)
		end,
		take = function(d, I)
			local h = T.held(d, "lamp")
			if h then
				h.of = d.k or 0
			end
			local to = I.to
			fly(I, if h then h.mid else I.at + UP * 8, function()
				return to + UP
			end, 0.35, { size = 1.5, gem = "petal", bow = V(0, 3, 0), done = function()
				allMended(I, 1)
				M.coil(I, function()
					return to
				end, 0.8, 5, 2.2)
			end })
		end,
		sear = function(_d, I)
			tap(I, I.at, 2.8)
			X.petals(K.lookOf(I), I.at, 2, 3, { rise = 4 })
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			T.drop(d.n, "lamp", 0.2)
			-- (what it had left goes out all round, low over the floor)
			local n = K.Q(4 + 3 * (d.k or 1))
			for i = 1, n do
				local way = round(i / n * 2 * pi)
				local p = T.made(I, V(1, 3.4, 0.8), look(g + way * 2 + UP * 1.6, way) * LAY, 0.6, "petal")
				K.tween(p, 0.3, { CFrame = look(g + way * I.radius + UP * 1.6, way) * LAY }, Enum.EasingStyle.Quad)
				K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.3)
			end
			X.ring(P, g, I.radius)
			K.pillar(g, 3, 30, I.pal.glow, 0.6)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.6)
				end
			end
			allMended(I, 0.7)
			K.landSound(I, I.at, 0.8)
		end,
		-- (the road)
		run = function(d, I)
			local P = K.lookOf(I)
			local n = d.of or 5
			local left = d.left or 6
			for j = -1, 1, 2 do
				X.line(P, I.at + V(-I.dir.Z, 0, I.dir.X) * j * 0.9, I.to + V(-I.dir.Z, 0, I.dir.X) * j * 0.9, 0.2, 1, 0.5, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			for i = 1, n do
				local at = I.ground(I.at:Lerp(I.to, (i - 0.5) / n))
				X.later((d.time or 0.28) * i / n, function()
					local parts, put = M.lamp(I, left, 1.05)
					T.stand(d, "lamp" .. i, parts, left, function(_s, _dt, t)
						put(at + UP * (4.4 - 3.4 * (1 - min(1, t / 0.25)) ^ 2), t + i)
					end)
					X.ring(P, at, 3, { life = 0.4 })
				end)
			end
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		light = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			T.drop(d.n, "lamp" .. tostring(d.k or 1), 0.1)
			X.ring(P, g, I.radius)
			X.petals(P, g + UP * 3, 2, 6, { rise = 4 })
			for i = 1, K.Q(5) do
				local way = round(i / 5 * 2 * pi + (d.k or 1))
				X.line(P, g + UP * 4 + way * 0.6, g + way * I.radius * 0.9 + UP * 0.6, 0.15, 0.55, 0.26, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * 1.5 })
			end
			for i, at in I.targets do
				if i <= 2 then
					tap(I, at, 2.8)
				end
			end
			allMended(I, 0.8)
			K.landSound(I, I.at, 0.35)
		end,
	}
	BODY.lantern = { stand = hand(0.8), run = hand(0.3), burst = hand(0.9) }

	-- ══ sun ═══════════════════════════════════════════════════════════════════
	ON.sun = {
		-- it hangs over that place, and goes with it
		hang = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5
			local g = I.ground(I.at)
			local parts, put = sunOf(I, left)
			local ring, ringPut = M.rim(if X.low then 9 else 16, 0.4, P.hue, left, 0.1)
			for _, p in ring do
				table.insert(parts, p)
			end
			-- (its light comes down to the edge of the ring)
			local shade = {}
			for i = 1, if X.low then 5 else 9 do
				shade[i] = T.bar(g, g + UP, 0.28, P.hot, left, NEON, 0.5)
				table.insert(parts, shade[i])
			end
			local h = T.stand(d, "sun", parts, left + 0.1, function(s, dt, t)
				s.at += (s.goal - s.at) * min(1, dt * 8)
				s.heat += ((s.k or 0) - s.heat) * min(1, dt * 5)
				local high = if s.falls then 13 * max(0, 1 - (t - s.falls) / 0.28) ^ 2 + 1 else 13 + sin(t * 2) * 0.5
				local r = (1.5 + 0.2 * s.heat) * min(1, t / 0.3)
				put(s.at + UP * high, r, t * (0.8 + 0.25 * s.heat))
				local wide = I.radius * min(1, t / 0.3)
				ringPut(s.at, wide, -t * 0.4)
				for i, p in shade do
					local way = round(i / #shade * 2 * pi + t * 0.4)
					T.layBar(p, s.at + UP * high + way * r, s.at + way * wide)
					p.Transparency = 0.68 - 0.045 * s.heat
				end
			end)
			h.at, h.goal, h.heat, h.k = g, g, 0, 0
			X.ring(P, g, I.radius, { inward = true, life = 0.4 })
			K.sound("cast", I.at, 0.6, 0.9)
		end,
		beat = function(d, I)
			local h = T.held(d, "sun")
			if h then
				h.goal, h.k = I.ground(I.at), d.k or 0
			end
			for i, at in I.targets do
				if i <= 4 then
					-- (they smoke, then they glow)
					X.petals(K.lookOf(I), at, 1.6, 1 + (d.k or 0) // 3, { rise = 5, life = 0.7 })
					if (d.k or 0) >= 4 then
						tap(I, at, 1.4 + 0.2 * (d.k or 0))
					end
				end
			end
		end,
		fall = function(d, I)
			local h = T.held(d, "sun")
			if h then
				h.falls = h.t
				h.goal = I.ground(I.at)
			end
			X.ring(K.lookOf(I), I.ground(I.at), I.radius, { inward = true, life = 0.3 })
		end,
		flare = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			T.drop(d.n, "sun", 0.12)
			local n = K.Q(12)
			for i = 1, n do
				local way = (round(i / n * 2 * pi) + UP * (0.15 + 0.35 * (i % 3))).Unit
				local p = T.made(I, V(1.2, 5, 1), look(g + UP * 2 + way * 2, way) * LAY, 0.6, "fang")
				K.tween(p, 0.24, { CFrame = look(g + UP * 2 + way * I.radius * 0.95, way) * LAY }, Enum.EasingStyle.Quad)
				K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.26)
			end
			X.ring(P, g, I.radius)
			K.pillar(g, 3, 26, I.pal.glow, 0.5)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.8)
				end
			end
			K.landSound(I, I.at, 0.9)
		end,
		-- ── over the whole field ──
		rise = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left, noon = d.left or 7, d.time or 2.6
			local R = min(I.radius, 90)
			local parts, put = sunOf(I, left)
			local far = g + I.dir * R * 0.95
			local h = T.stand(d, "sun", parts, left, function(s, dt, t)
				-- (up out of the floor at the edge of the field, and over the middle of it when it is noon)
				local k = clamp(t / noon, 0, 1)
				local at = far:Lerp(g, k * k * 0.75) + UP * (-10 + 58 * sin(k * pi * 0.5))
				s.flare = max(0, (s.flare or 0) - dt * 1.4)
				local down = max(0, t - (left - 1.6))
				put(at - UP * down * 9, (6.5 + 2.5 * k + 4 * s.flare) * (1 - 0.4 * min(1, down)), t * (0.25 + 1.6 * s.flare))
			end)
			h.high = g:Lerp(far, 0.25) + UP * 48
			-- (first light: a line that runs over the field toward them and on)
			local side = V(-I.dir.Z, 0, I.dir.X)
			for i = 1, if X.low then 5 else 9 do
				X.later(0.4 + 1.2 * i / 9, function()
					local mid = g + I.dir * (R - 2 * R * i / 9)
					local wide = R * math.sqrt(max(0.05, 1 - ((R - 2 * R * i / 9) / R) ^ 2))
					X.line(P, mid - side * wide + UP * 0.4, mid + side * wide + UP * 0.4, 0.5, 0.5, 0.5, { fold = true, color = P.hue, color1 = P.hot })
					X.petals(P, mid + UP, wide * 0.6, 4, { rise = 6 })
				end)
			end
			-- (the ring that closes on whoever sings it in: shut, it is noon)
			local me = I.caster()
			for j = 0, 1 do
				X.later(noon - 1.3 + j * 0.15, function()
					X.ring(P, I.ground(me), 15 - j * 3, { inward = true, life = 1.15 - j * 0.15 })
				end)
			end
			K.landSound(I, me, 0.6)
		end,
		early = function(_d, I)
			X.sparks(K.lookOf(I), I.caster(), 3, { n = 4 })
		end,
		noon = function(d, I)
			local h = T.held(d, "sun")
			local P = K.lookOf(I)
			local high = h and h.high or I.at + UP * 48
			if h then
				h.flare = if d.k == 2 then 1.4 else 0.8
			end
			-- (a ray for each of them)
			for i, at in I.targets do
				if i <= (if X.low then 3 else 8) then
					X.line(P, high, at, 1.6, 3.4, 0.7, { grow = true, linger = true, color = P.hue, color1 = P.hot })
					K.pillar(I.ground(at), 2.2, 26, I.pal.glow, 0.6)
				end
			end
			allMended(I, 1)
			T.land(I, I.at, I.radius, if d.k == 2 then 1.6 else 1.1)
		end,
		warm = function(d, I)
			local h = T.held(d, "sun")
			local P = K.lookOf(I)
			if h then
				h.flare = max(h.flare or 0, 0.25)
			end
			X.petals(P, I.ground(I.at) + UP * 9, min(I.radius, 45), 9, { rise = -6, life = 1.4 })
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 2)
				end
			end
			allMended(I, 0.4)
		end,
		-- ── over their head ──
		sing = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 8
			local parts, put = sunOf(I, left)
			local h = T.stand(d, "sun", parts, left, function(s, dt, t)
				s.r += (0.7 + 0.26 * (s.k or 0) - s.r) * min(1, dt * 4)
				if s.to then
					local k = clamp((t - s.t0) / s.time, 0, 1)
					put(s.from:Lerp(s.to, k * k) + UP * 3 * sin(k * pi), s.r, t * 5)
				else
					s.now = I.caster() + UP * (7.5 + s.r + sin(t * 1.8) * 0.3)
					put(s.now, s.r, t * 0.9)
				end
			end)
			h.r = 0.1
			X.ring(P, I.ground(I.at), 9)
			M.toss(d, I, I.at + UP * 3, 3, 4)
			K.sound("cast", I.at, 0.5, 1.1)
		end,
		mend = function(d, I)
			local h = T.held(d, "sun")
			if h then
				h.k = d.k or 0
			end
			local from = h and h.now or I.at + UP * 8
			for i, at in I.healed do
				if i <= 4 then
					M.flyNote(d, I, from, function()
						return at + UP
					end, 0.45, { k = 0.8, twin = i % 2 == 0, bow = V((i % 3 - 1) * 3, 2, 0) })
				end
			end
			X.later(0.42, function()
				allMended(I, 0.5)
			end)
		end,
		send = function(d, I)
			local h = T.held(d, "sun")
			if h then
				h.from, h.to, h.t0, h.time = h.now or I.at, I.to, h.t, d.time or 0.35
			end
			X.line(K.lookOf(I), I.at, I.to, 0.5, 3, 0.5, { grow = true, fold = true, color = K.lookOf(I).hue, color1 = K.lookOf(I).hot, bend = UP * 3 })
		end,
		hit = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			T.drop(d.n, "sun", 0.1)
			local n = K.Q(8 + (d.k or 0))
			for i = 1, n do
				local way = (round(i / n * 2 * pi) + UP * (0.2 + 0.4 * (i % 2))).Unit
				local p = T.made(I, V(0.9, 3.4, 0.9), look(I.at + way * 1.5, way) * LAY, 0.55, "fang")
				K.tween(p, 0.22, { CFrame = look(I.at + way * (5 + 0.7 * (d.k or 0)), way) * LAY }, Enum.EasingStyle.Quad)
				K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.24)
			end
			X.ring(P, g, I.radius)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.6)
				end
			end
			allMended(I, 0.8)
			K.landSound(I, I.at, 0.5 + 0.05 * (d.k or 0))
		end,
	}
	BODY.sun = { hang = hand(1), fall = hand(1.2), rise = self_(3, 1), noon = self_(3.4, 1.2), sing = self_(2.4, 0.7), send = hand(1) }
	BEAT["sun.rise"] = function(I, _d, R)
		HOW.wait(I, HOW.feet(I, I.at), min(R, 60), 1.6)
	end
	BEAT["sun.noon"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { sky = true })
	end

	-- ══ grace ═════════════════════════════════════════════════════════════════
	ON.grace = {
		open = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 6
			local g = I.ground(I.at)
			local parts, put = greatWings(I, left + 1.4, 27)
			local h = T.stand(d, "wings", parts, left + 1.4, function(s, dt, t)
				local cf = M.stance(I) * F(0, 1.5, 2)
				-- (shut, then wide; breathing; and one great beat)
				local open = pop(clamp(t - 0.2, 0, 9), 0.5) * 0.92 + sin(t * 1.7) * 0.04
				if s.beat then
					s.beat += dt
					local b = s.beat
					open = if b < 0.16 then 1 + b * 1.6 elseif b < 0.36 then 1.25 - (b - 0.16) * 5.2 else 0.21 + min(0.5, (b - 0.36) * 0.8)
				end
				put(cf, open)
			end)
			h.at = g
			-- (feathers of light come in to them first)
			X.ring(P, g, 20, { inward = true, life = 0.45 })
			for i = 1, K.Q(10) do
				local at = over(g, 22, 10, i)
				fly(I, at + UP * (2 + i % 4), function()
					return I.caster() + UP * 3
				end, 0.4, { gem = "petal", size = 1.3, bow = V(0, 5, 0) })
			end
		end,
		shine = function(_d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			K.pillar(g, 5, 40, I.pal.glow, 0.9)
			X.petals(P, g + UP * 14, 20, 16, { rise = -7, life = 1.7 })
			allMended(I, 1)
			for i, at in I.targets do
				if i <= 4 then
					tap(I, at, 3)
				end
			end
			T.land(I, I.at, I.radius, 0.9)
		end,
		-- (a blow that would have been the last one)
		feather = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local p = deep(I, V(2.2, 8, 0.7), F(I.at + UP * 13) * A(0.6, 0, 0.5), 1.3, "petal", 0.6)
			local face = look(I.at + I.dir * 2.6 + UP * 1.5, I.dir)
			K.tween(p, 0.16, { CFrame = face * A(0, 0, 0.12) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.45, { CFrame = face * A(0.5, 0.4, 0.6) * F(0, -3, 0), Transparency = 1 }, nil, nil, 0.65)
			T.stand(d, "feather" .. tostring((d.k or 1) % 4), { p }, 1.3)
			M.hoop(P, I.at + I.dir * 2.4 + UP, I.dir, 4, 0.5, 0.12, 0.35)
			X.ring(P, g, 6)
			M.mended(I, I.at, 1)
			K.landSound(I, I.at, 0.5)
		end,
		beat = function(d, I)
			local h = T.held(d, "wings")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				h.beat = 0
				h.untilT = os.clock() + 1.5
			end
			X.later(0.18, function()
				for i = 1, K.Q(8) do
					local way = round(i / 8 * 2 * pi + 0.2)
					X.wave(P, g + way * 5, way, min(I.radius, 60) * 0.8, 6, { speed = 110, h = 5 })
				end
				for i = 1, K.Q(12) do
					local way = round(i / 12 * 2 * pi)
					local p = deep(I, V(1.3, 4.6, 0.4), look(g + way * 6 + UP * (2 + i % 3), way) * LAY, 0.8, "petal", 0.6)
					K.tween(p, 0.5, { CFrame = look(g + way * min(I.radius, 55) * 0.9 + UP * (3 + 2 * (i % 3)), way) * LAY * A(0, i, 0) }, Enum.EasingStyle.Quad)
					K.tween(p, 0.25, { Transparency = 1 }, nil, nil, 0.45)
				end
			end)
			allMended(I, 0.9)
			T.land(I, I.at, I.radius, 1.2 * (d.k or 1))
		end,
	}
	BODY.grace = { open = self_(3.2, 1), beat = self_(3.6, 1.2) }
	BEAT["grace.open"] = function(I, _d, R)
		HOW.stand(I, HOW.feet(I, I.at), min(R, 60), 1.8, { self = true, follow = true })
	end
	BEAT["grace.beat"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { self = true })
	end

	-- ══ rebirth ═══════════════════════════════════════════════════════════════
	-- a seed round somebody: six husks that meet at the top, and light between them
	ON.rebirth = {
		fold = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3.6
			local parts, husks = {}, {}
			for c = 1, 2 do
				for i = 1, if c == 1 then 6 else 5 do
					local p = deep(I, V(1, 1, 1), F(I.at), left + 1.2, "petal", if c == 1 then 0.1 else 0.6)
					table.insert(parts, p)
					table.insert(husks, { p, i / (if c == 1 then 6 else 5) * 2 * pi + c * 0.5, c })
				end
			end
			local heart = T.solid({ Name = "Heart", Shape = BALL, Size = V(1, 1, 1), CFrame = F(I.at), Color = I.pal.glow, Material = NEON, Transparency = 0.25, Pal = I.pal }, left + 1.2)
			table.insert(parts, heart)
			K.light(heart, I.pal.glow, 34, 2)
			local h = T.stand(d, "seed", parts, left + 1.2, function(s, dt, t)
				local g = I.ground(I.caster())
				s.beat = max(0, (s.beat or 0) - dt * 3)
				s.open = if s.opens then min(1, s.open + dt / 0.3) else 0
				local fold = clamp(t / 0.35, 0, 1)
				local k = min(1, t / 3)
				local big = 1 + 0.35 * k + 0.1 * s.beat + 0.03 * sin(t * (4 + 9 * k))
				for _, x in husks do
					local c = x[3]
					local long = (if c == 1 then 10.5 else 8.4) * big
					local wide = (if c == 1 then 4.4 else 3.4) * big
					x[1].Size = V(wide, long, wide * 0.24)
					-- (from wide open to shut round them; at last they fall flat)
					local lean = -0.2 + 1.5 * (1 - fold) ^ 2 + 1.65 * s.open
					x[1].CFrame = M.petal(g + UP * (0.3 + 0.2 * c), x[2] + t * 0.25, (2.5 - 0.3 * c) * big + 3 * s.open, lean, long)
				end
				local r = (3.4 + 2.6 * k + s.beat) * (1 + 1.5 * s.open)
				heart.Size, heart.CFrame = V(r, r * 1.3, r), F(g + UP * 4.6)
				heart.Transparency = 0.35 + 0.6 * s.open
			end)
			h.open = 0
			X.ring(P, I.ground(I.at), 16, { inward = true, life = 0.4 })
			K.sound("cast", I.at, 0.7, 0.7)
		end,
		fed = function(d, I)
			local h = T.held(d, "seed")
			if h then
				h.beat = 1
			end
			M.hoop(K.lookOf(I), I.at + UP * 2, UP, 5, 0.4, 0, 0.4)
			X.petals(K.lookOf(I), I.at + UP * 4, 4, 5, { rise = 4 })
		end,
		pulse = function(d, I)
			local h = T.held(d, "seed")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				h.beat = 0.6
			end
			-- (light runs to it over the floor from everywhere)
			for i = 1, K.Q(8) do
				local way = round(i / 8 * 2 * pi + (d.k or 1) * 0.4)
				local far = min(I.radius, 32)
				X.line(P, g + way * far + UP * 0.3, g + way * 4 + UP * 0.3, 0.2, 0.9, 0.6, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = V(-way.Z, 0, way.X) * 5 })
			end
			X.ring(P, g, 10 + 4 * (d.k or 1), { inward = true, life = 0.7 })
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 2.2)
				end
			end
		end,
		rise = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local k = d.k or 2
			local h = T.held(d, "seed")
			if h then
				h.opens = true
				h.untilT = os.clock() + 0.7
			end
			local left = d.left or 3.5
			local parts, put = greatWings(I, left, 16 + 4 * k)
			T.stand(d, "wings", parts, left, function(_s, _dt, t)
				put(M.stance(I) * F(0, 1.5, 2), min(1.05, pop(t, 0.35)) + sin(t * 2.4) * 0.05)
			end)
			K.pillar(g, 6, 60, I.pal.glow, 1)
			for i = 1, K.Q(12) do
				local at = over(g, min(I.radius, 45), 12, i)
				K.pillar(at, 1.2, 14 + 3 * k, I.pal.core, 0.6)
			end
			X.petals(P, g + UP * 3, 18, 16, { rise = 14, life = 1.4 })
			for i, at in I.targets do
				if i <= 4 then
					tap(I, at, 3)
				end
			end
			allMended(I, 1.1)
			T.land(I, I.at, I.radius, 1 + 0.2 * k)
		end,
		drift = function(_d, I)
			X.petals(K.lookOf(I), I.ground(I.at) + UP * 10, min(I.radius, 30), 9, { rise = -6, life = 1.5 })
			allMended(I, 0.4)
		end,
	}
	BODY.rebirth = { fold = self_(1.2, 1), rise = self_(3.8, 1.4) }
	BEAT["rebirth.fold"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), min(R, 45), min(left, 2.4))
	end
	BEAT["rebirth.rise"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { self = true, sky = true })
	end

	-- ══ orchard ═══════════════════════════════════════════════════════════════
	local GOLD = Color3.fromRGB(255, 190, 60) -- art: a ripe fruit
	local UNRIPE = Color3.fromRGB(126, 176, 74) -- art: one that isn't
	ON.orchard = {
		grow = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 10
			X.ring(P, I.ground(I.at), min(I.radius, 60))
			local spots: { Vector3 } = I.targets
			local small = clamp(I.radius / 46, 0.55, 1) -- (a garden round you, or a wood that hides a street)
			for i, at in spots do
				local g = I.ground(at)
				local parts, put = M.tree(I, (13 + (i % 3) * 2) * small, left)
				-- (its fruit hangs low enough to reach, on the side toward the middle)
				local way = K.flat(I.at - at)
				local hang = g + way * 3.4 * small + UP * 5.2 * (small * 0.6 + 0.4)
				local green = T.solid({ Name = "Fruit", Shape = BALL, Size = V(1, 1, 1), CFrame = F(hang), Color = UNRIPE, Material = Enum.Material.Grass }, left)
				local fruit = T.solid({ Name = "Fruit", Shape = BALL, Size = V(2.4, 2.4, 2.4), CFrame = F(hang), Color = GOLD, Material = NEON, Pal = { core = GOLD, glow = GOLD:Lerp(P.hot, 0.35), dark = GOLD:Lerp(UNRIPE, 0.5) } }, left)
				table.insert(parts, green)
				local leaf = T.made(I, V(0.5, 1.5, 0.3), F(hang), left, "petal")
				local ring, ringPut = M.rim(8, 0.3, GOLD, left, 0.15)
				table.insert(parts, fruit)
				table.insert(parts, leaf)
				for _, p in ring do
					table.insert(parts, p)
				end
				local face = rnd() * 6
				local h = T.stand(d, "tree" .. i, parts, left + 0.2, function(s, dt, t)
					s.sway = max(0, s.sway - dt * 2)
					if t < 1.2 or s.sway > 0 or t - (s.last or 0) > 0.09 then
						s.last = t
						put(F(g) * A(sin(t * 1.2 + i) * 0.012 + s.sway * 0.05 * sin(t * 30), face, 0), max(0.02, pop(t - 0.05 * i, 0.55)))
					end
					-- (small and green, then bigger, then gold: and a ring on the floor under it, go there)
					local want = if s.gold then 2.5 elseif s.gone and t - s.gone < 0.5 then 0.05 else 1.1 + 0.8 * clamp((t - (s.gone or 0)) / 2.6, 0, 1)
					s.r += (want - s.r) * min(1, dt * 9)
					local r = s.r * clamp((t - 0.5) * 3, 0.02, 1)
					local at = hang + UP * sin(t * 2 + i) * 0.15
					green.Size = V(r, r, r)
					green.Color = UNRIPE:Lerp(GOLD, clamp((t - (s.gone or 0)) / 3.4, 0, 0.6))
					green.CFrame = F(if s.gold then at - UP * 90 else at)
					fruit.Size = V(r, r, r)
					fruit.CFrame = F(if s.gold then at else at - UP * 90)
					leaf.CFrame = F(hang + UP * (r * 0.5 + 0.5)) * A(0.5, t, 0.4)
					ringPut(if s.gold then g + way * 3.4 * small else V(0, -80, 0), 2.6, t)
				end)
				h.r, h.sway, h.hang = 0.05, 0, hang
				X.later(0.05 * i, function()
					X.dust(P, g, 4, { n = 3 })
				end)
			end
			T.land(I, I.at, I.radius, 0.9)
		end,
		ripe = function(d, I)
			local h = T.held(d, "tree" .. tostring(d.k or 1))
			if h then
				h.gold = true
				X.sparks(K.lookOf(I), h.hang, 3, { n = 5 })
			end
		end,
		eat = function(d, I)
			local h = T.held(d, "tree" .. tostring(d.k or 1))
			local from = I.at + UP * 5
			if h then
				from = h.hang
				h.gold, h.gone, h.sway = false, h.t, 0.5
			end
			local to = I.to
			fly(I, from, function()
				return to + UP
			end, 0.3, { size = 1.5, gem = "cluster", color = GOLD, bow = UP * 2.5, done = function()
				allMended(I, 1)
				X.petals(K.lookOf(I), to, 2, 6, { rise = 4 })
			end })
		end,
		drop = function(d, I)
			local h = T.held(d, "tree" .. tostring(d.k or 1))
			local from = I.at + UP * 5
			if h then
				from = h.hang
				h.gold, h.gone, h.sway = false, h.t, 1
			end
			local to = I.to
			fly(I, from, function()
				return to
			end, d.time or 0.4, { size = 1.9, gem = "cluster", color = GOLD, bow = UP * 8, ease = "in", done = function()
				tap(I, to, 3.4)
				X.ring(K.lookOf(I), I.ground(to), 6)
				X.petals(K.lookOf(I), to, 2, 5, { rise = 5 })
			end })
		end,
		shake = function(d, I)
			local P = K.lookOf(I)
			for i = 1, 12 do
				local h = T.held(d, "tree" .. i)
				if h then
					h.sway = 1
					X.petals(P, h.hang + UP * 4, 4, 4, { rise = -5, life = 1.1 })
				end
			end
			X.ring(P, I.ground(I.at), min(I.radius, 50))
			X.dust(P, I.ground(I.at), 9, { n = 8 })
			K.landSound(I, I.caster(), 0.8)
		end,
	}
	BODY.orchard = { grow = self_(3, 1), shake = hand(1.2) }
	BEAT["orchard.grow"] = function(I, _d, R)
		HOW.wait(I, HOW.feet(I, I.at), min(R, 60), 1.5)
		HOW.burst(I, HOW.feet(I, I.at), min(R, 60), { fan = true })
	end
	BEAT["orchard.shake"] = function(I, _d, R)
		HOW.again(I, HOW.feet(I, I.at), min(R, 55), 1)
	end
end
