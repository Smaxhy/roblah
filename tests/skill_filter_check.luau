--[[
	ONLY WHAT FITS YOU (BitLeveling): Hunter/SkillFilter, the one rule behind every list of
	skills, and the bigger subclass trees.
		lune run tests/skill_filter_check

	  1. the rule's own data: which classes cast which school (Mages, Healers, the Assassin's
	     venom; a Fighter, a Tanker and a Ranger none), and the life's school spells agree
	  2. for every class x subclass (and none yet) x weapon family (and bare hands): the list
	     holds no move of another class, another subclass, another weapon or a school the class
	     doesn't cast; every slot still has a move; Abilities.usable never lets through a move
	     the list leaves out
	  3. weapon arts follow the weapon in hand, inside a class too (a sword's, then a spear's)
	  4. the subclass trees: 37 stars each, three branches (attack, defence, movement) of five
	     ending in a keystone, three upgrade tiers of two stars a branch and a crown; every star
	     reachable from the constellation's first; only your own subclass's stars are yours to
	     chart; before a subclass is chosen the three keystones show and no branch
	  5. the path to the next keystone, the three previews, the stars' four types
	  6. the upgrade trials ask for one whole branch (any) and each crown held
	  7. the live server: the bar lists only what fits; it won't slot a move of another class,
	     another subclass, another weapon or a school the class doesn't cast; it won't chart
	     another subclass's star
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local LiveRig = require("./live_rig")

process.env.LIFESIM_PACK = "BitLeveling"
local env = LiveRig.boot({ players = 1 })
local check, Loader, shared, S = env.check, env.Loader, env.shared, env.S

local Filter = Loader.require(shared.Hunter.SkillFilter)
local Abilities = Loader.require(shared.Hunter.Abilities)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Sub = Loader.require(shared.Hunter.Subclasses)
local P = Loader.require(shared.Hunter.Progression)
local Ladder = Loader.require(shared.Hunter.Ladder)
local Skills = Loader.require(shared.Games.BitLeveling.Skills)
local CLASSES = Filter.CLASSES
local MARTIAL = { fighter = true, tanker = true, ranger = true }
local PHYSICAL = { sword = true, spear = true, fist = true, axe = true, hammer = true, archery = true, shield = true, assassination = true }

local function some(list: { string }): string
	local out = {}
	for i = 1, math.min(5, #list) do
		table.insert(out, list[i])
	end
	return table.concat(out, "; ") .. (if #list > 5 then string.format(" (+%d more)", #list - 5) else "")
end
-- (every trait held, but no subclass named: the lists below say which subclass, if any)
local function always(id: string): boolean
	-- (a move somebody close to you taught you is the one move of another class you may hold: Bonds)
	if string.sub(id, 1, 8) == "@taught_" then
		return false
	end
	-- (a Hunter who holds everything but another path's crown: Monarch paths are switched, not shared)
	if id == "@selectedCrown" or string.sub(id, 1, 7) == "@crown_" then
		return false
	end
	return string.sub(id, 1, 5) ~= "@sub_"
end

-- 1. the rule's own data
print("1. who casts which school")
do
	local bad = {}
	for _, c in CLASSES do
		local want = {}
		for _, s in Filter.SCHOOLS[c] or {} do
			want[s] = true
		end
		local have = {}
		for _, s in Skills.affinities[c].schools or {} do
			have[s] = true
			if not want[s] then
				table.insert(bad, c .. " is told of " .. s .. " but doesn't cast it")
			end
		end
		for s in want do
			if not have[s] then
				table.insert(bad, c .. " casts " .. s .. " but its class card doesn't say so")
			end
		end
		if MARTIAL[c] and next(want) ~= nil then
			table.insert(bad, c .. " casts a spell school")
		end
	end
	check(#bad == 0, "the class cards and the filter agree, and a Fighter, a Tanker and a Ranger cast no school", some(bad))
	local stray = {}
	for _, id in Skills.traits.order do
		local def = Skills.traits[id]
		if type(def) == "table" and def.school and type(def.classes) == "table" then
			for _, c in def.classes do
				if not table.find(Filter.SCHOOLS[c] or {}, def.school) then
					table.insert(stray, id .. " for " .. c)
				end
			end
		end
	end
	check(#stray == 0, "no life can study a school spell its class doesn't cast", some(stray))
	local learn = {}
	for _, act in Skills.activities do
		local id = type(act.result) == "table" and act.result.addTrait
		local def = id and Skills.traits[id]
		if def and def.school then
			local entry = act.when and act.when.trait
			for _, need in (if type(entry) == "table" then entry else {}) do
				for _, tree in { "iron_resolve", "iron_skin", "eagle_eye" } do
					if need == "sk_" .. tree then
						table.insert(learn, act.id .. " opens from " .. need)
					end
				end
			end
		end
	end
	check(#learn == 0, "no school opens from a Fighter's, a Tanker's or a Ranger's own skill", some(learn))
end

-- 2. every class x subclass x weapon family
print("2. every class, subclass and weapon")
local families = {}
for f in Weapons.FAMILIES do
	table.insert(families, f)
end
table.sort(families)
do
	local bad = {}
	local combos, listed = 0, 0
	local function note(msg: string)
		if #bad < 40 then
			table.insert(bad, msg)
		end
	end
	for _, class in CLASSES do
		local subs = { false }
		for _, s in Sub.byClass[class] do
			table.insert(subs, s.id)
		end
		for _, sub in subs do
			local subId = if sub then sub else nil
			for i = 0, #families do
				local family = if i == 0 then nil else families[i]
				local ctx = Filter.context({ class = class, sub = subId, family = family, has = always })
				local list = Filter.list(ctx, Abilities)
				combos += 1
				listed += #list
				local slots = {}
				local tag = class .. "/" .. tostring(subId) .. "/" .. tostring(family)
				for _, ab in list do
					slots[ab.slot] = true
					if ab.class ~= class and ab.class ~= "any" then
						note(tag .. ": " .. ab.id .. " is a " .. ab.class .. "'s")
					end
					if ab.classes and not table.find(ab.classes, class) then
						note(tag .. ": " .. ab.id .. " isn't open to the class")
					end
					if ab.subclass ~= nil and ab.subclass ~= subId then
						note(tag .. ": " .. ab.id .. " is another subclass's")
					end
					if ab.family ~= nil and (ab.family ~= family or Weapons.FAMILIES[ab.family].class ~= class) then
						note(tag .. ": " .. ab.id .. " is another weapon's")
					end
					if ab.school ~= nil and not table.find(Filter.SCHOOLS[class], ab.school) then
						note(tag .. ": " .. ab.id .. " is a school the class doesn't cast")
					end
					if ab.art ~= nil and PHYSICAL[ab.art] and not Filter.artFitsFamily(ab.art, family) then
						note(tag .. ": " .. ab.id .. " is an art for another weapon")
					end
					if class == "mage" and ab.art ~= nil and PHYSICAL[ab.art] then
						note(tag .. ": a Mage sees " .. ab.id)
					end
					if MARTIAL[class] and ab.school ~= nil then
						note(tag .. ": a " .. class .. " sees the " .. ab.school .. " school")
					end
				end
				for _, slot in Abilities.SLOTS do
					if not slots[slot] then
						note(tag .. ": nothing for " .. slot)
					end
				end
			end
		end
	end
	check(#bad == 0, string.format("no move of another class, subclass, weapon or school in any of %d lists (%d moves shown in all)", combos, listed), some(bad))
	do
	local before = Filter.list(Filter.context({ class = "fighter", has = always }), Abilities)
	local after = Filter.list(Filter.context({ class = "fighter", has = function(id: string): boolean
		return id == "@taught_undertow_bell" or always(id)
	end }), Abilities)
	local got = false
	for _, ab in after do
		got = got or ab.id == "undertow_bell"
	end
	check(got and #after == #before + 1, "a move a friend taught you shows, that one and no other")
end

	-- the server's own gate agrees: nothing the list leaves out is usable
	local leaks, usable = {}, 0
	local full = {}
	local function has(id: string): boolean
		return full[id] ~= false
	end
	for _, class in CLASSES do
		local s1 = Sub.byClass[class][1]
		local mine, other = {}, nil
		for _, f in families do
			if Weapons.FAMILIES[f].class == class then
				table.insert(mine, f)
			elseif not other then
				other = f
			end
		end
		local hands: { any } = { false, mine[1], mine[2], mine[#mine], other }
		for _, hand in hands do
			local family = if hand then hand else nil
			-- (every trait held, this subclass charted and no other, every upgrade held)
			table.clear(full)
			for _, s in Sub.list do
				full["@sub_" .. s.id] = s.id == s1.id
			end
			local ctx = Filter.context({ class = class, sub = s1.id, family = family, has = has })
			for _, ab in Abilities.list do
				local ok = Abilities.usable(ab, class, has, 6, family)
				if ok then
					usable += 1
					if not Filter.fits(ab, ctx) then
						table.insert(leaks, class .. "/" .. tostring(family) .. ": " .. ab.id)
					end
				end
			end
		end
	end
	check(#leaks == 0 and usable > 0, string.format("Abilities.usable lets nothing through that doesn't fit (%d usable moves checked)", usable), some(leaks))
end

-- 3. weapon arts follow the weapon in hand
print("3. the weapon in hand")
do
	local function ids(class: string, family: string?): { [string]: boolean }
		local out = {}
		for _, ab in Filter.list(Filter.context({ class = class, family = family, has = always }), Abilities) do
			out[ab.id] = true
		end
		return out
	end
	local function countWhere(set: { [string]: boolean }, fn: (any) -> boolean): number
		local n = 0
		for id in set do
			if fn(Abilities.byId[id]) then
				n += 1
			end
		end
		return n
	end
	local sword, spear, bare = ids("fighter", "sword"), ids("fighter", "spear"), ids("fighter", nil)
	local swordOwn = countWhere(sword, function(ab)
		return ab.family == "sword"
	end)
	local spearOwn = countWhere(spear, function(ab)
		return ab.family == "spear"
	end)
	local cross = countWhere(sword, function(ab)
		return ab.family ~= nil and ab.family ~= "sword"
	end) + countWhere(spear, function(ab)
		return ab.family ~= nil and ab.family ~= "spear"
	end)
	check(swordOwn >= 2 and spearOwn >= 2 and cross == 0, string.format("a Fighter with a sword sees the sword's arts (%d), with a spear the spear's (%d), never both", swordOwn, spearOwn))
	check(countWhere(bare, function(ab)
		return ab.family ~= nil
	end) == 0, "bare-handed, no weapon art is listed")
	local swordArts = countWhere(sword, function(ab)
		return ab.art == "sword"
	end)
	local swordArtsWithSpear = countWhere(spear, function(ab)
		return ab.art == "sword"
	end)
	local spearArtsWithSpear = countWhere(spear, function(ab)
		return ab.art == "spear"
	end)
	check(swordArts > 0 and swordArtsWithSpear == 0 and spearArtsWithSpear > 0, string.format("the Sword Arts show with a sword (%d) and not with a spear, where the Spear Arts do (%d)", swordArts, spearArtsWithSpear))
	-- no weapon of a class that fights with arts is left without an art group: an axe, a hammer,
	-- a mace, a flail, a club and a pick each have one, with a move for every slot
	do
		local left, thin = {}, {}
		local ART_CLASS = { fighter = true, tanker = true, ranger = true, assassin = true }
		for fam, f in Weapons.FAMILIES do
			if ART_CLASS[f.class] then
				local set = ids(f.class, fam)
				local groups, slots = {}, {}
				for id in set do
					local ab = Abilities.byId[id]
					if ab.art and PHYSICAL[ab.art] then
						groups[ab.art] = true
						slots[ab.slot] = true
					end
				end
				if next(groups) == nil then
					table.insert(left, fam)
				else
					for _, slot in { "Q", "E", "R", "T", "G" } do
						if not slots[slot] then
							table.insert(thin, fam .. ":" .. slot)
						end
					end
				end
			end
		end
		table.sort(left)
		table.sort(thin)
		check(#left == 0, "every Fighter, Tanker, Ranger and Assassin weapon has an art group (" .. (if #left == 0 then "none left out" else some(left)) .. ")")
		check(#thin == 0, "and its art groups fill every slot (" .. (if #thin == 0 then "Q E R T G" else some(thin)) .. ")")
		local function artsOf(class: string, fam: string): { [string]: number }
			local out = {}
			for id in ids(class, fam) do
				local a = Abilities.byId[id].art
				if a then
					out[a] = (out[a] or 0) + 1
				end
			end
			return out
		end
		local axe, mace, great = artsOf("fighter", "axe"), artsOf("tanker", "mace"), artsOf("fighter", "greataxe")
		check((axe.axe or 0) >= 8 and axe.sword == nil and axe.hammer == nil, string.format("an axe in hand: the Axe Arts (%d), no Sword Arts, no Hammer Arts", axe.axe or 0))
		check((mace.hammer or 0) >= 8 and mace.axe == nil and mace.shield == nil, string.format("a mace in hand: the Hammer Arts (%d), nothing else's", mace.hammer or 0))
		check((great.axe or 0) > 0 and (great.hammer or 0) > 0, "a great axe is swung as an axe and as a hammer")
		local swordAxe = artsOf("fighter", "sword")
		check(swordAxe.axe == nil and swordAxe.hammer == nil, "and a sword shows neither")
	end
	local mageSword = ids("mage", "sword")
	check(countWhere(mageSword, function(ab)
		return ab.family ~= nil or (ab.art ~= nil and PHYSICAL[ab.art])
	end) == 0, "a Mage holding a sword still sees no sword skill")
	-- the bar: a saved sword art falls back when a spear is in hand
	local art = nil
	for _, ab in Abilities.list do
		if ab.family == "sword" and ab.unlock == nil then
			art = ab
			break
		end
	end
	local set = { ["@wlvGate"] = false }
	local withSword = Abilities.resolveBar("fighter", { [art.slot] = art.id }, set, 6, "sword")
	local withSpear = Abilities.resolveBar("fighter", { [art.slot] = art.id }, set, 6, "spear")
	check(withSword[art.slot] == art.id and withSpear[art.slot] ~= art.id and withSpear[art.slot] ~= nil, "a sword art saved on the bar gives way when a spear is in hand (" .. art.id .. " -> " .. tostring(withSpear[art.slot]) .. ")")
end

-- 4. the subclass trees
print("4. the subclass trees")
do
	local probs = Sub.problems()
	check(#probs == 0, "the subclasses' own sense (three branches of five, one of each role, no star name twice)", some(probs))
	local bad = {}
	local count = 0
	for _, class in CLASSES do
		local tree = P.trees[class]
		-- reachable from the first star
		local seen, queue = { [tree.root] = true }, { tree.root }
		while #queue > 0 do
			local id = table.remove(queue) :: string
			for _, o in P.nodes[id].links do
				if not seen[o] then
					seen[o] = true
					table.insert(queue, o)
				end
			end
		end
		for _, s in Sub.byClass[class] do
			count += 1
			local stars, keystones, crowns = 0, 0, 0
			local perBranch = { {}, {}, {} }
			local roles = {}
			for _, id in tree.nodes do
				local n = P.nodes[id]
				if n.sub == s.id then
					stars += 1
					if not seen[id] then
						table.insert(bad, id .. " can't be reached")
					end
					if n.kind == "keystone" then
						keystones += 1
					end
					if n.crown then
						crowns += 1
						if #n.links < 3 then
							table.insert(bad, id .. ": a crown joins its three branches")
						end
					elseif n.branch then
						table.insert(perBranch[n.branch], n)
						roles[n.branch] = n.role
					end
					if #id > 16 then
						table.insert(bad, id .. ": an id longer than 16")
					end
					if #P.effectLines(n.effect, n.mods) == 0 then
						table.insert(bad, id .. " does nothing")
					end
				end
			end
			if stars ~= Sub.TREE_SIZE or stars < 30 then
				table.insert(bad, string.format("%s has %d stars (wants %d)", s.id, stars, Sub.TREE_SIZE))
			end
			-- its keystone, three branch keystones, three crowns
			if keystones ~= 7 or crowns ~= 3 then
				table.insert(bad, string.format("%s has %d keystones and %d crowns", s.id, keystones, crowns))
			end
			local roleSeen = {}
			for b = 1, 3 do
				local base, tiers, ends = 0, { 0, 0, 0 }, 0
				for _, n in perBranch[b] do
					if n.upTier then
						tiers[n.upTier] += 1
					else
						base += 1
						if n.kind == "keystone" then
							ends += 1
						end
					end
				end
				if base ~= 5 or ends ~= 1 or tiers[1] ~= 2 or tiers[2] ~= 2 or tiers[3] ~= 2 then
					table.insert(bad, string.format("%s branch %d: %d stars, %d keystone, tiers %d/%d/%d", s.id, b, base, ends, tiers[1], tiers[2], tiers[3]))
				end
				roleSeen[roles[b] or "?"] = true
			end
			if not (roleSeen.attack and roleSeen.defence and roleSeen.movement) then
				table.insert(bad, s.id .. ": one attack, one defense and one movement branch")
			end
			if not (tree.boards and tree.boards[s.id]) then
				table.insert(bad, s.id .. ": no board")
			end
		end
	end
	check(#bad == 0 and count == #Sub.list, string.format("all %d subclass trees: %d stars each (they were 18), three branches of five with a keystone, three tiers with a crown, every star reachable", count, Sub.TREE_SIZE), some(bad))

	-- what is drawn for whom
	local strays = {}
	for _, class in CLASSES do
		local none = Filter.stars(P, Filter.context({ class = class }))
		local keys = 0
		for _, n in none do
			if n.tree ~= "general" and n.tree ~= class then
				table.insert(strays, class .. " sees " .. n.id)
			end
			if n.sub ~= nil then
				if n.subclass then
					keys += 1
				else
					table.insert(strays, class .. " sees the branch star " .. n.id .. " before choosing")
				end
			end
		end
		if keys ~= #Sub.byClass[class] then
			table.insert(strays, class .. ": " .. keys .. " subclass keystones before choosing")
		end
		for _, s in Sub.byClass[class] do
			local mine = 0
			for _, n in Filter.stars(P, Filter.context({ class = class, sub = s.id })) do
				if n.tree ~= "general" and n.tree ~= class then
					table.insert(strays, s.id .. " sees " .. n.id)
				elseif n.sub ~= nil and n.sub ~= s.id then
					table.insert(strays, s.id .. " sees " .. n.id .. " of " .. n.sub)
				elseif n.sub == s.id then
					mine += 1
				end
			end
			if mine ~= Sub.TREE_SIZE then
				table.insert(strays, s.id .. " sees " .. mine .. " of its own stars")
			end
		end
	end
	check(#strays == 0, "a Hunter is drawn the Gate's stars, their class's and their own subclass's tree; before choosing, every keystone of the class and no branch", some(strays))
end

-- a record with points to spend, a class's first star and (maybe) a subclass charted
local function record(class: string, sub: any?): any
	local st = P.newState()
	st.xp = P.totalFor(400)
	assert(P.allocate(st, class, P.trees[class].root))
	if sub then
		assert(P.allocate(st, class, sub.node))
	end
	return st
end

-- 5. the path, the previews, the types
print("5. the path to the next keystone, the previews, the types")
do
	local s = Sub.byClass.mage[2]
	local st = record("mage", s)
	local ctx = Filter.context({ class = "mage", sub = s.id })
	local path = Filter.pathTo(P, st, ctx, "mage")
	local okPath = path ~= nil and #path.path > 0 and P.nodes[path.goal].kind == "keystone" and path.path[#path.path] == path.goal
	local walked, cost = okPath, 0
	if okPath then
		for _, id in path.path do
			local n = P.nodes[id]
			cost += n.cost
			if not Filter.starFits(n, ctx) or not P.allocate(st, "mage", id) then
				walked = false
			end
		end
	end
	check(okPath and walked and cost == path.cost, string.format("the path to the next keystone can be charted star by star, and costs what it says (%s: %d stars, %d points)", path and P.nodes[path.goal].name or "?", path and #path.path or 0, path and path.cost or 0))
	local st2 = record("mage", nil)
	local p2 = Filter.pathTo(P, st2, Filter.context({ class = "mage" }), "mage")
	check(p2 ~= nil and not P.nodes[p2.goal].subclass, "before a subclass is chosen the path leads to a keystone of the class's own sky, never to a subclass")
	local bad = {}
	for _, class in CLASSES do
		local pv = Filter.preview(class, Abilities)
		if #pv ~= #Sub.byClass[class] then
			table.insert(bad, class .. ": " .. #pv .. " previews")
		end
		for _, one in pv do
			if #one.moves < 6 or #one.branches ~= 3 or one.later < 8 or type(one.blurb) ~= "string" then
				table.insert(bad, one.id .. ": a thin preview")
			end
			for _, m in one.moves do
				if Abilities.byId[m.id].class ~= class then
					table.insert(bad, one.id .. " previews another class's " .. m.id)
				end
			end
		end
	end
	check(#bad == 0, "the choice previews the class's subclasses: first moves, three branches, what comes later", some(bad))
	local types = { attack = 0, defence = 0, movement = 0, ultimate = 0 }
	local odd = {}
	for _, ab in Abilities.list do
		local t = Filter.typeOf(ab)
		if types[t] == nil then
			table.insert(odd, ab.id)
		else
			types[t] += 1
		end
	end
	local starTypes = { attack = 0, defence = 0, movement = 0, ultimate = 0 }
	for _, n in P.nodeList do
		local t = Filter.starType(n)
		if starTypes[t] == nil then
			table.insert(odd, n.id)
		else
			starTypes[t] += 1
		end
	end
	check(#odd == 0 and types.attack > 0 and types.defence > 0 and types.movement > 0 and types.ultimate > 0 and starTypes.attack > 0 and starTypes.defence > 0 and starTypes.movement > 0 and starTypes.ultimate > 0, string.format("every move and star is attack, defense, movement or ultimate (moves %d/%d/%d/%d, stars %d/%d/%d/%d)", types.attack, types.defence, types.movement, types.ultimate, starTypes.attack, starTypes.defence, starTypes.movement, starTypes.ultimate), some(odd))
end

-- 6. the trials
print("6. the upgrade trials")
do
	local class = "ranger"
	local s = Sub.byClass[class][3]
	local st = record(class, s)
	-- the class's own sky, whole
	local moved = true
	while moved do
		moved = false
		for _, id in P.trees[class].nodes do
			local n = P.nodes[id]
			if n.sub == nil and not P.has(st, id) and P.allocate(st, class, id) then
				moved = true
			end
		end
	end
	local v0 = Ladder.progress(st, class, P, Sub)
	check(not v0.ready and v0.missing == 5, string.format("the class's sky charted, the trial still wants one whole branch (%d left: %s)", v0.missing, tostring(v0.why)))
	local prefix, k = string.match(s.node, "^(%a+)_spec_(%d)$")
	for i = 1, 5 do
		P.allocate(st, class, string.format("%s_s%sc%d", prefix, k, i))
	end
	local v1 = Ladder.progress(st, class, P, Sub)
	check(v1.ready and v1.next == 1, "one branch of the three, any one, is enough for the S+ trial (" .. tostring(v1.why) .. ")")
	local ring = string.format("%s_s%sr12", prefix, k)
	local okBefore = P.canAllocate(st, class, ring)
	st.up = { [class] = 1 }
	local v2 = Ladder.progress(st, class, P, Sub)
	check(not okBefore and P.canAllocate(st, class, ring) and not v2.ready and v2.missing == 3, string.format("the S+ stars open with the S+ upgrade, and the SS+ trial waits for its crown (%d left)", v2.missing))
	P.allocate(st, class, ring)
	P.allocate(st, class, string.format("%s_s%sr16", prefix, k))
	local okCrown = P.allocate(st, class, string.format("%s_s%sr14", prefix, k))
	local v3 = Ladder.progress(st, class, P, Sub)
	check(okCrown and v3.ready and v3.next == 2, "the S+ crown charted through one branch: the SS+ trial is ready")
	-- another subclass's star is never yours
	local other = Sub.byClass[class][1]
	local op, ok = string.match(other.node, "^(%a+)_spec_(%d)$")
	local okOther, why = P.canAllocate(st, class, string.format("%s_s%sb1", op, ok))
	check(not okOther and string.find(tostring(why), "subclass", 1, true) ~= nil, "another subclass's star can't be charted (" .. tostring(why) .. ")")
end

-- 7. the live server
print("7. the live server")
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if okLive then
	local all = {}
	for id, def in Skills.traits do
		if type(def) == "table" and def.category == "skill" then
			table.insert(all, id)
		end
	end
	local plain = {}
	for _, w in Weapons.list do
		if not plain[w.family] or (Weapons.buffFor(plain[w.family]) ~= nil and w.buff == nil) then
			plain[w.family] = Weapons.gearId(w.id, 1)
		end
	end
	local player, session = env.players[1], env.sessions[1]
	local function become(class: string, sub: any?, family: string?): any
		local life: any = {
			alive = true, form = "hunter_s", age = 30, year = 10, flags = { ["class_" .. class] = true, licensed = true }, traits = all,
			gear = { weapon = if family then plain[family] else nil },
			stats = { strength = 260, agility = 260, intelligence = 300, vitality = 300, willpower = 260, charisma = 60, luck = 12 },
		}
		env.setLife(1, life)
		session.profile.Data.hlBar = nil
		session.profile.Data.hlProg = record(class, sub)
		return life
	end
	local function listedOf(view: any): { [string]: boolean }
		local out = {}
		for _, id in (view and view.bar and view.bar.unlocked) or {} do
			out[id] = true
		end
		for id in (view and view.bar and view.bar.locked) or {} do
			out[id] = true
		end
		return out
	end
	local bad, refused, seen = {}, 0, 0
	local cases = {
		{ "fighter", 1, "sword" }, { "fighter", 2, "spear" }, { "mage", 1, "staff" }, { "mage", 3, "sword" },
		{ "assassin", 2, "dagger" }, { "tanker", 1, "shield" }, { "ranger", 3, "bow" }, { "healer", 2, "rod" }, { "healer", nil, nil },
	}
	for _, c in cases do
		local class, family = c[1], c[3]
		local sub = c[2] and Sub.byClass[class][c[2]] or nil
		become(class, sub, family)
		local view = S.handlers.hwSkillBar(player, session, nil)
		local listed = listedOf(view)
		local ctx = Filter.context({ class = class, sub = sub and sub.id, family = family, has = always })
		local tag = class .. "/" .. tostring(sub and sub.id) .. "/" .. tostring(family)
		if not (view and view.bar and view.bar.class == class and #view.bar.unlocked > 10) then
			table.insert(bad, tag .. ": no bar")
			continue
		end
		if view.bar.sub ~= (sub and sub.id) or view.bar.family ~= family then
			table.insert(bad, tag .. ": the bar doesn't say who is looking")
		end
		for id in listed do
			seen += 1
			if not Filter.fits(Abilities.byId[id], ctx) then
				table.insert(bad, tag .. " lists " .. id)
			end
		end
		-- one stray of each kind, asked for by hand: each is refused
		local strays: { [string]: any } = {}
		for _, ab in Abilities.list do
			if not Filter.fits(ab, ctx) then
				local kind = if ab.school then "school" elseif ab.family then "weapon" elseif ab.subclass then "subclass" elseif ab.class ~= class and ab.class ~= "any" then "class" elseif ab.art then "art" else nil
				if kind and not strays[kind] then
					strays[kind] = ab
				end
			end
		end
		for kind, ab in strays do
			local res = S.handlers.hwSkillBar(player, session, { slot = ab.slot, id = ab.id })
			if res and res.ok then
				table.insert(bad, tag .. ": another " .. kind .. "'s " .. ab.id .. " went on the bar")
			else
				refused += 1
			end
		end
		-- what does fit goes on
		if sub then
			local own = nil
			for _, ab in Abilities.list do
				if ab.subclass == sub.id and ab.upTier == nil and ab.tier <= 6 then
					own = ab
					break
				end
			end
			local res = own and S.handlers.hwSkillBar(player, session, { slot = own.slot, id = own.id })
			if not (res and res.ok) then
				table.insert(bad, tag .. ": its own " .. tostring(own and own.id) .. " was refused (" .. tostring(res and res.error) .. ")")
			end
		end
	end
	check(#bad == 0 and seen > 0, string.format("the server's bar lists only what fits (%d moves over %d Hunters)", seen, #cases), some(bad))
	check(refused >= #cases * 2, string.format("and it won't slot another class's, subclass's or weapon's move, or a school the class doesn't cast (%d refused)", refused))
	-- the weapon changes, the list follows
	local life = become("fighter", nil, "sword")
	local a = listedOf(S.handlers.hwSkillBar(player, session, nil))
	life.gear = { weapon = plain.spear }
	local b = listedOf(S.handlers.hwSkillBar(player, session, nil))
	local swordThen, spearNow, swordNow = 0, 0, 0
	for id in a do
		if Abilities.byId[id].family == "sword" then
			swordThen += 1
		end
	end
	for id in b do
		local f = Abilities.byId[id].family
		if f == "spear" then
			spearNow += 1
		elseif f == "sword" then
			swordNow += 1
		end
	end
	check(swordThen > 0 and spearNow > 0 and swordNow == 0, string.format("swap the sword for a spear and the weapon arts follow (%d sword arts, then %d spear arts)", swordThen, spearNow))
	-- the tree: another subclass's star, and a second subclass
	local mine, other = Sub.byClass.fighter[1], Sub.byClass.fighter[2]
	become("fighter", mine, "sword")
	local r1 = S.handlers.hwProgChart(player, session, { star = "ft_s2b1" })
	local r2 = S.handlers.hwProgChart(player, session, { star = other.node })
	local r3 = S.handlers.hwProgChart(player, session, { star = "ft_s1c1" })
	local r4 = S.handlers.hwProgChart(player, session, { star = P.trees.mage.root })
	check(r1 and r1.ok == false and r2 and r2.ok == false and r4 and r4.ok == false, "the server won't chart another subclass's star, a second subclass or another class's sky (" .. tostring(r1 and r1.error) .. ")")
	check(r3 and r3.ok == true and r3.prog and r3.prog.sub == mine.id, "and charts a star of your own subclass's second branch (" .. tostring(r3 and r3.error) .. ")")
end

if env.fails() > 0 then
	print(string.format("skill_filter_check: %d FAILED", env.fails()))
	process.exit(1)
end
print("skill_filter_check: every Hunter sees and uses only what fits them, and the subclass trees hold.")
