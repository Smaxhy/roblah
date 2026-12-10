--[[
	DUELS IN TURNS (v0.17): two players, both choosing every turn, choices hidden until both
	have chosen (or the wait runs out). The server keeps the duel (server/Duels.luau); this
	module is the rules, so the same fight can be played in tests without a server.

	Every turn each side picks one:
	  strike <approach>   any way of fighting the life has (Overpower, a technique, an arm,
	                      Hardblood...). Strike against strike is a real clash (Clash.resolve):
	                      the winner's blow lands, the loser's doesn't.
	  guard               takes less than half of a strike, and steadies your next blow.
	                      Beaten by a feint.
	  feint               a bluff: beats a guard (lands in full, and breaks their steadiness),
	                      but a strike catches you in it.
	  recover             patch up, twice a duel.
	  yield               it's over, and you lost.
	A friendly duel ends at first real blood: when someone is down to 40% of what they started
	with. A blood duel (both players turned rough play on) goes to the end, and a life can end
	in it. Afterwards each life takes a share of what it took (Pvp.finish).

	duel = { blood, turn, sides = { [key] = side }, order = { keyA, keyB }, log, last, outcome,
	         winner, done }
	side = { key, name, full, hp, start, floor, recovers, steady, action, approach, taken, dealt }
]]

local Rng = require(script.Parent.Rng)
local Clash = require(script.Parent.Clash)
local Effects = require(script.Parent.Effects)
local FightTurns = require(script.Parent.FightTurns)

local Pvp = {}

local LOG_KEEP = 16
local RECOVERS = 2

-- (`by` and `kind` say whose line it is: Pvp.view colours it for whoever is looking)
local function addLog(d, text: string, tone: string?, by: string?, kind: string?)
	table.insert(d.log, { text = text, tone = tone, by = by, kind = kind })
	while #d.log > LOG_KEEP do
		table.remove(d.log, 1)
	end
end

local function keyOf(life): string
	return tostring(life.id)
end

function Pvp.start(sim: any, a: any, b: any, blood: boolean?): any
	local function side(life)
		local hp = life.stats[sim.vital] or 0
		return {
			key = keyOf(life),
			name = life.first or "Someone",
			full = (life.first or "") .. " " .. (life.last or ""),
			hp = hp,
			start = hp,
			-- a friendly duel stops at first real blood: 40% of where you started
			floor = if blood then 0 else math.floor(hp * 0.4),
			recovers = RECOVERS,
			steady = false,
			taken = 0,
			dealt = 0,
		}
	end
	local d = {
		v = 1,
		blood = blood == true,
		turn = 1,
		sides = { [keyOf(a)] = side(a), [keyOf(b)] = side(b) },
		order = { keyOf(a), keyOf(b) },
		log = {},
		rng = { rng = math.random(1, 2147483646) },
		-- (pack.raid.turns) fought by hand: attack, skills, guard, potions, timing taps
		turns = (sim.pack.raid ~= nil and sim.pack.raid.turns == true) or nil,
	}
	addLog(d, string.format("%s and %s face each other.%s", a.first, b.first, if d.blood then " Rough play: this goes to the end." else " First real blood ends it."), "muted")
	return d
end

local function other(d, key: string): string
	return if d.order[1] == key then d.order[2] else d.order[1]
end

-- the stat a strike is made with: the approach's own (the City fights by stat), or, in a pack
-- whose approaches are ways of going about one fight (the original pack's Steady, Reckless
-- and Careful), the pack's fight stat, as its one-roll duels always used
local function strikeStat(sim: any, a: any): string?
	if not a or a.bloodless then
		return nil
	end
	return a.stat or sim.roles.fight
end

local function canStrike(sim: any, life: any, a: any): boolean
	local stat = strikeStat(sim, a)
	return stat ~= nil and sim:approachOpen(life, a, { fight = true, stat = stat })
end

-- a feint finds the gap in a guard: the feinter's quickest stat (Speed, or their wits)
local function feintStat(sim: any, life: any): string
	local quick, wits = sim.roles.speed, sim.roles.work
	if quick and (life.stats[quick] or 0) >= (life.stats[wits] or 0) then
		return quick
	end
	return wits or sim.roles.fight
end

