--[[
	THE WEAPONS (BitLeveling, ORIGINAL items in the canon economy: Hunters fight with weapons
	forged from monster materials and mana crystals, bought from workshops or brought out of
	Gates, and the rare ones go to auction).

	A weapon you own is a BASE (one of the list below: a family, a grade E..S, an element, a
	look) at a RARITY: one to three stars, and sometimes SHINY.
		★      the plain forging                                   x1.00
		★★     a fine one: better steel, better balance            x1.35
		★★★    a masterwork                                        x1.80
		Shiny  any star can come out shiny (about 1 in 60 drops): a weapon the mana has soaked
		       into. Very good buffs on top (+45% power, +6% heads in every clash, and a perk of
		       its family), and it shimmers in the hand.
	The odds of a drop's rarity are shown in game (Weapons.ODDS), never sold.

	Every family leans to one of canon's six classes (FAMILIES[f].class; every weapon copies it
	as w.class), and every weapon has an ELEMENT (fire, frost, lightning, venom, void, holy,
	wind, earth, or none): the colour and the effects it throws off in the city
	(Hunter/WeaponModels: ambient particles, light, the swing trail; client/WeaponFx: swings
	and hits). FAMILIES[f].fx is how a swing of it is drawn (slash, smash, thrust, shot, throw,
	spell, heal, punch, lash, bash, gust).

	Each variant is a gear item in the life sim (id "w_<base>_<stars>" or "..._s" for shiny:
	Weapons.gearList builds them all) and a 3D model on the R6 rig (Hunter/WeaponModels).

	(v0.20) FIFTEEN FAMILIES A CLASS (90), every family with a weapon at every grade or the next
	one. A weapon can be ENCHANTED at the Forge (Hunter/Enchants, Hunter/Forge): its enchants ride
	in its gear id after the rarity, "w_<base>_<stars>[_s]+keen3+infuse_fire1", so they go
	wherever the weapon goes. Weapons.parse gives them back as a 4th value (a sorted list);
	Weapons.gearId and Weapons.label take one; Weapons.elementFor is the element an Infusion gave.
]]

