--[[
	THE FAMILY, getting old (BitLeveling, ORIGINAL GAME CONTENT). Nobody at home is gone from one
	line to the next: first a sign, and something to do about it; years later the last card, and what
	they leave (Family: api.fades, KEEPS in FamilyData). Death is told quietly here: a window, a cup,
	a bus stop. {fySign} is what you can see, {fySays} what they say about it, {fyThing} what's yours.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local ALL = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }
local RAISED = { "mother", "father", "parent", "guardian" }

return {
	-- ── the signs ──
	card("fyl_sign_tuesday", { act = "sign", kinds = ALL, bond = { 35, 100 }, apart = true }, "home", "A Tuesday", "You notice it on a Tuesday. {fy} {fySign}. You say so. '{fySays},' says {fy}, and starts to tell you about next door's cat. {fy} has never been interested in next door's cat. That's how you know.", {
		{ "Find the best doctor there is", "She was nine floors up, and very young. {fy} told her to eat something. There are pills now, in a box with the days on.", { means = -2, sign = "doctor", bond = 5, mem = "You found the doctor on the ninth floor." }, nil, "costs a lot, and usually buys years" },
		{ "Come round every Sunday", "You did the shopping, and lost at cards, and mended a tap. It was a different tap every week. You found the spanner behind {fy}'s chair.", { sign = "time", bond = 13, time = -1, mem = "You came every Sunday." }, nil, "costs you some of your year" },
		{ "Talk about the cat", "You let it go, because that was what was being asked. {fy} cut you a second piece of cake for it, a big one.", { sign = "believe", bond = 4, sanity = 2, mem = "You talked about the cat, on purpose." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_downstairs", { act = "sign", kinds = ALL, apart = true }, "street", "It's Not My Business", "The man from downstairs rings you. 'It's not my business,' he says. 'But {fy} {fySign}.' Behind him you can hear {fy} asking who that is, and saying to hang up, and then asking if you're eating.", {
		{ "Get on a train tonight", "{fy} opened the door and said that there was nothing wrong, and that the bed was made up. The bed had been made up since Thursday.", { sign = "time", bond = 12, work = -5, mem = "You came on the night train." }, nil, "costs you at work" },
		{ "Pay for a doctor to go round", "He stayed for lunch. He rang you after. 'I've written it all down,' he said. 'I've also got a jar of something. I was told to take it.'", { means = -2, sign = "doctor", bond = 5, mem = "You sent a doctor. He got a jar." }, nil, "costs a lot, and usually buys years" },
		{ "'Tell {fy} I'm eating.'", "You heard him say it. You heard {fy} say, 'Good.' Then the man from downstairs said that he'd look in, mornings. He doesn't even like stairs.", { sign = "believe", bond = 2, charisma = 1, mem = "You told them you were eating." } },
	}),
	card("fyl_sign_door", { act = "sign", kinds = ALL, two = true }, "home", "The Kitchen Door", "{fy2} shuts the kitchen door and talks very quietly. '{fy} {fySign}. Have you seen?' You've seen. You both look at the door. On the other side of it {fy} has started to sing, loudly, so that you'll know there's nothing wrong.", {
		{ "Take {fy} to a doctor, together", "You and {fy2} stood on either side, like police. The doctor was very nice about it. 'Walk every day,' she said. {fy} walks every day now. It's four minutes to the cake shop.", { means = -2, sign = "doctor", bond = 5, other = 4, mem = "You and {fy2} stood on either side, like police." }, nil, "costs a lot, and usually buys years" },
		{ "Share out the days", "{fy2} took the even ones and you took the odd ones. In a month with a thirty-first in it you got two in a row, and lost at dominoes both times.", { sign = "time", bond = 12, other = 5, time = -1, mem = "You had the odd days." }, nil, "costs you some of your year" },
		{ "Sing the next verse", "It's got nine verses. {fy2} did the low bits. Nobody said anything about anything, and the man from downstairs clapped.", { sign = "believe", bond = 5, home = 3, mem = "You knew all nine verses." }, nil, "it's what {fy} wants" },
	}),
	-- (one for each thing that you can see: FamilyData.SIGNS)
	card("fyl_sign_coat", { act = "sign", sign = "coat", kinds = ALL, w = 9 }, "home", "Same Table, Same Cake", "You're putting this year's birthday picture up next to last year's. Same table. Same cake. Same paper hats. You look from one to the other, and then back. {fy} is wearing the same coat in both of them. This year it looks borrowed.", {
		{ "Ring somebody who'd know", "He weighed {fy}, and then he weighed the coat. There's a list of things to eat now, on the fridge. It's got cake on it. {fy} asked him to write that bit bigger.", { means = -2, sign = "doctor", bond = 5, mem = "You found the doctor who wrote 'cake'." }, nil, "costs a lot, and usually buys years" },
		{ "Cook. A lot of it", "Soup on Mondays, fish on Thursdays, and you at the table till the plate was empty. 'This is a siege,' said {fy}, and held the plate out again.", { sign = "time", bond = 13, time = -1, mem = "You cooked till the coat fitted." }, nil, "costs you some of your year" },
		{ "Buy a smaller coat", "It fitted. {fy} turned round twice in front of the mirror. Nobody said why there was a new coat.", { sign = "believe", bond = 5, sanity = 1, mem = "You bought a coat that fits, and didn't say why." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_names", { act = "sign", sign = "names", kinds = ALL, w = 9 }, "home", "The Cat, Two Uncles And You", "{fy} would like the salt. {fy} looks straight at you, and goes through the cat, two uncles and the man who reads the weather before {fy} gets to you. Everybody at the table laughs. {fy} laughs the loudest, and watches your face the whole time.", {
		{ "Go along to the doctor's", "{fy} knew the day, and the year, and what the doctor had had for lunch. It was on her sleeve. 'It's early,' she told you at the door. 'Early's good. Early's a lot of years.'", { means = -2, sign = "doctor", bond = 5, mem = "You sat in on the test, and got two wrong." }, nil, "costs a lot, and usually buys years" },
		{ "Do the photo albums, on Sundays", "One album every Sunday. {fy} knew all the dogs. You wrote the people on the back, in pencil, and {fy} put your spelling right.", { sign = "time", bond = 13, time = -1, mem = "You wrote the names on the backs." }, nil, "costs you some of your year" },
		{ "Answer to the cat's name", "You passed the salt. 'Miaow,' you said. This time {fy} laughed for real. You've answered to it ever since.", { sign = "believe", bond = 6, sanity = 2, mem = "You answered to the cat's name." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_stairs", { act = "sign", sign = "stairs", kinds = ALL, w = 9 }, "hall", "A Chair For The Plant", "There's a chair on the landing, halfway up. It wasn't there last week. 'It's for the plant,' says {fy}. There isn't a plant. {fy} sits down on it, to show you how comfortable the plant is going to be, and stays there for a bit.", {
		{ "Ask a doctor about the plant", "She listened to the plant's chest for a long time. 'Tell it to take these,' she said. 'Twice a day, with food.' 'I'll let it know,' said {fy}.", { means = -2, sign = "doctor", bond = 6, mem = "You found a doctor for the plant." }, nil, "costs a lot, and usually buys years" },
		{ "Carry the bed downstairs", "It took three weekends: the bed, and then everything else, a drawer at a time. {fy} sat at the bottom and said, 'Left a bit.' It was never left.", { sign = "time", bond = 12, time = -1, strength = 1, mem = "You carried the bed down." }, nil, "costs you some of your year" },
		{ "Bring a plant", "You brought a fern. {fy} has to stop there every time now, to water it. It's got your name, and it gets told off for slouching.", { sign = "believe", bond = 6, home = 2, mem = "You brought the plant." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_cup", { act = "sign", sign = "hands", kinds = ALL, w = 9 }, "home", "Look Out Of The Window", "{fy} pours the tea. Yours is full to the top. The other one's half full. {fy} picks it up in both hands, and looks out of the window, very hard, so that you'll look out of the window too.", {
		{ "'Show me your hands.'", "{fy} showed you the backs of them. The doctor had a long list, and you paid for a short one. It's got a name now, and a pill. The cup's three quarters full.", { means = -2, sign = "doctor", bond = 5, mem = "You asked to see both hands." }, nil, "costs a lot, and usually buys years" },
		{ "Do the pouring from now on", "Every day at four, whatever else was on. {fy} still tells you when to stop. You've never once been allowed to decide when to stop.", { sign = "time", bond = 12, time = -1, mem = "You did the pouring." }, nil, "costs you some of your year" },
		{ "Look out of the window", "There was a man out there, trying to park. The two of you watched him for a quarter of an hour. 'He'll never do it,' said {fy}. He never did. The tea went cold, and it was lovely.", { sign = "believe", bond = 5, sanity = 3, mem = "You looked where you were told to." }, nil, "it's what {fy} wants" },
	}),
	card("fyl_sign_cough", { act = "sign", sign = "cough", kinds = ALL, w = 9 }, "hall", "In Your Socks", "It's the dust from your boots, says {fy}. It's been the dust from your boots since autumn. So today you took them off on the stairs, and carried them in at arm's length, and put them out on the window ledge. You shut the window. {fy} coughs.", {
		{ "'It isn't my boots.'", "It wasn't. It had a long name, and it got an inhaler, and a nurse on Thursdays. {fy} said sorry to your boots.", { means = -2, sign = "doctor", bond = 5, mem = "You said that it wasn't your boots." }, nil, "costs a lot, and usually buys years" },
		{ "Stay till it's quiet", "Four nights, with hot water, a towel, and a story about a goat. {fy} fell asleep before the end of it every time. You had to keep coming back for the end.", { sign = "time", bond = 13, time = -1, mem = "You kept coming back for the end of the goat." }, nil, "costs you some of your year" },
		{ "Buy new boots", "They were very clean boots. {fy} looked at them, and coughed, and looked at you. 'It's the new leather,' said {fy}.", { sign = "believe", bond = 5, charisma = 1, mem = "You bought new boots. It was the leather." }, nil, "it's what {fy} wants" },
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
	card("fyl_last_yard", { act = "last", kinds = { "grandparent" }, bond = { 46, 100 }, w = 6, special = "loss" }, "park", "The Chair In The Yard", "{fy} has asked for the chair to be carried out into the yard. It's cold. {fy} doesn't mind. 'Listen,' says {fy}. You listen. It's a bus, a pan, somebody's radio, a door. 'I'd miss that,' says {fy}. In your lap there's {fyThing}. You don't know when it got there.", {
		{ "Sit on the ground, and listen", "You heard eleven different things. {fy} knew what all of them were. Then you counted alone for a bit, and then you noticed.", { dies = true, keep = true, bond = 5, sanity = 4 } },
		{ "'What do I do with this?'", "'What I did,' said {fy}. 'Everything. Badly, to start with.' You laughed. {fy} was smiling when you looked round, and didn't stop.", { dies = true, keep = true, bond = 5, willpower = 2 } },
	}),
	card("fyl_last_game", { act = "last", kinds = { "grandparent", "mother", "father", "parent", "guardian" }, bond = { 46, 100 }, special = "loss" }, "home", "Four Hundred And Six To Nine", "You've played the same card game with {fy} since you were five. It's four hundred and six games to nine. {fyThing} holds the score book open. {fy}'s hands shake tonight, and you can see every card in them. You could win. {fy} knows. {fy}'s waiting to see what you'll do.", {
		{ "Win", "'About time,' said {fy}, and wrote it in the book: ten. {fy} drew a line under it, with a ruler, and asked you to put the light out. It was the last thing {fy} ever asked you for.", { dies = true, keep = true, bond = 5, willpower = 2 } },
		{ "Lose, very badly", "'You saw all my cards,' said {fy}, 'and you LOST?' {fy} laughed till the neighbour knocked on the wall. It was a good thing to go to sleep on. {fy} didn't wake up.", { dies = true, keep = true, bond = 6, sanity = 3 } },
		{ "Put your cards face up too", "You both had a good look at everything. 'Oh, that's much nicer,' said {fy}. You played it out like that, the two of you. It was a draw. There had never been one before. There won't be another.", { dies = true, keep = true, bond = 8, charisma = 1 } },
	}),
	card("fyl_last_word", { act = "last", kinds = { "partner", "grandparent", "mother", "father", "parent", "guardian", "sibling" }, their = { 55, 130 }, bond = { 46, 100 }, w = 2, special = "loss" }, "home", "Seven Down", "{fy} does the crossword every morning, out loud, in pen. Today there's one left. 'Still there in the morning,' {fy} reads. 'Five letters.' {fy} knows it. {fy} has known it since breakfast. It's nearly dark.", {
		{ "'Light.'", "It fitted. {fy} wrote it in, very neatly, and then gave you the pen. You'd never once been allowed the pen. You left the lamp on that night. It was still on in the morning.", { dies = true, keep = true, bond = 5, sanity = 4 } },
		{ "'Toast.'", "'That's WRONG,' said {fy}, delighted, and wrote it in, in pen. It ruined nine across. It's in a frame in your hall now. It's the last one {fy} ever finished.", { dies = true, keep = true, bond = 7, charisma = 2 } },
		{ "'Leave it for tomorrow.'", "You two always did leave the last one for tomorrow. It's still empty. You've kept the page. You know what goes in it.", { dies = true, keep = true, bond = 5, willpower = 2 } },
	}),
	card("fyl_last_pages", { act = "last", kinds = RAISED, bond = { 46, 100 }, special = "loss" }, "night", "Page Four", "{fy} has written you instructions. How to bleed the radiators. Who gets the good pan. When to ring your aunt, and when not to. {fy}'s asleep now, with the pen still in one hand. Page four is folded in half. On the outside of it, it says: NOT YET.", {
		{ "Leave it folded", "{fy} opened one eye, looked at the fold, and shut the eye again, very pleased. You read page four in the spring. It was about soup, and then it wasn't.", { dies = true, keep = true, bond = 6, willpower = 2 } },
		{ "Open it", "It said: 'I KNEW it.' Under that was the rest. You read it out loud, and {fy} put you right twice, with both eyes shut. After a while nobody was putting you right.", { dies = true, keep = true, bond = 6, sanity = 3 } },
		{ "Go and bleed the radiators", "You did it from page one, step by step, at two in the morning, with {fy} calling 'Other way!' through the wall. By the time it was warm in there, it was quiet.", { dies = true, keep = true, bond = 7, intelligence = 1, home = 3 } },
	}),
	card("fyl_last_lamp", {
		act = "last", kinds = { "sibling" }, bond = { 46, 100 }, special = "loss",
		play = { kind = "talk", who = { fam = true, title = "In the other bed" }, start = "a", nodes = {
			a = { say = "Are you asleep?", mood = "soft", replies = {
				{ "'Yes.'", to = "lamp", warm = 1 },
				{ "'No.'", to = "lamp" },
			} },
			lamp = { say = "I broke the lamp. The green one, in the hall. I said that it was you.", mood = "sad", replies = {
				{ "'I KNOW you did.'", to = "knew", warm = 1 },
				{ "'What lamp?'", to = "what" },
			} },
			knew = { say = "You never told on me.", mood = "surprised", replies = {
				{ "'I'm telling now.'", ends = 1 },
				{ "'You owe me a lamp.'", to = "shoe" },
			} },
			what = { say = "The GREEN one! You got no pudding for a month. You cried.", mood = "playful", replies = {
				{ "'That was YOU crying.'", ends = 1 },
				{ "'I've forgiven the lamp.'", to = "shoe", warm = 1 },
			} },
			shoe = { say = "There's something in my shoe for you. The left one, by the door. It isn't a lamp.", mood = "calm", replies = {
				{ "(Go and look.)", ends = 2 },
				{ "'It can stay in the shoe till morning.'", ends = 3 },
			} },
		} },
	}, "night", "Are You Asleep", "You've pushed a second bed up next to the first one. It's dark, and something hums in the corner. It's the way it was when you were small and shared a room, and it's long past the time when you should both have been asleep.", {
		{ "You told on each other till it got light", "The lamp, the window, the bread van, the goat. 'Right,' said {fy}, at about four. 'That's everything. We're even.' Then you both said good night. The last one to say it wins. You'd never won before.", { dies = true, keep = true, bond = 7, sanity = 3 } },
		{ "You looked in the shoe", "It was in a sock: {fyThing}. When you came back in with it, {fy} was asleep. You said good night anyway. The last one to say it wins.", { dies = true, keep = true, bond = 5, willpower = 2 } },
		{ "You stayed where you were", "You listened to each other breathing, the way you used to. One of you was always going to fall asleep first. You lay there for a long time after that, being quiet, so as not to wake {fy}.", { dies = true, keep = true, bond = 6, sanity = 2 } },
	}),
	card("fyl_last_scissors", { act = "last", kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, bond = { 0, 45 }, apart = true, special = "loss" }, "night", "It's Me", "The phone rings at four in the morning. 'It's me,' says {fy}, as if you'd spoken yesterday. It's been years. 'Where did we put the good scissors?'", {
		{ "'Second drawer, at the back.'", "There was a rattle. 'So they are.' Neither of you hung up. You listened to {fy} cutting something out. It came in the post, the week after {fy} was gone: you, at nine, cut out very carefully round the hair.", { dies = true, keep = true, bond = 14, sanity = 3 } },
		{ "'Do you know what time it is?'", "'It's late,' said {fy}. 'You're right. It's got very late. Well. Good night.' You rang back at eight. Somebody else picked up. There was a box with your name on it, all the same.", { dies = true, keep = true, sanity = -3, willpower = 2 } },
		{ "Drive over with your own", "{fy} opened the door with the good scissors in one hand. 'Found them.' You stayed for breakfast, and then for nine days. They were the last nine. You wouldn't swap them for anything.", { dies = true, keep = true, bond = 25, work = -4 } },
	}),
	card("fyl_last_late", { act = "last", kinds = ALL, bond = { 0, 45 }, special = "loss" }, "clinic", "Eleven At Night", "Visiting ends at eight. It's eleven. The nurse looks at you, and at your wet coat, and starts searching for something in a drawer with her back to the door. 'I haven't seen anybody,' she tells the drawer. You and {fy} haven't really talked for years.", {
		{ "Go in", "{fy} was awake. Nobody said sorry. {fy} asked if you'd eaten. There was one biscuit. You had half each. By morning {fy} was gone.", { dies = true, keep = true, bond = 22, sanity = 4 } },
		{ "Sit down in the corridor", "You sat against the wall till it got light. The nurse came out, after. '{fy} knew that it was you out here,' she said. 'Said you've always breathed like that.'", { dies = true, keep = true, bond = 12, willpower = 2 } },
		{ "Leave a note with the nurse", "You wrote for an hour. It came out as one line. She said that {fy} read it twice, and asked for it to be put where it could be seen.", { dies = true, pass = true, bond = 8, charisma = 1 } },
	}),
	-- ── somebody who went without a last card (a Gate, mostly): a year on, what was theirs ──
	card("fyl_bag", { act = "things", kinds = ALL }, "hall", "One Paper Bag", "A man from the Association has come up all the stairs with a paper bag, holding it in both hands. It's everything {fy} had that day. A comb, four keys, half a biscuit in a napkin, and {fyThing}. 'There's a form,' he says. He doesn't get it out.", {
		{ "Keep it next to you", "It was still there when you woke up. It's been with you ever since. You've stopped noticing it, the way you don't notice your own hand.", { keep = true, sanity = 3 } },
		{ "Ask him to sit down", "He'd carried nine of those bags that week. Nobody had asked him before. He told you where {fy} had been standing, and who {fy} had by the hand.", { keep = true, willpower = 2, sanity = -2 } },
		{ "Give it to {fy2}", "{fy2} didn't say anything. In the morning it was on the table, in the middle, between the two of you. That's where it lives.", { pass = true, home = 4, charisma = 1 } },
	}),
	card("fyl_drawer", { act = "things", kinds = ALL }, "home", "The Top Drawer", "It's taken you a year to open {fy}'s top drawer. String. Candles. Every bus ticket to your street, in a rubber band. A birthday card for you, for next year, already signed. And right at the back {fyThing}, with a label tied to it. The label says your name.", {
		{ "Keep all of it", "It's your top drawer now. You've added some string.", { keep = true, home = 3 } },
		{ "Open the birthday card early", "It said: 'ANOTHER one! Eat something.' On the day, you stood it up on the table with the rest.", { keep = true, sanity = 5, luck = -1 } },
		{ "Give {fy2} what the label's on", "'It's got YOUR name on it,' said {fy2}. 'I know,' you said. You kept the label.", { pass = true, willpower = 1, charisma = 1 } },
	}),
}
