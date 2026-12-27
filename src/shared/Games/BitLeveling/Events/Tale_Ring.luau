--[[
	TALE: IS IT RAINING? (anybody, twenty-four to forty-five; Tales.luau). An old woman rings the
	wrong number every Sunday. A talk where hanging up is allowed; a phone that rings six times; the
	grandson she was looking for; and an umbrella.
	How it can end: her kitchen table on Sundays, or a number that doesn't ring any more.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local IM = T.who("Mrs. Im", "Wrong number", 81, { figure = "feminine", hair = 451220849, hairDye = "white", extra = "round_glasses", skin = "fair", eyes = "dark", eyeShape = "gentle", build = "slim", top = "cardigan", topColor = "lavender", bottom = "long_skirt", headwear = "none", marks = "none" })
local JUN = T.who("Jun Im", nil, 33, { figure = "masculine", hair = 9244021842, hairDye = "jet", skin = "light", eyes = "brown", top = "coat", topColor = "charcoal", bottom = "slacks", extra = "scarf", beard = "none", headwear = "none", marks = "none" })

return {
	T.card({
		id = "tl_ring_1", art = "home", takesSlot = true,
		when = { minAge = 24, maxAge = 45 },
		title = "Unknown Number",
		text = "Sunday, ten past seven. The phone. It's a number you don't know, and a voice that's quite sure it knows you.",
		play = {
			kind = "talk", who = IM, start = "hello",
			nodes = {
				hello = { say = "There you are! You never ring any more. Is it raining where you are?", mood = "joy", replies = {
					{ "'I think you've got the wrong number.'", to = "wrong" },
					{ "'It is, a bit.'", to = "rain", warm = 2, note = "tl_ring_played" },
					{ "'Who is this?'", to = "wrong" },
				} },
				wrong = { say = "Don't be silly, Jun. It's your grandmother. Are you eating?", mood = "playful", replies = {
					{ "'I'm not Jun. I'm sorry.'", to = "oh" },
					{ "'...I'm eating, Gran.'", to = "rain", warm = 2, note = "tl_ring_played" },
					{ "(Hang up.)", ends = 3 },
				} },
				rain = { say = "I knew it. I had the washing out. What did you have for your dinner?", mood = "smile", replies = {
					{ "'Rice, and an egg.'", to = "egg", warm = 1 },
					{ "'Nothing yet.'", to = "egg", warm = 1 },
					{ "'I'm not who you think I am.'", to = "oh" },
				} },
				egg = { say = "That's not a dinner. That's an accident. Same time next Sunday?", mood = "stern", replies = {
					{ "'Same time.'", ends = 1 },
					{ "'I'm busy next Sunday.'", ends = 2 },
				} },
				oh = { say = "Oh. Oh, I've pressed the wrong one again. They make the numbers so small. I'm sorry to have bothered you, dear.", mood = "sad", replies = {
					{ "'It's no bother. Is it raining there?'", ends = 1 },
					{ "'That's all right. Goodbye.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "'Same time next Sunday.'", result = { sanity = 3, charisma = 1, log = "You talked for forty minutes. It wasn't raining there. She told you about a dog, a knee, and the price of radish. Next Sunday, at ten past seven, you were already sitting by the phone.", page = "An old woman rang you by mistake. You told her it was raining.", setFlags = { "tl_ring_on" }, schedule = { event = "tl_ring_2", inYears = 1 } } },
			{ label = "You said goodbye", result = { sanity = -1, willpower = 1, log = "You put the phone down very gently. It rang again the next Sunday, at ten past seven. It rang six times.", page = "An old woman rang you by mistake. You said goodbye nicely.", setFlags = { "tl_ring_bye" }, schedule = { event = "tl_ring_2", inYears = 1 } } },
			{ label = "You hung up", result = { sanity = -3, log = "The flat was very quiet after that. It wasn't raining. You went to the window and looked, all the same.", page = "An old woman rang you by mistake. You hung up.", setFlags = { "tl_ring_off" }, schedule = { event = "tl_ring_3", inYears = 2 } } },
		},
	}),
	T.card({
		id = "tl_ring_2", art = "home",
		when = { notFlags = { "tl_ring_off" } },
		title = "Six Rings",
		text = "It's her number. But it's Wednesday, and it's six in the morning, and you've got one shoe on and a taxi outside. She's never rung on a Wednesday.",
		play = { kind = "clock", seconds = 11, late = 3, line = "It rings six times. Then she gives up." },
		choices = {
			{ label = "Answer it", result = { money = -1, sanity = 2, willpower = 1, log = "'I'm on the floor,' said Mrs. Im. 'I didn't know who to ring. Is it raining?' You kept her talking till the ambulance men came in through her window. You missed your taxi, your train, and most of Wednesday.", page = "Mrs. Im rang on a Wednesday, from the floor. You answered.", setFlags = { "tl_ring_saved" }, schedule = { event = "tl_ring_3", inYears = 1 } } },
			{ label = "Text her. 'Ring you tonight!'", result = { sanity = -2, log = "She doesn't have the kind of phone that gets texts. You remembered that at four in the afternoon. You ran. A neighbour had found her at noon.", page = "Mrs. Im rang on a Wednesday. You sent a text.", setFlags = { "tl_ring_late" }, schedule = { event = "tl_ring_3", inYears = 1 } } },
			{ label = "Let it ring", result = { sanity = -4, log = "Five. Six. Then it stopped. You stood there with one shoe on. The next Sunday, at ten past seven, nothing rang at all.", page = "Mrs. Im rang on a Wednesday, six times. You let it ring.", setFlags = { "tl_ring_late" }, schedule = { event = "tl_ring_3", inYears = 1 } } },
		},
	}),
	T.card({
		id = "tl_ring_3", art = "cafe",
		title = "The Real Jun",
		text = "A man about your age, in a good coat, is standing at your table with a very old phone. 'My name's Jun,' he says. 'I'm looking for whoever this number is. She rang it ninety-one times.'",
		play = {
			kind = "talk", who = JUN, start = { { "tl_ring_off", "off" }, { "tl_ring_saved", "saved" }, "late" },
			nodes = {
				saved = { say = "The ambulance men said somebody kept her talking for forty minutes. About radishes. They thought it was me.", mood = "shy", replies = {
					{ "'She thought so too.'", to = "ask", warm = 1 },
					{ "'You should ring her.'", to = "ask" },
				} },
				late = { say = "She's all right. She's got a new hip and a lot of opinions. She keeps asking if it's raining where you are. I didn't know what to say.", mood = "tired", replies = {
					{ "'I should have picked up.'", to = "ask", warm = 1 },
					{ "'You should have rung her.'", to = "ask" },
				} },
				off = { say = "She rang you once, and after that she only rang mine. I never picked up either. So I'm not here to shout.", mood = "sad", replies = {
					{ "'I've thought about it since.'", to = "ask", warm = 1 },
					{ "'What does she want?'", to = "ask" },
				} },
				ask = { say = "I've been so busy that I missed two years. I don't know how you ring somebody after two years. What do I even say?", mood = "sad", replies = {
					{ "'Ask her if it's raining.'", ends = 1 },
					{ "'Don't ring. Go. I'll come with you.'", ends = 2 },
					{ "'That's your problem, Jun.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "'Ask her if it's raining.'", result = { charisma = 2, sanity = 2, log = "He rang from your table. You heard her shout from where you were sitting. He listened for a long time. 'Yes, Gran,' he said, looking out at the sun. 'Pouring.'", page = "You told the real Jun what to say to his grandmother.", setFlags = { "tl_ring_jun" }, schedule = { event = "tl_ring_4", inYears = 3 } } },
			{ label = "You went with him", result = { money = -1, charisma = 1, sanity = 4, log = "She opened the door and looked at one of you, and then at the other. 'Two!' said Mrs. Im. 'I've only got three eggs.' She knew which was which at once. She'd known for months.", page = "You went to see Mrs. Im with the real Jun. She'd known all along.", setFlags = { "tl_ring_table", "tl_ring_jun" }, schedule = { event = "tl_ring_4", inYears = 3 } } },
			{ label = "'That's your problem.'", result = { willpower = 1, sanity = -2, log = "'It is,' he said. He put the phone in his good coat. He'd left his tea, and it was still hot.", page = "The real Jun came to ask you for help. You told him it was his problem.", schedule = { event = "tl_ring_4", inYears = 3 } } },
		},
	}),
	T.card({
		id = "tl_ring_4", art = "home", special = "loss",
		title = "Ten Past Seven",
		text = "It's Sunday, and the phone doesn't ring. On Tuesday there's a parcel, long and thin, tied with string. Inside is a yellow umbrella, and a note in big wobbly letters. 'FOR WHEN IT IS.'",
		choices = {
			{ label = "Take it out for a walk", result = { sanity = 3, luck = 1, log = "There wasn't a cloud in the sky. You put it up anyway, and walked to the river and back. Two people asked you if you knew something they didn't.", page = "Mrs. Im left you a yellow umbrella, for when it is.", setFlags = { "tl_k_umbrella" } } },
			{ label = "Ring Jun", result = { charisma = 2, sanity = 1, log = "'I got the saucepan,' he said. 'I don't know what it means.' You talked for forty minutes. It was the same time the next Sunday, and the one after.", page = "Mrs. Im left you a yellow umbrella, and a grandson who rings on Sundays.", addRelation = { kind = "friend", name = "Jun Im", age = 36, bond = 55 }, setFlags = { "tl_k_umbrella" } } },
			{ label = "Ring her number", result = { sanity = -2, willpower = 2, log = "It rang six times. You knew that it would. You said 'Yes, it is, a bit,' to nobody at all, and then you felt better.", page = "Mrs. Im left you a yellow umbrella. You rang her number once more, to tell her.", setFlags = { "tl_k_umbrella" } } },
		},
	}),
}
