--[[
	MEETING THEM: THE WORLD, AND THE DAY AFTER (ORIGINAL GAME CONTENT). The roster's people
	abroad (Tokyo, the American coasts, Beijing, Mumbai) and the ones who come to Korea (an
	exchange, a conference, a job), plus the people a life meets in the hours after a Gate it was
	caught up in.

	THE DAY AFTER: these cards wait on the incident flags the lore stream asks the engine to keep
	(HunterWorld.afterChoice: hw_was_city, hw_was_break, hw_was_raid, hw_was_red, hw_was_double,
	hw_saved, set when a life comes through an incident card). Until that hook is in they don't
	come up, and nobody is out of reach for it: each of these people also has an everyday meeting
	in Npc_Meet_City.luau (and Party.rosterMeet brings anyone in now and then).

	Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local M = K.simple
local HUNTERS, CD_UP, HIGH = K.HUNTERS, K.CD_UP, K.HIGH
local LIC = { "licensed" }
local SEOUL = { "seoul_gangnam", "seoul_mapo", "seoul_guro" }
local KOREA = { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon", "busan", "gwangju", "daegu" }

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── Jeju, before and after ──────────────────────────────────────────────────
add(M({ npc = "npc_jaehwan_pyo", kind = "friend", bond = 32, weight = 8, twin = false,
	when = { minAge = 14, district = "jeju", maxYear = 5 },
	title = "The Van",
	text = "A coast Gate near Samyang beach, and a Jeju guild of twelve people and one battered van is clearing it: the Tangerine Guild, they call themselves. A young Ranger hands round tangerines from his grandfather's grove while they wait for the Association. 'Best on the island,' he says. 'Best in the world, actually.'",
	yes = { label = "Take one", log = "He was right. He told you about every tree in the grove. You promised to come and see them.", gains = { sanity = 2 } },
	no = { label = "Say thanks, you're fine", log = "He pressed one into your hand anyway. 'For later,' he said." },
}))
add(M({ id = "nm_jaehwan_pyo_r", npc = "npc_jaehwan_pyo", kind = "friend", bond = 30, weight = 6, twin = false,
	when = { minAge = 14, district = KOREA, minYear = 6, maxYear = 10 },
	title = "The Folded Flag",
	text = "In the evacuees' queue at the district office, a young man from Jeju is holding a plastic bag with a folded flag in it, very carefully, as if it might break. TANGERINE GUILD, it says, in faded orange letters. He catches you reading it.",
	yes = { label = "Ask about the guild", log = "Twelve people and a van, he said. Coast Gates. He told you about his grandfather's grove for an hour, in the queue, and you didn't mind the wait.", gains = { charisma = 1 } },
	no = { label = "Give him your place in the queue", log = "He thanked you. You saw him fold the flag again, later, on a bench outside." },
}))

-- ── Seoul's own: healers, the old sword teacher ──────────────────────────────
add(M({ npc = "npc_hyein_noh", kind = "friend", bond = 32, story = true, weight = 6,
	when = { minAge = 16, district = SEOUL, minYear = 2 },
	title = "Tea at the Collection Point",
	text = "A Healer in a cardigan is going down the line of porters at the collection point with a thermos and paper cups, healing bruises for half the going rate and the cuts for free. 'Sit,' she tells you. 'You're limping. No, you are. Sit.'",
	yes = { label = "Sit", log = "She fixed your ankle and made you drink the tea, which was terrible. 'Eat something green,' she said. You promised.", gains = { vitality = 3 } },
	no = { label = "Say you're fine", log = "'Everyone says that,' she said, and moved down the line." },
}))
add(M({ npc = "npc_kwangmin_sim", kind = "mentor", bond = 30, story = true, weight = 5,
	when = { minAge = 13, district = "seoul_guro", minYear = 1 },
	title = "The Basement Under the Laundromat",
	text = "There's a sign on the laundromat door: SWORD CLASS, BASEMENT, TUESDAYS. FREE FOR THOSE WHO CAN'T PAY. Downstairs, among the pipes, a retired C-rank with bad knees is teaching twelve teenagers to stand up straight.",
	yes = { label = "Join the class", log = "He tapped your foot with a wooden sword. 'You stand like you're waiting for a bus,' he said. You came back every Tuesday.", gains = { strength = 1 } },
	no = { label = "Watch from the stairs", log = "He saw you watching. 'Tuesdays,' he said. 'Bring water.'" },
}))
add(M({ npc = "npc_camille_laurent", kind = "friend", bond = 30, story = true, weight = 5,
	when = { minAge = 18, district = SEOUL, minYear = 4 },
	title = "The Foreign Healer",
	text = "A French Healer is sitting in a public ward's waiting room with a notebook full of diagrams of how the ward works, asking the receptionist questions in careful Korean. The receptionist is losing patience. She turns to you. 'Excuse me. Who decides who goes first?'",
	yes = { label = "Explain it", log = "You explained what you knew. She drew it as a diagram and showed you. It was better than the one on the wall.", gains = { intelligence = 1 } },
	no = { label = "Say you don't know", log = "'Nobody knows,' she said, delighted. 'That's what I'm finding out.'" },
}))
add(M({ npc = "npc_lukas_brandt", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 18, district = SEOUL, minYear = 4, min = { intelligence = 28 } },
	title = "Carvings",
	text = "At a university open lecture, a German Mage is showing photographs of symbols carved into dungeon walls: Gates in Korea, Peru, Norway. Some of the symbols repeat. Nobody can read them. 'Yet,' he says, and the hall laughs, and he doesn't.",
	yes = { label = "Ask a question afterwards", log = "He was so pleased someone had a question that he gave you a copy of his photographs. You look at them sometimes.", gains = { intelligence = 2 } },
	no = { label = "Leave with the crowd", log = "You thought about the repeated symbols all the way home." },
}))
add(M({ npc = "npc_layla_hassan", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 18, district = SEOUL, minYear = 4 },
	title = "Older Than Anything",
	text = "An Egyptian archaeologist is arguing with a guild master at a Gate entrance: there's a ruin inside, columns and a carved hall, and the guild wants to smash through it for the crystals. She has a camera and fifteen minutes. 'Please,' she says to you. 'Hold this light.'",
	yes = { label = "Hold the light", log = "She photographed every column in fourteen minutes. The guild went in at fifteen. 'Thank you,' she said. 'You held history.'", gains = { intelligence = 1 } },
	no = { label = "Leave them to it", log = "You heard later she got her photographs. Most of them." },
}))
add(M({ npc = "npc_oliver_hughes", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 4 },
	title = "A Guidebook",
	text = "A British Ranger is sitting in a cafe proofreading a thick manuscript called A HUNTER'S GUIDE TO KOREA, with a pot of tea he's made himself from a tin in his bag. The safety chapter is longer than the rest of the book put together. 'My publisher hates it,' he says, beaming.",
	yes = { label = "Ask to read the safety chapter", log = "It was very good. You told him so. He thanked you three times and gave you a signed proof.", gains = { intelligence = 1 } },
	no = { label = "Leave him to his tea", log = "He raised his cup to you as you left." },
}))
add(M({ npc = "npc_tunde_adeyemi", kind = "friend", bond = 32, weight = 4,
	when = { minAge = 16, district = SEOUL, minYear = 5 },
	title = "Annyeong",
	text = "A Nigerian Hunter on an exchange is trying to order at a market stall in Guro, one Korean word at a time, while the owner shouts encouragement. He gets to the end of the sentence and the whole queue applauds. He bows, delighted. 'Annyeong!' he says to you.",
	yes = { label = "Teach him the word for 'spicy'", log = "He made you teach him four more. He used all of them at once, on the next stall. The owner gave him free dumplings.", gains = { charisma = 1 } },
	no = { label = "Clap with the queue", log = "He bowed again. You went home smiling." },
}))
add(M({ npc = "npc_grace_kim", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 19, district = "seoul_gangnam", minYear = 4 },
	title = "The Liaison Desk",
	text = "In the Association's lobby, a Korean-American Mage from the Hunter Bureau's liaison desk is on the phone apologising to someone in two languages at once for an American Hunter who did something stupid in Gangnam. She hangs up, sees you, and sighs. 'Every week,' she says. 'Coffee?'",
	yes = { label = "Get coffee", log = "She told you about Queens, and her grandmother, who has made more friends in Seoul in a year than Grace has in her life.", gains = { charisma = 1 } },
	no = { label = "Say you're busy", log = "'Everyone's busy,' she said, and answered the next call." },
}))
add(M({ npc = "npc_ana_lima", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 19, form = CD_UP, flags = LIC, minYear = 5 },
	title = "Fall Back, in Five Languages",
	text = "An international raid briefing: Korean, Japanese, American and Brazilian Hunters in one room, and a translator turning the raid plan into four languages without a single pause. Afterwards she corners you: 'You. You understood the Korean plan. Did I get the third room right?'",
	yes = { label = "Go through it with her", log = "She'd got it exactly right. She just needed someone to tell her. She bought you lunch.", gains = { intelligence = 1 } },
	no = { label = "Say it was perfect", log = "'It was,' she said, relieved. 'It has to be.'" },
}))
add(M({ npc = "npc_ingrid_dahl", kind = "acquaintance", bond = 20, weight = 3,
	when = { minAge = 18, form = HUNTERS, flags = LIC, minYear = 5 },
	title = "Cold Gates",
	text = "A frozen-cavern Gate, and the coldest member of the party is a Norwegian frost Mage taking the cavern's temperature every hundred metres with a thermometer. She says nothing at all for an hour, and then, at the boss room, 'Colder here. Interesting.'",
	yes = { label = "Ask what's interesting", log = "She explained, at length, in a soft voice. She gave you a hand warmer she didn't need. It was the warmest conversation of your week.", gains = { intelligence = 1 } },
	no = { label = "Stay warm", log = "She took the boss room's temperature and wrote it down. That was all." },
}))
add(M({ npc = "npc_miyu_kaneda", kind = "friend", bond = 32, weight = 4,
	when = { minAge = 18, maxAge = 32, district = "seoul_mapo", minYear = 5 },
	title = "Night Market Rankings",
	text = "A Japanese design student with a D-rank Ranger's licence is at the Mangwon night market with a notebook in which she ranks every night market in Seoul. 'Mangwon is number one,' she tells you. 'Fight me.' Then: 'Karaoke after?'",
	yes = { label = "Go to karaoke", log = "She sang four songs in two languages and made you sing one. It was a disaster. She rated it nine out of ten.", gains = { sanity = 3 } },
	no = { label = "Agree that Mangwon is number one", log = "'Correct,' she said, and wrote your name in the notebook under 'people with taste'." },
}))
add(M({ npc = "npc_aiko_mori", kind = "acquaintance", bond = 22, weight = 3,
	when = { minAge = 20, district = SEOUL, minYear = 4 },
	title = "A Tokyo Reporter",
	text = "A Japanese reporter covering Korea's guilds asks you, very politely, for five minutes on what ordinary people in Seoul think of the Gates. When you start talking she puts her pen down and just listens.",
	yes = { label = "Give her the five minutes", log = "It was forty. Her article quoted you, unnamed, in its first line. She sent you a copy with a note in careful Korean.", gains = { charisma = 1 } },
	no = { label = "Say you'd rather not", log = "'Of course,' she said, and thanked you anyway." },
}))
add(M({ npc = "npc_hyunsoo_seon", kind = "acquaintance", bond = 22, weight = 4,
	when = { minAge = 18, district = "incheon", minYear = 3, min = { intelligence = 25 } },
	title = "The Production Line",
	text = "A factory open day in Incheon, and an engineer is showing visitors the line where every one of the Association's measuring devices is made. 'Three hundred and forty,' he says. 'The hard part isn't counting mana. It's counting the same thing twice.'",
	yes = { label = "Ask how they calibrate", log = "He lit up and showed you for half an hour. At the end he gave you his card. 'If you ever see a reading that's wrong,' he said, 'call me first.'", gains = { intelligence = 2 } },
	no = { label = "Take the free pen", log = "The pen said ACCURACY IS RESPECT. You still have it." },
}))
add(M({ npc = "npc_elif_yilmaz", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 16, district = "busan", minYear = 4 },
	title = "Mending Stone",
	text = "On a street in Busan damaged by a break, a Turkish Mage has her hands flat on a cracked old wall, and the crack is closing, slowly, like a wound healing. The demolition crew waiting beside her are not happy. She doesn't look up. 'It's beautiful, no?' she says. 'It deserves to stand.'",
	yes = { label = "Stand with her against the crew", log = "The crew waited, grumbling. The wall stood. She bought you tea from a stall and told you about the markets of Istanbul.", gains = { charisma = 1 } },
	no = { label = "Leave them to argue", log = "When you passed the next week, the wall was still there." },
}))

