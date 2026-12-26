--[[
	A MOVE'S OWN SIGN (BitLeveling, client): the moves everybody presses, each drawn as itself.

	client/FxHands gives a class its way with a shape and client/PlayFx plays a move's beats; two moves of
	one class that share a shape still looked like each other. Here the most used ones (each class's own
	bar at the first rank, and its ultimates at the last) say four things of their own:

		wind(P, t)      drawn back: over the class's wind-up, or in the frame the key goes down when the
		                move has no cast of its own (FxHands.press)
		shape(P, list, wait, C)   the move itself, in place of its shape's
		blow(P, at, k)  as it lands, in place of the class's last touches
		beat[ev](P, d, I, K)      one beat of its play; true: that was all of it, PlayFx adds nothing

	Built from client/FxPieces only, so all of it is pooled, capped, lighter on Low and for others. Nothing
	here hits anybody: when and how wide a move lands is the server's (server/HunterLive).
]]
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local FxMoves = require(script.Parent:WaitForChild("FxMoves"))
local FxSigns = {}
local X: any = FxPieces
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STEEL, STONE = Color3.fromRGB(120, 128, 146), Color3.fromRGB(104, 94, 86)
local cos, sin, pi, max, min, clamp = math.cos, math.sin, math.pi, math.max, math.min, math.clamp
local later, flat, round, onFloor, head = X.later, X.flat, X.round, X.onFloor, FxMoves.head
local M_ = Enum.Material

local function fx(): any
	return require((script.Parent :: any).CombatFx)
end
-- the hit, in your hands: the view knocked along it. Yours only
local function kick(P: any, k: number, dir: Vector3?)
	if P.me then
		fx().shake(k)
		if dir then
			fx().nudge(dir, k * 4)
		end
	end
