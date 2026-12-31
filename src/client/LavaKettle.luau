--[[
	THE FIGHT IN THE CRATER, WHAT IT ASKS (BitLeveling, client; server/HunterLive/IslandBellows decides). client/
	LavaWorld steps this. It reads the island's own words:

		Valves      "x y z done|x y z done|x y z done|radius"   three valves on the pillars: stand by each until its ring is full
		HighSlabs   "13,14,15"                                  the stones that rise when he breathes out: a blue ring on each
		Fist        "x y z"                                     his fist lies there, on a high stone: a ring round it, hit it
		Roar        a number that goes up                       he roars: the lake leaps up round him (LavaMoments.roar)
		Flinch      a number that goes up                       a part of his breath is over because you struck him so hard
		Together    "x y z radius at"                           a blow for all of you: into the blue ring until the server's clock says `at`

		Kettle.step(g, eye, t, dt), Kettle.clear(g)
		Kettle.valves(word) -> { { at, done } }, radius         (tests)
	g is LavaWorld's. The rings are client/FloorMarks (strokes of light), the valves meshes of Hunter/KettleSkin, steam a
	soft picture. Blue is a place to be in; red and orange are his.
]]
local Kettle = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos = math.sin, math.cos
local rgb = Color3.fromRGB
local BLUE, DONE, STEAM = rgb(96, 176, 255), rgb(150, 232, 190), rgb(228, 234, 236) -- art: a place to stand in, one that is seen to, steam

local FIRE, WHITE_HOT = rgb(255, 132, 48), rgb(255, 232, 176) -- art: the fire in him, and its heart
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
function Kettle.valves(word: any): ({ any }, number)
	local out, r = {}, 10
	for bit in string.gmatch(if type(word) == "string" then word else "", "[^|]+") do
		local x, y, z, k = string.match(bit, "^(%S+) (%S+) (%S+) (%S+)$")
		if x then
			table.insert(out, { at = V(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0), done = tonumber(k) or 0 })
		else
			r = tonumber(bit) or r
		end
	end
	return out, r
end
local function mark(g: any, at: Vector3, r: number, color: Color3): any
	local M = client("FloorMarks")
	return M and M.new("circle", { at = at + V(0, 0.14, 0), radius = r }, g.folder, { color = color, name = "KettleRing" }) or nil
end
local function off(set: any)
	for _, m in { set.ring, set.full } do
		m.destroy()
	end
	for _, p in set.own or {} do
		p:Destroy()
	end
end

local function valve(g: any, q: any, r: number): any
	local set: any = { at = q.at, r = r, k = 0, own = {}, turn = 0, done = false }
	set.ring = mark(g, q.at, r, BLUE)
	local S = g.lib("Hunter", "KettleSkin")
	if S then
		for i, name in { "valve", "wheel" } do
			local o = g.place("KettleValve", name, { b = S[name](), mat = "Metal", cf = F(0, -900, 0), scale = V(1, 1, 1) })
			if o then
				set[if i == 1 then "pipe" else "wheel"] = o
				table.insert(set.own, o.part)
			end
		end
	end
	local Film = client("JejuFilm")
	if Film then
		local before = #g.folder:GetChildren()
		local K = g.kit()
		set.steam = {}
		for i = 1, if g.low then 3 else 6 do
			set.steam[i] = Film.puff(K, STEAM, 1)
		end
		local all = g.folder:GetChildren()
		for i = before + 1, #all do
			table.insert(set.own, all[i])
		end
	end
	sound("fire.sizzle", q.at, { volume = 0.9, range = 260, pitch = 0.7 })
	return set
end

-- (a stroke of light that lies right before the lens is a wall of blue: a ring goes as the camera comes over its edge)
local function lens(eye: Vector3, at: Vector3, r: number): number
	local far = math.sqrt((eye.X - at.X) ^ 2 + (eye.Z - at.Z) ^ 2) - r
	return 1 - math.clamp((math.sqrt(far * far + (eye.Y - at.Y) ^ 2) - 5) / 7, 0, 1)
end
-- his films begin when their place has arrived on this device, and end when they are over or skipped: the server is told of
-- both, and he waits with his first blow (server/HunterLive/IslandBellows: watching)
local function films(g: any)
	local C = if g.root:GetAttribute("Bellows") then client("Cinematics") else nil
	local on = C ~= nil and C.active() == true
	if on ~= (g.inFilm or false) then
		g.inFilm = on
		if Kettle.say then
			pcall(Kettle.say, if on then "kettle:on" else "kettle:off")
		end
	end