-- the way of fighting an opponent would most likely use: the open one on their best stat
local function bestApproach(sim: any, life: any): string?
	if life and life.npc then
		return nil -- (someone the game plays fights by its own numbers)
	end
	local best, bestV = nil, -1
	for _, id in (sim.pack.approaches and sim.pack.approaches.order) or {} do
		local a = sim.pack.approaches[id]
		if canStrike(sim, life, a) then
			local v = life.stats[strikeStat(sim, a) :: string] or 0
			if v > bestV then
				best, bestV = id, v
			end
		end
	end
	return best
end

local function sideFor(sim: any, life: any, approachId: string?): any
	if life and life.npc then
		return Clash.foeSide(life.clash or {}), sim.roles.fight
	end
	local a = approachId and sim.pack.approaches[approachId]
	local stat = strikeStat(sim, a) or sim.roles.fight
	return sim:clashSides(life, { stat = stat, fight = true, fixed = true }, approachId), stat
end

-- how hard a blow lands: like a boss battle's, from the stat it was struck with
local function blow(life: any, stat: string, steady: boolean, mult: number): number
	local v = (life.stats and life.stats[stat]) or 0
	local d = 12 + math.floor(v / 5) + (if steady then 4 else 0)
	return math.max(1, math.floor(d * mult))
end

-- what a side may do this turn: every way of fighting it has, and the rest
function Pvp.options(sim: any, d: any, lives: any, key: string): any
	local me = d.sides[key]
	local life = lives[key]
	local foeLife = lives[other(d, key)]
	if not me or not life or d.done or me.action then
		return nil
	end
	if d.turns then
		return Pvp.turnOptions(sim, d, lives, key)
	end
	local list = {}
	local theirs = foeLife and sideFor(sim, foeLife, bestApproach(sim, foeLife))
	-- (raid mode: nobody picks a way of fighting off a list. One Strike, fought the way this
	-- duellist fights best; the duel is in the strike, the guard and the feint.)
	local auto = sim.pack.raid ~= nil and sim.pack.raid.auto == true
	if auto then
		local id = bestApproach(sim, life)
		local a = id and sim.pack.approaches[id]
		if a then
			local stat = strikeStat(sim, a) :: string
			local mine = sideFor(sim, life, id)
			local odds = if theirs then Clash.estimate(mine, theirs, 160) else nil
			table.insert(list, { action = "strike", approach = id, name = "Strike", stat = stat, odds = odds, hit = blow(life, stat, me.steady, 1), desc = "Meets their strike head on; catches a feint. A guard blunts it." })
		end
	end
	for _, id in (if auto then {} else (sim.pack.approaches and sim.pack.approaches.order) or {}) :: { any } do
		local a = sim.pack.approaches[id]
		if canStrike(sim, life, a) then
			local stat = strikeStat(sim, a) :: string
			local mine = sideFor(sim, life, id)
			local odds = if theirs then Clash.estimate(mine, theirs, 160) else nil
			table.insert(list, { action = "strike", approach = id, name = a.name, stat = stat, odds = odds, hit = blow(life, stat, me.steady, 1), color = a.color })
		end
	end
	table.insert(list, { action = "guard", name = "Guard", desc = "A strike does under half. Your next blow is steadier. A feint gets past it." })
	table.insert(list, { action = "feint", name = "Feint", desc = "Beats a guard and breaks it. A strike catches you in it." })
	local heal = 10 + math.floor(sim:maxHealthOf(life) * 0.06)
	table.insert(list, { action = "recover", name = "Patch up", desc = string.format("Heal about %d. %d left.", heal + 3, me.recovers), left = me.recovers, enabled = me.recovers > 0 })
	table.insert(list, { action = "yield", name = "Yield", desc = "It's over, and you lost." })
	return list
end

-- one side's choice for this turn. Returns true when both have chosen (time to resolve).
function Pvp.choose(sim: any, d: any, lives: any, key: string, action: string, approach: string?, extra: any?): (boolean, string?)
	local me = d.sides[key]
	if not me or d.done then
		return false, "There's no duel going on."
	end
	if me.action then
		return false, "You've already chosen this turn."
	end
	local life = lives[key]
	if d.turns then
		local ok, why = Pvp.chooseTurn(sim, d, lives, key, action, extra)
		if not ok then
			return false, why
		end
		-- (someone the game plays chooses once you have)
		if d.npc and d.npc ~= key then
			Pvp.npcPick(sim, d, lives)
		end
		return d.sides[other(d, key)].action ~= nil, nil
	end
	if action == "strike" and sim.pack.raid and sim.pack.raid.auto then
		approach = bestApproach(sim, life)
	end
	if action == "strike" then
		local a = approach and sim.pack.approaches[approach]
		if not canStrike(sim, life, a) then
			return false, "You can't fight that way."
		end
	elseif action == "recover" then
		if me.recovers <= 0 then
			return false, "Nothing left to patch up with."
		end
	elseif action ~= "guard" and action ~= "feint" and action ~= "yield" then
		return false, "Pick a move."
	end
	me.action = action
	me.approach = if action == "strike" then approach else nil
	return d.sides[other(d, key)].action ~= nil, nil
