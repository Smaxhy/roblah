--[[
	MEETING THEM: HUNTERS (ORIGINAL GAME CONTENT). Where a licensed Hunter's life meets the
	roster's Hunters: the Association's public raid board, a raid party, a guild's strike team,
	the collection crews, a sparring gym, and the guilds of Daegu, Gwangju, Busan and Incheon.

	Each card introduces one roster NPC (Roster.luau) once: its "meet" choice adds them to your
	life (addRelation with their roster id) and sets met_<npc id>; for those with a story of
	their own, it also schedules the first beat. A card for Gate Year 13 on is the kept-line twin
	(non-canon). Built with Events/Npc_Kit.luau (Kit.simple).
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

-- ── Seoul: the board, the raids, the guilds ────────────────────────────────
add(M({ npc = "npc_dasol_yeo", kind = "friend", bond = 36, story = true, weight = 7,
	when = { minAge = 16, form = HUNTERS, flags = LIC },
	title = "The Public Board",
	text = "The Association's public raid board at the Guro branch. A small woman in a patched jacket is copying every E-rank Gate on it into a notebook. 'Three hundred and nineteen,' she tells you, without being asked. 'Clears. Want to make it three-twenty?'",
	yes = { label = "Take the E-rank with her", log = "You cleared a goblin den in a car park in forty minutes. She wrote your name in the margin of number three hundred and twenty.", gains = { strength = 1, money = { 1, 2 } } },
	no = { label = "Wish her luck", log = "She grinned and went in alone. You saw her name on the clear board an hour later." },
}))
add(M({ npc = "npc_jaehyuk_nam", kind = "rival", bond = 18, story = true, weight = 6,
	when = { minAge = 19, form = CD_UP, flags = LIC },
	title = "Ironvale's Mage",
	text = "A shared raid with Ironvale. Their A-rank Mage reads your team's plan over your shoulder, says 'adequate', and changes two things in it with a pen. Both changes are right. That's the worst part.",
	yes = { label = "Tell him you'd have got there", log = "'Eventually,' he said. That was the start of a long and complicated acquaintance.", gains = { intelligence = 1 } },
	no = { label = "Ignore him", log = "You ignored him. He didn't notice, which was somehow worse." },
}))
add(M({ npc = "npc_yuri_bang", kind = "acquaintance", bond = 28, story = true, weight = 6,
	when = { minAge = 16, form = HUNTERS, flags = LIC, minYear = 3 },
	title = "You're on Camera",
	text = "A raid in Gangnam, and a Gold Thread streamer is filming it from the next team over: two million viewers, a camera on her shoulder, a smile like a lighthouse. She swings the camera at you. 'Say hi to chat!'",
	yes = { label = "Say hi to chat", log = "Forty thousand people commented on your hair. She found you afterwards and said you had 'a good face for danger'.", gains = { charisma = 1 } },
	no = { label = "Duck out of shot", log = "She laughed and found someone else to film. You were in the background of a clip that got nine million views anyway." },
}))
add(M({ npc = "npc_sanghoon_gil", kind = "acquaintance", bond = 26, story = true, weight = 6,
	when = { minAge = 18, form = HUNTERS, flags = LIC },
	title = "Four in a Party",
	text = "A freelance party of four for a D-rank in Guro. The B-rank axeman who's leading it insists on four, no more, and counts all of you at every door, out loud. He doesn't explain why. Nobody asks.",
	yes = { label = "Count with him", log = "At the third door you counted with him, out loud. He looked at you for a second, then nodded. You've had worse thanks.", gains = { willpower = 1 } },
	no = { label = "Leave the counting to him", log = "He counted. Everyone came out. He didn't say goodbye." },
}))
add(M({ npc = "npc_taemin_jang", kind = "acquaintance", bond = 26, story = true, weight = 5,
	when = { minAge = 18, form = CD_UP, flags = LIC },
	title = "The Worst Gate on the Board",
	text = "A big man with a greatsword is standing in front of the public board, reading the one Gate nobody's bid on: readings that wobble, a note that says 'unusual'. He taps it. 'That one,' he says, to nobody. Then, to you: 'You look bored too.'",
	yes = { label = "Ask what's unusual about it", log = "He told you, with relish. You came away with his number and a feeling you'd be seeing it again.", gains = { agility = 1 } },
	no = { label = "Take a nice safe one", log = "'Boring,' he said, cheerfully, and wrote his name on the bad one." },
}))
add(M({ npc = "npc_dahye_kwon", kind = "acquaintance", bond = 20, story = true, weight = 5,
	when = { minAge = 20, form = HIGH, flags = LIC },
	title = "The Empty Carriage",
	text = "The last train after an Ironvale joint raid. The only other person in the carriage is the A-rank Assassin who cleared half the Gate without anyone seeing her. She's sitting in the one seat out of the security camera's view. She looks up. 'You noticed me in there,' she says. 'Nobody does.'",
	yes = { label = "Say you notice things", log = "'Hm,' she said. She got off two stops early. The next week, a note in your locker: 'Empty carriage, Thursday.'", gains = { intelligence = 1 } },
	no = { label = "Pretend you didn't", log = "She almost smiled. You never saw her on the train again." },
}))
add(M({ npc = "npc_yeonwoo_han", kind = "friend", bond = 32, story = true, weight = 6,
	when = { minAge = 17, form = HUNTERS, flags = LIC },
	title = "Home by Six",
	text = "A Tanker on your raid keeps checking her watch in the third chamber. When the boss goes down she's out of the Gate at a run. 'School pickup,' she shouts over her shoulder. 'My brothers! Sorry! Good raid!'",
	yes = { label = "Run with her and carry her shield", log = "You made the school gate with a minute to spare. Two boys stared at you. 'Who's that?' 'A friend,' she said, out of breath, and you found that you were.", gains = { vitality = 1 } },
	no = { label = "Wave", log = "She waved back, already round the corner." },
}))
add(M({ npc = "npc_kanghyun_yeom", kind = "mentor", bond = 30, weight = 5,
	when = { minAge = 19, form = CD_UP, flags = LIC },
	title = "Last Out",
	text = "Ironvale's strike captain stands at the mouth of the Gate after the clear, counting every Hunter out by name, porters included. When he gets to you he doesn't know your name, so he asks it, and says it, and then counts you.",
	yes = { label = "Wait with him till the last one's out", log = "You waited. The last one out was a porter with a sprained wrist. The captain walked out after him and shook your hand.", gains = { willpower = 1, charisma = 1 } },
	no = { label = "Head for the van", log = "He counted you out. That was all." },
}))
add(M({ npc = "npc_yena_seok", kind = "rival", bond = 18, weight = 5,
	when = { minAge = 16, form = HUNTERS, flags = LIC, minYear = 6 },
	title = "The Frozen River",
	text = "A public raid by the Han. A teenage frost Mage gets bored waiting for the briefing and freezes a stretch of the river solid, to show she can. The Association officer goes purple. She looks at you, the only one laughing.",
	yes = { label = "Tell her it was impressive", log = "'Obviously,' she said. Then: 'You can keep up, I suppose.' From her, that's an invitation.", gains = { charisma = 1 } },
	no = { label = "Tell her it was reckless", log = "'Early,' she corrected you. 'Everyone else is late.' She didn't speak to you for the rest of the raid. She remembered your face." },
}))
add(M({ npc = "npc_eunha_kwak", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 18, form = HUNTERS, flags = LIC },
	title = "The Map Before the Raid",
	text = "Before a guild raid, a scout hands the team a hand-drawn map of the Gate: every room, every count, a note in the margin that says 'third room: watch the ceiling'. Nobody reads it but you. In the third room, you watch the ceiling.",
	yes = { label = "Find her after and thank her", log = "'You read it,' she said, as if you'd done something remarkable. She drew you a map of the city's best coffee, by hand.", gains = { intelligence = 1 } },
	no = { label = "Keep the map", log = "You kept it. You still look at it before raids sometimes, though it's for a Gate long closed." },
}))
add(M({ npc = "npc_hayun_kang", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 18, form = CD_UP, flags = LIC },
	title = "The Public Raid",
	text = "An Association public raid, short of A-ranks, and one turns up anyway: a young swordswoman with no guild patch who every recruiter in the car park is pretending not to stare at. She stands next to you in the line because you're the only one not looking at her.",
	yes = { label = "Talk about anything except her rank", log = "You talked about running shoes for twenty minutes. She laughed twice. At the end she said, 'Same raid next week?'", gains = { strength = 1 } },
	no = { label = "Leave her be", log = "She cleared the boss room alone in four minutes and left before the cameras arrived." },
}))
add(M({ npc = "npc_sejin_hong", kind = "acquaintance", bond = 28, weight = 5,
	when = { minAge = 16, form = HUNTERS, flags = LIC, district = SEOUL },
	title = "The Gym Floor",
	text = "A Hunter gym in Mapo with reinforced floors and a laminated price list on the wall: HEALS. BRUISE, SPRAIN, 'I DON'T KNOW WHAT THAT IS'. The D-rank Healer behind the counter looks at your shoulder and slides the list across.",
	yes = { label = "Pay for the sprain", log = "She fixed it in a minute and gave you a loyalty card. 'Tenth heal free,' she said. 'You'll get there.'", gains = { money = -1, vitality = 2 } },
	no = { label = "Walk it off", log = "'Your loss,' she said. 'Literally. That'll take a week.'" },
}))
add(M({ npc = "npc_insoo_yoon", kind = "mentor", bond = 30, weight = 5,
	when = { minAge = 17, form = HUNTERS, flags = LIC },
	title = "The Briefing",
	text = "An E-rank Gate, the easiest on the board, and the B-rank leading the party insists on a twenty-minute briefing with a hand-drawn plan and three exits marked. The others roll their eyes. You notice he's very calm, and very sure.",
	yes = { label = "Ask him why he briefs an E-rank", log = "'Because the day you stop is the day you need it,' he said. He told you about a guild called Morning Bell. You listened.", gains = { intelligence = 1, willpower = 1 } },
	no = { label = "Roll your eyes with the others", log = "The Gate was easy. You noticed he looked relieved anyway." },
}))
add(M({ npc = "npc_hyunjin_cho", kind = "mentor", bond = 24, weight = 6,
	when = { minAge = 17, career = { "guild_hunter", "elite_guild" } },
	title = "Rookie Drills",
	text = "A guild training day with Ironvale's rookies, shared hall, and an Ironvale scout walking the line correcting everyone's feet with the end of a practice baton, including yours, though you're not one of his.",
	yes = { label = "Ask him to show you properly", log = "He did, for forty minutes, without once being nice about it. You moved better by the end. 'Slightly,' he said.", gains = { agility = 2 } },
	no = { label = "Move your feet out of reach", log = "He tapped them anyway. He was right." },
}))
add(M({ npc = "npc_minsu_jeon", kind = "acquaintance", bond = 30, weight = 5,
	when = { minAge = 14, district = "seoul_guro", minYear = 1 },
	title = "The Hour After",
	text = "On your way home you pass a closing Gate in a car park, boss already dead, the tape still up. A man on a folding stool is sitting in front of it with a crossword and a thermos, guarding the last hour before it shuts. 'Five letters,' he says. 'Very large hole.'",
	yes = { label = "'Abyss'", log = "'Abyss!' He filled it in and poured you a cup of corn tea. The Gate closed while you were drinking it, with a soft sound like a door in another room.", gains = { sanity = 2 } },
	no = { label = "Keep walking", log = "He waved with his pen. The Gate closed behind you an hour later, on schedule." },
}))
add(M({ npc = "npc_daeho_choo", kind = "friend", bond = 34, weight = 7,
	when = { minAge = 16, career = "collection_crew" },
	title = "In Front of the Crew",
	text = "Your first shift on a Red Kite collection crew. A big D-rank with a shield walks in front of all of you through the cleared chambers, cheerfully, checking every corner. 'Strike team kills them,' he says. 'I stand in front of you in case they missed one. Nobody gets left on my crew.'",
	yes = { label = "Walk behind him", log = "He knew every miner's kids' names by the end of the shift. By the end of the week he knew yours.", gains = { willpower = 1 } },
	no = { label = "Keep to yourself", log = "He stood in front of you anyway. That's the job." },
}))
add(M({ npc = "npc_mirae_so", kind = "friend", bond = 34, weight = 6,
	when = { minAge = 16, maxAge = 40, career = "collection_crew" },
	title = "The Tuition Account",
	text = "The porter carrying the crate beside yours is nineteen and doing maths homework on the back of a manifest during the break. 'Tuition,' she explains, holding up a phone with a savings account on it. The account is called UNIVERSITY OR BUST.",
	yes = { label = "Help with the maths", log = "You did three problems together before the break ended. She got them all right. You got one.", gains = { intelligence = 1 } },
	no = { label = "Take your break", log = "She finished all of it before the whistle." },
}))
add(M({ npc = "npc_gisoo_do", kind = "mentor", bond = 32, story = true, weight = 6,
	when = { minAge = 16, form = LOW, flags = LIC },
	title = "The Crew Chief",
	text = "Mining work for low-rank Hunters: a cleared Gate, lamps, picks, crates. The crew chief is an E-rank of twelve years who walks the chamber tapping the walls with his pick, head tilted, listening. When he finds what he wants, he smiles like a boy.",
	yes = { label = "Ask him what he's listening for", log = "'The ring,' he said. 'Crystal rings.' He moved your hand to the rock. You didn't hear it. You wanted to.", gains = { money = { 1, 3 } } },
	no = { label = "Just dig", log = "You dug. He found the vein. Everyone got paid." },
}))
add(M({ npc = "npc_wonsik_uhm", kind = "acquaintance", bond = 20, weight = 4,
	when = { minAge = 16, form = HUNTERS, flags = LIC, district = SEOUL },
	title = "Weighed Twice",
	text = "The collection point's appraiser weighs your haul, then weighs it again, then holds one crystal up to the light for a long time. 'This one's cleaner than the rest,' he says. 'Where did it come from?' He's not accusing you. He's interested.",
	yes = { label = "Tell him the chamber", log = "He nodded and paid you a little more for it. 'Honest haul,' he wrote on the slip. You didn't know they wrote that.", gains = { money = { 1, 2 } } },
	no = { label = "Shrug", log = "He weighed it a third time and paid you exactly what it was worth." },
}))
add(M({ npc = "npc_seongjin_gu", kind = "acquaintance", bond = 22, story = true, weight = 5,
	when = { minAge = 17, form = HUNTERS, flags = LIC, district = SEOUL },
	title = "Under the Railway Arch",
	text = "A forge under a railway arch in Guro, sparks in the dark, and a smith who won't look up from his anvil. Your blade needs work. He holds out his hand for it without a word, looks at the edge, and then looks at you.",
	yes = { label = "Let him work on it", log = "He gave it back sharper than it's ever been, and charged you less than you'd expected. 'You look after it,' he said. 'Mostly.'", gains = { money = -1, strength = 1 } },
	no = { label = "Take it to a shop", log = "The shop did a worse job. You thought about the man under the arch." },
}))
add(M({ npc = "npc_eunjae_shin", kind = "acquaintance", bond = 28, weight = 4,
	when = { minAge = 16, form = HUNTERS, flags = LIC, district = "seoul_gangnam" },
	title = "Sparkles",
	text = "Between takes outside a Gold Thread promo shoot, a D-rank Mage in a very shiny jacket is sitting on a kerb eating a triangle of rice from the convenience store. 'Don't tell anyone,' she says. 'I'm meant to be on a diet of looking expensive.'",
	yes = { label = "Sit on the kerb too", log = "She showed you the bloopers. They were the best thing Gold Thread has ever made, and nobody will ever see them.", gains = { sanity = 2 } },
	no = { label = "Leave her to it", log = "She waved her rice ball at you. The jacket sparkled." },
}))
add(M({ npc = "npc_bitna_seo", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 16, district = "seoul_gangnam", minYear = 7 },
	title = "Four Minutes",
	text = "The lift in the guild tower takes six minutes to reach the top. A courier with an E-rank licence on a lanyard races past you up the stairs and is waiting at the top when the doors open, not even out of breath, holding a box of someone's lunch.",
	yes = { label = "Ask how", log = "'Fast is a job,' she said, and gave you her number. 'Need anything moved, call. I'm cheaper than the lift.'", gains = { agility = 1 } },
	no = { label = "Take the lift down", log = "She was at the bottom before you." },
}))

