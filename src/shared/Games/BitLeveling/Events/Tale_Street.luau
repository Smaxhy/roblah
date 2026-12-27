--[[
	TALES THAT START IN THE STREET (StreetTales.luau). Somebody in the walked city has a "!" over them.
	You walk up, and the card comes up right there (`street = true`): one short thing to play, one
	choice. What you did comes back to you years later, at home, like any other card.

	  WHAT SIZE ARE YOU?   a man on a bench in a very good suit, with no shoes on, and seven minutes
	                       a box on your mat; two hundred people in their socks; or the same bench,
	                       and it's your heel that's come off
	  IT ISN'T MINE        a phone on a wall that's been ringing since eight. It says MUM
	                       a Sunday that doesn't ring; a man with a second stamp; or a boy with yours
	  OPEN SINCE TUESDAY   a front door, open about as wide as a cat
	                       a key and one rule; a chair too few; or a knock at yours

	Who stands there, and in what clothes, is written once, in StreetTales: they're the one on the card.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))
local PYO = require(script.Parent.Parent:WaitForChild("StreetTales")).WHO.shoes

return {
	-- ══ WHAT SIZE ARE YOU? ══ a talk
	T.card({
		id = "tl_shoes_1", art = "park", street = true,
		when = { minAge = 18 },
		title = "What Size Are You?",
		text = "There's a man on the bench in a very good suit. His hair's combed, and his tie's straight, and he hasn't got any shoes on. He looks at your face, which is polite of him. Then he looks at your feet, for a good deal longer.",
		play = {
			kind = "talk", who = PYO, start = "a",
			nodes = {
				a = { say = "I'm being seen at three. That one, the tall one, floor forty-one. It's ten to now. I did have shoes this morning.", mood = "afraid", replies = {
					{ "'What happened to them?'", to = "b", warm = 1 },
					{ "'You could go in without.'", to = "c" },
					{ "(Look at your own shoes.)", to = "d" },
				} },
				b = { say = "There was a boy outside the station with his toes out, in all that rain. You'd have done the same. I've been sitting here hoping so.", mood = "soft", replies = {
					{ "'I'd like to think so.'", to = "d", warm = 1 },
					{ "'That's a very good reason.'", to = "d", warm = 1 },
				} },
				c = { say = "I've tried. The man on the door looked at my feet, and he told me where the soup kitchen was. He was ever so kind about it. He drew me a map.", mood = "tired", replies = {
					{ "(Laugh. You can't help it.)", to = "d", warm = 1 },
					{ "'What will you do?'", to = "d" },
				} },
				d = { say = "What size did you say you were? I'd bring them back. I know. Everybody says that. I've got seven minutes.", mood = "focused", replies = {
					{ "(Take your shoes off.)", ends = 1 },
					{ "'Walk in as if you meant it.'", ends = 2 },
					{ "'I need them. I'm sorry.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "Give him your shoes", result = { charisma = 1, sanity = 2, log = "They were a size too big. He ran up the steps going clop, clop, clop, like a small horse. You walked home in your socks. A dog came with you all the way. It had never met such interesting feet.", page = "You gave your shoes to a man on a bench. He had seven minutes.", setFlags = { "tl_shoes_gave" }, schedule = { event = "tl_shoes_2", inYears = 5 } } },
			{ label = "'Walk in as if you meant it.'", result = { charisma = 1, willpower = 1, log = "'As if I meant it,' said Mr. Pyo. He stood up, and he did up his jacket. He went across the road in his bare feet with his chin in the air, and the man on the door held it open for him. You never heard how it went.", page = "You told a man with no shoes to walk in as if he meant it. He did.", setFlags = { "tl_shoes_bare" }, schedule = { event = "tl_shoes_3", inYears = 6 } } },
			{ label = "Keep your shoes on", result = { willpower = 1, sanity = -2, log = "'No,' he said. 'Quite right. You'll be wanting them.' He even smiled. At the corner you looked back. He was asking a woman with a pram what size she was.", page = "A man with no shoes asked you what size you were. You kept yours on.", setFlags = { "tl_shoes_kept" }, schedule = { event = "tl_shoes_4", inYears = 5 } } },
		},
	}),
	T.card({
		id = "tl_shoes_2", art = "home",
		when = { flags = { "tl_shoes_gave" } },
		title = "They Fit Now",
		text = "There's a shoebox on your mat. They're your own shoes. They've been mended twice, and polished so often that you can see the ceiling in them. There's a card in the left one. DIRECTOR, it says, FLOOR 41. And on the back: 'They fit now. What do you need?'",
		choices = {
			{ label = "Ring: 'Nothing. How are you?'", result = { charisma = 2, sanity = 3, log = "'Nobody's ever said nothing,' said Mr. Pyo. You talked for an hour and ten minutes. He's got a bad knee, and a view, and nobody to have lunch with. He rings every year now, on the day, at ten to three.", page = "The man you gave your shoes to rings every year, on the day, at ten to three." } },
			{ label = "Ring: 'Some money, please.'", result = { luck = 1, money = 6, log = "'Good,' said Mr. Pyo. 'I was so afraid that you'd be noble about it.' It came the same afternoon. It was the price of one pair of shoes, and all the interest since, at a rate that he'd made up himself.", page = "You gave a man your shoes, and he paid you back, at a rate that he'd made up himself." } },
			{ label = "Leave them outside the station", result = { luck = 1, sanity = 3, log = "You put them down by the wall, toes out, with the card still in the left one. You crossed out DIRECTOR. You wrote: WHAT SIZE ARE YOU? They'd gone by four o'clock.", page = "Your shoes came back to you. You left them at the station for whoever was next." } },
		},
	}),
	T.card({
		id = "tl_shoes_3", art = "office",
		when = { flags = { "tl_shoes_bare" } },
		title = "Floor Forty-One",
		text = "It's in the paper, on page six. On floor forty-one of the tall building, nobody wears shoes. The man who runs it says that somebody on a bench once told him how to walk in. He never got a name. He'd like one. There's a photo of two hundred people in their socks.",
		choices = {
			{ label = "Go up there, in your socks", result = { charisma = 2, sanity = 2, log = "'And what did you say to me?' said Mr. Pyo, at the door. He'd asked eleven people that already, this week. 'As if you meant it,' you said. He couldn't say anything for a bit. Then two hundred people in their socks stood up. It makes hardly any noise at all.", page = "Two hundred people in their socks stood up for you once. It made hardly any noise." } },
			{ label = "Cut it out, and say nothing", result = { willpower = 2, sanity = 1, log = "It's in the drawer with the good scissors. Now and then there's a door that you don't want to go through. You do up your jacket, and you think about a man going across a road with his chin in the air.", page = "You never told them that it was you on the bench. You kept the photo." } },
		},
	}),
	T.card({
		id = "tl_shoes_4", art = "park",
		when = { flags = { "tl_shoes_kept" } },
		title = "Seven Minutes",
		text = "It's the one day that you can't be late. You've got seven minutes, and your heel's just come off in a grating. There's a bench. There's a man on it in a very good suit. He looks at your face, which is polite of him. Then he looks at your feet. 'What size are you?' says Mr. Pyo.",
		choices = {
			{ label = "Take his shoes", result = { luck = 2, sanity = 1, log = "'I said no to you,' you said. 'You did,' said Mr. Pyo. He was doing up your laces, because your hands were no good. 'You needed them.' You got there with a minute to spare, going clop, clop, clop.", page = "You said no to a man with no shoes. Years later he gave you his." } },
			{ label = "'I'm sorry about that day.'", result = { charisma = 1, sanity = 4, luck = -1, log = "You were late. You were so late that they'd put the chairs up. You'd sat down on a bench with one shoe on to say that you were sorry, and he'd said what for, and you'd told him. 'Oh, THAT day,' said Mr. Pyo. 'That was a good day. A boy got some shoes.'", page = "You were late for something that mattered, because you were saying sorry. He hardly remembered it." } },
		},
	}),

	-- ══ IT ISN'T MINE ══ a clock: it won't ring for ever
	T.card({
		id = "tl_mum_1", art = "street", street = true,
		when = { minAge = 14 },
		title = "It Isn't Mine",
		text = "'It isn't mine,' says the woman by the wall. She's holding a phone by one corner, as if it might bite. 'I only picked it up. It's been ringing since eight.' It starts again. MUM, it says. It says that there've been forty calls. 'I can't,' says the woman. 'Can you?'",
		play = { kind = "clock", seconds = 16, late = 4, line = "It's ringing." },
		choices = {
			{ label = "'Hello, Mum.'", result = { charisma = 1, sanity = 2, log = "'There you are,' said the mum. 'Are you eating?' You said that you were. She told you about the stairs, and the cat, and what Mrs. Ha had said back. It took a good while. 'You aren't him, are you, dear?' she said then. 'No. It's all right. You were very good at it.'", page = "A phone rang that wasn't yours. You said: 'Hello, Mum.'", setFlags = { "tl_mum_hello" }, schedule = { event = "tl_mum_2", inYears = 4 } } },
			{ label = "'He's lost his phone. That's all.'", result = { charisma = 1, sanity = 1, log = "There was a very long breath. 'I'd got as far as the hospital,' said the mum. 'I'd got as far as the ZOO.' Then she laughed so much that the woman by the wall began to laugh too. He came round the corner at ten past nine, with his coat on inside out.", page = "A phone rang that wasn't yours, and you told somebody's mum that he was all right.", setFlags = { "tl_mum_zoo" }, schedule = { event = "tl_mum_3", inYears = 5 } } },
			{ label = "Turn it off", result = { willpower = 1, sanity = -2, log = "It stopped in the middle of a ring. It was very quiet after that. The woman looked at you. 'Well,' she said. 'That's one way.' She put it back on the wall, just where it had been, and the two of you went off in different directions.", page = "A phone rang that wasn't yours. It said MUM. You turned it off.", setFlags = { "tl_mum_off" }, schedule = { event = "tl_mum_4", inYears = 5 } } },
			{ label = "You both watched it ring", result = { luck = 1, sanity = -1, log = "It rang nineteen times, and it stopped. The two of you looked at it like people waiting for a kettle. FORTY-ONE CALLS, it said. Then a man came round the corner at a run, with his hands in his hair. 'Is it MUM?' he shouted. It was about to be.", setFlags = { "tl_mum_zoo" }, schedule = { event = "tl_mum_3", inYears = 5 } } },
		},
	}),
	T.card({
		id = "tl_mum_2", art = "home",
		when = { flags = { "tl_mum_hello" } },
		title = "It's Gone Seven",
		text = "You rang her once more, to say that he'd been found, and she kept your number. It's been every Sunday since, at six: the stairs, the cat, Mrs. Ha. Are you eating? Now it's Sunday, and it's gone seven, and it hasn't rung.",
		choices = {
			{ label = "Ring her", result = { charisma = 1, sanity = 3, log = "It rang for a long time. 'Oh, it's YOU,' said the mum. 'I wondered how long you'd be.' She'd been sitting next to it since six with her coat on, in case she had to come out and look for you.", page = "Somebody else's mum rings on Sundays, at six. She asks if you're eating." } },
			{ label = "Go round there", result = { vitality = 1, sanity = 2, log = "You'd never seen the stairs. There were a great many of them. She was sitting on the top one with a bag of onions, getting her breath back. 'Nineteen years of these,' said the mum. 'You're thinner than you sound.' You carried the onions. Then you ate.", page = "Somebody else's mum said that you were thinner than you sounded. You carried her onions." } },
		},
	}),
	T.card({
		id = "tl_mum_3", art = "office",
		when = { flags = { "tl_mum_zoo" } },
		title = "The Second Stamp",
		text = "You need this form stamped very badly. The man at the window picks up the one that says NO. Then he looks at you, and he puts it down again. 'You had my phone,' he says. 'By the wall. My mum had got as far as the zoo.' He opens a drawer. There's a second stamp in it.",
		choices = {
			{ label = "'That one, please.'", result = { luck = 2, money = 2, log = "He used it three times, to be sure. It was a good loud stamp. 'She talks about you,' he said. 'They know all about you at the zoo.' There was a queue behind you, right out into the street, and every one of them got the second stamp that morning.", page = "They know all about you at the zoo." } },
			{ label = "'No. Let's do it properly.'", result = { intelligence = 1, willpower = 2, log = "'Properly,' he said, and he got out the big book. You'd filled in page four upside down. You did it together, with a ruler, till they turned the lights out. It went through on the Tuesday. 'I'd have been in such trouble,' he said. 'Mum would've rung the minister.'", page = "Somebody would have bent the rules for you. You did it with a ruler instead, till the lights went out." } },
		},
	}),
	T.card({
		id = "tl_mum_4", art = "street",
		when = { flags = { "tl_mum_off" } },
		title = "It Said HOME",
		text = "You've left your phone on a wall. You run all the way back. There's a boy sitting next to it, swinging his legs. 'It rang,' he says. 'It said HOME. I didn't know if I was allowed.' He holds it out to you. It's still on. 'So I said hello. Was that all right?'",
		choices = {
			{ label = "'What did they say?'", result = { charisma = 1, sanity = 3, log = "'They said, is that you? I said no,' said the boy. 'Then they said, well, are YOU all right? So I told them.' It had taken him forty minutes. You stood there with it in your hand. You thought about another phone, and how it had stopped in the middle of a ring.", page = "A boy answered your phone, because it was ringing. You turned one off once." } },
			{ label = "'You should have left it.'", result = { willpower = 1, sanity = -2, log = "'Oh,' said the boy. He got down off the wall, quite carefully. 'I was going to,' he said. 'Only it sounded so worried.' He'd gone before you'd thought of the right thing to say. It rang again on the way back. HOME, it said.", page = "A boy answered your phone for you, and you told him that he shouldn't have." } },
		},
	}),

	-- ══ OPEN SINCE TUESDAY ══ look round, from the step
	T.card({
		id = "tl_open_1", art = "hall", street = true,
		when = { minAge = 16 },
		title = "Open Since Tuesday",
		text = "'It's been open since Tuesday,' says Mrs. Gil from number nine. She's got her arms folded, and she's looking at a front door. It's open about as wide as a cat. 'I'm not going in,' she says. 'Somebody should, though.' She looks at you.",
		play = {
			kind = "look", most = 2, line = "You can see most of the hall from the step.",
			spots = {
				{ id = "shoe", name = "The slippers", at = { -4, 0.8 }, prop = "shoe", say = "One pair of slippers, side by side, with their toes to the stairs. They're brand new. They've been put there for somebody who'd be coming in." },
				{ id = "cup", name = "The little table", at = { -1.3, 0.3 }, prop = "cup", say = "Two cups, two spoons, and a plate with a cloth over it. One of the cups has been used, over and over. The other one's got a bit of dust in it." },
				{ id = "letters", name = "The mat", at = { 1.5, 0.9 }, prop = "letters", say = "Nine letters. They're from the gas, and the bank, and the gas again. There isn't one that anybody's written by hand." },
				{ id = "radio", name = "Up the stairs", at = { 4.1, 0.5 }, prop = "radio", say = "There's a radio on up there, very low. Somebody's humming along to it, a little bit behind." },
			},
		},
		choices = {
			{ label = "Go in, and call up the stairs", result = { charisma = 1, sanity = 2, log = "'There you are,' said somebody. He was about ninety, and he was in an armchair, with a tie on. 'I'd very nearly given up and shut it.' He'd thought that if it was open, somebody might come in. He'd been ready since Tuesday. The tea was quite strong.", page = "You went in through an open door. He'd been waiting since Tuesday for somebody to.", setFlags = { "tl_open_in" }, schedule = { event = "tl_open_2", inYears = 4 } } },
			{ label = "'Two cups, Mrs. Gil. Come with me.'", found = "cup", result = { charisma = 2, sanity = 2, log = "'I've lived next door for eleven years,' said Mrs. Gil, on the stairs. 'What do I SAY?' He was about ninety, in an armchair, with a tie on. 'Two of you!' he said. He had to get up and find another cup. He had eleven. They'd never been used.", page = "Mrs. Gil had lived next door to him for eleven years. You took her in with you.", setFlags = { "tl_open_two" }, schedule = { event = "tl_open_3", inYears = 4 } } },
			{ label = "Pull it shut, and go", result = { willpower = 1, sanity = -1, log = "It shut with a good loud click. 'That's that, then,' said Mrs. Gil, and she went in. You did the right thing. You don't leave a door open, not in the city. Somewhere upstairs, very low, a radio went off.", page = "A door had been open since Tuesday. You pulled it shut.", setFlags = { "tl_open_shut" }, schedule = { event = "tl_open_4", inYears = 5 } } },
		},
	}),
	T.card({
		id = "tl_open_2", art = "hall",
		when = { flags = { "tl_open_in" } },
		title = "One Rule",
		text = "There's a key in an envelope, and a letter from a lawyer. The house with the open door is yours to look after now, and so's the armchair. 'THERE'S ONE RULE,' it says, in very neat writing. 'IT STAYS OPEN ON TUESDAYS. THE STRING'S IN THE DRAWER.'",
		choices = {
			{ label = "Tie the door open", result = { charisma = 2, sanity = 3, log = "Nobody came on the first Tuesday. On the second one there was a cat. By the tenth you'd run out of cups, and they were sitting on the stairs. Nobody knows who anybody is. 'There you are,' you say, to all of them. You wear a tie.", page = "There's a house that stays open on Tuesdays. You say: 'There you are.' You wear a tie." } },
			{ label = "Take the key to Mrs. Gil", result = { luck = 1, sanity = 1, log = "'Me?' said Mrs. Gil. 'I've never even been IN.' She held on to it for a long time. When you went past on the Tuesday, it was open as wide as it would go. She was standing in it with her arms folded, looking hard at everybody who didn't come in.", page = "You gave Mrs. Gil the key. She looks very hard at everybody who doesn't come in." } },
		},
	}),
	T.card({
		id = "tl_open_3", art = "hall",
		when = { flags = { "tl_open_two" } },
		title = "One Chair Short",
		text = "It's Tuesday. There are nineteen pairs of slippers in the hall. Mrs. Gil's got the teapot. He's got his tie on, and he's at the top of the table, counting. 'We're one chair short,' he says. 'Somebody hasn't come in yet.' They all look at you.",
		choices = {
			{ label = "Fetch your own chair, for good", result = { strength = 1, sanity = 4, log = "You carried it through eleven streets. A policeman helped with the last two, and then he stayed. It's got your name on it, on a bit of tape. When you can't come, nobody sits in it. They put the cat on it, so that it won't feel left out.", page = "You've got a chair of your own at the open door. When you can't come, the cat has it." } },
			{ label = "Knock at number thirteen", result = { charisma = 2, sanity = 2, log = "'It's open,' you said. The boy at number thirteen looked out at you through the letterbox. 'What is?' he said. It took you four Tuesdays. He brought his own cup. He'd had it ready.", page = "You got the boy at number thirteen to come out. It took four Tuesdays. He'd had his own cup ready." } },
		},
	}),
	T.card({
		id = "tl_open_4", art = "home",
		when = { flags = { "tl_open_shut" } },
		title = "Shut Since Tuesday",
		text = "You've been in bed with a cold. You haven't seen anybody, and nobody's seen you. There's a knock. 'This one's been SHUT since Tuesday,' says a voice outside. 'Somebody should go in.' It's Mrs. Gil, from number nine. You'd know those folded arms through a wall.",
		choices = {
			{ label = "Open it", result = { vitality = 1, sanity = 4, log = "She'd brought soup, and a ball of string. 'I went back,' said Mrs. Gil. 'The next day. I knocked, and I said that we'd shut it by mistake. He'd got two cups out.' She tied your door to a chair, and she looked round your kitchen. 'Where do you keep yours?'", page = "You once shut somebody's open door. Years later Mrs. Gil came and opened yours." } },
			{ label = "'I'm all right, thank you!'", result = { willpower = 1, sanity = -3, log = "'That's what HE said,' said Mrs. Gil, through the wood. 'The first time.' You heard her put something down on the mat. You waited till she'd gone. It was a cup. It was clean, and it had your number on it.", page = "Your door had been shut since Tuesday, and somebody knocked. You said that you were all right." } },
		},
	}),
}
