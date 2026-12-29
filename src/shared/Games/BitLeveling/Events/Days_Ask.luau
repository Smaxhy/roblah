--[[
	DAYS: PEOPLE WHO ASK (BitLeveling, ORIGINAL GAME CONTENT). The city comes to your door: a
	farmer with a hole in his field, a shrine keeper's lights, fishers with torn nets, a school
	with a hum in its roof (on a Sunday, the building empty), a letter from a child about a cat,
	a rich man who wants a trophy, a convoy, a festival that wants a famous face on its stage.
	A civilian gets asked too. And the people closest to you: the family that matters (a
	birthday on a Gate day, a sibling's better rank, a child who wants to be a Hunter, a parent
	growing old), a home of your own (owns_home, set by Engine/Market when you move in) and a
	guild of your own (gd_member, Guilds.luau).

	Built with Events/Npc_Kit.luau (Kit.world). {mother} {father} {sibling} {child} {grandparent}
	are the life's own (each card asks for the person it names). Every card comes once in a life.
	Danger only for adults; every name here is the game's own.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	-- ── people asking you to hunt ─────────────────────────────────────────
	{
		id = "dq_ask_farm_burrow", title = "A Hole in the Barley", weight = 5, once = true, tags = { "hunter", "people" },
		when = { form = K.LOW, minAge = 17, minYear = 2 },
		text = "Farmer Odo Brannick drove three hours to find you. Something has dug a burrow under his barley, and every night another row is gone. 'The Association says it's too small for them,' he says.",
		choices = {
			{ label = "Drive out and hunt it", clash = K.monster(1, 0.8, "a burrowing mana mole", "agility"),
				win = { money = 1, charisma = 2, log = "A mole as big as a dog, with crystal claws. Odo paid you in sacks of flour and called you 'the young one' for years." },
				lose = { vitality = K.hurt(1, 0.4), log = "It dragged you halfway down its tunnel before you got loose. A local team finished it. Odo still sent flour." } },
			{ label = "Find him a cheaper team", result = { intelligence = 1, charisma = 1, log = "You found him two E-ranks who work for eggs and bread. Everyone was happy." } },
		},
	},
	{
		id = "dq_ask_shrine_lights", title = "Lights at the Hill Shrine", weight = 4, once = true, tags = { "hunter", "strange" },
		when = { form = HUNTERS, minAge = 18, minYear = 3 },
		text = "Keeper Sefa Moll of the old hill shrine asks you to come at night. Little lights drift between the stones after dark. The visitors have stopped coming. She bows and asks you to make them go.",
		choices = {
			{ label = "Watch them first", clash = chk("intelligence", 2, 3, 2, "the drifting lights"),
				win = { sanity = 3, luck = 2, log = "Mana wisps, harmless, drawn to the old bells. Sefa put up a sign: SEE THE WISPS. The visitors came back, more of them." },
				lose = { sanity = -1, log = "You watched all night and learned nothing. Then they were gone, on their own, as if they'd been bored of you." } },
			{ label = "Clear them out", result = { money = 1, willpower = 1, log = "They popped like soap bubbles. Sefa paid you. The shrine was very quiet after that. Maybe too quiet." } },
		},
	},
	{
		id = "dq_ask_school_roof", title = "The Hum in the Roof", weight = 4, once = true, tags = { "hunter", "school" },
		when = { form = HUNTERS, minAge = 18, minYear = 2 },
		text = "The head teacher of Larkfield School calls. Something hums in the roof, and the lights flicker. She's closed the school for Sunday so you can look. 'The children think it's a dragon,' she says.",
		choices = {
			{ label = "Climb up and look", clash = K.monster(1, 0.6, "a nest of glass wasps", "agility"),
				win = { money = 1, charisma = 2, log = "A nest of glass wasps, gone by noon. On Monday the children had drawn you fighting a dragon. You kept the drawing." },
				lose = { vitality = K.hurt(1, 0.3), log = "Stung on both arms. You got the nest out in the end, and the school nurse wrapped you up with great care." } },
			{ label = "Seal it and call a team", result = { intelligence = 1, log = "You taped every gap, and a nest team came on Monday night. The school opened on time." } },
		},
	},
	{
		id = "dq_ask_harbour_nets", title = "Cut Nets", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = K.D_UP, minAge = 18, minYear = 3 },
		text = "The fishers at Gullwater harbour find their nets cut every morning, clean, as if by a knife. Their leader, Brisa Tolland, asks you to sit out on a boat one night and see what does it.",
		choices = {
			{ label = "Sit out on the boat", clash = K.monster(2, 0.7, "a river eel with a blade fin", "agility"),
				win = { money = 2, charisma = 1, log = "An eel with a fin like a saw. The harbour had a party. You still get free fish if you go down there." },
				lose = { vitality = K.hurt(2, 0.4), log = "It pulled you in. The fishers pulled you out. Brisa's crew caught it themselves the next week, with a very big net." } },
			{ label = "Teach them a mana lamp trick", result = { intelligence = 2, log = "Eels hate mana light. A lamp on every net, and the cutting stopped. Brisa sends you a postcard each spring." } },
		},
	},
	{
		id = "dq_ask_lost_badge", title = "His Daughter's Badge", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 20, minYear = 4 },
		text = "An old man, Pell Garrow, waits for you at the Association door. His daughter was a Hunter. Her badge was lost when an old Gate site fell in. 'I know it's silly,' he says. 'I'd just like it back.'",
		choices = {
			{ label = "Search the old site", clash = chk("willpower", 2, 4, 2, "a whole hillside of rubble"),
				win = { sanity = 4, charisma = 2, log = "Three days of digging. Then a glint of metal. He held it in both hands and didn't say anything for a long time." },
				lose = { sanity = 1, log = "You never found it. He said thank you anyway, and brought you tea every week after." } },
			{ label = "Sit and hear about her", result = { sanity = 2, charisma = 1, log = "He talked for two hours. By the end you felt you knew her. He said that was better than the badge." } },
		},
	},
	{
		id = "dq_ask_trophy_client", title = "A Trophy for the Wall", weight = 4, once = true, tags = { "hunter", "work" },
		when = { form = K.CD_UP, minAge = 20, minYear = 4 },
		text = "Viktor Saile, a collector in a very nice coat, wants a silverhorn's horn for his wall. Silverhorns graze in the breach park and hurt nobody. He offers a lot of money.",
		choices = {
			{ label = "Take the job", result = { money = 4, sanity = -3, log = "The money was good. You didn't look at the horn again. You don't go to the breach park any more." } },
			{ label = "Say no", result = { willpower = 2, sanity = 1, log = "He found someone else, but not for a year, and not from your city. You made sure of that." } },
			{ label = "Report him", clash = chk("intelligence", 2, 4, 2, "a collector with lawyers"),
				win = { charisma = 2, willpower = 1, log = "The park is a protected place now. There's a sign. A silverhorn ate the sign. Nobody minds." },
				lose = { money = -1, log = "His lawyers made it go away. The silverhorns are still there, though, so maybe you won anyway." } },
		},
	},
	{
		id = "dq_ask_small_guild", title = "Three Hunters and a Big Job", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = K.MID, minAge = 20, minYear = 3 },
		text = "The Bent Nail is a guild of three Hunters and one van. They've taken a job too big for them and they know it. Their leader, Coll Varga, asks you to come along for a fair share.",
		choices = {
			{ label = "Go with them", clash = K.monster(3, 0.6, "a C-rank Gate's warden", "strength"),
				win = { money = 3, charisma = 2, log = "Five hours, one dented van, a clean clear. They painted your name on the van door." },
				lose = { vitality = K.hurt(3, 0.3), money = 1, log = "It went badly, but everyone walked out. Coll split the pay four ways anyway." } },
			{ label = "Tell them to pass on it", result = { intelligence = 1, log = "They passed. A bigger team took it and came out limping. Coll sent you a thank-you cake." } },
		},
	},
	{
		id = "dq_ask_cat_letter", title = "Dear Hunter", weight = 5, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 17, minYear = 2 },
		text = "A letter, in big pencil letters: 'Dear Hunter, my cat Biscuit ran into the park where the Gate was. Please find her. I put in a coin.' There is a coin taped to the bottom.",
		choices = {
			{ label = "Go and look", clash = chk("luck", 2, 3, 2, "a park full of hiding places"),
				win = { sanity = 4, charisma = 2, log = "Biscuit was up a tree, fat and cross. You brought her home. The next letter had a drawing of you with a cape." },
				lose = { sanity = 1, log = "You looked until dark. Biscuit came home by herself the next day. You got a thank-you letter anyway." } },
			{ label = "Write back", result = { charisma = 2, log = "You wrote back with three tips for finding cats. The coin is still taped to your fridge." } },
		},
	},
	{
		id = "dq_ask_crystal_convoy", title = "The Night Convoy", weight = 4, once = true, tags = { "hunter", "work" },
		when = { form = K.HIGH, minAge = 22, minYear = 4 },
		text = "The Association needs a high rank on a convoy of crystal trucks crossing the long bridge at night. Crystals call to monsters. 'Probably a quiet night,' says the officer, not looking at you.",
		choices = {
			{ label = "Ride on the first truck", clash = K.monster(4, 0.6, "night hounds drawn to the crystals", "strength"),
				win = { money = 4, willpower = 2, log = "They came at the middle of the bridge. They didn't reach the trucks. The drivers bought you breakfast." },
				lose = { vitality = K.hurt(4, 0.3), money = 2, log = "One truck lost its back doors and half its load. The rest got across. So did you, just." } },
			{ label = "Plan the route instead", result = { intelligence = 2, money = 2, log = "You sent them by the old tunnel, under the river. Not one hound. The officer looked very relieved." } },
		},
	},
	{
		id = "dq_ask_festival_stage", title = "Stand on the Stage", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = { "hunter_a", "hunter_s" }, minAge = 22, minYear = 3 },
		text = "The river festival is the first big crowd since last year's break. The mayor's office asks you to stand on the stage, just stand there, so people feel safe enough to come.",
		choices = {
			{ label = "Stand there all night", result = { charisma = 3, sanity = -1, log = "Eight hours of waving. A hundred photos. Not one siren. The city came out, and that was the point." } },
			{ label = "Walk in the crowd instead", result = { sanity = 3, charisma = 1, log = "You ate skewers and watched the boats like anyone. People nodded at you. It felt better than a stage." } },
			{ label = "Say you're busy", result = { willpower = 1, charisma = -2, log = "The crowd was small that year. The papers said so, and said why." } },
		},
	},
	{
		id = "dq_ask_civilian_guide", title = "The Hunters Need a Guide", weight = 4, once = true, tags = { "people", "work" },
		when = { form = "human", minAge = 20, minYear = 3 },
		text = "A Gate has opened deep in the old Dunmore subway, and the team sent in doesn't know the tunnels. You grew up next to them. Their leader asks if you can help, from a safe distance.",
		choices = {
			{ label = "Draw them a map", result = { intelligence = 2, log = "Every turn, every flooded bit, every ladder. They cleared it in an hour and framed your map." } },
			{ label = "Lead them to the edge", clash = chk("agility", 2, 3, 2, "dark, wet tunnels"),
				win = { charisma = 2, willpower = 2, log = "You walked them to the last safe platform, then waited. They came back and shook your hand, one by one." },
				lose = { sanity = -2, log = "A sound in the dark and you froze. They walked you back up and went in with your directions. No shame in it." } },
		},
	},
	{
		id = "dq_ask_rude_hunter", title = "The One Who Laughed", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 19, minYear = 3 },
		text = "Garro Venn laughed at your rank at the Association once, loudly. Now he's on the phone. His team's healer is sick, they're stuck at a Gate's door, and you're the only one who picked up.",
		choices = {
			{ label = "Go and help", clash = K.monster(2, 0.6, "the Gate's door guards", "willpower"),
				win = { charisma = 3, log = "You got them out. Garro bought you dinner and apologised, quietly, three times." },
				lose = { vitality = K.hurt(2, 0.3), charisma = 1, log = "Hard going, but everyone came home. Garro doesn't laugh at anyone's rank now." } },
			{ label = "Send them to someone else", result = { willpower = 1, log = "You gave him three numbers. He said thanks, stiffly. It was fair." } },
		},
	},

	-- ── the family that matters ───────────────────────────────────────────
	{
		id = "df_mother_birthday", title = "{mother}'s Birthday", weight = 8, once = true, tags = { "family", "hunter" },
		when = { hasRelation = "mother", form = HUNTERS, minAge = 18, minYear = 2 },
		text = "It's {mother}'s birthday dinner tonight. It's also the night the Association calls: a Gate, paid well, two hours away. Your phone and the cake are both waiting.",
		choices = {
			{ label = "Go to dinner", result = { relationBond = { kind = "mother", amount = 10 }, sanity = 2, log = "You were there when the candles went out. Another Hunter took the Gate. It was fine." } },
			{ label = "Take the Gate", result = { money = 2, relationBond = { kind = "mother", amount = -6 }, log = "Good pay. Your slice of cake was in the fridge when you got back, with a sticky note." } },
			{ label = "Try to do both", clash = K.monster(2, 0.6, "a Gate you have to clear fast", "agility"),
				win = { money = 1, relationBond = { kind = "mother", amount = 8 }, log = "In, out, and back for dessert. {mother} saw the mud on your boots and laughed." },
				lose = { vitality = K.hurt(2, 0.3), relationBond = { kind = "mother", amount = -2 }, log = "You got there after the cake, wrapped in a bandage. {mother} made you a plate anyway." } },
		},
	},
	{
		id = "df_father_bike", title = "{father}'s Garage", weight = 6, once = true, tags = { "family" }, era = "any",
		when = { hasRelation = "father", minAge = 13, maxAge = 17 },
		text = "{father} finds you staring at your broken bike. 'Come on,' they say, and open the garage. There are tools in there you didn't know you owned.",
		choices = {
			{ label = "Fix it together", result = { relationBond = { kind = "father", amount = 8 }, intelligence = 1, log = "Two hours, oil everywhere, one bike that works. They showed you every step and told you old stories." } },
			{ label = "Ask them to do it", result = { relationBond = { kind = "father", amount = 3 }, log = "They did it in ten minutes. You watched. Next time you'll try." } },
		},
	},
	{
		id = "df_sibling_rank_gap", title = "A Higher Card", weight = 6, once = true, tags = { "family", "rankday" },
		when = { hasRelation = "sibling", minAge = 13, maxAge = 25, minYear = 2 },
		text = "{sibling}'s Rank Day card came back higher than yours. At dinner, nobody knows what to say. {sibling} keeps looking at you.",
		choices = {
			{ label = "Say well done, and mean it", result = { relationBond = { kind = "sibling", amount = 10 }, willpower = 1, log = "They hugged you hard. Later they said they'd been scared you'd hate them." } },
			{ label = "Train harder", result = { strength = 2, relationBond = { kind = "sibling", amount = 2 }, log = "Every morning, before school. {sibling} started coming too." } },
			{ label = "Go to your room", result = { relationBond = { kind = "sibling", amount = -6 }, sanity = -1, log = "A shut door, a quiet house. It took a while to get past it." } },
		},
	},
	{
		id = "df_grandparent_box", title = "A Box From Before", weight = 6, once = true, tags = { "family" }, era = "any",
		when = { hasRelation = "grandparent", minAge = 12, maxAge = 30 },
		text = "{grandparent} pulls an old box from under the bed. Inside: tickets, photos, a camera, a map of the city from before there were Gates. 'You should have these,' they say.",
		choices = {
			{ label = "Ask about every photo", result = { relationBond = { kind = "grandparent", amount = 10 }, intelligence = 1, log = "It took all afternoon. You wrote the names on the back of each one, so they won't be lost." } },
			{ label = "Take the old camera", result = { relationBond = { kind = "grandparent", amount = 5 }, charisma = 1, luck = 1, log = "It still works. Your first photo with it was of {grandparent}, laughing." } },
		},
	},
	{
		id = "df_child_wants_hunter", title = "{child} Wants to Be a Hunter", weight = 8, once = true, tags = { "family", "hunter" },
		when = { hasRelation = "child", form = HUNTERS, minAge = 32, minYear = 3 },
		text = "{child} comes home wearing a cardboard sword. 'I'm going to be a Hunter like you,' they say. 'Will you teach me?'",
		choices = {
			{ label = "Teach them the basics", result = { relationBond = { kind = "child", amount = 8 }, strength = 1, log = "Running, stretching, how to fall safely. No swords until Rank Day. They didn't mind." } },
			{ label = "Tell them the truth", result = { relationBond = { kind = "child", amount = 4 }, sanity = 1, log = "The hard parts, gently. They listened and said, 'I still want to.' You were proud and scared." } },
			{ label = "Say no", result = { relationBond = { kind = "child", amount = -6 }, log = "They put the sword in a drawer. It's still there. They didn't ask again." } },
		},
	},
	{
		id = "df_dinner_call", title = "The Call at Dinner", weight = 6, once = true, tags = { "family", "hunter" },
		when = { hasRelation = "father", form = HUNTERS, minAge = 20, minYear = 2 },
		text = "Sunday dinner at {father}'s. Halfway through the soup, your phone buzzes: a break across the city, every Hunter nearby wanted. {father} puts their spoon down.",
		choices = {
			{ label = "Go", clash = K.monster(2, 0.7, "a break's loose monsters", "strength"),
				win = { money = 1, relationBond = { kind = "father", amount = 4 }, log = "Back for pudding. {father} had kept it warm and didn't ask questions." },
				lose = { vitality = K.hurt(2, 0.4), relationBond = { kind = "father", amount = 4 }, log = "You came back late, bandaged. {father} drove you home and didn't say a word, just held your hand." } },
			{ label = "Let others take it", result = { relationBond = { kind = "father", amount = 6 }, sanity = -1, log = "You stayed. The news said it went fine. You checked your phone all through pudding." } },
		},
	},
	{
		id = "df_mother_older", title = "{mother} Is Slowing Down", weight = 6, once = true, tags = { "family" }, era = "any",
		when = { hasRelation = "mother", minAge = 40 },
		text = "{mother} doesn't say anything, but the stairs take longer now, and the garden has gone wild. You notice the shopping in bags by the door, waiting for someone.",
		choices = {
			{ label = "Move closer", requires = { min = { money = 2 } }, result = { money = -2, relationBond = { kind = "mother", amount = 12 }, sanity = 1, log = "Ten minutes away now. You do the shopping on Saturdays and stay for tea." } },
			{ label = "Visit every Sunday", result = { relationBond = { kind = "mother", amount = 7 }, log = "Every Sunday, rain or Gate. The garden is coming back." } },
			{ label = "Pay for help", requires = { min = { money = 3 } }, result = { money = -3, relationBond = { kind = "mother", amount = 3 }, log = "A helper comes three times a week. {mother} says she's nice, but she'd rather see you." } },
		},
	},
	{
		id = "df_sibling_association_job", title = "{sibling} Gets a Job", weight = 6, once = true, tags = { "family", "work" },
		when = { hasRelation = "sibling", minAge = 20, minYear = 3 },
		text = "{sibling} got a job at the Association: the office that sorts Gate reports. 'I'll see every Gate before you do,' they say. 'Be nice to me.'",
		choices = {
			{ label = "Take them out to celebrate", requires = { min = { money = 1 } }, result = { money = -1, relationBond = { kind = "sibling", amount = 8 }, log = "Noodles, too many, and a toast to the paperwork that keeps the city safe." } },
			{ label = "Ask for inside tips", result = { relationBond = { kind = "sibling", amount = -2 }, intelligence = 1, log = "'Absolutely not,' they said. Then, later, quietly: 'Stay off the east side this week.'" } },
		},
	},
	{
		id = "df_family_photo", title = "The Family Photo", weight = 6, once = true, tags = { "family" }, era = "any",
		when = { hasRelation = "mother", minAge = 25 },
		text = "{mother} has booked a photographer, and everyone has to be there. Matching jumpers have been mentioned. There is no way out.",
		choices = {
			{ label = "Wear the jumper", result = { relationBond = { kind = "mother", amount = 8 }, sanity = 2, log = "You all look silly and happy. It's on every wall in the house now." } },
			{ label = "Pull faces in every photo", result = { relationBond = { kind = "mother", amount = 3 }, charisma = 1, log = "They used the one where you're pulling a face. Everyone says it's the best one." } },
		},
	},

	-- ── a home of your own ────────────────────────────────────────────────
	{
		id = "dh_home_window_garden", title = "A Garden on the Sill", weight = 6, once = true, tags = { "home", "self" }, era = "any",
		when = { flags = { "owns_home" }, minAge = 18 },
		text = "Your new place has a window that gets the morning sun. A neighbour leaves a box of seedlings at your door with a note: 'These need a home too.'",
		choices = {
			{ label = "Grow them", result = { sanity = 4, log = "Basil, tomatoes, one stubborn pepper. You talk to them. They seem to like it." } },
			{ label = "Give them to the neighbour's kids", result = { charisma = 2, log = "The kids were thrilled. Now there's a whole garden in the courtyard, and they named a tomato after you." } },
		},
	},
	{
		id = "dh_home_storm_leak", title = "Drip, Drip, Drip", weight = 6, once = true, tags = { "home" }, era = "any",
		when = { flags = { "owns_home" }, minAge = 18 },
		text = "A big storm in the night, and now there's water running down your kitchen wall. The roofer can come in two weeks. The drip is getting faster.",
		choices = {
			{ label = "Fix it yourself", clash = chk("strength", 2, 3, 2, "a slippery roof"),
				win = { intelligence = 1, sanity = 2, log = "A ladder, a tarp, a lot of tape. It held until the roofer came. They said it was good work." },
				lose = { money = -1, log = "You slid, caught the gutter and climbed down. You paid for the fast roofer after all." } },
			{ label = "Pay the fast roofer", requires = { min = { money = 1 } }, result = { money = -1, sanity = 1, log = "Fixed by lunch. Expensive, but your kitchen is dry." } },
		},
	},
	{
		id = "dh_home_late_neighbour", title = "The Neighbour Who Trains at Night", weight = 6, once = true, tags = { "home", "people" },
		when = { flags = { "owns_home" }, minAge = 18, minYear = 2 },
		text = "Thump. Thump. Thump. At three in the morning. The neighbour upstairs is a new Hunter, and they train when they can't sleep.",
		choices = {
			{ label = "Knock and talk", result = { charisma = 2, sanity = 1, log = "They hadn't slept well since their first Gate. You talked till dawn. Now they train in the park, at a normal hour." } },
			{ label = "Buy earplugs", result = { sanity = -1, money = -1, log = "The earplugs helped a bit. The thumping stopped by itself in spring." } },
			{ label = "Train with them", requires = { form = HUNTERS }, result = { strength = 2, sanity = -1, log = "Tired every morning, stronger every month. You're friends now, sore ones." } },
		},
	},
	{
		id = "dh_home_dinner_party", title = "Everyone at Yours", weight = 6, once = true, tags = { "home", "people" }, era = "any",
		when = { flags = { "owns_home" }, minAge = 22 },
		text = "Your friends have decided your place is the place to eat this year. Twelve people are coming. You own six chairs and one big pot.",
		choices = {
			{ label = "Cook it all", clash = chk("intelligence", 2, 3, 2, "a recipe for twelve"),
				win = { charisma = 3, sanity = 2, log = "Too much food, not enough chairs, nobody minded. They want to come back next year." },
				lose = { charisma = 1, money = -1, log = "The soup burned. You ordered in. It was still a good night." } },
			{ label = "Everyone brings a dish", result = { charisma = 2, sanity = 1, log = "Eleven dishes, four of them the same salad. A great night anyway." } },
		},
	},

	{
		id = "dh_home_forge_bench", title = "The Bench in the Back Room", weight = 6, once = true, tags = { "home", "hunter" },
		when = { flags = { "owns_home" }, form = HUNTERS, minAge = 18, minYear = 2 },
		text = "Your new place came with a forge bench in the back room, cold and dusty. The last owner left a note on it: 'She pulls a little to the left. Be patient with her.'",
		choices = {
			{ label = "Light it and practise", clash = chk("intelligence", 2, 3, 2, "an old bench with a mind of its own"),
				win = { strength = 1, intelligence = 2, log = "She does pull to the left. Once you knew that, your edges came out straight. You left a note of your own under the first." },
				lose = { money = -1, log = "A cracked blank and a scorched sleeve. You got a smith in to show you how she likes to be fired." } },
			{ label = "Clean it and leave it", result = { sanity = 2, log = "You oiled the tools and hung them up. One day. For now it's a nice thing to look at." } },
		},
	},

	-- ── the auction, the road, and later on ───────────────────────────────
	{
		id = "dq_auction_heirloom", title = "Buy It Back", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = K.CD_UP, minAge = 20, minYear = 4 },
		text = "Neri Ashdown stops you outside the auction house. Her grandfather's old Hunter blade is in today's sale; the family sold it in a hard year. She can't bid. She asks if you will, for her.",
		choices = {
			{ label = "Bid for her", requires = { min = { money = 3 } }, result = { money = -3, charisma = 3, sanity = 2, log = "You won it on the last call. She paid you back over two years, a little every month, and never missed one." } },
			{ label = "Bid and haggle after", clash = chk("charisma", 2, 4, 2, "a collector who wants it too"),
				win = { money = -1, charisma = 2, log = "You talked the other bidder down in the corridor before the lot came up. It went for almost nothing. Neri cried." },
				lose = { charisma = 1, log = "The collector wouldn't budge and the price went too high. You got Neri his name, so she can ask him herself." } },
			{ label = "Say you can't", result = { sanity = -1, log = "She nodded like she'd expected it. You thought about it all week." } },
		},
	},
	{
		id = "dr_road_trip", title = "The Long Road", weight = 3, once = true, tags = { "people", "life" }, era = "any",
		when = { minAge = 19, maxAge = 45 },
		text = "Three friends, one old car, two weeks, and a map with a line drawn on it to the far coast. Everyone has saved up. Someone has to say yes first.",
		choices = {
			{ label = "Say yes first", requires = { min = { money = 1 } }, result = { money = -1, sanity = 5, charisma = 2, log = "A flat tyre, a wrong turn, a sunrise over the sea. You still have the map, with everyone's notes on it." } },
			{ label = "Offer to drive", clash = chk("agility", 2, 3, 2, "mountain roads in the rain"),
				win = { sanity = 4, agility = 1, log = "You drove every mile. They made you a crown out of a crisp packet." },
				lose = { money = -1, sanity = 2, log = "A ditch, a tow truck, a very long day. It became the best story of the trip." } },
			{ label = "Stay and work", result = { money = 1, sanity = -2, log = "The photos came in every night. You looked at them on your break." } },
		},
	},
	{
		id = "df_top_marks_offer", title = "A Letter About Your Marks", weight = 8, once = true, tags = { "school", "self" }, era = "any",
		when = { flags = { "dy_teen_top_marks" }, minAge = 17, maxAge = 20 },
		text = "Because of your exam marks, the Westmere Institute offers you a free place to study. It's far away, and the Gates won't wait for you to finish.",
		choices = {
			{ label = "Take the place", result = { intelligence = 4, money = -1, log = "Four years of books, cheap noodles and late nights. You came back knowing how to think." } },
			{ label = "Study at night instead", result = { intelligence = 2, willpower = 2, log = "Work by day, books by night. Slower, harder, but you never stopped." } },
			{ label = "Turn it down", result = { willpower = 1, log = "You framed the letter. Some days you look at it and wonder." } },
		},
	},

	-- ── a guild of your own ───────────────────────────────────────────────
	{
		id = "dg_guild_loot_vote", title = "The Loot Vote", weight = 5, once = true, tags = { "hunter", "people" },
		when = { flags = { "gd_member" }, form = HUNTERS, minAge = 18 },
		text = "Your guild is arguing about the loot. Split it the same for everyone, or by who did the most? The vote is tonight, and both sides want your voice.",
		choices = {
			{ label = "Same for everyone", result = { charisma = 2, money = -1, log = "It passed. The new ones cheered. A few of the old hands grumbled, then stayed." } },
			{ label = "By who did the most", result = { money = 1, charisma = -1, log = "It passed, narrowly. Two of the newest left the next month." } },
			{ label = "Find a middle way", clash = chk("charisma", 2, 4, 2, "a room of tired Hunters"),
				win = { charisma = 3, intelligence = 1, log = "A base share for all, a bonus for the front line. Both sides clapped. Somebody wrote it on the wall." },
				lose = { sanity = -1, log = "Two hours, no deal, and pizza on the floor. They'll vote again next month." } },
		},
	},
	{
		id = "dg_guild_friend_leaves", title = "A Guildmate Moves On", weight = 5, once = true, tags = { "hunter", "people" },
		when = { flags = { "gd_member" }, form = HUNTERS, minAge = 19 },
		text = "Tamsin Orlo, who joined the guild the same week you did, has an offer from a much bigger guild. She asks you, before anyone else, what she should do.",
		choices = {
			{ label = "Tell her to go", result = { charisma = 2, sanity = -1, log = "She went. She still calls after every big raid. 'Your guild was better,' she says, every time." } },
			{ label = "Ask her to stay", clash = chk("charisma", 2, 3, 2, "a very good offer"),
				win = { charisma = 2, log = "She stayed. 'Money isn't everything,' she said, and then asked for a raise." },
				lose = { sanity = -1, log = "She went. She left her old helmet on your locker, with a note: 'For luck.'" } },
		},
	},
	{
		id = "dg_guild_teach_night", title = "Teach the New Ones", weight = 5, once = true, tags = { "hunter", "work" },
		when = { flags = { "gd_member" }, form = K.CD_UP, minAge = 22 },
		text = "Your guild's newest members are brave and know nothing. The guild head asks if you'll take a training night: how to stand, how to watch a door, how to run.",
		choices = {
			{ label = "Teach them properly", result = { willpower = 2, charisma = 2, log = "Three hours, ten bruised knees, everyone better. One of them still calls you 'Coach'." } },
			{ label = "Tell them your mistakes", result = { sanity = 2, charisma = 1, log = "Every one, the funny ones and the bad ones. They listened better than to any lesson." } },
		},
	},

	-- ── growing old ───────────────────────────────────────────────────────
	{
		id = "do_old_academy_talk", title = "A Talk at the Academy", weight = 5, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 58, minYear = 4 },
		text = "The Hunter academy asks you to speak to its new class. Rows of young faces, new licences in their pockets, waiting to hear what it was like.",
		choices = {
			{ label = "Tell them how to stay alive", result = { intelligence = 1, charisma = 2, log = "Watch the door, trust your team, know when to run. A few of them wrote it on their hands." } },
			{ label = "Tell them a good story", result = { charisma = 3, sanity = 1, log = "The one about the goblin and the bus. They laughed, then asked a hundred questions." } },
		},
	},
	{
		id = "do_old_bench_chess", title = "Chess in the Park", weight = 5, once = true, tags = { "people" }, era = "any",
		when = { minAge = 60 },
		text = "There's an old man at the park bench with a chessboard, every morning. Today he looks up and waves you over. 'You look like someone who can lose gracefully,' he says.",
		choices = {
			{ label = "Play him", clash = chk("intelligence", 2, 4, 2, "an old man who never loses"),
				win = { intelligence = 2, sanity = 3, log = "You won! He laughed until he coughed. Same time tomorrow, he said. You go most days now." },
				lose = { sanity = 3, log = "You lost in twelve moves. He was delighted. You go most mornings now, and you're getting better." } },
			{ label = "Just watch", result = { sanity = 2, log = "You watched him beat four people. He told you their names and their whole lives between moves." } },
		},
	},
})
