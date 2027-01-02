--[[
	PLAYS OF THE GRAVECALLER, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysGrave does them; whoever
	was raised is a body of its own (server/HunterLive/Risen, client/Raised). Installed by
	client/PlayFxMagic4, with what that one and the others made for all of them (M).

	What each is, in one picture: a splinter that stays in and ties everybody to it; ribs that shoot up round
	one foe; two shapes of cold light that change places; one that runs in and flies apart; a thread of light
	from each of them to you; a fence of ribs; small hands that hold; a rib cage that shuts; plates of bone on
	you; one great hand; a gate with something running out of it; the whole field turned over.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local Ult: any = require(script.Parent:WaitForChild("UltFx"))
	local Bone: any = require(script.Parent:WaitForChild("BoneKit"))
	local BEAT, HOW = Ult.BEAT, Ult.HOW
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local pi, sin, min, clamp = math.pi, math.sin, math.min, math.clamp
	local round, out, tap, self_, hand = M.round, M.out, M.tap, M.self_, M.hand
	local BONE, OLD, JADE = Bone.BONE, Bone.OLD, Bone.JADE
	local function kit(): any
		return Bone.new(K.part, X.low == true)
	end
	local function side(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	local function face(at: Vector3, dir: Vector3): CFrame
		local d = V(dir.X, 0, dir.Z)
		return CFrame.lookAt(at, at + (if d.Magnitude > 0.01 then d else V(0, 0, -1)))
	end
	local function hits(I: any, r: number, most: number)
		for i, at in I.targets do
			if i == 1 then
				T.small(I, at)
			elseif i <= most then
				tap(I, at, r)
			end
		end
	end
	-- (out of the ground: quick, past where it stops, and back)
	local function grow(t: number, time: number): number
		local u = clamp(t / time, 0, 1)
		return 1 - (1 - u) ^ 3 + 0.1 * sin(u * pi)
	end
	-- splinters thrown off a place
	local function splinters(at: Vector3, way: Vector3, n: number, far: number, size: number?)
		local z = size or 1
		for i = 1, n do
			local go = (way + round(i * 2.4) * 0.9 + UP * (0.25 + 0.3 * (i % 3))).Unit
			local p = K.part({ Name = "Splinter", Shape = Enum.PartType.CornerWedge, Size = V(0.3, 1.3 + 0.3 * (i % 3), 0.3) * z, CFrame = CFrame.lookAt(at, at + go) * A(-pi / 2, 0, 0), Color = if i % 3 == 0 then OLD else BONE, Material = Enum.Material.Limestone }, 0.9)
			K.tween(p, 0.4, { CFrame = CFrame.lookAt(at + go * far, at + go * (far + 1) - UP * 0.8) * A(-pi / 2 + i, i * 0.7, 0) }, Enum.EasingStyle.Quad)
			K.tween(p, 0.35, { Transparency = 1, CFrame = F(at + go * far * 1.15 - UP * far * 0.35) * A(i, i * 2, 0) }, nil, nil, 0.42)
		end
	end
	-- a thread of cold light from one place to another, sagging a little
	local function thread(P: any, a: Vector3, b: Vector3, life: number, t0: number?, w: number?)
		X.line(P, a, b, w or 0.32, (w or 0.32) * 0.4, life, { t0 = t0, grow = true, linger = true, soft = true, bend = UP * -min(3, (b - a).Magnitude * 0.08), color = JADE, color1 = P.hot, bright = 2.4 })
	end
	-- ribs in a ring round a place, standing for `left`; ready to be moved by whoever asked
	local function ring(I: any, key: string, d: any, at: Vector3, n: number, r: number, high: number, left: number, time: number, step: ((any, number, number) -> ())?): any
		local B = kit()
		local parts, ribs = {}, {}
		for i = 1, n do
			local h = high * (0.86 + 0.16 * (i * 7 % 3))
			local s = B.rib(left + 0.8, h)
			local a = i / n * 2 * pi + 0.3
			ribs[i] = { s = s, way = round(a), t0 = (i % 4) * 0.035, high = h }
			for _, p in s.parts do
				table.insert(parts, p)
			end
		end
		local h
		h = T.stand(d, key, parts, left, function(q, dt, t)
			q.r = q.r or r
			if step then
				step(q, dt, t)
			end
			if t < time + 0.3 or q.moves then
				for _, x in ribs do
					local g = I.ground(at + x.way * q.r)
					x.s.set(face(g, -x.way) * A(q.lean or 0, 0, 0), (grow(t - x.t0, time)) * (q.k or 1))
				end
			end
		end)
		h.r = r
		return h
	end

	-- ══ point ════════════════════════════════════════════════════════════════
	ON.point = {
		throw = function(d, I)
			local P = K.lookOf(I)
			X.missile(P, I.at + UP * 0.6 + I.dir * 1.4, I.to + UP * 0.5, d.time or 0.15, "shard", { size = 1.1, color = BONE })
			X.tail(P, function(t)
				return (I.at + UP * 0.6):Lerp(I.to + UP * 0.5, min(1, t / (d.time or 0.15)))
			end, (d.time or 0.15) + 0.15, { w = 0.7, color = JADE })
		end,
		stick = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 6
			splinters(I.at, -I.dir, K.Q(4), 3)
			X.ring(P, I.at - UP * 1.5, 4)
			-- (three splinters stand in it, and turn slowly, as long as it is the one)
			local B = kit()
			local parts, foe = {}, M.onFoe and M.onFoe(I.at)
			for i = 1, 3 do
				table.insert(parts, B.piece(left + 0.5))
			end
			T.stand(d, "stick", parts, left, function(_s, _dt, t)
				local at = (if type(foe) == "function" then foe() else I.at) + UP * 0.8
				for i, p in parts do
					local w = round(i / 3 * 2 * pi + t * 0.8) * 1.5 + UP * (0.7 * sin(i * 2))
					B.lay(p, at + w * (2.2 - 0.9 * out(clamp(t / 0.12, 0, 1))), at + w * 0.35, 0.24)
				end
			end)
			for i, at in I.targets do
				if i <= 6 then
					thread(P, at + UP * 0.8, I.at + UP * 0.6, 0.45, 0.05 * i)
				end
			end
			K.landSound(I, I.at, 0.55)
		end,
		call = function(d, I)
			local P = K.lookOf(I)
			-- (cracks run round it: they are under there already)
			T.stand(d, "edge", T.edge(I, I.to, I.radius, d.time or 0.35), (d.time or 0.35) + 0.1)
			for i = 1, 5 do
				local w = round(i / 5 * 2 * pi)
				local g = I.ground(I.to)
				X.line(P, g + w * I.radius, g + w * 1.5, 0.9, 0.2, 0.4, { t0 = 0.03 * i, grow = true, fold = true, color = JADE, color1 = P.deep })
			end
			X.dust(P, I.ground(I.to), I.radius * 0.8, { n = 6 })
		end,
		strike = function(d, I)
			local P = K.lookOf(I)
			ring(I, "ribs", d, I.at, if X.low then 5 else 8, I.radius * 0.62, 6.5, 0.9, 0.12, function(q, _dt, t)
				q.moves = true
				q.lean = -0.5 * out(clamp(t / 0.16, 0, 1))
				q.k = if t > 0.6 then 1 - clamp((t - 0.6) / 0.28, 0, 1) else 1
			end)
			X.dust(P, I.ground(I.at), I.radius, { n = 7 })
			splinters(I.at, UP, K.Q(6), 5)
			hits(I, 2.4, 4)
			T.land(I, I.at, I.radius, 0.9 + 0.08 * min(6, d.k or 0))
		end,
	}
	BODY.point = { throw = hand(1), call = hand(1.1) }

	-- ══ corpse ═══════════════════════════════════════════════════════════════
	-- a shape of cold light where somebody stood
	local function shape(P: any, at: Vector3, high: number, life: number, t0: number?)
		local g = at
		X.line(P, g - UP * 2.6, g + UP * (high - 2.6), 2.2, 0.5, life, { t0 = t0, soft = true, linger = true, grow = true, color = JADE, color1 = P.deep, bright = 1.7, tr = 0.15 })
		X.line(P, g - UP * 2.4, g + UP * (high - 3), 0.7, 0.2, life * 0.8, { t0 = t0, linger = true, grow = true, color = P.hot, color1 = JADE, bright = 2.6 })
	end
	ON.corpse = {
		swap = function(_d, I)
			local P = K.lookOf(I)
			shape(P, I.at, 6.5, 0.4)
			shape(P, I.to, 6.5, 0.4)
			local mid = (I.at + I.to) / 2
			local s = side(I.dir) * min(7, (I.to - I.at).Magnitude * 0.22)
			for _, k in { -1, 1 } do
				X.line(P, if k == 1 then I.at else I.to, if k == 1 then I.to else I.at, 0.9, 0.15, 0.36, { grow = true, fold = true, bend = s * k + UP, color = JADE, color1 = P.hot, bright = 2.4 })
			end
			X.sparks(P, mid, 3)
		end,
		bones = function(d, I)
			local P = K.lookOf(I)
			local n = if X.low then 4 else 7
			local h = ring(I, "b" .. tostring(d.k), d, I.at, n, I.radius * 0.7, 4.6, 0.75, 0.1, function(q, _dt, t)
				q.moves = true
				q.lean = 0.55 -- (they burst outward, away from whoever came)
				q.k = if t > 0.45 then 1 - clamp((t - 0.45) / 0.28, 0, 1) else 1
			end)
			local _ = h
			X.dust(P, I.ground(I.at), I.radius * 0.8, { n = 5 })
			if d.k == 1 then
				T.land(I, I.at, I.radius, 0.8)
			else
				X.ring(P, I.ground(I.at), I.radius)
			end
			hits(I, 2, 3)
		end,
		run = function(d, I)
			local P = K.lookOf(I)
			local time = d.time or 0.6
			-- (it is lit from inside, and it runs)
			local function at(t: number): Vector3
				local k = clamp(t / time, 0, 1)
				local g = I.ground(I.at:Lerp(I.to, k * k * (3 - 2 * k)))
				return g + UP * (2.4 + math.abs(sin(t * 16)) * 0.8)
			end
			local B = kit()
			local cage = {}
			for i = 1, if X.low then 3 else 5 do
				cage[i] = B.piece(time + 0.3)
			end
			local heart = B.piece(time + 0.3, JADE, Enum.Material.Neon, true)
			local parts = table.clone(cage)
			table.insert(parts, heart)
			T.stand(d, "run", parts, time, function(_s, _dt, t)
				local c = at(t)
				local base = face(c, I.to - I.at)
				heart.Size = V(1, 1, 1) * (0.9 + 1.2 * clamp(t / time, 0, 1) + 0.2 * sin(t * 30))
				heart.CFrame = F(c)
				for i, p in cage do
					local y = (i - (#cage + 1) / 2) * 0.62
					B.lay(p, base * V(-1.1, y, 0.5), base * V(1.1, y - 0.2, -0.5), 0.3)
				end
			end)
			X.tail(P, at, time + 0.1, { w = 1.3, color = JADE })
			T.stand(d, "edge", T.edge(I, I.to, I.radius, time), time)
			X.later(time * 0.55, function()
				X.gather(P, I.to + UP, time * 0.45, { R = I.radius })
			end)
		end,
		burst = function(_d, I)
			local P = K.lookOf(I)
			X.blow(P, I.at, 4, { R = I.radius, spikes = "bone" })
			splinters(I.at, UP, K.Q(12), I.radius * 0.8, 1.6)
			hits(I, 3, 5)
			K.landSound(I, I.at, 1)
		end,
		rain = function(_d, I)
			local P = K.lookOf(I)
			local n = K.Q(9)
			for i = 1, n do
				local g = I.ground(I.at + round(i * 2.4) * I.radius * math.sqrt((i - 0.4) / n))
				X.line(P, g + UP * 13 + round(i) * 2, g, 0.5, 0.16, 0.2, { t0 = i * 0.018, grow = true, fold = true, color = BONE, color1 = OLD, bright = 1.2 })
				X.later(0.18 + i * 0.018, function()
					X.dust(P, g, 1.6, { n = 1 })
				end)
			end
		end,
		drink = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 7 then
					-- (out of each, over your head, and down into you)
					thread(P, at + UP * 1.2, I.at + UP * 1.4, 0.6, 0.05 * i, 0.55)
					X.air("mote", at + UP, 1.2, K.Q(3), JADE)
				end
			end
			for i = 1, if X.low then 4 else 7 do
				local w = round(i / 7 * 2 * pi)
				local g = I.ground(I.at)
				X.line(P, g + w * I.radius * 0.9, g + w * 2, 0.7, 0.1, 0.5, { t0 = 0.02 * i, grow = true, fold = true, bend = side(w) * 2, color = JADE, color1 = P.deep })
			end
			if (d.k or 0) > 0 then
				X.ring(P, I.ground(I.at), 4, { t0 = 0.25 })
			end
			for i, at in I.healed do
				if i <= 5 and M.mended then
					M.mended(I, at, 1)
				end
			end
		end,
		give = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 7 then
					thread(P, I.at + UP, at + UP * 1.2, 0.45, 0.03 * i, 0.5)
					shape(P, at + UP * 0.4, 5, 0.5, 0.15 + 0.03 * i)
				end
			end
			X.blow(P, I.at, 3, { R = I.radius, spikes = "bone" })
			K.landSound(I, I.at, 0.7)
		end,
	}
	BODY.corpse = { swap = self_(3.2, 1), run = hand(1), drink = self_(3.4, 1), give = self_(3.6, 1.1) }

	-- ══ bones ════════════════════════════════════════════════════════════════
	ON.bones = {
		-- (a fence of ribs, two rows, their points toward whoever comes)
		up = function(d, I)
			local P = K.lookOf(I)
			local left, half = d.left or 6, d.width or 9
			local B = kit()
			local n = clamp(d.k or 7, 5, if X.low then 6 else 10)
			local s = side(I.dir)
			local parts, ribs = {}, {}
			for i = 1, n do
				local u = (i - (n + 1) / 2) / ((n - 1) / 2)
				local h = 7.4 - 1.7 * u * u - 0.7 * (i % 2)
				local r = B.rib(left + 0.8, h, 1.12)
				ribs[i] = { s = r, foot = face(I.ground(I.at + s * u * half * 0.92 + I.dir * ((i % 2) * 1 - 0.5)), I.dir) * A(0, u * -0.35, 0), t0 = math.abs(u) * 0.12 }
				for _, p in r.parts do
					table.insert(parts, p)
				end
			end
			local h = T.stand(d, "wall", parts, left, function(q, _dt, t)
				if t < 0.6 then
					for _, x in ribs do
						x.s.set(x.foot, grow(t - x.t0, 0.2))
					end
				elseif q.fly then
					local u = clamp((t - q.fly) / q.time, 0, 1)
					for i, x in ribs do
						local go = q.way * (q.far * u) + UP * (2.2 * sin(u * pi) + 1)
						x.s.set(F(go) * x.foot * A(-1.15 * min(1, u * 5), 0, (i % 2 - 0.5) * u), 1)
					end
				end
			end)
			h.ribs = ribs
			for i = 1, n do
				if i % 2 == 0 then
					X.dust(P, ribs[i].foot.Position, 3, { n = 2 })
				end
			end
			X.line(P, I.ground(I.at) - s * half + UP * 0.15, I.ground(I.at) + s * half + UP * 0.15, 0.6, 0.6, 0.7, { grow = true, linger = true, color = JADE, color1 = P.hot })
			hits(I, 2.2, 3)
			K.landSound(I, I.at, 0.8)
		end,
		fly = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "wall")
			if h then
				h.fly, h.time, h.far, h.way = h.t, d.time or 0.35, I.radius, I.dir
				h.untilT = os.clock() + (d.time or 0.35)
			end
			X.wave(P, I.at, I.dir, I.radius, (d.width or 9) * 1.6)
			splinters(I.at, I.dir, K.Q(6), 8)
		end,
		land = function(_d, I)
			local P = K.lookOf(I)
			hits(I, 2.4, 5)
			splinters(I.at, I.dir + UP * 0.5, K.Q(8), 6)
			X.dust(P, I.ground(I.at), 6, { n = 4 })
			K.landSound(I, I.at, 0.7)
		end,
		-- (small hands out of the earth, that open, and close)
		reach = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 4
			local B = kit()
			local n = if X.low then 4 elseif I.me then 8 else 5
			local parts, hands = {}, {}
			for i = 1, n do
				local h = 4.2 + (i * 5 % 3) * 0.8
				local s = Bone.new(K.part, true).hand(left + 0.8, h)
				local at = if I.targets[i] then I.targets[i] + round(i * 2) * 1.4 else I.at + round(i * 2.4) * I.radius * 0.82 * math.sqrt((i - 0.3) / n)
				hands[i] = { s = s, h = h, foot = face(I.ground(at), round(i * 1.9)), t0 = (i % 4) * 0.05 }
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			local _ = B
			local h = T.stand(d, "hands", parts, left, function(q, _dt, t)
				if t - (q.seen or -1) < 1 / 30 then
					return
				end
				q.seen = t
				local grip = clamp(1.15 - (t - (q.grip or -9)) * 1.6, 0, 1)
				local down = if q.let then clamp((t - q.let) / 0.4, 0, 1) else 0
				for i, x in hands do
					local g = grow(t - x.t0, 0.24) * (1 - down)
					local sway = sin(t * 2.2 + i * 1.7) * 0.12
					x.s.set(x.foot * F(0, x.h * (0.72 * g - 1.02), 0) * A(-0.25 + sway, 0, sway), clamp(0.18 + 0.12 * sin(t * 3 + i) + grip * 0.8, 0, 1))
				end
			end)
			h.grip = 0.1
			T.stand(d, "edge", T.edge(I, I.at, I.radius, left), left)
			X.dust(P, I.ground(I.at), I.radius, { n = 7 })
			hits(I, 2, 3)
			K.landSound(I, I.at, 0.7)
		end,
		squeeze = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "hands")
			if h then
				h.grip = h.t
			end
			for i, at in I.targets do
				if i <= 5 then
					X.sparks(P, at, 1.4 + 1.2 * (d.k or 0.5))
				end
			end
			if (d.k or 0) > 0.9 then
				X.ring(P, I.ground(I.at), I.radius)
				K.landSound(I, I.at, 0.6)
			end
		end,
		let = function(d, _I)
			local h = T.held(d, "hands")
			if h then
				h.let = h.t
				h.untilT = os.clock() + 0.45
			end
		end,
		-- (a rib cage: it stands open, draws in, and shuts)
		close = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3
			local h = ring(I, "cage", d, I.at, if X.low then 8 else 14, I.radius, 10.5, left + 0.4, 0.3, function(q, _dt, t)
				q.moves = true
				if q.shut then
					local u = out(clamp((t - q.shut) / 0.14, 0, 1))
					q.r = I.radius * (0.9 - 0.4 * u)
					q.lean = -0.42 * u
					q.k = if t - q.shut > 0.5 then 1 - clamp((t - q.shut - 0.5) / 0.3, 0, 1) else 1
				else
					q.r = I.radius * (1 - 0.1 * clamp(t / left, 0, 1) + 0.012 * sin(t * 5))
				end
			end)
			local _ = h
			for i = 1, 3 do
				X.ring(P, I.ground(I.at), I.radius * (1.3 - 0.25 * i), { t0 = 0.12 * i })
			end
			X.dust(P, I.ground(I.at), I.radius, { n = 7 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, left), left)
			K.landSound(I, I.at, 0.6)
		end,
		shut = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "cage")
			if h then
				h.shut = h.t
				h.untilT = os.clock() + 0.85
			end
			X.later(0.1, function()
				X.blow(P, I.at, 3, { R = I.radius, spikes = "bone" })
				splinters(I.at + UP * 4, UP, K.Q(6), 6)
			end)
			hits(I, 2.6, 5)
			K.landSound(I, I.at, 0.95)
		end,
		-- (plates and ribs that lie round you)
		on = function(d, I)
			local P = K.lookOf(I)
			local n = clamp(d.k or 4, 1, 8)
			local left = d.left or 8
			local B = kit()
			local parts, set = {}, {}
			for i = 1, n do
				local s = B.rib(left + 0.8, 3.4, 1.5)
				set[i] = { s = s }
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			local h
			h = T.stand(d, "coat", parts, left, function(q, _dt, t)
				local c = I.caster()
				local g = out(clamp(t / 0.25, 0, 1))
				for i, x in set do
					if i <= q.n then
						local a = i / n * 2 * pi + t * 0.7
						local w = round(a)
						x.s.set(face(c + w * (4.6 - 2.1 * g) - UP * 2.1, -w) * A(0.18, 0, 0), 1)
					elseif not x.gone then
						x.gone = true
						for _, p in x.s.parts do
							p.Transparency = 1
						end
					end
				end
			end)
			h.n = n
			X.ring(P, I.ground(I.at), 5)
			splinters(I.at, UP, K.Q(4), 3)
		end,
		crack = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "coat")
			if h then
				h.n = d.k or 0
			end
			local way = I.to - I.at
			X.missile(P, I.at + UP * 0.8, I.to + UP * 0.5, 0.14, "shard", { size = 1.2, color = BONE })
			splinters(I.at + (if way.Magnitude > 1 then way.Unit * 2 else UP), if way.Magnitude > 1 then way.Unit else UP, K.Q(5), 4)
			K.landSound(I, I.at, 0.45)
		end,
		shed = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "coat")
			if h then
				h.n = 0
			end
			splinters(I.at, UP * 0.2, K.Q(4 + 2 * (d.k or 1)), I.radius * 0.8, 1.4)
			X.blow(P, I.at, 2, { R = I.radius, spikes = "bone" })
			hits(I, 2, 4)
		end,
		off = function(d, _I)
			T.drop(d.n)
		end,
		-- (ONE HAND, as big as a house: up out of the floor with everybody in it, turned over, and down)
		rise = function(d, I)
			local P = K.lookOf(I)
			local left, up = d.left or 2.6, d.time or 0.55
			local high = clamp(I.radius * 1.5, 14, 30)
			local s = kit().hand(left + 2, high)
			local g = I.ground(I.at)
			local h = T.stand(d, "hand", s.parts, left + 1, function(q, _dt, t)
				local k = out(clamp((t - up * 0.45) / (up * 0.75), 0, 1))
				local curl = 0.12 + 0.34 * clamp((t - up) / 0.5, 0, 1) + 0.03 * sin(t * 6)
				local base = face(g, I.dir)
				if q.turn then
					-- (over, palm down, and into the ground)
					local u = clamp((t - q.turn) / q.time, 0, 1)
					local w = u * u
					base = base * F(0, high * (-0.12 + 0.35 * sin(u * pi)), high * 0.42 * w) * A(-1.5 * w, 0, 0)
					curl = 0.46 + 0.2 * w
					if t - q.turn > q.time + 0.45 then
						base = base * F(0, 0, 0) - UP * high * 0.6 * clamp((t - q.turn - q.time - 0.45) / 0.6, 0, 1)
					end
				else
					base = base * F(0, high * (-0.95 + 0.83 * k), 0)
				end
				s.set(base, curl, 1.1)
			end)
			h.high = high
			T.stand(d, "edge", T.edge(I, I.at, I.radius, up), up)
			for i = 1, if X.low then 5 else 9 do
				local w = round(i / 9 * 2 * pi)
				X.line(P, g + w * 1.5, g + w * I.radius, 1.2, 0.15, up + 0.2, { t0 = 0.02 * i, grow = true, linger = true, color = JADE, color1 = P.deep })
			end
			X.later(up * 0.45, function()
				X.dust(P, g, I.radius, { n = 10 })
				X.ground(P, g, I.radius)
			end)
		end,
		lift = function(_d, I)
			local P = K.lookOf(I)
			X.ring(P, I.ground(I.at), I.radius)
			hits(I, 2.6, 4)
			K.landSound(I, I.at, 0.9)
		end,
		turn = function(d, I)
			local h = T.held(d, "hand")
			if h then
				h.turn, h.time = h.t, d.time or 0.28
				h.untilT = os.clock() + (d.time or 0.28) + 1.05
			end
			local _ = I
		end,
		slam = function(d, I)
			local P = K.lookOf(I)
			local good = d.k == 1
			X.blow(P, I.at, if good then 6 else 5, { R = I.radius, spikes = "bone" })
			splinters(I.at + UP * 2, UP, K.Q(if good then 14 else 9), I.radius * 0.7, 2)
			hits(I, 3.2, 6)
			T.land(I, I.at, I.radius * 1.2, if good then 1.5 else 1.2)
		end,
		-- (THE GATE: two great ribs bent to each other, a lantern where they meet, and the dark between)
		open = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 6
			local B = kit()
			local w = clamp((d.width or 6) * 0.4, 8, 13)
			local high = 20 + w * 0.4
			local cf = face(I.ground(I.at), I.dir)
			local parts, ribs = {}, {}
			for i = 0, 2 do
				for _, sgn in { -1, 1 } do
					local s = B.rib(left + 1, high - i * 3.2, 0.8)
					table.insert(ribs, { s = s, foot = cf * F(sgn * (w + i * 2.6), 0, i * 1.6) * A(0, sgn * pi / 2, 0), t0 = i * 0.09 })
					for _, p in s.parts do
						table.insert(parts, p)
					end
				end
			end
			local lamp = B.lantern(left + 1, 4.4)
			for _, p in lamp.parts do
				table.insert(parts, p)
			end
			local h = T.stand(d, "gate", parts, left, function(q, _dt, t)
				local down = if q.shut then clamp((t - q.shut) / 0.5, 0, 1) else 0
				if t < 0.8 or q.shut then
					for _, x in ribs do
						x.s.set(x.foot, grow(t - x.t0, 0.3) * (1 - down))
					end
				end
				lamp.set(cf * F(0, high * 0.86 * grow(t - 0.15, 0.3) - high * down * 1.2, 0) * A(0.22 * sin(t * 3.4), 0, 0.1 * sin(t * 2.3)), 0.9 + 0.15 * sin(t * 11))
			end)
			local _ = h
			X.line(P, cf * V(0, high * 0.86 + 1.6, -0.3), cf * V(0, high * 0.86 - 1.6, -0.3), 4.5, 4.5, left, { t0 = 0.4, soft = true, linger = true, color = JADE, color1 = JADE, bright = 1.6, tr = 0.3 })
			-- (the light that falls out of it)
			for i = -2, 2 do
				X.line(P, cf * V(i * w * 0.36, high * 0.62, 0.6), cf * V(i * w * 0.5, 0.2, -8), 3.4, 1.4, min(left, 5), { t0 = 0.2, soft = true, linger = true, color = JADE, color1 = P.deep, bright = 1.1, tr = 0.35 })
			end
			X.dust(P, I.ground(I.at), w * 1.6, { n = 8 })
			X.ground(P, I.ground(I.at), w)
			K.landSound(I, I.at, 1)
		end,
		-- (each time: what runs through, a row of low ribs and light, tearing the floor open)
		runs = function(d, I)
			local P = K.lookOf(I)
			local len, time, w = I.radius, d.time or 0.8, min(d.width or 6, 16)
			local s = side(I.dir)
			X.wave(P, I.at, I.dir, len, w * 1.7)
			local n = if X.low then 5 else 9
			local B = kit()
			for i = 1, n do
				local u = i / n
				X.later(time * u * 0.94, function()
					local g = I.ground(I.at + I.dir * len * u + s * w * 0.55 * ((i % 3) - 1))
					local r = B.rib(0.75, 5 + (i % 3) * 1.4, 1.1)
					T.stand(d, "r" .. tostring(d.k) .. "_" .. i, r.parts, 0.6, function(_q, _dt, t)
						r.set(face(g, I.dir) * A(-0.35, 0, 0), grow(t, 0.09) * (1 - clamp((t - 0.3) / 0.28, 0, 1)))
					end)
					if i % 2 == 0 then
						X.dust(P, g, 3, { n = 2 })
					end
				end)
			end
			for _, k in { -1, 1 } do
				X.tail(P, function(t)
					local u = clamp(t / time, 0, 1)
					return I.ground(I.at + I.dir * len * u + s * k * w * 0.6) + UP * (1.6 + sin(t * 18 + k) * 0.6)
				end, time + 0.1, { w = 1.4, color = JADE })
			end
			K.landSound(I, I.at + I.dir * 8, 0.75)
		end,
		closed = function(d, _I)
			local h = T.held(d, "gate")
			if h then
				h.shut = h.t
				h.untilT = os.clock() + 0.6
			end
		end,
	}
	BODY.bones = { up = hand(1.1), fly = hand(1.2), reach = hand(1), close = hand(1.1), on = self_(3.6, 1), open = self_(3.8, 1.2) }
	BEAT["bones.rise"] = function(I, _d, R, _W, left)
		HOW.wait(I, HOW.feet(I, I.at), R, left or 2.4)
	end
	BEAT["bones.slam"] = function(I, _d, R)
		I.beaten = true
		HOW.burst(I, HOW.feet(I, I.at), R, {})
	end
	BEAT["bones.runs"] = function(I, _d, _R, W)
		if HOW.due(I, 0.9) then
			HOW.lane(I, HOW.feet(I, I.at), I.dir, I.radius, W * 1.1, { quick = true })
		end
	end

	-- ══ wake ═════════════════════════════════════════════════════════════════
	ON.wake = {
		open = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local time = d.time or 0.45
			X.gather(P, I.at + UP, time, { R = I.radius * 0.6 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			-- (the ground opens from under your feet outward)
			for i = 1, if X.low then 6 else 11 do
				local w = round(i / 11 * 2 * pi + 0.2)
				X.line(P, g + w * 2, g + w * I.radius * (0.7 + 0.3 * (i % 2)), 1.3, 0.15, time + 0.5, { t0 = time * 0.4 * (i % 3) / 3, grow = true, linger = true, bend = side(w) * (i % 2 * 4 - 2), color = JADE, color1 = P.deep, bright = 1.8 })
			end
			if I.slot ~= "G" then
				X.dim(P, 0.25, time + 0.3)
			end
		end,
		up = function(d, I)
			local P = K.lookOf(I)
			ring(I, "field", d, I.at, if X.low then 7 else 12, I.radius * 0.8, 8.5, 1.5, 0.16, function(q, _dt, t)
				q.moves = true
				q.lean = 0.2
				q.k = if t > 1 then 1 - clamp((t - 1) / 0.45, 0, 1) else 1
			end)
			X.blow(P, I.at, 5, { R = I.radius, spikes = "bone" })
			X.air("mote", I.at, I.radius * 0.8, K.Q(18), JADE)
			hits(I, 2.6, 5)
			K.landSound(I, I.at, 1.2)
		end,
		rush = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 8 then
					X.line(P, at, I.at + round(i) * 3, 1, 0.2, 0.4, { t0 = 0.02 * i, grow = true, fold = true, color = JADE, color1 = P.hot, bend = UP * 4 })
				end
			end
			X.ring(P, I.ground(I.at), I.radius)
		end,
		hit = function(_d, I)
			local P = K.lookOf(I)
			X.blow(P, I.at, 5, { R = I.radius, spikes = "bone" })
			splinters(I.at + UP, UP, K.Q(9), I.radius * 0.6, 1.5)
			hits(I, 3, 6)
			K.landSound(I, I.at, 1.1)
		end,
	}
	-- ══ the raised themselves (client/Raised.fx: whoever's they are) ══
	-- one gets up: ribs open like fingers, the ground breaks, and cold light goes up where it stands
	local function getsUp(d: any, I: any)
		local P = K.lookOf(I)
		local great = d.form == "great"
		local g = I.ground(I.at)
		if great or (I.me and not X.low) then
			ring(I, "up", d, I.at, if great then (if X.low then 6 else 9) else 4, I.radius * 0.9, if great then 9 else 3.6, if great then 1.6 else 0.7, 0.14, function(q, _dt, t)
				q.moves = true
				local over = if great then 1.1 else 0.45
				q.lean = 0.1 + 0.75 * out(clamp((t - 0.16) / 0.3, 0, 1))
				q.k = if t > over then 1 - clamp((t - over) / 0.3, 0, 1) else 1
			end)
		end
		-- (a dozen of them get up at once: for an ordinary one it is the earth that moves, and next to no light)
		if great then
			shape(P, g + UP * 2.6, 26, 0.9)
			X.ring(P, g, I.radius * 1.2)
		end
		X.dust(P, g, I.radius, { n = if great then 8 else 3 })
		if great then
			X.blow(P, I.at + UP * 2, 5, { R = I.radius * 1.6, spikes = "bone" })
			splinters(I.at + UP, UP, K.Q(9), I.radius * 1.4, 1.6)
			K.landSound(I, I.at, 1.1)
		else
			splinters(I.at, UP, K.Q(2), 3.5, 0.8)
		end
	end
	ON.risen = {
		-- (your arm goes up: a thread of light to each of them, all at once)
		raise = function(_d, I)
			local P = K.lookOf(I)
			local from = I.caster() + UP * 2.2
			for i, at in I.targets do
				if i <= 10 then
					thread(P, from, at + UP * 0.5, 0.5, 0.012 * i, 0.5)
				end
			end
			X.ring(P, I.ground(I.at), 5)
			if #I.targets >= 3 then
				-- (three or more: the ground answers)
				X.wave(P, I.at, I.dir, 14, 10)
				X.air("mote", I.at, 9, K.Q(8), JADE)
				K.landSound(I, I.at, 0.7)
			end
		end,
		rise = getsUp,
		-- (your hand, and a ring on the ground: they come up by themselves, client/MonsterAnim)
		call = function(_d, I)
			X.ring(K.lookOf(I), I.ground(I.at), 6)
		end,
		-- (it goes under, or comes up again beside you: earth, no light)
		dust = function(_d, I)
			X.dust(K.lookOf(I), I.ground(I.at), math.max(1.5, I.radius * 0.7), { n = 2 })
		end,
		-- (it would not get up: its light sinks back)
		slip = function(_d, I)
			for i, at in I.targets do
				if i <= 6 then
					shape(K.lookOf(I), at + UP * 1.4, 5, 0.5)
				end
			end
		end,
		sink = function(d, I)
			local P = K.lookOf(I)
			shape(P, I.at + UP * 2.6, if d.form == "great" then 12 else 6, 0.45)
			X.dust(P, I.ground(I.at), I.radius * 0.8, { n = 3 })
		end,
		crumble = function(d, I)
			local P = K.lookOf(I)
			local great = d.form == "great"
			splinters(I.at + UP * 2, UP, K.Q(if great then 12 else 5), I.radius * (if great then 1.3 else 0.9), if great then 2 else 1.1)
			X.dust(P, I.ground(I.at), I.radius, { n = if great then 8 else 4 })
			if great then
				X.ring(P, I.ground(I.at), I.radius * 1.5)
				K.landSound(I, I.at, 0.9)
			end
		end,
		-- (its light goes into one that stands)
		feed = function(_d, I)
			local P = K.lookOf(I)
			thread(P, I.at + UP, I.to + UP * 1.5, 0.5, 0, 0.6)
			shape(P, I.to + UP * 0.6, 5, 0.4, 0.2)
		end,
	}
	BODY.risen = { raise = self_(3.4, 1.15), call = self_(3, 1.1) }
	BODY.wake = { open = self_(4, 1.2), rush = hand(1.3) }
	BEAT["wake.up"] = function(I, _d, R)
		I.beaten = true
		HOW.burst(I, HOW.feet(I, I.at), R, {})
	end
	BEAT["wake.hit"] = function(I, _d, R)
		HOW.burst(I, HOW.feet(I, I.at), R * 0.7, {})
	end
end
