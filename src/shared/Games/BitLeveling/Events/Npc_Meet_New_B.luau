--[[
	MEETING THEM: THE NEW PEOPLE, B (ORIGINAL GAME CONTENT). Meeting cards for the people of
	RosterNew_B.luau, who work beside the Gates without a drop of mana: teachers, shopkeepers,
	reporters, doctors, smiths, the Association's staff, drivers and the rest. Anyone can meet
	them, Hunter or not, wherever a life is lived. Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local M = K.simple

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── teachers ─────────────────────────────────────────────────────────────────
add(M({ npc = "npc_haesol_gam", kind = "acquaintance", bond = 26, story = true, weight = 6,
	when = { minAge = 8, minYear = 1 },
	title = "Statues, Ducklings, Counting",
	text = "The siren test goes off, and a class of small children on the pavement freezes. 'Ducklings!' calls their teacher. They fall into line behind her, holding hands. 'Counting!' Thirty voices count themselves. It takes under a minute. One of them is carrying a rabbit.",
	yes = { label = "Ask how she taught them that", log = "'The ministry sent eleven pages. So I made it a game.' She let you hold the stopwatch for the next one. Fifty-one seconds.", gains = { intelligence = 1 } },
	no = { label = "Get out of the ducklings' way", log = "They went past in a line, counting. The rabbit looked calm." },
}))
add(M({ npc = "npc_jungwon_ban", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 8, minYear = 1 },
	title = "Knees Up",
	text = "A PE teacher with a whistle is running a whole class down the street: the Gate escape route, once a week, timed. 'Knees UP! No pushing! Laces!' He spots yours. He stops the entire class. Thirty children wait while you tie your shoe.",
	yes = { label = "Tie it, and run the route", log = "You came in behind a nine-year-old. 'Fourth,' he said. 'The fastest place nobody remembers. Come back next week.'", gains = { strength = 1 } },
	no = { label = "Tie it, and walk away", log = "'Walking!' he shouted after you. 'In THOSE laces!'" },
}))
add(M({ npc = "npc_irene_castell", kind = "friend", bond = 26, weight = 5, minNpcAge = 25,
	when = { minAge = 8 },
	title = "A Warm Grandfather",
	text = "At the bakery, a woman with a Spanish accent asks, loudly and with total confidence, for 'one warm grandfather, please'. The baker stares. The queue stares. She checks a small notebook. 'Bread! I wanted bread! The words are so close!' They are not close.",
	yes = { label = "Help her order", log = "She teaches English; she's from Barcelona. She bought you a bun and practised on you all down the street. You learned a Spanish word. It may be rude.", gains = { charisma = 1, sanity = 1 } },
	no = { label = "Try not to laugh", log = "You failed. She laughed hardest of all. 'Write it down,' she told the baker. 'I'll get it right on Thursday.'" },
}))

-- ── shopkeepers ──────────────────────────────────────────────────────────────
add(M({ npc = "npc_pilsung_mae", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 14, minYear = 1 },
	title = "Gate-Proof",
	text = "The hardware shop has a new window: GATE-PROOF LOCKS. GATE-PROOF PAINT. GATE-PROOF BUCKETS. The owner sees you looking. 'Has a Gate ever opened in a house with my lock on it? No. I rest my case.' The lock is an ordinary lock in a new box.",
	yes = { label = "Buy a bucket, for the nerve of it", log = "It came with a free torch. 'The torch is real,' he said, very low, like a man owning up.", gains = { sanity = 1 } },
	no = { label = "Ask what's in the paint", log = "'Paint,' he said. 'And confidence.'" },
}))
add(M({ npc = "npc_onyu_gyeong", kind = "friend", bond = 28, story = true, weight = 6, minNpcAge = 19,
	when = { minAge = 14, minYear = 1 },
	title = "Four in the Morning",
	text = "Four in the morning, and the only light on the crossing is the convenience store. The clerk has a kettle going and a textbook open under the till. 'Third Gate on this corner this year. Rent's cheap for a reason. Cup noodles are on the left.'",
	yes = { label = "Eat your noodles at the counter", log = "You talked till the sky went grey: night school, accounts, the Hunters who pay in dusty coins. 'Come by at four,' Onyu said. 'I'm always here.'", gains = { sanity = 2 } },
	no = { label = "Pay and go", log = "The kettle was still steaming in the window when you looked back." },
}))
add(M({ npc = "npc_bokja_sun", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 12 },
	title = "Don't Poke It",
	text = "'DON'T POKE IT!' The whole fish market turns. You hadn't poked it. You'd pointed. The fishmonger looks you up and down, then picks out a different mackerel, a better one. 'That one's for tourists. This is for people who look hungry.'",
	yes = { label = "Haggle", log = "You lost. Everybody loses. But she threw in a handful of clams, 'for trying', and told you never to buy fish on a Monday.", gains = { charisma = 1 } },
	no = { label = "Pay what she says", log = "'No fight in you,' she said, a bit let down, and wrapped it." },
}))
add(M({ npc = "npc_yusuf_demir", kind = "friend", bond = 28, weight = 5,
	when = { minAge = 14, minYear = 1 },
	title = "Nobody Eats Standing Up",
	text = "After midnight, the kebab shop by the cordon is full of guards eating for nothing. 'They stand in the cold so I can sleep,' says the owner. He sees you in the doorway. 'You. Why are you standing? In my family nobody eats standing up. Sit. I'll bring tea.'",
	yes = { label = "Sit", log = "Tea in a small glass, then bread, then the story of a suitcase and a grandfather's knife. You tried to pay. He was offended for a week.", gains = { sanity = 2 } },
	no = { label = "Say you're only passing", log = "He put a wrap in your hand anyway. 'Then eat it walking. But sit next time.'" },
}))

