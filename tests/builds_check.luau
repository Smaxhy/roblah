--!nocheck
--[[
	BUILDS AND ARCHETYPES (Hunter/Builds; docs/BITLEVELING.md "Builds and wearables"):
		lune run tests/builds_check            -- 3000 awakenings, 40 lives to 30 (twice: with and
		                                       -- without builds)
		lune run tests/builds_check 400 0      -- quicker: no lives to 30
	  1. 24 archetypes, four a class (three keyed to a stat, one default); names and ids unique;
	     "Fortune's Edge" is the Assassin's luck archetype and nothing says "Gambit"; every
	     archetype is a trait the engine reads, and its city part is something HunterLive applies
	  2. a profile: primary, secondary (usually), weak, all different; it leans to the talent and
	     the classes the life leans to; about 15% are surprises (flat weights)
	  3. every newborn has a profile, dealt from dice of its own (the life's own dice roll as
	     they would without it); its growth multipliers are what Builds says, and a gain in the
	     primary is bigger than the same gain in the weak stat
	  4. a life saved before builds gets one when it's looked at, the same every time; an
	     awakened Hunter from before gets its archetype
	  5. awakening (the real class roll, the real card): the profile is drawn again, the
	     archetype is set and is a trait; the class leans to the profile. Prints the archetype
	     distribution: every archetype turns up, none takes more than a fifth
	  6. headless lives to 30 with and without builds: the primary pulls away from the weak stat
	  7. NPC Hunters: a build and an archetype from who they are (the same every time), shown on
	     their profile and added to their help in a fight
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
process.env.LIFESIM_GAME = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)
local Engine = Loader.require(root.Engine)
local sim = Engine.Sim.new(pack)
local HW = Engine.HunterWorld
local Rng = Engine.Rng
local Party = Loader.require(root.Engine.Party)

local AWAKENINGS = tonumber(process.args[1]) or 3000
local LIVES = tonumber(process.args[2]) or 40

local fails = 0
local function check(ok: boolean, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
end

local hooks = pack.builds
check(hooks ~= nil and hooks.Builds ~= nil, "the pack has builds (pack.builds)")
local B = hooks.Builds

-- ── 1. the archetypes ─────────────────────────────────────────────────────
print("\n1. archetypes")
check(#B.ARCHETYPES == 24, "24 archetypes", #B.ARCHETYPES)
local ids, names = {}, {}
local dupes = 0
for _, a in B.ARCHETYPES do
	if ids[a.id] or names[a.name] then
		dupes += 1
	end
	ids[a.id], names[a.name] = true, true
end
check(dupes == 0, "archetype ids and names are unique")
for _, c in B.CLASSES do
	local list = B.ofClass(c)
	local defaults = 0
	for _, a in list do
		if a.default then
			defaults += 1
		end
	end
	check(#list == 4 and defaults == 1, string.format("%s: 4 archetypes, one default (%d, %d)", c, #list, defaults))
end
local fe = B.byId.fortunes_edge
check(fe ~= nil and fe.name == "Fortune's Edge" and fe.class == "assassin" and table.find(fe.stats, "luck") ~= nil, "Fortune's Edge is the Assassin's luck archetype")
local gambit = 0
for _, path in { "src/shared/Hunter/Builds.luau", "src/shared/Hunter/Wearables.luau", "src/server/HunterLive/init.luau", "src/client/UI/SidePanel.luau", "src/client/UI/Arsenal.luau" } do
	local src = fs.readFile(path)
	if string.find(string.lower(src), "gambit", 1, true) then
		gambit += 1
	end
end
for id, def in pack.traits do
	if type(def) == "table" and type(def.name) == "string" and string.find(string.lower(def.name .. " " .. (def.desc or "")), "gambit", 1, true) then
		gambit += 1
	end
end
check(gambit == 0, "nothing says Gambit", gambit)
-- every archetype is a trait, and its numbers are a trait's
local traitsOk, traitMissing = 0, {}
for _, a in B.ARCHETYPES do
	local def = pack.traits[B.traitId(a.id)]
	if def and def.archetype == a.id and string.find(def.name, a.name, 1, true) then
		traitsOk += 1
	else
		table.insert(traitMissing, a.id)
	end
end
check(traitsOk == 24, "every archetype is a trait (Archetype: <name>)", table.concat(traitMissing, ", "))
-- every city key is one the walked city applies
local W = pack.wearables.Wearables
local liveSrc = fs.readFile("src/server/HunterLive/init.luau")
local badKeys = {}
for _, a in B.ARCHETYPES do
	for k in a.live or {} do
		if W.LIVE_CAP[k] == nil or not string.find(liveSrc, "%." .. k .. "%f[^%w]") then
			table.insert(badKeys, a.id .. "." .. k)
		end
	end
	if not a.live or next(a.live) == nil then
		table.insert(badKeys, a.id .. " (no city part)")
	end
	if not a.party or next(a.party) == nil then
		table.insert(badKeys, a.id .. " (no party part)")
	end
end
check(#badKeys == 0, "every archetype has a city part HunterLive applies, and a party part", table.concat(badKeys, ", "))
for _, a in B.ARCHETYPES do
	local t = B.effectText(a)
	if t == "" then
		check(false, a.id .. " says what it does")
	end
end

-- ── 2. a profile ──────────────────────────────────────────────────────────
print("\n2. profiles")
local bad, surprises, agiPrimary, flatAgi = 0, 0, 0, 0
local N = 4000
for i = 1, N do
	local b = B.roll(B.rand("p" .. i), { agility = 30 })
	if b.p == b.w or (b.s and (b.s == b.p or b.s == b.w)) or not B.NAMES[b.p] or not B.NAMES[b.w] then
		bad += 1
	end
	if b.sur then
		surprises += 1
	end
	if b.p == "agility" then
		agiPrimary += 1
	end
	local f = B.roll(B.rand("f" .. i), nil)
	if f.p == "agility" then
		flatAgi += 1
	end
end
check(bad == 0, "primary, secondary and weak are different stats", bad)
check(math.abs(surprises / N - B.SURPRISE) < 0.03, string.format("about %d%% are surprises (%.1f%%)", B.SURPRISE * 100, surprises / N * 100))
check(agiPrimary / N > flatAgi / N * 1.8, string.format("a life that leans to Agility gets it as primary far more (%.0f%% against %.0f%%)", agiPrimary / N * 100, flatAgi / N * 100))
local label = B.label({ p = "agility", s = "luck", w = "vitality" })
check(label == "Primary: Agility (×1.2 growth) · Secondary: Luck · Weak: Vitality", "the label reads " .. label)

-- ── 3. newborns ───────────────────────────────────────────────────────────
print("\n3. newborns")
local withBuild, nudged = 0, 0
local primaries = {}
for seed = 1, 300 do
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	if type(life.build) == "table" and life.build.p and life.build.w then
		withBuild += 1
		primaries[life.build.p] = (primaries[life.build.p] or 0) + 1
	end
end
check(withBuild == 300, "every newborn has a profile", withBuild)
local plist = {}
for k, n in primaries do
	table.insert(plist, string.format("%s %d", B.SHORT[k], n))
end
table.sort(plist)
print("        primaries of 300 newborns: " .. table.concat(plist, ", "))
check(#plist >= 6, "newborns' primaries spread over the stats", #plist)
-- the life's own dice: the same seed rolls the same life (its talent, origin, first card)
-- with builds as without
do
	local a = sim:newLife({ seed = 4242, difficulty = "normal" })
	local saved = pack.builds
	pack.builds = nil
	local b = sim:newLife({ seed = 4242, difficulty = "normal" })
	pack.builds = saved
	check(a.talent == b.talent and a.origin == b.origin and a.district == b.district, "a profile is dealt from dice of its own (same talent, origin and district)")
	local diff = 0
	for k, v in a.stats do
		diff += math.abs(v - (b.stats[k] or 0))
	end
	check(diff > 0 and diff <= 20, "the profile nudges the newborn's stats, a little (" .. diff .. " points)")
end
-- growth
do
	local life = sim:newLife({ seed = 99, difficulty = "normal" })
	life.build = { v = 1, p = "strength", s = "agility", w = "luck" }
	local gs, gl = B.growth(life.build, "strength"), B.growth(life.build, "luck")
	check(gs == B.GROWTH.primary and gl == B.GROWTH.weak and B.growth(life.build, "agility") == B.GROWTH.secondary and B.growth(life.build, "charisma") == 1, string.format("growth: primary %s, secondary %s, weak %s, the rest x1", B.mult(gs), B.mult(B.growth(life.build, "agility")), B.mult(gl)))
	check(B.growth({ p = "strength", w = "luck" }, "strength") == B.GROWTH.solo, "a primary alone grows " .. B.mult(B.GROWTH.solo))
	local base = {}
	for _, id in life.traits do
		local d = sim:traitDef(id)
		if d and d.growth then
			base[id] = true
		end
	end
	life.traits = {}
	local Effects = Engine.Effects
	local function gain(key)
		local before = life.stats[key]
		life.stats[key] = 30
		local d = Effects.statDelta(sim, life, key, 5, {}, function()
			return false
		end)
		life.stats[key] = before
		return d
	end
	local gS, gC, gL = gain("strength"), gain("charisma"), gain("luck")
	check(gS > gC and gC > gL, string.format("+5 training: primary %d, a plain stat %d, weak %d", gS, gC, gL))
	-- a gain of 1 feels it too: the fraction lands by chance (on average x1.2, x1, x0.85)
	local seq = 0
	local function dice(p: number): boolean
		seq += 1
		return ((seq * 0.6180339887) % 1) < p
	end
	local function avgOf(key: string): number
		local before, sum = life.stats[key], 0
		life.stats[key] = 30
		for _ = 1, 4000 do
			sum += Effects.statDelta(sim, life, key, 1, {}, dice)
		end
		life.stats[key] = before
		return sum / 4000
	end
	local aS, aC, aL = avgOf("strength"), avgOf("charisma"), avgOf("luck")
	check(math.abs(aS - B.GROWTH.primary) < 0.03 and aC == 1 and math.abs(aL - B.GROWTH.weak) < 0.03, string.format("+1 at a time: primary %.2f, a plain stat %.2f, weak %.2f on average", aS, aC, aL))
	-- Vitality: a heal, and the ceiling
	life.build = { v = 1, p = "vitality", s = "agility", w = "luck" }
	local hiMax = sim:maxHealthOf(life)
	life.build = { v = 1, p = "agility", s = "luck", w = "vitality" }
	local loMax = sim:maxHealthOf(life)
	check(hiMax > loMax, string.format("a Vitality build has a higher ceiling (%d against %d)", hiMax, loMax))
end

-- ── 4. old saves ──────────────────────────────────────────────────────────
print("\n4. old saves")
do
	local life = sim:newLife({ seed = 31, difficulty = "normal" })
	local fresh = table.clone(life.build)
	life.build = nil
	local b1 = hooks.ensure(sim, life)
	local again = table.clone(b1)
	life.build = nil
	local b2 = hooks.ensure(sim, life)
	check(b1.p == b2.p and b1.s == b2.s and b1.w == b2.w and again.p == fresh.p, "an old life gets its profile, the same every time (and the one it'd have been born with)")
	local view = sim:view(life)
	check(view.build ~= nil and view.build.label ~= "", "the view shows it: " .. tostring(view.build and view.build.label))
	-- an awakened Hunter from before builds
	local old = sim:newLife({ seed = 32, difficulty = "normal" })
	old.build = nil
	old.flags.class_mage = true
	old.age = 24
	hooks.ensure(sim, old)
	local a = old.build.arch and B.byId[old.build.arch]
	check(a ~= nil and a.class == "mage" and sim:hasTrait(old, B.traitId(a.id)), "an awakened Hunter from before gets a Mage archetype (" .. tostring(a and a.name) .. ")")
	-- a life with nothing at all still loads, views and ages
	local bare = sim:newLife({ seed = 33, difficulty = "normal" })
	bare.build, bare.wardrobe = nil, nil
	local ok, err = pcall(function()
		sim:view(bare)
		sim:ageUp(bare)
	end)
	check(ok, "a life with no build and no wardrobe views and ages up", err)
end

-- ── 5. awakening ──────────────────────────────────────────────────────────
print("\n5. awakening")
local cfg = HW.config(pack)
local forced = table.clone(cfg)
forced.awakening = table.clone(cfg.awakening)
forced.awakening.byAge = { { from = 0, p = 1 } }
local byArch, byClass, byHow = {}, {}, {}
local woke, traitOk, tokenOk, classFits, keepRate = 0, 0, 0, 0, 0
local start = os.clock()
for i = 1, AWAKENINGS do
	local life = sim:newLife({ seed = 50000 + i, difficulty = "normal" })
	life.age = 18
	life.year = math.max(life.year, cfg.firstYear + 3)
	local born = table.clone(life.build)
	HW.awakening(sim, life, forced)
	local b = life.build
	local class = hooks.classOf(life)
	if class and b.aw and b.arch then
		woke += 1
		byArch[b.arch] = (byArch[b.arch] or 0) + 1
		byClass[class] = (byClass[class] or 0) + 1
		byHow[b.how or "?"] = (byHow[b.how or "?"] or 0) + 1
		if sim:hasTrait(life, B.traitId(b.arch)) and B.byId[b.arch].class == class then
			traitOk += 1
		end
		local st = HW.state(life)
		for id, e in st.byEvent do
			if (string.find(id, "aw_wake_", 1, true) or string.find(id, "aw_rankday_", 1, true) or id == "aw_leveler") and e.tokens.gArch == B.byId[b.arch].name and string.find(e.tokens.gBuild, "Primary:", 1, true) then
				tokenOk += 1
			end
		end
		if (B.CLASS_STATS[class][born.p] or 0) > 0 then
			classFits += 1
		end
	end
end
check(woke == AWAKENINGS, string.format("%d forced awakenings, every one has a class and an archetype", AWAKENINGS), woke)
check(traitOk == woke, "the archetype is the class's and is a trait the life has", traitOk)
check(tokenOk == woke, "the awakening card reads {gBuild} and {gArch}", tokenOk)
print(string.format("        (%.2fs)", os.clock() - start))
local rows = {}
for _, a in B.ARCHETYPES do
	table.insert(rows, { a = a, n = byArch[a.id] or 0 })
end
table.sort(rows, function(x, y)
	return x.n > y.n
end)
print("        archetype distribution:")
local missing, top = {}, 0
for _, r in rows do
	print(string.format("          %-15s %-9s %5d  %5.1f%%", r.a.name, B.CLASS_NAMES[r.a.class], r.n, r.n / math.max(1, woke) * 100))
	if r.n == 0 then
		table.insert(missing, r.a.id)
	end
	top = math.max(top, r.n / math.max(1, woke))
end
check(#missing == 0, "every archetype turns up", table.concat(missing, ", "))
check(top <= 0.2, string.format("no archetype takes more than a fifth (top %.1f%%)", top * 100))
local cl = {}
for _, c in B.CLASSES do
	table.insert(cl, string.format("%s %.0f%%", B.CLASS_NAMES[c], (byClass[c] or 0) / math.max(1, woke) * 100))
end
print("        classes: " .. table.concat(cl, ", "))
print(string.format("        the build after: kept %d, pulled to the class %d, reshaped %d", byHow.keep or 0, byHow.class or 0, byHow.reshaped or 0))
print(string.format("        %.0f%% woke into a class that uses their birth primary", classFits / math.max(1, woke) * 100))
-- the class leans to the build: with and without
do
	local fitWith, fitWithout = 0, 0
	local saved = pack.builds
	for pass = 1, 2 do
		if pass == 2 then
			pack.builds = nil
		end
		for i = 1, 800 do
			local life = sim:newLife({ seed = 90000 + i, difficulty = "normal" })
			local born = saved.ensure(sim, life)
			local p = born.p
			life.age = 18
			life.year = math.max(life.year, cfg.firstYear + 3)
			HW.awakening(sim, life, forced)
			local class = saved.classOf(life)
			if class and (B.CLASS_STATS[class][p] or 0) >= 2 then
				if pass == 1 then
					fitWith += 1
				else
					fitWithout += 1
				end
			end
		end
	end
	pack.builds = saved
	check(fitWith > fitWithout, string.format("the class leans to the build: %d of 800 woke into their primary's class, %d without builds", fitWith, fitWithout))
end

-- ── 6. lives to 30 ────────────────────────────────────────────────────────
print("\n6. lives to 30")
if LIVES > 0 then
local function play(seed: number, maxAge: number): any
	local brain = { rng = Rng.seed(seed * 7 + 3) }
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	local guardYears = 0
	while life.alive and life.age < maxAge and guardYears < 80 do
		guardYears += 1
		local g = 0
		while life.pending and life.alive and g < 25 do
			g += 1
			local v = sim:view(life)
			local open = {}
			for _, c in v.pending.choices do
				local fatal = false
				for _, x in c.gains or {} do
					if x.key == "die" then
						fatal = true
					end
				end
				if c.enabled and not fatal then
					table.insert(open, c.index)
				end
			end
			if #open == 0 then
				for _, c in v.pending.choices do
					if c.enabled then
						table.insert(open, c.index)
					end
				end
			end
			local pick = Rng.pick(brain, open)
			sim:choose(life, pick, nil)
			if life.run then
				life.run = nil
			end
			if life.battle and life.alive then
				Loader.finishBattle(sim, life)
			end
		end
		if not life.alive then
			break
		end
		-- (what's open is read once a year: a full view each action is slow)
		local v = sim:view(life)
		local open = {}
		for _, a in v.activities do
			if a.enabled and not a.shop and not a.market and sim.activitiesById[a.id].move ~= "district" then
				table.insert(open, a.id)
			end
		end
		for _ = 1, life.actionsLeft do
			if life.pending or not life.alive or #open == 0 then
				break
			end
			sim:doActivity(life, Rng.pick(brain, open), nil)
			if life.run then
				life.run = nil
			end
		end
		if life.pending or not life.alive then
			continue
		end
		-- a sparring round in turns (the practice hall, acx_spar) left open can't age: fight it
		-- out, or yield (a stuck life never reached 30 and dropped out of the comparison)
		if life.duel and life.duel.npc then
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
		sim:ageUp(life)
	end
	return life
end
local function spread(withBuilds: boolean): any
	local saved = pack.builds
	if not withBuilds then
		pack.builds = nil
	end
	local out = { n = 0, p = 0, s = 0, w = 0, rest = 0, restN = 0, gap = 0, picks = {}, statSum = {}, statN = 0 }
	local ok, err = pcall(function()
		for seed = 1, LIVES do
			local life = play(7000 + seed, 30)
			if life.alive and life.age >= 30 then
				-- every stat of every life at 30 (the same stat's average, any build)
				out.statN += 1
				for _, k in B.STATS do
					out.statSum[k] = (out.statSum[k] or 0) + life.stats[k]
				end
				-- the profile it has, or the one it would have had
				local b = if withBuilds then life.build else (function()
					life.build = nil
					return saved.ensure(sim, life)
				end)()
				local vital = sim.vital
				if b.p ~= vital and b.w ~= vital then
					table.insert(out.picks, { p = b.p, w = b.w })
					out.n += 1
					out.p += life.stats[b.p]
					out.w += life.stats[b.w]
					out.gap += life.stats[b.p] - life.stats[b.w]
					if b.s and b.s ~= vital then
						out.s += life.stats[b.s]
					end
					for _, k in B.STATS do
						if k ~= b.p and k ~= b.s and k ~= b.w and k ~= vital then
							out.rest += life.stats[k]
							out.restN += 1
						end
					end
				end
			end
		end
	end)
	pack.builds = saved
	if not ok then
		error(err)
	end
	return out
end
local t0 = os.clock()
local on = spread(true)
local off = spread(false)
local function avg(x, n)
	return x / math.max(1, n)
end
print(string.format("        %d lives played to 30 (%.1fs); counted where neither the primary nor the weak stat is Vitality", LIVES, os.clock() - t0))
print(string.format("        with builds:    primary %.1f, others %.1f, weak %.1f  (primary - weak %.1f, n=%d)", avg(on.p, on.n), avg(on.rest, on.restN), avg(on.w, on.n), avg(on.gap, on.n), on.n))
print(string.format("        without builds: primary %.1f, others %.1f, weak %.1f  (primary - weak %.1f, n=%d)", avg(off.p, off.n), avg(off.rest, off.restN), avg(off.w, off.n), avg(off.gap, off.n), off.n))
check(on.n >= 8 and off.n >= 8, "enough lives reach 30 to compare", on.n .. "/" .. off.n)
check(avg(on.p, on.n) > avg(on.rest, on.restN) + 5, "by 30 the primary is well above the other stats")
-- (the weak stat against the same stats grown without builds: which stats are weak differs from
-- which are "the others", and some stats grow faster than others in any life)
-- Against the same stat: each life's primary and weak stat, against that very stat's average in
-- the lives grown without builds (all of them). Comparing with the no-build lives' own would-be
-- weak stats also compares WHICH stats came out weak in each sample (a few points either way
-- in 40 lives), which can hide the build's own pull.
local baseP, baseW = 0, 0
for _, pick in on.picks do
	baseP += avg(off.statSum[pick.p] or 0, off.statN)
	baseW += avg(off.statSum[pick.w] or 0, off.statN)
end
baseP, baseW = avg(baseP, #on.picks), avg(baseW, #on.picks)
print(string.format("        the same stats without builds: primary %.1f, weak %.1f (each stat's average over %d lives)", baseP, baseW, off.statN))
-- (how far the build itself pulls the two apart: each against that very stat without builds. The plain gap of the
-- two samples also compares WHICH stats were picked in each, and Speed and Intelligence grow faster in any life)
local pull = (avg(on.p, on.n) - baseP) + (baseW - avg(on.w, on.n))
check(pull > 5, string.format("by 30 the build has pulled the primary away from the weak stat (%.1f points)", pull))
check(avg(on.p, on.n) > baseP and avg(on.w, on.n) < baseW, string.format("the primary ends higher and the weak stat lower than the same stats without builds (%.1f against %.1f; %.1f against %.1f)", avg(on.p, on.n), baseP, avg(on.w, on.n), baseW))
else
	print("        (skipped)")
end

-- ── 7. NPC Hunters ────────────────────────────────────────────────────────
print("\n7. NPC Hunters")
do
	local life = sim:newLife({ seed = 77, difficulty = "normal" })
	local npcArch = {}
	local same, total = 0, 0
	for i = 1, 600 do
		local cls = B.CLASSES[(i % 6) + 1]
		local rel = { id = i, rank = 2 + (i % 4), class = cls, name = "Hunter " .. i }
		local a = Party.archetypeOf(sim, life, rel)
		if a then
			total += 1
			npcArch[a.id] = (npcArch[a.id] or 0) + 1
			local again = Party.archetypeOf(sim, life, { id = i, rank = rel.rank, class = cls })
			if again and again.id == a.id and a.class == cls then
				same += 1
			end
		end
	end
	check(total == 600, "every NPC Hunter with a class has an archetype", total)
	check(same == total, "the same NPC has the same archetype every time, and it's their class's", same)
	local kinds = 0
	for _ in npcArch do
		kinds += 1
	end
	check(kinds >= 20, "NPC archetypes spread (" .. kinds .. " of 24 turn up)")
	local roster = { roster = "test_roster", rank = 4, class = "ranger", id = 5 }
	local r1 = Party.archetypeOf(sim, life, roster)
	local other = sim:newLife({ seed = 78, difficulty = "normal" })
	local r2 = Party.archetypeOf(sim, other, { roster = "test_roster", rank = 4, class = "ranger", id = 9 })
	check(r1 and r2 and r1.id == r2.id, "a roster Hunter is the same in every life (" .. tostring(r1 and r1.name) .. ")")
	local view = Party.archetypeView(sim, life, roster)
	check(view ~= nil and view.name and view.build and string.find(view.build, "Primary:", 1, true) ~= nil and view.party ~= nil, "their profile shows it: " .. tostring(view and (view.name .. " · " .. view.perk .. " · " .. tostring(view.party))))
	local civ = Party.archetypeOf(sim, life, { id = 900, rank = 0, class = nil })
	check(civ == nil, "someone who never awakened has none")
end

print(if fails == 0 then "\nbuilds_check: all held" else string.format("\nbuilds_check: %d FAILED", fails))
if fails > 0 then
	process.exit(1)
end
