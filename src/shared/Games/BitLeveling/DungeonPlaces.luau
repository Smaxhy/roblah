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
				name = "The Thousandth Crane", title = "It was the last one, and the wish came true", kind = "fold_dragon", tall = 11.9, hover = 3, cause = "Folded into a paper garden",
				moves = { mv("crease", "Sharp Crease", "folds itself into an edge and comes past you", "bleed"), mv("unfold", "Unfold", "opens out flat across the whole garden, and shuts") },
				phase = "It unfolds. It was folded out of something much larger.", start = "*a rustle, all around you*", hurt = "*a small tear*",
			},
			gate = { swirl = { 250, 230, 210 }, rim = { 230, 70, 70 }, hint = "pages" },
		},

		-- ══ what closed and never went home: E to S ═══════════════════════════════════════════════
		{
			id = "funfair", name = "The Last Night of the Fair", kind = "a funfair that never closed", like = "toybox",
			lore = "Striped tents, strings of bulbs, a carousel with nobody on it. The season ended years ago and nobody told the fair. Every stall still has a prize left. Every prize has been looking at the door.",
			ranks = { 1, 2 }, rarity = 1, places = { park = 2.6, coast = 1.8, plaza = 1.6 },
			families = { "marionettes", "gremlins", "gourdlings", "totems", "woolhorns", "constructs" }, foes = "jester dolls, gremlins with hammers and prizes that got tired of waiting",
			layouts = { "loop", "hub", "field" }, hazard = "Falling hoops",
			mid = { name = "The Ticket Taker", title = "He'll want to see yours", monster = "stringed_soldier" },
			boss = {
				name = "Mister Ha'penny", title = "He runs every game here, and nobody has ever won", kind = "jester_doll", tall = 12, cause = "Lost the last game at a funfair",
				moves = { mv("hoops", "Three for a Penny", "throws three iron hoops, and one of them is always yours", "stun"), mv("strike", "High Striker", "brings the big hammer down, and somewhere a bell rings", "tremor") },
				phase = "Mister Ha'penny winds himself up again. All the music starts at once.", start = "Roll up. Roll up. You there. Yes, you.", hurt = "*a wrong note, and a giggle*",
			},
			gate = { swirl = { 230, 80, 90 }, rim = { 255, 224, 140 }, hint = "sparks" },
		},
		{
			-- (its halls come in the show's own order: server/HunterLive/Themes/carnival; its boss is somebody else at each rank)
			id = "carnival", name = "The Night Carnival", kind = "a carnival that only opens at night", like = "toybox",
			lore = "It comes to town after dark and it never says when it leaves. The tickets have a time on them, and the time is always five minutes ago. Everything in here used to be part of the show: the coats, the horses, the wheel, the candles. All of it wants you to stay for one more act.",
			ranks = { 1, 2, 3, 4, 5, 6 }, rarity = 0.95, places = { park = 2.4, plaza = 1.8, coast = 1.6 },
			families = { "carnival" }, foes = "tickets with teeth, lamps on skates, a dressmaker's empty coats and the wheel that came loose",
			layouts = { "linear", "branch", "loop" }, hazard = "Hot wax",
			mid = { name = "Tollbelly, Keeper of Coats", title = "What you leave here, it keeps", monster = "tollbelly", scale = 1 },
			-- (A: the choir's; S: both, one after the other)
			mids = { [5] = { "mid_lastshow" }, [6] = { "mid_carnival", "mid_lastshow" } },
			boss = {
				by = {
					{
						name = "The Big Ticket", title = "It lets one in and keeps one", kind = "stubbit", tall = 9, cause = "Bitten by a ticket at a night carnival",
						moves = { mv("hop", "Three Hops", "hops once, hops twice, and comes down where you are going", "tremor"), mv("punch", "Punched", "snaps shut and spits out a row of holes", "bleed") },
						phase = "The Big Ticket tears off its own stub. Now there is no way back out.", start = "*click. click. CLICK.*", hurt = "*a torn, papery squeak*",
					},
					{
						name = "Old Grin", title = "The best ride here, for as long as it lasts", kind = "ratchet", tall = 10, cause = "Taken for a ride by a wooden crocodile",
						moves = { mv("snap", "Mind the Boards", "goes under the floor, and the floor goes up", "bleed"), mv("roll", "Once Round", "swings its whole tail round, boards and all", "tremor") },
						phase = "Something inside Old Grin slips a tooth. It does not stop winding.", start = "*tick, tick, tick, and a very wide smile*", hurt = "*a spring, letting go*",
					},
					{
						name = "The Bandmaster", title = "You march when he plays", kind = "drub", tall = 14, cause = "Marched out of step by a drum",
						moves = { mv("beat", "Left, Right", "beats his own chest, and the floor jumps on the beat", "tremor"), mv("roll", "Drum Roll", "rolls faster and faster, and then stops", "stun") },
						phase = "The Bandmaster turns the page. This one is played much louder.", start = "*boom. boom. Fall in.*", hurt = "*a cracked skin, still in time*",
					},
					{
						name = "The Lead Hart", title = "First horse on the wheel, and the first one off it", kind = "giltstride", tall = 16, cause = "Run down by a carousel hart",
						moves = { mv("gallop", "Off the Track", "runs the ring it ran for a hundred years, with you in it", "tremor"), mv("pole", "The Old Pole", "throws its head, and the pole comes round with it", "bleed") },
						phase = "The Lead Hart pulls the last of its pole out of the floor.", start = "*music, a little too fast*", hurt = "*gold paint, flaking*",
					},
					{
						name = "The Sky Wheel", title = "It rolled away from the fair and it never fell over", kind = "sundial", tall = 18, cause = "Rolled flat by a sky wheel",
						moves = { mv("roll", "Off Its Axle", "comes straight across the floor and does not turn", "tremor"), mv("lamps", "All the Lamps", "lights every lamp it has left, one after another", "burn") },
						phase = "The Sky Wheel finds its old speed. The lamps come on.", start = "*iron, turning over in its sleep*", hurt = "*a spoke, ringing*",
					},
					{
						name = "The Big Top", title = "You have been inside it since you bought the ticket", kind = "pavilion", tall = 23, cause = "Folded up inside a walking tent",
						moves = { mv("peg", "Tent Pegs", "drives its legs into the floor all round you", "stun"), mv("fold", "Strike the Tent", "folds itself flat with everybody inside", "tremor") },
						phase = "The Big Top lifts its skirts. There is a face up there, and it is awake.", start = "*canvas, breathing in*", hurt = "*a rip, and a small cold laugh*",
					},
				},
			},
			gate = { swirl = { 148, 76, 172 }, rim = { 255, 202, 112 }, hint = "sparks" },
		},
		{
			-- (the same place on the rare night its host sits down to watch: Themes/lastshow)
			id = "lastshow", name = "The Night Carnival: The Last Show", kind = "a carnival on its very last night", like = "toybox",
			lore = "One night the lamps are lower and every seat is taken. The slips on the floor all say the same thing: a quiet house lets the guest go. In the last tent there is one empty chair, and it is not for you.",
			ranks = { 6 }, rarity = 0.22, places = { park = 2.4, plaza = 1.8, coast = 1.6 },
			families = { "carnival" }, foes = "everything the carnival has, and the one it was put on for",
			layouts = { "linear" }, hazard = "Hot wax",
			mid = { name = "Votive, the Mute Choir", title = "It sings with what it took", monster = "votive", scale = 1 },
			mids = { [6] = { "mid_carnival", "mid_lastshow" } },
			bosses = { [6] = "last_guest" },
			gate = { swirl = { 186, 44, 70 }, rim = { 255, 220, 160 }, hint = "stars" },
		},
		{
			id = "nightschool", name = "The Night School", kind = "a school whose last bell never rang", like = "manor",
			lore = "Corridors of lockers, one sum on every board, a clock that says ten to three. The last bell never rang, so nobody was ever allowed to go home. Some of them are still sitting up straight.",
			ranks = { 1, 2, 3 }, rarity = 0.95, places = { residential = 2.6, station = 1.4, plaza = 1.3 },
			families = { "masques", "marionettes", "foldwings", "gremlins", "undead", "vermin" }, foes = "masks in the back row, paper birds and whatever was in the lockers",
			layouts = { "maze", "branch", "climb" }, hazard = "Flying chalk",
			mid = { name = "The Prefect", title = "It saw what you did", monster = "grinning_masque" },
			boss = {
				name = "Old Miss Ledger", title = "She has been marking the same book for sixty years", kind = "weeping_masque", tall = 13, cause = "Kept behind for ever at a night school",
				moves = { mv("ruler", "Hands on the Desk", "brings down a ruler as long as a corridor", "stun"), mv("lines", "A Hundred Lines", "writes, and every line she writes lands on the floor", "bleed") },
				phase = "Miss Ledger closes the book. She has finished with everybody else.", start = "You're late. Sit down.", hurt = "*a pen, snapping*",
			},
			gate = { swirl = { 80, 130, 120 }, rim = { 255, 236, 180 }, hint = "pages" },
		},
		{
			id = "wreck", name = "The Long Way Home", kind = "a ship aground a hundred miles from the sea", like = "drowned",
			lore = "A ship as long as a street, sitting upright in a cave with green water behind her portholes. Her lamps are lit. Her guns are loaded. Now and then she rolls, as if there were still waves.",
			ranks = { 2, 3, 4 }, rarity = 0.95, places = { coast = 3, riverside = 2, mountain = 1.2 },
			families = { "hermits", "aquatic", "undead", "shellbacks", "anglers" }, foes = "drowned gunners, crabs in helmets and lanterns with teeth behind them",
			layouts = { "linear", "descent", "gauntlet" }, hazard = "Loose shot",
			mid = { name = "The Bosun", title = "He still blows the whistle", monster = "helm_hermit" },
			boss = {
				name = "Captain Barnacle Joss", title = "He went down with her, and then she didn't go down", kind = "bell_hermit", tall = 14, cause = "Pressed into the crew of a wreck",
				moves = { mv("broadside", "Broadside", "raps on the deck, and every gun on that side goes off", "tremor"), mv("anchor", "Drop Anchor", "swings the ship's own anchor round his head and lets go", "stun") },
				phase = "The captain takes the wheel. The whole ship leans with him.", start = "Who gave you leave to come aboard?", hurt = "*timber, groaning*",
			},
			gate = { swirl = { 60, 170, 160 }, rim = { 255, 200, 120 }, hint = "bubbles" },
		},
		{
			id = "opera", name = "The Empty House", kind = "an opera house on its opening night", like = "mirror",
			lore = "Red velvet, gold boxes one above another, every lamp lit and every seat empty. The programme has your name in it, under a part you don't remember learning. The curtain goes up in five minutes.",
			ranks = { 3, 4, 5 }, rarity = 0.85, places = { plaza = 2.6, residential = 1.4, station = 1.3 },
			families = { "masques", "marionettes", "glassborn", "undead", "foldwings" }, foes = "masked singers, ballet dolls and a chorus that has forgotten how to stop",
			layouts = { "hub", "branch", "linear" }, hazard = "Falling limelights",
			mid = { name = "The Prompter", title = "It knows your next line", monster = "string_witch" },
			boss = {
				name = "The Understudy", title = "She knows every part. She has been waiting for yours", kind = "twin_masque", tall = 15, hover = 1, cause = "Replaced on opening night",
				moves = { mv("aria", "One High Note", "holds a note until something breaks", "stun"), mv("scene", "Change of Scene", "claps twice, and the whole stage is somewhere else") },
				phase = "The Understudy takes off the mask. There is a better one under it.", start = "Places, please.", hurt = "*a gasp from the empty seats*",
			},
			gate = { swirl = { 190, 40, 60 }, rim = { 240, 200, 110 }, hint = "candles" },
		},
		{
			id = "observatory", name = "The Night Observatory", kind = "an observatory that has been looked back at", like = "clockwork",
			lore = "Blue domes, brass rings turning round nothing, a telescope as long as a train. The last entry in the log says it has moved closer again. It says that in the same hand every night for forty years.",
			ranks = { 4, 5, 6 }, rarity = 0.8, places = { mountain = 3, plaza = 1.3, coast = 1.2 }, red = true,
			families = { "orreries", "glassborn", "constructs", "elementals", "skyrays" }, foes = "brass planets, things made of lenses and light that fell in through the roof",
			layouts = { "climb", "hub", "loop" }, hazard = "Burning lenses",
			mid = { name = "The Lens Grinder", title = "It has been making one lens since it was built", monster = "facet_knight" },
			boss = {
				name = "The Last Astronomer", title = "It counted every star, and one of them counted back", kind = "planet_wheel", tall = 17, hover = 2, cause = "Catalogued by an observatory",
				moves = { mv("orbit", "Close Orbit", "sends its smallest worlds round you, faster and faster", "tremor"), mv("focus", "Bring into Focus", "turns the great lens on the floor, and the floor burns", "burn") },
				phase = "The dome opens. Something on the other side of the sky leans in to look.", start = "Observation nine thousand and one. Subject is small.", hurt = "*brass, ringing*",
			},
			gate = { swirl = { 60, 90, 200 }, rim = { 240, 200, 120 }, hint = "stars" },
		},
		{
			id = "hourglass", name = "The Glass of Hours", kind = "the inside of an hourglass as big as a city block", like = "tomb", shifts = "dials",
			lore = "Sand comes down in ropes from a roof you can't see. Brass ribs hold the glass. Everyone who has walked out of here says they were in it for a day, and none of them can agree which one.",
			ranks = { 5, 6 }, rarity = 0.75, places = { mountain = 2, coast = 1.6, farmland = 1.3 }, red = true, double = true,
			families = { "orreries", "golems", "centipedes", "scorpions", "constructs", "undead" }, foes = "sand wyrms, clockwork suns and knights who came in here an hour ago",
			layouts = { "descent", "loop", "shaft", "rush" }, hazard = "Falling sand",
			mid = { name = "Half Past", title = "It is always half past, where it stands", monster = "rune_sentinel" },
			boss = {
				name = "The One Who Turns It", title = "When the sand runs out, it picks the whole place up", kind = "colossus", tall = 21, cause = "Ran out of time in a glass of hours",
				moves = { mv("grain", "One Grain", "drops a single grain of sand. It is the size of a car", "tremor"), mv("over", "Turn It Over", "and for a moment the floor is the roof", "sinking") },
				phase = "It puts both hands on the glass. You have less time than you thought.", start = "*sand, running*", hurt = "*a crack, going up the glass*",
			},
			gate = { swirl = { 230, 180, 100 }, rim = { 150, 220, 230 }, hint = "sand" },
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
