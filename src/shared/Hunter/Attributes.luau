--[[
	STATS THAT MATTER (BitLeveling). What each of the seven stats does in a fight, how a weapon
	scales on them, what a weapon or a coat of armour asks of whoever carries it, the points a
	Hunter Level gives to spend, and the eighteen named BUILDS (three a class). Plain data and
	pure functions, no Roblox globals: the server applies it (server/HunterLive/Power), the
	client shows it (client/UI/BuildPanel) with the same numbers. The damage maths itself is in
	Hunter/Scaling.

	WEAPON LETTERS  every family scales on one or two stats, S (most) to E (least). A sword is
	Strength A and Agility C: a point of Strength is worth about twice a point of Agility to it.

	WHAT IT ASKS  a C-grade weapon or better needs its first stat (and half as much of the
	second). Short of it you can still carry it: it loses part of its power, and its special
	effect (its own buff, an Infusion's element, Starfall) sleeps until you meet it. Armour is
	the same: heavy asks for Vitality, light for whichever of Agility, Intelligence or Mana you
	have most of.

	POINTS  one a Hunter Level to 100, then one every three. Each is +1 to a stat, in Gates and in
	the life's own checks. At most CAP[rank] in one stat. Kept per class on the account
	(hlProg.pts), and taken back for a small fee.

	BUILDS  two stats, a kind of weapon and a weight of armour that belong together. When all of
	it is true the build is COMPLETE and its bonus is on.
]]

local Scaling = require(script.Parent:WaitForChild("Scaling"))

local A = {}

A.STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "luck", "charisma" }
A.NAMES = { strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality", willpower = "Mana", charisma = "Charisma", luck = "Luck" }
A.SHORT = { strength = "STR", agility = "AGI", intelligence = "INT", vitality = "VIT", willpower = "MP", charisma = "CHA", luck = "LCK" }
A.CLASS_MAIN = { fighter = "strength", mage = "intelligence", assassin = "agility", tanker = "vitality", ranger = "agility", healer = "willpower" }
A.GRADES = { "E", "D", "C", "B", "A", "S" }

-- ══ what a stat does beside a weapon's damage ══════════════════════════════════════════════
-- each: what the usual Hunter of a class and rank gets (a share of the stat's curve), and `more`:
-- what each point past theirs is worth (x Scaling.ahead; under theirs, less). One stat, one job:
--   Strength      the blow (its letter), stuns and guard breaks from heavies, how far things fly
--   Agility       blows follow sooner, legs and dodges, crit chance
--   Intelligence  moves: their damage, their size, the MP a landed hit brings, back sooner
--   Vitality      Health, less taken, on your feet again sooner
--   Mana          the pool and how fast it fills; healing; what you leave on a foe lasts
--   Luck          how hard a crit lands, what crystals sell for
--   Charisma      the Hunters beside you (and the life outside)
A.EFFECT = {
	carry = { strength = 7, vitality = 8.5, base = 17 }, -- how much weight is easy to carry
	stagger = { strength = 0.22, more = 0.3 },
	knock = { strength = 0, more = 0.4, least = -0.3 },
	haste = { agility = 0.09, more = 0.18 },
	critAgi = { agility = 0.02, more = 0.08 },
	run = { agility = 0, more = 0.15, least = -0.2, most = 0.6 },
	dodge = { agility = 0, more = 0.2, most = 0.4 },
	cool = { intelligence = 0.055, more = 0.03, most = 0.16 },
	size = { intelligence = 0, more = 0.12, least = -0.1, most = 0.25 },
	earn = { intelligence = 0, more = 0.6, least = -0.35, most = 0.8 },
	critLuck = { luck = 0.09, more = 0.03 },
	critMore = { luck = 0, more = 0.48, least = -0.2, most = 0.7 },
	fortune = { luck = 0.1, more = 0.25 },
	resist = { vitality = 0.22, more = 0.2, most = 0.6 },
	guardPts = { vitality = 0, more = 0.12, least = -0.1, most = 0.25 },
	heal = { willpower = 0.28, more = 0.4 },
	regen = { willpower = 0.2, more = 0.25 },
	status = { willpower = 0.24, more = 0.2 },
	ally = { charisma = 0.2, more = 0.1 },
}
-- NAMED MARKS: at 50, 100, 200 and 350 a stat gives a little something of its own, for good
A.MARK_AT = { 50, 100, 200, 350 }
A.MARKS = {
	strength = {
		{ name = "Firm Grip", line = "Heavies stun 5% longer.", stagger = 0.05 },
		{ name = "Wide Shoulders", line = "Blows throw 15% further.", knock = 0.15 },
		{ name = "Iron Arms", line = "Weapon blows +3%.", blow = 0.03 },
		{ name = "Hill Breaker", line = "Weapon blows +4%, stuns 10% longer.", blow = 0.04, stagger = 0.1 },
	},
	agility = {
		{ name = "Light Step", line = "You run 4% faster.", run = 0.04 },
		{ name = "Quick Wrist", line = "Blows 2% quicker.", haste = 0.02 },
		{ name = "Open Eye", line = "Crit chance +2%.", critAgi = 0.02 },
		{ name = "Never There", line = "Dodges come back 15% sooner.", dodge = 0.15 },
	},
	intelligence = {
		{ name = "Clear Head", line = "Hits bring 5% more MP.", earn = 0.05 },
		{ name = "Wide Cast", line = "Moves reach 5% wider.", size = 0.05 },
		{ name = "Deep Study", line = "Moves +3%.", move = 0.03 },
		{ name = "Grand Design", line = "Moves +4%, back 2% sooner.", move = 0.04, cool = 0.02 },
	},
	vitality = {
		{ name = "Thick Skin", line = "You take about 2% less.", guardPts = 0.02 },
		{ name = "Steady Feet", line = "Stuns on you 8% shorter.", resist = 0.08 },
		{ name = "Big Heart", line = "Health +3%.", hp = 0.03 },
		{ name = "Unmoved", line = "Health +3%, about 3% less taken.", hp = 0.03, guardPts = 0.03 },
	},
	willpower = {
		{ name = "Slow Breath", line = "MP comes back 5% sooner.", regen = 0.05 },
		{ name = "Deep Well", line = "MP +4%.", pool = 0.04 },
		{ name = "Warm Hands", line = "Healing +5%.", heal = 0.05 },
		{ name = "Open Gate", line = "MP +5%, back 5% sooner.", pool = 0.05, regen = 0.05 },
	},
	luck = {
		{ name = "Good Eye", line = "Crystals sell for 3% more.", fortune = 0.03 },
		{ name = "Sharp Turn", line = "Crits hit 4% harder.", critMore = 0.06 },
		{ name = "Loaded Dice", line = "Crit chance +1%.", critLuck = 0.01 },
		{ name = "Born Lucky", line = "Crystals +5%, crits 4% harder.", fortune = 0.05, critMore = 0.06 },
	},
	charisma = {
		{ name = "Good Company", line = "Hunters beside you +1%.", ally = 0.01 },
		{ name = "Known Voice", line = "Hunters beside you +1%.", ally = 0.01 },
		{ name = "They Follow", line = "Hunters beside you +2%.", ally = 0.02 },
		{ name = "One Word", line = "Hunters beside you +3%.", ally = 0.03 },
	},
} :: { [string]: { any } }
local curve = Scaling.curve
local function s(stats: any, k: string): number
	return math.max(0, tonumber(stats and stats[k]) or 0)
end
-- the marks a stat has passed (their number), the last one's row and the next one's with its place
function A.marksOf(stat: string, have: number?): (number, any, any, number?)
	local n = 0
	for i, at in A.MARK_AT do
		if math.floor((tonumber(have) or 0) + 0.5) >= at then
			n = i
		end
	end
	local list = A.MARKS[stat] or {}
	return n, list[n], list[n + 1], A.MARK_AT[n + 1]
end
-- everything a set of stats gives: { stagger, knock, haste, crit, critMore, run, dodge, cool, size,
-- earn, fortune, resist, guardPts, heal, regen, status, ally, carry, and the marks' blow, move, hp, pool }
function A.effects(stats: any, rank: number?, class: string?): any
	local out = { blow = 0, move = 0, hp = 0, pool = 0 }
	for name, e in A.EFFECT do
		if name ~= "carry" then
			for _, k in A.STATS do
				local share = e[k]
				if share then
					local n = share * curve(Scaling.usual(class, rank, k)) + e.more * Scaling.ahead(k, s(stats, k), rank, class)
					out[name] = math.clamp(n, e.least or 0, e.most or 9)
				end
			end
		end
	end
	for k, list in A.MARKS do
		for i = 1, (A.marksOf(k, s(stats, k))) do
			for field, v in list[i] do
				if type(v) == "number" then
					out[field] = (out[field] or 0) + v
				end
			end
		end
	end
	out.crit = out.critAgi + out.critLuck
	local C = A.EFFECT.carry
	out.carry = C.base + C.strength * curve(s(stats, "strength")) + C.vitality * curve(s(stats, "vitality"))
	return out
end
-- what a move goes through: mostly the Hunter's own class stat and Intelligence, a little the weapon
-- in hand (x: what statGroup said of it). So a Mage with a sword still casts like a Mage.
A.MOVE_OWN = 0.7
A.MOVE_MORE = { main = 1.05, other = 0.4 }
local function second(main: string): string
	return if main == "willpower" then "intelligence" else "willpower"
end
function A.moveStat(class: string?, stats: any, letters: any, rank: number?): number
	local main = class and A.CLASS_MAIN[class] or "strength"
	local blow, x = 0, 0
	do
		for stat, letter in letters or {} do
			blow += (Scaling.LETTER[letter] or 0) * curve(Scaling.usual(class, rank, stat))
		end
		local _, y = Scaling.statGroup(letters, stats, rank, class)
		x = y
	end
	local own = Scaling.LETTER.S * curve(Scaling.usual(class, rank, main)) + Scaling.LETTER.D * curve(Scaling.usual(class, rank, second(main)))
	local more = A.MOVE_MORE.main * Scaling.ahead(main, s(stats, main), rank, class)
	if main ~= "intelligence" then
		more += A.MOVE_MORE.other * Scaling.ahead("intelligence", s(stats, "intelligence"), rank, class)
	end
	return (1 + (1 - A.MOVE_OWN) * blow + A.MOVE_OWN * own) * Scaling.times((1 - A.MOVE_OWN) * x + A.MOVE_OWN * more) - 1
end
function A.moveLine(class: string?): string
	local main = class and A.CLASS_MAIN[class] or "strength"
	return if main == "intelligence" then "Your moves go by Intelligence; the weapon adds a little." else string.format("Your moves go by %s, then Intelligence; the weapon adds a little.", A.NAMES[main])
end
-- in words, one line a stat (the Gate half, and the life half beside it)
A.LINES = {
	strength = { "Harder blows. Heavies stun longer and throw things further.", "Labor, training and hard jobs." },
	agility = { "Quicker blows, legs and dodges, and more crits.", "Sports, driving, getting out in time." },
	intelligence = { "Stronger, wider moves, and more MP from every hit.", "School, licenses, desk work, plans." },
	vitality = { "More Health, less taken, on your feet again sooner.", "Long years, illness, bad falls." },
	willpower = { "A deeper MP bar that fills faster. Healing does more.", "Nerve, faith, keeping your head." },
	luck = { "Crits land harder, and crystals sell for more.", "Chances, finds, near misses." },
	charisma = { "The Hunters beside you hit harder. Mostly for your life outside.", "People, prices, guilds, love." },
}

-- ══ weapon letters ═════════════════════════════════════════════════════════════════════════
local BY_SHAPE = {
	fighter = {
		even = { strength = "A", agility = "C" }, sharp = { strength = "B", agility = "B" },
		heavy = { strength = "S", vitality = "D" }, quick = { agility = "A", strength = "C" },
	},
	tanker = {
		guard = { vitality = "A", strength = "C" }, heavy = { strength = "A", vitality = "C" }, even = { strength = "B", vitality = "B" },
	},
	assassin = {
		quick = { agility = "A", luck = "C" }, sharp = { agility = "B", strength = "B" }, even = { agility = "A", strength = "C" },
	},
	ranger = {
		sharp = { agility = "A", luck = "C" }, even = { agility = "A", intelligence = "C" }, heavy = { agility = "B", strength = "B" }, quick = { agility = "S", vitality = "D" },
	},
	mage = {
		even = { intelligence = "A", willpower = "C" }, sharp = { intelligence = "S", luck = "D" }, quick = { intelligence = "B", agility = "B" },
	},
	healer = {
		even = { willpower = "A", charisma = "C" }, sharp = { willpower = "B", intelligence = "B" }, guard = { willpower = "B", vitality = "B" },
	},
}
-- the families whose hands say otherwise
local OWN = {
	spear = { agility = "B", strength = "B" },
	gauntlets = { strength = "A", vitality = "C" },
	scythe = { strength = "A", luck = "C" },
	spellblade = { intelligence = "B", strength = "B" },
	warfan = { intelligence = "B", agility = "B" },
	prism = { intelligence = "A", luck = "C" },
	hourglass = { intelligence = "A", luck = "C" },
	scepter = { willpower = "B", strength = "B" },
	crescent = { willpower = "A", vitality = "C" },
	parasol = { willpower = "B", vitality = "B" },
	blowgun = { agility = "B", intelligence = "B" },
	bolas = { agility = "B", intelligence = "B" },
	javelin = { agility = "B", strength = "B" },
	throwingaxes = { strength = "B", agility = "B" },
	tanto = { agility = "A", luck = "C" },
	katar = { agility = "B", strength = "B" },
	kusarigama = { agility = "B", intelligence = "B" },
	chainblade = { agility = "B", intelligence = "B" },
}
A.BARE = { strength = "C", vitality = "E" }
local lettersOf: { [string]: any } = {}
-- the letters of a family (fam: Weapons.FAMILIES[id])
function A.letters(id: string?, fam: any?): any
	if not id or not fam then
		return A.BARE
	end
	local hit = lettersOf[id]
	if not hit then
		local byShape = BY_SHAPE[fam.class] or {}
		hit = OWN[id] or byShape[fam.shape] or byShape.even or { [fam.stat] = "A" }
		lettersOf[id] = hit
	end
	return hit
end
-- its stats, the strongest letter first
function A.order(letters: any): { string }
	local out = {}
	for _, k in A.STATS do
		if letters[k] then
			table.insert(out, k)
		end
	end
	table.sort(out, function(x, y)
		local a, b = Scaling.LETTER[letters[x]], Scaling.LETTER[letters[y]]
		return if a ~= b then a > b else (table.find(A.STATS, x) :: number) < (table.find(A.STATS, y) :: number)
	end)
	return out
end
-- STEPS: the marks a weapon's first stat passes. Each makes the weapon itself count for more
-- (Scaling.STEP), at once: 199 to 200 is felt. The third and the last also wake its passive further
-- (Hunter/WeaponTraits: rank II, rank III)
A.STEPS = { 100, 200, 350, 500 }
A.STEP_NAMES = { "Steady hand", "Second nature", "One with it", "Its master" }
-- how many this Hunter has passed with it -> n, the stat that counts, the next mark. (Letters even:
-- whichever of the two is higher)
function A.stepsOf(letters: any, stats: any): (number, string?, number?)
	local list = A.order(letters)
	local pick = list[1]
	if not pick then
		return 0, nil, nil
	end
	if list[2] and letters[list[2]] == letters[pick] and s(stats, list[2]) > s(stats, pick) then
		pick = list[2]
	end
	local n = 0
	for _, at in A.STEPS do
		if math.floor(s(stats, pick)) >= at then
			n += 1
		end
	end
	return n, pick, A.STEPS[n + 1]
end
-- "STR A · AGI C"
function A.lettersText(letters: any): string
	local bits = {}
	for _, k in A.order(letters) do
		table.insert(bits, A.SHORT[k] .. " " .. letters[k])
	end
	return table.concat(bits, " · ")
end

-- ══ what it asks ═══════════════════════════════════════════════════════════════════════════
-- the first stat, by grade; the second is asked for half as much when its letter is C or better.
-- (a Hunter of the grade's rank who trains their class's stat meets it without a build)
A.NEED = { 0, 30, 65, 110, 165, 240 }
A.STAR_NEED = { 1, 1, 1.05, 1.1, 1.15 }
function A.weaponNeeds(letters: any, grade: number, stars: number?): any
	local base = (A.NEED[grade] or 0) * (A.STAR_NEED[stars or 1] or 1)
	local out = {}
	local list = A.order(letters)
	local even = letters[list[1]] == "B" and letters[list[2] or ""] == "B"
	for i, k in list do
		local need = if even then base * 0.7 elseif i == 1 then base elseif Scaling.LETTER[letters[k]] >= Scaling.LETTER.C then base * 0.4 else 0
		need = math.floor(need / 5 + 0.5) * 5
		if need > 0 then
			out[k] = need
		end
	end
	return out
end
-- how short: 0 when met; the share missing of all it asks (its first stat asks for most of it, so it
-- counts for most), and why in words
function A.short(needs: any, stats: any): (number, string?)
	local missing, asked, why = 0, 0, nil
	for _, k in A.STATS do
		local need = needs[k]
		if need and need > 0 then
			local have = math.floor(s(stats, k))
			asked += need
			if have < need then
				missing += need - have
				why = (if why then why .. " and " else "Needs ") .. string.format("%s %d (you have %d)", A.NAMES[k], need, have)
			end
		end
	end
	return if asked > 0 then missing / asked else 0, why
end

-- ══ armour: its weight, what it asks ═══════════════════════════════════════════════════════
-- kind light | medium | heavy; grade 1..6
A.ARMOUR = {
	gw_jacket = { "light", 1 }, gw_raid_vest = { "medium", 1 }, gw_field_coat = { "medium", 2 }, gw_weave_robe = { "light", 3 },
	gw_bear_coat = { "medium", 3 }, gw_nightsilk = { "light", 4 }, gw_plate = { "heavy", 4 }, gw_wyvern_mail = { "medium", 5 },
	gw_wyrmbone = { "heavy", 6 }, gw_captain_harness = { "heavy", 6 },
}
A.WEIGHT = { light = 5, medium = 10, heavy = 15 }
A.WEIGHT_GRADE = { light = 0.6, medium = 1.4, heavy = 2.4 } -- (more for each grade past E)
A.SHAPE_WEIGHT = { quick = 2, sharp = 3, even = 4, heavy = 8, guard = 8 }
function A.armourOf(id: any): any
	if type(id) ~= "string" then
		return nil
	end
	local row = A.ARMOUR[id]
	local kind, grade
	if row then
		kind, grade = row[1], row[2]
	else
		local k, g = string.match(id, "^vault_(%a+)(%d)$")
		if not k then
			return nil
		end
		kind, grade = if k == "shell" then "heavy" else "light", tonumber(g)
	end
	return { kind = kind, grade = grade, weight = A.WEIGHT[kind] + A.WEIGHT_GRADE[kind] * (grade - 1) }
end
function A.armourNeeds(ar: any, stats: any): any
	if not ar or ar.grade <= 2 then
		return {}
	end
	local need = math.floor((A.NEED[ar.grade] or 0) * 0.6 / 5 + 0.5) * 5
	if ar.kind == "heavy" then
		return { vitality = need }
	elseif ar.kind == "medium" then
		return { vitality = math.floor(need * 0.5 / 5 + 0.5) * 5 }
	end
	local top = "agility"
	for _, k in { "intelligence", "willpower" } do
		if s(stats, k) > s(stats, top) then
			top = k
		end
	end
	return { [top] = need }
end
-- LOAD: the armour and the weapon against what is easy to carry
A.LOADS = {
	{ id = "light", upto = 0.6, name = "Light load", haste = 0.04, speed = 0.04, dodge = 0, line = "Blows and steps a little quicker." },
	{ id = "even", upto = 1.0, name = "Fair load", haste = 0, speed = 0, dodge = 0, line = "You move as fast as ever." },
	{ id = "heavy", upto = 1.3, name = "Heavy load", haste = -0.06, speed = -0.06, dodge = 0, line = "Slower blows and steps." },
	{ id = "over", upto = math.huge, name = "Too heavy", haste = -0.16, speed = -0.14, dodge = -1, line = "Much slower, and one dodge fewer. More Strength or Vitality would carry it." },
}
function A.load(armour: any, shape: string?, stats: any): any
	local w = (if armour then armour.weight else 0) + (A.SHAPE_WEIGHT[shape or ""] or 0)
	local can = A.effects(stats).carry -- (carry goes by the stats themselves)
	local share = w / math.max(1, can)
	local pick = A.LOADS[#A.LOADS]
	for _, L in A.LOADS do
		if share <= L.upto then
			pick = L
			break
		end
	end
	return { id = pick.id, name = pick.name, haste = pick.haste, speed = pick.speed, dodge = pick.dodge, line = pick.line, weight = math.floor(w + 0.5), carry = math.floor(can + 0.5) }
end

-- ══ points ═════════════════════════════════════════════════════════════════════════════════
A.CAP = { [0] = 40, 55, 70, 85, 100, 115, 130 }
-- TWO a level up to 10 (a new Hunter's ten levels are to be felt), then one; from 50 to 100 every fifth level gives none,
-- so a B-rank and whoever is past it have what they always had. Nobody has fewer than before
function A.points(level: number?): number
	local l = math.max(0, math.floor(tonumber(level) or 0))
	return math.min(l, 100) + math.min(l, 10) - math.floor(math.clamp(l - 50, 0, 50) / 5) + math.floor(math.max(0, l - 100) / 3)
end
-- the Hunter Level the next point comes at (nil at the top)
function A.nextPoint(level: number): number?
	for l = level + 1, math.min(1000, level + 3) do
		if A.points(l) > A.points(level) then
			return l
		end
	end
	return nil
end
function A.spent(pts: any): number
	local n = 0
	for _, k in A.STATS do
		n += math.max(0, math.floor(tonumber(pts and pts[k]) or 0))
	end
	return n
end
-- a saved table made safe: known stats, whole numbers, no more than the level gives
-- (total, most: a Leveler has more points and another limit, Hunter/Leveler)
function A.clean(pts: any, level: number, rank: number?, total: number?, most: number?): any
	local out, left = {}, total or A.points(level)
	local cap = most or A.CAP[math.clamp(math.floor(rank or 6), 0, 6)]
	for _, k in A.STATS do
		local n = math.clamp(math.floor(tonumber(type(pts) == "table" and pts[k]) or 0), 0, math.min(cap, left))
		if n > 0 then
			out[k] = n
			left -= n
		end
	end
	return out
end
-- what taking every point back costs (million won): small, by rank
A.RESPEC = { [0] = 0, 1, 2, 5, 12, 30, 80 }

-- ══ the builds ═════════════════════════════════════════════════════════════════════════════
-- main / second: the stats, against MAIN_NEED and SECOND_NEED by rank; shapes: what the weapon
-- in hand must be (Weapons.FAMILIES shape), or scales: a stat the weapon must scale on at C or
-- better; armour: the kinds that fit. live: what completing it gives, in the same keys as an
-- archetype's city part (Hunter/Builds) and these:
--   stagger  heavy blows and finishers stun longer, and break a boss's guard faster
--   status   burns, slows and stuns last longer; burns bite harder
--   curse    marks and weakening are stronger      ally  the Hunters beside you hit harder
A.MAIN_NEED = { 50, 80, 110, 145, 190, 260 }
A.SECOND_NEED = { 30, 45, 60, 80, 110, 155 }
A.BUILDS = {
	{ id = "breaker", class = "fighter", name = "Stone Breaker", main = "strength", second = "vitality", shapes = { "heavy" }, armour = { "heavy", "medium" }, live = { attack = 0.14, stagger = 0.5, hp = 0.05 }, how = "Wind up, break their guard, and hit the opening." },
	{ id = "bladedancer", class = "fighter", name = "Blade Dancer", main = "agility", second = "strength", shapes = { "quick", "sharp", "even" }, armour = { "light", "medium" }, live = { haste = 0.07, crit = 0.06, critMult = 0.15 }, how = "Never stop the chain. Dodge late, answer at once." },
	{ id = "warleader", class = "fighter", name = "War Leader", main = "strength", second = "charisma", armour = { "light", "medium", "heavy" }, live = { dmg = 0.07, ally = 0.3 }, how = "Bring a party. Shout first, then lead it in." },

	{ id = "stormscholar", class = "mage", name = "Storm Scholar", main = "intelligence", second = "willpower", scales = "intelligence", armour = { "light" }, live = { skill = 0.14, cool = 0.05 }, how = "Mark the pack, then spend everything on it from far away." },
	{ id = "spellknight", class = "mage", name = "Spell Knight", main = "intelligence", second = "strength", scales = "strength", armour = { "light", "medium" }, live = { attack = 0.16, skill = 0.06, hp = 0.05 }, how = "Open with a spell, finish with the blade in your hand." },
	{ id = "hexbinder", class = "mage", name = "Hex Binder", main = "intelligence", second = "luck", scales = "luck", armour = { "light" }, live = { status = 0.4, curse = 0.3, crit = 0.04 }, how = "Freeze it, burn it, mark it. Let it come apart." },

	{ id = "silentedge", class = "assassin", name = "Silent Edge", main = "agility", second = "luck", scales = "luck", armour = { "light" }, live = { crit = 0.08, critMult = 0.25 }, how = "Get behind it. One opening is enough." },
	{ id = "venomhand", class = "assassin", name = "Venom Hand", main = "agility", second = "intelligence", scales = "agility", armour = { "light", "medium" }, live = { status = 0.45, skill = 0.09 }, how = "Leave something in the wound and keep your distance." },
	{ id = "nightbutcher", class = "assassin", name = "Night Butcher", main = "agility", second = "strength", scales = "strength", armour = { "light", "medium" }, live = { execute = 0.25, attack = 0.07 }, how = "Wear them down together, then finish each one." },

	{ id = "livingwall", class = "tanker", name = "Living Wall", main = "vitality", second = "willpower", shapes = { "guard" }, armour = { "heavy" }, live = { hp = 0.12, reflect = 0.12, guardPts = 0.15 }, how = "Call them all, plant your feet, and let them break on you." },
	{ id = "shieldram", class = "tanker", name = "Shield Ram", main = "strength", second = "vitality", scales = "strength", armour = { "heavy", "medium" }, live = { attack = 0.13, stagger = 0.45 }, how = "Turn a blow, then answer with your whole weight." },
	{ id = "oathkeeper", class = "tanker", name = "Oath Keeper", main = "vitality", second = "charisma", armour = { "heavy", "medium" }, live = { ally = 0.3, heal = 0.15, hp = 0.06 }, how = "Stand beside the weakest one and don't move." },

	{ id = "fareye", class = "ranger", name = "Far Eye", main = "agility", second = "luck", scales = "luck", armour = { "light" }, live = { crit = 0.07, far = 0.1 }, how = "Twenty studs away or more. Pick the weak point." },
	{ id = "trapper", class = "ranger", name = "Trapper", main = "agility", second = "intelligence", scales = "intelligence", armour = { "light", "medium" }, live = { skill = 0.11, status = 0.3, cool = 0.04 }, how = "Hold them where you want them, then shoot." },
	{ id = "skirmisher", class = "ranger", name = "Skirmisher", main = "agility", second = "vitality", scales = "agility", armour = { "light", "medium" }, live = { haste = 0.08, speed = 0.05, dodge = 1 }, how = "Shoot, step, shoot. Be somewhere else." },

	{ id = "deepmender", class = "healer", name = "Deep Mender", main = "willpower", second = "vitality", scales = "willpower", armour = { "light", "medium", "heavy" }, live = { heal = 0.2, hp = 0.08 }, how = "Stay up, and nobody else goes down." },
	{ id = "dawnbringer", class = "healer", name = "Dawn Bringer", main = "willpower", second = "intelligence", scales = "willpower", armour = { "light", "medium" }, live = { skill = 0.16, attack = 0.08 }, how = "Light that hurts. Heal when you must, burn when you can." },
	{ id = "choirlight", class = "healer", name = "Choir Light", main = "willpower", second = "charisma", scales = "charisma", armour = { "light", "medium" }, live = { ally = 0.3, heal = 0.1, cool = 0.05 }, how = "Raise the whole party and keep it raised." },
}
A.buildById = {}
for _, b in A.BUILDS do
	A.buildById[b.id] = b
end
function A.buildsOf(class: string?): { any }
	local out = {}
	for _, b in A.BUILDS do
		if b.class == class then
			table.insert(out, b)
		end
	end
	return out
end
local SHAPE_WORD = { heavy = "a heavy weapon", quick = "a quick weapon", sharp = "a sharp weapon", even = "a balanced weapon", guard = "a shield" }
-- ctx: { rank, stats, letters, shape, armour (kind) } -> complete, rows { text, ok }, share done
function A.checkBuild(b: any, ctx: any): (boolean, { any }, number)
	local r = math.clamp(math.floor(ctx.rank or 1), 1, 6)
	local rows, got = {}, 0
	local function row(ok: boolean, text: string)
		table.insert(rows, { ok = ok, text = text })
		if ok then
			got += 1
		end
	end
	local m, n = A.MAIN_NEED[r], A.SECOND_NEED[r]
	row(s(ctx.stats, b.main) >= m, string.format("%s %d (you have %d)", A.NAMES[b.main], m, math.floor(s(ctx.stats, b.main))))
	row(s(ctx.stats, b.second) >= n, string.format("%s %d (you have %d)", A.NAMES[b.second], n, math.floor(s(ctx.stats, b.second))))
	if b.shapes then
		local words = {}
		for _, k in b.shapes do
			table.insert(words, SHAPE_WORD[k])
		end
		row(ctx.shape ~= nil and table.find(b.shapes, ctx.shape) ~= nil, "Hold " .. table.concat(words, " or "))
	elseif b.scales then
		local letter = ctx.letters and ctx.letters[b.scales]
		row(ctx.shape ~= nil and letter ~= nil and Scaling.LETTER[letter] >= Scaling.LETTER.C, "Hold a weapon that scales on " .. A.NAMES[b.scales] .. " (C or better)")
	else
		row(ctx.shape ~= nil, "Hold any weapon")
	end
	if #b.armour < 3 then
		row(ctx.armour ~= nil and table.find(b.armour, ctx.armour) ~= nil, "Wear " .. table.concat(b.armour, " or ") .. " armor")
	else
		row(ctx.armour ~= nil, "Wear any armor")
	end
	return got == #rows, rows, got / #rows
end
-- the build that is complete now, or nil. When two are: the one they picked, or the one this
-- Hunter leans to (its two stats come to the most)
function A.complete(class: string?, ctx: any, pick: string?): any
	local best, most = nil, -1
	for _, b in A.BUILDS do
		if b.class == class and A.checkBuild(b, ctx) then
			local n = s(ctx.stats, b.main) + s(ctx.stats, b.second)
			if b.id == pick then
				return b
			end
			if n > most then
				best, most = b, n
			end
		end
	end
	return best
end
local function pct(x: number): string
	return tostring(math.floor(x * 100 + 0.5)) .. "%"
end
local LIVE_WORD = {
	{ "dmg", "+%s damage" }, { "attack", "+%s to weapon blows" }, { "skill", "+%s move damage" }, { "crit", "+%s crit chance" }, { "critMult", "crits hit %s harder" },
	{ "execute", "+%s to foes under 30%% Health" }, { "far", "+%s from far away" }, { "stagger", "stuns and guard breaks %s stronger" }, { "status", "burns, slows and stuns last %s longer" },
	{ "curse", "marks %s stronger" }, { "haste", "blows %s quicker" }, { "cool", "moves back %s sooner" }, { "heal", "+%s healing" }, { "ally", "Hunters beside you +%s damage" },
	{ "hp", "+%s Health" }, { "guardPts", "%s more armor" }, { "reflect", "%s of a blow goes back" }, { "speed", "+%s pace" },
}
function A.buildText(b: any): string
	local bits = {}
	for _, row in LIVE_WORD do
		local v = b.live[row[1]]
		if v then
			table.insert(bits, string.format(row[2], pct(v)))
		end
	end
	if b.live.dodge then
		table.insert(bits, "+1 dodge")
	end
	return table.concat(bits, ", ")
end

function A.problems(): { string }
	local out = {}
	local per = {}
	for _, b in A.BUILDS do
		per[b.class] = (per[b.class] or 0) + 1
		if A.buildText(b) == "" or type(b.how) ~= "string" then
			table.insert(out, b.id .. " says nothing")
		end
	end
	for class in A.CLASS_MAIN do
		if (per[class] or 0) < 3 then
			table.insert(out, class .. " has fewer than three builds")
		end
	end
	return out
end

return A
