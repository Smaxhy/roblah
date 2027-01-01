--!nocheck
--[[
	THE LONG GAME (Hunter/Progression.luau, server/HunterLive/Progress.luau, client/UI/
	ProgressionPanel.luau):
	  1. the data is sound (Progression.problems: links both ways, every star reachable, no two
	     on top of each other, keystones at the far ends, an awakened name for every move, the
	     titles' ids, names and bonuses)
	  2. Hunter Level: the XP to the next level grows, the road ends at 100, levelOf and totalFor
	     agree, XP past the top stays at the top
	  3. points: one a level after the first, and each title's
	  4. charting: a constellation's first star first, then only stars touching the chart; a
	     class charts only its own constellation beside the Gate; the Gate is shared, so its
	     stars count against every class; a chart that no longer fits gives its newest back
	  5. releasing a constellation: what it costs, and that it empties it
	  6. mastery: the ranks' thresholds, the progress to the next, the awakened form at V (its
	     own name, bigger), and stronger, quicker ranks on the way
	  7. titles: earned when their facts are met, worn for a bonus, how far along one is
	  8. Progression.effective: nothing charted changes no number of any move; a star of damage,
	     of mana, of cooldown changes them; a notable star changes how a kind of move works;
	     cleaning a bad record keeps only what is real
	  9. the live server (stubbed services and a clock the test moves, as tests/abilities_check):
	     a kill, a crystal picked up and a Gate cleared from the inside each give XP and count
	     on the record; moves used in a fight gain mastery; the handlers chart, release and wear
	     a title, and refuse what isn't allowed; a charted star changes a cast's mana and its
	     damage; the record is the player's (profile.Data.hlProg)
	 10. the panel's own stand-in answers like the server, and every technique's text is in
	     plain fight words with MP (no coins, heads, clashes, Willpower or Composure)
		lune run tests/progression_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- (in the game Vector3 is always there: the data modules that hold directions, such as
-- Hunter/WeaponGrips' carry slots, must be loaded with it, or the live server further down is
-- handed plain tables where it asks for vectors)
Loader.globals.Vector3 = roblox.Vector3
Loader.globals.CFrame = roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Abilities = Loader.require(shared.Hunter.Abilities)
local P = Loader.require(shared.Hunter.Progression)

-- ── 1. the data ──
local problems = P.problems()
check(#problems == 0, string.format("the sky, the names and the titles are sound (%d stars, %d titles, %d moves)", #P.nodeList, #P.TITLES, #Abilities.list), table.concat(problems, "; ", 1, math.min(#problems, 6)))
check(#P.nodeList >= 260 and #P.TITLES >= 100, "a long road: 260+ stars and 100+ titles")

-- ── 2. Hunter Level ──
do
	local rising = true
	for L = 2, P.MAX_LEVEL - 1 do
		if not (P.xpFor(L) > P.xpFor(L - 1)) then
			rising = false
		end
	end
	check(rising and P.xpFor(P.MAX_LEVEL) == nil and P.MAX_LEVEL == 1000, string.format("each level needs more XP than the one before (%d at 1, %d at 50, %d at 99, %d at 500, %d at 999), and 1,000 is the top", P.xpFor(1), P.xpFor(50), P.xpFor(99), P.xpFor(500), P.xpFor(999)))
	-- (a record that stood at the old top, 100, still does: the first hundred cost what they did)
	-- (the owner's curve, tuned in Studio: a little quicker to 100, far longer past it)
	check(P.totalFor(100) == 118883, "the first hundred levels cost what the owner set (" .. P.totalFor(100) .. " XP)")
	check(P.xpFor(999) > P.xpFor(99) * 15, "and the road past 100 is far harder")
	local agree = true
	for _, L in { 1, 2, 10, 37, 99, 100 } do
		local lv, into = P.levelOf(P.totalFor(L))
		if lv ~= L or into ~= 0 then
			agree = false
		end
	end
	local total = P.totalFor(P.MAX_LEVEL)
	check(agree and total > 60e6 and total < 100e6, "levelOf and totalFor agree, and the whole road is " .. total .. " XP")
	local top, into, need = P.levelOf(total * 5)
	check(top == 1000 and into == 0 and need == 0, "XP past the top stays at the top")
	-- the soft ceiling by rank (E 150 .. S 900), and the Leveler with none
	local rising2 = true
	for r = 1, 6 do
		if P.ceilingOf(r) <= P.ceilingOf(r - 1) then
			rising2 = false
		end
	end
	check(rising2 and P.ceilingOf(1) == 150 and P.ceilingOf(6) < P.MAX_LEVEL and P.ceilingOf(1, true) == P.MAX_LEVEL, "every rank has a higher ceiling than the one below, S's under the top; the Leveler has none")
	local edge = P.totalFor(P.ceilingOf(1))
	check(P.ceilingGain(0, 500, 1) == 500 and P.ceilingGain(edge, 500, 1) == 50 and P.ceilingGain(edge - 100, 500, 1) == 140, "under the ceiling XP counts in full, past it a tenth, across it each part its own")
	check(P.ceilingGain(edge, 500, 1, true) == 500, "the Leveler's XP counts in full past any rank's ceiling")
	local lv, into2, need2 = P.levelOf(P.totalFor(12) + 30)
	check(lv == 12 and into2 == 30 and need2 == P.xpFor(12), "partway through a level: the level, the XP into it, the XP it needs")
end

-- ── 3. points ──
local st = P.newState()
check(P.points(st) == 0, "a new record has no points")
st.xp = P.totalFor(11)
check(P.points(st) == 10, "one point a level after the first (level 11: 10)")
st.titles.kills_5000 = 1
st.titles.first_strike = 1
check(P.points(st) == 13, "and each title's (a 2-point title and a 1-point one: 13)")

-- ── 4. charting ──
do
	local s = P.newState()
	s.xp = P.totalFor(6) -- 5 points
	local gate = P.trees.general
	local root = P.nodes[gate.root]
	local far = nil
	for _, id in gate.nodes do
		local n = P.nodes[id]
		if not n.root and not table.find(n.links, gate.root) then
			far = id
			break
		end
	end
	local ok1, why1 = P.canAllocate(s, "fighter", far)
	check(not ok1 and why1 ~= nil, "a star that doesn't touch the chart can't be charted (" .. tostring(why1) .. ")")
	check(P.allocate(s, "fighter", gate.root), "a constellation's first star can be")
	local next1 = nil
	for _, id in root.links do
		if P.nodes[id].cost == 1 then
			next1 = id
		end
	end
	check(P.allocate(s, "fighter", next1), "then one touching it")
	check(not P.allocate(s, "fighter", gate.root), "a star can't be charted twice")
	local ok2, why2 = P.canAllocate(s, "fighter", P.trees.mage.root)
	check(not ok2 and string.find(why2 or "", "Mage", 1, true) ~= nil, "a Fighter can't chart the Mage's sky (" .. tostring(why2) .. ")")
	check(P.allocate(s, "fighter", P.trees.fighter.root), "but can chart the Fighter's")
	check(P.available(s, "fighter") == 2 and P.available(s, "mage") == 3, string.format("the Gate is shared, each class keeps its own chart: %d left as a Fighter, %d as a Mage", P.available(s, "fighter"), P.available(s, "mage")))
	check(P.allocate(s, "mage", P.trees.mage.root), "the same record charts the Mage's sky in a Mage's life")
	-- as a Mage, release the Mage's sky and spend it all on the Gate; then come back as a Fighter:
	-- the Fighter's chart no longer fits beside the Gate, and gives back
	P.respec(s, "mage")
	local n = 0
	while P.available(s, "mage") > 0 and n < 40 do
		n += 1
		local done = false
		for _, id in gate.nodes do
			if not done and P.canAllocate(s, "mage", id) then
				done = P.allocate(s, "mage", id)
			end
		end
		if not done then
			break
		end
	end
	local before = #s.alloc.fighter
	local gave = P.fit(s, "fighter")
	check(P.available(s, "fighter") >= 0 and gave >= 1 and #s.alloc.fighter == before - gave, string.format("a class's chart that no longer fits beside the Gate gives its newest stars back (%d)", gave))
	-- no points, no star
	local poor = P.newState()
	check(not P.canAllocate(poor, "fighter", gate.root), "with no points there is nothing to chart")
	-- an unawakened civilian charts the Gate only
	local civ = P.newState()
	civ.xp = P.totalFor(3)
	check(P.classKey(nil) == "none" and P.allocate(civ, "none", gate.root) and not P.canAllocate(civ, "none", P.trees.healer.root), "an unawakened life charts the Gate alone")
end

-- ── 5. releasing ──
do
	local s = P.newState()
	s.xp = P.totalFor(20)
	local gate = P.trees.general
	local queue, seen = { gate.root }, { [gate.root] = true }
	while #queue > 0 and P.available(s, "none") > 0 do
		local id = table.remove(queue, 1)
		if P.allocate(s, "none", id) then
			for _, o in P.nodes[id].links do
				if not seen[o] then
					seen[o] = true
					table.insert(queue, o)
				end
			end
		end
	end
	local spent = P.spent(s, "general")
	local cost = P.respecCost(s, "general")
	check(spent > 10 and cost.shards == 10 + spent and cost.money == 4 + math.ceil(spent / 2), string.format("releasing a constellation costs shards or money by what's charted in it (%d points: %d shards or %dM won)", spent, cost.shards, cost.money))
	local back = P.respec(s, "general")
	check(back == spent and #s.alloc.general == 0 and P.available(s, "none") == P.points(s), "and gives every point back")
end

-- ── 6. mastery ──
do
	local M = P.MASTERY
	local r = {}
	for i, need in M.need do
		r[i] = P.masteryRank(need)
	end
	check(P.masteryRank(nil) == 1 and P.masteryRank(M.need[2] - 0.1) == 1 and r[2] == 2 and r[5] == 5 and r[10] == 10 and P.masteryRank(1e6) == 10 and M.awaken == 5, "ranks I to X at their thresholds; it awakens at V")
	local cl = Abilities.byId.cleave
	local x5, x10 = P.effective(cl, nil, nil, 5, "fighter"), P.effective(cl, nil, nil, 10, "fighter")
	check(x10.evolved and x10.mult > x5.mult and math.abs(x10.mult - cl.mult * M.power[10]) < 1e-3, string.format("past the awakening VI to X make it stronger again (V x%.2f, X x%.2f)", x5.mult / cl.mult, x10.mult / cl.mult))
	local rank, into, need = P.masteryProgress(M.need[3] + 5)
	check(rank == 3 and into == 5 and need == M.need[4] - M.need[3], "the way to the next rank")
	local cleave = Abilities.byId.cleave
	local v3 = P.effective(cleave, nil, nil, 3, "fighter")
	check(math.abs(v3.mult - cleave.mult * M.power[3]) < 1e-3 and v3.cd < cleave.cd, string.format("rank III hits harder and comes back sooner (x%.3f -> x%.3f, %gs -> %gs)", cleave.mult, v3.mult, cleave.cd, v3.cd))
	local v5 = P.effective(cleave, nil, nil, 5, "fighter")
	check(v5.evolved and v5.name == P.evolvedName("cleave") and v5.name ~= cleave.name and v5.baseName == cleave.name, "at V it awakens: " .. cleave.name .. " -> " .. v5.name)
	local bigger = false
	for _, key in { "range", "radius", "width" } do
		if type(cleave[key]) == "number" and v5[key] > cleave[key] then
			bigger = true
		end
	end
	check(bigger and v5.mult > v3.mult, "and it's bigger and stronger")
	-- (the user: "a new mode that is much bigger and stronger") half again as big, at least half
	-- again as strong as rank I, more of it, longer stuns (since the one damage model, Hunter/Scaling:
	-- half again as big, more of it, and three tenths stronger, so no build runs away)
	local v1 = P.effective(cleave, nil, nil, 1, "fighter")
	local much = v5.mult >= v1.mult * 1.25 and (v5.range or 0) >= (v1.range or 0) * 1.45 and v5.awakenedMode == true
	check(much, string.format("the awakened mode is MUCH bigger and stronger (x%.2f damage, x%.2f reach)", v5.mult / v1.mult, (v5.range or 1) / (v1.range or 1)))
	local volley = nil
	for _, ab in Abilities.list do
		if ab.shape == "volley" and ab.count and ab.stun == nil then
			volley = ab
			break
		end
	end
	local vv = volley and P.evolved(volley)
	check(vv ~= nil and vv.count >= volley.count + 2, "an awakened volley looses more", volley and volley.id)
	-- (the first move that stuns all round it: which one that is changes as moves are remade)
	local stunner = nil
	for _, ab in Abilities.list do
		if ab.stun and ab.radius then
			stunner = ab
			break
		end
	end
	local sv = stunner and P.evolved(stunner)
	check(sv ~= nil and (sv.stun or 0) > stunner.stun and (sv.radius or 0) > stunner.radius, "an awakened stun holds longer and reaches further", stunner and stunner.id)
	check(#Abilities.AWAKENED.fire.core == 3 and Abilities.colorOf("fire", "core", true)[1] ~= Abilities.colorOf("fire", "core")[1], "its colors are its awakened palette's")
	local named, unique = 0, {}
	local dupes = 0
	for _, ab in Abilities.list do
		local n = P.evolvedName(ab.id)
		if n then
			named += 1
			if unique[n] then
				dupes += 1
			end
			unique[n] = true
		end
	end
	check(named == #Abilities.list and dupes == 0, string.format("every move (%d) has its own awakened name", named))
	local tq = 0
	for _, ab in Abilities.list do
		if ab.technique and P.handNamed[ab.id] == P.evolvedName(ab.id) then
			tq += 1
		end
	end
	check(tq >= 70, "the techniques' awakened names are written by hand (" .. tq .. ")")
end

-- ── 7. titles ──
do
	local s = P.newState()
	s.stats = { kills = 30, k3 = 1 }
	local new = P.earnTitles(s, P.facts(s, "fighter"), 5)
	check(table.find(new, "first_strike") ~= nil and table.find(new, "kills_25") ~= nil and table.find(new, "slay_c") ~= nil and not table.find(new, "kills_100"), "titles are earned when their facts are met (" .. table.concat(new, ", ") .. ")")
	check(#P.earnTitles(s, P.facts(s, "fighter"), 6) == 0, "and only once")
	local have, need = P.titleProgress(P.titleById.kills_100, P.facts(s, "fighter"))
	check(have == 30 and need == 100, "how far along one is: 30 / 100")
	local B0 = P.bonuses(s, "fighter")
	s.title = "kills_25"
	local B1 = P.bonuses(s, "fighter")
	check(B0.attack == 0 and math.abs(B1.attack - 0.03) < 1e-9, "a title worn gives its bonus (Cordon Hand: +3% weapon attacks)")
	s.title = "kills_5000"
	local B2 = P.bonuses(s, "fighter")
	check(B2.dmg == 0, "an unearned title gives nothing, even if a save says it's worn")
end

-- ── 7a. the open world's titles: the arcs, the Big Hunt, Red Gates and Double Dungeons, the
-- Association's standing, a guild war won, the class upgrades ──
do
	local want = {
		queensbane = { "Queensbane", "queensbane", 1 }, crownbreaker = { "Crownbreaker", "crownbreaker", 1 },
		firstlight = { "First Light", "firstlight", 1 }, lullaby = { "Lullaby", "lullaby", 1 },
		hunt_top3 = { nil, "huntTop3", 1 }, red_clear_1 = { nil, "redClears", 1 }, double_clear_1 = { nil, "doubleClears", 1 },
		war_win_1 = { nil, "warWins", 1 },
		assoc_2 = { nil, "assocTier", 2 }, assoc_3 = { nil, "assocTier", 3 }, assoc_4 = { nil, "assocTier", 4 }, assoc_5 = { nil, "assocTier", 5 }, assoc_6 = { nil, "assocTier", 6 },
		up_1 = { nil, "upTier", 1 }, up_2 = { nil, "upTier", 2 }, up_3 = { nil, "upTier", 3 },
	}
	local bad = {}
	for id, w in want do
		local t = P.titleById[id]
		if not t then
			table.insert(bad, id .. ": missing")
		elseif (w[1] and t.name ~= w[1]) or t.need[w[2]] ~= w[3] or type(t.how) ~= "string" or #t.how < 12 or t.desc == "." or next(t.bonus) == nil then
			table.insert(bad, id .. ": name, how, need or bonus")
		end
	end
	check(#bad == 0, "Queensbane, Crownbreaker and the open world's titles are real titles, each saying how it's earned", table.concat(bad, "; "))
	-- each is earned by its own fact and nothing less
	local s = P.newState()
	local f0 = P.facts(s, "fighter")
	local none = P.earnTitles(s, f0, 1)
	local early = {}
	for _, id in none do
		if want[id] then
			table.insert(early, id)
		end
	end
	check(#early == 0 and f0.upTier == 0, "a new record holds none of them", table.concat(early, ", "))
	s.stats.queensbane = 1
	local q = P.earnTitles(s, P.facts(s, "fighter"), 2)
	check(#q == 1 and q[1] == "queensbane", "first on Saltwind Island: Queensbane", table.concat(q, ", "))
	s.stats.crownbreaker, s.stats.huntTop3, s.stats.redClears, s.stats.doubleClears, s.stats.warWins = 1, 1, 1, 1, 1
	local more = P.earnTitles(s, P.facts(s, "fighter"), 3)
	table.sort(more)
	check(table.concat(more, ",") == "crownbreaker,double_clear_1,hunt_top3,red_clear_1,war_win_1", "Crownbreaker, a Big Hunt's top three, a first Red Gate, a first Double Dungeon, a guild war won", table.concat(more, ","))
	local f = P.facts(s, "fighter")
	f.assocTier = 3
	local assoc = P.earnTitles(s, f, 4)
	table.sort(assoc)
	check(table.concat(assoc, ",") == "assoc_2,assoc_3", "the Association's standing: a title for each tier reached (Trusted Member: two so far)", table.concat(assoc, ","))
	f.assocTier = 6
	check(#P.earnTitles(s, f, 5) == 3 and s.titles.assoc_6 ~= nil, "to the top: Pillar")
	s.up = { fighter = 2 }
	local ups = P.earnTitles(s, P.facts(s, "fighter"), 6)
	table.sort(ups)
	check(P.facts(s, "fighter").upTier == 2 and table.concat(ups, ",") == "up_1,up_2", "the class upgrades: Ascended at S+, Sovereign at SS+", table.concat(ups, ","))
	s.up.mage = 3
	check(table.concat(P.earnTitles(s, P.facts(s, "mage"), 7), ",") == "up_3", "and the last at SSS+, whichever class holds it")
	local c = P.clean(s)
	check(c.titles.queensbane ~= nil and c.titles.up_3 ~= nil and c.stats.queensbane == 1, "and a saved record keeps them")
end

-- ── 7b. the ascendant stars (the endgame) and the reworked titles ──
do
	local st = P.newState()
	st.xp = P.totalFor(250)
	local key = "fighter"
	local first = P.ASC_ORDER.general[1]
	local ok0, why0 = P.canAscend(st, key, first)
	check(not ok0 and string.find(tostring(why0), "Chart") ~= nil, "an ascendant star waits for its sky to be charted first (" .. tostring(why0) .. ")")
	-- chart the Gate's sky
	local q, seen = { P.trees.general.root }, { [P.trees.general.root] = true }
	while #q > 0 and P.charted(st, "general") < P.ASC_SKY do
		local sid = table.remove(q, 1)
		if P.allocate(st, key, sid) then
			for _, o in P.nodes[sid].links do
				if not seen[o] then
					seen[o] = true
					table.insert(q, o)
				end
			end
		end
	end
	local before = P.available(st, key)
	check(P.ascend(st, key, first) and P.ascRank(st, first) == 1 and P.available(st, key) == before - P.ASC_COST, "then it rises a rank for its points")
	local ok2 = P.ascend(st, key, first)
	local ok3, why3 = P.ascend(st, key, first)
	check(ok2 and not ok3 and string.find(tostring(why3), "300") ~= nil, "each rank needs a higher Hunter Level (" .. tostring(why3) .. ")")
	local B = P.bonuses(st, key)
	check(math.abs(B.dmg - 2 * P.ascendant[first].effect.dmg) < 1e-9 or B.dmg >= 2 * (P.ascendant[first].effect.dmg or 0), "and every rank adds its effect again")
	local ok4 = P.ascend(st, key, P.ASC_ORDER.mage[1])
	check(not ok4, "a class's ascendant stars are that class's alone")
	local clean = P.clean({ asc = { [first] = 99, nope = 3, [P.ASC_ORDER.mage[1]] = "x" } })
	check(clean.asc[first] == P.ASC_RANKS and clean.asc.nope == nil and clean.asc[P.ASC_ORDER.mage[1]] == nil, "a saved climb is made safe (known stars, ranks I to X)")
	local n = P.respec(st, "general")
	check(n > 0 and P.ascRank(st, first) == 0, "releasing a constellation gives its ascendant ranks back too")
	-- the sky and the climb fill the road: a class's whole chart costs most of the points to 1,000
	-- (what one Hunter can chart: the Gate's sky, their class's, and their own subclass's tree;
	-- the other two subclasses' trees are never theirs: Hunter/SkillFilter)
	local cost = 0
	local oneSub = Loader.require(shared.Hunter.Subclasses).byClass.fighter[1].id
	for _, tree in { "general", "fighter" } do
		for _, sid in P.trees[tree].nodes do
			local node = P.nodes[sid]
			if node.sub == nil or node.sub == oneSub then
				cost += node.cost
			end
		end
		cost += #P.ASC_ORDER[tree] * P.ASC_COST * P.ASC_RANKS
	end
	check(cost >= 600 and cost <= 1000, "the whole sky and its ascendant ring cost " .. cost .. " points: they fill the road to Level 1,000")
	-- titles: every one says how it's earned and what it gives, in a group
	local groups = {}
	for _, g in P.TITLE_GROUPS do
		groups[g[1]] = 0
	end
	local bad = {}
	for _, t in P.TITLES do
		if type(t.how) ~= "string" or #t.how < 8 or type(t.desc) ~= "string" or #t.desc < 4 or groups[t.group] == nil then
			table.insert(bad, t.id)
		else
			groups[t.group] += 1
		end
	end
	check(#bad == 0, "every title says how to earn it and what it gives, in a group", table.concat(bad, ", "))
	local thin = {}
	for g, c in groups do
		if c < 3 then
			table.insert(thin, g)
		end
	end
	check(#thin == 0, "every group of titles has at least three", table.concat(thin, ", "))
	local endgame = 0
	for _, t in P.TITLES do
		for k, v in t.need do
			if (k == "level" and v > 100) or k == "ascRanks" or k == "mastered" or k == "enchanted" or k == "raidBosses" or k == "lifeLeveler" then
				endgame += 1
			end
		end
	end
	check(endgame >= 15, endgame .. " titles for the endgame (levels past 100, the climb, mastery X, enchanted and raid bosses, the Leveler)")
end

-- ── 8. effective ──
do
	-- nothing charted, rank I, no title: every number of every move is exactly its own
	local changed = {}
	for _, ab in Abilities.list do
		local v = P.effective(ab, nil, nil, 1, ab.class)
		for key, x in ab do
			if type(x) == "number" and v[key] ~= x then
				table.insert(changed, ab.id .. "." .. key)
			end
		end
	end
	check(#changed == 0, "with nothing charted every move is cast exactly as written (" .. #Abilities.list .. " moves)", table.concat(changed, ", ", 1, math.min(#changed, 8)))
	-- a record with a damage star, a mana star and a cooldown star
	local s = P.newState()
	s.xp = P.totalFor(40)
	local function starWith(tree: string, pred): string?
		for _, id in P.trees[tree].nodes do
			if pred(P.nodes[id]) then
				return id
			end
		end
		return nil
	end
	-- (charted along a path from the first star, so the chart stays joined up)
	local function chartTo(tree: string, target: string)
		local prev = { [P.trees[tree].root] = false }
		local queue = { P.trees[tree].root }
		while #queue > 0 do
			local id = table.remove(queue, 1)
			if id == target then
				break
			end
			for _, o in P.nodes[id].links do
				if prev[o] == nil then
					prev[o] = id
					table.insert(queue, o)
				end
			end
		end
		local path = {}
		local at = target
		while at do
			table.insert(path, 1, at)
			at = prev[at] or nil
		end
		for _, id in path do
			if not P.has(s, id) then
				assert(P.allocate(s, "mage", id), "couldn't chart " .. id)
			end
		end
	end
	local costStar = starWith("general", function(n)
		return n.effect and n.effect.cost and n.effect.cost > 0
	end)
	local dmgStar = starWith("general", function(n)
		return n.effect and n.effect.dmg and n.effect.dmg > 0
	end)
	local split = nil
	for _, id in P.trees.mage.nodes do
		if P.nodes[id].code == "split_bolt" then
			split = id
		end
	end
	chartTo("general", costStar)
	chartTo("general", dmgStar)
	chartTo("mage", split)
	local B, mods = P.bonuses(s, "mage")
	local bolt = Abilities.byId.mana_bolt
	local v = P.effective(bolt, B, mods, 1, "mage")
	check(v.mult > bolt.mult, string.format("charted damage hits harder (x%.3f -> x%.3f)", bolt.mult, v.mult))
	local big = Abilities.byId.cataclysm
	local vBig = P.effective(big, B, mods, 1, "mage")
	check(vBig.mana < big.mana and B.cost > 0, string.format("charted mana costs less (%s: %d -> %d MP)", big.name, big.mana, vBig.mana))
	check(bolt.splash == nil and type(v.splash) == "number", "a notable star changes how a kind of move works (Split Bolt: a single bolt now bursts where it lands)")
	check(bolt.splash == nil and bolt.mult == Abilities.byId.mana_bolt.mult, "and the move itself is never changed")
	local lines = P.effectLines({ dmg = 0.05, crit = 0.03, cdSlot = { Q = 0.1 } })
	check(#lines == 3 and string.find(lines[2], "telling blow", 1, true) ~= nil, "every bonus says itself in words (" .. table.concat(lines, "; ") .. ")")
	-- cleaning a bad record
	local bad = {
		xp = -5, shards = "lots", alloc = { general = { "g_99999", dmgStar, 7 }, fighter = { P.trees.mage.root } , nowhere = { "x" } },
		mastery = { cleave = 40, nonsense = 9, fireball = -3 }, titles = { kills_25 = 1, fake = 1 }, title = "fake", stats = { kills = 1e99 },
	}
	local c = P.clean(bad)
	check(c.xp == 0 and c.shards == 0 and #c.alloc.general == 0 and #c.alloc.fighter == 0 and c.alloc.nowhere == nil, "cleaning a bad record keeps no stray stars (a star with nothing charted under it goes too)")
	check(c.mastery.cleave == 40 and c.mastery.nonsense == nil and c.mastery.fireball == nil and c.titles.kills_25 and not c.titles.fake and c.title == nil and c.stats.kills <= 1e9, "only real moves, real titles, sane numbers")
	check(P.clean(nil).xp == 0 and P.clean("junk").xp == 0, "and no record at all is a new one")
end

-- ── 9. the live server ──
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local EVENTS = { Activated = true, MouseButton1Click = true, MouseEnter = true, MouseLeave = true, Changed = true, FocusLost = true, Died = true, Running = true, StateChanged = true, Triggered = true, DescendantAdded = true, SelectionGained = true, InputBegan = true }
local serverLog = { all = {}, one = {}, onServer = nil }
local REMOTE = {
	FireAllClients = function(_, data)
		table.insert(serverLog.all, data)
	end,
	FireClient = function(_, _player, data)
		table.insert(serverLog.one, data)
	end,
	OnServerEvent = { Connect = function(_, fn)
		serverLog.onServer = fn
		return { Disconnect = function() end, Connected = true }
	end },
}
local METHODS = {
	PivotTo = function(model, cf)
		local pp = model.PrimaryPart
		if pp then
			local delta = cf * pp.CFrame:Inverse()
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = delta * d.CFrame
				end
			end
		end
	end,
	GetPivot = function(model)
		return if model.PrimaryPart then model.PrimaryPart.CFrame else roblox.CFrame.new()
	end,
	MoveTo = function() end,
	SetNetworkOwner = function() end,
	TakeDamage = function(hum, n)
		hum.Health = math.max(0, hum.Health - n)
	end,
	LoadAnimation = function()
		return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, Looped = false }
	end,
}
local wrap
local function wrapOut(v: any): any
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do
			out[k] = if typeof(x) == "Instance" then wrap(x) else x
		end
		return out
	end
	return v
end
local function wrapAll(...)
	local out = table.pack(...)
	for i = 1, out.n do
		out[i] = wrapOut(out[i])
	end
	return table.unpack(out, 1, out.n)
end
local PROXY_META_EQ = function(a, b)
	return unwrap(a) == unwrap(b)
end
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = PROXY_META_EQ,
		__index = function(_, k)
			if EVENTS[k] then
				return signal
			end
			if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then
				return function()
					return signal
				end
			end
			if REMOTE[k] then
				return REMOTE[k]
			end
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			local okGet, v = pcall(function()
				return real[k]
			end)
			if not okGet then
				local stub = METHODS[k]
				if stub then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = unwrap(args[i])
						end
						return wrapAll(stub(real, table.unpack(args, 1, args.n)))
					end
				end
				error(v, 2)
			end
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapAll(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end,
		__newindex = function(_, k, v)
			if k == "Position" and real:IsA("BasePart") then
				local cf = real.CFrame
				real.CFrame = roblox.CFrame.new(v) * (cf - cf.Position)
				return
			end
			real[k] = unwrap(v)
		end,
	})
end
local queue = {}
local warnings = {}
local fakeNow = 1000
local waits, waitedAt = 0, 0
Loader.globals = {
	Instance = { new = function(className, parent)
		local r = I.new(className)
		if parent then
			r.Parent = unwrap(parent)
		end
		return wrap(r)
	end },
	UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	RaycastParams = { new = function()
		return {}
	end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = {
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		delay = function(t, f, ...)
			table.insert(queue, { t = fakeNow + t, f = f, args = table.pack(...) })
		end,
		wait = function(n)
			-- (work runs in one go here, so a wait takes no time; but a loop that waits for something, again
			-- and again at one moment, gets its time, and so comes to its own end)
			if waitedAt ~= fakeNow then
				waitedAt, waits = fakeNow, 0
			end
			waits += 1
			if waits > 50 then
				fakeNow += math.max(tonumber(n) or 0, 1 / 60)
				waitedAt = fakeNow
			end
			return 0
		end,
	},
	os = setmetatable({ clock = function()
		return fakeNow
	end }, { __index = os }),
	Random = { new = function(seed)
		local st = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a, b)
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end },
}
-- (delayed work runs once the clock has passed it)
local function flush()
	local n = 0
	while n < 20000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local job = queue[1]
		if not job or job.t > fakeNow then
			break
		end
		table.remove(queue, 1)
		job.f(table.unpack(job.args, 1, job.args.n))
		n += 1
	end
end

do
	process.env.LIFESIM_PACK = "BitLeveling"
	local Config = Loader.require(shared.Config)
	Config.pack = "BitLeveling"
	Config.hunterLive = Config.hunterLive or {}
	Config.hunterLive.civilians = 2
	Config.hunterLive.firstDelay = 1e9
	local Engine = Loader.require(shared.Engine)
	local pack = Loader.pack(shared)
	local sim = Engine.Sim.new(pack)
	local HW = Engine.HunterWorld
	local rsReal = I.new("Folder")
	local remotes = I.new("Folder")
	remotes.Name = "Remotes"
	Loader.attach(shared, "Remotes", remotes)
	local wsReal = I.new("Workspace")
	local player: any = { UserId = 7, Name = "Hunter", DisplayName = "Hunter", Parent = wsReal, Character = nil }
	local heartbeat = nil
	local function serviceProxy(real: any, extra: any): any
		local proxy = setmetatable({}, { __index = function(_, k)
			if extra[k] ~= nil then
				return extra[k]
			end
			local v = real[k]
			if type(v) == "function" then
				return function(_, ...)
					return v(real, ...)
				end
			end
			return v
		end })
		REAL[proxy] = real
		return proxy
	end
	local services = {
		Debris = { AddItem = function() end }, -- (a building brought down in the invasion smokes for a while)
		Players = { GetPlayers = function()
			return { player }
		end, GetPlayerByUserId = function(_, uid)
			return if uid == player.UserId then player else nil
		end, PlayerRemoving = signal, PlayerAdded = signal },
		ReplicatedStorage = serviceProxy(rsReal, { WaitForChild = function()
			return shared
		end }),
		RunService = { Heartbeat = { Connect = function(_, fn)
			heartbeat = fn
			return { Disconnect = function() end }
		end }, RenderStepped = signal, IsStudio = function()
			return false
		end },
		InsertService = {},
		TextService = {},
		HttpService = { GenerateGUID = function()
			return "guid-" .. tostring(math.random(1, 1e9))
		end },
		-- (the owner's Studio code: a tween on an enchanted boss's aura, the clock read from
		-- the global `workspace`)
		TweenService = { Create = function()
			return { Play = function() end, Cancel = function() end, Completed = signal }
		end },
		Workspace = serviceProxy(wsReal, { Raycast = function()
			return nil
		end, GetServerTimeNow = function()
			return fakeNow
		end, GetPartBoundsInRadius = function()
			return {}
		end, GetPartBoundsInBox = function()
			return {}
		end }),
	}
	Loader.globals.workspace = services.Workspace
	Loader.globals.game = { GetService = function(_, name)
		return services[name] or {}
	end }
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local okReq, Live = pcall(Loader.require, server.HunterLive)
	check(okReq, "server/HunterLive loads", Live)
	-- a C-rank Fighter some years in, with a real life (a raid card can be walked into)
	local session = { openingFinished = true, profile = { Data = {} } }
	local function hunter(seed: number): any
		local l = sim:newLife({ seed = seed, difficulty = "normal" })
		l.age, l.year, l.form = 26, 8, "hunter_c"
		l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
		l.pending, l.queue, l.scheduled = nil, {}, {}
		for _, k in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			l.stats[k] = 150
		end
		l.stats.vitality = sim:maxHealthOf(l)
		HW.state(l).mode = "normal"
		session.profile.Data.life = l
		return l
	end
	local life = hunter(9191)
	local pushed = {}
	local S = {
		Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {},
		sessions = { [player] = session },
		pushTo = function(_, res)
			table.insert(pushed, res)
		end,
		lifeResponse = function()
			return { ok = true }
		end,
	}
	local okInstall, errInstall = false, nil
	if okReq then
		okInstall, errInstall = pcall(Live.install, S)
	end
	check(okInstall and heartbeat ~= nil and S.HunterLive and S.HunterLive.progress ~= nil, "the live server installs, with the long game", errInstall)
	if not (okInstall and heartbeat and S.HunterLive and S.HunterLive.progress) then
		print("\nprogression_check: " .. (fails + 1) .. " failed")
		process.exit(1)
	end
	local H = S.handlers
	local Npcs = Loader.require(server.HunterLive.Npcs)
	local function step(n: number)
		for _ = 1, n do
			fakeNow += 0.25
			heartbeat(0.25)
			flush()
		end
	end
	local function progMsgs(from: number, why: string?): { any }
		local out = {}
		for k = from + 1, #serverLog.one do
			local d = serverLog.one[k]
			if type(d) == "table" and type(d.prog) == "table" and (why == nil or d.prog.why == why) then
				table.insert(out, d.prog)
			end
		end
		return out
	end
	local function rec(): any
		return session.profile.Data.hlProg
	end

	check(type(H.hwProg) == "function" and type(H.hwProgChart) == "function" and type(H.hwProgRelease) == "function" and type(H.hwProgTitle) == "function", "the handlers are there: hwProg, hwProgChart, hwProgRelease, hwProgTitle")
	local v0 = H.hwProg(player, session)
	check(v0 and v0.ok and v0.prog.level == 1 and v0.prog.xp == 0 and v0.prog.classKey == "fighter" and type(rec()) == "table", "a new player starts at Hunter Level 1, and the record is on the profile (profile.Data.hlProg)")

	-- walking out: the record goes to the client
	local n0 = #serverLog.one
	H.hwWalk(player, session, { on = true })
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	check(ch ~= nil and hum ~= nil and root ~= nil, "a Hunter walks out into the city")
	local joined = progMsgs(n0)
	check(#joined >= 1 and type(joined[1].view) == "table" and joined[1].view.level == 1, "and the client is sent the record")
	do
		-- (a stat counts both ways: behind what a C-rank usually has is less health, ahead is more;
		-- Scaling.health says how much; what is worn may add a fifth at most)
		local Sc = Loader.require(shared.Hunter.Scaling)
		local life = session.profile.Data.life
		local vit = sim:maxHealthOf(life) * 0.22 + ((life.trained or {}).vitality or 0) -- (server/HunterLive/Power: VITAL_SHARE)
		local own, usual = Sc.health(3, vit, 0, "fighter"), Sc.health(3, Sc.usual("fighter", 3, "vitality"), 0, "fighter")
		check(hum.MaxHealth >= own - 1 and hum.MaxHealth <= own * 1.2 and own > usual * 0.6 and own < usual * 1.6, string.format("with nothing charted a C-rank's body is a C-rank's, and what its Vitality adds or lacks (%d; by its %d Vitality %d, the usual one %d)", hum.MaxHealth, vit, own, usual))
	end

	-- a kill
	for _, m in table.clone(Npcs.monsters) do
		Npcs.removeMonster(m)
	end
	local function monsterAhead(rank: number): any
		local m = Npcs.spawnMonster(rank, roblox.Vector3.new(0, 0, -5), 1)
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		m.model:PivotTo(roblox.CFrame.new(0, 4 * m.def.size + 1, -5))
		return m
	end
	local m = monsterAhead(3)
	m.hum.Health = 1
	local xp0 = rec().xp
	local nK = #serverLog.one
	fakeNow += 3
	serverLog.onServer(player, "attack")
	flush()
	fakeNow += 0.6 -- (the swing's wind-up: the blow lands at its end)
	flush()
	local kills = progMsgs(nK, "kill")
	check(m.hum.Health <= 0 and #kills == 1 and kills[1].gain == P.XP.kill[3] and rec().xp == xp0 + P.XP.kill[3], string.format("putting down a C-rank monster gives %d XP (%s)", P.XP.kill[3], tostring(kills[1] and kills[1].gain)))
	check(rec().stats.kills == 1 and rec().stats.k3 == 1, "and counts on the record: a kill, a C-rank one")
	check(rec().titles.first_strike ~= nil and rec().title == "first_strike" and kills[1].titles and table.find(kills[1].titles, "first_strike"), "the first kill earns a title, worn at once since none was")
	-- a second blow on a dead monster gives nothing more
	local xp1 = rec().xp
	fakeNow += 3
	serverLog.onServer(player, "attack")
	flush()
	fakeNow += 0.6 -- (the swing's wind-up: the blow lands at its end)
	flush()
	check(rec().xp == xp1, "a monster is only worth its XP once")

	-- a crystal picked up
	local C = S.HunterLive.crystals
	C.drop(roblox.Vector3.new(0, 0, -2), 4, 0)
	local crystal = nil
	for _, c in C.folder:GetChildren() do
		if c.Name == "ManaCrystal" then
			crystal = c
		end
	end
	local nC = #serverLog.one
	local shards0, xp2 = rec().shards, rec().xp
	local money0 = life.money
	-- (a B-rank monster's crystal is often a lower one: Hunter/Drops.grade; this one pays as what it is)
	local cr = crystal:GetAttribute("Rank")
	C.pickUp(player, crystal)
	local got = progMsgs(nC, "crystal")
	check(crystal ~= nil and #got == 1 and rec().xp == xp2 + got[1].gain and got[1].gain >= P.XP.crystal[cr], string.format("picking up a B-rank monster's crystal gives its XP (%s)", tostring(got[1] and got[1].gain)))
	check(rec().shards == shards0 + P.SHARDS.crystal[cr] and rec().stats.crystals == 1 and life.money > money0, "and mana shards on the record, and money in the life")
	-- one too far away can't be picked up
	C.drop(roblox.Vector3.new(80, 0, 80), 2, 0)
	local farAway = nil
	for _, c in C.folder:GetChildren() do
		if c.Name == "ManaCrystal" then
			farAway = c
		end
	end
	local xp3 = rec().xp
	C.pickUp(player, farAway)
	check(rec().xp == xp3 and farAway.Parent ~= nil, "a crystal out of reach stays where it is")

	-- moves used in a fight gain mastery (and a little XP); out of a fight they don't
	local slot, id = nil, nil
	local bar = H.hwSkillBar(player, session, nil).bar
	for _, sl in { "Q", "E", "R" } do
		if bar.slots[sl] then
			slot, id = sl, bar.slots[sl]
			break
		end
	end
	local target = monsterAhead(2)
	target.hum.MaxHealth, target.hum.Health = 1e6, 1e6
	local mp0 = rec().mastery[id] or 0
	fakeNow += 100
	serverLog.onServer(player, "skill", { slot = slot })
	fakeNow += 2
	step(2)
	local mp1 = rec().mastery[id] or 0
	check(id ~= nil and mp1 > mp0 and rec().stats.casts >= 1, string.format("a move used in a fight gains mastery (%s: %g -> %g)", tostring(id), mp0, mp1))
	for _, mm in table.clone(Npcs.monsters) do
		Npcs.removeMonster(mm)
	end
	fakeNow += 100
	serverLog.onServer(player, "skill", { slot = slot })
	fakeNow += 2
	step(2)
	check((rec().mastery[id] or 0) == mp1, "with nothing to fight, using a move teaches nothing")
	-- mastery points pile up to V: the move awakens, and the server says so
	rec().mastery[id] = P.MASTERY.need[5] - 0.5
	monsterAhead(2).hum.Health = 1e6
	local nA = #serverLog.one
	fakeNow += 100
	serverLog.onServer(player, "skill", { slot = slot })
	fakeNow += 2
	step(2)
	local woke = nil
	for _, msg in progMsgs(nA) do
		if msg.mastery and msg.mastery.awakened then
			woke = msg.mastery
		end
	end
	check(woke ~= nil and woke.rank == 5 and woke.name == P.evolvedName(id), "at V the move awakens, and the player is told its new name (" .. tostring(woke and woke.name) .. ")")
	-- and the awakened form is what the server casts
	local abilityFx = nil
	local nF = #serverLog.all
	fakeNow += 100
	serverLog.onServer(player, "skill", { slot = slot })
	flush()
	for k = nF + 1, #serverLog.all do
		if serverLog.all[k].fx == "ability" then
			abilityFx = serverLog.all[k]
		end
	end
	local baseAb = Abilities.byId[id]
	local wider = abilityFx and ((abilityFx.range or 0) > (baseAb.range or 0) or (abilityFx.radius or 0) > (baseAb.radius or 0))
	check(abilityFx ~= nil and wider, "and the awakened form is the one cast: bigger than the move as written")
	check(abilityFx ~= nil and abilityFx.awakened == true, "and everyone is told it's the awakened mode (drawn in its own colors)")

	-- the handlers: chart, release, wear; and refusals
	rec().xp = P.totalFor(15)
	local v1 = H.hwProg(player, session).prog
	local free = v1.available
	check(free >= 14, "fifteen levels in: " .. free .. " points to chart")
	local r1 = H.hwProgChart(player, session, { star = P.trees.mage.root })
	check(r1.ok == false and type(r1.error) == "string", "a Fighter can't chart the Mage's sky (" .. tostring(r1.error) .. ")")
	local r2 = H.hwProgChart(player, session, { star = "no_such_star" })
	local r3 = H.hwProgChart(player, session, { star = 7 })
	local r4 = H.hwProgChart(player, session, "nonsense")
	check(r2.ok == false and r3.ok == false and r4.ok == false, "nonsense is refused")
	-- chart the Gate toward its cost stars, then the Fighter's first ones
	local function chartAll(tree: string, want: number)
		local q, seen = { P.trees[tree].root }, { [P.trees[tree].root] = true }
		local done = 0
		while #q > 0 and done < want do
			local sid = table.remove(q, 1)
			local res = H.hwProgChart(player, session, { star = sid })
			if res.ok then
				done += 1
				for _, o in P.nodes[sid].links do
					if not seen[o] then
						seen[o] = true
						table.insert(q, o)
					end
				end
			end
		end
		return done
	end
	local cleaveAb = Abilities.byId[id]
	local beforeCast = P.effective(cleaveAb, nil, nil, P.masteryRank(rec().mastery[id]), "fighter")
	local charted = chartAll("general", 8) + chartAll("fighter", 4)
	local v2 = H.hwProg(player, session).prog
	check(charted == 12 and v2.available < free and #v2.state.alloc.general == 8 and #v2.state.alloc.fighter == 4, string.format("charting through the handler spends the points (%d stars, %d left)", charted, v2.available))
	check(hum.MaxHealth >= 420, "a body walks on with what's charted (Health " .. hum.MaxHealth .. ")")
	-- release: with shards, then the money path refuses without enough
	rec().shards = 0
	local rr = H.hwProgRelease(player, session, { tree = "general", pay = "shards" })
	check(rr.ok == false and string.find(rr.error or "", "shards", 1, true) ~= nil, "releasing without the shards is refused (" .. tostring(rr.error) .. ")")
	local cost = P.respecCost(rec(), "general")
	rec().shards = cost.shards + 3
	local rr2 = H.hwProgRelease(player, session, { tree = "general", pay = "shards" })
	check(rr2.ok and #rr2.prog.state.alloc.general == 0 and rec().shards == 3, "with them, the Gate's chart is released and paid for (" .. cost.shards .. " shards)")
	life.money = 1
	local rr3 = H.hwProgRelease(player, session, { tree = "fighter", pay = "money" })
	check(rr3.ok == false, "the life's money must cover it (" .. tostring(rr3.error) .. ")")
	life.money = 500
	local rr4 = H.hwProgRelease(player, session, { tree = "fighter", pay = "money" })
	check(rr4.ok and #rr4.prog.state.alloc.fighter == 0 and life.money < 500, "and it does: the Fighter's chart is released")
	check(H.hwProgRelease(player, session, { tree = "fighter", pay = "money" }).ok == false and H.hwProgRelease(player, session, { tree = "moon", pay = "shards" }).ok == false and H.hwProgRelease(player, session, { tree = "general", pay = "favours" }).ok == false, "an empty constellation, no such constellation, no such payment: refused")
	-- titles
	local t1 = H.hwProgTitle(player, session, { id = "kills_5000" })
	check(t1.ok == false, "an unearned title can't be worn")
	local t2 = H.hwProgTitle(player, session, {})
	check(t2.ok and rec().title == nil and ch:GetAttribute("HunterTitle") == nil, "a title can be taken off")
	local t3 = H.hwProgTitle(player, session, { id = "first_strike" })
	check(t3.ok and rec().title == "first_strike" and ch:GetAttribute("HunterTitle") == P.titleById.first_strike.name, "and an earned one worn (under the Hunter's name, on the character)")

	-- the soft ceiling: a C-rank past its rank's level ceiling gets a tenth of a kill's XP, and
	-- is told why; the Leveler gets it all
	do
		local keepXp = rec().xp
		local v = H.hwProg(player, session).prog
		check(v.ceiling == P.ceilingOf(3) and v.leveler == nil, "the client is told the ceiling of the life's rank (" .. tostring(v.ceiling) .. ")")
		local function killAt(xp: number): any
			for _, mm in table.clone(Npcs.monsters) do
				Npcs.removeMonster(mm)
			end
			rec().xp = xp
			local mm = monsterAhead(3)
			mm.hum.Health = 1
			local nC = #serverLog.one
			fakeNow += 3
			serverLog.onServer(player, "attack")
			flush()
			fakeNow += 0.6 -- (the swing's wind-up: the blow lands at its end)
			flush()
			return progMsgs(nC, "kill")[1]
		end
		local edgeXp = P.totalFor(P.ceilingOf(3)) + 10
		local B = P.bonuses(rec(), "fighter")
		local full = math.floor(P.XP.kill[3] * math.max(0, 1 + (B.xp or 0)) + 0.5)
		local got = killAt(edgeXp)
		check(got ~= nil and got.gain == P.ceilingGain(edgeXp, full, 3) and got.gain < full and got.ceiling == P.ceilingOf(3), string.format("past a C-rank's ceiling a kill gives a tenth (%s of %d), and the client is told why", tostring(got and got.gain), full))
		life.flags.leveler = true
		local got2 = killAt(edgeXp)
		check(got2 ~= nil and got2.gain > got.gain * 3 and got2.ceiling == nil and H.hwProg(player, session).prog.leveler == true, "the Leveler's kill isn't cut to a tenth: no ceiling (what it is worth to one: Hunter/Leveler) (" .. tostring(got2 and got2.gain) .. ")")
		life.flags.leveler = nil
		-- the ascendant climb through the server
		rec().xp = P.totalFor(260)
		local before = P.ascRank(rec(), "asc_might")
		local a0 = H.hwProgAscend(player, session, { star = "asc_might" })
		local q, seen = { P.trees.general.root }, { [P.trees.general.root] = true }
		while #q > 0 and P.charted(rec(), "general") < P.ASC_SKY do
			local sid = table.remove(q, 1)
			H.hwProgChart(player, session, { star = sid })
			for _, o in P.nodes[sid].links do
				if not seen[o] then
					seen[o] = true
					table.insert(q, o)
				end
			end
		end
		local a1 = H.hwProgAscend(player, session, { star = "asc_might" })
		local a2 = H.hwProgAscend(player, session, { star = "asc_tnk_own" })
		local a3 = H.hwProgAscend(player, session, { star = 5 })
		check((before > 0 or a0.ok == false) and a1.ok and P.ascRank(rec(), "asc_might") == before + 1 and a1.prog.state.asc.asc_might == before + 1, "an ascendant star rises through the server (" .. tostring(a1.error or a1.toast) .. ")")
		check(a2.ok == false and a3.ok == false, "another class's ascendant star, or nonsense, is refused")
		rec().xp = keepXp
		P.respec(rec(), "general")
	end

	-- charted stars change a cast: the mana it costs, and how hard it lands
	H.hwProgTitle(player, session, {})
	local function castOnce(): (number, number)
		for _, mm in table.clone(Npcs.monsters) do
			Npcs.removeMonster(mm)
		end
		local dummy = monsterAhead(2)
		dummy.hum.MaxHealth, dummy.hum.Health = 1e7, 1e7
		fakeNow += 200
		local nOne = #serverLog.one
		serverLog.onServer(player, "skill", { slot = slot })
		fakeNow += 2
		step(2)
		local cost0 = nil
		for k = nOne + 1, #serverLog.one do
			local d = serverLog.one[k]
			if d.cooldown and d.mana then
				cost0 = d.mana.max - d.mana.cur
			end
		end
		return cost0 or -1, 1e7 - dummy.hum.Health
	end
	local plainCost, plainHit = castOnce()
	-- (a Gate chart that reaches its cost and damage stars)
	rec().xp = P.totalFor(60)
	local function chartPath(target: string)
		local tree = P.nodes[target].tree
		local prev = { [P.trees[tree].root] = false }
		local q = { P.trees[tree].root }
		while #q > 0 do
			local sid = table.remove(q, 1)
			if sid == target then
				break
			end
			for _, o in P.nodes[sid].links do
				if prev[o] == nil then
					prev[o] = sid
					table.insert(q, o)
				end
			end
		end
		local path, at = {}, target
		while at do
			table.insert(path, 1, at)
			at = prev[at] or nil
		end
		for _, sid in path do
			if not P.has(rec(), sid) then
				H.hwProgChart(player, session, { star = sid })
			end
		end
	end
	for _, n in P.nodeList do
		if n.tree == "general" and n.effect and ((n.effect.cost or 0) > 0 or (n.effect.dmg or 0) > 0) and (n.effect.dmg or 0) >= 0 and (n.effect.tough or 0) >= 0 and (n.effect.cd or 0) >= 0 then
			chartPath(n.id)
		end
	end
	local B = P.bonuses(rec(), "fighter")
	local starCost, starHit = castOnce()
	check(B.cost > 0 and starCost < plainCost, string.format("charted mana costs less on the server (%d MP -> %d MP)", plainCost, starCost))
	check(B.dmg > 0 and starHit > plainHit, string.format("and charted damage lands harder (%.0f -> %.0f)", plainHit, starHit))
	local _ = beforeCast

	-- a Gate cleared from the inside
	local D = S.HunterLive.dungeons
	local function goIn(l: any): boolean
		local cfg = HW.config(pack)
		local _, mode = HW.modeOf(sim, l)
		local inc = HW.spawn(l, { cfg = cfg, mode = mode, year = l.year, district = sim:districtDef(l), districtId = l.district, rank = 3 })
		inc.n = (HW.state(l).serial or 0) + 1
		HW.queueCard(sim, l, "hw_raid_C", inc, "raider")
		sim:advance(l, sim.newReport(), true) -- (now: cards wait their turn else)
		local go = nil
		for i, c in sim.eventsById.hw_raid_C.choices do
			if c.go then
				go = i
			end
		end
		sim:choose(l, go, nil)
		return l.battle ~= nil and S.HunterLive.enterDungeon(player, session)
	end
	local raidLife = hunter(9292)
	local gates0 = rec().stats.gates or 0
	check(goIn(raidLife), "a raid is walked into")
	local inst = D.of(player)
	step(4)
	local nG = #serverLog.one
	local xpG = rec().xp
	D.finish(inst, "won")
	local cleared = progMsgs(nG, "gate")
	local want = P.XP.gate[inst.rank]
	check(#cleared == 1 and cleared[1].gain >= want and rec().xp >= xpG + want, string.format("a %s-rank Gate cleared from the inside gives %d XP (%s)", ({ "E", "D", "C", "B", "A", "S" })[inst.rank] or "?", want, tostring(cleared[1] and cleared[1].gain)))
	check((rec().stats.gates or 0) == gates0 + 1 and rec().titles.gate_1 ~= nil, "and counts on the record, with its title (Through the Gate)")
	serverLog.onServer(player, "leaveDungeon")
	step(2)
	-- pulled out of one: a share
	local fledLife = hunter(9393)
	check(goIn(fledLife), "a second raid is walked into")
	local inst2 = D.of(player)
	step(4)
	local nP = #serverLog.one
	serverLog.onServer(player, "leaveDungeon")
	step(2)
	local pulled = progMsgs(nP, "fled")
	local whole = P.XP.gate[inst2.rank]
	check(#pulled == 1 and pulled[1].gain >= math.floor(whole * P.XP.gateFled) and pulled[1].gain < whole, string.format("pulling out alive is worth a share of it (%s of %d)", tostring(pulled[1] and pulled[1].gain), whole))

	-- the record is the player's: a new life keeps it
	local keep = rec().xp
	hunter(9494)
	local v3 = H.hwProg(player, session).prog
	check(v3.xp == keep and v3.level == P.levelOf(keep), "a new life keeps the Hunter Level and the charts (the record is the player's)")
	check(#warnings == 0, "no warnings on the way", table.concat(warnings, "; ", 1, math.min(#warnings, 4)))
end

-- ── 10. the panel's stand-in, and the techniques' words ──
do
	-- (the client's module, with nothing drawn: its stand-in record and answers)
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local okPanel, Panel = pcall(Loader.require, client.UI.ProgressionPanel)
	check(okPanel, "client/UI/ProgressionPanel loads", Panel)
	if okPanel then
		local call = Panel.demoCall(24, "mage")
		local v = call("hwProg").prog
		check(v.level == 24 and v.classKey == "mage" and #v.state.alloc.general > 0 and #v.state.alloc.mage > 0, "the panel's stand-in is a Mage some way in, charted in part")
		check(call("hwProgChart", { star = P.trees.fighter.root }).ok == false, "and it refuses what the server would")
	end
	local Skills = Loader.require(shared.Games.BitLeveling.Skills)
	local BAD = { "coin", "heads", "clash", "Strike/", "Outmaneuver", "Willpower", "Composure", "Sanity" }
	local hits, n = {}, 0
	for _, tid in Skills.traits.order do
		local def = Skills.traits[tid]
		if type(def) == "table" and def.technique then
			n += 1
			for _, w in BAD do
				if string.find(string.lower(def.desc or ""), string.lower(w), 1, true) then
					table.insert(hits, tid .. ": " .. w)
				end
			end
		end
	end
	check(n >= 70 and #hits == 0, string.format("every technique (%d) says what it does in plain fight words, with MP", n), table.concat(hits, ", ", 1, math.min(#hits, 6)))
end

print(string.format("\nprogression_check: %s", if fails == 0 then "all held" else fails .. " failed"))
if fails > 0 then
	process.exit(1)
end
