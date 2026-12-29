--[[
	PLAYS OF SHOT AND SPELL, DRAWN: the great ones of the subclasses and the Monarchs' pupils (BitLeveling,
	ORIGINAL). server/HunterLive/PlaysMagic8 does them. Installed by client/PlayFxMagic with what those before it
	made (M). The thing itself is here (a mountain that hangs over the street, a page as big as a house, a sky
	with a crack in it); what the whole place does round it is client/UltFx (its BEAT table has these names).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, _BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd, floor, sqrt = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random, math.floor, math.sqrt
	local round, out, look, stood, nip, tap, floorOf, orb = M.round, M.out, M.look, M.stood, M.nip, M.tap, M.floorOf, M.orb
	local onFoe, stance, rim, crown, hoopOf, join, up_, places = M.onFoe, M.stance, M.rim, M.crown, M.hoopOf, M.join, M.up_, M.places
	local facet, puffs, teeth = M.facet, M.puffs, M.teeth
	local FAR = V(0, -60, 0)
	local SNOW = Color3.fromRGB(236, 243, 250) -- art: snow on a peak
	local ICE = Color3.fromRGB(150, 202, 240) -- art: the inside of a glacier
	local SKY = 26 -- (how high what hangs over a field hangs)

	local function footOf(I: any): Vector3
		return I.ground(I.caster())
	end
	-- a spear of what it is made of: a shaft, a long head, two small wings under it. put(cf): it points where cf looks
	local function spearOf(I: any, P: any, size: number, life: number): ({ BasePart }, (CFrame) -> ())
		local parts = {
			T.bar(FAR, FAR + UP, 0.36 * min(2, size), P.hot, life, NEON, 0),
			T.made(I, V(0.8, 2.6, 0.5) * size, F(FAR), life, "double"),
			T.made(I, V(0.45, 1.5, 0.35) * size, F(FAR), life, "double"),
			T.made(I, V(0.45, 1.5, 0.35) * size, F(FAR), life, "double"),
		}
		return parts, function(cf: CFrame)
			T.layBar(parts[1], (cf * F(0, 0, 3 * size)).Position, (cf * F(0, 0, -1.6 * size)).Position)
			parts[2].CFrame = cf * F(0, 0, -2.6 * size) * LAY
			parts[3].CFrame = cf * F(0.55 * size, 0, -1.3 * size) * A(0, -0.7, 0) * LAY
			parts[4].CFrame = cf * F(-0.55 * size, 0, -1.3 * size) * A(0, 0.7, 0) * LAY
		end
	end

	-- ══ mountain ═════════════════════════════════════════════════════════════
	-- it has a peak with snow on it, shoulders, and (while it hangs) roots that point down. put(where its foot is)
	local function mountainOf(I: any, r: number, life: number): ({ BasePart }, (Vector3, number) -> ())
		local rock = X.floorColor(I.at):Lerp(Color3.fromRGB(84, 80, 84), 0.55) -- art: the grey of high rock
		local parts, seat = {}, {}
		local function add(way: Vector3, far: number, tall: number, w: number, lean: number, c: Color3, down: boolean?)
			table.insert(parts, T.solid({ Name = "Mountain", Gem = if #parts % 3 == 1 then "double" else "spire", Size = V(w, tall, w * 0.9), CFrame = F(FAR), Color = c, Material = Enum.Material.Slate }, life))
			table.insert(seat, { way * far, tall, way * lean, #parts * 1.3, down == true })
		end
		add(V(1, 0, 0), 0, r * 2.1, r * 1.15, 0, rock)
		for i = 1, 5 do
			add(round(i / 5 * 2 * pi), r * 0.36, r * (1.5 - (i % 3) * 0.22), r * 0.8, -0.1, rock:Lerp(BLACK, 0.1 + (i % 3) * 0.1))
		end
		for i = 1, 8 do
			add(round(i / 8 * 2 * pi + 0.3), r * 0.68, r * (0.92 - (i % 3) * 0.2), r * 0.6, -0.14, rock:Lerp(BLACK, 0.05 + (i % 4) * 0.09))
		end
		for i = 1, 7 do
			add(round(i / 7 * 2 * pi + 0.7), if i == 7 then 0 else r * 0.45, r * (0.75 - (i % 3) * 0.16), r * 0.6, 0.1, rock:Lerp(BLACK, 0.35), true)
		end
		-- (snow on the peak and on the two tallest shoulders)
		add(V(0, 0, 0), 0, r * 0.75, r * 0.46, 0, SNOW)
		seat[#seat].cap = r * 2.13
		for i = 1, 2 do
			add(round(i * 3 / 5 * 2 * pi), r * 0.27, r * 0.42, r * 0.28, -0.1, SNOW)
			seat[#seat].cap = r * 1.5
		end
		return parts, function(foot: Vector3, shake: number)
			for i, q in seat do
				local o = if shake > 0 then round(i * 5 + shake * 90) * 0.2 * min(1, shake) else V(0, 0, 0)
				if q[5] then
					parts[i].CFrame = stood(foot + q[1] + o - UP * q[2] * 0.96, q[2], q[3], q[4]) * A(pi, 0, 0)
				else
					local lift = if q.cap then q.cap - q[2] else -0.4
					parts[i].CFrame = stood(foot + q[1] + o + UP * lift, q[2], q[3], q[4])
				end
			end
		end
	end
	ON.mountain = {
		hang = function(d, I)
			local P = K.lookOf(I)
			local g, r, left = floorOf(I, I.at), I.radius, d.left or 3
			local parts, put = mountainOf(I, r * 0.92, 9)
			local h
			h = T.stand(d, "mountain", parts, 8.6, function(s, dt, t)
				s.at = s.at:Lerp(s.goal, min(1, dt * 9))
				s.shake = max(0, s.shake - dt * 1.5)
				local y = 27 + (1 - out(min(1, t / (d.time or 0.7)))) * 26 + sin(t * 1.4) * 0.5
				if s.fell then
					local k = min(1, (t - s.fell) / s.over)
					y = s.y * (1 - k * k)
				else
					s.y = y
				end
				put(s.at + UP * y, s.shake)
			end)
			h.at, h.goal, h.shake, h.y = g, g, 0, 27
			-- (its shadow: how much of the street it will take)
			local ring, putRing = rim(24, 0.42, P.hue, left + 0.4, 0.05)
			local inner, putIn = rim(14, 0.28, P.hot, left + 0.4, 0.1)
			join(ring, inner)
			T.stand(d, "shadow", ring, left + 0.4, function(_s, _dt, t)
				putRing(h.at + UP * 0.12, r, t * 0.4)
				putIn(h.at + UP * 0.12, r * (0.92 - (t * 0.7) % 0.8), -t * 0.5)
			end)
			for i = 1, K.Q(14) do
				-- (gravel trickles from its roots)
				local a = round(i * 2.4) * r * 0.6 * sqrt(i / 14)
				X.missile(P, g + a + UP * 25, g + a, 0.5, "rock", { size = 0.5 + (i % 3) * 0.2, t0 = 0.5 + i * 0.11 })
			end
			X.dim(P, 0.5, 1.2)
			K.landSound(I, I.at, 0.5)
		end,
		over = function(d, I)
			local h = T.held(d, "mountain")
			if h then
				h.goal = floorOf(I, I.at)
			end
		end,
		fall = function(d, I)
			local h = T.held(d, "mountain")
			if h then
				h.goal, h.at, h.fell, h.over = floorOf(I, I.at), floorOf(I, I.at), h.t, d.time or 0.32
			end
			local P = K.lookOf(I)
			local g = floorOf(I, I.at)
			for i = 1, K.Q(12) do
				local o = round(i / 12 * 2 * pi) * I.radius * 0.9
				X.line(P, g + o + UP * 34, g + o + UP * 6, 0.2, 1, 0.3, { grow = true, fold = true, color = WHITE, color1 = P.hue })
			end
			K.sound("cast", I.at, 1, 0.5)
		end,
		land = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			T.drop(d.n, "shadow", 0.1)
			local h = T.held(d, "mountain")
			if h then
				h.shake = 1
			end
			X.blow(P, g + UP, 6, { R = r * 1.2 })
			teeth(I, g, r * 1.12, K.Q(15), 5, 0.7, 2.6)
			X.shockwall(P, g, r * 2, { h = 4 })
			X.shockwall(P, g, r * 1.4, { h = 2.6, t0 = 0.09 })
			X.dust(P, g, r * 2, { n = 16, life = 1.3 })
			X.ground(P, g, r * 1.5, { life = 2.2, from = 0.6 })
			X.mark(P, g, r * 1.3, 4, { embers = false })
			for i = 1, K.Q(12) do
				local way = round(i * 2.4)
				X.missile(P, g + way * r * 0.8 + UP * 3, g + way * r * (1.5 + (i % 4) * 0.25), 0.55 + (i % 3) * 0.1, "rock", { size = 1 + (i % 3) * 0.6, arc = UP * (7 + (i % 4) * 3) })
			end
			K.debrisAt(I, g, 12)
			K.landSound(I, I.at, 1)
		end,
		split = function(d, I)
			local P = K.lookOf(I)
			local g, r, time = floorOf(I, I.at), I.radius, d.time or 0.26
			local h = T.held(d, "mountain")
			if h then
				h.shake = 1.6
			end
			-- (light runs up it from its foot, out of every crack)
			for i = 1, K.Q(11) do
				local way = round(i / 11 * 2 * pi)
				X.bolt(P, g + way * r * 0.95 + UP * 0.6, g + way * r * 0.2 + UP * r * (1.3 + (i % 3) * 0.2), { w = 1, life = time + 0.18, color = P.hot })
			end
			X.core(P, g + UP * r * 0.8, r * 0.7, {})
			K.sound("impact", I.at, 1, 0.6)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, R = floorOf(I, I.at), I.radius
			local k = clamp((d.k or 0.3) / 0.36, 0.5, 1)
			T.drop(d.n, "mountain", 0.12)
			X.blow(P, g + UP * R * 0.4, 5 + floor(k), { R = R })
			for i = 1, K.Q(22) do
				local way = round(i * 2.4)
				local far = R * (0.55 + (i % 5) * 0.16)
				local from = g + way * R * 0.2 + UP * (2 + (i % 5) * 2.8)
				X.missile(P, from, g + way * far + UP * 0.5, 0.42 + (i % 4) * 0.08, "rock", { size = 1.5 + (i % 4) * 0.7, arc = UP * (4 + (i % 3) * 4) })
				if i % 3 == 0 then
					X.later(0.42 + (i % 4) * 0.08, function()
						X.dust(P, g + way * far, 3.4, { n = 3 })
						X.ring(P, g + way * far, 3.4)
					end)
				end
			end
			X.shockwall(P, g, R * 1.3, { h = 3.4 })
			X.dust(P, g, R * 1.4, { n = 16, life = 1.4 })
			K.debrisAt(I, g, 14)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ whitesky ═════════════════════════════════════════════════════════════
	ON.whitesky = {
		white = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5
			local parts = puffs(I, K.Q(15), 9, WHITE:Lerp(P.hue, 0.06), left, { thick = 0.85, tint = 0.1, wide = 8, flat = 3.4, rate = 9, lit = 0.35 })
			local n = #parts
			-- (light runs about in it, never twice the same way)
			local veins = {}
			for i = 1, K.Q(18) do
				veins[i] = T.bar(FAR, FAR + UP, 0.3 + (i % 3) * 0.14, if i % 2 == 0 then P.hot else P.hue, left, NEON, 0.05)
			end
			join(parts, veins)
			local h
			h = T.stand(d, "sky", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.45))
				s.flash = max(0, s.flash - dt * 4)
				for i = 1, n do
					local far = sqrt((i - 0.5) / n)
					local at = round(i * 2.4 + t * 0.1) * R * 1.02 * far * (1.8 - 0.8 * come)
					parts[i].CFrame = F(g + at + UP * (SKY + (1 - far) * 2 + sin(t * 2 + i) * 0.5)) * A(0, i * 1.7, 0)
				end
				s.next -= dt
				if s.next <= 0 then
					s.next = 0.07
					for i, p in veins do
						if (i + floor(t * 14)) % 3 == 0 then
							local a = g + round(rnd() * 6.3) * R * sqrt(rnd()) + UP * (SKY - 1.6 - rnd() * 1.4)
							T.layBar(p, a, a + round(rnd() * 6.3) * (3 + rnd() * 5 + s.flash * 3) + UP * (rnd() - 0.5) * 1.4)
						end
					end
				end
			end)
			h.flash, h.next = 1, 0
			T.stand(d, "edge", T.edge(I, I.at, R, left), left)
			local lamp = K.part({ Name = "Lamp", Size = V(1, 1, 1), CFrame = F(g + UP * (SKY - 4)), Transparency = 1 }, left)
			K.light(lamp, WHITE:Lerp(P.hue, 0.3), 60, 2)
			X.ring(P, g, R)
			K.landSound(I, I.at, 0.5)
		end,
		strike = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "sky")
			if h then
				h.flash = 1
			end
			for i, at in I.targets do
				if i <= 8 then
					local foot = I.ground(at)
					X.bolt(P, V(at.X, foot.Y + SKY - 1, at.Z) + round(i * 2.1) * 2, up_(I, at, 0.8), { w = 1.5, life = 0.26 })
					tap(I, up_(I, at, 0.7), 3.4)
					X.ring(P, foot, 4)
				end
			end
			K.landSound(I, I.at, 0.45)
		end,
		blind = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "sky")
			if h then
				h.flash = 3
			end
			X.gather(P, floorOf(I, I.at) + UP * (SKY - 3), d.time or 0.34, { R = I.radius, dim = 0.8 })
			for i = 1, K.Q(9) do
				local at = floorOf(I, I.at) + round(i * 2.4) * I.radius * 0.9 * sqrt(i / 9)
				X.line(P, at + UP * SKY, at, 0.05, 0.12, d.time or 0.34, { grow = true, color = P.hue, color1 = P.hot })
			end
			K.sound("cast", I.at, 0.9, 0.6)
		end,
		down = function(d, I)
			local P = K.lookOf(I)
			local g, R = floorOf(I, I.at), I.radius
			-- (all of it: a wood of lightning, and one trunk in the middle)
			X.bolt(P, g + UP * SKY, g, { w = 4, life = 0.5 })
			for i = 1, K.Q(14) do
				local at = g + round(i * 2.4) * R * 0.95 * sqrt((i - 0.4) / 14)
				X.bolt(P, at + UP * SKY + round(i) * 2, at, { w = 1.2 + (i % 3) * 0.5, life = 0.34, t0 = (i % 5) * 0.025 })
				X.ring(P, at, 4.5, { t0 = (i % 5) * 0.025 })
			end
			for i, at in I.targets do
				if i <= 8 then
					X.bolt(P, at + UP * SKY, up_(I, at, 0.6), { w = 2, life = 0.4 })
					tap(I, up_(I, at, 0.7), 4.5)
				end
			end
			X.blow(P, g + UP * 2, 5, { R = R * 0.8 })
			X.shockwall(P, g, R, { h = 2.6 })
			X.dust(P, g, R, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, 1)
			T.drop(d.n, nil, 0.45)
		end,
	}

	-- ══ constellation ════════════════════════════════════════════════════════
	local HIGH = 15 -- (the stars hang low enough to be seen with the field under them)
	ON.constellation = {
		night = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 6
			-- (night falls over the field: small stars nobody set)
			local parts = {}
			local n = K.Q(26)
			for i = 1, n do
				parts[i] = T.bar(FAR, FAR + UP, 0.16 + (i % 3) * 0.06, if i % 4 == 0 then P.accent else WHITE, left, NEON, 0)
			end
			T.stand(d, "night", parts, left, function(_s, _dt, t)
				for i, p in parts do
					local at = g + round(i * 2.4 + t * 0.03) * R * 1.7 * sqrt(i / n) + UP * (HIGH + 5 + (i * 0.61) % 5)
					local s = 0.12 + 0.28 * max(0, sin(t * 2.4 + i * 1.7))
					T.layBar(p, at - UP * s, at + UP * s)
				end
			end)
			X.dim(P, 0.8, 1.6)
		end,
		star = function(d, I)
			local P = K.lookOf(I)
			local g, left, k = floorOf(I, I.at), d.left or 4, d.k or 1
			local top = g + UP * HIGH
			local parts = {}
			for i = 1, 4 do
				parts[i] = T.bar(FAR, FAR + UP, if i <= 2 then 0.5 else 0.42, if i <= 2 then P.hot else P.hue, left, NEON, 0)
			end
			local ring, put = rim(12, 0.24, P.hue, left, 0.1)
			local thread = T.bar(FAR, FAR + UP, 0.18, P.hue, left, NEON, 0.25)
			join(parts, ring)
			table.insert(parts, thread)
			local h
			h = T.stand(d, "star" .. k, parts, left, function(s, _dt, t)
				local e = out(min(1, t / 0.18))
				local down = if s.gone then clamp((t - s.gone) / 0.12, 0, 1) else 0
				local at = top + UP * (12 * (1 - e)) - UP * HIGH * down * 0.96
				local big = (1.9 + 0.35 * sin(t * 6 + k)) * (1 + (s.flare or 0))
				local a = t * 0.7 + k
				local side = round(a)
				T.layBar(parts[1], at - UP * big * 1.1, at + UP * big * 1.1)
				T.layBar(parts[2], at - side * big * 1.1, at + side * big * 1.1)
				local q = round(a + pi / 2) * 0.6
				T.layBar(parts[3], at - (UP * 0.6 + q) * big * 0.8, at + (UP * 0.6 + q) * big * 0.8)
				T.layBar(parts[4], at + (UP * 0.6 - q) * big * 0.8, at - (UP * 0.6 - q) * big * 0.8)
				put(g + UP * 0.12, 3.4 * e, -t)
				T.layBar(thread, g + UP * 0.3, at - UP * 2)
			end)
			h.star = true
			X.line(P, top + UP * 14, g, 0.15, 1, 0.3, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			X.blow(P, g + UP * 0.6, 2, { R = 4.6, quiet = true })
			-- (a line from the last one to this)
			local was = I.ground(I.to)
			if (was - g).Magnitude > 1 then
				local line_ = T.bar(FAR, FAR + UP, 0.3, P.hue, left, NEON, 0.05)
				T.stand(d, "join" .. k, { line_ }, left, function(_s, _dt, t)
					local e = out(min(1, t / 0.22))
					local a, b = was + UP * HIGH, top
					T.layBar(line_, a, a:Lerp(b, max(0.02, e)))
				end)
			end
			K.sound("cast", I.at, 0.5, 0.9 + k * 0.12)
		end,
		figure = function(d, I)
			local P = K.lookOf(I)
			local list = places(d.targets)
			local time = d.time or 0.5
			for key, h in T.kept(d) do
				if string.sub(key, 1, 4) == "join" then
					T.drop(d.n, key, 0.15)
				elseif h.star then
					h.flare = 0.6
				end
			end
			local parts = {}
			local n = #list
			for i = 1, n * 2 do
				parts[i] = T.bar(FAR, FAR + UP, if i <= n then 0.55 else 0.24, if i <= n then P.hot else P.hue, time + 1, NEON, 0)
			end
			local mid = floorOf(I, I.at)
			local h
			h = T.stand(d, "figure", parts, time + 0.9, function(s, _dt, t)
				local e = out(min(1, t / (time * 0.7)))
				local down = if s.gone then clamp((t - s.gone) / 0.12, 0, 1) else 0
				local y = UP * (HIGH * (1 - down) + 0.25)
				for i = 1, n do
					local a, b = I.ground(list[i]) + y, I.ground(list[i % n + 1]) + y
					T.layBar(parts[i], a, a:Lerp(b, max(0.02, e)))
					T.layBar(parts[n + i], a, a:Lerp(mid + y, max(0.02, e)))
				end
			end)
			h.figure = true
			X.later(time - 0.12, function()
				for _, q in T.kept(d) do
					if q.figure or q.star then
						q.gone = q.t
					end
				end
			end)
			X.gather(P, mid + UP * HIGH, time, { R = I.radius, dim = 0.7 })
			K.sound("cast", I.at, 0.8, 1.2)
		end,
		falls = function(d, I)
			local P = K.lookOf(I)
			local g, R = floorOf(I, I.at), I.radius
			local corners = {}
			for _, h in T.kept(d) do
				if h.star and h.parts[1] then
					table.insert(corners, I.ground(h.parts[1].Position))
				end
			end
			for i, at in corners do
				X.line(P, at, at + UP * 18, 2, 0.2, 0.5, { grow = true, fold = true, color = P.hot, color1 = P.hue })
				X.blow(P, at + UP, 3, { R = 6, t0 = i * 0.02 })
			end
			X.blow(P, g + UP, 5, { R = max(8, R * 0.8) })
			crown(I, g, R * 0.7, 8, K.Q(13))
			for i, at in I.targets do
				if i <= 8 then
					tap(I, up_(I, at, 0.7), 4)
				end
			end
			X.shockwall(P, g, R * 1.1, { h = 2.4 })
			X.air("mote", g + UP * 3, R, K.Q(26), P.hot)
			X.dust(P, g, R, { n = 10 })
			K.debrisAt(I, g, 7)
			K.landSound(I, I.at, 0.8 + 0.2 * (d.k or 0))
			X.later(0.15, function()
				T.drop(d.n, nil, 0.4)
			end)
		end,
	}

	-- ══ leafpage ═════════════════════════════════════════════════════════════
	-- a sheet of light with lines written on it, r wide and a third longer. put(cf): it lies in cf's floor, its head along
	-- cf's look
	local function pageOf(P: any, r: number, life: number): ({ BasePart }, (CFrame) -> ())
		local paper, ink = P.hue, WHITE:Lerp(P.hot, 0.3)
		local w, L = r * 0.8, r * 1.08
		local parts, seat = {}, {}
		local function add(x1: number, z1: number, x2: number, z2: number, wide: number, c: Color3, y: number, tr: number)
			table.insert(parts, T.bar(FAR, FAR + UP, wide, c, life, NEON, tr))
			table.insert(seat, { x1, z1, x2, z2, y })
		end
		-- (the paper itself: bands of pale light one beside another)
		for i = 1, 9 do
			local z = ((i - 0.5) / 9 * 2 - 1) * L
			add(-w, z, w, z, min(1.9, L * 2 / 9), paper, 0, 0.86)
		end
		for i = -1, 1, 2 do
			add(w * i, -L, w * i, L, 0.42, WHITE, 0.1, 0)
			add(-w, L * i, w, L * i, 0.42, WHITE, 0.1, 0)
		end
		-- (what is written on it: a heading, lines with gaps between the words, a figure at its foot)
		add(-w * 0.45, -L * 0.8, w * 0.45, -L * 0.8, 0.9, ink, 0.25, 0)
		for i = 1, 6 do
			local z = L * (-0.6 + i * 0.13)
			local cut = -w * 0.7 + w * 1.4 * (0.3 + (i * 0.37) % 0.45)
			add(-w * 0.75, z, cut - w * 0.06, z, 0.5, ink, 0.25, 0)
			add(cut + w * 0.06, z, w * (0.75 - (i % 3) * 0.12), z, 0.5, ink, 0.25, 0)
		end
		for i = 1, 8 do
			local a = floor((i - 1) / 4) * pi / 4 + (i - 1) % 4 * pi / 2
			local b = a + pi / 2
			add(cos(a) * w * 0.32, L * 0.56 + sin(a) * w * 0.32, cos(b) * w * 0.32, L * 0.56 + sin(b) * w * 0.32, 0.42, P.accent, 0.25, 0)
		end
		return parts, function(cf: CFrame)
			for i, q in seat do
				T.layBar(parts[i], (cf * F(q[1], q[5], q[2])).Position, (cf * F(q[3], q[5], q[4])).Position)
			end
		end
	end
	ON.leafpage = {
		page = function(d, I)
			local P = K.lookOf(I)
			local g, r, time, left = floorOf(I, I.at), I.radius, d.time or 1.9, d.left or 5
			local parts, put = pageOf(P, r, left)
			local dir = K.flat(I.dir)
			local h
			h = T.stand(d, "page", parts, left, function(s, dt, t)
				s.at = s.at:Lerp(s.goal, min(1, dt * 8))
				local k = min(1, t / time)
				if s.turn then
					-- (over it goes, about its far edge, as a page does)
					local e = clamp((t - s.turn) / s.over, 0, 1)
					local L = r * 1.08
					local hinge = look(s.at + s.way * L + UP * 0.4, s.way)
					put(hinge * A(-pi * e * e, 0, 0) * F(0, 0, L))
					return
				end
				-- (side to side, slower the lower: it tips the way it slides)
				local sway = (1 - k) * sin(t * 4.2)
				local y = 25 * (1 - k ^ 1.5) + 0.35
				local cf = look(s.at + UP * y + V(-dir.Z, 0, dir.X) * sway * 6, dir)
				put(cf * A(0.22 * (1 - k) * cos(t * 3), 0.1 * sway, sway * 0.55))
			end)
			h.at, h.goal = g, g
			local ring, putRing = rim(22, 0.36, P.hue, time + 0.3, 0.05)
			T.stand(d, "shadow", ring, time + 0.2, function(_s, _dt, t)
				putRing(h.at + UP * 0.12, r * (1.15 - 0.15 * min(1, t / time)), t * 0.3)
			end)
			X.air("mote", g + UP * 14, r, K.Q(14), P.hot)
			K.landSound(I, I.at, 0.3)
		end,
		drift = function(d, I)
			local h = T.held(d, "page")
			if h and not h.turn then
				h.goal = floorOf(I, I.at)
			end
		end,
		land = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local h = T.held(d, "page")
			if h then
				h.at, h.goal = g, g
			end
			X.ring(P, g, r * 1.4)
			X.ring(P, g, r * 1.1, { t0 = 0.06 })
			X.sparks(P, g + UP, r * 0.7, { n = 26 })
			X.dust(P, g, r * 1.3, { n = 12 })
			for i = 1, K.Q(14) do
				local way = round(i / 14 * 2 * pi)
				X.line(P, g + way * r * 0.95 + UP * 0.4, g + way * r * 1.5 + UP * 1.4, 1, 0.1, 0.34, { grow = true, fold = true, color = P.hot, color1 = P.hue })
			end
			for i, at in I.targets do
				if i <= 8 then
					nip(I, at, 1.3)
				end
			end
			K.landSound(I, I.at, 0.6)
		end,
		turn = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "page")
			local dir = K.flat(I.dir)
			if h then
				h.turn, h.over, h.way = h.t, d.time or 0.3, dir
			end
			local g, r = floorOf(I, I.at), I.radius
			local side = V(-dir.Z, 0, dir.X)
			for i = -3, 3 do
				X.tail(P, function(t)
					local e = clamp(t / (d.time or 0.3), 0, 1)
					local a = pi * e * e
					return g + dir * r * 1.08 + side * i * r * 0.26 + (dir * -cos(a) + UP * sin(a)) * r * 2.1 + UP * 0.4
				end, d.time or 0.3, { w = 0.9, lag = 0.16, color = P.hot, color1 = P.hue, bright = 2.4 })
			end
			K.sound("cast", I.at, 0.8, 0.9)
		end,
		flung = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			local dir = K.flat(I.dir)
			X.wave(P, g - dir * r * 0.4, dir, r * 3, r * 1.4, { speed = 80 })
			X.blow(P, g + dir * r + UP, 4, { R = r })
			for i, at in I.targets do
				if i <= 8 then
					tap(I, up_(I, at, 0.7), 4, dir)
				end
			end
			X.dust(P, g + dir * r, r * 1.2, { n = 10 })
			K.landSound(I, I.at, 0.9)
			X.later(0.12, function()
				T.drop(d.n, "page", 0.35)
			end)
		end,
	}

	-- ══ twinsuns ═════════════════════════════════════════════════════════════
	-- a sun on the ground: a molten ball, bands of light that run down the face it turns to whoever looks, and tongues of fire close round it that run with its rolling
	local function sunOf(I: any, r: number, life: number): ({ BasePart }, (Vector3, number, number) -> ())
		local P = K.lookOf(I)
		local parts = {}
		local m, n = 9, 30
		-- (bands of fire that run down over its face as it rolls)
		for i = 1, m do
			parts[i] = T.bar(FAR, FAR + UP, 1, if i % 3 == 0 then WHITE:Lerp(P.hot, 0.5) else P.hot, life, NEON, 0)
		end
		for i = 1, n do
			parts[m + i] = T.made(I, V(1.6, 4, 1.2), F(FAR), life, "petal")
		end
		local ring, putRing = hoopOf(18, 0.3, P.hot, life, 0)
		join(parts, ring)
		-- (its body: a molten stone, solid all through)
		local heart = T.solid({ Name = "Sun", Shape = Enum.PartType.Ball, Size = V(1, 1, 1) * r * 2, CFrame = F(FAR), Color = P.hue:Lerp(P.hot, 0.35), Material = Enum.Material.Glacier }, life)
		table.insert(parts, heart)
		K.light(heart, P.hue, 40, 3)
		return parts, function(at: Vector3, roll: number, big: number)
			local cam = (game:GetService("Workspace") :: any).CurrentCamera
			local eye = if cam then cam.CFrame.Position else I.caster() + UP * 10
			local cf = look(at, eye - at)
			local R = r * big
			for i = 1, m do
				local lat = ((i / m + roll * 0.12) % 1 - 0.5) * 2.5
				local y, near = sin(lat) * R, cos(lat) * R
				local turn = sin(i * 2.4 + roll) * 0.35
				local half = 0.5 + (i * 0.37) % 0.3
				local w = R * 0.24 * max(0.15, cos(lat))
				parts[i].Size = V(w, w, 1)
				T.layBar(parts[i], (cf * F(sin(turn - half) * near, y, -cos(turn - half) * near * 1.02)).Position, (cf * F(sin(turn + half) * near, y, -cos(turn + half) * near * 1.02)).Position)
			end
			for i = 1, n do
				local L = R * (0.42 + 0.16 * sin(roll * 4 + i * 1.9) + (i * 7 % 5) * 0.09)
				local p = parts[m + i]
				p.Size = V(0.8 + L * 0.24, L, 0.8)
				p.CFrame = cf * A(0, 0, i / n * 2 * pi + roll) * F(0, R * 0.94 + L * 0.36, 0.6)
			end
			heart.Size = V(1, 1, 1) * R * 1.96
			heart.CFrame = F(at) * A(0, 0, roll)
			putRing(cf, R * 1.04, -roll)
		end
	end
	ON.twinsuns = {
		rise = function(d, I)
			local P = K.lookOf(I)
			local g, wide, w, time, left = floorOf(I, I.at), I.radius, d.width or 5, d.time or 2.2, d.left or 2.8
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			for j = -1, 1, 2 do
				local parts, put = sunOf(I, w, left)
				T.stand(d, "sun" .. j, parts, left, function(_s, _dt, t)
					local k = min(1, t / time)
					local far = wide * (1 - k * k)
					local come = out(min(1, t / 0.4))
					put(g + side * j * max(far, w * 0.35) + UP * (w * (2 * come - 1)), -j * ((wide - far) / w + t * 0.4), 0.4 + 0.6 * come)
				end)
				-- (what it rolls over burns behind it)
				for i = 1, 6 do
					local k0 = sqrt(max(0, 1 - (1 - i / 7)))
					local at = g + side * j * wide * (1 - i / 7)
					X.line(P, at + UP * 0.2 - dir * w * 0.5, at + UP * 0.2 + dir * w * 0.5, 0.9, 0.5, 1, { t0 = k0 * time, linger = true, color = P.hot, color1 = P.hue })
					X.air("ember", at + UP, w * 0.6, 3, P.hue)
				end
			end
			-- (where they meet, and when: the ring shuts as they touch)
			local ring, put = rim(20, 0.42, P.hot, left, 0)
			local still, putS = rim(16, 0.28, P.hue, left, 0.1)
			join(ring, still)
			T.stand(d, "when", ring, left, function(_s, _dt, t)
				put(g + UP * 0.14, max(2.2, 2.2 + 11 * (1 - t / time)), t)
				putS(g + UP * 0.14, 2.6, -t)
			end)
			X.dim(P, 0.4, 1)
			K.landSound(I, I.at, 0.5)
		end,
		meet = function(d, I)
			local P = K.lookOf(I)
			local g, R, good = floorOf(I, I.at), I.radius, d.k == 1
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local far = if good then 0 else d.width or 0
			T.drop(d.n, nil, 0.1)
			for j = -1, 1, 2 do
				if far > 4 or j == 1 then
					local at = g + (if far > 4 then side * j * far else V(0, 0, 0))
					local r = if far > 4 then R * 0.7 else R
					X.blow(P, at + UP * 2.4, if good then 6 elseif far > 4 then 4 else 5, { R = r })
					for i = 1, K.Q(if good then 16 else 9) do
						-- (tongues of it, up and out)
						local way = round(i * 2.4)
						local p = T.made(I, V(2, 7, 1.4), look(at + UP * 2, way + UP * 0.7) * LAY, 0.7, "petal")
						K.tween(p, 0.34, { CFrame = look(at + way * r * 0.9 + UP * (3 + i % 4 * 2), way + UP * 0.7) * LAY, Size = V(2.8, 11, 1.8) }, Enum.EasingStyle.Quad)
						K.tween(p, 0.24, { Size = V(0.2, 0.4, 0.2) }, nil, nil, 0.36)
					end
					X.shockwall(P, at, r * 1.2, { h = 3 })
					X.mark(P, at, r * 0.8, 3)
				end
			end
			if good then
				X.line(P, g, g + UP * 40, 5, 1, 0.6, { grow = true, fold = true, color = WHITE, color1 = P.hue })
				X.shockwall(P, g, R * 1.5, { h = 4, t0 = 0.08 })
				X.shafts(P, g + UP * 3, R)
			end
			for i, at in I.targets do
				if i <= 8 then
					tap(I, up_(I, at, 0.7), 4)
				end
			end
			X.embers(P, g, R, 2)
			X.dust(P, g, R, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, if good then 1 else 0.8)
		end,
	}

	-- ══ bellows ══════════════════════════════════════════════════════════════
	-- two of them, over your shoulders: ribs of fire from a wide one at the back to a nozzle at the front
	ON.bellows = {
		stand = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5.5
			local parts, ribs = {}, {}
			for j = -1, 1, 2 do
				for i = 1, 5 do
					local hoop, put = hoopOf(8, if i == 1 then 0.44 else 0.32, if i % 2 == 0 then P.hot else P.hue, left, 0)
					join(parts, hoop)
					table.insert(ribs, { put = put, j = j, i = i })
				end
			end
			local h
			h = T.stand(d, "bellows", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.35))
				-- (full it is long; as it blows it goes flat, and slowly fills again)
				s.full = min(1, s.full + dt * 2.6)
				local cf = stance(I)
				for _, q in ribs do
					local u = (q.i - 1) / 4
					local r = (2.5 - u * 1.9) * come * (1 + (1 - s.full) * 0.25)
					q.put(cf * F(q.j * 3.6, 2.6, 5.4 - u * (1.6 + 3 * s.full)), r, t * 0.3)
				end
			end)
			h.full = 0
			X.ring(P, footOf(I), 6)
		end,
		blow = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "bellows")
			if h then
				h.full = 0
			end
			local k, of = d.k or 1, d.of or 5
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local g, L, w = I.ground(I.at), d.range or 24, d.width or 8
			local hot = k / of
			local last = k >= of
			local time = 0.2 + L / 200
			-- (fire pours out of both of them and fans as it goes, hotter each time)
			local Q = table.clone(P)
			Q.hot, Q.hue = P.hue:Lerp(P.hot, 0.2 + hot * 0.8), P.deep:Lerp(P.hue, 0.4 + hot * 0.6)
			for s = -1, 1, 2 do
				X.breath(Q, g + side * s * 1.8 + UP * 3 + dir * 2, (dir * L + side * s * w * 0.6 - UP * 2.4).Unit, L * (0.5 + hot * 0.2))
			end
			-- (long tongues of it lean out along the way and are gone)
			for i = 1, K.Q(14 + k * 2) do
				local x = (i * 0.618) % 1 * 2 - 1
				local a = (i * 0.37) % 0.4
				local tall = 4.6 + hot * 3 + (i % 4) * 0.9
				local lean = (dir + side * x * 0.35) * 2.4
				local p = T.made(I, V(tall * 0.3, tall, 1), stood(g + side * x * 1.6 + UP * 1.4, tall, lean, i), time + 0.4, "petal")
				p.Color = if i % 3 == 0 then Q.hot else Q.hue
				K.tween(p, time, { CFrame = stood(g + dir * L * (0.42 + a) + side * x * w * 0.8 + UP * (0.5 + i % 3), tall * 1.2, lean, i) }, Enum.EasingStyle.Quad, nil, (i % 5) * 0.03)
				K.tween(p, 0.2, { Size = V(0.2, tall * 0.7, 0.2) }, nil, nil, time + 0.06)
			end
			-- (and a few streaks show how fast)
			for i = 1, K.Q(5) do
				local x = (i * 0.618) % 1 * 2 - 1
				X.line(Q, g + side * x * 2 + UP * (1.2 + i % 3), g + dir * L * (0.7 + (i % 3) * 0.13) + side * x * w + UP * (1 + i % 4), 0.2, 0.5, time + 0.1, { t0 = (i % 5) * 0.04, grow = true, fold = true, color = Q.hot, color1 = Q.hue, bright = 2 })
			end
			for i = 1, K.Q(5 + k) do
				-- (and tongues that stand up where it went)
				local at = g + dir * L * (i / (5 + k)) + side * ((i * 0.618) % 1 * 2 - 1) * w * 0.7 * i / (5 + k)
				local tall = 3.4 + hot * 4 + (i % 3)
				local p = T.made(I, V(tall * 0.34, tall, 1.1), stood(at - UP * tall, tall, dir * 0.35, i), 0.75, "petal")
				K.tween(p, 0.14, { CFrame = stood(at, tall, dir * 0.5, i) }, Enum.EasingStyle.Quad, nil, 0.05 + time * i / (5 + k))
				K.tween(p, 0.25, { Size = V(0.2, 0.3, 0.2) }, nil, nil, 0.4 + time * i / (5 + k))
			end
			X.embers(P, g + dir * L * 0.6, w, 1.4)
			if last then
				X.blow(P, g + dir * L * 0.85 + UP, 5, { R = w * 1.2 })
				X.shockwall(P, g + dir * L * 0.8, w * 1.3, { h = 2.6 })
				K.debrisAt(I, g + dir * L * 0.8, 7)
			end
			K.sound("cast", I.at, 0.6 + hot * 0.4, 1.1 - hot * 0.4)
		end,
		burn = function(d, I)
			for i, at in I.targets do
				if i <= 7 then
					tap(I, up_(I, at, 0.7), 3 + (d.k or 1) * 0.3, I.dir)
				end
			end
			K.landSound(I, I.at, 0.35 + (d.k or 1) * 0.08)
		end,
	}

	-- ══ horizon ══════════════════════════════════════════════════════════════
	ON.horizon = {
		shot = function(d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			local L = d.range or 90
			local from = up_(I, I.at, 1)
			-- (gone in a blink, and a long way off you see it climb, cross the whole sky over you, and sink behind you)
			X.missile(P, from, from + dir * L, d.time or 0.3, "arrow", { size = 2.2 })
			X.line(P, from, from + dir * L, 1.1, 0.4, 0.5, { grow = true, linger = true, color = P.hot, color1 = P.hue })
			X.wave(P, I.ground(I.at) + dir * 2, dir, min(40, L), d.width or 4, { speed = 200 })
			local g = footOf(I)
			local left = max(0.6, (d.left or 3.4) - 1.2)
			local star = orb(I, 3, left + 0.4)
			local far = 58
			T.stand(d, "star", { star }, left + 0.3, function(_s, _dt, t)
				local a = clamp((t - 0.3) / left, 0, 1) * pi
				star.CFrame = F(g + dir * cos(a) * far + UP * (3 + sin(a) * 25))
			end)
			X.tail(P, function(t)
				local a = clamp(t / left, 0, 1) * pi
				return g + dir * cos(a) * far + UP * (3 + sin(a) * 25)
			end, left, { w = 1.3, lag = 0.5, t0 = 0.3, color = P.hot, color1 = P.hue, bright = 3 })
			X.ring(P, g, 5)
			-- (where it will come through: two thin lines on the floor that turn with you, brighter the nearer it is)
			local w = (d.width or 4) * 1.6
			local lane = {}
			for i = 1, 18 do
				lane[i] = T.bar(FAR, FAR + UP, if i > 12 then 0.4 else 0.26, if i > 12 then P.hot else P.hue, left + 0.4, NEON, 0.25)
			end
			T.stand(d, "lane", lane, left + 0.3, function(_s, _dt, t)
				local cf = stance(I)
				local way = K.flat(cf.LookVector)
				local at = footOf(I) + UP * 0.14
				local across = V(-way.Z, 0, way.X)
				local k = clamp(t / left, 0, 1)
				for i = 1, 12 do
					local row = floor((i - 1) / 2)
					local from = at + across * w * (if i % 2 == 0 then 1 else -1) + way * (row * 14 - 24)
					T.layBar(lane[i], from, from + way * (3 + 8 * k))
				end
				-- (arrowheads run along it, the way it will go)
				for i = 1, 6 do
					local u = (t * 0.9 + floor((i - 1) / 2) / 3) % 1
					local tip = at + way * (u * 78 - 24)
					T.layBar(lane[12 + i], tip, tip - way * 3 + across * (if i % 2 == 0 then 2.4 else -2.4))
				end
			end)
		end,
		line = function(d, I)
			local P = K.lookOf(I)
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local g, L, w = I.ground(I.at), d.range or 80, (d.width or 6)
			for j = -1, 1, 2 do
				X.line(P, g + side * j * w + UP * 0.2, g + side * j * w + dir * L + UP * 0.2, 0.5, 0.5, (d.time or 0.3) + 0.4, { grow = true, linger = true, color = P.hue, color1 = P.hot })
			end
			X.gather(P, g + UP * 5, d.time or 0.3, { R = 16, dim = 0.6 })
			K.sound("cast", I.at, 0.9, 0.6)
		end,
		back = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "lane", 0.1)
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local g, L, w, time, k = I.ground(I.at), d.range or 80, d.width or 6, d.time or 0.36, d.k or 1
			local size = 3.2 + 1.8 * k
			-- (as long as a street: a head like a ship's bow, a shaft of light, three feathers each side)
			local parts = {
				T.made(I, V(1.5 * size * 0.62, 5 * size * 0.62, 1), F(FAR), time + 0.5, "double"),
				T.bar(FAR, FAR + UP, 0.3 * size, P.hot, time + 0.5, NEON, 0),
			}
			for i = 1, 6 do
				parts[2 + i] = T.made(I, V(1.1, 1.5 * size * 0.7, 0.8), F(FAR), time + 0.5, "petal")
			end
			T.stand(d, "arrow", parts, time + 0.4, function(_s, _dt, t)
				local cf = look(g + UP * 5 + dir * (L + 26) * (t / time), dir)
				parts[1].CFrame = cf * LAY
				T.layBar(parts[2], (cf * F(0, 0, size)).Position, (cf * F(0, 0, size * 5.4)).Position)
				for i = 1, 6 do
					local j = if i % 2 == 0 then 1 else -1
					parts[2 + i].CFrame = cf * F(j * 0.5 * size * 0.6, 0, size * (4 + floor((i - 1) / 2) * 0.6)) * A(0, j * -0.5, 0) * LAY
				end
			end)
			X.beam(P, g + UP * 5, g + dir * L + UP * 5, 1.6 + k * 1.4, { hold = 0.2, wind = 6 })
			X.wave(P, g, dir, L, w * 1.1, { speed = L / time })
			for i = 1, K.Q(16) do
				local x = ((i * 0.618) % 1 * 2 - 1) * w * 1.1
				local a = g + side * x + UP * (0.8 + (i % 5) * 1.8)
				X.line(P, a, a + dir * L, 1.1, 0.2, time + 0.14, { t0 = (i % 4) * 0.02, grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			X.later(time, function()
				local goal = g + dir * L
				X.blow(P, goal + UP * 2, 4 + floor(k + 0.5), { R = 10 + 4 * k })
				X.shockwall(P, goal, 12, { h = 2.6 })
				K.debrisAt(I, goal, 7)
			end)
			K.landSound(I, I.at, 1)
		end,
		through = function(_d, I)
			tap(I, up_(I, I.at, 0.7), 5, I.dir)
			X.ring(K.lookOf(I), I.ground(I.at), 5)
			K.landSound(I, I.at, 0.4)
		end,
	}

	-- ══ skycrack ═════════════════════════════════════════════════════════════
	ON.skycrack = {
		shot = function(d, I)
			local P = K.lookOf(I)
			local k, left, R = d.k or 1, d.left or 5, I.radius
			local top = I.ground(I.to) + UP * SKY
			X.missile(P, up_(I, I.at, 1), top, 0.24, "arrow", { size = 1.7 })
			X.line(P, up_(I, I.at, 1), top, 0.5, 0.5, 0.34, { grow = true, fold = true, color = P.hot, color1 = P.hue })
			X.later(0.24, function()
				-- (a crack in it, wider with every shot: you see light through it)
				local parts, seat = {}, {}
				local arms = 5 + k
				for i = 1, arms do
					local a = i / arms * 2 * pi + k
					local was = V(0, 0, 0)
					for j = 1, 3 do
						local p = round(a + sin(i * 5 + j * 3) * 0.35) * R * (0.3 + k * 0.12) * j / 3 * 1.5
						local b = T.bar(FAR, FAR + UP, 0.75 - j * 0.16, if j == 1 then WHITE else P.hot, left, NEON, 0)
						table.insert(parts, b)
						table.insert(seat, { was, p, (j - 1) * 0.04 })
						if j == 2 then
							local fork = p + round(a + 0.9) * R * 0.14
							table.insert(parts, T.bar(FAR, FAR + UP, 0.32, P.hue, left, NEON, 0))
							table.insert(seat, { p, fork, 0.08 })
						end
						was = p
					end
				end
				local h
				h = T.stand(d, "crack" .. k, parts, left, function(s, dt, t)
					s.shake = max(0, (s.shake or 0) - dt)
					local o = if s.shake > 0 then round(t * 80) * 0.35 * s.shake else V(0, 0, 0)
					for i, q in seat do
						local e = clamp((t - q[3]) / 0.06, 0.02, 1)
						T.layBar(parts[i], top + q[1] + o, top + q[1]:Lerp(q[2], e) + o)
					end
				end)
				h.crack = true
				X.core(P, top, 5 + k, {})
				X.sparks(P, top, 7, { n = 12, dir = -UP })
				for i = 1, 4 do
					X.missile(P, top + round(i * 1.6) * 2, I.ground(I.to) + round(i * 1.6) * 5, 0.5, "shard", { size = 1.1 })
				end
			end)
			K.sound("cast", I.at, 0.7, 1)
		end,
		bolt = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			X.bolt(P, g + UP * SKY, g, { w = 1.8 + (d.k or 1) * 0.4, life = 0.32 })
			X.bolt(P, g + UP * SKY, g + round(d.k or 1) * 2, { w = 0.8, life = 0.26, t0 = 0.03 })
			X.blow(P, g + UP * 0.6, 3, { R = r })
			X.ring(P, g, r)
			for i, at in I.targets do
				if i <= 6 then
					nip(I, at, 1.2)
				end
			end
			K.landSound(I, I.at, 0.55)
		end,
		breaks = function(d, I)
			local P = K.lookOf(I)
			local top = floorOf(I, I.at) + UP * SKY
			for _, h in T.kept(d) do
				if h.crack then
					h.shake = 1
				end
			end
			for i = 1, K.Q(12) do
				local a = round(i / 12 * 2 * pi)
				X.line(P, top + a * 3, top + a * I.radius * 1.3 + round(i * 5) * 2, 1.1, 0.4, (d.time or 0.42) + 0.1, { t0 = (i % 3) * 0.05, grow = true, linger = true, color = WHITE, color1 = P.hot, bright = 3 })
			end
			X.dim(P, 0.8, d.time or 0.42)
			K.sound("impact", I.at, 1, 0.7)
		end,
		shards = function(d, I)
			local P = K.lookOf(I)
			local g, R = floorOf(I, I.at), I.radius
			T.drop(d.n, nil, 0.12)
			-- (its pieces: long panes of it, that come down point first and stand in the floor)
			for i = 1, K.Q(20) do
				local at = g + round(i * 2.4) * R * 0.96 * sqrt((i - 0.4) / 20)
				local tall = 5 + (i % 4) * 1.8
				local lean = round(i * 1.7) * 0.22
				local t0 = (i % 6) * 0.03
				local rest = stood(at - UP * tall * 0.25, tall, lean, i)
				local p = facet(I, V(1.08, tall, 1.02), rest + UP * SKY, 2.4, if i % 2 == 0 then "double" else "fang", P.hue:Lerp(WHITE, 0.25 + (i % 3) * 0.2))
				K.tween(p, 0.15, { CFrame = rest }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t0)
				K.tween(p, 0.4, { CFrame = rest - UP * tall }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.4 + t0)
				X.line(P, at + UP * SKY, at, 0.2, 0.9, 0.24, { t0 = t0, grow = true, fold = true, color = P.hot, color1 = P.hue })
				if i % 3 == 0 then
					X.later(t0 + 0.15, function()
						X.ring(P, at, 4)
						X.sparks(P, at + UP * 0.5, 4, { n = 6 })
					end)
				end
			end
			X.blow(P, g + UP * 2, 5, { R = R * 0.85, t0 = 0.12 })
			X.shockwall(P, g, R, { h = 2.6, t0 = 0.12 })
			for i, at in I.targets do
				if i <= 8 then
					tap(I, up_(I, at, 0.7), 4)
				end
			end
			X.dust(P, g, R, { n = 12 })
			K.debrisAt(I, g, 9)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ ninth ════════════════════════════════════════════════════════════════
	ON.ninth = {
		eight = function(d, I)
			local P = K.lookOf(I)
			local n, left = d.k or 8, d.left or 5
			for i = 1, n do
				local parts, put = spearOf(I, P, 0.95, left)
				local a = (i - (n + 1) / 2) / n * 2.5
				local h
				h = T.stand(d, "spear" .. i, parts, left, function(s, _dt, t)
					if s.to then
						local k = clamp((t - s.at0) / s.over, 0, 1)
						local goal = s.where()
						if k < 1 then
							local p = s.from:Lerp(goal, k)
							put(look(p, goal - s.from))
						else
							put(look(goal + s.off, s.way))
						end
						return
					end
					-- (a fan of them behind you, points up and out, swaying)
					local cf = stance(I)
					local e = out(clamp((t - i * 0.03) / 0.25, 0, 1))
					local p = cf * F(sin(a) * 5.4 * e, 2 + cos(a) * 4.6 * e + sin(t * 2 + i) * 0.2, 2.4)
					s.pos = p.Position
					put(look(p.Position, (cf.RightVector * sin(a) + UP * cos(a) - cf.LookVector * -0.5)))
				end)
				h.spear = i
			end
			X.ring(P, footOf(I), 6)
			X.sparks(P, I.caster() + UP * 3, 6, { n = 12 })
		end,
		spear = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			local h = T.held(d, "spear" .. k)
			local goal = if d.good then up_(I, I.to, 0.7 + (k % 3) * 0.2) else I.ground(I.to) + UP * 1.4
			local from = I.caster() + UP * 4
			if h then
				from = h.pos or from
				h.from, h.to, h.at0, h.over = from, goal, h.t, d.time or 0.14
				h.way = (goal - from).Unit + round(k * 2.4) * 0.35 - UP * 0.2
				h.off = round(k * 2.4) * 0.5 - h.way * 1.4
				local where = if d.good then onFoe(I.to) else nil
				local lift = goal - I.to
				h.where = function()
					return if where then where() + V(0, lift.Y, 0) else goal
				end
			end
			X.bolt(P, from, goal, { w = 0.7, life = 0.2 })
			X.line(P, from, goal, 0.3, 1, 0.22, { grow = true, fold = true, color = P.hot, color1 = P.hue })
			X.later(d.time or 0.14, function()
				tap(I, goal, 2.6)
			end)
			K.sound("impact", I.to, 0.4, 0.9 + k * 0.05)
		end,
		call = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.42
			local parts, put = spearOf(I, P, 2.7, time + 0.6)
			local h
			h = T.stand(d, "ninth", parts, time + 0.5, function(s, _dt, t)
				if s.goal then
					local k = clamp((t - s.at0) / 0.12, 0, 1)
					put(look(s.from:Lerp(s.goal, k), s.goal - s.from))
					return
				end
				local cf = stance(I)
				s.pos = (cf * F(0, 9 + out(min(1, t / time)) * 3, 1)).Position
				put(look(s.pos, cf.LookVector - UP * 0.25))
			end)
			X.dim(P, 0.8, time)
			X.gather(P, function()
				return h.pos or I.caster() + UP * 10
			end, time, { R = 14 })
			for i = 1, 6 do
				X.bolt(P, I.caster() + UP * 24 + round(i) * 6, I.caster() + UP * 11, { w = 0.7, life = 0.2, t0 = i * time / 7 })
			end
			K.sound("cast", I.at, 0.9, 0.6)
		end,
		ninth = function(d, I)
			local P = K.lookOf(I)
			local g, R = I.ground(I.to), I.radius
			local h = T.held(d, "ninth")
			local from = I.caster() + UP * 11
			if h then
				from = h.pos or from
				h.from, h.goal, h.at0 = from, g + UP * 2, h.t
			end
			X.beam(P, from, g + UP * 2, 1.8, { hold = 0.14, wind = 4 })
			X.later(0.1, function()
				X.bolt(P, g + UP * SKY, g, { w = 4, life = 0.46 })
				X.blow(P, g + UP * 2, 6, { R = R * 1.2 })
				-- (it runs from spear to spear)
				local was = g + UP * 3
				for i, at in I.targets do
					if i <= 9 then
						local p = up_(I, at, 0.8)
						X.bolt(P, was, p, { w = 1.7, life = 0.36, t0 = i * 0.03 })
						X.bolt(P, p + UP * 18, p, { w = 1.5, life = 0.3, t0 = i * 0.03 })
						X.blow(P, p, 3, { R = 5, t0 = i * 0.03 })
						was = p
					end
				end
				X.shockwall(P, g, R * 1.5, { h = 3 })
				X.dust(P, g, R * 1.3, { n = 11 })
				K.debrisAt(I, g, 9)
				K.landSound(I, I.to, 1)
			end)
			X.later(0.3, function()
				T.drop(d.n, nil, 0.3)
			end)
		end,
	}

	-- ══ icecrown ═════════════════════════════════════════════════════════════
	ON.icecrown = {
		crown = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5.8
			local n = max(12, K.Q(18))
			local parts, tall = {}, {}
			for i = 1, n do
				-- (every other one a tall point, as on a crown)
				local h = if i % 2 == 0 then 12.5 + (i % 4) else 7.5
				tall[i] = h
				parts[i] = facet(I, V(if i % 2 == 0 then 3.4 else 2.6, h, 2.4), F(FAR), left, if i % 2 == 0 then "spire" else "double", ICE:Lerp(if i % 3 == 0 then WHITE else P.deep, 0.1 + (i % 3) * 0.12))
			end
			local band, put = rim(26, 0.5, P.hot, left, 0)
			local low, putLow = rim(26, 0.36, P.hue, left, 0.05)
			local gems = {}
			for i = 1, floor(n / 2) do
				gems[i] = orb(I, 1.2, left, P.hot)
			end
			join(parts, band)
			join(parts, low)
			join(parts, gems)
			local h
			h = T.stand(d, "crown", parts, left, function(s, dt, t)
				s.r += (s.goal - s.r) * min(1, dt * 14)
				s.shake = max(0, s.shake - dt * 2)
				local e = out(min(1, t / 0.3))
				for i = 1, n do
					local way = round(i / n * 2 * pi)
					local o = if s.shake > 0 then round(i * 4 + t * 70) * 0.18 * s.shake else V(0, 0, 0)
					parts[i].CFrame = stood(g + way * s.r + o - UP * (tall[i] * (1 - e) + 0.5), tall[i], way * -0.16, i)
				end
				put(g + UP * 3.2 * e, s.r - 0.6, t * 0.2)
				putLow(g + UP * 0.2, s.r - 1, -t * 0.2)
				for i, p in gems do
					p.CFrame = F(g + round(i * 2 / n * 2 * pi) * (s.r - 1.6) + UP * 4.6 * e)
				end
			end)
			h.r, h.goal, h.shake = R, R, 0
			X.ring(P, g, R * 1.2)
			X.shockwall(P, g, R * 1.15, { h = 2.4 })
			X.dust(P, g, R, { n = 9 })
			X.air("flake", g + UP * 4, R, K.Q(20), WHITE)
			K.landSound(I, I.at, 0.7)
		end,
		close = function(d, I)
			local P = K.lookOf(I)
			local g = floorOf(I, I.at)
			local h = T.held(d, "crown")
			if h then
				h.goal, h.shake = I.radius, 1
			end
			local was = d.width or I.radius * 1.4
			-- (it ploughs in over the floor from every side)
			for i = 1, K.Q(16) do
				local way = round(i / 16 * 2 * pi)
				X.line(P, g + way * (was + 1) + UP * 0.6, g + way * (I.radius - 1) + UP * 1.4, 1.5, 0.3, 0.32, { grow = true, fold = true, color = P.hot, color1 = P.hue })
			end
			X.ring(P, g, was, { inward = true })
			X.dust(P, g, was, { n = 9, inward = true })
			X.spikes(P, g, I.radius * 0.8, "ice")
			K.debrisAt(I, g, 5)
			K.landSound(I, I.at, 0.6)
		end,
		ring = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "crown")
			if h then
				h.shake = 1.8
			end
			X.gather(P, floorOf(I, I.at) + UP * 3, d.time or 0.22, { R = I.radius * 1.4, dim = 0.6 })
			K.sound("impact", I.at, 0.8, 0.9)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local g, R = floorOf(I, I.at), I.radius
			local r = d.width or R * 0.4
			T.drop(d.n, "crown", 0.1)
			for i = 1, K.Q(18) do
				-- (every point of it flies off outward, end over end, and sticks)
				local way = round(i / 18 * 2 * pi)
				local tall = 5 + (i % 3) * 2.4
				local far = R * (0.75 + (i % 4) * 0.13)
				local p = facet(I, V(1.08, tall, 1.08), stood(g + way * r, tall, way * 0.4), 1.6, "double", ICE:Lerp(WHITE, (i % 3) * 0.3))
				K.tween(p, 0.24 + (i % 3) * 0.05, { CFrame = stood(g + way * far - UP * tall * 0.2, tall, way * (0.8 + (i % 3) * 0.3), i) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.35, { CFrame = stood(g + way * far - UP * tall, tall, way, i) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.95)
				X.line(P, g + way * r + UP * 3, g + way * far + UP * 1, 1.5, 0.2, 0.34, { grow = true, fold = true, color = WHITE, color1 = P.hue })
			end
			X.blow(P, g + UP * 2, 5, { R = R, spikes = "ice" })
			crown(I, g, R * 0.7, 10, K.Q(12))
			for i, at in I.targets do
				if i <= 8 then
					tap(I, up_(I, at, 0.7), 4)
				end
			end
			X.shockwall(P, g, R * 1.3, { h = 3 })
			X.air("flake", g + UP * 5, R * 1.2, K.Q(28), WHITE)
			K.debrisAt(I, g, 8)
			K.landSound(I, I.at, 1)
		end,
	}

	-- ══ gusts ════════════════════════════════════════════════════════════════
	ON.gusts = {
		gale = function(d, I)
			local P = K.lookOf(I)
			local g, R, left = floorOf(I, I.at), I.radius, d.left or 5.5
			-- (it waits, going round and round over them: you see it has them)
			local n = K.Q(20)
			local parts = {}
			for i = 1, n do
				parts[i] = T.bar(FAR, FAR + UP, 0.22 + (i % 3) * 0.12, if i % 3 == 0 then WHITE else P.hue, left, NEON, 0.15)
			end
			local h
			h = T.stand(d, "gale", parts, left, function(s, dt, t)
				s.at = s.at:Lerp(s.goal, min(1, dt * 6))
				local come = out(min(1, t / 0.4))
				for i, p in parts do
					local far = R * (0.3 + (i * 0.37) % 0.75) * come
					local y = UP * (1 + (i * 0.61) % 9)
					local a = i * 2.4 + t * (3.2 - far * 0.06)
					local L = 0.5 + 0.2 * sin(i)
					T.layBar(p, s.at + round(a) * far + y, s.at + round(a + L) * far + y)
				end
			end)
			h.at, h.goal = g, g
			X.air("leaf", g + UP * 3, R, K.Q(14), P.hue)
			X.dust(P, g, R, { n = 7 })
		end,
		gust = function(d, I)
			local P = K.lookOf(I)
			local g, R, time = floorOf(I, I.at), I.radius, d.time or 0.4
			local last = d.k == d.of
			local dir = K.flat(I.dir)
			local side = V(-dir.Z, 0, dir.X)
			local far = if last then R + 20 else R + 13
			local h = T.held(d, "gale")
			if h then
				h.goal = g + dir * (if last then 14 else 9)
			end
			-- (a front of it, bowed like a sail, and long strokes behind: which way it goes is plain from anywhere)
			for i = 1, K.Q(if last then 26 else 18) do
				local x = (i * 0.618) % 1 * 2 - 1
				local y = UP * (0.7 + (i % 6) * 1.9)
				local bow = dir * (1 - x * x) * R * 0.5
				local from = g + side * x * R - dir * R * (0.9 - (i % 3) * 0.16) + y
				X.line(P, from, from + dir * far * 1.3 + bow, 0.25, if last then 2.2 else 1.5, time, { t0 = (i % 4) * 0.022, grow = true, fold = true, bend = side * x * 2.4, color = P.hue, color1 = WHITE, bright = 2.2 })
			end
			for j = 0, 2 do
				-- (three arrowheads of dust and light running along the floor)
				local tip = g + dir * (R * (-0.5 + j * 0.6))
				for q = -1, 1, 2 do
					X.line(P, tip - dir * R * 0.42 + side * q * R * 0.6 + UP * 0.3, tip + dir * R * 0.3 + UP * 0.3, 0.4, 1.3, 0.36, { t0 = 0.05 + j * 0.06, grow = true, fold = true, color = P.hue, color1 = P.hot })
				end
			end
			-- (it tears no stone out of the street: dust runs before it, and leaves)
			for j = 0, 3 do
				X.dust(P, g + dir * R * (j * 0.5 - 0.7), R * 0.7, { n = 5, t0 = j * time * 0.22 })
			end
			X.air("leaf", g + UP * 3, R, K.Q(if last then 24 else 12), P.hue)
			if last then
				X.blow(P, g + dir * R * 0.6 + UP, 4, { R = R })
				K.debrisAt(I, g, 7)
			end
			K.sound("cast", I.at, if last then 1 else 0.8, if last then 0.7 else 1)
		end,
		bump = function(_d, I)
			local P = K.lookOf(I)
			X.blow(P, up_(I, I.at, 0.7), 2, { R = 4.6, quiet = true })
			X.dust(P, I.ground(I.at), 4, { n = 4 })
			K.landSound(I, I.at, 0.4)
		end,
		still = function(d, I)
			T.drop(d.n, "gale", 0.4)
			X.air("leaf", floorOf(I, I.at) + UP * 6, 12, K.Q(14), I.pal.core)
			K.landSound(I, I.at, 0.2)
		end,
	}

	-- ══ spearline ════════════════════════════════════════════════════════════
	ON.spearline = {
		throw = function(d, I)
			local P = K.lookOf(I)
			local time, left = d.time or 0.24, d.left or 6
			local a, b = up_(I, I.at, 1) + UP, I.ground(I.to)
			local parts, put = spearOf(I, P, 2.3, left)
			local h
			h = T.stand(d, "spear", parts, left, function(s, _dt, t)
				if s.home then
					local k = clamp((t - s.at0) / s.over, 0, 1)
					local goal = I.caster() + UP * 1.5
					put(look((b + UP * 4):Lerp(goal, k), goal - b - UP * 4))
					return
				end
				local k = min(1, t / time)
				if k < 1 then
					put(look(a:Lerp(b + UP * 4, k) + UP * sin(k * pi) * 5, b - a))
				else
					-- (it stands on its point, and hums)
					put(look(b + UP * 5.6 + round(t * 40) * 0.06, -UP + round(1) * 0.12))
				end
			end)
			h.b = b
			X.line(P, a, b, 1, 0.4, 0.4, { grow = true, fold = true, bend = UP * 5, color = P.hot, color1 = P.hue })
			X.bolt(P, a, b + UP * 3, { w = 1, life = 0.25 })
		end,
		stand = function(d, I)
			local P = K.lookOf(I)
			local g, r = floorOf(I, I.at), I.radius
			X.bolt(P, g + UP * SKY, g + UP * 6, { w = 2.4, life = 0.36 })
			X.blow(P, g + UP, 3, { R = r * 1.3 })
			X.spikes(P, g, r, "stone")
			X.ring(P, g, r * 1.5)
			for i, at in I.targets do
				if i <= 6 then
					nip(I, at, 1.3)
				end
			end
			K.landSound(I, I.at, 0.7)
		end,
		line = function(d, I)
			local P = K.lookOf(I)
			local a, b = I.caster() + UP * 0.6, I.ground(I.to) + UP * 7
			local time = d.time or 0.3
			-- (never still: two that twist round each other, and one straight through them)
			X.bolt(P, a, b, { w = 1.1, life = time })
			X.bolt(P, a, b, { w = 0.7, life = time, t0 = time * 0.5 })
			X.line(P, a, b, 0.5, 0.5, time + 0.08, { color = P.hue, color1 = P.hot, bright = 2.4 })
			for i, at in I.targets do
				if i <= 7 then
					local p = up_(I, at, 0.8)
					local ab = b - a
					local k = clamp((p - a):Dot(ab) / max(0.1, ab:Dot(ab)), 0, 1)
					X.bolt(P, a + ab * k, p, { w = 0.8, life = 0.2 })
					nip(I, at, 1.1)
				end
			end
			K.landSound(I, I.at, 0.22)
		end,
		back = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "spear")
			local time = d.time or 0.3
			if h then
				h.home, h.at0, h.over = true, h.t, time
			end
			local a, b = I.ground(I.at) + UP * 4, I.ground(I.to) + UP * 3.4
			X.beam(P, a, b, 1.5, { hold = 0.16, wind = 4 })
			X.wave(P, I.ground(I.at), K.flat(b - a), (b - a).Magnitude, 5, { speed = (b - a).Magnitude / time })
			for i = 1, 5 do
				X.bolt(P, a + round(i * 1.3) * 3, b, { w = 0.8, life = 0.24, t0 = i * 0.04 })
			end
			K.sound("cast", I.at, 0.9, 0.9)
		end,
		caught = function(d, I)
			local P = K.lookOf(I)
			local at = I.caster() + UP * 1.5
			X.core(P, at, 5, { soft = true })
			X.ring(P, footOf(I), 8)
			X.sparks(P, at, 7, { n = 14 })
			for i, p in I.targets do
				if i <= 8 then
					X.bolt(P, at, up_(I, p, 0.8), { w = 1.2, life = 0.26 })
					tap(I, up_(I, p, 0.7), 4.5)
				end
			end
			K.landSound(I, I.at, 0.8)
			X.later(0.12, function()
				T.drop(d.n, "spear", 0.25)
			end)
		end,
	}
end
