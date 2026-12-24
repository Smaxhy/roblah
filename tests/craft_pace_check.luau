--[[
	HOW LONG EACH RANK'S CRAFTS TAKE (Games/BitLeveling/Crafting, Hunter/Drops, Hunter/Forge), in Gates
	of your own rank, starting with an empty bag, everything spare refined up. A Gate gives about 13
	crystals: Forge.INCOME.per says 40 an hour in 3 Gates. One is the boss's, one the mid-boss's, two
	an elite's, and the kinds come in turn. A Gate is 20 minutes with the walk to it.
	Weapon boxes are rare by the owner's word, so the Forge is the way to a good weapon: a weapon of
	your rank should take an evening or two, never a week, and never be a gift.
	Run: lune run tests/craft_pace_check
]]
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.require(root.Engine)
local pack = Loader.pack(root)
local C = pack.crafting or Loader.require(root.Games.BitLeveling.Crafting)
local Drops = Loader.require(root.Hunter.Drops)
local Forge = Loader.require(root.Hunter.Forge)
local L = C.LETTERS
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end
math.randomseed(77)
local PER = math.floor(Forge.INCOME.per.crystals / Forge.INCOME.per.gates + 0.5)
local FROM = { "boss", "mid", "elite", "elite" }

-- the crystals a recipe takes with its parts made too: { { kind, grade, n } }, money, cores
local function bill(id: string): (any, number, any)
	local r = nil
	for _, q in C.RECIPES do
		if q.id == id then
			r = q
		end
	end
	assert(r, id)
	local out, money = {}, r.needs.money or 0
	local function add(needs: any, times: number)
		for _, c in needs.crystals or {} do
			table.insert(out, { c[1], c[2], c[3] * times })
		end
		for pid, n in needs.parts or {} do
			for _, q in C.RECIPES do
				if q.gives.part and q.gives.part[1] == pid then
					money += (q.needs.money or 0) * n
					add(q.needs, n / q.gives.part[2])
				end
			end
		end
	end
	add(r.needs, 1)
	-- (a named kind first, then the lowest grade asked)
	table.sort(out, function(a, b)
		if (a[1] == "any") ~= (b[1] == "any") then
			return b[1] == "any"
		end
		return a[2] < b[2]
	end)
	return out, money, r.needs.cores
end
local function enough(bag: any, needs: any, ratio: number): boolean
	local b = {}
	for k, row in bag do
		b[k] = table.clone(row)
	end
	for _, c in needs do
		local kinds = if c[1] == "any" then C.KINDS else { c[1] }
		local left = c[3]
		-- what is there, lowest good grade first; then the grades under it refined up, kind by kind
		for g = c[2], 6 do
			for _, k in kinds do
				local use = math.min(left, b[k][g])
				b[k][g] -= use
				left -= use
			end
		end
		if left > 0 then
			for _, k in kinds do
				for g = 1, c[2] - 1 do
					local up = b[k][g] // ratio
					b[k][g] -= up * ratio
					b[k][g + 1] += up
				end
				local use = math.min(left, b[k][c[2]])
				b[k][c[2]] -= use
				left -= use
			end
		end
		if left > 0 then
			return false
		end
	end
	return true
end
local function gates(rank: number, needs: any, ratio: number): number
	local total, T = 0, 60
	for _ = 1, T do
		local bag, step = {}, math.random(0, 5)
		for _, k in C.KINDS do
			bag[k] = { 0, 0, 0, 0, 0, 0 }
		end
		local n = 0
		repeat
			n += 1
			for i = 1, PER do
				step = step % 6 + 1
				bag[C.KINDS[step]][Drops.grade(rank, math.random(), FROM[i])] += 1
			end
		until enough(bag, needs, ratio) or n > 400
		total += n
	end
	return total / T
end

print("a weapon of your rank, made from nothing (Gates of that rank, 20 minutes each)")
local GOAL = { { 1, 3 }, { 1, 4 }, { 2, 6 }, { 3, 8 }, { 5, 11 }, { 7, 15 } }
for r = 1, 6 do
	local id = "w_" .. string.lower(L[r])
	local needs, money, cores = bill(id)
	local g4, g3 = gates(r, needs, C.REFINE.ratio), gates(r, needs, C.REFINE.ratioRefinery)
	local hour = Forge.incomePerHour(r)
	local coreGates = if cores then cores[2] else 0
	print(string.format("  %s  %5.1f Gates (%.1f h)   with a refinery %5.1f   won: %.1f h of pay   cores: %d boss%s", L[r], g4, g4 / 3, g3, money / hour, coreGates, if coreGates == 1 then "" else "es"))
	check(g4 >= GOAL[r][1] and g4 <= GOAL[r][2], string.format("%s: between %d and %d Gates", L[r], GOAL[r][1], GOAL[r][2]), g4)
	check(coreGates <= g4 + 1, L[r] .. ": the bosses on the way carry the cores")
end
print("the other dear ones")
for _, q in { { "a_night", 4 }, { "a_wyvern", 5 }, { "a_wyrm", 6 }, { "c_core", 4 }, { "c_score", 6 } } do
	local needs = bill(q[1])
	local g = gates(q[2], needs, C.REFINE.ratio)
	print(string.format("  %-10s %5.1f Gates of rank %s (%.1f h)", q[1], g, L[q[2]], g / 3))
	check(g <= 24, q[1] .. " can be made in a sensible time", g)
end
print("stars and enchants (they ask for plain crystals, which rarity didn't touch)")
for r = 1, 6 do
	local per = Forge.matsPerHour(r)
	print(string.format("  %s  %d crystals an hour", L[r], per))
end
if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\ncraft_pace_check: all held")
