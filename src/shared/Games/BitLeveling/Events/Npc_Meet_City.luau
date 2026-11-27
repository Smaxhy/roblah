--[[
	MEETING THEM: THE CITY (ORIGINAL GAME CONTENT). Where a life meets the roster's people
	without walking into a Gate: the Association branch, school, work, the neighbourhood, the
	people who keep the city running round the Gates.

	School meetings are for the life's own school years and the NPC's (a classmate is a
	classmate); nobody young is ever put in danger here. Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local M, chk = K.simple, K.check
local HUNTERS, LOW, CD_UP, HIGH = K.HUNTERS, K.LOW, K.CD_UP, K.HIGH
local LIC = { "licensed" }
local SEOUL = { "seoul_gangnam", "seoul_mapo", "seoul_guro" }

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── the Association ─────────────────────────────────────────────────────────
add(M({ npc = "npc_misook_jo", kind = "acquaintance", bond = 30, story = true, weight = 6,
	when = { minAge = 17, form = HUNTERS, flags = LIC, minYear = 2 },
	title = "Renewal",
	text = "Licence renewal day at the Gangnam branch, and the clerk at counter three has a plant on her desk, a cardigan, and the straightest stamp you've ever seen. She turns your old licence over and points at the date on the back. 'That's mine,' she says. 'I stamp them all.'",
	yes = { label = "Tell her you'd noticed", log = "She went pink. 'Nobody notices,' she said, and gave you a cutting from the plant in a paper cup.", gains = { sanity = 1 } },
	no = { label = "Take the licence and go", log = "The new one had the date stamped on the back, perfectly straight." },
}))
add(M({ npc = "npc_byungchul_seol", kind = "acquaintance", bond = 22, story = true, weight = 5,
	when = { minAge = 16, district = "seoul_guro", minYear = 2 },
	title = "The Van at Dawn",
	text = "Five in the morning, and the Association's measurement van has been parked outside your building for two hours with its doors open. A technician inside is calibrating a device against a row of crystals, one at a time, writing every number in a log. He hasn't looked up once.",
	yes = { label = "Bring him a coffee", log = "'Black,' he said, without looking up. 'Correct.' He let you watch the rest. It was unexpectedly beautiful, the care of it.", gains = { intelligence = 1 } },
	no = { label = "Go back to bed", log = "The van left at seven. A Gate two streets over was measured at eight, exactly." },
}))
add(M({ npc = "npc_arin_yeon", kind = "acquaintance", bond = 24, story = true, weight = 5,
	when = { minAge = 18, district = SEOUL, minYear = 2 },
	title = "The Cafe Table",
	text = "The woman at the next cafe table has a Surveillance Team badge on her belt and three files open, and she's been watching the street through the window the whole time she's been reading them. When your coffee comes, she says, without turning, 'You live round here. Seen a big man in a fisherman's cap?'",
	yes = { label = "Say no, but you'll look out", log = "She gave you a card. 'Call me. Not the police. Me.' She paid for your coffee, which you're told agents never do.", gains = { intelligence = 1 } },
	no = { label = "Say you'd rather not get involved", log = "'Most people wouldn't,' she said, and went back to her files." },
}))
add(M({ npc = "npc_chulsoo_pyeon", kind = "acquaintance", bond = 28, weight = 4,
	when = { minAge = 19, form = HUNTERS, flags = LIC, minYear = 2 },
	title = "Tuesday's Auction",
	text = "The Association's raid-rights auction is a room full of guild buyers in good suits and an auctioneer who used to sell fish at Noryangjin and still sounds like it. 'Going once, going twice, sold to the gentleman who's sweating!' He winks at you in the third row.",
	yes = { label = "Find him at the break", log = "He told you which guild wanted which Gate before they'd raised a hand. 'You can see it in the shoulders,' he said. 'Watch.' You watched. He was right.", gains = { charisma = 1 } },
	no = { label = "Watch the bidding", log = "You learned more about the guilds in an hour than in a year of news." },
}))
add(M({ npc = "npc_hana_gi", kind = "acquaintance", bond = 26, story = true, weight = 5,
	when = { minAge = 16, district = SEOUL, minYear = 3 },
	title = "Red Dots",
	text = "A woman in an Association lanyard is kneeling on the pavement at the site of an old Gate, closed years ago, holding a sensor over a crack in the paving and muttering. When she sees you watching she says, 'Sorry! Hi! Can I ask exactly when you last saw a Gate near here? Exactly?'",
	yes = { label = "Tell her", log = "She wrote it all down with a red pen and a look of joy. 'Thank you,' she said. 'Nobody ever counts.'", gains = { intelligence = 1 } },
	no = { label = "Say you don't remember", log = "'Nobody does,' she said, and went back to her crack in the paving." },
}))
add(M({ npc = "npc_sangmin_ji", kind = "acquaintance", bond = 24, story = true, weight = 5,
	when = { minAge = 18, form = HUNTERS, flags = LIC, district = SEOUL },
	title = "The Voice on the Line",
	text = "Three in the morning, and the Association's dispatch line calls your licence number: a D-rank break two streets from you, nobody closer. The dispatcher's voice is calm and very tired, and he says 'thank you' when you say yes, which they never do.",
	yes = { label = "Go, and call him back after", log = "It was cleared by four. You called the line back to report in and asked for him by name. He came on, surprised. You talked for ten minutes about nothing.", gains = { willpower = 1, money = { 1, 2 } } },
	no = { label = "Go, file the report, sleep", log = "You went. You cleared it. The calm voice said thank you on the radio." },
}))
add(M({ npc = "npc_jieun_hyun", kind = "acquaintance", bond = 22, weight = 3,
	when = { minAge = 20, district = "seoul_gangnam", minYear = 3 },
	title = "The Bulletin",
	text = "After a press conference about a break in Gangnam, the Association's press officer is standing outside the building rereading her own bulletin and frowning at the word 'contained'. She catches you reading it over her shoulder. 'Off the record,' she says. 'What would you have written?'",
	yes = { label = "Tell her the truth", log = "'That's what I wanted to write,' she said, and gave you her card. 'If you ever see something they won't say...'", gains = { charisma = 1 } },
	no = { label = "Say it's fine", log = "'It's never fine,' she said, and went back inside." },
}))
add(M({ npc = "npc_youngsik_ha", kind = "mentor", bond = 32, story = true, weight = 4,
	when = { minAge = 18, district = SEOUL, minYear = 4, min = { intelligence = 25 } },
	title = "The Archive Tour",
	text = "The Association runs one public tour of its archive a year, and you're the only one who turned up. The archivist, a very old man in a cardigan, is so delighted he gives you the tour twice, reading you a raid report from the first year in a voice like a bedtime story.",
	yes = { label = "Ask to come back", log = "'Saturdays,' he said, beaming. 'Bring a pencil. Never a pen, in the archive.'", gains = { intelligence = 2 } },
	no = { label = "Thank him and go", log = "He waved from the door of the eleventh room. You thought about the report all week." },
}))
add(M({ npc = "npc_hwasoo_ahn", kind = "mentor", bond = 32, story = true, weight = 5,
	when = { minAge = 17, form = HUNTERS, flags = LIC, minYear = 3 },
	title = "A Refresher Course",
	text = "The Association academy runs a refresher course for licensed Hunters, and the teacher is a B-rank Mage with silver hair who learns all thirty of your names before the first break and refuses to let anyone sit at the back.",
	yes = { label = "Ask her the question you've been afraid to", log = "She answered it in front of everyone, kindly, and then said, 'That was the best question this term.' You've never forgotten it.", gains = { intelligence = 2 } },
	no = { label = "Take notes", log = "Her notes were better than the textbook's. You kept them." },
}))
add(M({ npc = "npc_geonwoo_ham", kind = "acquaintance", bond = 26, weight = 6,
	when = { minAge = 18, form = HUNTERS, flags = { "licensed", "hw_was_break" } },
	title = "The Squad's Bad Coffee",
	text = "After the break you were caught up in, the Association's rapid-response squad sets up a tent at the cordon. An A-rank in the squad's grey jacket hands you a paper cup of the worst coffee you've ever had. 'You held your corner,' he says. 'We saw.'",
	yes = { label = "Drink the terrible coffee with him", log = "He told you the squad goes where guilds won't, and nobody asks what a Gate is worth. He gave you his number, 'for when you're tired of guilds'.", gains = { willpower = 1 } },
	no = { label = "Thank him and go home", log = "He saluted with the coffee." },
}))
add(M({ npc = "npc_soyoung_bin", kind = "acquaintance", bond = 20, weight = 6,
	when = { minAge = 19, form = CD_UP, flags = { "licensed", "hw_was_raid" } },
	title = "Triage",
	text = "At the collection point after the raid, Ironvale's chief Healer walks down the line of the hurt, deciding in seconds who she sees first. She stops at you, looks at your shoulder, and says, 'You're third. You've been hiding that since the second chamber.'",
	yes = { label = "Admit it", log = "She fixed it in a minute, with no small talk at all. At the end she said, 'Report injuries. All of them,' and you understood it was the kindest thing she knew how to say.", gains = { vitality = 3 } },
	no = { label = "Say you're fine", log = "'You're not,' she said, and saw you third anyway." },
}))

-- ── school (a classmate is a classmate: the NPC is your age) ─────────────────
add(M({ npc = "npc_seoyun_heo", kind = "friend", bond = 34, story = true, weight = 8, minNpcAge = 15,
	when = { minAge = 14, maxAge = 18, minYear = 2, maxYear = 4 },
	title = "Measurement Day",
	text = "The Association brought a measuring device to your school. Two hundred students put their hands on it. One reading: a quiet girl from your class, E-rank, a Mage. Now everyone is looking at her, and she looks as though she'd like the floor to open.",
	yes = { label = "Sit with her at lunch", log = "She made a small warm light in her cupped hands to show you, like a secret. You said it was beautiful. It was.", gains = { charisma = 1 } },
	no = { label = "Keep out of it", log = "By the end of the week they'd started calling her 'Only'. You didn't stop them." },
}))
add(M({ npc = "npc_junseok_gong", kind = "friend", bond = 30, story = true, weight = 7, minNpcAge = 13,
	when = { minAge = 13, maxAge = 18, minYear = 1, maxYear = 4 },
	title = "The Boy with the Notebook",
	text = "At measurement day, one boy in your class puts his hand on the device and nothing happens, as it doesn't for nearly everyone. But he's the only one who writes the result down in a notebook, with the time, alongside a list of every Gate in the city.",
	yes = { label = "Ask what the list is for", log = "'For understanding,' he said. He showed you three pages. You didn't understand. You wanted to.", gains = { intelligence = 1 } },
	no = { label = "Leave him to his list", log = "He kept writing. Every day, every Gate." },
}))
add(M({ npc = "npc_yeseul_cheon", kind = "acquaintance", bond = 28, weight = 6, minNpcAge = 15,
	when = { minAge = 14, maxAge = 18, minYear = 1, maxYear = 3 },
	title = "The Class President",
	text = "The class president, top of every subject, has awakened as a C-rank Healer, and a guild has offered her more than her father earns in a year to sign before graduation. She's emptying her desk. She stops when she sees you. 'Don't,' she says. 'Don't say congratulations.'",
	yes = { label = "Ask her what she wants to hear", log = "'That I'm allowed to be sad about it,' she said. You said she was. She gave you her old notes for every subject, neatly labelled.", gains = { intelligence = 1 } },
	no = { label = "Say congratulations anyway", log = "She smiled, thinly. She was gone by Friday." },
}))
add(M({ npc = "npc_dongjun_mo", kind = "friend", bond = 30, story = true, weight = 6, minNpcAge = 15,
	when = { minAge = 14, maxAge = 18, minYear = 1, maxYear = 2 },
	title = "The Best Footballer in the School",
	text = "Scouts came to the school's last match to watch the captain, the best footballer anyone's seen. He scored twice. Afterwards he sat on the empty pitch for an hour, and you were the only one who stayed.",
	yes = { label = "Sit down next to him", log = "'I'm going to play for the national team,' he said. 'Probably.' You said definitely. He grinned.", gains = { charisma = 1 } },
	no = { label = "Head home", log = "He was still there when the lights went off." },
}))
add(M({ npc = "npc_hanbyul_nam", kind = "friend", bond = 28, weight = 5, minNpcAge = 14,
	when = { minAge = 13, maxAge = 22, minYear = 0, maxYear = 6 },
	title = "The One Who Wants to Measure",
	text = "On measurement day, one of your classmates isn't watching the device: he's watching the technician, every switch, every dial, every number in the log. When the technician packs up, he's the one carrying the case to the van.",
	yes = { label = "Help him carry it", log = "'I'm going to do that,' he said, watching the van drive away. 'The measuring.' You believed him.", gains = { intelligence = 1 } },
	no = { label = "Watch him go", log = "He walked back from the van with a business card held like a medal." },
}))
add(M({ npc = "npc_minji_ra", kind = "friend", bond = 36, story = true, twinStory = false, weight = 8, minNpcAge = 6,
	when = { minAge = 6, maxAge = 13, minYear = 6, maxYear = 11 },
	title = "The Trading Cards",
	text = "A small, fierce girl in your school is trading Hunter cards in the playground with the concentration of a bank. She has every famous Hunter's card. She knows all their ranks. 'I'm going to be on one,' she tells you. 'The top rank.'",
	yes = { label = "Swap cards with her", log = "She gave you a good one for a bad one, 'because you're a friend now'. You were.", gains = { sanity = 2 } },
	no = { label = "Just watch", log = "She traded six cards in ten minutes and came out ahead every time." },
}))
add(M({ npc = "npc_taeoh_kim", kind = "friend", bond = 32, weight = 6, minNpcAge = 6,
	when = { minAge = 6, maxAge = 13, minYear = 6, maxYear = 12 },
	title = "Counting to a Hundred",
	text = "The siren drill. A boy in your class is counting under his breath in the line, very fast. 'One, two, three...' When you ask, he says his mum works the Gate desk at the police station, and she says by a hundred someone's always on the way.",
	yes = { label = "Count with him", log = "You both got to a hundred before the all-clear. He drew you a picture of a street, afterwards, with nobody in danger in it.", gains = { sanity = 2 } },
	no = { label = "Stay quiet in the line", log = "He got to a hundred. The all-clear came. He looked very relieved." },
}))
add(M({ npc = "npc_jiyul_byun", kind = "friend", bond = 30, weight = 5,
	when = { minAge = 12, district = "seoul_mapo", minYear = 7 },
	title = "Everyone Gets a Sticker",
	text = "The public clinic in Mapo has a new Healer, an E-rank who looks about fifteen and is, and who gives everyone a sticker after she heals them, grown men included. Your graze closes under her hands, and she presses a sticker onto your sleeve. It's a dinosaur.",
	yes = { label = "Wear the sticker proudly", log = "She was delighted. 'Nobody wears them,' she said. You came back the next month just to say hello.", gains = { sanity = 2 } },
	no = { label = "Thank her", log = "You found the sticker on your sleeve that night and didn't take it off." },
}))
add(M({ npc = "npc_haram_yang", kind = "friend", bond = 30, weight = 5,
	when = { minAge = 16, district = SEOUL, minYear = 2, maxYear = 12 },
	title = "The Rider",
	text = "Your delivery arrives with a cheerful rider who knows the name of every alley in the district and every block a Gate's opened in. 'Faster than the Association,' he says, and laughs. He's your age. He waited longer than anyone to awaken, he says. He's stopped waiting.",
	yes = { label = "Give him a tip and talk", log = "Ten minutes on your doorstep. You learned four shortcuts and that he's never missed a delivery in a break.", gains = { sanity = 1 } },
	no = { label = "Take the food", log = "He was off down the street before you'd shut the door." },
}))

-- ── work ────────────────────────────────────────────────────────────────────
add(M({ npc = "npc_hojun_pae", kind = "friend", bond = 30, weight = 7,
	when = { minAge = 20, career = "paramedic" },
	title = "The Other Ambulance",
	text = "Your ambulance crew shares a break-room with another, and its senior paramedic knows every Healer in the outer districts by name: who's cheap, who's good, who'll come out at three in the morning. He writes the best ones on the back of your hand in biro.",
	yes = { label = "Ask for the whole list", log = "He wrote it out properly. Forty names. It's saved more people than any piece of kit in the ambulance.", gains = { intelligence = 1 } },
	no = { label = "Wash your hand", log = "You regretted it at three in the morning the next week." },
}))
add(M({ npc = "npc_daesung_yun", kind = "acquaintance", bond = 26, weight = 7,
	when = { minAge = 17, career = "construction" },
	title = "Hard Hat",
	text = "Your new site foreman is rebuilding a street a break took apart. On the first morning he refuses the developer's cheaper concrete in front of everyone, and then makes the whole crew check the old Gate sites under the foundations with a borrowed sensor before anyone digs.",
	yes = { label = "Back him up", log = "He nodded at you at lunch. By the end of the job you were his second.", gains = { strength = 1, money = { 1, 2 } } },
	no = { label = "Keep your head down", log = "The developer lost the argument anyway." },
}))
add(M({ npc = "npc_haeri_jegal", kind = "friend", bond = 30, story = true, weight = 7,
	when = { minAge = 19, career = "office" },
	title = "The Lunch Break",
	text = "The coworker at the next desk spends every lunch break on a spreadsheet of guild raid results, colour-coded, with formulas. When she sees you looking she turns the screen towards you, eyes shining. 'Want to see who's really the best guild in Seoul?'",
	yes = { label = "Say yes", log = "She showed you for forty minutes. It was the most interesting lunch you've had at that job.", gains = { intelligence = 1 } },
	no = { label = "Eat your sandwich", log = "She went back to the spreadsheet, happy as anything." },
}))
add(M({ npc = "npc_yeonhee_tae", kind = "acquaintance", bond = 20, weight = 6,
	when = { minAge = 22, flags = { "gate_insured" } },
	title = "The Assessor",
	text = "Your Gate insurance means an assessor visits after the break in your district, a calm woman with a clipboard who walks through your building's damage, touches the dust and says, 'This is real. Most of the claims on this street aren't.'",
	yes = { label = "Ask how she can tell", log = "'By the dust,' she said. 'Mana dust settles differently.' She paid your claim in full. Your neighbour's, she didn't.", gains = { money = { 2, 5 } } },
	no = { label = "Sign the forms", log = "She paid your claim in full and left without another word." },
}))
add(M({ npc = "npc_eunkyung_ju", kind = "acquaintance", bond = 24, story = true, weight = 6,
	when = { minAge = 16, district = "seoul_guro", minYear = 2 },
	title = "Behind the Tape, Please",
	text = "A Gate in your street, and the first uniform at the cordon is a police inspector with a roll of tape, a megaphone and absolutely no fear of the guild Hunters arguing with her. 'Behind the tape,' she says to a B-rank, in exactly the voice she uses for everyone else.",
	yes = { label = "Help her hold the crowd back", log = "You moved people back without being asked. She noticed. 'Good,' she said, which you'll learn is a speech.", gains = { charisma = 1 } },
	no = { label = "Get behind the tape", log = "You got behind the tape. So, eventually, did the B-rank." },
}))
add(M({ npc = "npc_seungho_mok", kind = "acquaintance", bond = 28, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 2 },
	title = "The N26",
	text = "The night bus home, nearly empty, and the driver is singing along to old songs on the radio. At a red light he tells you he's driven through three Dungeon Breaks on this route, doors open, picking up anyone running. 'They gave me a medal,' he says. 'It's in a drawer.'",
	yes = { label = "Ask about the three", log = "He told you about all three, the whole way home. You missed your stop on purpose.", gains = { sanity = 2 } },
	no = { label = "Look out of the window", log = "He sang the whole way. It was nice, actually." },
}))
add(M({ npc = "npc_dabin_wang", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 16, district = "seoul_gangnam", minYear = 2 },
	title = "Three in the Morning at the Store",
	text = "The convenience store across from the Association branch, three in the morning. A Hunter is sitting at the window counter crying into a cup of noodles. The night clerk, a student with a civil-service textbook under the till, puts a free packet of crisps next to him without a word.",
	yes = { label = "Buy the Hunter a drink of juice too", log = "The clerk caught your eye and smiled. You came back the next week. She quizzed you on history.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Buy your noodles and go", log = "You saw her do the same thing for someone else the next week." },
}))
add(M({ npc = "npc_mikyung_cheong", kind = "acquaintance", bond = 30, story = true, weight = 6,
	when = { minAge = 10, district = "seoul_mapo", minYear = 2 },
	title = "Walk, Don't Run",
	text = "The Gate drill at a primary school in Mapo, and a teacher with a laminated sign is running it like the opening night of a play: every class has a part, every stairwell a cue. 'You!' she says, pointing at you. 'You look reliable. Second-floor landing. Keep the line moving.'",
	yes = { label = "Take the landing", log = "Three minutes and forty-four seconds. She said it was a good start, and she meant it.", gains = { charisma = 1 } },
	no = { label = "Say you're just visiting", log = "'Everyone's just visiting,' she said, and found someone else." },
}))
add(M({ npc = "npc_heejin_lee", kind = "friend", bond = 28, weight = 6,
	when = { minAge = 24, hasRelation = "child", minYear = 3 },
	title = "The School Gate",
	text = "At your child's school gate, a woman with a B-rank Mage's licence on a lanyard and a clipboard of permission slips is organising the other parents with frightening efficiency. 'Bake sale, Friday,' she tells you. 'Bring something. Or come and help me sort the donated books.'",
	yes = { label = "Volunteer for the bake sale", log = "You made something terrible. She sold it anyway, by sheer force of will. 'Next year,' she said, 'I'm teaching you to bake.'", gains = { charisma = 1 } },
	no = { label = "Sign the slip and go", log = "She had a note in your child's bag by Monday: 'Friday. Something.'" },
}))
add(M({ npc = "npc_hyeonu_eun", kind = "acquaintance", bond = 26, story = true, weight = 5,
	when = { minAge = 17, district = SEOUL, minYear = 3 },
	title = "Free Legal Clinic",
	text = "A flyer on the noticeboard at the collection point: FREE LEGAL CLINIC FOR PORTERS AND CREWS. BRING YOUR CONTRACT. BRING A RED PEN. The lawyer running it is young, calm and quietly furious about every contract he reads.",
	yes = { label = "Go to the clinic", log = "He read the contract of the person in front of you and circled eleven things in red. You watched her face change. You came back the next week to help.", gains = { intelligence = 1 } },
	no = { label = "Leave the flyer", log = "Someone had written on it, the next week: 'He got me my wages. Go.'" },
}))
add(M({ npc = "npc_jisoo_chae", kind = "acquaintance", bond = 26, story = true, weight = 5,
	when = { minAge = 16, district = SEOUL, minYear = 3 },
	title = "At the Tape",
	text = "At the tape after a break, a reporter isn't talking to the guild master giving the press statement. She's talking to the porters sitting on the kerb with blankets round their shoulders, writing down every word, asking their names and how to spell them.",
	yes = { label = "Tell her what you saw", log = "She wrote it all down and read it back to you to check. 'Nobody asks the people who were there,' she said. 'Thank you.'", gains = { charisma = 1 } },
	no = { label = "Walk on", log = "Her article ran the next day. It was the only one that named the porters." },
}))
add(M({ npc = "npc_minhyuk_jung", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 2 },
	title = "The Shot",
	text = "A photographer is up a lamp post at a Gate cordon, camera to his eye, getting the shot nobody else can. The inspector at the tape is shouting at him to get down. He waves at you with his free hand. 'Hold my bag?'",
	yes = { label = "Hold his bag", log = "He sold the photo to three papers by evening and bought you lunch with the first cheque.", gains = { money = 1 } },
	no = { label = "Leave him up there", log = "He came down eventually. With the shot." },
}))
add(M({ npc = "npc_sohee_jang", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 4 },
	title = "Gate Tours",
	text = "A tour bus with GATE TOURS painted on the side pulls up at the edge of a cordon, much closer than it should, and a tour guide with a flag on a stick starts telling a busload of tourists about 'the break that happened right here, folks!' The police are on their way over.",
	yes = { label = "Warn her before they get there", log = "She got the bus moving with a second to spare and gave you a tour guide's salute with her flag through the back window. Three days later she sent you a free ticket.", gains = { charisma = 1 } },
	no = { label = "Let the police deal with it", log = "She talked her way out of a fine in four minutes. You were almost impressed." },
}))