-- ── reporters ────────────────────────────────────────────────────────────────
add(M({ npc = "npc_chaerin_myeong", kind = "friend", bond = 26, story = true, weight = 6, minNpcAge = 22,
	when = { minAge = 14, minYear = 2 },
	title = "Not in the Pen",
	text = "The press pen is two streets back from the Gate. One reporter isn't in it. She's up a lamp post with a camera, one arm round the pole. 'You can't see anything from the pen! Hold my bag? There's a guard coming. If he asks, I'm a pigeon.'",
	yes = { label = "Hold the bag", log = "The guard asked. You said pigeon. He sighed and kept walking. She got the shot, and bought you coffee with her last coins.", gains = { charisma = 1 } },
	no = { label = "Point her out to the guard", log = "She was down and gone before he looked up. She waved from the next street. No hard feelings." },
}))
add(M({ npc = "npc_gijun_bing", kind = "acquaintance", bond = 20, weight = 5,
	when = { minAge = 16, minYear = 2 },
	title = "The Deep Drawer",
	text = "You go to the district paper to place a small ad. The editor takes it himself; there's nobody else. One drawer of his desk is too full to shut. 'Stories I didn't run,' he says. 'Twenty years of them. A guild rings the owner. The owner rings me.' He pushes it. It doesn't shut.",
	yes = { label = "Ask which one he'd print", log = "He looked at the drawer for a while. 'There's one about a Gate that was measured wrong.' Then he charged you half for the ad, and didn't say why.", gains = { intelligence = 1 } },
	no = { label = "Place the ad and go", log = "It ran on Thursday with no mistakes. He'd checked it twice." },
}))
add(M({ npc = "npc_paloma_reyes", kind = "friend", bond = 26, weight = 6, minNpcAge = 26,
	when = { minAge = 14, minYear = 1 },
	title = "Tell Me Something True",
	text = "A woman with a notebook ducks in beside you at the market. 'My handler. A nice man. Don't look.' She's a reporter from Mexico City. 'At home they think I make the Gates up. So. Tell me something true about living with them. Something small.'",
	yes = { label = "Tell her something small", log = "You told her about the shelter drills, and who brings the kettle. She wrote all of it. 'This, they'll believe,' she said.", gains = { charisma = 1 } },
	no = { label = "Say you don't talk to reporters", log = "'Good. Then you've something worth saying.' She was gone between the stalls." },
}))

