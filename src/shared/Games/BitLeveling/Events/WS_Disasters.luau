--[[
	THE WORLD'S STORY: CATASTROPHES AT HOME, AND CALLS FROM ABROAD (BitLeveling, ORIGINAL GAME
	CONTENT). Nothing here is a canon place, event or person.

	AT HOME (the life's own district: {district}):
		ws_cat_break_<rank>   a Dungeon Break wrecks the high street: go in at it (a raid in turns,
		                      or walked in the city: the Break's keeper), get people out, or wait
		ws_cat_break_all      the same Break, for everyone who isn't a Hunter
		ws_cat_rebuild        a year on: the district rebuilt, and the inquiry into who let the
		                      Gate break (ws_cat_inquiry: testify, or don't)
		ws_cat_quake, _storm, _flood, _fire   a Gate collapse that shakes the district, a mana
		                      storm, a water Gate in the river, fire monsters: for everyone, with a
		                      Hunter's way to help
	ABROAD (WorldStory.luau calls a licensed Hunter now and then, the card of their rank):
		ws_far_<place>_<rank>   ash (the burning mountain), flood (Seravan, the flooded city),
		                      frost (the Kessel Pass), sand (Amberreach, the sinking city), silent
		                      (Valbrenne, the silent city). Fly out with the national team (a walked
		                      Gate of its own: ws_far_<place>), go with the rescue teams, send money,
		                      or stay home. A win is big pay, a rare arm, the country's thanks (house
		                      renown, the Far Medal, a letter: ws_far_<place>_thanks) and the news
		                      on the whole server (the chronicle).
	For everyone: ws_far_appeal (raise money for a disaster abroad).
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local K = require(script.Parent:WaitForChild("Npc_Kit"))

local NOT = { "world_rewritten" }

local events = {
	{
		id = "ws_cat_break_all", title = "The Break{nc}", weight = 3, cooldown = 8, tags = { "danger", "gate" }, art = "gate_street",
		text = "You're on the high street in {district} when the ground jumps. A Gate nobody closed in time has broken, and monsters are pouring out between the shops. Cars are on their roofs. The sirens are going.",
		when = { minAge = 8, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Run for the shelter", clash = C.talk("agility", 5, "the street coming apart"),
				win = { agility = 1, log = "You were first through the shelter door, and held it open for the next forty people." },
				lose = { vitality = { -14, -6 }, log = "Something big came over a car at you. A Hunter got there just in time. Mostly in time.", cause = "Killed in a Dungeon Break in {district}" } },
			{ label = "Help an old man out of his shop", clash = C.talk("vitality", 6, "the old man and his shop"),
				win = { charisma = 2, willpower = 1, remember = { k = "saved", what = "the old man with the cat", where = "the high street" }, log = "He wouldn't leave without his cat. You carried both. He sends you a cake every year now." },
				lose = { vitality = { -16, -6 }, log = "The shop front came down on you both. The rescue team dug you out.", cause = "Killed in a Dungeon Break in {district}" } },
			{ label = "Hide in the bakery's freezer", clash = C.talk("luck", 4, "the monsters on the street"),
				win = { luck = 1, log = "Cold, dark and very quiet for two hours. Then a Hunter knocked and said it was over." },
				lose = { vitality = { -10, -4 }, sanity = -4, log = "Something knocked on the freezer door. It wasn't a Hunter. Then it was.", cause = "Killed in a Dungeon Break in {district}" } },
		},
	},
	{
		id = "ws_cat_rebuild", title = "Rebuilding {district}{nc}", weight = 0, once = true, tags = { "people" }, art = "street",
		text = "A year after the Break, the high street in {district} is half new. Fresh glass, fresh paint, and a gap where the old cinema was. The city has opened an inquiry: who let that Gate go so long without anyone going in?",
		when = { minAge = 8, notFlags = NOT },
		choices = {
			{ label = "Help rebuild", result = { strength = 2, charisma = 1, log = "You carried bricks every weekend for a season. There's a tile in the new pavement with your initials on it." } },
			{ label = "Follow the inquiry", result = { intelligence = 1, schedule = { event = "ws_cat_inquiry", inYears = 1 }, log = "You read every report. The guild that had that Gate on its list says it was the Association's job. The Association says it was the guild's." } },
			{ label = "Move on", result = { log = "Streets get rebuilt. Life goes on." } },
		},
	},
	{
		id = "ws_cat_inquiry", title = "The Break Inquiry{nc}", weight = 0, once = true, tags = { "people" }, art = "hunter_office",
		text = "The inquiry into the Break in {district} wants to hear from people who were there. A clerk calls you. There are rumours the guild that had the Gate on its list sold its slot to a cheaper team, who never went in.",
		when = { minAge = 14, notFlags = NOT },
		choices = {
			{ label = "Testify", clash = C.talk("charisma", 6, "the inquiry's lawyers"),
				win = { charisma = 2, willpower = 2, setFlags = { "ws_inquiry_testified" }, log = "You told them what you saw. A month later, the guild lost its licence for the district's Gates." },
				lose = { sanity = -4, setFlags = { "ws_inquiry_testified" }, log = "The guild's lawyers made you sound confused. You weren't. The inquiry believed you anyway, in the end." } },
			{ label = "Stay out of it", result = { log = "You didn't want trouble. The inquiry found nothing, and the guild got its slot back." } },
		},
	},
	{
		id = "ws_cat_quake", title = "The Gate Quake{nc}", weight = 2, once = true, tags = { "danger", "gate" }, art = "street",
		text = "A huge Gate deep under {district} collapses in the night, and the whole district shakes for a full minute. Plates smash, alarms scream, and a crack opens down the middle of your street.",
		when = { minAge = 6, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Get everyone under a table", clash = C.talk("intelligence", 5, "the shaking"),
				win = { intelligence = 1, setFlags = { "ws_cat_quake" }, log = "Doorway, table, hold on. Just like the drills at school. Nobody in your building was hurt." },
				lose = { vitality = { -10, -3 }, setFlags = { "ws_cat_quake" }, money = { -3, -1 }, log = "A shelf came down on you. The flat will need work.", cause = "Killed in the Gate quake in {district}" } },
			{ label = "Dig people out of the next building", requires = { form = K.HUNTERS, flags = { "licensed" } }, clash = C.check("strength", 3, 9, "the fallen floors"),
				win = { strength = 2, charisma = 2, setFlags = { "ws_cat_quake" }, remember = { k = "saved", what = "one of a family of four", where = "the fallen building" }, log = "You lifted a whole floor off a family of four. The firefighters just stared." },
				lose = { vitality = { -16, -6 }, setFlags = { "ws_cat_quake" }, log = "Another wall came down while you were in there.", cause = "Killed in the Gate quake in {district}" } },
			{ label = "Run outside", result = { setFlags = { "ws_cat_quake" }, sanity = -3, log = "You stood in the street in your socks with everyone else until the sun came up." } },
		},
	},
	{
		id = "ws_cat_storm", title = "The Mana Storm{nc}", weight = 2, once = true, tags = { "strange", "gate" }, art = "night",
		text = "A mana storm rolls over {district}: a sky full of blue lightning, and wind that tastes of metal. The power goes out. Readers go mad. People who aren't Hunters feel dizzy and sick.",
		when = { minAge = 6, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Ride it out indoors", result = { setFlags = { "ws_cat_storm" }, vitality = { -3, 0 }, log = "You lay on the floor with a wet cloth on your head and waited. It passed by morning." } },
			{ label = "Check on the old neighbours", clash = C.talk("willpower", 5, "the storm"),
				win = { setFlags = { "ws_cat_storm" }, charisma = 2, willpower = 1, log = "Mrs Ha on the third floor had fainted. You got her to the clinic. She calls you her grandchild now." },
				lose = { setFlags = { "ws_cat_storm" }, vitality = { -8, -2 }, log = "The storm got into your head too. You both made it, just.", cause = "Killed in a mana storm in {district}" } },
			{ label = "Soak up the mana", requires = { form = K.HUNTERS }, result = { setFlags = { "ws_cat_storm" }, willpower = 3, sanity = -3, log = "You stood on the roof and let it run through you. Your Mana felt bigger for a week. You felt strange for longer." } },
		},
	},
	{
		id = "ws_cat_flood", title = "The Gate Flood{nc}", weight = 2, once = true, tags = { "danger", "gate" }, art = "hunter_riverside",
		text = "A water Gate breaks open at the bottom of the river, and the river climbs out of its banks. By lunch the low streets of {district} are under water, and the boats are out.",
		when = { minAge = 6, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Sandbag the street", clash = C.talk("strength", 5, "the rising water"),
				win = { strength = 1, setFlags = { "ws_cat_flood" }, log = "Your street stayed dry. Just. The water stopped one step below the bakery's door." },
				lose = { money = { -4, -1 }, setFlags = { "ws_cat_flood" }, log = "The water came in anyway. The ground floor will need drying for months." } },
			{ label = "Pull people out by boat", requires = { form = K.HUNTERS, flags = { "licensed" } }, clash = C.check("agility", 3, 9, "the water monsters"),
				win = { agility = 2, charisma = 2, setFlags = { "ws_cat_flood" }, remember = { k = "saved", what = "the last one in the last boat", where = "the Gate flood" }, log = "Boat after boat. Something in the water tried to tip you twice. It regretted it." },
				lose = { vitality = { -16, -6 }, setFlags = { "ws_cat_flood" }, log = "Something pulled you under. You came up three streets away.", cause = "Killed in the Gate flood in {district}" } },
			{ label = "Go upstairs and wait", result = { setFlags = { "ws_cat_flood" }, log = "You watched a sofa float past the window." } },
		},
	},
	{
		id = "ws_cat_fire", title = "The Ember Night{nc}", weight = 2, once = true, tags = { "danger", "gate" }, art = "night",
		text = "A Gate in {district} breaks, and what comes out is made of fire. Lizards of flame run along the rooftops, and everything they touch catches. The fire crews can't put out fire that runs away from them.",
		when = { minAge = 6, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Get out of the block", clash = C.talk("agility", 5, "the smoke"),
				win = { agility = 1, setFlags = { "ws_cat_fire" }, log = "Wet towel over your face, down the stairs, out. The block behind you was gone by morning." },
				lose = { vitality = { -12, -4 }, money = { -4, -1 }, setFlags = { "ws_cat_fire" }, log = "You got out. Your things didn't.", cause = "Killed in the Ember Night in {district}" } },
			{ label = "Hunt the fire lizards", requires = { form = K.HUNTERS, flags = { "licensed" } }, clash = C.check("strength", 3, 10, "the fire lizards"),
				win = { strength = 2, money = { 2, 8 }, setFlags = { "ws_cat_fire" }, log = "Rooftop to rooftop, all night. When the last one went out, so did the fires." },
				lose = { vitality = { -18, -6 }, setFlags = { "ws_cat_fire" }, log = "One of them got you on a roof. You came down the hard way.", cause = "Killed in the Ember Night in {district}" } },
			{ label = "Help the fire crews with hoses", result = { vitality = 1, charisma = 1, setFlags = { "ws_cat_fire" }, log = "Your arms ached for a week. The crew chief bought you a coffee." } },
		},
	},
	{
		id = "ws_far_appeal", title = "An Appeal from Abroad{nc}", weight = 3, once = true, tags = { "people" }, art = "home",
		text = "A disaster far away is on every channel: a Gate broke in a city across the sea, and its people are sleeping in tents. Your school, your work, everyone is collecting for them.",
		when = { minAge = 8, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Run a bake sale", clash = C.talk("charisma", 4, "the bake sale"),
				win = { charisma = 2, log = "You sold out in an hour. The money went to tents and clean water." },
				lose = { log = "The cakes were a bit burnt. People bought them anyway, for the cause." } },
			{ label = "Give your savings", result = { money = { -3, -1 }, willpower = 1, sanity = 2, log = "You'll never meet them. That's all right." } },
			{ label = "Change the channel", result = { log = "It was too much to watch." } },
		},
	},
}

