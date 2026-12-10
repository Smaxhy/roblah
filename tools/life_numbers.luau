--[[
	HOW FAR DO LIVES GET? Plays BitLeveling lives headlessly (tests/variety_lib.luau: the server's
	start and end of a life, a casual player at the keys, a few things off the DO tab a year) and
	prints the numbers a balance change has to keep:

	  awakened       the share of lives that awaken (any Hunter rank)
	  best rank      how many lives reach each rank at their best (E..S)
	  rank by 30     the average best rank at 30 among the awakened
	  stats at 30    the average of each core stat at 30
	  lifespan       the mean age at the end
	(the raids fought, won and lost: lune run tools/checkgame BitLeveling --lives 60)

		lune run tools/life_numbers                 60 lives
		lune run tools/life_numbers -- --lives 120 --seed 900
]]

local process = require("@lune/process")
local Loader = require("../tests/loader")
local V = require("../tests/variety_lib")

local args: any = {}
do
	local i = 1
	while i <= #process.args do
		local a = process.args[i]
		if string.sub(a, 1, 2) == "--" then
			local v = process.args[i + 1]
			if v == nil or string.sub(v, 1, 2) == "--" then
				args[string.sub(a, 3)] = true
			else
				args[string.sub(a, 3)] = v
				i += 1
			end
		end
		i += 1
	end
end
local LIVES = tonumber(args.lives) or 60
local SEED = tonumber(args.seed) or 4100

local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local RANKS = { "E", "D", "C", "B", "A", "S" }
local function rankOf(life): number
	local form = life.form and pack.forms and pack.forms[life.form]
	return (form and form.hunterRank) or 0
end

-- what happens to each life, year by year (Loader.ageUp is what V.playLife turns the year with)
local track: { [any]: any } = {}
local ageUp = Loader.ageUp
Loader.ageUp = function(s, life)
	local t = track[life]
	if t then
		local r = rankOf(life)
		t.best = math.max(t.best, r)
		if life.age == 30 then
			t.at30 = r
			t.stats30 = table.clone(life.stats)
		end
	end
	return ageUp(s, life)
end
local awakened, total, ages = 0, 0, 0
local bestCount = { 0, 0, 0, 0, 0, 0 }
local rank30, rank30n = 0, 0
local statSum, statN = {}, 0
for n = 1, LIVES do
	local data = V.newProfile()
	local life = V.startLife(ctx, data, SEED + n * 7919)
	track[life] = { best = 0 }
	local ok, err = pcall(V.playLife, ctx, life, SEED * 3 + n, { maxAge = 90 })
	if not ok then
		print("life " .. n .. " errored: " .. tostring(err))
	end
	local t = track[life]
	t.best = math.max(t.best, rankOf(life))
	total += 1
	ages += life.age
	if t.best > 0 or life.flags.aw_done then
		awakened += 1
		if t.best > 0 then
			bestCount[t.best] += 1
		end
		if t.at30 and t.at30 > 0 then
			rank30 += t.at30
			rank30n += 1
		end
	end
	if t.stats30 then
		statN += 1
		for _, key in sim.coreStats do
			statSum[key] = (statSum[key] or 0) + (t.stats30[key] or 0)
		end
	end
	track[life] = nil
end

print(string.format("== %d lives (seed %d)", total, SEED))
print(string.format("awakened: %d of %d (%.0f%%)", awakened, total, 100 * awakened / math.max(1, total)))
local parts = {}
for i, r in RANKS do
	table.insert(parts, string.format("%s %d", r, bestCount[i]))
end
print("best rank reached: " .. table.concat(parts, ", "))
local atLeast = {}
for i, r in RANKS do
	local c = 0
	for j = i, 6 do
		c += bestCount[j]
	end
	table.insert(atLeast, string.format("%s+ %.0f%%", r, 100 * c / math.max(1, total)))
end
print("reached at least: " .. table.concat(atLeast, ", "))
print(string.format("average rank at 30 (awakened, alive): %.2f over %d lives", rank30 / math.max(1, rank30n), rank30n))
local sp = {}
for _, key in sim.coreStats do
	table.insert(sp, string.format("%s %.0f", string.sub(key, 1, 3), (statSum[key] or 0) / math.max(1, statN)))
end
print(string.format("stats at 30 (%d lives): %s", statN, table.concat(sp, ", ")))
print(string.format("lifespan: mean %.1f", ages / math.max(1, total)))
