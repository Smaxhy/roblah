--[[
	WEARABLES (BitLeveling, ORIGINAL items): things a Hunter WEARS, with stats. A new layer on
	top of the cosmetic accessories (Hunter/Accessories.luau draws them; this file only names
	the accessory each wearable shows as).

	EIGHTEEN SLOTS: eleven here, cape and feet (Hunter/WearablesMore), and shoulders, arms, chest, legs
	and aura (Hunter/BodyGear, with numbers and limits of their own). These eleven: head, face, neck, two ears, wrists, hands, waist, back, two rings. In the life
	sim they are gear slots (pack.gear.slots: "head", "face", "neck", "ear", "ear2", "wrists",
	"hands", "waist", "back", "ring", "ring2"), so everything a gear item does (clash bonuses,
	toughness, Health, MP, a year's growth) a wearable does too, and they pass to an heir as
	heirlooms. What you own but don't wear is your WARDROBE (life.wardrobe, up to 60).

	A WEARABLE: { id = "wr_...", name, slot, grade 1..6 (E..S), rarity common..legendary,
	class (the class it's cut for, or "any"), set?, synergy? (an archetype, Hunter/Builds),
	mix (what its budget buys), desc, source, visual (an Accessories id, or nil) }.
	Its power is a budget set by grade and rarity (BUDGET x RARITY_BUDGET), spent on its mix,
	most on the first (3 : 2 : 1 ...):
		str agi int mp cha lck       +1 to that stat while worn (in every
		                             check on it; Agility, Luck and Charisma
		                             also where Speed, Luck and Charm count) 1 point
		vit                          +3 max Vitality                       1 point
		crit                         +1% hit chance (and crit in the city) 3 points
		critDmg                      crits hit 3% harder (the city)        1 point
		hp                           +4 max Vitality (+1.5% Health live)   1 point
		mana                         +5 max MP                             1 point
		regen                        MP comes back 3% faster               1 point
		guard                        2% less damage taken                  3 points
		rFire rFrost rLightning      3% less damage from that element in
		rVenom rVoid                 the city; every 5 a status weaker in
		                             a clash (burn, sinking, tremor, bleed,
		                             rupture)                              1 point
	What's worn is capped as a whole: +15% hit chance, 30% less damage, 60% of one element.
	SYNERGY: a piece cut for an archetype gives more when that archetype wears it (+ its key
	stat, + damage in the city): an "Archetype synergy" line under the set bonuses.
	SETS: 17 sets of 3 to 5 pieces, by class, by the kind of Gate, and by boss. Bonuses at 2,
	3 and (for five-piece sets) 5 pieces worn.

	WHERE THEY COME FROM (the odds are shown in game, on the gear page; nothing for Robux):
		a Gate's spoils          10% (a boss room 25%), of the Gate's grade (a quarter of the
		                         time one lower); a boss room's piece is from that grade's boss
		                         set 40% of the time
		a chest in a walked Gate 8%; in a Gate of a set's kind (DungeonTypes) 35% of them are
		                         that set's
		rarity                   each piece of the grade weighs by its rarity: Common 50,
		                         Uncommon 28, Rare 14, Epic 6.5, Legendary 1.5 (so what a grade
		                         drops is what that grade has; Wearables.rarityOdds(grade) and
		                         the gear page give it as a share)
		the Jeweller             ten pieces a year (Common to Epic, never Legendary or a boss
		                         set's), at 1.6x their worth; buys back at 35%
		quests                   Wearables.QUEST (the story's rewards, by id: result.gear)
		the Journal              Wearables.JOURNAL: the Hunter's Journey's rewards, under the
		                         Journal's own ids and names (Games/BitLeveling/JourneyQuests
		                         .WEARABLES), so they reach the wardrobe as real pieces
		the Auction House        item kind "accessory" (server/AuctionHouse/Items.luau)
	WORTH (million won), fitted to Hunter/Forge's economy: WORTH[grade] x RARITY_WORTH.

		Wearables.list / byId / find(id) / sets / setById
		Wearables.install(pack)         slots, gear defs, sets, the archetype traits, the hooks
		Wearables.hooks                 what the engine and the server call (pack.wearables)
		Wearables.rollDrop(rand, rank, kind, theme?)   a drop: an id or nil
		Wearables.worth(id) / price(id) / sellValue(id)
		Wearables.economyTable()        worth against an hour's income, by grade
]]

local Builds = require(script.Parent:WaitForChild("Builds"))
local okAcc, Accessories = pcall(function()
	return require(script.Parent:WaitForChild("Accessories")) :: any
end)
if not okAcc then
	Accessories = nil
end

-- (more items) capes and boots as slots of their own, ten more sets and thirty-odd pieces: data
-- in Hunter/WearablesMore, built below exactly as this file's own are
local More = require(script.Parent:WaitForChild("WearablesMore")) :: any
-- (body gear) shoulders, arms, chest, legs and aura, in twenty sets: data in Hunter/BodyGear
local BodyGear = require(script.Parent:WaitForChild("BodyGear")) :: any
local Drops = require(script.Parent:WaitForChild("Drops")) :: any
-- (what the Gates give: sets that do something in a fight, small companions, and more) Hunter/WearablesGate
local GateWear = require(script.Parent:WaitForChild("WearablesGate")) :: any
local KidWear = require(script.Parent:WaitForChild("WearablesKid")) :: any

local Wearables = {}
Wearables.Builds = Builds
Wearables.More = More
Wearables.BodyGear = BodyGear

Wearables.GRADES = { "E", "D", "C", "B", "A", "S" }
Wearables.GRADE_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
Wearables.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
Wearables.RARITY_NAMES = { common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary" }
Wearables.RARITY_RANK = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
Wearables.BUDGET = { 3, 5, 8, 12, 17, 24 }
Wearables.RARITY_BUDGET = { common = 1, uncommon = 1.15, rare = 1.3, epic = 1.5, legendary = 1.75 }
-- worth (million won): about two thirds of a ★ weapon of the grade (Forge.ECONOMY.worth), times
-- the rarity. Pricey at the top, reachable at the bottom.
Wearables.WORTH = { 2, 8, 30, 120, 520, 2600 }
Wearables.RARITY_WORTH = { common = 1, uncommon = 1.6, rare = 2.6, epic = 4.5, legendary = 8 }
Wearables.SHOP_MARKUP = 1.6
Wearables.SELL_BACK = 0.35
Wearables.WARDROBE_MAX = 60 -- (the base: a bigger bag and a home's storage add to it, Engine/Bag)
local okBag, Bag = pcall(function()
	return require((script.Parent.Parent :: any):WaitForChild("Engine", 5):WaitForChild("Bag", 5)) :: any
end)
-- money in words (Engine/Money): "1.25 billion won" past a thousand million
local okMoney, Money = pcall(function()
	return require((script.Parent.Parent :: any):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
local function cash(n: any): string
	if okMoney and Money then
		return Money.say(tonumber(n) or 0)
	end
	return tostring(n) .. " million won"
end
-- how many wearables this life's wardrobe holds
function Wearables.cap(life: any): number
	if okBag and Bag and Bag.wearCap then
		return Bag.wearCap(life)
	end
	return Wearables.WARDROBE_MAX
end
Wearables.SHOP_SIZE = 10
-- the drop odds (shown in game)
Wearables.ODDS = {
	gate = 0.10,
	boss = 0.25,
	chest = 0.08,
	lower = 0.25,
	bossSet = 0.40,
	themeSet = 0.35,
	-- a piece's weight in a drop of its grade, by rarity (Common .. Legendary)
	rarity = { 50, 28, 14, 6.5, 1.5 },
	-- the most of a grade's drops that can be Legendary, however many of them there are
	legends = 0.10,
}

-- ── the slots ───────────────────────────────────────────────────────────────
-- id: the gear slot; kind: what a wearable says it goes in ("ear" fits ear and ear2)
-- (icon: the same as client/UI/Arsenal's SLOT table)
Wearables.SLOTS = {
	{ id = "head", kind = "head", name = "Head", icon = "stat.mind" },
	{ id = "face", kind = "face", name = "Face", icon = "tab.you" },
	{ id = "neck", kind = "neck", name = "Neck", icon = "stat.charisma" },
	{ id = "ear", kind = "ear", name = "Ear", icon = "misc.star" },
	{ id = "ear2", kind = "ear", name = "Ear", icon = "misc.star" },
	{ id = "wrists", kind = "wrists", name = "Wrists", icon = "stat.strength" },
	{ id = "hands", kind = "hands", name = "Hands", icon = "misc.fight" },
	{ id = "waist", kind = "waist", name = "Waist", icon = "tab.crew" },
	{ id = "back", kind = "back", name = "Back", icon = "badge.wing" },
	{ id = "ring", kind = "ring", name = "Ring", icon = "stat.luck" },
	{ id = "ring2", kind = "ring", name = "Ring", icon = "stat.luck" },
}
Wearables.KINDS = { "head", "face", "neck", "ear", "wrists", "hands", "waist", "back", "ring" }
Wearables.KIND_NAMES = { head = "Head", face = "Face", neck = "Neck", ear = "Ear", wrists = "Wrists", hands = "Hands", waist = "Waist", back = "Back", ring = "Ring" }
-- (the nine kinds every monster material is cut into; capes and boots are made, not cut)
local MATERIAL_KINDS = table.clone(Wearables.KINDS)
for _, s in More.SLOTS do
	table.insert(Wearables.SLOTS, s)
	table.insert(Wearables.KINDS, s.kind)
	Wearables.KIND_NAMES[s.kind] = s.name
end
for _, s in BodyGear.SLOTS do
	table.insert(Wearables.SLOTS, s)
	table.insert(Wearables.KINDS, s.kind)
	Wearables.KIND_NAMES[s.kind] = s.name
end
local SLOT_KIND: { [string]: string } = {}
local KIND_SLOTS: { [string]: { string } } = {}
for _, s in Wearables.SLOTS do
	SLOT_KIND[s.id] = s.kind
	KIND_SLOTS[s.kind] = KIND_SLOTS[s.kind] or {}
	table.insert(KIND_SLOTS[s.kind], s.id)
end
Wearables.SLOT_KIND = SLOT_KIND
Wearables.KIND_SLOTS = KIND_SLOTS
function Wearables.slotIds(): { string }
	local out = {}
	for _, s in Wearables.SLOTS do
		table.insert(out, s.id)
	end
	return out
end
-- which accessory spots (Hunter/Accessories) can show a wearable of each kind; a kind with none
-- yet shows nothing until an accessory for it exists
Wearables.VISUAL_SLOTS = {
	-- (the body spots of Hunter/Accessories each slot's look may come from: Accessories.SPOTS;
	-- a ring sits on the arm's lower end, gloves cover it, a head piece fits the round head;
	-- the rig places each spot, so nothing here draws on a hand or a fist)
	head = { "head" },
	face = { "face" },
	neck = { "neck", "chest" }, -- (a pin or a medal shows on the chest)
	ear = { "ear" },
	wrists = { "wrist" },
	hands = { "gloves" },
	waist = { "waist", "hip" },
	back = { "back", "shoulder", "float", "pack" },
	ring = { "hand" },
	-- (a cape shows as the cape its piece names: `look`, an Accessories id; boots have no look yet)
	cape = More.VISUAL.cape,
	feet = { "ankle" }, -- (over the shoes)
}
for slot, spot in BodyGear.SPOT do
	Wearables.VISUAL_SLOTS[slot] = { spot }
end

-- ── what a point buys ──────────────────────────────────────────────────────
Wearables.COST = { str = 1, agi = 1, int = 1, vit = 1, mp = 1, cha = 1, lck = 1, crit = 3, critDmg = 1, hp = 1, mana = 1, regen = 1, guard = 3, rFire = 1, rFrost = 1, rLightning = 1, rVenom = 1, rVoid = 1 }
Wearables.STAT_KEY = { str = "strength", agi = "agility", int = "intelligence", vit = "vitality", mp = "willpower", cha = "charisma", lck = "luck" }
Wearables.ELEMENTS = { rFire = "fire", rFrost = "frost", rLightning = "lightning", rVenom = "venom", rVoid = "void" }
Wearables.ELEMENT_NAMES = { fire = "Fire", frost = "Frost", lightning = "Lightning", venom = "Venom", void = "Void" }
-- the clash status each element's resistance weakens (Engine/Clash marks)
Wearables.ELEMENT_STATUS = { fire = "burn", frost = "sinking", lightning = "tremor", venom = "bleed", void = "rupture" }

local list: { any } = {}
local byId: { [string]: any } = {}
local sets: { any } = {}
local setById: { [string]: any } = {}

local function add(w: any)
	assert(byId[w.id] == nil, "duplicate wearable " .. w.id)
	w.gradeLetter = Wearables.GRADES[w.grade]
	table.insert(list, w)
	byId[w.id] = w
	return w
end

-- ── THE SETS ───────────────────────────────────────────────────────────────
-- tiers: { [pieces] = bonus }; a bonus has the same fields as a piece's stats (wear, heads,
-- toughness, maxHealth, mana, manaRegen, fight, live = { ... }, resistLive = { element = share })
-- pieces: { slot kind, name, mix, desc, synergy? }
local SETS = {
	-- ── the starters ──
	{ id = "recruit", name = "Association Recruit", theme = "starter", class = "any", grade = 1, rarity = "common", color = { 40, 60, 110 },
		desc = "What the Association hands a new license-holder, in a paper bag.",
		tiers = { [2] = { wear = { vitality = 2, strength = 2 } }, [3] = { toughness = 0.96, maxHealth = 8 } },
		pieces = {
			{ "wrists", "Recruit's Wristband", { "vit", "str" }, "Elastic, blue, stamped with a license number." },
			{ "waist", "Recruit's Utility Belt", { "str", "hp" }, "Six pouches. You'll fill four of them with snacks." },
			{ "ring", "Recruit's Steel Band", { "vit", "agi" }, "Plain steel. Every rookie in your intake has the same one." },
		} },
	{ id = "night_market", name = "Night Market Charms", theme = "starter", class = "any", grade = 2, rarity = "uncommon", color = { 230, 120, 170 },
		desc = "Trinkets from the stalls that open when the Gates close. Some of them even work.",
		tiers = { [2] = { wear = { luck = 3, charisma = 2 } }, [3] = { heads = 3, live = { fortune = 0.1 } } },
		pieces = {
			{ "ear", "Lantern-Paper Earring", { "lck", "cha" }, "Folded from a festival lantern, lacquered hard." },
			{ "neck", "Lucky Cat Pendant", { "lck", "agi" }, "Its paw is raised. Its paw is always raised." },
			{ "ring", "Stallkeeper's Jade Ring", { "cha", "lck" }, "The stallkeeper swore it was jade. It is, mostly." },
		} },
	-- ── the classes ──
	{ id = "ironbound", name = "Ironbound Vanguard", theme = "class", class = "fighter", grade = 4, rarity = "rare", color = { 150, 150, 160 },
		desc = "Matched iron fittings for the Fighter who goes in first.",
		tiers = { [2] = { wear = { strength = 6 } }, [3] = { toughness = 0.94, maxHealth = 15 }, [5] = { fight = { base = 2 }, live = { dmg = 0.1, rage = 0.1 } } },
		pieces = {
			{ "head", "Ironbound Brow-Guard", { "str", "vit" }, "A band of riveted iron across the forehead.", "vanguard" },
			{ "wrists", "Ironbound Vambraces", { "str", "guard" }, "They've turned aside more claws than they've counted." },
			{ "hands", "Ironbound Gauntlets", { "str", "crit" }, "Heavy enough to punch through a shield.", "berserker" },
			{ "waist", "Ironbound War Belt", { "vit", "str" }, "Thick leather, iron plates, a sword frog worn smooth." },
			{ "back", "Ironbound Half-Cloak", { "hp", "str" }, "Gray wool over one shoulder, an iron clasp at the throat." },
		} },
	{ id = "starlit", name = "Starlit Scholar", theme = "class", class = "mage", grade = 4, rarity = "rare", color = { 90, 110, 220 },
		desc = "A Mage's study habits, worn: star-charts stitched into everything.",
		tiers = { [2] = { wear = { intelligence = 6 } }, [3] = { mana = 25, manaRegen = 0.12 }, [5] = { clash = { intelligence = { coinPower = 1 } }, live = { skill = 0.12, cool = 0.05 } } },
		pieces = {
			{ "head", "Starlit Circlet", { "int", "mana" }, "A silver thread with one star-sapphire at the brow.", "arcanist" },
			{ "ear", "Starlit Earring", { "int", "regen" }, "A tiny brass orrery that turns when you think." },
			{ "neck", "Starlit Chart Pendant", { "mana", "int" }, "The sky over your birthplace, engraved." },
			{ "ring", "Starlit Signet", { "int", "crit" }, "The seal of a reading room that never closes.", "starcaller" },
			{ "back", "Starlit Stole", { "mp", "int" }, "Midnight blue, embroidered with constellations." },
		} },
	{ id = "nightveil", name = "Nightveil", theme = "class", class = "assassin", grade = 3, rarity = "rare", color = { 60, 40, 80 },
		desc = "Matte black and silent: an Assassin's working kit.",
		tiers = { [2] = { wear = { agility = 5 } }, [3] = { heads = 4, live = { crit = 0.05 } }, [4] = { fight = { coins = 1 }, live = { critMult = 0.2 } } },
		pieces = {
			{ "face", "Nightveil Mask", { "agi", "crit" }, "Covers the face from the nose down. Breathes easy.", "shadowstep" },
			{ "wrists", "Nightveil Wraps", { "agi", "critDmg" }, "Black cloth over hidden sheaths." },
			{ "waist", "Nightveil Sash", { "agi", "lck" }, "Knotted so it never rustles." },
			{ "ring", "Nightveil Ring", { "crit", "lck" }, "A ring with a gem that only shows in moonlight.", "fortunes_edge" },
		} },
	{ id = "bastion", name = "Bastion Oath", theme = "class", class = "tanker", grade = 4, rarity = "rare", color = { 170, 150, 110 },
		desc = "The fittings of a Tanker who swore nobody behind them gets hurt.",
		tiers = { [2] = { wear = { vitality = 6 } }, [3] = { toughness = 0.92 }, [4] = { maxHealth = 30, live = { hp = 0.12, reflect = 0.05 } } },
		pieces = {
			{ "neck", "Bastion Oath Gorget", { "vit", "guard" }, "Steel at the throat, the oath engraved inside.", "bulwark" },
			{ "wrists", "Bastion Shield-Bracers", { "vit", "hp" }, "Built to take a shield's whole weight." },
			{ "hands", "Bastion Grips", { "guard", "str" }, "Ridged palms. The shield doesn't slip.", "siegebreaker" },
			{ "back", "Bastion Cloak", { "hp", "vit" }, "Heavy canvas you can throw over someone else." },
		} },
	{ id = "wildwind", name = "Wildwind Tracker", theme = "class", class = "ranger", grade = 3, rarity = "rare", color = { 90, 160, 90 },
		desc = "A Ranger's field kit, weathered green.",
		tiers = { [2] = { wear = { agility = 5 } }, [3] = { heads = 3, wear = { intelligence = 3 } }, [4] = { live = { skill = 0.08, speed = 0.06 }, fight = { base = 1 } } },
		pieces = {
			{ "head", "Wildwind Feathered Band", { "agi", "int" }, "A hawk feather tucked behind the ear, held by a band.", "hawkeye" },
			{ "ear", "Wildwind Whistle Earring", { "agi", "lck" }, "A bone whistle. Rangers call each other with it." },
			{ "waist", "Wildwind Quiver Belt", { "agi", "crit" }, "Arrows at the hip, snare wire in the buckle.", "tactician" },
			{ "back", "Wildwind Cloak", { "agi", "hp" }, "Green-gray, the color of every forest." },
		} },
	{ id = "dawnmender", name = "Dawnmender", theme = "class", class = "healer", grade = 3, rarity = "rare", color = { 240, 220, 150 },
		desc = "Soft gold and white: what a Healer wears so the wounded can find them.",
		tiers = { [2] = { wear = { willpower = 5 } }, [3] = { manaRegen = 0.15, mana = 15 }, [4] = { live = { heal = 0.15 }, toughness = 0.95 } },
		pieces = {
			{ "neck", "Dawnmender Pendant", { "mp", "regen" }, "A sun-disc of pale gold that glows when you heal.", "lifewarden" },
			{ "ear", "Dawnmender Earring", { "mp", "cha" }, "A single white pearl." },
			{ "ring", "Dawnmender Ring", { "mp", "mana" }, "Warm to the touch, always.", "beacon" },
			{ "wrists", "Dawnmender Bands", { "regen", "vit" }, "White cloth, gold thread, stitched with a healer's knot." },
		} },
	-- ── the kinds of Gate ──
	{ id = "frostbound", name = "Frostbound", theme = "dungeon", themes = { "ice", "snowfield", "crevasse", "citadel" }, class = "any", grade = 4, rarity = "epic", color = { 160, 210, 255 },
		desc = "Cut from the ice-caves' own crystal: cold never reaches the one wearing it.",
		tiers = { [2] = { resistLive = { frost = 0.15 }, resist = { sinking = 1 } }, [3] = { wear = { vitality = 6, willpower = 4 } }, [4] = { toughness = 0.93, live = { hp = 0.08 } } },
		pieces = {
			{ "head", "Frostbound Diadem", { "rFrost", "vit" }, "Ice that never melts, shaped like a crown of icicles." },
			{ "neck", "Frostbound Torc", { "rFrost", "mp" }, "A ring of blue ice around the throat. It doesn't drip." },
			{ "hands", "Frostbound Gloves", { "rFrost", "guard" }, "Your hands never shake in the cold again." },
			{ "back", "Frostbound Mantle", { "rFrost", "hp" }, "White fur lined with frost-crystal scale." },
		} },
	{ id = "emberforged", name = "Emberforged", theme = "dungeon", themes = { "forge", "lair", "lavatube", "caldera", "obsidian", "bastion", "library" }, class = "any", grade = 4, rarity = "epic", color = { 255, 130, 60 },
		desc = "Hammered in the deep forges where the Gates run hot.",
		tiers = { [2] = { resistLive = { fire = 0.15 }, resist = { burn = 1 } }, [3] = { wear = { strength = 6 } }, [4] = { live = { dmg = 0.08, critMult = 0.15 } } },
		pieces = {
			{ "face", "Emberforged Visor", { "rFire", "crit" }, "A slit of smoked glass in a steel frame." },
			{ "wrists", "Emberforged Bracers", { "rFire", "str" }, "Still faintly orange at the edges." },
			{ "waist", "Emberforged Girdle", { "str", "rFire" }, "Linked plates that clink like coins." },
			{ "ring", "Ember-Heart Ring", { "critDmg", "rFire" }, "A coal that never goes out, set in iron." },
		} },
	{ id = "mirefang", name = "Mirefang", theme = "dungeon", themes = { "ruin", "grove", "hive", "nest", "bog", "jungle", "mushroom", "thornmaze", "roots", "slime", "bamboo", "drowned" }, class = "any", grade = 3, rarity = "rare", color = { 110, 170, 70 },
		desc = "Swamp-Gate trophies: scales and fangs that shrug off poison.",
		tiers = { [2] = { resistLive = { venom = 0.15 }, resist = { bleed = 1 } }, [3] = { wear = { agility = 4, vitality = 4 }, live = { execute = 0.1 } } },
		pieces = {
			{ "ear", "Mirefang Earring", { "rVenom", "agi" }, "A hooked fang that rattles in the wind." },
			{ "neck", "Mirefang Collar", { "rVenom", "vit" }, "Scale over scale, cool and slick." },
			{ "waist", "Mirefang Belt", { "agi", "rVenom" }, "Lizardman leather, a fang for a buckle." },
		} },
	{ id = "stormcrown", name = "Stormcrown", theme = "dungeon", themes = { "ridge", "throne", "stormpeak", "skyisle", "roost", "celestial", "starfall" }, class = "any", grade = 5, rarity = "epic", color = { 255, 230, 110 },
		desc = "Pieces from the high Gates where the lightning never stops.",
		tiers = { [2] = { resistLive = { lightning = 0.18 }, resist = { tremor = 1 } }, [3] = { wear = { agility = 8, intelligence = 6 } }, [4] = { heads = 5, live = { crit = 0.06, haste = 0.05 } } },
		pieces = {
			{ "head", "Stormcrown Circlet", { "rLightning", "int" }, "Three silver spikes that hum before a storm." },
			{ "ear", "Stormcrown Earring", { "rLightning", "agi" }, "A drop of glass with a spark trapped inside." },
			{ "ring", "Stormcrown Ring", { "crit", "rLightning" }, "Copper and silver wound together. It tingles." },
			{ "back", "Stormcrown Cape", { "agi", "rLightning" }, "Charcoal cloth with a lining the color of lightning." },
		} },
	{ id = "cryptwarden", name = "Cryptwarden", theme = "dungeon", themes = { "crypt", "mine", "cavern", "graveyard", "tomb", "lichtower", "manor", "mirror", "rift" }, class = "any", grade = 5, rarity = "epic", color = { 130, 90, 200 },
		desc = "Taken from the bone vaults, where the dark leans on you.",
		tiers = { [2] = { resistLive = { void = 0.18 }, resist = { rupture = 1 } }, [3] = { wear = { willpower = 8, vitality = 6 } }, [4] = { toughness = 0.92, mana = 30 } },
		pieces = {
			{ "face", "Cryptwarden Mask", { "rVoid", "mp" }, "Pale bone, smooth as a river stone." },
			{ "neck", "Cryptwarden Chain", { "rVoid", "vit" }, "Black iron links, each one inscribed." },
			{ "hands", "Cryptwarden Gloves", { "guard", "rVoid" }, "Old leather that holds the warmth of your hands." },
			{ "waist", "Cryptwarden Sash", { "mp", "rVoid" }, "Gray silk embroidered with warding script." },
		} },
	-- ── the bosses (a boss room's drops) ──
	{ id = "ogre_chief", name = "Ogre Chieftain's Trophies", theme = "boss", boss = 4, class = "any", grade = 4, rarity = "epic", color = { 160, 120, 80 },
		desc = "What a B-rank ogre chieftain wore to make the others listen.",
		tiers = { [2] = { wear = { strength = 8, vitality = 4 } }, [3] = { fight = { base = 2 }, live = { dmg = 0.1, hp = 0.05 } } },
		pieces = {
			{ "neck", "Chieftain's Trophy Necklace", { "str", "hp" }, "A tooth from every rival it beat." },
			{ "wrists", "Chieftain's Iron Cuffs", { "str", "guard" }, "Shackles it broke, worn as bracelets.", "berserker" },
			{ "waist", "Chieftain's Trophy Belt", { "vit", "str" }, "A belt wide enough to be armor." },
		} },
	{ id = "minotaur", name = "Minotaur Warchief's Harness", theme = "boss", boss = 5, class = "any", grade = 5, rarity = "epic", color = { 150, 80, 50 },
		desc = "From the A-rank labyrinths: the harness of the one that ran the maze.",
		tiers = { [2] = { wear = { strength = 8, agility = 6 } }, [3] = { maxHealth = 25, toughness = 0.95 }, [5] = { fight = { coins = 1 }, live = { dmg = 0.12, speed = 0.06 } } },
		pieces = {
			{ "head", "Warchief's Horn Circlet", { "str", "crit" }, "Two short horns, filed smooth." },
			{ "wrists", "Warchief's Bracers", { "str", "agi" }, "Bronze, dented, unbroken." },
			{ "hands", "Warchief's Grips", { "crit", "str" }, "The fingers still curl around an axe that isn't there.", "duelist" },
			{ "waist", "Warchief's Harness Belt", { "hp", "vit" }, "Leather straps with a bronze ring at the center." },
			{ "back", "Warchief's Hide Mantle", { "agi", "hp" }, "Thick brown hide that smells faintly of the maze." },
		} },
	{ id = "hollow_lich", name = "Hollow Lich's Regalia", theme = "boss", boss = 6, class = "any", grade = 6, rarity = "legendary", color = { 120, 220, 200 },
		desc = "The regalia of an S-rank lich. The mana in it is old, cold and obedient.",
		tiers = { [2] = { wear = { intelligence = 10, willpower = 10 } }, [3] = { mana = 50, manaRegen = 0.2, resistLive = { void = 0.2 } }, [5] = { clash = { intelligence = { base = 3, coinPower = 1 } }, live = { skill = 0.18, cool = 0.08 } } },
		pieces = {
			{ "head", "Lich's Hollow Crown", { "int", "mana" }, "A circlet of gray bone with an empty socket at the center.", "arcanist" },
			{ "face", "Lich's Mourning Veil", { "mp", "rVoid" }, "Thin as smoke. You see further through it." },
			{ "neck", "Lich's Phylactery Shard", { "mana", "int" }, "A sliver of the thing it kept its mana in.", "wellspring" },
			{ "ring", "Lich's Bone Signet", { "int", "critDmg" }, "Cold enough to frost the glass you hold." },
			{ "back", "Lich's Tattered Mantle", { "mp", "regen" }, "Rags that never finish falling apart." },
		} },
	{ id = "dragonkin", name = "Dragon-kin Matriarch's Hoard", theme = "boss", boss = 6, class = "any", grade = 6, rarity = "legendary", color = { 255, 190, 70 },
		desc = "Three treasures from an S-rank dragon-kin's nest. Gold that remembers fire.",
		tiers = { [2] = { wear = { luck = 10, charisma = 8 }, resistLive = { fire = 0.25 } }, [3] = { heads = 6, live = { crit = 0.08, critMult = 0.3, fortune = 0.15 } } },
		pieces = {
			{ "neck", "Matriarch's Gold Torc", { "cha", "rFire" }, "Heavy gold, worked with a thousand tiny scales." },
			{ "ring", "Matriarch's Ember Ring", { "lck", "crit" }, "A scale-cut ruby that holds a flame.", "fortunes_edge" },
			{ "back", "Matriarch's Wing Mantle", { "hp", "rFire" }, "A cloak cut from a shed wing membrane, red and gold." },
		} },
}

-- ── the materials: every slot in two lines a grade ─────────────────────────
-- { id, grade, rarity, class (for its look), mix, color, desc, names (head, face, neck, ear,
--   wrists, hands, waist, back, ring) }
local MATERIALS = {
	{ "copper", 1, "common", "fighter", { "str", "vit" }, { 190, 110, 60 }, "Hammered thin by a metalsmith who also fixes bicycles.",
		{ "Copper Circlet", "Copper-Rim Goggles", "Copper Chain Pendant", "Copper Stud", "Copper Wristguard", "Copper-Knuckle Gloves", "Copper-Buckle Belt", "Copper-Clasp Cloak", "Copper Band" } },
	{ "cord", 1, "common", "any", { "agi", "lck" }, { 200, 160, 110 }, "Knotted cord and glass beads, sold by the bundle outside every Association branch.",
		{ "Bead Headband", "Cloth Face Wrap", "Lucky Knot Necklace", "Glass-Bead Earring", "Braided Cord Bracelet", "Fingerless Cord Gloves", "Knotted Sash", "Rain Poncho", "Glass-Bead Ring" } },
	{ "hobhide", 2, "common", "fighter", { "str", "hp" }, { 110, 90, 60 }, "Tanned hobgoblin leather: tough, ugly, and cheap after a busy week of D-rank Gates.",
		{ "Hobhide Headband", "Hobhide Half-Mask", "Hob-Tooth Choker", "Hobhide Ear Cuff", "Hobhide Bracers", "Hobhide Gloves", "Hobhide Belt", "Hobhide Shoulder Cape", "Hob-Tooth Ring" } },
	{ "wispglass", 2, "uncommon", "mage", { "mp", "regen", "int" }, { 140, 200, 255 }, "Glass blown around a mana wisp's glow. It warms when you cast.",
		{ "Wisp-Glass Circlet", "Wisp-Glass Spectacles", "Wisp-Glass Pendant", "Wisp-Glass Drop Earring", "Wisp-Glass Bangle", "Wisp-Lined Gloves", "Wisp-Glass Vial Belt", "Wisp-Light Shawl", "Wisp-Glass Ring" } },
	{ "orcbone", 3, "uncommon", "fighter", { "str", "crit" }, { 226, 216, 190 }, "Carved from C-rank orc bone. Guild apprentices polish it for weeks.",
		{ "Orcbone Crown", "Orcbone War Mask", "Orc-Tooth Torc", "Orcbone Hoop", "Orcbone Bracers", "Orcbone-Studded Gauntlets", "Orcbone Plate Belt", "Orc-Hide Mantle", "Orcbone Signet" } },
	{ "nagascale", 3, "rare", "assassin", { "agi", "rVenom", "crit" }, { 70, 150, 130 }, "Naga scales, overlapped like roof tiles. Poison slides right off.",
		{ "Naga-Scale Hood Band", "Naga-Scale Veil", "Naga-Scale Collar", "Naga-Fang Earring", "Naga-Scale Wraps", "Naga-Scale Gloves", "Naga-Scale Sash", "Naga-Scale Cloak", "Naga-Eye Ring" } },
	{ "icebear", 4, "rare", "tanker", { "vit", "rFrost", "guard" }, { 235, 240, 245 }, "White fur and hide from a B-rank ice bear. You're never cold again.",
		{ "Ice Bear Fur Cap", "Ice Bear Snow Mask", "Ice Bear Claw Necklace", "Ice Bear Claw Earring", "Ice Bear Hide Cuffs", "Ice Bear Mittens", "Ice Bear Pelt Belt", "Ice Bear Pelt Cloak", "Ice Bear Claw Ring" } },
	{ "darkweave", 4, "rare", "assassin", { "agi", "critDmg", "crit" }, { 40, 34, 52 }, "Cloth woven by dark elf stalkers, black enough to swallow a torch.",
		{ "Darkweave Cowl Band", "Darkweave Mask", "Darkweave Choker", "Darkweave Ear Chain", "Darkweave Arm Wraps", "Darkweave Gloves", "Darkweave Sash", "Darkweave Cape", "Darkweave Ring" } },
	{ "wyvernbone", 5, "epic", "fighter", { "str", "hp", "rFire" }, { 200, 90, 60 }, "Bone and scale from an A-rank wyvern, still warm years later.",
		{ "Wyvern-Horn Circlet", "Wyvern-Skull Visor", "Wyvern-Fang Pendant", "Wyvern-Scale Earring", "Wyvern-Scale Bracers", "Wyvern-Hide Gauntlets", "Wyvern-Scale Girdle", "Wyvern-Wing Mantle", "Wyvern-Eye Ring" } },
	{ "thunderhide", 5, "epic", "ranger", { "agi", "rLightning", "crit" }, { 90, 100, 140 }, "Hide from a thunder tiger. It crackles when the weather turns.",
		{ "Thunderhide Headband", "Thunderhide Goggles", "Thunder-Fang Necklace", "Static Pearl Earring", "Thunderhide Bracers", "Thunderhide Gloves", "Thunderhide Quiver Belt", "Thunderhide Cloak", "Storm-Pearl Ring" } },
	{ "abyssal", 6, "epic", "mage", { "int", "mana", "critDmg" }, { 60, 50, 140 }, "Cut from an abyssal serpent's shell. Light bends a little around it.",
		{ "Abyssal Diadem", "Abyssal Veil", "Abyssal Pearl Pendant", "Abyssal Pearl Earring", "Abyssal Bangle", "Abyssal Gloves", "Abyssal Sash", "Abyssal Mantle", "Abyssal Pearl Ring" } },
	{ "colossus", 6, "epic", "tanker", { "vit", "guard", "hp" }, { 140, 140, 120 }, "Stone from an S-rank colossus. It weighs nothing on you and everything on what hits you.",
		{ "Colossus-Stone Circlet", "Colossus-Stone Faceplate", "Colossus Heart-Chip Pendant", "Colossus-Stone Stud", "Colossus-Stone Bracers", "Colossus-Stone Gauntlets", "Colossus-Stone Belt", "Colossus-Moss Mantle", "Colossus-Stone Ring" } },
}
-- what each slot adds to a material's line ("worn on the brow")
local SLOT_LINE = {
	head = "Worn at the brow.", face = "Worn over the face.", neck = "Worn at the throat.", ear = "Worn at the ear.", wrists = "Worn at the wrists.",
	hands = "Worn on the hands.", waist = "Worn at the waist.", back = "Worn across the back.", ring = "Worn on a finger.",
}
-- a material's lower pieces are a step down in rarity, its best a step up: the line varies
local RARITY_STEP = { head = 0, face = 0, neck = 1, ear = 0, wrists = -1, hands = 0, waist = -1, back = 1, ring = 0 }

-- ── the named pieces: quest rewards and rare finds, each cut for an archetype ──
-- { id, name, slot kind, grade, rarity, class, mix, desc, synergy, source }
local NAMED = {
	{ "assoc_lanyard", "Association Field Lanyard", "neck", 1, "uncommon", "any", { "vit", "cha" }, "Your first license, clipped to a lanyard you'll never throw away.", nil, "quest" },
	{ "rescue_armband", "Rescue Team Armband", "wrists", 2, "uncommon", "healer", { "mp", "vit" }, "An orange armband from the evacuation teams. People run toward it.", "mender", "quest" },
	{ "branch_signet", "Branch Chief's Signet", "ring", 3, "rare", "any", { "cha", "int" }, "A branch chief's own ring, given for a favor nobody writes down.", nil, "quest" },
	{ "guildhall_earring", "Guildhall Ribbon Earring", "ear", 3, "rare", "any", { "cha", "lck" }, "A guild's colors on a silver hoop: you're one of them now.", nil, "quest" },
	{ "mentor_gloves", "Mentor's Old Gloves", "hands", 3, "rare", "fighter", { "agi", "crit" }, "Worn thin at the knuckles by someone who taught you everything.", "duelist", "quest" },
	{ "survivor_mask", "Survivor's Mask", "face", 4, "rare", "tanker", { "vit", "hp" }, "The mask you wore through the worst day. You kept it.", "stalwart", "quest" },
	{ "veteran_cloak", "Veteran's Raid Cloak", "back", 4, "epic", "fighter", { "str", "hp" }, "Every Gate it went into is stitched along the hem.", "vanguard", "quest" },
	{ "commendation_circlet", "Commendation Circlet", "head", 5, "epic", "any", { "cha", "vit" }, "The Association's thanks, in silver, for a city that's still standing.", nil, "quest" },
	{ "redfang_choker", "Redfang Choker", "neck", 5, "legendary", "fighter", { "str", "critDmg", "crit" }, "A red fang from something that should never have come through. It hums before a fight.", "berserker", "drop" },
	{ "whisperthread_mask", "Whisperthread Mask", "face", 5, "legendary", "assassin", { "agi", "crit", "critDmg" }, "Woven so fine it makes no sound at all, even in a gale.", "shadowstep", "drop" },
	{ "falconer_gloves", "Falconer's Gloves", "hands", 5, "legendary", "ranger", { "agi", "crit" }, "A falconer's gauntlet. A hawk of mana lands on it when you call.", "hawkeye", "drop" },
	{ "wellstone_ring", "Wellstone Ring", "ring", 5, "legendary", "mage", { "mana", "regen", "mp" }, "A ring cut from the stone at the bottom of a mana spring.", "wellspring", "drop" },
	{ "fates_thread", "Fate's Thread Earring", "ear", 6, "legendary", "assassin", { "lck", "crit" }, "A single gold thread, knotted. Things go your way a little more often.", "fortunes_edge", "drop" },
	{ "lantern_mantle", "Lantern-Bearer's Mantle", "back", 6, "legendary", "healer", { "mp", "regen", "hp" }, "A white mantle with a lantern's warmth sewn into it.", "lifewarden", "drop" },
	{ "arcanist_lens", "Arcanist's Lens", "face", 6, "legendary", "mage", { "int", "critDmg" }, "A monocle ground from a crystal that shows how a spell is built.", "arcanist", "drop" },
	{ "unbowed_girdle", "Unbowed Girdle", "waist", 6, "legendary", "tanker", { "vit", "guard", "hp" }, "A girdle of plates that has never once been knocked down.", "bulwark", "drop" },
}
Wearables.QUEST = {}

-- THE JOURNAL'S: the Hunter's Journey gives these, by these ids (Games/BitLeveling/JourneyQuests
-- .WEARABLES holds the same names, slots and lines; tests/wearables_check holds them in step).
-- Never dropped or sold by the Jeweller (source "quest": every drop pool and the stock skip it);
-- they trade on the Auction House like any piece. Modest for their rank band: the grade is the
-- quest's band (the twilight's keepsakes D, so anyone can wear them), Rare or Epic, never
-- Legendary. { id, name, slot, grade, rarity, class, mix, desc, synergy? }
local JOURNAL = {
	{ "jr_roster_armband", "Roster Armband", "wrists", 1, "uncommon", "any", { "vit", "str" }, "The band the Association hands out on raid mornings. You never gave yours back." },
	{ "jr_guild_pin", "Guild Collar Pin", "neck", 2, "uncommon", "any", { "cha", "vit" }, "Your guild's crest, small enough to wear to dinner." },
	{ "jr_warden_belt", "Warden's Belt", "waist", 2, "rare", "any", { "vit", "cha", "hp" }, "Hi-vis webbing with a torch, a whistle and a first-aid pouch. The evacuation wardens' only uniform." },
	{ "jr_elders_shawl", "Elder's Shawl", "back", 2, "epic", "any", { "vit", "regen", "cha" }, "Knitted by three generations. Each one added a row." },
	{ "jr_journal_satchel", "Journal Satchel", "waist", 2, "epic", "any", { "int", "lck" }, "A worn satchel with your Journal in it, every page full." },
	{ "jr_house_banner", "House Banner Cape", "back", 2, "epic", "any", { "cha", "str", "vit" }, "Your house's colors, worn on a raid. Your grandparents would be insufferable about it." },
	{ "jr_press_scarf", "Press-Night Scarf", "neck", 3, "rare", "any", { "cha", "lck" }, "What you wore the night the evening news ran your name. It still smells of camera flash." },
	{ "jr_fighter_crest", "Fighter's Crest", "head", 5, "rare", "fighter", { "str", "cha" }, "A plain headband with a steel plate. Fighters who reach the top wear it to train.", "warlord" },
	{ "jr_mage_circlet", "Mage's Circlet", "head", 5, "rare", "mage", { "int", "mana" }, "A thin silver circlet set with a cold blue crystal.", "starcaller" },
	{ "jr_assassin_hood", "Ghost-Step Hood", "head", 5, "rare", "assassin", { "agi", "crit" }, "Gray, light, and quieter than it has any right to be.", "nightblade" },
	{ "jr_tanker_bracers", "Door-Holder Bracers", "wrists", 5, "rare", "tanker", { "vit", "guard" }, "Two heavy bracers, scuffed flat on the outside. Tankers say they're for leaning on doors.", "aegis" },
	{ "jr_ranger_quiver", "Long-Shot Quiver", "back", 5, "rare", "ranger", { "agi", "critDmg" }, "A quiver with a tally carved down its side.", "tactician" },
	{ "jr_healer_sash", "Mender's Sash", "waist", 5, "rare", "healer", { "mp", "regen" }, "White with one green stripe for every hundred people patched up.", "beacon" },
	{ "jr_vanguard_mantle", "Vanguard Mantle", "back", 5, "epic", "any", { "str", "vit", "hp" }, "A short mantle in A-rank orange, given to those who passed the A-rank trial." },
	{ "jr_crisis_medal", "Crisis Medal", "neck", 5, "epic", "any", { "cha", "vit", "guard" }, "A medal on a plain ribbon, with a bar for every national crisis you answered." },
	{ "jr_second_dawn_gloves", "Second-Dawn Gloves", "hands", 5, "epic", "any", { "critDmg", "str", "agi" }, "One plain, one bright, like the blade they were made to go with." },
	{ "jr_pillar_cloak", "Pillar Cloak", "back", 6, "epic", "any", { "vit", "hp", "guard" }, "A long cloak in S-rank red. The Association has made very few." },
	{ "jr_crown_circlet", "Circlet of the Hollow Court", "head", 6, "epic", "any", { "int", "mp", "mana" }, "A circlet with no gem. The gem is in a museum. The circlet is yours." },
}
Wearables.JOURNAL = {}
-- their looks (Hunter/Accessories ids, read only) where the nearest of the slot would read wrong;
-- the rest take the nearest, as every piece does
local JOURNAL_LOOK = {
	jr_guild_pin = "acc_licence_pin",
	jr_crisis_medal = "acc_valour_medal",
	jr_warden_belt = "acc_bandage_pouch",
	jr_elders_shawl = "acc_saint_stole",
	jr_house_banner = "acc_raid_cape",
	jr_ranger_quiver = "acc_long_wind_quiver",
	jr_assassin_hood = "acc_crystal_hairpin", -- (no hood for the head yet: a quiet pin for now)
	jr_journal_satchel = "acc_pocket_grimoire",
	jr_crown_circlet = "acc_halo_circlet",
	jr_vanguard_mantle = "acc_gatebreaker_mantle",
	jr_pillar_cloak = "acc_warlord_cape",
}

local RARITIES = Wearables.RARITIES
local function rarityShift(r: string, step: number): string
	local i = math.clamp((Wearables.RARITY_RANK[r] or 1) + step, 1, #RARITIES)
	return RARITIES[i]
end

-- build the catalog
for _, s in More.SETS do
	table.insert(SETS, s)
end
for _, s in GateWear.SETS do
	table.insert(SETS, s)
end
for k, line in More.SLOT_LINE do
	SLOT_LINE[k] = line
end
-- (body gear: a set's pieces carry their numbers with them, `give`, in place of a budget's points)
for slot, text in BodyGear.SLOT_LINE do
	SLOT_LINE[slot] = text
end
for _, s in BodyGear.SETS do
	local set = {
		id = s[1], name = s[2], desc = s[3] .. " " .. s[11], use = s[3], theme = "body", themes = s[12], class = s[6], grade = s[4], rarity = s[5], color = s[9],
		tiers = BodyGear.tiers(s[4], s[7], s[8], s[13]), pieces = {},
	}
	table.insert(sets, set)
	setById[set.id] = set
end
for _, p in BodyGear.list do
	add({
		id = p.id, name = p.name, slot = p.slot, grade = p.grade, rarity = p.rarity, class = p.class, mix = p.two, desc = p.desc, color = p.color,
		set = p.set, body = true, give = BodyGear.give(p.slot, p.grade, p.two, p.line), look = p.look,
		source = if p.only then "quest" else "body", from = p.only, shop = p.rarity ~= "legendary" and not p.only,
	})
	table.insert(setById[p.set].pieces, p.id)
end
local SET_FROM = {} -- (pieces of a set nobody finds in a Gate: an island's)
for _, s in SETS do
	local set = { id = s.id, name = s.name, desc = s.desc, theme = s.theme, themes = s.themes, boss = s.boss, class = s.class, grade = s.grade, rarity = s.rarity, color = s.color, tiers = s.tiers, pieces = {} }
	for _, p in s.pieces do
		local slug = string.lower((string.gsub(p[2], "[^%w]+", "_")))
		slug = string.gsub(slug, "^_+", "")
		slug = string.gsub(slug, "_+$", "")
		local w = add({
			id = "wr_" .. slug,
			name = p[2],
			slot = p[1],
			grade = s.grade,
			rarity = s.rarity,
			class = s.class,
			mix = p[3],
			desc = p[4],
			synergy = p[5],
			look = p[6],
			set = s.id,
			color = s.color,
			source = if s.from then "quest" elseif s.boss then "boss" elseif s.theme == "dungeon" then "dungeon" else "drop",
			from = s.from,
			shop = s.boss == nil and s.theme ~= "dungeon" and not s.from,
			named = s.from ~= nil or nil,
		})
		if s.from then
			table.insert(SET_FROM, w)
		end
		table.insert(set.pieces, w.id)
	end
	table.insert(sets, set)
	setById[set.id] = set
end
for _, m in MATERIALS do
	for i, kind in MATERIAL_KINDS do
		local name = m[8][i]
		local rarity = if m[3] == "legendary" then m[3] else rarityShift(m[3], RARITY_STEP[kind] or 0)
		add({
			id = "wr_" .. m[1] .. "_" .. kind,
			name = name,
			slot = kind,
			grade = m[2],
			rarity = rarity,
			class = m[4],
			mix = m[5],
			desc = m[7] .. " " .. SLOT_LINE[kind],
			color = m[6],
			source = "drop",
			shop = rarity ~= "legendary",
			material = m[1],
		})
	end
end
for _, n in NAMED do
	local w = add({
		id = "wr_" .. n[1],
		name = n[2],
		slot = n[3],
		grade = n[4],
		rarity = n[5],
		class = n[6],
		mix = n[7],
		desc = n[8],
		synergy = n[9],
		source = n[10],
		shop = false,
		named = true,
		color = { 220, 200, 140 },
	})
	if n[10] == "quest" then
		table.insert(Wearables.QUEST, w.id)
		w.quest = true
	end
end

-- (more items) the single pieces of Hunter/WearablesMore: what Gates drop and the Jeweller sells
-- ("drop"), and what is only crafted, given by the Association or sold at the grand auction
-- (kept out of the drop pool the way a quest's piece is: source "quest", with `from` saying where)
Wearables.FROM = { craft = {}, assoc = {}, auction = {}, arc = {}, body = {} }
for _, w in SET_FROM do
	table.insert(Wearables.FROM[w.from], w.id)
end
for _, p in BodyGear.list do
	if p.grade >= 5 and not p.only then
		table.insert(Wearables.FROM.body, p.id) -- (A and S body gear can be made too: Games/BitLeveling/Crafting)
	end
end
for _, n in More.PIECES do
	local from = n[10]
	local w = add({
		id = "wr_" .. n[1],
		name = n[2],
		slot = n[3],
		grade = n[4],
		rarity = n[5],
		class = n[6],
		mix = n[7],
		desc = n[8],
		synergy = n[9],
		source = if from == "drop" then "drop" else "quest",
		from = from,
		shop = from == "drop" and n[5] ~= "legendary",
		look = n[11],
		named = from ~= "drop" or nil,
		color = { 200, 190, 160 },
	})
	if Wearables.FROM[from] then
		table.insert(Wearables.FROM[from], w.id)
	end
end
-- (and the Gates' own, one by one: a kind of Gate has its own far more often)
for _, n in GateWear.PIECES do
	local from = n[9]
	local look = GateWear.LOOKS[n[10]]
	local w = add({
		id = "wr_" .. n[1], name = n[2], slot = n[3], grade = n[4], rarity = n[5], class = n[6], mix = n[7], desc = n[8],
		source = if from == "drop" then "drop" else "quest", from = from, shop = from == "drop" and n[5] ~= "legendary",
		look = "acc_" .. n[10], themes = n[11], act = n[12], named = from ~= "drop" or nil, color = look.color,
	})
	if Wearables.FROM[from] then
		table.insert(Wearables.FROM[from], w.id)
	end
end

for _, n in JOURNAL do
	local w = add({
		id = n[1],
		name = n[2],
		slot = n[3],
		grade = n[4],
		rarity = n[5],
		class = n[6],
		mix = n[7],
		desc = n[8],
		synergy = n[9],
		source = "quest",
		shop = false,
		named = true,
		quest = true,
		journal = true,
		look = JOURNAL_LOOK[n[1]],
		color = { 200, 170, 110 },
	})
	table.insert(Wearables.JOURNAL, w.id)
end
-- (what a childhood leaves you: Hunter/WearablesKid, handed over in the street by whoever was there)
Wearables.KID = {}
for _, n in KidWear.PIECES do
	local w = add({
		id = n[1], name = n[2], slot = n[3], grade = 1, rarity = "uncommon", class = "any", mix = n[4], desc = n[5],
		source = "quest", shop = false, named = true, quest = true, look = if type(n[6]) == "string" then n[6] else "acc_" .. string.sub(n[1], 4),
		color = if type(n[6]) == "table" then n[6].color else { 200, 70, 74 },
	})
	table.insert(Wearables.KID, w.id)
end

Wearables.list = list
Wearables.byId = byId
Wearables.sets = sets
Wearables.setById = setById
function Wearables.find(id: any): any
	return if type(id) == "string" then byId[id] else nil
end
function Wearables.isWearable(id: any): boolean
	return type(id) == "string" and byId[id] ~= nil
end

-- ── a piece's numbers ──────────────────────────────────────────────────────
function Wearables.budget(w: any): number
	return math.floor(Wearables.BUDGET[w.grade] * (Wearables.RARITY_BUDGET[w.rarity] or 1) + 0.5)
end
-- its budget, spent on its mix (3 : 2 : 1 ...); what's left goes to the first 1-point key
function Wearables.points(w: any): { [string]: number }
	if w.give then
		return {}
	end
	local budget = Wearables.budget(w)
	local weights, total = {}, 0
	for i in w.mix do
		weights[i] = if i == 1 then 3 elseif i == 2 then 2 else 1
		total += weights[i]
	end
	local units: { [string]: number } = {}
	local spent = 0
	for i, k in w.mix do
		local cost = Wearables.COST[k] or 1
		local u = math.min(math.floor(budget * weights[i] / total / cost + 0.5), math.floor((budget - spent) / cost))
		u = math.max(0, u)
		units[k] = (units[k] or 0) + u
		spent += u * cost
	end
	local left = budget - spent
	for _, k in w.mix do
		if (Wearables.COST[k] or 1) == 1 and left > 0 then
			units[k] += left
			left = 0
		end
	end
	return units
end
function Wearables.score(w: any): number
	local n = 0
	for k, u in Wearables.points(w) do
		n += u * (Wearables.COST[k] or 1)
	end
	return n
end

-- what's worn, capped as a whole (hit chance, damage taken, one element)
Wearables.CAPS = { heads = 15, guard = 0.70, resist = 0.6 }
Wearables.RESIST_UNIT = 0.03
Wearables.STATUS_EVERY = 5
Wearables.VIT_HEALTH = 3

-- a bonus in the engine's terms: Vitality worn is max Vitality (it's the body, not a check),
-- hit chance and damage taken are worn fields (wearHeads, wearGuard) so the caps hold
function Wearables.norm(b: any): any
	if type(b) ~= "table" then
		return b
	end
	local out = table.clone(b)
	if b.wear then
		out.wear = table.clone(b.wear)
		local v = out.wear.vitality
		if v then
			out.wear.vitality = nil
			out.maxHealth = (out.maxHealth or 0) + v * Wearables.VIT_HEALTH
		end
		if next(out.wear) == nil then
			out.wear = nil
		end
	end
	if b.heads then
		out.wearHeads = (out.wearHeads or 0) + b.heads
		out.heads = nil
	end
	if b.toughness then
		out.wearGuard = (out.wearGuard or 1) * b.toughness
		out.toughness = nil
	end
	return out
end

-- the numbers the engine reads (a gear def's fields), from the points
function Wearables.stats(w: any): any
	if w.give then
		return Wearables.norm(w.give)
	end
	local out: any = {}
	for k, u in Wearables.points(w) do
		if u > 0 then
			local stat = Wearables.STAT_KEY[k]
			local el = Wearables.ELEMENTS[k]
			if stat then
				out.wear = out.wear or {}
				out.wear[stat] = (out.wear[stat] or 0) + u
			elseif k == "crit" then
				out.heads = (out.heads or 0) + u
				out.live = out.live or {}
				out.live.crit = (out.live.crit or 0) + 0.01 * u
			elseif k == "critDmg" then
				out.live = out.live or {}
				out.live.critMult = (out.live.critMult or 0) + 0.03 * u
			elseif k == "hp" then
				out.maxHealth = (out.maxHealth or 0) + 4 * u
				out.live = out.live or {}
				out.live.hp = (out.live.hp or 0) + 0.015 * u
			elseif k == "mana" then
				out.mana = (out.mana or 0) + 5 * u
			elseif k == "regen" then
				out.manaRegen = (out.manaRegen or 0) + 0.03 * u
			elseif k == "guard" then
				out.toughness = (out.toughness or 1) * (1 - 0.02 * u)
			elseif el then
				out.resistLive = out.resistLive or {}
				out.resistLive[el] = (out.resistLive[el] or 0) + Wearables.RESIST_UNIT * u
				local st = Wearables.ELEMENT_STATUS[el]
				local r = math.floor(u / Wearables.STATUS_EVERY)
				if st and r > 0 then
					out.resist = out.resist or {}
					out.resist[st] = (out.resist[st] or 0) + r
				end
			end
		end
	end
	if out.toughness then
		out.toughness = math.floor(out.toughness * 1000 + 0.5) / 1000
	end
	for k, v in out.live or {} do
		out.live[k] = math.floor(v * 1000 + 0.5) / 1000
	end
	for k, v in out.resistLive or {} do
		out.resistLive[k] = math.floor(v * 1000 + 0.5) / 1000
	end
	return Wearables.norm(out)
end

-- a bonus (a piece's stats, a set's tier, a synergy) in words
local function pct(x: number): string
	local n = math.floor(x * 1000 + 0.5) / 10
	return (if n == math.floor(n) or n >= 10 then tostring(math.floor(n + 0.5)) else string.format("%.1f", n)) .. "%"
end
local STAT_ORDER = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
function Wearables.bonusText(b: any): string
	local parts = {}
	for _, stat in STAT_ORDER do
		local n = b.wear and b.wear[stat]
		if n and n ~= 0 then
			table.insert(parts, string.format("+%d %s", n, Builds.NAMES[stat]))
		end
	end
	for stat, v in b.clash or {} do
		if (v.base or 0) > 0 then
			table.insert(parts, string.format("+%d Attack with %s", v.base, Builds.NAMES[stat] or stat))
		end
		if (v.coinPower or 0) > 0 then
			table.insert(parts, string.format("+%d power per strike with %s", v.coinPower, Builds.NAMES[stat] or stat))
		end
	end
	if b.fight then
		if (b.fight.coins or 0) > 0 then
			table.insert(parts, string.format("+%d strike in every exchange", b.fight.coins))
		end
		if (b.fight.base or 0) > 0 then
			table.insert(parts, string.format("+%d Attack in fights", b.fight.base))
		end
	end
	local heads = (b.heads or 0) + (b.wearHeads or 0)
	if heads > 0 then
		table.insert(parts, string.format("+%d%% hit chance", heads))
	end
	local guard = (b.toughness or 1) * (b.wearGuard or 1)
	if guard < 1 then
		table.insert(parts, pct(1 - guard) .. " less damage taken")
	end
	if (b.maxHealth or 0) > 0 then
		table.insert(parts, string.format("+%d max Vitality", b.maxHealth))
	end
	if (b.mana or 0) > 0 then
		table.insert(parts, string.format("+%d max MP", b.mana))
	end
	if (b.manaRegen or 0) > 0 then
		table.insert(parts, "MP comes back " .. pct(b.manaRegen) .. " faster")
	end
	local els = {}
	for el in b.resistLive or {} do
		table.insert(els, el)
	end
	table.sort(els)
	for _, el in els do
		table.insert(parts, pct(b.resistLive[el]) .. " less " .. (Wearables.ELEMENT_NAMES[el] or el) .. " damage")
	end
	local L = b.live or {}
	if L.dmg then
		table.insert(parts, "+" .. pct(L.dmg) .. " damage")
	end
	if L.skill then
		table.insert(parts, "+" .. pct(L.skill) .. " skill damage")
	end
	if L.crit and heads == 0 then
		table.insert(parts, "+" .. pct(L.crit) .. " crit chance")
	elseif L.crit and math.abs(L.crit * 100 - heads) > 0.5 then
		table.insert(parts, "+" .. pct(L.crit) .. " crit chance in the city")
	end
	if L.critMult then
		table.insert(parts, "crits " .. pct(L.critMult) .. " harder")
	end
	if L.rage then
		table.insert(parts, "up to " .. pct(L.rage) .. " more damage as Health falls")
	end
	if L.execute then
		table.insert(parts, pct(L.execute) .. " more damage to the nearly beaten")
	end
	if L.haste then
		table.insert(parts, "blows " .. pct(L.haste) .. " faster")
	end
	if L.cool then
		table.insert(parts, "cooldowns " .. pct(L.cool) .. " shorter")
	end
	if L.hp then
		table.insert(parts, "+" .. pct(L.hp) .. " Health in the city")
	end
	if L.speed then
		table.insert(parts, "+" .. pct(L.speed) .. " speed")
	end
	if L.heal then
		table.insert(parts, "heals " .. pct(L.heal) .. " stronger")
	end
	if L.reflect then
		table.insert(parts, pct(L.reflect) .. " of a blow taken goes back")
	end
	if L.fortune then
		table.insert(parts, "+" .. pct(L.fortune) .. " crystals from pickups and chests")
	end
	if b.act then
		table.insert(parts, GateWear.actText(b.act))
	end
	return table.concat(parts, ", ")
end

-- the engine's fields for a bonus: agility, luck and charisma also count where speed, luck and
-- charm are read (Sim:speedOf / luckOf / charmOf)
local function engineFields(b: any): any
	local out = table.clone(b)
	if b.wear then
		out.speed = b.wear.agility
		out.luck = b.wear.luck
		out.charm = b.wear.charisma
	end
	return out
end

-- a synergy's bonus: the archetype's key stat and a little damage in the city
function Wearables.synergyBonus(w: any): any
	local a = Builds.byId[w.synergy or ""]
	if not a then
		return nil
	end
	local stat = a.stats[1] or Builds.CLASS_MAIN[a.class]
	if a.default then
		stat = Builds.CLASS_MAIN[a.class]
	end
	local n = 2 + w.grade
	return Wearables.norm({ wear = { [stat] = n }, live = { dmg = 0.02 + 0.01 * w.grade } })
end

-- ── the look (Hunter/Accessories) ─────────────────────────────────────────
local CLASS_OF_STAT = { str = "fighter", int = "mage", agi = "assassin", vit = "tanker", mp = "healer" }
local visualCache: { [string]: any } = {}
-- the nearest of the looks at these spots: its class first, then the nearest grade
local function nearest(w: any, slots: { string }, used: { string }?): string?
	local class = if w.class ~= "any" then w.class else (CLASS_OF_STAT[w.mix[1]] or "any")
	local best, bestScore = nil, math.huge
	for _, a in Accessories.list or {} do
		local at = table.find(slots, a.spot or a.slot)
		if at and not (used and table.find(used, a.id)) then
			local g = (Accessories.GRADE_OF and Accessories.GRADE_OF[a.grade]) or 1
			local score = (at - 1) * 1000 + math.abs(g - w.grade) * 10 + (if a.class == class then 0 elseif a.class == "any" then 25 else 50) + (Builds.hashOf(w.id .. a.id) % 7)
			if score < bestScore then
				best, bestScore = a, score
			end
		end
	end
	return if best then best.id else nil
end
-- the accessory a wearable shows as: one named for it ("acc_" .. its id without "wr_" or "jr_"), or the
-- closest of its body slot (its class first, then the nearest grade); nil when the slot has
-- nothing yet
function Wearables.visualOf(w: any, taken: { [string]: boolean }?, used: { string }?): string?
	if not w then
		return nil
	end
	if taken then
		-- (its own look's place is taken by another piece: the nearest look it can have elsewhere)
		for _, spot in Wearables.VISUAL_SLOTS[w.slot] or {} do
			if not taken[spot] then
				return nearest(w, { spot }, used)
			end
		end
		return nil
	end
	local hit = visualCache[w.id]
	if hit ~= nil then
		return hit or nil
	end
	if not Accessories then
		return nil
	end
	local slots = Wearables.VISUAL_SLOTS[w.slot] or {}
	local own = (w.look and Accessories.find(w.look)) or Accessories.find("acc_" .. string.sub(w.id, 4))
	if own and table.find(slots, own.spot or own.slot) then
		visualCache[w.id] = own.id
		return own.id
	end
	local best = nearest(w, slots)
	visualCache[w.id] = best or false
	return best
end

-- a hint for whoever draws a new look: what it is and its colours
local LOOK_KIND = { cape = "cape", feet = "boots", head = "circlet", face = "mask", neck = "pendant", ear = "earring", wrists = "bracer", hands = "gloves", waist = "belt", back = "cloak", shoulders = "pads", arms = "band", chest = "rig", legs = "strap", aura = "aura", ring = "ring" }
function Wearables.lookOf(w: any): any
	return { slot = w.slot, kind = LOOK_KIND[w.slot], color = w.color, rarity = w.rarity }
end

-- ── worth and prices ───────────────────────────────────────────────────────
function Wearables.worth(id: any): number
	local w = Wearables.find(id)
	if not w then
		return 0
	end
	return math.max(1, math.floor(Wearables.WORTH[w.grade] * (Wearables.RARITY_WORTH[w.rarity] or 1) + 0.5))
end
function Wearables.price(id: any): number
	return math.max(1, math.floor(Wearables.worth(id) * Wearables.SHOP_MARKUP + 0.5))
end
function Wearables.sellValue(id: any): number
	return math.max(1, math.floor(Wearables.worth(id) * Wearables.SELL_BACK + 0.5))
end

-- who may wear it: E and D-grade, or Common, anyone; the rest a Hunter of the grade below or up
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
function Wearables.requires(w: any): any?
	if w.grade <= 2 then
		return nil
	end
	local forms = {}
	for i = math.max(1, w.grade - 1), 6 do
		table.insert(forms, HUNTERS[i])
	end
	return { form = forms }
end

function Wearables.effect(w: any): string
	local s = Wearables.bonusText(Wearables.stats(w))
	local syn = Wearables.synergyBonus(w)
	local a = w.synergy and Builds.byId[w.synergy]
	if syn and a then
		s ..= ". " .. a.name .. " synergy: " .. Wearables.bonusText(syn)
	end
	if w.act then
		s ..= ". " .. GateWear.actText(w.act)
	end
	return s .. "."
end

-- the gear items for the engine (pack.gear): every wearable, never sold at a Workshop
function Wearables.gearList(): { any }
	local out = {}
	for _, w in list do
		local s = Wearables.stats(w)
		local set = w.set and setById[w.set]
		local item = engineFields(s)
		item.id = w.id
		item.name = w.name
		item.slot = w.slot
		item.price = 0
		item.unique = true
		item.minAge = 12
		item.rarity = w.rarity
		item.desc = w.desc .. " (" .. w.gradeLetter .. "-grade " .. string.lower(Wearables.KIND_NAMES[w.slot]) .. " piece)"
		item.effect = Wearables.effect(w)
		item.requires = Wearables.requires(w)
		item.set = w.set
		item.value = Wearables.sellValue(w.id)
		item.wearable = { grade = w.grade, kind = w.slot, class = w.class, synergy = w.synergy, setName = set and set.name, visual = Wearables.visualOf(w), worth = Wearables.worth(w.id) }
		table.insert(out, item)
	end
	return out
end

-- the sets as the engine reads them (pack.gear.sets): tiers at 2, 3, 4 or 5 pieces
function Wearables.setDefs(): { [string]: any }
	local out = {}
	for _, s in sets do
		local tiers = {}
		local ns = {}
		for n in s.tiers do
			table.insert(ns, n)
		end
		table.sort(ns)
		for _, n in ns do
			local b = engineFields(Wearables.norm(s.tiers[n]))
			b.desc = Wearables.bonusText(b) .. "."
			table.insert(tiers, { n = n, bonus = b })
		end
		out[s.id] = { name = s.name, desc = s.desc, tiers = tiers, size = #s.pieces, wearable = true }
	end
	return out
end

-- ── drops ──────────────────────────────────────────────────────────────────
-- the pools: [grade][rarity] = { ids } of pieces that drop at a Gate; bossPool[grade]
local dropPool: { [number]: { [string]: { string } } } = {}
local bossPool: { [number]: { string } } = {}
local themePool: { [string]: { any } } = {}
local bodyPool: { { string } } = { {}, {}, {}, {}, {}, {} }
for g = 1, 6 do
	dropPool[g] = {}
	for _, r in RARITIES do
		dropPool[g][r] = {}
	end
	bossPool[g] = {}
end
for _, w in list do
	if w.source == "boss" then
		table.insert(bossPool[w.grade], w.id)
	elseif w.source == "body" then
		table.insert(bodyPool[w.grade], w.id)
	elseif w.source ~= "quest" then
		table.insert(dropPool[w.grade][w.rarity], w.id)
	end
end
for _, s in sets do
	for _, t in (s.theme ~= "body" and s.themes) or {} do
		themePool[t] = themePool[t] or {}
		table.insert(themePool[t], s)
	end
end
for _, w in list do
	for _, t in w.themes or {} do
		if w.source == "drop" then
			themePool[t] = themePool[t] or {}
			table.insert(themePool[t], { grade = w.grade, pieces = { w.id } })
		end
	end
end
Wearables.dropPool = dropPool
Wearables.bossPool = bossPool

local function pick(rand: () -> number, ids: { string }): string?
	if #ids == 0 then
		return nil
	end
	return ids[math.clamp(math.floor(rand() * #ids) + 1, 1, #ids)]
end

-- a piece's weight in a drop of a grade (Wearables.ODDS.rarity by its rarity). However many Legendaries a
-- grade has, together they are never more than ODDS.legends of what it drops: a new one makes the list
-- longer, not the find commoner
local function rarityWeight(r: string, g: number): number
	local w = Wearables.ODDS.rarity[Wearables.RARITY_RANK[r] or 1] or 1
	if r == "legendary" then
		local others = 0
		for _, o in RARITIES do
			if o ~= r then
				others += #dropPool[g][o] * (Wearables.ODDS.rarity[Wearables.RARITY_RANK[o] or 1] or 1)
			end
		end
		local most = Wearables.ODDS.legends / (1 - Wearables.ODDS.legends) * others
		if others > 0 and #dropPool[g][r] * w > most then
			return most / #dropPool[g][r]
		end
	end
	return w
end

-- the chance of each rarity in a drop of a grade: { { rarity, p } }, Common first, only the
-- rarities the grade has (exact: what Wearables.pieceAt does)
function Wearables.rarityOdds(grade: number): { any }
	local g = math.clamp(math.floor(grade), 1, 6)
	local total = 0
	for _, r in RARITIES do
		total += #dropPool[g][r] * rarityWeight(r, g)
	end
	local out = {}
	for _, r in RARITIES do
		local n = #dropPool[g][r]
		if n > 0 then
			table.insert(out, { rarity = r, p = n * rarityWeight(r, g) / total })
		end
	end
	return out
end

-- a piece of a grade (not a boss's or a quest's): each weighs by its rarity
function Wearables.pieceAt(rand: () -> number, grade: number): string?
	local g = math.clamp(math.floor(grade), 1, 6)
	local total = 0
	for _, r in RARITIES do
		total += #dropPool[g][r] * rarityWeight(r, g)
	end
	if total <= 0 then
		return nil
	end
	local x = rand() * total
	for _, r in RARITIES do
		local ids = dropPool[g][r]
		local each = rarityWeight(r, g)
		local w = #ids * each
		if w > 0 then
			if x < w then
				return ids[math.clamp(math.floor(x / each) + 1, 1, #ids)]
			end
			x -= w
		end
	end
	local last = dropPool[g][RARITIES[#RARITIES]]
	return pick(rand, if #last > 0 then last else dropPool[g].epic)
end

-- kind: "gate" | "boss" | "chest"; theme: a walked Gate's theme (server/HunterLive/DungeonBuilder)
-- returns a wearable id, or nil (no drop)
function Wearables.rollDrop(rand: () -> number, rank: number, kind: string, theme: string?): string?
	local O = Wearables.ODDS
	local chance = if kind == "boss" then O.boss elseif kind == "chest" then O.chest else O.gate
	if rand() >= chance then
		return nil
	end
	if rand() < Drops.body(rank) then
		-- (body gear: half the time one of this kind of Gate's own set, when it has one)
		local g = Drops.grade(rank, rand(), if kind == "boss" then "boss" else nil)
		local own = {}
		for _, s in sets do
			if s.theme == "body" and s.grade == g and theme and table.find(s.themes, theme) then
				for _, id in s.pieces do
					table.insert(own, id)
				end
			end
		end
		return pick(rand, if #own > 0 and rand() < 0.5 then own else bodyPool[g])
	end
	local grade = math.clamp(math.floor(rank), 1, 6)
	if grade > 1 and rand() < O.lower then
		grade -= 1
	end
	if kind == "boss" and #bossPool[grade] > 0 and rand() < O.bossSet then
		return pick(rand, bossPool[grade])
	end
	if theme and themePool[theme] and rand() < O.themeSet then
		local opts = {}
		for _, s in themePool[theme] do
			if math.abs(s.grade - grade) <= 1 then
				for _, id in s.pieces do
					table.insert(opts, id)
				end
			end
		end
		if #opts > 0 then
			return pick(rand, opts)
		end
	end
	return Wearables.pieceAt(rand, grade)
end

-- the element a monster's blows carry (for a worn resist in the walked city): its own, or
-- what its family, name and moves say; nil for plain blows
local EL_WORDS = {
	{ "fire", { "fire", "flame", "ember", "inferno", "magma", "lava", "meteor", "burn", "salamander", "firepot" } },
	{ "frost", { "frost", "ice", "snow", "blizzard", "glacier", "cold", "yeti" } },
	{ "lightning", { "lightning", "storm", "thunder", "shock", "spark", "static" } },
	{ "venom", { "venom", "poison", "acid", "toxic", "spit", "sting", "spider", "naga", "serpent", "swamp", "lizard", "mire" } },
	{ "void", { "void", "shadow", "dark", "curse", "wraith", "lich", "undead", "ghost", "bone", "crypt", "drain" } },
}
local elementCache: { [string]: any } = {}
function Wearables.elementOfMonster(def: any): string?
	if type(def) ~= "table" then
		return nil
	end
	local key = tostring(def.id or def.name or "")
	local hit = elementCache[key]
	if hit ~= nil then
		return hit or nil
	end
	local words = { tostring(def.b and def.b.element or ""), tostring(def.element or ""), tostring(def.family or ""), key }
	for _, sp in def.sp or {} do
		table.insert(words, tostring(sp))
	end
	table.insert(words, tostring(def.atk or ""))
	local found: string? = nil
	for _, row in EL_WORDS do
		for _, w in words do
			local lw = string.lower(w)
			for _, word in row[2] do
				if string.find(lw, word, 1, true) then
					found = row[1]
					break
				end
			end
			if found then
				break
			end
		end
		if found then
			break
		end
	end
	elementCache[key] = found or false
	return found
end

-- the odds, in words, for the gear page
function Wearables.oddsLines(): { string }
	local O = Wearables.ODDS
	local out = {
		string.format("A Gate's spoils: %s chance of a wearable (a boss room %s), of the Gate's grade (%s of the time one lower).", pct(O.gate), pct(O.boss), pct(O.lower)),
		string.format("A chest in a walked Gate: %s. In a Gate with a theme, %s of those are its own set.", pct(O.chest), pct(O.themeSet)),
		string.format("A boss room's piece is from that grade's boss set %s of the time.", pct(O.bossSet)),
	}
	do
		local parts = {}
		for g = 1, 6 do
			table.insert(parts, string.format("%s %s", Wearables.GRADES[g], pct(Drops.body(g))))
		end
		table.insert(out, "Of what drops, this much is body gear (shoulders, arms, chest, legs, aura): " .. table.concat(parts, " · ") .. ". The higher its grade the rarer it is; half of it comes from the kind of Gate you're in.")
	end
	-- the rarity of the rest, by grade
	for g = 1, 6 do
		local parts = {}
		for _, row in Wearables.rarityOdds(g) do
			local p = row.p * 100
			table.insert(parts, string.format(if p < 10 then "%s %.1f%%" else "%s %.0f%%", Wearables.RARITY_NAMES[row.rarity], p))
		end
		table.insert(out, string.format("%s-grade rarity: %s.", Wearables.GRADES[g], table.concat(parts, " · ")))
	end
	table.insert(out, "Nothing is sold for Robux, and nothing changes these odds.")
	return out
end

-- ── the economy table (tests/wearables_check prints it) ────────────────────
function Wearables.economyTable(): { any }
	local okF, Forge = pcall(function()
		return require(script.Parent:WaitForChild("Forge")) :: any
	end)
	local out = {}
	for g = 1, 6 do
		local income = if okF and Forge then Forge.incomePerHour(g) else 0
		local row = { grade = Wearables.GRADES[g], income = income, weapon = if okF and Forge then Forge.ECONOMY.worth[g] else 0 }
		for _, r in RARITIES do
			local worth = math.max(1, math.floor(Wearables.WORTH[g] * Wearables.RARITY_WORTH[r] + 0.5))
			row[r] = worth
		end
		row.shopTop = math.floor(row.epic * Wearables.SHOP_MARKUP + 0.5)
		row.shopLow = math.floor(row.common * Wearables.SHOP_MARKUP + 0.5)
		table.insert(out, row)
	end
	return out
end

-- ── the life's side (pack.wearables) ───────────────────────────────────────
local hooks = {}
Wearables.hooks = hooks
hooks.isWearable = Wearables.isWearable
hooks.find = Wearables.find
hooks.Builds = Builds
hooks.Wearables = Wearables

local function wardrobe(life: any): { string }
	if type(life.wardrobe) ~= "table" then
		life.wardrobe = {}
	end
	return life.wardrobe
end
hooks.wardrobe = wardrobe

-- the slot a piece goes in: the one it's in now, or an empty one of its kind, or the first
local function slotFor(life: any, w: any, want: string?): (string, boolean)
	local slots = KIND_SLOTS[w.slot] or { w.slot }
	if want and table.find(slots, want) then
		return want, life.gear == nil or life.gear[want] == nil
	end
	for _, s in slots do
		if life.gear == nil or life.gear[s] == nil then
			return s, true
		end
	end
	return slots[1], false
end
hooks.slotFor = slotFor

local function aOrAn(word: string): string
	local first = string.lower(string.sub(word, 1, 1))
	return (if string.find("aeiou", first, 1, true) then "an " else "a ") .. word
end

local function canWear(sim: any, life: any, w: any): (boolean, string?)
	if life.age < 12 then
		return false, "Age 12+"
	end
	local req = Wearables.requires(w)
	if req and sim.pack then
		local Conditions = sim.conditionsModule
		if Conditions then
			return Conditions.check(req, life, sim.pack, { noChance = true })
		end
		local form = life.form
		if not table.find(req.form, form) then
			return false, w.gradeLetter .. "-grade: a " .. Wearables.GRADES[math.max(1, w.grade - 1)] .. "-rank Hunter or better"
		end
	end
	return true, nil
end
hooks.canWear = canWear

-- a piece is given (a drop, a quest, a purchase, the Auction House): it's worn if its slot is
-- empty and it may be worn, else it goes in the wardrobe; a full wardrobe sells it to a broker
function hooks.give(sim: any, life: any, id: string, extra: { any }?, how: string?): boolean
	local w = Wearables.find(id)
	if not w then
		return false
	end
	life.gear = life.gear or {}
	local slot, free = slotFor(life, w)
	local ok = canWear(sim, life, w)
	if free and ok then
		life.gear[slot] = id
		if extra then
			table.insert(extra, { kind = "system", tone = "good", text = string.format("%s: %s (%s %s-grade). You're wearing it.", how or "Wearable", w.name, Wearables.RARITY_NAMES[w.rarity], w.gradeLetter) })
		end
		return true
	end
	local wr = wardrobe(life)
	if #wr >= Wearables.cap(life) then
		local pay = Wearables.sellValue(id)
		life.money += pay
		if extra then
			table.insert(extra, { kind = "system", soldId = id, text = string.format("%s: %s. Your wardrobe is full: a broker took it for %s.", how or "Wearable", w.name, cash(pay)) })
		end
		return true
	end
	table.insert(wr, id)
	if extra then
		table.insert(extra, { kind = "system", tone = "good", text = string.format("%s: %s (%s %s-grade). It's in your wardrobe (the gear page).", how or "Wearable", w.name, Wearables.RARITY_NAMES[w.rarity], w.gradeLetter) })
	end
	return true
end

-- put on a piece from the wardrobe (into `slot`, or the best one of its kind); what was there
-- goes back in the wardrobe
function hooks.equip(sim: any, life: any, id: string, want: string?): (boolean, string?)
	local w = Wearables.find(id)
	local wr = wardrobe(life)
	local at = table.find(wr, id)
	if not w or not at then
		return false, "That isn't in your wardrobe."
	end
	local ok, why = canWear(sim, life, w)
	if not ok then
		return false, why or "You can't wear that yet."
	end
	life.gear = life.gear or {}
	local slot = slotFor(life, w, want)
	local old = life.gear[slot]
	table.remove(wr, at)
	life.gear[slot] = id
	if old then
		table.insert(wr, old)
	end
	return true, slot
end

-- take a piece off (into the wardrobe)
function hooks.remove(sim: any, life: any, slot: string): (boolean, string?)
	if not SLOT_KIND[slot] then
		return false, "Not a wearable slot."
	end
	local id = life.gear and life.gear[slot]
	if not id or not Wearables.find(id) then
		return false, "Nothing worn there."
	end
	local wr = wardrobe(life)
	if #wr >= Wearables.cap(life) then
		return false, "Your wardrobe is full."
	end
	life.gear[slot] = nil
	table.insert(wr, id)
	return true, nil
end

-- sell a piece from the wardrobe to the Jeweller
function hooks.sell(sim: any, life: any, id: string): (number?, string?)
	local wr = wardrobe(life)
	local at = table.find(wr, id)
	if not at then
		return nil, "That isn't in your wardrobe."
	end
	table.remove(wr, at)
	local pay = Wearables.sellValue(id)
	life.money += pay
	return pay, nil
end

-- WHAT A PIECE IS WORTH TO YOU: its numbers in points (the budget's own prices above), your build's
-- main stat for more, a stat it's weak in for less. Only to tell two pieces apart: nothing reads it
-- in a fight
local LIVE_POINT = { crit = 300, critMult = 33, hp = 66, dmg = 200, skill = 150, haste = 200, cool = 200, speed = 120, dodge = 200, heal = 80, fortune = 60, reflect = 60, execute = 60 }
local function pointsOf(bonus: any, class: string?, build: any): number
	if type(bonus) ~= "table" then
		return 0
	end
	local main = class and Builds.CLASS_MAIN[class]
	local n = 0
	for stat, v in bonus.wear or {} do
		local much = if stat == main or (build and stat == build.p) then 1.6 elseif build and stat == build.s then 1.25 elseif build and stat == build.w then 0.6 elseif stat == "charisma" or stat == "luck" then 0.6 else 0.9
		n += v * much
	end
	local live = bonus.live or {}
	for k, v in live do
		if type(v) == "number" then
			n += v * (LIVE_POINT[k] or 0) * (if k == "heal" and class == "healer" then 2.5 else 1)
		end
	end
	if not live.hp then
		n += (bonus.maxHealth or 0) / 4
	end
	local caster = if class == "mage" or class == "healer" then 1.3 else 0.8
	n += (bonus.mana or 0) / 5 * caster + (bonus.manaRegen or 0) / 0.03 * caster
	n += (1 - (bonus.wearGuard or bonus.toughness or 1)) * 150
	for _, v in bonus.resistLive or {} do
		n += v / 0.03 * 0.4
	end
	return n
end
local function classOf(life: any): string?
	local b = type(life.build) == "table" and life.build or nil
	local a = b and Builds.byId[b.arch or ""]
	return a and a.class or nil
end
function hooks.score(life: any, w: any): number
	local b = type(life.build) == "table" and life.build or nil
	local n = pointsOf(Wearables.stats(w), classOf(life), b)
	if b and w.synergy and b.arch == w.synergy then
		n += pointsOf(Wearables.synergyBonus(w), classOf(life), b)
	end
	return n
end
-- the best of what's owned, place by place, the sets' bonuses counted: from what's on, one swap at a
-- time, only while it gets better (so it never leaves you worse off). -> { [slot]: id }, how many change
function hooks.best(sim: any, life: any): ({ [string]: string }, number)
	local on: { [string]: string } = {}
	local free: { [string]: number } = {} -- (a piece in the bag, how many of it)
	local score: { [string]: number } = {}
	local function known(id: string)
		if not score[id] then
			score[id] = hooks.score(life, byId[id])
		end
	end
	for _, s in Wearables.SLOTS do
		local id = life.gear and life.gear[s.id]
		if Wearables.find(id) then
			on[s.id] = id
			known(id)
		end
	end
	local kinds: { [string]: { string } } = {}
	for _, id in wardrobe(life) do
		local w = Wearables.find(id)
		if w and canWear(sim, life, w) then
			known(id)
			if not free[id] then
				kinds[w.slot] = kinds[w.slot] or {}
				table.insert(kinds[w.slot], id)
			end
			free[id] = (free[id] or 0) + 1
		end
	end
	if next(free) == nil then
		return on, 0
	end
	local class, build = classOf(life), if type(life.build) == "table" then life.build else nil
	local tier: { [string]: number } = {}
	local function total(): number
		local n, sets_, seen = 0, {}, {}
		for _, id in on do
			n += score[id]
			local set = byId[id].set
			if set and not seen[id] then
				seen[id] = true
				sets_[set] = (sets_[set] or 0) + 1
			end
		end
		for id, k in sets_ do
			for need, bonus in setById[id].tiers do
				if k >= need then
					local key = id .. need
					tier[key] = tier[key] or pointsOf(Wearables.norm(bonus), class, build)
					n += tier[key]
				end
			end
		end
		return n
	end
	local now = total()
	for _ = 1, 4 do
		local better = false
		for _, s in Wearables.SLOTS do
			for _, id in kinds[s.kind] or {} do
				if (free[id] or 0) > 0 then
					local was = on[s.id]
					on[s.id] = id
					local t = total()
					if t > now + 0.05 then
						now, better = t, true
						free[id] -= 1
						if was then
							if free[was] == nil then
								kinds[s.kind] = kinds[s.kind] or {}
								table.insert(kinds[s.kind], was)
							end
							free[was] = (free[was] or 0) + 1
						end
					else
						on[s.id] = was
					end
				end
			end
		end
		if not better then
			break
		end
	end
	local changed = 0
	for _, s in Wearables.SLOTS do
		if on[s.id] ~= (life.gear and life.gear[s.id]) and on[s.id] then
			changed += 1
		end
	end
	return on, changed
end
-- put the best on, all in one go; what was there goes in the wardrobe
function hooks.wearBest(sim: any, life: any): number
	local best, n = hooks.best(sim, life)
	if n == 0 then
		return 0
	end
	life.gear = life.gear or {}
	local wr = wardrobe(life)
	for _, s in Wearables.SLOTS do
		local was = life.gear[s.id]
		if best[s.id] and best[s.id] ~= was and Wearables.find(was) then
			table.insert(wr, was)
		end
	end
	for _, s in Wearables.SLOTS do
		local id = best[s.id]
		if id and id ~= life.gear[s.id] then
			local at = table.find(wr, id)
			if at then
				table.remove(wr, at)
				life.gear[s.id] = id
			end
		end
	end
	return n
end

-- the Jeweller's stock this year: ten pieces it would sell this life, by its rank. (Seven of them you
-- can wear today, made for your class or for anyone, each for another place while there are places
-- left; the rest are whatever came in, one grade up at most: something to save for)
function hooks.stock(sim: any, life: any): { string }
	local rank = 0
	local form = sim.pack and sim.pack.forms and sim.pack.forms[life.form or ""]
	rank = (form and form.hunterRank) or 0
	local top = math.clamp(rank + 1, 2, 6)
	local pool = {}
	for _, w in list do
		if w.shop and w.grade <= top then
			table.insert(pool, w.id)
		end
	end
	table.sort(pool)
	local rand = Builds.rand(tostring(life.id) .. ":jeweller:" .. tostring(life.year or life.age or 0))
	local out = {}
	local class = classOf(life)
	local kinds: { [string]: boolean } = {}
	for n = 1, math.min(Wearables.SHOP_SIZE, #pool) do
		local from = pool
		if n <= 7 then
			from = {}
			for _, id in pool do
				local w = byId[id]
				-- (today's grades: yours, and the two under it. A piece may be worn from one rank below it)
				if not kinds[w.slot] and (w.class == "any" or class == nil or w.class == class) and w.grade <= math.max(1, math.min(6, rank + 1)) and w.grade >= rank - 1 and canWear(sim, life, w) then
					table.insert(from, id)
				end
			end
			if #from == 0 then
				from = pool
			end
		end
		local id = from[math.clamp(math.floor(rand() * #from) + 1, 1, #from)]
		kinds[byId[id].slot] = true
		table.remove(pool, table.find(pool, id) :: number)
		table.insert(out, id)
	end
	-- best first
	table.sort(out, function(a, b)
		local wa, wb = byId[a], byId[b]
		if wa.grade ~= wb.grade then
			return wa.grade > wb.grade
		end
		return Wearables.RARITY_RANK[wa.rarity] > Wearables.RARITY_RANK[wb.rarity]
	end)
	return out
end

function hooks.buy(sim: any, life: any, id: string): (boolean, string?)
	if not table.find(hooks.stock(sim, life), id) then
		return false, "The Jeweler doesn't have that this year."
	end
	if life.age < 12 then
		return false, "Age 12+"
	end
	local price = if sim.priceFor then sim:priceFor(life, Wearables.price(id)) else Wearables.price(id)
	if (life.money or 0) < price then
		return false, "Needs " .. cash(price)
	end
	if #wardrobe(life) >= Wearables.cap(life) then
		return false, "Your wardrobe is full."
	end
	life.money -= price
	hooks.give(sim, life, id, nil)
	return true, tostring(price)
end

-- the gear page's buttons (server/init.luau: wearEquip, wearRemove, wearBuy, wearSell):
-- what = "equip" { id, slot? } | "remove" { slot } | "buy" { id } | "sell" { id } | "best" {}
-- returns a report, or nil and why
function hooks.act(sim: any, life: any, what: string, payload: any): (any, string?)
	if not life.alive then
		return nil, "This life is over."
	end
	-- (a card waiting doesn't stop it, as with weapons (Engine/Sim.equipGear): the walked city keeps one
	-- waiting most of the time, and a helmet changes no choice already on the table. A run's minigame does.)
	if life.run then
		return nil, "Not now."
	end
	local id = type(payload) == "table" and payload.id or nil
	local slot = type(payload) == "table" and payload.slot or nil
	local w = Wearables.find(id)
	local text, tone = nil, nil
	if what == "equip" then
		if not w then
			return nil, "Unknown item."
		end
		local ok, res = hooks.equip(sim, life, id, if type(slot) == "string" then slot else nil)
		if not ok then
			return nil, res
		end
		text, tone = "You put on the " .. w.name .. ".", "good"
	elseif what == "remove" then
		if type(slot) ~= "string" then
			return nil, "Bad request."
		end
		local was = Wearables.find(life.gear and life.gear[slot])
		local ok, why = hooks.remove(sim, life, slot)
		if not ok then
			return nil, why
		end
		text = "You took off the " .. (if was then was.name else "piece") .. ". It's in your wardrobe."
	elseif what == "hide" then
		-- (Hide it / Show it: off the model, still worn)
		if type(slot) ~= "string" or not SLOT_KIND[slot] then
			return nil, "Bad request."
		end
		local it = Wearables.find(life.gear and life.gear[slot])
		if not it then
			return nil, "Nothing worn there."
		end
		life.wearHidden = if type(life.wearHidden) == "table" then life.wearHidden else {}
		life.wearHidden[slot] = if payload.on == true then true else nil
		text = if payload.on == true then "You keep the " .. it.name .. " out of sight. It still counts." else "The " .. it.name .. " shows again."
	elseif what == "buy" then
		if not w then
			return nil, "Unknown item."
		end
		local ok, res = hooks.buy(sim, life, id)
		if not ok then
			return nil, res
		end
		text, tone = string.format("The Jeweler wrapped up the %s for %s.", w.name, cash(res)), "good"
	elseif what == "sell" then
		if not w then
			return nil, "Unknown item."
		end
		local pay, why = hooks.sell(sim, life, id)
		if not pay then
			return nil, why
		end
		text = string.format("The Jeweler bought the %s for %s.", w.name, cash(pay))
	elseif what == "best" then
		local n = hooks.wearBest(sim, life)
		if n == 0 then
			return nil, "You already wear your best."
		end
		text, tone = if n == 1 then "You put on a better piece." else string.format("You put on %d better pieces.", n), "good"
	else
		return nil, "Bad request."
	end
	local report = sim.newReport()
	sim:push(life, report, { kind = "system", tone = tone, text = text })
	return report, nil
end

-- the archetype synergies that are on: one entry for each worn piece cut for this life's archetype
function hooks.synergies(sim: any, life: any): { any }
	local out = {}
	local b = life.build
	local arch = type(b) == "table" and b.arch
	if not arch or not life.gear then
		return out
	end
	local a = Builds.byId[arch]
	for _, s in Wearables.SLOTS do
		local w = Wearables.find(life.gear[s.id])
		if w and w.synergy == arch then
			local bonus = engineFields(Wearables.synergyBonus(w))
			bonus.desc = Wearables.bonusText(bonus) .. "."
			table.insert(out, { id = "syn_" .. w.id, name = (if a then a.name else arch) .. " synergy: " .. w.name, pieces = 1, bonus = bonus, synergy = true })
		end
	end
	return out
end

-- what's worn of a stat: pieces, set bonuses and synergies
function hooks.wornStat(sim: any, life: any, key: string): number
	local n = 0
	if not life.gear then
		return 0
	end
	local gear = sim.pack.gear
	for _, s in Wearables.SLOTS do
		local id = life.gear[s.id]
		local def = id and gear and gear[id]
		if def and def.wear then
			n += def.wear[key] or 0
		end
	end
	for _, st in sim:activeSets(life) do
		local w = st.bonus and st.bonus.wear
		if w then
			n += w[key] or 0
		end
	end
	return n
end

-- what the things somebody has on do in a fight (Hunter/WearablesGate ACTS; server/HunterLive/GateGear):
-- a small companion's own, and a set's once enough of its pieces are on
function Wearables.acts(life: any): { string }
	local out, n, seen = {}, {}, {}
	for _, s in Wearables.SLOTS do
		local w = type(life) == "table" and type(life.gear) == "table" and byId[life.gear[s.id]] or nil
		if w and not seen[w.id] then
			seen[w.id] = true
			if w.act then
				table.insert(out, w.act)
			end
			if w.set then
				n[w.set] = (n[w.set] or 0) + 1
			end
		end
	end
	for id, k in n do
		for need, b in setById[id].tiers do
			if b.act and k >= need then
				table.insert(out, b.act)
			end
		end
	end
	return out
end

-- everything worn that a clash reads (Sim:clashSides): pieces, set bonuses, synergies
--   stat     worn points of the stat being checked (Vitality: none, it's max Vitality)
--   heads    hit chance (capped at CAPS.heads)
--   base / coins / coinPower   a fight's bonuses (set bonuses with `fight`)
--   resist   { [status] = n } from set bonuses (a piece's own resist the engine reads itself)
function hooks.clash(sim: any, life: any, statKey: string?, fight: boolean?): any
	local out = { stat = 0, heads = 0, base = 0, coins = 0, coinPower = 0, resist = {} }
	if type(life.gear) ~= "table" then
		return out
	end
	local gear = sim.pack.gear
	local function add(b: any, isSet: boolean)
		if type(b) ~= "table" then
			return
		end
		if statKey and b.wear then
			out.stat += b.wear[statKey] or 0
		end
		out.heads += b.wearHeads or 0
		if fight and b.fight then
			out.base += b.fight.base or 0
			out.coins += b.fight.coins or 0
			out.coinPower += b.fight.coinPower or 0
		end
		if isSet then
			for st, n in b.resist or {} do
				out.resist[st] = (out.resist[st] or 0) + n
			end
		end
	end
	for _, s in Wearables.SLOTS do
		local id = life.gear[s.id]
		add(id and gear and gear[id], false)
	end
	for _, st in sim:activeSets(life) do
		add(st.bonus, true)
	end
	-- (the build points a Hunter Level gave, Hunter/Attributes: a trained stat is trained at the
	-- kitchen table too. Half of each, so a life's own years still count for most)
	if statKey and type(life.trained) == "table" then
		out.stat += math.floor((tonumber(life.trained[statKey]) or 0) / 2)
	end
	out.heads = math.min(Wearables.CAPS.heads, out.heads)
	return out
end

-- the damage-taken multiplier of what's worn (Sim:toughnessOf), no lower than CAPS.guard
function hooks.guard(sim: any, life: any): number
	if type(life.gear) ~= "table" then
		return 1
	end
	local m = 1
	local gear = sim.pack.gear
	for _, s in Wearables.SLOTS do
		local id = life.gear[s.id]
		local def = id and gear and gear[id]
		if def and type(def.wearGuard) == "number" then
			m *= def.wearGuard
		end
	end
	for _, st in sim:activeSets(life) do
		if st.bonus and type(st.bonus.wearGuard) == "number" then
			m *= st.bonus.wearGuard
		end
	end
	return math.max(Wearables.CAPS.guard, m)
end

-- a number the engine sums from set bonuses and synergies (max Vitality, MP, MP regen): the
-- pieces' own are gear fields the engine already reads
function hooks.setSum(sim: any, life: any, field: string): number
	local n = 0
	if type(life.gear) ~= "table" then
		return 0
	end
	for _, st in sim:activeSets(life) do
		local v = st.bonus and st.bonus[field]
		if type(v) == "number" then
			n += v
		end
	end
	return n
end

-- the walked city's numbers from what's worn, the sets, the synergies and the archetype
-- (server/HunterLive/init.luau buildLive applies them)
local LIVE_CAP = { dmg = 0.5, attack = 0.5, skill = 0.5, crit = 0.3, critMult = 1, haste = 0.3, cool = 0.3, hp = 0.6, speed = 0.25, heal = 0.6, rage = 0.5, execute = 0.6, reflect = 0.4, dodge = 2, fortune = 0.5 }
Wearables.LIVE_CAP = LIVE_CAP
function hooks.liveOf(sim: any, life: any): any
	local out: any = { resist = {}, stats = {} }
	local function addWear(W: any)
		for k, v in W or {} do
			if type(v) == "number" then
				out.stats[k] = (out.stats[k] or 0) + v
			end
		end
	end
	local function addLive(L: any)
		for k, v in L or {} do
			if type(v) == "number" then
				out[k] = (out[k] or 0) + v
			end
		end
	end
	local function addResist(R: any)
		for el, v in R or {} do
			out.resist[el] = math.min(Wearables.CAPS.resist, (out.resist[el] or 0) + v)
		end
	end
	local gear = sim.pack.gear
	for _, s in Wearables.SLOTS do
		local id = life.gear and life.gear[s.id]
		local def = id and gear and gear[id]
		if def then
			addLive(def.live)
			addResist(def.resistLive)
			addWear(def.wear)
		end
	end
	for _, st in sim:activeSets(life) do
		addLive(st.bonus and st.bonus.live)
		addResist(st.bonus and st.bonus.resistLive)
		addWear(st.bonus and st.bonus.wear)
	end
	local b = life.build
	local a = type(b) == "table" and b.arch and Builds.byId[b.arch]
	if a then
		addLive(a.live)
		out.archetype = a.id
		out.archetypeName = a.name
	end
	for k, cap in LIVE_CAP do
		if out[k] then
			out[k] = math.min(cap, out[k])
		end
	end
	-- damage taken (the archetype's own toughness is a trait the city already reads)
	out.guard = hooks.guard(sim, life)
	return out
end

-- (body gear and capes first: they have one place each; then the rest in the gear page's order)
local SHOWN_FIRST = {}
for _, first in { true, false } do
	for _, s in Wearables.SLOTS do
		if (BodyGear.SPOT[s.id] ~= nil or s.id == "cape") == first then
			table.insert(SHOWN_FIRST, s)
		end
	end
end
-- the accessory ids the rig draws for what's worn (one per accessory slot), and the wearables
-- by slot for the model's attribute ("head=wr_...,ear=wr_...")
function hooks.visuals(sim: any, life: any): ({ string }, string)
	local ids, pairs_ = {}, {}
	if not Accessories then
		return ids, ""
	end
	-- (each piece's own look; two in one place (a cape, and a cloak on the back): the second takes
	-- the nearest look it has at another place, so everything worn shows)
	local at: { [string]: number } = {}
	for _, s in SHOWN_FIRST do
		local id = life.gear and life.gear[s.id]
		local w = Wearables.find(id)
		if w then
			table.insert(pairs_, s.id .. "=" .. w.id .. (if hooks.hidden(life, s.id) then "~" else "")) -- ("~": worn, but not shown)
			if not hooks.hidden(life, s.id) then
				local a = Accessories.find(Wearables.visualOf(w))
				local cap = a and Accessories.SPOTS[a.spot] and Accessories.SPOTS[a.spot].cap or 1
				if a and ((at[a.spot] or 0) >= cap or table.find(ids, a.id)) then
					local taken = {}
					for spot, n in at do
						taken[spot] = n >= (Accessories.SPOTS[spot].cap or 1)
					end
					a = Accessories.find(Wearables.visualOf(w, taken, ids))
				end
				if a and not table.find(ids, a.id) then
					at[a.spot] = (at[a.spot] or 0) + 1
					table.insert(ids, a.id)
				end
			end
		end
	end
	return Accessories.fit(ids, #ids, true), table.concat(pairs_, ",")
end
-- a piece left off the model on purpose (the gear page's Hide it); its numbers still count
function hooks.hidden(life: any, slot: string): boolean
	return type(life.wearHidden) == "table" and life.wearHidden[slot] == true
end
-- the gear the model is drawn from: life.gear, less what's hidden
function hooks.shownGear(life: any): any
	if type(life.gear) ~= "table" or type(life.wearHidden) ~= "table" or next(life.wearHidden) == nil then
		return life.gear
	end
	local out = table.clone(life.gear)
	for slot in life.wearHidden do
		if slot ~= "weapon" then
			out[slot] = nil
		end
	end
	return out
end

-- a Gate's spoils (Engine/HunterWorld.loot): maybe a wearable, from the life's own wearable dice
function hooks.drop(sim: any, life: any, spec: any, rank: number, extra: { any }): string?
	if type(spec) == "table" and spec.noWear then
		return nil
	end
	life.wearN = (tonumber(life.wearN) or 0) + 1
	local rand = Builds.rand(tostring(life.id) .. ":wear:" .. tostring(life.wearN))
	local boss = type(spec) == "table" and (spec.chance == nil or spec.chance >= 0.75)
	local id = Wearables.rollDrop(rand, rank, if boss then "boss" else "gate", type(spec) == "table" and spec.theme or nil)
	if id then
		hooks.give(sim, life, id, extra, "WEARABLE")
	end
	return id
end

local function itemView(sim: any, life: any, id: string, slot: string?): any
	local w = Wearables.find(id)
	if not w then
		return nil
	end
	local set = w.set and setById[w.set]
	local a = w.synergy and Builds.byId[w.synergy]
	local b = life.build
	local ok, why = canWear(sim, life, w)
	return {
		id = w.id,
		name = w.name,
		slot = slot or w.slot,
		kind = w.slot,
		kindName = Wearables.KIND_NAMES[w.slot],
		grade = w.gradeLetter,
		rarity = w.rarity,
		class = w.class,
		effect = Wearables.effect(w),
		desc = w.desc,
		set = w.set,
		setName = set and set.name,
		synergy = a and a.name,
		synergyOn = a ~= nil and type(b) == "table" and b.arch == w.synergy,
		visual = Wearables.visualOf(w),
		value = Wearables.sellValue(w.id),
		worth = Wearables.worth(w.id),
		canWear = ok,
		why = if ok then nil else why,
	}
end
hooks.itemView = itemView

-- what the gear page shows (View: v.wearables)
function hooks.view(sim: any, life: any): any
	local slots = {}
	local wornSets: { [string]: { [string]: boolean } } = {}
	for _, s in Wearables.SLOTS do
		local id = life.gear and life.gear[s.id]
		local it = if Wearables.isWearable(id) then itemView(sim, life, id, s.id) else nil
		table.insert(slots, { id = s.id, kind = s.kind, name = s.name, icon = s.icon, item = it, canHide = it ~= nil or nil, hidden = it ~= nil and hooks.hidden(life, s.id) or nil })
		local w = Wearables.find(id)
		if w and w.set then
			wornSets[w.set] = wornSets[w.set] or {}
			wornSets[w.set][w.id] = true
		end
	end
	-- (is it better for you than what is there? the lowest of a pair counts)
	local low: { [string]: number } = {}
	for _, s in Wearables.SLOTS do
		local on = Wearables.find(life.gear and life.gear[s.id])
		low[s.kind] = math.min(low[s.kind] or math.huge, if on then hooks.score(life, on) else 0)
	end
	local function better(it: any): any
		local w = byId[it.id]
		it.better = it.canWear and hooks.score(life, w) > (low[w.slot] or 0) + 0.05 or nil
		return it
	end
	local _, best = hooks.best(sim, life)
	local wr = {}
	local owned: { [string]: { [string]: boolean } } = {}
	for _, id in wardrobe(life) do
		local it = itemView(sim, life, id)
		if it then
			table.insert(wr, better(it))
			local w = byId[id]
			if w.set then
				owned[w.set] = owned[w.set] or {}
				owned[w.set][id] = true
			end
		end
	end
	-- set progress: every set with a piece worn or owned
	local setRows = {}
	for _, s in sets do
		local worn, have = 0, 0
		for _, id in s.pieces do
			if wornSets[s.id] and wornSets[s.id][id] then
				worn += 1
				have += 1
			elseif owned[s.id] and owned[s.id][id] then
				have += 1
			end
		end
		if have > 0 then
			local tiers = {}
			local ns = {}
			for n in s.tiers do
				table.insert(ns, n)
			end
			table.sort(ns)
			for _, n in ns do
				table.insert(tiers, { n = n, desc = Wearables.bonusText(Wearables.norm(s.tiers[n])), on = worn >= n })
			end
			local pieces = {}
			for _, id in s.pieces do
				local w = byId[id]
				table.insert(pieces, { id = id, name = w.name, kind = w.slot, worn = wornSets[s.id] ~= nil and wornSets[s.id][id] == true, owned = (owned[s.id] ~= nil and owned[s.id][id] == true) })
			end
			table.insert(setRows, { id = s.id, name = s.name, desc = s.desc, worn = worn, have = have, of = #s.pieces, tiers = tiers, pieces = pieces, theme = s.theme })
		end
	end
	table.sort(setRows, function(x, y)
		if x.worn ~= y.worn then
			return x.worn > y.worn
		end
		return x.name < y.name
	end)
	-- the Jeweller
	local shop = {}
	for _, id in hooks.stock(sim, life) do
		local it = itemView(sim, life, id)
		if it then
			local price = if sim.priceFor then sim:priceFor(life, Wearables.price(id)) else Wearables.price(id)
			it.price = price
			it.listPrice = if price ~= Wearables.price(id) then Wearables.price(id) else nil
			it.enabled = life.alive ~= false and (life.money or 0) >= price and life.age >= 12
			it.reason = if life.age < 12 then "Age 12+" elseif (life.money or 0) < price then "Needs " .. cash(price) else nil
			it.owned = table.find(wardrobe(life), id) ~= nil or nil
			for _, on in life.gear or {} do
				it.owned = it.owned or on == id or nil
			end
			table.insert(shop, better(it))
		end
	end
	-- what all of it adds up to
	local totals = {}
	for _, key in STAT_ORDER do
		local n = hooks.wornStat(sim, life, key)
		if n ~= 0 then
			table.insert(totals, string.format("+%d %s", n, Builds.SHORT[key]))
		end
	end
	local syn = {}
	for _, s in hooks.synergies(sim, life) do
		table.insert(syn, { name = s.name, desc = s.bonus.desc })
	end
	return {
		slots = slots,
		wardrobe = wr,
		wardrobeMax = Wearables.cap(life),
		sets = setRows,
		synergies = syn,
		shop = shop,
		odds = Wearables.oddsLines(),
		totals = totals,
		best = best, -- (how many places the wardrobe has something better for: "Put on your best")
		count = #list,
	}
end

-- ── installing into the pack ───────────────────────────────────────────────
-- adds the slots, the gear defs, the sets, the archetype traits, and pack.builds / pack.wearables
function Wearables.install(pack: any)
	if type(pack) ~= "table" or type(pack.gear) ~= "table" then
		return
	end
	pack.gear.slots = pack.gear.slots or {}
	for _, s in Wearables.SLOTS do
		if not table.find(pack.gear.slots, s.id) then
			table.insert(pack.gear.slots, s.id)
		end
	end
	pack.gear.order = pack.gear.order or {}
	for _, item in Wearables.gearList() do
		if rawget(pack.gear, item.id) == nil then
			pack.gear[item.id] = item
			table.insert(pack.gear.order, item.id)
		end
	end
	pack.gear.sets = pack.gear.sets or {}
	for id, def in Wearables.setDefs() do
		pack.gear.sets[id] = def
	end
	if type(pack.traits) == "table" then
		local defs, order = Builds.traits()
		pack.traits.order = pack.traits.order or {}
		for _, id in order do
			if pack.traits[id] == nil then
				pack.traits[id] = defs[id]
				table.insert(pack.traits.order, id)
			end
		end
	end
	pack.builds = Builds.hooks
	pack.wearables = hooks
end

return Wearables
