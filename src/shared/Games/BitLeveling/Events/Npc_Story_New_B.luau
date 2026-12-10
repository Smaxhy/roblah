--[[
	THEIR STORIES: THE NEW PEOPLE, B (ORIGINAL GAME CONTENT). People who work beside the Gates
	without a drop of mana (RosterNew_B.luau):

		Haesol Gam       thirty children, three games, and the one who went back for the rabbit
		Onyu Gyeong      the night clerk who won't shut the shop while anyone needs it
		Chaerin Myeong   a rookie reporter, the tape, and a story in a drawer
		Seungyeon Hae    the night doctor's jar, and the rule about names
		Mujin Ho         the armour mender's list, and what a thank-you is worth
		Yeji Seonu       four hundred birthday cards, and the one that came back
		Dowon Eo         three readings, and the night it took a fourth
		Hansol Bak       shelter nine, capacity three hundred, four hundred and thirty inside
		Malgeum Yu       a food cart at the tape, and then inside it
		Eunsol Tan       nine thousand reports, an index, and the right question
		Byeol Om         thirty minutes or it's free, and the alley with the tape across

	Every story is four beats along any path, branches on what you do, and its last beat has a
	choice that is only there if you made a certain earlier one (it names it). A life of any kind
	can play them: where a Hunter could do more, that choice is extra. Built with Npc_Kit.luau.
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

-- ── Haesol Gam: thirty ────────────────────────────────────────────────────────
add(K.story("npc_haesol_gam", {
	{ key = "1", title = "Stand There and Look Dangerous",
		text = "<N> has the class drill down to fifty-one seconds. She wants forty-five. She's chalked the route on the playground and asked you to play the Gate. 'Stand there and look dangerous.' A boy called Min-u asks if the Gate can be a dinosaur.",
		choices = {
			{ label = "Be a dinosaur Gate", result = { close = true, charisma = 1, next = "2", log = "You roared. Thirty children did Statues, Ducklings and Counting in forty-six seconds, screaming with joy. 'Again,' said <N>. 'Without the giggling.' There was giggling." } },
			{ label = "Be a serious Gate", result = { next = "2", log = "You stood and looked dangerous. Forty-nine seconds. Two children cried. <N> wrote: 'Too real. Use dinosaur.'" } },
		} },
	{ key = "2", title = "Twenty-Nine",
		text = "A real siren. <N>'s class comes out of school in a line, holding hands, counting. Twenty-nine. She counts again. Twenty-nine. The missing one is Min-u. He went back for the class rabbit.",
		choices = {
			{ label = "Go back in for him", clash = chk("agility", 2, 5, 3, "A corridor, a hutch and a siren"),
				win = { close = true, agility = 1, setFlags = { "@rabbit" }, next = "3", log = "He was at the hutch, trying to lift all of it. You took the rabbit; he took your hand. Thirty. <N> counted three more times, and then had to sit down." },
				lose = { next = "3", log = "You met him in the doorway, already coming out, rabbit under his jumper, very calm. Thirty. 'I did Ducklings by myself,' he told her. She laughed, then counted again." } },
			{ label = "Hold the line while she goes", result = { willpower = 1, next = "3", log = "Twenty-nine small hands, and you counting aloud so they'd keep counting too. She was back in ninety seconds with Min-u and the rabbit. 'Thirty,' said the whole line, before she could." } },
		} },
	{ key = "3", title = "A Sixth Game",
		text = "A month on, <N> still wakes up counting to thirty. She gets to thirty every time. She counts again anyway. She's added a fourth game to the drill, and a fifth, and begun a sixth. The children are getting muddled.",
		choices = {
			{ label = "Tell her three games are enough", clash = chk("charisma", 2, 6, 3, "A teacher who doesn't believe in 'enough'"),
				win = { close = true, next = "4", log = "'They know three. In the real one, they did three.' She crossed out four, five and six. It took her a week to stop reaching for the chalk." },
				lose = { next = "4", log = "She kept all six. The time went up to seventy seconds. In the end it was the children who said, 'Miss, can we just do Ducklings?' She listened. She usually does." } },
			{ label = "Offer to time it, so she needn't", result = { close = true, next = "4", log = "Every Friday, you and a stopwatch. She was allowed to watch, not to count. It was agony for her. By half term she could drink her tea through it." } },
		} },
	{ key = "4", title = "Eleven Pages",
		text = "The ministry has heard. A man in a suit comes to watch, with the eleven pages under his arm. Thirty children do Statues, Ducklings and Counting. Forty-four seconds. He looks at his pages. He looks at the rabbit, which one of them is carrying.",
		choices = {
			{ label = "Tell him who went back for the rabbit", requires = { flags = { "@rabbit" } }, result = { close = true, sanity = 3, log = "Min-u, the hutch, and the day you carried the rabbit out. 'So it's in the drill now,' said <N>. The new guide is three pages. Page three is called Rabbit Check." } },
			{ label = "Let the drill speak for itself", result = { close = true, sanity = 2, log = "'Forty-four seconds. Ours takes six minutes. On paper.' He asked for her chalk drawing. It's in a ministry booklet now. She says the picture isn't good enough." } },
		} },
}, { after = {
	text = "A primary teacher leads thirty children over the road in a line, holding hands, counting themselves. No sirens in this world; it's a trip to the park. 'Ducklings!' she calls. You find you've stopped to let them by, and you're smiling.",
	hello = "Count along", helloLog = "Thirty. <N> counted again anyway. 'Habit,' she said. 'I don't know where I got it.'",
} }))

-- ── Onyu Gyeong: let them in ──────────────────────────────────────────────────
add(K.story("npc_onyu_gyeong", {
	{ key = "1", title = "Stock-Take",
		text = "<N> has an accounts exam on Friday and a stock-take tonight. The textbook's open on the crisps. At four a raid team comes in, six of them, dusty, wanting hot water and somewhere to sit that isn't a kerb.",
		choices = {
			{ label = "Count the stock so <N> can study", result = { close = true, intelligence = 1, setFlags = { "@stock" }, next = "2", log = "Nine hundred items. The raid team helped, though nobody asked: an A-rank did the freezer. <N> passed, with a mark that made the boss blink." } },
			{ label = "Quiz <N> between customers", result = { close = true, next = "2", log = "Debits on the left. You learned that. So did the raid team, who began answering before <N> could. <N> passed. So, probably, would the tanker." } },
		} },
	{ key = "2", title = "Lock Up and Leave", tags = { "people", "story", "danger" },
		text = "Sirens. A Gate on the crossing, the third this year. The rule on the wall says LOCK UP AND LEAVE. <N> has the shutters half down when a woman runs up with a child. Then an old man. Then a rider with a dead phone. The shutters stop.",
		choices = {
			{ label = "Bring them in, then shut it", clash = chk("willpower", 2, 6, 3, "A shop front and a siren"),
				win = { close = true, willpower = 1, next = "3", log = "Eleven people behind the counter, shutters down. <N> handed out cup noodles and wrote each one in the book. 'I'll pay for them.' Nobody let that happen. All clear by five." },
				lose = { next = "3", log = "You got eight in. The shutters jammed a hand's width off the ground, and you both sat with your backs against them till the all-clear. Nothing came. <N>'s hands shook for an hour." } },
			{ label = "Say the rule's the rule", result = { cold = true, next = "3", log = "<N> looked at you, then at the woman with the child. The shutters went up, not down. 'You can go. I'm staying.' You stayed. But you'd said it." } },
		} },
	{ key = "3", title = "Double the Pay",
		text = "<N> has the accounts certificate, framed, by the till. And an offer: a desk job, days, across the river, double the pay. The boss says he'll shut the night shift if <N> goes. 'Nobody else'll do it. I checked.'",
		choices = {
			{ label = "Say: do both. Keep the shop's books", clash = chk("intelligence", 2, 6, 3, "The boss and his shoebox of receipts"),
				win = { close = true, intelligence = 1, next = { "4", 2 }, log = "You went through the shoebox. The shop lost money on everything but nights. The boss made <N> manager, days and books, and hired two for nights. <N> trained them. Kettle first." },
				lose = { next = { "4", 2 }, log = "The boss wouldn't hear it. <N> stayed on nights another year, certificate on the wall, offer in a drawer. 'Somebody always needs a phone.'" } },
			{ label = "Say take the job", result = { next = { "4", 2 }, log = "The shop went dark at eleven. For a month the Hunters stood at the door at four, looking in. Then <N> began dropping by after work, 'just to check the kettle'." } },
		} },
	{ key = "4", title = "A New Notice",
		text = "Four in the morning. The only light on the crossing is the shop. Behind the till, somebody new has a kettle going and a textbook open. On the wall where the rule used to be, there's a new notice, in <N>'s handwriting.",
		choices = {
			{ label = "Ask if the freezer's been counted", requires = { flags = { "@stock" } }, result = { close = true, sanity = 3, log = "'An A-rank does it, every quarter. It's tradition.' It began at the stock-take you counted. <N> came out of the back office, saw you, and put the kettle on." } },
			{ label = "Read the notice", result = { close = true, sanity = 3, log = "IF THE SIRENS GO: LET THEM IN. THEN LOCK UP. THEN COUNT THE NOODLES. And smaller: 'Somebody always needs a phone.' <N> came out of the back and put the kettle on." } },
		} },
}, { after = {
	text = "Four in the morning, and the only light on the street is a convenience store. The clerk has a kettle going and an accounts book under the till. No Gates here; only people who can't sleep. 'The usual?' says the clerk. You've never been in before.",
	hello = "Say yes, the usual", helloLog = "<N> gave you cup noodles and hot water without asking which. It was the right one.",
} }))

-- ── Chaerin Myeong: behind the tape ───────────────────────────────────────────
add(K.story("npc_chaerin_myeong", {
	{ key = "1", title = "The Car Park",
		text = "<N> wants to write what a raid costs. Not the loot: the porter's wife in the hospital car park at three in the morning. Her editor says nobody prints that. She has the wife's address and no nerve to knock. 'Come with me? You've a kind face. I've a camera face.'",
		choices = {
			{ label = "Go, and carry her camera bag", result = { close = true, charisma = 1, setFlags = { "@knock" }, next = "2", log = "The wife made tea and talked for two hours. <N> took no photos, and wrote the best thing she's ever written. Page nine. Four hundred letters came." } },
			{ label = "Tell her to go without the camera", result = { next = "2", log = "She stood on the step for ten minutes. Then she knocked. Page nine. Four hundred letters. 'I nearly took a picture of the door. I'm glad I didn't.'" } },
		} },
	{ key = "2", title = "Round the Side", tags = { "people", "story", "danger" },
		text = "A big Gate, a big guild, and a press pen two streets back. <N> has found a way in round the side: a loading bay. 'Ten minutes. I'll get what a raid really looks like.' She's got one leg over the barrier. The tape, she says, is for other people.",
		choices = {
			{ label = "Pull her back", clash = chk("strength", 2, 5, 3, "<N>, halfway over a barrier"),
				win = { next = "3", log = "You had her by the camera strap. She was furious for a minute. Then the loading bay's roof came down, with nobody under it. She looked for a long time. 'Right. That's what the tape's for.'" },
				lose = { vitality = { -6, -3 }, next = "3", log = "She was over before you'd a grip, so you went after her. A lump of roof caught your shoulder. She dragged you out by the collar. The camera stayed in there. She's never mentioned it." } },
			{ label = "Go in with her", hint = "Something is loose in there.", requires = { form = HUNTERS }, clash = mon(2, 0.7, "What's loose in a loading bay"),
				win = { close = true, strength = 1, next = "3", log = "Something small and fast was loose in there. You dealt with it. She got one photo: your back, between her and it. The paper wouldn't print it. It's in her wallet." },
				lose = { vitality = hurt(2, 0.5), next = "3", log = "It was faster than you. You both got out, you limping, she with a cracked lens and a white face. 'I've been stupid. Say it.' You hadn't the breath." } },
		} },
	{ key = "3", title = "Two Ranks Too Low",
		text = "<N> has a real one. A Gate measured two ranks too low, a guild that knew, a team sent in too weak. She has the readings. Her editor has a call from the owner. It's going in the drawer. 'A bigger paper would take it. I'd lose this job. Or I wait.'",
		choices = {
			{ label = "Help her get it printed here", clash = chk("charisma", 2, 7, 3, "A tired editor and a deep drawer"),
				win = { close = true, charisma = 2, next = { "4", 2 }, log = "You sat in his office till the cleaners came. At ten he rang the owner back and said a word editors don't say to owners. Small paper, front page. The guild was fined." },
				lose = { next = { "4", 2 }, log = "He wouldn't. She waited. Six months on, another team went into a Gate measured wrong, and then every paper had the story but hers. She doesn't talk about those six months." } },
			{ label = "Say take it to the bigger paper", result = { next = { "4", 2 }, log = "She cleared her desk into a carrier bag. Front page, her name on it. The guild was fined. Her old editor sent one line: 'Two sources. Good.' She framed it." } },
		} },
	{ key = "4", title = "Where to Knock",
		text = "A press pen, two streets back from a Gate. A rookie in it is eyeing a lamp post. <N> is beside him, older, with a notebook and no camera. 'You can't see anything from here,' he says. 'No,' says <N>. 'Come on. I'll show you where to knock.'",
		choices = {
			{ label = "Ask if she remembers the porter's wife", requires = { flags = { "@knock" } }, result = { close = true, sanity = 3, log = "'Two hours, a pot of tea, and you carrying my camera bag so I couldn't cheat.' She tapped the rookie's head with her notebook. 'That's the job. That, and the tape.'" } },
			{ label = "Buy her a coffee, for once", result = { close = true, sanity = 2, log = "'With your last coins?' 'No.' 'Then it doesn't count.' But she drank it. Her name was on that morning's front page. She hadn't mentioned it." } },
		} },
}, { after = {
	text = "A young reporter is up a lamp post outside the town hall, one arm round the pole, photographing a ribbon being cut. 'You can't see anything from the pen!' In this world that's the riskiest thing she covers. 'Hold my bag?'",
	hello = "Hold the bag", helloLog = "<N> got the shot and bought you coffee with her last coins. It felt like a tradition.",
} }))

-- ── Seungyeon Hae: the jar ────────────────────────────────────────────────────
add(K.story("npc_seungyeon_hae", {
	{ key = "1", title = "The Jar",
		text = "On the windowsill of the night doctors' room is a jar. A tooth. A blue splinter. A bent coin. 'Things I've taken out of Hunters. I don't know why I keep it.' She doesn't learn their names till they're out of danger. She's told you that twice, as if you'd argued.",
		choices = {
			{ label = "Ask whose the coin was", result = { close = true, setFlags = { "@coin" }, next = "2", log = "A long pause. 'A porter. It was in his shirt pocket. It stopped something. Mr Seo. He brings rice cakes at New Year. I do know his name. Don't tell anyone.'" } },
			{ label = "Say it's a good jar", result = { next = "2", log = "'It's a horrible jar.' But she turned it a little, so you could see the blue one catch the light." } },
		} },
	{ key = "2", title = "Worth More",
		text = "Three in the morning, forty waiting. A guild manager wants his striker seen first. 'He's worth more than the rest of this room.' The striker has a cut hand. Next on <N>'s list is a porter with mana burn to the elbow. The manager turns to you. 'You look sensible. Tell her.'",
		choices = {
			{ label = "Tell him the list is the list", clash = chk("willpower", 2, 6, 3, "A guild manager at three in the morning"),
				win = { close = true, willpower = 1, next = "3", log = "You said it twice. The striker, who had better manners than his manager, went and sat at the back. <N> had the manager walked out. She didn't look at you. She did pass you a coffee." },
				lose = { next = "3", log = "He talked over you. He'd have talked over a wall. <N> came out, looked at him for two seconds, and said, 'You can wait.' It wasn't good news this time." } },
			{ label = "Stay out of it", result = { next = "3", log = "She dealt with it herself. She always does. But you saw her look round the room for you first." } },
		} },
	{ key = "3", title = "Forty Minutes",
		text = "Six in the morning. <N> is on the ambulance bay step in her coat, not going home. A Hunter came in tonight whom she'd patched up four times before. She knew his name. 'He'll be fine. That isn't the point. For forty minutes I couldn't think. That's the point.'",
		choices = {
			{ label = "Say the rule costs more than it saves", clash = chk("charisma", 2, 6, 3, "A doctor who's made up her mind"),
				win = { close = true, next = "4", log = "She said nothing for a long time. 'I've been doing it wrong for six years. Possibly.' From her, that's a speech. Next week the board had names on it, not bed numbers." },
				lose = { next = "4", log = "'You weren't in the room,' she said. That was fair. She went back to bed numbers for a while. Then, without a word to anyone, she didn't." } },
			{ label = "Sit on the step with her", result = { close = true, sanity = 1, next = "4", log = "Neither of you spoke till the day shift came. 'Thank you for not saying anything clever.' She learned his name properly after that. And a few more." } },
		} },
	{ key = "4", title = "A Whole Shift",
		text = "Seven in the morning. <N> comes through the double doors at the end of a night, peels off her gloves, and stops. She looks back at the board. She counts it. She counts it again, with her finger. Nobody lost. Not one. A whole shift.",
		choices = {
			{ label = "Give her a coin for the jar", requires = { flags = { "@coin" } }, result = { close = true, sanity = 3, log = "A bent coin of your own, the same year as Mr Seo's. 'For the ones who walked out.' It's in the jar. She's begun a second jar. It's filling faster." } },
			{ label = "Say nothing; put the kettle on", result = { close = true, sanity = 2, log = "She drank it standing, looking at the board. 'It won't happen again for a year.' 'I know. Still.' 'Still,' she said, and very nearly smiled." } },
		} },
}, { after = {
	text = "The night doctor in the emergency room looks at you for two seconds. 'You can wait.' It's a sprained wrist; here it's all sprained wrists and kitchen burns. On her windowsill is a jar with nothing in it but one bent coin.",
	hello = "Ask about the coin", helloLog = "'I don't know,' said <N>. 'I found it in my coat. I keep thinking it belongs to somebody.'",
} }))

-- ── Mujin Ho: came home ───────────────────────────────────────────────────────
add(K.story("npc_mujin_ho", {
	{ key = "1", title = "Reading Dents",
		text = "<N> lays a breastplate on the bench and makes you read it. The dents are all on the left, low. 'He drops his left hand when he's tired. Next time it'll be his ribs. I can mend the plate. I can't mend the habit.'",
		choices = {
			{ label = "Offer to tell the Hunter", result = { close = true, charisma = 1, next = "2", log = "A C-rank, twice your size. You told him about his left hand. He stared. 'Nobody's ever said. Thank you.' <N> heard about the thank-you. The next mend was free." } },
			{ label = "Say that's the Hunter's business", result = { next = "2", log = "'It's my plate. It's my business if it comes back empty.' He tied a note to the strap. Whether it was read, he never knew." } },
		} },
	{ key = "2", title = "Not Served",
		text = "The guild man from <N>'s wall, NOT SERVED, is back. He's holding a helmet split nearly in two. 'It's my nephew's. He's E-rank. He's nineteen. He goes in again on Monday.' He still hasn't said please. He's trying. You can see him trying.",
		choices = {
			{ label = "Tell him the word", result = { close = true, next = "3", log = "'It's please,' you said. He looked as if you'd hit him. Then he said it, very quietly, to the helmet. <N> took it, and took a rubber to the wall." } },
			{ label = "Say the nephew's not on the list", result = { intelligence = 1, next = "3", log = "<N> thought about that. 'Hm.' He mended it, wrote 'for the nephew' on the ticket, and left the uncle on the wall. 'He can earn his own way off.'" } },
		} },
	{ key = "3", title = "Rush Job",
		text = "A big break, and every team in the district is going in. The queue's out of <N>'s door: straps, buckles, a cracked shield. He doesn't do rush jobs. He's said so for thirty years. He looks at the queue, and at you, and at his two hands.",
		choices = {
			{ label = "Be his second pair of hands", clash = chk("intelligence", 2, 6, 3, "Forty straps in an hour"),
				win = { close = true, intelligence = 2, setFlags = { "@hands" }, next = "4", log = "He cut; you riveted. Forty straps, eleven buckles, one shield. 'Clean rivets,' he said, the first praise you'd had from him. Every one of them came home." },
				lose = { setFlags = { "@hands" }, next = "4", log = "You were slow. He redid two of your rivets without a word. Thirty-one jobs out of the door, not forty. All thirty-one came home. He counted." } },
			{ label = "Tell him to pick the ones that matter", result = { next = "4", log = "'They all matter.' He did the shields, then the helmets, then shut the door on the rest and hated himself for a week." } },
		} },
	{ key = "4", title = "Thank You, Twice",
		text = "A porter comes in with a helmet. The dent in it is the size of a fist. She puts it on the bench, and beside it a bag of persimmons, and says thank you. Then she says it again. <N> is looking at the dent, and saying nothing at all.",
		choices = {
			{ label = "Show him whose rivets held", requires = { flags = { "@hands" } }, result = { close = true, sanity = 3, log = "Yours, from the day of the rush job. He ran his thumb over them. 'Clean. I said so.' He wrote your name under his in the ticket book. In pencil. But he wrote it." } },
			{ label = "Thank her for coming back", result = { close = true, sanity = 2, log = "'That's my line,' said <N>. He mended it for nothing, and hung the persimmons on the nail where the list used to be. There are fewer names on that wall every year." } },
		} },
}, { after = {
	text = "A cobbler's shop with a list on the wall: NOT SERVED. Three names. 'Didn't say thank you,' says the old man at the bench. In this world he mends shoes. He turns your boot over. 'You walk on the outside of your foot. Hm.'",
	hello = "Say please", helloLog = "'Hm.' <N> mended it while you waited. 'You'll do. I don't know why I think I've said that before.'",
} }))

-- ── Yeji Seonu: many happy returns ────────────────────────────────────────────
add(K.story("npc_yeji_seonu", {
	{ key = "1", title = "Return to Sender",
		text = "<N> has a drawer under counter four that she doesn't open in front of people. You're there when a card comes back in the post, stamped RETURN TO SENDER. A cartoon cake. She looks at the name for a while. Then she opens the drawer. It's nearly full.",
		choices = {
			{ label = "Ask her about one of them", result = { close = true, next = "2", log = "'He liked fishing. He always renewed early.' She talked for ten minutes, then shut the drawer. 'Nobody's asked before.' It's a list of people somebody remembered." } },
			{ label = "Hold the queue for her a minute", result = { charisma = 1, next = "2", log = "Not one of them grumbled. A B-rank at the back said, 'She sent me a card when nobody else did. She can have ten minutes.'" } },
		} },
	{ key = "2", title = "Not in the Rules",
		text = "A new supervisor has found the cards. 'Personal post, in work time, to four hundred licence-holders. It isn't in the rules.' He wants it stopped by Friday. <N> has gone very quiet and very neat. 'He's right. It isn't.'",
		choices = {
			{ label = "Get the Hunters to speak up", clash = chk("charisma", 2, 6, 3, "Four hundred Hunters and a petition"),
				win = { close = true, charisma = 2, next = "3", log = "Three hundred and twelve names by Thursday, and one A-rank who asked to see the supervisor himself. The cards are 'a pilot scheme' now. She gets a stamp budget." },
				lose = { next = "3", log = "Forty signed. The rest meant to. Now she writes the cards at her kitchen table and buys her own stamps. It's not in the rules there either." } },
			{ label = "Offer to pay for the stamps", result = { money = -2, next = "3", log = "'It's not the money.' But she took it, and bought the nice stamps, the ones with birds. A supervisor can't stop a kitchen table." } },
		} },
	{ key = "3", title = "Ran Out in March",
		text = "A Hunter on <N>'s list hasn't renewed. C-rank, a tanker, birthday the fourteenth. His licence ran out in March. No form. Nothing. She's rung twice. 'It's not my job,' she says. She's got her coat on.",
		choices = {
			{ label = "Go round with her", result = { close = true, setFlags = { "@visit" }, next = "4", log = "He opened the door in a dressing gown: thin, and three months into not leaving the flat. He'd lost his team. She'd brought the form, and a cake. She left the cake. The form could wait." } },
			{ label = "Tell her to send someone official", result = { next = "4", log = "A welfare request. It took nine days. He was all right: shut in, and sad. 'Nine days. I could've walked it in twenty minutes.' She walks it herself now." } },
		} },
	{ key = "4", title = "From Counter Four",
		text = "Your birthday. A card comes: a cartoon cake, 'from Counter Four'. It isn't her handwriting. Inside: 'She's off sick. Somebody had to do the cards. There's four hundred of us. We've split the list.' It's signed by a C-rank tanker.",
		choices = {
			{ label = "Go and see the tanker at work", requires = { flags = { "@visit" } }, result = { close = true, sanity = 3, log = "The man from the flat you'd gone round to, with forty envelopes and his tongue between his teeth. 'She came to my door.' <N> was on the sofa in a blanket, checking his dates." } },
			{ label = "Send her a card back", result = { close = true, sanity = 3, log = "A cartoon cake. 'Many happy returns from one of the four hundred.' It's on her desk in a frame. The box of cards is bigger now. Other counters have started." } },
		} },
}, { after = {
	text = "The clerk at the post office counter stamps your form, sees the date of birth, and says, 'Oh! That's next week. Many happy returns.' Nobody's ever said that at a counter before. Behind her is a box of birthday cards, in date order.",
	hello = "Ask when hers is", helloLog = "<N> went pink. 'Nobody asks.' A card came on your birthday. A cartoon cake.",
} }))

-- ── Dowon Eo: the fourth reading ──────────────────────────────────────────────
add(K.story("npc_dowon_eo", {
	{ key = "1", title = "Round It",
		text = "A guild manager has <N> by the elbow. The Gate reads high C, nearly B, and B-rank Gates go to the big guilds. 'Round it down. It's a hair. Nobody'd know.' <N> is looking at his gauge as if it might speak for him. Then he looks at you.",
		choices = {
			{ label = "Say: measure again, with him watching", result = { close = true, intelligence = 1, next = "2", log = "Three readings, the manager's nose an inch from the dial. The third was higher. B-rank. 'Numbers are easier than people,' said <N>. 'You only have to read them out.'" } },
			{ label = "Tell the manager to let go of him", result = { willpower = 1, next = "2", log = "He let go. <N> wrote what the gauge said: high C, to the hair. The guild's team cleared it, only just. 'I was right,' he said, as if he'd rather not have been." } },
		} },
	{ key = "2", title = "No Instrument for This",
		text = "<N> can call a Gate to a decimal place. He can't pick a restaurant. It's his daughter's birthday, and he's stood outside two noodle shops for twenty minutes with a notebook, scoring them. Queue. Smell. 'I've no instrument for this.'",
		choices = {
			{ label = "Tell him to ask his daughter", result = { close = true, setFlags = { "@daughter" }, next = "3", log = "'The one with the cat in the window,' she said at once. He stared at the phone. 'There was a cat. I didn't score the cat.' He's added a column." } },
			{ label = "Pick one for him", result = { next = "3", log = "You pointed. The noodles were fine. 'You didn't even take a reading,' he said afterwards, with something like awe." } },
		} },
	{ key = "3", title = "It Doesn't Feel Like D", tags = { "people", "story", "danger" },
		text = "A Gate over a school, at night. <N> takes three readings. All say D: easy, a small team. He hasn't put the gauge down. 'The numbers say D. It doesn't feel like D.' He's never said 'feel' at work in his life. The team leader's waiting.",
		choices = {
			{ label = "Say: trust it. Take a fourth", clash = chk("intelligence", 2, 6, 3, "A Gate that reads wrong"),
				win = { close = true, intelligence = 2, next = "4", log = "From the far side, the needle jumped: B, and climbing. A Gate with two faces. He called it in his own voice, no numbers: 'Send everybody.' Nobody went in too weak." },
				lose = { next = "4", log = "The fourth said D. He called it D, with a note: 'Technician uneasy.' The team leader read the note and took two more Hunters. They were needed." } },
			{ label = "Say the numbers have never been wrong", result = { next = "4", log = "He called it D. Halfway through, the rank jumped. The team got out, hurt, not lost. He takes four readings now, one from each side. And he writes notes." } },
		} },
	{ key = "4", title = "A Few Words",
		text = "The Association has a new rule: a big Gate gets a reading from all four sides. On the form it's called the Eo Method. He's mortified. There's a small ceremony. He's been asked to say a few words, and he's brought a chart.",
		choices = {
			{ label = "Whisper: what would your daughter say?", requires = { flags = { "@daughter" } }, result = { close = true, sanity = 3, log = "He'd asked her, like the night of the two noodle shops. He read her note: 'My dad checks things four times because he wants everyone to come home.' That was the speech. People stood." } },
			{ label = "Tell him to put the chart down", result = { close = true, sanity = 2, log = "'Three's not always enough. Sometimes you walk round the back.' He sat. Eleven seconds. It's on a plaque now, by the technicians' door." } },
		} },
}, { after = {
	text = "A surveyor is measuring your street for new paving. He takes the reading three times. 'Always three.' Nothing hangs on it; it's a pavement. He looks at his instrument, then down the quiet road, as if he expected it to matter more.",
	hello = "Hold the tape for him", helloLog = "The third reading matched the first two. <N> looked almost let down. 'Good,' he said. 'Good. That's good.'",
} }))

-- ── Hansol Bak: in charge of the light ────────────────────────────────────────
add(K.story("npc_hansol_bak", {
	{ key = "1", title = "The Torch on the Hook",
		text = "By the shelter door hangs a torch too old to work. 'A warden gave me that when I was six, in a storm. Hold this, he said. You're in charge of the light. I wasn't scared after.' <N> hands you a box of forty cheap ones. 'For the under-tens.'",
		choices = {
			{ label = "Hand them out at the next siren", result = { close = true, charisma = 1, setFlags = { "@torches" }, next = "2", log = "Forty small lights, forty very serious faces. Not one child cried. A boy of five told his own mother, 'Stay calm. I've got this.'" } },
			{ label = "Sort the board games; that's your job", result = { next = "2", log = "You sorted. He did the torches. A granny beat you at Go while you were putting it away." } },
		} },
	{ key = "2", title = "Four Hundred and Thirty", tags = { "people", "story", "danger" },
		text = "A bad night. The board says four hundred and thirty, the air's thick, and there are still people on the stairs. An inspector has come, tonight of all nights, with a clipboard. 'Capacity's three hundred. Shut the doors, warden. Now.'",
		choices = {
			{ label = "Find more room", clash = chk("intelligence", 2, 6, 3, "A sports hall's back corridors"),
				win = { close = true, intelligence = 2, next = "3", log = "The kit store. The boiler corridor. The squash court nobody uses. Room for ninety more. The inspector counted, and wrote, and said nothing. Nobody was left on the stairs." },
				lose = { next = "3", log = "Every door you tried was locked. <N> held the main door open with his back and let them in anyway. The inspector wrote it all down. Nobody was left on the stairs." } },
			{ label = "Stand in the doorway with him", result = { close = true, willpower = 1, next = "3", log = "The two of you, and four hundred and thirty people who'd heard. The inspector looked at the stairs. A child up there was holding a torch. He lowered the clipboard. 'I'll come back.'" } },
		} },
	{ key = "3", title = "The Hearing",
		text = "A letter. A hearing on Thursday: 'repeated breach of capacity'. <N> could lose shelter nine. He's ironing a shirt on the shelter's tea table. 'I'd do it again. That's the trouble. They'll ask, and I'll say so.'",
		choices = {
			{ label = "Bring the people he let in", clash = chk("charisma", 2, 6, 3, "A hearing room with thirty chairs"),
				win = { close = true, charisma = 2, next = "4", log = "Thirty chairs. Two hundred came. They stood down the corridor and the stairs. 'I see the difficulty,' said the chair. Shelter nine got the squash court. Capacity four hundred." },
				lose = { next = "4", log = "A dozen came. It was a working day. He got a warning and kept the shelter. 'Next time, shut the doors.' 'Yes,' he said. He won't. They know." } },
			{ label = "Help him write what he'll say", result = { intelligence = 1, next = "4", log = "Four lines. 'I was six. A warden let me in. If he'd counted, I'd not be here to be told off.' A warning, and, off the record, a nod." } },
		} },
	{ key = "4", title = "Hold This",
		text = "A siren. Shelter nine. A boy of about six stands at the bottom of the stairs by himself, too scared to move. <N> crouches down in front of him, and takes the old torch off its hook: the one that doesn't work.",
		choices = {
			{ label = "Pass the boy one that does", requires = { flags = { "@torches" } }, result = { close = true, sanity = 3, log = "From the box you first handed round; it lives by the door now. <N> gave him both. 'This one's for light. This one's for being in charge.' He held one in each hand all night." } },
			{ label = "Watch", result = { close = true, sanity = 3, log = "'Hold this. You're in charge of the light.' The boy took it in both hands. It didn't work. It didn't need to." } },
		} },
}, { after = {
	text = "The caretaker of the sports hall holds the door for the Saturday crowd. 'Mind the step. Plenty of room.' On a hook by the door is an old torch that doesn't work. Nobody's ever needed shelter here. He keeps the door open anyway.",
	hello = "Ask about the torch", helloLog = "'Had it since I was six,' said <N>. 'A man gave it me in a storm. I've always thought I should pass it on.'",
} }))

-- ── Malgeum Yu: behind the tape ───────────────────────────────────────────────
add(K.story("npc_malgeum_yu", {
	{ key = "1", title = "Four Minutes",
		text = "<N> can set up in four minutes: gas, broth, skewers, sign. She's timing you. 'Tape goes up, you've ten minutes before the news vans. First cart gets the reporters. Reporters eat like wolves.' A siren, three streets off. She throws you an apron.",
		choices = {
			{ label = "Push the cart", clash = chk("strength", 2, 5, 3, "A loaded cart and a kerb"),
				win = { close = true, strength = 1, money = { 1, 2 }, next = "2", log = "Three streets in two minutes, broth and all. First cart at the tape. Sold out by nine. She paid you in coins and fish cakes. 'Not bad. You're slow on the kerbs.'" },
				lose = { next = "2", log = "You hit a kerb. Half the broth went down a drain. She looked at the drain. She looked at you. 'That's coming out of your fish cakes.' It did." } },
			{ label = "Carry the gas; let her push", result = { next = "2", log = "Second cart there. 'Second's no good. Second sells rice cakes to pigeons.' But she fed you." } },
		} },
	{ key = "2", title = "The Queue's Better Here", tags = { "people", "story", "danger" },
		text = "<N> has set up inside the tape. 'The queue's better here.' It is: a raid team, coming out starving. It's also forty metres from an open Gate. A guard is walking over. So is something small with too many teeth, from the other side, following the smell.",
		choices = {
			{ label = "Get her and the cart out", clash = chk("agility", 2, 6, 3, "A hot cart, a guard and a hungry thing"),
				win = { close = true, agility = 1, setFlags = { "@out" }, next = "3", log = "You grabbed the handle and ran, cart, gas and all. The thing got one skewer, and then a hungry tanker got it. Behind the tape <N> was white. 'That was stupid. Don't tell the others.'" },
				lose = { setFlags = { "@out" }, next = "3", log = "The cart went over. The thing ate eleven fish cakes, and was sat on by a tanker. Nobody hurt but the broth. 'Right,' she said. 'Behind the tape. From now on.'" } },
			{ label = "Throw it a skewer", result = { next = "3", log = "It stopped. It ate. A Hunter got it while it chewed. 'See?' said <N>, shaking all over. 'Good food.' The guard fined her. The Hunter bought nine." } },
		} },
	{ key = "3", title = "Sums on a Paper Bag",
		text = "<N> wants a second cart. Then a third. The sums are on a paper bag. 'A cart at every Gate site. I'd be rich.' She'd need people. She pays herself in fish cakes. She's looking at you, and at the three delivery kids who hang about her pitch.",
		choices = {
			{ label = "Say: pay them properly, or don't", clash = chk("charisma", 2, 6, 3, "<N> and a paper bag of sums"),
				win = { close = true, charisma = 1, next = "4", log = "She argued for an hour. Then she did the sums again, with wages in. It still worked, only slower. Three carts, three kids, a fair cut. 'I'll be rich later. Fine.'" },
				lose = { next = "4", log = "'Fish cakes ARE proper.' Two of the kids left in a month. The third stayed, because he liked her. She noticed which one stayed. She pays him now." } },
			{ label = "Offer to run the second cart yourself", result = { money = { 2, 4 }, next = "4", log = "A season on the wet pitch by the east Gates. You learned what a queue's worth and what a kerb costs. She took sixty percent and called it generous." } },
		} },
	{ key = "4", title = "The Permit Man",
		text = "The permit man is at <N>'s cart with his book. He's chased her for six years. Today he isn't writing. 'Council's new scheme. Licensed food at cordons. Behind the tape. One pitch a site. They asked who knew the trade.' He coughs. 'I said you.'",
		choices = {
			{ label = "Tell him why she stays behind the tape", requires = { flags = { "@out" } }, result = { close = true, sanity = 3, log = "The day you got her and the cart out, with a thing on your heels. 'She's not set foot inside since.' He stamped it. She gave him a fish cake. He paid. First time in six years." } },
			{ label = "Watch her read it", result = { close = true, sanity = 2, log = "'Legal,' she said, as if tasting something odd. 'I'll have to put the prices up.' She didn't. Every site has a cart now. The sign says YU'S. BEHIND THE TAPE." } },
		} },
}, { after = {
	text = "A food cart has set up outside the football ground an hour before anyone else. 'Where there's a queue, there's a living,' says the seller. No cordons to follow here; only matches. A man with a permit book is coming. She hands you a skewer.",
	hello = "Look like a customer", helloLog = "The permit man got a fish cake and walked on more slowly. 'You've an honest face,' said <N>. 'Good for business.'",
} }))

-- ── Eunsol Tan: the right question ────────────────────────────────────────────
add(K.story("npc_eunsol_tan", {
	{ key = "1", title = "Under the Plant",
		text = "<N> has read nine thousand Gate reports and made an index. It sits under a pot plant. 'I've noticed things. Same streets. Same hours.' She won't say more. She's waited four years for someone to ask the right question. She isn't sure you know it.",
		choices = {
			{ label = "Ask: where will the next one be?", result = { close = true, intelligence = 1, setFlags = { "@asked" }, next = "2", log = "She breathed out, as if she'd held it since the first report. She put a finger on the map: a laundry, two streets from the river. 'Within a month. Probably a Tuesday.'" } },
			{ label = "Ask: what have you noticed?", result = { next = "2", log = "'That's a start,' she said, a bit let down. She showed you the streets and the hours. You worked out the laundry yourself. She let you think so." } },
		} },
	{ key = "2", title = "Probably a Tuesday", tags = { "people", "story", "danger" },
		text = "A Tuesday. You and <N> are across the road from a laundry by the river, with a flask, feeling silly. The index is in a carrier bag. At ten to four the air over the laundry roof goes thick and blue. She says, very quietly, 'Oh no. I was right.'",
		choices = {
			{ label = "Ring it in; get the laundry cleared", clash = chk("charisma", 2, 6, 3, "A dispatcher who's never heard of an index"),
				win = { close = true, charisma = 1, next = "3", log = "You said 'now' four times. The laundry was empty when it opened: nine staff on the pavement, holding irons. The dispatcher rang back to ask how you'd known. <N> hid behind the flask." },
				lose = { next = "3", log = "The dispatcher took it for a prank. So <N>, who doesn't raise her voice in her own library, ran over the road and shouted the laundry empty. All nine. Then she sat on the kerb." } },
			{ label = "Tell her to go in and warn them", result = { next = "3", log = "'Me?' But she went, carrier bag and all, and said 'Excuse me' three times before anyone heard. They all came out. 'I spoke up,' she said after, amazed. 'It worked.'" } },
		} },
	{ key = "3", title = "For Assessment",
		text = "The Association wants the index. A deputy director has come to the library himself, with two aides, to take it away 'for assessment'. <N> has her hand flat on the folder. 'It took four years. It needs a reader. Not a shelf.'",
		choices = {
			{ label = "Say it comes with her, or not at all", clash = chk("charisma", 2, 7, 3, "A deputy director and two aides"),
				win = { close = true, charisma = 2, next = "4", log = "A long silence. Then he asked her a question, a good one. She answered for twenty minutes. One day a week at the Association now, with a desk. The index stays. So does the plant." },
				lose = { next = "4", log = "They took a copy, and not her. It sat in an office for a year. Then a break came on a street she'd flagged, and somebody senior rang the library for 'the woman with the plant'." } },
			{ label = "Tell her to let it go", result = { cold = true, next = "4", log = "It went on a shelf. She began a second index that week, at the same desk, under the same plant. 'In case someone asks.' She didn't look at you when she said it." } },
		} },
	{ key = "4", title = "Miss, Where Do Gates Open Most?",
		text = "A quiet afternoon. A child of about ten is at <N>'s desk with a school project. 'Miss. Where do Gates open the most?' The whole library goes still. It's the right question. From a ten-year-old. <N> looks across the room at you.",
		choices = {
			{ label = "Mouth: 'that's what I asked'", requires = { flags = { "@asked" } }, result = { close = true, sanity = 3, log = "'Where will the next one be?' Your question, once. <N> lifted the plant off the folder herself. 'Sit down,' she told the child. 'Nobody asked for four years. Then somebody did. Now there's you.'" } },
			{ label = "Leave them to it", result = { close = true, sanity = 2, log = "From the door you heard: 'Same streets. Same hours. Look.' And the child: 'Why hasn't anyone told people?' And <N>, after a moment: 'I'm telling you.'" } },
		} },
}, { after = {
	text = "On the library's front desk is a fat folder with a pot plant on it: BUS DELAYS, A PUBLIC INDEX. 'Same routes, same hours,' the librarian whispers. 'I've noticed things. Nobody's asked.' It's all this quiet world has given her to count.",
	hello = "Ask which bus will be late next", helloLog = "'The 52. Tuesday. About four.' <N> looked as if she'd waited years to say it. It was late.",
} }))

-- ── Byeol Om: no short cuts under tape ────────────────────────────────────────
add(K.story("npc_byeol_om", {
	{ key = "1", title = "Fourth Floor",
		text = "<N> has a second job that nobody pays for. An old lady on a fourth floor can't get out when the lifts are off, and they're off whenever a Gate's near. <N> takes her shopping up. 'It's on my way.' It isn't. Today there are three bags, and <N> has two hands.",
		choices = {
			{ label = "Take a bag", result = { close = true, strength = 1, setFlags = { "@bags" }, next = "2", log = "The old lady looked you over. 'A helper? You're coming up in the world, Byeol.' She gave you each a boiled egg, 'for your legs'. <N> ate hers going downstairs, at a run." } },
			{ label = "Mind the scooter", result = { next = "2", log = "You minded it. Somebody tried to buy it off you. <N> came down four floors in forty seconds, eating an egg." } },
		} },
	{ key = "2", title = "The Bad Short Cut", tags = { "people", "story", "danger" },
		text = "Twenty-six minutes gone on a thirty-minute order, and the quick way is the alley behind the bathhouse. There's tape across it. 'It's only a little Gate. E-rank. It's been there two days. I've been through twice.' She's revving the engine.",
		choices = {
			{ label = "Take the keys out", clash = chk("agility", 2, 5, 3, "<N>'s hand on the throttle"),
				win = { close = true, agility = 1, next = "3", log = "You had them before she'd finished the sentence. She yelled. Then something walked out of the little Gate into the alley, right where she'd have been. 'Oh,' she said. The noodles were free." },
				lose = { vitality = { -6, -3 }, next = "3", log = "She was off before you'd reached. You ran after, and pulled her and the bike back when the alley turned out not to be empty. Scraped the pair of you. 'Okay. No more tape.'" } },
			{ label = "Say you know another way", clash = chk("intelligence", 2, 5, 3, "A maze of alleys, against the clock"),
				win = { intelligence = 1, next = "3", log = "Through the car park, over the footbridge, down the steps on the back wheel. Twenty-nine fifty. 'How did YOU know that one?' she said, put out and impressed." },
				lose = { next = "3", log = "Your way had roadworks. Thirty-three minutes. Free noodles. 'Your short cuts are worse than mine.' But she hadn't gone under the tape." } },
		} },
	{ key = "3", title = "Half",
		text = "The delivery boss takes half of every fee. Last week a rider came off his bike in the wet, and the boss charged him for the spilled order. <N> has nine riders in a car park at midnight, all talking at once. They want her to say something.",
		choices = {
			{ label = "Help her say it", clash = chk("charisma", 2, 6, 3, "Nine riders and a boss on speakerphone"),
				win = { close = true, charisma = 2, next = { "4", 3 }, log = "She said: forty percent, and nobody pays for an order they got hurt carrying. The boss laughed. Then nine scooters didn't go out on a Friday night. By Saturday it was forty." },
				lose = { next = { "4", 3 }, log = "It came out wrong, and the boss hung up. Three riders left. The six who stayed chipped in for the hurt one's rent. 'One day I'll be the boss. And I won't be that.'" } },
			{ label = "Tell her it's not her fight", result = { next = { "4", 3 }, log = "'Whose is it, then?' She said her piece anyway, badly, with her helmet on. It half worked. She remembered who'd stood next to her." } },
		} },
	{ key = "4", title = "Om's Noodles",
		text = "A shop the width of a door. OM'S NOODLES. THIRTY MINUTES, OR WE'LL SAY SORRY. Four scooters outside. In the window: RIDERS KEEP SEVENTY PERCENT. NO SHORT CUTS UNDER TAPE. On the till, somebody's stuck a picture of a boiled egg.",
		choices = {
			{ label = "Ask what the egg's for", requires = { flags = { "@bags" } }, result = { close = true, sanity = 3, log = "'Fourth floors are free. Always. You carried the first bag, remember? It's on the menu.' It was. FOURTH FLOOR SPECIAL: NO CHARGE. BRING YOUR LEGS." } },
			{ label = "Order a bowl", result = { close = true, sanity = 2, vitality = 1, log = "Twenty-two minutes. Hot. The rider had a new helmet and wasn't out of breath. 'Boss says no rushing. Boss used to rush. Boss has stories.'" } },
		} },
}, { after = {
	text = "A delivery scooter pulls up beside you at the lights. 'Is the alley by the bathhouse open? The one with the cat?' It's always open; nothing has ever shut an alley in this world. She knows that. She asks anyway, and looks puzzled at herself.",
	hello = "Say the cat alley's clear", helloLog = "'Knew it,' said <N>. Twenty-nine minutes. She came back to tell you so.",
} }))

return out
