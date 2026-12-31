--[[
	WHAT THERE IS TO DO IN THE SHATTERED SKY (BitLeveling, shared): every number and every word of play in one place.
	Places are the land's own (Hunter/SkyLand). Money is a share of what a mission pays and XP a share of what an island's
	crossing gives, both at the region's own rank (or the Hunter's, if that is lower); the monsters are as strong as their
	region, never as strong as the Hunter. What pays in full once a day pays AGAIN times as much after that.
]]
local Rules = {}

Rules.AGE = 12 -- (nobody younger, and nobody without a badge)
Rules.AGAIN = 0.35
Rules.XP = { 900, 1250, 1800, 2500, 3500, 5000 } -- (by rank, the same as an island's)

-- the beast somebody without one is lent, and a Mage who cannot fly yet (Hunter/Rides.STABLE)
Rules.LENT = { beast = "longwake", level = 249 }

-- THE LEAP: from a stone to the next one, or off an island onto its road. Only on a beast's back.
-- reach: studs from a stone's middle, or from where a road begins, a leap still counts; time: seconds in the air for each
-- 80 studs; turn: how far off the way you look a stone may lie (the cosine)
Rules.LEAP = { reach = 15, edge = 34, time = 0.98, turn = 0.35, again = 0.25, most = 135 }
-- THE FALL: nobody is hurt. The wind sets you down on the lowest island of the region you fell in
-- (breath: how much of its Health a guardian gets back when it beats the last one standing)
Rules.FALL = { keep = 0.75, safe = 5, breath = 0.12, near = 115 }

-- ── who waits there, and what they say when there is nothing to do for them ───
Rules.FOLK = {
	{ name = "Kessa", isle = "I01", at = { -113, 3 }, look = { -96, 10 }, seed = "npc_sy_kessa", female = true, say = {
		"Hold jump. She goes from stone to stone by herself.", "Fell off? Everybody does. The wind brings you back.", "Every island has a chest. Some are well hidden.",
	} },
	{ name = "Varo", isle = "I01", at = { -190, 14 }, look = { -170, 8 }, seed = "npc_sy_varo", say = {
		"One round, five minutes. She's never late.", "Blow the horn at the wharf. If nobody rides her, she hurries.", "From her back you see all six regions.",
	} },
	{ name = "Tovan", isle = "I11", at = { 31, 28 }, look = { 0, 0 }, seed = "npc_sy_tovan", say = {
		"Hot stone, cold wind. That's all a market needs.", "Walk on the dark side of a chimney.", "The far islands? I drew half of them. The other half drew me.",
	} },
	{ name = "Sella", isle = "I21", at = { 118, -62 }, look = { 90, -20 }, seed = "sky:sella", female = true, say = {
		"Salt keeps a shine for years. Water never did.", "My mother steered a boat here. I steer light.", "If a ray looks at you, step aside. It can't turn.",
	} },
	{ name = "Miri", isle = "I31", at = { 152, 12 }, look = { 110, 0 }, seed = "npc_sy_miri", female = true, say = {
		"It's always evening here. You get used to it.", "Don't sleep under the fruit. Some of it isn't fruit.", "Every bell here has a job. Mostly scaring birds.",
	} },
	{ name = "Nel", isle = "I41", at = { 100, -14 }, look = { 60, 0 }, seed = "npc_sy_nel", female = true, say = {
		"Look at the ice on the firs. It points away from the wind.", "The wind takes a breath first. Then you have a second.", "I came up here for one winter. That was nine years ago.",
	} },
	{ name = "Rusk", isle = "I51", at = { 26, -98 }, look = { 14, -60 }, seed = "npc_sy_rusk", say = {
		"Every order has two marks. One mark is a mistake.", "It's always noon up here. Lunch is hard to plan.", "The big one never sleeps. It was told not to.",
	} },
}

-- ── KESSA'S ROUND: what an E-rank does on the ten islands of Downnest after the first quest, until the next stair opens ──
-- (HunterLive/SkyEarly plays it. One follows the other by itself: nobody rides back to ask what is next. ask: what she calls
-- after you; done: what she says when it is. A fight, a ride, a hunt in the air, a big one, a race with the cold, a look at it all)
Rules.EARLY = {
	{
		id = "K1", rank = 1, name = "Rope thieves",
		ask = "Burrowbuds chew my ropes on Flax Steps. Try that blade on them.",
		steps = { { go = "hunt", isle = "I03", need = 6, at = { { 0, 0 } }, name = "Flax Steps", line = "End six of them on Flax Steps", unit = "Ended", there = "End them: %d of %d" } },
		done = "I heard that from here. Good arm!",
		pay = 0.8, xp = 0.16,
	},
	{
		id = "K2", rank = 1, name = "Loose flags",
		ask = "The wind has my nine flags, out by Nine Kites. Leap through them.",
		steps = { { go = "gather", isle = "I05", r = 13, name = "The flags", line = "Leap through the nine flags", unit = "Flags", there = "Flags: %d of %d",
			at = { { "leap", "I05", 2 }, { "leap", "I05", 4 }, { "leap", "I05", 6 }, { 48, -26, 5 }, { 66, -4, 5 }, { 30, 52, 5 }, { -34, 44, 5 }, { -58, -30, 5 }, { -20, -56, 5 } } } },
		done = "All nine! You ride like somebody from up here.",
		pay = 0.8, xp = 0.16,
	},
	{
		id = "K3", rank = 1, name = "Old Mossback",
		ask = "Something big sleeps on Turnback, and it ate my best rope. Wake it up.",
		steps = { { go = "old", isle = "I08", kind = "burrowbud", scale = 2.5, hp = 24, dmg = 2.6, at = { { 0, 0 } }, name = "Old Mossback", title = "The Rope Eater", line = "Beat Old Mossback on Turnback", there = "Beat Old Mossback" } },
		done = "He'll sleep for a year now. That thing in the moss is yours.",
		pay = 1.4, xp = 0.3, chance = 1, stars = 3,
	},
	{
		id = "K4", rank = 1, name = "The bell run",
		ask = "Now a race. Rings, from the quay to the bell on Bellgrass. The clock starts at the first one.",
		steps = { { go = "race", isle = "I06", from = "I01", r = 14, miss = 2, gold = 27, silver = 36, most = 100, name = "The bell", line = "Ride through the rings to the bell", there = "Rings: %d of %d",
			at = { { "leap", "I06", 1 }, { "leap", "I06", 2 }, { "leap", "I06", 3 }, { "leap", "I06", 4 }, { "leap", "I06", 5 }, { "leap", "I06", 6 }, { 120, -70, 6 }, { 60, -130, 6 }, { -30, -120, 6 }, { -110, -50, 6 }, { -96, 50, 6 }, { -10, 60, 6 } } } },
		done = "I counted. Ask me tomorrow and I'll say you were slower.",
		pay = 0.9, xp = 0.18,
	},
	{
		id = "K5", rank = 1, name = "Warm milk",
		ask = "The yard hands wait for their milk. It's on Milkcap Bend. Don't let it get cold.",
		steps = {
			{ go = "fetch", isle = "I04", at = { 6, -4 }, what = "bundle", name = "The milk", line = "Get the milk on Milkcap Bend", got = "Still warm. Leeward Yard, fast!" },
			{ go = "fetch", isle = "I10", at = { -120, 20 }, what = "bundle", carry = true, secs = 55, back = 1, late = "Cold. There is a fresh one on Milkcap Bend.", name = "Leeward Yard", line = "Bring it to Leeward Yard while it's warm" },
		},
		done = "They sing when it's warm. You don't want to hear it when it's cold.",
		pay = 0.9, xp = 0.18,
	},
	{
		id = "K6", rank = 1, name = "The first knot",
		ask = "One more. The first rope of all was tied on First Post. Stand by it, and look up.",
		steps = { { go = "show", isle = "I09", at = { { 0, -6 } }, hold = 10.5, name = "The first post", line = "Stand by the first post", there = "Stand by the post" } },
		done = "Six stairs, and somebody still works at the top. Yours is the first one.",
		pay = 1.4, xp = 0.3, shards = 3,
	},
}

for _, q in Rules.EARLY do
	(q :: any).early = true
end

-- ── the story, one after another ──────────────────────────────────────────────
--[[
	do = "fetch"  ride to a place and pick something up       "talk"  bring it (or the news) to somebody
	     "board"  step on the whale                           "wake"  be on its back where the old river bends
	     "land"   get off at that hub
	     "mirrors" "trail" "guard" "cart"    what the hands do: server/HunterLive/SkyDeeds says how each goes
	secs: it has to be done in that time, or it goes back a step (back)
]]
Rules.QUESTS = {
	{
		id = "Q01", rank = 1, name = "A borrowed harness", giver = "Kessa", ride = true,
		ask = "No beast? Take mine. A bundle lies on Button Field, out east. Bring it to me.",
		steps = {
			{ go = "fetch", isle = "I02", at = { 6, 0 }, what = "bundle", name = "The bundle", line = "Get the bundle on Button Field", got = "Got it. Back to Kessa." },
			{ go = "talk", who = "Kessa", name = "Kessa", line = "Bring the bundle to Kessa" },
		},
		done = "That's a tidy knot. Here: your first route slip, and a blade.",
		pay = 1.4, xp = 0.6, item = "reededge",
	},
	{
		id = "Q02", rank = 2, name = "Read the wake", giver = "Varo",
		ask = "This brass case goes to Tovan at Rivet Market. Take the whale. And look back on the way.",
		steps = {
			{ go = "board", isle = "I01", what = "case", name = "The whale", line = "Step on the whale at the wharf", there = "Step on the whale" },
			{ go = "wake", what = "case", name = "The old river", line = "Look back over the clouds", got = "There it is: the old river. It bent right here." },
			{ go = "land", isle = "I11", what = "case", name = "Rivet Market", line = "Ride on to Rivet Market" },
			{ go = "talk", who = "Tovan", what = "case", name = "Tovan", line = "Bring the case to Tovan" },
		},
		done = "The old river runs right under our furnace. So the pump is real. Take this cloak.",
		pay = 1.4, xp = 0.6, item = "wr_leafsplit",
	},
	{
		id = "Q03", rank = 2, name = "The heat ladder", giver = "Tovan",
		ask = "My gauge frame hangs up on Hot Ladder. Bring it back fast, before it gets warm.",
		steps = {
			{ go = "fetch", isle = "I15", at = { -8, 14 }, what = "frame", name = "The gauge frame", line = "Get the frame on Hot Ladder", got = "It's ice cold. Hurry." },
			{ go = "talk", who = "Tovan", what = "frame", name = "Tovan", line = "Bring it back before it gets warm", secs = 60, back = 1, late = "Too warm. Get it again when it has cooled." },
		},
		done = "Still cold! Two sockets, two pins: one for water, one for wind. The Longwake is yours now.",
		pay = 1.8, xp = 0.7, beast = "longwake",
	},
	{
		id = "Q04", rank = 3, name = "An upside-down map", giver = "Tovan",
		ask = "One pin reads the water, and it's up in the reef. Cross at Hot Ladder to Reef Door. Turn the three mirrors there.",
		steps = {
			-- (at: the mirrors; start: how far each is turned from right, in steps of 45 degrees; the last one shines home)
			{ go = "mirrors", isle = "I28", at = { { 62, 22 }, { -12, -74 }, { -66, 26 } }, start = { 5, 3, 6 }, last = "I21", what = false, name = "Reef Door", line = "Turn each mirror to the next one", there = "Turn each mirror", got = "The light runs to Salt Berth. Follow it." },
			{ go = "talk", who = "Sella", what = false, name = "Sella", line = "Follow the light to Sella" },
		},
		done = "So that was you! The light came right over my roof. Now the whale can read the way.",
		pay = 1.6, xp = 0.7,
	},
	{
		id = "Q05", rank = 3, name = "The pearl courier", giver = "Sella",
		ask = "A Coilfin took my glass sight. It thinks it's a pearl! Follow its bubbles over Empty Sound. Stand still in the last ring.",
		steps = {
			{ go = "trail", isle = "I26", at = { { -20, 50 }, { 70, 10 }, { 30, -95 }, { -62, -62 }, { -64, 14 } }, r = 9, secs = 12, hold = 3, what = false, name = "Bubbles", line = "Follow the bubbles", there = "Follow the bubbles", got = "It gave you the glass sight.", late = "The trail is cold. Look, a fresh ring." },
			{ go = "talk", who = "Sella", what = "sight", name = "Sella", line = "Bring the glass sight to Sella" },
		},
		done = "Look through it. Down there is an old shore, and it ends at a well.",
		pay = 1.6, xp = 0.7, item = "wr_raindebt",
	},
	{
		id = "Q06", rank = 3, name = "The empty sea", giver = "Sella",
		ask = "On the Sluice sleeps Breakwater. Its gauge knows how high the sea stands. Go and read it. When it rushes, stand behind the well.",
		steps = {
			{ go = "guard", kind = "breakwater", isle = "I30", at = { { -34, -120 } }, what = false, name = "Breakwater", line = "Beat Breakwater on the Sluice", got = "The gauge reads EMPTY. You take the dry pin." },
			{ go = "talk", who = "Sella", what = "drypin", name = "Sella", line = "Bring the dry pin to Sella" },
		},
		done = "Empty. So the sea is gone for good, and the old pump still runs from it. Take this. It opened the gates.",
		pay = 2.4, xp = 1, item = "reeflance",
	},
	{
		id = "Q07", rank = 4, name = "Under the hanging rows", giver = "Miri",
		ask = "My pollen cart has to cross the Hanging Rows, and the birds want it. Walk beside it. When a bell lights up, ring it!",
		steps = {
			-- (at: the cart's stops; bells: where they stand; near: it rolls while you are this close)
			{ go = "cart", isle = "I40", at = { { 142, 54 }, { 52, 60 }, { -40, 58 }, { -132, 44 } }, bells = { { 60, 136 }, { -44, -34 } }, near = 34, speed = 11, secs = 11, what = false, name = "Miri's cart", line = "Walk beside the cart", there = "Walk with the cart", got = "Every jar is whole. One flower is black with soot.", late = "Spilled! Miri sends fresh jars. Again." },
			{ go = "talk", who = "Miri", what = "flower", name = "Miri", line = "Show Miri the black flower" },
		},
		done = "Not one jar broken! But soot, on a flower? That blew down from above the snow. Somebody should go and look.",
		pay = 1.8, xp = 0.8, item = "wr_windrack", beast = "rushplume",
	},
	{
		id = "Q08", rank = 5, name = "Letters in the snow", giver = "Miri",
		ask = "Take this flower up to Nel in the snow. Go over Split Needle. The wind blows hard there. When it howls, stand behind a fir!",
		steps = {
			-- (from: where the wind puts you before the first mark; at: the lee of four firs; wind: where it blows to)
			{ go = "gust", isle = "I48", from = { -30, 50 }, at = { { -60, 13 }, { -28, -63 }, { 63, -17 }, { 33, 57 } }, wind = { 0.6, 0.8 }, r = 8, calm = 5.5, told = 1.7, blow = 2.6, what = "flower", name = "A marked fir", line = "When it howls, stand behind a fir", there = "Hide behind a fir", got = "All the ice points the same way: down, to one spot.", late = "The wind took you back. Stand right behind a fir!" },
			{ go = "talk", who = "Nel", what = "flower", name = "Nel", line = "Bring the black flower to Nel" },
		},
		done = "Soot from below, and all the ice bent to one place. The air runs into a hole that should be shut. Let me think.",
		pay = 1.8, xp = 0.8,
	},
	{
		id = "Q09", rank = 5, name = "Still air", giver = "Nel",
		ask = "The wind pin sits under the wing of Snowquill, up on Quill Pass. When it comes flying at you, stand behind a fir. Its needle gets stuck!",
		steps = {
			{ go = "guard", kind = "snowquill", isle = "I50", at = { { 96, 22 } }, what = false, name = "Snowquill", line = "Beat Snowquill on Quill Pass", got = "The wind pin comes loose. It is light as a feather." },
			{ go = "talk", who = "Nel", what = "windpin", name = "Nel", line = "Bring the wind pin to Nel" },
		},
		done = "One pin says: the sea is gone. One says: the air goes up. So why does the pump still run? Ask Rusk, at the very top.",
		pay = 2.4, xp = 1, item = "crosswind",
	},
	{
		id = "Q10", rank = 6, name = "The missing order", giver = "Rusk",
		ask = "Somebody told the pump to run. I have three old slips, and one is the real order. Look at the stamp by the wharf. The real slip has both its marks.",
		steps = {
			-- (stamp: where it stands; at: the three slips)
			{ go = "pick", isle = "I51", stamp = { 14, 158 }, at = { { 6, -128 }, { 30, -142 }, { 54, -128 } }, what = false, name = "The slips", line = "Open the slip with both marks", there = "Open the right slip", got = "KEEP EVERY ROOF DRY, it says. Nobody ever wrote: stop.", late = "Only one mark was right. Look at the stamp again." },
			{ go = "talk", who = "Rusk", what = "order", name = "Rusk", line = "Show Rusk the order" },
		},
		done = "Keep every roof dry. And nobody ever told it that the sea is gone. It has worked all this time, for nothing.",
		pay = 2, xp = 0.9, item = "wr_highsail",
	},
	{
		id = "Q11", rank = 6, name = "Give the air a road", giver = "Rusk",
		ask = "If we stop it, all that air has to go somewhere. Get my spare latch from Upper Draft. Then turn the four pads on the High Vent so they blow outward.",
		steps = {
			{ go = "fetch", isle = "I56", at = { -92, 60 }, what = "latch", name = "The spare latch", line = "Get the latch on Upper Draft", got = "Heavy. And still oiled, after all this time." },
			{ go = "mirrors", look = "pad", out = true, isle = "I60", up = 0.8, at = { { 0, -135 }, { 135, 0 }, { 0, 135 }, { -135, 0 } }, start = { 5, 2, 6, 3 }, what = "latch", each = "Air pad ", thing = "Air pad", all = "Now the air has a way out.", name = "Air pads", line = "Turn all four pads outward", there = "Turn all four pads", got = "The wind runs out past the houses, not through them." },
			{ go = "talk", who = "Rusk", what = "latch", name = "Rusk", line = "Tell Rusk the pads are right" },
		},
		done = "Good. Two pins, one latch, and a road for the air. Now somebody has to walk up to the big one and tell it.",
		pay = 2.2, xp = 1, item = "dayaxis",
	},
	{
		id = "Q12", rank = 6, name = "You can stop now", giver = "Rusk",
		ask = "It sits on the High Vent, at the very top. Fit both pins in the floor beside it. Stand on the four air pads until they blow. And when it holds its breath, strike the latch in its chest. Then it will hear you.",
		steps = {
			{ go = "guard", kind = "loadbearer", isle = "I60", at = { { 0, 60 } }, what = false, name = "The Loadbearer", line = "Tell the Loadbearer that it can stop", got = "The air stands still. For the first time in two hundred years." },
			{ go = "talk", who = "Rusk", what = false, name = "Rusk", line = "Tell Rusk that it is over" },
		},
		done = "It sat down? By itself? Then the rest is up to us: sixty islands, and all this air. There is an empty sheet on my table. You write the first line.",
		pay = 3.2, xp = 1.4, beast = "driftsaber",
	},
}

-- ── the guardians: server/HunterLive/SkyGuard ─────────────────────────────────
Rules.GUARDS = {
	breakwater = {
		isle = "I30", kind = "breakwater", rank = 3, name = "Breakwater", title = "The Dry Gauge", scale = 1,
		near = 96, stands = 54, from = { -24, -92 }, -- (this near the middle it gets up, so far on the other side; the menu sets you down there)
		well = 22, notches = 3, dent = 0.14, open = 5, -- (the well in the middle; each time it runs into it: that share of its Health, seconds it lies open)
		film = "gauge", filmTime = 11.6, scene = 4.6, calm = 240, soon = 15, alone = 12,
		head = "THE DRY WELL", how = "When it rushes, stand behind the well", rises = "Something moves between the columns", stuck = "Into the well! It lies open: strike!", unit = "Notches", empty = "The gauge reads EMPTY. Breakwater lies down.",
		down = "BREAKWATER LIES DOWN", after = "It has seen it for itself: the sea is gone", log = "Breakwater read its own gauge, and lay down.",
		first = { money = 3.6, xp = 0.9, shards = 10 }, again = { money = 0.9, xp = 0.25, shards = 2 },
	},
	snowquill = {
		isle = "I50", kind = "snowquill", rank = 5, name = "Snowquill", title = "Keeper of the Draft", scale = 1,
		near = 92, stands = 40, from = { 104, 26 },
		-- (firs round the middle: it flies into one that stands between you and it, and each holds its needle once)
		posts = { { 0, -72 }, { 64, -40 }, { 40, 68 }, { -48, 60 }, { -70, -26 } }, notches = 3, dent = 0.14, open = 5.5,
		film = "windgauge", filmTime = 12.2, scene = 4.6, calm = 240, soon = 15, alone = 12,
		rises = "The snow stands up", stuck = "The needle is stuck! Strike!", unit = "Needles", head = "THE FIRS", how = "When it flies at you, stand behind a fir", empty = "The wind pin falls out. Snowquill folds its wings.",
		down = "SNOWQUILL FOLDS ITS WINGS", after = "The air is still, and it lets it be", log = "Snowquill gave the wind pin back.",
		first = { money = 4.2, xp = 1, shards = 14 }, again = { money = 1, xp = 0.25, shards = 3 },
	},
	-- (three parts with something for the hands in each: server/HunterLive/SkyLast)
	loadbearer = {
		isle = "I60", kind = "loadbearer", rank = 6, name = "The Loadbearer", title = "The Last Order", scale = 1, told = 11, -- (it gets up only for somebody who has done so many quests)
		near = 66, stands = 0, from = { 34, 112 }, room = 84, notches = 0,
		film = "order", filmTime = 13.2, endFilm = "breath", endTime = 12.4, scene = 5.2, turn = 2.8, calm = 240, soon = 12, alone = 14,
		parts = { 0.66, 0.33, 0.03 }, latch = 3, dent = 0.08, held = 4, keep = 900, -- (its Health stops there till the part is done; blows its latch takes when the chest is open; what a pin takes off it; how long a try is remembered)
		-- (part three takes three openings at least: one takes `once` of its Health at most, the first two stop at `opens`, and with
		-- its chest shut it stops at `shut` before the first and the second)
		once = 0.15, opens = { 0.18, 0.03 }, shut = { 0.28, 0.13 },
		pins = { { -30, 0 }, { 30, 0 } }, fit = 1.1,
		pads = { { 0, -135 }, { 135, 0 }, { 0, 135 }, { -135, 0 } }, padR = 9, press = 2.2,
		beat = 15, open = 6.5, quiet = "sk_quiet", quietT = 2.2, -- (seconds between two quiet beats; how long its chest is open after one)
		moves = {
			{ "sk_test", "sk_plumb", "sk_roofs", "sk_flood" },
			{ "sk_eastsail", "sk_shutters", "sk_spoke", "sk_landing", "sk_blocks", "sk_test" },
			{ "sk_quiet", "sk_eye", "sk_updraft", "sk_crown", "sk_carry", "sk_landing" },
		},
		words = {
			{ head = "TWO PINS", how = "Fit the two pins in the floor beside it", line = "It holds up every roof at once", spent = "It will not go down like this. Fit the pins!" },
			{ head = "FOUR AIR PADS", how = "Stand on the four air pads until they blow", line = "All its sails go up", spent = "The air has to go somewhere. Open the pads!" },
			{ head = "THE QUIET BEAT", how = "After its quiet beat its chest is open: strike then", line = "Its chest opens. It is only a pump", spent = "Now wait for the quiet beat, and strike the latch!" },
			pins = { "The dry pin", "The wind pin" }, fits = "THE PIN SITS", blows = "THE PAD BLOWS", now = "NOW!", open = "Its chest is open. Strike the latch!", more = "The latch holds. Once more after the next beat!",
		},
		rises = "It lifts its head", unit = "", how = "", stuck = "", empty = "It has heard you. It sits down.",
		down = "THE LOADBEARER RESTS", after = "Every roof is dry. It can stop now", log = "Told the Loadbearer that it can stop.",
		first = { money = 5.4, xp = 1.2, shards = 20 }, again = { money = 1.2, xp = 0.3, shards = 4 },
	},
}

-- ── work that is always there: the note board at a hub ────────────────────────
Rules.JOBS = {
	{ id = "post", name = "Sky post", line = "Bring a letter to another island", verb = "Take a letter", pay = 0.7, xp = 0.16 },
	{ id = "hunt", name = "Too many of them", line = "End five of what lives on these islands", verb = "Take the hunt", need = 5, pay = 0.95, xp = 0.2 },
}
Rules.BOARD = { I01 = { -30, -58, 0.35 }, I11 = { 60, 24, 2.3 }, I21 = { -34, -106, 0.3 }, I31 = { 84, -88, 0.6 }, I41 = { 106, -58, 1.2 }, I51 = { 62, -94, 2.6 } } -- (x, z, turn)

-- ── what lives there: a few on every island but the hubs. They come back a while after the last one fell ──
Rules.NEST = {
	kinds = { low = { "burrowbud", "burrowbud", "millseed" }, cinder = { "coalskip", "kilnclaw", "coalskip" }, reef = { "coilfin", "prismray", "coilfin" }, fruit = { "sicklestem", "nightpome", "sicklestem" }, frost = { "chimeveil", "sleetback", "chimeveil" }, sun = { "oathcoil", "sunvice", "oathcoil" } },
	n = { sod80 = 2, basin240 = 3, lagoon480 = 5, mesa900 = 6 },
	near = 230, far = 520, -- (studs from the rim: they stand up, and are put away)
	again = 50, pay = 0.16, xp = 0.05,
}
Rules.CHEST = { pay = 0.5, xp = 0.06, chance = 0.35, stars = 2 } -- (each once a day)
-- THE ISLAND BOOK: the first time on an island; and all ten of a region
Rules.BOOK = { pay = 0.12, xp = 0.05, all = { pay = 2, xp = 0.5, shards = 6, chance = 1, stars = 3 } }

return Rules
