--[[
	PLAYS OF WHAT GROWS, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysBloom does them. Installed
	by client/PlayFxMagic4, with what that one and the others made for all of them (M).

	What each is, in one picture: a bed of flowers; a road of them; snow, a flood, a meadow; a bud as tall as a
	house; three trees with light between them; everything drawn in, then a gale of petals; a light where you
	stood; a cup over the field that tips over. An ultimate's edge, front and what it leaves are client/UltFx's
	(HOW); what is drawn here is the one thing only this move has.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE = Color3.new(1, 1, 1)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd, floor = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random, math.floor
	local round, out, look, stood, nip, tap, self_ = M.round, M.out, M.look, M.stood, M.nip, M.tap, M.self_
	local mended, allMended, onFriend, fly, rim, span, deep = M.mended, M.allMended, M.onFriend, M.fly, M.rim, M.span, M.deep
	local STEM = Color3.fromRGB(74, 138, 70) -- art: a stalk is green under any light
	local BARK = Color3.fromRGB(104, 74, 50) -- art: wood
	local LEAVES = { Color3.fromRGB(86, 160, 74), Color3.fromRGB(112, 186, 88), Color3.fromRGB(70, 138, 72) } -- art: a tree's crown

	-- ══ what these share ══════════════════════════════════════════════════════
	-- one thing made of several pieces: { part, where it sits }. pose(cf, k): set down there, k times its size
	local function thing(list: { any }): ({ BasePart }, (CFrame, number) -> ())
		local parts, sizes = {}, {}
		for i, x in list do
			parts[i], sizes[i] = x[1], x[1].Size
		end
		return parts, function(cf: CFrame, k: number)
			local g = max(0.02, k)
			for i, x in list do
				local seat: CFrame = x[2]
				parts[i].Size = sizes[i] * g
				parts[i].CFrame = cf * (seat - seat.Position + seat.Position * g)
			end
		end
	end
	M.thing = thing
	-- how a thing comes up: quickly, a little too far, and back
	local function pop(t: number, over: number): number
		local k = clamp(t / over, 0, 1)
		return 1 + 2.4 * (k - 1) ^ 3 + 1.4 * (k - 1) ^ 2
	end
	M.pop = pop
	-- where one petal of a flower stands: `lean` 0.1 shut, 1.25 wide open
	local function petal(mid: Vector3, a: number, r: number, lean: number, long: number): CFrame
		local way = round(a)
		local foot = mid + way * r
		return CFrame.lookAt(foot, foot - way) * A(lean, 0, 0) * F(0, long / 2, 0)
	end
	M.petal = petal
	-- a flower on its stalk. put(open 0 to 1, how much of it is up yet 0 to 1, how far it has turned)
	local function flower(I: any, foot: Vector3, high: number, size: number, life: number, n: number?): ({ BasePart }, (number, number, number) -> ())
		local many = n or 5
		local parts = { T.bar(foot, foot + UP * high, 0.2 * size, STEM, life, Enum.Material.SmoothPlastic) }
		for _ = 1, many do
			table.insert(parts, T.made(I, V(0.95 * size, 2 * size, 0.4 * size), F(foot), life, "petal"))
		end
		local heart = T.solid({ Name = "Heart", Shape = Enum.PartType.Ball, Size = V(0.7, 0.7, 0.7) * size, CFrame = F(foot), Color = I.pal.glow, Material = NEON, Pal = I.pal }, life)
		table.insert(parts, heart)
		return parts, function(open: number, up: number, turn_: number)
			local top = foot + UP * high * max(0.05, up)
			T.layBar(parts[1], foot, top)
			local g = max(0.05, up)
			for i = 1, many do
				local p = parts[1 + i]
				p.Size = V(0.95 * size, 2 * size, 0.4 * size) * g
				p.CFrame = petal(top, i / many * 2 * pi + turn_, 0.16 * size, 0.12 + 1.1 * open, 2 * size * g)
			end
			heart.CFrame = F(top + UP * 0.25 * size)
			heart.Size = V(0.7, 0.7, 0.7) * size * g
		end
	end
	M.flower = flower
	-- a ring of petals thrown up out of the floor, that opens like a flower and goes
	local function burst(I: any, g: Vector3, r: number, tall: number, n: number)
		for i = 1, n do
			local a = i / n * 2 * pi + rnd() * 0.2
			local w = tall * 0.46
			local p = T.made(I, V(w, tall, tall * 0.18), petal(g - UP * tall * 0.8, a, r * 0.12, 0.1, tall), 0.8, "petal")
			K.tween(p, 0.2, { CFrame = petal(g, a, r * 0.22, 0.45, tall) }, Enum.EasingStyle.Back)
			K.tween(p, 0.42, { CFrame = petal(g, a, r * 0.42, 1.25, tall), Transparency = 1 }, Enum.EasingStyle.Quad, nil, 0.24)
		end
	end
	M.burst = burst

	-- ══ bed ═══════════════════════════════════════════════════════════════════
	ON.bed = {
		sow = function(d, I)
			local left = d.left or 9
			local g = I.ground(I.at)
			local parts, puts = {}, {}
			for i = 1, if X.low then 4 else 6 do
				local way = round(i * 2.4 + 0.6)
				local list, put = flower(I, g + way * I.radius * (if i == 1 then 0.12 else 0.42 + 0.3 * (i % 2)), 1.5 + (i % 3) * 0.7, 0.95 + (i % 2) * 0.3, left)
				puts[i] = put
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local edge, putEdge = rim(K.Q(14), 0.15, I.pal.core, left, 0.35)
			putEdge(g + V(0, 0.07, 0), I.radius)
			for _, p in edge do
				table.insert(parts, p)
			end
			local h = T.stand(d, "bed", parts, left + 0.2, function(s, dt, t)
				s.wide = max(0, (s.wide or 0) - dt * 1.4)
				if t > 1.2 and s.wide <= 0 and t - (s.last or 0) < 0.12 then
					return -- (they only sway: ten times a second is enough)
				end
				s.last = t
				for i, put in puts do
					put(0.32 + 0.1 * sin(t * 2 + i) + 0.68 * s.wide, pop(t - i * 0.04, 0.4), t * 0.25 + i)
				end
			end)
			h.wide = 1
			h.at = g
		end,
		bloom = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local first = (d.k or 1) == 1
			-- (the bed that stands there opens wide)
			burst(I, g, I.radius, if first then 4.6 else 3.8, K.Q(if first then 9 else 7))
			X.ring(P, g, I.radius)
			X.petals(P, g + UP * 1.4, I.radius * 0.8, if first then 9 else 6, { rise = 5 })
			for i, at in I.targets do
				if i <= 3 then
					if first and i == 1 then
						T.small(I, at)
					else
						tap(I, at, 2.4)
					end
				end
			end
			allMended(I, if first then 0.8 else 0.5)
			K.landSound(I, I.at, if first then 0.5 else 0.3)
		end,
	}
	BODY.bed = {
		bloom = function(_d, I, P, B)
			B.wall(P, I.at, clamp(I.radius, 4, 14), 0.7)
		end,
	}

	-- ══ grove ═════════════════════════════════════════════════════════════════
	ON.grove = {
		grow = function(d, I)
			local P = K.lookOf(I)
			local left, w = d.left or 6, d.width or 5
			local a, b = I.ground(I.at), I.ground(I.to)
			local dir = I.dir
			local side = V(-dir.Z, 0, dir.X)
			local len = (b - a).Magnitude
			K.ghost(look(I.at, dir), I.pal.core, 0.45)
			X.line(P, I.at + V(0, 0.6, 0), I.to + V(0, 0.6, 0), 0.3, 1.7, 0.45, { grow = true, fold = true, color = I.pal.core, color1 = WHITE, bend = UP * 2.5 })
			-- (leaves and flowers on both sides, out of the floor one after another; the edges glow)
			local parts, plants = {}, {}
			local n = clamp(floor(len / 4), 3, if X.low then 5 else 9)
			for i = 0, n do
				for s = -1, 1, 2 do
					local foot = a + dir * len * (i + (if s > 0 then 0.35 else 0)) / (n + 0.4) + side * s * w * (0.95 + 0.12 * (i % 2))
					local tall = 2.1 + (i * 0.7) % 1.1
					for j = -1, 1 do
						local p = T.made(I, V(0.9, tall * (if j == 0 then 1.2 else 0.85), 0.4), F(foot - UP * 4), left, "petal")
						table.insert(parts, p)
						table.insert(plants, { p, foot, dir * j * 0.75 + side * s * 0.5, tall * (if j == 0 then 1.2 else 0.85), i / n * (d.time or 0.35) })
					end
				end
			end
			for s = -1, 1, 2 do
				for i = 0, 3 do
					table.insert(parts, T.bar(a + side * s * w + dir * len * i / 4 + V(0, 0.07, 0), a + side * s * w + dir * len * (i + 0.86) / 4 + V(0, 0.07, 0), 0.2, I.pal.core, left, NEON, 0.35))
				end
			end
			local h = T.stand(d, "road", parts, left + 0.2, function(_s, _dt, t)
				if t > 1.4 and floor(t * 12) % 2 == 0 then
					return
				end
				for i, x in plants do
					local up = pop(t - x[5], 0.3)
					if t < x[5] then
						up = 0.02
					end
					x[1].Size = V(0.9, x[4], 0.4) * max(0.02, up)
					x[1].CFrame = stood(x[2], x[4] * up, x[3] + side * sin(t * 2.2 + i) * 0.08)
				end
			end)
			h.a, h.b, h.dir, h.w = a, b, dir, w
			X.petals(P, I.to, 3, 6, { rise = 4 })
			K.sound("cast", I.at, 0.5, 1)
		end,
		step = function(_d, I)
			local g = I.ground(I.at)
			burst(I, g, 2.4, 1.7, K.Q(5))
			mended(I, I.at, 0.35)
			K.sound("cast", I.at, 0.16, 1.5)
		end,
		bloom = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "road", 0.35)
			local a, b = I.ground(I.at), I.ground(I.to)
			local len = (b - a).Magnitude
			local n = clamp(floor(len / 6), 3, 7)
			for i = 0, n do
				local at = a:Lerp(b, i / n)
				X.later(i * 0.045, function()
					burst(I, at, 5.5, 4.4, K.Q(6))
					if i % 2 == 0 then
						X.ring(P, at, d.width or 7)
					end
				end)
			end
			X.petals(P, a:Lerp(b, 0.5) + UP * 2, len * 0.4, 14, { rise = 7 })
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 3)
				end
			end
			allMended(I, 1)
			K.landSound(I, I.to, 0.7)
		end,
		wilt = function(d, I)
			T.drop(d.n, "road", 0.7)
			X.petals(K.lookOf(I), I.ground(I.at):Lerp(I.ground(I.to), 0.5) + UP, 12, 8, { rise = 3 })
		end,
	}

	-- ══ season ════════════════════════════════════════════════════════════════
	-- (over a wide field: n places of it, near and far)
	local function over(at: Vector3, r: number, n: number, i: number): Vector3
		return at + round(i * 2.4) * r * (0.22 + 0.7 * math.sqrt((i - 0.5) / n))
	end
	M.over = over
	ON.season = {
		winter = function(d, I)
			local J = M.as(d, "frost")
			local P = K.lookOf(J)
			local g = I.ground(I.at)
			local left = d.left or 1.8
			-- (it snows on all of it, and stones of ice stand up where they are held)
			for i = 1, 4 do
				X.air("flake", over(g, I.radius, 4, i) + UP * 9, I.radius * 0.5, K.Q(26), J.pal.glow)
			end
			local parts = {}
			for i, at in I.targets do
				if i <= 8 then
					local foot = I.ground(at)
					for j = 1, 4 do
						local way = round(j * pi / 2 + i)
						local tall = 3.4 + (j % 2) * 1.6
						local p = T.made(J, V(1.5, tall, 1.5), stood(foot + way * 1.9 - UP * tall, tall, way * 0.35), left, "icicle")
						K.tween(p, 0.22, { CFrame = stood(foot + way * 1.9, tall, way * 0.35) }, Enum.EasingStyle.Back, nil, j * 0.03)
						table.insert(parts, p)
					end
				end
			end
			for i = 1, K.Q(10) do
				local foot = over(g, I.radius, 10, i)
				local tall = 3 + (i % 3) * 1.8
				local p = T.made(J, V(tall * 0.34, tall, tall * 0.34), stood(foot - UP * tall, tall, round(i) * 0.3), left, if i % 2 == 0 then "icicle" else "cluster")
				K.tween(p, 0.3, { CFrame = stood(foot, tall, round(i) * 0.3) }, Enum.EasingStyle.Back, nil, 0.05 + i * 0.02)
				table.insert(parts, p)
			end
			T.stand(d, "ice", parts, left + 0.1)
			X.ring(P, g, I.radius)
			K.landSound(J, I.at, 0.6)
		end,
		thaw = function(d, I)
			local J = M.as(d, "water")
			local P = K.lookOf(J)
			local g = I.ground(I.at)
			-- (all the ice goes at once; water runs out from under it to the very edge)
			local h = T.held(d, "ice")
			if h then
				for i, p in h.parts do
					if i <= 14 then
						X.sparks(P, p.Position, 2.4, { n = 4 })
					end
				end
			end
			T.drop(d.n, "ice", 0.15)
			local n = K.Q(16)
			local parts = {}
			for i = 1, n do
				table.insert(parts, T.made(J, V(3.4, 4.4, 1.6), F(g - UP * 6), 1.2, "fang"))
			end
			T.stand(d, "water", parts, 1.25, function(s, _dt, t)
				local k = out(min(1, t / 0.95))
				for i, p in s.parts do
					local way = round(i / n * 2 * pi + 0.1)
					local tall = 4.4 * sin(min(1, t / 1.1) * pi) + 0.1
					p.Size = V(max(1.4, I.radius * k * 2 * pi / n * 0.7), max(0.2, tall), 1.6)
					p.CFrame = CFrame.lookAt(g + way * (3 + I.radius * 0.95 * k), g + way * 999) * A(-0.5, 0, 0) * F(0, tall * 0.35, 0)
				end
			end)
			X.ring(P, g, I.radius)
			X.ring(P, g, I.radius * 0.6, { t0 = 0.12 })
			for i = 1, 3 do
				X.air("drop", over(g, I.radius, 3, i), I.radius * 0.4, K.Q(18), J.pal.glow)
			end
			for i, at in I.targets do
				if i <= 3 then
					tap(J, at, 3)
				end
			end
			allMended(I, 0.5)
			K.landSound(J, I.at, 0.6)
		end,
		spring = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left = d.left or 3.6
			-- (the whole field stands in flower, from the middle out)
			local parts, puts = {}, {}
			local n = if X.low then 6 else 13
			for i = 1, n do
				local size = 2.1 + (i % 4) * 0.7
				local list, put = flower(I, I.ground(over(g, I.radius * 0.95, n, i)), size * 1.9, size, left)
				puts[i] = put
				for _, p in list do
					table.insert(parts, p)
				end
			end
			T.stand(d, "meadow", parts, left + 0.1, function(s, _dt, t)
				if t > 1.6 and t - (s.last or 0) < 0.1 then
					return
				end
				s.last = t
				for i, put in puts do
					local mine = t - 0.05 * i
					put(clamp((mine - 0.25) / 0.4, 0, 1) * (0.9 + 0.1 * sin(t * 2 + i)), if mine > 0 then pop(mine, 0.45) else 0.02, i + t * 0.15)
				end
			end)
			X.petals(P, g + UP * 3, I.radius * 0.7, 20, { rise = 12, life = 2 })
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(P, at)
					mended(I, at, 1)
				end
			end
			T.land(I, I.at, I.radius, 1.2)
		end,
		petal = function(_d, I)
			local P = K.lookOf(I)
			for i = 1, 3 do
				X.petals(P, I.ground(I.at) + round(rnd() * 6) * I.radius * (0.2 + 0.5 * rnd()) + UP * 3, 9, 6, { rise = 7, life = 1.6 })
			end
			allMended(I, 0.35)
		end,
	}
	BEAT["season.winter"] = function(I, d, R, _W, left)
		local J = M.as(d, "frost")
		J.ultR = I.ultR
		HOW.due(J, 0, R)
		HOW.stand(J, HOW.feet(J, I.at), R, left, { self = true })
	end
	BEAT["season.thaw"] = function(I, d, R)
		local J = M.as(d, "water")
		HOW.again(J, HOW.feet(J, I.at), R)
	end

	-- ══ bud ═══════════════════════════════════════════════════════════════════
	-- where the leaves of the great bud are: { how many, how far out, how long, how wide, how much sooner it opens }
	local COATS = { { 7, 0.2, 25, 11, 0 }, { 5, 0.1, 21, 9, 0.18 } }
	ON.bud = {
		grow = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left = d.left or 5.5
			local parts, leaves = {}, {}
			for c, coat in COATS do
				for i = 1, coat[1] do
					local p = deep(I, V(coat[4], coat[3], coat[4] * 0.3), F(g - UP * 40), left + 1.6, "petal", if c == 1 then 0.15 else 0.5)
					table.insert(parts, p)
					table.insert(leaves, { p, i / coat[1] * 2 * pi + c * 0.4, coat })
				end
			end
			local heart = T.solid({ Name = "Heart", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = F(g + UP * 7), Color = I.pal.glow, Material = NEON, Pal = I.pal }, left + 1.6)
			table.insert(parts, heart)
			K.light(heart, I.pal.glow, 40, 2.4)
			-- (its roots: from its foot to each of those it holds, and some that hold nobody)
			local roots = {}
			local ends = {}
			for i, at in I.targets do
				if i <= 9 then
					table.insert(ends, I.ground(at))
				end
			end
			for i = #ends + 1, if X.low then 4 else 7 do
				ends[i] = over(g, I.radius * 0.9, 7, i)
			end
			for i, to in ends do
				local side = round(i * 2.1) * (to - g).Magnitude * 0.16
				local was = g
				for j = 1, 4 do
					local k = j / 4
					local p1 = g:Lerp(to, k) + side * sin(k * pi) + UP * (0.5 + sin(k * pi * 2) * 0.35)
					local p = T.solid({ Name = "Root", Gem = "fang", Size = V(1.6 - k * 0.9, 1, 1.3 - k * 0.7), CFrame = F(was), Color = BARK:Lerp(STEM, 0.4), Material = Enum.Material.Wood }, left + 1.2)
					table.insert(parts, p)
					table.insert(roots, { p, was, p1, j, 1.7 - k * 0.9 })
					was = p1
				end
			end
			local h = T.stand(d, "bud", parts, left + 1.6, function(s, dt, t)
				s.show += (s.fill - s.show) * min(1, dt * 6)
				s.beat = max(0, s.beat - dt * 3)
				if s.open then
					s.opened = min(1, s.opened + dt / 0.55)
				end
				local up = pop(t, 0.7)
				local swell = 0.7 + 0.42 * s.show + 0.05 * s.beat + 0.02 * sin(t * 4)
				for _, x in leaves do
					local coat = x[3]
					local wide = out(clamp(s.opened * 1.25 - coat[5], 0, 1))
					local long = coat[3] * swell * max(0.05, up) * (1 + wide * 0.35)
					x[1].Size = V(coat[4] * swell * up + 0.1, long, coat[4] * 0.3 * up + 0.1)
					-- (shut its points meet; the fuller, the more it stands ajar)
					x[1].CFrame = petal(g + UP * 1.5 * up, x[2] + t * 0.06, coat[4] * coat[2] * 2 * swell + wide * 3, -0.13 + 0.2 * s.show + 1.42 * wide, long)
				end
				local r = (4 + 5 * s.show + s.beat) * up * (1 + s.opened)
				heart.Size = V(r, r, r)
				heart.CFrame = F(g + UP * (6 + r * 0.5))
				for _, x in roots do
					local k = clamp((t - (x[4] - 1) * 0.08) / 0.12, 0.02, 1)
					span(x[1], x[2], (x[2] :: Vector3):Lerp(x[3], k), x[5], x[5] * 0.8)
				end
			end)
			h.fill, h.show, h.beat, h.opened, h.g = 0.1, 0.1, 0, 0, g
			X.dust(P, g, 14, { n = 10 })
			K.landSound(I, I.at, 0.8)
		end,
		feed = function(d, I)
			local h = T.held(d, "bud")
			local to = if h then h.g + UP * 8 else I.to
			if h then
				h.fill = d.k or h.fill
			end
			fly(I, I.at + UP * 1.5, function()
				return to
			end, 0.4, { size = 1.6, gem = "petal", bow = V(0, 7, 0), done = function()
				if h then
					h.beat = 1
				end
			end })
		end,
		sip = function(d, I)
			local h = T.held(d, "bud")
			if h then
				h.fill = max(h.fill, d.k or 0)
				h.beat = max(h.beat, 0.5)
				for i, at in I.targets do
					if i <= 3 then
						X.line(K.lookOf(I), I.ground(at) + UP * 0.6, h.g + UP * 1, 0.3, 1.1, 0.4, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bend = UP })
					end
				end
			end
		end,
		open = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local h = T.held(d, "bud")
			if h then
				h.open = true
				h.fill = 1
				h.untilT = os.clock() + 2.6
				for _, p in h.parts do
					K.tween(p, 0.7, { Transparency = 1 }, nil, nil, 1.7)
				end
			end
			K.pillar(g, 9, 60, I.pal.glow, 0.9)
			X.petals(P, g + UP * 12, I.radius * 0.6, 26, { rise = 14, life = 2.4 })
			for i = 1, 3 do
				X.later(i * 0.35, function()
					X.petals(P, over(g, I.radius, 3, i) + UP * 9, I.radius * 0.3, 8, { rise = 4, life = 2 })
				end)
			end
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(P, at)
					mended(I, at, 1)
				end
			end
			T.land(I, I.at, I.radius, 1 + (d.k or 0.5) * 0.4)
		end,
	}
	BEAT["bud.grow"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), R, left)
	end

	-- ══ forest ════════════════════════════════════════════════════════════════
	-- a great tree, h tall: roots, a trunk in three lengths, boughs, a crown
	local function tree(I: any, h: number, life: number): ({ BasePart }, (CFrame, number) -> ())
		local list: { any } = {}
		local function wood(size: Vector3, cf: CFrame, gem: string?)
			table.insert(list, { T.solid({ Name = "Wood", Gem = gem, Shape = if gem then nil else Enum.PartType.Cylinder, Size = size, CFrame = cf, Color = BARK:Lerp(WHITE, 0.05 * (#list % 3)), Material = Enum.Material.Wood }, life), cf })
		end
		for i = 1, 3 do
			local w = h * (0.15 - i * 0.026)
			wood(V(h * 0.22, w, w), F(0, h * (0.2 * i - 0.1), 0) * A(0, i, pi / 2))
		end
		for i = 1, 5 do
			wood(V(h * 0.075, h * 0.26, h * 0.075), CFrame.lookAt(V(0, h * 0.07, 0), V(0, h * 0.07, 0) + round(i * 2 * pi / 5) - UP * 0.35) * LAY * F(0, h * 0.11, 0), "fang")
		end
		for i = 1, 4 do
			wood(V(h * 0.06, h * 0.32, h * 0.06), CFrame.lookAt(V(0, h * 0.52, 0), V(0, h * 0.52, 0) + round(i * pi / 2 + 0.4) + UP * 0.9) * LAY * F(0, h * 0.15, 0), "fang")
		end
		local crown = { { 0, 0.92, 0, 0.42 }, { 1, 0.74, 0.25, 0.36 }, { 2, 0.7, 0.27, 0.34 }, { 3, 0.76, 0.26, 0.36 }, { 4, 0.69, 0.25, 0.33 }, { 5, 0.73, 0.26, 0.35 }, { 6, 0.6, 0.12, 0.3 } }
		for i, x in crown do
			local s = h * x[4]
			local cf = F(round(x[1] * 1.26) * h * x[3] + UP * h * x[2]) * A(i, i * 2, i * 0.6)
			table.insert(list, { T.solid({ Name = "Crown", Gem = "boulder", Size = V(s, s * 0.8, s), CFrame = cf, Color = LEAVES[i % 3 + 1], Material = Enum.Material.LeafyGrass }, life), cf })
		end
		-- (and light among the leaves)
		for i = 1, 5 do
			local cf = F(round(i * 1.26 + 0.5) * h * 0.36 + UP * h * (0.62 + 0.09 * (i % 3)))
			table.insert(list, { T.made(I, V(h * 0.05, h * 0.09, h * 0.03), cf * A(0, i, 0.4), life, "petal"), cf * A(0, i, 0.4) })
		end
		return thing(list)
	end
	M.tree = tree
	ON.forest = {
		tree = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left = d.left or 8
			local high = clamp(I.radius * 0.95, 16, 36)
			local parts, put = tree(I, high, left)
			local face = rnd() * 6
			local h = T.stand(d, "tree" .. tostring(d.k or 1), parts, left + 0.2, function(s, dt, t)
				s.glow = max(0, (s.glow or 0) - dt)
				if t < 1 or s.glow > 0 or t - (s.last or 0) > 0.09 then
					s.last = t
					put(F(g) * A(sin(t * 1.3) * 0.012, face, sin(t * 1.1 + 1) * 0.014), max(0.02, pop(t, 0.6)) * (1 + 0.05 * s.glow))
				end
			end)
			h.g = g
			X.dust(P, g, 12, { n = 8 })
			X.ring(P, g, I.radius)
			X.later(0.3, function()
				burst(I, g, I.radius * 0.7, 6, K.Q(9))
				X.petals(P, g + UP * high * 0.6, I.radius * 0.6, 10, { rise = 5, life = 1.6 })
			end)
			K.landSound(I, I.at, 0.8)
		end,
		rustle = function(d, I)
			local P = K.lookOf(I)
			for k = 1, 3 do
				local h = T.held(d, "tree" .. k)
				if h then
					X.petals(P, h.g + UP * 14, 8, 3, { rise = 2, life = 1.8 })
				end
			end
			allMended(I, 0.3)
			for i, at in I.targets do
				if i <= 2 then
					nip(I, at, 0.8)
				end
			end
		end,
		wake = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (light runs from tree to tree, then everything between them stands up)
			for i = 1, 3 do
				local h = T.held(d, "tree" .. i)
				if h then
					h.glow = 1.2
				end
				local a, b = I.targets[i], I.targets[i % 3 + 1]
				if a and b then
					local p, q = I.ground(a), I.ground(b)
					local way = q - p
					for j = 0, 1 do
						X.line(P, p + UP * (0.4 + j * 4), q + UP * (0.4 + j * 4), 0.9, 0.9, 1.4, { grow = true, linger = true, color = I.pal.glow, color1 = I.pal.core, bend = V(-way.Z, 0, way.X) * (0.06 - j * 0.12), bright = 3 })
					end
					local n = clamp(floor(way.Magnitude / 7), 2, 6)
					for j = 1, n do
						X.later(0.05 * j, function()
							burst(I, p + way * j / (n + 1), 6, 5.5, K.Q(5))
						end)
					end
				end
			end
			X.petals(P, g + UP * 4, I.radius * 0.6, 22, { rise = 12, life = 2.2 })
			K.pillar(g, 7, 50, I.pal.glow, 0.8)
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(P, at)
					mended(I, at, 1)
				end
			end
			T.land(I, I.at, I.radius, 1.2)
		end,
	}
	BEAT["forest.tree"] = function(I, _d, R)
		HOW.again(I, HOW.feet(I, I.at), R)
	end

	-- ══ gale ══════════════════════════════════════════════════════════════════
	ON.gale = {
		into = function(d, I)
			local left = d.left or 2.4
			local P = K.lookOf(I)
			-- (petals and leaves from the whole field stream in, into a light at your breast that grows)
			local parts = {}
			local n = if X.low then 14 else 34
			for i = 1, n do
				table.insert(parts, T.made(I, V(1, 2.3, 0.5) * (0.8 + (i % 3) * 0.3), F(I.at), left + 0.3, "petal"))
			end
			local lung = T.solid({ Name = "Lung", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = F(I.at), Color = I.pal.glow, Material = NEON, Pal = I.pal, Transparency = 0.25 }, left + 0.3)
			table.insert(parts, lung)
			K.light(lung, I.pal.glow, 26, 2)
			T.stand(d, "in", parts, left + 0.2, function(s, _dt, t)
				local me = I.caster() + UP * 0.6
				local k = min(1, t / left)
				for i = 1, n do
					local cycle = 1.15 - 0.5 * k
					local q = (t / cycle + i * 0.618) % 1
					local far = I.radius * 0.62 * (1 - q) ^ 1.6 + 1
					local a = i * 2.4 + q * 2.6
					local at = me + round(a) * far + UP * ((i % 5) * 1.1 * (1 - q) - 1.2 * (1 - q))
					local p = s.parts[i]
					p.CFrame = look(at, V(me.X - at.X, 0.2, me.Z - at.Z)) * LAY * A(0, t * 5 + i, 0)
				end
				local r = 0.8 + 2.6 * k + 0.2 * sin(t * (8 + 14 * k))
				lung.Size = V(r, r, r)
				lung.CFrame = F(me)
			end)
			for i = 0, 2 do
				X.ring(P, I.ground(I.at), I.radius * (0.5 - i * 0.08), { inward = true, t0 = i * left / 3, life = left / 3 })
			end
			K.sound("cast", I.at, 0.6, 0.7)
		end,
		out = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local k, time = d.k or 0.5, d.time or 1
			T.drop(d.n, "in", 0.05)
			-- (two walls of petals run out to the edge, one behind the other)
			local n = if X.low then 14 else 30
			local parts = {}
			for i = 1, n * 2 do
				table.insert(parts, T.made(I, V(2.6, 6, 1.1) * (0.8 + 0.5 * k), F(g - UP * 9), time + 0.4, "petal"))
			end
			T.stand(d, "gale", parts, time + 0.4, function(s, _dt, t)
				for i, p in s.parts do
					local back = i > n
					local q = clamp((t - (if back then 0.12 else 0)) / time, 0, 1)
					local a = i / n * 2 * pi + (if back then 0.2 else 0) + q * 0.9
					local way = round(a)
					local fade = clamp((t - time) / 0.3, 0, 1)
					local at = g + way * (3 + (I.radius - 3) * q) + UP * (2 + (if back then 3.5 else 0) + sin(q * pi) * (4 + 5 * k) + sin(i * 2.7) * 1.6)
					p.CFrame = look(at, V(-way.Z, 0.5 + sin(t * 6 + i) * 0.4, way.X) + way * 0.6) * LAY * A(0, t * 7 + i, 0)
					p.Transparency = fade
				end
			end)
			X.ring(P, g, I.radius)
			X.petals(P, g + UP * 4, I.radius * 0.6, 24, { rise = 14, life = 2.2 })
			K.pillar(g, 6, 50, I.pal.glow, 0.7)
			T.land(I, I.at, I.radius, 1 + k * 0.4)
		end,
		reach = function(_d, I)
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(K.lookOf(I), at)
					mended(I, at, 1)
				end
			end
		end,
		still = function(_d, I)
			X.petals(K.lookOf(I), I.ground(I.at) + UP * 10, I.radius * 0.5, 14, { rise = 2, life = 2.4 })
		end,
		drift = function(_d, I)
			local P = K.lookOf(I)
			for _ = 1, 2 do
				X.petals(P, I.ground(I.at) + round(rnd() * 6) * I.radius * (0.15 + 0.5 * rnd()) + UP * 7, 10, 5, { rise = 2, life = 1.8 })
			end
			allMended(I, 0.3)
		end,
	}
	BEAT["gale.into"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), R, left)
	end

	-- ══ second ════════════════════════════════════════════════════════════════
	ON.second = {
		mark = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 8
			-- (at each place: a flame of light between two wings, on a ring; it waits there)
			local lights = {}
			local parts = {}
			for i, at in I.targets do
				if i > 6 then
					break
				end
				local foot = I.ground(at)
				local list = {
					{ T.made(I, V(1.5, 3.6, 1.5), F(foot), left, "double"), F(0, 3.4, 0) },
				}
				for s = -1, 1, 2 do
					for j = 1, 3 do
						local cf = F(s * 0.7, 3.2, 0) * A(0, 0, -s * (0.35 + j * 0.42)) * F(0, 1.9 - j * 0.12, 0)
						table.insert(list, { T.made(I, V(0.95, 3.6 - j * 0.35, 0.4), F(foot), left, "petal"), cf })
					end
				end
				local mine, put = thing(list)
				local ring, putRing = rim(9, 0.2, I.pal.core, left, 0.1)
				putRing(foot + V(0, 0.08, 0), 3)
				for _, p in mine do
					table.insert(parts, p)
				end
				for _, p in ring do
					table.insert(parts, p)
				end
				table.insert(lights, { at = foot, put = put, ring = ring, parts = mine, k = i })
				X.line(P, foot, foot + UP * 22, 0.7, 0.1, 1.2, { grow = true, linger = true, color = I.pal.glow, color1 = I.pal.core })
			end
			local h = T.stand(d, "lights", parts, left + 0.1, function(s, _dt, t)
				if t > 1 and t - (s.last or 0) < 0.05 then
					return
				end
				s.last = t
				for _, x in lights do
					if not x.gone then
						x.put(F(x.at + UP * (0.3 + 0.3 * sin(t * 2 + x.k))) * A(0, t * 0.7 + x.k, 0), max(0.02, pop(t - 0.05 * x.k, 0.45)) * (1.25 + 0.04 * sin(t * 5)))
					end
				end
			end)
			h.lights = lights
			for i, at in I.healed do
				if i <= 5 then
					mended(I, at, 1)
				end
			end
			T.land(I, I.at, I.radius * 0.6, 0.9)
		end,
		back = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "lights")
			local foot = I.ground(I.to)
			if h then
				for _, x in h.lights do
					if not x.gone and (x.at - foot).Magnitude < 4 then
						x.gone = true
						for _, list in { x.parts, x.ring } do
							for _, p in list do
								K.tween(p, 0.2, { Transparency = 1 })
							end
						end
					end
				end
			end
			if (I.to - I.at).Magnitude > 3 then
				-- (it runs back the way it came)
				K.ghost(look(I.at, K.flat(I.to - I.at)), I.pal.glow, 0.7)
				for j = -1, 1 do
					X.line(P, I.at + V(0, 0.8 + j, 0), I.to + V(0, 0.8 + j, 0), 0.4, 1.6, 0.6, { t0 = 0.04 * (j + 1), grow = true, fold = true, color = I.pal.core, color1 = WHITE, bend = UP * (3 + j * 2) })
				end
			end
			burst(I, foot, 9, 7, K.Q(9))
			X.blessed(P, I.to)
			X.ring(P, foot, 15)
			K.pillar(foot, 4, 40, I.pal.glow, 0.7)
			mended(I, I.to, 1)
			for i, at in I.targets do
				if i <= 3 then
					T.small(I, at)
				end
			end
			K.landSound(I, I.to, 0.8)
		end,
		fade = function(d, I)
			local h = T.held(d, "lights")
			if h then
				for _, x in h.lights do
					if not x.gone then
						local at = I.healed[x.k] or x.at
						fly(I, x.at + UP * 3, onFriend(at), 0.5, { size = 1.8, done = function(spot)
							mended(I, spot, 0.7)
						end })
					end
				end
			end
			T.drop(d.n, "lights", 0.2)
		end,
	}
	BEAT["second.mark"] = function(I, _d, R)
		HOW.due(I, 0, R)
		HOW.sun(I, HOW.feet(I, I.at), R, 2.2)
	end
	BEAT["second.back"] = function(I, _d, R)
		HOW.again(I, HOW.feet(I, I.to), R)
	end

	-- ══ chalice ═══════════════════════════════════════════════════════════════
	ON.chalice = {
		cup = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 7
			-- (a goblet of eight great petals on a stem; what is in it shines through and rises)
			local list = {}
			local n = 8
			for i = 1, n do
				local cf = petal(UP * 1.2, i / n * 2 * pi, 1.5, 0.42, 7.6)
				table.insert(list, { deep(I, V(4.3, 7.6, 0.9), cf, left + 1.2, "petal", 0.15 + 0.3 * (i % 2)), cf })
			end
			table.insert(list, { T.made(I, V(1.3, 5, 1.3), F(0, -1.2, 0), left + 1.2, "double"), F(0, -1.2, 0) })
			for i = 1, 5 do
				local cf = petal(UP * -3.6, i / 5 * 2 * pi, 0.3, 1.35, 2.6)
				table.insert(list, { T.made(I, V(1.6, 2.6, 0.5), cf, left + 1.2, "petal"), cf })
			end
			local parts, put = thing(list)
			local wine = T.solid({ Name = "Light", Shape = Enum.PartType.Cylinder, Size = V(0.5, 3, 3), CFrame = F(I.at), Color = I.pal.glow, Material = NEON, Pal = I.pal, Transparency = 0.1 }, left + 1.2)
			local rimParts, putRim = rim(12, 0.3, WHITE, left + 1.2, 0.05)
			table.insert(parts, wine)
			for _, p in rimParts do
				table.insert(parts, p)
			end
			K.light(wine, I.pal.glow, 40, 2)
			local h = T.stand(d, "cup", parts, left + 1.2, function(s, dt, t)
				s.show += (s.fill - s.show) * min(1, dt * 5)
				s.beat = max(0, s.beat - dt * 3)
				if s.tip then
					s.tipped = min(1, s.tipped + dt / 0.5)
				end
				local at = I.caster()
				s.at = if s.at then s.at:Lerp(at, min(1, dt * 5)) else at
				local big = 1.35 * pop(t, 0.55) * (1 + 0.05 * s.beat)
				local tip = s.tipped * s.tipped * 2.3
				local cf = F(s.at + UP * (15 + 0.4 * sin(t * 1.6) + s.tipped * 3)) * A(0, s.face, 0) * A(tip, 0, 0) * A(0, t * 0.35, 0)
				put(cf, big)
				-- (how full it is: a disc of light that climbs and widens)
				local up = 1.6 + 5.6 * s.show
				local r = (1.7 + up * 0.42) * big
				wine.Size = V(0.35 + 0.15 * s.beat, r * 2, r * 2)
				wine.CFrame = cf * F(0, up * big, 0) * A(0, 0, pi / 2)
				wine.Transparency = if s.tipped > 0.6 then 1 else 0.1
				if s.tipped == 0 then
					putRim((cf * F(0, 8.1 * big, 0)).Position, 4.75 * big, t * 0.4)
				else
					for _, p in rimParts do
						p.Transparency = 1
					end
				end
			end)
			h.fill, h.show, h.beat, h.tipped, h.face = d.k or 0.1, 0, 0, 0, math.atan2(-I.dir.X, -I.dir.Z)
			X.ring(P, I.ground(I.at), I.radius)
			T.land(I, I.at, I.radius * 0.6, 0.7)
			K.sound("cast", I.at, 0.6, 0.9)
		end,
		fill = function(d, I)
			local h = T.held(d, "cup")
			if h then
				h.fill = d.k or h.fill
				fly(I, I.at + UP * 1.4, function()
					return (h.at or I.at) + UP * 20
				end, 0.42, { size = 1.5, bow = V(0, 5, 0), done = function()
					h.beat = 1
				end })
			end
		end,
		pour = function(d, I)
			local h = T.held(d, "cup")
			if h then
				h.tip = true
				h.untilT = os.clock() + 1.1
				for _, p in h.parts do
					K.tween(p, 0.35, { Transparency = 1 }, nil, nil, 0.7)
				end
			end
			local P = K.lookOf(I)
			local top = I.at + UP * 21
			-- (it comes down in one broad fall)
			for i = 1, if X.low then 4 else 9 do
				local way = round(i * 2.4) * (1.2 + (i % 3) * 1.4)
				X.line(P, top + way * 0.5 + I.dir * 5, I.ground(I.at) + way * 1.8 + I.dir * 4, 0.95, 3.4, 0.75, { t0 = 0.22 + i * 0.02, grow = true, fold = true, color = WHITE, color1 = I.pal.core, bend = I.dir * 4, bright = 3 })
			end
			K.pillar(I.ground(I.at) + I.dir * 3, 6, 24, I.pal.glow, 0.9)
		end,
		flood = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local k = d.k or 0.5
			X.ring(P, g, I.radius)
			X.ring(P, g, I.radius * 0.7, { t0 = 0.1 })
			X.plumes(P, g, I.radius * 0.6, { life = 1.4 })
			for i = 1, K.Q(12) do
				local foot = over(g, I.radius, 12, i)
				X.later(0.03 * i, function()
					burst(I, foot, 5, 3 + 3 * k, K.Q(5))
				end)
			end
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(P, at)
					mended(I, at, 1)
				end
			end
			for i, at in I.targets do
				if i <= 3 then
					T.small(I, at)
				end
			end
			T.land(I, I.at, I.radius, 1 + k * 0.4)
		end,
	}
	BEAT["chalice.cup"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), R, left)
	end
	BEAT["chalice.flood"] = function(I, _d, R)
		HOW.due(I, 0, R)
		HOW.sun(I, HOW.feet(I, I.at), R, 2.4)
	end
end
