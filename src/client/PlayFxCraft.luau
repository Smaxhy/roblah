--[[
	PLAYS EVERY HUNTER CAN LEARN, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysCraft does them.
	Installed by client/PlayFxMagic4, with what that one and the others made for all of them (M).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local NEON = Enum.Material.Neon
	local pi, sin, min, max, clamp, rnd = math.pi, math.sin, math.min, math.max, math.clamp, math.random
	local LAY = T.lay
	local round, look, tap, stood, self_, hand = M.round, M.look, M.tap, M.stood, M.self_, M.hand
	local allMended, thing, deep, pop, fly, onFoe, onFriend = M.allMended, M.thing, M.deep, M.pop, M.fly, M.onFoe, M.onFriend

	local function taps(I: any, r: number, most: number)
		for i, at in I.targets do
			if i <= most then
				tap(I, at, r)
			end
		end
	end
	-- pieces that fly off a body all round, and fade
	local function fling(I: any, at: Vector3, r: number, n: number, size: Vector3, gem: string, make: any?)
		for i = 1, n do
			local way = (round(i / n * 2 * pi + rnd() * 0.3) + UP * (0.1 + 0.25 * (i % 3))).Unit
			local from = look(at + way * 1.8 + UP * ((i % 3) - 1), way) * LAY
			local p = if make then make(size, from, 0.7) else T.made(I, size, from, 0.7, gem)
			K.tween(p, 0.3, { CFrame = look(at + way * r, way) * LAY * A(0, i, 0) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.22, { Transparency = 1 }, nil, nil, 0.3)
		end
	end
	M.fling = fling

	-- ══ heels ═════════════════════════════════════════════════════════════════
	ON.heels = {
		blink = function(d, I)
			local P = K.lookOf(I)
			-- (your shape stays a moment, and falls to pieces; a thread of light to where you are)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.45)
			X.petals(P, I.at, 1.5, 7, { rise = 5 })
			for j = -1, 1 do
				X.line(P, I.at + UP * j * 1.2, I.to + UP * j * 0.9, 0.12, 0.8, 0.3, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			local g = I.ground(I.to)
			X.ring(P, g, I.radius)
			M.hoop(P, I.to, I.dir, 3.4, 0.35, 0.04, 0.4)
			taps(I, 2.6, 3)
			K.sound("cast", I.to, 0.5, if d.k == 2 then 1.3 else 1.1)
		end,
		-- (somebody struck, and nobody was there)
		air = function(d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at + V(-I.dir.Z, 0, I.dir.X) * 2.2, I.dir), I.pal.glow, 0.5)
			M.hoop(P, I.at, K.flat(I.to - I.at), 3, 0.35, 0, 0.35)
			for i = 1, 4 do
				fly(I, I.to + round(i * 1.6) * 1.5, I.caster, 0.3 + 0.05 * i, { size = 0.8, bow = round(i * 1.6) * 4 + UP * 3 })
			end
			X.ring(P, I.ground(I.at), 6, { inward = true, life = 0.4 })
			-- (and it stays on their hands until they strike)
			T.stand(d, "edge", { T.made(I, V(0.5, 2.4, 0.3), F(I.at), 3, "fang"), T.made(I, V(0.5, 2.4, 0.3), F(I.at), 3, "fang") }, 3, function(h, _dt, t)
				for i, p in h.parts do
					p.CFrame = M.stance(I) * A(0, t * 5 + i * pi, 0) * F(0, 0.4, -2.3) * A(0, 0, pi / 2)
				end
			end)
		end,
		twice = function(d, I)
			T.drop(d.n, "edge", 0.1)
			for i = 1, d.k or 1 do
				X.later((i - 1) * 0.09, function()
					K.crescent(CFrame.lookAt(I.at, I.at + I.dir) * A(0, 0, if i == 1 then 0.7 else -0.8), 4, I.pal.glow, 0.3, 9, 0.7)
					tap(I, I.at, 2.6 + 0.5 * i)
				end)
			end
			K.landSound(I, I.at, 0.4 + 0.2 * (d.k or 1))
		end,
		-- (wings on their heels: they beat while they run, and every gust they gather goes round them)
		off = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 7
			local parts, gusts = {}, {}
			for i = 1, 6 do
				parts[i] = T.made(I, V(0.55, 1.7 - 0.25 * ((i - 1) % 3), 0.2), F(I.at), left, "petal")
			end
			for i = 1, 5 do
				gusts[i] = T.made(I, V(0.5, 2, 0.35), F(I.at), left, "petal")
				table.insert(parts, gusts[i])
			end
			local h = T.stand(d, "heels", parts, left + 0.2, function(s, dt, t)
				local cf = M.stance(I)
				local at = cf.Position
				s.fast += ((at - (s.was or at)).Magnitude / max(dt, 1e-3) - s.fast) * min(1, dt * 6)
				s.was = at
				local beat = sin(t * (7 + min(24, s.fast)))
				for i = 1, 6 do
					local side = if i <= 3 then -1 else 1
					local j = (i - 1) % 3
					s.parts[i].CFrame = cf * F(side * 0.75, -2.5, 0.35) * A(0, side * 0.5, 0) * A(0, 0, -side * (0.55 + 0.4 * j + beat * 0.28)) * F(0, 0.9, 0.1 * j)
				end
				for i, p in gusts do
					local a = t * 6 + i / 5 * 2 * pi
					p.CFrame = if i <= s.k then look(at + round(a) * 2.7 + UP * (sin(a * 2) * 0.5 - 0.4), round(a + pi / 2)) * LAY else F(0, -90, 0)
				end
			end)
			h.k, h.fast = 0, 0
			X.ring(P, I.ground(I.at), I.radius)
			X.dust(P, I.ground(I.at), 3, { n = 5 })
			taps(I, 2.4, 3)
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		wind = function(d, I)
			local h = T.held(d, "heels")
			local P = K.lookOf(I)
			if h then
				h.k = d.k or 1
			end
			X.ring(P, I.ground(I.at), 2.5 + 0.6 * (d.k or 1), { life = 0.35, inward = true })
			for i = 1, 3 do
				local way = round(i * 2.1 + (d.k or 1))
				X.line(P, I.at - I.dir * 6 + way * 2, I.at + way, 0.1, 0.6, 0.35, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
		end,
		gust = function(d, I)
			local h = T.held(d, "heels")
			local P = K.lookOf(I)
			local k = d.k or 1
			if h then
				h.k = 0
			end
			K.crescent(CFrame.lookAt(I.at, I.at + I.dir) * A(0, 0, 0.5), 3 + 0.8 * k, I.pal.glow, 0.35, 9, 0.8)
			local side = V(-I.dir.Z, 0, I.dir.X)
			for i = 1, 2 + k do
				local x = (i / (3 + k) * 2 - 1) * (1.5 + 0.5 * k)
				X.line(P, I.at - I.dir * 2 + side * x + UP * (i % 2), I.at + I.dir * (5 + 2 * k) + side * x * 1.6 + UP * (i % 2), 0.2, 1.1, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			for i, at in I.targets do
				if i == 1 and k >= 3 then
					T.small(I, at)
				elseif i <= 3 then
					tap(I, at, 2.4 + 0.3 * k)
				end
			end
			X.dust(P, I.ground(I.at), 2 + k, { n = 3 + k })
			K.landSound(I, I.at, 0.35 + 0.12 * k)
		end,
		burst = function(d, I)
			local P = K.lookOf(I)
			local w = (d.width or 4) * 0.8
			local side = V(-I.dir.Z, 0, I.dir.X)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.35)
			for j = -1, 1 do
				X.line(P, I.at + side * j * w + UP * 0.2, I.to + side * j * w * 0.4 + UP * 0.2, 0.2, 1.5, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			M.hoop(P, I.to, I.dir, 3.6, 0.35, 0, 0.4)
			taps(I, 2.8, 3)
			X.dust(P, I.ground(I.at), 3, { n = 4 })
			K.sound("cast", I.to, 0.55, 1.35)
		end,
	}
	BODY.heels = { blink = self_(2, 0.5), off = self_(2.2, 0.5), burst = hand(0.4) }

	-- ══ poise ═════════════════════════════════════════════════════════════════
	-- scales over a body, row over row, like those of a fish. put(cf, open, turned)
	local function scales(I: any, life: number): ({ BasePart }, (CFrame, number, number) -> ())
		local parts, list = {}, {}
		for row = 0, 3 do
			local n = if row == 3 then 4 elseif X.low then 4 else 6
			for i = 1, n do
				local p = deep(I, V(1.7, 2.1, 0.3), F(I.at), life, "petal", 0.25 + 0.15 * row)
				table.insert(parts, p)
				table.insert(list, { p, (i + 0.5 * (row % 2)) / n * 2 * pi, row })
			end
		end
		return parts, function(cf: CFrame, open: number, turned: number)
			for _, x in list do
				local row = x[3]
				local r = (2.05 - (if row == 3 then 0.7 else 0)) * (1 + open)
				x[1].CFrame = cf * A(0, x[2] + turned, 0) * F(0, -2 + row * 1.35 + open, -r) * A(0.24 + (if row == 3 then 0.55 else 0) + open * 0.7, 0, pi)
			end
		end
	end
	-- a stone of the floor: rock, whatever their element
	local ROCK = Color3.fromRGB(122, 112, 100) -- art: stone
	local function rock(I: any, size: Vector3, cf: CFrame, life: number): BasePart
		local c = X.floorColor and X.floorColor(I.at)
		return T.solid({ Name = "Rock", Gem = "boulder", Size = size, CFrame = cf, Color = if typeof(c) == "Color3" then c:Lerp(ROCK, 0.6) else ROCK, Material = Enum.Material.Slate }, life)
	end
	local LAYER = 6
	local function seatOf(cf: CFrame, k: number, i: number): CFrame
		local a = (i + 0.5 * (k % 2)) / LAYER * 2 * pi
		return cf * A(0, a, 0) * F(0, -2.5 + (k - 1) * 1.05, -(2.15 - 0.09 * k)) * A(0.1, i * 1.3, i * 0.9)
	end
	local poise = ON.poise
	-- (mana over the skin)
	poise.skin = function(d, I)
		local P = K.lookOf(I)
		local left = d.left or 8
		local parts, put = scales(I, left)
		local h = T.stand(d, "skin", parts, left + 0.2, function(s, dt, t)
			s.jolt = max(0, s.jolt - dt * 4)
			local shut = pop(t, 0.35)
			put(M.stance(I), (1 - min(1, shut)) * 1.6 + s.jolt * 0.16 + sin(t * 3) * 0.015, (1 - min(1, shut)) * 2 + t * 0.12)
		end)
		h.jolt = 0
		X.ring(P, I.ground(I.at), 6, { inward = true, life = 0.35 })
		K.sound("cast", I.at, 0.5, 0.9)
	end
	poise.held = function(d, I)
		local h = T.held(d, "skin")
		local P = K.lookOf(I)
		if h then
			h.jolt = 1
		end
		local way = K.flat(I.to - I.at)
		M.hoop(P, I.at + way * 2.2, way, 2 + 0.3 * (d.k or 1), 0.35, 0, 0.35)
		X.sparks(P, I.at + way * 2.2, 3, { n = 5, dir = way })
		-- (what it took glows between the scales)
		X.ring(P, I.ground(I.at), 3 + 0.8 * (d.k or 1), { life = 0.4 })
	end
	poise.shed = function(d, I)
		local P = K.lookOf(I)
		local k = d.k or 1
		local g = I.ground(I.at)
		if d.form == "calm" then
			local h = T.held(d, "stones")
			local n = 0
			for j, s in h and h.stones or {} do
				for i, p in s.parts do
					n += 1
					local a = (i + 0.5 * (j % 2)) / LAYER * 2 * pi
					local way = round(a)
					s.free = true
					K.tween(p, 0.34, { CFrame = F(g + way * I.radius + UP * (1.2 + (i % 3))) * A(i * 3, i, j) }, Enum.EasingStyle.Quad)
					K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.34)
				end
			end
			X.dust(P, g, I.radius * 0.7, { n = 8 })
			X.wave(P, g + I.dir * 2, I.dir, I.radius, 3, { h = 2.4, n = 5 })
		else
			T.drop(d.n, "skin", 0.08)
			fling(I, I.at, I.radius * 0.95, K.Q(10 + 2 * k), V(1.2, 2.6, 0.3), "petal")
		end
		X.ring(P, g, I.radius)
		for i, at in I.targets do
			if i == 1 and k >= 2 then
				T.small(I, at)
			elseif i <= 4 then
				tap(I, at, 2.6)
			end
		end
		K.landSound(I, I.at, 0.45 + 0.1 * k)
	end
	-- (the dare: a crown of fangs over them, longer the less Health they have)
	poise.dare = function(d, I)
		local P = K.lookOf(I)
		local left = d.left or 5.5
		local g = I.ground(I.at)
		local parts = {}
		for i = 1, 7 do
			parts[i] = deep(I, V(0.55, 1.6, 0.55), F(I.at), left, "fang", 0.4)
		end
		local h = T.stand(d, "crown", parts, left + 0.2, function(s, dt, t)
			s.show += (s.k - s.show) * min(1, dt * 5)
			local cf = M.stance(I)
			for i, p in s.parts do
				local a = i / 7 * 2 * pi + t * 0.7
				local long = (1.2 + 2.2 * s.show) * min(1, t / 0.2) * (if i % 2 == 0 then 0.75 else 1)
				p.Size = V(0.55 + 0.3 * s.show, long, 0.55 + 0.3 * s.show)
				p.CFrame = stood(cf.Position + UP * 3.6 + round(a) * (1.15 + 0.25 * s.show), long, round(a) * 0.35, 0)
			end
		end)
		h.k, h.show = d.k or 0, 0
		X.ring(P, g, I.radius)
		-- (each of them is called: from under its feet to theirs)
		for i, at in I.targets do
			if i <= 6 then
				X.line(P, I.ground(at) + UP * 0.4, g + UP * 0.4, 0.9, 0.15, 0.6, { grow = true, fold = true, color = P.hue, color1 = P.hot })
				tap(I, at, 2)
			end
		end
		K.landSound(I, I.at, 0.5)
	end
	poise.heat = function(d, I)
		local h = T.held(d, "crown")
		if h then
			h.k = d.k or 0
		end
		if (d.k or 0) > 0.5 then
			X.petals(K.lookOf(I), I.at, 2, 2, { rise = 5, life = 0.7 })
		end
	end
	poise.answer = function(d, I)
		local P = K.lookOf(I)
		local way = K.flat(I.to - I.at)
		local k = d.k or 1
		M.hoop(P, I.at + way * 2.2, way, 2.4, 0.3, 0, 0.35)
		for j = 1, k do
			X.line(P, I.at + way * 2, I.to + UP * (j - 1.5) * 0.7, 0.9, 0.3, 0.28, { t0 = 0.03 * j, grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		X.later(0.08, function()
			tap(I, I.to, 2.2 + 0.4 * k)
		end)
	end
	poise.roar = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local k = d.k or 1
		T.drop(d.n, "crown", 0.1)
		for j = 0, k do
			X.ring(P, g + UP * j * 0.4, I.radius * (0.55 + 0.45 * j / max(1, k)), { t0 = 0.07 * j })
		end
		for i = 1, K.Q(6 + k) do
			local way = round(i / (6 + k) * 2 * pi)
			X.wave(P, g + way * 2.5, way, I.radius * 0.85, 2.4, { speed = 70, h = 1.6 + 0.6 * k, n = 5 })
		end
		for i, at in I.targets do
			if i == 1 then
				T.small(I, at)
			elseif i <= 5 then
				tap(I, at, 2.6)
			end
		end
		K.landSound(I, I.at, 0.5 + 0.12 * k)
	end
	-- (stone grows up them, ring over ring)
	local function layer(d: any, I: any, k: number)
		local h = T.held(d, "stones")
		if not h or h.stones[k] and not h.stones[k].free then
			return
		end
		local parts = {}
		for i = 1, LAYER do
			parts[i] = rock(I, V(1.7, 1.3, 1.1) * (1.08 - 0.05 * k), F(I.at - UP * 5), max(1, h.over - h.t))
			table.insert(h.parts, parts[i])
		end
		h.stones[k] = { parts = parts, t0 = h.t }
		X.dust(K.lookOf(I), I.ground(I.at), 3, { n = 3 })
	end
	poise.stand = function(d, I)
		local left = d.left or 10
		local h = T.stand(d, "stones", {}, left + 0.4, function(s, _dt, t)
			local cf = M.stance(I)
			for k, x in s.stones do
				if not x.free then
					local up = clamp((t - x.t0) / 0.28, 0, 1)
					for i, p in x.parts do
						local seat = seatOf(cf, k, i)
						p.CFrame = seat - UP * (1 - up) ^ 2 * (1.5 + k)
					end
				end
			end
		end)
		h.stones, h.over = {}, left
		layer(d, I, 1)
		X.ring(K.lookOf(I), I.ground(I.at), 4)
		K.landSound(I, I.at, 0.4)
	end
	poise.layer = function(d, I)
		layer(d, I, d.k or 1)
		X.ring(K.lookOf(I), I.ground(I.at), 3.2, { inward = true, life = 0.3 })
		K.landSound(I, I.at, 0.25)
	end
	poise.crack = function(d, I)
		local h = T.held(d, "stones")
		local P = K.lookOf(I)
		local way = K.flat(I.to - I.at)
		local x = h and h.stones[(d.k or 0) + 1]
		if x and not x.free then
			x.free = true
			for i, p in x.parts do
				local a = round(i / LAYER * 2 * pi)
				K.tween(p, 0.4, { CFrame = F(I.ground(I.at) + a * 4.5 + UP * 0.4) * A(i, i * 2, i) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				K.tween(p, 0.25, { Transparency = 1 }, nil, nil, 0.4)
			end
			h.stones[(d.k or 0) + 1] = nil
		end
		X.sparks(P, I.at + way * 2.2, 4, { n = 6, dir = way })
		X.dust(P, I.at + way * 2, 2.5, { n = 4 })
		K.landSound(I, I.at, 0.4)
	end
	BODY.poise.skin, BODY.poise.dare, BODY.poise.stand = self_(2.4, 0.5), self_(3, 0.9), self_(1.6, 0.4)
	BODY.poise.shed, BODY.poise.roar = self_(3.2, 0.8), self_(3.4, 1)

	-- ══ dome: a bubble to give away ═══════════════════════════════════════════
	-- three hoops of light that turn through each other: put(at, r, t)
	local function bubble(I: any, life: number, w: number): ({ BasePart }, (Vector3, number, number) -> ())
		local P = K.lookOf(I)
		local parts, puts = {}, {}
		local n = if X.low then 7 else 11
		for i = 1, 3 do
			local p, put = M.wheel(n, w, if i == 2 then P.hot else P.hue, life, 0.12)
			for _, x in p do
				table.insert(parts, x)
			end
			puts[i] = put
		end
		-- (and a gleam on it, up on one side)
		local gleam = T.made(I, V(0.7, 1.8, 0.2), F(I.at), life, "petal")
		table.insert(parts, gleam)
		return parts, function(at: Vector3, r: number, t: number)
			for i, put in puts do
				put(F(at) * A(t * (0.4 + 0.2 * i) + i, i * pi / 3 + t * 0.5, 0), r)
			end
			gleam.CFrame = F(at) * A(0.6, 0.7, 0) * F(0, r * 0.98, 0) * A(pi / 2, 0, 0.5)
		end
	end
	local dome = ON.dome
	local function give(d: any, I: any, where: () -> Vector3, r: number, left: number)
		local parts, put = bubble(I, left + 0.4, if d.ev == "shut" then 0.5 else 0.34)
		local h = T.stand(d, "bubble" .. tostring(d.k or 1), parts, left + 0.4, function(s, dt, t)
			s.jolt = max(0, s.jolt - dt * 3)
			put(where() + UP * 0.2, r * max(0.05, pop(t - 0.18, 0.35)) * (1 + 0.1 * s.jolt * sin(t * 50)) + sin(t * 2.6) * 0.1, t)
		end)
		h.jolt = 0
		-- (thrown to them, small, and there it grows)
		if (I.at - I.to).Magnitude > 3 then
			fly(I, I.at + UP, where, 0.2, { size = 1.4, gem = "double", bow = UP * 2 })
		end
		X.later(0.2, function()
			X.ring(K.lookOf(I), I.ground(where()), r + 1)
		end)
	end
	dome.round = function(d, I)
		give(d, I, if (I.at - I.to).Magnitude < 3 then I.caster else onFriend(I.to), I.radius, d.left or 6)
		K.sound("cast", I.to, 0.5, 1.2)
	end
	dome.shut = function(d, I)
		local P = K.lookOf(I)
		give(d, I, onFoe(I.to), I.radius, d.left or 2.6)
		-- (it closes over the foe from below)
		for i = 1, K.Q(6) do
			local way = round(i / 6 * 2 * pi)
			local g = I.ground(I.to)
			X.line(P, g + way * (I.radius + 1.5), g + way * 0.6 + UP * I.radius * 2, 0.3, 0.7, 0.4, { t0 = 0.18, grow = true, fold = true, color = P.hue, color1 = P.hot, bend = way * I.radius })
		end
		K.sound("cast", I.to, 0.6, 0.8)
	end
	dome.dent = function(d, I)
		local h = T.held(d, "bubble" .. tostring(d.k or 1))
		if h then
			h.jolt = 1
		end
		X.sparks(K.lookOf(I), I.at + UP, 3.4, { n = 5 })
		M.hoop(K.lookOf(I), I.at + UP * 0.4, I.dir, 4.4, 0.3, 0, 0.4)
	end
	dome.pop = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		T.drop(d.n, "bubble" .. tostring(d.k or 1), 0.06)
		fling(I, I.at + UP * 0.5, I.radius * 0.95, K.Q(10), V(0.8, 1.7, 0.6), "double")
		X.ring(P, g, I.radius)
		X.petals(P, I.at + UP * 2, 3, 7, { rise = 4 })
		for i, at in I.targets do
			if i == 1 then
				T.small(I, at)
			elseif i <= 4 then
				tap(I, at, 2.6)
			end
		end
		K.landSound(I, I.at, 0.6)
	end
	BODY.dome.round, BODY.dome.shut, BODY.dome.pop = hand(0.4), hand(0.7), hand(0.3)

	-- ══ pace ══════════════════════════════════════════════════════════════════
	-- a mallet: a round head with a band of light at each end, on a long handle. Its foot is at the hand's
	-- end; put(cf, k): cf at the middle of the head, the handle runs back from it
	local WOOD = Color3.fromRGB(96, 66, 44) -- art: wood
	local function mallet(I: any, life: number, s: number): ({ BasePart }, (CFrame, number) -> ())
		local P = K.lookOf(I)
		local CYL = Enum.PartType.Cylinder
		local list: { any } = {}
		local function add(p: BasePart, cf: CFrame)
			table.insert(list, { p, cf })
		end
		-- (a cylinder lies along X: the head stands on its end, the handle runs off along Z)
		local stand = A(0, 0, pi / 2)
		add(T.solid({ Name = "Head", Shape = CYL, Size = V(7, 4.6, 4.6) * s, CFrame = F(I.at), Color = P.deep:Lerp(P.hue, 0.18), Material = Enum.Material.Metal }, life), stand)
		add(T.solid({ Name = "Handle", Shape = CYL, Size = V(17, 0.95, 0.95) * s, CFrame = F(I.at), Color = WOOD, Material = Enum.Material.Wood }, life), F(0, 0, 9.5 * s) * A(0, pi / 2, 0))
		for i = -1, 1, 2 do
			local n = 9
			for j = 1, n do
				local a, b = round(j / n * 2 * pi), round((j + 0.9) / n * 2 * pi)
				local mid = (a + b) / 2 * 2.42 * s + UP * i * 2.7 * s
				local p = T.bar(mid, mid + (b - a), 0.6 * s, P.hue, life, NEON, 0.05)
				T.layBar(p, a * 2.42 * s + UP * i * 2.7 * s, b * 2.42 * s + UP * i * 2.7 * s)
				add(p, p.CFrame)
			end
		end
		return thing(list)
	end
	local pace = ON.pace
	pace.anvil = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local left, gap = d.left or 6, d.time or 0.9
		local parts, put = mallet(I, left, 1.35)
		-- (the anvil: four horns of light that lean out from under the foe, and a ring)
		local horns = {}
		for i = 1, 4 do
			local p = deep(I, V(3.4, 8, 2.4), F(g - UP * 9), left, "fang", 0.35)
			table.insert(parts, p)
			horns[i] = p
			K.tween(p, 0.35, { CFrame = look(g + round(i * pi / 2 + 0.78) * 7 + UP * 1.1, round(i * pi / 2 + 0.78) + UP * 0.22) * LAY }, Enum.EasingStyle.Back)
		end
		local back = -K.flat(I.dir)
		local base = CFrame.lookAt(V(), -back)
		local h = T.stand(d, "forge", parts, left, function(s, dt, t)
			s.size += ((if s.lift then 1.55 else 1) - s.size) * min(1, dt * 4)
			-- (up after each beat, and down on the next: it falls as the ring shuts)
			local k: number
			if s.lift then
				local u = clamp((t - s.lift) / s.over, 0, 1)
				k = if s.done then 0 else sin(min(1, u * 1.35) * pi * 0.5) * (1 - clamp((u - 0.86) / 0.14, 0, 1) ^ 2)
			else
				local u = ((t - 0.5) / gap) % 1
				k = if t < 0.5 then min(1, t / 0.3) else sin(min(1, u * 1.7) * pi * 0.5) * (1 - clamp((u - 0.8) / 0.2, 0, 1) ^ 2)
			end
			s.k = k
			-- (it turns about its handle's end, far behind and a little over the floor)
			local reach = 19 * 1.35 * s.size
			local pivot = g + back * reach + UP * 5
			put(F(pivot) * base * A(k * 1.15, 0, 0) * F(0, 0, -reach) * F(0, 4.6 * s.size * (1 - k), 0), min(1, t / 0.25) * s.size)
		end)
		h.size = 1
		for j = 1, d.k or 3 do
			-- (it shuts exactly as that blow falls)
			X.later(0.5 + gap * (j - 1), function()
				X.ring(P, g, I.radius, { inward = true, life = gap })
			end)
		end
		X.ring(P, g, I.radius)
		X.dust(P, g, 9, { n = 8 })
		K.pillar(g, 4, 34, I.pal.core, 0.6)
		K.landSound(I, I.at, 0.7)
	end
	pace.stroke = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local well = d.of == 2
		X.ring(P, g, I.radius * (if well then 1 else 0.6))
		-- (sparks off the anvil: a fountain when it was on the beat)
		for i = 1, K.Q(if well then 12 else 5) do
			local way = round(i * 2.4)
			local far = (if well then 12 else 6) + 3 * (i % 3)
			X.line(P, g + UP * 2, g + way * far + UP * 0.5, 0.5, 0.12, 0.45, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * (5 + 2 * (i % 4)) })
		end
		if well then
			K.pillar(g, 2.6, 26, I.pal.glow, 0.4)
			X.blow(P, g + UP * 2, 5)
		end
		taps(I, if well then 3 else 2, 4)
		K.landSound(I, I.at, if well then 1 else 0.5)
	end
	pace.lift = function(d, I)
		local h = T.held(d, "forge")
		if h then
			h.lift, h.over = h.t, d.time or 1
		end
		X.ring(K.lookOf(I), I.ground(I.at), I.radius, { inward = true, life = d.time or 1 })
	end
	pace.master = function(d, I)
		local h = T.held(d, "forge")
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		if h then
			h.done = true
		end
		for i = 1, K.Q(14) do
			local way = round(i * 2.4)
			local far = I.radius * (0.5 + 0.5 * ((i * 0.618) % 1))
			X.line(P, g + UP * 3, g + way * far + UP * 0.5, 1, 0.2, 0.7, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * (9 + 3 * (i % 4)) })
		end
		M.loose(I, g, I.radius * 0.4, K.Q(9))
		M.loose(I, g, I.radius * 0.75, K.Q(9))
		K.pillar(g, 6, 58, I.pal.glow, 0.9)
		T.land(I, I.at, I.radius, 1.1 + 0.25 * (d.k or 0))
	end
	-- (the long walk: something grows wherever they set their foot)
	pace.set = function(d, I)
		local P = K.lookOf(I)
		X.ring(P, I.ground(I.at), 7)
		X.petals(P, I.at, 2, 6, { rise = 4 })
		taps(I, 2.2, 2)
		allMended(I, 0.4)
		K.sound("cast", I.at, 0.4, 1)
	end
	pace.step = function(d, I)
		local P = K.lookOf(I)
		local k = d.k or 1
		local g = I.ground(I.at) + V(-I.dir.Z, 0, I.dir.X) * (if k % 2 == 0 then 1 else -1)
		local parts, put = M.flower(I, g, 0.7 + 0.12 * k, 0.75 + 0.09 * k, 3.2, 5)
		T.stand(d, "bloom" .. tostring((d.at and math.floor((I.at.X + I.at.Z) * 10) or k) % 100), parts, 3, function(_s, _dt, t)
			put(min(1, pop(t - 0.08, 0.35)), min(1, t / 0.15) * (if t > 2.6 then max(0.05, 1 - (t - 2.6) / 0.4) else 1), t * 0.4)
		end)
		X.ring(P, g, 2 + 0.2 * k, { life = 0.4 })
		allMended(I, 0.2 + 0.05 * k)
		taps(I, 1.8, 2)
	end
	pace.lose = function(_d, I)
		X.dust(K.lookOf(I), I.ground(I.at), 2.5, { n = 4 })
	end
	pace.rest = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		local k = d.k or 1
		M.burst(I, g, 3 + 0.35 * k, 2.6 + 0.35 * k, K.Q(8))
		X.ring(P, g, I.radius)
		X.petals(P, g + UP * 2, 4, 5 + k, { rise = 6 })
		taps(I, 2.6, 3)
		allMended(I, 0.7)
		K.landSound(I, I.at, 0.3 + 0.04 * k)
	end
	BODY.pace.anvil, BODY.pace.lift, BODY.pace.rest, BODY.pace.set = hand(1.4), hand(1.8), self_(1.6, 0.6), self_(1.8, 0.4)
	BEAT["pace.anvil"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.wait(I, HOW.feet(I, I.at), R, 1.5)
		end
	end
	BEAT["pace.master"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { sky = true })
	end
end
