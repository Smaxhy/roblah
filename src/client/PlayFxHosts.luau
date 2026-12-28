--[[
	PLAYS OF WHOM YOU CALL, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysHosts does them. Installed
	by client/PlayFxMagic4, with what that one and the others made for all of them (M).

	Everybody called is a body (client/CalledBodies): it walks on its own legs, turns, strikes and goes. The
	server says what each is to do and where; how they get there is worked out here, four times a second.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local Kit: any = require(script.Parent:WaitForChild("PlayFxBladesKit"))
	local G: any = Kit.join(K, T)
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local NEON = Enum.Material.Neon
	local pi, sin, min, max, clamp, rnd, floor = math.pi, math.sin, math.min, math.max, math.clamp, math.random, math.floor
	local round, out, tap, stood, self_ = M.round, M.out, M.tap, M.stood, M.self_
	local allMended, thing, deep, burst, over = M.allMended, M.thing, M.deep, M.burst, M.over
	local BARK = Color3.fromRGB(104, 74, 50) -- art: wood

	-- ══ what these share ══════════════════════════════════════════════════════
	-- somebody of light, for where there is no body to be had: the same words as a real one
	local Shade = {}
	Shade.__index = Shade
	local function shade(I: any, at: Vector3, dir: Vector3, life: number): any
		local list: { any } = {}
		local function add(p: BasePart, cf: CFrame)
			table.insert(list, { p, cf })
		end
		add(T.made(I, V(2.2, 4.4, 1.3), F(at), life, "double"), F(0, 2.6, 0))
		add(T.solid({ Name = "Head", Shape = Enum.PartType.Ball, Size = V(1.3, 1.3, 1.3), CFrame = F(at), Color = I.pal.glow, Material = NEON, Pal = I.pal }, life), F(0, 5.3, 0))
		add(T.made(I, V(0.6, 4.6, 0.4), F(at), life, "fang"), F(1.5, 3, -0.6) * A(-0.5, 0, -0.2))
		local parts, put = thing(list)
		local s = setmetatable({ parts = parts, put = put, at = I.ground(at), from = at, goal = at, u = 1, dir = dir, hop = 0, high = 6 }, Shade)
		return s
	end
	function Shade:go(to: Vector3, dir: Vector3?)
		local off = V(to.X - self.at.X, 0, to.Z - self.at.Z)
		self.from, self.goal, self.u = self.at, V(to.X, self.at.Y, to.Z), 0
		if dir or off.Magnitude > 0.35 then
			self.dir = K.flat(dir or off)
		end
	end
	function Shade:face(dir: Vector3)
		self.dir = K.flat(dir)
	end
	function Shade:strike(at: Vector3?)
		self.hop = 1
		if at then
			self.dir = K.flat(at - self.at)
		end
	end
	function Shade:drop() end
	function Shade:middle(): Vector3
		return self.at + UP * 3
	end
	function Shade:step(dt: number)
		self.u = min(1, self.u + dt / 0.28)
		self.hop = max(0, self.hop - dt * 2.5)
		self.at = self.from:Lerp(self.goal, self.u)
		self.put(CFrame.lookAt(self.at, self.at + self.dir) * F(0, 0.8 * sin(self.hop * pi), 0) * A(-0.5 * sin(self.hop * pi), 0, 0), 1)
	end

	-- some of them. list: { at, dir?, kind, scale?, n?, of? (the nth of so many, who come one by one) }; think(h, t): four times a second, where each is to go
	local function crew(d: any, I: any, key: string, list: { any }, left: number, think: any?): any
		local bodies, real, shades, parts = {}, {}, {}, {}
		for i, x in list do
			local b = T.called(d, I, x.at, left, x.n or i, if x.scale then 1 else (x.of or #list), x.kind, x.dir or I.dir, x.scale)
			if b then
				table.insert(real, b)
			else
				b = shade(I, x.at, x.dir or I.dir, left)
				table.insert(shades, b)
				for _, p in b.parts do
					table.insert(parts, p)
				end
			end
			bodies[i] = b
		end
		local due = 0
		local h = T.stand(d, key, parts, left, function(s, dt, t)
			for _, b in shades do
				b:step(dt)
			end
			due -= dt
			if s.think and due <= 0 then
				due = 0.25
				s.think(s, t)
			end
		end)
		h.bodies, h.crew, h.think = real, bodies, think
		return h
	end
	M.crew = crew
	-- the nearest of them goes for that
	local function bite(h: any, at: Vector3)
		local best, bd = nil, math.huge
		for _, b in h and h.crew or {} do
			local far = (V(b.at.X, at.Y, b.at.Z) - at).Magnitude
			if far < bd then
				best, bd = b, far
			end
		end
		if best and bd < 20 then
			best:strike(at)
		end
	end
	local function sideOf(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- where whoever called them looks now
	local function facing(I: any): Vector3
		return K.flat(M.stance(I).LookVector)
	end
	-- they run a lane: where each of them is, t seconds after it began
	local function lane(a: Vector3, dir: Vector3, len: number, time: number, wait: number): (number, Vector3) -> Vector3
		return function(t: number, off: Vector3): Vector3
			local k = clamp((t - wait) / time, 0, 1)
			return a + dir * (len * k) + off
		end
	end
	-- what running feet leave behind: a streak at each side, and dust
	local function trail(P: any, a: Vector3, b: Vector3, w: number, time: number)
		local side = sideOf(K.flat(b - a))
		for i = -1, 1 do
			X.line(P, a + side * i * w + UP * 0.5, b + side * i * w + UP * 0.5, 0.4, 1.3, time + 0.35, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
		for i = 1, 4 do
			X.later(time * i / 4, function()
				X.dust(P, a:Lerp(b, i / 4), w, { n = 3, life = 0.8 })
			end)
		end
	end
	-- roots out of the floor round a place, that close over it
	local function roots(I: any, g: Vector3, r: number, n: number, life: number): { BasePart }
		local parts = {}
		for i = 1, n do
			local way = round(i / n * 2 * pi + 0.3 * (i % 2))
			local far = r * (0.35 + 0.55 * ((i * 0.618) % 1))
			local tall = 3.2 + (i % 3) * 1.2
			local p = T.solid({ Name = "Root", Gem = "fang", Size = V(1.1, tall, 1), CFrame = stood(g + way * far - UP * tall, tall, -way * 0.4, 0), Color = BARK, Material = Enum.Material.Wood }, life)
			K.tween(p, 0.22, { CFrame = stood(g + way * far, tall, -way * 0.75, 0) }, Enum.EasingStyle.Back, nil, 0.02 * i)
			K.tween(p, 0.3, { CFrame = stood(g + way * far - UP * tall, tall, -way * 0.75, 0) }, nil, nil, life - 0.35)
			table.insert(parts, p)
		end
		return parts
	end

	-- ══ squire ════════════════════════════════════════════════════════════════
	local COURT = { "wolf", "bear", "hawk", "stag" }
	-- where each of the four stands round you: ahead left, ahead right, over your shoulder, behind
	local function corner(I: any, i: number, dir: Vector3): Vector3
		local side = sideOf(dir)
		local x = ({ { -7, 5 }, { 8, 4 }, { -6, -6 }, { 7.5, -9 } })[i]
		return I.caster() + side * x[1] + dir * x[2]
	end
	ON.squire = {
		come = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 12
			local form = d.form
			if form == "court" then
				local list = {}
				for i, kind in COURT do
					list[i] = { at = corner(I, i, I.dir), kind = kind, dir = K.flat(corner(I, i, I.dir) - I.at), scale = 1.35 }
				end
				local h = crew(d, I, "who", list, left, function(s, t)
					local dir = facing(I)
					for i, b in s.crew do
						if (s.busy[i] or 0) <= t then
							local to = corner(I, i, dir)
							if (V(b.at.X, 0, b.at.Z) - V(to.X, 0, to.Z)).Magnitude > 2 then
								b:go(to)
							end
						end
					end
				end)
				h.busy = {}
				X.ring(P, I.ground(I.at), I.radius)
				for i = 1, 4 do
					K.pillar(I.ground(list[i].at), 1.6, 16, I.pal.core, 0.5)
				end
				T.land(I, I.at, I.radius, 0.8)
			elseif form == "stag" then
				local h = crew(d, I, "who", { { at = I.at, kind = "stag", dir = I.dir, scale = 1.55 } }, left)
				h.busy = {}
				local g = I.ground(I.at)
				X.ring(P, g, 12, { inward = true, life = 0.5 })
				K.pillar(g, 4, 30, I.pal.glow, 0.7)
				X.petals(P, g + UP * 3, 7, 8, { rise = 8 })
			else
				-- (one of them: he walks at your side, half a step behind)
				local tree = form == "warden"
				local h = crew(d, I, "who", { { at = if tree then I.at + sideOf(I.dir) * 5 else I.at, kind = if tree then "treant" else "knight", scale = if tree then 1.05 else 1.2 } }, left, function(s, t)
					if s.busy[1] <= t then
						local dir = facing(I)
						local to = I.caster() + sideOf(dir) * (if tree then 5 else 3.8) - dir * 0.8
						local b = s.crew[1]
						if (V(b.at.X, 0, b.at.Z) - V(to.X, 0, to.Z)).Magnitude > 1.6 then
							b:go(to)
						else
							b:face(dir)
						end
					end
				end)
				h.busy = { 0.6 }
				local g = I.ground(I.at)
				X.ring(P, g, I.radius)
				X.dust(P, g, 5, { n = 6 })
				K.pillar(g, 2, 14, I.pal.core, 0.45)
				for i, at in I.targets do
					if i == 1 then
						T.small(I, at)
					elseif i <= 4 then
						tap(I, at, 2.4)
					end
				end
				if tree then
					X.petals(P, g + UP * 6, 5, 8, { rise = 3 })
				end
				K.landSound(I, I.at, 0.5)
			end
		end,
		-- (the knight) with you, at that one
		strike = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			if h then
				local b = h.crew[1]
				local way = K.flat(I.at - b.at)
				b:go(I.at - way * 3.4, way)
				h.busy[1] = h.t + 0.75
				X.later(0.1, function()
					b:strike(I.at)
				end)
				X.line(P, b.at + UP * 2.5, I.at + UP * 1, 0.3, 1.2, 0.35, { grow = true, fold = true, color = P.hue, color1 = P.hot })
			end
			X.later(0.16, function()
				K.crescent(CFrame.lookAt(I.at + UP * 0.5, I.at + UP * 0.5 + I.dir) * A(0, 0, -0.7), 3.4, I.pal.glow, 0.3, 9, 0.7)
				tap(I, I.at, 2.4)
			end)
		end,
		leap = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				local b = h.crew[1]
				b:go(I.at - K.flat(I.at - b.at) * 1.5)
				h.busy[1] = h.t + 1.2
				X.line(P, b.at + UP * 3, g + UP * 2, 0.5, 2, 0.5, { grow = true, fold = true, color = P.hue, color1 = P.hot, bend = UP * 9 })
				X.later(0.25, function()
					b:strike(I.at)
				end)
			end
			X.ring(P, g, I.radius, { inward = true, life = d.time or 0.34 })
		end,
		land = function(_d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (his blade goes into the floor, and light comes up all round it)
			local n = K.Q(8)
			for i = 1, n do
				local way = round(i / n * 2 * pi)
				local p = T.made(I, V(1, 4, 0.6), stood(g + way * 1.5 - UP * 4, 4, way * 0.3, 0), 0.7, "fang")
				K.tween(p, 0.14, { CFrame = stood(g + way * I.radius * 0.6, 4, way * 0.5, 0) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.24, { Transparency = 1 }, nil, nil, 0.32)
			end
			X.ring(P, g, I.radius)
			X.dust(P, g, I.radius * 0.7, { n = 7 })
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.4)
				end
			end
			K.landSound(I, I.at, 0.7)
		end,
		-- (the tree) it stands where the blow comes
		block = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			local way = K.flat(I.to - I.at)
			local spot = I.at + way * 3
			if h then
				local b = h.crew[1]
				b:go(spot, way)
				h.busy[1] = h.t + 1
				X.later(0.12, function()
					b:strike(I.to)
				end)
			end
			-- (bark and leaves fly off it)
			for i = 1, K.Q(7) do
				local out_ = (way + sideOf(way) * (rnd() - 0.5) * 2.4).Unit
				local p = T.solid({ Name = "Bark", Gem = "fang", Size = V(0.7, 1.7, 0.35), CFrame = F(spot + UP * (1 + rnd() * 3)), Color = BARK, Material = Enum.Material.Wood }, 0.7)
				K.tween(p, 0.5, { CFrame = F(spot + out_ * (4 + 3 * rnd()) + UP * rnd() * 2) * A(rnd() * 6, rnd() * 6, i) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.4)
			end
			M.hoop(P, spot + UP * 1.5, way, 3.4, 0.4, 0, 0.35)
			X.petals(P, spot + UP * 3, 3, 6, { rise = 3 })
			tap(I, I.to, 2.8)
			K.landSound(I, spot, 0.5)
		end,
		tend = function(d, I)
			local h = T.held(d, "who")
			if h then
				X.petals(K.lookOf(I), h.crew[1].at + UP * 8, 4, 4, { rise = 1, life = 1.5 })
			end
			allMended(I, 0.4)
		end,
		swat = function(d, I)
			local h = T.held(d, "who")
			if h then
				h.busy[1] = h.t + 0.6
				h.crew[1]:strike(I.at)
			end
			X.later(0.15, function()
				tap(I, I.at, 2.4)
			end)
		end,
		roots = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				h.crew[1]:strike(I.at)
				h.busy[1] = h.t + 0.6
				-- (they run there under the floor)
				local a = I.ground(h.crew[1].at)
				for j = -1, 1 do
					X.line(P, a, g, 0.5, 0.9, 0.5, { grow = true, linger = true, color = P.deep, color1 = P.hue, bend = sideOf(K.flat(g - a)) * j * 3 })
				end
			end
			T.stand(d, "roots" .. tostring(d.k or 1), roots(I, g, I.radius, K.Q(12), 2), 2.1)
			burst(I, g, I.radius * 0.6, 4, K.Q(7))
			X.ring(P, g, I.radius)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.4)
				end
			end
			allMended(I, 0.8)
			K.landSound(I, I.at, 0.6)
		end,
		-- (the stag)
		turn = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				h.crew[1]:face(I.dir)
			end
			X.ring(P, g, 9)
			X.dust(P, g, 7, { n = 9 })
			-- (which way it goes now)
			for i = 1, 3 do
				local at = g + I.dir * (5 + i * 5) + UP * 0.15
				local side = sideOf(I.dir)
				for s = -1, 1, 2 do
					X.line(P, at + side * s * 3 - I.dir * 2.4, at, 0.5, 0.5, 0.5, { t0 = i * 0.05, grow = true, linger = true, color = P.hot, color1 = P.hue })
				end
			end
			K.landSound(I, I.at, 0.5)
		end,
		run = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			if h then
				local b = h.crew[1]
				local was = b.at
				b:go(I.at, I.dir)
				local w = (d.width or 10) * 0.45
				local side = sideOf(I.dir)
				for s = -1, 1, 2 do
					X.line(P, was + side * s * w + UP * 0.4, I.at + side * s * w + UP * 0.4, 1.2, 1.6, 0.6, { grow = true, fold = true, color = P.hue, color1 = P.deep })
				end
				-- (sparks fall from its antlers)
				X.petals(P, was + UP * 11, 3, 3, { rise = -2, life = 1 })
				X.dust(P, I.ground(was), 4, { n = 4 })
			end
		end,
		toss = function(_d, I)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 3)
				end
				X.dust(K.lookOf(I), I.ground(at), 3, { n = 3 })
			end
		end,
		rear = function(d, I)
			local h = T.held(d, "who")
			if h then
				h.crew[1]:strike(I.at + I.dir * 6)
			end
			X.ring(K.lookOf(I), I.ground(I.at), 20, { inward = true, life = d.time or 0.45 })
			K.pillar(I.ground(I.at), 5, 34, I.pal.glow, 0.6)
		end,
		stamp = function(_d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (the floor jumps, ring after ring)
			for j = 1, 2 do
				M.loose(I, g, I.radius * 0.3 * j, K.Q(8))
			end
			for i = 1, K.Q(8) do
				local way = round(i / 8 * 2 * pi)
				X.wave(P, g + way * 4, way, I.radius * 0.8, 3.4, { speed = 90, h = 3 })
			end
			T.land(I, I.at, I.radius, 1.3)
		end,
		-- (the four)
		wolf = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				local b = h.crew[1]
				h.busy[1] = h.t + 1.5
				-- (once round them all, and back)
				local a0 = math.atan2(b.at.Z - g.Z, b.at.X - g.X)
				for i = 0, 5 do
					X.later(i * 0.2, function()
						b:go(g + round(a0 + i * 1.1) * I.radius * 0.7)
					end)
				end
			end
			X.ring(P, g, I.radius, { inward = true, life = 0.6 })
			for i = 1, K.Q(10) do
				local way = round(i / 10 * 2 * pi)
				X.line(P, g + way * I.radius + UP * 0.5, g + way * 4 + UP * 0.5, 0.2, 1, 0.5, { t0 = 0.03 * i, grow = true, fold = true, color = P.hue, color1 = P.hot, bend = sideOf(way) * 5 })
			end
			for i, at in I.targets do
				if i <= 4 then
					tap(I, at, 2.2)
				end
			end
			K.landSound(I, I.at, 0.4)
		end,
		bear = function(d, I)
			local h = T.held(d, "who")
			if h then
				local b = h.crew[2]
				h.busy[2] = h.t + 1.8
				b:go(I.at - K.flat(I.at - b.at) * 2.5)
				X.later(0.2, function()
					b:strike(I.at)
				end)
			end
			X.ring(K.lookOf(I), I.ground(I.at), I.radius, { inward = true, life = d.time or 0.4 })
		end,
		stomp = function(_d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			M.loose(I, g, I.radius * 0.35, K.Q(9))
			M.loose(I, g, I.radius * 0.7, K.Q(9))
			X.ring(P, g, I.radius)
			X.dust(P, g, I.radius * 0.6, { n = 10 })
			T.land(I, I.at, I.radius, 0.9)
		end,
		hawk = function(d, I)
			local h = T.held(d, "who")
			local P = K.lookOf(I)
			if h then
				local b = h.crew[3]
				h.busy[3] = h.t + 1.6
				b:go(I.at)
				X.later(0.14, function()
					b:strike(I.at)
				end)
			end
			X.line(P, I.at + V(4, 30, 3), I.at, 0.4, 2.4, 0.5, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end,
		dive = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
					-- (its claws have opened it: a mark over it as long as it lasts)
					for s = -1, 1 do
						X.line(P, at + V(-1.4 + s, 2.4, 0.4), at + V(1.4 + s, -1.4, 0.4), 0.2, 0.7, 0.8, { t0 = 0.04 * (s + 1), grow = true, linger = true, color = P.hot, color1 = P.hue })
					end
				end
			end
			X.ring(P, I.ground(I.at), 7)
			X.petals(P, I.at + UP * 2, 4, 8, { rise = 5 })
			K.landSound(I, I.at, 0.6)
		end,
		charge = function(d, I)
			local h = T.held(d, "who")
			local time = d.time or 1
			local len = (I.to - I.at).Magnitude
			local side = sideOf(I.dir)
			local w = (d.width or 12) * 0.5
			trail(K.lookOf(I), I.ground(I.at), I.ground(I.to), w, time)
			if h then
				local t0 = h.t
				local path = lane(I.at, I.dir, len, time, 0)
				local OFF = { side * -w - I.dir * 2, side * w - I.dir * 3, side * -0.5 * w + I.dir * 2, I.dir * 3 }
				h.think = function(s, t)
					for i, b in s.crew do
						if t - t0 < time + 0.3 then
							b:go(path(t - t0 + 0.25, OFF[i]), I.dir)
						end
					end
				end
			end
		end,
		meet = function(d, I)
			local h = T.held(d, "who")
			if h then
				h.think = nil
				for _, b in h.crew do
					b:strike(I.at)
				end
			end
			local P = K.lookOf(I)
			K.pillar(I.ground(I.at), 6, 44, I.pal.glow, 0.7)
			X.petals(P, I.at + UP * 3, I.radius * 0.5, 14, { rise = 10 })
			T.land(I, I.at, I.radius, 1.3)
		end,
	}
	BODY.squire = { come = self_(2.8, 0.8), leap = M.hand(0.6), roots = M.hand(0.8), turn = M.hand(0.5) }
	BEAT["squire.come"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.wait(I, HOW.feet(I, I.at), R, 1.4)
		end
	end
	BEAT["squire.turn"] = function(I, _d, _R, W)
		if I.slot == "G" then
			HOW.lane(I, HOW.feet(I, I.at), I.dir, 34, W, { quick = true })
		end
	end

	-- ══ march ═════════════════════════════════════════════════════════════════
	-- (whose host it is: stone for a mountain, shield bearers for a wall of shields. client/CalledBodies knows)
	local function kin(d: any, usual: string): string
		local own = T.beastOf(d)
		return if own and own ~= "host" then own else usual
	end
	-- a banner as tall as a house: its pole and bar, and cloth in bands that hang from one another (4 long)
	function Kit.SHAPES.standard()
		local up = A(0, 0, pi / 2)
		return {
			{ "tube", V(4, 0.1, 0.1), F(0, 2, 0) * up, 3 },
			{ "tube", V(1.9, 0.08, 0.08), F(0, 3.72, -0.1), 3 },
			{ "ball", V(0.2, 0.2, 0.2), F(-0.95, 3.72, -0.1), 4 },
			{ "ball", V(0.2, 0.2, 0.2), F(0.95, 3.72, -0.1), 4 },
			{ "wedge", V(0.1, 0.42, 0.13), CFrame.lookAt(V(0, 4.2, 0.065), V(0, 4.2, 1), V(0, 1, 0)), 4 },
			{ "wedge", V(0.1, 0.42, 0.13), CFrame.lookAt(V(0, 4.2, -0.065), V(0, 4.2, -1), V(0, 1, 0)), 4 },
		}
	end
	-- (a band: its upper edge at the origin; the last one is cut to two points)
	function Kit.SHAPES.band()
		return { { "block", V(1.6, 0.46, 0.05), F(0, -0.22, 0), 1 }, { "block", V(0.2, 0.46, 0.07), F(-0.6, -0.22, 0), 4 }, { "block", V(0.2, 0.46, 0.07), F(0.6, -0.22, 0), 4 } }
	end
	function Kit.SHAPES.bandEnd()
		local function point(x: number, way: number): CFrame
			return CFrame.lookAt(V(x, -0.3, 0), V(x + way, -0.3, 0), V(0, -1, 0))
		end
		return { { "wedge", V(0.05, 0.6, 0.8), point(-0.4, 1), 1 }, { "wedge", V(0.05, 0.6, 0.8), point(0.4, -1), 1 } }
	end
	-- its sign, seen from both sides: two blades of light crossed on a disc
	function Kit.SHAPES.sign()
		local out_: { any } = { { "tube", V(0.1, 0.94, 0.94), A(0, pi / 2, 0), 4 }, { "tube", V(0.14, 0.72, 0.72), A(0, pi / 2, 0), 2 } }
		for _, z in { -0.09, 0.09 } do
			table.insert(out_, { "glow", V(-0.25, -0.25, z), V(0.25, 0.25, z), 0.1 })
			table.insert(out_, { "glow", V(0.25, -0.25, z), V(-0.25, 0.25, z), 0.1 })
		end
		return out_
	end
	-- where the nth of them waits: by turns left and right of the pole, the later ones further out
	local function seat(at: Vector3, dir: Vector3, k: number): Vector3
		local row = (k - 1) // 2
		return at + sideOf(dir) * ((if k % 2 == 1 then 1 else -1) * (5.5 + row * 5.4)) - dir * (1.5 + row * 1.6)
	end
	ON.march = {
		plant = function(d, I)
			local P = K.lookOf(I)
			local left, R = d.left or 14, I.radius
			local g = I.ground(I.at)
			local tall = 25
			local k = tall / 4
			local pole = G.make(I, "standard", left)
			local skin = { P.hue:Lerp(P.deep, 0.35), P.deep, P.deep, P.hot:Lerp(P.hue, 0.3), "Fabric" }
			local bands = {}
			for i = 1, 6 do
				bands[i] = G.make(I, if i == 6 then "bandEnd" else "band", left, { skin = skin })
			end
			local sign = G.make(I, "sign", left, { skin = { skin[1], P.deep, P.deep, skin[4], "Metal" }, hot = true })
			local parts = G.parts(pole, sign, table.unpack(bands))
			local face = CFrame.lookAt(V(0, 0, 0), I.dir)
			local h = T.stand(d, "banner", parts, left, function(s, dt, t)
				-- (it comes down out of the sky and stands)
				local fall = 1 - out(clamp(t / 0.24, 0, 1))
				s.jolt = max(0, s.jolt - dt * 2.4)
				local base = F(g + UP * (34 * fall)) * face * A(0, 0, 0.05 * sin(t * 26) * s.jolt)
				G.set(pole, base, tall)
				local cf = base * F(0, 3.7 * k, -0.16 * k)
				local grown = clamp((t - 0.2) / 0.35, 0.02, 1)
				for i, b in bands do
					-- (each hangs from the one above it, and the wind goes down it)
					cf *= A((0.09 + 0.05 * i) * sin(t * 2.6 - i * 0.9) + 0.12 * s.jolt, 0, 0)
					G.set(b, cf, tall)
					if i == 3 then
						G.set(sign, cf * F(0, -0.1 * k, 0), tall * grown)
					end
					cf *= F(0, -0.44 * k * grown, 0)
				end
			end)
			h.jolt = 1
			X.later(0.22, function()
				X.ring(P, g, R)
				X.dust(P, g, 9, { n = 9 })
				T.land(I, I.at, min(R, 16), 0.9)
				K.landSound(I, I.at, 0.8)
			end)
			-- (this far it reaches: whoever stands in here hits harder)
			T.stand(d, "reach", T.edge(I, I.at, R, left), left)
			for i, at in I.targets do
				if i <= 4 then
					tap(I, at, 2.4)
				end
			end
		end,
		arrive = function(d, I)
			local h = T.held(d, "banner")
			local P = K.lookOf(I)
			local k = d.k or 1
			local at = seat(I.at, I.dir, k)
			local left = if h then max(1, h.untilT - os.clock()) else 12
			if h then
				h.jolt = 0.6
			end
			crew(d, I, "come" .. k, { { at = at, dir = I.dir, kind = kin(d, ({ "knight", "wolf", "knight", "bear" })[(k - 1) % 4 + 1]), n = k, of = 8 } }, left)
			local g = I.ground(at)
			K.pillar(g, 1.5, 15, I.pal.core, 0.45)
			X.ring(P, g, 4.5)
			X.line(P, I.ground(I.at) + UP * 23, g + UP * 3, 0.7, 0.16, 0.4, { grow = true, fold = true, bend = UP * 5, color = P.hot, color1 = P.hue })
			K.sound("cast", at, 0.3, 0.8 + 0.06 * k)
		end,
		-- (five of them come up behind you and go by on both sides)
		ride = function(d, I)
			local time, wait = d.time or 1, d.left or 0.25
			local P = K.lookOf(I)
			local len = (I.to - I.at).Magnitude
			local side = sideOf(I.dir)
			local w = d.width or 10
			local OFF = { V(0, 0, 0), side * w * 0.5 - I.dir * 3, side * w * -0.5 - I.dir * 3, side * w * 0.95 - I.dir * 6, side * w * -0.95 - I.dir * 6 }
			local n = if X.low then 3 else 5
			local list = {}
			for i = 1, n do
				list[i] = { at = I.at - I.dir * 8 + OFF[i], kind = kin(d, "rider") }
			end
			local path = lane(I.at, I.dir, len, time, wait)
			crew(d, I, "who", list, time + wait + 1.1, function(s, t)
				for i, b in s.crew do
					if t < time + wait then
						b:go(path(t + 0.25, OFF[i]), I.dir)
					elseif not s.met then
						b:strike(I.to)
					end
				end
				s.met = t >= time + wait
			end)
			X.later(wait, function()
				trail(P, I.ground(I.at), I.ground(I.to), w * 0.8, time)
			end)
			X.dust(P, I.ground(I.at - I.dir * 7), 6, { n = 8 })
			K.sound("cast", I.at, 0.6, 0.8)
		end,
		join = function(_d, I)
			local P = K.lookOf(I)
			K.ghost(M.look(I.at, I.dir), I.pal.core, 0.5)
			for j = -1, 1, 2 do
				X.line(P, I.at + sideOf(I.dir) * j, I.to + sideOf(I.dir) * j, 0.3, 1.4, 0.45, { grow = true, fold = true, color = P.hot, color1 = P.hue, bend = UP * 3 })
			end
			X.ring(P, I.ground(I.at), 5)
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		heap = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (lances cross over the heap)
			local n = K.Q(8)
			for i = 1, n do
				local way = round(i / n * 2 * pi + 0.2)
				local p = T.made(I, V(0.55, 7, 0.55), stood(g + way * I.radius * 0.9 + UP * 3, 7, -way * 0.8, 0), 0.8, "spire")
				K.tween(p, 0.13, { CFrame = stood(g + way * I.radius * 0.5, 7, -way * 0.8, 0) }, Enum.EasingStyle.Quad)
				K.tween(p, 0.28, { Transparency = 1 }, nil, nil, 0.4)
			end
			X.ring(P, g, I.radius)
			X.dust(P, g, I.radius * 0.7, { n = 9 })
			for i, at in I.targets do
				if i == 1 then
					T.small(I, at)
				elseif i <= 4 then
					tap(I, at, 2.6)
				end
			end
			if I.slot == "G" then
				T.land(I, I.at, I.radius, 1.1)
			end
			K.landSound(I, I.at, if d.k == 2 then 0.9 else 0.7)
		end,
		-- (eight before you, in two rows)
		form = function(d, I)
			local left = d.left or 10
			local P = K.lookOf(I)
			local w = (d.width or 16) * 0.8
			local n = if X.low then 6 else 8
			local function place(i: number, dir: Vector3): Vector3
				local row = (i - 1) // (n / 2)
				local x = ((i - 1) % (n / 2) + 0.5) / (n / 2) * 2 - 1
				return I.caster() + dir * (9 + row * 5) + sideOf(dir) * x * w
			end
			local list = {}
			for i = 1, n do
				list[i] = { at = place(i, I.dir), kind = kin(d, ({ "knight", "bear", "wolf", "knight" })[(i - 1) % 4 + 1]) }
				X.later(0.04 * i, function()
					K.pillar(I.ground(list[i].at), 1.3, 12, I.pal.core, 0.4)
				end)
			end
			local h = crew(d, I, "who", list, left, function(s, _t)
				local dir = facing(I)
				for i, b in s.crew do
					local to = place(i, dir)
					if (V(b.at.X, 0, b.at.Z) - V(to.X, 0, to.Z)).Magnitude > 1.5 then
						b:go(to, dir)
					else
						b:face(dir)
					end
				end
			end)
			h.place = place
			X.ring(P, I.ground(I.at), 10)
			K.landSound(I, I.at, 0.6)
		end,
		push = function(d, I)
			local h = T.held(d, "who")
			for i, at in I.targets do
				if i <= 3 then
					bite(h, at)
					tap(I, at, 2.2)
				end
			end
			-- (a line of light along their backs: this far you are safe)
			local g = I.ground(I.at)
			local side = sideOf(I.dir)
			X.line(K.lookOf(I), g + I.dir * 5.5 - side * 9 + UP * 0.3, g + I.dir * 5.5 + side * 9 + UP * 0.3, 0.3, 0.3, 0.55, { grow = true, linger = true, bend = I.dir * 3 })
		end,
		charge = function(d, I)
			local h = T.held(d, "who")
			local time = d.time or 1
			local len = (I.to - I.at).Magnitude
			if d.form == "banner" then
				local flag = T.held(d, "banner")
				if flag then
					flag.jolt = 1.5
				end
				local w = d.width or 18
				for k = 1, d.k or 8 do
					local one = T.held(d, "come" .. k)
					if one then
						local t0 = one.t
						local from = seat(I.at, I.dir, k)
						local x = (if k % 2 == 1 then 1 else -1) * (((k - 1) // 2 + 0.5) / 4) * w * 0.95
						one.think = function(s, t)
							local u = clamp((t - t0 + 0.25) / time, 0, 1)
							for _, b in s.crew do
								if t - t0 < time then
									local on = I.at + sideOf(I.dir) * x + I.dir * (len * u - 1.4 * ((k - 1) // 2))
									b:go(from:Lerp(on, min(1, u * 2.5)), I.dir)
								elseif not s.met then
									b:strike(I.to)
									s.met = true
								end
							end
						end
						one.untilT = os.clock() + time + 1.3
					end
				end
				trail(K.lookOf(I), I.ground(I.at), I.ground(I.to), w * 0.75, time)
				return
			end
			trail(K.lookOf(I), I.ground(I.at), I.ground(I.to), (d.width or 16) * 0.7, time)
			if h and h.place then
				local t0 = h.t
				h.think = function(s, t)
					local k = clamp((t - t0 + 0.25) / time, 0, 1)
					for i, b in s.crew do
						if t - t0 < time + 0.2 then
							b:go(h.place(i, I.dir) - I.caster() + I.at + I.dir * max(0, len - 11) * k, I.dir)
						elseif not s.met then
							b:strike(I.to)
						end
					end
					s.met = t - t0 >= time + 0.2
				end
			end
		end,
		-- (a gate of light, and rank after rank out of it)
		gate = function(d, I)
			local left = d.left or 5
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local side = sideOf(I.dir)
			local w = (d.width or 15) * 0.95
			local parts = {}
			local tall = 15
			for s = -1, 1, 2 do
				-- (two pillars, each of three stones, a point on top)
				for j = 0, 2 do
					local p = deep(I, V(2.6 - j * 0.4, tall / 3 + 0.4, 2.6 - j * 0.4), stood(g + side * s * w - UP * tall, tall / 3, V(0, 0, 0), 0), left, "double", 0.4)
					K.tween(p, 0.4, { CFrame = F(g + side * s * w + UP * (tall / 3 * (j + 0.5))) }, Enum.EasingStyle.Back, nil, 0.05 * j)
					table.insert(parts, p)
				end
				table.insert(parts, T.made(I, V(1.4, 5, 1.4), stood(g + side * s * w + UP * tall, 5, V(0, 0, 0), 0), left, "spire"))
			end
			-- (an arch from one to the other)
			for i = 1, 11 do
				local a, b = pi * (i - 1) / 11, pi * i / 11
				table.insert(parts, T.bar(g + side * math.cos(a) * w + UP * (tall - 1 + sin(a) * 6), g + side * math.cos(b) * w + UP * (tall - 1 + sin(b) * 6), 0.8, P.hue, left, NEON))
			end
			local rays = {}
			for i = 1, if X.low then 6 else 13 do
				local x = (i / (if X.low then 7 else 14)) * 2 - 1
				local p = T.bar(g + side * x * w, g + side * x * w + UP * (tall + 4 * (1 - x * x)), 0.22, P.hot, left, NEON, 0.35)
				table.insert(parts, p)
				table.insert(rays, p)
			end
			T.stand(d, "gate", parts, left, function(_s, _dt, t)
				for i, p in rays do
					p.Transparency = 0.45 + 0.35 * sin(t * 5 + i * 1.7)
				end
			end)
			X.ring(P, g, w * 1.3)
			K.pillar(g, 6, 44, I.pal.glow, 0.7)
			K.landSound(I, I.at, 0.8)
		end,
		rank = function(d, I)
			local time = d.time or 1.4
			local len = (I.to - I.at).Magnitude
			local side = sideOf(I.dir)
			local w = d.width or 15
			local many = if (d.of or 1) > 1 then (if X.low then 6 else 9) else (if X.low then 3 else 4)
			local OFF, list = {}, {}
			for i = 1, many do
				local x = (i - 0.5) / many * 2 - 1
				OFF[i] = side * x * w * 0.92 - I.dir * (3 * math.abs(x))
				list[i] = { at = I.at + side * x * min(w, 12) * 0.8, kind = kin(d, if (d.of or 1) > 1 and i % 3 == 0 then "rider" else "knight") }
			end
			local path = lane(I.at, I.dir, len, time, 0)
			crew(d, I, "rank" .. tostring(d.k or 1), list, time + 1.2, function(s, t)
				for i, b in s.crew do
					if t < time then
						b:go(path(t + 0.25, OFF[i]), I.dir)
					elseif not s.met then
						b:strike(I.to + I.dir * 5)
					end
				end
				s.met = t >= time
			end)
			trail(K.lookOf(I), I.ground(I.at), I.ground(I.to), w * 0.7, time)
			X.ring(K.lookOf(I), I.ground(I.at), w * 0.8)
			K.sound("cast", I.at, 0.6, 0.8)
		end,
		salute = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			-- (all their weapons go up at once: a wood of blades over the whole field)
			local n = if X.low then 10 else 24
			local parts = {}
			for i = 1, n do
				local foot = over(g, I.radius, n, i)
				local tall = 8 + (i % 4) * 2.5
				local p = deep(I, V(1.3, tall, 0.7), stood(foot - UP * tall, tall, round(i) * 0.08, 0), 2.2, if i % 3 == 0 then "spire" else "fang", 0.45)
				K.tween(p, 0.22, { CFrame = stood(foot + UP * 1.5, tall, round(i) * 0.08, 0) }, Enum.EasingStyle.Back, nil, 0.008 * i)
				K.tween(p, 0.5, { Transparency = 1 }, nil, nil, 1.5)
				table.insert(parts, p)
			end
			T.stand(d, "blades", parts, 2.1)
			K.pillar(g, 7, 56, I.pal.glow, 0.9)
			for i, at in I.healed do
				if i <= 5 then
					X.ring(P, I.ground(at), 4)
					K.pillar(I.ground(at), 1.6, 14, I.pal.core, 0.6)
				end
			end
			T.land(I, I.at, I.radius, 1 + 0.3 * (d.k or 1))
		end,
	}
	BODY.march = { plant = self_(3, 1), ride = self_(2.6, 0.7), form = self_(3, 0.9), gate = self_(3, 1), charge = M.hand(0.9), join = self_(2.4, 0.6) }
	BEAT["march.form"] = function(I, _d, _R, W)
		if I.slot == "G" then
			HOW.wait(I, HOW.feet(I, I.at), W * 1.2, 1.4)
		end
	end
	BEAT["march.plant"] = function(I, _d, R)
		HOW.wait(I, HOW.feet(I, I.at), min(R, 30), 1.2)
	end
	BEAT["march.gate"] = function(I, _d, _R, _W, left)
		HOW.gate(I, HOW.feet(I, I.at), 16)
		HOW.due(I, left * 0.5, 16)
	end
	BEAT["march.rank"] = function(I, d, _R, W)
		HOW.lane(I, HOW.feet(I, I.at), I.dir, (I.to - I.at).Magnitude, W, { quick = true, run = d.time or 1.4 })
	end
	BEAT["march.charge"] = function(I, d, _R, W)
		if I.slot == "G" then
			HOW.lane(I, HOW.feet(I, I.at), I.dir, (I.to - I.at).Magnitude, W, { quick = true, run = d.time or 1.2 })
		end
	end
	BEAT["squire.charge"] = BEAT["march.charge"]
end
