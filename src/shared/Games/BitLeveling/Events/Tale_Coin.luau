--[[
	TALE: LOCKER 113 (school, fourteen to eighteen; needs the Gates; Tales.luau). There's a Gate at
	the back of your locker. It's as big as a coin, and somebody very small has moved into your shoe.
	A look round, a clock, then Inspector Bong with his form; and twelve years on, at three in the
	morning, a blue light in your kitchen, or only a very small drum.
	How it can end: they come back to show you what they built, or something taps on the other side.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local BONG = T.who("Inspector Bong", "The Association", 46, { figure = "masculine", hair = "k_buzz", hairDye = "jet", beard = "moustache", extra = "glasses", skin = "warm", eyes = "dark", build = "heavy", top = "suit", topColor = "navy", bottom = "slacks" })

return {
	T.card({
		id = "tl_coin_1", art = "school", takesSlot = true, gate = true,
		when = { minAge = 14, maxAge = 18 },
		title = "Locker 113",
		text = "There's a blue light round the edge of your locker door. At the back, behind your gym shoes, is a Gate. It's as big as a coin. Somebody very small has come out of it, and they're very angry about your socks.",
		play = {
			kind = "look", most = 2, line = "You've got till the bell. What do you look at?",
			spots = {
				{ id = "shoe", name = "Your gym shoe", at = { -3.4, 0.5 }, prop = "shoe", say = "Somebody has moved in. There's a flag stuck in the laces, as big as your thumbnail. When you lean closer, a tiny voice shouts something rude." },
				{ id = "lunch", name = "Your lunchbox", at = { -0.6, 0.5 }, prop = "lunchbox", say = "There's a spear in your sandwich. It's as long as a match. They've carried off all of the cheese, and they've left you the lettuce." },
				{ id = "gate", name = "The Gate", at = { 3, 0.7 }, prop = "crystal", say = "It hums. You put one eye to it. There's a whole sky in there, no bigger than a button, and it's snowing. Nobody in the shoe has got a coat on." },
			},
		},
		choices = {
			{ label = "Shut the door and lean on it", result = { willpower = 1, luck = 1, log = "You leaned on it with your whole back, and smiled at people. 'Why's your locker singing?' said a girl from the third year. It was singing.", trigger = "tl_coin_2" } },
			{ label = "Give them the whole sandwich", found = "lunch", result = { charisma = 1, sanity = 1, log = "It took eleven of them to carry it. The one with the biggest hat stopped, and bowed to you, and the hat fell off.", setFlags = { "tl_coin_fed" }, trigger = "tl_coin_2" } },
			{ label = "Give them a warm sock", found = "gate", result = { charisma = 1, sanity = 2, log = "You held out a sock. It was clean, more or less. There was a very long silence. Then there was a very small cheer.", setFlags = { "tl_coin_sock" }, trigger = "tl_coin_2" } },
			{ label = "Shout something rude back", found = "shoe", result = { strength = 1, sanity = 1, log = "There was a shocked silence in the shoe. Then somebody laughed. It sounded like a spoon in a cup.", setFlags = { "tl_coin_rude" }, trigger = "tl_coin_2" } },
		},
	}),
	T.card({
		id = "tl_coin_2", art = "school", gate = true,
		title = "Less Than E",
		text = "A man from the Association is coming down the row with a scanner. There's a Gate somewhere in this building, he says, and it's very, very small. He's at locker 109. Behind your back, somebody starts to drum.",
		play = { kind = "clock", seconds = 12, late = 4, line = "110. 111. He's humming to himself." },
		choices = {
			{ label = "'It's my stomach.'", result = { charisma = 2, log = "He held the scanner up to your stomach. It went off. 'You want to see somebody about that,' he said. Then your stomach shouted at him, and it wasn't your stomach.", setFlags = { "tl_coin_joke" }, trigger = "tl_coin_3" } },
			{ label = "Open it for him yourself", result = { willpower = 2, log = "You opened it. He bent down, with his hands on his knees. Eleven spears came up out of the shoe, all at once. 'Oh,' said the man from the Association. 'Oh, my.'", setFlags = { "tl_coin_told" }, trigger = "tl_coin_3" } },
			{ label = "Sing louder than the drum", result = { charisma = 1, sanity = -1, log = "You sang the school song. All of it. There are nine verses. By the fourth the drum had picked up the tune, and it was better at it than you were.", setFlags = { "tl_coin_joke" }, trigger = "tl_coin_3" } },
			{ label = "Say nothing at all", result = { sanity = -2, log = "'113,' he said. He waited. You moved over. There wasn't anything else to do.", trigger = "tl_coin_3" } },
		},
	}),
	T.card({
		id = "tl_coin_3", art = "hall", gate = true,
		title = "Monsters, Number Of",
		text = "Inspector Bong sits down on the floor of the corridor, in his good suit, so as to be the right height. He's got a form with him. There's a box on it that says MONSTERS, NUMBER OF.",
		play = {
			kind = "talk", who = BONG, start = { { "tl_coin_told", "told" }, { "tl_coin_joke", "joke" }, "a" },
			nodes = {
				told = { say = "You opened the door yourself. Most people shut it, and push. How long have they been in there?", mood = "curious", replies = {
					{ "'Since Tuesday. They like cheese.'", to = "b", warm = 1 },
					{ "'What happens to them now?'", to = "b", warm = 1 },
				} },
				joke = { say = "Twenty years, and that's the best one yet. I had a lady tell me once that it was her soup.", mood = "smirk", replies = {
					{ "'They aren't hurting anybody.'", to = "b", warm = 1 },
					{ "'It might still be my stomach.'", to = "b", warm = 1 },
				} },
				a = { say = "It says 'less than E'. I've never seen it say that. I didn't know that it could.", mood = "surprised", replies = {
					{ "'They aren't hurting anybody.'", to = "b", warm = 1 },
					{ "'Is it broken?'", to = "b" },
				} },
				b = { say = "The rule is that a Gate gets shut. It doesn't say how big. So. Monsters, number of?", mood = "tired", replies = {
					{ "'Eleven. They've got a flag.'", to = "c", warm = 1 },
					{ "'None. Put none.'", ends = 2 },
					{ "'Just shut it. It's eating my lunch.'", ends = 3 },
				} },
				c = { say = "Twenty years I've been shutting these. Nobody ever waved at me before.", mood = "soft", replies = {
					{ "'Let them go home first.'", ends = 1 },
					{ "'I could look after it.'", ends = { { 2, 2 }, { -9, 1 } } },
				} },
			},
		},
		choices = {
			{ label = "They went home first", result = { charisma = 1, sanity = 3, log = "You both lay on the floor and counted them through. Eleven. The one with the big hat went last, and pushed the flag into your hand. Then Inspector Bong shut the Gate with one finger, very gently, like a light.", page = "There was a Gate in your locker, as big as a coin. You saw all eleven of them home.", setFlags = { "tl_coin_home", "tl_k_flag" }, schedule = { event = "tl_coin_4", inYears = 12 } } },
			{ label = "He wrote NONE", result = { luck = 2, sanity = 2, log = "He wrote NONE, and he stamped it. 'It'll shut by itself on Friday,' he said. 'And don't give them any more cheese. They get ideas.' It shut on Friday. On Thursday there was a parade.", page = "There was a Gate in your locker, as big as a coin. The form says that there wasn't.", setFlags = { "tl_coin_home" }, schedule = { event = "tl_coin_4", inYears = 12 } } },
			{ label = "He shut it in four seconds", result = { willpower = 1, sanity = -3, log = "It took him four seconds. There was nobody in the shoe when you looked. There was only a very small drum, standing by itself. You had cheese on your sandwich the next day. You didn't want it.", page = "There was a Gate in your locker, as big as a coin. It took four seconds to shut.", setFlags = { "tl_coin_gone" }, schedule = { event = "tl_coin_5", inYears = 12 } } },
		},
	}),
	T.card({
		id = "tl_coin_4", art = "home", gate = true,
		when = { flags = { "tl_coin_home" } },
		title = "A Very Small Parade",
		text = "It's three in the morning, and there's a blue light on in the kitchen. It's as big as a coin. They've come back. There are hundreds of them now. The one with the big hat is old, and has to be helped along the edge of the sink. They've all brought something to show you.",
		choices = {
			{ label = "Lie down on the floor and look", result = { sanity = 5, charisma = 1, log = "They'd built a statue, and carried it all that way. It was as high as an egg cup. It was you, on your side on the floor of a corridor, with one eye shut. They'd got the nose right.", page = "Somewhere there's a very small town, and there's a statue of you in it.", setFlags = { "tl_k_flag" } } },
			{ label = "Open the fridge, and stand back", result = { sanity = 3, money = 1, vitality = 1, log = "By six it was empty. Even the mustard. They left you a gold coin, as big as a crumb. The man at the bank looked at it down a microscope for a long time, and then he went and got his boss.", page = "You gave a very small town its breakfast, and it paid." } },
			{ label = "'I lost my keys in March.'", result = { luck = 2, sanity = 3, log = "The big hat gave an order. They were back in ten minutes with your keys, two rings, a spoon, and a letter that had been behind the stove since before you were born. You're the only person in the building who never loses anything.", page = "You've never lost anything since. You've got people for that.", setFlags = { "tl_k_flag" } } },
		},
	}),
	T.card({
		id = "tl_coin_5", art = "home", gate = true,
		when = { flags = { "tl_coin_gone" } },
		title = "The Drum",
		text = "At the bottom of a box is an old gym shoe, and in the shoe is a very small drum. You'd forgotten about it. No. You hadn't. You tap it once, with your fingernail. From a long way off, as if through a wall, something taps back.",
		choices = {
			{ label = "Tap again", result = { sanity = 5, luck = 1, log = "You tapped twice. It tapped twice. It went on until it was light. You never did see a Gate. But on Fridays you leave some cheese by that wall, and on Saturdays it's gone.", page = "On Fridays you leave some cheese by the wall. On Saturdays it's gone.", setFlags = { "tl_k_flag" } } },
			{ label = "Say that you're sorry", result = { willpower = 1, sanity = 3, log = "You said it into the shoe. You felt very silly, and you said it twice. There was a long silence. Then a tiny voice, from nowhere at all, said something rude.", page = "You said sorry to a shoe. The shoe said something back." } },
			{ label = "Put it back in the box", result = { willpower = 1, sanity = -2, log = "You put the lid on, and wrote SHOES on it. It tapped until about four. You've moved house twice since then. You always carry that box yourself.", page = "You've got a box that says SHOES. You never let anybody else carry it." } },
		},
	}),
}
