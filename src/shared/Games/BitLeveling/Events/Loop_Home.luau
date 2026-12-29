--[[
	HOME (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them, LifeHome.luau keeps who
	lives there). Being small in a family; parents who get old; somebody to share a door with;
	children who grow up, and can be the next life.

	RULES. Whoever shares a home is an adult, and so are you; it's company, a kettle and two names
	on a door, never a love scene. Partners are any gender (a card says {llWho} and "they"). A life
	alone, or without children, is told as fully as the others and costs nothing. Nobody walks out
	without two cards about it first, and either can be answered.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function h(id: string, when: any, title: string, art: string, text: string, choices: { any }): any
	return K.card(id, "home", when, art, title, text, choices)
end

return {
	-- ── small ──
	h("llh_dark", { age = { 5, 8 } }, "The Hall At Night", "night", "The bathroom's at the end of the hall. The hall's nine steps long in the day. At night it's about a hundred. {llKin} left the door open a crack, for the light.", {
		{ "Run", "Four steps. You've never been beaten.", { agility = 1, vitality = -1 } },
		{ "Walk, slowly, on purpose", "You counted. It was still nine. You've told nobody how much you wanted it to be true.", { willpower = 1 } },
		{ "Call out for {llKin}", "They came and stood there, half asleep, in one sock, being the light.", { home = 6, willpower = -1 } },
	}),
	h("llh_vase", { age = { 5, 10 } }, "It Was Like That", "home", "The blue vase is in four pieces. It was fine before the ball went indoors. There's a noise at the front door: keys.", {
		{ "'It was me.'", "They were cross for as long as it takes to boil a kettle. Then you mended it together. It's got gold lines in it now. It's nicer.", { home = 6, vitality = -1 } },
		{ "'It was like that.'", "They looked at the ball. The ball looked at you.", { home = -4, agility = 1 } },
		{ "Hide the pieces under your bed", "They turned up when you were fourteen. {llKin} had always known. 'I hated that vase,' they said.", { home = -1, luck = 1 } },
	}),
	h("llh_soup", { age = { 6, 11 } }, "Somebody's Ill", "home", "{llKin} is ill in bed, and it's strange, because they're never ill. The whole flat's gone quiet, like it's holding its breath. There's a tin of soup, and you know how to work the tin opener. Sort of.", {
		{ "Make the soup", "It was half cold and half burnt. They ate all of it, and said it was the best soup in the city. They meant it. You could tell.", { home = 9, vitality = -1 } },
		{ "Fetch the neighbour", "She came with a big pot and opinions. She taught you to do it properly, standing on a chair.", { home = 4, intelligence = 1 } },
		{ "Sit on the floor and read to them", "You did all of the voices. They fell asleep at the good part. You read them the good part anyway.", { home = 6, charisma = 1, work = -2 } },
	}),
	h("llh_row", { age = { 7, 13 } }, "Through The Wall", "night", "They're talking in low voices, which is how you know. It's about money. You've got four coins and a button in a tin. It's not a lot. It's all of it.", {
		{ "Put the tin on the table", "It was still there in the morning, with five coins and two buttons. Nobody mentioned it. They held your hand all the way to school.", { home = 8, luck = 1, vitality = -1 } },
		{ "Put a pillow over your head", "It's a good pillow. It's got ducks on it. You couldn't hear any of the words, only the tune.", { home = -2, willpower = 1 } },
		{ "Go in and say you can't sleep", "They stopped at once. You had toast in the middle of the night, all of you, and a song came on.", { home = 6, work = -3 } },
	}),
	h("llh_photo", { age = { 8, 14 } }, "The Drawer You Don't Open", "home", "There's a photo in the drawer you don't open. It's {llKin}, young, laughing, on the back of a motorbike with a person you've never seen. You didn't know that they could laugh like that.", {
		{ "Ask who it is", "It took all evening, and a second pot of tea. You found out you were nearly called something else.", { home = 8, work = -2 } },
		{ "Put it back exactly as it was", "You did it very carefully. A week later it was in a frame in the hall.", { luck = 1, home = 2, willpower = 1 } },
		{ "Keep it", "It's in your wallet. It's the only thing you ever took. One day you'll need it to be there.", { home = -5, setFlags = { "llh_photo_kept" } } },
	}),
	h("llh_hair", { age = { 5, 10 } }, "Sit Still", "home", "{llKin} is cutting your hair in the kitchen. There's a towel, and there's a bowl. It's going very well. Then the scissors stop, and it goes quiet behind you.", {
		{ "'What?'", "'Nothing,' they said. You had a hat on until May. You're both laughing in all the pictures, and you're both in hats.", { home = 6, charisma = -1 } },
		{ "'I like it.'", "You hadn't seen it yet. They told that story for years. 'Never even looked,' they'd say.", { home = 7, willpower = 1, luck = -1 } },
		{ "'My turn.'", "They sat down on the little stool and handed you the scissors. They went to work like that. They really did.", { home = 8, agility = 1, work = -2 } },
	}),
	h("llh_nights", { age = { 6, 11 } }, "Eleven Minutes", "home", "{llKin} is on nights this month. They come in as you go out. You've worked it out: you see each other for eleven minutes, and four of those are shoes.", {
		{ "Put your shoes on first", "Fifteen minutes, then. You'd sit there with your shoes on at six in the morning, eating toast, like somebody waiting for a train.", { home = 7, body = -2 } },
		{ "Leave them a note in the rice cooker", "They wrote back on the other side. By the end of the month it was a very long note, with a drawing of a horse in it.", { home = 6, intelligence = 1, time = -1 } },
		{ "Be quiet, and let them sleep", "You learned which stairs talk. You can still go down any stairs in the world without a sound.", { agility = 2, home = -1 } },
	}),
	h("llh_table", { age = { 5, 10 } }, "First Monday", "home", "The siren's only a practice. It's the first Monday of the month, and everyone gets under the table. You fit. {llKin} doesn't. Most of {llKin} is out in the kitchen.", {
		{ "Hold on to the bit that's in", "It was a hand. It held on back. It didn't let go when the siren did.", { home = 7, vitality = -1 } },
		{ "Bring biscuits next time", "First Mondays are a feast now. The neighbours heard, and there's a table on every floor.", { home = 5, charisma = 1, body = -1 } },
		{ "'What was the real one like?'", "They thought about it. 'Louder,' they said. 'And your gran sang.' They showed you the song.", { home = 4, willpower = 1, luck = -1 } },
	}),
	h("llh_marks", { age = { 6, 12 } }, "The Door Frame", "home", "There are pencil lines up the kitchen door, and each one's got a date on it. It's the day for a new one. You stand up as straight as you can. The new line goes on top of the old one. Exactly on top.", {
		{ "Go up on your toes", "They saw. They drew it where your toes had put it, and wrote 'nearly' next to it. You were past it by the winter.", { home = 6, luck = 1, willpower = -1 } },
		{ "'Do yours.'", "It took a chair. They've shrunk. You were both quiet for a bit, and then you both had cake.", { home = 8, body = -1 } },
		{ "Hang off the door frame every day till it works", "It doesn't work. You've got very strong hands, though.", { agility = 1, home = 1, time = -1 } },
	}),
	h("llh_later", { age = { 13, 17 } }, "Where Were You?", "home", "You said ten. It's ten past one. The key makes the loudest noise a key has ever made. {llKin} is on the stairs in a coat over pyjamas. They were just going out to look.", {
		{ "'I'm sorry. I should've rung.'", "They sat down on the step. They were shaking. You'd never once thought about what it was like from this side of the door.", { home = 6, willpower = 1, charisma = -1 } },
		{ "'I'm not a baby.'", "'No,' they said. 'A baby would've been in bed.' You both laughed, which spoiled it.", { home = -3, charisma = 1 } },
		{ "Tell them where you really were", "All of it. You talked till it was light. They only shouted once, and it was at the bit that deserved it.", { home = 9, work = -4, body = -3 } },
	}),

	-- ── parents, brothers and sisters, from the other side ──
	h("llh_leave", { age = { 18, 22 } }, "The Room With Your Name On", "home", "{llKin} has asked, very lightly, if you'll be wanting your room. Somebody could use it for sewing. They've already bought the thread. They've also not touched one thing in there.", {
		{ "'Use it. I'll sleep on the sofa.'", "It's full of cloth now. In the corner there's still your shelf, dusted.", { home = 6, body = -2 } },
		{ "'Leave it. Just for a bit.'", "It's been a bit for a long time. The thread's in a biscuit tin.", { home = 4, willpower = -1 } },
		{ "Clear it out together", "You found a tooth, two diaries and a very old sandwich. It took three days longer than it should've, because of the diaries.", { home = 10, time = -1 } },
	}),
	h("llh_sunday", { age = { 20, 50 } }, "Sundays", "home", "Every Sunday there's supper at home, and every Sunday something comes up. {llKin} says it doesn't matter. You've noticed they've started cooking less, so that it won't be left over.", {
		{ "Go every single Sunday", "You've missed some good things. You can't remember what any of them were.", { home = 11, work = -5 } },
		{ "Once a month, and stay the night", "They cook for days. You sleep in a bed that's too short, and wake up to somebody trying to be quiet.", { home = 6, time = -1 } },
		{ "Ring instead", "You ring every Sunday. You can hear the plate going down on the table. One plate.", { home = -3, work = 3 } },
	}),
	h("llh_steps", { age = { 38, 62 } }, "One Step At A Time", "home", "You're walking with {llKin}, and you notice you've got ahead. You didn't speed up. You stop, and pretend to look in a shop window. It's a shop for drains.", {
		{ "Slow down, and don't say why", "They took your arm at the corner as if it was for your sake. You know an awful lot about drains now.", { home = 7, time = -1 } },
		{ "'Shall we see somebody about that knee?'", "They were furious. Then they went. It was a small thing, and it's fixed, and they beat you to the shop.", { home = -2, means = -0.5, luck = 2 } },
		{ "Ask them to move in", "They brought one suitcase and all of the saucepans. You haven't chosen your own supper since.", { home = 12, body = 3, means = -1, setFlags = { "llh_kin_in" } } },
	}),
	h("llh_same", { age = { 40, 66 } }, "The Same Story", "home", "{llKin} is telling you about the bicycle. They told you about the bicycle on Tuesday. It's a good story. They've got the colour wrong this time. They stop, and look at you. 'Have I told you this?'", {
		{ "'No. Go on.'", "You've heard it a hundred times now. The bicycle's been every colour there is. You'd give anything to hear it be blue again.", { home = 9, body = -3 } },
		{ "'It was green. You said.'", "'Green,' they said. They wrote it down. There's a book now, with everything in it, and you're on nearly every page.", { home = 5, intelligence = 1, time = -1 } },
		{ "Ring the doctor from the hall", "It has a name. It's better, having a name for it. It isn't good.", { home = 2, means = -1, willpower = 2 } },
	}),
	h("llh_sib", { age = { 24, 60 } }, "Who Said What", "home", "Somebody in the family isn't speaking to somebody. It's about a table. It isn't about a table. {llKin} rings you, and says 'I'm not asking you to take sides,' and then tells you which side.", {
		{ "Get them all in one room", "It lasted six hours. The table was in the room. At the end they were all sitting at it.", { home = 9, charisma = 1, body = -5 }, { min = { charisma = 45 } } },
		{ "Take the side you believe in", "You were right. You're still right. It's a lonely sort of thing to be, at new year.", { home = -8, willpower = 2 } },
		{ "Buy a different table", "Nobody wanted that one either. It's in your kitchen. You all ended up round it, somehow.", { means = -0.5, home = 6 } },
	}),
	h("llh_cold", { age = { 19, 70 }, low = 31, prio = 6 }, "Eleven Rings", "home", "You ring home. It rings eleven times, and then {llKin} says 'Oh! Is something wrong?' You say no. You're just ringing. There's a very small silence. You realise it's been since spring.", {
		{ "Get on the next train", "They'd aged a bit. So had the hall. They kept on touching your sleeve, to check it.", { home = 18, work = -4, time = -1 } },
		{ "'I'll ring on Sunday. I mean it.'", "You put it in the calendar like a job. After a while it stopped being like one.", { home = 11 } },
		{ "'No, no. Just checking.'", "'That's nice,' they said. You both stood there with the phone.", { home = -4, money = 2 } },
	}),

	-- ── nobody else's shoes by the door ──
	h("llh_alone1", { age = { 26, 60 }, partner = false, notFlags = { "llh_sib_done" } }, "One Cup", "home", "Your aunt wants to know if you're lonely. She asks it in front of everybody, with a mouth full of cake. You think about your flat, and the one cup, and the window, and nobody's hair in the sink.", {
		{ "'No. I like it.'", "You said it, and you listened to it, and it was true. Your aunt had another slice.", { willpower = 2, home = 2, setFlags = { "ll_single" } } },
		{ "'Sometimes.'", "She put the cake down. 'Me too,' she said. She was married for forty years. You ring each other on Thursdays.", { home = 7, charisma = 1, time = -1 } },
		{ "'Is it that obvious?'", "She's got a list. It's laminated. You've agreed to one coffee.", { charisma = 1, luck = 1, setFlags = { "ll_looking" } } },
	}),
	h("llh_alone2", { age = { 30, 68 }, partner = false, flags = { "ll_single" } }, "The Whole Evening", "home", "It's Friday, and there's a whole evening in front of you, and nobody at all wants any of it. You could paint the kitchen yellow at midnight. There's no one to ask.", {
		{ "Paint the kitchen yellow", "It's very yellow. People come in and blink. You've never regretted it for a second.", { body = 5, luck = 1, means = -0.3 } },
		{ "Open the door, and leave it open", "It started with the woman downstairs. Now it's Fridays, it's twelve people, and you've had to buy more cups.", { home = 9, charisma = 2, money = -2 } },
		{ "Sit in it, like a bath", "You heard the rain start, and stop. You heard yourself think. It was all right, what you thought.", { willpower = 2, body = 4, work = -2 } },
	}),

	-- ── meeting somebody (adults, every one) ──
	h("llh_meet1", { age = { 22, 58 }, partner = false, notFlags = { "ll_single", "ll_match" }, prio = 1 }, "The Last Umbrella", "street", "It's the last umbrella in the shop, and you've both got a hand on it. It's got a duck's head for a handle. 'It's for my niece,' says the other person. They're about your age, soaked, and lying. 'All right,' they say. 'It's for me.'", {
		{ "Share it", "It's not a big umbrella. You walked eleven streets, and only needed to walk four.", { act = "meet", luck = 1, body = -2 } },
		{ "Let them have it", "You got very wet, and you laughed the whole way. The duck waved from the bus.", { charisma = 1, body = -4 } },
	}),
	h("llh_meet2", { age = { 24, 60 }, partner = false, notFlags = { "ll_single", "ll_match" }, prio = 1 }, "Number Forty-One", "clinic", "The waiting room's on number twelve. You've got forty. The person beside you has forty-one, and a thumb wrapped in a tea towel. 'Bread knife,' they say. 'I'd been told. By the bread knife. It's got a warning on it.'", {
		{ "Swap numbers with them", "Four stitches. They waited for you afterwards, holding two cups of terrible tea in one good hand.", { act = "meet", vitality = -2 } },
		{ "Lend them your book", "They'd finished it by thirty-nine, and wouldn't tell you the end. You'll never know if they'd have come back for it, because it was your favourite and you asked for it.", { intelligence = 1, home = -1 } },
	}),
	h("llh_meet3", { age = { 26, 64 }, partner = false, notFlags = { "ll_single", "ll_match" }, prio = 1 }, "The Other Dog", "park", "Your neighbour's dog, which you're walking, has fallen in love with somebody else's dog. The leads are in a knot. The somebody on the other end is trying very hard to look like a person whose dog isn't doing this.", {
		{ "Same time tomorrow?", "It was for the dogs. It was for the dogs for about a month.", { act = "meet", time = -1 } },
		{ "Untangle it and say sorry", "You said sorry nine times, and so did they. The dog didn't speak to you all the way home.", { home = -1, agility = 1 } },
	}),
	h("llh_match", { chain = true }, "Two Sets Of Keys", "home", "It's {llWho}. It's been {llWho} for a while. There's a toothbrush here that isn't yours, and your good pan lives over there. 'We could just have the one kettle,' says {llWho}, looking at the kettle.", {
		{ "One kettle", "Two names on the door. They argued about the shelf for a week, and then they put it up together, and it's not straight.", { act = "movein", home = 12, means = -0.5 } },
		{ "'I like my own door.'", "'I know,' said {llWho}. 'I like it too.' You're still on the phone every night. It's a very good sort of friendship.", { act = "friends", willpower = 1, setFlags = { "ll_single" } } },
	}),

	-- ── two names on the door ──
	h("llp_time", { partner = true, want = "time", age = { 22, 80 } }, "The Back Of Your Head", "home", "'Do you know what I see most of?' says {llWho}. 'The back of your head. Going out.' They're smiling. They've put the calendar on the table, though, and it's got nothing on it with both of your names.", {
		{ "Tuesdays. Every Tuesday. No matter what.", "You've had to leave two meetings and a wedding. {llWho} still puts a shirt on for Tuesdays.", { partner = 16, home = 5, work = -6, wantMet = true } },
		{ "One big trip, all in one go", "Nine days, one suitcase, no phone. You found out they're scared of geese.", { partner = 12, means = -1.5, wantMet = true } },
		{ "'It's just till this is finished.'", "They nodded, and put the calendar back on its nail. It wasn't the first this.", { partner = -9, work = 6 } },
	}),
	h("llp_kids", { partner = true, want = "kids", age = { 24, 46 }, maxKids = 0 }, "The Small Room", "home", "There's a small room at the end of the hall. You both call it the box room. {llWho} has taken the boxes out. 'I'm not saying anything,' says {llWho}. 'I'm only saying it gets the sun.'", {
		{ "'Yes. Let's.'", "By the next spring there was somebody in it, furious about everything. The sun came in at six. So did they.", { act = "child", partner = 14, wantMet = true, body = -4 } },
		{ "'There's kids already here who need one.'", "She'd been living at the shelter since her street went. She was four. She inspected the room, then the two of you. 'It'll do,' she said.", { act = "child 4", partner = 12, wantMet = true, time = -1 } },
		{ "'I don't think that's me.'", "It was a long, kind, awful evening. In the morning you painted it white, and put two chairs in. You both sit in there a lot.", { partner = -7, willpower = 1, wantMet = true, setFlags = { "ll_nokids" } } },
	}),
	h("llp_safe", { partner = true, want = "safe", age = { 22, 60 }, hunter = true }, "The Bag By The Door", "home", "Your bag's packed by the door. {llWho} has unpacked it. It's all on the bed in rows: the blade, the bandages, the bandages, the bandages. 'I just wanted to see it,' says {llWho}. 'What it is that you take.'", {
		{ "'I'll pick the safe ones.'", "You do, mostly. You're a bit slower up the ladder. You come in and call out from the hall, every time, before your boots are off.", { partner = 15, home = 5, name = -4, wantMet = true } },
		{ "Teach them what it's all for", "It took a winter. They pack it now, better than you ever did. There's always a biscuit in it.", { partner = 11, time = -1, wantMet = true } },
		{ "Pack it again without a word", "You heard {llWho} counting the bandages back in with you, under their breath.", { partner = -8, name = 4 } },
	}),
	h("llp_place", { partner = true, want = "place", age = { 23, 60 } }, "The Listings", "home", "{llWho} reads the housing pages out loud in the bath. 'Two rooms,' comes the voice. 'A tree.' You can hear the taps, and then a pause, and then, quietly, 'A tree.'", {
		{ "Buy the one with the tree", "It drops leaves in the gutter, and on the car, and once on the soup. {llWho} says good morning to it.", { means = -3, partner = 18, home = 8, wantMet = true } },
		{ "Grow one on the balcony", "It's forty centimetres tall. It's had a birthday party.", { partner = 9, time = -1, wantMet = true } },
		{ "'One day.'", "The voice in the bath read out one more, and then it did the crossword.", { partner = -6, money = 3 } },
	}),
	h("llp_dream", { partner = true, want = "dream", age = { 24, 62 } }, "The Letter On The Fridge", "home", "There's a letter on the fridge, under the lemon magnet. {llWho} got in. It's the thing they wanted before they ever met you. It's two years, and it's four hours away by train. They haven't said a word. They've just used the good magnet.", {
		{ "'Go. I'll come at weekends.'", "You know that train line better than the driver does. {llWho} cried at the graduation. So did the driver, probably.", { partner = 17, home = -4, means = -1, wantMet = true } },
		{ "Go with them", "You learned a new town. You were nobody there, and it was rather nice. The bread was better.", { partner = 20, act = "quit", wantMet = true, luck = 1 }, { anyCareer = true } },
		{ "Say the letter's still there", "'So it is,' said {llWho}. It stayed until it went yellow. Then there was just the lemon.", { partner = -12, money = 2, wantMet = true } },
	}),
	h("llp_marry", { partner = "home", close = 64, age = { 23, 75 }, prio = 2 }, "Between The Bills", "home", "It's in between the gas bill and a menu: a form from the district office. {llWho} has filled in their half, in very neat writing. There's a tea stain where they must've sat and looked at it. The other half's blank.", {
		{ "Fill it in. Six people and noodles.", "It rained. The noodle place closed the shutters and put the radio on. It's still the best day there's ever been.", { act = "marry", partner = 12, home = 8, means = -0.3 } },
		{ "Fill it in. Everybody. A band.", "Three hundred people. Somebody's uncle fell in the pond, and was pulled out by somebody's boss. They're still finding confetti in the pond.", { act = "marry", partner = 10, home = 12, charisma = 1, means = -2.5 } },
		{ "'We don't need a form.'", "'No,' said {llWho}. 'We don't.' They made it into a very good paper boat. It's on the shelf.", { partner = 2, willpower = 1, setFlags = { "ll_noform" } } },
	}),
	h("llp_dull", { partner = true, age = { 34, 75 } }, "Nothing Happened", "home", "Nothing happened today. {llWho} did the crossword. You found the thing that was dripping. It got dark at about six. You're both in the good chairs, and it comes to you that this is it. This was what everybody was fighting for.", {
		{ "Say so", "'Seven across,' said {llWho}, after a while, not looking up. 'Same here. Five letters.'", { partner = 10, home = 5, work = -2 } },
		{ "Do something about it: go out dancing", "Your knees will never be the same. You were asked to leave at two in the morning. You were asked very nicely.", { partner = 9, body = -5, luck = 1 } },
		{ "Mend the other thing that's dripping", "It took until ten. {llWho} held the torch, pointing it at the wrong pipe and humming.", { partner = 5, means = 0.2, body = -1 } },
	}),
	h("llp_ill", { partner = true, age = { 36, 78 } }, "Side Four", "clinic", "{llWho} is in side room four. It isn't the worst thing, they've said so. It's only long. The chair by the bed has been sat in so much that it's got a shape. They want to know how you're getting on with the washing machine.", {
		{ "Sit in the chair", "Seven weeks. You read out every crossword clue. They were home by the first snow, thinner, and bossier.", { partner = 18, work = -8, body = -4 } },
		{ "Work, and pay for the good doctors", "They were very good doctors. {llWho} said so. {llWho} said they'd got to know them quite well.", { partner = -3, means = -1.5, work = 3, luck = 1 } },
		{ "Do both, on no sleep", "You fell asleep standing in a corridor with a clipboard. They gave you the bed next door.", { partner = 12, work = -1, body = -12 } },
	}),
	h("llp_cold1", { partner = true, cold = 42, age = { 22, 80 }, prio = 7 }, "Good Morning", "home", "You and {llWho} have become very polite. 'After you.' 'No, after you.' It's like living in a hotel. This morning, you both said 'good morning', in the same voice, to the same toaster.", {
		{ "'What's happened to us?'", "The toast burned. You let it. It was the longest breakfast there's ever been, and at the end of it somebody laughed.", { partner = 18, time = -1, work = -3 } },
		{ "Do one small nice thing every day", "You didn't say. In the third week {llWho} found the note in their shoe, and came all the way back up the stairs.", { partner = 13, body = -1 } },
		{ "Let it be. It's a phase.", "It was a phase. It had good manners.", { partner = -14, work = 4 } },
	}),
	h("llp_cold2", { partner = true, cold = 30, age = { 22, 80 }, prio = 8 }, "The Big Suitcase", "home", "The big suitcase is out on the bed. It's empty. {llWho} is sitting next to it. 'I got it down to see how it felt,' says {llWho}. 'I don't want to be good at being on my own with somebody else in the room.'", {
		{ "'Give me till spring.'", "You came home at six. Every day. You were bad at it, and then you weren't. In April they put the suitcase back up, and needed you to hold the chair.", { partner = 26, work = -9, home = 6 } },
		{ "Help them pack", "You folded, they rolled. You've always folded, they've always rolled. You got it shut by both sitting on it. You still have supper on their birthday.", { act = "part", willpower = 2, home = -8 } },
	}),

	-- ── the next life's first week ──
	h("llh_heir", { chain = true }, "Their Coat", "home", "{llParent}'s coat is still on its peg. Nobody's moved it. You put your hand in the pocket: a bus ticket, half a biscuit. You can hear {llParent} say it, the way they always did: '{llTold}'", {
		{ "Put the coat on", "It's too big across the shoulders. You wear it anyway. People on the street look twice, and then they nod.", { willpower = 2, home = 3, luck = -1 } },
		{ "Leave it on its peg", "You say good morning to it. You've never told anybody. The day you forgot, you went back up the stairs.", { home = 8, willpower = -1 } },
		{ "Give it to somebody cold", "You see it now and then, across the road, going somewhere. It's got a new button.", { charisma = 1, luck = 2, home = -2 } },
	}),

	-- ── children ──
	h("llk_adopt", { partner = false, kids = 0, age = { 28, 55 }, notFlags = { "ll_nokids" } }, "The Boy On The Stairs", "hall", "There's a boy who sits on the stairs of your building. The family on six took him in after the breach, and there's five of them already. He's done all of his homework. He's now doing somebody else's. 'It's quieter here,' he says.", {
		{ "'It's quiet at mine, too.'", "It took nine months of forms. On the first night he asked where he should put his shoes. By your door, you said. That's where they go.", { act = "child 8", home = 10, means = -0.6, time = -1 } },
		{ "Leave a lamp and a cushion there", "The next day there was a drawing on the cushion, of the lamp. He's a grown man now, and he's got the lamp.", { home = 2, money = -1, remember = { k = "kind", what = "the boy on the stairs", where = "the sixth floor", kid = true } } },
		{ "Talk to the family on six", "They cried. They hadn't known he was so quiet because he was trying to take up less room. They got him a desk. It's in the hall, but it's his.", { charisma = 2, time = -1 }, { min = { charisma = 45 } } },
	}),
	h("llk_two", { partner = true, kid = { 2, 7 }, maxKids = 1, age = { 25, 46 }, notFlags = { "ll_nokids" } }, "I Asked For A Dog", "home", "{llKid} would like a brother or a sister. {llKid} has drawn one. It's got wings. {llWho} has put the drawing on the fridge, and is standing in front of it with folded arms, thinking.", {
		{ "'One without wings?'", "{llKid} looked in the cot for a long time. 'I asked for a dog,' said {llKid}. By the summer there was nobody else allowed to push the pram.", { act = "child", partner = 8, body = -6, home = 4 } },
		{ "Get the dog", "It isn't the same. It's better, says {llKid}, because it can fetch.", { kid = 8, partner = 2, means = -0.3 } },
		{ "'One of you is plenty.'", "'I am, aren't I,' said {llKid}, pleased, and never raised it again.", { kid = 4, partner = -2, body = 3 } },
	}),
	h("llk_night", { kid = { 0, 3 } }, "Ten Past Four", "night", "It's ten past four. {llKid} is awake, and would like everyone to know it. You've tried the song, and the other song. You've been walking up and down the hall so long that you know which boards creak. It's all of them.", {
		{ "Walk till it's light", "You saw the sun come up with a small hot head in your neck. You've never told anybody that it was the best one you ever saw.", { kid = 12, body = -7 } },
		{ "Drive round the block, in slippers", "Eleven times. A policeman stopped you, looked in the back, and drove in front of you with his lights off.", { kid = 7, body = -3, money = -1 } },
		{ "Take turns, by the clock", "You wrote it on the wall. You've never respected anything like you respected that wall.", { kid = 3, body = 1, partner = 3 } },
	}),
	h("llk_first", { kid = { 4, 7 } }, "The Green Coat", "school", "It's {llKid}'s first day. The green coat's too big; it's meant to last. At the gate {llKid} lets go of your hand, takes four steps, comes back, and says in your ear: 'What if nobody knows who I am?'", {
		{ "'Then you tell them.'", "Four steps, and then eleven. You heard it, clear across the yard: 'I'M {llKid}.' Everybody knew by lunch.", { kid = 6, kidTrait = "brave" } },
		{ "'Find somebody else who's asking that.'", "There was one behind the bins. They're still friends. They've been married to other people for years.", { kid = 6, kidTrait = "kind" } },
		{ "Stay by the fence till the bell", "{llKid} looked round nine times, and you were there nine times. You got shouted at when you got to work. It was worth all of it.", { kid = 10, work = -5, kidTrait = "steady" } },
	}),
	h("llk_why", { kid = { 5, 9 } }, "But Why", "bus", "'Why's the sky orange over there?' says {llKid}. It's a Gate, that's why. The whole bus has stopped talking. 'Why does it open? Why don't we shut it? Why are you squeezing my hand?'", {
		{ "Tell the truth, in small words", "'So it's a door,' said {llKid}. 'And there's people who go and knock.' The woman in front turned round and gave {llKid} a sweet.", { kid = 5, kidTrait = "brave", home = -1 } },
		{ "'Let's find out.' Go to the library.", "You were there till they put the lights out. {llKid} takes the big books now, and reads you the good parts.", { kid = 6, time = -1, kidTrait = "clever" } },
		{ "'It's only the sunset.'", "'It's ten in the morning,' said {llKid}. But nobody screamed, and you got off two stops early, and had an ice cream.", { kid = 1, home = 3 } },
	}),
	h("llk_show", { kid = { 6, 11 } }, "Third Tree From The Left", "school", "{llKid} is a tree. The show's at three on Thursday. You've said you'll be there. It's quarter to three on Thursday, and somebody with a very serious face is walking towards you with a folder.", {
		{ "Run", "You came in at the back with your coat on backwards. The third tree from the left saw you, and waved both branches.", { kid = 13, work = -7 } },
		{ "Take the folder, and get there for the end", "The trees were all bowing. One of them was looking at the door. It bowed again, a bit lower, when you came in.", { kid = 1, work = 3, body = -1 } },
		{ "Send somebody with a camera", "It's a good film. You can see {llKid} looking for you in it. You've only watched it the once.", { kid = -9, work = 6 } },
	}),
	h("llk_lie", { kid = { 7, 12 } }, "There Was A Dog", "home", "{llKid}'s good shoes are full of mud, and there's half a window on the living room floor. 'There was a dog,' says {llKid}. There's a football by {llKid}'s foot. {llKid} moves the foot, to be in front of it.", {
		{ "'What colour was the dog?'", "It was a very good dog. It had a name by supper time. Then it came out in a rush, with tears, and you mended the window together.", { kid = 7, means = -0.2, kidTrait = "clever" } },
		{ "'It'll come out of your pocket money.'", "It took a whole year. On the last week {llKid} put the coin down like a king. 'That's me straight,' said {llKid}.", { kid = -1, kidTrait = "steady" } },
		{ "Tell them about you, and a blue vase", "Or something like it. 'YOU did?' said {llKid}. You could feel yourself go up and down at the same time.", { kid = 9, means = -0.2, kidTrait = "kind" } },
	}),
	h("llk_dream", { kid = { 9, 12 } }, "When I'm Big", "home", "'When I'm big,' says {llKid}, with a mouthful of rice, and stops, and looks at you to see how you'll take it. You've got about one second to arrange your face.", {
		{ "'A Hunter?' Say it for them.", "'How did you KNOW,' said {llKid}. You bought a wooden sword that weekend. You also bought a helmet.", { kid = 8, kidDream = "hunter", home = -2 } },
		{ "'Go on. I'm listening.'", "It was animals. It was a hospital for them, with a slide. You've still got the plans. There's a room in it for you.", { kid = 7, kidDream = "vet", time = -1 } },
		{ "'You can be anything that pays.'", "'Oh,' said {llKid}. A bit later: 'What pays?' You did the sums on a napkin. {llKid} kept the napkin.", { kid = -3, kidDream = "money", kidTrait = "clever" } },
	}),
	h("llk_rank", { kid = { 11, 14 }, prio = 2 }, "Your Kid's Rank Day", "hall", "It's {llKid}'s Rank Day. You're behind the rope with the other parents, and you've all got the same face. The stone's just a stone. {llKid} looks back, once, with one hand already up.", {
		{ "Thumbs up", "It lit. You didn't see what letter, because something was wrong with your eyes. {llKid} said you were the loudest one.", { kid = 9, kidTrait = "brave" } },
		{ "'Whatever it says, it's chips for tea.'", "{llKid} laughed, and touched it laughing. You had chips. You had the big chips. You'd have had them either way, and {llKid} knew it.", { kid = 12, kidTrait = "steady", money = -1 } },
		{ "Look at the floor", "'Did you see?' said {llKid}, running. You said yes. {llKid} looked at you a moment longer than usual.", { kid = -7, willpower = -1 } },
	}),
	h("llk_door", { kid = { 13, 17 } }, "The Shut Door", "home", "{llKid}'s door has been shut since March. There's a sign on it. It says KNOCK, and then somebody's added a word, and then somebody's thought better of it. Plates go in. Plates come out.", {
		{ "Knock. Sit on the floor outside.", "You talked to a door for an hour, about nothing. The next night the door said something back.", { kid = 13, time = -1, work = -2 } },
		{ "Leave them be, and leave good plates", "One day in June there was a plate outside your door. It was toast. It was cut in triangles.", { kid = 5, home = 2, body = -1 } },
		{ "Take the door off", "It's a good strong door. It's in the shed. Nothing's come out of that room since, except {llKid}, going past.", { kid = -13, work = 2 } },
	}),
	h("llk_hunter", { kid = { 15, 19 }, dream = "hunter", prio = 2 }, "The Form Needs A Name", "home", "It's the licence form. {llKid} has filled it all in, in capitals. There's one line left at the bottom, and it's yours. {llKid} has put the pen down next to it, very straight.", {
		{ "Sign it", "{llKid} hugged you so hard that something clicked. You've slept with the phone on your chest ever since.", { kid = 14, body = -5, kidTrait = "brave" } },
		{ "'Give me one year. Train first.'", "You did it together, at six in the morning, in the park. They're faster than you were. You haven't said so. You will.", { kid = 9, time = -1, kidTrait = "steady" } },
		{ "Don't sign", "They waited till they were old enough, and signed it themselves. They sent you a photo of it. It wasn't a mean photo. It was just the line.", { kid = -14, home = -4 } },
	}),
	h("llk_leaves", { kid = { 18, 21 }, prio = 2 }, "The Van", "street", "Everything {llKid} owns is in a van. It isn't a big van. 'It's only an hour away,' says {llKid}. It's been said about nine times this morning, by everybody.", {
		{ "Slip some money in the glovebox", "They rang from the first petrol station. They'd found it. Nobody could talk for a bit, so you both just listened to the traffic.", { kid = 10, means = -1 } },
		{ "'Your room stays your room.'", "It does. You go in sometimes, to check the window. The window's fine.", { kid = 7, home = -3 } },
		{ "Hand over the saucepan", "It's the good one. It's older than they are. 'Don't put it in the dishwasher,' you said. It was the closest you could get to it.", { kid = 9, home = 2, luck = -1 } },
	}),
	h("llk_loan", { kid = { 22, 40 } }, "I Hate Asking", "diner", "{llKid} is paying for lunch, which worries you. 'I hate asking,' says {llKid}. It's {llM2}. It's a deposit, or a debt, or a doctor; it takes a while to come out. They've got your way of folding a napkin.", {
		{ "Give it, and tell them to forget it", "They didn't forget it. There's a card, every year, on the same day. It just says: 'Still haven't forgotten.'", { means = -2, kid = 14 } },
		{ "Lend it, with a paper and a date", "It was paid back a day early. You frame some things, and you nearly framed that.", { means = -1.6, schedule = { event = "llk_paid", inYears = 3 }, kid = 2 } },
		{ "'You'll work it out.'", "They did. It took them four years, and they told you all about it afterwards. It was a good story. You weren't in it.", { kid = -11, willpower = 1 } },
	}),
	h("llk_paid", { chain = true }, "A Day Early", "home", "{llKid} has come round with an envelope. It's a day early. 'It's all there,' says {llKid}. 'You can count it.' They're standing in the hall like someone delivering a parcel, and trying not to look pleased.", {
		{ "Count it", "They'd have been hurt if you hadn't. It was a coin over. You gave them the coin.", { means = 2, kid = 4 } },
		{ "Tear up the paper, keep the envelope", "You bought a bench with it, for the park where they learned to ride a bike. It's got both your names on.", { kid = 10, name = 2 } },
	}),
	h("llk_wedding", { kid = { 24, 38 }, prio = 1 }, "Say A Few Words", "hall", "{llKid} is getting married. You've been asked to say a few words. You've got eleven pages. {llKid} knows you've got eleven pages, and is looking at you from the top table, moving one finger slowly across their throat.", {
		{ "All eleven", "By page six nobody could breathe. By page nine somebody had to go outside. It's been acted out at every new year since.", { kid = 8, charisma = 2, home = 5, name = -1 } },
		{ "One line", "You put the pages down, and you said it. You're not telling anyone what it was. Everybody there still knows it by heart.", { kid = 15, home = 5, body = -1 } },
		{ "Give the pages to {llKid} afterwards", "They read them on the train, in their good clothes, all eleven, and rang you from every station.", { kid = 13, time = -1 } },
	}),
	h("llk_like", { kid = { 20, 45 } }, "Just Like You", "home", "You're having an argument with {llKid}. You hear your own voice come out of the other side of it, word for word, with the hands and everything. {llKid} hears it as well. Everything stops.", {
		{ "Laugh first", "'Oh no,' said {llKid}. You had to sit down. Nobody ever finished the argument. It was about a boiler.", { kid = 11, body = 2, work = -1 } },
		{ "Win it anyway", "You were quite right about the boiler. It was a very quiet Christmas, and it was very warm.", { kid = -8, willpower = 1, home = 2 } },
		{ "'I'm sorry I taught you that one.'", "'It's all right,' said {llKid}. 'You taught me the other one, too.' You've never asked which.", { kid = 13, willpower = -1 } },
	}),
}
