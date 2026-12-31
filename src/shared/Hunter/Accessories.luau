--[[
	ACCESSORIES (BitLeveling, ORIGINAL items): rings, amulets, hair jewels, bracers, belts, brooches,
	circlets, mantles, charms, talismans, floating mana crystals, hip quivers, holy symbols...
	Twenty or more for each Hunter class and a general set anyone can wear, in eight slots.

	Each accessory has a CLASS ("any" for the general set), a GRADE E..S, a SLOT (one of eight,
	below), a SPOT on the body (where the R6 rig draws it) and a KIND (how it's drawn). Its power is a point budget set by the grade alone (BUDGET: E 2 .. S 14),
	spent on the things in its `mix`, most on the first:
		power   +1 base in the class's own stat in fights            1 point
		edge    +1 power per heads in the class's stat               3 points
		coins   +1 coin in fights                                     5 points
		heads   +2% heads                                             1 point
		guard   3% less damage taken                                  1 point
		growth  +1 of the class's stat a year                         2 points
		vigor   +2 Vitality a year                                    1 point
		calm    MP comes back 6% faster                               1 point
		ward    bad years 4% less likely                              1 point
		charm   +1 base in Charisma (rallying)                         1 point
	so a higher grade is always worth more, and a class's accessory pays most to that class:
	its bonuses are in the stat the class fights with (Fighter Strength, Mage Intelligence,
	Assassin and Ranger Agility, Tanker Vitality, Healer Mana).

	In the life sim an accessory is a "charm" gear item (Accessories.gearList, merged into the
	game's Gear list): bought with money, higher grades only for higher-ranked Hunters.

		Accessories.list               every accessory
		Accessories.find(id)           one (or nil)
		Accessories.SLOTS              the eight slots: head, face, neck, ears, wrists, hands, waist, back
		Accessories.inSlot(slot)       a slot's, by grade
		Accessories.slot(id)           the slot it's worn in
		Accessories.fit(ids)           what a list can wear together (slots, spots, MAX_WORN)
		Accessories.toggle(ids, id)    on (making room) or off
		Accessories.ofClass(class)     a class's, by grade
		Accessories.points(a)          { kind = units } its budget, spent
		Accessories.score(a)           the points it's worth (= BUDGET[grade])
		Accessories.gearList()         the gear items for the engine
]]

local Accessories = {}

Accessories.GRADES = { "E", "D", "C", "B", "A", "S" }
Accessories.GRADE_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
Accessories.BUDGET = { 2, 3, 5, 7, 10, 14 }
Accessories.PRICE = { 3, 6, 14, 32, 75, 160 }
Accessories.RARITY = { "common", "common", "uncommon", "rare", "epic", "legendary" }
Accessories.COST = { power = 1, edge = 3, coins = 5, heads = 1, guard = 1, growth = 2, vigor = 1, calm = 1, ward = 1, charm = 1 }
Accessories.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer", "any" }
Accessories.CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer", any = "Anyone" }
Accessories.CLASS_STAT = { fighter = "strength", mage = "intelligence", assassin = "agility", tanker = "vitality", ranger = "agility", healer = "willpower" }
Accessories.STAT_NAMES = { strength = "Strength", intelligence = "Intelligence", agility = "Agility", vitality = "Vitality", willpower = "Mana" }
--[[ WHERE IT'S WORN. Eight slots (the creator's shelves, and the slots an item is equipped in):

		head    circlets, diadems, hairpins, laurels, halos
		face    masks, eye masks, visors, goggles, glasses, veils
		neck    pendants, amulets, chains, torcs, lockets, talismans; brooches and badges on the chest
		ears    hair jewels: studs, hoops, drops, cuffs, feathers in the hair at the sides of the head
		        (a pair; the slot keeps its old id "ears": the R6 head has no ears)
		wrists  bracers, vambraces, bracelets, beads, wraps (two: the right wrist, then the left)
		hands   rings (two: the right arm, then the left; worn at the arm's end, R6 has no hands)
		        and gloves (both arms' ends)
		waist   belts and sashes round it; pouches, charms, books, quivers, vials at the hip
		back    capes, cloaks, wings and things carried on the back; mantles and spaulders on the
		        shoulder; crystals, orbs, runes and blades floating behind

	Each accessory's `slot` is one of these, and its `spot` is the place on the body the rig draws
	it (Accessories.SPOTS: a slot has one or more; a spot holds `cap` at once). A slot holds `max`
	at once and a look wears MAX_WORN in all (Accessories.fit: what a list of ids can wear
	together, first come first kept). A WARDROBE piece (`wear`) puts on a whole piece of the look
	(gloves, a mask, a cape, wings) in place of the look's own: R6Rig draws it with that piece's
	shapes and kit meshes. Ids never change: a save, a life's charm and the items that carry an
	accessory's stats all point at them. ]]
local BodyGear = require(script.Parent:WaitForChild("BodyGear") :: any) :: any
Accessories.SLOTS = {
	{ id = "head", name = "Head", max = 1, spots = { "head" } },
	{ id = "face", name = "Face", max = 1, spots = { "face" } },
	{ id = "neck", name = "Neck & chest", max = 2, spots = { "neck", "chest" } },
	{ id = "ears", name = "Hair jewels", max = 1, spots = { "ear" } },
	{ id = "wrists", name = "Wrists", max = 2, spots = { "wrist" } },
	{ id = "hands", name = "Hands", max = 2, spots = { "hand", "gloves" } },
	{ id = "waist", name = "Waist", max = 2, spots = { "waist", "hip" } },
	{ id = "back", name = "Back & shoulders", max = 2, spots = { "back", "shoulder", "float" } },
}
Accessories.MAX_WORN = 6
-- the places on the body the rig draws them (each in one slot; `cap` at once)
Accessories.SPOTS = {
	head = { slot = "head", cap = 1 }, face = { slot = "face", cap = 1 }, neck = { slot = "neck", cap = 1 },
	chest = { slot = "neck", cap = 1 }, ear = { slot = "ears", cap = 2 }, wrist = { slot = "wrists", cap = 2 },
	hand = { slot = "hands", cap = 2 }, gloves = { slot = "hands", cap = 1 }, waist = { slot = "waist", cap = 1 },
	hip = { slot = "waist", cap = 1 }, back = { slot = "back", cap = 1 }, shoulder = { slot = "back", cap = 1 },
	float = { slot = "back", cap = 1 },
}
-- (body gear, Hunter/BodyGear: places of their own, for what's equipped, not for the creator's list)
Accessories.BODY_SLOTS = {}
for _, spot in BodyGear.SPOT do
	table.insert(Accessories.BODY_SLOTS, { id = spot, name = spot, max = 1, spots = { spot }, body = true })
	Accessories.SPOTS[spot] = { slot = spot, cap = 1, body = true }
end
-- (Hunter/WearablesGate: what's carried on the back, over a cape too, and what goes round the ankles)
local GateWear = require(script.Parent:WaitForChild("WearablesGate") :: any) :: any
for _, spot in { "pack", "ankle" } do
	table.insert(Accessories.BODY_SLOTS, { id = spot, name = spot, max = 1, spots = { spot }, body = true })
	Accessories.SPOTS[spot] = { slot = spot, cap = 1, body = true }
end
local SLOT_BY_ID = {}
for _, slots in { Accessories.SLOTS, Accessories.BODY_SLOTS } do
	for _, s in slots do
		SLOT_BY_ID[s.id] = s
	end
end
-- the kinds the rig can draw, by spot
Accessories.KINDS = {
	head = { circlet = true, diadem = true, hairpin = true, laurel = true, halo = true },
	face = { domino = true, goggles = true, visor = true, mask = true, glasses = true, veil = true },
	ear = { earring = true, stud = true, hoop = true, feather = true, cuff = true },
	neck = { amulet = true, fang = true, talisman = true, holy = true, token = true, coin = true, chain = true, key = true, crystal = true, torc = true, locket = true, choker = true },
	chest = { brooch = true, badge = true, ribbon = true, leaf = true, sun = true, medal = true, guild = true },
	shoulder = { spaulder = true, bastion = true, mantle = true, stole = true, fur = true, veil = true },
	wrist = { bracer = true, bracelet = true, beads = true, wrap = true, vambrace = true },
	hand = { ring = true, signet = true },
	gloves = { gloves = true },
	waist = { belt = true, knives = true, sash = true, chain = true },
	hip = { pouch = true, charm = true, tassel = true, book = true, quiver = true, vial = true, censer = true, licence = true, dagger = true, lantern = true },
	back = { cape = true, cloak = true, wings = true, carry = true },
	float = { crystal = true, orbs = true, rune = true, blades = true, feather = true, orb = true },
}
-- (the waist's pieces that go round it; the rest hang at the hip)
local ROUND_WAIST = { belt = true, knives = true, sash = true, chain = true }

-- colours
local STEEL, GOLD, SILVER, BONE = { 170, 176, 186 }, { 214, 180, 90 }, { 205, 210, 220 }, { 226, 216, 192 }
local LEATHER, WOOD, DARK, WHITE = { 100, 68, 44 }, { 120, 84, 52 }, { 34, 32, 38 }, { 240, 240, 236 }
local MANA, VIOLET, CRIMSON, VENOM = { 90, 170, 255 }, { 170, 110, 255 }, { 220, 50, 60 }, { 120, 230, 90 }
local EMBER, JADE, SKY, TEAL, GREEN = { 255, 140, 60 }, { 90, 190, 140 }, { 150, 210, 255 }, { 60, 200, 190 }, { 110, 220, 120 }

local list = {}
local function A(id: string, name: string, class: string, grade: string, spot: string, kind: string, c: { number }, g: { number }?, mix: { string }, desc: string, wear: { [string]: string }?)
	if spot == "waist" and not ROUND_WAIST[kind] then
		spot = "hip"
	end
	local where = Accessories.SPOTS[spot]
	table.insert(list, { id = id, name = name, class = class, grade = grade, slot = if where then where.slot else spot, spot = spot, kind = kind, color = c, glow = g, mix = mix, desc = desc, wear = wear })
end
-- a wardrobe piece: a whole piece of the look (gloves, a mask, a cape, wings), worn as an accessory
local function W(id: string, name: string, class: string, grade: string, spot: string, kind: string, wear: { [string]: string }, c: { number }, g: { number }?, mix: { string }, desc: string)
	A(id, name, class, grade, spot, kind, c, g, mix, desc, wear)
	list[#list].wardrobe = true
end

-- ── FIGHTER (Strength) ──
A("acc_iron_knuckle_ring", "Iron Knuckle Ring", "fighter", "E", "hand", "ring", STEEL, nil, { "power" }, "A heavy iron band. Makes a fist feel like a decision.")
A("acc_recruit_belt", "Recruit's Sword Belt", "fighter", "E", "waist", "belt", LEATHER, nil, { "power", "guard" }, "Thick leather, one brass buckle, a frog for a sword.")
A("acc_whetstone_charm", "Whetstone Charm", "fighter", "E", "waist", "charm", { 130, 130, 136 }, nil, { "power", "heads" }, "A pocket whetstone on a thong. Edges and nerves, kept sharp.")
A("acc_hobgoblin_fang", "Hobgoblin-Fang Necklace", "fighter", "D", "neck", "fang", BONE, nil, { "power", "edge" }, "Your first real kill, worn where you can see it.")
A("acc_brawler_bracer", "Brawler's Bracer", "fighter", "D", "wrist", "bracer", LEATHER, nil, { "power", "guard" }, "Laced tight over the forearm. Blocks what the blade misses.")
A("acc_red_tassel", "Red Sword Tassel", "fighter", "D", "waist", "tassel", CRIMSON, nil, { "heads", "power" }, "A silk tassel on the belt. Old raid parties say it brings clean cuts.")
A("acc_orc_tusk_amulet", "Orc-Tusk Amulet", "fighter", "C", "neck", "fang", BONE, CRIMSON, { "power", "edge" }, "A C-rank orc's tusk, bound in red cord. It still smells of the Gate.")
A("acc_war_spaulder", "War Spaulder", "fighter", "C", "shoulder", "spaulder", STEEL, nil, { "guard", "power" }, "One steel shoulder guard, the leading side. Fighters don't turn that shoulder away.")
A("acc_ember_bracelet", "Ember Bracelet", "fighter", "C", "wrist", "bracelet", EMBER, EMBER, { "power", "growth" }, "Fire-salamander scale beads that stay warm in winter.")
A("acc_champion_belt", "Champion's Belt", "fighter", "B", "waist", "belt", GOLD, nil, { "power", "edge", "guard" }, "Won in the guild's sparring hall. Nobody has taken it back yet.")
A("acc_blood_ruby_ring", "Blood-Ruby Ring", "fighter", "B", "hand", "ring", GOLD, CRIMSON, { "edge", "power" }, "A ruby grown in a red Gate. It brightens when you're hurt.")
A("acc_titan_grip", "Titan's Grip Bracers", "fighter", "A", "wrist", "bracer", GOLD, EMBER, { "power", "edge", "growth" }, "Forged from an A-rank giant's knuckle plates. Nothing slips from these hands.")
A("acc_warlord_brooch", "Warlord's Brooch", "fighter", "A", "chest", "brooch", GOLD, CRIMSON, { "edge", "coins", "power" }, "Pinned on the cloak of whoever leads the charge.")
A("acc_dragonheart", "Dragonheart Pendant", "fighter", "S", "neck", "amulet", GOLD, CRIMSON, { "power", "edge", "coins", "growth" }, "A sliver of a dragon's heart-crystal. It beats when you do.")
A("acc_gatebreaker_mantle", "Gatebreaker's Half-Mantle", "fighter", "S", "shoulder", "mantle", CRIMSON, GOLD, { "edge", "power", "guard" }, "Red cloth over one shoulder, worn by the one who walks into the break first.")

-- ── MAGE (Intelligence) ──
A("acc_apprentice_ring", "Apprentice's Focus Ring", "mage", "E", "hand", "ring", SILVER, MANA, { "power" }, "A chip of mana crystal set in silver. Every Mage's first focus.")
A("acc_chalk_pouch", "Rune-Chalk Pouch", "mage", "E", "waist", "pouch", { 70, 60, 110 }, nil, { "power", "calm" }, "Chalk for circles drawn in a hurry.")
A("acc_quartz_earring", "Quartz Hair Drop", "mage", "E", "ear", "earring", SKY, MANA, { "power", "heads" }, "Clear quartz on a pin in the hair. It hums faintly near a Gate.")
A("acc_floating_shard", "Floating Mana Shard", "mage", "D", "float", "crystal", MANA, MANA, { "power", "growth" }, "A shard that keeps by your shoulder, like a patient pet.")
A("acc_ink_bracelet", "Inkstone Bracelet", "mage", "D", "wrist", "beads", DARK, VIOLET, { "power", "calm" }, "Polished inkstone beads, each carved with a calming glyph.")
A("acc_star_chart", "Star-Chart Charm", "mage", "D", "waist", "charm", { 40, 50, 110 }, SKY, { "heads", "power" }, "A brass disc of the sky the night the first Gate opened.")
A("acc_sigil_circlet", "Sigil Circlet", "mage", "C", "head", "circlet", SILVER, VIOLET, { "power", "growth" }, "A thin silver band with one sigil at the brow. Thoughts go quiet and sharp.")
A("acc_frostglass_pendant", "Frostglass Pendant", "mage", "C", "neck", "amulet", SKY, SKY, { "power", "edge" }, "Ice from a frost-wyrm's lair that never melts.")
A("acc_pocket_grimoire", "Pocket Grimoire", "mage", "C", "waist", "book", { 90, 40, 60 }, VIOLET, { "growth", "power" }, "A palm-sized book of spells, chained to the belt.")
A("acc_twin_orbs", "Twin Orbiting Orbs", "mage", "B", "float", "orbs", MANA, MANA, { "power", "edge" }, "Two crystal spheres that circle you while you think.")
A("acc_sage_stole", "Sage's Stole", "mage", "B", "shoulder", "stole", { 60, 40, 120 }, GOLD, { "growth", "calm", "power" }, "Embroidered with the names of every Mage who wore it before.")
A("acc_archmage_seal", "Archmage's Seal Ring", "mage", "A", "hand", "ring", GOLD, VIOLET, { "edge", "power", "growth" }, "The seal of a circle of Mages that no longer meets.")
A("acc_void_prism", "Void Prism", "mage", "A", "float", "crystal", VIOLET, VIOLET, { "edge", "coins", "power" }, "A prism that splits mana instead of light.")
A("acc_starcore_amulet", "Starcore Amulet", "mage", "S", "neck", "amulet", WHITE, SKY, { "power", "edge", "growth", "coins" }, "A falling star's core, caught by an S-rank Mage and never given back.")
A("acc_ninth_circle", "Rune of the Ninth Circle", "mage", "S", "float", "rune", GOLD, VIOLET, { "edge", "power", "growth" }, "A rune that turns behind your head. Spells finish themselves.")

-- ── ASSASSIN (Agility) ──
A("acc_shadow_wrap", "Shadow Wrist-Wrap", "assassin", "E", "wrist", "wrap", DARK, nil, { "power" }, "Black cloth wound tight. Quieter hands.")
A("acc_smoke_pouch", "Smoke-Pellet Pouch", "assassin", "E", "waist", "pouch", DARK, nil, { "power", "ward" }, "Three pellets of gray smoke, for leaving.")
A("acc_black_stud", "Black Hair Studs", "assassin", "E", "ear", "stud", DARK, nil, { "heads" }, "Plain, black, forgettable. That's the point.")
A("acc_knife_belt", "Throwing-Knife Belt", "assassin", "D", "waist", "knives", STEEL, nil, { "power", "edge" }, "Five balanced knives along the belt, handles out.")
A("acc_venom_vial", "Venom-Vial Charm", "assassin", "D", "waist", "vial", VENOM, VENOM, { "edge", "power" }, "Spider venom in a glass vial. Don't drop it.")
A("acc_silent_ring", "Silent-Step Ring", "assassin", "D", "hand", "ring", DARK, VIOLET, { "power", "heads" }, "Your steps stop making a sound. Your heart doesn't.")
A("acc_night_moth", "Night-Moth Brooch", "assassin", "C", "chest", "brooch", DARK, VIOLET, { "heads", "power" }, "A moth of black enamel with violet eyes.")
A("acc_hidden_blade", "Hidden-Blade Bracer", "assassin", "C", "wrist", "bracer", DARK, nil, { "edge", "power" }, "A spring blade under the forearm guard.")
A("acc_crow_talisman", "Crow-Feather Talisman", "assassin", "C", "neck", "talisman", DARK, nil, { "power", "heads" }, "A paper talisman wrapped round a crow's feather.")
A("acc_phantom_veil", "Phantom Shoulder-Veil", "assassin", "B", "shoulder", "veil", { 50, 30, 80 }, VIOLET, { "coins", "power" }, "Gauze that blurs your outline when you move.")
A("acc_venom_fang_ring", "Venom-Fang Ring", "assassin", "B", "hand", "ring", SILVER, VENOM, { "edge", "power" }, "A hollow fang on the knuckle. One scratch is enough.")
A("acc_eclipse_earring", "Eclipse Hair Ring", "assassin", "A", "ear", "hoop", DARK, VIOLET, { "coins", "power", "heads" }, "A black hoop ringed in violet light, clipped in the hair.")
A("acc_shadow_sash", "Sash of Long Shadows", "assassin", "A", "waist", "sash", { 40, 24, 60 }, VIOLET, { "power", "edge", "growth" }, "It moves a moment after you do.")
A("acc_nightfall_eye", "Nightfall Eye Pendant", "assassin", "S", "neck", "amulet", DARK, VIOLET, { "coins", "edge", "power" }, "An eye of violet glass that never closes.")
A("acc_void_blades", "Orbiting Void Blades", "assassin", "S", "float", "blades", DARK, VIOLET, { "coins", "edge", "power", "heads" }, "Two shadow-blades that keep at your back until called.")

-- ── TANKER (Vitality, and less damage) ──
A("acc_iron_band", "Iron Arm Band", "tanker", "E", "wrist", "bracer", STEEL, nil, { "guard" }, "A plain iron cuff. It's stopped a goblin's teeth.")
A("acc_steel_buckle", "Heavy Steel Buckle", "tanker", "E", "waist", "belt", STEEL, nil, { "guard", "power" }, "A belt built to hold up armor, not trousers.")
A("acc_oak_charm", "Oak-Heart Charm", "tanker", "E", "neck", "token", WOOD, nil, { "vigor", "guard" }, "A disc of old oak. Stubborn wood for a stubborn body.")
A("acc_rivet_ring", "Riveted Ring", "tanker", "D", "hand", "signet", { 122, 112, 104 }, nil, { "power", "guard" }, "Hammered from an armor rivet.")
A("acc_shield_pin", "Shield-Wall Pin", "tanker", "D", "chest", "badge", STEEL, MANA, { "guard", "power" }, "Given to everyone who held the line in their first break.")
A("acc_stone_skin", "Stone-Skin Talisman", "tanker", "D", "neck", "talisman", { 140, 140, 136 }, nil, { "guard", "vigor" }, "A gray talisman that makes the skin feel like slate.")
A("acc_golem_core", "Golem-Core Amulet", "tanker", "C", "neck", "amulet", { 120, 116, 110 }, EMBER, { "guard", "power", "vigor" }, "A golem's core, still faintly warm.")
A("acc_bastion_spaulder", "Bastion Spaulder", "tanker", "C", "shoulder", "bastion", STEEL, nil, { "guard" }, "A huge plate for the shield side.")
A("acc_iron_will_girdle", "Iron-Will Girdle", "tanker", "C", "waist", "belt", { 90, 94, 100 }, nil, { "guard", "calm" }, "Wide, heavy and reassuring.")
A("acc_bulwark_bracers", "Bulwark Bracers", "tanker", "B", "wrist", "bracer", { 120, 124, 132 }, MANA, { "guard", "power", "edge" }, "Thick enough to block with. Tankers do.")
A("acc_mountain_ring", "Mountain-Root Ring", "tanker", "B", "hand", "ring", { 110, 90, 60 }, GREEN, { "vigor", "guard", "growth" }, "Stone and root from the deepest Gate anyone mapped.")
A("acc_aegis_brooch", "Aegis Brooch", "tanker", "A", "chest", "brooch", GOLD, MANA, { "guard", "power", "edge" }, "A shield-shaped brooch that throws a thin barrier when struck.")
A("acc_titanhide_mantle", "Titanhide Mantle", "tanker", "A", "shoulder", "fur", { 120, 100, 80 }, nil, { "guard", "vigor" }, "The hide of something enormous, worn over the shoulders.")
A("acc_unbroken_heart", "Heart of the Unbroken", "tanker", "S", "neck", "amulet", GOLD, EMBER, { "guard", "power", "edge", "vigor" }, "The crystal of a Hunter who never fell. It refuses to let you, either.")
A("acc_fortress_sigil", "Fortress Sigil", "tanker", "S", "float", "rune", STEEL, MANA, { "guard", "edge", "power" }, "A floating shield-rune that turns toward every blow.")

-- ── RANGER (Agility, and aim) ──
A("acc_fletcher_kit", "Fletcher's Belt Kit", "ranger", "E", "waist", "pouch", LEATHER, nil, { "heads" }, "Spare points, feathers and twine.")
A("acc_wolf_tooth", "Wolf-Tooth Cord", "ranger", "E", "neck", "fang", { 196, 182, 150 }, nil, { "heads", "power" }, "One tooth of an E-rank direwolf.")
A("acc_thumb_ring", "Archer's Thumb Ring", "ranger", "E", "hand", "ring", BONE, nil, { "heads", "power" }, "A horn ring for a clean release.")
A("acc_hip_quiver", "Hip Quiver", "ranger", "D", "waist", "quiver", LEATHER, nil, { "power", "heads" }, "A short quiver at the hip, for the arrows you need now.")
A("acc_hawk_feather", "Hawk Feather", "ranger", "D", "ear", "feather", { 150, 110, 70 }, nil, { "heads" }, "A feather from a hawk that followed a raid party home, tucked in the hair.")
A("acc_trail_bracer", "Trail Bracer", "ranger", "D", "wrist", "bracer", { 84, 78, 50 }, nil, { "power", "ward" }, "Scuffed, oiled, and full of knife nicks.")
A("acc_eagle_eye", "Eagle-Eye Talisman", "ranger", "C", "neck", "talisman", GOLD, nil, { "heads", "edge" }, "An eye painted in gold on a strip of hide.")
A("acc_windleaf", "Windleaf Brooch", "ranger", "C", "chest", "leaf", GREEN, GREEN, { "heads", "power" }, "A leaf from a Gate forest, set in silver. It turns toward the wind.")
A("acc_hunter_stole", "Hunter's Fur Stole", "ranger", "C", "shoulder", "fur", { 150, 130, 100 }, nil, { "ward", "heads", "power" }, "Warm, light, and the color of dry grass.")
A("acc_storm_quiver", "Stormfletch Quiver", "ranger", "B", "waist", "quiver", { 60, 70, 90 }, MANA, { "edge", "heads" }, "Arrows that crackle on the string.")
A("acc_moonbow_earring", "Moonbow Hair Ring", "ranger", "B", "ear", "hoop", SILVER, SKY, { "coins", "heads" }, "A silver crescent in the hair. Shots at night fly true.")
A("acc_falcon_spirit", "Falcon Spirit", "ranger", "A", "float", "feather", GREEN, GREEN, { "heads", "edge", "power" }, "A spirit-falcon's feather that rides the air beside you, watching.")
A("acc_sylvan_bracers", "Sylvan Bracers", "ranger", "A", "wrist", "bracer", { 70, 110, 60 }, GREEN, { "power", "heads", "growth" }, "Living bark that grows a little tighter every year.")
A("acc_starfall_pendant", "Starfall Pendant", "ranger", "S", "neck", "amulet", GOLD, GREEN, { "heads", "edge", "coins" }, "It points at whatever you're aiming at.")
A("acc_greenwood_circlet", "Greenwood Circlet", "ranger", "S", "head", "circlet", { 90, 130, 70 }, GREEN, { "heads", "power", "edge", "growth" }, "A circlet of leaves that never wither.")

-- ── HEALER (Willpower, and keeping people alive) ──
A("acc_bandage_pouch", "Field Bandage Pouch", "healer", "E", "waist", "pouch", WHITE, nil, { "vigor" }, "Gauze, tape, and a Healer's patience.")
A("acc_prayer_beads", "Prayer-Bead Bracelet", "healer", "E", "wrist", "beads", WOOD, nil, { "calm", "vigor" }, "Wooden beads worn smooth by worried thumbs.")
A("acc_tin_symbol", "Tin Dawn Symbol", "healer", "E", "neck", "holy", SILVER, nil, { "power", "calm" }, "A little tin sun. Cheap, and it helps anyway.")
A("acc_herb_sachet", "Herb-Sachet Charm", "healer", "D", "waist", "charm", JADE, nil, { "vigor", "calm" }, "Dried mint and a mana herb from a C-rank garden.")
A("acc_mercy_ring", "Ring of Mercy", "healer", "D", "hand", "ring", GOLD, TEAL, { "power", "vigor" }, "Its stone glows over a wound that can still close.")
A("acc_mender_ribbon", "White Mender's Ribbon", "healer", "D", "chest", "ribbon", WHITE, nil, { "calm", "ward" }, "Worn by Healers on the front line, so the injured find them.")
A("acc_dawn_symbol", "Silver Dawn Symbol", "healer", "C", "neck", "holy", SILVER, GOLD, { "power", "vigor" }, "A silver sun on a chain. Warm to the touch.")
A("acc_little_censer", "Little Censer", "healer", "C", "waist", "censer", GOLD, { 255, 230, 160 }, { "vigor", "calm" }, "Calming smoke from a tiny brass censer at the hip.")
A("acc_halo_circlet", "Halo Circlet", "healer", "C", "head", "circlet", GOLD, GOLD, { "power", "growth" }, "A gold circlet. People trust whoever wears it.")
A("acc_saint_stole", "Saint's Stole", "healer", "B", "shoulder", "stole", WHITE, GOLD, { "vigor", "calm", "power" }, "White and gold, blessed at a shrine that stands on a closed Gate.")
A("acc_lifebloom", "Lifebloom Bracelet", "healer", "B", "wrist", "bracelet", GREEN, GREEN, { "vigor", "growth" }, "Green crystal flowers that open over the injured.")
A("acc_sunlit_brooch", "Sunlit Brooch", "healer", "A", "chest", "sun", GOLD, { 255, 230, 140 }, { "vigor", "power", "edge" }, "A small sun that is never quite out.")
A("acc_spirit_wisp", "Spirit-Light Wisp", "healer", "A", "float", "orb", { 255, 240, 200 }, { 255, 230, 160 }, { "vigor", "calm", "growth" }, "A warm light that follows you and settles on the hurt.")
A("acc_heart_of_dawn", "Heart of Dawn", "healer", "S", "neck", "holy", GOLD, { 255, 220, 120 }, { "vigor", "power", "edge", "calm" }, "The light of the first morning after the worst break in history.")
A("acc_last_light_ring", "Ring of the Last Light", "healer", "S", "hand", "ring", WHITE, { 255, 250, 230 }, { "vigor", "growth", "power" }, "Whoever wears it is the last to fall, and the first up.")

-- ── ANYONE (luck, nerve, people) ──
A("acc_vanguard_badge", "Vanguard Guild Badge", "fighter", "C", "chest", "guild", CRIMSON, EMBER, { "power", "guard", "heads" }, "A crimson shield on gold: the badge of a guild that goes in first.")
A("acc_resonance_crystal", "Resonance Crystal", "mage", "A", "neck", "crystal", VIOLET, VIOLET, { "edge", "calm", "power", "heads" }, "A crystal that rings with every spell you cast near it.")
A("acc_shadow_licence", "Unlisted License", "assassin", "D", "waist", "licence", DARK, VIOLET, { "power", "heads" }, "A license with no guild on it, and a rank nobody checked.")
A("acc_bulwark_badge", "Bulwark Guild Badge", "tanker", "D", "chest", "guild", STEEL, MANA, { "power", "guard" }, "A tower shield in steel. Worn on the side the blows come from.")
A("acc_ranger_licence", "Field Ranger's License", "ranger", "E", "waist", "licence", { 200, 190, 150 }, GREEN, { "power" }, "Stamped for Gates in forests, swamps and anywhere with weather.")
A("acc_dawn_crystal", "Dawnlight Crystal", "healer", "B", "neck", "crystal", { 255, 236, 170 }, { 255, 230, 150 }, { "power", "calm", "vigor", "ward" }, "It holds a little of the morning. Wounds close faster near it.")
A("acc_lucky_coin", "Lucky Coin Charm", "any", "E", "neck", "coin", GOLD, nil, { "heads" }, "A coin with a hole in it, from a fortune teller in a night market.")
A("acc_silver_studs", "Silver Hair Studs", "any", "E", "ear", "stud", SILVER, nil, { "charm" }, "Small, bright, and good for first impressions.")
A("acc_leather_band", "Plain Leather Band", "any", "E", "wrist", "bracelet", LEATHER, nil, { "ward" }, "A gift from someone who worries about you.")
A("acc_licence_pin", "Hunter's License Pin", "any", "D", "chest", "badge", GOLD, MANA, { "charm", "ward" }, "Proof you're registered. People stand back a little.")
A("acc_jade_ring", "Jade Ring", "any", "D", "hand", "ring", JADE, nil, { "calm", "heads" }, "Cool green jade. It steadies the hand that wears it.")
A("acc_gate_compass", "Gate Compass", "any", "D", "waist", "charm", GOLD, MANA, { "ward", "heads" }, "Its needle points to the nearest Gate. Walk the other way.")
A("acc_crystal_drop", "Crystal-Drop Hairpin", "any", "C", "ear", "earring", TEAL, { 150, 255, 230 }, { "heads", "calm" }, "A teardrop of mana crystal on a pin.")
A("acc_guild_signet", "Guild Signet Ring", "any", "C", "hand", "ring", GOLD, nil, { "charm", "heads" }, "Your guild's crest in gold. Doors open.")
A("acc_storm_bottle", "Lightning in a Bottle", "any", "C", "waist", "vial", SKY, MANA, { "ward", "calm", "heads" }, "Caught in a thunder-beast's Gate. Uncork in emergencies.")
A("acc_wisp_charm", "Wisp-Lamp Charm", "any", "B", "waist", "charm", TEAL, TEAL, { "heads", "ward", "calm" }, "A tiny lamp with a wisp inside that knows the way out.")
A("acc_gold_chain", "Heavy Gold Chain", "any", "B", "neck", "chain", GOLD, nil, { "charm", "heads" }, "Loud, heavy, and very hard to ignore.")
A("acc_valour_medal", "Medal of Valor", "any", "B", "chest", "medal", GOLD, nil, { "charm", "calm", "ward" }, "From the city, for the day you ran toward the break.")
A("acc_fate_dice", "Fate-Bone Dice", "any", "A", "waist", "charm", BONE, nil, { "heads", "ward" }, "Two bone dice that never roll a one. Mostly.")
A("acc_aurora_crystal", "Aurora Crystal", "any", "A", "float", "crystal", { 160, 255, 210 }, { 160, 255, 210 }, { "heads", "calm", "charm" }, "A crystal that shifts color with your mood.")
A("acc_gate_key", "Key to a Closed Gate", "any", "S", "neck", "key", GOLD, { 255, 220, 140 }, { "heads", "ward", "calm", "charm" }, "The only thing that ever came out of a Gate that closed from the inside.")
-- (the Hunter's own things: a licence card on the belt, a guild's badge, a mana crystal at the neck)
A("acc_licence_card", "Hunter's License Card", "any", "E", "waist", "licence", WHITE, MANA, { "ward", "charm" }, "Your photo, your rank, the Association's hologram. Clipped where the cordon can see it.")
A("acc_guild_badge", "Guild Badge", "any", "C", "chest", "guild", GOLD, MANA, { "charm", "ward", "heads" }, "Your guild's shield in gold. Other guilds' Hunters nod when they see it.")
A("acc_mana_pendant", "Mana Crystal Pendant", "any", "B", "neck", "crystal", SKY, MANA, { "calm", "heads", "ward" }, "A crystal from your first clear, caged in silver. It hums when a Gate is near.")
A("acc_deep_pearl", "Pearl of the Deep Gate", "any", "S", "float", "orb", WHITE, SKY, { "heads", "charm", "calm", "ward" }, "A pearl the size of a fist, floating at your shoulder. The sea in it is still moving.")


-- ── THE WARDROBE (wave 2): gloves, masks, eye masks, goggles, visors, capes, cloaks, wings and
-- things on the back, and more jewellery (torcs, chokers, lockets, ear cuffs, vambraces, signets,
-- diadems, hairpins, laurels, a halo, chain belts, hip daggers, lanterns). The gear tiers keep
-- the first wave's pieces (Looks.GEAR_SETS), so their looks don't change. ──
local WAVE2 = #list + 1
-- fighter
W("acc_brawler_wraps", "Brawler's Knuckle Wraps", "fighter", "E", "gloves", "gloves", { gloves = "wraps" }, WHITE, nil, { "power", "guard" }, "Tape over the knuckles, wound the way your first instructor showed you.")
A("acc_steel_torc", "Steel Torc", "fighter", "D", "neck", "torc", STEEL, nil, { "power", "guard" }, "A twisted steel collar, open at the throat. Raiders wore one into their first Gate.")
W("acc_duelist_half_cape", "Duelist's Red Half-Cape", "fighter", "C", "back", "cape", { back = "half_cape", backColor = "crimson" }, CRIMSON, nil, { "power", "heads" }, "One shoulder, one color, one rule: never turn your back.")
A("acc_victor_laurel", "Victor's Laurel", "fighter", "B", "head", "laurel", GOLD, nil, { "heads", "power", "guard" }, "Gold leaves from a tournament nobody else remembers winning.")
A("acc_war_vambraces", "War Vambraces", "fighter", "B", "wrist", "vambrace", STEEL, EMBER, { "power", "guard", "edge" }, "Long steel guards from wrist to elbow, edged in heated brass.")
W("acc_breach_gauntlets", "Rune Gauntlets of the Breach", "fighter", "A", "gloves", "gloves", { gloves = "rune_gauntlets" }, GOLD, EMBER, { "power", "edge", "guard" }, "Runes in the knuckle plates that light when the fist closes.")
W("acc_warlord_cape", "Warlord's Layered Cape", "fighter", "S", "back", "cape", { back = "war_cape", backColor = "crimson" }, CRIMSON, GOLD, { "edge", "power", "guard", "coins" }, "Three layers of red over steel scale. Raid parties follow it in.")
-- mage
W("acc_rune_gloves", "Rune-Stitched Gloves", "mage", "E", "gloves", "gloves", { gloves = "mage" }, VIOLET, MANA, { "power", "calm" }, "Every finger stitched with a calming sigil.")
W("acc_scholar_lenses", "Scholar's Round Lenses", "mage", "D", "face", "glasses", { extra = "round_glasses" }, GOLD, nil, { "power", "heads" }, "Brass-rimmed lenses for reading runes in poor light.")
A("acc_star_hairpin", "Starlight Hairpin", "mage", "C", "head", "hairpin", SILVER, SKY, { "power", "calm" }, "A silver pin with a mana chip at its end that glows when you think hard.")
A("acc_moonstone_locket", "Moonstone Locket", "mage", "B", "neck", "locket", SILVER, SKY, { "power", "growth", "calm" }, "A locket with a moonstone lid. Inside: the first rune you ever drew.")
W("acc_starcloak", "Starcloak", "mage", "A", "back", "cloak", { back = "star_cloak", backColor = "midnight" }, { 30, 30, 80 }, SKY, { "edge", "power", "growth" }, "A night sky that moves with you. The stars in it are real, and very far away.")
W("acc_rune_circle", "Floating Rune Circle", "mage", "S", "back", "carry", { back = "rune_ring" }, GOLD, VIOLET, { "power", "edge", "growth", "calm" }, "A ring of runes that turns behind you and finishes your spells' sentences.")
-- assassin
W("acc_raider_mask", "Raider's Half Mask", "assassin", "E", "face", "mask", { extra = "half_mask" }, DARK, nil, { "power", "heads" }, "Black cloth over the lower face. Your breath stops giving you away.")
W("acc_grip_gloves", "Fingerless Grip Gloves", "assassin", "D", "gloves", "gloves", { gloves = "fingerless" }, DARK, nil, { "power", "heads" }, "Leather palms for the grip, bare fingertips for the lock.")
A("acc_shade_domino", "Shade Eye Mask", "assassin", "C", "face", "domino", DARK, VIOLET, { "heads", "power" }, "A black eye mask with violet edges. Faces are easy to forget; eyes aren't.")
A("acc_hip_dagger", "Hidden Hip Dagger", "assassin", "C", "hip", "dagger", STEEL, nil, { "edge", "power" }, "A short blade in a plain sheath, worn where a coin purse would be.")
A("acc_onyx_cuff", "Onyx Hair Cuff", "assassin", "B", "ear", "cuff", DARK, VIOLET, { "heads", "coins" }, "A black cuff round a lock of hair.")
W("acc_shade_shroud", "Shade Shroud", "assassin", "A", "back", "cloak", { back = "shade_shroud", backColor = "shadow" }, { 40, 24, 60 }, VIOLET, { "power", "edge", "coins" }, "Ragged black gauze that hangs in the air a moment after you've gone.")
W("acc_long_shadow_wings", "Wings of Long Shadow", "assassin", "S", "back", "wings", { back = "shadow_wings" }, DARK, VIOLET, { "coins", "edge", "power", "heads" }, "Two sweeps of shadow at your back. They never quite touch the floor.")
-- tanker
W("acc_plate_gauntlets", "Plate Gauntlets", "tanker", "E", "gloves", "gloves", { gloves = "gauntlets" }, STEEL, nil, { "guard", "power" }, "Hinged steel fingers. Heavy enough to stop a goblin's knife.")
A("acc_bulwark_vambraces", "Bulwark Vambraces", "tanker", "D", "wrist", "vambrace", { 120, 124, 132 }, nil, { "guard", "vigor" }, "Plate from wrist to elbow. Tankers block with their forearms.")
W("acc_gate_respirator", "Gate-Air Respirator", "tanker", "C", "face", "mask", { extra = "respirator" }, { 80, 84, 90 }, nil, { "guard", "vigor", "ward" }, "Filters for the air in a dungeon that's been closed too long.")
A("acc_bastion_torc", "Bastion Torc", "tanker", "B", "neck", "torc", GOLD, MANA, { "guard", "vigor", "power" }, "A heavy torc of gold over iron. It has stopped an arrow at the throat.")
W("acc_commander_cape", "Commander's Cape", "tanker", "A", "back", "cape", { back = "long_cape", backColor = "navy" }, { 30, 40, 90 }, GOLD, { "guard", "power", "edge" }, "Floor-length navy with a gold hem. The line forms behind it.")
W("acc_aegis_tower", "Aegis Tower Shield", "tanker", "S", "back", "carry", { back = "tower_shield" }, GOLD, MANA, { "guard", "edge", "power", "vigor" }, "A tower shield on the back, for when the one in front breaks.")
-- ranger
W("acc_archer_gloves", "Archer's Leather Gloves", "ranger", "E", "gloves", "gloves", { gloves = "leather" }, LEATHER, nil, { "heads", "power" }, "Worn soft at the drawing fingers.")
A("acc_scout_goggles", "Scout's Goggles", "ranger", "D", "face", "goggles", { 110, 80, 50 }, SKY, { "heads", "ward" }, "Brass goggles with tinted lenses, for sandstorms and bright Gates.")
A("acc_falcon_hairpin", "Falcon-Feather Hairpin", "ranger", "C", "head", "hairpin", { 150, 110, 70 }, nil, { "heads", "power" }, "A pin with a falcon's feather, tucked above the ear.")
W("acc_feather_cloak", "Feather Cloak", "ranger", "B", "back", "cloak", { back = "feather_cloak", backColor = "forest" }, { 60, 90, 50 }, nil, { "heads", "edge", "ward" }, "Hundreds of feathers stitched in rows. It sheds rain and attention.")
A("acc_tracker_visor", "Tracker's Visor", "ranger", "A", "face", "visor", { 60, 70, 90 }, GREEN, { "heads", "edge", "power" }, "A band across the eyes that marks every heartbeat in the trees.")
W("acc_long_wind_quiver", "Quiver of the Long Wind", "ranger", "S", "back", "carry", { back = "quiver" }, { 60, 90, 50 }, GREEN, { "heads", "edge", "coins", "power" }, "It never seems to run out. Nobody counts.")
-- healer
W("acc_mender_gloves", "Mender's Warding Gloves", "healer", "E", "gloves", "gloves", { gloves = "ward_gloves" }, WHITE, nil, { "vigor", "calm" }, "White gloves stitched with a warding sigil, changed after every patient.")
A("acc_pearl_drops", "Pearl Drop Hairpins", "healer", "D", "ear", "earring", WHITE, { 255, 240, 220 }, { "calm", "vigor" }, "Two pearls from a lake Gate. They're always warm.")
W("acc_healer_face_veil", "Healer's Face Veil", "healer", "C", "face", "veil", { extra = "face_veil" }, WHITE, nil, { "calm", "vigor", "ward" }, "A thin veil over the mouth, for the smoke and dust of a break.")
A("acc_dawn_diadem", "Dawn Diadem", "healer", "B", "head", "diadem", GOLD, { 255, 230, 140 }, { "vigor", "power", "calm" }, "A gold diadem with three suns. The injured look for it in a crowd.")
W("acc_dawn_cape", "Dawn Cape", "healer", "A", "back", "cape", { back = "dawn_cape", backColor = "ivory" }, WHITE, GOLD, { "vigor", "power", "growth" }, "White and gold, with a hem of light that never throws a shadow on the wounded.")
W("acc_mana_wings", "Wings of Mana", "healer", "S", "back", "wings", { back = "mana_wings" }, { 255, 240, 200 }, { 255, 230, 160 }, { "vigor", "calm", "growth", "power" }, "Two wings of soft light. They open over anyone who falls.")
-- anyone
A("acc_silver_hoops", "Silver Hair Rings", "any", "E", "ear", "hoop", SILVER, nil, { "charm" }, "Plain silver rings in the hair. They go with everything.")
A("acc_cord_choker", "Cord Choker", "any", "E", "neck", "choker", DARK, nil, { "charm", "ward" }, "A black cord with one silver bead.")
W("acc_city_shades", "City Sunglasses", "any", "E", "face", "glasses", { extra = "shades" }, DARK, nil, { "charm" }, "Dark lenses. Hunters wear them to the cordon so the cameras can't count their nerves.")
A("acc_chain_belt", "Chain Belt", "any", "D", "waist", "chain", SILVER, nil, { "charm", "ward" }, "Loops of silver chain over the hips.")
A("acc_gold_band", "Plain Gold Signet", "any", "D", "hand", "signet", GOLD, nil, { "charm", "heads" }, "A gold band with a flat face, engraved with your initial.")
W("acc_raid_cape", "Association Raid Cape", "any", "C", "back", "cape", { back = "cape", backColor = "slate" }, { 80, 84, 96 }, nil, { "ward", "heads" }, "A plain gray cape issued at the Association's raid desk.")
A("acc_hunter_goggles", "Hunter's Goggles", "any", "C", "face", "goggles", { 60, 60, 66 }, MANA, { "heads", "ward" }, "Association-issue goggles with a mana-sensitive tint.")
A("acc_crystal_hairpin", "Crystal Hairpin", "any", "C", "head", "hairpin", SILVER, MANA, { "charm", "calm" }, "A hairpin with a chip of mana crystal at its end.")
A("acc_gold_bangles", "Gold Bangles", "any", "B", "wrist", "bracelet", GOLD, nil, { "charm", "heads", "ward" }, "Two thin gold bangles that chime when you swing.")
W("acc_wanderer_cloak", "Wanderer's Hooded Cloak", "any", "B", "back", "cloak", { back = "hood_cloak", backColor = "forest" }, { 60, 90, 50 }, nil, { "ward", "heads", "calm" }, "Travel-worn, rain-proof, and full of pockets.")
A("acc_wisp_lantern", "Wisp Lantern", "any", "B", "hip", "lantern", { 90, 70, 50 }, TEAL, { "ward", "heads", "calm" }, "A little lantern at the hip with a wisp inside that knows the way out.")
A("acc_first_light_halo", "Halo of the First Light", "any", "A", "head", "halo", GOLD, { 255, 240, 200 }, { "charm", "calm", "heads" }, "A thin ring of light over the head. Nobody knows why it chose you.")
A("acc_sun_locket", "Sun Locket", "any", "A", "neck", "locket", GOLD, { 255, 220, 140 }, { "heads", "charm", "ward" }, "A gold locket that opens on a tiny, warm light.")
A("acc_star_glass_visor", "Star-Glass Visor", "any", "S", "face", "visor", { 40, 44, 60 }, SKY, { "heads", "charm", "calm", "ward" }, "A visor of black glass with stars in it. It shows you where a Gate's heart is.")
for i = WAVE2, #list do
	list[i].wave = 2
end

Accessories.list = list
local byId = {}
for _, a in list do
	byId[a.id] = a
end
-- (body gear isn't in the list: it's drawn when it's equipped, never picked in the creator)
for _, p in BodyGear.list do
	local id = p.look
	byId[id] = { id = id, name = p.name, class = p.class, grade = ({ "E", "D", "C", "B", "A", "S" })[p.grade], slot = p.spot, spot = p.spot, kind = p.model, color = p.color, glow = p.glow, mix = {}, desc = p.desc, body = true }
end

-- (and what the Gates give, Hunter/WearablesGate: each its own model in its own colours. Worn, never picked)
for name, l in GateWear.LOOKS do
	local id = "acc_" .. name
	local where = Accessories.SPOTS[l.spot]
	byId[id] = { id = id, name = name, class = "any", grade = "E", slot = where.slot, spot = l.spot, kind = name, color = l.color, glow = l.glow, mix = {}, desc = "", pieces = l.pieces or { name }, paint = l.paint, cap = l.cap, side = l.side, shoes = l.shoes }
end
-- (and what a childhood leaves you, Hunter/WearablesKid: shapes that are there already, in colors of their own)
for _, p in (require(script.Parent:WaitForChild("WearablesKid") :: any) :: any).PIECES do
	local l = p[6]
	if type(l) == "table" then
		local id = "acc_" .. string.sub(p[1], 4)
		byId[id] = { id = id, name = p[2], class = "any", grade = "E", slot = Accessories.SPOTS[l.spot].slot, spot = l.spot, kind = l.kind, color = l.color, glow = l.glow, mix = {}, desc = p[5] }
	end
end

-- the pack's older charms (Games/BitLeveling/Gear) have no piece of their own here: what each is worn as
Accessories.GEAR_LOOK = {
	gw_alert_band = "acc_leather_band", gw_crystal_charm = "acc_mana_pendant", gw_core_pendant = "acc_golem_core", gw_s_core_pendant = "acc_starcore_amulet",
	gw_healing_potion = "acc_venom_vial",
}
function Accessories.find(id: any): any
	return if type(id) == "string" then byId[id] else nil
end

-- the slot an accessory is worn in (Accessories.SLOTS: head, face, neck, ears, wrists, hands,
-- waist, back)
function Accessories.slot(id: string): string?
	local a = byId[id]
	return a and a.slot
end
function Accessories.slotInfo(slot: string): any
	return SLOT_BY_ID[slot]
end

-- every accessory worn in a slot, lowest grade first
function Accessories.inSlot(slot: string): { any }
	local out = {}
	for _, a in list do
		if a.slot == slot then
			table.insert(out, a)
		end
	end
	table.sort(out, function(x, y)
		local gx, gy = Accessories.GRADE_OF[x.grade], Accessories.GRADE_OF[y.grade]
		if gx ~= gy then
			return gx < gy
		end
		return x.name < y.name
	end)
	return out
end

-- what a list of ids can wear together: known ids, each slot up to its `max`, each spot up to its
-- `cap`, `max` (MAX_WORN) in all; first come, first kept
-- (worn: what is equipped, all of it shown: only each place on the body has a limit then)
function Accessories.fit(ids: any, max: number?, worn: boolean?): { string }
	local out = {}
	if type(ids) ~= "table" then
		return out
	end
	local inSlot, atSpot, seen = {}, {}, {}
	for i = 1, math.min(#ids, 24) do
		local a = byId[ids[i]]
		if a and not seen[a.id] and #out < (max or Accessories.MAX_WORN) then
			local slot, spot = SLOT_BY_ID[a.slot], Accessories.SPOTS[a.spot]
			if slot and spot and (worn or (inSlot[a.slot] or 0) < slot.max) and (atSpot[a.spot] or 0) < spot.cap then
				inSlot[a.slot] = (inSlot[a.slot] or 0) + 1
				atSpot[a.spot] = (atSpot[a.spot] or 0) + 1
				seen[a.id] = true
				table.insert(out, a.id)
			end
		end
	end
	return out
end

-- put one on (making room in its spot and its slot, oldest first, and under `max` in all), or
-- take it off if it's on: a new list
function Accessories.toggle(ids: { string }?, id: string, max: number?): { string }
	local a = byId[id]
	local out = {}
	local had = false
	for _, other in ids or {} do
		if other == id then
			had = true
		elseif byId[other] then
			table.insert(out, other)
		end
	end
	if not a or had then
		return out
	end
	local function count(field: string, value: string): (number, number?)
		local n, first = 0, nil
		for i, other in out do
			if byId[other][field] == value then
				n += 1
				first = first or i
			end
		end
		return n, first
	end
	local n, first = count("spot", a.spot)
	if n >= Accessories.SPOTS[a.spot].cap and first then
		table.remove(out, first)
	end
	n, first = count("slot", a.slot)
	if n >= SLOT_BY_ID[a.slot].max and first then
		table.remove(out, first)
	end
	if #out >= (max or Accessories.MAX_WORN) then
		table.remove(out, 1)
	end
	table.insert(out, id)
	return out
end

-- a class's accessories (or the general set: "any"), lowest grade first
function Accessories.ofClass(class: string): { any }
	local out = {}
	for _, a in list do
		if a.class == class then
			table.insert(out, a)
		end
	end
	table.sort(out, function(x, y)
		local gx, gy = Accessories.GRADE_OF[x.grade], Accessories.GRADE_OF[y.grade]
		if gx ~= gy then
			return gx < gy
		end
		return x.name < y.name
	end)
	return out
end

-- its budget, spent: the first in the mix gets the biggest share; what's left over goes to
-- the first 1-point thing in the mix (so it's always worth exactly its grade's budget)
function Accessories.points(a: any): { [string]: number }
	local budget = Accessories.BUDGET[Accessories.GRADE_OF[a.grade] or 1]
	local weights, total = {}, 0
	for i, k in a.mix do
		weights[i] = if i == 1 then 3 elseif i == 2 then 2 else 1
		total += weights[i]
	end
	local units: { [string]: number } = {}
	local spent = 0
	for i, k in a.mix do
		local cost = Accessories.COST[k] or 1
		local u = math.min(math.floor(budget * weights[i] / total / cost + 0.5), math.floor((budget - spent) / cost))
		units[k] = (units[k] or 0) + u
		spent += u * cost
	end
	local left = budget - spent
	for _, k in a.mix do
		if Accessories.COST[k] == 1 and left > 0 then
			units[k] += left
			left = 0
		end
	end
	return units
end

function Accessories.score(a: any): number
	local n = 0
	for k, u in Accessories.points(a) do
		n += u * (Accessories.COST[k] or 1)
	end
	return n
end

-- the engine's bonuses (the fields a gear item carries)
function Accessories.stats(a: any): any
	local stat = Accessories.CLASS_STAT[a.class]
	local out: any = {}
	for k, u in Accessories.points(a) do
		if u > 0 then
			if (k == "power" or k == "edge") and stat then
				out.clash = out.clash or {}
				out.clash[stat] = out.clash[stat] or {}
				local key = if k == "power" then "base" else "coinPower"
				out.clash[stat][key] = (out.clash[stat][key] or 0) + u
			elseif k == "charm" then
				out.clash = out.clash or {}
				out.clash.charisma = { base = u }
			elseif k == "coins" then
				out.fight = { coins = u }
			elseif k == "heads" then
				out.heads = 2 * u
			elseif k == "guard" then
				out.toughness = 1 - 0.03 * u
			elseif k == "ward" then
				out.hazardGuard = 1 - 0.04 * u
			elseif k == "growth" and stat then
				out.yearly = out.yearly or {}
				out.yearly[stat] = (out.yearly[stat] or 0) + u
			elseif k == "vigor" then
				out.yearly = out.yearly or {}
				out.yearly.vitality = (out.yearly.vitality or 0) + 2 * u
			elseif k == "calm" then
				-- (this game has no Composure: a calming piece is one that lets mana settle)
				out.manaRegen = (out.manaRegen or 0) + 0.06 * u
			end
		end
	end
	return out
end

-- what the effect line says
function Accessories.effect(a: any): string
	local s = Accessories.stats(a)
	local parts = {}
	for stat, v in s.clash or {} do
		local name = Accessories.STAT_NAMES[stat] or "Charisma"
		if (v.base or 0) > 0 then
			table.insert(parts, "+" .. v.base .. " Attack with " .. name)
		end
		if (v.coinPower or 0) > 0 then
			table.insert(parts, "+" .. v.coinPower .. " power per strike with " .. name)
		end
	end
	if s.fight then
		table.insert(parts, "+" .. s.fight.coins .. " strike in every exchange")
	end
	if s.heads then
		table.insert(parts, "+" .. s.heads .. "% hit chance")
	end
	if s.toughness then
		table.insert(parts, math.floor((1 - s.toughness) * 100 + 0.5) .. "% less damage taken")
	end
	if s.hazardGuard then
		table.insert(parts, "bad years " .. math.floor((1 - s.hazardGuard) * 100 + 0.5) .. "% less likely")
	end
	for stat, n in s.yearly or {} do
		table.insert(parts, "+" .. n .. " " .. (Accessories.STAT_NAMES[stat] or stat) .. " a year")
	end
	if s.manaRegen then
		table.insert(parts, "MP comes back " .. math.floor(s.manaRegen * 100 + 0.5) .. "% faster")
	end
	table.sort(parts)
	local line = table.concat(parts, "; ")
	local stat = Accessories.CLASS_STAT[a.class]
	if stat then
		line ..= ". Made for " .. Accessories.CLASS_NAMES[a.class] .. "s: its bonuses are in " .. Accessories.STAT_NAMES[stat]
	end
	return line .. "."
end

local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
-- who may wear it in a life: low general pieces anyone; the rest Hunters near its grade
function Accessories.requires(a: any): any?
	local g = Accessories.GRADE_OF[a.grade] or 1
	if a.class == "any" and g <= 2 then
		return nil
	end
	local forms = {}
	for i = math.max(1, g - 1), 6 do
		table.insert(forms, HUNTERS[i])
	end
	return { form = forms }
end

local LOOK_KIND = { amulet = "stone", orb = "stone", crystal = "stone", orbs = "stone", fang = "token", holy = "token", coin = "token", medal = "token", censer = "bell", vial = "bell", guild = "token", licence = "token" }
-- every accessory as a gear item (the life sim's "charm" slot)
function Accessories.gearList(): { any }
	local out = {}
	for _, a in list do
		local g = Accessories.GRADE_OF[a.grade] or 1
		local s = Accessories.stats(a)
		table.insert(out, {
			id = a.id,
			name = a.name,
			slot = "charm",
			price = Accessories.PRICE[g],
			minAge = 14,
			rarity = Accessories.RARITY[g],
			desc = a.desc .. " (" .. a.grade .. "-grade " .. (if a.class == "any" then "accessory" else Accessories.CLASS_NAMES[a.class] .. "'s accessory") .. ")",
			effect = Accessories.effect(a),
			clash = s.clash,
			fight = s.fight,
			heads = s.heads,
			toughness = s.toughness,
			hazardGuard = s.hazardGuard,
			yearly = s.yearly,
			manaRegen = s.manaRegen,
			requires = Accessories.requires(a),
			look = { kind = LOOK_KIND[a.kind] or "token", color = a.glow or a.color },
			accessory = { id = a.id, class = a.class, grade = a.grade, slot = a.slot, spot = a.spot },
		})
	end
	return out
end

return Accessories