-- ── Lantern Row (Mapo) ─────────────────────────────────────────────────────
add(M({ npc = "npc_boram_joo", kind = "friend", bond = 34, story = true, weight = 7,
	when = { minAge = 14, district = "seoul_mapo", minYear = 2 },
	title = "Lantern Row",
	text = "A shop front on a lane in Mapo that floods, with paper lanterns hung outside and a sign that says LANTERN ROW GUILD. An archer is feeding a very fat cat on the step. 'We take the Gates nobody bids on,' she says. 'Want a tea? Mind the cat. She's the manager.'",
	yes = { label = "Have the tea", log = "The tea was terrible and the cat sat on you. You stayed two hours.", gains = { sanity = 2 } },
	no = { label = "Wave and go", log = "She waved. The lanterns were lit when you passed that night." },
}))
add(M({ npc = "npc_okja_bong", kind = "mentor", bond = 36, weight = 5,
	when = { minAge = 14, district = "seoul_mapo", minYear = 1 },
	title = "Have You Eaten?",
	text = "An old woman in a Lantern Row jacket stops you in the lane, looks you up and down and asks whether you've eaten. When you hesitate she steers you into the guild office by the elbow and puts a bowl in front of you. She's a C-rank Tanker. She is also, plainly, everyone's grandmother.",
	yes = { label = "Eat", log = "Rice, soup, six side dishes. She watched you finish every one and then gave you more to take home.", gains = { vitality = 2, sanity = 2 } },
	no = { label = "Say you're not hungry", log = "She didn't believe you. She put a container of kimchi in your bag anyway." },
}))
add(M({ npc = "npc_jinsol_ahn", kind = "friend", bond = 30, weight = 5,
	when = { minAge = 12, district = "seoul_mapo", minYear = 2 },
	title = "The Lit Lane",
	text = "The power has been out across Mapo for two nights after a substation Gate. On one lane every window is glowing anyway: a young Mage is sitting on a step holding a light the size of a football, keeping the whole street lit. People keep bringing her rice cakes.",
	yes = { label = "Bring her a rice cake too", log = "She thanked you three times and kept the light steady the whole time. 'It's all I can do,' she said. You told her it was a lot.", gains = { sanity = 2 } },
	no = { label = "Enjoy the light", log = "You walked home by her light. Everyone on the lane did." },
}))
add(M({ npc = "npc_kyuri_oh", kind = "friend", bond = 34, weight = 4,
	when = { minAge = 14, district = "seoul_mapo", minYear = 7 },
	title = "Fifty Metres",
	text = "A girl with an E-rank licence and a borrowed bow is shooting cans off a wall in the lane behind the Lantern Row office, at fifty metres, and hitting about one in three. 'One in three!' she tells you, delighted. 'Last week it was one in ten!'",
	yes = { label = "Set the cans up for her", log = "One in two by the end of the afternoon. She hugged you. Then she hugged the bow.", gains = { charisma = 1 } },
	no = { label = "Duck and walk on", log = "A can hit the wall beside you. 'Sorry!' she shouted, beaming." },
}))

