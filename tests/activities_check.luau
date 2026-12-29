--[[
	THE DO TAB, YEAR BY YEAR (BitLeveling: Games/BitLeveling/Activities*.luau, their cards in
	Events/Act_*.luau, the people list's time together in Interactions.luau).
		lune run tests/activities_check [lives, default 24]
	  1. the catalog: every activity sits under one of the ten headings and has an icon; counts
	     by heading and by age band; short words (names of five words or less, descriptions
	     of twelve or less, a log of one sentence)
	  2. the cards: every card an activity opens (or schedules) exists and only ever opens that
	     way (weight 0); so does every card those cards open
	  3. reachability: every activity, set up at its own age and conditions, is there and can
	     be done; every choice of every card it opens can be taken without an error; and the
	     card it promises does open
	  4. people: every new way of spending time with someone can be done with someone it's
	     for; every scene "Spend the day together" can open comes up for its people
	  5. lives: headless lives from birth to old age (ordinary ones, and Hunters), doing what
	     the DO tab and the people list offer at random: none errors, the stats stay in their
	     range, and from 12 to 70 the DO tab always offers something (5 or more) and stays short (26 at most)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local Rng = Engine.Rng
local Conditions = Engine.Conditions
local sim = Engine.new(pack)
local LIVES = tonumber(process.args[1]) or 24

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
		if detail and detail ~= "" then
			print("        " .. detail)
		end
	end
end
local function asList(v: any): { any }
	if v == nil then
		return {}
	end
	return if type(v) == "table" then v else { v }
end
local function words(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end
-- a sentence ends inside the line (". A", "! The", "? Why"), quotes aside
local function sentences(s: string): number
	local plain = string.gsub(s, "['\"]", "")
	local n = 1
	for _ in string.gmatch(plain, "[%.!%?] %u") do
		n += 1
	end
	return n
end

local CATS = pack.activityCategories
local HEADINGS = {}
for _, c in CATS.order do
	HEADINGS[c] = true
end
local function isSkill(act: any): boolean
	return string.sub(act.id, 1, 6) == "learn_" or string.sub(act.id, 1, 4) == "mon_"
end

-- ══ 1. THE CATALOG ═══════════════════════════════════════════════════════════════════════
print("1. the catalog")
local BANDS = { { 12, 14 }, { 15, 17 }, { 18, 24 }, { 25, 34 }, { 35, 49 }, { 50, 64 }, { 65, 80 } }
do
	local byCat, bad, icons, long = {}, {}, {}, {}
	for _, act in pack.activities do
		if not HEADINGS[act.category or ""] then
			table.insert(bad, act.id .. " (" .. tostring(act.category) .. ")")
		end
		byCat[act.category or "?"] = (byCat[act.category or "?"] or 0) + 1
		if type(act.icon) ~= "string" or act.icon == "" then
			table.insert(icons, act.id)
		end
		if not isSkill(act) then
			if words(act.name) > 5 or #act.name > 32 then
				table.insert(long, act.id .. " name: " .. act.name)
			end
			if act.desc and words(act.desc) > 12 then
				table.insert(long, act.id .. " desc: " .. act.desc)
			end
			for _, r in { act.result, act.win, act.lose } do
				for _, line in asList(r and r.log) do
					if sentences(line) > 1 or words(line) > 22 then
						table.insert(long, act.id .. " log: " .. line)
					end
				end
			end
		end
	end
	local row = {}
	for _, c in CATS.order do
		table.insert(row, string.format("%s %d", c, byCat[c] or 0))
	end
	print("    by heading: " .. table.concat(row, ", ") .. string.format(" (%d in all)", #pack.activities))
	local band = {}
	for _, b in BANDS do
		local n = 0
		for _, act in pack.activities do
			if (act.minAge or 0) <= b[2] and (act.maxAge or 999) >= b[1] then
				n += 1
			end
		end
		table.insert(band, string.format("%d-%d: %d", b[1], b[2], n))
	end
	print("    open to each age band (before conditions): " .. table.concat(band, ", "))
	check(#bad == 0, "every activity sits under one of the ten headings", table.concat(bad, ", "))
	check(#icons == 0, "every activity has an icon", table.concat(icons, ", "))
	check(#long == 0, "short words: names of five words or less, descriptions of twelve, logs of one sentence", table.concat(long, " | "))
end

-- ══ 2. THE CARDS ═════════════════════════════════════════════════════════════════════════
print("2. the cards")
local byId = sim.eventsById
local opened: { [string]: string } = {} -- card id -> the activity that opens it
do
	local missing, rolls = {}, {}
	local function targets(r: any, out: { string })
		if type(r) ~= "table" then
			return
		end
		if r.trigger then
			table.insert(out, r.trigger)
		end
		for _, s in (if r.schedule and r.schedule.event then { r.schedule } else r.schedule or {}) do
			table.insert(out, s.event)
		end
	end
	local queue = {}
	for _, act in pack.activities do
		local out = {}
		targets(act.result, out)
		targets(act.win, out)
		targets(act.lose, out)
		for _, id in out do
			if opened[id] == nil then
				opened[id] = act.id
				table.insert(queue, id)
			end
		end
	end
	local seen = {}
	while #queue > 0 do
		local id = table.remove(queue)
		if not seen[id] then
			seen[id] = true
			local e = byId[id]
			if not e then
				table.insert(missing, id .. " (from " .. tostring(opened[id]) .. ")")
			else
				if (e.weight or 10) > 0 and not (e.always and e.once) then
					table.insert(rolls, id)
				end
				local out = {}
				targets(e.result, out)
				for _, c in e.choices or {} do
					targets(c.result, out)
					targets(c.win, out)
					targets(c.lose, out)
				end
				for _, nid in out do
					opened[nid] = opened[nid] or opened[id]
					table.insert(queue, nid)
				end
			end
		end
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	print(string.format("    %d cards opened from the DO tab", n))
	check(#missing == 0, "every card an activity opens or schedules exists", table.concat(missing, ", "))
	check(#rolls == 0, "and only ever opens that way (weight 0)", table.concat(rolls, ", "))
end

-- ══ 3. REACHABILITY ══════════════════════════════════════════════════════════════════════
print("3. reachability")
local HUNTER_FORMS = { hunter_e = true, hunter_d = true, hunter_c = true, hunter_b = true, hunter_a = true, hunter_s = true }
local function fight(life: any)
	local guard = 0
	while life.alive and (life.battle or life.run) and guard < 8 do
		guard += 1
		Loader.finishRun(sim, life)
		local g2 = 0
		while life.alive and life.battle and g2 < 120 do
			g2 += 1
			local v = sim:battleView(life)
			local me
			for _, x in (v and v.fighters) or {} do
				if x.me then
					me = x
				end
			end
			local action = "push"
			if me and v.checkpoint and v.checkpoint.reason == "hurt" then
				if (me.recovers or 0) > 0 then
					action = "recover"
				elseif me.hp < me.maxHp * 0.3 then
					action = "flee"
				end
			end
			if not sim:battleAct(life, action, nil) and life.battle then
				sim:battleAct(life, "flee", nil)
			end
		end
		if life.battle then
			Loader.finishBattle(sim, life)
		end
	end
	-- a sparring round in turns (the practice hall's instructor, acx_spar): fight it out, and
	-- yield if it drags. A life left mid-duel can't age: it stood still at that age for the
	-- rest of the run and pulled that year's average down (as in variety_lib)
	if life.alive and life.duel and life.duel.npc then
		local rounds = 0
		while life.alive and life.duel and life.duel.npc and rounds < 40 do
			rounds += 1
			if not sim:sparAct(life, if rounds % 4 == 0 then "guard" else "attack", { timing = { hit = 0.7, guard = 0.7 } }) then
				break
			end
		end
		if life.duel and life.duel.npc and not sim:sparAct(life, "yield") then
			life.duel = nil
		end
	end
end
-- answer whatever is waiting: the first card with `first` (a choice index), the rest at random
local cardsSeen: { [string]: number } = {}
local function answer(life: any, first: number?)
	local guard = 0
	while life.alive and life.pending and guard < 40 do
		guard += 1
		local ev = byId[life.pending]
		cardsSeen[life.pending] = (cardsSeen[life.pending] or 0) + 1
		local open = {}
		for i, c in (ev and ev.choices) or {} do
			if Conditions.check(c.requires, life, pack, { noChance = true }) then
				table.insert(open, i)
			end
		end
		if #open == 0 then
			life.pending = nil
			break
		end
		local pick = open[Rng.int(life, 1, #open)]
		if first and guard == 1 and table.find(open, first) then
			pick = first
		end
		-- (an awakening is registered: the rest of the life is a Hunter's)
		if string.sub(ev.id, 1, 3) == "aw_" then
			pick = open[1]
		end
		sim:choose(life, pick, nil)
		fight(life)
	end
end
local function freshLife(seed: number, district: string?): any
	local life = sim:newLife({ seed = seed, birthEra = "first_gen", district = district or "seoul_guro", difficulty = "normal" })
	life.pending = nil
	life.queue = {}
	return life
end
-- set a life up for one activity: its age, its year, where it lives, its job, its flags, the
-- people it needs, its stats and the money it costs
local function satisfy(life: any, act: any)
	local w = act.when or {}
	if act.plan == "pay" then
		pack.lifeLoops.join(sim, life).debt = 50 -- (there is something to pay)
	end
	local lo = math.max(act.minAge or 0, w.minAge or 0, 12)
	local hi = math.min(act.maxAge or 999, w.maxAge or 999)
	life.age = if lo <= hi then lo else math.max(act.minAge or 0, w.minAge or 0)
	if w.minYear and life.year < w.minYear then
		life.year = w.minYear
	end
	if w.maxYear and life.year > w.maxYear then
		life.year = w.maxYear
	end
	if w.district then
		life.district = asList(w.district)[1]
	end
	if w.side then
		life.side = asList(w.side)[1]
	end
	-- moving house: up from the far side, down from the near one
	if act.move == "charter" then
		life.side = pack.sides.order[#pack.sides.order]
	elseif act.move == "gutters" then
		life.side = pack.sides.order[1]
	end
	if w.form then
		local form = asList(w.form)[1]
		life.form = form
		if HUNTER_FORMS[form] then
			life.flags.aw_done = true
			life.flags.class_fighter = true
			life.age = math.max(life.age, 16)
		end
	end
	if w.career ~= nil then
		local list = asList(w.career)
		if not table.find(list, "none") then
			sim:setCareer(life, list[1], {})
		end
	elseif w.anyCareer then
		for _, id in pack.careers.order do
			sim:setCareer(life, id, {})
			if life.career then
				break
			end
		end
	end
	if w.minRank and life.career then
		life.career.rank = w.minRank
	end
	for _, f in w.flags or {} do
		life.flags[f] = true
	end
	for _, f in w.notFlags or {} do
		life.flags[f] = nil
	end
	for key, n in w.min or {} do
		if key == "money" then
			life.money = math.max(life.money, n)
		elseif life.stats[key] then
			life.stats[key] = math.max(life.stats[key], n)
		end
	end
	for key, n in w.max or {} do
		if life.stats[key] then
			life.stats[key] = math.min(life.stats[key], n)
		end
	end
	for _, t in asList(w.trait) do
		life.traits = life.traits or {}
		table.insert(life.traits, t)
		break
	end
	if w.noRelation then
		for _, rel in life.relations do
			if table.find(asList(w.noRelation), rel.kind) then
				rel.alive = false
			end
		end
	end
	if w.hasRelation and not Conditions.hasLivingRelation(life, asList(w.hasRelation)) then
		local kind = asList(w.hasRelation)[1]
		local age = if kind == "grandparent" then { life.age + 50, life.age + 55 } elseif kind == "mother" or kind == "father" then { life.age + 26, life.age + 30 } elseif kind == "child" then { 6, 8 } else { life.age, life.age + 2 }
		sim:addRelation(life, { kind = kind, bond = 60, age = age })
	end
	life.money = math.max(life.money, (sim:activityCost(life, act) or 0) + 20)
	life.actionsLeft, life.socialLeft = 4, 3
	life.pending = nil
	life.queue = {}
end
local reach = { ok = 0, bad = {}, errors = {}, noCard = {}, runs = 0 }
local seedN = 0
for _, act in pack.activities do
	local w = act.when or {}
	-- one run for every choice of the card it opens (the first card's choice is picked)
	local trigger = act.result and act.result.trigger
	local card = trigger and byId[trigger]
	local picks = if card and card.choices then #card.choices else 1
	for pick = 1, picks do
		seedN += 1
		local life = freshLife(5000 + seedN * 31, if w.district then asList(w.district)[1] else nil)
		satisfy(life, act)
		local visible, enabled, why = sim:activityState(life, act)
		if not (visible and enabled) then
			if pick == 1 then
				table.insert(reach.bad, act.id .. " (" .. tostring(why or "hidden") .. ")")
			end
			break
		end
		if act.shop or act.market then
			reach.ok += 1
			break
		end
		local arg = nil
		if act.move == "district" then
			for _, d in pack.districts.order do
				if d ~= life.district then
					arg = d
					break
				end
			end
		end
		local okRun, err = pcall(function()
			local rep, whyNot = sim:doActivity(life, act.id, arg)
			if not rep then
				error("didn't run: " .. tostring(whyNot))
			end
			reach.runs += 1
			-- (a scene may come as one of its other tellings, Variety.luau's retell: <id>_r<n>)
			local pending = tostring(life.pending)
			if trigger and pending ~= trigger and not string.match(pending, "^" .. trigger .. "_r%d+$") and life.alive then
				table.insert(reach.noCard, act.id .. " -> " .. trigger .. " (pending " .. tostring(life.pending) .. ")")
			end
			fight(life)
			answer(life, pick)
			fight(life)
		end)
		if not okRun then
			table.insert(reach.errors, act.id .. " choice " .. pick .. ": " .. tostring(err))
		elseif pick == 1 then
			reach.ok += 1
		end
	end
end
print(string.format("    %d activities set up and done (%d runs, every choice of every card they open)", reach.ok, reach.runs))
check(#reach.bad == 0, "every activity is there, and can be done, at its own age and conditions", table.concat(reach.bad, ", "))
check(#reach.errors == 0, "none of them errors, whatever is chosen on their cards", table.concat(reach.errors, " | "))
check(#reach.noCard == 0, "every card an activity promises opens", table.concat(reach.noCard, ", "))

-- ══ 4. PEOPLE ════════════════════════════════════════════════════════════════════════════
print("4. people")
do
	local NEW = {}
	for _, id in pack.interactions.order do
		local def = pack.interactions[id]
		if (def.sort or 0) >= 7 then
			table.insert(NEW, id)
		end
	end
	table.sort(NEW, function(a, b)
		return pack.interactions[a].sort < pack.interactions[b].sort
	end)
	local bad, errors = {}, {}
	for i, id in NEW do
		local def = pack.interactions[id]
		local kind = (def.kinds and def.kinds[1]) or "friend"
		local life = freshLife(9000 + i * 17)
		life.age = math.max(def.minAge or 0, 16)
		if def.when then
			satisfy(life, { id = id, when = def.when, minAge = life.age })
			life.age = math.max(life.age, def.minAge or 0)
		end
		local relAge = math.max(def.relMinAge or 0, math.min(def.relMaxAge or 999, if kind == "grandparent" then life.age + 50 elseif kind == "mother" or kind == "father" then life.age + 28 elseif kind == "child" then 7 else life.age))
		local rel = sim:addRelation(life, { kind = kind, bond = if def.maxBond then def.maxBond - 5 else math.max(60, def.minBond or 0), age = { relAge, relAge } })
		life.money = math.max(life.money, 20)
		life.actionsLeft, life.socialLeft = 4, 3
		local visible, enabled, why = sim:interactionState(life, rel, id)
		if not (visible and enabled) then
			table.insert(bad, id .. " with a " .. kind .. " (" .. tostring(why or "hidden") .. ")")
		else
			local okRun, err = pcall(function()
				sim:interact(life, rel.id, id)
				fight(life)
				answer(life, nil)
			end)
			if not okRun then
				table.insert(errors, id .. ": " .. tostring(err))
			end
		end
	end
	print(string.format("    %d new ways to spend time with someone", #NEW))
	check(#bad == 0, "every one can be done with someone it's for", table.concat(bad, ", "))
	check(#errors == 0, "and none errors", table.concat(errors, " | "))

	-- the scenes: "Spend the day together" with each kind of person, until every scene for them
	-- has come up
	local scenes, unseen = {}, {}
	for _, e in pack.events do
		if type(e.social) == "table" then
			table.insert(scenes, e)
		end
	end
	local sceneErrors = {}
	for i, e in scenes do
		local s = e.social
		local kind = (s.kinds and s.kinds[1]) or "friend"
		local life = freshLife(12000 + i * 13)
		life.age = math.max(s.minAge or 0, 18)
		local relAge = math.max(s.relMinAge or 0, math.min(s.relMaxAge or 999, if kind == "grandparent" then 70 elseif kind == "mother" or kind == "father" then 46 elseif kind == "child" then 8 else 18))
		local rel = sim:addRelation(life, { kind = kind, bond = math.clamp(55, s.minBond or 0, s.maxBond or 100), age = { relAge, relAge } })
		local got = false
		for _ = 1, 30 do
			life.socialLeft, life.actionsLeft = 3, 4
			rel.talked = {}
			rel.bond = math.clamp(55, s.minBond or 0, s.maxBond or 100)
			local okRun, err = pcall(function()
				sim:interact(life, rel.id, "bl_day_out")
				if life.pending == e.id then
					got = true
				end
				answer(life, nil)
			end)
			if not okRun then
				table.insert(sceneErrors, e.id .. ": " .. tostring(err))
				break
			end
			if got then
				break
			end
		end
		if not got then
			table.insert(unseen, e.id)
		end
	end
	print(string.format("    %d scenes with someone", #scenes))
	check(#unseen == 0, "every scene comes up for its people", table.concat(unseen, ", "))
	check(#sceneErrors == 0, "and none errors", table.concat(sceneErrors, " | "))
end

-- ══ 5. LIVES ═════════════════════════════════════════════════════════════════════════════
print("5. lives")
do
	local DISTRICTS = pack.districts.order
	local ORIGINS = {}
	for _, o in pack.origins do
		table.insert(ORIGINS, o.id)
	end
	local avail: { [number]: { number } } = {}
	local listedMax = 0
	local listedRaw = 0 -- (before the list's limit)
	local trimmed: { [string]: number } = {}
	local done: { [string]: number } = {}
	local errors, range = {}, {}
	local stuck: { string } = {}
	local died, ages = 0, 0
	local talks = 0
	local socialSeen = {}
	local grand = 0
	for n = 1, LIVES do
		local hunter = n % 2 == 0
		local okRun, err = pcall(function()
			local life = sim:newLife({ seed = 70000 + n * 7919, birthEra = "first_gen", district = DISTRICTS[1 + n % #DISTRICTS], originId = ORIGINS[1 + n % #ORIGINS], difficulty = "normal" })
			local hadGrand = false
			local peakCap: { [string]: number } = {}
			local guard = 0
			while life.alive and life.age < 80 and guard < 100 do
				guard += 1
				answer(life, nil)
				fight(life)
				if not life.alive then
					break
				end
				-- a Hunter's life: registered at 18 (C-rank), in a guild from 22
				if hunter and life.age >= 18 and not life.flags.licensed then
					life.form = "hunter_c"
					life.flags.aw_done, life.flags.licensed, life.flags.class_fighter = true, true, true
				end
				if hunter and life.age >= 22 and n % 4 == 0 then
					life.flags.gd_member = true
				end
				for _, rel in life.relations do
					if rel.kind == "grandparent" then
						hadGrand = true
					end
				end
				-- what the DO tab offers at the start of the year
				if life.age >= 12 and life.age <= 70 and not life.pending then
					-- (what it LISTS: pack.doList keeps the tab short; the rest stay in the content)
					local n2, shownN = 0, 0
					local shownList = {}
					-- (a capped set, the class skills, lists at most its cap: Engine/View)
					local caps = pack.activityCategories.doCaps or {}
					local capN: { [string]: number } = {}
					for _, act in pack.activities do
						local v, en = sim:activityState(life, act)
						local listed = not act.unlisted and not (act.listFrom and life.age < act.listFrom) and not (act.listTo and life.age > act.listTo)
						if v and listed and act.listCap and caps[act.listCap] then
							capN[act.listCap] = (capN[act.listCap] or 0) + 1
							listed = capN[act.listCap] <= caps[act.listCap]
						end
						if v and listed and not act.shop and not act.market then
							shownN += 1
							table.insert(shownList, { id = act.id, enabled = en })
							if en and not isSkill(act) then
								n2 += 1
							end
						end
					end
					-- (the whole list's limit: Games/BitLeveling/DoList.trim leaves the least needed
					-- off, ones that can't be done now first)
					listedRaw = math.max(listedRaw, shownN)
					if pack.doTrim then
						local off = pack.doTrim(shownList)
						for id in off do
							shownN -= 1
							trimmed[id] = (trimmed[id] or 0) + 1
						end
						for _, e in shownList do
							if off[e.id] and e.enabled and not isSkill({ id = e.id }) then
								n2 -= 1
							end
						end
					end
					avail[life.age] = avail[life.age] or {}
					table.insert(avail[life.age], n2)
					listedMax = math.max(listedMax, shownN)
				end
				-- spend the year's time: activities at random from what's open, then people
				local spins = 0
				while life.alive and spins < 12 and ((life.actionsLeft or 0) > 0 or (life.socialLeft or 0) > 0) do
					spins += 1
					answer(life, nil)
					fight(life)
					if not life.alive then
						break
					end
					local open = {}
					for _, act in pack.activities do
						local v, en = sim:activityState(life, act)
						if v and en and not act.shop and not act.market and act.move == nil then
							table.insert(open, act)
						end
					end
					local useSocial = (life.socialLeft or 0) > 0 and Rng.chance(life, 0.5)
					if useSocial then
						local rels = {}
						for _, rel in life.relations do
							if rel.alive then
								table.insert(rels, rel)
							end
						end
						local rel = Rng.pick(life, rels)
						if rel then
							local ways = {}
							for _, x in sim:interactionsFor(life, rel) do
								local def = pack.interactions[x.id]
								if x.enabled and not (def.party == "ask" or def.party == "dismiss" or def.party == "raid") then
									table.insert(ways, x.id)
								end
							end
							local id = Rng.pick(life, ways)
							if id then
								sim:interact(life, rel.id, id)
								talks += 1
								if life.pending and byId[life.pending] and byId[life.pending].social then
									socialSeen[life.pending] = true
								end
								answer(life, nil)
								fight(life)
								continue
							end
						end
					end
					local act = Rng.pick(life, open)
					if not act then
						break
					end
					local rep = sim:doActivity(life, act.id)
					if rep then
						done[act.id] = (done[act.id] or 0) + 1
					end
					fight(life)
					answer(life, nil)
				end
				-- stats stay in their range: never below 0, never past the highest cap this life
				-- has had (a Hunter the world rewrites back to human keeps what they grew)
				for _, key in sim.coreStats do
					local v = life.stats[key]
					peakCap[key] = math.max(peakCap[key] or 0, sim:statCap(life, key))
					local cap = peakCap[key]
					if type(v) ~= "number" or v ~= v or v < 0 or (key ~= sim.vital and v > cap + 0.001) then
						table.insert(range, string.format("life %d at %d: %s = %s (cap %s)", n, life.age, key, tostring(v), tostring(cap)))
					end
				end
				if type(life.money) ~= "number" or life.money ~= life.money then
					table.insert(range, string.format("life %d at %d: money = %s", n, life.age, tostring(life.money)))
				end
				-- a careful player rests up between years
				local max = sim:maxHealthOf(life)
				if life.alive and life.stats[sim.vital] < max * 0.5 then
					life.stats[sim.vital] = math.floor(max * 0.75)
				end
				local before = life.age
				local _, why = Loader.ageUp(sim, life)
				if life.alive and life.age == before then
					table.insert(stuck, string.format("life %d at %d: %s", n, life.age, tostring(why)))
					break
				end
			end
			if not life.alive then
				died += 1
			end
			ages += life.age
			if hadGrand then
				grand += 1
			end
		end)
		if not okRun then
			table.insert(errors, "life " .. n .. ": " .. tostring(err))
		end
	end
	local distinct, total = 0, 0
	for _, c in done do
		distinct += 1
		total += c
	end
	local scenesN = 0
	for _ in socialSeen do
		scenesN += 1
	end
	print(string.format("    %d lives (half of them Hunters): average age at the end %.0f, %d died before 80; %d activities done (%d different), %d times with people (%d scenes)", LIVES, ages / math.max(1, LIVES), died, total, distinct, talks, scenesN))
	print(string.format("    %d of %d lives had a grandparent in the people list", grand, LIVES))
	local row, low, worst = {}, {}, 999
	for age = 12, 70 do
		local list = avail[age]
		if list and #list > 0 then
			local sum, mn = 0, 999
			for _, x in list do
				sum += x
				mn = math.min(mn, x)
			end
			local avg = sum / #list
			worst = math.min(worst, avg)
			if age % 6 == 0 or age == 12 or age == 70 then
				table.insert(row, string.format("%d: %.0f (min %d)", age, avg, mn))
			end
			if avg < 5 then
				table.insert(low, string.format("%d: %.1f", age, avg))
			end
		end
	end
	print("    things the DO tab offers at the start of a year, class skills aside (average, fewest): " .. table.concat(row, ", "))
	check(#errors == 0, "no life errors", table.concat(errors, " | "))
	check(#range == 0, "the stats stay in their range", table.concat(range, " | ", 1, math.min(#range, 6)))
	check(#stuck == 0, "every life ages a year when its year is spent (no fight left open)", table.concat(stuck, " | "))
	check(#low == 0, string.format("from 12 to 70 a typical life always has 5 or more things to do (the leanest year: %.0f)", worst), table.concat(low, ", "))
	-- (a Hunter at university and the academy at once would see 26: the list's limit leaves
	-- the least needed off for that year, Games/BitLeveling/DoList.trim)
	local offNames = {}
	for id, n in trimmed do
		table.insert(offNames, id .. " x" .. n)
	end
	table.sort(offNames)
	check(listedMax <= 24, string.format("and the DO tab stays short: at most 24 listed in any year (the longest: %d; %d before the limit; left off: %s)", listedMax, listedRaw, if #offNames > 0 then table.concat(offNames, ", ") else "nothing"))
	do
		-- the limit itself: what can't be done goes first, in the list's order, and only what it names
		local DoList = Loader.require(root.Games.BitLeveling.DoList)
		local e = {}
		for i = 1, 26 do
			table.insert(e, { id = "x" .. i, enabled = true })
		end
		e[3].id, e[9].id, e[20].id = "risky_job", "bl_watch_news", "ac_sleep"
		e[20].enabled = false
		local off = DoList.trim(e)
		check(off.ac_sleep and off.bl_watch_news and not off.risky_job and DoList.max == 24, "past 24 the least needed are left off: one that can't be done now first, then the first on the list's order")
		table.insert(e, { id = "shop", enabled = true, shop = true })
		local n = 0
		for _ in DoList.trim(e) do
			n += 1
		end
		check(n == 2 and next(DoList.trim({ e[1], e[2] })) == nil, "the shop isn't counted, and a short list loses nothing")
	end
	check(grand >= LIVES // 2, "most lives meet a grandparent")
end

if failures > 0 then
	print(string.format("\nactivities_check: %d failure(s)", failures))
	process.exit(1)
end
print("\nThe DO tab holds: ten headings, every activity reachable, plenty to do every year.")