-- ── Tokyo ───────────────────────────────────────────────────────────────────
add(M({ npc = "npc_kenta_morioka", kind = "friend", bond = 32, story = true, weight = 6,
	when = { minAge = 18, form = HUNTERS, flags = LIC, district = SEOUL, minYear = 3, maxYear = 10 },
	title = "The Exchange Hunter",
	text = "A Japanese swordsman from the Kawasemi Guild, in Seoul on a year's exchange, has joined your raid party. He bows to everyone, apologises for his Korean, and fights brilliantly. Afterwards he's eating a convenience-store rice ball alone on a bench.",
	yes = { label = "Ask if he wants real food", log = "He looked so grateful you nearly laughed. 'Please,' he said. 'I don't know how to order anything else.'", gains = { charisma = 1 } },
	no = { label = "Wave goodbye", log = "He waved back with the rice ball." },
}))
add(M({ npc = "npc_nobuo_ishida", kind = "mentor", bond = 24, weight = 5,
	when = { minAge = 14, district = "tokyo", minYear = 1 },
	title = "The Dojo",
	text = "A kendo dojo in Tokyo that now teaches Hunters, and its teacher, an old swordsman who awakened at sixty, makes you bow at the door before you're allowed to watch. 'A blade is not a weapon,' he says to the class. 'It is a question.'",
	yes = { label = "Ask to learn", log = "He made you sweep the floor for a week first. Then he taught you to hold a practice sword. You've never been so tired or so calm.", gains = { strength = 1, willpower = 1 } },
	no = { label = "Bow and go", log = "He bowed back, exactly as deep." },
}))
add(M({ npc = "npc_sayaka_oda", kind = "friend", bond = 30, weight = 5,
	when = { minAge = 14, district = "tokyo", minYear = 2 },
	title = "The Shelter",
	text = "An evacuation shelter under a Tokyo school after a break, and a Healer from the Kawasemi Guild is going from blanket to blanket healing scraped knees and giving the children paper and crayons. She has a whole box of their drawings already. 'I keep them all,' she says.",
	yes = { label = "Help with the crayons", log = "You handed out crayons for three hours. She gave you one of the drawings, a Gate with a big smiling sun beside it.", gains = { sanity = 3 } },
	no = { label = "Rest", log = "She brought you tea anyway." },
}))
add(M({ npc = "npc_haruka_kuroda", kind = "acquaintance", bond = 18, weight = 3,
	when = { minAge = 18, district = "tokyo", form = HUNTERS, flags = LIC },
	title = "Gate Locations, for Sale",
	text = "A woman in a dark coat falls into step beside you on a Shinjuku street and says, without looking at you, 'There's an unreported D-rank in a parking garage in Nakano. Opened six hours ago. The Association won't measure it till Thursday.' Then she names a price.",
	yes = { label = "Ask why she's telling you", log = "'You looked like you'd report it,' she said. 'Sometimes I like that.' She gave you the address for free, and vanished into a crowd.", gains = { intelligence = 1 } },
	no = { label = "Keep walking", log = "She peeled away at the next corner, as if she'd never been there." },
}))
add(M({ npc = "npc_daichi_hayashi", kind = "acquaintance", bond = 20, weight = 3,
	when = { minAge = 20, form = HIGH, flags = LIC, minYear = 5 },
	title = "An Offer from Tokyo",
	text = "The master of a Tokyo guild that buys Korean raid rights through a Seoul office invites you to lunch at a very expensive restaurant and makes you an offer before the soup: a place in Kawasemi, offices in three countries, 'and a future bigger than any one city'.",
	yes = { label = "Hear him out", log = "You didn't say yes. You didn't say no. He seemed to find that admirable, and paid.", gains = { money = 1, charisma = 1 } },
	no = { label = "Decline before the soup", log = "'Consider it,' he said, and ordered for both of you anyway." },
}))

