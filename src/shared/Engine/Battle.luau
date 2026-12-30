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
local FightTurns = require(script.Parent.FightTurns)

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
	-- (turns mode) a heavy move may be gathered for a turn first, and land much harder after:
	-- the turn it gathers, it says so, and a break or a hard enough turn stops it
	if b.turns and move.heavy and Rng.chance(rng, Battle.CHARGE_CHANCE) then
		b.charging = true
	end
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
	-- (v0.19) a party ally standing in the room can draw it instead; a Tanker on guard DRAWS
	-- it (a taunt: most single blows go to the shield)
	if b.allies and move.target ~= "all" and b.target ~= nil then
		local up, tank = {}, nil
		for _, a in b.allies do
			if not a.down then
				table.insert(up, a)
				if a.class == "tanker" and a.guarding then
					tank = a
				end
			end
		end
		if tank and Rng.chance(rng, 0.7) then
			b.target = tank.key
		elseif #up > 0 and Rng.chance(rng, 0.22) then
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
	-- (a Tanker on guard takes a blow on the shield: half of it)
	if a.class == "tanker" and a.guarding then
		dmg = math.floor(dmg * 0.5 + 0.5)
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
-- (the user: "NPC teammates must be strong and useful") every class hits harder than it did,
-- the damage dealers most (the boss has more Health for each ally: Battle.begin)
local STRIKE = {
	fighter = { mult = 1.35, verb = "cuts into it" },
	mage = { mult = 1.5, verb = "hits it with a spell" },
	assassin = { mult = 1.25, verb = "finds a gap in its guard", crit = 0.3 },
	ranger = { mult = 1.2, verb = "puts an arrow in it" },
	tanker = { mult = 0.65, verb = "shield-bashes it" },
	healer = { mult = 0.5, verb = "strikes when it turns" },
}
local function allyAct(sim, b, a, lives, order, rng, reportOf, command: string?, commandBy: string?)
	a.guarding = false
	local pow = 1 + 0.06 * (a.power or 0)
	-- (turns mode) the order the party was given this turn
	if command == "attack" then
		pow *= 1.3
	elseif command == "protect" then
		pow *= 0.5
		a.guarding = true
	end
	if a.class == "healer" then
		-- the worst off of you, if anyone needs it (ordered to heal you: you, unless you're whole)
		local worst, worstRatio, worstLife = nil, if command == "attack" then 0.35 else 0.7, nil
		for _, f in order do
			local life = lives[f.key]
			if life and life.alive and active(b, f) then
				local ratio = (life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life))
				if command == "heal" and f.key == commandBy and ratio < 1 then
					worst, worstRatio, worstLife = f, -1, life
				elseif ratio < worstRatio then
					worst, worstRatio, worstLife = f, ratio, life
				end
			end
		end
		if worst and worstLife then
			local heal = math.floor((9 + 8 * a.rank) * pow + 0.5) + Rng.int(rng, 0, 4)
			local before = worstLife.stats[sim.vital] or 0
			Effects.apply(sim, worstLife, { [sim.vital or "health"] = heal }, reportOf(worst.key))
			local got = (worstLife.stats[sim.vital] or 0) - before
			a.healed += got
			addLog(b, string.format("%s mends %s: +%d Health.", allyLabel(a), worst.name, got), "good")
			if b.did then
				table.insert(b.did, { key = a.key, name = a.name, did = "heal", amount = got, to = worst.key })
			end
			-- (and the rest of the party a little, an ally included)
			for _, other in b.allies or {} do
				if other ~= a and not other.down and other.hp < other.maxHp then
					other.hp = math.min(other.maxHp, other.hp + math.floor(heal * 0.5 + 0.5))
				end
			end
			return
		end
		-- a fallen ally gets back up (once each, a third of its Health)
		for _, other in b.allies or {} do
			if other.down and not other.revived and other ~= a then
				other.down, other.revived = false, true
				other.hp = math.max(1, math.floor(other.maxHp * 0.35 + 0.5))
				a.healed += other.hp
				addLog(b, string.format("%s mends %s back onto their feet.", allyLabel(a), allyLabel(other)), "good")
				if b.did then
					table.insert(b.did, { key = a.key, name = a.name, did = "revive", amount = other.hp, to = other.key })
				end
				return
			end
		end
		-- the party topped up when nobody needs it badly
		local topped = 0
		for _, other in b.allies or {} do
			if not other.down and other.hp < other.maxHp then
				local add = math.min(other.maxHp - other.hp, math.floor((5 + 4 * a.rank) * pow + 0.5))
				other.hp += add
				topped += add
			end
		end
		if topped > 0 then
			a.healed += topped
			addLog(b, string.format("%s mends the party: +%d Health between them.", allyLabel(a), topped), "good")
			if b.did then
				table.insert(b.did, { key = a.key, name = a.name, did = "heal", amount = topped })
			end
			return
		end
	elseif a.class == "tanker" then
		a.guarding = command ~= "attack"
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
		if a.class == "tanker" and a.guarding then
			table.insert(b.did, { key = a.key, name = a.name, did = "guard" })
		end
		table.insert(b.did, { key = a.key, name = a.name, did = "strike", amount = d, crit = crit or nil })
	end
	if b.turns then
		b.dealtTurn = (b.dealtTurn or 0) + d
	end
	if a.class == "tanker" and a.guarding then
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
	local partyBonus=.6*math.max(0,inIt-1)+(if sim.pack.hunterWorld and not b.story and inIt>=2 then .4 else 0)
	hp += math.floor((def.hp or 100) * 0.18 * up) + math.floor((def.hp or 100) * partyBonus)
	hp = Battle.turnsHp(b, hp)
	b.hp, b.maxHp, b.phase = hp, hp, 1
	if not first then
		addLog(b, bark(def, "start", rng) or (def.name .. "."), "danger")
	end
end

