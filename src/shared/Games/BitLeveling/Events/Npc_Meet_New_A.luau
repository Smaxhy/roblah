--[[
	MEETING THEM: THE NEW PEOPLE, A (ORIGINAL GAME CONTENT). Meeting cards for the children and
	classmates, the elders, and the neighbours and family friends of RosterNew_A.luau.

	Classmates are for the life's own school years and theirs (maxYear keeps a classmate a
	child). The other children can be met by anyone: the kid in the playground, the child from
	next door. No child here is ever in danger. People from abroad are met wherever a life is
	lived: at a market stall, a shelter, an airport. Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local M = K.simple

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── children and classmates ─────────────────────────────────────────────────
add(M({ npc = "npc_dodam_seong", kind = "friend", bond = 30, story = true, weight = 6, minNpcAge = 5, maxNpcAge = 11,
	when = { minAge = 6, maxYear = 12 },
	title = "Halt!",
	text = "A very small child stands at the playground gate behind a shield made from a fridge box. 'Halt! Password!' Behind the shield, the swings are empty and extremely well guarded.",
	yes = { label = "Say 'please'", log = "'Correct,' said the guard, amazed. You're deputy guard now, which means holding the shield while Dodam has a snack.", gains = { sanity = 2 } },
	no = { label = "Walk round the long way", log = "Behind you: 'HALT!' Somebody else didn't know the password." },
}))
add(M({ npc = "npc_haneul_pi", kind = "acquaintance", bond = 22, weight = 6, minNpcAge = 8, maxNpcAge = 14,
	when = { minAge = 8, maxYear = 12 },
	title = "Gate Insurance",
	text = "A child has set up a table outside your building. LEMONADE 500. GATE INSURANCE 1,000. 'If a Gate opens in your flat,' the child explains, 'you get a free lemonade.' There's a jar of coins. The jar is nearly full.",
	yes = { label = "Buy both", log = "You got a lemonade and a receipt in crayon. 'Good for a year,' said Haneul. 'No refunds.'", gains = { sanity = 2 } },
	no = { label = "Just the lemonade", log = "It was mostly water. 'Uninsured,' Haneul wrote in a notebook, next to your flat number." },
}))
add(M({ npc = "npc_saebyeok_nam", kind = "friend", bond = 30, story = true, weight = 7, minNpcAge = 7, maxNpcAge = 16, twin = false,
	when = { minAge = 7, maxAge = 16, maxYear = 11 },
	title = "The Back Row",
	text = "The girl in the back row draws all through maths. Today you see the page: a thing with too many legs, drawn so well it seems to breathe. It's the one from last night's news. 'I drew it on Monday,' she whispers. The news was Wednesday.",
	yes = { label = "Ask to see the rest", log = "She let you look at four pages, then shut the book. 'Don't tell,' she said. You didn't.", gains = { intelligence = 1 } },
	no = { label = "Pretend you didn't see", log = "She covered the page with her arm. You both did the maths." },
}))
add(M({ npc = "npc_taeyang_seok", kind = "friend", bond = 28, weight = 6, minNpcAge = 9, maxNpcAge = 17, twin = false,
	when = { minAge = 9, maxAge = 17, minYear = 3, maxYear = 11 },
	title = "On Purpose",
	text = "Measurement day at school. The boy ahead of you puts his hand on the device, gets nothing, and bows to the whole hall. 'Failed it on purpose,' he says at lunch. 'Too much paperwork.' Only you see him look at his hand afterwards. Twice.",
	yes = { label = "Laugh, then sit with him", log = "Eleven minutes of jokes. Then, very quietly, one true sentence. Then more jokes.", gains = { charisma = 1 } },
	no = { label = "Let him have his audience", log = "He had the whole table laughing. He looked at his hand once more." },
}))
add(M({ npc = "npc_nabi_ok", kind = "friend", bond = 24, story = true, weight = 6, minNpcAge = 8, maxNpcAge = 14, twin = false,
	when = { minAge = 10, maxYear = 10 },
	title = "The Notebook",
	text = "The child from next door sits on the stairs with a notebook. 'You came in at 7:42 yesterday. You had noodles. The man in 402 had a parcel he didn't want seen.' She looks up. 'I'm solving a case. I don't know which one yet.'",
	yes = { label = "Ask what else she's got", log = "Eleven pages. Most of it was who fed the cat. One page made you think. 'You can be a witness,' she said, and wrote your name down.", gains = { intelligence = 1 } },
	no = { label = "Tell her to be careful", log = "'That's what suspects say,' she said, and wrote it down." },
}))
add(M({ npc = "npc_gaon_jeong", kind = "acquaintance", bond = 24, weight = 6, minNpcAge = 5, maxNpcAge = 12,
	when = { minAge = 8, maxYear = 15 },
	title = "The Smallest Porter",
	text = "A little boy in work gloves up to his elbows is 'helping' the porters at the collection point. That means carrying one empty crate, very seriously. 'Porters get the snacks,' he tells you. He has clearly checked.",
	yes = { label = "Give him something to carry", log = "He carried your bag forty metres with both arms. A porter gave him a fish cake. He looked as if he'd been given a medal.", gains = { sanity = 2 } },
	no = { label = "Leave him to his crate", log = "He put the crate down exactly where it started. Job done." },
}))
add(M({ npc = "npc_sarang_bu", kind = "rival", bond = 20, story = true, weight = 7, minNpcAge = 8, maxNpcAge = 16, twin = false,
	when = { minAge = 8, maxAge = 16, maxYear = 9 },
	title = "Second in the Queue",
	text = "You get to the lunch queue first. A girl arrives one second later, out of breath, and looks at you as if you've taken something of hers. 'Tomorrow,' she says. Next day she's there before the bell. She has brought a stopwatch.",
	yes = { label = "Race her for it", log = "You ran. So did she. The dinner lady shouted at you both. It was the start of something that lasted years.", gains = { strength = 1 } },
	no = { label = "Let her go first", log = "'Don't LET me,' she said, furious, and went to the back of the queue." },
}))
add(M({ npc = "npc_iseul_gwak", kind = "friend", bond = 26, weight = 6, minNpcAge = 9, maxNpcAge = 20,
	when = { minAge = 10 },
	title = "The Flask",
	text = "A girl in a scarf too big for her stands at the cordon tape with a flask, counting the raid party out. 'Four. Five.' She stops. Then a sixth walks out, limping, and she breathes again. 'My brother,' she says. 'He likes it hot.'",
	yes = { label = "Wait with her next time", log = "A three-hour raid. She counted. You counted. Six came out. She let you drink from the lid of the flask.", gains = { willpower = 1 } },
	no = { label = "Leave her to her counting", log = "She was still there when you looked back, up on her toes, counting." },
}))
add(M({ npc = "npc_mio_tanabe", kind = "friend", bond = 30, weight = 6, minNpcAge = 10, maxNpcAge = 18, twin = false,
	when = { minAge = 10, maxAge = 18, maxYear = 12 },
	title = "Too Much Salt",
	text = "The exchange student from Osaka learned her Korean from cooking shows. So when she tries your lunch she says, with perfect grammar and great warmth, 'This has too much salt, and the rice is sad.' Then she gives you half of hers. Hers is better.",
	yes = { label = "Swap lunches", log = "It became a daily trade. She taught you 'delicious' in Osaka talk. You taught her the words cooking shows leave out.", gains = { charisma = 1 } },
	no = { label = "Stand up for your rice", log = "'It's still sad,' she said, kindly." },
}))
add(M({ npc = "npc_theo_marsh", kind = "friend", bond = 28, weight = 6, minNpcAge = 8, maxNpcAge = 17, twin = false,
	when = { minAge = 8, maxAge = 17, maxYear = 12 },
	title = "The New Kid",
	text = "The new boy stands at the edge of the football game with his hands in his pockets, not asking. He's been not asking for a week. Somebody says he's from London. The ball rolls his way. He stops it dead with one foot, then looks sorry.",
	yes = { label = "Pick him for your side", log = "He was the best player there, and said sorry each time he scored. Afterwards he asked, carefully, where a person could get a cup of tea.", gains = { strength = 1 } },
	no = { label = "Kick the ball back in", log = "He passed it back, perfectly, and put his hands in his pockets again." },
}))

-- ── elders ───────────────────────────────────────────────────────────────────
add(M({ npc = "npc_malsoon_bae", kind = "acquaintance", bond = 24, story = true, weight = 6,
	when = { minAge = 12, minYear = 1 },
	title = "The Clipboard",
	text = "A notice in the lift: GATE DRILL, SUNDAY, 7 A.M. NO EXCUSES. At 6:59 a grandmother with a clipboard and a whistle is on your landing. She ticks your name. 'Ninety seconds to the car park. Last time, 304 took four minutes. 304 has been spoken to.'",
	yes = { label = "Do it in eighty", log = "She wrote the time down and underlined it. 'You can carry the fourth-floor cat next time.' It was, you understood, a promotion.", gains = { strength = 1 } },
	no = { label = "Do it in your slippers", log = "Two minutes ten. She looked at the slippers for a long time. You've been spoken to." },
}))
add(M({ npc = "npc_chilbok_eom", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 10 },
	title = "You Want the 52",
	text = "You look at a bus map for one second. An old man appears at your elbow. 'Where to? Don't tell me. You want the 52. Not the 52-1! Get off at the bank that used to be a cinema.' You weren't lost. You are now going wherever he says.",
	yes = { label = "Take the 52", log = "It was four minutes quicker than your way. He was at the stop next day. 'Well?' You told him. He's been pleased ever since.", gains = { intelligence = 1 } },
	no = { label = "Say you know the way", log = "'They all say that,' he told the bus stop." },
}))
add(M({ npc = "npc_geumja_hwangbo", kind = "mentor", bond = 26, story = true, weight = 6,
	when = { minAge = 14, minYear = 1 },
	title = "You Rubbed It",
	text = "You take a coat to the dry-cleaner's with a stain on it from standing too near a Gate. The old woman at the counter holds it up to the light for a long time. 'You rubbed it,' she says. 'With a wet cloth. Didn't you.' It isn't a question.",
	yes = { label = "Own up", log = "'Honest, at least.' It came back spotless, with a note pinned on: NEVER RUB. BLOT. She'd underlined BLOT twice.", gains = { intelligence = 1 } },
	no = { label = "Say it was like that already", log = "It came back spotless. The note said: IT WAS NOT." },
}))
add(M({ npc = "npc_sunbok_maeng", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 10, minYear = 1 },
	title = "Red Pen",
	text = "An old man stands at the Association's notice board with a red pen, marking it. 'EVACUATE IMMEDIATLY. Two mistakes in two words, and one of them is shouting.' He adds an E. Then he sees you. 'You. Spell NECESSARY.'",
	yes = { label = "Spell it", log = "You got it right. He looked almost let down. Then he shook your hand, and named your old school from your handwriting.", gains = { intelligence = 1 } },
	no = { label = "Say it's only a notice", log = "'A notice is the one thing everybody reads,' he said, and moved a comma." },
}))
add(M({ npc = "npc_bongpal_je", kind = "acquaintance", bond = 24, weight = 6,
	when = { minAge = 12, minYear = 1 },
	title = "The Morning It Opened",
	text = "An old Jeju fisherman at the harbour stall tells every customer the same story: he was alone in his boat the morning a Gate first opened over his sea. 'Blue. No sound. The fish all went down at once.' People nod and move on. He's watching to see if you will.",
	yes = { label = "Ask what happened next", log = "He talked for an hour. Some of it couldn't be true. Some of it you later found in an Association report, word for word.", gains = { intelligence = 1, sanity = 1 } },
	no = { label = "Nod and move on", log = "'They all do,' he said to the fish." },
}))
add(M({ npc = "npc_hideo_arai", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 16, minYear = 1 },
	title = "What's Missing",
	text = "In the library, an old Japanese man in a neat grey suit is going through Gate reports with a ruler. 'Retired. Tokyo police. A report tells you two things: what happened, and what somebody left out.' He turns it round. 'Page four. What's missing?'",
	yes = { label = "Look properly", log = "It took ten minutes. The times didn't add up. He nodded once. 'Good. Most people read what is there.'", gains = { intelligence = 2 } },
	no = { label = "Say you've no idea", log = "'Honest,' he said. 'That's rarer than clever.'" },
}))
add(M({ npc = "npc_agnes_okafor", kind = "friend", bond = 28, story = true, weight = 6,
	when = { minAge = 10, minYear = 1 },
	title = "The Kettle",
	text = "Sirens, and a shelter full of people not looking at each other. Then a woman with a Lagos accent and an enormous kettle starts at one end. 'You. Tea. You. Tea. You're shaking, sit by me.' By the third row, strangers are talking. She gets to you.",
	yes = { label = "Take the tea, and a tray", log = "You carried cups for an hour. 'Nobody sits alone,' she said. 'That's the whole rule.' By the all-clear, half the room knew each other's names.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Take the tea", log = "It was strong and very sweet. Your hands stopped shaking." },
}))
add(M({ npc = "npc_walter_boone", kind = "acquaintance", bond = 20, weight = 5,
	when = { minAge = 16, minYear = 6 },
	title = "The Back Field",
	text = "At the Association's open day, an old American in a rancher's hat has flown in to ask every desk one thing: why do Gates keep opening in his back field? 'Twice a year. Same spot. I've fenced it. My dog won't go near.' Nobody has an answer for him.",
	yes = { label = "Find him the right office", log = "It took an hour and four corridors. The right office was one man with a kettle. Walter shook your hand as if testing a gate post.", gains = { charisma = 1 } },
	no = { label = "Wish him luck", log = "He tipped his hat. He was at the next desk when you left." },
}))
add(M({ npc = "npc_ruilan_fang", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 14 },
	title = "The Right Cup",
	text = "The old tea seller from Beijing doesn't ask what you'd like. She looks at you for a while, the way a doctor might, then pours something dark from the third pot. 'You're worried about somebody. Drink that. Then go and ring them.' She's right. It's annoying.",
	yes = { label = "Drink it, and ring", log = "It was a good call to make. Next week she poured from a different pot without asking. 'Better,' she said.", gains = { sanity = 2 } },
	no = { label = "Ask for green tea", log = "She poured the dark one anyway. 'You can have green when you've rung them.'" },
}))
add(M({ npc = "npc_dalja_seomun", kind = "friend", bond = 28, story = true, weight = 6,
	when = { minAge = 14, minYear = 2 },
	title = "The Oldest Rookie",
	text = "The rookie queue at the Association: twenty teenagers, and one tiny grandmother in her granddaughter's trainers. 'Awakened at seventy,' she tells the room. 'E-rank. My son cried. Not the happy sort.' In her licence photo she's grinning.",
	yes = { label = "Ask her how it felt", log = "'Like finding a room in my own house I'd never been in.' Then she asked if you knew a Gate that'd take a beginner with a bus pass.", gains = { willpower = 1 } },
	no = { label = "Offer her your seat", log = "'I awakened, I didn't wilt,' she said, and stayed standing." },
}))

