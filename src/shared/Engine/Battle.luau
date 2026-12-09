--[[
	BATTLES (v0.16): turn-based fights against big bosses, alone or with friends.

	An event choice with `battle = "<boss id>"` (pack.bosses) starts one instead of a one-tap
	clash. The boss has Health, phases, and a move it shows one turn ahead: what it's about to
	do, how hard, and to whom. Every fighter picks an action each turn:

	  strike   fight with one of your ways of fighting (Overpower, Outpace, Outthink...).
	           If the boss's move is aimed at you, it's a clash: win it and your blow lands and
	           theirs doesn't; lose it and you take the move. If it's aimed at someone else,
	           your blow lands unopposed (a little lighter).
	  guard    take less than half of what's aimed at you, and your next strike is steadier
	  recover  patch yourself up (twice a battle); if the move is aimed at you, you still take it
	  flee     get out (with a parting blow if it was aimed at you). Your friends fight on.

	When everyone still standing has chosen, the turn resolves. Hurt the boss enough and it
	changes (phases: harder hits, new moves). Bring it to nothing and every fighter still in
	gets the choice's `win`; fall, and you fall; flee, and you get the choice's `fled` (or a
	small default). Damage is real Health: the City's lethality and your toughness apply, and
	a fighter brought to nothing dies, with the boss as the cause.

	State lives on the host's life (life.battle); friends who join carry life.battleWith =
	the host's life id. The engine takes the fighters' lives as a map { [lifeId] = life }.
		Battle.begin(sim, life, bossId, origin)       origin = { eventId, choice, art, title }
		Battle.join(sim, hostLife, life)
		Battle.act(sim, hostLife, lives, key, action, approach)  -> report? (when the turn resolved)
		Battle.resolve(sim, hostLife, lives)           force the turn (missing choices guard)
		Battle.view(sim, hostLife, lives, viewerKey)

	(v0.19) ALLIES: the host's party members who came into the boss room (Engine/Party.luau)
	fight beside the players as allies (b.allies). They act on their own every turn, after the
	players and before the boss: a Healer patches up whoever is worst off, a Tanker plants a
	shield (and may take a blow aimed at one of you), everyone else strikes, by their rank and
	class. The boss can go for them too. An ally brought to nothing goes down; when the fight
	ends, Party.afterBattle says what that cost (hurt, or worse) and pays their shares. Every
	ally move is in the battle log, and allies are in the view's fighters (ally = true).

	RAID MODE (pack.raid = { auto = true }): for a game where a Hunter doesn't pick a way of
	fighting every turn. You GO IN, and the fight plays itself: each turn every fighter does the
	sensible thing (Battle.pick: the way of fighting with the best odds, a brace against a heavy
	blow there's little chance of stopping), and the turns run on until a CHECKPOINT, where the
	fight waits for you: at the start, when a stage is cleared, when a boss changes (a new
	phase), and when you are badly hurt.
	At a checkpoint a fighter can only `push` on, drink a potion (`recover`: free there, it costs
	no turn) or pull out (`flee`). The older actions still work (strike and guard mean push).

	A raid is a run of STAGES (origin.stages = { { boss = id, kind = "halls" | "break" | "boss",
	name? }, ... }): the Gate's halls (a pack of its monsters, with its own Health), then the
	boss room. Clearing a stage lets the party catch its breath (a little Health back) and
	brings on the next; the fight is won when the last stage falls. A stage's `name` stands in
	for its def's (the Gate's own monsters under the halls' numbers).

	The view then also carries: auto = true, stage = { index, count, kind, name, title },
	stages = { { kind, name, cleared } }, played = { seq, turns = { turn... } } (every turn played
	since the last checkpoint, each with stage, bossHp, bossMaxHp, hp = { [key] = Health },
	allies = { { key, name, did, amount, to } } and lines = { { text, tone } }),
	checkpoint = { reason = "start" | "stage" | "phase" | "hurt" | "turns", text }, threat = { level 1..5,
	word, line }, and options = push / recover / flee.
]]

local Effects = require(script.Parent.Effects)
local Rng = require(script.Parent.Rng)
local Party = require(script.Parent.Party)

local Battle = {}

local MAX_FIGHTERS = 4
local RECOVERS = 2
local LOG_KEEP = 14

-- (v0.17) the status a way of fighting leaves behind, for the screen's effects
local STATUSES = { burn = true, bleed = true, tremor = true, rupture = true, sinking = true, poise = true, charge = true }
local function statusOf(a: any): string?
	for _, ab in (a and a.abilities) or {} do
		if STATUSES[ab.id] then
			return ab.id
		end
	end
	return nil
end
Battle.statusOf = statusOf

local function addLog(b, text: string, tone: string?)
	if b.lines then
		table.insert(b.lines, { text = text, tone = tone })
	end
	table.insert(b.log, { turn = b.turn, text = text, tone = tone })
	while #b.log > LOG_KEEP do
		table.remove(b.log, 1)
	end
end

function Battle.def(sim: any, id: string?): any
	return id and sim.pack.bosses and sim.pack.bosses[id] or nil
end

-- the def of the stage being fought. A stage can carry its own name (a raid's halls are the
-- Gate's own monsters): the same numbers, under that name.
local NAMED: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
local function defOf(sim: any, b: any): any
	local def = Battle.def(sim, b.boss)
	local name = b.name
	if not def or type(name) ~= "string" or name == "" or name == def.name then
		return def
	end
	local byName = NAMED[def]
	if not byName then
		byName = {}
		NAMED[def] = byName
	end
	local named = byName[name]
	if not named then
		named = setmetatable({ name = name }, { __index = def })
		byName[name] = named
	end
	return named
end
Battle.defOf = defOf

local function fighterOf(b, key: string)
	for _, f in b.fighters do
		if f.key == key then
			return f
		end
	end
	return nil
end

local function active(b, f): boolean
	return not f.down and not f.fled
end

local function bark(def: any, kind: string, rng: any): string?
	local list: any = def.barks and def.barks[kind]
	if type(list) == "table" and #list > 0 then
		return list[Rng.int(rng, 1, #list)]
	end
	return nil
end

-- the moves open in the current phase (a phase can add moves)
local function movesNow(def, b)
	local list = {}
	for _, m in def.moves or {} do
		table.insert(list, m)
	end
	for i = 2, b.phase do
		local ph = def.phases and def.phases[i - 1]
		for _, m in (ph and ph.moves) or {} do
			table.insert(list, m)
		end
	end
	return list
end

-- the boss's numbers in the current phase
local function bossNumbers(def, b)
	local coins, base, coinPower, power = def.coins or 3, def.base or 6, def.coinPower or 3, 0
	for i = 2, b.phase do
		local ph = def.phases and def.phases[i - 1]
		if ph then
			coins += ph.coins or 0
			base += ph.base or 0
			coinPower += ph.coinPower or 0
			power += ph.power or 0
		end
	end
	return coins, base, coinPower, power
end

-- the boss picks its next move and who it's aimed at, and says so
local function pickNext(sim, b, rng)
	local def = defOf(sim, b)
	local moves = movesNow(def, b)
	local weights = {}
	for _, m in moves do
		table.insert(weights, m.weight or 10)
	end
	local idx = Rng.weighted(rng, weights) or 1
	local move = moves[idx]
	b.next = move.id
	local targets = {}
	for _, f in b.fighters do
		if active(b, f) then
			table.insert(targets, f.key)
		end
	end
	if move.target == "all" then
		b.target = "all"
	elseif #targets > 0 then
		-- a boss goes for whoever hurt it most, more often than not
		local best, bestDealt = nil, -1
		for _, f in b.fighters do
			if active(b, f) and f.dealt > bestDealt then
				best, bestDealt = f.key, f.dealt
			end
		end
		b.target = if best and Rng.chance(rng, 0.5) then best else targets[Rng.int(rng, 1, #targets)]
	else
		b.target = nil
	end
	-- (v0.19) a party ally standing in the room can draw it instead
	if b.allies and move.target ~= "all" and b.target ~= nil then
		local up = {}
		for _, a in b.allies do
			if not a.down then
				table.insert(up, a)
			end
		end
		if #up > 0 and Rng.chance(rng, 0.22) then
			b.target = up[Rng.int(rng, 1, #up)].key
		end
	end
end

local function allyOf(b, key: string?)
	for _, a in b.allies or {} do
		if a.key == key then
			return a
		end
	end
	return nil
end

local CLASS_WORD = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
local function allyLabel(a): string
	return string.format("%s (%s %s)", a.name, Party.letter(a.rank), CLASS_WORD[a.class] or "Hunter")
end
Battle.allyLabel = allyLabel

-- an ally takes a blow
local function allyTake(b, a, dmg: number)
	if dmg <= 0 or a.down then
		return 0
	end
	local taken = math.min(a.hp, dmg)
	a.hp = math.max(0, a.hp - dmg)
	if a.hp <= 0 then
		a.down = true
		addLog(b, allyLabel(a) .. " goes down.", "danger")
		if b.did then
			table.insert(b.did, { key = a.key, name = a.name, did = "down" })
		end
	end
	return taken
end

-- an ally's turn: heal, guard or strike (lives: the fighters' lives; order: who's still in)
local STRIKE = {
	fighter = { mult = 1, verb = "cuts into it" },
	mage = { mult = 1.15, verb = "hits it with a spell" },
	assassin = { mult = 0.95, verb = "finds a gap in its guard", crit = 0.25 },
	ranger = { mult = 0.9, verb = "puts an arrow in it" },
	tanker = { mult = 0.45, verb = "shield-bashes it" },
	healer = { mult = 0.35, verb = "strikes when it turns" },
}
local function allyAct(sim, b, a, lives, order, rng, reportOf)
	a.guarding = false
	local pow = 1 + 0.06 * (a.power or 0)
	if a.class == "healer" then
		-- the worst off of you, if anyone needs it
		local worst, worstRatio, worstLife = nil, 0.7, nil
		for _, f in order do
			local life = lives[f.key]
			if life and life.alive and active(b, f) then
				local ratio = (life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life))
				if ratio < worstRatio then
					worst, worstRatio, worstLife = f, ratio, life
				end
			end
		end
		if worst and worstLife then
			local heal = math.floor((6 + 5 * a.rank) * pow + 0.5) + Rng.int(rng, 0, 4)
			local before = worstLife.stats[sim.vital] or 0
			Effects.apply(sim, worstLife, { [sim.vital or "health"] = heal }, reportOf(worst.key))
			local got = (worstLife.stats[sim.vital] or 0) - before
			a.healed += got
			addLog(b, string.format("%s mends %s: +%d Health.", allyLabel(a), worst.name, got), "good")
			if b.did then
				table.insert(b.did, { key = a.key, name = a.name, did = "heal", amount = got, to = worst.key })
			end
			return
		end
	elseif a.class == "tanker" then
		a.guarding = true
	end
	local s = STRIKE[a.class] or STRIKE.fighter
	local d = math.floor(Party.ALLY_BLOW[a.rank] * s.mult * pow * (if a.hurt then 0.6 else 1) + 0.5) + Rng.int(rng, -2, 2)
	local crit = s.crit and Rng.chance(rng, s.crit)
	if crit then
		d = math.floor(d * 1.7 + 0.5)
	end
	d = math.max(1, d)
	b.hp = math.max(0, b.hp - d)
	a.dealt += d
	if b.did then
		if a.class == "tanker" then
			table.insert(b.did, { key = a.key, name = a.name, did = "guard" })
		end
		table.insert(b.did, { key = a.key, name = a.name, did = "strike", amount = d, crit = crit or nil })
	end
	if a.class == "tanker" then
		addLog(b, string.format("%s plants a shield in front of the party and %s: %d damage.", allyLabel(a), s.verb, d), "good")
	else
		addLog(b, string.format("%s %s%s: %d damage.", allyLabel(a), s.verb, if crit then ", a clean hit" else "", d), "good")
	end
end

local function moveDef(def, b, id: string?)
	for _, m in movesNow(def, b) do
		if m.id == id then
			return m
		end
	end
	return (def.moves or {})[1]
end

local function newFighter(life)
	return {
		key = tostring(life.id),
		name = life.first or "Someone",
		recovers = RECOVERS,
		guard = false,
		steady = false,
		down = false,
		fled = false,
		acted = nil,
		dealt = 0,
		taken = 0,
		ready = false,
	}
end

-- (raid mode) a stage of a raid begins: its def, its Health (more of it against a party and
-- against friends), its first move
local function enterStage(sim: any, b: any, rng: any, first: boolean?)
	local st = b.stages[b.stage]
	b.boss = st.boss
	b.name = st.name
	local def = defOf(sim, b)
	local hp = def.hp or 100
	local up = 0
	for _, a in b.allies or {} do
		if not a.down then
			up += 1
		end
	end
	local inIt = 0
	for _, f in b.fighters do
		if active(b, f) then
			inIt += 1
		end
	end
	hp += math.floor((def.hp or 100) * 0.18 * up) + math.floor((def.hp or 100) * 0.6 * math.max(0, inIt - 1))
	b.hp, b.maxHp, b.phase = hp, hp, 1
	if not first then
		addLog(b, bark(def, "start", rng) or (def.name .. "."), "danger")
	end
end

function Battle.begin(sim: any, life: any, bossId: string, origin: any): (any, string?)
	local def = Battle.def(sim, bossId)
	if not def then
		return nil, "No such boss."
	end
	origin = origin or {}
	local b = {
		v = 1,
		boss = bossId,
		eventId = origin.eventId,
		choice = origin.choice,
		art = origin.art or def.art,
		title = origin.title,
		-- (a story Gate: pack.storyDungeons[story] says what the walked dungeon is, and what's said in it)
		story = origin.story,
		hp = def.hp,
		maxHp = def.hp,
		phase = 1,
		turn = 1,
		fighters = { newFighter(life) },
		log = {},
		last = nil,
		outcome = nil,
	}
	life.battle = b
	-- (raid mode) the fight plays itself between checkpoints; a raid is a run of stages
	if sim.pack.raid and sim.pack.raid.auto then
		b.auto = true
		b.checkpoint = "start"
		b.seq = 0
	end
	if type(origin.stages) == "table" and #origin.stages > 0 then
		b.stages = {}
		for _, st in origin.stages do
			if Battle.def(sim, st.boss) then
				table.insert(b.stages, { boss = st.boss, kind = st.kind or "boss", name = st.name })
			end
		end
		if #b.stages > 0 then
			b.stage = 1
			enterStage(sim, b, life, true)
			def = defOf(sim, b)
		else
			b.stages = nil
		end
	end
	addLog(b, bark(def, "start", life) or (def.name .. " squares up."), "danger")
	-- (v0.19) your party, the ones who came in with you (a boss holds out a little longer)
	local allies = Party.allies(sim, life, def)
	if allies then
		b.allies = allies
		local extra = math.floor((def.hp or 100) * 0.18 * #allies)
		b.hp += extra
		b.maxHp += extra
		local names = {}
		for _, a in allies do
			table.insert(names, allyLabel(a))
		end
		addLog(b, table.concat(names, ", ") .. (if #allies == 1 then " goes in with you." else " go in with you."), "good")
	end
	pickNext(sim, b, life)
	return b
end

function Battle.join(sim: any, hostLife: any, life: any): (any, string?)
	local b = hostLife and hostLife.battle
	if not b or b.outcome then
		return nil, "That fight is over."
	end
	if #b.fighters >= MAX_FIGHTERS then
		return nil, "There's no room in that fight."
	end
	if fighterOf(b, tostring(life.id)) then
		return nil, "You're already in it."
	end
	local def = Battle.def(sim, b.boss)
	table.insert(b.fighters, newFighter(life))
	-- a boss holds out longer against more of you
	local extra = math.floor((def.hp or 100) * 0.6)
	b.maxHp += extra
	b.hp += extra
	life.battleWith = tostring(hostLife.id)
	addLog(b, (life.first or "Someone") .. " joins the fight.", "good")
	return b
end

-- the clash spec of a strike against the boss's move this turn
local function strikeSpec(def, b, move, stat: string)
	local coins, base, coinPower = bossNumbers(def, b)
	return {
		stat = stat,
		foe = def.name,
		enemy = def.enemy,
		fight = true,
		coins = coins + (move.coins or 0),
		base = base + (move.base or 0),
		coinPower = coinPower + (move.coinPower or 0),
		status = move.status and { id = move.status, potency = move.potency or 1 } or def.status,
		temper = def.temper,
		boss = true,
		-- a battle is its own difficulty curve (Health, phases): the boss doesn't also grow
		-- with your age the way a one-clash fight does
		fixed = true,
	}
end

-- how hard a fighter's blow lands, from the stat they fought with
local function blow(life, statKey: string, won: boolean, unopposed: boolean, steady: boolean): number
	local stat = (life.stats and life.stats[statKey]) or 0
	local d = 12 + math.floor(stat / 5)
	if steady then
		d += 4
	end
	if unopposed then
		d = math.floor(d * 0.75)
	end
	if not won then
		d = math.floor(stat / 25)
	end
	return math.max(0, d)
end

local function hurt(sim, life, report, amount: number, cause: string, condition: string?, rng)
	if amount <= 0 or not life.alive then
		return 0
	end
	local before = life.stats[sim.vital] or 0
	-- (the pack's Health stat: its id is the pack's own, e.g. BitLeveling's vitality)
	local result: any = { [sim.vital or "health"] = -amount, cause = cause }
	if condition and sim.pack.conditions and sim.pack.conditions[condition] and Rng.chance(rng, 0.35) then
		result.condition = condition
	end
	Effects.apply(sim, life, result, report)
	return math.max(0, before - (life.stats[sim.vital] or 0))
end

function Battle.act(sim: any, hostLife: any, lives: any, key: string, action: string, approach: string?): (any, string?)
	local b = hostLife and hostLife.battle
	if not b or b.outcome then
		return nil, "There's no fight going on."
	end
	local f = fighterOf(b, key)
	if not f or not active(b, f) then
		return nil, "You're out of this fight."
	end
	if f.acted then
		return nil, "You've already chosen this turn."
	end
	local life = lives[key]
	if not life or not life.alive then
		return nil, "You're out of this fight."
	end
	if action == "recover" and f.recovers <= 0 then
		return nil, "Nothing left to patch yourself up with."
	end
	if b.physical then
		return nil, "You're inside the Gate: fight it there."
	end
	if b.auto then
		-- RAID MODE: push on, drink a potion (free at a checkpoint), or pull out
		if action == "strike" or action == "guard" then
			action = "push"
		end
		if action == "recover" then
			local report = sim.newReport()
			f.recovers -= 1
			local heal = Rng.int(hostLife, 10, 16) + math.floor(sim:maxHealthOf(life) * 0.06)
			Effects.apply(sim, life, { [sim.vital or "health"] = heal, sanity = 2 }, report)
			addLog(b, f.name .. " drinks a potion (+" .. heal .. " Health).", "good")
			return { [key] = report }, nil
		elseif action == "flee" then
			-- (leaving at the doors, before anything has happened, costs nothing)
			f.acted = { action = "flee", clean = b.checkpoint == "start" and b.turn == 1 }
			f.ready = true
		elseif action == "push" then
			f.ready = true
		else
			return nil, "That isn't something you can do."
		end
		for _, other in b.fighters do
			if active(b, other) and not other.ready and lives[other.key] and lives[other.key].alive then
				return nil, nil -- waiting for the others
			end
		end
		return Battle.run(sim, hostLife, lives)
	end
	if action == "strike" then
		local a = approach and sim.pack.approaches and sim.pack.approaches[approach]
		if not (a and a.stat) or a.bloodless or not sim:approachOpen(life, a, { fight = true, stat = a.stat }) then
			return nil, "You can't fight that way."
		end
	elseif action ~= "guard" and action ~= "recover" and action ~= "flee" then
		return nil, "That isn't something you can do."
	end
	f.acted = { action = action, approach = approach }
	for _, other in b.fighters do
		if active(b, other) and not other.acted and lives[other.key] and lives[other.key].alive then
			return nil, nil -- waiting for the others
		end
	end
	return Battle.resolve(sim, hostLife, lives)
end

-- resolves the turn: fighters act (fastest first), then the boss's move lands, then the boss
-- shows its next one. Anyone who hasn't chosen guards. Returns { [key] = report }.
function Battle.resolve(sim: any, hostLife: any, lives: any, into: any?): (any, string?)
	local b = hostLife.battle
	if not b or b.outcome then
		return nil, "There's no fight going on."
	end
	local def = defOf(sim, b)
	local rng = hostLife -- (Rng draws from the host life's own stream)
	local reports = into or {}
	-- (raid mode) what this turn said and what the allies did, for the screen to play back
	if b.auto then
		b.lines, b.did = {}, {}
	end
	local function reportOf(key: string)
		reports[key] = reports[key] or sim.newReport()
		return reports[key]
	end
	local move = moveDef(def, b, b.next)
	local _coins, _base, _coinPower, phasePower = bossNumbers(def, b)
	local turn: any = { turn = b.turn, move = move.name, moveText = move.text, target = b.target, entries = {}, heavy = move.heavy == true, stage = b.stage }
	-- (raid mode) the turn as the screen needs it: where everything stood when it ended
	local function seal()
		if not b.auto then
			return
		end
		turn.bossHp, turn.bossMaxHp = b.hp, b.maxHp
		turn.hp = {}
		for _, f in b.fighters do
			local life = lives[f.key]
			turn.hp[f.key] = if life and life.alive then (life.stats[sim.vital] or 0) else 0
		end
		for _, a in b.allies or {} do
			turn.hp[a.key] = a.hp
		end
		turn.allies, turn.lines = b.did, b.lines
		b.did, b.lines = nil, nil
	end
	-- who still fights, fastest first
	local order = {}
	for _, f in b.fighters do
		local life = lives[f.key]
		if active(b, f) and life and life.alive then
			if not f.acted then
				f.acted = { action = "guard" }
			end
			table.insert(order, f)
		elseif active(b, f) and not (life and life.alive) then
			f.down = true
		end
	end
	table.sort(order, function(x, y)
		local lx, ly = lives[x.key], lives[y.key]
		return ((lx.stats.speed or 0) > (ly.stats.speed or 0))
	end)

	local struck = {} -- keys the boss's move is settled for (won the clash, or fled)
	for _, f in order do
		local life = lives[f.key]
		local report = reportOf(f.key)
		local aimed = b.target == "all" or b.target == f.key
		local act = f.acted
		local entry = { key = f.key, name = f.name, action = act.action, approach = act.approach }
		life.scene = b.title or def.name
		if act.action == "flee" then
			f.fled = true
			struck[f.key] = true
			if aimed and not act.clean then
				local dealt = math.floor((move.power + phasePower) * 0.5)
				entry.taken = hurt(sim, life, report, dealt, def.cause or ("Killed by " .. def.name), nil, rng)
			end
			addLog(b, f.name .. " gets out.", "muted")
		elseif act.action == "recover" then
			f.recovers -= 1
			-- (v0.17) a bigger body has more to patch: 10-16, plus 6% of its maximum Health
			local heal = Rng.int(rng, 10, 16) + math.floor(sim:maxHealthOf(life) * 0.06)
			-- (v0.19) the pack's own Health stat (BitLeveling's is vitality): `health` healed nobody
			Effects.apply(sim, life, { [sim.vital or "health"] = heal, sanity = 2 }, report)
			entry.healed = heal
			addLog(b, f.name .. " patches up (+" .. heal .. " Health).", "good")
		elseif act.action == "guard" then
			f.guard = true
			f.steady = true
			addLog(b, f.name .. " braces.", "muted")
		elseif act.action == "strike" then
			local a = sim.pack.approaches[act.approach]
			local statKey = a.stat
			entry.status = statusOf(a)
			if aimed then
				-- a clash: the blow against the boss's move
				local spec = strikeSpec(def, b, move, statKey)
				if f.steady then
					spec.base = math.max(1, spec.base - 2)
				end
				local res = sim:clash(life, spec, act.approach)
				local d = blow(life, statKey, res.won, false, f.steady)
				b.hp = math.max(0, b.hp - d)
				f.dealt += d
				entry.won = res.won
				entry.dealt = d
				entry.rounds = #(res.rounds or {})
				if res.won then
					struck[f.key] = true
					-- (raid mode: no clashes and no named ways of fighting, just the blow)
					addLog(b, if b.auto then (f.name .. " gets through: " .. d .. " damage.") else (f.name .. " wins the clash with " .. a.name .. ": " .. d .. " damage."), "good")
				else
					addLog(b, f.name .. (if b.auto then " is beaten back" else " loses the clash") .. (if d > 0 then " (" .. d .. " damage)" else "") .. ".", "danger")
				end
			else
				-- unopposed: the boss is busy with someone else
				local d = blow(life, statKey, true, true, f.steady)
				b.hp = math.max(0, b.hp - d)
				f.dealt += d
				entry.won = true
				entry.dealt = d
				entry.free = true
				addLog(b, f.name .. " hits it while it's busy: " .. d .. " damage.", "good")
			end
			f.steady = false
			sim:tally(life, "battleStrikes")
		end
		table.insert(turn.entries, entry)
		if b.hp <= 0 then
			break
		end
	end

	-- (v0.19) the party's turn: each ally still standing heals, guards or strikes
	if b.allies and b.hp > 0 then
		for _, a in b.allies do
			if not a.down and b.hp > 0 then
				allyAct(sim, b, a, lives, order, rng, reportOf)
			end
		end
	end

	if b.hp <= 0 then
		-- (raid mode) a stage of the raid is cleared: the party catches its breath, and the next begins
		if b.stages and b.stage < #b.stages then
			turn.stageCleared = true
			turn.clearedName = def.name
			addLog(b, def.name .. (if b.stages[b.stage].kind == "boss" then " is down." else ": cleared."), "good")
			local healer = false
			for _, a in b.allies or {} do
				if not a.down and a.class == "healer" then
					healer = true
				end
			end
			for _, f in b.fighters do
				local life = lives[f.key]
				f.guard, f.acted, f.steady = false, nil, false
				f.hurtAt = nil
				if active(b, f) and life and life.alive then
					local heal = math.floor(sim:maxHealthOf(life) * (if healer then 0.26 else 0.16))
					Effects.apply(sim, life, { [sim.vital or "health"] = heal }, reportOf(f.key))
				end
			end
			b.stage += 1
			enterStage(sim, b, rng)
			seal()
			b.last = turn
			b.turn += 1
			pickNext(sim, b, rng)
			return reports
		end
		seal()
		b.last = turn
		local done: any = Battle.finish(sim, hostLife, lives, "won", reports)
		return done, nil
	end

	-- a phase change, once it's hurt enough
	local nextPhase = def.phases and def.phases[b.phase]
	if nextPhase and b.hp <= b.maxHp * (nextPhase.at or 0.5) then
		b.phase += 1
		turn.phase = b.phase
		addLog(b, nextPhase.line or (def.name .. " changes."), "danger")
	end

	-- (v0.19) the party in the way: a Tanker steps in front of a blow aimed at one of you, and
	-- the move lands on any ally it was aimed at (or on all of them, a little lighter)
	local spared = {}
	if b.allies then
		local power = (move.power or 8) + phasePower
		local aimedAt = b.target and b.target ~= "all" and fighterOf(b, b.target)
		if aimedAt and not struck[b.target] then
			for _, a in b.allies do
				if not a.down and a.guarding and Rng.chance(rng, 0.5) then
					local took = allyTake(b, a, math.ceil(power * 0.5))
					a.blocked += took
					spared[b.target] = true
					addLog(b, string.format("%s takes the blow meant for %s (%d).", allyLabel(a), aimedAt.name, took), "good")
					break
				end
			end
		end
		for _, a in b.allies do
			if not a.down and (b.target == "all" or b.target == a.key) then
				local dmg = if b.target == "all" then math.ceil(power * 0.6) else power
				if a.guarding then
					dmg = math.ceil(dmg * 0.5)
				end
				local took = allyTake(b, a, dmg)
				addLog(b, string.format("%s: %s (%d to %s).", def.name, move.text or move.name, took, a.name), "danger")
			end
		end
	end
	-- the boss's move lands on whoever it was aimed at and didn't stop it
	for _, f in order do
		local life = lives[f.key]
		if active(b, f) and life.alive and not struck[f.key] and not spared[f.key] and (b.target == "all" or b.target == f.key) then
			local dmg = (move.power or 8) + phasePower
			if f.guard then
				dmg = math.ceil(dmg * 0.4)
			end
			local taken = hurt(sim, life, reportOf(f.key), dmg, def.cause or ("Killed by " .. def.name), move.condition, rng)
			f.taken += taken
			for _, e in turn.entries do
				if e.key == f.key then
					e.taken = (e.taken or 0) + taken
				end
			end
			addLog(b, def.name .. ": " .. (move.text or move.name) .. " (" .. taken .. " to " .. f.name .. ").", "danger")
			if not life.alive then
				f.down = true
				addLog(b, f.name .. " goes down.", "danger")
			end
		end
	end
	for _, f in b.fighters do
		f.guard = false
		f.acted = nil
	end
	seal()
	b.last = turn

	-- is anyone still fighting?
	local left = 0
	for _, f in b.fighters do
		local life = lives[f.key]
		if active(b, f) and life and life.alive then
			left += 1
		end
	end
	if left == 0 then
		local anyFled = false
		for _, f in b.fighters do
			if f.fled then
				anyFled = true
			end
		end
		local done: any = Battle.finish(sim, hostLife, lives, if anyFled then "fled" else "lost", reports)
		return done, nil
	end
	b.turn += 1
	local line = if Rng.chance(rng, 0.35) then bark(def, if b.phase > 1 then "phase" else "hurt", rng) else nil
	if line then
		addLog(b, line, "voice")
	end
	pickNext(sim, b, rng)
	return reports
end

-- (raid mode) what a fighter does this turn, by itself: the way of fighting with the best
-- expected exchange, or a brace against a heavy blow there's little chance of stopping
function Battle.pick(sim: any, b: any, f: any, life: any): any
	local def = defOf(sim, b)
	local move = moveDef(def, b, b.next)
	local _coins, _base, _coinPower, phasePower = bossNumbers(def, b)
	local aimed = b.target == "all" or b.target == f.key
	local incoming = (move.power or 8) + phasePower
	local best, bestScore, bestOdds = nil, -math.huge, 0
	for _, id in (sim.pack.approaches and sim.pack.approaches.order) or {} do
		local a: any = sim.pack.approaches[id]
		if a.stat and not a.bloodless and sim:approachOpen(life, a, { fight = true, stat = a.stat }) then
			local odds = 1
			if aimed then
				local spec = strikeSpec(def, b, move, a.stat)
				if f.steady then
					spec.base = math.max(1, spec.base - 2)
				end
				local p: any = sim:clashPreview(life, spec, true)
				odds = p.odds or 0
				for _, ap: any in p.approaches or {} do
					if ap.id == id then
						odds = ap.odds or odds
					end
				end
			end
			local score = odds * blow(life, a.stat, true, not aimed, f.steady) + (1 - odds) * blow(life, a.stat, false, false, f.steady)
			if aimed then
				score -= (1 - odds) * incoming
			end
			if score > bestScore then
				best, bestScore, bestOdds = id, score, odds
			end
		end
	end
	if not best then
		return { action = "guard" }
	end
	if aimed and move.heavy and bestOdds < 0.3 and not f.steady then
		return { action = "guard" }
	end
	return { action = "strike", approach = best }
end

-- (raid mode) the turns run on until the next checkpoint: the fight ends, a stage is cleared,
-- someone is badly hurt, or it has simply gone on a long while. Returns { [key] = report }.
local RUN_TURNS = 10
function Battle.run(sim: any, hostLife: any, lives: any): (any, string?)
	local b = hostLife.battle
	if not b or b.outcome then
		return nil, "There's no fight going on."
	end
	local reports = {}
	local played = {}
	local reason = "turns"
	b.checkpoint = nil
	while true do
		for _, f in b.fighters do
			local life = lives[f.key]
			if active(b, f) and life and life.alive and not f.acted then
				f.acted = Battle.pick(sim, b, f, life)
			end
		end
		Battle.resolve(sim, hostLife, lives, reports)
		local now = hostLife.battle
		local turn = if now then now.last else (hostLife.battleDone and hostLife.battleDone.last)
		if turn then
			table.insert(played, turn)
		end
		if not now then
			reason = "over"
			break
		end
		if turn and turn.stageCleared then
			reason = "stage"
			break
		end
		-- a boss that changes (a new phase) is a moment to think again
		if turn and turn.phase and (now.stages == nil or now.stages[now.stage].kind == "boss") then
			reason = "phase"
			break
		end
		-- badly hurt: under a third of your Health (once a stage), then under a seventh
		local hurt = false
		for _, f in b.fighters do
			local life = lives[f.key]
			if active(b, f) and life and life.alive then
				local ratio = (life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life))
				local mark = if ratio < 0.15 then 2 elseif ratio < 0.34 then 1 else 0
				if mark > (f.hurtAt or 0) then
					f.hurtAt = mark
					hurt = true
				end
			end
		end
		if hurt then
			reason = "hurt"
			break
		end
		if #played >= RUN_TURNS then
			break
		end
	end
	local seq = (b.seq or 0) + 1
	local batch = { seq = seq, turns = played }
	if hostLife.battle then
		b.seq = seq
		b.played = batch
		b.checkpoint = reason
		for _, f in b.fighters do
			f.ready = false
		end
	elseif hostLife.battleDone then
		hostLife.battleDone.played = batch
	end
	return reports, nil
end

-- the end: the choice's results land on everyone it should, and the fight is cleared
function Battle.finish(sim: any, hostLife: any, lives: any, outcome: string, reports: any): any
	local b = hostLife.battle
	local def = defOf(sim, b)
	b.outcome = outcome
	reports = reports or {}
	local event = b.eventId and sim.eventsById[b.eventId]
	local choice = event and event.choices and event.choices[b.choice or 0]
	if outcome == "won" then
		addLog(b, def.name .. " is down.", "good")
	end
	local hostGained = 0
	for _, f in b.fighters do
		local life = lives[f.key]
		if life then
			local report = reports[f.key] or sim.newReport()
			reports[f.key] = report
			life.scene = b.title or def.name
			if life.alive and outcome == "won" and not f.fled then
				sim:tally(life, "bossesBeaten")
				sim:push(life, report, { kind = "event", title = "Victory", text = def.name .. " is down." })
				local moneyBefore = life.money
				local win = (choice and choice.win) or def.win
				-- (BitLeveling) carried through a Gate over your rank: your share of what it gives
				-- (Engine/Carry; server/HunterLive/Dungeon sets f.carried)
				if type(f.carried) == "number" and f.carried < 1 then
					win = sim:scaledResult(win, f.carried, 1)
					sim:push(life, report, { kind = "system", tone = "neutral", text = string.format("You were carried through it: you keep %d%% of what the raid pays.", math.floor(f.carried * 100 + 0.5)) })
				end
				Effects.apply(sim, life, win, report)
				if life == hostLife then
					hostGained = math.max(0, life.money - moneyBefore)
				end
			elseif life.alive and f.fled then
				Effects.apply(sim, life, (choice and choice.fled) or def.fled or { sanity = -4, log = "You got out. Not everyone does." }, report)
			elseif life.alive and outcome ~= "won" then
				Effects.apply(sim, life, (choice and choice.lose) and Battle.withoutHealth(choice.lose, sim.vital) or { sanity = -6 }, report)
			end
			life.scene = nil
			life.battleWith = nil
			if life ~= hostLife then
				life.battleWith = nil
			end
			report.battleDone = { outcome = outcome, boss = def.name }
		end
	end
	-- (v0.19) the party that fought beside the host: what it cost them, and their shares
	if b.allies then
		local hostReport = reports[tostring(hostLife.id)] or sim.newReport()
		reports[tostring(hostLife.id)] = hostReport
		Party.afterBattle(sim, hostLife, b, outcome, hostReport, hostGained)
	end
	if hostLife.party then
		hostLife.party.on = nil
	end
	-- (the Hunter's Journal) which boss, and how many potions the host drank: a clean clear is none
	local potions = 0
	for _, f in b.fighters do
		if lives[f.key] == hostLife then
			potions = math.max(0, RECOVERS - (f.recovers or RECOVERS))
		end
	end
	hostLife.battleDone = { outcome = outcome, boss = def.name, id = b.boss, potions = potions, last = b.last, log = b.log }
	hostLife.battle = nil
	-- (BitLeveling) the card the fight came from learns how it went (Engine/HunterWorld.afterChoice)
	if sim.battleHook and event and choice then
		sim.battleHook(sim, hostLife, event, choice, outcome)
	end
	if sim.pack.journey and sim.pack.journey.afterBattle then
		sim.pack.journey.afterBattle(sim, hostLife, hostLife.battleDone, event)
	end
	-- the host's year goes on (anything queued behind the fight)
	if hostLife.alive then
		sim:advance(hostLife, reports[tostring(hostLife.id)] or sim.newReport())
	end
	return reports
end

-- a lose result without its Health loss (the fight already took that)
function Battle.withoutHealth(result: any, vital: string?): any
	if type(result) ~= "table" then
		return result
	end
	local out = table.clone(result)
	out.health = nil
	if vital then
		out[vital] = nil
	end
	out.die = nil
	return out
end

-- what a fighter sees: the boss, the move it's about to make, everyone's state, what they can do
function Battle.view(sim: any, hostLife: any, lives: any, viewerKey: string?): any
	local b: any = hostLife and hostLife.battle
	if not b then
		return nil
	end
	local def: any = defOf(sim, b)
	local move = moveDef(def, b, b.next)
	local coins, base, coinPower, phasePower = bossNumbers(def, b)
	local fighters: { any } = {}
	local waitingOn: { string } = {}
	for _, f: any in b.fighters do
		local life = lives[f.key]
		local hp = life and life.stats and life.stats[sim.vital] or 0
		local maxHp = life and sim:maxHealthOf(life) or 100
		table.insert(fighters, {
			key = f.key,
			name = f.name,
			hp = hp,
			maxHp = maxHp,
			down = f.down or (life ~= nil and not life.alive),
			fled = f.fled,
			acted = f.acted ~= nil or (b.auto == true and f.ready == true),
			steady = f.steady,
			recovers = f.recovers,
			dealt = f.dealt,
			targeted = b.target == "all" or b.target == f.key,
			me = f.key == viewerKey,
			look = life and life.look,
			appearance = life and sim:appearance(life),
		})
		if active(b, f) and not f.acted and not (b.auto and f.ready) and life and life.alive then
			table.insert(waitingOn, f.name)
		end
	end
	-- (v0.19) the party's allies stand with the fighters (they act on their own: always chosen)
	local allies: { any } = {}
	for _, a: any in b.allies or {} do
		local rel: any = sim:relationById(hostLife, a.rel)
		local entry = {
			key = a.key,
			name = allyLabel(a),
			first = a.name,
			rank = a.rank,
			rankLetter = Party.letter(a.rank),
			class = a.class,
			hp = a.hp,
			maxHp = a.maxHp,
			down = a.down,
			fled = false,
			acted = true,
			steady = a.guarding == true,
			dealt = a.dealt,
			healed = a.healed,
			blocked = a.blocked,
			targeted = b.target == "all" or b.target == a.key,
			me = false,
			ally = true,
			appearance = if rel then { look = rel.look, age = rel.age, form = "human", person = if Party.enabled(sim) and rel.userId == nil then Party.lookOf(sim, hostLife, rel) else nil } else nil,
		}
		table.insert(allies, entry)
		table.insert(fighters, entry)
	end
	local me: any = viewerKey and fighterOf(b, viewerKey)
	local myLife: any = viewerKey and lives[viewerKey]
	local options: { any }? = nil
	-- (raid mode) how this stage compares with this Hunter: the best odds they have against it
	local threat: any = nil
	if b.auto and myLife and myLife.alive then
		local bestOdds = 0
		for _, id in (sim.pack.approaches and sim.pack.approaches.order) or {} do
			local a: any = sim.pack.approaches[id]
			if a.stat and not a.bloodless and sim:approachOpen(myLife, a, { fight = true, stat = a.stat }) then
				local p: any = sim:clashPreview(myLife, strikeSpec(def, b, move, a.stat), true)
				local odds = p.odds or 0
				for _, ap: any in p.approaches or {} do
					if ap.id == id then
						odds = ap.odds or odds
					end
				end
				bestOdds = math.max(bestOdds, odds)
			end
		end
		threat = Battle.threat(bestOdds)
	end
	if b.auto then
		if me and active(b, me) and not me.ready and myLife and myLife.alive and b.checkpoint then
			local extraHeal = math.floor(sim:maxHealthOf(myLife) * 0.06)
			local aimed = b.target == "all" or b.target == viewerKey
			options = {
				{ action = "push", name = if b.checkpoint == "start" then "Go in" else "Push on" },
				{ action = "recover", name = "Potion", desc = string.format("Heal %d to %d Health. It costs no time.", 10 + extraHeal, 16 + extraHeal), left = me.recovers, heal = { 10 + extraHeal, 16 + extraHeal }, enabled = me.recovers > 0 },
				{ action = "flee", name = "Pull out", desc = if b.checkpoint == "start" then "Leave before it starts." elseif aimed then "Leave the fight, taking a parting blow." else "Leave the fight." },
			}
		end
	elseif me and active(b, me) and not me.acted and myLife and myLife.alive then
		local list: { any } = {}
		options = list
		local aimed = b.target == "all" or b.target == viewerKey
		for _, id in (sim.pack.approaches and sim.pack.approaches.order) or {} do
			local a: any = sim.pack.approaches[id]
			-- (a way of talking someone down isn't a blow: that's what the card's other choices are for)
			if a.stat and not a.bloodless and sim:approachOpen(myLife, a, { fight = true, stat = a.stat }) then
				local odds: number? = nil
				if aimed then
					local spec = strikeSpec(def, b, move, a.stat)
					if me.steady then
						spec.base = math.max(1, spec.base - 2)
					end
					local p: any = sim:clashPreview(myLife, spec, true)
					for _, ap: any in p.approaches or {} do
						if ap.id == id then
							odds = ap.odds
						end
					end
					odds = odds or p.odds
				end
				table.insert(list, {
					action = "strike",
					approach = id,
					name = a.name,
					stat = a.stat,
					odds = odds,
					free = not aimed,
					hit = blow(myLife, a.stat, true, not aimed, me.steady),
				})
			end
		end
		table.insert(list, { action = "guard", name = "Guard", desc = "Take less than half, and steady your next strike." })
		local extraHeal = math.floor(sim:maxHealthOf(myLife) * 0.06)
		table.insert(list, { action = "recover", name = "Patch up", desc = string.format("Heal %d to %d Health.", 10 + extraHeal, 16 + extraHeal), left = me.recovers, enabled = me.recovers > 0 })
		table.insert(list, { action = "flee", name = "Get out", desc = if aimed then "Leave the fight, taking a parting blow." else "Leave the fight." })
	end
	local marks: { number } = {}
	for _, ph in def.phases or {} do
		table.insert(marks, ph.at or 0.5)
	end
	local targetName: string? = nil
	if b.target == "all" then
		targetName = "everyone"
	elseif b.target then
		local t: any = fighterOf(b, b.target)
		local ally: any = allyOf(b, b.target)
		targetName = if t then t.name elseif ally then allyLabel(ally) else nil
	end
	local bossView: any = {
		id = b.boss,
		name = def.name,
		title = def.title,
		enemy = sim:foeFor({ enemy = def.enemy, foe = def.name }),
		hp = b.hp,
		maxHp = b.maxHp,
		phase = b.phase,
		phases = if def.phases then #def.phases + 1 else 1,
		phaseMarks = marks,
		coins = coins,
		base = base,
		coinPower = coinPower,
	}
	local nextView: any = { id = move.id, name = move.name, text = move.text, power = (move.power or 8) + phasePower, heavy = move.heavy == true, target = b.target, targetName = targetName }
	return {
		boss = bossView,
		next = nextView,
		turn = b.turn,
		fighters = fighters,
		waitingOn = waitingOn,
		options = options,
		log = b.log,
		last = b.last,
		art = b.art,
		title = b.title,
		host = tostring(hostLife.id),
		outcome = b.outcome,
		allies = if #allies > 0 then allies else nil,
		-- (raid mode)
		auto = b.auto,
		physical = b.physical,
		stage = if b.stages then { index = b.stage, count = #b.stages, kind = b.stages[b.stage].kind, name = def.name, title = def.title } else (if b.auto then { index = 1, count = 1, kind = def.kind or "boss", name = def.name, title = def.title } else nil),
		stages = (function()
			if not b.stages then
				return nil
			end
			local list = {}
			for i, st in b.stages do
				local sd = Battle.def(sim, st.boss)
				table.insert(list, { kind = st.kind, name = st.name or (sd and sd.name) or "?", cleared = i < b.stage })
			end
			return list
		end)(),
		played = b.played,
		checkpoint = if b.auto and b.checkpoint and options then { reason = b.checkpoint, text = Battle.checkpointLine(b, def) } else nil,
		threat = threat,
	}
end

-- (raid mode) the odds, in a Hunter's words
local THREAT = {
	{ 0.75, "Low", "Beneath you. Stay sharp anyway." },
	{ 0.5, "Even", "A fair fight." },
	{ 0.3, "High", "Stronger than you. It can be done." },
	{ 0.12, "Deadly", "Far stronger than you. People don't come back from this." },
	{ -1, "Hopeless", "Nothing you have will stop it." },
}
function Battle.threat(odds: number): any
	for level, t in THREAT do
		if odds >= t[1] then
			return { level = level, word = t[2], line = t[3], odds = odds }
		end
	end
	return { level = 5, word = "Hopeless", line = THREAT[5][3], odds = odds }
end

function Battle.checkpointLine(b: any, def: any): string
	if b.checkpoint == "start" then
		return if b.stages and b.stages[b.stage].kind ~= "boss" then "The Gate is open in front of you." else (def.name .. " is waiting.")
	elseif b.checkpoint == "stage" then
		return if b.stages and b.stages[b.stage].kind == "boss" then "The halls are clear. The boss room's doors are ahead." else "Cleared. There is more ahead."
	elseif b.checkpoint == "hurt" then
		return "You're badly hurt."
	elseif b.checkpoint == "phase" then
		local ph = def.phases and def.phases[b.phase - 1]
		return (ph and ph.line) or (def.name .. " has changed.")
	end
	return "The fight goes on."
end

return Battle