end
local function across(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
local function turned(d: Vector3, a: number): Vector3
	return V(d.X * cos(a) - d.Z * sin(a), 0, d.X * sin(a) + d.Z * cos(a))
end
local function out(k: number): number
	return 1 - (1 - k) ^ 3
end
local function me(P: any): () -> Vector3
	return function()
		local ok, at = pcall(P.I.caster)
		return if ok and at then at else P.at
	end
end
-- whoever stands there, wherever they go next
local function over(at: Vector3): () -> Vector3
	local m = X.foes({ at }, 1)[1]
	return function()
		local ok, p = pcall(function()
			return (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")).Position
		end)
		return if m and ok and p then p else at
	end
end
-- a faceted shape where they can be built, else the nearest plain one
local function gem(P: any, name: string, plain: any, props: any, life: number, f: (any, number) -> ())
	local gems = fx().gems()
	props.Gem = if gems then name else nil
	X.part(P, if gems then nil else plain, props, life, f)
end
-- lines from point to point of a star of n, every `step`th joined
local function star(P: any, at: Vector3, R: number, n: number, step: number, life: number, o: any?)
	o = o or {}
	local g = if o.air then at else onFloor(P, at, 0.14)
	for i = 0, n - 1 do
		local a, b = i / n * 2 * pi + (o.turn or 0), (i + step) / n * 2 * pi + (o.turn or 0)
		X.line(P, g + round(a) * R, g + round(b) * R, o.w or 0.22, o.w or 0.22, life, { t0 = (o.t0 or 0) + i * 0.02, grow = true, linger = true, color = o.color or P.hot, color1 = o.color1 or P.hue, bright = 5 })
	end
end

-- ══ what stays with somebody and goes one by one: lights, veils, slabs, knives ══
-- one record for each cast that is still going: k (how many are left), at, done
local held: { [any]: any } = {}
local function hold(d: any, left: number): any
	local h = { k = tonumber(d.k) or 1, untilT = os.clock() + left + 1 }
	held[d.n] = h
	for n, x in held do
		if os.clock() > x.untilT then
			held[n] = nil
		end
	end
	return h
end
local function letGo(d: any): any
	local h = held[d.n]
	if h then
		h.done = true
	end
	return h
end
-- o: R, h, turns, life, size, gem, plain, color, mat, tr, lay (CFrame on top), edge (a lit rim), tail, rise
local function circle(P: any, h: any, at: () -> Vector3, n: number, o: any)
	local life = o.life
	for i = 1, n do
		local gone: number? = nil
		local a0 = i / n * 2 * pi + (o.off or 0)
		local function where(t: number): (Vector3, number, number)
			local come = out(clamp((t - (i - 1) * 0.05) / 0.24, 0, 1))
			local leave = if gone then clamp((t - (gone :: number)) / 0.22, 0, 1) else clamp((t - life + 0.25) / 0.25, 0, 1)
			local a = a0 + t * (o.turns or 0.3) * 2 * pi
			local r = o.R * (0.3 + 0.7 * come) + leave * 1.6
			local y = (o.h or 0) + sin(t * 2 + i * 1.7) * 0.14 - (if o.rise then (1 - come) * 3 else 0)
			return at() + round(a) * r + UP * y, a, if come < 1 then come else 1 - leave
		end
		local function step(p: any, k: number, tr: number)
			local t = k * life
			if not gone and (h.done or i > (h.k or n)) then
				gone = t
			end
			local spot, a, seen = where(t)
			local d = round(a)
			p.CFrame = CFrame.lookAt(spot, spot + d) * (o.lay or F())
			p.Transparency = tr + (1 - tr) * (1 - clamp(seen, 0, 1))
		end
		-- (one you see through starts just in sight, or nobody asks whether it is a board: client/FxFigure.wide)
		gem(P, o.gem or "double", o.plain, { Name = "Kept", Size = o.size, CFrame = F(at()), Color = o.color or P.hot, Material = o.mat or M_.Neon, Transparency = if o.tr then 0.9 else 1 }, life, function(p, k)
			step(p, k, o.tr or 0)
		end)
		if o.edge then
			X.part(P, nil, { Name = "Edge", Size = o.edge, CFrame = F(at()), Color = P.hue, Transparency = 1 }, life, function(p, k)
				step(p, k, 0)
				p.CFrame *= o.edgeAt
			end)
		end
		if o.tail and not P.low then
			X.tail(P, function(t: number): Vector3
				return (where(t))
			end, min(life, o.tailLife or life), { w = o.tail, lag = 0.2, color = P.hot, color1 = P.hue, tr = 0.15 })
		end
	end
end
-- a shield carried from a to b in front of whoever pushes it, and the air it pushes
local function ram(P: any, a: Vector3, b: Vector3, size: number, time: number, t0: number?, lean: number?)
	local d = flat(b - a)
	later(t0, function()
		local life = time + 0.22
		local function seat(k: number): (CFrame, number)
			local t = k * life
			local u = clamp(t / time, 0, 1)
			local gone = clamp((t - time - 0.06) / 0.16, 0, 1)
			local at = a:Lerp(b, 1 - (1 - u) ^ 2)
			return CFrame.lookAt(at, at + d) * A(0, 0, lean or 0), gone
		end
		X.part(P, nil, { Name = "Plate", Size = V(size * 0.82, size * 1.3, 0.3), CFrame = F(a), Color = STEEL:Lerp(P.dark, 0.35), Material = M_.Metal }, life, function(p, k)
			local cf, gone = seat(k)
			p.CFrame, p.Transparency = cf, 0.05 + 0.95 * gone
		end)
		for _, e in { { V(size * 0.9, 0.16, 0.36), V(0, size * 0.65, 0) }, { V(size * 0.9, 0.16, 0.36), V(0, -size * 0.65, 0) }, { V(0.16, size * 1.36, 0.36), V(size * 0.42, 0, 0) }, { V(0.16, size * 1.36, 0.36), V(-size * 0.42, 0, 0) } } do
			X.part(P, nil, { Name = "Edge", Size = e[1], CFrame = F(a), Color = P.hot:Lerp(P.hue, 0.3) }, life, function(p, k)
				local cf, gone = seat(k)
				p.CFrame, p.Transparency = cf * F(e[2]), gone
			end)
		end
		for i = 1, X.count(P, 5, 2) do
			local side = across(d) * (i - 3) * size * 0.2 + UP * ((i % 3) - 1) * size * 0.35
			X.line(P, a + side - d * 0.6, b + side - d * 0.4, 0.02, 0.26, time + 0.12, { grow = true, fold = true, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end)
end
-- three small lights round a head: it is dazed
local function dazed(P: any, at: Vector3, life: number)
	local who = over(at)
	X.satellites(P, function()
		return who() + UP * 3.1
	end, 3, { kind = "line", life = life, R = 1.3, turns = 1.5, size = 1.8 })
end

local S: { [string]: any } = {}
FxSigns.BY = S

-- ══ FIGHTER ══
-- the hilt, straight in: no floor broken, one ring punched through them, and they see stars
S.pommel_jab = {
	wind = function(P, t)
		local h = head(P)
		for i = 1, 3 do
			X.frame(P, h - P.dir * (0.3 + i * 0.75), 0.5 + i * 0.34, { n = 8, life = t * 0.95, t0 = t * 0.1 * (3 - i), normal = P.dir, w = 0.09, color = if i == 1 then P.hot else P.hue })
		end
	end,
	shape = function(P, list, wait)
		local to = list[1] or P.to
		local d = flat(to - P.at)
		local from = head(P) - d * 1.4
		X.smear(P, from, to - d * 0.4, { t0 = max(0, wait - 0.05), n = 6, w = 0.45, bend = Vector3.zero, life = 0.16 })
		later(wait, function()
			local at = to + UP * 0.3
			X.core(P, at, 2.3, { rays = 0.75 })
			X.frame(P, at, 2.5, { n = 8, life = 0.34, normal = d, w = 0.2, color = P.hot, spin = 0.4 })
			X.frame(P, at + d * 2.4, 1.6, { n = 8, life = 0.4, normal = d, w = 0.13, t0 = 0.05, spin = -0.4 })
			X.sparks(P, at + d * 0.6, 4.5, { dir = d + UP * 0.15, spread = 20, n = 26 * P.q })
			for i = -1, 1 do
				X.line(P, at + d, at + d * (5 + (1 - math.abs(i)) * 2) + across(d) * i * 1.5 + UP * 0.2, 0.55, 0.03, 0.26, { grow = true, fold = true, bright = 5 })
			end
			X.dust(P, to + d * 2, 2.6, { n = 5 })
			dazed(P, to, 1.2)
			kick(P, 0.2, d)
		end)
	end,
}
-- the ground leaves under you; every step after it leaves a mark
S.swift_feet = {
	wind = function(P, t)
		local f = onFloor(P, P.at, 0.3)
		for i = 1, 2 do
			X.tail(P, function(s: number): Vector3
				local k = s / t
				return f + round(i * pi + k * 7) * (2.6 - k * 1.9) + UP * k * 1.4
			end, t, { w = 0.4, lag = 0.14 })
		end
	end,
	shape = function(P, _, wait)
		later(wait, function()
			local d = flat(P.dir)
			local g = onFloor(P, P.at, 0.16)
			-- (three heads of an arrow along the floor, one after another: go)
			for i = 0, 2 do
				local tip = g + d * (3 + i * 2.9)
				for _, k in { -1, 1 } do
					X.line(P, tip, tip - d * 1.9 + across(d) * k * (1.9 - i * 0.25), 0.6, 0.08, 0.6, { t0 = i * 0.06, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 6 })
				end
			end
			for i = 1, X.count(P, 7, 4) do
				local off = across(d) * ((i % 5) - 2) * 0.65 + UP * ((i % 4) * 0.8 - 1.2)
				X.line(P, P.at + off - d * 0.6, P.at + off - d * (6 + (i % 3) * 1.8), 0.28, 0.01, 0.34, { t0 = i * 0.012, grow = true, fold = true, bright = 5 })
			end
			X.dust(P, P.at - d * 1.6, 3.4, { n = 8 })
			X.ring(P, P.at, 3.4)
			X.clones(P, 2, { life = 0.35, every = 0.06 })
			kick(P, 0.12, -d)
			-- (and each step of it, while they run)
			local where, was = me(P), P.at
			for i = 1, 9 do
				later(0.25 + i * 0.3, function()
					local now = where()
					local go = V(now.X - was.X, 0, now.Z - was.Z)
					if go.Magnitude > 2 then
						local way = go.Unit
						local foot = V(now.X, now.Y - 2.85, now.Z) + across(way) * (if i % 2 == 0 then 0.5 else -0.5)
						for _, k in { -1, 1 } do
							X.line(P, foot, foot - way * 2.4 + across(way) * k * 0.9 + UP * 0.5, 0.26, 0.02, 0.3, { grow = true, fold = true, tr = 0.15 })
						end
					end
					was = now
				end)
			end
		end)
	end,
}
-- the whole floor jumps: a wall of it runs out as far as it reaches
S.slam = {
	wind = function(P, t)
		X.build(P, function()
			return head(P)
		end, t, { kind = "rock", n = 6, high = 2.6, R = 3.4, rings = false })
	end,
	blow = function(P, at)
		X.shockwall(P, at, P.R * 1.05, { h = 1.5 })
		X.shockwall(P, at, P.R * 0.6, { h = 0.8, t0 = 0.1 })
		X.dust(P, at, P.R * 0.7, { n = 7, t0 = 0.05 })
		kick(P, 0.34, -UP)
	end,
}
-- the blade kept turning about them; what comes in goes back along two crossed cuts
S.steady_feet = {
	wind = function(P, t)
		-- (the flat of it brought across, low to high)
		local c = P.at + UP * 0.7 + P.dir * 1.8
		for i = 0, 2 do
			local a = -0.7 + i * 0.6
			local w = P.right * cos(a) + UP * sin(a)
			X.line(P, c - w * 2.4, c + w * 2.4, 0.1, 0.42, t * 0.7, { t0 = t * 0.17 * i, grow = true, bright = 6 })
		end
	end,
	beat = {
		set = function(P, d, I)
			local h = hold(d, 2)
			local where = me(P)
			local left = tonumber(d.left) or 1.2
			for i = 0, 1 do
				X.tail(P, function(t: number): Vector3
					local r = if h.done then 0.4 else 2.5
					local a = i * pi + t * 9
					return where() + round(a) * r + UP * (0.5 + sin(a) * 0.9)
				end, left, { w = 0.62, lag = 0.2, bright = 6 })
			end
			X.ring(P, P.at, 3)
			X.seal(P, P.at, 2.6, left, { draw = 0.08, figure = "fighter" })
			local _ = I
			return true
		end,
		took = function(P, _d, I)
			X.core(P, I.at + UP * 0.6 + P.dir, 2.6, { rays = 1 })
			X.sparks(P, I.at + UP * 0.6 + P.dir, 5, { n = 24 * P.q })
			X.ring(P, I.at + P.dir, 2.6, { up = true, normal = P.dir, lift = 0, t0 = 0 })
			kick(P, 0.2, -P.dir)
			return true
		end,
		answer = function(P, d, I, K)
			letGo(d)
			local at = I.to + UP * 0.5
			local way = flat(I.to - I.at)
			X.smear(P, I.at + UP * 0.6, at, { n = 10, w = 0.7, bend = across(way) * 2 })
			for _, k in { -1, 1 } do
				X.cut(P, at, (across(way) * k + UP * 0.8).Unit, 5.2, 0.6, 0.42, { t0 = if k > 0 then 0.05 else 0 })
			end
			X.sparks(P, at, 7, { dir = way + UP * 0.2, spread = 26, n = 40 * P.q })
			K.land(I, I.to, I.radius, 1.3)
			K.landSound(I, I.to, 0.6)
			kick(P, 0.3, way)
			return true
		end,
		spent = function(P, d, I)
			letGo(d)
			X.cut(P, I.at + P.dir * 3 + UP * 0.6, (across(P.dir) + UP * 0.25).Unit, 3.2, 0.22, 0.22)
			return true
		end,
	},
}
-- held: the floor comes loose a ring at a time and each stage is felt; let go, it goes down together
local function stages(P: any, d: any, f: (number, Vector3, number) -> ())
	local h = hold(d, 6)
	local where = me(P)
	local time = tonumber(d.hold) or 1.2
	for s = 1, 3 do
		later(if s == 1 then 0 else time * (s - 1) / 2.2, function()
			if not h.done then
				f(s, where(), time / 2.2)
				if s > 1 then
					kick(P, 0.05 + s * 0.03)
				end
			end
		end)
	end
end
S.street_breaker = {
	wind = function(P, t)
		X.dust(P, P.at, 4, { n = 6, inward = true, life = t + 0.2 })
	end,
	beat = {
		hold = function(P, d)
			stages(P, d, function(s, at, gap)
				X.ring(P, at, 2.4 + s * 1.7, { inward = true, life = gap * 0.9 })
				X.spikes(P, at, 2 + s * 1.5, "stone", { rings = { { 1, 4 + s * 2, 0.5 + s * 0.2 } }, life = 0.5 + gap })
				X.litter(P, at, 1.6 + s, { life = 0.7 })
				for i = 1, X.count(P, 2 + s * 2, 2) do
					local g = onFloor(P, at, 0.2) + round(i * 2.4 + s) * (1.6 + s * 0.8)
					X.missile(P, g, g + UP * (2 + s * 1.3), gap, "rock", { size = 0.35 + s * 0.12 })
				end
			end)
			return true
		end,
		loose = function(P, d, I, K)
			letGo(d)
			local s = tonumber(d.stage) or 1
			local g = onFloor(P, I.at, 0)
			-- (three cracks of it, wide apart, so there is floor left to see them on)
			for i = 1, 3 do
				local way = turned(P.dir, (i - 1) * 2.1 + 0.5)
				X.split(P, g + way * 2, g + way * I.radius * 0.95, { w = 0.5 + s * 0.12, life = 0.8 })
			end
			X.shockwall(P, g, I.radius * 1.05, { h = 0.7 + s * 0.6 })
			K.land(I, I.at, I.radius, s * 0.6)
			K.landSound(I, I.at, 0.6)
			kick(P, 0.12 + s * 0.1, -UP)
			return true
		end,
	},
}

-- ══ MAGE ══
-- a crystal cut in the hand; it breaks on them into three
S.crystal_magic_shard = {
	wind = function(P, t)
		local h = head(P)
		X.frame(P, h, 1.5, { n = 3, life = t, normal = P.dir, w = 0.1, spin = 1.6, color = P.hot })
		X.frame(P, h, 1.05, { n = 6, life = t * 0.8, normal = P.dir, w = 0.08, spin = -1.4, t0 = t * 0.2 })
	end,
	beat = {
		fork = function(P, d, I, K)
			local at = I.at
			X.frame(P, at + UP * 0.4, 2.6, { n = 6, life = 0.5, normal = P.dir, w = 0.16, color = P.hot, spin = 1.2 })
			X.frame(P, at + UP * 0.4, 1.6, { n = 3, life = 0.42, normal = P.dir, w = 0.12, spin = -1.2 })
			for i, l in d.lines or {} do
				local a, b = K.v3(l[1]) + UP, K.v3(l[2]) + UP
				local near = a + (b - a).Unit * min(18, (b - a).Magnitude)
				X.missile(P, a, near, 0.16, "shard", { size = 0.9 })
				X.line(P, a, near, 0.5, 0.04, 0.32, { t0 = 0.02 * i, grow = true, fold = true, bright = 6 })
				later(0.16, function()
					X.core(P, near, 1.5, { rays = 0.6 })
					X.spikes(P, near, 1.8, "crystal", { rings = { { 0.6, 4, 0.8 } }, life = 0.9 })
				end)
			end
			K.impactBeat(I, at, 1)
			kick(P, 0.14, P.dir)
			return true
		end,
	},
}
-- a door under you, a door under them, and two streams that pass each other
S.ley_step = {
	wind = function(P, t)
		local to = P.targets[1] or P.to
		X.seal(P, to, 2.4, t + 0.1, { draw = t * 0.6, figure = "mage" })
		X.line(P, P.at, to, 0.03, 0.1, t, { grow = true, bend = UP * 1.6, tr = 0.3 })
	end,
	beat = {
		change = function(P, _d, I)
			local a, b = I.at, I.to
			local way = b - a
			local side = across(flat(way))
			local bow = min(4.5, 1.5 + way.Magnitude * 0.3)
			for i, k in { 1, -1 } do
				local from, to = if i == 1 then a else b, if i == 1 then b else a
				X.tail(P, function(t: number): Vector3
					local u = out(min(1, t / 0.22))
					return from:Lerp(to, u) + side * k * sin(u * pi) * bow + UP * 0.6
				end, 0.26, { w = 0.95, lag = 0.16, bright = 6 })
				-- (the door: six-sided, standing, and what it drew on the floor stays a while)
				X.frame(P, from + UP * 0.4, 3.1, { n = 6, life = 0.55, normal = flat(way), w = 0.16, spin = k * 1.4, color = P.hot })
				X.core(P, from + UP * 0.4, 1.9, { rays = 0.8, t0 = if i == 1 then 0 else 0.16 })
				X.ring(P, from, 3.6, { inward = i == 1, t0 = if i == 1 then 0 else 0.14 })
				X.seal(P, from, 2.6, 1.3, { figure = "mage", draw = 0.1 })
			end
			X.clones(P, 2, { life = 0.35, color = P.hue })
			X.spikes(P, b, 3, "crystal", { rings = { { 0.8, 5, 0.6 } }, t0 = 0.18, life = 0.8 })
			X.sparks(P, b + UP * 0.6, 4, { t0 = 0.16, n = 16 * P.q })
			kick(P, 0.18, flat(way))
			return true
		end,
	},
}
-- a beat at a time, a snowflake growing: the ring shuts on your feet, you press, it opens wider
S.frost_nova = {
	wind = function(P, t)
		X.ring(P, P.at, 3.4, { inward = true, life = t })
		star(P, P.at, 1.7, 6, 3, t, { w = 0.12 })
	end,
	beat = {
		beats = function(P, d)
			local where, from = me(P), P.at
			local L = table.clone(P)
			L.shift = function(): Vector3
				return where() - from
			end
			local time = tonumber(d.time) or 0.6
			for k = 1, tonumber(d.k) or 3 do
				later((k - 1) * time, function()
					X.ring(L, from, 4.4, { inward = true, life = time })
				end)
			end
			return true
		end,
		beat = function(P, d, I)
			local k = tonumber(d.k) or 1
			local R = I.radius * 0.92
			local g = onFloor(P, I.at, 0.16)
			local arms = 6
			for i = 1, arms do
				local w = round(i / arms * 2 * pi + 0.2)
				X.line(P, g, g + w * R, 0.5, 0.06, 1.1 + k * 0.2, { grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 5 })
				if not P.low and i % 2 == k % 2 then
					for _, s in { -1, 1 } do
						local from = g + w * R * 0.55
						X.line(P, from, from + turned(w, s * 0.9) * R * 0.3, 0.3, 0.04, 1 + k * 0.2, { t0 = 0.05, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 4 })
					end
				end
			end
			X.spikes(P, I.at, R * (0.5 + k * 0.16), "ice", { rings = { { 1, 6 + k * 2, 0.5 + k * 0.2 } }, life = 0.9 + k * 0.3 })
			kick(P, 0.08 + k * 0.05 + (if d.good then 0.05 else 0), -UP)
			return false
		end,
	},
}
-- two lights, and each is worth one blow
S.glimmer_ward = {
	wind = function(P, t)
		X.frame(P, P.at + UP * 0.5 + P.dir * 1.8, 1.9, { n = 6, life = t, normal = P.dir, w = 0.12, spin = 1.2, color = P.hot })
	end,
	beat = {
		plates = function(P, d)
			local left = tonumber(d.left) or 9
			local h = hold(d, left)
			circle(P, h, me(P), tonumber(d.k) or 2, { life = left, R = 2.9, h = 0.7, turns = 0.42, gem = "double", plain = Enum.PartType.Ball, size = V(0.85, 1.7, 0.85), color = P.hot:Lerp(WHITE, 0.35), tail = 0.62 })
			X.core(P, P.at + UP * 0.6, 2.4, { soft = true })
			for i = 0, 1 do
				X.frame(P, P.at + UP * (0.2 + i * 1.3), 3 - i * 0.7, { n = 6, life = 0.6, normal = UP, w = 0.13, t0 = i * 0.07, spin = if i == 0 then 1.4 else -1.4, color = if i == 0 then P.hue else P.hot })
			end
			X.ring(P, P.at, 3.6)
			X.seal(P, P.at, 2.6, 1.2, { figure = "mage", draw = 0.14 })
			kick(P, 0.08)
			return true
		end,
		plate = function(P, d, I)
			local h = held[d.n]
			if h then
				h.k = tonumber(d.k) or 0
			end
			X.frame(P, I.at + UP * 0.5 + P.dir * 1.6, 2.6, { n = 6, life = 0.34, normal = P.dir, w = 0.2, color = WHITE, spin = 0.6 })
			X.core(P, I.at + UP * 0.5 + P.dir * 1.6, 2, { rays = 0.7 })
			kick(P, 0.16, -P.dir)
			return true
		end,
		fly = function(P, _d, I)
			local way = I.to - I.at
			X.missile(P, I.at + UP, I.to + UP * 0.5, 0.14, "shard", { size = 1.3 })
			X.line(P, I.at + UP, I.to + UP * 0.5, 0.06, 0.5, 0.3, { grow = true, fold = true, bright = 7 })
			later(0.14, function()
				X.core(P, I.to + UP * 0.5, 2.6, { rays = 0.9 })
				X.spikes(P, I.to, 2.6, "crystal", { rings = { { 0.7, 5, 0.8 } }, life = 0.8 })
				kick(P, 0.18, flat(way))
			end)
			return true
		end,
	},
}
-- you are the star: it is drawn over you, it falls, and it is left burning on the floor
S.little_star = {
	wind = function(P, t)
		star(P, P.at + UP * 5.2, 2.2, 5, 2, t + 0.1, { w = 0.18, air = true })
	end,
	beat = {
		up = function(P, d, I)
			local time = tonumber(d.time) or 1
			X.line(P, onFloor(P, I.at, 0.3), I.at + UP * 32, 0.9, 0.04, 0.5, { grow = true, fold = true, bright = 6 })
			X.ring(P, I.at, 5)
			X.dust(P, I.at, 4, { n = 6 })
			X.satellites(P, me(P), 3, { kind = "line", life = time, R = 1.6, turns = 2 })
			kick(P, 0.12, UP)
			return true
		end,
		crash = function(P, _d, I)
			star(P, I.at, I.radius * 0.8, 5, 2, 1.7, { w = 0.55 })
			star(P, I.at, I.radius * 0.8, 5, 1, 1.4, { w = 0.2, t0 = 0.1 })
			kick(P, 0.4, -UP)
			return false
		end,
	},
}

-- ══ ASSASSIN ══
-- one knife, in: and three more hang over them until it is paid
S.knife_dance_first_knife = {
	wind = function(P, t)
		local h = head(P)
		X.satellites(P, function()
			return h
		end, 3, { kind = "knife", life = t, R = 0.9, turns = 2.2, size = 0.8 })
	end,
	beat = {
		brand = function(P, d, I)
			local left = (tonumber(d.left) or 6) + 0.3
			local h = hold(d, left)
			local who = over(I.to)
			h.k = 3
			local way = flat(I.to - I.at)
			X.missile(P, head(P), I.to + UP * 0.4, 0.1, "knife", { size = 1.5 })
			later(0.1, function()
				X.cut(P, I.to + UP * 0.4, (across(way) + UP * 0.9).Unit, 2.8, 0.3, 0.26)
				X.core(P, I.to + UP * 0.4, 1.7, { rays = 0.7 })
				X.sparks(P, I.to + UP * 0.4, 3, { dir = way + UP * 0.3, spread = 24, n = 14 * P.q })
				kick(P, 0.13, way)
			end)
			-- (points down over its head, closing in with every blow)
			circle(P, h, function()
				return who() + UP * (5.2 - (h.deep or 0) * 0.22)
			end, 3, { life = left, R = 1.5, turns = 0.35, gem = "fang", plain = Enum.PartType.Wedge, size = V(0.34, 1.9, 0.34), color = P.deep:Lerp(P.hue, 0.45), mat = M_.SmoothPlastic, lay = A(-0.5, 0, 0) * A(pi, 0, 0), edge = V(0.09, 1.5, 0.09), edgeAt = A(-0.5, 0, 0) * F(0, 0, -0.2) })
			return true
		end,
		stack = function(P, d, I)
			local h = held[d.n]
			local k = tonumber(d.k) or 1
			if h then
				h.deep = k
			end
			X.cut(P, I.at + UP * 0.4, (P.right + UP * (if k % 2 == 0 then 0.9 else -0.9)).Unit, 1.6 + k * 0.2, 0.16, 0.18)
			return true
		end,
		cash = function(P, d, I, K)
			letGo(d)
			local at = I.at + UP * 0.5
			for i = 0, 2 do
				local w = (round(i * 2.1 + 0.4) + UP * (0.9 - i * 0.5)).Unit
				X.line(P, at + w * 6.5, at - w * 1.5, 0.04, 0.5, 0.26, { t0 = i * 0.045, grow = true, fold = true, bright = 7 })
				X.cut(P, at, w, 3.4 + (tonumber(d.k) or 0) * 0.15, 0.34, 0.34, { t0 = 0.03 + i * 0.045 })
			end
			later(0.14, function()
				K.land(I, I.at, I.radius, 0.8 + (tonumber(d.k) or 0) * 0.15)
			end)
			K.landSound(I, I.at, 0.6)
			kick(P, 0.24)
			return true
		end,
	},
}
-- a step that isn't where they looked; shared by the three who know it, each with what they carry
local function lean(P: any, t: number)
	local f = onFloor(P, P.at, 0.35)
	for i = -1, 1 do
		X.line(P, f + P.right * i * 0.8 - P.dir * 3.4, f + P.right * i * 0.4, 0.03, 0.3, t, { t0 = t * 0.15 * (i + 1), grow = true, linger = true })
	end
end
S.side_step = {
	wind = function(P, t)
		lean(P, t)
		X.clones(P, 1, { t0 = t * 0.4, life = 0.3 })
	end,
	beat = {
		way = function(P, d, I, K)
			local dir = P.dir
			X.clones(P, 3, { life = 0.4, every = 0.05 })
			if d.way == "forward" then
				local at = I.at:Lerp(I.to, 0.6) + UP * 0.8
				X.smear(P, I.at + UP * 0.6, I.to + UP * 0.6, { n = 9, w = 0.6 })
				X.cut(P, at, (dir + UP * 0.12).Unit, max(4, (I.to - I.at).Magnitude * 0.5), 0.36, 0.34, { t0 = 0.05 })
				K.small(I, I.to)
			elseif d.way == "back" then
				X.airBlade(P, I.to + UP, I.at + dir * 9 + UP, 4.4, { tilt = 20 })
				X.dust(P, I.at, 2.6, { n = 5 })
			elseif d.way == "side" then
				for i = 0, 2 do
					local w = turned(dir, i * 2.1)
					X.cut(P, I.to + w * 2.4 + UP * (0.4 + i * 0.4), across(w), I.radius * 0.6, 0.3, 0.3, { t0 = i * 0.05 })
				end
			else
				-- (over the shoulder and straight down: the air opens first, then the floor)
				local at = I.at + dir * 5.5
				X.cut(P, at + UP * 2.4, (UP + dir * 0.35).Unit, 5, 0.5, 0.36)
				X.smear(P, at + UP * 8 - dir * 2, at - UP * 1.5, { n = 8, w = 0.55, bend = dir * 2 })
				later(0.2, function()
					local g = onFloor(P, at, 0)
					X.split(P, g - dir * 1.5, g + dir * 6, { w = 0.55, speed = 160 })
					K.land(I, at + dir * 1.5, 5, 1)
					K.landSound(I, at, 0.6)
				end)
			end
			later(if d.way == "still" or d.way == nil then 0.2 else 0.05, function()
				kick(P, 0.18, dir)
			end)
			return true
		end,
	},
}
-- five round you, points out; let go, each goes in from where it stood
S.hidden_blades = {
	wind = function(P, t)
		for i = 1, 3 do
			local a = P.at + round(i * 2.1) * 2.8 + UP * 0.5
			X.line(P, P.at + UP * 0.4, a, 0.02, 0.16, t, { t0 = i * 0.03, grow = true, linger = true })
		end
	end,
	beat = {
		circle = function(P, d, I)
			local left = (tonumber(d.left) or 8) + 0.2
			local h = hold(d, left)
			local n = tonumber(d.k) or 5
			h.R = I.radius * 0.55
			circle(P, h, me(P), n, { life = left, R = h.R, h = 0.5, turns = 0.55, gem = "fang", plain = Enum.PartType.Wedge, size = V(0.42, 2.5, 0.3), color = P.deep:Lerp(BLACK, 0.35), mat = M_.SmoothPlastic, lay = A(-pi / 2, 0, 0), edge = V(0.1, 0.1, 2.1), edgeAt = F(0, 0, 0), tail = 0.3, tailLife = 1.6 })
			for i = 1, n do
				local w = round(i / n * 2 * pi)
				X.cut(P, P.at + w * h.R + UP * 0.5, across(w), 1.5, 0.22, 0.24, { t0 = i * 0.03 })
			end
			kick(P, 0.07)
			return true
		end,
		loose = function(P, d, I, K)
			local h = letGo(d)
			local n = tonumber(d.k) or 5
			local R = h and h.R or 3.4
			for i = 1, n do
				later(i * 0.07, function()
					local from = I.at + round(i / n * 2 * pi) * R + UP * 0.6
					local to = I.to + UP * (0.2 + i % 3 * 0.5)
					local way = flat(to - from)
					X.missile(P, from, to, 0.09, "knife", { size = 1.5 })
					later(0.09, function()
						local last = i == n
						X.cut(P, to, (across(way) * (if i % 2 == 0 then 1 else -1) + UP * (0.3 + i % 3 * 0.5)).Unit, if last then 4.6 else 2.2, if last then 0.5 else 0.24, if last then 0.4 else 0.22)
						X.core(P, to, if last then 2.4 else 1.1, { rays = 0.6 })
						K.small(I, to)
						if last then
							K.land(I, I.to, 4, 0.7)
							K.landSound(I, I.to, 0.6)
						end
						kick(P, if last then 0.24 else 0.05, way)
					end)
				end)
			end
			return true
		end,
	},
}
-- three veils of dark hung round you; a blow tears one off, not you
S.shadow_cloak = {
	wind = function(P, t)
		X.ring(P, P.at, 3.6, { inward = true, life = t })
		X.dim(P, 0.3, t + 0.2)
	end,
	beat = {
		plates = function(P, d)
			local left = tonumber(d.left) or 9
			local h = hold(d, left)
			circle(P, h, me(P), tonumber(d.k) or 3, { life = left, R = 2.5, h = 0.1, turns = 0.2, gem = "slabA", plain = Enum.PartType.Wedge, size = V(1.9, 4.4, 0.16), color = P.deep:Lerp(BLACK, 0.55), mat = M_.SmoothPlastic, tr = 0.22, rise = true, edge = V(0.1, 4.2, 0.12), edgeAt = F(0.85, 0, 0) })
			for i = 1, X.count(P, 6, 3) do
				local w = round(i * 1.05)
				X.line(P, onFloor(P, P.at, 0.1) + w * 3.2, P.at + w * 0.5 + UP * 3.4, 0.6, 0.03, 0.5, { t0 = i * 0.02, grow = true, linger = true, bend = across(w) * 1.6, color = P.deep:Lerp(P.hue, 0.5), color1 = P.hue, bright = 3 })
			end
			X.clones(P, 2, { life = 0.4, color = P.dark })
			X.smoke(P, P.at, 3, 1.1)
			kick(P, 0.08)
			return true
		end,
		plate = function(P, d, I)
			local h = held[d.n]
			if h then
				h.k = tonumber(d.k) or 0
			end
			X.cut(P, I.at + P.dir * 1.6 + UP * 0.8, (P.right + UP * 1.4).Unit, 3.6, 0.4, 0.3)
			X.clones(P, 2, { life = 0.3, color = P.dark })
			kick(P, 0.16, -P.dir)
			return true
		end,
	},
}
-- four of you, each from its own side; the cuts hang there and all close with the last
S.shadow_frenzy = {
	wind = function(P, t)
		for i = 1, 2 do
			X.cut(P, P.at + UP * 0.6, (P.right * (if i == 1 then 1 else -1) + UP).Unit, 3, 0.18, t * 0.6, { t0 = t * 0.3 * i })
		end
	end,
	beat = {
		strike = function(P, d, I)
			local k = tonumber(d.k) or 0
			local at = I.at + P.dir * I.radius * 0.7 + UP * 0.6
			if k > 0 then
				local tilt = k * 0.8
				X.smear(P, I.at + UP * 0.5, at + P.dir * 2.5, { n = 6, w = 0.55 })
				X.cut(P, at, (across(P.dir) * cos(tilt) + UP * sin(tilt)).Unit, 3.6 + k * 0.35, 0.3 + k * 0.04, 0.3 + (4 - min(4, k)) * 0.16)
				kick(P, 0.05 + k * 0.03, P.dir)
				if k >= 4 then
					X.core(P, at, 3.4, { rays = 1 })
					X.ring(P, at, 4)
					X.sparks(P, at, 6, { n = 30 * P.q })
					X.shafts(P, at, 4.5, { alpha = 0.5 })
					kick(P, 0.3)
				end
			end
			return false
		end,
	},
}

-- ══ TANKER ══
-- the shield itself: straight in, then twice across, then all the way round
S.shield_shove = {
	wind = function(P, t)
		local a = P.at + P.dir * 2.4 + UP * 0.4
		ram(P, a + P.dir * 0.4, a - P.dir * 1.3, 2.3, t * 0.85)
	end,
	beat = {
		focus = function(P, d, I, K)
			local k = tonumber(d.k) or 1
			local dir = P.dir
			local reach = clamp((I.to - I.at).Magnitude, 5, 13)
			local from, to = I.at + dir * 1.6 + UP * 0.3, I.at + dir * reach + UP * 0.3
			if k == 1 then
				ram(P, from, to, 3.4, 0.13)
			elseif k == 2 then
				for i, s in { 1, -1 } do
					ram(P, from + across(dir) * s * 3.4, to - across(dir) * s * 1.6, 3, 0.12, (i - 1) * 0.07, s * 0.35)
				end
			else
				for i = 1, X.count(P, 6, 4) do
					local w = turned(dir, i * pi / 3)
					ram(P, I.at + w * 1.8, I.at + w * I.radius * 0.7, 2.6, 0.16, i * 0.02)
				end
				X.shockwall(P, I.at, I.radius, { h = 1 })
			end
			later(0.12, function()
				local at = if k == 3 then I.at else to
				if k < 3 then
					X.core(P, at, 2.2 + k * 0.4, { rays = 0.8 })
					for i = 0, 1 do
						X.ring(P, at + dir * i * 1.8, 3.4 - i * 0.9, { up = true, normal = dir, lift = 0, t0 = i * 0.05, life = 0.36 })
					end
					X.sparks(P, at, 5, { dir = dir + UP * 0.3, spread = 34, n = 24 * P.q })
					X.wave(P, onFloor(P, at, 0), dir, 5 + k * 2, 2.6, { h = 1.1, n = 4 })
					X.dust(P, at + dir * 2, 3.4, { n = 7 })
				else
					K.land(I, I.at, I.radius, 1.1)
				end
				K.landSound(I, at, 0.6)
				kick(P, 0.16 + k * 0.07, dir)
			end)
			return true
		end,
	},
}
S.brace_step = {
	wind = function(P, t)
		lean(P, t)
		X.plates(P, P.at + UP * 0.1, P.dir, 1, { life = t + 0.1, radius = 1.9, size = 2 })
	end,
	beat = {
		way = function(P, d, I, K)
			local dir = P.dir
			if d.way == "forward" then
				ram(P, I.at + dir * 1.8 + UP * 0.3, I.to + dir * 1.8 + UP * 0.3, 3.2, 0.2)
				X.wave(P, onFloor(P, I.at, 0), dir, max(5, (I.to - I.at).Magnitude), 2, { h = 0.9, n = 5, t0 = 0.06 })
				later(0.18, function()
					K.small(I, I.to)
					X.ring(P, I.to + dir * 2, 3, { up = true, normal = dir, lift = 0, t0 = 0 })
				end)
			elseif d.way == "back" then
				X.plates(P, I.at + UP * 0.2, dir, 3, { life = 0.8, radius = 1.6, size = 2.2 })
				X.dust(P, I.at, 3, { n = 6 })
			elseif d.way == "side" then
				X.plates(P, I.to + UP * 0.2, dir, 6, { life = 0.45, radius = 2.4, spread = 60, out = true, size = 1.9 })
				X.ring(P, I.to, I.radius * 0.9)
				X.shockwall(P, I.to, I.radius * 0.8, { h = 0.6 })
			else
				-- (the rim of it, straight down)
				local at = I.at + dir * 5.5
				local g = onFloor(P, at, 0)
				local life = 0.95
				X.part(P, nil, { Name = "Plate", Size = V(3, 4.6, 0.4), CFrame = F(at), Color = STEEL:Lerp(P.dark, 0.35), Material = M_.Metal }, life, function(p, k)
					local t = k * life
					local fall = clamp(t / 0.2, 0, 1) ^ 2
					p.CFrame = CFrame.lookAt(g, g + dir) * F(0, 9 * (1 - fall) + 1.4, 0) * A((1 - fall) * -0.8 - 0.14, 0, 0)
					p.Transparency = clamp((t - 0.7) / 0.25, 0, 1)
				end)
				X.smear(P, at + UP * 9 - dir * 2, g, { n = 7, w = 0.7, bend = dir * 1.6 })
				later(0.2, function()
					K.land(I, at, 5, 1)
					K.landSound(I, at, 0.6)
					X.wave(P, g, dir, 7, 2.6, { h = 1.3, n = 4 })
				end)
			end
			later(if d.way == "still" or d.way == nil then 0.2 else 0.1, function()
				kick(P, 0.24, if d.way == nil or d.way == "still" then -UP else dir)
			end)
			return true
		end,
	},
}
-- struck like a bell: every head comes round, and there is a line from each of them to you
S.provoke = {
	wind = function(P, t)
		X.frame(P, P.at + UP * 0.5 + P.dir * 1.7, 2.3, { n = 6, life = t, normal = P.dir, w = 0.24, color = P.hot })
		X.ring(P, P.at, 4.5, { inward = true, life = t })
	end,
	blow = function(P, at)
		X.core(P, P.at + UP * 0.6 + P.dir * 1.8, 2.8, { rays = 1 })
		for i = 0, 2 do
			X.ring(P, P.at + P.dir * 1.6 + UP, 3 + i * 2.6, { up = true, t0 = i * 0.08, lift = 0 })
		end
		local list = if #P.targets > 0 then P.targets else { at }
		for i = 1, min(#list, if P.low then 3 else 6) do
			X.line(P, list[i] + UP * 1.6, P.at + UP * 0.8, 0.5, 0.05, 0.8, { t0 = 0.14 + i * 0.03, grow = true, linger = true, bend = UP * 1.4, color = P.hue, color1 = P.hot, bright = 4 })
		end
		X.plates(P, P.at, P.dir, 6, { life = 1.4, radius = 2.7, spread = 60, follow = me(P), at = P.at, turns = 0.1, clear = 0.4 })
		kick(P, 0.26, -UP)
	end,
}
-- three slabs of the floor stand up and stay
S.thick_skin = {
	wind = function(P, t)
		X.litter(P, P.at, 2.6, { life = t + 0.3 })
		X.dust(P, P.at, 3.6, { n = 6, inward = true, life = t + 0.2 })
	end,
	beat = {
		plates = function(P, d)
			local left = tonumber(d.left) or 9
			local h = hold(d, left)
			circle(P, h, me(P), tonumber(d.k) or 3, { life = left, R = 2.9, h = 0, turns = 0.12, gem = "slabB", plain = Enum.PartType.CornerWedge, size = V(1.7, 3.8, 1.3), color = STONE:Lerp(P.hue, 0.18), mat = M_.Slate, rise = true, lay = A(0, 0.4, 0.06) })
			-- (and a lower piece leaning on each: broken stone, not a board)
			circle(P, h, me(P), tonumber(d.k) or 3, { life = left, R = 2.8, h = -0.7, turns = 0.12, off = 0.42, gem = "slabA", plain = Enum.PartType.CornerWedge, size = V(1.4, 2.5, 1.1), color = STONE:Lerp(P.hue, 0.1):Lerp(BLACK, 0.12), mat = M_.Slate, rise = true, lay = A(0, 2, -0.16) })
			X.ground(P, P.at, 3.8, { n = 0.7, life = 0.8 })
			X.ring(P, P.at, 4)
			kick(P, 0.2, UP)
			return true
		end,
		plate = function(P, d, I)
			local h = held[d.n]
			if h then
				h.k = tonumber(d.k) or 0
			end
			X.litter(P, I.at + P.dir * 2, 2.6, { life = 0.9 })
			X.sparks(P, I.at + P.dir * 2 + UP * 0.6, 4, { n = 16 * P.q })
			fx().debris(I.at + P.dir * 2 + UP, X.count(P, 4, 2), STONE, 6, 0.6)
			kick(P, 0.2, -P.dir)
			return true
		end,
	},
}
-- feet down: a ring of shields planted, and the floor under them answers every breath
S.stand_firm = {
	beat = {
		vow = function(P, d, I)
			local left = tonumber(d.left) or 8
			local g = onFloor(P, I.at, 0)
			X.smear(P, I.at + UP * 7, g + P.dir * 0.8, { n = 8, w = 0.8, bend = P.dir * 1.2 })
			X.core(P, g + UP * 0.8, 3.4, { rays = 0.9 })
			X.ground(P, g, 5, { n = 0.8, life = 1.6 })
			X.shockwall(P, g, 9, { h = 1.2 })
			X.ring(P, g, 8)
			X.spikes(P, g, 4.4, "plate", { rings = { { 1, 6, 1.1 } }, life = 2.4, t0 = 0.08 })
			X.seal(P, g, 5, min(left, 4), { figure = "tanker", draw = 0.2, thick = 1.4 })
			local where = me(P)
			for i = 1, 3 do
				later(i * 1.3, function()
					X.ring(P, where(), 5 - i * 0.6)
				end)
			end
			kick(P, 0.42, -UP)
			return true
		end,
	},
}

-- ══ RANGER ══
-- a bow of light drawn a stage at a time; let go, one line through all of it
S.sky_archery_light_arrow = {
	wind = function(P, t)
		local h = head(P)
		X.line(P, h - P.dir * 2.6, h + P.dir * 1.4, 0.03, 0.22, t, { grow = true, linger = true, bright = 6 })
	end,
	beat = {
		hold = function(P, d)
			stages(P, d, function(s, at, gap)
				local c = at + P.dir * (1.9 + s * 0.12) + UP * 0.7
				local tall = 1.9 + s * 0.75
				local hand = at - P.dir * (0.3 + s * 0.45) + UP * 0.7
				for _, k in { -1, 1 } do
					local tip = c + UP * k * tall - P.dir * (0.6 + s * 0.3)
					X.line(P, c, tip, 0.26 + s * 0.1, 0.05, gap + 0.12, { bend = P.dir * 0.7, linger = true, bright = 3 + s * 2 })
					X.line(P, tip, hand, 0.05, 0.05, gap + 0.12, { linger = true, tr = 0.2, bright = 3 })
				end
				X.line(P, hand, c + P.dir * 1.2, 0.05, 0.16 + s * 0.12, gap + 0.12, { linger = true, color = P.hot, color1 = WHITE, bright = 4 + s * 2 })
				X.ring(P, c, 0.8 + s * 0.5, { up = true, normal = P.dir, lift = 0, t0 = 0, life = 0.3 })
			end)
			return true
		end,
		loose = function(P, d, I, K)
			letGo(d)
			local s = tonumber(d.stage) or 1
			local a, b = I.at + UP * 0.9 + P.dir * 1.6, I.to + UP * 0.9
			local way = b - a
			local time = max(0.05, way.Magnitude / 170)
			X.missile(P, a, b, time, "arrow", { size = 1.1 + s * 0.45 })
			X.line(P, a, b, 0.05, 0.3 + s * 0.28, 0.32, { grow = true, fold = true, bright = 7 })
			X.line(P, a, b, 0.04, 0.12 + s * 0.05, 0.9, { grow = true, linger = true, color = P.hot, bright = 5, tr = 0.1 })
			X.core(P, a, 1.6 + s * 0.4, { rays = 0.8 })
			for i = 1, 1 + s do
				X.ring(P, a + way.Unit * min(way.Magnitude * 0.8, i * 5), 1.3 + (s - i * 0.4) * 0.5, { up = true, normal = way.Unit, lift = 0, t0 = i * 0.03, life = 0.42 })
			end
			later(time, function()
				K.land(I, I.to, 3 + s * 2, s * 0.5)
				K.landSound(I, I.to, 0.6)
			end)
			kick(P, 0.07 + s * 0.08, -flat(way))
			return true
		end,
	},
}
-- you go one way and the arrows the other
S.tumble_shot = {
	wind = lean,
	beat = {
		way = function(P, d, I, K)
			local dir = P.dir
			local function arrow(a: Vector3, b: Vector3, t0: number, size: number)
				later(t0, function()
					X.missile(P, a, b, 0.11, "arrow", { size = size })
					X.line(P, a, b, 0.04, 0.26, 0.24, { grow = true, fold = true, bright = 6 })
					later(0.11, function()
						K.small(I, b)
						X.pins(P, b, 0.6, 1, { life = 1 })
					end)
				end)
			end
			X.dust(P, I.at, 2.8, { n = 6 })
			X.clones(P, 1, { life = 0.3 })
			if d.way == "forward" then
				arrow(I.at + UP * -0.6, I.to + dir * 5 + UP * -1, 0.06, 1.5)
				X.ring(P, I.to, 3)
			elseif d.way == "back" then
				for i = -1, 1, 2 do
					arrow(I.to + UP * 1.4, I.at + dir * 6 + across(dir) * i * 1.4, 0.04 + i * 0.03, 1.4)
				end
			elseif d.way == "side" then
				for i = -1, 1 do
					arrow(I.to + UP * 0.8, I.to + turned(dir, i * 0.35) * I.radius * 1.4, 0.05 * (i + 1), 1.3)
				end
			else
				-- (up over them, and three straight down)
				local at = I.at + dir * 7
				for i = -1, 1 do
					arrow(I.at + dir * 2 + UP * 11 + across(dir) * i * 1.6, at + across(dir) * i * 2 - UP * 1.6, 0.05 + math.abs(i) * 0.06, 1.7)
				end
				later(0.22, function()
					K.land(I, at, 5, 1)
					K.landSound(I, at, 0.6)
				end)
			end
			later(0.2, function()
				kick(P, 0.18, dir)
			end)
			return true
		end,
	},
}
-- one volley, all of it at once, twice: it comes over your shoulder and leans the way you look
S.arrow_rain = {
	wind = function(P, t)
		local h = head(P)
		for i = -1, 1 do
			X.line(P, h, h + UP * 15 + P.dir * 5 + P.right * i * 2.4, 0.34, 0.02, t * 0.8, { t0 = t * 0.35, grow = true, fold = true, bright = 6 })
		end
	end,
	shape = function(P, list, wait, C)
		local at = list[1] or P.to
		X.seal(P, at, P.R * 0.85, 1.8, { figure = "ranger", draw = 0.18 })
		X.ring(P, at, P.R * 0.9, { inward = true, life = max(0.3, wait) })
		for v = 0, 1 do
			local t0 = max(0, wait - 0.2) + v * 0.62
			X.skyRain(P, at, P.R * 0.9, 12 + P.weight * 2, { t0 = t0, over = 0.14, len = 6, w = 0.2, high = 30, lean = P.dir * 20, land = function(spot: Vector3, i: number)
				if i % 2 == 1 then
					X.pins(P, spot, 0.3, 1, { life = 1.3 - v * 0.2 })
				end
				if i % 4 == 1 then
					X.core(P, spot + UP * 0.4, 1.4, { rays = 0.7 })
				end
			end })
			later(t0 + 0.26, function()
				-- (they land as one blow)
				X.ring(P, at, P.R * (0.8 + v * 0.2))
				X.dust(P, at, P.R * 0.6, { n = 7 })
				X.sparks(P, onFloor(P, at, 0.6), P.R * 0.6, { n = 22 * P.q })
				if v == 1 then
					X.litter(P, at, P.R * 0.6, { life = 1.1 })
				end
				kick(P, 0.17 + v * 0.07, -UP)
			end)
		end
		local _ = C
	end,
}
-- wings: each pass opens them wider
S.bird_step = {
	wind = function(P, t)
		for _, k in { -1, 1 } do
			for j = 1, 2 do
				X.line(P, P.at + UP * 0.9, P.at + UP * (2.6 - j * 0.7) + P.right * k * (1.3 + j) - P.dir, 0.4, 0.02, t, { t0 = j * 0.03, grow = true, linger = true, bend = UP * 0.8 })
			end
		end
	end,
	beat = {
		dash = function(P, d, I, K)
			local k = tonumber(d.k) or 1
			local dir = flat(I.to - I.at)
			X.smear(P, I.at + UP * 0.6, I.to + UP * 0.6, { n = 7 + k * 2, w = 0.45 + k * 0.1 })
			X.clones(P, 2, { life = 0.35, every = 0.05 })
			for _, s in { -1, 1 } do
				for j = 1, if P.low then 2 else 3 do
					local span = (1.6 + j * 1.1) * (0.8 + k * 0.2)
					X.line(P, I.to + UP * 1.2, I.to + across(dir) * s * span + UP * (3.4 - j * 0.8) - dir * (0.6 + j * 0.9), 0.75, 0.02, 0.42 + k * 0.05, { t0 = j * 0.025, grow = true, linger = true, bend = UP * 1.3 + dir * 0.5, bright = 5 })
				end
			end
			X.cut(P, I.at:Lerp(I.to, 0.55) + UP * 0.6, (dir + across(dir) * (if k % 2 == 0 then 0.25 else -0.25)).Unit, 3 + k * 0.8, 0.26 + k * 0.06, 0.32, { t0 = 0.05 })
			X.petals(P, I.at:Lerp(I.to, 0.7), 2.4, 3 + k, { rise = 1.6, life = 1.1 })
			K.small(I, I.to)
			if k >= 3 then
				X.ring(P, I.to, 5)
				X.ring(P, I.to + UP, 3, { up = true, normal = dir, lift = 0, t0 = 0.02 })
			end
			kick(P, 0.07 + k * 0.05, dir)
			return true
		end,
	},
}
-- a pillar of them on one spot, and the last is as long as a tree
S.arrow_shower = {
	wind = function(P, t)
		X.line(P, P.at + UP * 2, P.at + UP * 26, 0.5, 0.02, t * 0.7, { t0 = t * 0.5, grow = true, fold = true, bright = 6 })
	end,
	blow = function(P, at)
		local R = P.R * 0.6
		local g = onFloor(P, at, 0)
		local t0 = 1.25
		X.ring(P, at, R * 1.3, { inward = true, t0 = t0 - 0.35, life = 0.36 })
		later(t0 - 0.16, function()
			X.missile(P, g + UP * 44, g + UP * 3, 0.16, "arrow", { size = 3.6 })
			X.line(P, g + UP * 44, g, 0.1, 1.5, 0.4, { grow = true, fold = true, bright = 6 })
		end)
		later(t0, function()
			X.blow(P, g, min(4, P.weight), { R = R * 1.25, dir = -UP })
			X.ring(P, g, R * 1.7, { t0 = 0.05 })
			X.pins(P, g, R, 6, { life = 1.6 })
			X.shafts(P, g + UP * 2, R, { alpha = 0.5 })
			kick(P, 0.4, -UP)
		end)
	end,
}

-- ══ HEALER ══
-- a seed that is thrown: it opens on each of them, bigger every time
S.mending_arts_quick_mend = {
	wind = function(P, t)
		local h = head(P)
		X.petals(P, h, 1.6, 5, { inward = true, rise = 0.6, life = t })
	end,
	beat = {
		send = function(P, d, I)
			X.missile(P, head(P), I.to + UP * 0.4, max(0.1, tonumber(d.time) or 0.16), "seed", { size = 1.3, arc = UP * 1.6 })
			return true
		end,
		hop = function(P, d, I, K)
			local k = tonumber(d.k) or 1
			local at = I.at + UP * 0.5
			X.core(P, at, 1.5 + k * 0.4, { rays = 0.8 })
			X.petals(P, at, 1.6 + k * 0.45, 4 + k * 2, { rise = 1.6 + k * 0.3, life = 1 })
			X.ring(P, I.at, 2.2 + k * 0.7)
			X.sparks(P, at, 2.6 + k * 0.4, { n = (6 + k * 4) * P.q })
			if (I.to - I.at).Magnitude > 0.5 then
				X.missile(P, at, I.to + UP * 0.4, 0.18, "seed", { size = 1 + k * 0.15, arc = UP * (2.5 + k * 0.5) })
			end
			K.small(I, I.at)
			kick(P, 0.05 + k * 0.03)
			return true
		end,
		["return"] = function(P, d, I)
			local who = me(P)
			local time = tonumber(d.time) or 0.5
			for i = -1, 1 do
				X.tail(P, function(t: number): Vector3
					local u = min(1, t / time)
					return I.at:Lerp(who(), u) + UP * (0.8 + sin(u * pi) * 3) + P.right * i * sin(u * pi) * 2.2
				end, time, { w = 0.5, lag = 0.16 })
			end
			later(time, function()
				X.blessed(P, who())
			end)
			return true
		end,
	},
}
-- a doorway of light at each end, tall, with feathers falling through the way between
S.light_step = {
	wind = function(P, t)
		for _, k in { -1, 1 } do
			X.line(P, onFloor(P, P.at, 0.1) + P.right * k * 1.8, P.at + UP * 4.2, 0.3, 0.05, t, { grow = true, linger = true, bend = P.right * k * 1.1 })
		end
	end,
	shape = function(P)
		local a, b = P.at, P.I.to
		local dir = flat(b - a)
		for i, at in { a, b } do
			local t0 = (i - 1) * 0.08
			local g = onFloor(P, at, 0.1)
			for _, k in { -1, 1 } do
				for j = 0, if P.low then 0 else 1 do
					X.line(P, g + across(dir) * k * (2.1 + j * 0.7), at + UP * (5 + j * 0.9), 0.7 - j * 0.35, 0.08, 0.85, { t0 = t0 + j * 0.05, grow = true, linger = true, bend = across(dir) * k * (1.3 + j * 0.3), color = if j == 0 then P.hot else P.hue, bright = 5 })
				end
			end
			X.core(P, at + UP * 0.6, 2.3, { t0 = t0, soft = i == 1 })
			X.ring(P, at, 3.4, { t0 = t0, inward = i == 1 })
		end
		X.smear(P, a + UP * 0.6, b + UP * 0.6, { n = 8, w = 0.55 })
		for i = 1, X.count(P, 3, 1) do
			X.petals(P, a:Lerp(b, i / 4) + UP, 1.8, 3, { rise = 2, life = 1.4, t0 = i * 0.03 })
		end
		X.blessed(P, b, { t0 = 0.1 })
		later(0.08, function()
			kick(P, 0.12, dir)
		end)
	end,
}
-- a roof of light over all of it, coming down from its top
S.sanctuary = {
	wind = function(P, t)
		X.line(P, P.at + UP * 1.4, P.at + UP * 11, 0.4, 0.03, t, { grow = true, linger = true })
	end,
	blow = function(P, at)
		local c = if P.I.def.center == "self" then P.at else at
		X.dome(P, c, P.R * 0.8, clamp(tonumber(P.I.duration) or 5, 1, 6), { w = 0.16, tr = 0.3, squash = 0.7 })
		X.core(P, c + UP * P.R * 0.5, 3, { soft = true })
		X.shafts(P, c + UP * 3, P.R * 0.6, { alpha = 0.5, life = 1.4 })
		kick(P, 0.16, -UP)
	end,
}
-- a small lamp that stays over them, and every breath of it is one ring of light down to the floor
local function lamp(P: any, at: () -> Vector3, life: number)
	X.satellites(P, function()
		return at() + UP * 3.9
	end, 1, { kind = "seed", life = life, R = 0.12, turns = 0.4, size = 2 })
	for i = 0, math.floor(life / 1.2) - 1 do
		later(i * 1.2, function()
			local c = at()
			local g = V(c.X, c.Y - 2.85, c.Z)
			for j = 0, if P.low then 1 else 2 do
				local w = round(j * 2.1 + i)
				X.line(P, c + UP * 3.7, g + w * 1.9, 0.08, 0.5, 0.9, { t0 = j * 0.04, grow = true, linger = true, bend = w * 1.1, tr = 0.25, color = P.hot, color1 = P.hue, bright = 3 })
			end
			X.ring(P, g, if i == 0 then 4.4 else 2.8, { t0 = 0.1 })
		end)
	end
end
S.soft_light = {
	wind = function(P, t)
		X.gather(P, function()
			return P.at + UP * 3.9
		end, t, { n = 5, big = 0.6, R = 2.4 })
	end,
	shape = function(P, _, wait)
		later(wait, function()
			local life = clamp(tonumber(P.I.duration) or 6, 1.2, 6)
			X.core(P, P.at + UP * 3.9, 2.6, { soft = true })
			X.blessed(P, P.at)
			X.petals(P, P.at + UP * 3, 2.2, 6, { rise = 0.8, life = 1.6 })
			lamp(P, me(P), life)
			local n = 0
			for _, at in P.I.healed or {} do
				if (at - P.at).Magnitude > 2.5 and n < (if P.low then 1 else 3) then
					n += 1
					X.line(P, P.at + UP * 3.9, at + UP * 3.9, 0.1, 0.3, 0.5, { grow = true, linger = true, bend = UP * 1.6 })
					lamp(P, over(at), min(life, 2.4))
				end
			end
			kick(P, 0.07)
		end)
	end,
}
-- the sun comes up behind it
S.morning_light = {
	beat = {
		plant = function(P, _d, I)
			local g = onFloor(P, I.at, 0.3)
			local side = across(P.dir)
			local n = if P.low then 5 else 11
			for i = 1, n do
				local a = (i - 0.5) / n * pi
				local w = side * cos(a) + UP * sin(a)
				local long = if i % 2 == 0 then 8 else 12
				X.line(P, g + w * 2.4 + P.dir * 0.6, g + w * long + P.dir * 0.6, 0.95, 0.04, 1.5, { t0 = 0.05 + math.abs(i - (n + 1) / 2) * 0.03, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 4 })
			end
			X.core(P, g + UP * 1.2, 3.6, { soft = true })
			X.ring(P, g, min(I.radius, 14))
			X.ring(P, g + UP * 1.5, 4.5, { up = true, t0 = 0.05 })
			X.petals(P, g + UP, 7, 14, { rise = 5, life = 1.9 })
			X.shafts(P, g + UP * 4, 6, { alpha = 0.6, life = 1.5 })
			kick(P, 0.24, UP)
			return false
		end,
	},
}

-- ══ THE LAST ONES ══
S.world_cleaver = {
	blow = function(P, at)
		-- (and the line of it stays on the air, side to side of everything it went through)
		local d = flat(at - P.at)
		local mid = P.at:Lerp(at, 0.75) + UP * 0.8
		X.cut(P, mid, across(d), P.R * 1.7, 1.1, 0.75, { t0 = 0.04 })
		X.split(P, P.at + d * 3 - across(d) * P.R, P.at + d * 3 + across(d) * P.R, { w = 1.1, life = 1.6, t0 = 0.06 })
		X.shockwall(P, at, P.R * 1.1, { h = 1.6, t0 = 0.06 })
		kick(P, 0.6, d)
	end,
}
S.crystal_magic_crystal_rain = {
	beat = {
		spring = function(P, _d, I)
			X.spikes(P, I.at, 4.4, "crystal", { rings = { { 0.8, 8, 1 } }, life = 1.3 })
			for i = 0, 2 do
				X.frame(P, I.at + UP * (i * 3.4 - 1), 2.6 + i * 0.9, { n = 6, life = 0.7, t0 = i * 0.06, normal = UP, w = 0.15, spin = if i % 2 == 0 then 1.4 else -1.4, color = if i == 1 then P.hot else P.hue })
			end
			kick(P, 0.2, UP)
			return false
		end,
		shower = function(P, _d, I, K)
			local g = onFloor(P, I.to, 0)
			X.seal(P, g, I.radius * 0.9, 1.6, { figure = "mage", draw = 0.14, thick = 1.4 })
			X.frame(P, I.at + UP * 2, 4.4, { n = 6, life = 0.9, normal = UP, w = 0.2, color = P.hot })
			local n = X.count(P, 11, 6)
			for i = 1, n do
				later(i * 0.05, function()
					local spot = g + turned(P.dir, i * 2.4) * I.radius * (0.15 + (i % 4) * 0.22)
					local from = I.at + UP * 3 + round(i * 1.9) * 3
					X.missile(P, from, spot, 0.13, "shard", { size = 2.1 })
					later(0.13, function()
						X.spikes(P, spot, 2.4, "crystal", { rings = { { 0.5, 4, 1.2 } }, life = 1.4 })
						X.core(P, spot + UP * 0.5, 1.9, { rays = 0.8 })
						kick(P, 0.07, -UP)
					end)
				end)
			end
			later(n * 0.05 + 0.18, function()
				K.land(I, I.to, I.radius, 1.3)
				K.landSound(I, I.to, 0.7)
				kick(P, 0.45, -UP)
			end)
			return true
		end,
	},
}
-- held, the clock behind them runs; it is let go at twelve
S.last_midnight = {
	beat = {
		hold = function(P, d)
			stages(P, d, function(s, at, gap)
				local c = at + UP * 4 - P.dir * 1.6
				local side, R = P.right, 3.4
				local life = gap + 0.14
				if s == 1 then
					X.dim(P, 0.6, 1.4)
				end
				X.frame(P, c, R, { n = 12, life = life, normal = P.dir, w = 0.14, spin = 0.15 })
				for i = 1, if P.low then 4 else 12 do
					local a = i / (if P.low then 4 else 12) * 2 * pi
					local w = side * sin(a) + UP * cos(a)
					X.line(P, c + w * R * 0.84, c + w * R * 0.97, 0.18, 0.1, life, { tr = 0.1, bright = 4 })
				end
				-- (the hands: nine, eleven, twelve)
				local a = ({ -pi / 2, -pi / 6, 0 })[s]
				local hour = side * sin(a) + UP * cos(a)
				X.line(P, c, c + hour * R * 0.78, 0.4, 0.06, life, { color = P.hot, color1 = WHITE, bright = 7 })
				X.line(P, c, c + UP * R * 0.55, 0.5, 0.1, life, { color = P.hue, bright = 5 })
			end)
			return false
		end,
		loose = function(P, d, I)
			letGo(d)
			local s = tonumber(d.stage) or 1
			local c = I.at + UP * 4 - P.dir * 1.6
			for i = 1, X.count(P, 8, 3) do
				local w = P.right * sin(i * 0.78) + UP * cos(i * 0.78)
				X.line(P, c + w * 3.2, c + w * (5 + i % 3), 0.4, 0.02, 0.3, { grow = true, fold = true })
			end
			kick(P, 0.2 + s * 0.12, P.dir)
			return false
		end,
	},
}
-- three shields as tall as a gate, let fall
S.unbroken_sky = {
	beat = {
		fall = function(P, _d, I, K)
			local g = onFloor(P, I.at, 0)
			local face = P.dir
			local W, H = 7.5, 12
			local life = 1.7
			local function seat(t: number): CFrame
				local u = clamp(t / 0.16, 0, 1) ^ 2
				local sink = clamp((t - 1.3) / 0.4, 0, 1)
				return CFrame.lookAt(g, g + face) * A(-0.1, 0, 0.05) * F(0, 46 * (1 - u) + H * 0.36 - sink * H, 0)
			end
			gem(P, "slabA", nil, { Name = "Plate", Size = V(W, H, 1), CFrame = seat(0), Color = STEEL:Lerp(P.hue, 0.3), Material = M_.Metal }, life, function(p, k)
				p.CFrame = seat(k * life)
			end)
			for _, e in { { V(0.3, H * 0.8, 1.1), V(0, 0, 0) }, { V(W * 0.6, 0.3, 1.1), V(0, H * 0.12, 0) } } do
				X.part(P, nil, { Name = "Edge", Size = e[1], CFrame = seat(0), Color = P.hot }, life, function(p, k)
					p.CFrame = seat(k * life) * F(e[2])
					p.Transparency = clamp((k * life - 1.1) / 0.3, 0, 1)
				end)
			end
			X.line(P, g + UP * 50, g, 0.6, 3.4, 0.4, { grow = true, fold = true, bright = 5 })
			later(0.16, function()
				X.shockwall(P, g, I.radius, { h = 2 })
				X.ground(P, g, I.radius * 0.6, { n = 0.8 })
				X.shafts(P, g + UP * 3, I.radius * 0.6, { alpha = 0.6 })
				K.land(I, I.at, I.radius, 1.15)
				K.landSound(I, I.at, 0.7)
				kick(P, 0.45, -UP)
			end)
			return true
		end,
	},
}
-- it breaks, and the sky answers in all six places
S.sky_breaker = {
	beat = {
		["break"] = function(P, _d, I)
			for i = 1, if P.low then 3 else 6 do
				local spot = onFloor(P, I.at, 0.2) + turned(P.dir, i * pi / 3) * I.radius * 0.75
				later(0.1 + i * 0.045, function()
					X.bolt(P, spot + UP * 34 + round(i) * 5, spot, { w = 0.9, life = 0.28 })
					X.core(P, spot + UP * 0.5, 2.6, { rays = 1 })
					X.mark(P, spot, 2.4, 1.6)
					X.ring(P, spot, 3.4)
					kick(P, 0.12, -UP)
				end)
			end
			X.bolt(P, I.at + UP * 40, I.at, { w = 1.6, life = 0.4 })
			kick(P, 0.45, -UP)
			return false
		end,
	},
}
S.rebirth = {
	blow = function(P)
		-- (wings, as wide as the light)
		local back = P.at - P.dir * 0.8 + UP * 1.4
		for _, k in { -1, 1 } do
			for j = 1, if P.low then 3 else 6 do
				local a = 0.25 + j * 0.2
				X.line(P, back, back + P.right * k * cos(a) * (6 + j * 0.9) + UP * sin(a) * (6 + j * 0.9), 1.3 - j * 0.1, 0.03, 1.7, { t0 = 0.05 + j * 0.04, grow = true, linger = true, bend = UP * 1.8 - P.right * k * 0.6, color = P.hot, color1 = P.hue, bright = 4 })
			end
		end
		X.blessed(P, P.at)
		kick(P, 0.4, UP)
	end,
}

-- ══ the way in ══
local function safely(P: any, what: string, f: (...any) -> any, ...: any): any
	local got = table.pack(pcall(f, ...))
	if not got[1] then
		Watch.fail(tostring(P.I and P.I.def.id) .. " " .. what, got[2])
		return nil
	end
	return got[2]
end
function FxSigns.of(P: any): any
	return S[P.I and P.I.def.id or ""]
end
function FxSigns.wind(P: any, t: number): boolean
	local s = FxSigns.of(P)
	if not (s and s.wind) then
		return false
	end
	safely(P, "wind-up", s.wind, P, t)
	return true
end
function FxSigns.shape(P: any): ((any, { Vector3 }, number, any) -> ())?
	local s = FxSigns.of(P)
	return s and s.shape
end
function FxSigns.blow(P: any, at: Vector3): boolean
	local s = FxSigns.of(P)
	if not s then
		return false
	end
	if s.blow then
		safely(P, "blow", s.blow, P, at)
	end
	return true
end
-- one beat of a play. true: drawn whole
function FxSigns.beat(P: any, d: any, I: any, K: any): boolean
	local s = FxSigns.of(P)
	local f = s and s.beat and s.beat[d.ev]
	if d.ev == "gone" or d.ev == "burst" then
		letGo(d)
	end
	return f ~= nil and safely(P, tostring(d.ev), f, P, d, I, K) == true
end

return FxSigns
