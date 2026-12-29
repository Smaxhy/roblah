--[[
	THE HUNTER'S JOURNEY (BitLeveling: Games/BitLeveling/JourneyQuests.luau, Journey.luau,
	Legacy.luau, Collection.luau, Events/Journey_Crisis.luau; server/HunterJourney).
		lune run tests/journey_check [lives per route, default 2]
	  1. the catalog: 150+ quests, ids unique, every arc, band, goal key, open key and reward
	     key known, every `after` a quest, no loops in the chains
	  2. rewards resolve: legendary arms (the base, its gear at those stars, every class's for
	     "@class"), relics (and their traits), perks (and what they start with), Archive pages,
	     wearables (one the wearables catalog doesn't hold yet is allowed, and listed as
	     pending), titles; every legendary arm, relic and wearable is given somewhere
	  3. the national crises: both cards, their boss, their Archive page, the flags the quest
	     waits on set by a card
	  4. gating: a child sees only a child's quests; an E-rank can't open the C-rank trial; an
	     A-rank can't open an S-rank crisis; a civilian's quests aren't an awakened life's; a
	     class's are its own; a crisis lapses when it passes; a ready quest claims itself
	  5. reachability: every quest opens for some route (class, rank, guild, civilian,
	     re-measured) once its chain is done, and its goals can be met (stats under the rank's
	     cap, flags some card sets)
	  6. the legacy: a life's end pays its house (renown, the vault, perks, records, the
	     collection); the next life of the house starts with its perks and its heirloom (on
	     licence day) and is born where the house chose; tiers gate each
	  7. the collection book: its sections and counts; milestones pay once
	  8. pacing: headless lives (ordinary ones, and Hunters of each rank), how many years and
	     cards to each rank's trials, how many quests a life completes, the longest dry spell
	Exit code 1 on any failure.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local Rng = Engine.Rng
