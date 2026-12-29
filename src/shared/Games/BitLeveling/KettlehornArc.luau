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
		{ id = "queen", name = "OLD BELLOWS", objective = "Bring him down before the boats have to leave. He breathes in: hit him. He breathes out: get up on a slab." },
	},
	need = 4,
	calls = { first = 100, every = 220, left = 190 },
	finaleBy = 30 * 60,
	swarm = { "kk_slagling", "kk_crustback", "kk_candlewing", "kk_tumbler" },
	deep = { "kk_paneknight", "kk_slaghulk", "kk_lamplighter", "kk_whistlepot" },
	elite = "kk_thumper",
	cap = 42,
	boss = {
		kind = "kk_bellows", name = "Old Bellows", score = "bellows", hp = 66, perHunter = 0.74, dmg = 1.6, scale = 1, phases = 4, adds = 4, guards = 2, own = "bellows",
		line = "When he breathes in, his ribs open: hit him. When he breathes out, get up on a slab.",
		split = { name = "BELLOWS VALVES", object = "valve", color = { 255, 150, 72 }, say = "Three valves open. Stand on ALL THREE at once, or he keeps his breath." }, close = "The rim is falling in. Stay near the middle.",
	},
	lava = true,
	-- the last drummer of the Deepwrights: he wakes when so many tasks are done, or after so long
	beat = { tasks = 2, after = 9 * 60, kind = "kk_thrum", name = "Thrum, the Last Drummer", score = "thrum", hp = 30, perHunter = 0.6, dmg = 1.35, limit = 6 * 60 },
	goals = {
		{ id = "station", kind = "hold", spot = { "station" }, name = "The station on the Skillet", task = "Start Dr. Crewe's station, then hold the rock for a minute.", verb = "Start it", object = "Station", hold = 2.5, seconds = 60, radius = 34, effect = "Dr. Crewe reads the mountain for you: every breath is called four seconds sooner.", gone = "The station goes dark.", squad = true, sooner = 4 },
		{ id = "gauges", kind = "many", spot = { "gauges" }, name = "Five listening stones", task = "Set all five by the edge of the lava. They take one breath each to warm up.", verb = "Set it", object = "Listening stone", hold = 1.6, wake = 2, effect = "You know where he will hit: his bombs show half a second sooner.", bombs = 0.5 },
		{ id = "valves", kind = "many", spot = { "valves" }, name = "The valves of the Whistles", task = "Open all three. The jets carry you up.", verb = "Open it", object = "Steam valve", hold = 1.8, wake = 3, effect = "The steam goes up to the crater: jets carry you to his chest in the last fight.", jets = true },
		{ id = "people", kind = "people", spot = { "people" }, name = "The people it lifted up", task = "Clear each place, then send them down to the boats.", verb = "Send them to the boats", hold = 1.2, effect = "The doctor stays: each of you comes back from one more fall.", gone = "Nobody waves from the Organ any more.", doctor = true },
		{ id = "pilot", kind = "hold", spot = { "pilot" }, name = "Hank Dorsey's helicopter", task = "Cover him while he fixes it: 70 seconds.", verb = "Hold the light for him", object = "Helicopter", hold = 2, seconds = 70, radius = 36, effect = "Hank flies again. In the last fight he drops cold water on the crater, twice.", gone = "Something in the Glasswood burns with a blue flame.", guards = 0, casks = 2 },
		{ id = "nest1", kind = "nest", spot = { "nests", 1 }, name = "The candle nest", task = "Kill its guards, then break the heart.", effect = "His shell is thinner: 7% less Health.", hp = 0.07 },
		{ id = "nest2", kind = "nest", spot = { "nests", 2 }, name = "The brood at the river's mouth", task = "Kill its guards, then break the heart.", effect = "His shell is thinner: 7% less Health.", hp = 0.07 },
		{ id = "thumpers", kind = "elites", spot = { "packs" }, name = "The little drummers", task = "Break three of the four drum lines on the roads.", need = 3, effect = "Fewer drums answer him: he hits 10% softer.", dmg = 0.1 },
	},
	material = "kettle_glass", weapons = { "long_beat", "pane_captains_glaive", "last_breath" }, wear = "wr_cinder_mantle", title1 = "lullaby",
	elites = "Drum Major",
	seal = { color = { 255, 120, 54 }, mat = "CrackedLava", clear = 0, shard = { { 52, 48, 56 }, { 92, 74, 70 }, "Basalt" } },
	words = {
		call = "The beach is smoking.", finale = "The mountain couldn't wait. It is opening by itself.", over = "The mountain went quiet by itself. The boats are coming back.",
		phases = { "He sits up. The rim shakes.", "His ribs crack open. Something white burns in there.", "He pulls the lava up with him. Stay on the slabs.", "He is running out of breath. Don't let him find it." },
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
