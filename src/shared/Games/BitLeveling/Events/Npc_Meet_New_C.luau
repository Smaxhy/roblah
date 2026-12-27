--[[
	MEETING THEM: THE NEW PEOPLE, C (ORIGINAL GAME CONTENT). Meeting cards for the Hunters of
	RosterNew_C.luau, from Korea and from abroad. Most can be met by anyone, at the tape, in a
	queue, on a roof; two rivals pick a life that is a Hunter's. Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local M = K.simple
local HUNTERS = K.HUNTERS
local LIC = { "licensed" }

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── Korea ────────────────────────────────────────────────────────────────────
add(M({ npc = "npc_ryeowon_seo", kind = "friend", bond = 26, story = true, weight = 6,
	when = { minAge = 14, minYear = 2 },
	title = "One, Two, Three, Four",
	text = "A raid party comes out of a Gate, and the tanker at the back counts them aloud. 'One, two, three, four.' She stops. Counts again. 'Four.' Her face changes. Then a fifth strolls out, doing up his boot. She says nothing. She just stands very close to him all the way to the van.",
	yes = { label = "Tell her you counted five, too", log = "'You counted?' She looked at you as if you'd spoken her language. 'Nobody counts.' She took your number. For the count, she said.", gains = { intelligence = 1 } },
	no = { label = "Stay out of the way", log = "She counted them again at the van. Five." },
}))
add(M({ npc = "npc_muyeol_cheon", kind = "rival", bond = 20, story = true, weight = 6,
	when = { minAge = 16, minYear = 2 },
	title = "Fourth on the Board",
	text = "The Ironvale Guild posts its clear counts in the window, by name. A man stands in the rain, reading it. He's fourth. He's been looking at the name in third for some time. 'He trains at six,' he says, to you or to the glass. 'So I train at four. He hasn't even noticed.'",
	yes = { label = "Ask what happens when he's first", log = "'Then I rest.' He heard himself say it. 'People say it doesn't work like that. People who say that are usually seventh.' But he'd stopped looking at the board.", gains = { willpower = 1 } },
	no = { label = "Leave him to the board", log = "He was still there when the rain stopped." },
}))
add(M({ npc = "npc_danbi_yang", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 12, minYear = 2 },
	title = "What Did I Say?",
	text = "A young healer on a folding chair by the Gate is mending the walking wounded and telling each one off. 'You picked it. I can SEE you picked it. What did I say on Tuesday?' The patient is a C-rank twice her size. He says sorry. She points at you. 'Next. Hands.'",
	yes = { label = "Show her your hands", log = "'Hm. You bite your nails. Stop that.' She mended a graze you'd forgotten, and told you to drink water as if it were an order.", gains = { vitality = 2 } },
	no = { label = "Say you're not hurt", log = "'Everybody's a bit hurt. Come back when you've noticed.'" },
}))
add(M({ npc = "npc_hwi_seong", kind = "friend", bond = 28, story = true, weight = 6,
	when = { minAge = 14, minYear = 2 },
	title = "Was I Humming?",
	text = "In the queue at the noodle bar, the man behind you is humming a washing-powder jingle. He's in black from head to toe, with soft boots and an assassin's licence on his belt. He stops. 'Was I humming? I was humming. Sorry. That's... a bit of a problem, in my job.'",
	yes = { label = "Guess the tune", log = "'YES! Nobody gets that one!' He bought your noodles and hummed three more. You got two. His team calls it the worst stealth in the country.", gains = { sanity = 2 } },
	no = { label = "Say you didn't notice", log = "'Really?' He looked so hopeful. Then he started again, and you both knew." },
}))
add(M({ npc = "npc_jooah_pyo", kind = "friend", bond = 26, story = true, weight = 6,
	when = { minAge = 14, minYear = 2 },
	title = "Forty-One for Forty-One",
	text = "At the Association range, a girl with a second-hand bow has aimed at one target for ten minutes. She hasn't loosed. 'Never missed,' says the range master. 'Forty-one arrows, forty-one hits. In two years.' She lowers the bow. 'Too windy.' It's indoors.",
	yes = { label = "Ask what she's waiting for", log = "'To be sure.' 'Are you ever?' She thought. 'Forty-one times.' Then she laughed, which seemed to surprise her, and loosed. Forty-two.", gains = { willpower = 1 } },
	no = { label = "Let her aim", log = "She was still aiming when the range shut. Still never missed." },
}))
add(M({ npc = "npc_seungjae_ok", kind = "mentor", bond = 28, story = true, weight = 6, minNpcAge = 33,
	when = { minAge = 14, minYear = 2 },
	title = "Above the Laundry",
	text = "A sign on a laundry door: MAGIC FOR E-RANKS AND THE CURIOUS. TUES & THURS. FREE. BRING A PENCIL. Upstairs, an A-rank mage is drawing a boss room on a blackboard. 'Nine tenths of magic is where you stand. So. Where do we stand?' He points the chalk at you.",
	yes = { label = "Guess", log = "Wrong. 'Good! Now we know one place not to stand.' He drew an X. You stayed for the whole class. So did a man who'd only come in for his shirts.", gains = { intelligence = 2 } },
	no = { label = "Say you're only here for washing", log = "'Then sit at the back and learn something while it dries.' You did." },
}))
add(M({ npc = "npc_yeoreum_ha", kind = "rival", bond = 20, story = true, weight = 7,
	when = { minAge = 16, minYear = 2, form = HUNTERS, flags = LIC },
	title = "One Point",
	text = "A stranger stops you outside the Association, holding a laminated slip. A test result. 'Same hall as you. Same day. I got one point more.' She taps it. 'I've checked what you've done since. I've done one better each time. I thought you ought to know.'",
	yes = { label = "Ask what her goal is", log = "'You, plus one.' Like the answer to a sum. 'Don't stop. I'm not saying that to be nice.' You've a rival. You didn't get a vote.", gains = { willpower = 1, strength = 1 } },
	no = { label = "Say you weren't keeping score", log = "'I know,' she said. 'I kept it for both of us.'" },
}))
add(M({ npc = "npc_gangto_seok", kind = "friend", bond = 24, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "Eleven",
	text = "At a harbour grill, a big man with docker's hands eats by himself. People keep stopping at his table: a woman with a pram, an old man, a boy. Each says thank you. He nods at his fish. 'Eleven,' says the cook, low. 'Carried eleven out of Gates on his back. Don't mention the medal.'",
	yes = { label = "Sit down and talk about fishing", log = "An hour on lures. Not one word about Gates. When you got up he said, 'Sunday. The breakwater. Bring a flask.'", gains = { sanity = 2 } },
	no = { label = "Mention the medal", log = "'It's in a drawer. With the fishing weights. About as useful.' But he pushed out a chair." },
}))
add(M({ npc = "npc_jaemin_do", kind = "friend", bond = 28, story = true, weight = 6, minNpcAge = 18, maxNpcAge = 24,
	when = { minAge = 14, minYear = 2, maxYear = 7 },
	title = "Ten Thousand Extra",
	text = "The job board at the Association has one Gate nobody's signed for: a wet one, at night. A boy barely old enough for a licence writes his name under it. 'Pays ten thousand extra,' he says. There's a school fees letter folded in his pocket. He isn't hiding it very well.",
	yes = { label = "Ask who the fees are for", log = "'My sister. She's eleven. She's the clever one.' He showed you her report card the way most people show their own. 'She thinks I work at a warehouse.'", gains = { sanity = 1, charisma = 1 } },
	no = { label = "Tell him wet Gates are bad news", log = "'So's four million a year,' he said, and went to draw his kit." },
}))
add(M({ npc = "npc_hyeri_gwak", kind = "friend", bond = 28, story = true, weight = 6,
	when = { minAge = 10, minYear = 2 },
	title = "The Ones Left Tied Up",
	text = "The all-clear's just gone, and a woman with a bow on her back is walking into the break zone with a pocket full of dog biscuits. 'People run. Some don't untie the dog.' From an empty yard comes a small, hopeful bark. 'There. Hold the lead.'",
	yes = { label = "Hold the lead", log = "A terrier called nothing yet. He shook all the way to her van, then fell asleep on your foot. Thirty-one kennels behind a tyre shop. Now thirty-two.", gains = { sanity = 2 } },
	no = { label = "Say the zone's not safe yet", log = "'It's clear. He doesn't know that.' She went in. She came out with a terrier under her arm." },
}))
add(M({ npc = "npc_chanyoung_oh", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 12, minYear = 2 },
	title = "Half Past Three",
	text = "Ten past three, and a mage in full raid kit is running down the pavement, staff under his arm. He stops at the school gate, gets his breath, and takes three lunch boxes out of his robe. 'Made it. Walked out of a boss room. They were cross. Bell's in two minutes.'",
	yes = { label = "Ask how the raid's doing without him", log = "'They'll manage. What do you call a goblin with no... here they come.' Three children hit him at speed. Nobody at the gate even looked at the robe.", gains = { sanity = 2 } },
	no = { label = "Wish him luck", log = "The bell went. From down the street: 'DAD, you're all DUSTY.'" },
}))
add(M({ npc = "npc_goeun_byeon", kind = "rival", bond = 22, story = true, weight = 7,
	when = { minAge = 16, minYear = 2, form = HUNTERS, flags = LIC },
	title = "We Meet Again",
	text = "A note under your door: WE MEET AGAIN. You've never met. Next day a figure drops off a wall in front of you, lands badly, and strikes a pose. 'So! My rival!' She's D-rank. She has a speech. Halfway through she loses her place and gets a card out of her pocket.",
	yes = { label = "Hear the whole speech", log = "Three parts, and a threat about Tuesday. You clapped. 'Rivals don't CLAP,' she said, delighted, and did the leaving pose twice.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Ask who she is", log = "'Your RIVAL. It was in the note. Is your letterbox broken?' She left another note, to be sure." },
}))
add(M({ npc = "npc_seonho_guk", kind = "acquaintance", bond = 20, story = true, weight = 6,
	when = { minAge = 16, minYear = 3 },
	title = "The Man on the Poster",
	text = "A poster on the guild hall: an A-rank tanker, shield up, looking keen. On the bench under it sits the same man with a carrier bag of tomato plants, looking at nothing. His phone buzzes. He looks at it for a long time. Then he picks up the plants and goes.",
	yes = { label = "Carry a plant for him", log = "Three streets, not a word. At the corner he said, 'Cherry tomatoes. They don't ask how I'm doing.' It was, you worked out later, a joke.", gains = { willpower = 1 } },
	no = { label = "Watch him go", log = "The poster stayed. It looked keener than ever." },
}))

