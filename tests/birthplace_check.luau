--[[
	WHERE YOU'RE BORN (BitLeveling): the countries and cities of Countries.luau and Spec.luau's
	districts, the creator's WHERE step (client/UI/BirthSteps.luau) and startLife's `district`.
		lune run tests/birthplace_check
	  1. the places: 10+ countries, 30+ cities; every country has cities, a flag, a line and
	     names; every city its country, Gate odds, local guilds, a news tone and a short line;
	     Korea's cities are Seoul's districts and the rest of Korea; the Hunter world knows every
	     country (its Association and guilds)
	  2. what the creator is sent (cityInfo): the countries, with first names for RANDOM NAME,
	     and every city's card
	  3. picking: on the real server, a player picks a city in each country, spins, and is born
	     there (the life view says so: born.picked); its first name is that country's
	  4. the news: a life born outside Korea reads Korea's canon events as foreign news, and a
	     life in Korea reads them as its own; canon is news only (never a friend)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local vtask = Harness.task

local DEVICE = { name = "pc", width = 1440, height = 900, inset = 58, touch = false, keyboard = true, mouse = true }
local h = Harness.boot(DEVICE, { seed = 47 })

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function wait(seconds: number)
	local stop = h.now() + seconds
	vtask.wait(seconds)
	while h.now() < stop - 1e-6 do
		vtask.wait(stop - h.now())
	end
end
local function setOf(list: { string }?): { [string]: boolean }
	local s = {}
	for _, n in list or {} do
		s[n] = true
	end
	return s
end

local pack: any = h.pack
local TONES = { calm = true, loud = true, official = true, proud = true, worried = true }

-- ── 1. the places ──
print("\n1. the countries and cities")
local countries = pack.countries or {}
local cities: { [string]: { string } } = {}
do
	check(#countries >= 10, string.format("%d countries to be born in", #countries))
	local total, bad = 0, {}
	for _, id in pack.districts.order do
		local d = pack.districts[id]
		total += 1
		cities[d.country or "?"] = cities[d.country or "?"] or {}
		table.insert(cities[d.country or "?"], id)
		local missing = {}
		for _, k in { "country", "city", "short", "gateWord", "toneWord", "newsTone" } do
			if type(d[k]) ~= "string" or d[k] == "" then
				table.insert(missing, k)
			end
		end
		if type(d.guilds) ~= "table" or #d.guilds == 0 then
			table.insert(missing, "guilds")
		end
		if not TONES[d.newsTone or ""] then
			table.insert(missing, "a known news tone")
		end
		if type(d.gates) ~= "number" and type(d.danger) ~= "number" then
			table.insert(missing, "Gate odds")
		end
		if #missing > 0 then
			table.insert(bad, id .. " has no " .. table.concat(missing, ", "))
		end
	end
	check(total >= 30, string.format("%d cities to be born in", total))
	check(#bad == 0, "every city has its country, Gate odds, local guilds, a news tone and a short line" .. (if #bad > 0 then ": " .. table.concat(bad, "; ", 1, math.min(5, #bad)) else ""))
	local noCity, noLook = {}, {}
	for _, c in countries do
		if not cities[c.id] or #cities[c.id] == 0 then
			table.insert(noCity, c.id)
		end
		if type(c.flag) ~= "table" or #c.flag ~= 3 or type(c.line) ~= "string" or type(c.first) ~= "table" or #(c.first.m or {}) < 8 or #(c.first.f or {}) < 8 then
			table.insert(noLook, c.id)
		end
	end
	check(#noCity == 0, "every country has cities" .. (if #noCity > 0 then ": not " .. table.concat(noCity, ", ") else ""))
	check(#noLook == 0, "every country has a flag, a line and first names for men and women" .. (if #noLook > 0 then ": not " .. table.concat(noLook, ", ") else ""))
	local stray = {}
	for c in cities do
		local known = false
		for _, k in countries do
			if k.id == c then
				known = true
			end
		end
		if not known then
			table.insert(stray, c)
		end
	end
	check(#stray == 0, "every city's country is one of the countries" .. (if #stray > 0 then ": not " .. table.concat(stray, ", ") else ""))
	local korea = setOf(cities.korea)
	check(korea.seoul_gangnam and korea.seoul_mapo and korea.seoul_guro and korea.busan and korea.jeju, "Korea's cities are Seoul's districts and the rest of Korea")
	local manhwa = { "korea", "japan", "china", "usa", "india" }
	local have = true
	for _, c in manhwa do
		if not cities[c] then
			have = false
		end
	end
	check(have, "the manhwa's countries with Hunters are all there (Korea, Japan, China, the USA, India)")
	local hwc = pack.hunterWorld and pack.hunterWorld.countries or {}
	local noHw = {}
	for _, c in countries do
		local w = hwc[c.id]
		if type(w) ~= "table" or type(w.name) ~= "string" then
			table.insert(noHw, c.id)
		end
	end
	check(#noHw == 0, "the Hunter world knows every country (its name, Association and guilds)" .. (if #noHw > 0 then ": not " .. table.concat(noHw, ", ") else ""))
end

-- ── 2. what the creator gets ──
print("\n2. what the creator is sent")
local Engine = h.require(h.sharedRoot.Engine)
local sim = Engine.new(pack)
do
	local info = sim:cityInfo()
	check(type(info.countries) == "table" and #info.countries == #countries, "cityInfo sends the countries")
	local named = 0
	for _, c in info.countries or {} do
		if c.first and #(c.first.m or {}) > 0 and #(c.first.f or {}) > 0 and type(c.last) == "table" and #c.last > 0 then
			named += 1
		end
	end
	check(named == #countries, "each with first names (RANDOM NAME) and family names (the reel before a spin)")
	local cards = 0
	for _, d in info.districts do
		if d.country and d.city and d.short and d.gateWord and d.toneWord and type(d.guilds) == "table" and #d.guilds > 0 then
			cards += 1
		end
	end
	check(cards == #info.districts, string.format("every city's card is filled in (%d of %d)", cards, #info.districts))
end

-- ── 3. picking a country and a city ──
print("\n3. picking where you're born, on the server")
local finished = false
local function driver()
	local Server = h.require(h.serverRoot)
	Server.start()
	local raw = h.addPlayer("Traveller", 9201)
	wait(1)
	local function p(action: string, payload: any?): any
		wait(0.2)
		return raw(action, payload) or {}
	end
	-- (once the opening is over or skipped, as client/App says it)
	p("hello", { openingFinished = true })
	local wrong, firstBad, n = {}, {}, 0
	-- (three places for lives: the ones nobody is living in are cleared as MY LIVES clears them)
	local function makeRoom()
		local r = p("characterSlots")
		for id, lifeId in r.ids or {} do
			local i = tonumber(id) :: number
			if i ~= r.active then
				p("characterSlots", { slot = i, wipe = r.rows[i], lifeId = lifeId })
			end
		end
	end
	for ci, c in countries do
		makeRoom()
		-- (each country's last city, so the first one isn't the only one ever tried)
		local list = cities[c.id]
		local district = list[#list]
		local fs = p("familySpin", { country = c.id })
		local ts = p("talentSpin")
		local b = p("newLife", { district = district, spins = true, first = "", confirm = ci > 1 })
		n += 1
		local life = b.life
		if not (fs.ok and ts.ok and b.ok ~= false and life) then
			table.insert(wrong, string.format("%s: couldn't be born (%s / %s / %s)", district, tostring(fs.error), tostring(ts.error), tostring(b.error)))
			continue
		end
		if not (life.district.id == district and life.district.country == c.id and life.born and life.born.picked == true and life.born.country == c.id) then
			table.insert(wrong, string.format("%s: born in %s (%s), picked %s", district, tostring(life.district.id), tostring(life.district.country), tostring(life.born and life.born.picked)))
		end
		local names = pack.names.byCountry[c.id]
		if not setOf(names and names.first)[life.first] then
			table.insert(firstBad, string.format("%s: %s", c.id, tostring(life.first)))
		end
	end
	check(#wrong == 0, string.format("born where picked, in all %d countries (the view says born.picked)", n) .. (if #wrong > 0 then ": " .. table.concat(wrong, "; ", 1, math.min(4, #wrong)) else ""))
	check(#firstBad == 0, "with no name typed, the first name is the country's" .. (if #firstBad > 0 then ": " .. table.concat(firstBad, "; ") else ""))
	-- a city in another country than the spin's: refused until that country's spin
	makeRoom()
	local fs = p("familySpin", { country = "germany" })
	p("talentSpin")
	local b = p("newLife", { district = "toronto", spins = true, confirm = true })
	check(fs.ok and b.ok == false and b.need == "family", "a spin for Germany doesn't let a life be born in Toronto")
	finished = true
end
Harness.run(driver, h, nil, 3600)
for _, e in h.errors do
	if string.find(e, "failed for", 1, true) then
		check(false, "the server reported: " .. e)
	end
end
check(finished, "the server part ran to its end")

-- ── 4. the news ──
print("\n4. canon news at home and abroad")
do
	local HW = Engine.HunterWorld
	local canon = {}
	for _, c in pack.hunterWorld.canon do
		canon[c.id] = c
	end
	-- (the news keeps only its last few dozen items and the Gates fill it: every canon item is
	-- written down as it's added)
	local heard: { any } = {}
	local addNews = HW.addNews
	HW.addNews = function(life: any, tag: string, text: string, tone: string?, extra: any?)
		if extra and extra.canon then
			table.insert(heard, { canon = extra.canon, text = text })
		end
		return addNews(life, tag, text, tone, extra)
	end
	local wrong, homeSeen, abroadSeen, friends = {}, 0, 0, {}
	for ci, c in countries do
		local district = cities[c.id][1]
		local life = sim:newLife({ seed = 300 + ci * 7, district = district })
		local gw = HW.state(life)
		gw.canonDone = {}
		table.clear(heard)
		for y = 0, 20 do
			life.year = y
			HW.year(sim, life, { entries = {} })
		end
		for _, item in heard do
			local def = item.canon and canon[item.canon]
			if def and def.country and def.headline then
				if def.country == c.id then
					if item.text == def.headline then
						homeSeen += 1
					else
						table.insert(wrong, string.format("%s at home read %s as foreign news", c.id, def.id))
					end
				else
					if item.text == def.headline then
						table.insert(wrong, string.format("%s read %s's %s as its own news", c.id, def.country, def.id))
					else
						abroadSeen += 1
					end
				end
			end
		end
		-- (canon is news only: none of its people is a friend, a sibling or a parent)
		for _, rel in life.relations do
			if rel.canon or rel.rosterId then
				table.insert(friends, c.id .. ": " .. tostring(rel.first))
			end
		end
	end
	HW.addNews = addNews
	check(#wrong == 0, string.format("every country reads its own canon events as home news (%d) and the others' as foreign news (%d)", homeSeen, abroadSeen) .. (if #wrong > 0 then ": " .. table.concat(wrong, "; ", 1, math.min(5, #wrong)) else ""))
	check(abroadSeen > 0 and homeSeen > 0, "both kinds of news turn up")
	check(#friends == 0, "no canon character is born into a life's family or friends" .. (if #friends > 0 then ": " .. table.concat(friends, "; ") else ""))
end

print(if failures == 0 then "\nall ok" else string.format("\n%d failed", failures))
if failures > 0 then
	process.exit(1)
end
