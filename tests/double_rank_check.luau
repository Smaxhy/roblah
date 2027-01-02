--[[
	THE DOUBLE RANK-UP (the owner: "give low levels a faster chance to double rank up"): Engine/HunterWorld.leapNeed,
	leapGate and reassess, Games/BitLeveling/Events/RankDay (aw_double_), Opening.rankUp's words, and who the server
	gives the stars to (server/HunterLive/ClearHaul).
		lune run tests/double_rank_check
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Engine.HunterWorld
local Opening = Loader.require(root.Games.BitLeveling.Opening)
local Progression = Loader.require(root.Hunter.Progression)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end
local sim = Engine.new(pack)
local leap = HW.config(pack).awakening.reassess.leap
local FORM = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
local function hunter(rank: number, stat: number?): any
	local life = sim:newLife({ seed = 900 + rank, birthEra = "under", district = "daegu" })
	life.age, life.year = 17, 20
	life.pending, life.queue, life.scheduled = nil, {}, {}
	life.form = FORM[rank]
	life.flags.aw_done, life.flags.licensed, life.flags.rank_day = true, true, true
	life.flags.world_rewritten, life.flags.leveler, life.flags.hw_reassess_waiting = nil, nil, nil
	for _, k in { "strength", "agility", "intelligence", "willpower", "vitality" } do
		life.stats[k] = stat or 20
	end
	HW.state(life).counts.won = 0
	return life
end
local function win(life: any, read: number, grade: string): any
	local got = HW.leapGate(sim, life, read, grade)
	HW.state(life).counts.won += 1
	return got, HW.reassess(sim, life)
end
local function answer(life: any, id: string, pick: number)
	life.pending = id
	HW.onShow(sim, life, sim.eventsById[id])
	sim:choose(life, pick, nil)
end

print("what earns it")
do
	local life = hunter(1, leap.stat[1])
	check(HW.playerRank(sim, life) == 1, "an E-rank to begin with")
	local n = HW.leapNeed(sim, life)
	check(n and n.rank == 3 and n.stars == 0 and n.of == leap.stars[1], "a new E-rank can see it from the start: 0 stars, straight to C")
	check(HW.leapGate(sim, life, 1, "B").got == 0, "an ordinary clear of their own rank gives none")
	check(HW.leapGate(sim, life, 1, "A").got == leap.clean, "a clean one gives one")
	check(HW.leapGate(sim, life, 2, "D").got == leap.above, "a Gate over their rank gives two, however it went")
	local d = hunter(2)
	check(HW.leapGate(sim, d, 1, "S").got == 0, "a Gate under their rank gives nothing, however clean: it can't be farmed")
	local up = hunter(2)
	HW.state(up).leap = 9999
	check(HW.leapNeed(sim, up).stars == leap.stars[2], "never more stars than it asks for")
	HW.state(up).leap = "x"
	check(HW.leapNeed(sim, up).stars == 0, "and a broken or an older save starts at none")
	for r = 4, 6 do
		check(HW.leapNeed(sim, hunter(r)) == nil, "not from " .. ({ "", "", "", "B", "A", "S" })[r] .. " up: it's for the young ones")
	end
end

print("quicker than the ordinary way")
for rank = 1, 3 do
	local life = hunter(rank, leap.stat[rank])
	local need = HW.reassessNeed(sim, life)
	local gates, card = 0, nil
	while gates < 60 and not card do
		gates += 1
		local _
		_, card = win(life, rank + 1, "A")
		if card and string.find(card, "aw_reassess_") then -- (the ordinary letter: turned down, and on)
			answer(life, card, #sim.eventsById[card].choices)
			life.queue, life.pending, card = {}, nil, nil
		end
	end
	local id = leap.card .. HW.rankLetter(rank + 2)
	check(card == id and life.queue[1] == id, string.format("%s: %d clean Gates over their rank and the letter is there (one rank alone asks %d)", HW.rankLetter(rank), gates, need.of), card)
	check(gates < need.of, "  in fewer Gates than a single rank takes", gates)
	local ev = sim.eventsById[id]
	local seen = HW.state(life).byEvent[id].tokens
	check(seen.gRank and seen.gTrueRank, "  and it says from what to what")
	answer(life, id, 1)
	check(HW.playerRank(sim, life) == rank + 2, "  taken: two ranks up at once", HW.playerRank(sim, life))
	check(life.flags.double_ranked and not life.flags.hw_reassess_waiting and not life.flags["hw_on_" .. id], "  it's on their record, and nothing waits any more")
	check(HW.leapNeed(sim, life) == nil, "  and it happens once in a life")
	local _ = ev
end

print("when it waits")
do
	local life = hunter(1, leap.stat[1] - 5)
	HW.state(life).leap = leap.stars[1]
	check(HW.reassess(sim, life) == nil, "every star but too weak: no letter yet")
	local up = Opening.rankUp(sim, life)
	check(up and string.find(up.text, tostring(leap.stat[1]), 1, true) ~= nil, "and the goal says what to train to", up and up.text)
	HW.state(life).counts.won = 10
	check(HW.reassess(sim, life) == "aw_reassess_D", "the ordinary letter is never held back for it")
	local t = HW.state(life).byEvent.aw_reassess_D.tokens
	check(string.find(t.gLeap, "DOUBLE RANK-UP", 1, true) ~= nil, "and it says what they could have instead")
	for i, c in sim.eventsById.aw_reassess_D.choices do
		if c.result and c.result.form then
			answer(life, "aw_reassess_D", i)
			break
		end
	end
	check(HW.playerRank(sim, life) == 2 and HW.leapNeed(sim, life).stars == leap.stars[1], "taken: one rank up, and the stars stay")
	local no = hunter(1, 99)
	HW.state(no).leap = leap.stars[1]
	local id = HW.reassess(sim, no)
	answer(no, id :: string, #sim.eventsById[id :: string].choices)
	no.queue, no.pending = {}, nil
	check(HW.playerRank(sim, no) == 1 and not no.flags.double_ranked, "turned down: the old rank stays")
	local came = 0
	for g = 1, 6 do
		HW.state(no).counts.won += 1
		if HW.reassess(sim, no) then
			came = g
			break
		end
	end
	check(came >= 1 and came <= 4, "and they ask again a few Gates later", came)
	local lev = hunter(1, 99)
	lev.flags.leveler = true
	check(HW.leapNeed(sim, lev) == nil, "not for who climbs their own way already")
end

print("how they know")
do
	local life = hunter(1, 20)
	local up = Opening.rankUp(sim, life)
	check(up and string.find(up.why, "Skip a rank", 1, true) ~= nil, "the goal says how before the first star", up and up.why)
	HW.leapGate(sim, life, 2, "A")
	up = Opening.rankUp(sim, life)
	check(up and string.find(up.text, "DOUBLE RANK-UP", 1, true) ~= nil and (up.progress or 0) > 0, "and counts them once there is one", up and up.text)
	check(up and #up.text <= 48, "in few words", up and #up.text)
	-- (an old letter that lay there before: nothing odd on it)
	life.queue, life.flags.hw_reassess_waiting = { "aw_reassess_D" }, true
	HW.state(life).byEvent.aw_reassess_D = { tokens = { gRank = "D-rank" } }
	HW.onShow(sim, life, sim.eventsById.aw_reassess_D)
	check(HW.state(life).tokens.gLeap == "", "and a letter from before it reads as it did")
end

print("who gets the stars")
do
	local src = fs.readFile("src/server/HunterLive/ClearHaul.luau")
	check(string.find(src, "rec.downs) or 0) > 0 then nil else letter", 1, true), "a run with a fall in it isn't a clean one, whatever its grade")
	check(string.find(src, "not carried", 1, true) and string.find(src, "HW.leapGate", 1, true), "nobody who was carried")
	local G = Loader.require(root.Hunter.ClearGrade)
	local quick = G.of({ rooms = 3, seconds = 200, taken = 100, health = 200, falls = 0 })
	local rough = G.of({ rooms = 3, seconds = 420, taken = 900, health = 200, falls = 0 })
	check((quick == "S" or quick == "A") and rough ~= "S" and rough ~= "A", "a clean, quick run is an A or an S; a slow and bloody one is not", quick .. " " .. rough)
end
local _ = Progression
print(if failures > 0 then string.format("\ndouble_rank_check: %d FAILED", failures) else "\ndouble_rank_check: all ok")
process.exit(if failures > 0 then 1 else 0)