-- ── from abroad ──────────────────────────────────────────────────────────────
add(M({ npc = "npc_ilya_morozov", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "A Coast with No Chart",
	text = "A big, pale man sits on the kerb outside a cleared Gate, drawing its inside: tunnels, turns, a cross where something was. 'Navigator. Ships, before. A Gate is a coast with no chart.' He holds up the page. 'You were watching the door. How many came out the left side?'",
	yes = { label = "Tell him what you saw", log = "He marked it. 'Good eyes.' His tea was so strong the spoon stood up. 'This is me being warm,' he said. 'I'm from Vladivostok.'", gains = { intelligence = 1 } },
	no = { label = "Say you weren't counting", log = "'Nobody counts,' he said, and drew a question mark, neatly." },
}))
add(M({ npc = "npc_amara_diallo", kind = "friend", bond = 28, story = true, weight = 6,
	when = { minAge = 12, minYear = 2 },
	title = "Platform Six, Midnight",
	text = "Midnight on the subway platform, and there's a queue that isn't for a train. At the front, a healer with her guild jacket inside out is mending a porter's wrist for nothing. 'My contract says my healing belongs to the guild. Even at midnight. I read it. I disagree.'",
	yes = { label = "Hold the lamp for her", log = "Two hours. Forty people. The last one paid in oranges. 'In Dakar,' she said, peeling one, 'nobody paid my aunt, and we never went hungry.'", gains = { sanity = 1, willpower = 1 } },
	no = { label = "Keep watch for guild lawyers", log = "None came. She nodded at you as the last train pulled in. Lookouts count." },
}))
add(M({ npc = "npc_lucas_ferreira", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 10, minYear = 2 },
	title = "And He's Past Two!",
	text = "From inside the cordon comes a voice like a football radio. 'Ferreira takes it on the left! He's past one! He's past TWO! Oh, what a tackle from the goblin!' A fighter is calling his own fight, out loud, while he has it. His team look tired. The crowd at the tape loves it.",
	yes = { label = "Cheer", log = "'And the crowd goes WILD!' He bowed to you, sword in hand. Afterwards he asked if you'd filmed it. Nobody ever films it.", gains = { sanity = 2 } },
	no = { label = "Ask his team if he always does this", log = "'Always,' said the healer. 'If he goes quiet, worry.'" },
}))
add(M({ npc = "npc_asha_kapoor", kind = "acquaintance", bond = 24, weight = 6,
	when = { minAge = 14, minYear = 2 },
	title = "Hold This Thermometer",
	text = "A mage stands in a marked-off car park with forty notebooks and a tape measure. 'You. Hold this thermometer. Fourteen metres from me. No, fourteen.' She throws fire. It lands on a chalk cross. 'Reading?' She writes it down. 'Magic has rules. Nobody's written them. Yet.'",
	yes = { label = "Hold it for the next ten", log = "Ten spells, ten readings, one singed sleeve. 'That's a data point,' she said about the sleeve. Your name went in the notebook under HELPERS, RELIABLE.", gains = { intelligence = 2 } },
	no = { label = "Stand a bit further off", log = "'Fifteen metres. Fine. I'll adjust.' It still landed on the cross." },
}))
add(M({ npc = "npc_declan_reilly", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 12, minYear = 2 },
	title = "Ah Now",
	text = "'Ah now. There's no call for that.' At the mouth of the Gate, a tanker holds a door-sized shield against something that keeps hitting it, and talks to it, kindly, the whole time. 'You've had a long day. We all have.' He sees you at the tape. 'How are ye!'",
	yes = { label = "Say hello back", log = "'Grand!' The thing hit the shield. 'Mind your manners, I'm talking.' Afterwards he poured you tea, and told a story with no end. You liked it anyway.", gains = { sanity = 2 } },
	no = { label = "Let him get on with it", log = "'Safe home!' he called after you, between thumps." },
}))
add(M({ npc = "npc_sienna_walsh", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "It Goes for the Lamp",
	text = "A ranger lies flat on a van roof by the Gate with a camera, not a bow. 'Shh. Look at that.' Something small has come out and is nosing at a dropped torch. 'They go for the lamp first. Nobody knows why. Nobody's looked.' Four photos. 'Sorry, mate,' she tells it, and picks up the bow.",
	yes = { label = "Ask to see the photos", log = "Four hundred, with notes. Which ones freeze in light. Which ones hate rain. 'It's saved two teams. They still call it my hobby.'", gains = { intelligence = 1 } },
	no = { label = "Keep well back", log = "'Smart,' she said, not looking round. 'It's seen you, though.'" },
}))
add(M({ npc = "npc_souta_iwai", kind = "friend", bond = 26, weight = 6,
	when = { minAge = 12, minYear = 3 },
	title = "Kingfisher Squad",
	text = "In the comic shop, a man in a cap watches people buy 'Kingfisher Squad', volume eight, with his whole face. You pick one up. 'Is it good?' he says, too fast. You say the stern vice-leader's the best thing in it. He goes pink. A sketch of the very next page is sticking out of his bag.",
	yes = { label = "Pretend you saw nothing", log = "'Thank you,' he whispered. He signed your copy with a name that isn't on the cover, then went white. You promised. He drew a small kingfisher to seal it.", gains = { sanity = 1, intelligence = 1 } },
	no = { label = "Ask him how it ends", log = "'I don't KNOW. That's the whole problem.' Then, quickly: 'I mean, how would I know.'" },
}))
add(M({ npc = "npc_xiaoyu_lin", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 8, minYear = 2 },
	title = "Were You Brave?",
	text = "The healers' tent after a break. An A-rank the size of a wardrobe sits very still while a small, quiet healer mends his arm. 'There. Were you brave?' He nods. She puts a star sticker on his chest plate. He looks at it as if it's a medal. 'Next,' she says. It's you.",
	yes = { label = "Be brave", log = "It stung. You didn't say so. Your sticker is a smiling tooth. An officer with a cut finger tried to jump the queue; he got his sticker and was sent to the back.", gains = { vitality = 2, sanity = 1 } },
	no = { label = "Say you don't need a sticker", log = "'Everyone gets one,' she said. It's a rabbit. It's still on your coat." },
}))
add(M({ npc = "npc_jiahao_peng", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "Eleven Fen a Swing",
	text = "A fighter comes out of the Gate, sits on the kerb, and gets out a calculator. 'Sword upkeep, eleven fen a swing. Potion, four hundred yuan. Crystals...' He counts them. He sighs. 'A loss. Again.' He looks up. 'Do you know what this raid cost per goblin? Would you like to?'",
	yes = { label = "Say you'd like to", log = "He told you, to two decimal places. Then he showed you how the guild could break even with cheaper lamps. It was, annoyingly, quite interesting.", gains = { intelligence = 2 } },
	no = { label = "Say you'd rather not", log = "'Nobody would,' he said. 'That's why we lose money.'" },
}))
add(M({ npc = "npc_nour_farouk", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "Doors That Shouldn't Open",
	text = "The library's oldest room. A mage with scorched sleeves is copying from a book the size of a paving stone. 'Every people on Earth has a story about a door that shouldn't open. I'm reading all of them. Look at this picture. Go on. What does that look like to you?'",
	yes = { label = "Say what it looks like", log = "A Gate. Or a well. Or a smudge. She wrote 'Gate (witness agrees)'. You're not sure you did. She shared her coffee, which isn't allowed in there.", gains = { intelligence = 1 } },
	no = { label = "Say it's a smudge", log = "'It might be,' she said. 'That's what keeps me up.'" },
}))
add(M({ npc = "npc_inti_quispe", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 10, minYear = 2 },
	title = "Never Lost",
	text = "A raid party comes out of a Gate an hour early, in a neat line behind a small, cheerful ranger. 'Out is that way. It's always that way.' Then he walks into the car park and stops. He turns round twice. 'Excuse me,' he says to you. 'Where is level B?'",
	yes = { label = "Walk him to level B", log = "'Six years guiding in the mountains. Never lost anyone. One lost a hat. I found the hat.' He drew you a map of your way home. You hadn't asked. It was right.", gains = { sanity = 2 } },
	no = { label = "Tell him this is level B", log = "'Ah.' He looked at the sign over his head. 'Too many signs,' he said, sadly." },
}))
add(M({ npc = "npc_freya_lindqvist", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 16, minYear = 2 },
	title = "That Plan Is Bad",
	text = "A joint raid briefing, with a public gallery. The plan goes up on the screen. Thirty Hunters nod. One stands. 'That plan is bad,' she says, with a Swedish edge. 'The left side is open.' Silence. She sits. On the way out, three people thank her, one at a time, where nobody can see.",
	yes = { label = "Thank her where people can see", log = "'Good. You said it out loud.' She shook your hand hard. 'Was I wrong about anything? Nobody tells me.' You thought of one thing. She wrote it down.", gains = { willpower = 1, charisma = 1 } },
	no = { label = "Keep quiet with the rest", log = "They changed the plan. Nobody said why." },
}))
add(M({ npc = "npc_tariq_aziz", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 16, minYear = 2 },
	title = "Five Stars",
	text = "You get into a cab with a headache like a nail. The driver has good music on, and asks about your day in the mirror. By the second set of lights the headache's gone. All of it. On the dashboard, under a parking ticket, is a healer's exam book, four hundred pages thick.",
	yes = { label = "Say nothing, and tip well", log = "'Meter's off. Feel better.' You never said you'd felt bad. He winked in the mirror. 'It's the music.'", gains = { vitality = 2, sanity = 1 } },
	no = { label = "Ask about the book", log = "'What book?' He slid the ticket over it. 'It's the music, my friend. Five stars, please.'" },
}))
add(M({ npc = "npc_maile_kahale", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 12, minYear = 2 },
	title = "Hut! Ho!",
	text = "From inside the Gate comes a shout, steady as a drum: 'Hut! HO! Hut! HO!' Six Hunters come out in step, like paddlers in one boat. The tanker calling the stroke sees you at the tape. 'You eaten? We cook after. Nobody leaves till the pot's empty.'",
	yes = { label = "Stay for the pot", log = "Rice, fish, and something with pineapple that started an argument. You washed up in time with five strangers. 'See?' she said. 'You're in the canoe now.'", gains = { sanity = 2, vitality = 1 } },
	no = { label = "Say you've eaten", log = "She gave you a box to take. 'Then eat again later. In time.'" },
}))
add(M({ npc = "npc_bayar_dorj", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 14, minYear = 2 },
	title = "Counting Sheep",
	text = "On the roof of the guild hostel, a ranger lies on his back looking for stars. The city gives him four. 'Two sheep,' he says, when you ask about today's raid. 'That's what it paid. I need three hundred. I've a hundred and ten.' He points up. 'At home, that would be a sky.'",
	yes = { label = "Lie down and look", log = "Neither of you spoke for an hour. He found a fifth star and pointed, as if handing you something. 'You are quiet,' he said. 'Good.'", gains = { sanity = 2 } },
	no = { label = "Ask what a sheep costs", log = "He told you, to the coin. 'Dear, now. Everyone wants to go home.'" },
}))
add(M({ npc = "npc_anh_vu", kind = "friend", bond = 28, weight = 6,
	when = { minAge = 10, minYear = 2 },
	title = "Need a Light?",
	text = "Power cut. The whole street's dark. Then one small flame, the size of a thumb, comes bobbing along over a student's open hand. 'Need a light? Ha. I say it first now.' It's her only spell. It never gets bigger. Behind her, like ducklings, walk nine neighbours and a dog.",
	yes = { label = "Join the line", log = "She walked all of you home, door by door. 'It's not much,' she said at yours. It hadn't gone out once. You told her so. She went quiet, then grinned.", gains = { sanity = 2 } },
	no = { label = "Find your own way", log = "You walked into a bin. From up the street: 'Mind the bin!'" },
}))

return out