-- ── the neighbourhood ───────────────────────────────────────────────────────
add(M({ npc = "npc_gilsoon_park", kind = "acquaintance", bond = 30, weight = 5,
	when = { minAge = 10, district = "seoul_guro", minYear = 1 },
	title = "Honey or Seed?",
	text = "The hotteok cart outside the collection point has been there longer than the collection point. The woman running it knows every porter's name and every porter's debts, and charges double for the honey ones, and slips an extra one into the bag of anyone who looks like they've had a bad day.",
	yes = { label = "Buy two honey ones", log = "She slipped a third into the bag. 'You look like a honey,' she said. You've bought from her every week since.", gains = { sanity = 2, money = -1 } },
	no = { label = "Walk past", log = "The smell followed you home." },
}))
add(M({ npc = "npc_sunja_hong", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 19, district = "seoul_guro", minYear = 1 },
	title = "The Landlady",
	text = "Your new landlady is seventy, owns six floors and one boiler that hates her, and knows which of her tenants are Hunters by the hour they come home. She inspects your room, tells you your plant is dying, and gives you a better plant.",
	yes = { label = "Water the new plant", log = "When she inspected again she said nothing, which you have since learned is high praise.", gains = { sanity = 1 } },
	no = { label = "Ignore the plant", log = "She gave you another one the next month, with a note: 'Water it.'" },
}))
add(M({ npc = "npc_soonim_geum", kind = "acquaintance", bond = 34, weight = 5,
	when = { minAge = 16, district = "seoul_guro", form = HUNTERS, flags = LIC },
	title = "A Red Scarf",
	text = "An old woman is waiting at the door of the Guro branch with a bag of knitted red scarves, and she gives one to every Hunter who comes out. She gives you one. When you thank her, she says, 'My grandson was a Hunter here. Wear it in the cold.'",
	yes = { label = "Ask about her grandson", log = "She told you everything about him, and nothing about how he was lost. You wear the scarf every winter.", gains = { sanity = 3 } },
	no = { label = "Wear the scarf", log = "You wore it. She noticed, the next time, and beamed." },
}))
add(M({ npc = "npc_moonhee_yang", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 10, district = "seoul_mapo", minYear = 1 },
	title = "A Charm for You",
	text = "At a market stall in Mapo, an old woman is selling Gate charms: paper talismans, little bags of salt, a carved wooden Gate on a string. 'Ward off breaks!' she calls. When a child stops to look she gives him one for free. 'Children believe things,' she says to you. 'That's half of what keeps them calm.'",
	yes = { label = "Buy one", log = "She gave you a discount and a wink. You keep it in your left pocket, as instructed.", gains = { money = -1, sanity = 2 } },
	no = { label = "Say you don't believe in them", log = "'Neither do I, dear,' she said, cheerfully. 'Have you been eaten?'" },
}))
add(M({ npc = "npc_yongho_kang", kind = "acquaintance", bond = 28, story = true, weight = 5,
	when = { minAge = 16, district = SEOUL, minYear = 4 },
	title = "The Queue Round the Block",
	text = "There's a queue round the block outside a restaurant in Mapo with the Association's food licence framed in the window: Gate-beast meat, inspected, cooked safe. The chef is outside handing out free samples to the queue on toothpicks, daring people to try.",
	yes = { label = "Take the dare", log = "It was the best thing you'd eaten in a year. He saw your face and laughed out loud. 'Come back,' he said. 'Bring someone who's scared of it.'", gains = { vitality = 1, sanity = 2 } },
	no = { label = "Keep walking", log = "The smell was unbelievable. You came back the next week anyway." },
}))
add(M({ npc = "npc_matteo_conti", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 20, form = HIGH, flags = LIC, district = SEOUL },
	title = "A Fitting",
	text = "A sponsor sends you to an atelier in Gangnam for 'appropriate armour'. The Italian designer takes one look at what you're wearing, says 'no', and spends two hours measuring you while explaining why Hunters shouldn't dress like dustbins.",
	yes = { label = "Let him", log = "The armour fits like a suit and stops a goblin's knife. He made you promise to wear it to the next auction.", gains = { charisma = 2, money = -3 } },
	no = { label = "Keep your old gear", log = "He looked genuinely wounded. He sent you a sketch anyway, with a price on it." },
}))

