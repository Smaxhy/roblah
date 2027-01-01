--[[
	BOSSES fought in turns (Engine/Battle.luau): the boss rooms of Gates (ORIGINAL GAME CONTENT).

	Canon gives every Gate a boss whose death closes it (about an hour later), and a Red Gate
	that won't open until its boss is dead. These particular bosses are the game's own.

	Several per rank: a raid's boss room (Events/Incidents.luau hw_raid_<rank>) meets one of its
	rank's (RAID_BOSS there: 2 at E to B, 3 at A, 4 at S), and a Red Gate's throne one of the
	rank above the reading (RED_BOSS: a Red Gate reads one rank lower than it is). Friends on
	the server can join a boss fight.

	Tuned by headless fights (Engine/Battle): a Hunter of the boss's rank with middling stats
	(about a third of the rank's cap) and a plain weapon of that grade wins a solo boss room
	about half the time; a strong one nearly always; one rank under, almost never. Friends who
	join the fight tip it. A Red Gate's boss is fought one rank under by design: run if you must.
]]

local BOSSES = {
	-- ── E ────────────────────────────────────────────────────────────────
	goblin_chief = {
		name = "Goblin Chieftain", title = "Boss of an E-rank Gate", enemy = "gate_e",
		hp = 90, coins = 2, base = 6, coinPower = 3, temper = "quick",
		cause = "Killed by a goblin chieftain",
		moves = {
			{ id = "stab", name = "Rusty Spear", text = "lunges with a rusted spear", power = 6, weight = 10, status = "bleed" },
			{ id = "call", name = "Call the Pack", text = "shrieks, and goblins come out of every crack", power = 4, weight = 6, target = "all" },
		},
		phases = { { at = 0.4, line = "The chieftain drinks something glowing from a crystal flask.", base = 1, power = 2 } },
		barks = { start = { "*a shrill war cry*" }, hurt = { "*hissing*" }, phase = { "*it swells, grinning*" } },
	},
	bat_matriarch = {
		name = "Cave Bat Matriarch", title = "What a Red Gate's cave hides", enemy = "gate_e",
		hp = 110, coins = 2, base = 5, coinPower = 3, temper = "quick",
		cause = "Killed by a bat matriarch in a Red Gate",
		moves = {
			{ id = "dive", name = "Dive", text = "folds its wings and drops out of the dark", power = 7, weight = 10 },
			{ id = "shriek", name = "Shriek", text = "screams, and the cave screams back at you", power = 4, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.45, line = "The whole roof of the cave comes loose: it's bats, thousands, and they all answer her.", base = 1, power = 2, moves = { { id = "swarm", name = "The Colony", text = "sends the colony through you", power = 6, weight = 8, target = "all" } } } },
		barks = { start = { "*a whistle too high to hear*" }, hurt = { "*a chittering hiss*" }, phase = { "*the dark moves*" } },
	},

	-- ── D ────────────────────────────────────────────────────────────────
	brood_mother = {
		name = "Brood Mother", title = "Boss of a D-rank Gate", enemy = "gate_d",
		hp = 150, coins = 2, base = 11, coinPower = 4, temper = "cunning",
		cause = "Killed by a giant spider's brood mother",
		moves = {
			{ id = "fangs", name = "Venom Fangs", text = "sinks fangs as long as your forearm", power = 9, weight = 10, status = "bleed" },
			{ id = "web", name = "Web", text = "spits a sheet of web across the chamber", power = 5, weight = 6, target = "all", status = "sinking" },
		},
		phases = { { at = 0.4, line = "The egg sacs on the ceiling split. Her children come down on threads.", base = 2, power = 2, moves = { { id = "brood", name = "The Brood", text = "lets the hatchlings loose", power = 7, weight = 8, target = "all", status = "bleed" } } } },
		barks = { start = { "*clicking, from every wall*" }, hurt = { "*a wet hiss*" }, phase = { "*a thousand small legs*" } },
	},
	hob_captain = {
		name = "Hobgoblin Captain", title = "What a Red Gate's fort holds", enemy = "gate_d",
		hp = 170, coins = 3, base = 7, coinPower = 4, temper = "brute",
		cause = "Killed by a hobgoblin captain in a Red Gate",
		moves = {
			{ id = "pike", name = "Pike Line", text = "drives its pike through the gap in your guard", power = 10, weight = 10 },
			{ id = "drill", name = "Shield Wall", text = "barks an order, and its soldiers lock shields and push", power = 6, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.35, line = "The captain throws down its shield and takes its pike in both hands.", base = 3, power = 3 } },
		barks = { start = { "*a drilled, barked order*" }, hurt = { "*a grunt*" }, phase = { "*it charges*" } },
	},

	-- ── C ────────────────────────────────────────────────────────────────
	orc_warlord = {
		name = "Orc Warlord", title = "Boss of a C-rank Gate", enemy = "gate_c",
		hp = 220, coins = 3, base = 14, coinPower = 5, temper = "brute",
		cause = "Killed by an orc warlord",
		moves = {
			{ id = "cleave", name = "Cleaver", text = "brings down a cleaver the size of a door", power = 14, weight = 10, heavy = true },
			{ id = "roar", name = "War Roar", text = "roars, and the whole party flinches", power = 7, weight = 6, target = "all" },
		},
		phases = { { at = 0.35, line = "The warlord's eyes go red. It stops feeling pain.", base = 3, power = 3 } },
		barks = { start = { "*a guttural challenge*" }, hurt = { "*snarling*" }, phase = { "*it laughs*" } },
	},
	naga_matriarch = {
		name = "Naga Matriarch", title = "What a Red Gate's flooded temple keeps", enemy = "gate_c",
		hp = 250, coins = 3, base = 15, coinPower = 5, temper = "cunning",
		cause = "Drowned by a naga matriarch in a Red Gate",
		moves = {
			{ id = "trident", name = "Trident", text = "strikes with a trident of black coral", power = 14, weight = 10 },
			{ id = "coil", name = "Coil", text = "wraps you in a body as thick as a tree and squeezes", power = 11, weight = 7, status = "sinking" },
			{ id = "tide", name = "Black Tide", text = "raises the water in the temple to your chest", power = 7, weight = 5, target = "all" },
		},
		phases = { { at = 0.4, line = "She sings, and the water starts to pull.", base = 3, power = 3 } },
		barks = { start = { "*a low, sweet song*" }, hurt = { "*a hiss like a kettle*" }, phase = { "*the song changes key*" } },
	},

	-- ── B ────────────────────────────────────────────────────────────────
	frost_bear = {
		name = "Alpha Ice Bear", title = "Boss of a B-rank Gate", enemy = "gate_b",
		hp = 380, coins = 3, base = 23, coinPower = 6, temper = "brute",
		cause = "Killed by an alpha ice bear",
		moves = {
			{ id = "maul", name = "Maul", text = "rears up and comes down on you", power = 20, weight = 10, heavy = true, status = "bleed" },
			{ id = "blizzard", name = "Whiteout", text = "shakes the ceiling loose, and the cavern fills with ice", power = 10, weight = 5, target = "all" },
		},
		phases = { { at = 0.4, line = "Frost spreads across its fur like armor.", base = 4, power = 4 } },
		barks = { start = { "*a roar that shakes the ice*" }, hurt = { "*a pained bellow*" }, phase = { "*the cold deepens*" } },
	},
	wraith_lord = {
		name = "Wraith Lord", title = "What a Red Gate's crypt keeps", enemy = "gate_b",
		hp = 360, coins = 3, base = 26, coinPower = 6, temper = "cunning",
		cause = "Taken by a wraith lord in a Red Gate",
		moves = {
			{ id = "scythe", name = "Reaping", text = "draws a scythe through you that leaves no cut, only cold", power = 19, weight = 10 },
			{ id = "dread", name = "Dread", text = "opens its hood, and every one of you sees your own death", power = 9, weight = 6, target = "all", status = "sinking" },
		},
		phases = { { at = 0.4, line = "The lord splits into three. Two of them are lying.", base = 4, power = 4, moves = { { id = "phantoms", name = "Phantoms", text = "comes at you from three sides at once", power = 14, weight = 7, target = "all" } } } },
		barks = { start = { "*a whisper in a dead language*" }, hurt = { "*a sound like tearing silk*" }, phase = { "*three whispers*" } },
	},

	-- ── A ────────────────────────────────────────────────────────────────
	golem_lord = {
		name = "Golem Overlord", title = "Boss of an A-rank Gate", enemy = "gate_a",
		hp = 640, coins = 4, base = 28, coinPower = 8, temper = "cunning",
		cause = "Crushed by a golem overlord",
		moves = {
			{ id = "slam", name = "Mountain Fist", text = "brings both fists down", power = 30, weight = 10, heavy = true, status = "tremor" },
			{ id = "shards", name = "Shard Storm", text = "bursts apart into a storm of stone and reforms", power = 16, weight = 6, target = "all" },
		},
		phases = { { at = 0.3, line = "The core in its chest blazes orange. It's getting faster.", base = 6, power = 6 } },
		barks = { start = { "*stone grinding on stone*" }, hurt = { "*cracking*" }, phase = { "*a furnace roar*" } },
	},
	wyvern_queen = {
		name = "Wyvern Queen", title = "What a Red Gate's sky belongs to", enemy = "gate_a",
		hp = 600, coins = 4, base = 25, coinPower = 8, temper = "quick",
		cause = "Burned by a wyvern queen in a Red Gate",
		moves = {
			{ id = "talons", name = "Talons", text = "stoops out of the sky with talons like plows", power = 28, weight = 10, status = "bleed" },
			{ id = "sting", name = "Tail Sting", text = "whips a barbed tail across the party", power = 15, weight = 6, target = "all", status = "rupture" },
		},
		phases = { { at = 0.4, line = "She stops circling. Her throat lights up from the inside.", base = 6, power = 6, moves = { { id = "breath", name = "Firestorm", text = "breathes fire across the whole ridge", power = 22, weight = 8, target = "all", status = "burn" } } } },
		barks = { start = { "*a scream from very high up*" }, hurt = { "*a furious shriek*" }, phase = { "*the air starts to burn*" } },
	},

	-- ── S ────────────────────────────────────────────────────────────────
	dragonkin_tyrant = {
		name = "Dragon-kin Tyrant", title = "Boss of an S-rank Gate", enemy = "gate_s",
		hp = 1100, coins = 4, base = 55, coinPower = 11, temper = "brute",
		cause = "Killed by a dragon-kin tyrant",
		moves = {
			{ id = "jaws", name = "Jaws", text = "closes jaws that bite through armor plate", power = 44, weight = 10, heavy = true },
			{ id = "flame", name = "Black Flame", text = "breathes a fire that doesn't give light", power = 26, weight = 6, target = "all", status = "burn" },
			{ id = "wing", name = "Wingbeat", text = "beats its wings once, and the party is thrown down", power = 18, weight = 5, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.55, line = "Its scales lift like a hackle. Under them, it's burning.", base = 6, power = 6 },
			{ at = 0.25, line = "It stops fighting like an animal. It starts fighting like something that has killed armies.", base = 8, power = 8, moves = { { id = "inferno", name = "Inferno", text = "turns the boss room into a furnace", power = 34, weight = 9, target = "all", status = "burn" } } },
		},
		barks = { start = { "*a roar you feel in your teeth*" }, hurt = { "*a hiss of steam from its wounds*" }, phase = { "*it rises*" } },
	},
	hollow_king = {
		name = "The Hollow King", title = "What waits on a Red Gate's throne", enemy = "gate_s",
		hp = 1000, coins = 4, base = 54, coinPower = 11, temper = "cunning",
		cause = "Unmade by the Hollow King in a Red Gate",
		moves = {
			{ id = "decree", name = "Decree", text = "points at you, and something in you obeys", power = 42, weight = 10 },
			{ id = "court", name = "The Court Rises", text = "lifts a hand, and the court's dead stand up from their seats", power = 24, weight = 6, target = "all", status = "sinking" },
		},
		phases = {
			{ at = 0.5, line = "The crown on the empty armor flares. The King stands.", base = 7, power = 7 },
			{ at = 0.2, line = "The throne room begins to fold in on itself.", base = 8, power = 8, moves = { { id = "collapse", name = "Collapse", text = "brings the hall down around everyone in it", power = 32, weight = 9, target = "all", status = "rupture" } } },
		},
		barks = { start = { "*a voice from inside empty armor*" }, hurt = { "*a hollow ringing*" }, phase = { "*the crown burns*" } },
	},

	-- ══ the high levels' new bosses (ORIGINAL): an A-rank Gate's and two S-rank Gates', none a
	-- canon individual. In the walked Gate they come with more phases, adds at each, a signature
	-- blow, an enrage, and sometimes ENCHANTED or as a RAID BOSS (server/HunterLive/Dungeon).
	stormwing_lord = {
		name = "Vhorask the Stormwing", title = "Boss of an A-rank Gate", enemy = "gate_a",
		hp = 680, coins = 4, base = 29, coinPower = 8, temper = "quick",
		cause = "Struck down by Vhorask the Stormwing",
		moves = {
			{ id = "dive", name = "Thunder Dive", text = "folds its wings and drops out of the storm", power = 31, weight = 10, heavy = true, status = "tremor" },
			{ id = "storm", name = "Storm Wing", text = "beats its wings, and lightning rakes the whole room", power = 17, weight = 6, target = "all", status = "burn" },
		},
		phases = {
			{ at = 0.6, line = "The clouds under the roof turn black. Vhorask is calling the storm in.", base = 5, power = 5 },
			{ at = 0.25, line = "Every feather crackles. It stops waiting for you to come to it.", base = 6, power = 6, moves = { { id = "skyfall", name = "Skyfall", text = "brings the whole storm down at once", power = 24, weight = 9, target = "all", status = "tremor" } } },
		},
		barks = { start = { "*a shriek like tearing metal*" }, hurt = { "*a crackle of sparks*" }, phase = { "*the storm answers*" } },
	},
	last_furnace = {
		name = "The Last Furnace", title = "Boss of an S-rank Gate", enemy = "gate_s",
		hp = 1150, coins = 4, base = 56, coinPower = 11, temper = "brute",
		cause = "Burned away by the Last Furnace",
		moves = {
			{ id = "fist", name = "Molten Fist", text = "swings an arm of white-hot stone", power = 45, weight = 10, heavy = true, status = "burn" },
			{ id = "flare", name = "Solar Flare", text = "flares so bright the room turns white", power = 26, weight = 6, target = "all", status = "burn" },
			{ id = "slag", name = "Slag Rain", text = "showers the room in drops of molten rock", power = 19, weight = 5, target = "all", status = "burn" },
		},
		phases = {
			{ at = 0.6, line = "The fire in its chest climbs from orange to white.", base = 6, power = 6 },
			{ at = 0.3, line = "The floor starts to glow. Everything it touches is melting.", base = 8, power = 8, moves = { { id = "meltdown", name = "Meltdown", text = "opens its chest, and the furnace pours out", power = 34, weight = 9, target = "all", status = "burn" } } },
		},
		barks = { start = { "*a roar like a blast furnace opening*" }, hurt = { "*hissing steam*" }, phase = { "*it burns hotter*" } },
	},
	labyrinth_lord = {
		name = "Graveth, Lord of the Labyrinth", title = "Boss of an S-rank Gate", enemy = "gate_s",
		hp = 1100, coins = 4, base = 55, coinPower = 11, temper = "brute",
		cause = "Trampled by Graveth in the heart of the labyrinth",
		moves = {
			{ id = "axe", name = "Great Axe", text = "swings an axe as tall as a door", power = 46, weight = 10, heavy = true, status = "rupture" },
			{ id = "charge", name = "Horn Charge", text = "lowers its horns and charges the whole party", power = 24, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.55, line = "The walls of the labyrinth begin to move. Graveth knows every turn.", base = 6, power = 6 },
			{ at = 0.25, line = "It throws the axe aside and fights with its horns and fists.", base = 8, power = 8, moves = { { id = "stampede", name = "Stampede", text = "charges back and forth until the room is rubble", power = 33, weight = 9, target = "all", status = "tremor" } } },
		},
		barks = { start = { "*a bellow that shakes the walls*" }, hurt = { "*a snort of rage*" }, phase = { "*the walls move*" } },
	},

	-- ══ the bestiary's family bosses (ORIGINAL bosses of canon-type and original families;
	-- Hunter/Bestiary). Tuned on the ones above: the same base, coins and health for their rank.
	-- None is a canon individual: the ice elf warchief is not the Red Gate's boss, the hive
	-- matron is not Jeju's queen, the demon noble is no demon lord of the story.

	-- ── E ──
	kobold_tunnel_boss = {
		name = "Kobold Tunnel-Boss", title = "Boss of a kobold mine", enemy = "foe_kobolds", rank = 1,
		hp = 100, coins = 2, base = 5, coinPower = 3, temper = "quick",
		cause = "Killed by a kobold tunnel-boss",
		moves = {
			{ id = "pick", name = "Pick", text = "swings a crystal-tipped pick at your knees", power = 6, weight = 10 },
			{ id = "cave_in", name = "Cave-in", text = "kicks out a prop, and the tunnel roof comes down on you", power = 5, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "It whistles. The walls are full of kobolds.", base = 1, power = 2, moves = { { id = "swarm", name = "The Whole Shift", text = "sends every miner in the seam at you", power = 6, weight = 8, target = "all" } } } },
		barks = { start = { "*a whistle and the clatter of picks*" }, hurt = { "*a yelp*" }, phase = { "*the walls answer*" } },
	},

	-- ── D ──
	bone_captain = {
		name = "Bone Captain", title = "What a crypt Gate's guardroom keeps", enemy = "foe_undead_low", rank = 2,
		hp = 160, coins = 2, base = 9, coinPower = 4, temper = "cunning",
		cause = "Killed by a bone captain",
		moves = {
			{ id = "blade", name = "Notched Blade", text = "cuts with a sword that has killed a great many people", power = 9, weight = 10 },
			{ id = "rank", name = "Fall In", text = "raps its shield, and the skeletons lock into a line", power = 5, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "The captain's bones pull themselves back together, a little wrong.", base = 2, power = 2 } },
		barks = { start = { "*bones rattling into line*" }, hurt = { "*a dry crack*" }, phase = { "*it stands up again*" } },
	},

	-- ── C ──
	elf_huntmaster = {
		name = "Forest Elf Huntmaster", title = "Boss of a forest Gate", enemy = "foe_forest_elves", rank = 3,
		hp = 230, coins = 3, base = 14, coinPower = 5, temper = "quick",
		cause = "Killed by a forest elf huntmaster",
		moves = {
			{ id = "arrow", name = "Heartseeker", text = "looses an arrow you only hear after it hits", power = 14, weight = 10, status = "bleed" },
			{ id = "volley", name = "Canopy Volley", text = "and the rangers in the trees fill the clearing with arrows", power = 7, weight = 6, target = "all" },
		},
		phases = { { at = 0.4, line = "The huntmaster drops the bow and draws two blades.", base = 3, power = 3, moves = { { id = "twin", name = "Twin Blades", text = "comes out of the trees with a blade in each hand", power = 12, weight = 8, status = "bleed" } } } },
		barks = { start = { "*a bowstring, somewhere above*" }, hurt = { "*a hiss through teeth*" }, phase = { "*leaves falling*" } },
	},

	-- ── B ──
	forge_lord = {
		name = "Forge-Lord of the Deep Hall", title = "Boss of a dwarven hall", enemy = "foe_dwarves", rank = 4,
		hp = 370, coins = 3, base = 24, coinPower = 6, temper = "brute",
		cause = "Killed by a dwarf forge-lord",
		moves = {
			{ id = "hammer", name = "Forge Hammer", text = "brings down a hammer that glows like a furnace", power = 20, weight = 10, heavy = true, status = "burn" },
			{ id = "wall", name = "Shield Wall", text = "and its axe-guards lock shields and drive forward", power = 10, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "The forge-lord strikes the floor. The runes along the walls catch fire.", base = 4, power = 4, moves = { { id = "fire", name = "Rune-fire", text = "sets the whole hall burning", power = 13, weight = 7, target = "all", status = "burn" } } } },
		barks = { start = { "*silence, and an anvil ringing*" }, hurt = { "*a grunt behind the beard*" }, phase = { "*the forge roars*" } },
	},

	-- ── A ──
	ice_elf_warchief = {
		name = "Ice Elf Warchief", title = "What leads the hunt in a frozen Gate", enemy = "foe_ice_elves", rank = 5,
		hp = 620, coins = 4, base = 27, coinPower = 8, temper = "quick",
		cause = "Killed by an ice elf warchief",
		moves = {
			{ id = "axe", name = "Ice Axe", text = "swings an axe of blue ice in a flat, terrible arc", power = 28, weight = 10, status = "bleed" },
			{ id = "hunt", name = "The Hunt", text = "calls, and its hunters come out of the snow at all of you", power = 15, weight = 6, target = "all" },
		},
		phases = { { at = 0.4, line = "The warchief breathes on its axe, and frost runs up its arms.", base = 6, power = 6, moves = { { id = "nova", name = "Winter", text = "freezes the air in the whole cavern", power = 20, weight = 8, target = "all", status = "sinking" } } } },
		barks = { start = { "*the snow goes quiet*" }, hurt = { "*a word you don't know*" }, phase = { "*the cold deepens*" } },
	},
	hive_matron = {
		name = "Hive Matron", title = "What sits at the heart of an ant Gate", enemy = "foe_ants", rank = 5,
		hp = 640, coins = 4, base = 26, coinPower = 8, temper = "brute",
		cause = "Killed by a hive matron",
		moves = {
			{ id = "mandibles", name = "Mandibles", text = "closes mandibles that shear through armor", power = 29, weight = 10, heavy = true },
			{ id = "acid", name = "Acid Rain", text = "sprays acid across the whole nest chamber", power = 15, weight = 6, target = "all", status = "rupture" },
		},
		phases = { { at = 0.45, line = "The chamber walls open. Her guards come out of them.", base = 6, power = 6, moves = { { id = "guards", name = "Royal Guard", text = "sends her plated guards in", power = 21, weight = 8, target = "all", status = "bleed" } } } },
		barks = { start = { "*a sound like a thousand legs on stone*" }, hurt = { "*a shrill clicking*" }, phase = { "*the nest answers*" } },
	},
	dark_matriarch = {
		name = "Dark Elf Matriarch", title = "What rules a lightless Red Gate", enemy = "foe_dark_elves", rank = 5,
		hp = 600, coins = 4, base = 26, coinPower = 8, temper = "cunning",
		cause = "Taken by a dark elf matriarch in a Red Gate",
		moves = {
			{ id = "drain", name = "Drain", text = "draws the warmth out of you across the room", power = 26, weight = 10, status = "sinking" },
			{ id = "spiders", name = "Her Children", text = "lets her phase spiders loose among you", power = 15, weight = 6, target = "all", status = "bleed" },
		},
		phases = { { at = 0.4, line = "The torches go out. Only her eyes are left.", base = 6, power = 6 } },
		barks = { start = { "*a whisper behind you*" }, hurt = { "*a laugh, then not*" }, phase = { "*the dark comes in*" } },
	},

	-- ── S ──
	frost_jarl = {
		name = "Frost Giant Jarl", title = "Boss of a frozen S-rank Gate", enemy = "foe_giants", rank = 6,
		hp = 1080, coins = 4, base = 55, coinPower = 11, temper = "brute",
		cause = "Killed by a frost giant jarl",
		moves = {
			{ id = "axe", name = "Glacier Axe", text = "brings down an axe the size of a lorry", power = 44, weight = 10, heavy = true, status = "tremor" },
			{ id = "breath", name = "Winter's Breath", text = "breathes, and the whole field freezes", power = 25, weight = 6, target = "all", status = "sinking" },
		},
		phases = {
			{ at = 0.55, line = "The jarl roars, and its kin answer from the mountains.", base = 6, power = 6 },
			{ at = 0.25, line = "The jarl tears the frozen ground up in slabs.", base = 8, power = 8, moves = { { id = "avalanche", name = "Avalanche", text = "brings the mountainside down on everyone", power = 33, weight = 9, target = "all", status = "tremor" } } },
		},
		barks = { start = { "*footsteps you feel through the floor*" }, hurt = { "*a bellow that cracks the ice*" }, phase = { "*it stands taller*" } },
	},
	lich_archivist = {
		name = "The Lich of the Sunken Archive", title = "What waits at the bottom of a drowned crypt", enemy = "foe_undead_high", rank = 6,
		hp = 1000, coins = 4, base = 54, coinPower = 11, temper = "cunning",
		cause = "Unmade by a lich",
		moves = {
			{ id = "word", name = "Word of Ending", text = "speaks one word, and your strength goes out like a candle", power = 42, weight = 10, status = "sinking" },
			{ id = "raise", name = "Raise the Knights", text = "lifts a hand, and its grave knights stand up out of the water", power = 24, weight = 6, target = "all" },
		},
		phases = {
			{ at = 0.5, line = "The lich's crown burns blue. The water freezes solid.", base = 7, power = 7, moves = { { id = "frost", name = "Black Frost", text = "freezes the archive and everyone in it", power = 28, weight = 7, target = "all", status = "sinking" } } },
			{ at = 0.2, line = "It opens a book that should not be opened.", base = 8, power = 8 },
		},
		barks = { start = { "*pages turning, in the dark*" }, hurt = { "*a dry, cold laugh*" }, phase = { "*the crown burns*" } },
	},
	demon_noble = {
		name = "Demon Noble", title = "What commands a demon Gate's host", enemy = "foe_demons", rank = 6,
		hp = 1100, coins = 4, base = 55, coinPower = 11, temper = "brute",
		cause = "Killed by a demon noble",
		moves = {
			{ id = "sword", name = "Burning Greatsword", text = "swings a greatsword wrapped in fire", power = 44, weight = 10, heavy = true, status = "burn" },
			{ id = "host", name = "The Host", text = "points, and its soldiers come on in ranks", power = 25, weight = 6, target = "all" },
		},
		phases = {
			{ at = 0.55, line = "Its wings open. The banners in the hall catch fire.", base = 6, power = 6 },
			{ at = 0.25, line = "It calls the sky down.", base = 8, power = 8, moves = { { id = "meteor", name = "Meteor", text = "drops burning stone on all of you", power = 34, weight = 9, target = "all", status = "burn" } } },
		},
		barks = { start = { "*iron, fire, and a horn*" }, hurt = { "*a roar of pure contempt*" }, phase = { "*the sky goes red*" } },
	},
}

