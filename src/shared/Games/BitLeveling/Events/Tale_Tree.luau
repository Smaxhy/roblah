--[[
	TALE: THE SECOND TREE (anybody, thirty to fifty; funny; Tales.luau). The boy next door is a tree in
	the school play, and he gave you the only ticket. The curtain's going up, and your phone buzzes.
	Stay, and it turns out that they're one tree short. Go, and he does the whole play for you at
	midnight, in your kitchen, in his pyjamas.
	How it can end: a seat in a real theatre with your name on it, sat in or not.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local TAEO = T.who("Taeo", "Second Tree", 8, { figure = "masculine", hair = 13477818, hairDye = "chestnut", skin = "light", eyes = "brown", eyeShape = "round", build = "slim", top = "hoodie", topColor = "forest", bottom = "joggers", bottomColor = "brown" })

return {
	T.card({
		id = "tl_tree_1", art = "theater", takesSlot = true,
		when = { minAge = 30, maxAge = 50 },
		title = "Row C",
		text = "The school hall's gone dark. Taeo from next door is the Second Tree. He's been practising in the lift for a month. He had one ticket, and he put it under your door himself. The curtain twitches. In your pocket, your phone starts to buzz. It's work.",
		play = { kind = "clock", seconds = 11, late = 4, line = "It's going to ring out loud in a second." },
		choices = {
			{ label = "Turn it off", result = { money = -1, sanity = 2, log = "You held the button down till it went black. It was the bravest thing that you'd done all month. The curtain went up. There was one tree.", setFlags = { "tl_tree_stayed" }, trigger = "tl_tree_2" } },
			{ label = "Slip out, and take it", result = { money = 2, sanity = -2, log = "You were only going to be a minute. It was an hour and ten. When you came back they were stacking the chairs. On yours was a programme, with a cross next to SECOND TREE, so that you'd know which one.", setFlags = { "tl_tree_left" }, trigger = "tl_tree_3" } },
			{ label = "Answer it, under your coat", result = { intelligence = 1, charisma = -1, sanity = -1, log = "'I can't talk,' you whispered. 'I'm watching a tree.' You were told several things about that. When you came out from under your coat, everybody in Row C was looking at you, and so was the First Tree.", setFlags = { "tl_tree_stayed" }, trigger = "tl_tree_2" } },
			{ label = "You froze. It rang.", result = { charisma = -2, luck = 1, log = "It's got a very loud ring. You chose it yourself. It played all the way through. The First Tree forgot his line, and then he forgot where he was, and then he ran off, with his branches out, in tears.", setFlags = { "tl_tree_stayed" }, trigger = "tl_tree_2" } },
		},
	}),
	T.card({
		id = "tl_tree_2", art = "theater",
		when = { flags = { "tl_tree_stayed" } },
		title = "One Tree Short",
		text = "The First Tree isn't coming back. A teacher runs along Row C, looking for anybody who's tall. She stops at you. The next thing you know, you're holding two branches, and there's a light in your eyes. 'Just do what I do,' says Taeo, without moving his mouth.",
		play = { kind = "hands", how = "beat", stat = "charisma", level = 2, seconds = 9, skin = "drum", line = "The wind's blowing. Sway when he sways.", button = "Sway", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "You were a very good tree", result = { charisma = 2, sanity = 3, log = "You swayed. The hall went quite still. A man in Row F took his hat off. Afterwards somebody's grandmother said that she'd believed in you completely.", setFlags = { "tl_tree_tree" }, trigger = "tl_tree_3" } },
			{ label = "You were a tree", result = { charisma = 1, sanity = 2, log = "You were half a second behind the wind, all the way through. 'That's fine,' said Taeo, out of the corner of his mouth. 'You're a big one. It takes longer.'", setFlags = { "tl_tree_tree" }, trigger = "tl_tree_3" } },
			{ label = "You fell on the castle", result = { charisma = -1, sanity = 1, luck = 1, log = "You swayed the wrong way, and you went on swaying. It was a good castle. It had taken them all of March. There was a silence, and then the biggest cheer that hall has ever heard.", setFlags = { "tl_tree_tree", "tl_tree_fell" }, trigger = "tl_tree_3" } },
		},
	}),
	T.card({
		id = "tl_tree_3", art = "home",
		title = "Afterwards",
		text = "There's a knock, quite low down on the door. It's long past his bedtime. Taeo's in his pyjamas, and he's still got the leaves on. He comes straight in, and he stands in the middle of your kitchen, and he looks at you.",
		play = {
			kind = "talk", who = TAEO, start = { { "tl_tree_left", "left" }, { "tl_tree_fell", "fell" }, "stayed" },
			nodes = {
				left = { say = "Your chair was empty. I looked at it the whole time. It's all right. My gran falls asleep in them. So I've come to do it here.", mood = "resolute", replies = {
					{ "(Turn your phone off. Sit down.)", to = "play_", warm = 2 },
					{ "'It's late, Taeo.'", to = "late" },
				} },
				stayed = { say = "You were taller than me. You did the wind and everything. Nobody's ever been a tree WITH me before.", mood = "joy", replies = {
					{ "'I had a good teacher.'", to = "play_", warm = 2 },
					{ "'My arms hurt.'", to = "play_", warm = 1 },
				} },
				fell = { say = "You fell on the CASTLE. It was the best bit. Everybody's asked me if I know you. I said yes. I said it was on purpose.", mood = "joy", replies = {
					{ "'It was. Definitely.'", to = "play_", warm = 2 },
					{ "'I'm so sorry about the castle.'", to = "play_", warm = 1 },
				} },
				late = { say = "I know. I'll do it fast. You only have to watch. It's only the one line.", mood = "shy", replies = {
					{ "(Sit down, and watch.)", to = "play_", warm = 1 },
					{ "'Tomorrow. I promise.'", ends = 2 },
				} },
				play_ = { say = "'I AM THE TREE THAT SAW IT ALL.' That's my line. That's all of it. What do trees do when everybody's gone home?", mood = "curious", replies = {
					{ "'Write that down. That's a play.'", ends = 1 },
					{ "'They go to bed, Taeo.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "You found him a pencil", result = { sanity = 3, charisma = 1, addRelation = { kind = "friend", name = "Taeo", age = 8, bond = 60 }, log = "You wrote it down on the back of the programme, both of you, till his gran came to look for him. It was four pages long. Everybody in it was a tree. It was quite good, actually.", page = "The boy next door was a tree in a play. The two of you wrote him another one.", setFlags = { "tl_tree_wrote" }, schedule = { event = "tl_tree_4", inYears = 14 } } },
			{ label = "You walked him home", result = { sanity = 1, willpower = 1, log = "It was nine steps. He was asleep on his feet by the sixth. You found leaves in your kitchen for a month: behind the kettle, in the toaster, in your good shoes.", page = "The boy next door was a tree in a play. You found leaves in your kitchen for a month.", setFlags = { "tl_tree_home" }, schedule = { event = "tl_tree_4", inYears = 14 } } },
		},
	}),
	T.card({
		id = "tl_tree_4", art = "theater", special = "turn",
		title = "The Tree That Saw It All",
		text = "There's an envelope under the door, as if somebody quite small had pushed it there. It's a ticket. It's for a real theatre, with a chandelier. THE SECOND TREE, it says, A PLAY BY TAEO. Row C. Your name's on the seat, on a little brass plate. It's tonight, and you're meant to be working.",
		choices = {
			{ label = "Turn your phone off, and go", result = { money = -1, sanity = 5, charisma = 1, log = "It was about a tree, and an empty chair, and it was the funniest thing you've ever seen, till the end, when it wasn't. When the lights came up he was looking at Row C. He'd been looking at it all night.", page = "Taeo wrote a play. There's a seat in Row C with your name on it. You were in it.", setFlags = { "tl_k_leaf" } } },
			{ label = "Take his gran, and sit on the stairs", result = { sanity = 4, vitality = -1, charisma = 1, log = "You gave her the seat. She was ninety, and she'd never once stayed awake in a theatre. She stayed awake. You sat on the step beside her, and she held on to your sleeve from the tree's first line to its last.", page = "Taeo wrote a play. You gave your seat to his gran, and she stayed awake for all of it.", setFlags = { "tl_k_leaf" } } },
			{ label = "You can't. Send flowers.", result = { money = 1, sanity = -4, log = "He rang the next day to say thank you for them. He said that it had gone very well. He said that the seat had been empty, and it was all right. It was a play about that, he said. It had worked rather nicely.", page = "Taeo wrote a play about an empty chair. Yours was empty." } },
		},
	}),
}
