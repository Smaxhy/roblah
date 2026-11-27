--[[
	THEIR STORIES: THE ASSOCIATION AND THE PEOPLE WHO WATCH THE GATES (ORIGINAL GAME CONTENT).
	The Association, its Surveillance Team and the licence system are canon; every person, case,
	report and theory here is the game's own.

		Misook Jo        a licensing clerk, and renewals stamped with a stamp she never used
		Byungchul Seol   a technician who has never had a reading wrong, until one is wrong
		Arin Yeon        a Surveillance agent and the A-rank fugitive she has chased for years
		                 (Bonggu Wi, who you may meet through her story)
		Hana Gi          a researcher who thinks Gates open where Gates have opened before
		Youngsik Ha      the archivist, the first year's missing reports, and what he leaves you
		Hwasoo Ahn       a teacher at the Association academy, and the student who cheated
		Nadia Haddad     a Hunter Bureau analyst who sees the Gates getting bigger, through canon's
		                 public years (the conference abroad, Gate Year 11; the war, Gate Year 12):
		                 she reads the news like everyone else, and never learns what's behind it

	Nothing here reveals canon's secrets (the System, the Architect, the Monarchs' plans): what
	these people know is what the public knows. Built with Events/Npc_Kit.luau.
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

-- ── Misook Jo: the stamp ─────────────────────────────────────────────────────
add(K.story("npc_misook_jo", {
	{
		key = "1", title = "A Stamp I Don't Remember",
		text = "<N> has stamped the back of every licence she's issued with the date, her own habit, for years. This month three licences came back for renewal with her stamp on them, and she has no memory of any of them. She shows you, at the side of the counter, her hands not quite steady.",
		choices = {
			{ label = "Look at them properly", clash = chk("intelligence", 2, 6, 3, "Three very good forgeries"),
				win = { close = true, intelligence = 1, setFlags = { "@fake" }, next = "2", log = "The stamp was right. The ink was wrong: a shade too blue. Someone has a copy of her stamp." },
				lose = { close = true, next = "2", log = "They looked perfect. That was the frightening part." } },
			{ label = "Tell her she's just tired", result = { next = "2", log = "'Thirty thousand,' she said. 'I don't forget a single one.' She went back to the counter." } },
		},
	},
	{
		key = "2", title = "Late at the Branch",
		text = "<N>'s supervisor has started working late, alone, on the nights after renewals. The licences that come back with her stamp are all for Hunters who were struck off the register for something. Someone is selling them their careers back.",
		choices = {
			{ label = "Watch the branch one night", clash = chk("agility", 2, 6, 3, "A dark office and a nervous supervisor"),
				win = { close = true, setFlags = { "@caught" }, next = { "3", 1 }, log = "Eleven at night. The supervisor, a stack of blank licences, and a stamp with the date on it. You took one photograph and left before he looked up." },
				lose = { next = { "3", 1 }, log = "You knocked a chair over in the corridor. He was gone by the time you reached the office. So were the licences." } },
			{ label = "Take it to the Surveillance Team", requires = { flags = { "met_npc_arin_yeon" } }, result = { close = true, setFlags = { "@caught" }, next = { "3", 1 }, log = "<N:npc_arin_yeon> listened to the whole thing without blinking. 'Give me a week,' she said. It took her four days." } },
			{ label = "Tell her to report it herself", result = { next = { "3", 1 }, log = "She reported it. The report went to her supervisor." } },
		},
	},
	{
		key = "3", title = "The Hearing",
		text = "The Association has opened an inquiry into forged licences at the Gangnam branch. The supervisor's lawyer has a theory: the clerk whose stamp is on every one of them did it herself. <N> has been asked to retire 'quietly, for everyone's sake'.",
		choices = {
			{ label = "Testify for her", requires = { flags = { "@caught" } }, clash = chk("willpower", 2, 6, 3, "An inquiry panel"),
				win = { close = true, charisma = 2, setFlags = { "@cleared" }, next = { "4", 1 }, log = "You showed them the photograph. The supervisor resigned before lunch. Seventeen struck-off Hunters lost their forged licences by evening." },
				lose = { setFlags = { "@cleared" }, next = { "4", 1 }, log = "The panel took a week to believe you. It got there." } },
			{ label = "Help her prove the ink", requires = { flags = { "@fake" } }, clash = chk("intelligence", 2, 7, 3, "A forensic report"),
				win = { close = true, intelligence = 2, setFlags = { "@cleared" }, next = { "4", 1 }, log = "Her real stamp's ink came from one supplier. The forgeries didn't. The panel apologised to her, which nobody had seen a panel do." },
				lose = { next = { "4", 1 }, log = "The ink was inconclusive. She retired, 'quietly'. She is not quiet about it." } },
			{ label = "Tell her to take the retirement", result = { cold = true, next = { "4", 1 }, log = "She took it. She didn't speak to you for a year." } },
		},
	},
	{
		key = "4", title = "The Last Stamp",
		text = "<N> has been offered the licensing department: every counter in the city. Or a retirement with a garden. She's chosen already, and she wants you there when she does the last thing she'll ever do at her old counter.",
		choices = {
			{ label = "Go", requires = { flags = { "@cleared" } }, result = { close = true, sanity = 5, log = "She took the department. At her old counter she stamped one last licence, a rookie's, straight, with the date. Then she handed you the stamp. 'Keep it,' she said. 'Nobody's ever copying it again.'", codex = "lx_orgs_licence" } },
			{ label = "Go", requires = { notFlags = { "@cleared" } }, result = { sanity = 2, log = "She retired. She stamped a card for you, a birthday card, with the date, perfectly straight. 'There,' she said. 'Thirty thousand, two hundred and seven.'" } },
		},
	},
}, { after = {
	text = "A clerk at the district office is stamping forms with enormous care, the date on the back of every one, perfectly straight. When you hand over your form, she smiles as if she's been waiting for it.",
	hello = "Thank her for the straight stamp",
	helloLog = "'Nobody ever notices,' she said, delighted. You noticed. You don't know why it mattered so much.",
} }))

-- ── Byungchul Seol: the wrong reading ────────────────────────────────────────
add(K.story("npc_byungchul_seol", {
	{
		key = "1", title = "Calibration",
		text = "Five in the morning in the Guro branch car park. <N> calibrates his device for three hours every day before the first Gate, against crystals of known charge, and writes every number in a log. You're the first person who's ever asked to watch.",
		choices = {
			{ label = "Watch, and ask questions", result = { close = true, intelligence = 2, next = "2", log = "He explained everything, in more detail than anyone has ever wanted. It was fascinating. He gave you a copy of the log template." } },
			{ label = "Bring him coffee and leave him to it", result = { close = true, next = "2", log = "He drank it without looking up and said, 'Black. Correct.' From him it was a medal." } },
		},
	},
	{
		key = "2", title = "One Rank Out", tags = { "people", "story", "danger" },
		text = "<N> measured a Gate in Garibong as C-rank. The guild that bought the rights went in with a C-rank team. It was B. Two Hunters are in hospital, and the Association has suspended <N> pending review. He's sitting in his van with the log open, and the log says C.",
		choices = {
			{ label = "Go through the van's records with him", clash = chk("intelligence", 2, 7, 3, "Four thousand readings"),
				win = { close = true, setFlags = { "@codes" }, next = { "3", 1 }, log = "The device was fine. The calibration codes on the night before had been changed, remotely, with an engineer's signature." },
				lose = { next = { "3", 1 }, log = "Everything in the log matched. He stared at it like it had lied to him." } },
			{ label = "Visit the two in hospital", result = { charisma = 1, next = { "3", 1 }, log = "They didn't blame him. 'The reading was the reading,' one said. 'We should've felt it.' You told <N>. It helped less than you hoped." } },
		},
	},
	{
		key = "3", title = "Who Touched the Van",
		text = "Someone requested the calibration codes for the Guro units, in writing, with the right signature: the engineer who builds the devices, <N:npc_hyunsoo_seon>. Except the engineer says he never asked. A C-rank's raid rights cost a third of a B-rank's. Someone saved a lot of money on Garibong.",
		choices = {
			{ label = "Go to Incheon and see the engineer", requires = { flags = { "met_npc_hyunsoo_seon" } }, result = { close = true, setFlags = { "@proof" }, next = { "4", 1 }, log = "<N:npc_hyunsoo_seon> had kept every request, and the forged one had a typo in his own name. The guild's office manager had sent it." } },
			{ label = "Follow the money on the raid rights", clash = chk("intelligence", 2, 8, 3, "A guild's accounts"),
				win = { setFlags = { "@proof" }, intelligence = 2, next = { "4", 1 }, log = "The guild bought three Guro Gates that month, all measured one rank low, all on nights after the codes were 'updated'." },
				lose = { next = { "4", 1 }, log = "The accounts were tidy. Too tidy. You had a feeling, not a proof." } },
		},
	},
	{
		key = "4", title = "The Review",
		text = "<N>'s review. The guild has sent a lawyer. The Association has sent three directors. <N> has brought his log, all of it, in eleven binders, and is clearly prepared to read every page aloud.",
		choices = {
			{ label = "Present the proof", requires = { flags = { "@proof" } }, result = { close = true, sanity = 5, setFlags = { "@cleared" }, log = "Cleared, and the guild lost its raid licence for a year. <N> went back to his van the next morning at five. He calibrated for four hours that day, not three, 'to be sure'." } },
			{ label = "Speak for his record", clash = chk("charisma", 2, 7, 3, "Three directors and a lawyer"),
				win = { close = true, setFlags = { "@cleared" }, log = "Four thousand readings and one wrong one that he couldn't explain. The directors gave him the benefit of the doubt. He's never given himself the same." },
				lose = { cold = true, log = "He was moved to the training desk. He teaches calibration now. His students are very, very thorough." } },
		},
	},
}, { after = {
	text = "An electrician is testing every socket in a new office building with a meter, twice, writing each reading in a notebook while the site manager taps his foot. He doesn't hurry. He's never had a reading wrong.",
	hello = "Ask why he checks twice",
	helloLog = "'Because people trust the number,' he said. You thought about that all the way home.",
} }))

-- ── Arin Yeon: the warrant ───────────────────────────────────────────────────
add(K.story("npc_arin_yeon", {
	{
		key = "1", title = "The Warrant",
		text = "<N> slides a photograph across the cafe table: a big man in a fisherman's cap, half his face in shadow. Bonggu Wi, A-rank, wanted for putting a guild master in hospital three years ago. He's been seen in your city. 'If you see him,' she says, 'you don't approach. You call me.'",
		choices = {
			{ label = "Say you'll keep your eyes open", result = { close = true, next = "2", log = "She paid for the coffee, which agents never do. 'Thank you,' she said. 'Most people say no.'" } },
			{ label = "Ask what really happened", clash = chk("charisma", 2, 6, 3, "An agent who doesn't share files"),
				win = { close = true, setFlags = { "@doubt" }, next = "2", log = "'He says the guild master sent a porter crew into a Gate he knew was wrong,' she said. 'The guild says he's lying. I've never been able to prove either.'" },
				lose = { next = "2", log = "'He's dangerous,' she said. 'That's what happened.'" } },
		},
	},
	{
		key = "2", title = "Crystals on a Doorstep",
		text = "A porter's mother in your neighbourhood found a bag of mana crystals on her doorstep this morning, worth a year's rent. Her son died on a guild raid three years ago. There's a note: 'For Taejin. He should have come home.' And on the corner, a big man in a fisherman's cap is walking away.",
		choices = {
			{ label = "Follow him", requires = { notFlags = { "met_npc_bonggu_wi" } }, result = { setFlags = { "@met_wi", "met_npc_bonggu_wi" }, addRelation = { kind = "acquaintance", name = "Bonggu Wi", bond = 22, age = { 44, 54 }, roster = "npc_bonggu_wi" }, next = { "3", 1 }, log = "You caught him at the bus stop. He looked at you and said, 'You're the agent's friend.' Then: 'Ask her who sent the porters in.'" } },
			{ label = "Catch him up: you know that cap", requires = { flags = { "met_npc_bonggu_wi" } }, result = { setFlags = { "@met_wi" }, next = { "3", 1 }, log = "He saw you coming and didn't run. 'Still the agent's friend?' he said. 'Then ask her who sent the porters in.'" } },
			{ label = "Call <N>", result = { close = true, next = { "3", 1 }, log = "She was there in eleven minutes. He was gone in ten. She stood on the corner a long time, reading the note." } },
		},
	},
	{
		key = "3", title = "The Order",
		text = "The guild master Bonggu Wi put in hospital is running for the Association's guild council. <N> has found something in an old file: a raid order, the day the porter crew died, with the guild master's signature and the words 'the reading is fine'. It isn't proof. It's a start.",
		choices = {
			{ label = "Help her find the crew's survivors", clash = chk("charisma", 2, 7, 3, "People who've been paid not to talk"),
				win = { close = true, setFlags = { "@witness" }, next = { "4", 1 }, log = "Two porters, both out of the work now, both terrified. One agreed to talk. 'He knew,' she said. 'We told him the Gate felt wrong. He said go.'" },
				lose = { next = { "4", 1 }, log = "Nobody would talk. The order sat in the file, waiting." } },
			{ label = "Tell her what Bonggu said at the bus stop", requires = { flags = { "@met_wi" } }, result = { close = true, setFlags = { "@witness" }, next = { "4", 1 }, log = "She closed her eyes. 'Ask her who sent the porters in,' she repeated. 'I should have asked three years ago.'" } },
		},
	},
	{
		key = "4", title = "The Car Park", tags = { "people", "story", "danger" },
		text = "Someone has hired Hunters to make sure Bonggu Wi never testifies. <N> has found him first, in a multistorey car park, and so have they. Four Hunters, C and B. <N> is one B-rank agent, and Bonggu is standing beside her with his hands open.",
		choices = {
			{ label = "Fight beside them", hint = "C- and B-rank Hunters.", requires = { form = HUNTERS }, clash = mon(4, 0.7, "Four hired Hunters"),
				win = { close = true, strength = 2, setFlags = { "@safe" }, next = { "5", 1 }, log = "It was short and loud and nobody fell off the car park. <N> cuffed all four. Bonggu helped her carry them down the stairs." },
				lose = { vitality = hurt(4, 0.45), setFlags = { "@safe" }, next = { "5", 1 }, log = "You went down on the second floor. Bonggu stood over you until the backup arrived. He could have run. He didn't." } },
			{ label = "Get the backup there faster", clash = chk("intelligence", 2, 7, 3, "A city at rush hour"),
				win = { close = true, setFlags = { "@safe" }, next = { "5", 1 }, log = "You talked the Surveillance Team's van through the traffic on speakerphone. They arrived in time. Just." },
				lose = { next = { "5", 1 }, log = "The backup was late. <N> and Bonggu held them off between them, back to back, an agent and the man she'd chased for three years." } },
		},
	},
	{
		key = "5", title = "Surrender",
		text = "Bonggu Wi walks into the Association's headquarters with <N> beside him and his hands open. He'll stand trial for the assault. So, now, will the guild master, for the porters.",
		choices = {
			{ label = "Bring him a lawyer", requires = { flags = { "met_npc_hyeonu_eun" } }, result = { close = true, sanity = 5, log = "<N:npc_hyeonu_eun> took the case for nothing. Bonggu got two years. The guild master got eight, and never sat on any council. <N> visits Bonggu once a month, on the record." } },
			{ label = "Stand outside with <N>", result = { close = true, sanity = 4, log = "You waited on the steps. When she came out she sat down beside you and said, 'Three years,' and then laughed until she cried. Bonggu got four. The guild master got more.", codex = "lx_orgs_surveillance" } },
		},
	},
}, { after = {
	text = "A police detective is buying a coffee on the way to a night shift, eyes on everyone in the queue out of habit, very still. She catches you looking and almost smiles, the look of someone who's spent years chasing one thing.",
	hello = "Hold the door for her",
	helloLog = "'Thanks,' she said, and then, oddly, 'Have we met?' You hadn't. You both stood there a second too long.",
} }))

-- ── Hana Gi: the scar map ────────────────────────────────────────────────────
add(K.story("npc_hana_gi", {
	{
		key = "1", title = "The Scar Map",
		text = "<N> unrolls a map of the city across a lab bench, covered in red dots: every Gate that has ever closed. Over it, a sheet of tracing paper with blue dots: every Gate that's opened since. The blue sits on the red far more than it should. 'They leave something,' she says. 'A scar. And Gates like scars.'",
		choices = {
			{ label = "Help her take readings at old sites", clash = chk("intelligence", 2, 6, 3, "A city of old Gate sites"),
				win = { close = true, intelligence = 2, setFlags = { "@data" }, next = "2", log = "Nine nights, nine old sites, a sensor in a shopping bag. Every one read a little above background. She danced in the car park." },
				lose = { close = true, next = "2", log = "The sensor kept dying. She said it was a sign. You think she meant a good one." } },
			{ label = "Tell her it sounds like a coincidence", result = { next = "2", log = "'That's what my director says,' she said, rolling the map back up very carefully." } },
		},
	},
	{
		key = "2", title = "The Shopping Centre",
		text = "A shopping centre in the outer districts stands on three old Gate sites. By <N>'s map, it's the most likely place in the city for a new one. Her director has told her to 'get more data' for the fourth time. The centre has forty thousand visitors on a Saturday.",
		choices = {
			{ label = "Help her write an evacuation plan for the centre", clash = chk("intelligence", 2, 7, 3, "A shopping centre's floor plans"),
				win = { close = true, setFlags = { "@plan" }, next = { "3", 1 }, log = "Exits, staff roles, a drill. The centre's manager signed it to get rid of you. Then, being a careful man, he ran the drill." },
				lose = { next = { "3", 1 }, log = "The manager said thank you and put it in a drawer." } },
			{ label = "Take it to a reporter", requires = { flags = { "met_npc_jisoo_chae" } }, result = { setFlags = { "@plan", "@press" }, next = { "3", 1 }, log = "<N:npc_jisoo_chae> ran it on page four: 'Researcher warns of Gate risk at mall'. The centre's manager ran a drill the next week, furious and frightened." } },
			{ label = "Tell her to get the data", result = { next = { "3", 1 }, log = "She got more data. The data said the same thing, louder." } },
		},
	},
	{
		key = "3", title = "The Atrium", tags = { "people", "story", "danger" },
		text = "Saturday afternoon. A C-rank Gate opens in the shopping centre's atrium, between the fountain and the escalators, exactly where <N>'s map said. Forty thousand people.",
		choices = {
			{ label = "Run the evacuation", requires = { flags = { "@plan" } }, result = { close = true, charisma = 2, setFlags = { "@safe" }, next = { "4", 1 }, log = "The staff knew their roles. The exits were open. Forty thousand people walked out in nineteen minutes and nobody was hurt. The Association measured the Gate to an empty building." } },
			{ label = "Hold the atrium", hint = "A C-rank Gate.", requires = { form = HUNTERS }, clash = mon(3, 0.9, "A C-rank Gate in a shopping centre"),
				win = { strength = 2, setFlags = { "@safe" }, next = { "4", 1 }, log = "You held the escalators until the response team came. The crowd got out, slowly, frightened, but out." },
				lose = { vitality = hurt(3, 0.6), next = { "4", 1 }, log = "You were hurt holding the escalators. The crowd got out around you. The papers called it a near miss." } },
			{ label = "Get as many out as you can", clash = chk("charisma", 2, 7, 3, "A crowd in a panic"),
				win = { charisma = 2, next = { "4", 1 }, log = "You turned one floor of panic into a line. Everyone on that floor got out." },
				lose = { sanity = -3, next = { "4", 1 }, log = "It was a crush at the doors. People were hurt. Nobody died. It was close." } },
		},
	},
	{
		key = "4", title = "The Gi Map",
		text = "<N>'s paper is published, map and all. Developers are suing her. The Association, after the atrium, has started something it calls 'scar zoning': no new building on an old Gate site without a reading. Her director has stopped telling her to get more data.",
		result = { close = true, sanity = 5, intelligence = 2, log = "Everyone in the department calls it the Gi Map now. She hates it. She's had it framed.", codex = "lx_gates_science" },
	},
}, { after = {
	text = "A geologist is giving a talk at a library about why earthquakes happen where they've happened before, with a map covered in red dots. A child asks if it means the ground remembers. 'In a way,' she says, delighted.",
	hello = "Ask her for a copy of the map",
	helloLog = "She gave you one, signed. You put it on your wall, and you don't know why the red dots make you feel so safe.",
} }))

-- ── Youngsik Ha: the archive ─────────────────────────────────────────────────
add(K.story("npc_youngsik_ha", {
	{
		key = "1", title = "Eleven Rooms",
		text = "The Association's archive is eleven rooms of shelves under the headquarters, and <N> is its only full-time keeper. He asks whether you'd help him index the first year's files on Saturdays. 'They're thin,' he says. 'Thinner than they should be. I'd like to know why before my heart decides it's done.'",
		choices = {
			{ label = "Come on Saturdays", result = { close = true, intelligence = 2, next = "2", log = "Tea, dust, the radio on low. He reads the old reports aloud and tells you which ones are lies. You've never learned so much in your life." } },
			{ label = "Help him once", result = { next = "2", log = "One Saturday became three. He's very persuasive for a man who whispers." } },
		},
	},
	{
		key = "2", title = "The Missing Month",
		text = "There's a month missing from the first year's files, for one district: the outer districts of Seoul. Not lost; removed. The index card is still there, in someone's tidy hand: 'Gate, residential block. Contained.' <N> remembers the month. 'It wasn't contained,' he says. 'It was quiet. That's different.'",
		choices = {
			{ label = "Find out who signed the card", clash = chk("intelligence", 2, 7, 3, "A tidy handwriting"),
				win = { close = true, setFlags = { "@name" }, next = { "3", 1 }, log = "The handwriting matched a director's, from the first year. He's a senior director now, three floors above the archive." },
				lose = { next = { "3", 1 }, log = "The handwriting matched a dozen people's. Tidy was the fashion in the first year." } },
			{ label = "Look for people who were there", clash = chk("charisma", 2, 7, 3, "A block that's been rebuilt twice"),
				win = { close = true, setFlags = { "@witness" }, next = { "3", 1 }, log = "An old man in Garibong remembered: a Gate in the courtyard, a night, the Association's first team, and an order not to tell the residents, 'to avoid a panic'. Six families lost someone." },
				lose = { next = { "3", 1 }, log = "Everyone who'd lived there had moved away. The block didn't remember." } },
		},
	},
	{
		key = "3", title = "Three Floors Up",
		text = "The director who signed the card has heard someone is asking about the first year. He comes down to the archive himself, for the first time in a decade, and is very pleasant to <N>, and mentions that the archive's budget is under review.",
		choices = {
			{ label = "Stand with <N> while he answers", clash = chk("willpower", 2, 7, 3, "A director's pleasantness"),
				win = { close = true, willpower = 2, next = { "4", 1 }, log = "<N> told him, mildly, that the archive keeps everything, including this conversation. The director left. The budget review was quietly cancelled." },
				lose = { next = { "4", 1 }, log = "<N> agreed to everything the director said. After he left, <N> opened a new box file and labelled it, in pencil, 'Conversations'." } },
			{ label = "Make a copy of everything", result = { setFlags = { "@copy" }, intelligence = 1, next = { "4", 1 }, log = "You made two copies, one for the archive and one for somewhere else. <N> pretended not to see." } },
		},
	},
	{
		key = "4", title = "The Key",
		text = "<N>'s heart has decided. The hospital calls you, because he gave them your name. He's very small in the bed and very calm. He presses the archive's master key into your hand. 'The index is finished,' he says. 'All but one card. You decide where it goes.'",
		choices = {
			{ label = "Promise to file it where anyone can read it", result = { gone = true, sanity = 2, setFlags = { "@public" }, next = { "5", 1 }, log = "He smiled. 'Good,' he said. 'That's what it's for.' He died that night, the index finished." } },
			{ label = "Promise to keep it safe", result = { gone = true, sanity = 1, next = { "5", 1 }, log = "'Safe is good,' he said. 'Safe is a start.' He died that night with the radio on." } },
		},
	},
	{
		key = "5", title = "The Ha Room",
		text = "The Association has named the archive's reading room after <N>. The first-year file is in it.",
		choices = {
			{ label = "Open it to the public", requires = { flags = { "@public" } }, result = { sanity = 5, charisma = 2, log = "The missing month, the order 'to avoid a panic', the six families. The papers ran it. The senior director retired. The Association apologised, which nobody alive had ever heard it do. The six families came to see the room.", codex = "lx_history_first_year" } },
			{ label = "Leave it on the shelf, indexed", result = { sanity = 3, log = "It's there, on the shelf, filed exactly where he would have filed it. Anyone who asks can read it. Not many ask yet. They will." } },
		},
	},
}, { after = {
	text = "An old librarian is reading aloud to a row of empty chairs in a university library after hours, practising for a children's session, the radio on low. When he sees you he doesn't stop; he just turns the book round so you can see the picture.",
	hello = "Sit in one of the chairs",
	helloLog = "He read you the whole story. It was about remembering things. You left with your eyes stinging and no idea why.",
} }))

-- ── Hwasoo Ahn: the academy ──────────────────────────────────────────────────
add(K.story("npc_hwasoo_ahn", {
	{
		key = "1", title = "Forty Names",
		text = "<N> learns all forty of her students' names in the first week of every term at the Association academy. She's invited you to the open day, to talk to them about what the textbooks leave out. 'The truth,' she says. 'In under ten minutes. They have a test after.'",
		choices = {
			{ label = "Tell them about being afraid", result = { close = true, charisma = 2, next = "2", log = "You told them fear is a tool, and the ones who say they aren't afraid are the ones to watch. <N> put it on the board: 'Watch the ones who aren't afraid.'" } },
			{ label = "Tell them about the people with no rank", result = { close = true, next = "2", log = "The police at the tape, the drivers, the porters. Forty students wrote it down. <N> looked very pleased and very sad at once." } },
		},
	},
	{
		key = "2", title = "The Glove",
		text = "The academy's measurement test. A gifted student, nineteen, reads a full rank higher than last term, and <N> doesn't believe it. She finds a crystal sewn into the lining of his glove. He begs her not to report it: his family borrowed to send him, and a fail means a debt he can't pay.",
		choices = {
			{ label = "Tell her to fail him", result = { setFlags = { "@failed" }, next = { "3", 1 }, log = "She failed him. She also paid his next term's fees out of her own salary, anonymously, on the condition he resit honestly. You only know because you saw the receipt." } },
			{ label = "Tell her to give him one more chance", clash = chk("charisma", 2, 6, 3, "A teacher's rules"),
				win = { close = true, setFlags = { "@chance" }, next = { "3", 1 }, log = "She gave him one week to confess to the panel himself. He did. He resat. He measured his own rank, honestly, and passed." },
				lose = { setFlags = { "@failed" }, next = { "3", 1 }, log = "'Rules are what keep them alive in a Gate,' she said. She failed him. It cost her a week of sleep." } },
		},
	},
	{
		key = "3", title = "The Old Student",
		text = "A guild officer wants the academy's training contract. He's a B-rank she failed years ago for cheating, and he hasn't forgiven her. He's offered the academy a lot of money, on one condition: she retires.",
		choices = {
			{ label = "Help her fight for the academy", clash = chk("charisma", 2, 7, 3, "A guild officer with a grudge"),
				win = { close = true, charisma = 2, next = { "4", 1 }, log = "The academy's board kept her and turned down the money. The officer came to see her afterwards. They talked for an hour. Nobody knows what about. He shook her hand." },
				lose = { next = { "4", 1 }, log = "The board took the money. She had one last term." } },
			{ label = "Tell her to talk to him", result = { close = true, next = { "4", 1 }, log = "She did. He shouted. She listened. At the end he said, 'You were right to fail me,' and she said, 'I know. I'm sorry it hurt.' He withdrew the condition." } },
		},
	},
	{
		key = "4", title = "Last Term",
		text = "<N>'s last term before retirement. On the last day she asks you to stand at the front of her class while she says goodbye, 'in case I need someone to look at who isn't crying'.",
		choices = {
			{ label = "Stand at the front", result = { close = true, sanity = 6, log = "She said forty names, one by one, and something true about each. Everyone cried, including you. She looked at you anyway.", codex = "lx_hunter_academy" } },
			{ label = "Bring the class a present for her", requires = { min = { money = 2 } }, result = { money = -2, close = true, sanity = 5, log = "A brush set, from all forty and you. She wrote 'thank you' in calligraphy on the board, and nobody wiped it off for a year." } },
		},
	},
}, { after = {
	text = "A retired physics teacher runs a free Saturday class in a community centre: forty children, a whiteboard, and questions she makes them ask out loud. 'There are no stupid questions,' she says. 'Only frightened ones.'",
	hello = "Sit in the back and ask one",
	helloLog = "She answered it as if it was the best question she'd heard all year. You've thought about her answer ever since.",
} }))

-- ── Nadia Haddad: forty countries ────────────────────────────────────────────
add(K.story("npc_nadia_haddad", {
	{
		key = "1", title = "Bigger",
		text = "<N> has a graph on her laptop: the average size of Gates, every country that shares data, year by year. It's going up. Slowly, steadily, everywhere. 'Everybody at the Bureau knows,' she says. 'Nobody wants to be the one who says it at a press conference.'",
		choices = {
			{ label = "Check Korea's numbers for her", clash = chk("intelligence", 2, 6, 3, "The Association's open data"),
				win = { close = true, intelligence = 2, next = "2", log = "Korea's curve matched hers, almost exactly. She went quiet, then said, 'Thank you. I hoped I was wrong.'" },
				lose = { close = true, next = "2", log = "The Korean data was a mess. She showed you how to read it. It said the same thing." } },
			{ label = "Ask her what it means", result = { close = true, next = "2", log = "'It means more,' she said. 'I don't know more of what.'" } },
		},
	},
	{
		key = "2", title = "The Briefing",
		text = "<N> presented the graph to her directors. They thanked her and asked for 'a more measured framing'. She's thinking of publishing it herself, under her own name, against Bureau policy.",
		choices = {
			{ label = "Help her write it carefully", clash = chk("intelligence", 2, 7, 3, "A paper nobody can call alarmist"),
				win = { close = true, setFlags = { "@published" }, next = { "3", 1 }, log = "Every claim sourced, every curve with its uncertainty. It went out on a Sunday. By Wednesday four other countries' analysts had written to say they'd seen the same thing." },
				lose = { setFlags = { "@published" }, next = { "3", 1 }, log = "It was a little too frightened. Critics said so. The numbers held anyway." } },
			{ label = "Tell her to keep her job", result = { next = { "3", 1 }, log = "She kept the graph in a drawer, updated every month. It kept going up." } },
		},
	},
	{
		key = "3", title = "The Conference", always = true, twin = false,
		when = { minYear = 11, maxYear = 11 },
		text = "<N> is at the International Guild Conference as a Bureau analyst when the news breaks: a National Level Hunter, Christopher Reed, has been found dead. She calls you from a hotel corridor at three in the morning, her voice careful. 'Nobody here knows anything,' she says. 'That's what frightens me.'",
		choices = {
			{ label = "Stay on the phone till she's calmer", result = { close = true, willpower = 1, next = { "4", 1 }, log = "You talked about nothing for an hour: her parents, your street, the weather in New York. She said thank you and hung up and, she told you later, slept." } },
			{ label = "Ask her what the data says", result = { close = true, intelligence = 1, next = { "4", 1 }, log = "'The data says the graph is right,' she said. 'It doesn't say why.'" } },
		},
	},
	{
		key = "4", title = "The Curve", always = true, twin = false,
		when = { minYear = 12, maxYear = 12, flags = { "monarch_war" } },
		text = "Gates everywhere at once, all over the world. <N> sends you a single image from the Bureau's operations floor at four in the morning: her graph, with this year's point so far off the top that the axis had to be redrawn.",
		choices = {
			{ label = "Write back", result = { close = true, sanity = 2, log = "You wrote: 'You said it first.' She wrote: 'I'd rather have been wrong.' Then: 'Stay inside. Stay alive. Please.'" } },
			{ label = "Ask if she's safe", result = { close = true, sanity = 1, log = "'Underground, with four hundred people and the coffee machine,' she wrote. 'Safe as anywhere. You?'" } },
		},
	},
}, { after = {
	text = "A data analyst on a crowded train is explaining a graph to her elderly father on a video call, slowly and lovingly, the curve of something boring and ordinary. It's going down. She's thrilled about it.",
	hello = "Smile at her",
	helloLog = "She smiled back, a little embarrassed. 'Good news,' she said, tapping the screen. 'It's going down.' You felt, absurdly, as if you'd been waiting years to hear it.",
} }))

return out
