--[[
	WHAT ELSE HAPPENS IN THERE (every walked raid Gate, E to S and past it: server/HunterLive/Dungeon).

	A Gate's goal (DungeonGoals) holds about half of its halls. The others were "fight what's in it";
	now each of them has a TURN: one thing going on that changes how THIS fight goes. Never twice in one
	Gate, and never one of the last few this Hunter had, so two runs of the same place don't play alike.

		Turns.DEFS[id]       name, line (said once when the hall wakes), ranks (from, to), least (halls'
		                     monsters it needs)
		Turns.choose(info)   info = { rank, seed, recent, n } -> n ids
		Turns.assign(inst, seed, recent, force?)   which halls: room.turn = { id }, inst.turns = { id, ... }
		Turns.mood(rank, seed, last)  how the boss is found this time (or nil): Turns.MOODS
		Turns.install(X) -> { wake(inst, room, now), step(inst, room, now, dt), cleared(inst, room), boss(inst, room, boss, free) }
		                       .line(room) -> a few words for the HUD's objective
	  X: DungeonGoals.install's, and hurt(m, amount, player), rock(inst, at, radius, after), send(inst, fx, data),
	     mend(inst, player, share of Health, mana)

	One of a Gate's turns is the place's OWN (id "own", server/HunterLive/DungeonOwn): what no other kind of
	place does. room.turn.own is its entry there; most Gates have it in one hall.

	THE RULES: nothing to hold, wait for or read twice: you walk into a thing and it happens. A turn never
	keeps a hall shut (every one of them is over when the last monster is), never punishes anybody for
	leaving it alone, stands only on open floor (DungeonBuilder.spawnsFor), builds nothing solid, and counts
	seconds, never frames. The boss's room may have one too (Turns.BOSS): kegs or a gong, for who uses them.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local TweenService = game:GetService("TweenService")
local Own = require(script.Parent.DungeonOwn)
local Lesson = require(script.Parent.DungeonLesson)
local Mine = require(script.Parent.DungeonMine)

local Turns = {}
Turns.Own = Own
Turns.Lesson = Lesson
Turns.Mine = Mine
Turns.DEFS = {
	kegs = { name = "Mana kegs", line = "Somebody left kegs of raw mana in here. Run into one and it rolls.", hint = "run into the kegs", ranks = { 1, 6 }, least = 3 },
	runaways = { name = "Runaways", line = "Little lights, dozens of them, all running the other way. Catch some!", hint = "catch the little lights", ranks = { 1, 3 }, least = 3 },
	statues = { name = "Not awake yet", line = "Half of them are still stone. Break them before they wake.", hint = "break the stone ones first", ranks = { 1, 6 }, least = 4 },
	gilded = { name = "The gilded one", line = "One of them is covered in gold, and it comes off in pieces.", hint = "the gilded one drops crystals", ranks = { 1, 6 }, least = 3 },
	momentum = { name = "Blood's up", line = "Drop three of them quickly, and the third one bursts.", hint = "three down quickly makes a burst", ranks = { 1, 6 }, least = 5 },
	gong = { name = "The old gong", line = "There's a gong in the middle. Run into it and they all forget what they were doing.", hint = "run into the gong", ranks = { 1, 6 }, least = 4 },
	duel = { name = "One steps forward", line = "The rest stand back. Beat their champion fast, and they lose their nerve.", hint = "beat their champion first", ranks = { 2, 6 }, least = 4 },
	bounty = { name = "A name on a list", line = "One of them has a price on its head. It won't stay long.", hint = "get to the marked one before it goes", ranks = { 1, 6 }, least = 4 },
	mimic = { name = "A chest", line = "", ranks = { 2, 6 }, least = 3 },
	rockfall = { name = "Loose roof", line = "The roof is coming down where you stand. It isn't choosy about who it lands on.", hint = "let the rocks land on them", ranks = { 2, 6 }, least = 4 },
	twins = { name = "Bound together", line = "Two of them share one life. Drop both close together, or the first gets up.", hint = "drop the bound ones together", ranks = { 3, 6 }, least = 4 },
	sweep = { name = "Behind the wall", line = "Something very big lives behind that wall, and it reaches in. It doesn't look first.", hint = "let the hand catch them", ranks = { 4, 6 }, least = 4 },
	beast = { name = "A chained beast", line = "They keep one of their own on a chain, and it hates them. Break the chain.", hint = "break the beast's chain", ranks = { 3, 6 }, least = 4 },
}
Turns.order = { "kegs", "runaways", "statues", "gilded", "momentum", "gong", "duel", "bounty", "mimic", "rockfall", "twins", "sweep", "beast" }
-- (the four halls made for a move that has just opened: DungeonLesson. No Gate draws one by chance)
for slot, d in Lesson.SLOTS do
	Turns.DEFS[Lesson.id(slot)] = { name = d.name, line = d.line, hint = d.hint, ranks = { 1, 6 }, least = 2 }
end
-- (and the hall of one's own class: DungeonMine)
for _, key in Mine.ORDER do
	local d = Mine.OF[key]
	Turns.DEFS[Mine.id(key)] = { name = d.name, line = d.line, hint = d.hint, ranks = { 1, 6 }, least = 2 }
end
Turns.BOSS = { "kegs", "gong" }
Turns.TUNE = {
	most = 4, -- (halls with one, in a Gate)
	least = { 1, 2, 2, 2, 3, 3 }, -- (by rank: a hall with an ambush or the like gives that up for one, sooner than have fewer)
	own = 0.7, -- (how often a Gate with a single hall to give has the place's own in it; with two or more, always)
	bossOwn = 0.4, -- (of the bosses' rooms that have something in them: the place's own, where it has one for that)
	bossOdds = 0.35, -- (a boss's room with something to use in it)
	-- (farBoss: how far one rolls in a boss's hall, which is a big one: a keg kicked at it gets there)
	keg = { reach = 15, share = 0.42, big = 0.14, boss = 0.035, speed = 62, far = 46, farBoss = 95, n = 5 },
	bossMost = 0.15, bossLeft = 0.01, -- (of a boss, all that a hall's things ever take off it; and they never take the last of it)
	runaways = { n = 9, stay = 16, speed = 13, near = 5, pay = 3 },
	statue = { wake = 13, brittle = 2.5 },
	gilded = { hp = 1.6, pieces = 4 },
	momentum = { within = 6, need = 3, reach = 20, share = 0.3, big = 0.1 },
	gong = { stop = 3.4, rest = 9, rings = 3, boss = 1.4 },
	duel = { clock = 32, hp = 3.2, dmg = 1.15, left = 0.35, graze = 0.2 },
	bounty = { clock = 38, hp = 2.2, pay = 4 },
	mimic = { near = 9, hp = 3.6, dmg = 1.2 },
	rock = { every = 2.6, warn = 1.35, radius = 8, share = 0.3, big = 0.1, dmg = 0.8 },
	sweep = { every = 7, warn = 1.7, width = 17, share = 0.38, big = 0.12, dmg = 1.3, across = 0.45 },
	twins = { hp = 2, clock = 8, back = 0.45, pay = 3 },
	beast = { stay = 22, bite = 0.16, big = 0.05, every = 0.9, near = 6 },
}

-- HOW THE BOSS IS FOUND this time (nothing special in two runs of five): each gives and takes, so none is
-- simply harder. hp: its Health when you meet it; dmg: its blows; sleeps: seconds it takes your blows for
-- nothing; guards: that many of its pack are elites
Turns.MOODS = {
	{ id = "hurt", line = "It's bleeding already. Somebody got this far before you, and it's furious.", hp = 0.82, dmg = 1.12, from = 1 },
	{ id = "asleep", line = "It's asleep. Go on.", hp = 1, dmg = 1, sleeps = 4.5, from = 1 },
	{ id = "guards", line = "It keeps better company than most. The two beside it are no ordinary ones.", hp = 0.88, dmg = 0.95, guards = 2, from = 2 },
}
function Turns.mood(rank: number, seed: number, last: string?): any?
	local rng = Random.new((math.floor(tonumber(seed) or 1) * 4177 + 11) % 2147483647)
	if rng:NextNumber() < 0.4 then
		return nil
	end
	local can = {}
	for _, m in Turns.MOODS do
		if rank >= m.from and m.id ~= last then
			table.insert(can, m)
		end
	end
	return can[rng:NextInteger(1, math.max(1, #can))]
end
function Turns.fits(rank: number): { string }
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local out = {}
	for _, id in Turns.order do
		local d = Turns.DEFS[id]
		if r >= d.ranks[1] and r <= d.ranks[2] then
			table.insert(out, id)
		end
	end
	return out
end
function Turns.choose(info: any): { string }
	local list = Turns.fits(info.rank)
	local rng = Random.new((math.floor(tonumber(info.seed) or 1) * 6151 + 32416190071 % 2147483647) % 2147483647)
	local recent = info.recent or {}
	local new, old = {}, {}
	for _, id in list do
		table.insert(if table.find(recent, id) then old else new, id)
	end
	local out = {}
	while #out < (info.n or 1) and #new + #old > 0 do
		-- (one of the last few only when there is nothing else)
		table.insert(out, if #new > 0 then table.remove(new, rng:NextInteger(1, #new)) else table.remove(old, 1))
	end
	return out
end
-- the halls that have nothing else going on in them
local OK_EVENT = { hazard = true }
-- (and those that give theirs up for one, in this order, when a Gate has fewer free halls than Turns.TUNE.least)
local GIVES = { ambush = 1, surge = 1, collapse = 2, corridor = 3 }
function Turns.assign(inst: any, seed: number, recent: { string }?, force: string?): { string }
	local can, gives, boss, made = {}, {}, nil, false
	for _, room in inst.rooms do
		if room.kind == "boss" then
			boss = room
		elseif room.turn then
			made = true -- (it has one already: a hall made for a new move, DungeonLesson)
		elseif room.kind == "halls" and not room.task and not room.mid and not room.alt and not room.champion and not (room.layout or {}).grove
			and #((room.layout or {}).spawns or {}) >= 4 then
			if room.event == nil or OK_EVENT[room.event] then
				table.insert(can, room)
			elseif GIVES[room.event] then
				table.insert(gives, room)
			end
		end
	end
	local rng = Random.new((math.floor(tonumber(seed) or 1) * 3571 + 7) % 2147483647)
	table.sort(gives, function(a: any, b: any): boolean
		local ga, gb = GIVES[a.event], GIVES[b.event]
		return if ga ~= gb then ga < gb else a.index < b.index
	end)
	while #can < (Turns.TUNE.least[math.clamp(inst.rank or 1, 1, 6)] or 1) and #gives > 0 do
		local room = table.remove(gives, 1)
		room.event = nil
		table.insert(can, room)
	end
	-- (none at all: the goal lets its last hall go, if it has another)
	local goal = inst.goal
	if #can == 0 and not made and goal and (goal.of or 0) > 1 then
		for _, room in inst.rooms do
			if room.task and room.task.k == goal.of and #((room.layout or {}).spawns or {}) >= 4 then
				room.task = nil
				goal.of -= 1
				for _, other in inst.rooms do
					if other.task then
						other.task.of = goal.of
					end
				end
				table.insert(can, room)
				break
			end
		end
	end
	table.sort(can, function(a: any, b: any): boolean
		return a.index < b.index
	end)
	local n = math.min(#can, Turns.TUNE.most)
	-- (the place's own takes one of them: forced, "own" or "own:rails" is any place's that works that way)
	local how = force and string.match(force, "^own:?(%w*)$")
	local own = n > 0 and (n > 1 or rng:NextNumber() < Turns.TUNE.own) or how ~= nil
	local ids = Turns.choose({ rank = inst.rank, seed = seed, recent = recent, n = n })
	local at = if own and #ids > 0 then rng:NextInteger(1, #ids) else 0
	-- (the big ones want room: a clock with a wall through it is no clock. The hall with the widest open floor has it)
	if at > 0 and Own.WIDE[(Own.of(inst, can[1]) or {}).how or ""] then
		local most = -1
		for k = 1, #ids do
			local room = can[math.floor((k - 0.5) * #can / #ids) + 1]
			local r = Own.open(room.layout)
			if r > most + 4 then
				at, most = k, r
			end
		end
	end
	inst.turns = inst.turns or {}
	local others = {}
	for k, id in ids do
		-- (spread out, when there are more halls than turns)
		local room = can[math.floor((k - 0.5) * #can / #ids) + 1]
		local entry = if how or (k == at and not force) then Own.of(inst, room) else nil
		if how and how ~= "" then
			for _, e in Own.OF do
				entry = if e.how == how and (entry == nil or entry.how ~= how) then e else entry
			end
		end
		room.turn = if entry then { id = "own", own = entry } else { id = if how then id else force or id }
		table.insert(inst.turns, room.turn.id)
		if not entry then
			table.insert(others, room.turn.id)
		end
	end
	if boss and #(boss.layout.spawns or {}) >= 4 and rng:NextNumber() < Turns.TUNE.bossOdds then
		local entry = Own.of(inst, boss)
		if entry and Own.BOSS[entry.how] and rng:NextNumber() < Turns.TUNE.bossOwn then
			boss.turn = { id = "own", own = entry, boss = true }
		else
			boss.turn = { id = Turns.BOSS[rng:NextInteger(1, #Turns.BOSS)], boss = true }
		end
	end
	return others -- (those to remember: the place's own is always its own)
end

-- what a hall's turn is called, says and needs
function Turns.def(turn: any): any
	return if turn.own then { name = turn.own.name, line = turn.own.line, hint = turn.own.hint, least = 3 } else Turns.DEFS[turn.id]
end

function Turns.install(X: any): any
	local H: any = {}
	local T = Turns.TUNE
	local G: any = {}

	-- ── what they share ──
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function people(inst: any): { any }
		local out = {}
		for _, player in X.standing(inst) do
			local p = X.at(player)
			if p then
				table.insert(out, { player = player, at = p })
			end
		end
		return out
	end
	local function nearest(list: { any }, p: Vector3): (any, number)
		local best, bd = nil, math.huge
		for _, w in list do
			local d = flat(w.at, p)
			if d < bd then
				best, bd = w, d
			end
		end
		return best, bd
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 and m.model.PrimaryPart then
				table.insert(out, m)
			end
		end
		return out
	end
	-- the plain ones: not an elite, a boss or somebody else's
	local function plain(room: any): { any }
		local out = {}
		for _, m in alive(room) do
			if not m.elite and not m.boss and not m.mid and not m.turned then
				table.insert(out, m)
			end
		end
		return out
	end
	local function posOf(m: any): Vector3
		return m.model.PrimaryPart.Position
	end
	local function v3t(p: Vector3): { number }
		return { p.X, p.Y, p.Z }
	end
	local function part(inst: any, turn: any, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?, clear: number?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		if shape then
			p.Shape = shape
		end
		p.Transparency = clear or 0
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p:SetAttribute("Turn", turn.id)
		p.Parent = inst.layout.model
		turn.things = turn.things or {}
		table.insert(turn.things, p)
		return p
	end
	local function lamp(p: BasePart, color: Color3, range: number, bright: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l:SetAttribute("DungeonLamp", true)
		l:SetAttribute("KeepLamp", true)
		l.Parent = p
	end
	local function label(p: BasePart, words: string, color: Color3, up: number): any
		local g = Instance.new("BillboardGui")
		g.Name = "TurnLabel"
		g.Size = UDim2.fromOffset(170, 26)
		g.StudsOffsetWorldSpace = V3(0, up, 0)
		g.MaxDistance = 170
		g.LightInfluence = 0
		g.AlwaysOnTop = true
		local t = Instance.new("TextLabel")
		t.Name = "Words"
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.Text = words
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.45
		t.Parent = g
		g.Parent = p
		return t
	end
	local function named(m: any, words: string, color: Color3, glow: boolean?, small: boolean?): any
		m.model:SetAttribute("EliteName", words)
		if glow then
			local hl = Instance.new("Highlight")
			hl.Name = "TurnGlow"
			hl.FillColor, hl.FillTransparency = color, 0.8
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.OutlineColor = color
			hl.Parent = m.model
		end
		if not small then
			return label(m.model.PrimaryPart, words, color, 5 + (m.def.size or 1) * 2)
		end
		-- (one that fights for you: a small word right over its back. In big letters seven studs up it hung in the
		-- middle of the picture, over your own Hunter and every number)
		local tall = 3
		pcall(function()
			tall = m.model:GetExtentsSize().Y
		end)
		local t = label(m.model.PrimaryPart, words, color, math.clamp(tall / 2, 1, 6) + 1)
		t.Parent.Size, t.Parent.MaxDistance = UDim2.fromOffset(120, 16), 70
		return t
	end
	local function unname(m: any)
		local root = m.model and m.model.PrimaryPart
		for _, c in { root and root:FindFirstChild("TurnLabel"), m.model and m.model:FindFirstChild("TurnGlow") } do
			c:Destroy()
		end
	end
	-- (the Gate steps four times a second: what moves is carried smoothly from one step to the next)
	local function tween(p: BasePart, props: any, dt: number)
		TweenService:Create(p, TweenInfo.new(math.clamp(dt, 0.1, 10), Enum.EasingStyle.Linear), props):Play()
	end
	local function glide(p: BasePart, cf: CFrame, dt: number)
		tween(p, { CFrame = cf }, math.clamp(dt * 1.1, 0.1, 10))
	end
	-- (what it looks and sounds like: client/HunterLive COMBAT_FX.turn)
	local function boom(at: Vector3, radius: number, color: Color3, inst: any, what: string?)
		X.send(inst, "turn", { what = what or "burst", at = v3t(at), radius = radius, color = { math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255) } })
	end
	-- everything within reach: a share of its Health (a champion's less, a boss's a sliver), as
	-- blows of whoever did it, so the kill is theirs
	local function hush(m: any, untilT: number)
		m.busyUntil = math.max(m.busyUntil or 0, untilT)
		m.cool = math.max(m.cool or 0, untilT + 0.2)
		-- (and stands where it is: it doesn't finish the walk it was on)
		if m.model.PrimaryPart and not m.boss then
			m.lureAt, m.lureUntil = m.model.PrimaryPart.Position, math.max(m.lureUntil or 0, untilT)
		end
	end
	-- a boss: a clear bite, whatever the rank of whoever did it (as a blow of theirs it was cut to nearly
	-- nothing by the ceiling one blow has: Scaling.landed), and it reels for a moment
	local function bite(inst: any, m: any, share: number, by: any?)
		local max = m.hum.MaxHealth
		local n = math.min(max * share, max * T.bossMost - (m.turnBit or 0), m.hum.Health - max * T.bossLeft)
		if n <= 0 then
			return
		end
		m.turnBit = (m.turnBit or 0) + n
		X.hurt(m, n, by, true)
		hush(m, os.clock() + 0.7)
		if inst then
			boom(posOf(m) + V3(0, 3, 0), 10 + (m.def.size or 1) * 3, rgb(255, 206, 96), inst, "pop")
		end
	end
	local function blast(room: any, at: Vector3, reach: number, share: number, big: number, boss: number?, by: any?, inst: any?): number
		local n = 0
		for _, m in alive(room) do
			if flat(posOf(m), at) <= reach + ((m.def.size or 1) - 1) * 2 then
				local k = if m.boss or m.mid then boss or 0 elseif m.elite or m.turned then big else share
				if k > 0 then
					n += 1
					if m.boss or m.mid then
						bite(inst, m, k, by)
					else
						X.hurt(m, m.hum.MaxHealth * k, by)
					end
				end
			end
		end
		return n
	end
	-- n open spots well apart, not on top of anybody who has just come in
	local function spots(room: any, n: number, gap: number): { Vector3 }
		local L = room.layout
		local near, floorY = L.near or L.center, L.floorY or L.center.Y
		local out: { Vector3 } = {}
		for _ = 1, n do
			local best, value = nil, -math.huge
			for _, s in L.spawns or {} do
				local v = math.min(50, flat(s, near)) * 0.4 - math.max(0, 16 - flat(s, near)) * 4
				for _, o in out do
					v = math.min(v, flat(s, o))
				end
				if v > value then
					best, value = s, v
				end
			end
			if not best or (#out > 0 and value < gap) then
				break
			end
			table.insert(out, V3(best.X, floorY, best.Z))
		end
		return out
	end
	local function middle(room: any): Vector3
		local L = room.layout
		local best, bd = L.center, math.huge
		for _, s in L.spawns or {} do
			local d = flat(s, L.center)
			if d < bd then
				best, bd = s, d
			end
		end
		return V3(best.X, L.floorY or best.Y, best.Z)
	end
	-- (inside the hall's own floor: things that roll and run stay on it)
	local function inside(room: any, p: Vector3): boolean
		local L = room.layout
		local s = L.size
		return math.abs(p.X - L.center.X) < s.X / 2 - 4 and math.abs(p.Z - L.center.Z) < s.Y / 2 - 4
	end
	local function richest(list: { any }): any
		local best, hp = nil, -1
		for _, m in list do
			if m.hum.MaxHealth > hp then
				best, hp = m, m.hum.MaxHealth
			end
		end
		return best
	end
	local function toughen(m: any, hp: number, dmg: number?)
		m.hum.MaxHealth *= hp
		m.hum.Health = m.hum.MaxHealth
		m.lastHp = m.hum.Health
		m.def = table.clone(m.def)
		m.def.dmg *= dmg or 1
	end

	-- ── one of theirs that fights for you (not one of the hall's: nobody has to beat it, it takes nothing) ──
	local function ally(inst: any, turn: any, at: Vector3, kind: string, words: string, color: Color3, scale: number): any?
		local ok, m = pcall(X.Npcs.spawnMonster, inst.rank, at + V3(0, 3, 0), inst.incident, kind, true)
		if not ok or not m or not m.model.PrimaryPart then
			return nil
		end
		m.inertUntil = math.huge
		m.leaveBe = true
		m.model:SetAttribute("Tame", true) -- (nobody's target: client/HunterLive pickTarget)
		m.dungeon = inst.id
		if scale ~= 1 then
			pcall(function()
				m.model:ScaleTo(scale)
			end)
		end
		return { m = m, at = at, words = named(m, words, color, true, true), bite = T.beast.bite, big = T.beast.big, next = 0 }
	end
	-- it goes for the nearest of them until its time (a.till) is up: false when it's gone
	local function fightsFor(inst: any, room: any, a: any, now: number): boolean
		local m = a.m
		local root = m.model and m.model.Parent and m.model.PrimaryPart
		if not root then
			return false
		end
		local prey, pd = nil, math.huge
		for _, o in alive(room) do
			local d = flat(posOf(o), root.Position)
			if d < pd and not o.boss then
				prey, pd = o, d
			end
		end
		if now >= a.till or not prey then
			X.fx("kill", { at = v3t(root.Position), rank = m.rank, kind = m.kind })
			pcall(X.Npcs.removeMonster, m)
			return false
		end
		m.lureAt, m.lureUntil = X.steer(m, root.Position, posOf(prey)), now + 0.7
		m.hum.WalkSpeed = 30
		pcall(function()
			m.hum:MoveTo(m.lureAt)
		end)
		if pd < T.beast.near + (m.def.size or 1) * 2 and now >= a.next then
			a.next = now + T.beast.every
			X.fx("hit", { from = v3t(root.Position), to = v3t(posOf(prey)), rank = m.rank, kind = m.kind })
			X.hurt(prey, prey.hum.MaxHealth * (if prey.elite or prey.mid or prey.turned then a.big else a.bite), a.by)
			hush(prey, now + 0.5)
		end
		return true
	end

	-- ── KEGS: run into one and it rolls the way you ran, and bursts on the first thing it meets ──
	G.kegs = {
		wake = function(inst: any, room: any, turn: any)
			turn.kegs = {}
			for k, at in spots(room, if turn.boss then 4 else T.keg.n, 9) do
				local body = part(inst, turn, "ManaKeg", V3(4.2, 3.4, 3.4), CFrame.new(at + V3(0, 2.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(96, 70, 52), M.WoodPlanks, CYL)
				local band = part(inst, turn, "ManaKeg", V3(1, 3.7, 3.7), body.CFrame, rgb(90, 220, 255), M.Neon, CYL)
				lamp(band, rgb(90, 220, 255), 14, 1.2)
				turn.kegs[k] = { at = at, body = body, band = band }
			end
		end,
		step = function(inst: any, room: any, turn: any, _now: number, dt: number)
			local here = people(inst)
			local function burst(keg: any)
				keg.gone = true
				boom(keg.at + V3(0, 2, 0), T.keg.reach, rgb(90, 220, 255), inst)
				keg.body:Destroy()
				keg.band:Destroy()
				blast(room, keg.at, T.keg.reach, T.keg.share, T.keg.big, T.keg.boss, keg.by, inst)
				-- (one sets off another)
				for _, o in turn.kegs do
					if not o.gone and flat(o.at, keg.at) < T.keg.reach * 0.7 then
						o.gone, o.by = true, keg.by
						task.delay(0.18, function()
							o.gone = false
							if o.body.Parent then
								burst(o)
							end
						end)
					end
				end
			end
			local far = if turn.boss then T.keg.farBoss else T.keg.far
			for _, keg in turn.kegs do
				if keg.gone then
					continue
				end
				if not keg.dir then
					local w, d = nearest(here, keg.at)
					if w and d < 4.6 then
						local way = V3(keg.at.X - w.at.X, 0, keg.at.Z - w.at.Z)
						keg.dir = if way.Magnitude > 0.2 then way.Unit else V3(0, 0, -1)
						keg.by, keg.went = w.player, 0
						-- (a fair kick: it leans to whatever stands in front of it)
						local best, bd = nil, 0.55
						for _, m in alive(room) do
							local to = V3(posOf(m).X - keg.at.X, 0, posOf(m).Z - keg.at.Z)
							if to.Magnitude > 1 and to.Magnitude < far and to.Unit:Dot(keg.dir) > bd then
								best, bd = to.Unit, to.Unit:Dot(keg.dir)
							end
						end
						keg.dir = best or keg.dir
						boom(keg.at + V3(0, 2, 0), 4, rgb(90, 220, 255), inst, "kick")
					end
				end
				if keg.dir then
					-- (in short steps, so it can't pass through anybody between two of ours)
					local go = T.keg.speed * math.min(dt, 0.3)
					while go > 0 and not keg.gone do
						local s = math.min(go, 3)
						go -= s
						keg.went += s
						keg.at += keg.dir * s
						local met = keg.went > far or not inside(room, keg.at)
						for _, m in alive(room) do
							met = met or flat(posOf(m), keg.at) < 4 + (m.def.size or 1)
						end
						if met then
							burst(keg)
						end
					end
					if not keg.gone then
						local cf = CFrame.lookAt(keg.at + V3(0, 1.8, 0), keg.at + V3(0, 1.8, 0) + keg.dir) * CFrame.Angles(-keg.went / 1.7, 0, 0)
						glide(keg.body, cf, dt)
						glide(keg.band, cf, dt)
					end
				end
			end
		end,
	}

	-- ── RUNAWAYS: little lights that bolt when the hall wakes; each one you run down is a crystal's dust ──
	G.runaways = {
		wake = function(inst: any, room: any, turn: any, now: number)
			turn.list, turn.till, turn.got = {}, now + T.runaways.stay, 0
			for k, at in spots(room, T.runaways.n, 5) do
				local body = part(inst, turn, "Runaway", V3(2, 2, 2), CFrame.new(at + V3(0, 1.4, 0)), rgb(255, 232, 140), M.Neon, BALL)
				if k % 3 == 1 then
					lamp(body, rgb(255, 224, 130), 12, 1)
				end
				turn.list[k] = { at = at, body = body, k = k }
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number, dt: number)
			local here = people(inst)
			for _, r in turn.list do
				if r.gone then
					continue
				end
				local w, d = nearest(here, r.at)
				if w and d < T.runaways.near then
					r.gone = true
					turn.got += 1
					r.body:Destroy()
					boom(r.at + V3(0, 1, 0), 3, rgb(255, 232, 140), inst, "catch")
					-- (three of them, a crystal)
					if turn.got % T.runaways.pay == 0 then
						X.crystals(inst, r.at, 1, room.layout.floorY)
					end
				elseif now >= turn.till then
					r.gone = true
					r.body:Destroy()
				else
					local away = if w and d < 34 then V3(r.at.X - w.at.X, 0, r.at.Z - w.at.Z) else V3(math.cos(now * 0.7 + r.k * 2), 0, math.sin(now * 0.7 + r.k * 2))
					away = if away.Magnitude > 0.1 then away.Unit else V3(1, 0, 0)
					local side = V3(-away.Z, 0, away.X) * math.sin(now * 3 + r.k * 1.7) * 0.8
					local to = r.at + (away + side).Unit * T.runaways.speed * math.min(dt, 0.3)
					if not inside(room, to) then
						to = r.at + V3(room.layout.center.X - r.at.X, 0, room.layout.center.Z - r.at.Z).Unit * T.runaways.speed * math.min(dt, 0.3)
					end
					r.at = to
					glide(r.body, CFrame.new(to + V3(0, 1.4 + math.abs(math.sin(now * 9 + r.k)) * 1.2, 0)), dt)
				end
			end
		end,
	}

	-- ── STATUES: every other one is stone until it wakes, and stone breaks easily ──
	-- (it has all its Health and every blow counts for more while it's stone. It used to stand there with
	-- less and get the rest back as it woke, and foes that "keep healing" was the owner's complaint)
	G.statues = {
		wake = function(inst: any, room: any, turn: any, now: number)
			turn.list = {}
			for k, m in plain(room) do
				if k % 2 == 0 then
					m.exposeMult, m.exposedUntil = T.statue.brittle, now + T.statue.wake + #turn.list * 0.4
					hush(m, now + T.statue.wake)
					m.lureAt, m.lureUntil = posOf(m), now + T.statue.wake
					local hl = Instance.new("Highlight")
					hl.Name = "TurnGlow"
					hl.FillColor, hl.FillTransparency, hl.OutlineColor = rgb(150, 150, 158), 0.5, rgb(190, 190, 200)
					hl.DepthMode = Enum.HighlightDepthMode.Occluded
					hl.Parent = m.model
					table.insert(turn.list, { m = m, at = now + T.statue.wake + #turn.list * 0.4 })
				end
			end
		end,
		step = function(inst: any, _room: any, turn: any, now: number)
			for _, s in turn.list do
				if s.done then
					continue
				end
				if X.hp(s.m) <= 0 then
					s.done = true
					turn.smashed = (turn.smashed or 0) + 1
				elseif now >= s.at then
					s.done = true
					s.m.lureUntil = 0
					unname(s.m)
					-- (awake: it is as hurt as you left it, and no longer brittle)
					s.m.exposedUntil = 0
					boom(posOf(s.m), 5, rgb(190, 190, 200), inst, "crack")
				else
					hush(s.m, s.at)
					s.m.lureAt, s.m.lureUntil = posOf(s.m), now + 0.6
				end
			end
		end,
	}

	-- ── THE GILDED ONE: a piece of gold falls off it at every fifth of its Health ──
	G.gilded = {
		wake = function(_inst: any, room: any, turn: any)
			local m = richest(plain(room))
			if not m then
				return
			end
			m.turned = "gilded"
			toughen(m, T.gilded.hp)
			named(m, "The gilded one", rgb(255, 210, 90), true)
			turn.m, turn.left, turn.at = m, T.gilded.pieces, posOf(m)
		end,
		step = function(inst: any, room: any, turn: any)
			local m = turn.m
			if not m or turn.left <= 0 then
				return
			end
			local root = m.model and m.model.PrimaryPart
			turn.at = if root then root.Position else turn.at
			local share = X.hp(m) / math.max(1, m.hum.MaxHealth)
			while turn.left > 0 and share <= turn.left / (T.gilded.pieces + 1) + 1e-6 do
				turn.left -= 1
				X.crystals(inst, turn.at, 1, room.layout.floorY)
			end
			if share <= 0 then
				X.crystals(inst, turn.at, 1, room.layout.floorY)
				turn.left = 0
			end
		end,
	}

	-- ── BLOOD'S UP: three down in quick succession, and the third takes the ones round it along ──
	G.momentum = {
		wake = function(_inst: any, _room: any, turn: any)
			turn.seen, turn.falls = {}, {}
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			for _, m in room.monsters do
				if X.hp(m) > 0 then
					if m.model.PrimaryPart then
						turn.seen[m] = posOf(m)
					end
				elseif turn.seen[m] then
					local at = turn.seen[m]
					turn.seen[m] = nil
					table.insert(turn.falls, now)
					while turn.falls[1] and now - turn.falls[1] > T.momentum.within do
						table.remove(turn.falls, 1)
					end
					if #turn.falls >= T.momentum.need then
						table.clear(turn.falls)
						turn.bursts = (turn.bursts or 0) + 1
						local w = nearest(people(inst), at)
						boom(at + V3(0, 1, 0), T.momentum.reach, rgb(255, 96, 70), inst)
						blast(room, at, T.momentum.reach, T.momentum.share, T.momentum.big, nil, w and w.player)
						for _, o in alive(room) do
							if flat(posOf(o), at) < T.momentum.reach then
								hush(o, now + 0.9)
							end
						end
					end
				end
			end
		end,
	}

	-- ── THE GONG: run into it and everything in the hall stands there for a moment ──
	G.gong = {
		wake = function(inst: any, room: any, turn: any)
			local at = if turn.boss then (spots(room, 1, 10)[1] or middle(room)) else middle(room)
			local iron, brass = rgb(70, 62, 66), rgb(236, 176, 84)
			for _, x in { -4.4, 4.4 } do
				part(inst, turn, "Gong", V3(0.9, 11, 0.9), CFrame.new(at + V3(x, 5.5, 0)), iron, M.Metal)
			end
			part(inst, turn, "Gong", V3(11, 0.9, 1.1), CFrame.new(at + V3(0, 11, 0)), iron, M.Metal)
			turn.disc = part(inst, turn, "Gong", V3(0.7, 7, 7), CFrame.new(at + V3(0, 5.6, 0)) * CFrame.Angles(0, math.pi / 2, 0), brass, M.Metal, CYL)
			lamp(turn.disc, rgb(255, 196, 110), 22, 1.4)
			turn.words = label(turn.disc, "Ring it", rgb(255, 220, 150), 7)
			turn.at, turn.rings, turn.ready = at, T.gong.rings, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.rings <= 0 then
				return
			end
			local open = now >= turn.ready
			if turn.open ~= open then
				turn.open = open
				turn.words.Text = if open then "Ring it" else "Still humming"
			end
			local _, d = nearest(people(inst), turn.at)
			if open and d < 4.5 then
				turn.rings -= 1
				turn.ready = now + T.gong.rest
				boom(turn.at + V3(0, 5, 0), 60, rgb(255, 206, 120), inst, "gong")
				for _, m in alive(room) do
					hush(m, now + (if m.boss or m.mid then T.gong.boss else T.gong.stop))
				end
				if turn.rings <= 0 then
					turn.words.Text = "Cracked"
					turn.disc.Color = rgb(120, 96, 70)
				end
			end
		end,
	}

	-- ── ONE STEPS FORWARD: the pack stands back while you fight its champion ──
	G.duel = {
		wake = function(_inst: any, room: any, turn: any, now: number)
			local list = plain(room)
			local m = richest(list)
			if not m or #list < 3 then
				turn.over = true
				return
			end
			m.turned = "champion"
			toughen(m, T.duel.hp, T.duel.dmg)
			turn.m, turn.till = m, now + T.duel.clock
			turn.words = named(m, "Their champion", rgb(255, 120, 90), true)
			turn.pack = {}
			for _, o in alive(room) do
				if o ~= m and not o.boss and not o.mid then
					o.leaveBe = true
					hush(o, now + 0.7)
					table.insert(turn.pack, { m = o, hp = X.hp(o), home = posOf(o) })
				end
			end
		end,
		step = function(inst: any, _room: any, turn: any, now: number)
			if turn.over then
				return
			end
			local down = X.hp(turn.m) <= 0
			local broken = now >= turn.till
			for _, o in turn.pack do
				-- (somebody went for one of the ones who were standing back: a graze from a wide blow is forgiven)
				broken = broken or X.hp(o.m) < o.hp * (1 - T.duel.graze)
			end
			if down or broken then
				turn.over, turn.won = true, down
				for _, o in turn.pack do
					o.m.leaveBe, o.m.busyUntil = nil, now + (if down then 1.2 else 0)
					o.m.lureUntil = o.m.busyUntil
					if down and X.hp(o.m) > 0 then
						-- (their nerve goes: a third of them is left)
						o.m.hum.Health = math.min(X.hp(o.m), o.m.hum.MaxHealth * T.duel.left)
						o.m.lastHp = o.m.hum.Health
					end
				end
				if #turn.pack > 0 then
					X.say(inst, if down then "Their champion is down. You can see it go out of the rest of them." elseif now >= turn.till then "They've watched for long enough. Here they come." else "So much for the duel. Here they come.", if down then "party" else "danger")
				end
				return
			end
			turn.words.Text = string.format("Their champion  %d", math.ceil(turn.till - now))
			for _, o in turn.pack do
				if X.hp(o.m) > 0 then
					hush(o.m, now + 0.7)
					o.m.lureAt, o.m.lureUntil = posOf(o.m), now + 0.7
				end
			end
		end,
	}

	-- ── A NAME ON A LIST: worth something if you get to it before it slips away ──
	local NAMES = { "Three-Fingers", "Old Nettle", "The Tax Man", "Little Doom", "Sorrel", "Gutterlight", "Mister Teeth", "Half-a-Crown" }
	G.bounty = {
		wake = function(inst: any, room: any, turn: any, now: number)
			local list = plain(room)
			local m = list[(inst.id * 7 + room.index) % math.max(1, #list) + 1]
			if not m then
				turn.over = true
				return
			end
			m.turned = "bounty"
			toughen(m, T.bounty.hp)
			turn.who = NAMES[(inst.id + room.index * 3) % #NAMES + 1]
			turn.m, turn.till, turn.at = m, now + T.bounty.clock, posOf(m)
			turn.words = named(m, turn.who, rgb(200, 150, 255), true)
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.over then
				return
			end
			if X.hp(turn.m) <= 0 then
				turn.over, turn.won = true, true
				X.crystals(inst, turn.at, T.bounty.pay, room.layout.floorY)
				X.chest(inst, turn.at, room.layout.floorY, false)
				X.say(inst, turn.who .. " is off the list. So is its chest.", "party")
				return
			end
			turn.at = posOf(turn.m)
			if now >= turn.till then
				-- (it slips off: one less to fight, and nothing in it for you)
				turn.over = true
				turn.m.summoned = true
				turn.m.hum.Health = 0
				X.say(inst, turn.who .. " is gone, and so is what it was worth.", "info")
				return
			end
			turn.words.Text = string.format("%s  %d", turn.who, math.ceil(turn.till - now))
		end,
	}

	-- ── A CHEST: which breathes ──
	G.mimic = {
		wake = function(inst: any, room: any, turn: any)
			local list = spots(room, 3, 10)
			local at = list[#list]
			if not at then
				turn.over = true
				return
			end
			turn.at = at
			-- (a chest like any other of this rank, but its lid stirs: client/ChestShow)
			turn.box = (require(script.Parent:WaitForChild("ChestStand")) :: any).trap(inst, at, room.layout.floorY or at.Y)
			turn.things = turn.things or {}
			table.insert(turn.things, turn.box)
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.over then
				return
			end
			if turn.m then
				if X.hp(turn.m) <= 0 then
					turn.over, turn.won = true, true
					X.chest(inst, turn.last, room.layout.floorY, false)
					X.crystals(inst, turn.last, 4, room.layout.floorY)
				else
					turn.last = posOf(turn.m)
				end
				return
			end
			local _, d = nearest(people(inst), turn.at)
			if d < T.mimic.near then
				local kinds = X.pack(inst, room, 1, 91)
				local m = X.spawn(inst, room, turn.at, kinds[1], { wave = room.wave or 1 })
				for _, p in turn.things do
					p:Destroy()
				end
				if not m then
					turn.over = true
					return
				end
				m.turned = "mimic"
				toughen(m, T.mimic.hp, T.mimic.dmg)
				named(m, "It was never a chest", rgb(255, 110, 80), true)
				turn.m, turn.last = m, turn.at
				boom(turn.at + V3(0, 2, 0), 9, rgb(255, 120, 80), inst)
			end
		end,
	}

	-- ── LOOSE ROOF: a stone for wherever you stand. Stand by them, and then don't ──
	G.rockfall = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.k = now + 3, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if now < turn.next or #alive(room) == 0 then
				return
			end
			local here = people(inst)
			if #here == 0 then
				return
			end
			turn.k += 1
			turn.next = now + T.rock.every * (if #here > 2 then 0.7 else 1)
			local w = here[turn.k % #here + 1]
			local at = V3(w.at.X, room.layout.floorY or w.at.Y - 3, w.at.Z)
			X.mark(inst, "circle", at, { radius = T.rock.radius, source = "hazard" }, T.rock.warn, X.dmg(inst) * T.rock.dmg)
			X.rock(inst, at, T.rock.radius, T.rock.warn)
			task.delay(T.rock.warn, function()
				if not inst.done and room.state == "active" then
					turn.hits = (turn.hits or 0) + blast(room, at, T.rock.radius, T.rock.share, T.rock.big, nil, w.player)
				end
			end)
		end,
	}

	-- ── BEHIND THE WALL: a hand as wide as a road comes in from one side and goes out the other ──
	G.sweep = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.k = now + 4, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local L = room.layout
			local b = turn.blow
			if b and now >= b.at then
				-- (it goes across: whatever is in its way goes with it)
				local k = math.clamp((now - b.at) / T.sweep.across, 0, 1)
				if not b.hand then
					b.hand = part(inst, turn, "GreatHand", V3(9, 8, T.sweep.width - 2), CFrame.new(b.from), rgb(84, 76, 88), M.Slate)
					turn.hits = (turn.hits or 0)
					for _, m in alive(room) do
						local off = posOf(m) - b.from
						if math.abs(off.Z) <= T.sweep.width / 2 + (m.def.size or 1) and not m.boss and not m.mid then
							turn.hits += 1
							X.hurt(m, m.hum.MaxHealth * (if m.elite or m.turned then T.sweep.big else T.sweep.share), b.by)
						end
					end
				end
				if not b.went then
					b.went = true
					glide(b.hand, CFrame.new(b.from + V3(b.way * b.length, 4, 0)), T.sweep.across)
				end
				if k >= 1 then
					boom(b.from + V3(b.way * b.length, 4, 0), 12, rgb(150, 130, 160), inst)
					b.hand:Destroy()
					turn.blow = nil
				end
				return
			end
			if b or now < turn.next or #alive(room) == 0 then
				return
			end
			local here = people(inst)
			if #here == 0 then
				return
			end
			turn.k += 1
			turn.next = now + T.sweep.every
			local w = here[turn.k % #here + 1]
			local W, D = L.size.X, L.size.Y
			local z = math.clamp(w.at.Z, L.center.Z - D / 2 + T.sweep.width / 2, L.center.Z + D / 2 - T.sweep.width / 2)
			local way = if turn.k % 2 == 0 then 1 else -1
			local from = V3(L.center.X - way * W / 2, L.floorY or L.center.Y, z)
			X.mark(inst, "line", from, { dir = V3(way, 0, 0), length = W, width = T.sweep.width, source = "hazard" }, T.sweep.warn, X.dmg(inst) * T.sweep.dmg)
			turn.blow = { at = now + T.sweep.warn, from = from, way = way, length = W, by = w.player }
		end,
	}

	-- ── BOUND TOGETHER: two of them, one life. Both within the clock, or the first stands up again ──
	G.twins = {
		wake = function(inst: any, room: any, turn: any)
			local list = plain(room)
			table.sort(list, function(a: any, b: any): boolean
				return a.hum.MaxHealth > b.hum.MaxHealth
			end)
			if #list < 2 then
				turn.over = true
				return
			end
			turn.two = {}
			for k = 1, 2 do
				local m = list[k]
				m.turned = "twin"
				toughen(m, T.twins.hp)
				named(m, "Bound", rgb(255, 140, 220), true)
				turn.two[k] = { m = m, kind = m.kind, hp = m.hum.MaxHealth, at = posOf(m) }
			end
			turn.beam = part(inst, turn, "Bond", V3(0.5, 0.5, 1), CFrame.new(posOf(list[1])), rgb(255, 140, 220), M.Neon, nil, 0.3)
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.over then
				return
			end
			local a, b = turn.two[1], turn.two[2]
			for _, t in turn.two do
				if X.hp(t.m) > 0 then
					t.at, t.fell = posOf(t.m), nil
				elseif not t.fell then
					t.fell = now
				end
			end
			if a.fell and b.fell then
				turn.over, turn.won = true, true
				turn.beam:Destroy()
				X.crystals(inst, b.at, T.twins.pay, room.layout.floorY)
				return
			end
			local gone = if a.fell then a elseif b.fell then b else nil
			local from, to = a.at + V3(0, 1, 0), b.at + V3(0, 1, 0)
			turn.beam.Size = V3(0.5, 0.5, math.max(1, (to - from).Magnitude))
			turn.beam.CFrame = CFrame.lookAt((from + to) / 2, to + V3(0, 0.001, 0))
			turn.beam.Transparency = if gone then 0.55 + 0.3 * math.sin(now * 10) else 0.3
			if gone and now - gone.fell >= T.twins.clock then
				-- (it gets up, once: the second time it stays down)
				local m = not turn.rose and X.spawn(inst, room, gone.at, gone.kind, { wave = room.wave or 1, summoned = true })
				turn.rose = true
				if m then
					m.turned = "twin"
					m.hum.MaxHealth = gone.hp
					m.hum.Health = gone.hp * T.twins.back
					m.lastHp = m.hum.Health
					named(m, "Bound", rgb(255, 140, 220), true)
					gone.m, gone.fell = m, nil
					boom(gone.at, 8, rgb(255, 140, 220), inst)
				else
					turn.over = true
					turn.beam:Destroy()
				end
			end
		end,
	}

	-- ── A CHAINED BEAST: walk up to it and it's loose, and it isn't after you ──
	G.beast = {
		wake = function(inst: any, room: any, turn: any)
			local at = middle(room)
			local kinds = X.pack(inst, room, 6, 57)
			-- (the biggest of what lives here)
			local kind, size = kinds[1], -1
			for _, k in kinds do
				local d = X.Monsters.DEFS[k]
				if d and (d.size or 1) * 1000 + (d.hp or 0) > size then
					kind, size = k, (d.size or 1) * 1000 + (d.hp or 0)
				end
			end
			local a = ally(inst, turn, at, kind, "Break its chain", rgb(120, 230, 255), 1.35)
			if not a then
				turn.over = true
				return
			end
			turn.ally, turn.m, turn.words, turn.at, turn.posts = a, a.m, a.words, at, {}
			for k = 1, 3 do
				local ang = k / 3 * math.pi * 2
				local off = V3(math.cos(ang), 0, math.sin(ang)) * 7
				table.insert(turn.posts, part(inst, turn, "Chain", V3(0.8, 3, 0.8), CFrame.new(at + off + V3(0, 1.5, 0)), rgb(60, 60, 66), M.Metal))
				table.insert(turn.posts, part(inst, turn, "Chain", V3(0.35, 0.35, 7), CFrame.lookAt(at + off * 0.5 + V3(0, 2.6, 0), at + off + V3(0, 2.4, 0)), rgb(110, 110, 120), M.Metal))
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.over then
				return
			end
			local m = turn.m
			if turn.ally.till then
				turn.over = not fightsFor(inst, room, turn.ally, now)
				return
			end
			if not (m.model and m.model.Parent and m.model.PrimaryPart) then
				turn.over = true
				return
			end
			hush(m, now + 0.7)
			m.lureAt, m.lureUntil = turn.at, now + 0.7
			local w, d = nearest(people(inst), turn.at)
			if w and d < 8.5 then
				turn.till = now + T.beast.stay
				turn.ally.till, turn.ally.by = turn.till, w.player
				turn.words.Text = "Loose"
				for _, p in turn.posts do
					p:Destroy()
				end
				boom(turn.at + V3(0, 2, 0), 8, rgb(120, 230, 255), inst)
			end
		end,
		stop = function(turn: any)
			if turn.m and not turn.over then
				pcall(X.Npcs.removeMonster, turn.m)
			end
		end,
	}

	-- ── WHAT ONLY THIS PLACE DOES (server/HunterLive/DungeonOwn) ──
	local O = Own.install({
		X = X, flat = flat, people = people, nearest = nearest, alive = alive, plain = plain, posOf = posOf, part = part, lamp = lamp, label = label,
		named = named, unname = unname, boom = boom, blast = blast, hush = hush, spots = spots, inside = inside, middle = middle, glide = glide, tween = tween,
		ally = ally, fightsFor = fightsFor, bite = bite,
	})
	G.own = {
		wake = function(inst: any, room: any, turn: any, now: number)
			O[turn.own.how].wake(inst, room, turn, now)
		end,
		step = function(inst: any, room: any, turn: any, now: number, dt: number)
			O[turn.own.how].step(inst, room, turn, now, dt)
		end,
		stop = function(turn: any)
			local g = O[turn.own.how]
			if g.stop then
				g.stop(turn)
			end
		end,
	}

	-- (each move has its Gate: one that opens, one try, a hall made for it)
	H.lesson = Lesson.install({
		X = X, turns = G, flat = flat, people = people, nearest = nearest, alive = alive, plain = plain, posOf = posOf, label = label,
		named = named, unname = unname, boom = boom, blast = blast, hush = hush, middle = middle, richest = richest, toughen = toughen,
	})

	-- (the hall only this Hunter's class gets)
	H.mine = Mine.install({
		X = X, turns = G, flat = flat, people = people, nearest = nearest, alive = alive, plain = plain, posOf = posOf, label = label, part = part, lamp = lamp,
		named = named, unname = unname, boom = boom, blast = blast, hush = hush, middle = middle, richest = richest, spots = spots,
	})

	-- ── the hooks ──
	local function run(inst: any, room: any, what: string, ...)
		local turn = room.turn
		local g = turn and not turn.broken and G[turn.id]
		if not g or not g[what] then
			return
		end
		local ok, err = pcall(g[what], inst, room, turn, ...)
		if not ok then
			-- (a turn that breaks is a hall like any other)
			warn("[Dungeon] turn " .. tostring(turn.id) .. " " .. what .. ": " .. tostring(err))
			H.cleared(inst, room)
			turn.broken = true
		end
	end
	-- too few of them for this one, or nobody it could be: another that these few will do for
	local function instead(inst: any, room: any): any?
		local few, list = #alive(room), Turns.fits(inst.rank)
		H.cleared(inst, room)
		for k = 1, #list do
			local id = list[(inst.id + room.index + k) % #list + 1]
			if Turns.DEFS[id].least <= few and not table.find(inst.turns or {}, id) then
				room.turn = { id = id }
				if inst.turns then
					table.insert(inst.turns, id)
				end
				return room.turn
			end
		end
		room.turn = nil
		return nil
	end
	function H.wake(inst: any, room: any, now: number)
		local turn = room.turn
		if not turn then
			return
		end
		if not turn.boss and #alive(room) < Turns.def(turn).least then
			turn = instead(inst, room)
			if not turn then
				return
			end
		end
		run(inst, room, "wake", now)
		if turn.over and not turn.boss and not turn.broken then
			turn = instead(inst, room)
			if not turn then
				return
			end
			run(inst, room, "wake", now)
		end
		local def = Turns.def(turn)
		if not turn.broken and not turn.over and def.line ~= "" then
			X.say(inst, def.line, "info")
		end
		turn.woke = true
	end
	local function asleepSign(model: Model): Model?
		local ok, sign = pcall(function()
			local shapes = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WayShapes")) :: any
			local cf, size = model:GetBoundingBox()
			local s = shapes.build("quiet", Color3.fromRGB(150, 206, 172), 1.3)
			s:PivotTo(CFrame.new(cf.Position + V3(0, size.Y / 2 + 3, 0)) * cf.Rotation)
			s.Name = "SleepSign"
			s.Parent = model.Parent
			return s
		end)
		return if ok then sign else nil
	end
	-- the boss has just been stood up (its introduction ends at `free`)
	function H.boss(inst: any, room: any, boss: any, free: number)
		local mood = inst.mood
		if not mood or boss.mid then
			return
		end
		local m = boss.m
		m.hum.Health = math.min(m.hum.Health, m.hum.MaxHealth * mood.hp)
		m.def.dmg *= mood.dmg
		if mood.guards then
			local list, made = X.affixes(inst), 0
			for _, o in plain(room) do
				if made < mood.guards and o ~= m and #list > 0 then
					made += 1
					X.elite(inst, o, list[(inst.id + made) % #list + 1])
				end
			end
		end
		if mood.sleeps then
			m.busyUntil = math.max(m.busyUntil or 0, free + mood.sleeps)
			m.cool = math.max(m.cool or 0, free + mood.sleeps)
			boss.nextPattern = math.max(boss.nextPattern or 0, free + mood.sleeps + 1)
			-- (it can be seen: it stands bent over its own arms, and a moon and three z's hang over it)
			local model = m.model
			if model and model.Parent then
				model:SetAttribute("Asleep", true)
				local sign = asleepSign(model)
				task.delay(math.max(0, free - os.clock()) + mood.sleeps, function()
					if model.Parent then
						model:SetAttribute("Asleep", nil)
					end
					if sign then
						sign:Destroy()
					end
				end)
			end
		end
		task.delay(math.max(0, free - os.clock()) + 0.3, function()
			if not inst.done and inst.boss == boss then
				X.say(inst, mood.line, "info")
			end
		end)
	end
	function H.step(inst: any, room: any, now: number, dt: number)
		if room.turn and room.turn.boss and room.holdUntil and now < room.holdUntil then
			return -- (the boss is making its entrance and nothing hurts it: a keg run into now would be a keg wasted)
		end
		if room.turn and room.turn.woke then
			run(inst, room, "step", now, dt)
		end
	end
	function H.line(room: any): string?
		local turn = room.turn
		local def = turn and turn.woke and not turn.over and not turn.broken and Turns.def(turn)
		return def and def.hint or nil
	end
	function H.cleared(_inst: any, room: any)
		local turn = room.turn
		if not turn then
			return
		end
		local g = G[turn.id]
		if g and g.stop then
			pcall(g.stop, turn)
		end
		for _, o in turn.pack or {} do
			o.m.leaveBe = nil
		end
		for _, p in turn.things or {} do
			pcall(function()
				p:Destroy()
			end)
		end
		turn.things, turn.over = nil, true
	end
	-- (the Gate ends with a hall still awake)
	function H.stop(inst: any)
		H.lesson.stop(inst)
		for _, room in inst.rooms do
			H.cleared(inst, room)
		end
	end
	H.G = G
	return H
end

return Turns