-- ── Daegu: Nine Wells ──────────────────────────────────────────────────────
add(M({ npc = "npc_sujin_ko", kind = "mentor", bond = 32, story = true, weight = 6,
	when = { minAge = 18, form = HUNTERS, flags = LIC },
	title = "Found Late",
	text = "A request on the public board from a guild in Daegu: a mountain Gate, found late, not enough Hunters, travel paid. Its master meets the train herself, a B-rank Tanker with a flask of barley tea and boots older than your licence.",
	yes = { label = "Climb with Nine Wells", log = "You cleared it on a ridge in the rain with four of them. Afterwards she poured you tea on the summit and said, 'You don't complain about hills. Good.'", gains = { vitality = 2, money = { 2, 5 } } },
	no = { label = "Take a city job instead", log = "Someone else went. You heard they cleared it with an hour to spare." },
}))
add(M({ npc = "npc_bongsu_na", kind = "friend", bond = 34, weight = 5,
	when = { minAge = 16, district = "daegu", minYear = 1 },
	title = "The Singing Miner",
	text = "Someone is singing inside a cleared Gate on Palgongsan: an old hymn, slightly flat, echoing off the crystal walls. It's a Nine Wells miner, a cheerful D-rank, who stops when he sees you and says, 'Listen! Hear the hum? That's a vein.'",
	yes = { label = "Listen", log = "You heard it, faintly, under the echo of his song. He was so pleased he sang another verse.", gains = { sanity = 2 } },
	no = { label = "Leave him to his singing", log = "The song followed you all the way down the mountain." },
}))
add(M({ npc = "npc_somin_park", kind = "friend", bond = 32, weight = 5,
	when = { minAge = 16, district = "daegu", minYear = 3 },
	title = "Up the Ridge",
	text = "A B-rank Healer overtakes you on a steep trail on Palgongsan, uphill, at a run, carrying a pack bigger than she is, and stops at the top to wait for you. 'Sorry!' she says. 'I think better uphill. Want an apple?'",
	yes = { label = "Take the apple and walk with her", log = "She told you about every spring on the ridge and every Gate that's opened near one. You reached the top an hour later than you meant to, and didn't mind.", gains = { vitality = 1 } },
	no = { label = "Wave her on", log = "She was at the next ridge before you'd caught your breath." },
}))
add(M({ npc = "npc_sooah_ye", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 16, district = "daegu", minYear = 3 },
	title = "The Greenhouse",
	text = "A greenhouse on the edge of a university campus, and inside, plants that shouldn't exist: a blue flower that turns to face you, a vine with a faint glow. The biologist inside shouts 'don't step there!' and then, much more warmly, 'hi!'",
	yes = { label = "Ask what they are", log = "'Seeds that came through a Gate before it closed,' she said. She showed you all forty. You'll never look at a weed the same way.", gains = { intelligence = 1 } },
	no = { label = "Step back out", log = "The blue flower turned to watch you go." },
}))
add(M({ npc = "npc_bora_kook", kind = "acquaintance", bond = 28, story = true, weight = 6,
	when = { minAge = 16, district = "daegu", minYear = 3 },
	title = "Something on the Doorstep",
	text = "There's something on your doorstep this morning: six legs, fur like moss, eyes like wet stones, humming. It doesn't seem to want to hurt anyone. An hour later a vet with a carrier and a permit arrives at a run. 'Sorry, sorry,' she says. 'He gets out. He's never sat on anyone's doorstep before.'",
	yes = { label = "Help her coax it into the carrier", log = "It went in only when you held the door. The vet stared at you. 'Come and visit,' she said. 'He likes you. He doesn't like anyone.'", gains = { sanity = 2 } },
	no = { label = "Let her handle it", log = "It took her twenty minutes. It hummed at you the whole time." },
}))
add(M({ id = "nm_bora_kook_x", npc = "npc_bora_kook", kind = "acquaintance", bond = 26, story = true, weight = 3,
	when = { minAge = 18, form = HUNTERS, flags = LIC, minYear = 4 },
	title = "It Followed You Out",
	text = "After a raid you notice something small has followed you out of the Gate before it closed: a creature like a moss-covered cat with too many legs, which hasn't attacked anyone and keeps trying to sit on your boot. The Association sends for the one vet in the country who handles them, from Daegu.",
	yes = { label = "Wait with it until she arrives", log = "She arrived at midnight with a carrier and a very tired face, and thanked you for not 'dealing with it'. 'Most Hunters would have,' she said.", gains = { sanity = 2 } },
	no = { label = "Leave it with the Association", log = "You heard later the vet took it home. You hoped so." },
}))