local Enchants = require(script.Parent:WaitForChild("Enchants"))
-- (what a weapon scales on and asks for: the stats' rules, shared with the server and the Build page)
local Attributes = require(script.Parent:WaitForChild("Attributes")) :: any
local Scaling = require(script.Parent:WaitForChild("Scaling")) :: any
local WeaponTraits = require(script.Parent:WaitForChild("WeaponTraits")) :: any -- (what an A or S weapon does to how you play)

local Weapons = {}
Weapons.Enchants = Enchants

Weapons.GRADES = { "E", "D", "C", "B", "A", "S" }
Weapons.STARS = {
	{ stars = 1, label = "★", mult = 1, rarity = "common" },
	{ stars = 2, label = "★★", mult = 1.35, rarity = "rare" },
	{ stars = 3, label = "★★★", mult = 1.8, rarity = "epic" },
	{ stars = 4, label = "★★★★", mult = 2.15, rarity = "legendary" },
	{ stars = 5, label = "★★★★★", mult = 2.55, rarity = "unreal" },
}
-- what a stat is called where a weapon's numbers are written out (the stat with id "willpower" is Mana)
Weapons.STAT_NAMES = { strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality", willpower = "Mana", charisma = "Charisma", luck = "Luck" }
Weapons.SHINY = { mult = 1.45, heads = 6, rarity = "legendary" }
-- what comes out of a Gate: the stars (weights), and the chance it's shiny
-- (place: that it is one of the weapons only that kind of place has, where there is one near its rank)
Weapons.ODDS = { stars = { 81, 16, 3 }, shiny = 1 / 95, place = 0.35 }

-- canon's six Hunter classes (the class a family leans to)
Weapons.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
Weapons.CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }

-- the elements: colour (the glow), deep (the shadow of it), light (the hot core)
Weapons.ELEMENT_LIST = { "none", "fire", "frost", "lightning", "venom", "void", "holy", "wind", "earth" }
Weapons.ELEMENTS = {
	none = { name = "None", color = { 120, 175, 255 }, deep = { 60, 110, 220 }, light = { 220, 236, 255 } },
	fire = { name = "Fire", color = { 255, 120, 40 }, deep = { 200, 40, 20 }, light = { 255, 220, 130 } },
	frost = { name = "Frost", color = { 150, 220, 255 }, deep = { 70, 140, 230 }, light = { 235, 250, 255 } },
	lightning = { name = "Lightning", color = { 255, 232, 90 }, deep = { 120, 150, 255 }, light = { 255, 255, 230 } },
	venom = { name = "Venom", color = { 120, 230, 80 }, deep = { 40, 130, 50 }, light = { 210, 255, 170 } },
	void = { name = "Void", color = { 150, 80, 240 }, deep = { 40, 10, 80 }, light = { 220, 190, 255 } },
	holy = { name = "Holy", color = { 255, 236, 170 }, deep = { 255, 190, 90 }, light = { 255, 252, 235 } },
	wind = { name = "Wind", color = { 150, 255, 200 }, deep = { 60, 190, 150 }, light = { 230, 255, 245 } },
	earth = { name = "Earth", color = { 214, 160, 80 }, deep = { 120, 80, 40 }, light = { 255, 220, 160 } },
}

-- what the families fight with, how their power is shaped, and what a shiny one adds
-- stat: the clash stat it powers; shape: how the power splits (base / coinPower / coins)
-- perk: the shiny perk; kind: what the life avatar draws (Engine/Arms kinds); class: the class
-- it leans to; fx: how a swing is drawn in the city (client/WeaponFx)
Weapons.FAMILIES = {
	-- fighter
	sword = { name = "Sword", stat = "strength", shape = "even", perk = "heads", kind = "sword", hands = 1, class = "fighter", fx = "slash" },
	katana = { name = "Katana", stat = "strength", shape = "sharp", perk = "heads", kind = "katana", hands = 1, class = "fighter", fx = "slash" },
	odachi = { name = "Odachi", stat = "strength", shape = "sharp", perk = "heads", kind = "katana", hands = 1, class = "fighter", fx = "slash" },
	twinswords = { name = "Twin Swords", stat = "strength", shape = "quick", perk = "coins", kind = "sword", hands = 2, class = "fighter", fx = "slash" },
	greatsword = { name = "Greatsword", stat = "strength", shape = "heavy", perk = "power", kind = "greatsword", hands = 1, class = "fighter", fx = "slash" },
	cleaver = { name = "Cleaver", stat = "strength", shape = "heavy", perk = "power", kind = "cleaver", hands = 1, class = "fighter", fx = "slash" },
	scythe = { name = "Scythe", stat = "strength", shape = "sharp", perk = "power", kind = "scythe", hands = 1, class = "fighter", fx = "slash" },
	spear = { name = "Spear", stat = "agility", shape = "even", perk = "coins", kind = "spear", hands = 1, class = "fighter", fx = "thrust" },
	trident = { name = "Trident", stat = "strength", shape = "even", perk = "heads", kind = "trident", hands = 1, class = "fighter", fx = "thrust" },
	axe = { name = "Axe", stat = "strength", shape = "heavy", perk = "power", kind = "axe", hands = 1, class = "fighter", fx = "slash" },
	axes = { name = "Twin Axes", stat = "strength", shape = "quick", perk = "coins", kind = "axe", hands = 2, class = "fighter", fx = "slash" },
	greataxe = { name = "Greataxe", stat = "strength", shape = "heavy", perk = "power", kind = "axe", hands = 1, class = "fighter", fx = "smash" },
	warhammer = { name = "Warhammer", stat = "strength", shape = "heavy", perk = "power", kind = "maul", hands = 1, class = "fighter", fx = "smash" },
	gauntlets = { name = "Gauntlets", stat = "strength", shape = "quick", perk = "coins", kind = "gauntlets", hands = 2, class = "fighter", fx = "punch" },
	-- tanker
	shield = { name = "Shield", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "bash" },
	buckler = { name = "Buckler", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "bash" },
	towershield = { name = "Tower Shield", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "bash" },
	mace = { name = "Mace", stat = "strength", shape = "even", perk = "guard", kind = "mace", hands = 1, class = "tanker", fx = "smash" },
	hammer = { name = "Hammer", stat = "strength", shape = "heavy", perk = "guard", kind = "maul", hands = 1, class = "tanker", fx = "smash" },
	flail = { name = "Flail", stat = "strength", shape = "even", perk = "power", kind = "flail", hands = 1, class = "tanker", fx = "smash" },
	halberd = { name = "Halberd", stat = "strength", shape = "heavy", perk = "guard", kind = "halberd", hands = 1, class = "tanker", fx = "slash" },
	glaive = { name = "Glaive", stat = "strength", shape = "heavy", perk = "guard", kind = "glaive", hands = 1, class = "tanker", fx = "slash" },
	lance = { name = "Lance", stat = "strength", shape = "heavy", perk = "guard", kind = "spear", hands = 1, class = "tanker", fx = "thrust" },
	-- assassin
	dagger = { name = "Dagger", stat = "agility", shape = "quick", perk = "coins", kind = "dagger", hands = 1, class = "assassin", fx = "slash" },
	daggers = { name = "Twin Daggers", stat = "agility", shape = "quick", perk = "coins", kind = "daggers", hands = 2, class = "assassin", fx = "slash" },
	rapier = { name = "Rapier", stat = "agility", shape = "sharp", perk = "heads", kind = "rapier", hands = 1, class = "assassin", fx = "thrust" },
	sai = { name = "Sai", stat = "agility", shape = "quick", perk = "coins", kind = "daggers", hands = 2, class = "assassin", fx = "thrust" },
	katar = { name = "Katars", stat = "agility", shape = "quick", perk = "heads", kind = "claws", hands = 2, class = "assassin", fx = "punch" },
	claws = { name = "Claws", stat = "agility", shape = "quick", perk = "coins", kind = "claws", hands = 2, class = "assassin", fx = "punch" },
	whip = { name = "Whip", stat = "agility", shape = "sharp", perk = "coins", kind = "whip", hands = 1, class = "assassin", fx = "lash" },
	chainblade = { name = "Chain-Blade", stat = "agility", shape = "quick", perk = "coins", kind = "chainblade", hands = 1, class = "assassin", fx = "lash" },
	kusarigama = { name = "Kusarigama", stat = "agility", shape = "sharp", perk = "coins", kind = "sickle", hands = 2, class = "assassin", fx = "lash" },
	-- ranger
	bow = { name = "Bow", stat = "agility", shape = "sharp", perk = "heads", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	longbow = { name = "Longbow", stat = "agility", shape = "sharp", perk = "heads", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	crossbow = { name = "Crossbow", stat = "agility", shape = "even", perk = "heads", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	arbalest = { name = "Arbalest", stat = "agility", shape = "heavy", perk = "power", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	javelin = { name = "Javelins", stat = "agility", shape = "even", perk = "coins", kind = "spear", hands = 1, class = "ranger", fx = "throw" },
	kunai = { name = "Throwing Knives", stat = "agility", shape = "quick", perk = "coins", kind = "knife", hands = 1, class = "ranger", fx = "throw" },
	chakram = { name = "Chakrams", stat = "agility", shape = "quick", perk = "heads", kind = "fan", hands = 2, class = "ranger", fx = "throw" },
	-- mage
	staff = { name = "Staff", stat = "intelligence", shape = "even", perk = "mind", kind = "staff", hands = 1, class = "mage", fx = "spell" },
	wand = { name = "Wand", stat = "intelligence", shape = "sharp", perk = "mind", kind = "baton", hands = 1, class = "mage", fx = "spell" },
	orb = { name = "Focus", stat = "intelligence", shape = "even", perk = "mind", kind = "lamp", hands = 1, class = "mage", fx = "spell" },
	crystal = { name = "Crystal Focus", stat = "intelligence", shape = "even", perk = "mind", kind = "lamp", hands = 1, class = "mage", fx = "spell" },
	tome = { name = "Grimoire", stat = "intelligence", shape = "sharp", perk = "mind", kind = "book", hands = 1, class = "mage", fx = "spell" },
	codex = { name = "Floating Grimoire", stat = "intelligence", shape = "sharp", perk = "mind", kind = "book", hands = 1, class = "mage", fx = "spell" },
	tablet = { name = "Rune Tablet", stat = "intelligence", shape = "even", perk = "mind", kind = "book", hands = 1, class = "mage", fx = "spell" },
	warfan = { name = "War Fan", stat = "intelligence", shape = "sharp", perk = "mind", kind = "fan", hands = 1, class = "mage", fx = "gust" },
	-- healer
	censer = { name = "Lantern", stat = "willpower", shape = "even", perk = "life", kind = "censer", hands = 1, class = "healer", fx = "heal" },
	thurible = { name = "Thurible", stat = "willpower", shape = "even", perk = "life", kind = "censer", hands = 1, class = "healer", fx = "heal" },
	bell = { name = "Handbell", stat = "willpower", shape = "even", perk = "life", kind = "bell", hands = 1, class = "healer", fx = "heal" },
	rod = { name = "Rod", stat = "willpower", shape = "even", perk = "life", kind = "staff", hands = 1, class = "healer", fx = "heal" },
	scepter = { name = "Scepter", stat = "willpower", shape = "sharp", perk = "life", kind = "baton", hands = 1, class = "healer", fx = "heal" },
	crescent = { name = "Crescent Staff", stat = "willpower", shape = "even", perk = "life", kind = "staff", hands = 1, class = "healer", fx = "heal" },

	-- (v0.20) fifteen families for every class: the new ones, by class
	falchion = { name = "Falchion", stat = "strength", shape = "sharp", perk = "heads", kind = "saber", hands = 1, class = "fighter", fx = "slash" },
	warpick = { name = "War Pick", stat = "strength", shape = "heavy", perk = "power", kind = "pickaxe", hands = 1, class = "tanker", fx = "smash" },
	bardiche = { name = "Bardiche", stat = "strength", shape = "heavy", perk = "guard", kind = "halberd", hands = 1, class = "tanker", fx = "slash" },
	spikeshield = { name = "Spiked Arm-Shield", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "punch" },
	roundshield = { name = "Round Shield & Axe", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "bash" },
	warclub = { name = "War Club", stat = "strength", shape = "heavy", perk = "guard", kind = "club", hands = 1, class = "tanker", fx = "smash" },
	shieldspear = { name = "Shield & Spear", stat = "vitality", shape = "guard", perk = "guard", kind = "shield", hands = 2, class = "tanker", fx = "thrust" },
	tanto = { name = "Tanto", stat = "agility", shape = "sharp", perk = "heads", kind = "knife", hands = 1, class = "assassin", fx = "thrust" },
	karambit = { name = "Karambits", stat = "agility", shape = "quick", perk = "coins", kind = "daggers", hands = 2, class = "assassin", fx = "slash" },
	hookswords = { name = "Hook Swords", stat = "agility", shape = "quick", perk = "coins", kind = "saber", hands = 2, class = "assassin", fx = "slash" },
	sickles = { name = "Twin Sickles", stat = "agility", shape = "quick", perk = "heads", kind = "sickle", hands = 2, class = "assassin", fx = "slash" },
	shuriken = { name = "Shuriken", stat = "agility", shape = "quick", perk = "heads", kind = "knife", hands = 1, class = "assassin", fx = "throw" },
	tonfa = { name = "Blade Tonfas", stat = "agility", shape = "even", perk = "coins", kind = "baton", hands = 2, class = "assassin", fx = "punch" },
	recurve = { name = "Recurve Bow", stat = "agility", shape = "sharp", perk = "heads", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	compound = { name = "Compound Bow", stat = "agility", shape = "heavy", perk = "power", kind = "crossbow", hands = 1, class = "ranger", fx = "shot" },
	handbows = { name = "Paired Crossbows", stat = "agility", shape = "quick", perk = "coins", kind = "crossbow", hands = 2, class = "ranger", fx = "shot" },
	sling = { name = "Sling", stat = "agility", shape = "even", perk = "coins", kind = "whip", hands = 1, class = "ranger", fx = "throw" },
	boomerang = { name = "Boomerang", stat = "agility", shape = "quick", perk = "heads", kind = "fan", hands = 1, class = "ranger", fx = "throw" },
	throwingaxes = { name = "Throwing Axes", stat = "agility", shape = "heavy", perk = "power", kind = "axe", hands = 1, class = "ranger", fx = "throw" },
	blowgun = { name = "Blowgun", stat = "agility", shape = "sharp", perk = "heads", kind = "baton", hands = 1, class = "ranger", fx = "shot" },
	bolas = { name = "Bolas", stat = "agility", shape = "even", perk = "coins", kind = "chain", hands = 1, class = "ranger", fx = "throw" },
	spellblade = { name = "Spellblade", stat = "intelligence", shape = "sharp", perk = "mind", kind = "sword", hands = 1, class = "mage", fx = "slash" },
	twinorbs = { name = "Twin Orbs", stat = "intelligence", shape = "even", perk = "mind", kind = "lamp", hands = 2, class = "mage", fx = "spell" },
	prism = { name = "Prism", stat = "intelligence", shape = "sharp", perk = "mind", kind = "lamp", hands = 1, class = "mage", fx = "spell" },
	hourglass = { name = "Hourglass", stat = "intelligence", shape = "even", perk = "mind", kind = "lamp", hands = 1, class = "mage", fx = "spell" },
	quill = { name = "Rune Quill", stat = "intelligence", shape = "sharp", perk = "mind", kind = "brush", hands = 1, class = "mage", fx = "spell" },
	runegauntlet = { name = "Rune Gauntlet", stat = "intelligence", shape = "quick", perk = "mind", kind = "gauntlet", hands = 1, class = "mage", fx = "punch" },
	runestones = { name = "Runestones", stat = "intelligence", shape = "even", perk = "mind", kind = "lamp", hands = 1, class = "mage", fx = "spell" },
	lotus = { name = "Lotus Staff", stat = "willpower", shape = "even", perk = "life", kind = "staff", hands = 1, class = "healer", fx = "heal" },
	sundisc = { name = "Sun Disc", stat = "willpower", shape = "even", perk = "life", kind = "fan", hands = 1, class = "healer", fx = "heal" },
	beads = { name = "Mending Beads", stat = "willpower", shape = "even", perk = "life", kind = "chain", hands = 1, class = "healer", fx = "heal" },
	vessel = { name = "Light Vessel", stat = "willpower", shape = "even", perk = "life", kind = "censer", hands = 1, class = "healer", fx = "heal" },
	dewwand = { name = "Dew Wand", stat = "willpower", shape = "sharp", perk = "life", kind = "baton", hands = 1, class = "healer", fx = "heal" },
	harp = { name = "Healing Harp", stat = "willpower", shape = "even", perk = "life", kind = "tuningfork", hands = 1, class = "healer", fx = "heal" },
	featherfan = { name = "Feather Fan", stat = "willpower", shape = "sharp", perk = "life", kind = "fan", hands = 1, class = "healer", fx = "gust" },
	mirror = { name = "Moon Mirror", stat = "willpower", shape = "even", perk = "life", kind = "fan", hands = 1, class = "healer", fx = "heal" },
	parasol = { name = "Parasol", stat = "willpower", shape = "guard", perk = "life", kind = "umbrella", hands = 1, class = "healer", fx = "bash" },
}
-- the families in a fixed order (by class, then as listed above): fifteen a class
Weapons.FAMILY_ORDER = {
	"sword", "katana", "odachi", "twinswords", "greatsword", "cleaver", "scythe", "spear", "trident", "axe", "axes", "greataxe", "warhammer", "gauntlets", "falchion",
	"shield", "buckler", "towershield", "mace", "hammer", "flail", "halberd", "glaive", "lance", "warpick", "bardiche", "spikeshield", "roundshield", "warclub", "shieldspear",
	"dagger", "daggers", "rapier", "sai", "katar", "claws", "whip", "chainblade", "kusarigama", "tanto", "karambit", "hookswords", "sickles", "shuriken", "tonfa",
	"bow", "longbow", "crossbow", "arbalest", "javelin", "kunai", "chakram", "recurve", "compound", "handbows", "sling", "boomerang", "throwingaxes", "blowgun", "bolas",
	"staff", "wand", "orb", "crystal", "tome", "codex", "tablet", "warfan", "spellblade", "twinorbs", "prism", "hourglass", "quill", "runegauntlet", "runestones",
	"censer", "thurible", "bell", "rod", "scepter", "crescent", "lotus", "sundisc", "beads", "vessel", "dewwand", "harp", "featherfan", "mirror", "parasol",
}

-- base power by grade (E..S): what a ★ weapon adds to its stat's base in a clash
Weapons.POWER = { 2, 3, 5, 7, 10, 14 }
-- ABOVE S: a weapon with a number of its own (`over`: THE SYSTEM's six, Hunter/Measure/Arms) goes by that one, and is
-- called by a word where every other says its letter. (its `grade` stays 6: what it asks, the Forge's prices, its light)
Weapons.OVER = { word = "SYSTEM", color = { 196, 176, 255 }, line = "Above S-grade. The strongest weapon of its class." }
function Weapons.gradeWord(w: any): string
	return if w and w.over then Weapons.OVER.word else Weapons.GRADES[w and w.grade or 1] or "E"
end
function Weapons.isOver(gearId: string?): boolean -- (of a weapon in a bag: its gear id)
	local base = Weapons.parse(gearId)
	return base ~= nil and Weapons.byId[base].over ~= nil
end

-- c: colours (blade/head, grip, trim, glow); p: shape knobs the model reads; price: in the
-- workshops (★ only, grades E..C); element: what it throws off (Weapons.ELEMENTS)
local function rgb(r, g, b)
	return { r, g, b }
end
local STEEL, DARK, BRASS, WOOD, BONE = rgb(196, 200, 210), rgb(34, 30, 30), rgb(200, 160, 80), rgb(92, 66, 44), rgb(226, 218, 196)
local MANA, FROST, FIRE, VENOM, VOID, GOLD = rgb(90, 160, 255), rgb(170, 230, 255), rgb(255, 120, 50), rgb(130, 230, 90), rgb(150, 80, 230), rgb(255, 210, 90)
local SILVER, IRON, LEATHER, BRONZE, JADE = rgb(222, 226, 236), rgb(104, 106, 114), rgb(84, 58, 40), rgb(176, 118, 62), rgb(80, 190, 140)
local OBSIDIAN, CRIMSON, NAVY, STONE, ICE = rgb(28, 26, 38), rgb(150, 28, 36), rgb(30, 44, 90), rgb(130, 124, 116), rgb(200, 236, 255)
local BOLT, HOLY, WIND, EARTH, EMBER, TEAL = rgb(255, 236, 100), rgb(255, 244, 200), rgb(150, 255, 205), rgb(214, 160, 80), rgb(255, 96, 40), rgb(60, 200, 190)
local SEA, VIOLET = rgb(30, 50, 46), rgb(170, 140, 250)

Weapons.list = {
	-- ══ FIGHTER ══════════════════════════════════════════════════════════════
	-- swords
	{ id = "shortsword", name = "Hunter's Shortsword", family = "sword", grade = 1, element = "none", price = 3, c = { STEEL, DARK, BRASS, MANA }, p = { len = 2.4, width = 0.3 }, desc = "The sword every rookie raid party has three of." },
	{ id = "assoc_longsword", name = "Association Longsword", family = "sword", grade = 2, element = "none", price = 7, c = { STEEL, rgb(28, 50, 110), rgb(220, 225, 235), MANA }, p = { len = 3.2, width = 0.32 }, desc = "Standard issue for public raids. Plain, honest, reliable." },
	{ id = "crystal_longsword", name = "Crystal-Tempered Longsword", family = "sword", grade = 3, element = "none", price = 16, c = { rgb(200, 220, 240), DARK, BRASS, MANA }, p = { len = 3.4, width = 0.34, fuller = true }, desc = "Quenched in crystal water. It holds an edge on things steel shouldn't cut." },
	{ id = "warlord_blade", name = "Orc Warlord's Blade", family = "sword", grade = 3, element = "fire", c = { rgb(120, 100, 90), rgb(60, 40, 30), rgb(150, 40, 30), FIRE }, p = { len = 3.3, width = 0.5, notched = true }, desc = "Notched, heavy, and still warm. Taken from a C-rank boss." },
	{ id = "frostbite_saber", name = "Frostbite Saber", family = "sword", grade = 4, element = "frost", c = { FROST, rgb(40, 60, 90), rgb(220, 240, 255), FROST }, p = { len = 3.3, width = 0.3, curve = 0.25 }, desc = "Frost creeps along the blade in a warm room." },
	{ id = "golem_heart_blade", name = "Golem-Heart Blade", family = "sword", grade = 5, element = "earth", c = { rgb(150, 140, 130), DARK, rgb(255, 170, 60), rgb(255, 170, 60) }, p = { len = 3.6, width = 0.42, gem = true }, desc = "A golem's core set in the hilt. It beats, slowly." },
	{ id = "starfall_edge", name = "Starfall Edge", family = "sword", grade = 6, element = "holy", c = { rgb(230, 236, 255), rgb(30, 30, 60), GOLD, rgb(140, 200, 255) }, p = { len = 3.9, width = 0.4, fuller = true, gem = true }, desc = "Forged from a fragment of an S-rank boss. Guilds bid in billions for less." },
	-- katana and odachi
	{ id = "plain_katana", name = "Plain Katana", family = "katana", grade = 2, element = "none", price = 8, c = { STEEL, DARK, rgb(180, 150, 80), MANA }, p = { len = 3.1 }, desc = "A good blade with no story yet." },
	{ id = "moonlit_katana", name = "Moonlit Katana", family = "katana", grade = 4, element = "holy", c = { rgb(210, 220, 255), rgb(30, 30, 50), rgb(200, 200, 230), rgb(180, 200, 255) }, p = { len = 3.3 }, desc = "It catches light that isn't in the room." },
	{ id = "thousand_cut", name = "Thousand-Cut Katana", family = "katana", grade = 5, element = "wind", c = { rgb(240, 240, 245), rgb(80, 10, 20), GOLD, rgb(255, 70, 90) }, p = { len = 3.5 }, desc = "Every cut it makes is the same cut, perfect." },
	{ id = "field_odachi", name = "Field Odachi", family = "odachi", grade = 2, element = "none", price = 8, c = { STEEL, NAVY, SILVER, MANA }, p = { len = 4.4 }, desc = "Too long for the subway. Exactly long enough for a hobgoblin." },
	{ id = "riverstone_odachi", name = "Riverstone Odachi", family = "odachi", grade = 3, element = "wind", c = { rgb(210, 222, 230), rgb(40, 60, 56), JADE, WIND }, p = { len = 4.7 }, desc = "Ground on a riverbed stone inside a C-rank Gate. It whistles when it moves." },
	{ id = "emberwake_odachi", name = "Ember-Wake Odachi", family = "odachi", grade = 4, element = "fire", c = { rgb(230, 226, 220), CRIMSON, BRASS, EMBER }, p = { len = 5.0, gem = true }, desc = "It leaves a line of sparks hanging in the air behind every cut." },
	{ id = "stormcutter", name = "Stormcutter Odachi", family = "odachi", grade = 5, element = "lightning", c = { rgb(225, 232, 245), OBSIDIAN, GOLD, BOLT }, p = { len = 5.2 }, desc = "Raised in an A-rank storm cavern. The thunder followed it home." },
	{ id = "heavenrend", name = "Heavenrend", family = "odachi", grade = 6, element = "holy", c = { rgb(244, 244, 252), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 5.6, gem = true }, desc = "The longest blade the Association has ever licensed. It has never needed a second swing." },
	-- twin swords
	{ id = "practice_pair", name = "Paired Practice Swords", family = "twinswords", grade = 1, element = "none", price = 3, c = { IRON, LEATHER, BRASS, MANA }, p = { len = 2.2 }, desc = "Blunted for drills, then sharpened for the real thing." },
	{ id = "gale_sabers", name = "Gale Twin Sabers", family = "twinswords", grade = 3, element = "wind", c = { rgb(214, 230, 226), SEA, SILVER, WIND }, p = { len = 2.6, curve = 0.3 }, desc = "Light as a breeze and twice as hard to see coming." },
	{ id = "frostbound_pair", name = "Frostbound Pair", family = "twinswords", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 2.8, fuller = true }, desc = "Two blades cut from one sheet of cavern ice that never melts." },
	{ id = "sun_moon_blades", name = "Sun-and-Moon Blades", family = "twinswords", grade = 5, element = "holy", c = { rgb(250, 240, 210), rgb(40, 40, 70), GOLD, HOLY }, p = { len = 3.0, gem = true, fuller = true }, desc = "One warm, one cool. They hum in harmony when crossed." },
	{ id = "twin_comets", name = "Twin Comets", family = "twinswords", grade = 6, element = "fire", c = { rgb(255, 236, 220), OBSIDIAN, GOLD, EMBER }, p = { len = 3.2, curve = 0.2, gem = true }, desc = "Forged from two halves of one falling stone. They burn hotter together." },
	-- greatswords and cleavers
	{ id = "executioner_slab", name = "Executioner's Slab", family = "greatsword", grade = 3, element = "fire", c = { rgb(110, 112, 118), DARK, rgb(90, 90, 96), FIRE }, p = { len = 4.2, width = 0.7 }, desc = "Less a sword than a door with an edge." },
	{ id = "ogre_greatsword", name = "Ogre-Iron Greatsword", family = "greatsword", grade = 4, element = "fire", c = { rgb(120, 116, 110), rgb(60, 40, 30), BRASS, FIRE }, p = { len = 4.4, width = 0.62 }, desc = "Forged from what a B-rank Gate left behind. Heavy enough to argue with an ogre." },
	{ id = "dragonkin_fang", name = "Dragon-kin Fang Greatsword", family = "greatsword", grade = 6, element = "fire", c = { rgb(240, 236, 226), rgb(40, 20, 50), GOLD, rgb(255, 80, 40) }, p = { len = 4.8, width = 0.7, gem = true }, desc = "One fang, ground into a blade. The heat never leaves it." },
	{ id = "butcher_cleaver", name = "Market Butcher's Cleaver", family = "cleaver", grade = 1, element = "none", price = 2, c = { STEEL, WOOD, STEEL, MANA }, p = { len = 1.6, width = 0.8 }, desc = "Not made for monsters. It works anyway." },
	{ id = "titan_cleaver", name = "Titan's Cleaver", family = "cleaver", grade = 5, element = "fire", c = { rgb(150, 150, 156), DARK, rgb(200, 60, 40), FIRE }, p = { len = 3.6, width = 1.1 }, desc = "A butcher's blade sized for things that eat buildings." },
	-- scythes
	{ id = "reaper_crescent", name = "Reaper's Crescent", family = "scythe", grade = 4, element = "void", c = { rgb(70, 70, 80), WOOD, rgb(150, 150, 160), VOID }, p = { len = 5.2 }, desc = "A wraith's blade on a shaft of black ash." },
	{ id = "wraith_harvester", name = "Wraith Harvester", family = "scythe", grade = 5, element = "void", c = { rgb(40, 40, 60), DARK, rgb(120, 100, 200), VOID }, p = { len = 5.6 }, desc = "It hums when someone near it is afraid." },
	-- spears and tridents
	{ id = "hunter_spear", name = "Hunter's Spear", family = "spear", grade = 1, element = "none", price = 3, c = { STEEL, WOOD, BRASS, MANA }, p = { len = 6 }, desc = "Keep the goblins at arm's length. A long arm." },
	{ id = "lizard_spear", name = "Lizardman-Bone Spear", family = "spear", grade = 2, element = "venom", price = 7, c = { BONE, WOOD, rgb(90, 140, 90), VENOM }, p = { len = 6.2 }, desc = "Light, nasty on the tip, and it doesn't rust." },
	{ id = "lightning_pike", name = "Lightning Pike", family = "spear", grade = 4, element = "lightning", c = { rgb(220, 230, 255), DARK, GOLD, rgb(180, 220, 255) }, p = { len = 6.6, prongs = true }, desc = "It crackles before it strikes." },
	{ id = "wyvern_lance", name = "Wyvern-Tail Lance", family = "spear", grade = 5, element = "venom", c = { rgb(110, 150, 110), rgb(40, 50, 40), GOLD, VENOM }, p = { len = 7, lance = true }, desc = "The tail-spike of an A-rank wyvern, mounted on a lance." },
	{ id = "harbor_trident", name = "Harbor Patrol Trident", family = "trident", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, BRASS, MANA }, p = { len = 5.6 }, desc = "Coast guard issue. Made for nets and boats; it learned monsters fast." },
	{ id = "tidecaller", name = "Tidecaller Trident", family = "trident", grade = 3, element = "frost", c = { rgb(180, 220, 230), rgb(30, 60, 70), TEAL, FROST }, p = { len = 5.8 }, desc = "Cold sea water beads on the prongs, even in summer." },
	{ id = "naga_fork", name = "Naga Warden's Fork", family = "trident", grade = 4, element = "venom", c = { rgb(120, 190, 160), rgb(20, 50, 40), JADE, VENOM }, p = { len = 6, barbs = true }, desc = "Taken from the naga that guarded a B-rank Gate's flooded halls." },
	{ id = "stormfork", name = "Stormfork", family = "trident", grade = 5, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { len = 6.2, gem = true }, desc = "Lightning lands on it in a storm. It seems to enjoy that." },
	{ id = "abyssal_trident", name = "Abyssal Trident", family = "trident", grade = 6, element = "void", c = { rgb(84, 72, 128), OBSIDIAN, VIOLET, VOID }, p = { len = 6.6, gem = true, barbs = true }, desc = "Pulled from a sunken S-rank dungeon. The water around it goes dark." },
	-- axes
	{ id = "woodsman_axe", name = "Woodsman's Axe", family = "axe", grade = 1, element = "none", price = 2, c = { STEEL, WOOD, STEEL, MANA }, p = { len = 2.6 }, desc = "Someone's grandfather's. It's seen worse than goblins." },
	{ id = "hob_axe", name = "Hobgoblin Cleaver-Axe", family = "axe", grade = 2, element = "none", price = 6, c = { rgb(120, 110, 100), rgb(70, 50, 30), rgb(110, 90, 60), FIRE }, p = { len = 2.8, double = true }, desc = "Crude, double-bitted, and very hard to stop." },
	{ id = "berserker_axes", name = "Berserker Twin Axes", family = "axes", grade = 4, element = "fire", c = { rgb(150, 140, 140), DARK, rgb(160, 30, 30), rgb(255, 60, 60) }, p = { len = 2.6 }, desc = "Two axes, no shield, no plan." },
	{ id = "world_splitter", name = "World-Splitter", family = "axe", grade = 6, element = "earth", c = { rgb(220, 210, 190), rgb(30, 20, 20), GOLD, rgb(255, 140, 60) }, p = { len = 3.6, double = true, gem = true }, desc = "The S-rank raid that brought it out lost four Hunters. Nobody uses it gently." },
	{ id = "logger_greataxe", name = "Logger's Greataxe", family = "greataxe", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, IRON, MANA }, p = { len = 4.2 }, desc = "Bought to clear trees after a break. Now it clears other things." },
	{ id = "rimecleft", name = "Rimecleft Greataxe", family = "greataxe", grade = 4, element = "frost", c = { ICE, rgb(50, 64, 90), SILVER, FROST }, p = { len = 4.4 }, desc = "Every swing leaves frost on whatever it misses." },
	{ id = "thunderhead", name = "Thunderhead Greataxe", family = "greataxe", grade = 5, element = "lightning", c = { rgb(200, 206, 220), OBSIDIAN, GOLD, BOLT }, p = { len = 4.6, gem = true }, desc = "The air smells of rain when it comes out of its case." },
	{ id = "ruinmaker", name = "Ruinmaker", family = "greataxe", grade = 6, element = "earth", c = { rgb(150, 130, 110), rgb(40, 28, 20), GOLD, EARTH }, p = { len = 5.0, gem = true }, desc = "Made for siege walls, not monsters. It doesn't mind the difference." },
	-- warhammers
	{ id = "forge_warhammer", name = "Forge Warhammer", family = "warhammer", grade = 3, element = "fire", c = { IRON, WOOD, BRASS, FIRE }, p = { len = 4.2 }, desc = "Pried off a smithy's anvil stand. The head is still warm." },
	{ id = "quarry_breaker", name = "Quarry Breaker", family = "warhammer", grade = 4, element = "earth", c = { STONE, LEATHER, BRONZE, EARTH }, p = { len = 4.4 }, desc = "A mining hammer that went into an earth-type Gate and came out different." },
	{ id = "stormanvil", name = "Stormanvil", family = "warhammer", grade = 5, element = "lightning", c = { rgb(160, 166, 180), OBSIDIAN, GOLD, BOLT }, p = { len = 4.6, gem = true }, desc = "Each blow rings like a bell and lands like a storm." },
	{ id = "sealbreaker_maul", name = "Sealbreaker Maul", family = "warhammer", grade = 6, element = "holy", c = { rgb(236, 232, 222), rgb(50, 40, 70), GOLD, HOLY }, p = { len = 5, gem = true }, desc = "It keeps ringing for a full minute after every blow." },
	-- gauntlets
	{ id = "brawler_wraps", name = "Brawler's Wraps", family = "gauntlets", grade = 1, element = "none", price = 2, c = { rgb(220, 210, 190), DARK, rgb(160, 40, 40), MANA }, p = {}, desc = "Tape, padding and attitude." },
	{ id = "iron_knuckles", name = "Iron Knuckles", family = "gauntlets", grade = 2, element = "none", price = 6, c = { rgb(120, 120, 126), DARK, STEEL, MANA }, p = { studs = true }, desc = "Iron over the knuckles, leather over the rest." },
	{ id = "titan_fists", name = "Titan Fists", family = "gauntlets", grade = 5, element = "earth", c = { rgb(140, 130, 120), DARK, rgb(255, 170, 60), rgb(255, 170, 60) }, p = { big = true }, desc = "Golem stone on the knuckles. Walls are a suggestion." },

	-- ══ TANKER ═══════════════════════════════════════════════════════════════
	-- shields
	{ id = "riot_shield", name = "Riot Shield & Baton", family = "shield", grade = 1, element = "none", price = 3, c = { rgb(40, 50, 60), DARK, rgb(200, 210, 220), MANA }, p = {}, desc = "Police surplus. It's held a cordon or two." },
	{ id = "gatewatch_kite", name = "Gatewatch Kite Shield", family = "shield", grade = 2, element = "none", price = 7, c = { rgb(40, 60, 110), DARK, SILVER, MANA }, p = { kite = true }, desc = "An Association sentry's kite shield, with an arming sword to match." },
	{ id = "tower_shield", name = "Tower Shield", family = "shield", grade = 3, element = "none", price = 16, c = { rgb(120, 124, 132), DARK, BRASS, MANA }, p = { big = true }, desc = "A wall you carry." },
	{ id = "bearhide_round", name = "Bearhide Round Shield", family = "shield", grade = 4, element = "frost", c = { rgb(230, 232, 236), LEATHER, SILVER, FROST }, p = { round = true }, desc = "Ice bear hide over oak. Cold to the touch, warm behind." },
	{ id = "bulwark", name = "Bulwark of the Wall", family = "shield", grade = 5, element = "holy", c = { rgb(160, 150, 140), DARK, GOLD, rgb(255, 210, 120) }, p = { big = true, gem = true }, desc = "Every dent is a raid it brought someone home from." },
	{ id = "training_buckler", name = "Training Buckler & Gladius", family = "buckler", grade = 1, element = "none", price = 3, c = { IRON, LEATHER, BRASS, MANA }, p = { size = 1.25, len = 1.9 }, desc = "A fist-sized shield and a short sword: the first lesson in not getting hit." },
	{ id = "riveted_buckler", name = "Riveted Buckler & Shortsword", family = "buckler", grade = 2, element = "none", price = 7, c = { STEEL, DARK, BRASS, MANA }, p = { size = 1.35, len = 2.1, studs = true }, desc = "Twelve rivets, each one put in by hand." },
	{ id = "ember_buckler", name = "Ember Buckler", family = "buckler", grade = 3, element = "fire", c = { rgb(150, 80, 60), DARK, BRASS, FIRE }, p = { size = 1.4, len = 2.2, studs = true }, desc = "Its face glows like coals when something hits it." },
	{ id = "mirror_buckler", name = "Mirror Buckler", family = "buckler", grade = 4, element = "holy", c = { SILVER, NAVY, GOLD, HOLY }, p = { size = 1.5, len = 2.3, gem = true }, desc = "Polished until monsters flinch at their own reflection." },
	{ id = "gale_buckler", name = "Gale Buckler & Spatha", family = "buckler", grade = 5, element = "wind", c = { rgb(210, 230, 224), SEA, SILVER, WIND }, p = { size = 1.55, len = 2.6, gem = true }, desc = "It turns arrows aside before they arrive." },
	{ id = "cordon_pavise", name = "Cordon Pavise & Mace", family = "towershield", grade = 2, element = "none", price = 8, c = { rgb(70, 80, 92), DARK, rgb(220, 200, 80), MANA }, p = {}, desc = "A police barricade with a handle. The mace was an afterthought." },
	{ id = "frostwall", name = "Frostwall Pavise", family = "towershield", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { big = true }, desc = "Ice grows across its face to seal any crack." },
	{ id = "obsidian_rampart", name = "Obsidian Rampart", family = "towershield", grade = 5, element = "earth", c = { OBSIDIAN, DARK, BRONZE, EARTH }, p = { big = true, gem = true }, desc = "Black stone, a hand thick. A wyvern broke a tooth on it." },
	{ id = "last_line_aegis", name = "Aegis of the Last Line", family = "towershield", grade = 6, element = "holy", c = { rgb(236, 232, 220), rgb(50, 40, 70), GOLD, HOLY }, p = { big = true, gem = true }, desc = "It has stood at the front of every S-rank raid it went on. All of them came home." },
	-- maces, hammers, flails
	{ id = "iron_mace", name = "Iron Mace", family = "mace", grade = 1, element = "none", price = 2, c = { rgb(120, 120, 126), WOOD, STEEL, MANA }, p = { len = 2.4 }, desc = "A ball of iron on a stick. Effective for exactly that reason." },
	{ id = "patrol_flanged_mace", name = "Flanged Patrol Mace", family = "mace", grade = 2, element = "none", price = 6, c = { IRON, LEATHER, STEEL, MANA }, p = { len = 2.6, flanged = true }, desc = "Six iron flanges. Made for armor; works on shells." },
	{ id = "spiked_morningstar", name = "Spiked Morningstar", family = "mace", grade = 3, element = "none", c = { rgb(100, 100, 106), DARK, BRASS, FIRE }, p = { len = 2.8, spikes = true }, desc = "Spikes on spikes." },
	{ id = "warden_mace", name = "Warden's Flanged Mace", family = "mace", grade = 5, element = "holy", c = { SILVER, rgb(60, 50, 80), GOLD, HOLY }, p = { len = 3, flanged = true, gem = true }, desc = "The Healers' escorts carry it. Nothing gets past them twice." },
	{ id = "stonebreaker", name = "Stone-Breaker Hammer", family = "hammer", grade = 3, element = "earth", price = 15, c = { rgb(110, 110, 116), WOOD, BRASS, FIRE }, p = { len = 3.4 }, desc = "Made for golems. Works on everything else." },
	{ id = "golem_maul", name = "Golem Maul", family = "hammer", grade = 5, element = "earth", c = { rgb(150, 140, 130), DARK, rgb(255, 170, 60), rgb(255, 170, 60) }, p = { len = 4, big = true }, desc = "A golem's fist on a pillar of iron." },
	{ id = "earthshaker", name = "Earthshaker", family = "hammer", grade = 6, element = "earth", c = { rgb(80, 70, 60), DARK, GOLD, rgb(255, 120, 60) }, p = { len = 4.4, big = true, gem = true }, desc = "When it lands, the street remembers it." },
	{ id = "chain_flail", name = "Chain Flail", family = "flail", grade = 1, element = "none", price = 2, c = { IRON, WOOD, STEEL, MANA }, p = {}, desc = "An iron ball, a chain and a handle. Mostly the ball." },
	{ id = "cinder_flail", name = "Cinder Flail", family = "flail", grade = 3, element = "fire", c = { rgb(90, 70, 64), DARK, BRASS, EMBER }, p = { spikes = true }, desc = "The head is hollow and full of embers that never go out." },
	{ id = "hollowbell_flail", name = "Hollowbell Flail", family = "flail", grade = 4, element = "void", c = { rgb(60, 56, 80), OBSIDIAN, rgb(150, 120, 220), VOID }, p = { spikes = true }, desc = "It makes no sound on the swing and a terrible one on the landing." },
	{ id = "thornstar", name = "Thornstar Flail", family = "flail", grade = 5, element = "venom", c = { rgb(90, 110, 80), DARK, JADE, VENOM }, p = { spikes = true, twin = true }, desc = "Two heads, too many thorns, and a coating nobody wants to touch." },
	{ id = "meteor_flail", name = "Meteor Flail", family = "flail", grade = 6, element = "earth", c = { rgb(80, 60, 50), OBSIDIAN, GOLD, EARTH }, p = { spikes = true, big = true }, desc = "The head is a fallen star, still cracked and glowing." },
	-- polearms
	{ id = "guard_halberd", name = "Guard Halberd", family = "halberd", grade = 3, element = "none", price = 14, c = { STEEL, WOOD, BRASS, MANA }, p = { len = 6.4 }, desc = "The cordon officer's best friend, when the cordon fails." },
	{ id = "glacier_halberd", name = "Glacier Halberd", family = "halberd", grade = 5, element = "frost", c = { FROST, rgb(50, 70, 100), rgb(220, 240, 255), FROST }, p = { len = 6.8 }, desc = "Cut from the ice of a cavern that was always snowing." },
	{ id = "guardpost_glaive", name = "Guardpost Glaive", family = "glaive", grade = 1, element = "none", price = 3, c = { STEEL, WOOD, IRON, MANA }, p = { len = 5.6 }, desc = "Long enough to keep a goblin well on the other side of the tape." },
	{ id = "galeblade_glaive", name = "Galeblade Glaive", family = "glaive", grade = 3, element = "wind", c = { rgb(214, 230, 226), rgb(36, 56, 50), SILVER, WIND }, p = { len = 6 }, desc = "Its blade is thin as paper and stronger than the shaft it rides." },
	{ id = "frostmoon_glaive", name = "Frostmoon Glaive", family = "glaive", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 6.2, hook = true }, desc = "A crescent of blue ice on a pole of white ash." },
	{ id = "solar_glaive", name = "Solar Glaive", family = "glaive", grade = 5, element = "holy", c = { rgb(250, 240, 214), rgb(80, 60, 40), GOLD, HOLY }, p = { len = 6.4, hook = true, gem = true }, desc = "It warms the hands of everyone standing behind it." },
	{ id = "voidmoon_glaive", name = "Voidmoon Glaive", family = "glaive", grade = 6, element = "void", c = { rgb(80, 66, 120), OBSIDIAN, VIOLET, VOID }, p = { len = 6.8, hook = true, gem = true }, desc = "The edge is darker than the blade. Light goes missing near it." },
	{ id = "breach_lance", name = "Breach Lance", family = "lance", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, BRASS, MANA }, p = { len = 6.2 }, desc = "Built to punch through a dungeon door, and whatever waits behind it." },
	{ id = "ironhorn_lance", name = "Ironhorn Lance", family = "lance", grade = 3, element = "earth", c = { rgb(150, 140, 128), LEATHER, BRONZE, EARTH }, p = { len = 6.4 }, desc = "Tipped with an armored beetle's horn. It doesn't chip." },
	{ id = "thunder_lance", name = "Thundercharge Lance", family = "lance", grade = 4, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { len = 6.8 }, desc = "It hits twice: once with the point, once with the thunder." },
	{ id = "dawnbreaker", name = "Dawnbreaker Lance", family = "lance", grade = 6, element = "holy", c = { rgb(246, 242, 230), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 7.4, gem = true }, desc = "Raised at sunrise over a cleared S-rank Gate. It has caught the light ever since." },

	-- ══ ASSASSIN ═════════════════════════════════════════════════════════════
	-- daggers
	{ id = "steel_dagger", name = "Hunter's Steel Dagger", family = "dagger", grade = 1, element = "none", price = 2, c = { STEEL, DARK, BRASS, MANA }, p = { len = 1.0 }, desc = "Licensed-Hunters-only steel. Enough for an E-rank Gate." },
	{ id = "goblin_fang", name = "Goblin-Fang Knife", family = "dagger", grade = 1, element = "none", price = 2, c = { BONE, WOOD, rgb(110, 90, 60), rgb(200, 255, 120) }, p = { len = 0.9, curve = 0.3 }, desc = "A goblin's tooth set in a wooden grip. Uglier than it is sharp." },
	{ id = "twin_stilettos", name = "Twin Fang Stilettos", family = "daggers", grade = 2, element = "none", price = 6, c = { STEEL, DARK, rgb(150, 30, 40), rgb(255, 80, 80) }, p = { len = 1.1 }, desc = "Thin, quick, and made to be used together." },
	{ id = "spider_kris", name = "Venom Spider Kris", family = "dagger", grade = 3, element = "venom", price = 14, c = { rgb(60, 70, 60), DARK, VENOM, VENOM }, p = { len = 1.2, wave = true }, desc = "The wavy blade holds a C-rank spider's venom gland in the guard." },
	{ id = "shadowglass", name = "Shadowglass Dirks", family = "daggers", grade = 5, element = "void", c = { rgb(30, 30, 46), DARK, VOID, VOID }, p = { len = 1.3 }, desc = "Black glass from an A-rank Gate. They make no sound at all." },
	{ id = "fang_of_the_deep", name = "Fang of the Deep Gate", family = "dagger", grade = 6, element = "void", c = { rgb(240, 240, 255), DARK, GOLD, rgb(255, 60, 90) }, p = { len = 1.5, curve = 0.4 }, desc = "A tooth from something an S-rank raid barely survived." },
	-- rapiers
	{ id = "duelist_rapier", name = "Duelist's Rapier", family = "rapier", grade = 3, element = "none", price = 15, c = { STEEL, DARK, GOLD, MANA }, p = { len = 3.6 }, desc = "For Hunters who'd rather not be hit at all." },
	{ id = "naga_needle", name = "Needle of the Naga", family = "rapier", grade = 4, element = "venom", c = { rgb(140, 220, 200), rgb(20, 60, 60), rgb(80, 200, 180), rgb(80, 255, 220) }, p = { len = 3.8 }, desc = "A naga's spine, straightened and sharpened." },
	{ id = "whisperwind_rapier", name = "Whisperwind Rapier", family = "rapier", grade = 5, element = "wind", c = { rgb(214, 232, 226), SEA, SILVER, WIND }, p = { len = 4 }, desc = "It moves before the wrist does." },
	{ id = "starneedle", name = "Starneedle", family = "rapier", grade = 6, element = "holy", c = { rgb(245, 245, 255), rgb(40, 40, 70), GOLD, HOLY }, p = { len = 4.2 }, desc = "Thin as a ray of light, and about as easy to dodge." },
	-- sai
	{ id = "practice_sai", name = "Practice Sai", family = "sai", grade = 1, element = "none", price = 2, c = { IRON, LEATHER, STEEL, MANA }, p = { len = 1.5 }, desc = "Blunt prongs for catching blades. A goblin's knife counts." },
	{ id = "iron_sai", name = "Iron Sai", family = "sai", grade = 2, element = "none", price = 6, c = { STEEL, DARK, BRASS, MANA }, p = { len = 1.7 }, desc = "Heavier than they look, faster than they should be." },
	{ id = "viper_sai", name = "Viper Sai", family = "sai", grade = 3, element = "venom", c = { rgb(80, 110, 80), DARK, JADE, VENOM }, p = { len = 1.8 }, desc = "The prongs are grooved, and the grooves are never quite dry." },
	{ id = "moonless_sai", name = "Moonless Sai", family = "sai", grade = 5, element = "void", c = { OBSIDIAN, DARK, rgb(160, 130, 230), VOID }, p = { len = 2, gem = true }, desc = "On a dark night you can't see them at all. Neither can anything else." },
	{ id = "stormprong_sai", name = "Stormprong Sai", family = "sai", grade = 6, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { len = 2.1, gem = true }, desc = "Sparks jump between the prongs when they're held apart." },
	-- katars and claws
	{ id = "punch_katars", name = "Punch-Blade Katars", family = "katar", grade = 1, element = "none", price = 2, c = { STEEL, LEATHER, IRON, MANA }, p = { len = 1.1 }, desc = "A blade on a fist grip. Simple, close, quick." },
	{ id = "wolf_katars", name = "Wolf-Fang Katars", family = "katar", grade = 2, element = "none", price = 6, c = { BONE, LEATHER, BRASS, MANA }, p = { len = 1.2, notched = true }, desc = "Dire-wolf fangs set into steel frames." },
	{ id = "frosttooth_katars", name = "Frost-Tooth Katars", family = "katar", grade = 3, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 1.3 }, desc = "The cuts they make sting with cold long after." },
	{ id = "silent_moon_katars", name = "Silent Moon Katars", family = "katar", grade = 5, element = "void", c = { rgb(50, 46, 70), OBSIDIAN, rgb(170, 140, 240), VOID }, p = { len = 1.5, gem = true }, desc = "Their owner never says a word in a raid. Neither do they." },
	{ id = "thunderclaw", name = "Thunderclaw Katars", family = "katar", grade = 6, element = "lightning", c = { rgb(230, 232, 245), NAVY, GOLD, BOLT }, p = { len = 1.6, gem = true }, desc = "The punch arrives a moment after the thunder does." },
	{ id = "bear_claws", name = "Bear-Claw Gauntlets", family = "claws", grade = 4, element = "frost", c = { rgb(230, 236, 240), rgb(60, 70, 80), rgb(200, 220, 240), FROST }, p = {}, desc = "An ice bear's claws, set on steel. Still cold." },
	-- whips and chains
	{ id = "hunting_whip", name = "Leather Hunting Whip", family = "whip", grade = 2, element = "none", price = 6, c = { LEATHER, DARK, BRASS, MANA }, p = { len = 5 }, desc = "Twelve feet of braided hide. The crack alone scatters giant rats." },
	{ id = "linked_chain_whip", name = "Linked Chain Whip", family = "whip", grade = 3, element = "none", c = { STEEL, DARK, SILVER, MANA }, p = { len = 5.5, chain = true }, desc = "Steel links with a blade at the end. It folds into a pocket." },
	{ id = "thornlash", name = "Thornlash", family = "whip", grade = 4, element = "venom", c = { rgb(70, 100, 60), DARK, JADE, VENOM }, p = { len = 5.8, thorns = true }, desc = "A vine from a B-rank jungle Gate, cured and braided. It still grows thorns." },
	{ id = "emberlash", name = "Emberlash", family = "whip", grade = 5, element = "fire", c = { rgb(120, 40, 30), DARK, GOLD, EMBER }, p = { len = 6.2, chain = true }, desc = "It writes lines of fire in the air and leaves them there a moment." },
	{ id = "voidcoil", name = "Voidcoil Whip", family = "whip", grade = 6, element = "void", c = { rgb(78, 64, 120), DARK, VIOLET, VOID }, p = { len = 6.6, chain = true, gem = true }, desc = "It is longer than it should be, and nobody can measure by how much." },
	{ id = "chain_blade", name = "Chain-Blade", family = "chainblade", grade = 4, element = "none", c = { STEEL, DARK, rgb(160, 160, 170), MANA }, p = { len = 2.4 }, desc = "A blade on a chain. It goes where you throw it and comes back." },
	{ id = "kusarigama", name = "Shadow Kusarigama", family = "kusarigama", grade = 4, element = "void", c = { rgb(60, 60, 70), DARK, rgb(120, 120, 130), VOID }, p = {}, desc = "A sickle, a chain, and a weight. Each one is a weapon." },

	-- ══ RANGER ═══════════════════════════════════════════════════════════════
	-- bows
	{ id = "hunting_bow", name = "Hunting Bow", family = "bow", grade = 1, element = "none", price = 3, c = { WOOD, DARK, STEEL, MANA }, p = { len = 3.6 }, desc = "A sporting bow, restrung for monsters." },
	{ id = "composite_bow", name = "Composite Bow", family = "bow", grade = 3, element = "none", price = 14, c = { rgb(70, 60, 50), DARK, BRASS, MANA }, p = { len = 4 }, desc = "Horn, sinew and wood. It throws an arrow very far." },
	{ id = "frostfeather_bow", name = "Frostfeather Bow", family = "bow", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 4.2 }, desc = "Fletched with feathers from a bird that only lives in snow Gates." },
	{ id = "wyvern_longbow", name = "Wyvern-Sinew Longbow", family = "bow", grade = 5, element = "venom", c = { rgb(80, 110, 80), DARK, GOLD, VENOM }, p = { len = 4.6 }, desc = "Strung with a wyvern's tendon. Only an A-rank can draw it." },
	{ id = "skypiercer", name = "Skypiercer", family = "bow", grade = 6, element = "wind", c = { rgb(230, 236, 255), rgb(30, 40, 70), GOLD, rgb(160, 220, 255) }, p = { len = 5 }, desc = "Its arrows don't come down." },
	{ id = "yew_longbow", name = "Yew Longbow", family = "longbow", grade = 1, element = "none", price = 3, c = { rgb(150, 100, 60), LEATHER, STEEL, MANA }, p = { len = 5 }, desc = "Taller than its archer. Patient, the way its archer has to be." },
	{ id = "sentry_longbow", name = "Sentry Longbow", family = "longbow", grade = 2, element = "none", price = 7, c = { rgb(70, 60, 52), DARK, BRASS, MANA }, p = { len = 5.2 }, desc = "Issued to the Gate watch on the rooftops. It reaches the far end of a street." },
	{ id = "galestring", name = "Galestring Longbow", family = "longbow", grade = 4, element = "wind", c = { rgb(200, 220, 210), SEA, SILVER, WIND }, p = { len = 5.4 }, desc = "The wind changes direction to help its arrows along." },
	{ id = "sunfire_longbow", name = "Sunfire Longbow", family = "longbow", grade = 5, element = "fire", c = { rgb(150, 60, 30), DARK, GOLD, EMBER }, p = { len = 5.6, gem = true }, desc = "Each arrow catches fire the moment it leaves the string." },
	{ id = "aurora_longbow", name = "Aurora Longbow", family = "longbow", grade = 6, element = "frost", c = { rgb(220, 240, 255), NAVY, SILVER, FROST }, p = { len = 6, gem = true }, desc = "Its arrows trail colored light across the sky like a winter night." },
	-- crossbows
	{ id = "hand_crossbow", name = "Hand Crossbow", family = "crossbow", grade = 2, element = "none", price = 6, c = { IRON, WOOD, BRASS, MANA }, p = { small = true }, desc = "Fits in a coat pocket. Fits a bolt into a goblin's knee." },
	{ id = "repeater", name = "Repeating Crossbow", family = "crossbow", grade = 3, element = "none", price = 13, c = { rgb(90, 90, 96), WOOD, BRASS, MANA }, p = { len = 2 }, desc = "Six bolts in four seconds. Reloading takes longer." },
	{ id = "venom_repeater", name = "Venom Repeater", family = "crossbow", grade = 4, element = "venom", c = { rgb(70, 90, 64), DARK, JADE, VENOM }, p = {}, desc = "Six bolts, six stings." },
	{ id = "windlass_arbalest", name = "Windlass Arbalest", family = "arbalest", grade = 2, element = "none", price = 8, c = { IRON, WOOD, BRASS, MANA }, p = {}, desc = "Slow to wind, quick to end an argument." },
	{ id = "siege_arbalest", name = "Siege Arbalest", family = "arbalest", grade = 3, element = "earth", c = { STONE, rgb(70, 50, 36), BRONZE, EARTH }, p = { big = true }, desc = "Built to pin a cave troll to the wall it came through." },
	{ id = "frostbolt_arbalest", name = "Frostbolt Arbalest", family = "arbalest", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = {}, desc = "Its bolts freeze the air they pass through." },
	{ id = "thunder_arbalest", name = "Thunder Arbalest", family = "arbalest", grade = 5, element = "lightning", c = { rgb(200, 206, 220), OBSIDIAN, GOLD, BOLT }, p = { big = true, gem = true }, desc = "The bolt and the thunderclap arrive together." },
	{ id = "eclipse_arbalest", name = "Eclipse Arbalest", family = "arbalest", grade = 6, element = "void", c = { OBSIDIAN, DARK, VIOLET, VOID }, p = { big = true, gem = true }, desc = "Every shot dims the room a little." },
	-- thrown
	{ id = "practice_javelins", name = "Practice Javelins", family = "javelin", grade = 1, element = "none", price = 2, c = { STEEL, WOOD, IRON, MANA }, p = { len = 4 }, desc = "Three light javelins and a strong shoulder." },
	{ id = "barbed_javelins", name = "Hooked Javelins", family = "javelin", grade = 2, element = "none", price = 6, c = { STEEL, rgb(70, 50, 36), BRASS, MANA }, p = { len = 4.2 }, desc = "Easy to throw, hard to pull back out of a hobgoblin's shield." },
	{ id = "hornet_javelins", name = "Hornet Javelins", family = "javelin", grade = 3, element = "venom", c = { rgb(220, 200, 80), DARK, JADE, VENOM }, p = { len = 4.4 }, desc = "Yellow and black, with a sting like their namesake." },
	{ id = "thunderbolt_javelins", name = "Thunderbolt Javelins", family = "javelin", grade = 4, element = "lightning", c = { rgb(225, 230, 245), NAVY, GOLD, BOLT }, p = { len = 4.6 }, desc = "Thrown up, they come down as lightning." },
	{ id = "windrunner_javelins", name = "Windrunner Javelins", family = "javelin", grade = 5, element = "wind", c = { rgb(210, 232, 226), SEA, SILVER, WIND }, p = { len = 4.8, gem = true }, desc = "They curve around a corner if you ask nicely." },
	{ id = "throwing_knife_belt", name = "Throwing Knife Belt", family = "kunai", grade = 1, element = "none", price = 2, c = { STEEL, LEATHER, IRON, MANA }, p = {}, desc = "Six balanced knives on a strap. Five, usually." },
	{ id = "kunai_bandolier", name = "Kunai Bandolier", family = "kunai", grade = 2, element = "none", price = 6, c = { rgb(60, 62, 70), DARK, STEEL, MANA }, p = {}, desc = "Black steel, ring pommels, a strap across the chest." },
	{ id = "ember_kunai", name = "Ember Kunai", family = "kunai", grade = 3, element = "fire", c = { rgb(120, 60, 40), DARK, BRASS, EMBER }, p = {}, desc = "Each one leaves a thread of smoke in the air." },
	{ id = "shade_kunai", name = "Shade Kunai", family = "kunai", grade = 4, element = "void", c = { OBSIDIAN, DARK, rgb(150, 120, 220), VOID }, p = {}, desc = "They come back to the belt by themselves. Nobody knows how." },
	{ id = "galeforce_kunai", name = "Galeforce Kunai", family = "kunai", grade = 6, element = "wind", c = { rgb(220, 236, 230), SEA, GOLD, WIND }, p = { gem = true }, desc = "Thrown in a fan of six, they arrive as one." },
	{ id = "chakrams", name = "Moonring Chakrams", family = "chakram", grade = 3, element = "none", c = { rgb(220, 226, 240), DARK, GOLD, rgb(200, 220, 255) }, p = { size = 1.1 }, desc = "Two rings of sharpened silver." },
	{ id = "sunwheel_chakrams", name = "Sunwheel Chakrams", family = "chakram", grade = 5, element = "holy", c = { rgb(255, 236, 190), DARK, GOLD, HOLY }, p = { size = 1.25, rays = true }, desc = "They throw light as they spin." },

	-- ══ MAGE ═════════════════════════════════════════════════════════════════
	-- staves and wands
	{ id = "apprentice_wand", name = "Apprentice's Wand", family = "wand", grade = 1, element = "none", price = 3, c = { WOOD, DARK, BRASS, MANA }, p = { len = 1.6 }, desc = "A crystal sliver in carved wood. Every Mage's first." },
	{ id = "spark_wand", name = "Spark Wand", family = "wand", grade = 1, element = "lightning", price = 3, c = { rgb(120, 100, 70), DARK, BRASS, BOLT }, p = { len = 1.5 }, desc = "It sparks when you're nervous. You'll be nervous." },
	{ id = "thunderwood_wand", name = "Thunderwood Wand", family = "wand", grade = 3, element = "lightning", c = { rgb(70, 60, 50), DARK, GOLD, BOLT }, p = { len = 1.8 }, desc = "Cut from a tree that lightning struck nine times." },
	{ id = "mana_staff", name = "Mana-Conductive Staff", family = "staff", grade = 3, element = "none", price = 16, c = { WOOD, DARK, BRASS, MANA }, p = { len = 5 }, desc = "A crystal core in carved wood. It hums under the hand." },
	{ id = "frostfire_staff", name = "Frostfire Staff", family = "staff", grade = 4, element = "frost", c = { rgb(60, 60, 80), DARK, rgb(220, 230, 255), rgb(255, 140, 220) }, p = { len = 5.2, prongs = true }, desc = "Hot and cold at once. Nobody can explain it, including the smith." },
	{ id = "sage_staff", name = "Sage's Crystal Staff", family = "staff", grade = 5, element = "frost", c = { rgb(230, 230, 240), rgb(40, 40, 60), GOLD, rgb(150, 230, 255) }, p = { len = 5.4, rings = true }, desc = "Three rings of crystal turn around the head." },
	{ id = "deep_gate_staff", name = "Staff of the Deep Gate", family = "staff", grade = 6, element = "void", c = { rgb(20, 20, 40), DARK, GOLD, VOID }, p = { len = 5.8, rings = true, prongs = true }, desc = "Looking at the orb too long makes you feel like you're falling." },
	-- foci
	{ id = "focus_orb", name = "Focus Orb", family = "orb", grade = 2, element = "none", price = 8, c = { rgb(150, 200, 255), DARK, BRASS, MANA }, p = { size = 0.8 }, desc = "A floating sphere of polished crystal." },
	{ id = "cracked_crystal", name = "Cracked Mana Crystal", family = "crystal", grade = 1, element = "none", price = 3, c = { rgb(170, 210, 255), DARK, BRASS, MANA }, p = { size = 0.7 }, desc = "An E-rank core with a crack in it. Still works, mostly." },
	{ id = "caged_ember", name = "Caged Ember Crystal", family = "crystal", grade = 3, element = "fire", c = { rgb(255, 170, 120), DARK, BRASS, FIRE }, p = { size = 0.85 }, desc = "A fire core in an iron cage. Keep it away from paper." },
	{ id = "stormglass", name = "Stormglass Focus", family = "crystal", grade = 4, element = "lightning", c = { rgb(255, 246, 190), NAVY, SILVER, BOLT }, p = { size = 0.9 }, desc = "A storm in a glass ball. It rattles the cage when it's restless." },
	{ id = "rimeheart", name = "Rimeheart Focus", family = "crystal", grade = 5, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { size = 1, rings = true }, desc = "A core that beats once a minute and frosts the air each time." },
	{ id = "abyss_lens", name = "Abyss Lens", family = "crystal", grade = 6, element = "void", c = { rgb(60, 40, 100), OBSIDIAN, GOLD, VOID }, p = { size = 1.1, rings = true }, desc = "Look into it and something looks back, politely." },
	-- books and tablets
	{ id = "field_spellbook", name = "Field Spellbook", family = "codex", grade = 2, element = "none", price = 8, c = { rgb(60, 70, 110), DARK, BRASS, MANA }, p = { size = 0.9 }, desc = "Dog-eared, annotated, coffee-stained. It floats when it's open." },
	{ id = "book_of_gales", name = "Book of Gales", family = "codex", grade = 3, element = "wind", c = { rgb(60, 110, 90), DARK, SILVER, WIND }, p = { size = 1 }, desc = "Its pages turn themselves, and a breeze comes off every one." },
	{ id = "ember_grimoire", name = "Grimoire of Embers", family = "tome", grade = 4, element = "fire", c = { rgb(120, 40, 30), DARK, GOLD, FIRE }, p = { size = 1 }, desc = "The pages are warm. Some of them are burning, slowly, forever." },
	{ id = "void_codex", name = "Void Codex", family = "tome", grade = 5, element = "void", c = { rgb(30, 20, 50), DARK, rgb(150, 100, 230), VOID }, p = { size = 1.1 }, desc = "Recovered from a Double Dungeon. The Association wants it back." },
	{ id = "codex_of_thunders", name = "Codex of Thunders", family = "codex", grade = 5, element = "lightning", c = { rgb(40, 50, 90), DARK, GOLD, BOLT }, p = { size = 1.1 }, desc = "Reading it aloud is not recommended indoors." },
	{ id = "last_page", name = "The Last Page", family = "codex", grade = 6, element = "holy", c = { rgb(240, 232, 210), rgb(60, 50, 40), GOLD, HOLY }, p = { size = 1.2 }, desc = "Whatever is written on its last page comes true. The page is blank. Everyone is relieved." },
	{ id = "clay_tablet", name = "Clay Rune Tablet", family = "tablet", grade = 1, element = "earth", price = 3, c = { rgb(170, 120, 80), DARK, BRONZE, EARTH }, p = {}, desc = "Five runes pressed into clay. A beginner's whole library." },
	{ id = "slate_tablet", name = "Slate Rune Tablet", family = "tablet", grade = 2, element = "none", price = 7, c = { rgb(80, 86, 96), DARK, SILVER, MANA }, p = {}, desc = "Cut from the floor of an E-rank Gate, runes and all." },
	{ id = "frost_tablet", name = "Frost Rune Tablet", family = "tablet", grade = 4, element = "frost", c = { rgb(180, 210, 230), NAVY, SILVER, FROST }, p = { big = true }, desc = "The runes are carved into ice that has never melted." },
	{ id = "furnace_tablet", name = "Furnace Rune Tablet", family = "tablet", grade = 5, element = "fire", c = { rgb(90, 50, 40), DARK, GOLD, EMBER }, p = { big = true }, desc = "Hot enough to cook on. Please don't." },
	{ id = "deep_rune_tablet", name = "Tablet of the Deep Runes", family = "tablet", grade = 6, element = "void", c = { rgb(30, 26, 46), DARK, GOLD, VOID }, p = { big = true, gem = true }, desc = "Nobody can read it. Everyone who tries dreams the same dream." },
	-- war fans
	{ id = "paper_warfan", name = "Paper War Fan", family = "warfan", grade = 2, element = "wind", price = 7, c = { rgb(240, 232, 214), WOOD, CRIMSON, WIND }, p = { size = 1.2 }, desc = "Paper and bamboo, folded with a little mana. It shouldn't be this sharp." },
	{ id = "ironrib_fan", name = "Iron-Ribbed War Fan", family = "warfan", grade = 3, element = "wind", c = { rgb(200, 206, 214), DARK, STEEL, WIND }, p = { size = 1.3, tips = true }, desc = "Steel ribs and silk. Close it to block, open it to cut." },
	{ id = "peacock_fan", name = "Flame Peacock Fan", family = "warfan", grade = 4, element = "fire", c = { rgb(255, 150, 90), CRIMSON, GOLD, EMBER }, p = { size = 1.4, gem = true, tips = true }, desc = "Every rib ends in a feather of fire." },
	{ id = "frost_lotus_fan", name = "Frost Lotus Fan", family = "warfan", grade = 5, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { size = 1.5, gem = true }, desc = "Open, it is a lotus of ice. Closed, it is a club of ice." },
	{ id = "ninth_wind_fan", name = "Fan of the Ninth Wind", family = "warfan", grade = 6, element = "wind", c = { rgb(230, 246, 240), rgb(40, 60, 56), GOLD, WIND }, p = { size = 1.6, gem = true, tips = true }, desc = "There are eight winds. This fan makes the ninth." },

	-- ══ HEALER ═══════════════════════════════════════════════════════════════
	-- lanterns and thuribles
	{ id = "field_lantern", name = "Field Lantern", family = "censer", grade = 1, element = "holy", price = 2, c = { rgb(200, 200, 190), DARK, BRASS, HOLY }, p = {}, desc = "A battery lantern with a crystal in it. The light feels kind." },
	{ id = "mercy_lantern", name = "Lantern of Mercy", family = "censer", grade = 3, element = "holy", price = 14, c = { rgb(230, 220, 190), DARK, GOLD, rgb(255, 240, 180) }, p = {}, desc = "Its light makes wounds close a little faster." },
	{ id = "stormlight_lantern", name = "Stormlight Lantern", family = "censer", grade = 4, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = {}, desc = "Lightning in a jar, tamed to a steady glow." },
	{ id = "long_night_lantern", name = "Lantern of the Long Night", family = "censer", grade = 6, element = "holy", c = { rgb(240, 232, 210), OBSIDIAN, GOLD, HOLY }, p = { big = true }, desc = "Carried through a night that lasted three days. It did not dim once." },
	{ id = "tin_thurible", name = "Tin Thurible", family = "thurible", grade = 1, element = "none", price = 2, c = { rgb(170, 170, 176), DARK, STEEL, rgb(200, 230, 255) }, p = {}, desc = "Burns mana crystal dust. Smells like rain." },
	{ id = "cedar_thurible", name = "Cedar Thurible", family = "thurible", grade = 2, element = "earth", price = 6, c = { BRONZE, LEATHER, BRASS, EARTH }, p = {}, desc = "Cedar smoke and quiet. Patients sleep better near it." },
	{ id = "silver_thurible", name = "Silver Thurible", family = "thurible", grade = 3, element = "holy", c = { SILVER, DARK, GOLD, HOLY }, p = { gem = true }, desc = "Its smoke settles on a wound like a clean bandage." },
	{ id = "mistveil_thurible", name = "Mistveil Thurible", family = "thurible", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { gem = true }, desc = "A cool mist pours out and hides the wounded from what hurt them." },
	{ id = "thousand_mornings", name = "Thurible of a Thousand Mornings", family = "thurible", grade = 6, element = "holy", c = { rgb(255, 240, 200), rgb(60, 50, 40), GOLD, HOLY }, p = { gem = true, big = true }, desc = "It has been swung over more recoveries than anyone has counted." },
	-- bells
	{ id = "shrine_handbell", name = "Shrine Handbell", family = "bell", grade = 1, element = "holy", price = 2, c = { BRASS, WOOD, GOLD, HOLY }, p = { size = 0.9 }, desc = "Its ring calms a frightened crowd. Sometimes a frightened Hunter." },
	{ id = "mending_bell", name = "Brass Mending Bell", family = "bell", grade = 2, element = "holy", price = 6, c = { BRONZE, LEATHER, GOLD, HOLY }, p = { size = 1 }, desc = "Every chime knits a small wound shut." },
	{ id = "windchime_bell", name = "Windchime Bell", family = "bell", grade = 3, element = "wind", c = { SILVER, rgb(40, 60, 56), JADE, WIND }, p = { size = 1, chimes = true }, desc = "It rings in a wind nobody else can feel, and breathing gets easier." },
	{ id = "frostglass_bell", name = "Frostglass Bell", family = "bell", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { size = 1.1, chimes = true }, desc = "Its cold note numbs pain the way snow does." },
	{ id = "clear_morning_bell", name = "Bell of Clear Morning", family = "bell", grade = 5, element = "holy", c = { rgb(250, 240, 210), rgb(60, 50, 80), GOLD, HOLY }, p = { size = 1.2, chimes = true, gem = true }, desc = "Rung once at the end of a raid, it clears the fear out of a room." },
	{ id = "dawnsong_bell", name = "Dawnsong Bell", family = "bell", grade = 6, element = "holy", c = { rgb(255, 236, 180), rgb(70, 50, 40), GOLD, HOLY }, p = { size = 1.3, chimes = true, gem = true }, desc = "When it rings, wounded Hunters sit up to see where the sunrise is." },
	-- rods, scepters, crescents
	{ id = "willow_rod", name = "Willow Rod", family = "rod", grade = 2, element = "wind", price = 6, c = { rgb(150, 130, 90), LEATHER, SILVER, WIND }, p = { len = 4.2 }, desc = "Bends in the wind and never breaks. Healers like that in a rod." },
	{ id = "sanctum_rod", name = "Sanctum Rod", family = "rod", grade = 5, element = "holy", c = { rgb(240, 240, 250), rgb(60, 60, 80), GOLD, rgb(140, 255, 200) }, p = { len = 4.6, rings = true }, desc = "A Healer's rod, worn smooth by a thousand raids." },
	{ id = "medic_scepter", name = "Field Medic's Scepter", family = "scepter", grade = 1, element = "holy", price = 3, c = { SILVER, rgb(40, 60, 110), rgb(220, 60, 60), HOLY }, p = { len = 1.8 }, desc = "Half baton, half focus. Every Healer's first." },
	{ id = "jade_scepter", name = "Jade Scepter", family = "scepter", grade = 2, element = "earth", price = 7, c = { JADE, DARK, GOLD, rgb(140, 255, 180) }, p = { len = 1.9 }, desc = "Green stone that warms in the hand when someone nearby is hurt." },
	{ id = "sunstone_scepter", name = "Sunstone Scepter", family = "scepter", grade = 4, element = "fire", c = { rgb(255, 190, 120), rgb(80, 50, 30), GOLD, EMBER }, p = { len = 2.1, wings = true }, desc = "Its warmth gets cold hands moving again." },
	{ id = "stillwater_scepter", name = "Scepter of Still Water", family = "scepter", grade = 5, element = "frost", c = { rgb(190, 230, 245), NAVY, SILVER, FROST }, p = { len = 2.2, wings = true, gem = true }, desc = "Panic stops where its light reaches." },
	{ id = "dawn_scepter", name = "Scepter of Dawn", family = "scepter", grade = 6, element = "holy", c = { rgb(255, 246, 220), rgb(70, 50, 40), GOLD, HOLY }, p = { len = 2.4, wings = true, gem = true }, desc = "A sunrise on a stick, and every raid's favorite sight." },
	{ id = "pilgrim_crescent", name = "Pilgrim's Crescent Staff", family = "crescent", grade = 2, element = "holy", price = 7, c = { WOOD, LEATHER, SILVER, HOLY }, p = { len = 5 }, desc = "A walking staff with a silver moon on top. It has walked a long way." },
	{ id = "moonwell_staff", name = "Moonwell Staff", family = "crescent", grade = 3, element = "frost", c = { rgb(200, 220, 240), NAVY, SILVER, FROST }, p = { len = 5.2 }, desc = "Water gathers in the crescent's bowl, and it heals what it touches." },
	{ id = "verdant_crescent", name = "Verdant Crescent", family = "crescent", grade = 4, element = "earth", c = { rgb(110, 90, 60), rgb(40, 60, 30), JADE, rgb(150, 230, 120) }, p = { len = 5.4, vines = true }, desc = "Living wood. It puts out leaves in spring." },
	{ id = "halo_crescent", name = "Halo Crescent", family = "crescent", grade = 5, element = "holy", c = { rgb(250, 246, 230), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 5.6, rings = true }, desc = "A ring of light hangs inside the crescent and does not fall." },
	{ id = "last_light", name = "Last Light Crescent", family = "crescent", grade = 6, element = "holy", c = { rgb(255, 250, 236), rgb(50, 40, 60), GOLD, HOLY }, p = { len = 6, rings = true, gem = true }, desc = "It was lit at the end of the worst raid anyone remembers, and never went out." },

	-- ══ (v0.20) EVERY FAMILY AT EVERY GRADE: gaps filled in the older families ═══════
	{ id = "training_greatsword", name = "Training Greatsword", family = "greatsword", grade = 2, element = "none", price = 8, c = { IRON, LEATHER, STEEL, MANA }, p = { len = 4, width = 0.55 }, desc = "Blunt for the first year, sharp after. It builds shoulders either way." },
	{ id = "galley_cleaver", name = "Galley Cleaver", family = "cleaver", grade = 3, element = "none", price = 14, c = { STEEL, DARK, BRASS, MANA }, p = { len = 2.4, width = 0.95 }, desc = "A ship's cook's cleaver, sized up for a C-rank kitchen." },
	{ id = "harvest_scythe", name = "Harvest Scythe", family = "scythe", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, IRON, MANA }, p = { len = 5 }, desc = "Off a farmhouse wall and into a Gate. It reaps differently now." },
	{ id = "ironbark_axe", name = "Ironbark Axe", family = "axe", grade = 4, element = "earth", c = { STONE, WOOD, BRONZE, EARTH }, p = { len = 2.8 }, desc = "The haft is Gate-forest ironbark. It has never once splintered." },
	{ id = "hatchet_pair", name = "Hatchet Pair", family = "axes", grade = 2, element = "none", price = 6, c = { STEEL, WOOD, IRON, MANA }, p = { len = 2.2 }, desc = "Two hardware-store hatchets and an attitude." },
	{ id = "eclipse_twin_axes", name = "Eclipse Twin Axes", family = "axes", grade = 6, element = "void", c = { rgb(80, 66, 120), OBSIDIAN, VIOLET, VOID }, p = { len = 2.8, double = true, gem = true }, desc = "Each one dims the light a little. Together they make their own dusk." },
	{ id = "sledge_warhammer", name = "Sledge Warhammer", family = "warhammer", grade = 2, element = "none", price = 7, c = { IRON, WOOD, STEEL, MANA }, p = { len = 4 }, desc = "A demolition sledge with a spike welded on. It opens doors, and whatever waits behind them." },
	{ id = "builders_hammer", name = "Builder's Hammer", family = "hammer", grade = 2, element = "none", price = 6, c = { IRON, WOOD, STEEL, MANA }, p = { len = 3 }, desc = "A construction-site hammer, a little bigger than any job needs." },
	{ id = "cadet_halberd", name = "Cadet's Halberd", family = "halberd", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, IRON, MANA }, p = { len = 6 }, desc = "Association academy issue. Every cadet learns to stand behind one." },
	{ id = "fencing_rapier", name = "Fencing-Hall Rapier", family = "rapier", grade = 2, element = "none", price = 7, c = { STEEL, DARK, SILVER, MANA }, p = { len = 3.4 }, desc = "A sport blade given a real point. The footwork came with it." },
	{ id = "catclaw_gloves", name = "Cat-Claw Gloves", family = "claws", grade = 2, element = "none", price = 6, c = { STEEL, LEATHER, IRON, MANA }, p = {}, desc = "Three short hooks on each glove. Good for climbing, better for fighting." },
	{ id = "wyrmclaw", name = "Wyrmclaw Gauntlets", family = "claws", grade = 6, element = "fire", c = { rgb(80, 40, 40), OBSIDIAN, GOLD, EMBER }, p = { big = true }, desc = "Claws as long as daggers, hot enough to glow in the dark." },
	{ id = "rope_dart_blade", name = "Rope-Dart Blade", family = "chainblade", grade = 2, element = "none", price = 6, c = { STEEL, DARK, IRON, MANA }, p = { len = 2 }, desc = "A short blade on a long chain. Practice first. Then practice more." },
	{ id = "starchain_blade", name = "Starchain Blade", family = "chainblade", grade = 6, element = "holy", c = { rgb(245, 245, 255), rgb(40, 40, 70), GOLD, HOLY }, p = { len = 2.8 }, desc = "The chain shines like a line of stars when it's thrown." },
	{ id = "field_kusarigama", name = "Field Kusarigama", family = "kusarigama", grade = 2, element = "none", price = 7, c = { STEEL, WOOD, IRON, MANA }, p = {}, desc = "A sickle, a chain, a weight, and a lot of bruised shins while learning." },
	{ id = "thunderchain_kusarigama", name = "Thunderchain Kusarigama", family = "kusarigama", grade = 6, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = {}, desc = "Lightning runs the length of the chain whenever it's swung." },
	{ id = "starbolt_crossbow", name = "Starbolt Crossbow", family = "crossbow", grade = 6, element = "holy", c = { rgb(240, 236, 226), rgb(40, 40, 70), GOLD, HOLY }, p = {}, desc = "Its bolts are forged from light and land like falling stars." },
	{ id = "steel_ring_chakrams", name = "Steel Ring Chakrams", family = "chakram", grade = 2, element = "none", price = 7, c = { STEEL, DARK, IRON, MANA }, p = { size = 1 }, desc = "Two sharpened rings. Throw one, catch one." },
	{ id = "oak_practice_staff", name = "Oak Practice Staff", family = "staff", grade = 2, element = "none", price = 7, c = { WOOD, DARK, BRASS, MANA }, p = { len = 4.8 }, desc = "A plain oak staff with a crystal chip on top. It conducts, a little." },
	{ id = "starlight_wand", name = "Starlight Wand", family = "wand", grade = 5, element = "holy", c = { rgb(240, 240, 255), DARK, GOLD, HOLY }, p = { len = 1.9 }, desc = "Its tip leaves a line of small stars hanging in the air." },
	{ id = "moonglass_orb", name = "Moonglass Orb", family = "orb", grade = 4, element = "frost", c = { rgb(200, 220, 250), NAVY, SILVER, FROST }, p = { size = 0.9 }, desc = "A sphere of pale glass with a slow snowfall inside." },
	{ id = "quiet_sun_orb", name = "Orb of the Quiet Sun", family = "orb", grade = 6, element = "fire", c = { rgb(255, 200, 120), DARK, GOLD, EMBER }, p = { size = 1.05 }, desc = "A small sun, held still. It is very warm and very patient." },
	{ id = "students_grimoire", name = "Student's Grimoire", family = "tome", grade = 2, element = "none", price = 8, c = { rgb(60, 70, 110), DARK, BRASS, MANA }, p = { size = 0.9 }, desc = "Half the pages are lecture notes. The other half work." },
    {id="alley_twins",name="Alley Twins",family="daggers",grade=1,element="none",c={STEEL,DARK,BRASS,MANA},p={len=1.05},desc="Matched blades issued to new assassins."},
    {id="vesper_wand",name="Vesper Needle",family="wand",grade=6,element="void",c={rgb(114,91,178),NAVY,SILVER,VOID},p={len=2.15,gem=true},desc="A sliver of night trapped in a silver setting."},
    {id="sunbreak_staff",name="Sunbreak",family="staff",grade=6,element="fire",c={rgb(208,95,52),DARK,GOLD,EMBER},p={len=5.2,prongs=true},desc="A molten core suspended between three black tines."},
    {id="ferry_bell",name="Ferryman's Bell",family="censer",grade=4,element="holy",c={rgb(92,167,155),NAVY,GOLD,HOLY},p={size=1.05},desc="The last bell from the flooded harbor."},
    {id="sleet_string",name="Sleet String",family="bow",grade=4,element="frost",c={rgb(124,175,215),NAVY,SILVER,FROST},p={len=4.15},desc="Icicles form along its limbs between shots."},
    {id="pulse_ledger",name="Pulse Ledger",family="tome",grade=6,element="lightning",c={rgb(64,91,148),NAVY,GOLD,BOLT},p={size=1.16},desc="A storm chart that updates before lightning strikes."},
    {id="coil_fangs",name="Coil Fangs",family="daggers",grade=6,element="lightning",c={rgb(165,198,236),NAVY,GOLD,BOLT},p={len=1.53},desc="One blade hums whenever the other moves."},
    {id="aurora_lens",name="Aurora Lens",family="orb",grade=5,element="wind",c={rgb(105,225,199),DARK,SILVER,WIND},p={size=1.08},desc="A miniature aurora swirls in the glass."},

	-- ══ (v0.20) THE NEW FAMILIES: four each, low to S ═════════════════════════
	-- fighter: falchions
	{ id = "militia_falchion", name = "Militia Falchion", family = "falchion", grade = 1, element = "none", price = 3, c = { STEEL, WOOD, IRON, MANA }, p = { len = 2.6, width = 0.42 }, desc = "A broad chopping blade from a neighborhood watch armory. It wants to be swung, not fenced with." },
	{ id = "saltmarsh_falchion", name = "Saltmarsh Falchion", family = "falchion", grade = 3, element = "frost", c = { rgb(200, 214, 222), SEA, SILVER, FROST }, p = { len = 2.9, width = 0.48 }, desc = "Forged on the coast from a C-rank Gate's ice. Salt never rusts it." },
	{ id = "cinderfang_falchion", name = "Cinderfang Falchion", family = "falchion", grade = 5, element = "fire", c = { rgb(70, 60, 58), CRIMSON, GOLD, EMBER }, p = { len = 3.2, width = 0.55, gem = true }, desc = "Black steel with a glowing edge that hisses in the rain." },
	{ id = "tempest_falchion", name = "Tempest Falchion", family = "falchion", grade = 6, element = "lightning", c = { rgb(226, 230, 244), OBSIDIAN, GOLD, BOLT }, p = { len = 3.4, width = 0.6, gem = true }, desc = "Every swing is followed, a heartbeat later, by its own thunder." },
	-- tanker: war picks, bardiches, arm-shields, round shields, war clubs, shield and spear
	{ id = "quarry_pick", name = "Quarryman's War Pick", family = "warpick", grade = 2, element = "none", price = 7, c = { IRON, WOOD, STEEL, MANA }, p = { len = 2.8 }, desc = "A mining pick with the handle cut short. It opens shells the way it once opened rock." },
	{ id = "beetle_breaker_pick", name = "Beetle-Breaker Pick", family = "warpick", grade = 3, element = "earth", c = { STONE, LEATHER, BRONZE, EARTH }, p = { len = 3 }, desc = "Made for armored insects. The point goes where a hammer can't." },
	{ id = "rimespike_pick", name = "Rimespike War Pick", family = "warpick", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 3.2 }, desc = "The point is ice, harder than the steel it's set in." },
	{ id = "skyfallen_pick", name = "Skyfallen Pick", family = "warpick", grade = 6, element = "void", c = { rgb(84, 72, 128), OBSIDIAN, VIOLET, VOID }, p = { len = 3.6, gem = true }, desc = "Its point was a shard of something that fell through an S-rank Gate's sky." },
	{ id = "night_watch_bardiche", name = "Night Watch Bardiche", family = "bardiche", grade = 1, element = "none", price = 3, c = { STEEL, WOOD, IRON, MANA }, p = { len = 5.4 }, desc = "A long crescent of iron on a pole. The night watch leans on it, and so do goblins, briefly." },
	{ id = "ashen_bardiche", name = "Ashen Bardiche", family = "bardiche", grade = 3, element = "fire", c = { rgb(110, 100, 96), DARK, BRASS, FIRE }, p = { len = 5.8 }, desc = "The blade is dark with old soot and bright along the edge." },
	{ id = "galewall_bardiche", name = "Galewall Bardiche", family = "bardiche", grade = 5, element = "wind", c = { rgb(214, 230, 226), SEA, SILVER, WIND }, p = { len = 6.2, gem = true }, desc = "Swung in a circle, it raises a wall of wind no arrow crosses." },
	{ id = "titanmoon_bardiche", name = "Titanmoon Bardiche", family = "bardiche", grade = 6, element = "holy", c = { rgb(246, 240, 226), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 6.6, gem = true }, desc = "A moon's curve of white steel, carried at the front of S-rank raids." },
	{ id = "patrol_armshield", name = "Patrol Arm-Shield", family = "spikeshield", grade = 2, element = "none", price = 7, c = { rgb(70, 76, 86), LEATHER, STEEL, MANA }, p = {}, desc = "Strapped to the forearm, a spike in the middle. Riot gear with opinions." },
	{ id = "porcupine_armshield", name = "Porcupine Arm-Shield", family = "spikeshield", grade = 3, element = "venom", c = { rgb(90, 104, 80), DARK, JADE, VENOM }, p = { spikes = true }, desc = "Quills from a C-rank beast, set in rows. Nothing leans on it twice." },
	{ id = "bastion_armshield", name = "Bastion Arm-Shield", family = "spikeshield", grade = 4, element = "earth", c = { STONE, DARK, BRONZE, EARTH }, p = { spikes = true, big = true }, desc = "A slab of Gate granite on a steel frame, and a spike as long as a forearm." },
	{ id = "sunspike_armshield", name = "Sunspike Arm-Shield", family = "spikeshield", grade = 6, element = "holy", c = { rgb(240, 232, 214), rgb(60, 50, 80), GOLD, HOLY }, p = { spikes = true, big = true, gem = true }, desc = "It flares like noon when something strikes it, and strikes back." },
	{ id = "linden_round", name = "Linden Round Shield & Hatchet", family = "roundshield", grade = 1, element = "none", price = 3, c = { WOOD, LEATHER, IRON, MANA }, p = {}, desc = "Planks of linden wood, an iron rim, a hatchet. Old ways, new monsters." },
	{ id = "striped_round", name = "Striped Round Shield & Axe", family = "roundshield", grade = 3, element = "none", price = 14, c = { rgb(150, 60, 50), DARK, STEEL, MANA }, p = { studs = true }, desc = "Painted in stripes so the party can find its Tanker in the dark." },
	{ id = "frostfjord_round", name = "Frostfjord Round Shield & Axe", family = "roundshield", grade = 5, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { studs = true, gem = true }, desc = "Frost creeps across the boards every time it takes a blow." },
	{ id = "stormwall_round", name = "Stormwall Round Shield & Axe", family = "roundshield", grade = 6, element = "lightning", c = { rgb(200, 206, 220), OBSIDIAN, GOLD, BOLT }, p = { studs = true, gem = true }, desc = "The boss in the middle crackles. So does anything that hits it." },
	{ id = "oak_war_club", name = "Oak War Club", family = "warclub", grade = 2, element = "none", price = 6, c = { WOOD, LEATHER, IRON, MANA }, p = { len = 3.2 }, desc = "A length of oak bound in iron. Simple tools for simple problems." },
	{ id = "studded_war_club", name = "Iron-Studded War Club", family = "warclub", grade = 3, element = "none", price = 14, c = { rgb(60, 56, 56), LEATHER, STEEL, MANA }, p = { len = 3.6, studs = true }, desc = "Eight sides, forty studs, one direction: down." },
	{ id = "magma_war_club", name = "Magma-Core War Club", family = "warclub", grade = 4, element = "fire", c = { rgb(70, 50, 44), DARK, BRASS, EMBER }, p = { len = 3.8, studs = true }, desc = "Cracks run through it, and they glow." },
	{ id = "mountain_root_club", name = "Mountain-Root War Club", family = "warclub", grade = 6, element = "earth", c = { rgb(110, 96, 80), DARK, GOLD, EARTH }, p = { len = 4.4, studs = true, gem = true }, desc = "Cut from a pillar at the bottom of an S-rank cavern. It still thinks it's holding up a ceiling." },
	{ id = "phalanx_set", name = "Phalanx Shield & Spear", family = "shieldspear", grade = 1, element = "none", price = 3, c = { BRONZE, WOOD, IRON, MANA }, p = { len = 5 }, desc = "A round bronze shield and a spear: the oldest wall there is." },
	{ id = "hoplite_set", name = "Hoplite Shield & Spear", family = "shieldspear", grade = 3, element = "earth", c = { BRONZE, LEATHER, GOLD, EARTH }, p = { len = 5.4 }, desc = "Hold the line, and the line holds." },
	{ id = "tidewall_set", name = "Tidewall Shield & Spear", family = "shieldspear", grade = 5, element = "frost", c = { rgb(160, 200, 220), NAVY, SILVER, FROST }, p = { len = 5.8, gem = true }, desc = "It crossed a flooded A-rank Gate chest-deep and kept the whole party behind it." },
	{ id = "sunwall_set", name = "Sunwall Shield & Spear", family = "shieldspear", grade = 6, element = "holy", c = { rgb(250, 236, 200), rgb(70, 50, 40), GOLD, HOLY }, p = { len = 6.2, gem = true }, desc = "Light pours off the shield's face. Monsters look away, and that's enough." },
	-- assassin: tanto, karambits, hook swords, sickles, shuriken, tonfas
	{ id = "alley_tanto", name = "Alley Tanto", family = "tanto", grade = 1, element = "none", price = 2, c = { STEEL, DARK, BRASS, MANA }, p = { len = 1.1 }, desc = "Short, straight, and quiet about it." },
	{ id = "inkblade_tanto", name = "Inkblade Tanto", family = "tanto", grade = 3, element = "void", c = { rgb(40, 40, 54), DARK, SILVER, VOID }, p = { len = 1.2 }, desc = "Black lacquer and black steel. It doesn't catch the light." },
	{ id = "wasp_sting_tanto", name = "Wasp-Sting Tanto", family = "tanto", grade = 5, element = "venom", c = { rgb(220, 200, 80), DARK, JADE, VENOM }, p = { len = 1.4, gem = true }, desc = "Yellow-banded steel. Whatever it nicks moves slower afterwards." },
	{ id = "flicker_tanto", name = "Flicker Tanto", family = "tanto", grade = 6, element = "lightning", c = { rgb(230, 232, 245), NAVY, GOLD, BOLT }, p = { len = 1.5, gem = true }, desc = "It's in the sheath. Then it isn't. Then it is again." },
	{ id = "hooked_karambits", name = "Hooked Karambits", family = "karambit", grade = 2, element = "none", price = 6, c = { STEEL, DARK, IRON, MANA }, p = {}, desc = "Two curved blades with finger rings. They stay in the hand when everything else goes wrong." },
	{ id = "talon_karambits", name = "Talon Karambits", family = "karambit", grade = 3, element = "wind", c = { rgb(214, 230, 226), SEA, SILVER, WIND }, p = {}, desc = "Shaped from a C-rank harpy's talons. They whistle." },
	{ id = "ember_karambits", name = "Ember Karambits", family = "karambit", grade = 4, element = "fire", c = { rgb(150, 80, 60), DARK, BRASS, EMBER }, p = { gem = true }, desc = "Hot to the touch, and they leave a glowing arc behind every turn." },
	{ id = "nightclaw_karambits", name = "Nightclaw Karambits", family = "karambit", grade = 6, element = "void", c = { OBSIDIAN, DARK, VIOLET, VOID }, p = { gem = true }, desc = "Light bends around the curve of them. Few people see them at all." },
	{ id = "practice_hooks", name = "Practice Hook Swords", family = "hookswords", grade = 1, element = "none", price = 3, c = { IRON, LEATHER, BRASS, MANA }, p = { len = 2.4 }, desc = "Linked at the hooks, they reach twice as far. Mostly they teach patience." },
	{ id = "crane_hooks", name = "Crane Hook Swords", family = "hookswords", grade = 3, element = "none", price = 15, c = { STEEL, DARK, SILVER, MANA }, p = { len = 2.6 }, desc = "Long, light and graceful, like the bird they're named for." },
	{ id = "jade_serpent_hooks", name = "Jade Serpent Hook Swords", family = "hookswords", grade = 5, element = "venom", c = { JADE, DARK, GOLD, VENOM }, p = { len = 2.9, gem = true }, desc = "Green steel that coils like a snake when the pair are hooked together." },
	{ id = "thunderhook_swords", name = "Thunderhook Swords", family = "hookswords", grade = 6, element = "lightning", c = { rgb(226, 230, 244), NAVY, GOLD, BOLT }, p = { len = 3.1, gem = true }, desc = "Hooked together and swung, they draw a ring of lightning." },
	{ id = "farmhand_sickles", name = "Farmhand Sickles", family = "sickles", grade = 2, element = "none", price = 6, c = { STEEL, WOOD, IRON, MANA }, p = {}, desc = "Bought at a hardware store the week after the first Gates opened." },
	{ id = "reedcutter_sickles", name = "Reedcutter Sickles", family = "sickles", grade = 3, element = "wind", c = { rgb(214, 230, 226), rgb(70, 90, 60), SILVER, WIND }, p = {}, desc = "Thin and very sharp. They cut the wind as well as the reeds." },
	{ id = "rimehook_sickles", name = "Rimehook Sickles", family = "sickles", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { gem = true }, desc = "Hoarfrost grows on the hooks while they wait." },
	{ id = "eclipse_sickles", name = "Eclipse Sickles", family = "sickles", grade = 6, element = "void", c = { rgb(80, 66, 120), OBSIDIAN, VIOLET, VOID }, p = { gem = true }, desc = "Two crescents, one dark, one darker." },
	{ id = "steel_shuriken", name = "Steel Shuriken", family = "shuriken", grade = 1, element = "none", price = 2, c = { STEEL, LEATHER, IRON, MANA }, p = {}, desc = "Four points, a pouch of twelve, and a lot of practice on a dartboard." },
	{ id = "windmill_shuriken", name = "Windmill Shuriken", family = "shuriken", grade = 3, element = "wind", c = { rgb(220, 236, 230), SEA, SILVER, WIND }, p = { big = true }, desc = "A folding star as wide as a plate. It comes back if it's thrown right." },
	{ id = "venomstar_shuriken", name = "Venomstar Shuriken", family = "shuriken", grade = 5, element = "venom", c = { rgb(90, 120, 80), DARK, JADE, VENOM }, p = { big = true, gem = true }, desc = "The grooves are filled with something that makes monsters sluggish." },
	{ id = "voidstar_shuriken", name = "Voidstar Shuriken", family = "shuriken", grade = 6, element = "void", c = { OBSIDIAN, DARK, VIOLET, VOID }, p = { big = true, gem = true }, desc = "They vanish when they're thrown and reappear in the target." },
	{ id = "riot_tonfas", name = "Riot Blade Tonfas", family = "tonfa", grade = 2, element = "none", price = 6, c = { rgb(50, 54, 60), DARK, STEEL, MANA }, p = {}, desc = "Police tonfas with a blade along the arm. Block with one, answer with the other." },
	{ id = "ironwood_tonfas", name = "Ironwood Tonfas", family = "tonfa", grade = 3, element = "earth", c = { rgb(110, 80, 56), LEATHER, BRONZE, EARTH }, p = {}, desc = "Wood from a Gate forest, heavier than iron and quieter." },
	{ id = "sparkguard_tonfas", name = "Sparkguard Tonfas", family = "tonfa", grade = 4, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { gem = true }, desc = "Every block throws sparks." },
	{ id = "shadowguard_tonfas", name = "Shadowguard Tonfas", family = "tonfa", grade = 6, element = "void", c = { OBSIDIAN, DARK, VIOLET, VOID }, p = { gem = true }, desc = "The blades are only there in the dark. It is always dark where they're used." },
	-- ranger: recurve and compound bows, paired crossbows, slings, boomerangs, throwing axes, blowguns, bolas
	{ id = "club_recurve", name = "Archery-Club Recurve", family = "recurve", grade = 1, element = "none", price = 3, c = { rgb(60, 60, 70), DARK, STEEL, MANA }, p = { len = 3.6 }, desc = "Borrowed from a university archery club and never returned." },
	{ id = "hornbeam_recurve", name = "Hornbeam Recurve", family = "recurve", grade = 3, element = "none", price = 14, c = { rgb(150, 110, 70), LEATHER, BRASS, MANA }, p = { len = 3.9 }, desc = "The tips curl back like a ram's horns. It shoots harder than it looks." },
	{ id = "emberhorn_recurve", name = "Emberhorn Recurve", family = "recurve", grade = 4, element = "fire", c = { rgb(150, 60, 30), DARK, GOLD, EMBER }, p = { len = 4.1 }, desc = "Its arrows leave a line of glowing ash." },
	{ id = "dawnwing_recurve", name = "Dawnwing Recurve", family = "recurve", grade = 6, element = "holy", c = { rgb(250, 240, 214), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 4.5, gem = true }, desc = "Drawn at sunrise on the Association tower's roof, it can hit the far side of the river." },
	{ id = "range_compound", name = "Range Compound Bow", family = "compound", grade = 2, element = "none", price = 7, c = { rgb(50, 54, 60), DARK, STEEL, MANA }, p = { len = 3.4 }, desc = "Cams, cables, a sight. Modern, efficient, and very hard to argue with." },
	{ id = "carbonweave_compound", name = "Carbonweave Compound Bow", family = "compound", grade = 3, element = "lightning", c = { rgb(40, 44, 52), DARK, SILVER, BOLT }, p = { len = 3.6 }, desc = "Black weave limbs and cables that hum like power lines." },
	{ id = "vipercam_compound", name = "Viper-Cam Compound Bow", family = "compound", grade = 5, element = "venom", c = { rgb(70, 90, 64), DARK, JADE, VENOM }, p = { len = 3.9, gem = true }, desc = "The cams are carved like coiled snakes." },
	{ id = "frostline_compound", name = "Frostline Compound Bow", family = "compound", grade = 6, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 4.2, gem = true }, desc = "Its cables are drawn ice. They never stretch." },
	{ id = "pocket_crossbows", name = "Pocket Crossbow Pair", family = "handbows", grade = 1, element = "none", price = 3, c = { IRON, WOOD, BRASS, MANA }, p = {}, desc = "Two little crossbows, one for each hand. Neither is accurate. Together they are." },
	{ id = "wasp_crossbows", name = "Wasp Crossbow Pair", family = "handbows", grade = 3, element = "venom", c = { rgb(220, 200, 80), DARK, JADE, VENOM }, p = {}, desc = "Yellow-striped, and they buzz when they fire." },
	{ id = "squall_crossbows", name = "Squall Crossbow Pair", family = "handbows", grade = 4, element = "wind", c = { rgb(210, 232, 226), SEA, SILVER, WIND }, p = { gem = true }, desc = "The bolts ride a gust that comes along with them." },
	{ id = "meteor_crossbows", name = "Meteor Crossbow Pair", family = "handbows", grade = 6, element = "fire", c = { rgb(80, 60, 50), OBSIDIAN, GOLD, EMBER }, p = { gem = true }, desc = "Every bolt lands like a falling star." },
	{ id = "leather_sling", name = "Leather Sling", family = "sling", grade = 2, element = "none", price = 6, c = { LEATHER, DARK, BRASS, MANA }, p = {}, desc = "A strap, a pouch and a bag of river stones. Older than any bow." },
	{ id = "slatestone_sling", name = "Slatestone Sling", family = "sling", grade = 3, element = "earth", c = { rgb(120, 90, 60), LEATHER, BRONZE, EARTH }, p = {}, desc = "Its stones are cut from a Gate's floor. They crack walls." },
	{ id = "comet_sling", name = "Comet Sling", family = "sling", grade = 5, element = "fire", c = { rgb(120, 50, 30), DARK, GOLD, EMBER }, p = { gem = true }, desc = "The stones catch fire halfway to the target." },
	{ id = "gravity_sling", name = "Gravity Sling", family = "sling", grade = 6, element = "void", c = { rgb(70, 60, 110), OBSIDIAN, VIOLET, VOID }, p = { gem = true }, desc = "Its stones are small, and they land very, very heavy." },
	{ id = "bentwood_boomerang", name = "Bent-Wood Boomerang", family = "boomerang", grade = 1, element = "none", price = 2, c = { WOOD, LEATHER, BRASS, MANA }, p = {}, desc = "It comes back. Mostly to the thrower's forehead, at first." },
	{ id = "steelwing_boomerang", name = "Steelwing Boomerang", family = "boomerang", grade = 3, element = "wind", c = { STEEL, DARK, SILVER, WIND }, p = {}, desc = "Edged steel. It comes back faster than it went." },
	{ id = "frost_crescent_boomerang", name = "Frost Crescent Boomerang", family = "boomerang", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { gem = true }, desc = "A curve of blue ice that leaves a cold wind behind it." },
	{ id = "solar_arc_boomerang", name = "Solar Arc Boomerang", family = "boomerang", grade = 6, element = "holy", c = { rgb(255, 236, 190), DARK, GOLD, HOLY }, p = { gem = true }, desc = "It throws light as it spins and always finds its way home." },
	{ id = "camp_hatchets", name = "Camp Hatchets", family = "throwingaxes", grade = 2, element = "none", price = 6, c = { STEEL, WOOD, IRON, MANA }, p = {}, desc = "Three balanced hatchets on a belt. They were for firewood, once." },
	{ id = "wolfbit_axes", name = "Wolf-Bit Throwing Axes", family = "throwingaxes", grade = 3, element = "none", price = 14, c = { rgb(150, 150, 156), LEATHER, BONE, MANA }, p = {}, desc = "Each bit is shaped like a wolf's head, and they fly true." },
	{ id = "thunderbit_axes", name = "Thunderbit Throwing Axes", family = "throwingaxes", grade = 5, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { gem = true }, desc = "Thrown into a storm, they bring the lightning back with them." },
	{ id = "magma_hatchets", name = "Magma Throwing Axes", family = "throwingaxes", grade = 6, element = "fire", c = { rgb(70, 50, 44), DARK, GOLD, EMBER }, p = { gem = true }, desc = "They glow orange from the moment they leave the belt." },
	{ id = "reed_blowgun", name = "Reed Blowgun", family = "blowgun", grade = 1, element = "none", price = 2, c = { rgb(150, 140, 90), LEATHER, BRASS, MANA }, p = { len = 3 }, desc = "A long reed and a pouch of darts. Silent, and it reaches surprisingly far." },
	{ id = "lacquer_blowgun", name = "Lacquered Bamboo Blowgun", family = "blowgun", grade = 3, element = "venom", c = { rgb(80, 110, 70), DARK, JADE, VENOM }, p = { len = 3.4 }, desc = "The darts are tipped with a C-rank spider's sleeping venom." },
	{ id = "glacier_blowgun", name = "Glacier Blowgun", family = "blowgun", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 3.6 }, desc = "Its darts are needles of ice that melt without a trace." },
	{ id = "silent_star_blowgun", name = "Silent Star Blowgun", family = "blowgun", grade = 6, element = "holy", c = { rgb(245, 245, 255), rgb(40, 40, 70), GOLD, HOLY }, p = { len = 4, gem = true }, desc = "Its darts are slivers of light. They leave no mark, only a monster that has stopped." },
	{ id = "rope_bolas", name = "Rope Bolas", family = "bolas", grade = 2, element = "none", price = 6, c = { STONE, LEATHER, BRASS, MANA }, p = {}, desc = "Three stones on three cords. It tangles legs better than it hurts them." },
	{ id = "iron_bolas", name = "Iron Bolas", family = "bolas", grade = 3, element = "earth", c = { IRON, LEATHER, BRONZE, EARTH }, p = {}, desc = "Iron weights and braided wire. Big things go down with a big sound." },
	{ id = "chainspark_bolas", name = "Chain-Spark Bolas", family = "bolas", grade = 5, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { gem = true }, desc = "Lightning jumps between the weights as they spin." },
	{ id = "starbind_bolas", name = "Starbind Bolas", family = "bolas", grade = 6, element = "void", c = { rgb(70, 60, 110), OBSIDIAN, VIOLET, VOID }, p = { gem = true }, desc = "Three dark orbs on threads of light. What they wrap stops moving." },
	-- mage: spellblades, twin orbs, prisms, hourglasses, quills, rune gauntlets, runestones
	{ id = "rune_etched_blade", name = "Rune-Etched Shortblade", family = "spellblade", grade = 1, element = "none", price = 3, c = { STEEL, DARK, BRASS, MANA }, p = { len = 2.4 }, desc = "A sword with a spell written down the fuller: a Mage's first argument at close range." },
	{ id = "glyphsteel_spellblade", name = "Glyphsteel Spellblade", family = "spellblade", grade = 3, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { len = 2.8 }, desc = "The glyphs light up one by one as it's drawn." },
	{ id = "emberscript_spellblade", name = "Ember-Script Spellblade", family = "spellblade", grade = 5, element = "fire", c = { rgb(240, 220, 200), CRIMSON, GOLD, EMBER }, p = { len = 3, gem = true }, desc = "Words of fire run along the blade. They're still being written." },
	{ id = "astral_spellblade", name = "Astral Spellblade", family = "spellblade", grade = 6, element = "void", c = { rgb(84, 72, 128), OBSIDIAN, VIOLET, VOID }, p = { len = 3.2, gem = true }, desc = "The blade is a slice of night sky, stars and all." },
	{ id = "glass_twin_orbs", name = "Glass Twin Orbs", family = "twinorbs", grade = 2, element = "none", price = 8, c = { rgb(170, 210, 255), DARK, BRASS, MANA }, p = { size = 0.55 }, desc = "Two crystal spheres that orbit the hands. They clink together when their owner is thinking." },
	{ id = "ember_ash_orbs", name = "Ember and Ash Orbs", family = "twinorbs", grade = 3, element = "fire", c = { rgb(255, 170, 120), DARK, BRASS, FIRE }, p = { size = 0.6 }, desc = "One burns, one smoulders. They take turns." },
	{ id = "tide_orbs", name = "Tide Orbs", family = "twinorbs", grade = 4, element = "frost", c = { rgb(160, 210, 240), NAVY, SILVER, FROST }, p = { size = 0.65 }, desc = "Sea water held in two spheres, rising and falling like the tide." },
	{ id = "binary_star_orbs", name = "Binary Star Orbs", family = "twinorbs", grade = 6, element = "holy", c = { rgb(255, 246, 220), DARK, GOLD, HOLY }, p = { size = 0.75, rings = true }, desc = "Two small suns circling each other, circling the hands that carry them." },
	{ id = "quartz_prism", name = "Quartz Prism", family = "prism", grade = 1, element = "none", price = 3, c = { rgb(220, 230, 245), DARK, BRASS, MANA }, p = { size = 0.7 }, desc = "Mana goes in one side and comes out the other, sharper." },
	{ id = "splitlight_prism", name = "Splitlight Prism", family = "prism", grade = 3, element = "holy", c = { rgb(240, 240, 255), DARK, GOLD, HOLY }, p = { size = 0.8 }, desc = "It splits a spell into seven colors, and all seven hit." },
	{ id = "toxin_glass_prism", name = "Toxin-Glass Prism", family = "prism", grade = 5, element = "venom", c = { rgb(170, 240, 150), DARK, JADE, VENOM }, p = { size = 0.9, rings = true }, desc = "Green glass from an A-rank swamp. The light through it is unwholesome." },
	{ id = "null_prism", name = "Null Prism", family = "prism", grade = 6, element = "void", c = { rgb(90, 60, 140), OBSIDIAN, GOLD, VOID }, p = { size = 1, rings = true }, desc = "Light goes in. Nothing comes out the far side, except the spell." },
	{ id = "brass_hourglass", name = "Brass Hourglass", family = "hourglass", grade = 2, element = "none", price = 8, c = { rgb(230, 220, 180), DARK, BRASS, MANA }, p = { size = 0.8 }, desc = "Glowing sand runs up as well as down. Nobody minds." },
	{ id = "sandstorm_hourglass", name = "Sandstorm Hourglass", family = "hourglass", grade = 3, element = "earth", c = { rgb(230, 200, 150), DARK, BRONZE, EARTH }, p = { size = 0.85 }, desc = "Its sand came out of a desert Gate. It is never quite still." },
	{ id = "frozen_moment_hourglass", name = "Frozen-Moment Hourglass", family = "hourglass", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { size = 0.9, gem = true }, desc = "Turn it, and the room goes cold and very, very slow." },
	{ id = "long_nights_hourglass", name = "Hourglass of Long Nights", family = "hourglass", grade = 6, element = "void", c = { rgb(120, 100, 180), OBSIDIAN, GOLD, VOID }, p = { size = 1.05, gem = true }, desc = "The sand in it has been falling since before the first Gate opened." },
	{ id = "goose_quill", name = "Long Goose Quill", family = "quill", grade = 1, element = "none", price = 3, c = { rgb(240, 236, 226), DARK, BRASS, MANA }, p = { len = 1.8 }, desc = "It writes runes in the air in blue ink that fades in a minute." },
	{ id = "firebird_quill", name = "Firebird Quill", family = "quill", grade = 3, element = "fire", c = { rgb(255, 170, 110), CRIMSON, GOLD, FIRE }, p = { len = 2 }, desc = "A tail feather from a C-rank firebird. Its runes burn." },
	{ id = "stormwriter_quill", name = "Stormwriter Quill", family = "quill", grade = 5, element = "lightning", c = { rgb(230, 232, 245), NAVY, GOLD, BOLT }, p = { len = 2.2, gem = true }, desc = "It writes in lightning, and the lightning listens." },
	{ id = "first_word_quill", name = "Quill of the First Word", family = "quill", grade = 6, element = "holy", c = { rgb(255, 250, 236), rgb(60, 50, 40), GOLD, HOLY }, p = { len = 2.4, gem = true }, desc = "Whatever it writes stays written, in the air, for a while." },
	{ id = "copper_rune_gauntlet", name = "Copper-Rune Gauntlet", family = "runegauntlet", grade = 2, element = "none", price = 7, c = { BRONZE, LEATHER, BRASS, MANA }, p = {}, desc = "Wire runes on a leather glove. It turns a punch into a spell." },
	{ id = "sparkfist_gauntlet", name = "Sparkfist Gauntlet", family = "runegauntlet", grade = 3, element = "lightning", c = { rgb(200, 206, 220), DARK, GOLD, BOLT }, p = {}, desc = "The runes on the knuckles fire when the fist closes." },
	{ id = "glacier_rune_gauntlet", name = "Glacier-Rune Gauntlet", family = "runegauntlet", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { big = true }, desc = "Every rune on it is a different shape of snowflake." },
	{ id = "hundred_rune_gauntlet", name = "Gauntlet of the Hundred Runes", family = "runegauntlet", grade = 6, element = "fire", c = { rgb(70, 50, 44), CRIMSON, GOLD, EMBER }, p = { big = true, gem = true }, desc = "One hundred runes, each a different spell, and the hand that wears it knows them all." },
	{ id = "pebble_runestones", name = "River-Pebble Runestones", family = "runestones", grade = 1, element = "earth", price = 3, c = { rgb(150, 140, 130), DARK, BRONZE, EARTH }, p = {}, desc = "Five pebbles with a rune each, circling the wrist like slow moons." },
	{ id = "obsidian_runestones", name = "Obsidian Runestones", family = "runestones", grade = 3, element = "void", c = { OBSIDIAN, DARK, VIOLET, VOID }, p = {}, desc = "Black glass shards turning around the hand. They hum in a minor key." },
	{ id = "gale_runestones", name = "Gale Runestones", family = "runestones", grade = 5, element = "wind", c = { rgb(214, 232, 226), SEA, SILVER, WIND }, p = { gem = true }, desc = "They orbit so fast they sing." },
	{ id = "dawnfire_runestones", name = "Dawnfire Runestones", family = "runestones", grade = 6, element = "fire", c = { rgb(255, 200, 140), DARK, GOLD, EMBER }, p = { gem = true }, desc = "Seven embers that never go out, circling like a small sky." },
	-- healer: lotus staves, sun discs, beads, vessels, dew wands, harps, feather fans, mirrors, parasols
	{ id = "pond_lotus_staff", name = "Pond Lotus Staff", family = "lotus", grade = 1, element = "holy", price = 3, c = { rgb(110, 140, 90), LEATHER, rgb(240, 180, 200), HOLY }, p = { len = 4.6 }, desc = "A staff topped with a carved lotus. Patients calm down when it opens." },
	{ id = "jade_lotus_staff", name = "Jade Lotus Staff", family = "lotus", grade = 3, element = "earth", c = { JADE, DARK, GOLD, rgb(150, 230, 120) }, p = { len = 5 }, desc = "Green stone petals that open a little wider with every wound closed." },
	{ id = "snow_lotus_staff", name = "Snow Lotus Staff", family = "lotus", grade = 5, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 5.4, gem = true }, desc = "It blooms in the cold, and cold hands warm up near it." },
	{ id = "thousand_petal_staff", name = "Thousand-Petal Lotus Staff", family = "lotus", grade = 6, element = "holy", c = { rgb(255, 230, 240), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 5.8, gem = true }, desc = "Its petals never stop opening, and every one is a little light." },
	{ id = "brass_sun_disc", name = "Brass Sun Disc", family = "sundisc", grade = 2, element = "holy", price = 7, c = { BRASS, LEATHER, GOLD, HOLY }, p = { size = 1.1 }, desc = "A polished disc on a handle. It catches the sun and gives it to the wounded." },
	{ id = "copper_dawn_disc", name = "Copper Dawn Disc", family = "sundisc", grade = 3, element = "fire", c = { BRONZE, DARK, GOLD, EMBER }, p = { size = 1.2 }, desc = "Warm as a hearth stone, and as comforting." },
	{ id = "high_noon_disc", name = "High Noon Disc", family = "sundisc", grade = 4, element = "holy", c = { rgb(255, 236, 180), DARK, GOLD, HOLY }, p = { size = 1.3, rays = true }, desc = "At noon its glow is too bright to look at. Nothing in a Gate likes it." },
	{ id = "zenith_sun_disc", name = "Zenith Sun Disc", family = "sundisc", grade = 6, element = "fire", c = { rgb(255, 246, 220), rgb(70, 50, 40), GOLD, EMBER }, p = { size = 1.45, rays = true, gem = true }, desc = "A sun the size of a dinner plate. Wounds close in its light like flowers at dusk." },
	{ id = "wooden_beads", name = "Wooden Mending Beads", family = "beads", grade = 1, element = "none", price = 2, c = { WOOD, LEATHER, BRASS, rgb(200, 230, 255) }, p = {}, desc = "A loop of worn wooden beads. Counting them steadies the hands, and the mana." },
	{ id = "jade_beads", name = "Jade Mending Beads", family = "beads", grade = 3, element = "earth", c = { JADE, DARK, GOLD, rgb(140, 255, 180) }, p = {}, desc = "Each green bead holds a little warmth for later." },
	{ id = "tide_pearl_beads", name = "Tide-Pearl Beads", family = "beads", grade = 5, element = "frost", c = { rgb(236, 240, 250), NAVY, SILVER, FROST }, p = { gem = true }, desc = "Pearls from a sunken A-rank Gate. Cool and clear, and so is the mind holding them." },
	{ id = "starlight_beads", name = "Starlight Beads", family = "beads", grade = 6, element = "holy", c = { rgb(255, 250, 230), rgb(60, 50, 80), GOLD, HOLY }, p = { gem = true }, desc = "Every bead is a tiny star. They orbit the wrist when nobody is counting." },
	{ id = "clay_vessel", name = "Clay Light Vessel", family = "vessel", grade = 2, element = "holy", price = 6, c = { rgb(190, 130, 90), DARK, BRASS, HOLY }, p = {}, desc = "A lidded clay bowl. When it's opened, light pours out like water." },
	{ id = "silver_vessel", name = "Silver Light Vessel", family = "vessel", grade = 3, element = "holy", price = 14, c = { SILVER, DARK, GOLD, HOLY }, p = { gem = true }, desc = "Engraved with leaves. The light inside it never runs low." },
	{ id = "mist_vessel", name = "Mist Vessel", family = "vessel", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { gem = true }, desc = "Cool mist spills over its lip and settles on fevers." },
	{ id = "deep_spring_vessel", name = "Vessel of the Deep Spring", family = "vessel", grade = 6, element = "earth", c = { rgb(110, 160, 140), rgb(40, 60, 50), GOLD, rgb(150, 255, 200) }, p = { gem = true, big = true }, desc = "It was found at the bottom of an S-rank Gate, still glowing, still full." },
	{ id = "willow_dew_wand", name = "Willow Dew Wand", family = "dewwand", grade = 1, element = "wind", price = 2, c = { rgb(150, 130, 90), LEATHER, SILVER, WIND }, p = { len = 1.6 }, desc = "A switch of willow that scatters drops of light when it's shaken." },
	{ id = "silver_sprinkler_wand", name = "Silver Sprinkler Wand", family = "dewwand", grade = 3, element = "frost", c = { SILVER, NAVY, rgb(200, 230, 255), FROST }, p = { len = 1.8 }, desc = "A hollow silver ball full of holes, on a short rod. The drops it throws close cuts." },
	{ id = "morning_dew_wand", name = "Morning Dew Wand", family = "dewwand", grade = 5, element = "holy", c = { rgb(250, 246, 230), rgb(60, 60, 80), GOLD, HOLY }, p = { len = 2, gem = true }, desc = "It drips light the way grass drips dew at dawn." },
	{ id = "rainmaker_wand", name = "Rainmaker Wand", family = "dewwand", grade = 6, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { len = 2.2, gem = true }, desc = "Wave it over a battlefield and a warm, healing rain begins." },
	{ id = "lap_harp", name = "Lap Harp", family = "harp", grade = 2, element = "none", price = 7, c = { WOOD, DARK, BRASS, rgb(200, 230, 255) }, p = { size = 1 }, desc = "Seven strings. Played slowly, it slows a racing heart." },
	{ id = "silver_string_lyre", name = "Silver-String Lyre", family = "harp", grade = 3, element = "wind", c = { rgb(200, 180, 140), DARK, SILVER, WIND }, p = { size = 1.05 }, desc = "Its notes carry on the wind to wounded Hunters on the far side of a hall." },
	{ id = "aurora_harp", name = "Aurora Harp", family = "harp", grade = 4, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { size = 1.15, gem = true }, desc = "Its strings shine in colors, like a northern sky." },
	{ id = "dawn_chord_harp", name = "Harp of the Dawn Chord", family = "harp", grade = 6, element = "holy", c = { rgb(255, 240, 200), rgb(60, 50, 40), GOLD, HOLY }, p = { size = 1.3, gem = true }, desc = "One chord on it and every Healer in earshot feels rested." },
	{ id = "goose_feather_fan", name = "Goose-Feather Fan", family = "featherfan", grade = 1, element = "wind", price = 2, c = { rgb(240, 236, 226), WOOD, BRASS, WIND }, p = { size = 1.1 }, desc = "A fan of white feathers. Its breeze cools fevers." },
	{ id = "crane_feather_fan", name = "Crane-Feather Fan", family = "featherfan", grade = 3, element = "wind", c = { rgb(240, 240, 245), DARK, CRIMSON, WIND }, p = { size = 1.2 }, desc = "The breeze it makes smells of rain and clean linen." },
	{ id = "sunbird_feather_fan", name = "Sunbird Feather Fan", family = "featherfan", grade = 5, element = "fire", c = { rgb(255, 180, 110), CRIMSON, GOLD, EMBER }, p = { size = 1.35, gem = true }, desc = "A warm wind that gets frozen Hunters back on their feet." },
	{ id = "storm_roc_fan", name = "Storm-Roc Feather Fan", family = "featherfan", grade = 6, element = "lightning", c = { rgb(220, 226, 240), NAVY, GOLD, BOLT }, p = { size = 1.5, gem = true }, desc = "Each feather is as long as an arm. One wave clears a hall of smoke." },
	{ id = "silvered_hand_mirror", name = "Silvered Hand Mirror", family = "mirror", grade = 2, element = "holy", price = 7, c = { SILVER, DARK, BRASS, HOLY }, p = { size = 0.9 }, desc = "It reflects a little more light than it receives." },
	{ id = "crescent_moon_mirror", name = "Crescent Moon Mirror", family = "mirror", grade = 3, element = "frost", c = { rgb(200, 220, 240), NAVY, SILVER, FROST }, p = { size = 1 }, desc = "Moonlight from it is cool and soothing." },
	{ id = "full_moon_mirror", name = "Full Moon Mirror", family = "mirror", grade = 4, element = "holy", c = { rgb(240, 244, 255), rgb(40, 40, 70), GOLD, HOLY }, p = { size = 1.1, gem = true }, desc = "It glows like a full moon even at midday." },
	{ id = "eclipse_mirror", name = "Eclipse Mirror", family = "mirror", grade = 6, element = "void", c = { rgb(80, 66, 120), OBSIDIAN, GOLD, VOID }, p = { size = 1.25, gem = true }, desc = "A dark mirror ringed with light. Whatever wound it shows, the wound forgets." },
	{ id = "oiled_paper_parasol", name = "Oiled-Paper Parasol", family = "parasol", grade = 1, element = "none", price = 3, c = { rgb(230, 200, 170), WOOD, CRIMSON, rgb(200, 230, 255) }, p = {}, desc = "Paper and bamboo with a mana-crystal tip. It keeps off rain, sun and the occasional arrow." },
	{ id = "steel_rib_parasol", name = "Steel-Rib Parasol", family = "parasol", grade = 3, element = "wind", c = { rgb(200, 220, 214), DARK, SILVER, WIND }, p = {}, desc = "Its ribs are spring steel. Open, it's a shield; closed, a staff." },
	{ id = "blossom_parasol", name = "Blossom Parasol", family = "parasol", grade = 5, element = "holy", c = { rgb(255, 220, 230), rgb(60, 50, 80), GOLD, HOLY }, p = { gem = true }, desc = "Petals of light drift from its edge onto the wounded." },
	{ id = "moonshade_parasol", name = "Moonshade Parasol", family = "parasol", grade = 6, element = "frost", c = { rgb(200, 210, 240), NAVY, SILVER, FROST }, p = { gem = true }, desc = "It throws a circle of cool shade that nothing hostile can step into." },
}

