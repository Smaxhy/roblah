--[[
	THE KINDS OF DUNGEON (BitLeveling, ORIGINAL): every place a Gate can open onto, as data. Pure
	data and a few small functions, shared: the server builds each one from parts
	(server/HunterLive/DungeonBuilder and its Themes/ folder: the walls, the light, the set pieces),
	the world sim picks one for every Gate it opens (Engine/HunterWorld via pack.hunterWorld.dungeons:
	by rank, by where the Gate opened, by how rare the place is, and whether it fits a Red Gate or a
	Double Dungeon), the city's Gates are tinted by it (client/GateVfx), the raid card and the news
	name it, the codex has a page for each (LoreExtra), and Bosses/BossScenes make each one's own
	boss and mid-boss from it.

		DungeonTypes.list                 every type, in order (the first fifteen are the original places)
		DungeonTypes.byId[id]             one type
		DungeonTypes.LAYOUTS              the ways a Gate's rooms can be laid out (DungeonBuilder.plan)
		DungeonTypes.pick(inc, rand)      a type for an incident { rank, kind, place } (rand() -> 0..1)
		DungeonTypes.bossFor(id, rank, red) the boss of a type's Gate at a rank (Bosses.luau id), or nil
		DungeonTypes.bossId(id, rank)     the id of a type's own generated boss at a rank
		DungeonTypes.cardLine(id)         a sentence for a raid card: what the scouts saw inside
		DungeonTypes.gateLook(id)         { swirl, rim, glow = Color3, hint = string }: the Gate's own colours

	A type:
	  name     the place, as a title ("The Coral Grotto")       kind  what it is, for a sentence
	  lore     one line for the codex and the cards              ranks the Gate ranks it opens at (1 E .. 6 S)
	  rarity   how often it is chosen against the others (1 ordinary, under 0.5 rare)
	  places   where in the world it is likelier ({ coast = 3 }: the HunterWorld place ids), urban:
	           only in the city (a subway line), wild: never in the city
	  red, double  whether a Red Gate or a Double Dungeon can be one
	  families the Bestiary families that live there (Hunter/Monsters), foes: them, in words
	  layouts  how its rooms are laid out (the first is the commonest)
	  hazard   its hazard, in words (DungeonBuilder.HAZARDS[id] is the rule)
	  mid      { name, title, monster }: the named elite half way down (Bosses.luau mid_<id>)
	  boss     its own boss (Bosses.luau tb_<id>_<rank letter>, one per rank it opens at):
	           { name, title, kind (a Monsters kind), tall (studs), scale (tall / the model's height),
	             cause, moves = { { id, name, text, status? }, { ..., all } }, phase = a line,
	             start, hurt }; bosses = { [rank] = an existing boss id } where one already lives there
	  gate     { swirl, rim, hint }: the colour of its Gate's arms and rim (r, g, b) and what clings to
	           the rim (client/GateVfx.HINTS)

	Nothing here is a canon place: no canon dungeon, no canon temple, no canon castle.
]]

local DungeonTypes = {}

DungeonTypes.LAYOUTS = {
	linear = "A chain of halls, one after another, to the boss.",
	branch = "The way forks: two halls side by side, pick one (the other may hold a hoard), and they meet again.",
	descent = "Down: every hall lower than the last, by long stairs and ramps.",
	climb = "Up: the halls stacked one above another, a stair up the outside of each to the next.",
	arena = "One great floor: round after round of the place's monsters, then its boss comes down into it.",
	maze = "A grid of small rooms: one way through, and dead ends that keep what they keep.",
	gauntlet = "Long trapped runs against the clock between the fights.",
	islands = "Floors of floating platforms over nothing: fall, and it costs you, and puts you back where you stood.",
	rush = "A run of named champions, one after another, before the boss (A and S only).",
	hub = "A great hall with a wing behind every door: take them in any order, and the last one opens the way on.",
	loop = "Halls that lead round in a ring: the last one opens a short way back to the first.",
	field = "One huge open cave: many grounds, no walls between them, and several ways to the boss.",
	shaft = "Down a well: clear a floor, its hatch opens, and you drop to the next.",
}

local RANK_LETTER = { "e", "d", "c", "b", "a", "s" }

-- a boss's moves: { id, name, text, status? } (the second hits everyone)
local function mv(id: string, name: string, text: string, status: string?): any
	return { id = id, name = name, text = text, status = status }
end

local list = {
	-- ══ the original places (server/HunterLive/DungeonBuilder.luau's own fifteen) ═══════════════
	-- (`bosses`: the original bosses that live there, by rank; `redBosses`: a Red Gate's, by its
	-- true rank; `boss`: the place's own, for the ranks neither covers)
	{
		id = "cavern", name = "The Crystal Warren", kind = "a limestone cave grown through with mana crystal",
		lore = "Limestone that drips, stalactites like teeth, and crystal growing out of every wall: the commonest Gate there is, and the first most Hunters ever walk into.",
		ranks = { 1, 2 }, rarity = 1.4, places = { mountain = 2, park = 1.4, construction = 1.2 }, red = true, double = true,
		foes = "goblins, cave vermin and the slimes of the deep pools", layouts = { "field", "linear", "descent", "shaft" }, hazard = "Falling rocks",
		bosses = { [1] = "goblin_chief" }, redBosses = { [1] = "bat_matriarch" },
		boss = {
			name = "Gristlejaw", title = "The troll at the bottom of the warren", kind = "troll", tall = 14, cause = "Eaten by the troll of a crystal warren",
			moves = { mv("club", "Stalagmite Club", "swings a stalagmite it pulled out of the floor", "tremor"), mv("stamp", "Stamp", "stamps, and the crystals rain down from the roof") },
			phase = "Gristlejaw's wounds close over, crusted with crystal.", start = "*a wet snuffling in the dark*", hurt = "*a grunt*",
		},
		gate = { swirl = { 70, 170, 255 }, rim = { 150, 225, 255 }, hint = "shards" },
	},
	{
		id = "mine", name = "The Kobold Diggings", kind = "a crystal mine dug by kobolds",
		lore = "Timber frames down a tunnel, rails and carts, lanterns, and seams of crystal the kobolds defend as if they were their young.",
		ranks = { 1, 2 }, rarity = 1.1, places = { industrial = 2, construction = 2.4, mountain = 1.5 }, double = true,
		families = { "kobolds", "rollbacks", "vermin" }, foes = "kobold miners and their foreman", layouts = { "shaft", "linear", "descent", "loop" }, hazard = "Falling rocks",
		bosses = { [1] = "kobold_tunnel_boss" },
		boss = {
			name = "The Spoil-Heap Golem", title = "Made of everything the kobolds dug out", kind = "mud_golem", tall = 14, cause = "Buried by a mine's spoil-heap golem",
			moves = { mv("fist", "Rubble Fist", "swings a fist of packed spoil", "tremor"), mv("slide", "Spoil Slide", "collapses into a landslide and pulls itself back up") },
			phase = "The Golem pulls a mine cart into its chest. It's heavier now.", start = "*gravel shifting*", hurt = "*a clatter of stones*",
		},
		gate = { swirl = { 120, 160, 210 }, rim = { 255, 200, 120 }, hint = "sparks" },
	},
	{
		id = "nest", name = "The Brood Caves", kind = "a cave given over to giant spiders",
		lore = "Sheets of web from wall to wall, egg sacs that glow green, and things wrapped and hung from the roof for later.",
		ranks = { 2, 3 }, rarity = 1, places = { forest = 2, park = 1.3 }, double = true,
		foes = "giant spiders and their brood", layouts = { "hub", "descent", "linear" }, hazard = "Poison pools",
		bosses = { [2] = "brood_mother" },
		boss = {
			name = "The Phase Weaver", title = "A spider that is only sometimes there", kind = "phase_spider", tall = 13, cause = "Caught by a phase spider",
			moves = { mv("fangs", "Blink Fangs", "vanishes, and bites from behind you", "bleed"), mv("web", "Webs Everywhere", "is in every corner of the cave at once, spinning", "sinking") },
			phase = "The Weaver flickers, and there are three of her.", start = "*clicking from no direction*", hurt = "*a hiss*",
		},
		gate = { swirl = { 90, 150, 110 }, rim = { 210, 255, 150 }, hint = "threads" },
	},
	{
		id = "fort", name = "The War Camp", kind = "a timber fort inside a cave",
		lore = "A palisade of logs, roof trusses black with smoke, banners and braziers: goblins and orcs build these inside their dungeons, and defend them like home.",
		ranks = { 2, 3 }, rarity = 1, places = { farmland = 1.5, forest = 1.5 }, red = true,
		families = { "orcs", "boars", "hounds" }, foes = "goblin and orc war bands", layouts = { "arena", "hub", "linear" }, hazard = "Spike pits",
		bosses = { [3] = "orc_warlord" }, redBosses = { [2] = "hob_captain" },
		boss = {
			name = "Quartermaster Grubb", title = "Keeper of the fort's stores", kind = "hobgoblin", tall = 14, cause = "Beaten by a hobgoblin quartermaster",
			moves = { mv("spear", "Inventory Spear", "jabs with a spear it has signed out to itself", "bleed"), mv("stores", "Open the Stores", "kicks open the stores, and the whole garrison arms itself") },
			phase = "Grubb puts on the good armor.", start = "*a bark of orders*", hurt = "*an outraged yelp*",
		},
		gate = { swirl = { 110, 140, 210 }, rim = { 255, 160, 90 }, hint = "flames" },
	},
	{
		id = "crypt", name = "The Bone Vaults", kind = "a crypt under a kingdom that is gone",
		lore = "Vaults on square piers, stone coffins down the walls, candles that never burn down: the dead here keep the order they kept alive.",
		ranks = { 2, 3, 4 }, rarity = 1, places = { residential = 1.2, mountain = 1.2 }, red = true, double = true,
		families = { "undead", "spiders", "hermits" }, foes = "skeleton soldiers and what commands them", layouts = { "hub", "descent", "linear" }, hazard = "Grave-cold",
		bosses = { [2] = "bone_captain" }, redBosses = { [4] = "wraith_lord" },
		boss = {
			name = "The Ossuary Knight", title = "It guards the deepest vault", kind = "grave_knight", tall = 16, cause = "Cut down in the bone vaults",
			moves = { mv("blade", "Grave Sword", "brings down a sword older than the kingdom", "bleed"), mv("toll", "The Vault Bell", "rings the vault's bell, and the dead fall in behind it", "tremor") },
			phase = "The Knight lifts its visor. There is cold blue fire inside.", start = "*armor creaking upright*", hurt = "*a rattle of bone*",
		},
		gate = { swirl = { 80, 200, 190 }, rim = { 190, 255, 230 }, hint = "bones" },
	},
	{
		id = "ruin", name = "The Drowned Temple", kind = "a temple under black water",
		lore = "Black water over the floor, broken columns, and a light coming up through it from somewhere much deeper.",
		ranks = { 3, 4, 5, 6 }, rarity = 1, places = { riverside = 2.4, coast = 2.4 }, red = true,
		foes = "lizardmen, naga and the golems that keep the altar", layouts = { "linear", "descent", "loop", "hub" }, hazard = "Whirlpools",
		bosses = { [5] = "golem_lord", [6] = "lich_archivist" }, redBosses = { [3] = "naga_matriarch" },
		boss = {
			name = "The Tide Priestess", title = "She sings the water higher", kind = "naga_siren", tall = 14, cause = "Sung under in a drowned temple",
			moves = { mv("song", "Drowning Song", "sings, and your lungs forget the air", "sinking"), mv("tide", "Rising Tide", "lifts the black water to the knee, then the waist") },
			phase = "The Priestess's song changes key. The water answers it.", start = "*singing, under the water*", hurt = "*a splash*",
		},
		gate = { swirl = { 40, 170, 170 }, rim = { 120, 240, 220 }, hint = "bubbles" },
	},
	{
		id = "grove", name = "The Lantern Wood", kind = "a forest with no sky, and a shrine in it",
		lore = "Trunks as thick as houses, a red gate, stone lanterns on a path nobody laid: the forest elves hunt here, and the wolves hunt with them.",
		ranks = { 3, 4 }, rarity = 1, places = { forest = 3, park = 2 },
		foes = "forest elves and their wolves", layouts = { "loop", "branch", "field" }, hazard = "Thorn beds",
		bosses = { [3] = "elf_huntmaster" },
		boss = {
			name = "The Old Wood", title = "The oldest tree, awake", kind = "treant", tall = 19, cause = "Taken by the oldest tree in a lantern wood",
			moves = { mv("branch", "Falling Bough", "brings a bough down like a falling house", "tremor"), mv("roots", "Roots", "and the roots of the wood come up under everyone", "sinking") },
			phase = "The lanterns along the path all go out at once.", start = "*a groan of old wood*", hurt = "*bark splitting*",
		},
		gate = { swirl = { 70, 170, 110 }, rim = { 255, 210, 140 }, hint = "leaves" },
	},
	{
		id = "ice", name = "The Frozen Halls", kind = "a hall cut by cold out of nothing",
		lore = "Pillars of clear ice, icicles the length of a car, and a waterfall frozen as it fell. The great bears sleep in the walls.",
		ranks = { 3, 4 }, rarity = 1, places = { mountain = 2.5 }, red = true,
		foes = "ice bears and frost wolves", layouts = { "linear", "descent", "hub" }, hazard = "Ice slicks",
		bosses = { [4] = "frost_bear" },
		boss = {
			name = "The Rime Troll", title = "It sleeps inside the frozen fall", kind = "frost_troll", tall = 15, cause = "Frozen by a troll in a hall of ice",
			moves = { mv("claw", "Frozen Claws", "rakes you with claws of ice", "bleed"), mv("breath", "Rime Breath", "breathes, and frost crawls over everyone", "sinking") },
			phase = "The Troll's wounds freeze shut.", start = "*ice cracking off a body*", hurt = "*a growl*",
		},
		gate = { swirl = { 120, 200, 255 }, rim = { 230, 248, 255 }, hint = "snow" },
	},
	{
		id = "forge", name = "The Deep Forge", kind = "a dwarven forge under a mountain",
		lore = "Rune pillars, channels of molten metal down the floor, and a furnace that has never once gone out.",
		ranks = { 3, 4 }, rarity = 1, places = { industrial = 2.4, mountain = 1.6 },
		foes = "dwarf shield walls and runesmiths", layouts = { "loop", "linear", "descent" }, hazard = "Lava cracks",
		bosses = { [4] = "forge_lord" },
		boss = {
			name = "Runesmith Halvard", title = "He carves the forge's runes", kind = "dwarf_runesmith", tall = 13, cause = "Branded by a dwarf runesmith",
			moves = { mv("hammer", "Rune Hammer", "strikes with a hammer that leaves its rune behind", "burn"), mv("ward", "The Ward", "lights the runes on the floor under everyone", "burn") },
			phase = "Halvard carves a rune on his own arm. It glows.", start = "Mind the runes.", hurt = "*a curse in a language of stone*",
		},
		gate = { swirl = { 120, 150, 220 }, rim = { 255, 150, 70 }, hint = "sparks" },
	},
	{
		id = "hive", name = "The Hive", kind = "a hive of wax and resin",
		lore = "Walls of amber cells, ribs of resin like the inside of something alive, and a royal chamber at the bottom of it all.",
		ranks = { 4, 5, 6 }, rarity = 0.9, places = { farmland = 2.2, forest = 1.5 },
		families = { "ants", "wasps", "mantises", "beetles", "centipedes", "spiders" }, foes = "giant ants and blade mantises", layouts = { "hub", "shaft", "descent" }, hazard = "Acid pools",
		bosses = { [5] = "hive_matron" },
		boss = {
			name = "The Winged Consort", title = "It guards the royal chamber's door", kind = "winged_ant", tall = 13, hover = 3, cause = "Stung down in a hive",
			moves = { mv("sting", "Sting", "drives a sting like a spear into you", "bleed"), mv("swarm", "The Swarm", "calls the hive's fliers out of every cell") },
			phase = "The Consort's wings blur. The hive hums with it.", start = "*a drone, rising*", hurt = "*a click of mandibles*",
		},
		gate = { swirl = { 220, 160, 60 }, rim = { 255, 210, 110 }, hint = "goo" },
	},
	{
		id = "throne", name = "The Black Tower", kind = "a tower of black marble with a throne at the top",
		lore = "Pillars that go up into the dark, banners, a carpet edged in gold, and a throne someone is still sitting on.",
		ranks = { 5, 6 }, rarity = 0.8, red = true, double = true,
		foes = "dark elves, demons and the knights of an empty court", layouts = { "climb", "rush", "linear", "hub" }, hazard = "Void glyphs",
		bosses = { [6] = "demon_noble" }, redBosses = { [5] = "dark_matriarch", [6] = "hollow_king" },
		boss = {
			name = "The Steward of the Tower", title = "It keeps the tower for its master", kind = "demon_knight", tall = 18, cause = "Turned away by the steward of a black tower",
			moves = { mv("blade", "Black Blade", "draws a blade that drinks the light", "bleed"), mv("court", "Court in Session", "calls the court to order, and the court attacks") },
			phase = "The Steward sits on the throne. The tower bends toward it.", start = "You have no appointment.", hurt = "*armor ringing*",
		},
		gate = { swirl = { 120, 70, 220 }, rim = { 210, 170, 255 }, hint = "runes" },
	},
	{
		id = "snowfield", name = "The White Waste", kind = "a snowfield under a sky that isn't ours",
		lore = "Open snow, dead pines, standing ice with the Gate's light in it, and lights moving in a sky that has no stars.",
		ranks = { 5, 6 }, rarity = 0.9, places = { mountain = 2.2, farmland = 1.3 }, red = true,
		foes = "ice elves, frost giants and their hunting packs", layouts = { "field", "arena", "linear" }, hazard = "Black ice",
		bosses = { [5] = "ice_elf_warchief", [6] = "frost_jarl" },
		gate = { swirl = { 150, 210, 255 }, rim = { 240, 250, 255 }, hint = "snow" },
	},
	{
		id = "ridge", name = "The Eyrie", kind = "a mountain shoulder above the clouds",
		lore = "Spires of rock leaning the way the wind goes, nests of whole branches, and cloud below the rim at dusk.",
		ranks = { 4, 5 }, rarity = 0.9, places = { mountain = 3 }, red = true,
		foes = "harpies and wyverns", layouts = { "loop", "field", "linear" }, hazard = "Rockslides",
		redBosses = { [5] = "wyvern_queen" },
		boss = {
			name = "The Storm-Crow", title = "It rides the wind off the eyrie", kind = "harpy_shrieker", tall = 13, hover = 4, cause = "Swept off an eyrie by a harpy",
			moves = { mv("talons", "Talons", "stoops with talons out", "bleed"), mv("shriek", "Shriek", "shrieks, and the wind takes your feet", "tremor") },
			phase = "The Storm-Crow climbs into the cloud. It doesn't come down the same way.", start = "*a cry on the wind*", hurt = "*feathers*",
		},
		gate = { swirl = { 200, 110, 130 }, rim = { 255, 200, 170 }, hint = "feathers" },
	},
	{
		id = "lair", name = "The Ember Lair", kind = "a dragon's lair of basalt and fire",
		lore = "Columns of basalt round a floor veined with fire, and at the far end a hoard nobody has ever carried out.",
		ranks = { 5, 6 }, rarity = 0.8, places = { mountain = 2 }, red = true,
		families = { "dragonkin", "elementals", "hounds", "drakes", "cinderfolk" }, foes = "dragon-kin and fire drakes", layouts = { "descent", "field", "linear" }, hazard = "Fire in the floor",
		bosses = { [6] = "dragonkin_tyrant" },
		boss = {
			name = "Flamecaller Ashkara", title = "Keeper of the hoard's fire", kind = "dragonkin_flamecaller", tall = 18, cause = "Burned by a dragon-kin flamecaller",
			moves = { mv("flame", "Flame Script", "writes a line of fire across the floor", "burn"), mv("hoard", "The Hoard Burns", "sets the whole hoard alight", "burn") },
			phase = "Ashkara drinks the fire out of the floor.", start = "*the hoard clinks, shifting*", hurt = "*a hiss of embers*",
		},
		gate = { swirl = { 230, 90, 40 }, rim = { 255, 170, 80 }, hint = "flames" },
	},
	{
		id = "street", name = "The Broken Street", kind = "a city street where a Gate broke",
		lore = "Not a dungeon at all: a road in the city, shopfronts, parked cars, and whatever came out of the Gate at the far end.",
		ranks = {}, rarity = 0, foes = "whatever came out of the Gate", layouts = { "linear" }, hazard = "Falling debris", breakOnly = true,
		gate = { swirl = { 90, 150, 255 }, rim = { 170, 210, 255 }, hint = "sparks" },
	},

	-- ══ E and D ═════════════════════════════════════════════════════════════════════════════════
	{
		id = "toybox", name = "The Toy Box", kind = "a playroom built for something very large",
		lore = "Building blocks the size of cars, tin soldiers in ranks, spinning tops and a painted sky: the Association rates it E and still sends Hunters in pairs.",
		ranks = { 1 }, rarity = 0.55, places = { residential = 2.2, park = 1.6, plaza = 1.3 },
		families = { "constructs", "slimes", "elementals", "demons", "gremlins", "marionettes", "foldwings" }, foes = "tin soldiers, bouncing slimes, mischievous imps and gremlins",
		layouts = { "linear", "maze", "hub" }, hazard = "Marble rolls",
		mid = { name = "Captain Tinplate", title = "Commander of the shelf's tin army", monster = "living_armor" },
		boss = {
			name = "The Wind-Up Colossus", title = "The biggest toy in the box", kind = "mud_golem", tall = 14, cause = "Flattened by a giant wind-up toy",
			moves = { mv("stomp", "Clockwork Stomp", "stamps a painted foot down where you were", "tremor"), mv("spring", "Spring Loaded", "uncoils with a twang and bowls through everyone") },
			phase = "The key in its back spins faster and faster.", start = "*a music-box tune, slightly out of tune*", hurt = "*a sproing*",
		},
		gate = { swirl = { 255, 120, 190 }, rim = { 255, 230, 120 }, hint = "blocks" },
	},
	{
		id = "slime", name = "The Slime Caverns", kind = "a cave that is mostly slime",
		lore = "Walls slick and green, pools that wobble when you look at them, and a steady drip from a roof you can't see. Everything sticks.",
		ranks = { 1, 2 }, rarity = 0.9, places = { riverside = 1.6, industrial = 1.4, station = 1.2 },
		families = { "slimes", "vermin", "beetles", "driftjellies", "glimmersnails" }, foes = "slimes of every size and the vermin that live off them",
		layouts = { "maze", "descent", "field" }, hazard = "Acid puddles",
		mid = { name = "The Big Wobble", title = "Something that ate the other slimes", monster = "crowned_slime" },
		boss = {
			name = "The Gelatinous Sovereign", title = "A slime that wears a crown it swallowed", kind = "crowned_slime", tall = 14, cause = "Swallowed by a slime king",
			moves = { mv("engulf", "Engulf", "rolls over you, and you're inside it for a long second", "sinking"), mv("split", "Split", "bursts into a dozen smaller slimes that all go for someone") },
			phase = "It splits in two, and both halves wear the crown.", start = "*a wet, happy sound*", hurt = "*a squelch*",
		},
		gate = { swirl = { 90, 220, 120 }, rim = { 190, 255, 150 }, hint = "goo" },
	},
	{
		id = "market", name = "The Goblin Bazaar", kind = "a goblin market of stolen stalls",
		lore = "Stalls of stolen cloth under strings of lanterns, piles of junk sorted by shine, and a hundred goblins haggling over a single spoon.",
		ranks = { 1, 2 }, rarity = 0.9, places = { street = 1.6, plaza = 1.8, station = 1.3 }, double = true,
		families = { "goblins", "kobolds", "constructs", "gremlins" }, foes = "goblin traders, kobold porters, gremlin pickpockets and a mimic or two",
		layouts = { "maze", "branch", "loop" }, hazard = "Snare traps",
		mid = { name = "Haggler Nib", title = "Keeper of the best stall", monster = "hobgoblin" },
		boss = {
			name = "Grand Peddler Skivvet", title = "Who owns the whole market, and you, if you let it", kind = "goblin_warboss", tall = 14, cause = "Swindled and beaten by a goblin market boss",
			moves = { mv("ledger", "Heavy Ledger", "swings a ledger bound in iron", "tremor"), mv("sale", "Clearance Sale", "throws the whole stock of a stall at everyone") },
			phase = "Skivvet blows a whistle. Every stall closes its shutters and every trader picks up a knife.", start = "Everything has a price!", hurt = "*an offended squawk*",
		},
		gate = { swirl = { 220, 140, 60 }, rim = { 255, 220, 120 }, hint = "coins" },
	},
	{
		id = "mushroom", name = "The Mycelium Wood", kind = "a forest of mushrooms taller than houses",
		lore = "Stems as thick as towers, caps that glow violet and blue overhead, and spores drifting in the air like slow snow. It breathes.",
		ranks = { 1, 2, 3 }, rarity = 1, places = { forest = 2.6, park = 2, farmland = 1.4 }, double = true,
		families = { "plants", "beetles", "slimes", "sporefolk", "gloomhorns", "gourdlings", "glimmersnails" }, foes = "mandrakes, spore shamblers, sporefolk rings and scarab beetles",
		layouts = { "branch", "field", "maze" }, hazard = "Spore clouds",
		mid = { name = "Old Puffcap", title = "The mushroom that walks", monster = "spore_shambler" },
		boss = {
			name = "The Mycelium Mother", title = "The wood's one mind", kind = "spore_shambler", tall = 15, cause = "Overgrown by a mushroom forest's heart",
			moves = { mv("lash", "Root Lash", "lashes out with a root as thick as a leg", "bleed"), mv("bloom", "Spore Bloom", "bursts a cloud of spores across the whole clearing", "sinking") },
			phase = "Every cap in the wood turns to face you.", start = "*the ground breathes in*", hurt = "*a puff of spores*",
		},
		gate = { swirl = { 150, 90, 230 }, rim = { 120, 230, 255 }, hint = "spores" },
	},
	{
		id = "den", name = "The Beast Den", kind = "a warren of dens dug by something big",
		lore = "Burrows of packed earth, straw beds, gnawed bones and claw marks higher than a man: everything that lives here is hungry, and lives in packs.",
		ranks = { 1, 2, 3 }, rarity = 1, places = { forest = 2.4, farmland = 2, mountain = 1.5 },
		families = { "wolves", "boars", "bears", "great_cats", "rollbacks", "woolhorns" }, foes = "wolf packs, boars and the great cats",
		layouts = { "hub", "maze", "branch" }, hazard = "Snares",
		mid = { name = "Scar-Ear", title = "The pack's grey leader", monster = "wolf_alpha" },
		boss = {
			name = "The Den Mother", title = "Every beast in the warren is hers", kind = "cave_bear", tall = 14, cause = "Mauled in a beast den",
			moves = { mv("maul", "Maul", "rears up and rakes you with both forepaws", "bleed"), mv("howl", "Call the Den", "bellows, and the whole warren answers") },
			phase = "The Den Mother stands on her hind legs. She is taller than the den.", start = "*a growl that shakes dust off the roof*", hurt = "*a roar*",
		},
		gate = { swirl = { 170, 120, 80 }, rim = { 240, 200, 140 }, hint = "claws" },
	},
	{
		id = "subway", name = "The Endless Line", kind = "a subway line that never comes out",
		lore = "Tiled platforms, a timetable for trains that never came, fluorescent tubes flickering over rails that run on past the end of the map. An urban Gate, opened under a station.",
		ranks = { 1, 2, 3 }, rarity = 0.8, places = { station = 5, street = 1.2, plaza = 1 }, urban = true,
		families = { "vermin", "centipedes", "slimes", "undead", "gremlins" }, foes = "giant rats, tunnel centipedes, gremlins in the signal boxes and ghouls in work uniforms",
		layouts = { "gauntlet", "linear", "loop" }, hazard = "Live rails",
		mid = { name = "The Night Conductor", title = "Who punches every ticket", monster = "ghoul" },
		boss = {
			name = "The Last Train", title = "A centipede as long as a carriage", kind = "ironback_centipede", tall = 7, cause = "Run down by something in a subway Gate",
			moves = { mv("rush", "Express", "comes down the tunnel at you, all legs", "tremor"), mv("coil", "Wrong Platform", "coils round the whole platform and squeezes", "sinking") },
			phase = "The lights in the tunnel go out, one by one, toward you.", start = "*a train horn, far away*", hurt = "*a screech of metal*",
		},
		gate = { swirl = { 100, 140, 200 }, rim = { 255, 240, 150 }, hint = "sparks" },
	},
	{
		id = "graveyard", name = "The Moonlit Graveyard", kind = "a graveyard under a moon that is too big",
		lore = "Leaning stones in rows, iron railings, dead trees and a mist that comes up to the knee, under a moon three times the size of ours. Nobody is buried here.",
		ranks = { 2, 3, 4 }, rarity = 1, places = { residential = 1.5, farmland = 1.5, forest = 1.3 }, red = true, double = true,
		families = { "undead", "vermin", "lycans", "gourdlings" }, foes = "skeletons, grave hounds, bellringers and the bats in the dead trees",
		layouts = { "maze", "hub", "branch" }, hazard = "Grave mist",
		mid = { name = "The Groundskeeper", title = "Who still tends the graves", monster = "ghoul" },
		boss = {
			name = "The Moonwarden", title = "It keeps the graveyard, and everyone in it", kind = "wraith", tall = 15, hover = 1, cause = "Laid out by a graveyard's warden",
			moves = { mv("lantern", "Grave Lantern", "swings a lantern of cold green fire", "sinking"), mv("rise", "Rise", "knocks on the ground, and the graves open", "tremor") },
			phase = "The moon goes behind a cloud, and the Moonwarden's lantern is the only light left.", start = "*a bell, once*", hurt = "*a hiss like wind through railings*",
		},
		gate = { swirl = { 110, 140, 200 }, rim = { 210, 230, 255 }, hint = "bones" },
	},
	{
		id = "bog", name = "The Mire", kind = "a bog of black water and dead wood",
		lore = "Islands of moss in water the colour of tea, dead trees hung with grey beards, and little lights out over the water that move when you do. Between the islands, the mud has no bottom.",
		ranks = { 1, 2, 3 }, rarity = 0.9, places = { riverside = 2.2, farmland = 1.8, coast = 1.5 }, wild = true,
		families = { "lizardfolk", "trolls", "slimes", "elementals", "shellbacks", "sporefolk", "hermits", "anglers", "glimmersnails" }, foes = "bog toads, lizardmen, moss trolls and snapping turtles",
		layouts = { "islands", "branch", "field" }, hazard = "Sucking mud",
		mid = { name = "Old Moss", title = "The troll under the island", monster = "moss_troll" },
		boss = {
			name = "The Mire Hag-Toad", title = "Queen of the black water", kind = "bog_toad", tall = 13, cause = "Dragged under in a bog Gate",
			moves = { mv("tongue", "Tongue", "snaps out a tongue that drags you in", "sinking"), mv("croak", "The Great Croak", "croaks, and the water itself jumps") },
			phase = "The Hag-Toad swells to twice her size and the lights over the water go out.", start = "*a croak like a cello*", hurt = "*a splash*",
		},
		gate = { swirl = { 90, 130, 80 }, rim = { 200, 230, 120 }, hint = "spores" },
	},
	{
		id = "coral", name = "The Coral Grotto", kind = "a coral grotto under the sea, with air in it",
		lore = "A sea cave with air in it somehow: coral in every colour, kelp standing up in the still water, bubbles rising from the floor. The roof is the sea.",
		ranks = { 1, 2, 3, 4 }, rarity = 0.9, places = { coast = 4, riverside = 2.2 }, wild = true,
		families = { "aquatic", "naga", "shellbacks", "hermits", "anglers", "driftjellies", "glimmersnails", "skyrays" }, foes = "reef crabs, sea turtles, merfolk and the naga who rule them",
		layouts = { "field", "branch", "islands" }, hazard = "Stinging coral",
		mid = { name = "Shellback", title = "The crab that holds the arch", monster = "reef_crab" },
		boss = {
			name = "The Pearl Tyrant", title = "Who keeps the grotto's air", kind = "merfolk_tidecaller", tall = 15, cause = "Drowned in a coral grotto",
			moves = { mv("trident", "Coral Trident", "strikes with a trident grown from living coral", "bleed"), mv("surge", "Tidal Surge", "calls the sea in through the walls", "sinking") },
			phase = "The Pearl Tyrant opens the great clam behind it. The water starts to rise.", start = "*a whale-song, very close*", hurt = "*a rush of bubbles*",
		},
		gate = { swirl = { 40, 200, 200 }, rim = { 255, 150, 170 }, hint = "bubbles" },
	},
	{
		id = "bamboo", name = "The Bamboo Grove", kind = "a grove of bamboo that whispers",
		lore = "Bamboo grown so close it makes walls, stone paths through it, a pond with pale fish in it, mist at knee height. Something always moves just off the path.",
		ranks = { 1, 2, 3 }, rarity = 0.85, places = { park = 2.6, forest = 2, mountain = 1.3 },
		families = { "great_cats", "mantises", "boars", "wasps", "masques", "foldwings" }, foes = "bamboo lynxes, orchid mantises, wasps and razorbacks",
		layouts = { "maze", "branch", "loop" }, hazard = "Bamboo spikes",
		mid = { name = "Silent Stripe", title = "The cat in the stalks", monster = "dusk_panther" },
		boss = {
			name = "The Jade Mantis", title = "It has been praying in the grove for a hundred years", kind = "blade_mantis", tall = 14, cause = "Cut down in a bamboo grove",
			moves = { mv("scythe", "Twin Scythes", "cuts twice before you see it move", "bleed"), mv("rustle", "The Grove Moves", "and every stalk in the grove swings at once") },
			phase = "The Jade Mantis folds its arms. The grove goes perfectly silent.", start = "*bamboo creaking in a wind that isn't there*", hurt = "*a click*",
		},
		gate = { swirl = { 80, 200, 120 }, rim = { 200, 255, 190 }, hint = "leaves" },
	},
	{
		id = "thornmaze", name = "The Thorn Maze", kind = "a hedge maze of briar and red roses",
		lore = "Walls of briar higher than a house, roses that glow red, topiary that wasn't cut into those shapes by anyone. The way through moves when nobody is looking.",
		ranks = { 1, 2, 3, 4 }, rarity = 0.75, places = { park = 2.6, residential = 1.4, farmland = 1.5 },
		families = { "plants", "mantises", "wolves", "wasps", "gloomhorns", "gourdlings" }, foes = "vine lashers, treants, wasps and the mantises in the hedges",
		layouts = { "maze", "branch" }, hazard = "Briar snares",
		mid = { name = "The Gardener", title = "Who prunes the paths", monster = "vine_lasher" },
		boss = {
			name = "The Briar Queen", title = "Heart of the maze", kind = "treant", tall = 18, cause = "Lost in a thorn maze",
			moves = { mv("thorns", "Rose Thorns", "drives a whip of thorns through your guard", "bleed"), mv("close", "The Maze Closes", "and the hedges lean in on everyone", "sinking") },
			phase = "Every rose in the maze opens at once and turns toward you.", start = "*leaves rustling in every direction*", hurt = "*a snap of branches*",
		},
		gate = { swirl = { 200, 50, 80 }, rim = { 120, 200, 90 }, hint = "thorns" },
	},
	{
		id = "burrows", name = "The Sandworm Burrows", kind = "tunnels bored through sand by something enormous",
		lore = "Round tunnels in packed sand, ribbed where something pushed through them, old bones half buried in the floor. Every so often the whole Gate shivers.",
		ranks = { 2, 3, 4 }, rarity = 0.8, places = { construction = 2, coast = 1.6, farmland = 1.3 }, wild = false,
		families = { "centipedes", "scorpions", "beetles", "spiders", "rollbacks" }, foes = "tunnel centipedes, dune stalkers, trapdoor spiders and armored beetles",
		layouts = { "shaft", "descent", "gauntlet" }, hazard = "Sinking sand",
		mid = { name = "Stingtail", title = "The scorpion at the crossing", monster = "sand_scorpion" },
		boss = {
			name = "The Burrowing Maw", title = "What dug the tunnels", kind = "ironback_centipede", tall = 8, cause = "Swallowed in the sandworm burrows",
			moves = { mv("bite", "Grinding Jaws", "comes up under you, jaws first", "bleed"), mv("quake", "Tunnel Quake", "thrashes in the sand until the tunnel shakes", "tremor") },
			phase = "The Maw dives into the sand. The floor goes soft everywhere.", start = "*the floor hums*", hurt = "*a grinding shriek*",
		},
		gate = { swirl = { 210, 170, 90 }, rim = { 255, 220, 150 }, hint = "sand" },
	},
	{
		id = "tomb", name = "The Sand Tomb", kind = "a tomb under a desert",
		lore = "Sandstone halls cut with pictures of a people nobody has heard of, sand pouring from cracks in the roof, gold in the dark, and a long rest that does not want to be broken.",
		ranks = { 2, 3, 4, 5, 6 }, rarity = 1, places = { construction = 1.8, mountain = 1.2, farmland = 1.2 }, red = true, double = true,
		families = { "undead", "scorpions", "beetles", "constructs", "rollbacks", "totems" }, foes = "skeletons, scarabs and sand scorpions",
		layouts = { "descent", "maze", "gauntlet", "hub" }, hazard = "Sand traps",
		mid = { name = "The Tomb Guardian", title = "Who walks the outer halls", monster = "living_armor" },
		boss = {
			name = "The Sun-Wrapped King", title = "He was buried with his army", kind = "grave_knight", tall = 16, cause = "Entombed by a desert king",
			moves = { mv("khopesh", "Hooked Blade", "cuts with a sword curved like a question", "bleed"), mv("sandstorm", "Sandstorm", "lifts the sand of the tomb into a storm", "sinking") },
			phase = "The King's wrappings fall away. There is gold underneath, and it is moving.", start = "Who wakes me?", hurt = "*sand pouring*",
		},
		gate = { swirl = { 230, 190, 80 }, rim = { 255, 230, 160 }, hint = "sand" },
	},
	{
		id = "quarry", name = "The Golem Quarry", kind = "a stone quarry where golems are cut",
		lore = "Terraces cut into a cliff, timber cranes, blocks half carved into shoulders and fists: someone used to quarry golems here. Some of them finished themselves.",
		ranks = { 2, 3, 4 }, rarity = 0.85, places = { construction = 3, mountain = 2.2, industrial = 1.6 },
		families = { "golems", "kobolds", "constructs", "dwarves", "rollbacks" }, foes = "clay golems, kobold cart-rushers, dwarf stonebreakers and the gargoyles on the cranes",
		layouts = { "descent", "shaft", "arena" }, hazard = "Rockfall",
		mid = { name = "Half-Carved", title = "A golem they never finished", monster = "iron_golem" },
		boss = {
			name = "The Foreman Colossus", title = "It cuts the others", kind = "stone_golem", tall = 17, cause = "Crushed in a golem quarry",
			moves = { mv("chisel", "Chisel Fist", "drives a fist shaped like a chisel at you", "tremor"), mv("blocks", "Falling Blocks", "kicks the crane, and the blocks come down") },
			phase = "The Foreman pulls a new arm out of the rock face.", start = "*stone grinding on stone*", hurt = "*chips of stone*",
		},
		gate = { swirl = { 170, 160, 150 }, rim = { 255, 190, 110 }, hint = "sand" },
	},

	-- ══ C and B ═════════════════════════════════════════════════════════════════════════════════
	{
		id = "jungle", name = "The Overgrown Ziggurat", kind = "a stepped pyramid swallowed by jungle",
		lore = "A stepped temple under a green sky, vines thick as arms over carved stone, the jungle so loud you can't hear yourself. It goes up.",
		ranks = { 3, 4 }, rarity = 0.9, places = { forest = 2.6, park = 1.5 }, wild = true, double = true,
		families = { "lizardfolk", "great_cats", "basilisks", "plants", "wasps", "totems" }, foes = "lizardmen, sabre cats, cockatrices and hornets",
		layouts = { "climb", "branch", "loop" }, hazard = "Snare vines",
		mid = { name = "The Feathered Priest", title = "Keeper of the high steps", monster = "lizardman_shaman" },
		boss = {
			name = "The Jaguar King", title = "He sits at the top of the steps", kind = "sabre_cat", tall = 13, cause = "Torn down on a jungle ziggurat",
			moves = { mv("pounce", "Pounce", "drops from the steps onto you", "bleed"), mv("roar", "Jungle Roar", "roars, and the whole jungle goes quiet", "tremor") },
			phase = "The King's spots begin to glow, gold on black.", start = "*a cough-roar from the top of the steps*", hurt = "*a snarl*",
		},
		gate = { swirl = { 60, 190, 90 }, rim = { 255, 210, 80 }, hint = "leaves" },
	},
	{
		id = "manor", name = "The Hollow Manor", kind = "a manor house where nobody has lived for a long time",
		lore = "Wallpaper peeling in long curls, portraits whose eyes have been painted over, chandeliers with dust on the candles, a clock that strikes thirteen. The doors lock themselves.",
		ranks = { 3, 4 }, rarity = 0.85, places = { residential = 3, park = 1.2 }, red = true, double = true,
		families = { "undead", "constructs", "vermin", "marionettes", "masques", "gourdlings" }, foes = "wraiths, ghouls and mimics that look like furniture",
		layouts = { "hub", "maze", "branch" }, hazard = "Cold spots",
		mid = { name = "The Butler", title = "He still answers the bell", monster = "ghoul" },
		boss = {
			name = "The Lady of the House", title = "She never left", kind = "wraith", tall = 15, hover = 1.2, cause = "Never left a haunted manor",
			moves = { mv("grip", "Cold Grip", "takes your wrist in a hand like January", "sinking"), mv("slam", "Every Door at Once", "slams every door in the house", "tremor") },
			phase = "The portraits in the hall all turn to watch.", start = "You're late for dinner.", hurt = "*a sigh from every room*",
		},
		gate = { swirl = { 150, 110, 180 }, rim = { 200, 255, 220 }, hint = "candles" },
	},
	{
		id = "clockwork", name = "The Clockwork Foundry", kind = "a foundry of brass gears that is still running",
		lore = "Gears the size of houses turning in the walls, pistons, pipes hissing steam, conveyor floors: a factory that builds soldiers, still running, with nobody to switch it off.",
		ranks = { 3, 4, 5 }, rarity = 0.85, places = { industrial = 4, construction = 1.6 },
		families = { "constructs", "golems", "dwarves", "gremlins", "orreries" }, foes = "living armor, clockwork hounds, iron golems and gremlin wreckers",
		layouts = { "climb", "gauntlet", "loop" }, hazard = "Steam vents",
		mid = { name = "Unit Seven", title = "The foreman the foundry built", monster = "iron_golem" },
		boss = {
			name = "The Grand Regulator", title = "The foundry's mainspring", kind = "rune_sentinel", tall = 18, cause = "Pressed flat in a clockwork foundry",
			moves = { mv("piston", "Piston Strike", "drives a piston arm into you", "tremor"), mv("steam", "Release Valve", "vents the foundry's steam across the floor", "burn") },
			phase = "Every gear in the foundry reverses.", start = "*a thousand cogs, ticking in time*", hurt = "*a grinding of gears*",
		},
		gate = { swirl = { 200, 150, 70 }, rim = { 255, 210, 140 }, hint = "gears" },
	},
	{
		id = "roots", name = "The World-Tree Roots", kind = "the roots of a tree too big to see",
		lore = "Roots as wide as roads, running up the walls and across the roof, sap glowing in their cracks, fungus lit like lamps. Far above, something drinks from the dark.",
		ranks = { 3, 4, 5 }, rarity = 0.8, places = { forest = 3, park = 2, mountain = 1.5 }, wild = true,
		families = { "plants", "centipedes", "beetles", "forest_elves", "sporefolk", "gloomhorns" }, foes = "treants, rhino beetles, sporefolk and ironback centipedes",
		layouts = { "descent", "shaft", "maze" }, hazard = "Sap pools",
		mid = { name = "Barkhide", title = "The oldest beetle in the roots", monster = "rhino_beetle" },
		boss = {
			name = "The Rootwarden", title = "It keeps the tree from below", kind = "elder_treant", tall = 22, cause = "Taken by the roots of a great tree",
			moves = { mv("crush", "Root Crush", "brings a root down like a falling tree", "tremor"), mv("drink", "Drink", "draws the strength out of the floor and everyone on it", "sinking") },
			phase = "The roots in the roof begin to move.", start = "*a creak that goes on for a long time*", hurt = "*sap spills, glowing*",
		},
		gate = { swirl = { 120, 170, 60 }, rim = { 255, 220, 120 }, hint = "leaves" },
	},
	{
		id = "warcamp", name = "The Iron Warcamp", kind = "an orc war camp on a plain of red dust",
		lore = "Hide tents in rows, war banners on spears, spiked barricades, siege engines half built, and fires big enough to see from the next valley. An army waiting for its order.",
		ranks = { 3, 4, 5 }, rarity = 1, places = { farmland = 2.4, construction = 1.5, mountain = 1.3 }, red = true,
		families = { "orcs", "high_orcs", "ogres", "boars", "hounds" }, foes = "orc war bands, high orcs and ogres",
		layouts = { "arena", "branch", "hub" }, hazard = "Fire pots",
		mid = { name = "Drill-Sergeant Ruk", title = "Who trains the war band", monster = "orc_berserker" },
		boss = {
			name = "Warlord Gorrath Ironhide", title = "Master of the iron camp", kind = "warlord", tall = 17, cause = "Cut down in an orc war camp",
			moves = { mv("axe", "Great Axe", "brings down an axe on a chain", "bleed"), mv("charge", "Sound the Charge", "and the whole camp charges with it", "tremor") },
			phase = "The war drums start. They don't stop.", start = "*war drums*", hurt = "*a bellow of rage*",
		},
		gate = { swirl = { 200, 80, 50 }, rim = { 255, 170, 90 }, hint = "flames" },
	},
	{
		id = "colosseum", name = "The Ancient Colosseum", kind = "an arena where something still holds games",
		lore = "A floor of raked sand ringed by tiers of empty stone seats, arches, banners, iron gates in the walls. A crowd nobody can see roars at every good blow, and goes quiet when you look up.",
		ranks = { 3, 4, 5, 6 }, rarity = 0.8, places = { plaza = 2, park = 1.4 }, red = true,
		families = { "minotaurs", "centaurs", "lizardfolk", "constructs", "marionettes", "masques", "totems" }, foes = "minotaurs, centaurs and gladiator armor",
		layouts = { "arena", "rush", "hub" }, hazard = "Spike traps",
		mid = { name = "The Undefeated", title = "Champion of the sand", monster = "minotaur_raider" },
		boss = {
			name = "The Grand Champion", title = "It has never lost a bout", kind = "minotaur", tall = 17, cause = "Defeated in an ancient colosseum",
			moves = { mv("horns", "Bull Rush", "lowers its horns and comes the length of the arena", "tremor"), mv("crowd", "The Crowd Roars", "and the unseen crowd hurls stones from the stands") },
			phase = "The crowd is on its feet. The Champion raises its axe to them.", start = "*an invisible crowd, roaring*", hurt = "*a bellow, and the crowd boos*",
		},
		gate = { swirl = { 210, 150, 80 }, rim = { 255, 230, 170 }, hint = "sand" },
	},
	{
		id = "drowned", name = "The Drowned City", kind = "a city half under green water",
		lore = "Rooftops and streets of a city nobody built, half under still green water, leaning towers, lamp posts standing in the flood. Fish swim through the shop windows.",
		ranks = { 3, 4, 5, 6 }, rarity = 0.8, places = { riverside = 3, coast = 3 }, double = true,
		families = { "aquatic", "naga", "lizardfolk", "shellbacks", "hermits", "anglers", "driftjellies" }, foes = "merfolk harpooners, kraken spawn, naga and old tortoises",
		layouts = { "islands", "branch", "loop" }, hazard = "Undertow",
		mid = { name = "The Harbourmaster", title = "Who keeps the drowned docks", monster = "lizardman_crocguard" },
		boss = {
			name = "The Kraken Regent", title = "It rules the city from the water", kind = "kraken_spawn", tall = 17, cause = "Pulled under in a drowned city",
			moves = { mv("tentacle", "Tentacle", "wraps a tentacle round you and squeezes", "sinking"), mv("flood", "Flood", "brings the water up over the rooftops") },
			phase = "The Regent drags itself out of the water onto the roofs.", start = "*water slapping against walls*", hurt = "*a splash of ink*",
		},
		gate = { swirl = { 50, 160, 140 }, rim = { 170, 240, 210 }, hint = "bubbles" },
	},
	{
		id = "crevasse", name = "The Glacier Crevasse", kind = "a crack in a glacier, a long way down",
		lore = "Walls of blue ice going up out of sight to a slit of sky, snow bridges over drops with no bottom, and the glacier groaning as it moves.",
		ranks = { 3, 4, 5 }, rarity = 0.85, places = { mountain = 3.4 }, wild = true, red = true,
		families = { "bears", "wolves", "trolls", "elementals", "rimemoths", "woolhorns" }, foes = "frost wolves, frost trolls and ice bears",
		layouts = { "descent", "shaft", "islands" }, hazard = "Crumbling ice",
		mid = { name = "Old Bluefang", title = "The troll in the ice", monster = "frost_troll" },
		boss = {
			name = "The Glacier's Heart", title = "The cold at the bottom of the crack", kind = "frost_elemental", tall = 15, cause = "Frozen at the bottom of a glacier",
			moves = { mv("shard", "Ice Lance", "drives a lance of blue ice through you", "bleed"), mv("groan", "The Glacier Moves", "and the walls of the crevasse close a step", "sinking") },
			phase = "The ice walls crack. Cold pours out of them.", start = "*the glacier groans*", hurt = "*ice cracking*",
		},
		gate = { swirl = { 90, 170, 255 }, rim = { 220, 245, 255 }, hint = "shards" },
	},
	{
		id = "sanctum", name = "The Moonleaf Sanctum", kind = "an elven sanctum of silver trees",
		lore = "White stone arches under silver trees, still pools that hold the moon, runes that glow when you walk past them. Whoever built it meant it to be beautiful, and left it guarded.",
		ranks = { 3, 4 }, rarity = 0.75, places = { forest = 2.6, park = 2.2 },
		families = { "forest_elves", "centaurs", "plants", "gloomhorns", "masques" }, foes = "forest elf moonbows, thornblades, centaurs and treants",
		layouts = { "branch", "climb", "loop" }, hazard = "Moonwells",
		mid = { name = "Warden Ithriel", title = "Keeper of the silver gate", monster = "forest_elf_warden" },
		boss = {
			name = "The Moonleaf Oracle", title = "She has seen you coming", kind = "forest_elf_druid", tall = 15, cause = "Foreseen and defeated in an elven sanctum",
			moves = { mv("moonbeam", "Moonbeam", "calls down a beam of white light", "sinking"), mv("grove", "The Grove Answers", "and the silver trees swing their branches") },
			phase = "The pools in the sanctum all reflect the same moon, and it is full.", start = "I knew you would come.", hurt = "*a chime*",
		},
		gate = { swirl = { 190, 210, 255 }, rim = { 240, 250, 255 }, hint = "leaves" },
	},
	{
		id = "saltflat", name = "The Salt Mirage", kind = "a salt flat that mirrors the sky",
		lore = "White salt to every horizon, a skin of water on it that mirrors the sky perfectly, heat that bends the air, bones bleached white. Distances lie here.",
		ranks = { 3, 4, 5 }, rarity = 0.75, places = { coast = 2, farmland = 1.6, construction = 1.4 },
		families = { "scorpions", "basilisks", "elementals", "centipedes", "hermits", "rollbacks", "skyrays" }, foes = "sand scorpions, basilisks and the things that shimmer",
		layouts = { "arena", "field", "linear" }, hazard = "Brine pits",
		mid = { name = "The Mirage", title = "It is never where it seems", monster = "ghost_mantis" },
		boss = {
			name = "The Salt Basilisk", title = "Its eyes turn things to salt", kind = "basilisk", tall = 12, cause = "Turned to salt on a mirage flat",
			moves = { mv("gaze", "Salt Gaze", "looks at you, and your legs go stiff", "sinking"), mv("tail", "Tail Sweep", "sweeps its tail across the flat", "tremor") },
			phase = "The Basilisk opens its third eye.", start = "*the hiss of wind over salt*", hurt = "*a crack like breaking crust*",
		},
		gate = { swirl = { 200, 220, 240 }, rim = { 255, 250, 240 }, hint = "shards" },
	},
	{
		id = "library", name = "The Ash Library", kind = "a library that burned and kept burning",
		lore = "Shelves up to a roof you can't see, every book ash and still legible, pages drifting in the air like falling leaves, candles that burn grey. The librarians are still at their desks.",
		ranks = { 4, 5, 6 }, rarity = 0.7, places = { residential = 1.4, plaza = 1.5, station = 1.2 }, double = true,
		families = { "undead", "constructs", "elementals", "marionettes", "orreries", "foldwings" }, foes = "skeleton mages, gargoyles and living books",
		layouts = { "maze", "climb", "hub" }, hazard = "Burning pages",
		mid = { name = "The Archivist's Clerk", title = "Who files you away", monster = "skeleton_mage" },
		boss = {
			name = "The Ash Librarian", title = "Silence is enforced", kind = "lich", tall = 17, hover = 1, cause = "Silenced in an ash library",
			moves = { mv("shush", "Silence", "raises one finger, and your voice is gone", "sinking"), mv("pages", "Storm of Pages", "throws the library's burning pages at everyone", "burn") },
			phase = "The Librarian opens the book it was reading. Every candle goes out.", start = "*a page turns*", hurt = "*ash scattering*",
		},
		gate = { swirl = { 160, 140, 120 }, rim = { 255, 180, 110 }, hint = "pages" },
	},
	{
		id = "citadel", name = "The Frozen Citadel", kind = "a castle built of ice by someone who loved winter",
		lore = "Battlements of blue ice, banners frozen stiff on their poles, a stair up through towers of frost, and a court of knights that stand very still until you pass.",
		ranks = { 4, 5 }, rarity = 0.8, places = { mountain = 2.6, coast = 1.2 }, red = true,
		families = { "ice_elves", "trolls", "elementals", "constructs", "bears", "rimemoths" }, foes = "ice elf sentinels, rimesingers, frost trolls and frozen armor",
		layouts = { "climb", "loop", "linear" }, hazard = "Frost glyphs",
		mid = { name = "The Rime Knight", title = "First sword of the citadel", monster = "ice_elf_hunter" },
		boss = {
			name = "The Winter Regent", title = "It sits a throne of ice", kind = "ice_elf_warchief", tall = 18, cause = "Frozen on a citadel's throne",
			moves = { mv("blade", "Frostbrand", "cuts with a blade that leaves frost in the wound", "bleed"), mv("decree", "Winter Decree", "decrees winter, and the hall freezes", "sinking") },
			phase = "The Regent stands from the throne. The citadel's banners crack in the cold.", start = "Kneel, or freeze standing.", hurt = "*ice splintering*",
		},
		gate = { swirl = { 110, 190, 255 }, rim = { 210, 240, 255 }, hint = "snow" },
	},
	{
		id = "lavatube", name = "The Lava Tubes", kind = "tunnels left by rivers of lava",
		lore = "Round tunnels of black glass, lava still running in channels down the floor, cracks in the walls glowing orange. It's hot enough to make a Hunter's armor tick.",
		ranks = { 4, 5 }, rarity = 0.85, places = { mountain = 2.6, industrial = 1.6 }, wild = false,
		families = { "elementals", "golems", "hounds", "slimes", "shellbacks", "cinderfolk" }, foes = "fire elementals, magma slimes, ember hounds and ember tortoises",
		layouts = { "gauntlet", "descent", "field" }, hazard = "Lava cracks",
		mid = { name = "Cinderback", title = "The hound in the flow", monster = "twinhead_hound" },
		boss = {
			name = "The Magma Wyrm-Golem", title = "It is the lava, standing up", kind = "magma_golem", tall = 18, cause = "Burned up in the lava tubes",
			moves = { mv("fist", "Molten Fist", "punches with a fist still running with lava", "burn"), mv("flow", "The Flow", "breaks the channel walls, and the lava comes over the floor", "burn") },
			phase = "The Golem steps into the channel and comes out twice the size.", start = "*the hiss of cooling stone*", hurt = "*a spatter of sparks*",
		},
		gate = { swirl = { 255, 110, 40 }, rim = { 255, 200, 100 }, hint = "flames" },
	},
	{
		id = "cathedral", name = "The Crystal Cathedral", kind = "a cathedral grown out of crystal",
		lore = "Pillars of clear crystal holding up a vault of it, windows of coloured crystal throwing light in every colour across the floor, and a hum that never stops.",
		ranks = { 4, 5, 6 }, rarity = 0.7, places = { plaza = 1.6, mountain = 1.4, park = 1.2 }, double = true,
		families = { "golems", "elementals", "constructs", "glassborn", "masques" }, foes = "crystal golems, mana wisps and gargoyles",
		layouts = { "linear", "climb", "rush", "hub" }, hazard = "Prism beams",
		mid = { name = "The Prism Warden", title = "It catches the light", monster = "crystal_golem" },
		boss = {
			name = "The Choir of Facets", title = "It sings the cathedral's hum", kind = "crystal_golem", tall = 18, cause = "Shattered in a crystal cathedral",
			moves = { mv("beam", "Prism Beam", "focuses the cathedral's light into one beam", "burn"), mv("note", "The High Note", "sings one note, and the crystal answers", "tremor") },
			phase = "Every window in the cathedral turns the same colour.", start = "*a hum, rising*", hurt = "*a chime like breaking glass*",
		},
		gate = { swirl = { 180, 120, 255 }, rim = { 150, 255, 255 }, hint = "shards" },
	},
	{
		id = "obsidian", name = "The Obsidian Labyrinth", kind = "a labyrinth of black glass",
		lore = "Walls of black volcanic glass, polished like mirrors, seams of red light in them, corners sharp enough to cut. Every corridor looks like the last one.",
		ranks = { 4, 5, 6 }, rarity = 0.75, places = { construction = 1.5, industrial = 1.5, mountain = 1.4 }, red = true, double = true,
		families = { "minotaurs", "dark_elves", "basilisks", "cinderfolk" }, foes = "minotaurs, dark elf shadowdancers and crag basilisks",
		layouts = { "maze", "gauntlet", "loop" }, hazard = "Blade floors",
		mid = { name = "The Horned Sentry", title = "It knows every turn", monster = "minotaur_raider" },
		boss = {
			name = "The Labyrinth Lord", title = "The maze was built to keep him in", kind = "minotaur_champion", tall = 20, cause = "Lost in an obsidian labyrinth",
			moves = { mv("axe", "Obsidian Axe", "swings an axe of black glass", "bleed"), mv("walls", "The Walls Turn", "and the labyrinth turns around everyone", "tremor") },
			phase = "The Lord snaps his chain. He has been holding back.", start = "*a bellow down every corridor*", hurt = "*glass cracking*",
		},
		gate = { swirl = { 90, 30, 50 }, rim = { 255, 70, 70 }, hint = "shards" },
	},
	{
		id = "mirror", name = "The Mirror Halls", kind = "halls of mirrors that don't reflect you right",
		lore = "Mirrors in silver frames from floor to roof, a checkered floor that goes on in every reflection, and in some of the mirrors you are a step behind.",
		ranks = { 4, 5 }, rarity = 0.6, places = { plaza = 1.6, residential = 1.4, station = 1.2 }, double = true,
		families = { "constructs", "dark_elves", "spiders", "glassborn" }, foes = "mimics, dark elf spellblades and phase spiders",
		layouts = { "maze", "branch", "loop" }, hazard = "Reflected beams",
		mid = { name = "Your Reflection", title = "It knows your moves", monster = "dark_elf_spellblade" },
		boss = {
			name = "The Silvered Duchess", title = "The fairest one of all", kind = "dark_elf_sorceress", tall = 16, cause = "Trapped behind a mirror",
			moves = { mv("shard", "Mirror Shards", "breaks a mirror and throws it at you", "bleed"), mv("reflect", "Reflection", "and every mirror in the hall hits back", "sinking") },
			phase = "The Duchess steps into a mirror, and out of all of them.", start = "Look at me.", hurt = "*a crack across a mirror*",
		},
		gate = { swirl = { 200, 210, 230 }, rim = { 255, 255, 255 }, hint = "mirror" },
	},
	{
		id = "roost", name = "The Wyvern Roost", kind = "a canyon wall honeycombed with wyvern nests",
		lore = "A red sandstone canyon, its walls full of nest holes, ledges and perches all the way up, clutches of eggs as big as a person, and the beat of wings overhead at all hours.",
		ranks = { 4, 5 }, rarity = 0.8, places = { mountain = 3, coast = 1.4 }, wild = true, red = true,
		families = { "drakes", "harpies", "skyrays" }, foes = "wyverns, crag wyverns, cliff shrikes and a harpy matron",
		layouts = { "climb", "islands", "field" }, hazard = "Dive attacks",
		mid = { name = "Redcrest", title = "The roost's sentry", monster = "fire_drake" },
		boss = {
			name = "The Roost Matriarch", title = "Mother of the canyon", kind = "wyvern", tall = 14, hover = 6, cause = "Dropped from a wyvern roost",
			moves = { mv("talons", "Snatch", "snatches you up and drops you from the ledge", "tremor"), mv("sting", "Barbed Tail", "whips her barbed tail across the ledge", "bleed") },
			phase = "The Matriarch screams, and every wyvern in the canyon takes off.", start = "*wings, a lot of them*", hurt = "*a screech*",
		},
		gate = { swirl = { 220, 110, 70 }, rim = { 255, 200, 140 }, hint = "feathers" },
	},
	{
		id = "skyisle", name = "The Sky Islands", kind = "islands of rock floating over clouds",
		lore = "Islands of rock and grass floating over a sea of cloud, waterfalls pouring off their edges into nothing, chains between them that hold nothing up. Don't look down.",
		ranks = { 4, 5, 6 }, rarity = 0.7, places = { mountain = 2.4, coast = 1.4, plaza = 1 },
		families = { "harpies", "drakes", "elementals", "centaurs", "skyrays", "foldwings" }, foes = "harpies, thunderbirds and storm elementals",
		layouts = { "islands", "climb" }, hazard = "Gusts",
		mid = { name = "Windcaller", title = "Herald of the high islands", monster = "harpy_shrieker" },
		boss = {
			name = "The Thunder Roc", title = "Lord of the sky islands", kind = "thunderbird", tall = 13, hover = 7, cause = "Knocked off a sky island",
			moves = { mv("dive", "Thunder Dive", "dives out of the clouds, crackling", "tremor"), mv("gale", "Gale", "beats its wings, and the wind tries to throw you off") },
			phase = "The clouds below go dark. The Roc's feathers light up.", start = "*a crack of thunder, very near*", hurt = "*a shriek and a flash*",
		},
		gate = { swirl = { 120, 190, 255 }, rim = { 255, 255, 230 }, hint = "feathers" },
	},

	-- ══ A and S ═════════════════════════════════════════════════════════════════════════════════
	{
		id = "giant", name = "The Giant's Hall", kind = "a hall built for giants",
		lore = "A table leg like a tower, a bench you could live under, a hearth like a cave mouth and a bowl you could swim in. The giants are home.",
		ranks = { 5, 6 }, rarity = 0.8, places = { mountain = 2.6, farmland = 1.4 }, red = true,
		families = { "giants", "ogres", "trolls", "woolhorns" }, foes = "hill giants, cinder giants, ogres and trolls",
		layouts = { "arena", "hub", "linear" }, hazard = "Tremors",
		mid = { name = "The Scullion", title = "The giants' kitchen hand", monster = "ogre_warlord" },
		boss = {
			name = "Thane Hallgrund", title = "Lord of the giant's hall", kind = "hill_giant", tall = 26, cause = "Stepped on in a giant's hall",
			moves = { mv("club", "Hearthstone Club", "swings a club made of a whole hearthstone", "tremor"), mv("table", "Clear the Table", "sweeps everything off the great table onto you") },
			phase = "The Thane gets up from the table. The hall shakes with every step.", start = "Who's that, under my table?", hurt = "*a booming grunt*",
		},
		gate = { swirl = { 200, 140, 90 }, rim = { 255, 210, 150 }, hint = "flames" },
	},
	{
		id = "caldera", name = "The Caldera", kind = "the crater of a living volcano",
		lore = "The inside of a volcano, open to an ash-red sky: a lake of lava, islands of black rock in it, ash falling like snow, fire fountaining from the vents.",
		ranks = { 5, 6 }, rarity = 0.75, places = { mountain = 3 }, wild = true, red = true,
		families = { "elementals", "golems", "drakes", "hounds", "shellbacks", "cinderfolk" }, foes = "magma golems, inferno elementals, fire drakes and the tortoise with an island on its back",
		layouts = { "islands", "descent", "field" }, hazard = "Lava geysers",
		mid = { name = "Emberfang", title = "The hound that swims in fire", monster = "twinhead_hound" },
		boss = {
			name = "The Caldera Wrath", title = "The volcano's temper, given a body", kind = "inferno_elemental", tall = 20, cause = "Burned in a volcano's crater",
			moves = { mv("erupt", "Eruption", "erupts, raining fire across the islands", "burn"), mv("wave", "Lava Wave", "sends a wave of lava across the lake", "burn") },
			phase = "The lake of fire starts to rise.", start = "*a rumble from below everything*", hurt = "*a gout of flame*",
		},
		gate = { swirl = { 255, 80, 30 }, rim = { 255, 190, 80 }, hint = "flames" },
	},
	{
		id = "stormpeak", name = "The Storm Peak", kind = "a mountain top inside a thunderstorm",
		lore = "A peak of black rock inside a storm that never ends: lightning every few seconds, iron rods hammered into the rock by someone, rain going sideways, and the climb goes on above the clouds.",
		ranks = { 5, 6 }, rarity = 0.75, places = { mountain = 3.2, coast = 1.3 }, wild = true, red = true,
		families = { "drakes", "elementals", "great_cats", "harpies", "skyrays", "woolhorns" }, foes = "storm wyverns, thunder tigers and storm elementals",
		layouts = { "climb", "islands", "field" }, hazard = "Lightning strikes",
		mid = { name = "Static", title = "The tiger that rides the lightning", monster = "thunder_tiger" },
		boss = {
			name = "The Storm Wyrm", title = "The storm has a heart", kind = "storm_wyvern", tall = 18, hover = 5, cause = "Struck down on a storm peak",
			moves = { mv("bolt", "Lightning Bolt", "breathes a bolt of lightning", "burn"), mv("thunder", "Thunderclap", "claps its wings, and the thunder knocks everyone down", "tremor") },
			phase = "The storm closes in. The Wyrm is everywhere the lightning is.", start = "*thunder, constant*", hurt = "*a crackle*",
		},
		gate = { swirl = { 120, 110, 255 }, rim = { 220, 230, 255 }, hint = "sparks" },
	},
	{
		id = "lichtower", name = "The Lich's Spire", kind = "a spire of black stone where a lich studies",
		lore = "A tower of black stone, floor on floor of it: rings of green fire on the floors, shelves of skulls and jars, a stair that winds up the outside over a drop, and at the top, a study.",
		ranks = { 5, 6 }, rarity = 0.7, places = { mountain = 1.5, residential = 1.2, plaza = 1.2 }, red = true, double = true,
		families = { "undead", "constructs", "elementals" }, foes = "grave knights, skeleton mages and gargoyles",
		layouts = { "climb", "rush", "shaft" }, hazard = "Soul fire",
		mid = { name = "The Apprentice", title = "Who hopes to be next", monster = "skeleton_mage" },
		boss = {
			name = "Magister Vellcroft", title = "It has studied death for a thousand years", kind = "lich", tall = 21, hover = 1.4, cause = "Studied to death by a lich",
			moves = { mv("bolt", "Death's Equation", "writes an equation in the air that ends with you", "sinking"), mv("raise", "Extra Credit", "raises the tower's dead to join the lesson") },
			phase = "The Magister closes its book and takes off its spectacles.", start = "You are interrupting.", hurt = "*a dry laugh*",
		},
		gate = { swirl = { 60, 200, 110 }, rim = { 170, 255, 170 }, hint = "runes" },
	},
	{
		id = "bastion", name = "The Brass Bastion", kind = "a fortress of brass and black iron in a burning land",
		lore = "Walls of brass and black iron, chains thick as trees, fire pits in the courtyards, a red sky that rains ash. The demons here are an army, and this is their gate.",
		ranks = { 5, 6 }, rarity = 0.75, places = { industrial = 1.6, mountain = 1.4 }, red = true, double = true,
		families = { "demons", "hounds", "constructs", "cinderfolk", "orreries" }, foes = "demon soldiers, warhounds and imps",
		layouts = { "climb", "rush", "gauntlet", "hub" }, hazard = "Brimstone vents",
		mid = { name = "Gatekeeper Marrow", title = "Captain of the brass gate", monster = "demon_knight" },
		boss = {
			name = "The Brass Marquess", title = "She holds the bastion for a master nobody has seen", kind = "demon_warlock", tall = 19, cause = "Burned in a brass bastion",
			moves = { mv("chain", "Brass Chains", "binds you in burning chains", "burn"), mv("legion", "The Legion", "calls the bastion's garrison down on everyone") },
			phase = "The Marquess unfurls her wings. The bastion's furnaces roar.", start = "You are trespassing in a war.", hurt = "*a hiss of brimstone*",
		},
		gate = { swirl = { 230, 60, 40 }, rim = { 255, 200, 90 }, hint = "chains" },
	},
	{
		id = "starfall", name = "The Starfall Crater", kind = "a crater where a star came down",
		lore = "A crater of scorched glass under a sky packed with stars, pieces of the fallen star glowing in the slopes, and an aurora that sings faintly. It's still cooling.",
		ranks = { 5, 6 }, rarity = 0.6, places = { farmland = 2, mountain = 1.6, coast = 1.2 }, wild = true,
		families = { "elementals", "golems", "basilisks", "glassborn", "orreries" }, foes = "crystal golems, storm elementals and things made of starlight",
		layouts = { "field", "descent", "arena" }, hazard = "Falling stars",
		mid = { name = "Shardling", title = "A piece of the star that walks", monster = "crystal_golem" },
		boss = {
			name = "The Fallen Star", title = "It came down, and it wants to go back up", kind = "colossus", tall = 24, cause = "Struck by a fallen star",
			moves = { mv("flare", "Stellar Flare", "flares as bright as noon", "burn"), mv("meteor", "Meteor Shower", "calls the rest of the sky down", "tremor") },
			phase = "The Fallen Star rises off the ground. The aurora screams.", start = "*a high, thin singing*", hurt = "*a burst of light*",
		},
		gate = { swirl = { 160, 140, 255 }, rim = { 255, 250, 200 }, hint = "stars" },
	},
	{
		id = "rift", name = "The Void Rift", kind = "a place where the world has come apart",
		lore = "Floating shards of rock and buildings and things that might be either, over a void full of stars that are too close. Gravity has opinions here. Only S-rank Gates open onto it.",
		ranks = { 6 }, rarity = 0.45, places = { plaza = 1.4, construction = 1.4 }, red = true, double = true,
		families = { "elementals", "spiders", "dark_elves", "constructs", "anglers", "driftjellies" }, foes = "phase spiders, void-touched golems and things with no name",
		layouts = { "islands", "rush" }, hazard = "Void tears",
		mid = { name = "The Unravelled", title = "It used to be a Hunter's shadow", monster = "phase_spider" },
		boss = {
			name = "The Hollow Between", title = "What lives in the gap between worlds", kind = "demon_noble", tall = 24, cause = "Lost in a void rift",
			moves = { mv("tear", "Tear", "tears a hole in the air where you're standing", "sinking"), mv("fold", "Fold", "folds the rift, and everyone falls the wrong way", "tremor") },
			phase = "The Hollow Between opens its eyes. All of them.", start = "*a silence so loud it hurts*", hurt = "*a sound like tearing paper*",
		},
		gate = { swirl = { 110, 40, 200 }, rim = { 230, 120, 255 }, hint = "stars" },
	},
	{
		id = "celestial", name = "The Celestial Palace", kind = "a palace of white marble above the clouds",
		lore = "White marble and gold on islands above the clouds, colonnades open to a sky of stars at noon, bridges of light, statues of no one in particular. It is very beautiful, and it does not want guests.",
		ranks = { 6 }, rarity = 0.45, places = { plaza = 1.6, mountain = 1.6, park = 1.2 }, double = true,
		families = { "constructs", "harpies", "centaurs", "elementals", "glassborn", "orreries" }, foes = "rune sentinels, gargoyles and centaur lancers",
		layouts = { "islands", "climb", "rush" }, hazard = "Sunlances",
		mid = { name = "The Herald", title = "It announces you, whether you like it or not", monster = "gargoyle" },
		boss = {
			name = "The Seraph Engine", title = "The palace's guardian, older than its gods", kind = "rune_sentinel", tall = 22, cause = "Judged in a celestial palace",
			moves = { mv("lance", "Sunlance", "throws a lance of light", "burn"), mv("verdict", "Verdict", "passes judgement on everyone in the hall", "sinking") },
			phase = "The Engine's wings unfold, ring by ring, and every ring is lit.", start = "*a chord, held*", hurt = "*a chime*",
		},
		gate = { swirl = { 255, 220, 130 }, rim = { 255, 255, 235 }, hint = "stars" },
	},
}

-- ── the places added since, every rank's (DungeonPlaces.luau: the same form) ──
for _, t in require(script.Parent:WaitForChild("DungeonPlaces"))(mv) do
	table.insert(list, t)
end

-- ── the index, the rank letters, each type's generated boss ids ─────────────────────────────────
DungeonTypes.list = list
DungeonTypes.byId = {}
for i, t in list do
	t.order = i
	DungeonTypes.byId[t.id] = t
	t.rankSet = {}
	for _, r in t.ranks or {} do
		t.rankSet[r] = true
	end
end
DungeonTypes.RANK_LETTER = RANK_LETTER

-- (somebody else at each rank: the row itself reads as the first of them)
for _, t in list do
	local tb = t.boss
	if tb and tb.by then
		for k, v in tb.by[(t.ranks or {})[1]] or {} do
			if tb[k] == nil then
				tb[k] = v
			end
		end
	end
end

-- a type's own generated boss at a rank (Bosses.luau makes one for every rank the type opens at
-- that no boss of the original fifteen already covers)
function DungeonTypes.bossId(id: string, rank: number): string
	return "tb_" .. id .. "_" .. RANK_LETTER[math.clamp(rank, 1, 6)]
end
-- the ranks a type's generated boss is made for
function DungeonTypes.ownBossRanks(t: any): { number }
	local out = {}
	if t.boss then
		for _, r in t.ranks or {} do
			if not (t.bosses and t.bosses[r]) then
				table.insert(out, r)
			end
		end
	end
	return out
end

-- what a type's own boss is at a rank (boss.by[rank]: a place whose boss is somebody else at each)
function DungeonTypes.ownBoss(t: any, rank: number?): any
	local tb = t and t.boss
	return tb and ((tb.by and rank and tb.by[rank]) or tb)
end

-- the boss of a type's Gate at a rank: an original boss that lives there, the type's own, or
-- nil (a Red Gate's: its red boss when it has one for the rank)
function DungeonTypes.bossFor(id: string?, rank: number, red: boolean?): string?
	local t = id and DungeonTypes.byId[id]
	if not t then
		return nil
	end
	rank = math.clamp(math.floor(rank), 1, 6)
	if red and t.redBosses and t.redBosses[rank] then
		return t.redBosses[rank]
	end
	if t.bosses and t.bosses[rank] then
		return t.bosses[rank]
	end
	if t.boss and t.rankSet[rank] then
		return DungeonTypes.bossId(id :: string, rank)
	end
	return nil
end

-- ── picking a type for a Gate ────────────────────────────────────────────────────────────────
-- inc = { rank (what's really inside), kind = "gate" | "red" | "double", place (a HunterWorld
-- place id), urban }. Every type that opens at the rank and fits the kind and the place, weighed
-- by its rarity and how much it likes the place. rand() -> 0..1.
-- inc.plus (1..3): a Gate ABOVE S (DungeonTypes.PLUS): only the places of its own height, and nothing
-- else ever opens onto those. inc.avoid = { id }: kinds this Hunter has just been in (HunterWorld's
-- memory), left out whenever anything else is left.
DungeonTypes.PLUS = {
	{ mark = "S+", line = "Above S: the readings stop at S, and this is past it." },
	{ mark = "SS+", line = "Two marks above S. Most countries have never sent anyone in." },
	{ mark = "SSS+", line = "There is no mark above this one." },
}
-- GATES OF TWO PLACES (B-rank): what can stand in front of a place, the first halls being that place's
-- (all of them roofed: server/HunterLive/DungeonBuilder spec.first)
local BEFORE = {
	crypt = { "manor", "roots" }, ruin = { "roots", "tomb" }, grove = { "ruin", "manor" }, ice = { "crypt", "ruin" }, forge = { "lavatube", "tomb" }, hive = { "roots", "burrows" },
	ridge = { "burrows", "crypt" }, graveyard = { "crypt", "manor" }, coral = { "ruin", "sanctum" }, thornmaze = { "manor", "grove" }, burrows = { "roots", "crypt" }, tomb = { "burrows", "sanctum" },
	quarry = { "burrows", "forge" }, jungle = { "ruin", "roots" }, manor = { "library", "crypt" }, clockwork = { "forge", "manor" }, roots = { "grove", "burrows" }, warcamp = { "burrows", "ruin" },
	colosseum = { "crypt", "tomb" }, drowned = { "coral", "ruin" }, crevasse = { "ice", "ruin" }, sanctum = { "grove", "ruin" }, saltflat = { "tomb", "burrows" }, library = { "manor", "sanctum" },
	citadel = { "crypt", "ruin" }, lavatube = { "forge", "burrows" }, cathedral = { "crypt", "library" }, obsidian = { "lavatube", "forge" }, mirror = { "manor", "library" }, roost = { "ruin", "tomb" },
	skyisle = { "clockwork", "sanctum" },
}
DungeonTypes.BEFORE = BEFORE
function DungeonTypes.firstOf(id: string?, rank: number, seed: number): string?
	local list = id and BEFORE[id]
	local s = math.floor(math.abs(tonumber(seed) or 0))
	if not list or s % 10 >= 7 then
		return nil
	end
	local pick = list[math.floor(s / 10) % #list + 1]
	local t = DungeonTypes.byId[pick]
	return if t and t.rankSet[rank] then pick else nil
end
function DungeonTypes.markOf(rank: number, plus: number?): string
	local p = DungeonTypes.PLUS[plus or 0]
	return if p then p.mark else string.upper(RANK_LETTER[math.clamp(rank, 1, 6)])
end
function DungeonTypes.candidates(inc: any): ({ any }, { number })
	local plus = math.clamp(math.floor(tonumber(inc.plus) or 0), 0, 3)
	local rank = math.clamp(math.floor(tonumber(inc.rank) or 1), 1, 6)
	local kind = inc.kind or "gate"
	local place = inc.place
	local urban = inc.urban == true
	local out, weights = {}, {}
	for _, t in list do
		-- (a Red Gate can open onto a place at the rank of a red boss that lives there)
		local opens = t.rankSet[rank] or (kind == "red" and t.redBosses ~= nil and t.redBosses[rank] ~= nil)
		if t.breakOnly or not opens or (t.plus or 0) ~= plus then
			continue
		end
		if kind == "red" and not t.red then
			continue
		end
		if kind == "double" and not t.double then
			continue
		end
		if t.urban and not urban then
			continue
		end
		if t.wild == true and urban then
			continue
		end
		local w = (t.rarity or 1) * ((t.places and place and t.places[place]) or 1)
		if w > 0 then
			table.insert(out, t)
			table.insert(weights, w)
		end
	end
	return out, weights
end
function DungeonTypes.pick(inc: any, rand: () -> number): string?
	local out, weights = DungeonTypes.candidates(inc)
	if #out == 0 then
		-- (nothing fits that kind of Gate at that rank: any type of the rank)
		out, weights = DungeonTypes.candidates({ rank = inc.rank, kind = "gate", place = inc.place, urban = inc.urban, plus = inc.plus })
	end
	if type(inc.avoid) == "table" and #inc.avoid > 0 then
		local o2, w2 = {}, {}
		for i, t in out do
			if not table.find(inc.avoid, t.id) then
				table.insert(o2, t)
				table.insert(w2, weights[i])
			end
		end
		if #o2 > 0 then
			out, weights = o2, w2
		end
	end
	local total = 0
	for _, w in weights do
		total += w
	end
	if total <= 0 then
		return nil
	end
	local x = rand() * total
	for i, w in weights do
		x -= w
		if x <= 0 then
			return out[i].id
		end
	end
	return out[#out].id
end

-- ── words and colours ────────────────────────────────────────────────────────────────────────
function DungeonTypes.cardLine(id: string?): string
	local t = id and DungeonTypes.byId[id]
	if not t then
		return ""
	end
	-- (its first sentence: a card is read in a breath, the codex page has all of it)
	local first = string.match(t.lore, "^(.-[%.!%?])%s") or t.lore
	if #first > 110 then
		return string.format("Inside: %s.", t.name)
	end
	return string.format("Inside: %s. %s", t.name, first)
end
function DungeonTypes.title(id: string?): string?
	local t = id and DungeonTypes.byId[id]
	return t and t.name or nil
end

-- the Gate's own colours (client/GateVfx): its arms, its rim, its glow, and what clings to the
-- rim. Canon's Gates are blue: every type's swirl is its own colour laid over that blue.
local BLUE = { 60, 120, 255 }
local function c3(t: { number }, k: number?): Color3
	local f = k or 0
	return Color3.fromRGB(math.floor(t[1] + (BLUE[1] - t[1]) * f), math.floor(t[2] + (BLUE[2] - t[2]) * f), math.floor(t[3] + (BLUE[3] - t[3]) * f))
end
function DungeonTypes.gateLook(id: string?): any
	local t = id and DungeonTypes.byId[id]
	if not t or not t.gate then
		return nil
	end
	local g = t.gate
	return { swirl = c3(g.swirl, 0.25), inner = c3(g.rim, 0.1), rim = c3(g.rim), glow = c3(g.swirl, 0.15), hint = g.hint, hintColor = c3(g.rim) }
end

-- ── A DOUBLE DUNGEON, WALKED (ORIGINAL) ────────────────────────────────────────────────
-- Whatever place a Double Dungeon's Gate opens onto, walked it is two floors (server/HunterLive/
-- DungeonBuilder's "double" layout; Dungeon.luau's DOUBLE DUNGEON): the place's own first hall,
-- calm and far too quiet, with a black stone door at its far end; behind it a long stair down
-- to THE HOLLOW BELOW, a floor of its own (its own palette, its own set pieces), which closes
-- behind the party. Its first room posts three rules; following them opens the way on, breaking
-- one is punished. Nothing here is a canon place, a canon temple or a canon rule: no statues
-- that judge, no commandments, nothing that chooses anyone (Events/Saga_Hollow says the same).
--   rules  { id, text (short, for a wall plaque), icon (what's drawn beside it), why (said when
--          it's broken) }      lamps  the lamps' order (rule "lamps")
DungeonTypes.DOUBLE = {
	name = "The Hollow Below",
	first = "The Quiet Hall",
	door = "The Black Door",
	rulesRoom = "The Room of Three Rules",
	lore = "Some Gates have a floor under the floor. Hunters who came back up from one describe the same things: a hall too quiet, a black stone door, a stair down into the cold, and rules written on a wall.",
	-- the Hollow's own look (r, g, b): black stone, a cold light, silver inlay
	palette = {
		floor = { 30, 32, 40 }, wall = { 22, 24, 32 }, roof = { 12, 12, 18 }, trim = { 168, 180, 200 },
		light = { 150, 190, 255 }, glow = { 120, 220, 255 }, moon = { 200, 220, 255 }, star = { 255, 236, 150 }, sun = { 255, 170, 90 },
	},
	rules = {
		{ id = "lamps", text = "Light the lamps in order: moon, star, sun.", icon = "lamps", why = "A lamp was lit out of order." },
		{ id = "bell", text = "When the bell rings, stand still.", icon = "bell", why = "Someone moved while the bell rang." },
		{ id = "watchers", text = "Never strike a watcher.", icon = "eye", why = "Someone struck a watcher." },
	},
	lamps = { "moon", "star", "sun" },
	-- what it gives each Hunter who walks out (opened by each for themselves)
	reward = { name = "The Hollow Cache", minStars = 3, shinyBoost = 10, pay = 4 },
}

return DungeonTypes
