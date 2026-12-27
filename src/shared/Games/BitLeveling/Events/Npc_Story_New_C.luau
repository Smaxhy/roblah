--[[
	THEIR STORIES: THE NEW PEOPLE, C (ORIGINAL GAME CONTENT). Hunters (RosterNew_C.luau):

		Ryeowon Seo      a tanker who counts her team, and the day the count was four
		Muyeol Cheon     fourth on the board, then third, then first, and what first is for
		Hwi Seong        an assassin who hums, and the one time it helped
		Jooah Pyo        never missed, because she never looses: her first miss
		Seungjae Ok      an A-rank's free class above a laundry, and three empty chairs
		Yeoreum Ha       'you, plus one': a rival with a laminated slip
		Jaemin Do        an E-rank paying his sister's school fees, one wet Gate at a time
		Hyeri Gwak       thirty-two dogs left behind in breaks, and number nineteen
		Goeun Byeon      a rival with a speech, a pose, and no plan for the getting down
		Seonho Guk       an A-rank who can't say no, and a balcony of tomato plants
		Amara Diallo     a guild healer who mends for nothing on platform six

	Every story is four beats along any path, branches on what you do, and its last beat has a
	choice that is only there if you made a certain earlier one (it names it). Where a Hunter can
	go in, a life that isn't one always has another way to help. Built with Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local mon, hurt, chk = K.monster, K.hurt, K.check
local HUNTERS = K.HUNTERS

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── Ryeowon Seo: the count ────────────────────────────────────────────────────
add(K.story("npc_ryeowon_seo", {
	{ key = "1", title = "Count Yourself",
		text = "<N> wants you at the tape, keeping the outside count: who went in, who's come out. 'Five went in. If I say four, don't believe me. Count for yourself.' She says it as if she's asking you to hold her shield.",
		choices = {
			{ label = "Keep the count on your palm, in pen", result = { close = true, setFlags = { "@pen" }, next = "2", log = "Five lines on your hand. Five came out. She checked your palm against her own count, twice. 'Pen. Good. Memory lies.'" } },
			{ label = "Keep it in your head", result = { next = "2", log = "Five in, five out. You're nearly sure. She made you say it three times. 'Nearly isn't a number.'" } },
		} },
	{ key = "2", title = "I'll Catch You Up", tags = { "people", "story", "danger" },
		text = "Her radio's on your side of the tape. You hear her striker say, 'I'll catch you up,' and peel off down a side tunnel after a crystal. Those are the words. The team needs to move on. The count's four. You hear her stop breathing.",
		choices = {
			{ label = "Go in after him yourself", hint = "A side tunnel in a C-rank Gate.", requires = { form = HUNTERS }, clash = mon(3, 0.7, "A side tunnel in a C-rank Gate"),
				win = { close = true, strength = 1, next = "3", log = "He'd found the crystal, and something had found him. You dealt with it and walked him back by the elbow. She counted him twice, then you. 'Six. You count now.'" },
				lose = { vitality = hurt(3, 0.5), next = "3", log = "It was bigger than a side job deserved. You both limped out. She counted you, hurt and all. 'Six. Don't do that again. Thank you. Don't.'" } },
			{ label = "Radio: go for him. The rest wait", clash = chk("charisma", 2, 6, 3, "Three tired Hunters told to wait"),
				win = { close = true, next = "3", log = "Three Hunters sat at the Gate's mouth and grumbled at you over the radio. She was back in six minutes with the striker by his collar. 'Five,' she said. She said it to you." },
				lose = { next = "3", log = "They wouldn't wait. So she had to choose: one, or three. She chose the one. All five came out, in two lots, cross with each other. She didn't sleep that night." } },
		} },
	{ key = "3", title = "Fifteen",
		text = "The guild wants <N> to lead parties of fifteen. 'I can't count fifteen fast enough.' She's said no twice. A third no, and they'll stop asking. She's got fifteen names on a whiteboard and she's looking at it the way she looks at a boss room.",
		choices = {
			{ label = "Show her: five threes", clash = chk("intelligence", 2, 6, 3, "Fifteen names and a whiteboard"),
				win = { close = true, intelligence = 1, next = "4", log = "Each three counts itself; she counts five. She tried it in a car park with fifteen bored Hunters. Eleven seconds. She looked at you as if you'd handed her a bigger shield." },
				lose = { next = "4", log = "It fell apart on the whiteboard, and again in the car park. She said no a third time. She still leads five, and never loses one, and wonders." } },
			{ label = "Say five's enough for anybody", result = { close = true, next = "4", log = "She turned the fifteen down and asked for the rookies: five at a time, the ones nobody watches. Not one's been lost." } },
		} },
	{ key = "4", title = "Once Is Enough",
		text = "Dawn. A big joint raid is coming out, and <N> is at the Gate's mouth, counting. The number's right. Everyone's out. She draws a breath to count again, the way she always does, and catches your eye.",
		choices = {
			{ label = "Show her your palm", requires = { flags = { "@pen" } }, result = { close = true, sanity = 3, log = "Lines in pen, like the first day: every one of them out. For once she didn't check it against her own. 'If you say so.' She went to get breakfast. She'd never left a Gate's mouth first before." } },
			{ label = "Count with her, once, aloud", result = { close = true, sanity = 2, log = "You said the numbers together. All out. 'Again?' you said. She shook her head. 'Once is enough. I'm told.' She doesn't quite believe it. She's practising." } },
		} },
}, { minAge = 15, after = {
	text = "A woman is leading walkers up a hill path. At every bend she counts them aloud. 'One, two, three, four, five.' Nothing has ever taken anybody on this hill. She counts anyway. As you pass she counts you by mistake, and then looks at you twice.",
	hello = "Say 'six'", helloLog = "'Six,' said <N>, and frowned. 'I don't know why that sounds right.' She waited at the top till you'd got there.",
} }))

-- ── Muyeol Cheon: what first is for ───────────────────────────────────────────
add(K.story("npc_muyeol_cheon", {
	{ key = "1", title = "Four in the Morning",
		text = "<N> has drawn level with the man in third. The last Gate of the month decides it. He wants somebody to time his training. At four in the morning. 'You asked what happens when I'm first,' he says. 'Come and find out how I get there.'",
		choices = {
			{ label = "Time him", result = { close = true, strength = 1, setFlags = { "@timed" }, next = "2", log = "Four a.m. for a month. He got faster, and thinner, and stopped saying good morning. He took third by one clear. He looked at the board for an hour. Then at the name in second." } },
			{ label = "Say third and fourth are the same job", result = { next = "2", log = "'Fourth is the first of the losers.' He took third by one clear. He didn't look any happier. He looked at second." } },
		} },
	{ key = "2", title = "Second, by Default",
		text = "The man in second is in hospital with his leg in plaster: a bad raid. If his clears lapse, <N> takes second without lifting a sword. He's standing at the board with a pen. 'He'd take it from me,' he says. He doesn't sound sure.",
		choices = {
			{ label = "Tell him to go and see the man", clash = chk("charisma", 2, 6, 3, "A man who keeps score"),
				win = { close = true, next = "3", log = "He went, holding the fruit like a weapon. They talked footwork for an hour. He came out dazed. 'He gets up at five. To beat ME. He noticed. All this time.'" },
				lose = { next = "3", log = "He took second while the other man was in plaster. Nobody in the hall clapped. He noticed. He notices everything on a board, and that wasn't on the board." } },
			{ label = "Say a place won that way isn't a place", result = { next = "3", log = "He didn't answer. But he logged no clears that month. 'Injury,' he told the guild. He wasn't injured. Second place waited till there were two of them to fight for it." } },
		} },
	{ key = "3", title = "Eleven Years Second",
		text = "<N>'s father is retiring. He came second for the same promotion eleven years running, and never said a word. There's a small party at the company. <N> doesn't want to go. 'He never fought for it. Not once.'",
		choices = {
			{ label = "Go with him", result = { close = true, next = "4", log = "Forty people stood for his father. A junior said, 'He trained every one of us. He kept giving the job away.' <N> held his paper cup very still. 'Nobody told me there was that kind of first.'" } },
			{ label = "Say he needn't go", result = { next = "4", log = "He didn't go. His father sent him the card everyone had signed. Forty names. He read every one, twice, and put it in his kit bag, and didn't say why." } },
		} },
	{ key = "4", title = "The Top Line",
		text = "<N> is first. The top line of the Ironvale board. He's standing in front of it in the rain, the way he was the day you met him. He said he'd rest when he got here. He doesn't look like a man who knows how.",
		choices = {
			{ label = "Hold up the stopwatch", requires = { flags = { "@timed" } }, result = { close = true, sanity = 3, log = "The one from the four-in-the-morning month. 'Tomorrow, four?' He laughed, properly, the first time you'd heard it. 'Six. Like a person. And bring the rookies. Somebody ought to time them.'" } },
			{ label = "Ask him: now what?", result = { close = true, sanity = 2, log = "'Now I rest.' He lasted nine days. Now he trains the guild's seventh, eighth and ninth, at six, for nothing. 'They're catching me up,' he says, delighted. 'It's dreadful.'" } },
		} },
}, { after = {
	text = "A man stands in the rain outside a sports club, reading the squash ladder in the window. He's fourth. 'He practises at six,' he says, to you or the glass. 'So I practise at four.' It's all there is to climb in this world. He climbs it with his whole heart.",
	hello = "Ask what happens when he's first", helloLog = "'Then I rest,' said <N>. He heard himself, and laughed. 'No. I don't suppose I do.'",
} }))

-- ── Hwi Seong: the right time ─────────────────────────────────────────────────
add(K.story("npc_hwi_seong", {
	{ key = "1", title = "Make Me Quiet",
		text = "<N>'s team has sat him down. One more blown ambush and he's off. He turns up at your door, humming, and stops himself. 'Help. Make me quiet. I've tried everything. I tried holding my breath. I hummed through my NOSE.'",
		choices = {
			{ label = "Give him chewing gum", result = { close = true, setFlags = { "@gum" }, next = "2", log = "He chewed through a whole D-rank Gate. Not a note. The ambush worked. Afterwards he hummed for an hour straight, everything he'd saved up. The team let him." } },
			{ label = "Tell him to hum in his head", result = { next = "2", log = "He tried. You could see his shoulders going up and down in time. No sound came out. Mostly. The team gave him a month's grace, 'for effort'." } },
		} },
	{ key = "2", title = "Friday",
		text = "Friday: the singing rooms. <N> sings it all out so that Saturday's quiet. He's dragged you along. He's good. He's really good. The owner puts her head in. 'Open night's tomorrow. You'd sing?' He goes white. 'In front of PEOPLE? On PURPOSE?'",
		choices = {
			{ label = "Sign him up", result = { close = true, charisma = 1, setFlags = { "@stage" }, next = "3", log = "One song, eyes shut, both hands on the microphone. The room went silent, and then it didn't. He came off shaking. 'They heard me. And it was the right time. That's never happened.'" } },
			{ label = "Let him off", result = { next = "3", log = "'Thank you,' he said, with his whole body. He sang till two in the small room, to you and a tambourine. You've had worse Fridays." } },
		} },
	{ key = "3", title = "Hold Your Breath", tags = { "people", "story", "danger" },
		text = "A shelter, lights out, and something moving outside the door. Everyone's holding their breath. A small child starts to cry, louder and louder. <N> is next to you, off duty. He could hum something, very low. The rule is silence. He looks at you.",
		choices = {
			{ label = "Nod: hum", clash = chk("willpower", 2, 6, 3, "A dark shelter, holding its breath"),
				win = { close = true, willpower = 1, next = "4", log = "So low you felt it more than heard it. The child stopped. Soon the whole shelter was breathing in time with a washing-powder jingle, slowed right down. Whatever it was went past." },
				lose = { next = "4", log = "He began too high. Forty heads turned. He dropped it to a breath; the child hiccupped, listened, and was quiet. Whatever it was went past. He shook for an hour, humming." } },
			{ label = "Shake your head: silence", result = { next = "4", log = "He bit his lip white. The child's mother got her quiet with a biscuit. Whatever it was went past. 'I could've helped. Or got us found. I'll never know. That's a rotten tune to have stuck.'" } },
		} },
	{ key = "4", title = "Loud in the Van",
		text = "<N> has done it: a whole raid without a sound. The team carries him out on their shoulders. Then, in the van going home, nobody talks. It's too quiet. The tanker clears her throat. 'Go on, then,' she says. 'We've missed it.'",
		choices = {
			{ label = "Tell them he sings on Saturdays", requires = { flags = { "@stage" } }, result = { close = true, sanity = 3, log = "Open night, ever since you signed him up. All five came. The tanker cried at the slow one. The team's rule now: silent in the Gate, loud in the van, and nobody misses a Saturday." } },
			{ label = "Start him off", result = { close = true, sanity = 3, log = "You hummed the washing-powder one. Badly. He took it off you and did it properly, and the whole van came in on the chorus. 'Worst stealth in the country,' said the tanker. 'Best van.'" } },
		} },
}, { after = {
	text = "The man behind you in the noodle queue is humming a washing-powder jingle, with a small soft-footed shuffle to go with it. He's a postman: quiet shoes, he says, for early rounds. He stops. 'Was I humming? I was humming. Sorry.'",
	hello = "Guess the tune", helloLog = "'YES! Nobody gets that one!' <N> bought your noodles. You've had it stuck in your head ever since.",
} }))

-- ── Jooah Pyo: a shout ────────────────────────────────────────────────────────
add(K.story("npc_jooah_pyo", {
	{ key = "1", title = "On Your Word",
		text = "<N> wants you behind her at the range. 'Say now. Whenever you like. I have to loose on your word, not mine.' She draws. Her arm is steady. Her eyes are not. She has never once loosed an arrow she wasn't sure of.",
		choices = {
			{ label = "Say 'now', early", result = { close = true, setFlags = { "@now" }, next = "2", log = "She loosed with her eyes half shut. Outer ring: her worst ever. She stared at it. 'It still hit. It doesn't have to be the middle. It has to be in time.'" } },
			{ label = "Wait till she's ready", result = { next = "2", log = "Four minutes. Bullseye. 'That didn't help,' she said, kindly. 'But thanks for not rushing me. Everyone rushes me.'" } },
		} },
	{ key = "2", title = "The Tally in the Grip",
		text = "The grip of <N>'s second-hand bow has the last owner's tally cut into it: hundreds of marks. She's found out who it was. A retired D-rank who runs a fruit stall. She wants to ask about the misses. She's walked past the stall four times.",
		choices = {
			{ label = "Go to the fruit stall with her", result = { close = true, next = "3", log = "The woman knew the bow at once. 'Misses? Half of them! Every miss, the thing looked at me and not at my friends. A miss is a shout. You've been whispering, love.' <N> bought far too many apples." } },
			{ label = "Tell her misses don't matter", result = { next = "3", log = "'They matter to whoever made them.' She went by herself in the end, and came back with a bag of apples and an odd look. 'She says I've been whispering.'" } },
		} },
	{ key = "3", title = "Three Seconds", tags = { "people", "story", "danger" },
		text = "A break. <N> is on lookout on a roof, and you're beside her, when something comes round the corner at a bus queue. She's the only one with a line on it. It's a bad shot: wind, range, moving. She has three seconds. Her fingers won't open.",
		choices = {
			{ label = "Say NOW", clash = chk("willpower", 2, 6, 3, "Three seconds and a bad angle"),
				win = { close = true, willpower = 2, next = "4", log = "She loosed. It missed by a hand. The thing turned and looked at her, not the queue, and that was all the time the D-ranks needed. Her first miss. 'A shout,' she said, grinning and shaking." },
				lose = { next = "4", log = "One second. Two. Then her fingers opened, late. It hit the road behind. The thing flinched, and a D-rank had it. Nobody in the queue was touched. 'Late. But I let GO.'" } },
			{ label = "Say nothing; it's her shot", result = { next = "4", log = "She waited for the perfect line. It didn't come. A D-rank got there on foot with a second to spare. Nobody hurt. 'Forty-three for forty-three,' she said, like a bad mark." } },
		} },
	{ key = "4", title = "Two Columns",
		text = "<N> is cutting a new tally into the bow's grip, under the old owner's. Two columns: HITS, and SHOUTS. She holds out the little knife, handle first. 'You do one.'",
		choices = {
			{ label = "Cut the one you called at the range", requires = { flags = { "@now" } }, result = { close = true, sanity = 3, log = "The outer ring, the day you said 'now' early. 'That goes under shouts. It was the first.' The shouts column is the longer one now. Nobody's had to wait for her since spring." } },
			{ label = "Count the two columns", result = { close = true, sanity = 2, log = "Hits: sixty. Shouts: twenty-two. A rookie asked last week if it's true she's never missed. 'I miss all the time,' she said, proudly." } },
		} },
}, { minAge = 15, after = {
	text = "At the fair, a girl has stood at the archery stall for ten minutes with the bow drawn. The stallholder is looking at his watch. 'She never misses. She never shoots, either.' There's a queue. She looks round at you, as if you might say something.",
	hello = "Say 'now'", helloLog = "<N> loosed. Outer ring. She stared at it, then laughed out loud. 'It still hit. Who knew?'",
} }))

-- ── Seungjae Ok: where do we stand? ───────────────────────────────────────────
add(K.story("npc_seungjae_ok", {
	{ key = "1", title = "The Boss Has a Mop",
		text = "<N>'s class is on the laundry's flat roof. The washing lines are tunnels. Nine E-ranks and a porter are the raid party. 'I need a boss,' he says, and hands you a mop. 'Be as fair or as foul as you like. They'll meet both.'",
		choices = {
			{ label = "Play it mean: go for the healer", result = { close = true, strength = 1, setFlags = { "@mean" }, next = "2", log = "Three pupils forgot where to stand. 'Good! Better here than there!' They ran it nine times. By the ninth you couldn't get near the healer with a mop or anything else." } },
			{ label = "Play it gentle", result = { next = "2", log = "Everyone stood in the right place and felt marvellous. He thanked you. Later you saw him on the roof by himself, running it again in his head, looking worried." } },
		} },
	{ key = "2", title = "One in Four",
		text = "One of <N>'s pupils, an E-rank called Eun-bi, wants to try a C-rank Gate with a real team. The numbers say one in four. He's told her for a year that rank isn't everything. Now she believes him. 'Did I lie to her?' he asks you.",
		choices = {
			{ label = "Say: tell her the number. Let her pick", clash = chk("charisma", 2, 6, 3, "A teacher who hates the word 'can't'"),
				win = { close = true, next = "3", log = "He drew it on the board: one in four. She looked a long time. 'Then I'll go as the porter, stand where you taught me, and watch.' She came back with notes. He teaches from them now." },
				lose = { next = "3", log = "He couldn't say it. He said 'be careful', which isn't a number. She went. She came back, by the width of a door. She wasn't angry with him. He was." } },
			{ label = "Say hope is what he's for", result = { next = "3", log = "She went with his blessing and a diagram. She came back with a limp and a story. The class cheered. He smiled, and afterwards stood a while by the empty chairs from other years." } },
		} },
	{ key = "3", title = "Three Chairs",
		text = "The guild wants <N> full time, at triple pay. No more Tuesdays and Thursdays. He's tired. There are three chairs in the room above the laundry that nobody sits in. 'Sixty of mine are fine. Three aren't. I don't know if I'm helping.'",
		choices = {
			{ label = "Write the sixty names up with him", result = { close = true, intelligence = 1, next = "4", log = "Sixty names, and what each does now. Forty still raid. A dozen are porters. Two teach classes of their own, above other shops. He hadn't known about the two. He sat down on a child's chair." } },
			{ label = "Tell him to take a rest", result = { next = "4", log = "He took a season off. A D-rank ran the class from his diagrams, badly. He came back in spring 'to correct a few things', and stayed. The guild's still waiting for an answer." } },
		} },
	{ key = "4", title = "Standing Room",
		text = "Thursday. The room above the laundry is full; people are standing at the back. On the board, in <N>'s writing: WHERE DO WE STAND? But he's late back from a raid. Thirty pupils are looking at you.",
		choices = {
			{ label = "Pick up the mop", requires = { flags = { "@mean" } }, result = { close = true, sanity = 3, log = "'I'm the boss. I go for the healer first.' Like on the roof. They were in place before you'd finished. He watched from the door, dusty. 'They don't need me,' he said, very pleased. 'That was always the idea.'" } },
			{ label = "Read them page nine till he comes", result = { close = true, sanity = 2, intelligence = 1, log = "You read badly. A porter corrected you. He came in at the end and marked your reading: six out of ten. 'Thursday. Bring a pencil.'" } },
		} },
}, { after = {
	text = "A sign on a laundry door: PHYSICS FOR THE CURIOUS. TUES & THURS. FREE. BRING A PENCIL. Upstairs, a teacher is drawing a see-saw on a blackboard. 'Nine tenths of it is where you stand. So. Where do we stand?' He points the chalk at you.",
	hello = "Guess", helloLog = "Wrong. 'Good!' said <N>. 'Now we know one place not to stand.' You stayed for the whole class.",
} }))

-- ── Yeoreum Ha: you, plus one ─────────────────────────────────────────────────
add(K.story("npc_yeoreum_ha", {
	{ key = "1", title = "The Monthly Sheet",
		text = "The monthly clear sheets are out. <N> has done one more than you. Again. She's brought both sheets round, and a highlighter. 'Look. There. Your worst week. What happened?' She isn't gloating. She really wants to know.",
		choices = {
			{ label = "Tell her next month's yours", result = { close = true, strength = 1, next = "2", log = "'GOOD.' You trained like a mad thing and beat her by one. She was at your door at dawn with the sheet, a face like thunder, and a box of buns. 'Plus one. Enjoy it. It's the last.'" } },
			{ label = "Say well done", result = { next = "2", log = "'Don't be nice. Be better. It's no good if you're not trying.' She left the highlighted sheet on your doorstep. It was, in its way, kind." } },
		} },
	{ key = "2", title = "A Fair Race", tags = { "people", "story", "danger" },
		text = "A mix-up: you and <N> are down for the same D-rank raid. She's thrilled. A fair race, same Gate, same day. Halfway in, a rookie gets cut off behind a fall of rock. Going back for him means losing the count.",
		choices = {
			{ label = "Go back for the rookie", hint = "A D-rank Gate.", requires = { form = HUNTERS }, clash = mon(2, 0.8, "What cut the rookie off"),
				win = { close = true, strength = 1, willpower = 1, setFlags = { "@rookie" }, next = "3", log = "You went back. After one furious second, so did she. You got him out between you. Final count: four each. 'A TIE,' she said, appalled. She bought the rookie dinner." },
				lose = { vitality = hurt(2, 0.5), setFlags = { "@rookie" }, next = "3", log = "It had the better of you till she skidded in beside you. The rookie walked out. You limped. 'You lost count for him. I'll allow it. Once.'" } },
			{ label = "Shout to her: the rookie's cut off", clash = chk("charisma", 2, 5, 3, "A rival in the middle of a count"),
				win = { next = "3", log = "She heard. She dropped her count and went. She came out with the rookie over her shoulder. 'That's on your tally, not mine. I only carried.'" },
				lose = { next = "3", log = "She didn't hear. A tanker fetched the rookie. She found out afterwards, and sent the rookie her bonus. She never told you. He did." } },
		} },
	{ key = "3", title = "Winning Is Horrible",
		text = "A bad stretch. Never mind why: you haven't cleared a Gate in two months. <N> turns up at your door. She's well ahead, of nothing. 'I don't know what to do,' she says. 'I'm winning. It's horrible.'",
		choices = {
			{ label = "Tell her to set a mark of her own", clash = chk("charisma", 2, 6, 3, "A rival with nobody to chase"),
				win = { close = true, next = "4", log = "'A goal that isn't you,' she said, like a foreign word. She picked the Gates nobody signs for. The wet ones. She's done forty. She brings you the list anyway. 'So you know what to beat.'" },
				lose = { next = "4", log = "'I wrote ten goals. They were all you in a different hat.' So she sat on your step till you got up. That was a goal, of a kind." } },
			{ label = "Say you'll be back", result = { close = true, next = "4", log = "'You'd better.' She left the laminated slip on your table, 'on loan'. One point. You looked at it most mornings. It worked." } },
		} },
	{ key = "4", title = "Exactly Level",
		text = "Years on. The Association gives out long-service bars, and you and <N> are called up together, in the same hall as that first test. The clerk reads out the two totals. They're the same. Exactly. She turns to you, slowly.",
		choices = {
			{ label = "Say: the rookie makes it plus one. Hers", requires = { flags = { "@rookie" } }, result = { close = true, sanity = 3, log = "The one you both went back for. 'He's a C-rank now. He sends me a card.' Then: 'No. Half each.' She'd never split anything in her life. She wrote it on the slip: 0.5." } },
			{ label = "Call it a draw", result = { close = true, sanity = 2, log = "'A DRAW,' she said, as if it were a rude word. Then she shook your hand with both of hers. 'Same time next year. Don't stop. I'm not saying that to be nice.'" } },
		} },
}, { after = {
	text = "A stranger stops you outside the swimming baths with a laminated card. Lane times. 'Same session as you. Same day. I was one second faster.' She taps it. 'I thought you ought to know.' You've never seen her before. You're almost sure.",
	hello = "Ask what her goal is", helloLog = "'You, plus one,' said <N>. She looked puzzled. 'I don't know why. Don't stop, will you?'",
} }))

-- ── Jaemin Do: the blazer ─────────────────────────────────────────────────────
add(K.story("npc_jaemin_do", {
	{ key = "1", title = "The Envelope",
		text = "<N>'s little sister does all his forms. She thinks he works in a warehouse. She's on your doorstep with an Association envelope she found: HUNTER LICENCE, DO JAEMIN. She holds it out. She doesn't ask anything. She waits.",
		choices = {
			{ label = "Tell her the truth, gently", result = { next = "2", log = "She listened with her arms folded. 'I knew. Warehouses don't give you THAT.' She meant the scar. 'I'll do his Gate forms too, then. He ticks the wrong boxes.'" } },
			{ label = "Say it's his to tell", result = { close = true, next = "2", log = "She put it back exactly where she'd found it. He told her himself a month later, badly, over noodles. 'I KNOW. I've been waiting. You tick the wrong boxes.'" } },
		} },
	{ key = "2", title = "Fees by Friday", tags = { "people", "story", "danger" },
		text = "School fees are due on Friday. <N> has signed for three wet Gates this week, at night. He's grey with it. 'You don't know of anything else going, do you? Anything. I'll carry.'",
		choices = {
			{ label = "Take the worst one with him", hint = "A wet D-rank Gate, at night.", requires = { form = HUNTERS }, clash = mon(2, 0.9, "A wet D-rank Gate at night"),
				win = { close = true, strength = 1, money = { 1, 3 }, next = "3", log = "Back to back, in water to the knee. He fights like someone with a bill to pay: no show, no waste. He took his share straight to the school office, still dripping." },
				lose = { vitality = hurt(2, 0.6), next = "3", log = "It was worse than the sheet said. You dragged each other out, soaked. No pay for an unfinished Gate. He sat on the kerb with his head down. 'Friday,' he said." } },
			{ label = "Lend him the money", result = { close = true, money = { -4, -2 }, setFlags = { "@lent" }, next = "3", log = "He wouldn't take it. Then he took it, and wrote it in a notebook with the date. He paid it back in eleven weeks, in coins. That Friday he slept fourteen hours." } },
			{ label = "Go with him to ask the school for time", clash = chk("charisma", 2, 5, 3, "A school bursar"),
				win = { charisma = 1, next = "3", log = "The bursar looked at his hands, at the Gate dust in the creases, and gave him till the end of term. 'My brother's a porter,' she said." },
				lose = { next = "3", log = "The bursar had rules. He did the three wet Gates. He made Friday with an hour to spare, and a cough that lasted a month." } },
		} },
	{ key = "3", title = "Three Gates' Worth",
		text = "<N>'s sister has got into the good school. The blazer's on a chair, with the badge on. She won't put it on. 'It cost him three Gates. I counted.' She wants to leave school and get a job. She's already picked out a tie.",
		choices = {
			{ label = "Tell her what he'd say, if he could", result = { close = true, next = "4", log = "'He'd say the blazer IS the job.' 'He can't say things like that. He says eat your dinner.' 'It means the same.' She put it on. The sleeves were too long. He'd bought it to last." } },
			{ label = "Fetch him", result = { next = "4", log = "He came straight from a Gate, dust and all. He's no talker. He picked up the blazer and held it open, like a coat for a queen, and waited. She put her arms in. It was plenty." } },
		} },
	{ key = "4", title = "I'm the Parent",
		text = "Parents' evening. <N> is the parent. He's in his one good shirt, on a very small chair, and the teacher is saying his sister's top in maths: she could be an engineer, a doctor, anything. He's looking at his hands. He looks at you, by the door.",
		choices = {
			{ label = "Remind him of the notebook", requires = { flags = { "@lent" } }, result = { close = true, sanity = 3, log = "'Eleven weeks, in coins. Every won. She gets it from somewhere.' He laughed, and then couldn't stop wiping his face. The teacher passed him a tissue from a box shaped like a frog." } },
			{ label = "Give him a thumbs-up", result = { close = true, sanity = 2, log = "On the way out his sister took his arm. 'Engineer. I'll build Gates that don't leak. You can retire.' 'I'm not old enough.' 'Then hurry up,' she said." } },
		} },
}, { minAge = 15, after = {
	text = "A lad from the warehouse is at the school gate in his one good shirt, an hour early, holding a form he's filled in wrong. 'Parents' evening. I'm the parent. She's eleven. She's the clever one.' He shows you her report as if it were his own.",
	hello = "Help him with the form", helloLog = "<N> had ticked every wrong box. 'She usually does these. Don't tell her I asked.'",
} }))

-- ── Hyeri Gwak: number nineteen ───────────────────────────────────────────────
add(K.story("npc_hyeri_gwak", {
	{ key = "1", title = "Number Nineteen",
		text = "Thirty-two dogs, and <N> needs a hand with the evening feed. At the back there's a big scarred one that nobody gets near. 'Nineteen. Came out of a break zone. Won't take food from a hand. Don't try. Or try. I've given up telling people.'",
		choices = {
			{ label = "Sit by nineteen's kennel and wait", result = { close = true, willpower = 1, setFlags = { "@nineteen" }, next = "2", log = "An hour on cold concrete with a bowl. He came on his belly, an inch at a time, and ate with one eye on you. 'Three months I've tried. You've a dog's patience. That's praise.'" } },
			{ label = "Do the easy thirty-one", result = { next = "2", log = "Thirty-one bowls, sixty-two ears, one chewed bootlace. Nineteen watched from the back. 'He'll come round. Or he won't. Either's allowed.'" } },
		} },
	{ key = "2", title = "They've Gone Quiet",
		text = "Four in the afternoon, and all thirty-two dogs go silent at once. <N> has told the Association: dogs know, an hour before a Gate. They sent her a form. She looks at you. 'An hour. The primary school's two streets off.'",
		choices = {
			{ label = "Run to the school", clash = chk("charisma", 2, 6, 3, "A head teacher, and a warning from some dogs"),
				win = { close = true, charisma = 2, next = "3", log = "You said 'drill'. You didn't say 'dogs'. The head was a sensible woman. The playground was empty when the air over it went blue, fifty minutes on. Nobody ever knew why there'd been a drill." },
				lose = { next = "3", log = "The head wanted it in writing. So <N> came down the road with six dogs, all silent, all staring at one bit of sky. The head looked at the dogs. She rang the bell." } },
			{ label = "Ring the Association again", result = { next = "3", log = "They sent the form again. <N> went to the school herself, with six dogs. It was emptied in time. 'People,' she said to the dogs afterwards. 'Honestly.'" } },
		} },
	{ key = "3", title = "A Man Who Wants a Dog",
		text = "A man wants to adopt nineteen. He's nervous, in the wrong shoes; he lost his own dog in a break. <N> doesn't trust him. 'People leave.' She wants you to do the home visit. 'If I go, I'll find a reason. I always find a reason.'",
		choices = {
			{ label = "Do the visit, fairly", clash = chk("intelligence", 2, 5, 3, "A small flat and a nervous man"),
				win = { close = true, intelligence = 1, next = "4", log = "A clean flat, a new bed, a photo of an old dog on the fridge. You wrote: YES. She read it three times, hunting for a no. Nineteen walked out on a lead and didn't look back. She did that for him." },
				lose = { next = "4", log = "You wrote 'maybe'. She read it as 'no'. The man came every Saturday for two months to sit by nineteen's kennel. In the end the dog decided. Dogs are quicker than forms." } },
			{ label = "Tell her she has to go herself", result = { next = "4", log = "She went, looking for a reason. She found a man on his kitchen floor, practising how to sit so a scared dog wouldn't mind. She came back without nineteen, with a tin of his biscuits." } },
		} },
	{ key = "4", title = "Half Empty",
		text = "Sixteen dogs homed this year. <N> stands in the row of kennels with a hose, looking lost. 'I wanted an empty shelter. I never thought what I'd do in one.' Pinned to kennel nineteen is a photo: a scarred dog, asleep on a sofa.",
		choices = {
			{ label = "Sit down where you sat for nineteen", requires = { flags = { "@nineteen" } }, result = { close = true, sanity = 3, log = "The same cold concrete. She sat too. 'You waited an hour for him. Nobody waits for people like that.' 'You could.' Next week there was a sign on the gate: HELPERS WANTED. PATIENT ONES." } },
			{ label = "Ask about the dogs still here", result = { close = true, sanity = 2, log = "All sixteen, by name. Then, without being asked, the names of the sixteen people who'd taken the others. 'I'm getting better at people's,' she said, surprised." } },
		} },
}, { after = {
	text = "A woman with a pocket full of dog biscuits walks six dogs past your door, all on different leads, none tangled. One, a big scarred one at the back, stops and looks at you for a long moment, as if it has nearly placed you.",
	hello = "Hold out a hand and wait", helloLog = "It took a while. He came. 'He doesn't do that,' said <N>. 'You've a dog's patience.'",
} }))

-- ── Goeun Byeon: the getting down ─────────────────────────────────────────────
add(K.story("npc_goeun_byeon", {
	{ key = "1", title = "Tuesday",
		text = "The threat about Tuesday has come due. <N> is at the practice ground at dawn, in the pose, cloak and all. You arrive. She points at you. Then her arm droops. 'I planned the entrance,' she says. 'I didn't plan what the duel is OF.'",
		choices = {
			{ label = "Suggest a race up the rope", result = { close = true, strength = 1, setFlags = { "@duel" }, next = "2", log = "She went up like a cat and did the pose at the top. Then she looked down. 'I didn't plan the getting down.' You talked her down, knot by knot. 'This never happened. Rivals' honour.'" } },
			{ label = "Suggest breakfast", result = { close = true, next = "2", log = "'A truce! For strategic reasons!' She ate four buns and told you her whole plan to defeat you. It had a drawing. You're a lot taller in the drawing." } },
		} },
	{ key = "2", title = "No Notes",
		text = "No notes for two weeks. You hear why: in a D-rank raid, <N> came face to face with something you can't pose at, and froze. Her letterbox is stuffed with her own unsent drafts. WE MEET AG. SO, MY RIV. None of them finished.",
		choices = {
			{ label = "Leave HER a note: WE MEET AGAIN", result = { close = true, next = "3", log = "Under her door, in capitals. By morning a reply was taped to yours: YOUR HANDWRITING IS VILLAINOUS. TUESDAY. She was at the practice ground, pale, doing the entrance till her knees stopped shaking." } },
			{ label = "Knock, and ask if she's all right", result = { next = "3", log = "'Rivals don't ASK.' Then she opened the door. She'd been drawing the thing that scared her, over and over, in a silly hat. 'It helps.' You added a moustache." } },
		} },
	{ key = "3", title = "The Other Sort",
		text = "Two big-name Hunters are on the noodle shop's television, in a real feud: lawyers, a guild split down the middle. <N> watches with her chopsticks in the air. 'Is THAT what it's meant to be? They'd let each other fall. I've a pose for catching you. I practised.'",
		choices = {
			{ label = "Say hers is the better sort", result = { close = true, next = "4", log = "'There's SORTS?' She lit up like a lamp. 'Then I'm the best of my sort.' She showed you the catching pose. It was, in fact, a rather good catch." } },
			{ label = "Say rivals are for pushing each other", result = { strength = 1, next = "4", log = "'PUSH! Yes!' She set you a training list as long as your arm, and did it all herself first, to check it was horrible enough. You both got better. Don't tell her that's friendship." } },
		} },
	{ key = "4", title = "No Speech at All", tags = { "people", "story", "danger" },
		text = "A break. A wall gives under you; whoever you are, you're going over, and it's a long way down. Then there's a hand round your wrist. No entrance. No pose. No speech. Only <N>, flat on her front on the broken edge, holding on with both hands.",
		choices = {
			{ label = "Say: you never planned the getting down", requires = { flags = { "@duel" } }, result = { close = true, sanity = 3, log = "'I HAVE NOW.' Knot by knot, the way you talked her down the rope. At the bottom she did the pose, late. 'My rival,' she told the medics, 'is not allowed to fall. It's in the rules. I wrote them.'" } },
			{ label = "Hold on", result = { close = true, sanity = 3, strength = 1, log = "She hauled you up without a word, which for her is a miracle. 'I FORGOT the speech.' 'It was better.' She thought about that all week. The next note said only: TUESDAY?" } },
		} },
}, { after = {
	text = "A note under your door: WE MEET AGAIN. You've never met. Next day a young woman drops off a low wall in front of you, lands badly, and strikes a pose. 'So!' Then she stops. 'I don't know why I did that. I had a whole speech. Who ARE you?'",
	hello = "Ask to hear the speech", helloLog = "It had three parts. You clapped. 'People don't CLAP,' said <N>, delighted, and did the leaving pose twice.",
} }))

-- ── Seonho Guk: two letters ───────────────────────────────────────────────────
add(K.story("npc_seonho_guk", {
	{ key = "1", title = "A Long Balcony",
		text = "<N> lets you see the balcony. Forty tomato plants, each with a label. He talks to them, low, like a man reporting in. His phone goes, on the rail. He looks at it the way other people look at a Gate.",
		choices = {
			{ label = "Water the plants while he's gone", result = { close = true, setFlags = { "@plants" }, next = "2", log = "The labels aren't kinds of tomato. They're raids. Dates. He came back at midnight and saw you'd read them. 'Each one's a call I didn't turn down. It's a long balcony.'" } },
			{ label = "Say: let it ring", result = { next = "2", log = "It rang nine times. His hand shook on the rail. On the tenth he picked it up. 'I know,' he said, going. 'But what if it's the one where it mattered?'" } },
		} },
	{ key = "2", title = "Always There",
		text = "The guild wants a new poster: <N>, shield up, and the words ALWAYS THERE. He's at the shoot, in full kit, under the lights, and he can't lift his arm. Nothing's wrong with the arm. The photographer's waiting. The press officer is tutting.",
		choices = {
			{ label = "Tell them he's done for today", clash = chk("willpower", 2, 6, 3, "A guild's press officer"),
				win = { close = true, willpower = 1, next = "3", log = "You said the word he can't. 'No.' The press officer went purple. Outside, <N> said, 'How did you do that?' 'Two letters.' He practised it all the way home. Quietly." },
				lose = { next = "3", log = "They talked over you. He lifted the arm. The poster's on every bus stop now: ALWAYS THERE. He can't look at it. He takes the long way to the shops." } },
			{ label = "Stand where he can see you", result = { next = "3", log = "He got the arm up, looking at you and not the lens. It's an odd poster. He seems to be holding the shield over one particular person. People like it and can't say why." } },
		} },
	{ key = "3", title = "Four in the Morning",
		text = "The phone, at four in the morning. An ordinary B-rank Gate. Three other tankers are on tonight's list. <N> isn't needed. What's needed is for him to say so. He asked you to be here for this. He's holding the phone like something hot.",
		choices = {
			{ label = "Say it with him", clash = chk("charisma", 2, 6, 3, "Eleven years of never turning one down"),
				win = { close = true, next = "4", log = "'No,' he said. You said it too, for company. 'Not tonight. Ring Kang.' Nothing happened. The raid went fine. He sat among the tomatoes till the sun came up, astonished." },
				lose = { next = "4", log = "He got as far as 'N'. Then: 'On my way.' But on the stairs he rang back. 'After this one, take me off Tuesdays.' One day in seven. It was a start." } },
			{ label = "Take the phone; say he's ill", result = { next = "4", log = "You lied for him. It worked for a night. In the morning he rang them himself. 'I wasn't ill. I was tired. Write that down instead.' You'd never heard him say so much." } },
		} },
	{ key = "4", title = "A Year",
		text = "<N> has asked the guild for a year off. To everyone's surprise, they've said yes; the dispatcher cried. He's at the desk, handing in his phone. His hand won't quite let go of it. He looks round for you.",
		choices = {
			{ label = "Offer to water the balcony", requires = { flags = { "@plants" } }, result = { close = true, sanity = 3, log = "'All forty. I know what the labels mean.' He let go of the phone. 'There'll be new ones in spring. I'll label them something else. Kinds of tomato, maybe.' It was, you're nearly sure, a joke." } },
			{ label = "Say: it'll still ring. For Kang", result = { close = true, sanity = 2, log = "'Poor Kang,' he said, and let go. He sent one postcard to the guild hall: a lake. On the back, two letters. NO. And under them, smaller: 'Back in spring. Probably.'" } },
		} },
}, { after = {
	text = "A big, quiet man on the next balcony grows tomatoes: forty pots, each with a label. He mends buses. The plants, he says, don't ask how he's doing. His phone buzzes on the rail. He looks at it, lets it ring, and looks pleased with himself.",
	hello = "Ask what the labels say", helloLog = "'Kinds of tomato,' said <N>. 'What else would they be?' But he frowned, as if there'd once been another answer.",
} }))

-- ── Amara Diallo: the door with the queue ─────────────────────────────────────
add(K.story("npc_amara_diallo", {
	{ key = "1", title = "Per Patient",
		text = "The guild lawyer's first letter hangs over <N>'s kettle, in a frame. The second has come. She'd rather mend than read, so she hands it to you, with a porter's wrist in her other hand. It says: stop, or be fined per patient.",
		choices = {
			{ label = "Read it out as a very grand pigeon", result = { close = true, charisma = 1, setFlags = { "@voice" }, next = "2", log = "The whole queue laughed. A porter did paragraph two as a frog. 'Per patient! Then let's make it worth their stamp.' Fifty-one that night. She framed the second letter too." } },
			{ label = "Read it straight; it's serious", result = { next = "2", log = "She heard it all, hands never stopping. 'They've put a price on a wrist.' She was quieter that night. She still saw forty." } },
		} },
	{ key = "2", title = "The Third Letter",
		text = "A third letter: a hearing. <N> could lose her licence to heal at all. Word's got round, and tonight's queue runs the length of the platform. At the front is an old man with a hand like a claw. Further down, a man in a good coat has a camera.",
		choices = {
			{ label = "Help her move the clinic every night", clash = chk("intelligence", 2, 6, 3, "A guild's lawyers and a subway map"),
				win = { intelligence = 1, next = "3", log = "A new platform each night, the word passed by porters and cleaners. The lawyers watched platform six for a week and caught a busker. She mended the old man's hand under a clock at the end of the line." },
				lose = { next = "3", log = "They found the new platform by Thursday. The man in the coat photographed her mending the old man's hand. She looked into the lens and finished the job. 'Get my good side.' The papers used it." } },
			{ label = "Tell her to do it in the open", result = { close = true, next = "3", log = "She put up a notice: CLINIC AS USUAL. HEARING ON THE NINTH. ALL WELCOME. 'If they're going to stop me, they can do it where people are watching.'" } },
		} },
	{ key = "3", title = "Whose Healing Is It?",
		text = "A long table, three guild lawyers. <N> has brought no lawyer. She's brought her aunt's bone-setting bag from Dakar. They ask her whose healing it is, hers or the guild's. She looks round at you, in the public seats.",
		choices = {
			{ label = "Bring in the queue", clash = chk("charisma", 2, 7, 3, "A hearing, and forty people from platform six"),
				win = { close = true, charisma = 2, next = "4", log = "Forty people in work boots filed in and stood along the wall. The old man held up his hand, and opened and shut it. Nobody spoke. The guild 'withdrew the matter'. Her contract ends at six o'clock now." },
				lose = { next = "4", log = "A dozen came; the rest were on shift. A small fine. The old man paid it at the desk, in coins, before she could stand. There's a jar on the platform now. It's never empty." } },
			{ label = "Let her speak for herself", result = { next = "4", log = "'In Dakar my aunt set bones for the whole street. Nobody paid. Everybody brought food.' She put the bag on the table. 'That's whose it is.' They fined her. She paid, and went straight to the platform." } },
		} },
	{ key = "4", title = "Her Name Nowhere",
		text = "A real room at last: the old ticket office at the end of platform six, given by the subway staff. A kettle. Two chairs. The porters want to paint a sign: THE DIALLO CLINIC. <N> has hidden the paint.",
		choices = {
			{ label = "Suggest a pigeon on the sign instead", requires = { flags = { "@voice" } }, result = { close = true, sanity = 3, log = "The very grand pigeon, from the night you read out the lawyer's letter. A porter painted it, in a wig. No name. The whole line calls it the Pigeon. All three letters hang inside, over the kettle." } },
			{ label = "Ask what her aunt's place was called", result = { close = true, sanity = 2, log = "'Nothing. It was the door with the queue.' So that's the sign, in three languages: THE DOOR WITH THE QUEUE. No name. She sent a photograph of it home." } },
		} },
}, { after = {
	text = "Midnight on the subway platform, and a small queue at a door that used to be a ticket office. Inside, a nurse from the day shift is strapping a cleaner's wrist for nothing. 'My hospital says I'm off duty. I read that. I disagree.'",
	hello = "Hold the lamp for her", helloLog = "The last one paid in oranges. 'In Dakar nobody paid my aunt,' said <N>, peeling one, 'and we never went hungry.'",
} }))

return out
