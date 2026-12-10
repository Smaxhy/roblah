--[[
	FIGHT BALANCE (BitLeveling): how often a Hunter clears a Gate fought in turns, by rank, by
	how strong they are and by world, against the fight that played itself (Engine/Battle's raid
	mode before turns). Read-only: it plays headless fights and prints a table.

		lune run tools/fight_balance                       40 fights a cell, every rank
		lune run tools/fight_balance -- --per 80 --worlds normal,crisis
		lune run tools/fight_balance -- --modes average --ranks B,A --rankpower 1,1,1,1.1,0.8,1

	Rows: E..S. Columns, for each world:
	  OLD      the fight plays itself to its pauses (push), with a potion when badly hurt and out
	           when there are none and it's bad (tests/raidmode_check's careful Hunter)
	  NO TAP   turns, the sensible choice every turn, never tapping (every timing a miss: the
	           normal result), losing every boss moment
	  AVERAGE  the same choices, average hands: taps mostly in the zone, a perfect now and then,
	           two boss moments in three won
	  PERFECT  every tap perfect, every boss moment perfect
	Each cell: clear % / die % for a Hunter of the Gate's rank with middling stats (a third of
	the rank's caps), then the same for a strong one (70%) and one a rank under.
]]

local process = require("@lune/process")
local Loader = require("../tests/loader")

local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[string.sub(a, 3)] = true
			else
				args[string.sub(a, 3)] = value
				i += 1
			end
		end
		i += 1
	end
end

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Battle = Loader.require(root.Engine.Battle)
local Weapons = Loader.require(root.Hunter.Weapons)
local sim = Engine.new(pack)
-- (a knob to try: --TURNS_HP 1.6 sets Battle.TURNS_HP for this run)
local FightTurns = Loader.require(root.Engine.FightTurns)
for k, v in args do
	if type(Battle[k]) == "number" and tonumber(v) then
		Battle[k] = tonumber(v)
	elseif type(FightTurns[k]) == "number" and tonumber(v) then
		FightTurns[k] = tonumber(v)
	end
end
-- (and --rankpower 1,1,1,1.1,0.8,1 sets Battle.TURNS_RANK_POWER, E..S)
if type(args.rankpower) == "string" then
	local i = 0
	for part in string.gmatch(args.rankpower, "[^,]+") do
		i += 1
		Battle.TURNS_RANK_POWER[i] = tonumber(part) or 1
	end
end

local Balance = {}
local RANKS = { "E", "D", "C", "B", "A", "S" }
local CORE = { "strength", "agility", "intelligence", "willpower", "charisma" }
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

