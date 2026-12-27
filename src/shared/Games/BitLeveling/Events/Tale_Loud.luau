--[[
	TALE: THE LOUDEST MAN IN THE WORLD (anyone with a licence, twenty-two to forty; funny, till it
	isn't; Tales.luau). A tank who sings, because monsters can't stand it. You talk to him in the van,
	you clap along in the dark, and four years later the singing stops in the middle of a line.
	How it can end: forty children who know a song about a goat, or thirty-nine verses on a tape.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local DALSU_ = { figure = "masculine", hair = "k_slick", hairDye = "jet", beard = "full", skin = "warm", eyes = "brown", build = "heavy", bottom = "cargo" }
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return {
	T.card({
		id = "tl_loud_1", art = "gate_street", takesSlot = true, gate = true,
		when = { minAge = 22, maxAge = 40, form = HUNTERS },
		title = "The Loudest Man in the World",
		text = "The tank on today's team is called Dalsu. He's the size of a wardrobe, and he hasn't stopped singing since he got in the van. It's all one song. It's about a goat. You're quite sure that they can hear him inside the Gate.",
		play = {
			kind = "talk", who = T.who("Dalsu", "Tank", 34, DALSU_, { top = "tactical", topColor = "orange", extra = "headband" }), start = "a",
			nodes = {
				a = { say = "You're new! Do you sing? Monsters can't STAND it. They come straight for me, and then nobody else gets bitten. It's science!", mood = "grin", replies = {
					{ "'What's the song about?'", to = "goat", warm = 1 },
					{ "'Could you do it a bit quieter?'", to = "quiet" },
					{ "(Join in with the chorus.)", to = "goat", warm = 2, note = "tl_loud_sang" },
				} },
				quiet = { say = "That's the one thing I can't do. I was quiet once. My first Gate. I held my breath, and they walked right past me, to the next man.", mood = "sad", replies = {
					{ "'Then be loud.'", to = "goat", warm = 2 },
					{ "'I still need to hear myself think.'", ends = 2 },
				} },
				goat = { say = "It's a goat who goes up a mountain, because nobody's told her not to. It was my gran's. There are forty verses. I know thirty-nine.", mood = "playful", replies = {
					{ "'What happens in the last one?'", ends = 1 },
					{ "'Teach me the chorus.'", ends = 1 },
					{ "'Thirty-nine's plenty.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "You learned the chorus", result = { charisma = 1, sanity = 2, log = "'Nobody knows!' said Dalsu. 'That's the trouble with it! She never told me if the goat gets there!' It took the whole drive to learn the chorus. It goes 'Up, up, up.' There isn't any more of it than that.", trigger = "tl_loud_2" } },
			{ label = "You put your earplugs in", result = { willpower = 1, sanity = -1, log = "He hummed instead. He hummed like a lorry going up a hill. You could feel it in your teeth, and in the seat, and in the seat belt.", trigger = "tl_loud_2" } },
		},
	}),
	T.card({
		id = "tl_loud_2", art = "gate_cave", gate = true,
		title = "Up, Up, Up",
		text = "There are nine crawlers, and they've all turned round to look at Dalsu. He's giving them verse twelve with his arms out. Then he gets to the chorus, and he goes purple, and he points at you. He's got to breathe some time.",
		play = { kind = "hands", how = "beat", stat = "charisma", level = 2, seconds = 9, skin = "drum", line = "Clap! Keep them looking at him!", button = "Clap", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "The best chorus of the day", result = { charisma = 2, sanity = 2, log = "UP, UP, UP. It rang all the way down to the bottom of the Gate. Not one of the nine looked at anybody else. When it was over the whole team was singing, and somebody was doing a harmony.", page = "You sang about a goat in a Gate, with the loudest man in the world.", setFlags = { "tl_loud_good" }, schedule = { event = "tl_loud_3", inYears = 4 } } },
			{ label = "It held together", result = { charisma = 1, vitality = -1, log = "You lost it in the middle, and one of the nine looked at you. You found it again. 'UP!' roared Dalsu, and it looked back at him. You've got a small scar from that. It's shaped like a comma.", page = "You sang about a goat in a Gate. You lost your place once, and it cost you a comma.", schedule = { event = "tl_loud_3", inYears = 4 } } },
			{ label = "They stopped, and stared at you", result = { luck = 1, sanity = -1, log = "You were so far off the beat that all nine of them stopped. They looked at you. It seemed to be pity. Dalsu hit them while they were thinking about it. 'NEVER do that again,' he said, 'unless we're in trouble.'", page = "You sang about a goat in a Gate, so badly that the monsters stopped to listen.", schedule = { event = "tl_loud_3", inYears = 4 } } },
		},
	}),
	T.card({
		id = "tl_loud_3", art = "gate_cave", special = "turn", gate = true,
		title = "Verse Twenty-Six",
		text = "It's four years later: the same van, the same team, the same goat. You're nearly out. Behind you, in the dark, the singing stops in the middle of a line. It's never done that before. The leader's counting heads, and the Gate's beginning to close.",
		play = { kind = "clock", seconds = 11, late = 3, line = "The Gate's closing." },
		choices = {
			{ label = "Go back in, singing", result = { charisma = 2, vitality = -3, sanity = 2, log = "You only knew the chorus. You sang it nine times, walking into the dark. The tenth time, somebody hoarse came in underneath. He was holding up a wall. There were three people behind him. You can't hold up a wall and sing, it turns out.", page = "Dalsu stopped singing in the middle of a line. You went back in for him, singing.", setFlags = { "tl_loud_saved" }, schedule = { event = "tl_loud_4", inYears = 6 } } },
			{ label = "Hold the Gate, and send the healer", result = { willpower = 2, strength = 1, vitality = -2, log = "It took eleven minutes, and it was like holding a lift door for a whole street. They carried him out on a door. The dust had got his voice. 'Did they come for me?' he whispered. He meant the monsters. They had. Every one of them.", page = "Dalsu stopped singing in the middle of a line. You held the Gate open till they'd carried him out.", setFlags = { "tl_loud_saved", "tl_loud_whisper" }, schedule = { event = "tl_loud_4", inYears = 6 } } },
			{ label = "Walk out with the others", result = { sanity = -6, willpower = 1, log = "Everybody was there but one. The Gate shut with a small click. Nobody said anything in the van. After about a mile, somebody began to hum, very quietly, about a goat. It was you.", page = "Dalsu stopped singing in the middle of a line. You were nearly out. You kept walking.", remember = { k = "left", what = "the day Dalsu stopped singing", where = "a Gate", who = "Dalsu" }, setFlags = { "tl_loud_lost" }, schedule = { event = "tl_loud_5", inYears = 5 } } },
		},
	}),
	T.card({
		id = "tl_loud_4", art = "park", special = "turn",
		when = { flags = { "tl_loud_saved" } },
		title = "Forty Verses",
		text = "In the park, forty small children are singing about a goat. They're all doing it at once, and no two of them are at the same place. In front of them, with his eyes shut and his arms going, is a man the size of a wardrobe.",
		play = {
			kind = "talk", who = T.who("Dalsu", "Music teacher", 44, DALSU_, { top = "cardigan", topColor = "orange", hairDye = "silver" }), start = { { "tl_loud_whisper", "whisper" }, "loud" },
			nodes = {
				whisper = { say = "(He whispers it.) I can't sing any more. So I got forty of these. They're much louder than I ever was. Aren't they TERRIBLE?", mood = "joy", replies = {
					{ "'They're the worst I've ever heard.'", to = "last", warm = 1 },
					{ "'Do you miss it?'", to = "last", warm = 1 },
				} },
				loud = { say = "THERE you are! Listen to them! I give each one a verse. There's just the one little girl at the end, look, with nothing to sing. Number forty.", mood = "joy", replies = {
					{ "'You never found out, then.'", to = "last", warm = 1 },
					{ "'Give her the chorus.'", to = "last" },
				} },
				last = { say = "So we've had a vote, and you're going to write it. You were there. Does the goat get to the top? She'd like to know. So would I.", mood = "curious", replies = {
					{ "'She gets there. Then she comes home.'", ends = 1 },
					{ "'She's still going up.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "The goat came home", result = { charisma = 2, sanity = 4, addRelation = { kind = "friend", name = "Dalsu", age = 44, bond = 72 }, log = "It took you a week, and it was four lines long. The little girl sang it by herself, with her hands behind her back. The loudest man in the world had to go and stand behind a tree.", page = "You wrote the last verse of the song about the goat. She got to the top, and then she came home.", setFlags = { "tl_loud_verse", "tl_k_verse" } } },
			{ label = "She's still going up", result = { willpower = 1, sanity = 4, addRelation = { kind = "friend", name = "Dalsu", age = 44, bond = 70 }, log = "'So it never ends,' said Dalsu. 'There's always one more.' They sing it like that now, round and round, till somebody's mother comes. You can hear it from your window, on Saturdays. You can hear it from every window.", page = "You wrote the last verse of the song about the goat. She's still going up.", setFlags = { "tl_loud_verse", "tl_k_verse" } } },
		},
	}),
	T.card({
		id = "tl_loud_5", art = "home", special = "loss",
		when = { flags = { "tl_loud_lost" } },
		title = "Thirty-Nine Verses",
		text = "A tape comes in the post, from Dalsu's sister. 'He'd want the team to have it,' says the note. You find something to play it on. It's him. It's all thirty-nine. Then he laughs. 'I haven't got the last one,' he says. 'Somebody finish it for me.'",
		choices = {
			{ label = "Finish it for him", result = { charisma = 2, sanity = 3, log = "You sat up till two with a pencil. It was four lines long. You sang it to the machine, with the button held down, and you got the beat wrong. You left it wrong. He'd have liked that.", page = "Dalsu left a song with the last verse missing. You wrote it, and you got the beat wrong.", setFlags = { "tl_loud_verse", "tl_k_verse" } } },
			{ label = "Play it in the van", result = { sanity = 1, willpower = 1, vitality = -1, log = "You played it on the way to every Gate for a year. The new ones thought you were mad. Then one day they were all doing the chorus, and not one of them had ever met him.", page = "Dalsu left a song behind. Your whole team knows it now. None of them ever met him.", setFlags = { "tl_k_verse" } } },
			{ label = "Put it away. You can't.", result = { sanity = -3, willpower = 1, log = "You put it in the drawer. It was a very quiet drawer. Now and then, when you're on your own, and it's late, you find that you've been humming.", page = "Dalsu left you a song on a tape. You've only played it once." } },
		},
	}),
}
