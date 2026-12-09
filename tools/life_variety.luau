--[[
	HOW ALIKE ARE TWO LIVES? Plays many BitLeveling lives headlessly with the real engine
	(tests/variety_lib.luau: the server's start and end of a life, a casual player at the keys)
	and measures:

	  1. TWO PLAYERS   fresh profiles, different seeds: the share of the first 20 and 40 years'
	                   cards that are the same (Dice: 2|A&B| / (|A|+|B|), every pair), and of the
	                   roster NPCs met, the sagas and stories started, the chapters, the headlines,
	                   and how often two lives end in the same fate
	  2. ONE PLAYER    lives in a row with one profile (the repeat player): the share of each
	                   life's first 30 cards unseen in the previous 3 lives; NPCs, sagas, stories,
	                   birth years, families and cities that come back
	  3. FIRST MINUTES fresh lives to age 8: the birth reveal, the first 5 cards, the cards to 7
	                   and the first choices: how often two play out the same
	  4. CARD WEIGHTS  the 50 cards most lives see, with the ages they come at

		lune run tools/life_variety
		lune run tools/life_variety -- --pairs 40 --players 4 --streak 10 --openings 50 --out DIR
		lune run tools/life_variety -- --fast          smaller numbers (a quick look)

	Writes numbers.json, readout.txt, top50.txt and examples.txt into --out (default
	tools/variety_out, not in git).
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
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
local fast = args.fast == true
local PAIRS = tonumber(args.pairs) or (if fast then 12 else 40)
local PLAYERS = tonumber(args.players) or (if fast then 2 else 4)
local STREAK = tonumber(args.streak) or 10
local OPENINGS = tonumber(args.openings) or 50
local OUT = if type(args.out) == "string" then args.out else "tools/variety_out"
local SEED = tonumber(args.seed) or 7100
fs.writeDir(OUT)

local ctx = V.boot()
local pack = ctx.pack
local t0 = os.clock()
local lines: { string } = {}
local function say(s: string)
	print(s)
	table.insert(lines, s)
end
local function pct(x: number): string
	return string.format("%.1f%%", x * 100)
end
local numbers: any = { pairs = {}, streak = {}, openings = {}, top = {} }
local SKIP_CHAPTER = { chapter = true }
local SKIP_CH_HW = { chapter = true, hw = true }

say(string.format("== LIFE VARIETY (%d cards in the pack)", #pack.events))

-- ══ 1. two players ═══════════════════════════════════════════════════════
say(string.format("\n== 1. TWO PLAYERS: %d fresh players, one life each, played to the end", PAIRS))
local recs = {}
for i = 1, PAIRS do
	local data = V.newProfile(nil)
	local seed = SEED + i * 7919
	local life = V.startLife(ctx, data, seed, {})
	local rec = V.playLife(ctx, life, seed * 3 + 1, {})
	V.recordDeath(ctx, data, life)
	table.insert(recs, rec)
end
local function setsOf(fn: (any) -> any): { any }
	local out = {}
	for _, r in recs do
		table.insert(out, fn(r))
	end
	return out
end
local function report(name: string, key: string, sets: { any })
	local d, j, worst = V.pairMean(sets)
	local sizes = 0
	for _, s in sets do
		sizes += V.size(s)
	end
	numbers.pairs[key] = { dice = d, jaccard = j, worst = worst, mean = sizes / math.max(1, #sets) }
	say(string.format("  %-44s %6s same (Jaccard %s, worst pair %s), %.1f a life", name, pct(d), pct(j), pct(worst), sizes / math.max(1, #sets)))
end
report("cards, first 20 years (all)", "c20_all", setsOf(function(r)
	return V.cardSet(r, 20, nil)
end))
report("cards, first 20 years (not chapters)", "c20", setsOf(function(r)
	return V.cardSet(r, 20, SKIP_CHAPTER)
end))
report("cards, first 20 years (not chapters, no Gate cards)", "c20_nohw", setsOf(function(r)
	return V.cardSet(r, 20, SKIP_CH_HW)
end))
report("cards, first 40 years (not chapters)", "c40", setsOf(function(r)
	return V.cardSet(r, 40, SKIP_CHAPTER)
end))
report("cards, whole life (not chapters)", "call", setsOf(function(r)
	return V.cardSet(r, nil, SKIP_CHAPTER)
end))
report("roster NPCs met", "npcs", setsOf(function(r)
	return V.listSet(r.met)
end))
report("sagas started", "sagas", setsOf(function(r)
	return V.listSet(r.sagas)
end))
report("personal stories started", "stories", setsOf(function(r)
	return V.listSet(r.stories)
end))
report("chapter cards", "chapters", setsOf(function(r)
	return V.listSet(r.chapters)
end))
report("headlines, first 40 years (exact words)", "news", setsOf(function(r)
	local s = {}
	for _, h in r.headlines do
		if h.age < 40 then
			s[h.text] = true
		end
	end
	return s
end))
report("headlines, first 40 years (not canon)", "news_orig", setsOf(function(r)
	local s = {}
	for _, h in r.headlines do
		if h.age < 40 and h.tag ~= "canon" then
			s[h.text] = true
		end
	end
	return s
end))
do
	local fates, same, n = {}, 0, 0
	for i = 1, #recs do
		fates[recs[i].fate or "alive"] = (fates[recs[i].fate or "alive"] or 0) + 1
		for j = i + 1, #recs do
			n += 1
			if recs[i].fate == recs[j].fate then
				same += 1
			end
		end
	end
	local list = {}
	for id, c in fates do
		table.insert(list, { id = id, n = c })
	end
	table.sort(list, function(a, b)
		return a.n > b.n
	end)
	local top = {}
	for i = 1, math.min(5, #list) do
		table.insert(top, string.format("%s %d", list[i].id, list[i].n))
	end
	numbers.pairs.fate = { samePairs = same / math.max(1, n), distinct = #list }
	say(string.format("  %-44s %6s of pairs end the same; %d different fates: %s", "fates", pct(same / math.max(1, n)), #list, table.concat(top, ", ")))
	local ages = 0
	for _, r in recs do
		ages += r.age
	end
	say(string.format("  (lives lasted %.1f years on average)", ages / #recs))
end

-- ══ 2. one player, lives in a row ═════════════════════════════════════════
say(string.format("\n== 2. ONE PLAYER: %d players, %d lives in a row each (one profile, one surname)", PLAYERS, STREAK))
local surnames = (pack.surnames and pack.surnames.common) or pack.names.last
local fresh30, freshMin, freshN = 0, 1, 0
local npcRep, npcN, sagaRep, sagaN, storyRep, storyN = 0, 0, 0, 0, 0, 0
local yearRep, originRep, cityRep, bornRep, beginRep, twistRep, repN = 0, 0, 0, 0, 0, 0, 0
local perLife: { { number } } = {}
local streakExamples = {}
local repeatedFirst: { [string]: number } = {}
local lowLives: { string } = {}
for p = 1, PLAYERS do
	local sn = if type(surnames) == "table" and #surnames > 0 then (if type(surnames[1]) == "table" then surnames[p].name else surnames[p]) else "Han"
	local data = V.newProfile(tostring(sn))
	local hist = {}
	for l = 1, STREAK do
		local seed = SEED * 3 + p * 104729 + l * 7919
		local life = V.startLife(ctx, data, seed, {})
		local reveal = V.reveal(ctx, life)
		local rec = V.playLife(ctx, life, seed * 5 + 7, {})
		V.recordDeath(ctx, data, life)
		rec.reveal = reveal
		if p == 1 then
			table.insert(streakExamples, rec)
		end
		if l >= 2 then
			local prev: any = { cards = {}, npcs = {}, sagas = {}, stories = {}, years = {}, origins = {}, cities = {}, born = {}, begins = {}, twists = {} }
			for k = math.max(1, l - 3), l - 1 do
				local h = hist[k]
				for _, c in h.cards do
					prev.cards[c.id] = true
				end
				for _, x in h.met do
					prev.npcs[x] = true
				end
				for _, x in h.sagas do
					prev.sagas[x] = true
				end
				for _, x in h.stories do
					prev.stories[x] = true
				end
				prev.years[h.year] = true
				prev.origins[h.origin] = true
				prev.cities[h.district] = true
				prev.born[h.reveal.district] = true
				if h.beginning then
					prev.begins[h.beginning] = true
				end
				for _, t in h.twists or {} do
					prev.twists[t] = true
				end
			end
			local first = V.firstCards(rec, 30, nil)
			local unseen = 0
			for _, id in first do
				if not prev.cards[id] then
					unseen += 1
				else
					repeatedFirst[id] = (repeatedFirst[id] or 0) + 1
				end
			end
			local share = unseen / math.max(1, #first)
			if share < 0.75 then
				local again = {}
				for _, id in first do
					if prev.cards[id] then
						table.insert(again, id)
					end
				end
				table.insert(lowLives, string.format("player %d life %d (%s new): %s", p, l, pct(share), table.concat(again, " ")))
			end
			perLife[l] = perLife[l] or {}
			table.insert(perLife[l], share)
			fresh30 += share
			freshN += 1
			freshMin = math.min(freshMin, share)
			for _, x in rec.met do
				npcN += 1
				if prev.npcs[x] then
					npcRep += 1
				end
			end
			for _, x in rec.sagas do
				sagaN += 1
				if prev.sagas[x] then
					sagaRep += 1
				end
			end
			for _, x in rec.stories do
				storyN += 1
				if prev.stories[x] then
					storyRep += 1
				end
			end
			repN += 1
			yearRep += if prev.years[rec.year] then 1 else 0
			originRep += if prev.origins[rec.origin] then 1 else 0
			cityRep += if prev.cities[rec.district] then 1 else 0
			bornRep += if prev.born[rec.reveal.district] then 1 else 0
			beginRep += if rec.beginning and prev.begins[rec.beginning] then 1 else 0
			local tw = 0
			for _, t in rec.twists or {} do
				if prev.twists[t] then
					tw += 1
				end
			end
			twistRep += tw / math.max(1, #(rec.twists or {}))
		end
		table.insert(hist, rec)
	end
end
numbers.streak = {
	first30Unseen = fresh30 / math.max(1, freshN),
	first30UnseenMin = freshMin,
	npcRepeat = npcRep / math.max(1, npcN),
	sagaRepeat = sagaRep / math.max(1, sagaN),
	storyRepeat = storyRep / math.max(1, storyN),
	birthYearRepeat = yearRep / math.max(1, repN),
	originRepeat = originRep / math.max(1, repN),
	cityRepeat = cityRep / math.max(1, repN),
	bornCityRepeat = bornRep / math.max(1, repN),
	beginningRepeat = beginRep / math.max(1, repN),
	twistRepeat = twistRep / math.max(1, repN),
}
say(string.format("  first 30 cards unseen in the previous 3 lives: %s on average, %s at worst", pct(numbers.streak.first30Unseen), pct(freshMin)))
do
	local parts = {}
	for l = 2, STREAK do
		local s = 0
		for _, x in perLife[l] or {} do
			s += x
		end
		table.insert(parts, string.format("L%d %s", l, pct(s / math.max(1, #(perLife[l] or {})))))
	end
	say("    by life: " .. table.concat(parts, "  "))
end
do
	local list = {}
	for id, n in repeatedFirst do
		table.insert(list, { id = id, n = n })
	end
	table.sort(list, function(a, b)
		return if a.n ~= b.n then a.n > b.n else a.id < b.id
	end)
	local parts = {}
	for i = 1, math.min(12, #list) do
		table.insert(parts, string.format("%s %d", list[i].id, list[i].n))
	end
	numbers.streak.repeatedFirst30 = list
	numbers.streak.lowLives = lowLives
	say("  the cards that came back most in a first 30 (times, of " .. tostring(PLAYERS * (STREAK - 1)) .. " lives): " .. (if #parts > 0 then table.concat(parts, ", ") else "none"))
	for _, line in lowLives do
		say("    under 75% new: " .. line)
	end
end
say(string.format("  roster NPCs met again (met in the previous 3 lives): %s of meetings", pct(numbers.streak.npcRepeat)))
say(string.format("  sagas started again: %s;  personal stories started again: %s", pct(numbers.streak.sagaRepeat), pct(numbers.streak.storyRepeat)))
say(string.format("  same birth year as one of the previous 3: %s;  same family: %s;  same birth city: %s;  same city at the end: %s", pct(numbers.streak.birthYearRepeat), pct(numbers.streak.originRepeat), pct(numbers.streak.bornCityRepeat), pct(numbers.streak.cityRepeat)))
say(string.format("  same beginning: %s;  twists repeated: %s", pct(numbers.streak.beginningRepeat), pct(numbers.streak.twistRepeat)))

-- ══ 3. the first five minutes ═════════════════════════════════════════════
say(string.format("\n== 3. THE FIRST FIVE MINUTES: %d fresh lives to age 8", OPENINGS))
local opens = {}
for i = 1, OPENINGS do
	local data = V.newProfile(nil)
	local seed = SEED * 7 + i * 15485863
	local life = V.startLife(ctx, data, seed, {})
	local reveal = V.reveal(ctx, life)
	local rec = V.playLife(ctx, life, seed + 11, { maxAge = 8 })
	rec.reveal = reveal
	table.insert(opens, rec)
end
local function dupes(keyOf: (any) -> string): (number, number, string, number)
	local seen, dup = {}, 0
	local most, mostN = "", 0
	for _, r in opens do
		local k = keyOf(r)
		seen[k] = (seen[k] or 0) + 1
		if seen[k] == 2 then
			dup += 1
		end
		if seen[k] > mostN then
			most, mostN = k, seen[k]
		end
	end
	local distinct = V.size(seen)
	return distinct, dup, most, mostN
end
local function line(name: string, key: string, keyOf: (any) -> string)
	local distinct, dup, most, mostN = dupes(keyOf)
	numbers.openings[key] = { distinct = distinct, of = #opens, groupsWithTwins = dup, commonest = mostN }
	say(string.format("  %-34s %3d different of %d; the commonest %d times: %s", name, distinct, #opens, mostN, string.sub(most, 1, 110)))
end
line("birth reveal (era, family, city, side)", "reveal4", function(r)
	return table.concat({ tostring(r.reveal.era), tostring(r.reveal.origin), tostring(r.reveal.district), tostring(r.reveal.side) }, " / ")
end)
line("family and side", "family", function(r)
	return tostring(r.reveal.origin) .. " / " .. tostring(r.reveal.side)
end)
line("first card", "first1", function(r)
	return table.concat(V.firstCards(r, 1, nil), " ")
end)
line("first 3 cards", "first3", function(r)
	return table.concat(V.firstCards(r, 3, nil), " ")
end)
line("first 5 cards", "first5", function(r)
	return table.concat(V.firstCards(r, 5, nil), " ")
end)
line("first 5 cards, ages and all", "first5age", function(r)
	local out = {}
	for i = 1, math.min(5, #r.cards) do
		table.insert(out, r.cards[i].age .. ":" .. r.cards[i].id)
	end
	return table.concat(out, " ")
end)
line("every card to age 7 (in order)", "to7", function(r)
	local out = {}
	for _, c in r.cards do
		if c.age <= 7 then
			table.insert(out, c.id)
		end
	end
	return table.concat(out, " ")
end)
line("first 3 choices (card + answer)", "choices3", function(r)
	local out = {}
	for i = 1, math.min(3, #r.choices) do
		table.insert(out, r.choices[i].id .. "=" .. r.choices[i].label)
	end
	return table.concat(out, " | ")
end)
do
	-- each age's commonest card, and the share of lives it opens
	local parts = {}
	for age = 0, 7 do
		local count, n = {}, 0
		for _, r in opens do
			local seenAt = {}
			for _, c in r.cards do
				if c.age == age and not seenAt[c.id] then
					seenAt[c.id] = true
					count[c.id] = (count[c.id] or 0) + 1
				end
			end
			n += 1
		end
		local best, bestN = "-", 0
		for id, c in count do
			if c > bestN then
				best, bestN = id, c
			end
		end
		table.insert(parts, string.format("age %d: %s %s", age, best, pct(bestN / math.max(1, n))))
	end
	say("  the commonest card at each age:")
	for _, p in parts do
		say("    " .. p)
	end
	local first5 = {}
	for _, r in opens do
		local k = table.concat(V.firstCards(r, 5, nil), " ")
		first5[k] = (first5[k] or 0) + 1
	end
	local twins = 0
	for _, c in first5 do
		if c > 1 then
			twins += c
		end
	end
	numbers.openings.livesSharingFirst5 = twins
	say(string.format("  lives whose first 5 cards another life also opened with: %d of %d", twins, #opens))
end

-- ══ 4. card weights ═══════════════════════════════════════════════════════
say(string.format("\n== 4. CARD WEIGHTS: the 50 cards most of the %d lives (section 1) see", #recs))
local lifeCount, ages = {}, {}
for _, r in recs do
	local seen = {}
	for _, c in r.cards do
		if not seen[c.id] then
			seen[c.id] = true
			lifeCount[c.id] = (lifeCount[c.id] or 0) + 1
			ages[c.id] = ages[c.id] or {}
			table.insert(ages[c.id], c.age)
		end
	end
end
local top = {}
for id, n in lifeCount do
	table.insert(top, { id = id, n = n })
end
table.sort(top, function(a, b)
	return a.n > b.n or (a.n == b.n and a.id < b.id)
end)
local topLines = {}
for i = 1, math.min(50, #top) do
	local t = top[i]
	local list = ages[t.id]
	table.sort(list)
	local e = ctx.sim.eventsById[t.id]
	local tags = {}
	if e and e.always then
		table.insert(tags, "always")
	end
	if e and e.once then
		table.insert(tags, "once")
	end
	if e and (e.weight or 10) == 0 then
		table.insert(tags, "w0")
	end
	local s = string.format("%2d. %-28s %3d%% of lives  ages %d-%d (median %d)  %s  %s", i, t.id, math.floor(t.n / #recs * 100 + 0.5), list[1], list[#list], list[math.ceil(#list / 2)], ctx.kind[t.id] or "?", table.concat(tags, ","))
	table.insert(topLines, s)
	table.insert(numbers.top, { id = t.id, share = t.n / #recs, minAge = list[1], maxAge = list[#list], kind = ctx.kind[t.id] })
end
for i = 1, math.min(20, #topLines) do
	say("  " .. topLines[i])
end
local nearCertain = 0
for _, t in top do
	if t.n / #recs >= 0.8 then
		nearCertain += 1
	end
end
numbers.nearCertain = nearCertain
say(string.format("  cards in 80%%+ of lives: %d", nearCertain))

-- ══ examples: three lives side by side ════════════════════════════════════
local ex = {}
for i = 1, math.min(3, #streakExamples) do
	local r = streakExamples[i]
	table.insert(ex, string.format("LIFE %d of one player", i))
	local rv = r.reveal or {}
	table.insert(ex, string.format("  born: %s, Gate Year %s, %s, %s (%s); talent %s", tostring(rv.era), tostring(rv.year), tostring(rv.origin), tostring(rv.district), tostring(rv.side), tostring(rv.talent)))
	if rv.beginning then
		table.insert(ex, "  beginning: " .. tostring(rv.beginning))
	end
	for _, t in rv.twists or {} do
		table.insert(ex, "  world: " .. tostring(t))
	end
	local f = {}
	for k = 1, math.min(10, #r.cards) do
		local c = r.cards[k]
		local e = ctx.sim.eventsById[c.id]
		local title = e and e.title
		if type(title) == "table" then
			title = title[1]
		end
		table.insert(f, string.format("    %2d. age %2d  %-26s %s", k, c.age, c.id, tostring(title or "")))
	end
	table.insert(ex, "  first 10 cards:")
	for _, l in f do
		table.insert(ex, l)
	end
	table.insert(ex, "")
end

numbers.seconds = os.clock() - t0
say(string.format("\n(%.0f s)", numbers.seconds))
fs.writeFile(OUT .. "/numbers.json", serde.encode("json", numbers, true))
fs.writeFile(OUT .. "/readout.txt", table.concat(lines, "\n") .. "\n")
fs.writeFile(OUT .. "/top50.txt", table.concat(topLines, "\n") .. "\n")
fs.writeFile(OUT .. "/examples.txt", table.concat(ex, "\n") .. "\n")
print("wrote " .. OUT .. "/{numbers.json,readout.txt,top50.txt,examples.txt}")