-- ── the United States ───────────────────────────────────────────────────────
add(M({ npc = "npc_frank_odell", kind = "mentor", bond = 30, weight = 5,
	when = { minAge = 14, district = "us_west", minYear = 2 },
	title = "The Porch",
	text = "An old Tanker sits on his porch every evening in a suburb in the hills, with a fishing magazine and a glass of iced tea. When the dragon came to the coast, years ago, he was on the road out, standing in front of buses. He doesn't watch the anniversary specials. He'll tell you about the buses, if you ask.",
	yes = { label = "Ask", log = "He told you about two days of buses, and the people in them, and not a word about the thing in the sky. You sat with him till the street lights came on.", gains = { willpower = 1 } },
	no = { label = "Wave as you pass", log = "He raised his glass. 'Evening,' he said, like he meant it." },
}))
add(M({ npc = "npc_marisol_vega", kind = "friend", bond = 30, story = true, weight = 5,
	when = { minAge = 16, district = "us_west", minYear = 3 },
	title = "The Airfield",
	text = "A tiny airfield on the coast, a crop-duster with a Pacific Salvage logo, and a Ranger in a flight jacket offering anyone brave enough a ride. 'I map Gates from the air,' she says. 'Want to see one from five thousand feet?'",
	yes = { label = "Go up", log = "The coast from the air, and a blue shimmer on the sea a mile out, which she circled on a map without taking her eyes off the horizon.", gains = { sanity = 2 } },
	no = { label = "Stay on the ground", log = "She waved from the cockpit. You watched the plane until it was a dot." },
}))
add(M({ id = "nm_marisol_vega_x", npc = "npc_marisol_vega", kind = "friend", bond = 28, story = true, weight = 3,
	when = { minAge = 18, flags = { "licensed", "class_ranger" }, minYear = 5 },
	title = "A Ranger's Exchange",
	text = "A Ranger exchange to Los Angeles, and your host is an A-rank who maps the coast's Gates from a small plane. She takes one look at you and says, 'You've got the eyes for it. Want to fly?'",
	yes = { label = "Fly", log = "Five thousand feet over the Pacific. She taught you to see mana like heat haze on the water. You saw it. She whooped.", gains = { agility = 1, intelligence = 1 } },
	no = { label = "Stick to the ground programme", log = "She shrugged. 'Your loss. The view's incredible.'" },
}))
add(M({ npc = "npc_dante_morales", id = "nm_dante_morales_x", kind = "acquaintance", bond = 20, weight = 2,
	when = { minAge = 18, form = HUNTERS, flags = LIC, district = KOREA, minYear = 6 },
	title = "A Visitor from California",
	text = "A cheerful American B-rank in sunglasses is trying to talk his way onto a Korean public raid without a Korean registration. The Association officer is unmoved. He turns to you. 'Do you guys do private work here?'",
	yes = { label = "Explain how it works here", log = "He listened, laughed, and gave you a card that just said DANTE. 'If you're ever in LA,' he said.", gains = { charisma = 1 } },
	no = { label = "Leave him to the officer", log = "He left. The officer said that happens every month." },
}))
add(M({ npc = "npc_tobias_greene", kind = "friend", bond = 30, story = true, weight = 5,
	when = { minAge = 14, district = "new_york", minYear = 2 },
	title = "The Transit Worker",
	text = "A stalled subway train, and a big man in a Hudson Line jacket walking the carriage calmly, telling everyone there's a Gate in the tunnel ahead, it's being held, and they'll walk back to the last station in single file. Nobody panics. It's the way he says it.",
	yes = { label = "Help him walk the line", log = "You kept the back of the line together. At the platform he shook your hand and said, 'You'd make a good transit worker.' From him, a compliment.", gains = { charisma = 1 } },
	no = { label = "Walk with the others", log = "Everyone got out. He was the last off the tracks." },
}))
add(M({ npc = "npc_nadia_haddad", kind = "acquaintance", bond = 24, story = true, weight = 5,
	when = { minAge = 18, district = "new_york", minYear = 4 },
	title = "A Graph on a Napkin",
	text = "In a diner near the Hunter Bureau's offices, a woman is drawing a graph on a napkin for nobody: years along the bottom, and a line going slowly up. She sees you looking. 'Gates,' she says. 'Average size. Every country. Don't tell anyone.'",
	yes = { label = "Ask her what it means", log = "'More,' she said. 'I don't know more of what.' She gave you the napkin. You still have it.", gains = { intelligence = 1 } },
	no = { label = "Say you won't tell", log = "'Thanks,' she said, and drew another." },
}))
add(M({ id = "nm_nadia_haddad_x", npc = "npc_nadia_haddad", kind = "acquaintance", bond = 22, story = true, weight = 3,
	when = { minAge = 20, district = KOREA, minYear = 5, min = { intelligence = 30 } },
	title = "A Bureau Analyst in Seoul",
	text = "A Hunter Bureau analyst is in Seoul for a week to look at Korea's Gate records, and has been sent to you because you 'know the local data'. You don't, really. She doesn't mind. She has a graph to show you.",
	yes = { label = "Look at the graph", log = "It was going up, slowly, everywhere. She watched your face as you understood it. 'Yes,' she said. 'That.'", gains = { intelligence = 1 } },
	no = { label = "Say you're the wrong person", log = "'Nobody's the right person for this,' she said, and showed you anyway." },
}))
add(M({ npc = "npc_dwayne_carter", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 13, district = "new_york", minYear = 3 },
	title = "Wrap Your Hands",
	text = "A boxing gym in Brooklyn with a sign over the door: HUNTERS AND NOT, EVERYBODY LEARNS TO BLOCK. The C-rank who runs it takes one look at you and throws you a roll of hand wraps. 'Wrap your hands,' he says. 'Then we talk.'",
	yes = { label = "Wrap your hands", log = "An hour of blocking. You were terrible. He said everybody's terrible the first time, and the ones who come back aren't.", gains = { strength = 1, agility = 1 } },
	no = { label = "Throw the wraps back", log = "He caught them, grinning. 'Next week, then,' he said." },
}))

