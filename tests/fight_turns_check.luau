--[[
	FIGHTS IN TURNS (BitLeveling, Engine/FightTurns + Engine/Battle's turns mode + Engine/Pvp's
	duels in turns): a boss fight or a duel that isn't walked is played by hand, every turn.

	  1. the taps: every timing a client sends is clamped (nothing beats a perfect tap, junk is
	     a miss), and the bar, the brace ring and the grades read the same everywhere
	  2. every action works: attack, each skill (MP), guard, a potion, an order to the party,
	     pull out; the view says what's coming (INCOMING) and what you can do
	  3. the boss's tells: a charge gathers for a turn, a break stops it, a heavy blow can be
	     braced
	  4. boss moments: an end boss's phase change brings one of its family's games; it can be
	     won, failed and timed out, and never holds the fight up; every family has 2-3
	  5. a fight always ends, whatever is sent; pull out always works (at the door it costs
	     nothing)
	  6. the old moves still work: push plays on by itself, recover is a potion
	  7. duels in turns: both sides choose, the taps are clamped, give up always works, an even
	     duel is even, a sparring round with an instructor plays out and pays its card
	  8. balance: average hands clear about as often as the fight that played itself did
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.FIGHT_BALANCE_LIB = "1"
local Balance = require("../tools/fight_balance")
local Loader = require("./loader")

local sim, pack, Battle, FightTurns = Balance.sim, Balance.pack, Balance.Battle, Balance.FightTurns
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Pvp = Loader.require(root.Engine.Pvp)

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

local function me(v: any): any
	for _, f in v.fighters do
		if f.me then
			return f
		end
	end
	return nil
end
local function actionIds(t: any): string
	local ids = {}
	for _, a in (t and t.actions) or {} do
		table.insert(ids, a.id)
	end
	return table.concat(ids, ",")
end

-- a fight on its own: a boss of `id` against a Hunter of `rank` at `share` of the caps
local function fightWith(seed: number, rank: number, share: number, id: string, class: string?): any
	local life = Balance.hunter(seed, rank, share, "normal")
	if class then
		life.gw.class = class
		for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
			life.flags["class_" .. c] = nil
		end
		life.flags["class_" .. class] = true
	end
	Battle.begin(sim, life, id, { title = "A test" })
	return life
end

-- 1. the taps
print("1. timing taps")
do
	check(FightTurns.clamp(2) == 1 and FightTurns.clamp(-3) == 0 and FightTurns.clamp(0 / 0) == 0 and FightTurns.clamp(math.huge) == 0 and FightTurns.clamp("1" :: any) == 0 and FightTurns.clamp(nil) == 0 and FightTurns.clamp(0.4) == 0.4, "a timing is a number from 0 to 1: anything else is a miss")
	check(FightTurns.hitMult(50) == FightTurns.hitMult(1) and FightTurns.hitMult(-5) == FightTurns.hitMult(0) and FightTurns.hitMult(1) > FightTurns.hitMult(0.6) and FightTurns.hitMult(0.6) > FightTurns.hitMult(0), "a better tap hits harder, and nothing hits harder than a perfect one")
	check(FightTurns.oddsWith(0.4, 9) == FightTurns.oddsWith(0.4, 1) and FightTurns.oddsWith(0.4, 1) > FightTurns.oddsWith(0.4, 0) and FightTurns.oddsWith(1.5, 1) <= 0.97, "and wins a little more often, never surely")
	check(FightTurns.guardTake(1) < FightTurns.guardTake(0) and FightTurns.guardTake(7) == FightTurns.guardTake(1) and FightTurns.dodgeTake(1) < 1, "a brace tap takes less of a blow")
	local bar = FightTurns.bar(7)
	check(bar.zone[1] < bar.sweet[1] and bar.sweet[2] < bar.zone[2] and bar.zone[1] > 0 and bar.zone[2] < 1, "the bar: a bright zone with a sweet spot in it, inside the bar")
	check(FightTurns.timingAt(bar, bar.center) == 1 and FightTurns.timingAt(bar, bar.zone[1] + 0.01) >= FightTurns.GOOD and FightTurns.timingAt(bar, 0) < 0.3 and FightTurns.timingAt(bar, 99) == FightTurns.timingAt(bar, 1), "a tap in the sweet spot is perfect, in the zone good, far off little")
	check(FightTurns.braceAt(0) == 1 and FightTurns.braceAt(0.05) == 1 and FightTurns.braceAt(1) == 0 and FightTurns.braceAt(0 / 0) == 0 and FightTurns.braceAt(nil) == 0, "the brace ring: on the moment perfect, late nothing")
	check(FightTurns.grade(1) == "perfect" and FightTurns.grade(0.7) == "good" and FightTurns.grade(0.2) == "ok" and FightTurns.grade(0) == "miss", "four grades")
	local same = true
	for s = 1, 20 do
		local a, b = FightTurns.bar(s), FightTurns.bar(s)
		if a.center ~= b.center or a.speed ~= b.speed then
			same = false
		end
	end
	check(same, "the same turn draws the same bar (the screen and the server agree)")
end

-- 2. every action
print("2. every action")
do
	local life = fightWith(101, 3, 0.5, "orc_warlord", "fighter")
	local b = life.battle
	check(b and b.turns == true, "BitLeveling's fights are fought in turns")
	local v = sim:battleView(life)
	local t = v.turns
	check(t ~= nil and actionIds(t) == "attack,skill,guard,potion,flee", "the actions: attack, skill, guard, potion, pull out (" .. actionIds(t) .. ")")
	check(t.incoming and type(t.incoming.word) == "string" and type(t.incoming.tip) == "string" and t.incoming.name ~= nil, "INCOMING says what it's about to do, and what to do about it")
	check(t.mp == t.mpMax and t.mpMax >= 20 and t.potions == 2, "a full MP pool and two potions")
	check(#t.skills >= 1 and t.skills[1].cost > 0 and type(t.skills[1].desc) == "string" and #t.skills[1].desc <= 60, "class skills, each with its MP cost and a short plain line")
	check(t.bar and t.bar.zone, "and the timing bar for this turn")
	local words = {}
	for _, a in t.actions do
		table.insert(words, a.name .. " " .. (a.desc or ""))
	end
	local text = string.lower(table.concat(words, " "))
	check(not string.find(text, "coin") and not string.find(text, "clash") and not string.find(text, "outmaneuver") and not string.find(text, "rally") and not string.find(text, "read the fight"), "no old-game words on the moves")

	local before = b.turn
	local rep, why = sim:battleTurn(life, { action = "attack", timing = { hit = 0.7 } })
	check(rep ~= nil and life.battle and life.battle.turn == before + 1, "attack: the turn plays (" .. tostring(why) .. ")")
	local e = life.battle.last.entries[1]
	check(e.action == "attack" and e.grade == "good", "with its tap's grade")
	local mp = life.battle.fighters[1].mp
	local skill = sim:battleView(life).turns.skills[1]
	rep, why = sim:battleTurn(life, { action = "skill", skill = skill.id, timing = { hit = 1 } })
	local after = life.battle and life.battle.fighters[1].mp
	check(rep ~= nil and after ~= nil and after < mp + math.floor(life.battle.fighters[1].mpMax * FightTurns.MP_REGEN + 1) and life.battle.last.entries[1].skill == skill.name, "a skill: it costs MP (" .. tostring(why) .. ")")
	rep = sim:battleTurn(life, { action = "skill", skill = "not_a_skill" })
	check(rep == nil, "a skill you don't have is refused")
	life.battle.fighters[1].mp = 0
	local _, why2 = sim:battleTurn(life, { action = "skill", skill = skill.id })
	check(why2 == "Not enough MP.", "and one you can't pay for")
	life.battle.fighters[1].mp = life.battle.fighters[1].mpMax
	rep = sim:battleTurn(life, { action = "guard", timing = { guard = 1 } })
	check(rep ~= nil and life.battle.last.entries[1].guard == true, "guard")
	life.stats.vitality = math.floor(sim:maxHealthOf(life) * 0.5)
	local hp = life.stats.vitality
	rep = sim:battleTurn(life, { action = "potion" })
	check(rep ~= nil and life.battle.fighters[1].recovers == 1 and (life.battle.last.entries[1].healed or 0) > 0, "a potion heals, and there's one fewer")
	local _ = hp
	sim:battleTurn(life, { action = "potion" })
	local _, why3 = sim:battleTurn(life, { action = "potion" })
	check(why3 == "No potions left.", "two a fight")
	-- an order to the party: they're in the fight
	life.battle.allies = { { key = "ally:1", name = "Han", rank = 3, class = "tanker", power = 0, hp = 120, maxHp = 120, down = false, dealt = 0, healed = 0, blocked = 0 } }
	local tv = sim:battleView(life).turns
	check(actionIds(tv) == "attack,skill,guard,potion,order,flee" and tv.orders and #tv.orders == 4, "with a party: ORDERS, four of them")
	rep = sim:battleTurn(life, { action = "attack", order = "protect", timing = { hit = 0.5 } })
	check(rep ~= nil and life.battle and life.battle.last.command == "protect", "an order rides along with your turn")
	rep = sim:battleTurn(life, { action = "attack", order = "nonsense" })
	check(rep ~= nil and life.battle and life.battle.last.command == nil, "an order that isn't one is ignored")
	-- (stronger teammates) a Healer gets a fallen ally back up; a Tanker on guard draws the blows
	life.battle.allies = {
		{ key = "ally:2", name = "Yun", rank = 3, class = "healer", power = 0, hp = 100, maxHp = 100, down = false, dealt = 0, healed = 0, blocked = 0 },
		{ key = "ally:3", name = "Bo", rank = 3, class = "fighter", power = 0, hp = 0, maxHp = 100, down = true, dealt = 0, healed = 0, blocked = 0 },
	}
	life.stats.vitality = sim:maxHealthOf(life)
	rep = sim:battleTurn(life, { action = "guard" })
	check(rep ~= nil and life.battle and life.battle.allies[2].revived == true, "a Healer ally gets a fallen ally back on its feet (once a fight)")
	life.battle.allies = nil
	rep = sim:battleTurn(life, { action = "dance" })
	check(rep == nil, "an action that isn't one is refused")
	rep = sim:battleTurn(life, { action = "flee" })
	check(life.battle == nil and life.battleDone and life.battleDone.outcome == "fled", "pull out: you're out")
end

-- 3. the boss's tells
print("3. charges, breaks and braces")
do
	local found, broke, landed = false, false, false
	for seed = 1, 30 do
		local life = fightWith(300 + seed, 3, 0.5, "orc_warlord", "fighter")
		for _ = 1, 30 do
			local b = life.battle
			if not b then
				break
			end
			local v = sim:battleView(life)
			if v.turns.incoming.kind == "charge" then
				found = true
				-- a break skill (Shield Bash is a Tanker's; a fighter breaks with a Shoulder Charge)
				local br = nil
				for _, s in v.turns.skills do
					if s.role == "break" and s.enabled then
						br = s
					end
				end
				if br then
					sim:battleTurn(life, { action = "skill", skill = br.id, timing = { hit = 1 } })
					if life.battle and life.battle.last.broke then
						broke = true
					end
				else
					sim:battleTurn(life, { action = "guard" })
					if life.battle and sim:battleView(life).turns.incoming.kind == "charged" then
						local fh = life.stats.vitality
						sim:battleTurn(life, { action = "guard", timing = { guard = 1 } })
						if life.battle and (life.battle.last.mode == "charged") then
							landed = true
						end
						local _ = fh
					end
				end
			else
				sim:battleTurn(life, { action = "attack", timing = { hit = 0.6 } })
			end
		end
	end
	check(found, "a heavy move is sometimes gathered first: INCOMING says CHARGING UP")
	check(broke or landed, "and it's broken, or it lands a turn later")
	-- a break skill stops a charge
	local life = fightWith(77, 3, 0.5, "orc_warlord", "tanker")
	local b = life.battle
	b.charging = true
	local v = sim:battleView(life)
	check(v.turns.incoming.kind == "charge" and v.turns.incoming.power > 0, "a charge shows how hard it will land")
	local br = nil
	for _, s in v.turns.skills do
		if s.role == "break" then
			br = s
		end
	end
	if not br then
		table.insert(life.traits, "sk_shield_bash")
		br = { id = "sk_shield_bash" }
	end
	sim:battleTurn(life, { action = "skill", skill = br.id, timing = { hit = 1 } })
	check(life.battle and life.battle.last.broke == true and not life.battle.charged, "a break skill knocks it out of its charge")
	-- a charged blow, braced, takes less than one taken flat
	local function charged(brace: number): number
		local l = fightWith(78, 3, 0.5, "orc_warlord", "fighter")
		l.battle.charged = true
		l.battle.target = tostring(l.id)
		local before = l.stats.vitality
		sim:battleTurn(l, { action = "guard", timing = { guard = brace } })
		return before - l.stats.vitality
	end
	local flat, braced = charged(0), charged(1)
	check(flat > 0 and braced < flat, string.format("a charged blow on a guard: %d, braced perfectly %d", flat, braced))
	check(charged(40) == braced, "a brace can't be better than perfect")
end

-- 4. boss moments
print("4. boss moments")
do
	-- every family has 2 or 3 games, and every boss has a family
	local okFam = true
	for fam, list in FightTurns.GAMES do
		if #list < 2 or #list > 3 then
			okFam = false
		end
		for _, kind in list do
			if not FightTurns.GAME_WORDS[kind] then
				okFam = false
			end
		end
		local _ = fam
	end
	check(okFam, "every boss family has 2-3 games, each one of the four kinds")
	local fams, bad = {}, {}
	for id, def in pack.bosses do
		local f = FightTurns.familyOf(def, id)
		if not FightTurns.GAMES[f] then
			table.insert(bad, id)
		end
		fams[f] = (fams[f] or 0) + 1
	end
	local nFam = 0
	for _ in fams do
		nFam += 1
	end
	check(#bad == 0 and nFam >= 8, string.format("every boss has a family (%d families among the bosses)", nFam))
	check(FightTurns.familyOf(pack.bosses.orc_warlord, "orc_warlord") == "brute" and FightTurns.familyOf(pack.bosses.wyvern_queen, "wyvern_queen") == "drake" and FightTurns.familyOf(pack.bosses.golem_lord, "golem_lord") == "construct" and FightTurns.familyOf(pack.bosses.wraith_lord, "wraith_lord") == "undead", "an orc is a brute, a wyvern a drake, a golem a construct, a wraith undead")
	-- scoring: won, failed, timed out, clamped
	local rng = { rng = 12345 }
	local kinds = {}
	for _, fam in { "brute", "construct", "undead", "insect" } do
		for ph = 2, 4 do
			local g = FightTurns.gameFor(fam, ph, rng)
			kinds[g.kind] = g
		end
	end
	check(kinds.weakpoint and kinds.struggle and kinds.runes and kinds.crystals, "all four kinds come up")
	for kind, g in kinds do
		local win = FightTurns.scoreGame(g, Balance.gameInput(g, true, true))
		local fail = FightTurns.scoreGame(g, Balance.gameInput(g, false, false))
		local out = FightTurns.scoreGame(g, nil)
		check(win.won and win.perfect and not fail.won and not out.won and out.timedOut, kind .. ": it can be won, failed and timed out")
		check(g.time and g.time > 0 and g.time <= 12 and type(g.title) == "string" and type(g.tip) == "string", kind .. ": it's short, with a title and a tip")
	end
	local wp = kinds.weakpoint
	check(FightTurns.scoreGame(wp, { hits = 99 }).score == 1 and FightTurns.scoreGame(wp, { hits = -4 }).score == 0, "a result is clamped: no more hits than rounds")
	local sg = kinds.struggle
	check(FightTurns.scoreGame(sg, { taps = 1e9 }).score <= 1 and FightTurns.scoreGame(sg, { taps = 0 / 0 }).won == false, "no more taps than hands can make")
	check(FightTurns.scoreGame(kinds.runes, { order = { 1, 2, 3, 4, 5, 6, 7, 8 } }).won == (kinds.runes.order[1] == 1 and kinds.runes.order[2] == 2 and kinds.runes.order[3] == 3 and kinds.runes.order[4] == 4), "the runes have to be the right order")
	check(FightTurns.scoreGame(kinds.crystals, { broken = 40 }).score == 1, "no more crystals than there are")

	-- in a fight: the phase change brings the game
	local function toPhase(seed: number): any
		local life = fightWith(seed, 3, 0.6, "orc_warlord", "fighter")
		local b = life.battle
		local mark = pack.bosses.orc_warlord.phases[1].at
		for _ = 1, 40 do
			if not life.battle or life.battle.game then
				break
			end
			life.battle.hp = math.min(life.battle.hp, math.floor(b.maxHp * mark) + 1)
			sim:battleTurn(life, { action = "attack", timing = { hit = 1 } })
		end
		return life
	end
	local life = toPhase(400)
	local g = life.battle and life.battle.game
	check(g ~= nil and g.kind == "struggle", "the orc warlord's first change: weapons locked (a brute's first game)")
	local v = sim:battleView(life)
	check(v.turns.game and v.turns.game.kind == g.kind and v.turns.game.inputs == nil, "the view carries the game (and nobody's answers)")
	local hp0 = life.battle.hp
	sim:battleGame(life, Balance.gameInput(g, true, true), 2)
	check(life.battle and life.battle.game == nil and life.battle.hp < hp0 and life.battle.stun == 1 and life.battle.lastGame.won, "won: it takes damage and staggers")
	check(sim:battleView(life).turns.incoming.kind == "stunned", "INCOMING: STUNNED, it can't move this turn")
	life = toPhase(401)
	g = life.battle.game
	local vit = life.stats.vitality
	sim:battleGame(life, Balance.gameInput(g, false, false), 2)
	check(life.battle and life.battle.lastGame and life.battle.lastGame.won == false and life.stats.vitality < vit and life.alive, "failed: it costs you (a struggle lost: a hit), never the fight")
	life = toPhase(402)
	g = life.battle.game
	sim:battleGame(life, Balance.gameInput(g, true, true), 999)
	check(life.battle and life.battle.lastGame and life.battle.lastGame.won == false and life.battle.lastGame.timedOut, "an answer long after the time counts as timed out")
	life = toPhase(403)
	local t0 = life.battle.turn
	sim:battleTurn(life, { action = "attack", timing = { hit = 0.5 } })
	check(life.battle == nil or (life.battle.game == nil and life.battle.turn == t0 + 1 and life.battle.lastGame and life.battle.lastGame.timedOut), "never played: the next turn settles it as timed out and goes on")
	-- a boss moment is an end boss's: the halls of a raid don't have one
	local hallsLife = Balance.hunter(404, 3, 0.6, "normal")
	Battle.begin(sim, hallsLife, "halls_c", { title = "Halls", stages = { { boss = "halls_c", kind = "halls" }, { boss = "orc_warlord", kind = "boss" } } })
	local hb = hallsLife.battle
	local hd = Battle.defOf(sim, hb)
	if hd.phases and hd.phases[1] then
		hb.hp = math.floor(hb.maxHp * hd.phases[1].at) + 1
		sim:battleTurn(hallsLife, { action = "attack", timing = { hit = 1 } })
		check(hallsLife.battle == nil or hallsLife.battle.game == nil, "the halls change without a game")
	else
		check(true, "the halls have no phases (no game)")
	end
	-- the fight never waits on a game: pull out with one open
	life = toPhase(405)
	sim:battleTurn(life, { action = "flee" })
	check(life.battle == nil and life.battleDone and life.battleDone.outcome == "fled", "pull out works with a game open")
end

-- 5. a fight always ends
print("5. a fight always ends")
do
	local junk = { 0, 1, 0.5, 99, -3, 0 / 0, math.huge }
	local stuck, outcomes = 0, {}
	for seed = 1, 40 do
		local rank = (seed % 6) + 1
		local life = Balance.hunter(500 + seed, rank, 0.2 + (seed % 5) * 0.15, "normal")
		local ids = { "goblin_chief", "orc_warlord", "golem_lord", "wyvern_queen", "hollow_king", "demon_noble" }
		Battle.begin(sim, life, ids[rank], { title = "A test" })
		local n = 0
		while life.alive and life.battle and n < 300 do
			n += 1
			local v = sim:battleView(life)
			local t = v.turns
			local r = (seed * 31 + n * 17) % 100
			if t.game then
				sim:battleGame(life, if r < 50 then Balance.gameInput(t.game, r < 25, r < 10) else { hits = junk[(n % #junk) + 1], taps = "x", order = { "a" } }, r)
			else
				local acts = { "attack", "attack", "skill", "guard", "potion", "attack" }
				local a = acts[(r % #acts) + 1]
				local choice: any = { action = a, timing = { hit = junk[(n % #junk) + 1], guard = junk[((n + 3) % #junk) + 1] } }
				if a == "skill" then
					local s = t.skills[(r % #t.skills) + 1]
					choice.skill = s and s.id
				end
				local rep = sim:battleTurn(life, choice)
				if not rep then
					sim:battleTurn(life, { action = "attack" })
				end
			end
		end
		if life.battle and life.alive then
			stuck += 1
		end
		local o = if not life.alive then "dead" else (life.battleDone and life.battleDone.outcome or "?")
		outcomes[o] = (outcomes[o] or 0) + 1
	end
	check(stuck == 0, string.format("40 fights of junk and chance all end (won %d, lost %d, out %d, dead %d)", outcomes.won or 0, outcomes.lost or 0, outcomes.fled or 0, outcomes.dead or 0))
	-- at the door, pulling out costs nothing
	local life = fightWith(600, 3, 0.4, "orc_warlord")
	local hp = life.stats.vitality
	sim:battleTurn(life, { action = "flee" })
	check(life.battleDone and life.battleDone.outcome == "fled" and life.stats.vitality == hp, "pulling out before anything happens costs nothing")
	-- the end of a won fight: its finishing move
	life = fightWith(601, 6, 0.9, "goblin_chief")
	for _ = 1, 40 do
		if not life.battle then
			break
		end
		sim:battleTurn(life, { action = "attack", timing = { hit = 1 } })
	end
	check(life.battleDone and life.battleDone.outcome == "won" and life.battleDone.finisher == true, "a boss brought down ends with its finishing move")
end

-- 6. the old moves
print("6. the old moves")
do
	local life = fightWith(700, 3, 0.5, "orc_warlord")
	local v = sim:battleView(life)
	local opts = {}
	for _, o in v.options or {} do
		table.insert(opts, o.action)
	end
	check(table.concat(opts, ",") == "push,recover,flee", "at the start: push, a potion, pull out")
	local t0 = life.battle.turn
	sim:battleAct(life, "push", nil)
	check(life.battle == nil or life.battle.turn > t0, "push plays on by itself")
	if life.battle then
		local f = life.battle.fighters[1]
		local left = f.recovers
		life.battle.checkpoint = "turn"
		sim:battleAct(life, "recover", nil)
		check(life.battle == nil or life.battle.fighters[1].recovers == left - 1, "recover is a potion")
	end
end

-- 7. duels
print("7. duels in turns")
do
	local function pair(seed: number): (any, any)
		local a = Balance.hunter(800 + seed, 3, 0.5, "normal")
		local b = Balance.hunter(800 + seed, 3, 0.5, "normal")
		b.id = a.id .. "b"
		b.first = "Ji-ho"
		return a, b
	end
	local a, b = pair(1)
	local d = Pvp.start(sim, a, b, false)
	local lives = { [tostring(a.id)] = a, [tostring(b.id)] = b }
	local ka, kb = tostring(a.id), tostring(b.id)
	check(d.turns == true, "BitLeveling's duels are fought in turns")
	local v = Pvp.view(sim, d, lives, ka)
	local ids = {}
	for _, o in v.options do
		table.insert(ids, o.id)
	end
	check(table.concat(ids, ",") == "attack,skill,guard,potion,yield" and v.turns and v.turns.mp and #v.turns.skills >= 1, "attack, skill, guard, potion, give up; MP and skills")
	Pvp.choose(sim, d, lives, ka, "attack", nil, { timing = { hit = 1e9 } })
	check(d.sides[ka].hit == 1, "a duel's tap is clamped too")
	local both = Pvp.choose(sim, d, lives, kb, "guard", nil, { timing = { guard = 0 / 0 } })
	check(both and d.sides[kb].brace == 0, "junk is a miss")
	local turn = Pvp.resolve(sim, d, lives)
	check(turn and (turn.entries[1].dealt or 0) > 0 and d.sides[kb].hp < d.sides[kb].start, "an attack on a guard gets a little through")
	-- the log in each side's colours: your hit is good news to you, bad news to them
	local function toneOf(view: any, needle: string): string?
		for _, line in view.log do
			if string.find(line.text, needle, 1, true) then
				return line.tone
			end
		end
		return nil
	end
	local hitLine = d.sides[ka].name .. " hits"
	check(toneOf(Pvp.view(sim, d, lives, ka), hitLine) == "good" and toneOf(Pvp.view(sim, d, lives, kb), hitLine) == "danger", "the log is coloured for whoever reads it (your hit: good; theirs: danger)")
	Pvp.choose(sim, d, lives, ka, "yield")
	Pvp.choose(sim, d, lives, kb, "attack")
	Pvp.resolve(sim, d, lives)
	check(d.done and d.winner == kb and d.outcome == "yield", "giving up always works")
	-- an even duel is even
	local wins, n = 0, 120
	for s = 1, n do
		local x, y = pair(s)
		local dd = Pvp.start(sim, x, y, false)
		local lv = { [tostring(x.id)] = x, [tostring(y.id)] = y }
		local kx, ky = tostring(x.id), tostring(y.id)
		local guard = 0
		while not dd.done and guard < 60 do
			guard += 1
			for _, k in { kx, ky } do
				local r = (s * 13 + guard * 7) % 10
				local act = if r < 6 then "attack" elseif r < 8 then "guard" else "skill"
				local extra: any = { timing = { hit = 0.6, guard = 0.6 } }
				if act == "skill" then
					local sk = Pvp.view(sim, dd, lv, k).turns.skills[1]
					extra.skill = sk and sk.id
				end
				local _, why = Pvp.choose(sim, dd, lv, k, act, nil, extra)
				if why then
					Pvp.choose(sim, dd, lv, k, "attack", nil, extra)
				end
			end
			Pvp.resolve(sim, dd, lv)
		end
		if dd.winner == kx then
			wins += 1
		end
	end
	check(wins >= n * 0.35 and wins <= n * 0.65, string.format("two even Hunters, the same hands: %d of %d to the first", wins, n))
	-- a sparring round with the instructor (the practice hall's card)
	local life = Balance.hunter(900, 3, 0.5, "normal")
	life.pending = "acx_spar"
	local idx = nil
	for i, c in sim.eventsById.acx_spar.choices do
		if c.spar then
			idx = i
		end
	end
	check(idx ~= nil, "the practice hall has a full round with the instructor")
	sim:choose(life, idx :: number, nil)
	check(life.duel and life.duel.npc and sim:sparView(life) and sim:sparView(life).them.npc, "it's a duel in turns against the instructor")
	local rounds = 0
	local last, said, bad = nil, "", nil
	while life.duel and rounds < 80 do
		rounds += 1
		local rep, why = sim:sparAct(life, if rounds % 4 == 0 then "guard" else "attack", { timing = { hit = 0.7, guard = 0.7 } })
		if not rep then
			bad = why
		end
		if rep and rep.duelDone then
			last = rep.duelDone
			for _, e in rep.entries or {} do
				said ..= tostring(e.text) .. "\n"
			end
		end
	end
	check(bad == nil, "every move is taken (" .. tostring(bad) .. ")")
	check(life.duel == nil and last and last.done, string.format("it ends (%d turns), with the last of it on screen", rounds))
	local card = sim.eventsById.acx_spar.choices[idx :: number]
	check(string.find(said, card.win.log, 1, true) ~= nil or string.find(said, card.lose.log, 1, true) ~= nil, "and the card pays, won or lost")
	local life2 = Balance.hunter(901, 3, 0.5, "normal")
	life2.pending = "acx_spar"
	sim:choose(life2, idx :: number, nil)
	local rep = sim:sparAct(life2, "yield")
	check(rep and rep.duelDone and life2.duel == nil and rep.duelDone.won == nil, "giving up a sparring round ends it")
end

-- 8. balance
print("8. balance")
do
	local per = tonumber(process.args[1]) or 12
	local function rate(mode: string, rk: number, hr: number): number
		local w = Balance.cell(per, rk, hr, 0.34, "normal", mode)
		return w
	end
	local okEven, okUnder, rows = true, true, {}
	for _, rk in { 3, 4 } do
		local old, avg, none, perfect = rate("old", rk, rk), rate("average", rk, rk), rate("none", rk, rk), rate("perfect", rk, rk)
		local under = rate("average", rk, rk - 1)
		table.insert(rows, string.format("    %s: the old fight %2.0f%%, never tapping %2.0f%%, average hands %2.0f%%, perfect %2.0f%%; a rank under, average %2.0f%%", ({ "E", "D", "C", "B", "A", "S" })[rk], old * 100, none * 100, avg * 100, perfect * 100, under * 100))
		if math.abs(avg - old) > 0.3 or perfect < avg - 0.1 or none > avg + 0.1 then
			okEven = false
		end
		if under > 0.35 then
			okUnder = false
		end
	end
	print(table.concat(rows, "\n"))
	check(okEven, "average hands clear about as often as the old fight (within 30 in 100), perfect ones at least as often, no taps no more")
	check(okUnder, "a rank under stays hard with average hands")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nfight_turns_check: fights in turns are played by hand, and always end.")
