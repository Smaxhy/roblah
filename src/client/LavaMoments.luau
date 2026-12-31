--[[
	KETTLEHORN'S BIG MOMENTS, AS YOU SEE THEM (BitLeveling, client; the server decides what they do and when).
	client/LavaWorld passes them on, steps this with every frame, and has it all taken away with the island.

		Moments.show(g, d)   d.drum = { ask = { 3, 1, 4, 2 }, at, beat, seconds }   the four copper drums light up in that order
		                              { hit = k, at, right }  { over = right }      (server/HunterLive/IslandDrum)
		                     d.roll = { from, to, warn, speed, n }                  a rock down the way of the eruption, by the server's
		                              { over = true, at }                           own sum (server/HunterLive/IslandBlow)
		                     d.crack = { x, y, z }                                  the rock under a tumbler goes to pieces
		                     d.help = { id, ... }                                   somebody helps against Old Bellows (IslandLast)
		Moments.step(g, eye, t, time)   what hangs on the island's own words: HotSlabs, KettleCold, the four drums
		Moments.clear(g)
	g is LavaWorld's: { root, folder, origin, rules, lay, low, kit, place, hiss, burst }. Fire, steam and light are soft
	pictures (JejuFilm.puff, .band); every rock is one of the island's own shapes. Nothing of it can be touched.
]]
local Moments = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos = math.sin, math.cos
local UP = V(0, 1, 0)
local FLOOR = 250 -- (the crater's, from the sea)
local HALL = V(0, FLOOR, -170)
local GOLD, HOT, EMBER = rgb(255, 214, 128), rgb(255, 146, 54), rgb(255, 92, 36) -- art: struck copper, fresh lava, lava
local FROST, SEA, STEAM = rgb(186, 214, 228), rgb(150, 214, 224), rgb(226, 232, 234) -- art: frost on rock, the sea in the air, steam
local WRONG = rgb(214, 60, 44) -- art: a drum that is the wrong one

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function shake(at: Vector3, k: number, r: number)
	pcall(function()
		client("CombatFx").shakeAt(at, k, r)
	end)
end
local function point(q: any): Vector3?
	return if type(q) == "table" and tonumber(q[1]) and tonumber(q[2]) and tonumber(q[3]) then V(q[1], q[2], q[3]) else nil
end
local function middle(m: any): Vector3?
	local root = typeof(m) == "Instance" and m.Parent and m.PrimaryPart
	return root and root.CFrame.Position or nil
end
local function hash(i: number, k: number): number
	local x = sin(i * 127.1 + k * 311.7) * 43758.5453
	return x - math.floor(x)
end
local function pieces(o: any, f: (any, any) -> ())
	pcall(function()
		local P = client("FxPieces")
		f(P, P.look(o))
	end)
end
-- what runs for a while, and the pieces that are its own (they go when it does). seconds: 0 = until it says so
local function run(g: any, seconds: number, make: (any, any) -> (number) -> boolean?): any
	local Film = client("JejuFilm")
	if not Film then
		return nil
	end
	local before = #g.folder:GetChildren()
	local f = make(g.kit(), Film)
	local own, all = {}, g.folder:GetChildren()
	for i = before + 1, #all do
		table.insert(own, all[i])
	end
	local one = { t0 = os.clock(), long = seconds, f = f, own = own }
	g.moments = g.moments or {}
	table.insert(g.moments, one)
	return one
end
local function finish(one: any)
	for _, p in one.own do
		pcall(p.Destroy, p)
	end
end

local SHOW: { [string]: (any, any) -> () } = {}

-- ── THE FOUR COPPER DRUMS ── each has a light over its skin; they are one thing that lives as long as he asks
local function drums(g: any): any
	if g.drums then
		return g.drums
	end
	local q: any = { at = {}, on = {}, flash = {}, tone = {} }
	q.run = run(g, 0, function(K, Film)
		local set = {}
		for k = 1, 4 do
			set[k] = { glow = Film.puff(K, GOLD, 3, "glow"), heart = Film.puff(K, GOLD, 4, "core"), beam = Film.band(K, GOLD, 0.35) }
			q.on[k], q.flash[k], q.tone[k] = 0, 0, GOLD
		end
		return function(t: number): boolean?
			for k, s in set do
				local at = q.at[k]
				if at then
					local lit = if q.held and q.held[k] then 0.75 else 0
					if q.ask then
						for i, id in q.ask.order do
							local u = t - q.ask.t0 - (i - 1) * q.ask.beat
							if id == k and u >= 0 and u < q.ask.beat * 0.86 then
								lit = 1 - 0.35 * u / q.ask.beat
							end
						end
					end
					q.flash[k] = math.max(0, q.flash[k] - 0.03)
					local on = math.max(lit, q.flash[k])
					q.on[k] += (on - q.on[k]) * 0.4
					local w, tone = q.on[k], q.tone[k]
					s.glow(at + UP * 0.6, 17 + 5 * w, 0.85 * w, 0, tone)
					s.heart(at + UP * 0.8, 7 + 3 * w, 0.8 * w, t, tone)
					s.beam(at, at + UP * (26 + 16 * w), 9, 0.5 * w, tone)
				end
			end
			return q.gone == nil or t < q.gone
		end
	end)
	if q.run then
		g.drums = q
	end
	return q.run and q
end
function SHOW.drum(g: any, d: any)
	local q = drums(g)
	if not q then
		return
	end
	local t = os.clock() - q.run.t0
	if type(d.ask) == "table" then
		q.gone, q.held = nil, {}
		local beat = math.clamp(tonumber(d.beat) or 0.7, 0.3, 2)
		q.ask = { order = d.ask, beat = beat, t0 = t }
		for i, k in d.ask do
			q.at[k], q.tone[k] = point(type(d.at) == "table" and d.at[i]), GOLD
			task.delay((i - 1) * beat, function()
				local at = q.at[k]
				if g.drums == q and at then
					sound("bell.hit", at, { volume = 1, range = 400, pitch = 0.8 + 0.12 * k })
					sound("bell.chime", at, { volume = 0.7, range = 400, pitch = 0.7 + 0.15 * k })
					pieces({ at = at, dir = UP, hue = GOLD, tier = 3, floor = at.Y }, function(P, look)
						P.ring(look, at, 10)
					end)
				end
			end)
		end
	elseif d.hit then
		local k = tonumber(d.hit) or 1
		local at = point(d.at) or q.at[k]
		if at then
			q.at[k] = at
			q.tone[k], q.flash[k] = if d.right then GOLD else WRONG, 1
			q.held = q.held or {}
			q.held[k] = d.right == true
			sound("bell.hit", at, { volume = 1, range = 400, pitch = 0.8 + 0.12 * k })
			sound(if d.right then "bell.chime" else "wood.smack", at, { volume = 0.9, range = 400, pitch = if d.right then 0.7 + 0.15 * k else 0.6 })
			pieces({ at = at, dir = UP, hue = q.tone[k], tier = 4, floor = at.Y }, function(P, look)
				P.ring(look, at, 14)
				P.sparks(look, at, 8, { n = if look.low then 5 else 14, spread = 70 })
			end)
		end
	elseif d.over ~= nil then
		q.ask, q.held = nil, nil
		for k = 1, 4 do
			if q.at[k] then
				q.tone[k], q.flash[k] = if d.over then GOLD else WRONG, 1.2
				if d.over then
					sound("bell.chime", q.at[k], { volume = 0.8, range = 400, pitch = 0.7 + 0.15 * k })
				end
			end
		end
		q.gone = t + 2
	end
end

-- ── A ROCK DOWN THE WAY ── as wide as the way, black with the heat showing in its cracks, fire behind it, and one
-- of the small ones on top of it who thinks this is the best day there ever was
function SHOW.roll(g: any, d: any)
	local Story, data = g.lib("Games", "BitLeveling", "IslandStory"), g.lib("Games", "BitLeveling", "KettlehornStory")
	local way = data and data.blow and data.blow.way
	if not Story or not way then
		return
	end
	if d.over then
		local at = point(d.at)
		if g.rock then
			g.rock.done = true
			g.rock = nil
		end
		if at then
			g.burst(at + UP * 2, 15)
			g.shatter(at + UP * 5, 9)
		end
		return
	end
	local from, to, warn, speed = tonumber(d.from) or 0, tonumber(d.to) or 0, math.clamp(tonumber(d.warn) or 2.6, 0, 6), math.max(10, tonumber(d.speed) or 74)
	local BIG = 12
	local long = warn + (from - to) / speed + 1
	local q: any = { done = false }
	g.rock = q
	local n = tonumber(d.n) or 1
	local b, v = g.lay.plate(n)
	local b2, v2 = g.lay.plate(n + 2)
	local rock = { g.place("RollRock", "plate" .. v, { b = b, mat = "Basalt", cf = F(0, -900, 0), scale = V(1, 1, 1) * BIG }, 20), g.place("RollRock", "plate" .. v2, { b = b2, mat = "Basalt", cf = F(0, -900, 0), scale = V(1, 1, 1) * BIG }, 20) }
	for i = 1, 3 do
		local b3, v3 = g.lay.plate(n + i)
		table.insert(rock, g.place("RollRock", "plate" .. v3, { b = b3, mat = "Basalt", cf = F(0, -900, 0), scale = V(1, 1, 1) * BIG * 0.8 }, 20))
	end
	local _, p0 = Story.along(way, from)
	sound("earth.rumble", g.origin + p0, { volume = 1, range = 500, pitch = 0.8 })
	local r = run(g, long, function(K, Film)
		local core = K.egg(V(1, 1, 1) * BIG * 0.86, F(0, -900, 0), HOT, Enum.Material.CrackedLava)
		local fire, smoke, warns = {}, {}, {}
		for i = 1, if K.low then 4 else 9 do
			fire[i] = Film.puff(K, HOT:Lerp(GOLD, 0.6 * hash(i, 3)), 1, if i % 3 == 0 then "core" else "fire")
		end
		for i = 1, if K.low then 3 else 7 do
			smoke[i] = Film.puff(K, rgb(84, 74, 78):Lerp(rgb(150, 138, 136), hash(i, 4))) -- art: smoke behind it
		end
		-- (where it will come down: the way itself warms up, from the top)
		local gap = math.max(18, (from - to) / (if K.low then 7 else 16))
		local s = from
		while s > to do
			table.insert(warns, { s = s, set = Film.band(K, EMBER), a = g.origin + select(2, Story.along(way, s)) + UP, b = g.origin + select(2, Story.along(way, math.max(to, s - gap * 1.1))) + UP })
			s -= gap
		end
		local rider = {}
		for _, o in { { V(1.7, 1.5, 1.3), V(0, 1.6, 0), rgb(116, 62, 44) }, { V(1.5, 1.4, 1.4), V(0, 3, -0.1), rgb(146, 78, 50) }, { V(0.55, 1.7, 0.55), V(-1.25, 2.4, 0), rgb(116, 62, 44) }, { V(0.55, 1.7, 0.55), V(1.25, 2.4, 0), rgb(116, 62, 44) }, { V(0.5, 0.9, 0.5), V(-0.45, 4, 0), GOLD }, { V(0.5, 0.9, 0.5), V(0.45, 4, 0), GOLD } } do -- art: a small one with horns, seen for a second
			table.insert(rider, { p = K.egg(o[1], F(0, -900, 0), o[3]), at = o[2] })
		end
		local turn, last = 0, from
		return function(t: number): boolean?
			local front = from - math.max(0, t - warn) * speed
			for _, w in warns do
				local ahead = front - w.s
				local k = if q.done or ahead < -4 then 0 elseif t < warn then math.clamp((t - (from - w.s) * 0.004) / 0.4, 0, 1) * (0.32 + 0.24 * sin(t * 9 - w.s * 0.05)) else 0.6
				w.set(w.a, w.b, 9, k)
			end
			local gone = q.done or front < to - 2
			local _, p, dir = Story.along(way, math.max(front, to))
			local bump = math.abs(sin(front * 0.055)) * 2.4
			local at = g.origin + p + UP * (BIG * 0.52 + bump)
			turn -= (last - front) / (BIG * 0.5)
			last = front
			local hid = gone or t < warn - 0.5
			local base = CFrame.lookAt(at, at - dir) -- (it comes down: the way runs up)
			local spin = base * A(turn, 0, 0)
			core.CFrame = if hid then F(0, -900, 0) else spin
			for i, o in rock do
				if o then
					local tilt = ({ A(0, 0, 0), A(0, 0, math.pi / 2), A(1.1, 0, 0.8), A(-1.1, 0.6, 0.5), A(0.4, 1.2, 1.2) })[i]
					o.put(if hid then F(0, -900, 0) else spin * tilt, V(BIG, BIG * 0.62, BIG) * (if i > 2 then 0.92 else 1))
				end
			end
			for i, set in fire do
				local u = (t * 2.4 + hash(i, 5)) % 1
				set(at + dir * (3 + 15 * u) + V((hash(i, 6) - 0.5) * BIG * 0.8, 1 + 4 * u, 0), BIG * (0.9 - 0.45 * u), if hid then 0 else 0.7 * (1 - u), i + t * 3)
			end
			for i, set in smoke do
				local u = (t * 0.9 + hash(i, 7)) % 1
				set(at + dir * (10 + 34 * u) + V((hash(i, 8) - 0.5) * 9, 3 + 9 * u, 0), 9 + 13 * u, if hid then 0 else 0.55 * sin(u * math.pi), i + t * 0.6)
			end
			-- (he runs backwards on it, arms up)
			for i, o in rider do
				local step = 0.3 * sin(t * 16 + i * math.pi)
				o.p.CFrame = if hid then F(0, -900, 0) else base * F(0, BIG * 0.5 + 0.2 * math.abs(sin(t * 16)), 0) * F(o.at) * A(if i >= 3 then step else 0, 0, if i == 3 then 0.5 elseif i == 4 then -0.5 else 0)
			end
			if not hid and math.floor(front / 57) ~= q.beat then
				q.beat = math.floor(front / 57)
				sound("earth.quake", at, { volume = 0.8, range = 260, pitch = 1.1 })
				shake(at, 0.4, 110)
			end
			return not gone or t < warn + (from - to) / speed + 0.4
		end
	end)
	-- (the shapes are LavaWorld's: they go with it)
	if r then
		for _, o in rock do
			if o then
				table.insert(r.own, o.part)
			end
		end
	end
end

-- pieces of rock thrown out of a point: for the tumbler's, and for the big ones at the foot of the way
function Moments.shatter(g: any, at: Vector3, big: number)
	sound("earth.crack", at, { volume = 0.9, range = 260, pitch = if big > 6 then 0.8 else 1.2 })
	local r = run(g, 1.5, function(K, _Film)
		local list = {}
		for i = 1, if K.low then 5 else 11 do
			local b, v = g.lay.plate(i)
			local s = big * (0.3 + 0.3 * hash(i, 11))
			local o = g.place("RockPiece", "plate" .. v, { b = b, mat = "Basalt", cf = F(0, -900, 0), scale = V(1, 1, 1) * s }, 20)
			local a = i * 2.4
			list[i] = { o = o, d = V(cos(a), 0, sin(a)) * big * (0.9 + 1.4 * hash(i, 12)), up = big * (0.8 + 1.1 * hash(i, 13)), s = s, a = a }
		end
		return function(t: number)
			local k = math.min(1, t / 1.4)
			for _, q in list do
				if q.o then
					local w = 1 - math.clamp((k - 0.8) * 5, 0, 1)
					q.o.put(F(at + q.d * k + V(0, q.up * 4 * k * (1 - k) - big * 0.4 * k, 0)) * A(q.a + k * 7, k * 5, q.a), V(1, 0.8, 1) * math.max(0.05, q.s * w))
				end
			end
		end
	end)
	if r then
		pieces({ at = at, dir = UP, hue = HOT, tier = 3, floor = at.Y - big * 0.5 }, function(P, look)
			P.dust(look, at, big, { n = if look.low then 4 else 10 })
			P.sparks(look, at, big, { n = if look.low then 5 else 14, spread = 90 })
		end)
	end
end

-- ── the lake leaps up: a fountain of lava at a place, `tall` studs high. Soft light only, white where it is fresh
local GOLD, FLAME, EMBER, SMOKE = rgb(255, 222, 150), rgb(255, 146, 54), rgb(255, 92, 36), rgb(84, 74, 80) -- art: lava from fresh to old, smoke
function Moments.fountain(g: any, at: Vector3, tall: number, wide: number, late: number?)
	return run(g, 2.5 + (late or 0), function(K, Film)
		local list = {}
		for i = 1, if K.low then 3 else 7 do
			list[i] = { up = tall * (0.45 + 0.6 * hash(i, 41)), x = (hash(i, 42) - 0.5) * wide, z = (hash(i, 43) - 0.5) * wide, t = 0.28 * hash(i, 44), set = Film.band(K, if i % 3 == 0 then GOLD else FLAME, 0.3) }
		end
		local puffs = {}
		for i = 1, if K.low then 3 else 8 do
			puffs[i] = { set = Film.puff(K, FLAME, 1), a = i * 2.4, up = tall * (0.3 + 0.7 * hash(i, 45)), out = wide * (0.4 + 1.1 * hash(i, 46)), t = 0.3 * hash(i, 47), s = wide * (0.7 + 0.7 * hash(i, 48)) }
		end
		return function(t: number)
			t -= late or 0
			for _, q in list do
				local k = math.clamp((t - q.t) / 1.7, 0, 1)
				local e = if k <= 0 or k >= 1 then 0 else sin(math.min(1, k * 1.12) * math.pi) ^ 0.6
				local foot = at + V(q.x, 0, q.z)
				q.set(foot, foot + V(q.x * 0.9, q.up * e, q.z * 0.9), wide * 0.42, if e > 0 then 0.95 * (1 - k) ^ 0.5 else 0)
			end
			for i, q in puffs do
				local k = math.clamp((t - q.t) / 2.1, 0, 1)
				local e = 1 - (1 - k) ^ 3
				local heat = math.clamp(1 - k * 2, 0, 1)
				q.set(at + V(cos(q.a) * q.out * e, q.up * e - 5 * k * k, sin(q.a) * q.out * e), q.s * (0.4 + 1.1 * e), if k <= 0 or k >= 1 then 0 else (0.85 - 0.3 * k) * (1 - k) ^ 0.4, i + t * 0.4, SMOKE:Lerp(EMBER, heat):Lerp(GOLD, 0.6 * heat * heat))
			end
		end
	end)
end
-- he roars, and the mountain answers: the lake leaps up all round him, one fountain after the other from both sides
function Moments.roar(g: any)
	local foot = g.origin + V(0, client("LavaWorld").lakeY(), 0)
	sound("golem.roar", foot + V(0, 50, -230), { volume = 1.6, range = 900, pitch = 0.48 })
	sound("earth.quake", foot + V(0, 0, -200), { volume = 1.2, range = 700, pitch = 0.6 })
	shake(foot + V(0, 0, -170), 1, 260)
	for i, q in Moments.ROUND do
		if not g.low or i % 2 == 1 then
			Moments.fountain(g, foot + V(q[1], 0, q[2]), 44 + 26 * hash(i, 51), 9, 0.35 + 0.13 * math.floor((i - 1) / 2))
		end
	end
end
Moments.ROUND = { { 34, -232 }, { -34, -232 }, { 58, -206 }, { -58, -206 }, { 70, -172 }, { -70, -172 }, { 66, -136 }, { -66, -136 }, { 48, -106 }, { -48, -106 } } -- (in the lake, between the stones and the wall)

-- ── WHO HELPS AGAINST OLD BELLOWS ──
local HELP: { [string]: (any, any) -> () } = {}
-- (buckets of the sea, the captain's ice: the same as on the other mountain, client/JejuHelps)
local function asJeju(g: any, d: any)
	local JH = client("JejuHelps")
	if JH then
		g.lent = g.lent or { root = g.root, folder = g.folder, origin = g.origin, kit = g.kit }
		JH.show(g.lent, d)
	end
end
HELP.steam, HELP.heal = asJeju, asJeju

-- the place under his ribs where he is thinnest: something she throws makes it smoke, and it glows
function HELP.crack(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 4, 1, 12)
	local from = point(d.from) or (g.origin + HALL + V(20, 5, 96))
	local at0 = middle(d.model) or (g.origin + HALL + V(0, 26, -50))
	sound("move.whoosh", from, { volume = 0.8, range = 300 })
	run(g, seconds + 0.8, function(K, Film)
		local flare, tail = Film.puff(K, SEA, 3, "glow"), Film.band(K, SEA, 0.2)
		local seam = {}
		for i = 1, if K.low then 3 else 6 do
			seam[i] = { set = Film.band(K, if i % 2 == 0 then GOLD else HOT, 0.3), a = (i - 3.5) * 0.5 }
		end
		local heart = Film.puff(K, GOLD, 5, "glow")
		local hit = false
		return function(t: number)
			local at = (middle(d.model) or at0) + V(-9, 0, 15)
			local k = t / 0.8
			if k < 1 then
				local function arc(u: number): Vector3
					return from:Lerp(at, u) + UP * 22 * sin(u * math.pi)
				end
				flare(arc(k), 7, 0.9, t * 4)
				tail(arc(k), arc(math.max(0, k - 0.12)), 2.6, 0.8)
				return
			end
			flare(at, 1, 0, 0)
			tail()
			if not hit then
				hit = true
				sound("earth.crack", at, { volume = 1, range = 400 })
				shake(at, 0.4, 160)
				pieces({ at = at, dir = V(0, 0.4, 1).Unit, hue = GOLD, tier = 4, floor = g.origin.Y + FLOOR }, function(P, look)
					P.sparks(look, at, 16, { n = if look.low then 8 else 22, spread = 80 })
				end)
			end
			local w = math.clamp((t - 0.8) / 0.2, 0, 1) * math.clamp((seconds + 0.8 - t) / 0.4, 0, 1) * (0.85 + 0.15 * sin(t * 19))
			heart(at, 19, 0.8 * w, 0)
			for i, q in seam do
				local up = V(q.a * 1.4, if i % 2 == 0 then 11 else 8, 0)
				q.set(at - V(q.a * 2, 7, 0), at + up, 3.2, 0.9 * w)
			end
		end
	end)
end

-- two tons of cold sea out of a flying machine that shouldn't fly, over the whole crater; and the lava is rock
function HELP.casks(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 14, 2, 30)
	local mid = g.origin + HALL
	sound("move.whoosh", mid + UP * 70, { volume = 1, range = 600, pitch = 0.6 })
	run(g, 4.6, function(K, Film)
		-- the pilot's machine: a hull like a bathtub, two canvas wings, a fan that is nearly round (Hank Dorsey's, from the Skillet)
		local hull = {}
		for _, o in { { V(5, 3.4, 12), F(0, 0, 0), rgb(206, 106, 52) }, { V(3.4, 2.4, 6), F(0, 0.2, 7.4), rgb(180, 88, 46) }, { V(26, 0.5, 5), F(0, 2.6, -1), rgb(236, 224, 196) }, { V(24, 0.5, 4.6), F(0, 5.6, -1), rgb(226, 212, 182) }, { V(8, 0.4, 2.6), F(0, 1.6, 10), rgb(236, 224, 196) }, { V(1.7, 1.8, 1.7), F(0, 2.6, 1.4), rgb(214, 160, 120) } } do -- art: his machine: orange tin, canvas, himself
			table.insert(hull, { p = K.egg(o[1], F(0, -900, 0), o[3]), at = o[2] })
		end
		local fan = Film.puff(K, rgb(214, 214, 220), 1) -- art: a fan that turns
		local water, cloud = {}, {}
		for i = 1, if K.low then 8 else 20 do
			water[i] = Film.band(K, SEA:Lerp(STEAM, 0.4 * hash(i, 21)), 0.5)
		end
		for i = 1, if K.low then 8 else 20 do
			cloud[i] = Film.puff(K, STEAM:Lerp(rgb(186, 196, 206), hash(i, 22)), 1) -- art: steam and its shade
		end
		local hissed = false
		return function(t: number)
			local k = t / 2.6
			local at = mid + V(-250 + 500 * k, 74 - 40 * sin(math.min(1, k) * math.pi), 30 - 20 * k)
			local g0 = CFrame.lookAt(at, at + V(1, 0.05 * cos(t * 3), -0.05)) * A(0, 0, 0.12 * sin(t * 5))
			for _, q in hull do
				q.p.CFrame = if k < 1 then g0 * q.at else F(0, -900, 0)
			end
			fan((g0 * F(0, 0, -6.6)).Position, 8, if k < 1 then 0.4 else 0, t * 30)
			for i, set in water do
				local x = (hash(i, 23) - 0.5) * 150
				local fall = (t - 0.75 - (x + 75) / 190) / 0.7
				if fall > 0 and fall < 1 then
					local p = mid + V(x + 14 * fall, 44 * (1 - fall * fall) + 1, (hash(i, 24) - 0.5) * 120)
					set(p + UP * 12, p - UP * 6, 9, 0.8)
				else
					set()
				end
			end
			if t > 1.5 and not hissed then
				hissed = true
				sound("water.boom", mid, { volume = 1, range = 600, pitch = 0.9 })
				sound("fire.sizzle", mid, { volume = 1, range = 600, pitch = 0.7 })
				shake(mid, 0.6, 200)
			end
			for i, set in cloud do
				local u = (t - 1.35 - 0.5 * hash(i, 25)) / 2.4
				local a = i * 2.399
				local r = 84 * math.sqrt((i - 0.5) / #cloud)
				set(mid + V(cos(a) * r, 5 + 26 * u, sin(a) * r), 26 + 26 * u, if u > 0 and u < 1 then 0.75 * (1 - u) * math.min(1, u * 7) else 0, a + t * 0.3)
			end
		end
	end)
	g.coldUntil = os.clock() + 1.6 + seconds
end

-- all the steam of three valves, let go at once in his face
function HELP.light(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 3, 0.5, 8)
	local at0 = g.origin + HALL + V(0, 34, -56)
	sound("fire.sizzle", at0, { volume = 1, range = 600, pitch = 0.6 })
	sound("move.whoosh", at0, { volume = 1, range = 600, pitch = 0.5 })
	shake(at0, 0.5, 200)
	run(g, seconds + 1.4, function(K, Film)
		local jet, cloud = {}, {}
		for i = 1, if K.low then 3 else 6 do
			jet[i] = Film.puff(K, STEAM, 1)
		end
		for i = 1, if K.low then 8 else 22 do
			cloud[i] = Film.puff(K, STEAM:Lerp(rgb(190, 196, 204), hash(i, 31)), 2) -- art: steam and its shade
		end
		return function(t: number)
			local face = (middle(d.model) or at0) + V(0, 14, 6)
			local on = math.clamp(t / 0.2, 0, 1) * math.clamp((seconds + 0.6 - t) / 0.6, 0, 1)
			for i, set in cloud do
				local side = i % 3 - 1
				local from = Vector3.new(face.X + side * 74, g.origin.Y + FLOOR + 3, face.Z + 6)
				local u = (t * 0.95 + hash(i, 32)) % 1
				local p = from:Lerp(face, math.min(1, u * 1.25)) + V((hash(i, 33) - 0.5) * 20 * u, 16 * u * u, (hash(i, 34) - 0.5) * 14 * u)
				set(p, 10 + 26 * u, 0.8 * on * sin(u * math.pi) ^ 0.7, i + t)
			end
			for i, set in jet do
				local a = i * 1.7 + t * 0.4
				set(face + V(cos(a) * 9, sin(a * 1.3) * 7, 7), 30, 0.8 * on, a)
			end
		end
	end)
end

-- everybody hits anything: tap, tap-tap, tap. Rings run over the floor to him, and the light in him goes soft
function HELP.beat(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 6, 1, 14)
	local from = g.origin + HALL + V(0, 2, 92)
	local BEATS = { 0, 0.5, 0.75, 1.25 }
	run(g, seconds, function(K, Film)
		local rings, warm = {}, {}
		for i = 1, 4 do
			rings[i] = Film.puff(K, GOLD, 1, "glow")
		end
		for i = 1, if K.low then 4 else 9 do
			warm[i] = Film.puff(K, GOLD, 2, "star")
		end
		local done = 0
		return function(t: number)
			local bar, at = 2, middle(d.model) or (g.origin + HALL + V(0, 24, -56))
			for i, b in BEATS do
				local u = (t % bar - b) / 0.75
				local p = from:Lerp(V(at.X, from.Y, at.Z), math.clamp(u, 0, 1))
				rings[i](p, 22 + 26 * math.clamp(u, 0, 1), if u > 0 and u < 1 then 0.7 * (1 - u) else 0, 0)
				local id = math.floor(t / bar) * 4 + i
				if u >= 0 and id > done then
					done = id
					sound("bell.hit", from, { volume = 1, range = 500, pitch = if i == 1 then 0.8 else 1 })
					pieces({ at = from, dir = UP, hue = GOLD, tier = 3, floor = from.Y - 2 }, function(P, look)
						P.ring(look, from - UP * 1.6, 26)
					end)
				end
			end
			for i, set in warm do
				local u = (t * 0.4 + hash(i, 41)) % 1
				set(at + V((hash(i, 42) - 0.5) * 34, -12 + 34 * u, 12), 3, sin(u * math.pi) * 0.9, i + t)
			end
		end
	end)
end

function SHOW.help(g: any, d: any)
	local f = type(d) == "table" and HELP[d.id]
	if f then
		f(g, d)
	end
end
function SHOW.crack(g: any, d: any)
	local at = point(d)
	if at then
		Moments.shatter(g, at, 5)
	end
end

function Moments.show(g: any, d: any)
	g.shatter = function(at: Vector3, big: number)
		Moments.shatter(g, at, big)
	end
	for name, f in SHOW do
		if d[name] ~= nil then
			local ok, why = pcall(f, g, d[name])
			if not ok then
				warn("[LavaMoments] " .. name .. ": " .. tostring(why))
			end
		end
	end
end

-- ── what hangs on the island's own words ──
-- a slab that glows: cracks of light in its top and heat over it. It says so before it burns
local function slabs(g: any, t: number)
	local word = g.root:GetAttribute("HotSlabs")
	if word ~= g.slabWord then
		g.slabWord = word
		g.slabs = g.slabs or {}
		local want = {}
		if type(word) == "string" then
			for id in string.gmatch(word, "%d+") do
				want[tonumber(id) :: number] = true
			end
		end
		for k in want do
			if not g.slabs[k] then
				local Film = client("JejuFilm")
				local q = g.rules.HEXES[k] or { x = 0, z = -170 }
				local at = g.origin + V(q.x, FLOOR, q.z)
				local b, v = g.lay.plate(k)
				local lava = g.place("HotSlab", "plate" .. v, { b = b, mat = "CrackedLava", color = EMBER, cf = F(0, -900, 0), scale = V(27, 1, 27) }, 27)
				local one: any = { at = at, t0 = t, lava = lava, k = 0 }
				if Film then
					local before = #g.folder:GetChildren()
					local K = g.kit()
					one.glow = Film.puff(K, EMBER, 2, "glow")
					one.licks = {}
					for i = 1, if g.low then 3 else 7 do
						one.licks[i] = Film.puff(K, HOT:Lerp(GOLD, 0.5 * hash(i, 51)), 1, "fire")
					end
					one.own = {}
					local all = g.folder:GetChildren()
					for i = before + 1, #all do
						table.insert(one.own, all[i])
					end
				end
				g.slabs[k] = one
				sound("fire.sizzle", at, { volume = 0.9, range = 260, pitch = 0.8 })
			end
			g.slabs[k].want = true
		end
		g.hexHot = want
		for k, one in g.slabs do
			one.want = want[k] == true
		end
	end
	for k, one in g.slabs or {} do
		one.k = math.clamp(one.k + (if one.want then 1.6 else -1.4) * (g.dt or 0.016), 0, 1)
		local w = one.k * (0.86 + 0.14 * sin(t * 8 + k))
		one.at = V(one.at.X, g.origin.Y + g.rules.hexTop(k, g.root:GetAttribute("Hex_" .. k), g.time()) + 0.1, one.at.Z)
		if one.lava then
			one.lava.put(F(one.at + UP * (0.5 * one.k - 0.35)) * A(0, k, 0), V(27, 1.1, 27))
			one.lava.part.Color = rgb(70, 48, 46):Lerp(HOT, w) -- art: a stone that begins to glow
			-- (its stone stands between you and the camera: what lies on it is seen through with it)
			local through = 1 - ((g.hexes and g.hexes[k] and g.hexes[k].clear) or 0)
			one.lava.part.Transparency = 1 - math.min(1, one.k * 2) * through
		end
		if one.glow then
			one.glow(one.at + UP * 3, 34, 0.6 * w, 0)
			for i, set in one.licks do
				local u = (t * 1.3 + hash(i, 52)) % 1
				local a = i * 2.4
				set(one.at + V(cos(a) * 9.5, 0.5 + 6 * u, sin(a) * 9.5), 6 - 2 * u, 0.7 * w * sin(u * math.pi), i + t)
			end
		end
		if one.k <= 0 and not one.want then
			if one.lava then
				one.lava.part:Destroy()
			end
			for _, p in one.own or {} do
				p:Destroy()
			end
			g.slabs[k] = nil
		end
	end
end
-- the crater under cold sea: plates of frosted rock where the lava stood
local function cold(g: any, t: number)
	local on = t < (g.coldUntil or 0) and t > (g.coldUntil or 0) - 60
	if on and not g.frost and (g.coldAt or 0) < t then
		g.coldAt = t + 1
		g.frost, g.frostAt = {}, t + 1.4
		for i = 1, if g.low then 12 else 26 do
			local b, v = g.lay.plate(i)
			local s = 22 + 12 * hash(i, 61)
			local a, r = i * 2.399, 24 + 96 * math.sqrt((i - 0.5) / (if g.low then 12 else 26))
			if g.rules.hexAt(cos(a) * r, -166 + sin(a) * r * 0.8) then
				continue -- (a pillar stands there)
			end
			local o = g.place("KettleFrost", "plate" .. v, { b = b, mat = "Basalt", color = FROST, cf = F(0, -900, 0), scale = V(s, 1.6, s) }, 20)
			if o then
				table.insert(g.frost, { o = o, at = g.origin + V(cos(a) * r, 0, -166 + sin(a) * r * 0.8), s = s, a = a, r = r })
			end
		end
	end
	if g.frost then
		local left = (g.coldUntil or 0) - t
		-- (on the lake, wherever he has left it)
		local kettle, m = g.rules.BY.kettle, g.rules.word(g.root:GetAttribute("Moved_kettle"))
		local lake = g.rules.offset(kettle, 0, if m then g.rules.moved(m, g.time()) else kettle.idle or 0) + 0.3
		for _, q in g.frost do
			local k = math.clamp((t - g.frostAt - q.r * 0.006) / 0.3, 0, 1) * math.clamp(left / 1.5, 0, 1)
			q.o.put(F(q.at + UP * (lake - (1 - k) * 2.4)) * A(0.03 * sin(q.a), q.a, 0.03 * cos(q.a)), V(q.s, 1.6, q.s))
			q.o.part.Color = rgb(74, 62, 66):Lerp(FROST, math.clamp(left / 5, 0.2, 1)) -- art: it warms up again from below
		end
		if left <= 0 then
			for _, q in g.frost do
				q.o.part:Destroy()
			end
			g.frost = nil
		end
	end
end

function Moments.step(g: any, _eye: Vector3, t: number)
	for i = #(g.moments or {}), 1, -1 do
		local h = g.moments[i]
		local at = os.clock() - h.t0
		local ok, more = pcall(h.f, if h.long > 0 then math.min(at, h.long) else at)
		if not ok or h.long > 0 and at >= h.long or more == false then
			table.remove(g.moments, i)
			finish(h)
			if g.drums and g.drums.run == h then
				g.drums = nil
			end
		end
	end
	slabs(g, t)
	cold(g, t)
	if g.lent and #(g.lent.helps or {}) > 0 then
		client("JejuHelps").step(g.lent)
	end
end
function Moments.clear(g: any)
	for _, h in g.moments or {} do
		finish(h)
	end
	g.moments, g.drums, g.slabs, g.frost = nil, nil, nil, nil
end

return Moments