-- ══ THE HUNTER'S CHAPTERS (Events/Chapter_*.luau): each chapter's Gate has a boss of its own
-- (ORIGINAL), tuned with its rank's others above. Walked, the dungeon is StoryDungeons[hc_<n>]
-- (its monster, size, rooms and what's said in there); these are the boss's numbers, and the
-- whole fight when the live city isn't running. None is a canon individual.
local CHAPTER_BOSSES = {
	-- E: the probation Gate, and the kobold seam
	hc_brassjaw = {
		name = "Brassjaw", title = "Chieftain of an E-rank goblin warren", enemy = "gate_e",
		hp = 100, coins = 2, base = 6, coinPower = 3, temper = "quick",
		cause = "Killed by a goblin chieftain on a probation raid",
		moves = {
			{ id = "club", name = "Trinket Club", text = "swings a club studded with stolen buttons", power = 6, weight = 10 },
			{ id = "hoard", name = "Throw the Hoard", text = "flings a fistful of stolen trinkets at everyone", power = 4, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "Brassjaw stuffs the brightest of its trinkets into its cheek and starts to bounce.", base = 1, power = 2 } },
		barks = { start = { "*a shriek, and the jingle of stolen things*" }, hurt = { "*an outraged squeal*" }, phase = { "*it rattles its necklace*" } },
	},
	hc_skrit = {
		name = "Foreman Skrit", title = "Tunnel-boss of an E-rank kobold seam", enemy = "gate_e",
		hp = 105, coins = 2, base = 5, coinPower = 3, temper = "cunning",
		cause = "Killed by a kobold foreman under a car park",
		moves = {
			{ id = "pick", name = "Seam Pick", text = "swings a pick with a crystal point at your knees", power = 6, weight = 10 },
			{ id = "props", name = "Kick the Props", text = "kicks out a timber prop, and the gallery roof comes down", power = 5, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "Skrit blows a whistle. Every kobold in the seam drops its pick and comes running.", base = 1, power = 2, moves = { { id = "shift", name = "The Night Shift", text = "sends the whole shift at you", power = 6, weight = 8, target = "all" } } } },
		barks = { start = { "*a whistle, and picks going quiet*" }, hurt = { "*a furious yip*" }, phase = { "*the tunnels answer*" } },
	},
	-- D: the silk rooms, and the low crypt
	hc_silk_widow = {
		name = "The Silk Widow", title = "Mother of a D-rank web", enemy = "gate_d",
		hp = 160, coins = 2, base = 10, coinPower = 4, temper = "cunning",
		cause = "Killed by a giant spider in a web of silk",
		moves = {
			{ id = "fangs", name = "Fangs", text = "comes down a thread at you, fangs first", power = 9, weight = 10, status = "bleed" },
			{ id = "wrap", name = "Wrap", text = "throws a sheet of silk across the room", power = 5, weight = 6, target = "all", status = "sinking" },
		},
		phases = { { at = 0.4, line = "The Widow climbs into the roof and the whole web starts to shake.", base = 2, power = 2, moves = { { id = "drop", name = "Drop", text = "drops out of the roof onto the middle of you all", power = 8, weight = 8, target = "all" } } } },
		barks = { start = { "*a sound like knitting, very fast*" }, hurt = { "*a hiss from every thread*" }, phase = { "*the web goes taut*" } },
	},
	hc_bell_warden = {
		name = "The Bell-Warden", title = "Keeper of a D-rank crypt's bell", enemy = "gate_d",
		hp = 165, coins = 2, base = 10, coinPower = 4, temper = "brute",
		cause = "Killed by the Bell-Warden in a crypt under a market",
		moves = {
			{ id = "blade", name = "Grave Blade", text = "brings down a long blade gone green with age", power = 10, weight = 10 },
			{ id = "toll", name = "The Toll", text = "rings its bell, and the sound knocks you off your feet", power = 5, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "The Bell-Warden rings its bell for the dead, and the dead get up.", base = 2, power = 2 } },
		barks = { start = { "Who rings for the living, down here?" }, hurt = { "*a crack like old bone*" }, phase = { "*the bell tolls*" } },
	},
	-- C: the red palisade, and the quiet wood
	hc_gral = {
		name = "Gral Red-Palisade", title = "Warchief of a C-rank orc fort", enemy = "gate_c",
		hp = 235, coins = 3, base = 14, coinPower = 5, temper = "brute",
		cause = "Killed by an orc warchief in a C-rank fort",
		moves = {
			{ id = "axe", name = "Drum-Axe", text = "brings down an axe with a drum hanging off the haft", power = 14, weight = 10, heavy = true },
			{ id = "drums", name = "War Drums", text = "beats the drum, and the whole fort roars at you", power = 7, weight = 6, target = "all" },
		},
		phases = { { at = 0.35, line = "Gral tears the map from his neck and stamps it into the mud. He's done talking.", base = 3, power = 3 } },
		barks = { start = { "Small Hunter. Big mistake." }, hurt = { "*a grunt like a door slamming*" }, phase = { "*the drums go faster*" } },
	},
	hc_ilvaren = {
		name = "Ilvaren of the Quiet Wood", title = "Warden of a C-rank elven wood", enemy = "gate_c",
		hp = 230, coins = 3, base = 14, coinPower = 5, temper = "quick",
		cause = "Killed by an elf warden in a C-rank wood",
		moves = {
			{ id = "thorn", name = "Thornshot", text = "looses an arrow of living thorn", power = 13, weight = 10, status = "bleed" },
			{ id = "roots", name = "Roots", text = "and the roots of the wood come up through the floor around you", power = 7, weight = 6, target = "all", status = "sinking" },
		},
		phases = { { at = 0.4, line = "Ilvaren breaks her bow over her knee and the wood itself answers her.", base = 3, power = 3, moves = { { id = "wood", name = "The Wood Wakes", text = "turns every tree in the clearing against you", power = 11, weight = 8, target = "all" } } } },
		barks = { start = { "You walk like them. Like people looking for a door." }, hurt = { "*a hiss through her teeth*" }, phase = { "*leaves falling, all at once*" } },
	},
	-- B: the frozen camp, and the deep forge
	hc_white_sow = {
		name = "The White Sow", title = "Matriarch of a B-rank ice cavern", enemy = "gate_b",
		hp = 375, coins = 3, base = 23, coinPower = 6, temper = "brute",
		cause = "Killed by a great white bear in a cavern of ice",
		moves = {
			{ id = "maul", name = "Maul", text = "rears up out of the ice and comes down on you", power = 20, weight = 10, heavy = true },
			{ id = "quake", name = "Ice Quake", text = "slams the floor, and the cavern's icicles come down", power = 10, weight = 5, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "The Sow roars, and frost climbs over her like armor.", base = 4, power = 4 } },
		barks = { start = { "*a roar that cracks the ice*" }, hurt = { "*a pained bellow*" }, phase = { "*the cold deepens*" } },
	},
	hc_hrodmar = {
		name = "Hrodmar Ashbeard", title = "Forge-lord of a B-rank deep hall", enemy = "gate_b",
		hp = 370, coins = 3, base = 24, coinPower = 6, temper = "brute",
		cause = "Killed by a dwarf forge-lord settling an old account",
		moves = {
			{ id = "hammer", name = "Ledger Hammer", text = "brings down a hammer that glows like a furnace", power = 20, weight = 10, heavy = true, status = "burn" },
			{ id = "guard", name = "Shield Line", text = "and his axe-guards lock shields and drive forward", power = 10, weight = 6, target = "all", status = "tremor" },
		},
		phases = { { at = 0.4, line = "Hrodmar strikes his anvil. The runes along the walls catch fire.", base = 4, power = 4, moves = { { id = "runes", name = "Rune-fire", text = "sets the whole forge burning", power = 13, weight = 7, target = "all", status = "burn" } } } },
		barks = { start = { "Accounts are accounts, Hunter." }, hurt = { "*a grunt behind the beard*" }, phase = { "*the forge roars*" } },
	},
	-- A: the sunken stair, and the ember hall
	hc_sivhra = {
		name = "Sivhra of the Sunken Stair", title = "Matriarch of an A-rank drowned temple", enemy = "gate_a",
		hp = 620, coins = 4, base = 26, coinPower = 8, temper = "cunning",
		cause = "Drowned by a naga matriarch at the bottom of a stair",
		moves = {
			{ id = "trident", name = "Black Trident", text = "strikes with a trident of black coral", power = 28, weight = 10 },
			{ id = "tide", name = "The Tide", text = "sings, and the water in the temple rises to your chest", power = 15, weight = 6, target = "all", status = "sinking" },
		},
		phases = { { at = 0.4, line = "Sivhra coils round the green door and the whole temple starts to flood.", base = 6, power = 6, moves = { { id = "flood", name = "Flood", text = "drags the black water through the temple", power = 20, weight = 8, target = "all", status = "sinking" } } } },
		barks = { start = { "Another one with a stone that points. How tiresome." }, hurt = { "*a hiss like a kettle*" }, phase = { "*the song changes key*" } },
	},
	hc_vathrek = {
		name = "Vathrek, Steward of the Ember Hall", title = "The Warden's steward, in an A-rank lair", enemy = "gate_a",
		hp = 630, coins = 4, base = 27, coinPower = 8, temper = "cunning",
		cause = "Burned by a dragon-kin steward who was only doing its job",
		moves = {
			{ id = "quill", name = "Burning Quill", text = "writes a line of fire in the air, and it lands on you", power = 28, weight = 10, status = "burn" },
			{ id = "audit", name = "The Audit", text = "breathes a slow fire across everyone it hasn't counted yet", power = 15, weight = 6, target = "all", status = "burn" },
		},
		phases = { { at = 0.4, line = "Vathrek takes off its spectacles and folds them carefully. Its eyes are furnaces.", base = 6, power = 6, moves = { { id = "lake", name = "The Lake Rises", text = "lifts the lake of fire over the island", power = 21, weight = 8, target = "all", status = "burn" } } } },
		barks = { start = { "Shall we get the unpleasant part over with?" }, hurt = { "*a polite cough of smoke*" }, phase = { "*the lake brightens*" } },
	},
	-- S: the outer door, and the Long Hall
	hc_hrimgar = {
		name = "Hrimgar of the Outer Door", title = "Keeper of an S-rank Gate's outer door", enemy = "gate_s",
		hp = 1080, coins = 4, base = 55, coinPower = 11, temper = "brute",
		cause = "Killed by the giant who kept the outer door",
		moves = {
			{ id = "axe", name = "Door-Axe", text = "brings down an axe the size of a bus", power = 44, weight = 10, heavy = true, status = "tremor" },
			{ id = "snow", name = "Snowfall", text = "shakes the snow off the standing stones onto all of you", power = 25, weight = 6, target = "all", status = "sinking" },
		},
		phases = {
			{ at = 0.55, line = "Hrimgar stands up off his boulder for the first time in a very long time.", base = 6, power = 6 },
			{ at = 0.25, line = "Hrimgar puts his back against the door and dares you to move him.", base = 8, power = 8, moves = { { id = "avalanche", name = "Avalanche", text = "brings the whole snowfield down on the raid", power = 33, weight = 9, target = "all", status = "tremor" } } },
		},
		barks = { start = { "Nobody has ever wanted to go in." }, hurt = { "*a bellow that cracks the ice*" }, phase = { "*he stands taller*" } },
	},
	hc_warden = {
		name = "The Warden of the Long Hall", title = "What keeps everything an S-rank Gate's closing leaves behind", enemy = "gate_s",
		hp = 1100, coins = 4, base = 55, coinPower = 11, temper = "cunning",
		cause = "Filed away by the Warden of the Long Hall",
		moves = {
			{ id = "keys", name = "Ten Thousand Keys", text = "throws a storm of keys that lock wherever they land", power = 44, weight = 10, heavy = true },
			{ id = "file", name = "File Away", text = "reaches for everyone it hasn't cataloged yet", power = 25, weight = 6, target = "all", status = "sinking" },
		},
		phases = {
			{ at = 0.55, line = "The shelves of the Long Hall start to move, closing in like the pages of a book.", base = 6, power = 6 },
			{ at = 0.25, line = "The Warden opens its chest. Inside is nothing but locks.", base = 8, power = 8, moves = { { id = "lockdown", name = "Lockdown", text = "locks the hall, and everything in it, all at once", power = 34, weight = 9, target = "all", status = "sinking" } } },
		},
		barks = { start = { "You are not on my list." }, hurt = { "*a sound of keys falling*" }, phase = { "*every lock in the hall turns*" } },
	},
}
for id, b in CHAPTER_BOSSES do
	BOSSES[id] = b
end

-- ── THE STAGES OF A RAID (Engine/Battle's raid mode) ─────────────────────────
-- Before a boss room there are the Gate's halls, and a Dungeon Break is fought in a street.
-- Each is fought like a boss (Health, moves, a second wind) under the name of the Gate's own
-- monsters (the incident's {gMonster}: the card's `stageName`). These are their numbers by
-- rank: a rank's ordinary monsters (Engine/HunterWorld.FOE), with less Health than its boss.
local RANK = { "e", "d", "c", "b", "a", "s" }
local BOSS_HP = { 100, 160, 230, 370, 620, 1050 }
local BOSS_HIT = { 6, 9, 14, 20, 28, 44 }
local FOE = { { 4, 2, 3 }, { 8, 2, 4 }, { 13, 3, 5 }, { 19, 3, 6 }, { 28, 4, 8 }, { 42, 4, 11 } } -- base, coins, coin power
-- how long and how hard a rank's halls are, against its boss (tests/raidmode_check prints what
-- that comes to: how often a Hunter of the rank with middling stats and a plain weapon clears
-- the raid alone)
local HALLS = { 1.3, 1.3, 1.0, 1.0, 1.4, 0.66 }
for r = 1, 6 do
	local L = RANK[r]
	local base, coins, coinPower = FOE[r][1], FOE[r][2], FOE[r][3]
	local hf = HALLS[r]
	local word = (if r == 1 or r == 5 or r == 6 then "an " else "a ") .. string.upper(L) .. "-rank Gate"
	BOSSES["halls_" .. L] = {
		name = "The Gate's monsters", title = "The halls of " .. word, kind = "halls", enemy = "gate_" .. L,
		hp = math.floor(BOSS_HP[r] * 0.45 * hf), coins = coins, base = math.max(1, math.floor(base * 0.75 * math.sqrt(hf) + 0.5)), coinPower = coinPower, temper = "quick",
		cause = "Killed in the halls of a Gate",
		moves = {
			{ id = "rush", name = "Rush", text = "come at you in a rush", power = math.ceil(BOSS_HIT[r] * 0.55 * hf), weight = 10 },
			{ id = "swarm", name = "From Both Sides", text = "pour in from both sides", power = math.ceil(BOSS_HIT[r] * 0.35 * hf), weight = 5, target = "all" },
			{ id = "ambush", name = "Ambush", text = "drop out of the dark behind the line", power = math.ceil(BOSS_HIT[r] * 0.8 * hf), weight = 3, heavy = true },
		},
		phases = { { at = 0.5, line = "The noise has brought the rest of the nest.", base = 1, power = 1 } },
		barks = { start = { "*movement in the dark ahead*" }, hurt = { "*shrieks, falling back*" }, phase = { "*more of them*" } },
	}
	BOSSES["break_" .. L] = {
		name = "The Gate's monsters", title = "A Dungeon Break", kind = "break", enemy = "gate_" .. L,
		hp = math.floor(BOSS_HP[r] * 0.6), coins = coins, base = base, coinPower = coinPower, temper = "brute",
		cause = "Killed fighting a Dungeon Break",
		moves = {
			{ id = "charge", name = "Charge", text = "come down the street at you", power = math.ceil(BOSS_HIT[r] * 0.7), weight = 10 },
			{ id = "scatter", name = "Everywhere at Once", text = "go for everyone at once", power = math.ceil(BOSS_HIT[r] * 0.4), weight = 5, target = "all" },
			{ id = "pounce", name = "Over the Cars", text = "come over a parked car at you", power = math.ceil(BOSS_HIT[r] * 0.95), weight = 3, heavy = true },
		},
		phases = { { at = 0.45, line = "More of them come out of the Gate behind the first.", base = 1, power = 2 } },
		barks = { start = { "*sirens, and something answering them*" }, hurt = { "*a howl, down the block*" }, phase = { "*the Gate flares*" } },
	}
end

-- ── MID-BOSSES (the walked Gate: server/HunterLive/Dungeon.luau) ──────────────
-- From B-rank up, a raid walked into has a room half way down (two, at S) held by a named elite
-- of the place: mid_<theme>, kind "midboss". It isn't on any card: the walked Gate reads its name,
-- its title and the monster that stands for it (`monster`, a Hunter/Monsters kind; `scale`), and
-- makes it half a boss of the Gate's rank. The numbers below are only there so that anything
-- that reads a boss can read one (a B-rank Gate's halls, a little tougher).
local MID = {
	cavern = { "Old Gristle", "Keeper of the Warren's middle deep", "troll_elder", "brute", "Brought down by an old troll in the middle of a cave" },
	mine = { "Foreman Skrit", "Boss of the night shift", "kobold_foreman", "quick", "Brought down by a kobold foreman who wanted the shift finished" },
	nest = { "The Weaver Below", "Spinner of the brood's larder", "weaver_spider", "cunning", "Caught in the larder of a spider nest" },
	fort = { "Grukk Twice-Scarred", "Captain of the gate watch", "orc_warchief", "brute", "Brought down by the captain of an orc war camp's watch" },
	crypt = { "Sir Ashlow, Who Kept Watch", "Knight of the long vigil", "grave_knight", "cunning", "Brought down by a knight who never stopped standing guard" },
	ruin = { "Sethra of the Colonnade", "Guardian of the drowned stair", "naga_myrmidon", "cunning", "Pulled under in a drowned temple" },
	grove = { "Greymane", "Alpha of the lantern wood", "wolf_alpha", "quick", "Run down by a wolf pack in a forest with no sky" },
	ice = { "Old Frostback", "The bear in the ice wall", "ice_bear_alpha", "brute", "Mauled by a great bear in a hall of ice" },
	forge = { "Brannoc Cinderjaw", "Champion of the anvil gate", "dwarf_berserker", "brute", "Brought down by a dwarf champion at a forge's gate" },
	hive = { "The Amber Sentinel", "Warden of the brood cells", "ant_royal_guard", "brute", "Brought down by a hive's royal guard" },
	throne = { "Vael the Unsleeping", "Sworn blade of the black tower", "demon_knight", "cunning", "Cut down by a demon knight halfway up a tower" },
	snowfield = { "Hrava Whitestep", "First hunter of the white waste", "ice_elf_hunter", "quick", "Hunted down on a snowfield by an ice elf" },
	ridge = { "Stormcall", "Herald of the eyrie", "thunderbird", "quick", "Struck down by a storm bird over an eyrie" },
	lair = { "Ember-Sworn Kaldra", "Knight of the hoard", "dragonkin_knight", "brute", "Burned down by a dragon-kin knight guarding a hoard" },
}
-- (every other kind of place's: DungeonTypes.luau names its mid-boss and the monster for it)
local Types = require(script.Parent:WaitForChild("DungeonTypes"))
local TEMPER = { "brute", "cunning", "quick" }
for i, t in Types.list do
	if t.mid and not MID[t.id] then
		local place = string.gsub(t.name, "^The ", "the ")
		MID[t.id] = { t.mid.name, t.mid.title, t.mid.monster, TEMPER[i % 3 + 1], string.format("Brought down by %s in %s", t.mid.name, place), t.mid.scale }
	end
end

-- ── THE PLACES' OWN BOSSES (tb_<place>_<rank letter>) ─────────────────────────
-- Every kind of place in DungeonTypes.luau has its own boss, at every rank it opens at that none
-- of the bosses above already lives at: the walked Gate of that place meets it (server/HunterLive/
-- Dungeon swaps the card's boss for the place's), and a Gate fought in turns can name it. The
-- numbers are the rank's, with its others' (tests/monsters_check holds the band).
local TB = {
	{ hp = 100, coins = 2, base = 6, coinPower = 3, p1 = 6, p2 = 4, pb = 1, pp = 2 },
	{ hp = 160, coins = 2, base = 9, coinPower = 4, p1 = 9, p2 = 5, pb = 2, pp = 2 },
	{ hp = 235, coins = 3, base = 14, coinPower = 5, p1 = 14, p2 = 7, pb = 3, pp = 3 },
	{ hp = 370, coins = 3, base = 24, coinPower = 6, p1 = 20, p2 = 10, pb = 4, pp = 4 },
	{ hp = 620, coins = 4, base = 26, coinPower = 8, p1 = 28, p2 = 15, pb = 6, pp = 6 },
	{ hp = 1050, coins = 4, base = 55, coinPower = 11, p1 = 44, p2 = 25, pb = 6, pp = 6 },
}
for i, t in Types.list do
	if t.boss then
		for _, r in Types.ownBossRanks(t) do
			local tb = Types.ownBoss(t, r)
			local n = TB[r]
			local m1, m2 = tb.moves[1], tb.moves[2]
			local phases = { { at = 0.4, line = tb.phase, base = n.pb, power = n.pp } }
			if r >= 6 then
				phases = {
					{ at = 0.55, line = tb.phase, base = n.pb, power = n.pp },
					{ at = 0.25, line = tb.name .. " stops holding anything back.", base = 8, power = 8, moves = { { id = m2.id .. "_all", name = m2.name .. ", Unleashed", text = m2.text, power = 33, weight = 9, target = "all", status = m2.status } } },
				}
			end
			BOSSES[Types.bossId(t.id, r)] = {
				name = tb.name, title = tb.title, enemy = "gate_" .. RANK[r],
				hp = n.hp, coins = n.coins, base = n.base, coinPower = n.coinPower, temper = TEMPER[(i + r) % 3 + 1],
				cause = tb.cause, place = t.id,
				moves = {
					{ id = m1.id, name = m1.name, text = m1.text, power = n.p1, weight = 10, status = m1.status, heavy = if r >= 3 then true else nil },
					{ id = m2.id, name = m2.name, text = m2.text, power = n.p2, weight = 6, target = "all", status = m2.status },
				},
				phases = phases,
				barks = { start = { tb.start or "*it turns to face you*" }, hurt = { tb.hurt or "*a snarl*" }, phase = { "*it comes on harder*" } },
			}
		end
	end
end

for theme, m in MID do
	BOSSES["mid_" .. theme] = {
		name = m[1], title = m[2], kind = "midboss", enemy = "gate_b", monster = m[3], scale = m[6] or 1.55,
		hp = math.floor(BOSS_HP[4] * 0.6), coins = 3, base = 17, coinPower = 6, temper = m[4],
		cause = m[5],
		moves = {
			{ id = "strike", name = "Heavy Blow", text = "puts everything it has into one blow", power = 16, weight = 10, heavy = true },
			{ id = "rally", name = "Rally", text = "calls the room's pack in around it", power = 8, weight = 5, target = "all" },
		},
		phases = { { at = 0.5, line = m[1] .. " stops testing you.", base = 2, power = 2 } },
		barks = { start = { "*it steps out to meet you*" }, hurt = { "*a snarl*" }, phase = { "*it comes on harder*" } },
	}
end

-- the class trials' keepers (Bosses_Trials.luau: the sealed Gates behind a class upgrade)
for id, def in require(script.Parent:WaitForChild("Bosses_Trials")) do
	if BOSSES[id] == nil then
		BOSSES[id] = def
	end
end
-- the world's story: the arcs', the disasters' abroad and the city's Breaks' bosses (Bosses_World.luau)
for id, def in require(script.Parent:WaitForChild("Bosses_World")) do
	if BOSSES[id] == nil then
		BOSSES[id] = def
	end
end
-- the Night Carnival's host (Bosses_Carnival.luau)
for id, def in require(script.Parent:WaitForChild("Bosses_Carnival")) do
	if BOSSES[id] == nil then
		BOSSES[id] = def
	end
end
-- the Measure's own (Bosses_Measure.luau; the story: MeasureArc.luau)
for id, def in require(script.Parent:WaitForChild("Bosses_Measure")) do
	if BOSSES[id] == nil then
		BOSSES[id] = def
	end
end
-- THE SYSTEM (Bosses_System.luau; its Gate: BeneathGate.luau)
for id, def in require(script.Parent:WaitForChild("Bosses_System")) do
	if BOSSES[id] == nil then
		BOSSES[id] = def
	end
end

return BOSSES
