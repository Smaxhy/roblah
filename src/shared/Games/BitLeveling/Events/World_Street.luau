--[[
	THE WORLD: THE STREET (ORIGINAL GAME CONTENT). The oddities of a city that lives with Gates:
	the things nobody would put on the news, and everybody who lives there has seen. Most are
	once in a life; the few that can come back say something different each time (a `log` list
	turns with the years), and `text` lists are dealt one per life, so two lives don't read alike.

	Built with Events/Npc_Kit.luau's Kit.world: era "gates" (the default) is the Gate world, Gate
	Year 1 on, with a twin for the kept world line that says "(non-canon)". Nobody under 13 is
	ever in danger here.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local SEOUL = { "seoul_gangnam", "seoul_mapo", "seoul_guro" }

return K.worlds({
	{
		id = "wl_st_frost_patch", title = "The Square That Frosts First", weight = 3, once = true, tags = { "strange" },
		when = { minAge = 8, minYear = 2 },
		text = {
			"There's a patch of paving outside the convenience store where a Gate opened three winters ago. Every year it frosts a week before the rest of the street, a perfect circle, and every year the neighbourhood children dare each other to stand in the middle of it.",
			"In the car park behind the station there's a ring of tarmac that frosts first every winter, exactly where a Gate opened. The parking attendant salts it every morning. It frosts again by lunchtime.",
		},
		codex = "lx_gates_scars",
		choices = {
			{ label = "Stand in the middle of it", result = { willpower = 1, sanity = 1, log = "It was colder than it had any right to be, and nothing else happened at all. You felt braver for a week, and slightly foolish for longer." } },
			{ label = "Ask the shopkeeper about it", result = { intelligence = 1, log = "'Association came out twice,' she said. 'Measured nothing. Said it was the drains.' She looked at the circle. 'It's not the drains.'" } },
			{ label = "Walk round it like everyone else", result = { log = "You walked round it. Everyone walks round it. Nobody has ever said why out loud." } },
		},
	},
	{
		id = "wl_st_siren_riff", title = "The Siren Song", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 12, minYear = 2, district = SEOUL },
		text = {
			"A saxophonist on the corner outside the station has worked the Gate siren's two notes into a jazz tune. Every time the riff comes round, half the crowd flinches. Then they laugh. Then they put money in his case.",
			"A busker with a battered keyboard is playing the Gate siren slowed right down, as a lullaby. People stop. Nobody quite knows whether it's tasteless or the kindest thing they've heard all week.",
		},
		choices = {
			{ label = "Put money in the case", requires = { min = { money = 1 } }, result = { money = -1, sanity = 3, log = { "He tipped his hat with his free hand without missing a note.", "He played the riff twice for you, the second time with a smile in it.", "He nodded. 'Somebody has to make it something else,' he said between songs." } } },
			{ label = "Tell him it isn't funny", clash = chk("charisma", 1, 4, 2, "A busker who's heard it before"),
				win = { charisma = 1, log = "He listened, and then played something else for the rest of the afternoon. As you left you heard the riff again, very softly, almost an apology." },
				lose = { log = "'It isn't,' he agreed, and played it again. 'That's why.'" } },
			{ label = "Stand and listen", result = { sanity = 2, log = { "You stood through three songs. The siren never sounded quite the same afterwards.", "You found yourself humming it on the bus home and stopped, embarrassed, and then didn't stop." } } },
		},
	},
	{
		id = "wl_st_crystal_chip", title = "Crystal Vending", weight = 3, once = true, tags = { "people" },
		when = { minAge = 7, maxAge = 30, minYear = 3 },
		text = {
			"A vending machine outside the Association branch sells 'genuine E-rank mana crystal chips' in little plastic capsules, as souvenirs. They're dead crystals, the dust from a collection site pressed into a bead. Squeeze one hard and it glows, once, for about a second.",
			"Outside the Association branch there's a capsule machine of the kind that sells toys, except this one sells 'real mana crystal beads, from real Gates!' They're dead crystal dust pressed into marbles. Squeeze one and it glows, once, a single blue heartbeat.",
		},
		choices = {
			{ label = "Buy one", result = { money = -1, sanity = 2, setFlags = { "wl_crystal_chip" }, log = "You squeezed it. It glowed, blue, for exactly as long as a heartbeat, and then it was a grey bead you kept in a drawer for years." } },
			{ label = "Read the small print", result = { intelligence = 1, log = "'Not for use as a power source. Not a toy. Not a weapon. Not a cure for anything.' Somebody had clearly been asked a lot of questions." } },
			{ label = "Keep your money", result = { log = "A child beside you bought three, squeezed them all at once and shrieked with joy. That was worth the price of watching." } },
		},
	},
	{
		id = "wl_st_found_licence", title = "A Licence on the Pavement", weight = 3, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 3 },
		text = "There's a Hunter licence face-down on the pavement by the bus stop. You turn it over: a B-rank Fighter, a woman in her forties with a scar through one eyebrow and a photograph that says she hated having it taken. The renewal date is next month.",
		codex = "lx_orgs_licence",
		choices = {
			{ label = "Take it to the Association branch", result = { charisma = 1, sanity = 2, setFlags = { "wl_returned_licence" }, log = "The clerk at counter three recognised the name at once. 'She'll have torn her flat apart,' she said. 'Leave your number. She'll want to say thank you, and she won't know how.'" } },
			{ label = "Post it to the address on the back", result = { charisma = 1, setFlags = { "wl_returned_licence" }, log = "You put it in an envelope with a note: 'Found by the bus stop. Good luck with the photo next time.'" } },
			{ label = "Leave it where it fell", result = { log = "You left it. When you came back past an hour later it was gone, and you spent the evening hoping it was her that found it." } },
		},
	},
	{
		id = "wl_st_detour", title = "The Long Way Round", weight = 3, cooldown = 4, tags = { "people" },
		when = { minAge = 10, minYear = 1 },
		text = {
			"Your usual way home is taped off: an E-rank Gate in the middle of the crossing, already being measured. The officer waves everyone down a side street you've never once walked down in all the years you've lived here.",
			"The underpass you use every day is closed again: a Gate on the stairs. The detour signs send you over the hill, through a neighbourhood of old houses you didn't know was there.",
		},
		result = { sanity = 2, intelligence = 1, log = {
			"There was a bakery down there that had been open forty years. You've gone back every week since.",
			"An old woman was watering a whole wall of potted chillies. She gave you one. 'For the walk,' she said.",
			"You found a little shrine to the city's dead Hunters, kept very neat, with fresh flowers. You'd never heard of it. You don't think many people have.",
			"There was a school playground with the shelter route painted on the ground in yellow footprints. Children were hopping along it, singing.",
		} },
	},
	{
		id = "wl_st_gate_cat", title = "The Cat on the Spot", weight = 3, once = true, tags = { "people" },
		when = { minAge = 8, minYear = 2 },
		text = "A thin grey cat sits on the exact spot in the courtyard where a Gate opened last spring. Not near it: on it, every morning, as if it's waiting for something to come through, or guarding the way in case it does.",
		codex = "lx_life_strays",
		choices = {
			{ label = "Feed it", result = { sanity = 3, charisma = 1, setFlags = { "wl_gate_cat" }, log = "It ate without taking its eyes off the spot. The next morning it was there again, and so were you, with a tin." } },
			{ label = "Try to pick it up", clash = chk("agility", 1, 4, 2, "A cat that doesn't want to be picked up"),
				win = { sanity = 2, setFlags = { "wl_gate_cat" }, log = "It let you, for about four seconds, purring like a motor, and then went straight back to its post." },
				lose = { vitality = -1, log = "It left four neat lines across the back of your hand and went back to its post as if nothing had happened." } },
			{ label = "Leave it to its watch", result = { log = "You left it alone. It seemed to prefer that." } },
		},
	},
	{
		id = "wl_st_rooftop_watch", title = "The Rooftop Watch", weight = 2, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 2 },
		text = "Four old men on the roof of the block opposite have set up folding chairs, a flask of barley tea and two pairs of binoculars. They call themselves the Rooftop Watch. They log every Association van that passes, every siren and every Gate on the skyline, in a ledger with a ruler-straight margin.",
		choices = {
			{ label = "Ask to join them for a night", result = { intelligence = 1, charisma = 1, sanity = 2, log = "They gave you the spare binoculars and the night shift. You logged two vans and a false alarm, and heard four complete life stories, and it was the best night you'd had in months." } },
			{ label = "Ask what they've learned", result = { intelligence = 2, log = "'Vans go out at six and seven and come back at nine,' said the eldest. 'Whatever the papers say, the Gates keep office hours.' It wasn't true. It was nearly true." } },
			{ label = "Wave from your window", result = { sanity = 1, log = "All four waved back, solemnly, and one of them wrote something in the ledger." } },
		},
	},
	{
		id = "wl_st_drain_glow", title = "Something in the Drain", weight = 2, once = true, tags = { "people" }, lucky = true,
		when = { minAge = 10, minYear = 2 },
		text = "After the rain there's a faint blue glow in the storm drain at the end of the street. You crouch and look: a mana crystal the size of a thumbnail, washed down from a collection site somewhere up the hill, and still lit.",
		codex = "lx_life_collection",
		choices = {
			{ label = "Hand it in at the branch", result = { charisma = 1, sanity = 2, log = "The clerk logged it, weighed it and gave you a receipt, and a finder's fee that bought dinner. 'Honest people get a form,' she said. 'Everyone else gets a visit.'" } },
			{ label = "Fish it out and keep it", requires = { minAge = 16 }, result = { money = { 1, 3 }, log = "A man at the market gave you cash for it and asked no questions, which was the point, and which you thought about afterwards more than you'd meant to." } },
			{ label = "Leave it glowing", result = { sanity = 1, log = "You left it. That night the whole drain glowed faintly blue, like a nightlight for the street, and by morning it had gone out." } },
		},
	},
	{
		id = "wl_st_wrong_alert", title = "The Wrong Alert", weight = 2, once = true, tags = { "strange" },
		when = { minAge = 8, minYear = 3 },
		text = {
			"Every phone in the city buzzes at once with a Gate alert: an S-rank, in a district that doesn't exist, with a map showing the middle of the river. For four seconds the whole street stands absolutely still. Then the correction arrives: 'TEST MESSAGE. NO ACTION REQUIRED.'",
			"Every phone in the market square screams at once: a Gate alert, S-rank, for 'Sector 99', with a map centred on the middle of the sea. Nobody breathes. A stallholder drops a tray of peaches. Eleven seconds later a second message: 'APOLOGIES. THIS WAS A TEST. NO ACTION REQUIRED.'",
		},
		choices = {
			{ label = "Laugh it off", result = { sanity = 1, log = "You laughed. Everybody laughed, slightly too loudly, and then went into the nearest shop and bought something, as if to prove the world was still there." } },
			{ label = "Notice who froze and who ran", result = { intelligence = 1, log = "Most people froze. A few ran towards the river. One old woman sat down on a bench and took out her knitting. You decided she'd seen the most Gates." } },
			{ label = "Check on the person beside you", result = { charisma = 1, sanity = 2, log = "A teenager beside you was shaking. You talked about nothing until the correction came, and then a bit longer. She said thank you twice." } },
		},
	},
	{
		id = "wl_st_parade", title = "The Clear Parade", weight = 2, once = true, tags = { "people" },
		when = { minAge = 6, minYear = 3 },
		text = "A mid-size guild has cleared an A-rank Gate in the hills above the city, and somebody in its marketing office has decided on a parade: an open-top bus, guild banners, the raid team in clean armour waving, a confetti cannon. At the very back of the bus, still dusty, sit the porters.",
		choices = {
			{ label = "Cheer for the raid team", result = { sanity = 2, charisma = 1, log = "The Tanker at the front caught your eye and raised his shield, and the whole street roared, and for a minute everything felt simple." } },
			{ label = "Cheer for the porters", result = { charisma = 2, log = "You shouted for the porters at the back. One of them looked up, astonished, and then stood up on the seat and bowed, and the guild's marketing manager visibly died inside." } },
			{ label = "Count the empty seats", result = { intelligence = 1, sanity = -1, log = "There were three empty seats on the top deck, with guild jackets folded on them. The confetti went on falling. Nobody else seemed to notice." } },
		},
	},
	{
		id = "wl_st_memorial_chalk", title = "The Wall of Names", weight = 3, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 3 },
		text = "At the memorial wall by the Association branch, a woman is writing a name in chalk at the end of the newest row, carefully, letter by letter. The engraving won't be done until next year. She doesn't want him to wait that long.",
		codex = "lx_history_memorials",
		choices = {
			{ label = "Ask who he was", result = { charisma = 1, sanity = -1, willpower = 1, log = "'A porter,' she said. 'D-rank. He carried a Healer out on his back and went back in for her bag.' She finished the last letter. 'He always went back for the bag.'" } },
			{ label = "Hold her umbrella over the chalk", result = { sanity = 2, charisma = 1, log = "It had started to rain. You held the umbrella over the name until she'd finished, and then, because she didn't move, for a long time after." } },
			{ label = "Read the other names", result = { intelligence = 1, sanity = -2, log = "You read the whole wall, both sides. It took an hour. You knew three of the names. You hadn't known you knew any." } },
		},
	},
	{
		id = "wl_st_preacher", title = "The End Is a Door", weight = 2, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 2 },
		text = "A man with a cardboard sign is preaching outside the station: the Gates are a test, the monsters are a judgement, the Hunters are proof that something is choosing people. A small crowd has gathered, half to heckle him and half to listen.",
		codex = "lx_beyond_rumours",
		choices = {
			{ label = "Argue with him", clash = chk("intelligence", 2, 4, 3, "A man who has heard every argument"),
				win = { intelligence = 2, log = "You argued for twenty minutes, and at the end he said, 'You might be right,' which nobody in the crowd had ever heard him say. He went back to preaching the next day." },
				lose = { sanity = -1, log = "Every answer you gave, he had an answer for. You walked away more unsettled than you'd arrived, and annoyed about it." } },
			{ label = "Listen", result = { sanity = -1, willpower = 1, log = "'Nobody knows why they come,' he said, quieter, just to you. 'I'd rather think someone does.' You understood him better than you wanted to." } },
			{ label = "Walk on", result = { log = "You walked on. Behind you someone was shouting that Gates were just weather. Nobody can prove that either." } },
		},
	},
	{
		id = "wl_st_tape_jumper", title = "Over the Tape", weight = 3, once = true, tags = { "people", "danger" },
		when = { minAge = 16, minYear = 2 },
		text = {
			"A teenager with a phone on a stick ducks under the police tape and jogs towards a freshly opened Gate to get the shot, narrating to whoever's watching. The officers are at the far end of the cordon. The Gate's edge is starting to ripple.",
			"A boy of about sixteen in a school blazer has slipped under the police tape with his phone held up, walking straight towards a Gate that opened ten minutes ago, giving a commentary to his followers in a whisper. The officers are busy at the far side. The Gate's rim has started to glow.",
		},
		choices = {
			{ label = "Go under after them and drag them back", clash = chk("agility", 2, 5, 3, "A teenager who doesn't want to be dragged"),
				win = { agility = 1, charisma = 1, sanity = 2, log = "You got a fistful of jacket and hauled them back under the tape just as the officers arrived. Their followers called you a hero and a killjoy in equal numbers." },
				lose = { vitality = { -6, -2 }, log = "They twisted free and you went down on the tarmac. An officer got them instead, and told you off too, which you felt was unfair." } },
			{ label = "Shout for the officers", result = { charisma = 1, log = "Your shout carried. Two officers sprinted. The teenager was back behind the tape in ten seconds, still filming, now filming the officers." } },
			{ label = "Film them filming", result = { sanity = -1, log = "You filmed them. It got more views than anything you've ever posted. You weren't proud of that." } },
		},
	},
	{
		id = "wl_st_fake_hunter", title = "The Man in the Costume Armour", weight = 3, once = true, tags = { "people", "crime" },
		when = { minAge = 13, minYear = 3, district = { "seoul_gangnam", "seoul_mapo", "busan", "tokyo" } },
		text = "A man in very shiny armour (moulded plastic, you're fairly sure) is charging tourists for photographs by the river, introducing himself as an A-rank of a guild you've never heard of. He has a licence on a lanyard. The licence has a cartoon on it.",
		choices = {
			{ label = "Expose him, politely", clash = chk("charisma", 2, 4, 3, "A man who's been doing this for years"),
				win = { charisma = 2, log = "You asked him, in front of the queue, which Gate he'd cleared last. He named one that had been on the news, and you named the guild that had actually cleared it. The queue melted away. He seemed to take it very well." },
				lose = { sanity = -1, log = "He said the Gate was classified and the queue loved him even more. You'd made it worse. He winked at you." } },
			{ label = "Pay for a photo anyway", requires = { min = { money = 1 } }, result = { money = -1, sanity = 3, log = "You posed with him. He did a heroic stance. It's the funniest photograph you own." } },
			{ label = "Leave him to it", result = { log = "An actual Hunter walked past while you watched, in a tracksuit and slippers, eating a fishcake. Nobody looked at her twice." } },
		},
	},
	{
		id = "wl_st_market_stall", title = "Market Stall, Unlicensed", weight = 2, once = true, tags = { "people", "crime" },
		when = { minAge = 15, minYear = 3 },
		text = "At the back of the night market, a stall under a tarpaulin is selling 'monster parts': goblin teeth on strings, a wolf's pelt, a jar of crystal dust, a claw the length of your forearm. Everything has a handwritten price and nothing has a certificate.",
		codex = "lx_orgs_black_market",
		choices = {
			{ label = "Report the stall", result = { charisma = 1, intelligence = 1, log = "The Surveillance Team's number was on the poster by the market gate. The stall was gone by the next night. So, you heard, was a collection crew's supervisor." } },
			{ label = "Buy a goblin tooth", requires = { min = { money = 1 } }, result = { money = -1, sanity = -1, log = "It sat on your shelf for a month. You couldn't stop looking at it. In the end you took it to the branch and handed it in, and the clerk didn't ask where you'd got it." } },
			{ label = "Ask him where it comes from", clash = chk("charisma", 2, 5, 3, "A man who doesn't answer questions"),
				win = { intelligence = 2, log = "He told you more than he meant to: the back door of a collection depot, a night shift, a van. You never did anything with it. You know it, though." },
				lose = { log = "He closed the tarpaulin in your face." } },
		},
	},
	{
		id = "wl_st_bus_turn", title = "The Bus That Turned Round", weight = 3, once = true, tags = { "people" },
		when = { minAge = 8, minYear = 2 },
		text = {
			"Your bus is halfway down a narrow street when a Gate opens across the road ahead, blue and turning. The driver doesn't even swear. She swings the bus round in one long, impossible, three-point turn between a delivery van and a fruit stall, and drives the whole bus back the way it came.",
			"Halfway down the hill your bus brakes hard: a Gate is opening across the road ahead, low and turning. The driver, a grey-haired woman with a cushion on her seat, says calmly into the speaker, 'Hold on to something, please,' and reverses the whole bus up the hill, round a corner, and away.",
		},
		codex = "lx_life_work",
		choices = {
			{ label = "Start the applause", result = { charisma = 1, sanity = 3, log = "You started clapping. The whole bus joined in. She raised one hand from the wheel without turning round. 'Training,' she said over the speaker. 'Fourteen hours of it.'" } },
			{ label = "Thank her when you get off", result = { sanity = 2, log = "'Third one this year,' she said. 'I've got a rule: I never look at it. You look at it, you want to watch it.'" } },
			{ label = "Watch the Gate out of the back window", result = { intelligence = 1, sanity = -1, log = "You watched it shrink behind you, turning slowly, quite beautiful, until the bus went round a corner and you could breathe again." } },
		},
	},
	{
		id = "wl_st_sky_ripple", title = "The Sky Rippled", weight = 1, once = true, rare = true, tags = { "strange" },
		when = { minAge = 8, minYear = 4 },
		text = "At dusk, for one second, the whole sky over the city ripples, like the surface of a pond when something moves underneath it. Everyone in the street looks up at once. Then it's an ordinary evening sky again. There's nothing on the news. There's nothing on the Association's map. There's nothing anywhere.",
		codex = "lx_beyond_rumours",
		choices = {
			{ label = "Report it to the Association", result = { intelligence = 1, log = "The line was busy for an hour. When you got through, the operator said, very kindly, that they'd had eleven thousand calls, and that their instruments had read nothing at all." } },
			{ label = "Ask the strangers next to you", result = { charisma = 1, sanity = 1, log = "'You saw it too?' said a woman with a shopping bag, and a man with a dog, and a schoolboy, and for a minute you were all very close friends. Then you went home." } },
			{ label = "Keep looking up", result = { willpower = 1, sanity = -2, log = "You looked up until the stars came out. Nothing happened. You still look up, sometimes, at dusk, without meaning to." } },
		},
	},
	{
		id = "wl_st_quiet_month", title = "The Quiet Month", weight = 2, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 3 },
		text = "There hasn't been a Gate in the city for a month. Not one. The news runs a counter in the corner of the screen. People should be relieved, and they are, a little, but mostly they're uneasy, the way you're uneasy when a dog stops barking. And the heating bill has gone up.",
		codex = "lx_life_energy",
		choices = {
			{ label = "Enjoy it while it lasts", result = { sanity = 4, log = "You walked everywhere that month, slowly, the long way, and slept with the window open. On the thirty-third day the siren went, and almost everyone you knew said the same thing: 'Finally.'" } },
			{ label = "Stock up the shelter cupboard", result = { willpower = 1, money = -1, log = "You restocked the cupboard: water, tins, batteries, a torch. When the Gates came back you didn't need any of it, and you were glad of it anyway." } },
			{ label = "Ask why the heating costs more", result = { intelligence = 1, log = "Fewer Gates, fewer crystals cleared, fewer crystals in the grid. 'We're paying,' said your neighbour, 'for not being in danger.' It was a strange thing to be annoyed about, and everyone was." } },
		},
	},
	{
		id = "wl_st_city_drill", title = "The Full-Scale Drill", weight = 3, once = true, tags = { "people" },
		when = { minAge = 13, minYear = 3 },
		text = "The district is running a full-scale Gate drill: the real siren, the real cordon, a real Association van, and drama students from the university in rubber monster suits shuffling down the high street roaring. You've been handed a card that says CASUALTY: SPRAINED ANKLE.",
		choices = {
			{ label = "Commit to your role", result = { charisma = 2, sanity = 2, log = "You gave the sprained ankle of your life. The paramedics were so impressed they used you to train the new ones twice. A drama student in a goblin suit asked for your number, professionally." } },
			{ label = "Watch how it goes wrong", result = { intelligence = 2, log = "The cordon had a gap by the bakery, the shelter sign pointed the wrong way, and the monsters stopped for a snack. You wrote it all down and sent it in. Next year's drill fixed two of them." } },
			{ label = "Help the old man who thinks it's real", result = { charisma = 1, sanity = 1, log = "He had his passport, his medicine and a photograph of his late household in a bag by the door, ready. You walked him to the shelter anyway, and told him he'd done it perfectly." } },
		},
	},
	{
		id = "wl_st_mural", title = "The Mural", weight = 2, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 4 },
		text = "Two artists are painting a mural on the wall of the building where a Gate opened two years ago: the Gate itself, enormous, blue and gold, with the neighbourhood's own faces in the crowd fleeing it. Half the street thinks it's beautiful. The other half thinks it should be painted over tonight.",
		choices = {
			{ label = "Say you think it should stay", result = { charisma = 1, sanity = 2, log = "It stayed. Someone added a line at the bottom in small letters: EVERYONE ON THIS STREET GOT OUT. You don't know who." } },
			{ label = "Say you think it should go", result = { willpower = 1, log = "It went, grey paint over gold. The artists didn't argue. 'Some people want to remember,' one said, 'and some people live here.'" } },
			{ label = "Ask to paint someone into it", result = { charisma = 1, intelligence = 1, log = "You asked them to paint the woman from the corner shop, who'd held the shop door open for everyone that day. She's there now, in the corner, with her arm out. She pretends to hate it." } },
		},
	},
	{
		id = "wl_st_be_the_gate", title = "Hunters and Gates", weight = 3, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 11, minYear = 1 },
		text = "At break time the whole class plays Hunters and Gates. Somebody always has to be the Gate: you stand in the middle with your arms out and turn round and round, and anyone who touches you is pulled in. Today it's your turn.",
		choices = {
			{ label = "Be the best Gate there has ever been", result = { charisma = 2, sanity = 2, log = "You spun until you were dizzy and made a noise like a swirling wind, and pulled in eleven Hunters, and fell over laughing. You were asked to be the Gate for a month." } },
			{ label = "Refuse to be the Gate", result = { willpower = 1, log = "'I'm a Hunter,' you said. They argued. In the end the teacher was the Gate, which everyone agreed was much better." } },
			{ label = "Be a Gate that lets people out", result = { intelligence = 1, sanity = 1, log = "You invented a new rule: if a Hunter goes in and says something kind, they can come out. The game went on all week. Nobody remembers who won." } },
		},
	},
	{
		id = "wl_st_be_the_gate_grown", title = "Somebody Has to Be the Gate", weight = 2, once = true, tags = { "people" },
		when = { minAge = 18, maxAge = 60, minYear = 4 },
		text = "In the park, a gang of children are playing Hunters and Gates, and the Gate (a tiny girl with her arms out, turning) has spun herself dizzy and sat down. They look round at the nearest adult. That's you. 'Somebody,' says the tallest, very seriously, 'has to be the Gate.'",
		choices = {
			{ label = "Be the Gate", result = { sanity = 4, charisma = 1, vitality = -1, log = "You turned round and round with your arms out, making the noise, and were defeated by nine Hunters with sticks and a Healer with a leaf. You were dizzy for an hour and happy for a week." } },
			{ label = "Say you'll be the Association instead", result = { charisma = 2, log = "You held a measuring stick over each child's head and gave them all S-rank. There was an outcry from the ones who wanted to be E-rank, 'because E-ranks go in first'." } },
			{ label = "Say you're busy", result = { log = "The tallest one sighed, like a disappointed boss, and became the Gate herself." } },
		},
	},
	{
		id = "wl_st_blue_rain", title = "Blue Rain", weight = 2, once = true, tags = { "strange" },
		when = { minAge = 6, minYear = 3 },
		text = "After a big raid in the hills, the rain comes down faintly blue for an hour, glittering in the streetlights: mana in the air, the news says, stirred up by a lot of crystals being moved at once. Perfectly harmless, says the Association. People are standing in it with their mouths open anyway.",
		choices = {
			{ label = "Stand in it", result = { sanity = 3, luck = 1, log = "It felt like rain. It looked like the inside of a lamp. Your clothes glowed faintly in the dark for one night, and then didn't." } },
			{ label = "Collect some in a jar", result = { intelligence = 1, log = "By morning the jar was full of perfectly ordinary water. You kept it anyway, on the windowsill, in case." } },
			{ label = "Stay inside", result = { log = "You watched it from the window. The street looked like somewhere else." } },
		},
	},
	{
		id = "wl_st_humming_lamp", title = "The Humming Lamp Post", weight = 2, once = true, tags = { "strange" },
		when = { minAge = 10, minYear = 3 },
		text = "The lamp post at the corner where a Gate was cleared last year has started to hum: not an electrical hum, a low note, almost a voice. Dogs won't walk past it. The city says it's a faulty transformer. Three different electricians have now said it isn't.",
		codex = "lx_gates_scars",
		choices = {
			{ label = "Report it to the Association", result = { intelligence = 1, log = "A technician came, measured it, frowned, measured it again, and wrote something in a notebook she didn't let you see. The lamp post was replaced the following week. The new one hums too." } },
			{ label = "Put your ear to it", result = { willpower = 1, sanity = -1, log = "It was a single note, rising and falling, like breathing. You stepped back very quickly, and the dog who had been watching you looked relieved." } },
			{ label = "Leave a note on it", result = { charisma = 1, sanity = 1, log = "You taped a note to it: PLEASE DON'T WORRY, IT HUMS. By the end of the week a dozen people had written underneath, and one had drawn it a face." } },
		},
	},
	{
		id = "wl_st_lost_hunter", title = "A Hunter Asks for Directions", weight = 3, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 2 },
		text = {
			"A Hunter in full armour, a B-rank by the badge, with a greatsword across his back and a raid map in one hand, stops you on the pavement and asks, sheepishly, whether you know the way to the Association branch. He's been walking in circles for twenty minutes. His phone died in a Gate.",
			"A Hunter in a dented breastplate, a C-rank by the badge, with a bow on his back and a cardboard coffee in each hand, stops you outside the station and asks, embarrassed, where the Association branch is. He's from another city, here for a joint raid, and his phone died in the Gate.",
		},
		choices = {
			{ label = "Walk him there", result = { charisma = 1, sanity = 2, log = "He talked the whole way about his mother's cooking and the Gate he'd just cleared, and at the branch door he shook your hand very formally, and nearly broke it, and apologised for a full minute." } },
			{ label = "Draw him a map", result = { intelligence = 1, log = "He studied it as if it was a raid plan, folded it into his breastplate and set off in exactly the wrong direction, and then turned round and gave you a thumbs-up." } },
			{ label = "Point", result = { log = "He thanked you and strode off, sword gleaming, a tiny bit of dignity restored." } },
		},
	},
	{
		id = "wl_st_shutters_up", title = "Shutters Up", weight = 3, cooldown = 5, tags = { "people" },
		when = { minAge = 8, minYear = 1 },
		text = {
			"The tape's just come down from a Gate cleared at the end of your street, and every shop is rattling its shutters back up at once. The fishcake cart is giving away whatever went cold. The pharmacy has a sign: 10% OFF FOR ANYONE WHO WAS BRAVE.",
			"Half an hour after the all-clear, the whole market reopens with a roar: shutters up, music back on, the noodle stall yelling half price. People who were strangers before the siren are sharing tables.",
		},
		codex = "lx_life_neighbours",
		result = { sanity = 3, charisma = 1, log = {
			"The fishcake man pressed two skewers on you. 'You live here,' he said. 'You're brave.' You hadn't done anything. You ate them both.",
			"You ended up eating noodles with a family from the fifth floor you'd never spoken to. Now you say hello every day.",
			"The pharmacist gave you ten percent off a box of plasters. You hadn't needed plasters. You bought them anyway, for the next time.",
			"Somebody's grandmother started a song in the market, and by the second verse everyone knew it. Nobody could remember the third.",
		} },
	},
	{
		id = "wl_st_drone", title = "The Survey Drone", weight = 2, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 4 },
		text = "An Association survey drone, the kind that flies the routes over the hills looking for Gates nobody has reported, has crash-landed in the courtyard of your building. It's beeping sadly. A label on the side says: IF FOUND, PLEASE CALL. DO NOT OPEN. DO NOT FEED.",
		codex = "lx_gates_wild",
		choices = {
			{ label = "Call the number", result = { charisma = 1, intelligence = 1, log = "A very young technician arrived on a scooter, thanked you as if you'd saved a life, and showed you the footage: nine hundred hours of hillside, and two Gates nobody had known about." } },
			{ label = "Keep the neighbours' children off it", result = { charisma = 1, sanity = 1, log = "You stood guard over it for an hour against a growing crowd of children who wanted to feed it. The technician brought them all stickers." } },
			{ label = "Ignore the beeping", result = { sanity = -1, log = "It beeped all afternoon. Someone else called. You were not sorry when it stopped." } },
		},
	},
	{
		id = "wl_st_night_market", title = "Two in the Morning at the Night Market", weight = 3, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 2 },
		text = "You can't sleep, so you walk to the night market by the Association branch, which never closes because the raids never stop. At two in the morning it's porters, collection crews, nurses off shift and Hunters still in armour, eating enormous bowls of noodles in total silence.",
		codex = "lx_life_food",
		choices = {
			{ label = "Sit with the porters", result = { charisma = 1, sanity = 3, money = -1, log = "A porter with arms like tree trunks pushed the chilli paste towards you without being asked and told you the worst Gate he'd ever carried in. It was very funny. Most of them are, at two in the morning." } },
			{ label = "Order what the E-ranks are having", result = { vitality = 2, money = -1, log = "The E-ranks knew. It was the best thing you've ever eaten, and it cost less than a coffee in Gangnam." } },
			{ label = "Just watch", result = { intelligence = 1, sanity = 1, log = "Nobody talked about the Gates at all. They talked about rent, and football, and somebody's daughter's exam. That was the whole point of the place, you realised." } },
		},
	},
	{
		id = "wl_st_lost_child", title = "Separated at the Cordon", weight = 3, once = true, tags = { "people" },
		when = { minAge = 15, minYear = 2 },
		text = "At the edge of a cordon, in the crowd being moved back by the police, a small boy is standing absolutely still with a toy sword in his hand, not crying, very carefully not crying. His mother was on the other side of the tape when the crowd moved. He's fine. He's just lost.",
		choices = {
			{ label = "Kneel down and ask his name", result = { charisma = 2, sanity = 3, log = "His name was Joon and he was a Hunter, he said, an S-rank. You agreed he was. You walked him round the edge of the cordon, holding the sword, until a woman ran at you both and lifted him off the ground." } },
			{ label = "Take him to an officer", result = { charisma = 1, sanity = 1, log = "The officer had a radio and a lost-children list and a lollipop. His mother was found in four minutes. He waved his sword at you from her arms." } },
			{ label = "Shout for his mother", result = { charisma = 1, log = "You shouted until half the crowd was shouting, and she came pushing through, and he finally cried, from relief, now that he was allowed to." } },
		},
	},
	{
		id = "wl_st_anniversary", title = "The Anniversary", weight = 3, cooldown = 5, tags = { "people" },
		when = { minAge = 8, minYear = 2 },
		text = {
			"It's the anniversary of the first Gates. At noon the whole city stops for a minute: buses pull over, the market falls silent, a siren sounds once, long and low, the only time it's ever sounded for anything but a Gate.",
			"The anniversary of the first Gates. At dusk people bring cheap crystals to the memorial walls, the kind that glow for one night, and by nightfall every wall in the city is lit blue from end to end.",
		},
		codex = "lx_history_memorials",
		result = { sanity = 2, willpower = 1, log = {
			"You stood still for the minute. A man beside you held his hat. A child asked what it was for, and her father didn't know how to answer.",
			"You left a crystal at the wall. It was still glowing when you walked past at midnight, among thousands of others, like a river.",
			"You forgot what day it was until the siren, and then you didn't forget anything for the rest of the afternoon.",
			"You noticed that every year there are more crystals at the wall, and that every year you know more of the people leaving them.",
		} },
	},
	{
		id = "wl_st_snow_gate", title = "A Gate in the Snow", weight = 2, once = true, tags = { "people" },
		when = { minAge = 6, minYear = 2 },
		text = "First snow, and a Gate opens in the middle of the park while it's still falling: a slow blue whirlpool turning in a white field, snowflakes drifting into it and vanishing. It measures E. Raid team on the way. The whole street is at its windows, very quiet.",
		choices = {
			{ label = "Watch it from the window", result = { sanity = 2, log = "It was the most beautiful thing you'd ever seen, and you knew that you weren't supposed to think so, and you did anyway." } },
			{ label = "Take a photograph", result = { charisma = 1, log = "The photograph won a local prize the next year. You never quite managed to explain to the judges why it made you feel so cold." } },
			{ label = "Close the curtains", result = { willpower = 1, log = "You closed the curtains and made tea. When you opened them again the raid team had been and gone, and the park was all footprints." } },
		},
	},
	{
		id = "wl_st_poster_double", title = "Your Face on a Poster", weight = 1, once = true, rare = true, tags = { "strange" },
		when = { minAge = 16, minYear = 4 },
		text = "On a guild's recruitment poster at the bus stop, the model in the gleaming armour (CAN YOU ANSWER THE CALL?) looks exactly like you. Not a little like you: exactly. The same mouth, the same eyebrow. Your friends have started sending you photographs of it from all over the city.",
		choices = {
			{ label = "Find out who the model is", clash = chk("intelligence", 2, 5, 3, "A guild's marketing office"),
				win = { charisma = 1, sanity = 3, log = "A stock photograph, it turned out, of a man in another country who had never heard of a Gate until the photograph was taken. You wrote to him. He wrote back. You've been writing for years." },
				lose = { log = "The guild's marketing office would neither confirm nor deny. The poster stayed up for a year. You started taking a different bus." } },
			{ label = "Pose next to it", result = { charisma = 2, sanity = 2, log = "The photograph of you both, you in your coat and you in your armour, went round the whole city. Strangers called you by the slogan for months." } },
			{ label = "Stare at it, unsettled", result = { sanity = -1, log = "You stared at it until the bus came, and then on the bus you stared at your own reflection, and wondered." } },
		},
	},
	{
		id = "wl_st_delivery", title = "The Delivery Rider", weight = 2, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 3 },
		text = "Your food arrives forty minutes late and absolutely perfect, and the delivery rider is breathing hard and grinning. 'Gate on the main road,' he says. 'Went round it. Round a second one. Through a car park. Still hot?' It is. He checks.",
		choices = {
			{ label = "Tip him well", requires = { min = { money = 1 } }, result = { money = -1, sanity = 2, charisma = 1, log = "He saluted with the receipt. 'Thirty-one Gates this year,' he said, 'and I've never lost a soup.'" } },
			{ label = "Ask how he does it", result = { intelligence = 1, log = "He showed you a map on his phone with every Gate he'd ever ridden round marked in red. 'The riders share it,' he said. 'The Association's map is slower.'" } },
			{ label = "Thank him and eat", result = { sanity = 1, log = "It was still hot. You don't know how. You've never complained about a late delivery since." } },
		},
	},
})
