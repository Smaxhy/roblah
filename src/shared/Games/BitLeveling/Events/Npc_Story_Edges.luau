--[[
	THEIR STORIES: AT THE EDGES (ORIGINAL GAME CONTENT). Rogues, the people who stand up to the
	guilds, a physicist with a dangerous model, and two Hunters on the other side of the world.

		Gangmin Ki       an unlicensed C-rank's crew, an unreported Gate near a school, and a
		                 second licence (a rogue Hunter's redemption)
		Seri Pang        the mana-crystal black market, a ledger of buyers, and a deal
		Hyeonu Eun       a lawyer suing a guild for a porter's death, and the settlement offer
		Wei Zhao         a physicist's model of a crystal core, and who should have it
		Marisol Vega     a Los Angeles Ranger who maps Gates from the air, grounded
		Tobias Greene    a Tanker who holds New York's subway tunnels, and his daughter's question

	Built with Events/Npc_Kit.luau. Children are never in danger on the page: the Gate near the
	school in Gangmin's story is cleared, or the school is emptied, before anyone is hurt.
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

-- ── Gangmin Ki: a second licence ─────────────────────────────────────────────
add(K.story("npc_gangmin_ki", {
	{
		key = "1", title = "Warehouse Guy",
		text = "<N> is selling crystals out of a car boot in Garibong, cheap, to people who can't afford the collection point's prices. When he sees you he doesn't run. 'You going to report me?' he asks. 'Half this street heats its rooms with these.'",
		choices = {
			{ label = "Report him", result = { cold = true, setFlags = { "@reported" }, next = "2", log = "You reported him. A Surveillance car came the next day. He was gone. The street remembered your face." } },
			{ label = "Buy some and keep quiet", result = { money = -1, close = true, next = "2", log = "He threw in an extra one. 'For your heater,' he said, and winked." } },
			{ label = "Ask him why he won't get a licence", clash = chk("charisma", 2, 6, 3, "A rogue's pride"),
				win = { close = true, setFlags = { "@asked" }, next = "2", log = "'Licence fees, guild contracts, and an Association that never posted a single Gate in Garibong until a break did,' he said. 'Why would I?' You didn't have an answer. He liked that you tried." },
				lose = { next = "2", log = "'Because,' he said, and shut the boot." } },
		},
	},
	{
		key = "2", title = "The Crew's Gate", tags = { "people", "story", "danger" },
		text = "<N>'s crew has found an unreported D-rank Gate in the boiler room of a primary school, on a Sunday. The plan is to raid it tonight, quietly, and take the crystals before anyone files a report. <N> is standing in the school car park, not moving. 'It's a school,' he keeps saying.",
		choices = {
			{ label = "Tell him to report it", clash = chk("charisma", 2, 7, 3, "A crew that wants its pay"),
				win = { close = true, setFlags = { "@reported_gate" }, next = { { "3", 1 }, { "3r", 1 } }, log = "He called the branch himself, from a phone box, and gave the location and hung up. The crew was furious. The Association cleared it on Monday morning before the bell." },
				lose = { setFlags = { "@crew_went" }, next = { { "3", 1 }, { "3r", 1 } }, log = "The crew went in that night without him. They didn't clear it. They woke it up." } },
			{ label = "Clear it with him tonight, then report it", hint = "A D-rank Gate. It's illegal without the rights.", requires = { form = HUNTERS }, clash = mon(2, 0.9, "A D-rank in a school boiler room"),
				win = { close = true, strength = 2, setFlags = { "@reported_gate" }, next = { { "3", 1 }, { "3r", 1 } }, log = "You cleared it by two in the morning and he called it in from the car park. The crew got nothing. The school got Monday." },
				lose = { vitality = hurt(2, 0.6), setFlags = { "@crew_went" }, next = { { "3", 1 }, { "3r", 1 } }, log = "You didn't clear it. You got out. He made the call, too late to stop his crew going back in." } },
		},
	},
	{
		key = "3", title = "Monday Morning", tags = { "people", "story", "danger" },
		when = { flags = { "@crew_went" } },
		text = "Monday morning. The Gate in the school boiler room is unstable after a botched raid, and the first children are arriving at the gate. <N> is already there, standing between the boiler room door and the playground, a C-rank with no licence and nothing to gain.",
		choices = {
			{ label = "Clear the school with him", clash = chk("charisma", 2, 6, 3, "Three hundred children arriving for school"),
				win = { close = true, charisma = 2, setFlags = { "@hero" }, next = { "4", 1 }, log = "You turned every child round at the gate and walked them to the church hall. <N> held the boiler room door until the response team came. Nobody was hurt. A teacher took his photo." },
				lose = { setFlags = { "@hero" }, next = { "4", 1 }, log = "It was chaos at the gate, but the teachers knew the drill. Every child was out in four minutes. <N> held the door." } },
			{ label = "Go into the boiler room with him", hint = "An unstable D-rank.", requires = { form = HUNTERS }, clash = mon(2, 1.1, "An unstable D-rank Gate"),
				win = { close = true, strength = 2, setFlags = { "@hero" }, next = { "4", 1 }, log = "You closed it from inside before the bell went. <N> sat on the boiler and laughed until the response team arrived to arrest him." },
				lose = { vitality = hurt(2, 0.8), setFlags = { "@hero" }, next = { "4", 1 }, log = "You went down in the boiler room. He dragged you out and went back in alone. It closed. He came out." } },
		},
	},
	{
		key = "4", title = "The Licence",
		text = "<N> is sitting in the Surveillance Team's interview room with his hands on the table. The teacher's photo was on the news. He can take a fine, two years' community raids and a licence, or he can walk out of the side door the agent has very deliberately left unlocked.",
		choices = {
			{ label = "Tell him to sign", clash = chk("charisma", 2, 6, 3, "A man who's never signed anything"),
				win = { close = true, sanity = 4, setFlags = { "@licensed" }, log = "He signed. Two years of public raids in Garibong, the first ever posted there. His sister came to the licensing ceremony and found out he doesn't work in a warehouse. She hit him with her bag. Then she cried.", codex = "lx_hunter_law" },
				lose = { gone = true, log = "He looked at the unlocked door for a long time. Then he walked through it. The crystals still turn up on doorsteps in Garibong, in winter." } },
			{ label = "Tell him it's his choice", result = { close = true, setFlags = { "@licensed" }, log = "He signed, because you hadn't told him to. 'Second licence,' he said, holding it up. 'First one, technically.'" } },
		},
	},
	{
		key = "3r", title = "The Car Park",
		when = { flags = { "@reported_gate" } },
		text = "A message from a number you don't know: 'Crew kicked me out. Worth it. School was fine. Am I an idiot?' It's <N>.",
		choices = {
			{ label = "Tell him to come and get a licence", clash = chk("charisma", 2, 6, 3, "A rogue with no crew"),
				win = { close = true, setFlags = { "@licensed" }, sanity = 3, log = "He did. The licensing clerk asked why now. He said, 'A boiler room.' She stamped it straight.", codex = "lx_hunter_law" },
				lose = { close = true, log = "'Maybe,' he wrote. 'One day.' He still sends you a message every time a Gate opens near a school, just a location, so you can call it in." } },
		},
	},
}, { after = {
	text = "A young man is fixing a primary school's boiler on a Sunday, whistling, his little sister doing homework on the steps outside. When the caretaker tries to pay him, he waves it off. 'It's a school,' he says.",
	hello = "Ask if he does other jobs",
	helloLog = "'For people who can't afford the big companies, yeah,' he said, and gave you a number. You've used it twice. He never charges enough.",
} }))
-- ── Seri Pang: the black market ──────────────────────────────────────────────
add(K.story("npc_seri_pang", {
	{
		key = "1", title = "Buying or Selling",
		text = "<N> meets you in a warehouse office in Incheon that smells of coffee and cardboard. She'll buy any crystals you have for a third over the collection point's price, no paperwork, cash. 'It's not stealing,' she says. 'It's skipping the middleman. I'm the new middleman.'",
		choices = {
			{ label = "Sell her a few", requires = { form = HUNTERS }, result = { money = { 4, 10 }, setFlags = { "@sold" }, next = "2", log = "She counted it out twice, in front of you, exactly. 'Honest thieves,' she said, 'are the only kind worth doing business with.'" } },
			{ label = "Ask who she sells to", clash = chk("intelligence", 2, 7, 3, "A very careful businesswoman"),
				win = { close = true, setFlags = { "@ledger" }, next = "2", log = "She showed you one page of a ledger. Three names on it were guilds you see on billboards. 'Everyone buys from me,' she said. 'Some of them just use a nicer envelope.'" },
				lose = { next = "2", log = "'People,' she said, smiling. 'Lots of people.'" } },
			{ label = "Walk out", result = { next = "2", log = "'The door's always open,' she called after you. 'Literally. The lock's broken.'" } },
		},
	},
	{
		key = "2", title = "The Ledger",
		text = "<N> calls you at midnight. Someone has started buying up her suppliers and threatening the rest, and she thinks it's one of the guilds in her ledger, cleaning up before anyone looks. She wants somebody to hold a copy of the ledger 'in case I fall off a pier'.",
		choices = {
			{ label = "Hold the copy", result = { close = true, setFlags = { "@copy" }, next = { "3", 1 }, log = "A memory card in an envelope, in a book on your shelf. You know exactly which book. You don't sleep well for a while." } },
			{ label = "Tell her to take it to the Surveillance Team", clash = chk("charisma", 2, 8, 3, "A woman who hates the Association"),
				win = { close = true, setFlags = { "@deal" }, next = { "3", 1 }, log = "'They struck me off,' she said. 'Now they want my help?' Then: 'Will they give me immunity?' That was a yes." },
				lose = { next = { "3", 1 }, log = "She hung up. She called back an hour later and said, 'Maybe.'" } },
		},
	},
	{
		key = "3", title = "The Raid", tags = { "people", "story", "danger" },
		text = "The Surveillance Team raids <N>'s warehouse at dawn, and so, ten minutes later, do four Hunters who aren't from the Surveillance Team. She's in the back office with the original ledger and a window that's too small to climb out of.",
		choices = {
			{ label = "Get her out the back", hint = "Hunters, C to B.", requires = { form = HUNTERS }, clash = mon(4, 0.6, "Four Hunters who want the ledger"),
				win = { close = true, strength = 2, setFlags = { "@alive" }, next = { "4", 1 }, log = "You went through the loading bay and out over the containers. She held the ledger against her chest the whole way and swore at you lovingly." },
				lose = { vitality = hurt(4, 0.4), setFlags = { "@alive" }, next = { "4", 1 }, log = "They caught you on the loading bay. The Surveillance Team caught them. She got away with the ledger, and came to see you in hospital, which she said was 'bad for business'." } },
			{ label = "Tell the Surveillance Team which office she's in", result = { setFlags = { "@alive" }, next = { "4", 1 }, log = "They reached her first. She was furious at you for exactly a day, and then she realised the other four were the ones from the ledger." } },
		},
	},
	{
		key = "4", title = "The Deal",
		text = "<N> has the ledger, and two offers: immunity from the Association if she testifies about every guild in it, or a lot of money from one of those guilds if she burns it and leaves the country.",
		choices = {
			{ label = "Tell her to testify", clash = chk("charisma", 2, 7, 3, "A very large amount of money"),
				win = { close = true, sanity = 5, setFlags = { "@testified" }, log = "She testified for nine days. Three guilds were fined, one lost its licence, and the collection point's prices came down a third. She got a job, later, auditing crystal sales for the Association. She thinks it's very funny.", codex = "lx_orgs_black_market" },
				lose = { gone = true, money = { 2, 6 }, log = "She took the money. She sent you a postcard from somewhere warm, and a share of it, which you didn't ask for and couldn't give back." } },
			{ label = "Tell her it's her choice", result = { gone = true, log = "She chose the money, and the warm place, and sent you a card every year. On the back of the last one: 'I kept a copy. Obviously.'" } },
		},
	},
}, { after = {
	text = "A sharp young accountant is arguing with a market trader about the price of dried squid, and winning, by doing sums out loud faster than he can. She buys the squid, then gives half of it to the old woman at the next stall.",
	hello = "Ask her to do your taxes",
	helloLog = "'Honest people are the hardest clients,' she said, and gave you her card. It just said 'Pang: numbers'.",
} }))

-- ── Hyeonu Eun: the porters' case ────────────────────────────────────────────
add(K.story("npc_hyeonu_eun", {
	{
		key = "1", title = "Read Your Contract",
		text = "<N> hands you your own contract back with eleven things circled in red. 'This one says the guild isn't liable if you're hurt below the third chamber. This one says your family gets nothing if you die on a Gate rated under your rank.' He's furious on your behalf, very calmly.",
		choices = {
			{ label = "Ask him to fight it", clash = chk("intelligence", 2, 6, 3, "Eleven red circles"),
				win = { close = true, money = { 1, 4 }, intelligence = 1, next = "2", log = "He wrote one letter. The guild rewrote the contract for every porter on its books. You owe him a dinner. He refuses the dinner." },
				lose = { close = true, next = "2", log = "The guild wouldn't budge. He told you which jobs not to take. That was worth more." } },
			{ label = "Ask him why he does this", result = { close = true, next = "2", log = "'My cousin,' he said. 'A porter. Hurt on a raid. The guild said it wasn't their problem. I decided it was mine.'" } },
		},
	},
	{
		key = "2", title = "The Case",
		text = "<N> is suing a guild for a porter's death: a nineteen-year-old sent into the third chamber of a C-rank with no Tanker in front of him. The guild has nine lawyers. <N> has the boy's mother, a stack of shift logs, and no witness who saw the order given.",
		choices = {
			{ label = "Find a witness", clash = chk("charisma", 2, 7, 3, "Porters who need the work"),
				win = { close = true, setFlags = { "@witness" }, next = { "3", 1 }, log = "A crew lead who'd since left the guild. She'd heard the order. 'I should have said something then,' she said. 'I'm saying it now.'" },
				lose = { next = { "3", 1 }, log = "Nobody would say it on the record. <N> said the logs might be enough. He didn't sound sure." } },
			{ label = "Testify about what porters face", result = { close = true, setFlags = { "@witness" }, next = { "3", 1 }, log = "You told the court what the third chamber is like without a Tanker. The guild's lawyer asked if you had a grudge. You said yes: against people who send nineteen-year-olds in alone." } },
		},
	},
	{
		key = "3", title = "The Offer",
		text = "The guild has offered to settle: a large sum for the boy's mother, on condition of a gag clause. Nobody can ever say what happened. <N> has to put it to her, and he's asked you to be there, because she trusts you.",
		choices = {
			{ label = "Tell her it's her choice, and you'll back either", result = { close = true, next = { "4", 1 }, log = "She held the offer for a long time. Then she said, 'He'd want them to say it.' She refused." } },
			{ label = "Tell her to take the money", result = { setFlags = { "@settled" }, next = { "4", 1 }, log = "She took it. She bought a flat with a window that gets the morning sun. She never said what happened. She didn't have to; everyone in Guro knew." } },
		},
	},
	{
		key = "4", title = "The Verdict",
		text = "The verdict.",
		choices = {
			{ label = "Hear it", requires = { notFlags = { "@settled" }, flags = { "@witness" } }, result = { close = true, sanity = 5, log = "Liable. The judge read out the order, word for word, and the guild's name, and the boy's. <N> didn't smile until he was outside. Then he couldn't stop.", codex = "lx_hunter_law" } },
			{ label = "Hear it", requires = { notFlags = { "@settled", "@witness" } }, result = { close = true, sanity = 1, log = "Not liable, on the evidence. <N> wrote down what he should have argued, and the next case, he argued it, and won." } },
			{ label = "Hear it", requires = { flags = { "@settled" } }, result = { close = true, sanity = 2, log = "There was no verdict: the case was settled. <N> started a fund for porters' families with his fee. He named it after the boy, which the gag clause didn't forbid." } },
		},
	},
}, { after = {
	text = "A young lawyer at a free legal clinic is reading a factory worker's contract with a red pen and an expression of quiet fury. 'This,' he says, circling something, 'is not allowed.' The worker looks like someone has handed her a key.",
	hello = "Ask if he takes walk-ins",
	helloLog = "'Always,' he said. 'Bring the contract. Bring a red pen.' You walked out with eleven circles on yours, and a feeling of being on the right side of something.",
} }))

-- ── Wei Zhao: the core ───────────────────────────────────────────────────────
add(K.story("npc_wei_zhao", {
	{
		key = "1", title = "The Seminar",
		text = "A seminar room at a Seoul university, forty chairs, and you. <N> gives the whole talk anyway: magic crystals store energy, cores store vastly more, and nobody understands how. At the end she asks you, the only audience, whether you have questions. 'Please,' she adds, 'have questions.'",
		choices = {
			{ label = "Ask the question nobody asks", clash = chk("intelligence", 2, 6, 3, "Mana physics"),
				win = { close = true, intelligence = 2, next = "2", log = "'Why doesn't a core leak?' She went pale with joy. 'Nobody,' she said, 'has ever asked me that.' You talked until the cleaners came." },
				lose = { close = true, next = "2", log = "Your question was bad. She answered it beautifully anyway, and thanked you for coming, twice." } },
			{ label = "Say it was the best seminar you've been to", result = { close = true, next = "2", log = "'It was the only one you've been to,' she said. 'But thank you.'" } },
		},
	},
	{
		key = "2", title = "The Model",
		text = "<N> has built a mathematical model of how a crystal core holds its charge. If it's right, it's the first step to using cores for power on a city scale. Her government has asked for a copy. So, discreetly, has a guild. She hasn't sent anyone anything.",
		choices = {
			{ label = "Tell her to publish it openly", clash = chk("charisma", 2, 7, 3, "A physicist's caution"),
				win = { close = true, setFlags = { "@open" }, next = { "3", 1 }, log = "'Everyone, then,' she said. 'Or no one.' She started writing it up for an open journal." },
				lose = { next = { "3", 1 }, log = "'Not yet,' she said. 'Not until I'm sure it doesn't do something terrible.'" } },
			{ label = "Tell her to test it first", result = { close = true, setFlags = { "@test" }, next = { "3", 1 }, log = "'Yes,' she said, relieved. 'Yes, test first.' She booked the shielded lab." } },
		},
	},
	{
		key = "3", title = "The Shielded Lab", tags = { "people", "story", "danger" },
		text = "<N>'s first test of the model on a real core, in the university's shielded lab. The charge readings climb past the model's prediction, then past the shielding's rating. The core begins to hum in a way that makes your teeth ache.",
		choices = {
			{ label = "Get everyone out of the building", clash = chk("charisma", 2, 6, 3, "A building full of researchers"),
				win = { close = true, setFlags = { "@safe" }, next = { "4", 1 }, log = "The building was empty in six minutes. The core cracked, harmlessly, into a shielded room with nobody in it. <N> stood on the lawn with her notebook, writing furiously." },
				lose = { vitality = { -12, -4 }, setFlags = { "@safe" }, next = { "4", 1 }, log = "You were the last out and the crack of the core knocked you flat in the corridor. You were fine, mostly. Nobody else was hurt." } },
			{ label = "Help her shut it down", clash = chk("intelligence", 2, 8, 3, "A core past its rating"),
				win = { close = true, intelligence = 3, setFlags = { "@safe", "@data" }, next = { "4", 1 }, log = "You drained the charge into the shielding together, exactly as the model said you could. It worked. She stared at the readings and said, 'Then I was half right.'" },
				lose = { vitality = { -16, -6 }, condition = "burns", setFlags = { "@safe" }, next = { "4", 1 }, log = "It cracked as you reached the switch. Your hands were burned. Hers too. Nobody else was in the room." } },
		},
	},
	{
		key = "4", title = "Half Right",
		text = "<N> has rewritten the model. It's half right, which in her field is a triumph. Now she has to decide who to give it to.",
		choices = {
			{ label = "Tell her to publish it for everyone", result = { close = true, sanity = 4, setFlags = { "@published" }, log = "Every country, every lab, the same day. Her government was very unhappy for a month. The rest of the world wrote her letters.", codex = "lx_gates_science" } },
			{ label = "Tell her to give it to the Association first, for safety rules", result = { close = true, sanity = 3, log = "The Association wrote the first safety standard for core research from her model. Then she published. The labs that read it first had rules waiting." } },
		},
	},
}, { after = {
	text = "A physicist is giving a public lecture on batteries to an almost empty hall, with enormous enthusiasm. At the end she asks if anyone has questions. 'Please,' she adds, 'have questions.'",
	hello = "Ask why batteries don't leak",
	helloLog = "She went pale with joy. You stayed an hour. You still don't understand batteries. You understood her completely.",
} }))

-- ── Marisol Vega: the coast map ──────────────────────────────────────────────
add(K.story("npc_marisol_vega", {
	{
		key = "1", title = "From Above",
		text = "Five thousand feet over the California coast in a small plane that smells of oil, and <N> is pointing at the sea. 'There,' she says. A faint blue swirl on the water a mile offshore: a Gate, opened over the sea, where no fishing boat will see it until it's too late.",
		choices = {
			{ label = "Mark it on her map", result = { close = true, intelligence = 1, next = "2", log = "You marked it. She radioed it in. The coastguard closed the lane by lunchtime. 'That's the job,' she said, grinning." } },
			{ label = "Ask how she sees it", result = { close = true, next = "2", log = "'Mana looks like heat haze from up here,' she said. 'Everyone else sees water. I see a shimmer.'" } },
		},
	},
	{
		key = "2", title = "Grounded",
		text = "<N>'s plane came down hard in fog on a coastal road. She walked away; the plane didn't. Pacific Salvage has grounded her for a year, and her map, every Gate on the West Coast since the dragon, has a hundred-mile gap in it.",
		choices = {
			{ label = "Help her fill the gap from the ground", clash = chk("agility", 2, 6, 3, "A hundred miles of coast"),
				win = { close = true, agility = 2, next = { "3", 1 }, log = "Weekends on the cliffs with binoculars and her old flight logs. You found six Gates nobody had on record. She cried on a beach near Malibu." },
				lose = { close = true, next = { "3", 1 }, log = "You found two. She said two was two more than the map had." } },
			{ label = "Visit her while she's grounded", result = { close = true, sanity = 2, next = { "3", 1 }, log = "She was the worst patient in California. You played cards with her every evening and lost on purpose." } },
		},
	},
	{
		key = "3", title = "Back in the Air",
		text = "<N> is cleared to fly again. Her first flight back, she asks you to come. Halfway up the coast the instruments start to drift, which they do near Gates, and she sees something on the water she's never seen before: three Gates in a line.",
		tags = { "people", "story", "danger" },
		choices = {
			{ label = "Keep her calm and mark them", clash = chk("willpower", 2, 6, 3, "A small plane and drifting instruments"),
				win = { close = true, willpower = 2, next = { "4", 1 }, log = "You read the coordinates off the map by hand while the instruments spun. She radioed all three in. The coastguard said it was the first time anyone had seen a line." },
				lose = { next = { "4", 1 }, log = "You lost one of the coordinates. She remembered it. She always remembers." } },
			{ label = "Tell her to turn back", result = { next = { "4", 1 }, log = "She turned back, and radioed them in from the airfield. Two were confirmed by boat. The third was gone when they got there." } },
		},
	},
	{
		key = "4", title = "The Map in the Museum",
		text = "<N>'s map of the West Coast, every Gate since the first year, is on the wall of a museum in Los Angeles. She sends you a photograph of it. In the corner, in small writing, there's a line in a different hand: yours, marking the first Gate you saw from the air.",
		result = { close = true, sanity = 5, log = "She'd written on the back: 'The gap is filled. Blue skies.'" },
	},
}, { after = {
	text = "A crop-duster pilot is drinking coffee at a tiny airfield in California, staring out to sea at nothing, smiling. 'You ever look at the water,' she says to nobody, 'and feel like it's hiding something?'",
	hello = "Say you know the feeling",
	helloLog = "She laughed and offered you a ride. You said yes. The coast was beautiful and ordinary and you looked for something on the water the whole time.",
} }))

-- ── Tobias Greene: the tunnels ───────────────────────────────────────────────
add(K.story("npc_tobias_greene", {
	{
		key = "1", title = "Mind the Gap",
		text = "A Gate has opened in a subway tunnel under Midtown, two hundred metres from a crowded platform. <N> is standing in the tunnel mouth with his shield up, alone, while the station staff clear the platform. 'Nothing gets to the platform,' he says to you, without turning. 'You help with the people.'",
		choices = {
			{ label = "Clear the platform", clash = chk("charisma", 2, 6, 3, "A rush-hour platform"),
				win = { close = true, charisma = 2, next = "2", log = "You got four hundred people up the stairs in six minutes. Behind you, nothing got past <N>." },
				lose = { next = "2", log = "It was slow and loud and somebody lost a shoe. Everyone got out. Nothing got past him." } },
			{ label = "Stand beside him", hint = "A C-rank tunnel Gate.", requires = { form = HUNTERS }, clash = mon(3, 0.85, "A C-rank tunnel Gate"),
				win = { close = true, strength = 2, next = "2", log = "Two shields in a tunnel mouth. Nothing got past either of you. He bought you a hot dog afterwards and wouldn't let you pay." },
				lose = { vitality = hurt(3, 0.55), next = "2", log = "You went down in the tunnel. He stood over you. Nothing got past him." } },
		},
	},
	{
		key = "2", title = "The Science Fair",
		text = "<N>'s daughter, eleven, has chosen her science fair project: 'Why do Gates like tunnels?' She has a hypothesis, a lot of string, and a father who keeps saying he doesn't know. He asks you to help her, because 'you ask good questions'.",
		choices = {
			{ label = "Help her with the data", clash = chk("intelligence", 2, 5, 3, "Eleven years old and very determined"),
				win = { close = true, intelligence = 1, next = { "3", 1 }, log = "She mapped every subway Gate in the city on a poster with red string. She won second place. The judges asked her for a copy." },
				lose = { close = true, next = { "3", 1 }, log = "The string got tangled. She won a prize for 'effort'. She was furious. It was a very good poster." } },
			{ label = "Tell her the honest answer", result = { close = true, next = { "3", 1 }, log = "'Nobody knows,' you said. She looked delighted. 'Then I can find out,' she said. <N> looked at you over her head like you'd given her something." } },
		},
	},
	{
		key = "3", title = "Upstairs",
		text = "Hudson Line has offered <N> a desk: tunnel safety coordinator, regular hours, no more standing in the dark. His daughter wants him to take it. He wants to, and he doesn't. 'Who stands in the tunnel,' he asks you, 'if I'm upstairs?'",
		choices = {
			{ label = "Tell him to take the desk and train the next ones", clash = chk("charisma", 2, 6, 3, "A man who's always been the wall"),
				win = { close = true, setFlags = { "@desk" }, next = { "4", 1 }, log = "He took it. He trains Tankers now, in a disused tunnel under Brooklyn. He still stands in front of them, the first time each one goes in." },
				lose = { setFlags = { "@tunnel" }, next = { "4", 1 }, log = "He turned it down. 'Not yet,' he said. His daughter didn't speak to him for a week." } },
			{ label = "Tell him to stay in the tunnels", result = { setFlags = { "@tunnel" }, next = { "4", 1 }, log = "He stayed. His daughter put a photo of him in his shield's inside strap, so he'd see it every time." } },
		},
	},
	{
		key = "4", title = "The Long Tunnel", tags = { "people", "story", "danger" },
		text = "A B-rank Gate breaks in the tunnel under the river, with a train stopped in it. <N> is on the radio, calm, the way he always is.",
		choices = {
			{ label = "Listen", requires = { flags = { "@desk" } }, result = { close = true, sanity = 4, log = "He was coordinating from upstairs, and the four Tankers he'd trained held the tunnel for twenty minutes while the train was walked out. Every passenger got home. So did they.", codex = "lx_orgs_abroad_guilds" } },
			{ label = "Listen", requires = { flags = { "@tunnel" } }, clash = chk("luck", 2, 6, 3, "Twenty minutes in a tunnel"),
				win = { close = true, sanity = 4, log = "He held the tunnel for twenty minutes alone while the train was walked out. He came up the stairs at the end with his shield dented and his daughter's photo still in the strap." },
				lose = { gone = true, sanity = -6, condition = "grief", log = "He held it until the last passenger was out. He didn't come up the stairs. His daughter wrote her next science project about him. It won first place." } },
		},
	},
}, { after = {
	text = "A transit worker in an orange vest is helping an old woman with a heavy bag up the subway stairs in New York, steady as a wall. At the top his daughter is waiting with a science fair poster covered in red string.",
	hello = "Ask about the poster",
	helloLog = "'Why trains run late,' she said, very seriously. 'Nobody knows.' Her father looked at you over her head and smiled, as if you'd both said something important.",
} }))

return out
