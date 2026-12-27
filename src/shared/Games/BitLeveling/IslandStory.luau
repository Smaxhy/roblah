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

		-- ── THE FILMS ── one an act. seconds: how long it holds everybody (FILM_MOST at most)
		films = {
			crossing = { seconds = 8, kicker = "ACT ONE", title = "SALTWIND ISLAND", sub = "The crossing" },
		},

		-- ── WHAT EACH ACT LEAVES YOU WITH ── one piece you can see on yourself, the first time (the fourth is
		-- the island's own: IslandArcs, wear)
		pay = {
			{ wear = "wr_tern_whistle", say = "Captain Ros hung a whistle on a cord round your neck." },
			{ wear = "wr_keeper_lantern", say = "The keeper's lantern is yours to carry now." },
			{ wear = "wr_glass_feather", say = "A splinter of the great wing fell at your feet. You put it behind your ear." },
		},

		-- ── WHAT CAN BE SAVED ── in the order the end tells them. of: how many there are
		keep = {
			{ id = "min", goal = "people", name = "Min's class" },
			{ id = "maud", name = "Miss Maud" },
			{ id = "birk", goal = "wreck", name = "the Marigold's crew" },
			{ id = "light", goal = "relay", name = "the cape light" },
			{ id = "hollis", name = "Old Hollis" },
			{ id = "bell", goal = "knights", name = "the school's bell" },
			{ id = "water", name = "from the water", of = 4 },
			{ id = "pier", name = "from the pier", of = 4 },
		},
	},
}

return Story
