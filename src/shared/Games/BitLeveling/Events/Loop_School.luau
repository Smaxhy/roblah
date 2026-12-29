--[[
	THE SCHOOL YEARS (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them). The work bar
	is called School until 18: what's chosen here moves the marks, and the marks decide the last
	summer (lls_results, at 18: life.loops.marks), which opens or shuts the desks and the lecture
	halls. Nothing here hurts anyone. Every good mark costs an evening somewhere.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function c(id: string, age: { number }, title: string, art: string, text: string, choices: { any }, more: any?): any
	local when: any = { age = age }
	for k, v in more or {} do
		when[k] = v
	end
	return K.card(id, "work", when, art, title, text, choices)
end

return {
	c("lls_glue", { 5, 7 }, "The Good Scissors", "school", "There's one pair of scissors in the class that really cuts. Today you got to them first. The girl beside you is making a crown, and hers are chewing the paper.", {
		{ "Finish yours, then hand them over", "Your crown went on the wall. Hers was finished at the bell, and she wore it all the way home.", { work = 3, luck = 1 } },
		{ "Make one crown between you", "It was too big for either of you. You wore it together, one head at each side, till lunch.", { charisma = 1, work = -2, home = 2 } },
	}),
	c("lls_peg", { 5, 7 }, "Peg Nineteen", "school", "Every coat peg has a picture over it, so you know which is yours. The lion's gone. The rocket's gone. What's left is peg nineteen, and peg nineteen is a potato.", {
		{ "Be the potato", "By summer there was a Potato Club. It had nine members and a song.", { charisma = 2, work = -2 } },
		{ "Swap with the boy who's got the spoon", "He'd been hoping that somebody would ask. You both went home thinking you'd won.", { luck = 1, home = 1 } },
		{ "Draw a crown on it", "The teacher pretended not to see. It's the King Potato now. People have to ask.", { intelligence = 1, willpower = 1, work = -1 } },
	}),
	c("lls_tooth", { 5, 7 }, "The Wobbly One", "school", "Your front tooth has wobbled since Monday. The whole class has had a go of it. Now, right in the middle of the story, it comes out in your hand.", {
		{ "Hold it up", "They clapped. The story stopped. You could put a straw through the hole, and you showed the postman.", { charisma = 2, work = -3 } },
		{ "Shut your hand, and listen", "It was a very good story, and you know how it ended. You told them about the tooth at home, in the dark, quietly.", { work = 3, home = 2, charisma = -1 } },
		{ "Give it to the girl who hasn't lost one yet", "She kept it in a matchbox. Hers came out in June, and she gave you that one. It seemed fair.", { luck = 1, charisma = 1, home = -1 } },
	}),
	c("lls_show", { 5, 8 }, "Something Interesting", "school", "Tomorrow everybody has to bring something interesting, and say what it is. You've got a stone. It's a very good stone. The boy opposite is bringing a real Hunter's glove.", {
		{ "Bring the stone", "You said where it came from, and how old it was, and what it had seen. You may have made some of it up. Nobody asked about the glove.", { charisma = 2, intelligence = 1, time = -1 } },
		{ "Bring {llKin}", "You held hands at the front. Everybody wanted to know one thing: could {llKin} whistle? The answer was yes.", { home = 4, work = -1 } },
		{ "Say you forgot, and look at the glove", "It was far too big for him. It had a burn on one finger. You thought about that finger for a week.", { willpower = 2, work = -2 } },
	}),
	c("lls_play", { 6, 9 }, "The Back Of The Horse", "school", "The parts for the play are up. The boy next to you is the king. You're in it too. You're the back half of his horse, and the front half isn't talking to you.", {
		{ "Be a very good back half", "You kicked on just the right line. Somebody's uncle laughed so much that he had to be taken outside.", { work = 3, charisma = 1, time = -1 } },
		{ "Learn the king's lines as well", "On the night he forgot the second one. The horse told him. Nobody minded. They thought it was that sort of a play.", { intelligence = 2, work = 2, home = -2 } },
		{ "Wave the tail at everyone from home", "They'd come to see you, and they couldn't. Then the tail went round and round and round, and they knew.", { home = 4, work = -3 } },
	}),
	c("lls_read", { 6, 8 }, "The Yellow Books", "school", "The class reads by colour. Red is easy. Yellow is hard. Your friend is on red. The teacher says you can move up to yellow, at the other table, by the window.", {
		{ "Move to the yellow table", "The books had whole chapters. The window looked straight at the red table, where they were laughing about something.", { work = 7, intelligence = 1, relationBond = { kind = "friend", amount = -6 } } },
		{ "Stay with your friend", "You read every red book twice, in funny voices. The teacher sighed, and let you.", { work = -3, charisma = 1 } },
		{ "Ask to take yellow books home", "One a week, in a plastic bag. You read them under the blanket with a torch and yawned at everybody.", { work = 4, vitality = -1 } },
	}),
	c("lls_zero", { 7, 10 }, "Nought Out Of Ten", "school", "You got nought in spelling. Not one. Nought. It has to be signed at home, and it's folded so small in your pocket that it's nearly gone.", {
		{ "Put it on the kitchen table", "{llKin} looked at it for a long time. Then you did ten words a night with biscuits as prizes. You still can't see a biscuit without spelling it.", { work = 5, home = 3, time = -1 } },
		{ "Sign it yourself", "You spelled their name wrong. The teacher kept a very straight face and rang home that night.", { work = -3, home = -4, agility = 1 } },
		{ "Swap it for chores", "'I'll wash up for a month.' They signed it. It was a long month, but nobody ever mentioned it again.", { home = 4, work = -2 } },
	}),
	c("lls_hamster", { 7, 10 }, "Whose Turn Is It", "school", "The class hamster comes home with somebody every holiday. It's your turn. It's also the week of the big project, and Captain Seeds only wakes up at night.", {
		{ "Watch him all week", "You wrote down everything he did. It was mostly running. You know a great deal about running now.", { work = -3, home = 3, luck = 1 } },
		{ "Do your project about him", "'Where Does He Think He's Going?' got the only gold star of the term. He slept through the ceremony.", { work = 5, vitality = -1, time = -1 } },
		{ "Give your turn away", "Your project was very tidy. Captain Seeds learned to open his own door at somebody else's house, and it was all anyone talked about.", { work = 5, charisma = -1 } },
	}),
	c("lls_seat", { 8, 12 }, "The New Seat", "school", "The teacher has moved you to the front, next to a boy who hums. He isn't doing it on purpose. It's always the same song.", {
		{ "Learn to work through it", "By spring you could do sums in a thunderstorm. You caught yourself humming in the bath.", { work = 4, willpower = 1 } },
		{ "Hum along", "You got moved to the back. Together. The back row had never been so good.", { work = -4, charisma = 2 } },
		{ "Ask what the song is", "It was what his gran sang. She'd lost the words. You found them in the library, and wrote them out for her.", { intelligence = 1, home = 2, time = -1 } },
	}),
	c("lls_copy", { 9, 13 }, "Can I See Yours?", "school", "Ten minutes before the bell, {llPal} hasn't done the maths. {llPal} was up all night with a sick cat. That's true, you heard it through the phone.", {
		{ "Let {llPal} copy", "You both got nine out of ten, with the same one wrong. The teacher noticed the same one.", { work = -3, relationBond = { kind = "friend", amount = 8 } } },
		{ "Explain it, fast", "You got through half of it. It turns out you only really know a thing when you've said it out loud to someone panicking.", { work = 3, relationBond = { kind = "friend", amount = 3 }, time = -1 } },
		{ "Say no", "You were right. It didn't feel like being right usually feels. The cat got better on its own.", { work = 4, relationBond = { kind = "friend", amount = -8 } } },
	}),
	c("lls_teacher", { 10, 14 }, "Mr Baek Stays Late", "school", "Mr Baek stays late on Tuesdays for anyone who's lost. Nobody goes. You walk past and he's there on his own, with the kettle on and two cups out.", {
		{ "Go in", "It was fractions, then football, then why he became a teacher. You went every Tuesday after that. He bought a third cup in case.", { work = 7, home = -3 } },
		{ "Send somebody who needs it more", "You pushed a boy from the back row through the door. He's a surveyor now. He still doesn't know it was you.", { charisma = 1, luck = 1, work = -1 } },
		{ "Wave, and go home for supper", "He waved back with a biscuit. Supper was good, and warm, and everyone was in.", { home = 5 } },
	}),
	c("lls_low1", { 9, 13 }, "They've Rung Home", "home", "The school rang. {llKin} is sitting at the table with their coat still on. 'They say you look out of the window all day,' they say. 'What's out there?'", {
		{ "'Nothing. I just can't do it.'", "It was quiet, and then it was all right. You did sums together on the backs of envelopes until they went in.", { work = 9, home = 2, time = -1 } },
		{ "'The bins. There's a fox.'", "They laughed before they could stop. You got moved away from the window. The fox was told goodbye.", { work = 4, home = 4 } },
		{ "Promise, and mean it", "You did mean it. It lasted till about Thursday.", { home = 3, work = 1 } },
	}, { low = 36, prio = 4 }),
	c("lls_job", { 13, 16 }, "Saturday Shop", "market", "The corner shop needs somebody on Saturdays. It's stacking, sweeping, and being told where the beans go. It's your own money. It's also the only morning you ever have.", {
		{ "Take it", "You know where the beans go. You know who buys one egg. You bought your own shoes that winter, and walked differently in them.", { money = 2, work = -4, charisma = 1 } },
		{ "Use the mornings to catch up", "It was very quiet in the library on Saturdays. The librarian started keeping the chair by the heater for you.", { work = 7 } },
		{ "Sleep", "You'd forgotten what it was like. You grew two centimetres by April.", { body = 6, vitality = 2 } },
	}),
	c("lls_cheat", { 13, 17 }, "The Photograph", "school", "Somebody has a picture of Friday's paper. It's going round the back rows for nothing. 'It isn't stealing,' they say. 'It was just lying there.'", {
		{ "Look at it", "You got ninety-four. You'd have got sixty. For weeks you waited for somebody to say so, and nobody did, and that was worse.", { work = 6, home = -3, willpower = -1 } },
		{ "Don't look, and say nothing", "You got sixty-one. It was your sixty-one. You were strangely fond of it.", { work = 1, willpower = 2 } },
		{ "Tell the teacher the paper's out", "They wrote a new one overnight, and it was harder. Everybody knew. Nobody sat by you till summer, except one.", { work = 3, charisma = -2, willpower = 2, remember = { k = "kind", what = "the one who sat by you", where = "school" } } },
	}),
	c("lls_trip", { 14, 17 }, "The Only Seat", "bus", "One seat is left on the science trip. {llPal} wants it. So do you. It's a whole day at the Mana lab, and only one of you could ever get in there again on your own.", {
		{ "Take the seat", "You held a crystal through a glove. A researcher asked your name, and wrote it down. {llPal} asked about it once, and listened to all of it.", { work = 6, intelligence = 2, relationBond = { kind = "friend", amount = -8 } } },
		{ "Give {llPal} the seat", "{llPal} brought you back a leaflet, a pencil, and every single thing that was said. They talked till the street lights came on.", { relationBond = { kind = "friend", amount = 14 }, work = -2 } },
	}),
	c("lls_subject", { 14, 16 }, "Pick One", "school", "The form has two boxes. One is the subject you're good at. The other is the one you like. You've been holding the pen so long that it's warm.", {
		{ "Tick the one you're good at", "Top of the class by Christmas. You've never once thought about it on a Sunday.", { work = 8, setFlags = { "lls_good_at" } } },
		{ "Tick the one you like", "You were bad at it for a year. You did it on Sundays. One day somebody asked you how it's done.", { work = -3, luck = 1, willpower = 2, setFlags = { "lls_liked" } } },
	}),
	c("lls_low2", { 14, 17 }, "The Small Office", "school", "It's just you and Mr Baek, and a chair that's too low. He doesn't shout. He slides your marks across like a bill in a cafe. 'I can get you through,' he says. 'You'd hate every minute.'", {
		{ "'All right. Get me through.'", "You did hate every minute. Six till eight, all winter. He brought soup in a flask, and hated it too.", { work = 14, home = -4, vitality = -2 } },
		{ "'What if I'm just not that?'", "He thought about it properly. 'Then we'd better find out what you are,' he said. He got you a week in a workshop.", { work = 3, strength = 2, agility = 1, setFlags = { "lls_workshop" } } },
		{ "Leave quietly", "He held the door for you. You heard him sit down again after. The flask was already on the desk.", { work = -3, home = 2, willpower = -1 } },
	}, { low = 36, prio = 4 }),
	c("lls_party", { 15, 17 }, "Friday Before Monday", "street", "The biggest exam of the year is on Monday. The biggest party of the year is on Friday. {llPal} is at your door in a clean shirt. 'Two hours,' {llPal} says. Nobody has ever stayed two hours.", {
		{ "Go", "You stayed six. You danced on a wall. On Monday you remembered every song and one date in history.", { work = -6, relationBond = { kind = "friend", amount = 10 }, charisma = 2 } },
		{ "Two hours exactly", "You left in the middle of the best song. You could hear it nearly all the way home.", { work = -1, relationBond = { kind = "friend", amount = 4 }, willpower = 1 } },
		{ "Stay in", "You knew every answer on Monday. On Tuesday they all had a joke that began on a wall.", { work = 6, relationBond = { kind = "friend", amount = -5 } } },
	}),
	c("lls_help", { 16, 17 }, "The Evening Timetable", "home", "The last year has a timetable, and you've stuck it to the wall. {llKin} has just started something new too, and needs you on the evenings it says REVISION in capitals.", {
		{ "Put home on the timetable", "You wrote HOME over the capitals, twice a week. It went in with everything else, and some things fell out.", { home = 8, work = -5 } },
		{ "Keep the evenings", "They managed. You heard them managing, through the wall. You learned the whole of chemistry to that sound.", { work = 8, home = -6 } },
		{ "Do both, badly", "You revised at the sink. There's soap on page forty to this day.", { work = 2, home = 3, body = -7 } },
	}),
	-- (its answer goes in at 18: life.loops.marks is written when it's dealt)
	c("lls_results", { 18, 19 }, "The Envelope", "home", "It's thin. You were told thick was good. Your name is {llMarks}. {llKin} is pretending to clean a window that was clean already. 'Well?' says the window.", {
		{ "Go to university", "You got a room with a sink in it and a neighbour who sings. {llKin} waved until the train was a dot.", { means = -2, home = -5, setFlags = { "ll_student" }, schedule = { event = "lls_uni", inYears = 1 } }, { min = { intelligence = 35 } }, "Three years. It opens the desks." },
		{ "Get to work", "You had a pay slip by the end of the month. You kept the first one. It's still in a book somewhere.", { money = 6, work = 3, setFlags = { "ll_worker" } } },
		{ "Take the year to look around", "You did eleven things. You were bad at eight. {llKin} wrote the other three on the fridge.", { luck = 3, charisma = 1, home = 3 } },
	}, { prio = 50 }),
	c("lls_uni", { 18, 25 }, "The Reading List", "school", "The reading list is nine pages. The rent for the room with the sink is due. There's a job at the bar till two, and lectures at nine. You can't be good at all three.", {
		{ "Read everything", "You ate a lot of rice. You could argue with anybody about anything, and did.", { intelligence = 4, means = -1, setFlags = { "lls_first" } } },
		{ "Work the bar", "You learned to carry six glasses and to tell who's sad. The nine pages became three.", { charisma = 3, money = 5, body = -5 } },
		{ "Join everything", "Choir, chess, the paper, a protest, a different protest. Half of the people you know, you met that year.", { charisma = 2, luck = 2, work = -4, addRelation = { kind = "friend", bond = 62, age = { 18, 23 } } } },
	}, { chain = true }),
}
