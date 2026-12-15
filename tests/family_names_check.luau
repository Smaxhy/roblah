--[[
	NAMES THAT FIT THE COUNTRY (BitLeveling: Games/BitLeveling/Countries.luau, Houses.luau).
		lune run tests/family_names_check
	  1. a life born in each country: its own first name, its mother's (a woman's name there),
	     its father's (a man's) and its brothers' and sisters' are that country's names, and the
	     whole family shares the life's family name (from that country's list, here without a spin)
	  2. the four made people a life grows up with (Variety) have that country's names
	  3. someone met where the life lives now has that place's names: a life born in Korea that
	     moves to Paris meets French names; its family keeps Korean ones; a named person (a
	     foreign Hunter, a canon character in the news) keeps the name they have
	  4. the family name spin (server/Surnames.luau) for a birth in each country lands only on
	     that country's names, in every tier, and the life is born with the name it landed on
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")
local V = require("./variety_lib")

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

local ctx = V.boot()
local pack: any = ctx.pack
local sim: any = ctx.sim
local byCountry = pack.names and pack.names.byCountry
check(type(byCountry) == "table", "the pack has names by country (pack.names.byCountry)")
if type(byCountry) ~= "table" then
	process.exit(1)
end

local function setOf(list: { string }?): { [string]: boolean }
	local s = {}
	for _, n in list or {} do
		s[n] = true
	end
	return s
end
local function citiesOf(country: string): { string }
	local out = {}
	for _, id in pack.districts.order do
		if pack.districts[id].country == country then
			table.insert(out, id)
		end
	end
	return out
end
local countries = {}
for c in byCountry do
	table.insert(countries, c)
end
table.sort(countries)

-- a life born in `district`, the way the server starts one (the family name: the country's
-- own NPC names here; the spin is part 4)
local function born(district: string, seed: number): any
	local data = V.newProfile(nil)
	local opts: any = {
		seed = seed,
		rollOrigin = pack.creatorPicks == false,
		district = district,
		difficulty = "normal",
		avoidStories = data.recentStories,
		stale = data.recentEvents,
	}
	if pack.variety and pack.variety.lifeOpts then
		pack.variety.lifeOpts(data, opts)
	end
	opts.district = district
	return (sim:newLife(opts))
end