-- the Break and the call from abroad, at every rank
local FAR = {
	{ "ash", "The Burning Mountain", "Far across the sea, Mount Orrin has split open, and something huge is climbing out of a Gate in its crater. The town at the bottom of the mountain has a day, maybe two.", "Fire spirits", "vitality", "Help the town get down the mountain", "Carry the old and the small down the ash road.", "The mountain is quiet. The town at its foot is still there." },
	{ "flood", "The Flooded City", "Seravan, a city of canals in the far south, is under water. A Gate broke in its river, and something long is coiled round the pumps that keep the city dry.", "River raiders", "agility", "Boats through the flooded streets", "Get people off the roofs before the water takes the houses.", "The pumps are running. Seravan is drying out, street by street." },
	{ "frost", "The Frozen Pass", "In the northern mountains a Gate has opened winter in the middle of summer. The Kessel Pass is the only road out for forty villages, and wolves made of ice hunt on it.", "Ice wolves", "willpower", "Lead a convoy through the pass", "Keep forty trucks of families moving through the snow.", "The Kessel Pass is open. The villages are safe for the winter." },
	{ "sand", "The Sinking City", "Amberreach, an old desert city, is sinking. Something under it is digging, and the sand is swallowing the market one street at a time.", "Sand scorpions", "strength", "Hold up the old town's walls", "Prop up the walls with the builders while people get out.", "Amberreach has stopped sinking. The market is already open again." },
	{ "silent", "The Silent City", "Valbrenne went quiet in one night. Its people ran with what they could carry. Now its bells ring by themselves, and the dead walk its empty streets.", "The walking dead", "intelligence", "Find the people still hiding", "Search the streets with a map and a reader for the ones who didn't get out.", "Valbrenne's bells are quiet. Its people are going home." },
}