-- ── doctors and medics ───────────────────────────────────────────────────────
add(M({ npc = "npc_seungyeon_hae", kind = "acquaintance", bond = 22, story = true, weight = 6, minNpcAge = 28,
	when = { minAge = 12, minYear = 1 },
	title = "You Can Wait",
	text = "The emergency room after a break: forty people, six chairs. The night doctor walks the line, giving each of you two seconds. 'You, now. You, next. You,' she gets to you, 'can wait.' It's the best news in the room. She doesn't say it kindly. She hasn't time.",
	yes = { label = "Wait, and fetch water for the queue", log = "At four she passed you a coffee without a word. At six she said, 'You're still here.' It was nearly a thank-you.", gains = { willpower = 1 } },
	no = { label = "Wait", log = "She saw you at five. Three stitches, eleven words. Every word was useful." },
}))
add(M({ npc = "npc_daon_seop", kind = "friend", bond = 26, weight = 5, minNpcAge = 22,
	when = { minAge = 10, minYear = 1 },
	title = "Sorry, Bongsoon",
	text = "An ambulance takes the corner too fast, hits the speed bump, and from the driver's window you hear, clearly, 'Sorry, Bongsoon!' It pulls up. 'Not you. The ambulance. She's eleven. Are you hurt? No? Where's number forty? I've been round twice.'",
	yes = { label = "Show him the way", log = "Two minutes in the front seat. He talked the whole way. The patient at number forty had a sprained ankle, and now knows Daon's whole life story.", gains = { charisma = 1 } },
	no = { label = "Point", log = "'Thank you! Mind the bump!' He hit the bump. 'Sorry, Bongsoon!'" },
}))
add(M({ npc = "npc_imani_njoroge", kind = "acquaintance", bond = 24, weight = 5, minNpcAge = 28,
	when = { minAge = 16, minYear = 1 },
	title = "Nine Crates",
	text = "The morning after a break, a lorry stops in the car park and a doctor climbs down. 'Nine crates. Clinic in forty minutes. You. Can you carry?' She's from Nairobi; her aid group goes where the breaks have just been. She is already lifting crate one.",
	yes = { label = "Carry crates", log = "Thirty-eight minutes. She saw sixty people by noon. 'Drink water,' she told you. 'More than that.' You've a blister, and you feel fine.", gains = { strength = 1, willpower = 1 } },
	no = { label = "Say you'll get help", log = "You sent four neighbours. The clinic opened in forty-one minutes. She gave you a look about the one minute." },
}))

-- ── smiths and makers ────────────────────────────────────────────────────────
add(M({ npc = "npc_mujin_ho", kind = "mentor", bond = 24, story = true, weight = 6,
	when = { minAge = 16, minYear = 1 },
	title = "The List on the Wall",
	text = "The armour mender has a list on his wall: NOT SERVED. Eleven names. Some are famous. A guild man in a good coat is being shown out. 'By Friday, he says. No please.' The mender adds a name in pencil. Then he looks at you. 'Well? What've you broken?'",
	yes = { label = "Say please", log = "'Hm.' He mended your strap while you waited, and showed you how it had worn. You said thank you. He looked at the wall. 'You'll do.'", gains = { intelligence = 1 } },
	no = { label = "Say you're only looking", log = "'Look with your hands in your pockets,' he said." },
}))
add(M({ npc = "npc_sodam_pung", kind = "friend", bond = 26, weight = 6, minNpcAge = 19,
	when = { minAge = 14, minYear = 2 },
	title = "Or Whatever You Think",
	text = "A small tailor's, up two flights. Raid coats hang in the window; you've never seen neater stitching. The young tailor names a price, far too low, then goes red and adds, 'Or whatever you think.' The last customer thought half. The receipt's still on the counter.",
	yes = { label = "Pay the full price, and a bit more", log = "She tried to hand it back twice. Later, inside the collar of what she made you, you found a tiny sewn flower. You said so. She nearly dropped her scissors.", gains = { sanity = 2 } },
	no = { label = "Pay what she first said", log = "'Thank you,' she said, as though you'd done her a favour by paying at all." },
}))
add(M({ npc = "npc_henrik_lund", kind = "acquaintance", bond = 22, weight = 5,
	when = { minAge = 16, minYear = 3 },
	title = "The Line",
	text = "In a crystal dealer's back room, a Danish cutter on loan from Tokyo has been looking at one mana crystal since Monday. It's Thursday. 'Every stone has one line. Don't breathe on the bench.' He taps once. It falls into two halves that ring like glasses.",
	yes = { label = "Ask how he saw it", log = "'I didn't. I waited till it showed me.' He let you hold one half to the lamp. There was a line of light in it you'd swear wasn't there before.", gains = { intelligence = 1, sanity = 1 } },
	no = { label = "Hold your breath and leave", log = "The dealer told you later that the two halves sold for more than the shop." },
}))

