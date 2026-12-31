--[[
	TALE: THIS IS NOT A DRILL (school, fourteen to eighteen; needs the Gates; Tales.luau). A Gate opens
	on the football pitch. Three people haven't heard, and there's time for two of them. Then there's
	a door to hold shut. And the one you didn't get to comes back, years later, as who that made them.
	How it can end: a card of its own for each of the three, and each of those two ways.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local ONA_ = { figure = "feminine", hair = "k_pigtails_short", hairDye = "jet", skin = "fair", eyes = "dark", eyeShape = "round", build = "slim", bottom = "slacks" }
local TAK_ = { figure = "masculine", hair = "k_slick", hairDye = "silver", beard = "full", extra = "glasses", skin = "tan", eyes = "brown", build = "heavy", bottom = "slacks" }
local ILHO_ = { figure = "masculine", hair = "k_buzz", hairDye = "dark_brown", skin = "warm", eyes = "brown", build = "broad", bottom = "slacks" }

local ONA = T.who("Ona", "First year", 12, ONA_, { top = "sailor", topColor = "navy" })
local TAK = T.who("Mr. Tak", "Geography", 58, TAK_, { top = "cardigan", topColor = "olive" })
local ILHO = T.who("Ilho", "Weights room", 16, ILHO_, { top = "tee", topColor = "red" })

return {
	T.card({
		id = "tl_drill_1", art = "school", takesSlot = true, gate = true,
		when = { minAge = 14, maxAge = 18, notFlags = { "cv_on" } }, -- (the Night Carnival has an Ona of its own)
		title = "This Is Not a Drill",
		text = "The bell goes in the middle of Geography. 'Drill,' everybody groans. Then the window turns blue. There's a Gate on the football pitch, and it's open. The whole school runs the same way at once. Nearly the whole school.",
		play = {
			kind = "first", most = 2, line = "There's time for two of them.",
			at = {
				{ who = ONA, line = "She's locked herself in the toilets, and she won't come out.", mood = "afraid" },
				{ who = TAK, line = "Bad knee, four flights of stairs, and too proud to say so.", mood = "tired" },
				{ who = ILHO, line = "Lifting weights with his headphones on. He hasn't heard a thing.", mood = "joy" },
			},
		},
		choices = {
			{
				label = "Ona, behind the locked door",
				result = { charisma = 1, sanity = -1, log = "'Go away,' said the door. 'Okay,' you said, and sat down on your side of it. It opened after eleven seconds. Ona held on to your sleeve all the way down.", page = "A Gate opened on the football pitch. You went back for Ona.", trigger = "tl_drill_2" },
				second = { charisma = 1, log = "Ona had heard you coming. She was already standing at the open door, with her shoes in her hand." },
				missed = { sanity = -3, log = "They found Ona at half past four, behind the last locked door in the school. She was all right. She didn't say a word for a week.", schedule = { event = "tl_drill_ona", inYears = 9 } },
			},
			{
				label = "Mr. Tak, on the stairs",
				result = { strength = 1, vitality = -1, log = "'I can manage,' said Mr. Tak. He couldn't. You went down four flights with his arm round your neck, while he told you the height of every mountain he could think of.", page = "A Gate opened on the football pitch. You carried your Geography teacher down the stairs.", trigger = "tl_drill_2" },
				second = { strength = 1, log = "Mr. Tak was sitting on the second landing, very red. 'I was admiring the view,' he said. There isn't a view. You gave him your arm." },
				missed = { sanity = -3, log = "Mr. Tak came down on his bottom, one step at a time, telling every one of them what he thought of it. He got out. His knee never did.", schedule = { event = "tl_drill_tak", inYears = 8 } },
			},
			{
				label = "Ilho, in the weights room",
				result = { willpower = 1, sanity = -1, log = "You pulled one side of his headphones off. 'What?' said Ilho. Then he heard it as well. He was still holding the weight when you got to the stairs.", page = "A Gate opened on the football pitch. You went to tell Ilho, who hadn't heard.", trigger = "tl_drill_2" },
				second = { willpower = 1, log = "You found Ilho singing with his eyes shut. You threw a shoe at him. It was your own shoe. You went down the stairs in one sock." },
				missed = { sanity = -3, log = "Ilho came out an hour later, into an empty school and forty Hunters. A window had come in on his left side. 'What?' he said. He's said it a lot since.", schedule = { event = "tl_drill_ilho", inYears = 10 } },
			},
		},
	}),
	T.card({
		id = "tl_drill_2", art = "underpass", gate = true,
		title = "The Fire Door",
		text = "You're the last ones in the stairwell. Something's come in from the pitch, and it's found the fire door. It pushes. Then it has a think, and pushes again. You put your back against the door.",
		play = { kind = "hands", how = "hold", stat = "strength", level = 2, seconds = 9, skin = "door", line = "Push when it pushes. Rest when it doesn't.", button = "Hold", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "The door held", result = { strength = 2, sanity = -1, log = "It pushed nine times. You counted. The tenth time it was a Hunter, on her way in. 'You can let go now,' she said. You couldn't, for a bit.", page = "You held a door shut until the Hunters came.", setFlags = { "tl_drill_held" } } },
			{ label = "It held, just about", result = { strength = 1, sanity = -3, log = "A long gray arm came round the edge, and felt about on the wall like somebody looking for the light. You held on. The Hunters came down the stairs four at a time.", page = "You held a door nearly shut until the Hunters came.", setFlags = { "tl_drill_held" } } },
			{ label = "The door gave way", result = { willpower = 2, vitality = -3, log = "The door won. You went down half a flight with it on top of you, which turned out to be the best place to be. 'Who's under the door?' said a Hunter. You put your good hand up.", page = "You held a door as long as you could. Then you were under it.", setFlags = { "tl_drill_arm" } } },
		},
	}),
	-- ── the one you didn't get to ──
	T.card({
		id = "tl_drill_ona", art = "street",
		title = "Locked Out",
		text = "You've locked yourself out, in your socks. The locksmith's van says ONA OPENS IT. She looks at you for rather a long time. 'I was in the toilets,' she says. 'I could hear them all running. I could hear your voice.'",
		play = {
			kind = "talk", who = T.who("Ona", "Locksmith", 21, ONA_, { hair = "k_bob", top = "jacket", topColor = "teal", extra = "cap" }), start = "a",
			nodes = {
				a = { say = "Three hours. I counted the tiles. A hundred and twelve. And then I thought, I'm never going to be on the wrong side of a door again.", mood = "stern", replies = {
					{ "'I went to the others first.'", to = "b", warm = 1 },
					{ "'I didn't know you were still there.'", to = "c", warm = -1 },
					{ "'So you learned to open them all.'", to = "b", warm = 2 },
				} },
				b = { say = "I know. Mr. Tak told me. He said somebody had to be third. I just didn't like it being me.", mood = "tired", replies = {
					{ "'I still think about that door.'", ends = { { 1, 1 }, { -9, 2 } } },
					{ "'I'd do it the same way again.'", ends = 2 },
				} },
				c = { say = "You did, though. I heard you say my name. And then I heard you go the other way.", mood = "sad", replies = {
					{ "'You're right. I did.'", ends = 1 },
					{ "'You must have heard it wrong.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "She opened your door", result = { sanity = 3, charisma = 1, addRelation = { kind = "friend", name = "Ona", age = 21, bond = 52 }, log = "It took her four seconds. 'No charge,' said Ona. Then she showed you how, so that you'd never be stuck, and made you do it nine times. She sat down on your side of the door while you did.", page = "Ona, from behind the locked door, opens doors now. She opened yours.", setFlags = { "tl_drill_friend", "tl_k_picks" } } },
			{ label = "She opened it, and charged you", result = { money = -1, sanity = -2, log = "It took her four seconds, and she charged you for three hours. You thought that was about right.", page = "Ona, from behind the locked door, charged you for three hours." } },
		},
	}),
	T.card({
		id = "tl_drill_tak", art = "park",
		title = "The Height of Lamp Hill",
		text = "Mr. Tak has a stick now, and a flask, and a bench at the bottom of Lamp Hill. 'Two hundred and sixty-two meters,' he says, before you've even sat down. 'I've taught it for thirty years. I've never been up it.'",
		choices = {
			{ label = "Carry him up", result = { strength = 2, vitality = -2, sanity = 3, log = "It took two hours and nine rests. He told you about the rock the whole way, and it was interesting, which annoyed you both. At the top he didn't say anything at all. Then he said, 'Two hundred and sixty-three.'", page = "You carried Mr. Tak to the top of Lamp Hill. It's a meter higher than the books say.", setFlags = { "tl_drill_top", "tl_k_flask" } } },
			{ label = "Ring him from the top", result = { willpower = 1, sanity = 2, log = "You went up by yourself and told him what you could see. He knew every roof. 'Left a bit,' he said. 'That's the school. Is there a light on?' There was. You stayed on the phone till it went dark.", page = "You climbed Lamp Hill for Mr. Tak, and told him what was there.", setFlags = { "tl_drill_top" } } },
			{ label = "'It's only a hill, sir.'", result = { willpower = 1, charisma = -1, sanity = -2, log = "'Yes,' said Mr. Tak. 'I suppose it is.' He screwed the lid back on his flask, very carefully. It's still two hundred and sixty-two meters. You looked it up, and you didn't know why.", page = "You told Mr. Tak that it was only a hill." } },
		},
	}),
	T.card({
		id = "tl_drill_ilho", art = "alley",
		title = "What?",
		text = "A poster on a wall. A band called WHAT? It's their first night, in a cellar, and the drummer's got no shirt, and one big headphone. It's Ilho. He sees you from the stage. He stops the song.",
		play = {
			kind = "talk", who = T.who("Ilho", "Drummer", 26, ILHO_, { hair = "k_ponytail_high", top = "tank", topColor = "black", extra = "headband" }), start = "a",
			nodes = {
				a = { say = "Everybody! This is who DIDN'T come and get me! If they had, I'd hear on BOTH sides, and I'd be an accountant!", mood = "grin", replies = {
					{ "(Take a bow.)", to = "b", warm = 1 },
					{ "'I'm sorry, Ilho!'", to = "c", warm = 1 },
					{ "(Hide behind the tall man.)", ends = 2 },
				} },
				b = { say = "I was so angry with you. For about a year. Then I hit something with a stick, and it felt fantastic.", mood = "playful", replies = {
					{ "'So I'm in the band, basically.'", ends = 1 },
					{ "'I should have come, though.'", ends = 1 },
				} },
				c = { say = "WHAT?", mood = "playful", replies = {
					{ "'I SAID I'M SORRY!'", ends = 1 },
					{ "'...Never mind.'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "He gave you the sticks", result = { charisma = 2, sanity = 4, addRelation = { kind = "friend", name = "Ilho", age = 26, bond = 58 }, log = "You played one song. You were awful. He couldn't hear it on the left, and he said that was the side to be on. He's never once let you pay to get in.", page = "Ilho went deaf on one side on the day of the Gate, and started a band. You've played with them once.", setFlags = { "tl_drill_friend", "tl_k_sticks" } } },
			{ label = "You listened from the back", result = { willpower = 1, sanity = 1, log = "They were very good, and very loud. He played the last song straight at you, all the way through. You couldn't tell what he meant by it. You still can't.", page = "Ilho went deaf on one side on the day of the Gate, and started a band. You stood at the back." } },
		},
	}),
}