end
function Kettle.step(g: any, eye: Vector3, t: number, dt: number)
	films(g)
	local word = g.root:GetAttribute("Valves")
	if word ~= g.valveWord then
		g.valveWord = word
		local list, r = Kettle.valves(word)
		g.valves = g.valves or {}
		for i, q in list do
			local set = g.valves[i]
			if not set then
				set = valve(g, q, r)
				g.valves[i] = set
			end
			set.want = q.done
		end
		if #list == 0 then
			for _, set in g.valves do
				off(set)
			end
			g.valves = nil
		end
	end
	for _, set in g.valves or {} do
		set.k += math.clamp((set.want or 0) - set.k, -1, dt * 2)
		if set.ring then
			set.ring.grow(set.k)
			set.ring.fade(lens(eye, set.at, set.r or 10))
			set.ring.beat(0.6 + 0.4 * sin(t * 5), 0)
		end
		if set.k >= 0.999 and not set.done then
			set.done = true
			sound("bell.hit", set.at, { volume = 0.9, range = 260, pitch = 0.6 })
			if set.ring then
				set.ring.destroy()
				set.ring = mark(g, set.at, 4, DONE)
				if set.ring then
					set.ring.grow(1)
				end
			end
		end
		-- (it turns while somebody is at it; the steam goes down as it shuts)
		set.turn += dt * (if set.done then 0 elseif (set.want or 0) > (set.was or 0) then 4 else 0.5)
		set.was = set.k
		if set.pipe then
			set.pipe.put(F(set.at), V(1, 1, 1))
		end
		if set.wheel then
			set.wheel.put(F(set.at + V(0, 6.6, 0)) * A(0, set.turn, 0.05), V(1, 1, 1))
		end
		for i, puff in set.steam or {} do
			local u = (t * 0.9 + i / #set.steam) % 1
			local big = (1 - set.k) * (if set.done then 0 else 1)
			puff(set.at + V(sin(i * 2 + t) * 1.4 * u, 5 + 17 * u, cos(i * 3 + t) * 1.4 * u), (3 + 9 * u) * (0.4 + 0.6 * big), 0.62 * big * sin(u * math.pi), i + t * 0.4)
		end
	end
	-- the stones that will stand out of the lake
	local high = g.root:GetAttribute("HighSlabs")
	if high ~= g.highWord then
		g.highWord = high
		local want = {}
		for id in string.gmatch(if type(high) == "string" then high else "", "%d+") do
			want[tonumber(id) :: number] = true
		end
		g.high = g.high or {}
		for k, ring in g.high do
			if not want[k] then
				ring.destroy()
				g.high[k] = nil
			end
		end
		for k in want do
			g.high[k] = g.high[k] or mark(g, g.origin, 11, BLUE)
		end
	end
	if g.high and next(g.high) then
		local part = g.root:GetAttribute("Breath")
		for k, ring in g.high do
			local q = g.rules.HEXES[k]
			local at = g.origin + V(q.x, client("LavaWorld").hexTop(k) + 0.16, q.z)
			ring.move(at)
			-- (quiet while there is time; it beats when there isn't)
			ring.beat(if part == "hold" then 0.6 + 0.4 * sin(t * 12) else 0.55, if part == "hold" then 0.35 else 0)
			ring.fade(math.max(lens(eye, at, 11), if part == "in" then 0.35 elseif part == "out" then 0.6 else 0))
		end
	end
	-- his fist on a stone: where to strike while the lake is up
	local fist = g.root:GetAttribute("Fist")
	if fist ~= g.fistWord then
		g.fistWord = fist
		if g.fist then
			g.fist.destroy()
			g.fist = nil
		end
		local x, y, z = string.match(if type(fist) == "string" then fist else "", "^(%S+) (%S+) (%S+)$")
		if x then
			g.fistAt = V(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
			g.fist = mark(g, g.fistAt, 13, BLUE)
			sound("boss.quake", V(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0), { volume = 1, range = 320, pitch = 0.8 })
		end
	end
	if g.fist then
		g.fist.beat(0.65 + 0.35 * sin(t * 7), 0)
		g.fist.fade(lens(eye, g.fistAt, 13))
	end
	-- the fire in him: it lights his ribs from behind, brighter the more air he has in him
	if not g.him or not g.him.root or not g.him.root.Parent then
		g.him = nil
		if t > (g.himAt or 0) then
			g.himAt = t + 1
			for m, r in (client("MonsterAnim") or { tracked = {} }).tracked or {} do
				if m:GetAttribute("Kind") == "kk_bellows" and r.root then
					g.him = r
				end
			end
		end
	end
	local him = g.him
	if him and not g.fire then
		local Film = client("JejuFilm")
		local before = #g.folder:GetChildren()
		g.fire = Film and { set = Film.puff(g.kit(), FIRE, 6, "glow"), core = Film.puff(g.kit(), WHITE_HOT, 7, "glow"), own = {} } or nil
		local all = g.folder:GetChildren()
		for i = before + 1, #all do
			table.insert(g.fire.own, all[i])
		end
	end
	if g.fire then
		local open = if him and not him.deathT then math.clamp(((him.ribsK or 0) - 0.12) / 0.88, 0, 1) else 0
		local full = if him then him.fullK or 0 else 0
		local at = if him then (him.root.CFrame * F(0, him.tall * 0.12, -him.tall * 0.24)).Position else V(0, -900, 0)
		local beat = 0.9 + 0.1 * sin(t * 13) + 0.08 * sin(t * 3.1)
		g.fire.set(at, 46 + 20 * full, 0.42 * open * beat * (0.55 + 0.45 * full), t * 0.1)
		g.fire.core(at, 17 + 9 * full, 0.6 * open * beat, -t * 0.2)
	end
	-- he roars, and the lake answers
	local roar = g.root:GetAttribute("Roar")
	if roar ~= g.roarN then
		if roar and g.roarN ~= nil or roar == 1 then
			client("LavaMoments").roar(g)
		end
		g.roarN = roar
	end
	-- (the biggest of his blows throw the lake up round the place they hit)
	local wave = g.root:GetAttribute("Wave")
	if wave ~= g.splashWord then
		g.splashWord = wave
		local x, z, _, s = string.match(if type(wave) == "string" then wave else "", "^(%S+) (%S+) (%S+) (%S+)$")
		if x and (tonumber(s) or 0) >= 4 then
			local M = client("LavaMoments")
			local c = g.origin + V(tonumber(x) or 0, 0, tonumber(z) or 0)
			for i = 1, if g.low then 3 else 6 do
				local a = i * 1.047 + 0.4
				local p = c + V(cos(a) * 40, 0, sin(a) * 40)
				M.fountain(g, V(p.X, g.origin.Y + client("LavaWorld").lakeY(), p.Z), 26, 6, 0.25)
			end
		end
	end
	local n = g.root:GetAttribute("Flinch")
	if n ~= g.flinchN then
		g.flinchN = n
		local o = g.root:GetAttribute("Origin")
		if n and typeof(o) == "Vector3" then
			sound("golem.crack", o + V(0, 284, -232), { volume = 1.4, range = 420, pitch = 0.6 })
		end
	end
	-- the ring for all of you
	local one = g.root:GetAttribute("Together")
	if one ~= g.togetherWord then
		g.togetherWord = one
		if g.together then
			g.together.land(true)
			local old = g.together
			task.delay(0.3, function()
				old.destroy()
			end)
			g.together = nil
		end
		local x, y, z, r, at = string.match(if type(one) == "string" then one else "", "^(%S+) (%S+) (%S+) (%S+) (%S+)$")
		if x then
			g.together = mark(g, V(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0), tonumber(r) or 13, BLUE)
			g.togetherAt, g.togetherLong = tonumber(at) or 0, math.max(0.5, (tonumber(at) or 0) - g.time())
		end
	end
	if g.together then
		local k = math.clamp(1 - (g.togetherAt - g.time()) / g.togetherLong, 0, 1)
		g.together.grow(k)
		g.together.beat(0.7 + 0.3 * sin(t * (5 + 7 * k)), k * 0.5)
	end
end
function Kettle.clear(g: any)
	for _, p in g.fire and g.fire.own or {} do
		p:Destroy()
	end
	g.fire, g.him, g.roarN, g.splashWord = nil, nil, nil, nil
	for _, set in g.valves or {} do
		off(set)
	end
	if g.together then
		g.together.destroy()
	end
	if g.fist then
		g.fist.destroy()
	end
	for _, ring in g.high or {} do
		ring.destroy()
	end
	g.fist, g.fistWord, g.flinchN, g.high, g.highWord = nil, nil, nil, nil, nil
	g.valves, g.together, g.valveWord, g.togetherWord = nil, nil, nil, nil
end

return Kettle
