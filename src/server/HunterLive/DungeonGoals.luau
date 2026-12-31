--[[
	WHAT A GATE ASKS OF YOU (BitLeveling, ORIGINAL). A walked Gate has one GOAL besides its boss, so that
	it isn't always "kill everything, then the boss": something to carry out, a seal to hold, sleepers
	to walk past, two packs at war to take a side in. The goal is chosen as the Gate opens and holds
	about half of its halls (Goals.assign); the others are fought as ever.

		Goals.DEFS[id]     one goal: name, card (what the raid card says), ranks (from, to), weight, not
		                   (the layouts it doesn't suit)
		Goals.order        every id, in order
		Goals.fits(info)   the goals a Gate can have: info = { rank, layout, kind, story? }
		Goals.choose(info) one of them; info.seed, info.recent = the last ones this Hunter had (skipped)
		Goals.assign(inst, id)   which rooms it holds: room.task on each, inst.goal on the Gate
		Goals.install(X)   -> the hooks HunterLive/Dungeon calls (X: what they are done with)
		  .fill(inst, room, n)            the room wakes: how many come, and when (true: it sees to that)
		  .step(inst, room, now, dt)      each step of an awake room
		  .tick(inst, now, dt)            each step of the Gate (whoever walks with you from room to room)
		  .holds(room)                    the room isn't done yet, whatever has fallen
		  .cleared(inst, room, now)       the room is done: tidied, counted, and paid for
		  .line(inst, room, now)          the one line on the HUD
		  .bossCut(inst)                  what a goal took off the boss before it was met (0 .. 0.21)

	THE RULES every goal keeps: said in one line; works for one Hunter and for a party; never the end of
	the raid when it goes wrong (it costs its own reward and usually brings a fight); never a dead end
	(each has a way to finish without it: the clock, or the last monster down); everything it needs stands
	on a spot monsters spawn on (open floor, reachable: DungeonBuilder.spawnsFor); nothing it builds is
	solid; no rule counts frames.
]]

local V3 = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local Goals = {}

-- `of`: how many halls it holds, by rank (never more than there are); `line`: the HUD's words
Goals.DEFS = {
	clear = { name = "Clear it", card = "Clear the halls, then the boss.", ranks = { 1, 6 }, weight = 0.5 },
	lamps = { name = "Light the lamps", card = "Three lamps in each hall. Light them in any order.", ranks = { 1, 6 }, weight = 1 },
	thief = { name = "Stop the thief", card = "Something is running off with the hoard. Catch it.", ranks = { 1, 5 }, weight = 1, never = { "field", "maze", "gauntlet" } },
	pup = { name = "The lost pup", card = "A tame little beast has the scent of something buried.", ranks = { 1, 2 }, weight = 1.2 },
	stones = { name = "The singing stones", card = "Step on the stones in the order they light. Get it wrong and you fight.", ranks = { 1, 6 }, weight = 1 },
	captives = { name = "Free the captives", card = "Two people caged in each hall, and not much time.", ranks = { 1, 6 }, weight = 1 },
	hoard = { name = "Take what you dare", card = "Piles of treasure. Each one wakes more. Leave when you like.", ranks = { 1, 6 }, weight = 1.2, never = { "field", "hub", "shaft", "maze" } },
	source = { name = "Break the source", card = "They keep coming until the thing that calls them falls.", ranks = { 1, 6 }, weight = 1.2 },
	carry = { name = "The heartstone", card = "Carry the heartstone to each door. They want it back.", ranks = { 2, 6 }, weight = 1, never = { "field", "hub", "shaft", "maze" } },
	sleepers = { name = "Let them sleep", card = "Walk past them quietly, or fight all of them.", ranks = { 2, 6 }, weight = 1, never = { "field", "hub", "arena", "maze", "islands", "rush" } },
	seal = { name = "Hold the seal", card = "Stand in the ring until the seal breaks.", ranks = { 2, 6 }, weight = 1 },
	hunt = { name = "The hunt", card = "One named beast. It runs when it's hurt: follow it.", ranks = { 2, 6 }, weight = 1, never = { "field", "hub", "arena", "rush" } },
	feud = { name = "Two packs at war", card = "They hate each other more than you. Pick a side, or wait.", ranks = { 3, 6 }, weight = 1, never = { "maze" } },
	escort = { name = "Bring them through", card = "A hurt scout walks with you. Keep them on their feet.", ranks = { 3, 6 }, weight = 1, never = { "field", "hub", "shaft", "arena", "islands" } },
	fall = { name = "The falling floor", card = "The ground goes out from under you. Don't stop.", ranks = { 3, 6 }, weight = 1, only = { "linear", "descent", "gauntlet", "rush" } },
	follower = { name = "Something follows", card = "It can't be hurt and it doesn't stop. Clear the hall and go.", ranks = { 3, 6 }, weight = 1, never = { "field", "hub", "shaft", "arena", "maze", "islands" } },
	siege = { name = "Guard the ward stone", card = "They come in waves for the stone. Keep it whole.", ranks = { 5, 6 }, weight = 1.2 },
	stalker = { name = "It hunts you", card = "The boss won't wait in its room. Drive it off and it ends up hurt.", ranks = { 5, 6 }, weight = 1.2, never = { "arena" } },
}
Goals.PUP = { ahead = 14, waits = 22, quick = 24 } -- (studs before you; how far off you may be before it waits; its speed to stay before you)
Goals.order = { "clear", "lamps", "thief", "pup", "stones", "captives", "hoard", "source", "carry", "sleepers", "seal", "hunt", "feud", "escort", "fall", "follower", "siege", "stalker" }
Goals.TUNE = {
	share = 0.4, -- (of the halls, the ones the goal holds: two of a C-rank Gate's five, so the rest have room for something else)
	most = 5,
	waitFor = 6, -- (a hall you cross: the first one over waits this long for the rest)
	lampFor = 2.2, freeFor = 1.6, liftFor = 2.5, digFor = 2, -- (seconds beside it)
	captiveClock = 75, thiefClock = 42, feudClock = 45,
	takeFor = 1.3, leaveFor = 1.5, piles = 4, -- (the hoard)
	callEvery = 7, -- (the source: seconds between its calls)
	sealFor = function(rank: number): number
		return 18 + 3 * rank
	end,
	wakeNear = 11, -- (a sleeper hears you this close; a watcher sees you a little further: watchNear)
	watchNear = 14,
	stalkFor = 28,
	cut = 0.07, -- (off the boss each time it is driven away)
}

local function has(list: { string }?, x: string): boolean
	return list ~= nil and table.find(list, x) ~= nil
end
function Goals.fits(info: any): { string }
	local rank = math.clamp(math.floor(tonumber(info.rank) or 1), 1, 6)
	local lay = info.layout or "linear"
	local out = {}
	for _, id in Goals.order do
		local d = Goals.DEFS[id]
		if rank >= d.ranks[1] and rank <= d.ranks[2] and not has(d.never, lay) and (not d.only or has(d.only, lay)) then
			table.insert(out, id)
		end
	end
	return out
end
function Goals.choose(info: any): string
	local list = Goals.fits(info)
	local recent = info.recent or {}
	local opts, total = {}, 0
	for _, id in list do
		if not table.find(recent, id) then
			table.insert(opts, id)
			total += Goals.DEFS[id].weight
		end
	end
	if #opts == 0 then
		opts, total = { "clear" }, 1
	end
	local x = Random.new((math.floor(tonumber(info.seed) or 1) * 7919 + 104729) % 2147483647):NextNumber() * total
	for _, id in opts do
		x -= Goals.DEFS[id].weight
		if x <= 0 then
			return id
		end
	end
	return opts[#opts]
end

-- which halls: spread over the Gate, never a fork's (two sides), a mid-boss's or a room with rules
-- of its own; a plain hall before one with an event in it (which then loses its event)
local KEEP = { rest = true, vault = true, quiet = true, rules = true, gauntlet = true, ride = true }
local LAST = { rescue = 2, collapse = 2, corridor = 3 } -- (taken only when there is nothing plainer)
function Goals.assign(inst: any, id: string): any
	local def = Goals.DEFS[id]
	local g = { id = id, name = def.name, card = def.card, done = 0, of = 0, lost = 0 }
	inst.goal = g
	if id == "clear" then
		return g
	end
	local halls, can = 0, {}
	for _, room in inst.rooms do
		if room.kind == "halls" then
			halls += 1
			if not room.mid and not room.alt and not room.champion and not room.layout.grove and not KEEP[room.event or ""] and #(room.layout.spawns or {}) >= 4 then
				table.insert(can, room)
			end
		end
	end
	local want = math.clamp(math.floor(halls * Goals.TUNE.share + 0.5), 1, math.min(Goals.TUNE.most, math.max(1, #can)))
	if #can == 0 then
		inst.goal = { id = "clear", name = Goals.DEFS.clear.name, card = Goals.DEFS.clear.card, done = 0, of = 0, lost = 0 }
		return inst.goal
	end
	-- (the plain ones first, then the others, and each group spread out)
	table.sort(can, function(a: any, b: any): boolean
		local pa, pb = if a.event then LAST[a.event] or 1 else 0, if b.event then LAST[b.event] or 1 else 0
		return if pa ~= pb then pa < pb else a.index < b.index
	end)
	local plain = 0
	for _, r in can do
		if not r.event then
			plain += 1
		end
	end
	local pick = {}
	if plain > want then
		for k = 1, want do
			table.insert(pick, can[math.floor((k - 0.5) * plain / want) + 1])
		end
	else
		for k = 1, want do
			table.insert(pick, can[k])
		end
	end
	table.sort(pick, function(a: any, b: any): boolean
		return a.index < b.index
	end)
	for k, room in pick do
		if room.event == "rescue" and room.layout.cage then
			pcall(function()
				room.layout.cage:Destroy()
			end)
		end
		room.event = nil
		room.task = { id = id, k = k, of = #pick }
	end
	g.of = #pick
	return g
end

-- ── the hooks ────────────────────────────────────────────────────────────────────────────────
-- X = { spawn(inst, room, at, kind, o), pack(inst, room, n, salt), far(inst, room, n), standing(inst), at(player),
--       hp(m), tell(inst), say(inst, line, tone, who?), fx(kind, data), mark(inst, shape, at, opts, after, dmg),
--       dmg(inst), maxHp(inst), chest(inst, at, floorY, big), crystals(inst, at, n, floorY), elite(inst, m, affix, second?),
--       affixes(inst), door(inst, room), Npcs, Monsters, steer(m, from, to), npc(inst, at, face, k), bossBody(inst) }
local BEASTS = { "Old Scar", "Rattleback", "The Gray Widow", "Nettlejaw", "Longshadow", "Split-Horn", "The Quiet One", "Mother Thorn", "Cinderhide", "Bellringer" }
local SCOUTS = { "Ines", "Tobin", "Marit", "Osei", "Yun", "Calder", "Noor", "Pavel" }
local STONES = {
	{ name = "Moon", color = rgb(150, 190, 255) }, { name = "Star", color = rgb(255, 224, 120) }, { name = "Sun", color = rgb(255, 140, 70) },
	{ name = "Leaf", color = rgb(120, 226, 130) },
}

function Goals.install(X: any): any
	local H: any = {}
	local T = Goals.TUNE
	local Npcs = X.Npcs

	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function rollOf(inst: any, room: any, k: number): number
		return ((inst.id * 7919 + room.index * 104729 + k * 31337) % 9973) / 9973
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
	-- everyone is through the far door, or somebody has been for T.waitFor seconds: a friend who
	-- stands still at the entrance holds nobody up
	local function across(room: any, here: { any }, now: number): boolean
		local n = 0
		for _, w in here do
			n += if X.beyond(room.layout, w.at) then 1 else 0
		end
		room.firstOver = if n > 0 then room.firstOver or now else nil
		return n > 0 and (n == #here or now - room.firstOver >= T.waitFor)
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
	local function posOf(m: any): Vector3
		return m.model.PrimaryPart.Position
	end
	-- n open spots, well apart, none by the way in
	local function spots(room: any, n: number, gap: number?): { Vector3 }
		local L = room.layout
		local near = L.near or L.center
		local floorY = L.floorY or L.center.Y
		local out: { Vector3 } = {}
		for _ = 1, n do
			local best, value = nil, -math.huge
			for _, s in L.spawns or {} do
				local v = math.min(60, flat(s, near)) * 0.5
				for _, o in out do
					v = math.min(v, flat(s, o))
				end
				if v > value then
					best, value = s, v
				end
			end
			if not best or (#out > 0 and value < (gap or 12)) then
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
	-- a thing the goal stands in the room: light, never solid
	local function part(inst: any, task: any, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: any?, clear: number?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = false
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		if shape then
			p.Shape = shape
		end
		p.Transparency = clear or 0
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p:SetAttribute("Goal", task.id)
		p.Parent = inst.layout.model
		task.things = task.things or {}
		table.insert(task.things, p)
		return p
	end
	local function lamp(p: BasePart, color: Color3, range: number, bright: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l:SetAttribute("DungeonLamp", true)
		l:SetAttribute("KeepLamp", true)
		l.Parent = p
	end
	-- a word or two over it, read from across the hall
	local function label(p: BasePart, words: string, color: Color3?, up: number?): any
		local g = Instance.new("BillboardGui")
		g.Name = "GoalLabel"
		g.Size = UDim2.fromOffset(150, 26)
		g.StudsOffsetWorldSpace = V3(0, up or 5, 0)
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
		t.TextColor3 = color or rgb(255, 240, 200)
		t.TextStrokeTransparency = 0.45
		t.Parent = g
		g.Parent = p
		pcall(function()
			g:AddTag("OverName") -- (client/CombatWorld.apart: two in one line are not written over each other)
		end)
		return t
	end
	local function ring(inst: any, task: any, at: Vector3, r: number, color: Color3, clear: number?): BasePart
		return part(inst, task, "GoalRing", V3(0.2, r * 2, r * 2), CFrame.new(at + V3(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, M.Neon, Enum.PartType.Cylinder, clear or 0.72)
	end
	local function name(m: any, words: string, color: Color3)
		m.model:SetAttribute("EliteName", words)
		local root = m.model.PrimaryPart
		if root and not root:FindFirstChild("GoalLabel") then
			-- (right over it: in big letters seven studs up it lay on the Gate's plate and ran off the picture)
			local up = 5 + (m.def.size or 1) * 2
			pcall(function()
				up = math.clamp(m.model:GetExtentsSize().Y / 2 + 1.6, 3, up)
			end)
			label(root, words, color, up).Parent.Size = UDim2.fromOffset(140, 18)
		end
	end
	-- more of them, at the far side
	local function pour(inst: any, room: any, n: number, salt: number, line: string?)
		if n <= 0 then
			return
		end
		local kinds = X.pack(inst, room, n, salt)
		local at = X.far(inst, room, n)
		for i = 1, n do
			local p = at[(i - 1) % math.max(1, #at) + 1]
			if p then
				X.spawn(inst, room, p, kinds[i], { wave = room.wave or 1 })
			end
		end
		if line then
			X.say(inst, line, "danger")
		end
	end
	-- the goal of this room is done: what is left of them goes, and the way on opens
	local function win(inst: any, room: any, scatter: boolean?)
		local task = room.task
		if task.over then
			return
		end
		task.over = true
		task.won = true
		if scatter then
			room.waves = {}
			for _, m in alive(room) do
				m.summoned = true -- (nothing to collect)
				m.hum.Health = 0
			end
		end
		X.tell(inst)
	end
	local function lose(inst: any, room: any, line: string?)
		local task = room.task
		if not task.over then
			task.over, task.won = true, false
			if line then
				X.say(inst, line, "danger")
			end
			X.tell(inst)
		end
	end
	-- told again when its words change (a count, five seconds of a clock)
	local function fresh(inst: any, task: any, key: any)
		if task.toldKey ~= key then
			task.toldKey = key
			X.tell(inst)
		end
	end
	local function small(n: number, k: number): number
		return math.max(2, math.floor(n * k + 0.5))
	end

	local G: any = {}

	-- THREE LAMPS, in any order; each one lit wakes more of them
	G.lamps = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = { small(n, 0.55) }
			task.more = small(n, 0.3)
			task.lamps = {}
			for k, at in spots(room, 3, 10) do
				local iron = rgb(70, 66, 74)
				part(inst, task, "GoalLamp", V3(3.4, 0.6, 3.4), CFrame.new(at + V3(0, 0.3, 0)), iron, M.Slate)
				part(inst, task, "GoalLamp", V3(1, 4, 1), CFrame.new(at + V3(0, 2.4, 0)), iron, M.Metal)
				local bowl = part(inst, task, "GoalLamp", V3(1, 3.2, 3.2), CFrame.new(at + V3(0, 4.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), iron, M.Metal, Enum.PartType.Cylinder)
				local r = ring(inst, task, at, 7, rgb(255, 180, 90), 0.86)
				task.lamps[k] = { at = at, bowl = bowl, ring = r, words = label(bowl, "Unlit", rgb(255, 214, 150), 4), t = 0 }
			end
		end,
		step = function(inst: any, room: any, _now: number, dt: number)
			local task = room.task
			local here = people(inst)
			local lit = 0
			for k, l in task.lamps do
				if l.lit then
					lit += 1
					continue
				end
				local _, d = nearest(here, l.at)
				l.t = if d <= 7 then l.t + dt else math.max(0, l.t - dt)
				l.words.Text = if l.t > 0 then string.format("Lighting %d%%", math.min(99, l.t / T.lampFor * 100)) else "Unlit"
				if l.t >= T.lampFor then
					l.lit = true
					lit += 1
					l.words.Text = "Lit"
					local flame = part(inst, task, "GoalFlame", V3(2.2, 2.6, 2.2), CFrame.new(l.at + V3(0, 6, 0)), rgb(255, 170, 70), M.Neon, Enum.PartType.Ball, 0.1)
					lamp(flame, rgb(255, 176, 96), 34, 1.8)
					l.ring.Transparency = 0.93
					if lit < #task.lamps then
						pour(inst, room, task.more, 30 + k, if lit == 1 then "Light! It wakes the ones in the walls." else nil)
					end
					X.tell(inst)
				end
			end
			task.lit = lit
			if lit >= #task.lamps then
				X.say(inst, "All of them lit. What's left runs from the light.", "party")
				win(inst, room, true)
			end
		end,
		line = function(_inst: any, room: any): string
			return string.format("Light the lamps, in any order: %d of %d", room.task.lit or 0, #room.task.lamps)
		end,
	}

	-- A THIEF with the hoard: it runs from you; caught, the hoard is yours
	G.thief = {
		fill = function(inst: any, room: any, n: number)
			room.waves = { small(n, 0.5) }
		end,
		wake = function(inst: any, room: any, now: number)
			local task = room.task
			local at = spots(room, 1)[1] or middle(room)
			local quick = nil
			for _, k in inst.kinds or {} do
				local d = X.Monsters.DEFS[k]
				if d and (d.size or 1) <= 1.2 and (not quick or d.beh == "swarm" or d.beh == "melee") then
					quick = k
				end
			end
			local m = X.spawn(inst, room, at, quick or X.pack(inst, room, 1, 3)[1], { wave = 0 })
			task.till = now + T.thiefClock
			if not m then
				win(inst, room)
				return
			end
			m.def.aggro = 0
			m.hum.MaxHealth *= 1.5
			m.hum.Health = m.hum.MaxHealth
			m.hum.WalkSpeed = 15 + inst.rank * 0.9
			m.thief = true
			name(m, "The thief", rgb(255, 214, 90))
			local root = m.model.PrimaryPart
			pcall(function()
				local sack = part(inst, task, "GoalSack", V3(2.6, 2.8, 2.6), root.CFrame * CFrame.new(0, 1.2, 1.8), rgb(150, 112, 62), M.Fabric, Enum.PartType.Ball)
				sack.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = sack, root
				w.Parent = sack
				sack.Anchored = false
			end)
			task.m, task.marks = m, 3
			X.say(inst, "It has the hoard on its back. Don't let it get away!", "danger")
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			local m = task.m
			if task.over or not m then
				return
			end
			if X.hp(m) <= 0 then
				local p = m.model.PrimaryPart and posOf(m) or middle(room)
				X.chest(inst, p, room.layout.floorY, false)
				X.say(inst, "Got it. The hoard's all here.", "party")
				win(inst, room)
				return
			end
			-- (every quarter of its Health knocks something out of the sack)
			while task.marks > 0 and X.hp(m) / m.hum.MaxHealth <= task.marks * 0.25 do
				task.marks -= 1
				X.crystals(inst, posOf(m), 1, room.layout.floorY)
			end
			local left = task.till - now
			if left <= 0 then
				m.summoned = true
				m.hum.Health = 0
				lose(inst, room, "It's through a crack in the wall, and the hoard with it.")
				return
			end
			if now >= (task.nextRun or 0) then
				task.nextRun = now + 0.5
				local here = people(inst)
				local from = posOf(m)
				local best, value = nil, -math.huge
				for _, s in room.layout.spawns or {} do
					local _, d = nearest(here, s)
					local w = nearest(here, from)
					-- (away from the Hunters, and not through them)
					local through = if w and flat(s, from) > 1 then (s - from).Unit:Dot((w.at - from).Unit + V3(0.001, 0, 0)) else 0
					local v = math.min(d, 70) - math.max(0, through) * 40 - flat(s, from) * 0.15
					if v > value then
						best, value = s, v
					end
				end
				local _, d = nearest(here, from)
				if best and (d < 34 or not task.goTo) then
					task.goTo = best
				end
			end
			m.lureUntil = now + 1
			m.lureAt = if task.goTo then X.steer(m, posOf(m), task.goTo) else posOf(m)
			fresh(inst, task, math.floor(left / 5))
		end,
		line = function(_inst: any, room: any, now: number): string
			local t = room.task
			return if t.over then "Clear the rest of them" else string.format("Catch the thief before it gets out (%ds)", math.max(0, (t.till or now) - now))
		end,
	}

	-- A TAME PUP that smells what's buried: follow it, stand where it digs
	G.pup = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = { small(n, 0.7) }
			task.digs = spots(room, 2, 14)
			task.dug = 0
			local L = room.layout
			local from = L.near or L.center
			pcall(function()
				local kind = if X.Monsters.DEFS.rollpup then "rollpup" else "grey_wolf"
				local model, hum = Npcs.monsterModel(1, kind)
				model.Name = "Pup"
				model:SetAttribute("Tame", true)
				model:PivotTo(CFrame.new(from.X, L.floorY + 3, from.Z - 8))
				model.Parent = X.folder
				hum.WalkSpeed = 15
				hum.MaxHealth = 1e9
				hum.Health = 1e9
				task.pup = { model = model, hum = hum }
				task.pup.tag = label(model.PrimaryPart, "Friendly", rgb(150, 240, 170), 4)
			end)
			if room.task.k == 1 then
				X.say(inst, "It's tame. It wants you to follow it.", "party")
			end
		end,
		step = function(inst: any, room: any, now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local to = task.digs[task.dug + 1]
			if not to then
				win(inst, room)
				return
			end
			if not task.mound or task.moundAt ~= to then
				task.moundAt, task.t = to, 0
				task.mound = part(inst, task, "GoalMound", V3(6, 2, 6), CFrame.new(to + V3(0, 0.1, 0)), rgb(120, 88, 58), M.Ground, Enum.PartType.Ball)
				task.words = label(task.mound, "It smells something", rgb(180, 240, 170), 4)
				-- (read from beside it: from further off the way there is marked over this very spot, client/WayMark)
				task.words.Parent.MaxDistance = 22
			end
			local pup = task.pup
			local root = pup and pup.model.PrimaryPart
			if root and now >= (task.nextMove or 0) then
				task.nextMove = now + 0.4
				-- (it shows you the way: a few steps ahead of whoever is nearest, and it waits for you there. It ran off to
				-- the mound at once, seventy steps away through a fight, and nobody ever saw a pup to follow)
				local w, away = nearest(people(inst), root.Position)
				local left = flat(root.Position, to)
				local at, waits = to + V3(3, 0, 0), false
				if left <= 5 then
					at = root.Position
				elseif w and flat(w.at, to) > Goals.PUP.ahead then
					local way = V3(to.X - w.at.X, 0, to.Z - w.at.Z).Unit
					waits = away > Goals.PUP.waits and left < flat(w.at, to)
					at = if waits then root.Position else V3(w.at.X, root.Position.Y, w.at.Z) + way * Goals.PUP.ahead + V3(way.Z, 0, -way.X) * 3
				end
				pup.hum.WalkSpeed = if away < Goals.PUP.waits then Goals.PUP.quick else 15
				if waits then
					-- (it looks round for you)
					local look = V3(w.at.X, root.Position.Y, w.at.Z)
					if (look - root.Position).Magnitude > 1 then
						root.CFrame = CFrame.lookAt(root.Position, look)
					end
				end
				if pup.tag then
					-- (beside the mound only the mound speaks: the two lay on each other)
					pup.tag.Text = if left < 16 then "" elseif waits then "This way!" else "Friendly"
				end
				pup.hum:MoveTo(at)
				if root.Position.Y < room.layout.floorY - 6 then
					pup.model:PivotTo(CFrame.new(to + V3(3, 3, 0)))
				end
			end
			local _, d = nearest(people(inst), to)
			task.t = if d <= 7 then task.t + dt else math.max(0, task.t - dt)
			if task.t > 0 then
				task.words.Text = string.format("Digging %d%%", math.min(99, task.t / T.digFor * 100))
			end
			if task.t >= T.digFor then
				task.dug += 1
				task.mound.Transparency = 1
				task.words.Text = ""
				if task.dug >= #task.digs then
					X.chest(inst, to, room.layout.floorY, false)
				else
					X.crystals(inst, to, 2, room.layout.floorY)
				end
				X.tell(inst)
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			return if t.over then "Clear the rest of them" else string.format("Follow the pup and dig where it stops: %d of %d", t.dug or 0, #t.digs)
		end,
	}

	-- THE SINGING STONES: step on them in the order they light. Right: no fight at all. Wrong: one
	G.stones = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = {}
			task.pack = small(n, 0.6)
			task.stones = {}
			local want = if inst.rank >= 4 then 4 else 3
			for k, at in spots(room, want, 11) do
				local s = STONES[k]
				part(inst, task, "GoalStone", V3(0.5, 10, 10), CFrame.new(at + V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(86, 84, 92), M.Slate, Enum.PartType.Cylinder)
				local face = part(inst, task, "GoalStone", V3(0.5, 8, 8), CFrame.new(at + V3(0, 0.32, 0)) * CFrame.Angles(0, 0, math.pi / 2), s.color:Lerp(rgb(30, 30, 36), 0.55), M.SmoothPlastic, Enum.PartType.Cylinder)
				local post = part(inst, task, "GoalStone", V3(1.6, 5, 1.6), CFrame.new(at + V3(0, 2.4, 0)) * CFrame.Angles(0, 0.7, 0), s.color:Lerp(rgb(30, 30, 36), 0.5), M.SmoothPlastic)
				label(post, s.name, s.color, 5)
				task.stones[k] = { at = at, face = face, post = post, color = s.color, name = s.name }
			end
			task.order = {}
			local len = math.min(5, 2 + math.ceil(inst.rank / 2) + (room.task.k - 1 > 1 and 1 or 0))
			for i = 1, len do
				local k = math.floor(rollOf(inst, room, i) * #task.stones) + 1
				if task.order[i - 1] == k then
					k = k % #task.stones + 1
				end
				task.order[i] = k
			end
			task.at, task.showAt, task.on = 0, 0, {}
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if task.over then
				return
			end
			if #task.stones < 2 then
				win(inst, room)
				return
			end
			local fight = #alive(room) > 0
			local function shine(s: any, on: boolean)
				s.face.Color = if on then s.color else s.color:Lerp(rgb(30, 30, 36), 0.55)
				s.face.Material = if on then M.Neon else M.SmoothPlastic
				s.post.Color = if on then s.color else s.color:Lerp(rgb(30, 30, 36), 0.5)
				s.post.Material = if on then M.Neon else M.SmoothPlastic
			end
			-- the showing: each lights for a beat, round and round until somebody steps on the first
			local beat, gap = 0.7, 2.6
			local round = #task.order * beat + gap
			local at = (now - (task.showFrom or now)) % round
			task.showFrom = task.showFrom or now
			local show = if fight or task.at > 0 then nil else task.order[math.floor(at / beat) + 1]
			if show and at % beat > beat * 0.8 then
				show = nil
			end
			for k, s in task.stones do
				local on = show == k or (s.till or 0) > now
				if s.on ~= on then
					s.on = on
					shine(s, on)
				end
			end
			if fight then
				return
			end
			for _, w in people(inst) do
				local stand = nil
				for k, s in task.stones do
					if flat(w.at, s.at) <= 5 then
						stand = k
					end
				end
				local was = task.on[w.player]
				task.on[w.player] = stand
				if stand and stand ~= was then
					task.stones[stand].till = now + 0.6
					if task.order[task.at + 1] == stand then
						task.at += 1
						if task.at >= #task.order then
							X.say(inst, "The stones hum together, and the door gives way. Nobody had to draw a blade.", "party")
							win(inst, room)
							return
						end
					else
						task.at = 0
						task.showFrom = now + 1
						task.wrong = (task.wrong or 0) + 1
						pour(inst, room, task.pack, 40 + task.wrong, "Wrong stone. Something heard that.")
						-- (three times wrong: the last of them opens the door from the other side)
						if task.wrong >= 3 then
							lose(inst, room, nil)
						end
					end
					X.tell(inst)
				end
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			if #alive(room) > 0 then
				return "Clear the room" .. (if t.over then "" else ", then try the stones again")
			end
			return if t.at > 0 then string.format("The stones, in order: %d of %d", t.at, #t.order) else "Watch the stones light, then step on them in that order"
		end,
	}

	-- TWO CAPTIVES in each hall and a clock
	G.captives = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = { small(n, 0.8) }
			task.cages, task.freed, task.gone = {}, 0, 0
			for k, at in spots(room, 2, 16) do
				local iron = rgb(92, 88, 96)
				local bars = {}
				table.insert(bars, part(inst, task, "GoalCage", V3(6.4, 0.5, 6.4), CFrame.new(at + V3(0, 0.25, 0)), iron, M.Metal))
				table.insert(bars, part(inst, task, "GoalCage", V3(6.4, 0.5, 6.4), CFrame.new(at + V3(0, 8, 0)), iron, M.Metal))
				for i = 0, 7 do
					local a = i / 8 * math.pi * 2
					table.insert(bars, part(inst, task, "GoalCage", V3(0.35, 7.6, 0.35), CFrame.new(at + V3(math.cos(a) * 2.9, 4, math.sin(a) * 2.9)), iron, M.Metal))
				end
				local r = X.npc(inst, at + V3(0, 3, 0), room.layout.near or at, k + room.index * 2)
				if r then
					r.kind = "captive"
					r.fighter = false
					r.hum.WalkSpeed = 0
					r.model:SetAttribute("Captive", r.model.Name)
				end
				task.cages[k] = { at = at, bars = bars, r = r, t = 0, words = label(bars[2], "Help!", rgb(255, 214, 150), 3) }
			end
		end,
		wake = function(inst: any, room: any, now: number)
			room.task.till = now + T.captiveClock
		end,
		step = function(inst: any, room: any, now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local here = people(inst)
			local left = task.till - now
			for _, c in task.cages do
				if c.done then
					continue
				end
				local _, d = nearest(here, c.at)
				c.t = if d <= 8 then c.t + dt else math.max(0, c.t - dt)
				c.words.Text = if c.t > 0 then string.format("Opening %d%%", math.min(99, c.t / T.freeFor * 100)) else string.format("%ds", math.max(0, left))
				if c.t >= T.freeFor then
					c.done = true
					task.freed += 1
					c.words.Text = ""
					for i, b in c.bars do
						if i > 1 then
							b.Transparency = 1
						end
					end
					if c.r and c.r.model.Parent then
						-- (out the way you came)
						c.r.kind = "freed"
						c.r.hum.WalkSpeed = 18
						local out = room.layout.near or room.layout.center
						c.r.hum:MoveTo(V3(out.X, c.at.Y, out.Z))
						task.delay = task.delay or {}
						table.insert(task.delay, { at = now + 5, r = c.r })
					end
					X.say(inst, if task.freed == 1 then "Thank you. There's another one, quick!" else "Thank you. We know the way out!", "party", c.r and c.r.model.Name)
					X.tell(inst)
				elseif left <= 0 then
					c.done = true
					task.gone += 1
					c.words.Text = ""
					if c.r then
						pcall(Npcs.removeResponder, c.r)
						c.r = nil
					end
				end
			end
			if task.freed + task.gone >= #task.cages then
				if task.gone > 0 then
					lose(inst, room, "The cages drop through the floor. You were too late for some of them.")
				else
					win(inst, room)
				end
			end
			fresh(inst, task, math.floor(left / 5))
		end,
		line = function(_inst: any, room: any, now: number): string
			local t = room.task
			return if t.over then "Clear the rest of them" else string.format("Free the captives: %d of %d (%ds)", t.freed, #t.cages, math.max(0, (t.till or now) - now))
		end,
	}

	-- THE HOARD: piles of it. Every one you take wakes more of them; the door's ring lets you out
	-- with what you have, whenever you have had enough. More piles, a bigger purse at the end
	G.hoard = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			local L = room.layout
			room.waves = { small(n, 0.4) }
			task.more = small(n, 0.32)
			local exit = if L.exitCF then L.exitCF.Position - L.exitCF.LookVector * 13 else L.far or L.center
			task.to = V3(exit.X, L.floorY, exit.Z)
			task.piles, task.taken = {}, 0
			local gold = rgb(236, 184, 74)
			for k, at in spots(room, T.piles, 12) do
				local heap = part(inst, task, "GoalPile", V3(5.4, 1.8, 5.4), CFrame.new(at + V3(0, 0.5, 0)), gold, M.Metal, Enum.PartType.Ball)
				part(inst, task, "GoalPile", V3(2.2, 1.8, 3), CFrame.new(at + V3(2.4, 0.9, 1)) * CFrame.Angles(0, 0.6, 0), rgb(120, 78, 44), M.Wood)
				local gem = part(inst, task, "GoalPile", V3(1.3, 1.3, 1.3), CFrame.new(at + V3(-0.6, 2, 0)) * CFrame.Angles(0.8, 0.4, 0.7), rgb(120, 220, 255), M.Glass, nil, 0.1)
				if k % 2 == 1 then
					lamp(heap, gold, 18, 1)
				end
				task.piles[k] = { at = at, parts = { heap, gem }, words = label(heap, "Treasure", rgb(255, 220, 130), 4), t = 0 }
			end
			task.ring = ring(inst, task, task.to, 7, rgb(120, 230, 150), 0.93)
			task.out = label(task.ring, "", rgb(170, 255, 190), 6)
			task.t = 0
		end,
		step = function(inst: any, room: any, _now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local here = people(inst)
			for k, l in task.piles do
				if l.taken then
					continue
				end
				local w, d = nearest(here, l.at)
				l.t = if d <= 6.5 then l.t + dt else math.max(0, l.t - dt)
				l.words.Text = if l.t > 0 then string.format("Taking %d%%", math.min(99, l.t / T.takeFor * 100)) else "Treasure"
				if l.t >= T.takeFor and w then
					l.taken = true
					l.words.Text = ""
					for _, p in l.parts do
						p.Transparency = 1
						local glow = p:FindFirstChildOfClass("PointLight")
						if glow then
							glow.Enabled = false
						end
					end
					task.taken += 1
					task.ring.Transparency = 0.7
					task.out.Text = "Leave with it"
					-- (each pile wakes more of them than the last)
					pour(inst, room, task.more + (task.taken - 1) * (if inst.rank >= 3 then 2 else 1), 110 + k,
						if task.taken == 1 then "They heard that. Take more, or get to the door?" elseif task.taken == #task.piles then "That's all of it. Run!" else nil)
					X.tell(inst)
				end
			end
			local _, d = nearest(here, task.to)
			task.t = if task.taken > 0 and d <= 7 then task.t + dt else 0
			if task.t >= T.leaveFor then
				local g = inst.goal
				g.piles = (g.piles or 0) + task.taken
				g.pilesOf = (g.pilesOf or 0) + #task.piles
				X.say(inst, if task.taken >= #task.piles then "Every last coin. Shut the door!" else "Enough. The door closes on them.", "party")
				win(inst, room, true)
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			if t.taken == 0 then
				return "Take a pile of treasure"
			elseif t.taken >= #t.piles then
				return "You have it all: get to the door"
			end
			return string.format("%d of %d piles: take more, or leave by the door", t.taken, #t.piles)
		end,
	}

	-- THE SOURCE: one that never moves calls the others, and more come until it falls
	G.source = {
		fill = function(_inst: any, room: any, n: number)
			room.waves = { small(n, 0.55) }
			room.task.more = small(n, 0.22)
		end,
		wake = function(inst: any, room: any, now: number)
			local task = room.task
			-- (far from the door you came by: the way to it is through the others)
			local L = room.layout
			local near = L.near or L.center
			local at, bd = middle(room), 0
			for _, s in L.spawns or {} do
				local d = flat(s, near)
				if d > bd then
					at, bd = V3(s.X, L.floorY or s.Y, s.Z), d
				end
			end
			local big = nil
			for _, k in inst.kinds or {} do
				local d = X.Monsters.DEFS[k]
				if d and (not big or (d.size or 1) > (X.Monsters.DEFS[big].size or 1)) then
					big = k
				end
			end
			local m = X.spawn(inst, room, at, big or X.pack(inst, room, 1, 5)[1], { wave = 0 })
			if not m then
				win(inst, room)
				return
			end
			m.def.aggro = 0
			m.hum.MaxHealth *= 2.2
			m.hum.Health = m.hum.MaxHealth
			m.hum.WalkSpeed = 0
			name(m, "The source", rgb(255, 120, 200))
			task.m, task.at = m, at
			task.next = now + 4
			task.ring = ring(inst, task, at, 9, rgb(255, 90, 180), 0.8)
			-- (its roots, across the floor: which way to it, from the door)
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2 + room.index
				part(inst, task, "GoalRoot", V3(1.1, 0.35, 12), CFrame.new(at + V3(math.cos(a) * 9, 0.15, math.sin(a) * 9)) * CFrame.Angles(0, math.pi / 2 - a, 0), rgb(110, 44, 84), M.Slate)
			end
			X.say(inst, "That big one is calling them. Break through to it!", "danger")
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			local m = task.m
			if task.over or not m then
				return
			end
			if X.hp(m) <= 0 or not m.model.Parent then
				X.crystals(inst, task.at, 2, room.layout.floorY)
				X.say(inst, "It's quiet. The rest of them are running.", "party")
				win(inst, room, true)
				return
			end
			m.lureUntil, m.lureAt = now + 1, posOf(m)
			if now >= task.next then
				task.next = now + T.callEvery
				if #alive(room) <= 5 + #X.standing(inst) * 2 + math.floor(inst.rank / 2) then
					task.calls = (task.calls or 0) + 1
					pour(inst, room, task.more, 130 + task.calls)
					task.ring.Transparency = 0.45
				end
			else
				task.ring.Transparency = math.min(0.8, task.ring.Transparency + 0.03)
			end
			fresh(inst, task, math.floor(X.hp(m) / m.hum.MaxHealth * 10))
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			if t.over or not t.m then
				return "Clear the rest of them"
			end
			return string.format("Bring down the source: %d%% left", math.ceil(math.max(0, X.hp(t.m)) / t.m.hum.MaxHealth * 100))
		end,
	}

	-- THE HEARTSTONE: from the far corner to the door; they go for whoever has it
	G.carry = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			local L = room.layout
			room.waves = { small(n, 0.6) }
			task.more = small(n, 0.4)
			local exit = if L.exitCF then L.exitCF.Position - L.exitCF.LookVector * 13 else L.far or L.center
			task.to = V3(exit.X, L.floorY, exit.Z)
			local at, bd = middle(room), 0
			for _, s in L.spawns or {} do
				local d = flat(s, task.to)
				if d > bd then
					at, bd = V3(s.X, L.floorY, s.Z), d
				end
			end
			part(inst, task, "GoalSocket", V3(5, 1, 5), CFrame.new(task.to + V3(0, 0.5, 0)), rgb(70, 66, 76), M.Slate)
			ring(inst, task, task.to, 7, rgb(255, 120, 150), 0.84)
			local cup = part(inst, task, "GoalSocket", V3(1.6, 2.4, 2.4), CFrame.new(task.to + V3(0, 1.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(180, 150, 90), M.Metal, Enum.PartType.Cylinder)
			label(cup, "Put it here", rgb(255, 170, 190), 5)
			task.stone = part(inst, task, "GoalHeart", V3(2.4, 2.4, 2.4), CFrame.new(at + V3(0, 2, 0)), rgb(255, 84, 120), M.Neon, Enum.PartType.Ball, 0.05)
			lamp(task.stone, rgb(255, 110, 140), 24, 1.6)
			task.words = label(task.stone, "Heartstone", rgb(255, 170, 190), 4)
			task.at = at
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if task.over then
				return
			end
			local here = people(inst)
			local by = task.by
			local has = nil
			for _, w in here do
				if w.player == by then
					has = w
				end
			end
			if by and not has then
				-- (down, or gone: it lies where they fell)
				task.by = nil
				task.stone.Anchored = true
				if task.weld then
					task.weld:Destroy()
					task.weld = nil
				end
				task.stone.CFrame = CFrame.new(task.at + V3(0, 2, 0))
				task.words.Text = "Heartstone"
				X.say(inst, "The heartstone is down! Pick it up.", "danger")
				X.tell(inst)
			elseif not by then
				local w, d = nearest(here, task.at)
				if w and d <= 6 then
					task.by = w.player
					local root = w.player.Character and w.player.Character:FindFirstChild("HumanoidRootPart")
					if root then
						task.stone.CFrame = root.CFrame * CFrame.new(0, 4.6, 0)
						task.stone.Massless = true
						local weld = Instance.new("WeldConstraint")
						weld.Part0, weld.Part1 = task.stone, root
						weld.Parent = task.stone
						task.weld = weld
						task.stone.Anchored = false
					end
					task.words.Text = ""
					if not task.poured then
						task.poured = true
						pour(inst, room, task.more, 50, "They felt it move. They're all coming for whoever has it!")
					end
					X.tell(inst)
				end
			else
				task.at = V3(has.at.X, room.layout.floorY, has.at.Z)
				-- (the nearest three want it back)
				local list = alive(room)
				table.sort(list, function(a: any, b: any): boolean
					return flat(posOf(a), has.at) < flat(posOf(b), has.at)
				end)
				for i = 1, math.min(3, #list) do
					Npcs.provoked = Npcs.provoked or {}
					Npcs.provoked[list[i]] = { player = by, untilT = now + 1.2 }
				end
				if flat(has.at, task.to) <= 7 then
					if task.weld then
						task.weld:Destroy()
						task.weld = nil
					end
					task.stone.Anchored = true
					task.stone.CFrame = CFrame.new(task.to + V3(0, 3.4, 0))
					X.say(inst, "It fits. The door drinks it in and opens, and they scatter.", "party")
					win(inst, room, true)
				end
				fresh(inst, task, math.floor(flat(has.at, task.to) / 20))
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			if t.over then
				return "Clear the rest of them"
			end
			return if t.by then string.format("Carry the heartstone to the door (%d studs)", flat(t.at, t.to)) else "Pick up the heartstone"
		end,
	}

	-- SLEEPERS: the door is open; walk past them, or wake them all
	local function rouse(inst: any, room: any, line: string)
		local task = room.task
		if task.awake then
			return
		end
		task.awake = true
		for _, m in room.monsters or {} do
			if m.napAggro then
				m.def.aggro = m.napAggro
				m.napAggro = nil
				m.lureUntil = nil
				m.leaveBe = nil
				pcall(function()
					m.model:SetAttribute("Asleep", nil)
				end)
			end
		end
		for _, r in task.rings or {} do
			r.Transparency = 1
		end
		X.say(inst, line, "danger")
		X.tell(inst)
	end
	G.sleepers = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			local L = room.layout
			room.waves = {}
			-- (they lie off the straight way through; one or two walk across it, a ring showing how far they see)
			local a = L.near or L.center
			local b = if L.exitCF then L.exitCF.Position else L.far or L.center
			local dir = V3(b.X - a.X, 0, b.Z - a.Z)
			dir = if dir.Magnitude > 1 then dir.Unit else V3(0, 0, -1)
			task.a, task.dir, task.across = a, dir, V3(-dir.Z, 0, dir.X)
			local beds = {}
			for _, s in L.spawns or {} do
				local off = V3(s.X - a.X, 0, s.Z - a.Z)
				if math.abs(off:Dot(task.across)) >= T.wakeNear + 4 and off:Dot(dir) > 26 then
					table.insert(beds, s)
				end
			end
			task.beds = beds
			local count = math.min(#beds, math.max(3, math.floor(n * 0.8 + 0.5)))
			local kinds = X.pack(inst, room, count + 2, 60)
			for i = 1, count do
				local m = X.spawn(inst, room, beds[math.floor((i - 0.5) * #beds / count) + 1], kinds[i], { wave = 1 })
				if m then
					m.napAggro, m.def.aggro = m.def.aggro, 0
					m.nap = true
					m.leaveBe = true -- (the party's own Hunters don't wake it: server/HunterLive/Allies)
					m.model:SetAttribute("Asleep", true)
					label(m.model.PrimaryPart, "z z z", rgb(190, 210, 255), 3 + (m.def.size or 1) * 2)
				end
			end
			task.watch, task.rings = {}, {}
			local len = flat(a, b)
			for k = 1, if inst.rank >= 4 then 2 else 1 do
				local at = a + dir * len * (if k == 1 then 0.45 else 0.75)
				local best, bd = nil, math.huge
				for _, s in L.spawns or {} do
					local d = flat(s, at)
					if d < bd then
						best, bd = s, d
					end
				end
				local m = best and X.spawn(inst, room, best, kinds[count + k], { wave = 1 })
				if m then
					m.napAggro, m.def.aggro = m.def.aggro, 0
					m.hum.WalkSpeed = 7
					m.leaveBe = true
					local r = ring(inst, task, at, T.watchNear, rgb(255, 120, 90), 0.8)
					table.insert(task.rings, r)
					table.insert(task.watch, { m = m, at = at, ring = r, side = if k == 1 then 1 else -1, wide = math.min(L.size.X, L.size.Y) * 0.3 })
					label(m.model.PrimaryPart, "Awake", rgb(255, 170, 140), 3 + (m.def.size or 1) * 2)
				end
			end
			room.wave = 1
			X.door(inst, room)
			X.say(inst, "They're asleep. Keep away from them, and stay out of the red ring.", "party")
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if task.over then
				return
			end
			local here = people(inst)
			if task.awake then
				if #alive(room) == 0 then
					lose(inst, room, nil)
				end
				return
			end
			for _, w in task.watch do
				local m = w.m
				if X.hp(m) <= 0 or not m.model.PrimaryPart then
					continue
				end
				local at = posOf(m)
				local to = w.at + task.across * w.side * w.wide
				if flat(at, to) < 5 or now >= (w.turnAt or math.huge) then
					w.side = -w.side
					w.turnAt = now + w.wide * 2 / 6
				end
				w.turnAt = w.turnAt or now + w.wide * 2 / 6
				m.lureAt, m.lureUntil = X.steer(m, at, to), now + 1
				w.ring.CFrame = CFrame.new(at.X, room.layout.floorY + 0.12, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
				local _, d = nearest(here, at)
				if d <= T.watchNear then
					rouse(inst, room, "It saw you. They're all awake!")
					return
				end
			end
			for _, m in room.monsters or {} do
				if m.nap and m.model.PrimaryPart then
					if X.hp(m) < m.hum.MaxHealth - 0.5 then
						rouse(inst, room, "That woke them. All of them!")
						return
					end
					local _, d = nearest(here, posOf(m))
					if d <= T.wakeNear then
						rouse(inst, room, "You got too close. They're waking up!")
						return
					end
				end
			end
			if across(room, here, now) then
				X.say(inst, "Not one of them stirred.", "party")
				win(inst, room, true)
			end
		end,
		line = function(_inst: any, room: any): string
			return if room.task.awake then "They're awake: clear the room" else "Walk past them to the far door without waking them"
		end,
	}

	-- THE SEAL: stand in the ring until it breaks; they keep coming until then
	G.seal = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = { small(n, 0.5) }
			task.more = small(n, 0.3)
			task.at = middle(room)
			task.r = 13
			task.p = 0
			task.ring = ring(inst, task, task.at, task.r, rgb(120, 200, 255), 0.7)
			local glyph = part(inst, task, "GoalSeal", V3(3, 8, 3), CFrame.new(task.at + V3(0, 7, 0)) * CFrame.Angles(0.6, 0.78, 0), rgb(120, 200, 255), M.Glass, nil, 0.25)
			lamp(glyph, rgb(120, 200, 255), 30, 1.4)
			task.glyph = glyph
			task.words = label(glyph, "The seal", rgb(170, 220, 255), 7)
		end,
		step = function(inst: any, room: any, now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local inside = 0
			for _, w in people(inst) do
				if flat(w.at, task.at) <= task.r then
					inside += 1
				end
			end
			local need = T.sealFor(inst.rank)
			task.p = if inside > 0 then math.min(1, task.p + dt / need * (1 + 0.2 * (inside - 1))) else math.max(0, task.p - dt / need * 0.4)
			task.words.Text = string.format("%d%%", task.p * 100)
			task.ring.Color = rgb(120, 200, 255):Lerp(rgb(255, 230, 140), task.p)
			if inside ~= task.seen then
				task.seen = inside
				task.ring.Transparency = if inside > 0 then 0.55 else 0.78
			end
			if task.p > 0 and now >= (task.nextPour or now + 7) then
				task.nextPour = now + math.max(6, 10 - inst.rank * 0.5)
				if #alive(room) <= 4 + #X.standing(inst) * 2 then
					task.pours = (task.pours or 0) + 1
					pour(inst, room, task.more, 70 + task.pours, if task.pours == 1 then "They know what the seal is for. Hold your ground!" else nil)
				end
			end
			task.nextPour = task.nextPour or now + 7
			fresh(inst, task, math.floor(task.p * 10))
			if task.p >= 1 then
				X.say(inst, "The seal cracks. The light takes the rest of them.", "party")
				win(inst, room, true)
			end
		end,
		line = function(_inst: any, room: any): string
			return string.format("Hold the ring until the seal breaks: %d%%", (room.task.p or 0) * 100)
		end,
	}

	-- THE HUNT: a named beast that keeps its wounds from room to room
	G.hunt = {
		fill = function(inst: any, room: any, n: number)
			room.waves = { small(n, 0.5) }
		end,
		wake = function(inst: any, room: any, now: number)
			local task = room.task
			local g = inst.goal
			if not g.beast then
				local kind, hp = nil, 0
				for _, k in inst.kinds or {} do
					local d = X.Monsters.DEFS[k]
					if d and d.rank <= inst.rank and d.hp > hp then
						kind, hp = k, d.hp
					end
				end
				g.beast = { kind = kind, name = BEASTS[inst.id % #BEASTS + 1], share = 1, affix = X.affixes(inst)[inst.id % #X.affixes(inst) + 1] }
			end
			local b = g.beast
			local m = X.spawn(inst, room, spots(room, 1)[1] or middle(room), b.kind or X.pack(inst, room, 1, 5)[1], { wave = 0 })
			if not m then
				win(inst, room)
				return
			end
			X.elite(inst, m, b.affix)
			m.hum.MaxHealth *= 1.5
			m.hum.Health = m.hum.MaxHealth * b.share
			name(m, b.name, rgb(255, 170, 110))
			task.m = m
			task.stop = 1 - task.k / task.of
			X.say(inst, if task.k == 1 then b.name .. " is in here. Bring it down." elseif task.k == task.of then b.name .. " has nowhere left to run." else "There it is, licking its wounds.", "danger")
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			local m, b = task.m, inst.goal.beast
			if task.over or not m then
				return
			end
			if task.ran then
				if now >= task.ran then
					Npcs.removeMonster(m)
					local i = table.find(room.monsters, m)
					if i then
						table.remove(room.monsters, i)
					end
					win(inst, room)
				end
				return
			end
			local share = X.hp(m) / m.hum.MaxHealth
			if share <= 0 then
				b.share, b.dead = 0, true
				win(inst, room)
				return
			end
			if share <= task.stop and task.k < task.of then
				b.share = math.max(0.15, share)
				task.ran = now + 2.2
				m.inertUntil = now + 10
				m.hum.WalkSpeed = 34
				local L = room.layout
				m.lureAt, m.lureUntil = (if L.exitCF then L.exitCF.Position else L.far or L.center), now + 10
				X.say(inst, b.name .. " breaks away, bleeding. It's gone further in.", "danger")
				X.tell(inst)
			end
		end,
		line = function(inst: any, room: any): string
			local t = room.task
			local who = inst.goal.beast and inst.goal.beast.name or "the beast"
			return if t.over then "Clear the rest, then follow " .. who else (if t.k < t.of then "Wound " .. who .. " (it will run)" else "Finish " .. who)
		end,
	}

	-- TWO PACKS AT WAR: whichever you strike first is the one you fight; the other owes you
	G.feud = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = {}
			room.wave = 1
			local each = math.max(3, math.floor(n * 0.6 + 0.5))
			local mine = X.pack(inst, room, each, 80)
			local fam = X.Monsters.DEFS[mine[1] or ""] and X.Monsters.DEFS[mine[1]].family
			-- (the others: this place's other people, or whoever else comes at this rank)
			local other = {}
			for _, src in { inst.kinds or {}, X.Monsters.KINDS[inst.rank] or {} } do
				for _, k in src do
					local d = X.Monsters.DEFS[k]
					if d and d.family ~= fam and d.rank >= inst.rank - 1 and d.beh ~= "healer" and d.beh ~= "summoner" then
						table.insert(other, k)
					end
				end
				if #other > 0 then
					break
				end
			end
			local theirs = other[math.floor(rollOf(inst, room, 9) * #other) + 1]
			local fam2 = theirs and X.Monsters.DEFS[theirs].family
			local kin = {}
			for _, k in other do
				if X.Monsters.DEFS[k].family == fam2 then
					table.insert(kin, k)
				end
			end
			for i, k in mine do
				if X.Monsters.DEFS[k] and X.Monsters.DEFS[k].family == fam2 then
					mine[i] = mine[1]
				end
			end
			task.sides = { {}, {} }
			task.names = { X.family(fam), X.family(fam2) }
			task.colors = { rgb(255, 150, 110), rgb(130, 190, 255) }
			local list = table.clone(room.layout.spawns or {})
			local c = room.layout.center
			table.sort(list, function(a: Vector3, b: Vector3): boolean
				return a.X - c.X < b.X - c.X
			end)
			for s = 1, 2 do
				for i = 1, each do
					local at = if s == 1 then list[math.min(#list, i)] else list[math.max(1, #list - i + 1)]
					local m = X.spawn(inst, room, at, if s == 1 then mine[i] else kin[(i - 1) % math.max(1, #kin) + 1], { wave = 1 })
					if m then
						m.side = s
						m.leaveBe = true
						-- (their quarrel first: they don't look at a Hunter until one takes a side)
						m.only = function()
							return task.foe == m.side
						end
						local hl = Instance.new("Highlight")
						hl.FillTransparency = 1
						hl.OutlineColor = task.colors[s]
						hl.OutlineTransparency = 0.35
						hl.DepthMode = Enum.HighlightDepthMode.Occluded
						hl.Parent = m.model
						table.insert(task.sides[s], m)
					end
				end
			end
			X.say(inst, "They're at each other's throats. Strike one side and the other leaves you be.", "party")
		end,
		wake = function(_inst: any, room: any, now: number)
			room.task.till = now + T.feudClock
		end,
		step = function(inst: any, room: any, now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local left = { {}, {} }
			for s = 1, 2 do
				for _, m in task.sides[s] do
					-- (down before a side was taken: their quarrel never kills, so a Hunter did that)
					if not task.foe and X.hp(m) <= 0 then
						task.foe = s
						X.say(inst, "You've picked your side: " .. task.names[s] .. " are the enemy now.", "danger")
						X.tell(inst)
					end
					if X.hp(m) > 0 and m.model.PrimaryPart then
						table.insert(left[s], m)
						-- (struck by a Hunter: more than the quarrel took from it)
						local want = m.feudHp or m.hum.MaxHealth
						if not task.foe and X.hp(m) < want - 0.5 then
							task.foe = s
							X.say(inst, "You've picked your side: " .. task.names[s] .. " are the enemy now.", "danger")
							X.tell(inst)
						end
					end
				end
			end
			if not task.foe and now >= task.till then
				task.foe = if #left[1] >= #left[2] then 1 else 2
				X.say(inst, "They've noticed you. " .. task.names[task.foe] .. " come at you first.", "danger")
				X.tell(inst)
			end
			for s = 1, 2 do
				for _, m in left[s] do
					m.leaveBe = task.foe ~= s
				end
			end
			-- their fight: each goes for the nearest of the others, and both wear down (never past a quarter)
			for s = 1, 2 do
				for _, m in left[s] do
					if task.foe == s then
						local w, d = nearest(people(inst), posOf(m))
						if w and d < 40 then
							m.feudHp = X.hp(m)
							continue -- (it has a Hunter to deal with)
						end
					end
					local e, ed = nil, math.huge
					for _, o in left[3 - s] do
						local d = flat(posOf(o), posOf(m))
						if d < ed then
							e, ed = o, d
						end
					end
					if e then
						m.lureAt = if ed > 7 then X.steer(m, posOf(m), posOf(e)) else posOf(m)
						m.lureUntil = now + 0.8
						if ed <= 10 then
							local hp = X.hp(e)
							local floor = e.hum.MaxHealth * 0.25
							if hp > floor then
								e.hum.Health = math.max(floor, hp - e.hum.MaxHealth * 0.035 * dt)
							end
							if now >= (m.nextClash or 0) then
								m.nextClash = now + 0.9 + rollOf(inst, room, math.floor(now)) * 0.5
								local p, q = posOf(m), posOf(e)
								X.fx("hit", { from = { p.X, p.Y, p.Z }, to = { q.X, q.Y, q.Z }, rank = m.rank, kind = m.kind })
							end
						end
					end
				end
			end
			for s = 1, 2 do
				for _, m in left[s] do
					m.feudHp = X.hp(m)
				end
			end
			if task.foe and #left[task.foe] == 0 then
				local friend = 3 - task.foe
				if #left[friend] == 0 then
					win(inst, room)
				elseif inst.rank >= 5 and not task.turned then
					task.turned = true
					task.foe = friend
					X.say(inst, "So much for thanks. Now " .. task.names[friend] .. " want you gone too.", "danger")
					X.tell(inst)
				else
					local p = middle(room)
					X.chest(inst, p, room.layout.floorY, false)
					X.say(inst, "They leave what they were fighting over, and go.", "party")
					win(inst, room, true)
				end
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			return if t.over then "Clear the rest of them" elseif t.foe then "Bring down " .. t.names[t.foe] else "Strike one side, or let them wear each other down"
		end,
	}

	-- A HURT SCOUT who walks with you from their first hall to the last one of the goal
	G.escort = {
		fill = function(inst: any, room: any, n: number)
			room.waves = { small(n, 0.85) }
			local g = inst.goal
			if g.scout or g.scoutLost then
				return
			end
			local L = room.layout
			local at = L.near or L.center
			local r = X.npc(inst, V3(at.X + 6, L.floorY + 3, at.Z) + (if L.exitCF then L.exitCF.LookVector * 8 else V3(0, 0, -8)), L.center, 11 + inst.id)
			if not r then
				return
			end
			r.fighter = false
			r.dungeon = inst.id
			r.rank = inst.rank
			r.hum.MaxHealth = X.allyHp(inst) * 0.8
			r.hum.Health = r.hum.MaxHealth
			r.hum.WalkSpeed = 15
			g.scout = { r = r, name = SCOUTS[inst.id % #SCOUTS + 1], t = 0 }
			r.model.Name = g.scout.name
			r.falls = { name = g.scout.name } -- (knocked down, not killed: server/HunterLive/Allies hurt)
			g.scout.words = label(r.model.PrimaryPart, g.scout.name, rgb(150, 240, 170), 4)
			X.say(inst, "My leg's bad, but I can walk. Get me as far as the last door?", "party", g.scout.name)
		end,
		step = function(inst: any, room: any)
			local task = room.task
			local g = inst.goal
			if not task.over and (#alive(room) == 0 or g.scoutLost) then
				if g.scoutLost then
					lose(inst, room, nil)
				elseif not g.scout.down then
					win(inst, room)
				end
			end
		end,
		line = function(inst: any): string
			local s = inst.goal.scout
			if not s then
				return "Clear the room"
			end
			return if s.down then string.format("%s is down: stand by them (%ds)", s.name, math.max(0, s.left or 0)) else string.format("Keep %s alive and clear the room (%d%%)", s.name, s.hp or 100)
		end,
	}

	-- THE FALLING FLOOR: it goes from the door behind you to the one in front
	G.fall = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			local L = room.layout
			room.waves = { small(n, 0.3) }
			local a = L.near or L.center
			local b = if L.exitCF then L.exitCF.Position else L.far or L.center
			task.a = V3(a.X, L.floorY, a.Z)
			local d = V3(b.X - a.X, 0, b.Z - a.Z)
			task.len = d.Magnitude
			task.dir = d.Unit
			task.wide = if math.abs(task.dir.Z) > math.abs(task.dir.X) then L.size.X else L.size.Y
			task.speed = 5.5 + inst.rank * 0.5
			task.pit = part(inst, task, "GoalPit", V3(task.wide, 0.3, 1), CFrame.new(task.a + V3(0, 0.1, 0)), rgb(16, 12, 18), M.Slate, nil, 0.05)
			task.edge = part(inst, task, "GoalPit", V3(task.wide, 0.7, 1.6), CFrame.new(task.a + V3(0, 0.2, 0)), rgb(255, 120, 60), M.Neon, nil, 0.25)
			X.door(inst, room)
			X.say(inst, "The floor's going! Run for the far door!", "danger")
		end,
		wake = function(_inst: any, room: any, now: number)
			room.task.from = now + 3.5
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if task.over then
				return
			end
			local front = math.clamp((now - task.from) * task.speed, 0, task.len)
			local look = CFrame.lookAt(task.a, task.a + task.dir)
			if front > 1 then
				task.pit.Size = V3(task.wide, 0.3, front)
				task.pit.CFrame = look * CFrame.new(0, 0.1, -front / 2)
				task.edge.CFrame = look * CFrame.new(0, 0.2, -front)
			end
			-- (what stands on ground that has gone: a monster is lost with it)
			if front > 4 and now >= (task.nextBite or 0) then
				task.nextBite = now + 1.4
				-- (whoever it has got ahead of is thrown out in front of it, bruised: falling never kills, DungeonFall)
				for _, w in people(inst) do
					local off = w.at - task.a
					if off:Dot(task.dir) < front - 2 and not X.beyond(room.layout, w.at) then
						local along = math.min(task.len - 3, front + 12)
						local side = off - task.dir * off:Dot(task.dir)
						X.lift(inst, w.player, task.a + task.dir * along + V3(side.X, 0, side.Z) * 0.5)
					end
				end
				for _, m in alive(room) do
					local off = posOf(m) - task.a
					if off:Dot(task.dir) < front - 3 then
						m.summoned = true
						m.hum.Health = 0
					end
				end
			end
			local here = people(inst)
			if across(room, here, now) then
				win(inst, room, true)
			elseif front >= task.len then
				lose(inst, room, "The last of the floor goes. You land hard, but you land.")
				room.waves = {}
				for _, m in alive(room) do
					m.summoned = true
					m.hum.Health = 0
				end
			end
			fresh(inst, task, math.floor(front / math.max(1, task.len) * 5))
		end,
		line = function(_inst: any, room: any): string
			return if room.task.over then "Go on" else "Run! Stay ahead of the falling floor"
		end,
	}

	-- SOMETHING FOLLOWS: it comes in after you, sooner each time; it can't be hurt; be gone
	G.follower = {
		fill = function(inst: any, room: any, n: number)
			room.waves = { small(n, 0.7) }
		end,
		wake = function(inst: any, room: any, now: number)
			room.task.comes = now + math.max(9, 24 - room.task.k * 3)
			if room.task.k == 1 then
				X.say(inst, "Listen. Something heavy is coming the way we came.", "danger")
			end
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if not task.m and not task.over and now >= task.comes then
				local g = inst.goal
				if not g.shape then
					local kind, big = nil, 0
					for _, k in inst.kinds or {} do
						local d = X.Monsters.DEFS[k]
						if d and (d.size or 1) > big then
							kind, big = k, d.size or 1
						end
					end
					g.shape = kind
				end
				local L = room.layout
				local at = L.near or L.center
				local m = X.spawn(inst, room, V3(at.X, L.floorY, at.Z), g.shape, { wave = 0 })
				if m then
					-- (its own: the room doesn't wait for it, and nothing it takes counts)
					table.remove(room.monsters, table.find(room.monsters, m))
					room.total = math.max(0, (room.total or 1) - 1)
					m.inertUntil = math.huge
					m.leaveBe = true
					m.def.aggro = 600
					m.def.dmg *= 2
					m.hum.WalkSpeed = 8 + inst.rank * 0.8
					pcall(function()
						m.model:ScaleTo(1.45)
						for _, p in m.model:GetDescendants() do
							if p:IsA("BasePart") and p.Transparency < 1 then
								p.Color = p.Color:Lerp(rgb(12, 10, 18), 0.85)
							end
						end
						local hl = Instance.new("Highlight")
						hl.FillTransparency = 1
						hl.OutlineColor = rgb(170, 90, 255)
						hl.OutlineTransparency = 0.2
						hl.DepthMode = Enum.HighlightDepthMode.Occluded
						hl.Parent = m.model
					end)
					name(m, "Can't be hurt", rgb(200, 150, 255))
					task.m = m
					X.say(inst, "It's here. Nothing hurts it. Clear the hall and get the door shut behind you!", "danger")
					X.tell(inst)
				else
					task.comes = math.huge
				end
			end
			if not task.over and #alive(room) == 0 and (room.wave or 1) >= #(room.waves or {}) then
				win(inst, room)
			end
		end,
		line = function(_inst: any, room: any, now: number): string
			local t = room.task
			return if t.m then "Keep away from it, clear the hall and go" else string.format("Clear the hall before it gets here (%ds)", math.max(0, (t.comes or now) - now))
		end,
	}

	-- THE WARD STONE: wave after wave comes for it
	G.siege = {
		fill = function(inst: any, room: any, n: number)
			local task = room.task
			room.waves = { small(n, 0.6) }
			task.more = small(n, 0.55)
			task.at = middle(room)
			task.hp, task.w, task.of3 = 100, 1, 3
			part(inst, task, "GoalWard", V3(8, 1, 8), CFrame.new(task.at + V3(0, 0.5, 0)) * CFrame.Angles(0, 0.4, 0), rgb(96, 94, 104), M.Slate)
			task.stone = part(inst, task, "GoalWard", V3(3.4, 11, 2.6), CFrame.new(task.at + V3(0, 6, 0)) * CFrame.Angles(0.04, 0.4, 0.05), rgb(150, 156, 176), M.Slate)
			local rune = part(inst, task, "GoalWard", V3(1.4, 6, 2.9), CFrame.new(task.at + V3(0, 6.6, 0)) * CFrame.Angles(0.04, 0.4, 0.05), rgb(120, 230, 210), M.Neon, nil, 0.1)
			lamp(rune, rgb(120, 230, 210), 36, 1.7)
			task.rune = rune
			ring(inst, task, task.at, 10, rgb(120, 230, 210), 0.85)
			task.words = label(task.stone, "Ward stone 100%", rgb(170, 245, 230), 8)
		end,
		wake = function(inst: any, room: any, now: number)
			room.task.nextWave = now + 16
			X.say(inst, "That stone is all that keeps this hall shut. They want it broken. Three waves: hold them off it!", "danger")
		end,
		step = function(inst: any, room: any, now: number, dt: number)
			local task = room.task
			if task.over then
				return
			end
			local list = alive(room)
			if task.w < task.of3 and (now >= task.nextWave or #list <= 1) then
				task.w += 1
				task.nextWave = now + 16
				pour(inst, room, task.more, 90 + task.w, if task.w == task.of3 then "The last of them, and the biggest push yet!" else "Here they come again!")
				if task.w == task.of3 then
					local all = alive(room)
					local cap = all[#all]
					if cap then
						X.elite(inst, cap, X.affixes(inst)[room.index % #X.affixes(inst) + 1])
					end
				end
				X.tell(inst)
			end
			local here = people(inst)
			for _, m in list do
				local p = posOf(m)
				local _, d = nearest(here, p)
				local s = flat(p, task.at)
				if d > 20 and s > 8 then
					m.lureAt, m.lureUntil = X.steer(m, p, task.at), now + 0.8
				end
				if s <= 11 and d > 8 then
					task.hp = math.max(0, task.hp - dt * 1.6)
					if now >= (m.nextClash or 0) then
						m.nextClash = now + 1.1
						X.fx("hit", { from = { p.X, p.Y, p.Z }, to = { task.at.X, p.Y + 1, task.at.Z }, rank = m.rank, kind = m.kind })
					end
				end
			end
			task.words.Text = string.format("Ward stone %d%%", task.hp)
			fresh(inst, task, math.floor(task.hp / 10) * 10 + task.w)
			if task.hp <= 0 then
				task.rune.Transparency = 1
				task.stone.Size = V3(3.4, 4, 2.6)
				task.stone.CFrame = CFrame.new(task.at + V3(0, 2, 0)) * CFrame.Angles(0.3, 0.4, 0)
				task.words.Text = "Broken"
				for i, m in alive(room) do
					if i <= 2 then
						X.elite(inst, m, X.affixes(inst)[(room.index + i) % #X.affixes(inst) + 1])
					end
				end
				lose(inst, room, "The stone breaks, and they're stronger for it. Finish them!")
			elseif task.w >= task.of3 and #list == 0 then
				X.say(inst, "It held. So did you.", "party")
				win(inst, room)
			end
		end,
		line = function(_inst: any, room: any): string
			local t = room.task
			return if t.over then "Clear the rest of them" else string.format("Keep them off the ward stone: wave %d of %d (%d%%)", t.w, t.of3, t.hp)
		end,
	}

	-- IT HUNTS YOU: the boss comes early, and what you take off it here it doesn't have at the end
	G.stalker = {
		fill = function(inst: any, room: any, n: number)
			room.waves = { small(n, 0.65) }
		end,
		wake = function(inst: any, room: any, now: number)
			room.task.comes = now + 7
			if room.task.k == 1 then
				X.say(inst, "Hear that? It isn't waiting for us at the end.", "danger")
			end
		end,
		step = function(inst: any, room: any, now: number)
			local task = room.task
			if task.over then
				return
			end
			local m = task.m
			if not m then
				if now >= task.comes then
					local kind, scale, words = X.bossBody(inst)
					m = X.spawn(inst, room, X.far(inst, room, 1)[1] or middle(room), kind, { wave = 0 })
					if not m then
						win(inst, room)
						return
					end
					m.hum.MaxHealth *= 2 + inst.rank * 0.5
					m.hum.Health = m.hum.MaxHealth
					m.def.dmg *= 1.3
					m.def.aggro = 500
					pcall(function()
						m.model:ScaleTo(scale * 0.8)
					end)
					name(m, words, rgb(255, 120, 110))
					task.m, task.till = m, now + T.stalkFor
					X.say(inst, words .. " comes out of the dark. Hurt it and it'll run!", "danger")
					X.tell(inst)
				end
				return
			end
			local share = X.hp(m) / m.hum.MaxHealth
			if share <= 0.5 or now >= task.till then
				local p = posOf(m)
				X.fx("kill", { at = { p.X, p.Y, p.Z }, rank = m.rank, kind = m.kind })
				local i = table.find(room.monsters, m)
				if i then
					table.remove(room.monsters, i)
				end
				Npcs.removeMonster(m)
				if share <= 0.5 then
					inst.goal.cut = math.min(0.21, (inst.goal.cut or 0) + T.cut)
					X.say(inst, "It's hurt, and it's gone. It'll carry that to the end.", "party")
					win(inst, room)
				else
					lose(inst, room, "It slips away without a scratch worth the name.")
				end
			end
			fresh(inst, task, math.floor(share * 10))
		end,
		line = function(_inst: any, room: any, now: number): string
			local t = room.task
			return if t.over then "Clear the rest of them" elseif t.m then string.format("Drive it off before it slips away (%ds)", math.max(0, (t.till or now) - now)) else "Clear the room, and watch the dark"
		end,
	}
	H.G = G

	-- ── what Dungeon.luau calls ────────────────────────────────────────────────────────────
	local function of(room: any): any
		return room and room.task and G[room.task.id]
	end
	local function guard(inst: any, room: any, what: string, fn: any, ...): any
		local ok, res = pcall(fn, ...)
		if not ok then
			-- (a goal that breaks never holds a room shut: the hall is fought as it always was)
			warn("[Dungeon] the goal " .. room.task.id .. " (" .. what .. "): " .. tostring(res))
			room.task.over, room.task.broken = true, true
			return nil
		end
		return res
	end
	function H.fill(inst: any, room: any, n: number)
		local g = of(room)
		if g and g.fill then
			guard(inst, room, "fill", g.fill, inst, room, n)
			if room.task.broken and #room.waves == 0 and #(room.monsters or {}) == 0 then
				room.waves = { n }
			end
		end
	end
	function H.wake(inst: any, room: any, now: number)
		local g = of(room)
		if g and g.wake and not room.task.broken then
			guard(inst, room, "wake", g.wake, inst, room, now)
		end
	end
	function H.step(inst: any, room: any, now: number, dt: number)
		local g = of(room)
		if g and not room.task.broken then
			guard(inst, room, "step", g.step, inst, room, now, dt)
		end
	end
	-- (the escort walks between rooms too; whoever was freed is gone after a moment)
	function H.tick(inst: any, now: number, dt: number)
		local g = inst.goal
		if not g then
			return
		end
		for _, room in inst.rooms do
			local list = room.task and room.task.delay
			if list and list[1] and now >= list[1].at then
				pcall(Npcs.removeResponder, table.remove(list, 1).r)
			end
		end
		local s = g.scout
		if not s then
			return
		end
		local r = s.r
		local root = r.model and r.model.Parent and r.model.PrimaryPart
		local function gone(line: string?)
			g.scout, g.scoutLost = nil, line ~= nil
			if line then
				X.say(inst, line, "danger")
			end
			pcall(Npcs.removeResponder, r)
			X.tell(inst)
		end
		if not root or r.hum.Health <= 0 then
			gone(s.name .. " is gone.")
			return
		end
		local here = people(inst)
		s.hp = math.floor(r.hum.Health / r.hum.MaxHealth * 100 + 0.5)
		if r.knocked then
			s.down = true
			s.left = 30 - (now - r.knocked)
			local _, d = nearest(here, root.Position)
			s.t = if d <= 8 then s.t + dt else 0
			s.words.Text = if s.t > 0 then string.format("Helping %d%%", math.min(99, s.t / T.liftFor * 100)) else string.format("Down %ds", math.max(0, s.left))
			if s.t >= T.liftFor then
				r.knocked = nil
				r.hum.PlatformStand = false
				r.hum.Health = r.hum.MaxHealth * 0.5
				r.hum.WalkSpeed = 15
				local Downed: any = require(script.Parent:WaitForChild("Downed"))
				Downed.drop(r)
				Downed.raise(r.model)
				pcall(function()
					r.model:SetAttribute("Knocked", nil)
				end)
				s.down, s.t = nil, 0
				s.words.Text = s.name
				X.say(inst, "I'm all right. Keep going.", "party", s.name)
				X.tell(inst)
			elseif s.left <= 0 then
				gone(s.name .. " couldn't be saved. The others take them back out.")
			end
			return
		end
		s.down, s.t = nil, 0 -- (up by a held button too: server/HunterLive/Downed)
		if s.words.Text ~= s.name then
			s.words.Text = s.name
		end
		if g.done >= g.of then
			X.say(inst, "This is far enough. Thank you. Go and finish it.", "party", s.name)
			gone(nil)
			return
		end
		if now >= (s.nextMove or 0) then
			s.nextMove = now + 0.35
			local w, d = nearest(here, root.Position)
			if w then
				if d > 90 then
					-- (left behind by a stair or a drop: they catch up)
					r.model:PivotTo(CFrame.new(w.at + V3(3, 1, 3)))
				elseif d > 9 then
					local dir = V3(w.at.X - root.Position.X, 0, w.at.Z - root.Position.Z).Unit
					r.hum:MoveTo(w.at - dir * 6)
				else
					r.hum:MoveTo(root.Position)
				end
			end
		end
	end
	function H.holds(room: any): boolean
		return room.task ~= nil and G[room.task.id] ~= nil and not room.task.over
	end
	-- (nobody has to strike anything for these to go well: the unstuck safety leaves them alone)
	function H.quiet(room: any): boolean
		local t = room.task
		return t ~= nil and not t.over and ((t.id == "sleepers" and not t.awake) or t.id == "fall" or t.id == "feud" and not t.foe)
	end
	function H.cleared(inst: any, room: any)
		local task = room.task
		if not task then
			return
		end
		local g = inst.goal
		g.done += 1
		if task.won == false then
			g.lost += 1
		end
		if task.id == "follower" and task.m then
			pcall(Npcs.removeMonster, task.m)
			task.m = nil
		end
		if task.id == "pup" and task.pup then
			pcall(function()
				task.pup.model:Destroy()
			end)
		end
		for _, p in task.things or {} do
			if p.Name ~= "GoalFlame" and p.Name ~= "GoalLamp" then
				pcall(function()
					p:Destroy()
				end)
			end
		end
		-- THE GOAL'S OWN REWARD, at the end of its last hall: more of it the more of it went well
		if g.done >= g.of and not g.paid then
			g.paid = true
			local well = g.of - g.lost
			g.won = well * 2 >= g.of and not g.scoutLost
			local L = room.layout
			if g.won then
				-- (by what it asked: Scaling.GOAL)
				local pay = X.Scaling.GOAL
				local effort = pay.effort[g.id] or 1
				if g.pilesOf then
					effort *= 0.4 + 0.8 * (g.piles or 0) / math.max(1, g.pilesOf) -- (the hoard: by what you took)
				end
				X.chest(inst, (L.center or middle(room)) + V3(8, 0, 0), L.floorY, g.lost == 0 and inst.rank >= 3 and effort >= pay.big)
				X.crystals(inst, L.center + V3(0, 0, 8), math.max(1, math.floor(pay.crystals * effort * (if g.lost == 0 then 1 else 0.5) + 0.5)), L.floorY)
				X.say(inst, Goals.DEFS[g.id].name .. ": done." .. (if g.lost == 0 then " Not a step wrong." else ""), "party")
			end
		end
	end
	function H.line(inst: any, room: any, now: number): string?
		local g = of(room)
		if not g or room.task.broken then
			return nil
		end
		local ok, words = pcall(g.line, inst, room, now)
		return if ok and type(words) == "string" then words else nil
	end
	function H.bossCut(inst: any): number
		return (inst.goal and inst.goal.cut) or 0
	end
	function H.stop(inst: any)
		local g = inst.goal
		if g and g.scout then
			pcall(Npcs.removeResponder, g.scout.r)
			g.scout = nil
		end
		for _, room in inst.rooms do
			local t = room.task
			if t then
				for _, c in t.cages or {} do
					if c.r then
						pcall(Npcs.removeResponder, c.r)
					end
				end
				if t.pup then
					pcall(function()
						t.pup.model:Destroy()
					end)
				end
			end
		end
	end
	return H
end

return Goals
