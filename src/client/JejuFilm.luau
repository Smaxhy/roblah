--[[
	JEJU'S FILMS (BitLeveling, client), one an act (Games/BitLeveling/IslandStory, films), made with the same
	tools as Saltwind's (client/SaltwindFilm: the stage, the light, the boat that can roll):

		JejuFilm.crossing(P, S, d, api)     act one: the orange ferry in the falling ash; the mountain opens, and
		                                    throws its stones after her; and somebody is in one of the boxes
		JejuFilm.grey(P, S, d, api)         act two: the mountain breathes out over the village, and a bed is empty
		JejuFilm.stair(P, S, d, api)        act three: fire runs down the mountain; at its foot a stone man without a heart
		JejuFilm.home(P, S, d, api)         the end, won: the ash that falls is snow; who stands on the quay; he sits on
		                                    the crater's edge with snow on his hat; and all of it from over the water
		JejuFilm.away(P, S, d, api)         the end, lost: the last ferry sails, and Granny Oh stays with her lamp
		JejuFilm.whiten(root) -> set(k)     snow on everything that lies high (client/JejuWorld keeps it there)
		JejuFilm.around(K, keel)            the sea and the ash round the ferry while the ride is played
		JejuFilm.stone(K, from, at, t0, s)  a glowing stone that comes down there
		JejuFilm.pony(K)                    Cloud
		JejuFilm.sixth(K, h, few?)               the sixth grandfather, who walks and holds
		JejuFilm.river(K, at, o)            fire down a stair
	Each film writes the plan for client/Cinematics and returns true; false when it can't be staged here (then
	the act's name alone is shown). Never more than eight seconds, and everything in it goes with it.
]]

local Film = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min, abs = math.rad, math.sin, math.cos, math.pi, math.max, math.min, math.abs
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local X: any = require((script.Parent :: any):WaitForChild("SaltwindFilm")).tools
local clamp01, smooth, lerp, hash, v3 = X.clamp01, X.smooth, X.lerp, X.hash, X.v3
local HOT, EMBER, ASH, SMOKE = rgb(255, 126, 44), rgb(255, 176, 84), rgb(196, 190, 186), rgb(74, 66, 68) -- art: what comes out of the mountain
local NIGHTSEA, FOAM = rgb(52, 78, 98), rgb(206, 214, 216) -- art: the sea before the sun, with ash on it

-- SMOKE WITHOUT AN EDGE: Roblox's own smoke picture on a Beam that always lies across your view, as wide as it
-- is long, so it can be far bigger than a particle (those stop at ten studs) and goes where it is told to.
-- set(at, size, thick 0..1, turn, colour?): it thins out by itself as it comes up to the lens, so none of it ever
-- stands before your eye as a shape. `pic`: another of the game's pictures ("glow", "fire", "core"), which is light then
local function puff(K: any, color: Color3, ahead: number?, pic: string?): ((Vector3, number, number, number, Color3?) -> (), BasePart)
	local host = K.part(V(0.2, 0.2, 0.2), F(0, -900, 0), color, M.SmoothPlastic, 1)
	host.Name = "Puff"
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = host, host
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera, beam.Segments = true, 1
	local Shipped = X.client("FxShipped")
	beam.Texture = Shipped.shown(Shipped.TEX[pic or "smoke"])
	beam.TextureMode, beam.TextureSpeed = Enum.TextureMode.Stretch, 0
	beam.LightEmission, beam.LightInfluence, beam.Brightness = if pic then 1 else 0, 0, if pic then 1.8 else 1
	beam.Color = ColorSequence.new(color)
	beam.Transparency, beam.Enabled = NumberSequence.new(1), false
	beam.ZOffset = ahead or 0
	beam.Parent = host
	local was, wide = -1, -1
	local cam = game:GetService("Workspace").CurrentCamera
	return function(at: Vector3, size: number, thick: number, turn: number, tone: Color3?)
		local eye = cam.CFrame
		local off = at - eye.Position
		local far = off.Magnitude
		local k = thick * clamp01((far - 6) / (12 + size * 0.35))
		if k < 0.015 or off:Dot(eye.LookVector) < -size * 0.5 then
			beam.Enabled = false
			return
		end
		beam.Enabled = true
		if abs(k - was) > 0.012 then
			was = k
			beam.Transparency = NumberSequence.new(1 - k)
		end
		if abs(size - wide) > 0.02 * size then
			wide = size
			beam.Width0, beam.Width1 = size, size
			a.CFrame, b.CFrame = F(-size / 2, 0, 0), F(size / 2, 0, 0)
		end
		if tone then
			beam.Color = ColorSequence.new(tone)
		end
		host.CFrame = F(at) * eye.Rotation * A(0, 0, turn)
	end, host
end
Film.puff = puff
-- a soft light drawn out from one point to another (a stretch of fire on a stair). set(from, to, wide, strong 0..1, colour?)
-- (tip: how wide it is where it ends, of its width where it begins: a tongue of fire is thin at the top)
local function band(K: any, color: Color3, tip: number?): (Vector3?, Vector3?, number?, number?, Color3?) -> ()
	local host = K.part(V(0.2, 0.2, 0.2), F(0, -900, 0), color, M.SmoothPlastic, 1)
	host.Name = "Band"
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = host, host
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera, beam.Segments = true, 1
	local Shipped = X.client("FxShipped")
	beam.Texture = Shipped.shown(Shipped.TEX.glow)
	beam.TextureMode, beam.TextureSpeed = Enum.TextureMode.Stretch, 0
	beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset = 1, 0, 2, 1.5
	beam.Color = ColorSequence.new(color)
	beam.Transparency, beam.Enabled = NumberSequence.new(1), false
	beam.Parent = host
	local was, long, wide_ = -1, -1, -1
	return function(p0: Vector3?, p1: Vector3?, wide: number?, k: number?, tone: Color3?)
		if not p0 or not p1 or not k or k < 0.015 then
			beam.Enabled = false
			return
		end
		beam.Enabled = true
		if abs(k - was) > 0.012 then
			was = k
			beam.Transparency = NumberSequence.new(1 - min(1, k))
		end
		local L = (p1 - p0).Magnitude
		if abs(L - long) > 0.05 then
			long = L
			a.CFrame, b.CFrame = F(0, 0, L / 2) * A(0, pi / 2, 0), F(0, 0, -L / 2) * A(0, pi / 2, 0)
		end
		if wide and abs(wide - wide_) > 0.05 then
			wide_ = wide
			beam.Width0, beam.Width1 = wide, wide * (tip or 1)
		end
		if tone then
			beam.Color = ColorSequence.new(tone)
		end
		host.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
	end
end
Film.band = band

-- ash: flat grey flakes that come down slowly and drift past, wherever you are in it (at() may move: the camera)
local function ash(K: any, at: () -> Vector3, box: Vector3, n: number, few: number, snow: ((number) -> number)?)
	local lens = game:GetService("Workspace").CurrentCamera
	for i = 1, K.many(n, few) do
		local s = 0.16 + 0.26 * hash(i, 301)
		local q = K.egg(V(s * 1.5, s * 0.3, s), F(at() - UP * 300), if i % 9 == 0 then EMBER else ASH:Lerp(WHITE, 0.4 * hash(i, 302)))
		if i % 9 == 0 then
			q.Material = M.Neon
		end
		local x0, y0, z0 = hash(i, 303) * box.X, hash(i, 304) * box.Y, hash(i, 305) * box.Z
		local fall = if snow then 3 + 2.6 * hash(i, 306) else 4 + 5 * hash(i, 306)
		local drift = if snow then 2.5 else 15
		local late, white = 0.1 + 0.8 * hash(i, 307), false
		K.every(function(t: number)
			-- (each hangs in the world; one that leaves the box comes in on its other side)
			local c = at() - box / 2
			local x = (x0 + t * 3.5 + 1.4 * sin(t * 1.6 + i) - c.X) % box.X
			local y = (y0 - t * fall - c.Y) % box.Y
			local z = (z0 + t * drift - c.Z) % box.Z
			-- (one after the other they come down white)
			if snow and not white and snow(t) > late then
				white = true
				q.Color, q.Material = WHITE, M.SmoothPlastic
			end
			-- (one right before the lens would be a stone: those stay away)
			local p = c + V(x, y, z)
			q.CFrame = if (p - lens.CFrame.Position).Magnitude < 900 / max(20, lens.FieldOfView) then F(p - UP * 300) else F(p) * A(t * 1.7 + i, i, t * 1.1)
		end)
	end
end

