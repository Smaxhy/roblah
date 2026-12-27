--[[
	TALE: SIGN HERE (school, fourteen to seventeen; anybody; Tales.luau). Twelve late marks and a
	letter that a grown-up has to sign. You've got a pen. You draw the name yourself, then the school
	office picks up the phone, then somebody at home finds out; and twenty years on, a boy from
	downstairs hands you a letter with YOUR name on it, and you never signed it.
	How it can end: you're the grown-up on Jisu's form, or Jisu gets a grown-up who does the rules.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local JISU = T.who("Jisu", "Flat 1C", 12, { figure = "masculine", hair = "k_buzz", hairDye = "jet", skin = "tan", eyes = "dark", eyeShape = "round", build = "slim", top = "hoodie", topColor = "gold", bottom = "joggers", extra = "round_glasses" })

return {
	T.card({
		id = "tl_sign_1", art = "library", takesSlot = true,
		when = { minAge = 14, maxAge = 17 },
		title = "Sign Here",
		text = "The letter says TWELVE LATE MARKS, and it has to be signed by a grown-up. You've got a pen. You've got an old birthday card with the real name on it, to copy from. How hard can it be? You've seen it a thousand times.",
		play = { kind = "hands", how = "trace", stat = "intelligence", level = 2, seconds = 14, shape = "signature", skin = "letter", line = "One go, one line. Don't think about it.", button = "Sign", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "It looks just like the real one", result = { intelligence = 1, sanity = -1, log = "You held it next to the birthday card, and you couldn't tell them apart. That was when you started to feel bad about it.", setFlags = { "tl_sign_neat" }, trigger = "tl_sign_2" } },
			{ label = "It'll do, from far away", result = { luck = 1, sanity = -1, log = "It would do, if you held it at the end of your arm, and squinted, and had never seen the real one.", trigger = "tl_sign_2" } },
			{ label = "It looks like a dead spider", result = { willpower = 1, sanity = -2, log = "It looked as if a spider had fallen in the ink and tried to get home. You only had the one letter. You handed it in, and smiled a lot.", setFlags = { "tl_sign_spider" }, trigger = "tl_sign_2" } },
		},
	}),
	T.card({
		id = "tl_sign_2", art = "office",
		title = "Mrs. Gong Holds It up to the Light",
		text = "The school office. Mrs. Gong has been here since before the building. She holds your letter up to the lamp. She turns it round. 'How lovely,' she says, and picks up the phone. 'I'll just ring home and say thank you.'",
		play = { kind = "clock", seconds = 12, late = 4, line = "She's dialling. It's an old phone." },
		choices = {
			{ label = "'Stop. I wrote it.'", result = { willpower = 2, sanity = 1, log = "She put the phone down on the sixth number. 'I know, love,' said Mrs. Gong. 'I only ever dial the first five.' Then she rang home for real.", setFlags = { "tl_sign_told" }, trigger = "tl_sign_3" } },
			{ label = "Run home and answer it yourself", result = { vitality = -1, luck = 1, charisma = 1, log = "You got there on the ninth ring. 'Hello,' you said, as deep as you could. 'This is a parent.' There was a long silence. 'You sound out of breath,' said Mrs. Gong.", setFlags = { "tl_sign_voice" }, trigger = "tl_sign_3" } },
			{ label = "Knock her tea over", result = { luck = -1, sanity = -2, log = "It went over the letter, the phone, the register and Mrs. Gong. The name ran off the bottom of the page. She rang from the headteacher's room, dripping.", setFlags = { "tl_sign_tea" }, trigger = "tl_sign_3" } },
			{ label = "Say nothing at all", result = { sanity = -3, log = "You watched her finger go round. It rang. Somebody picked up. 'Your signature,' said Mrs. Gong, looking straight at you, 'has got so much better.'", trigger = "tl_sign_3" } },
		},
	}),
	T.card({
		id = "tl_sign_3", art = "home",
		title = "The Real One",
		text = "The letter's on the kitchen table when you get in. Beside it is the birthday card you copied from. Nobody's shouting. That's how you know.",
		play = {
			kind = "talk", who = { role = "kin", name = "Aunt Hyeja", age = 47 }, start = { { "tl_sign_spider", "spider" }, "neat" },
			nodes = {
				neat = { say = "It's a good one. It's better than mine. I've been trying to be cross for an hour, and I keep looking at the loop.", mood = "tired", replies = {
					{ "'I practised.'", to = "why" },
					{ "'I'm sorry.'", to = "why", warm = 1 },
				} },
				spider = { say = "Is that meant to be my name? Truly? Have I ever, in my life, had a leg there?", mood = "smirk", replies = {
					{ "'It was dark.'", to = "why" },
					{ "'I'm sorry.'", to = "why", warm = 1 },
				} },
				why = { say = "Twelve times, though. Twelve. Where do you go in the mornings?", mood = "stern", replies = {
					{ "'The little ones downstairs. I walk them to school.'", to = "kind", warm = 2, note = "tl_sign_walk" },
					{ "'The bakery. They let me watch.'", to = "kind", warm = 1, note = "tl_sign_bread" },
					{ "'Nowhere. I just can't face it.'", to = "hard", warm = 1, note = "tl_sign_low" },
				} },
				kind = { say = "And you wrote my name on a letter, sooner than tell me that?", mood = "soft", replies = {
					{ "'I thought you'd make me stop.'", ends = 1 },
					{ "'You'd have been cross.'", ends = { { 3, 1 }, { -9, 2 } } },
				} },
				hard = { say = "Oh. Sit down. No, here. Next to me.", mood = "sad", replies = {
					{ "(Sit down.)", ends = 1 },
					{ "'I'm fine. Just sign it.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "Signed, properly, by both of you", result = { sanity = 3, charisma = 1, relationBond = { kind = "any", amount = 5 }, log = "The real name went on the letter, right under yours. 'There,' {lsKin} said. 'Now they've got two of us to deal with.' You were late again on Monday. There was a note for it.", page = "You forged a name on a school letter. The real one went on right under it.", setFlags = { "tl_sign_both" }, schedule = { event = "tl_sign_4", inYears = 22 } } },
			{ label = "Signed, and not another word", result = { willpower = 1, sanity = -2, log = "The letter got signed. You heard the pen. The one you'd made went into a drawer, with the batteries and the string. It stayed there for years. You both knew where it was.", page = "You forged a name on a school letter. It's still in a drawer somewhere.", schedule = { event = "tl_sign_4", inYears = 22 } } },
		},
	}),
	T.card({
		id = "tl_sign_4", art = "hall", special = "turn",
		title = "Your Name, by Somebody Else",
		text = "A school rings to thank you for signing the letter about Jisu. You don't have a Jisu. You've got one downstairs, though, in 1C: twelve, always late, no grown-up you've ever seen. He's sitting on the stairs. He's got ink on his nose.",
		play = {
			kind = "talk", who = JISU, start = "a",
			nodes = {
				a = { say = "I got it off your parcel. You do a big loop at the front. I did it nine times on my leg first.", mood = "shy", replies = {
					{ "'Show me your leg.'", to = "leg", warm = 1 },
					{ "'Do you know what trouble that is?'", to = "alone" },
					{ "'It's better than my first one.'", to = "leg", warm = 2 },
				} },
				leg = { say = "This one's best. That one's when my brother walked in. He's nineteen. He works nights. He's asleep when I go, and he's gone when I'm back.", mood = "curious", replies = {
					{ "'So who gets you up?'", to = "alone", warm = 1 },
					{ "'You've got the loop wrong. Look.'", ends = 2 },
				} },
				alone = { say = "They said a grown-up. You're the only one on the stairs who says good morning.", mood = "sad", replies = {
					{ "'Then ring my bell. Seven o'clock.'", ends = 1 },
					{ "'I'll sign the next one. A real one.'", ends = 2 },
					{ "'I'll have to tell the school, Jisu.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "Seven o'clock, every school day", result = { sanity = 4, vitality = -1, addRelation = { kind = "friend", name = "Jisu", age = 12, bond = 60 }, log = "He rang at ten to. He rang at ten to for five years. You were never late for anything again. There was a box on the form for who you were to him. He'd filled it in himself. 'Upstairs,' it said.", page = "A boy from downstairs forged your name. You got him up for school for five years.", setFlags = { "tl_sign_up", "tl_k_form" } } },
			{ label = "You signed the next one yourself", result = { charisma = 1, sanity = 2, addRelation = { kind = "friend", name = "Jisu", age = 12, bond = 44 }, log = "You signed four that year. He checked every one against his leg. 'You're getting better,' said Jisu.", page = "A boy from downstairs forged your name. You signed the next four for him.", setFlags = { "tl_sign_up", "tl_k_form" } } },
			{ label = "You told the school", result = { willpower = 1, sanity = -3, log = "Two people in good shoes came on a Tuesday. It was the right thing, and they were very kind, and he looked up at your door the whole way down the stairs. His brother's on days now. They don't say good morning.", page = "A boy from downstairs forged your name. You told the school, and it was right, and he's never said good morning since.", setFlags = { "tl_sign_told_on" } } },
		},
	}),
}
