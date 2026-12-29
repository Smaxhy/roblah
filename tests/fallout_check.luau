--[[
	WHAT YOUR CHOICES DO (Games/BitLeveling/Fallout.luau, FalloutData.luau, Events/Fallout_*).
		lune run tests/fallout_check          (all of it, or only some parts: ... fallout_check 5 9)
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
	9. THE PAGE (what your choices did) is never empty, prices rise in an uneasy city and say why, and
	   the end of a life has one line about it
	11. GIVEN UP: the third Gate you let break in one district closes its streets. It's said before, it
	   shows everywhere, and Gates cleared there open them again
	12. HOW MUCH IT COMES TO from 18 to 39, for who never goes and who always does (whole lives:
	   docs/BALANCE.md, "What your choices do")
	10. THEY COME BACK: who's alive because of you says so in the street, once each; has a job for you;
	   and one who became a Hunter is at the tape of your next Gate
	13. EVERYBODY'S DAYS: a break in your streets, or a city in chaos, changes a day at any age from five,
	   and says why; never in a calm city. Who goes away till it's over is out of a Gate's reach
	14. WHAT YOU SAID: a promise you broke, one you kept, and what they find out in a drawer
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

-- (only some of it: lune run tests/fallout_check 5 9)
local function part(n: number, name: string): boolean
	if #process.args > 0 and not table.find(process.args, tostring(n)) then
		return false
	end
	print(n .. ". " .. name)
	return true
end

local LATER = {}
for _, m in D.LATER do
	LATER[m.id] = m
end

if part(1, "the words") then
	local bad, n, special = {}, 0, 0
	local dealt = {}
	for _, list in { D.NOW, D.LATER } do
		for _, m in list do
			dealt[m.id] = true
		end
	end
	for _, id in D.GIVE_CARDS do
		dealt[id] = true
	end
	for _, m in D.DAYS do
		dealt[m.id] = true
		LATER[m.id] = m -- (these say why, too)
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
	if inc.real then
		inc.near, inc.real = nil, nil -- (whoever really lives there)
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

if part(2, "before the choice") then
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

if part(3, "after a no") then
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

if part(4, "the last call") then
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
	-- the family: who lives in that city, by the name you call them; who moved away isn't near anything
	local fam = pack.family
	local home, away, called = 0, 0, {}
	for i = 1, 60 do
		local l = grown(1000 + i)
		local there = {}
		for _, r in fam.there(l, l.district) do
			there[r.id] = r
		end
		for k = 1, 10 do
			local x = F.near(sim, l, { n = k, urban = true, pop = 1, district = l.district }, true)
			if x then
				local r = there[x.id]
				if r then
					home += 1
					called[x.name] = true
					if x.name ~= fam.call(l, r) then
						fails += 1
						print("  FAIL  " .. x.name .. " is called " .. fam.call(l, r))
					end
				end
			end
		end
		for _, r in l.relations do
			if fam.isKin(r) then
				r.fy = r.fy or {}
				r.fy.away, r.fy.live = true, nil
				if r.kind == "child" then
					r.age = 30
				end
			end
		end
		for k = 1, 10 do
			local x = F.near(sim, l, { n = k, urban = true, pop = 1, district = l.district }, true)
			local r = x and (function()
				for _, y in l.relations do
					if y.id == x.id then
						return y
					end
				end
				return nil
			end)()
			away += if r and fam.isKin(r) and r.kind ~= "partner" then 1 else 0
		end
	end
	local words = {}
	for w in called do
		table.insert(words, w)
	end
	table.sort(words)
	check(home > 100 and away == 0 and called.Mom and called.Dad, home .. " times somebody of the family is near a break in their city; nobody who moved away is: " .. table.concat(words, ", ", 1, math.min(6, #words)))
	-- never two losses in one year
	local second = 0
	for i = 1, 60 do
		local l = grown(1070 + i)
		F.state(l).close = l.age
		local w = near(l, "work")
		gate(l, "hw_raid_B", { near = w })
		press(l, "Leave")
		press(l, "Put the phone")
		second += if F.state(l).list[1].near.fate == "dead" then 1 else 0
	end
	check(second == 0, "in a year somebody close has died already, nobody else does")
	-- nothing arranged: whoever really is near, and whoever really goes. (They were one roll once, and
	-- somebody you know was only ever near a Gate that others cleared: the phone never rang)
	odds(nil)
	local by, calls = 0, 0
	for i = 1, 260 do
		local l = grown(1400 + i)
		gate(l, "hw_raid_C", { real = true, pop = 1.2 })
		if l.gw.byEvent.hw_raid_C.src.near then
			by += 1
			press(l, "Leave")
			calls += if l.pending == "hw_call_C" then 1 else 0
		end
	end
	check(by >= 40 and by <= 130 and calls >= by * 0.1 and calls <= by * 0.55, string.format("somebody you know was near %d of 260 Gates, and nobody else went into %d of those: the phone rings", by, calls))
	odds(0)
	-- it broke, and you were both in it
	local safe, hurt, lost, kid = 0, 0, 0, 0
	for i = 1, 120 do
		local l = grown(1200 + i)
		local w, r = near(l, "work")
		gate(l, "hw_break_C_h", { near = w, broke = true, outcome = "break_contained", casualties = 6 })
		local rep = press(l, if i % 2 == 0 then "Answer" else "Run")
		local th = F.state(l).list[1]
		if i % 2 == 0 then
			safe += if l.gw.history[#l.gw.history].won ~= false and r.alive then 1 else 0
		else
			hurt += if th and th.near and th.near.fate == "hurt" then 1 else 0
			lost += if not r.alive then 1 else 0
		end
		assert(rep)
		local l2 = grown(1200 + i, 14)
		l2.flags.licensed = nil
		local w2, r2 = near(l2, "work")
		gate(l2, "hw_break_C", { near = w2, broke = true, outcome = "break_spread", casualties = 60 })
		press(l2, "Run")
		kid += if not r2.alive or F.state(l2).lost > 0 then 1 else 0
	end
	check(safe == 60 and hurt >= 6 and lost <= 9 and kid == 0, string.format("in the street with them: who stood was in time %d times of 60; who ran, %d were hurt and %d lost; a boy of fourteen who ran lost nobody", safe, hurt, lost))
	odds(nil)
end

if part(5, "fair") then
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
	check(#bad == 0, "no license, under sixteen, or far too strong: walking away is only walking away", bad[1])
	-- the roster asks: every licensed Hunter, in any job, every few years; nobody else
	local asked = {}
	for _, how in { "office", "none", "kid", "old" } do
		local n, years, off = 0, 0, 0
		for i = 1, 12 do
			local life = grown(1260 + i, if how == "kid" then 13 elseif how == "old" then 66 else 20)
			life.flags.licensed = if how == "none" then nil else true
			for _ = 1, if how == "kid" then 3 else 25 do
				life.age += 1
				life.year += 1
				years += 1
				life.queue, life.pending, life.scheduled = {}, nil, {}
				F.year(sim, life, nil)
				for _, id in life.queue do
					if string.sub(id, 1, 8) == "hw_raid_" then
						n += 1
						local slot = life.gw.byEvent[id]
						off += if not slot.src or slot.src.readRank > HW.playerRank(sim, life) + 1 then 1 else 0
						sim:advance(life) -- (it's read: a card that found no room in its year asked nobody)
						life.flags["hw_on_" .. id] = nil
						break
					end
				end
			end
		end
		asked[how] = { n = n, years = years, off = off }
	end
	check(asked.office.n >= 50 and asked.office.n <= 90 and asked.office.off == 0 and asked.none.n == 0 and asked.kid.n == 0 and asked.old.n == 0, string.format("the roster asks a licensed Hunter with any job about a Gate once in %.1f years; nobody without a license, no child, nobody over %d", asked.office.years / math.max(1, asked.office.n), D.ASK.last))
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
			-- (a card about everybody's days is about no deed: part 13)
			if string.sub(x.event, 1, 3) == "fo_" and string.sub(x.event, 1, 5) ~= "fo_d_" then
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

if part(6, "years later") then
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

if part(7, "the streets") then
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

if part(8, "it saves") then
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

if part(9, "the page, the prices and the end") then
	odds(0)
	-- before the first Gate: it says what will be written there, for a kid and for a grown Hunter
	local kid, new = grown(301, 9), grown(302, 25)
	local a, b = F.view(kid), F.view(new)
	check(#a.last == 0 and #a.empty > 60 and #b.empty > 60 and a.empty ~= b.empty and #a.streets == 1 and a.streets[1].name ~= nil and a.streets[1].word == "calm", "before the first Gate: " .. b.empty)
	check(F.ending(new) == nil, "and the end of a life says nothing about Gates nobody was asked about")
	-- a break you let go: the page, the prices and the last line all know it
	local l = grown(303, 30)
	-- (a life that has lived a year: its page comes with home, work, money and body)
	pack.lifeLoops.year(sim, l, nil)
	l.queue, l.pending, l.scheduled = {}, nil, {}
	local price0, why0 = pack.ways.off(l, "gear")
	local shown0 = sim:view(l).loops
	gate(l, "hw_raid_B", { outcome = "break_spread", casualties = 40 })
	press(l, "Leave")
	-- (from a quiet street: how hard a break shakes it is the Gate's own dice)
	F.state(l).streets[l.district] = nil
	F.shake(sim, l, l.district, 30, F.state(l).list[1].place, nil, false)
	local v = F.view(l)
	local price1, why1 = pack.ways.off(l, "gear")
	F.shake(sim, l, l.district, 60, F.state(l).list[1].place, nil, false)
	local price2 = pack.ways.off(l, "gear")
	check(#v.last == 1 and has(v.last[1].did, "You let ") and has(v.last[1].came, "It broke.") and v.last[1].tone == "bad" and v.empty == nil, "after one: " .. v.last[1].did .. " " .. v.last[1].came)
	check(v.lost == F.state(l).lost and v.lost > 0 and v.streets[1].level == 1 and type(v.streets[1].why) == "string", "the numbers are the life's own: " .. v.alive .. " alive, " .. v.lost .. " lost; " .. v.streets[1].name .. " is " .. v.streets[1].word .. " since " .. tostring(v.streets[1].why) .. " broke")
	-- the News: how the city is, since which Gate; and under its headline, what you did about it
	local board = HW.view(sim, l)
	local item = nil
	for _, x in board.news do
		item = if x.you then x else item
	end
	check(board.streets and board.streets.level >= 1 and board.streets.why == F.gateName(F.state(l).list[1].place), "the News says how the city is: since " .. tostring(board.streets and board.streets.why) .. " broke")
	check(item and has(item.you, "You let this one go. One of them was ") and has(item.you, F.state(l).list[1].who.f), "and under the headline: " .. tostring(item and item.text) .. " / " .. tostring(item and item.you))
	do
		local w = grown(305, 30)
		gate(w, "hw_raid_C", { outcome = "cleared" })
		press(w, "Sign the roster")
		local st, said = F.state(w), nil
		for _, x in HW.view(sim, w).news do
			said = x.you or said
		end
		local deed = st.list[1]
		check(deed == nil or (said ~= nil and has(said, "alive because of it") and has(said, deed.who.f)), "and what you stopped: " .. tostring(said))
	end
	check(price1 < price0 and price2 < price1 and has(why1, "Prices are up since"), string.format("an uneasy city is dearer (%.2f, was %.2f), chaos more (%.2f): %s", price1, price0, price2, tostring(why1)))
	local shown = sim:view(l).loops
	check(shown0 and shown0.choices and shown0.choices.empty and shown and shown.choices and shown.choices.lost == v.lost, "and the life sends it to the page")
	-- went into some, let some go: the last line says both
	for i = 1, 6 do
		F.add(l, { k = "came", place = "Mapo", district = l.district, urban = true, rank = 3, day = 4, live = 9, who = F.stranger(l, { rng = i }, nil) })
	end
	F.state(l).alive += 54
	local line = F.ending(l)
	local only = grown(304, 30)
	F.state(only).alive = 12
	local none = grown(305, 30)
	F.state(none).lost = 1
	check(has(line, "alive because of this life") and has(line, "died") and has(F.ending(only), "Twelve people are alive") and has(F.ending(none), "One person died"), "the last line: " .. line .. " / " .. F.ending(only) .. " / " .. F.ending(none))
	local lines = pack.story.epilogue(sim, l)
	check(table.find(lines, line) ~= nil and why0 ~= why1, "and it's in the summary of the whole life")
	odds(nil)
end

if part(10, "they come back") then
	local life = grown(401, 30)
	for i = 1, 4 do
		F.add(life, { k = "came", place = "Dadar", district = life.district, urban = true, rank = 3, day = 4, live = 5, who = F.stranger(life, { rng = i * 3137 }, nil, i == 4) })
	end
	local kid = life.fo.list[4]
	life.age = 33
	local street, seen, bad, said = pack.lifeStreet, {}, {}, {}
	for year = 1, 6 do
		local want = nil
		for _, f in street.sources do
			local w = f(sim, life)
			if w and string.sub(w.key, 1, 6) == "saved:" then
				want = w
			end
		end
		if want then
			local before = life.sanity
			life.sanity = math.min(life.sanity, 60)
			local text = street.answer(sim, life, want.key, 1)
			if not text or not has(text, "Because you went into the Dadar Gate") or not has(text, want.name) or string.find(text, "{", 1, true) or life.sanity <= 60 and before > 60 then
				table.insert(bad, tostring(text))
			end
			if seen[want.key] or said[text or ""] then
				table.insert(bad, "twice: " .. want.key)
			end
			seen[want.key], said[text or ""] = year, true
			-- (once each, and nobody else that year)
			for i = 1, 4 do
				if street.answer(sim, life, "saved:" .. i, 1) then
					table.insert(bad, "a second one in one year")
				end
			end
			if year == 1 then
				print("        " .. want.name .. ": \"" .. want.open .. "\" " .. text)
			end
		end
		life.age += 1
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	check(#bad == 0 and n == 3, "in the street: " .. n .. " people come up to you, one a year, each once, and say why", bad[1])
	life.age = 42
	check(street.answer(sim, life, "saved:" .. kid.n, 1) ~= nil, "and the kid does too, once grown up")
	-- the clean jacket: a job whatever your numbers
	local th = life.fo.list[1]
	life.stats.intelligence = 5
	local before = pack.ways.job(sim, life, "paramedic", pack.careers.paramedic)
	life.fo.by.fo_c_hook = th.n
	life.queue, life.pending = { "fo_c_hook" }, nil
	sim:advance(life)
	local v = view(life)
	press(life, "Try it on")
	local after, why = pack.ways.job(sim, life, "paramedic", pack.careers.paramedic)
	check(before ~= true and after == true and has(why, "Because you went in") and has(v.text, th.who.f), "the tenth jacket is a job, whatever your numbers: " .. tostring(why))
	-- the one who became a Hunter is there, at your next Gate
	life.fo.by.fo_c_first = kid.n
	life.queue, life.pending = { "fo_c_first" }, nil
	sim:advance(life)
	press(life, "Stand up")
	life.age += 1
	life.queue, life.pending = {}, nil
	gate(life, "hw_raid_C", {})
	-- (LifeStory asks who's at the tape when it deals a Gate its year)
	local line = pack.memory.atGate(sim, life, life.gw.byEvent.hw_raid_C)
	check(has(line, kid.who.f) and has(line, "Because you came"), "at your next Gate: " .. tostring(line))
end

if part(11, "streets given up, and won back") then
	odds(0)
	-- (what's said after a fight is in the fight's report, not in the answer's: everything said is kept here)
	local push, told = sim.push, {}
	sim.push = function(self: any, life: any, report: any, e: any, ...)
		if report and type(e) == "table" and e.text then
			table.insert(told, e.text)
		end
		return push(self, life, report, e, ...)
	end
	for _, row in { { "easy", 4, 1 }, { "normal", 3, 2 }, { "extreme", 2, 3 } } do
		local life = grown(500 + row[2], 30, row[1])
		life.scheduled = {}
		local warned, before = nil, nil
		for i = 1, row[2] do
			local inc = gate(life, "hw_raid_C", { district = life.district })
			local text = view(life).text
			if has(text, "gives these streets up") then
				before = i
			end
			local said = logs(press(life, "Leave"))
			if has(said, "The Mayor was on the News") then
				warned = i
			end
			assert(inc.district == life.district)
			life.age += 4
		end
		local g = F.given(life)
		check(g and g.left == row[3] and before == row[2] and (warned == row[2] - 1), string.format("%s: %d let go in one district, and the streets round %s are given up; the News said so after number %s, and the card of number %s", row[1], row[2], tostring(g and g.place), tostring(warned), tostring(before)))
		if not g then
			continue
		end
		-- it shows: the order, the prices, the page, the News
		F.state(life).streets = {}
		local n = F.order(life)
		local _, why = pack.ways.off(life, "potion")
		local v = F.view(life)
		local news = nil
		for _, x in HW.view(sim, life).news do
			news = if has(x.text, "given up") then x else news
		end
		check(n == 1 and has(why, "given up") and v.streets[2] and v.streets[2].given and has(v.streets[2].line, "would open them again") and news and has(news.you, "You let "), "never calm till then: " .. tostring(why) .. " / " .. tostring(v.streets[2] and v.streets[2].line) .. " / " .. tostring(news and news.text) .. " " .. tostring(news and news.you))
		check(has(F.ending(life), "still behind a fence"), "and in the last line of a life: " .. tostring(F.ending(life)))
		-- the fence goes up a year later, and what came of it comes back
		local up = nil
		for _, x in life.scheduled do
			up = if x.event == "fo_g_up" then x else up
		end
		check(up ~= nil, "the last bus is on its way")
		life.scheduled = {}
		life.queue, life.pending = { "fo_g_up" }, nil
		sim:advance(life)
		press(life, "Go up and help")
		life.queue, life.pending = {}, nil
		local th = F.byN(life, g.n)
		local fits = {}
		for _, m in D.LATER do
			life.age = th.age + 6
			if m.given and F.fits(life, th, m) then
				table.insert(fits, m.id)
			end
		end
		check(#fits == 2, "and later the old man rings, and nine people move in upstairs: " .. table.concat(fits, ", "))
		-- and back: every one cleared there counts
		table.insert(life.scheduled, { event = "fo_g_upstairs", age = life.age + 1 })
		for i = 1, row[3] do
			gate(life, "hw_raid_D", { district = life.district })
			local text = view(life).text
			check(has(text, "open again") and has(text, g.place), i .. ": " .. tostring(string.match(text, "(Clear it[^.]*%.)")))
			told = {}
			press(life, "Sign the roster")
			if i < row[3] then
				local said = table.concat(told, " | ")
				check(F.given(life) ~= nil and has(said, "comes down"), "cleared: " .. tostring(string.match(said, "([^|]*comes down%.)")))
			end
			if i < row[3] then
				life.age += 1
			end
		end
		check(F.given(life) == nil and life.pending == "fo_g_back" and has(view(life).text, g.place) and #life.scheduled == 0, "and the fence is gone: " .. tostring(view(life) and view(life).text), life.pending)
		sim:choose(life, 1)
		check(F.order(life) == 0 and has(F.ending(life), "People live there again") and not has(F.ending(life), "fence"), "calm again, and the last line knows: " .. tostring(F.ending(life)))
	end
	-- somebody who does go now and then never loses a street to it
	local fair = grown(540, 30)
	for i = 1, 9 do
		gate(fair, if i % 3 == 0 then "hw_raid_D" else "hw_raid_C", { district = fair.district })
		press(fair, if i % 3 == 0 then "Sign the roster" else "Leave")
		if fair.pending and string.sub(fair.pending, 1, 3) ~= "hw_" then
			sim:choose(fair, 1)
		end
		fair.age += 2
	end
	check(F.given(fair) == nil, "two let go for each one cleared, nine in all, and no street is given up")
	sim.push = push
	odds(nil)
end

if part(12, "how much it comes to by 39") then
	-- (only the roster and the years: no other cards, so it's quick. The numbers of whole lives are lower)
	local function lives(go: boolean, n: number, difficulty: string): any
		local T = { asked = 0, broke = 0, lost = 0, some = 0, close = 0, given = 0, bad = 0, years = 0, alive = 0 }
		for i = 1, n do
			local l = grown(3000 + i, 17, difficulty)
			while l.age < 39 do
				l.age += 1
				l.year += 1
				l.queue, l.pending, l.scheduled = {}, nil, {}
				F.year(sim, l, nil)
				sim:advance(l)
				for _ = 1, 4 do
					local e = l.pending and sim.eventsById[l.pending]
					if not e then
						break
					end
					local pick = 1
					local raid = string.sub(e.id, 1, 8) == "hw_raid_"
					T.asked += if raid then 1 else 0
					for k, c in e.choices do
						if c.hw == (if go then "raided" else "declined") then
							pick = k
							break
						end
					end
					if not sim:choose(l, pick) then
						l.pending = nil
					end
					if l.battle then
						require("./loader").finishBattle(sim, l)
					end
				end
				T.years += 1
				T.bad += if F.order(l) > 0 then 1 else 0
			end
			local st = F.state(l)
			for _, th in st.list do
				T.broke += if th.k == "let" then 1 else 0
				T.close += if th.near and th.near.fate == "dead" then 1 else 0
			end
			T.lost += st.lost
			T.alive += st.alive
			T.some += if st.lost > 0 then 1 else 0
			T.given += if st.given or st.back then 1 else 0
		end
		return T
	end
	local N = 40
	local function line(T: any): string
		return string.format("asked %.1f times, %.1f broke, %.1f dead (%d of %d have lost people), %d lost somebody close, %d lost a street, the city uneasy or worse %.0f%% of the years, %.0f alive", T.asked / N, T.broke / N, T.lost / N, T.some, N, T.close, T.given, 100 * T.bad / T.years, T.alive / N)
	end
	local never, always = lives(false, N, "normal"), lives(true, N, "normal")
	check(never.broke >= N * 1.5 and never.some >= N * 0.6 and never.given >= N * 0.15 and never.bad >= never.years * 0.15, "who never goes: " .. line(never))
	check(never.close <= N * 0.3, "and somebody close dies in few of those lives, never in most")
	check(always.broke == 0 and always.lost == 0 and always.close == 0 and always.given == 0 and always.bad <= always.years * 0.08, "who always goes: " .. line(always))
	local easy, extreme = lives(false, N, "easy"), lives(false, N, "extreme")
	check(easy.lost < never.lost * 0.8 and extreme.lost > never.lost * 1.2 and easy.given <= never.given and extreme.given >= never.given, "Easy is kinder: " .. line(easy) .. ". Extreme isn't: " .. line(extreme))
end

-- a year goes by, with or without a break in the streets they live in; the card about everybody's days
-- that came of it is on the screen then
local function dayCard(life: any, broke: boolean, report: any?): string?
	life.age += 1
	life.year += 1
	life.stats[pack.stats.vital or "vitality"] = 90
	life.queue, life.pending, life.scheduled = {}, nil, {}
	HW.state(life).recent = if broke then { { n = 1, year = life.year, rank = 2, outcome = "break_spread", dead = 1, broke = true, district = life.district, place = "Dadar" } } else {}
	F.year(sim, life, report)
	for _, x in life.scheduled do
		if string.sub(x.event, 1, 5) == "fo_d_" then
			life.scheduled = {}
			life.queue, life.pending = { x.event }, nil
			sim:advance(life)
			return if life.pending == x.event then x.event else error(x.event .. " didn't open")
		end
	end
	return nil
end

if part(13, "everybody's days") then
	local seen, bad = {}, {}
	local function read(life: any, id: string, word: string, pick: number)
		local v = view(life)
		if not has(v.text, word) or string.find(v.text, "{", 1, true) then
			table.insert(bad, id .. ": " .. v.text)
		end
		seen[id] = (seen[id] or 0) + 1
		local told = logs(sim:choose(life, 1 + pick % #v.choices))
		if told == "" or string.find(told, "{", 1, true) then
			table.insert(bad, id .. " ends: " .. told)
		end
	end
	local function child(seed: number): any
		local life = sim:newLife({ seed = seed, birthEra = "under" })
		HW.state(life)
		life.age, life.fo = 4, nil
		return life
	end
	-- a childhood in a street where a Gate breaks every year
	local most, gap = 0, 99
	for i = 1, 40 do
		local life = child(4000 + i)
		local n, last = 0, nil
		while life.age < 17 do
			local id = dayCard(life, true)
			if id then
				read(life, id, "since the Dadar Gate broke", i + n)
				n += 1
				gap = math.min(gap, life.age - (last or -99))
				last = life.age
			end
		end
		most = math.max(most, n)
	end
	local kids = { seen.fo_d_bag or 0, seen.fo_d_desks or 0, seen.fo_d_curfew or 0, seen.fo_d_exam or 0 }
	check(#bad == 0 and math.min(table.unpack(kids)) >= 5, string.format("forty childhoods where Gates break: the bag %d, the empty class %d, the curfew %d, the exam %d, and each says why", table.unpack(kids)), bad[1])
	check(gap >= 2 and most <= 4, string.format("never two years running (%d apart at least), %d in a childhood at most", gap, most))
	local calm = 0
	for i = 1, 12 do
		local life = child(4100 + i)
		while life.age < 60 do
			calm += if dayCard(life, false) then 1 else 0
		end
	end
	check(calm == 0, "in a calm city there's none of it, from five to sixty")
	-- grown, in ten years of chaos, and then it's quiet
	local sent, safe, back, quiet = 0, 0, 0, 0
	for i = 1, 40 do
		local life = grown(4200 + i, 30)
		for y = 1, 13 do
			F.state(life).streets[life.district] = if y <= 10 then { u = 95, why = "Dadar" } else nil
			local rep = { entries = {} }
			local id = dayCard(life, false, rep)
			if y == 11 and F.state(life).away == nil and sent > back then
				back += if has(logs(rep), "came home on the evening train") then 1 else 0
			end
			if id == "fo_d_cases" then
				local v = view(life)
				local who = F.state(life).today.near
				local function there(): boolean
					for _, rel in F.yours(life, life.district) do
						if rel.id == who then
							return true
						end
					end
					return false
				end
				local before = there()
				press(life, "See ")
				sent += 1
				safe += if before and not there() and has(v.text, "It's been like this since the Dadar Gate broke.") then 1 else 0
				-- (so that whoever comes home does it when it's over, not because the time is up)
				F.state(life).away.till = 99
			elseif id then
				quiet += if id == "fo_d_quiet" and y >= 11 then 1 else 0
				read(life, id, "Dadar Gate broke", i + y)
			end
		end
	end
	check(#bad == 0 and (seen.fo_d_eggs or 0) >= 5 and (seen.fo_d_watch or 0) >= 5 and (seen.fo_d_lift or 0) >= 5, string.format("forty grown lives in chaos: the eggs %d, the street watch %d, the lift %d", seen.fo_d_eggs or 0, seen.fo_d_watch or 0, seen.fo_d_lift or 0), bad[1])
	check(sent >= 8 and safe == sent, sent .. " times somebody was seen off at the station, and no Gate here can reach them")
	check(back == sent, back .. " of them came home when it was over")
	check(quiet >= 36 and quiet == (seen.fo_d_quiet or 0), quiet .. " of 40 had the first quiet night, and nobody before it was quiet")
end

if part(14, "what you said") then
	local rows = {}
	for _, m in D.LATER do
		rows[m.id] = m
	end
	local function deed(life: any, o: any): any
		local t: any = { k = "let", place = "Dadar", district = life.district, urban = true, rank = 3, day = 6, dead = 2, hurt = 9, who = F.stranger(life, { rng = o.rng or 7 }, nil) }
		for k, v in o do
			t[k] = v
		end
		return F.add(life, t)
	end
	local function open(life: any, id: string, th: any): any
		F.state(life).by[id] = th.n
		life.queue, life.pending = { id }, nil
		sim:advance(life)
		return view(life)
	end
	local function promised(seed: number, say: string): (any, any)
		local life = grown(seed, 30)
		local th = deed(life, {})
		life.age += 1
		open(life, "fo_l_wall", th)
		press(life, say)
		life.queue, life.pending = {}, nil
		return life, th
	end
	-- kept
	local life, one = promised(61, "'There won't be a next time.'")
	life.age += 4
	local early = F.fits(life, one, rows.fo_l_kept)
	life.age += 2
	local kept = F.fits(life, one, rows.fo_l_kept)
	local v = open(life, "fo_l_kept", one)
	check(kept and not early and has(v.text, "Because you promised her there wouldn't be a next time, six years ago."), "a promise you kept is there after five years: " .. v.text)
	local other, was = promised(61, "Hold the ladder")
	other.age += 8
	check(not F.fits(other, was, rows.fo_l_kept), "and not for somebody who promised nothing")
	-- broken
	local l2, first = promised(62, "'There won't be a next time.'")
	l2.age += 2
	local two = deed(l2, { place = "the fish market", rng = 9 })
	l2.age += 1
	local v2 = open(l2, "fo_l_next", two)
	check(F.fits(l2, two, rows.fo_l_next) and not F.fits(l2, first, rows.fo_l_next) and has(v2.text, "fish market") and has(v2.text, "Because you let"), "a promise you broke is at your door: " .. v2.text)
	press(l2, "'I had my reasons.'")
	l2.age += 7
	check(not F.fits(l2, first, rows.fo_l_kept), "and never counts as kept")
	-- ring me first
	local l3 = grown(63, 30)
	F.state(l3).list = {}
	local a = deed(l3, { mood = "first", said = 30 })
	l3.age += 2
	local b = deed(l3, { rng = 11 })
	l3.age += 1
	check(F.fits(l3, b, rows.fo_l_rang) and not F.fits(l3, a, rows.fo_l_rang), "who asked to be rung first, and then said no, hears about it")
	-- the letter in the drawer
	local l4 = grown(64, 30)
	local who, rel = near(l4, "home")
	who.fate = "hurt"
	local c = deed(l4, { near = who })
	open(l4, "fo_now_ward", c)
	press(l4, "'Who did they ring?'")
	l4.queue, l4.pending = {}, nil
	l4.age += 2
	local v4 = open(l4, "fo_l_battery", c)
	local bond = rel.bond
	local found = F.fits(l4, c, rows.fo_l_battery)
	press(l4, "Fold the letter up again")
	check(found and has(v4.text, who.name) and has(v4.text, "Dadar Gate") and rel.bond < bond, string.format("what you hid is found in a drawer (%d to %d close): %s", bond, rel.bond, v4.text))
	c.mood = "told"
	check(not F.fits(l4, c, rows.fo_l_battery), "and not if you had told them")
end

print(if fails == 0 then "\nfallout_check: all good" else "\nfallout_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
