--[[
	SALTWIND'S FILMS (BitLeveling, client), one an act (Games/BitLeveling/IslandStory, films):

		SaltwindFilm.crossing(P, S, d, api)     act one: the island comes out of the haze, the swarm over it
		SaltwindFilm.tide(P, S, d, api)         act two: the sea leaves the bay, and shows what lies under it
		SaltwindFilm.wings(P, S, d, api)        act three: the gate bursts, and her wings open over the crater
		SaltwindFilm.home(P, S, d, api)         the end, won: her glass comes down at dawn, and who is on the pier
		SaltwindFilm.away(P, S, d, api)         the end, lost: the last boat by night, and the captain who stays
	Each writes the plan for client/Cinematics (shots, cues, P.tick) and returns true; false when it can't be
	staged here (then the act's name alone is shown). Never more than eight seconds. Everything in it is this
	client's own and stands ready before the first frame: a copy of the boat that can roll, doubles of the
	people on her, boats beside her, a sea that moves, the swarm. Nothing waits for the island to load, nobody
	real is moved (they are only not drawn while it runs), and all of it goes when it ends or is skipped.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Film = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min, floor, atan2, clamp = math.rad, math.sin, math.cos, math.pi, math.max, math.min, math.floor, math.atan2, math.clamp
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local SEA, FOAM = rgb(38, 128, 160), rgb(226, 242, 244) -- art: the island's own water (server/HunterLive/SaltwindIsland) and its foam
local AMBER, GLASS, DUSK = rgb(196, 138, 62), rgb(129, 233, 225), rgb(52, 46, 48) -- art: the swarm: amber, wing glass, dark bodies

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function shared(...: string): any
	local at: any = ReplicatedStorage:FindFirstChild("LifeSim")
	for _, name in { ... } do
		at = at and at:FindFirstChild(name)
	end
	local ok, m = pcall(require, at)
	return if ok then m else nil
end
local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(k: number): number
	return k * k * (3 - 2 * k)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function hash(i: number, s: number): number
	local x = sin(i * 127.1 + s * 311.7) * 43758.5453
	return x - math.floor(x)
end

-- the stage of a film here: client/CityScenes' kit, with round things, a sea and a light of its own
local function stage(P: any, S: any, api: any, hue: Color3): any
	local City = client("CityScenes")
	local K = City and City.kit and City.kit(P, S, api, hue, "ice")
	if not K then
		return nil
	end
	P.cleanup = P.cleanup or {}
	P.linger = 0 -- (nothing of it stays a moment longer than the film: it stands where the real ones do)
	local G, look = client("Graphics"), K.look
	K.look = function(at: Vector3, floor: number)
		look(at, floor)
		K.low = K.low == true or (G ~= nil and G.applied == "low")
	end
	K.egg = function(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
		local p = K.part(size, cf, color, material or M.SmoothPlastic, clear)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	K.many = function(n: number, low: number): number
		return if K.low then low else n
	end
	-- its light: a mood of Hunter/WorldMoods, which may change as it runs (client/WorldLight writes it)
	K.mood = function(first: any)
		local WL = client("WorldLight")
		if not (WL and first) then
			return
		end
		pcall(WL.scene, nil, first)
		table.insert(P.cleanup, function()
			pcall(WL.scene, nil)
		end)
		return function(m: any)
			pcall(WL.scene, nil, m)
		end
	end
	-- somebody of the story (Games/BitLeveling/IslandStory): the same face they have on the island
	K.cast_ = function(T: any, id: string, at: CFrame): any
		local one = T and T.cast and T.cast[id]
		local Looks = shared("Hunter", "Looks")
		if not (one and Looks) then
			return nil
		end
		local ok, a = pcall(K.Actors.person, S.folder, { name = one.name, look = Looks.clean(table.clone(one.look)), civilian = true, scale = one.small })
		if not (ok and a and a.root) then
			return nil
		end
		a:place(at)
		table.insert(K.cast, a)
		return a
	end
	-- a relief Hunter: the island's own colours, a weapon on the back
	K.hunter = function(name: string, preset: string, base: string, at: CFrame): any
		local ok, a = pcall(K.Actors.person, S.folder, { name = name, preset = preset, weapon = { base = base }, rank = 5 })
		if not (ok and a and a.root) then
			return nil
		end
		a:place(at)
		table.insert(K.cast, a)
		return a
	end
	K.double = function(ch: any, at: CFrame): any
		local ok, a = pcall(K.Actors.double, S.folder, ch)
		if not (ok and a and a.root) then
			return nil
		end
		a:place(at)
		table.insert(K.cast, a)
		return a
	end
	return K
end

-- everybody real around here: seen again when it ends
local function hideReal(K: any, S: any, at: Vector3, reach: number, more: { any }?): { any }
	local bodies, others = {}, {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and (root.CFrame.Position - at).Magnitude < reach then
			table.insert(bodies, ch)
			if ch ~= S.char then
				table.insert(others, ch)
			end
		end
	end
	local seen: { [any]: boolean } = {}
	pcall(function()
		for _, q in Workspace:GetPartBoundsInRadius(at, reach) do
			local m = q:FindFirstAncestorOfClass("Model")
			while m and not m:FindFirstChildOfClass("Humanoid") do
				m = m:FindFirstAncestorOfClass("Model")
			end
			if m and not seen[m] and not m:IsDescendantOf(S.folder) and not table.find(bodies, m) then
				seen[m] = true
				table.insert(bodies, m)
			end
		end
	end)
	for _, m in more or {} do
		table.insert(bodies, m)
	end
	-- (the ride's own water and birds, client/SaltwindRide: the film has its own)
	local ride = Workspace:FindFirstChild("RideSea")
	if ride then
		table.insert(bodies, ride)
	end
	K.unseen(bodies)
	return others
end

-- a piece of the island as this client has it (server/HunterLive/IslandArcs: Island_<id>)
local function island(id: string, name: string): any
	for _, c in Workspace:GetChildren() do
		local root = c:FindFirstChild("Island_" .. id) or (c.Name == "Island_" .. id and c)
		if root then
			return root:FindFirstChild(name)
		end
	end
	return nil
end

-- water that goes by: low round crests, and white water where something cuts through it
local function sea(K: any, at: CFrame, y: number, wide: number, long: number, speed: number, tone: Color3?)
	local n = K.many(84, 30)
	for i = 1, n do
		local x, z0 = (hash(i, 1) - 0.5) * wide, hash(i, 2) * long
		local len = 7 + hash(i, 3) * 15
		local c = K.egg(V(len, 0.7, 1.4 + hash(i, 4) * 1.6), F(0, y, 0), (tone or SEA):Lerp(FOAM, 0.12 + hash(i, 5) * (if tone then 0.18 else 0.3)))
		local turn = A(0, (hash(i, 6) - 0.5) * 0.5, 0)
		local pace = speed * (0.9 + hash(i, 7) * 0.2)
		K.every(function(t: number)
			local z = (z0 + t * pace) % long - long * 0.5
			local edge = clamp01((long * 0.5 - math.abs(z)) / 24)
			c.CFrame = at * F(x, 0, z) * turn + UP * (y - at.Y - 0.5 + 0.32 * edge + 0.16 * sin(t * 2 + i))
		end)
	end
end
-- the white water a boat throws up: off her bow to both sides, and the road of it behind her
local function wake(K: any, boat: () -> CFrame, y: number, half: number, bow: number, stern: number, speed: number)
	local n = K.many(44, 14)
	for i = 1, n do
		local s = if i % 2 == 0 then 1 else -1
		local size = 1 + hash(i, 11) * 1.7
		local c = K.egg(V(1, 0.5, 1), F(0, y, 0), FOAM, M.SmoothPlastic, 1)
		local life = 1.3 + hash(i, 12) * 1.1
		local t0 = hash(i, 13) * life
		local front = i % 4 ~= 0
		local lay = hash(i, 14)
		K.every(function(t: number)
			local k = ((t + t0) % life) / life
			local go = k * life
			local z = (if front then bow + 4 else stern - 2) + go * speed
			-- (off the stem they open like a V; behind her they lie in the road she leaves)
			local x = if front then s * (0.8 + min(1, go * math.abs(speed) / 30) * (half - 0.8) + max(0, go - 0.6) * 5 + lay) else s * half * 0.8 * lay
			local w = size * (0.6 + 0.8 * k)
			c.Size = V(w, 0.6 * (1 - 0.7 * k), w * (2.2 + lay))
			c.Transparency = 0.15 + 0.85 * k * k
			local g = boat()
			c.CFrame = F(g.Position.X + x, y + 0.1, g.Position.Z + z) * A(0, if front then s * 0.34 else 0.2 * s, 0)
		end)
	end
end
-- a burst of spray where her stem meets a wave
local function spray(K: any, at: () -> CFrame, t0: number, big: number)
	for i = 1, K.many(18, 7) do
		local s = if i % 2 == 0 then 1 else -1
		local v = V(s * (5 + hash(i, 21) * 9), 11 + hash(i, 22) * 13, 6 + hash(i, 23) * 12) * big
		local size = (0.35 + hash(i, 24) * 0.75) * big
		local c = K.egg(V(size, size * 1.5, size), F(0, -40, 0), FOAM, M.SmoothPlastic, 1)
		local from: Vector3? = nil
		K.over(t0 + hash(i, 25) * 0.18, t0 + 1.05, function(k)
			from = from or at().Position
			local g = k * 0.9
			c.CFrame = F((from :: Vector3) + V(s * 0.8, 0, 0) + v * g - UP * 21 * g * g)
			c.Transparency = 0.1 + 0.9 * k * k
		end)
	end
end
-- a gull: a body and two bent wings that beat, then glide
local function gull(K: any, path: (number) -> (Vector3, Vector3), seed: number)
	local body = K.egg(V(0.8, 0.75, 2.5), F(0, -40, 0), rgb(246, 246, 242)) -- art: a gull
	local wings = {}
	for s = -1, 1, 2 do
		table.insert(wings, { s = s, a = K.egg(V(2.6, 0.16, 1.1), F(0, -40, 0), rgb(232, 234, 236)), b = K.egg(V(2.4, 0.14, 0.8), F(0, -40, 0), rgb(150, 158, 168)) }) -- art: its wings, grey at the tips
	end
	K.every(function(t: number)
		local at, way = path(t)
		local g = CFrame.lookAt(at, at + way)
		body.CFrame = g
		local beat = if (t * 0.4 + seed) % 1 < 0.6 then sin(t * 9 + seed * 7) else 0.25
		for _, w in wings do
			local up = A(0, 0, w.s * (0.12 + 0.55 * beat))
			local root = g * F(w.s * 0.3, 0.1, -0.1) * up
			w.a.CFrame = root * F(w.s * 1.2, 0, 0)
			w.b.CFrame = root * F(w.s * 2.4, 0, 0.1) * A(0, -w.s * 0.35, w.s * (0.2 - 0.5 * beat)) * F(w.s * 1, 0, 0)
		end
	end)
end

-- the sea round the boat while the ride is played (client/SaltwindRide): the same water as in the film
function Film.around(K: any, keel: Vector3)
	local y = keel.Y + 4.5
	sea(K, F(keel.X, 0, keel.Z), y, 380, 380, 20)
	wake(K, function()
		return F(keel)
	end, y, 9.6, -38, 33, 20)
	for i = 1, K.many(4, 1) do
		gull(K, function(t: number)
			local w = i * 1.7 + t * 0.4
			local at = keel + V(10 * i - 24 + 20 * cos(w), 40 + i * 4 + 3 * sin(w * 2), 8 - i * 9 + 24 * sin(w))
			return at, V(-sin(w), 0.1 * cos(w * 2), cos(w) * 1.2 - 0.6)
		end, i * 0.37)
	end
end

-- THE SWARM as it is seen from far away: rings of glass wings turning over the mountain. open(t) lets it
-- widen; away(i, t) takes one of them somewhere else (it left the ring)
local function swarm(K: any, C: Vector3, n: number, open: (number) -> number, away: ((number, number) -> CFrame?)?, big: number?)
	local LAYERS = { { 190, -46, 0.62 }, { 262, 0, 0.46 }, { 330, 42, 0.36 }, { 236, 74, -0.4 } }
	for i = 1, n do
		local L = LAYERS[(i - 1) % #LAYERS + 1]
		local a0 = i * 2.399 + hash(i, 31)
		local r0, y0 = L[1] * (0.86 + hash(i, 32) * 0.3), L[2] + (hash(i, 33) - 0.5) * 44
		local lit = i % 7 == 0
		local size = V(7 + hash(i, 34) * 7, 2, 13 + hash(i, 35) * 11) * (big or 1)
		local q = K.part(size, F(C), if lit then GLASS:Lerp(WHITE, 0.2) else DUSK:Lerp(AMBER, hash(i, 36) * 0.3), if lit then M.Glass else M.SmoothPlastic, 0, "WedgePart")
		K.every(function(t: number)
			local gone = away and away(i, t)
			if gone then
				q.CFrame = gone
				return
			end
			local w = a0 + t * L[3]
			local r = r0 * open(t)
			local at = C + V(cos(w) * r, y0 + 12 * sin(w * 3 + i), sin(w) * r * 0.8)
			local s = if L[3] > 0 then 1 else -1
			q.CFrame = CFrame.lookAt(at, at + V(-sin(w) * s, 0.12 * cos(w * 3 + i), cos(w) * s * 0.8)) * A(0, 0, 0.7 * sin(t * 6 + i * 1.7))
		end)
	end
end

-- the boat they sail on, as one that can pitch and roll (the server's lies still)
local function copyOf(K: any, S: any, real: any, H: CFrame): any
	real.Archivable = true
	local ok, hero = pcall(function()
		return real:Clone()
	end)
	if not ok or not hero then
		return nil
	end
	-- (what doesn't sail in the film: the signs, the anchor, whoever is still in the water, a fire on her deck)
	for _, q in hero:GetChildren() do
		if q.Name == "LandBoard" or q.Name == "BoardLeg" or q.Name == "Adrift" or q.Name == "Anchor" then
			q:Destroy()
		end
	end
	for _, q in hero:GetDescendants() do
		if q:IsA("BasePart") then
			local p: any = q
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			pcall(function()
				p.LocalTransparencyModifier = if p:GetAttribute("KitHidden") then 1 else 0
			end)
			p:SetAttribute("WorldRole", nil)
		elseif q:IsA("ProximityPrompt") or q:IsA("BillboardGui") then
			(q :: any).Enabled = false
		end
	end
	hero.Name = "Hero"
	-- (she turns about her keel, wherever her own middle is)
	local pin = K.part(V(0.2, 0.2, 0.2), H, WHITE, M.SmoothPlastic, 1)
	pin.Parent = hero
	hero.PrimaryPart = pin
	hero.Parent = S.folder
	return hero
end

-- ── ACT ONE: THE CROSSING ─────────────────────────────────────────────────────────────
Film.CROSSING = 7.3
function Film.crossing(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GLASS)
	local Story = shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC[d.story or "saltwind"]
	local keel, origin = v3(d.boat), v3(d.origin)
	local real = island("saltwind", "RideBoat")
	if not (K and T and keel and origin and real) then
		return false
	end
	K.look(keel, origin.Y - 0.5)
	local SPEED, WATER = 27, origin.Y - 0.5
	local DECK = T.ride.deck
	local H = F(keel)
	-- her copy: it pitches and rolls, and everybody on it with it
	local hero = copyOf(K, S, real, H)
	if not hero then
		return false
	end
	local others = hideReal(K, S, keel + UP * DECK, 60, { real })
	local now = 0
	local function roll(t: number, seed: number, k: number): CFrame
		return F(0, 0.5 * k * sin(t * 1.5 + seed), 0) * A(rad(1.5) * k * sin(t * 1.5 + 0.9 + seed), 0, rad(2.2) * k * sin(t * 1.05 + seed * 2))
	end
	local deck = H
	K.every(function(t: number)
		now = t
		deck = H * roll(t, 0, 1)
		hero:PivotTo(deck)
	end)
	-- who is on her: each has their place at the rail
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
	local maud = rides(K.cast_(T, "maud", H), 2.5, -29.2, -16, "rail", "resolute")
	local scout = rides(K.hunter("Relief Hunter", "vanguard", "sage_staff", H), -3.1, -27.4, 14, "lean", "calm")
	local me = rides(K.double(S.char, H), -0.5, -22.6, 4, "ease", nil)
	local tilda = rides(K.cast_(T, "tilda", H), 5.4, -23.4, -8, "rail", "curious")
	local corin = if K.low then nil else rides(K.cast_(T, "corin", H), -6, -20.6, 10, "ease", "calm")
	local spots = { { 6.9, -17, -6 }, { -7.2, -15.6, 8 }, { 7.4, -12.6, -8 } }
	for i, ch in others do
		if i > (if K.low then 1 else 3) then
			break
		end
		rides(K.double(ch, H), spots[i][1], spots[i][2], spots[i][3], "ease", nil)
	end
	if not (maud and me) then
		return false
	end
	K.every(function()
		for _, r in riders do
			r.a:place(deck * r.at)
		end
	end)
	-- the water, two boats beside her, the birds
	sea(K, F(keel.X, 0, keel.Z), WATER, 420, 420, SPEED)
	wake(K, function()
		return deck
	end, WATER, 9.6, -38, 33, SPEED)
	local mates = {}
	for i, q in { { -50, -46, rgb(196, 92, 60), 1.15 }, { 58, -2, rgb(74, 138, 122), 1.25 } } do -- art: the other two boats' paint
		if K.low and i == 2 then
			break
		end
		local m = Instance.new("Model")
		m.Name = "Mate"
		local size = V(13.6, 17, 40) * q[4]
		local at = F(keel.X + q[1], WATER + size.Y * 0.36, keel.Z + q[2])
		local p = K.part(size, at, q[3], M.Metal)
		p:SetAttribute("WorldRole", "boat_cutter")
		p.Parent = m
		m.PrimaryPart = p
		m.Parent = S.folder
		local KD = client("KitDresser")
		local dressed = 0
		pcall(function()
			dressed = KD.dress(m, "world", "scene")
		end)
		mates[i] = m
		if #m:GetChildren() < 2 and not d.bench then
			-- (no mesh to be had here: a boat-shaped hull and a house, not a block)
			p.Transparency = 1
			local s = q[4]
			for _, e in { { V(12, 6, 26), V(0, -5, 3), q[3] }, { V(8, 8, 9), V(0, 1.6, 2), rgb(240, 238, 230) }, { V(9, 0.8, 11), V(0, 6, 2), q[3] } } do -- art: her white house
				local b = K.part(e[1] * s, at * F(e[2] * s), e[3], M.Metal)
				b.Parent = m
			end
			for side = -1, 1, 2 do
				local b = K.part(V(6 * s, 12 * s, 6 * s), at * F(V(side * 3, -5, -16) * s) * CFrame.fromMatrix(Vector3.zero, V(0, side, 0), V(0, 0, -1), V(-side, 0, 0)), q[3], M.Metal, 0, "WedgePart")
				b.Parent = m
			end
		end
		K.every(function(t: number)
			m:PivotTo(at * roll(t, i * 2.1, 1.5))
		end)
		wake(K, function()
			return at
		end, WATER, 6.4 * q[4], -19 * q[4], 18 * q[4], SPEED)
	end
	for i = 1, K.many(4, 2) do
		gull(K, function(t: number)
			local w = i * 1.7 + t * 0.42
			local at = keel + V(-30 + i * 14 + 16 * cos(w), 34 + i * 3.5 + 3 * sin(w * 2), 18 - i * 11 + 20 * sin(w))
			return at, V(-sin(w), 0.1 * cos(w * 2), cos(w) * 1.2 - 0.9)
		end, i * 0.37)
	end
	-- the swarm: it turns over the mountain; when the boats are in sight the ring breaks open, and a rope of
	-- it lets go and comes
	local PEAK = origin + V(160, 392, -560)
	local OPENS = 4.95
	local rope = K.many(22, 10)
	swarm(K, PEAK, K.many(210, 70), function(t: number): number
		return 1 + 0.42 * smooth(clamp01((t - OPENS) / 1.2))
	end, function(i: number, t: number): CFrame?
		if i > rope or t < OPENS + i * 0.03 then
			return nil
		end
		local k = clamp01((t - OPENS - i * 0.03) / 1.5)
		local a, b, c2 = PEAK + V(-60 + i * 5, -70, 250), PEAK + V(-190 + i * 8, -40, 700), keel + V(-60 + i * 9, 150, -420)
		local function at(q: number): Vector3
			local w = 1 - q
			return a * (w * w) + b * (2 * w * q) + c2 * (q * q) + V(14 * sin(i * 2 + q * 9), 10 * sin(i * 3 + q * 7), 0)
		end
		local e = k * k
		local p0, p1 = at(e), at(min(1, e + 0.01) + 0.002)
		return CFrame.lookAt(p0, p1) * A(0, 0, sin(t * 11 + i) * 0.8)
	end)

	-- the light: the haze is thick at first, and thins till the mountain is there
	local Moods = shared("Hunter", "WorldMoods")
	local clear = Moods and Moods.outdoor("saltwind", 16.6, "clear", "crossing")
	if clear then
		local function hazy(k: number): any
			local m = table.clone(clear)
			m.air = table.clone(clear.air)
			m.air.density = lerp(0.47, 0.15, k)
			m.air.haze = lerp(2.7, 0.8, k)
			return m
		end
		local set = K.mood(hazy(0))
		K.over(0.35, 2.7, function(k)
			if set then
				set(hazy(smooth(k)))
			end
		end)
		P:at(4.5, function()
			if set then
				set(hazy(0.84))
			end
		end)
		P:at(5.86, function()
			if set then
				set(hazy(1))
			end
		end)
	end

	local function on(x: number, y: number, z: number): Vector3
		return H:PointToWorldSpace(V(x, y, z))
	end
	-- 1. behind them at the bow, low, then up over their shoulders: nothing ahead but haze, and then it is there
	local far = PEAK - UP * 150
	local e1, e2 = on(-2.6, DECK + 2.7, -8.5), on(-1.3, DECK + 7.7, -13.5)
	local a1 = on(0.2, DECK + 4.2, -30)
	P:shot(2.5, function(k: number)
		-- (what it looks at goes from their backs to the mountain as it rises)
		local eye = e1:Lerp(e2, k) + UP * 0.12 * sin(now * 2.3)
		local near, off = (a1 - eye).Unit, (far - eye).Unit
		return eye, eye + near:Lerp(off, smooth(clamp01(k * 1.15))) * 40
	end, { ease = "inOut", fov = { 60, 46 }, roll = { -1.6, 1.2 }, collide = false, dof = { at = a1, radius = 30, far = 0.12 } })
	P:at(0.05, function()
		api.sound("aquatic.water", keel, { volume = 0.7 })
		api.sound("amb.wind", keel, { volume = 0.5 })
	end)
	spray(K, function()
		return deck * F(0, 5, -37)
	end, 0.5, 1)
	P:at(1.05, function()
		if scout then
			scout:look(far)
			scout:pose("point", 6)
		end
	end)
	P:at(1.35, function()
		me:look(far)
		me:mood("surprised")
		if tilda then
			tilda:look(far)
			tilda:pose("wonder", 5)
		end
	end)
	P:at(1.7, function()
		if corin then
			corin:look(far)
			corin:mood("sad")
		end
		api.sound("cine.shimmer", keel, { volume = 0.5 })
	end)

	-- 2. the three of them from the water, small, and how big it is
	P:shot(2, api.MOVES.dolly(on(-78, 8, 104), on(-70, 17, 74), on(-4, 20, -40), on(-6, 33, -115)), { ease = "smooth", fov = { 44, 41 }, roll = { 1.4, -0.6 }, collide = false })
	P:at(2.62, function()
		api.card(P.words)
		api.sound("cine.gong", keel, { volume = 0.6, pitch = 0.8 })
	end)
	spray(K, function()
		return deck * F(0, 5, -37)
	end, 2.9, 1.3)

	-- 3. a long lens on the mountain: the ring opens, and part of it comes
	local tele = on(-30, 34, -90)
	P:shot(1.35, api.MOVES.dolly(tele, tele + V(14, 5, 0), PEAK - UP * 66, PEAK - UP * 96), { ease = "inOut", fov = { 23, 17 }, collide = false })
	P:at(OPENS, function()
		api.sound("insect.buzz", tele + V(0, 4, -20), { volume = 0.9, pitch = 0.6 })
		api.sound("cine.whomp", tele, { volume = 0.8 })
		api.call("CombatFx", "shake", 0.35)
	end)

	-- 4. their faces, from the stem: the first of it goes over them. She doesn't duck
	local low = on(-1.5, DECK + 2.4, -33.6)
	P:shot(1.45, api.MOVES.dolly(low, low + V(0.5, 0.5, -0.5), on(0.4, DECK + 5, -22), on(0.7, DECK + 6.6, -21)), { ease = "out", fov = { 66, 72 }, roll = { -3, 2 }, collide = false })
	local OVER = 6.1
	for i = 1, if K.low then 1 else 3 do
		local okM, w = pcall(K.Actors.monster, S.folder, ({ "wasp_lancer", "wasp_spitter", "wasp_lancer" })[i], { scale = 1.3 })
		if okM and w and w.root then
			table.insert(K.cast, w)
			local x, y, late = ({ 1.2, -7.5, 9 })[i], ({ 6.8, 11, 13 })[i], ({ 0, 0.2, 0.34 })[i]
			w:place(on(0, -60, 0) and F(on(x, -60, 0)))
			K.over(OVER - 0.3 + late, OVER + late + 0.95, function(k)
				local z = lerp(-80, 34, k)
				local at = on(x + 3 * sin(k * 5 + i), DECK + y + 6 * (1 - sin(clamp01(k * 1.15) * pi)), z)
				w:place(CFrame.lookAt(at, at + V(0.12 * cos(k * 5), -0.1, 1)) * A(0, 0, 0.35 * sin(k * 6 + i)))
			end)
		end
	end
	P:at(OVER - 0.14, function()
		api.sound("flier.flap", on(0, DECK + 10, -30), { volume = 1, pitch = 0.8 })
		api.sound("insect.buzz", on(0, DECK + 10, -20), { volume = 1 })
	end)
	P:at(OVER + 0.12, function()
		for i, a in { me, scout, tilda, corin } do
			if a then
				a:look(nil)
				a:pose("flinch", 15 - i)
				a:mood("afraid")
			end
		end
		maud:look(on(4, DECK + 30, 40))
	end)
	-- (their shadow goes over the deck)
	local shade = K.light(on(0, DECK + 12, -22), rgb(255, 236, 206), 0, 34) -- art: the low sun on their faces
	K.over(5.75, OVER, function(k)
		shade.Brightness = 0.9 * k
	end)
	K.over(OVER + 0.02, OVER + 0.7, function(k)
		shade.Brightness = 0.9 - 0.8 * sin(k * pi)
	end)
	P:at(6.85, function()
		me:pose("brace", 8)
		me:mood("fierce")
	end)
	P.grade = function(t: number)
		local k = smooth(clamp01((t - 0.4) / 2.2))
		local dread = clamp01((t - OPENS) / 0.6) * (1 - clamp01((t - 6.9) / 0.4))
		return { sat = -0.2 + 0.28 * k - 0.14 * dread, con = 0.02 + 0.1 * k + 0.06 * dread, tint = rgb(255, 240, 216):Lerp(rgb(226, 246, 240), dread * 0.6) } -- art: warm haze, then the swarm's green in it
	end
	P.handBack = { face = keel + V(0, DECK, -200) }
	return true
end

-- ── ACT TWO: THE TIDE ─────────────────────────────────────────────────────────────────
-- somebody in the swarm's glass, as the street of the old town has them: amber glass on a foot of resin, three
-- ribs that hold it. shape: only what can be made out inside (nil: whoever is in there is put there by the shot)
local RESIN = rgb(132, 82, 38) -- art: the swarm's resin
local function cell(K: any, at: CFrame, tall: number, glow: boolean?, empty: boolean?): any
	local glass = K.egg(V(6.6, 10, 6.2) * tall, at * F(0, 4.7 * tall, 0), if glow then rgb(255, 196, 104) else rgb(236, 170, 84), M.Glass, 0.5) -- art: amber glass
	K.egg(V(9, 2.6, 8.4) * tall, at * F(0, 0.5, 0), RESIN)
	for k = 0, 2 do
		local a = A(0, k * 2.094 + 0.4, 0)
		K.egg(V(1.1, 10.4, 1.5) * tall, at * a * F(0, 5 * tall, 3.3 * tall) * A(-0.13, 0, 0), RESIN:Lerp(AMBER, 0.3))
	end
	if not empty then
		local dark = rgb(74, 46, 26) -- art: a body, seen through amber
		K.egg(V(2.1, 4.6, 1.5) * tall, at * F(0, 3.4 * tall, 0), dark)
		K.egg(V(1.5, 1.6, 1.5) * tall, at * F(0, 6.3 * tall, -0.2), dark)
	end
	local light = nil
	if glow and not K.low then
		light = K.light((at * F(0, 5 * tall, 0)).Position, rgb(255, 190, 96), 0.9, 15) -- art: what glows in the glass
	end
	return { glass = glass, light = light }
end
-- the bay's own water: it goes down as y(t) says, with foam drifting on it to wherever it runs
local function bay(K: any, origin: Vector3, y: (number) -> number)
	local slab = K.part(V(648, 0.5, 490), F(origin + V(-472, -0.75, 659)), rgb(34, 116, 146), M.SmoothPlastic) -- art: the lagoon's own water
	K.every(function(t: number)
		slab.CFrame = F(origin + V(-472, y(t), 659))
	end)
	for i = 1, K.many(70, 26) do
		local x0, z0 = -176 - 300 * hash(i, 41) ^ 1.4, 560 + 190 * hash(i, 42)
		local len = 5 + hash(i, 43) * 11
		local c = K.egg(V(len, 0.5, 1.2 + hash(i, 44)), F(0, -60, 0), FOAM, M.SmoothPlastic, 0.25)
		K.every(function(t: number)
			-- (out to the mouth of the bay, faster and faster)
			local go = 9 * t + 5 * t * t
			local p = origin + V(x0 - go, y(t) + 0.3 + 0.12 * sin(t * 3 + i), z0 + 5 * sin(i + t * 0.8))
			c.CFrame = F(p) * A(0, (hash(i, 45) - 0.5) * 0.9, 0)
			c.Transparency = 0.2 + 0.7 * clamp01((t - 2.6) / 1.6)
		end)
	end
end
-- water that runs off a roof's edge while the sea sinks under it
local function pours(K: any, a: Vector3, b: Vector3, y: (number) -> number, from: number, to: number)
	local n = K.many(9, 3)
	for i = 1, n do
		local at = a:Lerp(b, (i - 0.5) / n)
		local s = K.egg(V(0.7, 3, 0.5), F(0, -60, 0), FOAM, M.SmoothPlastic, 1)
		local beat, t0 = 0.5 + 0.25 * hash(i, 51), hash(i, 52)
		K.every(function(t: number)
			if t < from or t > to + 0.6 then
				s.Transparency = 1
				return
			end
			local k = ((t / beat) + t0) % 1
			local fall = max(1, at.Y - y(t))
			local g = min(fall, 24 * k * k + 6 * k)
			s.CFrame = F(at - UP * g)
			s.Size = V(0.4 + 0.7 * (1 - k), 1.4 + 3.4 * k, 0.4)
			s.Transparency = 0.25 + 0.5 * k + (if g >= fall then 0.4 else 0) + 0.6 * clamp01((t - to) / 0.6)
		end)
	end
end
-- what lies on the floor of the bay once the water has gone: pools, wet stones, weed that has nothing to hold it up
local function seabed(K: any, on: any)
	for i = 1, K.many(34, 10) do
		local x, z = -250 - 330 * hash(i, 91), 596 + 190 * hash(i, 92)
		local street = z > 612 and z < 668
		local y = if street then -15.9 else -13.92
		K.egg(V(9 + 17 * hash(i, 93), 0.22, 5 + 9 * hash(i, 94)), F(on(x, y, z)) * A(0, hash(i, 95) * 3, 0), rgb(96, 142, 158), M.Glass, 0.25) -- art: a pool the tide left
	end
	for i = 1, K.many(26, 6) do
		local x, z = -300 - 270 * hash(i, 101), 672 + 104 * hash(i, 102)
		if i % 2 == 0 then
			local s = 1.4 + 2.6 * hash(i, 103)
			K.egg(V(s * 1.5, s * 0.8, s), F(on(x, -13.8, z)) * A(0, hash(i, 104) * 6, 0), rgb(72, 78, 82):Lerp(rgb(104, 104, 98), hash(i, 105)), M.Slate) -- art: wet stone
		else
			for q = 0, if K.low then 1 else 3 do
				local a = hash(i, 106) * 6 + q * 1.5
				K.egg(V(0.9, 0.35, 6 + 5 * hash(i, 107 + q)), F(on(x, -13.7, z)) * A(0, a, 0) * F(0, 0, -3) * A(0.06, 0, 0.3), rgb(46, 84, 54):Lerp(rgb(94, 104, 46), hash(i, 111 + q))) -- art: weed
			end
		end
	end
end
-- THE WAVE: one long wall of sea bent round the bay, with a white lip that leans. at: the middle of its foot; it
-- faces -Z. h(t): how much of it stands (0: none of it is there)
local FACE = { { 34, 0 }, { 10, 0.17 }, { -5, 0.42 }, { -8, 0.68 }, { 0, 0.88 }, { 15, 1 }, { 29, 0.95 }, { 35, 0.84 } }
local function wave(K: any, at: Vector3, wide: number, tall: number, h: (number) -> number)
	local n = K.many(19, 9)
	local w = wide / n
	local deep, thin, foam = rgb(16, 84, 112), rgb(104, 214, 214), WHITE:Lerp(FOAM, 0.5) -- art: deep water, and where the light comes through it
	for i = 1, n do
		local x = -wide / 2 + (i - 0.5) * w
		-- (its two arms reach forward, round the town)
		local base = at + V(x, 0, -110 * (x / (wide / 2)) ^ 2)
		local turn = A(0, 0.38 * x / (wide / 2), 0)
		local slabs, streaks = {}, {}
		for j = 1, #FACE - 1 do
			local k = (j - 1) / (#FACE - 2)
			slabs[j] = K.part(V(w * 1.3, 5, 10), F(0, -400, 0), if j >= #FACE - 2 then foam else deep:Lerp(thin, k * 0.95 + 0.07 * hash(i, 120 + j)), M.SmoothPlastic)
		end
		for q = 1, if K.low then 2 else 7 do
			-- (the first two lie along the lip, the rest is dragged down its face)
			streaks[q] = K.egg(if q <= 2 then V(w * 1.25, 7 + 3 * hash(i, 130 + q), 12) else V(2 + 2 * hash(i, 130 + q), 2, 34 + 30 * hash(i, 133 + q)), F(0, -400, 0), foam, M.SmoothPlastic, if q <= 2 then 0 else 0.35)
		end
		K.every(function(t: number)
			local up = h(t)
			if up <= 0 then
				return
			end
			local high = tall * up * (0.95 + 0.05 * sin(i * 0.62 + t * 0.9))
			local lean = tall / 100 * (0.7 + 0.5 * up)
			local frame = F(base) * turn
			local function point(k: number): Vector3
				local f = clamp(k, 1, #FACE)
				local a = floor(min(f, #FACE - 1))
				local r = f - a
				local p, q = FACE[a], FACE[a + 1]
				return V(0, high * lerp(p[2], q[2], r), -lean * lerp(p[1], q[1], r))
			end
			for j, slab in slabs do
				local p, q = point(j), point(j + 1)
				local d = q - p
				slab.Size = V(w * 1.3, 5, d.Magnitude * 1.12)
				slab.CFrame = frame * F((p + q) / 2) * A(atan2(d.Y, -d.Z), 0, 0)
			end
			for q, e in streaks do
				if q <= 2 then
					local p = point(#FACE - 2.1 + q * 0.9)
					e.CFrame = frame * F(p + V(w * 0.2 * sin(i * 5 + q * 2), 2.5, -2)) * A(0.2, 0, 0.09 * sin(i * 3 + q))
				else
					local run = (hash(i, 140 + q) + t * 0.35) % 1
					local k = lerp(5.6, 2.4, run)
					local p, p2 = point(k), point(k + 0.4)
					local d = p2 - p
					e.CFrame = frame * F(p + V((hash(i, 150 + q) - 0.5) * w, 0, -3)) * A(atan2(d.Y, -d.Z), 0, 0)
				end
			end
		end)
	end
end
-- the storm's rain, round the lens
local function rain(K: any, cam: any, few: boolean?)
	local host = K.part(V(110, 1, 110), F(0, -60, 0), WHITE, M.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", if K.low then 180 elseif few then 380 else 640
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 0.7), NumberRange.new(110, 130), Vector2.new(5, 5)
	e.EmissionDirection, e.Orientation = Enum.NormalId.Bottom, Enum.ParticleOrientation.VelocityParallel
	e.Size, e.Squash = NumberSequence.new(0.2), NumberSequence.new(-3)
	e.Color, e.Transparency = ColorSequence.new(rgb(202, 216, 230)), NumberSequence.new(0.4) -- art: silver rain
	e.Parent = host
	K.every(function()
		host.CFrame = F(cam.CFrame.Position + V(0, 40, 0) + cam.CFrame.LookVector * V(26, 0, 26))
	end)
end

Film.TIDE = 7.6
function Film.tide(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GLASS)
	local Story = shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC[d.story or "saltwind"]
	local origin = v3(d.origin)
	local town, water = island("saltwind", "Drowned"), island("saltwind", "Tide")
	-- (the old town has to be here already, or there is nothing to see under the water)
	if not (K and T and T.tide and origin and town and town:FindFirstChild("Tram", true) and town:FindFirstChild("ClockFace", true) and #town:GetDescendants() > 120) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	K.look(on(-300, 0, 640), origin.Y - 14)
	-- the sea: full, then it goes, and doesn't stop going
	local GO, GONE = 0.55, 4
	local function y(t: number): number
		return -0.75 - 14.5 * smooth(clamp01((t - GO) / (GONE - GO)))
	end
	hideReal(K, S, on(-146, 3, 628), 40, { water, island("saltwind", "OldStreet") })
	bay(K, origin, y)
	-- who stands at the top of the old street when it happens
	local me = K.double(S.char, F(on(-151, 3, 633)) * A(0, rad(94), 0))
	local tilda = K.cast_(T, "tilda", F(on(-147.5, 3, 624.5)) * A(0, rad(84), 0))
	local corin = if K.low then nil else K.cast_(T, "corin", F(on(-141.5, 4, 637.5)) * A(0, rad(96), 0))
	if not me then
		return false
	end
	me:snap("ease")
	if tilda then
		tilda:snap("huddle")
		tilda:mood("calm")
	end
	if corin then
		corin:snap("ease")
	end
	-- water off the roofs and off the tram, as they come up
	for _, q in { { -298, 590, 13 }, { -326, 601, 13 }, { -366, 577, 11 }, { -304, 700, 13 }, { -346, 688, 5 } } do
		pours(K, on(q[1] - 11, -14 + q[3], q[2]), on(q[1] + 11, -14 + q[3], q[2]), y, 1, 3.9)
	end
	-- the glass: in the street, round the square, row on row up to the church
	local cells = {}
	for i = 1, K.many(44, 18) do
		local x, z
		if i <= 14 then
			-- (both sides of the street)
			x, z = -262 - (i - 1) // 2 * 26 - hash(i, 61) * 5, if i % 2 == 0 then 660 + hash(i, 62) * 5 else 622 - hash(i, 62) * 5
		else
			local ringK = (i - 15) % 3
			local a = (i - 15) * 0.71 + ringK
			local r = 27 + ringK * 10
			x, z = -470 + cos(a) * r, 672 + sin(a) * r * 0.95
		end
		if not (math.abs(x + 346) < 12 and z > 668) then
			cells[i] = cell(K, F(on(x, -14, z)) * A(0, hash(i, 63) * 6, 0), 0.92 + hash(i, 64) * 0.16, i % 3 == 0)
		end
	end
	K.every(function(t: number)
		for i, c in cells do
			if c.light then
				c.light.Brightness = 0.5 + 0.5 * sin(t * 2.2 + i * 1.3)
			end
		end
	end)
	-- the one we come close to: a real face in there
	local HERO = F(on(-438, -14, 652)) * A(0, rad(-62), 0)
	local hero = cell(K, HERO, 1, true, true)
	local soul = nil
	do
		local ok, a = pcall(K.Actors.person, S.folder, { name = "In the glass", civilian = true })
		if ok and a and a.root then
			a:place(HERO * F(0, 0.4, 0))
			a:snap("huddle")
			-- (fast asleep; until the glass shakes)
			a:mood("gone")
			table.insert(K.cast, a)
			soul = a
		end
	end
	seabed(K, on)
	-- beyond the bar the sea stands up, and waits
	wave(K, on(-490, -4, 944), 1040, 112, function(t: number): number
		return if t < 6.2 then 0 else 0.5 + 0.5 * smooth(clamp01((t - 6.25) / 1.5))
	end)
	-- the light: a warm evening one moment, the storm the next
	local Moods = shared("Hunter", "WorldMoods")
	local warm, storm = Moods and Moods.outdoor("saltwind", 17.2, "clear", "landing"), Moods and Moods.outdoor("saltwind", 17.9, "rain", "tide")
	if warm and storm then
		local far = false
		local function mix(k: number, more: number): any
			local m = table.clone(storm)
			for q, v in storm do
				local w = warm[q]
				if typeof(v) == "Color3" and typeof(w) == "Color3" then
					m[q] = w:Lerp(v, k)
				elseif type(v) == "number" and type(w) == "number" then
					m[q] = lerp(w, v, k)
				end
			end
			m.air = table.clone(storm.air)
			-- (the last look is a far one: less between the lens and what stands out there)
			local clear = if far then 0.55 else 1
			m.air.density, m.air.haze = lerp(warm.air.density, storm.air.density, k) * clear, lerp(warm.air.haze, storm.air.haze, k) * clear
			if typeof(warm.air.color) == "Color3" and typeof(storm.air.color) == "Color3" then
				m.air.color = (warm.air.color :: Color3):Lerp(storm.air.color, k)
			end
			m.exposure = (m.exposure or 0) + more
			-- (and the cloud comes over: the sky's own, client/WorldLight)
			m.cover, m.cloud = lerp(0.44, 0.96, k), rgb(255, 248, 238):Lerp(rgb(104, 114, 128), k) -- art: storm cloud
			return m
		end
		local set = K.mood(mix(0, 0))
		local flash = { 2.52, 5.9, 6.75 }
		local last = -1
		K.every(function(t: number)
			local more = 0
			for _, f in flash do
				if t >= f and t < f + 0.3 then
					more = max(more, 0.7 * (1 - (t - f) / 0.3))
				end
			end
			local k = smooth(clamp01((t - 0.3) / 1.9))
			far = t > 6.33
			local mark = k + more * 10 + (if far then 3 else 0)
			if set and math.abs(mark - last) > 0.01 then
				last = mark
				set(mix(k, more))
			end
		end)
	end
	rain(K, Workspace.CurrentCamera)

	-- 1. from behind them, low: the water lies at their feet, and then it runs
	local e1, e2 = on(-136.6, 6.4, 629.2), on(-139.2, 9.9, 629.6)
	P:shot(2.5, api.MOVES.dolly(e1, e2, on(-176, 3, 631), on(-300, -11, 640)), { ease = "inOut", fov = { 62, 54 }, roll = { 1, -1 }, collide = false })
	P:at(0.05, function()
		api.sound("amb.wind", on(-150, 6, 628), { volume = 0.8 })
		api.sound("aquatic.water", on(-180, 0, 630), { volume = 0.6 })
	end)
	P:at(GO, function()
		api.sound("earth.rumble", on(-190, 0, 630), { volume = 0.9, pitch = 0.8 })
		api.sound("aquatic.water", on(-200, 0, 630), { volume = 1, pitch = 0.7 })
		api.call("CombatFx", "shake", 0.3)
		if tilda then
			tilda:pose("lean", 8)
			tilda:mood("surprised")
			tilda:look(on(-260, -8, 640))
		end
	end)
	P:at(1.15, function()
		me:pose("brace", 7)
		me:look(on(-300, -10, 640))
		if corin then
			corin:pose("point", 6)
			corin:look(on(-300, -10, 640))
		end
	end)
	-- 2. over the wet roofs, down past the stopped clock into the square: they stand there row on row
	P:shot(2.1, api.MOVES.dolly(on(-392, 38, 742), on(-420, 3, 716), on(-486, 30, 786), on(-478, -9, 664)), { ease = "smooth", fov = { 58, 60 }, roll = { -2, 1.5 }, collide = false })
	P:at(2.52, function()
		api.sound("amb.thunder", on(-486, 40, 780), { volume = 1 })
		api.sound("bell.chime", on(-486, 34, 786), { volume = 0.5, pitch = 0.6 })
	end)
	P:at(2.7, function()
		api.card(P.words)
	end)
	-- 3. one of them, close: asleep. And then not
	local face = (HERO * F(0, 6, 0)).Position
	local n1, n2 = (HERO * F(1.6, 4.4, -9.5)).Position, (HERO * F(0.5, 5.6, -5.6)).Position
	P:shot(1.75, api.MOVES.dolly(n1, n2, face - UP * 0.8, face - UP * 0.1), { ease = "out", fov = { 48, 42 }, roll = { 2, 0 }, collide = false })
	P:at(5.45, function()
		if soul then
			soul:pose("flinch", 14)
			soul:mood("afraid")
		end
		api.sound("frost.cracks", face, { volume = 0.8, pitch = 1.3 })
		api.sound("cine.whomp", face, { volume = 0.6 })
	end)
	K.over(5.4, 5.62, function(k)
		local shiver = 0.05 * sin(k * 60) * (1 - k)
		hero.glass.CFrame = HERO * F(shiver, 4.7, 0)
	end)
	-- 4. from among them, back up the street and out: the sea stands up behind the town, and waits
	P:shot(1.25, api.MOVES.dolly(on(-424, -9.6, 640), on(-415, 2.5, 616), on(-484, 16, 792), on(-496, 48, 960)), { ease = "out", fov = { 62, 56 }, roll = { -1.5, 0.5 }, collide = false })
	P:at(6.36, function()
		api.sound("aquatic.water", on(-480, 20, 900), { volume = 1, pitch = 0.55 })
		api.sound("cine.gong", on(-470, 10, 760), { volume = 0.7, pitch = 0.6 })
	end)
	P.grade = function(t: number)
		local k = smooth(clamp01((t - 0.3) / 2))
		local bri = 0
		for _, f in { 2.52, 5.9, 6.75 } do
			if t >= f and t < f + 0.22 then
				bri = 0.16 * (1 - (t - f) / 0.22)
			end
		end
		return { sat = 0.06 - 0.16 * k, con = 0.03 + 0.1 * k, bri = bri, tint = rgb(255, 246, 230):Lerp(rgb(226, 240, 248), k) } -- art: the evening going out of it
	end
	P.handBack = { keep = true }
	return true
end

-- ── ACT THREE: THE WINGS ────────────────────────────────────────────────────────────────
-- one of her wings, as big as a hillside: panes of glass between lit veins. at: where it leaves her back; s: which
-- side (1 or -1); open(t): how it stands: how far it is spread (0..1), how high it is lifted (radians)
local VIOLET = rgb(186, 150, 232) -- art: what the last light does in the glass
-- a round thing that shines by itself (K.part would lay a beam along it, for a straight one)
local function lit(K: any, size: Vector3, cf: CFrame, color: Color3, clear: number?): BasePart
	local p = K.egg(size, cf, color, M.SmoothPlastic, clear)
	p.Material = M.Neon
	return p
end
local function wing(K: any, at: CFrame, s: number, long: number, wide: number, open: (number) -> (number, number, number))
	local pieces = {}
	local function chord(u: number): number
		return wide * (0.24 + 0.76 * sin(pi * min(1, u ^ 1.25 * 0.93 + 0.05)) ^ 0.8)
	end
	local function lead(u: number): number
		return wide * 0.3 * sin(pi * u * 0.8)
	end
	local function add(size: Vector3, x: number, y: number, roll: number, color: Color3, mat: any, clear: number, z: number?)
		local far = F(at.Position - UP * 600)
		table.insert(pieces, { p = if mat == M.Neon then lit(K, size, far, color, clear) else K.egg(size, far, color, mat, clear), x = x, y = y, roll = roll, z = z or 0 })
	end
	local COLS, ROWS = K.many(7, 5), K.many(3, 2)
	for i = 1, COLS do
		local u = (i - 0.5) / COLS
		local c = chord(u)
		for j = 1, ROWS do
			local v = (j - 0.5) / ROWS
			local tone = GLASS:Lerp(VIOLET, clamp01(u * 0.95 - 0.38 + 0.22 * hash(i, j + 160))):Lerp(AMBER, 0.55 * clamp01(0.35 - u) * 2.4)
			add(V(long / COLS * 1.3, c / ROWS * 1.28, 1.6), u * long, lead(u) - c * v, 0.1 * (hash(i, 170 + j) - 0.5) + 0.16 * (v - 0.5), tone:Lerp(WHITE, 0.12 * hash(i, 180 + j)), M.Glass, 0.24 + 0.14 * hash(i, 190 + j), 0.5 * (j - 2))
		end
	end
	-- the veins: one thick one along the front, two thin ones behind it, and the ribs between them
	for r = 0, ROWS do
		local n = if r == 0 then K.many(12, 7) else K.many(9, 5)
		for i = 1, n do
			local u0, u1 = (i - 1) / n, i / n
			local v = r / ROWS
			local a = V(u0 * long, lead(u0) - chord(u0) * v, 0)
			local b = V(u1 * long, lead(u1) - chord(u1) * v, 0)
			local d = b - a
			local thick = if r == 0 then 9 - 5.4 * u0 else 3.4 - 1.6 * u0
			add(V(d.Magnitude * 1.16, thick, thick * 0.9), (a.X + b.X) / 2, (a.Y + b.Y) / 2, atan2(d.Y, d.X), AMBER:Lerp(rgb(255, 214, 140), 0.4 + 0.5 * u0), if r == 0 and i <= 2 then M.SmoothPlastic else M.Neon, 0) -- art: lit veins
		end
	end
	for i = 1, COLS - 1 do
		local u = i / COLS
		local c = chord(u)
		add(V(2.2, c * 0.98, 2.2), u * long, lead(u) - c / 2, 0.12, rgb(255, 206, 130), M.Neon, 0.1) -- art: lit veins
	end
	K.every(function(t: number)
		local spread, lift, turn = open(t)
		local root = at * A(0, -s * turn, 0) * A(0, 0, s * lift)
		for _, q in pieces do
			-- (folded, the panes lie over each other near her back)
			q.p.CFrame = root * F(s * q.x * (0.18 + 0.82 * spread), q.y * (0.35 + 0.65 * spread), q.z + (1 - spread) * q.x * 0.06) * A(0, 0, s * q.roll)
		end
	end)
end
-- the wind of it, as it passes: long thin streaks along `dir`
local function streaks(K: any, at: Vector3, dir: Vector3, box: Vector3, n: number, from: number, to: number, speed: number)
	local side = V(-dir.Z, 0, dir.X)
	for i = 1, n do
		local s = lit(K, V(0.08 + 0.08 * hash(i, 201), 0.08 + 0.07 * hash(i, 202), 7 + 9 * hash(i, 203)), F(at - UP * 400), if i % 5 == 0 then rgb(255, 214, 150) else rgb(222, 244, 240), 1) -- art: grit in the wind
		local t0 = from + (to - from) * hash(i, 204)
		local off = side * (hash(i, 205) - 0.5) * box.X + UP * hash(i, 206) * box.Y
		local life = box.Z / speed
		K.over(t0, t0 + life, function(k)
			local p = at + off + dir * ((k - 0.5) * box.Z) + UP * 0.6 * sin(k * 5 + i)
			s.CFrame = CFrame.lookAt(p, p + dir)
			s.Transparency = 0.25 + 0.75 * math.abs(k * 2 - 1) ^ 2
		end)
	end
end

Film.WINGS = 7.5
function Film.wings(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GLASS)
	local origin = v3(d.origin)
	local face, peak = island("saltwind", "GlassGate"), island("saltwind", "Peak")
	if not (K and origin and face and peak and #face:GetDescendants() > 40) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	-- (the mouth of the nest: where its arch stands)
	local arch = face:FindFirstChild("GateRib", true)
	local gz = if arch then arch.CFrame.Position.Z - origin.Z else -243
	local GATE = on(138, 58, gz)
	K.look(on(138, 58, gz + 40), origin.Y + 58)
	local others = hideReal(K, S, on(138, 60, gz + 44), 130)
	-- who stands before it: you in the middle, whoever is with you beside you, else two of the relief
	local me = K.double(S.char, F(on(137, 61, gz + 33)))
	if not me then
		return false
	end
	me:snap("ease")
	local crew = { me }
	for i, q in { { 145.5, 38, 0.14 }, { 128.5, 37, -0.16 }, { 152.5, 44, 0.2 } } do
		if i > (if K.low then 1 else 3) then
			break
		end
		local at = F(on(q[1], 61, gz + q[2])) * A(0, q[3], 0)
		local a = if others[i] then K.double(others[i], at) else (if i == 1 then K.hunter("Relief Hunter", "vanguard", "sunforged_greatsword", at) elseif i == 2 then K.hunter("Relief Hunter", "ranger", "sunfire_longbow", at) else K.hunter("Relief Hunter", "healer", "sage_staff", at))
		if a then
			a:snap("ease")
			table.insert(crew, a)
		end
	end
	-- the light: the storm is through, the sun goes down under it
	local Moods = shared("Hunter", "WorldMoods")
	local dusk = Moods and Moods.outdoor("saltwind", 17.95, "clear", "wings")
	if dusk then
		-- (what stands over the crater is far away: less between the lens and it)
		dusk = table.clone(dusk)
		dusk.air = table.clone(dusk.air)
		dusk.air.density, dusk.air.haze = dusk.air.density * 0.62, dusk.air.haze * 0.7
		K.mood(dusk)
	end

	-- ── the gate: green glass grown over the mouth like organ pipes, lit from inside. It bursts ──
	local BREAK = 0.75
	local skin = {}
	for i = -4, 4 do
		local tall = 5 + 22 * math.sqrt(max(0, 1 - (i / 4.7) ^ 2))
		for j = 0, 1 do
			local h = tall * (1 - 0.3 * j * hash(i + 5, 210))
			table.insert(skin, {
				p = K.egg(V(4.6 - j, h * 1.15, 3.4), F(GATE), GLASS:Lerp(if j == 0 then rgb(60, 150, 150) else rgb(190, 255, 236), 0.4), M.Glass, 0.22 + 0.2 * j), -- art: the gate's glass
				at = V(i * 3.7 + j * 1.8, h * 0.46, 3 + j * 1.4), lean = 0.07 * (hash(i + 5, 211) - 0.5),
			})
		end
	end
	local glow = K.light(GATE + V(0, 10, -4), rgb(255, 190, 96), 1.4, 44) -- art: the lamps inside
	K.every(function(t: number)
		if glow then
			glow.Brightness = 1.2 + 0.5 * sin(t * 17) * clamp01(t / BREAK) + (if t > BREAK then 2.6 * clamp01(1 - (t - BREAK) / 1.2) else 0)
		end
	end)
	K.over(0, BREAK, function(k)
		for i, q in skin do
			q.p.CFrame = F(GATE + q.at + V(0.3 * k * k * sin(k * 90 + i * 2), 0, k * k * 2)) * A(0.08 * k * k, 0, q.lean)
		end
	end)
	K.over(BREAK, BREAK + 0.05, function()
		for _, q in skin do
			q.p.Transparency = 1
		end
	end)
	for i = 1, K.many(56, 20) do
		local a, r = hash(i, 221) * 6.28, 13 * hash(i, 222) ^ 0.5
		local from = GATE + V(cos(a) * r * 1.1, 11 + sin(a) * r * 0.8, 5)
		local v = V(cos(a) * (6 + 10 * hash(i, 223)), 5 + 11 * hash(i, 224) + sin(a) * 5, 26 + 40 * hash(i, 225))
		local size = 0.5 + 1.9 * hash(i, 226) ^ 2
		local q = K.part(V(size * 0.35, size * 1.3, size), F(from - UP * 300), GLASS:Lerp(WHITE, 0.4 * hash(i, 227)), M.Glass, 1, if i % 2 == 0 then "WedgePart" else "CornerWedgePart")
		local spin = V(hash(i, 228) * 9, hash(i, 229) * 11, hash(i, 230) * 7)
		K.over(BREAK, BREAK + 1.7, function(k)
			local g = k * 1.7
			local p = from + v * (g * 0.86) - UP * 15 * g * g
			if p.Y < origin.Y + 58.2 then
				p = V(p.X, origin.Y + 58.2, p.Z)
			end
			q.CFrame = F(p) * A(spin.X * g, spin.Y * g, spin.Z * g)
			q.Transparency = 0.12 + 0.88 * clamp01((k - 0.7) / 0.3)
		end)
	end
	streaks(K, on(138, 58, gz + 40), V(0, 0, 1), V(54, 15, 70), K.many(40, 14), BREAK, 1.9, 74)

	-- ── over the crater: her wings. First the front pair stands up out of it, folded; then all four fall open ──
	local HEART = F(on(160, 326, -548))
	local UPAT, OPENAT, BEAT = 2.0, 2.75, 5.95
	local function pair(rise: number, high: number, low_: number, swing: number, late: number)
		return function(t: number): (number, number, number)
			local o = clamp01((t - OPENAT - late) / 1.35)
			-- (past where they rest, and back)
			local e = 1 - (1 - o) ^ 3 * cos(o * 5)
			local beat = if t > BEAT then sin(clamp01((t - BEAT) / 0.85) * pi * 2) * clamp01(1 - (t - BEAT - 0.5)) else 0.05 * sin(t * 2.2 + late * 9)
			return clamp01(e), lerp(high, low_, e) - swing * beat, 0.35 - 0.2 * e
		end
	end
	for s = -1, 1, 2 do
		wing(K, HEART * F(s * 14, 10, 0), s, 330, 128, pair(0, 1.4, 0.44, 0.42, 0))
		if not K.low then
			wing(K, HEART * F(s * 16, -22, 8), s, 246, 98, pair(0, 1.16, -0.1, 0.34, 0.16))
		end
	end
	-- (they come up out of the crater before they open)
	local mist = {}
	for i = 1, K.many(22, 8) do
		local a = hash(i, 241) * 6.28
		mist[i] = { p = K.egg(V(60 + 50 * hash(i, 242), 16 + 16 * hash(i, 243), 50 + 40 * hash(i, 244)), F(HEART.Position - UP * 300), rgb(232, 176, 128):Lerp(rgb(150, 130, 160), hash(i, 245)), M.SmoothPlastic, 1), a = a, r = 60 + 50 * hash(i, 246) } -- art: smoke lit from inside the crater
	end
	K.every(function(t: number)
		local up = clamp01((t - UPAT) / 1.2)
		local gone = if t > BEAT + 0.12 then smooth(clamp01((t - BEAT - 0.12) / 0.8)) else 0
		for i, m in mist do
			local r = m.r * (0.7 + 0.5 * up) + 330 * gone
			m.p.CFrame = F(HEART.Position + V(cos(m.a + t * 0.12) * r, -26 + 22 * up + 12 * sin(t + i) - 90 * gone, sin(m.a + t * 0.12) * r * 0.8)) * A(0, -m.a, 0)
			m.p.Transparency = 1 - 0.5 * up * (1 - gone * 0.9)
		end
	end)
	swarm(K, HEART.Position + UP * 40, K.many(72, 24), function(t: number)
		return 0.62 + 0.5 * smooth(clamp01((t - OPENAT) / 1.6)) + (if t > BEAT then 0.5 * smooth(clamp01((t - BEAT) / 1)) else 0)
	end, nil, 0.42)
	if not K.low then
		local lit = K.light(HEART.Position + UP * 10, rgb(255, 196, 110), 0, 60) -- art: the crater, lit from inside
		K.every(function(t: number)
			if lit then
				lit.Brightness = 4 * clamp01((t - UPAT) / 0.6)
			end
		end)
	end

	-- 1. behind the crew: the glass over the mouth shivers, and bursts out at them
	P:shot(2.05, api.MOVES.dolly(on(134.4, 62.4, gz + 46), on(131.8, 63.4, gz + 55), on(138.6, 65, gz), on(138, 68, gz)), { ease = "out", fov = { 54, 64 }, roll = { 0, -2 }, collide = false })
	P:at(0.02, function()
		api.sound("frost.cracks", GATE, { volume = 0.9, pitch = 0.8 })
		api.sound("earth.rumble", GATE, { volume = 0.8 })
	end)
	P:at(BREAK - 0.04, function()
		me:pose("brace", 9)
		me:mood("resolute")
		for i = 2, #crew do
			crew[i]:pose(if i == 2 then "shield" else "brace", 10)
			crew[i]:mood("shout")
		end
		api.sound("frost.shatter", GATE, { volume = 1 })
		api.sound("cine.boom", GATE, { volume = 0.9 })
		api.call("CombatFx", "shake", 0.6)
	end)
	-- 2. they look up: out of the crater, against the last light, and open
	P:shot(3.05, api.MOVES.dolly(on(104, 64, -120), on(78, 84, -84), on(158, 292, -548), on(160, 340, -548)), { ease = "inOut", fov = { 56, 68 }, roll = { 2, -1 }, collide = false })
	P:at(UPAT + 0.05, function()
		api.sound("amb.wind", on(138, 80, -160), { volume = 0.8 })
		api.sound("insect.buzz", nil, { volume = 0.7, pitch = 0.4 })
		for _, a in crew do
			a:pose("ease", 4)
			a:look(on(160, 300, -548))
			a:mood("surprised")
		end
	end)
	P:at(OPENAT, function()
		api.sound("cine.gong", nil, { volume = 0.9, pitch = 0.7 })
		api.sound("cine.shimmer", nil, { volume = 0.8, pitch = 0.8 })
		api.call("CombatFx", "shake", 0.25)
	end)
	P:at(OPENAT + 0.35, function()
		api.card(P.words)
	end)
	-- 3. their faces in the light of it; and she beats them, once
	P:shot(1.35, api.MOVES.dolly(on(134.4, 62.2, gz + 21.5), on(135.6, 62.8, gz + 23.4), on(138.6, 62.9, gz + 37), on(138.4, 63.1, gz + 37)), { ease = "smooth", fov = { 50, 44 }, roll = { -2, 2 }, collide = false })
	streaks(K, on(138, 58, gz + 34), V(0, 0, 1), V(30, 11, 46), K.many(46, 16), BEAT, 6.5, 80)
	-- (the light of them on the faces)
	local shine = K.light(on(136, 70, gz + 22), GLASS, 0, 34)
	K.every(function(t: number)
		if shine then
			shine.Brightness = 2.2 * clamp01((t - OPENAT) / 0.8) * (0.8 + 0.2 * sin(t * 5)) * (if t > BEAT then 1.4 else 1)
		end
	end)
	P:at(BEAT - 0.03, function()
		me:pose("brace", 12)
		me:mood("fierce")
		for i = 2, #crew do
			crew[i]:pose(if i == 3 then "flinch" else "shield", 12)
			crew[i]:mood("afraid")
		end
		api.sound("cine.whomp", nil, { volume = 1, pitch = 0.6 })
		api.sound("amb.wind", nil, { volume = 1.2, pitch = 1.3 })
		api.call("CombatFx", "shake", 0.7)
	end)
	-- 4. from far out over the wood: what they are about to walk into
	P:shot(1.05, api.MOVES.dolly(on(470, 120, 60), on(500, 138, 96), on(160, 268, -500), on(154, 262, -480)), { ease = "out", fov = { 52, 56 }, roll = { 1, 0 }, collide = false })
	P.grade = function(t: number)
		local hit = if t >= BREAK and t < BREAK + 0.2 then 0.2 * (1 - (t - BREAK) / 0.2) else 0
		return { sat = 0.08, con = 0.08, bri = hit, tint = rgb(255, 244, 236) } -- art: the last light
	end
	P.handBack = { keep = true }
	return true
end

-- ── THE END ───────────────────────────────────────────────────────────────────────────
-- On the pier, both times. Won: the glass comes down off the mountain in the first sun, and there they stand,
-- whoever lived; where somebody is missing, a lamp. Lost: the last boat leaves by night with whoever lived
-- under blankets, and the captain stays on the pier with hers, for one more.
--   d.who: who lived (ids of the story's cast), d.more: how many more came out of the water and the glass
--   d.light, d.bell: the cape light burns; the school's bell still hangs

-- the Tern, made here (her builder is everybody's: Hunter/IslandBoat), so she is there wherever the real one is
local function tern(K: any, S: any, T: any, H: CFrame): any
	local Boat = shared("Hunter", "IslandBoat")
	if not Boat then
		return nil
	end
	local hero = Instance.new("Model")
	hero.Name = "Hero"
	local B = {
		put = function(name: string, pos: Vector3, size: Vector3, color: Color3, mat: any, _solid: boolean?, rot: CFrame?, o: any): any
			o = o or {}
			local p: any = Instance.new(if o.wedge then "WedgePart" else "Part")
			p.Name, p.Anchored = name, true
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, o.shadow == true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if o.shape then
				p.Shape = o.shape
			end
			p.Size, p.CFrame, p.Color, p.Material = size, CFrame.new(pos) * (rot or CFrame.identity), color, mat
			p.Transparency = if o.ghost then 1 else o.clear or 0
			if o.role then
				p:SetAttribute("WorldRole", o.role)
			end
			p.Parent = hero
			return p
		end,
	}
	local Theme: any = nil
	pcall(function()
		Theme = require((script.Parent :: any).UI.Theme)
	end)
	Boat.build(B, H, {
		hull = if T.ride.hull then rgb(T.ride.hull[1], T.ride.hull[2], T.ride.hull[3]) else rgb(58, 104, 150), -- art: the Tern's own paint
		trim = if T.ride.trim then rgb(T.ride.trim[1], T.ride.trim[2], T.ride.trim[3]) else rgb(240, 238, 230), name = T.ride.boat, deck = T.ride.deck, -- art: and her stripe
		sign = function(board: BasePart, face: Enum.NormalId, text: string, ink: Color3)
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize, g.LightInfluence = face, Vector2.new(600, 104), 1
			local l = Instance.new("TextLabel")
			l.Size, l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3 = UDim2.fromScale(1, 1), 1, text, true, ink
			pcall(function()
				l.FontFace = Theme.fonts.display
			end)
			l.Parent = g
			g.Parent = board
		end,
	})
	local pin = K.part(V(0.2, 0.2, 0.2), H, WHITE, M.SmoothPlastic, 1)
	pin.Parent = hero
	hero.PrimaryPart = pin
	hero.Parent = S.folder
	pcall(function()
		client("KitDresser").dress(hero, "world", "scene")
	end)
	return hero
end
-- how a boat lies on the water at t
local function swell(t: number, seed: number, k: number): CFrame
	return F(0, 0.45 * k * sin(t * 1.3 + seed), 0) * A(rad(1.2) * k * sin(t * 1.3 + 0.9 + seed), 0, rad(1.9) * k * sin(t * 0.95 + seed * 2))
end
-- a lamp left standing where somebody should be: a crate, a candle in glass
local function lampFor(K: any, at: Vector3)
	K.part(V(1.7, 1.2, 1.5), F(at + UP * 0.6) * A(0, 0.4, 0), rgb(150, 112, 74), M.WoodPlanks) -- art: a crate
	K.egg(V(1.1, 0.24, 1.1), F(at + UP * 1.3), rgb(62, 58, 60), M.Metal) -- art: the lamp's foot
	local glass = lit(K, V(0.72, 1.1, 0.72), F(at + UP * 1.92), rgb(255, 206, 124), 0.08) -- art: a candle behind glass
	K.egg(V(0.9, 0.3, 0.9), F(at + UP * 2.55), rgb(62, 58, 60), M.Metal) -- art: and its lid
	local l = K.light(at + UP * 2.2, rgb(255, 196, 112), 0.8, 10) -- art: candlelight
	K.every(function(t: number)
		if l then
			l.Brightness = 0.75 + 0.14 * sin(t * 9 + at.X) + 0.07 * sin(t * 23)
		end
		glass.Transparency = 0.06 + 0.06 * sin(t * 11 + at.X)
	end)
end
-- where their right hand is, as they hold that arm now (Actors.hand is only somewhere in front of them)
local function palm(a: any): Vector3
	local arm = a.now and a.now.ra
	local s = a.scale or 1
	if not arm then
		return a:hand()
	end
	local up, out = rad(arm[1] or 0), rad(arm[2] or 0)
	return (a.ground * F(V(1.5 + 1.5 * sin(out), 3.6 - 1.5 * cos(up) * cos(out), -1.5 * sin(up)) * s)).Position
end
-- parts from here and there, for K.unseen, which asks a body for what is in it
local function these(list: { any }): any
	return { GetDescendants = function()
		return list
	end }
end
-- somebody nobody asked the name of: what they look like is theirs (the same one every time)
local function stranger(K: any, S: any, key: string, at: CFrame, small: number?): any
	local Looks = shared("Hunter", "Looks")
	local ok, a = pcall(function()
		local look = Looks.forPerson("isle:end:" .. key, nil, { civilian = true })
		return K.Actors.person(S.folder, { name = "Islander", look = look, civilian = true, scale = small })
	end)
	if not (ok and a and a.root) then
		return nil
	end
	a:place(at)
	table.insert(K.cast, a)
	return a
end
local HOLD = { root = { 6, 0, 0 }, neck = { 10, 24, 6 }, ra = { 70, -34, 0 }, la = { 58, -38, 0 }, rl = { -4, 4 }, ll = { 6, 4 } } -- (arms round somebody)
local CLASP = { root = { 4, 0, 0 }, neck = { 14, 0, 0 }, ra = { 54, -40, 0 }, la = { 54, -40, 0 }, rl = { 2, 3 }, ll = { -3, 3 } } -- (both hands on what they hold before them)

Film.HOME = 7.9
function Film.home(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GLASS)
	local Story = shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC[d.story or "saltwind"]
	local origin = v3(d.origin)
	local harbour, peak = island("saltwind", "Harbour"), island("saltwind", "Peak")
	if not (K and T and origin and harbour and peak and #harbour:GetDescendants() > 60) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local DECK, WATER, ROW = 5, origin.Y - 0.5, 850
	K.look(on(60, DECK, ROW), origin.Y + DECK)
	-- (what stands about on the planks where they stand: crates, crab pots)
	local clutter = {}
	for _, q in harbour:GetDescendants() do
		if q:IsA("BasePart") then
			local p = q.CFrame.Position - origin
			if p.X > 47 and p.X < 73 and p.Z > 838 and p.Z < 872 and p.Y > DECK + 0.4 and not string.find(q.Name, "La", 1, true) and not string.find(q.Name, "Post", 1, true) then
				table.insert(clutter, q)
			end
		end
	end
	local others = hideReal(K, S, on(60, DECK, 836), 60, { these(clutter) })
	local here: { [string]: boolean } = {}
	for _, id in d.who or {} do
		here[id] = true
	end
	local OUT = on(60, DECK, 1400) -- (the sea: where they look once the boats call)
	local UPTO = on(160, 262, -560)

	-- ── who stands there ── they look up at the mountain first, their backs to us; then they turn
	local stands = {}
	local function put(a: any, x: number, z: number, pose: any, mood: string?): any
		if not a then
			return nil
		end
		local at = on(x, DECK, z)
		a:place(CFrame.lookAt(at, V(UPTO.X, at.Y, UPTO.Z)))
		a:snap(if #stands % 3 == 0 then "wonder" elseif #stands % 3 == 1 then "ease" else "relax")
		a:look(UPTO)
		table.insert(stands, { a = a, at = at, pose = pose, mood = mood or "smile" })
		return a
	end
	local function one(id: string, x: number, z: number, pose: any, mood: string?): any
		if here[id] then
			return put(K.cast_(T, id, F(on(x, DECK, z))), x, z, pose, mood)
		end
		lampFor(K, on(x, DECK, z + 0.6))
		return nil
	end
	local hollis = one("hollis", 69.8, ROW, "ease", "smile")
	local tilda = one("tilda", 67.3, ROW - 0.4, if hollis then HOLD else CLASP, if hollis then "joy" else "sad")
	one("corin", 64.4, ROW - 1.4, "relax", "calm")
	local kid = one("min", 61.6, ROW + 0.8, "wave", "joy")
	if kid then
		-- (thirty of them. These are the ones who fit in)
		for i, q in { { 60.4, -2.6, 0.72 }, { 63, -3.6, 0.76 }, { 57.2, -3, 0.82 }, { 65.8, -3.8, 0.7 } } do
			if i > K.many(4, 1) then
				break
			end
			put(stranger(K, S, "class" .. i, F(on(q[1], DECK, ROW + q[2])), q[3]), q[1], ROW + q[2], if i % 2 == 0 then "wave" else "wonder", "joy")
		end
	end
	one("maud", 55.8, ROW - 0.2, CLASP, if kid then "smile" else "sad")
	local birk = one("birk", 50.8, ROW + 0.4, HOLD, "smile")
	local ros = one("ros", if birk then 52.9 else 52.6, ROW + 0.4, if birk then HOLD else CLASP, if birk then "gone" else "sad")
	-- you, in the middle of them, and whoever is with you behind you
	local me = put(K.double(S.char, F(on(58.7, DECK, ROW + 0.4))), 58.7, ROW + 0.4, "ease", "calm")
	if not me or not ros then
		return false
	end
	for i, q in { { 54.4, -4.6 }, { 68.4, -4.8 }, { 51, -5.4 } } do
		if others[i] and i <= K.many(3, 1) then
			put(K.double(others[i], F(on(q[1], DECK, ROW + q[2]))), q[1], ROW + q[2], if i % 2 == 0 then "proud" else "wave", "smile")
		end
	end
	if not K.low then
		for i = 1, min(tonumber(d.more) or 0, 3) do
			local x = ({ 49.8, 70.4, 58.9 })[i]
			put(stranger(K, S, "more" .. i, F(on(x, DECK, ROW - 8.6))), x, ROW - 8.6, if i == 2 then "wave" else "ease", "smile")
		end
	end
	-- Min's lamp, on its string
	if kid then
		local paper = K.egg(V(0.66, 0.8, 0.66), F(on(60, 0, ROW)), rgb(238, 150, 84), M.Fabric, 0.12) -- art: a paper lamp
		local wick = lit(K, V(0.34, 0.46, 0.34), F(on(60, 0, ROW)), rgb(255, 224, 160), 0) -- art: its candle
		local top = K.egg(V(0.44, 0.12, 0.44), F(on(60, 0, ROW)), rgb(74, 52, 40), M.Wood) -- art: its lid
		local cord = K.part(V(0.04, 0.6, 0.04), F(on(60, 0, ROW)), rgb(74, 52, 40), M.Fabric) -- art: its string
		K.every(function(t: number)
			local h = palm(kid)
			local p = h - UP * 1 + V(0.1 * sin(t * 5), 0, 0.1 * cos(t * 4))
			paper.CFrame, wick.CFrame, top.CFrame, cord.CFrame = F(p), F(p), F(p + UP * 0.4), F(p + UP * 0.7)
		end)
	end

	-- ── the light: the sun is just up, over the sea in the east ──
	local Moods = shared("Hunter", "WorldMoods")
	local dawn = Moods and Moods.outdoor("saltwind", 6.5, "clear", "dawn")
	if dawn then
		K.mood(dawn)
	end

	-- ── the mountain: her glass takes the sun, cracks, and slides ──
	local CRACK = 0.55
	local glass = {}
	for _, q in peak:GetDescendants() do
		if q:IsA("BasePart") and (string.find(q.Name, "Glass", 1, true) or q.Name == "CrownLight") and q.CFrame.Position.Y - origin.Y > T.last.glass then
			table.insert(glass, q)
		end
	end
	table.sort(glass, function(a, b)
		return a.CFrame.Position.Y < b.CFrame.Position.Y
	end)
	K.unseen({ these(glass) })
	local MID = on(160, 0, -560)
	-- (shaft by shaft: every piece of one goes with it. The lowest piece comes first, and says where its foot is)
	local shafts = {}
	for _, q in glass do
		local size, cf = q.Size, q.CFrame
		local flat = V(cf.Position.X - MID.X, 0, cf.Position.Z - MID.Z)
		local out = if flat.Magnitude > 1 then flat.Unit else V(0, 0, 1)
		local mine = nil
		for _, s in shafts do
			mine = if s.out:Dot(out) > 0.94 then s else mine
		end
		if not mine then
			mine = { out = out, foot = cf.Position - UP * size.Y * 0.5, pieces = {} }
			table.insert(shafts, mine)
		end
		local tip = q.Name == "CrownLight"
		local p = K.part(size * 1.03, cf, GLASS, M.Glass, 0.02)
		table.insert(mine.pieces, { p = p, cf = cf })
		K.over(0, 0.5, function(k)
			p.Color = rgb(110, 176, 168):Lerp(if tip then rgb(255, 250, 226) else rgb(255, 226, 176), smooth(k)) -- art: from green to gold as the sun reaches it
		end)
	end
	for i, s in shafts do
		local foot, out = s.foot, s.out
		local side = V(-out.Z, 0, out.X)
		local late = CRACK + 0.8 * hash(i, 301)
		local turn = (hash(i, 302) - 0.5) * 0.5
		K.over(late, late + 1.9, function(k)
			-- (it leans out over its foot, breaks off, and goes down the slope)
			local tip = smooth(clamp01(k * 1.5)) * 1.4
			local fall = clamp01((k - 0.26) / 0.74)
			local go = F(foot + out * (170 * fall * fall + 12 * tip) - UP * (210 * fall * fall)) * CFrame.fromAxisAngle(side, -tip) * A(0, turn * k * 2, 0) * F(foot):Inverse()
			for _, q in s.pieces do
				q.p.CFrame = go * q.cf
				q.p.Transparency = clamp01((k - 0.84) / 0.16)
			end
		end)
		-- (splinters off it as it goes, each with the sun in it)
		for j = 1, K.many(5, 1) do
			local size = 4 + 7 * hash(i * 9 + j, 304)
			local q = K.part(V(size * 0.4, size * 1.5, size), F(foot - UP * 500), rgb(255, 236, 198), M.Glass, 0, if j % 2 == 0 then "WedgePart" else "CornerWedgePart") -- art: broken glass in the sun
			local t0 = late + 0.35 + 0.16 * j
			local v = out * (40 + 50 * hash(i * 9 + j, 305)) + side * (hash(i * 9 + j, 306) - 0.5) * 80 + UP * (26 + 30 * hash(i * 9 + j, 307))
			K.over(t0, t0 + 1.9, function(k)
				local g = k * 1.9
				q.CFrame = F(foot + UP * 60 + out * 24 + v * g - UP * 48 * g * g) * A(g * 5 + j, g * 3, g * 4)
				q.Transparency = clamp01((k - 0.8) / 0.2)
			end)
		end
		-- (what it knocks up on its way)
		for j = 1, K.many(3, 0) do
			local puff = K.egg(V(20, 14, 20), F(foot), rgb(238, 214, 186), M.SmoothPlastic, 1) -- art: dust in the sun
			local t0 = late + 0.3 + j * 0.28
			K.over(t0, t0 + 1.5, function(k)
				local f = (0.1 + j * 0.24) ^ 2
				puff.CFrame = F(foot + out * (150 * f + 20) - UP * (180 * f - 14 * k) + side * (hash(i * 7 + j, 303) - 0.5) * 50)
				puff.Size = V(30, 20, 30) * (0.5 + 1.3 * k)
				puff.Transparency = 0.5 + 0.5 * k
			end)
		end
	end
	-- the last of them: they come down like leaves, and lie still
	local C = on(160, 330, -560)
	for i = 1, K.many(64, 18) do
		local a0, r = i * 2.399, 60 + 170 * hash(i, 311)
		local y0, w0 = 60 * hash(i, 312) - 20, 5 + 6 * hash(i, 313)
		local q = K.part(V(w0 * 0.55, 1, w0 * 1.3), F(C), if i % 4 == 0 then rgb(255, 224, 164) else rgb(176, 120, 84), M.SmoothPlastic, 0, "WedgePart") -- art: brown leaves with the sun on them
		K.every(function(t: number)
			local w = a0 + t * 0.5
			local down = max(0, t - 0.3 - 0.6 * hash(i, 314))
			local at = C + V(cos(w) * r + 9 * sin(t * 2.6 + i), y0 - 34 * down - 16 * down * down, sin(w) * r * 0.8)
			q.CFrame = F(at) * A(1.1 * sin(t * 3.4 + i), i + t * 2, 0.9 * cos(t * 2.9 + i))
		end)
	end

	-- ── the boats ──
	local H0, SPEED = on(84.6, -5, 944), 13
	local boat = CFrame.identity
	local hero = tern(K, S, T, F(H0))
	if hero then
		K.every(function(t: number)
			boat = F(H0 - V(0, 0, SPEED * max(0, t - 5.2))) * swell(t, 0, 1)
			hero:PivotTo(boat)
		end)
		wake(K, function()
			return boat
		end, WATER, 9.6, -38, 33, SPEED)
	end
	for i, q in { { 150, 1000, rgb(196, 92, 60), 1.15 }, { -6, 992, rgb(74, 138, 122), 1.2 } } do -- art: the other two boats' paint
		if K.low and i == 2 then
			break
		end
		local size = V(13.6, 17, 40) * q[4]
		local m = Instance.new("Model")
		m.Name = "Mate"
		local p = K.part(size, F(on(q[1], 0, q[2])), q[3], M.Metal)
		p:SetAttribute("WorldRole", "boat_cutter")
		p.Parent = m
		m.PrimaryPart = p
		m.Parent = S.folder
		local n = 0
		pcall(function()
			client("KitDresser").dress(m, "world", "scene")
			n = #m:GetChildren()
		end)
		if n < 2 and not d.bench then
			m:Destroy() -- (no mesh to be had: rather no boat than a block)
			continue
		end
		local at = CFrame.identity
		K.every(function(t: number)
			at = F(on(q[1], -0.5 + size.Y * 0.36, q[2] - SPEED * 0.8 * max(0, t - 5.2)))
			m:PivotTo(at * swell(t, i * 2.1, 1.4))
		end)
		wake(K, function()
			return at
		end, WATER, 6.4 * q[4], -19 * q[4], 18 * q[4], SPEED)
	end
	for i = 1, K.many(6, 2) do
		gull(K, function(t: number)
			local w = i * 1.3 + t * 0.4
			local at = on(66 + 30 * cos(w) + i * 6 - 20, 26 + i * 4 + 3 * sin(w * 2), 900 + 34 * sin(w) + i * 7)
			return at, V(-sin(w), 0.1 * cos(w * 2), cos(w) * 1.2)
		end, i * 0.37)
	end

	-- 1. from behind them, a long lens: what they are all looking at
	local TURN = 2.45
	P:shot(TURN, api.MOVES.dolly(on(55, 8.2, 889), on(57.4, 9.4, 884), on(118, 128, -300), on(116, 112, -300)), { ease = "inOut", fov = { 30, 27 }, collide = false })
	P:at(0.05, function()
		api.sound("aquatic.water", on(60, 0, 880), { volume = 0.5 })
	end)
	P:at(CRACK, function()
		api.sound("frost.cracks", nil, { volume = 0.8, pitch = 0.6 })
	end)
	P:at(CRACK + 0.5, function()
		api.sound("frost.shatter", nil, { volume = 0.9, pitch = 0.6 })
		api.sound("earth.rumble", nil, { volume = 0.7, pitch = 0.8 })
		api.call("CombatFx", "shake", 0.15)
		me:pose("proud", 5)
	end)
	P:at(CRACK + 1.1, function()
		if kid then
			kid:pose("wave", 9)
		end
	end)

	-- 2. the boats call. They turn round, and we go along them: who is here
	P:at(TURN - 0.02, function()
		api.sound("cine.gong", on(60, 10, 960), { volume = 0.8, pitch = 0.5 })
		for i, s in stands do
			local to = OUT
			if s.a == birk and ros then
				to = ros.ground.Position
			elseif s.a == ros and birk then
				to = birk.ground.Position
			elseif s.a == tilda and hollis then
				to = hollis.ground.Position + V(0, 0, 3)
			end
			s.a:place(CFrame.lookAt(s.at, V(to.X, s.at.Y, to.Z)))
			s.a:look(if s.a == ros or s.a == birk or s.a == tilda and hollis then nil else on(60 + (s.at.X - origin.X - 60) * 2, 9, 950))
			s.a:snap(s.pose)
			s.a:mood(s.mood)
			s.a:pose(s.pose, 5 + i % 3)
		end
	end)
	P:shot(3.05, function(k: number)
		local e = k * k * (3 - 2 * k)
		local eye = on(lerp(71.4, 50.4, e), 8.7 + 0.5 * sin(k * pi), ROW + 10.6 - 1.8 * e)
		return eye, on(lerp(67.4, 53.6, e), 9.1, ROW)
	end, { ease = "linear", fov = { 44, 40 }, roll = { 1.5, -1 }, collide = false })
	-- (a warm bounce off the planks into the faces)
	local bounce = K.light(on(68, 7, ROW + 7), rgb(255, 206, 150), 0.8, 20) -- art: the sun off wet wood
	K.every(function(t: number)
		if bounce then
			local k = clamp01((t - TURN) / 3.05)
			bounce.Parent.CFrame = F(on(lerp(68, 54, k), 7, ROW + 7))
		end
	end)

	-- 3. back and up over the water: all of them waving, the Tern coming alongside, the island in the first light
	P:shot(2.4, function(k: number)
		local a, b, c = on(57, 10.4, 868), on(50, 18, 896), on(33, 27, 958)
		local q = 1 - k
		return a * (q * q) + b * (2 * q * k) + c * (k * k), on(lerp(60, 77, k), lerp(8.6, 15, k), lerp(846, 804, k))
	end, { ease = "inOut", fov = { 46, 54 }, roll = { -1, 0.5 }, collide = false })
	P:at(5.52, function()
		for i, s in stands do
			if s.a ~= ros and s.a ~= birk then
				s.a:pose(if i % 4 == 0 then "proud" else "wave", 8)
			end
		end
		api.sound("flier.flap", on(60, 20, 930), { volume = 0.5 })
	end)
	P:at(5.75, function()
		api.card(P.words)
		api.sound("cine.shimmer", nil, { volume = 0.7 })
		if d.bell then
			api.sound("bell.ring", on(-124, 76, 368), { volume = 1, range = 1400 })
		end
	end)
	P.grade = function(t: number)
		local k = smooth(clamp01(t / 1.2))
		return { sat = 0.02 + 0.1 * k, con = 0.06, bri = 0.02 * k, tint = rgb(255, 244, 226) } -- art: the first sun
	end
	P.handBack = { face = on(60, 8, 850) }
	return true
end

local BLANKETS = { rgb(158, 66, 58), rgb(66, 98, 128), rgb(188, 142, 72), rgb(88, 112, 90), rgb(132, 92, 118) } -- art: relief blankets
-- cloth round somebody: over the shoulders, down the back and the sides, open in front, a pale stripe above
-- the hem. Fold beside fold, each of them soft, and no two alike
local function blanket(K: any, seed: number, s: number, down: number): { any }
	local color, parts = BLANKETS[seed % #BLANKETS + 1], {}
	local N, GAP = if K.low then 6 else 11, rad(34)
	local function soft(size: Vector3, at: CFrame, tint: Color3)
		table.insert(parts, { K.egg(size * s, F(), tint, M.Fabric), F(at.Position * s) * at.Rotation })
	end
	for i = 0, N - 1 do
		local k = (i + 0.5) / N
		local w = GAP + (2 * pi - 2 * GAP) * k
		local r = 0.16 * sin(i * 2.4 + seed)
		local top, foot = V(sin(w) * 1.7, 1.12, 0.12 - cos(w) * 0.74), V(sin(w) * (2.42 + r), down - 0.3 * hash(i, 420 + seed), 0.16 - cos(w) * (1.62 + r))
		local up = (top - foot).Unit
		local out = V(sin(w), 0, -cos(w))
		local side = up:Cross(out).Unit
		local at = CFrame.fromMatrix((top + foot) / 2, side, up, side:Cross(up))
		local long = (top - foot).Magnitude + 0.7
		local wide = (if N == 6 then 3 else 1.86) + 0.3 * hash(i, 422 + seed)
		local tint = color:Lerp(BLACK, 0.03 + 0.16 * hash(i + seed * 10, 421))
		soft(V(wide, long, 0.86), at, tint)
		if not K.low then
			soft(V(wide * 0.84, 0.34, 0.9), at * F(0, -long * 0.29, -0.03), rgb(226, 214, 190)) -- art: its pale stripe
		end
	end
	-- (over the shoulders and up round the neck)
	for q = -1, 1, 2 do
		soft(V(2.5, 1.05, 1.96), F(q * 1.12, 0.98, 0.16) * A(0, 0, -q * 0.22), color:Lerp(WHITE, 0.05))
	end
	soft(V(2.1, 0.72, 1.7), F(0, 1.24, 0.22) * A(-0.16, 0, 0), color:Lerp(WHITE, 0.1))
	return parts
end

-- a storm lamp that stands somewhere: iron, glass, a flame, and its light on whoever sits round it
local function stormLamp(K: any, at_: () -> CFrame)
	local IRON = rgb(74, 66, 62) -- art: the lamp's iron
	local rig = {}
	local function iron(size: Vector3, at: CFrame, round: boolean?)
		table.insert(rig, { if round then K.egg(size, F(), IRON, M.Metal) else K.part(size, F(), IRON, M.Metal), at })
	end
	iron(V(1.24, 0.42, 1.24), F(0, 0.2, 0), true)
	iron(V(1.2, 0.5, 1.2), F(0, 1.62, 0), true)
	iron(V(0.5, 0.34, 0.5), F(0, 1.9, 0), true)
	for q = 0, 3 do
		local w = q * pi / 2 + 0.6
		iron(V(0.07, 1.3, 0.07), F(cos(w) * 0.47, 0.92, sin(w) * 0.47))
	end
	for q = -1, 1, 2 do
		iron(V(0.07, 0.8, 0.07), F(q * 0.46, 2, 0) * A(0, 0, q * 0.42))
	end
	iron(V(0.62, 0.08, 0.08), F(0, 2.36, 0))
	local glass = K.egg(V(0.84, 1.24, 0.84), F(), rgb(255, 214, 150), M.Glass, 0.72) -- art: its glass
	local flame = lit(K, V(0.42, 0.86, 0.42), F(), rgb(255, 218, 146), 0) -- art: its flame
	local l = K.light(at_().Position, rgb(255, 188, 108), 2.6, 17) -- art: lamplight
	K.every(function(t: number)
		local at = at_()
		glass.CFrame, flame.CFrame = at * F(0, 0.94, 0), at * F(0, 0.88 + 0.02 * sin(t * 13), 0)
		for _, q in rig do
			q[1].CFrame = at * q[2]
		end
		if l then
			l.Parent.CFrame = at * F(0, 2.3, 0)
			l.Brightness = 2.5 + 0.22 * sin(t * 11) + 0.1 * sin(t * 27)
		end
	end)
end

Film.AWAY = 7.9
function Film.away(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GLASS)
	local Story = shared("Games", "BitLeveling", "IslandStory")
	local T = Story and Story.ARC[d.story or "saltwind"]
	local origin = v3(d.origin)
	if not (K and T and origin and island("saltwind", "Land")) then
		return false
	end
	local function on(x: number, y: number, z: number): Vector3
		return origin + V(x, y, z)
	end
	local WATER, DECK, SPEED = origin.Y - 0.5, T.ride.deck, 7
	-- (she sails out: her bow to the open sea)
	local KEEL = F(on(62, -5, 958)) * A(0, pi, 0)
	K.look(on(60, 5, 900), origin.Y + 5)
	-- (and the two buoys of the harbour's mouth: the lens goes past where they float)
	local buoys = {}
	for _, q in (island("saltwind", "Harbour") or S.folder):GetDescendants() do
		if q:IsA("BasePart") and string.sub(q.Name, 1, 4) == "Buoy" then
			table.insert(buoys, q)
		end
	end
	local others = hideReal(K, S, on(60, 5, 836), 90, { these(buoys) })
	local hero = tern(K, S, T, KEEL)
	if not hero then
		return false
	end
	local boat = KEEL
	K.every(function(t: number)
		boat = F(0, 0, SPEED * t) * KEEL * swell(t, 0, 0.8)
		hero:PivotTo(boat)
	end)
	local here: { [string]: boolean } = {}
	for _, id in d.who or {} do
		here[id] = true
	end

	-- ── the light: night, a little moon on the water ──
	local Moods = shared("Hunter", "WorldMoods")
	local night = Moods and Moods.outdoor("saltwind", 20.7, "clear", "away")
	if night then
		K.mood(night)
	end

	-- ── on her deck: whoever lived, close together round a lamp, a blanket round each ──
	local LAMP = V(0, DECK, -7.4)
	local riders = {}
	local function sits(a: any, x: number, z: number, yaw: number, mood: string, stand: boolean?, small: number?): any
		if not a then
			return nil
		end
		local s = small or 1
		local at = F(x, DECK + (if stand then 0 else -1.45 * s), z) * A(0, rad(yaw), 0)
		a:place(KEEL * at)
		local k = #riders
		a:snap(if stand then CLASP else { root = { 6 + 5 * hash(k, 422), 0, 5 * (hash(k, 423) - 0.5) }, neck = { 4 + 8 * hash(k, 424), 26 * (hash(k, 425) - 0.5), 0 }, ra = { 52, -36, 0 }, la = { 52, -36, 0 }, rl = { 84, 7 }, ll = { 78, 9 } })
		a:mood(mood)
		table.insert(riders, { a = a, at = at, parts = blanket(K, k, s, if stand then -2.4 else -1.3), seed = k })
		return a
	end
	-- (the first one here sits next to the lens. All of them turned to the lamp)
	local n = 0
	local PLACES = { { -2.5, -3.6 }, { 1.4, -2.6 }, { 5, -3.4 }, { -5.8, -0.6 }, { 6.9, -7.4 }, { -1, 1.4 }, { 3.6, 1.6 }, { 6.8, 1 } }
	local function next_(a: any, mood: string, small: number?)
		if a then
			n += 1
			local q = PLACES[n]
			if q then
				local to = V(LAMP.X - q[1], 0, LAMP.Z - q[2])
				sits(a, q[1], q[2], math.deg(math.atan2(-to.X, -to.Z)) * 0.7, mood, false, small)
			else
				a:hide()
			end
		end
	end
	for _, q in { { "min", "afraid" }, { "maud", "sad" }, { "hollis", "calm" }, { "birk", "sad" }, { "corin", "sad" } } do
		if here[q[1]] then
			next_(K.cast_(T, q[1], KEEL), q[2], T.cast[q[1]].small)
			if q[1] == "min" and not K.low then
				next_(stranger(K, S, "class1", KEEL, 0.74), "afraid", 0.74)
				next_(stranger(K, S, "class2", KEEL, 0.7), "gone", 0.7)
			end
		end
	end
	for i = 1, min(max(1, tonumber(d.more) or 0), K.many(5, 2)) do
		if n < 8 then
			next_(stranger(K, S, "more" .. i, KEEL), if i % 3 == 0 then "gone" else "sad")
		end
	end
	-- Tilda at the stern: she looks back for both of them
	local tilda = sits(K.cast_(T, "tilda", KEEL), -5, 32, 180, "sad", true)
	K.every(function(t: number)
		for _, r in riders do
			local cf = boat * r.at
			r.a:place(cf)
			local root = r.a.root and r.a.root.CFrame or cf
			local breath = F(0, 0.03 * sin(t * 2 + r.seed), 0) * A(0.012 * sin(t * 2 + r.seed), 0, 0)
			for _, q in r.parts do
				q[1].CFrame = root * breath * q[2]
			end
		end
	end)
	-- a storm lamp on the planks, in the middle of them
	stormLamp(K, function(): CFrame
		return boat * F(LAMP)
	end)
	-- the lamp on her deck, and one in the wheelhouse
	local function hung(at: CFrame, bright: number, range: number)
		local l = K.light((boat * at).Position, rgb(255, 198, 118), bright, range) -- art: a storm lamp
		K.every(function(t: number)
			if l then
				l.Parent.CFrame = boat * at * F(0.3 * sin(t * 1.3), 0, 0)
				l.Brightness = bright * (0.94 + 0.06 * sin(t * 13 + range))
			end
		end)
	end
	-- (somebody is at the wheel: the bridge's windows are lit)
	local bridge = K.part(V(10.8, 2.5, 10.8), F(), rgb(255, 202, 124), M.SmoothPlastic, 0.12) -- art: lamplight behind glass
	bridge.Material = M.Neon
	K.every(function()
		bridge.CFrame = boat * F(0, 23.6, 17.4)
	end)
	hung(F(0, 23.6, 11), 0.8, 14)
	hung(F(0.6, 18.4, 0.6), 0.9, 18)
	hung(F(-8.4, 15.6, 28.6), 1.5, 9)
	local lamp = lit(K, V(0.8, 1.05, 0.8), F(), rgb(255, 210, 132), 0.04) -- art: the lamp on the boom
	local hook = K.part(V(0.1, 3, 0.1), F(), rgb(60, 54, 50), M.Metal) -- art: its hook
	K.every(function(t: number)
		local at = boat * F(0.6 + 0.3 * sin(t * 1.3), 18.4, 0.6)
		lamp.CFrame, hook.CFrame = at, at * F(0, 2, 0)
	end)

	-- ── on the pier: the captain with her lamp; you beside her; whoever is with you ──
	local PIER = on(60, 5, 903)
	local ros = K.cast_(T, "ros", F(PIER))
	local me = K.double(S.char, F(PIER + V(4, 0, -2)))
	if not (ros and me and tilda) then
		return false
	end
	local seaward = V(PIER.X, PIER.Y, PIER.Z + 400)
	ros:place(CFrame.lookAt(PIER, seaward))
	ros:snap({ root = { -2, 6, 0 }, neck = { -4, -4, 0 }, ra = { 142, 8, 0 }, la = { 8, 7, 0 }, rl = { 3, 5 }, ll = { -4, 5 } })
	ros:mood("resolute")
	me:place(CFrame.lookAt(PIER + V(4.4, 0, -2.2), seaward))
	me:snap("proud")
	me:mood("resolute")
	for i, q in { { -4.6, -2.6 }, { 8, -4.6 }, { -8.2, -5 } } do
		if others[i] and i <= K.many(3, 1) then
			local a = K.double(others[i], F(PIER))
			if a then
				local at = PIER + V(q[1], 0, q[2])
				a:place(CFrame.lookAt(at, V(at.X, at.Y, at.Z + 400)))
				a:snap(if i == 2 then "ease" else "relax")
				a:mood("sad")
			end
		end
	end
	local held = lit(K, V(0.95, 1.25, 0.95), F(PIER), rgb(255, 214, 140), 0.02) -- art: the captain's lamp
	local cap = K.egg(V(0.7, 0.2, 0.7), F(PIER), rgb(60, 54, 50), M.Metal) -- art: its lid
	local glow = K.light(PIER + UP * 8, rgb(255, 200, 120), 2.2, 24) -- art: and its light
	K.every(function(t: number)
		local h = palm(ros) - UP * 0.95 + V(0.12 * sin(t * 2.2), 0, 0)
		held.CFrame, cap.CFrame = F(h), F(h + UP * 0.7)
		if glow then
			glow.Parent.CFrame = F(h)
			glow.Brightness = 2.1 + 0.25 * sin(t * 9)
		end
	end)

	-- ── over the crater: she spreads her wings on what is hers ──
	local HEART = F(on(160, 326, -548))
	local OPENAT = 3.3
	for s = -1, 1, 2 do
		local function pair(high: number, low_: number, late: number)
			return function(t: number): (number, number, number)
				local o = clamp01((t - OPENAT - late) / 1.6)
				local e = 1 - (1 - o) ^ 3 * cos(o * 5)
				return clamp01(e), lerp(high, low_, e) - 0.06 * sin(t * 2.1 + late * 9), 0.35 - 0.2 * e
			end
		end
		wing(K, HEART * F(s * 14, 10, 0), s, 330, 128, pair(1.4, 0.44, 0))
		if not K.low then
			wing(K, HEART * F(s * 16, -22, 8), s, 246, 98, pair(1.16, -0.1, 0.16))
		end
	end
	swarm(K, HEART.Position + UP * 50, K.many(84, 26), function(t: number)
		return 0.7 + 0.5 * smooth(clamp01((t - OPENAT) / 2))
	end, nil, 0.46)

	-- ── the water ──
	sea(K, F(on(60, 0, 1010)), WATER, 420, 420, 0)
	wake(K, function()
		return boat
	end, WATER, 9.6, 34, -36, -SPEED)
	-- (the moon's road, and her own lamps on the water)
	for i = 1, K.many(26, 10) do
		local q = K.egg(V(3 + 5 * hash(i, 401), 0.12, 0.7), F(on(0, 0, 0)), rgb(196, 214, 240), M.SmoothPlastic, 0.5) -- art: moonlight on the swell
		local x, z = -36 + 60 * hash(i, 402), 930 + 190 * hash(i, 403)
		K.every(function(t: number)
			q.CFrame = F(on(x + 2 * sin(t + i), -0.32, z))
			q.Transparency = 0.45 + 0.5 * math.abs(sin(t * 1.7 + i * 2.1))
		end)
	end

	-- 1. on her deck: their faces in the light of the lamp; and as we go back, what they have left lies behind them
	local function aboard(x: number, y: number, z: number): Vector3
		return (boat * F(x, y, z)).Position
	end
	P:shot(2.7, function(k: number)
		return aboard(lerp(0.9, -5.3, k), DECK + lerp(2.6, 4.9, k), lerp(-13, -20.5, k)), aboard(lerp(-1.4, -3, k), DECK + lerp(1.9, 4.7, k), lerp(-1, 8, k))
	end, { ease = "smooth", fov = { 40, 46 }, roll = { 2, -1.2 }, collide = false })
	P:at(0.04, function()
		api.sound("aquatic.water", on(60, 0, 950), { volume = 0.7 })
		api.sound("amb.wind", nil, { volume = 0.35, pitch = 0.8 })
	end)

	-- 2. from the stern, over Tilda's shoulder: the captain stays. And behind her, the mountain
	P:shot(2.75, function(k: number)
		return aboard(lerp(-7.9, -8.2, k), DECK + lerp(5.5, 5.9, k), lerp(24.4, 25.2, k)), on(lerp(63, 73, k), lerp(14, 40, smooth(k)), lerp(880, 500, k))
	end, { ease = "linear", fov = { 43, 39 }, roll = { -1.4, 0.8 }, collide = false })
	P:at(OPENAT - 0.05, function()
		api.sound("cine.whomp", nil, { volume = 0.8, pitch = 0.6 })
		api.sound("insect.buzz", nil, { volume = 0.5, pitch = 0.4 })
	end)
	P:at(OPENAT + 0.5, function()
		tilda:pose("flinch", 5)
		tilda:mood("afraid")
	end)

	-- 3. from the water: one small boat with its lamps lit, and all that dark behind it
	P:shot(2.45, api.MOVES.dolly(on(8, 3.4, 1066), on(-8, 9, 1092), on(74, 20, 940), on(106, 50, 800)), { ease = "inOut", fov = { 46, 54 }, roll = { 1, 0 }, collide = false })
	P:at(5.75, function()
		api.card(P.words)
		api.sound("cine.gong", nil, { volume = 0.8, pitch = 0.6 })
	end)
	if d.bell then
		P:at(6.5, function()
			api.sound("bell.ring", on(-124, 76, 368), { volume = 0.8, range = 1600 })
		end)
	end
	P.grade = function(_t: number)
		return { sat = -0.04, con = 0.08, tint = rgb(236, 242, 255) } -- art: a night with little in it
	end
	P.handBack = { face = PIER + V(0, 4, 0) }
	return true
end

-- (what the other island's films are made with too: client/JejuFilm)
Film.tools = {
	client = client, shared = shared, v3 = v3, clamp01 = clamp01, smooth = smooth, lerp = lerp, hash = hash, stage = stage, hideReal = hideReal, island = island,
	sea = sea, wake = wake, spray = spray, gull = gull, lit = lit, streaks = streaks, swell = swell, copyOf = copyOf, these = these, stranger = stranger, lampFor = lampFor, tern = tern, palm = palm, blanket = blanket, stormLamp = stormLamp,
}

return Film
