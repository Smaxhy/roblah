--[[
	MORE WEARABLES (BitLeveling, ORIGINAL items): data only, read by Hunter/Wearables.luau, which
	builds every piece the same way as its own (a budget by grade and rarity, spent on the mix).

	TWO NEW SLOTS: "cape" (a cape of its own, apart from what's carried on the back) and "feet"
	(boots). A cape names the look it shows as (`look`: an id in Hunter/Accessories, read only;
	the cape models themselves are the art side's).

	SETS: ten more, each with a cape or boots in it: six class regalia (A-grade, five pieces: helm,
	gloves, belt, cape, boots; bonuses at 2, 3 and 5) and four for anyone (D to S).

	PIECES: { id, name, slot, grade, rarity, class, mix, desc, synergy?, from, look? }
	  from = "drop"     Gates drop it, and the Jeweller sells it (never a Legendary)
	         "craft"    made on the Forge's CRAFT tab (Games/BitLeveling/Crafting)
	         "assoc"    the Association gives it with a medal or a tier (Association.GIFTS)
	         "auction"  the grand auction's equipment lot (Assets.GEAR_LOTS)
	         "arc"      an island arc won for the first time (Games/BitLeveling/IslandArcs), or made from its material
]]

local More = {}

More.SLOTS = {
	{ id = "cape", kind = "cape", name = "Cape", icon = "badge.wing" },
	{ id = "feet", kind = "feet", name = "Boots", icon = "stat.agility" },
}
More.VISUAL = { cape = { "back" }, feet = {} }
More.SLOT_LINE = { cape = "Worn from the shoulders.", feet = "Worn on the feet." }

local function regalia(id: string, name: string, class: string, color: { number }, desc: string, t2: any, t3: any, t5: any, pieces: { any }): any
	return { id = id, name = name, theme = "regalia", class = class, grade = 5, rarity = "epic", color = color, desc = desc, tiers = { [2] = t2, [3] = t3, [5] = t5 }, pieces = pieces }
end

More.SETS = {
	regalia("warbringer", "Warbringer's Regalia", "fighter", { 170, 40, 40 }, "Red and iron, made for the Hunter who goes through the door first.",
		{ wear = { strength = 6 } }, { maxHealth = 30, heads = 2 }, { live = { dmg = 0.08 }, toughness = 0.95 }, {
			{ "head", "Warbringer's Helm", { "str", "hp" }, "An open-faced helm with a red crest." },
			{ "hands", "Warbringer's Gauntlets", { "str", "crit" }, "Plated to the elbow. The knuckles are scarred." },
			{ "waist", "Warbringer's War Belt", { "vit", "str" }, "A wide belt with a ring for every Gate cleared." },
			{ "cape", "Warbringer's Battle Cape", { "str", "hp", "critDmg" }, "A heavy red cape, cut short so it never catches a blade.", nil, "acc_warlord_cape" },
			{ "feet", "Warbringer's Greaves", { "agi", "hp" }, "Iron-shod. You hear them coming." },
		}),
	regalia("archmage", "Archmage's Vestments", "mage", { 60, 60, 160 }, "Midnight cloth sewn with silver thread that moves when you cast.",
		{ wear = { intelligence = 6 } }, { mana = 30, manaRegen = 0.1 }, { live = { dmg = 0.08 }, heads = 3 }, {
			{ "head", "Archmage's Pointed Hood", { "int", "mana" }, "The point is traditional. The lining is practical." },
			{ "hands", "Archmage's Rune Gloves", { "int", "crit" }, "A different rune on every fingertip." },
			{ "waist", "Archmage's Component Sash", { "mp", "regen" }, "Twelve small pockets, each for one thing." },
			{ "cape", "Archmage's Star Cape", { "int", "mana", "regen" }, "The stars on it are tonight's stars.", nil, "acc_starcloak" },
			{ "feet", "Archmage's Soft Boots", { "agi", "mp" }, "Quiet on a library floor." },
		}),
	regalia("nightrunner", "Nightrunner's Kit", "assassin", { 50, 40, 70 }, "Black on black. Nothing on it shines, and nothing on it rattles.",
		{ wear = { agility = 6 } }, { heads = 4 }, { live = { dmg = 0.06, crit = 0.05 } }, {
			{ "head", "Nightrunner's Cowl", { "agi", "lck" }, "A close hood that leaves the ears free." },
			{ "hands", "Nightrunner's Grip Gloves", { "agi", "crit" }, "Thin enough to feel a lock's pins." },
			{ "waist", "Nightrunner's Blade Belt", { "agi", "critDmg" }, "Six sheaths and no buckle." },
			{ "cape", "Nightrunner's Shroud", { "agi", "critDmg", "lck" }, "A short dark cape that breaks up your outline.", nil, "acc_shade_shroud" },
			{ "feet", "Nightrunner's Soft Soles", { "agi", "crit" }, "Split at the toe. Silent on tile." },
		}),
	regalia("marshal", "Bulwark Marshal's Plate", "tanker", { 60, 80, 130 }, "Navy and steel. It was made to be stood behind.",
		{ wear = { vitality = 6 } }, { toughness = 0.94 }, { maxHealth = 60, toughness = 0.94 }, {
			{ "head", "Marshal's Great Helm", { "vit", "guard" }, "A slit for the eyes and a plume so the line can see you." },
			{ "hands", "Marshal's Shield-Hand Gauntlets", { "vit", "hp" }, "The left one is twice as thick." },
			{ "waist", "Marshal's Faulds", { "hp", "guard" }, "Steel plates over the hips." },
			{ "cape", "Marshal's Storm Cape", { "hp", "vit", "guard" }, "Navy, lined with gold. It has never touched the ground.", nil, "acc_commander_cape" },
			{ "feet", "Marshal's Sabatons", { "vit", "hp" }, "Planted. They don't slide." },
		}),
	regalia("skyhunter", "Skyhunter's Gear", "ranger", { 70, 110, 70 }, "Greens and grays that vanish against any tree line.",
		{ wear = { agility = 4, luck = 3 } }, { heads = 4 }, { live = { dmg = 0.07, crit = 0.04 } }, {
			{ "head", "Skyhunter's Feathered Cap", { "agi", "crit" }, "One long feather, for the wind." },
			{ "hands", "Skyhunter's Draw Gloves", { "agi", "critDmg" }, "Three fingers on the string hand." },
			{ "waist", "Skyhunter's Quiver Belt", { "agi", "lck" }, "Rides low so the draw is clean." },
			{ "cape", "Skyhunter's Feather Cloak", { "agi", "crit", "lck" }, "Every feather was found, never taken.", nil, "acc_feather_cloak" },
			{ "feet", "Skyhunter's Trail Boots", { "agi", "hp" }, "Soft soles for moss and rooftops." },
		}),
	regalia("dawnmender_raiment", "Dawnmender's Raiment", "healer", { 240, 220, 170 }, "White and gold. People stop running when they see it.",
		{ wear = { willpower = 6 } }, { mana = 30, maxHealth = 20 }, { manaRegen = 0.2, toughness = 0.95 }, {
			{ "head", "Dawnmender's Circlet", { "mp", "mana" }, "A thin gold band, warm to the touch." },
			{ "hands", "Dawnmender's Mending Gloves", { "mp", "regen" }, "White. They somehow stay white." },
			{ "waist", "Dawnmender's Satchel Belt", { "vit", "mp" }, "Bandages on the left, tonics on the right." },
			{ "cape", "Dawnmender's Dawn Cape", { "mp", "regen", "hp" }, "White outside, sunrise gold inside.", nil, "acc_dawn_cape" },
			{ "feet", "Dawnmender's Sandals", { "vit", "mp" }, "Made for long days on hard floors." },
		}),
	{ id = "gate_runner", name = "Gate Runner's Kit", theme = "more", class = "any", grade = 2, rarity = "uncommon", color = { 90, 140, 200 },
		desc = "What couriers wear to carry crystals out of a Gate before it closes.",
		tiers = { [2] = { wear = { agility = 3 } }, [3] = { heads = 2, live = { fortune = 0.1 } } },
		pieces = {
			{ "cape", "Gate Runner's Short Cape", { "agi", "lck" }, "Waist length, bright blue, easy to spot.", nil, "acc_raid_cape" },
			{ "feet", "Gate Runner's Sprint Shoes", { "agi", "hp" }, "Light, with a grip like a gecko." },
			{ "waist", "Gate Runner's Crystal Pouch", { "lck", "vit" }, "Padded, so nothing clinks." },
		} },
	{ id = "collection_crew", name = "Collection Crew Workwear", theme = "more", class = "any", grade = 3, rarity = "rare", color = { 230, 160, 60 },
		desc = "Orange, tough and covered in pockets. The crews who clear a Gate after the Hunters swear by it.",
		tiers = { [2] = { wear = { vitality = 4 } }, [3] = { live = { fortune = 0.15 }, maxHealth = 15 } },
		pieces = {
			{ "head", "Crew Hard Hat", { "vit", "hp" }, "With a lamp, and your name in marker." },
			{ "hands", "Crew Work Gloves", { "str", "vit" }, "Crystal edges don't cut through these." },
			{ "feet", "Crew Steel-Toe Boots", { "vit", "hp" }, "Something heavy always falls. These don't mind." },
		} },
	{ id = "stormchaser", name = "Stormchaser's Traveling Set", theme = "more", class = "any", grade = 4, rarity = "rare", color = { 110, 120, 150 },
		desc = "For Hunters who follow Gate storms from city to city.",
		tiers = { [2] = { wear = { agility = 4, luck = 2 } }, [3] = { toughness = 0.95, heads = 2 } },
		pieces = {
			{ "cape", "Stormchaser's Oilskin Cape", { "hp", "rLightning" }, "Rain runs straight off it.", nil, "acc_wanderer_cloak" },
			{ "feet", "Stormchaser's Road Boots", { "agi", "vit" }, "Re-soled eleven times." },
			{ "ring", "Stormchaser's Compass Ring", { "lck", "agi" }, "The needle points at the nearest Gate." },
		} },
	{ id = "open_gate", name = "Panoply of the Open Gate", theme = "more", class = "any", grade = 6, rarity = "legendary", color = { 255, 214, 130 },
		desc = "Made for the handful of Hunters a whole country knows by name.",
		tiers = { [2] = { wear = { strength = 5, intelligence = 5, agility = 5 } }, [3] = { maxHealth = 60, mana = 40 }, [5] = { live = { dmg = 0.1 }, toughness = 0.92, heads = 4 } },
		pieces = {
			{ "head", "Crown-Helm of the Open Gate", { "vit", "hp", "guard" }, "Half crown, half helm." },
			{ "neck", "Gatekey Amulet", { "int", "mana", "regen" }, "A key that fits no lock anyone has found." },
			{ "cape", "Cape of the Open Gate", { "str", "agi", "hp" }, "Gold on white. The lining shows a Gate, standing open.", nil, "acc_warlord_cape" },
			{ "feet", "Boots of Seven Bridges", { "agi", "vit", "hp" }, "They have walked every bridge that froze, and none that fell." },
			{ "ring", "Ring of the First Permit", { "lck", "cha", "crit" }, "Stamped with the number 0001." },
		} },
}

More.PIECES = {
	-- ── capes ──
	{ "rookie_rain_cape", "Rookie's Rain Cape", "cape", 1, "common", "any", { "vit", "hp" }, "Gray, waterproof, and a size too big.", nil, "drop", "acc_raid_cape" },
	{ "courier_cape", "Courier's Short Cape", "cape", 2, "common", "any", { "agi", "vit" }, "Short enough to run in.", nil, "drop", "acc_raid_cape" },
	{ "duelist_half_cape", "Duelist's Red Half-Cape", "cape", 3, "rare", "fighter", { "str", "crit" }, "Over one shoulder, out of the sword arm's way.", "duelist", "drop", "acc_duelist_half_cape" },
	{ "field_officer_cape", "Field Officer's Cape", "cape", 3, "rare", "any", { "cha", "vit", "hp" }, "The Association's gray, with a silver clasp. Given, never sold.", nil, "assoc", "acc_raid_cape" },
	{ "wanderer_hood_cloak", "Wanderer's Hooded Cloak", "cape", 4, "rare", "any", { "hp", "lck" }, "A deep hood and a hem stained by four countries.", nil, "drop", "acc_wanderer_cloak" },
	{ "observatory_starcloak", "Starcloak of the Observatory", "cape", 5, "epic", "mage", { "int", "mana", "critDmg" }, "Woven where the mages watch the sky Gates.", nil, "craft", "acc_starcloak" },
	{ "quiet_hour_shroud", "Shroud of the Quiet Hour", "cape", 5, "epic", "assassin", { "agi", "crit", "lck" }, "It is hard to look straight at.", nil, "drop", "acc_shade_shroud" },
	{ "warlord_crimson_cape", "Warlord's Crimson Cape", "cape", 6, "legendary", "fighter", { "str", "hp", "critDmg" }, "Three layers of red, each from a different war.", "berserker", "auction", "acc_warlord_cape" },
	{ "honour_guard_cape", "Honor Guard's Cape", "cape", 6, "epic", "any", { "vit", "hp", "guard" }, "Worn by the Hunters who stand beside the Chairwoman.", nil, "assoc", "acc_commander_cape" },
	-- (the island arcs': Games/BitLeveling/IslandArcs; the look ids are the art side's to change)
	{ "glasswing_mantle", "Glasswing Mantle", "cape", 6, "legendary", "any", { "agi", "crit", "hp" }, "Four panes of hive glass that fold like cloth. Worn by Hunters who were under Saltwind's mountain.", nil, "arc", "acc_feather_cloak" },
	{ "tern_whistle", "Captain Ros's Whistle", "neck", 4, "rare", "any", { "vit", "hp" }, "On a cord. Blow it once, and the Tern turns round for you.", nil, "arc", "acc_cord_choker" },
	{ "keeper_lantern", "The Keeper's Lantern", "waist", 5, "epic", "any", { "vit", "hp", "lck" }, "It hung in the lighthouse on Saltwind's cape for forty years. It still burns.", nil, "arc", "acc_wisp_lantern" },
	{ "glass_feather", "Glass Feather", "ear", 5, "epic", "any", { "agi", "crit" }, "A splinter of a wing that opened over Saltwind, worn behind the ear.", nil, "arc", "acc_hawk_feather" },
	{ "deep_pearl_cord", "Granny Oh's Pearl", "neck", 4, "rare", "any", { "vit", "rFire" }, "Brought up from nineteen meters on one breath. Jeju's divers don't sell the first one.", nil, "arc", "acc_deep_pearl" },
	{ "tangerine_sprig", "Picker's Leaf", "ear", 5, "epic", "any", { "vit", "lck", "rFire" }, "From the oldest tree on Jeju. The pickers wear one, so they can find each other in the ash.", nil, "arc", "acc_windleaf" },
	{ "stone_cuff", "Mason Ko's Cuff", "wrists", 5, "epic", "any", { "str", "vit", "rFire" }, "Black stone from the crater stair, cut to fit your wrist in one evening. It is always a little warm.", nil, "arc", "acc_titan_grip" },
	{ "little_tern", "Tern's Ring", "ring", 6, "legendary", "any", { "agi", "crit", "hp" }, "Blue enamel from the wheel of Captain Ros's boat. A small white tern goes where it goes, and sits on your shoulder.", nil, "arc", "acc_apprentice_ring" },
	{ "little_grandfather", "Pebble Ring", "ring", 6, "legendary", "any", { "vit", "guard", "rFire" }, "A warm black pebble from Jeju's crater. Put it on, and a knee-high stone grandfather gets up and walks after you.", nil, "arc", "acc_mountain_ring" },
	{ "kettle_pup", "Lid Ring", "ring", 6, "legendary", "any", { "vit", "critDmg", "rFire" }, "The smallest lid on Kettlehorn. Put it on, and somebody small, warm and round trots after you and taps.", nil, "arc", "acc_mountain_ring" },
	{ "mandarin_cloak", "Mandarin Dawn Cloak", "cape", 6, "legendary", "any", { "vit", "hp", "rFire" }, "Dyed with tangerine peel by the women of a Jeju village, for the ones who climbed.", nil, "arc", "acc_dawn_cape" },
	-- ── boots ──
	{ "rookie_trail_boots", "Rookie's Trail Boots", "feet", 1, "common", "any", { "agi", "vit" }, "Already scuffed when you got them.", nil, "drop" },
	{ "courier_runners", "Courier's Runners", "feet", 2, "uncommon", "any", { "agi", "lck" }, "Bright laces, so you can find your own pair.", nil, "drop" },
	{ "ironshod_boots", "Ironshod Boots", "feet", 3, "uncommon", "tanker", { "vit", "hp" }, "Nobody pushes you back in these.", nil, "craft" },
	{ "softstep_shoes", "Softstep Shoes", "feet", 3, "rare", "assassin", { "agi", "crit" }, "Felt soles. Cats look up, and that is all.", nil, "drop" },
	{ "windwalker_boots", "Windwalker Boots", "feet", 4, "rare", "ranger", { "agi", "critDmg" }, "Light as the name says.", nil, "drop" },
	{ "scholar_slippers", "Scholar's Rune Slippers", "feet", 4, "rare", "mage", { "int", "regen" }, "A warming rune in each heel.", nil, "craft" },
	{ "stormstride_greaves", "Stormstride Greaves", "feet", 5, "epic", "fighter", { "str", "agi", "hp" }, "Each step leaves a small spark.", nil, "drop" },
	{ "pilgrim_sandals", "Pilgrim's Sandals", "feet", 5, "epic", "healer", { "mp", "vit", "regen" }, "They have walked to every shelter in the country.", nil, "drop" },
	{ "skybridge_boots", "Skybridge Boots", "feet", 6, "legendary", "any", { "agi", "lck", "crit" }, "Made from the cable of a bridge that held.", nil, "auction" },
	-- ── rings, amulets, belts, gloves, helms ──
	{ "refiner_band", "Refiner's Band", "ring", 2, "uncommon", "any", { "int", "lck" }, "A ring of fused crystal dust.", nil, "craft" },
	{ "broker_signet", "Exchange Broker's Signet", "ring", 3, "rare", "any", { "lck", "cha" }, "The crystal exchange's own seal.", nil, "assoc" },
	{ "third_strike_ring", "Ring of the Third Strike", "ring", 4, "epic", "assassin", { "crit", "agi" }, "It tightens just before the right moment.", nil, "drop" },
	{ "sovereign_seal_ring", "Sovereign's Seal Ring", "ring", 6, "legendary", "any", { "cha", "lck", "critDmg" }, "Older than the Gates. Nobody knows whose seal it is.", nil, "auction" },
	{ "inspector_whistle", "Inspector's Whistle", "neck", 3, "uncommon", "any", { "vit", "cha" }, "One blast and every Hunter at the cordon turns round.", nil, "assoc" },
	{ "crystal_core_amulet", "Crystal-Core Amulet", "neck", 4, "rare", "any", { "mana", "int" }, "A whole B-grade crystal, humming on a chain.", nil, "craft" },
	{ "long_night_amulet", "Amulet of the Long Night", "neck", 5, "epic", "any", { "hp", "guard" }, "Given out the morning after the power came back.", nil, "drop" },
	{ "smith_tool_belt", "Smith's Tool Belt", "waist", 3, "rare", "any", { "str", "vit" }, "Tongs, a hammer and a rag, always in the same loops.", nil, "craft" },
	{ "raid_captain_sash", "Raid Captain's Sash", "waist", 5, "epic", "any", { "cha", "str", "hp" }, "The color tells a raid who to follow.", nil, "drop" },
	{ "forge_hand_gloves", "Forge-Hand Gloves", "hands", 2, "uncommon", "any", { "str", "rFire" }, "Thick leather, scorched black at the fingers.", nil, "craft" },
	{ "gate_reader_gloves", "Gate-Reader's Gloves", "hands", 4, "rare", "any", { "int", "lck" }, "The Association's readers feel a Gate through these.", nil, "assoc" },
	{ "crew_lamp_cap", "Collection Team Lamp Cap", "head", 1, "common", "any", { "vit", "lck" }, "A cap with a clip-on lamp.", nil, "drop" },
	{ "clear_sight_circlet", "Circlet of Clear Sight", "head", 4, "rare", "mage", { "int", "crit" }, "A cut crystal over the brow.", nil, "craft" },
	{ "last_line_helm", "Helm of the Last Line", "head", 5, "epic", "tanker", { "vit", "guard", "hp" }, "Dented once. Never again.", nil, "drop" },
}

return More
