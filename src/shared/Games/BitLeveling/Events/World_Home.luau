--[[
	THE WORLD: HOME (ORIGINAL GAME CONTENT). Households, neighbours, family and growing up
	under the Gates: the shelter cupboard, the building chat, the plan everyone agrees on, the
	grandparent who remembers the sky with nothing in it. Several are the first of a pair: a card
	now leaves a mark (wl_*), and years later something comes of it (Events/World_Echoes.luau).

	Built with Events/Npc_Kit.luau's Kit.world. Children are never in danger here.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check

return K.worlds({
	{
		id = "wl_hm_shelter_keeper", title = "The Basement Shelter", weight = 3, once = true, tags = { "people" },
		when = { minAge = 9, minYear = 2 },
		text = "Mrs Byeon from the ground floor keeps your building's basement shelter. Once a month she goes down with a clipboard and checks every tin, every water bottle and every torch battery, and writes the date on the wall in marker. Today she's struggling with a crate of water on the stairs.",
		codex = "lx_life_drills",
		choices = {
			{ label = "Carry it down for her", result = { strength = 1, charisma = 1, sanity = 2, setFlags = { "wl_shelter_helper" }, log = "You carried it down, and the next one, and then she showed you the whole shelter like a museum: the blankets, the spare glasses, a box of crayons 'for the little ones'. You've helped every month since." } },
			{ label = "Ask why she does it", result = { intelligence = 1, log = "'Because the first time,' she said, 'there was nothing down here but a bicycle and a spider. Never again.'" } },
			{ label = "Hold the door", result = { sanity = 1, log = "She thanked you as if you'd carried it. Then she wrote your name on the clipboard under HELPERS, which you hadn't known was a list." } },
		},
	},
	{
		id = "wl_hm_group_chat", title = "The Building Chat", weight = 3, once = true, tags = { "people" },
		when = { minAge = 13, minYear = 2 },
		text = {
			"Eleven o'clock at night, and the building's group chat explodes: someone on the eighth floor has posted a blurry photograph of a white van with a boom arm outside the gate, and the words IS THAT A MEASUREMENT VAN??? Forty messages in two minutes. Somebody is already packing.",
			"Midnight, and the building's group chat lights up: someone on the sixth floor has spotted a white van with a long arm on its roof idling by the bins. THAT'S A MEASUREMENT VAN. Thirty messages in a minute, a voice note of an engine, a poll, and somebody's grandmother asking how to turn the sound off.",
		},
		codex = "lx_life_neighbours",
		choices = {
			{ label = "Go down and look", result = { charisma = 1, sanity = 1, log = "It was a satellite dish installer, very lost. You posted a photograph of him holding up his company card and a thumbs-up. The chat went quiet, then sent a hundred laughing faces." } },
			{ label = "Post the Association's live map", result = { intelligence = 1, log = "No Gates within four kilometres. The chat calmed down. Someone asked you to be admin. You said no. You are now admin." } },
			{ label = "Mute it and sleep", result = { sanity = 2, log = "You woke up to two hundred messages, a blurry photograph of a satellite installer, and a poll about whether to buy the building a siren of its own." } },
		},
	},
	{
		id = "wl_hm_crystal_lamp", title = "The Crystal Lamp", weight = 3, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 14, minYear = 3 },
		text = "Your family buys a crystal lamp for the living room: a little glass globe with a mana crystal inside that glows a soft blue all night and never needs plugging in. The salesman swore it flickers when a Gate opens nearby. Everybody knows that's nonsense. Everybody watches it anyway.",
		choices = {
			{ label = "Keep watch on it every night", result = { sanity = 2, willpower = 1, setFlags = { "wl_crystal_lamp" }, log = "You fell asleep watching it most nights. It never flickered once, which you decided meant it was working." } },
			{ label = "Take it apart to see how it works", clash = chk("intelligence", 1, 4, 2, "A lamp that doesn't come apart"),
				win = { intelligence = 2, setFlags = { "wl_crystal_lamp" }, log = "You got it apart and back together without anyone knowing, and found the crystal had a serial number. Somebody, somewhere, had dug it out of a Gate by hand." },
				lose = { sanity = -1, log = "It came apart. It did not go back together. The globe sat on a shelf, dark, for a long time, and nobody said anything, which was worse." } },
		},
	},
	{
		id = "wl_hm_before_story", title = "What It Was Like Before", weight = 4, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 13, minYear = 4 },
		text = {
			"Your grandmother is peeling apples and telling you what the world was like before the Gates: you could go to the mountains without checking a map, nobody knew what a siren meant, and the news on television was mostly about politicians and the weather.",
			"Your grandfather is telling you about the world before, on the bus: no tape, no vans, no Hunters on the advertisements. 'The sky,' he says, 'was just the sky. Imagine that.'",
		},
		codex = "lx_history_first_year",
		choices = {
			{ label = "Ask whether it was better", result = { intelligence = 1, sanity = 1, log = "They thought about it for a long time. 'Quieter,' they said. 'Not better. People were just as frightened. They were frightened of different things.'" } },
			{ label = "Say you can't imagine it", result = { charisma = 1, log = "'No,' they said, and laughed. 'I don't suppose you can.' Then, quietly, 'Good.'" } },
			{ label = "Ask what they were frightened of", result = { willpower = 1, log = "'Exams,' they said. 'Money. Being alone.' They handed you an apple slice. 'Same as now, really. Plus the monsters.'" } },
		},
	},
	{
		id = "wl_hm_pushups", title = "The Push-Up Chart", weight = 4, once = true, tags = { "people" },
		when = { minAge = 8, maxAge = 14, minYear = 2, flags = { "dreams_hunter" }, hasRelation = "mother" },
		text = "{mother} has found the chart taped inside your wardrobe door: four hundred and twelve days of push-ups, sit-ups and 'mana practice' (sitting very still and concentrating), each day ticked in pencil. She's standing in your room holding it when you come home.",
		choices = {
			{ label = "Tell her you're going to be a Hunter", result = { willpower = 2, sanity = 1, setFlags = { "wl_chart_kept" }, log = "She didn't argue. She sat on the bed and read the whole chart. Then she taped it back up, straighter than you'd had it, and went to make dinner." } },
			{ label = "Say it's just for fun", result = { charisma = 1, log = "'Of course,' she said. She taped it back exactly where it had been. You both knew." } },
		},
	},
	{
		id = "wl_hm_safe_plan", title = "The Laminated Plan", weight = 4, once = true, tags = { "people" },
		when = { minAge = 8, maxAge = 15, minYear = 2, flags = { "dreams_safe" } },
		text = "You've made the household an evacuation plan: three routes to the shelter, a meeting point for if you're separated, a list of what to grab, and a chart of who calls whom. You've laminated it at school. It is on the fridge. Everyone in the family is very, very proud and slightly afraid of you.",
		codex = "lx_life_households",
		choices = {
			{ label = "Run a family drill", clash = chk("charisma", 1, 4, 2, "A family who would rather watch television"),
				win = { charisma = 2, willpower = 1, setFlags = { "wl_family_plan" }, log = "Everyone reached the meeting point in under six minutes. Your father was last, carrying the rice cooker, which was not on the list. You added it." },
				lose = { sanity = -1, setFlags = { "wl_family_plan" }, log = "Nobody did the drill. But the plan stayed on the fridge, and you noticed your father reading it while the kettle boiled, every morning." } },
			{ label = "Just leave it on the fridge", result = { intelligence = 1, setFlags = { "wl_family_plan" }, log = "It stayed on the fridge for years, slowly fading in the sun. Everybody in the house could recite it." } },
		},
	},
	{
		id = "wl_hm_premium", title = "The Premium Letter", weight = 3, once = true, tags = { "people" },
		when = { minAge = 25, minYear = 4, flags = { "gate_insured" } },
		text = "A letter from your insurer: your Gate premium is going up forty percent, 'reflecting increased mana activity in your area'. Enclosed is a leaflet with a cartoon Gate on it, smiling, and a list of the things the policy no longer covers. The list is longer than the letter.",
		codex = "lx_gates_insurance",
		choices = {
			{ label = "Pay it", result = { money = -2, sanity = 1, log = "You paid. The cartoon Gate on the leaflet smiled at you from the recycling for a week." } },
			{ label = "Appeal it", clash = chk("intelligence", 2, 5, 3, "An insurer's appeals department"),
				win = { intelligence = 2, money = 1, log = "You found that the 'increased activity' figure was for a district two over from yours. They backed down in writing, and sent the same leaflet again." },
				lose = { money = -2, sanity = -1, log = "The appeal took four months and changed nothing but your opinion of insurers." } },
			{ label = "Cancel the policy", result = { money = 1, clearFlags = { "gate_insured" }, log = "You cancelled. It felt like taking off a seatbelt. You drove slightly more carefully for a year." } },
		},
	},
	{
		id = "wl_hm_window", title = "The View from the Window", weight = 2, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 3 },
		text = "Your bedroom window looks straight down at the corner where a Gate opened last year. It was cleared in an hour; nobody was hurt; the corner is just a corner now. But every night before you sleep you find yourself checking it, the way you check a locked door.",
		choices = {
			{ label = "Move the bed", result = { sanity = 3, log = "You moved the bed to the other wall. You still check the corner every night, but now you have to get up to do it, so mostly you don't." } },
			{ label = "Keep checking", result = { willpower = 1, sanity = -1, log = "You kept checking. One night, years later, you realised you'd stopped. You couldn't remember when." } },
			{ label = "Put a plant on the windowsill", result = { sanity = 2, log = "You put a plant there, so that when you looked out you'd see something growing first. It's still alive. So, you'd like to say, are you." } },
		},
	},
	{
		id = "wl_hm_measure_sibling", title = "Your Sibling's Measurement Day", weight = 3, once = true, tags = { "people" },
		when = { minAge = 10, maxAge = 18, minYear = 2, hasRelation = "sibling" },
		text = "It's {sibling}'s turn at the school's measurement day. The whole household pretends it's a normal morning. Nobody says anything at breakfast. {sibling} eats three bowls of rice, 'for mana', and is out of the door before anyone can wish them luck.",
		codex = "lx_life_school",
		choices = {
			{ label = "Wait at the school gate", result = { charisma = 1, sanity = 1, log = "The device read nothing, as it does for nearly everyone. {sibling} came out shrugging, and then saw you, and stopped pretending not to mind, and you went for ice cream." } },
			{ label = "Text them good luck", result = { sanity = 1, log = "Nothing, they texted back at lunchtime. Then: good. Then, an hour later: kind of good." } },
		},
	},
	{
		id = "wl_hm_family_plan_adult", title = "The Household Plan", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 2, notFlags = { "wl_family_plan" } },
		text = "After the third siren in a month, your household finally sits down at the kitchen table and makes a plan: who calls whom, where you meet if the phones are down, what you grab, who goes for the neighbour on the fourth floor who can't manage the stairs.",
		codex = "lx_life_households",
		choices = {
			{ label = "Write it down and put it on the door", result = { intelligence = 1, sanity = 2, setFlags = { "wl_family_plan" }, log = "The meeting point was the bakery on the corner, because everyone knew it and nobody could get it wrong. The baker found out and gave you all a loaf." } },
			{ label = "Agree it out loud and leave it at that", result = { charisma = 1, setFlags = { "wl_family_plan" }, log = "Nobody wrote it down. Everybody remembered it anyway, word for word, for years." } },
		},
	},
	{
		id = "wl_hm_boots_upstairs", title = "Boots on the Stairs", weight = 3, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 3 },
		text = "The neighbour upstairs is a D-rank Hunter. You know because at four in the morning, two or three times a week, you hear armoured boots on the stairs, very slowly, the steps of somebody too tired to lift their feet, and then a door, and then nothing.",
		choices = {
			{ label = "Leave soup outside their door", result = { charisma = 1, sanity = 2, log = "The flask was back on your doormat the next evening, washed, with a mana crystal chip inside it and a note: THANK YOU. IT WAS A BAD ONE." } },
			{ label = "Say hello on the stairs one morning", result = { charisma = 1, log = "She was younger than you'd thought, and politer, and very embarrassed about the boots. 'I take them off at the door now,' she said. She didn't. You didn't mind." } },
			{ label = "Count the nights", result = { intelligence = 1, sanity = -1, log = "Thirty-one in the first two months. Then a fortnight of silence that you worried about more than you'd expected. Then the boots again, and you slept." } },
		},
	},
	{
		id = "wl_hm_shelter_floor", title = "Moving Day", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, maxAge = 55, minYear = 3 },
		text = "You're looking at a new place to live. The estate agent skims over the kitchen, the bathroom and the view, and spends ten minutes on the building's 'premium shelter floor': reinforced concrete, two staircases, an Association-certified door. 'People ask about the shelter now,' she says, 'before they ask about the schools.'",
		choices = {
			{ label = "Ask about the schools", result = { charisma = 1, log = "She blinked, and then laughed properly for the first time, and told you about the schools, and you took the flat because of the laugh." } },
			{ label = "Ask to see the shelter", result = { intelligence = 1, sanity = 2, log = "The door was real. The certificate was real. Somebody had painted a mural of a beach on the shelter wall. You took the flat because of the beach." } },
			{ label = "Ask what the last tenants left behind", result = { willpower = 1, log = "'A crate of water and a note saying SORRY ABOUT THE PIPES,' she said. That was honest enough for you." } },
		},
	},
	{
		id = "wl_hm_heating_out", title = "The Crystal Cut", weight = 2, once = true, tags = { "people" },
		when = { minAge = 6, minYear = 5 },
		text = "In the coldest week of the winter the building's crystal heating fails: a supply raid in the mountains had to turn back, and the whole district's ration of heating crystals is two weeks late. Everyone in the block ends up in the lobby, wrapped in blankets, around a single camping stove.",
		codex = "lx_life_energy",
		choices = {
			{ label = "Bring down every blanket you own", result = { charisma = 1, sanity = 3, log = "By midnight the lobby was a nest of blankets and children and somebody's guitar, and it was the warmest you'd been in days." } },
			{ label = "Cook for everyone on the stove", result = { charisma = 2, log = "You made rice porridge in a pot the size of a bucket, and fed thirty-one people, and the man from 9B, who had never spoken to anyone, did the washing up." } },
			{ label = "Stay upstairs in your coat", result = { willpower = 1, vitality = -1, log = "You stayed upstairs in your coat and gloves and heard them laughing down in the lobby all night. You went down on the second night." } },
		},
	},
	{
		id = "wl_hm_scrapbook", title = "The Scrapbook", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 6, hasRelation = "mother" },
		text = "{mother} brings out a scrapbook you've never seen: every newspaper headline about the Gates since the very first night, cut out, glued in and dated, in her neat handwriting. It's six volumes. She wants to show you something on page one.",
		codex = "lx_history_first_year",
		choices = {
			{ label = "Look at page one with her", result = { sanity = 2, charisma = 1, log = "The very first headline. Beside it, in pencil, she'd written: Kept everyone home today. Made dumplings. They're all asleep. I'm watching the window." } },
			{ label = "Ask why she kept them all", result = { intelligence = 1, sanity = 1, log = "'Because one day somebody will say it wasn't so bad,' she said. 'And I'll have the papers.'" } },
		},
	},
	{
		id = "wl_hm_child_why", title = "Why Do the Gates Come?", weight = 4, once = true, tags = { "people" },
		when = { minAge = 26, maxAge = 38, minYear = 4, hasRelation = "child" },
		text = "{child} is at the kitchen table, very solemn, drawing a Gate with every blue crayon in the box. 'Why do the Gates come?' they ask. 'Where are they from? Do the monsters want to come here or do they have to?'",
		codex = "lx_beyond_rumours",
		choices = {
			{ label = "Tell the truth: nobody knows", result = { intelligence = 1, charisma = 1, log = "'Nobody?' they said. 'Not even the Hunters?' 'Not even them.' They thought about this. 'Then I'll find out,' they said, and went back to the drawing." } },
			{ label = "Tell a kind story", result = { sanity = 2, log = "You told them the monsters were lost, and the Hunters were showing them the way home. They liked that. So, you found, did you." } },
			{ label = "Ask what they think", result = { charisma = 2, log = "'I think the sky gets holes in it,' they said, 'like socks.' You've never heard a better theory, and you've heard a lot." } },
		},
	},
	{
		id = "wl_hm_child_measured", title = "Waiting at the School Gate", weight = 3, once = true, tags = { "people" },
		when = { minAge = 40, maxAge = 52, minYear = 5, hasRelation = "child" },
		text = "It's measurement day at {child}'s school. You've told them it doesn't matter, it reads nothing for nearly everyone, you don't mind either way, and all of it is true. You're standing at the school gate an hour early anyway, with every other parent in the year, nobody saying anything.",
		codex = "lx_life_school",
		choices = {
			{ label = "Talk to the other parents", result = { charisma = 1, sanity = 2, log = "By the end of the hour you knew every family's plan for every result. When the children came out, almost all of them shrugging, the parents cheered as if they'd won something." } },
			{ label = "Wait in silence", result = { willpower = 1, log = "{child} came out and saw your face and laughed at you. 'Nothing,' they said. 'Obviously.' You've never been so relieved about nothing in your life." } },
		},
	},
	{
		id = "wl_hm_birthday_siren", title = "A Birthday in the Basement", weight = 2, once = true, tags = { "people" },
		when = { minAge = 6, minYear = 2 },
		text = {
			"The Gate siren goes off halfway through your birthday dinner at a restaurant. Everybody (forty diners, the waiters, the cook) troops down to the basement in good order, and the owner, without a word, carries your cake down with them, candles still lit.",
			"The Gate siren goes off just as the restaurant's staff come out singing with your birthday cake. Without a word, without even stopping the song, the whole restaurant (diners, waiters, the cook in his apron) files down to the basement, and the cake comes too, candles still lit.",
		},
		choices = {
			{ label = "Blow the candles out in the basement", result = { sanity = 4, charisma = 1, log = "Forty strangers sang to you in a concrete basement under one bulb, very loudly, to drown the siren out. It's the best birthday you've ever had, and you've told the story at every birthday since." } },
			{ label = "Share the cake with everyone", result = { charisma = 2, sanity = 2, log = "It was a small cake. It went round forty people in tiny slivers. The all-clear came as the last piece did." } },
		},
	},
	{
		id = "wl_hm_old_photo", title = "The Last Photograph Before", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 6, maxYear = 40 },
		text = "Clearing out a drawer, you find a photograph from before the Gates: you, younger, squinting, on a hill somewhere, and behind you a plain sky with nothing in it at all. You'd forgotten skies could look like that, so empty that nobody bothered to look at them.",
		choices = {
			{ label = "Frame it", result = { sanity = 3, log = "It's on the wall now. Visitors look at it and say, 'What's special about it?' and you say, 'Nothing,' and they understand eventually." } },
			{ label = "Put it back in the drawer", result = { willpower = 1, log = "You put it back carefully, like something fragile. It is." } },
		},
	},
	{
		id = "wl_hm_dog_hears", title = "The Dog Who Hears Gates", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 8, minYear = 3 },
		text = "Your neighbour's old dog, a deaf mongrel called Duri, has started barking at the north wall of the building three or four minutes before the Gate siren goes. Every time. The Association has sent someone to see. The someone is sitting on your stairs with a stopwatch and a bag of treats.",
		choices = {
			{ label = "Help with the tests", result = { intelligence = 2, sanity = 2, setFlags = { "wl_dog_hears" }, log = "Eleven sirens, eleven barks, average warning three minutes and forty seconds. The technician wrote it all up and nobody ever explained it. Duri got a certificate. It's framed above his bed." } },
			{ label = "Ask Duri's owner how long", result = { charisma = 1, setFlags = { "wl_dog_hears" }, log = "'Since the Gate in the courtyard,' she said. 'He sat on the spot for a week after. Then he started listening.'" } },
			{ label = "Decide it's coincidence", result = { log = "You decided it was coincidence. The next time he barked at the wall you went down to the basement before the siren anyway." } },
		},
	},
	{
		id = "wl_hm_text_out", title = "Text When You're Out", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 14, minYear = 2 },
		text = {
			"There's a break across the city, and the household rule is simple: whoever's out texts the moment they're clear. Everybody has texted. Except one. It's been forty minutes. The phone is face-up on the kitchen table and nobody is looking at it.",
			"Sirens across the river. The family chat fills up with the usual: OK, OK, home, OK. One name hasn't answered. Twenty minutes. Thirty.",
		},
		codex = "lx_life_households",
		result = { sanity = -2, willpower = 1, log = {
			"They'd been in a cinema with their phone off, watching a comedy. They came home laughing and found the whole family in the hall. Nobody let them forget it for a year.",
			"Their battery had died on the bus. They walked in, saw your faces and said, 'Oh no,' and you all laughed for a long time, too long, the way people do.",
			"They'd been helping an old man down the stairs at the station and forgotten. They apologised for a week. You told them never to apologise for that, and meant it, and still made them buy a spare battery.",
		} },
	},
	{
		id = "wl_hm_night_light", title = "The Night Light", weight = 4, once = true, tags = { "people" },
		when = { minAge = 8, minYear = 2, hasCondition = "night_terrors" },
		text = "A Healer at the public clinic, hearing about the dreams, gives you a tip that isn't in any textbook: a crystal night light, the cheap kind, by the bed. 'It's not mana,' she says. 'It's just that the first thing you see when you wake up should be something steady.'",
		choices = {
			{ label = "Try it", clash = chk("willpower", 2, 4, 3, "The dreams"),
				win = { sanity = 5, cure = "night_terrors", log = "The first night you woke at three and saw the soft blue glow and knew where you were before you knew anything else. The dreams came less, and then hardly at all." },
				lose = { sanity = 2, log = "The dreams still came. But the light was there when you woke, and that helped more than you'd have guessed." } },
			{ label = "Thank her and forget about it", result = { log = "You meant to buy one. You never did. Some nights you wished you had." } },
		},
	},
	{
		id = "wl_hm_wall_night", title = "The Wall at Night", weight = 4, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 3, hasCondition = "grief" },
		text = "You can't sleep, so you walk to the memorial wall at midnight. You thought you'd be alone. There's an old man there in a security guard's uniform, reading the names by torchlight, slowly, one at a time, the way you'd read a letter.",
		codex = "lx_history_memorials",
		choices = {
			{ label = "Read with him", result = { sanity = 4, willpower = 1, log = "He read one row, you read the next. Neither of you said who you'd come for. You didn't need to. When you'd finished he shook your hand and said, 'Same time next week?' and you went." } },
			{ label = "Sit on the bench and watch", result = { sanity = 3, log = "He read until his torch began to fade, then switched it off and sat beside you in the dark. 'It helps,' he said, 'to say them.' You said one, out loud. It did." } },
		},
	},
	{
		id = "wl_hm_tangerine_tree", title = "The Tangerine Tree", weight = 4, once = true, tags = { "people" },
		when = { minAge = 8, minYear = 6, maxYear = 10, notDistrict = { "jeju", "tokyo", "us_west", "new_york", "beijing", "mumbai" } },
		text = "A family from Jeju is moving into the flat next door, with everything they own in a hired van: a few boxes, a television, a grandmother, and a tangerine tree in an enormous pot, which won't fit in the lift. The grandmother is directing the operation in a dialect you barely understand.",
		codex = "lx_history_jeju",
		choices = {
			{ label = "Help carry the tree up the stairs", result = { strength = 1, charisma = 1, sanity = 2, setFlags = { "wl_jeju_neighbours" }, log = "Six floors. Four of you. The grandmother walked behind, scolding the tree. When it was on the balcony she picked the one ripe tangerine on it and gave it to you, and wouldn't hear a word." } },
			{ label = "Bring them something to eat", result = { charisma = 2, setFlags = { "wl_jeju_neighbours" }, log = "You took round a pot of soup. The grandmother tasted it and said it needed more salt, and invited you in, and told you about her house on the island, which still had her slippers by the door." } },
			{ label = "Keep out of the way", result = { log = "You held the lift door for the boxes. The tree went up the stairs without you, with a lot of shouting." } },
		},
	},
	{
		id = "wl_hm_under_desk", title = "Under the Desk", weight = 3, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 11, minYear = 2 },
		text = {
			"In the middle of maths the real siren goes, not the drill one, and the whole class looks at the teacher, and the teacher smiles as if nothing is wrong at all and says, 'Under the desks, everyone. Let's count to a hundred in English.'",
			"During the spelling test the real siren goes off, the long rising one, not the drill. Thirty pencils stop. The teacher puts down her book, smiles, and says in exactly her usual voice, 'Shelter, everyone. Bring your coats. Hands on the shoulder in front, and we'll count to a hundred in English on the way.'",
		},
		codex = "lx_life_school",
		choices = {
			{ label = "Count the loudest", result = { charisma = 1, sanity = 1, log = "You got to a hundred and started again, and by the third time round half the class was laughing. The all-clear came at sixty-two. The Gate had been three streets away, and was closed before you'd finished." } },
			{ label = "Hold the hand of the kid next to you", result = { sanity = 2, charisma = 1, log = "The kid next to you held on very tightly the whole time. At break she gave you half her lunch and never mentioned it again. She's been your friend ever since, in the way that counts." } },
			{ label = "Watch the teacher", result = { willpower = 1, log = "Her voice never changed. Her hands were shaking. You noticed, and decided that was what being brave looked like, and you've thought so ever since." } },
		},
	},
	{
		id = "wl_hm_lunchbox_crystal", title = "Something in the Lunchbox", weight = 3, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 10, minYear = 3 },
		text = "When you open your lunchbox at school there's a dead mana crystal in it, wrapped in a napkin, the size of a sweet. Your uncle works on a collection crew. He says he finds them in the sweepings and that they're lucky. It's the most interesting thing anyone in your class has ever seen.",
		codex = "lx_life_collection",
		choices = {
			{ label = "Show the whole class", result = { charisma = 2, log = "It went round thirty pairs of hands. Someone swore it glowed. It didn't. You were famous until Friday." } },
			{ label = "Keep it secret in your pocket", result = { luck = 1, sanity = 1, log = "You kept it in your pocket for years, through every exam. It's in a drawer now. You still check it's there sometimes." } },
		},
	},
	{
		id = "wl_hm_names_known", title = "Names You Know", weight = 3, once = true, tags = { "people" },
		when = { minAge = 60, minYear = 10 },
		text = "At the memorial wall for the anniversary, you start counting the names you know. A neighbour. A schoolfriend's son. The man who sold you a bicycle. A porter you used to see at the bus stop. You get to eleven before you have to sit down.",
		codex = "lx_history_memorials",
		choices = {
			{ label = "Say each one out loud", result = { sanity = -1, willpower = 2, log = "You said all eleven. A young woman nearby, hearing you, said one of her own. Then someone else did. It went down the whole line of people, a name each." } },
			{ label = "Go home and write them down", result = { intelligence = 1, sanity = 1, log = "You wrote them down with something you remembered about each one: the bicycle man's terrible jokes, the porter's yellow scarf. It's a better wall than the real one." } },
		},
	},
	{
		id = "wl_hm_tell_me_before", title = "Tell Me About Before", weight = 4, once = true, tags = { "people" },
		when = { minAge = 50, minYear = 12, maxYear = 40, hasRelation = "child" },
		text = "A child in the family, one who has never known a world without Gates, climbs into your lap with a picture book about the first Gates and asks, 'Were you there? What was it like before?' and waits, very seriously, for an answer.",
		choices = {
			{ label = "Tell them about the empty sky", result = { sanity = 3, charisma = 1, log = "You told them how nobody looked up, because there was nothing to see. They didn't believe you. You didn't blame them. You hardly believe it yourself now." } },
			{ label = "Tell them about the first night", result = { willpower = 1, intelligence = 1, log = "You told them about the phones and the dumplings and the window. They listened without moving, and at the end they said, 'I'd have been brave.' 'You'd have been six,' you said. 'Yes,' they said, 'but brave.'" } },
		},
	},
	{
		id = "wl_hm_shelter_vote", title = "The Residents' Vote", weight = 3, once = true, tags = { "people" },
		when = { minAge = 21, minYear = 4 },
		text = "The residents' meeting is voting on whether to pay for the basement to be reinforced to the Association's new standard: steel doors, a second exit, a filtered air vent. It's a lot of money per flat. The man from the top floor says Gates never come to this street. The woman from the ground floor says they came to hers.",
		choices = {
			{ label = "Vote yes and say why", clash = chk("charisma", 2, 4, 3, "A residents' meeting"),
				win = { money = -2, charisma = 2, sanity = 2, log = "You talked about the old shelter, the bicycle and the spider, and the room went quiet, and the vote passed by four. The man from the top floor voted yes on the second count." },
				lose = { money = -1, log = "It failed by two votes. Mrs Byeon from the ground floor said, 'Next year, then,' and started stocking it anyway." } },
			{ label = "Vote no: it costs too much", result = { money = 1, sanity = -1, log = "It failed. You were relieved, and then, at the next siren, going down the old stairs into the old basement, not." } },
		},
	},
	{
		id = "wl_hm_first_siren_house", title = "The Siren in a New House", weight = 2, once = true, tags = { "people" },
		when = { minAge = 22, minYear = 3, flags = { "partnered" } },
		text = "The first siren since you set up a household together. You realise, halfway to the door, that you never agreed which way the shelter is, or who brings what, or whether either of you knows where the torch is. You both stop in the hall and look at each other.",
		codex = "lx_life_households",
		choices = {
			{ label = "Laugh, grab the torch, go", result = { sanity = 3, charisma = 1, log = "You found the torch in the freezer, which neither of you could explain. In the basement you drew up a plan on the back of a takeaway menu. It's still on the fridge." } },
			{ label = "Make the plan then and there", result = { intelligence = 1, willpower = 1, log = "You made the whole plan in ninety seconds in the hall, and then went down, and the all-clear came before you reached the bottom of the stairs." } },
		},
	},
	{
		id = "wl_hm_grandmother_hunter", title = "Grandmother's Licence", weight = 1, once = true, rare = true, tags = { "people", "strange" },
		when = { minAge = 10, maxAge = 30, minYear = 3, hasRelation = { "mother", "father" } },
		text = "Your grandmother, seventy-three, retired schoolteacher, who has never in her life lifted anything heavier than a stack of marking, has awakened. E-rank. A Healer. She has a licence. She is unbearably pleased with herself and has made the whole family touch it.",
		codex = "lx_hunter_late",
		choices = {
			{ label = "Ask her to heal something", result = { sanity = 4, charisma = 1, log = "She healed the paper cut on your thumb with enormous ceremony and a small green light, and then had a nap. She told everyone at church about it for the rest of her life." } },
			{ label = "Ask whether she'll go into Gates", result = { intelligence = 1, sanity = 2, log = "'Certainly not,' she said. 'I'm a Healer. I shall heal.' She volunteered at the public clinic two mornings a week until she was eighty-four." } },
		},
	},
})
