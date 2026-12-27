--[[
	PLAYS OF SHOT AND SPELL, DRAWN: the second part (BitLeveling, ORIGINAL). server/HunterLive/PlaysMagic2
	does them. Installed by client/PlayFxMagic, with what that one made for all of them (M).
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, BODY: any, K: any, T: any, M: any)
	local RunService = game:GetService("RunService")
	local X: any = require(script.Parent:WaitForChild("FxPieces"))
	local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local WHITE = Color3.new(1, 1, 1)
	local NEON = Enum.Material.Neon
	local LAY = T.lay
	local pi, sin, cos, min, max, clamp, rnd = math.pi, math.sin, math.cos, math.min, math.max, math.clamp, math.random
	local round, out, look, stood, orb, nip, tap, self_, hand, floorOf = M.round, M.out, M.look, M.stood, M.orb, M.nip, M.tap, M.self_, M.hand, M.floorOf

	-- ══ what these share ══════════════════════════════════════════════════════
	-- something that sits on a foe: where it stands now (or where it stood, if it can't be told)
	local function onFoe(at: Vector3): () -> Vector3
		local who = X.foes({ at }, 1)[1]
		local root = who and (if who:IsA("BasePart") then who else (who.PrimaryPart or who:FindFirstChild("HumanoidRootPart")))
		return function()
			return if root and root.Parent then root.Position else at
		end
	end
	M.onFoe = onFoe
	-- the same beat in another element's colours
	local function as(d: any, el: string): any
		local e = table.clone(d)
		e.element, e.awakened = el, nil
		return K.info(e)
	end
	M.as = as
	-- (what one cast leaves for the next: the old one goes when the new one comes)
	local waits: { [string]: number } = {}
	local function keep(d: any, key: string?)
		local id = tostring(d.player) .. "." .. tostring(d.ability)
		local was = waits[id]
		if was and was ~= d.n then
			T.drop(was, key, 0.15)
		end
		waits[id] = d.n
	end
	M.keep = keep
	-- an arrow of its element, out of the sky into the floor; it stands there for a while
	local function arrow(I: any, foot: Vector3, t0: number, stay: number)
		local P = K.lookOf(I)
		local lean = V(-I.dir.X, 0, -I.dir.Z) * 0.35 + round(rnd() * 6) * 0.12
		local cf = stood(foot, 3.6, lean, 0)
		local up = (UP + lean).Unit
		local shaft = T.made(I, V(0.42, 4.4, 0.42), cf + up * 34, t0 + stay + 0.7, "double")
		local fletch = T.made(I, V(0.8, 1.3, 0.25), cf * F(0, 2, 0) + up * 34, t0 + stay + 0.7, "petal")
		for _, a in { { shaft, cf }, { fletch, cf * F(0, 2, 0) } } do
			K.tween(a[1], 0.16, { CFrame = a[2] }, Enum.EasingStyle.Linear, nil, t0)
			K.tween(a[1], 0.35, { Transparency = 1 }, nil, nil, t0 + 0.2 + stay)
		end
		X.line(P, foot + up * 30, foot, 0.1, 0.5, 0.25, { t0 = t0, grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
	end
	M.arrow = arrow
	-- where the caster is, and how they are turned
	local function stance(I: any): CFrame
		local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return look(root.Position, K.flat(root.CFrame.LookVector))
		end
		return look(I.caster(), I.dir)
	end
	M.stance = stance

	-- ══ prelude: what waits at your shoulder ══════════════════════════════════
	local BODY_OF = {
		{ V(2, 2, 1), F(0, 0, 0) }, { V(1.2, 1.1, 1.1), F(0, 1.55, 0) }, { V(1, 2, 1), F(-1.5, 0, 0) },
		{ V(1, 2, 1), F(1.5, 0, 0) }, { V(1, 2, 1), F(-0.5, -2, 0) }, { V(1, 2, 1), F(0.5, -2, 0) },
	}
	local function charm(d: any, I: any, left: number)
		local parts = {}
		if d.form == "free" then
			for _ = 1, 3 do
				table.insert(parts, T.made(I, V(0.85, 2.3, 0.85), F(I.at), left, "double"))
				table.insert(parts, orb(I, 0.6, left))
			end
			T.stand(d, "charm", parts, left + 0.1, function(h, _dt, t)
				local me = I.caster() + V(0, 4.4, 0)
				for i = 1, 3 do
					local p = me + round(t * 2.4 + i * 2 * pi / 3) * 2.1 + V(0, sin(t * 3 + i * 2) * 0.3, 0)
					h.parts[i * 2 - 1].CFrame = F(p) * A(0, t * 3, 0)
					h.parts[i * 2].CFrame = F(p)
				end
			end)
		elseif d.form == "wide" then
			local n = 8
			for _ = 1, n do
				table.insert(parts, T.made(I, V(1.1, 2.6, 0.5), F(I.at), left, "petal"))
			end
			T.stand(d, "charm", parts, left + 0.1, function(h, _dt, t)
				-- (a crown of blades round the waist, opening a little and closing again)
				local me = I.caster() + V(0, -0.6, 0)
				local r = 3.2 + 0.7 * sin(t * 3.4)
				for i, p in h.parts do
					local way = round(i / n * 2 * pi + t * 0.9)
					p.CFrame = look(me + way * r, way) * LAY
				end
			end)
		else
			for _, g in BODY_OF do
				table.insert(parts, T.solid({ Name = "Figure", Size = g[1], CFrame = F(I.at), Color = I.pal.core, Material = Enum.Material.ForceField, Transparency = 0.15 }, left))
			end
			T.stand(d, "charm", parts, left + 0.1, function(h, dt, t)
				-- (an echo of you, a step behind and always a moment late)
				local want = stance(I) * F(-2.4, 0, 1.9)
				h.cf = if h.cf then h.cf:Lerp(want, min(1, dt * 7)) else want
				for i, p in h.parts do
					p.CFrame = h.cf * F(0, sin(t * 2) * 0.12, 0) * BODY_OF[i][2]
				end
			end)
		end
	end
	ON.prelude = {
		skip = function(d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.5)
			X.line(P, I.at + V(0, -0.4, 0), I.to + V(0, -0.4, 0), 0.3, 1.6, 0.4, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
			X.line(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0), 0.2, 0.8, 0.4, { grow = true, fold = true, color = I.pal.glow })
			X.dust(P, I.ground(I.to), 3, { n = 5 })
			-- (where you stood it draws in, and bursts)
			X.gather(P, I.at, 0.2, { R = 5, n = 8 })
			X.later(0.2, function()
				tap(I, I.at, 3)
				X.ring(P, I.ground(I.at), I.radius)
				K.landSound(I, I.at, 0.45)
				for i = 1, K.Q(7) do
					local way = round(i * 2 * pi / 7)
					local g = I.ground(I.at) + way * 0.8
					local p = T.made(I, V(1, 3.4, 1), look(g + UP, way + UP * 0.5) * LAY, 0.45, "double")
					K.tween(p, 0.32, { CFrame = look(g + way * I.radius * 0.8 + V(0, 2.6, 0), way + UP * 0.2) * LAY, Transparency = 1 }, Enum.EasingStyle.Quad)
				end
			end)
			charm(d, I, d.left or 6)
			K.sound("cast", I.at, 0.45, 1.2)
		end,
		wake = function(d, I)
			local P = K.lookOf(I)
			X.ring(P, I.ground(I.at), I.radius)
			X.ring(P, I.ground(I.at), I.radius * 0.6, { t0 = 0.1 })
			tap(I, I.at - UP, 3)
			K.landSound(I, I.at, 0.4)
			charm(d, I, d.left or 8)
			K.sound("cast", I.at, 0.5, 0.8)
		end,
		spend = function(d, I)
			local P = K.lookOf(I)
			local me = I.caster()
			local h = T.held(d, "charm")
			if d.form == "wide" then
				-- (it opens out of sight)
				for i, p in if h then h.parts else {} do
					local way = round(i / 8 * 2 * pi)
					local go = T.made(I, p.Size, p.CFrame, 0.45, "petal")
					K.tween(go, 0.4, { CFrame = look(me + way * 15, way) * LAY, Size = p.Size * 1.8, Transparency = 1 }, Enum.EasingStyle.Quad)
				end
				X.ring(P, I.ground(me), 14)
			elseif d.form == "free" then
				for i = 1, 3 do
					local from = me + V(0, 4.4, 0) + round(i * 2 * pi / 3) * 2.1
					X.missile(P, from, me + I.dir * 1.6 + V(0, 0.6, 0), 0.16, "shard", { size = 0.9, t0 = (i - 1) * 0.04 })
				end
				X.later(0.2, function()
					tap(I, I.caster() + I.dir * 1.6, 2)
				end)
			else
				-- (it steps up beside you, and does what you did)
				X.later(0.45, function()
					local it = (stance(I) * F(-2.4, 0, 0)).Position
					X.ring(P, I.ground(it), 3.4)
					pcall(K.Body.muzzle, P, it, I.dir, 0.8)
				end)
			end
			K.sound("cast", me, 0.45, 1.4)
			T.drop(d.n, "charm", if d.form == "twice" then 1.1 else 0.1)
		end,
	}
	BODY.prelude = { wake = self_(3.4, 0.6), skip = hand(0.7) }

	-- ══ poles ════════════════════════════════════════════════════════════════
	-- one pole: a tall point out of the floor, three teeth at its foot, a light at its tip
	local function pole(d: any, I: any, key: string, at: Vector3, left: number, drop: boolean): any
		local g = floorOf(I, at)
		local tall = 8 + I.tier * 0.35
		local parts = { T.made(I, V(1.7, tall, 1.7), F(g + V(0, tall / 2 + (if drop then 26 else -tall), 0)), left, "spire") }
		for i = 1, 3 do
			local way = round(i * 2 * pi / 3)
			local tooth = T.made(I, V(1, 2.8, 1), stood(g + way * 1.3 - V(0, 3, 0), 2.8, way * 0.55, 0), left, "fang")
			K.tween(tooth, 0.2, { CFrame = stood(g + way * 1.3, 2.8, way * 0.55, 0) }, Enum.EasingStyle.Back, nil, 0.12)
			table.insert(parts, tooth)
		end
		local tip = orb(I, 1.3, left)
		tip.CFrame = F(g + V(0, tall * 0.9, 0))
		K.light(tip, I.pal.glow, 14, 1.6)
		table.insert(parts, tip)
		K.tween(parts[1], if drop then 0.14 else 0.2, { CFrame = F(g + V(0, tall / 2 - 0.3, 0)) }, if drop then Enum.EasingStyle.Quad else Enum.EasingStyle.Back)
		local h
		h = T.stand(d, key, parts, left + 0.1, function(s, _dt, t)
			if not s.gone then
				tip.CFrame = F(g + V(0, tall * 0.9 + sin(t * 4) * 0.2, 0))
			end
		end)
		h.foot, h.tall = g, tall
		local P = K.lookOf(I)
		X.ring(P, g, 4)
		X.dust(P, g, 3, { n = 6 })
		K.landSound(I, g, 0.45)
		return h
	end
	ON.poles = {
		fold = function(d, I)
			local P = K.lookOf(I)
			K.ghost(look(I.at, I.dir), I.pal.core, 0.45)
			-- (a pole where you were and a pole where you are, and the way between laid open)
			pole(d, I, "a", I.at, 1, false)
			pole(d, I, "b", I.to, 1, false)
			for i = -1, 1 do
				local side = V(-I.dir.Z, 0, I.dir.X) * i * I.radius * 0.8
				X.line(P, I.at + side + V(0, 0.3, 0), I.to + side + V(0, 0.3, 0), 0.6, 1.1, 0.35, { grow = true, color = if i == 0 then I.pal.glow else I.pal.core, bright = 3 })
			end
			K.sound("cast", I.at, 0.55, 1.1)
		end,
		pole = function(d, I)
			local h = pole(d, I, if d.k == 2 then "b" else "a", I.at, (d.left or 4) + 0.5, true)
			local P = K.lookOf(I)
			if d.k == 1 then
				local left = d.left or 4
				T.stand(d, "rim", T.edge(I, I.at, I.radius, left), left)
				return
			end
			T.drop(d.n, "rim", 0.15)
			local a, b = floorOf(I, I.to), floorOf(I, I.at)
			local top = V(0, h.tall * 0.9, 0)
			local left = d.left or 4
			if d.form == "iron" then
				X.chain(P, a + top, b + top, { hold = 0.25 })
				X.chain(P, a + V(0, 2, 0), b + V(0, 2, 0), { hold = 0.25 })
			elseif d.form == "storm" then
				local was = 0
				T.stand(d, "line", T.edge(I, (a + b) / 2, 0.6, left), left + 0.1, function(s, _dt, t)
					for i, p in s.parts do
						-- (a dashed line on the floor under it: where it burns)
						local k = (i - 0.5) / #s.parts
						T.layBar(p, a:Lerp(b, k - 0.02) + V(0, 0.08, 0), a:Lerp(b, k + 0.03) + V(0, 0.08, 0))
					end
					if t - was > 0.11 then
						was = t
						local low = V(0, 1 + rnd() * h.tall * 0.8, 0)
						X.bolt(P, a + top, b + top, { w = 0.8, life = 0.17 })
						X.bolt(P, a + low, b + low, { w = 0.6, life = 0.15 })
					end
				end)
			else
				local threads, posts = {}, {}
				for i = 1, 5 do
					for _ = 1, 2 do
						table.insert(threads, T.bar(a + V(0, i, 0), b + V(0, i, 0), 0.2, if i % 2 == 0 then I.pal.glow else I.pal.core, left, NEON, 0.15))
					end
				end
				for i = 1, 4 do
					posts[i] = T.bar(a, a + UP, 0.16, I.pal.glow, left, NEON, 0.25)
					table.insert(threads, posts[i])
				end
				T.stand(d, "line", threads, left + 0.1, function(s, _dt, t)
					-- (five threads that hang and sway, tied together four times)
					local function on(i: number, k: number): Vector3
						local y = 0.5 + (i - 1) / 4 * (h.tall - 0.6)
						return a:Lerp(b, k) + V(0, max(0.2, y - 4 * k * (1 - k) * (0.4 + i * 0.3) + sin(t * 2.6 + i) * 0.16), 0)
					end
					for i = 1, 5 do
						T.layBar(s.parts[i * 2 - 1], on(i, 0), on(i, 0.5))
						T.layBar(s.parts[i * 2], on(i, 0.5), on(i, 1))
					end
					for i = 1, 4 do
						T.layBar(posts[i], on(1, i / 5), on(5, i / 5))
					end
				end)
			end
			K.sound("cast", I.at, 0.5, 1.2)
		end,
		snap = function(d, I)
			local P = K.lookOf(I)
			local mid = (I.at + I.to) / 2
			local g = floorOf(I, mid)
			-- (both poles go for the middle and break on each other)
			for _, key in { "a", "b" } do
				local h = T.held(d, key)
				if h then
					h.gone = true
					for _, p in h.parts do
						K.tween(p, 0.13, { CFrame = p.CFrame + (g - h.foot) * 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					end
					X.line(P, h.foot + V(0, 2.4, 0), g + V(0, 2.4, 0), 0.4, 3, 0.26, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow, bright = 3 })
				end
				T.drop(d.n, key, 0.24)
			end
			T.drop(d.n, "rim", 0.1)
			X.later(0.12, function()
				T.land(I, mid, min(I.radius + 1, 9), min(1.2, 0.6 + 0.12 * (d.k or 1)))
				K.debrisAt(I, g, 5)
				for i, at in I.targets do
					if i <= 3 then
						nip(I, at, 1.5)
					end
				end
			end)
		end,
		bite = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i <= 4 then
					nip(I, at, 1.1)
					if d.form == "storm" then
						X.bolt(P, at + V(0, 6, 0), at, { w = 0.5, life = 0.16 })
					end
				end
			end
		end,
	}
	BODY.poles = { pole = hand(0.9), fold = hand(1) }

	-- ══ figure: stars, and the lines between them ═════════════════════════════
	ON.figure = {
		star = function(d, I)
			local left = d.left or 4
			local g = floorOf(I, I.at)
			local P = K.lookOf(I)
			local parts = T.edge(I, I.at, if d.k == 1 then I.radius * 0.5 else 2, left)
			local high = if d.form == "fall" then 5 else 4
			local top = g + V(0, high, 0)
			if d.form == "fall" then
				-- (an arrow stands at each corner, its feathers up)
				local lean = round((d.k or 1) * 1.7) * 0.16
				local foot = g - V(0, 0.8, 0)
				local pieces = { { V(0.6, 6.4, 0.6), "double", F(0, 0, 0) } }
				for i = 1, 3 do
					table.insert(pieces, { V(0.9, 2, 0.35), "petal", F(0, 2.6, 0) * A(0, i * 2.1, 0) * F(0, 0, 0.35) })
				end
				for _, e in pieces do
					local cf = stood(foot, 6.4, lean, 0) * e[3]
					local p = T.made(I, e[1], cf + V(0, 24, 0), left, e[2])
					K.tween(p, 0.13, { CFrame = cf }, Enum.EasingStyle.Linear)
					table.insert(parts, p)
				end
			else
				local s = T.made(I, V(2.6, 2.6, 2.6), F(top), left, "cluster")
				local core = T.made(I, V(1, 3.4, 1), F(top), left, "double")
				table.insert(parts, s)
				table.insert(parts, core)
				table.insert(parts, T.bar(g, top, 0.14, I.pal.glow, left, NEON, 0.4))
				K.light(s, I.pal.glow, 14, 1.8)
				T.stand(d, "star" .. tostring(d.k), {}, left, function(_h, _dt, t)
					local at = F(top + V(0, sin(t * 3) * 0.2, 0))
					s.CFrame = at * A(t, t * 1.4, 0)
					core.CFrame = at * A(0, t * 2, 0)
				end)
			end
			-- (from the last one to this: the side of the shape you have just drawn)
			if d.to then
				local a, b = floorOf(I, I.to) + V(0, 0.12, 0), g + V(0, 0.12, 0)
				table.insert(parts, T.bar(a, b, 0.42, I.pal.core, left, NEON, 0.05))
				table.insert(parts, T.bar(a + V(0, high, 0), b + V(0, high, 0), 0.2, I.pal.glow, left, NEON, 0.2))
				X.line(P, a, b, 0.8, 2, 0.35, { grow = true, color = I.pal.glow, color1 = I.pal.core, bright = 3 })
			end
			T.stand(d, "side" .. tostring(d.k), parts, left)
			tap(I, top - V(0, 0.6, 0), 2)
			X.ring(P, g, 2.6)
			K.sound("cast", I.at, 0.4, 0.9 + (d.k or 1) * 0.14)
		end,
		burn = function(d, I)
			local P = K.lookOf(I)
			local B = K.body(I, 1)
			local n = #I.targets
			if d.form == "fall" then
				-- (all over the inside of it, wave after wave)
				local waves = 6
				for w = 1, waves do
					for i = 1, K.Q(5) do
						local a = I.targets[rnd(1, max(1, n))] or I.at
						local b = I.targets[rnd(1, max(1, n))] or I.at
						local p = if n > 1 then I.at:Lerp(a:Lerp(b, rnd()), math.sqrt(rnd())) else I.at + round(rnd() * 6) * rnd() * I.radius
						arrow(I, floorOf(I, p), 0.08 + (w - 1) * 0.26 + i * 0.03, 0.7)
					end
					X.later(0.25 + (w - 1) * 0.26, function()
						local a = I.targets[(w - 1) % max(1, n) + 1] or I.at
						local p = if n > 1 then I.at:Lerp(a, 0.5) else I.at
						if w % 3 == 1 then
							T.land(I, p, if n > 1 then 8 else I.radius, 0.7)
						else
							tap(I, p, 3)
						end
					end)
				end
				T.drop(d.n, nil, 1.6)
				return
			end
			for i, a in I.targets do
				local b = I.targets[i % n + 1]
				if n > 1 and not (n == 2 and i == 2) then
					local ga, gb = floorOf(I, a), floorOf(I, b)
					local long = (gb - ga).Magnitude
					X.line(P, ga + V(0, 0.4, 0), gb + V(0, 0.4, 0), 2.4, 2.4, 0.45, { grow = true, color = I.pal.glow, color1 = I.pal.core, bright = 4 })
					local many = max(1, math.floor(long / 3.4))
					for s = 1, many do
						K.spike(ga:Lerp(gb, (s - 0.5) / many), 3.4 + (s % 3) * 0.9, 0.9, B.color, B.material or Enum.Material.Glass, 0.35, V(0, 0, 0), 0.06 + s * 0.012)
					end
				end
				if i <= 4 then
					X.sparks(P, a + V(0, 2, 0), 4, { n = 6 })
				end
			end
			if n == 1 then
				X.later(0.14, function()
					T.land(I, I.targets[1], I.radius, 0.8)
				end)
			else
				K.landSound(I, I.at, 0.6)
			end
			T.drop(d.n, nil, if n > 2 then 0.75 else 0.25)
		end,
		fill = function(_d, I)
			local P = K.lookOf(I)
			local wide = 0
			for _, a in I.targets do
				wide = max(wide, (a - I.at).Magnitude)
				X.line(P, a + V(0, 4, 0), I.at + V(0, 2, 0), 0.4, 1.6, 0.25, { grow = true, color = I.pal.core, color1 = I.pal.glow, bright = 3 })
			end
			T.land(I, I.at, clamp(wide * 0.8, 5, 18), 0.9)
			X.petals(P, I.ground(I.at) + V(0, 0.4, 0), wide * 0.7, 10, { rise = 7 })
		end,
	}
	BODY.figure = { star = hand(0.6) }

	-- ══ halves ═══════════════════════════════════════════════════════════════
	-- the sun: a ball with eight points round it. the moon: five blades in a bow
	local function sun(I: any, life: number, s: number): ({ BasePart }, (Vector3, number) -> ())
		local ball = orb(I, min(1.7, 3 * s), life, I.pal.glow:Lerp(WHITE, 0.3))
		local heart = T.made(I, V(3, 3, 3) * s, F(I.at), life, "cluster")
		local parts = { ball, heart }
		for i = 1, 8 do
			table.insert(parts, T.made(I, V(1, if i % 2 == 0 then 2.8 else 1.9, 0.7) * s, F(I.at), life, "double"))
		end
		K.light(ball, I.pal.glow, 20, 2.4)
		return parts, function(at: Vector3, t: number)
			ball.CFrame = F(at)
			heart.CFrame = F(at) * A(t, t * 1.3, 0)
			for i = 1, 8 do
				local a = i / 8 * 2 * pi + t * 1.6
				parts[i + 2].CFrame = F(at) * A(0, 0.5, 0) * A(0, 0, a) * F(0, 2.9 * s, 0)
			end
		end
	end
	local function moon(I: any, life: number, s: number): ({ BasePart }, (CFrame) -> ())
		local parts = {}
		for i = 1, 5 do
			local w = 1.5 - math.abs(i - 3) * 0.35
			table.insert(parts, T.made(I, V(w, 2.9, 0.55) * s, F(I.at), life, "double"))
		end
		return parts, function(cf: CFrame)
			for i, p in parts do
				local a = (i - 3) * 0.62
				p.CFrame = cf * F(sin(a) * 3.1 * s, 0, (1 - cos(a)) * 3.1 * s) * A(0, -a, 0) * A(0, 0, pi / 2)
			end
		end
	end
	M.moon = moon
	-- which half comes next, small, over your shoulder
	local function nextHalf(d: any, I: any, which: string)
		local left = d.left or 12
		local sunPut: any, moonPut: any = nil, nil
		local parts
		if which == "sun" then
			parts, sunPut = sun(I, left, 0.32)
		else
			parts, moonPut = moon(I, left, 0.42)
		end
		T.stand(d, "next", parts, left, function(_h, _dt, t)
			local at = (stance(I) * F(2.1, 2.5 + sin(t * 2) * 0.12, 0.6)).Position
			if sunPut then
				sunPut(at, t)
			else
				moonPut(F(at) * A(0, t * 0.8, 0) * A(pi / 2 - 0.3, 0, 0))
			end
		end)
	end
	-- a wave all round: three rows of long pieces laid along it, the upper ones leaning over the way it goes.
	-- f(t): how far out it is, how tall
	local function surf(d: any, I: any, g: Vector3, life: number, f: (number) -> (number, number), goesOut: boolean)
		local n = K.Q(13)
		local parts = {}
		for row = 1, 3 do
			for _ = 1, n do
				table.insert(parts, T.made(I, V(if row == 2 then 1.9 else 1.3, 4, 1.2), F(g - UP * 9), life, "double"))
			end
		end
		local clear = parts[1].Transparency
		T.stand(d, "wave", parts, life + 0.05, function(h, _dt, t)
			local r, high = f(t)
			local cam = (game:GetService("Workspace") :: any).CurrentCamera
			local eye = if cam then cam.CFrame.Position else g + UP * 200
			high = max(0.1, high)
			local long = max(2.4, 2 * pi * r / n * 1.25)
			for i, p in h.parts do
				local row, j = math.floor((i - 1) / n), (i - 1) % n
				local a = (j + row * 0.5) / n * 2 * pi
				local way = round(a)
				-- (it swells and dips along its length, and its crest hangs over)
				local y = (0.35 + row * 0.42) * high * (1 + 0.16 * sin(a * 4 + t * 9))
				local lean = (if goesOut then 1 else -1) * row * row * 0.34 * high * 0.4
				p.Size = V(if row == 1 then 1.9 else 1.3, long, 1.2)
				local at = g + way * (r + lean) + V(0, y, 0)
				p.CFrame = look(at, V(-way.Z, 0, way.X)) * LAY
				-- (half as bright or less where it passes your own eyes)
				p.Transparency = 1 - (1 - clear) * (0.3 + 0.55 * clamp(((at - eye).Magnitude - 10) / 26, 0, 1))
			end
		end)
	end
	M.surf = surf
	ON.halves = {
		first = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if d.form == "sunmoon" then
				keep(d, "next")
				local parts, put = sun(I, 0.62, 1.15)
				local from, to = I.at + V(0, 28, 0) - I.dir * 9, I.at + V(0, 0.6, 0)
				T.stand(d, "sun", parts, 0.7, function(h, _dt, t)
					local k = min(1, t / 0.3)
					put(from:Lerp(to, k * k), t * 3)
					if t > 0.34 then
						for _, p in h.parts do
							p.Transparency = clamp((t - 0.34) * 4, 0, 1)
						end
					end
				end)
				X.tail(P, function(t)
					local k = min(1, t / 0.3)
					return from:Lerp(to, k * k)
				end, 0.34, { w = 2.4, lag = 0.2 })
				T.stand(d, "rim", T.edge(I, I.at, I.radius, 0.35), 0.35)
				X.later(0.3, function()
					tap(I, I.at, 3.6)
					X.ring(P, g, I.radius)
					X.dust(P, g, I.radius * 0.6, { n = 7 })
					K.landSound(I, I.at, 0.55)
				end)
				nextHalf(d, I, "moon")
				K.sound("cast", I.at, 0.5, 0.9)
			elseif d.form == "tide" then
				keep(d, "next")
				-- (a wall of it goes out, standing up as it goes)
				surf(d, I, g, 0.8, function(t)
					local k = out(min(1, t / 0.42))
					return 2 + (I.radius - 2) * k, 4.2 * (if t < 0.42 then 0.5 + 0.5 * k else 1 - (t - 0.42) * 2.6)
				end, true)
				X.ring(P, g, I.radius)
				X.dust(P, g, 6, { n = 8 })
				K.landSound(I, I.at, 0.5)
			else
				keep(d)
				for i, at in I.targets do
					local put = onFoe(at)
					X.missile(P, I.at + V(0, 1, 0), at + V(0, 1.5, 0), 0.25, "seed", { size = 1.3, arc = V(0, 3, 0), t0 = i * 0.02 })
					-- (a bud sits on each: four petals shut round a light. It swells while it waits)
					local parts = { orb(I, 1, d.left or 12) }
					for _ = 1, 4 do
						table.insert(parts, T.made(I, V(1, 2, 0.55), F(at - UP * 40), d.left or 12, "petal"))
					end
					T.stand(d, "bud" .. i, parts, d.left or 12, function(h, _dt, t)
						if t < 0.25 then
							h.parts[1].CFrame = F(at - UP * 40)
							return
						end
						local p = put() + V(0, 3.8 + sin(t * 2.4 + i) * 0.15, 0)
						local s = 1 + 0.12 * sin(t * 5)
						h.parts[1].CFrame = F(p)
						for j = 1, 4 do
							h.parts[j + 1].CFrame = F(p) * A(0, j * pi / 2 + t * 0.6, 0) * F(0, -0.9, 0.5 * s) * A(-0.22, 0, 0) * F(0, 1, 0)
						end
					end)
				end
				K.sound("cast", I.at, 0.45, 1.2)
			end
		end,
		second = function(d, I)
			local P = K.lookOf(I)
			local g = I.ground(I.at)
			if d.form == "sunmoon" then
				keep(d, "next")
				local parts, put = moon(I, 0.6, 1.25)
				local to = I.to
				T.stand(d, "moon", parts, 0.62, function(h, _dt, t)
					local k = min(1, t / 0.42)
					put(look(I.at:Lerp(to, k) + V(0, 0.4, 0), I.dir) * A(0, 0, sin(t * 9) * 0.2))
					if t > 0.42 then
						for _, p in h.parts do
							p.Transparency = clamp((t - 0.42) * 5, 0, 1)
						end
					end
				end)
				for side = -1, 1, 2 do
					X.tail(P, function(t)
						return I.at:Lerp(to, min(1, t / 0.42)) + I.right * side * 3.4 + V(0, 0.4, 0)
					end, 0.44, { w = 0.8, lag = 0.18 })
				end
				nextHalf(d, I, "sun")
				K.sound("cast", I.at, 0.5, 1.25)
			elseif d.form == "tide" then
				keep(d, "next")
				-- (and in it comes, over their heads)
				surf(d, I, g, 0.7, function(t)
					local k = min(1, t / 0.3)
					return I.radius + (3 - I.radius) * k * k, 4.4 * (if t < 0.3 then 0.4 + 0.7 * k else 1.1 - (t - 0.3) * 3)
				end, false)
				X.ring(P, g, I.radius, { inward = true })
				X.later(0.28, function()
					tap(I, I.at - UP, 3)
					X.blessed(P, I.caster())
					X.petals(P, g, 4, 8, { rise = 7 })
				end)
				K.landSound(I, I.at, 0.55)
			else
				keep(d)
				for i, at in I.targets do
					local c = at + V(0, 1.6, 0)
					for j = 1, K.Q(8) do
						-- (every petal falls open at once)
						local way = round(j / 8 * 2 * pi)
						local shut = CFrame.lookAt(c, c - way) * A(0.1, 0, 0) * F(0, 1.6, 0)
						local wide = CFrame.lookAt(c, c - way) * A(-1.25, 0, 0) * F(0, 2.4, 0)
						local p = T.made(I, V(1.4, 3.2, 0.7), shut, 0.85, "petal")
						K.tween(p, 0.2, { CFrame = wide, Size = V(2, 4.8, 0.8) }, Enum.EasingStyle.Back)
						K.tween(p, 0.4, { Transparency = 1, CFrame = wide - V(0, 1.5, 0) }, nil, nil, 0.42)
					end
					tap(I, at, 2.4)
					X.missile(P, c, I.at + V(0, 0.6, 0), 0.4, "seed", { size = 1.1, arc = V(0, 5, 0), t0 = 0.18 + i * 0.03 })
				end
				X.later(0.6, function()
					X.blessed(P, I.caster())
				end)
				K.sound("cast", I.at, 0.55, 1)
			end
		end,
		both = function(d, I)
			local P = K.lookOf(I)
			for i, at in I.targets do
				if i > 4 then
					break
				end
				-- (the two halves close on it from both sides, and it breaks)
				local c = at + V(0, 1, 0)
				for side = -1, 1, 2 do
					local way = round(i + side * 0.5 * pi)
					for j = -1, 1 do
						local from = c + way * 7 + V(0, j * 2.4, 0)
						local p = T.made(I, V(0.8, 3.4, 0.8), look(from, -way) * LAY, 0.24, "double")
						K.tween(p, 0.16, { CFrame = look(c + way * 0.8 + V(0, j * 0.5, 0), -way) * LAY }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					end
				end
				X.later(0.17, function()
					if i == 1 then
						T.land(I, at, max(5, I.radius), 0.9)
					else
						tap(I, at, 3.4)
					end
					X.ring(P, I.ground(at), max(4, I.radius))
				end)
			end
			K.sound("cast", I.at, 0.5, 1.4)
		end,
	}
	BODY.halves = { first = hand(0.8), second = hand(1) }

	-- ══ glide ════════════════════════════════════════════════════════════════
	-- YOUR OWN BODY: up, then slowly down (moving a character is its own client's job; the server keeps the
	-- damage and where it lands). A dive isn't held back
	local gliding = 0
	local function hang(I: any, seconds: number, rise: number, fall: number)
		local root = I.me and I.model and I.model:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		gliding += 1
		local mine, t0 = gliding, os.clock()
		pcall(function()
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = V(v.X, rise, v.Z)
		end)
		local c: any
		c = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > seconds or gliding ~= mine or not root.Parent then
				c:Disconnect()
				return
			end
			pcall(function()
				local v = root.AssemblyLinearVelocity
				if t > 0.2 and v.Y < -fall and v.Y > -95 then
					root.AssemblyLinearVelocity = V(v.X, -fall, v.Z)
				end
			end)
		end)
	end
	M.hang = hang
	-- a pair of wings on a back: four long feathers each side
	local LONG = { { 7.4, 0.05 }, { 6.6, 0.42 }, { 5.2, 0.8 }, { 3.6, 1.2 } }
	local function wings(I: any, life: number, s: number): ({ BasePart }, (CFrame, number) -> ())
		local parts, list = {}, {}
		for side = -1, 1, 2 do
			for i, f in LONG do
				local p = T.made(I, V(1.7, f[1], 0.5) * s, F(I.at), life, "petal")
				table.insert(parts, p)
				table.insert(list, { p, side, f, i })
			end
		end
		return parts, function(cf: CFrame, lift: number)
			for _, w in list do
				local side, f = w[2], w[3]
				local up = lift * (1 - (w[4] - 1) * 0.2) - f[2]
				w[1].CFrame = cf * F(side * 0.6, 0.6, 0.75 + w[4] * 0.08) * A(0, -side * 0.35, 0) * A(0, 0, side * (-pi / 2 + up)) * F(0, f[1] * 0.5 * s, 0)
			end
		end
	end
	M.wings = wings
	ON.glide = {
		up = function(d, I)
			local P = K.lookOf(I)
			local left = d.left or 3
			hang(I, left, 66, 7)
			local g = I.ground(I.at)
			-- (the wind that lifts you: three strokes round you, up and up)
			for i = 1, 3 do
				X.tail(P, function(t)
					local k = min(1, t / 0.6)
					return g + round(i * 2 * pi / 3 + t * 9) * (3.6 - k * 1.6) + V(0, k * 13, 0)
				end, 0.6, { w = 0.9, lag = 0.3 })
			end
			X.dust(P, g, 5, { n = 8 })
			X.ring(P, g, I.radius)
			X.ring(P, g, I.radius * 0.55, { t0 = 0.07 })
			tap(I, I.at - UP * 2, 3)
			K.landSound(I, I.at, 0.4)
			if d.form == "wings" then
				local parts, put = wings(I, left, 0.9)
				T.stand(d, "sail", parts, left + 0.2, function(_h, _dt, t)
					put(stance(I), 0.55 + sin(t * 4.2) * 0.35 - (if t < 0.3 then (0.3 - t) * 3 else 0))
				end)
			else
				-- (a kite over your back, its tail behind it)
				local parts = {}
				for i = 1, 4 do
					table.insert(parts, T.made(I, V(3, if i == 3 then 4.6 else 3.4, 0.5), F(I.at), left, "petal"))
				end
				for _ = 1, 4 do
					table.insert(parts, T.made(I, V(0.8, 1.6, 0.4), F(I.at), left, "double"))
				end
				table.insert(parts, T.bar(I.at, I.at + UP, 0.14, I.pal.glow, left, NEON, 0.2))
				T.stand(d, "sail", parts, left + 0.2, function(h, _dt, t)
					local me = stance(I)
					local mid = me * F(sin(t * 2.2) * 0.5, 4.6 + sin(t * 3) * 0.2, 1.4) * A(1.05, 0, sin(t * 2.2) * 0.12)
					for i = 1, 4 do
						h.parts[i].CFrame = mid * A(0, 0, (i - 1) * pi / 2) * F(0, 1.75, 0)
						h.parts[i + 4].CFrame = mid * F(sin(t * 5 - i * 0.9) * 0.6, -3.4 - i * 1.5, 0.2) * A(0, 0, sin(t * 5 - i) * 0.4)
					end
					T.layBar(h.parts[9], (me * F(0, 1, 0)).Position, mid.Position)
				end)
			end
			K.sound("cast", I.at, 0.55, 1.1)
		end,
		shot = function(d, I)
			local P = K.lookOf(I)
			local from = I.at + V(0, 0.6, 0)
			local g = floorOf(I, I.to)
			local way = g - from
			-- (a bow of wind that comes down edge first)
			local parts, put = moon(I, 0.3, 0.8)
			T.stand(d, "shot" .. tostring(d.k), parts, 0.3, function(h, _dt, t)
				local k = min(1, t / 0.14)
				put(look(from:Lerp(g, k), way))
				if t > 0.14 then
					for _, p in h.parts do
						p.Transparency = clamp((t - 0.14) * 8, 0, 1)
					end
				end
			end)
			X.line(P, from, g, 0.3, 1.6, 0.26, { grow = true, fold = true, color = I.pal.core, color1 = I.pal.glow })
			X.later(0.14, function()
				tap(I, I.to, 3.2)
				X.ring(P, g, I.radius)
				X.dust(P, g, I.radius * 0.6, { n = 5 })
				K.landSound(I, g, 0.4)
			end)
			K.sound("cast", I.at, 0.4, 1.3)
		end,
		feathers = function(_d, I)
			local P = K.lookOf(I)
			for _ = 1, K.Q(4) do
				local p0 = I.at + round(rnd() * 6) * rnd() * I.radius * 0.8 - V(0, 1, 0)
				local g = I.ground(p0)
				local f = T.made(I, V(0.8, 2.2, 0.4), F(p0) * A(rnd() * 2, rnd() * 6, 0.6), 0.8, "petal")
				K.tween(f, 0.6, { CFrame = F(g + V(0, 0.4, 0)) * A(1.3, rnd() * 6, 0) }, Enum.EasingStyle.Sine)
				K.tween(f, 0.2, { Transparency = 1 }, nil, nil, 0.58)
			end
			for i, at in I.targets do
				if i <= 3 then
					nip(I, at)
				end
			end
			for i, at in I.healed do
				if i <= 3 then
					X.petals(P, at + V(0, -1, 0), 1.8, 3, { rise = 4, life = 0.7 })
				end
			end
		end,
		fold = function(d, I)
			T.drop(d.n, "sail", 0.2)
			T.land(I, I.at, I.radius, 0.8)
			X.petals(K.lookOf(I), I.ground(I.at), I.radius * 0.7, 9, { rise = 6 })
		end,
	}
	BODY.glide = { up = self_(3.2, 0.8), shot = hand(1) }

	-- ══ triad: three over your head ══════════════════════════════════════════
	local THREE: { [string]: { string } } = { songs = { "life", "holy", "mana" }, elements = { "fire", "frost", "lightning" } }
	ON.triad = {
		three = function(d, I)
			local left = d.left or 8
			local parts, own = {}, {}
			for k, el in THREE[d.form] or THREE.songs do
				local J = as(d, el)
				local mine
				if d.form == "songs" then
					-- (a note: its head, its stem, its flag)
					mine = { orb(J, 1.4, left, J.pal.core), T.bar(I.at, I.at + UP, 0.24, J.pal.glow, left, NEON, 0), T.made(J, V(0.8, 1.9, 0.45), F(I.at), left, "petal") }
				elseif k == 1 then
					mine = { T.made(J, V(1.4, 3, 1.4), F(I.at), left, "spire"), orb(J, 1.2, left) }
				elseif k == 2 then
					mine = { T.made(J, V(1.7, 2.6, 1.7), F(I.at), left, "cluster"), orb(J, 0.7, left) }
				else
					mine = { T.made(J, V(0.8, 2.1, 0.5), F(I.at), left, "double"), T.made(J, V(0.8, 2.1, 0.5), F(I.at), left, "double") }
				end
				own[k] = mine
				for _, p in mine do
					table.insert(parts, p)
				end
			end
			local h
			h = T.stand(d, "three", parts, left + 0.1, function(s, _dt, t)
				local me = stance(I)
				for k, mine in own do
					local n = k - (s.used or 0)
					if n <= 0 then
						for _, p in mine do
							p.CFrame = F(me.Position - UP * 60)
						end
						continue
					end
					-- (the one that goes next waits in front and higher, the others behind it)
					local x = if n == 1 then 0 else (n - 2.5) * 4.4
					local at = me * F(if n == 1 then 0 elseif #own - (s.used or 0) == 2 then 1.8 else x, 4.6 + sin(t * 3 + k * 2) * 0.2 + (if n == 1 then 0.8 else 0), if n == 1 then -0.8 else 0.4)
					if d.form == "songs" then
						local c = at * A(0, 0, sin(t * 2.4 + k) * 0.14)
						mine[1].CFrame = c
						T.layBar(mine[2], (c * F(0.55, 0, 0)).Position, (c * F(0.55, 2.6, 0)).Position)
						mine[3].CFrame = c * F(1.05, 2, 0) * A(0, pi / 2, 0) * A(-0.7, 0, 0)
					elseif k == 3 then
						mine[1].CFrame = at * F(0.25, 0.8, 0) * A(0, 0, 0.5)
						mine[2].CFrame = at * F(-0.25, -0.8, 0) * A(0, 0, 0.5)
					else
						mine[1].CFrame = at * A(0, t * 2, 0)
						mine[2].CFrame = at
					end
				end
			end)
			h.used = 0
			X.ring(K.lookOf(I), I.ground(I.at), 3.4)
			K.sound("cast", I.at, 0.45, 1)
		end,
		use = function(d, I)
			local k = d.k or 1
			local h = T.held(d, "three")
			if h then
				h.used = max(h.used or 0, k)
			end
			local J = as(d, (THREE[d.form] or THREE.songs)[k] or "mana")
			local P = K.lookOf(J)
			local me = I.caster()
			local g = I.ground(me)
			if d.form == "elements" then
				local from = me + V(0, 4.8, 0)
				X.missile(P, from, J.to + V(0, 0.6, 0), 0.18, if k == 1 then "disc" elseif k == 2 then "shard" else "line", { size = 1.7 })
				X.line(P, from, J.to, 0.4, 1.5, 0.26, { grow = true, fold = true, color = J.pal.core, color1 = J.pal.glow })
				X.later(0.18, function()
					tap(J, J.to, 3)
					local B = K.body(J, 1)
					if k == 2 then
						for i = 1, K.Q(5) do
							local way = round(i * 1.26)
							K.spike(J.ground(J.to) + way * 1.8, 3.6, 1, B.color, B.material or Enum.Material.Ice, 0.9, way * 0.5, i * 0.015)
						end
					elseif k == 1 then
						X.ring(P, J.ground(J.to), J.radius)
						X.embers(P, J.ground(J.to), J.radius, 0.8)
					end
					K.landSound(J, J.to, 0.45)
				end)
				K.sound("cast", me, 0.45, 0.9 + k * 0.15)
				return
			end
			-- (each song goes out as a ring of its own colour)
			X.ring(P, g, J.radius)
			X.ring(P, g, J.radius * 0.6, { t0 = 0.08 })
			if k == 1 then
				for i, at in J.healed do
					if i <= 5 then
						X.blessed(P, at)
						X.petals(P, at - UP, 2, 5, { rise = 6 })
					end
				end
			elseif k == 2 then
				for i, at in J.healed do
					if i <= 5 then
						for j = 0, 2 do
							X.plates(P, at + V(0, 0.4, 0), round(j * 2 * pi / 3), 3, { life = 0.8 })
						end
					end
				end
			else
				T.land(J, me, J.radius, 0.9)
				for i = 1, K.Q(9) do
					local way = round(i / 9 * 2 * pi)
					X.line(P, g + way * 2 + V(0, 1.4, 0), g + way * J.radius + V(0, 1.4, 0), 0.3, 1.4, 0.3, { grow = true, fold = true, color = J.pal.glow, color1 = J.pal.core })
				end
			end
			K.sound("cast", me, 0.5, 0.8 + k * 0.2)
		end,
		arc = function(d, I)
			local J = as(d, "lightning")
			local P = K.lookOf(J)
			local was = I.at + V(0, 1, 0)
			for i, at in I.targets do
				X.bolt(P, was, at + V(0, 1, 0), { w = 0.9, life = 0.25 })
				nip(J, at, 1.3)
				was = at + V(0, 1, 0)
				if i == 1 and (d.k or 0) > 0 then
					T.land(J, at, 6, 1)
				end
			end
		end,
	}
	BODY.triad = { three = self_(3, 0.6), use = hand(0.9) }
end
