--[[
	TALE: THE LAST STOP (five to ten; Tales.luau). You fall asleep on the number 14 and wake up where
	the buses sleep. A look round the empty bus, a talk with Mrs. Cha, who drives it, and a ride home
	with the sign saying SORRY. And ten years on, the 14's very last run, or a small hand on a bell.
	How it can end: you've got the bell from the number 14, or you're the one who sees a small one home.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local CHA = T.who("Mrs. Cha", "Drives the number 14", 47, { figure = "feminine", hair = "k_bob", hairDye = "dark_brown", skin = "warm", eyes = "brown", eyeShape = "gentle", build = "broad", top = "uniform", topColor = "navy", bottom = "slacks", headwear = "none", extra = "none" })

return {
	T.card({
		id = "tl_bus_1", art = "night_bus", takesSlot = true,
		when = { minAge = 5, maxAge = 10 },
		title = "Where the Buses Sleep",
		text = "You only shut your eyes for a minute. Now the number 14 is dark, and it isn't moving. There are forty other buses outside, all asleep in rows. There's nobody on this one but you.",
		play = {
			kind = "look", most = 2, dark = true, line = "Look round. The big torch outside is coming this way.",
			spots = {
				{ id = "bell", name = "The bell", at = { -4, 1.8 }, prop = "bell", say = "It still works. It goes DING in an empty bus, and all the other buses seem to listen." },
				{ id = "seat", name = "The front seat", at = { 4, 0.6 }, prop = "coat", say = "The driver's cardigan. There's a crossword in the pocket with one word left. Six letters: 'Where you belong.'" },
				{ id = "bag", name = "Lost things", at = { -1.4, 0.5 }, prop = "bag", say = "A box of what people leave behind. Eleven gloves, one flute, somebody's birthday cake with no name on it." },
				{ id = "sign", name = "The sign", at = { 1.4, 1.6 }, prop = "sign", say = "There's a handle. You turn it. The front of the bus stops saying 14 and says NOT IN SERVICE. Then it says SORRY." },
			},
		},
		choices = {
			{ label = "Hide under the back seat", result = { agility = 1, sanity = -2, log = "You were very good at it. She looked for twenty minutes. She only found you because you'd fallen asleep again, and you snore.", trigger = "tl_bus_2" } },
			{ label = "Ring the bell", found = "bell", result = { willpower = 1, luck = 1, log = "DING. The torch outside stopped dead. 'We're shut,' said somebody. DING, you said.", setFlags = { "tl_bus_rang" }, trigger = "tl_bus_2" } },
			{ label = "Write in the last word", found = "seat", result = { intelligence = 2, log = "You wrote it in wax crayon. It was the only thing you had. It fitted, if you made the letters small. You were still holding the crossword when the door opened.", setFlags = { "tl_bus_word" }, trigger = "tl_bus_2" } },
			{ label = "Make the bus say SORRY", found = "sign", result = { charisma = 1, luck = 1, log = "You turned the handle until it said SORRY, and sat down under it. It seemed right. From outside, somebody started to laugh.", setFlags = { "tl_bus_sorry" }, trigger = "tl_bus_2" } },
		},
	}),
	T.card({
		id = "tl_bus_2", art = "night_bus",
		title = "Not In Service",
		text = "It's Mrs. Cha, who drives the 14. She's in her slippers. She's been driving since five this morning, and she'd just got her shoes off. She sits down across from you, with the torch between you like a small fire.",
		play = {
			kind = "talk", who = CHA, start = { { "tl_bus_word", "word" }, "a" },
			nodes = {
				word = { say = "'HOME'. That's four letters. You've put two of them in twice. ...I've been stuck on that one since Tuesday, you know.", mood = "smile", replies = {
					{ "'It fits if you make them small.'", to = "b", warm = 2 },
					{ "'What was it really?'", to = "b", warm = 1 },
				} },
				a = { say = "Well. You're not a glove. How far did you mean to go?", mood = "curious", replies = {
					{ "'Four stops.'", to = "b", warm = 1 },
					{ "'I'm not crying.'", to = "b", warm = 1 },
					{ "'I'm not allowed to talk to you.'", to = "c" },
				} },
				b = { say = "I missed my stop once. I was forty. I just went on sitting there. The driver never said a word. He only drove me back.", mood = "soft", replies = {
					{ "'Why did you go on sitting there?'", to = "d", warm = 2 },
					{ "'Will you drive me back?'", ends = 1 },
				} },
				c = { say = "Quite right. Then I'll talk to the bus. Bus, there's somebody here who ought to be in bed. What do you think?", mood = "smile", replies = {
					{ "(Ring the bell. Once.)", ends = 1 },
					{ "'The bus thinks you should ring my house.'", ends = 3 },
				} },
				d = { say = "It was the day after the siren. I didn't want to get home and find out. ...They were all right. They were having soup. I started driving that spring.", mood = "sad", replies = {
					{ "'Can I hold the wheel?'", ends = { { 3, 2 }, { -9, 1 } } },
					{ "'I expect they were worried about you.'", ends = 1 },
				} },
			},
		},
		choices = {
			{ label = "A whole bus, just for you", result = { luck = 1, sanity = 3, log = "She rang your house first. Then she drove the 14 through the empty city with every light on. She opened the doors at every stop, and waited, because that's the rule. Nobody got on. At yours, everybody you know was standing in the road.", page = "A number 14 bus once ran across the whole city with nobody on it but you.", setFlags = { "tl_bus_fare" }, schedule = { event = "tl_bus_3", inYears = 11 } } },
			{ label = "You steered it, a bit", result = { agility = 1, willpower = 1, sanity = 3, log = "She rang your house, and then she let you hold the wheel. She had it too, lower down, but she never said so. The two of you took a forty-seat bus round the yard, twice. 'Once more?' said Mrs. Cha.", page = "You once drove a number 14 bus, twice round the yard. Nobody believes you.", setFlags = { "tl_bus_fare", "tl_bus_wheel" }, schedule = { event = "tl_bus_3", inYears = 11 } } },
			{ label = "They came to fetch you", result = { intelligence = 1, sanity = 1, log = "They came in a taxi, in pajamas, and held you so hard that your feet left the ground. You looked back. Mrs. Cha was putting her shoes on again. It was nearly five.", page = "You fell asleep on a bus, and woke up where the buses sleep.", schedule = { event = "tl_bus_4", inYears = 12 } } },
		},
	}),
	T.card({
		id = "tl_bus_3", art = "bus",
		when = { flags = { "tl_bus_fare" } },
		title = "The 14's Last Run",
		text = "They're putting in a tram. There's a notice at the stop: LAST NUMBER 14, TONIGHT, 11:40. When it comes, it's got every light on, and it's empty. Mrs. Cha's hair has gone white. She opens the door, and looks at you, and waits, because that's the rule.",
		play = { kind = "hands", how = "hold", stat = "willpower", level = 1, seconds = 8, skin = "door", line = "One more stop. Keep the bell down, so she can't close the doors.", button = "Hold", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "All the way to the end", result = { charisma = 1, sanity = 4, log = "You rode it to where the buses sleep. There was one word left in her crossword. She gave you the pencil. Then she got a screwdriver out of her cardigan, and you left with the bell.", page = "You rode the last number 14 to the end of the line. You've still got the bell.", setFlags = { "tl_k_fourteen" } } },
			{ label = "Twice round the yard, at midnight", result = { luck = 1, sanity = 3, log = "'It isn't on the route,' you said. 'What are they going to do?' said Mrs. Cha. 'Take away my bus?' All the other drivers came out in their slippers to watch it go round.", page = "On its last night, the number 14 went twice round the yard. It wasn't on the route." } },
			{ label = "She had to close the doors", result = { willpower = 1, sanity = 2, log = "You'd only wanted to say thank you. You said it to the glass. She turned the handle over her head. The bus went off up the hill with SORRY on the front of it, all lit up.", page = "The last number 14 went up the hill saying SORRY." } },
		},
	}),
	T.card({
		id = "tl_bus_4", art = "train",
		when = { notFlags = { "tl_bus_fare" } },
		title = "Four Stops",
		text = "It's the last train, and it's late, and you're worn out. Across from you there's a very small boy asleep with his mouth open. He's got a school bag, and he's got nobody. There's a label sewn on the bag. It was his stop four stops ago.",
		choices = {
			{ label = "Take him back, you and the guard", result = { charisma = 1, vitality = -1, sanity = 4, log = "He didn't wake up till the stairs. 'I'm not allowed to talk to you,' he told you both. 'Quite right,' you said, and talked to the bag. There were four people running up the road. You missed your own last train. It was a lovely walk.", page = "You once took a small boy four stops back. You talked to his bag." } },
			{ label = "Find the guard, and wait with him", result = { intelligence = 1, sanity = 2, log = "The guard had a flask, and a crossword. The boy had the lid. They came for him in a taxi, in pajamas. You knew just how that felt, and you looked at the timetable until it was over.", page = "You waited with a small boy on a platform till they came for him in pajamas." } },
			{ label = "Tell the guard and get off", result = { luck = -1, sanity = -2, log = "It was your stop, and you had work at six. You told the guard. He'll be all right, you thought, the whole way home, and at two in the morning, and at six.", page = "You told the guard about a boy on the last train. He'll have been all right." } },
		},
	}),
}
