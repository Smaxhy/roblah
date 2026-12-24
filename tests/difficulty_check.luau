--[[
	HOW HARD (BitLeveling): Easy, Medium, Hard and Extreme (Games/BitLeveling/Spec.difficulties).
		lune run tests/difficulty_check
	  1. the four are there in order, each says its lives and its loot, and old saves still fit
	  2. lives: Easy falls once and gets up, the second time it's over; one fall takes one life even
	     when the fight, its record and its report all end it; the others have one; old age is final
	  3. loot: weapons and crystals come at 0.75, 1, 1.25 and 2 times
	  4. the SS+ and the Monarch are for Hard and Extreme; what was earned stays
	  5. the harder world is Hard's and Extreme's
]]
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Ladder = Loader.require(root.Hunter.Ladder)
local Forge = Loader.require(root.Hunter.Forge)
local sim = Engine.new(pack)
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
	if not ok then
		fails += 1
	end
end
local function life(diff: string?, seed: number?): any
	local l = sim:newLife({ seed = seed or 7, difficulty = diff })
	l.age, l.form = 26, "hunter_s"
	l.flags.awakened, l.flags.licensed = true, true
	l.pending, l.queue, l.savedOnce = nil, {}, true
	return l
end

print("1. the four")
local D = pack.difficulties
check(table.concat(D.order, " ") == "easy normal crisis extreme", "in order", table.concat(D.order, " "))
local want = { easy = { "Easy", 2, 0.75 }, normal = { "Medium", 1, 1 }, crisis = { "Hard", 1, 1.25 }, extreme = { "Extreme", 1, 2 } }
for id, w in want do
	local d = D[id]
	check(d.name == w[1] and d.lives == w[2] and d.loot == w[3], string.format("%s: %d %s, %sx loot", w[1], w[2], if w[2] == 1 then "life" else "lives", tostring(w[3])))
	local line = string.match(d.desc, "^(.-[%.!?])%s")
	check(line and #line <= 64 and string.find(line, "li[fv]e") and string.find(line, "loot"), "its row on the start screen says so", line)
end
check(sim:difficultyDef({ difficulty = nil }).name == "Medium", "an old save without one is Medium")

print("2. lives")
do
	local l = life("easy")
	local r = sim:newReport()
	l.stats[sim.vital] = 0
	HW.fellInFight(sim, l, r, { rank = 2, where = "a Gate", inGate = true })
	sim:kill(l, r, "Fell in the city")
	check(l.alive and l.livesUsed == 1 and l.stats[sim.vital] >= 50, "Easy: one fall, one life, and back on your feet", tostring(l.alive) .. " " .. tostring(l.livesUsed))
	check(sim:livesOf(l).left == 1 and sim:livesOf(l).total == 2, "one left")
	local said = false
	for _, e in r.entries do
		said = said or (type(e.text) == "string" and string.find(e.text, "last life", 1, true) ~= nil)
	end
	check(said and not r.died, "and it says so")
	Engine.SPARE_FOR = -1
	if sim.SPARE_FOR ~= -1 then
		(getmetatable(sim) :: any).__index.SPARE_FOR = -1
	end
	sim:kill(l, sim:newReport(), "Fell again")
	check(not l.alive, "the second fall ends it")
	for _, id in { "normal", "crisis", "extreme" } do
		local m = life(id)
		sim:kill(m, sim:newReport(), "Fell")
		check(not m.alive, D[id].name .. ": one life")
	end
	local old = life("easy")
	sim:kill(old, sim:newReport(), "Died of old age", true)
	check(not old.alive and old.livesUsed == nil, "old age is final on Easy too")
	local hit = life("easy")
	local rep = sim:newReport()
	sim:applyResult(hit, { [sim.vital] = -500, log = "A blow." }, rep)
	check(hit.alive and hit.livesUsed == 1, "a card that would end the life takes one of the two", tostring(hit.alive))
end

print("3. loot")
do
	local N = 1500
	local got, mats = {}, {}
	for _, id in D.order do
		local n = 0
		local l = life(id, 11)
		l.stats.luck = 0
		for _ = 1, N do
			local extra = {}
			l.stash = {}
			HW.loot(sim, l, { rank = 3, chance = 0.2 }, extra)
			for _, e in extra do
				if type(e.text) == "string" and string.sub(e.text, 1, 5) == "LOOT:" then
					n += 1
				end
			end
		end
		got[id] = n
		mats[id] = Forge.mats(l).crystals / N
	end
	for id, w in want do
		local m = got[id] / got.normal
		check(math.abs(m - w[3]) < 0.16 * math.max(1, w[3]), string.format("%s: %.2fx the weapons", w[1], m))
		local c = mats[id] / mats.normal
		check(math.abs(c - w[3]) < 0.08, string.format("%s: %.2fx the crystals", w[1], c))
	end
	local l, rolls = life("crisis"), 0
	for i = 1, 100 do
		rolls += sim:lootRolls(l, function()
			return (i - 0.5) / 100
		end)
	end
	check(rolls == 125, "gear is rolled for 1.25 times on Hard", rolls)
end

print("4. Monarch")
for id, w in want do
	local n, why = Ladder.canTake(6, {}, D[id].upgrades)
	local open = id == "crisis" or id == "extreme"
	check((n == 3) == open and (open or type(why) == "string"), w[1] .. (if open then ": up to the Monarch" else ": the first upgrade, and it says why"), n)
end
check(Ladder.effective(3, 6, {}) == 3, "a Monarch from before stays one")

print("5. the world")
for id, w in want do
	local mode = HW.modeOf(sim, life(id))
	check((mode == "crisis") == (id == "crisis" or id == "extreme"), w[1] .. ": " .. tostring(mode))
end
check((D.easy.foe.hp < 1 and D.easy.foe.dmg < 1) and (D.extreme.foe.hp > 1.3 and D.extreme.foe.dmg > 1.3) and D.crisis.foe.hp > 1 and D.crisis.foe.hp < D.extreme.foe.hp, "a Gate's monsters: weaker on Easy, stronger on Hard, far stronger on Extreme")

print(if fails == 0 then "\ndifficulty_check: all good" else string.format("\ndifficulty_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
