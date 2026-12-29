--[[
	THE WORLD'S STORY: THE WHOLE SERVER'S CARDS, AND THE WORLD'S YEARS (BitLeveling, ORIGINAL GAME
	CONTENT).

	ws_we_*   the opening card of each of the server's world events (WorldServer.luau): when one
	          starts, every playing life on the server gets it at once (server/WorldEvents).
	          Weight 0: they come only with their world event. While it runs, the cards that wait
	          on it (when.worldEvent) can come up too.
	ws_chr_*  another player on the server did something big (pack.chronicle): your life hears
	          of it. {actor} is their name.
	ws_yr_*   the world's own years: things that happen to everyone in a city of Gates (a
	          market crash in cores, a heatwave of mana, an election, a new law, a strike).

	Nothing here is a canon person, guild or event.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local HUNTERS = K.HUNTERS
local GATES = { "world_rewritten" }

local events = {
	-- ══ THE SERVER'S WORLD EVENTS ═══════════════════════════════════════════════
	{
		id = "ws_we_surge", title = "Gate Surge", weight = 0, tags = { "danger", "gate" }, art = "gate_street",
		text = "Every phone in the city buzzes at once. GATE SURGE. The readers are counting new Gates faster than anyone can read them. Everyone on the server is getting the same alert.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Grab your gear and go", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("strength", 3, 9, 4, "the surge"),
				win = { money = { 2, 8 }, strength = 1, log = "You closed two Gates before lunch and a third before dark. Your phone was still buzzing." },
				lose = { vitality = { -14, -6 }, remember = { k = "debt", what = "a rookie", where = "the Gate surge" }, log = "A Gate you didn't see coming put you on the ground. A rookie pulled you out.", cause = "Killed in a Gate surge" } },
			{ label = "Get people off the street", clash = K.check("charisma", 2, 6, 3, "the panic"),
				win = { charisma = 2, log = "You got a whole bus stop into a bank lobby and kept them calm." },
				lose = { sanity = -3, log = "Nobody listened. Everyone ran a different way. It worked out, mostly." } },
			{ label = "Stay inside", result = { log = "You watched the readers' numbers climb on the TV, and didn't open the curtains." } },
		},
	},
	{
		id = "ws_we_mana_rain", title = "Mana Rain", weight = 0, tags = { "strange", "gate" }, art = "hunter_street",
		text = "It's raining crystals. A Gate burst somewhere far above the clouds, and mana crystals the size of peas are rattling off every roof. People are out with buckets.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Fill a bucket", clash = K.check("luck", 2, 5, 3, "the crowd with buckets"),
				win = { money = { 1, 4 }, luck = 1, log = "A whole bucket. The broker on the corner paid cash." },
				lose = { log = "Everyone else had bigger buckets. You got a pocketful." , money = { 0, 1 } } },
			{ label = "Watch it fall", result = { willpower = 1, sanity = 3, log = "It looked like the sky was full of tiny stars, all falling at once. You'll never forget it." } },
		},
	},
	{
		id = "ws_we_red_night", title = "Red Night", weight = 0, tags = { "danger", "gate" }, art = "red_gate",
		text = "The sky over one block has turned red. A Red Gate: the kind that closes behind you. The Association is calling for teams, and nobody goes in alone.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Join a team for the Red Gate", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("willpower", 3, 10, 4, "the Red Gate"),
				win = { money = { 4, 14 }, willpower = 2, log = "In and out, with everyone. The red went out of the sky behind you." },
				lose = { vitality = { -20, -8 }, log = "It was cold in there, and long. You came out on a stretcher, but you came out.", cause = "Lost in a Red Gate" } },
			{ label = "Keep the street clear", result = { charisma = 1, log = "You stood at the tape with the police all night and kept the crowd back." } },
			{ label = "Close the curtains", result = { log = "You could see the red glow through them anyway." } },
		},
	},
	{
		id = "ws_we_colossus", title = "The Colossus Walks", weight = 0, tags = { "danger", "gate" }, art = "hunter_riverside",
		text = "Something as tall as an office block came out of a Gate by the river, and it's walking into town. Every Hunter on the server is being called to the plaza.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Answer the call", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("strength", 3, 11, 4, "the colossus"),
				win = { money = { 5, 20 }, strength = 2, log = "It went down in the plaza with a sound like a building falling. Everyone who was there cheered at once." },
				lose = { vitality = { -24, -10 }, log = "One step of it threw you across the square. The healers had you up by evening.", cause = "Killed by the colossus" } },
			{ label = "Help clear the river roads", clash = K.check("vitality", 2, 6, 3, "the traffic"),
				win = { vitality = 1, charisma = 1, log = "You waved cars out of its path for four hours." },
				lose = { sanity = -2, log = "The roads jammed anyway. You helped where you could." } },
			{ label = "Watch from a rooftop", result = { sanity = 2, log = "From the roof you could see the Hunters around its feet like sparks. You held your breath the whole time." } },
		},
	},
	{
		id = "ws_we_great_break", title = "The Great Break", weight = 0, tags = { "danger", "gate" }, art = "gate_street",
		text = "A Gate nobody closed in time has broken. Monsters are in the streets, cars are on their roofs, and the road is cracking open. Everyone on the server hears the sirens.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Run towards it", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("strength", 3, 10, 4, "the Break"),
				win = { money = { 3, 12 }, strength = 1, setFlags = { "ws_cat_break_held" }, chronicle = "ws_break_held", log = "You held the corner until the strike team came. Nobody got past you." },
				lose = { vitality = { -20, -8 }, log = "Too many of them. You held as long as you could.", cause = "Killed in the Great Break" } },
			{ label = "Get the shop next door to the shelter", clash = K.check("agility", 2, 6, 3, "the street"),
				win = { charisma = 2, log = "Six people, a dog and a bag of bread made it to the shelter with you." },
				lose = { vitality = { -8, -3 }, log = "You tripped on the cracked road. Someone else got the dog.", cause = "Killed in the Great Break" } },
			{ label = "Hide and wait", result = { sanity = -3, log = "You sat in the dark and counted the sirens." } },
		},
	},
	{
		id = "ws_we_festival", title = "The Hunters' Festival", weight = 0, tags = { "people" }, art = "hunter_plaza",
		text = "Stalls, music and fireworks in every square. Hunters are signing autographs, and children are running about in paper masks of their heroes. The whole server is out tonight.",
		choices = {
			{ label = "Eat everything", result = { vitality = 1, sanity = 4, money = { -1, 0 }, log = "Fish cakes, sweet bread, grilled corn, and something on a stick nobody could name." } },
			{ label = "Try the strength game", clash = K.check("strength", 2, 5, 3, "the bell at the top"),
				win = { strength = 1, charisma = 1, log = "DING. The whole crowd clapped." },
				lose = { log = "The bell didn't move. The man running it laughed kindly." } },
			{ label = "Dance in the square", result = { charisma = 2, sanity = 3, log = "You danced with strangers until your feet hurt." } },
		},
	},
	{
		id = "ws_we_blackout", title = "The Mana Blackout", weight = 0, tags = { "strange", "gate" }, art = "night",
		text = "A mana storm has knocked out the power. No lights, no phones, no Gate readers. The whole city is dark, and every player on the server is in the same dark.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Walk the dark streets on patrol", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("willpower", 3, 9, 4, "the dark"),
				win = { willpower = 2, money = { 1, 5 }, log = "You found a little Gate in a car park by feel, and closed it before it grew." },
				lose = { vitality = { -12, -5 }, log = "Something in the dark found you first.", cause = "Killed in the blackout" } },
			{ label = "Light candles for the neighbours", result = { charisma = 2, log = "You went door to door with a box of candles. The old lady upstairs gave you tea." } },
			{ label = "Sleep through it", result = { vitality = 2, log = "Best sleep in years." } },
		},
	},
	{
		id = "ws_we_patrol", title = "Open Day", weight = 0, tags = { "people" }, art = "hunter_plaza",
		text = "The Association has opened its doors for the day. Free reader tests, rookie talks, and walks with the patrols for anyone who wants one.",
		when = { notFlags = GATES },
		choices = {
			{ label = "Take a free reader test", result = { intelligence = 1, log = "The reader blinked and beeped. \"Nothing yet,\" said the tester. \"Come back next year. Everyone does.\"" } },
			{ label = "Walk with a patrol", result = { agility = 1, willpower = 1, log = "The patrol Hunter let you hold the reader for a whole street." } },
			{ label = "Teach a rookie talk", requires = { form = HUNTERS, flags = { "licensed" }, minAge = 20 }, result = { charisma = 3, log = "Thirty kids, all hands up at once. You answered every question." } },
		},
	},

	-- ══ SOMEONE ON THE SERVER DID SOMETHING BIG (pack.chronicle) ══════════════════
	{
		id = "ws_chr_isle", title = "A Name on the News", weight = 4, once = true, tags = { "people" }, art = "home",
		text = "The news is showing a picture of {actor}, a Hunter who was in the hive the day Saltwind Island was freed. Everyone at the bus stop is talking about it.",
		when = { chronicle = "ws_isle_freed", minAge = 8 },
		choices = {
			{ label = "Cut out the picture", result = { willpower = 1, log = "You stuck it on your wall. Someday, maybe, it will be you." } },
			{ label = "Shrug", result = { log = "Good for them. You had a bus to catch." } },
		},
	},
	{
		id = "ws_chr_crown", title = "One of the Old Crowns Fell", weight = 4, once = true, tags = { "people" }, art = "hunter_plaza",
		text = "A Hunter called {actor} brought down one of the Old Crowns. People are putting flowers outside the Association building with notes that say THANK YOU.",
		when = { chronicle = "ws_crown_fell", minAge = 8 },
		choices = {
			{ label = "Leave some flowers", result = { charisma = 1, sanity = 2, money = { -1, 0 }, log = "Yellow ones. You wrote your own note." } },
			{ label = "Train harder", requires = { form = HUNTERS }, result = { strength = 1, willpower = 1, log = "If {actor} could do it, so can you." } },
		},
	},
	{
		id = "ws_chr_abroad", title = "Thanks from Abroad", weight = 4, once = true, tags = { "people" }, art = "home",
		text = "A country far away is cheering for {actor}, a Hunter from here who flew out to help in their disaster. Their flag is up on the town hall next to ours.",
		when = { chronicle = "ws_abroad_hero", minAge = 8 },
		choices = {
			{ label = "Feel proud", result = { sanity = 3, log = "One of ours. You told everyone at dinner." } },
			{ label = "Look up the country", result = { intelligence = 1, log = "You read about it until late. You want to go there one day." } },
		},
	},
	{
		id = "ws_chr_break", title = "The One Who Held the Street", weight = 4, once = true, tags = { "people" }, art = "street",
		text = "When the Gate broke, {actor} held the street in {actorDistrict} until the strike team came. A shopkeeper has put their photo in her window.",
		when = { chronicle = "ws_break_held", minAge = 8 },
		choices = {
			{ label = "Go and see the window", result = { charisma = 1, log = "There was a little crowd. Someone had drawn a gold star on the glass." } },
			{ label = "Hope they're all right", result = { sanity = 1, log = "Holding a street sounds like it hurts." } },
		},
	},
	{
		id = "ws_chr_rogue", title = "The Grey Wind, Faced", weight = 4, once = true, tags = { "people" }, art = "hunter_plaza",
		text = "The news says a Hunter called {actor} faced the rogue Hunter people call the Grey Wind, and lived. The Association is finally saying the name out loud.",
		when = { chronicle = "ws_rogue_stopped", minAge = 10 },
		choices = {
			{ label = "Sleep a bit easier", result = { sanity = 3, log = "Everyone in the city slept a bit easier tonight." } },
			{ label = "Ask who the Grey Wind was", result = { intelligence = 1, log = "Nobody really knows. That's the scary part." } },
		},
	},
	{
		id = "ws_chr_guild", title = "A Guild War, Won", weight = 3, once = true, tags = { "people" }, art = "hunter_office",
		text = "A guild war in the city is over, and {actor}'s guild won it. The guilds are all being very polite to each other this week.",
		when = { chronicle = "ws_guild_war", minAge = 12 },
		choices = {
			{ label = "Read every article", result = { intelligence = 1, log = "Guild politics is like a soap opera with swords." } },
			{ label = "Ignore it", result = { log = "Guild business is guild business." } },
		},
	},

	-- ══ THE WORLD'S YEARS ════════════════════════════════════════════════════════
	{
		id = "ws_yr_core_crash", title = "The Core Crash", weight = 3, once = true, tags = { "people" }, art = "hunter_market",
		text = "The price of monster cores has fallen off a cliff. A new mine of mana crystals opened abroad, and the brokers are panicking. Hunters are counting their savings.",
		when = { minAge = 16, notFlags = GATES, minYear = 4 },
		choices = {
			{ label = "Buy cores while they're cheap", clash = K.check("intelligence", 2, 6, 3, "the market"),
				win = { money = { 3, 10 }, log = "The price came back up in a year. You sold at the top." },
				lose = { money = { -4, -1 }, log = "The price kept falling. You learned a lesson about markets." } },
			{ label = "Keep your money in the bank", result = { log = "Boring. Safe." } },
		},
	},
	{
		id = "ws_yr_heatwave", title = "The Mana Heatwave", weight = 3, once = true, tags = { "strange" }, art = "street",
		text = "A hot summer, and the air shimmers blue at noon. The doctors call it mana heat. Everyone is tired and grumpy, and the ice cream shops are sold out.",
		when = { minAge = 6, notFlags = GATES, minYear = 2 },
		choices = {
			{ label = "Stay in the shade", result = { vitality = 1, log = "You read under a tree all summer." } },
			{ label = "Swim every day", result = { agility = 1, vitality = 1, log = "The river was packed, and cold, and perfect." } },
			{ label = "Sell cold drinks", clash = K.check("charisma", 1, 4, 3, "the hot crowd"),
				win = { money = { 1, 3 }, log = "You made more in a week than in a month." },
				lose = { log = "Three other kids had the same idea." } },
		},
	},
	{
		id = "ws_yr_election", title = "The Gate Election", weight = 3, once = true, tags = { "people" }, art = "hunter_plaza",
		text = "Election year. One side wants Hunters paid by the city. The other wants guilds to run the Gates themselves. Every wall in town has a poster on it.",
		when = { minAge = 18, notFlags = GATES, minYear = 5 },
		choices = {
			{ label = "Vote for the city side", result = { intelligence = 1, log = "You voted early, before work." } },
			{ label = "Vote for the guild side", result = { charisma = 1, log = "You voted, and argued about it at dinner." } },
			{ label = "Hand out leaflets", clash = K.check("charisma", 2, 6, 3, "the voters"),
				win = { charisma = 2, log = "Your side won your street by eleven votes. You feel those eleven are yours." },
				lose = { sanity = -2, log = "Your side lost. You'll try again in four years." } },
		},
	},
	{
		id = "ws_yr_law", title = "The New Hunter Law", weight = 2, once = true, tags = { "people" }, art = "hunter_office",
		text = "Parliament is voting on a new law: every Gate must be reported within the hour, or the guild that found it pays. The guilds hate it. The families near Gates love it.",
		when = { minAge = 18, notFlags = GATES, minYear = 6 },
		choices = {
			{ label = "Speak for the law", clash = K.check("charisma", 2, 7, 3, "the committee"),
				win = { setFlags = { "ws_law_passed" }, charisma = 2, log = "It passed. A mother from a Gate street hugged you on the steps." },
				lose = { setFlags = { "ws_law_failed" }, log = "It failed by a few votes. The guilds sent flowers to the committee." } },
			{ label = "Speak against it", requires = { form = HUNTERS }, result = { setFlags = { "ws_law_failed" }, log = "Hunters can't be at every Gate in an hour. You said so. They listened." } },
			{ label = "Stay out of it", result = { log = "You read about it later." } },
		},
	},
	{
		id = "ws_yr_strike", title = "The Porters' Strike", weight = 3, once = true, tags = { "people" }, art = "hunter_site",
		text = "The porters who carry Hunters' gear and loot out of Gates have gone on strike. No porters, no loot. The guilds are furious. The porters want helmets and fair pay.",
		when = { minAge = 14, notFlags = GATES, minYear = 4 },
		choices = {
			{ label = "Bring the strikers food", result = { charisma = 2, money = { -1, 0 }, log = "Soup and bread for forty. They cheered when you came round the corner." } },
			{ label = "Carry your own loot", requires = { form = HUNTERS, flags = { "licensed" } }, result = { strength = 2, log = "Your back will never forgive you." } },
			{ label = "Stay out of it", result = { log = "They got the helmets in the end." } },
		},
	},
	{
		id = "ws_yr_meteor", title = "The Falling Star", weight = 2, once = true, tags = { "strange" }, art = "night",
		text = "A light falls out of the sky and lands in the hills outside the city. It isn't a meteor. It's a Gate, closed and glowing, the size of a car, lying on its side in a field.",
		when = { minAge = 8, notFlags = GATES, minYear = 3 },
		choices = {
			{ label = "Go and look", clash = K.check("luck", 2, 5, 3, "the crowd of sightseers"),
				win = { luck = 1, intelligence = 1, log = "You got close enough to feel it hum before the police moved everyone back." },
				lose = { log = "The road was blocked a mile out. You saw the glow over the trees." } },
			{ label = "Read the theories", result = { intelligence = 2, log = "Some say it's a door. Some say it's an egg. Nobody knows." } },
		},
	},
	{
		id = "ws_yr_gate_tourism", title = "Gate Tours", weight = 2, once = true, tags = { "people" }, art = "gate_cave",
		text = "A company is selling tours of cleared Gates: helmets, a guide, a photo at the boss room. The tickets sell out in an hour.",
		when = { minAge = 10, notFlags = GATES, minYear = 6 },
		choices = {
			{ label = "Buy a ticket", result = { money = { -1, 0 }, sanity = 3, log = "The boss room was smaller than on TV. You took the photo anyway." } },
			{ label = "Be a guide", requires = { form = HUNTERS, flags = { "licensed" } }, result = { money = { 1, 3 }, charisma = 1, log = "\"And here is where the goblin chief stood,\" you said, forty times a day." } },
			{ label = "Think it's silly", result = { log = "People will pay for anything." } },
		},
	},
	{
		id = "ws_yr_twin_gates", title = "The Twin Gates", weight = 2, once = true, tags = { "strange", "gate" }, art = "gate_street",
		text = "Two Gates opened at the same moment on opposite sides of the city, exactly the same size and colour. When one was closed, the other closed too. The readers can't explain it.",
		when = { minAge = 10, notFlags = GATES, minYear = 3 },
		choices = {
			{ label = "Ask a Hunter about it", result = { intelligence = 1, log = "\"Gates do weird things,\" they said. \"That's the whole job.\"" } },
			{ label = "Forget about it", result = { log = "The city moved on by the weekend." } },
		},
	},
	{
		id = "ws_yr_memorial", title = "The Memorial Wall", weight = 2, once = true, tags = { "people" }, art = "hunter_plaza",
		text = "The city has built a wall for every Hunter and porter who didn't come back from a Gate. It is very long. People leave flowers at the bottom of it every day.",
		when = { minAge = 10, notFlags = GATES, minYear = 5 },
		choices = {
			{ label = "Read the names", result = { willpower = 2, sanity = -1, log = "You read for an hour, and hadn't reached the end." } },
			{ label = "Leave flowers", result = { charisma = 1, sanity = 1, money = { -1, 0 }, log = "White ones, at the bottom, with all the others." } },
		},
	},
}

return events
