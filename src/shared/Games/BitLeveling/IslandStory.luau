--[[
	THE STORY AN ISLAND ARC IS PLAYED AS (BitLeveling, ORIGINAL GAME CONTENT; pure data). The operation
	is IslandArcs' (its stages, tasks and numbers); this says who it is about, what they stand to lose and
	what is said. server/HunterLive/IslandActs tells it, client/SaltwindFilm films it.

	Four acts, one film in each (never more than eight seconds):
	  1 THE CROSSING   the boat: who is on it, people in the water, where to land; and the landing
	  2 THE TIDE       the eight tasks. What is done first is saved, what is left goes
	  3 THE WINGS      dusk, the way down, and somebody from the boat in the glass
	  4 THE QUEEN      whoever was saved does something in her fight; the end is told by who lived

	  cast    the people with a name. look: fields of Hunter/Looks. Each is this game's own
	  ride    the boat: how long, who stands where (studs from her keel: +x right, -z ahead), what they say
	  keep    what can be saved. goal: the task it hangs on; choice: one the crew makes
	  films   the four moments: when, the words on the card
	  after   who stands at the harbour when the boats come home, and what the news says
	Words on a screen: short, and none of them twice.
]]

local Story = {}

Story.FILM_MOST = 8 -- (no film is longer)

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
				ask = "Where do we land?",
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
			pier = { extra = { 4, -4 }, wait = 16, object = "Someone waiting", ask = "Help the people on the pier aboard", cheer = "You came. I said they'd come. Didn't I say?",
				folk = { { 53, 818 }, { 67, 815, small = true }, { 57, 808 }, { 64, 806, small = true } }, boat = { 69, 862 } },
			cape = { spot = { 906, 838, y = 2 }, look = { 1000, 700 }, wait = 75, near = 240, object = "Old Hollis", ask = "Help Old Hollis aboard", cheer = "The tide went out on Tuesday. It never goes out on a Tuesday.",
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
			birk = { who = { { "birk", { 78, 574 }, { 60, 600 }, "I wasn't sick once. ...Twice. Don't tell my mum." } }, more = { { 83, 570 } } },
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
			radio = { 92, -604, up = 2.4 },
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
				{ id = "birk", part = 1, after = 6, who = "birk", kind = "charges", line = "Mum, cover your ears! Fire in the hole!", hud = "Birk's charges took her guard." },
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
			glass = 230,
			pier = {
				ros = { { 66, 846 }, "He was sick the whole way over. Look at him. Isn't he lovely?", "I'll wait a bit longer. There's always another boat." },
				birk = { { 62, 848 }, "I'm fine, Mum. Mum. People are looking." },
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

		-- ── WHAT EACH ACT LEAVES YOU WITH ── one piece you can see on yourself, the first time (the fourth is
		-- the island's own: IslandArcs, wear)
		pay = {
			{ wear = "wr_tern_whistle", say = "Captain Ros hung a whistle on a cord round your neck." },
			{ wear = "wr_keeper_lantern", say = "The keeper's lantern is yours to carry now." },
			{ wear = "wr_glass_feather", say = "A splinter of the great wing fell at your feet. You put it behind your ear." },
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
}

return Story
