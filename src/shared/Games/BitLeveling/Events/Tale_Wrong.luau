--[[
	TALE: WRONG NUMBER (school, fourteen to eighteen; needs the Gates; Tales.luau). The siren's going,
	two districts away, and your phone says MOM WHEN ARE YOU COMING HOME. Bomi is six, she's under a
	table, and she got one figure wrong. You talk, you look round her kitchen through her phone, you
	count with her till it goes dark; and eleven years on she finds you, or your phone buzzes again.
	How it can end: 'Ninety-five', or 'I thought you might still be counting'.
	(Whoever was in the siren at eight can tell her so: Childhood, ch_siren)
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local BOMI_ = { figure = "feminine", hairDye = "chestnut", skin = "light", eyes = "brown", eyeShape = "round", build = "slim" }
local BOMI = T.who("Bomi", "On your phone", 6, BOMI_, { hair = "k_pigtails_short", top = "hoodie", topColor = "gold", bottom = "joggers" })
local BOMI17 = T.who("Bomi", "Seventeen", 17, BOMI_, { hair = "k_ponytail_high", top = "jacket", topColor = "gold", bottom = "cargo" })

return {
	T.card({
		id = "tl_wrong_1", art = "night", takesSlot = true, gate = true,
		when = { minAge = 14, maxAge = 18 },
		title = "Wrong Number",
		text = "It's late. There's a siren going, two districts away. Your phone buzzes. It's a number that you don't know. MOM, it says. WHEN ARE YOU COMING HOME. THE LIGHTS WENT OUT.",
		play = {
			kind = "talk", who = BOMI, start = "a",
			nodes = {
				a = { say = "i did what you said. i'm under the table. there's a noise in the wall", mood = "afraid", replies = {
					{ "'You've got the wrong number.'", to = "b" },
					{ "'I'm not your mom. But I'm here.'", to = "c", warm = 2 },
					{ "'What kind of noise?'", to = "c", warm = 1 },
				} },
				b = { say = "oh. are you a stranger. i'm not allowed to talk to strangers. are you still there", mood = "sad", replies = {
					{ "'I'm still here.'", to = "c", warm = 2 },
					{ "'What's your name?'", to = "c", warm = 1 },
				} },
				c = { say = "i'm bomi. i'm six. mom's a nurse and she isn't answering. is it a monster", mood = "afraid", replies = {
					{ "'I was in one of these when I was eight.'", to = "d", warm = 2, requires = { flags = { "ch_siren" } } },
					{ "'I don't know. Tell me what you see.'", ends = 1 },
					{ "'It's only the pipes. I promise.'", ends = 2 },
				} },
				d = { say = "were you scared", mood = "curious", replies = {
					{ "'Very. And I got home. Look round for me.'", ends = 1 },
					{ "'No. It's only the pipes, Bomi.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "'Tell me what you can see.'", result = { charisma = 1, willpower = 1, log = "The three dots came, and went, and came back. 'ok,' said Bomi. 'i've got a flashlight.'", trigger = "tl_wrong_2" } },
			{ label = "'It's only the pipes.'", result = { charisma = 1, sanity = -2, log = "'ok,' said Bomi. The three dots came, and went. 'the pipes are trying the door,' said Bomi.", setFlags = { "tl_wrong_pipes" }, trigger = "tl_wrong_2" } },
		},
	}),
	T.card({
		id = "tl_wrong_2", art = "home", gate = true,
		title = "Bomi's Kitchen",
		text = "She can't call. It has to be quiet. So she sends you pictures, one at a time, with her thumb in the corner. You've got a whole kitchen on your screen, in little squares. What do you ask her to look at?",
		play = {
			kind = "look", most = 2, dark = true, line = "Her phone's at nine percent.",
			spots = {
				{ id = "door", name = "The front door", at = { -4, 1.2 }, prop = "key", say = "There's a chain on it, and it isn't on. The key's in the lock. It's moving a bit, all by itself, as if somebody was leaning on the other side." },
				{ id = "note", name = "A note on the fridge", at = { -1.4, 1.7 }, prop = "note", say = "MOM AT WORK, it says, and a number. It ends in a seven. She'd typed a one. It's a very easy mistake to make, when you're six." },
				{ id = "pots", name = "The pots", at = { 1.4, 0.7 }, prop = "kettle", say = "Eleven pots and a ladle. You could wake a whole street with those. You could wake whatever's on the stairs with them, too." },
				{ id = "radio", name = "The radio", at = { 4, 0.9 }, prop = "radio", say = "It's got a handle. She turns it. 'STAY IN. STAY QUIET. HUNTERS ARE IN CHERRY STREET.' She lives in Cherry Street." },
			},
		},
		choices = {
			{ label = "'Stay under the table. I'll stay too.'", result = { charisma = 1, sanity = -1, log = "'ok,' said Bomi. She sent you a picture of the table, from underneath. Somebody had stuck stars there, the kind that glow.", trigger = "tl_wrong_3" } },
			{ label = "Ring her mom's real number", found = "note", result = { intelligence = 2, log = "'This is going to sound strange,' you said. You got as far as 'Bomi'. Then you could hear somebody running, and a door, and the siren, a lot nearer than yours.", setFlags = { "tl_wrong_mom" }, trigger = "tl_wrong_3" } },
			{ label = "'Put the chain on. On tiptoe.'", found = "door", result = { willpower = 2, log = "It took her a whole minute. You didn't breathe. Then there was a picture of the chain, on, and a thumb, up.", setFlags = { "tl_wrong_chain" }, trigger = "tl_wrong_3" } },
			{ label = "'Hit the pots! All of them!'", found = "pots", result = { luck = 2, sanity = -1, log = "You could hear it from your own window. It was two districts away, and you could hear it. In Cherry Street every single Hunter looked up. So did the thing on the stairs.", setFlags = { "tl_wrong_pots" }, trigger = "tl_wrong_3" } },
		},
	}),
	T.card({
		id = "tl_wrong_3", art = "night", gate = true,
		title = "One Number Each",
		text = "FOUR PERCENT, says Bomi. Then, I CAN HEAR IT BREATHING. You can't think of anything to say. Nobody could. So you type a one. After a moment, she types a two.",
		play = { kind = "hands", how = "beat", stat = "willpower", level = 2, seconds = 10, skin = "child", line = "One number each. Nice and slow.", button = "Count", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "You got to ninety-four", result = { willpower = 2, sanity = 1, log = "At ninety-four she didn't answer. You looked at the screen until it was light. Then there was a picture: a woman in a nurse's coat, a Hunter with no helmet on, and a thumb.", page = "A girl of six got your number by mistake. You counted with her until they came.", setFlags = { "tl_wrong_94" }, schedule = { event = "tl_wrong_4", inYears = 11 } } },
			{ label = "You got there, more or less", result = { charisma = 1, sanity = 1, log = "'you said thirty already,' said Bomi. 'So I did,' you typed. She put you right six times. She was so busy putting you right that she didn't hear them open the door.", page = "A girl of six got your number by mistake. She taught you to count.", setFlags = { "tl_wrong_94" }, schedule = { event = "tl_wrong_4", inYears = 11 } } },
			{ label = "It went dark at nineteen", result = { sanity = -4, willpower = 1, log = "You typed a nineteen. Nothing came back. You typed it again. In the morning you went all the way to Cherry Street, and there was tape across it, and nobody could tell you anything. You never took the number out of your phone.", page = "A girl of six got your number by mistake. Her phone went dark at nineteen.", setFlags = { "tl_wrong_19" }, schedule = { event = "tl_wrong_5", inYears = 11 } } },
		},
	}),
	T.card({
		id = "tl_wrong_4", art = "cafe", gate = true,
		when = { flags = { "tl_wrong_94" } },
		title = "Ninety-Five",
		text = "Somebody sits down across from you without asking. She's seventeen. She's got a Hunter's license that's so new the plastic's still on it. She puts an old phone on the table, with a crack across it. 'Ninety-five,' she says.",
		play = {
			kind = "talk", who = BOMI17, start = "a",
			nodes = {
				a = { say = "I had to try a lot of people. I've been saying 'ninety-five' to strangers since I was twelve. Most of them move tables.", mood = "shy", replies = {
					{ "'Ninety-six.'", to = "b", warm = 2 },
					{ "'...Bomi?'", to = "b", warm = 1 },
					{ "'You've got taller.'", to = "b", warm = 1 },
				} },
				b = { say = "They got to the door at ninety-four. I wanted to tell you, and it had gone flat. I cried about THAT. Not the monster.", mood = "soft", replies = {
					{ "'I stayed up all night.'", to = "c", warm = 1 },
					{ "'What was it, on the stairs?'", to = "c" },
				} },
				c = { say = "I start on Monday. Shelters. It's me who sits with the little ones. They give you a book about what to say. It's no good. What do I do?", mood = "curious", replies = {
					{ "'Say one. Then wait.'", ends = 1 },
					{ "'You already know what to do.'", ends = 1 },
					{ "'Read the book, Bomi.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "'Say one. Then wait.'", result = { charisma = 1, sanity = 5, addRelation = { kind = "friend", name = "Bomi", age = 17, bond = 64 }, log = "She rang you on Monday night. There was a siren behind her. She didn't say hello. You could hear eleven small voices, one after the other, and hers at the front. They were on forty.", page = "Bomi sits with the little ones in the shelters now. They count.", setFlags = { "tl_k_count" } } },
			{ label = "'Read the book.'", result = { willpower = 1, sanity = 1, addRelation = { kind = "friend", name = "Bomi", age = 17, bond = 40 }, log = "She read the book. She sends you a page of it now and then, with a line under the worst bit. She's writing a new one. You're on page one. It just says 'one'.", page = "Bomi's writing a book for people who sit in shelters. You're on page one." } },
		},
	}),
	T.card({
		id = "tl_wrong_5", art = "home", gate = true,
		when = { flags = { "tl_wrong_19" } },
		title = "Twenty",
		text = "Your phone buzzes. It's a number that you know. You've moved it to four new phones, and never once dared to ring it. TWENTY, it says. Then: IT'S BOMI. I'M SEVENTEEN. I WAS OK. I ONLY JUST FOUND THE CHARGER. I THOUGHT YOU MIGHT STILL BE COUNTING.",
		choices = {
			{ label = "'Twenty-one.'", result = { sanity = 6, addRelation = { kind = "friend", name = "Bomi", age = 17, bond = 60 }, log = "You had to sit down on the stairs to type it. She typed twenty-two. You do one a day. You're somewhere in the thousands now. Neither of you has ever missed.", page = "Bomi was all right. You're still counting, one number a day.", setFlags = { "tl_k_count" } } },
			{ label = "Ring her", result = { sanity = 5, charisma = 1, addRelation = { kind = "friend", name = "Bomi", age = 17, bond = 56 }, log = "It rang once. 'I'm not allowed to talk to strangers,' said a voice. Then you were both laughing, and then it wasn't exactly laughing.", page = "Bomi was all right. It took eleven years to find out.", setFlags = { "tl_k_count" } } },
			{ label = "Look at it for a long time", result = { sanity = 3, willpower = 1, log = "You looked at it till the screen went off, and then you switched it on again to see if it was still there. She was all right. She'd been all right the whole time. You slept for eleven hours.", page = "Bomi was all right. She'd been all right the whole time." } },
		},
	}),
}
