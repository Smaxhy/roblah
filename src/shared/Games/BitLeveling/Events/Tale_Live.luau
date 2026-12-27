--[[
	TALE: LIVE AT NINE (a Hunter of D rank or more, twenty-six to fifty-seven; Tales.luau). A talk on
	television, with four million people and one small boy with a cardboard sword. What you tell him is
	what he does. A year later that may be a gutter, and a rope. And when he's twenty he's the guest.
	How it can end: he learned to swim, he learned to look first, or he found out who he was.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local MINU_ = { figure = "masculine", hairDye = "dark_brown", skin = "warm", eyes = "brown", eyeShape = "round", bottom = "joggers" }
local HARI = T.who("Hari Moon", "Live at Nine", 39, { figure = "feminine", hair = "k_bob", hairDye = "auburn", skin = "light", eyes = "green", build = "slim", top = "blazer", topColor = "garnet", bottom = "slacks" })
local FORMS = { "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return {
	T.card({
		id = "tl_live_1", art = "studio", takesSlot = true, gate = true,
		when = { minAge = 26, maxAge = 57, form = FORMS },
		title = "Live at Nine",
		text = "The lights are very hot. Hari Moon has very white teeth, and a card with your name on it, spelled wrong. Four million people are watching. In the front row there's a boy of about seven with a sword made out of a cereal box.",
		play = {
			kind = "talk", who = HARI, start = "a",
			nodes = {
				a = { say = "So! All those Gates. All those teeth. Tell us honestly. Weren't you ever scared?", mood = "joy", replies = {
					{ "'Every single time.'", to = "b", warm = 1 },
					{ "'A Hunter doesn't get scared.'", to = "tough" },
					{ "'Could I have a glass of water?'", to = "b", warm = 1 },
				} },
				tough = { say = "Not scared! Not ever! Did you hear that, everybody? And I think there's somebody down here who's written that on his hand.", mood = "grin", replies = {
					{ "'What's your name?'", to = "b", warm = 1 },
					{ "(Wave at him.)", to = "b" },
				} },
				b = { say = "This is Minu. He's seven, and he's walked here by himself, which we're going to have a word about. He wants to know how to be like you. What do you say?", mood = "curious", replies = {
					{ "'Jump first. Think later.'", ends = 1 },
					{ "'Eat your dinner, and learn to swim.'", ends = 2 },
					{ "'Don't be me. Be Minu.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "'Jump first. Think later.'", result = { charisma = 2, luck = 1, log = "They cheered. It was on T-shirts by Friday. You saw the boy's lips moving, all the way up the aisle, so that he wouldn't forget it.", page = "Four million people heard you say it: jump first, think later. One of them was seven.", setFlags = { "tl_live_jump" }, schedule = { event = "tl_live_2", inYears = 1 } } },
			{ label = "'Learn to swim.'", result = { charisma = -1, sanity = 1, log = "Nobody cheered. Hari Moon looked at her card. The boy looked at his sword. Then he got a pencil out, and he wrote it down.", page = "A boy asked you on television how to be a Hunter. You told him to learn to swim.", setFlags = { "tl_live_swim" }, schedule = { event = "tl_live_4", inYears = 13 } } },
			{ label = "'Be Minu.'", result = { charisma = 1, willpower = 1, sanity = -1, log = "'Who's that?' said Minu. Everybody laughed, and he went red. He wasn't being funny. You thought about it in the car all the way home.", page = "A boy asked you on television how to be like you. You told him to be Minu. He asked who that was.", setFlags = { "tl_live_minu" }, schedule = { event = "tl_live_4", inYears = 13 } } },
		},
	}),
	T.card({
		id = "tl_live_2", art = "rooftop",
		when = { flags = { "tl_live_jump" } },
		title = "I Jumped First",
		text = "There's a crowd in the street, and they're all looking up. There's a boy hanging off a gutter in a cape made out of a curtain. 'I JUMPED FIRST!' he shouts, when he sees who it is. You've got the end of a rope. He's got the other end, more or less.",
		play = { kind = "hands", how = "hold", stat = "strength", level = 2, seconds = 9, skin = "rope", line = "Pull when he's still. Give when he swings.", button = "Pull", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "Up, and over the edge", result = { strength = 1, sanity = -2, log = "You pulled him up over the edge and sat on him. Neither of you said anything for a bit. 'I haven't thought yet,' said Minu. 'I was just getting to that.'", trigger = "tl_live_3" } },
			{ label = "Up, without his shoes", result = { strength = 1, vitality = -1, sanity = -2, log = "He came up a bit at a time. One shoe went, and then the other. You listened to how long they took to land. He heard it too. He'd stopped shouting by then.", trigger = "tl_live_3" } },
			{ label = "Down, through the baker's awning", result = { willpower = 1, sanity = -4, log = "The rope went, and so did he. He went through the baker's awning and landed on forty loaves. He broke one arm, and the awning in nine places. 'Is it later now?' he said. 'Can I think now?'", setFlags = { "tl_live_arm" }, trigger = "tl_live_3" } },
		},
	}),
	T.card({
		id = "tl_live_3", art = "clinic",
		title = "You Said",
		text = "The clinic's checked him over twice. Minu sits on the bed with his curtain round him, kicking his feet. You could go. There's a car waiting. But he's looking at you as if you were about to tell him what happens next.",
		play = {
			kind = "talk", who = T.who("Minu", "Eight", 8, MINU_, { hair = "k_buzz", build = "slim", top = "tee", topColor = "red" }), start = "a",
			nodes = {
				a = { say = "You SAID, though. On the television. I did it exactly how you said.", mood = "sad", replies = {
					{ "'I said it because it sounded good.'", to = "b", warm = 2 },
					{ "'I'm a grown-up. It's different.'", to = "c" },
					{ "'You did. That's the trouble.'", to = "b", warm = 1 },
				} },
				b = { say = "So it isn't true? Do you think first, then? Do you get scared?", mood = "curious", replies = {
					{ "'Every time. And I look twice.'", ends = 1 },
					{ "'Don't tell anybody.'", ends = 2 },
				} },
				c = { say = "Everybody says that. When do you get told which one it is? Is there a day?", mood = "curious", replies = {
					{ "'No. I got it wrong. I'll say so.'", ends = 1 },
					{ "'You'll know when you're older.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "You went back on Live at Nine", result = { charisma = -2, willpower = 2, sanity = 4, log = "'I was wrong,' you said, to four million people. 'I look first. I look twice, and I'm frightened every time.' There weren't any T-shirts. But a woman stopped you on the bus, and said thank you, and she couldn't say what for.", page = "You went on television twice. The second time was to say that you'd been wrong.", setFlags = { "tl_live_owned" }, schedule = { event = "tl_live_4", inYears = 12 } } },
			{ label = "You told only Minu", result = { sanity = -1, charisma = 1, log = "'I won't tell,' said Minu. He never did. There were nine more broken arms in the city that spring, all in curtains. You read about each one of them.", page = "'Jump first,' you said, to four million people. You told one of them that it wasn't true.", setFlags = { "tl_live_secret" }, schedule = { event = "tl_live_4", inYears = 12 } } },
		},
	}),
	T.card({
		id = "tl_live_4", art = "studio", special = "turn",
		title = "Somebody Told Me Once",
		text = "It's five to nine, and you're half asleep. It's Live at Nine again. It's a different sofa. The guest's about twenty, with very big hands, and he's holding something flat that used to be a cereal box. 'Somebody told me something on here once,' says Minu.",
		play = {
			kind = "talk", who = T.who("Minu", "On the television", 20, MINU_, { hair = 9244021842, build = "athletic", top = "hoodie", topColor = "teal" }), start = { { "tl_live_swim", "swim" }, { "tl_live_minu", "minu" }, { "tl_live_owned", "owned" }, "secret" },
			nodes = {
				swim = { say = "'Eat your dinner, and learn to swim.' I was furious! I wanted to hear about swords. So I learned to swim. It's forty-one people now, out of the river.", mood = "grin", replies = {
					{ "(Ring the programme.)", ends = 1 },
					{ "(Turn it up.)", ends = 2 },
				} },
				minu = { say = "'Be Minu.' I said, 'Who's that?' and everybody laughed. It was a real question. It's taken me thirteen years. I make kites. I'm really, really good at kites.", mood = "smile", replies = {
					{ "(Ring the programme.)", ends = 1 },
					{ "(Turn it up.)", ends = 2 },
				} },
				owned = { say = "'Jump first. Think later.' I nearly fell off a roof. Then the same Hunter sat right here and said, 'I was wrong.' I'd never heard a grown-up say it. I say it all day now. I'm a teacher.", mood = "smile", replies = {
					{ "(Ring the programme.)", ends = 1 },
					{ "(Turn it up.)", ends = 2 },
				} },
				secret = { say = "I can't tell you what it was. I promised. But if you're eight, and you've got a curtain on: look first. Look twice. All right? I've got a whole box of slings here.", mood = "resolute", replies = {
					{ "(Ring the programme, and say it.)", ends = 3 },
					{ "(Turn it off.)", ends = 4 },
				} },
			},
		},
		choices = {
			{ label = "'Is that who I think it is?'", result = { sanity = 5, charisma = 1, addRelation = { kind = "friend", name = "Minu", age = 20, bond = 60 }, log = "'We've got a caller,' said the man on the sofa. You hadn't thought what to say. 'Have you had your dinner?' you said. There was a silence, in front of four million people. Then Minu held the cereal box up in front of his face.", page = "Minu was on Live at Nine. You rang in, and asked him if he'd had his dinner.", setFlags = { "tl_live_friend", "tl_k_sword" } } },
			{ label = "You just listened", result = { sanity = 3, willpower = 1, log = "He talked for eight minutes. He never said your name, and he looked straight into the camera when he didn't. You sat there for a while after it had finished. Then you got up, and had your dinner.", page = "Minu was on Live at Nine. He told four million people what you'd told him." } },
			{ label = "You said it, twelve years late", result = { charisma = -1, sanity = 3, willpower = 1, log = "'It was me,' you said, down the phone, to four million people. 'I told him not to tell. He kept it for twelve years. He's a better one than I am.' You could hear the whole studio breathing.", page = "Twelve years late, you told everybody what Minu had been keeping for you.", setFlags = { "tl_live_friend", "tl_k_sword" } } },
			{ label = "You turned it off", result = { sanity = -4, willpower = 1, log = "The screen went dark, and there you were in it. He'd kept his promise. You wished he hadn't. There's a drawer with a T-shirt in it, and you've never been able to wear it.", page = "Minu was on Live at Nine. He kept your secret, and you turned him off." } },
		},
	}),
}