-- ── 1 and 2: the family and the made people ──
print("\n1-2. born in each country: the family and the people it grows up with")
local familyBad, peopleBad, lives, parents, sibs, people = {}, {}, 0, 0, 0, 0
for ci, c in countries do
	local names = byCountry[c]
	local first, m, f, last = setOf(names.first), setOf(names.m), setOf(names.f), setOf(names.last)
	local cities = citiesOf(c)
	check(#cities >= 2, string.format("%s has %d cities to be born in", c, #cities))
	for k = 1, 6 do
		local district = cities[((k - 1) % #cities) + 1]
		local life = born(district, 9000 + ci * 131 + k * 17)
		lives += 1
		if life.bornCountry ~= c or life.district ~= district then
			table.insert(familyBad, string.format("a life asked for %s was born in %s (%s)", district, tostring(life.district), tostring(life.bornCountry)))
		end
		if not first[life.first] then
			table.insert(familyBad, string.format("%s: the life's own first name %s", c, tostring(life.first)))
		end
		if not last[life.last] then
			table.insert(familyBad, string.format("%s: the family name %s", c, tostring(life.last)))
		end
		for _, rel in life.relations do
			if rel.kind == "mother" or rel.kind == "father" or rel.kind == "sibling" then
				local want = if rel.kind == "mother" then f elseif rel.kind == "father" then m else first
				if rel.kind == "sibling" then
					sibs += 1
				else
					parents += 1
				end
				if not want[rel.first] then
					table.insert(familyBad, string.format("%s: a %s named %s", c, rel.kind, tostring(rel.first)))
				end
				if rel.last ~= life.last then
					table.insert(familyBad, string.format("%s: a %s with another family name (%s, not %s)", c, rel.kind, tostring(rel.last), tostring(life.last)))
				end
			end
		end
		local v = life.vary
		for role, p in (v and v.people) or {} do
			people += 1
			if not first[p.first] or not last[p.last] then
				table.insert(peopleBad, string.format("%s: %s is %s %s", c, role, tostring(p.first), tostring(p.last)))
			end
		end
	end
end
check(#familyBad == 0, string.format("%d lives in %d countries: every life, its %d parents and %d siblings have the birth country's names, and share the family name", lives, #countries, parents, sibs) .. (if #familyBad > 0 then ": " .. table.concat(familyBad, "; ", 1, math.min(6, #familyBad)) else ""))
check(parents >= lives, string.format("the lives have parents to check (%d)", parents))
check(people > 0 and #peopleBad == 0, string.format("the %d people the lives grow up with have the birth country's names", people) .. (if #peopleBad > 0 then ": " .. table.concat(peopleBad, "; ", 1, math.min(6, #peopleBad)) else ""))

-- ── 3: met where you live now ──
print("\n3. the people met where a life lives now")
do
	local localKind = nil
	for id, k in pack.relationKinds do
		if type(k) == "table" and not k.family and (id == "friend" or id == "classmate" or id == "acquaintance") then
			localKind = id
		end
	end
	if not localKind then
		for id, k in pack.relationKinds do
			if type(k) == "table" and not k.family and not k.heir and localKind == nil then
				localKind = id
			end
		end
	end
	check(localKind ~= nil, "the pack has a kind of person who isn't family (" .. tostring(localKind) .. ")")
	local fr = byCountry.france
	local ko = byCountry.korea
	if localKind and fr and ko then
		local life = born(citiesOf("korea")[1], 4242)
		life.district = "paris"
		local frFirst, frLast, koFirst = setOf(fr.first), setOf(fr.last), setOf(ko.first)
		local okLocal, n = 0, 12
		for _ = 1, n do
			local rel = sim:addRelation(life, { kind = localKind })
			if rel and frFirst[rel.first] and frLast[rel.last] then
				okLocal += 1
			end
		end
		check(okLocal == n, string.format("a life born in Korea, living in Paris, meets French names (%d of %d)", okLocal, n))
		local sibling = sim:addRelation(life, { kind = "sibling" })
		check(sibling ~= nil and koFirst[sibling.first] == true and sibling.last == life.last, "a brother or sister born later still has a Korean name and the family's (" .. tostring(sibling and sibling.first) .. " " .. tostring(sibling and sibling.last) .. ")")
		local named = sim:addRelation(life, { kind = localKind, name = "Ines Duarte" })
		check(named ~= nil and named.first == "Ines" and named.last == "Duarte", "a named person (a foreign Hunter) keeps the name they have")
	end
end

-- ── 4: the family name spin, by country ──
print("\n4. the family name spin lands on the birth country's names")
do
	local seed = 777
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
	check(type(def.byCountry) == "table", "the family names are listed by country (pack.surnames.byCountry)")
	local wrong, tiersSeen, landed = {}, 0, 0
	for _, c in countries do
		local lists = def.byCountry[c]
		local inCountry = {}
		for _, names in lists or {} do
			for _, n in names do
				inCountry[n] = true
			end
		end
		local data: any = { rolls = 60 }
		local session = { openingFinished = true, profile = { Data = data } }
		local tiers = {}
		for _ = 1, 60 do
			local r = H.familySpin(nil, session, { country = c })
			if not (r.ok and r.rolled) then
				table.insert(wrong, c .. ": a spin failed (" .. tostring(r.error) .. ")")
				break
			end
			if not inCountry[r.rolled.name] then
				table.insert(wrong, string.format("%s: %s isn't one of its names", c, r.rolled.name))
			end
			for _, it in r.reel or {} do
				if not inCountry[it.name] then
					table.insert(wrong, string.format("%s: the reel shows %s", c, it.name))
				end
			end
			tiers[r.rolled.tier] = true
		end
		for _ in tiers do
			tiersSeen += 1
		end
		-- the life is born with the name the spin landed on
		local sp = data.birthSpin and data.birthSpin.spins and data.birthSpin.spins[c]
		local want = sp and sp.rolled and sp.rolled.name
		local name = Surnames.forBirth(data, c)
		if name == want or (sp and sp.pick == "old") then
			landed += 1
		else
			table.insert(wrong, string.format("%s: born %s after landing on %s", c, tostring(name), tostring(want)))
		end
		if not inCountry[name or ""] then
			table.insert(wrong, string.format("%s: born with %s", c, tostring(name)))
		end
	end
	check(#wrong == 0, string.format("60 spins in each of %d countries land on that country's names, reel and all", #countries) .. (if #wrong > 0 then ": " .. table.concat(wrong, "; ", 1, math.min(6, #wrong)) else ""))
	check(tiersSeen >= #countries * 3, string.format("the spins land in more than the common tier (%d tiers seen over %d countries)", tiersSeen, #countries))
	check(landed == #countries, string.format("a life is born with the family name its spin landed on (%d of %d countries)", landed, #countries))
end

print(if failures == 0 then "\nall ok" else string.format("\n%d failed", failures))
if failures > 0 then
	process.exit(1)
end