-- ── Gwangju ────────────────────────────────────────────────────────────────
add(M({ npc = "npc_kyungsoo_lim", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 18, form = HUNTERS, flags = LIC, minYear = 2 },
	title = "The Heavy Air",
	text = "On a hiking trail outside Gwangju a Ranger stops you with a raised hand and stands very still. 'Air's heavy,' he says. 'Feel it?' Twenty metres off the path, behind a rock, there's a Gate nobody's reported. He's already filling in the Association's bounty form.",
	yes = { label = "Help him mark it", log = "He split the bounty with you, exactly half, to the won. 'Fair split,' he said, and gave you his number.", gains = { money = { 1, 3 } } },
	no = { label = "Leave it to him", log = "He reported it. It was cleared before it broke. He was paid. He seemed happy about that part especially." },
}))
add(M({ npc = "npc_nayeon_kal", kind = "acquaintance", bond = 26, weight = 5,
	when = { minAge = 16, district = "gwangju", minYear = 3 },
	title = "A Hundred Metres",
	text = "In a car park at dusk, an archer in a Granite Bell jacket is shooting at a target a hundred metres away, again and again, until the security guard switches the lights off. She shoots the last arrow in the dark. It lands dead centre.",
	yes = { label = "Clap", log = "She turned round, startled, then laughed. 'Nobody ever watches,' she said. 'Come tomorrow. I'll do a hundred and ten.'", gains = { charisma = 1 } },
	no = { label = "Slip away", log = "You heard the thud of the arrows all the way to the bus stop." },
}))
add(M({ npc = "npc_jaeseok_lee", kind = "friend", bond = 32, weight = 4,
	when = { minAge = 16, district = "gwangju", minYear = 3 },
	title = "Arm-Wrestle",
	text = "A big cheerful brawler from the Granite Bell Guild is challenging everyone in a street-food alley to arm-wrestle, for the bill. He's undefeated. He looks at you with enormous hope.",
	yes = { label = "Accept", clash = chk("strength", 2, 6, 3, "A Granite Bell brawler"), log = "You lost, obviously, but you lasted eleven seconds, which nobody else had, and he paid for your dinner out of respect.", loseLog = "You lost in one second. He paid anyway and made you come to karaoke on Friday.", gains = { strength = 1 } },
	no = { label = "Challenge him to karaoke instead", log = "He accepted with a roar. You both lost to a grandmother at the next table." },
}))
add(M({ npc = "npc_beomsoo_yuk", kind = "friend", bond = 34, story = true, weight = 5,
	when = { minAge = 14, district = "gwangju", minYear = 1 },
	title = "The Touchline",
	text = "A Saturday match on a children's football pitch. The coach, a very big man in a tracksuit, has run out of hands: a box of oranges, a bag of cones, and twelve children who all want to be goalkeeper. He holds out the oranges to you hopefully.",
	yes = { label = "Take the oranges", log = "You cut forty of them. At half-time he said you were the best orange-cutter the club had ever had. You were very proud of this.", gains = { sanity = 2 } },
	no = { label = "Watch from the fence", log = "The children lost four-nil and were delighted. So was he." },
}))

