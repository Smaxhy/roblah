--[[
	HOW RARE DROPS ARE (Hunter/Drops), measured: weapon caches, chests, hoards and high-rank crystals.
	  1. the odds themselves, over 200,000 throws each
	  2. a life's cards (Estate.spoils): the same grades, no dice of the life's used
	  3. the server asks Hunter/Drops everywhere, and nothing else decides
	Run: lune run tests/drops_check
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local sim = Engine.new(pack)
local Drops = Loader.require(root.Hunter.Drops)
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end
local L = { "E", "D", "C", "B", "A", "S" }
math.randomseed(24)
local rng = { NextNumber = function(_self: any): number
	return math.random()
end }

print("1. the odds")
local N = 200000
local own = {}
for r = 1, 6 do
	local n = table.create(6, 0)
	local bossOwn = 0
	for _ = 1, N do
		local g = Drops.grade(r, rng:NextNumber())
		n[g] += 1
		if Drops.grade(r, rng:NextNumber(), "boss") == r then
			bossOwn += 1
		end
	end
	own[r] = n[r] / N
	local words = {}
	for g = r, 1, -1 do
		table.insert(words, string.format("%s %.1f%%", L[g], n[g] / N * 100))
	end
	print(string.format("        a %s monster's crystal: %s; a boss's is %s %.0f%%", L[r], table.concat(words, ", "), L[r], bossOwn / N * 100))
	for g = r + 1, 6 do
		check(n[g] == 0, "never above the monster's rank")
	end
	check(bossOwn / N >= own[r], L[r] .. ": a boss's crystal is of its rank at least as often")
end
check(own[6] < 0.08 and own[5] < 0.2 and own[6] > 0.05, "an S crystal is rare, from an S monster too", own[6])
for r = 2, 6 do
	check(own[r] < own[r - 1], L[r] .. "-rank crystals are rarer than " .. L[r - 1])
	check(Drops.cache(r) < Drops.cache(r - 1) and Drops.chest(r, true) < Drops.chest(r - 1, true) and Drops.chest(r) < Drops.chest(r - 1), L[r] .. "-rank weapons come more rarely than " .. L[r - 1])
end
check(Drops.cache(1) < 0.135 / 4 and Drops.cache(1, "boss") < 0.31 / 4, "a weapon cache is at least four times rarer than it was, at every rank")
check(Drops.chest(6, true, 100) < 0.1 and Drops.chest(1, true, 100) < 0.5, "Luck helps, and doesn't undo it")

print("2. a life's cards")
for r = 1, 6 do
	local life = sim:newLife({ seed = 50 + r, difficulty = "normal" })
	life.age = 30
	check(life.rng ~= nil, "(the life has dice)")
	local before = tostring(life.rng)
	local got = table.create(6, 0)
	local extra = {}
	for _ = 1, 400 do
		pack.estate.spoils(sim, life, r, extra, false)
	end
	local all = 0
	for _, row in life.mats.graded do
		for g = 1, 6 do
			got[g] += row[g]
			all += row[g]
		end
	end
	check(all == 400 * pack.estate.SPOILS[r], L[r] .. ": every crystal is kept, none lost", all)
	check(math.abs(got[r] / all - own[r]) < 0.02, string.format("%s: %.1f%% of them are %s-grade", L[r], got[r] / all * 100, L[r]))
	check(type(life.rng) ~= "table" and tostring(life.rng) == before, L[r] .. ": the life's own dice weren't touched")
	if r == 6 then
		print("        \"" .. extra[1].text .. "\"")
		local e2 = {}
		pack.estate.spoils(sim, life, 6, e2, true)
		print("        \"" .. e2[1].text .. "\"")
	end
end

print("3. nothing else decides")
local live = fs.readFile("src/server/HunterLive/init.luau")
local dungeon = fs.readFile("src/server/HunterLive/Dungeon.luau")
check(string.find(live, "math.random() < Drops.cache(whole, from)", 1, true) ~= nil, "the cache beside a crystal")
check(string.find(live, "Drops.grade(rank, math.random(), from)", 1, true) ~= nil, "a crystal's grade")
check(string.find(dungeon, 'if m.boss then "boss" elseif m.mid then "mid" elseif m.elite or led then "elite" else nil', 1, true) ~= nil, "the dungeon says who it fell from")
check(string.find(dungeon, "Drops.chest(lootRank, big, life.stats.luck)", 1, true) ~= nil, "chests and hoards")

if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\ndrops_check: all held")
