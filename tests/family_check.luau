--[[
	THE FAMILY (Games/BitLeveling/Family.luau, pack.family): who they are, what they do for you, and
	what your choices do to them.
		lune run tests/family_check
	1. THE CARDS: enough of them, short, each about somebody who can be there; no word left open, no
	   "she" for somebody who may be a he; every answer does something; a few that matter glow
	2. SOMEBODY: everybody at home has a habit, a wish, a memory and a job, and no two the same habit
	3. WHAT IT DOES: close, cold and alone are different to play: lessons, first gear, Health between
	   Gates, the voice, the shop, the extra thing to do. Each is said in one short line
	4. NOBODY IS GONE FROM ONE LINE TO THE NEXT: a sign first, something to do about it, a last card,
	   and what they left counts in a Gate. Nothing starts before you're 13
	5. BIG DAYS: the licence, the first Gate, a better letter, a crown, a home, a loss: one card each,
	   by how things are at home
	6. THE PAGE is never empty, also for somebody with nobody
	7. WHAT YOU CAN DO WITH EACH: what fits how things are comes first on the page, says its price,
	   and does what it says
	8. SITTING DOWN AT HOME: they bring up what you did last, once; a meal counts in the next Gate
	9. THE NEXT LIFE knows them
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local fam = pack.family
local META = fam.META

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		if detail ~= nil and detail ~= "" then
			print("        " .. string.sub(tostring(detail), 1, 900))
		end
	end
end
local function lines(rep: any): string
	local out = {}
	for _, e in rep.entries do
		table.insert(out, tostring(e.text))
	end
	return table.concat(out, " / ")
end
local function report(): any
	return { entries = {} }
end
local F_OLD = { mother = true, father = true, parent = true, guardian = true, grandparent = true }
local function has_(list: any, x: string): boolean
	return type(list) == "table" and table.find(list, x) ~= nil
end
-- a life with nobody in it, and people put in by hand
local function grown(seed: number, age: number): any
	local life = V.startLife(ctx, V.newProfile("Doe"), seed)
	life.first, life.age, life.year = "Hana", age, 20
	life.pending, life.queue, life.scheduled, life.relations, life.fam, life.history = nil, {}, {}, {}, nil, {}
	life.stale = nil
	life.home, life.flags.homeTier = nil, nil
	pack.lifeLoops.join(sim, life)
	life.loops.bar.home = 70
	return life
end
local function person(life: any, kind: string, bond: number, age: number, more: any?): any
	local r = sim:addRelation(life, { kind = kind, bond = bond, age = { age, age } })
	r.age, r.bond, r.rank, r.prof = age, bond, 0, 1
	for k, v in more or {} do
		r[k] = v
	end
	return r
end
local function hunter(life: any, rank: number?)
	life.form = "hunter_" .. string.sub("edcbas", rank or 1, rank or 1)
	life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
end

-- ── 1. the cards ──
print("1. the cards")
do
	local n, special, long, open, dull, he = 0, 0, {}, {}, {}, {}
	local titles, starts, twice = {}, {}, {}
	for id, meta in META do
		n += 1
		local ev = sim.eventsById[id]
		if not ev then
			table.insert(open, id .. " (no card)")
			continue
		end
		special += if ev.special then 1 else 0
		local all = ev.title .. " " .. ev.text
		local size = utf8.len((string.gsub(ev.text, "{%w+}", "Gran"))) or 0
		if size > 330 then
			table.insert(long, id .. "=" .. size)
		end
		if titles[ev.title] then
			table.insert(twice, ev.title)
		end
		titles[ev.title] = true
		for _, c in ev.choices do
			all ..= " " .. c.label .. " " .. (c.hint or "")
			local did = 0
			for _, r in { c.result, c.win, c.lose } do
				all ..= " " .. tostring(r.log)
				if (utf8.len(r.log or "") or 0) > 250 then
					table.insert(long, id .. " (an answer's words)")
				end
				for k in r do
					did += if k ~= "log" then 1 else 0
				end
			end
			if did == 0 then
				table.insert(dull, id .. ": " .. c.label)
			end
			if utf8.len(c.label) > 40 then
				table.insert(long, id .. ": " .. c.label)
			end
		end
		if string.find(all, "{fyHe}", 1, true) or string.find(all, "{fyHis}", 1, true) or string.find(all, "{fyHim}", 1, true) then
			for _, k in meta.kinds or {} do
				if k ~= "mother" and k ~= "father" then
					table.insert(he, id .. " (" .. k .. ")")
				end
			end
		end
		if string.find(all, "{fy2}", 1, true) and meta.kinds and not meta.two and meta.act ~= "last" and meta.act ~= "things" then
			table.insert(open, id .. " (somebody else, and maybe there's nobody)")
		end
		if string.find(all, "{fy", 1, true) and not meta.kinds then
			table.insert(open, id .. " (about nobody)")
		end
		local first = string.match(ev.text, "^(%S+ %S+ %S+)") or ev.text
		starts[first] = (starts[first] or 0) + 1
	end
	local same = {}
	for s, c in starts do
		if c > 2 then
			table.insert(same, s .. " x" .. c)
		end
	end
	print(string.format("        %d cards, %d of them glow", n, special))
	check(n >= 60, "enough family cards", n)
	check(#long == 0, "every one is short", table.concat(long, ", "))
	for _, ev in pack.events do
		if not META[ev.id] and titles[ev.title] then
			table.insert(twice, ev.title .. " (" .. ev.id .. ")")
		end
	end
	check(#twice == 0, "no title twice, and none that another card has", table.concat(twice, ", "))
	check(#dull == 0, "every answer does something", table.concat(dull, ", "))
	check(#he == 0, "'she' and 'he' only for a mother or a father", table.concat(he, ", "))
	check(#open == 0, "each knows who it's about", table.concat(open, ", "))
	check(#same == 0, "no three begin alike", table.concat(same, ", "))
end

-- ── 1b. every one of them, played ──
print("1b. each of them, played to the end of each answer")
do
	local function mid(range: any, low: number, high: number): number
		local a, b = math.max(low, range and range[1] or low), math.min(high, range and range[2] or high)
		return math.floor((a + b) / 2)
	end
	-- a life this card is about
	local function lifeFor(meta: any, seed: number): (any, any)
		local kind = meta.kinds and meta.kinds[1]
		local age = mid(meta.age, 6, 70)
		local life = grown(seed, age)
		life.last = "Doe"
		life.money, life.year = 900, 30
		if age >= 13 or has_(meta.flags, "licensed") then
			hunter(life, 3)
		end
		life.gw = life.gw or {}
		life.gw.byEvent, life.gw.counts, life.gw.history = life.gw.byEvent or {}, { raids = 9 }, {}
		life.gd = { guild = "skyforge" }
		life.fo = { n = 1, list = { { n = 1, k = "let", age = age - 1, rank = 1, dead = 0, hurt = 2 } }, by = {}, streets = {} }
		for k in life.stats do
			life.stats[k] = 60
		end
		life.home, life.flags.homeTier = nil, if meta.day == "home" then 1 else 0
		for _, k in meta.flags or {} do
			life.flags[k] = true
		end
		local cold = has_(meta.mood, "cold") or (meta.bond ~= nil and meta.bond[2] < 60)
		local alone = has_(meta.mood, "alone")
		local r = nil
		if kind then
			local low, high = 8, 90
			if kind == "child" then
				low, high = 5, math.max(6, age - 18)
			elseif F_OLD[kind] then
				low, high = age + 18, 92
			end
			r = person(life, kind, if cold and not meta.bond then 25 else mid(meta.bond, 0, 100), mid(meta.their, low, high))
			if meta.hunts then
				r.rank, r.class = 2, "mage"
			end
		end
		if (meta.two or meta.act or not kind) and not alone then
			person(life, if kind == "grandparent" then "mother" else "sibling", if cold then 20 else 84, 24)
		end
		local gone = person(life, "grandparent", 60, 80)
		fam.join(life)
		gone.alive, gone.fy.gone = false, age - 2
		if r then
			r.fy.job = if meta.job ~= nil and meta.job ~= "fine" then meta.job else nil
			r.fy.away = if meta.near == false then true else nil
			r.fy.s = if meta.act == "sign" or meta.act == "last" then { k = meta.sign or "stairs", at = age, due = age } else nil
			r.fy.w = "sea"
			if meta.act == "things" then
				r.alive, r.fy.gone = false, age - 1
			end
		end
		life.fam.sent = 4
		life.fam.last = -9
		life.fam.keep = { { k = "watch", who = "Gran", at = 9 } }
		life.fam.left = { first = "Hana", last = "Doe", did = "went into 40 Gates", rank = 5, k = "flask", n = 40 }
		return life, r
	end
	local never, open, broke, n = {}, {}, {}, 0
	local band, seen, stand = {}, {}, 0
	local ids = {}
	for id in META do
		table.insert(ids, id)
	end
	table.sort(ids)
	for i, id in ids do
		local meta = META[id]
		local ev = sim.eventsById[id]
		-- (it can come: the life it's made for, or the same life with another past)
		if meta.act ~= "things" then
			local ok = false
			for v = 1, 3 do
				local life, r = lifeFor(meta, 9800 + i)
				if v == 2 then
					life.fam.left.last, life.flags.homeTier, life.fam.how = "Moon", 1, "let"
				elseif v == 3 then
					life.fam.before = { first = "Hana", last = "Doe", did = "x", rank = 5, k = "flask", n = 40, raised = false }
				end
				ok = ok or fam.fits(life, meta, r)
			end
			if not ok then
				table.insert(never, id)
			end
		end
		-- (its band says who, and they stand next to you wherever the words put them there)
		if meta.kinds then
			local life, r = lifeFor(meta, 9800 + i)
			life.fam.cards[id], life.fam.now, life.pending = r.id, id, id
			local thread, them = sim:threadOf(life, ev), fam.beside(sim, life, id)
			if thread.kind ~= "people" or thread.label ~= fam.call(life, r) then
				table.insert(band, id)
			end
			local with = them and them.appearance and them.name
			stand += if with then 1 else 0
			local want = if fam.HERE[id] == 2 then with and with ~= fam.call(life, r) elseif fam.HERE[id] then with == fam.call(life, r) else not with
			if not want then
				table.insert(seen, id)
			end
		elseif fam.HERE[id] then
			table.insert(seen, id)
		end
		for c, choice in ev.choices do
			local life, r = lifeFor(meta, 9800 + i)
			life.fam.cards[id], life.fam.now = r and r.id or 0, id
			life.pending = id
			local words = { sim:render(life, ev.title), sim:render(life, ev.text), sim:render(life, choice.label) }
			local ok, rep = pcall(function()
				return sim:choose(life, c)
			end)
			n += 1
			if not ok or type(rep) ~= "table" or type(rep.entries) ~= "table" then
				table.insert(broke, id .. " " .. c .. ": " .. tostring(rep))
			else
				for _, e in rep.entries do
					if type(e.text) == "string" then
						table.insert(words, e.text)
					end
				end
			end
			for _, w in words do
				if string.find(w, "{", 1, true) or string.find(w, "%f[%w]nil%f[%W]") or string.find(w, "Somebody {", 1, true) then
					table.insert(open, id .. " " .. c .. ": " .. w)
				end
			end
		end
	end
	-- the ones you play (Engine/Scenes): every way through a talk, and the clock that runs out
	local talks, clocks, wrong, ways = 0, 0, {}, 0
	for i, id in ids do
		local ev = sim.eventsById[id]
		local play = ev.play
		if play then
			talks += if play.kind == "talk" then 1 else 0
			clocks += if play.kind == "clock" then 1 else 0
			local function go(path: { number })
				local life, r = lifeFor(META[id], 9900 + i)
				life.fam.cards[id], life.fam.now, life.pending = r and r.id or 0, id, id
				local rep = nil
				for _, step in path do
					rep = sim:choose(life, 100 + step)
				end
				if rep and not rep.step then
					ways += 1
					if life.pending ~= nil or #rep.entries == 0 then
						table.insert(wrong, id .. " doesn't end")
					end
					return
				end
				local v = sim:cardView(life).pending
				local p = v and v.play
				if not p or not p.who or p.who.name ~= fam.call(life, r) or p.who.appearance == nil then
					table.insert(wrong, id .. ": it isn't them")
					return
				end
				if string.find(p.say, "{", 1, true) or string.find(tostring(p.who.title), "{", 1, true) then
					table.insert(wrong, id .. ": " .. p.say)
				end
				for _, c in v.choices do
					if string.find(c.label, "{", 1, true) then
						table.insert(wrong, id .. ": " .. c.label)
					end
					local on = table.clone(path)
					table.insert(on, c.index - 100)
					go(on)
				end
			end
			if play.kind == "talk" then
				go({})
			end
		end
	end
	check(talks >= 2 and clocks >= 2, "some of them are played: talks and clocks", talks .. " " .. clocks)
	check(#wrong == 0, ways .. " ways through the talks: it's them who's talking, and each comes to an end", table.concat(wrong, " / "))
	check(#never == 0, "each can come to somebody", table.concat(never, ", "))
	check(#band == 0, "the card's band says who it's about", table.concat(band, ", "))
	check(#seen == 0 and stand >= 40, string.format("they're in the picture with you when they're there (%d cards)", stand), table.concat(seen, ", "))
	check(#broke == 0, n .. " answers, and none of them breaks", table.concat(broke, " / "))
	check(#open == 0, "no word left open in any of them", table.concat(open, " / "))
end

-- ── 2. somebody ──
print("2. everybody is somebody")
do
	local bad, same = {}, 0
	for s = 1, 12 do
		local life = V.startLife(ctx, V.newProfile("Doe"), 9000 + s)
		life.age = 14
		local v = fam.view(sim, life)
		local had = {}
		for _, p in v.people do
			if not (p.habit and p.mem and p.job and p.call and p.kind) then
				table.insert(bad, tostring(p.name))
			end
			if had[p.habit] then
				same += 1
			end
			had[p.habit] = true
		end
		if #v.people == 0 or #v.helps + #v.misses == 0 then
			table.insert(bad, "an empty page in life " .. s)
		end
	end
	check(#bad == 0, "a habit, a memory and a job for each", table.concat(bad, ", "))
	check(same == 0, "nobody at home has the same habit", same)
end

-- ── 3. what it does ──
print("3. what it does")
do
	local kid = grown(9100, 13)
	local mum = person(kid, "mother", 80, 40)
	fam.join(kid)
	local cram = sim.activitiesById and sim.activitiesById.ac_cram
	for _, a in pack.activities do
		if a.id == "ac_cram" then
			cram = a
		end
	end
	check(cram and cram.cost > 0 and sim:activityCost(kid, cram) == 0, "a close parent pays for lessons")
	check(fam.paid(kid, cram) == "Mum pays", "and it says so where the price would stand", fam.paid(kid, cram))
	mum.bond = 30
	check(sim:activityCost(kid, cram) == cram.cost, "a cold one doesn't")
	mum.bond = 80
	kid.age = 18
	check(sim:activityCost(kid, cram) == cram.cost, "and not once you're 18")
	-- the first gear
	kid.age = 12
	kid.gear = {}
	hunter(kid)
	local rep = report()
	fam.afterChoice(sim, kid, { id = "x" }, { result = {} }, rep)
	check(kid.gear.armor == "gw_raid_vest", "your first gear comes with the licence, from them", lines(rep))
	check(string.find(lines(rep), "Mum had it under the bed", 1, true) ~= nil, "and they say so", lines(rep))
	local cold = grown(9101, 12)
	person(cold, "mother", 30, 40)
	cold.gear = {}
	hunter(cold)
	fam.afterChoice(sim, cold, { id = "x" }, { result = {} }, report())
	check(cold.gear.armor == nil, "a cold home has nothing under the bed")

	-- home, the voice, being alone
	local close = grown(9102, 30)
	hunter(close, 3)
	local ma = person(close, "mother", 95, 60)
	person(close, "sibling", 80, 33)
	fam.join(close)
	check(fam.mood(close) == "close" and fam.rest(close) == 0.5, "a close home: Health and Mana come back half again as fast")
	pack.carry.enter(close, 3, 3)
	local t = pack.carry.turn(close)
	check(t and t.heal >= 0.45 and t.mana >= 0.25 and string.find(t.line, "Mum:", 1, true), "once a Gate, her voice gets you up", t and t.line)
	check(pack.carry.turn(close) == nil, "once, and not twice")
	ma.bond = 70
	pack.carry.leave(close)
	pack.carry.enter(close, 3, 3)
	local t2 = pack.carry.turn(close)
	check(t2 == nil or t2.heal < 0.45, "not from somebody who's only close", t2 and t2.line)
	local far = grown(9103, 30)
	hunter(far, 3)
	person(far, "father", 30, 60)
	fam.join(far)
	far.loops.bar.home = 25
	local before = sim:actionsPerYear(far)
	local dmg = pack.bonds.gate(far).dmg or 0
	for _ = 1, 3 do
		far.age += 1
		fam.year(sim, far, report())
	end
	check(fam.mood(far) == "cold" and fam.alone(far), "years of a cold home, and you're on your own")
	check(sim:actionsPerYear(far) == before + 1, "one more thing to do a year")
	check(math.abs((pack.bonds.gate(far).dmg or 0) - dmg - 0.06) < 0.001, "and you hit 6% harder")
	check(fam.rest(far) == 0 and fam.voice(far) == nil, "and no light on, and no voice")
	local h1, h2 = {}, {}
	for _, x in fam.helps(close) do
		h1[x.k] = x.text
	end
	for _, x in fam.helps(far) do
		h2[x.k] = x.text
	end
	check(h1.rest and not h1.free and h2.free and h2.hard and not h2.rest and #fam.misses(far) >= 2, "each is said in a line, and what you go without too")
	local longest = 0
	for _, l in { h1, h2 } do
		for _, x in l do
			longest = math.max(longest, #x)
		end
	end
	check(longest <= 110, "short ones", longest)
	-- a meal counts in the next Gate, and is used up
	ma.bond = 95
	close.fam.fed = true
	local _, lent = pack.lifeLoops.edgeOf(close)
	check(lent and string.find(lent, "Mum's voice", 1, true) and string.find(lent, "eaten at home", 1, true), "the Gate's own card says what comes in with you", lent)
	local _, hard = pack.lifeLoops.edgeOf(far)
	check(hard and string.find(hard, "6% harder", 1, true) ~= nil, "and what being alone gives", hard)
	local g = pack.bonds.gate(close)
	pack.carry.leave(close)
	local g2 = pack.bonds.gate(close)
	check(math.abs((g.guardPts or 0) - (g2.guardPts or 0) - 0.04) < 0.001 and close.fam.fed == nil, "a meal at home counts in the next Gate, once")
	-- the broom
	local g3 = grown(9104, 13)
	person(g3, "grandparent", 80, 70)
	fam.join(g3)
	g3.fam.taught = { who = "Gran", at = 10 }
	hunter(g3)
	local rp = report()
	fam.year(sim, g3, rp)
	check(next(pack.bonds.state(g3).moves) ~= nil and string.find(lines(rp), "with a broom has a name", 1, true), "what Gran did with a broom is a move on your bar", lines(rp))
end

-- ── 4. growing old ──
print("4. growing old")
do
	local life = grown(9200, 30)
	hunter(life, 3)
	local mum = person(life, "mother", 85, 78)
	person(life, "sibling", 70, 33)
	fam.join(life)
	fam.state(life).last = life.age
	check(fam.fades(sim, life, mum) == true and mum.alive and mum.fy.s ~= nil, "the year's roll starts a sign, not a death")
	local worry = fam.worry(life, mum)
	check(type(worry) == "string", "the page says what you can see", worry)
	fam.year(sim, life, report())
	local id = life.scheduled[1] and life.scheduled[1].event
	check(id and META[id].act == "sign", "a card about it, with something to do", id)
	local ev = sim.eventsById[id or "fyl_sign_tuesday"]
	life.scheduled = {}
	life.pending = ev.id
	local text = sim:render(life, ev.text)
	check(string.find(text, "Mum", 1, true) and not string.find(text, "{", 1, true), "it's about her", text)
	local pay = nil
	for i, c in ev.choices do
		if c.result.fam and c.result.fam.sign == "time" then
			pay = i
		end
	end
	life.money = 1000
	local bond = mum.bond
	local r1 = sim:choose(life, pay)
	check(r1 and mum.fy.s.did == "time" and mum.fy.s.due >= 33 and mum.bond > bond, "time with her buys years, and she knows", mum.fy.s and mum.fy.s.due)
	-- the last card
	life.age = mum.fy.s.due
	life.queue, life.scheduled = {}, {}
	fam.year(sim, life, report())
	id = life.scheduled[1] and life.scheduled[1].event
	check(id and META[id].act == "last" and sim.eventsById[id].special == "loss", "the last card is a card that matters", id)
	life.scheduled = {}
	life.pending = id
	local r2 = sim:choose(life, 1)
	check(r2 and not mum.alive and #life.fam.keep == 1, "she's gone at the end of it, and what she left is yours", r2 and lines(r2))
	local kept = fam.kept(life)[1]
	local key, n = kept.def.gate, kept.def.n
	check(string.find(lines(r2), kept.name, 1, true) ~= nil and #kept.story > 20, "it has a name and a story", kept.name)
	check(key == nil and fam.sum(life, kept.def.life) == n or key ~= nil and (pack.bonds.gate(life)[key] or 0) >= n, "and it counts")
	-- somebody who went without a last card (a Gate, say): a year on, what was theirs comes to you
	local sud = grown(9202, 30)
	hunter(sud, 3)
	local pa = person(sud, "father", 80, 60)
	person(sud, "mother", 70, 58)
	fam.join(sud)
	fam.state(sud).last = 30
	sud.fo = { close = 30 }
	sim:relationDied(sud, pa, {})
	check(not pa.alive and #sud.fam.keep == 0, "a Gate took him: there's no last card")
	sud.age, sud.scheduled, sud.queue = 31, {}, {}
	fam.year(sim, sud, report())
	local bag = sud.scheduled[1] and sud.scheduled[1].event
	check(bag == "fyl_bag", "a year on, somebody comes up the stairs with a paper bag", bag)
	sud.scheduled = {}
	sud.pending = bag or "fyl_bag"
	local said = sim:render(sud, sim.eventsById.fyl_bag.text)
	local r4 = sim:choose(sud, 1)
	check(string.find(said, "everything Dad had", 1, true) and r4 and #sud.fam.keep == 1, "it's about him, and what he had with him is yours", said)
	sud.age, sud.scheduled, sud.queue = 32, {}, {}
	fam.year(sim, sud, report())
	check(not (sud.scheduled[1] and META[sud.scheduled[1].event] and META[sud.scheduled[1].event].act == "things"), "once")
	-- and WorldStory's own cards about a loss still come: a Hunter's box, and somebody very close
	local function mourn(bond: number, rank: number, last: boolean): boolean
		local l = grown(9203, 30)
		hunter(l, 3)
		local r = person(l, "father", bond, 60)
		r.rank, r.class = rank, "mage"
		person(l, "mother", 70, 58)
		fam.join(l)
		l.ws = { mourned = {} }
		fam.state(l).said_ = if last then true else nil
		sim:relationDied(l, r, {})
		fam.state(l).said_ = nil
		return l.ws.mourned[tostring(r.id)] == nil and l.fam.things == nil
	end
	check(mourn(60, 3, false) and mourn(90, 0, true) and not mourn(60, 0, false) and not mourn(50, 0, true), "one card a year on, not two: a Hunter's box, or the empty chair of somebody very close")
	-- (the farewell was last year's card: it's a year on now, and not next year)
	local yr = grown(9204, 30)
	hunter(yr, 3)
	local ma = person(yr, "mother", 90, 78)
	person(yr, "father", 70, 58)
	fam.join(yr)
	yr.ws = nil
	pack.worldStory.year(sim, yr, report())
	fam.state(yr).said_ = true
	sim:relationDied(yr, ma, {})
	fam.state(yr).said_ = nil
	yr.age, yr.year, yr.scheduled, yr.queue = 31, (yr.year or 0) + 1, {}, {}
	pack.worldStory.year(sim, yr, report())
	local when = nil
	for _, x in yr.scheduled do
		when = if string.find(x.event, "^ws_fam_mourn") then x.age else when
	end
	check(when == 31, "'it's been a year' comes after one year, not two", when)
	-- every sign has its own card, whoever it is; nobody has to go without a farewell
	local bare, few = {}, {}
	for _, k in fam.DATA.SIGN_ORDER do
		local own = false
		for _, m in META do
			own = own or m.sign == k
		end
		if not own then
			table.insert(bare, k)
		end
	end
	check(#bare == 0, "each thing you can see has a card of its own", table.concat(bare, ", "))
	local function open(kind: string, bond: number, age: number, act: string, sign: string?): { string }
		local l = grown(9205, age)
		hunter(l, 2)
		local r = person(l, kind, bond, 74)
		person(l, if kind == "sibling" then "mother" else "sibling", 70, 40)
		fam.join(l)
		r.fy.s = { k = sign or "stairs", at = age, due = age }
		local out = {}
		for id, m in META do
			if m.act == act and fam.fits(l, m, r) then
				table.insert(out, id)
			end
		end
		return out
	end
	for _, kind in { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" } do
		for _, bond in { 85, 20 } do
			local n = #open(kind, bond, 40, "last")
			if n < (if bond < 46 and kind == "partner" then 1 else 2) then
				table.insert(few, kind .. " " .. bond .. "=" .. n)
			end
		end
	end
	check(#few == 0, "at least two farewells for each of them, close or not", table.concat(few, ", "))
	local home, own = {}, 0
	for _, k in fam.DATA.SIGN_ORDER do
		for _, id in open("mother", 80, 15, "sign", k) do
			own += if META[id].sign == k then 1 else 0
			if META[id].apart then
				table.insert(home, id)
			end
		end
	end
	check(#home == 0 and own == #fam.DATA.SIGN_ORDER, "nobody rings you about somebody who's in the next room", table.concat(home, ", "))
	-- too young
	local kid = grown(9201, 9)
	local gran = person(kid, "grandparent", 85, 80)
	check(fam.fades(sim, kid, gran) == true and gran.alive and not (gran.fy and gran.fy.s), "nothing starts while you're a child")
	-- a friend isn't family
	local pal = person(life, "friend", 70, 80)
	check(fam.fades(sim, life, pal) == false, "a friend's years are as they were")
end

-- ── 5. big days ──
print("5. big days")
do
	local function day(setup: (any) -> (), seed: number): string?
		local life = grown(seed, 24)
		setup(life)
		fam.join(life)
		fam.state(life).last = life.age
		fam.year(sim, life, report()) -- (what's already so is not a day)
		life.scheduled, life.queue = {}, {}
		return life
	end
	local function after(life: any, what: (any) -> ()): string?
		life.age += 1
		what(life)
		fam.year(sim, life, report())
		local x = life.scheduled[1]
		return x and META[x.event].day and x.event or nil
	end
	local function gate(life: any, won: boolean)
		pack.hunterWorld = pack.hunterWorld
		life.gw = life.gw or {}
		life.gw.history = life.gw.history or {}
		life.gw.hn = (life.gw.hn or 0) + 1
		table.insert(life.gw.history, { hn = life.gw.hn, role = "raided", won = won, kind = "raid", rank = 1 })
	end
	local closeHome = function(life: any)
		person(life, "mother", 90, 50)
		person(life, "sibling", 70, 22)
	end
	local coldHome = function(life: any)
		person(life, "mother", 30, 50)
		life.loops.bar.home = 25
	end
	local got = {}
	for i, home in { closeHome, coldHome } do
		local tag = if i == 1 then "close" else "cold"
		local life: any = day(home, 9300 + i)
		got[tag .. " licence"] = after(life, function(l) hunter(l) end)
		life.scheduled, life.history = {}, {}
		got[tag .. " gate"] = after(life, function(l) gate(l, true) end)
		life.scheduled = {}
		got[tag .. " rank"] = after(life, function(l) l.form = "hunter_d" end)
		life.scheduled = {}
		got[tag .. " loss"] = after(life, function(l) gate(l, false) end)
		life.scheduled = {}
		got[tag .. " home"] = after(life, function(l) l.flags.homeTier = 1 end)
		life.scheduled = {}
		got[tag .. " crown"] = after(life, function(l) l.flags.up_monarch = true end)
		life.scheduled = {}
		got[tag .. " again"] = after(life, function(l) l.flags.up_monarch = true end)
		life.scheduled = {}
	end
	check(got["close again"] == nil and got["cold again"] == nil, "a day comes once", tostring(got["close again"]) .. " " .. tostring(got["cold again"]))
	-- (a Gate you were asked to, that you let be, and people died there: Fallout's own record)
	for i, home in { closeHome, coldHome } do
		local life: any = day(home, 9310 + i)
		hunter(life)
		life.fam.seen.licence, life.fam.seen.rankN, life.fam.seen.gear = 20, 1, 20
		local tag = if i == 1 then "close" else "cold"
		got[tag .. " let"] = after(life, function(l)
			l.fo = { n = 1, list = { { n = 1, k = "let", age = l.age - 1, dead = 3, hurt = 5, rank = 1 } }, by = {}, streets = {} }
		end)
		life.scheduled = {}
		got[tag .. " let twice"] = after(life, function(l)
			table.insert(l.fo.list, { n = 2, k = "let", age = l.age - 1, dead = 2, hurt = 5, rank = 1 })
		end)
		life.scheduled = {}
		got[tag .. " nobody"] = if fam.worry(life, life.relations[1]) then after(life, function(l)
			table.insert(l.fo.list, { n = 3, k = "others", age = l.age - 1, dead = 0, hurt = 1, rank = 1 })
		end) else nil
		life.scheduled = {}
		got[tag .. " ran"] = after(life, function(l)
			table.insert(l.fo.list, { n = 4, k = "ran", age = l.age - 1, dead = 2, hurt = 1, rank = 1 })
		end)
	end
	check(got["close let"] == "fyb_paper" and got["cold let"] == "fyb_paper_alone", "people died at a Gate you let be: somebody sits on the paper, or nobody does", tostring(got["close let"]) .. " " .. tostring(got["cold let"]))
	check(got["close let twice"] == nil and got["close nobody"] == nil and got["close ran"] == "fyb_loss", "that comes once; the one you ran from is another day", tostring(got["close ran"]))
	for _, d in { "licence", "gate", "rank", "loss", "home", "crown" } do
		local a, b = got["close " .. d], got["cold " .. d]
		check(a and b and a ~= b and META[a].day == d and META[b].day == d, "the day of " .. d .. ": one card for a close home, another for a cold one", tostring(a) .. " " .. tostring(b))
	end
end

-- ── 5a. a year that is full ──
print("5a. a full year")
do
	-- (LifeStory.direct: a year holds three cards. An everyday card about home waits three years at most, a
	-- farewell not one, and what has begun is told however long it takes)
	local life = V.startLife(ctx, V.newProfile("Doe"), 9341)
	life.age, life.pending = 30, nil
	local function year(id: string, waited: number, told: string?): string
		life.history = if told then { [told] = 25 } else {}
		life.queue, life.scheduled = { "aw_rankday_B", "aw_rankday_C", "aw_rankday_D", id }, {}
		life.ls.wait = { [id] = waited }
		pack.lifeStory.direct(sim, life)
		if table.find(life.queue, id) then
			return "now"
		end
		for _, x in life.scheduled do
			if x.event == id then
				return "later"
			end
		end
		return "gone"
	end
	require("./loader").require(ctx.root.Engine.Focus).build(sim)
	check(year("fy_boxes", 2) == "later" and year("fy_boxes", 3) == "gone", "an everyday card waits three years at most", year("fy_boxes", 2) .. " " .. year("fy_boxes", 3))
	check(year("fyl_last_yard", 0) == "now" and year("fyb_crown", 0) == "now", "a farewell and a big day don't wait at all", year("fyl_last_yard", 0) .. " " .. year("fyb_crown", 0))
	-- (a card of a long story that this life could have now, and another card of the same story)
	local ix, Conditions = sim.focusIndex, require("./loader").require(ctx.root.Engine.Conditions)
	local part, before = nil, nil
	for _, e in pack.events do
		local t = ix.threadOf[e.id]
		if part == nil and t and string.sub(e.id, 1, 4) == "arc_" and e.weight == 0 and (e.when == nil or Conditions.check(e.when, life, pack, { noChance = true })) then
			for id, o in ix.threadOf do
				if o == t and id ~= e.id then
					part, before = e.id, id
				end
			end
		end
	end
	check(part and year(part, 5) == "gone" and year(part, 4) == "later" and year(part, 9, before) == "later", "what has begun is told however long it takes, what hasn't in five years goes", part and part .. ": " .. year(part, 5) .. " " .. year(part, 4) .. " " .. year(part, 9, before))
end

-- ── 5b. nobody stays close by itself ──
print("5b. years without a visit")
do
	-- (what the years do to a bond is Bonds.wear; what that does to a home, and that it's said, is ours)
	local life = grown(9350, 20)
	hunter(life, 2)
	local mum = person(life, "mother", 80, 45)
	local bro = person(life, "sibling", 74, 22)
	local gran = person(life, "grandparent", 80, 70)
	fam.join(life)
	gran.fy.live = true
	fam.state(life).last = 99 -- (no cards: only the years)
	local said, at = {}, {}
	local function year(age: number)
		life.age = age
		local rep = report()
		pack.bonds.year(sim, life, rep)
		fam.year(sim, life, rep)
		at[age] = mum.bond
		for _, e in rep.entries do
			table.insert(said, tostring(e.text))
		end
		life.scheduled, life.queue, life.pending = {}, {}, nil
	end
	for age = 20, 42 do
		year(age)
	end
	check(at[22] == 80 and at[24] < 80 and at[24] >= 74, "two years are nothing; after that it cools a little every year, not twice", at[22] .. " " .. at[24])
	check(at[42] >= 30 and bro.bond >= 30, "it never cools to nothing by itself", at[42])
	check(gran.bond >= 80, "somebody who lives with you is seen every day", gran.bond)
	gran.alive, gran.fy.gone = false, 40
	for age = 43, 45 do
		year(age)
	end
	local all = table.concat(said, " | ")
	local _, times = string.gsub(all, "Nobody from home rings", "")
	check(fam.mood(life) == "cold" and times == 1, "and the day their help stops, it says so, once", fam.mood(life) .. " " .. times .. ": " .. all)
	year(46)
	check(fam.rest(life) == 0 and fam.voice(life) == nil and fam.alone(life), "no help from home then, and the other road: on your own")
	local _, need = fam.worry(life, bro)
	check(type(need) == "string", "the page says what would help", need)
	mum.bond, mum.fy.at = 70, 46
	said = {}
	year(47)
	check(string.find(table.concat(said, " | "), "not cold there any more", 1, true) ~= nil and not fam.alone(life), "and when it turns back, that's said too", table.concat(said, " | "))
	-- a year with somebody under one roof: not the same line every year
	local Market = require("./loader").require(ctx.root.Engine.Market)
	local pair = grown(9352, 30)
	local mate = person(pair, "partner", 80, 31)
	fam.join(pair)
	local had, doubled, bare = {}, {}, 0
	for age = 30, 44 do
		pair.age, pair.sanity = age, 50
		local rep = report()
		Market.householdYear(sim, pair, rep)
		local e = rep.entries[1]
		local text = e and tostring(e.text) or ""
		bare += if string.find(text, mate.first, 1, true) and not string.find(text, "{", 1, true) then 0 else 1
		if had[text] then
			table.insert(doubled, text)
		end
		had[text] = true
	end
	check(#doubled == 0 and bare == 0, "fifteen years under one roof, fifteen things to say about them", table.concat(doubled, " / ") .. " " .. bare)
	-- nobody new at home has the name of somebody this life has yet to meet
	local shared, asked = {}, 0
	for seed = 1, 25 do
		local l = V.startLife(ctx, V.newProfile("Doe"), 9700 + seed)
		for _ = 1, 3 do
			local r = sim:addRelation(l, { kind = "grandparent", bond = 60, age = { 60, 60 } })
			for role, p in (l.vary and l.vary.people) or {} do
				asked += 1
				if p.first == r.first then
					table.insert(shared, r.first .. " (" .. role .. ")")
				end
			end
		end
	end
	check(#shared == 0 and asked > 100, "nobody at home shares a name with your teacher or your rival", table.concat(shared, ", ") .. " of " .. asked)
	-- what they're called: the name says it, and the picture says the same
	local names = pack.names.byCountry and pack.names.byCountry[life.bornCountry or ""] or pack.names
	local odd = {}
	for i = 1, math.min(#names.m, #names.f, 12) do
		for _, she in { true, false } do
			local l = grown(9360 + i, 14)
			local r = person(l, "grandparent", 70, 70)
			r.first = if she then names.f[i] else names.m[i]
			r.look = r.look or {}
			r.look.body = if she then "masculine" else "feminine"
			l.bornCountry = life.bornCountry
			fam.join(l)
			local word = fam.call(l, r)
			if (word == "Gran") ~= she or (r.look.body == "feminine") ~= she then
				table.insert(odd, word .. " " .. r.first .. " (" .. tostring(r.look.body) .. ")")
			end
		end
	end
	check(#odd == 0, "no Gran called Rhys", table.concat(odd, ", "))
end

-- ── 6. the page ──
print("6. the page")
do
	local life = grown(9400, 30)
	local v = fam.view(sim, life)
	check(v.mood == "alone" and v.standIn and #v.standIn.text > 30 and #v.standIn.grow > 30, "with nobody, it says who stands in, and what can grow")
	local whole = sim:view(life)
	check(type(whole.family) == "table" and whole.family.word == "On your own", "the page reaches the screen")
	local mum = person(life, "mother", 80, 60)
	fam.join(life)
	v = fam.view(sim, life)
	check(#v.people == 1 and v.people[1].call == "Mum" and v.people[1].id == mum.id and #v.people[1].does >= 1, "and what each of them does for you")
	life.fam.cards.fy_enough, life.fam.now, life.pending = mum.id, "fy_enough", "fy_enough"
	local card = sim:view(life).pending
	check(card and card.with and card.with.name == "Mum" and card.with.appearance ~= nil and card.thread.label == "Mum", "a card about her reaches the screen with her on it")
	life.pending = nil
	-- they go grey, on every screen, and stay who they are
	local Looks = require("./loader").require(ctx.root.Hunter.Looks)
	local function hairAt(years: number): (string, any)
		mum.age = years
		local p = sim:sceneView(life, { id = "x", title = "", scene = { other = { relId = mum.id } } }).other.appearance.person
		local look = Looks.forPerson(p.person, p.preset, p)
		return tostring(look.hairDye), look.hair
	end
	local young, cut = hairAt(40)
	local mid, cut2 = hairAt(60)
	local old, cut3 = hairAt(80)
	check(young ~= mid and (mid == "smoke" or mid == "silver") and old == "white" and cut == cut2 and cut == cut3, "the years show in their hair: " .. young .. ", " .. mid .. ", " .. old)
	mum.age = 60
	local told = nil
	for _, b in pack.guide.basics do
		told = if b.title == "Your family" then b.text else told
	end
	check(told ~= nil and #told < 260 and string.find(told, "MY FAMILY", 1, true) ~= nil, "the Guide says it once, and where to look", told)
	-- who of the family is where: for a Gate that breaks (Fallout asks this one)
	local place = life.district
	local bro, kid = person(life, "sibling", 60, 34), person(life, "child", 90, 7)
	fam.join(life)
	fam.state(life).home = place
	local function there(d: string?): string
		local out = {}
		for _, r in fam.there(life, d) do
			table.insert(out, r.kind)
		end
		return table.concat(out, " ")
	end
	check(there(place) == "child mother sibling", "who's near a Gate at home: all of them, the closest first", there(place))
	check(there("nowhere_at_all") == "", "and nobody near one somewhere else")
	bro.fy.away = true
	check(there(place) == "child mother", "who moved to the sea is safe from it", there(place))
	life.district = "another_town"
	check(there("another_town") == "child" and there(place) == "mother", "you moved: your child came with you, and your mother didn't", there("another_town") .. " / " .. there(place))
	mum.fy.live = true
	check(there("another_town") == "child mother" and there(place) == "", "she moved in with you: then she's where you are", there("another_town"))
	kid.alive = false
	check(there("another_town") == "mother", "the dead are left in peace", there("another_town"))
end

-- ── 7. what you can do with each of them ──
print("7. what you can do with each")
do
	local life = grown(9500, 30)
	hunter(life, 2)
	life.home = nil
	life.flags.homeTier = 1
	life.gw = { counts = { raids = 4 }, history = {} }
	life.money, life.actionsLeft, life.socialLeft = 500, 5, 3
	local mum = person(life, "mother", 70, 66)
	local bro = person(life, "sibling", 40, 28)
	fam.join(life)
	mum.fy.at, bro.fy.at = 30, 30
	local function open(r: any): any
		life.socialLeft = 3
		local t = {}
		for _, it in sim:interactionsFor(life, r) do
			t[it.id] = it
		end
		return t
	end
	local function act(r: any, id: string): (any, any)
		life.socialLeft = 3
		return sim:interact(life, r.id, id)
	end
	-- (goals that are done already pay out first, so the money counted below is the act's own)
	act(bro, "spend_time")
	local o = open(mum)
	check(o.fy_send and o.fy_send.cost > 0 and o.fy_eat and o.fy_live and o.fy_tell and not o.fy_doctor and not o.fy_borrow, "what's there fits how things are: no doctor for somebody who's well, no asking for money when you've got it")
	local said = {}
	for id, it in o do
		if string.sub(id, 1, 3) == "fy_" and (string.find(it.name .. (it.desc or ""), "{", 1, true)) then
			table.insert(said, id)
		end
	end
	check(#said == 0, "every word of it is filled in", table.concat(said, ", "))
	-- money sent
	local cash, bond = life.money, mum.bond
	local rep = act(mum, "fy_send")
	check(rep and life.money == cash - o.fy_send.cost and mum.bond > bond and life.fam.sent == 1, "money sent home: it costs what it said, and they know", rep and lines(rep))
	-- a meal
	rep = act(mum, "fy_eat")
	check(rep and life.fam.fed == true and open(bro).fy_eat.enabled == false, "you eat before a Gate, once: then you're full", rep and lines(rep))
	-- tell it
	mum.fy.w, mum.fy.wAt, mum.fy.wN = "told", 28, nil
	local was = mum.bond
	rep = act(mum, "fy_tell")
	check(rep and mum.fy.w ~= "told" and mum.bond >= was + 7, "telling her how it goes is what she wanted: the wish comes true", rep and lines(rep))
	-- a promise counts in Gates
	rep = act(mum, "fy_promise")
	check(rep and pack.carry.state(life).vow == "promise", "the promise goes into the Gates with you", rep and lines(rep))
	-- she moves in
	rep = act(mum, "fy_live")
	check(rep and mum.fy.live == true and not open(mum).fy_live, "she moves in, armchair and all", rep and lines(rep))
	-- ill: the page offers the doctor first
	mum.fy.s = { k = "stairs", at = life.age }
	local v = nil
	for _, p in fam.view(sim, life).people do
		if p.id == mum.id then
			v = p
		end
	end
	check(v and v.todo[1].id == "fy_doctor" and v.todo[1].cost > 0 and v.todo[2].id == "fy_sunday", "somebody who's ill: a doctor and your Sundays come first", v and v.todo[1] and v.todo[1].id)
	rep = act(mum, "fy_doctor")
	check(rep and mum.fy.s.did == "doctor" and mum.fy.s.due > life.age + 3, "the doctor buys years", rep and lines(rep))
	-- no money: they can be asked, and it costs you something else
	life.money = 0
	was = mum.bond
	check(open(mum).fy_borrow ~= nil and open(bro).fy_send ~= nil and open(bro).fy_send.enabled == false, "with nothing in your pocket you can ask, and you can't send")
	rep = act(mum, "fy_borrow")
	check(rep and life.money > 0 and mum.bond < was, "asking for money: you get it, and it sits between you", rep and lines(rep))
	-- the other road
	bro.bond = 50
	rep = act(bro, "fy_walk_out")
	check(rep and bro.bond <= 15, "walking out is a road too, and it's said what it costs", rep and lines(rep))
	-- everybody on the page has something to do, or a reason why not
	local none = {}
	for _, p in fam.view(sim, life).people do
		if #p.todo == 0 or (not p.todo[1].enabled and not p.todo[1].why) then
			table.insert(none, p.name)
		end
	end
	check(#none == 0, "nobody on the page without something to do", table.concat(none, ", "))
end

-- ── 8. sitting down at home ──
print("8. sitting down at home")
do
	local life = grown(9600, 30)
	hunter(life, 2)
	life.gw = { history = {} }
	local mum = person(life, "mother", 70, 60)
	local bro = person(life, "sibling", 60, 27)
	fam.join(life)
	mum.fy.at, bro.fy.at, mum.fy.mAt = 30, 30, nil
	local function gate(role: string, won: boolean?, outcome: string?)
		life.gw.hn = (life.gw.hn or 0) + 1
		table.insert(life.gw.history, { hn = life.gw.hn, role = role, won = won, outcome = outcome })
	end
	local function has(t: any, id: string): any
		for _, c in t.choices do
			if c.id == id then
				return c
			end
		end
		return nil
	end
	local words = {}
	local function sit(r: any): any
		local t = fam.sit(sim, life, r)
		table.insert(words, t.text)
		for _, c in t.choices do
			table.insert(words, c.label)
		end
		return t
	end
	local first = mum.bond
	local t = sit(mum)
	check(t.who == "Mum, " .. mum.first and #t.text > 20 and mum.bond == first + 3 and string.find(t.text, "You're closer.", 1, true), "you sit down, and the first time in a year brings you closer", t.text)
	gate("raided", false)
	t = sit(mum)
	check(t.why == "lost" and has(t, "tell") ~= nil and not string.find(t.text, "You're closer.", 1, true), "a Gate you lost: she's heard", t.text)
	check(sit(mum).why ~= "lost", "and says it once")
	check(sit(bro).why == "lost", "somebody else has heard too")
	gate("raided", true)
	check(sit(mum).why == "won", "the one you won is on the fridge")
	gate("declined", nil, "break_spread")
	check(sit(mum).why == "left", "the one you stayed away from is on the news")
	-- what you say back
	local b, calm = mum.bond, life.sanity
	local back = fam.sat(sim, life, mum, "tell")
	table.insert(words, back)
	check(type(back) == "string" and mum.bond == b + 3 and life.sanity >= calm, "telling it brings you closer", back)
	fam.sat(sim, life, mum, "tell")
	check(mum.bond == b + 3, "once a year, and not each time you sit down", mum.bond)
	local plain = pack.bonds.gate(life).guardPts or 0
	check(has(sit(mum), "eat") ~= nil, "there's food")
	table.insert(words, fam.sat(sim, life, mum, "eat"))
	check(life.fam.fed == true and math.abs((pack.bonds.gate(life).guardPts or 0) - plain - 0.04) < 0.001 and has(sit(mum), "eat") == nil, "a meal counts in the next Gate, and one is enough")
	-- cold, ill, and nothing at all
	bro.bond = 20
	t = sit(bro)
	table.insert(words, fam.sat(sim, life, bro, "sorry"))
	check(t.why == "cold" and has(t, "sorry") ~= nil and bro.bond > 20, "a cold one: you can say sorry", t.text)
	mum.fy.s = { k = "stairs", at = 30 }
	t = sit(mum)
	table.insert(words, fam.sat(sim, life, mum, "ask"))
	check(t.why == "ill" and has(t, "ask") ~= nil, "you notice when somebody's ill", t.text)
	mum.fy.s = nil
	life.scheduled = {}
	for _ = 1, 6 do
		sit(mum)
		sit(bro)
	end
	local open, long = {}, 0
	for _, w in words do
		if string.find(w, "{", 1, true) then
			table.insert(open, w)
		end
		long = math.max(long, utf8.len(w) or 0)
	end
	check(#open == 0, "no word left open", table.concat(open, " / "))
	check(long <= 280, "short enough to read standing up", long)
	-- who's in: somebody who came to live with you is, somebody who moved away isn't
	life.age = 40
	mum.fy.live = true
	bro.fy.live, bro.fy.away = true, 38
	local inn = {}
	for _, x in pack.lifeLoops.homePeople(life) do
		inn[x.id] = true
	end
	check(inn[mum.id] and not inn[bro.id], "who lives with you is at home, who moved away isn't")
end

-- ── 9. the next life ──
print("9. the next life")
do
	-- an heir: a Hunter's daughter, twelve, with an uncle and a gran
	local life = grown(9700, 44)
	life.last = "Doe"
	hunter(life, 5)
	life.gw = { counts = { raids = 40 }, history = {} }
	life.loops.bar.name = 60
	local gran = person(life, "mother", 80, 70)
	local bro = person(life, "sibling", 75, 41)
	local kid = person(life, "child", 70, 12)
	local small = person(life, "child", 60, 9)
	fam.join(life)
	small.fy.h = "eyes"
	life.fam.keep = { { k = "flask", who = "Gran", at = 30 } }
	life.alive = false
	local heir, rep = sim:newLifeFromHeir(life, kid.id, 77)
	local kinds = {}
	for _, r in heir.relations do
		kinds[r.kind] = r
	end
	check(kinds.sibling and kinds.sibling.fy.h == "eyes", "your brothers and sisters are who they were")
	check(kinds.grandparent and kinds.grandparent.first == gran.first and kinds.grandparent.fy.h == gran.fy.h, "your parent's mother is your gran")
	check(kinds.guardian and kinds.guardian.first == bro.first and kinds.guardian.fy.live == true and string.find(lines(rep), "one suitcase", 1, true) ~= nil, "too young to be alone: an uncle comes with one suitcase", lines(rep))
	local g = pack.bonds.gate(heir)
	check(#heir.fam.keep == 2 and (g.mana or 0) >= 0.04 and fam.sum(heir, "training") >= 0.04 and string.find(lines(rep), "The Dented Flask", 1, true) ~= nil, "what was left goes on, and so does the old licence", lines(rep))
	check(heir.loops.bar.name > pack.lifeLoops.join(sim, grown(9799, 12)).bar.name + 5, "people know the name", heir.loops.bar.name)
	local v = fam.view(sim, heir)
	check(v.before and v.before.name == "Hana Doe" and #v.before.text > 20 and #v.keep == 2, "the page knows who came before you", v.before and v.before.text)
	-- the story comes round, a little wrong
	local told = nil
	for _ = 1, 8 do
		heir.age += 1
		heir.pending, heir.queue, heir.scheduled = nil, {}, {}
		fam.year(sim, heir, report())
		for _, x in heir.scheduled do
			if x.event == "fy_told_wrong" then
				told = heir.age
				heir.pending = x.event
				local ev = sim.eventsById[x.event]
				local text = sim:render(heir, ev.text)
				check(string.find(text, "Hana", 1, true) and string.find(text, "an A on the licence", 1, true) and not string.find(text, "{", 1, true), "it's told about you, and it's about you", text)
			end
		end
		if told then
			break
		end
	end
	check(told ~= nil, "within a few years", told)
	-- another life: one thing of the last one turns up
	local function after(last: string): (any, string?)
		local data = V.newProfile(last)
		pack.legacy.onLifeEnd(sim, life, data)
		local nxt = V.startLife(ctx, data, 9701)
		nxt.last = last
		nxt.fam = nil
		pack.legacy.onLifeStart(sim, nxt, data, report())
		return nxt, data.famLeft and data.famLeft.first
	end
	local same, first = after("Doe")
	check(first == "Hana" and same.fam.left and same.fam.left.k == "flask", "a new life gets one of the last one's things", first)
	same.age = 9
	same.relations = {}
	local pa = person(same, "father", 70, 40)
	fam.join(same)
	check(fam.fits(same, META.fy_attic, pa) and not fam.fits(same, META.fy_market_box, nil), "the same name: in the attic")
	-- (the last lives had that card: it doesn't come again, and the thing does all the same)
	same.stale = { fy_attic = true }
	local kept = #same.fam.keep
	local rep = report()
	fam.year(sim, same, rep)
	local said = ""
	for _, e in rep.entries do
		said ..= tostring(e.text) .. " | "
	end
	local waits = false
	for _, x in same.scheduled do
		waits = waits or x.event == "fy_attic"
	end
	check(not waits and #same.fam.keep == kept + 1 and string.find(said, "good suitcase again", 1, true) ~= nil, "a card the last lives had doesn't come again: the box is a line", said)
	same.stale = nil
	local other = after("Moon")
	other.age = 20
	check(not fam.fits(other, META.fy_attic, pa) and fam.fits(other, META.fy_market_box, nil), "another name: on a market stall")
	other.pending, other.queue, other.scheduled, other.money = "fy_market_box", {}, {}, 500
	other.fam.now = "fy_market_box"
	local text = sim:render(other, sim.eventsById.fy_market_box.text)
	local r3 = sim:choose(other, 1)
	check(string.find(text, "Hana Doe", 1, true) and r3 and #other.fam.keep == 1 and (pack.bonds.gate(other).mana or 0) >= 0.04, "and it's yours if you pay the man", text)
end

-- ── 10. read aloud ──
print("10. read aloud: what a whole life sounded wrong with")
do
	-- (one word for one thing: "The Work Gloves is yours now")
	local many = {}
	for k, d in fam.DATA.KEEPS do
		if string.sub(d.name, -1) == "s" then
			table.insert(many, d.name)
		end
	end
	check(#many == 0, "every keepsake is one thing", table.concat(many, ", "))

	-- a cold home with somebody in it isn't an empty one
	local life = grown(9701, 40)
	hunter(life, 2)
	local mate = person(life, "partner", 40, 41)
	fam.join(life)
	check(fam.mood(life) == "cold" and fam.housemate(life) == mate, "somebody lives with you, and it's cold")
	local cooked, asked = fam.fits(life, META.fy_new_year, nil), fam.fits(life, META.fy_half_year, nil)
	mate.alive = false
	local bro = person(life, "sibling", 40, 38)
	fam.join(life)
	check(not cooked and not asked and fam.fits(life, META.fy_new_year, nil) and fam.fits(life, META.fy_half_year, nil), "'cooked for one', 'nobody to ask': only when nobody else has a key")
	table.clear(life.relations)
	life.age = 70
	local r = report()
	fam.apply(sim, life, { id = "fy_new_year" }, { take = "who runs the night shift" }, r)
	local n = life.relations[1]
	check(n and n.age <= 62, "whoever is as good as family at seventy isn't ninety", n and n.age or lines(r))

	-- going cold: said once, and not in the year of a loss; and warm again only after that
	local function years(seed: number, live: boolean, loss: boolean?): (string, string, string)
		local l = grown(seed, 40)
		l.fam = nil
		local mum = person(l, "mother", 90, 66)
		local o = person(l, if live then "partner" else "sibling", 40, 40)
		fam.join(l)
		fam.state(l).last = 99
		fam.year(sim, l, report())
		mum.alive, mum.fy.gone = false, if loss then 40 else 20
		local out = {}
		for i, bond in { 40, 40, 70 } do
			l.age, o.bond = 40 + i, bond
			local rep = report()
			fam.year(sim, l, rep)
			out[i] = lines(rep)
		end
		return out[1], out[2], out[3]
	end
	local a1, a2, a3 = years(9702, false)
	check(string.find(a1, "Nobody from home rings on Sundays", 1, true) and not string.find(a2, "Sunday", 1, true) and string.find(a3, "Somebody from home rang on Sunday", 1, true), "it goes cold, and warm again, each said once", a1 .. " || " .. a2 .. " || " .. a3)
	local c1, c2, c3 = years(9706, false, true)
	check(not string.find(c1, "home", 1, true) and string.find(c2, "on your own now, with no help from home", 1, true) and not string.find(c2, "Sunday", 1, true) and string.find(c3, "Somebody from home rang on Sunday", 1, true), "after a loss it's said a year later, in one line", c1 .. " || " .. c2 .. " || " .. c3)
	local b1, b2, b3 = years(9703, true)
	check(not string.find(b1 .. b2 .. b3, "Sunday", 1, true) and string.find(b1, "nine words a day", 1, true) and string.find(b2, "live round each other", 1, true) and string.find(b3, "the kettle on for two", 1, true), "with somebody in the next room nobody rings", b1 .. " || " .. b2 .. " || " .. b3)

	-- the year's line about whoever is close: no parcel from the next room, and Mum is Mum
	local home = grown(9704, 9)
	local mum = person(home, "mother", 90, 38)
	fam.join(home)
	local said = {}
	for i = 1, 40 do
		home.age = 9
		if home.ws then
			home.ws.bondAt = -99
		end
		local rep = report()
		pack.worldStory.year(sim, home, rep)
		for _, e in rep.entries do
			if string.find(tostring(e.text), "Mum", 1, true) or string.find(tostring(e.text), mum.first, 1, true) then
				table.insert(said, tostring(e.text))
			end
		end
	end
	local all = table.concat(said, " / ")
	check(#said >= 5 and not string.find(all, "parcel", 1, true) and not string.find(all, " rang ", 1, true) and not string.find(all, mum.first, 1, true), "at home nobody posts you a parcel", all)

	-- somebody you've known all your life; and a later part of a family story says who it's about
	mum.metAt, mum.bond, mum.bnTop = 0, 96, 1
	local rep = report()
	pack.bonds.check(sim, home, rep)
	check(string.find(lines(rep), "You and Mum are bound for life", 1, true) ~= nil, "'You and Mum'", lines(rep))
	home.ls = home.ls or {}
	home.ls.kin, home.ls.kinLine, home.ls.stand, home.ls.cast = mum.id, "band", nil, nil
	local text = sim:render(home, sim.eventsById.lsk_band_3a.text)
	check(string.find(text, "Your mum " .. mum.first .. "'s song", 1, true) ~= nil, "'Your mum " .. mum.first .. "'s song'", text)
	local extra = {}
	sim:relationDied(home, mum, extra)
	check(string.find(extra[1].text, "Your mum " .. mum.first .. " died at", 1, true) == 1, "and not 'your sibling', like a form", extra[1].text)

	-- nobody of sixty is met as a classmate
	local old = grown(9705, 69)
	old.year = 62
	local kids = {}
	for _ = 1, 260 do
		old.relations = {}
		require("./loader").require(ctx.root.Engine.Party).rosterMeet(sim, old, report())
		for _, x in old.relations do
			for _, d in pack.roster do
				if d.id == x.roster and d.metBy then
					table.insert(kids, d.first)
				end
			end
		end
		for k in old.flags do
			if string.sub(k, 1, 8) == "met_npc_" then
				old.flags[k] = nil
			end
		end
	end
	check(#kids == 0, "nobody of sixty is met as a classmate", table.concat(kids, ", "))

	-- the kidnapping can come years after it was dealt: whoever's been taken is alive
	local case = grown(9707, 39)
	local dad = person(case, "father", 80, 68)
	local sis = person(case, "sibling", 60, 34)
	fam.join(case)
	case.ws = case.ws or {}
	case.ws.missing, case.ws.missingName = dad.id, dad.first
	local META_EMPTY = sim.eventsById.ws_case_empty
	local before = sim:render(case, META_EMPTY.text)
	dad.alive = false
	local after = sim:render(case, META_EMPTY.text)
	check(string.find(before, dad.first, 1, true) and not string.find(after, dad.first, 1, true) and string.find(after, sis.first, 1, true), "nobody is kidnapped two years after they died", after)
	sis.alive = false
	check(pack.worldStory.fits(case, "ws_case_empty") == false, "and with nobody left, nobody is")

	-- a year on: "your dad Daisuke", and not "your sibling"
	case.ws.lost = dad.id
	local mourn = sim:render(case, sim.eventsById.ws_fam_mourn.text)
	check(string.find(mourn, "since your dad " .. dad.first .. " died.", 1, true) ~= nil and not string.find(mourn, "Your father", 1, true), "the empty chair says whose it is", mourn)
	local turn = sim:render(case, sim.eventsById.ws_fam_mourn_2.text)
	check(string.find(turn, "A year since Dad.", 1, true) ~= nil and string.find(turn, "your dad would have told", 1, true) ~= nil, "and so does the loud kitchen", turn)

	-- what somebody does for you, told years later: Dad, and only once
	local door = grown(9708, 30)
	local pa = person(door, "father", 80, 58)
	fam.join(door)
	door.ls = door.ls or {}
	door.ls.kin, door.ls.kinLine, door.ls.stand, door.ls.cast = pa.id, "band", nil, nil
	local d = pack.ways.open(sim, door, { k = "person", role = "kin", name = "{lsKin}", line = "{lsKin} comes when you ask.", why = "you said out loud that you wanted {lsKin} there" })
	check(d and d.name == "Dad" and d.line == "Dad comes when you ask." and pack.ways.because(d) == "Because you said out loud that you wanted Dad there.", "'Dad comes when you ask'", d and (d.name .. ": " .. d.line))
	local mine = pack.memory.add(sim, door, { k = "kind", rel = pa.id, what = "who knows you well", where = "home" })
	check(mine and mine.who == "Dad", "and Dad's at the tape, not " .. pa.first, mine and mine.who)

	-- (whoever ran from a Gate hasn't cleared one)
	local Opening = require("./loader").require(ctx.root.Games.BitLeveling.Opening)
	door.jr = nil
	door.gw = { history = { { kind = "break", won = true, role = "ran" }, { kind = "break", won = true, role = "watched" } } }
	local ran = Opening.gatesCleared(door)
	table.insert(door.gw.history, { kind = "raid", won = true, role = "raided" })
	check(ran == 0 and Opening.gatesCleared(door) == 1, "running away clears no Gate", ran .. ", " .. Opening.gatesCleared(door))
	-- (the first Gate you go into can be one in the street. Keeping people moving isn't going in)
	for role, first in { entered = true, helped = false } do
		local l = grown(9709, 19)
		hunter(l, 1)
		person(l, "mother", 80, 45)
		fam.join(l)
		fam.state(l).seen.gate = nil
		l.gw = l.gw or {}
		l.gw.history = { { hn = 999, kind = "city", role = role, won = true } }
		fam.year(sim, l, report())
		check((fam.state(l).seen.gate ~= nil) == first, "a street Gate, " .. role .. ": " .. (if first then "that was your first" else "not your first yet"))
	end
end

print(if fails == 0 then "\nFAMILY: all good" else string.format("\nFAMILY: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