end

local function hit(d, side, amount: number)
	amount = math.max(0, math.floor(amount))
	side.hp = math.max(0, side.hp - amount)
	side.taken += amount
	return amount
end


-- ── DUELS IN TURNS, FOUGHT BY HAND (pack.raid.turns) ──────────────────────────────────────────
--[[
	The same turn screen as a boss fight (Engine/FightTurns): each turn both sides pick attack,
	a class skill (costs MP), guard, a potion or give up. An attack or a skill carries its
	timing tap (extra.timing.hit), a guard its brace tap (extra.timing.guard); the server clamps
	both. When both attack, one gets through: the odds are the two sides' own (Clash.estimate),
	moved by a power skill (+), a break or weaken (-), and by whose tap was better. A guard
	takes much less of a blow; a break skill goes through a guard or a shield. A weaken makes
	the other side's next two turns' blows softer. Against an NPC (Pvp.startNpc), the NPC
	chooses for itself, with average hands; timing moments are the player's only.
]]
Pvp.DUEL_TAP = 0.2 -- how much a better tap moves the odds when both attack
Pvp.POTION_BONUS = 1.35

local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local function classOf(life: any): string?
	if life and life.npc then
		return life.class
	end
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

local function maxHpOf(sim: any, life: any): number
	if life and life.npc then
		return life.maxHp or 100
	end
	return sim:maxHealthOf(life)
end

local function ensureSide(sim: any, s: any, life: any)
	if s.mpMax == nil then
		s.mpMax = if life and life.npc then 100 else FightTurns.mpMax(sim, life)
		s.mp = s.mpMax
	end
	if s.class == nil then
		s.class = classOf(life) or false
	end
end

local function sideSkills(sim: any, s: any, life: any): { any }
	ensureSide(sim, s, life)
	return FightTurns.skillsOf(sim, if life and life.npc then { traits = {} } else life, s.class or nil, s.mpMax)
end

function Pvp.turnOptions(sim: any, d: any, lives: any, key: string): any
	local me = d.sides[key]
	local life = lives[key]
	local foeLife = lives[other(d, key)]
	if not me or not life or d.done or me.action then
		return nil
	end
	ensureSide(sim, me, life)
	local id = bestApproach(sim, life)
	local stat = id and strikeStat(sim, sim.pack.approaches[id]) or sim.roles.fight
	local odds = nil
	if foeLife then
		local mine = sideFor(sim, life, id)
		local theirs = sideFor(sim, foeLife, bestApproach(sim, foeLife))
		odds = Clash.estimate(mine, theirs, 160)
	end
	local any = false
	for _, s in sideSkills(sim, me, life) do
		if (me.mp or 0) >= s.cost then
			any = true
		end
	end
	local heal = math.floor((13 + math.floor(maxHpOf(sim, life) * 0.06)) * Pvp.POTION_BONUS)
	return {
		{ id = "attack", action = "attack", name = "Attack", desc = "Hit them. If you both attack, the better hit gets through.", odds = odds, hit = blow(life, stat, me.steady, 1), timing = true },
		{ id = "skill", action = "skill", name = "Skill", desc = "Use a class skill. Costs MP.", enabled = any },
		{ id = "guard", action = "guard", name = "Guard", desc = "Take much less from their hit. Your next hit is stronger." },
		{ id = "potion", action = "potion", name = "Potion", desc = string.format("Heal about %d Health. Uses your turn.", heal), left = me.recovers, enabled = me.recovers > 0 },
		{ id = "yield", action = "yield", name = "Give up", desc = "End the duel. They win." },
	}
end