-- A GLOWING STONE: black crust with the heat showing through, fire drawn out behind it, smoke where it was.
-- `over` is where it is gone from sight (it lies under its own fire then)
local function stone(K: any, from: Vector3, to: Vector3, t0: number, fly: number, big: number, over: number?)
	local far = F(from - UP * 900)
	local core = X.lit(K, V(2.1, 1.9, 2.3) * big, far, HOT)
	local crust = {}
	for i = 1, 3 do
		crust[i] = K.egg(V(1.9, 1.5, 1.7) * big, far, rgb(52, 42, 42), M.Slate) -- art: cooled rock
	end
	-- (its fire: a white heart drawn out behind it, a wider red one round that, flames that come off it)
	local heart, coat = band(K, rgb(255, 222, 150)), band(K, HOT) -- art: the hottest of it
	local head = puff(K, EMBER, 2, "glow")
	local tongues, puffs = {}, {}
	for i = 1, K.many(7, 3) do
		tongues[i] = puff(K, HOT:Lerp(EMBER, hash(i, 310)), 1, "fire")
	end
	for i = 1, K.many(12, 5) do
		puffs[i] = puff(K, SMOKE:Lerp(ASH, 0.3 * hash(i, 311)))
	end
	local way = (to - from).Unit
	K.over(t0, t0 + fly, function(k)
		local e = k * (0.72 + 0.28 * k)
		local p = from:Lerp(to, e)
		core.CFrame = CFrame.lookAt(p, p + way) * A(0, 0, k * 9)
		for i, c in crust do
			local a = i * 2.1 + k * 9
			c.CFrame = core.CFrame * F(V(cos(a) * 0.55, sin(a) * 0.5, -0.45 + 0.3 * (i - 1)) * big) * A(a, i, 0)
			c.Transparency = if k >= 1 then 1 else 0
		end
		core.Transparency = if k >= 1 then 1 else 0
		local on = if k >= 1 then 0 else 1
		local flick = 0.9 + 0.1 * sin(k * 90)
		heart(p + way * 1.2 * big, p - way * 11 * big, 3.6 * big, on * flick)
		coat(p + way * 2.4 * big, p - way * 26 * big, 7.5 * big, on * 0.75 * flick)
		head(p, 9 * big * flick, on * 0.8, 0)
		for i, set in tongues do
			local u = (k * 5 + hash(i, 313)) % 1
			set(p - way * (1 + 15 * u) * big + V((hash(i, 314) - 0.5) * 2, 1.2 * u, 0) * big, (5.4 - 2.6 * u) * big, on * 0.8 * (1 - u), i + k * 20)
		end
	end)
	for i, set in puffs do
		local at = i / (#puffs + 1)
		local s = (1.6 + 2 * hash(i, 312)) * big
		K.over(t0 + fly * at, t0 + fly * at + 1.1, function(k)
			local e = at * (0.72 + 0.28 * at)
			set(from:Lerp(to, e) + V(1.5 * k, 2.2 * k, 0) * big, s * (1.3 + 2.2 * k), 0.62 * (1 - k) * min(1, k * 8), i + k)
		end)
	end
end
Film.stone = stone

-- where one of them goes into the sea: a white column that stands, leans and comes down again, a ring round its
-- foot, steam
local function splash(K: any, at: Vector3, t0: number, big: number)
	-- (its body: long drops of white that shoot up side by side, thin at the top)
	for i = 1, K.many(9, 4) do
		local a = i * 2.399
		local q = K.egg(V(1, 1, 1), F(at - UP * 60), FOAM:Lerp(WHITE, 0.4 * hash(i, 326)), M.SmoothPlastic, 1)
		local r, tall = 1.3 * big * hash(i, 327), (11 + 9 * hash(i, 328)) * big
		K.over(t0 + 0.05 * hash(i, 329), t0 + 1.15, function(k)
			local up = sin(pi * min(1, k * 1.02)) ^ 0.7
			q.Size = V((1.5 + 1.2 * k) * big, tall * up + 0.4, (1.5 + 1.2 * k) * big)
			q.CFrame = F(at + V(cos(a) * r * (1 + k), tall * up * 0.46 - 0.6 * big, sin(a) * r * (1 + k))) * A(0.1 * sin(a), 0, 0.12 * cos(a))
			q.Transparency = 0.08 + 0.92 * k ^ 4
		end)
	end
	-- (and what flies off it)
	for i = 1, K.many(26, 9) do
		local a = i * 2.399
		local q = K.egg(V(1, 1, 1), F(at - UP * 60), FOAM:Lerp(WHITE, 0.5 * hash(i, 321)), M.SmoothPlastic, 1)
		local r, tall = (1.6 + 5.4 * hash(i, 322)) * big, (6 + 17 * hash(i, 323)) * big
		local s = (0.3 + 0.65 * hash(i, 324)) * big
		K.over(t0 + 0.1 * hash(i, 325), t0 + 1.35, function(k)
			q.CFrame = F(at + V(cos(a) * r * k, tall * 4 * k * (1 - k) - 1.5 * big * k, sin(a) * r * k))
			q.Size = V(s, s * (1.9 - k), s)
			q.Transparency = 0.02 + 0.98 * k ^ 4
		end)
	end
	for i = 1, K.many(12, 6) do
		local a = i / 12 * pi * 2
		local q = K.egg(V(1, 0.4, 1), F(at - UP * 60), FOAM, M.SmoothPlastic, 1)
		K.over(t0 + 0.05, t0 + 1.3, function(k)
			local r = (1.5 + 11 * k ^ 0.6) * big
			q.CFrame = F(at + V(cos(a) * r, 0.1, sin(a) * r)) * A(0, -a, 0)
			q.Size = V(1.3 * big, 0.6 * big * (1 - k), (2.2 + 4 * k) * big)
			q.Transparency = 0.1 + 0.9 * k
		end)
	end
end
Film.splash = splash

-- THE SMOKE OVER THE MOUNTAIN: it stands over the crater all day and leans with the wind; its foot is lit from
-- below. burst: when the mountain opens (then new smoke comes up through the old, with fire in it)
local PALE_SMOKE, REDFOOT = rgb(150, 138, 136), rgb(232, 104, 52) -- art: smoke with the day on it, and with the fire under it
local STEAM_, STEAMLIT = rgb(196, 204, 216), rgb(255, 240, 226) -- art: what comes out of it once it sleeps, and the sun on that
local function plume(K: any, C: Vector3, burst: number?, pale_: ((number) -> number)?)
	-- (dark folds behind, the pale round of each billow before them: the same smoke, lit from the west)
	local n = K.many(40, 17)
	local list = {}
	for i = 1, n do
		local u = (i - 0.5) / n
		local s = (90 + 210 * u ^ 0.8 + 50 * hash(i, 331)) * (if K.low then 1.35 else 1)
		local lit = clamp01(1 - u * 3.2)
		local side, seed = (hash(i, 333) - 0.5) * (60 + 170 * u), hash(i, 334) * 6
		local dark = SMOKE:Lerp(PALE_SMOKE, 0.16 + 0.2 * hash(i, 332)):Lerp(REDFOOT, 0.5 * lit)
		local pale = SMOKE:Lerp(PALE_SMOKE, 0.6 + 0.4 * hash(i, 335)):Lerp(REDFOOT, 0.72 * lit)
		list[i] = { u = u, s = s, side = side, seed = seed, dark = dark, pale = pale, back = puff(K, dark), front = puff(K, pale) }
	end
	K.every(function(t: number)
		local w = pale_ and pale_(t)
		for i, q in list do
			local u, seed = q.u, q.seed
			-- (from the crater upward it turns white: first where it leaves the mountain, then all the way up)
			local mine = w and smooth(clamp01(w * 2 - u))
			if mine and mine ~= q.was then
				q.was = mine
				q.dark_, q.pale__ = q.dark:Lerp(STEAM_, mine), q.pale:Lerp(STEAMLIT, mine)
			end
			local breath = 1 + 0.05 * sin(t * 0.9 + seed)
			local at = C + V(430 * u ^ 1.5 + q.side * 0.7, 20 + 520 * u + 8 * sin(t * 0.7 + seed), q.side * 0.5)
			local thin = if mine then 1 - 0.45 * mine else 1
			q.back(at, q.s * breath, (0.92 - 0.35 * u) * thin, seed + t * 0.1, q.dark_)
			q.front(at + V(-0.16, 0.14, 0.1) * q.s, q.s * 0.66 * breath, (0.7 - 0.4 * u) * thin, seed * 2 - t * 0.14, q.pale__)
		end
	end)
	if not burst then
		return
	end
	-- (the heart of it is fire: that is light, and may be as bright as it likes; round it, it turns to smoke)
	for i = 1, K.many(30, 14) do
		local a, u = i * 2.399, hash(i, 341)
		local tall, out, s = 120 + 330 * hash(i, 342) ^ 0.8, 24 + 130 * u, 70 + 120 * hash(i, 343)
		local set = puff(K, HOT)
		local t0 = burst + 0.22 * hash(i, 344)
		K.every(function(t: number)
			local k = clamp01((t - t0) / 3.2)
			if k <= 0 then
				return
			end
			local e = 1 - (1 - k) ^ 3
			local heat = clamp01(1 - k * 2.6)
			set(C + V(cos(a) * out * e + 60 * k, tall * e, sin(a) * out * e * 0.7), s * (0.3 + 1.25 * e), 0.95 - 0.3 * k, a + t * 0.3, rgb(104, 86, 84):Lerp(EMBER, heat ^ 1.4):Lerp(HOT, 0.5 * heat)) -- art: fire that turns to smoke
		end)
	end
end
Film.plume = plume -- (the other mountain has one too: client/KettlehornFilm)
-- and what runs down its sides once it is open: from the rim, in three streams, bright at the head
local function streams(K: any, api: any, origin: Vector3, from: number, faint: number)
	local ways = { { { -14, -34 }, { -22, 8 }, { -44, 52 }, { -62, 96 }, { -96, 140 } }, { { 46, -40 }, { 70, 2 }, { 84, 50 }, { 122, 92 } }, { { -88, -52 }, { -124, -12 }, { -150, 34 }, { -196, 70 } } }
	local function ground(q: any): Vector3
		local top = origin + V(q[1], 420, q[2])
		local ok, deep = pcall(api.probe, top, UP * -1, 420)
		local y = if ok and deep < 419 then top.Y - deep else origin.Y + max(40, 304 - 1.15 * (math.sqrt((q[1] / 1.32) ^ 2 + (q[2] + 150) ^ 2) - 100))
		return V(top.X, y + 1, top.Z)
	end
	for w, list in ways do
		for i = 1, #list - 1 do
			local a, b = ground(list[i]), ground(list[i + 1])
			local over = (b - a) * 0.22
			local glow, heart = band(K, rgb(255, 92, 36)), band(K, HOT:Lerp(EMBER, 0.6)) -- art: what runs down it
			a, b = a - over + UP * 3, b + over + UP * 3
			local t0 = from + (i - 1) * 0.42 + w * 0.12
			K.every(function(t: number)
				local k = clamp01((t - t0) / 0.5)
				local on = (if i == 1 then lerp(1 - faint, 1, k) else k) * (0.92 + 0.08 * sin(t * 3 + i + w))
				glow(a, b, 44 - 5 * i, on)
				heart(a, b, 17 - 2 * i, on)
			end)
		end
	end
end
-- her wings, seen against the fire: two arms with skin between their fingers, and a long neck. at(t) is where
-- she is and which way she goes, beat(t) how high the wings are (-1..1)
local DARK = rgb(34, 26, 30) -- art: a thing with the fire behind it
local function shadow(K: any, at: (number) -> CFrame?, beat: (number) -> number, big: number)
	local far = F(0, -4000, 0)
	local body = {}
	local function add(size: Vector3, off: CFrame)
		table.insert(body, { p = K.egg(size * big, far, DARK), off = off })
	end
	add(V(9, 8, 24), F(0, 0, 2))
	add(V(6, 6, 13), F(0, 1.6, -12) * A(0.22, 0, 0))
	add(V(4.4, 4.4, 11), F(0, 4.4, -20) * A(0.36, 0, 0))
	add(V(4.6, 3.8, 8), F(0, 6.4, -27) * A(-0.12, 0, 0))
	for s = -1, 1, 2 do
		add(V(0.9, 0.9, 6.5), F(s * 1.5, 8.6, -23) * A(0.5, s * 0.2, 0))
	end
	for i = 1, 5 do
		add(V(5 - i * 0.8, 4 - i * 0.62, 9), F(0, -0.6 * i, 14 + i * 6.4))
	end
	local wings = {}
	for s = -1, 1, 2 do
		local w: any = { s = s, arm = {}, skin = {} }
		for i, q in { { 17, 2.6 }, { 21, 1.9 }, { 17, 1.2 } } do
			w.arm[i] = { p = K.egg(V(q[1] * 1.12, q[2], q[2] * 1.2) * big, far, DARK), long = q[1] }
			-- (three folds of skin hang from each length of it, thinner at the back)
			for k = 1, 3 do
				table.insert(w.skin, { p = K.egg(V(q[1] * 0.42, 0.7, 17 - 3.2 * i + 2 * (k % 2)) * big, far, DARK:Lerp(rgb(92, 40, 30), 0.35)), arm = i, k = k }) -- art: skin with fire behind it
			end
		end
		table.insert(wings, w)
	end
	K.every(function(t: number)
		local g = at(t)
		if not g then
			for _, q in body do
				q.p.CFrame = far
			end
			for _, w in wings do
				for _, q in w.arm do
					q.p.CFrame = far
				end
				for _, q in w.skin do
					q.p.CFrame = far
				end
			end
			return
		end
		for _, q in body do
			q.p.CFrame = g * (q.off.Rotation + q.off.Position * big)
		end
		local b = beat(t)
		for _, w in wings do
			local joint = g * F(V(w.s * 3.4, 2.4, -4) * big)
			for i, q in w.arm do
				local up = ({ 0.34 + 0.5 * b, -0.26 + 0.2 * b, -0.3 - 0.14 * b })[i]
				joint *= A(0, w.s * ({ 0.3, -0.42, -0.4 })[i], w.s * up)
				q.p.CFrame = joint * F(V(w.s * q.long * 0.5, 0, 0) * big)
				w["at" .. i] = joint
				joint *= F(V(w.s * q.long, 0, 0) * big)
			end
			for _, q in w.skin do
				local long = w.arm[q.arm].long
				q.p.CFrame = w["at" .. q.arm] * F(V(w.s * long * (q.k - 0.5) / 3, -0.5, 7.4 - 1.3 * q.arm) * big) * A(0.08, w.s * 0.12 * (q.k - 2), 0)
			end
		end
	end)
end
Film.shadow = shadow

-- the sea round the ferry while the ride is played (client/SaltwindRide): darker than Saltwind's, and it snows ash
function Film.around(K: any, keel: Vector3)
	local y = keel.Y + 4.5
	X.sea(K, F(keel.X, 0, keel.Z), y, 380, 380, 20, NIGHTSEA)
	X.wake(K, function()
		return F(keel)
	end, y, 9.6, -38, 33, 20)
	ash(K, function()
		return keel + V(0, 10, -6)
	end, V(74, 34, 90), 90, 26)
end

-- ── ACT ONE: ASH ON THE WATER ─────────────────────────────────────────────────────────
Film.CROSSING = 7.9
function Film.crossing(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC.jeju
	local keel, origin = v3(d.boat), v3(d.origin)
	local real = X.island("jeju", "RideBoat")
	if not (K and T and keel and origin and real) then
		return false
	end
	K.look(keel, origin.Y - 0.5)
	local SPEED, WATER, DECK = 25, origin.Y - 0.5, T.ride.deck
	local H = F(keel)
	local hero = X.copyOf(K, S, real, H)
	if not hero then
		return false
	end
	local others = X.hideReal(K, S, keel + UP * DECK, 60, { real })
	local now, hit = 0, 0
	local deck = H
	K.every(function(t: number)
		now = t
		-- (she takes the wave of the first stone from the side)
		local w = clamp01((t - 5.95) / 0.5)
		hit = sin(w * pi) * 0.09 + (if t > 6.4 then 0.02 * sin((t - 6.4) * 5) else 0)
		deck = H * X.swell(t, 0, 1.15) * A(0, 0, hit)
		hero:PivotTo(deck)
	end)
	local riders = {}
	local function rides(a: any, x: number, z: number, yaw: number, pose: string, mood: string?)
		if not a then
			return nil
		end
		local at = F(x, DECK, z) * A(0, rad(yaw), 0)
		a:place(H * at)
		a:snap(pose)
		if mood then
			a:mood(mood)
		end
		table.insert(riders, { a = a, at = at })
		return a
	end
	local ko = rides(K.cast_(T, "ko", H), 2.9, -26.8, -14, "rail", "calm")
	local yuna = rides(K.cast_(T, "yuna", H), -3.6, -25.4, 12, "huddle", "sad")
	local me = rides(K.double(S.char, H), -0.5, -22.8, 2, "ease", nil)
	local baek = rides(K.cast_(T, "baek", H), 5.8, -20.2, -14, "stand", "focused")
	local mate = if K.low then nil else rides(K.hunter("Relief Hunter", "vanguard", "sunforged_greatsword", H), -6.2, -19.4, 10, "relax", "calm")
	local spots = { { 6.8, -15.6, -8 }, { -6.8, -14.6, 8 }, { 1.2, -17.4, -2 } }
	for i, ch in others do
		if i > (if K.low then 1 else 3) then
			break
		end
		rides(K.double(ch, H), spots[i][1], spots[i][2], spots[i][3], "ease", nil)
	end
	if not (ko and me) then
		return false
	end
	K.every(function()
		for _, r in riders do
			r.a:place(deck * r.at)
		end
	end)
	X.sea(K, F(keel.X, 0, keel.Z), WATER, 420, 420, SPEED, NIGHTSEA)
	X.wake(K, function()
		return deck
	end, WATER, 9.6, -38, 33, SPEED)
	local lens = game:GetService("Workspace").CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 24
	end, V(56, 44, 56), 150, 44)

	-- the mountain: the smoke that stands over it, and when it opens
	local C = origin + V(0, 262, -150)
	local BLAST = 4.35
	plume(K, C, BLAST)
	streams(K, api, origin, BLAST + 0.15, 0.35)
	local mouth = {}
	for i = 1, 3 do
		mouth[i] = puff(K, if i == 2 then EMBER else rgb(255, 92, 36), 0, "glow") -- art: the glow in its mouth
	end
	K.every(function(t: number)
		local k = clamp01((t - 3.5) / 0.9)
		for i, set in mouth do
			set(C + V((i - 2) * 62, 26 + 16 * k, 20), (if i == 2 then 130 else 170) * (1 + 0.5 * k), (0.42 + 0.5 * k) * (0.93 + 0.07 * sin(t * 7 + i)), 0)
		end
	end)
	-- (the village: a few houses on fire, and the lamps on the quay)
	for i, q in { { -58, 20, 612, 9 }, { 70, 22, 566, 11 }, { -40, 24, 520, 8 } } do
		local at = origin + V(q[1], q[2], q[3])
		for k = 1, K.many(3, 2) do
			local flame = puff(K, if k == 1 then EMBER else HOT, 1, if k == 1 then "glow" else "fire")
			K.every(function(t: number)
				flame(at + V(2 * sin(t * 5 + k * 2), k * 2.4 - 3, 0), q[4] * (2.3 - 0.4 * k) * (1 + 0.12 * sin(t * 9 + i * 2 + k)), 0.85, t * (k - 2))
			end)
		end
		for k = 1, K.many(5, 2) do
			local set = puff(K, SMOKE:Lerp(rgb(214, 104, 60), 0.5 / k)) -- art: smoke over a fire
			K.every(function(t: number)
				set(at + V(5 * k + 2 * sin(t + k), 7 + 9 * k + 2 * sin(t * 1.3 + k), 0), 14 + 8 * k, 0.8 - 0.1 * k, k + t * 0.2)
			end)
		end
	end
	for i = 0, 5 do
		local lamp = puff(K, rgb(255, 214, 140), 1, "glow") -- art: lamps on the quay
		K.every(function()
			lamp(origin + V(if i % 2 == 0 then -9 else 9, 14, 690 + i * 22), 7, 0.8, 0)
		end)
	end
	-- the stones it throws: up out of the fire, over, and down toward the sea
	for i = 1, K.many(26, 12) do
		local q, wide = band(K, if i % 3 == 0 then EMBER else HOT), 12 + 12 * hash(i, 361)
		local a = (hash(i, 362) - 0.5) * 2.5 + pi / 2
		local far, tall = 260 + 620 * hash(i, 363), 190 + 260 * hash(i, 364)
		local t0 = BLAST + 0.06 + 0.5 * hash(i, 365)
		K.over(t0, t0 + 2.4, function(k)
			local function at(u: number): Vector3
				return C + V(cos(a) * far * u, 30 + tall * 4 * u * (1 - u) - 250 * u * u, sin(a) * far * u)
			end
			local p, p2 = at(k), at(k + 0.01)
			q(p, p - (p2 - p).Unit * wide * 4.6, wide, if k <= 0 or k >= 1 then 0 else 1)
		end)
	end
	-- and for as long as you can say it, wings in the smoke
	shadow(K, function(t: number): CFrame?
		if t < BLAST + 0.32 or t > BLAST + 2.2 then
			return nil
		end
		local k = (t - BLAST - 0.32) / 1.5
		local p = C + V(-268 + 130 * k, 104 + 150 * k, 240)
		return CFrame.lookAt(p, p + V(1, 0.5, 0.45))
	end, function(t: number): number
		return sin((t - BLAST) * 5.2)
	end, 2.9)

	-- the light: hardly any, and brown; the mountain gives more of it than the sky
	local Moods = X.shared("Hunter", "WorldMoods")
	local base = Moods and Moods.outdoor("jeju", 5.9, "clear", "crossing")
	if base then
		local function lightAt(k: number): any
			local m = table.clone(base)
			m.air = table.clone(base.air)
			m.air.density = lerp(0.31, 0.2, k)
			m.air.haze = lerp(2, 1.2, k)
			return m
		end
		local set = K.mood(lightAt(0))
		P:at(4.2, function()
			if set then
				set(lightAt(1))
			end
		end)
		P:at(5.85, function()
			if set then
				set(lightAt(0.3))
			end
		end)
	end
	local function on(x: number, y: number, z: number): Vector3
		return H:PointToWorldSpace(V(x, y, z))
	end

	-- 1. straight down on her: something orange in all that grey. Then the camera sinks behind her and looks up
	local e1, e2 = on(4, 78, 12), on(-23, 27, 44)
	local a1, a2 = on(0, DECK, -8), C + V(-60, 6, 0)
	P:shot(2.65, function(k: number)
		local q = smooth(k)
		local eye = e1:Lerp(e2, q) + V(0, 6 * sin(q * pi), 0)
		local down, off = (a1 - eye).Unit, (a2 - eye).Unit
		return eye, eye + down:Lerp(off, smooth(clamp01((k - 0.12) / 0.8)) * 0.8) * 40
	end, { ease = "linear", fov = { 50, 46 }, roll = { -9, 1 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", keel, { volume = 0.6 })
		api.sound("amb.wind", keel, { volume = 0.5, pitch = 0.8 })
	end)
	P:at(1.35, function()
		api.card(P.words)
		api.sound("cine.gong", keel, { volume = 0.55, pitch = 0.7 })
	end)

	-- 2. their faces at the bow, grey light; then it is red, and nobody has heard anything yet
	local low1, low2 = on(0.7, DECK + 4.2, -34.2), on(0.3, DECK + 4.6, -33)
	P:shot(1.65, api.MOVES.dolly(low1, low2, on(-0.1, DECK + 4.5, -24.6), on(-0.1, DECK + 5, -24.4)), { ease = "inOut", fov = { 56, 50 }, roll = { 2, -1 }, collide = false })
	local red = K.light(on(-1, DECK + 11, -36), rgb(255, 118, 52), 0, 34) -- art: the mountain on their faces
	local cold = K.light(on(-7, DECK + 7, -34), rgb(206, 214, 236), 0.55, 24) -- art: the sky before the sun
	K.every(function(t: number)
		if red then
			local k = clamp01((t - 3.62) / 0.16)
			red.Brightness = (if t < 4.3 then 2.6 * k elseif t < 5.9 then 0 else 1.6) * (0.85 + 0.15 * sin(t * 17))
		end
		if cold then
			cold.Brightness = if t > 2.6 and t < 4.35 then 0.55 else 0
		end
	end)
	P:at(3.66, function()
		for i, a in { me, ko, yuna, baek } do
			if a then
				a:look(C + V(0, 60, 0))
				a:pose(if i == 3 then "wonder" else "back", 9)
				a:mood(if i == 2 then "sad" else "surprised")
			end
		end
	end)

	-- 3. a long lens on it: it opens. In the smoke, for a moment, wings
	local tele = on(-26, 40, -70)
	P:shot(1.5, api.MOVES.dolly(tele, tele + V(10, 4, 0), C + V(0, 96, 0), C + V(18, 138, 0)), { ease = "out", fov = { 21, 26 }, collide = false })
	P:at(BLAST + 0.02, function()
		api.sound("cine.whomp", tele, { volume = 0.9, pitch = 0.8 })
	end)
	P:at(BLAST + 0.55, function()
		api.sound("dragon.wail", tele, { volume = 0.55, pitch = 0.7 })
	end)

	-- 4. from the water beside her: the sound gets here, and so do the stones
	local side1, side2 = on(31, 7.4, -46), on(26, 8.6, -39)
	P:shot(1.25, api.MOVES.dolly(side1, side2, on(2, DECK + 6, -17), on(-1, DECK + 7, -15)), { ease = "out", fov = { 60, 66 }, roll = { -5, 2 }, collide = false })
	P:at(5.83, function()
		api.sound("fire.explode", keel, { volume = 1, pitch = 0.7 })
		api.sound("earth.rumble", keel, { volume = 0.8 })
		api.call("CombatFx", "shake", 0.6)
		for i, a in { me, ko, yuna, baek, mate } do
			if a then
				a:pose(if i % 2 == 1 then "brace" else "flinch", 14)
				a:mood("afraid")
			end
		end
	end)
	local wet = { { on(8, WATER - keel.Y, -53), 5.6, 0.42, 1.2 }, { on(-19, WATER - keel.Y, -14), 5.8, 0.45, 1.7 }, { on(25, WATER - keel.Y, -12), 6.2, 0.45, 1.2 } }
	for i, q in wet do
		if not (K.low and i == 3) then
			stone(K, q[1] + V(-34, 120, -150), q[1], q[2], q[3], q[4])
			splash(K, q[1], q[2] + q[3], q[4])
			P:at(q[2] + q[3], function()
				api.sound("water.boom", q[1], { volume = 0.9, pitch = 0.9 + 0.1 * i })
				api.call("CombatFx", "shake", 0.4)
			end)
		end
	end
	-- (and one right over them)
	stone(K, on(-46, 64, -150), on(30, 26, 60), 6.25, 0.6, 1.5)
	P:at(6.4, function()
		api.sound("fire.whoosh", on(0, DECK + 8, -10), { volume = 1 })
	end)

	-- 5. one of the boxes has eyes
	local crate = F(-7.2, DECK, 2.4)
	local size = 3.6
	for _, q in T.ride.boxes do
		if q.who then
			crate, size = F(q[1], DECK, q[2]) * A(0, q[4], 0), q[3]
		end
	end
	-- (the real one is part of the ship's copy: this one stands in its place, open, with the girl in it)
	for _, m in hero:GetChildren() do
		if m.Name == "ReliefBox" and m:IsA("Model") and m.PrimaryPart and (m.PrimaryPart.CFrame.Position - (H * crate).Position).Magnitude < 3 then
			for _, q in m:GetChildren() do
				if q:IsA("BasePart") then
					q.Transparency = 1
				end
			end
		end
	end
	local tall, pale, band = size * 0.76, rgb(232, 232, 224), rgb(96, 104, 112) -- art: the relief boxes' white and their iron
	local box = {}
	local function boxed(sz: Vector3, off: CFrame, color: Color3, mat: any): any
		local q = { p = K.part(sz, H * crate * off, color, mat), off = off }
		table.insert(box, q)
		return q
	end
	for s = -1, 1, 2 do
		boxed(V(0.24, tall, size), F(s * (size / 2 - 0.12), tall / 2, 0), pale, M.WoodPlanks)
		boxed(V(size, tall, 0.24), F(0, tall / 2, s * (size / 2 - 0.12)), pale, M.WoodPlanks)
		for _, y in { 0.12, 0.62 } do
			boxed(V(size + 0.12, 0.24, 0.12), F(0, size * y, s * (size / 2 + 0.04)), band, M.Metal)
			boxed(V(0.12, 0.24, size + 0.12), F(s * (size / 2 + 0.04), size * y, 0), band, M.Metal)
		end
		boxed(V(size * 0.36, size * 0.11, 0.1), F(0, size * 0.38, s * (size / 2 + 0.1)), rgb(52, 148, 190), M.SmoothPlastic) -- art: the cross
		boxed(V(size * 0.11, size * 0.36, 0.1), F(0, size * 0.38, s * (size / 2 + 0.1)), rgb(52, 148, 190), M.SmoothPlastic) -- art: the cross
	end
	local lid = boxed(V(size + 0.24, 0.34, size + 0.24), F(0, tall + 0.17, 0), rgb(214, 216, 210), M.WoodPlanks) -- art: its lid
	local girl = K.cast_(T, "boram", H * crate * F(0, -3.4, 0))
	local PEEK = 7.12
	if girl then
		girl:snap("stand")
		girl:mood("surprised")
	end
	K.every(function(t: number)
		local g = deck * crate
		-- (up a hand's width; a look round; and shut again)
		local k = smooth(clamp01((t - PEEK) / 0.22)) - smooth(clamp01((t - PEEK - 0.62) / 0.12))
		for _, q in box do
			q.p.CFrame = g * q.off
		end
		lid.p.CFrame = g * F(0, tall + 0.17, size / 2) * A(rad(38) * k, 0, 0) * F(0, 0, -size / 2)
		if girl then
			girl:place(g * F(0, -2.6 + 2.2 * k - (if k <= 0 then 1.4 else 0), -0.55) * A(0, rad(-46) + 0.4 * sin((t - PEEK) * 9) * k, 0))
		end
	end)
	local c0 = crate.Position
	local ground = V(c0.X + 6.2, DECK + 3.5, c0.Z - 6)
	P:shot(0.85, api.MOVES.dolly(on(ground.X, ground.Y, ground.Z), on(ground.X - 0.6, ground.Y + 0.1, ground.Z + 0.6), on(c0.X, DECK + 3, c0.Z), on(c0.X, DECK + 3.2, c0.Z)), { ease = "out", fov = { 46, 41 }, roll = { 1.5, 0 }, collide = false })
	local glow = K.light(on(c0.X + 4, DECK + 6, c0.Z - 5), rgb(255, 146, 76), 0, 18) -- art: something burns close by
	K.over(7, 7.95, function(k)
		if glow then
			glow.Brightness = 1.7 + 0.4 * sin(k * 40)
		end
	end)
	P:at(PEEK, function()
		api.sound("wood.smack", on(c0.X, DECK + 2, c0.Z), { volume = 0.8 })
	end)
	P.grade = function(t: number)
		local fire = if t > 3.62 and t < 4.3 then 0.7 elseif t >= 4.3 and t < 5.85 then 0.5 elseif t >= 5.85 then 0.35 else 0
		local flash = if t >= BLAST and t < BLAST + 0.25 then 0.18 * (1 - (t - BLAST) / 0.25) else 0
		return { sat = -0.12 + 0.2 * fire, con = 0.08, bri = flash, tint = rgb(238, 236, 240):Lerp(rgb(255, 226, 204), fire) } -- art: grey, then the fire in it
	end
	P.handBack = { face = keel + V(0, DECK, -200) }
	return true
end

-- ── ACT TWO: THE GREY ─────────────────────────────────────────────────────────────────
-- A PONY, as he is on Jeju: small, round, grey as a cloud, a halter of orange rope. Built of the same soft
-- pieces as the film's birds. place(cf, step, pace, t): cf is the ground under him, he looks along -Z; step runs on
-- as he walks, pace 0 (stands) to 1; t is the clock (his ears, his tail). Also client/JejuWorld's, in the game
local COAT, MANE, HOOF, ROPE = rgb(172, 176, 188), rgb(238, 238, 242), rgb(62, 58, 62), rgb(232, 128, 52) -- art: the pony, and his rope
function Film.pony(K: any, scale: number?): any
	local far = F(0, -900, 0)
	local S0 = scale or 0.86
	local set: { any } = {}
	local function s_(x: number, y: number, z: number): CFrame
		return F(x * S0, y * S0, z * S0)
	end
	local function add(group: string, size: Vector3, off: CFrame, color: Color3): any
		local q = { p = K.egg(size * S0, far, color, M.SmoothPlastic), off = (off - off.Position) + off.Position * S0, group = group }
		table.insert(set, q)
		return q
	end
	add("body", V(2.35, 2.3, 4.6), F(0, 3.35, 0), COAT)
	add("body", V(2.05, 2.5, 2.2), F(0, 3.45, -1.5), COAT)
	add("body", V(2.45, 2.45, 2.5), F(0, 3.5, 1.4), COAT)
	add("body", V(1.7, 1.3, 2.9), F(0, 2.72, 0.1), COAT:Lerp(WHITE, 0.3)) -- (his belly, paler)
	for i = 1, 6 do -- (dapples)
		add("body", V(0.42, 0.42, 0.5), F(if i % 2 == 0 then 1.1 else -1.1, 3.5 + 0.26 * (i % 3), 0.2 + i * 0.34), COAT:Lerp(WHITE, 0.45))
	end
	add("neck", V(1.25, 2.7, 1.9), F(0, 0.95, -0.1), COAT)
	add("neck", V(1.1, 1.9, 1.4), F(0, 1.75, -0.2), COAT)
	for i = 0, 5 do
		add("neck", V(0.5, 1.25, 1), F(0.16 * (i % 2) - 0.08, 2.5 - i * 0.5, 0.78 - 0.02 * i) * A(0.35, 0, 0.12 * (i % 2)), MANE)
	end
	-- (the mane falls to one side)
	for i = 0, 3 do
		add("neck", V(0.35, 1.5, 0.75), F(0.62, 1.95 - i * 0.5, 0.4) * A(0.2, 0, 0.18), MANE)
	end
	add("head", V(1.3, 1.5, 1.7), F(0, 0, -0.3), COAT)
	add("head", V(1.05, 1.1, 1.9), F(0, -0.22, -1.15), COAT)
	add("head", V(1, 0.92, 0.85), F(0, -0.34, -1.95), rgb(128, 122, 132)) -- art: his soft nose
	add("head", V(0.62, 1.2, 0.5), F(0.06, 0.38, -0.98) * A(-0.95, 0, 0.1), MANE)
	add("head", V(0.5, 1, 0.5), F(-0.18, 0.5, -0.8) * A(-0.8, 0, -0.2), MANE)
	for s = -1, 1, 2 do
		add("head", V(0.24, 0.42, 0.42), F(s * 0.59, 0.12, -0.78), rgb(24, 20, 26)) -- art: an eye
		add("head", V(0.1, 0.15, 0.15), F(s * 0.69, 0.2, -0.86), WHITE)
		add("head", V(0.16, 0.2, 0.16), F(s * 0.27, -0.24, -2.33), rgb(74, 66, 78)) -- art: a nostril
		add("head", V(0.14, 0.18, 1.5), F(s * 0.56, 0.02, -0.75) * A(-0.16, 0, 0), ROPE)
	end
	add("head", V(1.16, 1.2, 0.2), F(0, -0.24, -1.4), ROPE)
	for s = -1, 1, 2 do
		add(if s == 1 then "earR" else "earL", V(0.42, 1.05, 0.28), F(0, 0.42, 0), COAT)
		add(if s == 1 then "earR" else "earL", V(0.24, 0.7, 0.14), F(0, 0.4, -0.11), rgb(206, 168, 172)) -- art: inside his ear
	end
	for i = 0, 2 do
		add("tail", V(0.62 - 0.08 * i, 1.4, 0.62 - 0.08 * i), F(0, -0.35 - 0.85 * i, 0.32 + 0.14 * i) * A(-0.3 + 0.12 * i, 0, 0), MANE)
	end
	local legs = { { -0.62, -1.55, 0 }, { 0.62, -1.55, pi }, { -0.68, 1.6, pi }, { 0.68, 1.6, 0 } }
	for i in legs do
		add("up" .. i, V(0.86, 1.9, 1.05), F(0, -0.55, 0), COAT)
		add("low" .. i, V(0.44, 1.5, 0.5), F(0, -0.55, 0), COAT:Lerp(HOOF, 0.35))
		add("low" .. i, V(0.6, 0.5, 0.66), F(0, -1.28, -0.04), HOOF)
	end
	local me: any = { parts = set, head = far }
	function me.place(ground: CFrame, step: number, pace: number, t: number, shy: number?)
		local fear = shy or 0
		local base = ground * F(0, 0.12 * math.abs(sin(step)) * pace, 0) * A(0.02 * sin(step * 2) * pace, 0, 0.03 * sin(step) * pace)
		local at: { [string]: CFrame } = { body = base }
		local neck = base * s_(0, 3.9, -2) * A(rad(-46 + 18 * fear) + 0.06 * sin(step * 2) * pace + 0.03 * sin(t * 1.3), 0.1 * sin(t * 0.7) * (1 - pace), 0)
		at.neck = neck
		-- (the head hangs level, and nods as he walks)
		local head = neck * s_(0, 2.35, -0.25) * A(rad(22 - 10 * fear) + 0.1 * sin(step * 2 + 0.6) * pace + 0.05 * sin(t * 0.9), 0.14 * sin(t * 0.5 + 1), 0.04 * sin(t * 0.8))
		at.head = head
		me.head = head
		for s = -1, 1, 2 do
			at[if s == 1 then "earR" else "earL"] = head * s_(s * 0.4, 0.58, -0.1) * A(rad(-4) + fear * 0.5 + 0.18 * max(0, sin(t * 2.1 + s)) ^ 6, 0, s * -0.2)
		end
		at.tail = base * s_(0, 4.1, 2.5) * A(0.1, 0, 0.16 * sin(t * 1.9) + 0.1 * sin(step) * pace)
		for i, q in legs do
			local swing = sin(step + q[3]) * 0.52 * pace
			local bend = max(0, cos(step + q[3])) * 0.75 * pace
			local up = base * s_(q[1], 2.6, q[2]) * A(swing, 0, 0)
			at["up" .. i] = up
			at["low" .. i] = up * s_(0, -1.08, 0) * A((if i <= 2 then -bend else bend) * 0.8, 0, 0)
		end
		for _, q in set do
			q.p.CFrame = at[q.group] * q.off
		end
	end
	return me
end
-- the ash as it hangs in the air round your eye (client/JejuWorld)
Film.ash = ash

-- a wall of it that comes down the mountain and rolls over everything. front(t): how far south its foot has come (z).
-- Deep in it, big dark folds that let nothing through; over them the billows that boil up out of its face, pale where
-- the sky still gets at them; along its top and its foot only veils, so it has no edge against the sky or a wall
local GREY, SKYLIT = rgb(128, 121, 120), rgb(176, 170, 168) -- art: the ash cloud, and where the sky still gets at it
local function wall(K: any, origin: Vector3, half: number, front: (number) -> number, floor: number, until_: number)
	local list = {}
	local function add(q: any)
		table.insert(list, q)
	end
	local big = if K.low then 1.5 else 1
	for i = 1, K.many(33, 12) do
		local row = i % 3
		local s = (74 + 34 * hash(i, 401)) * big
		add({ s = s, x = ((i - 0.5) / K.many(33, 12) - 0.5) * 2 * half, y = s * 0.24 + row * 21, back = 26 + 13 * row, thick = 0.96, still = true, seed = hash(i, 402) * 6,
			set = puff(K, SMOKE:Lerp(GREY, 0.3 + 0.2 * row + 0.2 * hash(i, 403)), 6) })
	end
	for i = 1, K.many(40, 12) do
		local s = (30 + 36 * hash(i, 404)) * big
		local h = hash(i, 405)
		local q = { s = s, x = (hash(i, 406) - 0.5) * 2 * half, y = s * 0.2 + 60 * h, back = 4 + 15 * h, thick = 0.66, seed = hash(i, 407) * 6, pace = 0.4 + 0.3 * hash(i, 408),
			set = puff(K, SMOKE:Lerp(GREY, 0.6):Lerp(SKYLIT, clamp01(0.1 + 0.62 * h + 0.3 * hash(i, 409))), 6) }
		-- (its own shadow under it: that is what makes it round)
		if not K.low then
			local under = table.clone(q)
			under.set, under.y, under.x, under.s, under.back = puff(K, SMOKE:Lerp(GREY, 0.16), 4), q.y - s * 0.22, q.x + s * 0.16, s * 1.12, q.back + 3
			add(under)
		end
		add(q)
	end
	for i = 1, K.many(16, 6) do
		local s = (66 + 34 * hash(i, 410)) * big
		add({ s = s, x = ((i - 0.5) / K.many(16, 6) - 0.5) * 2.1 * half, y = 74 + 22 * hash(i, 411), back = 34, thick = 0.4, still = true, seed = hash(i, 412) * 6,
			set = puff(K, GREY:Lerp(SKYLIT, 0.5 + 0.4 * hash(i, 413)), 4) })
	end
	-- (what runs ahead of it, low over the ground, and thins out)
	for i = 1, K.many(26, 9) do
		local s = (15 + 13 * hash(i, 414)) * big
		add({ s = s, x = (hash(i, 415) - 0.5) * 1.5 * half, y = s * 0.24, back = 0, ahead = 26, thick = 0.5, seed = hash(i, 416) * 6, pace = 0.8 + 0.4 * hash(i, 417),
			set = puff(K, GREY:Lerp(SKYLIT, 0.7 * hash(i, 418)), 5) })
	end
	local gone = false
	K.every(function(t: number)
		if gone then
			return
		end
		gone = t > until_
		local z0 = front(t)
		for _, q in list do
			if gone then
				q.set(origin, 1, 0, 0)
			else
				local bow = 16 * (q.x / half) ^ 2
				local x, y, z, s, k = q.x, q.y, z0 - q.back - bow, q.s, q.thick
				if q.still then
					x += 4 * sin(t * 0.8 + q.seed)
					s *= 1 + 0.05 * sin(t * 1.3 + q.seed)
				else
					-- (each one boils up, opens, and is rolled under by the next)
					local u = (t * q.pace + q.seed) % 1
					k *= sin(u * pi) ^ 0.7
					s *= 0.6 + 0.7 * u
					y += 14 * (u - 0.4)
					z += if q.ahead then q.ahead * u else 11 * sin(u * pi * 0.8)
				end
				q.set(origin + V(x, floor + y, z), s, k, q.seed + t * (if q.still then 0.08 else 0.5) * (if q.seed > 3 then 1 else -1))
			end
		end
	end)
end
-- the last of it before it has you: dark, and grains that fly past your face
local function grains(K: any, from: number, to: number)
	local lens = game:GetService("Workspace").CurrentCamera
	for i = 1, K.many(150, 44) do
		local s = 0.035 + 0.06 * hash(i, 431)
		local q = K.egg(V(s, s, s * 9), F(0, -900, 0), if i % 6 == 0 then EMBER else ASH:Lerp(WHITE, 0.5 * hash(i, 432)), M.SmoothPlastic, 0.1)
		if i % 6 == 0 then
			q.Material = M.Neon
		end
		local x, y, pace, u0 = (hash(i, 433) - 0.5) * 22, (hash(i, 434) - 0.5) * 13, 1.5 + 1.2 * hash(i, 435), hash(i, 436)
		K.every(function(t: number)
			if t < from + 0.25 * u0 or t > to then
				q.CFrame = F(0, -900, 0)
				return
			end
			local u = (t * pace + u0) % 1
			q.CFrame = lens.CFrame * F(x * (1.4 - 0.5 * u), y * (1.4 - 0.5 * u) + 0.4 * sin(t * 9 + i), -46 + 44 * u) * A(0.1 * sin(i), 0.12 * sin(i * 2), 0)
		end)
	end
end
-- what hangs in the air once it is there: soft smoke that drifts past your eye
local function murk(K: any, at: () -> CFrame, from: number)
	local Pieces = X.client("FxPieces")
	for i = 1, K.many(8, 3) do
		local host = K.part(V(16, 9, 16), F(0, -900, 0), GREY, M.SmoothPlastic, 1)
		host.Name = "Soft"
		pcall(function()
			Pieces.fog({ low = K.low }, host, GREY, 10, { thick = 0.34, rate = 7 })
		end)
		K.every(function(t: number)
			if t >= from then
				host.CFrame = at() * F((hash(i, 421) - 0.5) * 44, (hash(i, 422) - 0.4) * 12, -16 - 26 * hash(i, 423))
			end
		end)
	end
end

Film.GREY = 7.9
function Film.grey(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC.jeju
	local origin = v3(d.origin)
	local village = X.island("jeju", "Village")
	if not (K and T and origin and village and #village:GetDescendants() > 60) then
		return false
	end
	local FLOOR = 10 -- (the village's ground, from the island's middle)
	K.look(origin + V(0, FLOOR, 590), origin.Y + FLOOR)
	local others = X.hideReal(K, S, origin + V(0, FLOOR, 590), 170)
	local function at(x: number, y: number, z: number): Vector3
		return origin + V(x, FLOOR + y, z)
	end
	local function ground(x: number, z: number, most: number?): number
		local top = origin + V(x, most or 60, z)
		local ok, deep = pcall(api.probe, top, UP * -1, 80)
		return if ok and deep < 79 then top.Y - deep else origin.Y + FLOOR
	end

	-- the cloud: down off the mountain, over the harbour's grandfather, down the steps, and past you
	local CUT1, CUT2, CUT3 = 2.75, 4.5, 6
	local function front(t: number): number
		if t < CUT1 then
			return 330 + 190 * (t / CUT1) ^ 1.25
		end
		return 520 + 62 * clamp01((t - CUT1) / (CUT2 - CUT1)) ^ 1.2
	end
	wall(K, origin, 230, front, FLOOR + 4, CUT2)
	grains(K, CUT2 - 0.85, CUT2)
	-- lamps of the village: each goes out as it gets there
	for i, q in { { -52, 636, 9 }, { 66, 622, 9 }, { 92, 548, 10 }, { -90, 552, 10 }, { 48, 527, 10 }, { -46, 515, 10 }, { -15, 618, 12 }, { 16, 584, 12 } } do
		local glow = puff(K, rgb(255, 206, 128), 3, "glow") -- art: a lit window
		local l = if i % 2 == 0 and not K.low then K.light(at(q[1], q[3], q[2] + 4), rgb(255, 196, 112), 1.5, 30) else nil -- art: its light
		K.every(function(t: number)
			local out = front(t) > q[2] + 6
			glow(at(q[1], q[3] - 2, q[2]), 6.5, if out then 0 else 0.5, 0)
			if l then
				l.Brightness = if out then 0 else 1.4 + 0.1 * sin(t * 13 + i)
			end
		end)
	end
	local lens = game:GetService("Workspace").CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 20
	end, V(48, 36, 48), 150, 44)
	murk(K, function()
		return lens.CFrame
	end, CUT1)

	-- who runs from it, down the village's street
	local runners = {}
	local function runs(a: any, x: number, z: number, to: number, mood: string)
		if not a then
			return nil
		end
		a:place(F(V(at(x, 0, z).X, ground(x, z), at(x, 0, z).Z)) * A(0, pi, 0))
		a:mood(mood)
		table.insert(runners, { a = a, x = x, z = z, to = to })
		return a
	end
	local me = runs(K.double(S.char, F(origin)), -1.5, 572, 603, "resolute")
	local ko = runs(K.cast_(T, "ko", F(origin)), 4.6, 568, 599, "afraid")
	local pil = runs(X.stranger(K, S, "picker1", F(origin)), -6.6, 566, 596, "afraid")
	if not K.low then
		runs(X.stranger(K, S, "picker2", F(origin), 0.8), 1.9, 577, 611, "afraid")
	end
	for i, ch in others do
		if i > (if K.low then 1 else 2) then
			break
		end
		runs(K.double(ch, F(origin)), if i == 1 then 9 else -11, 563, 592, "resolute")
	end
	if not (me and ko) then
		return false
	end
	-- the nurse, by a bed that should have somebody in it; and the girl, out there
	local bedAt = F(V(at(44, 0, 0).X, ground(44, 604), origin.Z + 604))
	local yuna = K.cast_(T, "yuna", bedAt * F(-2.5, 0, 0.3) * A(0, rad(-72), 0))
	local q0 = T.grey.girl
	local WAY = V(q0[1], 0, q0[2]) -- (where the crew finds her afterwards)
	local told = v3(d.girl)
	local gy = if told then told.Y else ground(WAY.X, WAY.Z, 34)
	-- (they look where nothing stands in the lens's way)
	local mid, best, face = V(origin.X + WAY.X, gy, origin.Z + WAY.Z), 0, 0
	for i = 0, 15 do
		local a = i / 16 * pi * 2
		local open = 40
		for _, off in { -0.42, -0.2, 0.1 } do
			local ok, deep = pcall(api.probe, mid + UP * 3.4, (F() * A(0, a - off, 0)).LookVector, 40)
			open = min(open, if ok then deep else 0)
		end
		if open > best + 1 then
			best, face = open, a
		end
	end
	local spot = F(mid) * A(0, face, 0)
	local girl = K.cast_(T, "boram", spot * F(-2, 0, -1.4) * A(0, rad(28), 0))
	if girl then
		girl:snap("huddle")
		girl:mood("afraid")
	end
	local pony = Film.pony(K)
	local rope = {}
	for i = 1, 2 do
		rope[i] = K.part(V(0.1, 0.1, 1), F(0, -900, 0), ROPE, M.Fabric)
	end
	K.every(function(t: number)
		local k = clamp01((t - CUT3 - 1.1) / 0.3)
		pony.place(spot * F(1.5, 0, 1.2) * A(0, rad(34 - 20 * k), 0), 0, 0, t, 0.25 + 0.75 * k)
		-- (his rope, from the halter to her hands)
		local a, b = (pony.head * F(-0.4, -0.7, -1.1)).Position, (spot * F(-1.5, 2.3, -2.2)).Position
		local mid = (a + b) / 2 - UP * 0.5
		for i, q in { { a, mid }, { mid, b } } do
			rope[i].Size = V(0.1, 0.1, (q[2] - q[1]).Magnitude + 0.05)
			rope[i].CFrame = CFrame.lookAt((q[1] + q[2]) / 2, q[2])
		end
	end)

	local Moods = X.shared("Hunter", "WorldMoods")
	local clear, thick = Moods and Moods.outdoor("jeju", 13, "clear", nil), Moods and Moods.outdoor("jeju", 14, "clear", "grey")
	if clear then
		-- (it dims what is behind it before it is here)
		clear = table.clone(clear)
		clear.air = table.clone(clear.air)
		clear.air.density, clear.air.haze, clear.air.color = 0.4, 2, rgb(186, 194, 204) -- art: the air before it
	end
	local set = K.mood(clear)
	-- (it thickens as it comes: from the street on nothing has an edge any more)
	local function air(density: number): any
		local m = table.clone(thick)
		m.air = table.clone(thick.air)
		m.air.density, m.air.haze = density, 10
		return m
	end
	P:at(CUT1 - 0.02, function()
		if set and thick then
			set(air(0.8))
		end
	end)
	for i = 0, 5 do
		P:at(CUT2 - 0.62 + 0.12 * i, function()
			if set and thick then
				set(air(0.84 + 0.032 * i))
			end
		end)
	end

	-- 1. over the harbour: the mountain is gone. What took it comes down the steps
	P:shot(CUT1, api.MOVES.dolly(at(34, 31, 716), at(18, 17, 690), at(-6, 24, 470), at(-2, 15, 520)), { ease = "inOut", fov = { 48, 56 }, roll = { -1.5, 1 }, collide = false })
	P:at(0.05, function()
		api.sound("earth.rumble", at(0, 20, 480), { volume = 1, range = 500, pitch = 0.7 })
	end)
	P:at(0.9, function()
		api.card(P.words)
		api.sound("cine.gong", at(0, 10, 640), { volume = 0.55, pitch = 0.65 })
	end)
	P:at(2.2, function()
		api.sound("cine.whomp", at(0, 10, 600), { volume = 0.8, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.4)
	end)

	-- 2. in the street: they run for it, and it is faster
	for _, r in runners do
		r.a.wasAt = nil
	end
	P:at(CUT1 - 0.03, function()
		for _, r in runners do
			local x, z = r.x, r.to
			r.a:walk(V(at(x, 0, 0).X, ground(x, z), origin.Z + z), CUT2 - CUT1 + 0.1, { run = true, ease = "linear", over = { root = { 20, 0, 0 }, neck = { -12, 0, 0 } } })
		end
		api.sound("amb.wind", at(0, 6, 590), { volume = 1, pitch = 0.6 })
	end)
	local b1, b2 = at(4.4, 2.6, 590), at(2.6, 3.2, 622)
	P:shot(CUT2 - CUT1, function(k: number)
		local eye = b1:Lerp(b2, k) + V(0.12 * sin(k * 31), 0.16 * sin(k * 43), 0)
		return eye, at(-0.4, 5, lerp(566, 600, k)) + V(0, 1.6 * k, 0)
	end, { ease = "linear", fov = { 62, 58 }, roll = { 3, -3 }, collide = false })
	P:at(CUT2 - 0.35, function()
		api.call("CombatFx", "shake", 0.7)
	end)

	-- 3. a bed, a lamp, a piece of paper
	local wood, cloth = rgb(142, 108, 76), rgb(222, 226, 224) -- art: a relief bed
	for sx = -1, 1, 2 do
		K.part(V(0.35, 0.35, 7), bedAt * F(sx * 1.6, 1.7, 0), wood, M.Wood)
		for sz = -1, 1, 2 do
			K.part(V(0.35, 1.8, 0.35), bedAt * F(sx * 1.6, 0.9, sz * 3.2), wood, M.Wood)
		end
	end
	K.part(V(3.1, 0.5, 6.7), bedAt * F(0, 1.95, 0), cloth, M.Fabric)
	K.egg(V(2.6, 0.9, 1.5), bedAt * F(0, 2.45, -2.4), WHITE, M.Fabric)
	K.egg(V(3.5, 1.1, 3.2), bedAt * F(0.4, 2.2, 1.7) * A(0, 0.3, 0.1), rgb(92, 128, 150), M.Fabric) -- art: a blanket thrown back
	X.lampFor(K, (bedAt * F(3.4, 0, -2.2)).Position)
	local note = K.part(V(1.5, 0.04, 1.1), bedAt * F(0.1, 2.93, -2.2) * A(0.12, 0.3, 0), rgb(250, 244, 226), M.SmoothPlastic) -- art: a page out of a school book
	do
		local g = Instance.new("SurfaceGui")
		g.Face, g.CanvasSize, g.LightInfluence = Enum.NormalId.Top, Vector2.new(300, 220), 1
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3 = UDim2.fromScale(0.9, 0.86), 1, "Gone to get\nCloud. Sorry.\nBoram", true, rgb(58, 62, 96) -- art: a pencil
		l.Position = UDim2.fromScale(0.05, 0.07)
		pcall(function()
			l.FontFace = (require((script.Parent :: any).UI.Theme) :: any).fonts.uiMedium
		end)
		l.Parent = g
		g.Parent = note
	end
	if yuna then
		yuna:snap("bend")
		yuna:mood("afraid")
		P:at(CUT2 + 0.75, function()
			yuna:pose("back", 8)
			yuna:look(at(300, 6, 560))
		end)
	end
	local bed = bedAt.Position
	P:shot(CUT3 - CUT2, api.MOVES.dolly(bed + V(1.6, 5.4, 1.2), bed + V(3.6, 6, 4.4), bed + V(0, 2.9, -2.2), bed + V(-1.6, 4.3, -1)), { ease = "inOut", fov = { 36, 48 }, roll = { -2, 0 }, collide = false })
	P:at(CUT2 + 0.12, function()
		api.sound("cine.shimmer", bed, { volume = 0.35, pitch = 0.7 })
	end)

	-- 4. two of them, one small lamp, and it isn't the only light
	local lamp = X.lit(K, V(0.7, 0.95, 0.7), spot * F(-2.7, 1.2, -2.3), rgb(255, 206, 124)) -- art: a child's lantern
	K.egg(V(0.9, 0.24, 0.9), spot * F(-2.7, 0.62, -2.3), HOOF, M.Metal)
	K.egg(V(0.8, 0.3, 0.8), spot * F(-2.7, 1.8, -2.3), HOOF, M.Metal)
	local near = K.light((spot * F(-2.4, 3, -3.6)).Position, rgb(255, 190, 110), 0, 22) -- art: its light on them
	K.every(function(t: number)
		if near then
			near.Brightness = if t > CUT3 then 1.5 + 0.2 * sin(t * 13) else 0
		end
		lamp.Transparency = 0.05 + 0.08 * sin(t * 17)
	end)
	-- (its breath, and two eyes that open; then two more)
	for i, q in { { 7.5, 4.6, 24, 0 }, { -9, 5.4, 30, 0.45 } } do
		if not (K.low and i == 2) then
			for s = -1, 1, 2 do
				local eye = X.lit(K, V(0.95, 0.5, 0.5), spot * F(q[1] + s * 0.95, q[2], q[3]) * A(0, 0, s * 0.35), rgb(255, 142, 52), 1) -- art: something that burns inside
				K.every(function(t: number)
					local k = clamp01((t - CUT3 - 0.95 - q[4]) / 0.16)
					eye.Transparency = 1 - k
					eye.Size = V(0.95, 0.06 + 0.5 * k, 0.5) * 1.3
				end)
			end
			-- (what they belong to: shoulders, a head held low between them, two ears)
			for _, w in { { V(7.5, 6.4, 7), V(0, -0.6, 4.6), 0 }, { V(3.8, 3.6, 4), V(0, 0, 1.6), 0 }, { V(0.9, 2.4, 0.9), V(-1.25, 1.9, 1.7), 0.35 }, { V(0.9, 2.4, 0.9), V(1.25, 1.9, 1.7), -0.35 }, { V(1.5, 5, 1.6), V(-2.2, -4, 3.4), 0 }, { V(1.5, 5, 1.6), V(2.2, -4, 3.4), 0 } } do
				local dark = K.egg(w[1], spot * F(V(q[1], q[2], q[3]) + w[2]) * A(0, 0, w[3]), rgb(66, 58, 58), M.SmoothPlastic, 1) -- art: a shape in the ash
				K.over(CUT3 + 0.75 + q[4], CUT3 + 1.35 + q[4], function(k)
					dark.Transparency = 1 - 0.62 * k
				end)
			end
		end
	end
	local g1, g2 = spot * F(-6.4, 4.4, -14.6), spot * F(-4.2, 4.3, -11)
	P:shot(Film.GREY - CUT3, api.MOVES.dolly(g1.Position, g2.Position, (spot * F(0.3, 3.9, 0)).Position, (spot * F(0.9, 4, 0)).Position), { ease = "out", fov = { 42, 40 }, roll = { 1, -1.5 }, collide = false })
	P:at(CUT3 + 0.2, function()
		api.sound("amb.wind", spot.Position, { volume = 0.7, pitch = 0.5 })
	end)
	P:at(CUT3 + 1, function()
		api.sound("dragon.growl", (spot * F(7, 3, 22)).Position, { volume = 0.7, pitch = 0.9 })
		if girl then
			girl:pose("back", 10)
			girl:mood("surprised")
		end
	end)
	P.grade = function(t: number)
		local k = if t < CUT1 then 0.3 * clamp01((t - 1.2) / 1.4) elseif t < CUT2 then 0.3 + 0.5 * clamp01((t - CUT1) / 1.6) else 0.6
		-- (and at the end of the street the light goes)
		local dark = if t < CUT2 then clamp01((t - CUT2 + 0.62) / 0.58) ^ 1.4 else clamp01(1 - (t - CUT2) / 0.3)
		return { sat = -0.4 * k, con = 0.05, bri = -0.1 * dark, tint = rgb(255, 250, 244):Lerp(rgb(236, 226, 220), k):Lerp(rgb(66, 58, 58), 0.94 * dark) } -- art: the colour goes out of it
	end
	P.handBack = { keep = true }
	return true
end

-- ── ACT THREE: THE SIXTH GRANDFATHER ──────────────────────────────────────────────────
-- HE HIMSELF: a stone grandfather, half carved: one side of him is finished, the other is still the rock he was cut
-- from. `h`: how tall. place(ground, o): the ground under him, he looks along -Z. o: step (runs on as he walks: he goes
-- from one edge of his foot to the other), pace 0..1, hold 0..1 (both hands up before him), awake 0..1, t
local BASALT, PALE, DARK = rgb(98, 100, 108), rgb(150, 152, 160), rgb(58, 60, 68) -- art: black stone, fresh cuts, its shadows
local GLOW = rgb(255, 196, 104) -- art: what wakes in him
function Film.sixth(K: any, h: number, few: boolean?): any
	local far = F(0, -900, 0)
	local me: any = { parts = {}, eyes = {}, h = h }
	-- (few: a small one of him, client/SmallFriend. Fresh cut, so lighter, and nothing of him unfinished)
	local BASALT, DARK = if few then rgb(134, 136, 144) else BASALT, if few then rgb(84, 86, 96) else DARK -- art: stone just cut
	local function add(size: Vector3, off: CFrame, color: Color3, o: any?): any
		o = o or {}
		local q
		if o.egg then
			q = K.egg(size * h, far, color, o.mat or M.Slate)
		else
			q = K.part(size * h, far, color, o.mat or M.Slate)
			if o.drum then
				q.Shape = Enum.PartType.Cylinder
			end
		end
		q.CastShadow = size.X * h > 4
		local one = { p = q, off = (off - off.Position) + off.Position * h, group = o.group or "body" }
		table.insert(me.parts, one)
		return q
	end
	local UPRIGHT = A(0, 0, pi / 2)
	-- the body: a column that narrows upward, rounded at the front
	add(V(0.42, 0.56, 0.32), F(0, 0.28, 0), BASALT)
	add(V(0.44, 0.6, 0.4), F(0, 0.3, 0), BASALT, { egg = true })
	add(V(0.5, 0.13, 0.36), F(0, 0.5, 0), BASALT:Lerp(DARK, 0.3))
	add(V(0.47, 0.08, 0.4), F(0, 0.04, 0), DARK)
	-- the head, the round hat
	add(V(0.35, 0.32, 0.3), F(0, 0.7, 0), BASALT:Lerp(WHITE, 0.05))
	add(V(0.38, 0.36, 0.36), F(0, 0.7, -0.01), BASALT:Lerp(WHITE, 0.05), { egg = true })
	add(V(0.05, 0.54, 0.54), F(0, 0.87, 0) * UPRIGHT, DARK, { drum = true, mat = M.Basalt })
	add(V(0.1, 0.36, 0.36), F(0, 0.93, 0) * UPRIGHT, DARK, { drum = true, mat = M.Basalt })
	add(V(0.06, 0.27, 0.27), F(0, 1, 0) * UPRIGHT, DARK, { drum = true, mat = M.Basalt })
	-- the face: a long nose, wide nostrils, big round eyes under heavy lids
	add(V(0.085, 0.17, 0.09), F(0, 0.675, -0.185), BASALT:Lerp(WHITE, 0.14))
	add(V(0.14, 0.06, 0.1), F(0, 0.615, -0.19), BASALT:Lerp(WHITE, 0.14), { egg = true })
	add(V(0.2, 0.03, 0.03), F(0.01, 0.555, -0.17), DARK)
	for s = -1, 1, 2 do
		add(V(0.16, 0.14, 0.05), F(s * 0.1, 0.735, -0.158), DARK, { egg = true })
		local eye = add(V(0.115, 0.1, 0.07), F(s * 0.1, 0.735, -0.172), rgb(150, 152, 156), { egg = true }) -- art: a stone eye, asleep
		table.insert(me.eyes, eye)
		add(V(0.17, 0.035, 0.07), F(s * 0.1, 0.8, -0.17) * A(0, 0, s * -0.12), BASALT:Lerp(DARK, 0.4))
		add(V(0.06, 0.15, 0.1), F(s * 0.19, 0.7, 0.01), BASALT:Lerp(DARK, 0.2), { egg = true })
	end
	-- the side of him that was never finished: raw rock, and the pale lines where a chisel stopped
	for i, q in { { 0.2, 0.2, 0.06, 0.2, 0.26, 0.3 }, { 0.22, 0.42, 0.04, 0.17, 0.2, 0.26 }, { 0.19, 0.08, -0.04, 0.22, 0.18, 0.28 }, { 0.2, 0.62, 0.08, 0.14, 0.2, 0.2 }, { 0.17, 0.9, 0.05, 0.26, 0.14, 0.3 }, { 0.1, 0.99, 0.08, 0.2, 0.1, 0.2 } } do
		if few then
			break
		end
		add(V(q[4], q[5], q[6]), F(q[1], q[2], q[3]) * A(0.3 * i, 0.7 * i, 0.4 - 0.2 * i), BASALT:Lerp(DARK, 0.15 * (i % 3)), { mat = M.Rock })
	end
	for i = 0, if few then -1 else 5 do
		add(V(0.012, 0.11, 0.012), F(0.05 + 0.028 * i, 0.44 - 0.022 * i, -0.205 + 0.012 * i) * A(0, 0, 0.5), PALE, { mat = M.SmoothPlastic })
	end
	-- (two arms, each of two pieces and a broad hand)
	local arms = {}
	for s = -1, 1, 2 do
		arms[s] = {
			up = add(V(0.11, 0.11, 0.26), far, BASALT:Lerp(DARK, 0.25), { group = "none" }),
			low = add(V(0.1, 0.1, 0.26), far, BASALT:Lerp(DARK, 0.12), { group = "none" }),
			hand = add(V(0.17, 0.2, 0.07), far, BASALT:Lerp(WHITE, 0.08), { group = "none" }),
		}
		for f = 0, if few then -1 else 3 do
			arms[s]["f" .. f] = add(V(0.036, 0.13, 0.05), far, BASALT:Lerp(WHITE, 0.08), { group = "none" })
		end
	end
	-- (moss on him: he stood out here for a long time)
	for i, q in { { -0.14, 0.9, -0.16, 0.12 }, { -0.2, 0.56, 0.06, 0.12 }, { 0.12, 0.58, 0.14, 0.14 }, { -0.08, 1.03, 0.03, 0.12 } } do
		add(V(q[4], 0.03, q[4] * 0.9), F(q[1], q[2], q[3]), rgb(92, 116, 66), { egg = true, mat = M.Grass }) -- art: moss
	end
	function me.place(ground: CFrame, o: any)
		local pace, hold, step, t = o.pace or 0, o.hold or 0, o.step or 0, o.t or 0
		local hug = o.hug or 0 -- (both arms round something as tall as he is)
		-- (from edge to edge: the foot he turns on stays, the other comes round)
		local yaw, roll = 0.2 * sin(step) * pace, 0.075 * cos(step) * pace
		local shake = (1 - clamp01(o.wake or 1)) * 0.02 * sin(t * 47)
		local base = ground * F(0, 0.02 * h * math.abs(cos(step)) * pace, 0) * A(-0.1 * hold - 0.02 * pace, yaw, roll + shake)
		me.base = base
		for _, q in me.parts do
			if q.group == "body" then
				q.p.CFrame = base * q.off
			end
		end
		for s, a in arms do
			local sh = base * (V(s * 0.245, 0.51, 0.01) * h)
			local el = base * (V(s * 0.285, 0.34, -0.05):Lerp(V(s * 0.31, 0.5, -0.2), hold):Lerp(V(s * 0.4, 0.5, -0.27), hug) * h)
			local ha = base * (V(s * 0.09, if s == 1 then 0.27 else 0.36, -0.235):Lerp(V(s * 0.2, 0.6, -0.44), hold):Lerp(V(s * 0.19, if s == 1 then 0.46 else 0.56, -0.62), hug) * h)
			local function between(p: BasePart, from: Vector3, to: Vector3)
				p.Size = V(p.Size.X, p.Size.Y, (to - from).Magnitude + 0.06 * h)
				p.CFrame = CFrame.lookAt((from + to) / 2, to, base.UpVector)
			end
			between(a.up, sh, el)
			between(a.low, el, ha)
			-- (at rest they lie flat on his belly; up, their palms are to the fire)
			local flat = (base.Rotation + ha) * A(0, 0, s * 1.35)
			local open = (base.Rotation + ha) * A(-0.12, 0, s * -0.1)
			local palm = flat:Lerp(open, hold):Lerp((base.Rotation + ha) * A(0, s * -0.5, s * 1.35), hug)
			a.hand.CFrame = palm
			for f = 0, if few then -1 else 3 do
				a["f" .. f].CFrame = palm * F((f - 1.5) * 0.043 * h, 0.15 * h - (if f % 3 == 0 then 0.015 * h else 0), 0)
			end
			a.at = ha
		end
		me.palms = (arms[-1].at + arms[1].at) / 2
		local awake = o.awake or 0
		for _, e in me.eyes do
			e.Color = rgb(150, 152, 156):Lerp(GLOW, awake) -- art: a stone eye, opening
			e.Material = if awake > 0.5 then M.Neon else M.Slate
		end
	end
	return me
end

-- FIRE DOWN THE STAIR. at(s): the place on the stair s studs up it (looking up it). It comes from `from` down to `to`,
-- `speed` studs a second, from t0 on. For `warn` seconds before it, embers show where it will run. Returns step(t), which
-- says false once nothing of it is left. Also client/JejuWorld's, in the game
function Film.river(K: any, at: (number) -> CFrame, o: any): (number) -> boolean
	local far = F(0, -900, 0)
	local gap, wide0 = o.gap or 7, o.wide or 11
	local list = {}
	for i = 0, max(1, math.ceil((o.from - o.to) / gap)) do
		local s = o.from - i * gap
		if s >= o.to - 1 then
			local lift = V(0, 1.1, 0)
			local a, b = at(min(o.from, s + gap * 1.15)).Position + lift, at(max(0, s - gap * 1.15)).Position + lift
			table.insert(list, { s = s, a = a, b = b, w = wide0 * (1.5 + 0.5 * hash(i, 503)), glow = band(K, EMBER), heart = if K.low then nil else band(K, HOT), i = i })
		end
	end
	-- its front: fire that stands up out of it and is torn back, in the game's own flames
	local head = {}
	for i = 1, if K.low then 5 else 14 do
		head[i] = { set = puff(K, HOT:Lerp(EMBER, 0.7 * hash(i, 514)), 1, if i % 3 == 0 then "core" else "fire"), x = (hash(i, 511) - 0.5) * wide0, s = 6 + 5 * hash(i, 512), u = hash(i, 513) }
	end
	-- (tongues of it, that stand up out of the front and lean back the way it came)
	local tongue = {}
	for i = 1, if K.low then 6 else 16 do
		tongue[i] = { set = band(K, if i % 3 == 0 then rgb(255, 214, 128) else HOT:Lerp(EMBER, hash(i, 531)), 0.12), x = ((i - 0.5) / (if K.low then 6 else 16) - 0.5) * wide0, tall = 5 + 5 * hash(i, 532), back = 5 * hash(i, 533) } -- art: the heat in its middle
	end
	local smoke = {}
	for i = 1, if K.low then 2 else 6 do
		smoke[i] = { set = puff(K, SMOKE:Lerp(ASH, 0.15 * hash(i, 516)), 0), u = hash(i, 517), x = (hash(i, 518) - 0.5) * wide0 }
	end
	local host = K.egg(V(1, 1, 1), far, HOT, M.SmoothPlastic, 1)
	host.Name = "FireHead"
	local flames = {}
	pcall(function()
		for i, w in { { "fire_main", HOT, EMBER, 5, 70, 0.55, 1 }, { "fire_sparks_main", EMBER, HOT, 0.4, 40, 1, 1 } } do
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Color = "rbxasset://textures/particles/" .. w[1] .. ".dds", ColorSequence.new(w[2], w[3])
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, w[4] * 0.5), NumberSequenceKeypoint.new(0.4, w[4]), NumberSequenceKeypoint.new(1, w[4] * 0.3) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Rate, e.Lifetime, e.Speed = if K.low then w[5] / 3 else w[5], NumberRange.new(w[6] * 0.6, w[6]), NumberRange.new(6, 15)
			e.EmissionDirection, e.SpreadAngle, e.LightEmission = Enum.NormalId.Top, Vector2.new(24, 24), w[7]
			e.Rotation, e.RotSpeed, e.Enabled = NumberRange.new(0, 360), NumberRange.new(-80, 80), false
			e.Parent = host
			flames[i] = e
		end
	end)
	local over = o.t0 + (o.from - o.to) / o.speed
	local lens = game:GetService("Workspace").CurrentCamera
	return function(t: number): boolean
		local front = o.from - max(0, t - o.t0) * o.speed
		local stood = if o.stops then 1.1 else 0.1
		local runs = t >= o.t0 and t <= over + stood
		host.Size = V(wide0 * 0.8, 1, 5)
		host.CFrame = if runs then at(max(front, o.to)) * F(0, 1, 0) else far
		-- (right before the lens a flame is only a blot: there the tongues do it alone)
		local far_ = runs and (host.CFrame.Position - lens.CFrame.Position).Magnitude > 46
		for i, e in flames do
			e.Enabled = runs and (i == 2 or far_)
		end
		for _, q in list do
			local since = t - (o.t0 + (o.from - q.s) / o.speed)
			if since < 0 then
				-- (embers in the steps: they run ahead of it)
				local warn = if (o.warn or 0) > 0 then clamp01((t - (o.t0 - o.warn)) / 0.5) else 0
				q.glow(q.a, q.b, q.w * 0.62, warn * (0.22 + 0.4 * (0.5 + 0.5 * sin(t * 7 + q.s * 0.12)) ^ 2), HOT)
				if q.heart then
					q.heart()
				end
			else
				-- (it runs over them, sinks, goes red, and is gone)
				local k = clamp01(since / 3.2)
				local live = 0.9 + 0.1 * sin(t * 15 + q.i * 2)
				q.glow(q.a, q.b, q.w, (1 - k) ^ 0.8 * live, HOT:Lerp(rgb(190, 46, 26), clamp01(k * 1.6))) -- art: it cools
				if q.heart then
					q.heart(q.a, q.b, q.w * 0.55, clamp01(1 - k * 1.9) * live, rgb(255, 214, 128):Lerp(EMBER, clamp01(k * 2.4))) -- art: the heat in its middle
				end
			end
		end
		for i, q in head do
			local u = (q.u + t * 2.1) % 1
			local s = max(front, o.to) + 7 * u
			local rise = if t > over then 9 * u else 3.5 * u
			local side = if t > over then q.x * (1 + 0.6 * u) else q.x
			local p = (at(s) * F(side, 1.6 + rise, 0)).Position
			-- (close to the lens one of them by itself is a disc in the sky: it thins out)
			local near = clamp01(((p - lens.CFrame.Position).Magnitude - 16) / 26)
			q.set(p, q.s * (0.75 + 0.3 * u), if runs then sin(u * pi) ^ 0.6 * 0.6 * near else 0, i + t * (if i % 2 == 0 then 2 else -2))
		end
		for i, q in tongue do
			if runs then
				local lick = 0.72 + 0.28 * sin(t * (11 + 3 * hash(i, 534)) + i * 2.3)
				local g = at(max(front, o.to) + q.back)
				local foot = (g * F(q.x, -0.4, 0)).Position
				local top = (g * F(q.x + 1.4 * sin(t * 6 + i), q.tall * lick * (if t > over then 1.5 else 1), 2.5 + 3 * lick)).Position
				q.set(foot, top, 3.4, 0.9 * lick)
			else
				q.set()
			end
		end
		for i, q in smoke do
			local u = (q.u + t * 0.8) % 1
			q.set((at(max(front, o.to) + 10 + 16 * u) * F(q.x, 5 + 12 * u, 0)).Position, 12 + 12 * u, if runs then sin(u * pi) * 0.5 else 0, i + t * 0.5)
		end
		return t < over + 3.4
	end
end

Film.STAIR = 7.9
function Film.stair(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC.jeju
	local origin = v3(d.origin)
	local crater = X.island("jeju", "Crater")
	if not (K and T and T.sixth and origin and crater and #crater:GetDescendants() > 40) then
		return false
	end
	local Q = T.sixth
	local seat = v3(d.seat) or origin + V(Q.seat[1], 34, Q.seat[2])
	K.look(seat, seat.Y)
	local others = X.hideReal(K, S, seat, 150)
	local total = (Story.along(Q.way, math.huge))
	local function at(s: number): CFrame
		local _, p, dir = Story.along(Q.way, s)
		local q = origin + p
		return CFrame.lookAt(q, q + dir)
	end
	local CUT1, CUT2, CUT3 = 2.5, 4.3, 6.1

	-- he, as Mason Ko left him; on the other side of the stair's foot the crew comes up
	local look = origin + V(Q.look[1], 0, Q.look[2])
	local ground = CFrame.lookAt(seat, V(look.X, seat.Y, look.Z))
	local him = Film.sixth(K, 20)
	K.every(function(t: number)
		him.place(ground, { t = t, wake = 1, awake = 0 })
	end)
	local ko = K.cast_(T, "ko", ground * F(-2.6, 0, -6.6) * A(0, rad(174), 0))
	local me = K.double(S.char, ground * F(3.5, 0, -13) * A(0, rad(176), 0))
	if not (ko and me) then
		return false
	end
	-- (one hand flat on the stone, as you'd touch somebody who is asleep)
	ko:snap({ root = { 5, 10, 0 }, neck = { -4, -8, 0 }, la = { 98, 8, 0 }, ra = { 14, -8, 0 }, rl = { -8, 5 }, ll = { 14, 5 } })
	ko:mood("sad")
	me:pose("brace")
	me:mood("resolute")
	local crew = { me }
	for i, ch in others do
		if i > (if K.low then 1 else 3) then
			break
		end
		local a = K.double(ch, ground * F(({ 8.5, -1.8, 13 })[i], 0, ({ -15, -17, -11 })[i]) * A(0, rad(170 + 6 * i), 0))
		if a then
			a:pose(if i == 2 then "ease" else "brace")
			a:mood("resolute")
			table.insert(crew, a)
		end
	end
	-- (two of the village have come up to see him: nobody has asked them to)
	for i, q in { { "yuna", -10.4, -7.6, 128, "huddle" }, { "pil", -12.6, -4.4, 112, "wonder" } } do
		local a = K.cast_(T, q[1], ground * F(q[2], 0, q[3]) * A(0, rad(q[4] + 90), 0))
		if a then
			a:pose(q[5])
			a:mood(if i == 1 then "afraid" else "surprised")
			a:look((ground * F(0, 14, -4)).Position)
		end
	end
	-- (his tools; the lamp he works by)
	local wood = rgb(134, 98, 66) -- art: a mason's box
	K.part(V(2.4, 1.1, 1.5), ground * F(-6.6, 0.55, -6) * A(0, 0.4, 0), wood, M.Wood)
	K.part(V(0.3, 0.3, 2.2), ground * F(-6.4, 1.25, -6) * A(0.1, 0.9, 0), DARK, M.Metal)
	X.lampFor(K, (ground * F(-7.4, 0, -4.4)).Position)
	-- the mountain: a split at the rim, and what runs out of it, down every bend of the stair
	local run1 = Film.river(K, at, { from = total - 70, to = 150, t0 = 0.2, warn = 0, speed = 500, wide = 18, gap = if K.low then 28 else 12 })
	local run2 = Film.river(K, at, { from = 330, to = 190, t0 = CUT1 - 0.15, warn = 0, speed = 78, wide = 12, gap = if K.low then 11 else 6 })
	K.every(function(t: number)
		run1(if t < CUT1 then t else 1e6) -- (gone with the shot it is in)
		run2(t)
	end)
	local C = origin + V(0, 250, -90)
	plume(K, C, 0.15)
	local glow = K.light(C, EMBER, 0, 60)
	if glow then
		K.every(function(t: number)
			glow.Brightness = 2 + sin(t * 9)
		end)
	end
	-- (something with wings goes over, once, dark on red)
	local lens = game:GetService("Workspace").CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 20
	end, V(44, 34, 44), 80, 26)

	local Moods = X.shared("Hunter", "WorldMoods")
	K.mood(Moods and Moods.outdoor("jeju", 18, "clear", "stair"))

	-- (what the fire throws on him from the stair)
	local warm = K.light((ground * F(9, 9, -13)).Position, EMBER, 0, 46)
	if warm then
		K.every(function(t: number)
			warm.Brightness = if t > CUT2 then 2.2 + 0.5 * sin(t * 11) + 0.3 * sin(t * 23) else 0
		end)
	end
	-- 1. the whole mountain, and the fire finding its way down
	P:shot(CUT1, api.MOVES.dolly(origin + V(96, 352, 236), origin + V(4, 214, 496), origin + V(0, 226, -30), origin + V(-26, 52, 338)), { ease = "inOut", fov = { 58, 50 }, roll = { 4, -2 }, collide = false })
	P:at(0.2, function()
		api.sound("cine.whomp", origin + V(0, 120, 200), { volume = 0.9, pitch = 0.6 })
		api.sound("earth.rumble", origin + V(0, 100, 260), { volume = 1, range = 600, pitch = 0.75 })
	end)
	P:at(0.9, function()
		api.card(P.words)
		api.sound("cine.gong", seat, { volume = 0.5, pitch = 0.7 })
	end)
	-- 2. low on the steps: it comes round the bend at you
	local b0, b1 = at(206), at(172)
	local e1, e2 = (b0 * F(4.6, 2.4, 0)).Position, (b1 * F(5.6, 3.6, 0)).Position
	P:shot(CUT2 - CUT1, function(k: number)
		local front = max(196, 330 - 78 * (k * (CUT2 - CUT1) + 0.15))
		local eye = e1:Lerp(e2, k) + V(0.14 * sin(k * 37), 0.12 * sin(k * 49), 0)
		return eye, (at(front + 6) * F(-1, 3, 0)).Position
	end, { ease = "linear", fov = { 58, 64 }, roll = { -3, 3 }, collide = false })
	P:at(CUT2 - 0.5, function()
		api.call("CombatFx", "shake", 0.6)
		api.sound("fire.whoosh", e2, { volume = 0.9, pitch = 0.7 })
	end)
	-- 3. a hand on a stone cheek
	local face = (ground * F(0, 13.6, -4)).Position
	P:shot(CUT3 - CUT2, api.MOVES.dolly((ground * F(-7.4, 4.5, -2.9)).Position, (ground * F(-6.5, 3.7, -3.1)).Position, (ground * F(-2.5, 4.5, -6.3)).Position, (ground * F(-1.9, 5.5, -5.7)).Position), { ease = "inOut", fov = { 38, 50 }, roll = { 1.5, -2 }, collide = false })
	P:at(CUT2 + 0.7, function()
		ko:pose({ root = { -3, 8, 0 }, neck = { -17, -4, 0 }, la = { 116, 8, 0 }, ra = { 10, -10, 0 }, rl = { -6, 5 }, ll = { 12, 5 } }, 4)
		ko:mood("resolute")
		ko:look(face)
	end)
	-- 4. he is twice as tall as a house, and he has no heart
	P:shot(Film.STAIR - CUT3, api.MOVES.dolly((ground * F(9.5, 2.2, -24)).Position, (ground * F(5.5, 3, -21)).Position, (ground * F(0.5, 6, -4)).Position, (ground * F(-0.3, 11.4, -2)).Position), { ease = "out", fov = { 60, 54 }, roll = { -2, 1 }, collide = false })
	P:at(CUT3 + 0.05, function()
		api.sound("cine.whomp", seat, { volume = 0.55, pitch = 0.5 })
		for _, a in crew do
			a:look(face)
		end
	end)
	-- (grit runs off the brim of his hat, as if something had moved)
	for i = 1, K.many(26, 10) do
		local q = K.egg(V(0.3, 0.3, 0.3) * (0.6 + hash(i, 521)), F(0, -900, 0), PALE, M.Slate)
		local x, z = (hash(i, 522) - 0.5) * 10, -4.4 - 1.4 * hash(i, 523)
		K.over(CUT3 + 0.5 + 0.5 * hash(i, 524), CUT3 + 1.7 + 0.5 * hash(i, 524), function(k)
			q.CFrame = ground * F(x, 17.4 - 17 * k * k, z) * A(k * 9, i, 0)
			q.Transparency = if k <= 0 or k >= 1 then 1 else 0
		end)
	end
	P.grade = function(t: number)
		local k = clamp01(t / 0.5)
		return { sat = 0.04, con = 0.08 * k, bri = if t > CUT2 - 0.1 and t < CUT2 then 0.12 else 0, tint = WHITE:Lerp(rgb(255, 236, 220), k) } -- art: firelight on everything
	end
	P.handBack = { keep = true }
	return true
end

-- ══ the two ends ══

-- everything that lies high on the mountain: white from the top down, k from 0 (as it is) to 1. A part keeps its
-- own color in here, and has it back at 0
local SNOWED = { Land = true, Crater = true, Cliffs = true, Green = true, Paths = true, Wayside = true, Fields = true }
local own: { [any]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
function Film.whiten(root: any): (number) -> ()
	local list = {}
	local y0 = root:GetAttribute("Origin")
	local floor = if typeof(y0) == "Vector3" then y0.Y else 0
	for _, group in root:GetChildren() do
		for _, q in if SNOWED[group.Name] then group:GetDescendants() else {} do
			if q:IsA("BasePart") and q.Transparency < 0.3 and q.Material ~= M.Neon and q.Material ~= M.Glass then
				local top = q.CFrame.Position.Y + q.Size.Y * 0.5 - floor
				if top > 96 then
					own[q] = own[q] or q.Color
					table.insert(list, { q = q, high = clamp01((top - 96) / 130), keen = 0.62 + 0.38 * hash(#list, 611) })
				end
			end
		end
	end
	return function(k: number)
		for _, one in list do
			local base = own[one.q]
			if base then
				-- (the line it reaches down to; above that it lies thick)
				local mine = smooth(clamp01((one.high - lerp(1, 0.36, k)) / 0.2 + 0.5 * k * (one.keen - 0.62))) * lerp(0.86, 1, one.keen)
				one.q.Color = if k <= 0 then base else base:Lerp(rgb(236, 242, 250), mine) -- art: new snow
			end
		end
	end
end

-- the big lamp on the cape, far off: a long arm of light that goes round
local function cape(K: any, origin: Vector3, strong: number)
	local at = origin + V(-1148, 104, 250)
	local arm, back, eye = band(K, rgb(255, 232, 180)), band(K, rgb(255, 232, 180)), puff(K, rgb(255, 232, 180), 0, "glow") -- art: a lighthouse
	K.every(function(t: number)
		local a = 0.5 + t * 0.55
		local way = V(cos(a), 0.02, sin(a))
		arm(at, at + way * 520, 60, 0.34 * strong)
		back(at, at - way * 420, 50, 0.2 * strong)
		eye(at, 80, 0.7 * strong, 0)
	end)
end

-- who came home, by their short names
local function told(d: any): { [string]: boolean }
	local here = {}
	for _, id in d.who or {} do
		here[id] = true
	end
	return here
end

local PALM = { root = { -2, 0, 0 }, neck = { 20, -8, 0 }, ra = { 82, -12, 0 }, la = { 10, 8, 0 }, rl = { 2, 3 }, ll = { -3, 3 } } -- (one hand held out: something falls into it)
local ARMS = { root = { 5, 0, 0 }, neck = { 8, 14, 0 }, ra = { 58, -44, 0 }, la = { 52, -44, 0 }, rl = { 3, 3 }, ll = { -2, 4 } } -- (arms folded on something that is theirs)

Film.HOME = 7.9
function Film.home(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, rgb(236, 242, 250)) -- art: snow
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC.jeju
	local origin = v3(d.origin)
	local harbour, crater = X.island("jeju", "Harbour"), X.island("jeju", "Crater")
	if not (K and T and origin and harbour and crater and #harbour:GetDescendants() > 40) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local DECK, WATER, ROW = 5, origin.Y - 0.5, 783
	local CUT1, CUT2, CUT3 = 2.2, 4.5, 6
	K.look(on(0, DECK, ROW), origin.Y + DECK)
	local others = X.hideReal(K, S, on(0, DECK, 768), 90)
	local here = told(d)
	local TOP = on(0, 250, -150)
	local lens = game:GetService("Workspace").CurrentCamera

	-- ── the mountain: smoke that turns white, and white on everything that is high ──
	local C = on(0, 262, -150)
	local function pale_(t: number): number
		return clamp01((t - 0.5) / 1.9)
	end
	plume(K, C, nil, pale_)
	local root = crater.Parent
	local cover = Film.whiten(root)
	table.insert(P.cleanup, function()
		-- (it stays, if the mountain is won: client/JejuWorld)
		cover(if root:GetAttribute("Snow") == true then 1 else 0)
	end)
	cover(0.3)
	P:at(CUT1, function()
		cover(0.7)
	end)
	P:at(CUT2, function()
		cover(1)
	end)
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 17
	end, V(34, 26, 34), 150, 46, function(t: number)
		return clamp01((t - 0.35) / 1.5)
	end)
	if d.light then
		cape(K, origin, 0.5)
	end

	-- ── on the quay ──
	local stands = {}
	local function put(a: any, x: number, z: number, pose: any, mood: string?, turn: number?): any
		if not a then
			return nil
		end
		local at = on(x, DECK, z)
		a:place(CFrame.lookAt(at, V(at.X, at.Y, at.Z + 60)) * A(0, rad(turn or 0), 0))
		a:snap(pose)
		a:mood(mood or "smile")
		table.insert(stands, { a = a, at = at, pose = pose })
		return a
	end
	local function one(id: string, x: number, z: number, pose: any, mood: string?, turn: number?): any
		if here[id] then
			return put(K.cast_(T, id, F(on(x, DECK, z))), x, z, pose, mood, turn)
		end
		X.lampFor(K, on(x, DECK, z + 0.6)) -- (a lamp where somebody should stand)
		return nil
	end
	-- the first one to notice: the girl, and if there's no girl, the old woman
	local girl = one("boram", -3.4, ROW, PALM, "surprised")
	local oh = one("oh", if girl then 0.4 else -3.4, if girl then ROW - 0.8 else ROW, if girl then "wonder" else PALM, if girl then "calm" else "surprised", 6)
	local first = girl or oh
	local me = put(K.double(S.char, F(on(4, DECK, ROW - 0.6))), 4, ROW - 0.6, "wonder", "calm", 4)
	if not (first and me) then
		return false
	end
	one("ko", 7.4, ROW - 0.2, if d.sixth then ARMS else "ease", if d.sixth then "smile" else "sad", 12)
	one("yuna", -7.4, ROW - 0.6, "relax", "calm", -8)
	local baek = one("baek", 10.2, ROW - 1.4, "back", "joy", 14)
	one("sun", -10.4, ROW - 0.4, "ease", if here.sun then "calm" else "sad", -12)
	one("pil", 1.9, ROW - 5, "wonder", "joy", 4)
	for i, q in { { 5.8, -5 }, { -5.4, -5.2 }, { -9, -5.6 } } do
		if others[i] and i <= K.many(3, 1) then
			put(K.double(others[i], F(on(q[1], DECK, ROW + q[2]))), q[1], ROW + q[2], if i % 2 == 0 then "ease" else "wonder", "smile", q[1])
		end
	end
	if not K.low then
		for i = 1, min(tonumber(d.more) or 0, 5) do
			local x = ({ -1.6, 9, -7.2, 3.6, -3.8 })[i]
			local z = ROW - ({ 7.4, 6.4, 8.8, 9.4, 11 })[i]
			put(X.stranger(K, S, "quay" .. i, F(on(x, DECK, z))), x, z, if i % 2 == 0 then "wonder" else "ease", if i % 3 == 0 then "joy" else "smile", x)
		end
	end
	-- (they look up into it)
	for i, q in stands do
		if q.a ~= first then
			q.a:look(on((q.at.X - origin.X) * 1.5, 30 + 5 * (i % 3), ROW + 24))
		end
	end
	-- Cloud, right behind her, his chin over her shoulder
	if d.cloud then
		local pony = Film.pony(K)
		local at = F(on(-6.1, DECK, ROW - 4.6)) * A(0, rad(196), 0)
		K.every(function(t: number)
			pony.place(at, 0, 0, t, if t > 1.2 and t < 1.75 then 0.9 else 0.1)
		end)
		P:at(1.22, function()
			api.sound("bell.chime", at.Position, { volume = 0.7, pitch = 1.7 })
		end)
	end
	-- what falls into her hand: three grey ones, and then a white one, which stays
	local flake = {}
	for i, q in { { -0.12, 0.1, 0.05 }, { 0.16, 0.42, -0.1 }, { -0.04, 0.72, 0.16 }, { 0.04, 1.02, 0 }, { -0.2, 1.4, -0.12 }, { 0.2, 1.62, 0.12 } } do
		local white = i >= 4
		flake[i] = { p = K.egg(if white then V(0.26, 0.06, 0.24) else V(0.2, 0.05, 0.14), F(on(0, -90, 0)), if white then WHITE else ASH), x = q[1], t = q[2], z = q[3] }
	end
	K.every(function(t: number)
		local h = X.palm(first) + V(0, 0.32, 0.1)
		for i, q in flake do
			local k = clamp01((t - q.t) / 0.55)
			q.p.CFrame = F(h + V(q.x + 0.5 * (1 - k), 2.4 * (1 - k) ^ 1.3, q.z)) * A((1 - k) * 4 + i, i, (1 - k) * 3)
			q.p.Transparency = if t < q.t - 0.05 or t > CUT1 then 1 else 0
		end
	end)

	-- ── he, on the edge of the crater: his feet over the island, the snow on his hat ──
	local EDGE = on(-70, 258, -40)
	local seat = CFrame.lookAt(EDGE, V(EDGE.X + 90, EDGE.Y, EDGE.Z + 700))
	if d.sixth then
		local him = Film.sixth(K, 22)
		K.every(function(t: number)
			him.place(seat, { t = t, wake = 1, awake = 1 })
		end)
		-- (white on the brim, on the crown, on both shoulders)
		for _, q in { { 0, 19.7, 0, 11.6, 1.7 }, { 0, 21.5, 0, 7.6, 1.5 }, { 0, 22.8, 0, 5.8, 1.7 }, { -4.6, 12.3, 0.2, 4.6, 1.5 }, { 4.6, 12.4, 0.2, 4.6, 1.5 } } do
			K.egg(V(q[4], q[5], q[4]), seat * F(q[1], q[2], q[3]), rgb(240, 245, 252), M.Snow) -- art: snow
		end
		-- (and the mouth that Mason Ko has only just finished: it goes up at both ends)
		for s = -1, 1, 2 do
			K.part(V(1.5, 0.62, 0.7), seat * F(s * 2.5 + 0.2, 12.52, -3.72) * A(0, 0, s * 0.55), DARK, M.Slate)
		end
	end
	-- (rocks at his feet, with their own share of it)
	for i, q in { { -9, 3, 7 }, { 10, 6, 9 }, { 13, -7, 6 }, { -12, -8, 8 } } do
		local at = seat * F(q[1], q[3] * 0.2, q[2]) * A(0.3 * i, i * 0.9, 0.2 * i)
		K.part(V(q[3], q[3] * 0.7, q[3] * 0.9), at, BASALT:Lerp(DARK, 0.4 * hash(i, 624)), M.Basalt)
		K.egg(V(q[3] * 1.15, q[3] * 0.4, q[3] * 1.1), F(at.Position + UP * q[3] * 0.4), rgb(238, 243, 250), M.Snow) -- art: snow
	end

	-- ── the ferry comes alongside ──
	local H0, SPEED = on(27, -5, 872), 8
	local boat = F(H0)
	local hero = X.tern(K, S, T, boat)
	if hero then
		K.every(function(t: number)
			boat = F(H0 - V(0, 0, SPEED * max(0, t - CUT1))) * X.swell(t, 0, 0.8)
			hero:PivotTo(boat)
		end)
		X.wake(K, function()
			return boat
		end, WATER, 9.6, -38, 33, SPEED)
	end

	-- ── the light: a pale morning, the first in four days with a sun in it ──
	local Moods = X.shared("Hunter", "WorldMoods")
	K.mood(Moods and Moods.outdoor("jeju", 7.2, "clear", "home"))
	local bounce = K.light(on(-2, 8, ROW + 6), rgb(255, 226, 198), 0.7, 22) -- art: the morning on wet planks
	if bounce then
		K.every(function(t: number)
			bounce.Brightness = if t < CUT2 then 0.7 else 0
		end)
	end

	-- 1. a hand. What falls into it is grey, and grey, and white. Behind her the smoke turns white too
	local small = if girl then 0 else 0.7
	P:shot(CUT1, function(k: number)
		local e = smooth(clamp01((k - 0.3) / 0.7))
		local eye = on(lerp(-3.7, -1.4, e) - 0.4 * small, DECK + lerp(3.9, 2.6, e) + small, ROW + lerp(3.9, 6.8, e))
		return eye, on(lerp(-4.4, -2.9, e) - 0.4 * small, DECK + lerp(2.1, 5.6, e) + small, ROW + lerp(1, -3, e))
	end, { ease = "linear", fov = { 44, 52 }, roll = { 2, -0.5 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", on(0, 0, 806), { volume = 0.4 })
	end)
	P:at(1.02, function()
		api.sound("cine.shimmer", nil, { volume = 0.5, pitch = 1.3 })
	end)
	P:at(1.3, function()
		first:mood("joy")
		first:look(on(-3, 24, ROW + 26))
	end)

	-- 2. along the quay: who is here, and all of them look up
	P:shot(CUT2 - CUT1, function(k: number)
		local e = k * k * (3 - 2 * k)
		return on(lerp(10.6, -8.4, e), DECK + 4.1 + 0.4 * sin(k * pi), ROW + 9.4 - 1.4 * e), on(lerp(7, -5.6, e), DECK + 4.3, ROW - 1)
	end, { ease = "linear", fov = { 46, 42 }, roll = { -1.5, 1 }, collide = false })
	P:at(CUT1 + 0.9, function()
		me:mood("smile")
		if baek then
			baek:pose("wave", 6)
		end
	end)

	-- 3. up on the edge. He won't come down. He likes it up there: from his face round to what he looks at
	P:shot(CUT3 - CUT2, function(k: number)
		local e = smooth(k)
		local w = rad(lerp(-42, -178, e))
		local r = lerp(21, 25, e)
		local eye = (seat * F(sin(w) * r, lerp(12, 24, e), -cos(w) * r)).Position
		return eye, (seat * F(lerp(0, 13, e), lerp(14.6, 5, e), lerp(-1, -46, e ^ 1.6))).Position
	end, { ease = "linear", fov = { 50, 58 }, roll = { 2, -1 }, collide = false })
	P:at(CUT2 + 0.03, function()
		api.sound("amb.wind", nil, { volume = 0.6, pitch = 1.1 })
		if d.sixth then
			api.sound("earth.scrape", EDGE, { volume = 0.35, pitch = 0.6 })
		end
	end)

	-- 4. from over the water: all of them small, the boat, the village, and the mountain asleep under its snow
	P:at(CUT3 - 0.02, function()
		for i, q in stands do
			q.a:pose(if i % 3 == 0 then "proud" else "wave", 7)
			q.a:look(on(-20, 22, 860))
		end
	end)
	P:shot(Film.HOME - CUT3, function(k: number)
		local a, b, c = on(-5, 11, 806), on(-17, 15, 836), on(-27, 25, 890)
		local q = 1 - k
		return a * (q * q) + b * (2 * q * k) + c * (k * k), on(lerp(0, 4, k), lerp(13, 62, smooth(k)), lerp(740, 300, k))
	end, { ease = "inOut", fov = { 50, 56 }, roll = { -1, 0.5 }, collide = false })
	P:at(CUT3 + 0.2, function()
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.6, pitch = 0.9 })
		api.sound("aquatic.water", on(0, 0, 830), { volume = 0.6 })
	end)
	P.grade = function(t: number)
		local k = smooth(clamp01(t / 1.8))
		return { sat = lerp(-0.16, 0.06, k), con = 0.05, bri = 0.02 * k, tint = rgb(232, 232, 238):Lerp(rgb(255, 248, 240), k) } -- art: grey, and then a morning
	end
	P.handBack = { face = TOP }
	return true
end

Film.AWAY = 7.9
function Film.away(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC.jeju
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("jeju", "Land")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local WATER, DECK, SPEED = origin.Y - 0.5, T.ride.deck, 8
	local QUAY = on(0, 5, 796)
	local CUT1, CUT2 = 2.5, 5
	K.look(QUAY, origin.Y + 5)
	local others = X.hideReal(K, S, on(0, 5, 776), 90)
	local here = told(d)
	-- (she sails out, her bow to the open sea)
	local KEEL = F(on(-9, -5, 872)) * A(0, pi, 0)
	local hero = X.tern(K, S, T, KEEL)
	if not hero then
		return false
	end
	local boat = KEEL
	K.every(function(t: number)
		boat = F(0, 0, SPEED * t) * KEEL * X.swell(t, 0, 0.8)
		hero:PivotTo(boat)
	end)
	local function aboard(x: number, y: number, z: number): Vector3
		return (boat * F(x, y, z)).Position
	end

	-- ── the light: night; the crater is the only thing that burns ──
	local Moods = X.shared("Hunter", "WorldMoods")
	K.mood(Moods and Moods.outdoor("jeju", 20.6, "clear", "away"))
	local C = on(0, 262, -150)
	plume(K, C, nil)
	for i = 1, 3 do
		local set = puff(K, if i == 2 then EMBER else rgb(255, 92, 36), 0, "glow") -- art: the glow in its mouth
		K.every(function(t: number)
			set(C + V((i - 2) * 66, 14, 20), (if i == 2 then 150 else 190) * (0.96 + 0.05 * sin(t * 3 + i)), 0.6, 0)
		end)
	end
	-- he comes up out of it, and nobody is left to stop him
	local OPEN = CUT2 + 0.35
	shadow(K, function(t: number): CFrame?
		if t < OPEN then
			return nil
		end
		local k = t - OPEN
		local p = C + V(-190 + 44 * k, 84 + 40 * k, 130)
		return CFrame.lookAt(p, p + V(1, 0.34, 0.5))
	end, function(t: number): number
		return sin((t - OPEN) * 3.4 + 0.6)
	end, 4.6)
	local lens = game:GetService("Workspace").CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 20
	end, V(44, 34, 44), 90, 30)
	if d.light then
		cape(K, origin, 0.9)
	end

	-- ── the five of them, along the coast: one after the other their eyes begin to glow ──
	local EYES = { { 0, 52.1, 477, 4 }, { 456.3, 65, 445.6, 5 }, { 857, 73, -65.3, 6 }, { -852.5, 65, 188.6, 6 }, { -198.6, 81, -646.5, 6 } }
	for i, q in EYES do
		local at, t0 = on(q[1], q[2], q[3]), CUT2 + 0.7 + 0.32 * i
		local way = (on(-20, 20, 980) - at) * V(1, 0, 1)
		local side = V(-way.Z, 0, way.X).Unit
		for s = -1, 1, 2 do
			local eye = puff(K, GLOW, 2, "glow")
			K.every(function(t: number)
				local k = clamp01((t - t0) / 0.35)
				eye(at + side * s * q[4] * (1.5 + way.Magnitude / 600) + way.Unit * 5, 9 + way.Magnitude / 55 + 16 * sin(k * pi), 0.98 * k, 0)
			end)
		end
	end

	-- ── who stays: she sits down on a bollard with her lamp, as if it were any evening ──
	local oh = K.cast_(T, "oh", F(QUAY))
	local me = K.double(S.char, F(QUAY + V(4, 0, -2)))
	if not (oh and me) then
		return false
	end
	local OHAT = CFrame.lookAt(QUAY, QUAY + V(-6, 0, 60))
	oh:place(OHAT)
	oh:snap({ root = { 2, 6, 0 }, neck = { 10, 6, 0 }, ra = { 96, -10, 0 }, la = { 12, 8, 0 }, rl = { 3, 4 }, ll = { -4, 4 } })
	oh:mood("calm")
	me:place(CFrame.lookAt(QUAY + V(4.8, 0, -3.4), QUAY + V(2, 0, 60)))
	me:snap("proud")
	me:mood("resolute")
	for i, q in { { -5.2, -4.6 }, { 8.4, -6.4 }, { -8.4, -7.4 } } do
		if others[i] and i <= K.many(3, 1) then
			local a = K.double(others[i], F(QUAY))
			if a then
				local at = QUAY + V(q[1], 0, q[2])
				a:place(CFrame.lookAt(at, at + V(0, 0, 60)))
				a:snap(if i == 2 then "ease" else "relax")
				a:mood("sad")
			end
		end
	end
	-- her lamp: a stub of candle in a glass float, the kind the divers use
	local glass = K.egg(V(1.05, 1.1, 1.05), F(QUAY), rgb(255, 206, 132), M.Glass, 0.5) -- art: a glass float
	local wick = X.lit(K, V(0.34, 0.6, 0.34), F(QUAY), rgb(255, 226, 164), 0) -- art: its candle
	local lid = K.egg(V(0.62, 0.2, 0.62), F(QUAY), rgb(74, 62, 52), M.Metal) -- art: its lid
	local cord = K.part(V(0.05, 0.6, 0.05), F(QUAY), rgb(150, 124, 92), M.Fabric) -- art: its string
	local shine = puff(K, rgb(255, 206, 128), 1, "glow") -- art: its light in the air
	local glow = K.light(QUAY + UP * 5, rgb(255, 200, 122), 2.4, 22) -- art: its light on her face
	K.every(function(t: number)
		local h = X.palm(oh) - UP * 1.05 + V(0.1 * sin(t * 2), 0, 0.05 * cos(t * 1.7))
		glass.CFrame, wick.CFrame, lid.CFrame, cord.CFrame = F(h), F(h - UP * 0.1), F(h + UP * 0.56), F(h + UP * 0.86)
		shine(h, if t > CUT2 then 13 else 5.5, if t > CUT2 then 0.9 else 0.4, 0)
		if glow then
			glow.Parent.CFrame = F(h + V(0, 0.4, 0.6))
			glow.Brightness = 2.2 + 0.25 * sin(t * 9)
		end
	end)

	-- ── on the deck: whoever lives, round a lamp, under relief blankets ──
	local LAMP = V(0, DECK, -7.4)
	X.stormLamp(K, function(): CFrame
		return boat * F(LAMP)
	end)
	local riders = {}
	local PLACES = { { -2.6, -3.8 }, { 1, -2.8 }, { 4.6, -3.6 }, { -5.2, -6.6 }, { 6.6, -7 }, { -1, 1.2 }, { 3.4, 1.2 }, { 6.8, 0.6 } }
	local function sits(a: any, mood: string, small: number?)
		local q = PLACES[#riders + 1]
		if not a or not q then
			if a then
				a:hide()
			end
			return nil
		end
		local s, k = small or 1, #riders
		local to = V(LAMP.X - q[1], 0, LAMP.Z - q[2])
		local at = F(q[1], DECK - 1.45 * s, q[2]) * A(0, math.atan2(-to.X, -to.Z) * 0.75, 0)
		a:place(boat * at)
		a:snap({ root = { 7 + 5 * hash(k, 632), 0, 5 * (hash(k, 633) - 0.5) }, neck = { -4 + 8 * hash(k, 634), 20 * (hash(k, 635) - 0.5), 0 }, ra = { 52, -36, 0 }, la = { 52, -36, 0 }, rl = { 84, 7 }, ll = { 78, 9 } })
		a:mood(mood)
		table.insert(riders, { a = a, at = at, parts = X.blanket(K, k, s, -1.3), seed = k })
		return a
	end
	local yuna = here.yuna and sits(K.cast_(T, "yuna", boat), "sad")
	local girl = here.boram and sits(K.cast_(T, "boram", boat), "afraid", T.cast.boram.small)
	if here.ko then
		sits(K.cast_(T, "ko", boat), "sad")
	end
	if here.pil then
		sits(K.cast_(T, "pil", boat), "gone")
	end
	if here.sun then
		sits(K.cast_(T, "sun", boat), "calm")
	end
	for i = 1, min(tonumber(d.more) or 0, K.many(4, 1)) do
		sits(X.stranger(K, S, "ferry" .. i, boat), if i % 2 == 0 then "gone" else "sad")
	end
	-- (the captain stands at the rail, and looks back)
	local baek = K.cast_(T, "baek", boat)
	if baek then
		baek:snap({ root = { 3, 0, 0 }, neck = { 14, 0, 0 }, ra = { 62, -38, 0 }, la = { 50, -36, 0 }, rl = { 3, 5 }, ll = { -3, 5 } })
		baek:mood("sad")
	end
	K.every(function(t: number)
		for _, r in riders do
			local cf = boat * r.at
			r.a:place(cf)
			local root = r.a.root and r.a.root.CFrame or cf
			local breath = F(0, 0.03 * sin(t * 2 + r.seed), 0)
			for _, q in r.parts do
				q[1].CFrame = root * breath * q[2]
			end
		end
		if baek then
			baek:place(boat * F(-5.9, DECK, 3.4) * A(0, rad(190), 0))
		end
	end)
	-- (the bridge's windows are lit: somebody is at the wheel)
	local bridge = puff(K, rgb(255, 202, 124), 1, "glow") -- art: lamplight behind glass
	K.every(function()
		bridge(aboard(0, 23.6, 17.4), 17, 0.5, 0)
	end)

	-- ── the water: hers, and the fire on it ──
	X.sea(K, F(on(0, 0, 960)), WATER, 420, 420, 0, rgb(40, 46, 66)) -- art: the sea at night
	X.wake(K, function()
		return boat
	end, WATER, 9.6, 34, -36, -SPEED)
	for i = 1, K.many(30, 12) do
		local set = band(K, if i % 3 == 0 then EMBER else HOT)
		local x, z = (hash(i, 641) - 0.5) * 46, 830 + 150 * hash(i, 642)
		K.every(function(t: number)
			local wide = 3 + 5 * hash(i, 643)
			local at = on(x + 2 * sin(t * 0.8 + i), -0.2, z)
			set(at - V(wide, 0, 0), at + V(wide, 0, 0), 1.4, 0.55 * math.abs(sin(t * 1.5 + i * 2.1)))
		end)
	end

	-- 1. her face over the lamp. Behind her everything burns; she looks after the boat as you look after children
	P:shot(CUT1, api.MOVES.dolly((OHAT * F(-2.6, 3.6, -5.4)).Position, (OHAT * F(-3.6, 5.2, -7.6)).Position, (OHAT * F(1.2, 4.1, 0)).Position, (OHAT * F(2.2, 5.1, 0)).Position), { ease = "smooth", fov = { 46, 40 }, roll = { 1.5, -0.5 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", QUAY, { volume = 0.7 })
		api.sound("amb.wind", nil, { volume = 0.35, pitch = 0.8 })
	end)
	P:at(1.15, function()
		oh:pose({ root = { -2, 6, 0 }, neck = { -2, 6, 0 }, ra = { 128, -6, 0 }, la = { 10, 8, 0 }, rl = { 3, 4 }, ll = { -4, 4 } }, 3)
		oh:mood("smile")
	end)

	-- 2. on the deck, faces round a lamp; then past the captain's shoulder, astern: the light on the quay, already small
	P:shot(CUT2 - CUT1, function(k: number)
		local e = smooth(clamp01(k * 1.15 - 0.1))
		return aboard(lerp(2.6, -8.4, e), DECK + lerp(2.7, 5.6, e), lerp(-14.6, -10.5, e)), aboard(lerp(-0.6, -8.8, e), DECK + lerp(1.9, 4.6, e), lerp(-3, 30, e))
	end, { ease = "linear", fov = { 46, 40 }, roll = { -1.5, 1 }, collide = false })
	P:at(CUT1 + 0.05, function()
		api.sound("water.flow", aboard(0, 0, 30), { volume = 0.5 })
	end)
	P:at(CUT1 + 1.2, function()
		for _, a in { girl or nil, yuna or nil } do
			a:pose({ root = { 2, 0, 0 }, neck = { -10, 0, 0 }, ra = { 52, -36, 0 }, la = { 52, -36, 0 }, rl = { 84, 7 }, ll = { 78, 9 } }, 3)
		end
	end)

	-- 3. from the water: one boat, one lamp, and all that fire. Then, along the coast, somebody else stays awake
	P:shot(Film.AWAY - CUT2, api.MOVES.dolly(on(-40, 5, 962), on(-54, 15, 1004), on(6, 34, 700), on(14, 92, 420)), { ease = "inOut", fov = { 48, 58 }, roll = { 1, 0 }, collide = false })
	P:at(OPEN, function()
		api.sound("dragon.wail", nil, { volume = 0.6, pitch = 0.7 })
	end)
	P:at(CUT2 + 0.75, function()
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.8, pitch = 0.6 })
	end)
	for i = 1, 4 do
		P:at(CUT2 + 0.72 + 0.32 * i, function()
			api.sound("giant.voice", nil, { volume = 0.35, pitch = 0.6 + 0.08 * i })
		end)
	end
	P.grade = function(_t: number)
		return { sat = 0.02, con = 0.08, tint = rgb(240, 236, 250) } -- art: a night with one fire in it
	end
	P.handBack = { face = QUAY + V(0, 4, 0) }
	return true
end

return Film
