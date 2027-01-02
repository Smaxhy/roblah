--[[
	KETTLEHORN AS A STORY (BitLeveling, ORIGINAL GAME CONTENT; pure data), for Games/BitLeveling/IslandStory, which takes
	it in as Story.ARC.kettlehorn (the same fields as its other two; what each means is said there).

	Under the warm patch of sea they call the Kettle lies Lowharbor, a stone town. The people who built it, the
	Deepwrights, kept what sleeps under it asleep with one slow drum: the Long Beat. Their last drummer burned at his
	drum and still plays, and faster. All that is left of the Long Beat on dry land is a lullaby: tap, tap-tap, tap.

	Who woke it: Korvane, the Waker (client/Films/Waker), a huge man of black stone with pale light in his cracks and three
	broken rings behind his head. He comes from THE SYSTEM, and nobody here knows more about that than the one word on
	Doctor Crewe's reader. He wakes old things to see who can put them back to sleep, and stops the wave one step from
	you because he wants somebody left to climb up. He is seen three times: in the film, from the boat, and once more on the
	rim when it is over (the pier). Nobody fights him here.

	  1 IT RISES       the relief boat on warm fog, and nothing ahead of her; then the mountain (film)
	  2 THE LONG BEAT  eight tasks on ground that breathes. The sea draws back from the drowned town (film): Thrum
	  3 THE ERUPTION   the south face is blown open (film); two old things hold the new way up, and rocks come down it
	  4 OLD BELLOWS    he breathes in, he breathes out. At the end somebody sings him to sleep

	New here, each told by its own module:
		drum    act two's middle (server/HunterLive/IslandDrum)
		blow    act three (server/HunterLive/IslandBlow)
]]
local K = {
	cast = {
		holloway = { name = "Captain Holloway", look = { skin = "light", face = "smirk", hair = "k_curly_bob", hairDye = "silver", top = "turtleneck", topColor = "crimson", trim = "cream", bottom = "cargo", bottomColor = "navy", shoes = "boots", headwear = "bucket_hat", build = "heavy", figure = "feminine", eyes = "blue" } },
		crewe = { name = "Doctor Crewe", look = { skin = "umber", face = "curious", hair = "k_tied_back", hairDye = "jet", top = "windbreaker", topColor = "gold", trim = "charcoal", bottom = "cargo", bottomColor = "slate", shoes = "boots", extra = "round_glasses", build = "slim", figure = "feminine", eyes = "brown" } },
		pell = { name = "Old Pell", look = { skin = "tan", face = "tired", hair = "k_shaggy", hairDye = "white", beard = "full", top = "cardigan", topColor = "olive", trim = "brown", bottom = "slacks", bottomColor = "brown", shoes = "boots", extra = "beanie", build = "broad", figure = "masculine", eyes = "hazel" } },
		juno = { name = "Juno", small = 0.77, look = { skin = "tan", face = "grin", hair = "k_curly_pony", hairDye = "auburn", top = "puffer", topColor = "teal", trim = "gold", bottom = "jeans", bottomColor = "denim", shoes = "boots", build = "slim", figure = "feminine", eyes = "hazel" } },
		sabine = { name = "Sabine Okoro", look = { skin = "umber", face = "resolute", hair = "k_buzz", hairDye = "jet", top = "turtleneck", topColor = "black", trim = "gold", bottom = "slacks", bottomColor = "black", shoes = "tabi", headwear = "goggles", build = "regular", figure = "feminine", eyes = "dark" } },
		hank = { name = "Hank Dorsey", look = { skin = "honey", face = "shy", hair = "k_windswept", hairDye = "brown", beard = "boxed", top = "jacket", topColor = "orange", trim = "navy", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", extra = "lanyard", build = "broad", figure = "masculine", eyes = "green" } },
		marn = { name = "Marn", look = { skin = "fair", face = "soft", hair = "k_lob", hairDye = "ash", top = "windbreaker", topColor = "sky", trim = "white", bottom = "track_pants", bottomColor = "charcoal", shoes = "boots", extra = "scarf", build = "slim", figure = "feminine", eyes = "blue" } },
	},

	-- ── ACT ONE ── IT RISES: a white morning on a warm sea. There is nothing out there to land on. Then there is
	ride = {
		boat = "LONG PATIENCE", hull = { 178, 58, 52 }, trim = { 240, 226, 196 }, at = { 0, -5, 1290 }, deck = 11.2, seconds = 84, film = 26, least = 52, after = "landing", -- (after: the light once the mountain is there)
		-- (who sees the island being born: what they are told when they stand on the rock)
		stood = { "THE BOILOVER", "He woke the mountain, and he stopped its wave one step from you. Walk under it. The beach is behind it." },
		berths = { { -2.5, 1 }, { 2.5, 1 }, { -4, -3 }, { 4.4, -3 }, { -2.5, -7.5 }, { 2.5, -7.5 }, { -3, 4.4 }, { 3.6, 3.6 }, { 0, -11 }, { -3, -13.5 }, { 2.4, -13.5 }, { 4.4, -9.5 }, { 0, 1.5 }, { -5, -6.5 }, { 5, -6 }, { 0, -14.5 } },
		people = {
			{ "holloway", { 4.4, 8.4 }, { 0, -20 } },
			{ "pell", { 2.8, -28 }, { 2.8, -90 } },
			{ "juno", { 0, -27 }, { 0, -90 } },
			{ "crewe", { 7.2, -10.6 }, { -4, -6 } },
		},
		later = {
			{ 55, "sabine", { -7, -9 }, { 4, -8 } }, -- (over the rail, dripping)
		},
		crew = { { "hunter", { -4.2, -27 }, { -14, -90 } }, { "hunter", { 7.2, 4.6 }, { -4, -6 } } },
		radio = { -4.9, 10.8 },
		gone = {},
		lines = {
			{ 1.5, "holloway", "Put a hand in the water. Go on. ...Warm, isn't it? It wasn't on Monday." },
			{ 7, "pell", "The Kettle. You don't fish it. You say good morning to it, and you go round." },
			{ 11.5, "holloway", "People in the water! Throw them a ring, before they're soup!" },
			{ 17, "juno", "Tap. Tap-tap. ...Tap. That's the Long Beat. It's to keep it asleep. It's for babies, really." },
			{ 21.5, "crewe", "Something down there just answered her. The same beat. Twice as fast." },
			{ 26.6, "crewe", "That's a mountain. That wasn't... That's a mountain. I need a bigger piece of paper." },
			{ 32, "holloway", "It's throwing rocks at my boat! Put them out! Mind the ice!" },
			{ 43.5, "pell", "Did you see him? Tall as a mast, black as wet stone. He put his arm in the sea, and he pulled." },
			{ 49.5, "crewe", "I pointed my reader at him. It said one word, SYSTEM, and it switched itself off." },
			{ 55.5, "sabine", "Don't sail over it! There's a town down there. The lamps are lit. Somebody is drumming." },
			{ 63, "crewe", "It breathes. When it breathes in, get up high. The lava comes up after it." },
			{ 70, "holloway", "Right. The beach is on fire and the other beach is made of glass. Pick one." },
		},
		-- whoever sat over the Kettle this morning
		adrift = {
			speed = 7.5, from = -78, to = 34, out = 21, reach = 20, hold = 0.5, verb = "Throw a ring", object = "Someone in the water",
			{ 12, -1, "We heard drums. Under the boat. We thought it was the engine.", { -5.6, 5.6 } },
			{ 14, 1, "The water's hot. It's actually hot. I dropped my sandwich and it cooked.", { 5.8, 6.4 } },
			{ 16, -1, "The Dorothy went up. Not down. UP. She's on top of something.", { -6.6, 1.6 } },
			{ 18, 1, "There were lamps down there. In rows. Like a street.", { 6.6, 2 } },
		},
		-- burning rocks on deck, and six boxes of ice beside them
		fires = {
			fly = 1.1, last = 14, hold = 0.9, reach = 9, verb = "Put it out", object = "Burning rock", keep = "ice",
			{ 33, -5.6, -10.6 }, { 34.8, 4.8, -14.8 }, { 36.6, 5.8, -4.2 }, { 38.4, -1.6, -21 }, { 40, -5.4, 4.6 },
			said = { kept = { "holloway", "All my ice. Not a drip. You can stay." }, lost = { "holloway", "That was good ice. Well. Now it's a warm puddle, like everything else out here." } },
		},
		boxes = { ice = true, { -7.6, -12.8, 2.8, 0.15 }, { 7, -13.6, 2.6, -0.2 }, { 7.6, -2.2, 2.8, 0.1 }, { -3.8, -22.6, 2.4, 0.3 }, { -7.2, 2.4, 3.2, -0.08 }, { 7.8, -5.8, 2.4, 0.3 } },
		talk = {
			holloway = { "She's called the Long Patience. My mother named her, after waiting for my father.", "Six boxes of ice. For fish, usually. I had a feeling about today." },
			pell = { "My father said good morning to it. And his. Three hundred years of good mornings. Look at it.", "The stones will hear it coming. I cut five. Set them where the lava ends, and they'll hum." },
			juno = { "I've got two spoons. One's for soup, really. They're both for drumming now.", "Grandpa says the song's older than the town. He says there WAS a town." },
			crewe = { "A mountain takes a million years. I had a chart about it. It was a good chart.", "I've never been on ground that's younger than my lunch. I'm trying to be brave about it." },
			sabine = { "I dive for old bells. I found one down there, and it was warm. Then a hand came out for it.", "They cut their own faces over the doors. Every one of them is holding a drum." },
		},
		choice = {
			ask = "Where do we land?", short = "Sand or glass?",
			aboard = "You're aboard the Long Patience. Talk to the others, then choose at the bow where to land.",
			{ id = "beach", name = "THE BLACK SAND", board = "THE BLACK SAND\nPeople wait there. So does everything that burns.", at = { -6.5, -18.5 }, color = { 255, 150, 78 }, verb = "Land on the sand",
				said = { "holloway", "The sand. In we go. If your shoes smoke, lift your feet." }, line = "People wait on the pier. The mountain has seen the boat too." },
			{ id = "glass", name = "THE GLASS SHORE", board = "THE GLASS SHORE\nQuiet. Somebody waves there, all alone.", at = { 6.5, -18.5 }, color = { 129, 214, 232 }, verb = "Land on the glass",
				said = { "sabine", "The glass. Walk softly. It isn't cold yet, and it sings." }, line = "It's quiet here. The camp is up the shore, to the east." },
			none = { "holloway", "Nobody? The sand, then. I never could stand to leave a pier full." },
		},
	},
	landing = {
		verb = "Help them aboard", hold = 0.8, sail = 40,
		beach = { told = "The crew landed on the black sand.", extra = { 4, -4 }, wait = 16, object = "Someone waiting", ask = "Help the people on the pier aboard", cheer = "This pier wasn't here at breakfast. Neither was this beach. Thank you for being here.",
			folk = { { -5, 700 }, { 6, 694, small = true }, { -4, 686 }, { 5, 682, small = true } }, boat = { 7, 752 } },
		glass = { told = "The crew landed on the glass shore.", spot = { -486, 566, y = 10 }, look = { -430, 486 }, wait = 75, near = 230, object = "Marn", ask = "Help Marn aboard", cheer = "I've been waving at you for an hour. My arm's gone to sleep. I'd hug you with the other one.",
			cast = "marn", folk = { { -474, 548 } }, boat = { -490, 580 }, y = 10 },
		left = { 4, 700 },
	},
	places = {
		crewe = { at = { 14, 604 }, look = { 0, 640 }, say = { "My station's on that rock in the Skillet. Quick feet. The crust doesn't wait.", "Any order you like. But when it breathes in, stop what you're doing and climb." } },
		pell = { at = { -16, 606 }, look = { 0, 640 }, say = { "Five stones. Where the lava ends, not where it begins. I'd carry them, but my knees say no.", "If you've got frost in you, put it on the lava. It turns to rock. That's all a road is, really." } },
		juno = { at = { -9, 580 }, look = { 0, 620 }, say = { "Listen. Someone's playing it wrong. It's the same song, but he's scared. I'd be scared too. That big man woke everybody up.", "Tap. Tap-tap. ...Tap. See? You've got it. Now you can't forget it, either." } },
		sabine = { at = { 21, 598 }, look = { 0, 640 }, say = { "The sea's still over the town. It won't be. It's pulling back a hand's width every minute.", "When it's dry down there I'm going in. Somebody has to see who's playing." }, },
		holloway = { at = { 6, 744, y = 5 }, look = { 0, 690 }, say = { "Engine's warm. Everything's warm. Bring me the crew of the Dorothy, and Hank, and yourselves.", "I counted thirty-one people out this morning. I can count them back in." } },
	},

	-- ── ACT TWO: THE LONG BEAT ── the sea draws back from Lowharbor (film), and at the end of its street sits the
	-- last drummer. He strikes on the fourth beat, always. Play his four drums back to him the right way and he stops
	drum = {
		tasks = 2, after = 9 * 60, limit = 6 * 60, ebb = 9, grace = 100, -- (grace: seconds they have to get there before he starts to drum at the whole island)
		seat = { 0, -774 }, look = { 0, -700 }, wide = 62, call = "Get to Lowharbor, in the north. The sea is gone, and somebody is drumming.",
		fight = "Stop the last drummer. He strikes on the fourth beat.", rush = "He is drumming at the mountain now. More rocks fall until somebody stops him.",
		parts = { "He plays two at once now.", "Faster. He is looking for the end of the song." }, kin = { "kk_hookhand", "kk_lamplighter" }, glass = 2, -- (who comes when a third of him is gone; what he pays)
		-- (the bar: four beats, so far apart, and a rest; when his Health is down to a third they come faster. share: of your Health, one whole blow)
		beat = 0.78, fast = 0.6, rest = 1.9, share = 0.42,
		answer = { every = 5, seconds = 11, alone = 4, open = 1.4, still = 6.5, share = 0.34, safe = 0.5,
			at = { { -34, -748 }, { 34, -748 }, { -34, -800 }, { 34, -800 } },
			verb = "Strike it", object = "Copper drum", ask = "THE LONG BEAT. Strike the four drums in the order they lit up.", good = "That's it. That's how it goes. He has stopped.", bad = "Wrong drum. He doesn't know it that way.", late = "Too late. He has lost the song again.", short = "Strike them in order:" },
		-- somebody went in before you
		pinned = { who = "sabine", at = { -26, -716 }, look = { 0, -760 }, verb = "Lift it off her", object = "Sabine", hold = 2.4, ask = "Help! I'm under a drum! I know how that sounds!", thanks = "It's a bell. No, it's a drum. It's a very heavy drum. Thank you.", to = { 8, -694 } },
		first = { "juno", "Hear that? He's looking for the end of the song. He can't find it." },
		choice = {
			seconds = 28, near = 90, ask = "What happens to his drum?",
			{ id = "take", mark = "Take it along", board = "TAKE IT ALONG\nOld Bellows knows this drum. His ribs stay open longer for it.", at = { -15, -752 }, look = { 0, -730 }, color = { 255, 196, 104 }, verb = "Take it along",
				said = { "juno", "I'll carry the sticks. You carry the rest. It's only fair, I'm eleven." } },
			{ id = "crack", mark = "Break it", board = "BREAK IT\nNothing calls the rocks any more: no more bombs fall on the island.", at = { 15, -752 }, look = { 0, -730 }, color = { 129, 200, 255 }, verb = "Break it",
				said = { "pell", "Good. Three hundred years is long enough. ...Listen to that. Nothing falling." } },
			none = { "pell", "Nobody? Then it stays down here with him. It always did." },
		},
		over = { won = "The last drummer of Lowharbor has put down his sticks.", lost = "Nobody stopped the last drummer. He drums on, and twice as many rocks fall on Kettlehorn." },
	},

	-- ── ACT THREE: THE ERUPTION ── the plug goes (film). What came out has already gone cold, and is the way up
	blow = {
		way = { { 0, 18, 500 }, { 60, 34, 404 }, { -66, 50, 330 }, { 80, 76, 258 }, { -84, 110, 186 }, { 84, 152, 124 }, { -56, 196, 66 }, { 22, 234, 14 } },
		first = 12, every = 19, warn = 2.6, speed = 74, wide = 13, ahead = 150, hurt = 0.14, crush = 0.3, -- (the rocks that come down it, and who rides them)
		say = "ROCKS ON THE WAY! Get to the edge.",
		-- (what stands on the way: which heart, who, how strong beside an elite)
		keepers = {
			{ heart = 1, kind = "kk_rivermaw", name = "Rivermaw, the River's Mother", hp = 9, line = "She swims in it. Wait until she is out." },
			{ heart = 2, kind = "kk_glazier", name = "The Glazier", hp = 9, line = "His front is a mirror. Get behind him." },
		},
		objective = "The mountain is open. Climb, and break what holds the way: %d left.",
	},
	camp = {
		people = { who = {}, more = { { 28, 588 }, { 26, 576 } } },
	},

	-- ── ACT FOUR: OLD BELLOWS ── (server/HunterLive/IslandBellows)
	bellows = {
		-- where he sits, how high from the sea, and where he looks. rim, over: the same once he has climbed out
		seat = { 0, -242 }, sits = 244, look = { 0, -100 }, rim = { 106, -248 }, over = { 40, -190 }, lift = 43.6,
		bulk = 15, -- (how wide he is to a blade: his ribs and his arms come down to the front stones)
		-- a whole blow of his is this much of your Health
		-- most: what each part of one breath can cost him of his. Once it has, that part is over at once (his ribs snap
		-- shut, his fist slips off, he gasps for air): whoever is strong drives him, and nobody strikes at a stone
		-- hits: how much of a blow gets through to him in each
		-- back: whoever he puts out, while friends hold him, is let back in once: after so many seconds, with so much Health
		back = { after = 22, health = 0.6 },
		sunk = 0.18, -- (up at the rim the lake is deep: what falling in costs before it throws you back onto a stone)
		share = 0.65, open = 1.35, shut = 0.5, fresh = 0.012, shore = 0.12, cunning = 1.2,
		rise = 2.6, bomb = 0.16, hot = 0.12, air = 0.16, pound = 5.5, steam = 1.5,
		most = { ["in"] = 0.056, hold = 0.006, out = 0.019, rest = 0.016 }, reels = 0.003, least = { ["in"] = 2.1, out = 2.1, rest = 2 }, hits = { ["in"] = 1, hold = 0.5, out = 0.8, rest = 1 },
		-- HIS FIST: while the lake is up he leans over you, one fist on a high stone in front of him (one: which, r: how near
		-- counts as at it, by: how far to his side and before him it comes down: client/LavaAnim's pose puts it right there)
		lean = { after = 0.2, side = 21, ahead = 41.25, r = 9, stones = { R = 14, L = 15 }, slip = 2.4 },
		weight = 40, -- (both fists: how far before him they come down)
		-- seconds of each part of one breath, and how much quicker by the part of the fight
		breath = { ["in"] = 9.6, hold = 1.9, out = 5.4, rest = 3.6 }, pace = { 1, 1, 0.94, 0.88 },
		marks = { 60, 48, 42, 42 }, -- (seconds between two that ask for all of you)
		valve = { need = 2.2, r = 10, time = 34, gasp = 9, open = 1.7, most = 0.052, wild = 22, hits = 1.25 },
		cracks = { after = 3.6, warn = 2.2, back = 7, every = 4.5 },
		stand = { 10, 9, 11, 5, 6, 2, 1, 3 },
		-- THE FLOOR, by part (pillars: Games/BitLeveling/LavaRules.HEXES). high: which stand out of the lake, one set a
		-- breath (hot: two of them burn, side by side, so the three that don't are side by side too). goes: sink for good. less: one of these with every breath
		parts = {
			{ high = { { 13, 14, 15, 16, 10 } } },
			{ goes = { 8, 12, 4, 7, 1, 3 }, rocks = true, high = { { 13, 14, 15, 10 }, { 14, 15, 16, 10 }, { 9, 14, 15, 11 } }, valves = { 13, 16, 2 } },
			{ goes = { 2 }, gets = true, rocks = true, cracks = true, high = { { 13, 14, 15, 16, 10, hot = { 13, 14 } }, { 9, 10, 14, 15, 11, hot = { 9, 10 } }, { 13, 14, 15, 16, 10, hot = { 15, 16 } }, { 9, 10, 14, 15, 11, hot = { 10, 11 } } } },
			{ up = true, rocks = true, stand = { 25, 23, 24, 22 }, high = { { 22, 23, 25 }, { 22, 24, 25 }, { 23, 24, 25 }, { 22, 23, 24 } }, less = { 28, 27, 26, 21 }, valves = { 21, 26, 28 } },
		},
		-- what he does in each: { seconds after it starts, which, how many at once }
		plays = {
			{ ["in"] = { { 1.2, "kv_fist" }, { 5, "kv_fist" } }, out = { { 3, "kv_breath" } }, rest = { { 1.6, "kv_sweep" } } },
			{ ["in"] = { { 1.2, "kv_fists", 2 }, { 5, "kv_seam" } }, out = { { 3, "kv_breath" } }, rest = { { 1.6, "kv_sweep" } } },
			{ ["in"] = { { 1, "kv_fists", 2 }, { 3.8, "kv_boil" }, { 6.2, "kv_fist" } }, out = { { 2.4, "kv_breath" }, { 4.2, "kv_fist" } }, rest = { { 1.2, "kv_sweep" } } },
			{ ["in"] = { { 0.8, "kv_fists", 2 }, { 3.6, "kv_fist" }, { 6, "kv_fists", 2 } }, out = { { 2.4, "kv_breath" }, { 4.4, "kv_fist" } }, rest = { { 1, "kv_seam" }, { 3.2, "kv_fist" } } },
		},
		hud = {
			["in"] = "He breathes in and his ribs are open. Hit him!", hold = "He breathes out. GET ON A STONE WITH A BLUE RING!", hot = "GET ON A STONE WITH A BLUE RING! Not one that glows.",
			out = "The lava is up. Stay on the high stones, out of his breath.", lean = "His fist is on a high stone. Hit it until it slips!", rest = "The lava sinks. His arm clears the floor. Get in close, under it.", cold = "The lava is rock. Go and hit him!",
			valves = "Shut the valves: stand by each until its ring is full.", gasp = "He is out of breath. Hit him with everything!",
		},
		slow = 18, wakes = 8, rises = 5, climbs = 6, sleeps = 8, -- (his films: how long each holds the fight)
	},
	last = {
		voice = "juno", radio = { 26, -72 },
		flag = "isle_kh", tale = "tl_kettle_1", both = { isle_kh_both = { "sabine", "marn" } },
		needs = { marn = { "marn", "people" }, holloway = nil },
		with_ = { pell = "drum", crewe = "station", juno = "drum", holloway = "ice", sabine = "pilot" },
		order = { "holloway", "juno", "pell", "crewe", "sabine", "hank", "marn" }, stays = "holloway",
		hall = {
			juno = { at = { -19, -74 }, look = { 0, -190 } },
			pell = { at = { -25, -70 }, look = { 0, -190 } },
			crewe = { at = { 20, -74 }, look = { 0, -190 } },
			sabine = { at = { 14, -68 }, look = { 0, -190 } },
		},
		with = "He's not bad. He's just been woken up. I'm like that too. ...Hit him, though. He's really big.",
		alone = "It's only us. That's all right. Grandpa says it only ever took one drum.",
		helps = {
			{ id = "water", part = 1, after = 6, who = "radio", kind = "steam", from = { "sabine", "crewe" }, line = "It's the people you fished out! We've carried the sea up here. In buckets! STAND BACK!", hud = "Buckets of cold sea put out his guard." },
			{ id = "station", part = 1, after = 24, who = "crewe", kind = "crack", seconds = 3.5, open = 1.2, line = "Got him! The crack under the left side! That's where he's thinnest! Now, now, now!", hud = "Doctor Crewe has found the thin place. Hit him now." },
			{ id = "pilot", part = 2, after = 5, who = "radio", kind = "casks", seconds = 10, line = "Hank here. It flies! It flies badly! I've got two tons of cold sea and I'm letting go of it. Heads!", hud = "Cold sea on the crater. The lava is rock for a while." },
			{ id = "ice", part = 2, after = 28, who = "sabine", kind = "heal", share = 0.14, line = "The captain's ice. She carried it to the stair herself. Put it on your neck and breathe.", hud = "Captain Holloway's ice. You can breathe again." },
			{ id = "valves", part = 3, after = 6, who = "pell", kind = "light", seconds = 3, line = "All three valves! That's a lot of steam to keep in a mountain. I'd let it out. In his face.", hud = "He can't see for steam! Hit him now." },
			{ id = "drum", part = 4, after = 10, who = "juno", kind = "beat", seconds = 5, open = 1.3, line = "Tap. Tap-tap. ...Tap. Everybody! It's easy! Hit anything!", hud = "They play the Long Beat, and he listens. Hit him now." },
		},
		guards = 4,
		wait = { won = 7.4, lost = 2.4 },
		light = { home = "home", away = "away" },
		crew = { 0, 716, gap = 5, look = { 0, 760 } },
		face = { 0, 680 }, stream = { 0, 730 }, count = { "beach", "water" }, ends = { drum = "drum", sabine = "sabine", hank = "pilot" },
		home = "%d people came home on the relief boats.",
		pier = {
			holloway = { { 6, 744 }, "Thirty-one out. I've counted twice. ...Somebody say something funny, please.", "I'd give my best anchor for a glass of something with ice in it." },
			juno = { { -3, 746 }, "He's asleep. You can tell: he's stopped being a person and he's a hill. I left him one spoon.", "I had to hum it. It isn't as loud. But he's old. I think he hears the small things best." },
			pell = { { -7, 742 }, "Good morning, I said to it. And it was one. First time in three hundred years.", "I'll come by on Sundays and say good morning. It's nearer now. I can walk up." },
			crewe = { { 10, 740 }, "Born Tuesday, asleep by supper. And that huge man stood on the rim when it went quiet. He nodded, and he was gone. They'll never print it.", "No numbers. My whole life I wanted to see this, and I haven't got one number. I'll have to tell it as a story." },
			sabine = { { 2, 748 }, "I put the lamps out, down there. One by one. It seemed polite.", "I'd like to say I wasn't scared. Hank would've laughed at that. I'd have liked him to laugh." },
			hank = { { 13, 745 }, "She flies! Look at her! ...Don't look at her too closely. Bits come off." },
			marn = { { -11, 747 }, "The Dorothy's up there on the cape. A boat, on a hill. We're going to put a café in her." },
		},
	},

	films = {
		-- (client/Films, "volcano": 15.5 and what it takes to build; it ends when everybody has seen it)
		crossing = { seconds = 19, long = true, kicker = "ACT ONE", title = "KETTLEHORN", sub = "Somebody woke it this morning" },
		drum = { seconds = 8, kicker = "ACT TWO", title = "LOWHARBOR", sub = "The sea draws back" },
		eruption = { seconds = 8, kicker = "ACT THREE", title = "THE ERUPTION", sub = "The new way up" },
		wakes = { seconds = 8, kicker = "ACT FOUR", title = "OLD BELLOWS", sub = "What the mountain breathes with" },
		rises = { seconds = 5, kicker = "ACT FOUR", title = "HE GETS UP", sub = "What you stand on too long cracks" },
		climbs = { seconds = 6, kicker = "ACT FOUR", title = "HE CLIMBS OUT", sub = "And the lake comes up with him" },
		sleeps = { seconds = 8, kicker = "ACT FOUR", title = "THE LAST BREATH", sub = "And then it is only a hill" },
		home = { seconds = 8, kicker = "THE END", title = "GOOD MORNING", sub = "%d people came home" },
		away = { seconds = 8, kicker = "THE END", title = "STILL AWAKE", sub = "%d people are on the last boat" },
	},
	pay = {
		{ wear = "wr_kettle_pebble", say = "Old Pell hung a black pebble round your neck. It was born this morning, and it's still warm." },
		{ wear = "wr_drummer_band", say = "Sabine closed a copper band round your arm. It came off a door in Lowharbor. The door didn't mind." },
		{ wear = "wr_two_spoons", say = "Juno put two spoons in your belt. One's for soup, really." },
		{ wear = "wr_kettle_pup", needs = "drum", say = "Something small and warm has followed you down. It taps. Tap-tap. ...Tap. Look behind you.", other = "Something small and warm has followed you down from the crater. Look behind you." },
	},
	keep = {
		{ id = "people", goal = "people", name = "the crew of the Dorothy", people = 9 },
		{ id = "marn", name = "Marn", people = 1 },
		{ id = "pilot", goal = "pilot", name = "Hank Dorsey", people = 1 },
		{ id = "sabine", name = "Sabine Okoro", people = 1 },
		{ id = "water", name = "from the warm water", of = 4 },
		{ id = "beach", name = "from the beach", of = 4 },
		{ id = "station", goal = "station", name = "Doctor Crewe's station" },
		{ id = "valves", goal = "valves", name = "the steam of the Whistles" },
		{ id = "ice", name = "the captain's ice" },
		{ id = "drum", name = "the last drum" },
	},
}
K.last.needs = { marn = { "marn", "people" }, hank = { "pilot" }, sabine = { "sabine" } }

return K