-- (turns mode) a side's choice: action, skill, timing (clamped)
function Pvp.chooseTurn(sim: any, d: any, lives: any, key: string, action: string, extra: any?): (boolean, string?)
	local me = d.sides[key]
	local life = lives[key]
	ensureSide(sim, me, life)
	if action == "strike" or action == "feint" then
		action = "attack"
	elseif action == "recover" then
		action = "potion"
	end
	extra = if type(extra) == "table" then extra else {}
	local timing = if type(extra.timing) == "table" then extra.timing else {}
	local skill = nil
	if action == "skill" then
		for _, s in sideSkills(sim, me, life) do
			if s.id == extra.skill then
				skill = s
			end
		end
		if not skill then
			return false, "You don't have that skill."
		end
		if (me.mp or 0) < skill.cost then
			return false, "Not enough MP."
		end
	elseif action == "potion" then
		if me.recovers <= 0 then
			return false, "No potions left."
		end
	elseif action ~= "attack" and action ~= "guard" and action ~= "yield" then
		return false, "Pick a move."
	end
	me.action = action
	me.skill = skill
	me.hit = FightTurns.clamp(timing.hit)
	me.brace = FightTurns.clamp(timing.guard)
	return true, nil
end

-- (an NPC) what it does this turn, with average hands
function Pvp.npcPick(sim: any, d: any, lives: any)
	local key = d.npc
	local s = key and d.sides[key]
	local life = key and lives[key]
	if not s or not life or s.action or d.done then
		return
	end
	ensureSide(sim, s, life)
	local r = Rng.next(d.rng)
	local action, skillId = "attack", nil
	if s.hp < s.start * 0.45 and s.recovers > 0 and r < 0.5 then
		action = "potion"
	elseif r < 0.55 then
		action = "attack"
	elseif r < 0.78 then
		action = "guard"
	else
		for _, sk in sideSkills(sim, s, life) do
			if (s.mp or 0) >= sk.cost then
				action, skillId = "skill", sk.id
				break
			end
		end
	end
	local hands = 0.3 + Rng.next(d.rng) * 0.45
	Pvp.chooseTurn(sim, d, lives, key, action, { skill = skillId, timing = { hit = hands, guard = hands } })
end

local function roleOf(s: any): string
	if s.action == "skill" and s.skill then
		return s.skill.role
	end
	return s.action
end
local OFFENSE = { attack = true, power = true, ["break"] = true, weaken = true }
local EDGE = { attack = 0, power = FightTurns.POWER_ODDS, ["break"] = -0.1, weaken = -0.05 }

-- how hard a side's blow of this kind lands
local function blowOf(sim: any, s: any, life: any, role: string): number
	local id = bestApproach(sim, life)
	local stat = (id and strikeStat(sim, sim.pack.approaches[id])) or sim.roles.fight
	local d = blow(life, stat, s.steady, 1)
	local m = FightTurns.hitMult(s.hit or 0)
	if role == "power" then
		m *= FightTurns.power(s.skill and s.skill.tier)
	elseif role == "break" then
		m *= 0.9
	elseif role == "weaken" then
		m *= 0.6
	end
	if (s.weak or 0) > 0 then
		m *= 0.7
	end
	return math.max(1, math.floor(d * m + 0.5))
end

