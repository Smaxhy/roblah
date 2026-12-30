--[[
	NOBODY DIES IN THERE, IN TURNS TOO (Engine/Battle.isSafe): a rank exam, a class trial, a practice Gate and
	every other door whose row says `safe` promise it. The walked Gate keeps the promise (HunterLive/Dungeon);
	this is the same Gate fought in turns.
	  1. every door that says it is safe is safe in turns
	  2. forty lives fall in one: all alive, all out of the fight, the fight lost, and with some Health back
	  3. the same foe without such a door still kills: a real Gate is as deadly as it was
	Run: lune run tests/safe_gate_check
]]
local process = require("@lune/process")
process.env.FIGHT_BALANCE_LIB = "1"
local Balance = require("../tools/fight_balance")
local sim, pack, Battle = Balance.sim, Balance.pack, Balance.Battle
local failures = 0
local function check(ok: any, msg: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or extra == nil then "" else "  (" .. tostring(extra) .. ")"))
	if not ok then
		failures += 1
	end
end

print("1. the doors")
do
	local n, bad = 0, {}
	for _, doors in { pack.storyDungeons or {}, pack.practiceGates or {} } do
		for id, d in doors do
			if d.safe then
				n += 1
				if not Battle.isSafe(sim, id) then
					table.insert(bad, id)
				end
			elseif Battle.isSafe(sim, id) then
				table.insert(bad, id)
			end
		end
	end
	check(n >= 15 and #bad == 0, string.format("%d doors say nobody dies behind them, and keep it", n), table.concat(bad, ", "))
	check(Battle.isSafe(sim, "rank_exam_D") and Battle.isSafe(sim, "practice_E") and not Battle.isSafe(sim, nil), "a rank exam and a practice Gate are two of them")
end

-- a Hunter far too weak for the foe, who only ever swings at it
local function falls(seed: number, story: string?): (any, any, number)
	local life = Balance.hunter(seed, 1, 0.2, "normal")
	life.savedOnce = true -- (nobody comes for them: the door has to do it)
	Battle.begin(sim, life, "orc_warlord", { title = "A test", story = story })
	local key = tostring(life.id)
	local lives = { [key] = life }
	local turns = 0
	while life.battle and turns < 300 do
		turns += 1
		if Battle.turn(sim, life, lives, key, { action = "attack" }) == nil then
			break
		end
	end
	return life, life.battleDone, turns
end

print("2. forty lives fall in an exam")
do
	local dead, open, won, low = 0, 0, 0, 1
	for i = 1, 40 do
		local life, done = falls(7000 + i * 13, "rank_exam_D")
		if not life.alive then
			dead += 1
		end
		if not done then
			open += 1
		elseif done.outcome == "won" then
			won += 1
		else
			low = math.min(low, life.stats[sim.vital] / sim:maxHealthOf(life))
		end
	end
	check(dead == 0, "nobody died of it", dead)
	check(open == 0, "and every fight came to its end", open)
	check(won < 40 and low >= 0.1, string.format("whoever fell went home with %.0f%% of their Health or more", low * 100), won)
end

print("3. a real Gate")
do
	local dead = 0
	for i = 1, 40 do
		local life = falls(7000 + i * 13, nil)
		if not life.alive then
			dead += 1
		end
	end
	check(dead >= 20, string.format("the same foe without the door: %d of 40 died", dead), dead)
end
if failures > 0 then
	print(string.format("safe_gate_check: %d FAILED", failures))
	process.exit(1)
end
print("safe_gate_check: all good")
