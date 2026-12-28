--[[
	THINGS TO WEAR FROM THE GATES (BitLeveling, ORIGINAL items): data only, read by Hunter/Wearables (the pieces
	and their sets), Hunter/Accessories (the looks) and server/HunterLive/GearActs (what a set does in a fight).

	Each piece has a look nobody else has: its own model (tools/blender/garb/p_more*.py, the second pack in
	Hunter/GarbPack: "x_" and its name) in its own colours.

		SETS     five pieces each: bonuses at 2 and 3, and at 5 something you SEE in a fight (`act`, ACTS)
		PIECES   one by one. The small companions do something of their own too (`act`)
		LOOKS    [name] = { spot, paint, cap?, both?, side?, shoes? }
		             spot   where it sits (Hunter/Accessories.SPOTS); pack: carried on the back, also over a cape;
		                    ankle: at the end of the leg, over the shoes
		             paint  its colour slots: "#rrggbb", ~m metal, ~g lit, ~c seen through
		             cap    "lid": a hat, over the short cut made to show under one; "helm": all the hair is in it
		             side   "L" on the left arm or leg only, "R" on the right (else both)
		             shoes  what shows under it (Hunter/Looks SHOES)
		themes   the kinds of Gate that have it far more often (server/HunterLive/Themes); it's also in the
		         ordinary drops of its grade, and the Jeweller may have it (never a Legendary)
]]

local More = {}

