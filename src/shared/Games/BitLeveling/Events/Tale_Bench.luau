--[[
	TALE: SIT DOWN OR GO AWAY (anybody, sixty to seventy-six; Tales.luau). A man on your bench is
	playing a board game against nobody, and losing. You talk; and then it's sixty-one Thursdays later,
	it's your move, and you could win. Take your time: here the clock's in no hurry either.
	How it can end: a girl with the board on her knees, who says that it's still your move; or a small
	brass plate.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local PAE = T.who("Mr. Pae", "On your bench", 79, { figure = "masculine", hair = "k_buzz", hairDye = "white", beard = "full", skin = "tan", eyes = "dark", build = "slim", top = "coat", topColor = "forest", bottom = "slacks", headwear = "beret" })

return {
	T.card({
		id = "tl_bench_1", art = "park", takesSlot = true,
		when = { minAge = 60, maxAge = 76 },
		title = "Sit Down or Go Away",
		text = "There's a man on your bench. It's been your bench since you stopped working. He's got a board out, with black stones and white stones, and he's playing against nobody, and he's losing. 'Sit down or go away,' he says. 'You're in my light.'",
		play = {
			kind = "talk", who = PAE, start = "a",
			nodes = {
				a = { say = "Well? Black or white? I've been playing white all morning, and I don't like the way he looks at me.", mood = "stern", replies = {
					{ "'I don't know how to play.'", to = "b", warm = 1 },
					{ "'That's my bench.'", to = "c" },
					{ "(Sit down. Pick up a black stone.)", to = "b", warm = 2 },
				} },
				b = { say = "No, no, NO. Not there. That's how you put down a cup of tea. You put a stone down as if it's going to be there tomorrow.", mood = "fierce", replies = {
					{ "(Put it down again. Harder.)", to = "d", warm = 1 },
					{ "'It's only a game.'", to = "d" },
				} },
				c = { say = "I don't see your name on it. I've looked. I had to look for something. I've been coming here since April, and nobody's sat down.", mood = "tired", replies = {
					{ "'Well, I'm sitting down now.'", to = "b", warm = 2 },
					{ "'You could try asking nicely.'", to = "d" },
				} },
				d = { say = "You play like a man falling down the stairs. I haven't had such a good time since I retired. Thursdays. Ten o'clock. Bring something to eat.", mood = "smirk", replies = {
					{ "'Thursday, then.'", ends = 1 },
					{ "'I'm busy on Thursdays.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "Thursdays, ten o'clock", result = { intelligence = 1, sanity = 3, log = "You lost. You lost the next Thursday, and all of June. He ate every sandwich that you brought, and he told you what was wrong with each of them. You'd begun to lie awake on Wednesdays, thinking about the top left-hand corner.", setFlags = { "tl_bench_on" }, schedule = { event = "tl_bench_2", inYears = 1 } } },
			{ label = "'I'm busy.' You weren't.", result = { sanity = -2, willpower = 1, log = "You went round the other way after that. You could see the bench from the bridge. He played white against black till it got cold. Sometimes he looked up. It's quite a long way, from the bridge.", page = "A man on a bench asked you to play on Thursdays. You said you were busy.", setFlags = { "tl_bench_off" }, schedule = { event = "tl_bench_4", inYears = 2 } } },
		},
	}),
	T.card({
		id = "tl_bench_2", art = "park",
		when = { flags = { "tl_bench_on" } },
		title = "The Sixty-First Thursday",
		text = "You've never beaten Mr. Pae. Not once, in sixty-one Thursdays. But there it is: one stone, bottom right, and it's over. He hasn't seen it. His hand was shaking when he put the last one down. He's looking at the board the way you'd look at a house with the lights off.",
		play = { kind = "clock", seconds = 16, late = 4, line = "It's your move." },
		choices = {
			{ label = "Put it bottom right. Win.", result = { intelligence = 2, sanity = -1, log = "He looked at it for a full minute. Then he stood up, and took off his hat, and he bowed to you. 'At LAST,' said Mr. Pae. 'I thought I'd have to die first.' You both laughed. He laughed a bit longer than you did.", page = "It took you sixty-one Thursdays to beat Mr. Pae. He took his hat off.", setFlags = { "tl_bench_won" }, schedule = { event = "tl_bench_3", inYears = 1 } } },
			{ label = "Put it somewhere silly", result = { charisma = 1, sanity = 1, log = "He looked at your stone, and he looked at the bottom right-hand corner. Then he looked at you. 'That's the rudest thing anyone's ever done to me,' said Mr. Pae. He ate your sandwich. He didn't say what was wrong with it.", page = "You could have beaten Mr. Pae, once. You put the stone somewhere silly. He knew.", setFlags = { "tl_bench_let" }, schedule = { event = "tl_bench_3", inYears = 1 } } },
			{ label = "'How long's your hand done that?'", result = { charisma = 1, sanity = -2, log = "'Since Easter,' he said. 'I wasn't going to say, and you weren't going to ask. That was the arrangement.' You moved the stones for him after that. He told you where. You never once put one down like a cup of tea.", page = "You asked Mr. Pae about his hand. After that you moved the stones for both of you.", setFlags = { "tl_bench_hand" }, schedule = { event = "tl_bench_3", inYears = 1 } } },
			{ label = "You took your time", result = { sanity = 2, luck = 1, log = "You took so long that he fell asleep. You sat there with the stone in your hand, and you didn't move, in case it woke him. The sun went right round the bench. 'I was about to win,' said Mr. Pae, when he opened his eyes.", page = "It was your move, and Mr. Pae fell asleep. You let him.", setFlags = { "tl_bench_slept" }, schedule = { event = "tl_bench_3", inYears = 1 } } },
		},
	}),
	T.card({
		id = "tl_bench_3", art = "park", special = "loss",
		when = { flags = { "tl_bench_on" } },
		title = "It's Your Move",
		text = "It's Thursday, and it's ten o'clock. There's a girl on the bench with the board on her knees. She's about nineteen, and she's got his hat on. She's set it out exactly the way that it was. 'He wrote it down,' she says. 'Every stone. He said to tell you that it's your move.'",
		choices = {
			{ label = "Finish it with her", result = { intelligence = 1, sanity = 4, charisma = 1, log = "She put her stones down as if they'd be there tomorrow. You were quite sure that you had her. Then she put one top left. You looked at it for a full minute. You took your hat off.", page = "Mr. Pae's granddaughter finished the game for him. He won.", setFlags = { "tl_k_stones" } } },
			{ label = "Leave it just as it is", result = { sanity = 2, willpower = 1, log = "You both looked at it till it began to rain. Then she put the lid on, very carefully, with all of the stones in their places. It's under your bed. It's still your move.", page = "Mr. Pae left you a game with your move in it. You've never made it.", setFlags = { "tl_k_stones" } } },
			{ label = "Tell her what was wrong with the sandwich", result = { charisma = 2, sanity = 3, log = "She'd brought one. You told her. She looked up, very fast, and then she laughed till the hat fell off. 'He did that to everybody?' said the girl. 'Only on Thursdays,' you said. 'Black or white?'", page = "Mr. Pae's granddaughter comes on Thursdays now. You tell her what's wrong with the sandwiches.", setFlags = { "tl_k_stones" } } },
		},
	}),
	T.card({
		id = "tl_bench_4", art = "park", special = "turn",
		when = { flags = { "tl_bench_off" } },
		title = "A Small Brass Plate",
		text = "There's nobody on the bench. There hasn't been all spring. You go the short way round, for once, and there's a small brass plate on the back of it. SIT DOWN OR GO AWAY, it says. M. PAE, THURSDAYS. There's one black stone on the seat, as if somebody had just got up.",
		choices = {
			{ label = "Sit down", result = { sanity = 3, intelligence = 1, log = "You sat there till the light went. A boy came past with a ball. 'You're in my light,' you said. He stopped. 'What are you doing?' said the boy. 'Losing,' you said. 'Black or white?'", page = "You sat down on Mr. Pae's bench, in the end. You're there on Thursdays.", setFlags = { "tl_k_stones" } } },
			{ label = "Take the stone home", result = { sanity = -1, luck = 1, log = "It's in the pocket of your coat. You put it down on things, now and then: the table, the window sill, the arm of the chair. You put it down as if it's going to be there tomorrow. You don't know who told you that.", page = "You never did sit down with the man on the bench. You've got one of his stones.", setFlags = { "tl_k_stones" } } },
		},
	}),
}