local Conditions = Engine.Conditions
local Weapons = Loader.require(root.Hunter.Weapons)
local HW = Loader.require(root.Engine.HunterWorld)
local sim = Engine.new(pack)
local AW = pack.hunterWorld.awakening
local PER = tonumber(process.args[1]) or 4 -- (4: with 2 a route, a rank's first trial can be missed by chance)
local DEBUG = process.args[2] == "debug"

local J = pack.journey
local L = pack.legacy
local Col = L.Collection
local D = J.D

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local LETTER = { "E", "D", "C", "B", "A", "S" }
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

-- a grown life of a route: a rank (0: never awakened), a class, a guild, re-measured
local function lifeOf(seed: number, o: any): any
	local life = sim:newLife({ seed = seed, birthEra = "first_gen", district = "seoul_guro", difficulty = "normal" })
	life.age = o.age or 30
	life.year = (pack.hunterWorld.firstYear or 0) + (o.gateYear or 12)
	local rank = o.rank or 0
	if rank > 0 then
		life.form = "hunter_" .. string.lower(LETTER[rank])
		life.flags.aw_done = true
		if o.licensed ~= false then
			life.flags.licensed = true
		end
		local cls = o.class or "fighter"
		life.flags["class_" .. cls] = true
		life.gw = life.gw or {}
		life.gw.class = cls
	end
	if o.reawakened then
		life.flags.reawakened = true
	end
	if o.guild then
		life.gd = life.gd or {}
		life.gd.guild = "skyforge"
		life.gd.favour = 60
	end
	return life
end

-- ══ 1. THE CATALOG ═══════════════════════════════════════════════════════════════════════
print("1. the catalog")
local OPEN_KEYS = { age = true, maxAge = true, rank = true, maxRank = true, civilian = true, licensed = true, awakened = true, reawakened = true, class = true, guild = true, after = true, flags = true, gateYear = true, notRewritten = true }
local REWARD_KEYS = { money = true, stats = true, title = true, relic = true, weapon = true, wearable = true, houseRep = true, favour = true, favourTheme = true, perk = true, codex = true, mats = true, choice = true }
local SPECIAL_GOALS = { stat = true, clears = true, clearsUp = true, clean = true, cleanUp = true, clearsMine = true, cleanMine = true, theme = true, flag = true, live = true }
local TH = pack.hunterWorld.guilds.THEMES
local function isTheme(id: any): boolean
	return TH[id] ~= nil or table.find(TH, id) ~= nil
end
local sample = lifeOf(11, { rank = 3 })
local sampleCtx = J.measure(sim, sample, J.state(sample))
do
	local ids, bad = {}, {}
	local counts = { main = 0, side = 0 }
	local byBand = {}
	local byArc = {}
	for _, q in D.list do
		if ids[q.id] then
			table.insert(bad, "duplicate id " .. q.id)
		end
		ids[q.id] = true
		if q.kind ~= "main" and q.kind ~= "side" then
			table.insert(bad, q.id .. ": kind " .. tostring(q.kind))
		else
			counts[q.kind] += 1
		end
		local arc = D.ARCS[q.arc]
		if not arc then
			table.insert(bad, q.id .. ": unknown arc " .. tostring(q.arc))
		elseif arc.kind ~= q.kind then
			table.insert(bad, q.id .. ": a " .. q.kind .. " quest in a " .. arc.kind .. " arc")
		end
		byArc[q.arc] = (byArc[q.arc] or 0) + 1
		if type(q.band) ~= "number" or q.band < 0 or q.band > 7 then
			table.insert(bad, q.id .. ": band " .. tostring(q.band))
		else
			local key = q.band .. q.kind
			byBand[key] = (byBand[key] or 0) + 1
		end
		if type(q.title) ~= "string" or #q.title < 3 or type(q.text) ~= "string" or #q.text < 20 then
			table.insert(bad, q.id .. ": title or briefing missing")
		end
		if type(q.goals) ~= "table" or #q.goals == 0 then
			table.insert(bad, q.id .. ": no goals")
		end
		for _, g in q.goals or {} do
			if type(g[3]) ~= "number" or g[3] <= 0 or type(g[4]) ~= "string" then
				table.insert(bad, q.id .. ": a goal without a count or a label")
			end
			if not SPECIAL_GOALS[g[1]] and type(sampleCtx[g[1]]) ~= "number" then
				table.insert(bad, q.id .. ": unknown goal key " .. tostring(g[1]))
			end
			if g[1] == "stat" and not pack.stats[g[2]] then
				table.insert(bad, q.id .. ": unknown stat " .. tostring(g[2]))
			end
			if g[1] == "theme" and not isTheme(g[2]) then
				table.insert(bad, q.id .. ": unknown Gate theme " .. tostring(g[2]))
			end
		end
		for k in q.open or {} do
			if not OPEN_KEYS[k] then
				table.insert(bad, q.id .. ": unknown open key " .. k)
			end
		end
		for k in q.reward or {} do
			if not REWARD_KEYS[k] then
				table.insert(bad, q.id .. ": unknown reward key " .. k)
			end
		end
	end
	for _, q in D.list do
		for _, a in (q.open and q.open.after) or {} do
			if not ids[a] then
				table.insert(bad, q.id .. ": after an unknown quest " .. a)
			end
		end
	end
	-- no loops: every chain bottoms out
	local state = {}
	local function visit(id: string): boolean
		if state[id] == 1 then
			return false
		elseif state[id] == 2 then
			return true
		end
		state[id] = 1
		local q = D.byId[id]
		for _, a in (q and q.open and q.open.after) or {} do
			if ids[a] and not visit(a) then
				return false
			end
		end
		state[id] = 2
		return true
	end
	local loops = 0
	for _, q in D.list do
		if not visit(q.id) then
			loops += 1
		end
	end
	for i = 1, math.min(#bad, 12) do
		print("        " .. bad[i])
	end
	check(#D.list >= 150, string.format("150+ quests (%d: %d main, %d side)", #D.list, counts.main, counts.side))
	check(#bad == 0, "ids, arcs, bands, goals, open and reward keys, chains all known")
	check(loops == 0, "no loops in the chains")
	print("    quests by band (main / side):")
	local row = {}
	for b = 0, 7 do
		table.insert(row, string.format("%s %d/%d", D.BANDS[b], byBand[b .. "main"] or 0, byBand[b .. "side"] or 0))
	end
	print("      " .. table.concat(row, "  "))
	local arcs = {}
	for _, a in D.ARC_ORDER do
		table.insert(arcs, string.format("%s %d", a, byArc[a] or 0))
	end
	print("    by arc: " .. table.concat(arcs, ", "))
	check(#D.ARC_ORDER == (function()
		local n = 0
		for _ in D.ARCS do
			n += 1
		end
		return n
	end)(), "every arc is in the Journal's order")
end

-- ══ 2. REWARDS ═══════════════════════════════════════════════════════════════════════════
print("2. rewards resolve")
local given = { arms = {}, relics = {}, wearables = {}, titles = {}, perks = {} }
do
	local bad, pending = {}, {}
	local kinds = {}
	local function arm(where: string, base: string, st: number)
		local w = Weapons.byId[base]
		if not w then
			table.insert(bad, where .. ": no weapon " .. base)
			return
		end
		if not pack.gear[Weapons.gearId(base, st, false)] then
			table.insert(bad, where .. ": no gear for " .. base .. " at " .. st .. " stars")
		end
		given.arms[base] = true
	end
	local function walk(where: string, r: any)
		if type(r) ~= "table" then
			return
		end
		for k in r do
			kinds[k] = (kinds[k] or 0) + 1
		end
		if r.weapon == "@class" then
			for _, cls in CLASSES do
				local base = D.CLASS_ARMS[cls]
				if not base then
					table.insert(bad, where .. ": no legendary arm for " .. cls .. "s")
				else
					arm(where, base, 2)
				end
			end
		elseif r.weapon then
			arm(where, r.weapon[1], r.weapon[2] or 1)
		end
		if r.relic then
			if not D.RELICS[r.relic] then
				table.insert(bad, where .. ": no relic " .. r.relic)
			elseif not pack.traits["relic_" .. r.relic] then
				table.insert(bad, where .. ": relic " .. r.relic .. " has no trait")
			end
			given.relics[r.relic] = true
		end
		if r.wearable then
			local def, isPending = J.wearable(r.wearable)
			if def == nil then
				table.insert(bad, where .. ": no wearable " .. r.wearable)
			elseif isPending then
				pending[r.wearable] = true
			end
			given.wearables[r.wearable] = true
		end
		if r.perk then
			local p = D.PERKS[r.perk]
			if not p then
				table.insert(bad, where .. ": no perk " .. r.perk)
			end
			given.perks[r.perk] = true
		end
		if r.title then
			given.titles[r.title] = true
		end
		for _, c in r.codex or {} do
			if not sim.codexById[c] then
				table.insert(bad, where .. ": no Archive page " .. c)
			end
		end
		if r.mats and r.mats.core and (r.mats.core < 1 or r.mats.core > 6) then
			table.insert(bad, where .. ": a core of no rank")
		end
		for i, c in r.choice or {} do
			if type(c.label) ~= "string" then
				table.insert(bad, where .. ": a choice without a label")
			end
			walk(where .. " choice " .. i, c.reward)
		end
	end
	for _, q in D.list do
		walk(q.id, q.reward)
		if q.bonus then
			if type(q.bonus.flag) ~= "string" then
				table.insert(bad, q.id .. ": a bonus without a flag")
			end
			walk(q.id .. " bonus", q.bonus.reward)
		end
	end
	-- the perks themselves, the collection's and the records' rewards
	for id, p in D.PERKS do
		local s = p.start or {}
		if s.relic then
			walk(id, { relic = s.relic })
		end
		for _, c in s.codex or {} do
			if not sim.codexById[c] then
				table.insert(bad, id .. ": no Archive page " .. c)
			end
		end
		if not table.find(D.PERK_ORDER, id) then
			table.insert(bad, id .. ": not in PERK_ORDER")
		end
	end
	for sec, list in Col.REWARDS do
		for i, r in list do
			walk("collection " .. sec .. " " .. i, { perk = r.perk, wearable = r.wearable, title = r.title })
		end
	end
	for _, rec in L.RECORDS do
		if rec.perk then
			walk("record " .. rec.id, { perk = rec.perk })
		end
	end
	given.wearables.jr_house_banner = true -- (a Legendary house's, from birth: Legacy.onLifeStart)
	for i = 1, math.min(#bad, 12) do
		print("        " .. bad[i])
	end
	check(#bad == 0, "every reward resolves (arms and their gear, relics and traits, perks, Archive pages, wearables, cores)")
	local missingArms = {}
	for _, w in Weapons.UNIQUES do
		if not given.arms[w.id] then
			table.insert(missingArms, w.id)
		end
		if not w.unique then
			table.insert(missingArms, w.id .. " (not marked unique)")
		end
	end
	check(#missingArms == 0, string.format("all %d legendary arms are given somewhere%s", #Weapons.UNIQUES, if #missingArms > 0 then ": " .. table.concat(missingArms, ", ") else ""))
	local missingRelics = {}
	for id in D.RELICS do
		if not given.relics[id] then
			table.insert(missingRelics, id)
		end
	end
	check(#missingRelics == 0, string.format("all %d relics are given somewhere%s", #D.RELIC_ORDER, if #missingRelics > 0 then ": " .. table.concat(missingRelics, ", ") else ""))
	local missingWear = {}
	for id in D.WEARABLES do
		if not given.wearables[id] then
			table.insert(missingWear, id)
		end
	end
	check(#missingWear == 0, "every Journal wearable is given somewhere" .. (if #missingWear > 0 then ": " .. table.concat(missingWear, ", ") else ""))
	local missingPerks = {}
	for id in D.PERKS do
		if not given.perks[id] then
			table.insert(missingPerks, id)
		end
	end
	check(#missingPerks == 0, "every perk is unlocked somewhere" .. (if #missingPerks > 0 then ": " .. table.concat(missingPerks, ", ") else ""))
	-- no unique arm turns up in a Gate's ordinary loot roll
	local rolled = 0
	for i = 1, 400 do
		local life = sim:newLife({ seed = 500 + i })
		local base = Weapons.roll(1 + i % 6, function(n: number)
			return Rng.int(life, 1, n)
		end, function()
			return Rng.next(life)
		end)
		if base and Weapons.byId[base] and Weapons.byId[base].unique then
			rolled += 1
		end
	end
	check(rolled == 0, "legendary arms never drop from an ordinary loot roll")
	local pend = {}
	for id in pending do
		table.insert(pend, id)
	end
	table.sort(pend)
	print(string.format("    pending wearables (the wearables catalog doesn't hold them yet; the Journal says so): %d", #pend))
	if #pend > 0 then
		print("      " .. table.concat(pend, ", "))
	end
	local rk = {}
	for k, n in kinds do
		table.insert(rk, string.format("%s %d", k, n))
	end
	table.sort(rk)
	print("    reward kinds (times given): " .. table.concat(rk, ", "))
	local function size(t)
		local n = 0
		for _ in t do
			n += 1
		end
		return n
	end
	print(string.format("    distinct: %d legendary arms, %d relics, %d wearables, %d titles, %d perks", size(given.arms), size(given.relics), size(given.wearables), size(given.titles), size(given.perks)))
	-- every reward shows in the Journal as lines (the client's chips)
	local lifeR = lifeOf(12, { rank = 4, class = "mage" })
	local noLines = 0
	for _, q in D.list do
		local lines = J.rewardLines(sim, lifeR, q.reward)
		if #lines == 0 and not q.reward.choice then
			noLines += 1
		end
	end
	check(noLines == 0, "every quest's reward shows as lines in the Journal")
end

-- ══ 3. THE NATIONAL CRISES ═══════════════════════════════════════════════════════════════
print("3. the national crises")
do
	local bad = {}
	local setBy = {}
	local function collect(t: any, depth: number)
		if type(t) ~= "table" or depth > 12 then
			return
		end
		for k, v in t do
			if k == "setFlags" and type(v) == "table" then
				for _, f in v do
					if type(f) == "string" then
						setBy[f] = true
					end
				end
			elseif type(v) == "table" then
				collect(v, depth + 1)
			end
		end
	end
	for _, ev in pack.events do
		collect(ev, 0)
	end
	local function bossExists(id: string): boolean
		local b = pack.bosses
		if type(b) ~= "table" then
			return false
		end
		if b[id] then
			return true
		end
		for _, x in b do
			if type(x) == "table" and x.id == id then
				return true
			end
		end
		return false
	end
	for _, cr in D.CRISES do
		local q = D.byId["m_cr_" .. cr.id]
		if not q or not q.card then
			table.insert(bad, cr.id .. ": no card quest")
		end
		for _, eid in { "jr_cr_" .. cr.id, "jr_cr_" .. cr.id .. "_b" } do
			local ev = sim.eventsById[eid]
			if not ev then
				table.insert(bad, cr.id .. ": no card " .. eid)
			else
				for _, c in ev.choices do
					if c.battle and not bossExists(c.battle) then
						table.insert(bad, eid .. ": no boss " .. c.battle)
					end
				end
			end
		end
		if not sim.codexById["lx_jr_cr_" .. cr.id] then
			table.insert(bad, cr.id .. ": no Archive page")
		end
		for _, f in { "jra_" .. cr.id, "jrw_" .. cr.id, "jrx_" .. cr.id } do
			if not setBy[f] then
				table.insert(bad, cr.id .. ": no card sets " .. f)
			end
		end
	end
	-- every flag a quest waits on is set by some card
	for _, q in D.list do
		for _, g in q.goals do
			if g[1] == "flag" and not setBy[g[2]] then
				table.insert(bad, q.id .. ": no card sets " .. g[2])
			end
		end
		if q.bonus and not setBy[q.bonus.flag] then
			table.insert(bad, q.id .. ": no card sets its bonus flag " .. q.bonus.flag)
		end
	end
	for i = 1, math.min(#bad, 12) do
		print("        " .. bad[i])
	end
	check(#D.CRISES == 6 and #bad == 0, string.format("%d crises, each with its two cards, its boss, its Archive page; every flag a quest waits on is set by a card", #D.CRISES))
end

-- ══ 4. GATING ════════════════════════════════════════════════════════════════════════════
print("4. gating")
local function chainDone(jr: any, q: any)
	for _, a in (q.open and q.open.after) or {} do
		jr.st[a] = "c"
		chainDone(jr, D.byId[a])
	end
end
local function opensFor(life: any, id: string): (boolean, string?)
	local q = D.byId[id]
	local jr = J.state(life)
	chainDone(jr, q)
	return J.opens(q, J.measure(sim, life, jr))
end
do
	-- a child
	local child = sim:newLife({ seed = 77, birthEra = "first_gen", difficulty = "normal" })
	child.age = 8
	J.check(sim, child, nil)
	local adult = {}
	local active = 0
	for id, s in J.state(child).st do
		if s == "a" or s == "r" then
			active += 1
			local o = D.byId[id].open or {}
			if o.licensed or o.awakened or (o.rank or 0) > 0 or o.guild or o.class then
				table.insert(adult, id)
			end
		end
	end
	check(active > 0 and #adult == 0, string.format("a child of 8 has %d quests open, none a Hunter's%s", active, if #adult > 0 then ": " .. table.concat(adult, ", ") else ""))
	local e = lifeOf(78, { rank = 1 })
	check(not opensFor(e, "m_t3_1"), "an E-rank can't open the C-rank trial")
	check((opensFor(e, "m_t1_1")), "an E-rank opens the E-rank trial")
	-- the crises: A-rank ones from B-rank (as support), S-rank ones from A-rank, none below
	local function crisesFor(rank: number): (number, number)
		local life = lifeOf(79 + rank, { rank = rank, gateYear = 20, guild = true })
		local sOpen, aOpen = 0, 0
		for _, cr in D.CRISES do
			if opensFor(life, "m_cr_" .. cr.id) then
				if cr.rank == 6 then
					sOpen += 1
				else
					aOpen += 1
				end
			end
		end
		return aOpen, sOpen
	end
	local cA, cS = crisesFor(3)
	local bA, bS = crisesFor(4)
	local aA, aS = crisesFor(5)
	check(cA == 0 and cS == 0 and bA > 0 and bS == 0 and aS > 0, string.format("crises: none for a C-rank, the A-rank ones from B-rank (%d), the S-rank ones only from A-rank (%d)", bA, aS))
	local civ = lifeOf(80, { rank = 0, age = 40 })
	local hunter = lifeOf(81, { rank = 3, age = 40 })
	local civOk, civBad = 0, 0
	for _, q in D.list do
		if q.open and q.open.civilian then
			if opensFor(civ, q.id) then
				civOk += 1
			end
			if opensFor(hunter, q.id) then
				civBad += 1
			end
		end
	end
	check(civOk > 0 and civBad == 0, string.format("a civilian's quests (%d open at 40) are never an awakened life's", civOk))
	local mage = lifeOf(82, { rank = 3, class = "mage" })
	check((opensFor(mage, "s_cl_mage_1")) and not opensFor(mage, "s_cl_fighter_1"), "a class's quests are its own")
	-- a crisis that passes lapses
	local s = lifeOf(83, { rank = 6, gateYear = 20, guild = true })
	local jr = J.state(s)
	local cr = D.CRISES[1]
	chainDone(jr, D.byId["m_cr_" .. cr.id])
	J.check(sim, s, nil)
	local wasActive = jr.st["m_cr_" .. cr.id] == "a" and s.flags["jr_on_m_cr_" .. cr.id] == true
	s.flags["jrx_" .. cr.id] = true
	J.check(sim, s, nil)
	check(wasActive and jr.st["m_cr_" .. cr.id] == "x", "a crisis quest calls its card, and lapses when the crisis passes")
	-- a ready quest claims itself after a while; a claim pays
	local r = lifeOf(84, { rank = 2 })
	local jr2 = J.state(r)
	J.check(sim, r, nil)
	jr2.st.m_t2_1 = "r"
	jr2.at.m_t2_1 = r.age - J.AUTO_CLAIM_YEARS
	local money0 = r.money or 0
	J.check(sim, r, nil)
	check(jr2.st.m_t2_1 == "c" and (r.money or 0) > money0, "a ready quest left alone claims itself, and pays")
	-- a claim can't be made twice, nor of a quest that isn't ready
	local ok1 = J.claim(sim, r, "m_t2_1", nil, nil)
	local ok2 = J.claim(sim, r, "m_t6_3", nil, nil)
	check(not ok1 and not ok2, "a quest is claimed once, and only when ready")
	-- a choice: the pick is what's given
	local m = lifeOf(85, { rank = 4, class = "ranger" })
	local jr3 = J.state(m)
	jr3.st.m_t4_3 = "r"
	local okc, lines = J.claim(sim, m, "m_t4_3", 1, nil)
	local held = false
	for _, g in { (m.gear or {}).weapon, table.unpack(m.stash or {}) } do
		if type(g) == "string" and string.find(g, "jr_houseguard_katana", 1, true) then
			held = true
		end
	end
	check(okc and held, "a choice gives what was picked (the Houseguard Katana: " .. table.concat(lines or {}, " ") .. ")")
end

-- ══ 5. REACHABILITY ══════════════════════════════════════════════════════════════════════
print("5. reachability")
do
	local unreachable = {}
	local stretch = {}
	local seed = 1000
	for _, q in D.list do
		local o = q.open or {}
		seed += 1
		local found = false
		-- the routes, from the least to the most
		local routes = {}
		if o.civilian then
			table.insert(routes, { rank = 0, age = math.max(o.age or 18, 18) })
		else
			for r = math.max(1, o.rank or 1), 6 do
				table.insert(routes, { rank = r, class = o.class or "fighter", guild = true, reawakened = o.reawakened, gateYear = 25, age = math.max(o.age or 0, if (o.rank or 0) > 0 or o.licensed or o.awakened then 24 else math.max(o.age or 0, 8)) })
			end
			if not o.licensed and not o.awakened and (o.rank or 0) == 0 and not o.class and not o.guild and not o.reawakened then
				table.insert(routes, 1, { rank = 0, age = math.max(o.age or 0, 8) })
			end
		end
		for _, route in routes do
			if o.maxAge and route.age > o.maxAge then
				route.age = o.maxAge
			end
			local life = lifeOf(seed, route)
			for _, f in o.flags or {} do
				life.flags[f] = true
			end
			local ok = opensFor(life, q.id)
			if ok then
				-- its goals: a stat under this rank's cap (with every level of training), the rest
				-- countable (a flag some card sets: checked above)
				local can = true
				for _, g in q.goals do
					if g[1] == "stat" then
						local best = 0
						for r = math.max(route.rank, 0), 6 do
							local l2 = lifeOf(seed + 5000, { rank = r, class = route.class, age = route.age })
							best = math.max(best, sim:statCap(l2, g[2]))
							if best >= g[3] then
								if r > route.rank then
									table.insert(stretch, string.format("%s (%s %d needs %s-rank)", q.id, g[2], g[3], LETTER[r] or "?"))
								end
								break
							end
						end
						if best < g[3] then
							can = false
						end
					end
				end
				if can then
					found = true
					break
				end
			end
		end
		if not found then
			table.insert(unreachable, q.id)
		end
	end
	check(#unreachable == 0, string.format("every quest opens for some route and its goals can be met%s", if #unreachable > 0 then ": " .. table.concat(unreachable, ", ") else ""))
	if #stretch > 0 then
		print("    quests whose stat goal needs a higher rank than the one that opens them: " .. #stretch)
		print("      " .. table.concat(stretch, ", "))
	end
end

-- ══ 6. THE LEGACY ════════════════════════════════════════════════════════════════════════
print("6. the legacy")
do
	local data: any = { surname = { name = "Ahn", tier = 1 }, fates = { fate_one = 1 } }
	local a = lifeOf(2001, { rank = 4, class = "tanker", age = 58 })
	a.last = "Ahn"
	a.first = "Ha-eun"
	local jr = J.state(a)
	J.check(sim, a, nil)
	J.give(sim, a, { weapon = { "jr_tollgate_halberd", 2 }, relic = "first_card", perk = "perk_hunter_blood", wearable = "jr_guild_pin", title = "Strike Leader", houseRep = 40 }, nil, nil, nil)
	jr.st.m_t1_1 = "r" -- (ready at the end: claimed for it)
	a.alive = false
	local lines = L.onLifeEnd(sim, a, data)
	local lg = L.state(data)
	local h = L.house(lg, "Ahn")
	local inVault = false
	for _, item in h.vault do
		if item.base == "jr_tollgate_halberd" then
			inVault = true
		end
	end
	check(h.renown > 0 and h.lives == 1, string.format("a life's end pays its house (%d renown: %s)", h.renown, table.concat(lines, "; ")))
	check(inVault and lg.perks.perk_hunter_blood and lg.book.arms.jr_tollgate_halberd and lg.book.relics.first_card and lg.book.wearables.jr_guild_pin, "its legendary arm goes in the vault; its perk, relic, wearable and arm go in the book")
	check(jr.st.m_t1_1 == "c", "a quest ready at the end is claimed for it")
	local recs = 0
	for _ in lg.records do
		recs += 1
	end
	check(recs > 0, string.format("records are set at a life's end (%d)", recs))
	-- a low house: no perk, no heirloom, no birthplace
	h.renown = 10
	lg.pick.perks = { "perk_hunter_blood" }
	lg.pick.heirloom = 1
	lg.pick.birthplace = "seoul_mapo"
	check(L.birthplace(data, "seoul_guro", pack.districts) == "seoul_guro", "an Unknown house can't choose a birthplace")
	local b = lifeOf(2002, { rank = 0, age = 0 })
	b.last = "Ahn"
	local vit0 = b.stats.vitality
	L.onLifeStart(sim, b, data, sim.newReport())
	check(b.stats.vitality == vit0 and not b.flags.lg_heirloom, "an Unknown house's next life starts with nothing")
	-- a Renowned house: one perk, the heirloom on licence day, the birthplace
	h.renown = 210
	check(L.birthplace(data, "seoul_guro", pack.districts) == "seoul_mapo", "a Respected house's next life is born where it chose")
	local c = lifeOf(2003, { rank = 0, age = 0 })
	c.last = "Ahn"
	local vitC = c.stats.vitality
	L.onLifeStart(sim, c, data, sim.newReport())
	local jrc = J.state(c)
	check(c.stats.vitality > vitC and c.flags.lg_heirloom and jrc.heir and jrc.heir.base == "jr_tollgate_halberd", "a Renowned house's next life takes its perk, and the heirloom waits")
	c.age = 19
	c.form = "hunter_d"
	c.flags.aw_done, c.flags.licensed = true, true
	J.check(sim, c, nil)
	local got = false
	for _, g in { (c.gear or {}).weapon, table.unpack(c.stash or {}) } do
		if type(g) == "string" and string.find(g, "jr_tollgate_halberd", 1, true) then
			got = true
		end
	end
	check(got and jrc.heir == nil, "the heirloom arrives on licence day")
	-- a perk not unlocked can't be chosen; the house's tier caps how many
	local ok = L.choose(sim, data, { perks = { "perk_lucky_star", "perk_hunter_blood" } })
	check(ok and #L.chosenPerks(lg, h.renown) == 1 and L.chosenPerks(lg, h.renown)[1] == "perk_hunter_blood", "only unlocked perks, and only as many as the tier allows")
	-- a different surname is a different house
	local d = lifeOf(2004, { rank = 0, age = 0 })
	d.last = "Okafor"
	local vitD = d.stats.vitality
	L.onLifeStart(sim, d, data, sim.newReport())
	check(d.stats.vitality == vitD, "another surname is another house (it starts from nothing)")
	-- the view the Legacy book shows
	local v = L.view(sim, data, c)
	check(v.house and v.house.name == "Ahn" and #v.perks == #D.PERK_ORDER and #v.records == #L.RECORDS and #v.tiers == #L.TIERS and v.book and #v.districts > 0, "the Legacy book's view: the house, tiers, perks, records, vault, birthplaces, the book")
	print(string.format("    tiers: %s", (function()
		local t = {}
		for _, x in L.TIERS do
			table.insert(t, string.format("%s %d", x.name, x.at))
		end
		return table.concat(t, ", ")
	end)()))
end

-- ══ 7. THE COLLECTION BOOK ═══════════════════════════════════════════════════════════════
do -- a page of a house with every entry found opens, also where a set of five is only marked "found"
	local odd: any = {}
	local og = L.state(odd)
	local book = Col.book(og)
	for _, sec in Col.sections(pack) do
		for _, e in sec.entries do
			book[sec.id][e.id] = true
		end
	end
	local ok, v = pcall(L.view, sim, odd, nil)
	check(ok and type(v) == "table" and v.book ~= nil, "the Legacy page opens with everything found (" .. (if ok then "ok" else tostring(v)) .. ")")
end

print("7. the collection book")
do
	local lg: any = { v = 1 }
	local v = Col.view(pack, lg)
	local by = {}
	for _, s in v.sections do
		by[s.id] = s
	end
	local relicN = #D.RELIC_ORDER
	local wearN = 0
	for _ in D.WEARABLES do
		wearN += 1
	end
	-- (the Journal's, then the ones the islands keep)
	local armN = 0
	for _, w in Weapons.list do
		armN += if w.unique then 1 else 0
	end
	check(by.arms and by.arms.total == armN and armN >= #Weapons.UNIQUES, string.format("legendary arms: %d", by.arms and by.arms.total or 0))
	check(by.relics and by.relics.total == relicN, string.format("relics: %d", relicN))
	check(by.wearables and by.wearables.total == wearN, string.format("wearables: %d", wearN))
	check(by.gates and by.gates.total == #D.THEMES + 4, string.format("kinds of Gate: %d (the %d themes, and Red, Double, Break, City)", by.gates and by.gates.total or 0, #D.THEMES))
	check(by.crises and by.crises.total == #D.CRISES, "national crises: " .. #D.CRISES)
	check(by.titles and by.titles.total == #D.TITLE_ORDER, string.format("titles: %d", #D.TITLE_ORDER))
	local DT = root.Games.BitLeveling:FindFirstChild("DungeonTypes")
	if DT then
		local list = Loader.require(DT).list
		check(by.dungeons and by.dungeons.total == #list, string.format("dungeon types: %d", #list))
	end
	local parts = {}
	for _, s in v.sections do
		table.insert(parts, string.format("%s %d", s.id, s.total))
	end
	print(string.format("    %d entries: %s", v.total, table.concat(parts, ", ")))
	check(v.have == 0 and v.pct == 0, "an empty book is empty")
	-- fill a quarter of the relics: the milestone pays once
	local b = Col.book(lg)
	for i = 1, math.ceil(relicN / 4) do
		b.relics[D.RELIC_ORDER[i]] = true
	end
	local renown = 0
	local function pay()
		return Col.payMilestones(pack, lg, function(n)
			renown += n
		end, function() end, function() end, function() end)
	end
	local first = pay()
	local second = pay()
	check(#first == 1 and #second == 0 and renown > 0, string.format("a section's 25%% pays once (%s, +%d renown)", first[1] or "nothing", renown))
	-- a life's finds fold in
	local life = lifeOf(3001, { rank = 3 })
	local jr = J.state(life)
	jr.c.uniq.jr_licence_blade = true
	jr.c.th.frost = 2
	jr.c.dt = { cavern = true }
	Col.fold(pack, lg, life, { some_fate = 1 })
	check(b.arms.jr_licence_blade and b.gates.frost and (not by.dungeons or b.dungeons.cavern), "a life's arms, Gate kinds and dungeon types fold into the book")
	-- the Monarchs' sets: 24, found with the first piece, and how many of the five (kept in the hand, the bag or put away)
	local Regalia = Loader.require(root.Hunter.Invasion.Regalia)
	local ids = Regalia.PIECES.corrow.fighter
	local function row(): any
		for _, sec in Col.view(pack, lg).sections do
			if sec.id == "regalia" then
				for _, e in sec.entries do
					if e.id == Regalia.setId("corrow", "fighter") then
						return e, sec
					end
				end
			end
		end
		return nil
	end
	local e0, sec0 = row()
	check(sec0 and sec0.total == 24 and sec0.have == 0 and not e0.have, "the Monarchs' sets are in it: " .. (sec0 and sec0.total or 0) .. ", none found")
	life.stash = { ids[2] }
	life.gear = life.gear or {}
	life.gear.arms = ids[1]
	Col.fold(pack, lg, life, {})
	local e1 = row()
	life.stash, life.gear.arms = {}, nil
	Col.fold(pack, lg, life, {})
	local e2 = row()
	life.stash = table.clone(ids)
	Col.fold(pack, lg, life, {})
	local e3, sec3 = row()
	check(e1.have and e1.sub == "2 of 5 pieces" and e2.sub == e1.sub and e3.sub == "All five pieces" and sec3.have == 1, string.format("%s: %s, still so without them, then %s", e1.name, e1.sub, string.lower(e3.sub)))
	life.stash = {}
end

-- ══ 8. PACING ════════════════════════════════════════════════════════════════════════════
print("8. pacing (headless lives)")
local byId = sim.eventsById
local errors, firstErr = 0, nil
local function fight(life: any)
	local guard = 0
	while life.alive and life.battle and guard < 120 do
		guard += 1
		local v = sim:battleView(life)
		local f
		for _, x in (v and v.fighters) or {} do
			if x.me then
				f = x
			end
		end
		local action = "push"
		if f and v.checkpoint and v.checkpoint.reason == "hurt" then
			if (f.recovers or 0) > 0 then
				action = "recover"
			elseif f.hp < f.maxHp * 0.25 then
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
local function answer(life: any, t: any, bold: number)
	local guard = 0
	while life.alive and life.pending and guard < 40 do
		guard += 1
		local ev = byId[life.pending]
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
		for _, i in open do
			if ev.choices[i].go and life.age >= (t.goAge or 0) and Rng.chance(life, bold) then
				pick = i
			end
		end
		-- (an awakened Hunter registers: the licence is the Journal's whole middle; since Rank Day,
		-- the licence comes on Licence Day at 16)
		if string.sub(ev.id, 1, 3) == "aw_" or ev.id == "rd_licence" then
			pick = open[1]
		end
		-- (a careful player goes in rested)
		if ev.choices[pick] and ev.choices[pick].go and t.rested then
			local max = sim:maxHealthOf(life)
			life.stats[sim.vital] = math.max(life.stats[sim.vital], math.floor(max * 0.9))
		end
		t.cards += 1
		sim:choose(life, pick, nil)
		fight(life)
	end
end
local ROUTES = { { name = "ordinary", rank = nil, n = PER * 3 } }
for r = 1, 6 do
	table.insert(ROUTES, { name = LETTER[r] .. "-rank Hunter", rank = r, n = PER })
end
local TRIALS = {}
for r = 1, 6 do
	for i = 1, 3 do
		table.insert(TRIALS, "m_t" .. r .. "_" .. i)
	end
end
local results = {}
local seedN = 0
for _, route in ROUTES do
	local res = { name = route.name, lives = 0, death = 0, done = 0, main = 0, side = 0, gap = 0, maxGap = 0, cards = 0, hunters = 0, at = {}, cardsAt = {}, reached = {}, firstQuest = 0, quests = {} }
	for _ = 1, route.n do
		seedN += 1
		local okRun, err = pcall(function()
			local life = sim:newLife({ seed = 40000 + seedN * 7919, birthEra = "first_gen", district = "seoul_guro", difficulty = "normal" })
			-- an ordinary player picks at random; a Hunter's player trains first, goes into Gates
			-- from 19, and goes in rested
			local t = { cards = 0, goAge = if route.rank then 19 else 0, rested = route.rank ~= nil }
			local first: { [string]: number } = {}
			local firstCards: { [string]: number } = {}
			local readyYears: { [number]: boolean } = {}
			local guard = 0
			local forced = false
			local BOLD = if route.rank then 0.65 else 0.5
			while life.alive and life.age < 75 and guard < 130 do
				guard += 1
				answer(life, t, BOLD)
				if not life.alive then
					break
				end
				-- (Rank Day at 12 measured them already: this route's Hunter is of its own rank)
				if route.rank and not forced and life.flags.rank_day and life.form ~= "human" and not life.pending then
					forced = true
					life.form = "hunter_" .. string.lower(LETTER[route.rank])
				end
				-- a Hunter of this rank: they awaken at 16 the way the world awakens anyone (the
				-- card, the class's leaning; they register)
				if route.rank and life.age >= 16 and not forced and not life.flags.aw_done then
					forced = true
					local cls = AW.classes[1 + seedN % #AW.classes]
					local id = AW.card .. LETTER[route.rank]
					local gw = HW.state(life)
					life.flags.aw_done = true
					life.flags["class_" .. cls.id] = true
					gw.class = cls.id
					for k, n in cls.stats or {} do
						if life.stats[k] then
							life.stats[k] += n
						end
					end
					gw.byEvent[id] = { tokens = { gRank = LETTER[route.rank] .. "-rank", gARank = "a", gClass = cls.name, gCity = "Seoul" } }
					life.flags["hw_on_" .. id] = true
					table.insert(life.queue, id)
					HW.addHistory(life, { kind = "awakened", rank = route.rank, class = cls.id })
				end
				for _, a in (if (life.flags.licensed and life.age >= math.max(18, t.goAge)) then { "bl_roster", "bl_hunter_gym", "bl_roster", "bl_mana_control" } else { "bl_hunter_gym", "bl_mana_control" }) do
					if life.alive and not life.pending and (life.actionsLeft or 0) > 0 then
						sim:doActivity(life, a)
						answer(life, t, BOLD)
					end
				end
				-- (a careful player rests up between years)
				local max = sim:maxHealthOf(life)
				if life.alive and life.stats[sim.vital] < max * 0.5 then
					life.stats[sim.vital] = math.floor(max * 0.75)
				end
				local jr = life.jr
				if jr then
					for id, s in jr.st do
						if (s == "r" or s == "c") and first[id] == nil then
							first[id] = life.age
							firstCards[id] = t.cards
							readyYears[life.age] = true
						end
					end
				end
				Loader.ageUp(sim, life)
			end
			if life.alive then
				J.finish(sim, life)
			end
			local jr = J.state(life)
			res.lives += 1
			res.death += life.age
			if not life.alive and DEBUG then
				print(string.format("      (%s died at %d: %s)", route.name, life.age, tostring(life.cause)))
			end
			res.cards += t.cards
			if life.flags.licensed then
				res.hunters += 1
			end
			local n, main, side = 0, 0, 0
			for id, s in jr.st do
				if s == "r" or s == "c" then
					n += 1
					if D.byId[id].kind == "main" then
						main += 1
					else
						side += 1
					end
					res.quests[id] = (res.quests[id] or 0) + 1
				end
			end
			res.done += n
			res.main += main
			res.side += side
			-- the longest stretch of years with nothing finished (from 7 to the end)
			local gap, best = 0, 0
			for age = 7, life.age do
				if readyYears[age] then
					gap = 0
				else
					gap += 1
					best = math.max(best, gap)
				end
			end
			res.gap += best
			res.maxGap = math.max(res.maxGap, best)
			for _, id in TRIALS do
				if first[id] then
					res.at[id] = (res.at[id] or 0) + first[id]
					res.cardsAt[id] = (res.cardsAt[id] or 0) + firstCards[id]
					res.reached[id] = (res.reached[id] or 0) + 1
				end
			end
		end)
		if not okRun then
			errors += 1
			firstErr = firstErr or tostring(err)
		end
	end
	table.insert(results, res)
end
local function avg(a: number, n: number): string
	return if n > 0 then string.format("%.0f", a / n) else "-"
end
print("    route              lives  died  licensed  quests (main/side)  driest  cards/life")
for _, r in results do
	print(string.format("    %-18s %5d  %4s  %8d  %6s (%s/%s)  %9s y  %10s", r.name, r.lives, avg(r.death, r.lives), r.hunters, avg(r.done, r.lives), avg(r.main, r.lives), avg(r.side, r.lives), avg(r.gap, r.lives), avg(r.cards, r.lives)))
end
print("    the trials (age reached / cards played to it / lives that reached it):")
print("    route              First Light       Proven            Mastery")
for i, r in results do
	if i > 1 then
		local rank = i - 1
		local cells = {}
		for k = 1, 3 do
			local id = "m_t" .. rank .. "_" .. k
			local n = r.reached[id] or 0
			table.insert(cells, string.format("%-17s", if n > 0 then string.format("%s y, %s c (%d)", avg(r.at[id], n), avg(r.cardsAt[id], n), n) else "-"))
		end
		print(string.format("    %-18s %s", r.name, table.concat(cells, " ")))
	end
end
check(errors == 0, "no life errors" .. (if firstErr then " (" .. firstErr .. ")" else ""))
local ord = results[1]
check(ord.lives > 0 and ord.done / ord.lives >= 8, string.format("an ordinary life finishes a handful of quests at least (%s)", avg(ord.done, ord.lives)))
local hunterDone, hunterLives, low = 0, 0, 0
for i = 2, #results do
	hunterDone += results[i].done
	hunterLives += results[i].lives
	if i <= 4 and (results[i].reached["m_t" .. (i - 1) .. "_1"] or 0) == 0 then
		low += 1
	end
end
check(hunterLives > 0 and hunterDone / hunterLives >= 25, string.format("a Hunter's life finishes 25+ quests (%s on average)", avg(hunterDone, hunterLives)))
check(low == 0, "E-, D- and C-rank Hunters reach their own rank's first trial")
local dry = 0
for _, r in results do
	dry = math.max(dry, r.lives > 0 and r.gap / r.lives or 0)
end
check(dry <= 20, string.format("no route goes dry for long on average (the driest averages %.0f years)", dry))

print(string.format("\n%s", if failures == 0 then "The Journey holds: catalog, rewards, crises, gating, reachability, legacy, the book, pacing." else failures .. " failure(s)"))
local _ = fs
process.exit(if failures > 0 then 1 else 0)
