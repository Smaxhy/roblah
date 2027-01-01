--[[
	THE FORGE AND THE ECONOMY (BitLeveling, v0.20). ORIGINAL to this game.

	A weapon's stars can be raised at the Forge (★ to ★★, ★★ to ★★★) and it can be ENCHANTED
	(Hunter/Enchants: slots by stars, levels I to V). Everything here is DETERMINISTIC: pay the
	cost and get the result. No chance, no failure, no "protection" to buy, nothing for Robux.
	The cost is million won (the life's money) and MATERIALS out of Gates:
		Mana Crystals   life.mats.crystals         every Gate, every monster's crystal, chests
		Monster Cores   life.mats.cores[rank 1..6] the boss of a Gate of that rank (a walked
		                                           Gate's boss, a raid's boss room)
	A step on a grade-g weapon takes cores of grade g or better (the lowest are spent first).

	WHAT THINGS COST (Forge.ECONOMY; the test prints the table against income an hour):
		worth      a ★ weapon of each grade, E..S; ×3.5 at ★★, ×12 at ★★★, ×4 Shiny
		workshops  sell the plain weapons of grades E..C at ★ and ★★, at their worth; buy any
		           weapon back for 35% of it (and a quarter of what its enchants cost)
		market     players set the price; the market keeps a 10% fee from every sale (a sink)
		forging    ★→★★ and ★★→★★★, steeply by grade (×1.5 for a Shiny)
		enchanting by grade, and steeply by level (I 1, II 2, III 4, IV 9, V 20)
		removing   an enchant costs twice a level-I enchant of that grade (nothing comes back)

	A weapon's id carries its enchants ("w_<base>_<stars>[_s]+keen3"), so the life sim needs a
	gear def for every enchanted id: Forge.installGear(pack) gives pack.gear an __index that
	builds one on demand (a copy of the plain weapon's, with the enchants' clash effects added:
	Enchants.clash). Iterating pack.gear still sees only the plain weapons (the workshop list).

		Forge.ECONOMY, Forge.INCOME                the numbers
		Forge.mats(life) / gain / afford / take    materials
		Forge.upgrade(life, gearId)                -> newId | nil, why    (★ +1)
		Forge.addEnchant(life, gearId, key)        -> newId | nil, why    (a free slot, level I)
		Forge.raise(life, gearId, enchantId)       -> newId | nil, why    (+1 level)
		Forge.removeEnchant(life, gearId, enchantId) -> newId | nil, why
		Forge.view(life)                           what the Forge screen shows
		Forge.supplyView(life) / buySupply(life, "crystals", n | "core", 1, grade)
		                                           materials bought at the Forge (dear, capped a year)
		Forge.economyTable()                       cost of each step against income an hour
]]

local Weapons = require(script.Parent:WaitForChild("Weapons"))
local Enchants = require(script.Parent:WaitForChild("Enchants"))
-- (weapon levels: a weapon grows with use; its XP follows it through the Forge)
local WeaponLevels = require(script.Parent:WaitForChild("WeaponLevels"))
local Scaling = require(script.Parent:WaitForChild("Scaling")) :: any
local WeaponTraits = require(script.Parent:WaitForChild("WeaponTraits")) :: any
-- money in words (Engine/Money): "1.25 billion won" past a thousand million
local okMoney, Money = pcall(function()
	return require((script.Parent.Parent :: any):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
local function cash(n: number): string
	if okMoney and Money then
		return Money.say(n)
	end
	return tostring(math.floor(n)) .. " million won"
end

local Forge = {}
Forge.cash = cash
Forge.Enchants = Enchants
Forge.Levels = WeaponLevels

Forge.ECONOMY = {
	-- what a ★ weapon of each grade is worth (million won): the market's suggested price, and
	-- what a workshop asks for the plain ones it sells
	worth = { 3, 12, 45, 180, 800, 4000 },
	starWorth = { 1, 3.5, 12, 22, 38 },
	shinyWorth = 4,
	-- (buffs) a weapon's own buff (Hunter/WeaponBuffs): a named weapon's, or a ★★★ / Shiny one's
	-- family masterwork, puts this much on its worth
	buffWorth = { named = 1.3, masterwork = 1.15 },
	-- workshops sell the weapons marked for them (Weapons.list `price`, grades E..C) at ★ and ★★
	workshopStars = 2,
	-- (the shop's shelf) the rest come round a year at a time, one weapon of each class, grade and
	-- tier, at this much over their worth: every class at every grade and rarity, B..S included
	shelfMarkup = 1.25,
	shelfNamed = 1.4, -- (a named weapon on the shelf: dearer again)
	-- a workshop buys any weapon back for this much of its worth (and of its enchants' cost)
	sellBack = 0.35,
	enchantBack = 0.25,
	-- the Hunters' Market keeps this much of every sale (the seller gets the rest)
	marketFee = 0.10,
	-- (nobody pays more for a weapon than it takes to make one: Forge.leastCost) the most a shop ever
	-- takes off (Engine/Sim.priceFor), the most a forge does (Forge.discounted), and the least the
	-- city's people sell for at the Auction House, over what a thing is worth
	least = { shop = 0.35, forge = 0.5, city = 0.86 },
	-- forging stars: [grade] = { ★→★★, ★★→★★★ }
	-- (the first star, ★ to ★★, takes no cores: a new Hunter who has never met a boss can still
	-- forge one; and an E or D weapon's first star is cheap enough for a first hour in the city)
	forge = {
		money = { { 6, 35 }, { 15, 140 }, { 150, 520 }, { 600, 2100 }, { 2500, 9000 }, { 12000, 45000 } },
		crystals = { { 6, 25 }, { 10, 50 }, { 40, 100 }, { 80, 200 }, { 160, 400 }, { 320, 800 } },
		cores = { { 0, 2 }, { 0, 3 }, { 0, 4 }, { 0, 5 }, { 0, 6 }, { 0, 8 } },
		shiny = 1.5,
	},
	-- (supplies) the Forge sells materials too, dearer than a Gate gives them and only so many a
	-- year (a year of the life: AGE UP brings more): a crystal at a flat price, a core by its
	-- grade (half again what an hour of play at that rank earns a core: Forge.INCOME)
	supply = {
		crystal = 2,
		coreMarkup = 1.5,
		perYear = { crystals = 30, cores = 3 },
	},
	-- enchanting: money = base[grade] x level[lv]; crystals = crystals[grade] x crystalLevel[lv];
	-- cores (of the weapon's grade or better) = cores[lv] (levels I and II take none)
	enchant = {
		money = { 5, 20, 75, 300, 1250, 6000 },
		level = { 1, 2, 4, 9, 20 },
		crystals = { 3, 5, 8, 12, 18, 26 },
		crystalLevel = { 1, 2, 4, 8, 16 },
		cores = { 0, 0, 1, 2, 4 },
		remove = 2,
	},
}
local E = Forge.ECONOMY

-- WHERE MATERIALS COME FROM (the server and the life sim call Forge.gain with these)
Forge.GAIN = {
	-- a Gate's spoils in the life sim (Engine/HunterWorld.loot: a raid, a break, a cleared
	-- Gate): crystals by its rank, and a core of its rank from a boss room
	gate = { 3, 5, 8, 12, 18, 26 },
	-- one mana crystal picked up in the walked city (most of it sells; a shard is kept)
	pickup = { 1, 1, 2, 2, 3, 4 },
	-- a chest opened in a walked Gate (and every 3rd chest a core of the Gate's rank: luckyCore)
	chest = { 1, 2, 3, 4, 6, 8 },
	-- a walked Gate cleared: crystals, and its boss's core
	clear = { 5, 10, 15, 20, 30, 40 },
}

-- INCOME AN HOUR, BY RANK (million won), for the economy table: an hour of good play is taken
-- as half walking the city and half living the life. Read from the game's own pay tables:
--   crystal      server/HunterLive/init.luau CRYSTAL_PAY (40 picked up an hour)
--   chest        server/HunterLive/Dungeon.luau CHEST_PAY (3 Gates an hour, 4 chests + a boss hoard (x3) each)
--   event        server/HunterLive/Events.luau REWARD.money (2 city events an hour)
--   bounty       server/HunterLive/Progress.luau BOUNTY_PAY.money (2 bounties an hour, tier 2)
--   raid         BitLeveling/Events/Incidents.luau PAY, the middle of the range (4 raids an hour)
Forge.INCOME = {
	crystal = { 1, 2, 4, 9, 20, 60 },
	chest = { 1, 2, 4, 8, 16, 40 },
	event = { 2, 5, 12, 28, 65, 170 },
	bounty = { 1, 3, 8, 20, 50, 140 },
	raid = { 2, 6, 20, 80, 400, 5000 },
	per = { crystals = 40, gates = 3, chests = 7, events = 2, bounties = 2, bountyTier = 2, raids = 4 },
}

local function round(x: number): number
	return math.max(1, math.floor(x + 0.5))
end

-- ── income ──────────────────────────────────────────────────────────────────
function Forge.incomePerHour(rank: number): (number, number, number)
	local I, n = Forge.INCOME, Forge.INCOME.per
	local live = n.crystals * I.crystal[rank] + n.gates * n.chests * I.chest[rank] + n.events * I.event[rank] + n.bounties * n.bountyTier * I.bounty[rank]
	local sim = n.raids * I.raid[rank]
	return math.floor(live / 2 + sim / 2 + 0.5), live, sim
end
-- materials an hour of the same play: crystals, and cores of your rank
function Forge.matsPerHour(rank: number): (number, number)
	local n = Forge.INCOME.per
	local live = n.crystals * Forge.GAIN.pickup[rank] + n.gates * (4 * Forge.GAIN.chest[rank] + Forge.GAIN.clear[rank])
	local sim = n.raids * Forge.GAIN.gate[rank]
	return math.floor(live / 2 + sim / 2 + 0.5), math.floor((n.gates + n.raids) / 2 + 0.5)
end

-- ── worth and prices ────────────────────────────────────────────────────────
-- what a plain weapon is worth
function Forge.plainWorth(base: string, stars: number, shiny: boolean?): number
	local w = Weapons.byId[base]
	if not w then
		return 0
	end
	-- (buffs) a weapon with a buff of its own is worth more: a named one most, a masterwork's less
	local buff = Weapons.buffOf(base, stars, shiny)
	local bw = if not buff then 1 elseif w.buff then E.buffWorth.named else E.buffWorth.masterwork
	return round(E.worth[w.grade] * E.starWorth[stars] * (if shiny then E.shinyWorth else 1) * bw)
end
-- the money every level of an enchant cost, together
function Forge.enchantSpent(grade: number, lv: number): number
	local n = 0
	for l = 1, lv do
		n += E.enchant.money[grade] * E.enchant.level[l]
	end
	return n
end
-- what a weapon is worth, enchants and all (the market's suggested price)
function Forge.worth(gearId: string): number
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return 0
	end
	local g = Weapons.byId[base].grade
	local n = Forge.plainWorth(base, stars :: number, shiny)
	for _, e in list or {} do
		n += Forge.enchantSpent(g, e.lv) * 0.6
	end
	return round(n)
end
-- what a workshop pays for it
function Forge.sellValue(gearId: string): number
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return 0
	end
	local g = Weapons.byId[base].grade
	local n = math.min(Forge.plainWorth(base, stars :: number, shiny) * E.sellBack, Forge.leastCost(base, stars :: number, shiny == true) * 0.95)
	for _, e in list or {} do
		n += Forge.enchantSpent(g, e.lv) * E.enchantBack
	end
	return round(n)
end
-- what a workshop asks for a plain weapon (nil: workshops don't sell it)
function Forge.workshopPrice(base: string, stars: number, shiny: boolean?): number?
	local w = Weapons.byId[base]
	if not w or not w.price or shiny or stars > E.workshopStars or w.grade > 3 then
		return nil
	end
	return Forge.plainWorth(base, stars, false)
end
-- the market's cut of a sale, and what the seller gets
function Forge.marketCut(price: number): (number, number)
	local fee = math.floor(price * E.marketFee + 0.5)
	return fee, price - fee
end

-- ── costs ───────────────────────────────────────────────────────────────────
-- a cost: { money, crystals, cores, coreGrade }
function Forge.forgeCost(base: string, stars: number, shiny: boolean?): any?
	local w = Weapons.byId[base]
	if not w or stars < 1 or stars >= 5 or stars%1~=0 then
		return nil
	end
	local g = w.grade
	local rate=({1,1,2.2,4})[stars]
	local k = (if shiny then E.forge.shiny else 1)*rate
	stars=math.min(stars,2)
	return {
		money = round(E.forge.money[g][stars] * k),
		crystals = round(E.forge.crystals[g][stars] * k),
		cores = math.ceil(E.forge.cores[g][stars]*rate),
		coreGrade = g,
	}
end
-- THE LEAST A WEAPON CAN COST anybody who goes about it cleverly: bought with every discount there
-- is, or the star below it and the forge at half its money, the materials at their cheapest. A Shiny
-- one forged up was worth so much more than that, that a rich smith could sell it back and do it
-- again: whoever buys weapons (a workshop, SELL NOW, the city's people) stays under this
local leastOf: { [string]: number } = {}
function Forge.leastCost(base: string, stars: number, shiny: boolean?): number
	local key = base .. ":" .. stars .. (if shiny then "s" else "")
	local had = leastOf[key]
	if had then
		return had
	end
	local L = E.least
	local n = Forge.plainWorth(base, stars, shiny) * L.city
	for _, price in { Forge.workshopPrice(base, stars, shiny) or 0, Forge.shelfPrice(base, stars, shiny) or 0 } do
		if price > 0 then
			n = math.min(n, price * (1 - L.shop))
		end
	end
	local c = if stars > 1 then Forge.forgeCost(base, stars - 1, shiny) else nil
	if c then
		-- (a core at what an hour of that rank's play makes it worth: AuctionHouse/Items.unitWorth)
		local _, coresH = Forge.matsPerHour(c.coreGrade)
		local core = round(Forge.incomePerHour(c.coreGrade) / math.max(1, coresH))
		n = math.min(n, Forge.leastCost(base, stars - 1, shiny) + c.money * (1 - L.forge) + (c.crystals * E.supply.crystal + c.cores * core) * L.city)
	end
	n = math.max(1, math.floor(n))
	leastOf[key] = n
	return n
end
-- reaching level lv of an enchant (from lv - 1) on a weapon of this grade
-- (id: a great one is dearer: Enchants.GREAT_COST)
function Forge.enchantCost(grade: number, lv: number, id: string?): any?
	if lv < 1 or lv > Enchants.MAX_LEVEL then
		return nil
	end
	local def = id and Enchants.byId[id]
	local more = if def and def.great then Enchants.GREAT_COST else { money = 1, crystals = 1, cores = 0 }
	return {
		money = round(E.enchant.money[grade] * E.enchant.level[lv] * more.money),
		crystals = round(E.enchant.crystals[grade] * E.enchant.crystalLevel[lv] * more.crystals),
		cores = E.enchant.cores[lv] + more.cores,
		coreGrade = grade,
	}
end
function Forge.removeCost(grade: number): any
	return { money = round(E.enchant.money[grade] * E.enchant.remove), crystals = E.enchant.crystals[grade], cores = 0, coreGrade = grade }
end

-- ── materials ───────────────────────────────────────────────────────────────
Forge.MATERIALS = {
	crystals = { name = "Mana Crystals", one = "mana crystal", desc = "Shards of the crystals monsters carry. Every Gate has them." },
	admin = { name = "Admin Core Shards", one = "Admin Core Shard", desc = "From the core of THE SYSTEM. When crystals or cores are short for a step at the Forge, one shard is all of them." },
	cores = { name = "Monster Cores", one = "monster core", desc = "The core of a Gate's boss, graded by the Gate. A step on a weapon takes cores of its grade or better." },
}
function Forge.mats(life: any): any
	local m = life.mats
	if type(m) ~= "table" then
		m = { crystals = 0, cores = { 0, 0, 0, 0, 0, 0 } }
		life.mats = m
	end
	m.crystals = math.max(0, math.floor(tonumber(m.crystals) or 0))
	m.admin = if m.admin then math.max(0, math.floor(tonumber(m.admin) or 0)) else nil
	if type(m.cores) ~= "table" then
		m.cores = { 0, 0, 0, 0, 0, 0 }
	end
	for r = 1, 6 do
		m.cores[r] = math.max(0, math.floor(tonumber(m.cores[r]) or 0))
	end
	return m
end
-- add materials: crystals, and `cores` cores of rank `rank`
function Forge.gain(life: any, crystals: number?, rank: number?, cores: number?)
	local m = Forge.mats(life)
	m.crystals += math.max(0, math.floor(crystals or 0))
	if rank and cores and cores > 0 then
		local r = math.clamp(math.floor(rank), 1, 6)
		m.cores[r] += math.floor(cores)
	end
end
-- (cores more often) a Gate that isn't a boss room still leaves a core now and then: the
-- `every`-th time of its kind ("gate": a raid's spoils without a boss, every 2nd; "chest": a chest
-- opened in a walked Gate, every 3rd). A count, not dice: it never changes the life's own rolls.
Forge.CORE_EVERY = { gate = 2, chest = 3 }
function Forge.luckyCore(life: any, kind: string): boolean
	local m = Forge.mats(life)
	local every = Forge.CORE_EVERY[kind] or 3
	local steps = type(m.coreSteps) == "table" and m.coreSteps or {}
	m.coreSteps = steps
	steps[kind] = (tonumber(steps[kind]) or 0) + 1
	if steps[kind] >= every then
		steps[kind] = 0
		return true
	end
	return false
end
-- the cores of grade g or better a life has
function Forge.coresFrom(life: any, g: number): number
	local m = Forge.mats(life)
	local n = 0
	for r = math.clamp(g, 1, 6), 6 do
		n += m.cores[r]
	end
	return n
end
-- ADMIN CORE SHARDS (what THE SYSTEM leaves: HunterLive/Beneath/Prize). Whenever crystals or cores are short for a
-- step, one shard is all of them. It is never used while you have the rest. (true: this cost would take one)
function Forge.byShard(life: any, cost: any): boolean
	local m = Forge.mats(life)
	local short = m.crystals < (cost.crystals or 0) or ((cost.cores or 0) > 0 and Forge.coresFrom(life, cost.coreGrade) < cost.cores)
	return short and (m.admin or 0) >= 1
end
-- can this life pay it? (and what's short, in words)
function Forge.afford(life: any, cost: any): (boolean, string?)
	if (life.money or 0) < cost.money then
		return false, string.format("You need %s (you have %s). Gates, bounties and city events pay.", cash(cost.money), cash(math.floor(life.money or 0)))
	end
	if Forge.byShard(life, cost) then
		return true, nil
	end
	local m = Forge.mats(life)
	if m.crystals < cost.crystals then
		return false, string.format("You need %d mana crystals (you have %d). Pick them up in the city and in Gates, or buy some on the BUY tab.", cost.crystals, m.crystals)
	end
	if (cost.cores or 0) > 0 and Forge.coresFrom(life, cost.coreGrade) < cost.cores then
		return false, string.format("You need %d %s-rank monster cores or better (you have %d). A Gate's boss and its chests carry them, or buy one on the BUY tab.", cost.cores, Weapons.GRADES[cost.coreGrade], Forge.coresFrom(life, cost.coreGrade))
	end
	return true, nil
end
-- take it (the lowest cores that will do go first)
function Forge.take(life: any, cost: any)
	local m = Forge.mats(life)
	if Forge.byShard(life, cost) then
		life.money -= cost.money
		m.admin -= 1
		return
	end
	life.money -= cost.money
	m.crystals -= cost.crystals
	local need = cost.cores or 0
	for r = math.clamp(cost.coreGrade or 1, 1, 6), 6 do
		local use = math.min(need, m.cores[r])
		m.cores[r] -= use
		need -= use
	end
end

-- ── supplies: materials bought at the Forge (dear, and only so many a year) ──
-- what a core of grade g costs at the Forge
function Forge.corePrice(g: number): number
	g = math.clamp(math.floor(g), 1, 6)
	local _, coresH = Forge.matsPerHour(g)
	return round(Forge.incomePerHour(g) / math.max(1, coresH) * E.supply.coreMarkup)
end
-- this year's purchases (a new year, a fresh count)
local function supplyBook(life: any): any
	local b = life.forgeSupply
	if type(b) ~= "table" or b.age ~= (life.age or 0) then
		b = { age = life.age or 0, crystals = 0, cores = 0 }
		life.forgeSupply = b
	end
	return b
end
-- what the Forge's supply shelf shows: prices, what's left this year, and whether each can be bought
function Forge.supplyView(life: any): any
	local b = supplyBook(life)
	local cap = E.supply.perYear
	local out = {
		crystal = E.supply.crystal,
		crystalsLeft = math.max(0, cap.crystals - b.crystals),
		coresLeft = math.max(0, cap.cores - b.cores),
		perYear = { crystals = cap.crystals, cores = cap.cores },
		cores = {},
	}
	for g = 1, 6 do
		table.insert(out.cores, { grade = Weapons.GRADES[g], gradeN = g, price = Forge.corePrice(g) })
	end
	return out
end
-- why a purchase can't be made (nil when it can): kind "crystals" (n of them) or "core" (grade g)
function Forge.supplyWhy(life: any, kind: string, n: number, g: number?): string?
	local b = supplyBook(life)
	local cap = E.supply.perYear
	if kind == "crystals" then
		local left = cap.crystals - b.crystals
		if left <= 0 then
			return "The Forge has sold you all its crystals this year (" .. cap.crystals .. "). AGE UP for more, or find them in Gates."
		elseif n > left then
			return "Only " .. left .. " crystals left for you this year."
		end
		local price = E.supply.crystal * n
		if (life.money or 0) < price then
			return "You need " .. cash(price) .. " (you have " .. cash(math.floor(life.money or 0)) .. "). Gates, bounties and city events pay."
		end
		return nil
	elseif kind == "core" then
		if b.cores >= cap.cores then
			return "The Forge has sold you all its cores this year (" .. cap.cores .. "). AGE UP for more, or beat a Gate's boss."
		end
		local price = Forge.corePrice(g or 1)
		if (life.money or 0) < price then
			return "You need " .. cash(price) .. " (you have " .. cash(math.floor(life.money or 0)) .. "). Gates, bounties and city events pay."
		end
		return nil
	end
	return "The Forge doesn't sell that."
end
-- buy materials: ("crystals", n) or ("core", 1, grade) -> a line saying what was bought | nil, why
function Forge.buySupply(life: any, kind: any, n: any, g: any): (string?, string?)
	if type(life) ~= "table" or not life.alive then
		return nil, "This life is over."
	end
	if kind ~= "crystals" and kind ~= "core" then
		return nil, "The Forge doesn't sell that."
	end
	n = math.clamp(math.floor(tonumber(n) or 1), 1, 100)
	g = math.clamp(math.floor(tonumber(g) or 1), 1, 6)
	if kind == "core" then
		n = 1
	end
	local why = Forge.supplyWhy(life, kind, n, g)
	if why then
		return nil, why
	end
	local b = supplyBook(life)
	if kind == "crystals" then
		local price = E.supply.crystal * n
		life.money -= price
		b.crystals += n
		Forge.gain(life, n)
		return string.format("You bought %d mana crystal%s for %s.", n, if n == 1 then "" else "s", cash(price)), nil
	end
	local price = Forge.corePrice(g)
	life.money -= price
	b.cores += 1
	Forge.gain(life, 0, g, 1)
	return string.format("You bought %s %s-rank monster core for %s.", if g == 1 or g >= 5 then "an" else "a", Weapons.GRADES[g], cash(price)), nil
end

-- a number with thousands commas
function Forge.num(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
-- a cost in words: "1.25 billion won, 36 mana crystals, 2 A-rank cores"
function Forge.costText(cost: any?): string
	if not cost then
		return ""
	end
	local bits = { cash(cost.money), cost.crystals .. " mana crystals" }
	if (cost.cores or 0) > 0 then
		table.insert(bits, cost.cores .. " " .. Weapons.GRADES[cost.coreGrade] .. "-rank core" .. (if cost.cores == 1 then "" else "s"))
	end
	return table.concat(bits, ", ")
end

-- ── the weapons a life owns ─────────────────────────────────────────────────
-- where a weapon is: "hand", or its place in the stash
function Forge.find(life: any, gearId: string): (string?, number?)
	if life.gear and life.gear.weapon == gearId then
		return "hand", nil
	end
	local at = life.stash and table.find(life.stash, gearId)
	if at then
		return "stash", at
	end
	return nil, nil
end
-- the weapon becomes another (same place)
function Forge.replace(life: any, old: string, new: string): boolean
	local where, at = Forge.find(life, old)
	if where == "hand" then
		life.gear.weapon = new
		-- (an identical one in the stash would be two of one id: the stash keeps it as it is)
		WeaponLevels.move(life, old, new)
		return true
	elseif where == "stash" then
		if table.find(life.stash, new) then
			return false
		end
		life.stash[at :: number] = new
		WeaponLevels.move(life, old, new)
		return true
	end
	return false
end

-- THE SYSTEM's WEAPONS COME FINISHED (Hunter/Measure/Arms): at their last level (Hunter/WeaponLevels), with every slot of
-- the day filled. This is that id; and a life that got its own before that was so has it put right, once
local Arms = require(script.Parent:WaitForChild("Measure"):WaitForChild("Arms")) :: any
function Forge.finished(base: string, stars: number, shiny: boolean?): string
	local list = {}
	for i = 1, math.min(#Arms.ENCHANTS, Enchants.slots(stars, shiny)) do
		list[i] = table.clone(Arms.ENCHANTS[i])
	end
	return Weapons.gearId(base, stars, shiny, list)
end
function Forge.finish(life: any)
	if type(life) ~= "table" or type(life.flags) ~= "table" or life.flags.armFinished then
		return
	end
	local mine = { type(life.gear) == "table" and life.gear.weapon or nil }
	for _, id in life.stash or {} do
		table.insert(mine, id)
	end
	for _, id in mine do
		if Weapons.isOver(id) then
			local base, stars, shiny, list = Weapons.parse(id)
			life.flags.armFinished = true
			if #(list or {}) == 0 then -- (what somebody chose for it themselves stays)
				Forge.replace(life, id, Forge.finished(base :: string, stars :: number, shiny))
			end
		end
	end
end

local function owned(life: any, gearId: any): (string?, number?, boolean?, { any }?, string?)
	if type(life) ~= "table" or not life.alive then
		return nil, nil, nil, nil, "This life is over."
	end
	if type(gearId) ~= "string" then
		return nil, nil, nil, nil, "That isn't a weapon."
	end
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return nil, nil, nil, nil, "That isn't a weapon."
	end
	if not Forge.find(life, gearId) then
		return nil, nil, nil, nil, "You don't have that weapon."
	end
	return base, stars, shiny, list, nil
end
-- (a workshop of your own, a gear shop: Games/BitLeveling/Assets) a share off the money a
-- step costs. Forge.discountOf is set by the server (server/HunterEstate): (life) -> 0..0.5
Forge.discountOf = nil :: ((any) -> number)?
function Forge.discounted(life: any, cost: any?): any?
	local d = if Forge.discountOf then Forge.discountOf(life) else 0
	if not cost or d <= 0 then
		return cost
	end
	local c = table.clone(cost)
	c.money = math.max(1, math.floor(c.money * (1 - math.min(0.5, d)) + 0.5))
	return c
end
local function commit(life: any, old: string, new: string, cost: any): (string?, string?)
	cost = Forge.discounted(life, cost)
	local ok, why = Forge.afford(life, cost)
	if not ok then
		return nil, why
	end
	if old ~= new and table.find(life.stash or {}, new) and not (life.gear and life.gear.weapon == old) then
		return nil, "You already have that weapon in your stash."
	end
	Forge.take(life, cost)
	Forge.replace(life, old, new)
	return new, nil
end

-- ★ +1 (enchants stay; the new star brings a new slot)
function Forge.upgrade(life: any, gearId: any): (string?, string?)
	local base, stars, shiny, list, why = owned(life, gearId)
	if not base then
		return nil, why
	end
	local cost = Forge.forgeCost(base :: string, stars :: number, shiny)
	if not cost then
		return nil, "This weapon has all five stars."
	end
	return commit(life, gearId, Weapons.gearId(base :: string, (stars :: number) + 1, shiny, list), cost)
end
-- an enchant at level I in a free slot. key: "keen", "infuse_fire", "bane_beasts"
function Forge.addEnchant(life: any, gearId: any, key: any, replaceId: any?): (string?, string?)
	local base, stars, shiny, list, why = owned(life, gearId)
	if not base then
		return nil, why
	end
	if type(key) ~= "string" then
		return nil, "That isn't an enchant."
	end
	local id, param = string.match(key, "^(%a+)_([%a_]+)$")
	local e = { id = id or key, param = param, lv = 1 }
	if not Enchants.valid(e) then
		return nil, "That isn't an enchant."
	end
	if replaceId~=nil then
        local keep={}
        for _,old in list :: { any } do
            if old.id==replaceId then
                if Enchants.key(old)==key then return nil,"Choose a different enchant." end
                e.lv=old.lv
            else table.insert(keep,old) end
        end
        if #keep==#(list :: { any }) then return nil,"That enchant is no longer on this weapon." end
        list=keep
    end
    for _, have in list :: { any } do
		if have.id == e.id then
			return nil, "It already has " .. Enchants.byId[e.id].name .. ". Raise it, or take it off first."
		end
	end
	if Enchants.byId[e.id].great then
		local other = Enchants.great(list)
		if other then
			return nil, "One great enchant a weapon. It carries " .. Enchants.byId[other.id].name .. ": swap that one."
		end
	end
	if #(list :: { any }) >= Enchants.slots(stars, shiny) then
		return nil, "No free slot: forge another star, or take an enchant off."
	end
	local new = table.clone(list :: { any })
	table.insert(new, e)
	return commit(life, gearId, Weapons.gearId(base :: string, stars :: number, shiny, new), Forge.enchantCost(Weapons.byId[base].grade, 1, e.id))
end
-- an enchant +1 level (by its id: "keen", "infuse", "bane")
function Forge.raise(life: any, gearId: any, enchantId: any): (string?, string?)
	local base, stars, shiny, list, why = owned(life, gearId)
	if not base then
		return nil, why
	end
	local new = {}
	local cost = nil
	for _, e in list :: { any } do
		local c = table.clone(e)
		if c.id == enchantId then
			if c.lv >= Enchants.MAX_LEVEL then
				return nil, Enchants.name(c) .. " is as strong as an enchant gets."
			end
			c.lv += 1
			cost = Forge.enchantCost(Weapons.byId[base].grade, c.lv, c.id)
		end
		table.insert(new, c)
	end
	if not cost then
		return nil, "It doesn't have that enchant."
	end
	return commit(life, gearId, Weapons.gearId(base :: string, stars :: number, shiny, new), cost)
end
-- an enchant off (it costs; nothing comes back)
function Forge.removeEnchant(life: any, gearId: any, enchantId: any): (string?, string?)
	local base, stars, shiny, list, why = owned(life, gearId)
	if not base then
		return nil, why
	end
	local new, found = {}, false
	for _, e in list :: { any } do
		if e.id == enchantId then
			found = true
		else
			table.insert(new, e)
		end
	end
	if not found then
		return nil, "It doesn't have that enchant."
	end
	return commit(life, gearId, Weapons.gearId(base :: string, stars :: number, shiny, new), Forge.removeCost(Weapons.byId[base].grade))
end

-- ── what a weapon does, in numbers (the before and after on the Forge screen) ──
-- level: what its level adds (WeaponLevels.mult - 1)
function Forge.stats(gearId: string, level: number?): any?
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return nil
	end
	local w = Weapons.byId[base]
	local fam = Weapons.FAMILIES[w.family]
	local power = Weapons.power(base, stars :: number, shiny)
	local live = Enchants.live(list)
	local def = Enchants.clash({ clash = {}, heads = if shiny then Weapons.SHINY.heads else 0 }, list, fam.stat)
	local attack = math.floor(power + 0.5) + ((def.clash[fam.stat] or {}).base or 0)
	return {
		-- (the number a weapon shows, growing with everything done to it: Hunter/Scaling.rating)
		power = Scaling.rating(power, level, live.dmg - 1),
		raw = power,
		damage = math.floor(Scaling.gearGroup({ rank = 6, power = power, level = level, enchant = live.dmg - 1, over = w.over ~= nil }) * 100 + 0.5),
		attack = attack,
		stat = Weapons.STAT_NAMES[fam.stat] or fam.stat,
		hit = def.heads or 0,
		tough = math.floor((1 - (def.toughness or 1)) * 100 + 0.5),
		speed = math.floor((1 - live.haste) * 100 + 0.5),
		slots = Enchants.slots(stars, shiny),
		used = #(list :: { any }),
		element = Weapons.elementFor(base, list),
		worth = Forge.worth(gearId),
	}
end

-- ── the gear defs of enchanted weapons ──────────────────────────────────────
local function deep(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deep(v)
	end
	return out
end
function Forge.gearDef(plainDef: any, gearId: string): any?
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base or not list or #list == 0 then
		return nil
	end
	local w = Weapons.byId[base]
	local fam = Weapons.FAMILIES[w.family]
	local def = deep(plainDef)
	def.id = gearId
	def.name = Weapons.label(base, stars :: number, shiny, list)
	def.price = 0
	def.unique = true
	-- (an enchanted weapon is never on the shop's shelf)
	def.shelf = nil
	def.shelfPrice = nil
	def.value = Forge.sellValue(gearId)
	def.enchanted = true
	Enchants.clash(def, list, fam.stat)
	local lines = {}
	for _, e in Enchants.sorted(list) do
		table.insert(lines, Enchants.name(e) .. ": " .. Enchants.describe(e))
	end
	def.effect = (def.effect or "") .. " Enchanted: " .. table.concat(lines, "; ") .. "."
	def.weapon = def.weapon or {}
	def.weapon.enchants = deep(list)
	def.weapon.element = Weapons.elementFor(base, list)
	return def
end
-- give the pack's gear table its enchanted weapons, on demand
function Forge.installGear(pack: any)
	local gear = pack and pack.gear
	if type(gear) ~= "table" or getmetatable(gear) ~= nil then
		return
	end
	local made: { [string]: any } = {}
	setmetatable(gear, {
		__index = function(t: any, key: any): any
			if type(key) ~= "string" or string.sub(key, 1, 2) ~= "w_" or not string.find(key, "+", 1, true) then
				return nil
			end
			local have = made[key]
			if have ~= nil then
				return have or nil
			end
			local plain = Weapons.split(key)
			local pdef = rawget(t, plain)
			local def = if pdef then Forge.gearDef(pdef, key) else nil
			made[key] = def or false
			return def
		end,
	})
end

-- ── the shop's shelf ──────────────────────────────────────────────────────
-- What a workshop doesn't always sell comes round on a shelf, a year at a time: for each class,
-- grade and tier, one weapon (the same all year for a life, another the next). A tier is the
-- stars and the shine: "3" (★★★), "s1" (Shiny ★), and for B..S also "1", "2" and "s3". A named
-- weapon (every A and S one is) comes round at a dearer markup; the Journal's uniques never do:
-- those are earned, not bought.
Forge.SHELF_TIERS = { low = { "3", "s1" }, high = { "1", "2", "3", "s1", "s3" } }
local function tierOf(stars: number, shiny: boolean?): string
	return (if shiny then "s" else "") .. tostring(stars)
end
local function shelfKey(w: any, stars: number, shiny: boolean?): string?
	if w.unique or w.place then
		return nil -- (one of a kind, or kept by one kind of place)
	end
	local tier = tierOf(stars, shiny)
	if not table.find(if w.grade >= 4 then Forge.SHELF_TIERS.high else Forge.SHELF_TIERS.low, tier) then
		return nil
	end
	return w.class .. ":" .. w.grade .. ":" .. tier
end
local pools: { [string]: { string } }? = nil
local function shelfPools(): { [string]: { string } }
	if pools then
		return pools
	end
	local out: { [string]: { string } } = {}
	for _, w in Weapons.list do
		for _, t in Forge.SHELF_TIERS.high do
			local shiny = string.sub(t, 1, 1) == "s"
			local stars = tonumber(if shiny then string.sub(t, 2) else t) :: number
			local key = shelfKey(w, stars, shiny)
			if key then
				out[key] = out[key] or {}
				table.insert(out[key], w.id)
			end
		end
	end
	pools = out
	return out
end
Forge.shelfPools = shelfPools
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
-- this year's shelf for a life: { [shelf key] = weapon base }
local cache = { at = "", picks = {} :: { [string]: string } }
function Forge.shelfFor(life: any): { [string]: string }
	local at = tostring(life and life.id or life and life.seed or "?") .. ":" .. tostring(life and life.age or 0)
	if cache.at == at then
		return cache.picks
	end
	local picks = {}
	for key, list in shelfPools() do
		picks[key] = list[(hash(at .. ":" .. key) % #list) + 1]
	end
	cache.at, cache.picks = at, picks
	return picks
end
-- is this weapon on the life's shelf this year? (pack.gearShelf: Engine/View and Sim:buyGear)
function Forge.onShelf(life: any, _id: string, def: any): boolean
	local wpn = def and def.weapon
	if not wpn or type(def.shelf) ~= "string" then
		return false
	end
	return Forge.shelfFor(life)[def.shelf] == wpn.base
end
-- what the shelf asks for it
function Forge.shelfPrice(base: string, stars: number, shiny: boolean?): number?
	local w = Weapons.byId[base]
	if not w or not shelfKey(w, stars, shiny) then
		return nil
	end
	return math.max(1, round(Forge.plainWorth(base, stars, shiny) * E.shelfMarkup * (if w.buff then E.shelfNamed else 1)))
end

-- the plain weapons' prices and values (Games/BitLeveling/Gear.luau calls this on gearList):
-- a workshop's own stock has a price; the rest are `unique` (not always for sale), and those that
-- come round on the shelf carry their shelf key and shelf price
function Forge.priceGear(items: { any })
	for _, item in items do
		local wpn = item.weapon
		if wpn and wpn.base then
			local p = Forge.workshopPrice(wpn.base, wpn.stars, wpn.shiny)
			item.price = p or 0
			item.unique = p == nil
			item.value = Forge.sellValue(item.id)
			if p == nil then
				local w = Weapons.byId[wpn.base]
				local key = w and shelfKey(w, wpn.stars, wpn.shiny)
				if key then
					item.shelf = key
					item.shelfPrice = Forge.shelfPrice(wpn.base, wpn.stars, wpn.shiny)
				end
			end
		end
	end
end

-- ── the Forge screen ────────────────────────────────────────────────────────
local function enchantView(e: any): any
	local c = Enchants.color(e)
	return { key = Enchants.key(e), id = e.id, param = e.param, lv = e.lv, name = Enchants.name(e), desc = Enchants.describe(e), color = c }
end
-- every enchant a weapon could take (the param ones once per element / group)
function Forge.catalog(): { any }
	local out = {}
	for _, def in Enchants.LIST do
		if def.param == "element" then
			for _, el in Enchants.ELEMENTS do
				table.insert(out, enchantView({ id = def.id, param = el, lv = 1 }))
			end
		elseif def.param == "bane" then
			for _, g in Enchants.BANE_ORDER do
				table.insert(out, enchantView({ id = def.id, param = g, lv = 1 }))
			end
		else
			table.insert(out, enchantView({ id = def.id, lv = 1 }))
		end
	end
	return out
end

function Forge.weaponView(life: any, gearId: string, equipped: boolean): any?
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return nil
	end
	local w = Weapons.byId[base]
	local g = w.grade
	local grown = WeaponLevels.mult(life, gearId) - 1
	local stats = Forge.stats(gearId, grown)
	local v: any = {
		gear = gearId,
		name = Weapons.label(base, stars :: number, shiny),
		baseName = w.name,
		base = base,
		stars = stars,
		shiny = shiny,
		grade = Weapons.gradeWord(w),
		gradeN = g,
		family = Weapons.FAMILIES[w.family].name,
		class = w.class,
		element = stats.element,
		equipped = equipped,
		stats = stats,
		slots = stats.slots,
		enchants = {},
	}
	-- (buffs) its own buff, and the one a step of stars would bring (a ★★ forged to ★★★ gains its
	-- family's masterwork)
	local buff = Weapons.buffOf(base, stars, shiny)
	if buff then
		v.buff = { id = buff.id, name = buff.name, text = buff.text, kind = buff.kind }
	end
	for _, e in Enchants.sorted(list) do
		local ev = enchantView(e)
		if e.lv < Enchants.MAX_LEVEL then
			local up = table.clone(list :: { any })
			for i, x in up do
				if x.id == e.id then
					up[i] = { id = x.id, param = x.param, lv = x.lv + 1 }
				end
			end
			local nxt = { id = e.id, param = e.param, lv = e.lv + 1 }
			ev.nextName = Enchants.name(nxt)
			ev.nextDesc = Enchants.describe(nxt)
			ev.raise = Forge.discounted(life, Forge.enchantCost(g, e.lv + 1, e.id))
			ev.raiseOk, ev.raiseWhy = Forge.afford(life, ev.raise)
			ev.raiseStats = Forge.stats(Weapons.gearId(base, stars :: number, shiny, up), grown)
		end
		ev.remove = Forge.discounted(life, Forge.removeCost(g))
		ev.removeOk, ev.removeWhy = Forge.afford(life, ev.remove)
		table.insert(v.enchants, ev)
	end
	local fc = Forge.discounted(life, Forge.forgeCost(base, stars :: number, shiny))
	if fc then
		v.forge = fc
		v.forgeOk, v.forgeWhy = Forge.afford(life, fc)
		v.forgeStats = Forge.stats(Weapons.gearId(base, (stars :: number) + 1, shiny, list), grown)
		local nextBuff = Weapons.buffOf(base, (stars :: number) + 1, shiny)
		if nextBuff and not buff then
			v.forgeBuff = { id = nextBuff.id, name = nextBuff.name, text = nextBuff.text, kind = nextBuff.kind }
		end
	end
	if stats.slots > 0 then
		v.add = Forge.discounted(life, Forge.enchantCost(g, 1))
		v.addOk, v.addWhy = Forge.afford(life, v.add)
		-- (a great one: dearer; and one a weapon)
		v.addGreat = Forge.discounted(life, Forge.enchantCost(g, 1, "redtithe"))
		v.addGreatOk, v.addGreatWhy = Forge.afford(life, v.addGreat)
		local big = Enchants.great(list)
		v.great = big and big.id or nil
	end
	-- (the pairs its enchants make together)
	v.pairs = {}
	for _, p in Enchants.pairs(list) do
		table.insert(v.pairs, { id = p.id, name = p.name, line = p.line })
	end
	-- (weapon levels) how far it has grown with use
	v.level = WeaponLevels.view(life, gearId)
	-- (what it does in these hands, its stat steps and its passive: server/HunterLive/Power.compare)
	if Forge.inHands then
		local ok, hands = pcall(Forge.inHands, life, gearId)
		v.hands = ok and hands or nil
	end
	v.passive = v.hands and v.hands.passive or WeaponTraits.view(base, 1)
	return v
end

Forge.blueprints={
    {base="crystal_longsword",name="Crystal Longsword",frames=3,lenses=1},
    {base="thunderwood_wand",name="Thunderwood Wand",frames=1,lenses=3},
    {base="talon_karambits",name="Talon Karambits",frames=2,lenses=2},
    {base="ember_buckler",name="Ember Buckler",frames=4,lenses=0},
    {base="composite_bow",name="Composite Bow",frames=2,lenses=2},
    {base="silver_thurible",name="Silver Thurible",frames=1,lenses=3},
    {base="deep_gate_staff",name="Staff of the Deep Gate",frames=4,lenses=9,elite=true},
    {base="twin_comets",name="Twin Comets",frames=8,lenses=5,elite=true},
    {base="last_line_aegis",name="Aegis of the Last Line",frames=10,lenses=3,elite=true},
}

-- Inscription ranks are learned for the equipped armour design for this life.
local wards={
	{"shell","Iron lining","2% less monster damage per rank"},
	{"last","Last stand","4% less monster damage per rank below 35% health"},
	{"ward","Titan seal","3% less boss damage per rank"},
	{"brace","Brace","4% less damage per rank while guarding against monsters"},
	{"light","Light weave","2% faster normal attacks per rank"},
	{"eye","Scout lens","1% more critical chance per rank"},
}
function Forge.ward(life,key)
	local id=life and life.gear and life.gear.armor
	if type(id)~="string" then return 0 end
	return math.clamp(tonumber(life.flags["lining_"..id.."_"..key]) or 0,0,5)
end
function Forge.armorStars(life)
    local ranks=0
    for _,w in wards do ranks+=Forge.ward(life,w[1]) end
    return math.min(5,1+math.floor(ranks/6))
end
function Forge.armorView(life,gear)
	local id=life.gear and life.gear.armor
	local item=id and gear[id]
	if not item or item.slot~="armor" then return nil end
	local out={id=id,name=item.name,stars=Forge.armorStars(life),rows={}}
	for _,w in wards do
		local level=Forge.ward(life,w[1])
		local row:any={key=w[1],name=w[2],text=w[3],level=level}
		if level<5 then
			row.cost={money=4*3^level,crystals=6*2^level,cores=math.max(0,level-1),coreGrade=math.max(1,level)}
			row.ok,row.why=Forge.afford(life,row.cost)
		end
		table.insert(out.rows,row)
	end
	return out
end
function Forge.inscribe(life,gear,payload)
	local a=Forge.armorView(life,gear)
	if not a or a.id~=payload.gear then return nil,"Equip the armor first." end
	for _,row in a.rows do
		if row.key==payload.ward and row.level==payload.level and row.cost then
			if not row.ok then return nil,row.why end
			Forge.take(life,row.cost)
			life.flags["lining_"..a.id.."_"..row.key]=row.level+1
			return a.id
		end
	end
	return nil,"Refresh the forge to see the current rank."
end

function Forge.view(life: any): any
	local m = Forge.mats(life)
	local out = {
		money = math.floor(life.money or 0),
		crystals = m.crystals, admin = m.admin,
		cores = table.clone(m.cores),
		weapons = {},
		catalog = Forge.catalog(),
        frames=m.frames or 0,lenses=m.lenses or 0,recipes=Forge.blueprints,actions=life.actionsLeft or 0,
		economy = { fee = E.marketFee, maxLevel = Enchants.MAX_LEVEL },
		-- (supplies) the materials the Forge sells, and what's left of this year's
		supply = Forge.supplyView(life),
	}
	local hand = life.gear and life.gear.weapon
	if hand then
		local v = Forge.weaponView(life, hand, true)
		if v then
			table.insert(out.weapons, v)
		end
	end
	for _, id in life.stash or {} do
		local v = Forge.weaponView(life, id, false)
		if v then
			table.insert(out.weapons, v)
		end
	end
	return out
end

-- ── the economy table: each step's cost against an hour's income, at each rank ──
function Forge.economyTable(): { any }
	local rows = {}
	for g = 1, 6 do
		local income, live, sim = Forge.incomePerHour(g)
		local crystalsH, coresH = Forge.matsPerHour(g)
		-- a weapon of the same grade: bought (or found) at ★, forged to ★★★, three enchants to V
		local base = nil
		for _, w in Weapons.list do
			if w.grade == g then
				base = w.id
				break
			end
		end
		local f1 = Forge.forgeCost(base, 1, false)
		local f2 = Forge.forgeCost(base, 2, false)
		local enchI = Forge.enchantCost(g, 1)
		local enchV = Forge.enchantSpent(g, 5)
		local top = f1.money + f2.money + 3 * enchV
		local topShiny = math.floor(f1.money * E.forge.shiny + f2.money * E.forge.shiny + 4 * enchV + 0.5)
		local crystalsTop = f1.crystals + f2.crystals
		for lv = 1, 5 do
			crystalsTop += 3 * Forge.enchantCost(g, lv).crystals
		end
		table.insert(rows, {
			rank = Weapons.GRADES[g],
			income = income,
			live = live,
			sim = sim,
			crystalsH = crystalsH,
			coresH = coresH,
			workshop = if g <= 3 then E.worth[g] else nil,
			worth3 = Forge.plainWorth(base, 3, false),
			forge1 = f1.money,
			forge2 = f2.money,
			enchI = enchI.money,
			enchV = enchV,
			top = top,
			topShiny = topShiny,
			crystalsTop = crystalsTop,
			hoursEnchI = enchI.money / income,
			hoursTop = top / income,
			hoursTopShiny = topShiny / income,
		})
	end
	return rows
end

return Forge