-- ── neighbours and family friends ───────────────────────────────────────────
add(M({ npc = "npc_myeongja_im", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 8 },
	title = "Take an Umbrella",
	text = "Blue sky, not a cloud. The auntie from the third floor stops you on the stairs and looks at your empty hands. 'Take an umbrella.' The forecast says sun all week. 'The forecast,' she says, 'hasn't got my knee.'",
	yes = { label = "Take the umbrella", log = "It poured at three. You were the only dry person on the street. She was on the landing when you got in. She didn't say a word. She didn't need to.", gains = { sanity = 1, intelligence = 1 } },
	no = { label = "Trust the forecast", log = "It poured at three. She was on the landing with a towel. 'Well?' she said." },
}))
add(M({ npc = "npc_yunjae_bo", kind = "friend", bond = 34, story = true, weight = 7,
	when = { minAge = 6 },
	title = "Uncle Fruit",
	text = "Every family has one: the 'uncle' who is nobody's uncle. Yours turns up the day the boiler breaks, with a box of pears and no tools. 'I know a man,' he says. He doesn't, quite. But he holds the torch till midnight, and the pears are very good.",
	yes = { label = "Ask how he knows your family", log = "'Your gran fed me for a year when I'd nothing. I'm still paying it off. In pears.' He winked. He meant it.", gains = { sanity = 2 } },
	no = { label = "Eat a pear", log = "It was the best pear you'd ever had. He said he knew a man." },
}))
add(M({ npc = "npc_heesoo_namgung", kind = "acquaintance", bond = 20, weight = 5, minNpcAge = 32,
	when = { minAge = 14 },
	title = "A Short, Clear Answer",
	text = "Your family's friend the judge comes to dinner, and it's like eating with a very polite lie detector. 'And how are things? No. Not what you tell your mother. How are they?' She waits. She's good at waiting. It's her job.",
	yes = { label = "Tell her the truth", log = "She heard all of it, asked two questions, and said one sentence that was more use than a month of advice. Then she asked for the salt.", gains = { willpower = 1, intelligence = 1 } },
	no = { label = "Say it's fine", log = "'Mm,' she said, and wrote nothing down. Somehow that was worse." },
}))
add(M({ npc = "npc_dongha_lee", kind = "friend", bond = 30, story = true, weight = 6, minNpcAge = 20,
	when = { minAge = 10 },
	title = "Before the Hunters Come",
	text = "The neighbours' son comes home at dawn in his fire kit, grey with dust, and sits on the front step, too tired for the stairs. There was a break in the night. Firefighters go in first, to get people out before any Hunter arrives. He's counting on his fingers.",
	yes = { label = "Sit with him", log = "'Fourteen out,' he said at last. He didn't say out of how many. You brought water. He drank it in one go.", gains = { willpower = 1 } },
	no = { label = "Leave him be", log = "He was asleep on the step when you came back, helmet in his lap." },
}))
add(M({ npc = "npc_okran_kim", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 10 },
	title = "News with Your Washing",
	text = "You only went in for a bag of washing. Ten minutes on, you know who's moving out of number six, why the baker shuts on Tuesdays, and that somebody's son has a job 'he isn't telling people about yet'. 'And you?' says the laundry lady, folding. 'Any news?'",
	yes = { label = "Give her a small bit of news", log = "It was round the street by supper, with two details added. She gave you a boiled sweet and ten percent off.", gains = { charisma = 1 } },
	no = { label = "Say nothing ever happens to you", log = "'That's what the man at number six said. And look.'" },
}))
add(M({ npc = "npc_hyeok_jo", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 12 },
	title = "Midnight, Roughly a Tune",
	text = "Midnight. Through the ceiling comes a trumpet, playing something that was once a tune and has been through a lot. It stops. It starts again from the top. There's a pile of notes under the upstairs door already. Yours would make nine.",
	yes = { label = "Knock, and ask what the tune is", log = "He was so pleased to be asked that he played it again. You told him what it sounded like. 'It DOES?' he said. 'I'm getting better!'", gains = { sanity = 1, charisma = 1 } },
	no = { label = "Write the ninth note", log = "He practised with a sock in the bell after that. It didn't help much." },
}))
add(M({ npc = "npc_carmen_ibarra", kind = "friend", bond = 28, weight = 5,
	when = { minAge = 8, minYear = 1 },
	title = "A Postcard from Everywhere",
	text = "A postcard for the whole family: a blue Gate over a wheat field. 'Number 31! They have Gates here too, but better cheese. Home in spring, maybe. C.' Your family's old friend Carmen collects countries. In spring she turns up with a rucksack and a story for each.",
	yes = { label = "Ask for all thirty-one stories", log = "It took three evenings. In story nineteen she outran something. In story twenty she went back for her camera. She posted you a card from number 32.", gains = { charisma = 1, sanity = 1 } },
	no = { label = "Ask which was best", log = "'The next one,' she said, and was gone by Friday." },
}))
add(M({ npc = "npc_kwabena_mensah", kind = "friend", bond = 28, weight = 5,
	when = { minAge = 16, minYear = 1 },
	title = "A Full Table",
	text = "A Gate over the runway, and every flight is off. You're on the airport floor with four hundred others when a tall man with a teacher's voice claps twice. 'I live twenty minutes away. I've a pot of stew and nine chairs. Who hasn't eaten?' Nobody moves. Then you do.",
	yes = { label = "Go and eat", log = "Eleven people at a table for nine, from seven countries. He's from Accra; he teaches maths. Nobody ate alone. You played board games till the flights came back.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Stay with your bag", log = "He came back at ten with a box of stew for the ones who'd stayed. You got the last spoon." },
}))

return out
