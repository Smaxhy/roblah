--[[
	SKIP TO 12 (the owner: "add the option to skip till age 12 too"; Sim:skipChildhood, handlers.skipChildhood):
		lune run tests/skip_childhood_check [lives]
	  - it works from any moment of a childhood: with the first card up, with any other card up, between two years
	  - you are 12, alive and well, with your Rank Day card up (born long before the Gates: just 12), nothing else waiting
	  - the class picked in the creator is the class you wake up as, and no rank or licence came before that card
	  - the family is as old as after twelve lived years, and the later parts of your family's story still come
	  - and the life goes on from there like any other
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local LIVES = tonumber(process.args[1]) or 120

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and detail ~= "" then ": " .. tostring(detail) else ""))
	failures += if ok then 0 else 1
end

local CLASSES = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }
local bad: { [string]: { string } } = {}
local function no(what: string, seed: number, why: any?)
	bad[what] = bad[what] or {}
	table.insert(bad[what], "life " .. seed .. (if why ~= nil then " (" .. tostring(why) .. ")" else ""))
end
local function answer(life: any)
	local n = 0
	while life.alive and life.pending and n < 60 do
		n += 1
		local e = sim.eventsById[life.pending]
		for i = 1, #e.choices do
			if sim:choose(life, i) then
				break
			end
		end
	end
end
local rankDays, later, slowest = 0, 0, 0
for seed = 1, LIVES do
	local era = if seed % 4 == 0 then "before" elseif seed % 4 == 1 then "under" else nil
	local life = sim:newLife({ seed = 77000 + seed, birthEra = era, affinities = { CLASSES[seed % 6 + 1] } })
	sim:advance(life, sim.newReport())
	-- (from the first card, from between two years, or from whatever is up at two to ten)
	local from = seed % 11
	for _ = 1, from do
		answer(life)
		if not life.alive then
			break
		end
		sim:ageUp(life)
	end
	if seed % 3 == 0 then
		answer(life)
	end
	if not life.alive then
		continue
	end
	local ages, was = {}, life.age
	for _, rel in life.relations do
		if rel.alive and rel.age then
			ages[rel.id] = rel.age
		end
	end
	local year, t0 = life.year, os.clock()
	local report, err = sim:skipChildhood(life)
	slowest = math.max(slowest, os.clock() - t0)
	if not report then
		no("skipped", seed, err)
		continue
	end
	if life.age ~= 12 or life.year ~= year + 12 - was then
		no("age", seed, life.age .. ", year " .. life.year)
	end
	if not life.alive or life.stats[sim.vital] < 40 then
		no("well", seed, life.stats[sim.vital])
	end
	if life.skimming ~= nil then
		no("clean", seed)
	end
	if life.flags.licensed and not life.flags.rank_day then
		no("early", seed)
	end
	for _, rel in life.relations do
		if ages[rel.id] and rel.alive and rel.age ~= ages[rel.id] + 12 - was then
			no("family", seed, tostring(rel.name) .. " " .. ages[rel.id] .. " to " .. rel.age .. " in " .. 12 - was)
			break
		end
	end
	if pack.opening.rankDayAge(life) <= 12 then
		rankDays += 1
		if not life.pending then
			no("card", seed, "nothing up")
		elseif not life.flags.rank_day then
			no("card", seed, life.pending)
		end
		local want = CLASSES[seed % 6 + 1]
		answer(life)
		if not life.flags["class_" .. want] then
			local got = {}
			for _, c in CLASSES do
				if life.flags["class_" .. c] then
					table.insert(got, c)
				end
			end
			no("class", seed, want .. ", got " .. table.concat(got, " ") .. " as " .. tostring(life.form))
		end
	elseif life.flags.rank_day or life.flags.licensed then
		no("early", seed, "born " .. tostring(life.bornYear))
	end
	-- (and on)
	for _ = 1, 6 do
		answer(life)
		if not life.alive or life.battle or life.duel or life.run then -- (a Gate it went into: that is going on)
			break
		end
		local on, why = sim:ageUp(life)
		if not on then
			no("goes on", seed, why)
			break
		end
	end
	if life.flags.ot_b2 then
		later += 1
	end
	local again = life.alive and sim:skipChildhood(life)
	if again then
		no("again", seed)
	end
end
local function say(what: string, msg: string)
	local b = bad[what] or {}
	check(#b == 0, msg, #b .. " of " .. LIVES .. ": " .. table.concat(b, "; ", 1, math.min(5, #b)))
end
say("skipped", "it can be pressed at any moment of a childhood, a card up or not")
say("age", "you are 12, in the year you'd be 12")
say("well", "alive and well")
say("card", "Rank Day's card is up")
say("early", "no rank and no license before it")
say("class", "and you wake up as the class you picked")
say("family", "the family is as much older as you are")
say("goes on", "the life goes on from there")
say("again", "there is nothing to skip after 12")
say("clean", "nothing of the skipping is kept in the life")
check(later > LIVES * 0.4, string.format("your family's story goes on at sixteen (%d of %d)", later, LIVES))
check(rankDays > LIVES * 0.5, string.format("%d of the %d had their Rank Day at 12", rankDays, LIVES))
check(slowest < 1.5, string.format("the longest took %.2f seconds", slowest))
print(if failures == 0 then "all good" else failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
