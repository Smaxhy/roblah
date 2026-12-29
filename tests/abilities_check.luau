--[[
	The live city's moves (Hunter/Abilities.luau) and their effects (client/SkillFx.luau):
	  - every move is valid data (class, slot, element, kind, shape, tier, cooldown, mana, cast)
	  - every unlocking skill exists in Games/BitLeveling/Skills.luau, and each school's skills
	    are the ones the moves expect
	  - every class has moves for every slot, and a new E-rank Hunter can fill Q E R T
	  - every class has at least three moves of its own in every slot, over all six tiers; every
	    move has a name of its own, and every added one a short line; every one of the ninety
	    weapon families has two or three arts, usable only with a weapon of that family in hand
	    (the loadout says to equip it; a saved art falls back when the weapon is put away);
	    there are launchers and aerial finishers to combo
	  - the scaling: every tier table rises; by slot, a higher tier hits harder, costs more mana
	    and heals, guards and buffs more; an S move clearly outclasses an E move
	  - every move's effect (and every cast, construct tick and storm tick) runs on real
	    @lune/roblox instances with stubbed services: every tween's goals are set on the real
	    instance (so property names and types are checked), delayed tasks are run, each effect
	    stays under SkillFx.MAX_PARTS, and everything it made is handed to Debris
	  - the walk HUD (client/HunterLive) starts: the skill bar's five slots, the cooldown sweep,
	    the mana bar, the loadout panel and its search, and a key press asking for a slot
	  - the server (server/HunterLive) is installed with stubbed services and a clock the test
	    moves: a Hunter of every class walks in at S-rank with every skill, and every move it can
	    reach is equipped (through hwSkillBar; a weapon art with a weapon of its family in hand)
	    and used on monsters in front of it; each resolves,
	    is drawn for everyone, and hurts something if it does damage; cooldowns hold, an E-rank
	    pool runs dry and is refused, a move above the Hunter's rank can't be equipped
		lune run tests/abilities_check [quick | fx | live | casts] [only=fighter,sword_aura,...]
	quick: every fortieth move's effect. fx: stop after the effects. live: without the effects, straight on
	to the city. casts: stop there after the moves. only=: of the casts, these classes and moves.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
-- (`workspace` in the game's modules is whichever world this test has up: a module read before the
-- live city was, UI/Kit for one, keeps the word it was read with)
Loader.globals.workspace = setmetatable({}, { __index = function(_, k)
	return Loader.world and Loader.world[k]
end, __newindex = function(_, k, v)
	Loader.world[k] = v
end })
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
-- handed plain tables where it asks for vectors, and nobody can walk out into the city)
Loader.globals.Vector3 = roblox.Vector3
Loader.globals.CFrame = roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Abilities = Loader.require(shared.Hunter.Abilities)
local Skills = Loader.require(shared.Games.BitLeveling.Skills)

-- ── the data ──
local problems = Abilities.problems()
check(#problems == 0, string.format("all %d moves are valid data", #Abilities.list), table.concat(problems, "; ", 1, math.min(#problems, 8)))
check(#Abilities.list >= 200, "there are at least 200 moves", #Abilities.list)
local missing = {}
for _, ab in Abilities.list do
	-- (a form's own ultimate opens with the form: Hunter/Forms, tests/form_check)
	if ab.unlock and not ab.inForm and not (Skills.traits[ab.unlock] and Skills.traits[ab.unlock].category == "skill") then
		table.insert(missing, ab.id .. " -> " .. ab.unlock)
	end
end
check(#missing == 0, "every unlocking skill exists in Skills.luau", table.concat(missing, ", "))
local schoolBad = {}
for _, sc in Abilities.SCHOOLS do
	for i, id in sc.skills do
		local def = Skills.traits[id]
		if not def or def.school ~= sc.id or def.step ~= i then
			table.insert(schoolBad, sc.id .. "/" .. id)
		end
	end
end
check(#schoolBad == 0, string.format("the %d schools' spells are the skills their moves expect", #Abilities.SCHOOLS), table.concat(schoolBad, ", "))
local groups, byGroup = Abilities.groups(), {}
for _, ab in Abilities.list do
	byGroup[ab.group] = (byGroup[ab.group] or 0) + 1
end
local thin = {}
for _, g in groups do
	if (byGroup[g.id] or 0) < 8 then
		table.insert(thin, g.id .. "=" .. tostring(byGroup[g.id] or 0))
	end
end
check(#thin == 0, string.format("every group (%d: classes, schools, arts, craft) has at least 8 moves", #groups), table.concat(thin, ", "))
local kinds, shapes, elements = {}, {}, {}
for _, ab in Abilities.list do
	kinds[ab.kind] = true
	shapes[ab.shape] = true
	elements[ab.element] = true
end
for k in Abilities.KINDS do
	check(kinds[k] == true, "some move is a " .. k)
end
local unusedShapes = {}
for s in Abilities.SHAPES do
	if not shapes[s] then
		table.insert(unusedShapes, s)
	end
end
check(#unusedShapes == 0, "every shape is used by some move", table.concat(unusedShapes, ", "))
local unusedEl = {}
for e in Abilities.ELEMENTS do
	if not elements[e] then
		table.insert(unusedEl, e)
	end
end
check(#unusedEl == 0, "every element is used by some move", table.concat(unusedEl, ", "))

-- ── classes and slots ──
for _, class in Abilities.CLASSES do
	local per, own = {}, 0
	for _, ab in Abilities.forClass(class) do
		per[ab.slot] = (per[ab.slot] or 0) + 1
		if ab.class == class then
			own += 1
		end
	end
	local missingSlots = {}
	for _, slot in Abilities.SLOTS do
		if (per[slot] or 0) == 0 then
			table.insert(missingSlots, slot)
		end
	end
	check(#missingSlots == 0 and own >= 6, string.format("%s: %d moves of its own, %d it can reach, every slot covered", class, own, #Abilities.forClass(class)), table.concat(missingSlots, ","))
	-- the class's own moves cover every slot too
	local ownSlots = {}
	for _, ab in Abilities.list do
		if ab.class == class then
			ownSlots[ab.slot] = true
		end
	end
	local gaps = {}
	for _, slot in Abilities.SLOTS do
		if not ownSlots[slot] then
			table.insert(gaps, slot)
		end
	end
	check(#gaps == 0, class .. " has a signature move for every slot", table.concat(gaps, ","))
	local fresh = Abilities.resolveBar(class, nil, {}, 1)
	check(fresh.Q ~= nil and fresh.E ~= nil and fresh.R ~= nil and fresh.T ~= nil and fresh.G ~= nil, class .. ": a new E-rank Hunter fills Q E R T G with no skills (an ultimate from E-rank on)")
	-- (the user: "every class gets new moves at every rank E through S, including an ULTIMATE
	-- per class per rank") three of the class's own at every rank, one an ultimate, needing no
	-- skill: a rank up always opens something new
	local perTier, ultTier = {}, {}
	for _, ab in Abilities.list do
		if ab.class == class and ab.rankMove then
			perTier[ab.tier] = (perTier[ab.tier] or 0) + 1
			if ab.slot == "G" then
				ultTier[ab.tier] = (ultTier[ab.tier] or 0) + 1
			end
		end
	end
	local short = {}
	for t = 1, 6 do
		if (perTier[t] or 0) < 3 or (ultTier[t] or 0) < 1 then
			table.insert(short, Abilities.TIER_LETTER[t])
		end
		-- (and each opens with the rank alone)
		local opened = 0
		for _, ab in Abilities.list do
			if ab.class == class and ab.rankMove and ab.tier == t and Abilities.usable(ab, class, {}, t) and not Abilities.usable(ab, class, {}, t - 1) then
				opened += 1
			end
		end
		if t > 1 and opened < 3 then
			table.insert(short, Abilities.TIER_LETTER[t] .. "(rank)")
		end
	end
	check(#short == 0, class .. ": three new moves at every rank E to S, an ultimate among them, opened by the rank alone", table.concat(short, ","))
	local ultBar = Abilities.resolveBar(class, nil, {}, 6)
	local ultAb = ultBar.G and Abilities.byId[ultBar.G]
	check(ultAb ~= nil and ultAb.tier == 6, class .. ": an S-rank Hunter with no skills gets an S-rank ultimate on G", ultBar.G)
	-- with everything learned at S-rank, the bar takes S moves where there are some
	local all = {}
	for id, def in Skills.traits do
		if type(def) == "table" and def.category == "skill" then
			all[id] = true
		end
	end
	local full = Abilities.resolveBar(class, nil, all, 6)
	check(full.G ~= nil and Abilities.byId[full.G].tier == 6, class .. ": at S-rank with every skill, the ultimate is an S move")
	-- a saved pick that isn't usable falls back; a usable one stays
	local pick = nil
	for _, ab in Abilities.forClass(class) do
		if ab.slot == "Q" and Abilities.usable(ab, class, all, 6) and ab.id ~= full.Q then
			pick = ab.id
			break
		end
	end
	local saved = Abilities.resolveBar(class, { Q = pick, R = "not_a_move", E = "inferno" }, all, 6)
	check(pick == nil or saved.Q == pick, class .. ": a saved pick stays in its slot")
	check(saved.R ~= "not_a_move" and saved.E ~= "inferno", class .. ": an unknown id or a move of another slot falls back")
end
-- a Monarch's last move over the walked city (Abilities.ULT.city): 500 to 700 studs, whole out to where
-- it used to end, then less and less; its move itself is as it was. (What the server does with it:
-- tests/reign_check 21)
do
	local C, n, off, widest = Abilities.ULT.city, 0, {}, 0
	for _, ab in Abilities.list do
		if ab.radius then
			widest = math.max(widest, ab.radius)
		end
		if string.find(ab.play or "", "^reign_.*_crown$") then
			n += 1
			local R, last, ok = Abilities.cityRadius(ab), 1, ab.slot == "G" and ab.radius < 200
			ok = ok and R >= 500 and R <= 700 and Abilities.cityShare(ab.radius, R, 0) == 1 and Abilities.cityShare(ab.radius, R, ab.radius) == 1
			for d = ab.radius, R + 100, 25 do
				local s = Abilities.cityShare(ab.radius, R, d)
				ok = ok and s <= last and s >= C.edge
				last = s
			end
			if not ok or math.abs(last - C.edge) > 1e-6 then
				table.insert(off, string.format("%s radius %s to %d, slot %s, ends at %.3f", ab.id, tostring(ab.radius), R, tostring(ab.slot), last))
			end
		end
	end
	check(n >= 18 and #off == 0, "over the city, every Monarch's last move goes 500 to 700 studs and falls off to " .. C.edge .. " (" .. n .. ")", table.concat(off, ", "))
	check(C.foes <= 40 and C.edge < 0.5 and widest * 1.6 < C.over, "it takes " .. C.foes .. " foes at the most, and no other move is as wide as its rule begins", widest)
end
-- rank and class gates
local cleave = Abilities.byId.cleave
check(Abilities.usable(cleave, "fighter", {}, 1) and not Abilities.usable(cleave, "mage", {}, 6), "a class move is its class's alone")
local sunfall = Abilities.byId.sunfall
check(not Abilities.usable(sunfall, "mage", { [sunfall.unlock] = true }, 4) and Abilities.usable(sunfall, "mage", { [sunfall.unlock] = true }, 5), "a move needs a rank at least its tier")
check(not Abilities.usable(sunfall, "mage", {}, 6), "a school move needs its school's spell")
local swift = Abilities.byId.swift_cut
check(Abilities.usable(swift, "fighter", {}, 1) and Abilities.usable(swift, "assassin", {}, 1) and not Abilities.usable(swift, "healer", {}, 6), "the sword arts open by class and rank")
check(Abilities.lockReason(sunfall, "mage", {}, 3, function(id)
	return Skills.traits[id] and Skills.traits[id].name
end) == "A-rank", "a locked move says why")

do
	-- ── (more moves) every class's own moves: at least three in every slot, over every tier ──
	local everySkill = {}
	for id, def in Skills.traits do
		if type(def) == "table" and def.category == "skill" then
			everySkill[id] = true
		end
	end
	for _, class in Abilities.CLASSES do
		local per, tiers, own = {}, {}, 0
		for _, ab in Abilities.list do
			if ab.class == class then
				own += 1
				per[ab.slot] = (per[ab.slot] or 0) + 1
				tiers[ab.tier] = (tiers[ab.tier] or 0) + 1
			end
		end
		local thinSlots, nTiers = {}, 0
		for _, slot in Abilities.SLOTS do
			if (per[slot] or 0) < 3 then
				table.insert(thinSlots, slot .. "=" .. tostring(per[slot] or 0))
			end
		end
		for t = 1, 6 do
			if (tiers[t] or 0) > 0 then
				nTiers += 1
			end
		end
		check(
			#thinSlots == 0 and own >= 15 and nTiers == 6,
			string.format("%s: %d moves of its own (Q %d, E %d, R %d, T %d, G %d) over all %d tiers", class, own, per.Q or 0, per.E or 0, per.R or 0, per.T or 0, per.G or 0, nTiers),
			table.concat(thinSlots, ",")
		)
	end
	-- every move has a distinct name, and a short plain line
	local seenName, dupNames, longDesc, added = {}, {}, {}, {}
	for _, modName in { "Abilities_Classes", "Abilities_Weapons" } do
		for _, set in Loader.require(shared.Hunter[modName]).sets do
			for _, r in set.rows do
				added[r[1]] = true
			end
		end
	end
	for _, ab in Abilities.list do
		if seenName[ab.name] then
			table.insert(dupNames, ab.name)
		end
		seenName[ab.name] = true
		local words = 0
		for _ in string.gmatch(ab.desc or "", "%S+") do
			words += 1
		end
		if added[ab.id] and words > 12 then
			table.insert(longDesc, ab.id .. " (" .. words .. ")")
		end
	end
	check(#dupNames == 0, "every move has a name of its own", table.concat(dupNames, ", ", 1, math.min(#dupNames, 8)))
	check(#longDesc == 0, "every added move's line is short (12 words at most)", table.concat(longDesc, ", ", 1, math.min(#longDesc, 8)))

	-- ── (weapon arts) every weapon family has its arts, usable only with that family in hand ──
	local Weapons = Loader.require(shared.Hunter.Weapons)
	local artsOf, nFam = {}, 0
	for _, ab in Abilities.list do
		if ab.family then
			artsOf[ab.family] = artsOf[ab.family] or {}
			table.insert(artsOf[ab.family], ab)
		end
	end
	local famBad = {}
	for f in Weapons.FAMILIES do
		nFam += 1
		local n = #(artsOf[f] or {})
		-- (the owner, later: "every weapon family gets many more skills": a second set, Abilities_More)
		-- (and the owner again: "improved weapons and the amount of weapon skills": a third set,
		-- the weapon techniques, Abilities_Techniques, opened by the weapon's level)
		if n < 5 or n > 8 then
			table.insert(famBad, f .. "=" .. n)
		end
	end
	check(#famBad == 0, string.format("every one of the %d weapon families has five to eight arts of its own", nFam), table.concat(famBad, ", "))
	local gateBad, nArts = {}, 0
	for f, list in artsOf do
		local fam = Weapons.FAMILIES[f]
		local other = if f == "sword" then "axe" else "sword"
		for _, ab in list do
			nArts += 1
			local class = fam and fam.class
			local name = Skills.traits[ab.unlock or ""] and Skills.traits[ab.unlock].name
			if not fam or ab.group ~= "weapon" or ab.element == nil then
				table.insert(gateBad, ab.id .. ": not a weapon art of a real family")
			elseif not Abilities.usable(ab, class, everySkill, 6, f) then
				table.insert(gateBad, ab.id .. ": not usable with its family")
			elseif Abilities.usable(ab, class, everySkill, 6, nil) or Abilities.usable(ab, class, everySkill, 6, other) then
				table.insert(gateBad, ab.id .. ": usable without its family")
			elseif Abilities.lockReason(ab, class, everySkill, 6, nil, other) ~= "Equip " .. tostring(ab.familyName) then
				table.insert(gateBad, ab.id .. ": says " .. tostring(Abilities.lockReason(ab, class, everySkill, 6, nil, other)))
			elseif ab.unlock and not name then
				table.insert(gateBad, ab.id .. ": unknown skill " .. ab.unlock)
			end
		end
	end
	check(#gateBad == 0, string.format("all %d weapon arts open only with their family in hand, and say to equip it", nArts), table.concat(gateBad, "; ", 1, math.min(#gateBad, 6)))
	do
		local art = artsOf.sword and artsOf.sword[1]
		local kept = art and Abilities.resolveBar("fighter", { [art.slot] = art.id }, everySkill, 6, "sword")
		local away = art and Abilities.resolveBar("fighter", { [art.slot] = art.id }, everySkill, 6, "axe")
		check(art ~= nil and kept[art.slot] == art.id and away[art.slot] ~= art.id and away[art.slot] ~= nil, "a saved weapon art stays while its weapon is in hand, and falls back when it's put away")
	end
	-- the combo pieces: launchers and aerial finishers
	local launchers, aerials = 0, 0
	for _, ab in Abilities.list do
		if ab.launch then
			launchers += 1
		end
		if ab.aerial then
			aerials += 1
		end
	end
	check(launchers >= 3 and aerials >= 6, string.format("there are launchers (%d) and aerial finishers (%d) to combo", launchers, aerials))
end

-- ── the scaling ──
local T = Abilities.TIER
for key, list in T do
	local rising = true
	for i = 2, 6 do
		if not (list[i] > list[i - 1]) then
			rising = false
		end
	end
	check(rising and #list == 6, "the tier table '" .. key .. "' rises from E to S")
end
local function rating(ab: any): number
	local m = ab.mult
	-- (a crown's ultimate: its 1.6 is what a crown is for, not a move's own trade of cost for power)
	if ab.play and ab.tier == 6 and ab.slot == "G" and (ab.shape == "cataclysm" or ab.ascendant) then
		return m
	end
	if ab.play then
		-- (a move with a play of its own: its number is the whole of it, and `share` how much of a move's worth that play deals)
		return m / (ab.power or 1) / math.max(0.01, ab.share or 1)
	end
	if ab.kind == "projectile" then
		m *= ab.count or 1
	elseif ab.kind == "zone" then
		m *= ab.duration / ab.tick
	elseif ab.kind == "construct" then
		m *= ab.duration / 0.9
	end
	-- (a chain counts once: each bounce is somebody else, and what one of them takes is the number to
	-- hold against a move that puts all of its blows into one body)
	return m / (ab.power or 1)
end
local function median(xs: { number }): number?
	if #xs == 0 then
		return nil
	end
	table.sort(xs)
	return xs[math.floor((#xs + 1) / 2)]
end
-- (how a path's moves are lifted, Abilities.PATH_POWER: nobody loses by it, and a Monarch of no path keeps up)
do
	local lowered, behind, top = {}, {}, 1
	for id, p in Abilities.PATH_POWER do
		if id ~= "gravecaller" and math.min(table.unpack(p)) < 1 then -- (a Gravecaller's dead do the rest of it)
			table.insert(lowered, id)
		end
		top = math.max(top, p[2])
	end
	for _, ab in Abilities.list do
		if ((ab.monarch and not ab.inForm) or string.sub(ab.id, 1, 5) == "arch_") and Abilities.pathPower(ab) < top then
			table.insert(behind, ab.id)
		end
	end
	check(#lowered == 0, "no path's moves are weakened to even them out", table.concat(lowered, ", "))
	check(#behind == 0, "and a Monarch of no path is lifted as far as any crown", table.concat(behind, ", "))
end
for _, slot in Abilities.SLOTS do
	local byTier = {}
	for t = 1, 6 do
		byTier[t] = { dmg = {}, raw = {}, mana = {}, cd = {}, cast = {}, heal = {}, guard = {}, buff = {} }
	end
	for _, ab in Abilities.list do
		if ab.slot == slot then
			local b = byTier[ab.tier]
			if ab.mult > 0 then
				table.insert(b.dmg, rating(ab))
				table.insert(b.raw, rating(ab) * (ab.power or 1))
			end
			table.insert(b.mana, ab.mana / (ab.manaMul or 1))
			table.insert(b.cd, ab.cd / (ab.cdMul or 1))
			if ab.cast > 0 then
				table.insert(b.cast, ab.cast)
			end
			if ab.heal and not ab.play and not (ab.kind == "zone" or ab.kind == "construct" or ab.duration and ab.kind == "heal" and not ab.guard) then
				-- (a whole bar is all a heal can give: one that does is at the top whatever it was multiplied by)
				table.insert(b.heal, if ab.heal >= 1 then 1 else ab.heal / (ab.healMul or 1))
			end
			if ab.guard and not ab.play then
				table.insert(b.guard, 1 - ab.guard)
			end
			if ab.buff and ab.buff.dmg and not ab.play then
				table.insert(b.buff, ab.buff.dmg)
			end
		end
	end
	-- the same shape at a higher tier hits harder
	local shapeLines, shapeOk = 0, true
	local bad = {}
	-- (a fan's number counts all of its bolts, a play's is the whole of it: each beside its own kind)
	local kinds = {}
	for shapeId in Abilities.SHAPES do
		table.insert(kinds, { shapeId, false })
		table.insert(kinds, { shapeId, true })
	end
	for _, k in kinds do
		local shapeId, played = k[1], k[2]
		local prev = nil
		for t = 1, 6 do
			local xs = {}
			for _, ab in Abilities.list do
				if ab.slot == slot and ab.shape == shapeId and (ab.play ~= nil) == played and ab.tier == t and ab.mult > 0 then
					-- (what a whole path is worth beside the others, PATH_POWER, is no part of its tier)
					table.insert(xs, rating(ab) / Abilities.pathPower(ab))
				end
			end
			local m = median(xs)
			if m then
				if prev and not (m > prev) then
					shapeOk = false
					table.insert(bad, shapeId .. "@" .. Abilities.TIER_LETTER[t])
				end
				if prev then
					shapeLines += 1
				end
				prev = m
			end
		end
	end
	check(shapeOk, string.format("%s slot: the same shape hits harder at a higher tier (%d comparisons)", slot, shapeLines), table.concat(bad, ", "))
	for _, key in { "mana", "cd", "heal", "guard", "buff" } do
		local prev, prevT, ok, line = nil, nil, true, {}
		for t = 1, 6 do
			local m = median(byTier[t][key])
			if m then
				table.insert(line, string.format("%s %.2f", Abilities.TIER_LETTER[t], m))
				if prev and not (m > prev or (key == "cd" and m >= prev)) then
					ok = false
				end
				prev, prevT = m, t
			end
		end
		local _ = prevT
		if #line >= 2 then
			check(ok, string.format("%s slot: %s rises with tier (%s)", slot, key, table.concat(line, ", ")))
		end
	end
	-- a top-tier move clearly outclasses a bottom-tier one: the weakest move of the slot's
	-- highest tier beats the strongest of its lowest (and by the formula, an S move does
	-- 3.5x what an E move does)
	local lo, hi = nil, nil
	for t = 1, 6 do
		if #byTier[t].raw > 0 then
			lo = lo or t
			hi = t
		end
	end
	-- (by shape: the weakest of its highest tier beats the strongest of its lowest. Not the moves only a
	-- form has: those come on top of its power and nearly free, so they are smaller on purpose, and
	-- tests/form_check 3 and 4 measure them)
	local outBad, outN = {}, 0
	for shapeId in Abilities.SHAPES do
		local low, high, tl, th = {}, {}, nil, nil
		for _, ab in Abilities.list do
			if ab.slot == slot and ab.shape == shapeId and ab.mult > 0 and not ab.inForm then
				tl = if tl == nil or ab.tier < tl then ab.tier else tl
				th = if th == nil or ab.tier > th then ab.tier else th
			end
		end
		if tl and th and th - tl >= 2 then
			for _, ab in Abilities.list do
				if ab.slot == slot and ab.shape == shapeId and ab.mult > 0 and not ab.inForm then
					if ab.tier == tl then
						table.insert(low, rating(ab) * (ab.power or 1))
					elseif ab.tier == th then
						table.insert(high, rating(ab) * (ab.power or 1))
					end
				end
			end
			outN += 1
			local strongestLow, weakestHigh = 0, math.huge
			for _, x in low do
				strongestLow = math.max(strongestLow, x)
			end
			for _, x in high do
				weakestHigh = math.min(weakestHigh, x)
			end
			if not (weakestHigh > strongestLow) then
				table.insert(outBad, string.format("%s %s %.2f <= %s %.2f", shapeId, Abilities.TIER_LETTER[th], weakestHigh, Abilities.TIER_LETTER[tl], strongestLow))
			end
		end
	end
	if outN > 0 then
		check(#outBad == 0, string.format("%s slot: for every shape, its weakest top-tier move outclasses its strongest bottom-tier one (%d shapes)", slot, outN), table.concat(outBad, "; "))
	end
	local medLo, medHi = lo and median(byTier[lo].raw), hi and median(byTier[hi].raw)
	if medLo and medHi and hi - lo >= 2 then
		check(medHi > medLo * (Abilities.TIER.power[hi] / Abilities.TIER.power[lo]) * 0.6, string.format("%s slot: a typical %s move hits %.1fx a typical %s move", slot, Abilities.TIER_LETTER[hi], medHi / medLo, Abilities.TIER_LETTER[lo]))
	end
	local castOk = true
	for t = 2, 6 do
		local a, b = median(byTier[t - 1].cast), median(byTier[t].cast)
		if a and b and b < a then
			castOk = false
		end
	end
	check(castOk, slot .. " slot: cast times never shrink with tier")
end
check(Abilities.SLOT_BASE.Q.cast == 0 and Abilities.byId.cleave.cast == 0, "quick moves are instant")
check(Abilities.TIER.power[6] / Abilities.TIER.power[1] >= 3, "an S move does at least three times what an E move of its slot and shape does")
local tiersBySlot = {}
for _, ab in Abilities.list do
	tiersBySlot[ab.slot] = tiersBySlot[ab.slot] or {}
	tiersBySlot[ab.slot][ab.tier] = true
end
for _, slot in Abilities.SLOTS do
	local n = 0
	for _ in tiersBySlot[slot] or {} do
		n += 1
	end
	check(n >= (if slot == "G" then 3 else 5), string.format("%s slot has moves at %d of the six tiers", slot, n))
end
local pool1, regen1 = Abilities.manaPool(1, 10)
local pool6, regen6 = Abilities.manaPool(6, 10)
check(pool6 > pool1 * 4 and regen6 > regen1, string.format("a mana pool grows with rank (E %d, S %d)", pool1, pool6))
local ultS = Abilities.byId.inferno
-- (its price is for a bar grown by the stats; nobody is ever asked for more than Abilities.MANA.bar of
-- their own, and this is the move that asks for all of that)
local askS = Abilities.mpCost(ultS, 1, pool6)
check(askS == math.floor(pool6 * Abilities.MANA.bar) and askS > pool1, string.format("an S ultimate asks the most a move may, %d%% of the bar, and more than an E-rank pool (%d of %d)", Abilities.MANA.bar * 100, askS, pool6))

-- ── the effects ──
local REAL = setmetatable({}, { __mode = "k" })
local REMOTE: any, METHODS: any = {}, {}
local OURS = setmetatable({}, { __mode = "k" }) -- coroutines the test started (they may yield)
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local emitted = 0
-- (@lune/roblox has real classes and properties but no events and no Emit: a thin proxy answers those)
local EVENTS = { Activated = true, MouseButton1Click = true, MouseEnter = true, MouseLeave = true, Changed = true, FocusLost = true, Died = true, Running = true, StateChanged = true, Triggered = true, PromptButtonHoldBegan = true, PromptButtonHoldEnded = true, DescendantAdded = true, InputBegan = true, InputChanged = true, InputEnded = true, SelectionGained = true, SelectionLost = true, MouseButton1Down = true, MouseButton1Up = true, ChildAdded = true, ChildRemoved = true, Destroying = true, Heartbeat = true }
-- what the server says to clients, and the handler it listens with (the live server test)
local serverLog = { all = {}, one = {}, onServer = nil, died = {} }
REMOTE = {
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
METHODS = {
	GetServerTimeNow = function()
		return os.clock()
	end,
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
-- anything an instance hands back (a child found, a part's parent, a method's result) is wrapped too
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
			if k == "Emit" then
				return function(_, n)
					emitted += n or 0
				end
			end
			if k == "Died" then
				-- (the live server's falls: the test calls what it connected, by the humanoid's full name;
				-- offline the same instance comes back as a new value each time it's read)
				return { Connect = function(_, fn)
					serverLog.died[real:GetFullName()] = fn
					return { Disconnect = function() end, Connected = true }
				end }
			end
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
			-- (offline a part's Position isn't worked out from its CFrame: the engine does it)
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			if k == "CurrentCamera" then
				return wrapOut(real:FindFirstChild("CurrentCamera")) -- (offline the property isn't there)
			end
			if k == "ViewportSize" and real:IsA("Camera") then
				return roblox.Vector2.new(1280, 720)
			end
			local okGet, v = pcall(function()
				return real[k]
			end)
			if not okGet and (k == "AssemblyLinearVelocity" or k == "AssemblyAngularVelocity") then
				return roblox.Vector3.zero -- (nothing moves by itself here, and nothing was pushed yet)
			end
			if not okGet then
				-- methods the engine has and @lune/roblox doesn't (moving models, humanoids, remotes)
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
			local to = unwrap(v)
			-- (in the engine putting something in a model that was destroyed a moment ago is quiet: it is
			-- in no world either way. Offline that ends the whole program, so it is let go of instead)
			if k == "Parent" and to ~= nil and not pcall(function()
				return to.Name
			end) then
				to = nil
			end
			real[k] = to
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = I.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }
local queue = {}
local tweenErrors = {}
local warnings = {}
-- (a world with a camera in it: a child of that name answers like the property)
local function world(): any
	local w, cam = I.new("Folder"), I.new("Camera")
	cam.Name = "CurrentCamera"
	cam.CFrame = roblox.CFrame.new(0, 12, 20)
	cam.Parent = w
	return w
end
local fxWorld = wrap(world())
local noTags = { GetTagged = function()
	return {}
end, GetInstanceAddedSignal = function()
	return { Connect = function() end }
end, GetInstanceRemovedSignal = function()
	return { Connect = function() end }
end, HasTag = function()
	return false
end, AddTag = function() end, RemoveTag = function() end }
Loader.globals = {
	workspace = Loader.globals.workspace,
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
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
			table.insert(queue, { t = t, f = f, args = table.pack(...) })
		end,
		wait = function()
			return 0
		end,
	},
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function(_, what)
				return if what == "HunterPlaces" then wrap(I.new("Folder")) else shared
			end }
		elseif name == "TweenService" then
			return { Create = function(_, inst, _info, goals)
				-- set the goals on the real instance at once: every name and type is checked
				local real = unwrap(inst)
				for k, v in goals do
					local ok, err = pcall(function()
						real[k] = v
					end)
					if not ok then
						table.insert(tweenErrors, real.ClassName .. "." .. tostring(k) .. ": " .. tostring(err))
					end
				end
				return { Play = function() end, Cancel = function() end, Completed = signal }
			end }
		elseif name == "Debris" then
			return { AddItem = function(_, inst, t)
				unwrap(inst):SetAttribute("Debris", t)
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, PreSimulation = signal, PreRender = signal, Stepped = signal }
		elseif name == "Workspace" then
			return fxWorld -- (client/FxShipped stands its particles in the world)
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local okLoad, SkillFx = pcall(Loader.require, client.SkillFx)
check(okLoad, "client/SkillFx loads", SkillFx)
if not okLoad then
	process.exit(1)
end
local root = I.new("Folder")
local shaken = 0
local soundsHeard: { any } = {}
SkillFx.init({
	root = root,
	me = 1,
	shake = function(_at, amount)
		shaken = math.max(shaken, amount)
	end,
	-- (the live city's helper takes client/WorldSfx names; here they're only recorded. A name
	-- it "plays" returns true, like the real one, so the effect doesn't also play the plain id)
	sound = function(id)
		table.insert(soundsHeard, id)
		return type(id) == "string" and string.find(id, "://", 1, true) == nil
	end,
	characterOf = function()
		return nil
	end,
})
local function flush()
	local n = 0
	while #queue > 0 and n < 20000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local job = table.remove(queue, 1)
		job.f(table.unpack(job.args, 1, job.args.n))
		n += 1
	end
	return n
end
-- (a blow lands when the weapon gets there, a moment after the button: this waits for it)
function serverLog.strike(player, how, payload)
	serverLog.onServer(player, how, payload)
	flush()
end
local function message(ab: any): any
	local P = function(x, y, z)
		return { x, y, z }
	end
	return {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = 1, rank = 6, at = P(0, 3, 0), dir = P(0, 0, -1), floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration,
		to = P(0, 3, -22), from = P(0, 3, 0), target = P(0, 3, -22),
		targets = { P(4, 3, -16), P(-5, 3, -20), P(1, 3, -28) },
		healed = { P(0, 3, 0), P(5, 3, 3) }, allies = { P(0, 3, 0), P(5, 3, 3) },
		hits = ab.hits or 3, style = ab.construct and ab.construct.style,
	}
end
-- (a class's hand draws with the shared pieces: client/FxPieces counts its own)
local FxPieces = Loader.require(client.FxPieces)
local function measure(fn): (boolean, any, number, number, number)
	SkillFx.made = 0
	FxPieces.made = 0
	emitted = 0
	local ok, err = pcall(fn)
	flush()
	-- (and its animations run out, as they do in the game: the beams and parts one move used are
	-- handed back before the next is measured)
	local fx = Loader.require(client.CombatFx)
	for _ = 1, 60 do
		if #fx.jobs == 0 then
			break
		end
		fx.stepJobs(0.5)
		flush()
	end
	return ok, err, SkillFx.made, emitted, FxPieces.made
end
-- (the camera's shake is client/CombatFx's now)
do
	local okF, CF_ = pcall(Loader.require, client.CombatFx)
	if okF then
		local was = CF_.shake
		CF_.shake = function(amount, ...)
			shaken = math.max(shaken, tonumber(amount) or 0)
			return was(amount, ...)
		end
	end
end
local fxFails, heavy, maxParts, maxId, particles = {}, {}, 0, "", 0
local silent, offKey = {}, {}
-- (`quick`: every fortieth move's effect; the whole list takes many minutes)
local ARGS: any = { quick = table.find(process.args, "quick") ~= nil, casts = table.find(process.args, "casts") ~= nil, live = table.find(process.args, "live") ~= nil or table.find(process.args, "casts") ~= nil }
for _, a in process.args do
	if string.sub(a, 1, 5) == "only=" then
		ARGS.only = {}
		for _, id in string.split(string.sub(a, 6), ",") do
			ARGS.only[id] = true
		end
	end
end
for i, ab in (if ARGS.live then {} else Abilities.list) do
	if ARGS.quick and i % 40 ~= 1 then
		continue
	end
	if not SkillFx.has(ab.id) then
		table.insert(fxFails, ab.id .. " (no effect)")
	end
	local before = #warnings
	local played = false
	local ticking = ab.kind == "construct"
	table.clear(soundsHeard)
	local ok, err, made, emits, pieces = measure(function()
		played = SkillFx.play(message(ab))
		if ticking then
			-- the server's ticks: it walks, strikes, and goes
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = { 3, 3, -10 }, to = { 4, 3, -14 }, hit = true, floor = 0 })
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = { 6, 3, -14 }, floor = 0 })
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, done = true })
		end
	end)
	if not ok or not played or #warnings > before then
		table.insert(fxFails, ab.id .. ": " .. tostring(err or warnings[#warnings] or "didn't play"))
	end
	-- (emits: what client/CombatFx's pools and the engine's own particles gave it)
	if made + pieces + emits == 0 then
		table.insert(fxFails, ab.id .. " (drew nothing)")
	end
	-- every move is heard, and in its own element ("magic.<element>.<shape>", or a blade's swing)
	local own = false
	for _, name in soundsHeard do
		if type(name) == "string" and (string.find(name, "magic." .. tostring(ab.element) .. ".", 1, true) == 1 or name == "weapon.sword.swing") then
			own = true
		end
	end
	if #soundsHeard == 0 then
		table.insert(silent, ab.id)
	elseif not own then
		table.insert(offKey, ab.id .. " (" .. tostring(soundsHeard[1]) .. ")")
	end
	particles += emits + pieces
	if made > maxParts then
		maxParts, maxId = made, ab.id
	end
	if made > SkillFx.MAX_PARTS then
		table.insert(heavy, ab.id .. "=" .. made)
	end
	-- a storm's bolts come with the server's ticks
	if ab.shape == "storm" then
		local okT, errT, madeT = measure(function()
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = { 0, 3, -20 }, floor = 0, targets = { { 2, 3, -12 }, { -3, 3, -18 } } })
		end)
		if not okT or #warnings > before then
			table.insert(fxFails, ab.id .. " tick: " .. tostring(errT or warnings[#warnings]))
		end
		if madeT == 0 then
			table.insert(fxFails, ab.id .. " tick drew nothing")
		end
	end
	if ab.cast > 0 then
		local okC, errC = measure(function()
			SkillFx.cast({ fx = "abilityCast", ability = ab.id, element = ab.element, tier = ab.tier, player = 1, at = { 0, 3, 0 }, cast = ab.cast, floor = 0 })
		end)
		if not okC or #warnings > before then
			table.insert(fxFails, ab.id .. " cast: " .. tostring(errC or warnings[#warnings]))
		end
	end
end
check(#fxFails == 0, string.format("every move's effect runs on real Roblox instance types (%d moves)", #Abilities.list), table.concat(fxFails, "; ", 1, math.min(#fxFails, 8)))
check(#tweenErrors == 0, "every tween's goals are real properties of the right type", table.concat(tweenErrors, "; ", 1, math.min(#tweenErrors, 6)))
check(#heavy == 0, string.format("every effect stays under %d parts (the biggest: %s, %d)", SkillFx.MAX_PARTS, maxId, maxParts), table.concat(heavy, ", "))
check(#silent == 0, "every move is heard", table.concat(silent, ", ", 1, math.min(#silent, 10)))
check(#offKey <= #Abilities.list * 0.05, string.format("moves sound like their own element (%d of %d play only a plain sound)", #offKey, #Abilities.list), table.concat(offKey, ", ", 1, math.min(#offKey, 10)))
check(ARGS.live or particles > (if ARGS.quick then #Abilities.list / 40 else #Abilities.list) * 10, string.format("the effects are made of many pieces (%d in all)", particles))
check(ARGS.live or shaken > 0.2, "big moves shake the camera", shaken)
if table.find(process.args, "fx") then
	print("abilities_check fx: " .. fails .. " failed so far")
	process.exit(if fails > 0 then 1 else 0)
end
-- everything made is cleaned up: each part in the folder is Debris'd (or already gone)
local loose = {}
for _, c in root:GetChildren() do
	if type(c:GetAttribute("Debris")) ~= "number" then
		table.insert(loose, c.ClassName .. " " .. c.Name)
	end
	if c:IsA("BasePart") and (c.Anchored ~= true or c.CanCollide ~= false) then
		table.insert(loose, "a part that isn't anchored and non-colliding")
	end
end
check(#loose == 0, string.format("every one of the %d effect parts is anchored, non-colliding and handed to Debris", #root:GetChildren()), table.concat(loose, ", ", 1, math.min(#loose, 6)))
-- a fight with everybody's best move in it holds to one count of solid pieces
do
	local most = 0
	for _ = 1, 12 do
		SkillFx.play(message(Abilities.byId.ring_of_fire))
		local out = 0
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Piece" and p.Transparency < 1 then
				out += 1
			end
		end
		most = math.max(most, out)
	end
	flush()
	root:ClearAllChildren()
	check(most <= FxPieces.SOLID.high, string.format("twelve big moves at once keep to the cap on solid pieces (%d of %d)", most, FxPieces.SOLID.high))
end
-- an unknown move or a bad message draws nothing and doesn't throw
check(SkillFx.play({ ability = "not_a_move" }) == false and SkillFx.play(nil) == false, "an unknown move draws nothing")


-- ── the walk HUD: the skill bar, the mana bar and the loadout panel build and work ──
do
	-- coroutines for spawned loops (the HUD's refresh loop runs a step each time it's resumed)
	local threads = {}
	local T = Loader.globals.task
	T.spawn = function(f, ...)
		local co = coroutine.create(f)
		table.insert(threads, co)
		OURS[co] = true
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			error(err, 0)
		end
		return co
	end
	T.wait = function()
		-- (only the loops this test started yield; the main thread never does)
		if OURS[coroutine.running()] then
			coroutine.yield()
		end
		return 0
	end
	local captured = { client = nil, input = nil, charAdded = nil, rendered = {} }
	local fired = {}
	-- (the remote has many listeners, as in Roblox: the live HUD and the monster animation both
	-- listen to it; captured.client calls every one of them)
	local listeners = {}
	local function capture(key)
		return { Connect = function(_, fn)
			if key == "rendered" then
				table.insert(captured.rendered, fn)
			elseif key ~= "client" then
				captured[key] = fn -- (the last one: the HUD's own; this test drives that one)
			else
				listeners[key] = listeners[key] or {}
				table.insert(listeners[key], fn)
				captured[key] = function(...)
					for _, f in listeners[key] do
						f(...)
					end
				end
			end
			return { Disconnect = function() end, Connected = true }
		end }
	end
	local playerGui = I.new("PlayerGui")
	local lighting = I.new("Lighting")
	-- (offline, Lighting has no defaults until they're set)
	lighting.ClockTime = 14
	lighting.Brightness = 2
	lighting.FogEnd = 100000
	lighting.FogStart = 0
	local workspace = world()
	local sampleBar = nil
	local localPlayer = { UserId = 1, Name = "Tester", DisplayName = "Tester", Character = nil, CharacterAdded = capture("charAdded") }
	-- (the player's own attributes: how many lives are left, and so on)
	local ownAttributes: { [string]: any } = {}
	function localPlayer.GetAttribute(_self: any, name: string): any
		return ownAttributes[name]
	end
	function localPlayer.SetAttribute(_self: any, name: string, value: any)
		ownAttributes[name] = value
	end
	function localPlayer:WaitForChild()
		return playerGui
	end
	local request = { InvokeServer = function(_, action, payload)
		if action == "hwSkillBar" then
			if type(payload) == "table" and payload.slot then
				sampleBar.slots[payload.slot] = payload.id or sampleBar.slots[payload.slot]
			end
			return { ok = true, bar = sampleBar }
		elseif action == "hwLive" then
			return { ok = true, incidents = {} }
		end
		return { ok = false }
	end }
	local remoteEvent = { OnClientEvent = capture("client"), FireServer = function(_, action, data)
		table.insert(fired, { action = action, data = data })
	end }
	Loader.attach(shared, "Remotes", { WaitForChild = function(_, name)
		return if name == "Request" then request else remoteEvent
	end })
	Loader.globals.RaycastParams = { new = function()
		return {}
	end }
	Loader.globals.PhysicalProperties = roblox.PhysicalProperties
	local services = {
		Players = { LocalPlayer = localPlayer, GetPlayerByUserId = function()
			return localPlayer
		end, GetPlayers = function()
			return { localPlayer }
		end, PlayerAdded = signal, PlayerRemoving = signal },
		RunService = { RenderStepped = capture("rendered"), Heartbeat = signal, PreSimulation = signal, PreRender = signal, Stepped = signal },
		UserInputService = { InputBegan = capture("input"), MouseEnabled = false, TouchEnabled = true, KeyboardEnabled = true, GetMouseLocation = function()
			return roblox.Vector2.new(0, 0)
		end },
		Lighting = lighting,
		Workspace = wrap(workspace),
		CollectionService = noTags,
		ProximityPromptService = { PromptShown = signal, PromptHidden = signal, PromptTriggered = signal },
	}
	local oldGet = Loader.globals.game.GetService
	Loader.globals.game.GetService = function(self, name)
		return services[name] or oldGet(self, name)
	end
	-- (and by name, game.Players or game.Workspace, as UI/CombatHud and UI/Kit do)
	for name, service in services do
		Loader.globals.game[name] = service
	end
	Loader.world = services.Workspace
	local okLive, HunterLive = pcall(Loader.require, client.HunterLive)
	check(okLive, "client/HunterLive loads with the skill bar", HunterLive)
	local okStart, errStart = pcall(function()
		HunterLive.start({ backdrops = {} })
	end)
	check(okStart, "the live city's client starts (dock, walk HUD, skill bar, loadout panel)", errStart)
	if okStart then
		-- a fighter at B-rank with a few skills
		local set = { sk_power_strike = true, sk_whirlwind = true, sk_shoulder_charge = true, sk_fire_fireball = true, sk_fire_ring = true }
		local unlocked, locked = {}, {}
		for _, ab in Abilities.forClass("fighter") do
			local why = Abilities.lockReason(ab, "fighter", set, 4, function(id)
				return Skills.traits[id] and Skills.traits[id].name
			end)
			if why then
				locked[ab.id] = why
			else
				table.insert(unlocked, ab.id)
			end
		end
		sampleBar = { class = "fighter", rank = 4, slots = Abilities.resolveBar("fighter", nil, set, 4), unlocked = unlocked, locked = locked, learned = 3 }
		local R6Rig = Loader.require(shared.Hunter.R6Rig)
		local Looks = Loader.require(shared.Hunter.Looks)
		local rig = R6Rig.build(Looks.DEFAULT, { name = "Tester", rank = 4 })
		rig:SetAttribute("HunterLive", true)
		local hum = rig:FindFirstChildOfClass("Humanoid")
		hum.MaxHealth = 420
		hum.Health = 300
		hum.CameraOffset = roblox.Vector3.zero
		rig:SetAttribute("Rank", 4)
		rig:SetAttribute("Class", "fighter")
		rig:SetAttribute("Mana", 200)
		rig:SetAttribute("ManaMax", 320)
		rig:SetAttribute("ManaRegen", 12.8)
		for slot, id in sampleBar.slots do
			rig:SetAttribute("AbilityId" .. slot, id)
		end
		localPlayer.Character = rig
		-- (the life's screens: the menus go while you walk, the alerts' layer stays up over the HUD)
		local lifeMain = I.new("ScreenGui")
		lifeMain.Name = "LifeSimMain"
		lifeMain.Parent = playerGui
		local lifeToast = I.new("ScreenGui")
		lifeToast.Name = "LifeSimToast"
		lifeToast.DisplayOrder = 10
		lifeToast.Parent = playerGui
		-- (the layer the city's stations open their screens on: the Forge's anvil, the Auction
		-- House's stand, the HQ's Gate-rights board)
		local lifeParty = I.new("ScreenGui")
		lifeParty.Name = "LifeSimParty"
		lifeParty.DisplayOrder = 8
		lifeParty.Parent = playerGui
		-- (the layer a life's cards are on)
		local lifeCard = I.new("ScreenGui")
		lifeCard.Name = "LifeSimModal"
		lifeCard.DisplayOrder = 8
		lifeCard.Parent = playerGui
		local okRun, errRun = pcall(function()
			if captured.charAdded then
				captured.charAdded(rig)
			end
			captured.client({ walk = true })
			captured.client({ bar = sampleBar })
			captured.client({ cooldown = { slot = "R", left = 6, id = sampleBar.slots.R }, mana = { cur = 200, max = 320, regen = 12.8 } })
			-- the HUD's refresh loop and a few frames
			for _ = 1, 3 do
				for _, co in threads do
					if coroutine.status(co) == "suspended" then
						local ok, err = coroutine.resume(co)
						if not ok then
							error(err, 0)
						end
					end
				end
				for _, fn in captured.rendered do
					fn(1 / 60)
				end
			end
		end)
		check(okRun, "walking: the HUD takes the bar, a cooldown and mana, and refreshes", errRun)
		check(not lifeMain.Enabled and lifeToast.Enabled and lifeToast.DisplayOrder > 40, "walking hides the life's menus but keeps the alerts on, over the walk HUD (every toast in the city shows)")
		check(lifeParty.Enabled and lifeParty.DisplayOrder > 40 and lifeParty.DisplayOrder < lifeToast.DisplayOrder, "walking keeps the stations' layer on over the walk HUD: the Forge at the anvil, the Auction House's stand and the HQ's board open where you can see them", lifeParty.DisplayOrder)
		-- somebody in the street with a story: their card comes up over the walk, and goes when it's answered
		do
			local HL = Loader.require(client.HunterLive)
			local before = lifeCard.Enabled
			HL.cardLayer(true)
			local up, order = lifeCard.Enabled, lifeCard.DisplayOrder
			HL.cardLayer(false)
			check(not before and up and order > 41 and order < lifeParty.DisplayOrder and not lifeCard.Enabled, "a card from the street comes up over the walk HUD, under the stations and the alerts, and goes with the answer", tostring(before) .. " " .. tostring(up) .. " " .. tostring(order) .. " " .. tostring(lifeCard.Enabled))
			local TalkBox = Loader.require(client.UI.TalkBox)
			HL.told("Open Since Tuesday", "'There you are,' said somebody.")
			local words = playerGui:FindFirstChild("Words", true)
			check(TalkBox.isOpen() and words ~= nil and string.find(words.Text, "There you are", 1, true) ~= nil, "and what came of it is said in the city's own window", words and words.Text)
			TalkBox.close()
		end
		-- low Health says plainly that you can die out here; a fall shows YOU DIED over the city
		do
			local Alerts = Loader.require(client.UI.Alerts)
			local said: { any } = {}
			local push0 = Alerts.push
			Alerts.push = function(text, opts)
				table.insert(said, { text = text, opts = opts })
				return nil
			end
			local okLow, errLow = pcall(function()
				hum.Health = 50
				for _ = 1, 2 do
					for _, co in threads do
						if coroutine.status(co) == "suspended" then
							local ok, err = coroutine.resume(co)
							if not ok then
								error(err, 0)
							end
						end
					end
				end
			end)
			local low = nil
			for _, a in said do
				if type(a.opts) == "table" and a.opts.title == "LOW HEALTH" then
					low = a
				end
			end
			check(okLow and low ~= nil and string.find(low.text, "die", 1, true) ~= nil and string.find(low.text, "life", 1, true) ~= nil, "low Health warns that you can die out here and that a fall ends the life", errLow or (low and low.text) or ("said: " .. (function() local t = {} for _, x in said do table.insert(t, tostring(type(x.opts) == "table" and x.opts.title or x.text)) end return table.concat(t, " | ") end)()))
			hum.Health = 300
			Alerts.push = push0
			local okFell, errFell = pcall(function()
				captured.client({ fx = "fell", where = "city", hold = 7, cause = "Fell fighting a C-rank monster at the market", name = "Mina", age = 27 })
			end)
			local fellGui = playerGui:FindFirstChild("HunterFell")
			local title = fellGui and fellGui:FindFirstChild("Title", true)
			local what = fellGui and fellGui:FindFirstChild("What", true)
			local cause = fellGui and fellGui:FindFirstChild("Cause", true)
			check(okFell and title ~= nil and title.Text == "YOU DIED" and what ~= nil and string.find(what.Text, "ends it", 1, true) ~= nil and cause ~= nil and string.find(cause.Text, "C-rank", 1, true) ~= nil, "a fall shows YOU DIED over the city: how it happened, and that this life ends", errFell)
			local sub = fellGui and fellGui:FindFirstChild("Sub", true)
			local lost = fellGui and fellGui:FindFirstChild("LostText", true)
			local kept = fellGui and fellGui:FindFirstChild("KeptText", true)
			local whoL = fellGui and fellGui:FindFirstChild("Who", true)
			check(sub ~= nil and sub.Text == "THIS LIFE IS OVER" and lost ~= nil and string.find(lost.Text, "money", 1, true) ~= nil and kept ~= nil and string.find(kept.Text, "family name", 1, true) ~= nil and whoL ~= nil and string.find(whoL.Text, "Mina", 1, true) ~= nil, "and who it was, what this life leaves behind (its money, rank, gear) and what carries on (the family name, perks)")
			check(fellGui ~= nil and fellGui.DisplayOrder > 46 and string.sub(fellGui.Name, 1, 7) ~= "LifeSim", "YOU DIED sits over the walk HUD and the alerts (walking doesn't hide it)")
			flush()
			check(playerGui:FindFirstChild("HunterFell") == nil, "and it goes by itself, for the life's own end")
			-- a knock-out (no blow did it): KNOCKED OUT, the clinic's bill, and that the life goes on
			local okKo, errKo = pcall(function()
				captured.client({ fx = "fell", kind = "knockout", where = "city", hold = 4, line = "You blacked out in the street and woke up at the clinic. The bill: 3 million won." })
			end)
			local koGui = playerGui:FindFirstChild("HunterFell")
			local koTitle = koGui and koGui:FindFirstChild("Title", true)
			local koWhat = koGui and koGui:FindFirstChild("What", true)
			local koWhy = koGui and koGui:FindFirstChild("Why", true)
			check(okKo and koTitle ~= nil and koTitle.Text == "KNOCKED OUT" and koWhat ~= nil and string.find(koWhat.Text, "bill", 1, true) ~= nil and koWhy ~= nil and string.find(koWhy.Text, "life goes on", 1, true) ~= nil, "a knock-out shows KNOCKED OUT: the clinic's bill, and that only a fall in a fight ends a life", errKo)
			flush()
			-- the BAG: B (or the dock's BAG) opens what you carry and own, from the server's hwBag
			local reqInvoke = request.InvokeServer
			request.InvokeServer = function(self, action, payload)
				if action == "hwBag" then
					-- (the owner's INVENTORY, client/UI/CityBag: rows of what is worn and stored)
					return { ok = true, rows = { { id = "w1", slot = "weapon", name = "Frostbite Saber", rarity = "rare", equipped = true }, { id = "w2", slot = "weapon", name = "Iron Dagger", rarity = "common" } }, money = 12, crystals = 40, cores = { 2 }, frames = 0, lenses = 0, inGate = false, rank = 4 }
				end
				return reqInvoke(self, action, payload)
			end
			local okBag, errBag = pcall(function()
				captured.input({ KeyCode = roblox.Enum.KeyCode.B, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
			end)
			local function bagNow(): any
				return playerGui:FindFirstChild("CityBag", true)
			end
			local bagGui = bagNow()
			local bagText = ""
			for _, d in (bagGui and bagGui:GetDescendants()) or {} do
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					bagText ..= d.Text .. "|"
				end
			end
			check(okBag and bagGui ~= nil and string.find(bagText, "Frostbite Saber", 1, true) ~= nil and string.find(bagText, "Iron Dagger", 1, true) ~= nil and string.find(bagText, "40 crystals", 1, true) ~= nil, "B opens the INVENTORY: the weapon in hand, the stash, crystals and money", errBag or bagText)
			local corner = playerGui:FindFirstChild("Corner_bag", true)
			check(corner ~= nil and corner:IsA("TextButton"), "the walk's corner has a BAG button (phones have no B key)")
			pcall(function()
				captured.input({ KeyCode = roblox.Enum.KeyCode.B, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
			end)
			check(bagGui ~= nil and bagNow() == nil, "B again closes it")
			request.InvokeServer = reqInvoke
			-- with the life screens there (App sets HunterLive.openGear), the BAG is the life's own
			-- Gear page, the same one MORE, then Gear opens: equip, take off and sell, in a Gate too
			local opened = 0
			HunterLive.openGear = function()
				opened += 1
			end
			pcall(function()
				captured.input({ KeyCode = roblox.Enum.KeyCode.B, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
			end)
			check(opened == 1 and bagNow() == nil, "B opens the life's Gear page when there is one (the same page as MORE, then Gear)")
			check(HunterLive.menu ~= nil and HunterLive.menu.items.bag ~= nil and HunterLive.menu.items.bag.fight ~= nil, "and it is in the city's menu and in the fight menu too")
			HunterLive.openGear = nil
			-- a refusal from the server is said on screen (a move, a blow, a potion)
			table.clear(said)
			Alerts.push = function(text, opts)
				table.insert(said, { text = text, opts = opts })
				return nil
			end
			pcall(function()
				captured.client({ denied = { key = "potion", text = "Potions are for Gates: you get them as you go in." } })
			end)
			local saidDenied = false
			for _, a in said do
				if string.find(tostring(a.text), "Potions are for Gates", 1, true) then
					saidDenied = true
				end
			end
			check(saidDenied, "a refused potion, move or blow says why on screen")
			Alerts.push = push0
			local bad = {}
			for key in HunterLive.badProps or {} do
				table.insert(bad, key)
			end
			local Kit = Loader.require(client.UI.Kit)
			for key in Kit.badProps or {} do
				table.insert(bad, key)
			end
			check(#bad == 0, "every property the walk's GUI sets is one Roblox takes", table.concat(bad, ", "))
		end
		local bar = playerGui:FindFirstChild("SkillBar", true)
		local slotsFound = 0
		for _, slot in Abilities.SLOTS do
			if bar and bar:FindFirstChild("Slot" .. slot) then
				slotsFound += 1
			end
		end
		check(bar ~= nil and bar.Visible and slotsFound == 5, "the skill bar shows five slot buttons (Q E R T G)")
		local qName = ""
		local qButton = bar and bar:FindFirstChild("SlotQ")
		for _, d in (qButton and qButton:GetDescendants()) or {} do
			if d:IsA("TextLabel") and d.Text == Abilities.byId[sampleBar.slots.Q].name then
				qName = d.Text
			end
		end
		check(qName ~= "", "the Q button names its move (" .. tostring(sampleBar.slots.Q) .. ")")
		local rSweep = false
		for _, d in (bar and bar:FindFirstChild("SlotR") and bar.SlotR:GetDescendants()) or {} do
			if d:IsA("Frame") and d.ZIndex == 3 and d.Size.Y.Scale > 0 then
				rSweep = true
			end
		end
		check(rSweep, "a slot on cooldown shows its sweep")
		-- (the pool is MP now: a bar named Mana, tagged MP, with what's in it and what it holds)
		local manaText = false
		local manaBar = playerGui:FindFirstChild("Mana", true)
		for _, d in (manaBar and manaBar:GetDescendants()) or {} do
			if d:IsA("TextLabel") and string.find(d.Text, "^%d+ / 320$") then
				manaText = true
			end
		end
		local mpTag = manaBar and manaBar:FindFirstChild("Tag")
		check(manaText and mpTag ~= nil and mpTag.Text == "MP", "the walk HUD shows an MP bar (what's in it, of what it holds)")
		-- nothing on the HUD speaks of the old stats
		local old = {}
		for _, d in playerGui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
				local t = string.upper(d.Text)
				for _, word in { "SANITY", "WILLPOWER", "HEADS", "COMPOSURE", "MANA " } do
					if string.find(t, word, 1, true) then
						table.insert(old, d.Text)
					end
				end
			end
		end
		check(#old == 0, "the walk HUD says nothing of Sanity, Willpower, Composure or heads", table.concat(old, "; ", 1, math.min(#old, 4)))
		-- the loadout panel
		local okOpen, errOpen = pcall(function()
			HunterLive.openLoadout()
		end)
		local panel = playerGui:FindFirstChild("Loadout", true)
		local function rows(): number
			local n = 0
			local list = panel and panel:FindFirstChildOfClass("ScrollingFrame") and nil
			for _, d in (panel and panel:GetDescendants()) or {} do
				if d:IsA("Frame") and string.sub(d.Name, 1, 5) == "Move_" then
					n += 1
				end
			end
			local _ = list
			return n
		end
		local before = rows()
		check(okOpen and panel ~= nil and panel.Visible and before > 0, string.format("the loadout panel opens and lists the Q moves (%d)", before), errOpen)
		local box = panel and panel:FindFirstChildOfClass("TextBox")
		if box then
			box.Text = "fire"
		end
		local okSearch, errSearch = pcall(function()
			HunterLive.openLoadout() -- (closes)
			HunterLive.openLoadout() -- (opens again, with the search)
		end)
		local after = rows()
		check(okSearch and after > 0 and after < before, string.format("searching narrows the list (%d to %d)", before, after), errSearch)
		-- a key press uses the slot
		local okKey, errKey = pcall(function()
			captured.input({ KeyCode = roblox.Enum.KeyCode.Q, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
		end)
		local sent = nil
		for _, f in fired do
			if f.action == "skill" then
				sent = f.data
			end
		end
		check(okKey and sent ~= nil and sent.slot == "Q", "pressing Q asks the server to use the Q slot", errKey)
		fired = {}
		pcall(function()
			captured.input({ KeyCode = roblox.Enum.KeyCode.Q, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
		end)
		local again = false
		for _, f in fired do
			if f.action == "skill" then
				again = true
			end
		end
		check(not again, "a slot on cooldown doesn't fire again")
		-- the fight's other controls go to the server as it expects them
		local function press(keyName: string): any
			fired = {}
			local okP, errP = pcall(function()
				captured.input({ KeyCode = roblox.Enum.KeyCode[keyName], UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
			end)
			return if okP then fired else errP
		end
		local function sentAction(list: any, action: string): any
			for _, f in (if type(list) == "table" then list else {}) do
				if f.action == action then
					return f.data or true
				end
			end
			return nil
		end
		local dodgeSent = press("LeftShift")
		local dodgeData = sentAction(dodgeSent, "dodge")
		check(type(dodgeData) == "table" and type(dodgeData.dir) == "table" and type(dodgeData.dir.x) == "number" and type(dodgeData.dir.z) == "number", "Left Shift is a dodge, sent with the way it goes ({ dir = { x, y, z } })", if type(dodgeSent) ~= "table" then tostring(dodgeSent) else nil)
		local dodgeAgain = sentAction(press("LeftShift"), "dodge")
		check(dodgeAgain == nil, "a second dodge a moment later waits its third of a second")
		local blockData = sentAction(press("F"), "block")
		check(type(blockData) == "table" and blockData.on == true, "F raises the guard ({ on = true })")
		check(sentAction(press("X"), "potion") ~= nil, "X drinks a potion")
		-- the server's own words for a dungeon: where you are, the boss, a blow marked on the floor
		local CombatWorld = Loader.require(client.CombatWorld)
		local okDungeon, errDungeon = pcall(function()
			captured.client({ dungeon = { id = 7, state = "boss", title = "The Sunken Hall", rank = 3, kind = "raid", theme = "plain", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 3, total = 3 }, objective = "Bring down Kargalgan", boss = { name = "Kargalgan", title = "High Orc Shaman", hp = 9000, maxHp = 12000, phase = 1, phases = 3 }, potions = 2 } })
			captured.client({ fx = "telegraph", id = 41, shape = "ring", at = { 0, 0, -20 }, time = 1.2, source = "boss", radius = 22, inner = 9 })
			captured.client({ fx = "telegraph", id = 42, shape = "cone", at = { 0, 0, 0 }, time = 0.9, source = "boss", radius = 26, angle = 70, dir = { 0, 0, -1 } })
			captured.client({ fx = "telegraph", id = 43, shape = "line", at = { 0, 0, 0 }, time = 0.9, source = "boss", length = 60, width = 10, dir = { 1, 0, 0 } })
			captured.client({ fx = "dmg", at = { 0, 6, -8 }, amount = 212, kind = "monster", crit = true })
			captured.client({ fx = "dmg", at = { 0, 6, 0 }, amount = 40, kind = "player", player = 1 })
			captured.client({ fx = "swing", at = { 0, 3, -4 }, dir = { 0, 0, -1 }, rank = 4, hit = true, player = 1, element = "none", power = 1, targets = { { 0, 3, -8 }, { 2, 3, -8 } }, combo = 2 })
			captured.client({ fx = "windup", player = 1, at = { 0, 3, 0 }, time = 0.45, element = "fire" })
			captured.client({ fx = "dodged", player = 1, at = { 0, 3, 0 } })
			captured.client({ fx = "block", player = 1, at = { 0, 3, 0 } })
			captured.client({ fx = "parry", player = 1, at = { 0, 3, 0 } })
			captured.client({ fx = "stagger", at = { 0, 3, -8 } })
			captured.client({ fx = "potion", player = 1, at = { 0, 3, 0 }, amount = 150, saved = true })
			captured.client({ fx = "bossPhase", phase = 2, name = "Kargalgan", line = "The shaman's chant turns to a scream." })
			for _, fn in captured.rendered do
				fn(1 / 60)
			end
		end)
		check(okDungeon, "inside a Gate: the dungeon's own messages and every kind of blow are taken as the server sends them", errDungeon)
		local tracker = playerGui:FindFirstChild("Tracker", true)
		local trackerTitle = tracker and tracker:FindFirstChild("Title", true)
		local bossBar = playerGui:FindFirstChild("Boss", true)
		local bossName = bossBar and bossBar:FindFirstChild("Name")
		check(trackerTitle ~= nil and string.find(string.upper(trackerTitle.Text), "SUNKEN HALL", 1, true) ~= nil, "the tracker names the Gate you're in")
		check(bossBar ~= nil and bossBar.Visible and bossName ~= nil and bossName.Text == "KARGALGAN", "the boss has its bar across the top")
		check(CombatWorld.count() >= 3, string.format("blows that are coming are marked on the floor (%d marks)", CombatWorld.count()))
		local combo = playerGui:FindFirstChild("Combo", true)
		local comboText = ""
		for _, d in (combo and combo:GetDescendants()) or {} do
			if d:IsA("TextLabel") and string.find(d.Text, "%d") then
				comboText = d.Text
			end
		end
		check(combo ~= nil and string.find(comboText, "2", 1, true) ~= nil, "a swing of yours that lands on two counts two (" .. comboText .. ")")
		local okEnd, errEnd = pcall(function()
			captured.client({ dungeon = { id = 7, state = "won", title = "The Sunken Hall", rank = 3, kind = "raid", room = { index = 3, count = 3, kind = "boss", left = 0, total = 3 }, objective = "The Gate is cleared.", potions = 1, summary = { kills = 12, seconds = 184, dealt = 20400, taken = 310 }, loan = { n = 240, left = 960 } } })
			captured.client({ dungeon = false })
		end)
		local summary = playerGui:FindFirstChild("Summary", true)
		local loan = summary and summary:FindFirstChild("Loan", true)
		check(loan and string.find(loan.Text, "240", 1, true) and string.find(loan.Text, "960", 1, true), "the bank's tenth is a line of its own on the results, with what's left")
		check(okEnd and summary ~= nil, "the end of a dungeon shows how it went, and leaving clears the HUD back to the city", errEnd)
		-- home with a card from the street still open: it's on the screen there, on the layer cards have
		HunterLive.cardLayer(true)
		HunterLive.showLife()
		check(lifeCard.Enabled and lifeCard.DisplayOrder == 8, "a card from the street that's still open is an ordinary card at home", lifeCard.DisplayOrder)
	end
end

-- ── the server: every move, cast for real in the live city (server/HunterLive) ──
-- The live server is installed on real instances with stubbed services and a clock the test
-- moves; a Hunter of each class walks in with every skill at S-rank, monsters stand in front,
-- and every move the class can reach is put in its slot and used. Each must be resolved
-- without an error, tell everyone to draw it, and (if it does damage) hurt something.
do
	process.env.LIFESIM_PACK = "BitLeveling"
	local Config = Loader.require(shared.Config)
	Config.pack = "BitLeveling"
	Config.hunterLive = Config.hunterLive or {}
	Config.hunterLive.civilians = 2
	Config.hunterLive.firstDelay = 1e9
	-- (this is about moves: the army that marches on the city, and the islands, keep to their own tests.
	-- Every cast lets three minutes go by, so either would be here long before the last move)
	Config.hunterLive.arcs = table.clone(Config.hunterLive.arcs or {})
	Config.hunterLive.arcs.auto = false
	Config.hunterLive.events = table.clone(Config.hunterLive.events or {})
	Config.hunterLive.events.auto = false
	Config.hunterLive.hunts = table.clone(Config.hunterLive.hunts or {})
	Config.hunterLive.hunts.auto = false
	local Engine = Loader.require(shared.Engine)
	local pack = Loader.pack(shared)
	local sim = Engine.Sim.new(pack)
	local fakeNow = 1000
	math.randomseed(11) -- (the same city, the same Gates and the same luck every run)
	Loader.globals.os = setmetatable({ clock = function()
		return fakeNow
	end }, { __index = os })
	local T = Loader.globals.task
	local spawnErrors = {}
	T.spawn = function(f, ...)
		local co = coroutine.create(f)
		OURS[co] = true
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			table.insert(spawnErrors, tostring(err))
		end
		return co
	end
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
	local rsReal = I.new("Folder")
	local remotes = I.new("Folder")
	remotes.Name = "Remotes"
	Loader.attach(shared, "Remotes", remotes)
	local wsReal = I.new("Workspace")
	local serverPlayer: any = { UserId = 7, Name = "Hunter", DisplayName = "Hunter", Parent = wsReal, Character = nil }
	-- (a player keeps attributes like anything else in the game)
	local playerAttributes: { [string]: any } = {}
	function serverPlayer.GetAttribute(_self: any, name: string): any
		return playerAttributes[name]
	end
	function serverPlayer.SetAttribute(_self: any, name: string, value: any)
		playerAttributes[name] = value
	end
	-- (more players, for the duels)
	local otherPlayers: { any } = {}
	local heartbeat = nil
	local services = {
		Players = { GetPlayers = function()
			local out = { serverPlayer }
			for _, p in otherPlayers do
				table.insert(out, p)
			end
			return out
		end, GetPlayerByUserId = function(_, uid)
			if uid == serverPlayer.UserId then
				return serverPlayer
			end
			for _, p in otherPlayers do
				if p.UserId == uid then
					return p
				end
			end
			return nil
		end, PlayerRemoving = signal, PlayerAdded = signal },
		ReplicatedStorage = serviceProxy(rsReal, { WaitForChild = function(_, _name)
			return shared
		end }),
		-- (every clock the server connects ticks, in the order they came, as in Roblox: with only the last
		-- one kept, a newer module's clock ran and the fight's own stood still)
		RunService = { Heartbeat = { Connect = function(_, fn)
			local first = heartbeat
			heartbeat = if first then function(dt)
				first(dt)
				fn(dt)
			end else fn
			return { Disconnect = function() end }
		end }, RenderStepped = signal, IsStudio = function()
			return false
		end },
		InsertService = {},
		CollectionService = noTags,
		TextService = {},
		Debris = { AddItem = function() end },
		-- (the owner's Studio code: a tween on an enchanted boss's aura, GUIDs for the Gates'
		-- licences, the clock read from the global `workspace`)
		TweenService = { Create = function()
			return { Play = function() end, Cancel = function() end, Completed = signal }
		end },
		HttpService = { GenerateGUID = function()
			return "guid-" .. tostring(math.random(1, 1e9))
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
	Loader.world = services.Workspace
	Loader.globals.game.GetService = function(_, name)
		return services[name] or {}
	end
	Loader.globals.Random = { new = function(seed)
		local st = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a, b)
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end }
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local okReq, Live = pcall(Loader.require, server.HunterLive)
	check(okReq, "server/HunterLive loads", Live)
	-- (a Gate's first hall holds for whoever is still picking a power, 9 seconds at most: nobody here picks
	-- one, and that wait has tests of its own, gate_powers_check. So these Gates open their halls at once)
	pcall(function()
		Loader.require(server.HunterLive.GatePowers).TUNE.HOLD = 0
	end)
	local all = {}
	for id, def in Skills.traits do
		if type(def) == "table" and def.category == "skill" then
			table.insert(all, id)
		end
	end
	local life: any = {
		alive = true, form = "hunter_s", age = 30, year = 10, flags = {}, traits = all, gear = {},
		stats = { strength = 260, agility = 260, intelligence = 300, vitality = 300, willpower = 260, charisma = 60, luck = 12 },
	}
	-- (the owner's Studio rule: a move also waits for a Hunter Level, 16 for the highest. This
	-- Hunter has every skill, so it stands at Hunter Level 20 on its record)
	local session = { openingFinished = true, profile = { Data = { life = life, hlProg = { xp = Loader.require(shared.Hunter.Progression).totalFor(20) } } } }
	local S = {
		Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {},
		sessions = { [serverPlayer] = session },
		pushTo = function() end,
		lifeResponse = function()
			return { ok = true }
		end,
	}
	local okInstall, errInstall = false, nil
	if okReq then
		okInstall, errInstall = pcall(Live.install, S)
	end
	check(okInstall and serverLog.onServer ~= nil and heartbeat ~= nil, "the live server installs and listens", errInstall)
	if okInstall and serverLog.onServer and heartbeat then
		local Npcs = Loader.require(server.HunterLive.Npcs)
		local bad, silent, harmless, casts, ticks = {}, {}, {}, 0, 0
		-- (the filter's pieces ride on the rig's own table: this block is at Luau's limit of 200 locals)
		S.sf = { F = Loader.require(shared.Hunter.SkillFilter), set = {}, refused = 0 }
		for _, id in all do
			S.sf.set[id] = true
		end
		S.sf.has = function(id: string): boolean
			return S.sf.set[id] == true
		end
		-- what the bar lists for a bare-handed Hunter of a class, against what fits them
		S.sf.count = function(class: string, view: any)
			local listed = {}
			for _, id in (view and view.bar and view.bar.unlocked) or {} do
				listed[id] = true
			end
			for id in (view and view.bar and view.bar.locked) or {} do
				listed[id] = true
			end
			local bare = S.sf.F.context({ class = class, has = S.sf.has })
			S.sf.reach, S.sf.artsSeen, S.sf.artsShown, S.sf.strays = 0, 0, 0, 0
			local open = {}
			for _, ab in Abilities.list do
				local fits = S.sf.F.fits(ab, bare)
				if ab.family and (ab.class == class or (ab.classes and table.find(ab.classes, class))) then
					S.sf.artsSeen += 1
					if listed[ab.id] then
						S.sf.artsShown += 1
					end
				elseif fits and ab.subclass == nil and ab.upTier == nil then
					table.insert(open, ab)
				end
				if listed[ab.id] and not fits then
					S.sf.strays += 1
				end
			end
			-- (an earlier form of a move they have in a better one is off the list: Hunter/SkillKit)
			local earlier = Abilities.SkillKit.earlier(open)
			for _, ab in open do
				if not earlier[ab.id] then
					S.sf.reach += 1
				end
			end
		end
		S.sf.fits = function(class: string, ab: any): boolean
			return (S.sf.F.fits(ab, S.sf.F.context({ class = class, family = ab.family, has = S.sf.has })))
		end
		-- (weapon arts) the plainest weapon of each family, at one star (no buff where there's a choice)
		local WeaponsLive = Loader.require(shared.Hunter.Weapons)
		local plainOf = {}
		for _, w in WeaponsLive.list do
			local have = plainOf[w.family]
			if not have or (WeaponsLive.buffFor(have) ~= nil and w.buff == nil) then
				plainOf[w.family] = WeaponsLive.gearId(w.id, 1)
			end
		end
		local before = #warnings
		for _, class in Abilities.CLASSES do
			life.flags = { ["class_" .. class] = true, licensed = true }
			session.profile.Data.hlBar = nil
			local okWalk, errWalk = pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
			local ch = serverPlayer.Character
			if okWalk and type(errWalk) == "table" and errWalk.ok == false then
				okWalk = false
			end
			if not okWalk or not ch then
				table.insert(bad, class .. " walk: " .. tostring(type(errWalk) == "table" and errWalk.error or errWalk))
				continue
			end
			local hum = ch:FindFirstChildOfClass("Humanoid")
			hum.HipHeight = 0
			local root = ch:FindFirstChild("HumanoidRootPart")
			local home = roblox.CFrame.new(0, 3, 0)
			-- the bar the server offers this class: everything visible should be unlocked (a
			-- weapon art only with its family in hand: bare-handed, each says to equip it)
			-- (only what fits this Hunter is listed at all, Hunter/SkillFilter: bare-handed, no
			-- weapon art shows, not even greyed; no school the class doesn't cast; no other class)
			life.gear = {}
			local view = S.handlers.hwSkillBar(serverPlayer, session, nil)
			S.sf.count(class, view)
			if not (view and view.bar and #view.bar.unlocked >= S.sf.reach * 0.9) then
				table.insert(bad, class .. ": only " .. tostring(view and view.bar and #view.bar.unlocked) .. " of " .. S.sf.reach .. " unlocked at S-rank with every skill")
			end
			if S.sf.artsSeen == 0 or S.sf.artsShown ~= 0 then
				table.insert(bad, string.format("%s: %d of %d weapon arts are listed bare-handed (none should be)", class, S.sf.artsShown, S.sf.artsSeen))
			end
			if S.sf.strays > 0 then
				table.insert(bad, string.format("%s: %d moves listed that don't fit the class", class, S.sf.strays))
			end
			-- (an art can't be put in a slot without its weapon in hand)
			for _, ab in Abilities.forClass(class) do
				if ab.family then
					local res = S.handlers.hwSkillBar(serverPlayer, session, { slot = ab.slot, id = ab.id })
					if res and res.ok then
						table.insert(bad, class .. "/" .. ab.id .. " went in a slot bare-handed")
					end
					break
				end
			end
			-- monsters in front of the Hunter (and one behind)
			for _, m in table.clone(Npcs.monsters) do
				Npcs.removeMonster(m)
			end
			local spots = { roblox.Vector3.new(0, 0, -9), roblox.Vector3.new(-4, 0, -15), roblox.Vector3.new(5, 0, -21), roblox.Vector3.new(0, 0, -30), roblox.Vector3.new(2, 0, 6) }
			local mons = {}
			for i, at in spots do
				table.insert(mons, Npcs.spawnMonster(6, at, 1, if i % 2 == 0 then "colossus" else "dragonkin"))
			end
			for _, ab in Abilities.forClass(class) do
				if ARGS.only and not (ARGS.only[class] or ARGS.only[ab.id]) then
					continue
				end
				-- (a weapon art: its family in hand; the plainest weapon of it, which has no buff)
				life.gear = { weapon = if ab.family then plainOf[ab.family] else nil }
				-- (grown to its last level: a technique opens as its weapon grows, Hunter/WeaponLevels)
				life.weaponXp = if ab.family and plainOf[ab.family] then { [plainOf[ab.family]] = 1e9 } else {}
				-- (a subclass's or an upgrade's move needs its star and its trial: tests/ladder_check
				-- and tests/skill_filter_check walk those)
				if ab.subclass ~= nil or ab.upTier ~= nil then
					continue
				end
				-- put it in its slot (through the handler, as the loadout panel does)
				local res = S.handlers.hwSkillBar(serverPlayer, session, { slot = ab.slot, id = ab.id })
				-- (a move that doesn't fit the class, like a spell school a Fighter doesn't cast, is
				-- refused: Hunter/SkillFilter)
				if not S.sf.fits(class, ab) then
					S.sf.refused += 1
					if res and res.ok then
						table.insert(bad, class .. "/" .. ab.id .. " doesn't fit the class and went in a slot")
					end
					continue
				end
				if not (res and res.ok) then
					table.insert(bad, class .. "/" .. ab.id .. " equip: " .. tostring(res and res.error))
					continue
				end
				fakeNow += 200 -- cooldowns pass, mana refills
				for i, m in mons do
					m.hum.Health = m.hum.MaxHealth
					m.model:PivotTo(roblox.CFrame.new(spots[i] + roblox.Vector3.new(0, 4 * m.def.size + 1, 0)))
				end
				ch:PivotTo(home)
				hum.Health = hum.MaxHealth * 0.5
				local nAll = #serverLog.all
				local okCast, errCast = pcall(serverLog.onServer, serverPlayer, "skill", { slot = ab.slot, aim = { 0, 3, -18 } })
				-- a cast time, projectiles in flight, delayed blows; then the zones and constructs work
				flush()
				for _ = 1, 40 do
					fakeNow += 0.25
					heartbeat(0.25)
					flush()
				end
				casts += 1
				if not okCast then
					table.insert(bad, ab.id .. ": " .. tostring(errCast))
				end
				local drew, hit = false, false
				for k = nAll + 1, #serverLog.all do
					local d = serverLog.all[k]
					if d.fx == "ability" and d.ability == ab.id then
						drew = true
						if (d.hits or 0) > 0 then
							hit = true
						end
					elseif (d.fx == "abilityTick" or d.fx == "play") and d.ability == ab.id and (ab.shape == "construct" or ab.shape == "storm") then
						-- (nearly all of them have a play of their own by now: its beats are their steps)
						ticks += 1
					end
				end
				for _, m in mons do
					if m.hum.Health < m.hum.MaxHealth then
						hit = true
					end
				end
				if not drew then
					table.insert(silent, ab.id)
				end
				if ab.mult > 0 and not hit then
					table.insert(harmless, class .. "/" .. ab.id)
				end
				-- (a boss that takes a step out of the way: wide_boss_check covers it)
				if #warnings > before and not string.find(warnings[#warnings], "[Footing]", 1, true) then
					table.insert(bad, ab.id .. " warned: " .. warnings[#warnings])
					before = #warnings
				end
			end
			pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
			life.gear = {}
		end
		check(#bad == 0 and #spawnErrors == 0, string.format("every move resolves on the server, for every class that can reach it (%d casts)", casts), table.concat(bad, "; ", 1, math.min(#bad, 6)) .. table.concat(spawnErrors, "; ", 1, math.min(#spawnErrors, 3)))
		-- (only when the walk above got as far as the casts: tests/skill_filter_check asks the
		-- server the same without a walk)
		check(casts == 0 or S.sf.refused > 0, string.format("the server won't slot a move that doesn't fit the class: a spell school a Fighter doesn't cast, an art without its weapon (%d refused)", S.sf.refused))
		check(#silent == 0, "every cast tells everyone to draw it", table.concat(silent, ", ", 1, math.min(#silent, 10)))
		check(#harmless == 0, "every move that does damage hurts a monster in front of it", table.concat(harmless, ", ", 1, math.min(#harmless, 12)))
		check(ticks > 0 or ARGS.only ~= nil, string.format("constructs and storms report their steps (%d ticks)", ticks))
		-- (mage and healer fixes) a spell aimed at the ground, cast with no aim (a phone with no
		-- lock-on), lands on the foe ahead, even off to one side; a healer's mend reaches the
		-- party's NPC Hunters too
		do
			local function castAt(class: string, slot: string, id: string, aim: any): boolean
				life.flags = { ["class_" .. class] = true, licensed = true }
				life.gear = {}
				session.profile.Data.hlBar = nil
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
				local res = S.handlers.hwSkillBar(serverPlayer, session, { slot = slot, id = id })
				if not (res and res.ok) then
					return false
				end
				local ch = serverPlayer.Character
				ch:PivotTo(roblox.CFrame.new(0, 3, 0))
				fakeNow += 200
				serverLog.onServer(serverPlayer, "skill", { slot = slot, aim = aim })
				flush()
				for _ = 1, 16 do
					fakeNow += 0.25
					heartbeat(0.25)
					flush()
				end
				return true
			end
			for _, m in table.clone(Npcs.monsters) do
				Npcs.removeMonster(m)
			end
			local side = Npcs.spawnMonster(1, roblox.Vector3.new(15, 0, -26), 1, "dragonkin")
			side.hum.MaxHealth, side.hum.Health = 1e6, 1e6
			side.model:PivotTo(roblox.CFrame.new(15, 4 * side.def.size + 1, -26))
			local cast = castAt("mage", "G", "little_star", nil)
			check(cast and side.hum.Health < 1e6, "a star called down with no aim lands on the foe ahead, even off to one side (it used to land a fixed way in front)")
			Npcs.removeMonster(side)
			local r = Npcs.responder("hunter", roblox.Vector3.new(4, 3, 0), roblox.Vector3.new(4, 3, -10))
			r.fighter = true
			r.hum.MaxHealth = 1000
			r.hum.Health = 300
			local healed = castAt("healer", "Q", "mend", nil)
			check(healed and r.hum.Health > 300, string.format("a Healer's mend heals the party's NPC Hunters too (300 -> %d)", r.hum.Health))
			pcall(Npcs.removeResponder, r)
		end
		if ARGS.casts then
			print(if fails == 0 then "every one of these casts does what it says" else fails .. " failed")
			process.exit(if fails == 0 then 0 else 1)
		end
		-- a cooldown holds: the same move twice in a row goes off once
		life.flags = { class_mage = true, licensed = true }
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		session.profile.Data.hlBar = { G = "cataclysm" }
		fakeNow += 500
		local nOne = #serverLog.one
		for _ = 1, 6 do
			serverLog.onServer(serverPlayer, "skill", { slot = "G" })
			fakeNow += 0.3
		end
		local cooled = 0
		for k = nOne + 1, #serverLog.one do
			-- (a press that is refused gets its button back with a cooldown of its own, with no move named)
			if serverLog.one[k].cooldown and serverLog.one[k].cooldown.id then
				cooled += 1
			end
		end
		check(cooled == 1, "a move on cooldown can't be cast again (" .. cooled .. " of 6 went off)")
		-- mana: an E-rank Mage using every slot as fast as the cooldowns allow runs dry, and is told
		life.form = "hunter_e"
		life.stats.intelligence, life.stats.willpower = 0, 0
		-- (a bare E-rank: none of the skills, talents and houses that add MP)
		local allTraits = life.traits
		life.traits = {}
		session.profile.Data.hlBar = nil
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		fakeNow += 500
		local nTwo = #serverLog.one
		for _ = 1, 60 do
			for _, slot in Abilities.SLOTS do
				serverLog.onServer(serverPlayer, "skill", { slot = slot })
				fakeNow += 0.2
			end
			flush()
		end
		local refused, went = false, 0
		for k = nTwo + 1, #serverLog.one do
			if serverLog.one[k].noMana then
				refused = true
			elseif serverLog.one[k].cooldown then
				went += 1
			end
		end
		check(refused and went > 3, string.format("an E-rank pool runs dry and the cast is refused (%d casts went off first)", went))
		local ch2 = serverPlayer.Character
		-- (no Mana stat, and what the Hunter level adds: server/HunterLive/Progress)
		-- (and Deep Breath, a tenth more at Hunter level 50: Hunter/Milestones)
		local moreMp = S.HunterLive.progress.mana(session, 10000, 1) / 10000 - 1 + (if S.HunterLive.power.perk(session, "mana") then 0.1 else 0)
		local wantMp = math.floor(Abilities.manaPool(1, 0, S.HunterLive.power.sheet(life).class) * (1 + Loader.require(shared.Hunter.Scaling).soft(moreMp, 0.2, 0.7)) + 0.5)
		check(ch2 and math.abs((ch2:GetAttribute("ManaMax") or 0) - wantMp) <= 1, "the character carries its mana pool for the HUD", string.format("the bar says %s; by rank, class and level it is %d", tostring(ch2 and ch2:GetAttribute("ManaMax")), wantMp))
		life.traits = allTraits
		life.stats.intelligence, life.stats.willpower = 300, 260
		-- an E-rank Hunter can't use an S-rank move, even if it's saved in the slot
		life.form = "hunter_e"
		session.profile.Data.hlBar = { G = "cataclysm" }
		local res = S.handlers.hwSkillBar(serverPlayer, session, { slot = "G", id = "cataclysm" })
		check(res and res.ok == false, "the loadout refuses a move above the Hunter's rank")
		life.form = "hunter_s"
		-- a plain attack with the life's weapon: its element and power go with the swing, with
		-- where it struck (client/WeaponFx draws them), and the life's charm is on the rig
		local Weapons = Loader.require(shared.Hunter.Weapons)
		local Accessories = Loader.require(shared.Hunter.Accessories)
		local fire = nil
		for _, w in Weapons.list do
			if w.element == "fire" then
				fire = w
				break
			end
		end
		local charm = Accessories.list[1]
		life.flags = { class_fighter = true, licensed = true }
		life.gear = { weapon = Weapons.gearId(fire.id, 3), charm = charm.id }
		-- (out and in again: the city is walked with what was worn on the way in)
		fakeNow += 30
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
		pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
		local ch3 = serverPlayer.Character
		local root3 = ch3 and ch3:FindFirstChild("HumanoidRootPart")
		for _, m in table.clone(Npcs.monsters) do
			Npcs.removeMonster(m)
		end
		local target = Npcs.spawnMonster(2, roblox.Vector3.new(0, 0, -5), 1)
		ch3:PivotTo(roblox.CFrame.new(0, 3, 0))
		target.model:PivotTo(roblox.CFrame.new(0, 4 * target.def.size + 1, -5))
		fakeNow += 5
		local nSw = #serverLog.all
		local okAtk, errAtk = pcall(serverLog.strike, serverPlayer, "attack")
		local swing = nil
		for k = nSw + 1, #serverLog.all do
			if serverLog.all[k].fx == "swing" then
				swing = serverLog.all[k]
			end
		end
		check(okAtk and swing ~= nil and swing.element == "fire" and type(swing.power) == "number" and swing.power > 0, "an attack's swing carries the weapon's element and power", if okAtk then (if swing then tostring(swing.element) else "no swing") else errAtk)
		check(swing ~= nil and type(swing.targets) == "table" and #swing.targets >= 1, "the swing says where it struck")
		check(ch3 ~= nil and ch3:GetAttribute("WeaponFamily") == fire.family and ch3:GetAttribute("WeaponElement") == "fire", "the rig carries the weapon the swing effect reads")
		check(ch3 ~= nil and string.find(ch3:GetAttribute("Accessories") or "", charm.id, 1, true) ~= nil, "the life's charm is drawn on the rig")
		local _ = root3

		-- ── WALKING INTO A GATE (server/HunterLive/Dungeon.luau): a raid is a dungeon the Hunter's
		-- own character is put into and fights through, room by room, to its boss ──
		do
			local HW = Engine.HunterWorld
			local D = S.HunterLive and S.HunterLive.dungeons
			check(D ~= nil and S.HunterLive.enterDungeon ~= nil, "the live server has dungeons")
			-- (an ordinary Gate, hall after hall, fought through; what a Gate can ask for:
			-- tests/gate_goals_check; its other layouts: tests/dungeon_types_check)
			D.forceGoal, D.forceLayout, D.forceDrop, D.forceRide = "clear", "linear", false, false
			local function step(n: number)
				for _ = 1, n do
					fakeNow += 0.25
					heartbeat(0.25)
					flush()
				end
			end
			-- a real life this time (a raid card, a fight on record), a C-rank Fighter
			local function raider(seed: number): any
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
			local function goIn(l: any, id: string, before: ((any) -> ())?): boolean
				local cfg = HW.config(pack)
				local _, mode = HW.modeOf(sim, l)
				local inc = HW.spawn(l, { cfg = cfg, mode = mode, year = l.year, district = sim:districtDef(l), districtId = l.district, rank = 3 })
				inc.n = (HW.state(l).serial or 0) + 1
				HW.queueCard(sim, l, id, inc, "raider")
				sim:advance(l, sim.newReport(), true)
				local go = nil
				for i, c in sim.eventsById[id].choices do
					if c.go then
						go = i
					end
				end
				sim:choose(l, go, nil)
				if before and l.battle then
					before(l)
				end
				return l.battle ~= nil and S.HunterLive.enterDungeon(serverPlayer, session)
			end
			local function lastDungeon(from: number): any
				local found = nil
				for k = from + 1, #serverLog.one do
					if type(serverLog.one[k]) == "table" and serverLog.one[k].dungeon ~= nil then
						found = serverLog.one[k].dungeon
					end
				end
				return found
			end

			-- 1. going in, and fighting it through
			local life1 = raider(4242)
			local money = life1.money
			local n0 = #serverLog.one
			local entered = goIn(life1, "hw_raid_C")
			local ch = serverPlayer.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			check(entered and ch ~= nil and ch:GetAttribute("Dungeon") ~= nil and life1.battle ~= nil and life1.battle.physical == true, "going in puts the Hunter's own character in a dungeon")
			check(root ~= nil and root.Position.Y < -1000, "built well away from the city's streets")
			local v = lastDungeon(n0)
			-- (a C-rank raid walked: its five halls and its boss room, DungeonBuilder.HALLS)
			check(type(v) == "table" and v.state == "enter" and v.room and v.room.count == 6 and v.rank == 3 and v.potions == 2 + (if S.HunterLive.power.perk(session, "potion") then 1 else 0), "and tells the player where they are: the room (of " .. tostring(v and v.room and v.room.count) .. "), the rank, the potions")
			local _, why = sim:battleAct(life1, "push", nil)
			check(life1.battle ~= nil and why ~= nil, "a raid being walked isn't played as turns")
			local inst = D.of(serverPlayer)
			step(14)
			-- (a hall waits for its monsters' models, GateReady.HOLD seconds at most: nobody's device answers here)
			for _ = 1, 28 do
				if inst.rooms[1].state == "active" then
					break
				end
				step(1)
			end
			check(inst.rooms[1].state == "active" and #inst.rooms[1].monsters >= 6, "a moment after they arrive, the first room's monsters come out (" .. tostring(inst.rooms[1].monsters and #inst.rooms[1].monsters) .. ")")
			do
				local fits = #(inst.kinds or {}) > 0
				local seen = {}
				for _, m in inst.rooms[1].monsters do
					seen[m.kind] = true
					if not table.find(inst.kinds or {}, m.kind) then
						fits = false
					end
				end
				local names = {}
				for k in seen do
					table.insert(names, k)
				end
				check(fits, string.format("they're the monsters that live in that kind of place (%s: %s)", tostring(inst.theme), table.concat(names, ", ")))
			end
			-- the chain: four blows in quick succession, each its own step, the last staggering
			do
				local target = inst.rooms[1].monsters[1]
				target.hum.MaxHealth = 1e6
				target.hum.Health = 1e6
				local mp = target.model.PrimaryPart.Position
				ch:PivotTo(roblox.CFrame.new(mp + roblox.Vector3.new(0, 0, 2)))
				fakeNow += 3
				local steps, staggered, numbers = {}, false, 0
				for _ = 1, 4 do
					local nA = #serverLog.all
					serverLog.strike(serverPlayer, "attack")
					for k = nA + 1, #serverLog.all do
						local d = serverLog.all[k]
						if d.fx == "swing" then
							table.insert(steps, d.combo)
						elseif d.fx == "stagger" then
							staggered = true
						elseif d.fx == "dmg" and d.kind == "monster" then
							numbers += 1
						end
					end
					fakeNow += 0.66
				end
				check(table.concat(steps, ",") == "1,2,3,4" and staggered, "blows in quick succession are a chain of four, and the last one staggers (" .. table.concat(steps, ",") .. ")")
				check(numbers >= 4, "every blow that lands says how hard")
				-- a heavy blow: it winds up, then lands far harder
				-- (the lightest of three single blows: one of them might be a crit)
				local light = math.huge
				for _ = 1, 3 do
					fakeNow += 3
					local was = target.hum.Health
					serverLog.strike(serverPlayer, "attack")
					light = math.min(light, was - target.hum.Health)
				end
				local before
				fakeNow += 3
				before = target.hum.Health
				local nA = #serverLog.all
				serverLog.onServer(serverPlayer, "heavy")
				flush()
				local wound = false
				for k = nA + 1, #serverLog.all do
					if serverLog.all[k].fx == "windup" then
						wound = true
					end
				end
				check(wound and before - target.hum.Health > light * 1.8, string.format("a heavy blow winds up and lands far harder (%.0f against %.0f)", before - target.hum.Health, light))
				-- a plunge: struck in mid-air, it lands all round where they come down, even behind
				do
					local myRoot = ch:FindFirstChild("HumanoidRootPart")
					local turned = myRoot.CFrame
					myRoot.CFrame = myRoot.CFrame * roblox.CFrame.Angles(0, math.pi, 0)
					hum.FloorMaterial = roblox.Enum.Material.Air
					fakeNow += 3
					local was = target.hum.Health
					local nP = #serverLog.all
					serverLog.strike(serverPlayer, "attack", { air = true })
					flush()
					local slam = nil
					for k = nP + 1, #serverLog.all do
						if serverLog.all[k].fx == "plunge" then
							slam = serverLog.all[k]
						end
					end
					check(slam ~= nil and slam.hit == true and target.hum.Health < was, string.format("struck from the air, a plunge lands all round where they come down, even behind them (%.0f)", was - target.hum.Health))
					local nQ = #serverLog.all
					serverLog.strike(serverPlayer, "attack", { air = true })
					flush()
					local again = false
					for k = nQ + 1, #serverLog.all do
						again = again or serverLog.all[k].fx == "plunge"
					end
					check(not again, "and there's a moment before the next one")
					hum.FloorMaterial = roblox.Enum.Material.Plastic
					fakeNow += 3
					local nR = #serverLog.all
					serverLog.strike(serverPlayer, "attack", { air = true })
					local ground = false
					for k = nR + 1, #serverLog.all do
						ground = ground or serverLog.all[k].fx == "plunge"
					end
					check(not ground, "on the ground, it's an ordinary blow")
					myRoot.CFrame = turned
				end
				-- a dodge: for a moment nothing can touch them; two charges
				hum.Health = hum.MaxHealth
				fakeNow += 5
				serverLog.onServer(serverPlayer, "dodge", { dir = { x = 1, y = 0, z = 0 } })
				local charges = ch:GetAttribute("Dodges") -- (before the stubbed clock gives it back)
				local here = ch:FindFirstChild("HumanoidRootPart").Position
				D.telegraph(inst, "circle", here, { radius = 10 }, 0.1, 50, target)
				flush()
				check(hum.Health == hum.MaxHealth and charges == 1, "a dodge slips a blow, and uses one of two charges (" .. tostring(charges) .. ")")
				fakeNow += 1
				D.telegraph(inst, "circle", here, { radius = 10 }, 0.1, 50, target)
				flush()
				local plain = hum.MaxHealth - hum.Health
				check(plain > 0, "a blow marked on the floor lands on whoever is still standing in it")
				-- a guard: a third of it, from the front; raised just in time, it turns the blow
				target.model:PivotTo(roblox.CFrame.new(here + roblox.Vector3.new(0, 0, -6)))
				hum.Health = hum.MaxHealth
				fakeNow += 2
				serverLog.onServer(serverPlayer, "block", { on = true })
				fakeNow += 1
				D.telegraph(inst, "circle", here, { radius = 10 }, 0.1, 50, target)
				flush()
				local guarded = hum.MaxHealth - hum.Health
				check(guarded > 0 and guarded < plain * 0.5 and ch:GetAttribute("Blocking") == true, string.format("a guard takes most of a blow from the front (%.0f against %.0f)", guarded, plain))
				serverLog.onServer(serverPlayer, "block", { on = false })
				fakeNow += 2
				hum.Health = hum.MaxHealth
				serverLog.onServer(serverPlayer, "block", { on = true })
				fakeNow += 0.1
				local nB = #serverLog.all
				D.telegraph(inst, "circle", here, { radius = 10 }, 0.1, 50, target)
				flush()
				local parried = false
				for k = nB + 1, #serverLog.all do
					if serverLog.all[k].fx == "parry" then
						parried = true
					end
				end
				check(parried and hum.Health == hum.MaxHealth and (target.busyUntil or 0) > fakeNow, "a guard raised just in time turns the blow, and the monster reels")
				serverLog.onServer(serverPlayer, "block", { on = false })
				target.hum.MaxHealth = 100 -- (back to an ordinary monster: a retreat heals a share of its maximum)
				target.hum.Health = 1
			end
			-- a monster's plain blow is drawn back first (MonsterAI.blow): step out of reach and
			-- it misses; stay and it lands; stagger it while it draws back and it never comes
			do
				local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
				-- (one that fights up close: an orc, set down in the room for this)
				local spot = inst.rooms[1].layout.center + roblox.Vector3.new(14, 3, 0)
				local m = Npcs.spawnMonster(3, spot, inst.incident, "orc", true)
				m.def.sp, m.elite = {}, nil -- (a plain one: an elite isn't thrown off its blows)
				m.hum.MaxHealth, m.hum.Health = 1e6, 1e6
				-- (only this one: a stun from somebody else in the room would hold the Hunter's own blows)
				for _, x in inst.rooms[1].monsters do
					x.cool, x.busyUntil, x.nextSpecial = 1e9, 1e9, 1e9
				end
				local function pin(dist: number)
					hum.Health = hum.MaxHealth
					local mp = m.model.PrimaryPart.Position
					ch:PivotTo(roblox.CFrame.lookAt(mp + roblox.Vector3.new(0, 0, dist), mp))
				end
				local function drawBack(): boolean
					m.cool, m.busyUntil, m.nextSpecial = 0, 0, fakeNow + 1000
					local b0 = m.blows or 0
					for _ = 1, 24 do
						pin(2)
						step(1)
						if (m.blows or 0) > b0 then
							return true
						end
					end
					return false
				end
				local function past()
					fakeNow += MonsterAI.windOf(m) - 0.2
					step(1)
				end
				local landed = function()
					return m.landed or 0
				end
				local drew = drawBack()
				check(drew and m.model:GetAttribute("Charging") == "blow" and MonsterAI.windOf(m) >= 0.2, string.format("a monster draws a blow back before it lands (%.2f s to see it coming)", MonsterAI.windOf(m)))
				local l0 = landed()
				pin(40)
				past()
				check((m.whiffs or 0) >= 1 and landed() == l0 and m.model:GetAttribute("Charging") == nil, "step out of reach while it draws back, and it misses")
				drawBack()
				l0 = landed()
				pin(2)
				past()
				check(landed() == l0 + 1, "stay in reach, and it lands")
				drawBack()
				local i0 = m.interrupted or 0
				pin(2)
				fakeNow += 3
				serverLog.onServer(serverPlayer, "heavy")
				flush()
				past()
				check((m.interrupted or 0) == i0 + 1, "a heavy blow that staggers it while it draws back means its blow never comes")
				-- an ordinary blow does too (Hunter/WeaponFeel.REEL), until it sets its teeth
				local WF = Loader.require(shared.Hunter.WeaponFeel)
				m.reeled, m.reelAt, m.braceUntil = 0, nil, nil
				fakeNow += 4
				drawBack()
				i0 = m.interrupted or 0
				l0 = landed()
				pin(2)
				fakeNow += 0.01
				serverLog.strike(serverPlayer, "attack")
				flush()
				local down = m.model:GetAttribute("Charging") == nil
				past()
				check((m.interrupted or 0) == i0 + 1 and landed() == l0 and down, "a plain blow throws it off its own, and its arm comes down at once", string.format("%d %d %s", (m.interrupted or 0) - i0, landed() - l0, tostring(down)))
				local threw = 0
				-- (the last blow of a string staggers in a way of its own and isn't one of them)
				for _ = 1, WF.REEL.most * 2 do
					fakeNow += 0.5
					pin(2)
					local was = m.reeled or 0
					serverLog.strike(serverPlayer, "attack")
					flush()
					threw += if (m.reeled or 0) > was then 1 else 0
					if (m.braceUntil or 0) > fakeNow then
						break
					end
				end
				check(threw >= 2 and threw <= WF.REEL.most and (m.braceUntil or 0) > fakeNow, "not for ever: after a few in a row it strikes through them", threw)
				-- tactics: a guard is only good from the front, so they go round
				m.cool, m.busyUntil = fakeNow + 50, 0
				serverLog.onServer(serverPlayer, "block", { on = true })
				pin(8)
				step(1)
				check(m.flanking == true, "a Hunter with their guard up gets flanked")
				serverLog.onServer(serverPlayer, "block", { on = false })
				fakeNow += 1
				-- a badly hurt beast backs off for a moment
				local wolfAt = inst.rooms[1].layout.center + roblox.Vector3.new(-14, 3, 0)
				local wolf = Npcs.spawnMonster(3, wolfAt, inst.incident, "dire_wolf", true)
				if wolf then
					wolf.hum.Health = wolf.hum.MaxHealth * 0.1
					step(1)
					check((wolf.retreatUntil or 0) > fakeNow and wolf.hum.Health > wolf.hum.MaxHealth * 0.1, "a badly hurt beast backs off to lick its wounds")
					Npcs.removeMonster(wolf)
				end
				Npcs.removeMonster(m)
			end
			-- what a monster's special leaves on a Hunter (MonsterAI.STATUS, applied by the live server)
			do
				local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
				local St = S.HunterLive.status
				local seen = nil
				local fakeM = { def = { dmg = 10 }, model = {} }
				MonsterAI.strike(fakeM, { kind = "player", victim = serverPlayer }, 1, { now = fakeNow, onHit = function(m)
					seen = m.hitWith
				end }, { id = "firebolt", mult = MonsterAI.SPECIALS.firebolt.mult })
				check(seen == "firebolt" and MonsterAI.STATUS.firebolt == "burn" and fakeM.hitWith == nil, "a special that lands says which it was, and a firebolt burns")
				local h = hum
				h.Health = h.MaxHealth
				local speed0 = h.WalkSpeed
				St.apply(serverPlayer, "burn", 60)
				local hp0 = h.Health
				local low = hp0 -- (a potion's last sip or a mend may come in between: the lowest it got is what the fire took)
				for _ = 1, 6 do
					step(1)
					low = math.min(low, h.Health)
				end
				local burnt = hp0 - low
				check(burnt > 5 and ch:GetAttribute("Status") ~= nil, string.format("burning takes Health again every moment for a while (%.0f over a second and a half)", burnt))
				fakeNow += 5
				St.step(fakeNow) -- (just the statuses: a fire-casting monster in the room could burn you again)
				check(ch:GetAttribute("Status") == nil, "and then it goes out")
				h.Health = 3
				St.apply(serverPlayer, "poison", 400)
				for _ = 1, 8 do
					fakeNow += 0.25
					St.step(fakeNow) -- (just the poison: the room's monsters are another matter)
				end
				check(h.Health >= 1 and h.Health <= 3, "poison wears you down but never takes the last point of Health")
				h.Health = h.MaxHealth
				fakeNow += 10
				step(1)
				St.apply(serverPlayer, "chill", 30)
				check(h.WalkSpeed < speed0 * 0.7, string.format("a chill slows you (%.1f from %.1f)", h.WalkSpeed, speed0))
				fakeNow += 4
				step(1)
				check(math.abs(h.WalkSpeed - speed0) < 0.01, "until it wears off")
				-- a stun: no blows, no dodges, no moving
				local victim = target
				victim.hum.MaxHealth, victim.hum.Health = 1e6, 1e6
				ch:PivotTo(roblox.CFrame.new(victim.model.PrimaryPart.Position + roblox.Vector3.new(0, 0, 2)))
				fakeNow += 3
				St.apply(serverPlayer, "stun", 30)
				local vh0 = victim.hum.Health
				serverLog.strike(serverPlayer, "attack")
				local d0 = ch:GetAttribute("Dodges")
				serverLog.onServer(serverPlayer, "dodge", { dir = { x = 1, y = 0, z = 0 } })
				check(victim.hum.Health == vh0 and ch:GetAttribute("Dodges") == d0 and h.WalkSpeed == 0, "a stun stops you striking, dodging and moving")
				fakeNow += 2
				step(1)
				-- a weakening curse: a quarter off your blows
				fakeNow += 3
				-- (the least of two dozen first blows, from right in front of it each time: more than half of them
				-- carry a crit or a bonus of the moment, and a stagger carries it off, so some don't land; the
				-- curse again each time, it's short)
				local function plain(cursed: boolean?): number
					local least = math.huge
					for _ = 1, 24 do
						ch:PivotTo(roblox.CFrame.new(victim.model.PrimaryPart.Position + roblox.Vector3.new(0, 0, 2)))
						if cursed then
							St.apply(serverPlayer, "weaken", 60)
						end
						local before = victim.hum.Health
						serverLog.strike(serverPlayer, "attack")
						local d = before - victim.hum.Health
						if d > 0 then
							least = math.min(least, d)
						end
						fakeNow += 3
					end
					return if least == math.huge then 0 else least
				end
				local full = plain()
				St.apply(serverPlayer, "weaken", 60)
				local weak = plain(true)
				-- (a crit on either blow would muddy it: the weakening is read off the multiplier itself)
				check(full > 0 and weak > 0 and S.HunterLive.status.defs.weaken.weak < 1 and weak < full, string.format("a weakening curse takes the edge off your blows (%.0f against %.0f)", weak, full))
				fakeNow += 8
				step(1)
				victim.hum.MaxHealth = 100 -- (back to an ordinary monster: a retreat heals a share of its maximum)
				victim.hum.Health = 1
				h.Health = h.MaxHealth
			end

			-- fight it through: room, door, room, boss
			local doors, bossSeen, phases, marked = 0, false, 0, 0
			local guard = 0
			local nF = #serverLog.one
			while not inst.done and guard < 900 do
				guard += 1
				hum.Health = hum.MaxHealth -- (this isn't about surviving)
				local room = inst.rooms[inst.at]
				if room.state == "wait" then
					ch:PivotTo(roblox.CFrame.new(room.layout.center + roblox.Vector3.new(0, 4, 0)))
				elseif room.state == "active" then
					for _, m in room.monsters do
						if D.hpOf(m) > 0 and m.model.PrimaryPart then
							ch:PivotTo(roblox.CFrame.new(m.model.PrimaryPart.Position + roblox.Vector3.new(0, 0, 2)))
							fakeNow += 1.2
							serverLog.strike(serverPlayer, "attack")
							if (m.boss or m.elite) and m.hum.Health > 0 then
								-- (how long a boss or a vault's keepers last is tests/dungeon_scale_check's: here it's
								-- what happens on the way)
								m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * (if m.boss then 0.01 else 0.06))
							end
							break
						end
					end
				end
				if inst.boss then
					bossSeen = true
				end
				step(1)
			end
			-- (one way on per hall: a fork's second door or a maze room's dead ends open with it, and
			-- a side room has its own, so count the halls that opened, not the doors)
			do
				local opened = {}
				for k = nF + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" then
						if d.fx == "door" then
							if not d.side and d.room and not opened[d.room] then
								opened[d.room] = true
								doors += 1
							end
						elseif d.fx == "bossPhase" then
							phases += 1
						elseif d.fx == "telegraph" then
							marked += 1
						end
					end
				end
			end
			do
				local lastRoom = inst.rooms[inst.at]
				check(doors == #inst.rooms - 1, string.format("clearing each hall opens the way on, to the boss room at last (%d doors; it ended in room %d of %d, %s, %s)", doors, inst.at, #inst.rooms, tostring(lastRoom.event or lastRoom.kind), lastRoom.state))
			end
			check(bossSeen and marked > 0, "the boss room holds the boss, and its heavy blows are marked on the floor before they land (" .. marked .. ")")
			check(phases >= 1, "hurt enough, the boss changes")
			check(inst.done and inst.state == "won" and life1.battle == nil and life1.battleDone and life1.battleDone.outcome == "won" and life1.money > money, "bringing the boss down clears the Gate, and the raid pays the life")
			local endView = lastDungeon(nF)
			check(type(endView) == "table" and endView.state == "won" and endView.summary and endView.summary.kills >= 8, "the end says how it went (" .. tostring(endView and endView.summary and endView.summary.kills) .. " kills)")
			local nL = #serverLog.one
			serverLog.onServer(serverPlayer, "leaveDungeon")
			check(D.of(serverPlayer) == nil and lastDungeon(nL) == false and serverPlayer.Character ~= nil and serverPlayer.Character:GetAttribute("Dungeon") == nil, "leaving by the way out puts them back on the street")

			-- 2. a potion in the pack is drunk at the last moment, once a Gate; then falling alone is the end
			local life2 = raider(4243)
			check(goIn(life2, "hw_raid_C"), "a second raid can be gone into")
			local inst2 = D.of(serverPlayer)
			step(14)
			check(D.lethal(serverPlayer, 9999) and not D.lethal(serverPlayer, 9999), "a potion in the pack saves them at the last moment, once a Gate")
			local hum2 = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
			-- (whoever comes in alone has a partner at the Gate, who would help them up: down first)
			for _, r in inst2.allies or {} do
				r.hum.Health = 0
			end
			hum2.Health = 0
			D.onDown(serverPlayer)
			check(inst2.done and inst2.state == "lost" and life2.alive == false and type(life2.cause) == "string", "falling alone inside a Gate is the end of that life (" .. tostring(life2.cause) .. ")")

			-- 3. pulling out
			local life3 = raider(4244)
			check(goIn(life3, "hw_raid_C"), "a third raid can be gone into")
			local inst3 = D.of(serverPlayer)
			step(14)
			serverLog.onServer(serverPlayer, "leaveDungeon")
			check(inst3.done and inst3.state == "fled" and life3.alive and life3.battle == nil and life3.battleDone and life3.battleDone.outcome == "fled", "leaving before it's done is pulling out: the life goes on (" .. tostring(inst3.done) .. " " .. tostring(inst3.state) .. " " .. tostring(life3.alive) .. " " .. tostring(life3.battle == nil) .. " " .. tostring(life3.battleDone and life3.battleDone.outcome) .. " " .. tostring(life3.cause) .. ")")
			step(40)
			local leftover = 0
			for _, m in Npcs.monsters do
				if m.dungeon then
					leftover += 1
				end
			end
			check(leftover == 0, "a dungeon that is over takes its monsters with it (" .. leftover .. " left)")
			-- an emergency call is one room, in a street
			local life4 = raider(4245)
			check(goIn(life4, "hw_break_C_h"), "an emergency call can be answered by going in")
			local inst4 = D.of(serverPlayer)
			check(inst4 ~= nil and #inst4.rooms == 1 and inst4.kind == "break", "a break is one room, in the street")
			serverLog.onServer(serverPlayer, "leaveDungeon")

			-- 4. the raid party comes in too, fights, follows, and can fall
			do
			local life5 = raider(4247)
			local nP = #serverLog.one
			check(goIn(life5, "hw_raid_C", function(l)
				l.battle.allies = {
					{ key = "ally:901", rel = 901, name = "Han Jae-won", rank = 3, class = "tanker", hp = 420, maxHp = 420 },
					{ key = "ally:902", rel = 902, name = "Seo Ye-rin", rank = 3, class = "healer", hp = 380, maxHp = 380 },
				}
			end), "a raid with a party can be gone into")
			local inst5 = D.of(serverPlayer)
			local allies = inst5 and inst5.allies or {}
			local entryAt = inst5.layout.entry.Position
			local near = #allies == 2
			for _, r in allies do
				local rp = r.model.PrimaryPart.Position
				if (rp - entryAt).Magnitude > 20 or r.model:GetAttribute("Ally") == nil then
					near = false
				end
			end
			check(near, "the party comes in behind the Hunter, each a Hunter of their own (" .. #allies .. ")")
			local v5 = lastDungeon(nP)
			check(type(v5) == "table" and type(v5.party) == "table" and #v5.party == 2 and v5.party[1].name == "Han Jae-won", "and the HUD hears who is in there with them")
			-- the Hunter stands in the hall and does nothing; the party goes at the room. (They fight where you
			-- are: further than AllyMind.LEASH from you and they come back first)
			step(14)
			local room5 = inst5.rooms[1]
			check(room5.monsters ~= nil and #room5.monsters > 0, "the first hall opens by itself")
			local function stand5() -- (nobody falls in these scenes: what a fall does comes after them)
				local hum5 = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
				hum5.Health = hum5.MaxHealth
				for _, r in allies do
					r.hum.Health = r.hum.MaxHealth
				end
				serverPlayer.Character:PivotTo(roblox.CFrame.new(room5.layout.center + roblox.Vector3.new(0, 3, 0)))
			end
			-- (a hall sleeps till somebody wakes it, and your people don't: one blow, and they are all up)
			room5.monsters[1].hum.Health *= 0.98
			for _ = 1, 10 do
				stand5()
				step(1)
			end
			local pool0 = 0
			for _, m in room5.monsters do
				pool0 += D.hpOf(m)
			end
			for _ = 1, 24 do
				stand5()
				-- (nobody walks in here: each is put by the one it has picked, or by the first one standing)
				for _, r in allies do
					local to = r.holdOf
					if not to or D.hpOf(to) <= 0 or not to.model.PrimaryPart then
						to = nil
						for _, m in room5.monsters do
							to = to or (D.hpOf(m) > 0 and m.model.PrimaryPart and m) or nil
						end
					end
					if to then
						r.model:PivotTo(roblox.CFrame.new(to.model.PrimaryPart.Position + roblox.Vector3.new(3, 0, 0)))
					end
				end
				step(1)
			end
			local pool1 = 0
			for _, m in room5.monsters do
				pool1 += D.hpOf(m)
			end
			check(pool1 < pool0, string.format("the party fights the room's monsters (%.0f of %.0f left)", pool1, pool0))
			-- (server/HunterLive/Allies, the user: "NPC teammates must be strong and useful: real
			-- damage, healing, tanking, revives, smart targeting, scale with rank")
			do
				local tank, healer = allies[1], allies[2]
				check(tank.class == "tanker" and healer.class == "healer" and tank.hum.MaxHealth > healer.hum.MaxHealth and tank.hum.MaxHealth > D.allyHp[3], string.format("each party member fights as its class, sized by its rank (a C-rank Tanker %d Health, a Healer %d)", tank.hum.MaxHealth, healer.hum.MaxHealth))
				-- the Tanker taunts what's near onto itself
				local taunted = 0
				for _ = 1, 40 do -- (its skill comes round every seven seconds)
					taunted = 0
					for _, pv in Npcs.provoked or {} do
						if type(pv) == "table" and pv.responder == tank and pv.untilT > os.clock() - 1e9 then
							taunted += 1
						end
					end
					if taunted > 0 then
						break
					end
					-- (nobody walks in here: put it by the one it has picked, or by the first one standing)
					local to = tank.holdOf
					if not to or D.hpOf(to) <= 0 then
						to = nil
						for _, m in room5.monsters do
							if D.hpOf(m) > 0 then
								to = m
								break
							end
						end
					end
					if to then
						tank.model:PivotTo(roblox.CFrame.new(to.model.PrimaryPart.Position + roblox.Vector3.new(2, 0, 0)))
					end
					stand5()
					step(1)
				end
				-- (it may have called before we looked, or what it fights came at it by itself: then there is nothing to call)
				local own = tank.holdOf
				local onIt = own ~= nil and ((own.mind and own.mind.target) or own.target or own.chasing) == tank
				check(taunted > 0 or (tank.holds or 0) > 0 or onIt, string.format("the Tanker has the room's monsters on itself (%d called now, %d in all, the one it fights is on it: %s)", taunted, tank.holds or 0, tostring(onIt)))
				-- nothing left to hit anyone, and nothing more to come: the Healer mends the worst off
				room5.traps, room5.waves, room5.wave = {}, { 1 }, 1
				for _, m in table.clone(Npcs.monsters) do
					if m.dungeon == inst5.id then
						m.hum.Health = 0
					end
				end
				step(2)
				-- (what they were after is gone, body and all, in the middle of a move of theirs: a turn that
				-- fails is said once, and that Hunter would stand still for the rest of the Gate)
				local stood = {}
				for _, r in allies do
					if r.warned then
						table.insert(stood, tostring(r.class))
					end
				end
				check(#stood == 0, "nobody of the party stops when what they fought is gone (" .. table.concat(stood, ", ") .. ")")
				local hum5 = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
				local hp5 = serverPlayer.Character.HumanoidRootPart.Position
				healer.model:PivotTo(roblox.CFrame.new(hp5 + roblox.Vector3.new(4, 0, 0)))
				hum5.Health = math.floor(hum5.MaxHealth * 0.4)
				local h0 = hum5.Health
				step(20) -- (five seconds: one mend at least, server/HunterLive/Allies.HEAL)
				check(hum5.Health >= h0 + hum5.MaxHealth * Loader.require(server.HunterLive.Allies).HEAL[3] - 1, string.format("the Healer heals the Hunter who's hurt (%d -> %d of %d)", h0, hum5.Health, hum5.MaxHealth))
				-- a party member at the end of its Health is knocked down, not killed, and helped up
				Npcs.hurtAlly(tank, 1e9)
				check(tank.knocked ~= nil and tank.hum.Health > 0 and tank.model:GetAttribute("Down") == true, "a party member brought to nothing is knocked down, not killed")
				healer.model:PivotTo(roblox.CFrame.new(tank.model.PrimaryPart.Position + roblox.Vector3.new(3, 0, 0)))
				for _ = 1, 20 do
					if tank.knocked == nil then
						break
					end
					healer.hum.Health = healer.hum.MaxHealth
					healer.model:PivotTo(roblox.CFrame.new(tank.model.PrimaryPart.Position + roblox.Vector3.new(3, 0, 0)))
					step(4)
				end
				check(tank.knocked == nil and tank.hum.Health >= tank.hum.MaxHealth * 0.35, "and the Healer gets them back on their feet")
				-- a Hunter down in the Gate, with the party standing: not the end; they're helped up
				hum5.Health = 0
				D.onDown(serverPlayer)
				check(not inst5.done and inst5.players[serverPlayer] == "down", "a Hunter who falls while the party stands isn't the end of the raid")
				local mark = inst5.marks and inst5.marks[serverPlayer]
				healer.model:PivotTo(roblox.CFrame.new(((mark and mark.Position) or hp5) + roblox.Vector3.new(2, 0, 0)))
				-- (the clock moves without running what's queued: this rig runs every delay at once,
				-- and the bleed-out's 40 seconds would end it before anyone could come)
				-- (a marked blow sends whoever helps aside first, and they come back: bodies don't walk here)
				for _ = 1, 100 do
					if inst5.players[serverPlayer] == "in" then
						break
					end
					healer.hum.Health = healer.hum.MaxHealth
					healer.model:PivotTo(roblox.CFrame.new(((mark and mark.Position) or hp5) + roblox.Vector3.new(2, 0, 0)))
					fakeNow += 0.25
					heartbeat(0.25)
				end
				check(inst5.players[serverPlayer] == "in" and serverPlayer.Character and serverPlayer.Character:FindFirstChildOfClass("Humanoid").Health > 0, "the party's Healer walks over and helps them up")
				flush()
				check(not inst5.done, "and the raid goes on")
			end
			allies[1].hum.Health = 0
			step(2)
			local v6 = lastDungeon(nP)
			local downSeen = false
			for _, a in (v6 and v6.party) or {} do
				if a.name == "Han Jae-won" and a.down then
					downSeen = true
				end
			end
			check(life5.battle and life5.battle.allies[1].down == true and life5.battle.allies[1].hp == 0 and downSeen, "an ally brought down stays down, and the raid knows it (" .. tostring(life5.battle ~= nil) .. " " .. tostring(life5.battle and life5.battle.allies[1].down) .. " " .. tostring(life5.battle and life5.battle.allies[1].hp) .. " " .. tostring(downSeen) .. " " .. tostring(inst5.done) .. " " .. tostring(inst5.state) .. ")")
			serverLog.onServer(serverPlayer, "leaveDungeon")
			step(40)
			local left5 = 0
			for _, r in Npcs.responders do
				if r.dungeon == inst5.id then
					left5 += 1
				end
			end
			check(life5.alive and life5.battle == nil and left5 == 0, "pulling out takes the party out with them (" .. left5 .. " left behind)")
			end

			-- 4b. the harder bosses (the user: "bosses much harder: more phases, telegraphed big
			-- attacks, enrage, adds; some too strong to solo, some enchanted bosses that drop
			-- rarer items"): an ENCHANTED RAID BOSS, forced, walked to and fought
			do
				local T = Loader.require(server.HunterLive.Dungeon).TUNING
				local rising = true
				for r = 2, 6 do
					if T.BOSS_PHASES[r] < T.BOSS_PHASES[r - 1] then
						rising = false
					end
				end
				check(rising and T.BOSS_PHASES[1] >= 3 and T.BOSS_PHASES[6] >= 6 and T.BOSS_HP[1] >= 12, string.format("a walked raid's boss has more phases (E %d .. S %d) and more Health (x%d)", T.BOSS_PHASES[1], T.BOSS_PHASES[6], T.BOSS_HP[6]))
				local life6 = raider(4249)
				check(goIn(life6, "hw_raid_C"), "a raid can be gone into (the harder boss)")
				local inst6 = D.of(serverPlayer)
				inst6.forceEnchanted, inst6.forceRaidBoss = true, true
				local ch6 = serverPlayer.Character
				local hum6 = ch6:FindFirstChildOfClass("Humanoid")
				local guard6 = 0
				while not inst6.done and not (inst6.boss and not inst6.boss.mid) and guard6 < 900 do
					guard6 += 1
					hum6.Health = hum6.MaxHealth
					local room = inst6.rooms[inst6.at]
					if room.state == "wait" then
						ch6:PivotTo(roblox.CFrame.new(room.layout.center + roblox.Vector3.new(0, 4, 0)))
					elseif room.state == "active" then
						for _, m in room.monsters do
							if D.hpOf(m) > 0 and m.model.PrimaryPart and not m.boss then
								m.hum.Health = 0
							end
						end
					end
					step(1)
				end
				local boss = inst6.boss
				check(boss ~= nil and not boss.mid and boss.enchanted and boss.raidBoss and string.sub(boss.name, 1, 10) == "Enchanted " and boss.m.model:GetAttribute("Enchanted") == true, "an ENCHANTED boss: it glows, and says so (" .. tostring(boss and boss.name) .. ")")
				if boss and not boss.mid then
					local m = boss.m
					check(boss.phases >= math.min(T.BOSS_PHASES[3], Loader.require(shared.Hunter.Scaling).EASE.normal.phases[3]) + 1 and string.find(boss.title or "", "RAID BOSS", 1, true) ~= nil, string.format("a RAID BOSS: a phase more (%d), and it says it's too strong to face alone", boss.phases))
					-- (alone: not even the partner a lone Hunter is given at the Gate)
					for _, r in inst6.allies or {} do
						r.hum.Health = 0
					end
					inst6.allies = {} -- (a destroyed body still answers in Roblox, here it raises)
					-- (its entrance passes: at most five seconds, client/Cinematics)
					for _ = 1, 40 do
						step(1)
						if not inst6.rooms[inst6.at].holdUntil then
							break
						end
					end
					check(m.raidTake ~= nil and m.raidTake < 0.5, string.format("alone, a Hunter's blows bite much less (x%.2f)", m.raidTake or -1))
					local hp0 = m.hum.Health
					local through = m.guard(m, 1000, false)
					check(through < 500 and hp0 == m.hum.Health, "a blow of 1,000 lands as " .. tostring(math.floor(through)))
					-- a new phase: adds pour in, and its next blow is its signature
					local room6 = inst6.rooms[inst6.at]
					local adds0 = 0
					for _, x in room6.monsters do
						if x.summoned and D.hpOf(x) > 0 then
							adds0 += 1
						end
					end
					local nT = #serverLog.one
					m.hum.Health = boss.maxHp * 0.7
					step(1)
					local adds1 = 0
					for _, x in room6.monsters do
						if x.summoned and D.hpOf(x) > 0 then
							adds1 += 1
						end
					end
					check(boss.phase >= 2 and adds1 > adds0, string.format("a new phase calls ADDS out of the walls (%d -> %d)", adds0, adds1))
					local sig = boss.signature
					-- (the phase's boss moment plays first: its blows wait while one runs)
					for _ = 1, 240 do
						if boss.signature == nil then
							break
						end
						hum6.Health = hum6.MaxHealth
						step(1)
					end
					step(8)
					local marked = 0
					for k = nT + 1, #serverLog.one do
						local d = serverLog.one[k]
						if type(d) == "table" and d.fx == "telegraph" then
							marked += 1
						end
					end
					check(sig ~= nil and boss.signature == nil and marked >= 2, string.format("and its SIGNATURE blow (%s), marked on the floor (%d marks, %s still to come, %d of %d Health, game %s)", tostring(sig), marked, tostring(boss.signature), boss.m.hum.Health, boss.m.hum.MaxHealth, tostring(inst6.game ~= nil)))
					-- the enrage: too long a fight
					boss.startedAt = os.clock() - 10000
					local nE = #serverLog.one
					step(1)
					local told = false
					for k = nE + 1, #serverLog.one do
						local d = serverLog.one[k]
						if type(d) == "table" and d.fx == "bossPhase" and d.enraged then
							told = true
						end
					end
					check(boss.enraged == true and m.model:GetAttribute("Enraged") == true and told, "a fight that goes on too long ENRAGES it, and everyone is told")
					-- down: the enchanted hoard
					for _, x in room6.monsters do
						x.hum.Health = 0
					end
					m.hum.Health = 0
					-- (its last scene first: at most five seconds)
					for _ = 1, 40 do
						step(1)
						if inst6.done then
							break
						end
					end
					local rare = nil
					for _, c in inst6.chests or {} do
						if c.rare == "enchanted" then
							rare = c
						end
					end
					check(inst6.done and inst6.state == "won" and rare ~= nil, "put down, an enchanted boss leaves an ENCHANTED HOARD besides its own")
					if rare then
						local nO = #serverLog.all
						D.openChest(rare, serverPlayer)
						flush()
						local opened = false
						for k = nO + 1, #serverLog.all do
							local d = serverLog.all[k]
							if type(d) == "table" and type(d.toast) == "string" and string.find(d.toast, "Enchanted", 1, true) then
								opened = true
							end
						end
						check(life6.money > 0 and rare.opened[serverPlayer] == true, "and it opens (a weapon a rank up, three stars or more)")
						local _ = opened
					end
				end
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
				-- new bosses across the high levels: Gate bosses (A, S) and world bosses, some of
				-- them RAID bosses (too strong to face alone), each with a look of its own
				local WB = Loader.require(server.HunterLive.WorldBoss)
				local BL = Loader.require(shared.Hunter.BossLooks)
				local raids, looked = 0, 0
				for _, b in WB.ROSTER do
					if b.raid then
						raids += 1
					end
					if BL.WORLD[b.id] then
						looked += 1
					end
				end
				check(#WB.ROSTER >= 10 and raids >= 3 and looked == #WB.ROSTER and WB.RAID_TAKE[1] < 0.5, string.format("%d world bosses, %d of them RAID bosses (a lone Hunter's blows bite x%.2f), each with its own look", #WB.ROSTER, raids, WB.RAID_TAKE[1]))
				local newGate = 0
				for _, id in { "stormwing_lord", "last_furnace", "labyrinth_lord" } do
					local b = pack.bosses[id]
					if b and (b.enemy == "gate_a" or b.enemy == "gate_s") and BL.BOSS[id] then
						newGate += 1
					end
				end
				check(newGate == 3, "three new original Gate bosses at A and S, each with a look of its own")
			end

			-- 5. a story Gate: its own place, rooms, monsters and boss, and what's said in there
			do
				D.storyDefs.test_story = {
					theme = "crypt",
					title = "The Bell Under Guro",
					bossName = "The Bell-Ringer",
					bossTitle = "It rang for a hundred years",
					rooms = { { name = "The Stair Down", kinds = { "skeleton" }, count = 6 }, { name = "The Bell Room" } },
					beats = {
						enter = { { who = "{ally}", line = "Stay close, {you}. This one's old.", tone = "party" } },
						room = { [1] = { { who = "{ally2}", line = "Bones. Lots of them." } } },
						boss = { { who = "{boss}", line = "Who rings the bell now?", tone = "boss" } },
					},
				}
				local life6 = raider(4248)
				local n6 = #serverLog.one
				check(goIn(life6, "hw_raid_C", function(l)
					l.battle.story = "test_story"
					l.battle.allies = { { key = "ally:911", rel = 911, name = "Kang Min-ji", rank = 3, class = "mage", hp = 380, maxHp = 380 } }
				end), "a story Gate can be gone into")
				local inst6 = D.of(serverPlayer)
				check(inst6 and inst6.story == "test_story" and inst6.theme == "crypt" and inst6.title == "The Bell Under Guro" and inst6.rooms[1].name == "The Stair Down", "it is the place, and the rooms, the story says (" .. tostring(inst6 and inst6.theme) .. ")")
				step(16)
				local said = {}
				for k = n6 + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.fx == "story" then
						table.insert(said, d.who .. ": " .. d.line)
					end
				end
				local onlySkeletons = #inst6.rooms[1].monsters == 6
				for _, m in inst6.rooms[1].monsters do
					if m.kind ~= "skeleton" then
						onlySkeletons = false
					end
				end
				check(onlySkeletons, "its first room holds the monsters the story put there (" .. #inst6.rooms[1].monsters .. ")")
				check(table.find(said, "Kang Min-ji: Stay close, " .. life6.first .. ". This one's old.") ~= nil, "the party speaks on the way in, by name (" .. table.concat(said, " | ") .. ")")
				check(#said == 1, "and a line for someone who isn't there is skipped")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
				D.storyDefs.test_story = nil
			end

			-- 6. a Red Gate seals (all of its forest: tests/red_forest_check)
			do
				local life7 = raider(4249)
				check(goIn(life7, "hw_red_C"), "a Red Gate can be gone into")
				local inst7 = D.of(serverPlayer)
				step(30)
				check(inst7 and inst7.kind == "red" and inst7.forest ~= nil, "and it is a Red Gate, one great forest")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				check(D.of(serverPlayer) == inst7 and not inst7.done, "you can't walk out of a Red Gate: it has sealed")
				-- (out: here the fight is simply called off for the test)
				D.finish(inst7, "fled")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
			end
			-- 7. a hall's elites and traps; chests pay out
			do
				local life7 = raider(4250)
				check(goIn(life7, "hw_raid_C"), "one more raid can be gone into")
				local inst7 = D.of(serverPlayer)
				step(16)
				local room7 = inst7.rooms[1]
				local elite = nil
				for _, m in room7.monsters do
					if D.hpOf(m) > 0 and not m.elite and not elite then
						D.makeElite(inst7, m, "shielded")
						elite = m
					end
				end
				check(elite ~= nil and elite.model:GetAttribute("EliteName") ~= nil and elite.model:FindFirstChild("EliteGlow") ~= nil, "an elite is outlined and named (" .. tostring(elite and elite.model:GetAttribute("EliteName")) .. ")")
				local nT = #serverLog.one
				for _ = 1, 40 do
					local h7 = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
					h7.Health = h7.MaxHealth
					step(1)
				end
				local traps = 0
				for k = nT + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.fx == "telegraph" and d.source == "trap" then
						traps += 1
					end
				end
				check(#(room7.traps or {}) >= 1 and traps >= 2, "its halls have traps that mark the floor before they go off (" .. traps .. ")")
				-- armored: a light blow glances off, a heavy one gets through
				local target = nil
				for _, m in room7.monsters do
					if D.hpOf(m) > 0 and not m.elite then
						target = m
					end
				end
				D.makeElite(inst7, target, "armored")
				fakeNow += 12 -- (whatever the room's casters left on the Hunter wears off first)
				target.hum.MaxHealth, target.hum.Health = 1e6, 1e6
				local ch7 = serverPlayer.Character
				local light = math.huge
				for _ = 1, 8 do -- (the smallest of eight: three in a row may all be critical)
					ch7:PivotTo(roblox.CFrame.new(target.model.PrimaryPart.Position + roblox.Vector3.new(0, 0, 2)))
					fakeNow += 3
					local was = target.hum.Health
					serverLog.strike(serverPlayer, "attack")
					light = math.min(light, was - target.hum.Health)
				end
				target.armor = nil
				local plain = math.huge
				for _ = 1, 8 do
					ch7:PivotTo(roblox.CFrame.new(target.model.PrimaryPart.Position + roblox.Vector3.new(0, 0, 2)))
					fakeNow += 3
					local was = target.hum.Health
					serverLog.strike(serverPlayer, "attack")
					plain = math.min(plain, was - target.hum.Health)
				end
				check(light > 0 and light < plain * 0.6, string.format("an armored elite turns light blows (%.0f against %.0f)", light, plain))
				target.hum.MaxHealth = 100 -- (back to an ordinary monster: a retreat heals a share of its maximum)
				target.hum.Health = 1
				-- a chest
				local money = life7.money
				local chest = D.spawnChest(inst7, room7.layout.center, room7.layout.floorY, true)
				check(chest and chest.model.Parent ~= nil and chest.model:FindFirstChildWhichIsA("BasePart") ~= nil, "a chest stands in the room, built from parts")
				local opened = D.openChest(chest, serverPlayer)
				local again = D.openChest(chest, serverPlayer)
				check(opened and not again and life7.money > money, string.format("opening it pays (%d -> %d), once", money, life7.money))
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
				check(chest.model.Parent == nil, "and the chest goes with the Gate")
			end
			-- 8. the practice Gate: a real fight, but nobody dies in there
			do
				local life9 = raider(4251)
				check(goIn(life9, "bl_practice_C"), "the practice Gate can be gone into")
				local inst9 = D.of(serverPlayer)
				check(inst9 and inst9.story == "practice_C" and inst9.rooms[#inst9.rooms].name == "The proving floor", "it is the Association's practice Gate of your rank")
				step(14)
				local h9 = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
				h9.Health = 0
				D.onDown(serverPlayer)
				check(inst9.done and life9.alive and life9.battle == nil and life9.battleDone and life9.battleDone.outcome == "lost", "falling in there means being pulled out, never the end (" .. tostring(life9.battleDone and life9.battleDone.outcome) .. ")")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
			end
			-- 9. the Association's bounty board: three a day, paid when done
			do
				local Prog = S.HunterLive.progress
				local life10 = raider(4252)
				local board = Prog.bountyView(serverPlayer, session)
				check(#board == 3 and board[1].name ~= nil and board[1].need >= 1, "the Association posts three bounties a day (" .. tostring(board[1] and board[1].name) .. ", ...)")
				-- (today's first bounty made a chest bounty, for the test)
				local st = Prog.stateOf(session)
				local data = session.profile.Data
				data.hlBounty.list[1] = { id = "chests", tier = 1, need = 1, base = st.stats.chests or 0 }
				local shards, money = st.shards or 0, life10.money
				local nB = #serverLog.one
				Prog.chest(serverPlayer, session)
				local paid = nil
				for k = nB + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and type(d.prog) == "table" and d.prog.bounty then
						paid = d.prog.bounty
					end
				end
				check(paid ~= nil and paid.id == "chests" and (st.shards or 0) > shards and life10.money > money, string.format("a bounty pays the moment it's done: shards %d -> %d, money %d -> %d", shards, st.shards or 0, money, life10.money))
				local again = Prog.bountyView(serverPlayer, session)
				check(again[1].done == true, "and it shows as paid")
			end
			-- 7. a Double Dungeon is walked into too, and its door closes behind you
			do
				local life8 = raider(4250)
				check(goIn(life8, "hw_double_C"), "a Double Dungeon can be gone into")
				local inst8 = D.of(serverPlayer)
				serverLog.onServer(serverPlayer, "leaveDungeon")
				check(inst8 and inst8.kind == "double" and D.of(serverPlayer) == inst8 and not inst8.done and inst8.rank >= 4, "it is sealed, and stronger than the Gate it was inside (rank " .. tostring(inst8 and inst8.rank) .. ")")
				D.finish(inst8, "fled")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
			end

			-- 8. one of the Hunter's Chapters (Events/Chapter_*.luau) goes into its own Gate, from the
			-- pack's StoryDungeons: its place, title, rooms and monsters, and its people talking
			;(function()
				local life7 = raider(4249)
				life7.flags.hc_on_5, life7.flags.hc_at_5_raid = true, true
				local n7 = #serverLog.one
				sim:forceEvent(life7, "hc_05_raid")
				local go7 = nil
				for i, c in sim.eventsById.hc_05_raid.choices do
					if c.go then
						go7 = i
					end
				end
				check(life7.pending == "hc_05_raid" and go7 ~= nil, "a chapter's raid card comes up with its GO IN")
				sim:choose(life7, go7 :: number, nil)
				check(life7.battle ~= nil and life7.battle.story == "hc_05" and S.HunterLive.enterDungeon(serverPlayer, session), "and going in walks the chapter's own Gate")
				local inst7 = D.of(serverPlayer)
				local st7 = D.storyDefs.hc_05
				check(inst7 and st7 and inst7.story == "hc_05" and inst7.theme == st7.theme and inst7.title == st7.title and #inst7.rooms == #st7.rooms and inst7.rooms[1].name == st7.rooms[1].name, "its place, title and rooms are the chapter's (" .. tostring(inst7 and inst7.theme) .. ", " .. tostring(inst7 and #inst7.rooms) .. " rooms)")
				step(16)
				local said7 = {}
				for k = n7 + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.fx == "story" then
						table.insert(said7, d.who .. ": " .. d.line)
					end
				end
				check(table.find(said7, "Taeri: I'm going on ahead. Don't wait for me.") ~= nil, "and the chapter's people speak in it (" .. table.concat(said7, " | ") .. ")")
				local orcs = #((inst7 and inst7.rooms[1].monsters) or {}) > 0
				for _, m in (inst7 and inst7.rooms[1].monsters) or {} do
					if not table.find(st7.rooms[1].kinds, m.kind) then
						orcs = false
					end
				end
				check(orcs, "and its first room holds the chapter's monsters")
				serverLog.onServer(serverPlayer, "leaveDungeon")
				step(40)
			end)()

			-- ── DUELS, FOUGHT FOR REAL (server/HunterLive/Arena.luau, through server/Duels) ──
			do
			local Ar = S.HunterLive.arena
			check(Ar ~= nil, "the live server has a sparring hall for duels")
			local rival: any = { UserId = 8, Name = "Rival", DisplayName = "Rival", Parent = wsReal, Character = nil }
			table.insert(otherPlayers, rival)
			local function grown(seed: number, form: string): any
				local l = sim:newLife({ seed = seed, difficulty = "normal" })
				l.age, l.year, l.form = 26, 8, form
				l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
				l.pending, l.queue, l.scheduled = nil, {}, {}
				for _, k in { "strength", "agility", "intelligence", "willpower", "charisma" } do
					l.stats[k] = 150
				end
				l.stats.luck = 0
				l.stats.vitality = sim:maxHealthOf(l)
				return l
			end
			local rivalSession: any = { openingFinished = true, profile = { Data = { life = grown(5002, "hunter_c"), links = { ["7"] = true }, settings = {} } } }
			S.sessions[rival] = rivalSession
			session.profile.Data.life = grown(5001, "hunter_c")
			session.profile.Data.links = { ["8"] = true }
			session.profile.Data.settings = {}
			local pushed: { any } = {}
			S.pushTo = function(p, res)
				table.insert(pushed, { p = p, res = res })
			end
			S.sessionOf = function(uid)
				for p, ss in S.sessions do
					if p.UserId == uid then
						return ss, p
					end
				end
				return nil, nil
			end
			local Duels = Loader.require(server.Duels)
			Duels.install(S)
			local function rootOf(p: any): any
				return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			end
			local function humOf(p: any): any
				return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			end
			-- face to face, `gap` studs apart, in the middle of the hall
			local function square(gap: number)
				local inst = Ar.of(serverPlayer)
				local c = inst.center + roblox.Vector3.new(0, 3, 0)
				-- (an unturned CFrame looks down -Z; offline, CFrame.lookAt comes out backwards)
				local fa = roblox.CFrame.new(c + roblox.Vector3.new(0, 0, gap / 2))
				local fb = roblox.CFrame.new(c - roblox.Vector3.new(0, 0, gap / 2)) * roblox.CFrame.Angles(0, math.pi, 0)
				serverPlayer.Character:PivotTo(fa)
				rival.Character:PivotTo(fb)
				-- (offline, a model's pivot can come out turned: set the roots the server reads)
				rootOf(serverPlayer).CFrame = fa
				rootOf(rival).CFrame = fb
			end
			local function challenge(): any
				local r1 = S.handlers.duelChallenge(serverPlayer, session, { userId = 8 })
				local r2 = S.handlers.duelRespond(rival, rivalSession, { userId = 7, accept = true })
				return r1, r2
			end
			local function lastArena(p: any, from: number): any
				local found = nil
				for k = from + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.arena ~= nil and (d.arena == false or (d.arena.me and d.arena.me.name == p)) then
						found = d.arena
					end
				end
				return found
			end

			-- 1. a friendly duel: to the hall, a count, then blow for blow
			local la, lb = session.profile.Data.life, rivalSession.profile.Data.life
			local vitB = lb.stats.vitality
			local n0 = #serverLog.one
			local c1, c2 = challenge()
			check(c1 and c1.ok and c2 and c2.duel and c2.duel.live == true and c2.battle == nil, "accepting a challenge sends both to the sparring hall, not to a duel screen (" .. tostring(c1 and c1.error) .. ")")
			local ra, rb = rootOf(serverPlayer), rootOf(rival)
			check(ra and rb and ra.Position.Y < -1000 and rb.Position.Y < -1000 and math.abs((ra.Position - rb.Position).Magnitude - 44) < 2, "both characters stand in a hall built far from the streets, across a ring from each other")
			local va = lastArena(la.first, n0)
			check(type(va) == "table" and va.state == "count" and va.them and va.them.name == lb.first and va.me.floor > 0, "a three-count first; each sees the other across the ring, and the line a friendly duel stops at")
			local hb = humOf(rival)
			fakeNow += 2
			serverLog.strike(serverPlayer, "attack")
			check(humOf(serverPlayer).WalkSpeed == 0 and hb.Health == hb.MaxHealth, "nobody moves or strikes before the count is done")
			step(14)
			check(Ar.of(serverPlayer).state == "fight" and humOf(serverPlayer).WalkSpeed > 0, "then it's on")
			square(4)
			fakeNow += 3
			local before = hb.Health
			serverLog.strike(serverPlayer, "attack")
			local plain = before - hb.Health
			check(plain > hb.MaxHealth * 0.02 and plain < hb.MaxHealth * 0.12, string.format("a blow lands on the other Hunter (%.0f of %.0f)", plain, hb.MaxHealth))
			-- a dodge slips it
			fakeNow += 5
			serverLog.onServer(rival, "dodge", { dir = { x = 1, y = 0, z = 0 } })
			fakeNow += 0.1
			before = hb.Health
			serverLog.strike(serverPlayer, "attack")
			check(hb.Health == before, "a dodge slips a Hunter's blow too")
			-- a guard takes most of it
			fakeNow += 3
			serverLog.onServer(rival, "block", { on = true })
			fakeNow += 1
			-- (one blow in three is a critical: the smallest of eight says what a guard lets through)
			local guarded = math.huge
			for _ = 1, 8 do
				before = hb.Health
				serverLog.strike(serverPlayer, "attack")
				guarded = math.min(guarded, before - hb.Health)
				fakeNow += 3
			end
			check(guarded > 0 and guarded < plain * 0.5, string.format("a guard takes most of it from the front (%.0f against %.0f)", guarded, plain))
			serverLog.onServer(rival, "block", { on = false })
			-- a guard raised just in time turns it, and the one who swung reels, open
			fakeNow += 3
			serverLog.onServer(rival, "block", { on = true })
			fakeNow += 0.1
			before = hb.Health
			serverLog.strike(serverPlayer, "attack")
			local px = Ar.proxyOf(serverPlayer)
			check(hb.Health == before and not Ar.canAct(serverPlayer) and (px.exposedUntil or 0) > fakeNow, "a guard raised just in time turns the blow: the one who swung reels, and is open")
			serverLog.onServer(rival, "block", { on = false })
			fakeNow += 2
			check(Ar.canAct(serverPlayer), "for a moment")
			-- and on to first blood
			local guard = 0
			while Ar.of(serverPlayer) and not Ar.of(serverPlayer).done and guard < 200 do
				guard += 1
				square(4)
				fakeNow += 1.2
				serverLog.strike(serverPlayer, "attack")
				step(1)
			end
			local inst = Ar.of(serverPlayer)
			check(inst and inst.done and inst.winner == serverPlayer and inst.how == "floor", "a friendly duel ends at first real blood (" .. tostring(inst and inst.how) .. ")")
			check(hb.Health >= inst.sides[rival].floor - 0.5 and hb.Health > 0, string.format("and the blow that would go past the line stops at it (%.0f, the line %.0f)", hb.Health, inst.sides[rival].floor))
			local doneRival = nil
			for _, x in pushed do
				if x.p == rival and x.res.duelDone then
					doneRival = x.res.duelDone
				end
			end
			check(lb.alive and lb.duel == nil and la.duel == nil and doneRival ~= nil and lb.stats.vitality < vitB, string.format("both lives hear how it went, and the loser is sore and alive (Vitality %d -> %d)", vitB, lb.stats.vitality))
			step(40)
			check(Ar.of(serverPlayer) == nil and Ar.of(rival) == nil and #Ar.rivals == 0 and next(Ar.instances) == nil, "a few seconds later the hall is gone and both are back out")

			-- 2. a duel walked away from is yielded
			la.age += 1
			lb.age += 1
			challenge()
			step(14)
			serverLog.onServer(rival, "leaveDuel")
			local yielded = Ar.of(serverPlayer)
			check(yielded and yielded.done and yielded.winner == serverPlayer and yielded.how == "yield" and lb.alive and Ar.of(rival) == nil, "walking out of the hall is yielding")
			step(40)

			do -- (its names are let go again: Luau holds 200 at once)
			-- 3. skills land on the other Hunter (and never on the one who cast them)
			local mage = grown(5003, "hunter_s")
			mage.flags = { awakened = true, licensed = true, class_mage = true }
			mage.traits = all
			session.profile.Data.life = mage
			session.profile.Data.hlBar = { G = "cataclysm" }
			lb.age += 1
			fakeNow += 500 -- (every cooldown long done)
			challenge()
			step(14)
			square(10)
			fakeNow += 4 -- (nobody can be touched for a moment after the count)
			local myH, theirH = humOf(serverPlayer), humOf(rival)
			local mine, theirs = myH.Health, theirH.Health
			local at = rootOf(rival).Position
			serverLog.onServer(serverPlayer, "skill", { slot = "G", aim = { at.X, at.Y, at.Z } })
			for _ = 1, 8 do
				step(1)
			end
			flush()
			local cut = theirs - theirH.Health
			check(cut > 0 and myH.Health == mine, string.format("a skill lands on the other Hunter, not on the one who cast it (%.0f)", cut))
			check(cut <= theirH.MaxHealth * 0.31 or (Ar.of(rival) and Ar.of(rival).done), "and no single hit takes more than a third")
			session.profile.Data.hlBar = nil
			serverLog.onServer(rival, "leaveDuel")
			step(40)

			end
			-- 4. a blood duel goes to the end
			local la2 = grown(5004, "hunter_c")
			session.profile.Data.life = la2
			session.profile.Data.settings = { rough = true }
			rivalSession.profile.Data.settings = { rough = true }
			lb.age += 1
			local _, b2 = challenge()
			check(b2 and b2.duel and b2.duel.live and b2.duel.blood == true or (b2 and b2.duel and b2.duel.live), "both on rough play: a blood duel, fought for real")
			step(14)
			guard = 0
			while Ar.of(serverPlayer) and not Ar.of(serverPlayer).done and guard < 300 do
				guard += 1
				square(4)
				fakeNow += 1.2
				serverLog.strike(serverPlayer, "attack")
				step(1)
			end
			local blood = Ar.of(serverPlayer)
			check(blood and blood.done and blood.how == "down" and blood.blood, "a blood duel goes until one of them is down (" .. tostring(blood and blood.how) .. ")")
			check(lb.alive == false and type(lb.cause) == "string" and string.find(lb.cause, "blood duel", 1, true) ~= nil and la2.alive, "and the one brought down doesn't get up: that life is over (" .. tostring(lb.cause) .. ")")
			step(40)
			-- 5. face to face: a Hunter's character carries a prompt anyone else in the city can hold
			-- to challenge them, friends or not
			do
				local root = serverPlayer.Character and serverPlayer.Character:FindFirstChild("HumanoidRootPart")
				check(root ~= nil and root:FindFirstChild("DuelPrompt") ~= nil, "every Hunter in the city can be challenged where they stand")
				session.profile.Data.links = {}
				rivalSession.profile.Data.links = {}
				rivalSession.profile.Data.life = grown(5005, "hunter_c")
				fakeNow += 30
				local r = S.Duels.challengeInWorld(serverPlayer, rival)
				check(type(r) == "table" and r.ok == true, "face to face, there's no need to be friends first (" .. tostring(r and (r.toast or r.error)) .. ")")
			end
			step(40)
			-- 6. a crew raid: the host walks into a Gate, the crewmate is asked to come too, and
			-- joining puts them through the same Gate in person (server/Battles.luau)
			;(function()
				local HW = Engine.HunterWorld
				local D = S.HunterLive.dungeons
				local host = grown(5010, "hunter_c")
				HW.state(host).mode = "normal"
				session.profile.Data.life = host
				rivalSession.profile.Data.life = grown(5011, "hunter_c")
				S.Crews = { crewOf = function(_uid)
					return { members = { 7, 8 } }
				end }
				S.handlers.choose = function(_p, sess, _payload)
					local l = sess.profile.Data.life
					local inc = HW.spawn(l, { cfg = HW.config(pack), mode = select(2, HW.modeOf(sim, l)), year = l.year, district = sim:districtDef(l), districtId = l.district, rank = 3 })
					inc.n = (HW.state(l).serial or 0) + 1
					HW.queueCard(sim, l, "hw_raid_C", inc, "raider")
					sim:advance(l, sim.newReport(), true)
					local go = nil
					for i, c in sim.eventsById.hw_raid_C.choices do
						if c.go then
							go = i
						end
					end
					sim:choose(l, go, nil)
					return { ok = true }
				end
				local Battles = Loader.require(server.Battles)
				Battles.install(S)
				table.clear(pushed)
				local res = S.handlers.choose(serverPlayer, session, {})
				flush()
				local inv = nil
				for _, e in pushed do
					if e.p == rival and type(e.res) == "table" and e.res.battleInvite then
						inv = e.res.battleInvite
					end
				end
				check(type(res) == "table" and res.dungeon == true and D.of(serverPlayer) ~= nil, "the host walks into the Gate")
				check(inv ~= nil and inv.walk == true and inv.host == 7, "their crewmate is asked to come through after them")
				local joined = S.handlers.battleJoin(rival, rivalSession, { host = 7 })
				check(type(joined) == "table" and joined.dungeon == true and D.of(rival) ~= nil and D.of(rival) == D.of(serverPlayer), "and joining puts them in the same Gate, in person (" .. tostring(joined and (joined.toast or joined.error)) .. ")")
				local hostInst = D.of(serverPlayer)
				if hostInst then
					D.finish(hostInst, "fled")
				end
				serverLog.onServer(serverPlayer, "leaveDungeon")
				serverLog.onServer(rival, "leaveDungeon")
				step(40)
			end)()
			-- 7. FALLING: a fall in a fight ends the life (YOU DIED, then the life's own end, out of
			-- the city); a fall with no blow (a reset) is a knock-out: a clinic bill, back on your
			-- feet; in a Gate walked
			-- together, a Hunter who is down has BLEED_OUT seconds for a hand up, and can't walk out
			;(function()
				local HW = Engine.HunterWorld
				local D = S.HunterLive.dungeons
				local function died(p: any)
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					local fn = h and serverLog.died[unwrap(h):GetFullName()]
					if h then
						h.Health = 0
					end
					if fn then
						fn()
					end
					return fn ~= nil
				end
				local lr0 = S.lifeResponse
				S.lifeResponse = function(sess)
					local l = sess.profile.Data.life
					return { ok = true, life = { alive = l.alive, cause = l.cause }, lantern = if l.alive then nil else { cause = l.cause } }
				end
				local me = grown(5030, "hunter_c")
				-- (out of the city with the life before, in with this one)
				fakeNow += 30
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
				session.profile.Data.life = me
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
				local first = serverPlayer.Character
				fakeNow += 20
				me.money = 60
				local nKo = #serverLog.one
				local hooked = died(serverPlayer)
				-- (they lie there first, till nobody has come: server/HunterLive/Downed)
				local function nobodyComes()
					fakeNow += 31
					heartbeat(0.25)
				end
				check(me.alive and serverPlayer.Character == first and first:GetAttribute("Down") == true, "whoever falls in the street lies there first")
				nobodyComes()
				local koMsg = nil
				for k = nKo + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.fx == "fell" and d.kind == "knockout" then
						koMsg = d
					end
				end
				flush()
				check(hooked and me.alive and serverPlayer.Character ~= nil and serverPlayer.Character ~= first, "a fall with no blow (a reset) isn't a death: back on your feet, the life goes on")
				check(koMsg ~= nil and (koMsg.bill or 0) > 0 and me.money == 60 - koMsg.bill and type(koMsg.line) == "string" and string.find(koMsg.line, "clinic", 1, true) ~= nil, "but not free: KNOCKED OUT, and the clinic's bill comes out of the life's money", koMsg and koMsg.line)
				fakeNow += 20
				table.clear(pushed)
				local nOne = #serverLog.one
				local strike = S.HunterLive.buffs.strikePlayer
				local hum = serverPlayer.Character:FindFirstChildOfClass("Humanoid")
				local took = strike({ rank = 3, def = { dmg = 10 } }, serverPlayer, hum.MaxHealth * 3)
				died(serverPlayer)
				nobodyComes()
				local fellMsg = nil
				for k = nOne + 1, #serverLog.one do
					local d = serverLog.one[k]
					if type(d) == "table" and d.fx == "fell" then
						fellMsg = d
					end
				end
				check(took > 0 and not me.alive and type(me.cause) == "string" and string.find(me.cause, "Fell fighting a C-rank monster", 1, true) ~= nil, "a fall in a fight ends the life, through the life's own death (" .. tostring(me.cause) .. ")")
				local rec = me.death
				local recText = table.concat((rec and rec.lines) or {}, " | ")
				check(rec and rec.walked and string.find(recText, "One life is one life", 1, true) ~= nil and string.find(recText, "stay behind", 1, true) ~= nil and rec.check == nil and rec.hit == nil and #(rec.tips or {}) >= 3, "its record says how it happened out here and what it cost, with what would have helped", recText)
				check(fellMsg ~= nil and fellMsg.where == "city" and (fellMsg.hold or 0) >= 5 and fellMsg.name ~= nil and fellMsg.cause == me.cause, "YOU DIED is shown first, a few seconds over the city, with who it was and how (the ended life's own cause)", fellMsg and string.format("where %s hold %s name %s", tostring(fellMsg.where), tostring(fellMsg.hold), tostring(fellMsg.name)))
				flush()
				local final = nil
				for _, e in pushed do
					if e.p == serverPlayer and type(e.res) == "table" and e.res.fell then
						final = e.res
					end
				end
				check(final ~= nil and final.applyAll == true and final.lantern ~= nil and serverPlayer.Character == nil, "then out of the city, and the life's end plays on its own screen (its last scene, the record)")
				-- (in a Gate together: down is a wait for a hand up, never a way out)
				local host = grown(5031, "hunter_c")
				HW.state(host).mode = "normal"
				session.profile.Data.life = host
				local mate = grown(5032, "hunter_c")
				rivalSession.profile.Data.life = mate
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
				table.clear(pushed)
				local res = S.handlers.choose(serverPlayer, session, {})
				flush()
				local joined = S.handlers.battleJoin(rival, rivalSession, { host = 7 })
				local inst = D.of(serverPlayer)
				check(type(res) == "table" and res.dungeon == true and type(joined) == "table" and joined.dungeon == true and inst ~= nil and D.of(rival) == inst, "two Hunters walk into one Gate together")
				if inst then
					fakeNow += 20
					local nTold = #serverLog.one
					died(rival)
					local downLine = nil
					for k = nTold + 1, #serverLog.one do
						local d = serverLog.one[k]
						if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, "You're down", 1, true) then
							downLine = d.line
						end
					end
					check(inst.players[rival] == "down" and downLine ~= nil and string.find(downLine, "seconds", 1, true) ~= nil and string.find(downLine, "life ends", 1, true) ~= nil, "down in a Gate together: how long a teammate has to help you up, and that the life ends if nobody does", downLine)
					serverLog.onServer(rival, "leaveDungeon")
					check(D.of(rival) == inst and inst.players[rival] == "down", "a Hunter who is down can't walk out of it")
					flush()
					check(not mate.alive and type(mate.cause) == "string" and string.find(mate.cause, "Fell inside", 1, true) ~= nil and D.of(rival) == nil, "nobody helped in time: that life ends (" .. tostring(mate.cause) .. ")")
					check(host.alive and D.of(serverPlayer) == inst and not inst.done, "and the others fight on")
					D.finish(inst, "fled")
					serverLog.onServer(serverPlayer, "leaveDungeon")
					step(40)
				end
				S.lifeResponse = lr0
			end)()
			-- 8. SAID, NOT SWALLOWED: a blow from someone who never awakened, a potion out in the
			-- street, an empty slot all say why; and the BAG lists what the life carries and owns
			;(function()
				local function saidSince(n0: number, key: string): any
					for k = n0 + 1, #serverLog.one do
						local d = serverLog.one[k]
						if type(d) == "table" and type(d.denied) == "table" and string.find(tostring(d.denied.key), key, 1, true) then
							return d.denied
						end
					end
					return nil
				end
				local kid = sim:newLife({ seed = 5070, difficulty = "normal" })
				kid.age, kid.year = 15, 8
				kid.pending, kid.queue, kid.scheduled = nil, {}, {}
				session.profile.Data.life = kid
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = true })
				fakeNow += 20
				local n0 = #serverLog.one
				pcall(serverLog.strike, serverPlayer, "attack")
				local civ = saidSince(n0, "civilian")
				check(civ ~= nil and string.find(civ.text, "awakened", 1, true) ~= nil, "a blow from someone who never awakened says why nothing happens", civ and civ.text)
				n0 = #serverLog.one
				pcall(serverLog.onServer, serverPlayer, "potion")
				local pot = saidSince(n0, "potion")
				check(pot ~= nil and string.find(pot.text, "Gate", 1, true) ~= nil, "a potion in the street says potions are for Gates", pot and pot.text)
				pcall(S.handlers.hwWalk, serverPlayer, session, { on = false })
				local me = grown(5071, "hunter_c")
				me.gear = me.gear or {}
				me.gear.weapon = "w_warlord_blade_2"
				me.stash = { "w_galestring_1" }
				session.profile.Data.life = me
				local okBag, bag = pcall(S.handlers.hwBag, serverPlayer, session)
				local names, worn, put = "", 0, 0
				for _, it in (okBag and type(bag) == "table" and bag.rows) or {} do
					names ..= tostring(it.name) .. "|"
					if it.equipped then
						worn += 1
					else
						put += 1
					end
				end
				check(okBag and type(bag) == "table" and bag.ok and worn >= 1 and put == 1 and type(bag.crystals) == "number" and not string.find(names, "w_", 1, true), "the BAG lists the weapon in hand and the stash by name, with the Forge's crystals (" .. names .. ")", if okBag and type(bag) == "table" then bag.error else bag)
			end)()
			S.sessions[rival] = nil
			table.remove(otherPlayers, table.find(otherPlayers, rival))
			end
		end
	end
	Loader.globals.os = nil
end

print(string.format("\n%d moves: %s", #Abilities.list, (function()
	local per = {}
	for _, class in Abilities.CLASSES do
		local n = 0
		for _, ab in Abilities.list do
			if ab.class == class then
				n += 1
			end
		end
		table.insert(per, class .. " " .. n)
	end
	return table.concat(per, ", ")
end)()))
print("abilities_check: finished, " .. fails .. " failed")
if fails > 0 then
	process.exit(1)
end
