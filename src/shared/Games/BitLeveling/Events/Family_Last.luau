--[[
	THE FAMILY, getting old (BitLeveling, ORIGINAL GAME CONTENT). Nobody at home is gone from one
	line to the next: first a sign, and something to do about it; years later the last card, and what
	they leave (Family: api.fades, KEEPS in FamilyData). Death is told quietly here: a window, a cup,
	a bus stop. {fySign} is what you can see, {fySays} what they say about it, {fyThing} what's yours.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local ALL = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }

return {
	-- ── the signs ──
	card("fyl_sign_tuesday", { act = "sign", kinds = ALL, bond = { 35, 100 } }, "home", "A Tuesday", "You notice it on a Tuesday. {fy} {fySign}. You say so. '{fySays},' says {fy}, and starts to tell you about next door's cat. {fy} has never been interested in next door's cat. That's how you know.", {
		{ "Find the best doctor there is", "She was nine floors up, and very young. {fy} told her to eat something. There are pills now, in a box with the days on.", { means = -2, sign = "doctor", bond = 5, mem = "You found the doctor on the ninth floor." }, nil, "costs a lot, and usually buys years" },
		{ "Come round every Sunday", "You did the shopping, and lost at cards, and mended a tap. It was a different tap every week. You found the spanner behind {fy}'s chair.", { sign = "time", bond = 13, time = -1, mem = "You came every Sunday." }, nil, "costs you some of your year" },
		{ "Talk about the cat", "You let it go, because that was what was being asked. {fy} cut you a second piece of cake for it, a big one.", { sign = "believe", bond = 4, sanity = 2, mem = "You talked about the cat, on purpose." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_downstairs", { act = "sign", kinds = ALL }, "street", "It's Not My Business", "The man from downstairs rings you. 'It's not my business,' he says. 'But {fy} {fySign}.' Behind him you can hear {fy} asking who that is, and saying to hang up, and then asking if you're eating.", {
		{ "Get on a train tonight", "{fy} opened the door and said that there was nothing wrong, and that the bed was made up. The bed had been made up since Thursday.", { sign = "time", bond = 12, work = -5, mem = "You came on the night train." }, nil, "costs you at work" },
		{ "Pay for a doctor to go round", "He stayed for lunch. He rang you after. 'I've written it all down,' he said. 'I've also got a jar of something. I was told to take it.'", { means = -2, sign = "doctor", bond = 5, mem = "You sent a doctor. He got a jar." }, nil, "costs a lot, and usually buys years" },
		{ "'Tell {fy} I'm eating.'", "You heard him say it. You heard {fy} say, 'Good.' Then the man from downstairs said that he'd look in, mornings. He doesn't even like stairs.", { sign = "believe", bond = 2, charisma = 1, mem = "You told them you were eating." } },
	}),
	-- ── the last card ──
	card("fyl_last_window", {
		act = "last", kinds = { "mother", "father", "parent", "guardian", "partner" }, bond = { 46, 100 }, special = "loss",
		play = { kind = "talk", who = { fam = true, title = "The bed by the window" }, start = "a", nodes = {
			a = { say = "You can see the bus stop from here. I watched you get off. Your coat was open.", mood = "soft", replies = {
				{ "(Do it up.)", to = "bag", warm = 1 },
				{ "'How did you get the window?'", to = "nurse" },
			} },
			nurse = { say = "I told the nurse she had lovely handwriting. She hasn't. It's as if a spider fell in the ink.", mood = "playful", replies = {
				{ "'That's wicked.'", to = "bag", warm = 1 },
				{ "'Does it hurt?'", to = "hurt" },
			} },
			hurt = { say = "Only when somebody asks.", mood = "tired", replies = {
				{ "'I won't ask again, then.'", to = "bag", warm = 1 },
				{ "'I'll ask as much as I like.'", to = "bag", warm = 1 },
			} },
			bag = { say = "What's in the bag is yours. After. Don't look at it now. You'll only pull that face.", mood = "calm", replies = {
				{ "'What face?'", to = "face" },
				{ "'Give it to {fy2}. I've got you.'", ends = 3 },
			} },
			face = { say = "That one. Go on, then. The last bus is at ten, and you've been wanting to say something since you were nine.", mood = "soft", replies = {
				{ "(Say it.)", ends = 2 },
				{ "'It'll keep. What was the soup like?'", ends = 1 },
			} },
		} },
	}, "clinic", "The Bed By The Window", "{fy} has the bed by the window. {fy} got it by being nice to everybody. There's one chair, and there's a paper bag on it, with {fyThing} inside. You move it on to your knees, and sit down.", {
		{ "You stayed till the last bus", "You talked about soup. {fy} fell asleep in the middle of what you were saying, and you finished it anyway. That was the evening. It was a good one.", { dies = true, keep = true, bond = 4, sanity = 3 } },
		{ "You said it", "'I know,' said {fy}. 'I've always known that. Did you think I didn't?' You missed the last bus. You were there in the morning.", { dies = true, keep = true, bond = 8, willpower = 2 } },
		{ "You gave the bag away", "{fy} looked at you for a long time. 'You have,' said {fy}. It rained. You held the bag on your knees till they came for you.", { dies = true, pass = true, bond = 6, charisma = 2, sanity = 2 } },
	}),
	card("fyl_last_yard", { act = "last", kinds = { "grandparent" }, bond = { 46, 100 }, special = "loss" }, "park", "The Chair In The Yard", "{fy} has asked for the chair to be carried out into the yard. It's cold. {fy} doesn't mind. 'Listen,' says {fy}. You listen. It's a bus, a pan, somebody's radio, a door. 'I'd miss that,' says {fy}. In your lap there's {fyThing}. You don't know when it got there.", {
		{ "Sit on the ground, and listen", "You heard eleven different things. {fy} knew what all of them were. Then you counted alone for a bit, and then you noticed.", { dies = true, keep = true, bond = 5, sanity = 4 } },
		{ "'What do I do with this?'", "'What I did,' said {fy}. 'Everything. Badly, to start with.' You laughed. {fy} was smiling when you looked round, and didn't stop.", { dies = true, keep = true, bond = 5, willpower = 2 } },
	}),
	card("fyl_last_late", { act = "last", kinds = ALL, bond = { 0, 45 }, special = "loss" }, "clinic", "Eleven At Night", "Visiting ends at eight. It's eleven. The nurse looks at you, and at your wet coat, and starts searching for something in a drawer with her back to the door. 'I haven't seen anybody,' she tells the drawer. You and {fy} haven't really talked for years.", {
		{ "Go in", "{fy} was awake. Nobody said sorry. {fy} asked if you'd eaten. There was one biscuit. You had half each. By morning {fy} was gone.", { dies = true, keep = true, bond = 22, sanity = 4 } },
		{ "Sit down in the corridor", "You sat against the wall till it got light. 'Knew you were there,' the nurse told you, after. 'Said you've always breathed like that.'", { dies = true, keep = true, bond = 12, willpower = 2 } },
		{ "Leave a note with the nurse", "You wrote for an hour. It came out as one line. She said that {fy} read it twice, and asked for it to be put where it could be seen.", { dies = true, pass = true, bond = 8, charisma = 1 } },
	}),
	-- ── somebody who went without a last card (a Gate, mostly): a year on, what was theirs ──
	card("fyl_bag", { act = "things", kinds = ALL, special = "loss" }, "hall", "One Paper Bag", "A man from the Association has come up all the stairs with a paper bag, holding it in both hands. It's everything {fy} had that day. A comb, four keys, half a biscuit in a napkin, and {fyThing}. 'There's a form,' he says. He doesn't get it out.", {
		{ "Keep it next to you", "It was still there when you woke up. It's been with you ever since. You've stopped noticing it, the way you don't notice your own hand.", { keep = true, sanity = 3 } },
		{ "Ask him to sit down", "He'd carried nine of those bags that week. Nobody had asked him before. He told you where {fy} had been standing, and who {fy} had by the hand.", { keep = true, willpower = 2, sanity = -2 } },
		{ "Give it to {fy2}", "{fy2} didn't say anything. In the morning it was on the table, in the middle, between the two of you. That's where it lives.", { pass = true, home = 4, charisma = 1 } },
	}),
	card("fyl_drawer", { act = "things", kinds = ALL, special = "loss" }, "home", "The Top Drawer", "It's taken you a year to open {fy}'s top drawer. String. Candles. Every bus ticket to your street, in a rubber band. A birthday card for you, for next year, already signed. And right at the back {fyThing}, with a label tied to it. The label says your name.", {
		{ "Keep all of it", "It's your top drawer now. You've added some string.", { keep = true, home = 3 } },
		{ "Open the birthday card early", "It said: 'ANOTHER one! Eat something.' On the day, you stood it up on the table with the rest.", { keep = true, sanity = 5, luck = -1 } },
		{ "Give {fy2} what the label's on", "'It's got YOUR name on it,' said {fy2}. 'I know,' you said. You kept the label.", { pass = true, willpower = 1, charisma = 1 } },
	}),
}