-- ── Busan ──────────────────────────────────────────────────────────────────
add(M({ npc = "npc_kiho_dong", kind = "mentor", bond = 30, weight = 5,
	when = { minAge = 17, district = "busan", form = HUNTERS, flags = LIC },
	title = "The Docks",
	text = "A Gate in a dry dock at Yeongdo, and the Harbour Crane Guild has it in hand: dockworkers with shields, dockworkers carrying crates, and their master, an A-rank Tanker in a hi-vis vest, standing in front of all of them. 'Lend a hand?' he calls. 'We grill after.'",
	yes = { label = "Lend a hand", log = "You held the crane side while they cleared it. They grilled mackerel on the dock afterwards and he gave you the first one.", gains = { strength = 1, money = { 1, 3 } } },
	no = { label = "Leave it to the dockworkers", log = "They didn't need you. They cleared it in an hour and grilled anyway." },
}))
add(M({ npc = "npc_yoonseo_chang", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 15, district = "busan", minYear = 4 },
	title = "The Yoonseo Blackout",
	text = "Every light in Yeongdo has just gone out. In the dark, on a shipyard roof, someone is laughing, and her hair is standing straight up and crackling. 'Sorry!' a voice calls down. 'Bit much! Is anyone hurt? Good! Sorry!'",
	yes = { label = "Shout up that it was beautiful", log = "It had been, honestly: a whole sky of lightning over the harbour. She came down to thank you, still sparking. You both got a small shock shaking hands.", gains = { sanity = 2 } },
	no = { label = "Find a torch", log = "The lights came back an hour later. People are still calling it the Yoonseo blackout." },
}))
add(M({ npc = "npc_minh_tran", kind = "friend", bond = 32, weight = 4,
	when = { minAge = 16, district = "busan", minYear = 4 },
	title = "Pho at the Shipyard",
	text = "A Vietnamese D-rank on the shipyard crew has brought a pot of pho to the Gate cordon for everyone waiting, Hunters and porters and police alike, and is handing out bowls from the back of a van.",
	yes = { label = "Take a bowl and help hand them out", log = "Forty bowls, a ladle and a lot of laughing. He told you about his sister at university. He was so proud he forgot to eat.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Take a bowl", log = "It was excellent. You meant to go back and thank him." },
}))
add(M({ npc = "npc_sebastian_ward", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 16, district = "busan", minYear = 4 },
	title = "G'day",
	text = "At the Jagalchi fish market an Australian Tanker is trying to order everything at once in very bad Korean, and the fishmonger is laughing so hard she can't serve him. He turns to you in despair. 'Mate,' he says. 'Help.'",
	yes = { label = "Order for him", log = "You ordered for both of you. He insisted on paying, and on telling you about surfing for an hour.", gains = { sanity = 2 } },
	no = { label = "Leave him to it", log = "He came away with an octopus, which was not what he'd wanted, and looked thrilled." },
}))
add(M({ npc = "npc_tomas_silva", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 16, district = "busan", minYear = 4 },
	title = "Charts",
	text = "A Portuguese Ranger is selling hand-drawn sea charts off a folding table at the breakwater: every Gate that's opened over the water off Busan, in blue ink. The fishermen are buying them while pretending they think he's mad.",
	yes = { label = "Buy one", log = "He signed it and drew a little boat in the corner. 'Fair winds,' he said. You hung it on your wall.", gains = { money = -1, intelligence = 1 } },
	no = { label = "Look and walk on", log = "He waved. You saw a fishing boat steer wide of a patch of empty sea that afternoon." },
}))
add(M({ npc = "npc_okhee_mun", kind = "mentor", bond = 26, story = true, weight = 5,
	when = { minAge = 14, district = "busan", minYear = 2 },
	title = "The Roof",
	text = "An old woman keeps pigeons on the roof across from yours. She never speaks to anyone. One evening every bird in the sky comes home to her at once, and she stands and looks straight at you across the gap, as if you should have noticed something.",
	yes = { label = "Go over and ask", log = "She didn't say much. She let you sit on an upturned crate beside the loft. Twenty minutes later, the sirens started.", gains = { willpower = 1 } },
	no = { label = "Close the window", log = "The sirens started twenty minutes later. You thought of her." },
}))
add(M({ npc = "npc_dukhwan_sa", kind = "mentor", bond = 34, weight = 7,
	when = { minAge = 14, district = "busan", hasCondition = { "broken_arm", "broken_ribs", "burns", "scarred", "fever" } },
	title = "Above the Bakery",
	text = "Someone tells you about a Healer above a bakery who charges what you can pay. The stairs are steep. At the top an old man with a pharmacist's hands looks at your injury, tuts, and sends his nephew down for bread before he does anything else.",
	yes = { label = "Let him heal you", log = "He healed it slowly, carefully, talking about fishing the whole time. He charged you a loaf of bread. You paid more. He pretended not to notice.", gains = { vitality = 6, cure = "any" } },
	no = { label = "Go to a guild Healer", log = "The guild Healer was faster and charged you a week's pay." },
}))
add(M({ npc = "npc_hyesun_bok", kind = "acquaintance", bond = 26, weight = 3,
	when = { minAge = 16, district = "busan", minYear = 1 },
	title = "Night Radio",
	text = "Your radio is on at two in the morning, and the host of the night show is reading a Gate alert in her calm, warm voice, then a letter from a fisherman, then a song request. On impulse you write her a letter of your own.",
	yes = { label = "Post it", log = "She read it out the next week, without your name. 'To the listener who can't sleep,' she said. 'Neither can I. That's why I'm here.' She wrote back, by hand.", gains = { sanity = 3 } },
	no = { label = "Tear it up", log = "She played a song you liked anyway. You listened until dawn." },
}))

