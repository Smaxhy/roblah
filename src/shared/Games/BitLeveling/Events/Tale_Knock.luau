--[[
	TALE: THREE KNOCKS (a Hunter, thirty to fifty-four; strange; Tales.luau). You're pushing a Gate shut,
	and it's nearly closed, and somebody on the other side knocks. You hold it at a hand's width. You
	talk to a voice. Then something small would like to look at the light, and the others are coming.
	It's the one story here where doing nothing is the kindest thing there is to do.
	How it can end: a Gate that shuts itself, or one that never knocks again.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local FORMS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return {
	T.card({
		id = "tl_knock_1", art = "gate_cave", takesSlot = true, gate = true,
		when = { minAge = 30, maxAge = 54, form = FORMS },
		title = "Three Knocks",
		text = "Some Gates shut by themselves. This one wants a push. Everybody else has gone up to the van. You've got your shoulder against it, and it's as good as closed. Then somebody on the other side knocks. Three times. Politely.",
		play = { kind = "hands", how = "hold", stat = "strength", level = 2, seconds = 9, skin = "door", line = "Hold it just there: not shut, and not open.", button = "Hold", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "A hand's width, exactly", result = { strength = 1, willpower = 1, log = "You held it at a hand's width. Nothing came through but air. It was warm, and it smelled of rain on a road.", setFlags = { "tl_knock_steady" }, trigger = "tl_knock_2" } },
			{ label = "It slipped, and you caught it", result = { strength = 1, sanity = -1, log = "It swung in, and it swung out, and you caught it with your foot. 'Sorry,' said somebody. You were fairly sure that it wasn't you.", trigger = "tl_knock_2" } },
			{ label = "It swung wide open", result = { vitality = -2, sanity = -2, log = "It got away from you and opened as wide as a barn. There was nothing there but dark. Then, quite gently, somebody on the other side pushed it back to you. They held it at a hand's width, and waited.", trigger = "tl_knock_2" } },
		},
	}),
	T.card({
		id = "tl_knock_2", art = "gate_cave",
		title = "Excuse Me",
		text = "There are two small lights in the gap. They might be eyes. They're about as high up as your belt. They blink, one after the other, like somebody who's only read about how it's done.",
		play = {
			kind = "talk", who = { name = "The voice", title = "Behind the Gate", eyes = { 150, 220, 255 } }, start = "a",
			nodes = {
				a = { say = "Excuse me. Is somebody there? We knock on all of them. Nobody's ever knocked back.", mood = "curious", replies = {
					{ "(Knock back. Three times.)", to = "b", warm = 2 },
					{ "'What are you?'", to = "b" },
					{ "'Go away.'", to = "c" },
				} },
				c = { say = "Oh. That's what the last one said. He was running, though. You aren't running.", mood = "sad", replies = {
					{ "'No. I'm not.'", to = "b", warm = 1 },
					{ "(Shut it.)", ends = 3 },
				} },
				b = { say = "We live here. It's dark. Then one of these opens, and there's a light, and the big ones all run at it. They don't come back. Is it nice there? Is that why?", mood = "curious", replies = {
					{ "'No. We stop them. They hurt people.'", to = "d", warm = 1 },
					{ "'It's nice. It rains a lot.'", to = "d", warm = 2 },
					{ "'What do YOU want?'", to = "d" },
				} },
				d = { say = "There's a small one here. She's never seen it. She only wants to look. Then you can shut it, and we'll push from our side. It goes quicker with two.", mood = "soft", replies = {
					{ "'Only to look, then.'", ends = 1 },
					{ "'I can't. I'm sorry.'", ends = 2 },
					{ "(Shut it.)", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "'Only to look.'", result = { sanity = 1, willpower = 1, log = "There was some whispering, a long way down. Somebody was being told to wipe her feet. Then the two lights moved over, to make room.", setFlags = { "tl_knock_look" }, trigger = "tl_knock_3" } },
			{ label = "'I'm sorry.'", result = { sanity = -2, willpower = 1, log = "'No,' said the voice. 'It's all right. You said sorry.' And it pushed, from the other side. It did go quicker with two.", page = "Somebody knocked on a Gate from the inside. You said that you were sorry.", setFlags = { "tl_knock_sorry" }, schedule = { event = "tl_knock_4", inYears = 8 } } },
			{ label = "You shut it", result = { strength = 1, sanity = -4, log = "It shut with a click. You stood there with your hand flat against it. After a while there were three more knocks. They were very quiet. Then there weren't any.", page = "Somebody knocked on a Gate from the inside. You shut it.", setFlags = { "tl_knock_shut" }, schedule = { event = "tl_knock_5", inYears = 8 } } },
		},
	}),
	T.card({
		id = "tl_knock_3", art = "gate_cave",
		when = { flags = { "tl_knock_look" } },
		title = "The Small One",
		text = "One eye comes up to the gap, no bigger than a coat button. It looks at your lamp. It doesn't blink at all. Behind you there are boots in the passage, and somebody's calling your name. They're coming to see what's keeping you.",
		play = { kind = "clock", seconds = 12, late = 4, line = "They're nearly here." },
		choices = {
			{ label = "'That's enough. I have to shut it.'", result = { willpower = 1, sanity = 1, log = "'Thank you,' said the voice. The small one said something too. It wasn't a word, but you knew what it was. They pushed when you pushed. When the others came round the corner you were dusting off your hands.", page = "You let somebody small look at your lamp, through a Gate, for as long as you dared.", setFlags = { "tl_knock_kind" }, schedule = { event = "tl_knock_4", inYears = 8 } } },
			{ label = "Give her the lamp", result = { money = -1, luck = 1, sanity = 3, log = "You put it through the gap. It was a good lamp. You heard it go off into the dark, very slowly, with a great many feet around it. Then you had to find your own way up, with one hand on the wall.", page = "You gave your lamp away, through a Gate, to somebody small.", setFlags = { "tl_knock_kind", "tl_knock_lamp" }, schedule = { event = "tl_knock_4", inYears = 8 } } },
			{ label = "Call the others over to see", result = { charisma = 1, sanity = -4, log = "You only wanted somebody else to see it. There was a shout, and then there was a sword. When you'd finished saying 'wait', the Gate was shut, and there was a scratch on it as high as your belt.", page = "You called the others over to see. You'd only wanted somebody else to see it.", setFlags = { "tl_knock_shut" }, schedule = { event = "tl_knock_5", inYears = 8 } } },
			{ label = "You just let her look", result = { sanity = 5, charisma = -1, log = "You did nothing at all. You stood there with the lamp, and she looked at it for as long as she liked. Then the Gate closed, very softly, from the other side. 'What kept you?' said the leader. 'Nothing,' you said.", page = "Somebody small looked at your lamp, through a Gate, for as long as she liked. You didn't do a thing.", setFlags = { "tl_knock_kind" }, schedule = { event = "tl_knock_4", inYears = 8 } } },
		},
	}),
	T.card({
		id = "tl_knock_4", art = "hunter_plaza", special = "wonder", gate = true,
		when = { notFlags = { "tl_knock_shut" } },
		title = "It Goes Quicker With Two",
		text = "A Gate opens in the worst place there is: a school yard, at ten past ten. Everybody runs. You're the nearest, so you go in through the railings on your own. The Gate's wide open, and it's dark. Nothing comes out. Then somebody knocks. Three times.",
		choices = {
			{ label = "Knock back", result = { luck = 2, sanity = 5, log = "You knocked. It began to close. You hadn't touched it. You put your shoulder to it anyway, and it went quicker with two. There was a light on, on the other side, right up to the end. It was a small one, and somebody was holding it up for you to see by.", page = "A Gate opened in a school yard. Somebody on the other side shut it for you.", setFlags = { "tl_knock_twice", "tl_k_knocks" } } },
			{ label = "Shut it, and tell nobody", result = { strength = 1, sanity = 2, willpower = 1, log = "It was in every paper: HUNTER SHUTS GATE WITH ONE HAND. They worked out how strong you'd have to be. You've never put them right. It was a good deal more than one hand.", page = "A Gate opened in a school yard, and you shut it with one hand, the papers said.", setFlags = { "tl_knock_twice", "tl_k_knocks" } } },
			{ label = "Tell the Association everything", result = { charisma = -2, willpower = 2, sanity = 1, log = "They wrote it all down, and then they gave you a week off. But there's a new line in the handbook now, at the back, in small print. Before you shut it, it says, knock.", page = "You told the Association that somebody on the other side had knocked. There's a line about it in the handbook now.", setFlags = { "tl_knock_twice", "tl_k_knocks" } } },
		},
	}),
	T.card({
		id = "tl_knock_5", art = "hunter_plaza", special = "turn", gate = true,
		when = { flags = { "tl_knock_shut" } },
		title = "Nobody Knocks",
		text = "A Gate opens in a school yard, at ten past ten. You're the nearest. You go in through the railings on your own. It's wide open, and it's dark. You stand there, and you listen. You find that you've got your hand up, as if you were going to knock.",
		choices = {
			{ label = "Knock", result = { sanity = 2, strength = -1, vitality = -2, log = "You knocked three times. Nobody knocked back. It took you and nine other people to push it shut. It was very heavy. 'What was the knocking for?' said one of them, on the way out. 'Manners,' you said.", page = "You knocked on a Gate, once, and nobody was there. You still do it. It's only manners." } },
			{ label = "Push", result = { strength = 2, vitality = -3, log = "It weighed as much as a house. You got it shut an inch at a time, with your back against it, and there wasn't any help from the other side. You'd never noticed before that there could have been.", page = "You pushed a Gate shut on your own, an inch at a time. There wasn't any help from the other side." } },
		},
	}),
}
