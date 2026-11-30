--[[
	THE WORLD: ECHOES (ORIGINAL GAME CONTENT). A life's history coming back to it. Each card
	here waits on something that happened earlier in the same life:
	  - a mark another World_* card left (wl_*): the crystal chip, the licence you returned, the
	    cat on the spot, the shelter cupboard, the drawing of what you wanted to be...
	  - what the life is and has done: awakened or not, its class, a childhood dream of being a
	    Hunter (dreams_hunter) or of staying safe (dreams_safe), a reassessment, Seoul duty, a
	    Double Dungeon survived, a household
	  - the roster's people you've met who have no storyline of their own: a card years later
	    to say they went on living (gone_<id> keeps a dead or departed one out)
	Built with Events/Npc_Kit.luau's Kit.world.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	-- ── marks other cards left ─────────────────────────────────────────────────
	{
		id = "wl_ec_chip_glow", title = "The Bead in the Drawer", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 20, minYear = 8, flags = { "wl_crystal_chip" } },
		text = "Looking for a pen in the kitchen drawer, you find the grey bead from the vending machine outside the branch, the dead crystal chip you bought years ago. It glowed once, for a heartbeat, when you squeezed it. You haven't touched it since. It's glowing now, faintly, by itself.",
		choices = {
			{ label = "Hold it until it goes out", result = { sanity = 2, willpower = 1, log = "It glowed in your palm for about a minute, a soft steady blue, and went out. It never did it again. You've stopped trying to explain it, and started keeping it in your pocket." } },
			{ label = "Take it to the branch to be read", result = { intelligence = 1, log = "The technician read it three times. 'Nothing,' she said. 'Dead as a stone.' Then she held it a while longer than she needed to, and gave it back very carefully." } },
		},
	},
	{
		id = "wl_ec_licence_thanks", title = "A Card in the Post", weight = 3, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 5, flags = { "wl_returned_licence" } },
		text = "A card arrives in an envelope addressed in very careful handwriting. Inside, a photograph of a small noodle shop with a scarred-eyebrowed woman in an apron standing proudly in the doorway. 'You found my licence once,' it says. 'I've retired. First bowl's free, forever. B-rank's honour.'",
		codex = "lx_hunter_after",
		choices = {
			{ label = "Go for the free bowl", result = { sanity = 4, charisma = 1, log = "It was very good noodles. She made you eat two bowls and told you about the Gate she'd been in the day before she lost the licence, which was why she'd been so tired, which was why she'd dropped it. 'I'd have been lost without it,' she said. 'Funny. I'm glad I'm without it now.'" } },
			{ label = "Put the photograph on the fridge", result = { sanity = 2, log = "You meant to go. Every time you open the fridge she's in the doorway, proud, retired, alive. That's most of what you wanted to know." } },
		},
	},
	{
		id = "wl_ec_cat_home", title = "The Cat Comes In from the Cold", weight = 3, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 4, flags = { "wl_gate_cat" } },
		text = "The first frost of the winter, and the grey cat who sat guard on the spot where the Gate opened isn't on the spot this morning. She's on your doorstep, with her tail round her feet, looking at your door as if she's been told this is where she lives now.",
		codex = "lx_life_strays",
		choices = {
			{ label = "Let her in", result = { sanity = 5, charisma = 1, log = "She walked in, inspected every room, chose the warmest chair and has occupied it ever since. Every morning she goes to the window and looks down at the spot for a minute. Then she comes back to the chair." } },
			{ label = "Build her a box on the landing", result = { sanity = 3, log = "She accepted the box, with conditions. By spring she was coming in for dinner. By the next winter she wasn't leaving." } },
		},
	},
	{
		id = "wl_ec_shelter_keys", title = "The Clipboard", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 6, flags = { "wl_shelter_helper" } },
		text = "Mrs Byeon from the ground floor is moving to her daughter's in the country. On her last morning she knocks on your door with the shelter keys, the clipboard and the marker pen, and holds them out to you very formally, the way a captain hands over a ship.",
		codex = "lx_life_drills",
		choices = {
			{ label = "Take them", result = { willpower = 1, charisma = 1, sanity = 2, setFlags = { "wl_shelter_keeper" }, log = "'Tins first,' she said. 'Then water. Then batteries. And the crayons. Never forget the crayons.' You check it every month now, and write the date on the wall in marker." } },
			{ label = "Say you'll find somebody better", result = { log = "'There isn't anybody better,' she said, 'there's only people who do it.' She left the clipboard on your doormat anyway." } },
		},
	},
	{
		id = "wl_ec_shelter_ready", title = "Everything Where It Should Be", weight = 4, once = true, tags = { "people" },
		when = { minAge = 22, minYear = 7, flags = { "wl_shelter_keeper" } },
		text = "The siren goes at two in the morning, a real one: a break three streets over. The whole building comes down to the basement in pyjamas, and everything is exactly where it should be: water, tins, torches with fresh batteries, blankets, the spare glasses, and the box of crayons.",
		result = { sanity = 4, charisma = 2, log = "The children drew on the walls with the crayons until the all-clear. Somebody drew you, with a clipboard. You sent Mrs Byeon a photograph of it. She wrote back one word: GOOD." },
	},
	{
		id = "wl_ec_lamp_flicker", title = "The Lamp Flickered", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 18, minYear = 7, flags = { "wl_crystal_lamp" } },
		text = "The crystal lamp from your childhood, the one the salesman swore would flicker when a Gate opened nearby, is on a shelf in your own home now. At four in the morning it flickers: twice, and then steady. You lie awake watching it. In the morning the news has a Gate three streets away, opened at four.",
		result = { sanity = -1, intelligence = 1, log = "You've told nobody, because nobody would believe you, and because you're not sure you do. You've moved the lamp to where you can see it from the bed." },
	},
	{
		id = "wl_ec_chart_awake", title = "Four Hundred and Twelve Days", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "wl_chart_kept", "awakened" }, hasRelation = "mother" },
		text = "{mother} asks you to come round, and is waiting in the kitchen with something in her hands: the push-up chart from inside your childhood wardrobe door, four hundred and twelve days, every day ticked in pencil. She kept it, all this time. And now there's a licence in your wallet to go with it.",
		choices = {
			{ label = "Put the licence on top of it", result = { sanity = 5, charisma = 1, log = "She looked at the two of them, the chart and the licence, for a long time. Then she framed them together. They hang in the hall, and every visitor has to hear about them." } },
			{ label = "Ask why she kept it", result = { sanity = 4, log = "'Because you meant it,' she said. 'I wanted to remember that you meant it, whatever happened.'" } },
		},
	},
	{
		id = "wl_ec_chart_human", title = "The Chart in the Box", weight = 3, once = true, tags = { "people" },
		when = { minAge = 26, flags = { "dreams_hunter" }, form = "human" },
		text = "Clearing out old things, you find a sheet of paper folded small: a push-up chart from when you were a child, hundreds of days of push-ups and 'mana practice', ticked in pencil, for the day you'd awaken. You never did. Nearly nobody does.",
		codex = "lx_hunter_late",
		choices = {
			{ label = "Do some push-ups, for old times' sake", result = { strength = 1, sanity = 3, log = "You managed twenty. You ticked a box at the bottom, in pencil. It felt like keeping a promise to someone who'd have been very proud of twenty." } },
			{ label = "Keep it", result = { sanity = 2, willpower = 1, log = "You put it back in the box, folded small. You didn't become a Hunter. You became somebody, and the kid who made that chart would have liked them, you think." } },
			{ label = "Throw it away", result = { willpower = 1, sanity = -1, log = "You threw it away, and then took it back out of the bin, and then threw it away again. That's about how it goes." } },
		},
	},
	{
		id = "wl_ec_safe_awake", title = "The Kid Who Changed the Channel", weight = 4, once = true, tags = { "people" },
		when = { minAge = 14, flags = { "dreams_safe", "awakened" } },
		text = "You were the child who changed the channel whenever Hunters came on. The one who made the laminated evacuation plan. The one who was going to stay as far from the Gates as anybody can. And now there's a licence in your wallet with a rank on it.",
		codex = "lx_hunter_late",
		choices = {
			{ label = "Decide that's exactly why you'll be good at it", result = { willpower = 2, intelligence = 1, log = "You know where the exits are. You've always known where the exits are. It turns out that's most of the job." } },
			{ label = "Be frightened for a while", result = { sanity = -2, willpower = 1, log = "You were frightened for a while, properly. Then you went to the academy and found that half the class were too. The good half." } },
		},
	},
	{
		id = "wl_ec_plan_war", title = "The Plan Held", weight = 6, once = true, era = "canon", tags = { "people" },
		when = { minAge = 10, minYear = 12, maxYear = 12, flags = { "wl_family_plan", "monarch_war" } },
		text = "The day the Gates open everywhere at once, the phones go down within the hour. Nobody can call anybody. And everyone in your household, without a word between you, does exactly what the plan on the fridge said years ago: the route, the meeting point, the neighbour on the fourth floor.",
		codex = "lx_life_households",
		result = { sanity = 3, willpower = 2, log = "Everyone was at the meeting point by dark. Every single one. You've never been so grateful for a piece of paper in your life." },
	},
	{
		id = "wl_ec_duri_old", title = "Duri's Last Bark", weight = 3, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 9, flags = { "wl_dog_hears" } },
		text = "Duri, the deaf old mongrel who barked at the wall before every siren, is very old now and mostly sleeps. One afternoon he lifts his head, struggles to his feet, goes to the north wall and barks, once. Three minutes and forty seconds later the siren goes.",
		result = { sanity = 2, log = "He went back to his bed and slept, satisfied. He died that winter, in his sleep. The Association's technician sent a card. It said, 'Thank you for your service, Duri,' and she'd underlined his name." },
	},
	{
		id = "wl_ec_jeju_home", title = "Going Home", weight = 6, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 11, flags = { "wl_jeju_neighbours" } },
		text = "Jeju is free. The family next door, the ones with the tangerine tree, are deciding whether to go back. The grandmother wants to. The grandson has a job here and a life. The tree is in its pot on the balcony, covered in fruit, and nobody can agree.",
		codex = "lx_history_jeju",
		choices = {
			{ label = "Help them carry the tree down", result = { strength = 1, sanity = 3, log = "The grandmother went home with the tree. The grandson stayed. Every winter a box of tangerines comes from the island addressed to you, with a note: 'From the tree. It remembers you.'" } },
			{ label = "Offer to keep the tree for the grandson", result = { charisma = 2, sanity = 2, log = "The tree stayed on your balcony. The grandmother went home. Every winter you pick the first tangerine and post it to her, and she writes back that it isn't as sweet as hers, and that it's the best thing she's eaten all year." } },
		},
	},
	{
		id = "wl_ec_tally_200", title = "Page Two Hundred", weight = 4, once = true, tags = { "people" },
		when = { minAge = 24, minYear = 5, flags = { "wl_tally" }, form = HUNTERS },
		text = "You write the date, the Gate, the rank and what you ate after, and realise you've just written number two hundred in the little black notebook the old E-rank gave you at the canteen. You turn back to page one. Fishcakes. Your handwriting was so much neater then.",
		codex = "lx_hunter_e_rank",
		choices = {
			{ label = "Find the old E-rank and tell him", clash = chk("luck", 1, 4, 2, "Years"),
				win = { sanity = 5, charisma = 1, log = "He was still at the canteen, at the same table, older, on number three hundred and forty. He read your two hundredth entry and ordered you fishcakes, and you ate them, and wrote them in." },
				lose = { sanity = -1, willpower = 2, log = "The canteen owner told you he'd retired to the coast. You left the notebook open at page two hundred on his old table for an hour. It felt like telling him." } },
			{ label = "Buy a second notebook", result = { willpower = 1, sanity = 2, log = "You'll need it soon. You wrote '201' on the first page in advance, which the old E-rank would have said was bad luck, and you did it anyway." } },
		},
	},
	{
		id = "wl_ec_unsanctioned", title = "The Money from the Alley", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 4, flags = { "wl_unsanctioned" } },
		text = "You still think about the little unclaimed Gate in the alley behind the market, the one you cleared without the rights, and the crystals you sold to a man who asked no questions. Nobody ever found out. That's never been the comfort you thought it would be.",
		codex = "lx_hunter_law",
		choices = {
			{ label = "Give the money to the porters' fund", result = { money = -2, sanity = 4, clearFlags = { "wl_unsanctioned" }, log = "You gave twice what you'd made, anonymously. It didn't undo anything. It let you stop thinking about it most days." } },
			{ label = "Turn yourself in to the Surveillance Team", result = { money = -2, willpower = 3, sanity = 2, clearFlags = { "wl_unsanctioned" }, log = "The agent listened, looked at the date, sighed and wrote you a fine for trespass. 'Most people never come in,' she said. 'Don't do it again.' You haven't." } },
			{ label = "Let it lie", result = { sanity = -1, log = "You let it lie. It lies there still." } },
		},
	},
	{
		id = "wl_ec_dream_fire", title = "The Picture on the Classroom Wall", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, flags = { "wl_dream_fire" } },
		text = "You drew a firefighter once, at the top of a ladder, rescuing a cat. The fire service still has ladders, but now it also has Gate-response units: search dogs, thermal cameras and crews trained to dig people out from under a shop shutter after a break. They're recruiting volunteers.",
		codex = "lx_orgs_response",
		choices = {
			{ label = "Volunteer", result = { strength = 1, charisma = 1, willpower = 1, setFlags = { "wl_volunteer_rescue" }, log = "Training every other weekend. You learned to carry a stretcher, work a cutter and wait without fidgeting. The first time your unit got someone out from under a shutter, you thought of the cat in the drawing." } },
			{ label = "Donate to the unit instead", result = { money = -1, sanity = 2, log = "You gave what you could. The unit sent you a photograph of its newest search dog, who'd been bought with donations like yours. She had a ridiculous name and very serious eyes." } },
		},
	},
	{
		id = "wl_ec_dream_teach", title = "Teaching the Drill", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, flags = { "wl_dream_teach" } },
		text = "You drew yourself in front of a class once, pointing at a board. A primary school near you needs adults to help run its Gate drill: walking the little ones to the basement, keeping them singing, making it feel like a game rather than what it is.",
		codex = "lx_life_school",
		choices = {
			{ label = "Help with the drills", result = { charisma = 2, sanity = 3, log = "You made up a new verse of the counting song. It spread to every school in the district within a year. Nobody knows it was you. You hear children singing it in the street sometimes." } },
			{ label = "Teach a class about the Gates", result = { intelligence = 1, charisma = 1, log = "You taught one class, once, about what a Gate is and what Hunters do and why it's all right to be frightened. One boy asked if you were a Hunter. 'No,' you said. 'I'm a teacher.' It was the first time you'd said it." } },
		},
	},
	{
		id = "wl_ec_dream_doctor", title = "Doctors and Healers", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, flags = { "wl_dream_doctor" } },
		text = "You drew a doctor once, with an enormous stethoscope. Doctors now work beside Healers, and argue with them: a Healer can close a wound in a minute and can't tell you why it opened. The public clinic near you is looking for volunteers who'll do the parts nobody with mana wants to do: forms, follow-ups, holding hands.",
		codex = "lx_hunter_healers",
		choices = {
			{ label = "Volunteer at the clinic", result = { intelligence = 1, charisma = 1, sanity = 2, log = "You did the forms and the follow-ups and held a lot of hands. The clinic's Healer said you were the best thing that had happened to the place, and then fell asleep in a chair." } },
			{ label = "Read everything you can about it", result = { intelligence = 2, log = "You read medical journals and Healers' memoirs and came out convinced the two sides should be talking more. You still are." } },
		},
	},
	{
		id = "wl_ec_dream_sky", title = "The Sky Everyone Watches", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, flags = { "wl_dream_sky" } },
		text = "You wanted to go to space once. You coloured the whole top of the page black. Now the sky is the thing everyone in the world watches, all the time: for Gates, for tears, for anything that moves. Nobody looks up at it for the stars any more.",
		choices = {
			{ label = "Go up a hill one clear night and look for the stars", result = { sanity = 4, willpower = 1, log = "You went up the hill with a flask and a blanket and looked at the stars for two hours, and didn't look for anything else, and it was the best thing you did all year." } },
			{ label = "Join the Rooftop Watch", result = { intelligence = 1, charisma = 1, log = "The old men gave you binoculars and the night shift. You logged vans. Between vans, when nobody was looking, you looked at the stars." } },
		},
	},
	{
		id = "wl_ec_morning_star", title = "The Morning Star", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 6, flags = { "wl_morning_star" } },
		text = "The boxing gym on your old street has new owners and a new sign. The Morning Star Guild, the five regulars who awakened in the first year and taught the neighbourhood on Saturdays, is gone. At the memorial wall, on the second row, you find three of their names together.",
		codex = "lx_history_founding",
		choices = {
			{ label = "Find the two who are left", clash = chk("charisma", 1, 4, 2, "Years and silence"),
				win = { sanity = 3, charisma = 1, log = "One of them, the one with the broken nose, runs a self-defence class at a community centre now. Saturdays. You went. He remembered your name." },
				lose = { sanity = -1, log = "You couldn't find them. You left a note at the gym for the new owners to pass on, if anyone ever asked. You don't know if anyone did." } },
			{ label = "Leave a crystal under the three names", result = { sanity = 1, willpower = 1, log = "You left three, one for each, the cheap kind that glow for a night. You came back at midnight. They were still lit." } },
		},
	},
	-- ── what the life is, and what it's been through ─────────────────────────────
	{
		id = "wl_ec_seoul_anniversary", title = "Every Year on That Day", weight = 4, once = true, era = "kept", tags = { "people" },
		when = { minAge = 20, minYear = 14, flags = { "seoul_duty" } },
		text = "Every year, on the day the Gate hung over Seoul, the Hunters who reported for duty that day meet at the same restaurant by the river. Fewer every year. Somebody always brings a photograph. Somebody always cries. You're all a bit older than you were.",
		choices = {
			{ label = "Go, as always", result = { sanity = 3, willpower = 1, log = "Eleven of you this year. You told the same stories, in the same order, and laughed in the same places, which was the point." } },
			{ label = "Bring someone who wasn't there", result = { charisma = 1, sanity = 2, log = "You brought someone who'd been a child that day. They listened all evening. At the end they said, 'Thank you,' to the whole table, and nobody could speak for a minute." } },
		},
	},
	{
		id = "wl_ec_doors", title = "Doors", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, flags = { "dd_survivor" } },
		text = "Since the Gate inside the Gate, there are doors you can't go through: round ones, arched ones, any door with stone on either side of it. You've never told anyone. Today it's the door of a new restaurant a friend has chosen, and they're holding it open, waiting.",
		codex = "lx_gates_inside",
		choices = {
			{ label = "Go through it", clash = chk("willpower", 2, 5, 3, "A door"),
				win = { willpower = 2, sanity = 3, log = "You went through it. It was a restaurant. The food was good. Your friend never knew. You went through two more arched doors that month, deliberately, and they were only doors." },
				lose = { sanity = -2, log = "You couldn't. You said you'd left something in the car, and stood in the car park until your heart slowed. Your friend came out to find you. You told them. They moved the dinner." } },
			{ label = "Tell your friend why not", result = { charisma = 1, sanity = 2, log = "You told them. They didn't ask a single question. They just said, 'There's a place round the corner with a sliding door,' and there was." } },
		},
	},
	{
		id = "wl_ec_reassessed", title = "The Clerk Who Re-Read You", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, flags = { "reawakened_public" } },
		text = "At the branch, renewing your licence, you recognise the clerk at counter three: she's the one who took your reassessment reading, the day the device read a rank above the one you'd lived with for years. She recognises you too. She has never seen it happen before or since.",
		codex = "lx_hunter_e_rank",
		choices = {
			{ label = "Ask what she thought that day", result = { charisma = 1, sanity = 2, log = "'I thought the machine was broken,' she said. 'I read it three times. Then I thought: somebody's whole life just changed in front of me, at my counter, on a Tuesday.' She stamped your renewal very carefully." } },
			{ label = "Thank her", result = { sanity = 2, log = "'I just read the number,' she said. 'You're the one who walked in.'" } },
		},
	},
	{
		id = "wl_ec_class_healer", title = "Just a Paper Cut", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_healer" }, form = HUNTERS },
		text = "Your neighbours know you're a Healer, and now they knock: a paper cut, a stubbed toe, a child's grazed knee, a grandmother's bad hip. It isn't what mana is for. It's exhausting. And the grandmother's hip really is bad.",
		codex = "lx_hunter_healers",
		choices = {
			{ label = "Heal the grandmother's hip, and only that", result = { charisma = 2, vitality = -1, sanity = 2, log = "She walked to the market on her own for the first time in two years. The paper cuts stopped knocking after that: the grandmother told everyone in the building you were saving yourself for things that mattered." } },
			{ label = "Put a sign on the door", result = { willpower = 1, sanity = 1, log = "PLEASE NO PAPER CUTS, the sign said. HIPS WELCOME. Somebody added: AND KNEES?" } },
		},
	},
	{
		id = "wl_ec_class_tanker", title = "Doorways", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_tanker" }, form = HUNTERS },
		text = "You've noticed something you do without meaning to: in every doorway, every lift, every crowded crossing, you step in front of whoever you're with. At the cinema. At a birthday party. At the supermarket. Your friends have started calling it 'the Tanker shuffle'.",
		result = { charisma = 1, sanity = 2, log = "You tried to stop. You couldn't. Your friends gave up teasing you about it the day a delivery bike came round a corner at speed and you were already there." },
	},
	{
		id = "wl_ec_class_mage", title = "The Kettle", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_mage" }, form = HUNTERS },
		text = "You're a Mage, and it's three in the morning, and the kettle is broken, and you really want a cup of tea. You look at the cold water in the mug. The Association's guidance on 'domestic use of mana' is very clear and you've read it.",
		choices = {
			{ label = "Heat it, very carefully", clash = chk("intelligence", 2, 4, 3, "A mug of water at three in the morning"),
				win = { sanity = 3, log = "Perfect. The best cup of tea you've ever had, partly because it was slightly illegal." },
				lose = { sanity = 1, log = "The mug cracked, the tea went everywhere, and the smoke alarm went off. You bought a new kettle in the morning." } },
			{ label = "Go to bed without tea", result = { willpower = 1, log = "You went to bed without tea, like a law-abiding citizen. You dreamed about kettles." } },
		},
	},
	{
		id = "wl_ec_class_assassin", title = "Nobody Hears You Come In", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_assassin" }, form = HUNTERS },
		text = "Your household has asked you, politely and then not politely, to make some noise when you come home. You've been an Assassin long enough that you move without sound now, without trying, and three times this month someone has turned round in the kitchen and screamed.",
		result = { charisma = 1, sanity = 2, log = "You started whistling on the stairs. Then you started stamping. In the end they bought you a bell for your keys, and you wear it, and it's the only sound you make." },
	},
	{
		id = "wl_ec_class_ranger", title = "Counting Windows", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_ranger" }, form = HUNTERS },
		text = "On a day off, in a café, you realise you've counted every window in the building opposite, picked the three best sightlines in the street and worked out the range to the bus stop. A friend is telling you a story. You've missed all of it.",
		result = { intelligence = 1, sanity = 1, log = "You apologised and asked them to start again, and listened properly, and only counted the windows twice." },
	},
	{
		id = "wl_ec_class_fighter", title = "The Jar Lid", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, flags = { "class_fighter" }, form = HUNTERS },
		text = "The whole floor of your building has found out you're a Fighter. Now every jar lid in a forty-metre radius comes to your door, along with a piano that needs moving, a car that's stuck in the snow, and an old man's wardrobe that hasn't been opened since before the Gates.",
		choices = {
			{ label = "Open the old man's wardrobe", result = { strength = 1, sanity = 3, log = "It was full of his late household's clothes, folded with lavender. He sat down on the bed and held a cardigan for a long time. You put the kettle on." } },
			{ label = "Do the jar lids, all of them", result = { charisma = 2, log = "Forty-one jars. You've become the floor's jar person. It's an honour, of a kind, and you're paid in kimchi." } },
		},
	},
	{
		id = "wl_ec_two_phones", title = "Two Phones, Face Up", weight = 3, once = true, tags = { "people" },
		when = { minAge = 22, flags = { "partnered" }, form = HUNTERS },
		text = "Your household has a rule now, without either of you ever having made it: when you're on a raid, the phone at home goes face-up on the kitchen table, and stays there, and nobody touches it until it buzzes with the word you always send: OUT.",
		codex = "lx_hunter_households",
		choices = {
			{ label = "Send something more than OUT this time", result = { charisma = 1, sanity = 3, log = "OUT, you sent, AND I BOUGHT DUMPLINGS. The reply came in one second. Every raid since, you've sent what you're bringing home." } },
			{ label = "Ask them what the waiting is like", result = { sanity = -1, willpower = 1, log = "They told you. You hadn't known. You now send a second message, halfway, whenever there's a halfway." } },
		},
	},
	-- ── the roster's people, years after you met them (those with no story of their own) ──
	{
		id = "wl_ec_chulsoo_last", title = "Going, Going", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 8, flags = { "met_npc_chulsoo_pyeon" }, notFlags = { "gone_npc_chulsoo_pyeon" } },
		text = "<N:npc_chulsoo_pyeon>, the auctioneer who sounds like the fish market, is calling his last raid-rights sale before he retires. The room is full: guild buyers, porters, Hunters, branch clerks, two of his grandchildren. He's wearing a fish market apron over his suit.",
		codex = "lx_orgs_auction",
		choices = {
			{ label = "Bid on the last lot, for the room", result = { charisma = 2, money = -1, sanity = 3, log = "The last lot was an E-rank Gate in a car park. Forty people bid on it to keep him talking. It went for the price of a small flat. The guild that won it gave the crystals to the porters' fund." } },
			{ label = "Find him at the break, like the first time", result = { charisma = 1, sanity = 2, log = "'You watched the shoulders,' he said, delighted. 'I remember you. You watched the shoulders.' He gave you his gavel. You have no idea what to do with it." } },
		},
	},
	{
		id = "wl_ec_jieun_word", title = "The Honest Bulletin", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 6, flags = { "met_npc_jieun_hyun" }, notFlags = { "gone_npc_jieun_hyun" } },
		text = "The Association's bulletin about last night's break doesn't say 'contained'. It says: 'The break spread two blocks before response teams arrived. We are reviewing why.' The press officer's name at the bottom is <F:npc_jieun_hyun>. She's sent you a copy, by post, with one word circled.",
		codex = "lx_life_press",
		choices = {
			{ label = "Write back to say you noticed", result = { charisma = 1, sanity = 2, log = "She wrote back: 'They let me keep it. One word. It took four years.' You've kept her letter, and the bulletin." } },
			{ label = "Frame the circled word", result = { sanity = 2, log = "'Reviewing.' It's on your wall. It's the most hopeful word you've ever seen in an official document." } },
		},
	},
	{
		id = "wl_ec_sohee_tours", title = "The New Tour", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 6, flags = { "met_npc_sohee_jang" }, notFlags = { "gone_npc_sohee_jang" } },
		text = "<N:npc_sohee_jang>'s Gate Tours bus has been repainted. It now says MEMORY TOURS, and instead of driving as close to the cordons as she dares, she takes visitors to the memorial walls, the old Gate scars and the restaurants that stayed open. She's sent you a free ticket.",
		choices = {
			{ label = "Take the tour", result = { sanity = 3, intelligence = 1, log = "She was a magnificent guide: funny, exact, never cruel. At the memorial wall she stopped talking for a whole minute, and the tourists did too. She told you afterwards she'd been on the wrong side of a cordon once, for real." } },
			{ label = "Recommend it to everyone you know", result = { charisma = 2, log = "Half your friends went. She sent you a note: 'Business is very good and nobody has been fined.' The second part was underlined." } },
		},
	},
	{
		id = "wl_ec_jongsu_sign", title = "The Sign in the Taxi", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 5, flags = { "met_npc_jongsu_tak" }, notFlags = { "gone_npc_jongsu_tak" } },
		text = "<N:npc_jongsu_tak>'s taxi has a sign in the back window now, hand-lettered: IF YOU WERE IN IT, THE METER'S OFF. Three other drivers in the city have copied it. A newspaper wants to interview him. He's refused, because the interview would mean missing the baseball.",
		choices = {
			{ label = "Ride with him and talk baseball", result = { sanity = 3, charisma = 1, log = "He drove you round the long way, past the sea, and explained the whole season to you twice. He still won't take your money. You've started leaving it in the seat pocket." } },
			{ label = "Tell the newspaper anyway", result = { charisma = 1, log = "The story ran with a photograph of the sign and no photograph of him. Eleven more drivers copied it. He was furious for a day and then very pleased for a year." } },
		},
	},
	{
		id = "wl_ec_okja_anniversary", title = "Lantern Row's Birthday", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 7, flags = { "met_npc_okja_bong" }, notFlags = { "gone_npc_okja_bong" } },
		text = "Lantern Row is having its anniversary party on a rooftop in Mapo, with paper lanterns, a rented grill and every Hunter, porter and stray the guild has ever taken in. <N:npc_okja_bong>, who awakened at forty-five and founded it on her kitchen table, is making a speech standing on a crate.",
		codex = "lx_orgs_small_guilds",
		choices = {
			{ label = "Listen to the speech", result = { sanity = 3, willpower = 1, log = "'I awakened late,' she said, 'and I was told I was too old to start anything. So I started a guild.' Everyone cheered. She got down off the crate and went straight back to the grill." } },
			{ label = "Help at the grill", result = { charisma = 2, sanity = 2, log = "She handed you the tongs without a word, the way she hands out raid assignments. By midnight you'd fed a hundred people and been made an honorary member, which comes with a lantern." } },
		},
	},
	{
		id = "wl_ec_frank_letter", title = "A Letter from the Coast", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 7, flags = { "met_npc_frank_odell" }, notFlags = { "gone_npc_frank_odell" } },
		text = "A letter from <N:npc_frank_odell>, the retired Tanker who helped evacuate the California coast the year the dragon came. It's the anniversary. He writes it every year, he says, to someone, so that he isn't the only one who remembers it on the day. This year it's you.",
		codex = "lx_history_dragon",
		choices = {
			{ label = "Write back on the same day next year", result = { sanity = 2, willpower = 1, setFlags = { "wl_frank_pen" }, log = "You did, and the year after. He says it's the first time anyone's written back on the day. His handwriting gets shakier every year. He still writes." } },
			{ label = "Read it twice and keep it", result = { sanity = 1, log = "He'd written about a school bus, and a shield, and forty-one children, and a dog. You read it twice. You'll read it again on the day next year." } },
		},
	},
	{
		id = "wl_ec_bori_retires", title = "Bori Retires", weight = 4, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 6, flags = { "met_npc_gyumin_in" }, notFlags = { "gone_npc_gyumin_in" } },
		text = "Bori, the scruffy search dog of <N:npc_gyumin_in>'s Gate-response unit, is retiring after more rescues than anyone on the unit can count. The fire station is holding a party. There's a cake shaped like a bone, a certificate, and a queue of people Bori once found under rubble, waiting to say thank you.",
		codex = "lx_orgs_response",
		choices = {
			{ label = "Go to the party", result = { sanity = 5, log = "She sat on everyone's feet, one at a time, very seriously. <N:npc_gyumin_in> cried all the way through his speech and blamed the cake." } },
			{ label = "Send a toy for her retirement", result = { sanity = 2, charisma = 1, log = "She destroyed it in four minutes, the photograph showed. <N:npc_gyumin_in> wrote: 'Best day of her career.'" } },
		},
	},
	{
		id = "wl_ec_geonwoo_squad", title = "The Squad's Coffee, Again", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 6, flags = { "met_npc_geonwoo_ham" }, notFlags = { "gone_npc_geonwoo_ham" } },
		text = "At a cordon on the other side of the city, years after you met him, <N:npc_geonwoo_ham> is handing out paper cups of coffee from the rapid-response squad's tent, in the same grey jacket. It's still the worst coffee you've ever had. He still remembers your name.",
		codex = "lx_orgs_response",
		choices = {
			{ label = "Drink it with him again", result = { sanity = 3, willpower = 1, log = "He told you the squad's had three new recruits this year who came because someone told them it was where nobody asks what a Gate is worth. 'Word gets round,' he said, and refilled your cup without asking." } },
			{ label = "Bring the squad better coffee next time", result = { charisma = 2, money = -1, log = "You came back with a flask of good coffee. The squad drank it all. Then they went back to their own, which they'd missed, apparently." } },
		},
	},
})
