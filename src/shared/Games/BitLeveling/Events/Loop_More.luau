--[[
	THE LIFE'S LOOPS: MORE OF THEM (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them). Six ways to ask for
	a post were everything every life had: now there are eighteen, and nobody hears one again before the others are used
	up. And other ways to meet somebody, to move in, and to be asked at 35, 50 and 65 what it's been for.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function rev(id: string, when: any, title: string, art: string, text: string, choices: { any }): any
	when.review = true
	return K.card(id, "review", when, art, title, text, choices)
end
local function turn(id: string, at: number, when: any, title: string, art: string, text: string, choices: { any }): any
	when.age = { at, at + 8 }
	when.notFlags = { "ll_turned_" .. at }
	for _, c in choices do
		c[3].setFlags = c[3].setFlags or {}
		table.insert(c[3].setFlags, "ll_turned_" .. at)
	end
	return K.card(id, "turn", when, art, title, text, choices)
end
local SINGLE = { "ll_single", "ll_match" }

return {
	-- ── the post is open ──
	rev("llw_rev_7", {}, "The Night The River Came In", "night", "The river's in the building, and nobody can get home. Forty people, one kettle, and {llBoss} asleep on a desk. {llNext} is open, and everybody here knows it. Somebody has to say who sleeps where.", {
		{ "Take charge", "By midnight there was a rota, a soup, and a song. {llBoss} had been awake the whole time, with one eye.", { act = "review", odds = 0.15, charisma = 1, body = -3 } },
		{ "Let {llMate} do it, and carry sandbags", "{llMate} was very good at it. You were very wet. Someone wrote down both.", { act = "review", strength = 1, body = -4 } },
		{ "Swim for bread", "You came back with nine loaves over your head. They never did give you the post that night. They gave you three cheers.", { act = "stepaside", agility = 1, name = 6 } },
	}),
	rev("llw_rev_8", {}, "The Answers", "school", "There's a written test for {llNext}. Sixty questions, on a Monday. On Sunday night something comes under your door, in {llMate}'s writing. It's the answers. All sixty.", {
		{ "Burn it, and study", "You were up till four. You got fifty-one of them by yourself. You know which fifty-one.", { act = "review", odds = 0.06, intelligence = 2, body = -3 } },
		{ "Use them", "Sixty out of sixty. {llMate} got sixty as well. You'll be looking at each other for years.", { act = "review", odds = 0.25, trouble = 8, willpower = -1 } },
		{ "Show {llBoss} the paper", "'That's the wrong test,' said {llBoss}. They were the wrong answers. {llMate} had got them from somebody as a joke. Nobody laughed but the three of you.", { act = "review", odds = 0.02, charisma = 1, work = 3 } },
	}),
	rev("llw_rev_9", {}, "Two Weeks In The Chair", "office", "Before they say who'll be {llNext}, they let you try it. Two weeks. {llMate} gets the two weeks after. On the first day the phone rings, and it's everybody.", {
		{ "Answer all of it", "You slept there twice. At the end of it, the pile was gone, and so was your voice.", { act = "review", odds = 0.18, home = -8, body = -4 } },
		{ "Pick three things and do them well", "The rest of it turned out not to matter. It took {llBoss} a while to see that that was the trick.", { act = "review", odds = 0.1, intelligence = 1 } },
		{ "Leave {llMate} a note on how it works", "It was four pages, with a drawing. {llMate}'s two weeks went beautifully. {llMate} told everybody why.", { act = "stepaside", work = 7, charisma = 1 } },
	}),
	rev("llw_rev_10", { rank = { 2, 9 } }, "The Branch By The Sea", "hunter_riverside", "{llNext}, yes. But it's at the branch by the sea, for a year. There's one other person there, and a stove, and a gull who comes inside. {llKin} reads the letter twice and puts it down very flat.", {
		{ "Go, and write every week", "Fifty-two letters. You got fifty-three back. You can gut a fish now, and you know what the gull's called.", { act = "review", odds = 0.3, home = -8, luck = 1 } },
		{ "Take {llKin} along", "They said it'd be dull. They ran the whole village by spring.", { act = "review", odds = 0.1, home = 6, means = -0.8 } },
		{ "'Ask me for something nearer.'", "They did, in the end, and it was smaller. You walked to it every day, and home for lunch.", { act = "stepaside", home = 8 } },
	}),
	rev("llw_rev_11", {}, "The Man At The Counter", "market", "He's been shouting for an hour, and he's got a point. Nobody can get near him. {llBoss} looks along the row. 'Whoever sorts that out,' says {llBoss}, 'can be {llNext}. I mean it. I'll sign it now.'", {
		{ "Bring him a chair", "He sat down before he'd noticed. It's hard to shout sitting down. It was about his mother's ring. You found it in the drain.", { act = "review", odds = 0.2, charisma = 2 }, { min = { charisma = 40 } } },
		{ "Shout back", "You both got very loud, and then you both got the giggles. He sends a card at New Year.", { act = "review", odds = -0.02, willpower = 1, name = 3 } },
		{ "Do what he's asking for", "It wasn't allowed. It was right. It took nine minutes. They wrote a new rule, and it's got your name on it, in small letters.", { act = "review", odds = 0.08, work = -3, luck = 1 } },
	}),
	rev("llw_rev_12", { rank = { 1, 6 } }, "Hands Up", "office", "This time {llBoss} isn't choosing. You all are. {llNext}: a show of hands, in the canteen, at noon. {llMate} has brought donuts. You've had since eight this morning to think of something.", {
		{ "Ask everyone what's wrong, and write it down", "You'd got four pages by noon. You read them out. You never did get to the bit about yourself.", { act = "review", odds = 0.2, intelligence = 1 } },
		{ "Bring better donuts", "It got out of hand. There was a cake in the shape of the building. People voted with their mouths full.", { act = "review", odds = 0.06, means = -0.3, luck = 1 } },
		{ "Put your own hand up for {llMate}", "So did everybody, then. {llMate} sat there with jam on their chin. 'I only brought donuts,' they said.", { act = "stepaside", charisma = 2, work = 5 } },
	}),
	rev("llw_rev_13", { rank = { 3, 9 } }, "What You Found In The Safe", "office", "You were only looking for the stamp. It's a letter to {llBoss}, nine years old. {llBoss} once did something, and somebody else paid for it. {llNext} gets decided on Friday. {llBoss} has just come in, and has seen the safe.", {
		{ "Put it back, and say you've read it", "{llBoss} sat down. Then {llBoss} picked up the phone, and rang somebody they should have rung nine years ago. It took all of Friday.", { act = "review", odds = 0.1, willpower = 2, remember = { k = "kind", what = "who you gave nine years back to", where = "work" } } },
		{ "'Friday, then.'", "You didn't say another word. You got it. {llBoss} has never once turned their back to you since.", { act = "review", odds = 0.45, trouble = 12, charisma = -2 } },
		{ "Find the one who paid for it", "She sells flowers. She read it standing in the shop. 'So I wasn't mad,' she said. She wouldn't let you pay for the tulips, ever.", { act = "stepaside", luck = 2, home = 3, remember = { k = "kind", what = "the one who wasn't mad", where = "the flower shop" } } },
	}),
	rev("llw_rev_14", { gates = true }, "Halfway Through The Question", "gate_street", "'And where do you see yourself in five...' says {llBoss}, and the siren goes. It's close. The window's gone blue. {llBoss} is under the table with your papers. {llNext} can wait. There's thirty people on this floor.", {
		{ "Get the floor out first", "You went up the stairs twice. At the bottom {llBoss} was counting heads, with your papers still in one hand. 'In five years,' said {llBoss}. 'Here, I should think.'", { act = "review", odds = 0.25, body = -5, name = 4 } },
		{ "Get {llBoss} out", "You pulled them out by the tie. They've still got the tie. It's a lot longer than it was.", { act = "review", odds = 0.12, strength = 1 } },
		{ "Finish the answer", "You said it to the table. It was quite a good answer. The team went past the window, upside down, on a rope.", { act = "review", odds = -0.05, willpower = 2 } },
	}),
	rev("llw_rev_15", { rank = { 2, 9 } }, "Nobody Else Applied", "office", "{llNext} is yours if you want it. You're the only one who's put in. The last one left after a month. The one before left after a week. The chair's very nice. It's got a small burn on the arm.", {
		{ "Take it, and find out why", "It was the boiler. It sang, in the wall, at four o'clock, in a voice. You got a man in. You've been there ever since.", { act = "review", odds = 0.35, intelligence = 1, body = -3 } },
		{ "Ring the last three first", "They all said the same thing: 'Nobody ever says thank you.' So you went in on the first day and said it, to all of them.", { act = "review", odds = 0.3, charisma = 2, time = -1 } },
		{ "Leave it for somebody braver", "It was {llMate}. {llMate} loves it. {llMate} says the chair hums.", { act = "stepaside", home = 3, body = 2 } },
	}),
	rev("llw_rev_16", { rank = { 2, 9 } }, "Two Phones Ringing", "street", "It's the other place. They want you as {llNext}, tomorrow, and could you please say yes before lunch. Your other pocket's ringing as well. That one is {llBoss}. {llBoss} has never rung you before.", {
		{ "Answer {llBoss}", "'Don't,' said {llBoss}. 'Whatever they've said. Don't.' It was the nicest thing that {llBoss} ever said to anybody.", { act = "review", odds = 0.22, work = 4 } },
		{ "Hold both phones together", "They got on very well. It turned out they'd been at school together. You had a sandwich and waited.", { act = "review", odds = 0.08, luck = 1, raise = 0.06 } },
		{ "Let them both ring", "You sat on a wall in the sun for an hour. Nobody knew where you were. You'd forgotten how big the sky is.", { act = "stepaside", body = 8, home = 3 } },
	}),
	rev("llw_rev_17", {}, "Paper Hats", "hall", "It's the staff party. Everybody's got a paper hat on. {llBoss} taps a glass. 'I've put a name in one of the crackers,' says {llBoss}. 'For {llNext}.' There are sixty crackers. {llMate} has gone very pale.", {
		{ "Pull yours", "It had a whistle in it. So did the next. You pulled nineteen crackers, and so did everyone. It was all over the floor in the end, and it was a fair fight.", { act = "review", luck = 1 } },
		{ "'That's no way to choose. Ask us.'", "You could hear the hats rustle. {llBoss} took theirs off. They asked every single person, by name, and it took till two.", { act = "review", odds = 0.12, willpower = 2 }, { min = { willpower = 40 } } },
		{ "Give {llMate} your cracker", "It wasn't in that one either. It had never been in any. {llBoss} had just wanted to see who'd do what.", { act = "review", odds = 0.16, charisma = 1 } },
	}),
	rev("llw_rev_18", { rank = { 2, 7 } }, "Who'll Do Yours?", "workshop", "'You'd be {llNext} tomorrow,' says {llBoss}, 'if there was anyone who could do what you do now.' There's nobody. You've made sure of that, for years, without quite meaning to. There's one month.", {
		{ "Teach {llMate} everything", "Every trick. Even the one with the spoon. By the end of it they did it better than you, and you were surprised that it was all right.", { act = "review", odds = 0.25, charisma = 1, work = 2 } },
		{ "Write it all down in a book", "Two hundred pages. Nobody's read it. It's holding up the short leg of the table, and it's been a great help.", { act = "review", odds = 0.05, intelligence = 2 } },
		{ "'Then I'll stay where I am needed.'", "You said it proudly. Then you heard it. You've been teaching the new ones on Fridays since.", { act = "stepaside", work = 6 } },
	}),

	-- ── whose door (llh_match: one of three, by what this player has met: LifeHome) ──
	K.card("llh_match_2", "home", { chain = true }, "home", "Water Coming In", "The ceiling has come down at {llWho}'s. Nobody's hurt. {llWho} is standing in your hall with a fern, a wet cat and one shoe. 'It's just till they fix the roof,' they say. It's a very old roof. Nobody has ever fixed it.", {
		{ "'Put the fern by the window'", "The roof was mended in June. Nobody mentioned it. The fern has its own shelf now, and so has the cat.", { act = "movein", home = 12, means = -0.5 } },
		{ "Help them find a place nearby", "It's nine doors down. You can see each other's lights. You carried the cat, and it has never forgiven you.", { act = "friends", willpower = 1, setFlags = { "ll_single" } } },
	}),
	K.card("llh_match_3", "home", { chain = true }, "station", "Six Hundred Miles", "{llWho} has been offered a job. It's a good one, and it's six hundred miles away. They've got until the train goes to say yes. You're both on the platform with one coffee. 'Say something,' says {llWho}. 'Anything. Say something about the coffee.'", {
		{ "'Don't go. Or I'll come too.'", "You said it at the same time as the whistle, so they made you say it again. The job went to somebody called Keith. You've still got the cup.", { act = "movein", home = 12, means = -1 } },
		{ "'It's the best coffee I've ever had. Go.'", "They waved till the bend. There's a letter every month, and there's always something wrong with the coffee there.", { act = "friends", willpower = 1, setFlags = { "ll_single" } } },
	}),

	-- ── somebody new ──
	K.card("llh_meet4", "home", { age = { 22, 56 }, partner = false, notFlags = SINGLE, prio = 1 }, "home", "The Song Through The Wall", "Somebody has moved in next door, and they sing. They only know half of one song. They've been stuck on the same line for a week. You know the next line. It's two in the morning, and you're in the bath.", {
		{ "Sing it", "It went very quiet. Then, through the tiles: 'THANK you.' There was a knock in the morning. They'd brought the towel you'd dropped out of the window.", { act = "meet", luck = 1 } },
		{ "Put the words under their door", "They learned all of it, and then they learned another one. You sleep very well. You've never met them.", { charisma = 1, body = 3 } },
	}),
	K.card("llh_meet5", "home", { age = { 24, 62 }, partner = false, notFlags = SINGLE, prio = 1 }, "hall", "The Wrong Funeral", "You've been crying for twenty minutes when you see the name on the flowers. It's the wrong funeral. The person beside you is holding your hand. They lean over. 'I'm here by mistake as well,' they whisper. 'I didn't like to get up.'", {
		{ "Stay for the sandwiches", "You told each other about the people you'd meant to cry for. You were the last two to leave, and the widow gave you the cake.", { act = "meet", sanity = 2 } },
		{ "Get up, very quietly", "The chair made a noise like a goose. You never found out who they were. You smile about it at real ones.", { agility = 1, home = -1 } },
	}),
	K.card("llh_meet6", "home", { age = { 20, 50 }, partner = false, notFlags = SINGLE, prio = 1 }, "gate_street", "The Same Blanket", "The siren's been off for an hour, and they're letting people go home. You and somebody you don't know have been under one blanket on the curb since three. Neither of you has said a word. Neither of you is getting up.", {
		{ "'Breakfast?'", "It was the best bad breakfast in the city. They told you their name over the second egg.", { act = "meet", body = 2 } },
		{ "Leave them the blanket", "You looked back from the corner. They'd looked back as well. Then a bus went past, and it was a long one.", { charisma = 1, home = -2 } },
	}),

	-- ── thirty-five ──
	turn("llt_35_hunt2", 35, { hunter = true, prio = 2 }, "The Hunter On The Cereal Box", "market", "It's you. On a cereal box. You said yes to something two years ago, and there you are, pointing, with very white teeth. A little girl in the shop looks at the box, and at you, and at the box. 'You're smaller,' she says.", {
		{ "'The box is for sale. I'm not.'", "You rang them up, and paid to have your face taken off. It was expensive. Now you're just a shape with a question mark. It sells better.", { means = -1, willpower = 3, home = 6, setFlags = { "llt_noface" } } },
		{ "Be as good as the box", "You cut it out and stuck it on the mirror. You got up at five for three years. She'd have to look twice now.", { strength = 3, name = 8, body = 4, home = -6, act = "first work", setFlags = { "llt_all_in" } } },
		{ "Give her your gloves", "She wears them to school. They come up to her shoulders. You went home in the cold with your hands in your pockets, and you felt ten feet tall.", { charisma = 2, home = 8, luck = 1, act = "first home", setFlags = { "llt_gloves" } } },
	}),
	turn("llt_35_hunt3", 35, { hunter = true, prio = 2 }, "The Gate That Was Nice", "hunter_riverside", "You went in with a sword out. It's a beach. It's warm, there's nothing in it, and it shuts in an hour. The team's taken their boots off. You've done this for half your life, and nobody has ever asked what you'd do if there was nothing to fight.", {
		{ "Swim", "You'd forgotten you could float. You take one day a week for it now, in the cold sea at home, and you come back to work with salt in your ears.", { body = 14, luck = 2, work = -4, act = "first body", setFlags = { "llt_swim" } } },
		{ "Keep watch. Somebody should.", "There was a crab. You watched that crab for an hour. You got everyone out with two minutes to spare, and they've followed you anywhere since.", { name = 8, willpower = 3, home = -4, act = "first work", setFlags = { "llt_all_in" } } },
		{ "Ring home from the beach", "There's no signal in a Gate. You rang from the tape instead, with sand in the phone. You said all of it. There was a long quiet, and then somebody asked what time you'd be back.", { home = 16, charisma = 1, act = "first home", setFlags = { "llt_called" } } },
	}),
	turn("llt_35_any2", 35, { prio = 1 }, "You, At Seventy", "bus", "The old person across the aisle has your nose. They've got your bad knee, and your bag, and they're doing your crossword, and getting stuck on the one you'd get stuck on. They look up. 'Oh,' they say. 'It's today, is it?'", {
		{ "'What should I do?'", "'Learn to cook something,' they said. 'And go to the thing on Friday.' You went to the thing on Friday. You've never told anybody what it was.", { luck = 3, home = 10, act = "first home", setFlags = { "llt_friday" } } },
		{ "'Was it all right?'", "They thought about it for three stops. 'I'd have started sooner,' they said, and got off. You handed your notice in, and started.", { act = "own", means = -1.5, willpower = 2, setFlags = { "llt_sooner" } } },
		{ "Do the crossword together", "You finished it. Neither of you had ever finished one. They tore it in half, and kept the clues. You've got the answers.", { intelligence = 3, body = 6, setFlags = { "llt_cross" } } },
	}),

	-- ── fifty ──
	turn("llt_50_hunt2", 50, { hunter = true, prio = 2 }, "A Gate With Your Name On It", "gate_street", "They name the old Gates now. There's a plaque. It's the one where you were twenty and did everything wrong. It says you were a hero. Three people who were there have come to see it. They're reading it very slowly.", {
		{ "Tell them it isn't true", "You told the three of them, and then the man with the drill. It says something else now. It's got all four names on it, and it's got the word 'sorry'.", { willpower = 4, name = -5, home = 8, setFlags = { "llt_plaque" } } },
		{ "Let it stand, and earn it", "You go back there every spring and take the new ones in. You show them where you stood, and where you should have. None of them has ever stood there.", { name = 8, charisma = 3, body = -4, setFlags = { "llt_stood" } } },
	}),
	turn("llt_50_any2", 50, { prio = 1 }, "The Doctor Turns The Screen Round", "clinic", "It's a picture of your heart. 'That's the bit,' says the doctor, 'that isn't pulling its weight.' You could have an operation. You could have another thirty years, if you were dull. She's very sorry about the word. She's crossed it out and written 'calm'.", {
		{ "Be calm", "You've got a garden, and a hat. You found out that you're very competitive about beans.", { body = 18, work = -8, home = 8, setFlags = { "llt_beans" } } },
		{ "Have the operation", "Nine hours. They were all there when you woke up, asleep, in a heap, like coats. You've got a zip, and you show it at parties.", { means = -2, body = 10, willpower = 3, setFlags = { "llt_zip" } } },
		{ "'I'd rather be loud.'", "You learned the trombone. You went up in a balloon. The doctor comes to the concerts, and sits at the back with a bag.", { luck = 4, body = -6, charisma = 2, setFlags = { "llt_loud" } } },
	}),

	-- ── sixty-five ──
	turn("llt_65_rich2", 65, { rich = 10, prio = 1 }, "Seven Cousins", "hall", "You've got money, so you've got cousins. There are seven you've never met in the front room. One's brought a spreadsheet. The smallest one is under the table with your cat. She hasn't asked for anything. She's asked what the cat's called.", {
		{ "Put it all in a pot for the small one's street", "There's a pool now, and a library with a slide. The seven cousins came to the opening. They had a good time. They hadn't meant to.", { means = -7, luck = 4, home = 6, setFlags = { "llt_slide" } } },
		{ "Spend it. On all of them. On one trip.", "A whole train. Nine days. The one with the spreadsheet danced on a table. You know all their names, and who can't swim.", { means = -5, home = 14, charisma = 2, setFlags = { "llt_train" } } },
		{ "Leave it to the cat", "It was a joke. It was a joke with a stamp on it. She's the best-run cat in the city. She's got four staff, and she's opened a clinic.", { means = -3, name = 9, luck = 2, setFlags = { "llt_cat" } } },
	}),
	turn("llt_65_any2", 65, { prio = 1 }, "The Class Of Nobody", "school", "The night school's teacher hasn't turned up. There are eleven people at small desks. You only came in to get out of the rain. One of them has a pencil ready. 'Are you him?' she says. 'Are you her?' says another.", {
		{ "'Yes.'", "You taught them what you knew. It took nine years. Nobody ever found out what the class was meant to be. There's a waiting list.", { charisma = 3, home = 4, body = 4, setFlags = { "llt_class" }, page = "You taught a class that wasn't yours, for nine years." } },
		{ "Sit down at the twelfth desk", "The real one came at last. It was Greek. You can read a menu and a gravestone. You went, in the spring, and read both.", { intelligence = 4, luck = 2, means = -0.5, setFlags = { "llt_greek" } } },
		{ "'Let's all go for noodles.'", "You still do, on Thursdays. There's eleven of you, and then nine, and then twelve again. They keep the big table.", { home = 12, body = 2, setFlags = { "llt_noodles" } } },
	}),
}
