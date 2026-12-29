--[[
	THE FAMILY NAME SPIN (BitLeveling): Games/BitLeveling/Spec.luau's `surnames`, run by the kit's
	server/Surnames.luau.
		lune run tests/surnames_check
	  1. the tiers, common first, with the odds the sheet shows; every tier has names; every
	     name is in one tier only; every house's own trait exists and says what it does
	     (what the houses are is tests/houses_check.luau's business)
	  2. none of the rarer names (the ones that carry a trait) is a canon character's family name
	  3. rolling: the first roll is kept, a later one waits for keep or pass; every tier turns up
	     over many rolls; an Old House or better comes within the pity count; no rolls, no roll
	  4. a new life carries the kept name and its tier's trait
	  5. this game's store sells no rolls, so the sheet is told so
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

-- (@lune has no Random: the server's dice, stood in for)
local seed = 12345
local function nextUnit(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
Loader.globals = {
	Random = { new = function()
		return {
			NextNumber = function()
				return nextUnit()
			end,
			NextInteger = function(_, a: number, b: number)
				return a + math.floor(nextUnit() * (b - a + 1))
			end,
		}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Surnames = Loader.require(server.Surnames)
local S: any = { Content = pack, handlers = {} }
Surnames.install(S)
local H = S.handlers

local def = pack.surnames
check(type(def) == "table" and #def.tiers >= 3, string.format("the game has family names in %d tiers", #def.tiers))
local data: any = { rolls = 0 }
local session = { openingFinished = true, profile = { Data = data } }
local state = H.surnames(nil, session).surnames

-- 1. the tiers
do
	local total, falling, bad = 0, true, {}
	for i, t in state.tiers do
		total += t.odds
		if i > 1 and t.odds > state.tiers[i - 1].odds then
			falling = false
		end
		if #(def.names[t.id] or {}) == 0 then
			table.insert(bad, t.id .. " has no names")
		end
		if not t.perk or t.perk == "" then
			table.insert(bad, t.id .. " doesn't say what it gives")
		end
	end
	check(math.abs(total - 100) < 0.6 and falling, string.format("the odds add up to 100%% (%.1f) and fall with rarity", total))
	local seen, twice = {}, {}
	for tier, names in def.names do
		for _, n in names do
			if seen[n] then
				table.insert(twice, n .. " (" .. seen[n] .. ", " .. tier .. ")")
			end
			seen[n] = tier
		end
	end
	check(#twice == 0, "every name is in one tier only" .. (if #twice > 0 then ": " .. table.concat(twice, ", ") else ""))
	for i, t in def.tiers do
		if i > 1 then
			for _, n in def.names[t.id] do
				local house = def.houses and def.houses[n]
				local trait = (house and pack.traits[house.trait]) or (t.trait and pack.traits[t.trait])
				if not trait then
					table.insert(bad, n .. ": no trait in the game's traits")
				elseif not (trait.name and trait.desc and #trait.desc > 10) then
					table.insert(bad, n .. ": its trait doesn't say what it does")
				end
			end
		end
	end
	check(#bad == 0, "every tier has names and says what it gives; every name above Common has a trait" .. (if #bad > 0 then ": " .. table.concat(bad, "; ") else ""))
end

-- 2. no canon family among the names that carry a trait
do
	local CANON = { "Sung", "Cha", "Go", "Baek", "Choi", "Woo", "Yoo", "Min", "Ma", "Lim", "Hwang", "Andre", "Goto", "Liu", "Lennart", "Reed", "Selner", "Mills" }
	local hits = {}
	for i, t in def.tiers do
		if i > 1 then
			for _, n in def.names[t.id] do
				if table.find(CANON, n) then
					table.insert(hits, n)
				end
			end
		end
	end
	check(#hits == 0, "no name that carries a trait is a canon character's family name" .. (if #hits > 0 then ": " .. table.concat(hits, ", ") else ""))
end

-- 3. rolling
do
	local none = H.surnameRoll(nil, session, nil)
	check(none.ok == false, "no rolls in hand, no roll")
	data.rolls = 1
	local first = H.surnameRoll(nil, session, nil)
	check(first.ok and first.kept == true and data.surname and data.surname.name == first.rolled.name and data.rolls == 0, "the first roll is kept, and costs a roll")
	data.rolls = 1
	local second = H.surnameRoll(nil, session, nil)
	check(second.ok and data.pendingSurname ~= nil and data.surname.name == first.rolled.name, "a later roll waits to be kept or passed on")
	data.rolls = 1
	check(H.surnameRoll(nil, session, nil).ok == false, "and nothing more is rolled until it is")
	local passed = H.surnameKeep(nil, session, { keep = false })
	check(passed.ok and data.pendingSurname == nil and data.surname.name == first.rolled.name, "passing keeps the old name")
	local third = H.surnameRoll(nil, session, nil)
	local kept = H.surnameKeep(nil, session, { keep = true })
	check(third.ok and kept.ok and data.surname.name == third.rolled.name, "keeping takes the new one")

	-- every tier turns up, at about its odds; the pity count holds
	local seenTier, longest, run = {}, 0, 0
	local N = 6000
	for _ = 1, N do
		data.rolls = 1
		local r = H.surnameRoll(nil, session, nil)
		H.surnameKeep(nil, session, { keep = false })
		seenTier[r.rolled.tier] = (seenTier[r.rolled.tier] or 0) + 1
		local idx = 0
		for i, t in def.tiers do
			if t.id == r.rolled.tier then
				idx = i
			end
		end
		if idx >= 3 then
			run = 0
		else
			run += 1
			longest = math.max(longest, run)
		end
	end
	local missing, off = {}, {}
	for _, t in state.tiers do
		local got = (seenTier[t.id] or 0) / N * 100
		if (seenTier[t.id] or 0) == 0 then
			table.insert(missing, t.id)
		end
		-- (the pity roll lifts the rarer tiers a little above their plain odds)
		if got < t.odds * 0.5 or got > t.odds * 2 + 1 then
			table.insert(off, string.format("%s %.1f%% (shown %.1f%%)", t.id, got, t.odds))
		end
	end
	check(#missing == 0, "every tier turns up over 6,000 rolls" .. (if #missing > 0 then " (never: " .. table.concat(missing, ", ") .. ")" else ""))
	check(#off == 0, "each at about the odds shown" .. (if #off > 0 then ": " .. table.concat(off, "; ") else ""))
	check(longest < (def.pityAt or 10), string.format("an Old House or better always comes within %d rolls (the longest wait was %d)", def.pityAt or 10, longest + 1))
end

-- 4. a new life carries the name and its tier's trait
do
	local Engine = Loader.require(root.Engine)
	local sim = Engine.new(pack)
	for i, t in def.tiers do
		data.surname = { name = def.names[t.id][1], tier = t.id }
		local last, traits = Surnames.forLife(data)
		local life = sim:newLife({ seed = 900 + i, last = last, bonusTraits = traits })
		local house = def.houses and def.houses[def.names[t.id][1]]
		local want = (house and house.trait) or t.trait
		local has = want == nil or table.find(life.traits, want) ~= nil
		if not (life.last == def.names[t.id][1] and has) then
			check(false, t.id .. ": a new life doesn't carry the name and its trait")
		end
	end
	check(true, "a new life carries the kept name and its tier's trait, for every tier")
end

-- 5. the store
check(state.rollsSold == false and state.premiumOdds == nil, "this game's store sells no rolls, and the sheet is told so")

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe Family Name spin works: honest odds, a name for every new life, a perk for every house.")