-- ── Incheon ────────────────────────────────────────────────────────────────
add(M({ npc = "npc_jangmi_ka", kind = "friend", bond = 30, weight = 5,
	when = { minAge = 16, district = "incheon", minYear = 3 },
	title = "Harbour Chicken",
	text = "A Saltgrass Guild scout is eating fried chicken on a bollard at the harbour, watching the cranes, between shifts. She offers you the box. 'Best in Incheon,' she says. 'I'd know. I've eaten here every night for three years.'",
	yes = { label = "Take a piece and sit", log = "She was right. You talked about the port until the cranes' lights came on. She asked you to come again.", gains = { sanity = 2 } },
	no = { label = "Say no thanks", log = "You smelled it all the way to the bus. You regretted it." },
}))
add(M({ npc = "npc_hyukjae_ong", kind = "acquaintance", bond = 26, story = true, weight = 5,
	when = { minAge = 19, district = "incheon", form = HUNTERS, flags = LIC },
	title = "A Friend of the Port",
	text = "Saltgrass Guild's vice-master shakes your hand at a port Gate like you're an old friend, though you've never met. He knows your rank, your guild and your last three raids. 'I make it my business to know good people,' he says. 'Lunch?'",
	yes = { label = "Have lunch", log = "He paid. He talked about the port, and opportunities, and how the guild keeps its scouts paid. You liked him more than you meant to.", gains = { money = 1 } },
	no = { label = "Decline politely", log = "'Another time,' he said, as if he already knew there'd be one." },
}))
add(M({ npc = "npc_hao_xu", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 16, district = "incheon", minYear = 3 },
	title = "Chinatown",
	text = "A Chinese Ranger from the container yards is going stall to stall in Incheon's Chinatown with a notebook, rating the dumplings. 'Stall nine,' he says, when he sees you watching. 'Trust me. Stall nine.'",
	yes = { label = "Go to stall nine with him", log = "He was right. He was also right about stall fourteen. You ate far too much.", gains = { sanity = 2 } },
	no = { label = "Try stall three", log = "Stall three was fine. You kept thinking about stall nine." },
}))
add(M({ npc = "npc_aleksandra_nowak", kind = "acquaintance", bond = 20, weight = 4,
	when = { minAge = 19, form = CD_UP, flags = LIC, minYear = 4 },
	title = "The Wall for Hire",
	text = "A joint raid with a contracted A-rank Tanker from Poland. She says four words in the whole briefing, one of which is 'behind'. In the boss room she stands in front of the entire party and doesn't move once, and nothing gets past her.",
	yes = { label = "Thank her afterwards", log = "'Hm,' she said. Then: 'You stood well.' From her it was a medal. She gave you her contract agent's number.", gains = { willpower = 1 } },
	no = { label = "Nod", log = "She nodded back. That was the conversation." },
}))
add(M({ npc = "npc_rafael_cruz", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 16, district = "incheon", minYear = 3 },
	title = "The Ferry Back",
	text = "A Gate has opened on one of the islands off Incheon, and every ferry has been ordered back to port except one, whose engineer has talked the captain into one more trip for the people on the pier. You're on the pier.",
	yes = { label = "Help load the ferry", log = "Two hundred people in one trip. The engineer, a cheerful Filipino with grease to the elbows, sang the whole crossing. Badly. Everyone joined in.", gains = { charisma = 1, sanity = 2 } },
	no = { label = "Get on and keep your head down", log = "You got off at the port alive and very grateful to a man whose name you didn't catch." },
}))
add(M({ npc = "npc_kyunghee_myung", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 17, district = "incheon", form = HUNTERS, flags = LIC },
	title = "Second-Hand Armour",
	text = "A gear shop near the port with racks of other people's armour and a woman behind the counter who tells you which guild every breastplate came from by its scratches, and which raid. 'Selling?' she says. 'Buying? Just looking? Everything's on sale. Nothing's on sale.'",
	yes = { label = "Sell your old guard", log = "She gave you a third more than anyone else would have. You suspect she still made a profit. You don't mind.", gains = { money = { 1, 3 } } },
	no = { label = "Just look", log = "She talked the whole time you looked. You learned more about guild politics in ten minutes than in a year." },
}))
add(M({ npc = "npc_seri_pang", kind = "acquaintance", bond = 22, story = true, weight = 4,
	when = { minAge = 18, form = HUNTERS, flags = LIC, minYear = 4 },
	title = "A Card in Your Locker",
	text = "There's a card in your locker at the branch that nobody admits to putting there: a warehouse address in Incheon, and a line in neat handwriting. 'For crystals the collection point undervalues. A third more. No questions, either way.'",
	yes = { label = "Go and see who's asking", log = "A B-rank Mage struck off the register, in an office that smelled of coffee. She was very honest about being a criminal, which was disarming.", gains = { intelligence = 1 } },
	no = { label = "Bin the card", log = "Another one was in your locker the next month. You binned that too." },
}))

