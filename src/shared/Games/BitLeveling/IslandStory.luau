--[[
	THE STORY AN ISLAND ARC IS PLAYED AS (BitLeveling, ORIGINAL GAME CONTENT; pure data). The operation
	is IslandArcs' (its stages, tasks and numbers); this says who it is about, what they stand to lose and
	what is said. server/HunterLive/IslandActs tells it, client/SaltwindFilm films it.

	Four acts, one film in each (never more than eight seconds). Saltwind, and Jeju:
	  1 THE CROSSING   the boat: who is on it, people in the water, where to land; and the landing
	                   (Jeju: the ferry under falling stones, and a girl in a crate)
	  2 THE TIDE       the eight tasks. What is done first is saved, what is left goes
	                   (THE GREY: people lost in the ash, and one of two hands for each)
	  3 THE WINGS      dusk, the way down, and somebody from the boat in the glass
	                   (THE SIXTH: fire on the stair, and a stone man without a heart)
	  4 THE QUEEN      whoever was saved does something in her fight; the end is told by who lived
	                   (THE DRAKE: the same; snow, or the last ferry)

	  cast    the people with a name. look: fields of Hunter/Looks. Each is this game's own
	  ride    the boat: how long, who stands where (studs from her keel: +x right, -z ahead), what they say
	  keep    what can be saved. goal: the task it hangs on; choice: one the crew makes
	  films   the four moments: when, the words on the card
	  after   who stands at the harbour when the boats come home, and what the news says
	Words on a screen: short, and none of them twice.
]]

local Story = {}

Story.FILM_MOST = 8 -- (no film is longer: but one, how Kettlehorn is born. Its film says `long`)

