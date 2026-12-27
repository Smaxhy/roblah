--[[
	WHAT FALLS AND WHAT WALKS, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysTimber does them.
	Installed by client/PlayFxMagic4, with what that one and the others made for all of them (M). At its end:
	how a few older plays look on a G key, now that a G move has them.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local Kit: any = require(script.Parent:WaitForChild("PlayFxBladesKit"))
	local G: any = Kit.join(K, T)
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local pi, sin, min, max, clamp = math.pi, math.sin, math.min, math.max, math.clamp
	local LAY = T.lay
	local round, look, tap, self_, hand, pop = M.round, M.look, M.tap, M.self_, M.hand, M.pop
	local UPRIGHT = A(0, 0, pi / 2) -- (a tube, stood up)

	local function hits(I: any, r: number, most: number)
		for i, at in I.targets do
			if i == 1 then
				T.small(I, at)
			elseif i <= most then
				tap(I, at, r)
			end
		end
	end
	local function side(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- chips of wood, off a place
	local WOOD = Color3.fromRGB(196, 150, 96) -- art: fresh cut wood
	local function chips(I: any, at: Vector3, way: Vector3, n: number, far: number)
		for i = 1, n do
			local go = (way + side(way) * ((i / n - 0.5) * 2.2) + UP * (0.3 + 0.5 * (i % 3))).Unit
			local p = T.solid({ Name = "Chip", Gem = if i % 2 == 0 then "fang" else "petal", Size = V(0.5, 1.5, 0.36), CFrame = look(at, go) * LAY, Color = WOOD, Material = Enum.Material.Wood }, 0.75)
			K.tween(p, 0.35, { CFrame = look(at + go * far - UP * 1.4, go) * LAY * A(i * 2.1, 0, i) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.25, { Transparency = 1 }, nil, nil, 0.45)
		end
	end

	-- ══ timber ════════════════════════════════════════════════════════════════
	ON.timber = {
		tree = function(d, I)
			local P = K.lookOf(I)
			local g, left = I.ground(I.at), d.left or 5.7
			local high = clamp((d.width or 44) * 0.8, 13, 38)
			local parts, put = M.tree(I, high, left)
			local face = 0.7
			local h
			h = T.stand(d, "tree", parts, left, function(s, dt, t)
				s.rock = max(0, s.rock - dt * 2.6)
				local lean, down = s.lean + s.rock * 0.05 * sin(t * 34), 0
				if s.fall then
					-- (slow at first, then all at once; it jumps once where it lies)
					local u = (t - s.fall.t0) / s.fall.time
					down = clamp(u, 0, 1) ^ 2.4
					lean = s.lean + (pi / 2 - 0.05 - s.lean) * down
					if u > 1 then
						lean -= 0.06 * max(0, sin((u - 1) * 7)) * math.exp(-(u - 1) * 3)
					end
					s.way = s.way:Lerp(s.fall.dir, min(1, dt * 16))
				end
				if t < 0.8 or s.rock > 0 or s.fall or t - s.seen > 0.1 then
					s.seen = t
					local way = K.flat(s.way)
					put(F(g + UP * high * 0.055 * down) * CFrame.fromAxisAngle(UP:Cross(way), lean) * A(0, face, 0), max(0.02, pop(t, 0.45)))
				end
			end)
			h.rock, h.lean, h.way, h.seen, h.high, h.g = 0, 0, I.dir, 0, high, g
			X.dust(P, g, 7, { n = 8 })
			X.ring(P, g, I.radius)
			X.later(0.16, function()
				for i = 1, K.Q(9) do
					local way = round(i / 9 * 2 * pi)
					X.line(P, g + way * 1.5, g + way * I.radius + UP * 0.4, 1, 0.1, 0.45, { grow = true, fold = true, color = P.hue, color1 = P.hot })
				end
				X.petals(P, g + UP * high * 0.7, high * 0.3, 10, { rise = 3, life = 1.5 })
			end)
			K.landSound(I, I.at, 0.8)
		end,
		-- (the axe bites: a white cut across the trunk, chips fly, and it leans a little more)
		chop = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "tree")
			local k = d.k or 1
			local g = if h then h.g else I.ground(I.at)
			local thick = if h then h.high * 0.07 else 2.4
			if h then
				h.rock, h.lean = 1, 0.028 * k
				h.way = I.dir
			end
			local at = g + UP * (2.4 + 0.5 * k) - I.dir * thick
			local s = side(I.dir)
			for j = 0, 1 do
				local tilt = UP * (if (k + j) % 2 == 0 then 1.5 else -1.5)
				X.line(P, at - s * (thick + 1.6) + tilt, at + s * (thick + 1.6) - tilt, 0.2, 1.2, 0.24, { t0 = j * 0.04, grow = true, fold = true, color = P.hot, color1 = P.hue, bright = 3 })
			end
			chips(I, at, -I.dir, K.Q(5 + k), 5)
			X.ring(P, g, I.radius)
			X.petals(P, g + UP * (if h then h.high * 0.7 else 12), 8, 4 + k * 2, { rise = 1, life = 1.5 })
			for i, foe in I.targets do
				if i <= 3 then
					tap(I, foe, 2.2)
				end
			end
			K.landSound(I, I.at, 0.35 + 0.1 * k)
		end,
		fall = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "tree")
			local time, w = d.time or 0.5, d.width or 8
			if h then
				h.fall = { t0 = h.t, time = time, dir = I.dir }
				h.untilT = os.clock() + time + 2.1
			end
			-- (where it will lie is on the floor before it is there)
			local a, b = I.ground(I.at) + UP * 0.1, I.ground(I.to) + UP * 0.1
			for j = -1, 1, 2 do
				X.line(P, a + side(I.dir) * j * w, b + side(I.dir) * j * w, 0.35, 0.35, time + 0.15, { grow = true, linger = true, color = P.hue, color1 = P.hot })
			end
			for i = 1, 3 do
				local from = I.ground(I.at) + UP * (if h then h.high else 26) * (0.5 + 0.18 * i)
				X.line(P, from, a:Lerp(b, 0.5 + 0.17 * i) + UP * 1.5, 0.3, 1.5, time * 0.8, { t0 = time * 0.35, grow = true, fold = true, color = P.hot, color1 = P.hue, bend = I.dir * 7 + UP * 5 })
			end
		end,
		crash = function(d, I)
			local P = K.lookOf(I)
			local a, b = I.ground(I.at), I.ground(I.to)
			local w = d.width or 8
			local way = b - a
			for i = 1, K.Q(7) do
				local at = a:Lerp(b, i / 7)
				X.dust(P, at, w * 1.2, { n = 3 })
				for j = -1, 1, 2 do
					X.line(P, at + side(I.dir) * j * 1.5, at + side(I.dir) * j * (w + 3) + UP * (1.5 + i % 3), 1.1, 0.1, 0.4, { t0 = 0.012 * i, grow = true, fold = true, color = P.hue, color1 = P.hot })
				end
			end
			X.petals(P, a:Lerp(b, 0.72) + UP * 2, way.Magnitude * 0.22, 18, { rise = 9, life = 1.8 })
			chips(I, a + UP * 2, I.dir, K.Q(8), 9)
			X.ring(P, a:Lerp(b, 0.75), w * 1.5)
			hits(I, 3, 6)
			T.land(I, a:Lerp(b, 0.72), w * 1.4, 1.1 + 0.12 * (d.k or 0))
		end,
	}
	BODY.timber = { tree = hand(1.2), chop = hand(1), fall = hand(1.4) }
	BEAT["timber.tree"] = function(I, _d, R)
		HOW.again(I, HOW.feet(I, I.at), R * 1.4)
	end
	BEAT["timber.crash"] = function(I, _d, _R, W)
		HOW.lane(I, HOW.feet(I, I.at), I.dir, (I.to - I.at).Magnitude, W, { quick = true, run = 0.16 })
	end

	-- ══ dome: a fortress that walks ═══════════════════════════════════════════
	-- (a length of wall, 4 long, its outer face to -Z; and the tower between two of them. Feet at the origin)
	function Kit.SHAPES.rampart()
		return {
			{ "block", V(3.6, 1.24, 0.3), F(0, 0.62, 0), 1 },
			{ "block", V(3.7, 0.22, 0.46), F(0, 1.18, 0), 4 },
			{ "block", V(0.78, 0.36, 0.34), F(-1.24, 1.45, 0), 1 },
			{ "block", V(0.78, 0.36, 0.34), F(0, 1.45, 0), 1 },
			{ "block", V(0.78, 0.36, 0.34), F(1.24, 1.45, 0), 1 },
			{ "glow", V(-1.7, 0.74, -0.18), V(1.7, 0.74, -0.18), 0.07 },
		}
	end
	function Kit.SHAPES.tower()
		return {
			{ "tube", V(1.86, 0.7, 0.7), F(0, 0.93, 0) * UPRIGHT, 2 },
			{ "tube", V(0.3, 0.96, 0.96), F(0, 1.86, 0) * UPRIGHT, 4 },
			{ "block", V(0.94, 0.3, 0.3), F(0, 2.12, 0), 1 },
			{ "block", V(0.3, 0.3, 0.94), F(0, 2.12, 0), 1 },
			{ "glow", V(0, 0.5, -0.37), V(0, 1.5, -0.37), 0.1 },
		}
	end
	local dome = ON.dome
	dome.fort = function(d, I)
		local P = K.lookOf(I)
		local left, r = d.left or 9, I.radius
		local n = 6
		local list, parts = {}, {}
		for i = 1, n do
			for _, kind in if X.low then { "rampart" } else { "rampart", "tower" } do
				local s = G.make(I, kind, left)
				table.insert(list, { s = s, a = (i + (if kind == "tower" then 0.5 else 0)) / n * 2 * pi, tower = kind == "tower" })
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
		end
		local turn = math.atan2(I.dir.Z, I.dir.X)
		local far = r * 0.93
		local h
		h = T.stand(d, "fort", parts, left + 0.4, function(s, dt, t)
			local at = I.caster()
			local was = s.at or at
			s.at = was:Lerp(at, min(1, dt * 11))
			local speed = (s.at - was).Magnitude / max(dt, 1e-3)
			s.gait += dt * min(1, speed / 8) * 9
			s.jolt = max(0, s.jolt - dt * 4)
			local g = I.ground(s.at)
			for i, x in list do
				local way = round(x.a + turn)
				local up = pop(t - 0.05 * (i % 6), 0.35)
				-- (it walks: one wall after another lifts its foot)
				local step = max(0, sin(s.gait + i * 2.1)) * 0.9 * min(1, speed / 8)
				local out_, fell, gone = far * (if x.tower then 1 else 0.87) * (1 + 0.03 * s.jolt), 0, 0
				if s.burst then
					-- (off they go, and fall on their faces)
					local u = clamp((t - s.burst.t0) / s.burst.time, 0, 1)
					out_ += (s.burst.r * 0.8 - out_) * (1 - (1 - u) ^ 2)
					fell = u * u * (if x.tower then 1.35 else 1.45)
					gone = clamp((t - s.burst.t0 - 0.62) / 0.35, 0, 1)
				end
				local foot = g + way * out_ + UP * (step - (1 - min(1, up)) * r * 0.45)
				G.set(x.s, look(foot, way) * A(-fell, 0, 0), r * 0.98)
				if gone > 0 then
					G.clear(x.s, gone)
				end
			end
		end)
		h.gait, h.jolt = 0, 0
		X.ring(P, I.ground(I.at), r)
		for i = 1, n do
			X.later(0.05 * i, function()
				X.dust(P, I.ground(I.at) + round((i + 0.5) / n * 2 * pi + turn) * far, 4, { n = 2 })
			end)
		end
		hits(I, 2.6, 4)
		K.landSound(I, I.at, 0.9)
	end
	dome.block = function(d, I)
		local P = K.lookOf(I)
		local h = T.held(d, "fort")
		if h then
			h.jolt = 1
		end
		local way = K.flat(I.to - I.at)
		local at = I.ground(I.at) + way * I.radius * 0.86 + UP * 3.4
		M.hoop(P, at, way, 3, 0.35, 0, 0.45)
		X.sparks(P, at, 5, { n = 8, dir = way })
		K.landSound(I, at, 0.3)
	end
	dome.push = function(_d, I)
		local P = K.lookOf(I)
		for i, at in I.targets do
			if i <= 3 then
				local g = I.ground(at)
				X.dust(P, g, 3, { n = 2 })
				tap(I, at, 2)
			end
		end
		for i, at in I.healed do
			if i <= 3 then
				X.ring(P, I.ground(at), 2.4, { inward = true, life = 0.4 })
			end
		end
	end
	dome.walls = function(d, I)
		local P = K.lookOf(I)
		local h = T.held(d, "fort")
		if h then
			h.burst = { t0 = h.t, time = d.time or 0.3, r = I.radius }
			h.untilT = os.clock() + 1.05
		end
		local g = I.ground(I.at)
		for i = 1, K.Q(12) do
			local way = round(i / 12 * 2 * pi)
			X.line(P, g + way * I.radius * 0.3 + UP * 1.4, g + way * I.radius * 0.95 + UP * 0.6, 0.4, 1.7, 0.4, { grow = true, fold = true, color = P.hue, color1 = P.hot })
		end
	end
	dome.fell = function(d, I)
		local P = K.lookOf(I)
		local g = I.ground(I.at)
		X.ring(P, g, I.radius)
		for i = 1, 6 do
			X.dust(P, g + round(i / 6 * 2 * pi) * I.radius * 0.8, 6, { n = 2 })
		end
		hits(I, 3, 6)
		T.land(I, I.at, I.radius, 1 + 0.07 * (d.k or 0))
	end
	BODY.dome.fort, BODY.dome.walls = self_(2.6, 0.9), hand(1.6)
	BEAT["dome.fort"] = function(I, _d, R)
		HOW.again(I, HOW.feet(I, I.at), R)
	end
	BEAT["dome.fell"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R, { self = true })
	end

	-- ══ axes, where a storm of arrows has them (client/PlayFxMagic3) ══════════
	-- (two bits on a haft; it tumbles as it goes round)
	function Kit.SHAPES.hatchet()
		local function fan(y: number, up: number): CFrame
			local at = V(0, y, 0.4)
			return CFrame.lookAt(at, at - V(0, 0, 1), V(0, up, 0)) -- (a spike behind the haft, wide at the edge)
		end
		return {
			{ "tube", V(4, 0.26, 0.26), UPRIGHT, 3 },
			{ "wedge", V(0.32, 1.3, 2), fan(2.03, 1), 1 },
			{ "wedge", V(0.32, 1.3, 2), fan(0.73, -1), 1 },
		}
	end
	-- (and one whose edge is alight: those that whirl round you. Those that fall are many at a time)
	function Kit.SHAPES.litHatchet()
		local all = Kit.SHAPES.hatchet()
		table.insert(all, { "glow", V(0, 0.1, 1.42), V(0, 2.66, 1.42), 0.14 })
		return all
	end
	M.axe = function(I: any, size: number, life: number, tumbles: boolean?): ({ BasePart }, (CFrame) -> ())
		local axe = G.make(I, if tumbles then "litHatchet" else "hatchet", life)
		local n = 0
		return table.clone(axe.parts), function(cf: CFrame)
			if tumbles then
				n += 1
				cf *= A(n * 0.32, 0, 0) -- (head over haft, as they fly)
			end
			G.set(axe, cf * F(0, -0.6 * size, 0), 4 * size)
		end
	end

	-- ══ older plays, on a G key ═══════════════════════════════════════════════
	-- (up with it, higher, and down into the middle of them)
	BEAT["juggle.spike"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.burst(I, HOW.feet(I, I.to), R, { self = false, sky = true })
		end
	end
	BEAT["guided.burst"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.burst(I, HOW.feet(I, I.at), R, { sky = true })
		end
	end
	BEAT["current.flow"] = function(I, _d, _R, W)
		if I.slot == "G" then
			HOW.lane(I, HOW.feet(I, I.at), I.dir, (I.to - I.at).Magnitude, W, { quick = true, run = 0.6 })
		end
	end
	BEAT["current.turn"] = BEAT["current.flow"]
	BEAT["current.crash"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.burst(I, HOW.feet(I, I.at), R)
		end
	end
	-- (a sun they burn a building with, a street that rings from end to end, foes on their knees)
	BEAT["sun.flare"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.burst(I, HOW.feet(I, I.at), R, { sky = true })
		end
	end
	BEAT["street.chord"] = function(I, _d, R)
		if I.slot == "G" then
			HOW.again(I, HOW.feet(I, I.at), R)
		end
	end
	BEAT["kneel.crash"] = BEAT["sun.flare"]
	BEAT["march.ride"] = function(I, d, _R, W)
		if I.slot == "G" then
			HOW.lane(I, HOW.feet(I, I.at), I.dir, (I.to - I.at).Magnitude, W, { quick = true, run = d.time or 1 })
		end
	end
end
