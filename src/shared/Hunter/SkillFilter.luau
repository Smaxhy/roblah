--[[
	WHAT A HUNTER SEES (BitLeveling, ORIGINAL game content): one rule for every list of skills.
	Plain data and functions, no Roblox globals. The server asks it before a move is learned,
	slotted or cast (Hunter/Abilities.usable calls SkillFilter.fits); the client asks it before a
	move or a star is drawn (the skill tree, the move lists, the skill bar picker).

	(the owner: "make a player's skill trees only show what's relevant to him so a mage won't
	see sword skills")

	A move fits a Hunter when ALL of these hold. What doesn't fit is not listed at all.
	  class      the move is their class's, or open to their class (ab.class, ab.classes)
	  subclass   a subclass's move (and its S+ / SS+ / SSS+ moves) only for that subclass
	  weapon     a weapon art (ab.family) only with that weapon family in hand, and only when
	             the family is their class's (Hunter/Weapons.FAMILIES[f].class)
	  arts       a physical art (sword, spear, fist, axe, hammer, archery, shield, assassination) only with
	             a weapon it is made for in hand (bare hands: every art of the class)
	  schools    a magic school only for the classes that cast it (SkillFilter.SCHOOLS): Mages
	             and Healers, and the Assassin's own venom. Fighters, Tankers and Rangers see
	             no spell school. A school that isn't the class's own stops at its 2nd spell.
	  earned     a Monarch's or a life technique's move only once the life holds what opens it

	A star of the skill tree fits when it is the Gate's or their class's, and (a subclass's
	branch) their own subclass's. Before a subclass is chosen the three subclass keystones show
	(the "choose your subclass" step) and the branches don't.

		SkillFilter.context({ class, sub?, family?, has? }) -> ctx
		SkillFilter.fits(ab, ctx) -> boolean, why?
		SkillFilter.list(ctx) -> { ab }               every move that fits, in the table's order
		SkillFilter.typeOf(ab) -> "attack" | "defence" | "movement" | "ultimate"
		SkillFilter.starFits(node, ctx) -> boolean
		SkillFilter.starType(node) -> "attack" | "defence" | "movement" | "ultimate"
		SkillFilter.stars(P, ctx) -> { node }          the stars drawn for this Hunter
		SkillFilter.preview(class) -> { { id, name, blurb, element, moves, branches, ... } x3 }
		SkillFilter.pathTo(P, state, ctx) -> { goal, path = { id }, cost }?   the next keystone
		SkillFilter.subOf(has, class) -> subclass id?  (from the trait set's "@sub_<id>")
]]

local Weapons = require(script.Parent:WaitForChild("Weapons")) :: any
local Sub = require(script.Parent:WaitForChild("Subclasses")) :: any

local SkillFilter = {}

SkillFilter.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
SkillFilter.TYPES = { "attack", "defence", "movement", "ultimate" }
SkillFilter.TYPE_NAME = { attack = "Attack", defence = "Defense", movement = "Movement", ultimate = "Ultimate" }

-- the magic schools a class casts. A school's own class (SCHOOL_MAIN) learns all four of its
-- spells; the others listed here learn its first two (Games/BitLeveling/Skills.luau reads this)
SkillFilter.SCHOOLS = {
	mage = { "fire", "frost", "lightning", "wind", "earth", "water", "void", "arcane", "sound", "venom" },
	healer = { "holy", "life", "water", "arcane" },
	assassin = { "venom" },
	fighter = {},
	tanker = {},
	ranger = {},
}
SkillFilter.SCHOOL_MAIN = {
	fire = "mage", frost = "mage", lightning = "mage", wind = "mage", earth = "mage", water = "mage",
	void = "mage", arcane = "mage", sound = "mage", holy = "healer", life = "healer", venom = "assassin",
}
-- the highest move tier a class that isn't the school's own can open (its 2nd spell: C-tier)
SkillFilter.SCHOOL_GUEST_TIER = 3

-- the physical arts and the weapons they are made for: by the family's kind (what it is), its
-- fx (how it swings) or its class
local ART_KINDS = {
	sword = { sword = true, katana = true, greatsword = true, cleaver = true, saber = true, rapier = true, scythe = true, dagger = true, daggers = true, knife = true, sickle = true, chainblade = true },
	spear = { spear = true, trident = true, halberd = true, glaive = true },
	fist = { gauntlets = true, claws = true },
	shield = { shield = true },
	axe = { axe = true },
	hammer = { maul = true, mace = true, flail = true, club = true, pickaxe = true },
}
local ART_FX = {
	spear = { thrust = true },
	fist = { punch = true },
	archery = { shot = true, throw = true },
	-- (whatever else is swung to crush: a great axe is an axe and a hammer both)
	hammer = { smash = true },
}
SkillFilter.ARTS = { "sword", "spear", "fist", "axe", "hammer", "archery", "shield", "assassination" }
local IS_ART = {}
for _, a in SkillFilter.ARTS do
	IS_ART[a] = true
end

-- is this weapon family one the art is made for?
function SkillFilter.artFitsFamily(art: string, family: string?): boolean
	if family == nil or not IS_ART[art] then
		return true
	end
	local f = Weapons.FAMILIES[family]
	if not f then
		return false
	end
	if art == "assassination" then
		return f.class == "assassin"
	end
	if ART_KINDS[art] and ART_KINDS[art][f.kind] then
		return true
	end
	if ART_FX[art] and ART_FX[art][f.fx] then
		-- (a thrusting blade is still a blade: a rapier's thrust is no spear art)
		if art == "spear" and ART_KINDS.sword[f.kind] then
			return false
		end
		return true
	end
	return false
end

-- may this class cast this school at all? and how far?
function SkillFilter.schoolFits(school: string, class: string?, tier: number?): boolean
	if not class then
		return false
	end
	local list = SkillFilter.SCHOOLS[class]
	if not list or not table.find(list, school) then
		return false
	end
	if SkillFilter.SCHOOL_MAIN[school] == class then
		return true
	end
	return tier == nil or tier <= SkillFilter.SCHOOL_GUEST_TIER
end
-- the classes that may learn a school's spell (step 1..4), in the order given
function SkillFilter.schoolClasses(school: string, step: number, among: { string }?): { string }
	local out = {}
	for _, c in among or SkillFilter.CLASSES do
		local list = SkillFilter.SCHOOLS[c]
		if list and table.find(list, school) and (step <= 2 or SkillFilter.SCHOOL_MAIN[school] == c) then
			table.insert(out, c)
		end
	end
	return out
end

-- is this weapon family the class's own?
function SkillFilter.familyFits(family: string?, class: string?): boolean
	local f = family and Weapons.FAMILIES[family]
	return f ~= nil and f.class == class
end

local function hasOf(has: any): ((string) -> boolean)?
	if has == nil then
		return nil
	end
	if type(has) == "function" then
		return has
	end
	return function(id: string): boolean
		return has[id] == true
	end
end

-- the subclass a trait set names ("@sub_<id>"), for a class
function SkillFilter.subOf(has: any, class: string?): string?
	local check = hasOf(has)
	if not check or not class then
		return nil
	end
	for _, s in Sub.byClass[class] or {} do
		if check("@sub_" .. s.id) then
			return s.id
		end
	end
	return nil
end

-- { class, sub, family, has }: who is looking. `has` (a set or a function of the life's trait
-- ids) is optional; with it the subclass can come from "@sub_<id>" and earned moves show
function SkillFilter.context(o: any): any
	local t = if type(o) == "table" then o else {}
	local has = hasOf(t.has)
	local class = t.class
	if class == "none" then
		class = nil
	end
	return {
		class = class,
		sub = t.sub or SkillFilter.subOf(has, class),
		family = t.family,
		has = has,
	}
end

-- does this move fit this Hunter? (false, why) when not
function SkillFilter.fits(ab: any, ctx: any): (boolean, string?)
	if type(ab) ~= "table" or type(ctx) ~= "table" or not ctx.class then
		return false, "No class yet"
	end
	local class = ctx.class
    if ab.ascendant and ab.upTier==3 and ab.subclass and ctx.has and ctx.has("@selectedCrown") then
        if ctx.has("@up3") and ctx.has("@crown_"..ab.subclass) then return true end
        return false,"Switch to that Monarch first"
    end
	-- (a move somebody close to you taught you: Games/BitLeveling/Bonds, "@taught_<id>")
	if ab.class ~= class and ctx.has and ctx.has("@taught_" .. tostring(ab.id)) then
		return true
	end
	if ab.class ~= class and ab.class ~= "any" then
		return false, "Another class's move"
	end
	if ab.classes and not table.find(ab.classes, class) then
		return false, "Not for your class"
	end
	if ab.subclass ~= nil and ab.subclass ~= ctx.sub then
		return false, "Another subclass's move"
	end
	if ab.family ~= nil then
		if ab.family ~= ctx.family then
			return false, "Needs another weapon in hand"
		end
		if not SkillFilter.familyFits(ab.family, class) then
			return false, "Another class's weapon"
		end
	end
	if ab.art ~= nil and IS_ART[ab.art] and not SkillFilter.artFitsFamily(ab.art, ctx.family) then
		return false, "Needs another weapon in hand"
	end
	if ab.regalia ~= nil and not (ctx.has and ctx.has("@reg_" .. ab.regalia)) then
		return false, "Hold what that Monarch left behind" -- (Hunter/Invasion/Regalia)
	end
	if ab.school ~= nil and not SkillFilter.schoolFits(ab.school, class, ab.tier) then
		return false, "Not a school your class casts"
	end
	if (ab.monarch ~= nil or ab.technique ~= nil) and ab.unlock ~= nil then
		if not ctx.has or not ctx.has(ab.unlock) then
			return false, "Not earned in this life"
		end
	end
	return true, nil
end

-- every move that fits, in the table's own order (Abilities: required late, it requires this)
function SkillFilter.list(ctx: any, Abilities: any?): { any }
	local A = Abilities or require(script.Parent:WaitForChild("Abilities")) :: any
	local out = {}
	for _, ab in A.list do
		if SkillFilter.fits(ab, ctx) then
			table.insert(out, ab)
		end
	end
	return out
end

-- ── the four types (the tree's and the lists' filter) ──
local MOVE_KIND = { dash = true, blink = true }
local DEFENCE_KIND = { shield = true, heal = true, taunt = true }
function SkillFilter.typeOf(ab: any): string
	if ab.slot == "G" then
		return "ultimate"
	end
	if MOVE_KIND[ab.kind] or (type(ab.buff) == "table" and ab.buff.speed) or ab.shape == "haste" then
		return "movement"
	end
	-- (guards, heals, taunts, and whatever sits on the Guard slot: wards and war cries)
	if DEFENCE_KIND[ab.kind] or ab.guard ~= nil or (ab.heal ~= nil and (ab.mult or 0) <= 0) or ab.slot == "T" then
		return "defence"
	end
	return "attack"
end

-- a star's type, from what it gives (the biggest part of its effect)
local STAR_DEFENCE = { tough = true, toughLow = true, guard = true, guardTime = true, health = true, heal = true }
local STAR_MOVE = { speed = true, cd = true, cost = true, regen = true, mana = true }
function SkillFilter.starType(node: any): string
	if node.role then
		return node.role
	end
	local e = node.effect or {}
	if type(e.dmgSlot) == "table" and e.dmgSlot.G then
		return "ultimate"
	end
	if type(e.cdSlot) == "table" and e.cdSlot.G then
		return "ultimate"
	end
	local score = { attack = 0, defence = 0, movement = 0 }
	for key, v in e do
		if type(v) == "number" then
			local which = if STAR_DEFENCE[key] then "defence" elseif STAR_MOVE[key] then "movement" else "attack"
			score[which] += math.abs(v)
		elseif type(v) == "table" then
			for sub, x in v do
				if type(x) == "number" then
					local which = "attack"
					if key == "cdSlot" or key == "cdKind" or key == "costSlot" then
						which = "movement"
					elseif key == "dmgKind" and (sub == "dash" or sub == "blink") then
						which = "movement"
					elseif key == "dmgKind" and (sub == "taunt" or sub == "shield") then
						which = "defence"
					end
					score[which] += math.abs(x)
				end
			end
		end
	end
	if score.defence > score.attack and score.defence >= score.movement then
		return "defence"
	end
	if score.movement > score.attack then
		return "movement"
	end
	return "attack"
end

-- ── the stars ──
-- does this star of the skill tree fit this Hunter?
function SkillFilter.starFits(node: any, ctx: any): boolean
	if type(node) ~= "table" then
		return false
	end
	if node.tree ~= "general" and node.tree ~= (ctx and ctx.class) then
		return false
	end
	if node.sub ~= nil then
		if ctx.sub == nil then
			-- (the choice: the three keystones show, the branches don't)
			return node.subclass == true
		end
		return node.sub == ctx.sub
	end
	return true
end
-- the stars drawn for this Hunter, in the sky's order
function SkillFilter.stars(P: any, ctx: any): { any }
	local out = {}
	for _, n in P.nodeList do
		if SkillFilter.starFits(n, ctx) then
			table.insert(out, n)
		end
	end
	return out
end

-- the three subclasses of a class, for the "choose your subclass" step: what each is, its first
-- moves, its three branches and where it ends
function SkillFilter.preview(class: string, Abilities: any?): { any }
	local A = Abilities or require(script.Parent:WaitForChild("Abilities")) :: any
	local out = {}
	for _, s in Sub.byClass[class] or {} do
		local moves, later = {}, 0
		for _, ab in A.list do
			if ab.subclass == s.id then
				if ab.upTier == nil then
					table.insert(moves, { id = ab.id, name = ab.name, slot = ab.slot, tier = ab.tier, type = SkillFilter.typeOf(ab), desc = ab.desc })
				else
					later += 1
				end
			end
		end
		local branches = {}
		for _, b in s.branches or {} do
			table.insert(branches, { name = b.name, role = b.role, keystone = b.stars[#b.stars][1] })
		end
		table.insert(out, {
			id = s.id, name = s.name, blurb = s.blurb, element = s.element, node = s.node, color = s.color,
			moves = moves, later = later, branches = branches,
			t1 = s.t1, t2 = s.t2, monarch = s.monarch.title,
		})
	end
	return out
end

-- ── the path to the next keystone ──
-- the cheapest way from what is charted to the nearest keystone of the Hunter's own class that
-- isn't charted yet (through stars that fit and aren't locked behind an upgrade not held).
-- Returns { goal = id, path = { id, ... } (in the order to chart them, the goal last), cost }.
function SkillFilter.pathTo(P: any, state: any, ctx: any, treeId: string?): any?
	local tree = P.trees[treeId or ctx.class or "general"]
	if not tree then
		return nil
	end
	local held = (type(state.up) == "table" and tonumber(state.up[tree.id])) or 0
	local have: { [string]: boolean } = {}
	for _, id in (state.alloc and state.alloc[tree.id]) or {} do
		have[id] = true
	end
	local function open(n: any): boolean
		if not SkillFilter.starFits(n, ctx) then
			return false
		end
		if n.upTier and n.upTier > held then
			return false
		end
		-- (a subclass is a choice of its own, never a step on the way)
		if n.subclass and not have[n.id] then
			return false
		end
		return true
	end
	-- Dijkstra by points, from every charted star (or the root)
	local dist: { [string]: number } = {}
	local prev: { [string]: string } = {}
	local frontier: { string } = {}
	local any = false
	for id in have do
		dist[id] = 0
		table.insert(frontier, id)
		any = true
	end
	if not any then
		local root = P.nodes[tree.root]
		if not root or not open(root) then
			return nil
		end
		dist[root.id] = root.cost
		table.insert(frontier, root.id)
	end
	local done: { [string]: boolean } = {}
	local best: string? = nil
	while true do
		local at, atD = nil, math.huge
		for _, id in frontier do
			if not done[id] and dist[id] < atD then
				at, atD = id, dist[id]
			end
		end
		if not at then
			break
		end
		done[at] = true
		local node = P.nodes[at]
		if node.kind == "keystone" and not have[at] then
			best = at
			break
		end
		for _, o in node.links do
			local other = P.nodes[o]
			if other and other.tree == tree.id and not done[o] and open(other) then
				local d = atD + (if have[o] then 0 else other.cost)
				if dist[o] == nil or d < dist[o] then
					if dist[o] == nil then
						table.insert(frontier, o)
					end
					dist[o] = d
					prev[o] = at
				end
			end
		end
	end
	if not best then
		return nil
	end
	local path = {}
	local at: string? = best
	while at and not have[at] do
		table.insert(path, 1, at)
		at = prev[at]
	end
	return { goal = best, path = path, cost = dist[best] }
end

return SkillFilter
