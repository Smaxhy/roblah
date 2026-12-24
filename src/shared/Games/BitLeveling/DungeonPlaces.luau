--[[
	MORE KINDS OF DUNGEON (BitLeveling, ORIGINAL): the places added so that every rank has plenty of
	its own, in DungeonTypes' own form (that file says what each field is; it puts these on the end of
	its list). Each is built by its own module in server/HunterLive/Themes/.

	`like`   the older place whose small tables it shares until it has its own (Hunter/PlaceKin: the
	         sound of the air, how its walls are cut, the camera's stage on a fight card)
	`plus`   a place only a Gate ABOVE S opens onto: 1 S+, 2 SS+, 3 SSS+ (DungeonTypes.PLUS)

	Nothing here is a canon place: no canon dungeon, no canon temple, no canon castle.
]]
return function(mv: (string, string, string, string?) -> any): { any }
	return {
		-- ══ E: small, bright and easy to read ═════════════════════════════════════════════════
		{
			id = "orchard", name = "The Windfall Orchard", kind = "an orchard where the fruit is as big as you are", like = "grove",
			lore = "Rows of fruit trees in a light that never gets later than five in the afternoon. The apples are the size of beach balls, and every so often one lets go.",
			ranks = { 1 }, rarity = 1, places = { farmland = 3, park = 2, residential = 1.3 },
			families = { "gourdlings", "plants", "boars", "wasps", "beetles", "woolhorns" }, foes = "gourd sprouts, mandrakes and piglets after the windfalls",
			layouts = { "branch", "field", "linear" }, hazard = "Windfalls",
			mid = { name = "The Orchard Keeper", title = "It still prunes the trees, and you'll do", monster = "great_gourd" },
			boss = {
				name = "Old Russet", title = "Fattened on a hundred years of fallen fruit", kind = "wild_boar", tall = 11, cause = "Trampled by a boar in an orchard",
				moves = { mv("charge", "Cider Charge", "lowers his head and comes straight through the trees", "tremor"), mv("shake", "Shake the Tree", "slams a trunk, and the whole crop comes down") },
				phase = "Russet finds one more apple. He looks a great deal better.", start = "*crunching, somewhere close*", hurt = "*an offended squeal*",
			},
			gate = { swirl = { 150, 210, 90 }, rim = { 255, 120, 90 }, hint = "leaves" },
		},
		{
			id = "pantry", name = "The Giant's Pantry", kind = "a larder with shelves as high as houses", like = "giant",
			lore = "Cheeses like cartwheels, jars you could stand up in, a ladle for a bridge. Something very big stocks these shelves. Something smaller has been eating from them.",
			ranks = { 1 }, rarity = 0.95, places = { residential = 2.4, plaza = 1.5, farmland = 1.4 },
			families = { "vermin", "beetles", "slimes", "gourdlings", "gremlins", "glimmersnails" }, foes = "rats, beetles in the flour and a slime that was jam",
			layouts = { "maze", "hub", "loop" }, hazard = "Rolling cheeses",
			mid = { name = "The Jam Thing", title = "It was strawberry once", monster = "slime" },
			boss = {
				name = "The Larder King", title = "He has never once been hungry", kind = "giant_rat", tall = 11, cause = "Nibbled to death by the king of a pantry",
				moves = { mv("gnaw", "Gnaw", "goes for your boots with teeth like spades", "bleed"), mv("topple", "Topple the Shelf", "pulls a shelf over, jars and all", "stun") },
				phase = "The Larder King whistles. Everything that lives behind the shelves hears it.", start = "*a very large mouthful, swallowed*", hurt = "*a squeak, embarrassed*",
			},
			gate = { swirl = { 235, 190, 90 }, rim = { 255, 240, 200 }, hint = "coins" },
		},
		{
			id = "luggage", name = "The Lost Luggage Hall", kind = "a station hall full of everything anyone ever left behind", like = "subway",
			lore = "Suitcases stacked to the roof with nobody's name on them, umbrellas by the thousand, and a board of departures for places that aren't there. Some of the luggage has grown legs.",
			ranks = { 1, 2 }, rarity = 0.9, places = { station = 3.4, plaza = 1.5, construction = 1.2 },
			families = { "gremlins", "foldwings", "hermits", "constructs", "marionettes" }, foes = "gremlins in the lockers, hermits in hat boxes and tin soldiers",
			layouts = { "loop", "maze", "gauntlet" }, hazard = "Runaway trolleys",
			mid = { name = "The Porter", title = "It carries everything, for ever", monster = "tin_soldier" },
			boss = {
				name = "Unclaimed Item No. 9", title = "Nobody came for it, so it is coming for somebody", kind = "mimic", tall = 12, cause = "Packed away by a piece of luggage",
				moves = { mv("snap", "Snap Shut", "opens, and shuts on whatever is in front of it", "bleed"), mv("spill", "Spill", "throws everything in it across the hall", "stun") },
				phase = "The straps go, one after another. There is a great deal more of it inside.", start = "*two brass clasps, clicking open*", hurt = "*leather, creaking*",
			},
			gate = { swirl = { 90, 150, 190 }, rim = { 230, 170, 90 }, hint = "blocks" },
		},
		{
			id = "lilypond", name = "The Lily Ponds", kind = "ponds with lilies you can walk on", like = "bog",
			lore = "Warm shallow water, reeds twice your height, lily pads as wide as a room and lights that drift over them in no hurry. It is lovely. Mind the frogs.",
			ranks = { 1, 2 }, rarity = 0.95, places = { riverside = 3, park = 2, coast = 1.5 },
			families = { "aquatic", "driftjellies", "glimmersnails", "anglers", "lizardfolk", "wasps", "beetles" }, foes = "brine crabs, small drifting jellies and one very old toad",
			layouts = { "islands", "field", "branch" }, hazard = "Bursting bubbles",
			mid = { name = "The Heron's Regret", title = "It ate the heron", monster = "anglerfry" },
			boss = {
				name = "Grandfather Croak", title = "He was here before the pond", kind = "bog_toad", tall = 12, cause = "Swallowed by a toad on a lily pad",
				moves = { mv("tongue", "Tongue Lash", "tastes you from the other side of the pond", "sinking"), mv("leap", "Belly Flop", "goes up, and up, and then it is raining toad", "tremor") },
				phase = "Grandfather Croak fills his throat. The whole pond hums.", start = "*a croak you feel in your ribs*", hurt = "*a wet hiccup*",
			},
			gate = { swirl = { 70, 200, 170 }, rim = { 255, 170, 210 }, hint = "bubbles" },
		},
		{
			id = "papergarden", name = "The Paper Garden", kind = "a garden folded out of paper", like = "bamboo",
			lore = "Paper trees, paper hills, paper birds that turn their heads. Somebody folded all of this by hand, one sheet at a time, and left the lanterns lit.",
			ranks = { 1, 2 }, rarity = 0.9, places = { park = 2.2, residential = 1.6, plaza = 1.4 },
			families = { "foldwings", "masques", "marionettes", "skyrays", "elementals", "gremlins" }, foes = "paper sparrows, dolls and masks that giggle",
			layouts = { "hub", "branch", "linear" }, hazard = "Paper cuts",
			mid = { name = "The First Fold", title = "Everything here was made from it", monster = "fold_crane" },
			boss = {
				name = "The Thousandth Crane", title = "It was the last one, and the wish came true", kind = "fold_dragon", tall = 12, hover = 3, cause = "Folded into a paper garden",
				moves = { mv("crease", "Sharp Crease", "folds itself into an edge and comes past you", "bleed"), mv("unfold", "Unfold", "opens out flat across the whole garden, and shuts") },
				phase = "It unfolds. It was folded out of something much larger.", start = "*a rustle, all around you*", hurt = "*a small tear*",
			},
			gate = { swirl = { 250, 230, 210 }, rim = { 230, 70, 70 }, hint = "pages" },
		},

		-- ══ S: places that turn against you ═══════════════════════════════════════════════════
		{
			id = "leviathan", name = "The Swallowed Sea", kind = "the inside of something that swallowed a sea", like = "drowned", shifts = "ribs",
			lore = "Ribs like cathedral arches, a tide that comes in when it breathes, and whole ships, still upright, that never knew. The walls move. You are being swallowed very slowly.",
			ranks = { 6 }, rarity = 0.6, places = { coast = 3, riverside = 1.6 }, red = true,
			families = { "aquatic", "anglers", "driftjellies", "shellbacks", "hermits" }, foes = "abyss serpents, lantern fish the size of vans and what lives in the wrecks",
			layouts = { "shaft", "descent", "field" }, hazard = "Rising bile",
			mid = { name = "The Captain Who Stayed", title = "He is still giving orders to the ship", monster = "palace_hermit" },
			boss = {
				name = "The Tide Within", title = "It swims where the heart should be", kind = "abyss_serpent", tall = 21, cause = "Digested in a swallowed sea",
				moves = { mv("coil", "Coil", "wraps the whole chamber in itself and tightens", "sinking"), mv("swell", "The Swell", "and the sea it swallowed comes back up", "tremor") },
				phase = "The great heart beats, once, and every wreck in the hall lifts off the floor.", start = "*a heartbeat, far too slow*", hurt = "*a shudder through the walls*",
			},
			gate = { swirl = { 170, 50, 90 }, rim = { 120, 230, 220 }, hint = "bubbles" },
		},
		{
			id = "upturned", name = "The Upturned City", kind = "a city hanging upside down", like = "street", shifts = "blocks",
			lore = "You walk on the underside of the sky. Above you hang streets, lit windows, a tram that never fell. People can be seen in the windows, going about their evening. They don't look up.",
			ranks = { 6 }, rarity = 0.55, places = { plaza = 2.4, station = 1.8, residential = 1.6 }, double = true,
			families = { "constructs", "masques", "orreries", "dark_elves", "marionettes" }, foes = "masked officials, brass engines and things that never learned which way is down",
			layouts = { "hub", "loop", "climb" }, hazard = "Falling masonry",
			mid = { name = "The Lamplighter", title = "He walks on the other side of the street", monster = "puppet_keeper" },
			boss = {
				name = "The Mayor of Nowhere", title = "Elected by everyone who ever fell", kind = "masque_of_the_court", tall = 19, hover = 2, cause = "Fell up into an upturned city",
				moves = { mv("decree", "By Decree", "points, and where it points is no longer the floor", "tremor"), mv("turn", "Turn the City", "and for a moment everything in the hall falls the other way", "stun") },
				phase = "The lit windows go out, street by street, toward you.", start = "Order. Order in the square.", hurt = "*a gavel, cracking*",
			},
			gate = { swirl = { 60, 70, 140 }, rim = { 255, 214, 120 }, hint = "mirror" },
		},
		{
			id = "eclipse", name = "The Eclipse Court", kind = "a sun temple under a sun that went out", like = "colosseum", shifts = "dials",
			lore = "A court the size of a stadium, laid out as a sundial. The sun over it is a black disc with a ring of fire round it, and the shadow of the great hand still moves. Nobody has seen what it does at noon.",
			ranks = { 6 }, rarity = 0.6, places = { mountain = 2, plaza = 1.8, coast = 1.3 }, red = true, double = true,
			families = { "orreries", "constructs", "demons", "totems", "great_cats", "hounds" }, foes = "clockwork suns, totem priests and hounds with three heads",
			layouts = { "loop", "rush", "field" }, hazard = "Bands of shadow",
			mid = { name = "The Eleventh Hour", title = "It has been waiting for the twelfth", monster = "eclipse_engine" },
			boss = {
				name = "The Noon That Never Came", title = "The hand has almost reached it", kind = "grand_orrery", tall = 20, hover = 3, cause = "Caught at noon in the Eclipse Court",
				moves = { mv("ray", "The Hand Falls", "brings the shadow of the great hand down across the court", "sinking"), mv("corona", "Corona", "opens the ring of fire round the sun", "burn") },
				phase = "The black disc slides a finger's width. The court fills with white light.", start = "*a tick, as loud as a door*", hurt = "*a gear, skipping*",
			},
			gate = { swirl = { 40, 30, 40 }, rim = { 255, 200, 90 }, hint = "gears" },
		},
		{
			id = "glasswood", name = "The Glass Wood", kind = "a forest turned to glass in one night", like = "mirror", shifts = "shards",
			lore = "Every leaf is still there. A storm went through here once, and what it touched turned to glass, with the birds still in the branches. It rings when you walk. Everything in it hears you.",
			ranks = { 6 }, rarity = 0.6, places = { forest = 3, park = 2, mountain = 1.5 },
			families = { "glassborn", "gloomhorns", "elementals", "spiders" }, foes = "glass sovereigns, stags with dusk in their antlers and storms that never left",
			layouts = { "field", "branch", "islands" }, hazard = "Glass rain",
			mid = { name = "The Woodcutter", title = "One swing would bring it all down", monster = "shard_warden" },
			boss = {
				name = "The Stag in the Lightning", title = "It was struck, and it kept running", kind = "duskcrown_stag", tall = 17, cause = "Run through in a wood of glass",
				moves = { mv("ram", "Shatter Charge", "comes through the trees, and the trees come with it", "bleed"), mv("ring", "The Whole Wood Rings", "strikes the ground once, and every branch lets go", "stun") },
				phase = "Lightning finds it again. It has been waiting for that.", start = "*a chime, then hooves*", hurt = "*glass, splitting along a grain*",
			},
			gate = { swirl = { 140, 220, 230 }, rim = { 250, 250, 255 }, hint = "shards" },
		},

		-- ══ ABOVE S: S+ ═══════════════════════════════════════════════════════════════════════
		{
			id = "worldspine", name = "The World's Spine", kind = "a road along the backbone of something bigger than a country", like = "ridge", plus = 1, shifts = "ribs",
			lore = "A road of bone, each step a vertebra the size of a house, under a sky the colour of old blood. It goes on past the horizon. Whatever it was, a mountain range fell on it and lost.",
			ranks = { 6 }, rarity = 1,
			families = { "undead", "drakes", "giants", "hounds" }, foes = "bone drakes, frost giants and liches come to study it",
			layouts = { "climb", "loop", "field" }, hazard = "Bone spurs",
			mid = { name = "The Marrow Miner", title = "He has been digging for the skull", monster = "cinder_giant" },
			boss = {
				name = "What the World Was Built On", title = "It has felt you walking on it", kind = "bone_drake", tall = 24, hover = 4, cause = "Buried under the World's Spine",
				moves = { mv("breath", "Grave Breath", "breathes out dust from before there were people", "sinking"), mv("shrug", "Shrug", "moves one shoulder, and the road goes with it", "tremor") },
				phase = "One after another, the vertebrae behind you turn over.", start = "*a long grinding, from very far down*", hurt = "*a crack like a cliff going*",
			},
			gate = { swirl = { 200, 190, 160 }, rim = { 190, 40, 40 }, hint = "bones" },
		},
		{
			id = "glasssea", name = "The Still Sea", kind = "a black sea so still you can walk on it", like = "skyisle", plus = 1, shifts = "wrecks",
			lore = "The water doesn't move. Stars above, the same stars below, and between them the ships that tried to cross, standing where they stopped. Something shines up from underneath. It is getting closer.",
			ranks = { 6 }, rarity = 1,
			families = { "anglers", "aquatic", "skyrays", "driftjellies", "shellbacks" }, foes = "deep lanterns, sky mantles and citadels with shells",
			layouts = { "field", "islands", "loop" }, hazard = "Something under the water",
			mid = { name = "The Last Helmsman", title = "Dead ahead, he says. Dead ahead", monster = "isleback_tortoise" },
			boss = {
				name = "The Drowned Moon", title = "It sank, and it has been looking up ever since", kind = "deep_lantern", tall = 22, hover = 3, cause = "Pulled under a sea that never moves",
				moves = { mv("glare", "Moonrise", "rises under you, all light and teeth", "sinking"), mv("tide", "First Tide", "and for the first time in a thousand years the sea moves", "tremor") },
				phase = "The stars in the water go out. Then the ones above.", start = "*a light, under your feet*", hurt = "*ripples, spreading for miles*",
			},
			gate = { swirl = { 30, 50, 110 }, rim = { 210, 230, 255 }, hint = "stars" },
		},

		-- ══ SS+ ═══════════════════════════════════════════════════════════════════════════════
		{
			id = "choir", name = "The Silent Choir", kind = "a hall of stone faces with their mouths open", like = "cathedral", plus = 2, shifts = "organ",
			lore = "White stone, gold, and faces as tall as buildings, all of them singing. There is no sound at all. You will notice, after a while, that you can't hear your own feet either.",
			ranks = { 6 }, rarity = 1,
			families = { "masques", "marionettes", "constructs", "glassborn" }, foes = "masks of the court, curtain kings and choristers of glass",
			layouts = { "hub", "rush", "climb" }, hazard = "Held notes",
			mid = { name = "The Page-Turner", title = "It knows what comes next", monster = "giant_marionette" },
			boss = {
				name = "The Conductor", title = "It has held this silence for nine hundred years", kind = "curtain_king", tall = 23, hover = 2, cause = "Fell silent in the Silent Choir",
				moves = { mv("cut", "Cut Off", "closes its hand, and whatever you were doing stops", "stun"), mv("tutti", "Everyone", "raises both arms, and every face in the hall breathes in", "tremor") },
				phase = "The Conductor turns the page. This is the part with the drums.", start = "*nothing at all*", hurt = "*one wrong note*",
			},
			gate = { swirl = { 245, 240, 225 }, rim = { 230, 180, 60 }, hint = "candles" },
		},
		{
			id = "dyingstar", name = "The Dying Star", kind = "the inside of a star with an hour left", like = "caldera", plus = 2, shifts = "plates",
			lore = "Black plates floating on white fire. It was a star. It still is, for about an hour, and it has been about an hour for as long as the instruments have watched it.",
			ranks = { 6 }, rarity = 1,
			families = { "elementals", "cinderfolk", "golems", "orreries", "giants" }, foes = "infernos, ash regents and walking colossi of slag",
			layouts = { "shaft", "islands", "descent" }, hazard = "Flares",
			mid = { name = "The Keeper of the Last Hour", title = "It turns the glass over each time", monster = "ash_regent" },
			boss = {
				name = "The Last Light", title = "It would rather burn you than go out", kind = "inferno_elemental", tall = 25, cause = "Went out with a dying star",
				moves = { mv("flare", "Flare", "throws an arm of white fire across the plates", "burn"), mv("collapse", "Collapse", "draws everything in the hall toward it, and lets go", "tremor") },
				phase = "It goes dark. Then it remembers how.", start = "*a roar with no air to carry it*", hurt = "*a gutter, like a candle*",
			},
			gate = { swirl = { 255, 245, 210 }, rim = { 255, 110, 30 }, hint = "sparks" },
		},

		-- ══ SSS+ ══════════════════════════════════════════════════════════════════════════════
		{
			id = "kingsroad", name = "The Road of Dead Kings", kind = "a road between the tombs of every king there ever was", like = "lichtower", plus = 3, shifts = "tombs",
			lore = "They are all here. Every crown that was ever put on a head, and the head it was put on, seated either side of one long black road. They stand up as you pass. They have been told to expect someone.",
			ranks = { 6 }, rarity = 1,
			families = { "undead", "demons", "giants", "minotaurs" }, foes = "liches, demon nobles, frost jarls and kings",
			layouts = { "rush", "hub", "loop" }, hazard = "Royal graves",
			mid = { name = "The Kingmaker", title = "It made all of them, and unmade most", monster = "demon_noble" },
			boss = {
				name = "The King Under Every King", title = "The first crown was his. The rest were lent", kind = "hollow_king", tall = 25, cause = "Added to the Road of Dead Kings",
				moves = { mv("sentence", "Sentence", "brings down a sword that has ended dynasties", "bleed"), mv("kneel", "Kneel", "says one word, and the whole road kneels, and so do you", "stun") },
				phase = "Either side of the road, every king stands up.", start = "Another one.", hurt = "*a crown, rolling*",
			},
			gate = { swirl = { 70, 20, 110 }, rim = { 255, 210, 110 }, hint = "chains" },
		},
		{
			id = "firstgate", name = "The First Gate", kind = "the place every other Gate is a copy of", like = "rift", plus = 3, shifts = "rings",
			lore = "A ring of broken Gates standing in nothing, every one of them open, every one of them onto a street somebody knows. This is where they come from. Someone has left the light on.",
			ranks = { 6 }, rarity = 1,
			families = { "dragonkin", "demons", "orreries", "golems", "dark_elves" }, foes = "dragonkin knights, inquisitors and the machines that keep the doors",
			layouts = { "loop", "field", "islands" }, hazard = "Gates opening",
			mid = { name = "The Doorkeeper", title = "It has let every one of them through", monster = "dragonkin_knight" },
			boss = {
				name = "The First to Come Through", title = "Everything since has only followed it", kind = "colossus", tall = 27, cause = "Met what came through the First Gate",
				moves = { mv("step", "First Step", "puts a foot down, and a Gate opens where it lands", "tremor"), mv("open", "Open", "opens every Gate in the ring at once", "sinking") },
				phase = "Behind it, for the first time in ten years, the First Gate begins to close.", start = "*it was already looking at you*", hurt = "*a sound from the other side*",
			},
			gate = { swirl = { 40, 120, 255 }, rim = { 255, 255, 255 }, hint = "runes" },
		},
	}
end
