--[[
	WHAT EACH ATTACK OF A MONARCH LOOKS LIKE (the Monarch Invasion, client). The marks on the floor are the
	game's own (client/CombatWorld); this is what comes down on them, and each of the four has their own:

		Corrow     bells that fall out of the sky and ring twice; tolls that roll out as walls of gold
		Isaura     spears of glass falling, walls of glass standing up, blades of light that turn
		Marrowen   red grass that stands up in one breath, long red cuts, one side and then the other
		Saverne    an anchor on a chain, walls of water with one gap, the street boiling

	SOON[look]   something that has to be on its way before it lands (the server says so as it makes the mark)
	LAND[move]   the moment it lands; a move with no line of its own is drawn by its shape
	The blue circles that keep you safe from the great attacks are drawn here too.
	A NEW ONE: write its function in LAND (or SOON) under the name of the move in Hunter/Invasion/Lords.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rad = math.rad
local UPRIGHT = A(0, 0, math.pi / 2) -- (a drum lies on its side: this stands it up)

local Blows = {}

function Blows.new(env: any): any
	local kit, TEX = env.kit, env.kit.TEX
	local it: any = {}
	local live: { [any]: boolean } = {} -- the holds of what is on its way
	local heard: { [string]: number } = {}
	local domes: any = nil

	local function lord(): any
		local s = env.state()
		return s and s.lordRow or env.lords.LIST[1]
	end
	local function second(): boolean
		local s = env.state()
		return s ~= nil and s.name == "stage2"
	end
	-- (thirty of them in one breath are one sound)
	local function say(cue: string, at: Vector3, vol: number, pitch: number?)
		local t = os.clock()
		if t - (heard[cue] or -9) > 0.09 then
			heard[cue] = t
			kit.sound(nil, cue, at, vol, pitch)
		end
	end
	local function hold(at: any, name: string): any
		local h = kit.hold(at, name)
		live[h] = true
		return h
	end
	local function done(h: any)
		live[h] = nil
		h:Destroy()
	end
	-- something that goes on until its time is up: f(k 0..1, age), then it is taken away
	local function play(h: any, long: number, f: (number, number) -> (), name: string)
		kit.run(function(age)
			if not live[h] then
				return true
			end
			f(math.clamp(age / long, 0, 1), age)
			if age >= long then
				done(h)
				return true
			end
			return nil
		end, name)
	end
	-- until its moment, then `then_`
	local function until_(h: any, lands: number, lead: number, f: (number) -> (), then_: () -> (), name: string)
		kit.run(function()
			if not live[h] then
				return true
			end
			local left = lands - env.now()
			if left <= lead then
				f(1 - math.clamp(left / lead, 0, 1))
			end
			if left <= 0 then
				then_()
				return true
			end
			return nil
		end, name)
	end

	-- ── the pieces of a landing ──
	-- a wall of light running out over the street
	-- (clear: how much you see through it from the start, 0.25 when nobody says)
	local function wave(at: Vector3, r0: number, r1: number, color: Color3, tall: number, long: number, name: string?, clear: number?)
		local h = hold(at + V(0, 0.2, 0), name or "Wave")
		local wall = kit.ring(h, { color = color, wall = tall, n = if r1 > 60 then 14 else 9 })
		local foot = kit.ring(h, { color = WHITE:Lerp(color, 0.35), w = 1.2, n = if r1 > 60 then 14 else 9, bright = 3 })
		play(h, long, function(k)
			local e = 1 - (1 - k) ^ 2.2
			local r = r0 + (r1 - r0) * e
			local from = clear or 0.25
			wall.set(r, from + (1 - from) * k ^ 1.6, tall * (1 - 0.72 * k))
			foot.set(r, k ^ 2, nil, 0.6 + 2.2 * (1 - k))
		end, "wave")
	end
	-- light standing up out of a circle
	local function pillar(at: Vector3, r: number, tall: number, color: Color3, long: number)
		local h = hold(at, "Pillar")
		local soft = kit.beam(h, V(0, 0, 0), V(0, tall, 0), { color = color, tex = TEX.glow, alpha = { { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }, w = r * 2.2, bright = 2.2 })
		local core = kit.beam(h, V(0, 0, 0), V(0, tall * 0.8, 0), { color = WHITE:Lerp(color, 0.3), alpha = { { 0, 0.05 }, { 1, 1 } }, w = r * 0.5, bright = 3 })
		play(h, long, function(k)
			local thin = (1 - k) ^ 1.5
			soft.Width0, soft.Width1 = r * 2.2 * thin, r * 1.5 * thin
			core.Width0, core.Width1 = r * 0.5 * thin, r * 0.12 * thin
		end, "pillar")
	end
	local function dirt(at: Vector3, r: number, n: number)
		kit.fx("dust", at, math.clamp(r / 5, 0.8, 3.4), n)
		kit.fx("debris", at + V(0, 0.5, 0), math.ceil(n * 0.6), Color3.fromRGB(96, 98, 104), r, math.clamp(r / 9, 0.5, 1.4)) -- art: broken street
	end
	local function shake(at: Vector3, much: number, reach: number)
		kit.fx("shakeAt", at, much, reach)
	end
	-- splinters standing up out of the ground and going again: grass, glass, water frozen for a breath
	local function spikes(at: Vector3, r: number, n: number, o: any)
		local h = hold(at, "Spikes")
		local list = {}
		for i = 1, if kit.low() then math.ceil(n / 2) else n do
			local a = i * 2.399 + (o.turn or 0)
			local out = V(math.cos(a), 0, math.sin(a))
			local d = r * math.sqrt((i - 0.5) / n)
			local tall = o.tall * (0.65 + 0.6 * math.random())
			local lean = CFrame.lookAt(at + out * d, at + out * (d + 1)) * A(rad(-(o.lean or 14) * (0.5 + math.random())), math.random() * 0.6 - 0.3, 0)
			local p = kit.piece({ name = "Spike", corner = true, size = V(o.wide * 0.5, tall, o.wide), cf = lean, color = if i % 3 == 0 then o.color2 or o.color else o.color, material = o.material, alpha = o.alpha or 0, parent = h })
			list[i] = { part = p, cf = lean, tall = tall, wait = d / math.max(1, r) * 0.08 }
		end
		play(h, o.long or 0.95, function(_, age)
			for _, s in list do
				local t = age - s.wait
				local up = if t < 0 then 0 elseif t < 0.1 then (t / 0.1) else 1 - math.clamp((t - (o.stay or 0.5)) / 0.35, 0, 1)
				s.part.CFrame = s.cf * F(0, s.tall * (up - 0.55), 0)
				s.part.Transparency = if up <= 0 then 1 else o.alpha or 0
			end
		end, "spikes")
	end

	-- ════════════════════════════ ON ITS WAY ════════════════════════════
	local SOON: { [string]: (any, Vector3, any) -> () } = {}

	-- a bell as big as a van: it falls, tolls, stands there, tolls again wider, and is gone
	function SOON.bell(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 95, 0), "Bell")
		local gold, dark = L.color:Lerp(L.deep, 0.22), L.color:Lerp(L.deep, 0.62)
		local parts = {}
		-- (half as wide, tall, how high it stands; a round shoulder on top of them, and what it hung from)
		local rings: { any } = if kit.low() then { { 5.5, 1.1, 0.6, dark }, { 4.4, 4.6, 3.3, gold } } else { { 5.6, 1.1, 0.6, dark }, { 4.9, 2.4, 2.2, gold }, { 4.35, 0.6, 3.6, dark }, { 4.2, 2.6, 5, gold }, { 1.1, 1.8, 10.4, dark } }
		for i, s in rings do
			parts[i] = { part = kit.round({ name = "BellRing", size = V(s[2], s[1] * 2, s[1] * 2), cf = h.CFrame, color = s[4], material = Enum.Material.Metal, shine = 0.14, parent = h }), up = s[3] }
		end
		local r = if kit.low() then 4.4 else 4.2
		table.insert(parts, { part = kit.round({ name = "Shoulder", ball = true, size = Vector3.one * r * 2, cf = h.CFrame, color = gold, material = Enum.Material.Metal, shine = 0.14, parent = h }), up = if kit.low() then 5.6 else 6.1 })
		table.insert(parts, { part = kit.round({ name = "Clapper", ball = true, size = Vector3.one * 2.4, cf = h.CFrame, color = L.glow, material = Enum.Material.Neon, parent = h }), up = -0.4 })
		local tail = kit.beam(h, V(0, 8, 0), V(0, 44, 0), { color = L.color, tex = TEX.glow, alpha = { { 0, 0.3 }, { 1, 1 } }, w0 = 9, w1 = 3 })
		local function lay(cf: CFrame)
			for _, p in parts do
				p.part.CFrame = cf * F(0, p.up, 0) * (if p.part.Name == "BellRing" then UPRIGHT else CFrame.identity)
			end
			h.CFrame = cf
		end
		lay(F(at + V(0, 160, 0)))
		until_(h, row.lands, 0.55, function(k)
			lay(F(at + V(0, 95 * (1 - k * k), 0)) * A(0, 0, rad(10 * (1 - k))))
		end, function()
			tail.Enabled = false
			say("bell.hit", at, 1, 0.55)
			say("boss.metal", at, 0.7, 0.8)
			wave(at, 2, 13, L.color, 7, 0.45)
			dirt(at, 7, 5)
			shake(at, 0.34, 80)
			kit.run(function(age)
				if not live[h] then
					return true
				end
				-- (it rocks where it stands; 1.2 seconds later it tolls again)
				local swing = math.sin(age * 15) * 9 * math.exp(-age * 1.8) + (if age > 1.05 then math.sin((age - 1.05) * 22) * 7 * math.exp(-(age - 1.05) * 3) else 0)
				local sink = math.clamp((age - 1.5) / 0.4, 0, 1)
				lay(F(at - V(0, 0.8 + sink * 13, 0)) * A(rad(swing * 0.4), 0, rad(swing)))
				if age > 1.95 then
					done(h)
					return true
				end
				return nil
			end, "bell stands")
		end, "bell")
	end

	-- a spear of glass: a streak, a ring of it on the stones, splinters
	function SOON.shard(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 110, 0), "Shard")
		local tall = 17 + 7 * math.random()
		local turn = math.random() * 6
		local glass = L.glow:Lerp(L.color, 0.5)
		local parts = {}
		for i = 1, 2 do
			parts[i] = kit.piece({ name = "Glass", size = V(1, tall, 1.7), cf = h.CFrame, color = if i == 1 then glass else L.color, material = Enum.Material.Glass, alpha = 0.08, parent = h })
		end
		kit.beam(h, V(0, 0, 0), V(0, 34, 0), { color = L.glow, alpha = { { 0, 0.2 }, { 1, 1 } }, w0 = 1.6, w1 = 0, bright = 3 })
		local function lay(y: number, lean: number)
			local cf = F(at + V(0, y, 0)) * A(0, turn, 0) * A(rad(lean), 0, 0)
			h.CFrame = cf
			-- (a wedge points up; upside down, two of them back to back are a blade that points down)
			parts[1].CFrame = cf * F(0, tall / 2, 0.85) * A(math.pi, 0, 0)
			parts[2].CFrame = cf * F(0, tall / 2, -0.85) * A(math.pi, math.pi, 0)
		end
		lay(180, 0)
		until_(h, row.lands, 0.34, function(k)
			lay(110 * (1 - k), 5)
		end, function()
			lay(-3, 5)
			say("frost.cracks", at, 0.55, 1.1 + 0.3 * math.random())
			kit.fx("shockRing", at + V(0, 0.3, 0), L.glow, row.radius + 1.5, { dur = 0.3, width = 0.5 })
			kit.fx("shards", at + V(0, 1.2, 0), 4, L.glow, 4)
			shake(at, 0.1, 34)
			kit.later(0.75, function()
				if live[h] then
					kit.fx("shards", at + V(0, 5, 0), 5, L.color, 5)
					say("frost.shatter", at, 0.35, 1.3)
					done(h)
				end
			end)
		end, "shard")
	end

	-- a red seed: it swells under the stones, then the grass is up, all of it at once
	function SOON.seed(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 0.4, 0), "Seed")
		local glow = kit.beam(h, V(-1, 0, 0), V(1, 0, 0), { color = L.color, tex = TEX.glow, face = false, w = 1, alpha = 0.2, bright = 2.6 })
		until_(h, row.lands, 0.9, function(k)
			local r = 2 + (row.radius * 0.8) * k + math.sin(k * 40) * 0.4
			glow.Attachment0.Position, glow.Attachment1.Position = V(-r, 0, 0), V(r, 0, 0)
			glow.Width0, glow.Width1 = r * 2, r * 2
		end, function()
			done(h)
			say("plant.snap", at, 0.8, 0.8)
			say("fire.burst", at, 0.4, 0.9)
			spikes(at, row.radius * 0.86, 11, { tall = 13, wide = 1.7, color = L.color:Lerp(L.deep, 0.25), color2 = L.glow, lean = 20, stay = 0.45, long = 0.95 })
			wave(at, 2, row.radius, L.color, 5, 0.34)
			shake(at, 0.2, 60)
		end, "seed")
	end

	-- the anchor: down out of the sky on its chain; then the chain pulls it home
	local anchors: { any } = {}
	function SOON.anchor(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 120, 0), "Anchor")
		local bronze, dark = Color3.fromRGB(150, 118, 74), Color3.fromRGB(58, 66, 66) -- art: old bronze, wet iron
		local parts = {
			{ kit.round({ name = "Shank", size = V(19, 2.2, 2.2), cf = h.CFrame, color = dark, material = Enum.Material.Metal, parent = h }), F(0, 9.5, 0) * UPRIGHT },
			{ kit.round({ name = "Stock", size = V(11, 1.5, 1.5), cf = h.CFrame, color = bronze, material = Enum.Material.Metal, parent = h }), F(0, 16.5, 0) },
			{ kit.round({ name = "Crown", ball = true, size = Vector3.one * 4, cf = h.CFrame, color = bronze, material = Enum.Material.Metal, parent = h }), F(0, 0.6, 0) },
			{ kit.piece({ name = "Fluke", size = V(2.4, 6, 9), cf = h.CFrame, color = dark, material = Enum.Material.Metal, parent = h }), F(4.6, 2.6, 0) * A(0, rad(90), 0) },
			{ kit.piece({ name = "Fluke", size = V(2.4, 6, 9), cf = h.CFrame, color = dark, material = Enum.Material.Metal, parent = h }), F(-4.6, 2.6, 0) * A(0, rad(-90), 0) },
		}
		local rope = kit.beam(h, V(0, 18, 0), V(0, 80, 0), { color = dark:Lerp(L.color, 0.3), glow = 0.1, w = 1.6, alpha = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, bright = 1 })
		local way = env.v3(row.at)
		local function lay(cf: CFrame)
			h.CFrame = cf
			for _, p in parts do
				p[1].CFrame = cf * p[2]
			end
		end
		lay(F(at + V(0, 190, 0)))
		until_(h, row.lands, 0.5, function(k)
			lay(F(at + V(0, 120 * (1 - k * k), 0)) * A(0, 0, rad(14 * k)))
		end, function()
			lay(F(at - V(0, 1.5, 0)) * A(0, 0, rad(16)))
			say("boss.metal", at, 1, 0.7)
			say("water.boom", at, 0.8, 0.8)
			wave(at, 3, row.radius + 4, L.color, 9, 0.5)
			dirt(at, 12, 9)
			shake(at, 0.6, 120)
			local a: any = { h = h, at = at, lay = lay, rope = rope }
			table.insert(anchors, a)
			-- (nobody pulled it: it goes by itself)
			kit.later(2.4, function()
				if live[h] and not a.home then
					done(h)
				end
			end)
		end, "anchor")
		_ = way
	end
	function SOON.chain(row: any, at: Vector3, L: any)
		-- at: his feet; along dir to the anchor. It draws tight, then everything on it comes home
		local h = hold(at + V(0, 3, 0), "Chain")
		local dir = env.v3(row.dir)
		local far = dir * row.length
		local links = kit.beam(h, Vector3.zero, far, { color = Color3.fromRGB(70, 84, 84), glow = 0.1, w = 2, bright = 1 }) -- art: wet iron
		local lit = kit.beam(h, Vector3.zero, far, { color = L.color, tex = TEX.glow, w = 6, alpha = 0.5, z = -1 })
		links.CurveSize0 = 0
		until_(h, row.lands, 0.9, function(k)
			lit.Width0, lit.Width1 = 4 + 7 * k, 4 + 7 * k
			links.Attachment1.Position = far + V(0, math.sin(k * 50) * 0.5 * k, 0)
		end, function()
			local a = table.remove(anchors, 1)
			say("chain.rattle", at, 1, 0.8)
			say("heavy.whoosh", at, 1, 0.7)
			shake(at + far * 0.5, 0.45, 100)
			for i = 1, 5 do
				kit.fx("dust", at + far * (i / 5), 2, 3)
			end
			if a then
				a.home = true
			end
			play(h, 0.4, function(k)
				local to = far * (1 - k)
				links.Attachment1.Position, lit.Attachment1.Position = to, to
				if a and live[a.h] then
					a.lay(CFrame.lookAt(at + to + V(0, 3, 0), at + to + V(0, 3, 0) + dir) * A(rad(-80), 0, 0))
				end
			end, "chain home")
			kit.later(0.42, function()
				if a and live[a.h] then
					done(a.h)
				end
			end)
		end, "chain")
	end

	-- one row of the wave: it stands up, breaks, and is gone as the next one stands
	-- a wave: it swells out of the street along its line, breaks and runs flat
	function SOON.wave(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 0.2, 0), "Tide")
		local dir = env.v3(row.dir)
		local to = dir * row.length
		local side = V(-dir.Z, 0, dir.X)
		-- one long back of water: two slopes in the middle, and at each end two corners that run out to a point
		local water = {}
		local UP = Vector3.yAxis
		local mid, long, last = at + to / 2, row.length * 0.64, row.length * 0.18
		local front, behind = L.color:Lerp(L.deep, 0.12), L.color:Lerp(L.deep, 0.45)
		local function body(corner: boolean, size: Vector3, cf: CFrame, color: Color3, off: number)
			local p = kit.piece({ name = "Water", corner = corner, size = V(size.X, 1, size.Z), cf = cf, color = color, material = Enum.Material.Glass, alpha = 1, parent = h })
			table.insert(water, { part = p, cf = cf, x = size.X, z = size.Z, tall = size.Y, off = off, clear = 0.22 })
		end
		for way = -1, 1, 2 do
			local out = side * way
			local deep = if way == 1 then 8 else 4.5
			local color = if way == 1 then front else behind
			body(false, V(long, 9, deep), CFrame.lookAt(mid, mid + out) + out * (deep / 2), color, 0)
			for _, along2 in { dir, -dir } do
				local foot = mid + along2 * (long / 2 + last / 2) + out * (deep / 2)
				-- (a corner is full at its +X, -Z: turned so that it falls outward and to the end)
				if (-along2):Cross(UP):Dot(out) > 0 then
					body(true, V(last, 9, deep), CFrame.fromMatrix(foot, -along2, UP, out), color, 0)
				else
					body(true, V(deep, 9, last), CFrame.fromMatrix(foot, -out, UP, along2), color, 0)
				end
			end
		end
		-- and what flies off its top
		local n = if kit.low() then 3 else 8
		for i = 1, n do
			local p = mid + dir * (long * ((i - 0.5) / n - 0.5)) + side * 0.6
			local cf = CFrame.lookAt(p, p + side) * A(0, rad(math.random(-30, 30)), 0) * F(0, 5.4, 0) * A(rad(-34 - 16 * math.random()), 0, 0)
			local color = L.glow:Lerp(L.color, 0.25 * math.random())
			local part = kit.piece({ name = "Spray", corner = true, size = V(1.6 + 1.4 * math.random(), 1, 1), cf = cf, color = color, material = Enum.Material.Glass, alpha = 1, parent = h })
			table.insert(water, { part = part, cf = cf, x = part.Size.X, z = 1.1, tall = 4.5 + 3.5 * math.random(), off = 0.25 + i % 3 * 0.05, clear = 0.15 })
		end
		local foam = kit.beam(h, V(0, 0.3, 0), to + V(0, 0.3, 0), { color = L.glow, tex = TEX.glow, w = 5, alpha = 0.55, bright = 1.4 })
		local spray = if kit.low() then nil else kit.emit(h, { tex = TEX.smoke, color = L.glow, size = { { 0, 2 }, { 1, 6 } }, alpha = { { 0, 0.5 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 8, 20 }, spread = 40, glow = 0.4 })
		local function stand(high: (any) -> number, gone: number)
			for _, w in water do
				local tall = math.max(0.1, w.tall * high(w))
				w.part.Size = V(w.x, tall, w.z)
				w.part.CFrame = w.cf * F(0, tall / 2 - 0.2, 0)
				w.part.Transparency = if tall < 0.2 then 1 else w.clear + (1 - w.clear) * gone
			end
		end
		until_(h, row.lands, 0.42, function(k)
			stand(function(w)
				return math.clamp(k * 1.3 - w.off, 0, 1) ^ 2
			end, 0)
			foam.Width0, foam.Width1 = 3 + 6 * k, 3 + 6 * k
		end, function()
			say("water.burst", at + to * 0.5, 0.8, 0.8)
			shake(at + to * 0.5, 0.16, 46)
			if spray then
				kit.burst(spray, 8)
			end
			play(h, 0.5, function(k)
				stand(function(w)
					return math.clamp(1.15 - k * 1.15 - w.off * k, 0, 1) ^ 1.4
				end, 0.6 * k)
				foam.Width0, foam.Width1 = 9 + 14 * k, 9 + 14 * k
				foam.Transparency = NumberSequence.new(0.45 + 0.55 * k)
			end, "tide breaks")
		end, "tide")
	end

	-- the street boils, then it is in the air
	function SOON.geyser(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 0.3, 0), "Geyser")
		local foam = kit.emit(h, { tex = TEX.glow, color = L.glow, color1 = L.color, size = { { 0, 0.9 }, { 1, 0 } }, alpha = { { 0, 0.2 }, { 1, 1 } }, life = { 0.25, 0.5 }, speed = { 3, 9 }, spread = 60, rate = 24 })
		until_(h, row.lands, 0.5, function() end, function()
			foam.Enabled = false
			say("water.splash", at, 0.7, 0.8)
			local col = kit.beam(h, V(0, 0, 0), V(0, 32, 0), { color = L.color:Lerp(L.deep, 0.1), glow = 0.5, tex = TEX.glow, alpha = { { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }, w0 = row.radius * 1.9, w1 = row.radius * 1.4, bright = 1.8 })
			local core = kit.beam(h, V(0, 0, 0), V(0, 26, 0), { color = L.glow, alpha = { { 0, 0.1 }, { 1, 1 } }, w0 = row.radius * 0.7, w1 = 1, bright = 2.2 })
			kit.emit(h, { tex = TEX.smoke, color = L.glow, size = { { 0, 2 }, { 1, 7 } }, alpha = { { 0, 0.45 }, { 1, 1 } }, life = { 0.5, 0.9 }, speed = { 14, 30 }, spread = 24, accel = V(0, -40, 0), glow = 0.4, burst = 8 })
			kit.fx("shockRing", at + V(0, 0.3, 0), L.glow, row.radius + 2, { dur = 0.35, width = 0.6 })
			shake(at, 0.16, 44)
			play(h, 0.5, function(k)
				local up = if k < 0.25 then k / 0.25 else 1 - ((k - 0.25) / 0.75) ^ 2
				col.Attachment1.Position, core.Attachment1.Position = V(0, 1 + 32 * up, 0), V(0, 1 + 26 * up, 0)
				local w = 1 - k * 0.7
				col.Width0, col.Width1, core.Width0 = row.radius * 1.9 * w, row.radius * 1.4 * w, row.radius * 0.7 * w
			end, "geyser")
		end, "geyser")
	end

	-- the greatest of each: everything is drawn toward it, then it is let go
	function SOON.all(row: any, at: Vector3, L: any)
		local h = hold(at + V(0, 24, 0), "Gathering")
		local ring = kit.ring(h, { color = L.color, w = 3, n = 12, up = -22 })
		local inner = kit.ring(h, { color = L.glow, w = 1.4, n = 12, up = -22 })
		local heart = kit.beam(h, V(0, -24, 0), V(0, 60, 0), { color = L.glow, tex = TEX.glow, w0 = 4, w1 = 14, alpha = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } }, bright = 2.6 })
		local dust = kit.emit(h, { tex = TEX.star, color = L.glow, color1 = L.color, size = { { 0, 0 }, { 0.3, 2.6 }, { 1, 0 } }, life = { 0.8, 1.4 }, speed = { -60, -30 }, spread = 180, rate = 60, bright = 2 })
		local long = math.max(1, row.lands - env.now())
		say("ab.charge.big", at, 1, 0.6)
		until_(h, row.lands, long, function(k)
			ring.set(128 * (1 - k) + 6, 0.4 - 0.3 * k)
			inner.set(128 * (1 - (k * 1.6) % 1) + 4, 0.3 + 0.5 * k)
			heart.Width0, heart.Width1 = 4 + 16 * k, 14 + 34 * k
			dust.Rate = 40 + 90 * k
			if math.random() < 0.02 + 0.1 * k then
				kit.fx("shakeAt", at, 0.08 + 0.14 * k, 260)
			end
		end, function()
			done(h)
			it.everything(at, L)
		end, "gathering")
	end
	function it.everything(at: Vector3, L: any)
		say("boss.boom", at, 1, 0.7)
		say("ab.boom.big", at, 1, 0.8)
		-- (it goes through everybody: it must be huge, and you must still see where you stand)
		wave(at, 8, 134, L.color, 34, 0.9, nil, 0.62)
		wave(at, 4, 120, L.glow, 10, 1.25, nil, 0.4)
		pillar(at, 13, 190, L.glow, 0.9)
		kit.fx("impactFrame", "white")
		kit.fx("screenFlash", L.color, 0.3, 0.3)
		shake(at, 1.1, 420)
		kit.fx("punch", -7)
		for i = 1, if kit.low() then 5 else 11 do
			local a = i * 2.399
			local p = at + V(math.cos(a), 0, math.sin(a)) * (22 + i * 9)
			kit.later(0.03 * i, function()
				if L.id == "isaura" then
					spikes(p, 6, 5, { tall = 16, wide = 2.4, color = L.color, color2 = L.glow, material = Enum.Material.Glass, alpha = 0.12, lean = 18, stay = 0.7, long = 1.2 })
				elseif L.id == "marrowen" then
					spikes(p, 8, 7, { tall = 15, wide = 1.8, color = L.color:Lerp(L.deep, 0.3), color2 = L.glow, lean = 24, stay = 0.7, long = 1.2 })
				else
					pillar(p, 5, 60, L.color, 0.7)
				end
				dirt(p, 8, 4)
			end)
		end
		it.saved()
	end

	-- ════════════════════════════ THE MOMENT IT LANDS ════════════════════════════
	-- d = { shape, at, dir, radius, inner, length, width, angle, look, move, stage }
	local LAND: { [string]: (any, Vector3, any) -> () } = {}

	-- a great swing: a crescent of light as wide as the street, three of them, one inside the other
	local function swing(at: Vector3, d: any, L: any, color: Color3, high: number)
		local dir = env.v3(d.dir)
		local h = hold(CFrame.lookAt(at + V(0, high, 0), at + V(0, high, 0) + dir), "Swing")
		local angle = math.min(178, d.angle)
		local arcs = {}
		for i, s in if kit.low() then { { 0.9, 9 } } else { { 0.95, 5 }, { 0.8, 11 }, { 0.58, 8 } } do
			arcs[i] = { arc = kit.arc(h, { color = if i == 1 then L.glow else color, angle = angle, w = s[2], bright = if i == 1 then 3.4 else 2 }), r = s[1], w = s[2] }
		end
		play(h, 0.42, function(k)
			for i, a in arcs do
				local late = math.clamp((k - (i - 1) * 0.08) / 0.92, 0, 1)
				a.arc.set(d.radius * a.r * (0.72 + 0.3 * late), 0.1 + 0.9 * late ^ 1.6, nil, a.w * (1 - 0.7 * late))
			end
		end, "swing")
		say("weapon.heavy.swing", at, 1, 0.6)
		say("wind.big", at, 0.7, 0.8)
		local n = if kit.low() then 3 else 7
		for i = 1, n do
			local a = rad((i / (n + 1) - 0.5) * angle)
			local out = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
			dirt(at + out * d.radius * (0.55 + 0.4 * math.random()), 5, 3)
		end
		shake(at, 0.5, 130)
	end
	function LAND.swing(d: any, at: Vector3, L: any)
		swing(at, d, L, L.color, 7)
		say("cine.gong", at, 0.7, 0.8)
	end
	function LAND.halves(d: any, at: Vector3, L: any)
		swing(at, d, L, L.color, 4)
		if not kit.low() then
			local dir = env.v3(d.dir)
			for i = 1, 4 do
				local out = CFrame.Angles(0, rad((i - 2.5) * 40), 0):VectorToWorldSpace(dir)
				spikes(at + out * d.radius * 0.6, 8, 5, { tall = 6, wide = 1.4, color = L.color:Lerp(L.deep, 0.3), color2 = L.glow, lean = 40, stay = 0.2, long = 0.6 })
			end
		end
	end

	-- a toll: a wall of sound you can see
	function LAND.toll(d: any, at: Vector3, L: any)
		wave(at, math.max(3, (d.inner or 2) - 3), d.radius, L.color, 12, 0.5)
		say("bell.hit", at, 1, 0.5)
		say("cine.gong", at, 0.9, 0.9)
		kit.fx("shockRing", at + V(0, 0.5, 0), L.glow, d.radius, { r0 = math.max(2, d.inner or 2), dur = 0.4, width = 1.4 })
		shake(at, 0.5, 140)
	end
	function LAND.pulse(d: any, at: Vector3, L: any)
		wave(at, d.inner, d.radius, L.color, 20, 0.7, nil, 0.4)
		wave(at, d.inner, d.radius * 0.8, L.glow, 9, 0.9)
		say("cine.gong", at, 1, 0.6)
		say("boss.boom", at, 0.8, 0.9)
		kit.fx("impactFrame", "white")
		shake(at, 0.8, 200)
	end
	function LAND.reap(d: any, at: Vector3, L: any)
		-- the scythe goes all the way round
		local h = hold(at + V(0, 5, 0), "Reap")
		local blade = kit.arc(h, { color = L.glow, angle = 150, w = 9, bright = 3.2 })
		local tail = kit.arc(h, { color = L.color, angle = 170, w = 26, bright = 1.8 })
		play(h, 0.55, function(k)
			h.CFrame = F(at + V(0, 5, 0)) * A(0, -k * math.pi * 2.1, 0)
			blade.set(d.radius * 0.86, 0.05 + 0.9 * k ^ 3)
			tail.set(d.radius * 0.7, 0.45 + 0.55 * k ^ 2)
		end, "reap")
		wave(at, d.inner, d.radius, L.color, 9, 0.6)
		say("weapon.heavy.swing", at, 1, 0.5)
		say("wind.big", at, 1, 0.7)
		shake(at, 0.75, 200)
		for i = 1, if kit.low() then 4 else 10 do
			local a = i * 0.63
			spikes(at + V(math.cos(a), 0, math.sin(a)) * (d.radius * (0.45 + 0.4 * (i % 2))), 7, 4, { tall = 7, wide = 1.5, color = L.color:Lerp(L.deep, 0.3), color2 = L.glow, lean = 46, stay = 0.15, long = 0.6 })
		end
	end
	function LAND.whirl(d: any, at: Vector3, L: any)
		wave(at, if d.inner then d.inner else 4, d.radius, L.color, if d.inner then 14 else 24, 0.6)
		if not d.inner then
			pillar(at, 13, 70, L.color, 0.7)
		end
		say("water.boom", at, 1, 0.8)
		shake(at, 0.6, 160)
	end

	-- along a line
	local function along(d: any, at: Vector3, color: Color3, L: any, o: any)
		local dir = env.v3(d.dir)
		local h = hold(at + V(0, o.up or 0.4, 0), "Line")
		local to = dir * d.length
		local soft = kit.beam(h, Vector3.zero, to, { color = color, tex = o.tex, w = d.width * 1.5, alpha = o.soft or 0.35, bright = 2 })
		local core = kit.beam(h, Vector3.zero, to, { color = L.glow, w = d.width * (o.thin or 0.4), alpha = { { 0, 0.6 }, { 0.2, 0 }, { 1, 0.1 } }, bright = 3.6 })
		local wall = if o.wall then kit.curtain(h, V(0, -(o.up or 0.4), 0), to - V(0, o.up or 0.4, 0), { color = color, glow = o.glow, bright = 1.6 }) else nil
		local long = o.long or 0.4
		play(h, long, function(k)
			local thin = (1 - k) ^ 1.6
			soft.Width0, soft.Width1 = d.width * 1.5 * thin, d.width * 1.5 * thin
			core.Width0, core.Width1 = d.width * (o.thin or 0.4) * thin, d.width * (o.thin or 0.4) * thin
			if wall then
				wall.set(o.wall * (if k < 0.2 then k / 0.2 else 1), 0.1 + 0.9 * math.max(0, (k - 0.35) / 0.65))
			end
		end, "line")
		return dir
	end
	function LAND.lance(d: any, at: Vector3, L: any)
		local dir = along(d, at, L.color, L, { up = 4, long = 0.45 })
		say("thrust.hit", at + dir * 20, 1, 0.6)
		say("frost.shatter", at + dir * 40, 0.8, 0.8)
		for i = 1, if kit.low() then 4 else 9 do
			local p = at + dir * (d.length * i / 9.5)
			kit.later(i * 0.016, function()
				spikes(p, d.width * 0.45, 3, { tall = 9 + i, wide = 2.2, color = L.color, color2 = L.glow, material = Enum.Material.Glass, alpha = 0.1, lean = 22, stay = 0.5, long = 0.95, turn = i })
			end)
		end
		shake(at + dir * 30, 0.4, 110)
	end
	-- a hedge of broken glass stands up along the line, and sinks again. Ten of them stand at once, so none is
	-- bright or tall: you have to see the squares between them, and the Monarch behind them
	function LAND.panes(d: any, at: Vector3, L: any)
		local dir = along(d, at, L.color, L, { long = 0.4, soft = 0.72, thin = 0.16 })
		local h = hold(at, "Panes")
		local n = math.clamp(math.ceil(d.length / 9), 4, if kit.low() then 5 else 11)
		local side = V(-dir.Z, 0, dir.X)
		local list = {}
		for i = 1, n do
			local tall = 5 + 5 * math.random() + (if i % 3 == 0 then 4 else 0)
			local p = at + dir * (d.length * (i - 0.5) / n) + side * (math.random() * 2 - 1)
			-- (a splinter: flat, broad at the foot, a point at the top; every other one the other way round)
			local cf = CFrame.lookAt(p, p + dir * (if i % 2 == 0 then 1 else -1)) * A(rad(-6 - 14 * math.random()), rad(math.random(-14, 14)), rad(math.random(-10, 10)))
			local part = kit.piece({ name = "Pane", corner = true, size = V(0.7, tall, 2.6 + 2 * math.random()), cf = cf, color = if i % 3 == 0 then L.glow else L.color:Lerp(L.deep, 0.25 * (i % 2)), material = Enum.Material.Glass, alpha = 0.3, parent = h })
			list[i] = { part = part, cf = cf, tall = tall, wait = i * 0.014 }
		end
		play(h, 0.95, function(_, age)
			for _, s in list do
				local t = age - s.wait
				local up = if t < 0 then 0 elseif t < 0.09 then t / 0.09 else 1 - math.clamp((t - 0.42) / 0.3, 0, 1) ^ 2
				s.part.CFrame = s.cf * F(0, s.tall * (up - 0.52), 0)
				s.part.Transparency = if up <= 0 then 1 else 0.3
			end
		end, "panes")
		say("frost.shatter", at + dir * d.length / 2, 0.9, 0.7)
		say("glassbreak.wav", at + dir * d.length / 2, 0.5, 0.7)
		shake(at + dir * d.length / 2, 0.22, 90)
		if not kit.low() then
			for i = 1, 2 do
				kit.fx("shards", at + dir * (d.length * (i / 3)) + V(0, 6, 0), 4, L.glow, 6)
			end
		end
	end
	function LAND.wheel(d: any, at: Vector3, L: any)
		local dir = along(d, at, L.color, L, { up = 3, long = 0.32, soft = 0.45 })
		say("blade.swish", at + dir * 20, 0.8, 0.6)
		shake(at + dir * 24, 0.14, 70)
	end
	function LAND.rows(d: any, at: Vector3, L: any)
		local dir = along(d, at, L.color, L, { up = 2, long = 0.4, soft = 0.5 })
		say("weapon.heavy.swing", at + dir * d.length / 2, 0.9, 0.8)
		say("plant.snap", at + dir * d.length / 2, 0.6, 0.9)
		for i = 1, if kit.low() then 3 else 6 do
			spikes(at + dir * (d.length * i / 6.5), d.width * 0.4, 4, { tall = 9, wide = 1.6, color = L.color:Lerp(L.deep, 0.3), color2 = L.glow, lean = 26, stay = 0.3, long = 0.7, turn = i })
		end
		shake(at + dir * d.length / 2, 0.3, 110)
	end

	-- a move nobody wrote a picture for: by its shape
	local SHAPE: { [string]: (any, Vector3, any) -> () } = {}
	function SHAPE.circle(d: any, at: Vector3, L: any)
		wave(at, 2, d.radius, L.color, 8, 0.4)
		pillar(at, d.radius * 0.5, 30, L.color, 0.5)
		dirt(at, d.radius, 5)
		shake(at, 0.3, 90)
	end
	function SHAPE.ring(d: any, at: Vector3, L: any)
		wave(at, d.inner or 2, d.radius, L.color, 10, 0.5)
		shake(at, 0.4, 130)
	end
	function SHAPE.line(d: any, at: Vector3, L: any)
		along(d, at, L.color, L, { long = 0.4 })
		shake(at, 0.3, 100)
	end
	function SHAPE.cone(d: any, at: Vector3, L: any)
		swing(at, d, L, L.color, 5)
	end

	function it.on_land(_self: any, d: any)
		if d.look and d.look ~= "ring" then
			return -- (it was on its way already, and landed by the same clock)
		end
		local at = env.v3(d.at)
		if kit.far(at) > 460 then
			return
		end
		local L = lord()
		if d.look == "ring" then
			wave(at, 6, d.radius + 2, L.color, 11, 0.5)
			kit.fx("shockRing", at + V(0, 0.4, 0), L.glow, d.radius + 2, { dur = 0.4, width = 1 })
			say("bell.hit", at, 0.9, 0.62)
			shake(at, 0.24, 80)
			return
		end
		local f = LAND[d.move] or SHAPE[d.shape]
		if f then
			f(d, at, L)
		end
	end
	function it.on_soon(_self: any, list: any)
		local L = lord()
		for _, row in list do
			local f = SOON[row.look]
			local at = env.v3(row.at)
			if f and kit.far(at) < 460 then
				f(row, at, L)
			end
		end
	end

	-- ════════════════════════════ THE BLUE CIRCLES ════════════════════════════
	-- the game's own blue, whoever is attacking: a dome of light you can see over the heads of a crowd
	local BLUE, PALE = Color3.fromRGB(86, 158, 255), Color3.fromRGB(206, 230, 255) -- art: safe is always this blue
	function it.on_safe(_self: any, s: any)
		it.saved()
		domes = { list = {}, untilT = env.now() + s.seconds }
		for i, p in s.at do
			local at = env.v3(p)
			local h = hold(at + V(0, 0.3, 0), "Safe")
			local d: any = { h = h, at = at, r = s.radius }
			d.wall = kit.ring(h, { color = BLUE, wall = 12, n = 10, bright = 2 })
			d.edge = kit.ring(h, { color = PALE, w = 1.6, n = 10, bright = 3.2 })
			d.floor = kit.beam(h, V(-s.radius, 0.1, 0), V(s.radius, 0.1, 0), { color = BLUE, tex = TEX.glow, face = false, w = s.radius * 2.2, alpha = 0.35, bright = 1.8 })
			d.mast = kit.beam(h, V(0, 0, 0), V(0, 130, 0), { color = PALE, alpha = { { 0, 0.35 }, { 1, 1 } }, w0 = 2.6, w1 = 1, bright = 3 })
			d.haze = kit.beam(h, V(0, 0, 0), V(0, 90, 0), { color = BLUE, tex = TEX.glow, alpha = { { 0, 0.55 }, { 1, 1 } }, w0 = s.radius * 1.5, w1 = s.radius, bright = 1.5 })
			kit.emit(h, { tex = TEX.glow, color = PALE, color1 = BLUE, size = { { 0, 0.7 }, { 1, 0 } }, alpha = { { 0, 0.3 }, { 1, 1 } }, life = { 1, 1.8 }, speed = { 6, 12 }, spread = 60, rate = 12, bright = 2 })
			kit.sound(nil, "ab.ward.loop", at, 0.4, 1 + i * 0.02)
			table.insert(domes.list, d)
		end
		local mine = domes
		kit.run(function(age)
			if domes ~= mine then
				return true
			end
			local left = mine.untilT - env.now()
			local k = math.clamp(age / 0.35, 0, 1)
			-- (it beats faster as the time runs out)
			local beat = 0.5 + 0.5 * math.sin(age * (6 + 12 * math.clamp(1 - left / 3, 0, 1)))
			for _, d in mine.list do
				d.wall.set(d.r * (1.25 - 0.25 * k), 0.12 + 0.2 * beat, 7 + 6 * k)
				d.edge.set(d.r * (1.25 - 0.25 * k), 0.05, nil, 1.2 + 1 * beat)
			end
			if left < -1.2 then
				it.saved()
				return true
			end
			return nil
		end, "safe")
	end
	-- it broke on them: they ring once and are gone
	function it.saved()
		local old = domes
		domes = nil
		for _, d in old and old.list or {} do
			if live[d.h] then
				kit.fx("shockRing", d.at + V(0, 0.5, 0), PALE, d.r + 6, { r0 = d.r, dur = 0.45, width = 1.2 })
				kit.sound(nil, "ab.shield", d.at, 0.7, 1)
				local h = d.h
				kit.run(function(age)
					if not live[h] then
						return true
					end
					local k = math.clamp(age / 0.5, 0, 1)
					d.wall.set(d.r + 4 * k, 0.2 + 0.8 * k, 13 + 12 * k)
					d.edge.set(d.r + 5 * k, k)
					d.mast.Transparency, d.haze.Transparency = NumberSequence.new(0.35 + 0.65 * k, 1), NumberSequence.new(0.55 + 0.45 * k, 1)
					if k >= 1 then
						done(h)
						return true
					end
					return nil
				end, "safe goes")
			end
		end
	end

	-- the scene begins, or it is over: whatever was on its way isn't any more
	function it.off(_self: any)
		domes = nil
		table.clear(anchors)
		for h in live do
			live[h] = nil
			h:Destroy()
		end
	end
	function it.state(_self: any, d: any)
		if d.name == "scene" or d.name == "ending" then
			it:off()
		end
	end
	function it.clear(_self: any)
		it:off()
	end
	_ = second
	_ = BLACK
	return it
end

return Blows