-- ── China and India ─────────────────────────────────────────────────────────
add(M({ npc = "npc_lifen_guo", kind = "acquaintance", bond = 20, weight = 3,
	when = { minAge = 20, form = HIGH, flags = LIC, minYear = 5 },
	title = "The Joint Raid",
	text = "A joint raid with a state team from Beijing. Their A-rank fighter says almost nothing in the briefing and fights like a textbook in the Gate: every movement exactly where it should be. In the boss room she covers your blind side twice without being asked.",
	yes = { label = "Thank her after", log = "'You held your side,' she said. 'Good.' She gave you a brush-written card with her name on it, which you're told is not done lightly.", gains = { strength = 1 } },
	no = { label = "Nod", log = "She nodded back, exactly as much." },
}))
add(M({ npc = "npc_wei_zhao", kind = "acquaintance", bond = 24, story = true, weight = 4,
	when = { minAge = 18, district = SEOUL, minYear = 4, min = { intelligence = 30 } },
	title = "An Empty Seminar",
	text = "A university seminar on mana crystals, advertised for forty people, and you're the only one in the room. The physicist from Beijing looks at the empty chairs, at you, and straightens her notes. 'Then this is for you,' she says.",
	yes = { label = "Stay for the whole thing", log = "Ninety minutes on how a crystal core holds its charge. You understood a third. She was so happy you asked questions that she bought you dinner.", gains = { intelligence = 2 } },
	no = { label = "Slip out at the break", log = "She gave the second half to the empty chairs. You heard her through the door." },
}))
add(M({ id = "nm_wei_zhao_x", npc = "npc_wei_zhao", kind = "acquaintance", bond = 22, story = true, weight = 4,
	when = { minAge = 18, district = "beijing", minYear = 4, min = { intelligence = 30 } },
	title = "The Physics Department",
	text = "The physics department where the first crystals were analysed switched fields overnight, they say. One of its researchers, about to leave for Seoul, is giving a farewell seminar to an audience of you and a cleaner.",
	yes = { label = "Ask a question", log = "She answered it for an hour. 'I'll be in Seoul,' she said. 'Write to me. Ask more questions.'", gains = { intelligence = 2 } },
	no = { label = "Clap politely", log = "She bowed to both of you, and the cleaner clapped too." },
}))
add(M({ npc = "npc_meiling_tang", kind = "acquaintance", bond = 20, weight = 3,
	when = { minAge = 22, minYear = 4, min = { money = 40 } },
	title = "A Trader's Card",
	text = "At an expensive business dinner you didn't want to go to, a crystal trader with offices in three countries works the room like a conductor. She ends up at your elbow. 'You look like you know someone who knows a Gate,' she says. 'Everyone does. Card?'",
	yes = { label = "Take the card", log = "It just said TANG, and three cities. She was very charming and you're fairly sure she was assessing your net worth to the won.", gains = { charisma = 1 } },
	no = { label = "Say you don't do crystals", log = "'Everybody does crystals,' she said, pleasantly. 'They just don't know it yet.'" },
}))
add(M({ npc = "npc_priya_nair", kind = "friend", bond = 32, story = true, weight = 6,
	when = { minAge = 14, district = "mumbai", minYear = 2 },
	title = "The Free Ward",
	text = "A free ward in Dadar with a hand-painted sign and a queue down the street in the rain. The A-rank Healer who runs it is working through the queue herself, one patient at a time, and stops when she sees you soaked through. 'Come in out of the rain,' she says. 'Chai first.'",
	yes = { label = "Come in, and help with the queue", log = "You handed out chai for three hours. She healed seventy people. Afterwards she said, 'Come back. We always need hands.'", gains = { charisma = 1, sanity = 2 } },
	no = { label = "Take the chai and go", log = "She pressed a second cup on you. 'For the road.'" },
}))
add(M({ id = "nm_priya_nair_x", npc = "npc_priya_nair", kind = "friend", bond = 30, story = true, weight = 3,
	when = { minAge = 18, flags = { "licensed", "class_healer" }, minYear = 4 },
	title = "An Exchange to Mumbai",
	text = "A Healers' exchange to Mumbai, in the monsoon. Your host runs a free ward through the rains and puts you to work in the first hour, which is the best welcome you've ever had.",
	yes = { label = "Work the ward with her", log = "Two weeks of rain and patients. You learned more than in a year at home. She hugged you at the airport.", gains = { intelligence = 1, willpower = 1 } },
	no = { label = "Stick to the official programme", log = "The official programme was lectures. You heard her ward was where the work was." },
}))
add(M({ npc = "npc_rohan_mehta", kind = "friend", bond = 30, weight = 4,
	when = { minAge = 14, district = "mumbai", minYear = 3 },
	title = "Over the Roofs",
	text = "The traffic in Dadar won't let a single ambulance move, and a Monsoon Guild scout is going to the Gate the only way he can: over the roofs, from water tank to water tank, at a run. He lands on your roof, grins, and is gone again before you've said anything.",
	yes = { label = "Shout which way it is", log = "He shouted thanks over his shoulder. That evening he came back by the stairs to say it properly, and stayed for cricket.", gains = { agility = 1 } },
	no = { label = "Watch him go", log = "He was three roofs away before you'd breathed." },
}))
add(M({ npc = "npc_kavya_reddy", kind = "acquaintance", bond = 26, weight = 4,
	when = { minAge = 18, district = "mumbai", minYear = 3 },
	title = "The Eastern Wards",
	text = "A public meeting in a community hall, and a Mumbai Association officer is telling a room full of guild representatives that from next month nobody bids on a Gate in Bandra unless they bid on one in the eastern wards too. The guilds are furious. The residents are cheering.",
	yes = { label = "Stand up and say you'll help", log = "She found you afterwards and wrote your name on a list. 'I need people who say yes,' she said.", gains = { charisma = 1 } },
	no = { label = "Cheer with the residents", log = "The policy passed. The guilds bid on the eastern wards. It was the first time anyone had." },
}))
add(M({ npc = "npc_vikram_rao", kind = "friend", bond = 28, weight = 4,
	when = { minAge = 14, district = "mumbai", minYear = 3 },
	title = "Mind the Platform",
	text = "A Gate opens beside the suburban line at Andheri, and a railway Tanker is standing on the tracks with his shield up while the station staff clear seven thousand people off the platforms. He shouts 'Mind the platform edge!' over his shoulder, at a monster's height.",
	yes = { label = "Help clear the platform", log = "You kept one staircase moving for twenty minutes. Afterwards he bought you tea from the station stall and said his father was a porter on this same line.", gains = { charisma = 1 } },
	no = { label = "Get clear", log = "You got clear. He held the line till the Monsoon Guild came." },
}))
add(M({ npc = "npc_meera_iyer", kind = "acquaintance", bond = 24, weight = 4,
	when = { minAge = 14, flags = { "awakened" }, minYear = 3 },
	title = "Nine Questions",
	text = "A survey form in your post from a statistician in Mumbai studying awakening: nine questions. Where were you? What were you doing? What did it feel like? At the bottom, a handwritten note: 'Thank you. Nobody ever writes back. Please write back.'",
	yes = { label = "Write back, properly", log = "You filled in all nine and added a page. She wrote back by hand: 'You're row nine million, four hundred thousand and six, and my favourite.'", gains = { intelligence = 1 } },
	no = { label = "Bin it", log = "Another came the next year. 'Please write back,' it said again." },
}))