-- (the Hunter's Journey) LEGENDARY ARMS: one-of-a-kind weapons, ORIGINAL to this game. Gates and
-- workshops never give them (Weapons.roll skips `unique`); each is the reward of a quest in the
-- Journal (Games/BitLeveling/Journey.luau names which), it goes to the house's heirloom vault
-- when its life ends (Games/BitLeveling/Legacy.luau), and the collection book counts them.
Weapons.UNIQUES = {
	{ id = "jr_licence_blade", name = "License-Day Blade", family = "sword", grade = 2, element = "none", c = { STEEL, NAVY, GOLD, MANA }, p = { len = 3.0, width = 0.32, fuller = true, gem = true }, desc = "The date your license was stamped is etched along the fuller. The instructors make one a year, for the rookie they argued about most." },
	{ id = "jr_tollgate_halberd", name = "Tollgate Halberd", family = "halberd", grade = 3, element = "earth", c = { rgb(180, 170, 150), LEATHER, BRONZE, EARTH }, p = { len = 6.0 }, desc = "It stood across a broken Gate's mouth for a whole night. Nothing got past it, and the dent in the haft says something tried." },
	{ id = "jr_quietstep_tanto", name = "Quietstep Tanto", family = "tanto", grade = 3, element = "wind", c = { rgb(214, 222, 226), OBSIDIAN, SILVER, WIND }, p = { len = 1.3 }, desc = "Wrapped in gray cord that swallows sound. Scouts pass it to the one who came back with the map." },
	{ id = "jr_heronwatch_bow", name = "Heronwatch Recurve", family = "recurve", grade = 3, element = "wind", c = { rgb(226, 230, 236), rgb(50, 70, 90), SILVER, WIND }, p = { len = 4.2 }, desc = "Strung by a river warden who waited three days for one clear shot. It waits as well as you do." },
	{ id = "jr_smallhours_quill", name = "Small-Hours Quill", family = "quill", grade = 3, element = "void", c = { rgb(70, 60, 110), OBSIDIAN, SILVER, VOID }, p = { len = 2.0 }, desc = "Its ink only flows after midnight, when the study hall is empty and the sums finally come out right." },
	{ id = "jr_wardens_lamp", name = "Warden's Lamp", family = "censer", grade = 3, element = "holy", c = { BRASS, DARK, GOLD, HOLY }, p = { big = true }, desc = "The evacuation wardens hang it at the shelter door. Whoever carries it out last gets to keep it." },
	{ id = "jr_redline_gauntlets", name = "Redline Gauntlets", family = "gauntlets", grade = 3, element = "fire", c = { CRIMSON, DARK, GOLD, EMBER }, p = { big = true, studs = true }, desc = "The red line is the edge of a Gate's break zone. These were on the hands that held it." },
	{ id = "jr_houseguard_katana", name = "Houseguard Katana", family = "katana", grade = 4, element = "none", c = { rgb(236, 236, 240), rgb(60, 30, 40), GOLD, MANA }, p = { len = 3.4 }, desc = "A family blade with a fresh guard and an old edge. Every generation that carried it re-wrapped the grip in its own color." },
	{ id = "jr_bannerfall_glaive", name = "Bannerfall Glaive", family = "glaive", grade = 4, element = "fire", c = { rgb(240, 220, 200), CRIMSON, GOLD, FIRE }, p = { len = 6.0, hook = true }, desc = "A guild's banner pole, re-forged with a blade after the day it was the only thing still standing." },
	{ id = "jr_sevenbridge_greatsword", name = "Seven-Bridge Greatsword", family = "greatsword", grade = 5, element = "frost", c = { ICE, NAVY, SILVER, FROST }, p = { len = 4.9, width = 0.66, fuller = true, gem = true }, desc = "Seven bridges froze in one night. This was forged from the ice of the one that didn't fall." },
	{ id = "jr_tidewall_trident", name = "Tidewall Trident", family = "trident", grade = 5, element = "frost", c = { rgb(200, 230, 240), SEA, SILVER, FROST }, p = { len = 6.0, gem = true }, desc = "It held a flood Gate's water back long enough for a harbor town to walk out dry." },
	{ id = "jr_lamplight_vessel", name = "Lamplight Vessel", family = "vessel", grade = 5, element = "holy", c = { rgb(255, 236, 190), rgb(70, 50, 40), GOLD, HOLY }, p = { gem = true, big = true }, desc = "During the Lamplight Siege it was the only light in the city for nine hours. It still remembers how." },
	{ id = "jr_glasswood_longbow", name = "Glasswood Longbow", family = "longbow", grade = 5, element = "earth", c = { rgb(190, 230, 210), rgb(40, 60, 50), JADE, rgb(150, 255, 200) }, p = { len = 5.4, gem = true }, desc = "Cut from a tree in a forest Gate where every leaf was glass. It rings, faintly, when it's drawn." },
	{ id = "jr_irontide_rampart", name = "Iron Tide Rampart", family = "towershield", grade = 5, element = "earth", c = { IRON, DARK, BRONZE, EARTH }, p = { big = true, studs = true }, desc = "A wall of a shield, hammered from the armor of a tide of iron beetles that did not reach the city." },
	{ id = "jr_crownless_codex", name = "Crownless Codex", family = "codex", grade = 6, element = "void", c = { rgb(90, 70, 140), OBSIDIAN, GOLD, VOID }, p = { size = 1.2 }, desc = "Its pages were blank until the Hollow Court fell. Now they hold the way it was undone, and turn themselves to the right one." },
	{ id = "jr_eventide_scythe", name = "Eventide Scythe", family = "scythe", grade = 6, element = "void", c = { rgb(200, 190, 230), OBSIDIAN, SILVER, VOID }, p = { len = 5.8 }, desc = "Given to S-rank Hunters who passed their trial at dusk. The blade is darker than the evening it was named for." },
	{ id = "jr_comet_chakrams", name = "Comet-Tail Chakrams", family = "chakram", grade = 6, element = "lightning", c = { rgb(240, 244, 255), NAVY, GOLD, BOLT }, p = { size = 1.3, rays = true }, desc = "Thrown, they leave a tail of light across a hall. They come back the way a promise does." },
	{ id = "jr_daybreak_scepter", name = "Daybreak Scepter", family = "scepter", grade = 6, element = "holy", c = { rgb(255, 248, 230), rgb(60, 50, 80), GOLD, HOLY }, p = { len = 2.3, wings = true, gem = true }, desc = "Presented by the nation to a Hunter the whole country knows by name. It glows at dawn on its own." },
	{ id = "jr_second_dawn_odachi", name = "Second-Dawn Odachi", family = "odachi", grade = 5, element = "holy", c = { rgb(250, 246, 236), rgb(70, 60, 90), GOLD, HOLY }, p = { len = 5.3, gem = true }, desc = "For the very few measured twice. The blade is plain on one side and bright on the other." },
	{ id = "jr_vicemaster_warfan", name = "Vice Master's War Fan", family = "warfan", grade = 5, element = "wind", c = { rgb(230, 236, 240), NAVY, GOLD, WIND }, p = { size = 1.4, gem = true }, desc = "Opened, it shows the guild's crest. Closed, it has ended more arguments in the boardroom than in any Gate." },
}
for _, w in Weapons.UNIQUES do
	w.unique = true
	table.insert(Weapons.list, w)
end
-- (more items) twelve more named weapons, two a class, in families each class already holds
-- (Hunter/WeaponsMore: data only). Not one-of-a-kind: Gates, the shelf and the CRAFT tab give them.
local MoreWeapons = require(script.Parent:WaitForChild("WeaponsMore")) :: any
Weapons.MORE = {}
for _, w in MoreWeapons.LIST do
	w.named = true
	table.insert(Weapons.list, w)
	table.insert(Weapons.MORE, w.id)
end
-- the Gate arms (Hunter/WeaponsGate: data only), many of them kept by one kind of place (`place`)
local GateWeapons = require(script.Parent:WaitForChild("WeaponsGate")) :: any
Weapons.PLACE = {} -- [theme] = { the weapons only that kind of place has }
for _, w in GateWeapons.LIST do
	table.insert(Weapons.list, w)
	if GateWeapons.BUFFS[w.id] then
		w.named = true
		table.insert(Weapons.MORE, w.id)
	end
	-- (foe: a creature there carries it, Hunter/CarnivalItems; it never lies in a hoard)
	for _, theme in if w.foe then {} else w.place or {} do
		Weapons.PLACE[theme] = Weapons.PLACE[theme] or {}
		table.insert(Weapons.PLACE[theme], w)
	end
end

Weapons.byId = {}
for _, w in Weapons.list do
	local fam = Weapons.FAMILIES[w.family]
	w.class = w.class or (fam and fam.class) or "fighter"
	w.element = w.element or "none"
	Weapons.byId[w.id] = w
end

-- ── (buffs) A WEAPON'S OWN BUFF (Hunter/WeaponBuffs: the kinds, their numbers, the fight) ──
-- A NAMED weapon carries its own at every star (the top weapons of each family, and all
-- twenty legendary arms); any other weapon at ★★★, or Shiny, carries its family's MASTERWORK
-- buff. A buff comes from the base, the stars and the shine, which are all in the gear id, so
-- it rides along wherever the id goes (the Forge, a trade, the Auction House, an heir).
local WeaponBuffs = require(script.Parent:WaitForChild("WeaponBuffs"))
Weapons.WeaponBuffs = WeaponBuffs
-- each family's masterwork kind
Weapons.MASTERWORK = {
	sword = "finisher", katana = "echo", odachi = "finisher", twinswords = "haste", greatsword = "nova", cleaver = "execute",
	scythe = "lifesteal", spear = "precision", trident = "chain", axe = "fury", axes = "echo", greataxe = "execute",
	warhammer = "nova", gauntlets = "haste", falchion = "crit",
	shield = "ward", buckler = "ward", towershield = "ward", mace = "nova", hammer = "finisher", flail = "echo",
	halberd = "finisher", glaive = "mark", lance = "precision", warpick = "execute", bardiche = "lifesteal",
	spikeshield = "fury", roundshield = "lifesteal", warclub = "nova", shieldspear = "precision",
	dagger = "crit", daggers = "echo", rapier = "precision", sai = "mark", katar = "execute", claws = "lifesteal",
	whip = "chain", chainblade = "chain", kusarigama = "mark", tanto = "execute", karambit = "crit", hookswords = "echo",
	sickles = "mark", shuriken = "chain", tonfa = "ward",
	bow = "precision", longbow = "mark", crossbow = "haste", arbalest = "execute", javelin = "nova", kunai = "echo",
	chakram = "chain", recurve = "crit", compound = "mark", handbows = "haste", sling = "nova", boomerang = "echo",
	throwingaxes = "fury", blowgun = "crit", bolas = "chain",
	staff = "mana", wand = "chain", orb = "nova", crystal = "mana", tome = "mark", codex = "echo", tablet = "nova",
	warfan = "chain", spellblade = "finisher", twinorbs = "echo", prism = "chain", hourglass = "haste", quill = "mark",
	runegauntlet = "fury", runestones = "nova",
	censer = "lifesteal", thurible = "mana", bell = "nova", rod = "mana", scepter = "precision", crescent = "lifesteal",
	lotus = "mana", sundisc = "nova", beads = "lifesteal", vessel = "ward", dewwand = "chain", harp = "echo",
	featherfan = "haste", mirror = "ward", parasol = "ward",
}
local MASTER_TITLE = {
	nova = "Burst", chain = "Arc", mark = "Mark", lifesteal = "Mending", echo = "Echo", execute = "Finish", finisher = "Wave",
	ward = "Ward", haste = "Pace", crit = "Edge", mana = "Flow", fury = "Fury", precision = "Focus",
}
for f, kind in Weapons.MASTERWORK do
	local fam = Weapons.FAMILIES[f]
	if fam then
		fam.buff = WeaponBuffs.make("mw_" .. f, "Masterwork " .. MASTER_TITLE[kind], kind)
	end
end
-- the named weapons' own: [weapon id] = { name, kind, its own numbers? }
Weapons.NAMED_BUFFS = {
	-- fighter
	starfall_edge = { "Falling Star", "nova", { every = 3 } },
	golem_heart_blade = { "Slow Heartbeat", "lifesteal" },
	thousand_cut = { "The Same Cut", "echo", { chance = 0.3 } },
	moonlit_katana = { "Moonlit Edge", "precision" },
	heavenrend = { "One Swing", "execute", { below = 0.2 } },
	stormcutter = { "Thunder Follows", "chain", { arcs = 3 } },
	twin_comets = { "Twin Burn", "nova" },
	sun_moon_blades = { "Harmony", "echo" },
	dragonkin_fang = { "Fang's Heat", "fury", { dmg = 0.3 } },
	ogre_greatsword = { "Ogre's Weight", "finisher" },
	titan_cleaver = { "Titan's Rhythm", "nova", { every = 5, share = 0.8 } },
	wraith_harvester = { "Harvest Moon", "mark" },
	reaper_crescent = { "Crescent Sweep", "finisher" },
	wyvern_lance = { "Wyvern Sting", "mark" },
	lightning_pike = { "Crackling Tip", "chain" },
	abyssal_trident = { "Undertow", "nova" },
	stormfork = { "Lightning Rod", "chain", { chance = 0.3 } },
	world_splitter = { "Faultline", "finisher", { share = 1.0 } },
	ironbark_axe = { "Ironbark", "lifesteal" },
	eclipse_twin_axes = { "Eclipse Fury", "fury" },
	berserker_axes = { "No Plan", "haste", { haste = 0.15 } },
	ruinmaker = { "Siege Breaker", "execute" },
	thunderhead = { "Rolling Thunder", "echo" },
	sealbreaker_maul = { "Ringing Blow", "nova", { every = 3 } },
	stormanvil = { "Anvil Storm", "chain" },
	titan_fists = { "Wall Breaker", "finisher" },
	tempest_falchion = { "Tempest Edge", "chain", { arcs = 3 } },
	cinderfang_falchion = { "Cinder Bite", "crit" },
	-- tanker
	bulwark = { "Bulwark Light", "ward", { guard = 0.7 } },
	bearhide_round = { "Bear's Hide", "lifesteal" },
	gale_buckler = { "Gale Turn", "ward", { dur = 4 } },
	mirror_buckler = { "Mirror Shine", "echo" },
	last_line_aegis = { "Last Line", "ward", { guard = 0.75, dur = 4 } },
	obsidian_rampart = { "Black Glass Wall", "nova" },
	warden_mace = { "Warden's Peal", "nova" },
	spiked_morningstar = { "Morning Spikes", "mark" },
	earthshaker = { "Aftershock", "nova", { every = 3 } },
	golem_maul = { "Golem Pulse", "finisher" },
	meteor_flail = { "Meteor Swing", "finisher" },
	thornstar = { "Thorn Rain", "mark" },
	glacier_halberd = { "Glacier Reach", "finisher" },
	voidmoon_glaive = { "Void Moon", "mark" },
	solar_glaive = { "Sunwheel", "nova" },
	dawnbreaker = { "Dawn Charge", "execute" },
	thunder_lance = { "Charged Point", "chain" },
	skyfallen_pick = { "Sky Splinter", "execute" },
	rimespike_pick = { "Rime Spike", "mark" },
	titanmoon_bardiche = { "Titan Moon", "lifesteal" },
	galewall_bardiche = { "Gale Wall", "ward" },
	sunspike_armshield = { "Sunspike", "ward" },
	bastion_armshield = { "Bastion Pulse", "nova" },
	stormwall_round = { "Storm Wall", "chain" },
	frostfjord_round = { "Fjord Ice", "ward" },
	mountain_root_club = { "Mountain Root", "lifesteal", { heal = 0.05 } },
	magma_war_club = { "Magma Core", "nova" },
	sunwall_set = { "Sun Wall", "ward" },
	tidewall_set = { "Tide Wall", "lifesteal" },
	-- assassin
	fang_of_the_deep = { "Deep Fang", "execute", { below = 0.2 } },
	shadowglass = { "Shadow Glass", "echo" },
	starneedle = { "Star Needle", "precision", { crit = 0.18 } },
	whisperwind_rapier = { "Whisper", "crit" },
	stormprong_sai = { "Storm Prongs", "chain" },
	moonless_sai = { "Moonless", "mark" },
	thunderclaw = { "Thunder Rake", "echo" },
	silent_moon_katars = { "Silent Moon", "execute" },
	wyrmclaw = { "Wyrm Rake", "fury" },
	bear_claws = { "Bear Swipe", "lifesteal" },
	voidcoil = { "Void Coil", "chain" },
	emberlash = { "Ember Lash", "mark" },
	starchain_blade = { "Star Chain", "chain", { arcs = 3 } },
	chain_blade = { "Rattling Chain", "echo" },
	thunderchain_kusarigama = { "Thunder Links", "chain" },
	kusarigama = { "Shadow Links", "mark" },
	flicker_tanto = { "Flicker", "echo", { chance = 0.3 } },
	wasp_sting_tanto = { "Wasp Sting", "mark", { stacks = 2 } },
	nightclaw_karambits = { "Night Claw", "execute" },
	ember_karambits = { "Ember Hook", "crit" },
	thunderhook_swords = { "Thunder Hooks", "chain" },
	jade_serpent_hooks = { "Jade Serpent", "mark" },
	eclipse_sickles = { "Eclipse Crescent", "execute" },
	rimehook_sickles = { "Rime Hook", "echo" },
	voidstar_shuriken = { "Null Star", "mark" },
	venomstar_shuriken = { "Venom Star", "chain" },
	shadowguard_tonfas = { "Shadow Guard", "ward" },
	sparkguard_tonfas = { "Spark Guard", "chain" },
	-- ranger
	skypiercer = { "Clear Sky", "precision" },
	wyvern_longbow = { "Wyvern Sinew", "mark" },
	aurora_longbow = { "Aurora Draw", "chain" },
	sunfire_longbow = { "Sunfire", "nova" },
	starbolt_crossbow = { "Star Bolt", "echo" },
	venom_repeater = { "Venom Repeat", "haste" },
	eclipse_arbalest = { "Eclipse Bolt", "execute" },
	thunder_arbalest = { "Thunder Quarrel", "chain" },
	windrunner_javelins = { "Windrunner", "haste" },
	thunderbolt_javelins = { "Bolt Throw", "chain" },
	galeforce_kunai = { "Galeforce", "echo" },
	shade_kunai = { "Shade Mark", "mark" },
	sunwheel_chakrams = { "Sun Wheel", "chain", { arcs = 3 } },
	chakrams = { "Moon Ring", "echo" },
	dawnwing_recurve = { "Dawn Wing", "precision" },
	emberhorn_recurve = { "Ember Horn", "nova" },
	frostline_compound = { "Frost Line", "mark" },
	vipercam_compound = { "Viper Cam", "crit" },
	meteor_crossbows = { "Meteor Pair", "nova" },
	squall_crossbows = { "Squall", "haste" },
	gravity_sling = { "Gravity Stone", "nova" },
	comet_sling = { "Comet Shot", "mark" },
	solar_arc_boomerang = { "Solar Arc", "echo" },
	frost_crescent_boomerang = { "Frost Return", "chain" },
	magma_hatchets = { "Magma Hatchet", "fury" },
	thunderbit_axes = { "Thunder Bite", "chain" },
	silent_star_blowgun = { "Silent Star", "precision" },
	glacier_blowgun = { "Glacier Dart", "mark" },
	starbind_bolas = { "Star Bind", "mark" },
	chainspark_bolas = { "Chain Spark", "chain" },
	-- mage
	deep_gate_staff = { "Deep Gate", "mana", { manaRegen = 0.4 } },
	sage_staff = { "Sage's Calm", "mana" },
	starlight_wand = { "Starlight", "chain" },
	thunderwood_wand = { "Thunderwood", "chain", { chance = 0.2 } },
	quiet_sun_orb = { "Quiet Sun", "nova", { every = 3 } },
	moonglass_orb = { "Moonglass", "mana" },
	abyss_lens = { "Abyss Lens", "mark" },
	rimeheart = { "Rime Heart", "nova" },
	void_codex = { "Void Pages", "echo" },
	ember_grimoire = { "Ember Pages", "nova" },
	last_page = { "Last Page", "execute" },
	codex_of_thunders = { "Thunder Script", "chain" },
	deep_rune_tablet = { "Deep Runes", "mark" },
	furnace_tablet = { "Furnace Rune", "nova" },
	ninth_wind_fan = { "Ninth Wind", "haste", { haste = 0.15 } },
	frost_lotus_fan = { "Frost Lotus", "chain" },
	astral_spellblade = { "Astral Edge", "finisher" },
	emberscript_spellblade = { "Ember Script", "echo" },
	binary_star_orbs = { "Binary Star", "echo" },
	tide_orbs = { "Tide Pull", "nova" },
	null_prism = { "Null Light", "chain" },
	toxin_glass_prism = { "Toxin Glass", "mark" },
	long_nights_hourglass = { "Long Night", "mana" },
	frozen_moment_hourglass = { "Frozen Moment", "haste" },
	first_word_quill = { "First Word", "mark" },
	stormwriter_quill = { "Storm Writer", "chain" },
	hundred_rune_gauntlet = { "Hundred Runes", "fury" },
	glacier_rune_gauntlet = { "Glacier Rune", "finisher" },
	dawnfire_runestones = { "Dawnfire", "nova" },
	gale_runestones = { "Gale Stones", "chain" },
	-- healer
	long_night_lantern = { "Night Vigil", "lifesteal" },
	stormlight_lantern = { "Stormlight", "chain" },
	thousand_mornings = { "Thousand Mornings", "lifesteal", { heal = 0.05 } },
	mistveil_thurible = { "Mist Veil", "ward" },
	dawnsong_bell = { "Dawnsong", "nova" },
	clear_morning_bell = { "Clear Morning", "mana" },
	sanctum_rod = { "Sanctum", "ward" },
	dawn_scepter = { "Daystar", "precision" },
	stillwater_scepter = { "Still Water", "mana" },
	last_light = { "Last Light", "lifesteal" },
	halo_crescent = { "Halo", "ward" },
	thousand_petal_staff = { "Thousand Petals", "nova" },
	snow_lotus_staff = { "Snow Lotus", "mana" },
	zenith_sun_disc = { "Zenith", "nova" },
	high_noon_disc = { "Noon Glare", "precision" },
	starlight_beads = { "Star Beads", "lifesteal" },
	tide_pearl_beads = { "Tide Pearls", "mana" },
	deep_spring_vessel = { "Deep Spring", "lifesteal", { heal = 0.05 } },
	mist_vessel = { "Mist Pour", "ward" },
	rainmaker_wand = { "Rainmaker", "chain" },
	morning_dew_wand = { "Morning Dew", "lifesteal" },
	dawn_chord_harp = { "Dawn Chord", "echo" },
	aurora_harp = { "Aurora Song", "mana" },
	storm_roc_fan = { "Storm Roc", "chain" },
	sunbird_feather_fan = { "Sunbird", "haste" },
	eclipse_mirror = { "Eclipse Glass", "mark" },
	full_moon_mirror = { "Full Moon", "ward" },
	moonshade_parasol = { "Moonshade", "ward" },
	blossom_parasol = { "Petal Drift", "lifesteal" },
	-- the Journal's legendary arms
	jr_licence_blade = { "License Day", "precision" },
	jr_tollgate_halberd = { "Nothing Passes", "ward" },
	jr_quietstep_tanto = { "Quiet Step", "crit" },
	jr_heronwatch_bow = { "Patient Aim", "precision", { crit = 0.2 } },
	jr_smallhours_quill = { "Small Hours", "mana" },
	jr_wardens_lamp = { "Shelter Light", "lifesteal" },
	jr_redline_gauntlets = { "Red Line", "fury" },
	jr_houseguard_katana = { "House Guard", "ward" },
	jr_bannerfall_glaive = { "Banner Stands", "finisher" },
	jr_sevenbridge_greatsword = { "Seventh Bridge", "nova" },
	jr_tidewall_trident = { "Held Tide", "lifesteal" },
	jr_lamplight_vessel = { "Nine-Hour Glow", "lifesteal" },
	jr_glasswood_longbow = { "Glass Leaf", "echo" },
	jr_irontide_rampart = { "Iron Tide", "ward" },
	jr_crownless_codex = { "Turning Pages", "mark" },
	jr_eventide_scythe = { "Eventide", "execute" },
	jr_comet_chakrams = { "Comet Tail", "chain", { arcs = 3 } },
	jr_daybreak_scepter = { "Daybreak", "nova" },
	jr_second_dawn_odachi = { "Second Dawn", "finisher" },
	jr_vicemaster_warfan = { "Closing Argument", "crit" },
}
for id, nb in MoreWeapons.BUFFS do
	Weapons.NAMED_BUFFS[id] = nb
end
for id, nb in GateWeapons.BUFFS do
	Weapons.NAMED_BUFFS[id] = nb
end
for id, nb in Weapons.NAMED_BUFFS do
	local w = Weapons.byId[id]
	if w then
		w.buff = WeaponBuffs.make("nb_" .. id, nb[1], nb[2], nb[3], w.element)
	end
end
-- the buff a weapon at a rarity carries: its own, or (at ★★★ or Shiny) its family's; or nil
function Weapons.buffOf(base: string?, stars: number?, shiny: boolean?): any?
	local w = base and Weapons.byId[base]
	if not w then
		return nil
	end
	if w.buff then
		return w.buff
	end
	if (stars or 1) >= 3 or shiny then
		local fam = Weapons.FAMILIES[w.family]
		return fam and fam.buff
	end
	return nil
end
-- the buff of whatever a gear id is (nil for none, or for something that isn't a weapon)
function Weapons.buffFor(gearId: string?): any?
	local base, stars, shiny = Weapons.parse(gearId)
	return if base then Weapons.buffOf(base, stars, shiny) else nil
end

-- a weapon's element and class (nil-safe: "none" / nil for something that isn't a weapon)
function Weapons.elementOf(base: string?): string
	local w = base and Weapons.byId[base]
	return if w then w.element else "none"
end
function Weapons.classOf(base: string?): string?
	local w = base and Weapons.byId[base]
	return if w then w.class else nil
end
-- the kind of place that keeps a weapon to itself, in words ("a giant's house"), or nil
function Weapons.keptBy(id: string?): string?
	local base = id and Weapons.parse(id)
	local w = base and Weapons.byId[base]
	return if w and w.place then w.where else nil
end
-- (nobody in the city has one to sell: one of a kind, or kept by one kind of place)
function Weapons.sold(w: any): boolean
	return not w.unique and not w.place
end
-- an element's colour (Color3), or its deep/light shade
function Weapons.elementColor(element: string?, shade: string?): Color3
	local e = Weapons.ELEMENTS[element or "none"] or Weapons.ELEMENTS.none
	local t = (e :: any)[shade or "color"] or e.color
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- the gear id of a weapon at a rarity, with its enchants (Hunter/Enchants: "+keen3+swift1")
function Weapons.gearId(base: string, stars: number, shiny: boolean?, enchants: { any }?): string
	return "w_" .. base .. "_" .. tostring(stars) .. (if shiny then "_s" else "") .. Enchants.format(enchants)
end

-- a gear id split at its enchants: the plain weapon's id, and the enchants' tail ("" for none)
function Weapons.split(gearId: string): (string, string)
	local at = string.find(gearId, "+", 1, true)
	if not at then
		return gearId, ""
	end
	return string.sub(gearId, 1, at - 1), string.sub(gearId, at)
end

-- read a gear id back: base, stars, shiny, enchants (a list, sorted; nil if it isn't a weapon,
-- or its enchants aren't real ones, or it has more of them than its stars give slots for)
function Weapons.parse(gearId: string?): (string?, number?, boolean?, { any }?)
	if type(gearId) ~= "string" then
		return nil
	end
	local plain, tail = Weapons.split(gearId)
	local base, stars, shiny = string.match(plain, "^w_(.-)_(%d)(_?s?)$")
	if not base or not Weapons.byId[base] then
		return nil
	end
	local n = tonumber(stars) :: number
	if n < 1 or n > #Weapons.STARS then
		return nil
	end
	local isShiny = shiny == "_s"
	local list = Enchants.parse(tail)
	if not list or #list > Enchants.slots(n, isShiny) then
		return nil
	end
	return base, n, isShiny, list
end
-- (buffs) the gear id IS a weapon's encoding: base, stars, shine and enchants go in, and the
-- buff comes back out of them (so a trade, an auction code "w:<id>" or a save carries it too)
function Weapons.encode(base: string, stars: number, shiny: boolean?, enchants: { any }?): string
	return Weapons.gearId(base, stars, shiny, enchants)
end
function Weapons.decode(gearId: string?): (string?, number?, boolean?, { any }?, any?)
	local base, stars, shiny, list = Weapons.parse(gearId)
	if not base then
		return nil
	end
	return base, stars, shiny, list, Weapons.buffOf(base, stars, shiny)
end

-- how strong a weapon is, as one number (the market and the auto-equip compare these)
function Weapons.power(base: string, stars: number, shiny: boolean?): number
	local w = Weapons.byId[base]
	if not w then
		return 0
	end
	local p = (w.over or Weapons.POWER[w.grade]) * Weapons.STARS[stars].mult
	if shiny then
		p *= Weapons.SHINY.mult
	end
	return math.floor(p * 10 + 0.5) / 10
end

-- what it scales on and what it asks, for a weapon at a rarity: letters { strength = "A" }, needs
-- { strength = 55 }, and both in words ("STR A · AGI C. Needs Strength 55, Agility 20.")
function Weapons.scaling(base: string, stars: number?): (any, any, string)
	local w = Weapons.byId[base]
	local letters = Attributes.letters(w and w.family, w and Weapons.FAMILIES[w.family])
	local needs = if w then Attributes.weaponNeeds(letters, w.grade, stars) else {}
	local bits = {}
	for _, k in Attributes.STATS do
		if needs[k] then
			table.insert(bits, Attributes.NAMES[k] .. " " .. needs[k])
		end
	end
	return letters, needs, "Scales on " .. Attributes.lettersText(letters) .. "." .. (if #bits > 0 then " Needs " .. table.concat(bits, ", ") .. "." else "")
end

-- the number a weapon shows wherever it is listed (Hunter/Scaling.rating; the Forge, for a weapon you
-- hold, adds what its level is worth)
function Weapons.shown(base: string, stars: number, shiny: boolean?, list: { any }?): number
	return Scaling.rating(Weapons.power(base, stars, shiny), 0, Enchants.live(list).dmg - 1)
end

function Weapons.label(base: string, stars: number, shiny: boolean?, enchants: { any }?): string
	local w = Weapons.byId[base]
	local out = (if shiny then "Shiny " else "") .. Weapons.STARS[stars].label .. " " .. (if w then w.name else base)
	if enchants and #enchants > 0 then
		local names = {}
		for _, e in Enchants.sorted(enchants) do
			table.insert(names, Enchants.name(e))
		end
		out ..= " (" .. table.concat(names, ", ") .. ")"
	end
	return out
end

-- the element a weapon throws off: its own, or the one an Infusion gave it
function Weapons.elementFor(base: string?, enchants: { any }?): string
	return Enchants.element(enchants) or Weapons.elementOf(base)
end

-- every weapon at every rarity, as gear items for the life sim
function Weapons.gearList(): { any }
	local out = {}
	for _, w in Weapons.list do
		local fam = Weapons.FAMILIES[w.family]
		for _, st in Weapons.STARS do
			for _, shiny in { false, true } do
				local power = Weapons.power(w.id, st.stars, shiny)
				local stat = fam.stat
				local clash: any = {}
				local fight: any = {}
				local extra = {}
				local base = math.floor(power + 0.5)
				-- the family shapes the power: quick weapons trade base for coins, heavy ones
				-- for power per heads, guard weapons for toughness
				if fam.shape == "quick" then
					clash[stat] = { base = math.max(1, math.floor(base * 0.7)) }
					if st.stars >= 2 or w.grade >= 4 then
						fight.coins = 1
					end
				elseif fam.shape == "heavy" then
					clash[stat] = { base = math.max(1, math.floor(base * 0.8)), coinPower = 1 + math.floor(w.grade / 3) + (if st.stars >= 3 then 1 else 0) }
				elseif fam.shape == "sharp" then
					clash[stat] = { base = base, coinPower = if st.stars >= 2 then 1 else 0 }
				elseif fam.shape == "guard" then
					clash[stat] = { base = base }
				else
					clash[stat] = { base = base, coinPower = if st.stars >= 3 then 1 else 0 }
				end
				-- a weapon also helps the fight stat a little if it isn't the fight stat
				if stat ~= "strength" and stat ~= "vitality" then
					clash.strength = { base = math.max(1, math.floor(base * 0.4)) }
				end
				local item: any = {
					id = Weapons.gearId(w.id, st.stars, shiny),
					name = Weapons.label(w.id, st.stars, shiny),
					slot = "weapon",
					price = if w.price and st.stars == 1 and not shiny then w.price else 0,
					unique = not (w.price and st.stars == 1 and not shiny),
					minAge = 12, -- (a licence at twelve: what a Hunter wins or buys, a Hunter can hold)
					rarity = if shiny then (if st.stars >= 3 then "unreal" else "legendary") else st.rarity,
					desc = w.desc .. (if w.where then " It only turns up in " .. w.where .. "." else "") .. " (" .. Weapons.gradeWord(w) .. "-grade " .. (if w.element ~= "none" then string.lower(Weapons.ELEMENTS[w.element].name) .. " " else "") .. string.lower(fam.name) .. ")",
					clash = clash,
					fight = if next(fight) then fight else nil,
					look = { kind = fam.kind, color = w.c[1] },
					keep = w.keep, -- (nobody would buy it, and nobody gives it away: Engine/Sim, AuctionHouse/Items)
					weapon = { base = w.id, stars = st.stars, shiny = shiny, power = power, grade = w.grade, word = if w.over then Weapons.OVER.word else nil, family = w.family, element = w.element, class = w.class },
				}
				if fam.shape == "guard" then
					item.toughness = 1 - math.min(0.4, 0.06 * w.grade * st.mult)
					table.insert(extra, string.format("%d%% less damage", math.floor((1 - item.toughness) * 100 + 0.5)))
				end
				if shiny then
					item.heads = Weapons.SHINY.heads
					table.insert(extra, "+" .. Weapons.SHINY.heads .. "% hit chance")
					if fam.perk == "coins" then
						item.fight = item.fight or {}
						item.fight.coins = (item.fight.coins or 0) + 1
						table.insert(extra, "+1 strike in every exchange")
					elseif fam.perk == "power" then
						item.fight = item.fight or {}
						item.fight.coinPower = (item.fight.coinPower or 0) + 2
						table.insert(extra, "+2 power per strike")
					elseif fam.perk == "guard" then
						item.toughness = (item.toughness or 1) * 0.85
						table.insert(extra, "15% less damage")
					elseif fam.perk == "mind" then
						item.yearly = { intelligence = 1 }
						item.manaRegen = 0.18
						table.insert(extra, "+1 Intelligence a year, MP comes back 18% faster")
					elseif fam.perk == "life" then
						item.yearly = { vitality = 6 }
						item.manaRegen = 0.12
						table.insert(extra, "+6 Vitality a year, MP comes back 12% faster")
					else
						item.heads += 4
						extra[#extra] = "+" .. (Weapons.SHINY.heads + 4) .. "% hit chance"
					end
				end
				local parts = {}
				for s, v in clash do
					local bits = {}
					if (v.base or 0) > 0 then
						table.insert(bits, "+" .. v.base .. " Attack")
					end
					if (v.coinPower or 0) > 0 then
						table.insert(bits, "+" .. v.coinPower .. " power per strike")
					end
					if #bits > 0 then
						table.insert(parts, table.concat(bits, ", ") .. " with " .. (Weapons.STAT_NAMES[s] or s))
					end
				end
				if item.fight and item.fight.coins and not shiny then
					table.insert(parts, "+1 strike in every exchange")
				end
				for _, e in extra do
					table.insert(parts, e)
				end
				table.sort(parts)
				item.effect = table.concat(parts, "; ") .. "."
				-- (in Gates: what it scales on, what it asks)
				local letters, needs, words = Weapons.scaling(w.id, st.stars)
				item.weapon.letters, item.weapon.needs = Attributes.lettersText(letters), needs
				item.effect ..= " " .. words
				-- (buffs) its own buff, named, in a line of its own
				local buff = Weapons.buffOf(w.id, st.stars, shiny)
				if buff then
					item.buff = { id = buff.id, name = buff.name, text = buff.text, kind = buff.kind }
					item.weapon.buff = item.buff
					item.effect ..= " " .. buff.name .. ": " .. buff.text
				end
				item.weapon.shown = Weapons.shown(w.id, st.stars, shiny)
				local passive = WeaponTraits.view(w.id, 1)
				if passive then
					item.weapon.passive = passive
					item.effect ..= " Passive, " .. passive.name .. ": " .. passive.text
				end
				table.insert(out, item)
			end
		end
	end
	return out
end

-- a drop: which weapon (by Gate rank, weighted to grades near it) at what rarity.
-- rng(n) -> 1..n, roll() -> [0, 1). opts: { minStars, shinyBoost, luck, theme }
-- (class: only weapons of that class, and with exact: of the Gate's own rank, for one that was promised.
-- theme: the kind of place it lay in. Where a kind of place has weapons of its own, Weapons.PLACE, it
-- may be one of those; nowhere else has them)
function Weapons.roll(rank: number, rng: (number) -> number, roll: () -> number, opts: any?): (string, number, boolean)
	opts = opts or {}
	local pool, weights = {}, {}
	for _, w in Weapons.list do
		local gap = math.abs(w.grade - rank)
		if gap <= (if opts.exact then 0 else 1) and not w.unique and not w.place and (opts.class == nil or w.class == opts.class) then
			table.insert(pool, w.id)
			table.insert(weights, if gap == 0 then 3 else 1)
		end
	end
	local own = {}
	for _, w in if opts.class then {} else Weapons.PLACE[opts.theme or ""] or {} do
		if math.abs(w.grade - rank) <= 1 then
			table.insert(own, w.id)
		end
	end
	if #own > 0 and roll() < Weapons.ODDS.place then
		pool, weights = own, table.create(#own, 1)
	end
	local total = 0
	for _, wt in weights do
		total += wt
	end
	local r = roll() * total
	local base = pool[#pool]
	for i, wt in weights do
		r -= wt
		if r <= 0 then
			base = pool[i]
			break
		end
	end
	local sw = Weapons.ODDS.stars
	local stotal = sw[1] + sw[2] + sw[3]
    local sr=stotal*(1-(1-roll())^(1+math.clamp(tonumber(opts.luck) or 0,0,100)/100))
	local stars = if sr < sw[1] then 1 elseif sr < sw[1] + sw[2] then 2 else 3
	stars = math.max(stars, opts.minStars or 1)
	local shiny = roll() < Weapons.ODDS.shiny * (opts.shinyBoost or 1)
	local _ = rng
	return base, stars, shiny
end

return Weapons
