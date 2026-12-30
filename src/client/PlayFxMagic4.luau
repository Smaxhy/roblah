--[[
	PLAYS OF MENDING, DRAWN: the first part (BitLeveling, ORIGINAL). server/HunterLive/PlaysMagic4 does
	them. Installed by client/PlayFxMagic, with what that one and the others made for all of them (M).

	What each is, in one picture: a bandage that winds up a body; wind round a runner; a green line from hand to
	hand to hand; three rings that close; a bud of light; a halo on a foe; a clock that runs back; sparks to pick.
	Whoever is mended shows it: small crosses of light rise off them (and "+120", client/HunterLive's `mended`).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local Players = game:GetService("Players")
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE = Color3.new(1, 1, 1)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd, floor = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random, math.floor
	local round, out, look, stood, orb, nip, tap, self_, hand = M.round, M.out, M.look, M.stood, M.orb, M.nip, M.tap, M.self_, M.hand
	local onFoe, span, rim = M.onFoe, M.span, M.rim
	local HEAL = Color3.fromRGB(120, 255, 165) -- art: Health given back is green in every light

	-- ══ what these share ══════════════════════════════════════════════════════
	-- somebody was mended: crosses of light rise off them; k: 0.2 a sip, 1 a whole heal
	local function mended(I: any, at: Vector3, k: number)
		X.air("plus", at + V(0, -0.6, 0), 1.5, K.Q(2 + floor(4 * k)), HEAL)
		if k >= 0.6 then
			X.petals(K.lookOf(I), at + V(0, -1.6, 0), 1.7, 3, { rise = 4, life = 0.8 })
		end
	end
	M.mended = mended
	local function allMended(I: any, k: number, most: number?)
		for i, at in I.healed do
			if i <= (most or 5) then
				mended(I, at, k)
			end
		end
	end
	M.allMended = allMended
	-- where somebody of ours stands now, by where they stood (a Hunter's body; else that place)
	local function onFriend(at: Vector3): () -> Vector3
		local best: any, bd = nil, 6
		pcall(function()
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - at).Magnitude < bd then
					best, bd = root, (root.Position - at).Magnitude
				end
			end
		end)
		return function()
			return if best and best.Parent then best.Position else at
		end
	end
	M.onFriend = onFriend
	-- something small flies from here to there in a bow, with a tail. o: size, gem, bow, ease = "in", t0, done(at)
	local function fly(I: any, from: Vector3, to: () -> Vector3, time: number, o: any?)
		o = o or {}
		local P = K.lookOf(I)
		local size = o.size or 1
		local bow = o.bow or V((rnd() - 0.5) * 5, 3.5, (rnd() - 0.5) * 5)
		local function where(t: number): Vector3
			local k = clamp(t / time, 0, 1)
			k = if o.ease == "in" then k * k else k * k * (3 - 2 * k)
			return from:Lerp(to(), k) + bow * (4 * k * (1 - k))
		end
		X.later(o.t0, function()
			local was = from - bow * 0.1
			local B = K.body(I, 1)
			X.part(P, nil, { Name = "Mote", Gem = o.gem or "double", Size = V(0.8, 1.7, 0.8) * size, CFrame = F(from), Color = o.color or B.color, Material = B.material or NEON }, time, function(p, k)
				local at = where(k * time)
				local way = at - was
				p.CFrame = look(at, if way.Magnitude > 0.01 then way else UP) * LAY
				was = at
			end)
			X.tail(P, where, time, { w = 0.5 * size, lag = 0.16, color = o.color })
			if o.done then
				X.later(time, function()
					o.done(to())
				end)
			end
		end)
	end
	M.fly = fly

	-- a big piece in the element's own colour (with the pale one it would be a wall of white)
	local function deep(I: any, size: Vector3, cf: CFrame, life: number, gem: string?, pale: number?): BasePart
		local B, P = K.body(I, 1), K.lookOf(I)
		return T.solid({ Gem = gem, Pal = { core = P.hue, glow = P.hue:Lerp(P.hot, pale or 0.3), dark = P.deep }, Size = size, CFrame = cf, Color = P.hue, Material = B.material or Enum.Material.SmoothPlastic, Transparency = B.transparency or 0 }, life)
	end
	M.deep = deep

	-- ══ poise: a bandage that winds up a body ════════════════════════════════
	-- how high each turn sits, from the middle of the body, and which way it is tilted
	local BANDS = { { -2.1, 0.12 }, { -0.95, -0.14 }, { 0.2, 0.13 }, { 1.25, -0.1 } }
	local PIECES = 9
	ON.poise = {
		wrap = function(d, I)
			local left, turn = d.left or 1.9, d.time or 0.42
			local where = if d.k == 1 then I.caster else onFriend(I.at)
			local cloth = WHITE:Lerp(I.pal.core, 0.16)
			local band_ = K.lookOf(I).hue:Lerp(WHITE, 0.3)
			local parts = {}
			for _ = 1, #BANDS * PIECES do
				-- (a ribbon of light: a flat piece of cloth would be a plank)
				table.insert(parts, T.bar(V(0, -80, 0), V(0, -80, 1), 0.3, band_, left + 0.6, NEON, 0.2))
			end
			local roll = T.solid({ Name = "Roll", Shape = Enum.PartType.Cylinder, Size = V(0.75, 1.3, 1.3), CFrame = F(I.at), Color = cloth, Material = Enum.Material.Fabric }, left + 0.6)
			table.insert(parts, roll)
			local function hand_(t: number): Vector3
				local k = clamp(t / turn, 0, 4)
				local a = k * 2 * pi
				return where() + round(a) * 2.5 + V(0, -2.1 + k * 0.95, 0)
			end
			local h = T.stand(d, "wrap", parts, left + 0.5, function(s, _dt, t)
				local mid = where()
				for b, band in BANDS do
					local done = clamp(t / turn - (b - 1), 0, 1)
					for j = 1, PIECES do
						local p = s.parts[(b - 1) * PIECES + j]
						local a, b_ = (j - 1) / PIECES * 2 * pi, (j + 0.12) / PIECES * 2 * pi
						if done * PIECES >= j - 0.5 then
							T.layBar(p, mid + round(a) * 2.25 + V(0, band[1] + sin(a) * band[2] * 2.25, 0), mid + round(b_) * 2.25 + V(0, band[1] + sin(b_) * band[2] * 2.25, 0))
						end
					end
				end
				local at = hand_(t)
				roll.CFrame = look(at, round(clamp(t / turn, 0, 4) * 2 * pi)) * A(t * 14, 0, 0)
				roll.Transparency = if t > turn * 4 then 1 else 0
			end)
			h.where = where
			X.tail(K.lookOf(I), hand_, turn * 4, { w = 0.6, lag = 0.2, color = band_, color1 = I.pal.core, bright = 1.2 })
			K.sound("cast", I.at, 0.35, 1.2)
		end,
		turn = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 1
			X.ring(P, I.ground(I.at), 2.4 + k * 0.5, { life = 0.4 })
			mended(I, I.at, 0.25 + k * 0.2)
		end,
		tie = function(d, I)
			local P = K.lookOf(I)
			local k = d.k or 0
			T.drop(d.n, "wrap", 0.5)
			-- (a bow on it, for a moment; and it snaps)
			local mid = I.at + V(0, 0.5, 0)
			local side = V(-I.dir.Z, 0, I.dir.X)
			for s = -1, 1, 2 do
				local p = T.made(I, V(1.1, 2.3, 0.6), look(mid + I.dir * 2.4 + side * s * 0.9, side * s + UP * 0.35) * LAY, 0.75, "petal")
				K.tween(p, 0.16, { Size = V(1.6, 3.2, 0.8), CFrame = look(mid + I.dir * 2.5 + side * s * 1.5, side * s + UP * 0.35) * LAY }, Enum.EasingStyle.Back)
				K.tween(p, 0.3, { Transparency = 1 }, nil, nil, 0.4)
			end
			X.ring(P, I.ground(I.at), I.radius)
			-- (low over the floor: the healer stays to be seen)
			local low = I.ground(I.at) + UP * 1.1
			for i = 1, K.Q(6) do
				local way = round(i * pi / 3 + 0.3)
				X.line(P, low + way * 1.5, low + way * (I.radius * 0.72) - UP * 0.7, 0.34, 0.05, 0.26, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bend = UP * 0.7 })
			end
			for i, at in I.targets do
				if i <= 3 then
					tap(I, at, 2.2)
				end
			end
			mended(I, I.at, if k >= 4 then 0.55 else 0.4)
			K.landSound(I, I.at, 0.3 + k * 0.08)
		end,
		tear = function(d, I)
			local h = T.held(d, "wrap")
			local mid = if h then h.where() else I.at
			T.drop(d.n, "wrap", 0.1)
			-- (what was on it comes loose and floats down)
			local strips = {}
			for i = 1, 3 + (d.k or 0) * 2 do
				strips[i] = T.bar(mid, mid + UP, 0.42, WHITE:Lerp(I.pal.core, 0.3), 1, NEON, 0.1)
			end
			T.stand(d, "torn", strips, 0.85, function(_s, _dt, t)
				local k = min(1, t / 0.85)
				for i, p in strips do
					local at = mid + round(i * 2.4) * (1.8 + 2.4 * out(k)) + V(0, 1.2 - k * k * 4 + (i % 3) * 0.5, 0)
					local lean = A(k * 4 + i, k * 5, i):VectorToWorldSpace(V(0, 0, 0.7))
					T.layBar(p, at - lean, at + lean)
					p.Transparency = 0.1 + 0.9 * k * k
				end
			end)
			X.dust(K.lookOf(I), I.ground(mid), 2.4, { n = 4 })
		end,
	}
	BODY.poise = { wrap = self_(2.6, 0.5), tie = self_(3.6, 0.9) }

	-- ══ windrun: wind round a runner ═════════════════════════════════════════
	-- a coil of wind that goes round somebody and up them, for as long as it lasts
	local function coil(I: any, where: () -> Vector3, left: number, n: number, r: number)
		local P = K.lookOf(I)
		for j = 1, n do
			local a0, sp = j * 2 * pi / n, 8.5 + j * 0.7
			X.tail(P, function(t)
				return where() + round(a0 + t * sp) * (r + 0.35 * sin(t * 5 + j)) + V(0, -2.1 + (t * 2.6 + j * 1.3) % 4.6, 0)
			end, left, { w = 0.6, lag = 0.24, color = WHITE:Lerp(I.pal.glow, 0.5), color1 = I.pal.core, tr = 0.1 })
		end
	end
	M.coil = coil
	ON.windrun = {
		off = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5
			local g = I.ground(I.at)
			X.ring(P, g, I.radius)
			X.dust(P, g, 4, { n = 8 })
			coil(I, I.caster, left, if P.low then 2 else 3, 1.9)
			-- (feathers of wind at both heels, and a ring as wide as it catches them)
			local parts = {}
			for _ = 1, 4 do
				table.insert(parts, T.made(I, V(0.8, 2.6, 0.35), F(I.at), left, "petal"))
			end
			local edge, put = rim(K.Q(12), 0.13, I.pal.core, left, 0.45)
			for _, p in edge do
				table.insert(parts, p)
			end
			T.stand(d, "heels", parts, left + 0.1, function(h, _dt, t)
				local cf = M.stance(I)
				local beat = 0.5 + 0.5 * sin(t * 15)
				for i = 1, 4 do
					local side = if i % 2 == 0 then 1 else -1
					h.parts[i].CFrame = cf * F(side * 0.9, -2.1 + (if i > 2 then 0.55 else 0), 0.7) * A(0, side * 0.5, 0) * A(-(0.5 + beat * 0.55 + (if i > 2 then 0.35 else 0)), 0, 0) * F(0, 1.3, 0)
				end
				put(I.ground(cf.Position), I.radius * (0.97 + 0.03 * sin(t * 6)), -t * 1.4)
			end)
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		take = function(_d, I)
			local P = K.lookOf(I)
			local where = onFriend(I.to)
			X.line(P, I.at + V(0, 0.5, 0), I.to + V(0, 0.5, 0), 1.3, 0.25, 0.45, { grow = true, fold = true, bend = V(-I.dir.Z, 0.3, I.dir.X) * 2.4, color = WHITE, color1 = I.pal.core })
			coil(I, where, 1.6, 2, 1.8)
			X.ring(P, I.ground(I.to), 4.5)
			mended(I, I.to, 0.9)
			mended(I, I.at, 0.3)
			K.sound("cast", I.to, 0.35, 1.5)
		end,
		spin = function(d, I)
			-- (a small whirl takes it round: three hoops, one over the other)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			for j = 1, 3 do
				M.hoop(P, g + V(0, j * 1.5 - 0.6, 0), UP, 1.4 + j * 0.65, 0.42, (j - 1) * 0.05, 0.3)
			end
			X.tail(P, function(t)
				return g + round(t * 17) * (1.6 + t * 3) + V(0, 0.4 + t * 9, 0)
			end, 0.5, { w = 0.6, lag = 0.2 })
			if (d.k or 1) == 1 then
				tap(I, I.at, 2.6)
			end
			K.landSound(I, I.at, 0.3)
		end,
		leap = function(_d, I)
			local P = K.lookOf(I)
			local way = I.to - I.at
			K.ghost(look(I.at, I.dir), I.pal.core, 0.45)
			for j = -1, 1 do
				local side = V(-I.dir.Z, 0, I.dir.X) * j * 1.5
				X.line(P, I.at + side + V(0, 0.4 + (if j == 0 then 1.4 else 0), 0), I.to + side * 0.3 + V(0, 0.6, 0), 0.2, 1.1, 0.5, { t0 = math.abs(j) * 0.04, grow = true, fold = true, bend = UP * (2.4 + way.Magnitude * 0.06), color = I.pal.core, color1 = WHITE })
			end
			X.dust(P, I.ground(I.at), 3.5, { n = 6 })
			X.later(0.1, function()
				X.ring(P, I.ground(I.to), I.radius)
				X.petals(P, I.ground(I.to) + UP, 4, 6, { rise = 3 })
			end)
			for i, at in I.targets do
				if i <= 3 then
					T.small(I, at)
				end
			end
			K.landSound(I, I.to, 0.5)
		end,
	}
	BODY.windrun = { off = self_(3.2, 0.9), leap = hand(1.1) }

	-- ══ lifeline: from hand to hand to hand ══════════════════════════════════
	-- a point of the line between two of them: it hangs a little, and a wave runs along it
	local function along(a: Vector3, b: Vector3, k: number, t: number, i: number): Vector3
		local way = b - a
		local side = V(-way.Z, 0, way.X)
		side = if side.Magnitude > 0.1 then side.Unit else V(1, 0, 0)
		local slack = sin(k * pi)
		return a:Lerp(b, k) + side * sin(k * 7 - t * 9 + i) * 0.55 * slack + V(0, slack * (0.5 + 0.35 * sin(k * 5 - t * 7)), 0)
	end
	local LINKS, STEPS = 4, 7
	ON.lifeline = {
		line = function(d, I)
			local left = d.left or 3
			local parts, beads = {}, {}
			for _ = 1, LINKS * STEPS do
				table.insert(parts, T.bar(V(0, -60, 0), V(0, -60, 1), 0.3, I.pal.core:Lerp(I.pal.glow, 0.2), left, NEON, 0))
			end
			for i = 1, LINKS * 2 do
				local p = T.made(I, V(0.75, 1.7, 0.4), F(I.at), left, if i % 2 == 0 then "petal" else "double")
				table.insert(parts, p)
				table.insert(beads, p)
			end
			local h = T.stand(d, "line", parts, left + 0.2, function(s, dt, t)
				local me = I.caster() + V(0, 0.6, 0) + M.stance(I).LookVector * 1.4
				local list = s.list
				-- (the ends go to where they are now, and don't jump)
				for i, x in list do
					x.at = x.at:Lerp(x.goal, min(1, dt * 12))
				end
				if #list == 0 then
					-- (nobody on it: it winds round them)
					for j = 1, LINKS * STEPS do
						local a, b = (j - 1) * 0.42 - t * 5, j * 0.42 - t * 5
						local h1, h2 = -1.8 + (j - 1) * 0.13, -1.8 + j * 0.13
						local mid = I.caster()
						if j <= 26 then
							T.layBar(s.parts[j], mid + round(a) * 2.1 + V(0, h1, 0), mid + round(b) * 2.1 + V(0, h2, 0))
						end
					end
					for i, p in beads do
						local a = t * 5 + i * pi / 4
						p.CFrame = F(I.caster() + round(-a) * 2.1 + V(0, -1.8 + (i * 0.45 + t) % 3.6, 0)) * A(0, a, 0.4)
					end
					return
				end
				local from = me
				for i = 1, LINKS do
					local x = list[i]
					for j = 1, STEPS do
						local p = s.parts[(i - 1) * STEPS + j]
						if x then
							T.layBar(p, along(from, x.at, (j - 1) / STEPS, t, i), along(from, x.at, j / STEPS, t, i))
						else
							p.CFrame = F(0, -200, 0)
						end
					end
					for j = 0, 1 do
						local p = beads[i * 2 - j]
						if x then
							local k = (t * 1.5 + j * 0.5) % 1
							local a, b = along(from, x.at, k, t, i), along(from, x.at, min(1, k + 0.04), t, i)
							p.CFrame = look(a, b - a) * LAY
						else
							p.CFrame = F(0, -200, 0)
						end
					end
					from = if x then x.at else from
				end
			end)
			h.list = {}
			K.sound("cast", I.at, 0.4, 1.1)
		end,
		run = function(d, I)
			local h = T.held(d, "line")
			local P = K.lookOf(I)
			local n = if h then #h.list else 0
			if h then
				for i, at in I.targets do
					local x = h.list[i]
					if x then
						x.goal = at + V(0, 0.4, 0)
					elseif i <= LINKS then
						-- (it runs on to one more)
						h.list[i] = { at = (if i > 1 then h.list[i - 1].at else I.caster()), goal = at + V(0, 0.4, 0) }
						X.ring(P, I.ground(at), 3.4, { life = 0.4 })
						K.sound("cast", at, 0.35, 1 + i * 0.15)
					end
				end
				for i = #h.list, #I.targets + 1, -1 do
					h.list[i] = nil
				end
			end
			-- (a soft glow along it, and what it does to each of them)
			local from = I.caster() + V(0, 0.6, 0)
			for i, at in I.targets do
				if i <= n then
					X.line(P, from, at + V(0, 0.5, 0), 0.9, 0.9, 0.36, { tr = 0.45, linger = true, color = I.pal.core, bright = 1.8 })
				end
				from = at + V(0, 0.5, 0)
			end
			local friend = {}
			for _, at in I.healed do
				mended(I, at, 0.25)
				table.insert(friend, at)
			end
			for i, at in I.targets do
				local ours = false
				for _, f in friend do
					ours = ours or (f - at).Magnitude < 0.5
				end
				if not ours and i <= 3 then
					nip(I, at, 0.8)
				end
			end
			if #I.targets == 0 then
				mended(I, I.caster(), 0.2)
			end
		end,
		snap = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "line", 0.12)
			local from = I.caster() + V(0, 0.6, 0)
			for i, at in I.targets do
				X.line(P, from, at + V(0, 0.5, 0), 0.4, 1.6, 0.4, { t0 = (i - 1) * 0.06, grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core, bend = V(0, 1, 0) })
				local spot = at
				X.later(i * 0.06, function()
					X.ring(P, I.ground(spot), 5)
				end)
				from = at + V(0, 0.5, 0)
			end
			for _, at in I.healed do
				X.blessed(P, at)
			end
			for i, at in I.targets do
				local ours = false
				for _, f in I.healed do
					ours = ours or (f - at).Magnitude < 0.5
				end
				if not ours and i <= 3 then
					T.small(I, at)
				end
			end
			if #I.healed == 0 then
				mended(I, I.caster(), 0.8)
			end
			K.landSound(I, I.at, 0.4)
		end,
	}
	BODY.lifeline = { line = hand(1), snap = hand(1.1) }

	-- ══ pace: three rings that close ═════════════════════════════════════════
	local HERE = 2.7 -- where a ring is shut: right round your feet
	ON.pace = {
		rings = function(d, I)
			local beat, n = d.time or 0.95, d.k or 3
			local left = beat * n + 0.35
			local speed = max(6, (I.radius - HERE) * 0.62) / beat
			local all, puts = {}, {}
			for i = 1, n do
				local parts, put = rim(K.Q(20), 0.34, if i == 2 then I.pal.core else I.pal.glow, left, 0.5)
				puts[i] = { parts, put }
				for _, p in parts do
					table.insert(all, p)
				end
			end
			local here, putHere = rim(10, 0.2, WHITE, left, 0.25)
			for _, p in here do
				table.insert(all, p)
			end
			local h = T.stand(d, "rings", all, left, function(s, _dt, t)
				local g = I.ground(I.caster())
				putHere(g + V(0, 0.05, 0), HERE, t * 0.5)
				for i, x in puts do
					local wait = beat * i - t
					local r = HERE + speed * wait
					if wait < -0.24 or s.done >= i then
						for _, p in x[1] do
							p.CFrame = F(0, -200, 0)
						end
					else
						-- (brighter the nearer it is to shutting)
						local near = clamp(1 - wait / beat, 0, 1)
						x[2](g + V(0, 0.08, 0), max(HERE, r), i * 0.4)
						for _, p in x[1] do
							p.Transparency = 0.72 - 0.72 * near
						end
					end
				end
			end)
			h.done = 0
			K.sound("cast", I.at, 0.35, 0.9)
		end,
		breath = function(d, I)
			local P = K.lookOf(I)
			local h = T.held(d, "rings")
			if h then
				h.done = d.k or 1
			end
			local g = I.ground(I.at)
			if d.of == 1 then
				-- (in time: it goes out of you as a wave of light, wider each time)
				local k = d.k or 1
				X.ring(P, g, I.radius)
				X.ring(P, g, I.radius * 0.6, { t0 = 0.08 })
				for i = 1, K.Q(9) do
					local way = round(i * 2 * pi / 9 + k)
					local p = T.made(I, V(1.3, 2.6 + k * 0.4, 0.6), stood(g + way * 2, 2.6, way * 0.4, 0), 0.6, "petal")
					K.tween(p, 0.4, { CFrame = stood(g + way * I.radius * 0.62, 2.6, way * 0.9, 0) }, Enum.EasingStyle.Quad)
					K.tween(p, 0.28, { Transparency = 1 }, nil, nil, 0.26)
				end
				X.petals(P, I.at, 3, 4, { rise = 3 })
				allMended(I, 0.7)
				K.landSound(I, I.at, 0.25)
			else
				X.ring(P, g, I.radius * 0.4, { life = 0.35 })
				allMended(I, 0.25)
			end
			for i, at in I.targets do
				if i <= 3 then
					nip(I, at, if d.of == 1 then 1.1 else 0.7)
				end
			end
		end,
		clear = function(_d, I)
			local P = K.lookOf(I)
			for i, at in I.healed do
				if i <= 5 then
					X.blessed(P, at)
				end
			end
			K.pillar(I.ground(I.at), 3.4, 26, I.pal.glow, 0.8)
			X.ring(P, I.ground(I.at), I.radius * 1.15, { t0 = 0.05 })
			X.plumes(P, I.ground(I.at), 6, { life = 1 })
			K.sound("cast", I.at, 0.5, 1.6)
		end,
	}
	BODY.pace = { rings = self_(3, 0.6) }

	-- ══ dome: a bud of light ═════════════════════════════════════════════════
	local LEAVES = 8
	-- one leaf of the bud: `open` 0 shut over your head, 1 laid out flat
	local function leaf(mid: Vector3, r: number, i: number, open: number, tall: number): CFrame
		local way = round(i / LEAVES * 2 * pi + 0.2)
		local foot = mid + way * r * (0.98 + open * 0.15)
		return CFrame.lookAt(foot, foot - way) * A(-0.4 + open * 1.6, 0, 0) * F(0, tall / 2, 0)
	end
	ON.dome = {
		rise = function(d, I)
			local left, r = d.left or 5, I.radius
			local g = I.ground(I.at)
			local tall, wide = r * 1.12, r * 0.86
			local parts = {}
			for i = 1, LEAVES do
				local p = deep(I, V(wide * 0.2, tall * 0.2, r * 0.12), leaf(g, r, i, 0.9, tall * 0.2), left + 0.6, "petal")
				p.Transparency = 0.45
				K.tween(p, 0.4, { Size = V(wide, tall, r * 0.16), CFrame = leaf(g, r, i, 0, tall) }, Enum.EasingStyle.Back, nil, i * 0.015)
				table.insert(parts, p)
			end
			local edge, put = rim(K.Q(22), 0.22, I.pal.core, left, 0.15)
			put(g + V(0, 0.08, 0), r)
			for _, p in edge do
				table.insert(parts, p)
			end
			local h = T.stand(d, "bud", parts, left + 0.6, function(s, dt, t)
				if s.open or t < 0.5 then
					return
				end
				-- (it breathes; and what was struck glows, then clears again)
				put(g + V(0, 0.08, 0), r, t * 0.25)
				for i = 1, LEAVES do
					local p = s.parts[i]
					s.hot[i] = max(0, (s.hot[i] or 0) - dt * 2.4)
					p.CFrame = leaf(g, r, i, 0.02 * sin(t * 2 + i) - s.hot[i] * 0.06, tall)
					p.Transparency = 0.74 - 0.5 * s.hot[i]
				end
			end)
			h.hot, h.tall, h.mid, h.r = {}, tall, g, r
			local P = K.lookOf(I)
			X.ring(P, g, r)
			X.petals(P, g + UP, r * 0.6, 8, { rise = 6 })
			K.sound("cast", I.at, 0.55, 0.9)
		end,
		bump = function(d, I)
			local h = T.held(d, "bud")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			for i, at in I.targets do
				local way = K.flat(at - I.at)
				local spot = g + way * I.radius
				if h then
					local a = (math.atan2(way.Z, way.X) - 0.2) / (2 * pi) * LEAVES
					h.hot[(floor(a + 0.5) - 1) % LEAVES + 1] = 1
				end
				if i <= 4 then
					M.hoop(P, spot + V(0, 2.6, 0), way, 2.2, 0.4, 0, 0.3)
					X.line(P, spot + V(0, 2.4, 0), at + V(0, 1, 0), 1.2, 0.2, 0.3, { grow = true, fold = true, color = I.pal.glow, color1 = I.pal.core })
					if d.k == 1 then
						T.small(I, at)
					else
						tap(I, at, 2.2, way)
					end
				end
			end
			K.landSound(I, I.at, 0.35)
		end,
		burst = function(d, I)
			local h = T.held(d, "bud")
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if h then
				-- (it opens: every leaf goes over and lies down round you)
				h.open = true
				h.untilT = os.clock() + 0.55
				for i = 1, LEAVES do
					local p = h.parts[i]
					local way = round(i / LEAVES * 2 * pi + 0.2)
					p.Transparency = 0.25
					K.tween(p, 0.34, { CFrame = leaf(h.mid + way * (I.radius - h.r), h.r, i, 0.85, h.tall) }, Enum.EasingStyle.Quad)
					K.tween(p, 0.3, { Transparency = 1 }, nil, nil, 0.24)
				end
			end
			X.ring(P, g, I.radius)
			X.petals(P, g + UP * 2, I.radius * 0.7, 14, { rise = 6 })
			for i, at in I.targets do
				if i <= 3 then
					T.small(I, at)
				end
			end
			if d.k == 2 then
				X.ring(P, g, I.radius * 0.7, { t0 = 0.07 })
				X.sparks(P, g + UP, I.radius * 0.8, { n = 24 })
				K.pillar(g, 4, 24, I.pal.glow, 0.5)
				T.land(I, I.at, I.radius * 0.6, 1)
			end
			K.landSound(I, I.at, if d.k == 2 then 0.7 else 0.4)
		end,
	}
	BODY.dome = {
		rise = function(_d, I, P, B)
			B.wall(P, I.at, clamp(I.radius, 5, 20), 0.8)
		end,
		burst = function(_d, I, P, B)
			B.wall(P, I.at, clamp(I.radius, 5, 22), 1.1)
		end,
	}

	-- ══ mercy: a halo on a foe ═══════════════════════════════════════════════
	ON.mercy = {
		seal = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 5
			local where = onFoe(I.to)
			X.line(P, I.at + V(0, 0.6, 0), I.to + V(0, 1, 0), 0.3, 1.4, 0.4, { grow = true, fold = true, color = WHITE, color1 = I.pal.core, bend = UP * 1.6 })
			-- (a ring of light over its head with points on it, one round its feet)
			local parts = {}
			local halo, put = rim(10, 0.34, I.pal.glow, left, 0)
			local feet, putFeet = rim(K.Q(12), 0.2, I.pal.core, left, 0.2)
			for _, list in { halo, feet } do
				for _, p in list do
					table.insert(parts, p)
				end
			end
			local rays = {}
			for i = 1, 6 do
				rays[i] = T.made(I, V(0.5, 1.7, 0.5), F(I.to), left, "double")
				table.insert(parts, rays[i])
			end
			local big = if d.k == 2 then 1.8 else 1
			local h = T.stand(d, "halo", parts, left + 0.1, function(_s, _dt, t)
				local at = where()
				local high = at + V(0, (3.6 + 0.15 * sin(t * 3)) * big, 0)
				local come = out(min(1, t / 0.3))
				put(high + V(0, (1 - come) * 6, 0), 1.7 * big * (2 - come), t * 1.2)
				putFeet(I.ground(at) + V(0, 0.08, 0), 3 * big, -t * 0.8)
				for i, p in rays do
					local way = round(i * pi / 3 + t * 1.2)
					p.CFrame = look(high + V(0, (1 - come) * 6, 0) + way * 2.5 * big, way) * LAY
				end
			end)
			h.where = where
			X.later(0.12, function()
				tap(I, I.to, 3)
				X.ring(P, I.ground(I.to), 5 * big)
			end)
			K.sound("cast", I.at, 0.5, 1.1)
			K.landSound(I, I.to, 0.4)
		end,
		serve = function(d, I)
			local P = K.lookOf(I)
			local way = K.flat(I.to - I.at)
			if d.k == 1 then
				-- (its own blow, in your light)
				K.crescent(look(I.at + V(0, 1.2, 0) + way * 1.5, way) * A(0, 0, if rnd() < 0.5 then 0.6 else -0.6), 4.2, I.pal.core, 0.28, 12, 0.8)
				tap(I, I.to, 3.4, way)
				K.landSound(I, I.to, 0.4)
			end
			for i, at in I.healed do
				if i == 1 then
					fly(I, I.to + V(0, 1.4, 0), onFriend(at), 0.4, { size = 0.9, gem = "petal", done = function(spot)
						mended(I, spot, 0.6)
					end })
				end
			end
		end,
		kneel = function(_d, I)
			tap(I, I.at, 2)
			fly(I, I.at + V(0, 1.4, 0), onFriend(I.to), 0.45, { size = 0.8, gem = "petal", done = function(spot)
				mended(I, spot, 0.5)
			end })
		end,
		["break"] = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "halo", 0.06)
			local g = I.ground(I.at)
			for i = 1, K.Q(10) do
				local way = round(i * 2 * pi / 10)
				local from = I.at + V(0, 3.4, 0) + way * 1.8
				local p = T.made(I, V(0.8, 2.6, 0.8), look(from, way) * LAY, 0.55, "double")
				K.tween(p, 0.36, { CFrame = look(from + way * I.radius * 0.55 - V(0, 2.4, 0), way - UP * 0.4) * LAY }, Enum.EasingStyle.Quad)
				K.tween(p, 0.2, { Transparency = 1 }, nil, nil, 0.3)
			end
			X.ring(P, g, I.radius)
			X.sparks(P, I.at, I.radius * 0.7, { n = 16 })
			K.pillar(g, 3, 22, I.pal.glow, 0.5)
			T.land(I, I.at, I.radius * 0.6, 0.9)
			allMended(I, 1)
		end,
		bless = function(d, I)
			local P = K.lookOf(I)
			X.blessed(P, I.at)
			X.plates(P, I.at + V(0, 0.6, 0), I.dir, 5, { life = 1.1, clear = 0.4 })
			X.ring(P, I.ground(I.at), 5)
			allMended(I, 0.8)
			K.sound("cast", I.at, 0.5, 1.2)
		end,
	}
	BODY.mercy = { seal = hand(1.2), ["break"] = hand(1.1) }

	-- ══ rewind: a clock that runs back ═══════════════════════════════════════
	-- a drop of light that goes back to where it came from
	local function drops(I: any, at: Vector3, n: number, wide: number)
		local where = onFriend(at)
		for i = 1, n do
			local way = round(rnd() * 2 * pi)
			fly(I, V(at.X, 0, at.Z) + way * wide * (0.7 + rnd() * 0.4) + V(0, I.ground(at).Y + 0.6 + rnd() * 2, 0), where, 0.42 + rnd() * 0.12, { size = 0.7, gem = "petal", ease = "in", t0 = (i - 1) * 0.07, bow = V(-way.Z, 0.8, way.X) * 2.4 })
		end
	end
	ON.rewind = {
		back = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3.2
			local g0 = I.ground(I.at)
			-- (the face: twelve marks, and two hands that run the wrong way round)
			local r = 7.4
			local parts = {}
			local edge, put = rim(K.Q(24), 0.2, I.pal.core, left, 0.05)
			for i = 1, 12 do
				local p = T.made(I, V(if i % 3 == 0 then 0.8 else 0.45, if i % 3 == 0 then 1.9 else 1.1, 0.22), F(I.at), left, "double")
				table.insert(parts, p)
			end
			local long = T.made(I, V(0.9, r * 0.86, 0.26), F(I.at), left, "fang")
			local short = T.made(I, V(1, r * 0.56, 0.26), F(I.at), left, "fang")
			table.insert(parts, long)
			table.insert(parts, short)
			for _, p in edge do
				table.insert(parts, p)
			end
			local h = T.stand(d, "clock", parts, left + 0.15, function(s, dt, t)
				local g = I.ground(I.caster()) + V(0, 0.16, 0)
				local open = out(min(1, t / 0.3))
				put(g, r * open)
				for i = 1, 12 do
					local way = round(i / 12 * 2 * pi)
					s.parts[i].CFrame = look(g + way * r * 0.86 * open, way) * LAY
				end
				s.a = (s.a or 0) - dt * (if t < 0.5 then 16 else 6.5)
				for i, p in { long, short } do
					local way = round(s.a / (if i == 1 then 1 else 6) - pi / 2)
					local len = (if i == 1 then 0.86 else 0.56) * r * open
					p.Size = V(1.25, max(0.3, len), 0.3)
					p.CFrame = look(g + way * len * 0.5 + V(0, i * 0.05, 0), way) * LAY
				end
			end)
			h.at0 = g0
			for i, at in I.healed do
				if i <= 5 then
					drops(I, at, 5, 7)
				end
			end
			-- (who had nothing to get back: a skin of light)
			for i, at in I.targets do
				if i <= 5 then
					X.plates(P, at + V(0, 0.4, 0), I.dir, 4, { life = 1, spread = 90, follow = onFriend(at), turns = 0.4, clear = 0.3, at = at })
				end
			end
			X.ring(P, g0, I.radius, { inward = true })
			K.sound("cast", I.at, 0.5, 0.7)
		end,
		tick = function(_d, I)
			for i, at in I.healed do
				if i <= 4 then
					drops(I, at, 2, 5)
					mended(I, at, 0.25)
				end
			end
			for i, at in I.targets do
				if i <= 3 then
					nip(I, at, 0.8)
				end
			end
		end,
		whole = function(d, I)
			local P = K.lookOf(I)
			T.drop(d.n, "clock", 0.25)
			local g = I.ground(I.at)
			X.ring(P, g, I.radius)
			X.ring(P, g, I.radius * 0.65, { t0 = 0.06 })
			X.sparks(P, I.at, I.radius * 0.6, { n = 16 })
			for i, at in I.healed do
				if i <= 5 then
					drops(I, at, 4, 5)
					X.blessed(P, at, { t0 = 0.2 })
					mended(I, at, 1)
				end
			end
			for i, at in I.targets do
				if i <= 3 then
					T.small(I, at)
				end
			end
			K.landSound(I, I.at, 0.5)
		end,
	}
	BODY.rewind = { back = self_(3.6, 0.8), whole = self_(4.4, 1.1) }

	-- ══ harvest: sparks to pick ══════════════════════════════════════════════
	ON.harvest = {
		burst = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			local left = d.left or 6
			X.ring(P, g, I.radius)
			X.sparks(P, I.at, I.radius * 0.7, { n = 18 })
			for i = 1, K.Q(10) do
				local way = round(i * 2 * pi / 10)
				X.line(P, I.at + way * 1.6 + V(0, 0.5, 0), I.at + way * I.radius * 0.95 + V(0, 1.6, 0), 1.3, 0.08, 0.42, { t0 = (i % 2) * 0.05, grow = true, fold = true, color = WHITE, color1 = I.pal.core })
			end
			-- (each of them: a seed of light between two leaves, on a thread of light you see from afar)
			local parts, seeds = {}, {}
			for i, at in I.targets do
				local foot = I.ground(at)
				local s: any = { at = foot + V(0, 2.4, 0), k = i }
				s.parts = {
					T.made(I, V(1.15, 2.3, 1.15), F(at), left, "double"), T.made(I, V(1, 2, 0.45), F(at), left, "petal"), T.made(I, V(1, 2, 0.45), F(at), left, "petal"),
					T.bar(foot, foot + V(0, 13, 0), 0.16, I.pal.glow, left, NEON, 0.45),
				}
				for _, p in s.parts do
					table.insert(parts, p)
				end
				seeds[i] = s
				local ring, put = rim(8, 0.16, I.pal.core, left, 0.2)
				put(foot + V(0, 0.08, 0), 2.6)
				for _, p in ring do
					table.insert(parts, p)
					table.insert(s.parts, p)
				end
				fly(I, I.at + V(0, 0.8, 0), function()
					return s.at
				end, 0.35, { size = 0.9 })
			end
			local h = T.stand(d, "seeds", parts, left + 0.1, function(_s, _dt, t)
				for _, s in seeds do
					if not s.gone then
						local at = s.at + V(0, 0.35 * sin(t * 3 + s.k), 0)
						local big = out(clamp((t - 0.3) / 0.25, 0, 1)) + 0.02
						s.parts[1].Size = V(1.15, 2.3, 1.15) * big
						s.parts[1].CFrame = F(at) * A(0, t * 2.5, 0)
						for j = 0, 1 do
							s.parts[2 + j].CFrame = F(at - V(0, 0.9, 0)) * A(0, t * 1.2 + j * pi, 0) * A(0.95, 0, 0) * F(0, 1.1, 0)
						end
					end
				end
			end)
			h.seeds = seeds
			for i, at in I.healed do
				if i <= 5 then
					mended(I, at, 0.6)
				end
			end
			T.land(I, I.at, I.radius * 0.6, 0.8)
		end,
		pick = function(d, I)
			local h = T.held(d, "seeds")
			local s = h and h.seeds[d.k or 1]
			if s and not s.gone then
				s.gone = true
				for _, p in s.parts do
					p.Transparency = 1
				end
			end
			local P = K.lookOf(I)
			local from = I.ground(I.at) + V(0, 2.4, 0)
			fly(I, from, onFriend(I.to), 0.22, { size = 1.1, bow = V(0, 1, 0), done = function(at)
				mended(I, at, 1)
				X.ring(P, I.ground(at), 4)
				K.sound("cast", at, 0.4, 1.5)
			end })
		end,
		call = function(d, I)
			T.drop(d.n, "seeds", 0.05)
			for _, at in I.targets do
				local from = I.ground(at) + V(0, 2.4, 0)
				fly(I, from, I.caster, d.time or 0.35, { size = 1.3, ease = "in", bow = V(0, 0.8, 0) })
				X.line(K.lookOf(I), from, I.at + V(0, 0.8, 0), 0.3, 1.3, 0.45, { grow = true, fold = true, color = I.pal.core, color1 = WHITE })
			end
			K.sound("cast", I.at, 0.45, 1.3)
		end,
		home = function(_d, I)
			local P = K.lookOf(I)
			X.blessed(P, I.at)
			X.ring(P, I.ground(I.at), 6)
			mended(I, I.at, 1)
			K.landSound(I, I.at, 0.35)
		end,
	}
	BODY.harvest = { burst = self_(4.2, 1.1), call = hand(1) }

	-- ══ and the others of this kind, with the same tools ═════════════════════
	;(require(script.Parent:WaitForChild("PlayFxBloom")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxSongs")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxHosts")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxHoly")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxCraft")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxWard")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxTimber")) :: any)(ON, BODY, K, T, M)
	;(require(script.Parent:WaitForChild("PlayFxGrave")) :: any)(ON, BODY, K, T, M)
end