function Pvp.resolveTurns(sim: any, d: any, lives: any): any
	local kA, kB = d.order[1], d.order[2]
	local A, B = d.sides[kA], d.sides[kB]
	for _, s in { A, B } do
		ensureSide(sim, s, lives[s.key])
		if not s.action then
			s.action, s.hit, s.brace = "guard", 0, 0
		end
	end
	local turn: any = { turn = d.turn, entries = {} }
	local entries = {}
	for _, s in { A, B } do
		entries[s.key] = { key = s.key, name = s.name, action = s.action, skill = s.skill and s.skill.name, role = if s.skill then s.skill.role else nil, grade = if s.action == "attack" or s.action == "skill" then FightTurns.grade(s.hit) else nil }
		table.insert(turn.entries, entries[s.key])
	end
	for _, s in { A, B } do
		if s.action == "yield" then
			addLog(d, s.name .. " gives up.", "muted")
			d.done = true
			d.winner = other(d, s.key)
			d.outcome = "yield"
		end
	end
	if not d.done then
		-- skills cost their MP; potions and heals happen first
		for _, s in { A, B } do
			local life = lives[s.key]
			if s.skill then
				s.mp = math.max(0, (s.mp or 0) - s.skill.cost)
			end
			local heal = 0
			if s.action == "potion" then
				s.recovers -= 1
				heal = math.floor((Rng.int(d.rng, 10, 16) + math.floor(maxHpOf(sim, life) * 0.06)) * Pvp.POTION_BONUS)
				addLog(d, string.format("%s drinks a potion (+%d).", s.name, heal), "good", s.key, "heal")
			elseif roleOf(s) == "heal" then
				heal = math.floor(maxHpOf(sim, life) * FightTurns.healShare(s.skill.tier) + 0.5)
				addLog(d, string.format("%s uses %s (+%d).", s.name, s.skill.name, heal), "good", s.key, "heal")
			end
			if heal > 0 then
				s.hp = math.min(math.max(s.start, s.hp), s.hp + heal)
				entries[s.key].healed = heal
			end
		end
		local rA, rB = roleOf(A), roleOf(B)
		local function land(x: any, y: any, amount: number)
			local dmg = hit(d, y, amount)
			x.dealt += dmg
			entries[x.key].dealt = (entries[x.key].dealt or 0) + dmg
			entries[y.key].taken = (entries[y.key].taken or 0) + dmg
			if roleOf(x) == "weaken" then
				y.weak = 3
			end
			return dmg
		end
		if OFFENSE[rA] and OFFENSE[rB] then
			-- both go in: one gets through
			local sa = sideFor(sim, lives[kA], bestApproach(sim, lives[kA]))
			local sb = sideFor(sim, lives[kB], bestApproach(sim, lives[kB]))
			local p = Clash.estimate(sa, sb, 160) + EDGE[rA] - EDGE[rB] + Pvp.DUEL_TAP * ((A.hit or 0) - (B.hit or 0))
			local aWins = Rng.chance(d.rng, math.clamp(p, 0.05, 0.95))
			local w, l = if aWins then A else B, if aWins then B else A
			local dmg = land(w, l, blowOf(sim, w, lives[w.key], roleOf(w)))
			entries[w.key].won = true
			turn.clash = { winner = w.key }
			addLog(d, string.format("%s gets through first%s: %d.", w.name, if w.skill then " with " .. w.skill.name else "", dmg), "danger", w.key, "hit")
		else
			for _, pair in { { A, B }, { B, A } } do
				local x, y = pair[1], pair[2]
				local rx, ry = roleOf(x), roleOf(y)
				if OFFENSE[rx] then
					local amount = blowOf(sim, x, lives[x.key], rx)
					local how
					if ry == "guard" then
						if rx == "break" then
							y.steady = false
							how = "breaks through %s's guard"
						else
							amount = math.ceil(amount * FightTurns.guardTake(y.brace or 0))
							how = "hits %s's guard"
						end
					elseif ry == "shield" then
						if rx == "break" then
							how = "breaks %s's shield"
						else
							amount = math.ceil(amount * FightTurns.shieldTake(y.skill and y.skill.tier))
							how = "hits %s's shield"
						end
					else
						amount = math.ceil(amount * 0.75)
						how = "catches %s off guard"
					end
					local dmg = land(x, y, amount)
					entries[x.key].won = true
					addLog(d, string.format("%s " .. how .. ": %d.", x.name, y.name, dmg), "danger", x.key, "hit")
				end
			end
			if not OFFENSE[rA] and not OFFENSE[rB] and rA == "guard" and rB == "guard" then
				addLog(d, "Both guard, and wait.", "muted")
			end
		end
		for _, s in { A, B } do
			if s.action == "guard" then
				s.steady = true
			elseif OFFENSE[roleOf(s)] then
				s.steady = false
			end
			if (s.weak or 0) > 0 then
				s.weak -= 1
			end
			s.mp = math.min(s.mpMax or 100, (s.mp or 0) + math.floor((s.mpMax or 100) * FightTurns.MP_REGEN + 0.5))
		end
		for _, s in { A, B } do
			if s.hp <= s.floor and not d.done then
				d.done = true
				d.winner = other(d, s.key)
				d.outcome = if d.blood and s.hp <= 0 then "down" else "first_blood"
			end
		end
		if d.done and A.hp <= A.floor and B.hp <= B.floor then
			d.winner = if A.hp >= B.hp then kA else kB
		end
	end
	turn.hp, turn.mp = {}, {}
	for _, s in { A, B } do
		turn.hp[s.key] = s.hp
		turn.mp[s.key] = s.mp
		s.action, s.approach, s.skill, s.hit, s.brace = nil, nil, nil, nil, nil
	end
	d.last = turn
	d.turn += 1
	if d.done then
		local w = d.sides[d.winner]
		addLog(d, (w and w.name or "Someone") .. " wins the duel.", "good", d.winner, "win")
	end
	return turn
