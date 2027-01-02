--[[
	WORK (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them). {llMate} wants the same
	post as you; {llBoss} decides. The work bar is how you stand there.
	THE REVIEWS (llw_rev_...) come when a post opens: each is another way of asking, with the odds
	said in words. A post already held is never taken away here, except by a choice.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function rev(id: string, when: any, title: string, text: string, choices: { any }): any
	when.review = true
	return K.card(id, "review", when, "office", title, text, choices)
end
local function w(id: string, when: any, title: string, art: string, text: string, choices: { any }): any
	if not when.jobless then
		when.job = when.job or { "any" }
	end
	return K.card(id, "work", when, art, title, text, choices)
end

return {
	-- ── the post is open ──
	rev("llw_rev_1", { rank = { 1, 2 } }, "Two Chairs Outside", "{llNext}. One post, and two chairs outside {llBoss}'s door. {llMate} is in the other one, wearing a tie that still has the fold in it. 'May the best one win,' says {llMate}, looking ill.", {
		{ "Go in and ask for it", "You said what you'd done, and what you'd do, and then you stopped talking. That was the hard part.", { act = "review" } },
		{ "Stay late all month first", "You turned the lights off every night. {llBoss} turned them on every morning, and noticed.", { act = "review", odds = 0.22, home = -9, body = -4 } },
		{ "Tell {llBoss} it should be {llMate}", "'You're sure?' You were. {llMate} came out, sat down again, and didn't say anything for a while. Then: 'Why?'", { act = "stepaside", home = 5, charisma = 2 } },
	}),
	rev("llw_rev_2", { rank = { 1, 3 } }, "Who Did The Work", "There's a post going: {llNext}. {llMate} has handed in the big job, and it's very good. It should be. You did half of it. There's one name on the front.", {
		{ "Say so, in the meeting", "The room went very quiet. You put your half on the table. {llMate} went red from the neck up.", { act = "review", odds = 0.18, charisma = -1, remember = { k = "grudge", what = "who went red in the meeting", where = "work" } } },
		{ "Say so to {llMate}, alone", "{llMate} looked at the front page for a long time, and wrote your name on it in pen. It's still in pen.", { act = "review", charisma = 1 } },
		{ "Let it go. Do the next one alone.", "It takes longer, on your own. It's got one name on the front, and it's yours.", { act = "stepaside", work = 8 } },
	}),
	rev("llw_rev_3", { rank = { 2, 5 } }, "The Person You'd Be", "They want you as {llNext}. You'd have {llBoss}'s old office, and {llBoss}'s phone. {llBoss} is packing a box. There's a photograph in it, of a family, with nobody's face quite looking at the camera.", {
		{ "Go for it", "{llBoss} gave you the phone. It was ringing.", { act = "review", odds = 0.15, home = -7 } },
		{ "Go for it, with the phone off at six", "They blinked. Then somebody wrote it down.", { act = "review", odds = -0.12, home = 2 } },
		{ "Ask {llBoss} if it was worth it", "'Some of it,' said {llBoss}. You walked them to the bus with the box. You put in for it next time, or you didn't. There was no hurry.", { act = "stepaside", home = 7, willpower = 2 } },
	}),
	rev("llw_rev_4", { rank = { 2, 5 } }, "The List", "To be {llNext}, you'd have to do the list. It's the list of who goes. Nine people. {llMate} has offered to do it. {llMate} has already sharpened a pencil.", {
		{ "Take the post, and the list", "You told all nine yourself, in person, and drove one of them home. You never lost the feeling of that car.", { act = "review", odds = 0.25, willpower = 3, home = -6, setFlags = { "llw_list" } } },
		{ "Find the money somewhere else", "It took three weeks and all the biscuits. It was in the building's lights. Nobody went. Hardly anybody knows.", { act = "review", odds = -0.05, intelligence = 2, time = -1 }, { min = { intelligence = 55 } } },
		{ "Hand it to {llMate}", "{llMate} did it in an afternoon. The pencil was blunt by four.", { act = "stepaside", home = 3 } },
	}),
	rev("llw_rev_5", { rank = { 3, 6 } }, "Somebody's Nephew", "{llNext} is open. It's also promised, people say, to somebody's nephew. He's twenty-three. He's brought a plant. {llBoss} won't meet your eye.", {
		{ "Put in for it anyway", "You put your papers on top of the plant.", { act = "review", odds = -0.05, willpower = 2 } },
		{ "Get the whole floor to sign a letter", "Forty names. Somebody had drawn a small plant at the bottom, with a line through it.", { act = "review", odds = 0.2, name = 6, time = -1 }, { min = { charisma = 55 } } },
		{ "Teach the nephew the job", "He was good, in the end. He brings you a cutting from the plant every year. It's taken over the bathroom.", { act = "stepaside", work = 6, remember = { k = "kind", what = "the nephew with the plant", where = "work" } } },
	}),
	rev("llw_rev_6", {}, "The Question At The End", "It went well. You can feel it did. {llNext}. They're already putting the lids on their pens. 'Last one,' says {llBoss}. 'What did you get wrong this year?'", {
		{ "Tell them the real one", "It was a bad one. You told all of it. Somebody took the lid back off their pen.", { act = "review", odds = 0.08, willpower = 1 } },
		{ "'I work too hard.'", "Everybody smiled the same smile. It wasn't a good smile. It wasn't a bad one.", { act = "review" } },
		{ "Tell them what {llMate} got wrong", "It worked, in a way. The next day your mug was in the bin, washed.", { act = "review", odds = 0.2, work = -9, charisma = -2 } },
	}),

	-- ── anywhere there's a boss ──
	w("llw_blame", { age = { 17, 60 } }, "Whose Fault", "office", "Something's gone badly wrong, and it was {llMate}'s doing. Only you saw. {llBoss} is walking down the row asking everybody the same question. You're next.", {
		{ "'It was me.'", "You got shouted at in front of everyone. {llMate} couldn't look at you till Thursday. On Thursday there was a whole cake.", { work = -8, remember = { k = "kind", what = "whose fault you took", where = "work" } } },
		{ "'It was {llMate}.'", "It was true. {llBoss} nodded. Nobody asked you to lunch for quite a while.", { work = 7, charisma = -2, remember = { k = "grudge", what = "who you told on", where = "work" } } },
		{ "'Let's fix it first.'", "It took till nine at night. By then nobody was asking.", { work = 3, home = -4, intelligence = 1 }, { min = { willpower = 35 } } },
	}),
	w("llw_extra", { age = { 17, 62 } }, "Could You Just", "office", "It's ten to six. {llBoss} puts one hand on your desk. 'Could you just,' says {llBoss}. {llKin} has cooked. You said six. You said it this morning, out loud.", {
		{ "Stay", "You ate it at eleven, cold, standing up, with the fridge light on. It was your favorite.", { work = 7, home = -7 } },
		{ "Go home", "You were four minutes late, and everybody clapped. The next morning the thing was still there, and so were you.", { home = 7, work = -5 } },
		{ "'I could just do it at seven tomorrow.'", "You were in before the birds. {llBoss} looked at the clock, and at you, and got you a coffee.", { work = 3, home = 3, body = -6 } },
	}),
	w("llw_raise", { age = { 20, 58 }, high = 55 }, "What The New One Gets", "office", "The new one leaves a pay slip on the copier. You don't mean to look. They started in March. They get more than you do. They've just asked you where the stapler is.", {
		{ "Ask for what they get", "You'd practiced it in the shower. {llBoss} said 'I wondered when you'd come in.'", { raise = 0.12, work = -4 }, { min = { charisma = 45 } } },
		{ "Tell everyone what everyone gets", "There was a list on the wall by lunch. By June there was a new list, and it was fairer, and your name was mud upstairs.", { raise = 0.08, work = -12, name = 5, charisma = 2 } },
		{ "Show them the stapler", "You showed them. You've thought about that stapler nearly every day since.", { work = 4, willpower = -1 } },
	}),
	w("llw_offer", { age = { 24, 55 }, high = 50 }, "The Other Place", "diner", "A woman you've never met has bought you lunch. She's from the other place. She knows your name, and how you like your eggs. 'A third more,' she says. 'And you'd never see {llBoss} again.'", {
		{ "Take what she's offering", "You start at the bottom of a taller ladder. Nobody there knows you're funny yet.", { raise = 0.3, work = -14, act = "stepaside" } },
		{ "Tell {llBoss} about the lunch", "'How much more?' said {llBoss}. You said. {llBoss} went out for a walk, and came back, and matched half of it.", { raise = 0.14, work = -3 } },
		{ "Finish the eggs and say no", "They were very good eggs. You walked back, and it was raining, and somebody had saved you the dry chair. At home they went quiet, doing the sum.", { work = 7, home = -4 } },
	}),
	w("llw_low1", { low = 34, prio = 5 }, "A Chat", "office", "'Have you got a minute?' says {llBoss}, who's never asked if you've got a minute. The door's got a new sign on it. The sign says ENGAGED.", {
		{ "Say what's been going on", "You'd only meant to say a bit. {llBoss} moved the tissues over without a word. You got a month, and a lighter load.", { work = 11, willpower = 1 } },
		{ "Promise to do better, and do", "Six weeks of being first in. You learned that the cleaner sings opera.", { work = 16, home = -6, body = -5 } },
		{ "Hand in your notice", "You'd written it in the spring. It was a bit soft at the folds. {llBoss} read it and said 'Good for you.' It sounded like it was meant.", { act = "quit", home = 5, body = 8, luck = 1 } },
	}),
	w("llw_new", { rank = { 1, 1 }, age = { 16, 40 }, prio = 2 }, "First Week", "office", "Everybody here knows where everything is, and nobody will say so. {llMate} started the same day. You've both been standing in the wrong room for twenty minutes, nodding.", {
		{ "Ask. Out loud.", "The whole place laughed, and then the whole place helped. {llMate} followed you out of the wrong room like a duck.", { work = 5, charisma = 1 } },
		{ "Work it out together", "You drew a map. People still use the map. {llMate} says it was mostly {llMate}'s.", { intelligence = 1, work = 2, luck = 1 } },
		{ "Watch, and say nothing", "By Friday you knew where everything was, and who wasn't speaking to whom, and why.", { intelligence = 2, work = 1, home = -1 } },
	}),
	w("llw_sick", { age = { 22, 60 } }, "The Empty Desk", "office", "{llMate} has been off for three weeks. There's a plant on the desk, and you've been watering it. Today a note came round. It's not a cold. Could everyone take on a little more, just for now?", {
		{ "Do {llMate}'s work, and keep the name on it", "Four months. {llMate} came back thinner, sat down, and found it all done. The plant had flowered.", { work = 4, body = -8, home = -4, remember = { k = "kind", what = "whose desk you kept", where = "work" } } },
		{ "Do your share", "Everyone did a bit. The plant nearly made it.", { work = 1 } },
		{ "Visit on Sundays", "You brought gossip. {llMate} said that you were terrible at telling it, and to come again.", { charisma = 2, time = -1, home = -2, body = 2 } },
	}),
	w("llw_strike", { age = { 20, 60 }, job = { "hands", "care", "till" } }, "Nobody's Clocking In", "street", "They've cut the breaks to ten minutes. By seven o'clock there's a line of people outside and nobody going in. Somebody's lit a fire in a bin. {llBoss} is at the window, on the phone.", {
		{ "Stand in the line", "Eleven days. It rained for nine. You got your breaks back, and you know all the songs.", { means = -0.6, name = 5, charisma = 2, work = -4, body = -3 } },
		{ "Go in", "It was double pay, and very quiet. You could hear them singing through the wall.", { means = 0.6, work = 8, charisma = -3 } },
		{ "Carry messages between the two", "Both sides called you names. On the twelfth day they both signed the same bit of paper, and it was in your handwriting.", { time = -1, name = 4, intelligence = 1, work = 2 }, { min = { charisma = 50 } } },
	}),
	w("llw_young", { age = { 32, 62 }, rank = { 2, 9 } }, "The One Who Reminds You", "office", "The new one is late, scared, and much too proud to say so. They've just told a customer something that isn't true. You know exactly what they'll say when you ask. You said it too, once.", {
		{ "Cover for them, and teach them", "They were late every day for a year, and then they were never late again. They call you when it matters.", { work = -4, home = -2, remember = { k = "kind", what = "the new one who was always late", where = "work" } } },
		{ "Let them fall over", "They fell over. They got up. They've never forgiven you, and they've never told a customer that again.", { work = 4, willpower = 1 } },
		{ "Tell them about your own first year", "You told it funnier than it was. They laughed at the right bit. You both went quiet at the other bit.", { charisma = 2, time = -1, home = 1, work = 2 } },
	}),
	w("llw_top1", { top = true, age = { 28, 60 } }, "No More Doors", "office", "You're {llPost} now. There isn't a next one. You keep looking for it, the way your foot looks for a stair that isn't there.", {
		{ "Make it bigger", "Twice the size in three years. You know everyone's name on the first two floors.", { raise = 0.2, home = -8, name = 6 } },
		{ "Make it better", "Shorter days. A room with a sofa. Nobody leaves any more, except you, at five.", { home = 7, work = 5, means = -0.5 } },
		{ "Find out what else there is", "You took up the piano. You're dreadful. It's marvelous, being dreadful at something again.", { luck = 2, body = 5, work = -5 } },
	}),
	w("llw_top2", { top = true, age = { 34, 64 } }, "The Visitor", "office", "A big firm wants to buy the whole place. The man shakes your hand with both of his. You'd be rich. He says 'nothing will change' four times. You've started counting.", {
		{ "Send him home", "You walked him to his car. The whole building was at the windows. Somebody had made a banner, just in case.", { work = 12, charisma = 2 } },
		{ "Sell", "They changed the name first. Then the chairs. Then the people. The check had a lot of noughts on it.", { means = 6, act = "quit", name = -4, charisma = -2 } },
		{ "Sell it to the people who work there", "It took two years and forty small loans. There's a photograph of all of you, holding one key.", { means = 1.5, name = 10, time = -1, page = "You sold the place to the people who worked in it." }, { min = { intelligence = 55 } } },
	}),
	w("llw_top3", { top = true, age = { 40, 66 } }, "Who's Next", "office", "Two of them could do your job. One is brilliant, and people hide when they hear the shoes. The other forgets things, and people bring in soup when they're ill. Both of them are pretending not to look at you.", {
		{ "The brilliant one", "It's never run better. The kitchen's very quiet.", { work = 8, means = 1, charisma = -2 } },
		{ "The one they bring soup to", "Things get lost. Then somebody finds them, because somebody always goes and looks.", { work = 3, charisma = 2, remember = { k = "kind", what = "who you handed the job on to", where = "work" } } },
		{ "Stay a while longer", "Neither of them said a thing. One of them left in the spring. You're not sure which one you'd have picked.", { home = -4, work = -4, money = 4 } },
	}),
	w("llw_retire", { age = { 62, 72 }, prio = 4, one = "retire" }, "The Clock On The Wall", "office", "They're having a whip-round. You can tell, because everybody stops talking when you come in. It'll be a clock. It's always a clock. You could go this summer. You don't have to.", {
		{ "Go, with the clock", "It runs four minutes fast. You've never put it right. You get to everything early now, and it's lovely.", { act = "quit", means = 3, home = 12, body = 8, page = "You went home for good, with a clock." } },
		{ "Two days a week", "You do Tuesdays and Thursdays. The rest of the week you talk about Tuesdays and Thursdays.", { work = 4, home = 5 } },
		{ "They'll have to carry you out", "'We might,' said {llBoss}. They bought you a better chair.", { work = 9, home = -6, body = -5 } },
	}),
	-- (and four more ways it comes to an end: one life sees one of them)
	w("llw_retire_key", { age = { 62, 72 }, prio = 4, one = "retire" }, "The Spare Key", "office", "You're always first in. You've had the key since before they changed the door. Today somebody's in before you, and the lights are on, and they've made the coffee wrong. They look very pleased with themselves. They look about twelve.", {
		{ "Hand over the key", "You showed them the trick with the lock. They wrote it on their hand. You walked home the long way, and nobody was waiting for you to open anything.", { act = "quit", means = 3, home = 12, body = 8, page = "You handed over the key, and the trick with the lock." } },
		{ "Show them the coffee, and stay", "You took one day off a week, to see what happened. What happened was that the coffee got better.", { work = 4, home = 5 } },
		{ "Come in even earlier", "It's five in the morning now, and there are two of you, both pretending that this is normal.", { work = 9, home = -6, body = -5 } },
	}),
	w("llw_retire_desk", { age = { 62, 72 }, prio = 4, one = "retire" }, "The Bottom Drawer", "office", "You were looking for a stamp. There's a whole life in the bottom drawer: a birthday card with nineteen names on it, one glove, a tooth in an envelope. You only know six of the names now. {llBoss} is standing in the door. 'You could go whenever you like, you know,' says {llBoss}.", {
		{ "Ask for a box", "It all went into one box. You carried it out by the front door, and they stood up, one desk after the other, all the way down.", { act = "quit", means = 3, home = 12, body = 8, page = "Your whole working life went into one box. They stood up as you went." } },
		{ "'Mornings only.'", "You're gone by lunch. {llMate} says that it's the best part of the day, and you've never been sure how it was meant.", { work = 4, home = 5 } },
		{ "Close the drawer", "You found the stamp in the end. It was for a price that hasn't been right in thirty years. You got on with things.", { work = 9, home = -6, body = -5 } },
	}),
	w("llw_retire_speech", { age = { 62, 72 }, prio = 4, one = "retire" }, "A Few Words", "office", "You've been asked to say a few words for somebody who's leaving. You've written them. They're good. Then you see the cake. It has your name on it. {llMate} has gone white. 'Nobody TOLD you?' says {llMate}.", {
		{ "Read it out anyway", "It was a lovely speech. You'd been very kind about them, whoever they were. You had to stop once, near the end. Then there was cake.", { act = "quit", means = 3, home = 12, body = 8, charisma = 1, page = "You read out your own goodbye. It was very kind about you." } },
		{ "Cut the cake, and say not yet", "'Half a year,' you said. You had two slices. They did it all again in spring, with the same candles.", { work = 4, home = 5 } },
		{ "Scrape the name off", "You ate your own name, with a spoon, looking {llBoss} in the eye. Nobody ever brought it up again.", { work = 9, home = -6, body = -5 } },
	}),
	w("llw_retire_bus", { age = { 62, 72 }, prio = 4, one = "retire" }, "The 7:14", "bus", "It's the same bus, the same seat, and the same man with the same hat. He's nodded at you for twenty-six years. Today he speaks. 'It's my last one,' he says. 'I'm done on Friday. You?' You open your mouth, and find that you don't know.", {
		{ "'Friday,' you say", "You told work on Thursday. On Monday you met him at ten past ten, like kings, and took the bus the other way, to see where it went.", { act = "quit", means = 3, home = 12, body = 8, page = "You finished on a Friday, the same as the man with the hat." } },
		{ "'I might go down to three days.'", "You did. On the other two you still wake up at six. You lie there and listen to the 7:14 go by without you.", { work = 4, home = 5 } },
		{ "'Not me.'", "He gave you a nod. It was the same one. On Monday there was a girl in his seat, with headphones on. You nodded at her. It'll take a few years.", { work = 9, home = -6, body = -5 } },
	}),

	-- ── no work at the moment ──
	w("llw_free_1", { jobless = true, age = { 19, 58 } }, "Help Wanted, Ask Inside", "market", "There's a card in the shop window. It's gone yellow. HELP WANTED. ASK INSIDE. Inside, a man's trying to work the till, hold a mop, and tell a small child that no, she can't. He sees you reading. His whole face says please.", {
		{ "Ask inside", "He gave you the mop. You'd got the till by Friday. You'd got the child by the end of the month: she does the labels.", { act = "join shop", work = 4 } },
		{ "Mop up, and be on your way", "He gave you a bag of oranges, and he's saved you the good ones ever since.", { luck = 1, home = 3, time = -1 } },
		{ "Not that. Something else'll come.", "It did, in a way. It was a wet autumn, and you read forty books in it.", { intelligence = 2, home = -2 } },
	}),
	w("llw_free_2", { jobless = true, age = { 19, 52 } }, "The Crew's One Short", "workshop", "They're putting a wall back up on your street, and there's a gap in the line where they pass the bricks. A big woman in a hard hat looks at the gap. She looks at you. She throws you a brick.", {
		{ "Catch it, and pass it on", "You passed four hundred. You couldn't lift a spoon that night. She'd put your name on a hat.", { act = "join construction", strength = 1, body = -3 } },
		{ "Catch it, and put it down", "It was a nice brick. You've got it by the door, to hold it open.", { luck = 1, body = 2, work = -1 } },
	}),
	w("llw_free_3", { jobless = true, age = { 21, 56 }, bright = 45 }, "Can You Read This?", "office", "The woman beside you on the bus has a letter from the district, nine pages long. 'Can you read this?' she says. You can. It takes four stops. A man in the seat behind leans over. 'We've been trying to write one of those that people can read,' he says.", {
		{ "'I could show you how.'", "They gave you a desk, and a pile. Her letter's one page now. It says 'yes' at the top.", { act = "join assoc_staff", work = 5, home = -2 } },
		{ "Fill in her form for her, and get off", "She'd missed her stop, and so had you. You had tea. She'd got nine more letters in a tin.", { charisma = 1, home = 3, time = -1 } },
	}),

	-- ── one trade at a time ──
	w("llw_shop_1", { job = { "shop" } }, "The Boy With The Noodles", "market", "A boy puts one pot of noodles up his sleeve. He's about nine. He does it so badly that you'd have to be asleep to miss it. He's looking at the camera. You're the camera.", {
		{ "'You forgot your chopsticks.'", "He took them. He came back in a week and swept the whole pavement without being asked, then ran.", { money = -1, charisma = 2, remember = { k = "kind", what = "the boy with the noodles", where = "the shop", kid = true } } },
		{ "Ring his school", "They came and got him. They were kind about it. The shop's very quiet at four o'clock now.", { work = 4 } },
		{ "Hire him to stack, for noodles", "He can only reach the second shelf. Everything on the second shelf is perfect.", { work = 1, luck = 2, time = -1 } },
	}),
	w("llw_shop_2", { job = { "shop" }, rank = { 2, 4 } }, "Open All Night", "night", "The big shop across the road has started opening all night. It's got forty kinds of sandwich and nobody in it. {llBoss} is looking at your opening hours, and at you.", {
		{ "Open all night too", "Three in the morning is a different country. You know all of its people.", { work = 7, body = -9, raise = 0.1, charisma = 1 } },
		{ "Shut on Sundays, and put a sign up", "GONE TO SEE MY FAMILY. People took photographs of it. They came on Monday to ask how it went.", { home = 8, charisma = 1, work = -2 } },
		{ "Do one sandwich, very well", "It's got pickles in it. There's a queue. The big shop sent a man to buy one, and he sat on the curb and ate it.", { luck = 1, raise = 0.08, time = -1 }, { min = { luck = 35 } } },
	}),
	w("llw_office_1", { job = { "office" } }, "The Meeting About The Meeting", "office", "There's a meeting to plan the meeting. {llMate} is reading out a slide that says SYNERGY. Outside, on the ledge, a pigeon is carrying a very long stick through a very small gap.", {
		{ "Say what everybody's thinking", "'Could this be a note?' There was a silence like a held door. Then {llBoss} said 'Yes.' There have been no meetings on Tuesdays since.", { work = 5, charisma = 1 }, { min = { charisma = 40 } } },
		{ "Watch the pigeon", "It turned the stick sideways. You felt you'd learned more than anyone in the room.", { intelligence = 1, work = -4, body = 3 } },
		{ "Take the notes", "Nobody ever reads them. You put a recipe on page three. Eleven people made the soup.", { work = 4, luck = 1 } },
	}),
	w("llw_office_2", { job = { "office", "assoc_staff" }, rank = { 2, 5 } }, "The Wrong Column", "office", "You've found it. A nought in the wrong column. For six years they've been paying a small shelter half of what it's owed. It's {llBoss}'s nought.", {
		{ "Take it upstairs", "The shelter got it all back, in one go. They sent a photograph of a new boiler with a bow on it. {llBoss} moved floors.", { name = 7, work = -8, willpower = 2, page = "You found the shelter's missing money." } },
		{ "Let {llBoss} put it right", "'Give me a week,' said {llBoss}. It was three days. Nobody ever knew. {llBoss} knows.", { work = 9 } },
		{ "Move the nought yourself, at night", "The shelter thinks that it was a miracle. You've never corrected anybody.", { luck = 2, intelligence = 1, trouble = 6 } },
	}),
	w("llw_build_1", { job = { "construction" } }, "Not On The Drawing", "workshop", "Under the old floor there's a room that isn't on the drawing. A table, four beds, and a calendar from the first winter of the Gates. Somebody's crossed off every day until the twentieth. The machine is waiting.", {
		{ "Stop the machine", "It took a month to find them. All four. They run a bakery. They came to see it, and they left the calendar with you.", { work = -5, name = 5, home = 3, page = "You found a room that wasn't on the drawing." } },
		{ "Take the calendar, and carry on", "It's in your hall. Visitors ask why it stops. You say you don't know, and you don't.", { work = 5, willpower = 1 } },
		{ "Build it in", "There's a small glass square in the lobby floor now. Children lie down on it to look.", { luck = 1, intelligence = 2, time = -1 }, { min = { intelligence = 45 } } },
	}),
	w("llw_build_2", { job = { "construction" }, rank = { 2, 4 } }, "Less Steel", "workshop", "The new shelter wall is behind time. The man in the clean hat says it'd stand up just as well with a third less steel. He says it while standing quite a long way from it.", {
		{ "Put all the steel in", "It cost you the bonus. Nine years later a Gate opened in that street, and you watched the wall on the news. It just stood there.", { means = -0.5, work = -4, willpower = 2, setFlags = { "llw_steel" }, schedule = { event = "llw_build_steel", inYears = 6 } } },
		{ "Do as the clean hat says", "It was finished early. There was a ribbon. You don't walk down that street.", { means = 1, work = 7, trouble = 12 } },
		{ "Ring the inspector", "The clean hat went away. So did half of the work. The crew eats lunch on the other side of the yard now, but they nod.", { name = 5, work = -8, charisma = 1 } },
	}),
	w("llw_build_steel", { chain = true }, "Your Wall", "street", "It's on every screen in the shop window: a D-rank Gate, a whole street, and a wall. There are four hundred people behind it. They're a bit dusty. It just stood there, being a wall.{nc}", {
		{ "Go and see it", "There's one scratch on it, as long as a bus. A small boy was patting it like a horse.", { willpower = 2, name = 6, page = "A wall you built held, with four hundred people behind it." } },
		{ "Ring the old crew", "Nobody said much. Somebody said 'full steel', and then everybody had something in their eye.", { charisma = 2, relationBond = { kind = "friend", amount = 6 } } },
	}),
	w("llw_medic_1", { job = { "paramedic" } }, "One Ambulance", "clinic", "There's two calls and one of you. A man on Mill Street who can't get his breath. A woman on Tower Street who's having a baby in a lift. It's eleven minutes to either. {llMate} has the keys in.", {
		{ "Mill Street", "He got his breath. The lift opened by itself, and it was a girl. You sent flowers to an address you only knew by its lift.", { work = 4, willpower = 1 } },
		{ "Tower Street", "It was a girl. She was furious. A neighbor had sat Mill Street upright and sung to him until the next crew came.", { charisma = 1, home = 2, luck = 1, work = 2 } },
		{ "Talk one through it on the phone", "You drove to one, and delivered the other on speaker. {llMate} jumped two red lights, laughing and crying.", { intelligence = 2, work = 8, body = -6 }, { min = { intelligence = 50 } } },
	}),
	w("llw_medic_2", { job = { "paramedic", "police" } }, "After The Shift", "night", "You got everybody out tonight except one. {llMate} is sitting on the back step with two cups, and has been for some time. One's gone cold. That one's yours.", {
		{ "Sit down", "You talked about football until it got light. It was exactly the right thing to talk about.", { body = 7, charisma = 1, work = 2 } },
		{ "Go home and wake somebody up", "They made toast. They didn't ask. You told them all of it, with butter on your hands.", { home = 7, body = 3 } },
		{ "Go back in, there's another shift", "You got everybody out that night. It didn't work the way you'd hoped.", { work = 7, body = -10 } },
	}),
	w("llw_police_1", { job = { "police" } }, "Behind The Tape", "street", "An old man wants to go through your tape. His house is on the other side. So is a Gate, about the size of a wardrobe. 'I've left the gas on,' he says. He hasn't. It's her photograph.{nc}", {
		{ "Hold the tape", "He sat down on the curb. You stood by him all night. In the morning the house was there, and so was she.", { work = 5, willpower = 1 } },
		{ "Go and get it yourself", "Forty seconds. You've never run like it. She's got a very nice smile. You got a very long letter from {llBoss}.", { work = -7, agility = 1, remember = { k = "kind", what = "the old man behind the tape", where = "the wardrobe Gate" } } },
		{ "Ask a Hunter going in", "A big silent C-rank came out four hours later with a boss's horn under one arm and a photo frame under the other.", { charisma = 1, luck = 1, work = 1 } },
	}),
	w("llw_police_2", { job = { "police" }, rank = { 2, 5 } }, "One Of Ours", "hall", "It was a bad arrest. {llMate} did it. The boy's got a black eye, and he hadn't done a thing. There's a form with a box on it that says WHAT DID YOU SEE.", {
		{ "Write down what you saw", "Nobody spoke to you for a year. The boy's mother did. She brings you oranges.", { work = -12, name = 6, willpower = 3, remember = { k = "kind", what = "the boy from the bad arrest", where = "the station" } } },
		{ "'I was looking the other way.'", "You've been looking that way ever since. It's a very ordinary wall.", { work = 6, willpower = -3, charisma = -1 } },
		{ "Make {llMate} write it", "It took all night. {llMate} wrote it, and signed it, and handed in the badge with it. You still have lunch.", { charisma = 2, time = -1, work = -2 }, { min = { charisma = 52 } } },
	}),
	w("llw_news_1", { job = { "reporter" } }, "The Name", "office", "You've got it. The name of the Hunter who ran. Everyone wants it. He's a delivery man now. You found him in an hour. He opened the door, saw the badge, and just nodded, like he'd been waiting.{nc}", {
		{ "Print it", "It was the most read thing you ever wrote. He moved. You never found out where, and you could've.", { name = 12, work = 9, willpower = -2 } },
		{ "Print why he ran, not who", "Six other people wrote in. They'd all run once. There's a thing for them now, on Thursdays, with tea.", { name = 5, charisma = 2, work = 2 }, { min = { charisma = 45 } } },
		{ "Say you couldn't find him", "'You?' said {llBoss}. You looked at your shoes. A parcel came on your birthday, with no name on it. It was very well wrapped.", { work = -8, luck = 2 } },
	}),
	w("llw_news_2", { job = { "reporter" }, rank = { 2, 4 } }, "Four Minutes To Air", "office", "Four minutes to air. The Association has rung to say the leak in the south isn't a leak. You've got a man from the south on the other line. You can hear it.", {
		{ "Go with the man on the phone", "People left. Nine streets of them. Afterwards the Association said they'd always said so.", { name = 9, work = 4, trouble = 5, willpower = 1 } },
		{ "Read out both", "Half of them stayed. You've never been so sorry about being fair.", { work = 3, intelligence = 1, willpower = -1 } },
		{ "Read what they sent", "It was very smooth. You got a thank-you card. The man on the line had hung up by then.", { work = 7, charisma = -2 } },
	}),
	w("llw_lab_1", { job = { "researcher" } }, "It Hummed Back", "workshop", "It's one in the morning. You hummed, because you were tired. The crystal hummed back. Four notes. You've got no witness, no tape running, and a biscuit in your mouth.", {
		{ "Stay till it does it again", "It took eleven nights. You've got it on tape. It's flat on the third note.", { work = 8, home = -6, body = -5, intelligence = 2 } },
		{ "Write down exactly what happened", "Including the biscuit. It's the only paper of its kind with a biscuit in it. People love it.", { name = 5, intelligence = 1, work = 2 } },
		{ "Hum something back", "You didn't write that part down. You go in and say goodnight to it.", { luck = 3, willpower = 1 } },
	}),
	w("llw_lab_2", { job = { "researcher" }, rank = { 2, 4 } }, "The Man Who Pays", "office", "The man who pays for the lab has read your report. He'd like it to say 'safe'. It says 'probably'. He's put a new microscope on the bench. It still has the ribbon on.", {
		{ "'Probably' stays", "He took it back. You could see the clean square on the bench for years.", { work = -6, willpower = 2, name = 4 } },
		{ "Do the tests that would make it 'safe'", "It took a year, and it turned out to be 'mostly'. He kept his side of it. You kept the ribbon.", { intelligence = 3, time = -1, home = -4, work = 4 } },
		{ "Type 'safe'", "It's a really beautiful microscope. You don't like what's in it.", { means = 1.5, work = 6, trouble = 14 } },
	}),
	w("llw_desk_1", { job = { "assoc_staff" } }, "Number Four Hundred And Six", "hall", "The license queue is four hundred long. Number four hundred and six is a grandmother. She came up as an E. She'd like to know, please, if there's an upper age.", {
		{ "There isn't. Stamp it.", "She does the low Gates, on Mondays, with a stick. You've been sent a photo. She's standing on something.", { luck = 2, name = 3, work = -2 } },
		{ "Ask what she wants it for", "'My grandson's going in. I'm not going to do anything. I'm only going to be there.' You found her a job on the gate. The other sort of gate.", { charisma = 2, work = 3 } },
		{ "Find an upper age", "There's always something, in the small print. She thanked you for looking. That was the worst bit.", { work = 5, willpower = -1 } },
	}),
	w("llw_desk_2", { job = { "assoc_staff" }, rank = { 2, 5 } }, "Two Stamps", "office", "There's one Gate and two guilds. The big one has sent a hamper. It's got a ham in it. The small one has sent a girl of nineteen, in a borrowed coat, with all of the right forms.", {
		{ "The girl", "They closed it in nine hours and cried in your corridor. The ham went back. It was a very good ham.", { work = -4, name = 5, remember = { k = "kind", what = "the girl in the borrowed coat", where = "the license desk" } } },
		{ "The big guild", "It was closed by lunch, with no fuss at all. You had sandwiches for a week.", { work = 7, trouble = 5 } },
		{ "Make them share it", "They hated every minute. There's a wedding next month.", { charisma = 2, time = -1, luck = 1 }, { min = { charisma = 48 } } },
	}),
	w("llw_crew_1", { job = { "collection_crew" } }, "The Good Seam", "gate_street", "There's a seam of blue in the wall as thick as your arm. You've got nine minutes, and the bags are full. {llMate} has already emptied out the water and the first aid.{nc}", {
		{ "Fill the space", "Eight minutes and forty seconds. It bought {llMate} a car. You were all very thirsty.", { means = 1.2, body = -6, luck = -1 } },
		{ "Put the water back in", "On the way out somebody needed it. {llMate} hasn't said so. {llMate} packs the bags now, and there's always water.", { work = 5, willpower = 1 } },
		{ "Mark the wall for the next crew", "A chalk arrow, and a smile. The next crew bought you all supper. It's a thing now, the arrow.", { charisma = 2, work = 2, luck = 1 } },
	}),
	w("llw_hunt_1", { job = { "freelance_hunter", "guild_hunter", "elite_guild" } }, "The Birthday", "hunter_office", "The team's going in on Saturday. It's a good Gate, a clean one, and good money. Saturday's {llKin}'s birthday. {llKin} said 'oh, don't worry about it', in that voice.{nc}", {
		{ "Go in", "You rang from the tape. They could all hear it closing behind you. 'Happy birthday,' you said, and somebody dropped a plate.", { means = 1, work = 6, home = -8, name = 3 } },
		{ "Send somebody in your place", "She was only a rank below. She came back with a scar and a promotion. You came back with cake.", { home = 9, work = -5, remember = { k = "kind", what = "who went in for you", where = "the Saturday Gate" } } },
		{ "Do both, and be late for both", "You arrived at nine with a horn in your hair. They'd kept the candles. You blew out two by breathing.", { means = 0.5, home = 4, body = -8, charisma = 1 } },
	}),
	w("llw_hunt_2", { job = { "hunt" }, age = { 22, 60 } }, "The Photograph In The Locker", "hall", "The new one's got the locker next to yours. There's a picture of two kids in it, and a drawing of a monster with a smile. 'They think I'm a postman,' the new one says.", {
		{ "'Tell them.'", "They told them. The next drawing had a sword in it, and you.", { charisma = 2, home = 3, work = 1 } },
		{ "'Keep it that way.'", "There's a real postman's bag in that locker now. It's got the potions in it.", { willpower = 1, work = 3 } },
		{ "Say nothing, and stand on their left", "It's the bad side. You've stood on it ever since. They've never asked.", { work = 5, body = -3, remember = { k = "kind", what = "the postman", where = "the locker room" } } },
	}),
	w("llw_agent_1", { job = { "assoc_surveillance" } }, "The Quiet One", "alley", "You've followed him for a month. He robbed a Gate team. He also takes his mom to the baths every Sunday and carries the towels. It's Sunday. He's seen you. He's holding up two fingers: two hours?", {
		{ "Give him the two hours", "He walked out, dried his hands, and held them out. She thinks you're a friend from work.", { charisma = 2, work = 2, willpower = 1 } },
		{ "Take him now", "It was all done properly. She waited at the baths until they shut.", { work = 7, willpower = -1 } },
		{ "Sit with her while he runs", "She told you everything he'd ever done wrong. It was four pages. She'd been waiting for somebody to ask.", { intelligence = 2, name = 5, time = -1, work = 3 }, { min = { intelligence = 55 } } },
	}),
	w("llw_none", { job = { "any" }, age = { 23, 58 } }, "The Bus Goes Past", "bus", "The bus goes past your stop. You could've pressed the bell. You watch work go by, with {llMate} on the steps, looking at the time. The sea's at the end of this line.", {
		{ "Ride it to the end", "There were four people on the whole beach. You had chips. Nobody died. You rang in from a phone box that smelled of dogs.", { body = 9, work = -5, luck = 1 } },
		{ "Get off at the next stop, and run", "You were six minutes late. {llMate} had put your coat on your chair.", { work = 2, agility = 1 } },
		{ "Take {llKin} to the end of the line on Sunday", "You did it properly, with a flask. It was a lot colder. It was better.", { home = 7, time = -1 } },
	}),
}
