--[[
	TALE: OLD HANDS (anybody, sixty to seventy-six; needs the Gates; Tales.luau). Yewon from downstairs
	starts as a Hunter tomorrow, and there's a hole in the elbow of her only jacket. You sew it, if your
	hands will. She asks you for one thing to remember. And one night she's on the radio, at two doors
	in the dark, and what you told her is all that she's got.
	How it can end: the way that she mends yours, seven years on.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local YEWON_ = { figure = "feminine", hairDye = "jet", skin = "tan", eyes = "dark", eyeShape = "round", build = "athletic", bottom = "cargo" }

return {
	T.card({
		id = "tl_hands_1", art = "workshop", takesSlot = true, gate = true,
		when = { minAge = 60, maxAge = 76 },
		title = "The Hole in the Elbow",
		text = "Yewon from downstairs is eighteen, and she starts at the Association tomorrow. There's a hole in the elbow of her only jacket. You used to be able to do this in the dark, on a moving bus. Your hands have got older than the rest of you.",
		play = { kind = "hands", how = "trace", stat = "willpower", level = 3, seconds = 16, shape = "seam", skin = "seam", line = "In, and out. Don't look at your hands.", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "You couldn't see the join", result = { sanity = 2, willpower = 1, log = "You held it up to the lamp, and you couldn't find it. You turned it inside out, and you still couldn't. Your hands lay on the table afterwards, looking rather pleased.", setFlags = { "tl_hands_neat" }, trigger = "tl_hands_2" } },
			{ label = "It would hold", result = { sanity = 1, vitality = 1, log = "It wandered a bit in the middle, like a man going home. But you pulled at it, and it held, and you pulled at it harder. It would hold.", trigger = "tl_hands_2" } },
			{ label = "You'd sewn it to your own sleeve", result = { sanity = -1, luck = 1, log = "You only found out when you stood up. The jacket came too. Yewon had to cut you free, with the kitchen scissors. She laughed so much that she had to sit on the floor. It was the first time that day.", setFlags = { "tl_hands_sleeve" }, trigger = "tl_hands_2" } },
		},
	}),
	T.card({
		id = "tl_hands_2", art = "workshop",
		title = "One Thing to Remember",
		text = "Yewon's got the jacket on. She keeps bending her arm to see if it's still there. She ought to go to bed. She's stopped at your door, with her back to you, as if she'd just thought of something that she's been thinking about all day.",
		play = {
			kind = "talk", who = T.who("Yewon", "First day tomorrow", 18, YEWON_, { hair = "k_ponytail_high", top = "jacket", topColor = "denim" }), start = "a",
			nodes = {
				a = { say = "They've given us a book. It's four hundred pages. I've read it twice, and I can't remember any of it. Is there one thing? If there was only one?", mood = "afraid", replies = {
					{ "'Are you scared?'", to = "scared", warm = 2 },
					{ "'Throw the book away.'", to = "book", warm = 1 },
					{ "'There isn't only one.'", to = "book" },
				} },
				scared = { say = "No. A bit. My hands are cold. I keep thinking: what if I get to a door, and I don't know?", mood = "shy", replies = {
					{ "'Nobody knows. That's not the job.'", to = "one", warm = 1 },
					{ "'Then you do up your jacket.'", to = "one", warm = 2 },
				} },
				book = { say = "I can't, I had to sign for it. Come on. You've been about for ever. What did you do, when you didn't know?", mood = "playful", replies = {
					{ "'Something stupid, usually.'", to = "one", warm = 1 },
					{ "'I'm not THAT old.'", to = "one", warm = 1 },
				} },
				one = { say = "One thing. I'll write it inside the sleeve. Go on.", mood = "resolute", replies = {
					{ "'Stand still, and listen.'", ends = 1 },
					{ "'Count your people. Then count again.'", ends = 2 },
					{ "'You're allowed to turn round.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "'Stand still, and listen.'", result = { intelligence = 1, sanity = 1, log = "She wrote it inside the left sleeve, in biro, with her tongue sticking out. STAND STILL + LISTEN. Then she bent her arm once more, to see if it was still there, and she went to bed.", setFlags = { "tl_hands_listen" }, schedule = { event = "tl_hands_3", inYears = 1 } } },
			{ label = "'Count your people. Then count again.'", result = { charisma = 1, sanity = 1, log = "COUNT. COUNT AGAIN. She wrote it inside the left sleeve, in biro. 'What if it comes out different?' said Yewon. 'Then you know what to do,' you said. And you could see that she did.", setFlags = { "tl_hands_count" }, schedule = { event = "tl_hands_3", inYears = 1 } } },
			{ label = "'You're allowed to turn round.'", result = { willpower = 1, sanity = 1, log = "She stopped writing. 'It doesn't say that in the book,' said Yewon. 'No,' you said. 'It ought to.' She wrote it down very small, right up by the elbow, where nobody else would see it.", setFlags = { "tl_hands_turn" }, schedule = { event = "tl_hands_3", inYears = 1 } } },
		},
	}),
	T.card({
		id = "tl_hands_3", art = "night", gate = true,
		title = "Two Doors",
		text = "The phone, at ten past three. There's a great deal of crackling. 'It's me,' says Yewon, very quietly. 'The leader's down. There's five of us, and there's two doors, and I can't read my sleeve.' You're in your pyjamas. You've got the phone in both hands.",
		play = { kind = "clock", seconds = 14, late = 4, line = "The line won't last." },
		choices = {
			{ label = "'Put your light out. Listen.'", result = { intelligence = 1, sanity = -1, log = "You could hear all five of them holding their breath. 'Left,' said Yewon. 'There's rain. I can hear rain!' Then the line went dead. You sat on the stairs with the phone until twenty past five, when it rang again.", page = "Yewon rang from inside a Gate, at two doors. You told her to put her light out and listen.", setFlags = { "tl_hands_home" }, schedule = { event = "tl_hands_4", inYears = 6 } } },
			{ label = "'How many are you? Count again.'", result = { charisma = 1, sanity = -1, log = "'Five,' said Yewon. 'One, two... four. Four! Where's...' She'd put the phone down on something. You heard her go back. You heard it all, for nine minutes. Then you heard five people coughing, and one of them was laughing.", page = "Yewon rang from inside a Gate, at two doors. You told her to count again, and there were only four.", setFlags = { "tl_hands_home" }, schedule = { event = "tl_hands_4", inYears = 6 } } },
			{ label = "'Turn round. Go back the way you came.'", result = { willpower = 1, sanity = 1, log = "There was a long breath. 'All right,' said Yewon. 'Everybody? We're going home.' They found out later what had been behind the doors. It was the same thing, behind both of them.", page = "Yewon rang from inside a Gate, at two doors. You told her that she was allowed to turn round.", setFlags = { "tl_hands_home" }, schedule = { event = "tl_hands_4", inYears = 6 } } },
			{ label = "You couldn't think of anything", result = { sanity = -2, willpower = 1, log = "'I don't know,' you said. 'I'm here, though. I'm not going anywhere.' There was a crackle. 'That's all right,' said Yewon. She sounded quite different. 'I only wanted somebody to not know with.' She went left.", page = "Yewon rang from inside a Gate, at two doors. You didn't know either. She said that it helped.", setFlags = { "tl_hands_home", "tl_hands_dunno" }, schedule = { event = "tl_hands_4", inYears = 6 } } },
		},
	}),
	T.card({
		id = "tl_hands_4", art = "home", special = "turn",
		title = "The Other Elbow",
		text = "There's a hole in the elbow of your good cardigan. You can't get the thread through the needle. You've been trying since the news. Somebody knocks, takes the needle out of your fingers, and sits down on the arm of your chair. It's Yewon. She's got a bar on her jacket now. She's still got the jacket.",
		choices = {
			{ label = "Let her do it", result = { sanity = 5, vitality = 1, log = "In, and out. She didn't look at her hands. You couldn't find the join. 'Who taught you that?' you said. 'Some old person,' said Yewon. She'd written something inside the sleeve, in biro. You had to get your glasses. SIT STILL, it said.", page = "Yewon mended your elbow, seven years after you'd mended hers. You couldn't find the join.", setFlags = { "tl_k_needle" } } },
			{ label = "Do one stitch each", result = { charisma = 1, sanity = 5, log = "Yours wandered, and hers went straight. You could tell them apart from across the room. She's got five new ones starting on Monday, she said, all of them eighteen. One of them's got a hole in his elbow. 'Bring him up,' you said.", page = "You and Yewon mended an elbow together, a stitch each. She brings you the new ones now.", setFlags = { "tl_k_needle" } } },
			{ label = "'I can manage.'", result = { willpower = 2, sanity = -1, log = "'I know that you can,' said Yewon. She threaded the needle, and she put it back in your fingers, and she talked about the weather till you'd finished. It took two hours. It wandered a bit. It would hold.", page = "Yewon threaded the needle for you, and talked about the weather till you'd finished.", setFlags = { "tl_k_needle" } } },
		},
	}),
}
