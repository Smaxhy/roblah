--[[
	KETTLEHORN, "THE MOUNTAIN THAT BREATHES" (BitLeveling, ORIGINAL GAME CONTENT): the third island arc's own data, for
	Games/BitLeveling/IslandArcs, which takes it in as I.ARC.kettlehorn (the same fields as its other two). Its people
	and what they say are Games/BitLeveling/KettlehornStory, where the lava stands Games/BitLeveling/LavaRules.

	What no other arc has:
		lava      the rules of the land run (server/HunterLive/LavaRules)
		beat      a boss in the middle of the arc: Thrum, in the drowned town, once so many tasks are done
		words     what IslandOps says at this arc's own moments
]]
local K = {}

local rgb = Color3.fromRGB

K.ARC = {
	id = "kettlehorn", event = "kettlehorn", module = "Kettlehorn", route = "Kettlehorn",
	name = "Kettlehorn", title = "KETTLEHORN: THE MOUNTAIN THAT BREATHES", color = { 255, 128, 64 },
	tagline = "The mountain that came up this morning",
	closed = "There is no island there today. Only a warm patch of sea the fishermen call the Kettle.",
	how = "The mountain breathes. When it draws in, get up high: the lava rises after it. Do the tasks in any order, stop the drummer in the drowned town, then climb when the mountain blows itself open.",
	stages = {
		{ id = "landing", name = "BLACK SAND", objective = "Hold the beach. Break {n} waves.", waves = 3, per = 10, max = 7 * 60 },
		{ id = "island", name = "THE BREATH", objective = "Finish {need} tasks, and stop the drum in Lowharbor ({done} of {need})." },
		{ id = "nest", name = "THE NEW WAY UP", objective = "The mountain is open. Climb, and break what holds the way: {left} left.", hearts = 3, per = 8, max = 7 * 60 },
		{ id = "queen", name = "OLD BELLOWS", objective = "Bring him down before the boats have to leave. He breathes in: hit him. He breathes out: get up on a high stone." },
	},
	need = 4,
	calls = { first = 100, every = 220, left = 190 },
	finaleBy = 30 * 60,
	swarm = { "kk_slagling", "kk_crustback", "kk_candlewing", "kk_tumbler" },
	deep = { "kk_paneknight", "kk_slaghulk", "kk_lamplighter", "kk_hookhand", "kk_whistlepot" },
	elite = "kk_thumper",
	cap = 42,
	boss = {
		kind = "kk_bellows", name = "Old Bellows", score = "bellows", hp = 78, perHunter = 0.74, dmg = 1.9, times = 1.2, scale = 1, phases = 4, adds = 4, guards = 2, own = "bellows",
		line = "When he breathes in, his ribs open: hit him. When he breathes out, get up on a high stone.",
		split = { name = "BELLOWS VALVES", object = "valve", color = { 255, 150, 72 }, say = "They are open. Stand by each until its ring is full." }, close = "The rim is falling in. Stay near the middle.",
	},
	lava = true,
	-- the last drummer of the Deepwrights: he wakes when so many tasks are done, or after so long
	beat = { tasks = 2, after = 9 * 60, kind = "kk_thrum", name = "Thrum, the Last Drummer", score = "thrum", hp = 30, perHunter = 0.6, dmg = 1.35, limit = 6 * 60 },
	-- (swarm: a place with kinds of its own)
	goals = {
		{ id = "station", kind = "hold", spot = { "station" }, name = "The station on the Skillet", task = "Start Dr. Crewe's station, then hold the rock for a minute.", verb = "Start it", object = "Station", hold = 2.5, seconds = 60, radius = 34, effect = "Dr. Crewe reads the mountain for you: every breath is called four seconds sooner.", gone = "The station goes dark.", squad = true, sooner = 4 },
		{ id = "gauges", kind = "many", spot = { "gauges" }, name = "Five listening stones", task = "Set all five by the edge of the lava. They take one breath each to warm up.", verb = "Set it", object = "Listening stone", hold = 1.6, wake = 2, swarm = { "kk_cindereel", "kk_slagling", "kk_crustback" }, effect = "You know where he will hit: his bombs show half a second sooner.", bombs = 0.5 },
		{ id = "valves", kind = "many", spot = { "valves" }, name = "The valves of the Whistles", task = "Open all three. The jets carry you up.", verb = "Open it", object = "Steam valve", hold = 1.8, wake = 3, swarm = { "kk_whistlepot", "kk_tumbler", "kk_crustback" }, effect = "The steam has another way out: in the last fight his ribs stay open longer.", jets = true },
		{ id = "people", kind = "people", spot = { "people" }, name = "The people it lifted up", task = "Clear each place, then send them down to the boats.", verb = "Send them to the boats", hold = 1.2, effect = "The doctor stays: each of you comes back from one more fall.", gone = "Nobody waves from the Organ any more.", doctor = true },
		{ id = "pilot", kind = "hold", spot = { "pilot" }, name = "Hank Dorsey's helicopter", task = "Cover him while he fixes it: 70 seconds.", verb = "Hold the light for him", object = "Helicopter", hold = 2, seconds = 70, radius = 36, swarm = { "kk_ashcoat", "kk_candlewing", "kk_slagling" }, effect = "Hank flies again. In the last fight he drops cold water on the crater, twice.", gone = "Something in the Glasswood burns with a blue flame.", guards = 0, casks = 2 },
		{ id = "nest1", kind = "nest", spot = { "nests", 1 }, name = "The candle nest", task = "Kill its guards, then break the heart.", effect = "His shell is thinner: 7% less Health.", hp = 0.07 },
		{ id = "nest2", kind = "nest", spot = { "nests", 2 }, name = "The brood at the river's mouth", task = "Kill its guards, then break the heart.", effect = "His shell is thinner: 7% less Health.", hp = 0.07 },
		{ id = "thumpers", kind = "elites", spot = { "packs" }, name = "The little drummers", task = "Break three of the four drum lines on the roads.", need = 3, effect = "Fewer drums answer him: he hits 10% softer.", dmg = 0.1 },
	},
	material = "kettle_glass", weapons = { "long_beat", "pane_captains_glaive", "last_breath", "lowharbor_hooks", "eel_spine_bow", "last_lamp" }, wear = "wr_the_cinder_mantle", title1 = "lullaby",
	elites = "Drum Major",
	seal = { color = { 255, 120, 54 }, mat = "CrackedLava", clear = 0, shard = { { 52, 48, 56 }, { 92, 74, 70 }, "Basalt" } },
	words = {
		call = "The beach is smoking.", finale = "The mountain couldn't wait. It is opening by itself.", over = "The mountain went quiet by itself. The boats are coming back.",
		phases = { "He sits up. The rim shakes.", "His ribs crack open. Something white burns in there.", "He pulls the lava up with him. Don't stand still.", "He is running out of breath. Don't let him find it." },
	},
	news = {
		week = "Fishermen say the sea over the Kettle is too hot to put a hand in. The charts show nothing there.",
		build = "The sea is boiling over the Kettle. A relief force sails in half an hour, for an island that isn't there yet.",
		raise = "Patrol boats have left for the Kettle. The first crews board in six minutes.",
		call = "The relief boats are leaving for the Kettle. The water ahead of them is glowing.",
		island = "The beach on Kettlehorn is held. Hunters are crossing ground that is an hour old.",
		beat = "The sea has drawn back from a stone town north of Kettlehorn. Somebody is drumming down there.",
		nest = "Kettlehorn has erupted. The south face is gone, and Hunters are climbing the hole.",
		queen = "What the mountain was built around has stood up.",
		won = "Kettlehorn has gone quiet. There is a new black island on the chart, and it is asleep.",
		lost = "The relief force pulled back from Kettlehorn. The mountain is still breathing.",
		none = "No Hunters came to the boats for the Kettle. The water is still boiling.",
	},
	mark = "KETTLEHORN\nborn here, and put to sleep here",
}
K.REWARD = { xp = { 1000, 1350, 1950, 2750, 3850, 5500 }, money = 7, shards = 26 }