for r = 1, 6 do
	local l = C.LETTER[r]
	table.insert(events, {
		id = "ws_cat_break_" .. l, title = "A Dungeon Break in {district}{nc}", weight = 3, cooldown = 8, tags = { "danger", "gate" }, art = "gate_street",
		text = "A Gate in {district} broke before anyone went in. Monsters are in the high street, shop fronts are coming down, and the road is cracking open. You're three streets away, and your phone is buzzing with the Association's alert.",
		when = { form = "hunter_" .. l, flags = { "licensed" }, minAge = 16, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Go in at the Break", hint = "Its keeper is the biggest thing that came out. Down it and the Break is over.",
				go = true, halls = { "break_" .. l }, battle = "ws_break_" .. l, stageName = "The Break's monsters",
				clash = C.monster(r, 0.95, "The Break's keeper"),
				win = { money = C.share(r, 0.6), setFlags = { "ws_cat_break_held" }, chronicle = "ws_break_held", loot = { rank = r, chance = 0.6 }, schedule = { event = "ws_cat_rebuild", inYears = 1 }, log = "The keeper went down in the middle of the high street. People came out of the shops and clapped." },
				lose = { vitality = C.HURT(r, 0.7), schedule = { event = "ws_cat_rebuild", inYears = 1 }, log = "It put you through a shop window. The strike team finished it.", cause = "Killed in a Dungeon Break in {district}" },
				fled = { schedule = { event = "ws_cat_rebuild", inYears = 1 }, log = "You pulled back to the corner and kept people away from it until the strike team came." } },
			{ label = "Get people out", hint = "Shops, flats, a bus that stopped in the middle of it all.",
				clash = C.check("agility", r, r * 3, "the street coming down"),
				win = { charisma = 2, money = C.share(r, 0.2), setFlags = { "ws_cat_break_held" }, schedule = { event = "ws_cat_rebuild", inYears = 1 }, remember = { k = "saved", what = "someone from the dentist's waiting room", where = "the high street" }, log = "A whole bus, two shops and a dentist's waiting room. All out, all safe." },
				lose = { vitality = C.HURT(r, 0.45), schedule = { event = "ws_cat_rebuild", inYears = 1 }, log = "A wall came down between you and the last of them. Others got them out.", cause = "Killed in a Dungeon Break in {district}" } },
			{ label = "Wait for the Association", result = { schedule = { event = "ws_cat_rebuild", inYears = 1 }, log = "The strike team came in forty minutes. It was a long forty minutes." } },
		},
	})
	for _, f in FAR do
		local id = f[1]
		table.insert(events, {
			id = "ws_far_" .. id .. "_" .. l, title = "A Call from Abroad: " .. f[2] .. "{nc}", weight = 0, once = true, takesSlot = true,
			tags = { "danger", "gate" }, art = "hunter_office",
			text = "The Association's phone rings at night. " .. f[3] .. " They have asked the world for Hunters, and your name is on the list.",
			when = { form = "hunter_" .. l, flags = { "licensed" }, minAge = 18, notFlags = NOT },
			choices = {
				{ label = "Fly out with the national team", hint = "A walked Gate a long way from home. The pay is big, and they won't forget who came.",
					go = true, halls = { "halls_" .. l }, battle = "ws_far_" .. id .. "_" .. l, stageName = f[4], story = "ws_far_" .. id,
					clash = C.monster(r, 1.05, f[2]),
					win = { money = C.share(r, 1.3), setFlags = { "ws_far_" .. id .. "_won", "ws_abroad" }, addTrait = "relic_ws_far_medal", loot = { rank = r, chance = 1, minStars = 2, shinyBoost = 6 }, chronicle = "ws_abroad_hero", schedule = { event = "ws_far_" .. id .. "_thanks", inYears = 2 }, log = f[8] .. " Their president shook your hand on the airport steps." },
					lose = { vitality = C.HURT(r, 0.8), setFlags = { "ws_far_" .. id .. "_went" }, log = "It went badly. The local Hunters carried you to their hospital, and their nurses sang to you.", cause = "Killed abroad, answering a call to " .. string.lower(f[2]) },
					fled = { setFlags = { "ws_far_" .. id .. "_went" }, log = "You got your team out when it turned. The local teams finished it with what you'd learned." } },
				{ label = f[6], hint = f[7],
					clash = C.check(f[5], r, r * 3, f[2]),
					win = { money = C.share(r, 0.4), charisma = 2, setFlags = { "ws_far_" .. id .. "_helped", "ws_abroad" }, schedule = { event = "ws_far_" .. id .. "_thanks", inYears = 2 }, log = f[8] .. " Some of them are alive because you came." },
					lose = { vitality = C.HURT(r, 0.45), setFlags = { "ws_far_" .. id .. "_went" }, log = "It was too much, too far from home. You did what you could.", cause = "Killed abroad, answering a call to " .. string.lower(f[2]) } },
				{ label = "Send money from home", result = { money = { -math.max(2, C.share(r, 0.15)[2]), -math.max(1, C.share(r, 0.15)[1]) }, charisma = 1, setFlags = { "ws_far_" .. id .. "_sent" }, log = "You couldn't go. You sent what you could, and watched the news every night." } },
				{ label = "Not this time", result = { log = "Someone else went. You hope they came home." } },
			},
		})
	end
end

-- a letter from the country you helped
for _, f in FAR do
	local id = f[1]
	table.insert(events, {
		id = "ws_far_" .. id .. "_thanks", title = "A Letter from Abroad{nc}", weight = 0, once = true, tags = { "people" }, art = "home",
		text = "A thick envelope with foreign stamps. Inside: a photo of " .. string.lower(f[2]) .. " as it is now, people smiling in the street, and a letter. \"You came when you didn't have to,\" it says. \"Our door is always open to you.\"",
		when = { minAge = 18 },
		choices = {
			{ label = "Visit them", result = { money = { -3, -1 }, charisma = 3, sanity = 6, log = "They held a dinner for you in the town square. A child gave you a drawing of yourself with a sword twice your size." } },
			{ label = "Write back", result = { intelligence = 1, sanity = 3, log = "You wrote six pages. You still write, every year." } },
		},
	})
end

return events
