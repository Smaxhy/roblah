--[[
	KETTLEHORN'S FILMS (BitLeveling, client): the filmed moments of the third island's story, for client/Cinematics
	(kind "islandFilm", story "kettlehorn"; server/HunterLive/IslandActs says when). The same tools as the other two
	(client/SaltwindFilm.tools, JejuFilm's smoke, fire and stones), on the island as it stands: its ground is
	client/IslandSkin's, its lava client/LavaWorld's, and both go on moving while a film runs.

		crossing   a warm white morning, and then a mountain     (the great film plays instead for whoever is new here)
		drum       the sea draws back from Lowharbor; somebody at the end of the street is still playing
		eruption   the south face goes, and what comes out of it is the new way up
		wakes      Old Bellows, out of his pit
		rises      he gets up, and the lava gets up with him
		climbs     over the broken rim, and the lake comes up after him
		sleeps     two spoons on a stone, and the last breath
		home/away  how it ends

	THE ONE HOOK FOR THE GREAT FILM (client/Films, "volcano"): Film.GREAT. Who has never been here sees it instead of the
	short crossing (d.great, server/HunterLive/IslandArcs R.born), through Cinematics.film; it ends on a rock in the
	water before a wave of black stone, and that is where the server puts them down (Kettlehorn.rock).
]]
local Workspace = game:GetService("Workspace")

local Film: any = {}
Film.GREAT = { crossing = "volcano", birth = "volcano" }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local UP = V(0, 1, 0)
local pi, rad, sin, cos, min, max, abs = math.pi, math.rad, math.sin, math.cos, math.min, math.max, math.abs
local WHITE = Color3.new(1, 1, 1)
local X = (require(script.Parent:WaitForChild("SaltwindFilm")) :: any).tools
local J = require(script.Parent:WaitForChild("JejuFilm")) :: any
local clamp01, smooth, lerp, hash, v3 = X.clamp01, X.smooth, X.lerp, X.hash, X.v3
local puff, band, ash, stone, splash = J.puff, J.band, J.ash, J.stone, J.splash

local GOLD, HOT, EMBER, DEEP = rgb(255, 222, 150), rgb(255, 146, 54), rgb(255, 92, 36), rgb(190, 40, 24) -- art: lava, from fresh to old
local STEAM, SHADE, SMOKE = rgb(236, 232, 228), rgb(168, 160, 164), rgb(84, 74, 80) -- art: steam, its shade, smoke
local WARMSEA, NIGHT = rgb(120, 168, 166), rgb(38, 52, 72) -- art: the sea over the Kettle, and at night
local BASALT, VERDI = rgb(66, 60, 68), rgb(96, 158, 142) -- art: rock, copper that lay in the sea
local FLOOR = 250 -- (the crater's: server/HunterLive/Kettlehorn)
local SEAT, HALL = V(0, 244, -242), V(0, 244, -100) -- (he sits in the lake)
local LAKE = -3.4 -- (the lake, from the floor of pillars)

local function story(): (any, any)
	local Story = X.shared("Games", "BitLeveling", "IslandStory")
	return Story and Story.ARC.kettlehorn, Story
end
local function mood(K: any, stage: string, hour: number): any
	local Moods = X.shared("Hunter", "WorldMoods")
	return K.mood(Moods and Moods.outdoor("kettlehorn", hour, "clear", stage)), Moods and function(s: string)
		return Moods.outdoor("kettlehorn", hour, "clear", s)
	end
end
local function flat(a: Vector3, b: Vector3): CFrame
	return CFrame.lookAt(a, V(b.X, a.Y, b.Z))
end
-- so many of the game's own soft pictures that rise from a place: steam, smoke. at(i, u) where one is at u of its life
local function column(K: any, n: number, few: number, color: Color3, seconds: number, at: (number, number) -> (Vector3, number, number))
	for i = 1, K.many(n, few) do
		local set = puff(K, color:Lerp(SHADE, 0.7 * hash(i, 701)), 1)
		local late = hash(i, 702)
		K.every(function(t: number)
			local u = (t / seconds + late) % 1
			local p, size, thick = at(i, u)
			set(p, size, thick, i + t * 0.4)
		end)
	end
end
-- light that beats in a crack: a jagged line of it on the ground or a wall, made of bands. on(t) is how bright (0..1)
local function crack(K: any, list: { Vector3 }, wide: number, on: (number) -> number, tone: Color3?)
	for i = 1, #list - 1 do
		local glow, heart = band(K, tone or EMBER), if K.low then nil else band(K, GOLD)
		local a, b = list[i], list[i + 1]
		local over = (b - a) * 0.14
		K.every(function(t: number)
			local k = clamp01(on(t) * #list - i + 1) * (0.88 + 0.12 * sin(t * 7 + i * 2))
			glow(a - over, b + over, wide * 2.6, 0.8 * k)
			if heart then
				heart(a, b, wide, 0.9 * k)
			end
		end)
	end
end
-- a ring that runs out over a floor or over water, soft at both edges
local function ripple(K: any, at: Vector3, t0: number, seconds: number, far: number, tone: Color3, strong: number?)
	local n = K.many(22, 10)
	for i = 1, n do
		local set = band(K, tone)
		local a = i / n * pi * 2
		K.over(t0, t0 + seconds, function(k)
			local r = far * (1 - (1 - k) ^ 2)
			local half = pi * r / n * 1.25
			local c = at + V(cos(a) * r, 0, sin(a) * r)
			local way = V(-sin(a), 0, cos(a))
			set(c - way * half, c + way * half, 2 + 0.09 * r, if k >= 1 then 0 else (strong or 0.8) * (1 - k) * min(1, k * 8))
		end)
	end
end
-- a burst out of a mountain: fire that turns to smoke as it goes up. The heart of it is light
local function burst(K: any, C: Vector3, t0: number, tall: number, wide: number, lean: Vector3?)
	for i = 1, K.many(46, 18) do
		local a, u = i * 2.399, hash(i, 711)
		local up, out, s = tall * (0.3 + 0.7 * hash(i, 712) ^ 0.7), wide * (0.15 + 0.85 * u), wide * (0.5 + 0.7 * hash(i, 713))
		local set = puff(K, HOT)
		local t1 = t0 + 0.35 * hash(i, 714)
		K.every(function(t: number)
			local k = clamp01((t - t1) / 3)
			if k <= 0 then
				return
			end
			local e = 1 - (1 - k) ^ 3
			local heat = clamp01(1 - k * 2.2)
			set(C + V(cos(a) * out * e, up * e, sin(a) * out * e * 0.8) + (lean or V(0, 0, 0)) * e * up, s * (0.3 + 1.2 * e), 0.95 - 0.35 * k, a + t * 0.3, SMOKE:Lerp(EMBER, heat ^ 1.3):Lerp(GOLD, 0.6 * heat))
		end)
	end
	-- (straight up through the middle of it: the fountain)
	for i = 1, K.many(12, 6) do
		local set = band(K, if i % 3 == 0 then GOLD else HOT, 0.3)
		local x, high = (hash(i, 716) - 0.5) * wide * 0.7, tall * (0.55 + 0.5 * hash(i, 717))
		K.over(t0, t0 + 2.6, function(k)
			local e = sin(min(1, k * 1.15) * pi) ^ 0.6
			local foot = C + V(x, 0, (hash(i, 718) - 0.5) * wide * 0.5)
			set(foot, foot + V(x * 0.6, high * e, 0) + (lean or V(0, 0, 0)) * high * e, wide * 0.24, if k >= 1 then 0 else 0.95 * (1 - k) ^ 0.5)
		end)
	end
end
-- EVERYBODY STANDS ON WHAT IS THERE (the land has terraces and steps, and a row of people set down on one flat plane stood in
-- it to the knees, or over it): whoever is in the picture is put on the ground under them, and walks on it
local function grounded(K: any, S: any, api: any)
	local function floor(p: Vector3, y: number): number?
		local from = V(p.X, y + 3.2, p.Z)
		local ok, deep = pcall(api.probe, from, -UP, 16, S.ignore)
		return if ok and deep < 15.9 and deep > 0.05 then from.Y - deep else nil
	end
	local function put(a: any): any
		if a then
			local p = a.ground.Position
			local y = floor(p, p.Y)
			if y then
				a:place(a.ground + UP * (y - p.Y))
			end
			a.floor = floor
		end
		return a
	end
	K.stand = put
	for _, name in { "double", "cast_" } do
		local make = K[name]
		K[name] = function(...)
			return put(make(...))
		end
	end
end
-- bodies of the people here who will be in the picture: you, and whoever stands with you
local function crew(K: any, S: any, others: { any }, ground: CFrame, spots: { any }, pose: string, face: string): (any, { any })
	local me = K.double(S.char, ground)
	local list = {}
	if me then
		me:snap(pose)
		me:mood(face)
		table.insert(list, me)
	end
	for i, ch in others do
		if i > K.many(3, 1) or not spots[i] then
			break
		end
		local a = K.double(ch, ground * F(spots[i][1], 0, spots[i][2]) * A(0, rad(spots[i][3] or 0), 0))
		if a then
			a:snap(if i % 2 == 0 then pose else "brace")
			a:mood(face)
			table.insert(list, a)
		end
	end
	return me, list
end
-- one of the kettlekin, as the film's own copy; its size in the game (Hunter/Monsters' own scale is in it already)
local function kin(K: any, S: any, kind: string, scale: number?): any
	local ok, a = pcall(K.Actors.monster, S.folder, kind, { scale = scale or 1 })
	if not (ok and a and a.root) then
		return nil
	end
	table.insert(K.cast, a)
	return a
end
local function say(a: any, name: string, value: any)
	pcall(function()
		a.model:SetAttribute(name, value)
	end)
end
local function serverNow(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok then t else os.clock()
end

-- ══ ROUND THE BOAT, while the ride is played (client/SaltwindRide) ══
function Film.around(K: any, keel: Vector3)
	local y = keel.Y + 4.5
	X.sea(K, F(keel.X, 0, keel.Z), y, 380, 380, 20, WARMSEA)
	X.wake(K, function()
		return F(keel)
	end, y, 9.6, -38, 33, 20)
	-- (the sea smokes: it is as warm as a bath)
	column(K, 26, 9, STEAM, 7, function(i, u)
		local x = (hash(i, 721) - 0.5) * 230
		x += if abs(x) < 26 then 40 * (if x < 0 then -1 else 1) else 0
		return keel + V(x, 5 + 26 * u, (hash(i, 722) - 0.5) * 240 + 60 * u), 24 + 40 * u, 0.34 * sin(u * pi)
	end)
end

-- ══ ACT ONE: IT RISES (the short one) ══
Film.CROSSING = 7.9
function Film.crossing(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local T = story()
	local keel, origin = v3(d.boat), v3(d.origin)
	local real = X.island("kettlehorn", "RideBoat")
	if not (K and T and keel and origin and real) then
		return false
	end
	K.look(keel, origin.Y - 0.5)
	local SPEED, WATER, DECK = 16, origin.Y - 0.5, T.ride.deck
	local H = F(keel)
	local hero = X.copyOf(K, S, real, H)
	if not hero then
		return false
	end
	local others = X.hideReal(K, S, keel + UP * DECK, 60, { real })
	local BLAST = 4.5
	local deck = H
	K.every(function(t: number)
		-- (something under her pushes: she lifts, and leans back)
		local w = smooth(clamp01((t - 2.6) / 1.6)) * (1 - smooth(clamp01((t - 5.4) / 1.6)))
		deck = H * F(0, 3.4 * w, 0) * X.swell(t, 0, 1.1 + w) * A(0.07 * w, 0, 0.02 * sin(t * 7) * w)
		hero:PivotTo(deck)
	end)
	local riders = {}
	local function rides(a: any, x: number, z: number, yaw: number, pose: string, face: string?): any
		if not a then
			return nil
		end
		local at = F(x, DECK, z) * A(0, rad(yaw), 0)
		a:place(H * at)
		a:snap(pose)
		a:mood(face or "calm")
		table.insert(riders, { a = a, at = at })
		return a
	end
	local juno = rides(K.cast_(T, "juno", H), 0.4, -28.4, 4, "rail", "curious")
	local pell = rides(K.cast_(T, "pell", H), 3.4, -26.8, -10, "rail", "calm")
	local crewe = rides(K.cast_(T, "crewe", H), -3.8, -26, 10, "stand", "focused")
	local me = rides(K.double(S.char, H), -0.8, -22.6, 2, "ease", "calm")
	for i, q in { { 5.6, -20.4, -8 }, { -5.8, -19.6, 8 }, { 1.6, -17.4, -2 } } do
		if others[i] and i <= K.many(3, 1) then
			rides(K.double(others[i], H), q[1], q[2], q[3], "ease")
		end
	end
	if not (juno and me) then
		return false
	end
	K.every(function()
		for _, r in riders do
			r.a:place(deck * r.at)
		end
	end)
	X.sea(K, F(keel.X, 0, keel.Z), WATER, 420, 420, SPEED, WARMSEA)
	X.wake(K, function()
		return deck
	end, WATER, 9.6, -38, 33, SPEED)
	local function on(x: number, y: number, z: number): Vector3
		return H:PointToWorldSpace(V(x, y, z))
	end
	-- the web of fire under the water: it runs out from ahead of her, brighter and brighter
	local MID = on(0, WATER - keel.Y + 0.4, -190)
	for k = 1, K.many(13, 7) do
		local a = k / 13 * pi * 2 + 0.3 * hash(k, 731)
		local list = { MID }
		for i = 1, 4 do
			local r = i * (26 + 14 * hash(k, 732 + i))
			local b = a + 0.5 * (hash(k, 741 + i) - 0.5) * i
			list[i + 1] = MID + V(cos(b) * r, 0, sin(b) * r)
		end
		crack(K, list, 5, function(t: number)
			return smooth(clamp01((t - 1.3 - 0.05 * k) / 1.9)) * (1 - clamp01((t - BLAST - 0.2) / 0.8))
		end)
	end
	local under = puff(K, HOT, 0, "glow")
	K.every(function(t: number)
		under(MID, 130 + 170 * clamp01((t - 1.3) / 3), 0.75 * smooth(clamp01((t - 1.2) / 2)) * (1 - clamp01((t - BLAST) / 1.2)), 0)
	end)
	-- columns of steam out of it, one after the other, and then all of the sea at once
	for i = 1, K.many(20, 9) do
		local a, r = i * 2.4, 30 + 130 * hash(i, 751)
		local at, t0 = MID + V(cos(a) * r, 0, sin(a) * r), 2.4 + 2.2 * (i / 20)
		for k = 1, 3 do
			local set = puff(K, STEAM:Lerp(SHADE, 0.6 * hash(i, 752 + k)), 1)
			K.over(t0 + 0.1 * k, t0 + 2.6, function(u)
				set(at + UP * (12 + (34 + 26 * k) * (1 - (1 - u) ^ 2)), 24 + 34 * u + 6 * k, 0.8 * min(1, u * 8) * (1 - u), i + u)
			end)
		end
	end
	for i = 1, 5 do
		splash(K, MID + V((i - 3) * 46, 0, 20 * hash(i, 757)), BLAST - 0.5 + 0.09 * i, 3.4)
	end
	-- WHO DOES IT (client/Films/Waker): a huge man of black stone on the sea ahead of her. He has his arm in it to the
	-- shoulder, and then he lifts
	local okW, Waker = pcall(function()
		return require(script.Parent:WaitForChild("Films"):WaitForChild("Waker")) :: any
	end)
	if okW then
		local man = Waker.model(function(size: Vector3, cf: CFrame, color: Color3, mat: any): any
			return K.part(size, cf, color, mat)
		end, K.low)
		local p = on(20, 0, -92)
		local base = F(p.X, WATER + 1.2, p.Z) * H.Rotation * A(0, rad(14), 0)
		local KNEEL = { rx = -66, la = -2, ra = 94, ls = 26, rs = 3, ll = 126, rl = 6, lo = 6, ro = 6, hx = 24, hy = 0 }
		local PULL = { rx = -14, la = 62, ra = 64, ls = 28, rs = 28, ll = 46, rl = -26, lo = 14, ro = 14, hx = 18, hy = 0 }
		local HIGH = { rx = 12, la = 156, ra = 158, ls = 28, rs = 28, ll = 4, rl = -18, lo = 13, ro = 13, hx = 24, hy = 0 }
		K.every(function(t: number)
			local a, b = smooth(clamp01((t - 2.7) / 1.5)), smooth(clamp01((t - 4.25) / 0.3))
			local pose = {}
			for k, v in KNEEL do
				pose[k] = lerp(lerp(v, PULL[k], a), HIGH[k], b)
			end
			-- (and then he isn't there any more)
			local gone = smooth(clamp01((t - 5.9) / 0.5))
			man.set(t, Waker.stand(if gone >= 1 then F(0, -900, 0) else base * F(0, 15 * gone, 0), 6 * (1 - 0.9 * gone), pose), { wind = 0.5 + 0.6 * b, halo = 1 + 0.5 * b + gone, floor = if gone >= 1 then nil else WATER + 1.2 })
		end)
	end
	-- THE MOUNTAIN: the white tears, and it stands there with the sea still running off it
	local TOP = origin + V(0, 372, -170)
	burst(K, TOP, BLAST + 0.5, 330, 130)
	for i = 1, K.many(26, 12) do
		-- (white water down its sides, from every ledge)
		local a = (i / 26 - 0.5) * 2.6 + pi / 2
		local r0, r1 = 150 + 60 * hash(i, 761), 330 + 170 * hash(i, 762)
		local p0, p1 = origin + V(cos(a) * r0 * 1.2, 250 - 0.5 * (r0 - 150), -170 + sin(a) * r0), origin + V(cos(a) * r1 * 1.25, 26, -170 + sin(a) * r1)
		local set = band(K, STEAM)
		K.over(BLAST - 0.2 + 0.4 * hash(i, 763), 7.9, function(k)
			local head = smooth(clamp01(k * 3))
			local tail = smooth(clamp01(k * 1.4 - 0.4))
			set(p0:Lerp(p1, tail), p0:Lerp(p1, head), 16 + 10 * hash(i, 764), 0.7 * (1 - k))
		end)
	end
	column(K, 30, 12, STEAM, 4.5, function(i, u)
		local a = (i / 30 - 0.5) * 2.8 + pi / 2
		return origin + V(cos(a) * 640, 10 + 70 * u, 80 + sin(a) * 560), 90 + 90 * u, 0.75 * sin(u * pi)
	end)
	for i = 1, K.many(18, 9) do
		local a = (hash(i, 771) - 0.5) * 2.4 + pi / 2
		local far = 400 + 700 * hash(i, 772)
		stone(K, TOP + V(0, 60, 0), origin + V(cos(a) * far, -4, -170 + sin(a) * far), BLAST + 0.6 + 0.5 * hash(i, 773), 1.7 + 0.8 * hash(i, 774), 3 + 3 * hash(i, 775))
	end
	local lens = Workspace.CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 24
	end, V(56, 44, 56), 70, 24)
	local set, at_ = mood(K, "crossing", 8.2)
	if set and at_ then
		P:at(BLAST - 0.1, function()
			set(at_("landing"))
		end)
	end

	-- 1. two spoons on a rail, over a sea that has begun to glow
	P:shot(2.1, api.MOVES.dolly(on(5.6, DECK + 3.2, -35.4), on(2.6, DECK + 6.4, -34.2), on(0.6, DECK + 3.4, -28), on(-0.4, DECK + 3.6, -26)), { ease = "inOut", fov = { 46, 52 }, roll = { 2, -1 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", keel, { volume = 0.6 })
	end)
	for i, q in { 0.35, 0.95, 1.2, 1.75 } do
		P:at(q, function()
			api.sound("wood.smack", on(0, DECK + 3, -29), { volume = 0.5, pitch = if i == 1 then 1.2 else 1.5 })
		end)
	end
	-- 2. from over their heads: the size of what lies down there
	P:shot(2.3, api.MOVES.dolly(on(-9, DECK + 14, 6), on(-4, DECK + 34, 20), on(0, 6, -90), on(0, 0, -190)), { ease = "inOut", fov = { 58, 66 }, roll = { -2, 1 }, collide = false })
	P:at(2.5, function()
		api.sound("earth.rumble", keel, { volume = 1, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.4)
		for _, r in riders do
			r.a:pose("brace", 8)
			r.a:mood("surprised")
		end
	end)
	-- 3. from the water beside her, up and up
	P:shot(2.3, api.MOVES.dolly(on(30, 9, 22), on(22, 14, 34), on(0, 60, -500), origin + V(0, 270, -170)), { ease = "inOut", fov = { 60, 68 }, roll = { -3, 1 }, collide = false })
	P:at(BLAST, function()
		api.sound("water.boom", MID, { volume = 1, pitch = 0.6 })
		api.sound("cine.whomp", keel, { volume = 1, pitch = 0.7 })
		api.call("CombatFx", "shake", 0.8)
	end)
	P:at(BLAST + 0.6, function()
		api.sound("fire.explode", keel, { volume = 1, pitch = 0.6 })
		api.card(P.words)
	end)
	-- 4. their faces, and she needs a bigger piece of paper
	P:shot(1.2, api.MOVES.dolly(on(1.6, DECK + 4.4, -36.5), on(0.6, DECK + 4.8, -34.6), on(-0.6, DECK + 4.4, -25), on(-0.8, DECK + 4.8, -24.6)), { ease = "out", fov = { 54, 48 }, roll = { 2, -1 }, collide = false })
	local red = K.light(on(-1, DECK + 11, -38), rgb(255, 118, 52), 0, 36) -- art: the mountain on their faces
	K.every(function(t: number)
		if red then
			red.Brightness = 2.4 * clamp01((t - BLAST - 0.6) / 0.3) * (0.85 + 0.15 * sin(t * 17))
		end
	end)
	P:at(6.72, function()
		for i, a in { me, juno, pell, crewe } do
			a:look(TOP)
			a:pose(if i == 2 then "wonder" else "back", 10)
			a:mood("surprised")
		end
	end)
	P.grade = function(t: number)
		local k = clamp01((t - BLAST) / 0.5)
		local flash = if t > BLAST + 0.55 and t < BLAST + 0.8 then 0.3 * (1 - (t - BLAST - 0.55) / 0.25) else 0
		return { sat = 0.04, con = 0.06 + 0.04 * k, bri = flash, tint = rgb(255, 250, 242):Lerp(rgb(255, 234, 218), k) } -- art: a white morning, then fire
	end
	P.handBack = { face = TOP }
	return true
end

-- ══ ACT TWO: LOWHARBOR ══
Film.DRUM = 7.9
function Film.drum(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, VERDI)
	local T = story()
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("kettlehorn", "Lowharbor")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local seat = T.drum.seat
	grounded(K, S, api)
	-- (the floor of the drum hall: the street before it comes down to it over a stair)
	local FLAT = origin.Y - 5
	do
		local ok, deep = pcall(api.probe, on(0, 20, -745), -UP, 60, S.ignore)
		FLAT = if ok and deep < 59 then origin.Y + 20 - deep else FLAT
	end
	local STREET = V(origin.X, FLAT, origin.Z - 733)
	K.look(STREET, FLAT)
	local others = X.hideReal(K, S, on(0, 0, -740), 130)
	local CUT1, CUT2 = 2.7, 4.7
	-- the sea goes: what it leaves behind runs off every roof, and its edge draws back in white
	local function level(t: number): number
		return lerp(1, -16, smooth(clamp01((t - 0.2) / 3.4)))
	end
	for i = 1, K.many(34, 14) do
		local x, z = (hash(i, 801) - 0.5) * 190, -640 - 190 * hash(i, 802)
		local set = band(K, STEAM:Lerp(rgb(150, 206, 204), hash(i, 803)), 0.6) -- art: water that runs off stone
		local top = 5 + 13 * hash(i, 804)
		K.every(function(t: number)
			local w = level(t)
			local k = if w < top then clamp01((top - w) / 5) * (1 - clamp01((t - 1.2 - 3.4 * hash(i, 805)) / 2.4)) else 0
			local at = on(x, 0, z)
			set(at + UP * top, V(at.X + 1.4 * sin(t * 3 + i), max(FLAT, origin.Y + w), at.Z + 1.2), 3 + 3 * hash(i, 806), 0.65 * k)
		end)
	end
	local edge = K.many(30, 10)
	for i = 1, edge do
		local a = i / edge * pi * 2
		local foam = band(K, WHITE)
		K.every(function(t: number)
			local w = level(t)
			local r = 1 + 0.5 * clamp01((1 - w) / 17)
			local c = on(cos(a) * 118 * r, w + 0.6, -738 + sin(a) * 104 * r)
			local way = V(-sin(a), 0, cos(a)) * (450 / edge)
			foam(c - way, c + way, 5 + 3 * sin(t * 2 + i), 0.55 * (1 - clamp01((t - 3.4) / 0.8)))
		end)
	end
	-- the lamps of the town: they never went out down there
	local lamps = K.many(10, 4)
	for i = 0, lamps - 1 do
		local at = V(origin.X + (if i % 2 == 0 then -17 else 17), FLAT + 9, origin.Z - 648 - 130 / lamps * i)
		local lamp = puff(K, rgb(140, 232, 206), 1, "glow") -- art: a lamp with something from the deep in it
		K.every(function(t: number)
			lamp(at, 13 + sin(t * 2 + i), 0.62 + 0.18 * sin(t * 5 + i * 2), 0)
		end)
	end
	column(K, 16, 7, STEAM, 5, function(i, u)
		return V(origin.X + (hash(i, 811) - 0.5) * 120, FLAT + 2 + 13 * u, origin.Z - 650 - 170 * hash(i, 812)), 14 + 22 * u, 0.34 * sin(u * pi)
	end)

	-- HIM: at the end of the street, in front of a drum bigger than he is
	local him = kin(K, S, "kk_thrum")
	if not him then
		return false
	end
	local HIS = V(origin.X + seat[1], FLAT, origin.Z + seat[2])
	him:place(flat(HIS, STREET))
	local BEAT = 0.56
	local t0 = serverNow()
	say(him, "DrumBeat", BEAT)
	say(him, "DrumT0", t0)
	-- you, and whoever climbed down with you: first down the street
	local ground = flat(STREET + V(-3, 0, 8), HIS)
	local me, all = crew(K, S, others, ground, { { 5.4, 3.4, -4 }, { -5.2, 4.6, 5 }, { 9.4, 7, -8 } }, "ease", "focused")
	if not me then
		return false
	end
	local sabine = K.cast_(T, "sabine", ground * F(4.2, 0, -1.6))
	if sabine then
		sabine:snap("ease")
		sabine:mood("surprised")
		table.insert(all, sabine)
	end
	for i, a in all do
		P:at(CUT1 + 0.02 * i, function()
			local from = a.ground.Position
			a:walk(from + V(0, 0, -11), 1.9)
		end)
	end
	-- the four copper drums: he strikes, they answer, each a beat after the other
	local Q = T.drum.answer
	local strikes = { CUT2 + 0.42, CUT2 + 0.42 + BEAT, CUT2 + 0.42 + BEAT * 1.5, CUT2 + 0.42 + BEAT * 2.5 }
	for i, q in Q.at do
		local at = V(origin.X + q[1], FLAT + 7, origin.Z + q[2])
		local glow, up = puff(K, GOLD, 2, "glow"), band(K, GOLD, 0.3)
		local t1 = strikes[i]
		K.every(function(t: number)
			local k = if t < t1 then 0 else (1 - clamp01((t - t1) / 1.1)) * 0.75 + 0.25
			glow(at, 20 + 6 * k, 0.9 * k, 0)
			up(at, at + UP * 30, 9, 0.45 * k)
		end)
		P:at(t1, function()
			api.sound("bell.hit", at, { volume = 0.9, pitch = 0.62 + 0.09 * i })
			api.sound("earth.quake", HIS, { volume = 0.5, pitch = 1.2 })
			api.call("CombatFx", "shake", 0.26)
		end)
		ripple(K, V(HIS.X, FLAT + 0.6, HIS.Z), t1, 1, 74, if i == 4 then EMBER else GOLD, 0.7)
	end
	-- (what burns in him lights the hall when he strikes)
	local fire = K.light(HIS + V(0, 13, 12), HOT, 0, 60)
	if fire then
		K.every(function(t: number)
			local k = 0
			for _, s in strikes do
				k = max(k, if t < s then 0 else 1 - clamp01((t - s) / 0.5))
			end
			fire.Brightness = 1.1 + 2.6 * k
		end)
	end
	mood(K, "drum", 18.6)

	-- 1. from over the water: under it there are lamps, in rows, and then there is no water over them
	P:shot(CUT1, api.MOVES.dolly(on(112, 64, -668), on(56, 34, -676), on(0, 0, -736), on(-4, -2, -758)), { ease = "inOut", fov = { 60, 54 }, roll = { 4, -1 }, collide = false })
	P:at(0.1, function()
		api.sound("water.flow", on(0, 0, -700), { volume = 1, range = 500, pitch = 0.7 })
		api.sound("earth.rumble", on(0, 0, -700), { volume = 0.6, range = 500, pitch = 0.6 })
	end)
	P:at(1.2, function()
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.5, pitch = 0.6 })
	end)
	-- 2. down in the street, behind you: wet stone, faces over the doors, and somebody plays
	P:shot(CUT2 - CUT1, api.MOVES.dolly((ground * F(3, 3.4, 10.5)).Position, (ground * F(1.6, 4, 3)).Position, HIS + UP * 9, HIS + UP * 11), { ease = "inOut", fov = { 56, 48 }, roll = { -2, 1 }, collide = false })
	for i = 0, 3 do
		P:at(CUT1 + 0.1 + i * BEAT * 0.9, function()
			api.sound("earth.quake", HIS, { volume = 0.35, range = 500, pitch = 1.3 })
		end)
	end
	-- 3. he hasn't seen you. He hasn't seen anybody for three hundred years
	P:at(CUT2, function()
		say(him, "DrumT0", serverNow() + 0.42 - BEAT * 0)
	end)
	P:shot(Film.DRUM - CUT2, function(k: number)
		local e = smooth(k)
		local w = rad(lerp(-64, 8, e))
		local r = lerp(30, 58, e)
		return HIS + V(sin(w) * r, lerp(6, 19, e), cos(w) * r), HIS + UP * lerp(13, 10, e)
	end, { ease = "linear", fov = { 50, 62 }, roll = { 3, -1 }, collide = false })
	P.grade = function(t: number)
		return { sat = 0.02, con = 0.08, bri = 0, tint = rgb(236, 252, 248):Lerp(rgb(255, 240, 222), clamp01((t - CUT2) / 0.6)) } -- art: green water light, then his fire
	end
	P.handBack = { face = HIS + UP * 6 }
	return true
end

-- ══ ACT THREE: THE ERUPTION ══
Film.ERUPTION = 7.9
function Film.eruption(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local T, Story = story()
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("kettlehorn", "Land")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local BEACH = on(-6, 7, 596)
	do
		local ok, deep = pcall(api.probe, BEACH + UP * 40, -UP, 60, S.ignore)
		BEACH = if ok and deep < 59 then BEACH + UP * (40 - deep) else BEACH
	end
	K.look(BEACH, BEACH.Y)
	grounded(K, S, api)
	local others = X.hideReal(K, S, BEACH, 90)
	local WAY = T.blow.way
	local total = (Story.along(WAY, math.huge))
	local function at(s: number): CFrame
		local _, p, dir = Story.along(WAY, s)
		return CFrame.lookAt(origin + p, origin + p + dir)
	end
	local BLAST, CUT1, CUT2, CUT3 = 1.75, 1.7, 3.7, 5.9
	local FACE, TOP = on(20, 190, 96), on(0, 372, -170)

	-- the crack in the face: from the rim down to the foot, one bend after another
	for k = 0, 2 do
		local list = {}
		for i = 0, 6 do
			local p = at(total * (1 - i / 6.5)).Position
			list[i + 1] = p + V((k - 1) * 34 * sin(i * 1.7 + k) * (i / 6), 3 + (if k == 1 then 0 else 4), 0)
		end
		crack(K, list, if k == 1 then 12 else 5, function(t: number)
			return if t < BLAST then smooth(clamp01((t - 0.15 - 0.12 * k) / 1.3)) else 1 - clamp01((t - BLAST) / 1.4)
		end)
	end
	-- (small stones float up off the ground before it, and hang there)
	for i = 1, K.many(26, 10) do
		local q = K.part(V(1, 0.8, 1.1) * (0.6 + 1.3 * hash(i, 821)), F(0, -900, 0), BASALT, M.Basalt, 0, "WedgePart")
		local p0 = on(-60 + 130 * hash(i, 822), 40 + 40 * hash(i, 823), 380 + 90 * hash(i, 824))
		K.every(function(t: number)
			local up = 16 * smooth(clamp01((t - 0.2) / 1.5))
			q.CFrame = if t > CUT1 then F(0, -900, 0) else F(p0 + UP * up * (0.4 + hash(i, 825))) * A(t + i, i, t * 0.7)
		end)
	end
	-- THE BLAST: out of the face, toward you, and out of the top
	burst(K, FACE, BLAST, 190, 90, V(0, 0, 0.55))
	burst(K, TOP, BLAST + 0.1, 330, 120)
	for i = 1, K.many(26, 12) do
		local a = (hash(i, 831) - 0.5) * 2.5 + pi / 2
		local far = 230 + 520 * hash(i, 832)
		local goal = on(cos(a) * far, 6, 90 + sin(a) * far)
		stone(K, FACE + V(0, 40, 0), goal, BLAST + 0.05 + 0.4 * hash(i, 833), 1.3 + 1.1 * hash(i, 834), 2.4 + 3.6 * hash(i, 835))
	end
	ripple(K, on(0, 12, 420), BLAST, 1.5, 330, rgb(255, 214, 180), 0.6) -- art: the push of it, over the sand
	-- what comes out: down every bend of what will be the way
	local run1 = J.river(K, at, { from = total - 4, to = 30, t0 = BLAST + 0.35, warn = 0, speed = 210, wide = 26, gap = if K.low then 26 else 13 })
	local run2 = J.river(K, at, { from = 300, to = 96, t0 = CUT2 - 0.2, warn = 0, speed = 92, wide = 20, gap = if K.low then 14 else 8 })
	K.every(function(t: number)
		run1(if t < CUT2 then t else 1e6)
		run2(if t < CUT3 then t else 1e6)
	end)
	-- where it goes cold it steams
	column(K, 24, 10, STEAM, 2.6, function(i, u)
		local p = at(total * (0.06 + 0.9 * hash(i, 841))).Position
		return p + V((hash(i, 842) - 0.5) * 30, 3 + 34 * u, 6), 16 + 34 * u, 0.6 * sin(u * pi)
	end)

	-- you, on the sand
	local ground = flat(BEACH, FACE)
	local me, all = crew(K, S, others, ground, { { 6.4, 2, -4 }, { -6.2, 3.4, 5 }, { 11, 5, -8 } }, "ease", "surprised")
	if not me then
		return false
	end
	local juno, pell = K.cast_(T, "juno", ground * F(-10, 0, 1.4)), K.cast_(T, "pell", ground * F(-13.4, 0, 2.6))
	for i, a in { juno, pell } do
		if a then
			a:snap(if i == 1 then "wonder" else "ease")
			a:mood("afraid")
			table.insert(all, a)
		end
	end
	for _, a in all do
		a:look(FACE)
	end
	local heat = K.light(BEACH + V(0, 12, -16), EMBER, 0, 60)
	if heat then
		K.every(function(t: number)
			heat.Brightness = if t > BLAST and t < CUT2 then 3.2 * (1 - 0.6 * clamp01((t - BLAST) / 1.6)) * (0.9 + 0.1 * sin(t * 21)) else 0
		end)
	end
	-- THE ONE WHO SWIMS IN IT: over the new way, once, from one side to the other
	local mother = kin(K, S, "kk_rivermaw", 1.5)
	if mother then
		local s0 = at(150)
		local a0, a1 = (s0 * F(-42, -12, -8)).Position, (s0 * F(38, -16, 6)).Position
		K.every(function(t: number)
			local k = (t - CUT3 - 0.35) / 1.25
			if k <= 0 or k >= 1 then
				mother:place(F(0, -900, 0))
				return
			end
			local function p(u: number): Vector3
				return a0:Lerp(a1, u) + UP * 46 * sin(u * pi)
			end
			mother:place(CFrame.lookAt(p(k), p(k + 0.03)))
		end)
		for i, q in { { a0, CUT3 + 0.4 }, { a1, CUT3 + 1.5 } } do
			for k = 1, K.many(9, 5) do
				local set = puff(K, if k % 2 == 0 then GOLD else HOT, 2, "fire")
				local a = k * 2.4
				K.over(q[2], q[2] + 0.8, function(u)
					set((q[1] :: Vector3) + V(cos(a) * 15 * u, 12 + 36 * u * (1 - u) * 1.6, sin(a) * 15 * u), 13 - 6 * u, 0.95 * (1 - u), k + u * 4)
				end)
			end
			P:at(q[2] :: number, function()
				api.sound("fire.burst", q[1], { volume = 1, range = 500, pitch = 0.7 + 0.1 * i })
			end)
		end
	end
	local lens = Workspace.CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 22
	end, V(50, 40, 50), 120, 36)
	local set, at_ = mood(K, "breath", 18)
	if set and at_ then
		P:at(BLAST, function()
			set(at_("eruption"))
		end)
	end

	-- 1. the face of it, close: it draws a last breath
	P:shot(CUT1, api.MOVES.dolly(on(-92, 66, 480), on(-58, 56, 446), on(10, 90, 300), on(18, 150, 180)), { ease = "inOut", fov = { 52, 60 }, roll = { 3, -1 }, collide = false })
	P:at(0.1, function()
		api.sound("earth.rumble", FACE, { volume = 0.7, range = 900, pitch = 0.5 })
	end)
	P:at(CUT1 - 0.35, function()
		api.sound("wind.suck", nil, { volume = 0.7, pitch = 0.7 })
	end)
	-- 2. from behind you: everything there is, at once
	P:shot(CUT2 - CUT1, api.MOVES.dolly((ground * F(5, 3, 13)).Position, (ground * F(7.4, 5.4, 19)).Position, on(6, 128, 200), on(4, 214, 60)), { ease = "outExpo", fov = { 62, 72 }, roll = { -2, 2 }, collide = false })
	P:at(BLAST, function()
		api.sound("cine.boom", nil, { volume = 1, pitch = 0.7 })
		api.sound("fire.explode", FACE, { volume = 1, range = 1600, pitch = 0.5 })
		api.sound("thunder", nil, { volume = 0.8, pitch = 0.7 })
		api.call("CombatFx", "shake", 1)
		for i, a in all do
			a:pose(if i % 2 == 0 then "flinch" else "brace", 14)
			a:mood("afraid")
		end
	end)
	-- 3. low beside the way: it comes round the bend at you
	local e1, e2 = (at(176) * F(15, 5, 0)).Position, (at(140) * F(17, 8, 0)).Position
	P:shot(CUT3 - CUT2, function(k: number)
		local front = max(118, 300 - 92 * (k * (CUT3 - CUT2) + 0.2))
		return e1:Lerp(e2, k) + V(0.2 * sin(k * 41), 0.16 * sin(k * 53), 0), (at(front + 8) * F(-2, 4, 0)).Position
	end, { ease = "linear", fov = { 60, 66 }, roll = { -3, 3 }, collide = false })
	P:at(CUT2 + 0.25, function()
		api.sound("fire.whoosh", e1, { volume = 1, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.5)
	end)
	-- 4. it has gone cold already, and it is a road. Something lives in it
	P:shot(Film.ERUPTION - CUT3, api.MOVES.dolly((at(92) * F(9, 6, 0)).Position, (at(78) * F(5, 8, 4)).Position, (at(156) * F(0, 8, 0)).Position, (at(330) * F(0, 18, 0)).Position), { ease = "inOut", fov = { 62, 56 }, roll = { 2, 0 }, collide = false })
	P:at(CUT3 + 0.55, function()
		api.card(P.words)
	end)
	P.grade = function(t: number)
		local flash = if t >= BLAST and t < BLAST + 0.35 then 0.75 * (1 - (t - BLAST) / 0.35) ^ 1.6 else 0
		return { sat = 0.06, con = 0.08, bri = flash, tint = rgb(255, 240, 230) } -- art: firelight
	end
	P.handBack = { face = FACE }
	return true
end

-- ══ ACT FOUR: OLD BELLOWS ══
-- the crater as all three of his films need it: himself, his fire, who stands before him
local function crater(P: any, S: any, d: any, api: any): any
	local K = X.stage(P, S, api, EMBER)
	local T, Story = story()
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("kettlehorn", "Crater")) then
		return nil
	end
	local seat, hall = origin + SEAT, origin + HALL
	K.look(hall, origin.Y + FLOOR)
	grounded(K, S, api)
	local others = X.hideReal(K, S, origin + V(0, FLOOR, -160), 150, if typeof(d.body) == "Instance" then { d.body } else nil)
	local him = kin(K, S, "kk_bellows")
	if not him then
		return nil
	end
	local C: any = { K = K, T = T, Story = Story, origin = origin, seat = seat, hall = hall, others = others, him = him, down = 0, lean = 0, turn = 0 }
	C.ground = flat(seat, hall)
	function C.on(x: number, y: number, z: number): Vector3
		return origin + V(x, FLOOR + y, z)
	end
	-- (down: how deep he still is in his pit)
	K.every(function(t: number)
		him:place(C.ground * F(0, -C.down, 0) * A(C.lean, C.turn, 0.012 * sin(t * 1.4)))
	end)
	-- the light he throws from between his ribs
	C.fire = K.light(C.on(0, 34, -196), HOT, 0, 60)
	C.glow = puff(K, HOT, 0, "glow")
	-- what drips off him: gobs of lava from his shoulders and arms, while he is new
	function C.drips(from: number, to: number)
		for i = 1, K.many(26, 10) do
			local set = band(K, if i % 3 == 0 then GOLD else HOT, 1.6)
			local x, z = (hash(i, 851) - 0.5) * 60, (hash(i, 852) - 0.35) * 26
			local period, late = 0.9 + 0.7 * hash(i, 853), hash(i, 854)
			K.every(function(t: number)
				local u = (t / period + late) % 1
				local on = if t > from and t < to then 1 else 0
				local top = C.ground.Position + V(x, 58 - abs(x) * 0.5 - C.down, 10 + z)
				local fall = 46 * u * u
				set(top - UP * fall, top - UP * (fall + 3 + 9 * u), 2.4 + 1.4 * hash(i, 855), if top.Y - fall < C.ground.Position.Y then 0 else 0.9 * on)
			end)
		end
	end
	local lens = Workspace.CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 22
	end, V(50, 40, 50), 80, 26)
	return C
end

Film.WAKES = 7.9
function Film.wakes(P: any, S: any, d: any, api: any): boolean
	local C = crater(P, S, d, api)
	if not C then
		return false
	end
	local K, on, him = C.K, C.on, C.him
	local CUT1, CUT2, CUT3 = 1.6, 4.3, 6.2
	C.down = 96
	local ground = flat(on(-2, 0, -124), C.seat)
	local me, all = crew(K, S, C.others, ground, { { 7, 2.4, -4 }, { -6.6, 3.8, 5 }, { 12, 5, -8 } }, "brace", "resolute")
	if not me then
		return false
	end
	local juno = K.cast_(C.T, "juno", ground * F(-13, 0, 6))
	if juno then
		juno:snap("huddle")
		juno:mood("afraid")
	end
	-- the pit: rings in the lava, a hump, a hand; then all of him
	for i = 0, 2 do
		ripple(K, on(0, LAKE + 0.4, -242), 0.15 + 0.42 * i, 1, 34, GOLD, 0.9)
	end
	column(K, 20, 8, STEAM, 2.4, function(i, u)
		local a = i * 2.4
		return on(cos(a) * 34, LAKE + 42 * u, -242 + sin(a) * 28), 14 + 32 * u, 0.5 * sin(u * pi)
	end)
	say(him, "Breath", "rest")
	him:hold({ ArmR = A(rad(150), 0, rad(8)), ForeR = A(rad(26), 0, 0) }, 60)
	K.every(function(t: number)
		-- (one arm up to the elbow; it falls on the rim; then he pushes)
		local hand = smooth(clamp01((t - 0.7) / 0.7))
		local up = smooth(clamp01((t - CUT1 - 0.1) / 2.3))
		C.down = lerp(lerp(96, 62, hand), 0, up)
		C.lean = -0.16 * sin(up * pi)
		if C.fire then
			local breath = if t > CUT2 then 1 + 0.9 * smooth(clamp01((t - CUT2) / 1.6)) else 0.6 * up
			C.fire.Brightness = 2.4 * breath * (0.92 + 0.08 * sin(t * 13))
		end
		C.glow(on(0, 32 - C.down, -214), 78, 0.24 * up + (if t > CUT2 and t < CUT3 then 0.14 * clamp01((t - CUT2) / 1.4) else 0), 0)
	end)
	P:at(CUT1 + 0.25, function()
		him:hold({ ArmR = A(rad(64), 0, rad(34)), ForeR = A(rad(40), 0, 0), ArmL = A(rad(64), 0, rad(-34)), ForeL = A(rad(40), 0, 0), Head = A(rad(-24), 0, 0) }, 5)
	end)
	P:at(CUT1 + 1.9, function()
		him:hold({}, 3)
	end)
	C.drips(CUT1 - 0.4, 6.4)
	-- (rocks come down off the rim as he passes it)
	for i = 1, K.many(20, 8) do
		local s = 1.6 + 4 * hash(i, 861)
		local q = K.part(V(s, s * 0.8, s * 1.1), F(0, -900, 0), BASALT, M.Basalt, 0, "WedgePart")
		local a = (hash(i, 862) - 0.5) * 2.6 - pi / 2
		local p0 = on(cos(a) * 96, 50 + 40 * hash(i, 863), -200 + sin(a) * 58)
		K.over(CUT1 + 0.3 + 1.6 * hash(i, 864), CUT1 + 1.9 + 1.6 * hash(i, 864), function(k)
			q.CFrame = if k <= 0 or k >= 1 then F(0, -900, 0) else F(p0 + V(-cos(a) * 26 * k, -78 * k * k, 26 * k)) * A(k * 7 + i, i, k * 4)
		end)
	end
	-- the breath: everything small in the crater goes to him
	for i = 1, K.many(40, 16) do
		local q = K.egg(V(1, 0.7, 0.8) * (0.4 + 1 * hash(i, 871)), F(0, -900, 0), if i % 4 == 0 then HOT else BASALT, if i % 4 == 0 then M.Neon else M.Slate)
		local from = on((hash(i, 872) - 0.5) * 130, 1 + 6 * hash(i, 873), -100 - 70 * hash(i, 874))
		local t1 = CUT2 + 0.1 + 1.2 * hash(i, 875)
		K.over(t1, t1 + 0.7, function(k)
			local mouth = on(0, 40, -212)
			q.CFrame = if k <= 0 or k >= 1 then F(0, -900, 0) else F(from:Lerp(mouth, k * k) + UP * 16 * sin(k * pi)) * A(k * 12, i, 0)
		end)
	end
	P:at(CUT2, function()
		say(him, "BreathFor", 1.7)
		say(him, "BreathT0", serverNow())
		say(him, "Breath", "in")
		say(him, "Open", true)
	end)
	P:at(CUT3 - 0.1, function()
		say(him, "Open", nil)
		say(him, "BreathT0", serverNow())
		say(him, "Breath", "out")
	end)
	-- and out again: over the whole floor, and up
	for i = 1, K.many(34, 14) do
		local set = puff(K, HOT, 1, if i % 3 == 0 then "glow" else "fire")
		local a = (hash(i, 881) - 0.5) * 2.2 + pi / 2
		local t1 = CUT3 + 0.5 * hash(i, 882)
		K.over(t1, t1 + 1.1, function(k)
			local far = 20 + 120 * (1 - (1 - k) ^ 2)
			set(on(cos(a) * far, 26 * (1 - k) ^ 2 + 3 + 9 * k, -206 + sin(a) * far), 16 + 26 * k, 0.9 * (1 - k), i + k * 3, GOLD:Lerp(DEEP, k))
		end)
	end
	mood(K, "finale", 20.4)

	-- 1. low over the lava. It moves, and it shouldn't: there's no wind in here
	P:shot(CUT1, api.MOVES.dolly(on(-40, 7, -178), on(-24, 11, -170), on(0, 3, -240), on(2, 16, -238)), { ease = "inOut", fov = { 52, 58 }, roll = { 3, 0 }, collide = false })
	P:at(0.15, function()
		api.sound("earth.rumble", C.seat, { volume = 1, range = 600, pitch = 0.5 })
		api.sound("heart", nil, { volume = 0.6, pitch = 0.6 })
	end)
	P:at(1.25, function()
		api.sound("giant.fist", C.seat, { volume = 1, range = 600, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.6)
	end)
	-- 2. from behind you, down on the ground: he gets up, and up, and up
	P:shot(CUT2 - CUT1, api.MOVES.dolly((ground * F(4.6, 5, 11)).Position, (ground * F(6.6, 6.6, 15)).Position, on(0, 8, -232), on(0, 38, -226)), { ease = "inOut", fov = { 56, 50 }, roll = { -2, 2 }, collide = false })
	P:at(CUT1 + 0.2, function()
		api.sound("golem.roar", C.seat, { volume = 1, range = 700, pitch = 0.5 })
		api.sound("earth.quake", C.seat, { volume = 1, range = 700, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.8)
		for i, a in all do
			a:look(on(0, 60, -230))
			a:pose(if i == 1 then "back" else "flinch", 6)
			a:mood("surprised")
		end
	end)
	-- 3. his ribs open, and what is behind them is white
	P:shot(CUT3 - CUT2, api.MOVES.dolly(on(26, 22, -152), on(12, 33, -166), on(0, 36, -230), on(0, 34, -230)), { ease = "inOut", fov = { 50, 58 }, roll = { 3, -1 }, collide = false })
	P:at(CUT2 + 0.05, function()
		api.sound("wind.suck", on(0, 30, -200), { volume = 1, range = 700, pitch = 0.5 })
	end)
	-- 4. from the rim: how small everybody is
	P:shot(Film.WAKES - CUT3, api.MOVES.dolly(on(-34, 46, -100), on(-58, 60, -112), on(2, 30, -232), on(4, 24, -206)), { ease = "out", fov = { 56, 64 }, roll = { -2, 1 }, collide = false })
	P:at(CUT3, function()
		api.sound("dragon.roar", C.seat, { volume = 1, range = 900, pitch = 0.45 })
		api.sound("fire.explode", C.seat, { volume = 0.9, range = 900, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.9)
	end)
	P:at(CUT3 + 0.35, function()
		api.card(P.words)
	end)
	P.grade = function(t: number)
		local flash = if t >= CUT3 and t < CUT3 + 0.3 then 0.4 * (1 - (t - CUT3) / 0.3) else 0
		return { sat = 0.06, con = 0.08, bri = flash, tint = rgb(255, 240, 230) } -- art: firelight
	end
	P.handBack = { face = on(0, 30, -230) }
	return true
end

Film.RISES = 4.9
function Film.rises(P: any, S: any, d: any, api: any): boolean
	local C = crater(P, S, d, api)
	if not C then
		return false
	end
	local K, on, him = C.K, C.on, C.him
	local CUT1 = 1.7
	local Rules = X.shared("Games", "BitLeveling", "LavaRules")
	local one, two = Rules and Rules.HEXES[6] or { x = 15, z = -140 }, Rules and Rules.HEXES[5] or { x = -15, z = -140 }
	local SLAB = C.origin + V(one.x + 2, FLOOR, one.z)
	local ground = flat(SLAB, C.seat)
	local me = crew(K, S, {}, ground, {}, "brace", "resolute")
	if not me then
		return false
	end
	say(him, "Breath", "hold")
	say(him, "Open", true)
	-- both fists on the rim, and he pushes: his whole back comes out of the ground
	him:hold({ ArmR = A(rad(58), 0, rad(26)), ForeR = A(rad(18), 0, 0), ArmL = A(rad(58), 0, rad(-26)), ForeL = A(rad(18), 0, 0), Head = A(rad(-22), 0, 0) }, 9)
	K.every(function(t: number)
		local up = smooth(clamp01((t - 0.7) / 2.2))
		C.down = 8 - 22 * up
		C.lean = 0.2 - 0.26 * up
		C.glow(on(0, 36 + 14 * up, -210), 90, 0.5 + 0.2 * sin(t * 5), 0)
		if C.fire then
			C.fire.Brightness = 2.6 + 0.4 * sin(t * 17)
		end
	end)
	P:at(2.4, function()
		him:hold({ ArmR = A(rad(150), 0, rad(38)), ForeR = A(rad(20), 0, 0), ArmL = A(rad(150), 0, rad(-38)), ForeL = A(rad(20), 0, 0), Head = A(rad(20), 0, 0) }, 6)
	end)
	C.drips(0.4, 4.9)
	for i = 1, K.many(24, 10) do
		-- (the lava stands up round him like a wall, and comes down over everything that isn't high)
		local set = puff(K, HOT, 1, if i % 3 == 0 then "glow" else "fire")
		local a = i / 24 * pi * 2
		local t1 = 1.3 + 0.25 * hash(i, 891)
		K.over(t1, t1 + 2.4, function(k)
			local r = 32 + 62 * k
			set(on(cos(a) * r, LAKE + 38 * sin(min(1, k * 1.2) * pi) * (0.6 + 0.4 * hash(i, 892)), -242 + sin(a) * r), 24 + 12 * k, 0.9 * (1 - k) ^ 0.7, i + k * 3, GOLD:Lerp(EMBER, k))
		end)
	end
	ripple(K, on(0, LAKE + 0.4, -242), 1.4, 1.6, 60, GOLD, 0.9)
	-- the stone right beside yours starts to glow
	local hot = puff(K, EMBER, 2, "glow")
	K.every(function(t: number)
		hot(C.origin + V(two.x, FLOOR + 2, two.z), 40, 0.8 * clamp01((t - 2.6) / 0.8), 0)
	end)
	mood(K, "finale", 20.4)
	-- 1. a fist on the edge, big as a house
	P:shot(CUT1, api.MOVES.dolly(on(-52, 7, -174), on(-44, 12, -166), on(-22, 12, -214), on(-10, 40, -224)), { ease = "inOut", fov = { 56, 64 }, roll = { 4, 0 }, collide = false })
	P:at(0.3, function()
		api.sound("earth.quake", C.seat, { volume = 1, range = 700, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.7)
	end)
	-- 2. over your shoulder, off the one safe stone: he fills everything
	P:shot(Film.RISES - CUT1, api.MOVES.dolly((ground * F(4.4, 3.4, 9)).Position, (ground * F(7.4, 5.4, 17)).Position, on(0, 30, -230), on(0, 58, -230)), { ease = "inOut", fov = { 62, 72 }, roll = { -3, 2 }, collide = false })
	P:at(CUT1 + 0.6, function()
		api.sound("dragon.roar", C.seat, { volume = 1, range = 900, pitch = 0.4 })
		api.sound("golem.roar", C.seat, { volume = 1, range = 900, pitch = 0.45 })
		api.call("CombatFx", "shake", 1)
		me:pose("flinch", 12)
	end)
	P:at(CUT1 + 0.9, function()
		api.card(P.words)
	end)
	P.grade = function(_t: number)
		return { sat = 0.08, con = 0.1, tint = rgb(255, 236, 224) } -- art: nothing but fire
	end
	P.handBack = { face = on(0, 34, -230) }
	return true
end

-- he climbs out over the broken rim in the northeast, and the lake comes up after him with what is left of the floor
Film.CLIMBS = 5.9
function Film.climbs(P: any, S: any, d: any, api: any): boolean
	local C = crater(P, S, d, api)
	if not C then
		return false
	end
	local K, on, him, origin = C.K, C.on, C.him, C.origin
	local CUT1, CUT2 = 2, 3.8
	local Rules = X.shared("Games", "BitLeveling", "LavaRules")
	local T = C.T.bellows
	local seat = C.seat
	local rim = origin + V(T.rim[1], T.sits + T.lift, T.rim[2])
	local over = origin + V(T.over[1], T.sits + T.lift, T.over[2])
	local from, to = C.ground, flat(rim, over)
	local stone_ = Rules and Rules.HEXES[25] or { x = 75, z = -192 }
	local function lift(t: number): number
		return T.lift * smooth(clamp01((t - 0.1) / 3.3))
	end
	local function under(t: number): CFrame
		local p = origin + V(stone_.x, FLOOR + lift(t), stone_.z)
		return flat(p, V(rim.X, p.Y, rim.Z))
	end
	local me = crew(K, S, {}, under(0), {}, "brace", "resolute")
	if not me then
		return false
	end
	-- (the stone that goes up under you: the real one may still lie where it lay when the film starts)
	local column_ = {}
	for i = 1, 3 do
		column_[i] = K.part(V(15, 52, 8.66), F(0, -900, 0), BASALT, M.Basalt)
	end
	me.floor = nil
	local heap = {}
	for i = 1, 21 do
		local s = 26 + 9 * hash(i, 931)
		heap[i] = K.egg(V(s, 13, s * 0.86) * (if i % 3 == 0 then 0.94 else 1), F(0, -900, 0), if i % 3 == 0 then HOT else BASALT, if i % 3 == 0 then M.Neon else M.Basalt)
	end
	say(him, "Breath", "hold")
	say(him, "Open", true)
	him:hold({ ArmR = A(rad(160), 0, rad(18)), ForeR = A(rad(16), 0, 0), ArmL = A(rad(40), 0, rad(-20)), ForeL = A(rad(20), 0, 0), Head = A(rad(-28), 0, 0) }, 7)
	K.every(function(t: number)
		-- (one arm over the rim, then the rest of him: he goes up in two heaves)
		local a, b = smooth(clamp01((t - 0.3) / 1.4)), smooth(clamp01((t - CUT1 - 0.1) / 1.5))
		local k = 0.45 * a + 0.55 * b
		C.ground = from:Lerp(to, k) + UP * 14 * sin(k * pi)
		C.down = 0
		C.lean = -0.22 * sin(clamp01((t - 0.3) / 3) * pi) + 0.05
		me:place(under(t))
		for i, q in column_ do
			q.CFrame = F(under(t).Position - UP * (26.02 + 0.01 * i)) * A(0, i * pi / 3, 0)
		end
		C.glow(C.ground.Position + UP * 36 + C.ground.LookVector * 20, 70, 0.2 + 0.06 * sin(t * 5), 0)
		-- (what he stands on: the lake comes up under him, crust and all)
		for i, q in heap do
			local down = 7 + 7.5 * ((i - 1) // 3)
			local a = i * 2.1 + down * 0.05
			local wide = if i % 3 == 0 then 6 else 13
			q.CFrame = F(C.ground.Position + V(cos(a) * wide, -down + 1.2 * sin(t * 3 + i), sin(a) * wide)) * A(0.2 * sin(i * 3), a, 0.2 * cos(i * 5))
		end
		if C.fire then
			C.fire.Brightness = 2.4 + 0.5 * sin(t * 15)
		end
	end)
	P:at(CUT1 + 0.35, function()
		him:hold({ ArmR = A(rad(70), 0, rad(44)), ForeR = A(rad(30), 0, 0), ArmL = A(rad(150), 0, rad(-20)), ForeL = A(rad(16), 0, 0), Head = A(rad(-10), 0, 0) }, 7)
	end)
	P:at(CUT2 + 0.5, function()
		him:hold({ ArmR = A(rad(60), 0, rad(46)), ForeR = A(rad(30), 0, 0), ArmL = A(rad(60), 0, rad(-46)), ForeL = A(rad(30), 0, 0), Head = A(rad(14), 0, 0) }, 4)
	end)
	C.drips(0.2, 5.9)
	-- (what he breaks out of the rim goes down the outside of the mountain, and into the lake)
	for i = 1, K.many(30, 12) do
		local s = 2 + 6 * hash(i, 921)
		local q = K.part(V(s, s * 0.8, s * 1.1), F(0, -900, 0), BASALT, M.Basalt, 0, "WedgePart")
		local out = if i % 3 == 0 then V(30, 0, -30) else V(-34, 0, 26)
		local p0 = origin + V(112 + 26 * (hash(i, 922) - 0.5), 330 + 8 * hash(i, 923), -262 + 26 * (hash(i, 924) - 0.5))
		local t1 = (if i % 2 == 0 then 1.4 else CUT1 + 0.5) + 0.7 * hash(i, 925)
		K.over(t1, t1 + 2, function(k)
			q.CFrame = if k <= 0 or k >= 1 then F(0, -900, 0) else F(p0 + out * k + UP * (16 * k - 90 * k * k)) * A(k * 7 + i, i, k * 4)
		end)
	end
	column(K, 26, 10, SMOKE, 2.6, function(i, u)
		local a = i * 2.4
		return origin + V(112 + cos(a) * 26, 300 + 80 * u, -258 + sin(a) * 24), 18 + 40 * u, 0.42 * sin(u * pi)
	end)
	mood(K, "finale", 20.4)
	-- 1. from over the lake as it comes up: a hand goes over the edge of the world
	P:shot(CUT1, api.MOVES.dolly(on(-26, 13, -150), on(-14, 46, -158), on(30, 40, -236), on(70, 74, -246)), { ease = "inOut", fov = { 62, 68 }, roll = { 3, -1 }, collide = false })
	P:at(0.25, function()
		api.sound("golem.roar", seat, { volume = 1, range = 900, pitch = 0.45 })
		api.sound("earth.quake", seat, { volume = 1, range = 900, pitch = 0.55 })
		api.call("CombatFx", "shake", 0.8)
	end)
	-- 2. from over the lake: horns first, then the whole of him goes over the edge, against the sky
	P:shot(CUT2 - CUT1, api.MOVES.dolly(on(14, 66, -166), on(-8, 78, -146), on(74, 66, -246), on(106, 84, -250)), { ease = "inOut", fov = { 48, 56 }, roll = { -2, 2 }, collide = false })
	P:at(CUT1 + 0.2, function()
		api.sound("giant.fist", rim, { volume = 1, range = 900, pitch = 0.5 })
		api.sound("earth.crack", rim, { volume = 1, range = 900, pitch = 0.6 })
		api.call("CombatFx", "shake", 1)
	end)
	-- 3. over your shoulder, on a stone that is still going up: he leans over the edge and looks down
	local e = under(5)
	P:shot(Film.CLIMBS - CUT2, api.MOVES.dolly((e * F(-4.6, 3.6, 11)).Position, (e * F(-7, 5.4, 18)).Position, rim + UP * 30, rim + UP * 36), { ease = "inOut", fov = { 64, 72 }, roll = { 2, -2 }, collide = false })
	P:at(CUT2 + 0.3, function()
		api.sound("dragon.roar", rim, { volume = 1, range = 900, pitch = 0.42 })
		me:pose("flinch", 8)
	end)
	P:at(CUT2 + 0.6, function()
		api.card(P.words)
	end)
	P.grade = function(_t: number)
		return { sat = 0.08, con = 0.1, tint = rgb(255, 238, 226) } -- art: fire, and a night sky behind it
	end
	P.handBack = { face = rim + UP * 30 }
	return true
end

Film.SLEEPS = 7.95
function Film.sleeps(P: any, S: any, d: any, api: any): boolean
	local C = crater(P, S, d, api)
	if not C then
		return false
	end
	local K, on, him = C.K, C.on, C.him
	local CUT1, OVER, CUT2 = 2.4, 3.9, 6
	-- (the lake may still stand at the rim, where he was fought: down here it has gone)
	local okL, World = pcall(function()
		return require(script.Parent:WaitForChild("LavaWorld")) :: any
	end)
	if okL and World.quiet then
		World.quiet(true)
		P.cleanup = P.cleanup or {}
		table.insert(P.cleanup, function()
			World.quiet(false)
		end)
	end
	-- two spoons and a stone
	local GIRL = on(-6, 0, -108)
	local ground = flat(GIRL, C.seat)
	local juno = K.cast_(C.T, "juno", ground)
	local me = K.double(S.char, ground * F(7.4, 0, 5) * A(0, rad(-6), 0))
	if not (juno and me) then
		return false
	end
	me:snap("ease")
	me:mood("calm")
	me:look(on(0, 40, -230))
	juno:snap({ root = { 26, 0, 0, 1 }, neck = { 6, 0, 0 }, ra = { 76, -6, 0 }, la = { 70, -6, 0 }, rl = { 62, 6 }, ll = { 40, 8 } })
	juno:mood("calm")
	for i, q in { { 0, 0.55, -3.2, 3.6, 1.9, 2.8 }, { -1.5, 0.2, -3.7, 2.4, 1.3, 2 }, { 1.4, 0.15, -2.9, 2, 1.1, 1.7 }, { 0.5, 0.2, -4.4, 2.2, 1.2, 1.6 } } do
		K.egg(V(q[4], q[5], q[6]), ground * F(q[1], q[2], q[3]) * A(0.06 * i, i * 1.3, -0.05 * i), rgb(98, 92, 98):Lerp(rgb(70, 64, 72), i % 2 * 0.6), M.Basalt) -- art: an old stone, and what broke off it
	end
	local TAPS = { 0.3, 0.95, 1.22, 1.85, 2.9, 3.55, 3.82, 4.45 }
	local spoon = {}
	for i = 1, 2 do
		spoon[i] = { K.part(V(0.14, 0.14, 1.5), F(0, -900, 0), rgb(206, 206, 212), M.Metal), K.egg(V(0.44, 0.16, 0.6), F(0, -900, 0), rgb(214, 214, 220), M.Metal) } -- art: a spoon
	end
	K.every(function(t: number)
		for i, q in spoon do
			local hit = 0
			for k, s in TAPS do
				if k % 2 == i % 2 then
					hit = max(hit, if t < s then clamp01(1 - (s - t) / 0.22) * 0.999 else clamp01(1 - (t - s) / 0.22))
				end
			end
			-- (up before it, down on it)
			local side = if i == 1 then 0.7 else -0.7
			local cf = ground * F(side, 3.2 - 1.2 * hit, -2.1) * A(-0.2 - 0.75 * hit, side * 0.3, 0)
			q[1].CFrame, q[2].CFrame = cf * F(0, 0, -0.7), cf * F(0, 0, -1.6)
		end
	end)
	for k, s in TAPS do
		P:at(s, function()
			api.sound("bell.chime", GIRL, { volume = 0.7, range = 300, pitch = if k % 4 == 1 then 0.9 else 1.15 })
			api.sound("wood.smack", GIRL, { volume = 0.35, range = 300, pitch = 1.6 })
		end)
		ripple(K, GIRL + V(0, 0.5, -3), s, 1.5, 120, GOLD, 0.6 * (1 - 0.06 * k))
	end
	-- HIM: he hears it. What burns in him goes down, his head goes down, and then he is a hill
	say(him, "Breath", "rest")
	K.every(function(t: number)
		local k = smooth(clamp01((t - 2.6) / 3.2))
		C.down = 26 * k
		C.lean = 0.2 * k
		local beat = 0.5 + 0.5 * sin(t * 4.4)
		C.glow(on(0, 32 - 20 * k, -210), 76, (0.26 + 0.08 * beat) * (1 - k), 0)
		if C.fire then
			C.fire.Brightness = 2.2 * (1 - k) * (0.9 + 0.1 * beat)
		end
	end)
	P:at(2.6, function()
		him:hold({ Head = A(rad(-30), 0, rad(6)), ArmR = A(rad(66), 0, rad(-22)), ForeR = A(rad(64), 0, 0), ArmL = A(rad(66), 0, rad(22)), ForeL = A(rad(64), 0, 0) }, 1.5)
	end)
	P:at(3.8, function()
		say(him, "Cold", true)
	end)
	-- (his last breath: one, small, and white)
	for i = 1, K.many(14, 7) do
		local set = puff(K, STEAM:Lerp(SHADE, 0.4 * hash(i, 901)), 2)
		K.over(4.6 + 0.1 * i, 7.95, function(k)
			set(on(3 * sin(i * 2) + 9 * k, 40 + 34 * k + 2 * i, -204 + 10 * k), 9 + 26 * k, 0.55 * min(1, k * 5) * (1 - k), i + k)
		end)
	end
	-- (the crust closes over the lake, from the edge to him: frost has nothing to do with it)
	for i = 1, K.many(30, 12) do
		local a, r = i * 2.399, 40 + 90 * math.sqrt((i - 0.5) / 30)
		local s = 17 + 9 * hash(i, 911)
		local Rules = X.shared("Games", "BitLeveling", "LavaRules")
		if Rules and Rules.hexAt(cos(a) * r, -190 + sin(a) * r * 0.8) then
			continue -- (a pillar stands there)
		end
		local q = K.egg(V(s, 1.6, s * 0.8), F(0, -900, 0), BASALT:Lerp(rgb(44, 40, 46), hash(i, 912)), M.Basalt) -- art: crust that has only just gone cold
		K.every(function(t: number)
			local k = smooth(clamp01((t - 3.7 - (1 - r / 130) * 1.4) / 0.9))
			q.CFrame = if k <= 0 then F(0, -900, 0) else F(on(cos(a) * r, LAKE - 1.2 + 1.3 * k, -190 + sin(a) * r * 0.8)) * A(0, a, 0)
		end)
	end
	local set, at_ = mood(K, "finale", 20.4)
	if set and at_ then
		P:at(CUT2 - 0.02, function()
			set(at_("home"))
		end)
	end
	-- 1. she kneels where everybody else would run: the two of them, the stone, the spoons
	P:shot(CUT1, api.MOVES.dolly((ground * F(-4.6, 3.3, -7)).Position, (ground * F(-6, 3.5, -5.6)).Position, (ground * F(1.3, 2.7, -0.4)).Position, (ground * F(1.9, 3, 0.4)).Position), { ease = "inOut", fov = { 50, 46 }, collide = false })
	-- 2. over their shoulders: what they are playing for
	P:shot(OVER - CUT1, api.MOVES.dolly((ground * F(1.6, 6, 15)).Position, (ground * F(0.6, 7.6, 19)).Position, on(0, 25, -230), on(0, 21, -230)), { ease = "inOut", fov = { 50, 47 }, collide = false })
	-- 3. his face, and it stops being one
	P:shot(CUT2 - OVER, api.MOVES.dolly(on(24, 40, -150), on(15, 30, -158), on(0, 40, -226), on(0, 24, -224)), { ease = "inOut", fov = { 52, 46 }, roll = { -2, 0 }, collide = false })
	P:at(OVER - 0.3, function()
		api.sound("giant.voice", C.seat, { volume = 0.7, range = 600, pitch = 0.5 })
	end)
	P:at(CUT2 - 0.7, function()
		api.sound("golem.grind", C.seat, { volume = 0.7, range = 600, pitch = 0.6 })
	end)
	-- 4. from the rim, in the first light: a lake of black rock, and a hill in it that wasn't there
	P:shot(Film.SLEEPS - CUT2, api.MOVES.dolly(on(-32, 44, -104), on(-58, 62, -112), on(2, 20, -226), on(4, 16, -214)), { ease = "inOut", fov = { 54, 60 }, roll = { 1, 0 }, collide = false })
	P:at(CUT2 + 0.2, function()
		api.sound("amb.wind", nil, { volume = 0.5, pitch = 1.1 })
		api.sound("holy.swell", nil, { volume = 0.35, pitch = 0.8 })
	end)
	-- (over its last breath: gone before what he leaves is shown)
	P:at(Film.SLEEPS - 2.75, function()
		api.card(P.words)
	end)
	P.grade = function(t: number)
		local k = smooth(clamp01((t - 3.7) / 2.6))
		return { sat = 0.06 - 0.02 * k, con = 0.08 - 0.03 * k, bri = 0.02 * k, tint = rgb(255, 238, 226):Lerp(rgb(248, 250, 255), k) } -- art: fire, and then a morning
	end
	P.handBack = { face = on(0, 16, -230) }
	return true
end

-- ══ HOW IT ENDS ══
local function told(d: any): { [string]: boolean }
	local here = {}
	for _, id in d.who or {} do
		here[id] = true
	end
	return here
end

Film.HOME = 7.9
function Film.home(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, rgb(255, 236, 200)) -- art: a morning
	local T = story()
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("kettlehorn", "Landing")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local DECK, WATER, ROW = 5, origin.Y - 0.5, 744
	do
		local ok, deep = pcall(api.probe, on(0, 30, ROW), -UP, 40, S.ignore)
		DECK = if ok and deep < 39 then 30 - deep else DECK
	end
	local CUT1, CUT2, CUT3 = 2.2, 4.5, 6
	grounded(K, S, api)
	K.look(on(0, DECK, ROW), origin.Y + DECK)
	local others = X.hideReal(K, S, on(0, DECK, 730), 90)
	local here = told(d)
	local stands = {}
	local function put(a: any, x: number, z: number, pose: any, face: string?, turn: number?): any
		if not a then
			return nil
		end
		local at = on(x, DECK, z)
		a:place(CFrame.lookAt(at, V(at.X, at.Y, at.Z + 60)) * A(0, rad(turn or 0), 0))
		K.stand(a)
		at = a.ground.Position
		a:snap(pose)
		a:mood(face or "smile")
		table.insert(stands, { a = a, at = at })
		return a
	end
	local function one(id: string, x: number, z: number, pose: any, face: string?, turn: number?): any
		if here[id] then
			return put(K.cast_(T, id, F(on(x, DECK, z))), x, z, pose, face, turn)
		end
		X.lampFor(K, on(x, DECK, z + 0.6)) -- (a lamp where somebody should stand)
		return nil
	end
	local TAP = { root = { 10, 0, 0 }, neck = { 14, 0, 0 }, ra = { 62, -14, 0 }, la = { 58, -14, 0 }, rl = { 3, 3 }, ll = { -3, 3 } }
	local first = one("juno", -3.2, ROW, TAP, "calm") or put(K.cast_(T, "pell", F(on(-3.2, DECK, ROW))), -3.2, ROW, TAP, "calm")
	local me = put(K.double(S.char, F(on(4, DECK, ROW - 0.6))), 4, ROW - 0.6, "ease", "calm", 6)
	if not (first and me) then
		return false
	end
	one("pell", -6.6, ROW + 1.3, "ease", "smile", -10)
	local cap = one("holloway", 7.4, ROW - 0.4, "proud", "smile", 12)
	one("crewe", 0.6, ROW - 1.4, "wonder", "joy", 2)
	one("sabine", 10.4, ROW - 1.2, "relax", "calm", 14)
	one("hank", -9.6, ROW - 0.8, "ease", "joy", -14)
	one("marn", -12.4, ROW - 2, "wave", "joy", -18)
	for i, q in { { 5.6, -5 }, { -5.4, -5.2 }, { -9, -5.6 } } do
		if others[i] and i <= K.many(3, 1) then
			put(K.double(others[i], F(on(q[1], DECK, ROW + q[2]))), q[1], ROW + q[2], if i % 2 == 0 then "ease" else "proud", "smile", q[1])
		end
	end
	if not K.low then
		for i = 1, min(tonumber(d.more) or 0, 5) do
			local x, z = ({ -1.6, 9, -7.2, 3.6, -3.8 })[i], ROW - ({ 7.4, 6.4, 8.8, 9.4, 11 })[i]
			put(X.stranger(K, S, "quay" .. i, F(on(x, DECK, z))), x, z, if i % 2 == 0 then "wonder" else "ease", if i % 3 == 0 then "joy" else "smile", x)
		end
	end
	-- the rail she taps on, and two spoons
	K.part(V(5.4, 0.3, 0.4), F(on(-3.2, DECK + 2.6, ROW + 1.9)), rgb(150, 116, 84), M.Wood) -- art: a rail
	for s = -1, 1, 2 do
		K.part(V(0.34, 2.6, 0.34), F(on(-3.2 + 2.4 * s, DECK + 1.3, ROW + 1.9)), rgb(132, 100, 72), M.Wood) -- art: its posts
	end
	local TAPS = { 0.35, 0.95, 1.2, 1.7 }
	local spoon = {}
	for i = 1, 2 do
		spoon[i] = { K.part(V(0.12, 0.12, 1.2), F(0, -900, 0), rgb(206, 206, 212), M.Metal), K.egg(V(0.36, 0.14, 0.5), F(0, -900, 0), rgb(214, 214, 220), M.Metal) } -- art: a spoon
	end
	K.every(function(t: number)
		for i, q in spoon do
			local hit = 0
			for k, s in TAPS do
				if k % 2 == i % 2 then
					hit = max(hit, clamp01(1 - abs(t - s) / 0.2))
				end
			end
			local side = if i == 1 then 0.6 else -0.6
			local cf = F(on(-3.2 + side, DECK + 3.4 - 0.5 * hit, ROW + 1)) * A(0, pi, 0) * A(-0.1 - 0.35 * hit, 0, 0)
			q[1].CFrame, q[2].CFrame = cf * F(0, 0, -0.5), cf * F(0, 0, -1.2)
		end
	end)
	for k, s in TAPS do
		P:at(s, function()
			api.sound("bell.chime", on(-3, DECK + 3, ROW), { volume = 0.6, pitch = if k == 1 then 1 else 1.3 })
		end)
	end
	-- the mountain: one thin white line goes up from it
	local TOP = on(0, 330, -200)
	for i = 1, K.many(22, 12) do
		local set = puff(K, STEAM:Lerp(WHITE, 0.6 * hash(i, 921)), 0)
		local u = (i - 0.5) / 22
		K.every(function(t: number)
			set(TOP + V(10 * sin(u * 9 + t * 0.5) + 130 * u ^ 2, 420 * u, 0), 26 + 66 * u, 0.5 * (1 - u) ^ 0.6, u * 4 + t * 0.05)
		end)
	end
	-- a hill in a lake of black rock, and the first gull that has ever sat on it
	local hill = X.island("kettlehorn", "Crater") and kin(K, S, "kk_bellows")
	local SEATED = origin + SEAT
	if hill then
		say(hill, "Cold", true)
		say(hill, "Breath", "rest")
		hill:hold({ Head = A(rad(-30), 0, rad(6)), ArmR = A(rad(66), 0, rad(-22)), ForeR = A(rad(64), 0, 0), ArmL = A(rad(66), 0, rad(22)), ForeL = A(rad(64), 0, 0) }, 60)
		local base = flat(SEATED, origin + HALL)
		K.every(function(t: number)
			-- (once, slowly: he sleeps)
			hill:place(base * F(0, -26 + 0.5 * sin(t * 0.9), 0) * A(0.2, 0, 0))
		end)
	end
	local PERCH = on(5, FLOOR + 37, -218)
	X.gull(K, function(t: number)
		local k = smooth(clamp01((t - CUT2) / 1.1))
		local p = (PERCH + V(60, 34, 60)):Lerp(PERCH, k)
		return p, if k > 0.98 then V(-0.4, 0, 1) else (PERCH - p)
	end, 0.8)
	for i = 1, K.many(4, 2) do
		X.gull(K, function(t: number)
			local w = i * 1.7 + t * 0.5
			return on(-20 + 70 * cos(w), 36 + 5 * i, 790 + 40 * sin(w)), V(-sin(w), 0.1 * cos(w * 2), cos(w))
		end, i * 0.37)
	end
	-- the boat
	local H0, SPEED = on(30, -5, 838), 8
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
	mood(K, "home", 9)
	-- 1. tap. Tap-tap. ...Tap. And nothing answers
	P:shot(CUT1, function(k: number)
		local e = smooth(clamp01((k - 0.25) / 0.75))
		return on(lerp(-5, -0.6, e), DECK + lerp(3.7, 4.6, e), ROW + lerp(5.4, 9.4, e)), on(lerp(-3.3, -2.4, e), DECK + lerp(3.1, 5.6, e), ROW + lerp(0.6, -3, e))
	end, { ease = "linear", fov = { 40, 50 }, roll = { 2, -0.5 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", on(0, 0, 770), { volume = 0.4 })
	end)
	P:at(1.95, function()
		first:pose("ease", 6)
		first:mood("smile")
		first:look(on(-40, 60, 860))
	end)
	-- 2. along the pier: who is here
	P:shot(CUT2 - CUT1, function(k: number)
		local e = smooth(k)
		return on(lerp(11.6, -10.4, e), DECK + 4.2 + 0.4 * sin(k * pi), ROW + 9.6 - 1.4 * e), on(lerp(8, -8, e), DECK + 4.3, ROW - 1)
	end, { ease = "linear", fov = { 48, 44 }, roll = { -1.5, 1 }, collide = false })
	P:at(CUT1 + 0.6, function()
		if cap then
			cap:pose("wave", 6)
		end
		me:mood("smile")
	end)
	-- 3. up there, somebody has found the best seat on the island
	P:shot(CUT3 - CUT2, api.MOVES.dolly(on(40, FLOOR + 44, -168), on(26, FLOOR + 41, -184), PERCH + V(-4, 0, 0), PERCH), { ease = "inOut", fov = { 54, 44 }, roll = { 2, 0 }, collide = false })
	P:at(CUT2 + 1.05, function()
		api.sound("amb.birds.morning", nil, { volume = 0.5 })
	end)
	-- 4. all of it, from over the water
	P:at(CUT3 - 0.02, function()
		for i, q in stands do
			q.a:pose(if i % 3 == 0 then "proud" else "wave", 7)
			q.a:look(on(-20, 22, 840))
		end
	end)
	P:shot(Film.HOME - CUT3, function(k: number)
		local a, b, c = on(-7, 11, 776), on(-24, 17, 816), on(-44, 34, 890)
		local q = 1 - k
		return a * (q * q) + b * (2 * q * k) + c * (k * k), on(lerp(0, 6, k), lerp(16, 104, smooth(k)), lerp(690, 200, k))
	end, { ease = "inOut", fov = { 52, 62 }, roll = { -1, 0.5 }, collide = false })
	P:at(CUT3 + 0.2, function()
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.5, pitch = 1 })
	end)
	P.grade = function(t: number)
		return { sat = 0.06, con = 0.05, bri = 0.02 * smooth(clamp01(t / 1.8)), tint = rgb(255, 251, 242) } -- art: a clean morning
	end
	P.handBack = { face = TOP }
	return true
end

Film.AWAY = 7.9
function Film.away(P: any, S: any, d: any, api: any): boolean
	local K = X.stage(P, S, api, EMBER)
	local T = story()
	local origin = v3(d.origin)
	if not (K and T and origin and X.island("kettlehorn", "Land")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local WATER, DECK, SPEED = origin.Y - 0.5, T.ride.deck, 9
	local CUT1, CUT2 = 2.6, 5.1
	local KEEL = F(on(6, -5, 836)) * A(0, pi, 0)
	K.look(on(6, DECK, 836), WATER)
	local others = X.hideReal(K, S, on(0, 5, 736), 90)
	local here = told(d)
	local hero = X.tern(K, S, T, KEEL)
	if not hero then
		return false
	end
	local boat = KEEL
	K.every(function(t: number)
		boat = F(0, 0, SPEED * t) * KEEL * X.swell(t, 0, 0.9)
		hero:PivotTo(boat)
	end)
	local function aboard(x: number, y: number, z: number): Vector3
		return (boat * F(x, y, z)).Position
	end
	X.stormLamp(K, function(): CFrame
		return boat * F(0, DECK, 8)
	end)
	-- at her stern, looking back: who there is. (The stern is +Z of a boat)
	local riders = {}
	local function rides(a: any, x: number, z: number, turn: number, pose: any, face: string, blanket: boolean?): any
		if not a then
			return nil
		end
		local at = F(x, DECK, z) * A(0, rad(180 + turn), 0)
		a:place(boat * at)
		a:snap(pose)
		a:mood(face)
		table.insert(riders, { a = a, at = at, parts = if blanket then X.blanket(K, #riders, a.scale or 1, -0.2) else {} })
		return a
	end
	local HUG = { root = { 5, 0, 0 }, neck = { 8, 6, 0 }, ra = { 52, -40, 0 }, la = { 50, -40, 0 }, rl = { 3, 4 }, ll = { -3, 4 } }
	local cap = rides(K.cast_(T, "holloway", boat), 4.6, 24.4, -8, "rail", "sad")
	local me = rides(K.double(S.char, boat), -0.4, 22.6, 0, "stand", "resolute")
	local juno = here.juno and rides(K.cast_(T, "juno", boat), -4, 24.2, 6, HUG, "sad", true)
	for i, id in { "pell", "crewe", "sabine", "hank", "marn" } do
		if here[id] and i <= K.many(5, 2) then
			local q = ({ { -6.6, 20.6 }, { 6.8, 19.4 }, { 2.6, 18.6 }, { -3, 18 }, { -6.4, 16.2 } })[i]
			rides(K.cast_(T, id, boat), q[1], q[2], 0, HUG, if i % 2 == 0 then "gone" else "sad", true)
		end
	end
	for i, q in { { 3.6, 21 }, { -2.2, 20 }, { 0.8, 16.6 } } do
		if others[i] and i <= K.many(3, 1) then
			rides(K.double(others[i], boat), q[1], q[2], 0, "ease", "sad")
		end
	end
	if not (cap and me) then
		return false
	end
	K.every(function()
		for _, r in riders do
			r.a:place(boat * r.at)
			local root = r.a.root and r.a.root.CFrame
			for _, q in r.parts do
				q[1].CFrame = root * q[2]
			end
		end
	end)
	X.sea(K, F(on(0, 0, 900)), WATER, 460, 460, 0, NIGHT)
	X.wake(K, function()
		return boat
	end, WATER, 9.6, 34, -36, -SPEED)
	-- the fire on the water, all the way out to her
	for i = 1, K.many(34, 14) do
		local set = band(K, if i % 3 == 0 then HOT else EMBER)
		local x, z = (hash(i, 931) - 0.5) * 60, 770 + 200 * hash(i, 932)
		K.every(function(t: number)
			local wide = 3 + 6 * hash(i, 933)
			local at = on(x + 2 * sin(t * 0.8 + i), -0.2, z)
			set(at - V(wide, 0, 0), at + V(wide, 0, 0), 1.6, 0.55 * abs(sin(t * 1.5 + i * 2.1)))
		end)
	end
	-- it breathes: the glow over the crater draws in, and comes out again
	local TOP = on(0, 352, -190)
	local function breath(t: number): number
		return 0.5 - 0.5 * cos(t * 1.5)
	end
	for i = 1, 3 do
		local set = puff(K, if i == 2 then HOT else EMBER, 0, "glow")
		K.every(function(t: number)
			set(TOP + V((i - 2) * 80, 20, 20), 190 + 120 * breath(t), 0.42 + 0.4 * breath(t), 0)
		end)
	end
	-- and somebody stands in it. You only see him because of the fire behind him
	local shade = kin(K, S, "kk_bellows", 1.9)
	if shade then
		local base = flat(on(0, 300, -170), on(0, 300, 900))
		say(shade, "Breath", "hold")
		say(shade, "Open", true)
		K.every(function(t: number)
			local k = smooth(clamp01((t - CUT2 - 0.3) / 2))
			shade:place(if t < CUT2 then F(0, -900, 0) else base * F(0, -130 + 104 * k, 0))
		end)
	end
	-- lamps on the pier: one for everybody who isn't on board
	local left = 0
	for _, id in { "juno", "pell", "crewe", "sabine", "hank", "marn" } do
		if not here[id] then
			local lamp = puff(K, rgb(255, 206, 128), 1, "glow") -- art: a lamp somebody left standing
			local at = on(-7 + 3.4 * left, 8, 742)
			K.every(function(t: number)
				lamp(at, 9 + sin(t * 3 + left), 0.85, 0)
			end)
			left += 1
		end
	end
	local lens = Workspace.CurrentCamera
	ash(K, function()
		local c = lens.CFrame
		return c.Position + c.LookVector * 20
	end, V(44, 34, 44), 90, 30)
	mood(K, "away", 20.8)
	local warm = K.light(on(0, DECK + 8, 850), EMBER, 1.6, 40)
	if warm then
		K.every(function(t: number)
			warm.Parent.CFrame = F(aboard(0, DECK + 7, 34))
			warm.Brightness = 1.2 + 1.4 * breath(t)
		end)
	end
	-- 1. their faces at the stern; the light on them comes and goes, as if something breathed
	P:shot(CUT1, function(k: number)
		local e = smooth(k)
		return aboard(lerp(7.4, -5.4, e), DECK + lerp(3.4, 4.6, e), lerp(33, 32, e)), aboard(lerp(2.6, -1.4, e), DECK + 4.2, 22)
	end, { ease = "linear", fov = { 48, 44 }, roll = { 2, -1 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", aboard(0, 0, 20), { volume = 0.6 })
		api.sound("amb.wind", nil, { volume = 0.35, pitch = 0.8 })
	end)
	P:at(1.4, function()
		if juno then
			juno:pose({ root = { -2, 0, 0 }, neck = { -8, 0, 0 }, ra = { 118, 4, 0 }, la = { 50, -40, 0 }, rl = { 3, 4 }, ll = { -3, 4 } }, 4)
		end
		cap:mood("resolute")
	end)
	-- 2. over their heads, back at it
	P:shot(CUT2 - CUT1, api.MOVES.dolly(on(2, 27, 858), on(-6, 36, 880), on(0, 20, 760), on(0, 120, 300)), { ease = "inOut", fov = { 52, 58 }, roll = { -1.5, 1 }, collide = false })
	P:at(CUT1 + 0.6, function()
		api.sound("giant.voice", nil, { volume = 0.5, pitch = 0.4 })
		api.sound("wind.suck", nil, { volume = 0.6, pitch = 0.5 })
	end)
	-- 3. from the water: one small boat, and what stands up behind her
	P:shot(Film.AWAY - CUT2, api.MOVES.dolly(on(-44, 6, 922), on(-58, 14, 958), on(0, 60, 500), on(6, 190, 100)), { ease = "inOut", fov = { 54, 60 }, roll = { 1, 0 }, collide = false })
	P:at(CUT2 + 0.9, function()
		api.sound("dragon.roar", nil, { volume = 0.7, pitch = 0.4 })
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.8, pitch = 0.6 })
	end)
	P.grade = function(_t: number)
		return { sat = 0.03, con = 0.08, tint = rgb(246, 236, 244) } -- art: a night with one fire in it
	end
	P.handBack = { face = on(0, 6, 744) }
	return true
end

return Film