-- a door nobody dies behind (`safe` on the story Gate's or the practice Gate's own row)
function Battle.isSafe(sim: any, story: any): boolean
	if type(story) ~= "string" then
		return false
	end
	for _, doors in { sim.pack.storyDungeons or {}, sim.pack.practiceGates or {} } do
		if doors[story] and doors[story].safe == true then
			return true
		end
	end
	return false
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
		safe = Battle.isSafe(sim, origin.story) or nil,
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
		-- (turns mode: pack.raid.turns) every turn is the fighters' own to choose (Battle.turn)
		if sim.pack.raid.turns then
			b.turns = true
			b.hp = Battle.turnsHp(b, b.hp)
			b.maxHp = b.hp
		end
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
	local allies = Party.allies(sim, life, def, origin.with)
	if allies then
		b.allies = allies
		local extra = Battle.turnsHp(b, math.floor((def.hp or 100) * 0.18 * #allies))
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
	if #b.fighters >= (if sim.pack.hunterWorld and not b.story then 8 else MAX_FIGHTERS) then
		return nil, "There's no room in that fight."
	end
	if fighterOf(b, tostring(life.id)) then
		return nil, "You're already in it."
	end
	local def = Battle.def(sim, b.boss)
	table.insert(b.fighters, newFighter(life))
	-- a boss holds out longer against more of you
	local extra = Battle.turnsHp(b, math.floor((def.hp or 100) * (if sim.pack.hunterWorld and not b.story and #b.fighters==2 then 1 else .6)))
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

-- (b.safe: a rank exam, a class trial, a practice Gate, a story's own door. Whoever would fall in there is pulled out
-- alive, as in the walked one: they are out of the fight, and that's all)
local function hurt(sim, life, report, amount: number, cause: string, condition: string?, rng, b: any?, f: any?)
	if amount <= 0 or not life.alive then
		return 0
	end
	local before = life.stats[sim.vital] or 0
	-- (the pack's Health stat: its id is the pack's own, e.g. BitLeveling's vitality)
	local result: any = { [sim.vital or "health"] = -amount, cause = cause }
	if condition and sim.pack.conditions and sim.pack.conditions[condition] and Rng.chance(rng, 0.35) then
		result.condition = condition
	end
	local safe = b ~= nil and b.safe == true
	result.mercy = safe or nil
	Effects.apply(sim, life, result, report)
	if safe and f and life.alive and (life.stats[sim.vital] or 0) <= 1 then
		f.down = true
	end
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
		-- (turns mode) between the fight's own pauses, a potion or pulling out is this turn's
		-- choice; with others in the fight, pushing on is this turn's sensible choice
		if b.turns and b.checkpoint == "turn" and (action == "recover" or action == "flee") then
			return Battle.turn(sim, hostLife, lives, key, { action = if action == "recover" then "potion" else "flee" })
		end
		if b.turns and action == "push" then
			local humans = 0
			for _, other in b.fighters do
				if active(b, other) and lives[other.key] and lives[other.key].alive then
					humans += 1
				end
			end
			if humans > 1 then
				f.acted = { action = "push" }
				f.ready = true
				for _, other in b.fighters do
					if active(b, other) and not other.acted and lives[other.key] and lives[other.key].alive then
						return nil, nil -- waiting for the others
					end
				end
				return Battle.resolve(sim, hostLife, lives)
			end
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
	if b.turns then
		local res, why = Battle.resolveTurns(sim, hostLife, lives, into)
		if hostLife.battle then
			hostLife.battle.checkpoint = "turn"
		end
		return res, why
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
				entry.taken = hurt(sim, life, report, dealt, def.cause or ("Killed by " .. def.name), nil, rng, b, f)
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
			local taken = hurt(sim, life, reportOf(f.key), dmg, def.cause or ("Killed by " .. def.name), move.condition, rng, b, f)
			f.taken += taken
			for _, e in turn.entries do
				if e.key == f.key then
					e.taken = (e.taken or 0) + taken
				end
			end
			addLog(b, def.name .. ": " .. (move.text or move.name) .. " (" .. taken .. " to " .. f.name .. ").", "danger")
			if not life.alive or f.down then
				f.down = true
				addLog(b, f.name .. (if life.alive then " is pulled out." else " goes down."), "danger")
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

-- ── TURNS MODE (pack.raid.turns): every turn is yours to choose ──────────────────────────────
--[[
	Each turn every fighter picks one action (Battle.turn): attack, a class skill (costs MP),
	guard, a potion, or pull out; with a party, an order to the allies rides along. An attack or
	a skill carries its timing (choice.timing.hit, 0..1: the timing bar), and a heavy blow aimed
	at you its brace (choice.timing.guard, 0..1: the brace ring). Both are clamped
	(FightTurns.clamp): nothing does better than a perfect tap, and no tap is the normal result.

	The boss shows its next move one turn ahead (the view's turns.incoming): a blow, a heavy
	blow, a blow on everyone, or a CHARGE (a heavy move gathered for a turn, then landing much
	harder: a break skill, or enough damage that turn, stops it). An end boss's phase change
	brings a minigame (b.game, FightTurns.gameFor by its family): the fighters play it and send
	what happened (Battle.game); won, it staggers (damage, and it loses its next move); failed or
	timed out, it costs Health or makes the boss stronger for a while. A game nobody finished
	is settled as timed out when the next turn is chosen: the fight never waits on it.

	The older actions still work: push plays on by itself (each fighter's sensible choice,
	Battle.autoChoice), recover is a potion, flee pulls out.
]]
Battle.CHARGE_CHANCE = 0.4
Battle.CHARGE_MULT = 1.8
Battle.FURY_MULT = 1.3
Battle.WEAK_MULT = 0.7
Battle.WARD_MULT = 0.6
Battle.BREAK_SHARE = 0.1 -- of the boss's Health, in one turn: knocks it out of a charge
Battle.AUTO_TIMING = 0.55 -- an average Hunter's hands (push: the fight plays itself)
Battle.GAME_GRACE = 4 -- seconds past a game's time before an answer counts as too late
Battle.POTION_BONUS = 1.35 -- a potion that costs a turn heals more than the free one did
-- a fight in turns gives a Hunter more to work with (skills, taps, breaking a charge): its
-- bosses hold out longer and hit a little harder, so an average pair of hands clears about as
-- often as the fight that played itself did (tools/fight_balance)
Battle.TURNS_HP = 1.2
Battle.TURNS_POWER = 1.6
Battle.TURNS_BASE = 0 -- added to the boss's side of every blow against blow
Battle.TURNS_ODDS = 0.72 -- and your odds of winning one, scaled
-- (by the boss's rank, E..S: its blows in turns, so each rank clears about as often as the old
-- fight did there: tools/fight_balance)
Battle.TURNS_RANK_POWER = { 1, 1, 0.9, 1.15, 0.75, 1 }
local GATE_RANK = { gate_e = 1, gate_d = 2, gate_c = 3, gate_b = 4, gate_a = 5, gate_s = 6 }
function Battle.turnsPower(def: any, power: number): number
	local rank = tonumber(def and def.rank) or GATE_RANK[tostring(def and def.enemy or "")] or 0
	return math.floor(power * Battle.TURNS_POWER * (Battle.TURNS_RANK_POWER[rank] or 1) + 0.5)
end
function Battle.turnsHp(b: any, hp: number): number
	if b and b.turns then
		return math.floor(hp * Battle.TURNS_HP + 0.5)
	end
	return hp
end

local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local function classOf(life: any): string?
	local gw = life and life.gw
	if type(gw) == "table" and type(gw.class) == "string" then
		return gw.class
	end
	for _, c in CLASSES do
		if life and life.flags and life.flags["class_" .. c] then
			return c
		end
	end
	return nil
end
Battle.classOf = classOf

-- a fighter's turn-mode state: their MP pool and class, the first time it's needed
local function ensureTurn(sim: any, f: any, life: any)
	if f.mpMax == nil then
		f.mpMax = FightTurns.mpMax(sim, life)
		f.mp = f.mpMax
	end
	if f.class == nil then
		f.class = classOf(life) or false
	end
end

local function bossMode(b: any): string
	if (b.stun or 0) > 0 then
		return "stunned"
	elseif b.charging then
		return "gather"
	elseif b.charged then
		return "charged"
	end
	return "move"
end
Battle.bossMode = bossMode

local function isEndBoss(b: any, def: any): boolean
	if b.stages then
		return b.stages[b.stage].kind == "boss"
	end
	return def.kind == nil or def.kind == "boss"
end

-- the way of fighting with the best expected exchange against this move, and its odds
local function bestWay(sim: any, b: any, def: any, move: any, f: any, life: any, aimed: boolean): (string?, number, string?)
	local _c, _b, _cp, phasePower = bossNumbers(def, b)
	local incoming = (move.power or 8) + phasePower
	local best, bestScore, bestOdds, bestStat = nil, -math.huge, 0, nil
	for _, id in (sim.pack.approaches and sim.pack.approaches.order) or {} do
		local a: any = sim.pack.approaches[id]
		if a.stat and not a.bloodless and sim:approachOpen(life, a, { fight = true, stat = a.stat }) then
			local odds = 1
			if aimed then
				local spec = strikeSpec(def, b, move, a.stat)
				spec.base += Battle.TURNS_BASE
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
				best, bestScore, bestOdds, bestStat = id, score, odds, a.stat
			end
		end
	end
	return best, bestOdds, bestStat
end

local function skillById(sim: any, f: any, life: any, id: any): any
	if type(id) ~= "string" then
		return nil
	end
	for _, s in FightTurns.skillsOf(sim, life, f.class or nil, f.mpMax) do
		if s.id == id then
			return s
		end
	end
	return nil
end

-- what a fighter does when they don't choose for themselves (push): the sensible thing
function Battle.autoChoice(sim: any, b: any, f: any, life: any): any
	ensureTurn(sim, f, life)
	local def = defOf(sim, b)
	local move = moveDef(def, b, b.next)
	local mode = bossMode(b)
	local aimed = (mode == "move" or mode == "charged") and (b.target == "all" or b.target == f.key)
	local t = Battle.AUTO_TIMING
	local function have(role: string): any
		for _, s in FightTurns.skillsOf(sim, life, f.class or nil, f.mpMax) do
			if s.role == role and (f.mp or 0) >= s.cost then
				return s
			end
		end
		return nil
	end
	local function use(s: any): any
		return { action = "skill", skill = s, hit = t, brace = t }
	end
	local ratio = (life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life))
	local heal = have("heal")
	if heal and ratio < 0.45 then
		return use(heal)
	end
	if mode == "gather" then
		local s = have("break") or have("power")
		return if s then use(s) else { action = "attack", hit = t, brace = t }
	end
	if mode == "charged" and aimed then
		local s = have("shield") or have("break")
		return if s then use(s) else { action = "guard", hit = t, brace = t }
	end
	local _, odds = bestWay(sim, b, def, move, f, life, aimed)
	if aimed and move.heavy and odds < 0.3 and not f.steady then
		local s = have("shield")
		return if s then use(s) else { action = "guard", hit = t, brace = t }
	end
	local weaken = have("weaken")
	if weaken and (b.weak or 0) <= 0 and (move.heavy or move.target == "all") then
		return use(weaken)
	end
	local power = have("power")
	if power and mode ~= "stunned" then
		return use(power)
	end
	return { action = "attack", hit = t, brace = t }
end

-- a choice as a client sent it, made safe: nil and why when it can't be done
local ACTIONS = { attack = true, skill = true, guard = true, potion = true, flee = true }
function Battle.cleanChoice(sim: any, b: any, f: any, life: any, choice: any): (any, string?)
	if type(choice) ~= "table" or type(choice.action) ~= "string" or not ACTIONS[choice.action] then
		return nil, "Pick a move."
	end
	ensureTurn(sim, f, life)
	local timing = if type(choice.timing) == "table" then choice.timing else {}
	local c: any = { action = choice.action, hit = FightTurns.clamp(timing.hit), brace = FightTurns.clamp(timing.guard) }
	if c.action == "skill" then
		local s = skillById(sim, f, life, choice.skill)
		if not s then
			return nil, "You don't have that skill."
		end
		if (f.mp or 0) < s.cost then
			return nil, "Not enough MP."
		end
		c.skill = s
	elseif c.action == "potion" and (f.recovers or 0) <= 0 then
		return nil, "No potions left."
	elseif c.action == "flee" then
		c.clean = b.checkpoint == "start" and b.turn == 1
	end
	if b.allies and type(choice.order) == "string" and FightTurns.ORDER[choice.order] then
		c.order = choice.order
	end
	return c, nil
end

-- (turns mode) one fighter's choice for this turn. Returns { [key] = report } when the turn
-- resolved (everyone still in has chosen), nil and nil while it waits for the others.
function Battle.turn(sim: any, hostLife: any, lives: any, key: string, choice: any): (any, string?)
	local b = hostLife and hostLife.battle
	if not b or b.outcome then
		return nil, "There's no fight going on."
	end
	if not b.turns then
		return nil, "This fight plays itself."
	end
	if b.physical then
		return nil, "You're inside the Gate: fight it there."
	end
	local f = fighterOf(b, key)
	local life = lives[key]
	if not f or not active(b, f) or not life or not life.alive then
		return nil, "You're out of this fight."
	end
	if f.acted then
		return nil, "You've already chosen this turn."
	end
	local c, why = Battle.cleanChoice(sim, b, f, life, choice)
	if not c then
		return nil, why
	end
	local reports = {}
	-- a boss moment nobody finished: its time ran out
	if b.game then
		Battle.settleGame(sim, hostLife, lives, reports)
		if not hostLife.battle then
			return reports, nil
		end
	end
	f.acted = c
	f.ready = true
	for _, other in b.fighters do
		if active(b, other) and not other.acted and lives[other.key] and lives[other.key].alive then
			return nil, nil -- waiting for the others
		end
	end
	return Battle.resolve(sim, hostLife, lives, reports)
end

-- (turns mode) a boss moment's result from one fighter: { hits | taps | order | broken, ... }
-- (FightTurns.scoreGame). `elapsed`: seconds since the game opened, when the caller knows.
-- Settles once everyone still in has played.
function Battle.game(sim: any, hostLife: any, lives: any, key: string, input: any, elapsed: number?): (any, string?)
	local b = hostLife and hostLife.battle
	if not b or b.outcome then
		return nil, "There's no fight going on."
	end
	local g = b.game
	if not g then
		return nil, "There's nothing to play right now."
	end
	local f = fighterOf(b, key)
	if not f or not active(b, f) then
		return nil, "You're out of this fight."
	end
	g.inputs = g.inputs or {}
	if g.inputs[key] ~= nil then
		return nil, "You've already played."
	end
	local late = type(elapsed) == "number" and elapsed > (g.time or 8) + Battle.GAME_GRACE
	g.inputs[key] = if late or type(input) ~= "table" then false else input
	for _, other in b.fighters do
		if active(b, other) and g.inputs[other.key] == nil and lives[other.key] and lives[other.key].alive then
			return nil, nil -- waiting for the others
		end
	end
	return Battle.settleGame(sim, hostLife, lives, {}), nil
end

-- the game's public spec, as the screen needs it (no inputs)
local function gameView(g: any): any
	if not g then
		return nil
	end
	local out = {}
	for k, v in g do
		if k ~= "inputs" then
			out[k] = v
		end
	end
	return out
end

-- a boss moment is over: how it went (half the fighters or more won it: won), and what that does
function Battle.settleGame(sim: any, hostLife: any, lives: any, reports: any): any
	local b = hostLife.battle
	local g = b and b.game
	if not g then
		return reports
	end
	b.game = nil
	local def = defOf(sim, b)
	local n, wins, perfects, timedOut = 0, 0, 0, true
	for _, f in b.fighters do
		local life = lives[f.key]
		if active(b, f) and life and life.alive then
			local input = g.inputs and g.inputs[f.key]
			local r = FightTurns.scoreGame(g, if input then input else nil)
			n += 1
			if r.won then
				wins += 1
			end
			if r.perfect then
				perfects += 1
			end
			if not r.timedOut then
				timedOut = false
			end
		end
	end
	local won = n > 0 and wins >= math.ceil(n / 2)
	local perfect = won and perfects >= n
	local line
	if won then
		local dmg = math.floor(b.maxHp * (if perfect then FightTurns.PERFECT_DAMAGE else FightTurns.WIN_DAMAGE) + 0.5)
		b.hp = math.max(1, b.hp - dmg)
		b.stun = 1
		b.charging, b.charged = nil, nil
		line = (FightTurns.WIN_LINE[g.kind] or "It staggers!") .. string.format(" %d damage.", dmg)
		addLog(b, line, "good")
	else
		local fail = FightTurns.FAIL[g.kind] or FightTurns.FAIL.weakpoint
		line = (if timedOut then "Too slow! " else "") .. fail.line
		if fail.hurt then
			for _, f in b.fighters do
				local life = lives[f.key]
				if active(b, f) and life and life.alive then
					local hp = life.stats[sim.vital] or 0
					local amount = math.min(math.floor(sim:maxHealthOf(life) * fail.hurt + 0.5), hp - 1)
					reports[f.key] = reports[f.key] or sim.newReport()
					f.taken += hurt(sim, life, reports[f.key], amount, def.cause or ("Killed by " .. def.name), nil, hostLife, b)
				end
			end
		elseif fail.fury then
			b.fury = fail.fury
		elseif fail.ward then
			b.ward = fail.ward
		elseif fail.heal then
			b.hp = math.min(b.maxHp, b.hp + math.floor(b.maxHp * fail.heal + 0.5))
		end
		addLog(b, line, "danger")
	end
	b.lastGame = { kind = g.kind, title = g.title, won = won, perfect = perfect, timedOut = timedOut and not won, line = line, turn = b.turn }
	return reports
end

-- (turns mode) the turn plays out: the fighters act (fastest first), the allies, then the boss.
local function resolveTurns(sim: any, hostLife: any, lives: any, into: any?): (any, string?)
	local b = hostLife.battle
	local def = defOf(sim, b)
	local rng = hostLife
	local reports = into or {}
	b.lines, b.did = {}, {}
	b.dealtTurn = 0
	local function reportOf(key: string)
		reports[key] = reports[key] or sim.newReport()
		return reports[key]
	end
	local move = moveDef(def, b, b.next)
	local _coins, _base, _coinPower, phasePower = bossNumbers(def, b)
	local mode = bossMode(b)
	local lands = mode == "move" or mode == "charged"
	local heavyNow = move.heavy == true or mode == "charged"
	local turn: any = { turn = b.turn, move = move.name, moveText = move.text, target = b.target, entries = {}, heavy = heavyNow, stage = b.stage, mode = mode }
	local function seal()
		turn.bossHp, turn.bossMaxHp = b.hp, b.maxHp
		turn.hp, turn.mp = {}, {}
		for _, f in b.fighters do
			local life = lives[f.key]
			turn.hp[f.key] = if life and life.alive then (life.stats[sim.vital] or 0) else 0
			turn.mp[f.key] = f.mp
		end
		for _, a in b.allies or {} do
			turn.hp[a.key] = a.hp
		end
		turn.allies, turn.lines = b.did, b.lines
		b.did, b.lines = nil, nil
	end
	-- who still fights, fastest first (anyone who didn't choose: the sensible thing, a turn
	-- that nobody chose for them is a guard)
	local order = {}
	local command, commandBy = nil, nil
	for _, f in b.fighters do
		local life = lives[f.key]
		if active(b, f) and life and life.alive then
			ensureTurn(sim, f, life)
			local act = f.acted
			if act == nil then
				act = { action = "guard", hit = 0, brace = 0 }
			elseif act.action == "strike" then
				act = { action = "attack", hit = Battle.AUTO_TIMING, brace = Battle.AUTO_TIMING }
			elseif act.action == "recover" then
				act = { action = "potion", hit = 0, brace = 0 }
			elseif act.action == "push" then
				act = Battle.autoChoice(sim, b, f, life)
			end
			f.acted = act
			if act.order and not command then
				command, commandBy = act.order, f.key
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
	local ward = if (b.ward or 0) > 0 then Battle.WARD_MULT else 1

	local struck = {} -- keys the boss's blow is settled for (beaten aside, blocked, or fled)
	local tankShield = nil
	local broke = false
	for _, f in order do
		local life = lives[f.key]
		local report = reportOf(f.key)
		local aimed = lands and (b.target == "all" or b.target == f.key)
		local act = f.acted
		local entry: any = { key = f.key, name = f.name, action = act.action }
		life.scene = b.title or def.name
		f.shield = nil
		if act.action == "flee" then
			f.fled = true
			struck[f.key] = true
			if aimed and not act.clean then
				local dealt = math.floor(((move.power or 8) + phasePower) * 0.5)
				entry.taken = hurt(sim, life, report, dealt, def.cause or ("Killed by " .. def.name), nil, rng, b, f)
			end
			addLog(b, f.name .. " pulls out.", "muted")
		elseif act.action == "potion" then
			f.recovers -= 1
			local heal = math.floor((Rng.int(rng, 10, 16) + math.floor(sim:maxHealthOf(life) * 0.06)) * Battle.POTION_BONUS)
			Effects.apply(sim, life, { [sim.vital or "health"] = heal, sanity = 2 }, report)
			entry.healed = heal
			addLog(b, f.name .. " drinks a potion: +" .. heal .. " Health.", "good")
		elseif act.action == "guard" then
			f.guard = true
			f.steady = true
			entry.guard = true
			addLog(b, f.name .. " guards.", "muted")
		elseif act.action == "attack" or act.action == "skill" then
			local s = act.skill
			local role = s and s.role or "attack"
			if s then
				f.mp = math.max(0, (f.mp or 0) - (s.cost or 0))
				entry.skill, entry.role = s.name, s.role
			end
			local _way, odds, statKey = bestWay(sim, b, def, move, f, life, aimed)
			statKey = statKey or (sim.roles and sim.roles.fight) or "strength"
			local t = act.hit or 0
			entry.grade = FightTurns.grade(t)
			local mult = FightTurns.hitMult(t) * ward
			if t >= FightTurns.PERFECT then
				entry.crit = true
			end
			local d = 0
			if role == "attack" or role == "power" then
				local skillMult = if role == "power" then FightTurns.power(s and s.tier) else 1
				if aimed then
					-- a blow against its blow: win it and yours lands and theirs doesn't
					local p = odds * Battle.TURNS_ODDS * (if mode == "charged" then 0.6 else 1)
					local won = Rng.chance(rng, FightTurns.oddsWith(p, t, if role == "power" then FightTurns.POWER_ODDS else 0))
					entry.won = won
					if won then
						d = math.floor(blow(life, statKey, true, false, f.steady) * mult * skillMult + 0.5)
						struck[f.key] = true
						addLog(b, string.format("%s %s: %d damage.%s", f.name, if s then "uses " .. s.name else "beats its blow aside", d, if entry.crit then " Critical!" else ""), "good")
					else
						d = blow(life, statKey, false, false, f.steady)
						if s then
							d += math.floor(blow(life, statKey, true, true, false) * 0.3)
						end
						addLog(b, f.name .. " is pushed back" .. (if d > 0 then " (" .. d .. " damage)" else "") .. ".", "danger")
					end
				else
					entry.won = true
					entry.free = true
					d = math.floor(blow(life, statKey, true, true, f.steady) * mult * skillMult + 0.5)
					addLog(b, string.format("%s %s: %d damage.%s", f.name, if s then "uses " .. s.name else "hits it while it's busy", d, if entry.crit then " Critical!" else ""), "good")
				end
			elseif role == "break" then
				d = math.floor(blow(life, statKey, true, true, f.steady) * 0.9 * mult + 0.5)
				entry.won = true
				if mode == "gather" or mode == "charged" then
					broke = true
				elseif aimed then
					struck[f.key] = true
					entry.blocked = true
				end
				addLog(b, string.format("%s uses %s: %d damage.", f.name, s.name, d), "good")
			elseif role == "weaken" then
				d = math.floor(blow(life, statKey, true, true, f.steady) * 0.6 * mult + 0.5)
				entry.won = true
				b.weak = 2 -- (this turn's blow and the next one: it counts down at the turn's end)
				addLog(b, string.format("%s uses %s: %d damage, and it's weaker for a while.", f.name, s.name, d), "good")
			elseif role == "shield" then
				local take = FightTurns.shieldTake(s.tier)
				f.shield = take
				if f.class == "tanker" then
					tankShield = math.min(tankShield or 1, take + 0.15)
				end
				addLog(b, string.format("%s uses %s.", f.name, s.name), "good")
			elseif role == "heal" then
				local share = FightTurns.healShare(s.tier)
				local heal = math.floor(sim:maxHealthOf(life) * share + 0.5)
				Effects.apply(sim, life, { [sim.vital or "health"] = heal }, report)
				entry.healed = heal
				if f.class == "healer" then
					for _, other in order do
						local ol = lives[other.key]
						if other ~= f and ol and ol.alive then
							local h = math.floor(sim:maxHealthOf(ol) * share * 0.7 + 0.5)
							Effects.apply(sim, ol, { [sim.vital or "health"] = h }, reportOf(other.key))
						end
					end
					for _, a in b.allies or {} do
						if not a.down then
							a.hp = math.min(a.maxHp, a.hp + math.floor(a.maxHp * 0.25))
						end
					end
				end
				addLog(b, string.format("%s uses %s: +%d Health.", f.name, s.name, heal), "good")
			end
			if d > 0 then
				b.hp = math.max(0, b.hp - d)
				f.dealt += d
				b.dealtTurn += d
				entry.dealt = d
				sim:tally(life, "battleStrikes")
			end
			if role ~= "shield" and role ~= "heal" then
				f.steady = false
			end
		end
		entry.braced = FightTurns.grade(act.brace or 0)
		table.insert(turn.entries, entry)
		if b.hp <= 0 then
			break
		end
	end
	if tankShield then
		for _, f in order do
			f.shield = math.min(f.shield or 1, tankShield)
		end
		for _, a in b.allies or {} do
			a.shielded = true
		end
	end

	-- the party's turn, with the order it was given
	if b.allies and b.hp > 0 then
		for _, a in b.allies do
			if not a.down and b.hp > 0 then
				allyAct(sim, b, a, lives, order, rng, reportOf, command, commandBy)
			end
		end
	end
	turn.command = command

	if b.hp <= 0 then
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
				f.guard, f.acted, f.steady, f.shield = false, nil, false, nil
				f.hurtAt = nil
				if active(b, f) and life and life.alive then
					local heal = math.floor(sim:maxHealthOf(life) * (if healer then 0.26 else 0.16))
					Effects.apply(sim, life, { [sim.vital or "health"] = heal }, reportOf(f.key))
					f.mp = math.min(f.mpMax or 100, (f.mp or 0) + math.floor((f.mpMax or 100) * 0.4))
				end
			end
			for _, a in b.allies or {} do
				a.shielded = nil
			end
			b.charging, b.charged, b.stun, b.fury, b.weak, b.ward, b.game = nil, nil, nil, nil, nil, nil, nil
			b.stage += 1
			enterStage(sim, b, rng)
			seal()
			b.last = turn
			b.turn += 1
			pickNext(sim, b, rng)
			return reports
		end
		turn.finisher = isEndBoss(b, def)
		seal()
		b.last = turn
		local done: any = Battle.finish(sim, hostLife, lives, "won", reports)
		return done, nil
	end

	-- a charge knocked out of it: a break, or a hard enough turn
	if (mode == "gather" or mode == "charged") and (broke or b.dealtTurn >= b.maxHp * Battle.BREAK_SHARE) then
		b.charging, b.charged = nil, nil
		turn.broke = true
		lands = false
		addLog(b, "You knock it out of its charge!", "good")
	end

	-- a phase change, once it's hurt enough; an end boss's brings a boss moment
	local nextPhase = def.phases and def.phases[b.phase]
	if nextPhase and b.hp <= b.maxHp * (nextPhase.at or 0.5) then
		b.phase += 1
		turn.phase = b.phase
		addLog(b, nextPhase.line or (def.name .. " changes."), "danger")
		if isEndBoss(b, def) then
			b.game = FightTurns.gameFor(FightTurns.familyOf(def, b.boss), b.phase, rng)
			turn.game = b.game.kind
		end
	end

	-- the boss's turn
	local spared = {}
	if mode == "stunned" then
		b.stun = math.max(0, (b.stun or 1) - 1)
		addLog(b, def.name .. " is stunned and can't move.", "good")
	elseif mode == "gather" and not turn.broke then
		b.charging = nil
		b.charged = true
		addLog(b, def.name .. " gathers its strength for " .. (move.name or "a huge blow") .. "!", "danger")
	elseif lands then
		local power = Battle.turnsPower(def, (move.power or 8) + phasePower)
		if mode == "charged" then
			power = math.floor(power * Battle.CHARGE_MULT + 0.5)
			b.charged = nil
		end
		if (b.fury or 0) > 0 then
			power = math.floor(power * Battle.FURY_MULT + 0.5)
		end
		if (b.weak or 0) > 0 then
			power = math.max(1, math.floor(power * Battle.WEAK_MULT + 0.5))
		end
		turn.power = power
		if b.allies then
			local aimedAt = b.target and b.target ~= "all" and fighterOf(b, b.target)
			if aimedAt and not struck[b.target] then
				for _, a in b.allies do
					local always = command == "protect" and commandBy == b.target
					if not a.down and a.guarding and a.class == "tanker" and (always or Rng.chance(rng, 0.5)) then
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
					if a.shielded then
						dmg = math.ceil(dmg * 0.4)
					end
					local took = allyTake(b, a, dmg)
					addLog(b, string.format("%s: %s (%d to %s).", def.name, move.name or "a blow", took, a.name), "danger")
				end
			end
		end
		for _, f in order do
			local life = lives[f.key]
			if active(b, f) and life.alive and not struck[f.key] and not spared[f.key] and (b.target == "all" or b.target == f.key) then
				local dmg = power
				local brace = f.acted and f.acted.brace or 0
				if f.guard then
					dmg = math.ceil(dmg * FightTurns.guardTake(if heavyNow then brace else 0))
				elseif heavyNow then
					dmg = math.ceil(dmg * FightTurns.dodgeTake(brace))
				end
				if f.shield then
					dmg = math.ceil(dmg * f.shield)
				end
				local taken = hurt(sim, life, reportOf(f.key), dmg, def.cause or ("Killed by " .. def.name), move.condition, rng, b, f)
				f.taken += taken
				for _, e in turn.entries do
					if e.key == f.key then
						e.taken = (e.taken or 0) + taken
					end
				end
				addLog(b, def.name .. ": " .. (move.name or "a blow") .. " (" .. taken .. " to " .. f.name .. ").", "danger")
				if not life.alive or f.down then
					f.down = true
					addLog(b, f.name .. (if life.alive then " is pulled out." else " goes down."), "danger")
				end
			end
		end
	end
	for _, k in { "fury", "weak", "ward" } do
		if (b[k] or 0) > 0 then
			b[k] -= 1
		end
	end
	for _, a in b.allies or {} do
		a.shielded = nil
	end
	for _, f in b.fighters do
		f.guard = false
		f.acted = nil
		f.ready = false
		if f.mpMax then
			f.mp = math.min(f.mpMax, (f.mp or 0) + math.floor(f.mpMax * FightTurns.MP_REGEN + 0.5))
		end
	end
	seal()
	b.last = turn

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
	-- the charged blow keeps its target (another, if they're gone); everything else is a new move
	if b.charged then
		local t = b.target and b.target ~= "all" and fighterOf(b, b.target)
		local ta = b.target and allyOf(b, b.target)
		if b.target ~= "all" and not ((t and active(b, t)) or (ta and not ta.down)) then
			for _, f in b.fighters do
				if active(b, f) then
					b.target = f.key
					break
				end
			end
		end
	elseif not (b.stun and b.stun > 0) then
		pickNext(sim, b, rng)
	end
	return reports
end
Battle.resolveTurns = resolveTurns

-- (turns mode) what the viewer can do this turn, and what's coming
local function turnsView(sim: any, b: any, def: any, move: any, phasePower: number, me: any, myLife: any, viewerKey: string?): any
	local mode = bossMode(b)
	local lands = mode == "move" or mode == "charged"
	local info = FightTurns.incoming(mode, move.heavy == true, move.target == "all")
	local power = Battle.turnsPower(def, (move.power or 8) + phasePower)
	if mode == "charged" or mode == "gather" then
		power = math.floor(power * Battle.CHARGE_MULT + 0.5)
	end
	if (b.fury or 0) > 0 then
		power = math.floor(power * Battle.FURY_MULT + 0.5)
	end
	if (b.weak or 0) > 0 then
		power = math.max(1, math.floor(power * Battle.WEAK_MULT + 0.5))
	end
	local aimed = b.target == "all" or b.target == viewerKey
	local incoming = {
		kind = info.kind,
		word = info.word,
		tip = info.tip,
		name = if mode == "stunned" then "Stunned" else move.name,
		text = move.text,
		power = if mode == "stunned" then 0 else power,
		mine = aimed and mode ~= "stunned",
		all = b.target == "all",
		fury = (b.fury or 0) > 0 or nil,
		weak = (b.weak or 0) > 0 or nil,
		ward = (b.ward or 0) > 0 or nil,
	}
	local out: any = {
		mode = mode,
		incoming = incoming,
		game = gameView(b.game),
		lastGame = b.lastGame,
		turn = b.turn,
	}
	if not (me and myLife and myLife.alive and active(b, me)) then
		return out
	end
	ensureTurn(sim, me, myLife)
	out.mp, out.mpMax, out.potions = me.mp, me.mpMax, me.recovers
	out.chosen = me.acted ~= nil
	out.brace = lands and aimed and (move.heavy == true or mode == "charged")
	out.bar = FightTurns.bar(b.turn * 31 + #b.log + (tonumber(viewerKey) or 0))
	local skills = {}
	local any = false
	for _, s in FightTurns.skillsOf(sim, myLife, me.class or nil, me.mpMax) do
		local ok = (me.mp or 0) >= s.cost
		any = any or ok
		table.insert(skills, { id = s.id, name = s.name, role = s.role, word = s.word, cost = s.cost, desc = s.desc, tier = s.tier, enabled = ok })
	end
	out.skills = skills
	local _way, odds, statKey = bestWay(sim, b, def, move, me, myLife, lands and aimed)
	local hit = if statKey then blow(myLife, statKey, true, not (lands and aimed), me.steady) else 0
	local heal = math.floor((13 + math.floor(sim:maxHealthOf(myLife) * 0.06)) * Battle.POTION_BONUS)
	local actions = {
		{ id = "attack", name = "Attack", desc = if lands and aimed then "Hit it before it hits you." else "A free hit while it's busy.", hit = hit, odds = if lands and aimed then odds * Battle.TURNS_ODDS else nil, timing = true },
		{ id = "skill", name = "Skill", desc = "Use a class skill. Costs MP.", enabled = any },
		{ id = "guard", name = "Guard", desc = "Take much less from its blow. Your next hit is stronger." },
		{ id = "potion", name = "Potion", desc = string.format("Heal about %d Health. Uses your turn.", heal), left = me.recovers, enabled = (me.recovers or 0) > 0 },
	}
	if b.allies then
		table.insert(actions, { id = "order", name = "Orders", desc = "Tell your party what to do." })
		local orders = {}
		for _, o in FightTurns.ORDERS do
			table.insert(orders, { id = o.id, name = o.name, desc = o.desc })
		end
		out.orders = orders
	end
	table.insert(actions, { id = "flee", name = "Pull out", desc = if b.checkpoint == "start" and b.turn == 1 then "Leave before it starts." elseif aimed and lands then "Leave the fight, taking a parting blow." else "Leave the fight." })
	out.actions = actions
	return out
end
Battle.turnsView = turnsView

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
				f.acted = if b.turns then Battle.autoChoice(sim, b, f, life) else Battle.pick(sim, b, f, life)
			end
		end
		-- (turns mode) a fight left to play itself lets a boss moment pass
		if b.turns and b.game then
			b.game = nil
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

-- one fighter's own part of the end: what the choice gives or costs lands on their life. Returns the money
-- it brought them
local function settle(sim: any, b: any, def: any, choice: any, f: any, life: any, outcome: string, report: any): number
	local gained = 0
	life.scene = b.title or def.name
	f.moneyBefore = life.money
	if life.alive and outcome == "won" and not f.fled then
		sim:tally(life, "bossesBeaten")
		sim:push(life, report, { kind = "event", title = "Victory", text = def.name .. " is down." })
		local moneyBefore = life.money
		local win = (choice and choice.win) or def.win
		-- (BitLeveling) carried through a Gate over your rank: your share of what it gives
		-- (Engine/Carry; server/HunterLive/Dungeon sets f.carried)
		if type(f.carried) == "number" and f.carried < 1 then
			win = sim:scaledResult(win, f.carried, 1)
			sim:push(life, report, { kind = "system", tone = "neutral", text = f.shareWord or string.format("You were carried through it: you keep %d%% of what the raid pays.", math.floor(f.carried * 100 + 0.5)) })
		end
		Effects.apply(sim, life, win, report)
		gained = math.max(0, life.money - moneyBefore)
	elseif life.alive and f.fled then
		Effects.apply(sim, life, (choice and choice.fled) or def.fled or { sanity = -4, log = "You got out. Not everyone does." }, report)
	elseif life.alive and outcome ~= "won" then
		Effects.apply(sim, life, (choice and choice.lose) and Battle.withoutHealth(choice.lose, sim.vital) or { sanity = -6 }, report)
	end
	-- (pack.lifeLoops) who hears about it, and the bank's tenth if there's a debt
	local loops = sim.pack.lifeLoops
	if loops and life.alive then
		report.loan, report.homeWord = loops.afterGate(sim, life, outcome == "won" and not f.fled, report, life.money - (f.moneyBefore or life.money))
	end
	life.scene = nil
	life.battleWith = nil
	if life.battle ~= b then
		life.battleDone = nil -- (that was a fight of their own, some time ago)
	end
	report.battleDone = { outcome = outcome, boss = def.name }
	return gained
end

-- (BitLeveling) somebody who went in on another's card: the Gate is on their record too (sim.partyHook).
-- waits: their next cards only come if the letter for a higher rank is one of them
local function walked(sim: any, b: any, def: any, f: any, life: any, with: any, event: any, inc: any, outcome: string, report: any, waits: boolean)
	local won = outcome == "won" and not f.fled
	-- (f.carry: the share of someone under the Gate's rank, Engine/Carry: half at one rank over)
	sim.partyHook(sim, life, with, event, inc, won, report, type(f.carry) == "number" and f.carry < 0.5)
	if sim.pack.journey and sim.pack.journey.afterBattle then
		sim.pack.journey.afterBattle(sim, life, { outcome = if won then "won" elseif f.fled then "fled" else outcome, boss = def.name, id = b.boss, potions = math.max(0, RECOVERS - (f.recovers or RECOVERS)) }, event)
	end
	if waits and life.flags.hw_reassess_waiting and not life.pending then
		sim:advance(life, report or sim.newReport())
	end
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
	-- (whoever left it early has had their part: Battle.part)
	lives = table.clone(lives)
	for _, f in b.fighters do
		-- (pulled out of a safe Gate: the healers see to them before they walk home)
		local pulled = b.safe and f.down and lives[f.key]
		if pulled and pulled.alive and type(pulled.stats[sim.vital]) == "number" then
			pulled.stats[sim.vital] = math.max(pulled.stats[sim.vital], math.floor(sim:maxHealthOf(pulled) * 0.15))
		end
		if f.settled then
			lives[f.key] = nil
		end
	end
	-- (a fight that was passed on: whoever's card and party it was, if they are still in it. Battle.pass)
	local owner = if b.owner then lives[b.owner] else hostLife
	local ownerGained = 0
	for _, f in b.fighters do
		local life = lives[f.key]
		if life then
			local report = reports[f.key] or sim.newReport()
			reports[f.key] = report
			local gained = settle(sim, b, def, choice, f, life, outcome, report)
			if life == owner then
				ownerGained = gained
			end
		end
	end
	-- (v0.19) the party that fought beside the host: what it cost them, and their shares
	if owner then
		local key = tostring(owner.id)
		if b.allies then
			reports[key] = reports[key] or sim.newReport()
			Party.afterBattle(sim, owner, b, outcome, reports[key], ownerGained)
		end
		if owner.party then
			owner.party.on = nil
		end
	end
	-- (the Hunter's Journal) which boss, and how many potions the host drank: a clean clear is none
	local potions = 0
	for _, f in b.fighters do
		if lives[f.key] == hostLife then
			potions = math.max(0, RECOVERS - (f.recovers or RECOVERS))
		end
	end
	hostLife.battleDone = { outcome = outcome, boss = def.name, id = b.boss, potions = potions, last = b.last, log = b.log, turns = b.turns, finisher = if outcome == "won" and b.last and b.last.finisher then true else nil }
	hostLife.battle = nil
	-- (BitLeveling) which Gate it was, as the host's card knows it (the card's end forgets it)
	local slot = if b.owner then b.card else event and hostLife.gw and hostLife.gw.byEvent and hostLife.gw.byEvent[event.id]
	local inc = slot and slot.inc
	-- (passed on: the card went with the fight. Back in its owner's hands for a moment, to be closed like any
	-- other; if they have another of that kind by now, this one is only a Gate they walked with somebody)
	local closes = owner ~= nil
	if owner and b.owner and slot then
		local held = owner.gw and owner.gw.byEvent
		closes = held ~= nil and held[event.id] == nil
		if closes then
			held[event.id] = slot
		end
	end
	-- (BitLeveling) the card the fight came from learns how it went (Engine/HunterWorld.afterChoice)
	if closes and owner and sim.battleHook and event and choice then
		sim.battleHook(sim, owner, event, choice, outcome, reports[tostring(owner.id)])
	end
	-- (true: it's on their record as a Gate walked with somebody, further down)
	local function walks(life: any): boolean
		return sim.partyHook ~= nil and inc ~= nil and life.alive == true and not (life == owner and closes)
	end
	if sim.pack.journey and sim.pack.journey.afterBattle then
		if not walks(hostLife) then
			sim.pack.journey.afterBattle(sim, hostLife, hostLife.battleDone, event)
		end
		if owner and owner ~= hostLife and not walks(owner) then
			sim.pack.journey.afterBattle(sim, owner, { outcome = outcome, boss = def.name, id = b.boss, potions = 0 }, event)
		end
	end
	-- (BitLeveling) the others in the party: the Gate is on their record too, counts toward their own next
	-- rank, and the letter for it comes to them like the host's (Engine/HunterWorld.walkedWith)
	for _, f in b.fighters do
		local life = lives[f.key]
		if life and walks(life) then
			-- (whoever leads it now went in with the one whose card it was)
			walked(sim, b, def, f, life, if life == hostLife then { first = b.ownerName } else hostLife, event, inc, outcome, reports[f.key], life ~= hostLife)
		end
	end
	-- the host's year goes on (anything queued behind the fight), and that of whoever's card it was
	for _, life in { hostLife, if owner ~= hostLife then owner else nil } do
		if life.alive then
			sim:advance(life, reports[tostring(life.id)] or sim.newReport())
		end
	end
	return reports
end

-- SOMEBODY IS OUT OF IT BEFORE IT ENDS, and the others go on (server/HunterLive/GatePass): their own part
-- is settled now, once, as a fight they pulled out of. `life` isn't the one the fight is on (Battle.pass
-- first, if it was). Returns their report.
function Battle.part(sim: any, hostLife: any, life: any, report: any?): any
	local b = hostLife and hostLife.battle
	local f = b and fighterOf(b, tostring(life.id))
	local mine = report or sim.newReport()
	if not f or f.settled then
		return mine
	end
	local def = defOf(sim, b)
	local event = b.eventId and sim.eventsById[b.eventId]
	local choice = event and event.choices and event.choices[b.choice or 0]
	f.fled, f.settled = true, true
	settle(sim, b, def, choice, f, life, "fled", mine)
	local key = tostring(life.id)
	local slot = if b.owner then b.card else event and hostLife.gw and hostLife.gw.byEvent and hostLife.gw.byEvent[event.id]
	if b.owner == key then
		-- (it was their card, and their party: both are done with them)
		if b.allies then
			Party.afterBattle(sim, life, b, "fled", mine, 0)
		end
		if life.party then
			life.party.on = nil
		end
		local held = life.gw and life.gw.byEvent
		if slot and held and held[event.id] == nil then
			held[event.id] = slot
		end
		if sim.battleHook and event and choice then
			sim.battleHook(sim, life, event, choice, "fled", mine)
		end
		if sim.pack.journey and sim.pack.journey.afterBattle then
			sim.pack.journey.afterBattle(sim, life, { outcome = "fled", boss = def.name, id = b.boss, potions = 0 }, event)
		end
	elseif sim.partyHook and slot and slot.inc and life.alive then
		walked(sim, b, def, f, life, hostLife, event, slot.inc, "fled", mine, true)
	end
	life.battleDone = { outcome = "fled", boss = def.name, id = b.boss, potions = 0 }
	if life.alive then
		sim:advance(life, mine)
	end
	return mine
end

-- THE FIGHT GOES TO SOMEBODY ELSE IN IT: it lives on their life from now on. The card it came from (and whose
-- it was) goes with it, so nothing of it waits on the old life: their next Gate of that kind opens like any
-- other. lives: everybody still in it.
function Battle.pass(sim: any, from: any, to: any, lives: { any }, fight: any?): boolean
	local b = fight or (from and from.battle)
	if not b or b.outcome or to == from or not to.alive or not fighterOf(b, tostring(to.id)) then
		return false
	end
	if not b.owner then
		local gw = from.gw
		local id = b.eventId
		b.owner, b.ownerName = tostring(from.id), from.first
		-- (they have another fight of that kind by now: the card on their life is that one's)
		if id and not (from.battle and from.battle ~= b and from.battle.eventId == id) then
			if gw and gw.byEvent then
				b.card = gw.byEvent[id]
				gw.byEvent[id] = nil
				gw.tokens = nil
			end
			if from.flags then
				from.flags["hw_on_" .. id] = nil
			end
		end
		if from.party then
			from.party.on = nil
		end
	end
	if from.battle == b then
		from.battle = nil
	end
	to.battle, to.battleWith = b, nil
	for _, life in lives do
		if life ~= to and life ~= from then
			life.battleWith = tostring(to.id)
		end
	end
	addLog(b, (to.first or "Someone") .. " leads now.", "good")
	return true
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
			mp = f.mp,
			mpMax = f.mpMax,
			class = if f.class then f.class else nil,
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
		-- (turns mode) your actions this turn, and what's coming
		turns = if b.turns then turnsView(sim, b, def, move, phasePower, me, myLife, viewerKey) else nil,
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

-- (a level said straight out: a fight somebody measured, not one that is reckoned from the card's own numbers)
function Battle.threatAt(level: number): any
	local n = math.clamp(math.floor(level + 0.5), 1, #THREAT)
	return { level = n, word = THREAT[n][2], line = THREAT[n][3] }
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
