--[[
	TALE: GENERAL SOUP (eight to eleven; funny; Tales.luau). The class tortoise is staying with you for
	the weekend, and then he isn't. You follow the lettuce; you decide what to do about a tortoise who
	is running away (you've got plenty of time); you draw a shell on a stone; you talk to Miss Oh. And
	since tortoises live for ever, he turns up again when you're grown.
	How it can end: he lives with you, or he lives where he was going.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local OH = { figure = "feminine", hair = "k_bun_low", hairDye = "auburn", skin = "fair", eyes = "green", eyeShape = "gentle", build = "slim", bottom = "long_skirt", extra = "glasses" }

return {
	T.card({
		id = "tl_soup_1", art = "home", takesSlot = true,
		when = { minAge = 7, maxAge = 11 },
		title = "General Soup",
		text = "The class tortoise is staying at your house for the weekend. His name's General Soup, and he's older than your teacher. It's Sunday, just before bed. You go to say good night to him. The tank's empty.",
		play = {
			kind = "look", most = 2, line = "He can't have gone far. He's a tortoise.",
			spots = {
				{ id = "tank", name = "The tank", at = { -4, 0.4 }, prop = "tank", say = "The lid's been pushed off from the inside. There's half a strawberry left. General Soup has never, ever left half a strawberry." },
				{ id = "trail", name = "On the floor", at = { -1.2, 1.4 }, prop = "lettuce", say = "Lettuce. A bit, and then another bit. It goes down the hall in a dead straight line, to the front door. He's got a plan." },
				{ id = "shoe", name = "The good shoe", at = { 1.6, 1.2 }, prop = "shoe", say = "Somebody's best shoe, with one small bite out of the heel. He's been here. He didn't like it." },
				{ id = "bucket", name = "The bucket", at = { 4.2, 0.6 }, prop = "bucket", say = "It's for the leak. There's a stone in it to stop it falling over. It's a round stone, about as big as a... Hm. It's about as big as him." },
			},
		},
		choices = {
			{ label = "Go to bed. He'll be back.", result = { sanity = -2, luck = 1, log = "You lay awake and listened for a tortoise. It turns out that they don't make any noise at all.", trigger = "tl_soup_3" } },
			{ label = "Follow the lettuce", found = "trail", result = { vitality = 1, log = "Out of the door, over the step, along the path. You were in your pajamas. It didn't take long to catch up.", trigger = "tl_soup_2" } },
			{ label = "Dry the stone, and find a pen", found = "bucket", result = { intelligence = 1, sanity = -1, log = "You put the stone in the tank to see. From across the room, in the dark, with your eyes half shut, it was him.", trigger = "tl_soup_3" } },
		},
	}),
	T.card({
		id = "tl_soup_2", art = "street",
		title = "He's Getting Away",
		text = "General Soup is on the pavement outside number nine, going downhill, with his neck stuck out. At the bottom of the hill is the river. He turns his head and sees you. He doesn't stop. If anything, he goes a bit faster.",
		play = { kind = "clock", seconds = 20, late = 4, line = "He's getting away! Slowly." },
		choices = {
			{ label = "Pick him up and take him home", result = { willpower = 1, sanity = 1, log = "His legs went on walking the whole way back, in the air. You gave him the other half of the strawberry. He looked at it, and then he looked at the door.", setFlags = { "tl_soup_kept" }, trigger = "tl_soup_4" } },
			{ label = "Walk down to the river with him", result = { charisma = 1, sanity = 3, log = "It took two hours. You didn't talk much. At the bottom he walked straight in, up to his chin, and shut his eyes. You've never seen anybody look so pleased. Then you remembered Monday.", setFlags = { "tl_soup_free" }, trigger = "tl_soup_3" } },
			{ label = "Ask him nicely to come back", result = { charisma = 1, luck = -1, log = "You made some very good points. He stopped at the curb and thought about them. Then he went on. You carried him home in your pyjama top, and he bit a button off it.", setFlags = { "tl_soup_kept" }, trigger = "tl_soup_4" } },
			{ label = "You just stood there", result = { sanity = -1, luck = 1, log = "You stood and watched him go the whole length of the street. You could have caught him at any time. You could have caught him, had a sandwich, and caught him again.", setFlags = { "tl_soup_free" }, trigger = "tl_soup_3" } },
		},
	}),
	T.card({
		id = "tl_soup_3", art = "workshop",
		when = { notFlags = { "tl_soup_kept" } },
		title = "The Other General Soup",
		text = "It's Monday in eight hours. You've got a round stone and a felt pen. All you have to do is draw the lines on his shell. He doesn't move much. Nobody looks at him very closely. Do they?",
		play = { kind = "hands", how = "trace", stat = "intelligence", level = 1, seconds = 14, shape = "badge", skin = "badge", line = "One shell. Try to stay on the line.", button = "Draw", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "It's him. It's really him.", result = { intelligence = 1, sanity = -1, log = "It was so good that you said good night to it. On Monday you put it in his corner, under the lamp. 'Morning, General,' said Miss Oh, and gave it a grape.", setFlags = { "tl_soup_stone" }, trigger = "tl_soup_4" } },
			{ label = "It's him, with a cold", result = { luck = 1, sanity = -1, log = "He looked a bit unwell, and a bit square. 'He's very quiet today,' said Miss Oh on Monday. Everybody agreed that he was very quiet.", setFlags = { "tl_soup_stone" }, trigger = "tl_soup_4" } },
			{ label = "You've given him eyebrows", result = { charisma = 1, sanity = -2, log = "You didn't mean to do the eyebrows. They came out surprised. All Monday long, a very surprised stone sat under the lamp, while the class drew pictures of it.", setFlags = { "tl_soup_stone" }, trigger = "tl_soup_4" } },
		},
	}),
	T.card({
		id = "tl_soup_4", art = "school",
		title = "Miss Oh Knows Her Tortoise",
		text = "After school, Miss Oh asks you to stay behind and help with the pencils. There's nothing wrong with the pencils. She sits down beside the tank, and looks into it for a while.",
		play = {
			kind = "talk", who = T.who("Miss Oh", "Class teacher", 41, OH, { top = "cardigan", topColor = "mint" }), start = { { "tl_soup_stone", "stone" }, "kept" },
			nodes = {
				stone = { say = "He's had that grape since nine o'clock. I've known General Soup for eleven years. By now he'd have had my finger off.", mood = "smirk", replies = {
					{ "'He's on a diet.'", to = "diet" },
					{ "'He's a stone, miss.'", to = "truth", warm = 1 },
					{ "(Sharpen a pencil. Look at nobody.)", to = "diet" },
				} },
				kept = { say = "There's a button in his water. It isn't one of mine. How was your weekend, exactly?", mood = "smirk", replies = {
					{ "'He tried to run away.'", to = "truth", warm = 1 },
					{ "'He was as good as gold.'", to = "diet" },
				} },
				diet = { say = "I see. I had him for a weekend too, when I was nine. Shall I tell you where I found him?", mood = "playful", replies = {
					{ "'At the river?'", to = "truth", warm = 1 },
					{ "'In the tank?'", to = "truth" },
				} },
				truth = { say = "He goes every spring. It's always downhill, and it's always the river. I think it's where he's from. Nobody's ever asked him what he wants. So I'm asking you.", mood = "soft", replies = {
					{ "'He should live at the river.'", ends = 1 },
					{ "'He'd miss the strawberries.'", ends = 2 },
					{ "'What would YOU do, miss?'", to = "you" },
				} },
				you = { say = "I put a dictionary on the lid. I was nine, and I loved him. I've thought about that dictionary for thirty-two years.", mood = "sad", replies = {
					{ "'Then let's take it off.'", ends = 1 },
					{ "'Maybe two dictionaries.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "General Soup lives at the river", result = { charisma = 1, sanity = 3, log = "The whole class went down to the river after school, with a strawberry each. He was in it up to his chin, with his eyes shut. Nobody said anything. Miss Oh had something in her eye for about a minute.", page = "General Soup, the class tortoise, went to live at the river. You had something to do with it.", setFlags = { "tl_soup_river" }, schedule = { event = "tl_soup_5", inYears = 27 } } },
			{ label = "A dictionary on the lid", result = { willpower = 1, sanity = -1, log = "So General Soup stayed in Class Four, with a dictionary on his lid. Every spring he pushed at it for a month. Then he gave up, and had a strawberry. You never could quite look him in the eye.", page = "General Soup, the class tortoise, stayed in his tank. You put the dictionary on the lid.", setFlags = { "tl_soup_lid" }, schedule = { event = "tl_soup_6", inYears = 27 } } },
		},
	}),
	T.card({
		id = "tl_soup_5", art = "hunter_riverside", special = "wonder",
		when = { flags = { "tl_soup_river" } },
		title = "Somebody You Know",
		text = "You're eating your lunch by the river when a rock walks out of it. It's got moss on. It comes up the bank in a dead straight line, very slowly, stops at your foot, and bites the button off your coat.",
		choices = {
			{ label = "Give him your whole lunch", result = { vitality = -1, sanity = 4, luck = 1, log = "'Hello, General,' you said. He ate it all, and he looked at you the whole time. Then he turned round, which took a while, and he went home.", page = "General Soup still lives at the river. He remembers you. He had your button.", setFlags = { "tl_k_button" } } },
			{ label = "Ring Miss Oh", result = { charisma = 2, sanity = 3, log = "She's seventy now. She came in a taxi, with a strawberry, in her slippers. The three of you sat there till it got cold. 'He's put on weight,' said Miss Oh. She was so happy that she couldn't stand up.", page = "General Soup still lives at the river. You rang Miss Oh, and she came in her slippers.", setFlags = { "tl_k_button" } } },
			{ label = "Ask for the button back", result = { willpower = 1, luck = -1, sanity = 1, log = "You had a firm word with him. He listened. Then he bit off the other one.", page = "General Soup still lives at the river. He's got two of your buttons." } },
		},
	}),
	T.card({
		id = "tl_soup_6", art = "home", special = "wonder",
		when = { flags = { "tl_soup_lid" } },
		title = "This Way Up",
		text = "There's a box outside your door with holes in it. The school's closing. 'He's only ninety-seven,' says the note, in handwriting you know. 'I think he'd like to be asked. Love, Miss Oh.' Inside the box, something is pushing at the lid.",
		choices = {
			{ label = "Take him down to the river", result = { sanity = 4, vitality = -1, log = "It's further than it used to be. You carried him, and his legs walked the whole way, in the air. He went in up to his chin and shut his eyes. You said you were sorry about the dictionary. It was only thirty years late.", page = "You carried General Soup to the river yourself, thirty years late.", setFlags = { "tl_soup_river" } } },
			{ label = "Give him the good armchair", result = { money = -1, sanity = 3, luck = 1, log = "You left the door open for him, and you left the box open, and the garden gate. He looked at all three. Then he climbed into your best shoe and went to sleep. He's eaten a great deal of your lettuce since.", page = "General Soup came to live with you. The door's always open. He hasn't used it yet.", setFlags = { "tl_k_soup" } } },
			{ label = "'Sorry. I can't.'", result = { sanity = -3, willpower = 1, log = "The zoo sent a very nice man. 'Has he got a name?' he said. You told him. He wrote it down on the box. You could hear it pushing at the lid, all the way down the stairs.", page = "Somebody asked you to take General Soup. You said that you couldn't." } },
		},
	}),
}
