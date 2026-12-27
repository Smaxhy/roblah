--[[
	TALE: THE LAST CARRIAGE (anybody, twenty-two to thirty-four; Tales.luau). A train stops in a
	tunnel, and there's smoke along the ceiling. You look round the carriage for something that helps,
	you lead thirty strangers out by the wall, and on the grass outside you count them. Ten years on
	there's an invitation with a cake on it.
	How it can end: everybody from the last carriage at one table, or a chair with your name on it.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local CHILSU = T.who("Chilsu", "A hundred today", 95, { figure = "masculine", hair = "k_buzz", hairDye = "white", beard = "moustache", extra = "round_glasses", skin = "fair", eyes = "dark", build = "slim", top = "suit", topColor = "navy", bottom = "slacks" })

return {
	T.card({
		id = "tl_line_1", art = "train", takesSlot = true,
		when = { minAge = 22, maxAge = 34 },
		title = "The Last Carriage",
		text = "The train stops between two stations. The lights go brown. Then there's smoke, thin and grey, along the ceiling. Nobody's said anything yet. Everybody's looking very hard at their phones.",
		play = {
			kind = "look", most = 2, line = "Somebody ought to do something. You've got time to look at two things.",
			spots = {
				{ id = "lever", name = "By the door", at = { -4, 0.6 }, prop = "pipe", say = "There's a red wheel. OPENS THE DOORS, it says, and TURN, and there's an arrow. Somebody's hung an umbrella on it." },
				{ id = "map", name = "Over the door", at = { -1.3, 0.4 }, prop = "note", say = "It's a plan of the tunnel. You've stood under it every day for two years. There's a way out: two hundred steps, and keep to the left-hand wall." },
				{ id = "cake", name = "An old man's cake", at = { 1.4, 0.8 }, prop = "tin", note = "tl_line_cake", say = "He's fast asleep with his mouth open. There's a cake tin on his knees. 'CHILSU, 90', it says, in icing, through the little window." },
				{ id = "girl", name = "A girl's radio", at = { 4, 0.6 }, prop = "radio", say = "She's about ten, she's on her own, and she's the only one who's looked up. 'There's no train coming the other way,' she says. 'I can hear when there is.'" },
			},
		},
		choices = {
			{ label = "Wait for somebody to say what to do", result = { vitality = -3, sanity = -2, log = "Everybody waited for everybody else. It was a girl of ten who got up and turned the wheel. 'It says TURN,' she said. By then you couldn't see the far end of the carriage.", trigger = "tl_line_2" } },
			{ label = "Turn the red wheel", found = "lever", result = { willpower = 1, vitality = -1, log = "It hadn't been turned since the train was built. You had to stand on it. The doors sighed, and opened on the dark, and the whole carriage looked at you as if you knew where to go.", trigger = "tl_line_2" } },
			{ label = "'Left-hand wall! Hold on to a coat!'", found = "map", result = { charisma = 1, vitality = -1, log = "You've no idea where that voice came from. It wasn't one you'd used before. Thirty people put their phones away, and each of them took hold of the coat in front.", setFlags = { "tl_line_led" }, trigger = "tl_line_2" } },
		},
	}),
	T.card({
		id = "tl_line_2", art = "underpass",
		title = "Two Hundred Steps",
		text = "You can't see your own hand. There are thirty people behind you, and each of them is holding on to the coat in front. The first coat is yours. There's a wall, somewhere on your left. You put your fingers out until you find it.",
		play = { kind = "hands", how = "trace", stat = "intelligence", level = 2, seconds = 14, shape = "way", skin = "carry", line = "Follow the wall. Don't lose it.", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "Straight out", result = { intelligence = 1, sanity = 1, log = "You counted out loud, so they'd have something to hold on to. At a hundred and ninety-eight there was a door. 'It said two hundred,' said somebody behind you, crossly. That was how you knew they'd be all right.", trigger = "tl_line_3" } },
			{ label = "The long way", result = { vitality = -1, willpower = 1, log = "You lost the wall, and found a pipe, and lost the pipe. For a while it was three hundred steps, and people had begun to cough. Then there was a draught on your face. It smelled of wet grass.", trigger = "tl_line_3" } },
			{ label = "In a circle", result = { vitality = -2, luck = 1, log = "Somebody took hold of the back of your coat. It was the last man in the line. You'd walked everybody round in a ring. 'This way,' said the girl of ten. 'I can hear outside.' So you followed her.", setFlags = { "tl_line_girl" }, trigger = "tl_line_3" } },
		},
	}),
	T.card({
		id = "tl_line_3", art = "park",
		title = "Count Them Again",
		text = "Everybody's sitting on the grass with black noses, laughing at nothing. You count them. You count them again. There's a cake tin on the grass. There's nobody holding it. The smoke's coming out of the door quite thickly now.",
		play = { kind = "clock", seconds = 13, late = 4, line = "It's getting thicker." },
		choices = {
			{ label = "Go back in for him", result = { vitality = -4, willpower = 1, sanity = 3, log = "He was a hundred and ten steps in, sitting down, with his hat on his knee. 'I dropped the candles,' he said. 'I went back for the candles.' You carried him out. He'd got them all but one.", page = "You led a carriage full of strangers out of a tunnel, and then you went back for one.", setFlags = { "tl_line_back" }, schedule = { event = "tl_line_4", inYears = 10 } } },
			{ label = "Tell the firemen exactly where", result = { intelligence = 1, sanity = 1, log = "'Left-hand wall,' you said. 'He's slow, and he'll have sat down.' They had him out in four minutes. He was cross about the candles. He'd gone back for the candles.", page = "You led a carriage full of strangers out of a tunnel, and you noticed who wasn't there.", setFlags = { "tl_line_told" }, schedule = { event = "tl_line_4", inYears = 10 } } },
			{ label = "Take the tin, and go home", result = { sanity = -5, luck = 1, log = "You told yourself that he'd come out of the other door. You saw it on the news at nine: an old man on a stretcher, shouting about candles. You still had his cake. You couldn't eat it, and you couldn't throw it away.", page = "You led a carriage full of strangers out of a tunnel, and went home with an old man's cake.", setFlags = { "tl_line_took" }, schedule = { event = "tl_line_4", inYears = 10 } } },
			{ label = "You stood there, counting", result = { sanity = -3, charisma = -1, log = "While you were still counting, the girl of ten got up and walked back in with her fingers on the wall. She was gone for six minutes. She came out holding an old man by the sleeve. 'He'd dropped his candles,' she said.", page = "You led a carriage full of strangers out of a tunnel. A girl of ten went back for the last one.", setFlags = { "tl_line_stood" }, schedule = { event = "tl_line_4", inYears = 10 } } },
		},
	}),
	T.card({
		id = "tl_line_4", art = "diner", special = "turn",
		title = "Chilsu Is a Hundred",
		text = "'CHILSU IS A HUNDRED,' says the card. 'Everybody from the last carriage. There'll be a cake. I'll be awake.' There are thirty chairs, and thirty people, and you know every coat. The one at the top of the table has gone quiet. He's looking at you.",
		play = {
			kind = "talk", who = CHILSU, start = { { "tl_line_back", "back" }, { "tl_line_took", "took" }, { "tl_line_stood", "stood" }, "told" },
			nodes = {
				back = { say = "You came back for me. I weighed fifty kilos, and I complained the whole way. I've been trying to work out what to say to you for ten years.", mood = "soft", replies = {
					{ "'You could say happy birthday.'", to = "end_", warm = 2 },
					{ "'How many candles did you save?'", to = "end_", warm = 2 },
				} },
				told = { say = "Left-hand wall, you said. He's slow, and he'll have sat down. I HAD sat down. How did you know that?", mood = "smirk", replies = {
					{ "'I'd seen you asleep.'", to = "end_", warm = 1 },
					{ "'I'd have sat down too.'", to = "end_", warm = 1 },
				} },
				stood = { say = "That's her, there, the tall one. She came in for me. She says you taught her: fingers on the wall. She's a fireman now.", mood = "joy", replies = {
					{ "'I just stood there, Chilsu.'", to = "end_", warm = 1 },
					{ "'She taught me.'", to = "end_", warm = 2 },
				} },
				took = { say = "Somebody took my cake. Lemon. I never got a crumb. I've thought about it more than I've thought about the smoke.", mood = "smirk", replies = {
					{ "(Put a lemon cake on the table.)", to = "end_", warm = 2 },
					{ "'Terrible. Who'd do a thing like that?'", to = "end_", warm = -1 },
				} },
				end_ = { say = "Ninety, I was. I thought that was the end of the line. Then I got ten more, and they've been the best ones. What do you think of that?", mood = "joy", replies = {
					{ "'I think you should cut the cake.'", ends = { { 1, 1 }, { -9, 2 } } },
					{ "'I think I have to go.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "You stayed for the cake", result = { sanity = 5, charisma = 1, vitality = 1, log = "There were a hundred candles. It took all thirty of you to blow them out, holding on to each other's coats. It's every year now. There's always a cake. There's always one candle missing, and he always says whose fault it is.", page = "Everybody from the last carriage has cake together, once a year. You're one of them.", setFlags = { "tl_line_cakes", "tl_k_candle" } } },
			{ label = "You left your card on the chair", result = { sanity = -1, willpower = 1, log = "You were on the stairs when they began to sing. You stopped to listen. Somebody was holding the door open, just a crack, in case. There's still a chair, they say, with your name on it.", page = "Everybody from the last carriage has cake together, once a year. There's a chair with your name on it." } },
		},
	}),
}
