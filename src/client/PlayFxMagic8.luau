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
					s.next = math.max(s.next + 0.07, 0)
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
			local n = K.Q(18)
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
				if s.still and not s.gone then
					return -- (drawn: it hangs there, and nothing of it is laid again till it falls)
				end
				s.still = e >= 0.999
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
				X.later(i * 0.035, function() -- (one after another round it, not all in one frame)
					X.blow(P, at + UP, if #corners > 5 and i % 2 == 0 then 2 else 3, { R = 6 })
				end)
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
	-- a sheet of paper as big as a house, r wide and a third longer: strips of it side by side, that bow together, with
	-- one corner rolling up; neat lines of script on both its faces, a seal at its foot, and a lamp's light on it.
	-- put(cf, bow, curl): it lies in cf's floor, its head along cf's look; bow: how much higher its sides are than its
	-- middle; curl 0..1: how far the corner has rolled up
	local PAPER = Color3.fromRGB(252, 226, 176) -- art: a sheet of good paper
	local SHADED = Color3.fromRGB(206, 168, 112) -- art: the same where it turns away from the light
	local LAMP = Color3.fromRGB(255, 222, 164) -- art: the warm light a page is read by
	local function pageOf(P: any, r: number, life: number): ({ BasePart }, (CFrame, number, number) -> ())
		local w, L = r * 0.8, r * 1.08
		local n = math.ceil(2 * w / 1.52)
		local wide = 2 * w / n
		local cuts = if P.low then 1 else 2 -- (so many pieces from head to foot: it waves)
		local ink = P.deep:Lerp(P.hue, 0.3)
		local parts, strips, rolls, lines, lamps = {}, {}, {}, {}, {}
		local function strip(across: number, c: Color3): BasePart
			local p = T.solid({ Name = "Paper", Size = V(across, 0.22, 1), CFrame = F(FAR), Color = c, Material = Enum.Material.Marble }, life)
			table.insert(parts, p)
			return p
		end
		-- (the corner that rolls up: cut off along a slant, from so far up its side to so far along its foot)
		local cx, cz = w * 0.66, L * 0.46
		for i = 1, n do
			local x = -w + (i - 0.5) * wide
			local foot = L - cz * max(0, (x - (w - cx)) / cx)
			for j = 1, cuts do
				table.insert(strips, { strip(min(1.58, wide * 1.06), PAPER:Lerp(SHADED, (i % 2) * 0.06)), x, -L + (L + foot) * (j - 1) / cuts, -L + (L + foot) * j / cuts })
			end
		end
		local slant = sqrt(cx * cx + cz * cz)
		local along, over = V(-cx, 0, cz) / slant, V(cz, 0, cx) / slant -- (the way the fold runs, and from it to the corner)
		local deep = cx * cz / slant
		local bands = max(4, math.ceil(deep / (if P.low then 1.3 else 0.85)))
		for j = 1, bands do
			local q = (j - 0.5) / bands
			local a, b = V(w, 0, L - cz * (1 - q)), V(w - cx * (1 - q), 0, L)
			local p = strip(min(1.58, deep / bands * 1.12), PAPER:Lerp(SHADED, 0.2 + 0.5 * (j % 2) * 0.3 + 0.3 * q))
			p.Size = V(p.Size.X, p.Size.Y, (b - a).Magnitude + 0.3)
			rolls[j] = { p, (a + b) / 2 - over * (q * deep) }
		end
		-- (a lamp over it, and one under it while it comes down: it is warm and bright by night too)
		for i = 1, if P.low then 1 else 2 do
			lamps[i] = K.part({ Name = "Lamp", Size = V(0.2, 0.2, 0.2), CFrame = F(FAR), Transparency = 1 }, life)
			K.light(lamps[i], LAMP, min(60, r * 2.4), 0.6)
			table.insert(parts, lamps[i])
		end
		-- (what is written on it: straight from one margin to the other, line under line, words with a space between)
		local function word(x1: number, z1: number, x2: number, z2: number, thick: number, c: Color3, inked: boolean?)
			local p = T.bar(FAR, FAR + UP, thick, c, life, if inked then Enum.Material.Concrete else NEON, 0)
			table.insert(parts, p)
			table.insert(lines, { p, x1, z1, x2, z2 })
		end
		-- (a thin gilt edge of light, so that it stands out on a pale floor too)
		for j = 1, cuts do
			for side = -1, 1, 2 do
				local long = (2 * L - (if side > 0 then cz else 0)) / cuts
				word(side * w, -L + (j - 1) * long, side * w, -L + j * long, 0.2, P.hot)
			end
		end
		for j = 1, 2 * cuts do
			word(-w + (j - 1) * w / cuts, -L, -w + j * w / cuts, -L, 0.2, P.hot)
		end
		for j = 1, cuts do
			word(-w + (j - 1) * (2 * w - cx) / cuts, L, -w + j * (2 * w - cx) / cuts, L, 0.2, P.hot)
		end
		word(-w * 0.42, -L * 0.84, -w * 0.03, -L * 0.84, 0.39, P.accent)
		word(w * 0.03, -L * 0.84, w * 0.42, -L * 0.84, 0.39, P.accent)
		local words = if P.low then 2 else 3
		for i = 1, 7 do
			local z = L * (-0.74 + i * 0.14)
			local a, b = -w * 0.82, w * (if i == 7 then 0.1 elseif i > 5 then 0.6 else 0.82)
			local was = a
			for j = 1, words do
				local to = if j == words then b else a + (b - a) * (j / words + ((i * 5 + j * 3) % 4 - 1.5) * 0.045)
				word(was, z, to - (if j == words then 0 else w * 0.05), z, 0.37, ink, true)
				was = to + w * 0.02
			end
		end
		for i = 1, 8 do
			local e = floor((i - 1) / 4) * pi / 4 + (i - 1) % 4 * pi / 2
			local q = w * 0.24
			word(-w * 0.42 + cos(e) * q, L * 0.64 + sin(e) * q, -w * 0.42 + cos(e + pi / 2) * q, L * 0.64 + sin(e + pi / 2) * q, 0.36, P.accent)
		end
		return parts, function(cf: CFrame, bow: number, curl: number)
			local function high(x: number, z: number): number
				return bow * ((x / w) ^ 2 + 0.3 * sin(z / L * 2.6 + 0.8))
			end
			-- (where the paper itself is there: straight from one end of a strip to the other. The script lies on that)
			local function on(x: number, z: number): Vector3
				local long = (2 * L - cz * max(0, (x - (w - cx)) / cx)) / cuts
				local j = clamp(floor((z + L) / long), 0, cuts - 1)
				local a, b = -L + j * long, -L + (j + 1) * long
				return V(x, high(x, a) + (high(x, b) - high(x, a)) * (z - a) / long + 0.05, z)
			end
			for _, q in strips do
				local p, x, z0, z1 = q[1], q[2], q[3], q[4]
				local y0, y1 = high(x, z0), high(x, z1)
				p.Size = V(p.Size.X, p.Size.Y, sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2) + 0.12)
				p.CFrame = cf * F(x, (y0 + y1) / 2, (z0 + z1) / 2) * A(-math.atan2(y1 - y0, z1 - z0), 0, 0) * A(0, 0, math.atan(2 * bow * x / (w * w)))
			end
			-- (each band of the corner leans further over than the one before it: together they are a roll)
			local base = high(w - cx / 2, L - cz / 2)
			local u, y = 0, 0
			local each = deep / bands
			for j, q in rolls do
				local e = curl * (0.7 + 5.4 * (j - 1) / (bands - 1))
				local way = over * cos(e) + UP * sin(e)
				local mid = V(u, y, 0) + V(cos(e), sin(e), 0) * each / 2
				u, y = u + cos(e) * each, y + sin(e) * each
				q[1].CFrame = cf * CFrame.fromMatrix(q[2] + over * mid.X + UP * (base + 0.1 + mid.Y), way, along:Cross(way), along)
			end
			for i, p in lamps do
				p.CFrame = cf * F(0, if i == 1 then r * 0.55 else -r * 0.5, 0)
			end
			for _, q in lines do
				T.layBar(q[1], cf * on(q[2], q[3]), cf * on(q[4], q[5]))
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
					put(hinge * A(-pi * e * e, 0, 0) * F(0, 0, L), r * 0.3 * sin(e * pi), 0.55 + 0.45 * e)
					return
				end
				-- (side to side, slower the lower: it tips the way it slides)
				local sway = (1 - k) * sin(t * 4.2)
				local y = 25 * (1 - k ^ 1.5) + 0.35
				local cf = look(s.at + UP * y + V(-dir.Z, 0, dir.X) * sway * 6, dir)
				-- (the air under it lifts its sides, and the corner flaps; on the floor it lies flat, the corner still up)
				put(cf * A(0.22 * (1 - k) * cos(t * 3), 0.1 * sway, sway * 0.55), r * 0.17 * (1 - k ^ 3) * (1 + 0.3 * sin(t * 5)), 0.72 + 0.2 * sin(t * 3.4) * (1.15 - k))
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
		local m, n = 7, 13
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
				local L = R * (0.58 + 0.16 * sin(roll * 4 + i * 1.9) + (i * 7 % 5) * 0.09)
				local p = parts[m + i]
				p.Size = V(0.8 + L * 0.5, L, 0.8)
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
	-- two of them, one at each shoulder: ribs of iron with leather folded between them, that close up like a
	-- concertina and fill again, a board with a handle behind, and in front a nozzle with the fire in its mouth
	local LEATHER = Color3.fromRGB(140, 74, 42) -- art: old leather
	local BOARD = Color3.fromRGB(150, 98, 54) -- art: a board of oak
	local IRON = Color3.fromRGB(66, 66, 76) -- art: a smith's iron
	local SOOT = Color3.fromRGB(44, 36, 36) -- art: smoke of a fire
	local MOUTH = V(2.7, 2.1, -3) -- (where each nozzle ends, from where you stand)
	local function bellowsOf(P: any, life: number, low: boolean): ({ BasePart }, (CFrame, number, number) -> ())
		local parts, seat = {}, {}
		local RIBS = if low then 5 else 7
		-- a round of it: at u of its length (0 the nozzle's end, 1 the back), so broad, so thick
		local function add(name: string, broad: number, color: Color3, mat: any, o: any)
			table.insert(parts, T.solid({ Name = name, Shape = Enum.PartType.Cylinder, Size = V(o.thick, broad, broad), CFrame = F(FAR), Color = color, Material = mat }, life))
			table.insert(seat, o)
		end
		for i = 1, RIBS do
			local u = (i - 1) / (RIBS - 1)
			add("Rib", 1.7 + 1.7 * u, IRON:Lerp(P.deep, 0.25), Enum.Material.Metal, { u = u, thick = 0.2 })
			if i < RIBS then
				local v = u + 0.5 / (RIBS - 1)
				add("Fold", 1.35 + 1.7 * v, LEATHER:Lerp(BLACK, (i % 2) * 0.16), Enum.Material.Concrete, { u = v, thick = 0.5, fold = true })
			end
		end
		add("Back", 3, BOARD, Enum.Material.Wood, { u = 1, z = 0.22, thick = 0.26 })
		add("Boss", 1, IRON, Enum.Material.Metal, { u = 1, z = 0.45, thick = 0.3 })
		add("Collar", 1.3, BOARD:Lerp(BLACK, 0.35), Enum.Material.Wood, { u = 0, z = -0.35, thick = 0.5 })
		add("Nozzle", 0.86, IRON, Enum.Material.Metal, { u = 0, z = -1.15, thick = 1.2 })
		add("Nozzle", 0.6, IRON:Lerp(BLACK, 0.2), Enum.Material.Metal, { u = 0, z = -2.1, thick = 0.9 })
		add("Lip", 0.8, P.hue:Lerp(IRON, 0.35), Enum.Material.Metal, { u = 0, z = -2.5, thick = 0.24 })
		local grip = T.solid({ Name = "Handle", Size = V(0.3, 0.3, 1), CFrame = F(FAR), Color = BOARD:Lerp(BLACK, 0.4), Material = Enum.Material.Wood }, life)
		local glow = T.solid({ Name = "Glow", Shape = Enum.PartType.Ball, Size = V(0.5, 0.5, 0.5), CFrame = F(FAR), Color = P.hot, Material = NEON }, life)
		table.insert(parts, grip)
		table.insert(parts, glow)
		-- (cf: the collar, looking along the nozzle. full: 1 wide open, 0 flat. hot: how it glows in the mouth)
		return parts, function(cf: CFrame, full: number, hot: number)
			local long = 1.5 + 2.9 * full
			for i, q in seat do
				local p = parts[i]
				if q.fold then
					p.Size = V(long / (RIBS - 1) * 0.98, p.Size.Y, p.Size.Z)
				end
				p.CFrame = cf * F(0, 0, q.u * long + (q.z or 0)) * A(0, pi / 2, 0)
			end
			T.layBar(grip, (cf * F(0, -1.3, long + 0.75)).Position, (cf * F(0, 1.3, long + 0.75)).Position)
			local w = 0.4 + hot * 0.7
			glow.Size = V(w, w, w)
			glow.CFrame = cf * F(0, 0, -2.6)
		end
	end
	ON.bellows = {
		stand = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5.5
			local parts, both = {}, {}
			for j = -1, 1, 2 do
				local got, put = bellowsOf(P, left, P.low)
				join(parts, got)
				table.insert(both, { put = put, j = j })
			end
			local h
			h = T.stand(d, "bellows", parts, left, function(s, dt, t)
				local come = out(min(1, t / 0.35))
				-- (full it is wide open; as it blows it claps shut, and slowly fills again)
				s.full = min(1, s.full + dt * 2.6)
				s.show += (s.full - s.show) * min(1, dt * 16)
				local cf = stance(I)
				for _, q in both do
					-- (their backs stand wide, so that you see between them)
					q.put(cf * F(q.j * MOUTH.X, MOUTH.Y - (1 - come) * 6, MOUTH.Z) * A(-0.05, q.j * 0.26, 0) * F(0, 0, 2.6), s.show, 1 - s.show)
				end
			end)
			h.full, h.show = 0, 0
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
			local cf = stance(I)
			-- what burns: a hot heart at the mouth, orange a third of the way out, dark red where it ends
			local heart = if last then P.hot:Lerp(WHITE, 0.5) else P.hue:Lerp(P.hot, 0.35 + hot * 0.5)
			local body = P.hue:Lerp(P.deep, 0.18 * (1 - hot))
			local tail = P.deep:Lerp(P.hue, 0.22)
			for s = -1, 1, 2 do
				local from = (cf * F(s * MOUTH.X, MOUTH.Y, MOUTH.Z)).Position
				local goal = g + dir * L + side * s * w * 0.42 + UP * 1.4
				local way = (goal - from).Unit
				-- (the jet out of the nozzle: short, hot, narrow)
				for i = 1, 3 do
					X.line(P, from, from + way * L * (0.09 + i * 0.03) + side * (i - 2) * 0.7 + UP * (i % 2) * 0.5, 0.45, 0.9, time + 0.1, { t0 = (i - 1) * 0.03, grow = true, fold = true, bend = UP * (i - 2) * 0.3, color = heart, color1 = P.hue, bright = 2.4 })
				end
				-- (then it comes apart into tongues: each broad where it burns and out to a hair, licking upward, and
				-- between them you see through)
				local n = K.Q(11 + k)
				for i = 1, n do
					local u = (i - 0.5) / n
					local x = (i * 0.618) % 1 * 2 - 1
					local far = L * (0.03 + u * 0.84)
					local fan = 0.3 + w * 0.5 * u
					local a = from + way * far + side * x * fan + UP * ((i * 0.37) % 1 - 0.5) * (0.8 + 3.6 * u)
					local long = (3.6 + 5 * u) * (0.8 + hot * 0.5) * (0.8 + (i * 0.29) % 0.5)
					local b = a + way * long + side * x * long * 0.22 + UP * long * (0.05 + (i * 0.43) % 0.3)
					local c = if u < 0.3 then heart:Lerp(body, u / 0.3) else body:Lerp(tail, (u - 0.3) / 0.7)
					X.line(P, a, b, 1.1 + 1.9 * u + hot * 0.7, 0.02, 0.32 + 0.18 * u, { t0 = time * u * 0.75, grow = true, move = way * (2 + 3 * u), bend = (UP * 0.8 + side * x * 0.6) * -(0.5 + long * 0.15), color = c, color1 = c:Lerp(P.deep, 0.65), bright = if u < 0.3 then 2 else 1.3 })
				end
				-- (leaves of fire roll over in it: they have a body)
				for i = 1, K.Q(3 + k) do
					local u = i / (3 + k)
					local x = (i * 0.618 + s * 0.2) % 1 * 2 - 1
					local tall = 3 + hot * 2.4 + (i % 3) * 0.8
					local lean = (dir + side * x * 0.3) * 1.5
					local p = M.leaf(I, V(tall * 0.36, tall, 0.9), stood(from + dir * 0.5 - UP * tall * 0.4, tall * 0.4, lean, i), time + 0.4)
					K.tween(p, time * (0.6 + u * 0.4), { CFrame = stood(from + way * L * (0.25 + u * 0.6) + side * x * w * 0.4 * u - UP * tall * 0.4, tall, lean, i) }, Enum.EasingStyle.Quad, nil, (i % 4) * 0.03)
					K.tween(p, 0.2, { Size = V(0.2, tall * 0.7, 0.2) }, nil, nil, time + 0.02)
				end
			end
			-- (where it went the floor goes on burning: small tongues that stand up and go)
			for i = 1, K.Q(5 + k) do
				local u = i / (5 + k)
				local at = g + dir * L * (0.2 + 0.8 * u) + side * ((i * 0.618) % 1 * 2 - 1) * w * 0.7 * u
				local tall = 2.4 + hot * 2.6 + (i % 3) * 0.8
				local p = M.leaf(I, V(tall * 0.38, tall, 0.9), stood(at - UP * tall, tall, dir * 0.35, i), 0.95)
				K.tween(p, 0.14, { CFrame = stood(at, tall, dir * 0.5, i) }, Enum.EasingStyle.Quad, nil, 0.05 + time * u)
				K.tween(p, 0.3, { Size = V(0.2, 0.3, 0.2) }, nil, nil, 0.52 + time * u)
			end
			-- (dark smoke rolls off the end of it, over the flames and behind them)
			local smoke = puffs(I, K.Q(4), 4.5, SOOT, 0.9 + hot * 0.5, { thick = 0.42, tint = 0.04, wide = 3 + hot * 2, flat = 2.4, rate = 7 })
			for i, p in smoke do
				local u = i / #smoke
				local x = (i * 0.618) % 1 * 2 - 1
				p.CFrame = F(g + dir * L * (0.45 + 0.45 * u) + side * x * w * 0.6 + UP * 4)
				K.tween(p, 0.9, { CFrame = F(g + dir * L * (0.6 + 0.5 * u) + side * x * w * 0.8 + UP * (8 + hot * 3)) })
			end
			X.embers(P, g + dir * L * 0.6, w, 1.4)
			if last then
				X.blow(P, g + dir * L * 0.85 + UP, 4, { R = w * 1.1 })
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
			-- (then its light comes up at one end of the skyline, runs along behind the roofs to the other end, and on
			-- round to your back, where it will come from: a comet, a long way off)
			local side = V(-dir.Z, 0, dir.X)
			local far = 150
			local gone = left * 0.16
			local run = left - gone
			local function seen(t: number): Vector3
				local u = clamp(t / run, 0, 1)
				local a = if u < 0.62 then -1.25 + 2.5 * u / 0.62 else 1.25 + (pi - 1.25) * (u - 0.62) / 0.38
				return g + (dir * cos(a) + side * sin(a)) * far + UP * (15 + 13 * sin(min(1, u / 0.62) * pi))
			end
			local star, halo = orb(I, 7, left + 0.4), orb(I, 3.4, left + 0.4, P.hot)
			T.stand(d, "star", { star, halo }, left + 0.3, function(_s, _dt, t)
				local at = if t < gone then FAR else seen(t - gone)
				local beat = 1 + 0.16 * sin(t * 30)
				star.CFrame, halo.CFrame = F(at), F(at)
				star.Size = V(7, 7, 7) * beat
			end)
			for i = 1, 3 do
				X.tail(P, function(t)
					return seen(t) + UP * (i - 2) * 1.5
				end, run, { w = ({ 1.6, 4.4, 1.6 })[i], lag = ({ 0.2, 0.42, 0.28 })[i], t0 = gone, color = P.hot, color1 = P.hue, bright = 3 })
			end
			X.ring(P, g, 5)
			-- (where it will come through: two lines on the floor that turn with you. They close up and brighten as it
			-- comes nearer, and arrowheads light one after another the way it will go)
			local w = (d.width or 4) * 1.6
			local lane = {}
			for i = 1, 22 do
				lane[i] = T.bar(FAR, FAR + UP, if i > 12 then 0.38 else 0.3, P.hue, left + 0.4, NEON, 0.4)
			end
			local h
			h = T.stand(d, "lane", lane, left + 0.3, function(s, dt, t)
				local way = K.flat(stance(I).LookVector)
				local at = footOf(I) + UP * 0.16
				local across = V(-way.Z, 0, way.X)
				local k = clamp(t / left, 0, 1)
				local glow = P.hue:Lerp(P.hot, k * k)
				for i = 1, 12 do
					local row = floor((i - 1) / 2)
					local a = at + across * w * (if i % 2 == 0 then 1 else -1) + way * (row * 17 - 30)
					local p = lane[i]
					local thick = 0.22 + 0.17 * k
					p.Size, p.Color, p.Transparency = V(thick, thick, 1), glow, 0.5 * (1 - k)
					T.layBar(p, a, a + way * (3 + 14 * k))
				end
				for i = 1, 10 do
					local row = floor((i - 1) / 2)
					-- (lit in turn: the light runs through them, quicker and quicker, and what it has lit stays warmer)
					local beat = max(0, 1 - ((t * (1.2 + 1.6 * k) - row * 0.16) % 1) * 2.4)
					local lit = clamp(k * 6 - row, 0, 1)
					local p = lane[12 + i]
					local tip = at + way * (row * 16 - 18)
					local arm = (3.4 + 1.6 * k) * max(0.05, lit)
					p.Color, p.Transparency = P.hue:Lerp(P.hot, max(beat, k * k)), 0.55 * (1 - max(beat, k))
					T.layBar(p, tip, tip - way * arm + across * (if i % 2 == 0 then arm * 0.8 else arm * -0.8))
				end
				-- (the wind goes in towards that way, from both sides, and takes the dust along: more of it all the time)
				s.next -= dt * (0.5 + 1.5 * k)
				while s.next <= 0 do
					s.next += if P.low then 0.09 else 0.035
					local j = if rnd() < 0.5 then 1 else -1
					local a = at + way * (rnd() * 84 - 26) + across * j * (w + 9 + rnd() * 10) + UP * (0.5 + rnd() * rnd() * 6)
					local b = at + way * ((a - at):Dot(way) + 9 + 5 * k) + across * j * w * 0.3 * rnd() + UP * (0.4 + rnd() * 1.4)
					X.line(P, a, b, 0.08, 0.3 + 0.4 * k, 0.4, { grow = true, fold = true, bend = across * j * -2.4 - way * 1.6, color = P.hue, color1 = P.hot, bright = 1.4 + k, tr = 0.35 * (1 - k) })
				end
				s.puff -= dt
				if s.puff <= 0 then
					s.puff += 0.24
					local where = at + way * (rnd() * 70 - 20)
					X.dust(P, where, 6 + w * 0.6, { inward = true, n = 5, life = 0.6, alpha = 0.3 + 0.25 * k })
					X.air("mote", where, w * 0.9, K.Q(3 + floor(6 * k)), P.hot)
				end
			end)
			h.next, h.puff = 0.25, 0.3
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
				-- (up, and nobody closing it: the ice stands still, and only its light goes round)
				local still = e >= 0.999 and s.shake <= 0 and math.abs(s.goal - s.r) < 0.01
				local stood_ = still and s.still
				s.still = still
				for i = 1, if stood_ then 0 else n do
					local way = round(i / n * 2 * pi)
					local o = if s.shake > 0 then round(i * 4 + t * 70) * 0.18 * s.shake else V(0, 0, 0)
					parts[i].CFrame = stood(g + way * s.r + o - UP * (tall[i] * (1 - e) + 0.5), tall[i], way * -0.16, i)
				end
				put(g + UP * 3.2 * e, s.r - 0.6, t * 0.2)
				putLow(g + UP * 0.2, s.r - 1, -t * 0.2)
				if not stood_ then
					for i, p in gems do
						p.CFrame = F(g + round(i * 2 / n * 2 * pi) * (s.r - 1.6) + UP * 4.6 * e)
					end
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
