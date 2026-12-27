--[[
	WHAT YOUR CHOICES DO (Games/BitLeveling/Fallout.luau, FalloutData.luau, Events/Fallout_*).
		lune run tests/fallout_check
	1. THE WORDS: every card is written, dealt, short, has answers of its own and says why it came
	2. BEFORE: a Gate card says how many live there, how long it holds and who of yours is near; a
	   civilian, a Gate far too strong and somebody who's said no often are each told something else
	3. AFTER: a no is decided afterwards. Somebody else goes (who, when, what it cost), or it breaks:
	   named people, the news, the board, the city's damage and its order all say the same
	4. THE LAST CALL: somebody you know is near. Go, ring them, or put the phone down
	5. FAIR: no licence, under sixteen, far too strong, never answered: nothing is held against anybody;
	   who went in lately is let off lightly
	6. LATER: the same deed comes back once or twice, two years apart, by name and with its reason;
	   what you answered decides which card comes next
	7. THE STREETS: calm, uneasy, chaos and back
	8. IT SAVES, and a broken save doesn't break a life
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local HW = require("./loader").require(ctx.root.Engine.HunterWorld)
local F = pack.fallout
local D = F.D

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		if detail then
			print("        " .. tostring(detail))
		end
	end
end
local function has(text: any, word: string): boolean
	return type(text) == "string" and string.find(text, word, 1, true) ~= nil
end

local LATER = {}
for _, m in D.LATER do
	LATER[m.id] = m
end

print("1. the words")
do
	local bad, n, special = {}, 0, 0
	local dealt = {}
	for _, list in { D.NOW, D.LATER } do
		for _, m in list do
			dealt[m.id] = true
		end
	end
	local labels: { [string]: string } = {}
	for _, e in pack.events do
		local own = string.sub(e.id, 1, 3) == "fo_"
		if own or string.sub(e.id, 1, 8) == "hw_call_" then
			n += if own or e.id == "hw_call_E" then 1 else 0
			special += if own and e.special then 1 else 0
			if own and not dealt[e.id] then
				table.insert(bad, e.id .. " is never dealt")
			end
			dealt[e.id] = nil
			if #e.text > 300 or #e.choices < 2 or #e.choices > 3 then
				table.insert(bad, e.id .. " " .. #e.text .. " letters, " .. #e.choices .. " answers")
			end
			if LATER[e.id] and not has(e.text, "{foWhy") then
				table.insert(bad, e.id .. " doesn't say why it came")
			end
			if own and D.AFTER[e.id] and #D.AFTER[e.id] ~= #e.choices then
				table.insert(bad, e.id .. " has " .. #D.AFTER[e.id] .. " effects for " .. #e.choices .. " answers")
			end
			for _, c in e.choices do
				if #c.label > 42 then
					table.insert(bad, e.id .. " '" .. c.label .. "' is " .. #c.label .. " letters")
				end
				if own then
					if type(c.result) ~= "table" or type(c.result.log) ~= "string" or #c.result.log > 230 or not c.result.page then
						table.insert(bad, e.id .. " '" .. c.label .. "' has no short end, or no line for the life's book")
					end
					if labels[c.label] then
						table.insert(bad, e.id .. " and " .. labels[c.label] .. " both say '" .. c.label .. "'")
					end
					labels[c.label] = e.id
				end
			end
		end
	end
	for id in dealt do
		table.insert(bad, id .. " isn't written")
	end
	for id in D.AFTER do
		if not sim.eventsById[id] then
			table.insert(bad, id .. " has effects and no card")
		end
	end
	check(#bad == 0 and n >= 40, n .. " cards, short, all dealt, each answer its own words, and each says why it came", table.concat(bad, "; "))
	-- (every card of a loss or a wonder glows; the small ones don't)
	check(special >= 12 and special <= n * 0.62, special .. " of them are a turn, a loss, a wonder or about family; the rest are plain cards")
	local n1 = F.gateName(F.short("a market street in Dadar"))
	local n2 = F.gateName(F.short("a covered passage in the old town"))
	check(n1 == "the Dadar Gate" and n2 == "the Gate at the covered passage in the old town" and F.short("MG Road") == "MG Road", "a Gate has the name people give it: " .. n1 .. "; " .. n2)
end

local serial = 9000
-- a grown Hunter with a licence, and nobody near any Gate unless the test says so
local function grown(seed: number, age: number?, difficulty: string?): any
	local life = sim:newLife({ seed = seed, birthEra = "under", difficulty = difficulty })
	HW.state(life)
	life.age = age or 30
	life.form = "hunter_c"
	life.flags.licensed = true
	life.money = 200
	-- (strong enough to win the fights they go into: the test is about what comes after)
	for _, k in pack.stats.order do
		life.stats[k] = 100
	end
	life.queue, life.pending, life.scheduled = {}, nil, {}
	pack.lifeStory.year(sim, life, nil)
	life.queue, life.pending, life.scheduled = {}, nil, {}
	life.fo = nil
	return life
end
-- a Gate card on the screen: what's needed of it is set, the rest is the engine's own Gate
local function gate(life: any, id: string, set: any?): any
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local st = { rng = serial * 131 + 7 }
	serial += 1
	local rank = table.find({ "E", "D", "C", "B", "A", "S" }, string.match(id, "^hw_%a+_(%u)")) or 3
	local inc = HW.spawn(st, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, rank = rank })
	inc.n, inc.readRank, inc.rank, inc.kind, inc.plus = serial, rank, rank, "gate", nil
	inc.placeName, inc.urban, inc.pop, inc.breakDays, inc.near = "a market street in Dadar", true, 1, 6, false
	inc.outcome, inc.casualties, inc.broke = "cleared", 0, false
	for k, v in set or {} do
		inc[k] = v
	end
	HW.state(life).recent = life.gw.recent or {}
	table.insert(life.gw.recent, { n = inc.n, year = life.year, rank = rank, outcome = inc.outcome, dead = 0, broke = inc.broke, district = inc.district, place = inc.place })
	life.queue, life.pending = {}, nil
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life)
	assert(life.pending == id, id .. " didn't open: " .. tostring(life.pending))
	return inc
end
local function view(life: any): any
	return sim:view(life).pending
end
-- answers what's open by the start of a label; a fight is won on the spot
local function press(life: any, label: string, lose: boolean?): any
	local v = view(life)
	for _, c in v.choices do
		if string.sub(c.label, 1, #label) == label then
			local r = sim:choose(life, c.index)
			if life.battle then
				require("./loader").finishBattle(sim, life)
			end
			return r
		end
	end
	error(v.id .. " has no '" .. label .. "'")
end
local function logs(r: any): string
	local out = {}
	for _, e in (r and r.entries) or {} do
		if e.text then
			table.insert(out, e.text)
		end
	end
	return table.concat(out, " | ")
end
local function near(life: any, how: string, minor: boolean?): any
	for _, rel in life.relations do
		if rel.alive and rel.kind ~= "rival" and rel.userId == nil then
			rel.bond = 70
			return { id = rel.id, name = rel.first, who = F.called(life, rel), how = how, minor = minor, w = "two streets away" }, rel
		end
	end
	error("nobody to be near")
end
-- the odds that somebody else goes, forced one way
local othersWas = F.others
local function odds(p: number?)
	F.others = if p then function() return p end else othersWas
end

print("2. before the choice")
do
	local life = grown(21)
	gate(life, "hw_raid_C", { pop = 1.4, breakDays = 5.6 })
	local v = view(life)
	local last = v.choices[#v.choices]
	check(has(v.text, "About 6,500 people live here. If nobody goes, it breaks in about six days."), "a roster card says how many live there and how long it holds", v.text)
	check(last.label == "Leave your name off the roster" and (has(last.hint, "omebody else")), "and the no has its own words: " .. tostring(last.hint))
	press(life, "Leave")
	local who = near(life, "school", true)
	life.queue, life.pending = {}, nil
	gate(life, "hw_city_D_h", { near = who, readRank = 2 })
	v = view(life)
	check(has(v.text, "'s school is two streets away."), "somebody of yours is named: " .. string.match(v.text, "[^%.]*school is[^%.]*%."), v.text)
	-- the same Gate and life give the same person, and nobody is near a field
	local a, b = F.near(sim, life, { n = 5, urban = true, pop = 1 }), F.near(sim, life, { n = 5, urban = true, pop = 1 })
	local out, seen, city = 0, 0, 0
	for i = 1, 400 do
		out += if F.near(sim, life, { n = i, urban = false, pop = 1 }) then 1 else 0
		local x = F.near(sim, life, { n = i, urban = true, pop = 1 })
		city += if x then 1 else 0
		seen += if x and x.who ~= "" then 1 else 0
	end
	check((a and a.id) == (b and b.id) and out == 0 and city > 30 and city < 170 and seen == city, string.format("somebody is near %d Gates in 400 in town, none out of town, and always the same one", city))
	-- what a no is likely to mean
	local told = {}
	for r = 1, 4 do
		table.insert(told, F.skip(sim, life, { readRank = r, n = r }))
	end
	F.state(life).streak = 3
	local short = F.skip(sim, life, { readRank = 3, n = 9 })
	check(has(short, "getting short"), "who has said no three times is told the list is getting short: " .. short)
	F.state(life).streak = 0
	check(F.skip(sim, life, { readRank = 6, n = 9 }) == D.FAR, "a Gate far over your rank isn't yours: " .. F.skip(sim, life, { readRank = 6, n = 9 }))
	local calm = true
	for _, line in told do
		calm = calm and not has(line, "your fault") and not has(line, "die")
	end
	check(calm, "and it's said calmly: " .. table.concat(told, " / "))
end

print("3. after a no")
do
	-- somebody else went
	odds(1)
	local seen, costs, threads = {}, { died = 0, hurt = 0 }, 0
	for i = 1, 60 do
		local life = grown(300 + i)
		local inc = gate(life, "hw_raid_C", { outcome = "break_spread", casualties = 40, broke = true })
		local r = press(life, "Leave")
		local text = logs(r)
		local th = F.state(life).list[1]
		seen[#seen + 1] = text
		if th then
			threads += 1
			if th.cost then
				costs[th.cost] += 1
			end
		end
		local row = life.gw.recent[#life.gw.recent]
		if row.outcome ~= "cleared" or row.broke or life.gw.history[#life.gw.history].outcome ~= "cleared" or life.gw.history[#life.gw.history].fo ~= true or F.state(life).lost ~= 0 then
			fails += 1
			print("  FAIL  a Gate somebody else cleared is on the board as " .. tostring(row.outcome))
		end
		assert(inc)
	end
	local told = 0
	for _, t in seen do
		told += if has(t, "day") or has(t, "Day") then 1 else 0
	end
	check(told >= 57, told .. " of 60 times you hear who went, and on which day: " .. string.match(seen[1], "[^|]*[Dd]ay[^|]*"), seen[2])
	check(costs.hurt >= 5 and costs.died <= 12, string.format("and what it cost them: %d times somebody was hurt, %d times somebody died", costs.hurt, costs.died))

	-- nobody went
	odds(0)
	local life = grown(41)
	life.gw.damage = {}
	local news0 = #life.gw.news
	gate(life, "hw_raid_B", { pop = 1.2 })
	local r = press(life, "Leave")
	local th = F.state(life).list[1]
	check(th and th.k == "let" and th.dead >= 1 and th.hurt >= 1, th and string.format("a B-rank Gate nobody went to: %d dead, %d hurt", th.dead, th.hurt), logs(r))
	local row, hist = life.gw.recent[#life.gw.recent], life.gw.history[#life.gw.history]
	check(row.broke and row.dead == th.dead and hist.outcome == row.outcome and life.gw.counts.breaks >= 1, "the board, the record and the count say so too")
	local line = life.gw.news[#life.gw.news]
	check(#life.gw.news > news0 and line.n == row.n, "and the news: " .. tostring(line and line.text))
	local _, s = F.order(life)
	check(F.order(life) >= 1 and s.why == "Dadar" and (life.gw.damage[life.district] or 0) > 0, "the city is " .. D.LEVEL[F.order(life)] .. ", because of " .. tostring(s and s.why))
	local v = view(life)
	check(v and string.sub(v.id, 1, 7) == "fo_now_" and has(v.text, th.who.f) or v and v.id == "fo_now_table", "the next card is the day after, with a name in it: " .. tostring(v and v.title) .. ". " .. tostring(v and v.text))
	-- a small one: nobody dies, and it isn't in the paper as a tragedy
	local dead, hurt, small = 0, 0, 0
	for i = 1, 60 do
		local l2 = grown(500 + i)
		gate(l2, "hw_raid_E", { pop = 0.8 })
		press(l2, "Leave")
		local t2 = F.state(l2).list[1]
		dead += t2.dead
		hurt += t2.hurt
		small += if t2.dead == 0 then 1 else 0
	end
	check(small >= 20 and dead <= 90, string.format("60 E-rank breaks: %d dead, %d hurt, and %d with nobody dead at all", dead, hurt, small))
	odds(nil)
end

print("4. the last call")
do
	odds(0)
	local life = grown(61)
	local who, rel = near(life, "work")
	gate(life, "hw_raid_C", { near = who })
	press(life, "Leave")
	local v = view(life)
	check(v.id == "hw_call_C" and has(v.text, "the Dadar Gate") and (has(v.text, rel.first) or has(string.lower(v.text), string.lower(who.who))), "one more call, about the one you know: " .. v.text)
	local fo = F.state(life)
	-- go now
	local go = serde.decode("json", serde.encode("json", life))
	press(go, "Go now")
	local t = F.state(go).list[#F.state(go).list]
	local won = go.gw.history[#go.gw.history].won
	check(go.gw.history[#go.gw.history].kind == "raid" and (won == false or t and t.k == "came" and t.near.fate == "safe" and F.state(go).alive > 0), "go, and it's a raid like any other; they're safe (" .. tostring(F.state(go).alive) .. " people alive because of it)")
	-- ring them
	local ring = serde.decode("json", serde.encode("json", life))
	press(ring, "Ring")
	t = F.state(ring).list[1]
	check(t.near.fate == "rang" and view(ring).id == "fo_now_rang" and F.state(ring).lost == t.dead, "ring, and they're on the last bus out; the street isn't: " .. view(ring).text)
	-- put it down: what happens to a grown-up, over many lives; never to a child
	local tally, kids = {}, {}
	for i = 1, 150 do
		local l2 = grown(700 + i)
		local w2, r2 = near(l2, "work")
		gate(l2, "hw_raid_C", { near = w2 })
		press(l2, "Leave")
		press(l2, "Put the phone")
		local x = F.state(l2).list[1].near.fate
		tally[x] = (tally[x] or 0) + 1
		if x == "dead" and (r2.alive or view(l2).id ~= "fo_now_gone") then
			fails += 1
			print("  FAIL  somebody close died, and the card was " .. tostring(view(l2).id))
		end
		local l3 = grown(900 + i)
		local w3, r3 = near(l3, "school", true)
		gate(l3, "hw_raid_B", { near = w3 })
		press(l3, "Leave")
		press(l3, "Put the phone")
		local y = F.state(l3).list[1].near.fate
		kids[y] = (kids[y] or 0) + 1
		if not r3.alive then
			fails += 1
			print("  FAIL  a child died")
		end
	end
	check((tally.dead or 0) >= 25 and (tally.dead or 0) <= 65 and (tally.hurt or 0) >= 35 and (tally.missed or 0) >= 15, string.format("put it down, in 150 lives: %d died, %d were hurt, %d had missed the bus", tally.dead or 0, tally.hurt or 0, tally.missed or 0))
	check(kids.dead == nil and kids.hurt == nil and (kids.shaken or 0) > 40, string.format("a child is never hurt: %d were frightened, %d weren't there", kids.shaken or 0, kids.missed or 0))
	assert(fo)
	odds(nil)
end

print("5. fair")
do
	odds(0)
	-- no licence, under sixteen, far too strong: a no costs nothing, and nobody rings twice
	local bad = {}
	for i, how in { "none", "kid", "far" } do
		for k = 1, 20 do
			local life = grown(1100 + i * 50 + k, if how == "kid" then 14 else 30)
			if how == "none" then
				life.flags.licensed = nil
				life.form = "human"
			end
			local who = near(life, "work")
			gate(life, if how == "far" then "hw_city_S_h" else "hw_city_C", { near = who, outcome = "break_spread", casualties = 60, broke = true })
			press(life, "Get clear")
			local fo = F.state(life)
			if fo.lost ~= 0 or fo.streak ~= 0 or #fo.list ~= 0 or life.pending ~= nil then
				table.insert(bad, how .. ": lost " .. fo.lost .. ", streak " .. fo.streak .. ", next " .. tostring(life.pending))
			end
		end
	end
	check(#bad == 0, "no licence, under sixteen, or far too strong: walking away is only walking away", bad[1])
	-- one never answered (offline, asleep): it isn't there at all
	local life = grown(1300)
	life.gd = life.gd
	F.year(sim, life, nil)
	check(F.state(life).lost == 0 and #F.state(life).list == 0, "what you never answered is nobody's fault")
	odds(nil)
	-- who went in within two years
	local p0 = F.others(sim, life, { readRank = 3 })
	F.state(life).went = { life.age - 1 }
	local p1 = F.others(sim, life, { readRank = 3 })
	F.state(life).went, F.state(life).streak = {}, 4
	local p2 = F.others(sim, life, { readRank = 3 })
	check(p1 > p0 + 0.08 and p2 < p0 - 0.1, string.format("somebody else goes: %d%% of the time; %d%% if you went lately; %d%% after four noes", p0 * 100, p1 * 100, p2 * 100))
	odds(0)
	local soft, hardly, close = 0, 0, 0
	for i = 1, 60 do
		for _, lately in { true, false } do
			local l = grown(1400 + i)
			local who = near(l, "work")
			if lately then
				F.state(l).went = { l.age - 1 }
			end
			gate(l, "hw_raid_B", { near = who })
			press(l, "Leave")
			press(l, "Put the phone")
			local th = F.state(l).list[1]
			if lately then
				soft += th.dead
				close += if th.near.fate == "dead" then 1 else 0
			else
				hardly += th.dead
			end
		end
	end
	check(soft < hardly * 0.72 and close == 0, string.format("60 breaks after you'd done your share: %d dead against %d, and nobody close", soft, hardly))
	-- kinder and harsher
	local byMode = {}
	for _, mode in { "easy", "normal", "crisis", "extreme" } do
		local n = 0
		for i = 1, 40 do
			local l = grown(1500 + i, 30, mode)
			l.difficulty = mode
			gate(l, "hw_raid_C", {})
			press(l, "Leave")
			n += F.state(l).list[1].dead
		end
		byMode[mode] = n
	end
	check(byMode.easy < byMode.normal and byMode.normal < byMode.crisis and byMode.crisis < byMode.extreme, string.format("the same 40 breaks: Easy %d dead, Normal %d, Crisis %d, Extreme %d", byMode.easy, byMode.normal, byMode.crisis, byMode.extreme))
	odds(nil)
end

-- years pass with nothing else in them, until a fo_ card is due
local function wait(life: any, years: number): string?
	for _ = 1, years do
		life.age += 1
		life.year += 1
		life.stats[pack.stats.vital or "vitality"] = 90
		life.scheduled = {}
		F.year(sim, life, nil)
		for _, x in life.scheduled do
			if string.sub(x.event, 1, 3) == "fo_" then
				local id = x.event
				life.scheduled = {}
				life.queue, life.pending = { id }, nil
				sim:advance(life)
				return id
			end
		end
	end
	return nil
end

print("6. years later")
do
	odds(0)
	local seen, bad, gaps, per = {}, {}, {}, {}
	local both, lost = { came = 0, let = 0 }, 0
	for i = 1, 80 do
		local life = grown(2000 + i, 22)
		local came = i % 2 == 0
		gate(life, if came then "hw_raid_D" else "hw_raid_C", { pop = 1.2, outcome = "cleared" })
		if came then
			press(life, "Sign the roster")
			if not F.state(life).list[1] then
				lost += 1
				continue -- (lost the fight: no deed to come back)
			end
		else
			press(life, "Leave")
			if life.pending then
				sim:choose(life, 1)
			end
		end
		local at, n = life.age, 0
		local last = nil
		while life.age < 62 do
			local id = wait(life, 40)
			if not id then
				break
			end
			n += 1
			seen[id] = (seen[id] or 0) + 1
			local v = view(life)
			if v.id ~= id or not has(v.text, "Because you ") or not (has(v.text, " ago") or has(v.text, "last year")) or string.find(v.text, "{", 1, true) then
				table.insert(bad, id .. ": " .. tostring(v and v.text))
			end
			if (came and string.sub(id, 1, 5) == "fo_l_") or (not came and string.sub(id, 1, 5) == "fo_c_") then
				table.insert(bad, id .. " isn't about what was done")
			end
			table.insert(gaps, life.age - (last or at))
			last = life.age
			sim:choose(life, 1 + i % #v.choices)
			life.queue, life.pending = {}, nil
		end
		per[n] = (per[n] or 0) + 1
		both[if came then "came" else "let"] += n
	end
	local kinds = 0
	for _ in seen do
		kinds += 1
	end
	local least = 99
	for _, g in gaps do
		least = math.min(least, g)
	end
	check(#bad == 0, "every card that came back is about that deed, says which Gate and when, and reads whole", bad[1])
	check(kinds >= 11 and both.came >= 25 and both.let >= 25, string.format("%d different cards came back, %d for who went and %d for who didn't (%d of 40 lost the fight)", kinds, both.came, both.let, lost))
	check(least >= 1 and (per[3] or 0) == 0 and (per[4] or 0) == 0, "one deed comes back twice at the most, and nothing in the same year")
	-- what you answered decides what comes next: the lie is found out
	local found, truth = 0, 0
	for i = 1, 24 do
		for _, lie in { true, false } do
			local life = grown(2300 + i, 30)
			local th = F.add(life, { k = "let", place = "Dadar", district = life.district, urban = true, rank = 3, day = 6, dead = 2, hurt = 9, who = F.stranger(life, { rng = i * 77 }, nil) })
			F.state(life).by.fo_l_mother = th.n
			life.queue, life.pending = { "fo_l_mother" }, nil
			sim:advance(life)
			press(life, if lie then "'I was ill" else "'At home")
			life.queue, life.pending = {}, nil
			life.age += 3
			F.state(life).at = -9
			for _ = 1, 8 do
				local id = wait(life, 3)
				if id == "fo_l_found" then
					if lie then
						found += 1
					else
						truth += 1
					end
				end
				life.queue, life.pending = {}, nil
			end
		end
	end
	check(found >= 14 and truth == 0, string.format("%d of 24 who lied to the mother were found out, and nobody who told her the truth", found))
	odds(nil)
end

print("7. the streets")
do
	local life = grown(77)
	local rep = { entries = {} }
	F.shake(sim, life, life.district, 40, "Dadar", rep, true)
	local up = rep.entries[1] and rep.entries[1].text
	check(F.order(life) == 1 and has(up, "uneasy"), "one bad break: " .. tostring(up))
	F.shake(sim, life, life.district, 40, "Dadar", rep, true)
	check(F.order(life) == 2 and has(rep.entries[2].text, "chaos"), "two: " .. rep.entries[2].text)
	local years = 0
	life.gw.recent = {}
	while F.order(life) > 0 and years < 12 do
		years += 1
		life.age += 1
		F.year(sim, life, rep)
	end
	check(years >= 2 and years <= 4 and has(rep.entries[#rep.entries].text, "calm again"), "left alone it takes " .. years .. " years: " .. rep.entries[#rep.entries].text)
	-- and clearing Gates is quicker
	local l2 = grown(78)
	F.shake(sim, l2, l2.district, 80, "Dadar", nil)
	local n = 0
	while F.order(l2) > 0 and n < 12 do
		n += 1
		F.shake(sim, l2, l2.district, -(8 + 3 * 3), nil, nil)
	end
	check(n >= 2 and n <= 5, n .. " cleared Gates bring a city in chaos back to calm")
	local v = F.orderView(life)
	check(v.level == 0 and v.word == "calm" and type(v.line) == "string" and HW.summary(sim, life).order.word == "calm", "and the life screen can say so: " .. v.word .. ". " .. v.line)
end

print("8. it saves")
do
	odds(0)
	local life = grown(91)
	gate(life, "hw_raid_C", {})
	press(life, "Leave")
	odds(nil)
	local text = serde.encode("json", life)
	local back = serde.decode("json", text)
	local size = #serde.encode("json", life.fo)
	check(back.fo and #back.fo.list == 1 and back.fo.by[tostring(back.pending)] == life.fo.by[life.pending] and view(back).text == view(life).text, "a life saved on the day after opens on the same card")
	for i = 1, 80 do
		F.add(life, { k = "came", place = "the old warehouse district", district = life.district, rank = 3, day = 4, who = F.stranger(life, { rng = i }, nil) })
	end
	local full = #serde.encode("json", life.fo)
	check(#life.fo.list <= F.CAP and full < 9000, string.format("one deed is %d letters in the save; a life full of them %d", size, full))
	local broken = grown(92)
	broken.fo = "nonsense"
	F.year(sim, broken, nil)
	check(type(broken.fo) == "table" and #broken.fo.list == 0, "and a broken save starts again instead of stopping the life")
end

print(if fails == 0 then "\nfallout_check: all good" else "\nfallout_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