-- ── the Association's people ─────────────────────────────────────────────────
add(M({ npc = "npc_yeji_seonu", kind = "friend", bond = 28, story = true, weight = 6, minNpcAge = 22,
	when = { minAge = 14, minYear = 2 },
	title = "Counter Four",
	text = "Counter four at the Association has a queue twice as long as the others, and nobody minds. The clerk greets every Hunter by name. 'Your birthday's the ninth! I've not forgotten.' On her desk: a box of four hundred cards, in date order. It isn't in the rules.",
	yes = { label = "Tell her when yours is", log = "She wrote it on a card of its own and filed it. On the day, a card came. A cartoon cake. 'Many happy returns from Counter Four.'", gains = { sanity = 2 } },
	no = { label = "Use counter three", log = "Counter three was quick. Nobody there asked your name." },
}))
add(M({ npc = "npc_dowon_eo", kind = "acquaintance", bond = 22, story = true, weight = 6,
	when = { minAge = 14, minYear = 1 },
	title = "Three Readings",
	text = "A technician points a gauge at a new Gate, reads it, writes it down. Then again. Then a third time. A guild manager looks at his watch. 'It was the same twice.' 'Three,' says the technician. 'Always three.' He sees you. 'Hold the tape, would you?'",
	yes = { label = "Hold the tape", log = "The third reading was higher. He rang it in. The guild sent a stronger team. He folded his tape. 'That's why three,' he said, to nobody.", gains = { intelligence = 1 } },
	no = { label = "Stay behind the cordon", log = "Three readings. By the last, the manager had stopped looking at his watch." },
}))
add(M({ npc = "npc_sangchul_gwon", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 14, minYear = 1 },
	title = "The Second Sitting",
	text = "The Association canteen is open to anyone with the price of a bowl. The cook watches the raid teams eat. 'Before, they don't taste it. After, the ones who come back eat slow.' He plates six. Five are at the table. He keeps the sixth warm. 'In case,' he says.",
	yes = { label = "Ask who the sixth is for", log = "At ten past two a porter came in late, covered in dust. He set the sixth plate in front of her without a word. Then he gave you seconds.", gains = { sanity = 1, vitality = 1 } },
	no = { label = "Eat your soup", log = "It was the best soup in the district. You left the bowl clean. He noticed." },
}))
add(M({ npc = "npc_odile_fabre", kind = "acquaintance", bond = 20, weight = 5,
	when = { minAge = 16, minYear = 3 },
	title = "Not Being Minuted",
	text = "In the Association café, a woman in a very good coat is watching the room like a chessboard. French hunter bureau, says her badge. She catches you looking, and smiles like someone opening a file. 'Sit. This isn't being minuted. Tell me: who here doesn't like whom?'",
	yes = { label = "Tell her something harmless", log = "She wrote nothing down. That, you learned later, is when she's listening hardest. She paid. 'Real coffee,' she said. 'I checked.'", gains = { charisma = 1, intelligence = 1 } },
	no = { label = "Say you came for the coffee", log = "'Nobody comes here for the coffee. That's how I know you're honest.'" },
}))
add(M({ npc = "npc_hansol_bak", kind = "friend", bond = 28, story = true, weight = 6, minNpcAge = 24,
	when = { minAge = 8, minYear = 1 },
	title = "Four Hundred and Twelve",
	text = "The sign on shelter nine says CAPACITY 300. You're number three hundred and something, and the warden is still waving people in. 'Mind the step. Count yourself in on the board.' Someone says the rule is to shut the doors. 'I've read the rule,' he says, and holds the door.",
	yes = { label = "Help him hand out board games", log = "Two hundred frightened people, one cupboard of games. By the all-clear a granny had beaten a whole guild team at Go. Count on the board: 412.", gains = { sanity = 2, charisma = 1 } },
	no = { label = "Find a space by the wall", log = "It was crowded and warm, and nobody was left outside. You slept sitting up." },
}))

