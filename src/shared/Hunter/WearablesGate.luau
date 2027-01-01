--[[
	THINGS TO WEAR FROM THE GATES (BitLeveling, ORIGINAL items): data only, read by Hunter/Wearables (the pieces
	and their sets), Hunter/Accessories (the looks) and server/HunterLive/GateGear (what a set does in a fight).

	Each piece has a look nobody else has: its own model (tools/blender/garb/p_more*.py, the second pack in
	Hunter/GarbPack: "x_" and its name) in its own colours.

		SETS     five pieces each: bonuses at 2 and 3, and at 5 something you SEE in a fight (`act`, ACTS)
		PIECES   one by one. The small companions do something of their own too (`act`)
		BODY     sets for shoulders, arms, chest and legs (at A also what floats behind), rows as in Hunter/BodyGear,
		         which reads them in and holds them to its own limits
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
-- (who: a companion that goes and does it itself, by its look; el: what its blow is made of)
More.ACTS = {
	hive = { name = "Hive", v = 0.9, every = 3, text = "Bees fly out at whoever strikes you: %s of a blow, once every three seconds" },
	night_post = { name = "Night Post", v = 0.7, count = 5, text = "Every fifth blow is posted on: a paper bird takes %s of it to another enemy" },
	storm = { name = "Small Storm", v = 0.55, every = 4, text = "A storm stands over you in a fight. Every four seconds its lightning strikes what you're striking: %s of a blow" },
	diver = { name = "Last Air", v = 1.1, every = 45, text = "Below a third of your Health a bubble of air closes round you for four seconds: six tenths of every blow stay outside. Then it bursts for %s of a blow. Once in 45 seconds" },
	garden = { name = "It Took Root", v = 0.012, every = 9, text = "Heal somebody and a garden comes up round them for six seconds. It heals whoever stands in it %s of their Health each second, and enemies wade" },
	puppet = { name = "The Understudy", v = 1.2, every = 8, text = "Dash in a fight and a puppet stands where you were. Monsters turn on it. Then its strings are cut: %s of a blow round it. Once in eight seconds" },
	forge = { name = "Ten to the Dozen", v = 1.1, count = 10, text = "Every tenth blow rings like an anvil: sparks fly in a circle round you, %s of a blow each" },
	winter = { name = "Stand Still", v = 1.3, count = 8, text = "Every eighth blow freezes what it lands on: %s of a blow, and it can't move for a moment" },
	tap = { name = "Tap, Tap, Tap... Tap", v = 0.3, count = 12, beats = 4, text = "Every twelfth blow is answered from below: four beats in the floor round what you hit, and black glass jumps up at each. %s of a blow to all of them, every beat" },
	stars = { name = "Seven of Them", v = 0.5, count = 7, text = "Each critical blow lights a star over you. When all seven are lit they fall on what's near you, %s of a blow each" },
	-- the companions
	peck = { name = "Peck", v = 0.4, every = 6, who = "x_tin_bird", el = "wind", text = "Every six seconds in a fight it flies out and pecks what you're striking: %s of a blow" },
	snail = { name = "No Hurry", v = 0.15, every = 1, text = "Stand still in a fight and it goes for a walk round you. Its trail slows enemies by %s" },
	hop = { name = "Hop", v = 0.35, every = 7, who = "x_frog", el = "water", text = "Every seven seconds in a fight it hops onto what you're striking and back: %s of a blow" },
	swoop = { name = "Swoop", v = 0.65, every = 6, who = "x_owl", el = "wind", text = "Every six seconds in a fight it swoops on what you're striking: %s of a blow" },
	dart = { name = "Hot Feet", v = 0.8, every = 6, who = "x_ember_newt", el = "fire", text = "Every six seconds in a fight it darts across what you're striking, burning: %s of a blow" },
}
function More.actText(id: any): string?
	local a = More.ACTS[id]
	if not a then return nil end
	-- (a small share keeps its decimal: 1.2%)
	return a.name .. ": " .. string.format(a.text, if a.v < 0.03 then string.format("%.1f%%", a.v * 100) else string.format("%d%%", math.floor(a.v * 100 + 0.5)))
end

-- (from: nobody finds it in a Gate; "arc": an island gives it, or it is made of what the island gives)
local function set(id: string, name: string, grade: number, rarity: string, class: string, color: { number }, themes: { string }, act: string, desc: string, t2: any, t3: any, pieces: { any }): any
	-- (a piece's sixth: its look. The fifth, a build it suits, is left out)
	for _, p in pieces do
		p[6], p[5] = "acc_" .. p[5], p[7]
	end
	return { id = id, name = name, theme = "place", themes = themes, class = class, grade = grade, rarity = rarity, color = color, desc = desc, tiers = { [2] = t2, [3] = t3, [5] = { act = act } }, pieces = pieces }
end
local function from(where: string, s: any): any
	s.from = where
	return s
end

More.SETS = {
	-- (Kettlehorn, the third island: made at the Forge of the black glass it gives; Games/BitLeveling/KettlehornArc)
	from("arc", set("lowharbor", "Lowharbor Black Glass", 6, "legendary", "any", { 200, 112, 62 }, {}, "tap",
		"The last shift of Lowharbor went down to the pumps in copper and leather. This is that, after three hundred years in the sea and one morning in the lava.",
		{ wear = { vitality = 6 }, maxHealth = 40 }, { live = { dmg = 0.07 }, toughness = 0.94 }, {
			{ "head", "The Drummer's Crest", { "vit", "hp", "crit" }, "A door hinge, bent into a crown. The glass grew on it by itself, tallest in front.", "x_glass_crest" },
			{ "hands", "Black Glass Gloves", { "str", "critDmg", "hp" }, "Diver's leather. Whatever splashed on it has cooled down since. Mostly.", "x_glass_gloves" },
			{ "waist", "Pump Keeper's Belt", { "vit", "guard", "hp" }, "A valve wheel, a wrench, and a jar with a little lava in it. It likes the jar.", "x_tap_belt" },
			{ "cape", "The Cinder Mantle", { "str", "hp", "rFire" }, "Felt, burned black at the hem and never put out. Kettlehorn gave it to the ones who stayed to the end.", "x_cinder_mantle" },
			{ "feet", "Crust Walkers", { "agi", "vit", "rFire" }, "Wide soles, for ground that breaks at the second step. Step light. Step once.", "x_crust_boots" },
		})),
	set("beekeeper", "The Beekeeper's Sunday", 2, "uncommon", "any", { 236, 182, 70 }, { "hive", "orchard", "grove", "burrows" }, "hive",
		"Somebody kept bees where that Gate opened. The bees stayed on.",
		{ wear = { vitality = 2, luck = 2 } }, { maxHealth = 14, manaRegen = 0.06 }, {
			{ "head", "Beekeeper's Veiled Hat", { "vit", "hp" }, "You can see out. They can't get in. One has.", "x_bee_hat" },
			{ "hands", "Beekeeper's Long Gloves", { "str", "vit" }, "Honey to the elbows, and none of it on you.", "x_bee_gloves" },
			{ "waist", "Beekeeper's Smoker", { "mp", "hp" }, "Two puffs and everyone calms down. It works on Hunters too.", "x_smoker" },
			{ "back", "The Traveling Hive", { "vit", "lck", "hp" }, "Forty thousand of them, and they all know your name.", "x_hive_box" },
			{ "neck", "Jar of the Good Honey", { "hp", "regen" }, "Not for sale. Not for sharing. Well, a spoonful.", "x_honey_jar" },
		}),
	set("night_post", "The Night Post", 3, "rare", "any", { 70, 100, 190 }, { "papergarden", "subway", "mirror", "street", "library" }, "night_post",
		"Letters still have to get there, whatever has opened in the middle of the road.",
		{ wear = { agility = 3, luck = 2 } }, { heads = 2, live = { speed = 0.04 } }, {
			{ "head", "Night Carrier's Cap", { "agi", "lck" }, "The badge is a letter with wings. They are not only for show.", "x_post_cap" },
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
	set("old_diver", "The Old Diver", 3, "rare", "tanker", { 214, 140, 80 }, { "drowned", "wreck", "lilypond" }, "diver",
		"He went down on a Tuesday and walked out of a Gate in the spring. He said the suit did most of it.",
		{ wear = { vitality = 4 } }, { maxHealth = 22, toughness = 0.96 }, {
			{ "head", "The Old Diver's Helmet", { "vit", "hp" }, "Three windows. Something has looked in at every one of them.", "x_dive_helm" },
			{ "back", "Two Bottles of Good Air", { "hp", "vit", "regen" }, "Mountain air, the label says. He never said which mountain.", "x_air_tanks" },
			{ "hands", "Clamped Canvas Gloves", { "str", "vit" }, "They let nothing in. Not water, not cold, not second thoughts.", "x_dive_gloves" },
			{ "feet", "Boots That Stay Down", { "vit", "guard" }, "Nine kilos each. You don't get pushed about in these.", "x_lead_boots" },
			{ "neck", "Twenty-Eight Pound Heart", { "vit", "hp" }, "To hold you at the bottom. It works on dry land as well.", "x_lead_heart" },
		}),
	set("somebodys_garden", "Somebody's Garden", 4, "rare", "healer", { 120, 190, 100 }, { "orchard", "papergarden", "grove", "lilypond" }, "garden",
		"There was a gate in the wall, a small green one, and behind it somebody had been gardening for years.",
		{ wear = { willpower = 5 } }, { mana = 18, manaRegen = 0.12 }, {
			{ "head", "Hat With Nine Flowers", { "mp", "regen" }, "It was only a pot when you put it on.", "x_flower_pot" },
			{ "back", "The Climbing Rose", { "mp", "hp", "regen" }, "It has got as far as the top. It's looking at the tree.", "x_rose_trellis" },
			{ "hands", "Good Gardening Gloves", { "mp", "vit" }, "Earth up to the wrist. That's how you know they're good.", "x_garden_gloves" },
			{ "waist", "The Small Watering Can", { "mana", "regen" }, "Never quite empty. You've stopped asking.", "x_watering_can" },
			{ "wrists", "Ivy, Three Times Round", { "mp", "hp" }, "You stood still too long once. You rather like it.", "x_ivy_wrist" },
		}),
	set("last_shift", "The Last Shift", 4, "rare", "fighter", { 226, 116, 50 }, { "caldera", "lavatube", "obsidian", "quarry", "clockwork" }, "forge",
		"The works closed forty years ago. Nobody told the night shift.",
		{ wear = { strength = 5 } }, { maxHealth = 18, resistLive = { fire = 0.15 } }, {
			{ "face", "The Welder's Shield", { "str", "vit" }, "One slot to see through. You only ever need to see one thing.", "x_weld_visor" },
			{ "hands", "Gloves Burnt at the Ends", { "str", "critDmg" }, "They still glow when you've been at it a while.", "x_tong_gloves" },
			{ "waist", "The Night Shift's Apron", { "vit", "str", "hp" }, "Every scorch has a story. The big one is the best.", "x_smith_apron" },
			{ "wrists", "A Very Small Anvil", { "str", "guard" }, "For work that can't wait till you get back.", "x_anvil_cuff" },
			{ "back", "Coals, Carried", { "str", "critDmg", "hp" }, "They never went out, so why would you?", "x_coal_basket" },
		}),
	set("strings_attached", "Strings Attached", 5, "epic", "assassin", { 190, 50, 74 }, { "opera", "toybox", "funfair", "mirror" }, "puppet",
		"The show had to go on. Nobody could find the players, so the puppets did it.",
		{ wear = { agility = 6 } }, { heads = 4, live = { speed = 0.05 } }, {
			{ "face", "The Smile on a Hinge", { "agi", "critDmg" }, "It says your lines a little before you do.", "x_puppet_face" },
			{ "hands", "Five Strings Each", { "agi", "crit" }, "Pull the first and something waves. Don't pull the fifth.", "x_string_gloves" },
			{ "back", "The Smallest Theater", { "agi", "crit", "critDmg" }, "The curtain is up. Somebody small is taking a bow, and it's for you.", "x_small_theatre" },
			{ "neck", "The Player's Ruff", { "cha", "agi" }, "A hundred folds, and you have to iron every one.", "x_stage_ruff" },
			{ "feet", "Shoes That Curl at the End", { "agi", "lck" }, "The bell only rings when you want it to.", "x_curl_shoes" },
		}),
	set("long_winter", "The Long Winter", 6, "legendary", "any", { 160, 216, 250 }, { "ice", "snowfield", "crevasse" }, "winter",
		"One year it didn't stop. Whoever was out in it walked home wearing it.",
		{ wear = { strength = 5, intelligence = 5, agility = 5, vitality = 5 } }, { maxHealth = 40, resistLive = { frost = 0.25 }, toughness = 0.96 }, {
			{ "head", "Crown of the Long Winter", { "str", "int", "agi", "critDmg" }, "Nobody made it. It came down on the coldest night, and it fitted.", "x_ice_crown" },
			{ "back", "The Wave That Stopped", { "vit", "hp", "critDmg" }, "It broke over you and froze there. It's still a little surprised.", "x_frozen_wave" },
			{ "neck", "A Whole Winter in a Glass", { "int", "mana", "hp" }, "One house, two trees. The light is on. It has just begun to snow.", "x_snow_globe" },
			{ "hands", "Hands of Clear Ice", { "str", "agi", "crit" }, "They don't feel the cold. They are the cold.", "x_ice_claws" },
			{ "feet", "Skates for Any Floor", { "agi", "vit", "hp" }, "Stone, sand, stairs. It's all ice if you're quick.", "x_ice_skates" },
		}),
	set("lost_constellation", "The Lost Constellation", 6, "legendary", "mage", { 110, 130, 240 }, { "observatory", "starfall", "celestial", "dyingstar" }, "stars",
		"There used to be one more group of stars. They're all here.",
		{ wear = { intelligence = 9 } }, { mana = 45, heads = 4, live = { cool = 0.04 } }, {
			{ "head", "The Hat Cut From the Night", { "int", "mana", "critDmg" }, "If you turn it inside out it's morning.", "x_night_hat" },
			{ "back", "The Brass Heavens", { "int", "crit", "critDmg" }, "Seven worlds, three rings, one sun. Mind the doorways.", "x_orrery" },
			{ "ring", "A Ring With a Ring", { "int", "mana" }, "The small planet turns, if you leave it alone.", "x_ringed_ring" },
			{ "waist", "The Chart With a Corner Missing", { "int", "lck" }, "Somebody tore it off so nobody would go looking.", "x_star_chart" },
			{ "ear", "A String of Falling Stars", { "crit", "int" }, "The last one hasn't landed yet.", "x_falling_stars" },
		}),
}

-- { id, name, slot, grade, rarity, class, mix, desc, from, look, { themes }, act? }
More.PIECES = {
	-- (what Kettlehorn's people hand you: KettlehornStory)
	{ "kettle_pebble", "Old Pell's Warm Pebble", "neck", 4, "rare", "any", { "vit", "rFire" }, "Born this morning, he says, and still warm. It has one crack, and somebody's awake in there.", "arc", "x_kettle_pebble" },
	{ "drummer_band", "Lowharbor Door Band", "wrists", 5, "epic", "any", { "str", "vit", "rFire" }, "Copper off a door that stood in the sea three hundred years. Four small drums are cut in it. Two are lit.", "arc", "x_drummer_band" },
	{ "two_spoons", "Juno's Two Spoons", "waist", 5, "epic", "any", { "lck", "vit", "hp" }, "One's for soup, really. The other one woke a mountain once.", "arc", "x_two_spoons" },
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
	{ "good_bucket", "The Good Bucket", "head", 1, "common", "tanker", { "vit", "guard" }, "Two holes to see through. It's still the good one: the other one leaks.", "drop", "x_bucket", { "burrows", "quarry", "warcamp" } },
	{ "oven_gloves", "Oven Gloves", "hands", 1, "common", "healer", { "mp", "hp" }, "Hot soup, hot stones, hot tempers. You can hold any of them.", "drop", "x_oven_gloves", { "pantry", "giant" } },
	{ "clothes_pegs", "Three Clothes-Pegs", "ear", 1, "common", "ranger", { "agi", "lck" }, "They keep your hair out of your eyes, and one of them can whistle.", "drop", "x_pegs", { "street", "luggage" } },
	{ "odd_socks", "The Lucky Socks", "feet", 1, "common", "ranger", { "agi", "lck" }, "You've not lost once in these. You've also not washed them.", "drop", "x_socks", { "toybox", "street" } },
	{ "reed_pipes", "Five Reeds and a String", "neck", 1, "common", "healer", { "mp", "regen" }, "Blow across the top. The long one makes slimes sit down.", "drop", "x_reed_pipes", { "bog", "lilypond", "bamboo" } },
	{ "sleepy_frog", "A Frog, Mostly Asleep", "back", 2, "rare", "healer", { "mp", "hp" }, "It opens one eye for a fight and both for lunch.", "drop", "x_frog", { "bog", "lilypond", "slime" }, "hop" },
	{ "three_lenses", "The Mender's Three Lenses", "face", 2, "uncommon", "mage", { "int", "crit" }, "The first makes things big. The second shows the mana. Leave the third alone.", "drop", "x_lenses", { "clockwork", "library", "nightschool" } },
	{ "bamboo_guard", "Split Bamboo Guards", "wrists", 2, "uncommon", "ranger", { "agi", "guard" }, "Light, green and tied by somebody who knew how.", "drop", "x_bamboo_wrist", { "bamboo", "lilypond" } },
	{ "net_floats", "The Net That Got Away", "waist", 2, "uncommon", "ranger", { "agi", "hp" }, "Four floats and one fish. The fish isn't a real one. Probably.", "drop", "x_floats", { "wreck", "drowned", "saltflat" } },
	{ "hip_teapot", "Tea for Two, Anywhere", "waist", 2, "uncommon", "healer", { "mp", "regen" }, "Nobody has ever been attacked during the second cup.", "drop", "x_teapot", { "pantry", "manor", "papergarden" } },
	{ "statue_feet", "The Statue's Own Sandals", "feet", 2, "uncommon", "tanker", { "vit", "hp" }, "The rest of the statue said you could have them.", "drop", "x_stone_feet", { "colosseum", "citadel", "sanctum" } },
	{ "night_nurse_lamp", "The Night Nurse's Lamp", "back", 3, "rare", "healer", { "mp", "hp", "regen" }, "It hangs over you on its pole, and everyone knows where to come.", "drop", "x_lamp_pole", { "manor", "nightschool", "sanctum" } },
	{ "ear_trumpets", "Two Ear Trumpets", "ear", 3, "uncommon", "ranger", { "agi", "crit" }, "You heard that. You heard the one before it as well.", "drop", "x_ear_trumpets", { "opera", "choir", "cavern" } },
	{ "curtain_cape", "The Curtain, Rail and All", "cape", 3, "uncommon", "assassin", { "agi", "critDmg" }, "You were hiding behind it. Then you had to leave quickly.", "drop", "x_curtain_cape", { "opera", "manor" } },
	{ "spare_arms", "Two Spare Arms", "back", 3, "rare", "fighter", { "str", "hp" }, "From the tailor's dummy. One of them never stops waving.", "drop", "x_spare_arms", { "mirror", "market", "luggage" } },
	{ "night_owl", "The Owl That Stayed Up", "back", 4, "epic", "ranger", { "agi", "crit", "critDmg" }, "It has turned its head right round to see who you brought.", "drop", "x_owl", { "library", "roost", "grove" }, "swoop" },
	{ "the_rook", "The Rook", "head", 4, "rare", "tanker", { "vit", "guard", "hp" }, "It only moves in straight lines. That has always been enough.", "drop", "x_rook_helm", { "bastion", "citadel", "library" } },
	{ "hare_feet", "The Moon Hare's Feet", "feet", 4, "rare", "ranger", { "agi", "crit" }, "Big, soft and gone. He has another pair.", "drop", "x_hare_feet", { "burrows", "snowfield", "ridge" } },
	{ "fountain_drops", "Two Drops of the Fountain", "ear", 4, "rare", "healer", { "mp", "mana", "regen" }, "They have been about to fall for three hundred years.", "drop", "x_fountain_drops", { "sanctum", "glasswood", "lilypond" } },
	{ "north_ring", "The Ring That Points Home", "ring", 4, "rare", "ranger", { "agi", "lck", "crit" }, "North is that way. So is dinner.", "drop", "x_ring_compass", { "wreck", "ridge", "kingsroad" } },
	{ "ember_newt", "The Newt From the Hearth", "back", 5, "epic", "mage", { "int", "critDmg", "mana" }, "It lived in the fire until you came. Now it lives in your collar.", "drop", "x_ember_newt", { "caldera", "lavatube", "manor" }, "dart" },
	{ "swan_collar", "The Swan Asleep", "cape", 5, "epic", "healer", { "mp", "hp", "regen" }, "Her neck round yours, her wings down your back. Don't wake her.", "drop", "x_swan", { "lilypond", "sanctum", "opera" } },
	{ "clock_hands", "The Hands of the Clock", "wrists", 5, "epic", "assassin", { "agi", "crit", "critDmg" }, "The short one is for the hour. The long one is for them.", "drop", "x_clock_wrist", { "clockwork", "hourglass" } },
	{ "dragonfly_wings", "Four Wings of a Dragonfly", "back", 5, "epic", "ranger", { "agi", "crit", "hp" }, "You can read through them, and the news is that you're leaving.", "drop", "x_dragonfly", { "lilypond", "bog", "glasswood" } },
	{ "door_on_your_back", "The Door on Your Back", "back", 6, "legendary", "tanker", { "vit", "guard", "hp" }, "Oak, brass, one light behind it. It's only locked from the other side.", "drop", "x_door", { "manor", "citadel", "upturned" } },
	{ "fallen_stones", "Two Fallen Stones", "hands", 6, "legendary", "fighter", { "str", "critDmg", "hp" }, "They fell for a million years and landed on your hands.", "drop", "x_star_stones", { "starfall", "obsidian", "dyingstar" } },
	{ "open_lily", "The Lily That Wouldn't Close", "wrists", 6, "legendary", "healer", { "mp", "mana", "regen" }, "It opened the first time you saved somebody. It has been open since.", "drop", "x_lily_wrist", { "sanctum", "lilypond", "celestial" } },
	{ "hawks_hood", "The Hawk's Own Hood", "head", 6, "legendary", "ranger", { "agi", "crit", "critDmg" }, "From up there everything holds still.", "drop", "x_hawk_hood", { "roost", "skyisle", "worldspine" } },
}

-- BODY GEAR (Hunter/BodyGear, whose rows and numbers these are): four pieces a set, a model each, for the classes
-- its own sets left out at a grade
More.BODY = {
	{ "first_lesson", "The First Lesson", "Stronger skills, for somebody still learning them.", 2, "uncommon", "mage", { "int", "mp" }, "skill", { 74, 116, 110 }, { 240, 244, 236 }, "Sit down. Open at page one. Try not to set it on fire.", { "nightschool", "library", "clockwork" }, nil, {
		{ "shoulders", "Two Piles of Schoolbooks", "x_school_pads", "skill", "The apple is for the teacher. The teacher is late." },
		{ "arms", "The Ruler That Folds", "x_school_band", "mana", "It measures anything, as long as it's shorter than an arm." },
		{ "chest", "The Sum That Is Right", "x_school_rig", "skill", "Somebody drew a ring round it. You've never rubbed it out." },
		{ "legs", "Three Sharp Pencils", "x_school_leg", "regen", "In case the first two are wrong." },
	} },
	{ "parade_that_didnt_stop", "The Parade That Didn't Stop", "Hits harder, in time with the drum.", 2, "uncommon", "fighter", { "str", "agi" }, "dmg", { 196, 54, 48 }, { 255, 206, 96 }, "It turned left at the Gate and nobody told the band.", { "funfair", "toybox", "colosseum" }, nil, {
		{ "shoulders", "Two Small Drums", "x_band_pads", "dmg", "They answer each other when you run." },
		{ "arms", "One Cymbal", "x_band_cymbal", "hp", "The other one is still out there." },
		{ "chest", "The Big Drum", "x_band_drum", "dmg", "You don't have to hit it. They will." },
		{ "legs", "The Bugle", "x_band_horn", "speed", "It knows two tunes: hurry, and lunch." },
	} },
	{ "slow_and_certain", "Slow and Certain", "More Health and less damage taken.", 3, "rare", "tanker", { "vit", "mp" }, "hp", { 122, 138, 70 }, { 240, 220, 150 }, "It won once. It's still walking home from that.", { "lilypond", "grove", "saltflat" }, nil, {
		{ "shoulders", "Two Tortoises", "x_tortoise_pads", "guard", "The left one is asleep. So is the right one." },
		{ "arms", "Twelve Plates and Some Grass", "x_tortoise_band", "hp", "He eats the grass when he thinks you're busy." },
		{ "chest", "The Under Side", "x_tortoise_rig", "hp", "Nobody has ever got to it. There isn't a scratch." },
		{ "legs", "A Leg That Has Time", "x_tortoise_leg", "guard", "One step. Then, after some thought, another one." },
	} },
	{ "coopers_barrel", "The Cooper's Barrel", "Less damage taken, for whoever stands in front.", 2, "uncommon", "tanker", { "vit", "str" }, "guard", { 168, 112, 62 }, { 255, 186, 84 }, "A cask rolled down the cellar stairs. One of you had to stop it.", { "pantry", "wreck", "warcamp" }, nil, {
		{ "shoulders", "Two Halves of a Cask", "x_cooper_pads", "guard", "Oak, iron and a cork. They still smell of apples." },
		{ "arms", "A Cask With No Ends", "x_cooper_band", "hp", "The smallest barrel ever made. He was told it was useless." },
		{ "chest", "The Lid", "x_cooper_rig", "guard", "His mark is burned in the middle. It means: this side up." },
		{ "legs", "The Keg That Drips", "x_cooper_keg", "hp", "One drop a minute. You stopped hearing it on the second day." },
	} },
	{ "early_bakery", "The Early Bakery", "Stronger heals and a little more Health.", 3, "rare", "healer", { "mp", "vit" }, "heal", { 206, 142, 72 }, { 255, 222, 160 }, "Open from four in the morning, in any weather, behind any wall.", { "pantry", "giant", "manor" }, nil, {
		{ "shoulders", "Two Round Loaves", "x_loaf_pads", "hp", "Warm on the shoulders. Don't let the party see the left one." },
		{ "arms", "The Plait", "x_plait_band", "heal", "Three strands: one for you, one for them, one for luck." },
		{ "chest", "The Baker's Bib", "x_baker_rig", "heal", "A pin for the dough, a pretzel for bravery." },
		{ "legs", "Flour, One Sack", "x_flour_sack", "regen", "A pinch in the air shows you who's standing there." },
	} },
	{ "magpies_share", "The Magpie's Share", "Surer crits and light fingers.", 3, "rare", "assassin", { "agi", "lck" }, "crit", { 34, 38, 52 }, { 110, 180, 255 }, "None of it was stolen. All of it was lying about, shining.", { "roost", "grove", "market" }, { execute = 0.03 }, {
		{ "shoulders", "The Magpie's Wings", "x_magpie_pads", "crit", "One for sorrow. You're wearing two." },
		{ "arms", "Rings Nobody Missed", "x_magpie_band", "fortune", "And one key that somebody did." },
		{ "chest", "All That Shone", "x_magpie_rig", "critMult", "A watch, a spoon, a bell, an earring. It chimes when you hide." },
		{ "legs", "A Nest With No Eggs", "x_magpie_nest", "speed", "Three things in it. None of them will hatch." },
	} },
	{ "bulls_yoke", "The Bull's Yoke", "More damage with a weapon in your hand.", 4, "rare", "fighter", { "str", "vit" }, "dmg", { 104, 60, 42 }, { 255, 196, 86 }, "He pulled the plow for a year. Then he pulled the barn.", { "colosseum", "warcamp", "burrows" }, { execute = 0.04 }, {
		{ "shoulders", "A Horn on Either Side", "x_bull_pads", "dmg", "Doors are the first thing you'll have to learn again." },
		{ "arms", "The Ring Nobody Led Him By", "x_bull_band", "critMult", "Three people tried. It's in very good condition." },
		{ "chest", "The Yoke and the Bell", "x_bull_yoke", "dmg", "The bell is so they know where you are. It never helped them." },
		{ "legs", "Split Hoofs", "x_bull_hoof", "hp", "One stamp, and the floor thinks about it." },
	} },
	{ "octopus_that_stayed", "The Octopus That Stayed", "Stronger skills that come back a little sooner.", 4, "rare", "mage", { "int", "mp" }, "skill", { 178, 74, 104 }, { 128, 104, 255 }, "Eight arms, three hearts, and it chose your shoulder.", { "drowned", "library", "wreck" }, { cool = 0.006 }, {
		{ "shoulders", "One on Each Shoulder", "x_octopus_pads", "skill", "The left one gives advice. The right one gives better advice." },
		{ "arms", "A Long Arm Round Yours", "x_octopus_band", "mana", "It turned the page before you'd finished. It was right to." },
		{ "chest", "The Ink Bottle", "x_octopus_rig", "skill", "It's bigger inside. Somebody waves." },
		{ "legs", "The Shell It Moved Out Of", "x_octopus_shell", "regen", "Hold it to your ear: somebody is still unpacking." },
	} },
	{ "desert_in_flower", "Desert in Flower", "Surer crits from far away.", 4, "rare", "ranger", { "agi", "str" }, "crit", { 92, 142, 84 }, { 255, 120, 160 }, "It rains there once in nine years. You were there.", { "hourglass", "saltflat", "sunkencity" }, { execute = 0.04 }, {
		{ "shoulders", "A Cactus on Each Shoulder", "x_cactus_pads", "crit", "Nobody claps you on the back any more. It's peaceful." },
		{ "arms", "The Thorn That Flowered", "x_cactus_band", "dmg", "It had every reason not to." },
		{ "chest", "The Long Walk's Gourd", "x_cactus_rig", "crit", "Half full. You've decided." },
		{ "legs", "One Small Cactus", "x_cactus_pot", "speed", "He's called Neighbor. He likes to see where you're going." },
	} },
	{ "lanterns_on_the_water", "Lanterns on the Water", "The strongest heals of the A-rank sets, and MP to keep going.", 5, "epic", "healer", { "mp", "int" }, "heal", { 244, 170, 190 }, { 255, 206, 120 }, "One for everybody who came home. There are a great many.", { "lilypond", "drowned", "sanctum" }, nil, {
		{ "shoulders", "Two Lit Lotuses", "x_lantern_pads", "heal", "They stay upright, whatever you do underneath." },
		{ "arms", "The Ribbon From the Pier", "x_lantern_band", "regen", "Wet since the day it was tied. The bell is for fog." },
		{ "chest", "A Paper Boat, Lit", "x_lantern_rig", "heal", "It has crossed bigger water than this." },
		{ "legs", "The Lantern You Kept", "x_lantern_leg", "hp", "You were meant to let go of it." },
		{ "aura", "The Ones That Followed", "x_lantern_aura", "regen", "Seven of them turned round and came after you." },
	} },
	{ "seven_years", "Seven Years", "The surest crits of the A-rank sets.", 5, "epic", "assassin", { "agi", "lck" }, "crit", { 150, 170, 200 }, { 214, 240, 255 }, "A broken mirror is seven years of bad luck. It doesn't say whose.", { "mirror", "manor", "rift" }, { execute = 0.06 }, {
		{ "shoulders", "Two Corners of the Frame", "x_mirror_pads", "crit", "Seen from the side there are four of you, and none of them blink." },
		{ "arms", "Fourteen Small Reflections", "x_mirror_band", "critMult", "The ninth one waves a little late." },
		{ "chest", "The Looking-Glass", "x_mirror_rig", "crit", "One piece is missing. It will be on their mind." },
		{ "legs", "Three Long Splinters", "x_mirror_leg", "haste", "Wrapped at one end. That's your end." },
		{ "aura", "One Piece a Year", "x_mirror_aura", "critMult", "They hang where the mirror was, and wait it out." },
	} },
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
	x_dive_helm = { spot = "head", cap = "helm", color = { 206, 126, 74 }, glow = { 150, 220, 240 }, paint = { copper = "#c67a48~m", brass = "#dcb05c~m", glass = "#bfe6f2~c", hose = "#39424e" } },
	x_air_tanks = { spot = "pack", color = { 226, 170, 60 }, paint = { main = "#e6b03e", white = "#f3efe2", brass = "#dcb05c~m", red = "#c9403a", leather = "#4a3a30", hose = "#39424e" } },
	x_dive_gloves = { spot = "gloves", color = { 190, 160, 116 }, paint = { main = "#7b5a40", canvas = "#cdb68c", brass = "#dcb05c~m", copper = "#c67a48~m" } },
	x_lead_boots = { spot = "ankle", shoes = "boots", color = { 120, 128, 140 }, paint = { leather = "#6d4a34", canvas = "#cdb68c", brass = "#dcb05c~m", lead = "#7c8592~m" } },
	x_lead_heart = { spot = "neck", color = { 124, 133, 146 }, paint = { lead = "#7c8592~m", brass = "#dcb05c~m", copper = "#c67a48~m", hose = "#39424e" } },
	x_flower_pot = { spot = "head", cap = "lid", color = { 200, 110, 70 }, paint = { clay = "#cf7448", earth = "#5a4032", leaf = "#6aa84c", bloom = "#ff8fa6", bloom2 = "#fff2c8", gold = "#f4bd3e", wood = "#e8d3a6" } },
	x_rose_trellis = { spot = "pack", color = { 206, 66, 96 }, paint = { wood = "#ece2cc", leaf = "#5a9a48", bloom = "#d8405f", bloom2 = "#ff9fae", cord = "#8a6a48" } },
	x_garden_gloves = { spot = "gloves", color = { 110, 164, 92 }, paint = { main = "#74ab62", cloth = "#f0ead8", earth = "#6b4d3a", bloom = "#ff8fa6", wood = "#a8743f", steel = STEEL, cord = "#d8b57a" } },
	x_watering_can = { spot = "hip", color = { 106, 150, 176 }, paint = { main = "#6f9fb8~m", band = "#dcb05c~m", gold = "#f4c545", drop = "#8fd4f7~c", cord = "#8a6a48" } },
	x_ivy_wrist = { spot = "wrist", side = "L", color = { 92, 156, 84 }, paint = { stem = "#6f5a3c", leaf = "#5fa152", bloom = "#fdf4ff", gold = "#f4c545" } },
	x_puppet_face = { spot = "face", color = { 226, 184, 140 }, paint = { wood = "#e2b88c", blush = "#e07a68", red = "#c4344a", gold = GOLD, dark = "#5a3426" } },
	x_string_gloves = { spot = "gloves", color = { 60, 44, 62 }, paint = { main = "#3b3144", red = "#c4344a", gold = GOLD, wood = "#c2925c", string = "#f3eee2" } },
	x_small_theatre = { spot = "pack", color = { 196, 48, 70 }, paint = { dark = "#3a2536", gold = "#e4b352~m", red = "#c4344a", wood = "#e2b88c", blue = "#4d73c8", string = "#f3eee2" } },
	x_stage_ruff = { spot = "neck", color = { 246, 242, 232 }, paint = { white = "#f7f3e8", gold = GOLD, red = "#c4344a" } },
	x_curl_shoes = { spot = "ankle", shoes = "tabi", color = { 90, 60, 130 }, paint = { main = "#6a4a9a", dark = INK, gold = "#f0c65c~m", red = "#c4344a" } },
	x_weld_visor = { spot = "face", color = { 66, 70, 80 }, glow = { 255, 176, 80 }, paint = { main = "#4a505c~m", steel = STEEL, glow = "#ffb14a~g", burn = "#2b2a2e", leather = HIDE } },
	x_tong_gloves = { spot = "gloves", color = { 150, 96, 58 }, glow = { 255, 140, 60 }, paint = { leather = "#a5673c", burn = "#3a2c28", glow = "#ff8a3c~g", steel = STEEL } },
	x_smith_apron = { spot = "waist", color = { 140, 90, 56 }, paint = { leather = "#95603a", burn = "#33272a", steel = STEEL, wood = "#c2925c" } },
	x_anvil_cuff = { spot = "wrist", side = "R", color = { 96, 102, 114 }, glow = { 255, 140, 60 }, paint = { leather = HIDE, main = "#59606c~m", steel = STEEL, glow = "#ff9a44~g" } },
	x_coal_basket = { spot = "pack", color = { 80, 82, 92 }, glow = { 255, 120, 40 }, paint = { main = "#5a5f6a~m", burn = "#2f2b30", glow = "#ff8534~g", leather = HIDE } },
	x_ice_crown = { spot = "head", color = { 170, 220, 250 }, glow = { 190, 236, 255 }, paint = { ice = "#a8dcf6", glow = "#dff6ff~g", snow = "#f6fbff" } },
	x_frozen_wave = { spot = "pack", color = { 120, 190, 236 }, glow = { 190, 236, 255 }, paint = { ice = "#7fc4ee", glow = "#d2f1ff~g", snow = "#f6fbff" } },
	x_snow_globe = { spot = "neck", color = { 200, 226, 244 }, glow = { 255, 220, 130 }, paint = { silver = "silver~m", wood = "#7a4c34", snow = "#f6fbff", glass = "#cfeaf8~c", red = "#c4483f", green = "#3f8a5a", glow = "#ffd777~g" } },
	x_ice_claws = { spot = "gloves", color = { 150, 212, 246 }, glow = { 190, 236, 255 }, paint = { ice = "#93d2f4", glow = "#dff6ff~g", snow = "#f6fbff" } },
	x_ice_skates = { spot = "ankle", shoes = "boots", color = { 240, 246, 252 }, paint = { main = "#eef4fb", fur = "#ffffff", silver = "silver~m", blue = "#4f9fe0" } },
	x_night_hat = { spot = "head", cap = "lid", color = { 44, 52, 120 }, glow = { 255, 240, 180 }, paint = { main = "#2e3780", gold = GOLD, star = "#fff0b0~g" } },
	x_orrery = { spot = "pack", color = { 222, 176, 90 }, glow = { 255, 220, 120 }, paint = { gold = GOLD, glow = "#ffdf80~g", red = "#d9604a", blue = "#4d9ae8", sand = "#e6c078", green = "#6cc48a", white = "#eef2fa" } },
	x_ringed_ring = { spot = "hand", color = { 224, 184, 120 }, glow = { 190, 220, 255 }, paint = { gold = GOLD, main = "#e0a65c", sand = "#f3d79c", glow = "#bfe0ff~g", white = "#eef2fa" } },
	x_star_chart = { spot = "hip", color = { 60, 66, 130 }, glow = { 255, 240, 180 }, paint = { leather = "#3a4590", gold = GOLD, paper = "paper", ink = "#39447e", star = "#e0a020" } },
	x_falling_stars = { spot = "ear", color = { 250, 232, 170 }, glow = { 255, 240, 180 }, paint = { gold = GOLD, star = "#fff0b0~g" } },
	x_star_belt = { spot = "waist", color = { 40, 48, 100 }, glow = { 190, 220, 255 }, paint = { main = "#2b3370", gold = GOLD, red = "#d9604a", blue = "#4d9ae8", sand = "#e6c078", green = "#6cc48a", white = "#eef2fa", glow = "#bfe0ff~g" } },
	x_bucket = { spot = "head", cap = "helm", color = { 160, 170, 182 }, paint = { main = "#a9b3bf~m", band = "#7c8592~m", dark = INK, wood = "#b98549", rust = "#b0663e" } },
	x_oven_gloves = { spot = "gloves", color = { 236, 150, 120 }, paint = { main = "#ee9a7c", band = "#fff1dc", heart = "#d0404e" } },
	x_pegs = { spot = "ear", color = { 226, 184, 130 }, paint = { wood = "#e4bd86", steel = STEEL, red = "#d8524a", blue = "#4d9ae8" } },
	x_socks = { spot = "ankle", shoes = "sneakers", color = { 240, 120, 90 }, paint = { a = "#ee6a4c", b = "#fbe6b8", c = "#3f8fb0" } },
	x_reed_pipes = { spot = "neck", color = { 200, 180, 100 }, paint = { main = "#cdb45e", tip = "#8f9b48", cord = "#b0503c", dark = "#4a3a2a" } },
	x_frog = { spot = "shoulder", color = { 110, 180, 80 }, paint = { main = "#78bb52", belly = "#e8ecb4", dark = INK, eye = "#f6c84a" } },
	x_lenses = { spot = "face", color = { 200, 150, 90 }, glow = { 150, 220, 255 }, paint = { brass = "#d8a558~m", leather = "#6d4630", glass = "#bfe6f2~c", red = "#f08a7a~c", green = "#9be0a0~c" } },
	x_bamboo_wrist = { spot = "wrist", color = { 150, 184, 92 }, paint = { main = "#9bbb5a", node = "#6f8f3e", cord = "#a8442f" } },
	x_floats = { spot = "hip", color = { 220, 80, 60 }, paint = { net = "#9a8a62", red = "#d8482f", white = "#f3efe2", fish = "#7fb4c8", dark = INK, cork = "#c69a64" } },
	x_teapot = { spot = "hip", color = { 110, 150, 200 }, paint = { main = "#f0f0ea", blue = "#3f72b4", gold = GOLD, tea = "#b8743a", steam = "#e8eef4~c", cord = "#8a6a48" } },
	x_stone_feet = { spot = "ankle", shoes = "sandals", color = { 176, 172, 164 }, paint = { stone = "#b7b2a7", dark = "#8b867d", moss = "#7d9a4e", gold = GOLD } },
	x_lamp_pole = { spot = "pack", color = { 226, 190, 110 }, glow = { 255, 214, 120 }, paint = { wood = "#8a5f3d", iron = "#4b505c~m", glow = "#ffd777~g", glass = "#fff2cf~c", leather = HIDE, cloth = "#f2ede0", red = "#c9403a" } },
	x_ear_trumpets = { spot = "ear", color = { 214, 164, 84 }, paint = { brass = "#dba84e~m", dark = "#6a4a26" } },
	x_curtain_cape = { spot = "back", color = { 170, 40, 60 }, paint = { cloth = "#ad2f45", fold = "#8a2238", brass = "#dcb05c~m", gold = "#f0cf7c" } },
	x_spare_arms = { spot = "pack", color = { 226, 190, 150 }, paint = { wood = "#e6c49a", joint = "#a8743f", steel = STEEL, leather = HIDE } },
	x_owl = { spot = "shoulder", color = { 150, 110, 76 }, paint = { main = "#9a7350", wing = "#6f5038", face = "#ecdcc0", eye = "#ffb938", dark = INK } },
	x_rook_helm = { spot = "head", cap = "helm", color = { 236, 226, 204 }, paint = { main = "#ece0c6", dark = "#5a4a3c", gold = GOLD } },
	x_hare_feet = { spot = "ankle", shoes = "boots", color = { 236, 230, 224 }, paint = { fur = "#f0eae2", main = "#e4dcd2", pad = "#f0a8a8", cord = "#7a86c8" } },
	x_fountain_drops = { spot = "ear", color = { 130, 200, 240 }, glow = { 170, 230, 255 }, paint = { silver = "silver~m", drop = "#8fd4f7~g", white = "#f3f8fc" } },
	x_ring_compass = { spot = "hand", color = { 214, 164, 84 }, paint = { brass = "#dba84e~m", white = "paper", red = "#d8403c", dark = INK } },
	x_ember_newt = { spot = "shoulder", color = { 220, 90, 50 }, glow = { 255, 150, 60 }, paint = { main = "#d8512e", dark = "#3a2224", glow = "#ffa23c~g" } },
	x_swan = { spot = "back", color = { 246, 246, 250 }, paint = { white = "#f7f8fc", shade = "#dfe5f0", beak = "#f09a3c", dark = INK } },
	x_clock_wrist = { spot = "wrist", side = "R", color = { 214, 180, 90 }, paint = { gold = GOLD, white = "paper", dark = INK, steel = STEEL, leather = "#5a2f3c" } },
	x_dragonfly = { spot = "pack", color = { 90, 200, 200 }, glow = { 150, 240, 230 }, paint = { main = "#2f8f9a~m", wing = "#c6f2ee~c", vein = "#3aa3a6", glow = "#8ff5e4~g" } },
	x_door = { spot = "pack", color = { 120, 76, 50 }, glow = { 255, 220, 130 }, paint = { wood = "#8f5836", panel = "#74452a", frame = "#e6dcc6", brass = "#dcb05c~m", glow = "#ffe08c~g", leather = HIDE } },
	x_star_stones = { spot = "gloves", color = { 90, 80, 96 }, glow = { 255, 150, 90 }, paint = { stone = "#6b6272", dark = "#453e4e", glow = "#ff9c54~g" } },
	x_lily_wrist = { spot = "wrist", side = "L", color = { 250, 236, 246 }, glow = { 255, 226, 150 }, paint = { petal = "#fbeef6", inner = "#f3b8d2", glow = "#ffe08c~g", leaf = "#6aa86a" } },
	x_hawk_hood = { spot = "head", cap = "helm", color = { 150, 104, 66 }, paint = { main = "#9c6c44", dark = "#5a3c28", white = "#f0e6d2", beak = "#e8b040", eye = "#ffcf3c" } },
	-- (Kettlehorn's: Games/BitLeveling/KettlehornArc)
	x_glass_crest = { spot = "head", color = { 60, 52, 66 }, glow = { 255, 138, 52 }, paint = { copper = "#b8693c~m", green = "#6f9c86", glass = "#3d3644~m", glow = "#ff8a34~g" } },
	x_glass_gloves = { spot = "gloves", color = { 60, 52, 66 }, glow = { 255, 138, 52 }, paint = { main = "#4b3b36", copper = "#b8693c~m", glass = "#3d3644~m", glow = "#ff8a34~g" } },
	x_crust_boots = { spot = "ankle", shoes = "boots", color = { 60, 52, 66 }, glow = { 255, 138, 52 }, paint = { main = "#4b3b36", copper = "#b8693c~m", glass = "#3d3644~m", rock = "#3a353a", glow = "#ff8a34~g" } },
	x_cinder_mantle = { spot = "back", color = { 70, 58, 62 }, glow = { 255, 138, 52 }, paint = { main = "#40363a", ash = "#8c8288", copper = "#b8693c~m", green = "#6f9c86", glass = "#3d3644~m", glow = "#ff7a2c~g" } },
	x_tap_belt = { spot = "waist", color = { 184, 105, 60 }, glow = { 255, 138, 52 }, paint = { main = "#4b3b36", copper = "#b8693c~m", steel = STEEL, jar = "#d8e6ea~c", glow = "#ff8a34~g" } },
	x_kettle_pebble = { spot = "neck", color = { 58, 54, 60 }, glow = { 255, 138, 52 }, paint = { cord = "#6d5a48", rock = "#3b373d", copper = "#b8693c~m", glow = "#ff8a34~g" } },
	x_drummer_band = { spot = "wrist", side = "R", color = { 184, 105, 60 }, glow = { 255, 138, 52 }, paint = { copper = "#b8693c~m", green = "#6f9c86", skin = "#d8b48c", glow = "#ff9a44~g" } },
	x_two_spoons = { spot = "waist", color = { 160, 166, 176 }, paint = { leather = HIDE, steel = STEEL, wood = "#b98549", bowl = "#7c8592", copper = COPPER } },
	-- (body gear)
	x_cooper_pads = { spot = "pads", color = { 168, 112, 62 }, paint = { wood = "#b67a45", dark = "#955f35", iron = "#5c6470~m", cork = "#d9b384" } },
	x_cooper_band = { spot = "band", side = "L", color = { 168, 112, 62 }, paint = { wood = "#b67a45", dark = "#955f35", iron = "#5c6470~m" } },
	x_cooper_rig = { spot = "rig", color = { 168, 112, 62 }, paint = { wood = "#b67a45", dark = "#955f35", iron = "#5c6470~m", brand = "#4a2a1a", leather = HIDE } },
	x_cooper_keg = { spot = "thigh", side = "R", color = { 168, 112, 62 }, glow = { 255, 186, 84 }, paint = { wood = "#b67a45", iron = "#5c6470~m", brass = "#dba84e~m", leather = HIDE, glow = "#ffba54~g" } },
	x_loaf_pads = { spot = "pads", color = { 206, 142, 72 }, paint = { crust = "#c98643", crumb = "#f3dcab", dark = "#8a5227", flour = "#fbf6ea" } },
	x_plait_band = { spot = "band", side = "L", color = { 206, 142, 72 }, paint = { crust = "#c98643", gloss = "#e0a45a", flour = "#fbf0d8" } },
	x_baker_rig = { spot = "rig", color = { 246, 240, 228 }, paint = { cloth = "#f8f3e8", red = "#cf4a3c", wood = "#b27a48", gloss = "#c57f3a" } },
	x_flour_sack = { spot = "thigh", side = "R", color = { 236, 224, 200 }, paint = { cloth = "#eadfc6", red = "#cf4a3c", wood = "#b27a48", flour = "#fbf6ea", leather = HIDE } },
	x_magpie_pads = { spot = "pads", color = { 34, 38, 52 }, glow = { 110, 180, 255 }, paint = { black = "#23273a", white = "#f2f5fb", sheen = "#2d6fb8~m", gold = GOLD, gem = "#e2475c~g" } },
	x_magpie_band = { spot = "band", side = "L", color = { 34, 38, 52 }, paint = { black = "#23273a", gold = GOLD, silver = STEEL, gem = "#e2475c~g", blue = "#5fb4ff~g" } },
	x_magpie_rig = { spot = "rig", color = { 34, 38, 52 }, paint = { black = "#23273a", gold = GOLD, silver = STEEL, white = "paper", blue = "#5fb4ff~g" } },
	x_magpie_nest = { spot = "thigh", side = "R", color = { 138, 100, 64 }, paint = { black = "#23273a", twig = "#8a6440", straw = STRAW, gold = GOLD, silver = STEEL, blue = "#5fb4ff~g" } },
	x_bull_pads = { spot = "pads", color = { 104, 60, 42 }, paint = { horn = "#eadfc4", gold = GOLD, fur = "#5c3726", leather = "#7d4a30", dark = "#b59a78" } },
	x_bull_band = { spot = "band", side = "L", color = { 181, 48, 43 }, paint = { red = "#b5302b", gold = GOLD } },
	x_bull_yoke = { spot = "rig", color = { 140, 96, 58 }, paint = { wood = "#9b6b40", iron = "#5c6470~m", gold = "#dba84e~m", red = "#b5302b", leather = "#6d3f2a" } },
	x_bull_hoof = { spot = "thigh", color = { 104, 60, 42 }, paint = { horn_dark = "#3b3038", horn = "#b59a78", fur = "#5c3726", gold = GOLD, leather = "#7d4a30" } },
	x_octopus_pads = { spot = "pads", color = { 178, 74, 104 }, paint = { main = "#bf5472", under = "#f4cbbd", eye = "#f6c84a", dark = INK } },
	x_octopus_band = { spot = "band", side = "L", color = { 178, 74, 104 }, paint = { main = "#bf5472", under = "#f4cbbd" } },
	x_octopus_rig = { spot = "rig", color = { 90, 70, 160 }, glow = { 128, 104, 255 }, paint = { glass = "#cfe6f4~c", ink = "#6a4cff~g", brass = "#dba84e~m", main = "#bf5472", under = "#f4cbbd", eye = "#f6c84a", dark = INK, leather = HIDE } },
	x_octopus_shell = { spot = "thigh", side = "R", color = { 236, 206, 170 }, paint = { shell = "#f0d9bd", stripe = "#c9744f", under = "#fbeee2", pearl = "#f6f4ff~m", leather = HIDE } },
	x_cactus_pads = { spot = "pads", color = { 92, 142, 84 }, paint = { green = "#5f9a58", young = "#8cbf62", spine = "#f3e6c0", bloom = "#ff6f9c", inner = "#ffc2d2", gold = "#ffd45e", leather = "#9a6a42" } },
	x_cactus_band = { spot = "band", side = "L", color = { 92, 142, 84 }, paint = { green = "#5f9a58", twig = "#8f6a3e", spine = "#f3e6c0", bloom = "#ff6f9c", gold = "#ffd45e" } },
	x_cactus_rig = { spot = "rig", color = { 206, 150, 88 }, paint = { weave = "#c98a4e", sand = "#f0dcae", red = "#c4503c", gourd = "#d9a24e", twig = "#8f6a3e", leather = "#7d4f30", spine = "#f3e6c0", bloom = "#ff6f9c" } },
	x_cactus_pot = { spot = "thigh", side = "R", color = { 92, 142, 84 }, paint = { pot = "#c4683f", sand = "#f0dcae", green = "#5f9a58", young = "#8cbf62", spine = "#f3e6c0", bloom = "#ff6f9c", gold = "#ffd45e", leather = "#9a6a42" } },
	x_lantern_pads = { spot = "pads", color = { 244, 170, 190 }, glow = { 255, 206, 120 }, paint = { petal = "#fbe3ea", tip = "#f39ab8", glow = "#ffcf78~g", leaf = "#3f8468", vein = "#7fbf94" } },
	x_lantern_band = { spot = "band", side = "L", color = { 74, 134, 168 }, glow = { 255, 206, 120 }, paint = { ribbon = "#4a86a8", gold = GOLD, glow = "#ffcf78~g" } },
	x_lantern_rig = { spot = "rig", color = { 74, 134, 168 }, glow = { 255, 206, 120 }, paint = { ribbon = "#4a86a8", wave = "#a8dcec", paper = "#fdf8ee", fold = "#dfd6c4", glow = "#ffcf78~g" } },
	x_lantern_leg = { spot = "thigh", side = "R", color = { 255, 206, 120 }, glow = { 255, 206, 120 }, paint = { ribbon = "#4a86a8", gold = GOLD, glowpaper = "#ffd99a~g" } },
	x_lantern_aura = { spot = "aura", color = { 244, 170, 190 }, glow = { 255, 206, 120 }, paint = { petal = "#fbe3ea", tip = "#f39ab8", glow = "#ffcf78~g" } },
	x_mirror_pads = { spot = "pads", color = { 150, 170, 200 }, paint = { frame = "#b9a26a~m", mirror = "#e6f2fb~m", cloth = "#2c3048" } },
	x_mirror_band = { spot = "band", side = "L", color = { 150, 170, 200 }, paint = { frame = "#b9a26a~m", mirror = "#e6f2fb~m", sky = "#9dc4ea~m" } },
	x_mirror_rig = { spot = "rig", color = { 150, 170, 200 }, paint = { frame = "#b9a26a~m", mirror = "#e6f2fb~m", sky = "#9dc4ea~m", back = "#4a3a34", cloth = "#2c3048" } },
	x_mirror_leg = { spot = "thigh", side = "R", color = { 150, 170, 200 }, paint = { frame = "#b9a26a~m", mirror = "#e6f2fb~m", sky = "#9dc4ea~m", cloth = "#2c3048", wrap = "#6a4a7c" } },
	x_mirror_aura = { spot = "aura", color = { 190, 214, 240 }, glow = { 214, 240, 255 }, paint = { frame = "#e9dcae~m", mirror = "#e6f2fb~m", sky = "#9dc4ea~m", glow = "#d6f0ff~g" } },
	x_school_pads = { spot = "pads", color = { 74, 116, 110 }, paint = { red = "#b8483e", blue = "#3f6ea6", green = "#4f8a5c", paper = "#f6efdc", apple = "#e2453c", strap = "#6d4630" } },
	x_school_band = { spot = "band", side = "L", color = { 232, 190, 96 }, paint = { ruler = "#eec067", ink = INK, brass = "#dba84e~m" } },
	x_school_rig = { spot = "rig", color = { 74, 116, 110 }, paint = { slate = "#34504a", wood = "#c08a52", chalk = "#fbfaf2", strap = "#6d4630" } },
	x_school_leg = { spot = "thigh", side = "R", color = { 63, 110, 166 }, paint = { blue = "#3f6ea6", brass = "#dba84e~m", ruler = "#eec067", red = "#b8483e", green = "#4f8a5c", wood = "#e8c79a", ink = INK, strap = "#6d4630" } },
	x_band_pads = { spot = "pads", color = { 196, 54, 48 }, paint = { red = "#c43630", navy = "#26335e", skin = "#f8f1e0", brass = "#e6b95c~m", gold = "#f3cf6e", cord = "#fbf6ea", wood = "#c08a52" } },
	x_band_cymbal = { spot = "band", side = "L", color = { 230, 185, 92 }, paint = { brass = "#e6b95c~m", gold = "#b98a3a~m", navy = "#26335e", red = "#c43630" } },
	x_band_drum = { spot = "rig", color = { 38, 51, 94 }, paint = { navy = "#26335e", skin = "#f8f1e0", brass = "#e6b95c~m", gold = "#f3cf6e", cord = "#fbf6ea", red = "#c43630", white = "#fbf6ea" } },
	x_band_horn = { spot = "thigh", side = "R", color = { 230, 185, 92 }, paint = { brass = "#e6b95c~m", gold = "#f3cf6e~m", navy = "#26335e", red = "#c43630", dark = "#6a4a26" } },
	x_tortoise_pads = { spot = "pads", color = { 122, 138, 70 }, paint = { shell = "#8a7a3e", shell2 = "#6f6a34", seam = "#d8c27a", belly = "#ecd99a", skin = "#8fae62", eye = "#f8f4e6", dark = INK } },
	x_tortoise_band = { spot = "band", side = "L", color = { 122, 138, 70 }, paint = { shell = "#8a7a3e", shell2 = "#6f6a34", seam = "#d8c27a", grass = "#7fb04e" } },
	x_tortoise_rig = { spot = "rig", color = { 236, 217, 154 }, paint = { belly = "#ecd99a", belly2 = "#dcc078", seam = "#8a7a3e", leather = HIDE } },
	x_tortoise_leg = { spot = "thigh", color = { 143, 174, 98 }, paint = { skin = "#8fae62", skin2 = "#79984f", belly = "#ecd99a", grass = "#7fb04e" } },
}

-- (and what the Night Carnival's creatures wear: Hunter/CarnivalItems)
local Carnival = require(script.Parent:WaitForChild("CarnivalItems")) :: any
for _, row in Carnival.PIECES do
	table.insert(More.PIECES, row)
end
for name, look in Carnival.LOOKS do
	More.LOOKS[name] = look
end
-- (and what THE SYSTEM lost when it came apart: Games/BitLeveling/BeneathGate RING, server/HunterLive/Beneath/Prize)
table.insert(More.PIECES, { "bn_ring", "A Ring It Lost", "back", 6, "legendary", "any", { "critDmg", "hp", "mp" }, "It hangs behind you and turns by itself. You didn't put it on. It just came along.", "beneath", "x_bn_ring" })
More.LOOKS.x_bn_ring = { spot = "back", color = { 44, 44, 54 }, glow = { 226, 232, 255 }, paint = { stone = "#2b2b35", edge = "#4a4b59", metal = "#8a8f9e~m", glow = "#e2e8ff~g", violet = "#5a3b92" } }
-- (and the Shattered Sky's: Hunter/SkyItems)
local Sky = require(script.Parent:WaitForChild("SkyItems")) :: any
for _, row in Sky.PIECES do
	table.insert(More.PIECES, row)
end
for name, look in Sky.LOOKS do
	More.LOOKS[name] = look
end

return More
