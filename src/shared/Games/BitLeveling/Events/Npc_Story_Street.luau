--[[
	THEIR STORIES: THE STREET (ORIGINAL GAME CONTENT). The people the Gate world runs on:
	miners, reporters, smiths, cooks, old Hunters and the strays.

		Gisoo Do        twelve years an E-rank crew chief, a cave-in, and a son who wants the job
		Jisoo Chae      a reporter, porters' deaths filed as resignations, and a dangerous story
		Seongjin Gu     a smith who forges with Gate ore, the black-market ore, and the blade in the case
		Yongho Kang     a restaurant that serves Gate-beast meat, cooked safe, and a bad supplier
		Kwangmin Sim    an old C-rank who teaches the sword in a basement: his last stand
		Okhee Mun       a retired archer whose pigeons come home before a Gate opens: her legacy
		Bora Kook       a vet for the animals that wander out of Gates, and the one that picks you

	Built with Events/Npc_Kit.luau. Gate-beast meat, creatures from Gates that aren't monsters,
	and pigeons that sense Gates are this game's own inventions, NOT canon.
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

-- ── Gisoo Do: the crew chief ─────────────────────────────────────────────────
add(K.story("npc_gisoo_do", {
	{
		key = "1", title = "The Ringing Vein",
		text = "Inside a cleared D-rank, lamps only, every phone dead. <N> puts your hand flat on the rock and taps it with his pick. 'Hear that? Dull.' He moves your hand a metre left and taps again, and the rock rings like a bell. 'Crystal,' he says. 'Twelve years, and it still makes me smile.'",
		choices = {
			{ label = "Learn to listen", clash = chk("willpower", 2, 5, 3, "A wall of rock that all sounds the same"),
				win = { close = true, intelligence = 1, money = { 1, 3 }, next = "2", log = "By the end of the shift you found a vein yourself. He bought you a hotteok and told the whole crew." },
				lose = { close = true, next = "2", log = "It all sounded dull to you. He laughed and said it took him two years." } },
			{ label = "Carry the crates instead", result = { strength = 1, next = "2", log = "You carried. He listened. The crew filled forty crates." } },
		},
	},
	{
		key = "2", title = "Cave-In", tags = { "people", "story", "danger" },
		text = "The roof of a mining chamber comes down in a C-rank Gate an hour before it's due to close. Four miners are behind the fall, and <N> is already digging with his hands. No machines work in here. The Gate's clock is the only clock that matters.",
		choices = {
			{ label = "Dig with him", clash = chk("vitality", 2, 8, 3, "A wall of fallen rock and a closing Gate"),
				win = { close = true, vitality = 2, strength = 2, next = { "3", 1 }, log = "Forty minutes. You reached them with eleven to spare. All four walked out, and the Gate folded shut behind the last crate." },
				lose = { vitality = { -20, -8 }, condition = "broken_arm", next = { "3", 1 }, cause = "Killed in a cave-in inside a Gate", log = "A second fall caught your arm. <N> and the crew got them out anyway, with six minutes left." } },
			{ label = "Keep the trapped crew calm through the rocks", clash = chk("willpower", 2, 6, 3, "Four frightened miners in the dark"),
				win = { close = true, willpower = 2, next = { "3", 1 }, log = "You talked to them the whole time, through a gap the size of a fist: their kids, the baseball, anything. They didn't panic. That's why they had air." },
				lose = { next = { "3", 1 }, log = "One of them panicked and used a lot of air shouting. They all came out, grey and gasping." } },
		},
	},
	{
		key = "3", title = "Eleven Times No",
		text = "<N>'s son turns eighteen this spring, and he's told his father for the twelfth time that he's going to be a porter. <N> asks you, very stiffly, whether you'd talk to the boy. Or to him. He isn't sure which.",
		choices = {
			{ label = "Talk to the son", clash = chk("charisma", 2, 6, 3, "An eighteen-year-old's certainty"),
				win = { close = true, setFlags = { "@school" }, next = { "4", 1 }, log = "You told him what porter work is really like: the dark, the weight, the hour before the Gate closes. He listened. He's applying to an engineering course. He wants to build the machines that work inside." },
				lose = { setFlags = { "@porter" }, next = { "4", 1 }, log = "He signed with Red Kite the week of his birthday. His father put him on his own crew, where he could watch him." } },
			{ label = "Talk to <N>", clash = chk("charisma", 2, 7, 3, "Twelve years of worry"),
				win = { close = true, setFlags = { "@porter" }, next = { "4", 1 }, log = "'He's you,' you said. 'He's going to do it anyway. Better he learns it from you.' <N> took his son onto his own crew, and taught him to listen to the rock." },
				lose = { next = { "4", 1 }, log = "'Thirteen times no,' he said. The boy did it anyway." } },
		},
	},
	{
		key = "4", title = "The Last Shift",
		text = "<N>'s last shift before he retires. The whole crew has come in on their day off. At the end of it, at the mouth of the Gate, he hands you his old pick, the handle worn smooth where his hands went for twelve years.",
		choices = {
			{ label = "Take it", result = { close = true, sanity = 6, strength = 1, log = "'For listening,' he said. The crew clapped. You hung it on your wall, and sometimes you tap it, and it rings.", codex = "lx_life_collection" } },
			{ label = "Ask him to keep it for his son", requires = { flags = { "@porter" } }, result = { close = true, sanity = 7, log = "He looked at you for a long time and then handed it to the boy, who held it like it might break. 'Listen to the rock,' <N> said. That was the whole speech." } },
		},
	},
}, { after = {
	text = "A retired coal miner is teaching his grandson to skim stones on the river at Taebaek. He holds each stone to his ear before he throws it, as if listening to it. The boy copies him, solemnly.",
	hello = "Ask what he's listening for",
	helloLog = "'The good ones ring,' he said, and laughed at himself. You picked up a stone and held it to your ear, and for a second you could have sworn it did.",
} }))

-- ── Jisoo Chae: the story ────────────────────────────────────────────────────
add(K.story("npc_jisoo_chae", {
	{
		key = "1", title = "Three Names",
		text = "<N> has three porters' names on an index card. Each died on a guild raid. Each is in the guild's records as 'resigned'. Same guild. 'If I get a fourth,' she says, 'it's not an accident. It's a policy.'",
		choices = {
			{ label = "Help her find the fourth", clash = chk("charisma", 2, 7, 3, "Porters who are afraid of guilds"),
				win = { close = true, setFlags = { "@four" }, next = "2", log = "A porter at the Guro collection point gave you a name, then made you swear you'd never say where you got it. Four." },
				lose = { close = true, next = "2", log = "Nobody would talk to you. Everyone talked to her, later, because you'd asked first." } },
			{ label = "Ask which guild", result = { next = "2", log = "'Ironvale,' she said. 'Of course it's Ironvale.'" } },
		},
	},
	{
		key = "2", title = "The Break-In",
		text = "<N>'s flat has been broken into. Nothing taken but her notebooks, and nothing damaged but her front door, which was opened by something strong enough to bend the frame. A Hunter did this. She's sitting on her stairs with a cup of instant coffee and her hands won't stop shaking.",
		choices = {
			{ label = "Give her a place to stay", result = { close = true, setFlags = { "@safe" }, next = { "3", 1 }, log = "She slept on your sofa for two weeks and wrote all night. She'd photographed every page of the notebooks the day she got the fourth name." } },
			{ label = "Report it to the Surveillance Team", requires = { flags = { "met_npc_arin_yeon" } }, result = { close = true, setFlags = { "@safe" }, next = { "3", 1 }, log = "<N:npc_arin_yeon> took one look at the door frame and said, 'B-rank, at least.' Two agents watched <N>'s building for a month." } },
			{ label = "Tell her to drop it", result = { cold = true, next = { "3", 1 }, log = "She didn't drop it. She stopped telling you about it." } },
		},
	},
	{
		key = "3", title = "The Strike Captain",
		text = "<N> needs someone inside the guild to confirm it. There's one Ironvale officer who might: the strike captain who walks out of every Gate last, <N:npc_kanghyun_yeom>. His name is on one of the four reports.",
		choices = {
			{ label = "Introduce them", requires = { flags = { "met_npc_kanghyun_yeom" } }, result = { close = true, setFlags = { "@source" }, next = { "4", 1 }, log = "<N:npc_kanghyun_yeom> read all four names and sat very still. 'I signed one of these,' he said. 'I've been looking for him for two years. I'll go on the record.'" } },
			{ label = "Find the families instead", clash = chk("charisma", 2, 7, 3, "Four families who were told their sons quit"),
				win = { close = true, setFlags = { "@source" }, next = { "4", 1 }, log = "Three families had never been paid the death benefit, because their sons had 'resigned'. They went on the record. One of them brought the last text her son sent: 'going into the third room, love you'." },
				lose = { next = { "4", 1 }, log = "One family would talk. One wasn't enough for the lawyers." } },
		},
	},
	{
		key = "4", title = "The Envelope", tags = { "people", "story", "danger" },
		text = "An envelope under <N>'s new door: a photograph of her mother's house in Daejeon, nothing written on it. The story is ready. The lawyers say it's solid. Her editor says it's up to her.",
		choices = {
			{ label = "Tell her to publish", clash = chk("willpower", 2, 7, 3, "A photograph of a house"),
				win = { close = true, setFlags = { "@ran" }, next = { "5", 1 }, log = "She published. Front page, four names, four families, one strike captain on the record. Her mother moved in with her for a month and was thrilled about it." },
				lose = { setFlags = { "@ran" }, next = { "5", 1 }, log = "She published, terrified. Nobody came to her mother's house. She checks every day anyway." } },
			{ label = "Tell her to wait until her mother's safe", result = { close = true, setFlags = { "@ran" }, next = { "5", 2 }, log = "She moved her mother to a cousin's in Busan first. Then she published. It was a year late and it was still the front page." } },
			{ label = "Tell her it's not worth it", result = { cold = true, log = "She shredded the envelope and published anyway, without telling you. You read it on the bus." } },
		},
	},
	{
		key = "5", title = "Resigned",
		text = "The Association has opened an inquiry into Ironvale's porter records. Ironvale has paid the death benefit to four families, and seven more have come forward. <N> has been nominated for a press award and has refused to go to the ceremony because it's on a raid night.",
		result = { close = true, sanity = 5, charisma = 1, log = "She sent you a photo of the award, which arrived by courier, on top of her fridge, next to the index card with four names on it.", codex = "lx_life_press" },
	},
}, { after = {
	text = "A local reporter is interviewing a market trader about the price of cabbages with absolute seriousness, notebook out, asking follow-up questions nobody has ever asked about cabbages. The trader is loving it.",
	hello = "Tell her you'd read that",
	helloLog = "'Everybody's story matters,' she said, writing. 'Even cabbages.' You did read it, the next week. It was excellent.",
} }))

-- ── Seongjin Gu: the blade in the case ───────────────────────────────────────
add(K.story("npc_seongjin_gu", {
	{
		key = "1", title = "Don't Touch That",
		text = "<N>'s forge is under a railway arch in Guro, and he doesn't sell to just anyone. He watches how you hold the blade he hands you, how you put it down, whether you look at the edge or the price. Then he takes it back.",
		choices = {
			{ label = "Ask how he knew you'd look at the edge", result = { close = true, next = "2", log = "'Everyone looks at the price first,' he said. 'You looked at the steel.' He sold you a whetstone at cost." } },
			{ label = "Ask what he'd make for you", clash = chk("charisma", 2, 7, 3, "A smith who doesn't take commissions"),
				win = { close = true, next = "2", log = "'Come back in a year,' he said. 'I'll know by then.'" },
				lose = { next = "2", log = "'Nothing yet,' he said. It wasn't unkind." } },
		},
	},
	{
		key = "2", title = "Cheap Ore",
		text = "The forge's rent has doubled. A supplier has offered <N> Gate ore at half price, no paperwork. He can tell by the colour it never came out of a registered Gate. He's sitting in front of the crate when you arrive, not touching it.",
		choices = {
			{ label = "Tell him to send it back", clash = chk("charisma", 2, 6, 3, "A doubled rent"),
				win = { close = true, setFlags = { "@clean" }, next = { "3", 1 }, log = "He sent it back. He took a second job grinding car parts. He's never been prouder of anything." },
				lose = { setFlags = { "@dirty" }, next = { "3", 1 }, log = "He used it. Just the once, he said. The blades were beautiful. He couldn't look at them." } },
			{ label = "Help with the rent", requires = { min = { money = 6 } }, result = { money = -6, close = true, setFlags = { "@clean" }, next = { "3", 1 }, log = "He tried to refuse and then forged you a knife to make it even. It was not even. It was much more." } },
		},
	},
	{
		key = "3", title = "The Apprentice",
		text = "<N>'s apprentice, a quiet boy who sweeps without being asked, has been caught selling the forge's offcuts to a market stall. It's not much money. It's the first thing <N> has trusted anyone with in years.",
		choices = {
			{ label = "Talk to the boy", clash = chk("charisma", 2, 6, 3, "A frightened apprentice"),
				win = { close = true, next = { "4", 1 }, log = "His mother's rent, of course. <N> raised his pay, made him sweep twice as much, and never mentioned it again." },
				lose = { next = { "4", 1 }, log = "He wouldn't say why. <N> let him go, and missed him, and didn't say so." } },
			{ label = "Tell <N> to give him another chance", result = { close = true, next = { "4", 1 }, log = "'One,' <N> said. The boy never needed another." } },
		},
	},
	{
		key = "4", title = "The Blade in the Case",
		text = "The case at the back of the forge has always held one blade nobody's been worthy of. <N> opens it in front of you, lifts it out, and holds it across both his hands.",
		when = { flags = { "@close" } },
		choices = {
			{ label = "Take it", result = { close = true, sanity = 4, loot = { rank = 4, minStars = 2 }, log = "'It's yours,' he said. 'Don't make me regret it.' You never have." } },
			{ label = "Tell him to keep it for the apprentice", result = { close = true, sanity = 6, log = "He looked at you for a long time, then put it back in the case, and that night he showed the boy how it was made." } },
		},
	},
}, { after = {
	text = "A blacksmith under a railway arch is making garden tools by hand, the old way, for a waiting list a year long. He won't sell you the trowel you pick up until he's seen how you hold it.",
	hello = "Hold it properly",
	helloLog = "He watched, nodded once, and sold it to you at cost. 'You looked at the steel,' he said. You've never owned anything so well made.",
} }))

-- ── Yongho Kang: beast meat ──────────────────────────────────────────────────
add(K.story("npc_yongho_kang", {
	{
		key = "1", title = "Twelve Hours",
		text = "<N> sets a plate in front of you: boar from a C-rank Gate, licensed, inspected, cooked for twelve hours with pear and soy. 'People say monster meat like it's an insult,' he says. 'Taste it and say it again.' The queue outside goes round the block.",
		choices = {
			{ label = "Taste it", result = { close = true, sanity = 3, vitality = 2, next = "2", log = "It was the best thing you've eaten in your life. You told him so. He made you say it twice so the kitchen could hear." } },
			{ label = "Ask where the meat comes from", clash = chk("intelligence", 2, 5, 3, "A chef who'd rather talk about the sauce"),
				win = { close = true, next = "2", log = "Three collection crews, a licensed butcher, an Association inspector who comes on Tuesdays. He was proud of all of it." },
				lose = { next = "2", log = "'From the Gate, obviously!' he said, and gave you another plate." } },
		},
	},
	{
		key = "2", title = "The Cheaper Crew",
		text = "<N>'s regular collection crew has put its prices up. A new crew is offering cuts at half the price, no Tuesday inspection, 'same Gates, same boar'. His accountant says take it. His instinct says something.",
		choices = {
			{ label = "Tell him to keep the inspected supply", clash = chk("charisma", 2, 6, 3, "An accountant's spreadsheet"),
				win = { close = true, setFlags = { "@safe" }, next = { "3", 1 }, log = "He kept the old crew and put the prices up a little. Nobody minded. Nobody ever minds, for that boar." },
				lose = { setFlags = { "@cheap" }, next = { "3", 1 }, log = "He took the cheap crew. Just for the busy season." } },
			{ label = "Check the new crew's Gates yourself", requires = { form = HUNTERS }, clash = chk("intelligence", 2, 6, 3, "A collection crew's paperwork"),
				win = { close = true, setFlags = { "@safe" }, next = { "3", 1 }, log = "Their 'same Gates' weren't on any register. He threw their card in the bin." },
				lose = { setFlags = { "@cheap" }, next = { "3", 1 }, log = "Their paperwork looked fine. He took them on." } },
		},
	},
	{
		key = "3", title = "The Inspector",
		text = "Eleven diners from Saturday night are ill: nothing serious, a fever, a terrible night. The Association's food inspector has closed <N>'s restaurant pending tests, and a food critic has written a column called 'Monster Meat Bites Back'.",
		choices = {
			{ label = "Help him prove it wasn't the meat", requires = { flags = { "@safe" } }, clash = chk("intelligence", 2, 6, 3, "An inspector's tests"),
				win = { close = true, setFlags = { "@cleared" }, next = { "4", 1 }, log = "It was a supplier's lettuce, of all things. The restaurant reopened in a week. The queue was longer than before." },
				lose = { setFlags = { "@cleared" }, next = { "4", 1 }, log = "The tests took a month, and said: not the meat. It was a long month." } },
			{ label = "Help him own it", requires = { flags = { "@cheap" } }, result = { close = true, money = -4, setFlags = { "@owned" }, next = { "4", 1 }, log = "It was the cheap crew's boar, from an unregistered Gate. He paid every diner's bills, fired the crew, reported them, and wrote a letter to the critic. It was a very good letter." } },
			{ label = "Tell him to wait it out", result = { next = { "4", 1 }, log = "He waited. The restaurant was closed for three months. When it reopened the queue was shorter, and then, slowly, it wasn't." } },
		},
	},
	{
		key = "4", title = "Gangnam",
		text = "<N> has the lease on a second restaurant, in Gangnam, with a licence on the wall and the Tuesday inspector's photo next to it. He wants you at the opening night, at the best table.",
		choices = {
			{ label = "Go", result = { close = true, sanity = 4, log = "The critic came. She ordered the boar. She wrote a column called 'I Was Wrong', and he framed it, and put it in the toilets." } },
			{ label = "Ask him to save the first plate for the crew", result = { close = true, sanity = 5, charisma = 1, log = "The first plate on opening night went to the collection crew who'd caught the boar. They ate it in their work clothes at the best table. He cried in the kitchen." } },
		},
	},
}, { after = {
	text = "A chef at a hotel restaurant is arguing with a food critic about a pork dish, loudly and happily, while the critic eats it. 'Taste it and say that again,' he says. She can't.",
	hello = "Order the same thing",
	helloLog = "It was extraordinary, slow-cooked with pear and soy. You had the strangest feeling you'd eaten it before, somewhere you couldn't remember.",
} }))

-- ── Kwangmin Sim: the last stand ─────────────────────────────────────────────
add(K.story("npc_kwangmin_sim", {
	{
		key = "1", title = "Stance",
		text = "A basement under a laundromat, smelling of soap and sweat. <N> runs his sword class for kids who can't afford the guild academies, and anyone else who turns up. 'Stance,' he says, and taps your foot with a wooden sword. 'You stand like you're waiting for a bus.'",
		choices = {
			{ label = "Come every week", result = { close = true, strength = 1, agility = 1, next = "2", log = "Six months of Tuesdays. You stopped standing like you were waiting for a bus." } },
			{ label = "Come when you can", result = { next = "2", log = "You came when you could. He always remembered which foot you'd been told about last time." } },
		},
	},
	{
		key = "2", title = "Rent",
		text = "The laundromat upstairs is closing, and the landlord wants the basement for storage. <N> has a month. Twelve of his students would have nowhere else to go on Tuesday nights.",
		choices = {
			{ label = "Help him find a new basement", clash = chk("charisma", 2, 6, 3, "Guro's landlords"),
				win = { close = true, next = { "3", 1 }, log = "A church hall, two streets over, for almost nothing, because the minister's grandson was one of the twelve." },
				lose = { next = { "3", 1 }, log = "He moved the class into a car park. It rained. Everybody came anyway." } },
			{ label = "Pay the first month", requires = { min = { money = 4 } }, result = { money = -4, close = true, next = { "3", 1 }, log = "He paid it back in lessons, which was not a fair exchange. It was much better than fair." } },
		},
	},
	{
		key = "3", title = "Up the Stairs", tags = { "people", "story", "danger" },
		text = "A Gate breaks on <N>'s street on a Tuesday night, a C-rank, and the response team is twelve minutes away. He's sixty, his knees are finished, and he's already halfway up the stairs with a real sword in his hand. 'Get the children out the back,' he says.",
		choices = {
			{ label = "Go up with him", hint = "A C-rank break.", requires = { form = HUNTERS }, clash = mon(3, 0.85, "A C-rank break on a residential street"),
				win = { close = true, strength = 2, willpower = 2, setFlags = { "@lived" }, next = { "4", 1 }, log = "Twelve minutes. Back to back at the top of the stairs. When the response team arrived, the old man was sitting on the kerb, laughing, holding his knees." },
				lose = { vitality = hurt(3, 0.6), setFlags = { "@lived" }, next = { "4", 1 }, log = "You went down at the top of the stairs. He stood over you, on those knees, until the team came. He'll never raid again. He doesn't mind." } },
			{ label = "Get the children out the back", clash = chk("willpower", 2, 5, 3, "Twelve frightened students"),
				win = { close = true, willpower = 2, next = { "4b", 1 }, log = "You counted them out through the back door: twelve, every one, to the church hall. Upstairs, the old man held the street." },
				lose = { next = { "4b", 1 }, log = "One ran back for a bag. You caught him in the stairwell. Twelve out. Upstairs, the old man held the street." } },
		},
	},
	{
		key = "4", title = "The Knees",
		text = "<N> will never hold a real sword in a fight again; the Healers have done what knees allow. He's teaching from a chair now. He asks you to stand at the front of the class and show them stance, because 'they listen to someone who's been up the stairs'.",
		result = { close = true, sanity = 5, charisma = 2, log = "You showed them. He tapped your foot with his wooden sword, from the chair, exactly once. 'Better,' he said.", codex = "lx_hunter_after" },
	},
	{
		key = "4b", title = "The Kerb",
		text = "The response team found <N> sitting on the kerb when they arrived, the street held, his sword across his knees. He'd held it for nine minutes alone. He didn't get up after.",
		choices = {
			{ label = "Take over the Tuesday class", result = { gone = true, sanity = -2, willpower = 3, setFlags = { "@class" }, log = "Twelve students turned up the next Tuesday at the church hall. So did you. You tapped the first one's foot with his wooden sword. 'Stance,' you said." } },
			{ label = "Carry him to the church hall", result = { gone = true, sanity = -4, log = "You carried him there, where the children were. They lined up without being told. Every one of them stood perfectly straight." } },
		},
	},
}, { after = {
	text = "An old retired policeman runs a free self-defence class in a church hall, mostly for teenagers, mostly about standing up straight. He taps your foot with a broom handle when you stop to watch from the door. 'You stand like you're waiting for a bus,' he says.",
	hello = "Fix your stance",
	helloLog = "'Better,' he said, and went back to his class. You walked home taller.",
} }))

-- ── Okhee Mun: the birds ─────────────────────────────────────────────────────
add(K.story("npc_okhee_mun", {
	{
		key = "1", title = "The Birds Come Home",
		text = "A rooftop in Busan, a loft of grey pigeons, and <N>, who doesn't talk. You sit beside her for an hour. At the end of it every bird in the sky comes home at once, wheeling in from all over the city in a single rush, and <N> stands up. 'Gate,' she says. Twenty minutes later the sirens start.",
		choices = {
			{ label = "Ask how she knew", clash = chk("charisma", 2, 7, 3, "A woman who doesn't talk"),
				win = { close = true, next = "2", log = "'They feel it first,' she said. 'Then I do. Then the sirens.' That was the most she'd said in a week." },
				lose = { next = "2", log = "She shrugged and fed the birds." } },
			{ label = "Sit with her until the all-clear", result = { close = true, next = "2", log = "Neither of you said anything. When it was over she handed you a bag of seed and nodded at the loft." } },
		},
	},
	{
		key = "2", title = "How to Look",
		text = "<N> has decided to teach you. Not to shoot: to look. An hour on the roof every morning, naming everything that moves in the street below before it moves. 'Most people look at things,' she says. 'Look at what's about to happen.'",
		choices = {
			{ label = "Learn", clash = chk("willpower", 2, 6, 3, "An hour of stillness"),
				win = { close = true, agility = 2, intelligence = 1, next = { "3", 1 }, log = "After a month you called the bus before it turned the corner. She nodded once. You've never been prouder of a nod." },
				lose = { close = true, next = { "3", 1 }, log = "You fidgeted for a month. She was patient in a way that made you want to deserve it." } },
		},
	},
	{
		key = "3", title = "The Warning", tags = { "people", "story", "danger" },
		text = "The birds come home in a rush at ten in the morning, and <N> grips your arm hard. 'Close,' she says. 'Very close. The market.' There's no Gate on any report, no alert, nothing. The fish market below is full.",
		choices = {
			{ label = "Clear the market", clash = chk("charisma", 2, 7, 3, "A fish market that's never heard of pigeons"),
				win = { close = true, charisma = 2, setFlags = { "@heard" }, next = { "4", 1 }, log = "You shouted the market out, stall by stall. Eight minutes later a Gate opened between the eel tanks. The market was empty. The fishmongers bought <N> a new loft." },
				lose = { setFlags = { "@heard" }, next = { "4", 1 }, log = "Half of them laughed at you. Then the Gate opened between the eel tanks, and they ran, and everyone got out, just." } },
			{ label = "Call the Association", clash = chk("intelligence", 2, 7, 3, "A switchboard that wants a reading"),
				win = { setFlags = { "@heard" }, next = { "4", 1 }, log = "The measurement van was on the next street, by luck. They got there as it opened. Everyone got out." },
				lose = { next = { "4", 1 }, log = "'We need a reading, madam.' It opened anyway. The response was late. It was bad. It could have been worse." } },
		},
	},
	{
		key = "4", title = "Her Eyes",
		text = "<N>'s eyes are going faster now. She can still feel the birds come home, but she can't see the street. She asks you, without looking at you, whether you'll keep the loft when she can't.",
		choices = {
			{ label = "Say yes", result = { close = true, setFlags = { "@loft" }, next = { "5", 2 }, log = "She handed you the key to the loft, and her seed scoop, and a list of the birds' names in large handwriting." } },
			{ label = "Say yes, and come every morning", result = { close = true, setFlags = { "@loft" }, sanity = 2, next = { "5", 2 }, log = "Every morning, an hour, the two of you on the roof. You named the street for her, out loud, before it moved." } },
		},
	},
	{
		key = "5", title = "The Bow",
		text = "<N> died in her sleep, at the right age, with the window open so she could hear the birds. She left you the loft. She also left you, wrapped in an old national team jacket, her bow.",
		choices = {
			{ label = "Keep the bow", result = { gone = true, sanity = 2, willpower = 2, loot = { rank = 4, minStars = 2 }, log = "There was a note in the jacket pocket: 'Look first.' You go up to the roof every morning. The birds still come home before the sirens." } },
			{ label = "Give the bow to a young archer", result = { gone = true, sanity = 4, charisma = 2, log = "You gave it to a young Ranger at the branch who looks at things before they happen. You told her: 'Look first.' She understood." } },
		},
	},
}, { after = {
	text = "An old woman keeps racing pigeons on a rooftop in Busan. She doesn't talk much. When all her birds come home at once, she stands and watches the sky as if expecting something, and then, when nothing comes, she smiles.",
	hello = "Ask her the birds' names",
	helloLog = "She told you every one, slowly. You found you already knew some of them. You couldn't have said how.",
} }))

-- ── Bora Kook: the stray ─────────────────────────────────────────────────────
add(K.story("npc_bora_kook", {
	{
		key = "1", title = "Eleven",
		text = "<N>'s back room has eleven creatures that walked out of closed Gates and turned out not to be monsters: animals from somewhere else. A six-legged thing with fur like moss climbs up your sleeve, settles on your shoulder and starts to hum. <N> stares. 'It's never done that,' she says. 'Not with anyone.'",
		choices = {
			{ label = "Ask if you can come back and see it", result = { close = true, setFlags = { "@moss" }, next = "2", log = "It hummed when you left, and hummed when you came back a week later. <N> named it Pebble, for no reason anyone could work out." } },
			{ label = "Put it down very carefully", result = { next = "2", log = "It climbed straight back up. You let it. <N> laughed for the first time all day." } },
		},
	},
	{
		key = "2", title = "The Order",
		text = "The Association has sent <N> a letter: creatures from Gates without a permit are to be 'humanely disposed of' within thirty days. She has permits for three. She has eleven. Pebble isn't one of the three.",
		choices = {
			{ label = "Adopt Pebble, with a permit", requires = { min = { money = 4 } }, result = { money = -4, close = true, setFlags = { "kept_gate_creature", "@adopted" }, next = { "3", 1 }, log = "Four forms, an inspection of your home, and an Association officer who clearly thought you were mad. Pebble lives with you now. It hums when you come home.", codex = "lx_life_strays" } },
			{ label = "Petition for a sanctuary", clash = chk("charisma", 2, 7, 3, "The Association's regulations"),
				win = { close = true, setFlags = { "@petition" }, next = { "3", 1 }, log = "Two thousand signatures in a month, a biologist from Daegu's university, and a very good photograph of Pebble on your shoulder. The Association agreed to 'review the policy'." },
				lose = { next = { "3", 1 }, log = "Four hundred signatures. The Association thanked everyone for their interest." } },
			{ label = "Help her hide them", result = { setFlags = { "@hidden" }, next = { "3", 1 }, log = "Your spare room, a relative's garage, a farm outside the city. Eleven creatures in four places. <N> barely slept." } },
		},
	},
	{
		key = "3", title = "The Inspection",
		text = "Two Association officers at <N>'s clinic door, with the order. One of them is clearly embarrassed about it. The other is holding a cage.",
		choices = {
			{ label = "Stand in the doorway", clash = chk("willpower", 2, 7, 3, "An Association order"),
				win = { close = true, next = { "4", 1 }, log = "The embarrassed one read the petition, looked at the cage, and told his colleague they'd 'come back after the review'. They never came back." },
				lose = { sanity = -3, next = { "4", 1 }, log = "They took two of the unpermitted ones. <N> sat on the floor of the empty room until night." } },
			{ label = "Show them the permitted ones are thriving", clash = chk("intelligence", 2, 6, 3, "Two officers with a checklist"),
				win = { close = true, intelligence = 1, next = { "4", 1 }, log = "Records, weights, a growth chart, Pebble humming at the officer with the cage. He put the cage down. 'I didn't know they were like this,' he said." },
				lose = { next = { "4", 1 }, log = "They weren't interested in growth charts. They went away with a warning, which was something." } },
		},
	},
	{
		key = "4", title = "The Sanctuary",
		text = "<N> sends you a photograph: a fenced field outside Daegu with a sign, GATE CREATURE SANCTUARY, ASSOCIATION LICENSED, and nine strange animals in it doing nothing very much in the sun.",
		choices = {
			{ label = "Go and visit", result = { close = true, sanity = 6, log = "They all came to the fence when you arrived. Pebble hummed so loudly the others joined in. <N> said it sounded like a choir." } },
			{ label = "Ask how she did it", result = { close = true, sanity = 4, log = "'The review,' she said, 'and a photograph of you with a moss thing on your shoulder that went round every office in the Association.'" } },
		},
	},
}, { after = {
	text = "A vet at a clinic in Daegu is treating a hedgehog with enormous seriousness while a child watches. When she sees you in the waiting room she laughs, for no reason, and says, 'You look like the kind of person animals climb on.'",
	hello = "Hold out a hand to the hedgehog",
	helloLog = "It climbed straight up your sleeve. She stared, then laughed again. 'It's never done that,' she said. You found you could hum the tune it made.",
} }))

return out