-- ── drivers, cooks and the rest ──────────────────────────────────────────────
add(M({ npc = "npc_deoksu_no", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 8, minYear = 1 },
	title = "The 6:10",
	text = "Sirens, and the Route 17 bus stops, which is the rule. The driver opens the doors, which is also the rule. Then he lets on everyone who's running, shuts the doors, and drives, which is not. 'Behind the line, please,' he says, calm as a Tuesday.",
	yes = { label = "Thank him at your stop", log = "'Twelve years. Never late.' Next morning he slowed at your stop before you'd put a hand out. You're a regular now.", gains = { sanity = 1, willpower = 1 } },
	no = { label = "Get off without a word", log = "He nodded at you in the mirror anyway. He nods at everyone." },
}))
add(M({ npc = "npc_malgeum_yu", kind = "friend", bond = 26, story = true, weight = 6,
	when = { minAge = 10, minYear = 1 },
	title = "Where There's a Cordon",
	text = "The tape's been up four minutes and there's already a food cart at it. 'Where there's a cordon, there's a queue,' says the seller, ladling broth. A man with a permit book is coming. She hands you a skewer. 'Hold this. Look like a customer.'",
	yes = { label = "Be a customer", log = "The permit man got a fish cake and walked on more slowly. Yours was free. 'You've an honest face,' she said. 'It's good for business.'", gains = { charisma = 1 } },
	no = { label = "Give it back", log = "'Suit yourself.' She sold it to the permit man." },
}))
add(M({ npc = "npc_rustam_karimov", kind = "friend", bond = 26, weight = 5,
	when = { minAge = 12, minYear = 1 },
	title = "Forty Tonnes",
	text = "A lorry is parked by the port with its cab light on. The driver's on the phone, laughing. 'And then what did the cat do?' He sees you, and lifts a flask. 'My daughter. She's nine. Tashkent. Tea?' The load behind him glows, faintly, through the cover. He doesn't mention it.",
	yes = { label = "Have the tea", log = "Strong, sweet, from a flask as old as you. He's saving for his own lorry. It'll be called Zarina. He showed you a drawing of it, by Zarina.", gains = { sanity = 2 } },
	no = { label = "Ask about the glow", log = "'Ore. I don't ask. I drive.' He offered the tea again. You took it." },
}))
add(M({ npc = "npc_ara_gye", kind = "friend", bond = 28, weight = 6, minNpcAge = 19,
	when = { minAge = 8, minYear = 1 },
	title = "Blue Light on the Sea",
	text = "The lifeguard's whistle goes, three long. 'Red flag means out of the water! Blue light on the sea means off the beach!' Two hundred people look at the horizon. There's a blue light on it. She's already running the other way, to the water, for the last two paddlers.",
	yes = { label = "Help clear the beach", log = "You got a family and their dog up the steps. She came out last, towing two grown men by their rubber rings. 'I made the blue-light rule up,' she said. 'It's caught on.'", gains = { strength = 1, willpower = 1 } },
	no = { label = "Run with the rest", log = "Everyone got off. From the road you saw her come out of the water last." },
}))
add(M({ npc = "npc_eunsol_tan", kind = "friend", bond = 26, story = true, weight = 6, minNpcAge = 22,
	when = { minAge = 12, minYear = 3 },
	title = "The Index",
	text = "On the library's front desk is a fat folder with a pot plant on top of it. You move the plant to read the label: GATE REPORTS, PUBLIC, AN INDEX. The librarian looks up as though you've said her name. 'Nobody's ever moved the plant,' she whispers.",
	yes = { label = "Ask her what's in it", log = "Nine thousand reports, read and sorted. Same streets. Same hours. 'I've noticed things. Nobody's asked.' You asked. It took till closing.", gains = { intelligence = 2 } },
	no = { label = "Put the plant back", log = "She watched you do it. 'It's all right,' she said, in a voice that meant it wasn't quite." },
}))
add(M({ npc = "npc_byeol_om", kind = "friend", bond = 28, story = true, weight = 6, minNpcAge = 17,
	when = { minAge = 10, minYear = 1 },
	title = "Thirty Minutes or It's Free",
	text = "A delivery scooter stops dead at the cordon tape. The rider looks at the Gate, at her watch, at you. 'Twenty-two minutes gone. Is the alley by the bathhouse still open? The one with the cat?' You've no idea. 'Never mind. Hop on. You can hold the noodles.'",
	yes = { label = "Hold the noodles", log = "Nine alleys, one flight of steps, somebody's back yard. Twenty-nine minutes. The customer was a Hunter in the cordon queue. He tipped. She gave you half.", gains = { agility = 1 } },
	no = { label = "Point to the long way round", log = "Thirty-four minutes. It was free. She wasn't cross. 'Should've trusted the cat alley,' she said." },
}))
add(M({ npc = "npc_wonho_gal", kind = "acquaintance", bond = 24, weight = 5,
	when = { minAge = 14, minYear = 1 },
	title = "After, There Are Doors",
	text = "The day after a break, a locksmith works down your street, door by door, for nothing. People who locked up and ran. People who couldn't get out. He opens each, looks in, and says, 'Cat's fine.' At one door he says nothing, and waves a medic over. Then he sees you.",
	yes = { label = "Carry his tool bag", log = "Fourteen doors. Eleven cats, one budgie, two he didn't talk about. At the end he said, 'Tea,' and you had tea, and neither of you said much.", gains = { willpower = 2 } },
	no = { label = "Leave him to it", log = "He'd done the whole street by dark. Somebody left a flask on his van." },
}))

return out