end

-- (turns mode) a duel with someone the game plays (a sparring instructor): their stats are a
-- share of yours (spec.strength, 1 = even), their side in a blow against blow your own
function Pvp.startNpc(sim: any, life: any, spec: any?, origin: any?): any
	spec = if type(spec) == "table" then spec else {}
	local share = tonumber(spec.strength) or 1
	local stats = {}
	for k, v in life.stats do
		if type(v) == "number" then
			stats[k] = math.floor(v * share + 0.5)
		end
	end
	local maxHp = math.max(20, math.floor(sim:maxHealthOf(life) * share + 0.5))
	stats[sim.vital] = maxHp
	local id = bestApproach(sim, life)
	local mine = sideFor(sim, life, id)
	local npc = {
		id = "npc",
		npc = true,
		first = spec.name or "Instructor Baek",
		last = "",
		alive = true,
		stats = stats,
		maxHp = maxHp,
		class = spec.class or "fighter",
		look = spec.look,
		clash = { coins = mine.coins, base = math.max(1, math.floor(mine.base * share + 0.5)), coinPower = mine.coinPower, foe = spec.name or "Instructor Baek" },
	}
	local d = Pvp.start(sim, life, npc, false)
	d.npc = "npc"
	d.npcLife = npc
	d.origin = origin
	d.sides.npc.full = npc.first
	return d
end

