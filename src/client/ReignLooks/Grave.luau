--[[
	THE VIGIL, DRAWN (Hunter/ReignsMore: gravecaller). A row of tall bone candles stands in the air behind
	you, one flame each: you count them at a glance. They go out one after the other when you blow them, and a
	thread runs from each to the one it killed. Every flame is small, everything big is bone (client/BoneKit).
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local pi, sin, min, clamp = math.pi, math.sin, math.min, math.clamp
local WAX = Color3.fromRGB(226, 220, 200)
local HOOD = Color3.fromRGB(38, 52, 54)
local WORN = Color3.fromRGB(62, 84, 82)

return function(G: any): any
	local X = G.X
	local Bone: any = require(script.Parent.Parent:WaitForChild("BoneKit"))
	local BONE, OLD, JADE, IRON = Bone.BONE, Bone.OLD, Bone.JADE, Bone.IRON
	local function kit(low: boolean?): any
		return Bone.new(G.K.part, low or X.low == true)
	end
	local function round(a: number): Vector3
		return V(math.cos(a), 0, math.sin(a))
	end
	local function face(at: Vector3, dir: Vector3): CFrame
		local d = V(dir.X, 0, dir.Z)
		return CFrame.lookAt(at, at + (if d.Magnitude > 0.01 then d else V(0, 0, -1)))
	end
	local function grow(t: number, time: number): number
		local u = clamp(t / time, 0, 1)
		return 1 - (1 - u) ^ 3 + 0.1 * sin(u * pi)
	end
	local function thread(P: any, a: Vector3, b: Vector3, life: number, t0: number?, w: number?)
		X.line(P, a, b, w or 0.4, 0.14, life, { t0 = t0, grow = true, linger = true, soft = true, bend = UP * min(4, (b - a).Magnitude * 0.12), color = JADE, color1 = P.hot, bright = 2.4 })
	end

	-- ── the candles ──
	local world: any = {}
	local function snuff(P: any, at: Vector3)
		X.air("smoke", at + UP * 0.8, 0.5, 1)
	end
	function world.lit(d)
		local h = G.of(d, 0)
		if h and h.max then
			for i = h.n + 1, min(d.n or 0, h.max) do
				h.since[i] = h.t
			end
			h.n, h.untilT = d.n or 0, os.clock() + 40
		else
			-- (somebody else's: three at most)
			local most = min(d.max or 4, if G.few(d) then 3 else 8)
			local parts, since = {}, {}
			for i = 1, most do
				table.insert(parts, G.solid({ As = "rod", Size = V(0.3, 1.5 + (i * 3 % 4) * 0.16, 0.3), CFrame = F(0, -500, 0), Color = if i % 2 == 0 then WAX else BONE }, 900))
				table.insert(parts, G.solid({ As = "ball", Size = V(0.26, 0.26, 0.26), CFrame = F(0, -500, 0), Color = JADE, Material = Enum.Material.Neon }, 900))
				since[i] = 0
			end
			h = G.stand(d, 0, parts, 40, function(x, _dt, t)
				local r = G.root(d)
				if not r then
					return
				end
				local shown = min(x.n, x.max)
				for i = 1, x.max do
					local wax, fire = x.parts[i * 2 - 1], x.parts[i * 2]
					if i > shown then
						G.put(wax, F(0, -500, 0))
						G.put(fire, F(0, -500, 0))
					else
						local a = math.rad(90 + (i - (x.max + 1) / 2) * min(26, 150 / x.max))
						local u = grow(t - (x.since[i] or 0), 0.35)
						local at = r.CFrame * V(math.cos(a) * 3.6, 0.9 + (1 - u) * -3 + sin(t * 1.7 + i * 1.3) * 0.1, math.sin(a) * 3.6)
						local long = wax.Size.X
						G.put(wax, F(at) * A(0, i, 0.04 * sin(t + i)))
						-- (a flame leans and shivers, it never glares)
						local z = 0.24 + 0.05 * sin(t * 11 + i * 2) + (if x.n >= x.full then 0.12 else 0)
						G.size(fire, V(z, z * 1.5, z))
						G.put(fire, F(at + UP * (long / 2 + 0.2)))
					end
				end
			end)
			h.max, h.n, h.since, h.full = most, d.n or 0, since, d.max or most
		end
		local r = G.root(d)
		if d.at and r then
			thread(G.lookAt(d, r.Position, "grave"), G.K.v3(d.at) + UP, r.Position + UP * 2.4 - r.CFrame.LookVector * 3, 0.5)
		end
		if r and G.me(d.player) then
			G.sound("fire.whoosh", r.Position, 0.16, 1.5)
		end
	end
	local function down(d: any, n: number)
		local h = G.of(d, 0)
		if not (h and h.max) then
			return
		end
		local r = G.root(d)
		if r then
			local P = G.lookAt(d, r.Position, "grave")
			for i = n + 1, min(h.n, h.max) do
				if i <= 4 then
					snuff(P, G.at(h.parts[i * 2 - 1]).Position)
				end
			end
		end
		h.n = n
		if n <= 0 then
			G.gone(d, 0, 0.3)
		end
	end
	function world.out(d)
		down(d, d.n or 0)
	end
	function world.blown(d)
		local to = G.K.v3(d.to)
		local P = G.lookAt(d, to, "grave")
		local r = G.root(d)
		local n = d.n or 1
		for i, q in d.from or {} do
			if i <= (if P.low then 4 else 8) then
				local at = G.K.v3(q)
				if r then
					thread(P, r.Position + UP * 2.2, at + UP * 1.5, 0.3, 0, 0.3)
				end
				X.line(P, at + UP * 1.4, to + UP * 0.5, 1, 0.2, 0.22, { t0 = 0.05 * i, grow = true, fold = true, color = JADE, color1 = P.hot, bright = 2.6 })
			end
		end
		X.blow(P, to, min(5, 1 + n), { t0 = 0.05 * min(6, n), R = 5 + n, spikes = "bone" })
		if r then
			X.air("smoke", r.Position + UP * 2.6, 2, min(4, n))
			G.sound("wind.burst", r.Position, 0.35, 1.3)
		end
		G.sound("earth.crack", to, 0.35 + 0.05 * n, 1.1)
		down(d, 0)
	end
	-- (a blow somebody raised took for you)
	function world.taken(d)
		if not d.at then
			return
		end
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "grave")
		local r = G.root(d)
		if r and (r.Position - at).Magnitude > 3 then
			thread(P, r.Position + UP, at + UP, 0.3, 0, 0.6)
		end
		X.sparks(P, at + UP, 3)
		if d.n then
			down(d, d.n)
		end
	end

	-- ── the moves ──
	local moves: any = {
		-- (the lantern comes round on its chain, and its light stays in the air behind it)
		swing = function(d, I, T)
			local P = G.look(I)
			local time = 0.3
			local B = kit()
			local lamp = B.lantern(time + 0.4, 2.6)
			local links = {}
			local parts = table.clone(lamp.parts)
			for i = 1, if P.low then 2 else 4 do
				links[i] = B.piece(time + 0.4, IRON, Enum.Material.Metal)
				table.insert(parts, links[i])
			end
			local turn = math.atan2(I.dir.X, I.dir.Z)
			local far = min(13, I.radius * 0.72)
			local function at(t: number): Vector3
				local u = clamp(t / time, 0, 1)
				local w = turn + 1.9 - 3.8 * (u * u * (3 - 2 * u))
				return I.at + V(math.sin(w), 0.02, math.cos(w)) * far * (0.6 + 0.4 * sin(u * pi)) + UP * (0.8 * sin(u * pi))
			end
			T.stand(d, "lamp", parts, time + 0.1, function(_h, _dt, t)
				local p = at(t)
				lamp.set(face(p, p - I.at) * A(-0.9, 0, 0), 1)
				local from = I.at + UP * 0.6
				for i, l in links do
					B.lay(l, from:Lerp(p, (i - 0.86) / #links), from:Lerp(p, (i - 0.14) / #links), 0.16)
				end
			end)
			X.tail(P, at, time + 0.25, { w = 2.4, color = JADE })
			for i, m in I.targets do
				if i <= 4 then
					X.sparks(P, m, 3, { t0 = 0.1 })
				end
			end
			X.ring(P, I.ground(I.at), I.radius, { t0 = 0.12 })
		end,
		along = function(_d, I)
			local P = G.look(I)
			for i, p in I.targets do
				if i <= 5 then
					X.line(P, p + UP, I.to + UP * 0.5, 0.9, 0.15, 0.2, { t0 = 0.03 * i, grow = true, fold = true, color = JADE, color1 = P.hot })
				end
			end
			X.blow(P, I.to, 2, { t0 = 0.12, R = 6, spikes = "bone" })
		end,
		-- (the ground lets you in, and a furrow runs to where it gives you back)
		down = function(d, I)
			local P = G.look(I)
			local g, to = I.ground(I.at), I.ground(I.to)
			X.dust(P, g, 5, { n = 4 })
			X.ring(P, g, 5)
			X.line(P, g + UP * 0.2, to + UP * 0.2, 2.4, 1.2, (d.time or 0.25) + 0.45, { grow = true, linger = true, color = JADE, color1 = P.deep })
			for i = 1, if P.low then 2 else 4 do
				X.dust(P, g:Lerp(to, i / 5), 3, { n = 2, t0 = i * 0.05 })
			end
		end,
		up = function(d, I, T)
			local P = G.look(I)
			-- (everybody's ribs open round you like a flower)
			local B = kit()
			local n = if P.low then 5 else 9
			local parts, ribs = {}, {}
			for i = 1, n do
				local s = B.rib(1.4, 7 - (i % 3) * 0.8)
				ribs[i] = s
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			local g, far = I.ground(I.at), clamp(I.radius * 0.3, 5, 11)
			T.stand(d, "open", parts, 0.95, function(_h, _dt, t)
				local k = grow(t, 0.16) * (1 - clamp((t - 0.6) / 0.35, 0, 1))
				for i, s in ribs do
					local w = round(i / n * 2 * pi)
					s.set(face(g + w * far, w) * A(-0.2, 0, 0), k)
				end
			end)
			X.blow(P, I.at, min(4, 2 + (d.k or 0) // 2), { R = I.radius, spikes = "bone" })
			for i, m in I.targets do
				if i <= 4 then
					X.sparks(P, m, 3)
				end
			end
		end,
		-- (two rows of lanterns, carried by nobody, and the earth turned up between them)
		walk = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 4
			local B = kit(true)
			local rows = if P.low then 2 elseif I.me then 4 else 3
			local lamps, parts = {}, {}
			for i = 1, rows * 2 do
				local s = B.lantern(time + 1, 1.7)
				lamps[i] = s
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			local h
			h = T.stand(d, "row", parts, time + 0.4, function(q, dt, t)
				q.at = q.at:Lerp(q.want, 1 - math.exp(-dt * 7))
				q.dir = q.dir:Lerp(q.way, 1 - math.exp(-dt * 6))
				local base = face(q.at, q.dir)
				for i, s in lamps do
					local row, side = (i - 1) // 2, if i % 2 == 0 then 1 else -1
					local step = sin(t * 7 + row * 1.4 + (if side == 1 then pi else 0))
					local u = clamp((t - row * 0.08) / 0.3, 0, 1)
					local at = base * V(side * q.half * 0.8, 0, row * 3.4 - 2)
					local g = I.ground(at)
					s.set(face(g + UP * (3.4 * u + 0.25 * step), q.dir) * A(0.12 * step, 0, 0.08 * step), u)
				end
			end)
			h.at, h.want, h.dir, h.way, h.half = I.at, I.at, I.dir, I.dir, (d.width or 10) / 2
			X.dust(P, I.ground(I.at), 7, { n = 5 })
		end,
		step = function(d, I, T)
			local P = G.look(I)
			local h = T.held(d, "row")
			if h then
				h.want, h.way = I.at, I.dir
			end
			if (d.k or 1) % 2 == 1 then
				-- (feet: a print of light on each side in turn, and small bones left standing)
				X.wave(P, I.at - I.dir * 4, I.dir, 7, if h then h.half * 2 else 9)
				X.dust(P, I.ground(I.at), 5, { n = 2 })
			end
		end,
		halt = function(d, I, T)
			T.drop(d.n, "row", 0.35)
			X.blow(G.look(I), I.at, 2, { R = 8, spikes = "bone" })
		end,
		-- (a bell of ribs hung over your head)
		bell = function(d, I, T)
			local P = G.look(I)
			local time = (d.time or 1.5) + 0.7
			local B = kit()
			local n = if P.low then 5 else 8
			local parts, ribs = {}, {}
			for i = 1, n do
				local s = B.rib(time + 0.5, 6.4, 0.9)
				ribs[i] = s
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			local clap = B.piece(time + 0.5, JADE, Enum.Material.Neon, true)
			local stem = B.piece(time + 0.5, OLD)
			table.insert(parts, clap)
			table.insert(parts, stem)
			local h = T.stand(d, "bell", parts, time, function(q, _dt, t)
				local c = I.caster() + UP * 11.5
				local k = grow(t, 0.25)
				local since = t - (q.rung or -9)
				local swing = 0.42 * sin(since * 9) * math.exp(-since * 2.4)
				local top = F(c) * A(0, 0.4, swing)
				for i, s in ribs do
					local a = i / n * 2 * pi
					-- (upside down: their points meet at the top, their feet are the mouth)
					s.set(top * A(0, a, 0) * F(0, -5 * k, 3.6 * k) * A(0.1, 0, 0), 1)
				end
				B.lay(stem, top * V(0, 1, 0), top * V(-swing * 5, -3.4, 0), 0.3)
				clap.Size = V(1.5, 1.5, 1.5) * k
				clap.CFrame = F(top * V(-swing * 5, -3.9, 0))
			end)
			h.rung = -9
			X.gather(P, I.at + UP * 8, 0.3, { R = 9 })
		end,
		ring = function(d, I, T)
			local P = G.look(I)
			local h = T.held(d, "bell")
			if h then
				h.rung = h.t
			end
			local k = d.k or 1
			X.shockwall(P, I.at, I.radius)
			X.ring(P, I.at + UP * 8, 7, { up = false })
			if k == 1 then
				X.blow(P, I.at, 4, { R = I.radius * 0.6, spikes = "bone" })
			end
			for i, p in I.targets do
				if i <= 4 then
					X.ring(P, p, 6, { t0 = 0.06 })
				end
			end
			if k > 1 then
				G.sound("bell.ring", I.at, 0.5, 0.55 + min(6, k) * 0.05)
			end
		end,
		-- (folds of old cloth that go round you, slow)
		shroud = function(d, I, T)
			local P = G.look(I)
			local left = d.time or 6
			local n = if P.low then 5 else 10
			local parts = {}
			for i = 1, n do
				-- (narrow strips, never see-through: a wide pale sheet would be drawn as light, client/FxFigure;
				-- each hangs in two lengths, so it bends where cloth does)
				local color = if i % 2 == 0 then HOOD else WORN
				for k = 1, 2 do
					table.insert(parts, G.solid({ As = if k == 1 then "sheet" else "fang", Size = V(1.05, 2.9 - (i % 3) * 0.3, if k == 1 then 0.18 else 0.14), CFrame = F(0, -500, 0), Color = if k == 1 then color else color:Lerp(IRON, 0.35), Material = Enum.Material.Fabric }, left + 1))
				end
			end
			T.stand(d, "cloth", parts, left, function(h, _dt, t)
				local c = I.caster()
				local u = grow(t, 0.4)
				for i = 1, n do
					local a = i / n * 2 * pi + t * 1.1
					local w = round(a)
					local lift = sin(t * 2.4 + i * 1.9)
					local top = face(c + w * (2.3 + 0.4 * (i % 2) + (1 - u) * 4) + UP * (2.7 + 0.2 * lift), -w) * A(-0.12, 0.4, 0)
					local long = 2.9 - (i % 3) * 0.3
					local knee = top * V(0, -long * 0.94, 0)
					G.put(h.parts[i * 2 - 1], top * F(0, -long / 2, 0))
					G.put(h.parts[i * 2], F(knee) * top.Rotation * A(-0.4 - 0.22 * lift, 0, 0.14 * lift) * F(0, -long / 2, 0))
				end
			end)
			X.blow(P, I.at, 3, { R = I.radius, spikes = "bone" })
			for i, m in I.targets do
				if i <= 5 then
					X.sparks(P, m, 2)
				end
			end
		end,
		fall = function(d, I, T)
			T.drop(d.n, "cloth", 0.4)
			X.air("smoke", I.at, 3, 3)
		end,
	}

	-- ── the ultimate: THE FIELD STANDS UP ──
	local crown: any = {
		open = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.2
			X.dim(P, 0.5, time + 1.2)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			-- (a hundred candles, lit outward from you, one ring after the other)
			local rings, wide = if P.low then 2 else 3, min(I.radius, 62) -- (what is drawn: it reaches further)
			local parts, spots = {}, {}
			for r = 1, rings do
				local n = 4 + r * (if P.low then 2 else 3)
				for i = 1, n do
					local g = I.ground(I.at + round(i / n * 2 * pi + r) * wide * (0.1 + 0.27 * r))
					local z = 1.4 + (i * 7 % 5) * 0.3
					table.insert(parts, G.solid({ As = "rod", Size = V(0.55, z, 0.55), CFrame = F(g - UP * 3), Color = if i % 2 == 0 then WAX else BONE }, time + 3))
					table.insert(parts, G.solid({ As = "ball", Size = V(0.4, 0.6, 0.4), CFrame = F(0, -500, 0), Color = JADE, Material = Enum.Material.Neon }, time + 3))
					table.insert(spots, { g = g, z = z, t0 = time * 0.24 * r })
				end
			end
			T.stand(d, "wax", parts, time + 2, function(h, _dt, t)
				for i, s in spots do
					local k = clamp((t - s.t0) / 0.2, 0, 1)
					if k > 0 then
						if not s.up then
							s.up = k >= 1
							G.put(h.parts[i * 2 - 1], F(s.g + UP * (s.z * (k - 0.5))))
						end
						G.put(h.parts[i * 2], if k >= 1 then F(s.g + UP * (s.z + 0.3 + 0.05 * sin(t * 10 + i))) else F(0, -500, 0))
					end
				end
			end)
			for i = 1, if P.low then 5 else 9 do
				local w = round(i / 9 * 2 * pi)
				X.line(P, I.ground(I.at) + w * 2, I.ground(I.at + w * wide), 1.6, 0.3, time + 0.4, { t0 = 0.04 * i, grow = true, linger = true, bend = V(-w.Z, 0, w.X) * 5, color = JADE, color1 = P.deep })
			end
			X.gather(P, I.at, time, { R = wide * 0.7, big = 1.5 })
		end,
		strike = function(d, I, T)
			local P = G.look(I)
			local k = d.k or 1
			-- (a ring of great ribs, further out and higher each time)
			local B = kit()
			local n = if P.low then 5 else 6 + k
			local far = min(I.radius, 62) * (0.14 + 0.2 * k)
			local parts, ribs = {}, {}
			-- (they come up one after another round the ring, and each is built as it comes: all fourteen in the frame it
			-- struck, three times over, were six hundred pieces made between two pictures, and the picture stood still)
			local function another(t: number)
				local i = #ribs + 1
				local s = B.rib(2.4, 13 + k * 4.5 + (i * 5 % 3) * 1.5)
				local w = round((i + k * 0.5) / n * 2 * pi)
				ribs[i] = { s = s, foot = face(I.ground(I.at + w * far), -w), t0 = t }
				for _, p in s.parts do
					table.insert(parts, p)
				end
			end
			another(0)
			another(0)
			T.stand(d, "ribs" .. k, parts, 1.9 - k * 0.2, function(_h, dt, t)
				for _ = 1, if dt > 0.025 then 2 else 1 do
					if #ribs < n then
						another(t)
					end
				end
				local back = clamp((t - (1.3 - k * 0.2)) / 0.5, 0, 1)
				for _, r in ribs do
					-- (up, it stands: it is only laid out again when it goes)
					if back > 0 or not r.up then
						r.up = t - r.t0 > 0.5 and t > 0.3
						r.s.set(r.foot * A(-0.3 * clamp(t * 4, 0, 1), 0, 0), grow(t - r.t0, 0.18) * (1 - back))
					end
				end
			end)
			X.blow(P, I.at, 3 + k, { R = I.radius * (0.4 + 0.2 * k), spikes = "bone" })
			for i, m in I.targets do
				if i <= 8 then
					X.sparks(P, m, 4, { t0 = 0.05 })
				end
			end
			if k == 3 then
				X.shockwall(P, I.at, I.radius)
			end
		end,
	}

	-- (half a rib cage stands up out of the back like a collar, a lantern hangs over one shoulder, and
	-- old cloth down behind: whoever sees it from far knows who keeps the dead)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 2 + tier
		for side = -1, 1, 2 do
			for i = 1, n do
				local out_, up = 0.55 + i * 0.36, 1.2 + (n - i) * 0.42
				local lean = math.rad(16 + i * 11) * -side
				D.add("rod", V(0.34, 1.7, 0.34), F(side * out_, up, 0.72) * A(0, 0, lean), if i == 1 then OLD else BONE)
				D.add(if side == 1 then "edge" else "blade", V(0.42, 1.7, 0.34), F(side * (out_ + 0.34 + i * 0.12), up + 1.45, 0.38) * A(math.rad(-24), 0, lean * 0.35), BONE)
			end
		end
		-- (its spine)
		for i = 1, 5 do
			D.add("rod", V(0.62, 0.3, 0.42), F(0, 1.7 - i * 0.55, 0.74), if i % 2 == 0 then OLD else BONE)
		end
		-- (a crook over the right shoulder, and what hangs from it)
		D.add("rod", V(0.2, 3.4, 0.2), F(1.5, 2.6, 0.5) * A(0, 0, math.rad(-8)), IRON, Enum.Material.Metal)
		D.add("rod", V(1.2, 0.2, 0.2), F(1.98, 4.1, 0.3) * A(0, 0.3, math.rad(-22)), IRON, Enum.Material.Metal)
		D.add("disc", V(0.8, 0.18, 0.8), F(2.4, 3.4, 0.15), IRON, Enum.Material.Metal)
		D.add("ball", V(0.52, 0.6, 0.52), F(2.4, 2.95, 0.15), JADE, Enum.Material.Neon)
		D.add("disc", V(0.8, 0.18, 0.8), F(2.4, 2.5, 0.15), IRON, Enum.Material.Metal)
		for i = 1, 2 + tier do
			D.leaf(V(0.9, 3.7 - (i % 2) * 0.6, 0.14), F((i - (3 + tier) / 2) * 0.62, -1.2, 0.72) * A(math.rad(10), 0, (i - (3 + tier) / 2) * 0.1), if i % 2 == 0 then HOOD else WORN, HOOD, Enum.Material.Fabric, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "grave", spikes = "bone" }
end
