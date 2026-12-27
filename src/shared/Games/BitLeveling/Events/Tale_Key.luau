--[[
	TALE: FORTY-ONE (anyone with a licence, from twenty-two on; Tales.luau). The Association clears a
	missing Hunter's locker, and hands you the key and a box. What you look at in it decides who you
	talk to: his daughter, or a man at the last stop of the 6.40 who isn't missing at all. And ten
	years later there's a new name on number forty-one.
	How it can end: he comes home, he writes, or the box stays on a shelf marked NOBODY.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local SOYE_ = { figure = "feminine", hairDye = "jet", skin = "light", eyes = "dark", eyeShape = "round", build = "slim", bottom = "slacks" }
local GIL = T.who("Gil Shim", "Mends nets", 44, { figure = "masculine", hair = "k_slick", hairDye = "dark_brown", beard = "full", skin = "tan", eyes = "dark", build = "broad", top = "tee", topColor = "slate_blue", bottom = "joggers", headwear = "bucket_hat" })
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return {
	T.card({
		id = "tl_key_1", art = "hunter_office", takesSlot = true, gate = true,
		when = { minAge = 22, maxAge = 46, form = HUNTERS },
		title = "Number Forty-One",
		text = "After three years, the Association clears out a locker. Nobody's ever come for number forty-one. They've given you the key, a cardboard box and a form. GIL SHIM, it says on the door. MISSING IN A GATE.",
		play = {
			kind = "look", most = 3, line = "You ought to look, before it all goes in a box.",
			spots = {
				{ id = "boots", name = "His boots", at = { -4.1, 0.8 }, prop = "boots", note = "tl_key_boots", say = "His Gate boots. They're clean, and laced up, and ready. So what was he wearing when he went into the Gate?" },
				{ id = "photo", name = "A photo", at = { -1.4, 0.4 }, prop = "photo", say = "A little girl with no front teeth, holding up a fish. On the back it says 'Soye, 7. BACK BY SUPPER.' It's got nine pinholes in it." },
				{ id = "bus", name = "A piece of paper", at = { 1.4, 0.6 }, prop = "ticket", say = "It's a bus timetable, folded very small. He's drawn a ring round one of them. The 6.40, to the sea. One way." },
				{ id = "list", name = "A list", at = { 4.1, 0.4 }, prop = "note", say = "Milk. Light bulb. Ring Soye's school. He's crossed out the milk." },
			},
		},
		choices = {
			{ label = "Put it in the box. Sign the form.", result = { money = 1, sanity = -2, log = "Forty-one was empty by four o'clock. You put the box on the shelf they keep for that. The shelf's marked NOBODY. It's a long shelf.", page = "You cleared out a missing Hunter's locker in an afternoon. The box went on a shelf.", setFlags = { "tl_key_nobody" }, schedule = { event = "tl_key_4", inYears = 10 } } },
			{ label = "Take the box to Soye", found = "photo", result = { charisma = 1, sanity = -1, log = "There was an address on the form. It was four floors up, and the light on the stairs was working. That was the first thing you noticed.", trigger = "tl_key_2" } },
			{ label = "Get on the 6.40", found = { "boots", "bus" }, result = { money = -1, intelligence = 1, log = "It took three hours. You were the last one on it. 'Shim?' said the driver. 'The net man? He gets the paper for me.'", trigger = "tl_key_3" } },
		},
	}),
	T.card({
		id = "tl_key_2", art = "home",
		title = "The Light Bulb",
		text = "Soye's ten. She's got her front teeth now. She's standing on a chair in the kitchen, and she doesn't get down. 'My gran's asleep,' she says. 'You can put it on the table.' She looks at the box as if it might say something.",
		play = {
			kind = "talk", who = T.who("Soye", "Four floors up", 10, SOYE_, { hair = "k_pigtails_short", top = "hoodie", topColor = "sky" }), start = "a",
			nodes = {
				a = { say = "They said 'missing'. My shoe goes missing. You look for it, and it's behind the door. Is anybody looking?", mood = "stern", replies = {
					{ "'Not any more. I'm sorry.'", to = "no" },
					{ "'I am, a bit.'", to = "you", warm = 2 },
					{ "'What was he like?'", to = "him", warm = 1 },
				} },
				no = { say = "Okay. I'll do it, then. I only need to be eighteen.", mood = "resolute", replies = {
					{ "'I'd help you.'", to = "you", warm = 1 },
					{ "'He'd want you to be a child first.'", ends = 1 },
				} },
				him = { say = "He was meant to get a light bulb. He forgot things. He never forgot to come back, though. I did the bulb. I've done it four times.", mood = "sad", replies = {
					{ "'He'd written it down. Look.'", to = "you", warm = 2 },
					{ "'You did it very well.'", ends = 1 },
				} },
				you = { say = "Then tell me one thing that's true. One thing. Everybody only ever tells me nice things.", mood = "curious", replies = {
					{ "'His Gate boots were in the locker.'", ends = 2, requires = { flags = { "tl_key_boots" } } },
					{ "'Nobody saw him go in.'", ends = 2 },
					{ "'He had your photo. Nine pinholes.'", ends = 1 },
				} },
			},
		},
		choices = {
			{ label = "You left her the box", result = { charisma = 1, sanity = 1, log = "She got down off the chair, in the end. She put the boots by the door, side by side, with the toes pointing in. 'For when he's looking for them,' said Soye.", page = "You took a missing man's things to his daughter. She put his boots by the door.", setFlags = { "tl_key_box" }, schedule = { event = "tl_key_4", inYears = 9 } } },
			{ label = "'Then he never went in,' said Soye", result = { intelligence = 1, sanity = -1, log = "She worked it out quicker than the Association had. She'd got her coat on before you'd finished. 'What bus?' she said. Then she looked at it. 'No,' said Soye. 'You go. He ought to come by himself.'", trigger = "tl_key_3" } },
		},
	}),
	T.card({
		id = "tl_key_3", art = "hunter_riverside", special = "turn",
		title = "The Last Stop",
		text = "There's a wall, and then the sea. A man sits on the wall mending a net. There's a photo pinned up in his shed. It's the same one. He looks at your badge, and at the box, and for a long time he looks at his own two feet.",
		play = {
			kind = "talk", who = GIL, start = "a",
			nodes = {
				a = { say = "Did anybody change the bulb?", mood = "sad", replies = {
					{ "'Soye did. Four times.'", to = "b", warm = 2 },
					{ "'You're supposed to be dead.'", to = "b" },
					{ "'What happened, Mr. Shim?'", to = "c", warm = 1 },
				} },
				c = { say = "I got as far as the tape. Everybody went in. My feet didn't. I stood there and told them to. Then I was on a bus.", mood = "tired", replies = {
					{ "'Did they come out?'", to = "d" },
					{ "'It happens. To better people than us.'", to = "b", warm = 2 },
				} },
				d = { say = "Three of them. There were four. I read it in the paper. If I'd been there it'd have been four, or it'd have been five. I do that sum every day.", mood = "sad", replies = {
					{ "'There's no answer to that one.'", to = "b", warm = 1 },
					{ "'And Soye? Do you do that sum?'", to = "b" },
				} },
				b = { say = "Every day I was going to ring her. Then it was a week, and then it was a year. What do you say, after a year?", mood = "tired", replies = {
					{ "'There's a bus at ten past six.'", ends = 1 },
					{ "'Write it down. I'll take it.'", ends = 2 },
					{ "'I don't know. I never saw you.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "He got on the bus", result = { sanity = 5, charisma = 1, log = "He didn't say a word for three hours. He held a light bulb in his lap, in its box. On the fourth floor he couldn't knock. So you did, and then you went down the stairs very fast. You'd got as far as the street before you heard it.", page = "You found a man who'd been missing for three years, and you put him on a bus home.", setFlags = { "tl_key_home" }, schedule = { event = "tl_key_4", inYears = 9 } } },
			{ label = "He wrote it down", result = { sanity = 1, luck = 1, log = "It took him till it was dark. It was one page. He'd crossed out most of it. You put it through a door on the fourth floor, with a fish, and you never told the Association a thing.", page = "You found a man who'd been missing for three years. You carried a letter home for him.", setFlags = { "tl_key_letter" }, schedule = { event = "tl_key_4", inYears = 9 } } },
		},
	}),
	T.card({
		id = "tl_key_4", art = "hunter_office", special = "turn", gate = true,
		title = "Forty-One Again",
		text = "There's a new name on number forty-one. S. SHIM. The girl with the key is nineteen or so. She's pinning up a photo, and she's got the pins in her mouth. She takes one look at you, and she takes them out.",
		play = {
			kind = "talk", who = T.who("Soye Shim", "First day", 19, SOYE_, { hair = "k_ponytail_high", top = "tactical", topColor = "navy" }), start = { { "tl_key_home", "home" }, { "tl_key_letter", "letter" }, { "tl_key_box", "box" }, "nobody" },
			nodes = {
				home = { say = "He walks me to the bus. Every morning. I'm nineteen! He stops at the tape, and he waits there till I come out. He brings a flask. He's never once been late.", mood = "joy", replies = {
					{ "'And you're back by supper?'", ends = 1 },
					{ "'Tell him I still get the 6.40.'", ends = 1 },
				} },
				letter = { say = "He writes. It's mostly about fish. He's never said sorry. Last week he put, 'I could be there by nine.' I've read it so often it's coming apart.", mood = "shy", replies = {
					{ "'Then write back. Say nine's fine.'", ends = 1 },
					{ "'Do you want him to?'", ends = 1 },
				} },
				box = { say = "I asked for this one. I'm good at looking. I found your name on the form, so I've started with you. The boots are still by the door.", mood = "resolute", replies = {
					{ "'I'll show you where to start.'", ends = 1 },
					{ "'Some people don't want finding.'", ends = 2 },
				} },
				nobody = { say = "There's a shelf in the basement. It says NOBODY on it. There's a box there with my dad's boots in. It took me nine years to find that. Somebody signed for it.", mood = "stern", replies = {
					{ "'It was me. I'm sorry, Soye.'", ends = 3 },
					{ "'It was just a form.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "She gave you the spare key", result = { sanity = 3, charisma = 1, addRelation = { kind = "friend", name = "Soye Shim", age = 19, bond = 60 }, log = "'In case it's ever me,' said Soye. 'You'd look properly. You'd look at the boots.' You've still got it. It doesn't open anything of yours.", page = "Number forty-one belongs to Soye Shim now. You've got the spare key.", setFlags = { "tl_key_friend", "tl_k_key" } } },
			{ label = "She shut the locker", result = { sanity = -3, willpower = 1, log = "She shut it very quietly. She's one of the best they've ever had at finding people. She's never lost one yet. She nods to you in the corridor, the way that you'd nod to a door.", page = "Number forty-one belongs to Soye Shim now. She's never forgotten who signed the form." } },
			{ label = "You went down for the box together", result = { sanity = 1, vitality = -1, charisma = 1, log = "It was a very long shelf. You carried down a lamp, and you stayed until every box on it had a name. There were thirty-four. She started looking on the Monday. The first one was behind a door, so to speak, in the next town.", page = "You and Soye Shim went through the shelf marked NOBODY. It hasn't got a name now. Every box has.", setFlags = { "tl_key_friend", "tl_k_key" } } },
		},
	}),
}
