--[[
	MORE OF THE GATE ARMS AND CLOTHES AT WORK (BitLeveling, client): the drawings of what server/HunterLive/
	GateGearMore does, one function for each `how`, given to client/GearFx (its ON, EL and SOUND). K: GearFx's
	own helpers (copies of the very parts a Hunter wears or holds, a paper bird...).
]]
local V = Vector3.new
local UP = V(0, 1, 0)
local F, A = CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local pi, sin, cos, rad, floor = math.pi, math.sin, math.cos, math.rad, math.floor
local PLASTIC = Enum.Material.SmoothPlastic

return function(ON: any, EL: any, SOUND: any, K: any)
	local X: any, Fx: any = nil, nil
	K.bind = function(x: any, fx: any)
		X, Fx = x, fx
	end
	local v3, bodyOf, flat, ring, ease, act = K.v3, K.bodyOf, K.flat, K.ring, K.ease, K.act
	local function few(P: any, low: number, full: number): number
		return if P.low then low else full
	end
	local function onFloor(P: any, at: Vector3, up: number?): Vector3
		return V(at.X, P.floor + (up or 0.05), at.Z)
	end
	-- a line of light along points, one piece after the other
	local function path(P: any, pts: { Vector3 }, w: number, life: number, o: any)
		for i = 1, #pts - 1 do
			X.line(P, pts[i], pts[i + 1], w, o.thin or w, life, { t0 = (o.t0 or 0) + (i - 1) * (o.step or 0.012), grow = true, linger = o.linger, color = o.color or P.hue, color1 = o.color1 or P.hot, tr = o.tr, bright = o.bright or 3 })
		end
	end
	local function circle(at: Vector3, r: number, n: number, a: Vector3, b: Vector3, turn: number?): { Vector3 }
		local pts = {}
		for i = 0, n do
			local t = i / n * pi * 2 + (turn or 0)
			pts[i + 1] = at + a * cos(t) * r + b * sin(t) * r
		end
		return pts
	end
	local function sideOf(way: Vector3): Vector3
		return way:Cross(UP)
	end

	-- ══ THE ARMS ══
	EL.rain = "frost"
	ON.rain = function(d, P, from)
		local at, to = v3(d.at), v3(d.to)
		local way = flat(to - at)
		local side = sideOf(way)
		for k = 0, 2 do
			local c = onFloor(P, at + way * (k * 4.5 - 1), 0)
			local t0 = 0.12 + k * 0.2
			for i = 1, few(P, 5, 11) do
				local u = (i / 11 - 0.5) * 8.4
				local p = c + side * u + way * sin(i * 5) * 0.7
				local lag = (i * 7 % 11) * 0.012
				-- (it falls straight and thin, and every drop makes its own ring)
				X.line(P, p + UP * (11 + i % 3), p, 0.05, 0.42, 0.3, { t0 = t0 + lag, grow = true, color = P.hue, color1 = P.hot, bright = 4 })
				if i % 2 == 0 then
					local w = ring(i, 11)
					X.line(P, p + w * 0.2, p + w * 1.5 + UP * 0.5, 0.3, 0.03, 0.3, { t0 = t0 + lag + 0.17, grow = true, color = P.hot, bright = 3 })
				end
			end
			X.later(t0 + 0.16, function()
				X.ring(P, c, 4.4, { up = false })
				X.cut(P, c + UP * 0.5, side, 4.6, 0.5, 0.26, {})
			end)
		end
	end
	SOUND.rain = { { "blade.hit", 0.35, 1.3, 0.28 }, { "ab.whoosh", 0.35, 1.35, 0.1 }, { "blade.hit", 0.3, 1.45, 0.5 } }

	-- (chalk: four strokes over it and a fifth through them)
	EL.tally = "sound"
	local CHALK = rgb(236, 242, 250)
	ON.tally = function(d, P, at)
		local n = tonumber(d.n) or 1
		local size = tonumber(d.size) or 3
		local side = sideOf(P.dir)
		local c = at + UP * (size * 0.6 + 2.9)
		local k = 1.55
		local function stroke(i: number, t0: number, life: number, hot: boolean)
			local a, b
			if i < 5 then
				local x = side * (i - 2.5) * 0.62
				a, b = c + x * k + UP * 0.95 * k + side * 0.12, c + x * k - UP * 0.95 * k
			else
				a, b = c - side * 1.6 * k - UP * 0.6 * k, c + side * 1.6 * k + UP * 0.6 * k
			end
			X.line(P, a, b, 0.42, 0.28, life, { t0 = t0, grow = true, linger = true, color = if hot then P.hot else CHALK, color1 = CHALK, bright = if hot then 5 else 2 })
		end
		if n < 5 then
			for i = 1, n do
				stroke(i, 0, if i == n then 0.8 else 0.6, i == n)
			end
			X.sparks(P, c + side * (n - 2.5) * 0.62 * k - UP * 0.9 * k, 1, { n = 3 })
			return
		end
		for i = 1, 5 do
			stroke(i, if i == 5 then 0.05 else 0, 0.62, i == 5)
		end
		X.later(0.18, function()
			-- (and the whole sum comes down on it)
			for i = 1, 5 do
				local x = side * (i - 3) * 0.9
				X.line(P, c + x, at + x * 0.4 - UP * 0.6, 0.12, 0.8, 0.24, { t0 = i * 0.012, grow = true, color = CHALK, color1 = P.hot, bright = 5 })
			end
			X.core(P, at, 1.7, { rays = 0.8 })
			X.ring(P, onFloor(P, at), 4.6, {})
			X.dust(P, at, 3, { n = 6 })
			X.sparks(P, at, 3, { n = 9 })
		end)
	end
	SOUND.tally = { { "blade.draw", 0.16, 1.7 } }

	-- (a shoal: each fish a spine, five ribs and a tail)
	EL.shoal = "water"
	local BONE = rgb(222, 214, 190)
	ON.shoal = function(d, P, from)
		local to = v3(d.to)
		local way = to - from
		local side = sideOf(flat(way))
		local life = 0.72
		for i = 1, few(P, 2, 5) do
			local off = side * (i - 3) * 1.7 + UP * sin(i * 2.6) * 0.9
			local size = 1 + (i % 3) * 0.25
			local function f(t: number): Vector3
				local k = t / life
				return from + way * k + off * math.min(1, k * 4) + side * sin(k * 15 + i * 2) * 0.55 + UP * 0.4
			end
			local bits = { { 0.5, V(0.34, 0.5, 0.62) }, { -0.05, V(0.12, 0.62, 0.1) }, { -0.3, V(0.12, 0.52, 0.1) }, { -0.54, V(0.12, 0.38, 0.1) }, { -0.95, V(0.08, 0.62, 0.26) } }
			for j, b in bits do
				if P.low and j % 2 == 0 then
					continue
				end
				X.part(P, nil, { Name = "BoneFish", Round = true, Size = b[2] * size, CFrame = F(from), Color = BONE, Material = PLASTIC }, life, function(p, u)
					local t = u * life
					-- (each bone where the one before it was: it swims)
					local lag = math.max(0, t - (0.5 - b[1]) * 0.05 * size)
					local at, was = f(lag), f(math.max(0, lag - 0.03))
					local w = if (at - was).Magnitude > 1e-3 then (at - was).Unit else flat(way)
					p.CFrame = CFrame.lookAt(at, at + w)
				end)
			end
			X.tail(P, f, life, { w = 0.5, lag = 0.22, color = P.hue, color1 = P.hot, tr = 0.2, bright = 3 })
		end
		for i = 1, few(P, 3, 7) do
			local a = from + way * (i / 8)
			X.line(P, onFloor(P, a) - side * 3, onFloor(P, a + way * 0.12) + side * 3, 0.03, 0.03, 0.5, { t0 = i * 0.06, grow = true, bend = UP * 1.4 + flat(way) * 1.5, color = P.hue, color1 = P.hot, tr = 0.15, bright = 3 })
		end
	end
	SOUND.shoal = { { "ab.whoosh.big", 0.35, 1.25 }, { "thrust.hit", 0.35, 1.2, 0.35 } }

	-- (the anvil warms, a glow a time)
	EL.heat = "fire"
	ON.heat = function(d, P, at)
		local ch, root = bodyOf(d.player)
		local n = tonumber(d.n) or 1
		local grip = ch and ch:FindFirstChild("WeaponKitBlade", true)
		local here = if grip then grip.CFrame.Position else (if root then root.Position else at)
		X.core(P, here, 0.7 + n * 0.25, { rays = 0.5 })
		for i = 1, few(P, 3, 3 + n * 2) do
			local w = ring(i, 3 + n * 2, n)
			X.line(P, here + w * 0.4, here + w * (0.7 + n * 0.25) + UP * (1.2 + n * 0.5), 0.55, 0.03, 0.5, { t0 = i * 0.03, grow = true, bend = ring(i + 1, 5) * 0.6, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end
	SOUND.heat = { { "fire.whoosh", 0.22, 1.3 } }
	EL.ringout = "fire"
	ON.ringout = function(d, P, at)
		local r = tonumber(d.radius) or 8
		local n = tonumber(d.n) or 1
		local g = onFloor(P, at)
		X.blow(P, g, 1.4 + n * 0.4, { R = r * 0.7, up = false })
		for k = 1, n do
			X.ring(P, g + UP * 0.1, r * k / n, { t0 = (k - 1) * 0.09 })
		end
		-- (sparks as a smith's: thrown out low, and they bounce)
		for i = 1, few(P, 8, 10 + n * 6) do
			local w = ring(i, 10 + n * 6, i % 3)
			local far = r * (0.5 + (i * 7 % 10) / 18)
			local function f(t: number): Vector3
				local u = t / 0.7
				return g + w * far * (1 - (1 - u) ^ 2) + UP * (math.abs(sin(u * pi * 1.7)) * (2.4 - u * 1.9) + 0.15)
			end
			X.tail(P, f, 0.7, { w = 0.26, lag = 0.09, color = P.hot, color1 = P.hue, bright = 6 })
		end
	end
	SOUND.ringout = { { "bell.chime", 0.4, 0.62 }, { "ab.hit.heavy", 0.5, 1 } }

	-- (a moth off the dagger: two wings and its light)
	EL.moth = "holy"
	local MOTH, MOTH2 = rgb(150, 112, 140), rgb(206, 172, 196)
	ON.moth = function(d, P, from)
		local to = v3(d.to)
		local turn = (os.clock() * 7) % 6
		local life = 0.55
		local function f(t: number): Vector3
			local k = math.clamp(t / 0.35, 0, 1)
			local p = from:Lerp(to, ease(k)) + (ring(turn, 6) * 2 + UP * 1.6) * sin(k * pi)
			if k >= 1 then
				p += UP * (t - 0.35) * 9
			end
			return p + V(sin(t * 38), cos(t * 31), sin(t * 27)) * 0.16
		end
		for _, k in { -1, 1 } do
			X.part(P, Enum.PartType.Wedge, { Name = "MothWing", Size = V(0.08, 1.15, 1.45), CFrame = F(from), Color = if k == 1 then MOTH else MOTH2, Material = PLASTIC }, life, function(p, u)
				local t = u * life
				local at, was = f(t), f(math.max(0, t - 0.03))
				local w = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
				p.CFrame = CFrame.lookAt(at, at + w, if math.abs(w.Y) > 0.97 then V(1, 0, 0) else UP) * A(0, 0, k * rad(50 + 36 * sin(t * 40))) * F(0, 0.6, 0) * A(0, if k == 1 then 0 else pi, 0)
			end)
		end
		X.tail(P, f, life, { w = 0.5, lag = 0.18, color = P.hot, color1 = P.hue, bright = 3 })
		X.later(0.35, function()
			X.core(P, to, 0.8, { rays = 0.6 })
			X.sparks(P, to, 1.7, { n = 5 })
		end)
	end
	SOUND.moth = { { "ab.whoosh", 0.16, 1.8 }, { "thrust.hit", 0.22, 1.5, 0.35 } }

	-- (two great jaws come out of the ground and meet)
	EL.pinch = "life"
	ON.pinch = function(d, P, at)
		local size = tonumber(d.size) or 3
		local life = math.clamp(tonumber(d.left) or 1, 0.5, 2)
		local way = flat(at - v3(d.from))
		local side = sideOf(way)
		local g = onFloor(P, at)
		local r = 1.7 + size * 0.5
		local dark, edge = rgb(82, 128, 100), rgb(222, 180, 104)
		for _, k in { -1, 1 } do
			-- (each a bow of horn, thick at its root, its tip in over the foe)
			local pts = {}
			for i = 0, 7 do
				local a = rad(-34 + i * 21)
				pts[i + 1] = g - way * r * 0.6 + side * k * cos(a) * r * 1.25 + way * sin(a) * r * 1.25 + UP * (0.4 + i * 0.16)
			end
			for i = 1, 7 do
				local a, b = pts[i], pts[i + 1]
				local w = 0.95 * (1 - i / 8.5)
				X.part(P, Enum.PartType.Cylinder, { Name = "Jaw", Size = V((b - a).Magnitude * 1.12, w, w), CFrame = CFrame.lookAt((a + b) / 2, b), Color = dark:Lerp(edge, i / 9), Material = PLASTIC }, life, function(p, u)
					local t = u * life
					local open = side * k * 2.6 * (1 - ease(math.clamp(t / 0.12, 0, 1)))
					local sink = UP * -3 * math.clamp((t - life + 0.22) / 0.22, 0, 1)
					p.CFrame = CFrame.lookAt((a + b) / 2 + open + sink, b + open + sink) * A(0, pi / 2, 0)
				end)
			end
			X.line(P, pts[1] + UP * 0.3, pts[5] + UP * 0.5, 0.5, 0.03, 0.3, { grow = true, bend = side * k * r * 0.5, color = P.hue, color1 = P.hot, bright = 4 })
		end
		X.later(0.12, function()
			X.core(P, at, 1.4, { rays = 0.7 })
			X.cut(P, at, side, r, 0.5, 0.24, {})
			X.sparks(P, at, 2.6, { n = 8 })
			X.dust(P, g, 4, { n = 6 })
		end)
	end
	SOUND.pinch = { { "plant.snap", 0.5, 0.8, 0.1 }, { "ab.hit.heavy", 0.35, 1.2, 0.12 } }

	-- (what it broke into)
	local PANES = { rgb(236, 84, 110), rgb(255, 176, 56), rgb(96, 206, 120), rgb(72, 160, 250), rgb(170, 100, 240), rgb(250, 226, 150) }
	EL.facets = "holy"
	ON.facets = function(d, P, at)
		X.core(P, at, 1.3, { rays = 0.9 })
		-- (the rosette opens for a moment, six panes round a middle)
		local side = sideOf(P.dir)
		for i = 1, 6 do
			local a = i / 6 * pi * 2
			local w = side * cos(a) + UP * sin(a)
			X.line(P, at + w * 0.6, at + w * 4.2, 1.3, 0.05, 0.36, { t0 = i * 0.012, grow = true, color = PANES[i], color1 = PANES[i], bright = 3 })
			X.line(P, at + w * 3.2 + (side * -sin(a) + UP * cos(a)) * 1.5, at + w * 3.2 - (side * -sin(a) + UP * cos(a)) * 1.5, 0.06, 0.06, 0.34, { t0 = 0.05, bend = w * 1.1, color = PANES[i % 6 + 1], bright = 3 })
		end
		for i, e in d.ends or {} do
			local to = v3(e)
			local c = PANES[(i - 1) % 6 + 1]
			local arc = ring(i, 5) * 2.4 + UP * 2.4
			local function f(t: number): Vector3
				local k = math.clamp(t / 0.28, 0, 1)
				return at:Lerp(to, k * k * 0.6 + k * 0.4) + arc * sin(k * pi)
			end
			X.tail(P, f, 0.28, { w = 0.85, lag = 0.14, color = c, color1 = c, bright = 3 })
			X.tail(P, f, 0.28, { w = 0.3, lag = 0.09, color = rgb(255, 255, 255), color1 = c, bright = 5 })
			X.later(0.28, function()
				for j = 1, few(P, 3, 6) do
					local w = (ring(j, 6, i) + UP * 0.4).Unit
					X.line(P, to + w * 0.3, to + w * 2, 0.5, 0.03, 0.28, { grow = true, color = PANES[(i + j) % 6 + 1], bright = 3 })
				end
			end)
		end
	end
	SOUND.facets = { { "holy.chime", 0.4, 1.35 }, { "blade.hit", 0.3, 1.6, 0.28 } }

	-- (a line of ink from the last word to this one)
	local INK, WET = rgb(46, 60, 128), rgb(110, 150, 255)
	EL.ink = "mana"
	ON.ink = function(d, P, at)
		local from = v3(d.from)
		local way = at - from
		local side = sideOf(flat(way))
		local n = few(P, 6, 12)
		local pts = {}
		for i = 0, n do
			local k = i / n
			pts[i + 1] = from:Lerp(at, k) + side * sin(k * 19) * 0.6 * sin(k * pi) + UP * (0.5 + cos(k * 23) * 0.35 * sin(k * pi))
		end
		path(P, pts, 0.8, 1.2, { thin = 0.5, linger = true, color = INK, color1 = WET, bright = 2, step = 0.014 })
		X.later(0.16, function()
			-- (and a blot)
			for i = 1, few(P, 4, 8) do
				local w = ring(i, 8, 0.4)
				X.line(P, at + w * 0.3 + UP * 0.5, at + w * (1.6 + (i % 3) * 0.7) + UP * 0.5, 1.1, 0.05, 0.8, { grow = true, linger = true, color = INK, color1 = WET, bright = 2 })
			end
		end)
	end
	SOUND.ink = { { "blade.draw", 0.24, 1.5 } }
	EL.fullstop = "mana"
	ON.fullstop = function(d, P, at)
		local ends = d.ends or {}
		for i, e in ends do
			local a, b = v3(e), v3(ends[i % #ends + 1])
			X.line(P, a, b, 0.9, 0.9, 0.34, { color = WET, color1 = P.hot, bright = 5 })
			X.line(P, a, at, 0.7, 0.06, 0.4, { t0 = 0.06, grow = true, bend = UP * 1.6, color = INK, color1 = WET, bright = 3 })
			X.core(P, a, 1.1, { rays = 0.5 })
		end
		X.later(0.12, function()
			-- (the full stop itself)
			X.part(P, Enum.PartType.Ball, { Name = "FullStop", Size = V(1, 1, 1), CFrame = F(at), Color = INK, Material = PLASTIC }, 0.4, function(p, u)
				local s = 2.6 * math.min(1, u * 5) * (1 - math.max(0, u - 0.6) * 2.4)
				p.Size = V(1, 1, 1) * math.max(0.05, s)
				p.CFrame = F(at + UP * 0.8)
			end)
			X.ring(P, onFloor(P, at), 6, {})
			X.sparks(P, at, 3.4, { n = 10 })
			for i = 1, few(P, 2, 5) do
				local w = ring(i, 5)
				K.paperBird(P, function(t)
					return at + (w * 5 + UP * 4) * (1 - (1 - math.min(1, t / 0.6)) ^ 2) - UP * t * t * 5
				end, 0.6, 0.5)
			end
		end)
	end
	SOUND.fullstop = { { "ab.boom", 0.35, 1.4, 0.12 }, { "ab.whoosh", 0.3, 1.2 } }

	-- (iron bars and their points, down between you)
	EL.gatefall = "earth"
	local IRON, STONE = rgb(84, 90, 104), rgb(158, 152, 146)
	ON.gatefall = function(d, P, at)
		local from = v3(d.from)
		local way = flat(at - from)
		local side = sideOf(way)
		local c = onFloor(P, from:Lerp(at, 0.55), 0)
		local life = math.clamp(tonumber(d.left) or 1.4, 0.6, 2.4)
		local h = 6.6
		local function drop(size: Vector3, off: CFrame, color: Color3, shape: any)
			X.part(P, shape or Enum.PartType.Cylinder, { Name = "GateBar", Size = size, CFrame = F(c), Color = color, Material = PLASTIC }, life, function(p, u)
				local t = u * life
				local k = math.clamp(t / 0.12, 0, 1)
				local up = 11 * (1 - k * k) + 9 * math.clamp((t - life + 0.25) / 0.25, 0, 1) ^ 2
				p.CFrame = CFrame.lookAt(c + UP * up, c + UP * up + way) * off
			end)
		end
		local n = few(P, 4, 7)
		for i = 1, n do
			local x = (i - (n + 1) / 2) * (8.4 / n)
			drop(V(h, 0.34, 0.34), F(x, h / 2 + 0.5, 0) * A(0, 0, pi / 2), IRON)
			drop(V(0.4, 0.8, 0.4), F(x, 0.35, 0) * A(pi, 0, 0), IRON, Enum.PartType.Wedge)
		end
		for i = 1, few(P, 2, 3) do
			drop(V(8.2, 0.28, 0.28), F(0, 0.4 + i * 1.75, 0.05), IRON)
		end
		for _, k in { -1, 1 } do
			drop(V(h + 0.8, 0.9, 0.9), F(k * 4.6, h / 2, 0) * A(0, 0, pi / 2), STONE)
		end
		X.later(0.12, function()
			X.dust(P, c, 5, { n = 9 })
			X.split(P, c - side * 4.4, c + side * 4.4, {})
			X.ring(P, c, 5.4, {})
			X.cut(P, c + UP * 2.6, side, 4.8, 0.8, 0.24, {})
		end)
	end
	SOUND.gatefall = { { "heavy.whoosh", 0.4, 0.9 }, { "ab.boom", 0.5, 0.95, 0.12 } }

	-- (the boiler is full; and then the valve)
	EL.puff = "fire"
	ON.puff = function(d, P, at)
		local _, root = bodyOf(d.player)
		local here = if root then root.Position + root.CFrame.RightVector * 1.5 else at
		X.smoke(P, here + UP * 1.4, 1, 0.8)
		for i = 1, 3 do
			X.line(P, here + UP, here + UP * 3.4 + ring(i, 3) * 0.8, 0.8, 0.05, 0.5, { t0 = i * 0.05, grow = true, bend = ring(i + 1, 3) * 0.8, color = rgb(236, 238, 242), color1 = P.hot, tr = 0.2, bright = 1.6 })
		end
	end
	SOUND.puff = { { "ab.whoosh", 0.22, 1.7 } }
	EL.steam = "fire"
	ON.steam = function(d, P, from)
		local to = v3(d.to)
		local way = to - from
		local L = way.Magnitude
		way = flat(way)
		local side = sideOf(way)
		local n = tonumber(d.n) or 3
		local WHITE = rgb(232, 236, 242)
		for i = 1, few(P, 6, 9 + n * 2) do
			local u = ((i * 7) % 10) / 9 - 0.5
			local a = way * L * (0.75 + (i % 4) * 0.09) + side * u * L * 0.62 + UP * (0.4 + (i % 3) * 1.1)
			X.line(P, from + way * 1.4 + UP * 0.6, from + a, 0.25, 1.5, 0.36, { t0 = (i % 5) * 0.022, grow = true, bend = UP * 0.8 + side * u * 2, color = WHITE, color1 = if i % 3 == 0 then P.hot else WHITE, tr = 0.42, bright = 1.8 })
		end
		for k = 1, few(P, 2, 4) do
			X.later(k * 0.05, function()
				X.smoke(P, from + way * L * k / 4 + UP, 1.4 + k * 0.7, 0.7)
			end)
		end
		X.core(P, from + way * 1.8 + UP * 0.4, 0.8 + n * 0.2, { rays = 0.5 })
		X.dust(P, from + way * L * 0.6, 6, { n = 10 })
		X.ring(P, onFloor(P, from + way * 2), 3 + n * 0.5, {})
	end
	SOUND.steam = { { "ab.whoosh.big", 0.55, 1.15 }, { "ab.hit.heavy", 0.35, 1.05, 0.08 } }

	-- (the lotus lets go: petals out in a ring, and light where they land)
	EL.bloom = "life"
	local PINK, PALE = rgb(246, 150, 190), rgb(255, 216, 230)
	ON.bloom = function(d, P, at)
		local r = tonumber(d.radius) or 14
		local g = onFloor(P, at)
		for lap = 1, few(P, 1, 2) do
			local n = few(P, 8, 12)
			for i = 1, n do
				local w = ring(i, n, lap * 0.26)
				local far = r * (if lap == 1 then 0.9 else 0.52)
				local life = 0.95
				X.part(P, nil, { Name = "Petal", Round = true, Size = V(0.9, 0.16, 1.7), CFrame = F(g), Color = if (i + lap) % 2 == 0 then PINK else PALE, Material = PLASTIC }, life, function(p, u)
					local k = 1 - (1 - u) ^ 2.4
					local pos = g + w * far * k + UP * (sin(u * pi * 0.9) * 3.4 + 0.3)
					p.CFrame = CFrame.lookAt(pos, pos + w) * A(rad(50 - 90 * u), 0, rad(40) * sin(u * 7 + i))
				end)
			end
		end
		X.ring(P, g, r * 0.9, { up = false })
		X.ring(P, g, r * 0.5, { t0 = 0.08 })
		X.seal(P, g, r * 0.5, 0.9)
		X.petals(P, g + UP, r * 0.6, few(P, 6, 16), { rise = 5, life = 1.2 })
		for i = 1, few(P, 4, 9) do
			local w = ring(i, 9)
			X.line(P, g + w * 1.2, g + w * r * 0.55 + UP * 2.4, 1, 0.04, 0.5, { t0 = i * 0.015, grow = true, bend = UP * 1.8, color = PINK, color1 = P.hot, bright = 3 })
		end
	end
	SOUND.bloom = { { "heal.aura", 0.5, 1.05 }, { "holy.chime", 0.35, 1.1, 0.15 } }

	-- (both leaves, the long way home)
	EL.fall = "wind"
	ON.fall = function(d, P, from)
		local ch, root = bodyOf(d.player)
		local to = v3(d.to)
		local held = K.held(ch, 0.4, 9)
		local side = sideOf(flat(to - from))
		local life = 0.62
		for _, k in { -1, 1 } do
			local function f(t: number): Vector3
				local u = t / life
				local home = if root and root.Parent then root.Position else to
				return from:Lerp(home, ease(u)) + side * k * sin(u * pi) * 5 + UP * (0.7 + sin(u * pi) * 0.8)
			end
			act(held, life, function(t)
				return F(f(t)) * A(rad(80), 0, 0) * A(0, 0, k * t * 26), 1.5
			end, 6)
			X.tail(P, f, life, { w = 1.5, lag = 0.2, color = rgb(236, 128, 52), color1 = rgb(255, 196, 96), tr = 0.1, bright = 3 })
			X.tail(P, function(t)
				return f(t) + UP * 0.5
			end, life, { w = 0.5, lag = 0.13, color = P.hot, color1 = P.hue, bright = 4 })
		end
		X.petals(P, from:Lerp(to, 0.5) + UP, 5, few(P, 5, 14), { rise = 1.6, life = 1.1, color = rgb(228, 124, 54) })
	end
	SOUND.fall = { { "ab.whoosh", 0.4, 1.1 }, { "ab.whoosh", 0.35, 1.25, 0.3 } }

	-- (a window, lit, where there was none; and who lives there)
	EL.shutter = "void"
	local FRAME, LAMP = rgb(58, 78, 104), rgb(255, 206, 120)
	ON.shutter = function(d, P, at)
		local c = onFloor(P, at, 3.4)
		local way = P.dir
		local side = sideOf(way)
		local life = tonumber(d.left) or 1.3
		local look = CFrame.lookAt(c, c + way)
		local function show(u: number): number
			local t = u * life
			return math.min(1, t / 0.12, math.max(0.02, (life - t) / 0.15))
		end
		local function board(size: Vector3, off: CFrame, color: Color3, turn: ((number) -> number)?)
			X.part(P, Enum.PartType.Cylinder, { Name = "Shutter", Size = size, CFrame = look, Color = color, Material = PLASTIC }, life, function(p, u)
				local k = show(u)
				p.Size = size * V(k, 1, 1)
				p.CFrame = look * (if turn then A(0, turn(u * life), 0) else CFrame.identity) * off
			end)
		end
		for _, k in { -1, 1 } do
			board(V(4.6, 0.34, 0.34), F(k * 1.7, 0, 0) * A(0, 0, pi / 2), FRAME)
			board(V(3.7, 0.34, 0.34), F(0, k * 2.2, 0), FRAME)
			-- (each leaf of the shutters, thrown open)
			for i = 1, few(P, 3, 5) do
				X.part(P, Enum.PartType.Cylinder, { Name = "Slat", Size = V(1.5, 0.3, 0.3), CFrame = look, Color = FRAME, Material = PLASTIC }, life, function(p, u)
					local t = u * life
					local open = rad(150) * ease(math.clamp((t - 0.12) / 0.2, 0, 1)) * (1 - math.clamp((t - life + 0.15) / 0.15, 0, 1))
					p.Size = V(1.5 * show(u), 0.3, 0.3)
					p.CFrame = look * F(k * 1.7, (i - 3) * 0.86, 0) * A(0, -k * open, 0) * F(-k * 0.8, 0, 0)
				end)
			end
		end
		-- (its panes, lit from inside)
		for i = 1, 4 do
			for _, k in { -1, 1 } do
				local p = c + side * (i - 2.5) * 0.8 + UP * k * 1.08
				X.line(P, p - UP * 0.96, p + UP * 0.96, 0.7, 0.7, life - 0.24, { t0 = 0.1 + i * 0.02, linger = true, color = LAMP, color1 = LAMP, tr = 0.12, bright = 3 })
			end
		end
		for i = 1, 3 do
			X.line(P, c + side * (i - 2) * 1.1, onFloor(P, c + way * 5 + side * (i - 2) * 2.4), 0.8, 1.5, life - 0.4, { t0 = 0.24, linger = true, color = LAMP, tr = 0.66, bright = 1.4 })
		end
		Fx.light(c, LAMP, 4, 10, 18, life)
	end
	SOUND.shutter = { { "plant.snap", 0.4, 0.75 }, { "holy.chime", 0.2, 0.7, 0.15 } }
	EL.hands = "void"
	ON.hands = function(d, P, at)
		local c = onFloor(P, at, 3.4)
		for i, e in d.ends or {} do
			local to = v3(e)
			local bow = ring(i, 5) * 2 + UP * 2.6
			-- (a long arm of shadow, and five fingers that close)
			X.line(P, c, to, 1.3, 0.7, 0.44, { t0 = i * 0.03, grow = true, linger = true, bend = bow, color = P.deep, color1 = P.hue, bright = 1.6 })
			X.line(P, c, to, 0.3, 0.2, 0.44, { t0 = i * 0.03, grow = true, linger = true, bend = bow, color = P.hue, color1 = P.hot, bright = 4 })
			X.later(0.14 + i * 0.03, function()
				for j = 1, few(P, 3, 5) do
					local w = ring(j, 5, i)
					X.line(P, to + w * 1.7 + UP * 1.9, to + w * 0.3 - UP * 0.9, 0.5, 0.04, 0.36, { grow = true, bend = w * 1.5, color = P.deep, color1 = P.hue, bright = 2.4 })
				end
				X.core(P, to, 0.9, { rays = 0.4 })
			end)
		end
	end
	SOUND.hands = { { "void.reverse", 0.4, 1.1 }, { "thrust.hit", 0.35, 0.85, 0.14 } }

	-- (the moon itself: a bowl of light that comes down and rolls out flat)
	EL.moonfall = "holy"
	local MOON, NIGHT = rgb(226, 234, 252), rgb(120, 160, 240)
	ON.moonfall = function(d, P, at)
		local g = onFloor(P, at)
		local top = g + UP * 17
		local side = sideOf(P.dir)
		local r = 3.4
		local function where(t: number): Vector3
			local k = math.clamp(t / 0.35, 0, 1)
			return top:Lerp(g + UP * r * 0.7, k * k)
		end
		-- (its outline and its face: rings that shrink to the poles)
		X.part(P, Enum.PartType.Ball, { Name = "Moon", Size = V(1, 1, 1) * r * 2, CFrame = F(top), Color = rgb(206, 214, 236), Material = PLASTIC }, 0.46, function(p, u)
			local t = u * 0.46
			local s = r * 2 * math.min(1, t / 0.12 + 0.2) * (1 - math.clamp((t - 0.36) / 0.1, 0, 0.98))
			p.Size = V(1, 1, 1) * s
			p.CFrame = F(where(t)) * A(0.4, t * 2, 0)
		end)
		for i = 1, few(P, 2, 4) do
			local o = (side * cos(i * 1.7) + UP * sin(i * 1.7)) * r * 0.5
			X.part(P, Enum.PartType.Ball, { Name = "Crater", Size = V(1.4, 1.4, 1.4), CFrame = F(top), Color = rgb(168, 178, 206), Material = PLASTIC }, 0.4, function(p, u)
				p.CFrame = F(where(u * 0.4) + o - P.dir * r * 0.72)
			end)
		end
		X.tail(P, function(t)
			return where(t) + UP * 1.5
		end, 0.35, { w = 5.2, lag = 0.14, color = NIGHT, color1 = MOON, tr = 0.4, bright = 1.6 })
		X.later(0.35, function()
			X.blow(P, g, 3, { R = 10 })
			X.ring(P, g, 13, { up = false })
			for i = 1, few(P, 5, 12) do
				local w = ring(i, 12)
				X.line(P, g + w * 2 + UP * 0.6, g + w * 12 + UP * 0.6, 1.5, 0.04, 0.44, { t0 = (i % 3) * 0.02, grow = true, bend = sideOf(w) * 3.2, color = NIGHT, color1 = MOON, bright = 4 })
			end
			Fx.light(g + UP * 2, NIGHT, 5, 12, 26, 0.4)
		end)
	end
	SOUND.moonfall = { { "holy.chime", 0.35, 0.8 }, { "ab.boom", 0.55, 0.95, 0.35 } }

	-- (a bridge of light from one to the other: two rails, planks, and an arch)
	EL.span = "earth"
	ON.span = function(d, P, from)
		local _, a = bodyOf(d.player)
		local _, b = bodyOf(d.on)
		local to = v3(d.to)
		local p, q = if a then a.Position else from, if b then b.Position else to
		local way = q - p
		local L = way.Magnitude
		if L < 1 then
			return
		end
		local side = sideOf(flat(way))
		local warm = if d.both then rgb(255, 206, 110) else rgb(206, 190, 156)
		local arch = UP * math.min(3, L * 0.1)
		local wide = if d.both then 1.5 else 0.9
		local function on(k: number): Vector3
			return p + way * k + arch * sin(k * pi) - UP * 1.6
		end
		local n = math.clamp(floor(L / 3.4), 3, few(P, 5, 11))
		for _, k in { -1, 1 } do
			local pts = {}
			for i = 0, few(P, 4, 8) do
				pts[i + 1] = on(i / few(P, 4, 8)) + side * k * wide
			end
			path(P, pts, if d.both then 0.42 else 0.26, 1.05, { linger = true, color = warm, color1 = P.hot, step = 0.008, bright = 3 })
		end
		for i = 1, n do
			local c = on((i - 0.5) / n)
			X.line(P, c - side * wide, c + side * wide, 0.5, 0.5, 1, { t0 = i * 0.014, grow = true, linger = true, color = warm, color1 = warm, tr = 0.35, bright = 1.8 })
			if d.both and not P.low and i % 3 == 2 then
				X.line(P, c + side * wide, c + side * wide + UP * 1.7, 0.2, 0.2, 1, { t0 = i * 0.014, grow = true, linger = true, color = warm, bright = 3 })
				X.core(P, c + side * wide + UP * 1.9, 0.4, { rays = 0.3, t0 = 0.12 })
			end
		end
	end
	SOUND.span = { { "holy.chime", 0.12, 0.75 } }

	-- (three notes round whoever has it; and one of them struck)
	local NOTE = rgb(255, 224, 140)
	local function note(P: any, f: (number) -> Vector3, life: number, size: number)
		X.part(P, nil, { Name = "Note", Round = true, Size = V(0.62, 0.46, 0.46) * size, CFrame = F(f(0)), Color = rgb(226, 176, 80), Material = PLASTIC }, life, function(p, u)
			p.CFrame = F(f(u * life)) * A(0, 0, 0.4)
		end)
		X.tail(P, function(t)
			return f(t) + UP * 0.9 * size
		end, life, { w = 0.18 * size, lag = 0.02, color = NOTE, bright = 3 })
		X.tail(P, f, life, { w = 0.26 * size, lag = 0.2, color = P.hot, color1 = P.hue, tr = 0.2, bright = 3 })
	end
	EL.hymn = "holy"
	ON.hymn = function(d, P, at)
		local _, root = bodyOf(d.on)
		local life = 1.6
		for i = 1, 3 do
			note(P, function(t)
				local c = if root and root.Parent then root.Position else at
				local a = t * 3.4 + i / 3 * pi * 2
				return c + V(cos(a) * 2.2, 0.2 + i * 0.5 + sin(t * 5 + i) * 0.25, sin(a) * 2.2)
			end, life, 1)
		end
		-- (five lines to write them on)
		local c = if root then root.Position else at
		for k = 1, few(P, 2, 5) do
			path(P, circle(c + UP * (k * 0.42 - 0.4), 2.2, few(P, 7, 12), V(1, 0, 0), V(0, 0, 1), k * 0.3), 0.09, 0.7, { t0 = k * 0.03, color = NOTE, bright = 2 })
		end
	end
	SOUND.hymn = { { "bell.chime", 0.3, 1 }, { "bell.chime", 0.26, 1.26, 0.12 }, { "bell.chime", 0.24, 1.5, 0.24 } }
	EL.chord = "holy"
	ON.chord = function(d, P, at)
		local n = tonumber(d.n) or 1
		X.core(P, at, 1 + n * 0.2, { rays = 0.6 })
		local side = sideOf(P.dir)
		for k = 1, n do
			path(P, circle(at + UP * 0.4, 1.5 + k * 1.2, few(P, 8, 14), side, UP), 0.34, 0.34, { t0 = k * 0.05, step = 0.002, color = NOTE, color1 = P.hot, bright = 4 })
		end
		note(P, function(t)
			return at + UP * (1 + t * 5) + side * sin(t * 9) * 0.6
		end, 0.6, 1.2)
	end
	SOUND.chord = { { "bell.chime", 0.34, 1.26 } }

	-- (the sun stands there; the shadow under it is gone)
	EL.noon = "fire"
	local SUN = rgb(255, 214, 104)
	ON.noon = function(d, P, at)
		local g = onFloor(P, at)
		local r = tonumber(d.radius) or 13
		local life = tonumber(d.left) or 3.2
		local sun = g + UP * 11
		X.part(P, Enum.PartType.Ball, { Name = "Sun", Size = V(1, 1, 1), CFrame = F(sun), Color = SUN, Material = PLASTIC }, life, function(p, u)
			local t = u * life
			p.Size = V(1, 1, 1) * 3 * math.max(0.02, math.min(1, t / 0.25, (life - t) / 0.3))
			p.CFrame = F(sun)
		end)
		for lap = 0, floor(life / 0.8) - 1 do
			X.later(lap * 0.8 + 0.1, function()
				local n = few(P, 6, 12)
				local side = sideOf(P.dir)
				for i = 1, n do
					local a = i / n * pi * 2 + lap * 0.13
					local w = side * cos(a) + UP * sin(a)
					X.line(P, sun + w * 1.9, sun + w * (if i % 2 == 0 then 4.4 else 3.2), 0.6, 0.04, 0.85, { grow = true, linger = true, color = SUN, color1 = P.hot, bright = 4 })
				end
				-- (its light on the floor: twelve marks, and one long hand that goes nowhere)
				for i = 1, few(P, 6, 12) do
					local w = ring(i, 12)
					X.line(P, g + w * r * 0.8, g + w * r * 0.98, 0.6, 0.6, 0.85, { linger = true, color = SUN, tr = 0.25, bright = 2 })
				end
				X.line(P, g, g + P.dir * r * 0.72, 1, 0.05, 0.85, { linger = true, color = SUN, color1 = P.hot, tr = 0.1, bright = 3 })
				for i = 1, few(P, 2, 5) do
					local w = ring(i, 5, lap) * r * 0.5
					X.line(P, sun + w * 0.2, g + w, 0.4, 1.3, 0.8, { linger = true, color = SUN, tr = 0.72, bright = 1.4 })
				end
			end)
		end
		X.ring(P, g, r * 0.95, { up = false })
		Fx.light(sun - UP * 4, SUN, 5, 10, 30, life)
	end
	SOUND.noon = { { "holy.chime", 0.45, 0.7 }, { "fire.whoosh", 0.3, 0.9, 0.1 } }

	-- (a clock's face on the floor, its hands stopped; then they catch up)
	EL.stop = "mana"
	local function face(P: any, g: Vector3, r: number, life: number)
		path(P, circle(g, r, few(P, 10, 18), V(1, 0, 0), V(0, 0, 1)), 0.3, life, { linger = true, step = 0.006, color = P.hue, bright = 3 })
		for i = 1, 12 do
			if not P.low or i % 3 == 0 then
				local w = ring(i, 12)
				X.line(P, g + w * r * 0.8, g + w * r * 0.93, if i % 3 == 0 then 0.42 else 0.2, 0.2, life, { linger = true, color = P.hot, bright = 3 })
			end
		end
	end
	ON.stop = function(d, P, at)
		local life = tonumber(d.left) or 2
		local r = 2.6 + (tonumber(d.size) or 3) * 0.6
		local g = onFloor(P, at, 0.12)
		-- (it stands as bright to the end as it began)
		local laps = math.max(1, floor(life / 0.5))
		for lap = 0, laps - 1 do
			X.later(lap * 0.5, function()
				local s = life / laps + 0.12
				face(P, g, r, s)
				X.line(P, g, g + ring(1.9, 12) * r * 0.72, 0.55, 0.1, s, { grow = lap == 0, linger = true, color = P.hot, bright = 4 })
				X.line(P, g, g + ring(10, 12) * r * 0.5, 0.8, 0.16, s, { grow = lap == 0, linger = true, color = P.hot, bright = 4 })
			end)
		end
		-- (the grains that were falling, hung where they were)
		for i = 1, few(P, 5, 12) do
			local p = at + ring(i, 12, 0.3) * (1.2 + (i * 5 % 7) * 0.32) + UP * ((i * 3 % 8) * 0.5 - 1)
			X.part(P, Enum.PartType.Ball, { Name = "Grain", Size = V(0.3, 0.3, 0.3), CFrame = F(p), Color = P.hot, Material = PLASTIC }, life, function(q, u)
				q.CFrame = F(p - UP * 2.4 * math.max(0, u - 0.94) / 0.06)
			end)
		end
		X.dome(P, g, r, 0.5, {})
	end
	SOUND.stop = { { "void.reverse", 0.4, 0.85 }, { "bell.chime", 0.3, 0.6, 0.08 } }
	EL.ticktock = "mana"
	ON.ticktock = function(d, P, at)
		local r = 2.6 + (tonumber(d.size) or 3) * 0.6
		local g = onFloor(P, at, 0.12)
		-- (both hands go round at once)
		for i = 1, few(P, 6, 12) do
			X.line(P, g, g + ring(i, 12) * r * 0.9, 0.5, 0.12, 0.2, { t0 = i * 0.016, color = P.hue, color1 = P.hot, bright = 5 })
		end
		X.later(0.16, function()
			X.blow(P, at, 2, { R = r })
			X.sparks(P, at, 3.4, { n = 12 })
		end)
	end
	SOUND.ticktock = { { "bell.chime", 0.3, 1.4 }, { "bell.chime", 0.28, 1.4, 0.08 }, { "ab.hit.heavy", 0.5, 1, 0.16 } }

	-- (the sea comes in, standing up)
	EL.wave = "water"
	ON.wave = function(d, P, from)
		local to = v3(d.to)
		local way = flat(to - from)
		local side = sideOf(way)
		local L = (to - from).Magnitude
		local g = onFloor(P, from)
		for lap = 0, few(P, 1, 3) do
			local n = few(P, 5, 9)
			for i = 1, n do
				local u = (i - (n + 1) / 2) / n
				local a = g + side * u * 12 + way * (lap * 1.1 - math.abs(u) * 2.4)
				local tall = (4.6 - math.abs(u) * 4) * (1 - lap * 0.14)
				-- (each a curl: up, over and down ahead)
				local life = 0.5
				X.line(P, a, a + way * L * 0.86 + UP * 0.3, 0.7, 1.7, life, { t0 = lap * 0.05, grow = true, bend = UP * tall, color = if lap % 2 == 0 then P.hue else P.hot, color1 = P.hot, tr = 0.12 + lap * 0.1, bright = 3 })
			end
		end
		X.later(0.3, function()
			local e = g + way * L * 0.86
			X.ring(P, e, 7, { up = false })
			for i = 1, few(P, 5, 12) do
				local w = (ring(i, 12) + way * 0.8).Unit
				X.line(P, e + side * ((i % 5) - 2) * 2, e + side * ((i % 5) - 2) * 2 + w * 3 + UP * (2.4 + i % 3), 0.7, 0.04, 0.5, { t0 = i * 0.012, grow = true, bend = UP * 1.4, color = P.hot, color1 = P.hue, bright = 3 })
			end
		end)
	end
	SOUND.wave = { { "ab.whoosh.big", 0.55, 0.85 }, { "ab.boom", 0.3, 1.2, 0.3 } }
	EL.moonpull = "holy"
	ON.moonpull = function(d, P, at)
		local r = tonumber(d.radius) or 12
		local g = onFloor(P, at)
		-- (a small moon over it, and everything leans in)
		local ch = bodyOf(d.player)
		act(K.held(ch, -9, 9, "WeaponPivotCore"), 0.55, function(t)
			return F(at + UP * (4 + sin(t * 6) * 0.3)) * A(0, t * 4, 0), 1.7 * math.min(1, t / 0.12, (0.55 - t) / 0.12 + 0.05)
		end, 6)
		for i = 1, few(P, 6, 14) do
			local w = ring(i, 14)
			X.line(P, g + w * r, g + w * 1.6, 0.6, 0.05, 0.42, { t0 = (i % 4) * 0.03, grow = true, bend = ring(i + 3.5, 14) * 2.6 + UP * 0.8, color = MOON, color1 = NIGHT, bright = 3 })
		end
		path(P, circle(g, r * 0.75, few(P, 10, 16), V(1, 0, 0), V(0, 0, 1)), 0.26, 0.4, { step = 0.004, color = NIGHT, color1 = MOON, bright = 3 })
	end
	SOUND.moonpull = { { "void.reverse", 0.32, 1.35 } }

	-- (a new notch in the blade, for good)
	EL.notch = "fire"
	ON.notch = function(d, P, at)
		local _, root = bodyOf(d.player)
		local c = (if root then root.Position else at) + UP * 3.6
		local n = tonumber(d.n) or 1
		local side = sideOf(P.dir)
		for i = 1, n do
			local x = side * (i - (n + 1) / 2) * 0.8
			X.line(P, c + x + UP * 1.1, c + x - UP * 1.1, if i == n then 0.5 else 0.3, 0.2, 1.5, { t0 = i * 0.09, grow = true, linger = true, color = P.hue, color1 = P.hot, bright = if i == n then 6 else 3 })
		end
		X.later(n * 0.09 + 0.1, function()
			X.core(P, c + side * (n - 1) * 0.4, 1.7, { rays = 1 })
			X.sparks(P, c, 3, { n = 12 })
			X.ring(P, onFloor(P, c), 6, {})
		end)
	end
	SOUND.notch = { { "blade.hit", 0.5, 0.8 }, { "bell.chime", 0.35, 0.7, 0.2 } }
	EL.notches = "fire"
	ON.notches = function(d, P, at)
		local n = tonumber(d.n) or 1
		local size = tonumber(d.size) or 3
		local side = sideOf(flat(at - v3(d.from)))
		local L = 3.4 + size * 0.7
		for i = 1, n do
			X.later(0.08 + 0.07 * i, function()
				-- (one stroke of the tally for each, side by side; the sixth goes through them all)
				local x = side * (i - 3) * 1.15
				if i < 6 then
					X.cut(P, at + x, (UP + side * 0.18).Unit, L * 0.8, 0.8, 0.36, {})
				else
					X.cut(P, at, (side + UP * 0.3).Unit, L * 1.3, 1.2, 0.42, {})
					X.core(P, at, 2, { rays = 1 })
				end
				X.sparks(P, at + x, 2, { n = 5 })
			end)
		end
	end
	SOUND.notches = { { "blade.hit", 0.45, 1.05, 0.14 }, { "blade.hit", 0.4, 1.12, 0.28 }, { "blade.hit", 0.4, 1.2, 0.42 } }

	-- (planks of light and oak, one after the other, and they come down hard)
	EL.bridge = "earth"
	local OAK, BAND = rgb(158, 112, 70), rgb(110, 108, 114)
	ON.bridge = function(d, P, from)
		local to = v3(d.to)
		local way = flat(to - from)
		local side = sideOf(way)
		local L = (to - from).Magnitude
		local life = math.clamp(tonumber(d.left) or 5, 1, 6)
		local a = onFloor(P, from, 0.16)
		-- (whole logs, side by side)
		local n = few(P, 8, math.clamp(floor(L / 0.98), 8, 16))
		local thick = math.min(1, L / n)
		local wide = 7.6
		-- (the whole of it swings down about its foot)
		local function swing(t: number): number
			local k = math.clamp(t / 0.28, 0, 1)
			local up = math.clamp((t - life + 0.35) / 0.35, 0, 1)
			return rad(86) * (1 - k * k) + rad(86) * up * up
		end
		local look = CFrame.lookAt(a, a + way)
		for i = 1, n do
			local z = -(i - 0.5) / n * L
			X.part(P, Enum.PartType.Cylinder, { Name = "Plank", Size = V(wide, thick, thick), CFrame = look, Color = OAK:Lerp(rgb(110, 74, 46), (i * 3 % 4) / 6), Material = Enum.Material.WoodPlanks }, life, function(p, u)
				p.CFrame = look * A(swing(u * life), 0, 0) * F(0, 0, z)
			end)
		end
		for _, k in { -1, 1 } do
			X.part(P, Enum.PartType.Cylinder, { Name = "PlankBand", Size = V(L, 0.42, 0.42), CFrame = look, Color = BAND, Material = PLASTIC }, life, function(p, u)
				p.CFrame = look * A(swing(u * life), 0, 0) * F(k * wide * 0.42, 0.46, -L / 2) * A(0, pi / 2, 0)
			end)
			-- (its chains, from the hand's height to the far end)
			X.line(P, a + side * k * wide * 0.5 + UP * 6, a + side * k * wide * 0.42 + way * L * 0.8, 0.24, 0.24, life - 0.4, { t0 = 0.05, grow = true, linger = true, color = BAND, color1 = P.hot, bright = 1.6 })
		end
		X.later(0.28, function()
			X.dust(P, a + way * L * 0.6, 8, { n = 12 })
			X.ring(P, a + way * L * 0.7, 7, { up = false })
			X.split(P, a + way * L * 0.8 - side * 4, a + way * L * 0.8 + side * 4, {})
			for i = 1, few(P, 3, 7) do
				local c = a + way * L * i / 7.5
				for _, k in { -1, 1 } do
					X.line(P, c + side * k * wide * 0.5, c + side * k * (wide * 0.5 + 2.6) + UP * 1.8, 1, 0.04, 0.4, { t0 = i * 0.012, grow = true, bend = UP * 0.9, color = P.hue, color1 = P.hot, bright = 3 })
				end
			end
		end)
	end
	SOUND.bridge = { { "heavy.whoosh", 0.5, 0.75 }, { "ab.boom", 0.6, 0.8, 0.28 } }

	-- (one leaf for each spray, to whoever needs it)
	EL.leaf = "life"
	ON.leaf = function(d, P, from)
		local to = v3(d.to)
		local _, root = bodyOf(d.on)
		local n = tonumber(d.n) or 1
		for i = 1, if P.low then math.min(3, n) else n do
			local arc = ring(i, math.max(3, n), 0.7) * 2.2 + UP * (2 + i % 2)
			local life = 0.55 + i * 0.05
			local function f(t: number): Vector3
				local k = math.clamp(t / life, 0, 1)
				local e = if root and root.Parent then root.Position else to
				return from:Lerp(e, ease(k)) + arc * sin(k * pi)
			end
			X.part(P, nil, { Name = "Leaf", Round = true, Size = V(0.42, 0.1, 0.86), CFrame = F(from), Color = if i % 2 == 0 then rgb(120, 190, 96) else rgb(166, 214, 110), Material = PLASTIC }, life, function(p, u)
				local at, was = f(u * life), f(math.max(0, u * life - 0.03))
				local w = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
				p.CFrame = CFrame.lookAt(at, at + w, if math.abs(w.Y) > 0.97 then V(1, 0, 0) else UP) * A(0, 0, u * 14 + i)
			end)
			X.tail(P, f, life, { w = 0.3, lag = 0.16, color = P.hue, color1 = P.hot, tr = 0.1, bright = 3 })
		end
		X.later(0.6, function()
			X.petals(P, (if root and root.Parent then root.Position else to), 1.6, few(P, 3, 6), { rise = 2, life = 0.7 })
		end)
	end
	SOUND.leaf = { { "heal.sparkle", 0.24, 1.15 } }

	-- ══ THE CLOTHES ══
	-- (the diver's air, and then it goes)
	EL.bubble = "water"
	ON.bubble = function(d, P, at)
		local _, root = bodyOf(d.on)
		local life = tonumber(d.left) or 4
		local function here(): Vector3
			return if root and root.Parent then root.Position else at
		end
		X.part(P, Enum.PartType.Ball, { Name = "Bubble", Size = V(1, 1, 1) * 7.4, CFrame = F(at), Color = rgb(150, 214, 244), Material = Enum.Material.Glass, Transparency = 0.78 }, life, function(p, u)
			local t = u * life
			p.Size = V(1, 1, 1) * (7.4 + sin(t * 5) * 0.2) * math.min(1, t / 0.2 + 0.1)
			p.CFrame = F(here() + UP * 0.2)
		end)
		for lap = 0, floor(life / 0.5) - 1 do
			X.later(lap * 0.5, function()
				local c = here() + UP * 0.2
				local side = sideOf(P.dir)
				-- (its shine: two short bows of light high on one side; and small ones going up in it)
				for _, k in { 1, 0.72 } do
					X.line(P, c + side * -3.2 * k + UP * 1.4 * k, c + side * -1.2 * k + UP * 3.3 * k, 0.3 * k, 0.05, 0.52, { linger = true, bend = side * -0.7 + UP * 0.6, color = P.hot, bright = 3 })
				end
				for i = 1, few(P, 1, 3) do
					local w = ring(i, 3, lap * 1.3) * (1 + i * 0.5)
					X.part(P, Enum.PartType.Ball, { Name = "BubbleSmall", Size = V(0.36, 0.36, 0.36), CFrame = F(c), Color = rgb(206, 240, 255), Material = Enum.Material.Glass, Transparency = 0.4 }, 0.8, function(p, u)
						p.CFrame = F(here() + w + UP * (-2 + u * 4.6))
					end)
				end
			end)
		end
		X.ring(P, onFloor(P, at), 5, {})
	end
	SOUND.bubble = { { "heal.aura", 0.4, 0.8 } }
	EL.pop = "water"
	ON.pop = function(d, P, at)
		local r = tonumber(d.radius) or 11
		local g = onFloor(P, at)
		for i = 1, few(P, 8, 18) do
			local w = (ring(i, 18, 0.2) + UP * ((i * 5 % 7) / 7 - 0.1)).Unit
			X.line(P, at + w * 3.4, at + w * r * 0.8, 1, 0.04, 0.42, { t0 = (i % 3) * 0.014, grow = true, bend = UP * -1, color = P.hue, color1 = P.hot, bright = 3 })
		end
		X.ring(P, g, r * 0.9, { up = false })
		X.ring(P, g, r * 0.55, { t0 = 0.05 })
		X.core(P, at, 1.8, { rays = 0.5 })
		X.sparks(P, at, 4, { n = 12 })
	end
	SOUND.pop = { { "ab.boom", 0.4, 1.35 }, { "ab.whoosh.big", 0.35, 1.2 } }

	-- (flowers, each with a stalk, two leaves and five petals)
	EL.garden = "life"
	local BLOOMS = { rgb(236, 110, 130), rgb(250, 200, 80), rgb(150, 130, 230), rgb(250, 240, 230), rgb(240, 150, 90) }
	ON.garden = function(d, P, at)
		local r = tonumber(d.radius) or 8
		local life = tonumber(d.left) or 6
		local g = onFloor(P, at)
		for i = 1, few(P, 5, 11) do
			local a = i * 2.39996
			local p = g + V(cos(a), 0, sin(a)) * r * math.sqrt(i / 11) * 0.95
			local tall = 1.2 + (i * 5 % 6) * 0.22
			local t0 = i * 0.05
			X.line(P, p, p + UP * tall, 0.16, 0.12, life - t0, { t0 = t0, grow = true, linger = true, bend = ring(i, 5) * 0.2, color = rgb(86, 150, 74), color1 = rgb(86, 150, 74), bright = 1 })
			local color = BLOOMS[i % 5 + 1]
			for j = 1, few(P, 3, 5) do
				local w = ring(j, few(P, 3, 5), i)
				X.part(P, nil, { Name = "Flower", Round = true, Size = V(0.34, 0.14, 0.6), CFrame = F(p), Color = color, Material = PLASTIC }, life, function(q, u)
					local t = u * life - t0
					local k = math.clamp(t / 0.4, 0, 1) * math.clamp((life - t0 - t) / 0.3, 0.03, 1)
					local c = p + UP * tall * math.max(0.05, k) + V(sin(t * 1.6 + i) * 0.1, 0, 0)
					q.Size = V(0.34, 0.14, 0.6) * math.max(0.05, k) * 1.15
					q.CFrame = CFrame.lookAt(c + w * 0.36 * k, c + w * 2) * A(rad(24), 0, 0)
				end)
			end
			X.part(P, Enum.PartType.Ball, { Name = "FlowerEye", Size = V(0.3, 0.3, 0.3), CFrame = F(p), Color = rgb(255, 226, 120), Material = PLASTIC }, life, function(q, u)
				local t = u * life - t0
				local k = math.clamp(t / 0.4, 0, 1) * math.clamp((life - t0 - t) / 0.3, 0.03, 1)
				q.CFrame = F(p + UP * (tall * math.max(0.05, k) + 0.1) + V(sin(t * 1.6 + i) * 0.1, 0, 0))
			end)
		end
		X.ring(P, g, r * 0.95, { up = false })
		for s = 0, floor(life) - 1 do
			X.later(0.5 + s, function()
				X.petals(P, g + UP * 0.6, r * 0.6, few(P, 2, 5), { rise = 2.6, life = 1 })
				for i = 1, few(P, 2, 4) do
					local w = ring(i, 4, s * 0.7) * r * 0.5
					X.line(P, g + w, g + w + UP * 3, 0.3, 0.03, 0.8, { t0 = i * 0.08, grow = true, bend = ring(i + 1, 4), color = P.hue, color1 = P.hot, tr = 0.2, bright = 2 })
				end
			end)
		end
	end
	SOUND.garden = { { "heal.sparkle", 0.4, 0.95 }, { "plant.snap", 0.25, 1.2, 0.05 } }

	-- (a puppet on four strings where you stood; the strings are cut)
	EL.puppet = "void"
	local WOOD, SUIT = rgb(206, 168, 126), rgb(120, 40, 60)
	ON.puppet = function(d, P, at)
		local g = onFloor(P, at, 0)
		local life = tonumber(d.left) or 1.2
		local look = CFrame.lookAt(g, g + P.dir)
		local cut = life - 0.24
		local bits = {
			{ V(1.2, 1.2, 1.2), V(0, 4.4, 0), WOOD, Enum.PartType.Ball, 0 }, { V(1.9, 1.5, 1.1), V(0, 2.9, 0), SUIT, Enum.PartType.Ball, 0 },
			{ V(1.6, 0.6, 0.6), V(-1.3, 3.2, 0), WOOD, Enum.PartType.Cylinder, 1 }, { V(1.6, 0.6, 0.6), V(1.3, 3.2, 0), WOOD, Enum.PartType.Cylinder, -1 },
			{ V(1.7, 0.66, 0.66), V(-0.45, 1.2, 0), SUIT, Enum.PartType.Cylinder, 2 }, { V(1.7, 0.66, 0.66), V(0.45, 1.2, 0), SUIT, Enum.PartType.Cylinder, -2 },
		}
		for i, b in bits do
			X.part(P, if b[4] == Enum.PartType.Cylinder then b[4] else nil, { Name = "Puppet", Round = b[4] == Enum.PartType.Ball or nil, Size = b[1], CFrame = look, Color = b[3], Material = PLASTIC }, life, function(p, u)
				local t = u * life
				local drop = math.clamp((t - cut) / 0.24, 0, 1)
				local jig = sin(t * 15 + i) * 0.22 * (1 - drop)
				local pos = b[2] * V(1, 1 - 0.75 * drop * drop, 1) + V(drop * (i - 3.5) * 0.5, jig, 0)
				local turn = if b[5] == 1 or b[5] == -1 then A(0, 0, b[5] * (0.5 + jig * 3)) elseif b[5] ~= 0 then A(0, 0, pi / 2 + jig * 2) else A(0, 0, jig * 0.6)
				p.Size = b[1] * math.min(1, t / 0.1 + 0.1)
				p.CFrame = look * F(pos) * turn * A(0, 0, drop * (i - 3) * 0.7)
			end)
		end
		for i, o in { V(-1.9, 3.5, 0), V(1.9, 3.5, 0), V(0, 5, 0), V(0, 3.4, 0.4) } do
			X.line(P, (look * F(o)).Position, (look * F(o * V(0.4, 0, 0) + V(0, 13, 0))).Position, 0.09, 0.06, cut, { linger = true, color = P.hot, color1 = P.hue, bright = 3 })
		end
		X.later(cut, function()
			X.cut(P, g + UP * 7, sideOf(P.dir), 3, 0.4, 0.2, {})
		end)
		X.later(life, function()
			X.blow(P, g + UP * 1.5, 2, { R = 8 })
			for i = 1, few(P, 4, 9) do
				local w = (ring(i, 9) + UP * 0.7).Unit
				X.line(P, g + UP * 1.6 + w, g + UP * 1.6 + w * 7, 0.34, 0.03, 0.5, { grow = true, bend = ring(i + 2, 9) * 2.4, color = P.hue, color1 = P.hot, bright = 4 })
			end
		end)
	end
	SOUND.puppet = { { "plant.snap", 0.3, 1.3 }, { "blade.draw", 0.35, 1.4, 0.96 }, { "ab.boom", 0.4, 1.2, 1.2 } }

	-- (the forge crew's ring of sparks)
	EL.sparks = "fire"
	ON.sparks = function(d, P, at)
		local r = tonumber(d.radius) or 11
		local g = onFloor(P, at)
		X.ring(P, g, r * 0.95, { up = false })
		X.ring(P, g, r * 0.6, { t0 = 0.05 })
		-- (a hammer of light comes down first)
		X.line(P, at + UP * 9, at + UP * 1, 0.5, 1.6, 0.2, { grow = true, color = P.hue, color1 = P.hot, bright = 5 })
		X.core(P, at + UP * 0.4, 1.6, { rays = 1 })
		for i = 1, few(P, 9, 22) do
			local w = ring(i, 22, i % 4)
			local far = r * (0.62 + (i * 7 % 10) / 24)
			X.tail(P, function(t)
				local u = t / 0.65
				return g + w * far * (1 - (1 - u) ^ 2) + UP * (0.3 + sin(u * pi) * (1.4 + (i % 4) * 0.8))
			end, 0.65, { w = 0.34, lag = 0.1, color = P.hot, color1 = P.hue, bright = 6 })
		end
	end
	SOUND.sparks = { { "ab.hit.heavy", 0.5, 1.1 }, { "fire.whoosh", 0.35, 1.2 } }

	-- (ice stands up round it, clear, with a white edge)
	-- (the floor taps back: a ring for each beat, wider every time, and splinters of black glass that jump up on it)
	EL.tap = "fire"
	ON.tap = function(d, P, at)
		local r = tonumber(d.radius) or 10
		local i = math.clamp(tonumber(d.n) or 1, 1, 4)
		local last = i == 4
		local g = onFloor(P, at, 0)
		local far = r * (if last then 0.92 else 0.28 + 0.18 * i)
		X.ring(P, onFloor(P, at), far, { up = false })
		if last then
			X.ring(P, onFloor(P, at), far * 0.55, { t0 = 0.05 })
			X.core(P, at, 1.3, { rays = 0.6 })
		end
		local n = few(P, if last then 6 else 4, if last then 13 else 5 + i)
		local life = if last then 0.62 else 0.36
		for k = 1, n do
			local w = ring(k, n, i * 0.7)
			local tall = (if last then 3.4 else 1.5 + 0.35 * i) * (0.75 + (k * 5 % 4) * 0.17)
			local root = g + w * far * (0.86 + (k % 3) * 0.08)
			X.part(P, nil, { Name = "Glass", Gem = "icicle", Size = V(0.9, tall, 0.9), CFrame = F(root), Color = rgb(50, 42, 54), Material = Enum.Material.Glass, Transparency = 0.05 }, life, function(p, u) -- art: black glass
				local up = math.min(1, u / 0.16) * (1 - math.clamp((u - 0.7) / 0.3, 0, 0.98))
				p.Size = V(0.9, tall * math.max(0.04, up), 0.9)
				p.CFrame = CFrame.lookAt(root, root + w) * A(rad(-20), 0, 0) * F(0, tall * up / 2, 0)
			end)
			if k % 2 == 0 then
				X.line(P, root, root + UP * tall * 0.8 + w * 0.5, 0.16, 0.03, life - 0.06, { t0 = 0.03, grow = true, linger = true, color = P.hot, bright = 3 })
			end
		end
		X.dust(P, onFloor(P, at), far * 0.8, { n = if last then 6 else 3 })
	end
	SOUND.tap = { { "ab.hit.heavy", 0.4, 0.8 } }
	EL.freeze = "frost"
	ON.freeze = function(d, P, at)
		local size = tonumber(d.size) or 3
		local life = tonumber(d.left) or 1.3
		local g = onFloor(P, at, 0)
		local n = few(P, 5, 9)
		for i = 1, n do
			local w = ring(i, n, 0.3)
			local tall = size * (0.9 + (i * 5 % 4) * 0.22) + 1
			local lean = w * (0.3 + (i % 3) * 0.12)
			local root = g + w * size * 0.42
			X.part(P, nil, { Name = "Ice", Gem = "icicle", Size = V(1.3, tall, 1.3), CFrame = F(root), Color = rgb(150, 206, 244), Material = PLASTIC, Transparency = 0.12 }, life, function(p, u)
				local t = u * life
				local k = math.min(1, t / 0.09) * (1 - math.clamp((t - life + 0.12) / 0.12, 0, 0.98))
				p.Size = V(1.3, tall * math.max(0.04, k), 1.3)
				p.CFrame = CFrame.lookAt(root, root + w) * A(rad(-14), 0, 0) * F(0, tall * k / 2, 0)
			end)
			X.line(P, root, root + UP * tall * 0.96 + lean, 0.2, 0.03, life - 0.1, { t0 = 0.04, grow = true, linger = true, color = P.hot, bright = 3 })
		end
		X.ring(P, g, size + 2.4, {})
		X.core(P, at, 1.2, { rays = 0.7 })
		X.later(life - 0.1, function()
			X.sparks(P, at, 3.2, { n = 12 })
			X.dust(P, g, 4, { n = 6 })
		end)
	end
	SOUND.freeze = { { "blade.hit", 0.35, 1.7 }, { "bell.chime", 0.3, 1.7, 0.04 }, { "blade.hit", 0.3, 1.5, 1.2 } }

	-- (seven stars, joined by thin lines, and down they come)
	EL.starfall = "mana"
	local STAR = rgb(236, 226, 180)
	local PLOUGH = { V(-4.6, 0.9, 0), V(-3, 1.5, 0), V(-1.6, 0.9, 0), V(0, 0.4, 0), V(0.5, -1.4, 0), V(2.9, -1.2, 0), V(3, 0.6, 0) }
	ON.starfall = function(d, P, from)
		local side = sideOf(P.dir)
		local pts = {}
		for i, p in PLOUGH do
			pts[i] = from + side * p.X + UP * p.Y
			X.core(P, pts[i], 0.55, { rays = 0.8, t0 = i * 0.03 })
		end
		for i = 1, 7 do
			local a, b = pts[i], pts[if i == 7 then 4 else i + 1]
			X.line(P, a, b, 0.1, 0.1, 0.4, { t0 = i * 0.03, grow = true, color = P.hot, bright = 2 })
		end
		for i, e in d.ends or {} do
			local to = v3(e)
			local a = pts[(i - 1) % 7 + 1]
			X.later(0.12 + 0.07 * i, function()
				X.line(P, a, to, 0.1, 1, 0.24, { grow = true, color = P.hue, color1 = STAR, bright = 5 })
				X.tail(P, function(t)
					return a:Lerp(to, math.min(1, t / 0.18) ^ 1.6)
				end, 0.2, { w = 0.7, lag = 0.09, color = STAR, color1 = P.hot, bright = 6 })
			end)
			X.later(0.3 + 0.07 * i, function()
				X.core(P, to, 1, { rays = 0.9 })
				X.sparks(P, to, 2, { n = 5 })
			end)
		end
	end
	SOUND.starfall = { { "holy.chime", 0.4, 1.3 }, { "blade.hit", 0.3, 1.5, 0.4 }, { "blade.hit", 0.3, 1.65, 0.6 } }
end