-- ── the day after (the incident flags: see the note at the top) ─────────────
add(M({ npc = "npc_eunseo_ok", kind = "friend", bond = 32, weight = 8,
	when = { minAge = 14, flags = { "hw_was_break" } },
	title = "The Ambulance",
	text = "After the break, at the ambulance on the corner, a paramedic with a Healer's glow in her hands is checking everyone who comes past, cheerfully, very fast. She looks at you, says 'You're fine, mostly,' closes a cut you hadn't noticed, and moves on to the next person.",
	yes = { label = "Thank her, and wait to say it properly", log = "When the queue was done she sat on the ambulance step and shared a packet of fire noodles with you. 'I'm the cheat code,' she said, and laughed at herself.", gains = { vitality = 2 } },
	no = { label = "Go home", log = "She waved you off, already healing the next person." },
}))
add(M({ npc = "npc_gyumin_in", kind = "acquaintance", bond = 28, weight = 8,
	when = { minAge = 14, flags = { "hw_was_city" } },
	title = "Bori",
	text = "After the Gate in the street, the fire service's Gate-response unit checks the buildings, and their dog, a scruffy rescue called Bori, finds a man trapped under a shop's collapsed shutter in two minutes flat. The firefighter holding her lead is beaming. 'Best on the unit,' he says. 'Want to say hello?'",
	yes = { label = "Say hello to Bori", log = "She licked your hand and then sat on your foot. He told you about every rescue she's made. There are a lot.", gains = { sanity = 3 } },
	no = { label = "Let them work", log = "Bori found two more people that evening. Everyone got home." },
}))
add(M({ npc = "npc_jongsu_tak", kind = "acquaintance", bond = 30, weight = 8,
	when = { minAge = 16, district = "busan", flags = { "hw_was_break" } },
	title = "The Meter's Off",
	text = "After the break, a taxi pulls up beside you at the cordon and the driver leans across and opens the door. 'Hop in,' he says. 'Meter's off. Anyone who was in that gets home free.'",
	yes = { label = "Get in", log = "He drove you home the long way, past the sea, and talked about baseball the whole way. He wouldn't take a won.", gains = { sanity = 3 } },
	no = { label = "Say you'll walk", log = "'Suit yourself,' he said kindly, and picked up the next person." },
}))

return out
