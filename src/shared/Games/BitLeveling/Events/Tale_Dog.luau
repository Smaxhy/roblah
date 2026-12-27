--[[
	TALE: MONSTER (five to nine; Tales.luau). Everybody knows there's a monster behind the door under
	the stairs. You hold the door shut with both hands; then it sighs. A talk with Mr. Gu, who wrote
	NO DOGS on the board himself. And ten years on, one of two goodbyes, or one of two hellos.
	How it can end: a dog called Monster grows old in your building, or he finds thirty-one people.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local GU = T.who("Mr. Gu", "Looks after the building", 63, { figure = "masculine", hair = "k_buzz", hairDye = "ash_blonde", beard = "chops", skin = "tan", eyes = "dark", build = "broad", top = "jacket", topColor = "khaki", bottom = "slacks", extra = "cap" })

return {
	T.card({
		id = "tl_dog_1", art = "underpass", takesSlot = true,
		when = { minAge = 5, maxAge = 9 },
		title = "The Door Under the Stairs",
		text = "Everybody in the building knows there's a monster behind the door under the stairs. Somebody had to go and look, and you drew the short straw. You open the door. Two yellow eyes open as well. You shut it. Now it's pushing.",
		play = { kind = "hands", how = "hold", stat = "strength", level = 1, seconds = 8, skin = "door", line = "Keep it shut! It's stronger than you are.", button = "Hold", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "You held it shut", result = { strength = 1, willpower = 1, log = "You held it until the pushing stopped. Then there was a new noise, through the keyhole. It was a sigh. Monsters don't sigh, you thought. You opened the door.", trigger = "tl_dog_2" } },
			{ label = "A nose got out", result = { strength = 1, luck = 1, log = "A nose came round the edge. It was big and black and wet, and it sneezed on you. You'd never been sneezed on by a monster before. You opened the door.", trigger = "tl_dog_2" } },
			{ label = "It got out, all of it", result = { vitality = -1, luck = 2, log = "The door flew open and it landed on top of you. It had a great many teeth. It had a tongue as well, and that was the part it used.", trigger = "tl_dog_2" } },
		},
	}),
	T.card({
		id = "tl_dog_2", art = "hall",
		title = "The First Rule on the Board",
		text = "It's a dog. It's the biggest dog you've ever seen, and the most frightened. It's got a bit of rope round its neck, and it's sitting on your foot. At the top of the stairs is Mr. Gu, who looks after the building. He's got his broom.",
		play = {
			kind = "talk", who = GU, start = "a",
			nodes = {
				a = { say = "No dogs. It's the first rule on the board. I ought to know. I wrote the board.", mood = "stern", replies = {
					{ "'It isn't a dog. It's a monster.'", to = "b", warm = 1 },
					{ "'Please, Mr. Gu.'", to = "c", warm = 1 },
					{ "'He was here before us.'", to = "c" },
				} },
				b = { say = "Is it. There's nothing on the board about monsters. What does it eat?", mood = "curious", replies = {
					{ "'Toast. And children.'", to = "c", warm = 1 },
					{ "'Caretakers.'", to = "c" },
				} },
				c = { say = "I had one. On the farm, before the Gates. I'm not going to talk about it.", mood = "sad", replies = {
					{ "'What was he called?'", to = "d", warm = 2 },
					{ "'You could share this one.'", ends = { { 2, 1 }, { -9, 2 } } },
					{ "'Then we'll hide him from you.'", ends = 3 },
				} },
				d = { say = "Captain. He used to sit on my foot. All day long. You couldn't get a thing done.", mood = "soft", replies = {
					{ "'This one's sitting on yours.'", ends = 1 },
					{ "'Can he stay in the cellar?'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "He can stay till Friday", result = { charisma = 1, sanity = 3, log = "Mr. Gu put the broom down. The dog got off your foot and sat on his. 'He can stay till Friday,' said Mr. Gu. He didn't say which Friday. You called him Monster. It was an honest mistake.", page = "There was a monster under the stairs. He could stay till Friday. Nobody ever said which.", setFlags = { "tl_dog_ours" }, schedule = { event = "tl_dog_3", inYears = 10 } } },
			{ label = "Mr. Gu hasn't seen him", result = { luck = 1, sanity = 2, log = "'There's no dog in my cellar,' said Mr. Gu, very loudly, 'and it doesn't get fed at seven.' Every night at seven, somebody who hadn't seen him put down a bowl. You called him Monster.", page = "There was a monster under the stairs. Nobody ever saw him, and he got fed at seven.", setFlags = { "tl_dog_ours" }, schedule = { event = "tl_dog_3", inYears = 10 } } },
			{ label = "You hid him under your bed", result = { willpower = 1, sanity = -3, log = "He didn't fit under your bed. Your bed fitted on top of him. It lasted nine days. Then a lady came with a van. She trains dogs to find people after a Gate. He looked at you out of the back window till the corner.", page = "There was a monster under your bed for nine days. Then a lady came with a van.", setFlags = { "tl_dog_gone" }, schedule = { event = "tl_dog_4", inYears = 10 } } },
		},
	}),
	T.card({
		id = "tl_dog_3", art = "home", special = "loss",
		when = { flags = { "tl_dog_ours" } },
		title = "Which Friday",
		text = "Mr. Gu's at your door, late, with his cap in his hand. 'He didn't get up for his bowl,' he says. 'I thought you'd want to know.' It's Thursday. You've got the biggest exam of your life at nine in the morning.",
		choices = {
			{ label = "Sit on the cellar stairs all night", result = { intelligence = -2, sanity = 4, willpower = 1, log = "At about four he put his head on your foot. Mr. Gu made tea twice, and didn't drink it. When it got light it was Friday, and there were only two of you on the stairs. You don't remember the exam at all.", page = "Monster died on a Friday, with his head on your foot.", setFlags = { "tl_k_collar" } } },
			{ label = "Go the minute the exam's over", result = { intelligence = 1, sanity = 1, vitality = -1, log = "You ran the whole way, with the pen still in your hand. He'd waited. He opened one yellow eye, and he sighed. It was exactly the same sigh.", page = "Monster waited for you to finish your exam. Then it was Friday.", setFlags = { "tl_k_collar" } } },
			{ label = "'Tell him good night from me.'", result = { willpower = 1, sanity = -3, log = "'I told him,' said Mr. Gu, the next day. 'He knew your name.' He went off rather quickly. There's a mark on the cellar door, as high as a nose. Nobody's ever painted over it.", page = "Monster died on a Friday. You'd sent him your good night." } },
		},
	}),
	T.card({
		id = "tl_dog_4", art = "gate_street", special = "wonder",
		when = { flags = { "tl_dog_gone" } },
		title = "Off Duty",
		text = "The Gate's shut, and the street's full of dust. A dog in an orange vest is working along the tape with his nose down. He's old, and he's enormous. He stops. He puts his head up. Then he comes straight through the tape, and he isn't supposed to do that.",
		choices = {
			{ label = "Say his name", result = { charisma = 1, sanity = 4, log = "'Monster?' you said. He sat down on your foot. 'He's never done that,' said the lady with the lead. 'He's found thirty-one people. He's never sat on one.'", page = "Monster finds people after Gates. Thirty-one of them. And then he found you." } },
			{ label = "'Can I have him when he's finished?'", result = { money = -1, sanity = 4, log = "She looked at him, and he looked at you. 'One more year,' she said. He came on the train, with his own bowl and a medal. You were a bit too big for the bed now, all three of you: you, him and the medal.", page = "Monster found thirty-one people, and then he retired, on your foot.", setFlags = { "tl_dog_back", "tl_k_collar" } } },
			{ label = "Send him back to work", result = { willpower = 2, sanity = -1, log = "'Go on,' you said. 'Somebody's waiting.' He looked at you for a second longer. Then he went. He found a man under a bus shelter at ten past four. He looked round, to see if you'd seen.", page = "You saw Monster again, in an orange vest. You sent him back to work." } },
		},
	}),
}