-- ── second ways to meet the people a life meets after an incident ─────────────
-- (Npc_Meet_World's "day after" cards wait on the incident flags the engine hook will set;
-- these meet the same people in their everyday work, so they're in every life's reach either
-- way. Kit.meet guards both cards with met_<id>: whichever comes first is the meeting.)
add(M({ id = "nm_eunseo_ok_b", npc = "npc_eunseo_ok", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 16, district = { "seoul_guro", "seoul_mapo", "seoul_gangnam" }, minYear = 3 },
	title = "The Ambulance Radio",
	text = "You've sprained your ankle on the station stairs, of all the ordinary things, and the ambulance that comes is playing the worst radio station in the city at full volume. The paramedic who jumps out turns it down, kneels, puts a hand on your ankle, and it goes warm and green. 'D-rank,' she says. 'Don't tell my boss. He thinks it's the bandage.'",
	yes = { label = "Promise not to tell", log = "'Good,' she said, and finished the bandage anyway, 'for the look of it.' She made you write down her number in case it swelled. It didn't. You called anyway, to say so, and she laughed for a full minute.", gains = { vitality = 2, charisma = 1 } },
	no = { label = "Ask why she isn't in a guild", log = "'The guilds offered double,' she said. 'The guilds don't come to sprained ankles.' She turned the radio back up and drove off." },
}))
add(M({ id = "nm_gyumin_in_b", npc = "npc_gyumin_in", kind = "acquaintance", bond = 28, weight = 5,
	when = { minAge = 16, minYear = 3, flags = { "wl_volunteer_rescue" } },
	title = "The Training Weekend",
	text = "Your first weekend as a volunteer with the fire service's Gate-response unit, and the firefighter running the session is ten minutes into a talk on shutter cutters when his search dog, a scruffy rescue called Bori, walks into the middle of the room and lies down on your feet. 'That means she likes you,' he says. 'That's the only test that matters here.'",
	yes = { label = "Stay after to help with the kit", log = "You packed cutters and stretchers with him for an hour while Bori supervised. He told you about every rescue she's made. There are a lot.", gains = { strength = 1, sanity = 2 } },
	no = { label = "Head home", log = "Bori walked you to the door. He said, 'See you next weekend.' You went." },
}))
add(M({ id = "nm_gyumin_in_c", npc = "npc_gyumin_in", kind = "acquaintance", bond = 24, weight = 3,
	when = { minAge = 8, maxAge = 13, minYear = 3, district = { "seoul_mapo", "seoul_guro", "seoul_gangnam" } },
	minNpcAge = 18,
	title = "The Fire Station Open Day",
	text = "It's the fire station's open day. You've climbed on the engine, worn the helmet and sprayed the hose at a target, and now a young firefighter is showing a crowd of children the Gate-response unit's search dog, Bori, who is lying on her back with her legs in the air being admired.",
	yes = { label = "Ask what Bori does", log = "'She finds people,' he said, 'under things.' Then he hid behind the engine and let her find him, four times, for you. You've loved that dog ever since.", gains = { sanity = 3 } },
	no = { label = "Go back to the engine", log = "You climbed on the engine again. Bori found you there, which was apparently the point." },
}))
add(M({ id = "nm_jongsu_tak_b", npc = "npc_jongsu_tak", kind = "acquaintance", bond = 26, weight = 5,
	when = { minAge = 16, district = "busan", minYear = 3 },
	title = "The Gate Taxi",
	text = "It's raining, every taxi in Busan is taken, and the one that finally stops for you already has a Hunter in the back, in armour, with a spear across both laps. 'Sharing's fine,' says the driver. 'He's going to the shipyard Gate. You're going home. Shipyard first. Sit in the front.'",
	yes = { label = "Sit in the front and talk baseball", log = "He talked baseball all the way to the shipyard and all the way back, and wouldn't take your fare either. 'You sat with a Hunter in the rain,' he said. 'That counts.'", gains = { sanity = 3, charisma = 1 } },
	no = { label = "Wait for another taxi", log = "You waved him on. You saw the taxi again an hour later, going the other way, with the Hunter asleep in the back." },
}))
add(M({ id = "nm_geonwoo_ham_b", npc = "npc_geonwoo_ham", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 18, form = HUNTERS, flags = LIC, minYear = 4 },
	title = "The Squad's Recruitment Talk",
	text = "The Association's rapid-response squad is recruiting, and one of its A-ranks has been sent to give a talk at the branch to a room of licensed Hunters who mostly came for the free lunch. He gives the whole talk in his grey jacket, standing very straight, and ends it: 'We don't get a share. We get there first. Questions?'",
	yes = { label = "Ask what the worst part is", log = "'The coffee,' he said, and the room laughed, and then he said, 'and the Gates nobody wanted,' and it stopped. He found you afterwards and gave you his number, 'for when you're tired of guilds'.", gains = { willpower = 1 } },
	no = { label = "Take the free lunch", log = "You took a sandwich. He watched the room empty with the patience of a man who'd done this before." },
}))
add(M({ id = "nm_soyoung_bin_b", npc = "npc_soyoung_bin", kind = "acquaintance", bond = 20, weight = 4,
	when = { minAge = 19, form = CD_UP, flags = LIC, minYear = 4, district = SEOUL },
	title = "The Triage Lecture",
	text = "The academy's refresher course has a guest lecturer for triage: Ironvale's chief Healer, a former A&E doctor with a voice like a scalpel. Ten minutes in she points at you. 'You. You've hidden an injury on a raid. Everyone in this room has. Raise your hand if you have.' Every hand goes up.",
	yes = { label = "Keep your hand up and ask her why people do it", log = "'Because they think the next person needs it more,' she said. 'They're usually wrong. Report injuries. All of them.' At the end she stopped by your seat and said, 'Good question,' which, you were told, she had never been heard to say before.", gains = { intelligence = 1, vitality = 2 } },
	no = { label = "Put your hand down", log = "'Too late,' she said. 'I saw it.' The lecture was the most useful hour of the course." },
}))

return out
