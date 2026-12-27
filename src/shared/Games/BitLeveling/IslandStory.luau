--[[
	THE STORY AN ISLAND ARC IS PLAYED AS (BitLeveling, ORIGINAL GAME CONTENT; pure data). The operation
	is IslandArcs' (its stages, tasks and numbers); this says who it is about, what they stand to lose and
	what is said. server/HunterLive/IslandActs tells it, client/SaltwindFilm films it.

	Four acts, one film in each (never more than eight seconds):
	  1 THE CROSSING   the boat: who is on it, what is known, and where to land
	  2 THE TIDE       the landing and the eight tasks. What is done first is saved, what is left goes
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
			boat = "TERN", at = { 60, -5, 1560 }, deck = 11.2, seconds = 74, film = 34, least = 6,
			-- (where the Hunters come aboard: amidships, everyone facing the bow and the two boards)
			berths = { { -2.5, 1 }, { 2.5, 1 }, { -5, -3 }, { 5, -3 }, { -2.5, -7.5 }, { 2.5, -7.5 }, { 0, 5 }, { -5.5, 3.5 }, { 0, -11 }, { -4, -13.5 }, { 4, -13.5 }, { -2.6, 7 }, { 0, 1.5 }, { -6.5, -6.5 }, { 5.6, -7 }, { 0, -14.5 } },
			-- (who, where on deck, where they look)
			people = {
				{ "ros", { 3.4, 8 }, { 0, -20 } },
				{ "maud", { 2.6, -28.5 }, { 2.6, -90 } },
				{ "tilda", { 7.4, -11 }, { -4, -7 } },
				{ "corin", { -7.4, -11 }, { 3, -6 } },
			},
			crew = { { "hunter", { -4.2, -27 }, { -14, -90 } }, { "hunter", { 7.2, 4.6 }, { -4, -6 } } },
			radio = { -5.4, 8.2 },
			lines = {
				{ 2, "ros", "Mind the ropes. Nine years I've sailed this, and it was always day-trippers." },
				{ 8, "maud", "I'm the teacher over there. I left my class on the school roof, and rowed for help." },
				{ 14.5, "radio", "It's Min. We're still on the roof. There are thirty of us. I counted twice." },
				{ 21, "maud", "Keep your torch on, Min. I'll be back before the bell." },
				{ 27, "tilda", "See that? Three flashes, then nothing. That's my grandpa. It means he's still there." },
				{ 43.5, "corin", "That cloud is the swarm. It seals people in glass. Asleep, not gone. That's what we know." },
				{ 51, "ros", "My Birk's stuck on the reef, on the Marigold. So. Pier or cape? You choose." },
			},
			-- what each says when somebody stops to talk to them
			talk = {
				ros = { "Birk gets seasick. On a boat. My own boy. Don't tell him I told you.", "She's called the Tern. She's small, she's loud, and she's never once been late." },
				maud = { "I ring the school bell at nine. Every day. I'm not missing it now.", "Min counts things when she's scared. So I ask her to count." },
				tilda = { "I'm bringing his kettle back. He'll say he never missed it.", "If I get the mast on Gull Hill going, the light has power again." },
				corin = { "I've packed forty beds. I'd like to bring them all home empty.", "If you go down, I'll get you up. Twice, maybe. Try not to need three." },
			},
			-- THE FIRST CHOICE
			choice = {
				ask = "WHERE DO WE LAND?",
				{ id = "pier", name = "THE PIER", board = "THE PIER\nPeople wait there. So does the swarm.", at = { -6.5, -18.5 }, color = { 255, 196, 104 }, verb = "Land at the pier",
					said = { "ros", "The pier, then. Hold on to something." }, line = "You land where people are waiting. The swarm saw the boat too." },
				{ id = "cape", name = "THE CAPE", board = "THE CAPE\nSafe and quiet. Nobody waits there.", at = { 6.5, -18.5 }, color = { 129, 233, 225 }, verb = "Land at the cape",
					said = { "ros", "The cape. Nice and quiet. ...They'll have seen us turn." }, line = "You land where it's quiet. It's a long walk to the camp." },
				none = { "ros", "Nobody says a word. The pier, then. I'm not turning my back on them." },
			},
		},
		-- (the pier: a harder first wave, an easier second. The cape: nobody at your back, and half the island to cross)
		landing = {
			pier = { extra = { 4, -4 }, wait = 7 },
			cape = { spot = { 906, 838, y = 2 }, look = { 1000, 700 }, wait = 70, near = 240 },
			folk = { { 53, 806 }, { 66, 803 }, { 58, 799 }, { 63.5, 809 } },
			cheer = "You came. I said they'd come. Didn't I say?",
			left = { 58, 804 },
		},

		-- ── WHAT CAN BE SAVED ── in the order the end tells them
		keep = {
			{ id = "min", goal = "people", name = "Min's class", home = "min" },
			{ id = "maud", choice = "maud", name = "Miss Maud", home = "maud" },
			{ id = "birk", goal = "wreck", name = "the Marigold's crew", home = "birk" },
			{ id = "light", goal = "relay", name = "the cape light", home = "hollis" },
			{ id = "bell", goal = "knights", name = "the school's bell" },
			{ id = "pier", choice = "pier", name = "the people on the pier" },
		},
	},
}

return Story
