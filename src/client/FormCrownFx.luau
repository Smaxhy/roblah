--[[
	THE OTHER CROWNS' ULTIMATES THAT ONLY EXIST IN THE FORM, DRAWN (BitLeveling, ORIGINAL; server/HunterLive/
	Reigns/FormCrowns and Reigns/Grave do them; the first six are in client/FormUltFx, whose tools these are). One big
	thing you can name from across the street, then the ground's answer at its true reach.
		require(FormCrownFx)(tools) -> { [Monarch id] = { [ev] = f(d, I) } }
]]
return function(K: any): any
	local G, X = K.G, K.X
	local run, ease, solid, shake, under, look, body, boom = K.run, K.ease, K.solid, K.shake, K.under, K.look, K.body, K.boom
	local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
	local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
	local rgb = Color3.fromRGB
	local METAL, SLATE, WOOD = Enum.Material.Metal, Enum.Material.Slate, Enum.Material.Wood
	local E: { [string]: { [string]: (any, any) -> () } } = {}
	local kept: { [string]: any } = {} -- [player:what] = what a later beat goes on with
	local function key(d: any, what: string): string
		return tostring(d.player) .. ":" .. what
	end
	-- a thing out of several shapes, moved as one: rows of { as, size, frame, colour, material? }
	local function thing(life: number, rows: { any }): (CFrame, number?) -> ()
		local list = {}
		for _, r in rows do
			table.insert(list, { solid(r[1], r[2], r[4], life, r[5]), r[3] })
		end
		return function(cf: CFrame, tr: number?)
			for _, x in list do
				if x[1].Parent then
					G.put(x[1], cf * x[2])
					if tr then
						x[1].Transparency = tr
					end
				end
			end
		end
	end
	-- a pointed leaf of two shades, as two rows of a thing
	local function leaf(rows: { any }, s: Vector3, cf: CFrame, a: Color3, b: Color3, mat: any?, down: boolean?)
		local half = V(s.X / 2, s.Y, s.Z)
		table.insert(rows, { if down then "fang" else "blade", half, cf * CF(-s.X / 4, 0, 0), a, mat })
		table.insert(rows, { if down then "tooth" else "edge", half, cf * CF(s.X / 4, 0, 0), b, mat })
	end
	local function facing(at: Vector3, dir: Vector3): CFrame
		return CFrame.lookAt(at, at + V(dir.X, 0, dir.Z))
	end

	-- ── ANVIL ──
	local IRON, HOT, BRIGHT = rgb(86, 84, 92), rgb(255, 146, 58), rgb(255, 232, 178)
	E.anvil = {
		anvil = function(d, I)
			local P = look(I, HOT, BRIGHT)
			local at, life = under(I, I.at), (d.time or 3) + 1.6
			local put = thing(life, {
				{ "disc", V(15.3, 2.72, 15.3), CF(0, 1.36, 0), IRON, METAL }, { "disc", V(9.18, 5.1, 9.18), CF(0, 5.1, 0), rgb(66, 64, 74), METAL },
				{ "disc", V(16.32, 4.08, 16.32), CF(0, 9.52, 0), IRON, METAL }, { "disc", V(14.62, 0.68, 14.62), CF(0, 11.9, 0), rgb(188, 186, 196), METAL },
				{ "blade", V(6.8, 11.9, 3.74), CF(12.92, 9.69, 0) * A(0, 0, rad(-90)), IRON, METAL }, { "edge", V(5.1, 11.9, 3.74), CF(12.92, 9.69, 0) * A(0, 0, rad(-90)), rgb(132, 130, 142), METAL },
			})
			kept[key(d, "anvil")] = { at = at }
			run(life, function(t)
				local k = math.clamp(t / 0.35, 0, 1)
				put(CF(at + V(0, 70 * (1 - k * k), 0)) * A(0, rad(20), 0), ease((t - life + 0.5) / 0.45))
			end)
			X.gather(P, function(): Vector3
				return at + V(0, 3, 0)
			end, 0.35, { R = 16 })
			G.sound("heavy.whoosh", I.at, 0.9, 0.6)
		end,
		set = function(_d, I)
			local P = look(I, HOT, BRIGHT)
			boom(P, I, under(I, I.at), I.radius, 5, { spikes = "stone" })
			G.sound("golem.smash", I.at, 0.9, 0.8)
		end,
		raise = function(d, I)
			local at = under(I, I.at)
			local k = d.k or 1
			local s = 1 + k * 0.18
			local put = thing(0.85, {
				{ "rod", V(1.2 * s, 24 * s, 1.2 * s), CF(0, 12 * s, 0), rgb(96, 70, 52), WOOD },
				{ "rod", V(6 * s, 6 * s, 11 * s), CF(0, 24 * s, 0), IRON, METAL }, { "disc", V(6.6 * s, 6.6 * s, 1 * s), CF(0, 24 * s, -5.4 * s), HOT, METAL },
			})
			-- (it swings from behind the anvil, over the top, and down on it)
			local from = I.caster()
			local dir = V(at.X - from.X, 0, at.Z - from.Z)
			dir = if dir.Magnitude > 1 then dir.Unit else I.dir
			local foot = facing(at - dir * 24 * s + V(0, 12, 0), dir)
			run(0.8, function(t)
				local w = math.clamp(t / 0.3, 0, 1)
				put(foot * A(rad(-90 * w * w * w + 40 * (1 - w)), 0, 0), ease((t - 0.45) / 0.3))
			end)
			G.sound("heavy.whoosh", at, 0.8, 0.8 - k * 0.06)
		end,
		strike = function(d, I)
			local P = look(I, HOT, BRIGHT)
			local at = under(I, I.at)
			local k = d.k or 1
			boom(P, I, at + V(0, 0, 0), I.radius, if k == 3 then 6 else 4, { black = k == 3, ground = k == 3 })
			X.sparks(P, at + V(0, 12, 0), I.radius * 0.8, { n = (14 + k * 8) * P.q })
			X.core(P, at + V(0, 13, 0), 7 + k * 2)
			X.ring(P, at + V(0, 12, 0), I.radius * 0.6)
			G.sound("shield.bang", at, 1, 0.75 - k * 0.07)
			G.sound("ab.boom.big", at, 0.5 + k * 0.15, 1.1 - k * 0.1)
		end,
	}

	-- ── WILDS ──
	local HIDE, MANE, BONE = rgb(150, 112, 74), rgb(255, 196, 96), rgb(236, 224, 196)
	local function herdBeast(life: number, s: number): (CFrame, number, number?) -> ()
		local rows = {
			{ "ball", V(5, 5, 5) * s, CF(0, 5.2 * s, -1.6 * s), HIDE }, { "ball", V(4, 4, 4) * s, CF(0, 4.6 * s, 2 * s), HIDE:Lerp(rgb(60, 44, 40), 0.35) },
			{ "ball", V(3.2, 3.2, 3.2) * s, CF(0, 4.8 * s, -5 * s), HIDE:Lerp(BONE, 0.15) },
		}
		leaf(rows, V(1.2, 5, 0.9) * s, CF(-1.7 * s, 6.6 * s, -6 * s) * A(rad(-60), 0, rad(24)), BONE, BONE:Lerp(HIDE, 0.3))
		leaf(rows, V(1.2, 5, 0.9) * s, CF(1.7 * s, 6.6 * s, -6 * s) * A(rad(-60), 0, rad(-24)), BONE, BONE:Lerp(HIDE, 0.3))
		leaf(rows, V(3.4, 5, 1.4) * s, CF(0, 8 * s, -1 * s) * A(rad(40), 0, 0), MANE, MANE:Lerp(HIDE, 0.4))
		local put = thing(life, rows)
		local legs = {}
		for i = 1, 4 do
			legs[i] = solid("fang", V(1.1, 4.4, 1.1) * s, HIDE:Lerp(rgb(60, 44, 40), 0.5), life)
		end
		return function(cf: CFrame, t: number, tr: number?)
			local hop = math.abs(sin(t * 11)) * 1.3 * s
			put(cf * CF(0, hop, 0) * A(rad(sin(t * 22) * 5), 0, 0), tr)
			for i, p in legs do
				local x, z = if i % 2 == 0 then 1.6 * s else -1.6 * s, if i <= 2 then -2.4 * s else 2.4 * s
				G.put(p, cf * CF(x, hop + 3.4 * s, z) * A(rad(sin(t * 22 + (if i <= 2 then 0 else 2.2)) * 42), 0, 0) * CF(0, -1.8 * s, 0))
				if tr then
					p.Transparency = tr
				end
			end
		end
	end
	E.wilds = {
		herd = function(d, I)
			local P = look(I, MANE, BONE)
			local a = under(I, I.at)
			local dir, L = I.dir, (I.to - I.at).Magnitude
			local time = (d.time or 0.7)
			local side = V(-dir.Z, 0, dir.X)
			local n = if P.few then 2 else 4
			local w = I.radius
			for i = 1, n do
				local s = 0.8 + ((i + (d.k or 1)) % 3) * 0.22
				local off = side * w * (((i - 0.5) / n) * 2 - 1) * 0.8 - dir * ((i * 5) % 7)
				local put = herdBeast(time + 0.4, s)
				run(time + 0.35, function(t)
					put(facing(a + off + dir * L * math.min(1.05, t / time), dir), t + i, ease((t - time) / 0.3))
				end)
			end
			run(time, function(t)
				if math.floor(t * 12) % 2 == 0 then
					X.dust(P, a + dir * L * t / time, w * 0.35)
				end
			end)
			X.wave(P, a, dir, L, w, { h = 1.4, speed = L / time })
			shake(I, 0.3, if d.k == 1 then -4 else 0)
			G.sound("beast.growl", a, 0.8, 0.8 + (d.k or 1) * 0.05)
			G.sound("earth.rumble", a, 0.7, 1.2)
		end,
	}

	-- ── CODEX ──
	local INK, STAR = rgb(126, 150, 255), rgb(244, 246, 255)
	E.codex = {
		write = function(d, I)
			local P = look(I, INK, STAR)
			local at, R, life = under(I, I.at), I.radius, (d.time or 2) + 0.7
			local n = d.k or 7
			local stars = {}
			local h: any = {}
			kept[key(d, "page")] = h
			for i = 1, n do
				local rows = {}
				leaf(rows, V(1.5, 7, 0.8), CF(0, 3.2, 0), INK, STAR)
				leaf(rows, V(1.5, 4, 0.8), CF(0, -1.8, 0), INK, STAR, nil, true)
				leaf(rows, V(1.3, 3.4, 0.7), CF(1.5, 0, 0) * A(0, 0, rad(-90)), STAR, INK)
				leaf(rows, V(1.3, 3.4, 0.7), CF(-1.5, 0, 0) * A(0, 0, rad(90)), STAR, INK)
				local a = (i - 1) * 3 / n * pi * 2
				stars[i] = { thing(life, rows), at + V(cos(a), 0, sin(a)) * R }
			end
			run(life, function(t)
				for i, s in stars do
					local up = ease((t - (i - 1) * 0.05) / 0.3)
					-- (the page shuts: all seven run into the middle)
					local k = if h.shut then math.clamp((os.clock() - h.shut) / 0.22, 0, 1) else 0
					local p = s[2]:Lerp(at, k * k)
					s[1](CF(p + V(0, -8 + 14 * up + 6 * k + sin(t * 3 + i) * 0.4, 0)) * A(0, t * 1.6 + i + k * 5, 0), math.max(1 - up, if k >= 1 then 1 else 0, ease((t - life + 0.3) / 0.3)))
				end
			end)
			X.seal(P, at, R * 0.55, life, {})
			G.sound("arcane.beam", at, 0.6, 1.3)
		end,
		line = function(d, I)
			local P = look(I, INK, STAR)
			local a, b = under(I, I.at) + V(0, 6, 0), under(I, I.to) + V(0, 6, 0)
			X.line(P, a, b, 0.9, 0.9, 1.6, { color = STAR, color1 = INK, grow = true })
			X.split(P, under(I, I.at), under(I, I.to), { w = 2.2, speed = 500, life = 1.4 })
			X.core(P, b, 5)
			G.sound("holy.ding", I.to, 0.6, 0.9 + (d.k or 1) * 0.07)
		end,
		shut = function(d, I)
			local P = look(I, INK, STAR)
			local at, R = under(I, I.at), I.radius
			local h = kept[key(d, "page")]
			if h then
				h.shut = os.clock()
				kept[key(d, "page")] = nil
			end
			-- (and one stands where they met, as tall as a house: eight points, and it goes up in light)
			local rows = {}
			for q = 0, 3 do
				local turn = A(0, 0, q * pi / 2)
				leaf(rows, V(3.4, 17, 1.6), turn * CF(0, 9, 0), INK, STAR)
				leaf(rows, V(2.4, 9, 1.2), turn * A(0, 0, pi / 4) * CF(0, 5, 0), STAR, INK)
			end
			local put = thing(1.2, rows)
			run(1.15, function(t)
				local k = ease((t - 0.18) / 0.1)
				put(facing(at + V(0, 14 + t * 5, 0), I.dir) * A(0, t * 2.4, 0), if k <= 0 then 1 else ease((t - 0.7) / 0.4))
			end)
			task.delay(0.2, function()
				boom(P, I, at, R, 6, { black = true, spikes = "crystal" })
				G.sound("arcane.blast", at, 1, 0.8)
				G.sound("ab.boom.big", at, 0.7, 1.1)
			end)
		end,
	}

	-- ── STORM ──
	local VOLT, WHITE, CLOUD = rgb(120, 170, 255), rgb(240, 248, 255), rgb(92, 100, 128)
	E.storm = {
		eye = function(d, I)
			local P = look(I, VOLT, WHITE)
			local R, life = I.radius, (d.time or 5) + 0.6
			-- (a wall of cloud goes round at its true edge, low, and a crown of it over you)
			local n = if P.few then 8 else 18
			local torn = {}
			for i = 1, n do
				local rows = {}
				local long = 13 + (i * 5 % 9)
				local c1 = CLOUD:Lerp(VOLT, (i % 4) * 0.12)
				-- (a point before and a longer one behind, lying along the wind)
				leaf(rows, V(3.4, long * 0.45, 1.6), CF(0, long * 0.22, 0), c1, c1:Lerp(WHITE, 0.35))
				leaf(rows, V(3.4, long, 1.6), CF(0, -long * 0.5, 0), c1, c1:Lerp(WHITE, 0.35), nil, true)
				torn[i] = thing(life, rows)
			end
			local nextRing = 0
			run(life, function(t)
				local c = under(I, body(I))
				local up, gone = ease(t / 0.4), ease((t - life + 0.45) / 0.4)
				for i, put in torn do
					local high = i % 3 == 0
					local a = i / n * pi * 2 + t * (if high then 2.8 else 1.9)
					local rr = (if high then R * 0.4 else R) * up
					local y = if high then 24 + (i % 4) else 2.5 + (i * 7 % 5) * 3
					put(CF(c + V(cos(a) * rr, y, sin(a) * rr)) * A(0, -a, 0) * A(rad(90), 0, 0), math.max(0.15, 1 - up, gone))
				end
				if t >= nextRing and gone == 0 then
					nextRing = t + 0.8
					X.ring(P, c, R)
				end
			end)
			X.dim(P, 0.25, life)
			G.sound("wind.big", I.at, 1, 0.8)
		end,
		strike = function(d, I)
			local P = look(I, VOLT, WHITE)
			local to = under(I, I.at)
			local top = under(I, body(I)) + V(0, 26, 0)
			X.bolt(P, top, to, { w = 0.95, life = 0.24 })
			X.core(P, to + V(0, 1, 0), 5)
			if d.to then
				X.bolt(P, to + V(0, 2, 0), under(I, I.to) + V(0, 2, 0), { w = 0.6, life = 0.2 })
			end
			if (d.k or 1) % 3 == 1 then
				X.mark(P, to, 3.4, 1.8)
				G.sound("volt.crack", to, 0.7, 0.9 + ((d.k or 1) % 5) * 0.06)
			end
		end,
		["break"] = function(d, I)
			local P = look(I, VOLT, WHITE)
			local at = under(I, I.at)
			for i, s in d.spots or {} do
				local p = under(I, V(s[1], s[2], s[3]))
				X.beam(P, p, p + V(0, 60, 0), 2.4, { hold = 0.12, tap = true, t0 = i * 0.03 })
			end
			boom(P, I, at, I.radius, 6, { black = true })
			G.sound("volt.crack", at, 1, 0.6)
			G.sound("ab.boom.big", at, 1, 0.8)
		end,
	}

	-- ── VEIL ──
	local SHADE, LILAC = rgb(150, 104, 214), rgb(240, 222, 255)
	E.veil = {
		dark = function(d, I)
			local P = look(I, SHADE, LILAC)
			local life = d.time or 4
			local h = { over = false }
			kept[key(d, "veil")] = h
			if I.me then
				X.dim(P, 0.55, life)
			end
			-- (street lamps going out: a ring of them shuts toward you, and long curtains stand in the dark)
			local R = I.radius
			local at = under(I, I.at)
			local n = if P.few then 6 else 12
			local cloths = {}
			for i = 1, n do
				local rows = {}
				local dark, lit = rgb(46, 36, 72), SHADE:Lerp(rgb(40, 30, 66), 0.45)
				for q = -1, 1 do
					local high = (if q == 0 then 22 else 13) + (i * 7 + q * 3) % 5
					leaf(rows, V(4.6, high, 0.9), CF(q * 3.6, high / 2 - 8, 0) * A(0, 0, rad(-q * 9)), dark, lit)
				end
				cloths[i] = thing(life + 0.5, rows)
			end
			run(life + 0.45, function(t)
				local up = ease(t / 0.35)
				local gone = if h.over then 1 else ease((t - life) / 0.4)
				for i, put in cloths do
					local a = i / n * pi * 2 + t * 0.12
					local p = at + V(cos(a) * R, -16 + 24 * up, sin(a) * R)
					put(CFrame.lookAt(p, V(at.X, p.Y, at.Z)) * A(rad(sin(t * 1.7 + i) * 5), 0, 0), math.max(0.12, gone))
				end
			end)
			X.smoke(P, I.at, 7, 1)
			X.clones(P, 3, { life = 0.6, every = 0.08 })
			G.sound("void.reverse", I.at, 1, 0.7)
		end,
		mark = function(d, I)
			local P = look(I, SHADE, LILAC)
			local k = d.k or 1
			local a = k * 1.3
			X.cut(P, I.at + V(0, 1.4, 0), V(cos(a), 0.7, sin(a)).Unit, 5, 0.4, 0.5)
			G.sound("blade.swish", I.at, 0.35, 1.2 + k * 0.08)
		end,
		cutall = function(d, I)
			local h = kept[key(d, "veil")]
			if h then
				h.over = true
				kept[key(d, "veil")] = nil
			end
			local P = look(I, SHADE, LILAC)
			for i, s in d.spots or {} do
				local p = V(s[1], s[2], s[3])
				for j, tilt in { 0.8, -0.8 } do
					X.cut(P, p + V(0, 1, 0), (V(cos(i), 0, sin(i)) + V(0, tilt, 0)).Unit, 18, 1.6, 0.6, { t0 = i * 0.03 + j * 0.03 })
				end
				X.core(P, p, 7, { t0 = i * 0.03 })
				X.mark(P, under(I, p), 5, 2.6)
			end
			boom(P, I, under(I, I.at), math.max(16, I.radius * 0.5), 5, { black = true, ground = false })
			G.sound("blade.hit", I.at, 1, 0.65)
			G.sound("ab.boom.big", I.at, 0.7, 1.2)
		end,
	}

	-- ── VENOMS ──
	local WILT, NUMB, SCALD = rgb(142, 214, 86), rgb(154, 120, 226), rgb(255, 128, 92)
	E.venoms = {
		pour = function(d, I)
			local P = look(I, WILT, rgb(226, 255, 178))
			local at, R, life = under(I, I.at), I.radius, (d.time or 5) + 0.7
			-- (three cups tip over it, each its own colour, and the pool grows out from where they meet)
			for i, hue in { WILT, NUMB, SCALD } do
				local a = i / 3 * pi * 2
				local put = thing(1.5, {
					{ "disc", V(8.28, 1.26, 8.28), CF(0, 6.12, 0), rgb(214, 196, 150), METAL }, { "fang", V(3.96, 6.48, 7.2), CF(-1.98, 2.52, 0), rgb(176, 150, 104), METAL },
					{ "tooth", V(3.96, 6.48, 7.2), CF(1.98, 2.52, 0), rgb(206, 184, 136), METAL }, { "disc", V(5.04, 0.9, 5.04), CF(0, -1.44, 0), rgb(176, 150, 104), METAL },
				})
				local p = at + V(cos(a) * 12, 19, sin(a) * 12)
				run(1.4, function(t)
					local tip = ease((t - 0.1) / 0.3)
					put(CFrame.lookAt(p, V(at.X, p.Y, at.Z)) * A(rad(-115 * tip), 0, 0), math.max(1 - ease(t / 0.1), ease((t - 0.95) / 0.4)))
				end)
				local Q = look(I, hue, hue:Lerp(Color3.new(1, 1, 1), 0.5))
				X.line(Q, p, at, 1.4, 0.7, 0.8, { t0 = 0.25, grow = true, bend = V(0, 4, 0), color = Q.hot, color1 = hue })
			end
			local pool = {}
			for i, hue in { WILT:Lerp(rgb(40, 60, 30), 0.3), NUMB, SCALD } do
				pool[i] = solid("disc", V(1, 0.24 + i * 0.05, 1), hue, life, Enum.Material.Glass, 0.35)
			end
			local n = if P.few then 5 else 10
			local bubbles = {}
			for i = 1, n do
				bubbles[i] = solid("ball", V(1, 1, 1), ({ WILT, NUMB, SCALD })[i % 3 + 1], life, Enum.Material.Glass, 0.2)
			end
			run(life, function(t)
				local r = R * (0.4 + 0.6 * math.clamp(t / (d.time or 5), 0, 1)) * ease(t / 0.4)
				local gone = ease((t - life + 0.5) / 0.45)
				for i, p in pool do
					local w = r * 2 * ({ 1, 0.7, 0.42 })[i]
					G.size(p, V(w, 0.24 + i * 0.05, w))
					G.put(p, CF(at + V(cos(t * 0.6 + i * 2) * r * 0.12, 0.12 + i * 0.04, sin(t * 0.6 + i * 2) * r * 0.12)))
					p.Transparency = math.max(0.35, gone)
				end
				for i, p in bubbles do
					local k = (t * 0.8 + i * 0.37) % 1
					local a, q = i * 2.4 + math.floor(t * 0.8 + i * 0.37), math.sqrt((i - 0.5) / n) * r
					local s = 0.6 + 2.2 * k
					p.Size = V(s, s, s)
					p.CFrame = CF(at + V(cos(a) * q, k * 3.4, sin(a) * q))
					p.Transparency = math.max(0.2 + k * 0.7, gone)
				end
			end)
			G.sound("fire.sizzle", at, 0.9, 0.7)
		end,
		rise = function(d, I)
			local P = look(I, WILT, rgb(226, 255, 178))
			X.ring(P, under(I, I.at), I.radius)
			if (d.k or 1) % 4 == 0 then
				X.smoke(P, under(I, I.at) + V(0, 2, 0), I.radius * 0.5, 1.2)
			end
		end,
		bloomout = function(_d, I)
			local at = under(I, I.at)
			for i, hue in { SCALD, NUMB, WILT } do
				local P = look(I, hue, hue:Lerp(Color3.new(1, 1, 1), 0.55))
				if i == 3 then
					boom(P, I, at, I.radius, 6, { black = true })
					X.petals(P, at, I.radius * 0.7, 20 * P.q, { life = 1.4 })
				else
					X.ring(P, at + V(0, i * 2, 0), I.radius * (0.4 + i * 0.25), { t0 = i * 0.06 })
				end
			end
			G.sound("fire.sizzle", at, 1, 0.5)
			G.sound("ab.boom.big", at, 0.9, 1)
		end,
	}

	-- ── BASTION ──
	local WALL, GILT, PEARL = rgb(172, 164, 152), rgb(255, 208, 116), rgb(255, 248, 226)
	local function gateOf(life: number, w: number): (CFrame, number?) -> ()
		local h = w * 1.05
		local rows: { any } = {}
		for s = -1, 1, 2 do
			table.insert(rows, { "rod", V(4, h * 1.15, 4), CF(s * w, h * 0.575, 0), WALL, SLATE })
			table.insert(rows, { "disc", V(5.4, 1.4, 5.4), CF(s * w, h * 1.16, 0), GILT, METAL })
			leaf(rows, V(4.4, 6, 4.4), CF(s * w, h * 1.16 + 3.4, 0), WALL, WALL:Lerp(PEARL, 0.4), SLATE)
			-- (its two doors, barred)
			for b = 0, 3 do
				table.insert(rows, { "rod", V(1.3, h * 0.96, 1.3), CF(s * (w * 0.14 + b * w * 0.22), h * 0.48, 0), if b % 2 == 0 then GILT else rgb(140, 128, 112), METAL })
			end
			table.insert(rows, { "rod", V(w * 0.94, 1.5, 1.5), CF(s * w * 0.48, h * 0.3, 0), WALL, METAL })
			table.insert(rows, { "rod", V(w * 0.94, 1.5, 1.5), CF(s * w * 0.48, h * 0.8, 0), WALL, METAL })
		end
		table.insert(rows, { "disc", V(w * 0.44, w * 0.44, 1.6), CF(0, h * 0.55, -0.6), GILT, METAL })
		return thing(life, rows)
	end
	E.bastion = {
		gate = function(d, I)
			local P = look(I, GILT, PEARL)
			local at, life = under(I, I.at), (d.time or 3.5) + 2.6
			local w = math.min(16, I.radius)
			local put = gateOf(life, w)
			local h: any = { at = at, dir = I.dir, hit = 0, w = w }
			kept[key(d, "gate")] = h
			run(life, function(t)
				h.hit = math.max(0, h.hit - 0.05)
				if h.go then
					local k = math.clamp((os.clock() - h.go.t0) / h.go.time, 0, 1)
					put(facing(h.go.from:Lerp(h.go.to, k), h.go.dir) * A(rad(-6 * (1 - k)), 0, 0), ease((os.clock() - h.go.t0 - h.go.time - 0.15) / 0.5))
				else
					local up = ease(t / 0.3)
					put(facing(at + V(0, -w * 1.5 * (1 - up), 0), I.dir) * CF(sin(t * 60) * h.hit * 0.3, 0, h.hit * 0.8), 0)
				end
			end)
			X.dust(P, at, w)
			X.ring(P, at, w)
			shake(I, 0.4, -3)
			G.sound("golem.smash", at, 0.9, 0.7)
		end,
		held = function(d, I)
			local h = kept[key(d, "gate")]
			local P = look(I, GILT, PEARL)
			if h then
				h.hit = 1
				local p = h.at + V(0, 6, 0)
				X.core(P, p, 5 + (d.k or 0))
				X.sparks(P, p, 6, { n = 8 * P.q })
			end
			G.sound("shield.bang", I.at, 0.7, 0.9 - (d.k or 0) * 0.05)
		end,
		push = function(d, I)
			local h = kept[key(d, "gate")]
			local P = look(I, GILT, PEARL)
			local a, b = under(I, I.at), under(I, I.to)
			local time = d.time or 1
			if h then
				h.go = { t0 = os.clock(), time = time, from = h.at, to = b, dir = I.dir }
			end
			X.wave(P, a, I.dir, (b - a).Magnitude, I.radius, { h = 2.4, speed = (b - a).Magnitude / time })
			run(time, function(t)
				if math.floor(t * 14) % 2 == 0 then
					X.dust(P, a:Lerp(b, t / time), I.radius * 0.6)
				end
			end)
			shake(I, 0.5, -5)
			G.sound("earth.rumble", a, 1, 1)
			G.sound("armor.rattle", a, 0.8, 0.7)
		end,
		ram = function(d, I)
			kept[key(d, "gate")] = nil
			local P = look(I, GILT, PEARL)
			boom(P, I, under(I, I.at), I.radius, 6, { black = true, spikes = "stone" })
			G.sound("shield.bang", I.at, 1, 0.5)
			G.sound("ab.boom.big", I.at, 1, 0.75)
		end,
	}

	-- ── TIDE ──
	local DEEP, SEA, FOAM = rgb(28, 92, 134), rgb(64, 164, 206), rgb(236, 250, 255)
	-- (a wall of water: curling sheets side by side, each two shades, with foam along the top)
	local function waveOf(life: number, w: number, high: number, n: number): (CFrame, number, number?) -> ()
		local cols = {}
		for i = 1, n do
			local x = ((i - 0.5) / n * 2 - 1) * w
			local wide = w * 2 / n * 1.12
			local h = high * (0.86 + 0.14 * sin(i * 2.3)) * (1 - 0.3 * math.abs(x / w) ^ 2)
			-- (each a tongue of water: its back, its lit face, and the crest that is already falling over)
			local rows = {}
			leaf(rows, V(wide * 1.5, h, high * 0.42), CF(x, h / 2, 0) * A(rad(6), 0, 0), DEEP, DEEP:Lerp(SEA, 0.45), Enum.Material.Glass)
			leaf(rows, V(wide * 1.2, h * 0.8, high * 0.3), CF(x + wide * 0.35, h * 0.38, -high * 0.16) * A(rad(-8), 0, rad((i % 3 - 1) * 7)), SEA, SEA:Lerp(FOAM, 0.35), Enum.Material.Glass)
			leaf(rows, V(wide * 0.8, h * 0.5, high * 0.14), CF(x, h * 0.86, -high * 0.22) * A(rad(-72), 0, 0), FOAM, FOAM:Lerp(SEA, 0.25))
			leaf(rows, V(wide * 0.5, h * 0.34, high * 0.12), CF(x + wide * 0.5, h * 0.62, -high * 0.3) * A(rad(-58), rad(14), 0), FOAM, FOAM:Lerp(SEA, 0.4))
			cols[i] = thing(life, rows)
		end
		return function(cf: CFrame, t: number, tr: number?)
			for i, put in cols do
				put(cf * CF(0, sin(t * 6 + i * 0.9) * 0.7, sin(t * 4 + i) * 0.8), tr)
			end
		end
	end
	E.tide = {
		ebb = function(d, I)
			local P = look(I, SEA, FOAM)
			local a, b = under(I, I.at), under(I, I.to)
			local time = d.time or 1.2
			for i = -2, 2 do
				local side = V(-I.dir.Z, 0, I.dir.X) * I.radius * i / 2.4
				X.line(P, b + side, a + side * 0.5, 0.9, 0.3, time, { grow = true, color = FOAM, color1 = SEA, bend = V(0, 1.5, 0) })
			end
			X.ring(P, a, 9)
			G.sound("wind.big", a, 0.8, 0.7)
		end,
		wall = function(d, I)
			local P = look(I, SEA, FOAM)
			local a, b = under(I, I.at), under(I, I.to)
			local time = d.time or 1
			local high = if d.k == 2 then 12 else 17
			local put = waveOf(time + 0.6, I.radius, high, if P.few then 4 else 7)
			run(time + 0.55, function(t)
				local k = math.min(1, t / time)
				local down = ease((t - time) / 0.5)
				put(facing(a:Lerp(b, k) + V(0, -high * (1 - ease(t / 0.18)) - high * down, 0), I.dir), t, if down > 0.7 then (down - 0.7) / 0.3 else 0)
				if math.floor(t * 12) % 3 == 0 and t < time then
					X.sparks(P, a:Lerp(b, k) + V(0, 3, 0), I.radius * 0.7, { n = 5 * P.q })
				end
			end)
			X.wave(P, a, I.dir, (b - a).Magnitude, I.radius, { h = 1.6, speed = (b - a).Magnitude / time })
			task.delay(time, function()
				boom(P, I, b, I.radius * 1.2, if d.k == 2 then 6 else 5, { black = d.k == 2, ground = false })
				G.sound("ab.boom.big", b, 0.8, 0.9)
			end)
			shake(I, 0.4, -4)
			G.sound("wind.burst", a, 1, 0.6)
			G.sound("earth.rumble", a, 0.7, 1.3)
		end,
	}

	-- ── HORIZON ──
	local SUN, FLIGHT = rgb(255, 214, 120), rgb(255, 252, 230)
	E.horizon = {
		eyes = function(d, I)
			local P = look(I, SUN, FLIGHT)
			local life = (d.time or 5) + 0.6
			local n = d.k or 5
			local h = { left = n }
			kept[key(d, "eyes")] = h
			-- (five arrows wait in the sky behind you, each as long as a car, points down)
			local arrows = {}
			for i = 1, n do
				local rows = { { "rod", V(0.6, 11, 0.6), CF(0, 0, 0), rgb(214, 198, 160) } }
				leaf(rows, V(2, 4, 0.7), CF(0, -7, 0), SUN, FLIGHT, METAL, true)
				leaf(rows, V(2.6, 4, 0.4), CF(0, 5, 0), FLIGHT, SUN)
				arrows[i] = thing(life, rows)
			end
			run(life, function(t)
				local c = body(I)
				for i, put in arrows do
					local a = rad(-60 + (i - 1) * 120 / (n - 1))
					local cf = facing(c, I.dir) * CF(sin(a) * 13, 17 + cos(a) * 5 + sin(t * 2 + i) * 0.5, 7)
					put(cf * A(0, 0, a * 0.5), if i > h.left then 1 else math.max(1 - ease((t - i * 0.05) / 0.2), ease((t - life + 0.3) / 0.3)))
				end
			end)
			X.gather(P, function(): Vector3
				return body(I) + V(0, 18, 0)
			end, 0.4, { R = 14 })
			G.sound("bow.draw", I.at, 1, 0.7)
		end,
		call = function(d, I)
			local h = kept[key(d, "eyes")]
			if h then
				h.left = (d.k and 5 - d.k) or 0
			end
			local P = look(I, SUN, FLIGHT)
			local at = under(I, I.at)
			local time = d.time or 0.45
			local from = at - I.dir * 150 + V(0, 120, 0)
			local way = (at - from).Unit
			local rows = { { "rod", V(1.1, 26, 1.1), CF(0, 0, 0), rgb(236, 222, 184) } }
			leaf(rows, V(4, 8, 1.2), CF(0, 16, 0), SUN, FLIGHT, METAL)
			leaf(rows, V(5, 8, 0.6), CF(0, -12, 0), FLIGHT, SUN)
			local put = thing(time + 0.9, rows)
			X.ring(P, at, I.radius)
			run(time + 0.85, function(t)
				local k = math.min(1, t / time)
				put(CFrame.lookAt(from:Lerp(at, k * k) - way * 14, at + way * 40) * A(rad(-90), 0, 0), ease((t - time - 0.4) / 0.4))
			end)
			G.sound("bow.release", I.caster(), 0.8, 0.8)
		end,
		land = function(d, I)
			local P = look(I, SUN, FLIGHT)
			local last = d.k == 5
			boom(P, I, under(I, I.at), I.radius, if last then 6 else 4, { black = last })
			X.pins(P, under(I, I.at), I.radius * 0.8, 6)
			G.sound("arrow.hit", I.at, 1, 0.6)
			G.sound("ab.boom.big", I.at, if last then 1 else 0.5, if last then 0.8 else 1.2)
		end,
	}

	-- ── HOST ──
	local OLIVE, CREAM, FLAG = rgb(120, 126, 82), rgb(238, 226, 190), rgb(214, 92, 62)
	local function rider(life: number, s: number): (CFrame, number, number?) -> ()
		local rows = {
			{ "ball", V(4.2, 4.2, 4.2) * s, CF(0, 4.4 * s, -1.4 * s), OLIVE }, { "ball", V(3.8, 3.8, 3.8) * s, CF(0, 4.4 * s, 1.6 * s), OLIVE:Lerp(rgb(50, 50, 40), 0.3) },
			{ "fang", V(1.6, 4.6, 2) * s, CF(0, 6.2 * s, -3.8 * s) * A(rad(-140), 0, 0), OLIVE:Lerp(CREAM, 0.2) },
			{ "rod", V(2, 3.4, 2) * s, CF(0, 7.8 * s, 0.4 * s), CREAM, METAL }, { "ball", V(1.7, 1.7, 1.7) * s, CF(0, 10.2 * s, 0.4 * s), CREAM:Lerp(OLIVE, 0.3), METAL },
			{ "rod", V(0.5, 0.5, 15) * s, CF(1.7 * s, 7.6 * s, -4 * s), rgb(110, 84, 58), WOOD },
		}
		leaf(rows, V(1.2, 3, 0.6) * s, CF(1.7 * s, 7.6 * s, -12.6 * s) * A(rad(-90), 0, 0), CREAM, rgb(255, 255, 244), METAL)
		leaf(rows, V(3, 4.6, 0.3) * s, CF(1.7 * s, 9.4 * s, 1.4 * s) * A(rad(60), 0, 0), FLAG, FLAG:Lerp(CREAM, 0.35))
		local put = thing(life, rows)
		local legs = {}
		for i = 1, 4 do
			legs[i] = solid("fang", V(0.9, 4, 0.9) * s, OLIVE:Lerp(rgb(50, 50, 40), 0.45), life)
		end
		return function(cf: CFrame, t: number, tr: number?)
			local hop = math.abs(sin(t * 10)) * s
			put(cf * CF(0, hop, 0) * A(rad(sin(t * 20) * 4), 0, 0), tr)
			for i, p in legs do
				G.put(p, cf * CF(if i % 2 == 0 then 1.3 * s else -1.3 * s, hop + 3.2 * s, if i <= 2 then -2.2 * s else 2.2 * s) * A(rad(sin(t * 20 + (if i <= 2 then 0 else 2.2)) * 45), 0, 0) * CF(0, -1.6 * s, 0))
				if tr then
					p.Transparency = tr
				end
			end
		end
	end
	E.host = {
		horn = function(_d, I)
			local P = look(I, OLIVE, CREAM)
			X.ring(P, under(I, I.at), 12)
			X.ring(P, under(I, I.at) + V(0, 4, 0), 18, { t0 = 0.08 })
			G.sound("march", I.at, 1, 1)
		end,
		ride = function(d, I)
			local P = look(I, FLAG, CREAM)
			local a, b = under(I, I.at), under(I, I.to)
			local L, time = (b - a).Magnitude, d.time or 1.5
			local side = V(-I.dir.Z, 0, I.dir.X)
			local n = if P.few then 3 else 7
			for i = 1, n do
				-- (a wedge: the first in the middle, the others behind their shoulders)
				local row = math.floor(i / 2)
				local off = side * (if i % 2 == 0 then 1 else -1) * row * I.radius / math.max(1, n / 2) - I.dir * row * 5
				local put = rider(time + 0.5, 1 + (i % 3) * 0.12)
				run(time + 0.45, function(t)
					put(facing(a + off + I.dir * L * t / time, I.dir), t + i * 0.7, math.max(1 - ease(t / 0.12), ease((t - time) / 0.35)))
				end)
			end
			run(time, function(t)
				if math.floor(t * 12) % 2 == 0 then
					X.dust(P, a:Lerp(b, t / time), I.radius * 0.5)
				end
			end)
			X.wave(P, a, I.dir, L, I.radius, { h = 1.3, speed = L / time })
			if d.k == 2 then
				task.delay(time * 0.92, function()
					boom(P, I, a:Lerp(b, 0.92), I.radius * 1.2, 5, { black = true, ground = false })
				end)
			end
			shake(I, 0.4, -4)
			G.sound("march", a, 1, 1.15)
			G.sound("earth.rumble", a, 0.8, 1.2)
		end,
	}

	-- ── GRAVE ──
	-- (two hands as big as houses, palm to palm across the place, and what is between them)
	local Bone: any = require(script.Parent:WaitForChild("BoneKit"))
	E.grave = {
		hands = function(d, I)
			local P = look(I, Bone.JADE, Bone.BONE)
			local g = under(I, I.at)
			local time = d.time or 4
			local high = math.clamp((I.radius or 12) * 0.85, 18, 40)
			local dir = V(I.dir.X, 0, I.dir.Z)
			dir = if dir.Magnitude > 0.05 then dir.Unit else V(0, 0, -1)
			local side = V(-dir.Z, 0, dir.X)
			local far = high * 0.62
			local B = Bone.new(G.K.part, P.few)
			local set = { B.hand(time + 2, high), B.hand(time + 2, high) }
			local w: any = { t = 0, tear = -9 }
			kept[key(d, "hands")] = w
			run(time + 1.5, function(t)
				w.t = t
				local up = ease(t / 0.55)
				up += 0.06 * sin(math.clamp(t / 0.55, 0, 1) * pi)
				local shut = if w.shut then ease((t - w.shut) / w.time) else 0
				shut *= shut
				local gone = if w.shut then ease((t - w.shut - w.time - 0.45) / 0.5) elseif w.sunk then ease((t - w.sunk) / 0.6) else ease((t - time - 0.6) / 0.6)
				local grip = math.clamp(1 - (t - w.tear) * 2.6, 0, 1)
				for i, s in set do
					local k = if i == 1 then 1 else -1
					local at = g + side * k * (far * (1 - shut) + high * 0.07 * shut)
					at += V(0, high * (-1.05 + 0.85 * up + 0.24 * shut - 1.1 * gone), 0)
					s.set(CFrame.lookAt(at, at - side * k) * A(rad(10 - 24 * grip * (1 - shut) - 6 * shut + 2 * sin(t * 1.7 + i)), 0, rad(3 * k)), 0.1 + 0.4 * grip * (1 - shut) + 0.03 * sin(t * 2.3 + i), 1.1 - 0.5 * shut)
				end
			end)
			for _, k in { 1, -1 } do
				local at = g + side * k * far
				X.dust(P, at, high * 0.4, { n = 8, t0 = 0.12 })
				X.ground(P, at, high * 0.34)
			end
			X.gather(P, I.at, 0.5, { R = far, big = 1.4 })
			shake(I, 0.5, -3)
			G.sound("earth.quake", g, 0.9, 0.8)
			G.sound("ghost.exhale", g, 0.9, 0.6)
		end,
		tear = function(d, I)
			local w = kept[key(d, "hands")]
			if w and not w.shut then
				w.tear = w.t
			end
			local P = look(I, Bone.JADE, Bone.BONE)
			local most = if P.few then 2 else 5
			for i, at in I.targets do
				if i <= most then
					X.sparks(P, at, 4)
					X.spikes(P, at, 3, "bone", { n = 0.5, rings = { { 1, 6, 0.8 } }, life = 0.5 })
				end
			end
			if (d.k or 1) % 2 == 0 then
				G.sound("earth.crack", I.at, 0.4, 1.1)
			end
		end,
		shut = function(d, I)
			local w = kept[key(d, "hands")]
			if w then
				w.shut, w.time = w.t, d.time or 0.35
			end
			X.gather(look(I, Bone.JADE, Bone.BONE), I.at, d.time or 0.35, { R = I.radius })
			G.sound("heavy.whoosh", I.at, 1, 0.6)
		end,
		-- (whoever held them up is beaten: they go back down)
		sink = function(d)
			local w = kept[key(d, "hands")]
			if w and not w.shut then
				w.sunk = w.t
			end
		end,
		clap = function(d, I)
			local P = look(I, Bone.JADE, Bone.BONE)
			boom(P, I, under(I, I.at) + V(0, 2, 0), I.radius, 6, { black = true, spikes = "bone" })
			X.ring(P, under(I, I.at) + V(0, 14, 0), I.radius * 0.5, { t0 = 0.02 })
			G.sound("earth.quake", I.at, 1, 1)
			kept[key(d, "hands")] = nil
		end,
	}

	-- ── BLOOM ──
	local BARK, LEAF, BLOSSOM = rgb(116, 84, 62), rgb(110, 190, 84), rgb(255, 176, 206)
	E.bloom = {
		tree = function(d, I)
			local P = look(I, LEAF, BLOSSOM)
			local at, R, life = under(I, I.at), I.radius, (d.time or 6) + 1.4
			local high = 34
			local trunk = {}
			for i = 1, 3 do
				local a = i / 3 * pi * 2
				trunk[i] = { solid("blade", V(3.4, high, 3), BARK, life, WOOD), solid("edge", V(3.4, high, 3), BARK:Lerp(rgb(170, 130, 92), 0.4), life, WOOD), a }
			end
			local n = if P.few then 4 else 9
			local crown = {}
			for i = 1, n do
				local a, r = i * 2.4, math.min(20, R * 0.5) * math.sqrt((i - 0.5) / n)
				local s = 10 + (i * 3 % 5)
				-- (a bough: three great leaves, or petals, spread like a hand)
				local rows = {}
				local c1 = if i % 3 == 0 then BLOSSOM else LEAF:Lerp(rgb(58, 128, 70), (i % 4) * 0.22)
				local c2 = if i % 3 == 0 then rgb(255, 224, 236) else c1:Lerp(rgb(206, 236, 140), 0.35)
				for q = -1, 1 do
					leaf(rows, V(s * 0.62, s * (if q == 0 then 1.5 else 1.2), s * 0.2), A(0, 0, rad(-q * 48)) * CF(0, s * 0.55, q * 0.6), c1, c2)
				end
				crown[i] = { thing(life, rows), CF(cos(a) * r, high - 2 - r * 0.2 + (i % 3) * 1.6, sin(a) * r) * A(0, -a + pi / 2, 0) * A(rad(-32 - r * 1.6), 0, 0) }
			end
			kept[key(d, "tree")] = true
			local nextRing, nextFall = 0.5, 0.6
			run(life, function(t)
				local up = ease(t / 0.7)
				local gone = ease((t - life + 0.7) / 0.65)
				local cam = game:GetService("Workspace").CurrentCamera
				-- (your own camera is often inside its crown: it thins out for you)
				local thin = if I.me and cam and (cam.CFrame.Position - (at + V(0, high, 0))).Magnitude < 34 then 0.7 else 0.12
				for _, s in trunk do
					local cf = CF(at + V(cos(s[3]) * 1.6, high * (up - 0.5), sin(s[3]) * 1.6)) * A(0, -s[3], 0) * A(0, 0, rad(4))
					G.put(s[1], cf * CF(-1.7, 0, 0))
					G.put(s[2], cf * CF(1.7, 0, 0))
					s[1].Transparency, s[2].Transparency = gone, gone
				end
				local open_ = ease((t - 0.35) / 0.5)
				for i, c in crown do
					local cf = c[2]
					c[1](CF(at) * CF(cf.X * open_, cf.Y * up, cf.Z * open_) * cf.Rotation * A(rad(sin(t * 1.4 + i) * 3), 0, 0), math.max(thin, gone, 1 - open_))
				end
				if gone == 0 and t >= nextRing then
					nextRing = t + 1
					X.ring(P, at, R)
				end
				if gone == 0 and t >= nextFall then
					nextFall = t + 0.8
					X.petals(look(I, BLOSSOM, rgb(255, 236, 242)), at + V(0, 20, 0), 14, 8 * P.q, { life = 1.6 })
				end
			end)
			X.ground(P, at, 8, { life = 2 })
			G.sound("earth.burst", at, 0.9, 0.7)
			G.sound("holy.rise", at, 0.7, 0.8)
		end,
		roots = function(d, I)
			local P = look(I, LEAF, BLOSSOM)
			local at = under(I, I.at)
			for i, s in d.spots or {} do
				local p = under(I, V(s[1], s[2], s[3]))
				X.line(P, at, p, 1.3, 0.4, 0.8, { t0 = i * 0.03, grow = true, color = BARK:Lerp(LEAF, 0.4), color1 = LEAF, bend = V(0, 3, 0) })
				X.spikes(P, p, 3.4, "stone", { life = 0.7, n = 4, h = 3.4 })
			end
		end,
		fruit = function(_d, I)
			local P = look(I, BLOSSOM, rgb(255, 246, 214))
			local at = under(I, I.at)
			local n = if P.few then 5 else 12
			for i = 1, n do
				local a, r = i * 2.4, I.radius * math.sqrt((i - 0.5) / n) * 0.9
				local p = solid("ball", V(3.4, 3.4, 3.4), if i % 2 == 0 then rgb(255, 120, 96) else rgb(255, 196, 92), 0.6)
				local to = at + V(cos(a) * r, 1.5, sin(a) * r)
				run(0.5, function(t)
					local k = math.min(1, t / 0.26)
					p.CFrame = CF(to + V(0, 30 * (1 - k * k), 0))
					p.Transparency = if k >= 1 then 1 else 0
				end)
				X.core(P, to, 6, { t0 = 0.26 })
			end
			task.delay(0.24, function()
				boom(P, I, at, I.radius, 6, { black = true, ground = false })
				X.petals(P, at + V(0, 4, 0), I.radius * 0.8, 30 * P.q, { life = 1.8 })
				G.sound("holy.chime", at, 1, 0.8)
				G.sound("ab.boom.big", at, 0.7, 1.2)
			end)
		end,
	}

	-- ── CHOIR ──
	local HYMN, SILVER = rgb(226, 160, 236), rgb(255, 244, 255)
	E.choir = {
		verse = function(d, I)
			local P = look(I, HYMN, SILVER)
			local life = (d.time or 2.8) + 0.8
			local n = d.k or 4
			local h = { sung = {}, beat = 0 }
			kept[key(d, "verse")] = h
			-- (four great bells over you, one a beat: the one that is about to ring swings)
			local bells = {}
			for i = 1, n do
				bells[i] = thing(life, {
					{ "disc", V(6.6, 1, 6.6), CF(0, -5.6, 0), rgb(246, 214, 150), METAL }, { "rod", V(4.8, 5.4, 4.8), CF(0, -3, 0), rgb(218, 176, 110), METAL },
					{ "ball", V(4.8, 4.8, 4.8), CF(0, -0.6, 0), rgb(232, 194, 128), METAL }, { "ball", V(1.8, 1.8, 1.8), CF(0, -6.6, 0), rgb(150, 112, 74), METAL },
				})
			end
			local beat = (d.time or 2.8) / n
			run(life, function(t)
				local c = body(I)
				for i, put in bells do
					local a = rad(-54 + (i - 1) * 108 / math.max(1, n - 1))
					local near = math.clamp(1 - math.abs(t - i * beat) / beat, 0, 1)
					put(facing(c, I.dir) * CF(sin(a) * 15, 17 + cos(a) * 6, 5) * A(0, 0, rad(sin(t * 9) * 34 * near)), math.max(1 - ease(t / 0.25), ease((t - life + 0.4) / 0.35)))
				end
			end)
			X.ring(P, under(I, I.at), I.radius * 0.4)
			G.sound("holy.choir", I.at, 1, 1.1)
		end,
		sung = function(_d, I)
			local P = look(I, HYMN, SILVER)
			X.core(P, body(I) + V(0, 2, 0), 5)
			X.ring(P, under(I, body(I)), 6)
			G.sound("holy.ding", I.at, 0.8, 1.2)
		end,
		beat = function(d, I)
			local P = look(I, HYMN, SILVER)
			local at, k = under(I, I.at), d.k or 1
			local sung = (d.n or 0) > 0
			local last = k >= 4
			boom(P, I, at, I.radius, if last then 6 elseif sung then 5 else 4, { black = last, ground = last or sung })
			-- (a chord standing up out of the ring: the more were singing, the taller)
			local m = if P.few then 5 else 10
			for i = 1, m do
				local a = i / m * pi * 2 + k
				local p = at + V(cos(a) * I.radius * 0.86, 0, sin(a) * I.radius * 0.86)
				X.line(P, p, p + V(0, (if sung then 16 else 8) + k * 2, 0), 0.9, 0.1, 0.55, { grow = true, color = SILVER, color1 = HYMN })
			end
			if sung then
				X.dome(P, at, I.radius * 0.9, 0.6)
			end
			G.sound("holy.chime", at, 1, ({ 0.7, 0.84, 0.94, 1.05 })[k] or 1)
			G.sound("ab.boom.big", at, if last then 1 else 0.5, 1.25 - k * 0.1)
		end,
	}
	return E
end