-- BETWEEN TWO ARCS (server/HunterLive/IslandDay, IslandWild): anybody may go, and it isn't tame. The mountain breathes
-- slowly, the kettlekin walk where they like (weak on the beach, S-rank at the rim), and up in the crater stands a drum.
--   wild.packs   { at, rank, n, kinds, round? }: round: they walk it
--   wild.hunt    so many packs put out in a day pay once. wild.veins: black glass, once a day each
--   wild.drum    where it stands, and what it takes to wake him. Pay and strength: Hunter/Scaling.BELLOWS
K.DAY = {
	word = "Kettlehorn, asleep. Day boats sail. Weak kettlekin on the beach, strong ones at the rim, and a drum in the crater.",
	races = {},
	-- the first time somebody comes: the great film, and then the rock it ends on
	film = { id = "birth", kicker = "KETTLEHORN", title = "THE BOILOVER", sub = "A man of black stone woke the mountain, and stopped its wave one step from you." },
	hello = "Kettlehorn, on a quiet day. The higher you climb, the stronger they get. The drum at the top wakes Old Bellows.",
	-- the first visit of a life (server/HunterLive/IslandFirst): what am I here for, one thing at once, something to bring home
	first = {
		call = "New to you. Any rank may go: a volcano, a short job, and a weapon to take home.",
		from = "Captain Holloway", hello = "You stood under that wave and you're still here. Now help us hold the beach. It's quick, and Doctor Crewe has a weapon for you at the end of it.",
		steps = {
			{ name = "Under the wave", say = "Walk under the wave he turned to stone. The light shows the way through.", line = "Under the wave", at = { -383, 640 }, r = 26 },
			{ name = "One pack", say = "Put out one pack of kettlekin. The light shows one you can take.", line = "Put out one pack", pack = true },
			{ name = "Black glass", say = "Break off some black glass beside the lava.", line = "Break black glass", vein = true },
			{ name = "Doctor Crewe", say = "Show it to Doctor Crewe by the pier.", line = "To Doctor Crewe", folk = "Doctor Crewe", talk = "Still warm, and a red thread in it. Keep that one. And take this from the crate. First pick is yours." },
		},
		why = "At the end of it: a weapon from Doctor Crewe's crate.",
		pay = { money = 2, xp = 0.3, stars = 3 }, title = "FIRST DAY ON KETTLEHORN",
		log = "You walked under a wave of stone on Kettlehorn, put out what crawled on its beach, and showed Doctor Crewe black glass that was still warm. She gave you first pick from her crate.",
	},
	full = { money = 5, xp = 0.6, stars = 2 }, stampXp = 0.05,
	kept = "Doctor Crewe's people kept a weapon for whoever would do that.",
	filled = "Your stamp book is full. The drum is in the crater.",
	stamps = {
		["Black Sand"] = "This beach is younger than your shoes.",
		["The Boilover"] = "A wave of lava as high as a house block. The man who woke the mountain closed one hand, and it stayed where it was.",
		["The Skillet"] = "Crust over lava, thin as a biscuit. The trick is to be somewhere else when it breaks.",
		["The Organ"] = "Black pillars, every one with six sides. When the wind is right they hum one note.",
		["The Whistles"] = "The mountain's own kettles. They whistle first. Then they throw you.",
		["Lowharbor"] = "A town that lived under the sea and drummed a mountain to sleep, every night, for a thousand years.",
		["The Long Pour"] = "A river that forgot to be water.",
		["The Glasswood"] = "A whole forest, burned so fast that its leaves turned to glass.",
		["The Kettle"] = "He is right there, under the floor. Listen. In. ...Out.",
	},
	folk = {
		{ "Doctor Crewe", { 26, 602 }, "Black glass grows by the lava now. Bring me none of it. Keep it, and make something.", "crewe" },
		{ "Captain Holloway", { 12, 688 }, "The beach is a walk. The road is a workout. The rim is a funeral. Mind how far up you go.", "holloway" },
		{ "Old Pell", { -34, 640 }, "Korvane, the old song calls him. He wakes things, to see who can put them back to sleep. I saw him. Nobody at the harbor believes me.", "pell" },
		{ "Juno", { -30, 634 }, "There's a drum at the top. If you play it nicely he sleeps. If you play it badly... don't play it badly.", "juno" },
	},
	wild = {
		packs = {
			{ at = { -150, 490 }, rank = 1, n = 3, kinds = { "kk_slagling" } },
			{ at = { 176, 516 }, rank = 1, n = 3, kinds = { "kk_slagling" } },
			{ at = { 330, 480 }, rank = 2, n = 3, kinds = { "kk_slagling", "kk_tumbler" }, round = { { 180, 510 }, { 330, 480 }, { 452, 440 }, { 590, 420 } } },
			{ at = { -430, 486 }, rank = 2, n = 3, kinds = { "kk_slagling", "kk_candlewing" }, round = { { -584, 414 }, { -430, 486 }, { -230, 506 } } },
			{ at = { 618, 470 }, rank = 3, n = 3, kinds = { "kk_candlewing", "kk_crustback" } },
			{ at = { -704, 290 }, rank = 3, n = 3, kinds = { "kk_tumbler", "kk_crustback" }, round = { { -770, 160 }, { -704, 290 } } },
			{ at = { 858, 70 }, rank = 4, n = 3, kinds = { "kk_crustback", "kk_candlewing", "kk_tumbler" }, round = { { 806, 230 }, { 858, 70 }, { 838, -90 } } },
			{ at = { -838, 238 }, rank = 4, n = 3, kinds = { "kk_ashcoat", "kk_candlewing" } },
			{ at = { -420, -534 }, rank = 5, n = 3, kinds = { "kk_cindereel", "kk_slagling", "kk_tumbler" }, round = { { -260, -606 }, { -420, -534 } } },
			{ at = { 704, -308 }, rank = 5, n = 3, kinds = { "kk_whistlepot", "kk_crustback" } },
			{ at = { 540, -520 }, rank = 5, n = 3, kinds = { "kk_whistlepot", "kk_paneknight" }, round = { { 640, -430 }, { 540, -520 }, { 400, -596 } } },
			{ at = { 0, -790 }, rank = 5, n = 4, kinds = { "kk_paneknight", "kk_hookhand", "kk_lamplighter" } },
			{ at = { 80, 258 }, rank = 6, n = 3, kinds = { "kk_slaghulk", "kk_paneknight" } },
			{ at = { -84, 186 }, rank = 6, n = 4, kinds = { "kk_thumper", "kk_slagling", "kk_paneknight" } },
			{ at = { 84, 124 }, rank = 6, n = 4, kinds = { "kk_slaghulk", "kk_lamplighter", "kk_candlewing" } },
		},
		hunt = { need = 4, money = 2.2, xp = 0.25, glass = 1 },
		veins = { { -120, 420 }, { 424, 396 }, { 620, -440 }, { -604, -330 }, { 1088, 84 }, { -1110, 92 }, { -856, 258 }, { -66, 330 } },
		drum = { at = { 48, -71 }, r = 7, calm = 20 * 60, again = 150, limit = 25 * 60, need = 14 * 60, ledge = { 22, 14 } },
	},
}

