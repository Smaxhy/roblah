--[[
	TALE: THE FOLDED PAPER (school, fourteen to eighteen; Tales.luau). A paper full of answers lands
	at your foot in the last exam before summer. A clock, then a talk with the one who found it, and
	years later the girl whose paper it was, on the other side of a counter.
	How it can end: Sori Han of Ward Six, or Sori's Fish.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local BAEK = T.who("Mr. Baek", "Maths", 54, { figure = "masculine", hair = 13477818, hairDye = "silver", beard = "moustache", extra = "round_glasses", skin = "warm", eyes = "dark", build = "slim", top = "cardigan", topColor = "brown", bottom = "slacks", headwear = "none", marks = "none" })
local SORI = { figure = "feminine", hair = "k_bun_low", hairDye = "dark_brown", skin = "light", eyes = "brown", eyeShape = "round", build = "slim", bottom = "slacks", headwear = "none", extra = "none", marks = "none" }

return {
	T.card({
		id = "tl_exam_1", art = "school", takesSlot = true,
		when = { minAge = 14, maxAge = 18 },
		title = "Room Four",
		text = "The last exam before summer. It's so quiet you can hear the clock think. Something taps your shoe. It's a folded paper, full of answers, and it isn't yours. At the front, Mr. Baek starts to turn round.",
		play = { kind = "clock", seconds = 12, late = 4, line = "He's turning round." },
		choices = {
			{ label = "Put your foot on it", result = { willpower = 1, sanity = -1, log = "Your shoe came down on it. Mr. Baek looked at you for a long second, and then out of the window. Two rows back, somebody started breathing again.", setFlags = { "tl_exam_hid" }, trigger = "tl_exam_2" } },
			{ label = "Put your hand up", result = { charisma = -1, willpower = 2, log = "'Sir, somebody dropped this.' Every chair creaked. Two rows back, Sori Han went white, and then red.", setFlags = { "tl_exam_told" }, trigger = "tl_exam_2" } },
			{ label = "Open it. Copy it.", result = { intelligence = -1, luck = 1, log = "Nine answers, in tiny neat writing. You used four. Two of the four were wrong.", setFlags = { "tl_exam_used" }, trigger = "tl_exam_2" } },
			{ label = "Sit very still", result = { sanity = -3, log = "You looked at the paper. Mr. Baek looked at you looking at the paper. It was under your desk, so it was yours.", setFlags = { "tl_exam_hid" }, trigger = "tl_exam_2" } },
		},
	}),
	T.card({
		id = "tl_exam_2", art = "school",
		title = "After the Bell",
		text = "Mr. Baek keeps you behind. He puts the folded paper on the window sill between you, carefully, like something that might bite.",
		play = {
			kind = "talk", who = BAEK, start = { { "tl_exam_told", "told" }, { "tl_exam_used", "used" }, "hid" },
			nodes = {
				hid = { say = "Thirty years. I know everybody's handwriting. This isn't yours. You dot your i's as if they owe you money.", mood = "stern", replies = {
					{ "'Then you know it isn't mine.'", to = "whose" },
					{ "'It's mine, sir.'", to = "lie", warm = 1, note = "tl_exam_cover" },
					{ "'I won't say whose it is.'", to = "whose", warm = 1 },
				} },
				told = { say = "You put your hand up. In thirty years, that's happened twice. The other one was me.", mood = "curious", replies = {
					{ "'Is she in trouble?'", to = "why", warm = 1 },
					{ "'I just wanted it off my shoe.'", to = "why" },
					{ "'What happened to you?'", to = "me", warm = 1 },
				} },
				used = { say = "Number seven. The right answer is twelve. This paper says fourteen. So does yours.", mood = "smirk", replies = {
					{ "'Great minds, sir.'", to = "lie" },
					{ "'I'm sorry.'", to = "whose", warm = 1 },
					{ "'What would you have done?'", to = "me" },
				} },
				lie = { say = "That's the worst lie I've heard this week, and I teach fifteen-year-olds. Try again.", mood = "smirk", replies = {
					{ "'I was trying to help somebody.'", to = "why", warm = 1 },
					{ "'It was the best one I had.'", to = "why" },
				} },
				me = { say = "I sat in this room once. I looked at a friend's paper. I passed. He didn't. I've been teaching his children ever since.", mood = "tired", replies = {
					{ "'Does he know?'", to = "why", warm = 1 },
					{ "'Then let this one go.'", to = "why" },
				} },
				whose = { say = "So somebody threw it, and you kept quiet. Which of those bothers you more?", mood = "curious", replies = {
					{ "'The first one.'", to = "why" },
					{ "'The second one.'", to = "why", warm = 1 },
					{ "'She must be scared stiff.'", to = "why", warm = 1 },
				} },
				why = { say = "If Sori Han fails this year, there's a place for her at a fish counter. Her father's already said yes. What would you do with this paper, if you were me?", mood = "tired", replies = {
					{ "'Tear it up. Nobody saw.'", ends = 1 },
					{ "'Let her sit it again. Properly.'", ends = 2 },
					{ "'Rules are rules, sir.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "'Tear it up.'", result = { sanity = 1, luck = 1, log = "He tore it in four, and then in eight. 'We never spoke,' he said. In the corridor Sori Han was pretending to look for a book.", page = "A folded paper landed at your foot in an exam. It never existed.", setFlags = { "tl_exam_nurse" }, schedule = { event = "tl_exam_3", inYears = 9 } } },
			{ label = "'Let her sit it again.'", result = { charisma = 1, willpower = 1, log = "On Saturday Sori Han sat alone in Room Four and did it all again. She got sixty-one. She needed sixty.", page = "You got Sori Han a second try at an exam. She got sixty-one. She needed sixty.", setFlags = { "tl_exam_again", "tl_exam_nurse" }, schedule = { event = "tl_exam_3", inYears = 9 } } },
			{ label = "'Rules are rules.'", result = { willpower = 2, sanity = -3, log = "On Monday her chair by the window was empty. It stayed empty. Nobody said why, and everybody looked at you.", page = "You told a teacher that rules are rules. Sori Han's chair stayed empty.", setFlags = { "tl_exam_fish" }, schedule = { event = "tl_exam_4", inYears = 9 } } },
		},
	}),
	T.card({
		id = "tl_exam_3", art = "clinic", special = "turn",
		when = { flags = { "tl_exam_nurse" } },
		title = "Ward Six",
		text = "You've cut your hand on something stupid. The nurse reads your name twice, and puts the needle down. 'Room Four,' says Sori Han. 'You had terrible shoes.'",
		play = {
			kind = "talk", who = T.who("Sori Han", "Nurse", 26, SORI, { top = "medic", topColor = "sky" }), start = { { "tl_exam_again", "again" }, "torn" },
			nodes = {
				again = { say = "Sixty-one. I had it framed. My father thought it was a joke, till he saw what it got me.", mood = "joy", replies = {
					{ "'You did that. Not me.'", to = "last", warm = 1 },
					{ "'I nearly kept my mouth shut.'", to = "last", warm = 1 },
					{ "'Do I get a discount?'", to = "last" },
				} },
				torn = { say = "He tore it up, and I passed. I've never told anyone here. I read every chart three times.", mood = "shy", replies = {
					{ "'That sounds like a good nurse.'", to = "last", warm = 1 },
					{ "'You should tell them.'", to = "last" },
					{ "'I'd have done the same.'", to = "last", warm = 1 },
				} },
				last = { say = "Hold still. This'll hurt, and I won't lie to you about it. Why did you do it? You didn't even know me.", mood = "soft", replies = {
					{ "'You looked scared.'", ends = 1 },
					{ "'I didn't think. I just did it.'", ends = 1 },
					{ "'So that somebody would owe me.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "You told her why", result = { vitality = 2, sanity = 3, addRelation = { kind = "friend", name = "Sori Han", age = 26, bond = 62 }, log = "Four stitches, so small you couldn't find them a year later. 'If it's ever bad,' she said at the door, 'ask for me. Any hour.' She meant it.", page = "Sori Han is a nurse now. 'Ask for me,' she said. 'Any hour.'", setFlags = { "tl_exam_friend", "tl_k_sixty" } } },
			{ label = "'You owe me one.'", result = { vitality = 1, willpower = 1, log = "'Then we're even,' she said, and pulled the thread tight. Four stitches. They were very neat. You felt every one.", page = "Sori Han stitched your hand, and said that you were even.", setFlags = { "tl_exam_quits" } } },
		},
	}),
	T.card({
		id = "tl_exam_4", art = "market", special = "turn",
		when = { flags = { "tl_exam_fish" } },
		title = "Sori's Fish",
		text = "There's a queue out into the street, and a sign with a smiling mackerel. A woman in a rubber apron looks up from behind the counter. 'Room Four,' says Sori Han. She's holding a very long knife.",
		play = {
			kind = "talk", who = T.who("Sori Han", "Fishmonger", 26, SORI, { top = "apron", topColor = "navy", headwear = "bandana" }), start = "a",
			nodes = {
				a = { say = "I've been waiting nine years to be angry with you. I practised it. In front of a mirror. With a cod.", mood = "stern", replies = {
					{ "'Go on, then. I've got time.'", to = "b", warm = 1 },
					{ "'I said what I thought was right.'", to = "c" },
					{ "'...Nice shop.'", to = "b" },
				} },
				b = { say = "I had a whole speech. Now you're here, and there's a queue, and Mrs. Pyo wants her squid.", mood = "tired", replies = {
					{ "'I'm sorry, Sori.'", to = "d", warm = 1 },
					{ "'Give me an apron.'", ends = 1 },
					{ "'I'll have what she's having.'", to = "d" },
				} },
				c = { say = "It was right. That's what made it so hard to hate you.", mood = "sad", replies = {
					{ "'I've thought about it a lot.'", to = "d", warm = 1 },
					{ "'I'd say it again.'", ends = 2 },
				} },
				d = { say = "Do you know what I'd have been? A nurse. I faint. I'd have been the worst nurse in the city. Look at this place. I did this.", mood = "smirk", replies = {
					{ "'It's the best shop on the street.'", ends = 1 },
					{ "'So... you're welcome?'", ends = { { 1, 1 }, { -9, 2 } } },
				} },
			},
		},
		choices = {
			{ label = "You stayed till closing time", result = { charisma = 2, sanity = 3, addRelation = { kind = "friend", name = "Sori Han", age = 26, bond = 58 }, log = "You sold squid till six. You were terrible at it. She gave you a mackerel, wrapped in an old exam paper. It took you the whole way home to work out which one.", page = "Sori Han sells the best fish in the city. She let you off, in the end.", setFlags = { "tl_exam_friend", "tl_k_fish" } } },
			{ label = "You paid, and left", result = { willpower = 1, sanity = -2, log = "She gave you the wrong change, on purpose, in very small coins. You counted it on the bus. It was exactly nine short.", page = "Sori Han still gives you the wrong change.", setFlags = { "tl_exam_quits" } } },
		},
	}),
}