-- both have chosen (a side that didn't choose in time guards): play the turn out
function Pvp.resolve(sim: any, d: any, lives: any): any
	if d.done then
		return nil
	end
	if d.turns then
		return Pvp.resolveTurns(sim, d, lives)
	end
	local kA, kB = d.order[1], d.order[2]
	local A, B = d.sides[kA], d.sides[kB]
	A.action = A.action or "guard"
	B.action = B.action or "guard"
	local turn = { turn = d.turn, entries = {} }
	local function statusOf(id: string?): string?
		local Battle = require(script.Parent.Battle) :: any
		return Battle.statusOf(id and sim.pack.approaches[id])
	end
	local entries = {
		[kA] = { key = kA, name = A.name, action = A.action, approach = A.approach, status = statusOf(A.approach) },
		[kB] = { key = kB, name = B.name, action = B.action, approach = B.approach, status = statusOf(B.approach) },
	}
	turn.entries = { entries[kA], entries[kB] }
	local function nameOf(id: string?)
		local a = id and sim.pack.approaches[id]
		return if a then a.name else "a strike"
	end

	-- yielding ends it before anything lands
	for _, s in { A, B } do
		if s.action == "yield" then
			addLog(d, s.name .. " yields.", "muted")
			d.done = true
			d.winner = other(d, s.key)
			d.outcome = "yield"
		end
	end
	if not d.done then
		-- patching up happens first
		for _, s in { A, B } do
			if s.action == "recover" then
				s.recovers -= 1
				local life = lives[s.key]
				local heal = Rng.int(d.rng, 10, 16) + math.floor(sim:maxHealthOf(life) * 0.06)
				s.hp = math.min(math.max(s.start, s.hp), s.hp + heal)
				entries[s.key].healed = heal
				addLog(d, string.format("%s patches up (+%d).", s.name, heal), "good")
			end
		end
		local function act(x, y, kx, ky)
			-- x's move against y's move (each pair is played once, from the striker's side)
			local lx, ly = lives[kx], lives[ky]
			local ax, ay = x.action, y.action
			if ax == "strike" and ay == "strike" then
				if kx ~= kA then
					return -- the clash is played once
				end
				local sx, statX = sideFor(sim, lx, x.approach)
				local sy, statY = sideFor(sim, ly, y.approach)
				local res = Clash.resolve(d.rng, sx, sy)
				local winSide, loseSide, wl, wStat, wKey = x, y, lx, statX, kx
				if not res.won then
					winSide, loseSide, wl, wStat, wKey = y, x, ly, statY, ky
				end
				local dmg = hit(d, loseSide, blow(wl, wStat, winSide.steady, 1))
				winSide.dealt += dmg
				entries[wKey].won = true
				entries[wKey].dealt = dmg
				entries[loseSide.key].taken = (entries[loseSide.key].taken or 0) + dmg
				turn.clash = { winner = wKey, rounds = #res.rounds }
				addLog(d, string.format("%s's %s beats %s's %s: %d.", winSide.name, nameOf(winSide.approach), loseSide.name, nameOf(loseSide.approach), dmg), "danger")
			elseif ax == "strike" and ay == "guard" then
				local sx, statX = sideFor(sim, lx, x.approach)
				local _ = sx
				local dmg = hit(d, y, blow(lx, statX, x.steady, 0.4))
				x.dealt += dmg
				entries[kx].dealt = dmg
				entries[ky].taken = (entries[ky].taken or 0) + dmg
				addLog(d, string.format("%s's guard holds against %s: only %d gets through.", y.name, nameOf(x.approach), dmg), "muted")
			elseif ax == "strike" and (ay == "feint" or ay == "recover") then
				local _, statX = sideFor(sim, lx, x.approach)
				local mult = if ay == "feint" then 0.9 else 0.75
				local dmg = hit(d, y, blow(lx, statX, x.steady, mult))
				x.dealt += dmg
				entries[kx].dealt = dmg
				entries[ky].taken = (entries[ky].taken or 0) + dmg
				addLog(d, if ay == "feint" then string.format("%s strikes into %s's feint: %d.", x.name, y.name, dmg) else string.format("%s hits %s while they patch up: %d.", x.name, y.name, dmg), "danger")
			elseif ax == "feint" and ay == "guard" then
				-- the feint finds the gap in the guard: the feinter's quickest stat
				local dmg = hit(d, y, blow(lx, feintStat(sim, lx), x.steady, 1))
				x.dealt += dmg
				y.steady = false
				entries[kx].dealt = dmg
				entries[kx].won = true
				entries[ky].taken = (entries[ky].taken or 0) + dmg
				addLog(d, string.format("%s feints, and %s's guard opens: %d.", x.name, y.name, dmg), "danger")
			elseif ax == "feint" and ay == "recover" then
				local dmg = hit(d, y, blow(lx, feintStat(sim, lx), false, 0.5))
				x.dealt += dmg
				entries[kx].dealt = dmg
				entries[ky].taken = (entries[ky].taken or 0) + dmg
			end
		end
		act(A, B, kA, kB)
		act(B, A, kB, kA)
		if A.action == "guard" and B.action == "guard" then
			addLog(d, "Both guard, and wait. Nobody moves first.", "muted")
		elseif A.action == "feint" and B.action == "feint" then
			addLog(d, "Two feints. Two people who know each other too well.", "muted")
		end
		-- a strike or a feint spends steadiness; a guard builds it
		for _, s in { A, B } do
			if s.action == "guard" then
				s.steady = true
			elseif s.action == "strike" or s.action == "feint" then
				s.steady = false
			end
		end
		-- is it over?
		for _, s in { A, B } do
			if s.hp <= s.floor and not d.done then
				d.done = true
				d.winner = other(d, s.key)
				d.outcome = if d.blood and s.hp <= 0 then "down" else "first_blood"
			end
		end
		if not d.done and A.hp <= A.floor and B.hp <= B.floor then
			d.done = true
			d.winner = if A.hp >= B.hp then kA else kB
			d.outcome = "first_blood"
		end
	end
	for _, s in { A, B } do
		turn.hp = turn.hp or {}
		turn.hp[s.key] = s.hp
		s.action = nil
		s.approach = nil
	end
	d.last = turn
	d.turn += 1
	if d.done then
		local w = d.sides[d.winner]
		addLog(d, (w and w.name or "Someone") .. " wins the duel.", "good", d.winner, "win")
	end
	return turn
end

-- the end: what each life takes away. A friendly duel costs a share of what you took (never
-- below 1 Health); a blood duel costs all of it, and can end a life.
-- how long it took, in words: turns, or (a duel fought for real, d.live) seconds
function Pvp.length(d: any): string
	if d.live then
		local n = math.max(1, math.floor(d.seconds or 0))
		return string.format("%d second%s", n, if n == 1 then "" else "s")
	end
	local n = math.max(1, d.turn - 1)
	return string.format("%d turn%s", n, if n == 1 then "" else "s")
end

function Pvp.finish(sim: any, d: any, lives: any): any
	local reports = {}
	for _, key in d.order do
		local s = d.sides[key]
		local life = lives[key]
		local report = sim.newReport()
		reports[key] = report
		if life and life.alive and not life.npc then
			local won = d.winner == key
			local foe = d.sides[other(d, key)]
			local foeName = if foe then foe.full else "them"
			sim:tally(life, if won then "duelsWon" else "duelsLost")
			local vital = sim.vital
			if d.blood then
				-- what the duel took, it took for real (the duel already counted every blow, so
				-- the City's lethality isn't applied twice); a body taken all the way down dies
				local before = life.stats[vital] or 0
				life.stats[vital] = math.max(0, before - s.taken)
				if life.stats[vital] <= 0 then
					-- (brought all the way down: that's how this life ends, and it says so)
					sim:push(life, report, { kind = "log", text = string.format("%s won the blood duel.", foeName) })
					sim:kill(life, report, "Killed in a blood duel by " .. foeName)
				else
					local result: any = { sanity = if won then -3 else -6, log = if won then string.format("You won the blood duel with %s, in %s.", foeName, Pvp.length(d)) else string.format("%s won the blood duel.", foeName) }
					if won then
						result[sim.roles.fight] = 2
					end
					Effects.apply(sim, life, result, report)
					sim:push(life, report, { kind = "log", text = string.format("The duel cost you %d Health.", before - life.stats[vital]), deltas = { [vital] = life.stats[vital] - before } })
				end
			else
				local loss = math.min(math.floor(s.taken * 0.3), math.max(0, (life.stats[vital] or 1) - 1))
				life.stats[vital] = (life.stats[vital] or 0) - loss
				if won then
					Effects.apply(sim, life, { [sim.roles.fight] = 1, sanity = 2, log = string.format("You beat %s in a duel: %s, and a handshake after.", foeName, Pvp.length(d)) }, report)
				else
					sim:push(life, report, { kind = "log", text = string.format("%s beat you in a duel, in %s. You'll feel it tomorrow.", foeName, Pvp.length(d)), deltas = { [vital] = -loss } })
				end
			end
			sim:highlight(life, string.format("%s a %sduel with %s.", if won then "Won" else "Lost", if d.blood then "blood " else "", foeName))
		end
	end
	return reports
end

-- what one side sees: both sides' bars, the turn, their options, what happened last
function Pvp.view(sim: any, d: any, lives: any, key: string): any
	local me = d.sides[key]
	local them = d.sides[other(d, key)]
	if not me or not them then
		return nil
	end
	local function sideView(s, life)
		return {
			key = s.key,
			name = s.name,
			full = s.full,
			hp = s.hp,
			start = s.start,
			floor = s.floor,
			steady = s.steady,
			recovers = s.recovers,
			chosen = s.action ~= nil,
			mp = s.mp,
			mpMax = s.mpMax,
			class = if s.class then s.class else nil,
			npc = if life and life.npc then true else nil,
			appearance = if life and life.npc then (if life.look then { look = life.look, age = 34, form = "human" } else nil) elseif life then sim:appearance(life) else nil,
		}
	end
	return {
		turn = d.turn,
		blood = d.blood,
		me = sideView(me, lives[key]),
		them = sideView(them, lives[them.key]),
		options = Pvp.options(sim, d, lives, key),
		last = d.last,
		log = (function()
			-- your hits, heals and win are good news to you; theirs aren't
			local out = {}
			for i, line in d.log do
				if line.by and line.kind then
					local mine = line.by == key
					local tone = if mine then "good" elseif line.kind == "heal" then "muted" else "danger"
					out[i] = { text = line.text, tone = tone }
				else
					out[i] = { text = line.text, tone = line.tone }
				end
			end
			return out
		end)(),
		done = d.done,
		winner = d.winner,
		won = d.done and d.winner == key or nil,
		outcome = d.outcome,
		npc = if d.npc then true else nil,
		-- (turns mode) your MP, skills and the timing bar for this turn
		turns = if d.turns then (function()
			local life = lives[key]
			if life then
				ensureSide(sim, me, life)
			end
			local skills = {}
			for _, s in (if life then sideSkills(sim, me, life) else {}) :: { any } do
				table.insert(skills, { id = s.id, name = s.name, role = s.role, word = s.word, cost = s.cost, desc = s.desc, tier = s.tier, enabled = (me.mp or 0) >= s.cost })
			end
			return { mp = me.mp, mpMax = me.mpMax, potions = me.recovers, skills = skills, bar = FightTurns.bar(d.turn * 17 + #d.log), chosen = me.action ~= nil }
		end)() else nil,
	}
end

return Pvp