-- a licensed Hunter of a rank, with stats at a share of the rank's caps (tests/raidmode_check)
local function hunter(seed: number, rank: number, share: number, world: string): any
	local life = sim:newLife({ seed = seed, difficulty = world })
	life.age = 26
	life.year = 8
	life.form = "hunter_" .. string.lower(RANKS[rank])
	life.flags.awakened, life.flags.licensed = true, true
	life.pending = nil
	life.queue = {}
	life.scheduled = {}
	life.career = { id = "freelance_hunter", rank = 2, years = 2 }
	for _, key in CORE do
		life.stats[key] = math.floor(sim:statCap(life, key) * share)
	end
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
	-- a class, as a Hunter has: one of the six, by seed
	local class = CLASSES[(seed % #CLASSES) + 1]
	gw.class = class
	life.flags["class_" .. class] = true
	return life
end
Balance.hunter = hunter

local function card(life: any, rank: number): string
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = rank, rank
	local id = "hw_raid_" .. RANKS[rank]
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

-- how a player of these hands plays a boss moment
local function gameInput(spec: any, win: boolean, perfect: boolean): any
	if spec.kind == "weakpoint" then
		return { hits = if perfect then spec.rounds elseif win then spec.rounds - 1 else 0 }
	elseif spec.kind == "struggle" then
		return { taps = if perfect then math.ceil(spec.need * 1.4) elseif win then spec.need else math.floor(spec.need / 2) }
	elseif spec.kind == "runes" then
		return { order = if win then table.clone(spec.order) else { -1 }, mistakes = 0 }
	elseif spec.kind == "crystals" then
		return { broken = if win then spec.count else 1, left = if perfect then 3 else 0 }
	end
	return {}
end
Balance.gameInput = gameInput

-- one hand's timings: OLD has none (it plays itself)
local HANDS = {
	none = function(_r)
		return 0, 0, false, false
	end,
	average = function(r)
		local function tap(): number
			local x = r:NextNumber()
			if x < 0.1 then
				return 0
			elseif x < 0.25 then
				return 1
			end
			return 0.3 + r:NextNumber() * 0.6
		end
		local g = r:NextNumber()
		return tap(), tap(), g < 0.66, g < 0.2
	end,
	perfect = function(_r)
		return 1, 1, true, true
	end,
}
Balance.HANDS = HANDS

-- one fight. mode: "old" | "none" | "average" | "perfect". Returns "won" | "dead" | "out", turns
function Balance.fight(seed: number, gateRank: number, hunterRank: number, share: number, world: string, mode: string): (string, number)
	pack.raid.turns = mode ~= "old"
	local life = hunter(seed, hunterRank, share, world)
	local id = card(life, gateRank)
	sim:choose(life, goChoice(id) :: number, nil)
	local state = seed * 2654435761 % 2147483647
	local r = {
		NextNumber = function(_self)
			state = (state * 48271) % 2147483647
			return state / 2147483647
		end,
	}
	local guard = 0
	local turns = 0
	while life.alive and life.battle and guard < 160 do
		guard += 1
		local v = sim:battleView(life)
		local f = me(v)
		if mode == "old" then
			local action = "push"
			if v.checkpoint and v.checkpoint.reason == "hurt" then
				if f.recovers > 0 then
					action = "recover"
				elseif f.hp < f.maxHp * 0.2 then
					action = "flee"
				end
			end
			sim:battleAct(life, action, nil)
		else
			local t = v.turns
			local hit, brace, win, perfect = HANDS[mode](r)
			if t.game then
				sim:battleGame(life, if mode == "none" then nil else gameInput(t.game, win, perfect), 1)
			else
				turns += 1
				local ratio = f.hp / math.max(1, f.maxHp)
				local choice
				if ratio < 0.3 and (t.potions or 0) > 0 then
					choice = { action = "potion" }
				elseif ratio < 0.2 and (t.potions or 0) <= 0 then
					choice = { action = "flee" }
				else
					local b = life.battle
					local fighter = b.fighters[1]
					local auto = Battle.autoChoice(sim, b, fighter, life)
					choice = { action = auto.action, skill = auto.skill and auto.skill.id }
				end
				choice.timing = { hit = hit, guard = brace }
				local _, why = sim:battleTurn(life, choice)
				if why then
					error(why)
				end
			end
		end
	end
	pack.raid.turns = true
	if not life.alive then
		return "dead", turns
	elseif life.battleDone and life.battleDone.outcome == "won" then
		return "won", turns
	end
	return "out", turns
end

function Balance.cell(per: number, gateRank: number, hunterRank: number, share: number, world: string, mode: string): (number, number, number)
	local wins, dead, turns = 0, 0, 0
	for seed = 1, per do
		local how, n = Balance.fight(60000 + gateRank * 1000 + hunterRank * 100 + seed, gateRank, hunterRank, share, world, mode)
		if how == "won" then
			wins += 1
		elseif how == "dead" then
			dead += 1
		end
		turns += n
	end
	return wins / per, dead / per, turns / per
end

if process.env.FIGHT_BALANCE_LIB ~= "1" then
	local per = tonumber(args.per) or 40
	local worlds = string.split(tostring(args.worlds or "normal"), ",")
	local modes = string.split(tostring(args.modes or "old,none,average,perfect"), ",")
	for _, world in worlds do
		print(string.format("\n%s world, %d fights a cell: clear%% / die%%  (even | strong | a rank under)", world, per))
		local head = "      "
		for _, m in modes do
			head ..= string.format("%-28s", string.upper(m))
		end
		print(head)
		for rk = 1, 6 do
			-- (--ranks B,A: only those rows)
			if type(args.ranks) == "string" and not string.find("," .. string.upper(args.ranks) .. ",", "," .. RANKS[rk] .. ",", 1, true) then
				continue
			end
			local row = "  " .. RANKS[rk] .. "   "
			for _, m in modes do
				local w, d = Balance.cell(per, rk, rk, 0.34, world, m)
				local ws, ds = Balance.cell(per, rk, rk, 0.7, world, m)
				local wu, du = 0, 0
				if rk > 1 then
					wu, du = Balance.cell(per, rk, rk - 1, 0.34, world, m)
				end
				row ..= string.format("%3.0f/%-3.0f|%3.0f/%-3.0f|%3.0f/%-3.0f   ", w * 100, d * 100, ws * 100, ds * 100, wu * 100, du * 100)
			end
			print(row)
		end
	end
end

Balance.Battle, Balance.FightTurns, Balance.sim, Balance.pack = Battle, FightTurns, sim, pack
return Balance
