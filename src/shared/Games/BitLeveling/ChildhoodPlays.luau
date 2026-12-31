--[[
	A CHILDHOOD YOU PLAY: the places and the people (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1).
	Plain data for three hands: server/HunterLive/ChildhoodPlace builds `street` from the city's pieces,
	server/HunterLive/Childhood checks where the child has been against `marks`, and client/ChildhoodPlays plays it.
	The words of the cards these take the place of are Events/Childhood_Cards; the rules are Childhood.luau.

	(A color is { red, green, blue }: these tables are read where there is no Roblox, too.)
	A SPOT is { x, s, y? } in studs: x to the right of the middle of the road, s down the street from where you start.

	A PLAY
		id       its card. That card's choices ARE the endings: 1, 2, 3
		street   what stands there (ChildhoodPlace: THING)
		sky      the light it's played in (client/Childhood: SKIES)
		start    where you stand first
		people   who is there: { role = "pal" | "rival" | "kin" } of this life, or somebody of this street
		         (name, look = Hunter/Looks' fields: a table, a word is not looked at; scale, age)
		marks    spots the server watches: { x, s, r }: have you been there?
		ends     what each ending asks for: marks you must have been at. The last one asks for nothing
		says     the line under AGE 8, before the picture comes up. {pal}, {a}: somebody's name
		words    what they say, and the goals (client/ChildhoodPlays asks for them by name)
		hops     where somebody running the middle of the street has to jump, or duck: { s, half, high }
		way      { x, s, high }: where the way on is, when something stands across the road (an arrow stays there
		         until you're over); lane: the way round it, for everybody else
]]

local P: any = {}

-- ── five: a game in your own street ────────────────────────────────────────
P.street = {
	{
		id = "ch_street_1", game = "tag",
		sky = "morning",
		says = "Somebody new has moved in across the road.",
		street = {
			seed = 5, length = 92, looks = { "brick", "apartment", "shops" }, heights = { 20, 32 }, lamps = { 24, 66 },
			things = {
				{ "door", x = -1, s = 12 }, { "door", x = 1, s = 26, color = { 58, 120, 190 } },
				{ "tree", x = -17, s = 34, k = 1.3 }, { "tree", x = 13, s = 62, k = 1.5 }, { "tree", x = -17, s = 80, k = 1.2 }, { "bench", x = 19, s = 44 }, { "planter", x = 18, s = 14 }, { "hydrant", x = 14.8, s = 36 },
				{ "car", x = -9.4, s = 52, yaw = 0, style = "hatch", color = { 230, 190, 80 } }, { "crates", x = 7, s = 40, w = 6 }, { "crates", x = -2, s = 72, w = 9 }, { "stall", x = 17.4, s = 80, n = 2 }, { "flags", s = 50, y = 15 },
			},
		},
		start = { -8, 10 },
		people = { a = { role = "pal" }, b = { role = "kin", name = "Mom", look = { preset = "office", figure = "feminine", beard = "none", headwear = "none", extra = "none", marks = "none" }, slow = true } },
		spots = { a = { 8, 56 }, b = { -18.6, 12, 0.6 }, first = { 6, 25 } },
		marks = { a = { 8, 56, 10 }, b = { -18, 12, 10 } },
		ends = { { "a" }, {} },
		route = { { 9, 30 }, { -4, 44 }, { -2, 62 }, { 6, 76 }, { -9, 78 }, { -13, 60 }, { -14, 42 }, { -3, 30 }, { 12, 50 }, { 2, 56 }, { 10, 70 }, { -6, 66 } },
		hops = {},
		words = {
			go = "Go and say hello", hello = { "This is my street. Is it your street?", "Then you're IT!" },
			play = "CATCH {pal}", caught = { "That one didn't count!", "How are your legs so FAST?", "Okay. Okay! You win." }, tease = { "Can't catch me!", "Over here, slowpoke!", "Ha! Missed!" },
			run = "NOW RUN! {pal} IS IT", swap = { "MY turn! Run!", "I'm coming!", "Got you! You're good at this.", "Okay! Stop! You never get TIRED." },
			call = "Dinner! In you come!", ask = "ONE MORE GAME, OR GO IN?", stay = "ONE MORE GAME", home = "GO IN", again = "Pleeease! One more!",
			endA = { "Same time tomorrow?", "Same time every day." }, endB = { "I'm across the road! The blue door!", "See you tomorrow!" },
		},
	},
	{
		id = "ch_street_2", game = "ball",
		sky = "dusk",
		says = "A ball comes over the wall. Then somebody comes after it.",
		street = {
			seed = 14, length = 96, looks = { "apartment", "brick" }, heights = { 24, 38 }, lamps = { 30, 74 },
			things = {
				{ "door", x = -1, s = 14, color = { 70, 130, 90 } }, { "tree", x = -17, s = 30, k = 1.4 }, { "bench", x = -19, s = 46 }, { "tree", x = 17, s = 26, k = 1.2 }, { "planter", x = 18, s = 44 },
				{ "car", x = 9, s = 50, yaw = 0, style = "van", color = { 210, 220, 226 } }, { "vending", x = -21, s = 60 }, { "hydrant", x = -14.8, s = 20 },
				-- (up here is where it goes, of course)
				{ "steps", list = { { 6, 66, 2.6, 6, 5 }, { 12.6, 68, 5.2, 6, 6 }, { 17, 74.5, 7.8, 9, 6 } } }, { "crates", x = -8, s = 80, w = 10 }, { "flags", s = 60, y = 15 },
			},
		},
		start = { -7, 10 },
		people = { a = { role = "pal" }, b = { role = "kin", name = "Mom", look = { preset = "office", figure = "feminine", beard = "none", headwear = "none", extra = "none", marks = "none" }, slow = true } },
		spots = { a = { 0, 60 }, b = { -18.6, 14, 0.6 }, first = { 2, 26 }, top = { 17, 74.5, 7.8 } },
		marks = { a = { 0, 60, 10 }, b = { -18, 14, 10 } },
		ends = { { "a" }, {} },
		hops = {},
		words = {
			go = "Run into the ball to kick it back", hello = { "That's my ball! ...You can kick it.", "WHOA. Do it again!" },
			play = "KICK IT TO {pal}", caught = { "Mine!", "Higher! Kick it HIGHER!", "Uh oh." }, tease = { "To me! To me!" },
			up = "It's on top of the boxes!", climb = "CLIMB UP AND GET THE BALL", got = "I've got it!",
			call = "Dinner! In you come!", ask = "GIVE IT BACK, OR KEEP IT?", stay = "GIVE IT BACK", home = "TAKE IT HOME", again = "Bring it here! It's my only one!",
			endA = { "You climbed ALL that? For my ball?", "It's half yours now. That's the rule." }, endB = { "Hey! That's my... Okay. Bring it tomorrow!", "PROMISE?" },
		},
	},
	{
		id = "ch_street_3", game = "lava",
		sky = "morning",
		says = "{pal} says the floor is lava. {pal} is never wrong about this.",
		street = {
			seed = 29, length = 140, looks = { "brick", "shops", "apartment" }, heights = { 20, 34 }, lamps = { 40, 84, 124 },
			things = {
				{ "door", x = -1, s = 12, color = { 200, 120, 50 } }, { "tree", x = -18, s = 32, k = 1.3 }, { "tree", x = 18, s = 60, k = 1.4 }, { "planter", x = -19, s = 58 }, { "tree", x = -18, s = 96, k = 1.2 }, { "flags", s = 34, y = 15 }, { "flags", s = 78, y = 15 }, { "flags", s = 118, y = 15 },
				-- (the last two: where {pal} stops, and the last rock)
				{ "steps", list = {
					{ -3, 24, 2.2, 7, 6 }, { 3, 34, 2.6, 7, 6 }, { -3, 44, 3.2, 7, 6 }, { 4, 54, 3.8, 7, 6 }, { -2, 64, 3.2, 6, 6 }, { -7, 73.5, 2.6, 6, 6 }, { 0, 82, 3.2, 6, 6 },
					{ 6, 91, 3.8, 6, 6 }, { -3, 101, 3.2, 7, 6 }, { 2, 112, 2.6, 7, 6 }, { 0, 125, 2.2, 13, 7 },
				} },
				{ "car", x = 9.4, s = 16, yaw = 180, style = "sedan", color = { 90, 140, 190 } }, { "bench", x = 19, s = 122 },
			},
		},
		start = { -3, 12 },
		people = { a = { role = "pal" }, b = { role = "kin", name = "Mom", look = { preset = "office", figure = "feminine", beard = "none", headwear = "none", extra = "none", marks = "none" }, slow = true } },
		spots = { a = { -3, 101, 3.2 }, b = { 0, 125, 2.2 }, first = { -3, 24, 2.2 } },
		marks = { a = { -3, 101, 6, 4 }, b = { 0, 125, 8 } },
		ends = { { "a" }, {} },
		hops = {},
		words = {
			go = "Jump up next to {pal}", hello = { "Get up here! Quick! Your shoes!", "The floor is LAVA." },
			play = "DON'T TOUCH THE LAVA", caught = { "Yes! Next one!", "Don't look down!", "Two more!" }, tease = { "OW! That's one foot gone.", "Now you've got no feet.", "How are you still walking?" },
			call = "I can't! It's too far!", ask = "GO BACK FOR {pal}, OR WIN?", stay = "TAKE MY HAND", home = "THE LAST ROCK", again = "Don't leave me! I'll be SOUP!",
			endA = { "You came back. Into LAVA.", "I'd have been soup." }, endB = { "You win. I'm soup now.", "I'm haunting you. I'm a soup ghost." },
		},
	},
	{
		id = "ch_street_4", game = "tag",
		sky = "dusk",
		says = "There's a monster in your street. It's about as big as you are.",
		street = {
			seed = 61, length = 92, looks = { "shops", "apartment", "brick" }, heights = { 22, 34 }, lamps = { 20, 60 },
			things = {
				{ "door", x = -1, s = 12, color = { 90, 80, 150 } }, { "door", x = 1, s = 24, color = { 206, 90, 70 } },
				{ "tree", x = 17, s = 40, k = 1.5 }, { "tree", x = -17, s = 60, k = 1.3 }, { "bench", x = -19, s = 40 }, { "planter", x = 18, s = 66 }, { "vending", x = 21, s = 14 },
				{ "car", x = 9.4, s = 58, yaw = 180, style = "van", color = { 236, 236, 232 } }, { "crates", x = -7, s = 46, w = 7 }, { "crates", x = 4, s = 76, w = 9 }, { "stall", x = -17.4, s = 80, n = 4 }, { "flags", s = 34, y = 15 }, { "flags", s = 74, y = 16 },
			},
		},
		start = { -8, 10 },
		people = { a = { role = "pal" }, b = { role = "kin", name = "Mom", look = { preset = "office", figure = "feminine", beard = "none", headwear = "none", extra = "none", marks = "none" }, slow = true } },
		spots = { a = { -2, 58 }, b = { -18.6, 12, 0.6 }, first = { 5, 24 } },
		marks = { a = { -2, 58, 10 }, b = { -18, 12, 10 } },
		ends = { { "a" }, {} },
		route = { { 6, 32 }, { -6, 34 }, { 1, 48 }, { 0, 66 }, { -9, 72 }, { -12, 52 }, { -13, 32 }, { 3, 24 }, { 12, 36 }, { 2, 58 }, { -10, 62 }, { 13, 72 } },
		hops = {},
		words = {
			go = "Go up to the monster", hello = { "RAAAR. That means hello.", "Now you have to CATCH me!" },
			play = "CATCH THE MONSTER", caught = { "That was only my tail!", "That was my OTHER tail!", "Aaargh! You got me. I'm {pal}." }, tease = { "GRRR!", "Monsters don't get tired!", "I'm eating a car! Look!" },
			run = "RUN! THE MONSTER'S HUNGRY", swap = { "Now I chase YOU! RAAAR!", "RAAAR! Dinner!", "Chomp! That was your arm.", "Monsters... need... a rest." },
			call = "Dinner! In you come!", ask = "BE THE MONSTER, OR GO IN?", stay = "MY TURN TO ROAR", home = "GO IN", again = "Now YOU'RE the monster! Please!",
			endA = { "That's a really good roar.", "Tomorrow we'll be TWO monsters." }, endB = { "Good night, Hunter!", "The monster's across the road, if you need it!" },
		},
	},
}

-- ── eight: the siren ────────────────────────────────────────────────────────
P.siren = {
	{
		id = "ch_siren_1",
		sky = "dusk", siren = "ember",
		street = {
			seed = 11, length = 236, looks = { "shops", "brick", "shops", "apartment" }, heights = { 22, 36 }, side = { s = 126, w = 30, x = 1 },
			things = {
				{ "flags", s = 26, y = 15 }, { "flags", s = 52, y = 16 },
				{ "stall", x = -17.4, s = 14, n = 1 }, { "stall", x = 17.4, s = 31, n = 2 }, { "stall", x = -17.4, s = 48, n = 3 },
				{ "vending", x = 21, s = 9 }, { "tree", x = 18, s = 54 }, { "bench", x = -19, s = 30 },
				-- (somebody's stall went over: all of it in the road)
				{ "stall", x = -16, s = 82, n = 4 }, { "crates", x = -4.4, s = 82, w = 12.6 }, { "barrier", x = 7.2, s = 82, w = 10, h = 2.4 }, { "stall", x = 17.6, s = 82, n = 5 },
				{ "car", x = -9.4, s = 104, yaw = 0, style = "sedan" }, { "car", x = 9.6, s = 98, yaw = 24, style = "hatch" },
				{ "cone", x = 22, s = 116 }, { "cone", x = 21, s = 134 },
				{ "shutters", s = 158, low = 4.5, text = "MARKET HALL" }, { "hall", s = 160, to = 228 },
				{ "stall", x = -17.4, s = 178, n = 2 }, { "stall", x = 17.4, s = 190, n = 3 }, { "stall", x = -17.4, s = 200, n = 5 }, { "stall", x = -17.4, s = 215, n = 1 },
				{ "crates", x = 17, s = 176, w = 6, y = 0.6 },
				{ "shelter", s = 236, text = "SHELTER 7", h = 44 },
			},
		},
		start = { 3, 2 },
		people = {
			a = { role = "pal" },
			b = { name = "Bo", look = { preset = "chef", figure = "masculine", build = "broad", hair = "k_buzz", hairDye = "dark_brown", beard = "none", extra = "none", marks = "none" }, scale = 1, slow = true },
		},
		-- (where they are when it matters)
		spots = { a = { -13, 163 }, b = { 15.5, 199, 0.6 }, calm = { 14.6, 34 } },
		marks = { a = { -13, 163, 9 }, b = { 15.5, 199, 9 }, door = { 0, 242, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 82, 5, 3.4 }, { 158, 4, -1 } },
		gate = { 140, 126 }, beast = { "ashen_lycan", 1.7 }, fromRoof = { -20, 150 },
		hunter = "halden",
		says = "Nearly home. {pal} is hungry.",
		words = {
			walk = "Walk home with {pal}",
			calm = { "Race you to the dumplings!", "Look! She made one shaped like a fish." },
			siren = "That's not a drill. RUN!",
			run = "RUN TO THE GREEN LIGHT",
			jump = "Jump it! Jump!", under = "Go under! We're small enough!",
			stuckA = "WAIT! My bag! It's stuck!", stuckB = "Kid! Over here! It's my foot!",
			pull = "PULL", pullKey = "PRESS E TO PULL", pullTap = "TAP TO PULL", pullA = "Hold on! I've got you!", pullB = "Lean on me!",
			freeA = "It tore! Leave it, leave it!", freeB = "Ow. Ow. You're strong! Ow.",
			alone = "I'm out! Go, go!", back = "TO THE SHELTER, BOTH OF YOU",
			says = { "You went back for your friend. I saw. Good.", "You carried a man twice your size. I saw. Good.", "Good shouting, kid. They heard you. So did I." },
		},
	},
	{
		id = "ch_siren_2",
		sky = "rain", siren = "storm",
		street = {
			seed = 23, wet = true, length = 230, looks = { "brick", "apartment", "brick", "shops" }, heights = { 26, 42 }, side = { s = 146, w = 30, x = -1 },
			things = {
				{ "stop", x = 17.6, s = 24 }, { "tree", x = -18, s = 12 }, { "tree", x = -18, s = 44 }, { "tree", x = 18, s = 50 }, { "vending", x = -21, s = 26 },
				{ "puddle", x = -4, s = 14, w = 9 }, { "puddle", x = 6, s = 36, w = 12 }, { "puddle", x = -7, s = 58, w = 10 }, { "puddle", x = 3, s = 128, w = 13 }, { "puddle", x = -5, s = 186, w = 11 },
				-- (your own school bus, across the whole road; the way round is over what it hit)
				{ "bus", x = -2.4, s = 78, yaw = 90 }, { "crates", x = 18, s = 78, w = 9.6, y = 0.6 }, { "barrier", x = -20.2, s = 78, w = 5.6, y = 0.6, h = 3 },
				{ "car", x = 9, s = 108, yaw = -18, style = "van" }, { "car", x = -9.4, s = 116, yaw = 4, style = "suv" },
				{ "cone", x = -22, s = 134 }, { "cone", x = -21, s = 158 },
				-- (scaffold: up, along, down)
				{ "scaffold", decks = {
					{ -17.2, 166, 2.8, 11, 6 }, { -6, 166, 2.8, 11, 6 }, { 5.2, 166, 2.8, 11, 6 }, { 17, 166, 2.8, 11.6, 6 },
					{ -17.2, 172.4, 5.6, 11, 6.4 }, { -6, 172.4, 5.6, 11, 6.4 }, { 5.2, 172.4, 5.6, 11, 6.4 }, { 17, 172.4, 5.6, 11.6, 6.4 },
				} },
				{ "rubble", x = 0, s = 178, w = 34, n = 7 },
				{ "stop", x = 17.6, s = 206 }, { "bench", x = -19, s = 200 }, { "planter", x = -18, s = 214 },
				{ "shelter", s = 230, text = "SCHOOL SHELTER", h = 40 },
			},
		},
		start = { 2, 2 },
		people = {
			a = { role = "pal" },
			b = { name = "Pip", look = { figure = "masculine", hair = "k_messy", hairDye = "chestnut", skin = "warm", eyes = "dark", eyeShape = "round", face = "curious", build = "slim", top = "puffer", topColor = "gold", bottom = "jeans", bottomColor = "denim", beard = "none", extra = "none", headwear = "none", back = "none", marks = "none" }, scale = 0.5, child = true },
		},
		spots = { a = { -14, 158, 0.6 }, b = { 17.4, 205, 0.7 }, calm = { 17.2, 23, 0.7 } },
		marks = { a = { -14, 158, 9 }, b = { 17.4, 205, 9 }, door = { 0, 236, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 78, 5, 3.4 }, { 169, 8, 6.4 } },
		way = { 18, 78, 4 }, lane = { { 4, 60 }, { 16.4, 68 }, { 16.4, 88 }, { 4, 98 } },
		gate = { -140, 146 }, beast = { "lizardman_crocguard", 1.45 }, fromRoof = { 20, 164 },
		hunter = "quist",
		says = "It's raining. The bus has stopped. So has everybody else.",
		words = {
			walk = "Get to the bus stop with {pal}",
			calm = { "Last one there gets the wet seat!", "Why is the bus standing sideways?" },
			siren = "Gate! There's a Gate! RUN!",
			run = "RUN TO THE GREEN LIGHT",
			jump = "Over the boxes! Come on!", under = "Up on the boards! Then down!",
			stuckA = "Your bag! I went back for your bag!", stuckB = "Is this where the 12 stops?",
			pull = "TAKE HANDS", pullKey = "PRESS E TO TAKE HANDS", pullTap = "TAP TO TAKE HANDS", pulls = 1, pullA = "Leave the bag! Come ON!", pullB = "Yes. It's the 12. Hold on tight.",
			freeA = "I got it, though! I got it!", freeB = "You're a very fast bus.",
			alone = "I'm coming! I'm coming!", back = "TO THE SHELTER, BOTH OF YOU",
			says = { "Two of you, one bag. Good trade.", "Is that your brother? No? Then well done.", "You told them where to look. That was the right thing." },
		},
	},
	{
		id = "ch_siren_3",
		sky = "morning", siren = "ash",
		street = {
			seed = 37, length = 232, looks = { "apartment", "apartment", "brick" }, heights = { 34, 52 }, side = { s = 112, w = 30, x = 1 },
			things = {
				{ "tree", x = -18, s = 8, k = 1.4 }, { "tree", x = 18, s = 22, k = 1.3 }, { "tree", x = -18, s = 38, k = 1.5 }, { "tree", x = 18, s = 58, k = 1.2 }, { "bench", x = 19, s = 36 }, { "bench", x = -19, s = 22 },
				{ "planter", x = -18, s = 56 }, { "hydrant", x = 14.6, s = 46 },
				-- (the moving men left it all in the road)
				{ "crates", x = -10, s = 74, w = 24 }, { "crates", x = 13, s = 75, w = 20 },
				{ "car", x = 8.6, s = 60, yaw = 6, style = "van", color = { 222, 226, 230 } },
				{ "car", x = -9, s = 96, yaw = -30, style = "hatch" }, { "cone", x = 22, s = 100 }, { "cone", x = 21, s = 124 },
				{ "barrier", x = 0, s = 136, w = 46, h = 2.6 },
				{ "scaffold", decks = {
					{ -17, 152, 2.8, 11.4, 6 }, { -5.6, 152, 2.8, 11.2, 6 }, { 5.8, 152, 2.8, 11.2, 6 }, { 17.2, 152, 2.8, 11.4, 6 },
				} },
				{ "tree", x = -18, s = 176, k = 1.3 }, { "tree", x = 18, s = 186, k = 1.4 }, { "bench", x = 19, s = 204 }, { "planter", x = -18, s = 204 }, { "vending", x = 21, s = 214 },
				{ "car", x = -9.2, s = 190, yaw = 0, style = "suv" },
				{ "shelter", s = 232, text = "SHELTER 12", h = 60 },
			},
		},
		start = { -3, 2 },
		people = {
			a = { role = "rival" },
			b = { role = "kin", name = "your neighbor", look = { preset = "office", beard = "none", headwear = "none", extra = "none", marks = "none" }, slow = true },
			with = { role = "pal" },
		},
		spots = { a = { -14, 143, 0.6 }, b = { 17.5, 197, 0.6 }, calm = { 14.8, 40, 0.6 } },
		marks = { a = { -14, 143, 9 }, b = { 17.5, 197, 9 }, door = { 0, 238, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 74.5, 5, 3.4 }, { 136, 4, 3.2 }, { 152, 6, 3.6 } },
		gate = { 140, 112 }, beast = { "ogre", 1.15 }, fromRoof = { -20, 140 },
		hunter = "orr",
		says = "Saturday. Somebody is moving house, and it's better than television.",
		words = {
			walk = "Catch up with {with}",
			calm = { "They've got a piano! Come and see!", "They dropped a chair. It was amazing." },
			siren = "Is that... Run. RUN!",
			run = "RUN TO THE GREEN LIGHT",
			jump = "Over the boxes!", under = "Jump up! Along the boards!",
			stuckA = "I'm not stuck! Go away! ...I'm stuck.", stuckB = "Where are you? Where ARE you?",
			pull = "PULL", pullKey = "PRESS E TO PULL", pullTap = "TAP TO PULL", pullA = "Push with your other foot!", pullB = "I'm here! I'm right here!",
			freeA = "I'd have got out. Probably.", freeB = "There you are. Don't you ever... There you are.",
			alone = "I'm out! Move!", back = "TO THE SHELTER, BOTH OF YOU",
			says = { "You don't even like each other, do you? Good. Keep that.", "You found your grown-up. Hold on to that hand.", "You held the door for forty people. I counted too." },
		},
	},
	{
		id = "ch_siren_4",
		sky = "evening", siren = "ember",
		street = {
			seed = 83, length = 228, looks = { "brick", "shops", "apartment", "shops" }, heights = { 24, 40 }, side = { s = 104, w = 30, x = -1 },
			things = {
				{ "tree", x = 18, s = 10, k = 1.3 }, { "tree", x = -18, s = 30, k = 1.4 }, { "bench", x = 19, s = 26 }, { "stall", x = -17.4, s = 50, n = 2 }, { "vending", x = 21, s = 44 }, { "flags", s = 40, y = 16 },
				-- (the evening market was being put up: half of it is in the road)
				{ "crates", x = -11, s = 66, w = 22 }, { "barrier", x = 11.6, s = 66, w = 22, h = 2.6 },
				{ "car", x = 9, s = 88, yaw = 22, style = "suv" }, { "car", x = -9.2, s = 84, yaw = -6, style = "sedan" }, { "cone", x = -22, s = 92 }, { "cone", x = -21, s = 116 },
				{ "scaffold", decks = {
					{ -17, 128, 2.8, 11.4, 6 }, { -5.6, 128, 2.8, 11.2, 6 }, { 5.8, 128, 2.8, 11.2, 6 }, { 17.2, 128, 2.8, 11.4, 6 },
				} },
				{ "crates", x = 0, s = 152, w = 44 },
				{ "stall", x = 17.4, s = 166, n = 3 }, { "tree", x = -18, s = 178, k = 1.4 }, { "bench", x = 19, s = 194 }, { "planter", x = -18, s = 206 }, { "stall", x = -17.4, s = 194, n = 1 },
				{ "shelter", s = 228, text = "SHELTER 3", h = 46 },
			},
		},
		start = { 3, 2 },
		people = {
			a = { role = "pal" },
			b = { name = "Mrs. Ryu", look = { figure = "feminine", hair = "k_bun_low", hairDye = "silver", skin = "fair", eyes = "dark", eyeShape = "gentle", build = "slim", top = "cardigan", topColor = "garnet", bottom = "long_skirt", shoes = "loafers", extra = "round_glasses", headwear = "none", beard = "none", marks = "none", back = "none" }, age = 78, scale = 0.94, slow = true },
		},
		spots = { a = { -14, 158, 0.6 }, b = { 16.4, 194, 0.6 }, calm = { 14.8, 26, 0.6 } },
		marks = { a = { -14, 158, 9 }, b = { 16.4, 194, 9 }, door = { 0, 234, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 66, 5, 3.4 }, { 128, 6, 3.6 }, { 152, 5, 3.4 } },
		gate = { -140, 104 }, beast = { "ashen_lycan", 1.6 }, fromRoof = { 20, 140 },
		hunter = "marsh",
		says = "Home from the pool. Your hair is still wet.",
		words = {
			walk = "Walk home with {pal}",
			calm = { "I can hold my breath for a HUNDRED.", "You've still got your goggles on." },
			siren = "That's the real one. GO!",
			run = "RUN TO THE GREEN LIGHT",
			jump = "Up! Over! Go!", under = "Along the boards! Quick!",
			stuckA = "My towel's caught! I'm caught!", stuckB = "I've run from four of these. I'm sitting this one out.",
			pull = "PULL", pullKey = "PRESS E TO PULL", pullTap = "TAP TO PULL", pullA = "One, two, THREE!", pullB = "Please, Mrs. Ryu. Please get up.",
			freeA = "It was my GOOD towel!", freeB = "Oh, very well. What a warm little hand.",
			alone = "I'm out! Run!", back = "TO THE SHELTER, BOTH OF YOU",
			says = { "All that for a friend and half a towel. Good.", "Mrs. Ryu! They got you to RUN? Kid, teach me that.", "Loud. I like loud. You got them all in." },
		},
	},
} :: { any }

-- ── eleven: a race, the night before ────────────────────────────────────────
P.race = {
	{
		id = "ch_race_1", game = "run",
		sky = "evening",
		says = "Tomorrow, or soon, you'll be twelve. Tonight {rival} says you're slow.",
		street = {
			seed = 41, length = 236, looks = { "shops", "brick", "shops", "apartment" }, heights = { 22, 36 },
			things = {
				{ "flags", s = 20, y = 15 }, { "flags", s = 110, y = 15 }, { "stall", x = -17.4, s = 24, n = 3 }, { "stall", x = 17.4, s = 42, n = 1 }, { "stall", x = -17.4, s = 96, n = 4 }, { "tree", x = 18, s = 70 }, { "bench", x = -19, s = 60 },
				{ "crates", x = 0, s = 54, w = 44 }, { "barrier", x = 0, s = 86, w = 46, h = 2.6 }, { "car", x = 8, s = 112, yaw = 14, style = "van" }, { "car", x = -9, s = 122, yaw = -8, style = "hatch" },
				{ "scaffold", decks = { { -17, 146, 2.8, 11.4, 6 }, { -5.6, 146, 2.8, 11.2, 6 }, { 5.8, 146, 2.8, 11.2, 6 }, { 17.2, 146, 2.8, 11.4, 6 } } },
				{ "crates", x = 0, s = 176, w = 44 }, { "stall", x = 17.4, s = 196, n = 2 }, { "tree", x = -18, s = 206 }, { "vending", x = 21, s = 220 },
				{ "bell", x = 0, s = 226 },
			},
		},
		start = { 4, 4 },
		people = { a = { role = "rival" }, b = { role = "pal" } },
		spots = { a = { -6, 188 }, b = { 0, 221 }, first = { -4, 5 }, wait = { 12, 222 } },
		marks = { a = { -6, 188, 9 }, b = { 0, 222, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 54, 5, 3.4 }, { 86, 4, 3.2 }, { 146, 6, 3.6 }, { 176, 5, 3.4 } },
		far = 1,
		words = {
			ready = { "To the bell. Whoever loses says so, out loud.", "Three. Two. GO!" },
			play = "RACE {rival} TO THE BELL", jump = "Is that all you've got?", under = "I'm not even trying!",
			fall = "AGH! My ankle!", ask = "HELP {rival} UP, OR RUN ON?", stay = "HELP THEM UP", home = "THE BELL",
			helpA = "Why did you STOP? You were winning!", endA = { "We both rang it. That's a draw.", "Don't tell anybody I said thank you." }, endB = { "You won. There. I said it.", "Next time I'm wearing better shoes." }, endC = { "I won. With ONE leg.", "Say it. Out loud. Say it!" }, lose = "You go! Go on!",
			shape = { "...What is that?", "It's looking this way.", "Don't move. Don't move." },
		},
	},
	{
		id = "ch_race_2", game = "climb",
		sky = "evening",
		says = "The new tower has no walls yet. It has a bell at the top. {rival} knows a way in.",
		street = {
			seed = 53, length = 104, looks = { "brick", "apartment", "shops" }, heights = { 24, 34 }, lamps = { 16, 50 },
			things = {
				{ "barrier", x = -16, s = 34, w = 14, h = 2.6 }, { "barrier", x = 16, s = 34, w = 14, h = 2.6 }, { "cone", x = -7, s = 34 }, { "cone", x = 7, s = 34 }, { "crates", x = 16, s = 22, w = 8, y = 0.6 }, { "tree", x = -18, s = 14 }, { "car", x = 9, s = 14, yaw = 180, style = "van", color = { 220, 170, 60 } },
				-- (up: a turn round the site for each floor)
				{ "scaffold", decks = {
					{ 0, 46, 2.6, 10, 7 }, { 11, 50, 5.2, 9, 7 }, { 17, 58, 7.8, 9, 8 }, { 12, 67, 10.4, 9, 8 }, { 2, 70, 13, 9, 8 }, { -8, 67, 15.6, 9, 8 }, { -15, 59, 18.2, 9, 8 }, { -8, 51, 20.8, 9, 8 }, { 0, 57, 23.4, 9.4, 8 },
				} },
				{ "bell", x = 0, s = 57, y = 23.4 }, { "rubble", x = 0, s = 84, w = 30, n = 8 },
			},
		},
		start = { 3, 8 },
		people = { a = { role = "rival" }, b = { role = "pal" } },
		spots = { a = { -8, 67, 15.6 }, b = { 0, 55, 23.4 }, first = { -4, 9 }, wait = { -12, 38 } },
		climb = { { 0, 38 }, { 0, 46, 2.6 }, { 11, 50, 5.2 }, { 17, 58, 7.8 }, { 12, 67, 10.4 }, { 2, 70, 13 }, { -8, 67, 15.6 }, { -15, 59, 18.2 }, { -8, 51, 20.8 }, { 0, 55, 23.4 } },
		marks = { a = { -8, 67, 8, 19 }, b = { 0, 56, 8, 27 } },
		ends = { { "a" }, { "b" }, {} },
		hops = {},
		far = 1,
		words = {
			ready = { "To the bell. If you get scared, that's normal. For you.", "Three. Two. GO!" },
			play = "CLIMB TO THE BELL BEFORE {rival}", jump = "It's only a bit high.", under = "Don't look down. Why did I look down?",
			fall = "I... I can't. I can't move.", ask = "GO BACK FOR {rival}, OR GO ON UP?", stay = "HOLD THEIR HAND", home = "THE BELL",
			helpA = "Don't you tell ANYBODY. ...Don't let go.", endA = { "I wasn't scared. I was thinking.", "Thanks. If you tell anybody, I'll know." }, endB = { "You won. Get me DOWN.", "I said you won! Come back!" }, endC = { "Mine are cold too. That's all it is.", "So nobody won. Right? RIGHT?" }, lose = "My hands are cold. Let's just go down.",
			shape = { "...What is that?", "It's looking this way.", "Don't move. Don't move." },
		},
	},
	{
		id = "ch_race_3", game = "lanterns",
		sky = "lanterns",
		says = "Lantern Night. Five paper lanterns to light. {rival} has already started.",
		street = {
			seed = 67, length = 150, looks = { "shops", "shops", "brick" }, heights = { 20, 32 }, lamps = {},
			things = {
				{ "hall", s = 8, to = 140 }, { "stall", x = -17.4, s = 18, n = 1 }, { "stall", x = 17.4, s = 34, n = 2 }, { "stall", x = -17.4, s = 58, n = 3 }, { "stall", x = 17.4, s = 84, n = 4 }, { "stall", x = -17.4, s = 104, n = 5 },
				{ "steps", list = { { 9, 30, 2.6, 6, 5 }, { -9, 46, 2.6, 6, 5 }, { -9, 52.6, 5.2, 6, 6 }, { 8, 70, 2.6, 6, 5 }, { 0, 92, 2.6, 6, 5 }, { 6.4, 94, 5.2, 6, 6 }, { -8, 116, 2.6, 7, 6 } } },
				{ "bench", x = 19, s = 60 }, { "bench", x = -19, s = 84 }, { "planter", x = 18, s = 118 }, { "bell", x = 0, s = 141 },
			},
		},
		start = { 3, 6 },
		people = { a = { role = "rival" }, b = { role = "pal" } },
		lanterns = { { 9, 30, 2.6 }, { -9, 52.6, 5.2 }, { 8, 70, 2.6 }, { 6.4, 94, 5.2 }, { -8, 116, 2.6 } },
		spots = { a = { 9, 122 }, b = { 0, 134 }, first = { -4, 7 }, wait = { 13, 134 } },
		marks = { a = { 9, 122, 9 }, b = { 0, 135, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = {},
		far = 1,
		words = {
			ready = { "Whoever lights five first rings the bell. It's always me.", "Three. Two. GO!" },
			play = "LIGHT THE LANTERNS", jump = "Two already! Two!", under = "Slow! Slow! Slow!",
			fall = "No, no, no! My candle is wet!", ask = "SHARE YOUR LIGHT, OR RING THE BELL?", stay = "SHARE YOUR LIGHT", home = "THE BELL",
			helpA = "What? Why? ...Okay. Hold it still.", endA = { "Ten lanterns. Nobody ever lit ten.", "I'd still have won, with a dry candle." }, endB = { "You win. My candle was WET, though.", "Next year. Next year!" }, endC = { "Five! I win! Did you see?", "Say it. Out loud. Say it!" }, lose = "Oh no. One of mine went out.",
			shape = { "...What is that?", "It's looking this way.", "Don't move. Don't move." },
		},
	},
	{
		id = "ch_race_4", game = "run",
		sky = "rain",
		says = "The last day of school. It's raining. {rival} wants to be the one who rings the bell.",
		street = {
			seed = 97, wet = true, length = 232, looks = { "apartment", "brick", "shops", "brick" }, heights = { 24, 38 },
			things = {
				{ "tree", x = -18, s = 16, k = 1.4 }, { "tree", x = 18, s = 30, k = 1.3 }, { "stop", x = 17.6, s = 66 }, { "bench", x = -19, s = 58 }, { "planter", x = -18, s = 90 },
				{ "puddle", x = 5, s = 22, w = 11 }, { "puddle", x = -6, s = 64, w = 12 }, { "puddle", x = 4, s = 98, w = 13 }, { "puddle", x = -5, s = 142, w = 10 }, { "puddle", x = -5, s = 184, w = 12 }, { "puddle", x = 7, s = 206, w = 9 },
				{ "barrier", x = 0, s = 46, w = 46, h = 2.6 }, { "crates", x = 0, s = 80, w = 44 }, { "car", x = 9, s = 106, yaw = -10, style = "hatch" }, { "car", x = -8.8, s = 116, yaw = 12, style = "van" },
				{ "scaffold", decks = { { -17, 130, 2.8, 11.4, 6 }, { -5.6, 130, 2.8, 11.2, 6 }, { 5.8, 130, 2.8, 11.2, 6 }, { 17.2, 130, 2.8, 11.4, 6 } } },
				{ "barrier", x = 0, s = 164, w = 46, h = 2.6 }, { "tree", x = 18, s = 190, k = 1.4 }, { "vending", x = -21, s = 204 },
				{ "bell", x = 0, s = 222 },
			},
		},
		start = { 4, 4 },
		people = { a = { role = "rival" }, b = { role = "pal" } },
		spots = { a = { -6, 184 }, b = { 0, 217 }, first = { -4, 5 }, wait = { 12, 218 } },
		marks = { a = { -6, 184, 9 }, b = { 0, 218, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 46, 4, 3.2 }, { 80, 5, 3.4 }, { 130, 6, 3.6 }, { 164, 4, 3.2 } },
		far = 1,
		words = {
			ready = { "Last one to the bell cleans the board. For ever.", "Three. Two. GO!" },
			play = "RACE {rival} TO THE BELL", jump = "Mind the puddle! Ha!", under = "Wet shoes! You've got wet shoes!",
			fall = "My shoe! It went down the DRAIN!", ask = "HELP {rival}, OR RUN ON?", stay = "LEND THEM A SHOE", home = "THE BELL",
			helpA = "That's YOUR shoe. What will you run in?", endA = { "One shoe each. That's a draw.", "I'm giving it back. Tomorrow. Maybe." }, endB = { "You won. I had ONE SHOE.", "I'd still like you to say the shoe part." }, endC = { "I won with one shoe. ONE.", "Say it. Out loud. Say the shoe part." }, lose = "You take it. I've got water in my shoes.",
			shape = { "...What is that?", "It's looking this way.", "Don't move. Don't move." },
		},
	},
} :: { any }

-- who comes at the last moment. They are this life's own from then on: they stand at the back on Rank Day, and
-- one of them is in a Gate with you, one day
P.HUNTERS = {
	halden = { name = "Ada Halden", short = "Halden", preset = "sable", class = "fighter", weapon = "ogre_greatsword", look = { hair = "k_braid", hairDye = "ash", skin = "tan", face = "daring", figure = "feminine" }, color = { 255, 196, 96 },
		says = "Nice running, kid. I've got this one." },
	quist = { name = "Nara Quist", short = "Quist", preset = "vesper", class = "assassin", weapon = "shadowglass", look = { hair = "k_bob", hairDye = "navy", skin = "light", face = "focused", figure = "feminine" }, color = { 120, 220, 255 },
		says = "Eyes shut, all of you. Done. Open." },
	orr = { name = "Bastian Orr", short = "Orr", preset = "tor", class = "tanker", weapon = "bulwark", look = { hair = 0, hairDye = "jet", skin = "umber", face = "resolute", beard = "full" }, color = { 150, 200, 255 },
		says = "Stand behind me. That's all you have to do." },
	marsh = { name = "Corin Marsh", short = "Marsh", preset = "rook", class = "fighter", weapon = "plain_katana", look = { hair = "k_swept_up", hairDye = "auburn", skin = "warm", face = "calm" }, color = { 255, 150, 120 },
		says = "Good. Now breathe. It's over." },
}

P.byId = {} :: { [string]: any }
for _, moment in { "street", "siren", "race" } do
	for v, play in P[moment] or {} do
		play.moment, play.v = moment, v
		play.street.dark = play.sky ~= "morning" -- (the lamps over the doors are on: server/HunterLive/ChildhoodPlace)
		P.byId[play.id] = play
	end
end

return P