-- ── the rogues ──────────────────────────────────────────────────────────────
add(M({ npc = "npc_gangmin_ki", kind = "acquaintance", bond = 22, story = true, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 3 },
	title = "A Crew in the Car Park",
	text = "In a car park in Garibong, a young man with a C-rank's ease is loading crystals into a car boot with three others. No guild patch. No licence on a lanyard. He sees you see, and doesn't run. 'Cold winter coming,' he says. 'People need heating.'",
	yes = { label = "Ask who he sells to", log = "'People who can't afford the collection point,' he said. He told you his name, which surprised you both.", gains = { charisma = 1 } },
	no = { label = "Walk away", log = "'You never saw me,' he called. You had, though." },
}))
add(M({ npc = "npc_bonggu_wi", kind = "acquaintance", bond = 18, weight = 3,
	when = { minAge = 18, district = { "busan", "incheon", "seoul_guro" }, minYear = 4 },
	title = "The Man in the Fisherman's Cap",
	text = "A big man in a fisherman's cap is leaving a bag on a doorstep in your street at dawn. When he straightens up he sees you, and for a second you think he'll run. Instead he says, 'That family's son died on a guild raid. Nobody paid them.' Then he walks away, unhurried.",
	yes = { label = "Catch him up", log = "He let you walk with him to the end of the street. He didn't say much. He said his name, and that you'd hear it on the news one day, and that it wouldn't be the whole story.", gains = { willpower = 1 } },
	no = { label = "Let him go", log = "The family found mana crystals in the bag, worth a year's rent. They never knew who." },
}))
add(M({ npc = "npc_dante_morales", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 18, district = "us_west", form = HUNTERS, flags = LIC },
	title = "The Private Job",
	text = "A rancher's Gate in the Valley, too far out for the Bureau to bother with this week, and a cheerful B-rank in sunglasses who's been hired to clear it, privately, and is short a hand. 'Grey area,' he says. 'Pays green, though.'",
	yes = { label = "Help him clear it", log = "It went fine. He paid you in cash and gave you a card that just said DANTE and a phone number.", gains = { money = { 2, 5 } } },
	no = { label = "Tell him to call the Bureau", log = "'The Bureau,' he said, delighted, as if you'd told a joke." },
}))

return out