-- THE LIGHT OF EACH PART. The land is black, so its sky is never: slate and violet over a glow from below
function K.light(Moods: any)
	-- before it is there: a white morning. Warm steam stands on the water, and nobody sees two hundred studs
	Moods.stage("kettlehorn", "crossing", { hour = 8.2, weather = "clear", brightness = 2.1, ambient = rgb(150, 140, 136), outdoor = rgb(196, 184, 176), air = { density = 0.68, haze = 3.4, glare = 0.1, color = rgb(238, 218, 200), decay = rgb(206, 176, 160) }, grade = { tint = rgb(255, 248, 238), saturation = 0.04, contrast = 0.03 }, exposure = 0.02 })
	-- it is there. The sky has gone dark blue over it, and all the light comes from the horizon
	Moods.stage("kettlehorn", "landing", { hour = 17.4, weather = "clear", brightness = 2.4, ambient = rgb(116, 108, 126), outdoor = rgb(150, 140, 156), air = { density = 0.2, haze = 1.1, glare = 0.18, color = rgb(156, 132, 148), decay = rgb(66, 70, 112) }, grade = { tint = rgb(252, 247, 246), saturation = 0.07, contrast = 0.08 }, exposure = 0.1, cover = 0.82, cloud = rgb(92, 82, 96) })
	-- the tasks: ash in the air, the ground lit from its own cracks
	Moods.stage("kettlehorn", "breath", { hour = 18, weather = "clear", brightness = 2, ambient = rgb(118, 108, 124), outdoor = rgb(146, 132, 146), air = { density = 0.22, haze = 1.4, glare = 0.1, color = rgb(164, 122, 126), decay = rgb(68, 64, 104) }, grade = { tint = rgb(255, 244, 236), saturation = 0.06, contrast = 0.06 }, exposure = 0.14, cover = 0.9, cloud = rgb(84, 76, 90) })
	-- the drowned town: green light off wet stone
	Moods.stage("kettlehorn", "drum", { hour = 18.6, weather = "clear", brightness = 1.8, ambient = rgb(104, 118, 128), outdoor = rgb(126, 142, 150), air = { density = 0.27, haze = 1.6, glare = 0.05, color = rgb(118, 160, 158), decay = rgb(60, 76, 104) }, grade = { tint = rgb(240, 252, 250), saturation = 0.05, contrast = 0.07 }, exposure = 0.14, cover = 0.94, cloud = rgb(70, 78, 92) })
	-- the eruption, and the climb through it: night at noon
	Moods.stage("kettlehorn", "eruption", { hour = 19.6, weather = "clear", brightness = 1.6, ambient = rgb(122, 98, 106), outdoor = rgb(146, 108, 108), air = { density = 0.25, haze = 1.7, glare = 0.2, color = rgb(168, 74, 62), decay = rgb(58, 42, 74) }, grade = { tint = rgb(255, 238, 228), saturation = 0.09, contrast = 0.08 }, exposure = 0.2, cover = 1, cloud = rgb(62, 50, 58) })
	-- the crater
	Moods.stage("kettlehorn", "finale", { hour = 20.4, weather = "clear", brightness = 1.5, ambient = rgb(128, 98, 104), outdoor = rgb(150, 106, 104), air = { density = 0.23, haze = 1.5, glare = 0.1, color = rgb(176, 80, 62), decay = rgb(56, 40, 72) }, grade = { tint = rgb(255, 240, 230), saturation = 0.08, contrast = 0.08 }, exposure = 0.22, cover = 1, cloud = rgb(58, 46, 56) })
	-- how it ends: the first clean morning over a new black island; or night, and it is still awake
	Moods.stage("kettlehorn", "home", { hour = 9, weather = "clear", brightness = 2.6, ambient = rgb(132, 138, 152), outdoor = rgb(178, 188, 202), air = { density = 0.17, haze = 0.5, glare = 0.08, color = rgb(190, 222, 242), decay = rgb(160, 186, 214) }, grade = { tint = rgb(252, 253, 250), saturation = 0.1, contrast = 0.06 }, exposure = 0.05, cover = 0.3 })
	Moods.stage("kettlehorn", "away", { hour = 20.8, weather = "clear", brightness = 1.5, ambient = rgb(92, 82, 108), outdoor = rgb(108, 92, 116), air = { density = 0.24, haze = 1.2, glare = 0, color = rgb(168, 78, 60), decay = rgb(48, 40, 68) }, grade = { tint = rgb(250, 240, 246), saturation = 0.04, contrast = 0.06 }, exposure = 0.12, cover = 1, cloud = rgb(56, 48, 60) })
end

return K
