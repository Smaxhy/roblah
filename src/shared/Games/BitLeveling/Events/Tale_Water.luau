--[[
	TALE: FLAT 4B (anybody, forty to fifty-six; funny; Tales.luau). Water comes through your ceiling
	and into your tea. Upstairs is Mr. Nam, and you haven't spoken since the business with the bicycle.
	You look for what it is, you talk to a man who's been baling since midnight, and you hold a pipe
	together, the two of you, till somebody comes with a spanner.
	How it can end: a bicycle with a bell on it, or a note.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local NAM = T.who("Mr. Nam", "Upstairs, 4B", 66, { figure = "masculine", hair = 9244021842, hairDye = "silver", beard = "moustache", extra = "glasses", skin = "light", eyes = "dark", build = "slim", top = "suit", topColor = "brown", bottom = "slacks" })

return {
	T.card({
		id = "tl_water_1", art = "home", takesSlot = true,
		when = { minAge = 40, maxAge = 56 },
		title = "It's Raining in the Kitchen",
		text = "There's a drip. It comes out of the ceiling and it goes into your tea. It could have gone anywhere. Upstairs is Mr. Nam, in 4B. You haven't said a word to each other for six years, since the business with the bicycle.",
		play = {
			kind = "look", most = 2, line = "You want to be sure of your facts before you go up there.",
			spots = {
				{ id = "bucket", name = "The bucket", at = { -4, 0.8 }, prop = "bucket", say = "It's filled twice since breakfast. The water's warm. It smells of lavender. Somebody up there's having a much nicer time than you are." },
				{ id = "pipe", name = "Your own pipe", at = { -1.3, 0.3 }, prop = "pipe", say = "You feel it all the way along. It's as dry as a bone. It isn't you. You'd been looking forward so much to it not being you." },
				{ id = "note", name = "Under the door", at = { 1.5, 0.9 }, prop = "note", say = "'KINDLY STOP BANGING. 4B.' You haven't been banging. It's this morning's. The writing goes downhill, and the corner's wet." },
				{ id = "radio", name = "The ceiling", at = { 4.1, 0.5 }, prop = "radio", say = "You can hear his radio. It's been on all night. It's never on all night. Under it there's a sort of scooping noise, and then a splash, and then a sigh." },
			},
		},
		choices = {
			{ label = "Get a bigger bucket", result = { willpower = 1, sanity = -2, log = "You got a bigger bucket. At eleven o'clock, a bit of the ceiling came down in it. It was about as big as a tea tray. Through the hole, looking down at you, was Mr. Nam.", trigger = "tl_water_2" } },
			{ label = "Send a note up: 'IT IS NOT ME'", found = "note", result = { charisma = -1, luck = 1, log = "You put it under his door. It came back under yours, wringing wet. It said: 'THEN WHO.' You both thought about that. Then you heard his door open.", setFlags = { "tl_water_note" }, trigger = "tl_water_2" } },
			{ label = "He's been up all night. Go and knock.", found = "radio", result = { charisma = 1, log = "It took him a long time to come. You could hear him wading.", setFlags = { "tl_water_heard" }, trigger = "tl_water_2" } },
		},
	}),
	T.card({
		id = "tl_water_2", art = "home",
		title = "Good Morning, Mr. Nam",
		text = "Mr. Nam's in his good suit, and he's in water up to his ankles. He's got a saucepan in one hand. Behind him, something's spraying the ceiling. 'Good morning,' says Mr. Nam. It's the first thing that he's said to you for six years.",
		play = {
			kind = "talk", who = NAM, start = { { "tl_water_heard", "heard" }, "a" },
			nodes = {
				a = { say = "If it's about the banging, I'd like to say that it's a pipe. I'd like to say that. I'm not able to, because I wrote you a note.", mood = "stern", replies = {
					{ "'How long have you been doing this?'", to = "night", warm = 1 },
					{ "'My tea tastes of lavender.'", to = "bath", warm = 1 },
					{ "'This is about the bicycle, isn't it?'", to = "bike" },
				} },
				heard = { say = "You heard me. Yes. Well. I've been baling since midnight. I didn't like to ring anybody. It was late, and then it was early.", mood = "tired", replies = {
					{ "'You could have rung me.'", to = "bike", warm = 2 },
					{ "'With a saucepan?'", to = "bath", warm = 1 },
				} },
				night = { say = "Since midnight. I didn't like to ring anybody. It was late. Then it was early. There isn't a good time.", mood = "tired", replies = {
					{ "'You could have rung me.'", to = "bike", warm = 2 },
					{ "'You ought to ring a plumber.'", ends = 2 },
				} },
				bath = { say = "I ran a bath. My sister always said that lavender helps you to sleep. It does. I slept for four hours. It was still running.", mood = "shy", replies = {
					{ "'Give me the other saucepan.'", ends = 1 },
					{ "'You ought to ring a plumber.'", ends = 2 },
				} },
				bike = { say = "It was YOUR bicycle. It fell on MY tomatoes. I've had six years to think about that, and I believe now that it may have been the wind.", mood = "smirk", replies = {
					{ "'I never liked that bicycle.'", ends = 1 },
					{ "'It was a good bicycle, Mr. Nam.'", ends = { { 1, 1 }, { -9, 2 } } },
				} },
			},
		},
		choices = {
			{ label = "You took your shoes off, and went in", result = { charisma = 1, vitality = -1, log = "It was cold by then. 'If you hold that,' said Mr. Nam, 'I'll hold this.' The pipe was as thick as your arm, and it was quite angry.", trigger = "tl_water_3" } },
			{ label = "You paid for the plumber", result = { money = -2, willpower = 1, sanity = -1, log = "He came at noon. It took him one minute. You sent half the bill upstairs. It came back with the money, in an envelope, to the last coin, and nothing written on it at all.", page = "Mr. Nam's bath came through your ceiling. You each paid half, and neither of you said a word.", setFlags = { "tl_water_feud" }, schedule = { event = "tl_water_5", inYears = 9 } } },
		},
	}),
	T.card({
		id = "tl_water_3", art = "underpass",
		title = "If You Hold That",
		text = "One of you holds the pipe, and one of you holds the bit that ought to be on the pipe. The water would like to be somewhere else. 'My sister used to do this,' says Mr. Nam, with his glasses full. 'She sang to it.' The man with the spanner's stuck in traffic.",
		play = { kind = "hands", how = "hold", stat = "strength", level = 1, seconds = 10, skin = "pipe", line = "Squeeze when it kicks. Ease off when it stops.", button = "Squeeze", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "Not one more drop", result = { strength = 1, sanity = 2, log = "You held it for forty minutes. By the end you'd done the bicycle, the tomatoes, his sister, and why he wears a suit on Tuesdays. The man with the spanner had to ask you both to stop talking.", page = "You held a pipe together with Mr. Nam for forty minutes. That was the end of the bicycle.", setFlags = { "tl_water_friend" }, schedule = { event = "tl_water_4", inYears = 9 } } },
			{ label = "A few drops", result = { strength = 1, vitality = -1, sanity = 2, log = "It got you in the eye twice, and it got him in the ear. 'Your side,' said Mr. Nam. 'YOUR side,' you said. By the time that somebody came with a spanner you were both laughing too much to hold it.", page = "You held a pipe together with Mr. Nam. Mostly. That was the end of the bicycle.", setFlags = { "tl_water_friend" }, schedule = { event = "tl_water_4", inYears = 9 } } },
			{ label = "Indoor rain", result = { luck = 1, vitality = -1, sanity = 1, log = "The pipe won. It rained in 4B, and then it rained in 3B, and at about two o'clock it began to rain in 2B. Mr. Nam opened your umbrella and held it over you both. 'I think,' he said, 'that it was the wind.'", page = "You and Mr. Nam lost to a pipe. It rained on three floors. That was the end of the bicycle.", setFlags = { "tl_water_friend" }, schedule = { event = "tl_water_4", inYears = 9 } } },
		},
	}),
	T.card({
		id = "tl_water_4", art = "hall", special = "turn",
		when = { flags = { "tl_water_friend" } },
		title = "The Business With the Bicycle",
		text = "There's a bicycle outside your door. It's been painted green, and there's a bell on it. It's yours. It's the one that fell on the tomatoes. You put it out with the rubbish fifteen years ago. 'I'm going to live with my niece, by the sea,' says Mr. Nam. 'I thought you'd better have it back.'",
		choices = {
			{ label = "Ride it to the station with him on the back", result = { vitality = -2, sanity = 5, charisma = 1, log = "He held his hat on. You were ninety kilos and two suitcases, with a bell. A policeman stopped the traffic for you. He didn't seem to know why he'd done it. 'Left here,' said Mr. Nam, into your ear. 'Mind the tomatoes.'", page = "You took Mr. Nam to the station on the back of the bicycle. It had a bell.", setFlags = { "tl_k_bell" } } },
			{ label = "Give him a tomato plant", result = { charisma = 2, sanity = 3, log = "You'd been growing it on the stairs. He carried it onto the train himself, and he gave it the window seat. There's a postcard every August. It's always the same one, and it always says how many.", page = "Mr. Nam moved to the sea with one of your tomato plants. He writes to say how many.", setFlags = { "tl_k_bell" } } },
			{ label = "'You had it all this time?'", result = { sanity = 2, willpower = 1, log = "'It was evidence,' said Mr. Nam. Then he shook your hand, for rather a long time. 4B's a young couple now. They're very quiet. You've caught yourself banging on the ceiling, just to see.", page = "Mr. Nam had kept your bicycle for fifteen years. It was evidence." } },
		},
	}),
	T.card({
		id = "tl_water_5", art = "hall", special = "loss",
		when = { flags = { "tl_water_feud" } },
		title = "One Last Note",
		text = "4B's empty. There were men on the stairs with a wardrobe, and nobody told you that it was today. There's a note under your door. The writing goes downhill. 'THE BANGING WAS ME,' it says. 'I WANTED SOMEBODY TO COME UP. SORRY ABOUT THE TEA. NAM.'",
		choices = {
			{ label = "Find out where they've taken him", result = { charisma = 1, money = -1, sanity = 3, log = "It was the big hospital, four floors up, by the window. You didn't know what to take, so you took a saucepan. He looked at it for a long time. 'Two sugars,' said Mr. Nam. You talked about the bicycle till they made you leave.", page = "Mr. Nam had wanted somebody to come up. You went, in the end. You took a saucepan." } },
			{ label = "Write back, and push it under 4B", result = { sanity = 1, willpower = 1, log = "'IT WAS THE WIND,' you wrote. '3B.' You pushed it under the door. Nobody was going to read it. You stood there on the landing for a while, in case somebody did.", page = "Mr. Nam had wanted somebody to come up. You wrote back, a day late." } },
		},
	}),
}