Story.ARC = {
	saltwind = {
		cast = {
			ros = { name = "Captain Ros", look = { skin = "tan", face = "smirk", hair = "k_side_braid", hairDye = "silver", top = "coat", topColor = "navy", trim = "gold", bottom = "slacks", bottomColor = "charcoal", shoes = "boots", headwear = "officer_cap", build = "broad", figure = "feminine", eyes = "brown" } },
			maud = { name = "Miss Maud", look = { skin = "light", face = "resolute", hair = "k_bun_low", hairDye = "chestnut", top = "cardigan", topColor = "teal", trim = "cream", bottom = "long_skirt", bottomColor = "brown", shoes = "loafers", extra = "round_glasses", build = "slim", figure = "feminine", eyes = "hazel" } },
			tilda = { name = "Tilda", look = { skin = "bronze", face = "curious", hair = "k_curly_pony", hairDye = "dark_brown", top = "windbreaker", topColor = "orange", trim = "white", bottom = "cargo", bottomColor = "slate", shoes = "boots", headwear = "goggles", build = "regular", figure = "feminine", eyes = "brown" } },
			corin = { name = "Doctor Corin", look = { skin = "umber", face = "calm", hair = "k_buzz", hairDye = "silver", beard = "full", top = "medic", topColor = "white", trim = "red", bottom = "slacks", bottomColor = "navy", shoes = "sneakers", extra = "lanyard", build = "broad", figure = "masculine", eyes = "brown" } },
			min = { name = "Min", small = 0.78, look = { skin = "honey", face = "soft", hair = "k_twintails", hairDye = "jet", top = "hoodie", topColor = "gold", trim = "white", bottom = "shorts", bottomColor = "denim", shoes = "sneakers", build = "slim", figure = "feminine", eyes = "brown" } },
			birk = { name = "Birk", look = { skin = "tan", face = "tired", hair = "k_windswept", hairDye = "auburn", top = "windbreaker", topColor = "gold", trim = "navy", bottom = "track_pants", bottomColor = "navy", shoes = "boots", build = "slim", figure = "masculine", eyes = "brown" } },
			hollis = { name = "Old Hollis", look = { skin = "fair", face = "smile", hair = "k_shaggy", hairDye = "white", beard = "full", top = "turtleneck", topColor = "navy", trim = "white", bottom = "cargo", bottomColor = "brown", shoes = "boots", extra = "beanie", build = "heavy", figure = "masculine", eyes = "blue" } },
		},

		-- ── ACT ONE ── the relief boat, the Tern
		ride = {
			boat = "TERN", at = { 60, -5, 1560 }, deck = 11.2, seconds = 80, film = 49, least = 47,
			-- (where the Hunters come aboard: amidships, everyone facing the bow and the two boards)
			berths = { { -2.5, 1 }, { 2.5, 1 }, { -5, -3 }, { 5, -3 }, { -2.5, -7.5 }, { 2.5, -7.5 }, { -3.6, 4.4 }, { 3.6, 3.6 }, { 0, -11 }, { -4, -13.5 }, { 4, -13.5 }, { 5.2, -10.5 }, { 0, 1.5 }, { -6.5, -6.5 }, { 5.6, -7 }, { 0, -14.5 } },
			-- (who, where on deck, where they look)
			people = {
				{ "ros", { 4.4, 8.4 }, { 0, -20 } },
				{ "maud", { 2.6, -28.5 }, { 2.6, -90 } },
				{ "tilda", { 7.4, -12 }, { -4, -7 } },
				{ "corin", { -7.4, -12 }, { 3, -6 } },
			},
			crew = { { "hunter", { -4.2, -27 }, { -14, -90 } }, { "hunter", { 7.2, 4.6 }, { -4, -6 } } },
			radio = { -4.9, 10.8 },
			gone = { "maud" }, -- (who isn't seen again once she has landed: up the hill before anybody can stop her)
			lines = {
				{ 1.5, "ros", "Mind the ropes. Nine years I've sailed this, and it was always day-trippers." },
				{ 7, "maud", "I'm the teacher over there. I left my class on the school roof, and rowed for help." },
				{ 13, "radio", "It's Min. We're still on the roof. There are thirty of us. I counted twice." },
				{ 18.5, "maud", "Keep your torch on, Min. I'll be back before the bell." },
				{ 23, "ros", "People in the water! Get to the rail and throw them a ring!" },
				{ 58, "corin", "That cloud is the swarm. It seals people in glass. Asleep, not gone. That's what we know." },
				{ 64, "ros", "My Birk's stuck out there on the Marigold. So. Pier or cape? You choose." },
			},
			-- THE PEOPLE IN THE WATER: they drift by while she sails (from: seconds in; side: -1 left, 1 right).
			-- Whoever gets a ring is hauled aboard, and says what the choice will be about
			adrift = {
				speed = 7, from = -82, to = 34, out = 21, reach = 20, hold = 0.5, verb = "Throw a ring", object = "Someone in the water",
				{ 24, -1, "My brother's still on the pier. There's a whole row of them, just waiting.", { -5.6, 5.6 } },
				{ 27, 1, "We rowed until the oar broke. Then we just held on.", { 5.8, 6.4 } },
				{ 30, -1, "There's an old man out on the cape, with a lamp. He wouldn't come with us.", { -6.6, 1.6 } },
				{ 33, 1, "Thank you. Thank you. Sorry. I've got your hat all wet.", { 6.6, 2 } },
			},
			-- what each says when somebody stops to talk to them
			talk = {
				ros = { "Birk gets seasick. On a boat. My own boy. Don't tell him I told you.", "She's called the Tern. She's small, she's loud, and she's never once been late." },
				maud = { "I ring the school bell at nine. Every day. I'm not missing it now.", "Min counts things when she's scared. So I ask her to count." },
				tilda = { "See the light? Three flashes, then nothing. That's my grandpa. It means he's still there.", "I'm bringing his kettle back. He'll say he never missed it.", "If I get the mast on Gull Hill going, the light has power again." },
				corin = { "I've packed forty beds. I'd like to bring them all home empty.", "If you go down, I'll get you up. Twice, maybe. Try not to need three." },
			},
			-- THE FIRST CHOICE
			choice = {
				ask = "Where do we land?", short = "Pier or cape?",
				aboard = "You're aboard the Tern. Talk to the others, then choose at the bow where to land.",
				{ id = "pier", name = "THE PIER", board = "THE PIER\nFour people wait there. So does the swarm.", at = { -6.5, -18.5 }, color = { 255, 196, 104 }, verb = "Land at the pier",
					said = { "ros", "The pier, then. Hold on to something." }, line = "People are waiting here. The swarm saw the boat too." },
				{ id = "cape", name = "THE CAPE", board = "THE CAPE\nQuiet, and far. Tilda's grandpa is there.", at = { 6.5, -18.5 }, color = { 129, 233, 225 }, verb = "Land at the cape",
					said = { "ros", "The cape. Nice and quiet. ...They'll have seen us turn." }, line = "It's quiet here. It's a long walk to the camp." },
				none = { "ros", "Nobody says a word. The pier, then. I'm not turning my back on them." },
			},
		},
		-- THE LANDING. The pier: people to help aboard, a harder first wave and an easier second. The cape: one
		-- old man, nobody at your back, and half the island to cross; the pier is empty when you get there
		landing = {
			verb = "Help them aboard", hold = 0.8, sail = 40, -- (seconds the boat waits for them)
			pier = { told = "The crew landed at the pier.", extra = { 4, -4 }, wait = 16, object = "Someone waiting", ask = "Help the people on the pier aboard", cheer = "You came. I said they'd come. Didn't I say?",
				folk = { { 53, 818 }, { 67, 815, small = true }, { 57, 808 }, { 64, 806, small = true } }, boat = { 69, 862 } },
			cape = { told = "The crew landed at the cape.", spot = { 906, 838, y = 2 }, look = { 1000, 700 }, wait = 75, near = 240, object = "Old Hollis", ask = "Help Old Hollis aboard", cheer = "The tide went out on Tuesday. It never goes out on a Tuesday.",
				cast = "hollis", folk = { { 918, 822 } }, boat = { 906, 856 }, y = 2 },
			left = { 58, 812 },
		},

		-- where the others stand once everybody is ashore, and what they say from then on
		places = {
			corin = { at = { 74, 556 }, look = { 60, 620 }, say = { "Beds are up. Bring me whoever you can carry.", "Any order you like. But you can't be everywhere. What you leave, you lose." } },
			tilda = { at = { 46, 552 }, look = { 60, 620 }, say = { "Miss Maud didn't wait for anybody. She went straight up to the school.", "Gull Hill's out west, past the salt flats. If that mast runs, Grandpa's light comes back on." } },
			ros = { at = { 72, 850, y = 5 }, look = { 60, 790 }, say = { "The engine's running. I'm not leaving without Birk.", "The Marigold's on the reef, over on the west side. You can see her from the flats." } },
		},

		-- ── ACT TWO: THE TIDE ── at the height of the tasks the storm comes and the sea leaves the bay (film). The
		-- old town under it lies dry for two and a half minutes: six people stand in the glass in its street. Break
		-- it, and they are on your back; the steps at the top of the street are safe. Nothing else waits for it
		tide = {
			tasks = 2, after = 7 * 60, -- (when two tasks are done, or after seven minutes)
			seconds = 150, warn = 25, rise = 12,
			bay = { -796, 414, -148, 904 }, view = { -400, 648 }, near = 340,
			steps = { -146, 628 }, wide = 24, up = { -96, 604 },
			verb = "Break the glass", object = "Someone in the glass", hold = 1.1, wake = 2,
			lift = "Take them on your back", freed = "Someone from the glass",
			ask = "Break the glass, and carry them up the old street", carry = "Carry them up the old street, to the steps.",
			open = "The sea has left the bay. People stand in the glass down there. It comes back in two and a half minutes.",
			cells = {
				{ -290, 640, "I heard you walking. I kept thinking: don't walk past. Please don't walk past." },
				{ -352, 652, "The tram still had its lights on. Down there, under the water. I liked that." },
				{ -408, 634, "I counted fish. Forty-one. I think one of them was the same one twice.", small = true },
				{ -470, 664, "Is it still Tuesday?" },
				{ -536, 642, "You're all wet. No, wait. That's me." },
				{ -462, 746, "The clock down there stopped at ten past four. That's when they came for us." },
			},
			-- the winch by the steps: more time, and what hears it
			gate = { at = { -134, 596 }, turn = 1.2, verb = "Wind the sea gate shut", object = "The sea gate", hold = 2.5, more = 45, pack = 6, per = 1.2,
				say = "The sea gate is shut: 45 seconds more down there. But the swarm heard it." },
			shut = {
				all = "The sea is back over the old street. Nobody is left down there. Nobody.",
				some = "The sea is back over the old street. %d of %d came up with you.",
				none = "The sea is back over the old street. Nobody came for them.",
			},
		},
		-- what the camp and the island show of it: who stands there now, what burns, what rings
		camp = {
			min = { who = { { "min", { 40, 566 }, { 60, 600 }, "Thirty. I counted. Then I counted again." } }, more = { { 35, 561 }, { 37, 571 }, { 44, 574 } }, small = true },
			birk = { who = { { "birk", { 78, 574 }, { 60, 600 }, "I wasn't sick once. ...Twice. Don't tell my mom." } }, more = { { 83, 570 } } },
		},

		-- ── ACT THREE: THE WINGS ── the gate breaks at dusk, and she opens her wings over the crater (film). From then
		-- on she beats them, every quarter of a minute: the wind goes up the whole stair, and whoever isn't behind the
		-- wax is blown back. It hurts nobody; and the swarm has to hold on too, so the blow after the wind is the good
		-- one. At the bottom hangs Miss Maud, in the glass: break her out, or go on without a sound
		wings = {
			first = 11, every = 17, warn = 2.6, blow = 1.4, -- seconds
			-- the stair from the hall up to the gate: the way the wind goes
			way = { { 188, 10, -668 }, { 196, 10, -740 }, { 150, 10, -796 }, { 74, 12, -786 }, { -2, 18, -726 }, { -2, 26, -654 }, { 4, 34, -552 }, { 20, 42, -480 }, { 80, 50, -400 }, { 90, 50, -368 }, { 138, 58, -256 }, { 138, 58, -150 } },
			wide = 62, from = -236, -- (how far beside it you are still in the wind; in under the mountain)
			-- the shelters: wax that ran down and set. `lee`: how near behind one is safe
			lee = 8.5,
			covers = { { 116, -270 }, { 150, -290 }, { 62, -384 }, { 106, -398 }, { 44, -418 }, { 80, -434 }, { 30, -544 }, { -22, -568 }, { -18, -604 } },
			cling = 3.2, open = 1.3, -- (the swarm holds on for this long after it, and takes this much more)
			say = "She beats her wings! Get behind the wax.", good = "Good. Stay behind the wax.",
			maud = {
				at = { 30, -600 }, look = { 0, -578 }, see = 52,
				-- (what she says when she sees somebody, by what became of her class)
				safe = { "There you are. ...Is Min with you?", "All thirty? Then I can stand in here as long as it takes." },
				lost = { "They carried my class past here. I heard Min counting.", "She got to thirty. Then it was quiet." },
				open = { "I kept count of the wingbeats. It's something to do, in here." },
			},
			choice = {
				seconds = 24, near = 190,
				ask = "Miss Maud is in the glass. Break her out, or go on without a sound?",
				-- (the first is what a draw means)
				{ id = "free", name = "BREAK HER OUT", board = "BREAK HER OUT\nEverything down here wakes up. She comes with you.", at = { 19, -608 }, look = { 0, -580 }, color = { 255, 196, 104 }, verb = "Break her out",
					said = "Right. Nobody runs, nobody shouts. ...Oh. Now they've heard us.", after = "I'm coming down with you. Don't argue. I'm a teacher." },
				{ id = "go", name = "GO ON QUIETLY", board = "GO ON QUIETLY\nThe queen sleeps: the first blow is yours. Miss Maud stays.", at = { -12, -622 }, look = { 4, -580 }, color = { 129, 233, 225 }, verb = "Go on quietly",
					said = "Go on, then. Quickly, and quietly. Mind the step." },
				none = "You don't have to say it. Go. Quickly.",
			},
			pack = 4, per = 0.9, most = 75, -- (what wakes: this many, and this many more for each Hunter; seconds at most)
			quiet = 0.06, -- (of the queen's Health: she was still asleep)
		},

		-- ── ACT FOUR: THE QUEEN ── whoever was saved does something in her fight, each once. The captain comes
		-- down with the radio from the Tern: whoever can't be in the hall speaks out of it. up: they stand on the
		-- step that runs round the hall, by the way in from the comb
		last = {
			voice = "ros", radio = { 92, -604, up = 2.4 },
			-- (what a life keeps of it, and the card that comes a year later: Events/Tale_Salt. both: two of them together)
			flag = "isle_sw", tale = "tl_salt_1", both = { isle_sw_both = { "birk", "min" } },
			-- (who has to have been saved to be there, by any of these; and whose own line changes with whom)
			needs = { hollis = { "hollis", "light" }, min = { "min" }, maud = { "maud" }, birk = { "birk" } },
			with_ = { ros = "birk", tilda = "hollis", maud = "min" },
			order = { "ros", "birk", "maud", "min", "tilda", "hollis", "corin" }, stays = "ros",
			hall = {
				ros = { at = { 95, -611, up = 2.4 }, look = { 188, -570 } },
				birk = { at = { 99, -619, up = 2.4 }, look = { 188, -570 } },
				maud = { at = { 94, -530, up = 2.4 }, look = { 188, -570 } },
			},
			-- (the captain, when it begins: somebody is still up there, or nobody is)
			with = "I've brought the radio down. They're all still up there. Listen.",
			alone = "Nobody answers any more. ...Then it's us. Come on.",
			-- part: of her fight; after: seconds into it; who says it ("radio": out of the set); hud: what the HUD
			-- says while it lasts. guards: hers, that Birk's charges are for
			helps = {
				{ id = "birk", part = 1, after = 6, who = "birk", kind = "charges", line = "Mom, cover your ears! Fire in the hole!", hud = "Birk's charges took her guard." },
				{ id = "min", part = 1, after = 26, who = "radio", kind = "lamps", edge = 46, line = "It's Min! We're up at the crater. All thirty of us. We brought the lamps!", hud = "Min's class lets the lamps down. The glass stops where their light falls." },
				{ id = "light", part = 2, after = 5, who = "radio", kind = "light", seconds = 3, line = "Tilda here. I've got the big lamp by the handle. Look down, everybody!", hud = "She can't see! Hit her now." },
				{ id = "bell", part = 3, after = 6, who = "radio", kind = "bell", share = 0.34, most = 6, line = "Can you hear it? It's the school bell. And nobody's ringing it.", hud = "The bell calls some of her drones away." },
				{ id = "maud", part = 4, after = 16, who = "maud", kind = "crack", seconds = 6, open = 1.35, line = "That is quite enough. ...There. It's cracked. NOW, please!", hud = "Her glass is cracked! Hit her now." },
			},
			guards = 4,
			-- THE END: how long after the last blow the film runs; who then stands where on the pier, and says what
			-- (crew: where the crew stands then, four in a row, looking out to them. glass: what of hers stands on the
			-- mountain higher than this comes down)
			wait = { won = 5.2, lost = 2.4 },
			crew = { 60, 812, gap = 5, look = { 60, 846 } },
			face = { 60, 780 }, stream = { 60, 836 }, count = { "pier", "street", "water" }, ends = { bell = "bell", light = "light" },
			home = "%d people came home on the boats.",
			glass = 230,
			pier = {
				ros = { { 66, 846 }, "He was sick the whole way over. Look at him. Isn't he lovely?", "I'll wait a bit longer. There's always another boat." },
				birk = { { 62, 848 }, "I'm fine, Mom. Mom. People are looking." },
				min = { { 57, 838 }, "I counted everybody. Then I counted twice. Thirty." },
				maud = { { 54, 836 }, "Back before the bell. I did say.", "Back before the bell, I told them. I was. They weren't." },
				tilda = { { 66, 830 }, "Grandpa? Your kettle. ...I know. I know you didn't miss it.", "The kettle's still warm. That's silly, isn't it?" },
				hollis = { { 69, 827 }, "Tea? It's been stewing since Tuesday." },
				corin = { { 52, 824 }, "Forty beds. I'm taking every one of them home empty. Best cargo I ever had." },
			},
		},

		-- ── THE FILMS ── one an act. seconds: how long it holds everybody (FILM_MOST at most)
		films = {
			crossing = { seconds = 8, kicker = "ACT ONE", title = "SALTWIND ISLAND", sub = "The crossing" },
			tide = { seconds = 8, kicker = "ACT TWO", title = "THE TIDE", sub = "The sea has left the bay" },
			wings = { seconds = 8, kicker = "ACT THREE", title = "THE WINGS", sub = "She opens them over the crater" },
			-- (act four's first is the queen's own entrance. This is how it ends: the pier at dawn, or the last boat out)
			home = { seconds = 8, kicker = "THE END", title = "HOME", sub = "%d people came home" },
			away = { seconds = 8, kicker = "THE END", title = "THE LAST BOAT", sub = "%d people are on it" },
		},

		-- ── WHAT EACH ACT LEAVES YOU WITH ── one piece you can see on yourself, the first time (a win has
		-- the island's own as well: IslandArcs, wear)
		pay = {
			{ wear = "wr_tern_whistle", say = "Captain Ros hung a whistle on a cord round your neck." },
			{ wear = "wr_keeper_lantern", say = "The keeper's lantern is yours to carry now." },
			{ wear = "wr_glass_feather", say = "A splinter of the great wing fell at your feet. You put it behind your ear." },
			-- (won: said on the pier, after the film. client/SmallFriend)
			{ wear = "wr_little_tern", say = "Captain Ros put a small blue ring on your finger. Somebody white flew after it. Look up." },
		},

		-- ── WHAT CAN BE SAVED ── in the order the end tells them. of: how many there are; people: how many they
		-- are, for the end's count (whoever is `of` is counted one by one)
		keep = {
			{ id = "min", goal = "people", name = "Min's class", people = 30 },
			{ id = "maud", name = "Miss Maud", people = 1 },
			{ id = "birk", goal = "wreck", name = "the Marigold's crew", people = 7 },
			{ id = "light", goal = "relay", name = "the cape light" },
			{ id = "hollis", name = "Old Hollis", people = 1 },
			{ id = "bell", goal = "knights", name = "the school's bell" },
			{ id = "water", name = "from the water", of = 4 },
			{ id = "pier", name = "from the pier", of = 4 },
			{ id = "street", name = "from the old street", of = 6 },
		},
	},

	-- ══ JEJU: THE MOUNTAIN WAKES ══ ash instead of glass, stone instead of wings. The grandfathers of the island are
	-- asleep: each is missing his heart. All four acts are written
	jeju = {
		cast = {
			baek = { name = "Captain Baek", look = { skin = "honey", face = "tired", hair = "k_crew", hairDye = "silver", beard = "moustache", top = "jacket", topColor = "orange", trim = "white", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", extra = "cap", build = "heavy", figure = "masculine", eyes = "dark" } },
			oh = { name = "Granny Oh", look = { skin = "tan", face = "resolute", hair = "k_bun_low", hairDye = "white", top = "turtleneck", topColor = "black", trim = "orange", bottom = "slacks", bottomColor = "black", shoes = "tabi", headwear = "goggles", build = "slim", figure = "feminine", eyes = "dark" } },
			boram = { name = "Boram", small = 0.76, look = { skin = "warm", face = "curious", hair = "k_pigtails_short", hairDye = "dark_brown", top = "puffer", topColor = "crimson", trim = "cream", bottom = "jeans", bottomColor = "denim", shoes = "boots", extra = "scarf", build = "slim", figure = "feminine", eyes = "brown" } },
			ko = { name = "Mason Ko", look = { skin = "bronze", face = "calm", hair = "k_tied_back", hairDye = "ash", beard = "goatee", top = "durumagi", topColor = "slate", trim = "cream", bottom = "baji", bottomColor = "ash", shoes = "boots", headwear = "sedge_hat", build = "slim", figure = "masculine", eyes = "dark" } },
			yuna = { name = "Nurse Yuna", look = { skin = "fair", face = "soft", hair = "k_lob", hairDye = "jet", top = "medic", topColor = "sky", trim = "white", bottom = "slacks", bottomColor = "white", shoes = "sneakers", extra = "lanyard", build = "regular", figure = "feminine", eyes = "brown" } },
			sun = { name = "Auntie Sun", look = { skin = "tan", face = "grin", hair = "k_curly_bob", hairDye = "ash", top = "turtleneck", topColor = "charcoal", trim = "teal", bottom = "slacks", bottomColor = "charcoal", shoes = "tabi", headwear = "goggles", build = "broad", figure = "feminine", eyes = "brown" } },
			pil = { name = "Uncle Pil", look = { skin = "bronze", face = "shy", hair = "k_shaggy", hairDye = "dark_brown", beard = "boxed", top = "waistcoat", topColor = "olive", trim = "cream", bottom = "baji", bottomColor = "sand", shoes = "boots", headwear = "bucket_hat", build = "broad", figure = "masculine", eyes = "brown" } },
		},

		-- ── ACT ONE ── ASH ON THE WATER: the ferry before sunrise. The mountain throws glowing stones after her, and
		-- somebody is in one of the crates
		ride = {
			boat = "MANDARIN", hull = { 214, 122, 44 }, trim = { 246, 240, 226 }, at = { 0, -5, 1290 }, deck = 11.2, seconds = 80, film = 24.4, least = 48,
			berths = { { -2.5, 1 }, { 2.5, 1 }, { -4, -3 }, { 4.4, -3 }, { -2.5, -7.5 }, { 2.5, -7.5 }, { -3, 4.4 }, { 3.6, 3.6 }, { 0, -11 }, { -3, -13.5 }, { 2.4, -13.5 }, { 4.4, -9.5 }, { 0, 1.5 }, { -5, -6.5 }, { 5, -6 }, { 0, -14.5 } },
			people = {
				{ "baek", { 4.4, 8.4 }, { 0, -20 } },
				{ "ko", { 2.4, -28.5 }, { 2.4, -90 } },
				{ "yuna", { 7.2, -10.6 }, { -4, -6 } },
			},
			-- (seconds in, who, where, where they look: out of the crate; over the rail, wet)
			later = {
				{ 46, "boram", { -4.8, 0.2 }, { 4, -8 } },
				{ 59, "oh", { -7, -9 }, { 4, -8 } },
			},
			crew = { { "hunter", { -4.2, -27 }, { -14, -90 } }, { "hunter", { 7.2, 4.6 }, { -4, -6 } } },
			radio = { -4.9, 10.8 },
			gone = { "oh" },
			lines = {
				{ 1.5, "baek", "That isn't snow. It's ash. Please don't catch it on your tongue." },
				{ 7, "yuna", "The mountain woke four days ago. When it breathes, nobody can stay outside." },
				{ 13, "ko", "The stone grandfathers keep the ash off. They used to. My family mends them." },
				{ 19, "ko", "They're asleep. Each one needs his heart back: a stone, this big, still warm." },
				{ 24.6, "baek", "It's throwing stones at us! Put the fires out! Mind the medicine!" },
				{ 46.5, "boram", "Um. Hello. I was in the crate. Don't turn round, please. My pony's over there." },
				{ 60, "oh", "You're late, so I swam. The quay's on fire. My cave's quiet, and there's a heart in it." },
				{ 66.5, "baek", "Mother! You're seventy-four! ...You heard her. The quay, or the cave?" },
			},
			-- THE STONES: when, and where on deck each comes down. Whoever is quick saves the nurse's boxes
			-- (fly: seconds it is seen coming; last: how long it burns before it has eaten what stood there)
			fires = {
				fly = 1.1, last = 14, hold = 0.9, reach = 9, verb = "Put it out", object = "Fire on deck", keep = "medicine",
				{ 25.6, -5.6, -10.6 }, { 27.4, 4.8, -14.8 }, { 29.2, 5.8, -4.2 }, { 31, -1.6, -21 }, { 33, -5.4, 4.6 },
				said = { kept = { "yuna", "All six boxes. I'd hug you, but you're covered in soot. ...Oh, come here." }, lost = { "yuna", "That one was the bandages. It's fine. It isn't fine. Thank you for trying." } },
			},
			-- (the nurse's boxes, by where the stones come down: x, z, how wide, how turned. In one of them is a girl)
			boxes = { { -7.6, -12.8, 2.8, 0.15 }, { 7, -13.6, 2.6, -0.2 }, { 7.6, -2.2, 2.8, 0.1 }, { -3.8, -22.6, 2.4, 0.3 }, { -7.2, 2.4, 3.6, -0.08, who = "boram" }, { 7.8, -5.8, 2.4, 0.3 } },
			talk = {
				baek = { "My mother's dived off this island for fifty years. She tells the sea what to do. It listens.", "She's called the Mandarin. Because she's orange. No, I didn't pick it." },
				ko = { "My grandfather put their noses back on, after the last time. You can still see the join.", "There's a sixth one. I never finished him. I don't talk about it." },
				yuna = { "Medicine for forty people, in six boxes. And I've got two hands.", "A wet cloth over your mouth. That's half of medicine, really." },
				boram = { "He's called Cloud. He's small and gray, and he's scared of thunder. And bags.", "I'm eleven. I left a note. It says sorry on both sides." },
				oh = { "I can hold my breath for two minutes. It's so nice and quiet down there.", "Eat something. You look like string." },
			},
			choice = {
				ask = "Where do we land?", short = "Quay or cave?",
				aboard = "You're aboard the Mandarin. Talk to the others, then choose at the bow where to land.",
				{ id = "quay", name = "THE QUAY", board = "THE QUAY\nPeople wait at the end of it. So does the swarm.", at = { -6.5, -18.5 }, color = { 255, 166, 84 }, verb = "Land at the quay",
					said = { "baek", "The quay. Right through the middle. Heads down!" }, line = "People wait at the end of the quay. The swarm saw the boat too." },
				{ id = "cave", name = "THE CAVE", board = "THE CAVE\nQuiet, and a heart lies in it. The village burns on.", at = { 6.5, -18.5 }, color = { 104, 206, 214 }, verb = "Land at the cave",
					said = { "oh", "My cave, then. Wipe your feet." }, line = "It's quiet here. Take the heartstone along: the harbor's grandfather needs one." },
				none = { "baek", "Nobody? The quay, then. I can hear them shouting from here." },
			},
		},
		-- THE LANDING. The quay: people to help aboard, more of the swarm at once and fewer later. The cave: one
		-- hurt diver, a heartstone within reach, and one house more on fire when you get to the village
		landing = {
			verb = "Help them aboard", hold = 0.8, sail = 40,
			quay = { told = "The crew landed at the quay.", extra = { 5, -5 }, wait = 16, object = "Someone waiting", ask = "Help the people on the quay aboard", cheer = "You came! We kept the lamp on for you. Sorry about the ash in it.",
				folk = { { -5, 784 }, { 6, 780, small = true }, { -4, 772 }, { 5, 768, small = true } }, boat = { 7, 796 } },
			cave = { told = "The crew landed at the divers' cave.", spot = { -488, 634, y = 2 }, look = { -610, 566 }, wait = 75, near = 230, object = "Auntie Sun", ask = "Help Auntie Sun aboard", cheer = "Mind the third step. That's the one that got me.",
				cast = "sun", folk = { { -474, 626 } }, boat = { -470, 650 }, y = 2, blaze = { { 58, 612 } }, heart = { name = "the divers' cave", at = { -480, 618 } } },
			left = { 4, 778 },
		},
		places = {
			yuna = { at = { 14, 604 }, look = { 0, 640 }, say = { "Beds are up. Wet cloths are in the bucket. Take one.", "Any order you like. But when the mountain breathes in, get to a roof or a grandfather." },
				lost = { "Half my boxes burned on that deck. Please don't get hurt. I mean it.", "Any order you like. But when the mountain breathes in, get to a roof or a grandfather." } },
			ko = { at = { -16, 606 }, look = { 0, 640 }, say = { "Five hearts, five grandfathers. Any heart fits any of them. They aren't proud.", "The harbor one is right up those steps. He's the kindest. Start with him." } },
			boram = { at = { -9, 578 }, look = { 0, 620 }, say = { "Cloud's up on the pasture, in the north. He comes if you've got tangerines.", "You said I could stay. ...You didn't say I couldn't." }, back = { "I left another note. It only says: back soon. That's not a lie if you come back.", "Next time I'll ask first. If you're not busy." } },
			baek = { at = { 6, 762, y = 5 }, look = { 0, 700 }, say = { "Engine's running. Mother's gone back in the water. She says it's cleaner.", "I'm not leaving without every last one of her divers." } },
		},

		-- ── ACT TWO: THE GREY ── at the height of the tasks the mountain breathes out over everything (film). For two
		-- and a half minutes nobody sees further than their own lamp. Five people stand still out there; and a girl
		-- who has gone up for her pony. Take a hand, walk (don't run) to the village or to a grandfather who is awake
		grey = {
			tasks = 2, after = 7 * 60, -- (when two tasks are done, or after seven minutes)
			seconds = 150, wide = 90, close = 44, pace = 30, hands = 2, hold = 0.4,
			wake = 2, swarm = { "ashen_lycan", "magma_slime" },
			verb = "Take their hand", object = "Somebody lost",
			ask = "Find who is lost in the ash, and lead them to a shelter", lead = "Lead them to a shelter. Don't run: they follow your lamp.",
			open = "Nobody sees a thing out there. Follow the little lights, take a hand, and walk slowly.",
			full = "You've only got two hands.", behind = "You were too quick: they've lost your light.",
			wait = { "Hello? I can't see you any more!", "Wait! Please wait for me!", "Where did you go?" },
			thanks = { "Is that the village? I walked past it twice.", "Your hand's all sweaty. I don't mind.", "I'd stopped shouting. I thought nobody was out here." },
			lost = {
				{ -170, 650, "I was only going to fetch the washing in." },
				{ -300, 480, "Are you real? I waved at a tree for ten minutes." },
				{ 120, 400, "I can't find my brother. He can't find me either, then.", small = true, safe = "He's here! He was here the whole time!" },
				{ 300, 430, "I kept the lamp on. You said to keep the lamp on." },
				{ 170, 640, "The sea's that way. Or that way. I stopped, in case." },
			},
			girl = { 424, 516, "" },
			-- (the choice. both: he is heard, and he walks slowly)
			pony = {
				name = "Cloud", close = 30, pace = 17, pack = 3, per = 0.5, home = { -16, 586, 0.6 },
				verb = { girl = "Take only Boram", both = "Lead them both" },
				said = { girl = "No! He's scared! He's just scared! ...Cloud, stay. Stay there. Please.", both = "He'll come if you go slowly. He doesn't like bags. Have you got a bag?" },
				safe = { girl = "He'll be all right. Ponies know the way. ...They do, don't they?", both = "Did you see? He wasn't scared at all. I was scared. He wasn't." },
			},
			shut = {
				all = "The ash lifts. All %d of %d are in. Somebody is laughing in the village.",
				some = "The ash lifts. %d of %d found the way in. Somebody's lamp is still out there, on the ground.",
				none = "The ash lifts. Nobody else came in. There are little lamps out there, on the ground.",
			},
		},
		-- ── ACT THREE: THE SIXTH GRANDFATHER ── the mountain splits at dusk (film) and fire runs down its stair.
		-- At the foot stands one more stone grandfather, half carved: Mason Ko's. He never had a heart. Give him one of
		-- the others', and he walks up before you, and holds the fire back with both hands
		sixth = {
			name = "The Sixth Grandfather",
			-- the stair, from the village up to the rim (server/HunterLive/Jeju, paths)
			way = { { 0, 18, 490 }, { -64, 34, 390 }, { 60, 50, 300 }, { -80, 76, 226 }, { 96, 112, 166 }, { -92, 150, 104 }, { 88, 188, 46 }, { -66, 218, 2 }, { 0, 234, -56 }, { 0, 234, -110 } },
			seat = { -66, 380 }, look = { -20, 440 },
			first = 9, every = 21, warn = 3, speed = 88, ahead = 130, -- (the fire: seconds; how fast it runs; how far above the first of you it starts)
			half = 7.5, wide = 26, hurt = 0.12, bathe = 2.8, open = 1.3, back = 0.08, -- (how broad it is; what it takes; back: a heart given makes the drake so much stronger, more than its grandfather took from him; what lives in fire stands still so long, and takes this much more)
			wakes = 3.4, pace = 7.5, near = 48, foe = 17, short = 30, circle = 17, top = 62, wait = 45,
			ko = { at = { -54, 390 }, look = { -30, 430 },
				open = "This is him. The sixth. I started him when my son was born, and I stopped when... I stopped.",
				none = "This is him. The sixth. All he needs is a heart, and there isn't one awake to ask." },
			choice = {
				seconds = 26, near = 80,
				ask = "Mason Ko's sixth grandfather has no heart. Give him one of the others'?",
				-- (the first is what a draw means)
				{ id = "wake", mark = "Give him a heart", board = "GIVE HIM A HEART\nHe walks before you and holds the fire. One grandfather goes dark.", at = { -46, 398 }, look = { -22, 440 }, color = { 255, 196, 104 }, verb = "Give him a heart",
					said = "%s gives him his. ...Look. Look! He has his mouth open. I never finished his mouth." },
				{ id = "sleep", mark = "Let him sleep", board = "LET HIM SLEEP\nThe others stay awake. Keep to the edge of the stair.", at = { -76, 404 }, look = { -40, 444 }, color = { 129, 200, 255 }, verb = "Let him sleep",
					said = "No. You're right. The others have only just woken up. ...Keep to the edge, all of you." },
				own = "Then he has mine. The small one, that I kept. ...Look. Look! He opens his eyes.",
				none = "They've gone up already? Then he sleeps. Keep to the edge! The edge!",
			},
			say = "FIRE ON THE STAIR! Get behind him, or to the edge.", edge = "FIRE ON THE STAIR! Get to the edge.", good = "Good. Stay behind him.",
			walks = "Go up with the sixth grandfather. He holds the fire. Magma hearts left: %d.",
			held = "He can't get past. Clear his way. Magma hearts left: %d.",
			alone = "He waits for you. He only walks where somebody walks with him. Hearts left: %d.",
			last = "The way is clear. He's nearly at the top.",
		},
		camp = {
			people = { who = { { "pil", { 22, 582 }, { 0, 620 }, "I stayed with my trees until the last one had a wet blanket on. They're only trees. I know." } }, more = { { 28, 588 }, { 26, 576 } } },
		},

		-- ── ACT FOUR: THE DRAKE ── he sits in the crater. Granny Oh has come up all those steps, and she isn't the
		-- only one: whoever was saved does something in the fight. Then the quay: snow on the mountain, or the last ferry
		last = {
			voice = "oh", radio = { -25, -70 },
			flag = "isle_jj", tale = "tl_tangerine_1", both = { isle_jj_both = { "boram", "cloud" } },
			needs = { boram = { "boram" }, sun = { "sun", "people" } },
			with_ = { boram = "cloud", ko = "sixth", yuna = "medicine" },
			order = { "baek", "oh", "ko", "yuna", "boram", "sun", "pil" }, stays = "oh",
			hall = {
				oh = { at = { -19, -68 }, look = { 0, -150 } },
				ko = { at = { 20, -68 }, look = { 0, -150 } },
				yuna = { at = { 12, -64 }, look = { 0, -150 } },
				boram = { at = { -11, -63 }, look = { 0, -150 } },
			},
			pony = { -6.5, -64 },
			with = "Six hundred and forty steps. At my age. ...There he is. Isn't he rude? Don't worry. We've all come.",
			alone = "I came up on my own. ...I'd rather hoped there'd be more of us. Never mind. Chins up.",
			helps = {
				{ id = "people", part = 1, after = 6, who = "oh", kind = "steam", line = "You look warm, young man. ...DIVERS! BUCKETS!", hud = "The divers' seawater put out his guard." },
				{ id = "grey", part = 1, after = 26, who = "radio", kind = "rim", edge = 46, most = 5, line = "It's us! From the ash! You held our hands. Look up! We've brought all the lamps!", hud = "The people you led home hold the rim with their lamps. It falls in less far." },
				{ id = "light", part = 2, after = 5, who = "radio", kind = "light", seconds = 3, line = "Hello? I've got the big lamp out on the cape. I'm going to shine it at him. Is that allowed?", hud = "He can't see! Hit him now." },
				{ id = "medicine", part = 2, after = 26, who = "yuna", kind = "heal", share = 0.2, line = "Stand still, all of you! I did not carry six boxes up here to take them home again!", hud = "Nurse Yuna's medicine. You can breathe again." },
				{ id = "cloud", part = 3, after = 6, who = "boram", kind = "bell", share = 0.25, most = 6, line = "Shake, Cloud! Shake! ...They like his bell! Everybody likes his bell!", hud = "Cloud's bell leads some of them away." },
				{ id = "sixth", part = 4, after = 16, who = "ko", kind = "hold", walk = 2.6, seconds = 4.5, open = 1.2, line = "He's getting up. I didn't ask him to. Did you ask him? ...HE'S GOT HIM!", hud = "The sixth grandfather holds him! Hit him now." },
			},
			guards = 4,
			wait = { won = 5.2, lost = 2.4 },
			light = { home = "home", away = "away" }, snow = true,
			crew = { 0, 762, gap = 5, look = { 0, 792 } },
			face = { 0, 720 }, stream = { 0, 786 }, count = { "quay", "grey" }, ends = { sixth = "sixth", cloud = "cloud", light = "light" },
			home = "%d people came home on the ferries.",
			pier = {
				baek = { { 6, 790 }, "Snow! In my engine! ...Look at me. I'm happy about snow in my engine." },
				oh = { { 2, 792 }, "It's stopped growling. I told it to. I told it for four days." },
				ko = { { -4, 790 }, "He won't come down. He likes it up there. ...I finished his mouth. He's smiling.", "I'll go up again on Sunday, with my chisel. He's waited long enough for a mouth." },
				yuna = { { 9, 786 }, "Nobody needs me. For the first time in four days, nobody needs me. Can I sit down?", "I've used my own scarf as a bandage. It's a good scarf. It's a very good bandage." },
				boram = { { -8, 787 }, "Cloud's had nine tangerines. He isn't sorry. I am, a bit.", "Ponies know the way. So I'm waiting. Somebody has to be here when he comes." },
				sun = { { -1, 785 }, "Fifty years I've dived here. It's never been this quiet. I don't trust it." },
				pil = { { 12, 789 }, "Every tree's still got its blanket on. They can keep them. It's cold up there." },
			},
		},

		films = {
			crossing = { seconds = 8, kicker = "ACT ONE", title = "JEJU", sub = "Ash on the water" },
			grey = { seconds = 8, kicker = "ACT TWO", title = "THE GRAY", sub = "The mountain breathes out" },
			stair = { seconds = 8, kicker = "ACT THREE", title = "THE SIXTH", sub = "Fire on the crater stair" },
			home = { seconds = 8, kicker = "THE END", title = "SNOW", sub = "%d people came home" },
			away = { seconds = 8, kicker = "THE END", title = "THE LAST FERRY", sub = "%d people are on it" },
		},
		pay = {
			{ wear = "wr_deep_pearl_cord", say = "Granny Oh hung a pearl round your neck. She found it when she was nine." },
			{ wear = "wr_tangerine_sprig", say = "Uncle Pil's pickers tucked a tangerine leaf behind your ear. It means: one of us." },
			{ wear = "wr_stone_cuff", say = "Mason Ko closed a cuff of black stone round your wrist. He cut it while you were up there." },
			-- (won: said on the quay, after the film. client/SmallFriend)
			{ wear = "wr_little_grandfather", needs = "sixth", say = "The sixth grandfather put a warm pebble in your hand. Look behind you.", other = "Mason Ko cut you a pebble from the stone that slept. It's warm. Look behind you." },
		},
		keep = {
			{ id = "people", goal = "people", name = "the divers and the pickers", people = 9 },
			{ id = "sun", name = "Auntie Sun", people = 1 },
			{ id = "light", goal = "light", name = "the cape light" },
			{ id = "grey", name = "out of the ash", of = 5 },
			{ id = "boram", name = "Boram", people = 1 },
			{ id = "cloud", name = "Cloud the pony" },
			{ id = "sixth", name = "the sixth grandfather" },
			{ id = "ward", name = "one grandfather's heart", loss = true }, -- (never saved: what the sixth one costs)
			{ id = "medicine", name = "the medicine" },
			{ id = "quay", name = "from the quay", of = 4 },
		},
	},
}

-- (the third, Kettlehorn: its own file)
Story.ARC.kettlehorn = require(script.Parent:WaitForChild("KettlehornStory")) :: any

-- along a way of points { x, y, z }, `s` studs from its start (flat): how long it is, the place, and which way it goes
function Story.along(way: any, s: number): (number, Vector3, Vector3)
	local gone, at, dir = 0, Vector3.new(way[1][1], way[1][2], way[1][3]), Vector3.new(0, 0, -1)
	local found = false
	for i = 1, #way - 1 do
		local a, b = way[i], way[i + 1]
		local flat = Vector3.new(b[1] - a[1], 0, b[3] - a[3])
		local long = flat.Magnitude
		if not found and (s < gone + long or i == #way - 1) then
			found = true
			local k = math.clamp((s - gone) / math.max(1, long), 0, 1)
			-- (flat on the pad at each bend, a slope between: server/HunterLive/IslandLand lays it so)
			local pad = math.min(10, long * 0.3)
			local up = math.clamp((k * long - pad) / math.max(1, long - pad * 2), 0, 1)
			at, dir = Vector3.new(a[1] + flat.X * k, a[2] + (b[2] - a[2]) * up, a[3] + flat.Z * k), flat.Unit
		end
		gone += long
	end
	return gone, at, dir
end
-- where a place (in the island's own studs) is by such a way: how far along it, how far beside its middle, how high the
-- way is there, and which way it goes. A way that folds over itself: the leg at your own height
function Story.beside(way: any, x: number, y: number, z: number): (number, number, number, Vector3)
	local best, s, side, high, dir = math.huge, 0, 0, 0, Vector3.new(0, 0, -1)
	local gone = 0
	for i = 1, #way - 1 do
		local a, b = way[i], way[i + 1]
		local dx, dz = b[1] - a[1], b[3] - a[3]
		local long = math.sqrt(dx * dx + dz * dz)
		local k = math.clamp(((x - a[1]) * dx + (z - a[3]) * dz) / math.max(1, long * long), 0, 1)
		local d = math.sqrt((x - a[1] - dx * k) ^ 2 + (z - a[3] - dz * k) ^ 2)
		local at = a[2] + (b[2] - a[2]) * k
		if d + math.abs(y - at) * 0.7 < best then
			best = d + math.abs(y - at) * 0.7
			s, side, high, dir = gone + long * k, d, at, Vector3.new(dx / math.max(1, long), 0, dz / math.max(1, long))
		end
		gone += long
	end
	return s, side, high, dir
end

return Story