-- WHAT THEY DO. text: one %s for the share, `v` (of the wearer's own blow). every: seconds between two
More.ACTS = {
	hive = { name = "Hive", v = 0.9, every = 3, text = "Bees fly out at whoever strikes you: %s of a blow, once every three seconds" },
	night_post = { name = "Night Post", v = 0.7, count = 5, text = "Every fifth blow is posted on: a paper bird takes %s of it to another enemy" },
	storm = { name = "Small Storm", v = 0.55, every = 4, text = "A storm stands over you in a fight. Every four seconds its lightning strikes what you're striking: %s of a blow" },
	-- the companions
	peck = { name = "Peck", v = 0.4, every = 6, text = "Every six seconds in a fight it flies out and pecks what you're striking: %s of a blow" },
	snail = { name = "No Hurry", v = 0.15, every = 1, text = "Stand still in a fight and it goes for a walk round you. Its trail slows enemies by %s" },
}
function More.actText(id: any): string?
	local a = More.ACTS[id]
	if not a then return nil end
	return a.name .. ": " .. string.format(a.text, string.format("%d%%", math.floor(a.v * 100 + 0.5)))
end

local function set(id: string, name: string, grade: number, rarity: string, class: string, color: { number }, themes: { string }, act: string, desc: string, t2: any, t3: any, pieces: { any }): any
	-- (a piece's sixth: its look. The fifth, a build it suits, is left out)
	for _, p in pieces do
		p[6], p[5] = "acc_" .. p[5], p[7]
	end
	return { id = id, name = name, theme = "place", themes = themes, class = class, grade = grade, rarity = rarity, color = color, desc = desc, tiers = { [2] = t2, [3] = t3, [5] = { act = act } }, pieces = pieces }
end

More.SETS = {
	set("beekeeper", "The Beekeeper's Sunday", 2, "uncommon", "any", { 236, 182, 70 }, { "hive", "orchard", "grove", "burrows" }, "hive",
		"Somebody kept bees where that Gate opened. The bees stayed on.",
		{ wear = { vitality = 2, luck = 2 } }, { maxHealth = 14, manaRegen = 0.06 }, {
			{ "head", "Beekeeper's Veiled Hat", { "vit", "hp" }, "You can see out. They can't get in. One has.", "x_bee_hat" },
			{ "hands", "Beekeeper's Long Gloves", { "str", "vit" }, "Honey to the elbows, and none of it on you.", "x_bee_gloves" },
			{ "waist", "Beekeeper's Smoker", { "mp", "hp" }, "Two puffs and everyone calms down. It works on Hunters too.", "x_smoker" },
			{ "back", "The Travelling Hive", { "vit", "lck", "hp" }, "Forty thousand of them, and they all know your name.", "x_hive_box" },
			{ "neck", "Jar of the Good Honey", { "hp", "regen" }, "Not for sale. Not for sharing. Well, a spoonful.", "x_honey_jar" },
		}),
	set("night_post", "The Night Post", 3, "rare", "any", { 70, 100, 190 }, { "papergarden", "subway", "mirror", "street", "library" }, "night_post",
		"Letters still have to get there, whatever has opened in the middle of the road.",
		{ wear = { agility = 3, luck = 2 } }, { heads = 2, live = { speed = 0.04 } }, {
			{ "head", "Night Carrier's Cap", { "agi", "lck" }, "The badge is a letter with wings. The wings are not only for show.", "x_post_cap" },
			{ "back", "Night Carrier's Letter Bag", { "agi", "crit" }, "It has never once been empty in the morning.", "x_letter_bag" },
			{ "waist", "Night Carrier's Post Horn", { "cha", "agi" }, "One long note: open the gate. Two: open it faster.", "x_post_horn" },
			{ "wrists", "Night Carrier's Date Cuff", { "crit", "agi" }, "Every letter gets today's date. So does everything that stands in the way.", "x_stamp_cuff" },
			{ "feet", "Night Carrier's Paper Wings", { "agi", "hp" }, "Folded out of the letters that had no address.", "x_post_boots" },
		}),
	set("stormglass", "Stormglass", 5, "epic", "any", { 120, 190, 230 }, { "stormpeak", "skyisle", "observatory", "roost" }, "storm",
		"The weather station came down with the mountain. Its weather didn't.",
		{ wear = { intelligence = 4, strength = 4, agility = 4 } }, { heads = 3, resistLive = { lightning = 0.15 } }, {
			{ "head", "Weathervane Crown", { "int", "agi", "crit" }, "It points at whatever is about to go wrong.", "x_vane_crown" },
			{ "neck", "Barometer of the Bad Day", { "hp", "int" }, "The hand has been stuck on STORMY since the first Gate.", "x_barometer" },
			{ "hands", "Lightning-Rod Gloves", { "str", "int", "critDmg" }, "What comes in at the top goes out at the end. Point the end.", "x_rod_gloves" },
			{ "back", "A Cloud of Your Own", { "int", "mana", "critDmg" }, "It rained on one person for a year. Then you waved at it.", "x_rain_cloud" },
			{ "feet", "Storm-Chaser's Galoshes", { "vit", "agi", "hp" }, "Rubber soles. You'll be glad of them.", "x_galoshes" },
		}),
}

-- { id, name, slot, grade, rarity, class, mix, desc, from, look, { themes }, act? }
More.PIECES = {
	-- ── E ──
	{ "paper_crown", "Yesterday's Crown", "head", 1, "common", "any", { "cha", "lck" }, "Yesterday's paper, folded twice. The front page is about you, a little.", "drop", "x_paper_crown", { "papergarden", "library" } },
	{ "leaf_mask", "One Big Leaf", "face", 1, "common", "ranger", { "agi", "lck" }, "Two holes and a stalk. It fools more monsters than you would think.", "drop", "x_leaf_mask", { "grove", "jungle", "bamboo", "thornmaze" } },
	{ "cherry_pair", "Two Cherries, Twice", "ear", 1, "common", "healer", { "mp", "hp" }, "Hung over the hair at each side. They have been fresh since spring.", "drop", "x_cherries", { "orchard", "grove" } },
	{ "hawser_wrist", "Ship's Rope Cuff", "wrists", 1, "common", "tanker", { "vit", "hp" }, "The knot is the only one you know, and it has held a boat.", "drop", "x_rope_wrist", { "wreck", "drowned" } },
	{ "cook_belt", "The Camp Cook's Belt", "waist", 1, "uncommon", "any", { "vit", "hp" }, "A pan, a ladle and a string of garlic. Nothing gets near you hungry.", "drop", "x_cook_belt", { "pantry", "warcamp" } },
	{ "string_mittens", "Mittens on a String", "hands", 1, "common", "mage", { "int", "mana" }, "The string goes up one sleeve and down the other. Spells come out warm.", "drop", "x_mittens", { "ice", "snowfield", "crevasse" } },
	-- ── D ──
	{ "festival_kite", "The Kite That Came Down", "back", 2, "uncommon", "ranger", { "agi", "crit" }, "It went up over the river and came down in a Gate. It still pulls a little when there's wind.", "drop", "x_kite", { "skyisle", "funfair", "ridge" } },
	{ "patient_snail", "A Snail With Somewhere to Be", "back", 2, "rare", "tanker", { "vit", "guard" }, "It got on at your shoulder and hasn't said where it's getting off.", "drop", "x_snail", { "bog", "grove", "lilypond", "mushroom" }, "snail" },
	{ "bell_anklets", "Six Small Bells", "feet", 2, "uncommon", "assassin", { "agi", "lck" }, "An assassin with bells on. That's how sure of yourself you are.", "drop", "x_bell_anklets", { "opera", "funfair", "market" } },
	{ "house_ring", "A Ring With a Light On", "ring", 2, "uncommon", "healer", { "mp", "hp" }, "Somebody's home. They wave in the evenings.", "drop", "x_ring_house", { "toybox", "market" } },
	-- ── C ──
	{ "wind_up_bird", "The Wind-Up Bird", "back", 3, "rare", "ranger", { "agi", "crit" }, "Nine turns of the key and it sings. Ten and it bites.", "drop", "x_tin_bird", { "clockwork", "toybox", "hourglass" }, "peck" },
	{ "every_key", "Every Key But One", "waist", 3, "rare", "assassin", { "agi", "critDmg" }, "Forty-one doors open to these. You have met the forty-second.", "craft", "x_key_ring", { "manor", "citadel" } },
	-- ── B ──
	{ "candle_crown", "The Candle Crown", "head", 4, "rare", "healer", { "mp", "regen", "hp" }, "Nine flames. They lean toward whoever is hurt.", "drop", "x_candle_crown", { "cathedral", "choir", "sanctum" } },
	-- ── A ──
	{ "spring_antlers", "Crown of the Late Spring", "head", 5, "epic", "any", { "vit", "hp", "lck" }, "Living wood. It flowers when you win and drops a leaf when you don't.", "drop", "x_antler_crown", { "grove", "orchard", "thornmaze", "roots" } },
	{ "lamp_moth_wings", "Wings of the Lamp Moth", "back", 5, "epic", "assassin", { "agi", "crit", "critDmg" }, "It came to your window every night for a year. Then it left you these.", "drop", "x_moth_wings", { "lichtower", "luggage", "cavern" } },
	-- ── S ──
	{ "half_moon_mask", "The Other Half of the Moon", "face", 6, "legendary", "assassin", { "agi", "crit", "critDmg" }, "The half you can see is up there. This is the half you can't.", "drop", "x_moon_mask", { "observatory", "eclipse", "dyingstar" } },
	{ "small_sky_belt", "Belt of the Small Sky", "waist", 6, "legendary", "mage", { "int", "mana", "critDmg" }, "Five worlds on a wire. The second one has lights at night.", "auction", "x_star_belt", { "observatory", "dyingstar", "starfall" } },
}

local STRAW, INK, GOLD, STEEL, COPPER, HIDE, BONE = "#dcb878", "#2a2b34", "gold~m", "steel~m", "#c8794a~m", "#8a5f3d", "#ece3cf"
More.LOOKS = {
	x_bee_hat = { spot = "head", cap = "lid", color = { 220, 184, 120 }, glow = { 255, 200, 80 }, paint = { straw = STRAW, band = "#7a4b2c", net = "#f4f0e2~c", honey = "#f5b73a", dark = INK } },
	x_bee_gloves = { spot = "gloves", color = { 240, 226, 190 }, paint = { main = "#efe3c2", band = "#7a4b2c", honey = "#f2ad34" } },
	x_smoker = { spot = "hip", color = { 160, 166, 176 }, paint = { tin = "#aab2be~m", band = COPPER, leather = "#6d4630", smoke = "#dfe4ea~c" } },
	x_hive_box = { spot = "pack", color = { 226, 186, 120 }, paint = { wood = "#e9c98c", band = "#b98549", dark = INK, roof = "#5b7fa6", leather = HIDE, honey = "#f5b73a", net = "#f4f0e2~c" } },
	x_honey_jar = { spot = "neck", color = { 240, 170, 50 }, glow = { 255, 190, 70 }, paint = { leather = HIDE, honey = "#f2a72e", roof = "#c65b4a", label = "paper" } },
	x_post_cap = { spot = "head", cap = "lid", color = { 52, 74, 140 }, paint = { main = "#3a5096", band = "#22305e", gold = GOLD, dark = INK, white = "paper" } },
	x_letter_bag = { spot = "pack", color = { 130, 86, 56 }, paint = { leather = "#8a5a3a", main = "#3f58a4", gold = GOLD, wax = "#c23b3b", white = "paper" } },
	x_post_horn = { spot = "hip", color = { 214, 164, 84 }, paint = { brass = "#dba84e~m", cord = "#c23b3b" } },
	x_stamp_cuff = { spot = "wrist", side = "L", color = { 58, 80, 150 }, paint = { main = "#3a5096", gold = GOLD, white = "paper", dark = INK, wax = "#c23b3b", blue = "#3d7fc4" } },
	x_post_boots = { spot = "ankle", shoes = "boots", color = { 240, 232, 218 }, paint = { main = "#3a5096", gold = GOLD, white = "paper", wax = "#c23b3b" } },
	x_vane_crown = { spot = "head", color = { 200, 121, 74 }, glow = { 150, 220, 255 }, paint = { copper = COPPER, steel = STEEL, glow = "#9fe0ff~g" } },
	x_barometer = { spot = "neck", color = { 200, 121, 74 }, glow = { 150, 220, 255 }, paint = { copper = COPPER, white = "paper", dark = INK, red = "#d8403c", glow = "#9fe0ff~g" } },
	x_rain_cloud = { spot = "float", color = { 150, 164, 186 }, glow = { 255, 226, 110 }, paint = { cloud = "#a9b6cb", glow = "#ffe27a~g", rain = "#7cc4f4" } },
	x_rod_gloves = { spot = "gloves", color = { 60, 70, 92 }, glow = { 150, 220, 255 }, paint = { main = "#414c66", copper = COPPER, steel = STEEL, glow = "#9fe0ff~g" } },
	x_galoshes = { spot = "ankle", shoes = "sneakers", color = { 244, 196, 60 }, paint = { main = "#f2c03a", band = "#2f6fae", dark = INK } },
	x_paper_crown = { spot = "head", color = { 236, 230, 214 }, paint = { paper = "#eee7d6", ink = "#5b5f6b" } },
	x_leaf_mask = { spot = "face", color = { 96, 170, 84 }, paint = { main = "#66b04f", vein = "#3c7a3a" } },
	x_cherries = { spot = "ear", color = { 206, 44, 60 }, paint = { stem = "#6d8a3c", main = "#d1304a", white = "#ffd9dd", leaf = "#5da34a" } },
	x_rope_wrist = { spot = "wrist", side = "L", color = { 206, 176, 122 }, paint = { main = "#cfae78", band = "#a8442f" } },
	x_cook_belt = { spot = "waist", color = { 120, 82, 54 }, paint = { leather = "#7d5338", steel = STEEL, dark = "#33353e", white = "#f1ebdd", straw = STRAW } },
	x_mittens = { spot = "gloves", color = { 200, 70, 74 }, paint = { main = "#c9474d", band = "#efe6da", white = "#efe6da" } },
	x_kite = { spot = "pack", color = { 226, 74, 70 }, paint = { main = "#e04f4a", white = "#f6efe0", wood = "#a97b4d", gold = "#f3c04c" } },
	x_snail = { spot = "shoulder", color = { 214, 150, 96 }, paint = { main = "#c9bd86", shell = "#c97b46", dark = INK } },
	x_tin_bird = { spot = "shoulder", color = { 206, 152, 74 }, paint = { main = "#c98f45~m", gold = "#f0cf7c~m", dark = INK, steel = STEEL } },
	x_candle_crown = { spot = "head", color = { 232, 184, 92 }, glow = { 255, 206, 110 }, paint = { gold = GOLD, white = "#f7efdd", flame = "#ffc860~g" } },
	x_key_ring = { spot = "hip", color = { 156, 162, 174 }, paint = { steel = STEEL, leather = HIDE, gold = GOLD, copper = COPPER } },
	x_bell_anklets = { spot = "ankle", shoes = "tabi", color = { 240, 200, 100 }, paint = { cord = "#b8324a", main = GOLD, dark = INK } },
	x_ring_house = { spot = "hand", color = { 206, 210, 220 }, glow = { 255, 214, 120 }, paint = { main = "silver~m", wall = BONE, roof = "#c65b4a", glow = "#ffd777~g", door = "#6d4630" } },
	x_moon_mask = { spot = "face", color = { 226, 230, 244 }, glow = { 190, 210, 255 }, paint = { main = "#e4e8f4", glow = "#a9c4ff~g", dim = "#b3bad0", band = "#2a2f52" } },
	x_antler_crown = { spot = "head", color = { 130, 92, 62 }, glow = { 255, 190, 214 }, paint = { main = "#8a6242", bloom = "#ffc3d8", gold = "#ffd55e", leaf = "#74b558" } },
	x_moth_wings = { spot = "pack", color = { 190, 160, 120 }, glow = { 255, 190, 90 }, paint = { main = "#c9ae84", edge = "#5a3f33", glow = "#ffb84d~g", fur = "#efe0c4" } },
	x_star_belt = { spot = "waist", color = { 40, 48, 100 }, glow = { 190, 220, 255 }, paint = { main = "#2b3370", gold = GOLD, red = "#d9604a", blue = "#4d9ae8", sand = "#e6c078", green = "#6cc48a", white = "#eef2fa", glow = "#bfe0ff~g" } },
}

return More
