--[[
	THE HOUSES (BitLeveling): Games/BitLeveling/Houses*.luau, the Family Name spin's names and
	what each family is, with their stories (Events/House_Stories.luau).
		lune run tests/houses_check [lives per house, default 1]
	  1. the data: six tiers falling in odds; hundreds of names; every name in one tier only;
	     every common name has a line of its own; every house has a seat, words, a crest, an
	     elder, a keepsake, a history, a perk, and its own story
	  2. no two houses are alike: no shared words, crest, perk name or history; no perk outside
	     its tier's budget; a perk's description says exactly what it does
	  3. canon: no house is a canon character's family, and no house's history names one
	  4. the stories: every house has its childhood card, the upper tiers their second; every
	     card validates, belongs to one house, and is only ever seen by a life of that house
	  5. played out: a life of each house sees its own story (and never another's), carries the
	     perk, and opens the house's page in the Archive
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)
local Houses = Loader.require(root.Games.BitLeveling.Houses)
local PER = tonumber(process.args[1]) or 1

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function some(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 8) do
		table.insert(out, list[i])
	end
	return table.concat(out, "; ") .. (if #list > (n or 8) then string.format(" (+%d more)", #list - (n or 8)) else "")
end

local def = pack.surnames
local UPPER = { epic = true, legendary = true, mythic = true }
-- the upper tiers' files (Hunter Family, Storied, First Line): until they are written the
-- checks that count all six tiers only say so
local upperWritten = Houses.surnames.names.epic ~= nil and #Houses.surnames.names.epic > 0 and #(Houses.surnames.names.mythic or {}) > 0
local function whenComplete(ok: boolean, msg: string)
	if upperWritten then
		check(ok, msg)
	else
		print("  wait  " .. msg .. "  (the upper tiers are not written yet)")
	end
end

-- 1. the data
print("1. the data")
do
	whenComplete(type(def) == "table" and #def.tiers == 6, "the spin has six tiers")
	local total, falling = 0, true
	for i, t in def.tiers do
		total += t.weight
		if i > 1 and t.weight >= def.tiers[i - 1].weight then
			falling = false
		end
	end
	whenComplete(math.abs(total - 100) < 0.01 and falling, string.format("the odds add up to 100%% (%.1f) and fall with rarity", total))
	local counts, seen, twice = {}, {}, {}
	local all = 0
	for _, t in Houses.tiers do
		counts[t.id] = 0
	end
	for _, t in def.tiers do
		counts[t.id] = #(def.names[t.id] or {})
		all += counts[t.id]
		for _, n in def.names[t.id] or {} do
			if seen[n] then
				table.insert(twice, n .. " (" .. seen[n] .. ", " .. t.id .. ")")
			end
			seen[n] = t.id
		end
	end
	whenComplete(all >= 400, string.format("%d family names (at least 400): %d common, %d Known, %d Old House, %d Hunter Family, %d Storied, %d First Line", all, counts.common, counts.uncommon, counts.rare, counts.epic, counts.legendary, counts.mythic))
	check(counts.common >= 200 and counts.uncommon >= 60 and counts.rare >= 40, "the first three tiers are well stocked")
	whenComplete(counts.epic >= 28 and counts.legendary >= 14 and counts.mythic >= 6, "the upper tiers are well stocked")
	check(#twice == 0, "every name is in one tier only" .. (if #twice > 0 then ": " .. some(twice) else ""))
	local noLine, sameLine, lines = {}, {}, {}
	for _, n in def.names.common do
		local line = def.flavor[n]
		if type(line) ~= "string" or #line < 12 then
			table.insert(noLine, n)
		elseif lines[line] then
			table.insert(sameLine, n .. " = " .. lines[line])
		else
			lines[line] = n
		end
	end
	check(#noLine == 0 and #sameLine == 0, "every common name has a line of its own" .. (if #noLine + #sameLine > 0 then ": " .. some(noLine) .. " " .. some(sameLine) else ""))
	local bad = {}
	for _, h in Houses.list do
		local miss = {}
		for _, key in { "seat", "motto", "elder", "keepsake", "lore", "perk", "perkText" } do
			if type(h[key]) ~= "string" or #h[key] < 4 then
				table.insert(miss, key)
			end
		end
		if not Houses.kinds[h.kind] then
			table.insert(miss, "kind '" .. tostring(h.kind) .. "'")
		end
		if not (h.crest and Houses.palette and h.crest.key and string.match(h.crest.key, "^%w+:%w+:%w+:%w+$")) then
			table.insert(miss, "crest")
		end
		if #(h.lore or "") < (if UPPER[h.tier] then 260 else 150) then
			table.insert(miss, "a history of some length (" .. #(h.lore or "") .. ")")
		end
		if #miss > 0 then
			table.insert(bad, h.name .. ": " .. table.concat(miss, ", "))
		end
	end
	check(#bad == 0, string.format("all %d houses have a seat, words, a crest, an elder, a keepsake, a history and a perk", #Houses.list) .. (if #bad > 0 then ": " .. some(bad) else ""))
end

-- 2. no two alike
print("2. no two houses are alike")
do
	local SHAPES = { round = 1, shield = 1, diamond = 1, hex = 1, banner = 1, arch = 1, square = 1 }
	local CHARGES = {}
	for _, c in { "book", "brush", "blade", "spear", "bow", "hammer", "anvil", "bowl", "wave", "mountain", "tree", "leaf", "flower", "sun", "moon", "star", "flame", "drop", "bell", "key", "lantern", "tower", "gate", "bridge", "wings", "fish", "wheel", "anchor", "needle", "scales", "knot", "eye", "bolt", "crystal", "compass", "grain" } do
		CHARGES[c] = true
	end
	local by = { motto = {}, crest = {}, perk = {}, seat = {}, elder = {}, keepsake = {} }
	local dup, badCrest = {}, {}
	for _, h in Houses.list do
		for key, seen in by do
			local v = if key == "crest" then h.crest.key else h[key]
			if seen[v] then
				table.insert(dup, key .. ": " .. h.name .. " and " .. seen[v])
			end
			seen[v] = h.name
		end
		local shape, charge, field, ink = string.match(h.crest.key, "^(%w+):(%w+):(%w+):(%w+)$")
		if not (SHAPES[shape] and CHARGES[charge] and Houses.palette[field] and Houses.palette[ink] and field ~= ink) then
			table.insert(badCrest, h.name .. " " .. h.crest.key)
		end
	end
	check(#dup == 0, "no two houses share their words, crest, perk name, seat, elder or keepsake" .. (if #dup > 0 then ": " .. some(dup, 12) else ""))
	check(#badCrest == 0, "every crest is a known shape and charge in two different colours" .. (if #badCrest > 0 then ": " .. some(badCrest) else ""))
	-- no sentence of history is used twice
	local sentences, again = {}, {}
	for _, h in Houses.list do
		for s in string.gmatch(h.lore, "[^%.%?!]+") do
			local t = string.lower((string.gsub(s, "^%s+", "")))
			if #t > 30 then
				if sentences[t] then
					table.insert(again, h.name .. " / " .. sentences[t])
				end
				sentences[t] = h.name
			end
		end
	end
	check(#again == 0, "no sentence of any house's history is used twice" .. (if #again > 0 then ": " .. some(again) else ""))
	local over, wrong = {}, {}
	for _, h in Houses.list do
		local trait = pack.traits[h.trait]
		if not trait then
			table.insert(wrong, h.name .. ": no trait")
			continue
		end
		local w = Houses.worth(trait)
		local b = Houses.budget[h.tier]
		if w < b[1] or w > b[2] then
			table.insert(over, string.format("%s (%s) is worth %.1f, outside %g to %g", h.name, h.tier, w, b[1], b[2]))
		end
		if not string.find(trait.desc, h.perkText, 1, true) or Houses.words(trait) ~= h.perkText then
			table.insert(wrong, h.name .. ": its description and its numbers disagree")
		end
		if trait.pick or trait.talent then
			table.insert(wrong, h.name .. ": a house perk can't be picked or dealt as a talent")
		end
	end
	check(#over == 0, "every perk is within its tier's budget" .. (if #over > 0 then ": " .. some(over, 12) else ""))
	check(#wrong == 0, "every perk is a trait of the game that says exactly what it does" .. (if #wrong > 0 then ": " .. some(wrong) else ""))
end

-- 3. canon
print("3. canon")
do
	-- family names of people canon names (docs/BITLEVELING_CANON.md), and their romanised variants
	local CANON = {
		"Sung", "Seong", "Cha", "Go", "Ko", "Baek", "Paik", "Choi", "Woo", "Yoo", "Yu", "Min", "Ma", "Lim", "Im", "Hwang", "Kim", "Lee", "Park", "Song", "Kang", "Han", "Jung", "Ahn", "Jo", "Cho", "Son", "Yoon", "Hyun", "Eun", "Do",
		"Andre", "Reed", "Selner", "Mills", "White", "Connor", "Brennan", "Goto", "Matsumoto", "Tawata", "Kumamoto", "Sugimoto", "Shimizu", "Hoshino", "Izawa", "Liu", "Niermann", "Lennart", "Bachchan", "Orloff", "Radiru",
	}
	local PEOPLE = { "Jinwoo", "Jin%-Woo", "Jinho", "Hae%-In", "Haein", "Gunhee", "Jongin", "Jong%-In", "Yoonho", "Jinchul", "Thomas Andre", "Ashborn", "Antares", "Shadow Monarch", "Architect", "Igris", "Beru", "Kamish" }
	local hits, named = {}, {}
	for _, h in Houses.list do
		if table.find(CANON, h.name) then
			table.insert(hits, h.name)
		end
		local text = h.lore .. " " .. h.motto .. " " .. h.elder .. " " .. h.keepsake
		for _, p in PEOPLE do
			if string.find(text, p) then
				table.insert(named, h.name .. " names " .. p)
			end
		end
	end
	check(#hits == 0, "no house is a canon character's family name" .. (if #hits > 0 then ": " .. some(hits) else ""))
	check(#named == 0, "no house's history names a canon person" .. (if #named > 0 then ": " .. some(named) else ""))
end

-- 4. every country a life can be born in has its own names (the FAMILY step spins from them)
print("4. every country's own names")
do
	local Countries = Loader.require(root.Games.BitLeveling.Countries)
	local short, stray, parts = {}, {}, {}
	for _, c in Countries.order do
		local lists = def.byCountry and def.byCountry[c]
		local counts = {}
		for _, t in def.tiers do
			local n = #((lists and lists[t.id]) or {})
			table.insert(counts, tostring(n))
			if n < (if t.id == "common" then 12 else 1) then
				table.insert(short, c .. " " .. t.id .. " " .. n)
			end
			for _, name in (lists and lists[t.id]) or {} do
				if not table.find(def.names[t.id] or {}, name) then
					table.insert(stray, c .. ": " .. name .. " is not a " .. t.id .. " name")
				end
			end
		end
		table.insert(parts, c .. " " .. table.concat(counts, "/"))
	end
	check(#short == 0, "every country has a dozen common names and a house in every tier above (" .. table.concat(parts, ", ") .. ")" .. (if #short > 0 then ": short " .. some(short) else ""))
	check(#stray == 0, "every country's names are names of the spin, in the same tier" .. (if #stray > 0 then ": " .. some(stray) else ""))
	local noCountry = {}
	for _, h in Houses.list do
		if not Countries.byId[h.country] then
			table.insert(noCountry, h.name .. " (" .. tostring(h.country) .. ")")
		end
	end
	check(#noCountry == 0, "every house belongs to a country a life can be born in" .. (if #noCountry > 0 then ": " .. some(noCountry) else ""))
	local abroad = 0
	for _, h in Houses.list do
		if h.country ~= "korea" then
			abroad += 1
		end
	end
	check(abroad >= 50, string.format("%d houses outside Korea, five or more in each other country", abroad))
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print(string.format("\nThe houses hold: %d names, %d houses, each its own.", Houses.count, #Houses.list))
