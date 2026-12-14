--[[
	RAIDS (BitLeveling): how a Hunter gets into a Gate, and how the fight inside goes
	(Engine/Battle's raid mode; Events/Incidents.luau; Bosses.luau's stages).
		lune run tests/raidmode_check [lives per rank, default 40]
	  1. three kinds of raid card by who the Hunter is (the Association's roster, a guild's
	     strike list, a guild master's licence), and the engine picks the right one
	  2. nobody picks a way of fighting: a fight's preview is a threat rating with no list of
	     ways in it, and the way into a Gate is one choice marked `go`, with its stages
	  3. going in: a raid starts at its doors (a checkpoint, nothing played), in stages (the
	     halls under the name of the Gate's own monsters, then the boss); the only moves are
	     push on, a potion and pull out; leaving at the doors costs nothing; a potion is free
	  4. pushing on plays the fight by itself to the next checkpoint: turns with where
	     everything stood, a cleared stage, the party's breath back, the boss room, the end;
	     the old moves (strike, guard) still mean push
	  5. a Dungeon Break is an emergency call: one stage, in the street
	  6. how hard it is: a Hunter of the Gate's rank with middling stats and a plain weapon
	     can clear a rostered raid alone (a quarter of the time or better at every rank: the low
	     ranks are kind, S is not), a strong one nearly always, one a rank under almost never;
	     and pulling out when badly hurt keeps most of the others alive
	  7. going to get one: the roster desk, a guild's strike list and the licence desk each
	     put a real Gate's card in front of their own Hunters, at once
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Weapons = Loader.require(root.Hunter.Weapons)
local sim = Engine.new(pack)
local PER = tonumber(process.args[1]) or 40

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

local RANKS = { "E", "D", "C", "B", "A", "S" }
local CORE = { "strength", "agility", "intelligence", "willpower", "charisma" }

-- a licensed Hunter of a rank, with stats at a share of the rank's caps
local function hunter(seed: number, rank: number, share: number, career: string?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 26
	life.year = 8
	life.form = "hunter_" .. string.lower(RANKS[rank])
	life.flags.awakened, life.flags.licensed = true, true
	life.pending = nil
	life.queue = {}
	life.scheduled = {}
	life.career = if career then { id = career, rank = 2, years = 2 } else nil
	if career == "guild_hunter" or career == "elite_guild" then
		-- (a guild's Hunter is in a real guild of the city: nobody is put in one by chance)
		local G = HW.config(pack).guilds
		local country = sim.pack.districts and sim.pack.districts[life.district] and sim.pack.districts[life.district].country
		local here = G.guildsIn(life.district, country)
		G.state(life).guild = here[1] and here[1].id or G.list[1].id
		G.state(life).joined = life.year
	end
	for _, key in CORE do
		life.stats[key] = math.floor(sim:statCap(life, key) * share)
	end
	-- a plain weapon of the rank's grade: one star, a sword
	for _, w in Weapons.list do
		if w.grade == rank and w.family == "sword" then
			sim:giveGear(life, Weapons.gearId(w.id, 1, false), {})
			break
		end
	end
	life.stats.vitality = sim:maxHealthOf(life)
	life.money = 5000
	local gw = HW.state(life)
	gw.mode = "normal"
	gw.class = "fighter"
	return life
end

-- put a Gate's card in front of a life
local function card(life: any, prefix: string, rank: number, suffix: string?): string
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = rank, rank
	local id = prefix .. RANKS[rank] .. (suffix or "")
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport())
	return id
end
local function goChoice(id: string): number?
	for i, c in sim.eventsById[id].choices do
		if c.go then
			return i
		end
	end
	return nil
end
local function me(v: any): any
	for _, f in v.fighters do
		if f.me then
			return f
		end
	end
	return nil
end

-- 1. three kinds of card
print("1. who gets which raid")
do
	local missing = {}
	for _, L in RANKS do
		for _, suffix in { "", "_guild", "_own" } do
			local e = sim.eventsById["hw_raid_" .. L .. suffix]
			if not e then
				table.insert(missing, "hw_raid_" .. L .. suffix)
			end
		end
	end
	check(#missing == 0, "every rank has a roster raid, a guild raid and a licence card" .. (if #missing > 0 then ": " .. table.concat(missing, ", ") else ""))
	local cfg = HW.config(pack)
	local free = hunter(11, 3, 0.4, "freelance_hunter")
	local guild = hunter(12, 3, 0.4, "guild_hunter")
	local own = hunter(13, 3, 0.4, nil)
	own.flags.sgg_own = true
	check(cfg.affiliation(sim, free) == "roster" and cfg.affiliation(sim, guild) == "guild" and cfg.affiliation(sim, own) == "own", "a freelancer signs the roster, a guild's Hunter is on its strike list, a guild master buys licences")
	-- the world's own year gives each the right card
	local got = { roster = 0, guild = 0, own = 0, wrong = 0 }
	for i, life in { free, guild, own } do
		local kind = cfg.affiliation(sim, life)
		for y = 1, 60 do
			local l = hunter(2000 + i * 100 + y, 3, 0.4, life.career and life.career.id)
			l.flags.sgg_own = life.flags.sgg_own
			HW.year(sim, l, sim.newReport())
			for _, id in l.queue do
				local call = string.match(id, "^hw_raid_%a_(%a+)$") or (if string.match(id, "^hw_raid_%a$") then "roster" else nil)
				if call == kind then
					got[kind] += 1
				elseif call then
					got.wrong += 1
				end
			end
		end
	end
	check(got.roster > 0 and got.guild > 0 and got.own > 0 and got.wrong == 0, string.format("over sixty years each, the world calls them by their own card (%d roster, %d guild, %d licence, %d wrong)", got.roster, got.guild, got.own, got.wrong))
	local life = hunter(14, 3, 0.4, nil)
	life.flags.sgg_own = true
	local id = card(life, "hw_raid_", 3, "_own")
	local v = sim:view(life)
	check(life.pending == id and v.pending and string.find(v.pending.text, "million", 1, true) ~= nil and not string.find(v.pending.text, "{", 1, true), "a licence card says what the licence costs")
end

-- 2. nobody picks a way of fighting
print("2. no ways of fighting to pick")
do
	local life = hunter(21, 3, 0.4, "freelance_hunter")
	local id = card(life, "hw_raid_", 3)
	local v = sim:view(life)
	local go = goChoice(id)
	local cv = go and v.pending and v.pending.choices[go]
	check(cv and cv.go == true and type(cv.stages) == "table" and cv.stages[1] == "halls" and cv.stages[#cv.stages] == "boss", "the way into a Gate is one choice, marked, with its stages: the halls, then the boss")
	check(cv and cv.clash and cv.clash.threat and cv.clash.threat.word and cv.clash.approaches == nil and cv.clash.temper == nil, "its preview is a threat rating, with no list of ways to fight")
	check(cv and cv.hint and not string.find(cv.hint, "every turn, you choose", 1, true) and string.find(cv.hint, "pull out", 1, true) ~= nil, "and it says how a raid goes: it plays out, and you can pull out")
	local listed = {}
	for _, e in pack.events do
		for _, c in e.choices or {} do
			if c.label and (string.find(c.label, "Outmaneuver", 1, true) or string.find(c.label, "Read the fight", 1, true)) then
				table.insert(listed, e.id)
			end
		end
	end
	check(#listed == 0, "no card offers a way of fighting as a choice")
	-- an ordinary fight: the engine fights it the Hunter's best way, whatever the client sends
	local strong = hunter(22, 3, 0.2, nil)
	strong.stats.intelligence = 300
	local spec = { stat = "strength", foe = "a test", coins = 3, base = 20, coinPower = 6, fight = true, fixed = true }
	local best = sim:bestApproach(strong, spec)
	local a = best and pack.approaches[best]
	check(a and a.stat == "intelligence", "a Hunter fights an exchange with what they're best at (here: " .. tostring(a and a.stat) .. ")")
	local rep = sim.newReport()
	sim:resolveOption(strong, { clash = spec, win = { log = "w" }, lose = { log = "l" } }, rep, "fight", nil)
	check(rep.clash and rep.clash.approach == best, "and a way of fighting sent by the client is ignored")
end

-- 3. going in
print("3. going in")
do
	local life = hunter(31, 3, 0.45, "freelance_hunter")
	local id = card(life, "hw_raid_", 3)
	local before = life.stats.vitality
	sim:choose(life, goChoice(id) :: number, nil)
	local v = sim:battleView(life)
	check(life.battle ~= nil and v and v.auto == true, "going in starts a raid")
	check(v and v.stage and v.stage.kind == "halls" and v.stage.index == 1 and v.stage.count == 2 and #v.stages == 2 and v.stages[2].kind == "boss", "in stages: the halls, then the boss room")
	local tokens = HW.state(life).byEvent[id]
	local monster = life.battle and life.battle.name
	check(type(monster) == "string" and monster ~= "The Gate's monsters" and string.sub(monster, 1, 1) == string.upper(string.sub(monster, 1, 1)), "the halls go by the name of the Gate's own monsters (" .. tostring(monster) .. ")")
	local _ = tokens
	check(v and v.checkpoint and v.checkpoint.reason == "start" and v.played == nil, "it starts at the doors: nothing has happened yet")
	local names = {}
	for _, o in (v and v.options) or {} do
		table.insert(names, o.action)
	end
	check(table.concat(names, ",") == "push,recover,flee", "the only moves are push on, a potion and pull out (" .. table.concat(names, ",") .. ")")
	check(v and v.threat and v.threat.level >= 1 and v.threat.level <= 5, "with a threat rating for this Hunter")
	-- a potion is free
	life.stats.vitality = math.floor(before * 0.5)
	local turn = life.battle.turn
	sim:battleAct(life, "recover", nil)
	local v2 = sim:battleView(life)
	check(life.stats.vitality > math.floor(before * 0.5) and life.battle.turn == turn and me(v2).recovers == me(v).recovers - 1, "a potion heals and costs no time")
	-- leaving at the doors costs nothing but the choice's own price
	local hp = life.stats.vitality
	sim:battleAct(life, "flee", nil)
	check(life.battle == nil and life.alive and life.stats.vitality == hp and life.battleDone and life.battleDone.outcome == "fled", "pulling out at the doors costs no Health")
end

-- 4. pushing on
print("4. pushing on")
do
	local cleared, bossSeen, won, legacyOk = false, false, false, true
	local turnsOk, breath = true, false
	for seed = 1, 12 do
		local life = hunter(400 + seed, 3, 0.8, "guild_hunter")
		local id = card(life, "hw_raid_", 3, "_guild")
		local money = life.money
		sim:choose(life, goChoice(id) :: number, nil)
		local guard = 0
		while life.alive and life.battle and guard < 60 do
			guard += 1
			local hpBefore = life.stats.vitality
			-- (the old moves still mean push)
			local rep = sim:battleAct(life, if guard % 2 == 0 then "strike" else "push", if guard % 2 == 0 then "fight" else nil)
			if not rep then
				legacyOk = false
				break
			end
			local batch = if life.battle then life.battle.played else (life.battleDone and life.battleDone.played)
			if not batch or #batch.turns == 0 then
				turnsOk = false
				break
			end
			for _, t in batch.turns do
				if not (t.bossHp and t.bossMaxHp and t.hp and t.hp[tostring(life.id)] ~= nil and type(t.lines) == "table" and #t.entries >= 1 and t.stage) then
					turnsOk = false
				end
				for _, e in t.entries do
					if e.action == "strike" and not e.approach then
						turnsOk = false
					end
				end
				if t.stageCleared then
					cleared = true
					if t.bossHp == t.bossMaxHp and life.stats.vitality >= hpBefore - 400 then
						breath = true
					end
				end
			end
			if life.battle and life.battle.stage == 2 then
				bossSeen = true
				local v = sim:battleView(life)
				if not (v.stage.kind == "boss" and v.stages[1].cleared and v.checkpoint) then
					turnsOk = false
				end
			end
		end
		if life.battleDone and life.battleDone.outcome == "won" and life.money > money then
			won = true
		end
	end
	check(turnsOk, "every push plays turns, each with where the enemy and every fighter stood, what was said, and who did what")
	check(legacyOk, "the old moves (strike, guard) still push the fight on")
	check(cleared and breath, "a cleared stage ends the push, and brings on the next at full strength")
	check(bossSeen, "after the halls, the boss room, with the halls ticked off")
	check(won, "and a raid that is won pays")
end

-- 5. an emergency call
print("5. the emergency call")
do
	local life = hunter(51, 3, 0.6, "freelance_hunter")
	local id = card(life, "hw_break_", 3, "_h")
	local v = sim:view(life)
	check(life.pending == id and v.pending and string.find(v.pending.title, "Emergency Call", 1, true) ~= nil, "a Dungeon Break reaches a Hunter as an emergency call")
	local go = goChoice(id)
	check(go ~= nil, "which can be answered by going in")
	if go then
		sim:choose(life, go, nil)
		local bv = sim:battleView(life)
		check(bv and bv.stage and bv.stage.kind == "break" and bv.stage.count == 1, "one stage, in the street")
		Loader.finishBattle(sim, life)
	end
end

-- 6. how hard it is
print("6. how hard it is")
do
	-- a careful Hunter: a potion when badly hurt, out when there are none left and it's bad
	local function run(rank: number, hunterRank: number, share: number, careful: boolean, suffix: string?): (number, number, number)
		local wins, dead, out = 0, 0, 0
		for seed = 1, PER do
			local life = hunter(60000 + rank * 1000 + hunterRank * 100 + seed, hunterRank, share, if suffix == "_guild" then "guild_hunter" else "freelance_hunter")
			local id = card(life, "hw_raid_", rank, suffix)
			sim:choose(life, goChoice(id) :: number, nil)
			local guard = 0
			while life.alive and life.battle and guard < 80 do
				guard += 1
				local v = sim:battleView(life)
				local f = me(v)
				local action = "push"
				if careful and v.checkpoint and v.checkpoint.reason == "hurt" then
					if f.recovers > 0 then
						action = "recover"
					elseif f.hp < f.maxHp * 0.2 then
						action = "flee"
					end
				end
				sim:battleAct(life, action, nil)
			end
			if not life.alive then
				dead += 1
			elseif life.battleDone and life.battleDone.outcome == "won" then
				wins += 1
			else
				out += 1
			end
		end
		return wins / PER, dead / PER, out / PER
	end
	local rows = {}
	local evenOk, strongOk, underOk, carefulOk = true, true, true, true
	for r = 1, 6 do
		local w, d = run(r, r, 0.34, true)
		local ws = run(r, r, 0.7, true)
		local wu, du = 0, 0
		if r > 1 then
			wu, du = run(r, r - 1, 0.34, true)
		end
		local _, dReckless = run(r, r, 0.34, false)
		table.insert(rows, string.format("    %s: even %2.0f%% clear, %2.0f%% die (%2.0f%% if they never pull out); strong %2.0f%%; a rank under %2.0f%% clear, %2.0f%% die", RANKS[r], w * 100, d * 100, dReckless * 100, ws * 100, wu * 100, du * 100))
		-- (an S-rank Gate is a national raid: a lone S-rank with middling stats clearing one at
		-- all is the story; 15 in 100 is enough there)
		if w < (if r == 6 then 0.15 else 0.25) then
			evenOk = false
		end
		if ws < 0.85 then
			strongOk = false
		end
		if r > 1 and wu > 0.2 then
			underOk = false
		end
		if d > 0.3 or d > dReckless then
			carefulOk = false
		end
	end
	print(table.concat(rows, "\n"))
	check(evenOk, "a Hunter of the Gate's rank with middling stats and a plain weapon can clear a rostered raid alone (25+ in 100 at E to A, 15+ at S)")
	check(strongOk, "a strong one nearly always (85+)")
	check(underOk, "one a rank under almost never (20 or fewer)")
	check(carefulOk, "and a Hunter who drinks and pulls out when badly hurt mostly lives (at most 30 in 100 die, and fewer than the reckless)")
end

-- 7. going to get one
print("7. going to get a raid")
do
	local kinds = {
		{ aff = "roster", career = "freelance_hunter", act = "bl_roster", up = "bl_roster_up", card = "^hw_raid_%a$" },
		{ aff = "guild", career = "guild_hunter", act = "bl_guild_raid", up = "bl_guild_raid_up", card = "^hw_raid_%a_guild$" },
		{ aff = "own", career = nil, act = "bl_licence", up = "bl_licence_up", card = "^hw_raid_%a_own$" },
	}
	local function make(seed: number, k: any): any
		local life = hunter(seed, 3, 0.5, k.career)
		if k.aff == "own" then
			life.flags.sgg_own = true
		end
		for _, id in { k.act, k.up } do
			life[sim:budgetOf(sim.activitiesById[id])] = 6
		end
		return life
	end
	local offered, wrongly = 0, {}
	for _, k in kinds do
		local life = make(700, k)
		for _, other in kinds do
			local visible, enabled = sim:activityState(life, sim.activitiesById[other.act])
			if other == k then
				if visible and enabled then
					offered += 1
				end
			elseif visible and enabled then
				table.insert(wrongly, k.aff .. " is offered " .. other.act)
			end
		end
	end
	check(offered == 3 and #wrongly == 0, "the roster desk, the guild's strike list and the licence desk are each open to their own Hunters only" .. (if #wrongly > 0 then ": " .. table.concat(wrongly, "; ") else ""))
	local up, right, strange, upRank, total = 0, 0, 0, 0, 0
	for i, k in kinds do
		for seed = 1, 30 do
			local life = make(7000 + i * 100 + seed, k)
			local rep = sim:doActivity(life, k.act)
			total += 1
			if rep and life.pending then
				up += 1
				if string.match(life.pending, k.card) then
					right += 1
					if string.sub(life.pending, 9, 9) ~= "C" then
						strange += 100
					end
				elseif string.match(life.pending, "^hw_red_") or string.match(life.pending, "^hw_double_") then
					strange += 1
				end
			end
			local reach = make(7500 + i * 100 + seed, k)
			sim:doActivity(reach, k.up)
			if reach.pending and string.match(reach.pending, "^hw_%a+_B") then
				upRank += 1
			end
		end
	end
	check(up == total and right + strange == total and right > total * 0.7, string.format("asking puts a Gate of your rank in front of you at once: your own kind of raid card (%d of %d), or a Gate that turned out to be more than it read (%d)", right, total, strange))
	check(upRank >= total * 0.7, string.format("and asking above your rank gets a Gate a rank up (%d of %d read B)", upRank, total))
	-- it is a real Gate: on the board, and going in is a raid like any other
	local life = make(7900, kinds[2])
	local board = #(HW.state(life).recent or {})
	sim:doActivity(life, "bl_guild_raid")
	check(#(HW.state(life).recent or {}) == board + 1, "the Gate is on the incident board")
	local go = life.pending and goChoice(life.pending)
	if go then
		sim:choose(life, go, nil)
	end
	check(life.battle ~= nil and life.battle.auto == true, "and going in is a raid")
	-- a world without Gates has nothing on the board
	local after = make(7901, kinds[1])
	after.flags.world_rewritten = true
	local rep = sim:doActivity(after, "bl_roster")
	check(rep ~= nil and after.pending == nil, "where there are no Gates, there is nothing to sign up for")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nRaids hold: a licence, a roster or a call; you go in; it plays out; you push on or pull out.")
