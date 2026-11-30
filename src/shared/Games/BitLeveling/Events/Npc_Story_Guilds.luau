--[[
	THEIR STORIES: GUILDS (ORIGINAL GAME CONTENT). The game's own guilds and the people who
	hold them together, or sell them out.

		Sujin Ko         Nine Wells, a small mountain guild in debt: a guild master's fall
		Boram Joo        Lantern Row, the smallest guild in Mapo, and the people buying its lane
		Hyukjae Ong      Saltgrass's vice-master, a container yard, and a Gate where cargo shouldn't be
		Jaehwan Pyo      the Tangerine Guild of Jeju: the island's fall and its freeing, on canon's
		                 dates (Gate Years 6 and 11); his guild and his family's grove are the game's
		Haeri Jegal      an office worker's guild rankings, and the numbers that don't add up
		Kenta Morioka    a Hunter exchange from Tokyo, and the year Tokyo needed its Hunters home
		                 (canon's Tokyo break, Gate Year 11: public, on the news; nothing secret)

	Canon's guilds (the Hunters Guild, White Tiger, Fame, Draw Sword...) and their people are only
	ever news here. Built with Events/Npc_Kit.luau.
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

-- ── Sujin Ko: Nine Wells ─────────────────────────────────────────────────────
add(K.story("npc_sujin_ko", {
	{
		key = "1", title = "The Ridge",
		text = "Barley tea from a flask on the Palgongsan ridge. <N> tells you plainly: Nine Wells borrowed to buy a B-rank whose boss turned out to be A. They cleared it. The Healers' bills nearly finished them. 'Four of us left from the nine,' she says. 'I'd like it to stay four.'",
		choices = {
			{ label = "Lend the guild money", requires = { min = { money = 10 } }, result = { money = -10, close = true, setFlags = { "@lent" }, next = "2", log = "She wrote you an IOU on the back of a trail map and made you keep it. 'Interest is barley tea,' she said." } },
			{ label = "Raid a season with them", hint = "Licensed Hunters. Mountain Gates, found late.", requires = { form = HUNTERS }, clash = mon(3, 0.75, "A mountain Gate found late"),
				win = { close = true, money = { 4, 10 }, strength = 2, vitality = 1, next = "2", log = "Six Gates on the ridge in a season. You learned to climb with a shield on your back. Nine Wells paid its Healers." },
				lose = { vitality = hurt(3, 0.5), next = "2", log = "You fell on the scree in the second Gate. <N> carried you down herself. 'Hills,' she said. 'Respect the hills.'" } },
			{ label = "Help her find cheaper Healers", clash = chk("charisma", 2, 6, 3, "Daegu's Healers"),
				win = { charisma = 2, next = "2", log = "<N:npc_somin_park> knew two Healers who'd work for mountain guilds at half rate, for the views. It helped." },
				lose = { next = "2", log = "Nobody wanted to climb for less. She thanked you for trying." } },
		},
	},
	{
		key = "2", title = "The Audit",
		text = "The Association is auditing Nine Wells' safety records. Last spring, short-handed, <N> sent a party into a C-rank without a Healer. Nobody was hurt. It was still against the rules, and it's in the log, in her handwriting.",
		choices = {
			{ label = "Help her face it honestly", clash = chk("intelligence", 2, 7, 3, "An auditor's checklist"),
				win = { close = true, setFlags = { "@clean" }, next = { "3", 1 }, log = "You helped her write it up: what happened, why, what changed. The auditor fined Nine Wells and wrote 'self-reported' on the file. It mattered." },
				lose = { money = { -4, -2 }, setFlags = { "@clean" }, next = { "3", 1 }, log = "The fine was heavy. It was honest. She'll take that." } },
			{ label = "Help her lose the page", hint = "It would vanish. Mostly.", result = { setFlags = { "@hid" }, sanity = -2, next = { "3", 1 }, log = "The log was missing a page when the auditor arrived. <N> couldn't look at either of you for a week." } },
			{ label = "Stay out of it", result = { next = { "3", 1 }, log = "She faced it alone. The fine was heavy." } },
		},
	},
	{
		key = "3", title = "Ironvale's Offer",
		text = "Ironvale wants to buy Nine Wells: debts paid, name kept on the van, members on Ironvale salaries. And a new master, from Seoul. Two of the four want to take it. <N> hasn't said anything for three days, which for her is a scream.",
		choices = {
			{ label = "Tell her to take it", clash = chk("charisma", 2, 7, 3, "A proud guild master"),
				win = { setFlags = { "@sold" }, next = { "4", 1 }, log = "'It's only a name,' she said, and signed. She didn't believe it either." },
				lose = { setFlags = { "@kept" }, next = { "4", 1 }, log = "She tore up the offer. 'They'd send the mountain Gates to whoever bids lowest,' she said. 'I've seen it.'" } },
			{ label = "Find her a city contract instead", clash = chk("intelligence", 2, 8, 3, "Daegu city hall"),
				win = { close = true, intelligence = 2, setFlags = { "@kept", "@contract" }, next = { "4", 1 }, log = "Daegu's city office signed Nine Wells to answer every Gate found on the city's mountains, for a flat fee. Not rich. Enough." },
				lose = { setFlags = { "@kept" }, next = { "4", 1 }, log = "City hall sent you to six departments and then lost the file. Nine Wells stayed independent, and broke." } },
			{ label = "Tell her to keep Nine Wells", result = { close = true, setFlags = { "@kept" }, next = { "4", 1 }, log = "She kept it. You could see it cost her something to be told she was right." } },
		},
	},
	{
		key = "4", title = "Found Late", tags = { "people", "story", "danger" },
		text = "A B-rank Gate on the far side of the ridge, found by a hiker five days after it opened. Two days left on the clock, maybe less. <N> has three Hunters and herself. Ironvale's nearest team is six hours away by road.",
		choices = {
			{ label = "Go up with her", hint = "A B-rank Gate. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(4, 0.75, "A B-rank on the ridge"),
				win = { close = true, strength = 3, willpower = 2, setFlags = { "@held" }, next = { "5", 1 }, log = "You cleared it with an hour on the clock. <N> sat on her shield at the top of the ridge and laughed, which you'd never heard her do." },
				lose = { vitality = hurt(4, 0.5), setFlags = { "@hurt" }, next = { "5", 1 }, log = "You didn't clear it. You held the entrance until Ironvale's team came over the ridge. <N> took a hit meant for you. She'll walk with a stick for a year." } },
			{ label = "Get the valley evacuated", clash = chk("charisma", 2, 7, 3, "A village that's never seen a break"),
				win = { charisma = 2, setFlags = { "@held" }, next = { "5", 1 }, log = "You knocked on every door in the valley. By the time the Gate broke, the valley was empty, and Nine Wells held the pass." },
				lose = { setFlags = { "@hurt" }, next = { "5", 1 }, log = "Half the village wouldn't go. Nine Wells held the pass long enough. <N> was hurt holding it." } },
			{ label = "Tell her to wait for Ironvale", result = { cold = true, gone = true, sanity = -6, condition = "grief", log = "She didn't wait. Nine Wells went up the ridge with four. The Gate was cleared. <N> didn't come down. Ironvale bought the guild that autumn." } },
		},
	},
	{
		key = "5", title = "The Springs",
		text = "Spring on the ridge. Nine springs, all running. <N> walks you along them one by one, the way the founders did on the first day, and at the last one she hands you a carved wooden badge: a well, with nine lines around it.",
		choices = {
			{ label = "Ask what it means", result = { close = true, sanity = 6, setFlags = { "@ninth" }, log = "'It means you're the fifth,' she said. 'Of the nine. We're five again.' You didn't trust your voice, so you just nodded.", codex = "lx_orgs_small_guilds" } },
			{ label = "Ask about the future", result = { close = true, sanity = 4, log = "'More hills,' she said. 'More tea. Fewer loans.' She poured you a cup from the flask, and the ridge was very quiet." } },
		},
	},
}, { after = {
	text = "A mountain rescue volunteer is checking the trail markers on Palgongsan, flask on her belt, boots older than some hikers. She tells a group of students the scree is loose and to respect the hills. They roll their eyes. She doesn't mind.",
	hello = "Ask her the way to the springs",
	helloLog = "'Nine of them,' she said, 'along the ridge.' She walked you to the first one and poured you barley tea, and it tasted like something you'd been missing.",
} }))

-- ── Boram Joo: Lantern Row ───────────────────────────────────────────────────
add(K.story("npc_boram_joo", {
	{
		key = "1", title = "The Laundromat",
		text = "An E-rank Gate has opened in a laundromat on Lantern Row's lane, between two dryers. No guild bid on it. Lantern Row is taking it for nothing, because Mrs Hwang's laundromat is the only one with a machine big enough for duvets.",
		choices = {
			{ label = "Clear it with them", hint = "An E-rank Gate.", requires = { form = HUNTERS }, clash = mon(1, 1, "Goblins in the laundromat"),
				win = { close = true, charisma = 1, money = 1, next = "2", log = "Three goblins and a lot of damp towels. Mrs Hwang did your washing free for a year." },
				lose = { vitality = hurt(1, 0.7), next = "2", log = "A goblin hit you with a coat hanger. You'll never live it down on the lane." } },
			{ label = "Carry the laundry out first", result = { close = true, next = "2", log = "You carried out forty bags of other people's laundry while Lantern Row went in. <N> called you 'honorary staff' and gave you a lantern." } },
		},
	},
	{
		key = "2", title = "The Notice",
		text = "A notice on every door of the lane: the buildings have been sold to a property company, and the rents will triple in the spring. The company's address is a Gangnam tower with Ironvale's logo on the lobby glass. <N> holds the notice like a bad report card.",
		choices = {
			{ label = "Organise the lane", clash = chk("charisma", 2, 7, 3, "Thirty tired shopkeepers"),
				win = { close = true, charisma = 2, setFlags = { "@coop" }, next = { "3", 1 }, log = "Every shop on the lane signed. They'd buy their own buildings together, as a cooperative, if they could raise the money. It was a big if." },
				lose = { next = { "3", 1 }, log = "Half the lane signed. The other half had already started packing." } },
			{ label = "Find out what the buyer really wants", clash = chk("intelligence", 2, 7, 3, "A shell company's paperwork"),
				win = { intelligence = 2, setFlags = { "@knows" }, next = { "3", 1 }, log = "Planning records: the company wants to knock the lane down and build over three old Gate sites. Without checking them. You made copies." },
				lose = { next = { "3", 1 }, log = "The company was a box inside a box inside a box." } },
			{ label = "Help with Lantern Row's rent", requires = { min = { money = 6 } }, result = { money = -6, close = true, next = { "3", 1 }, log = "It bought them a year. <N> said it bought them hope, which was more expensive." } },
		},
	},
	{
		key = "3", title = "Grandma Bong's Knees",
		text = "<N:npc_okja_bong> went down in a D-rank on Thursday: not a monster, her knees. She's out of hospital and furious about it. She's decided she's retiring, and that Lantern Row goes to <N>, and <N> has come to you white-faced. 'I'm an archer,' she says. 'I feed the cat. I'm not a guild master.'",
		choices = {
			{ label = "Tell her she already is one", clash = chk("charisma", 2, 6, 3, "<N>'s doubt"),
				win = { close = true, setFlags = { "@master" }, next = { "4", 1 }, log = "'Who answers the door when the sirens go?' you asked. 'You do.' She cried, and then she went and moved her desk into the front." },
				lose = { setFlags = { "@master" }, next = { "4", 1 }, log = "She took it, because somebody had to. She doesn't believe she's good at it. She is." } },
			{ label = "Ask Grandma Bong to stay as adviser", result = { close = true, setFlags = { "@master" }, next = { "4", 1 }, log = "Grandma Bong agreed to 'sit in the corner and criticise'. She does it every day. The guild has never run better." } },
		},
	},
	{
		key = "4", title = "The Lanterns", tags = { "people", "story", "danger" },
		text = "A summer storm floods the lane, and a C-rank Gate breaks two streets away. The big guilds are on the other side of the river. <N> puts every lantern out on the lane, the way Lantern Row always has, so people know where to come.",
		choices = {
			{ label = "Hold the lane with Lantern Row", hint = "A C-rank break.", requires = { form = HUNTERS }, clash = mon(3, 0.8, "A C-rank break in a flood"),
				win = { close = true, strength = 2, charisma = 2, next = { "5", 1 }, log = "You held the top of the lane all night under the lanterns. Eighty people sheltered in the guild office. Everyone went home in the morning." },
				lose = { vitality = hurt(3, 0.6), next = { "5", 1 }, log = "You went down at the top of the lane. Kyuri dragged you inside. Lantern Row held the rest of the night." } },
			{ label = "Run the shelter in the guild office", clash = chk("willpower", 2, 6, 3, "Eighty frightened people in a shop front"),
				win = { close = true, willpower = 2, next = { "5", 1 }, log = "Rice, blankets, a cat on everyone's lap in turn. Nobody panicked. The lanterns burned all night." },
				lose = { next = { "5", 1 }, log = "It was chaos. Kind chaos. Everyone made it." } },
		},
	},
	{
		key = "5", title = "Master Boram",
		text = "The lane's spring meeting. The property company has gone quiet since the night of the lanterns: the newspapers ran photographs of eighty people in a guild office, and of the old Gate sites under the planned towers. <N> stands up to speak as Lantern Row's master.",
		choices = {
			{ label = "Back the cooperative", requires = { flags = { "@coop" } }, result = { close = true, sanity = 6, money = -2, log = "The lane bought its own buildings, every shop a share. Lantern Row's share is the office with the lanterns. <N> hung a new sign: LANTERN ROW, EST. YEAR ONE, OWNED BY THE LANE.", codex = "lx_orgs_small_guilds" } },
			{ label = "Take the planning records to the papers", requires = { flags = { "@knows" } }, result = { close = true, sanity = 5, intelligence = 1, log = "The city blocked the towers until the old Gate sites were studied. The study will take ten years. The lane laughed for a week." } },
			{ label = "Just be there", result = { close = true, sanity = 4, log = "She spoke for five minutes. She said 'the lanterns stay lit'. Everyone stood up. The rents went up anyway, a bit. The guild stayed." } },
		},
	},
}, { after = {
	text = "A lane in Mapo strings up paper lanterns every summer for its night market. A young woman with an archer's shoulders hangs the last one over a shop front where a fat cat is asleep in the window.",
	hello = "Ask about the lanterns",
	helloLog = "'So people know where to come,' she said, and then laughed, because it was only a market. You bought something from every stall on the lane.",
} }))

-- ── Hyukjae Ong: the container ───────────────────────────────────────────────
add(K.story("npc_hyukjae_ong", {
	{
		key = "1", title = "A Small Favour",
		text = "<N> buys you lunch at the harbour and slides a form across the table: a container inspection report, already filled in, that needs a second Hunter's signature as witness. 'It's nothing,' he says. 'The inspector's ill. It saves everyone a day.' There's an envelope under the form.",
		choices = {
			{ label = "Sign it", result = { money = { 4, 8 }, setFlags = { "@signed" }, next = "2", log = "You signed. The envelope was thicker than you expected. That should have told you something." } },
			{ label = "Read the report first", clash = chk("intelligence", 2, 6, 3, "A very tidy form"),
				win = { setFlags = { "@suspect" }, next = "2", log = "The container's weight on the form didn't match the manifest. You didn't sign. He smiled as if you'd passed a test." },
				lose = { next = "2", log = "It looked fine. You didn't sign anyway. He shrugged and found someone else." } },
			{ label = "Say no", result = { next = "2", log = "'Of course,' he said. 'Of course.' He paid for lunch." } },
		},
	},
	{
		key = "2", title = "The Manifest",
		text = "<N:npc_jangmi_ka> catches you at the harbour, nervous. She's been reporting containers with crystals that aren't on any manifest. Her reports go to Saltgrass's vice-master. Nothing ever happens. 'I'm not saying he's in on it,' she says. 'I'm saying he's the one who reads them.'",
		choices = {
			{ label = "Help her keep copies", result = { setFlags = { "@copies" }, intelligence = 1, next = { "3", 1 }, log = "You photographed every report she'd written. Forty-one containers. You put the copies somewhere he'd never think to look." } },
			{ label = "Confront <N>", clash = chk("charisma", 2, 8, 3, "A man three moves ahead"),
				win = { setFlags = { "@warned" }, next = { "3", 1 }, log = "He didn't deny it. 'Saltgrass would have folded two years ago without the extra,' he said. 'Who do you think pays the scouts?'" },
				lose = { cold = true, next = { "3", 1 }, log = "He laughed, and the next week Jangmi was moved to night shifts on the far end of the port." } },
			{ label = "Tell her to stay out of it", result = { next = { "3", 1 }, log = "She nodded. She kept writing reports anyway." } },
		},
	},
	{
		key = "3", title = "Cargo", tags = { "people", "story", "danger" },
		text = "A C-rank Gate has opened in the container yard, between two stacks, and one of the containers right next to it is one of Jangmi's forty-one. <N> is on the radio: he wants that container moved before the Association's measurement van arrives. Moved, not cleared.",
		choices = {
			{ label = "Clear the Gate and leave the container where it is", hint = "A C-rank Gate.", requires = { form = HUNTERS }, clash = mon(3, 0.85, "A C-rank Gate in a container yard"),
				win = { strength = 2, setFlags = { "@caught" }, next = { "4", 1 }, log = "You cleared it. The measurement team arrived to find a closed Gate and an open container full of unregistered crystals." },
				lose = { vitality = hurt(3, 0.6), setFlags = { "@caught" }, next = { "4", 1 }, log = "Saltgrass cleared it around you. Nobody had time to move anything. The measurement team found the container." } },
			{ label = "Move it for him", result = { money = { 6, 14 }, setFlags = { "@complicit" }, sanity = -3, next = { "4", 1 }, log = "You and two dockers moved it to the far end of the yard. He sent you a bottle of very expensive sesame oil, which was a joke you didn't find funny." } },
			{ label = "Call the Surveillance Team", requires = { flags = { "met_npc_arin_yeon" } }, result = { setFlags = { "@caught" }, intelligence = 1, next = { "4", 1 }, log = "<N:npc_arin_yeon> was at the yard before the Gate closed. She took one look at the container and called for a warrant." } },
		},
	},
	{
		key = "4", title = "The Master's Office",
		text = "Saltgrass's guild master, a quiet old man who used to fish, has asked to see you. He knows something is wrong, and that you know what it is. <N> is waiting outside his office, smiling, with his hands in his pockets.",
		choices = {
			{ label = "Tell him everything", hint = "Your own part too.", clash = chk("willpower", 2, 7, 3, "An old man's disappointment"),
				win = { setFlags = { "@truth" }, next = { "5", 1 }, log = "You told him all of it, your own part included. He listened with his eyes shut. 'Thank you,' he said, and then, 'Send him in.'" },
				lose = { setFlags = { "@truth" }, next = { "5", 1 }, log = "You got it out in pieces. He understood enough." } },
			{ label = "Back <N>'s story", requires = { flags = { "@complicit" } }, result = { money = { 4, 10 }, setFlags = { "@lied" }, sanity = -4, next = { "5", 1 }, log = "You told him there was nothing to it. He looked at you for a long time. 'I see,' he said." } },
		},
	},
	{
		key = "5", title = "Three Moves Ahead",
		text = "It's over, one way or another. <N> sends you one last message from a number you don't know.",
		choices = {
			{ label = "Read it", requires = { flags = { "@truth" } }, result = { gone = true, sanity = 3, log = "'They arrested me at the airport. I was three moves ahead, but you were four. I'm testifying against the buyers: Singapore, Beijing, a man in Busan. Tell Jangmi she was right. She'll like that.'" } },
			{ label = "Read it", requires = { flags = { "@lied" } }, result = { gone = true, sanity = -3, money = { 2, 6 }, log = "'Saltgrass let me resign. I'm in Singapore now. Lovely weather. You were a good partner. Delete this.' You deleted it. You can't delete the rest." } },
			{ label = "Delete it unread", result = { gone = true, log = "You deleted it. The papers had the rest: a Saltgrass vice-master, a smuggling ring, a guild master who resigned out of shame. You know which parts they got wrong." } },
		},
	},
}, { after = {
	text = "A customs broker in a very good suit is arguing pleasantly with three people at once at the port, winning all three arguments. He catches your eye, winks as though you're in on something, and goes back to winning.",
	hello = "Ask him what's in the containers",
	helloLog = "'Shoes,' he said, delighted. 'Forty thousand pairs of shoes.' You believed him. You also checked your own pockets on the way home.",
} }))

-- ── Jaehwan Pyo: tangerines ─────────────────────────────────────────────────
add(K.story("npc_jaehwan_pyo", {
	{
		key = "1", title = "The Flag", always = true, twin = false,
		when = { minYear = 6, maxYear = 10 },
		text = "<N> calls you from a borrowed flat in Busan. Jeju is gone: the S-rank Gate, the failed raid, the break, the ants, the last ferries. The Tangerine Guild is scattered over five cities. He still has the guild's flag in a plastic bag, and every night he takes it out and folds it again.",
		choices = {
			{ label = "Help him find the others", clash = chk("charisma", 2, 6, 3, "Five cities and a lot of grief"),
				win = { close = true, charisma = 2, setFlags = { "@found" }, next = "2", log = "You found nine of the twelve in a month: Busan, Incheon, two in Daegu. They met in a cafe in Busan and didn't say anything for ten minutes. Then everyone talked at once." },
				lose = { next = "2", log = "You found three. It was something. He folded the flag a little differently that night." } },
			{ label = "Send money for the flat", requires = { min = { money = 4 } }, result = { money = -4, close = true, next = "2", log = "He sent it back. You sent it again. He kept it the second time and called you stubborn, which from an islander is love." } },
			{ label = "Have him to dinner", result = { close = true, sanity = 1, next = "2", log = "He ate two bowls and told you about the grove behind his grandfather's house, every tree of it." } },
		},
	},
	{
		key = "2", title = "Mainland Gates", twin = false,
		when = { maxYear = 11 },
		text = "<N> has been working Busan's coast Gates with the Harbour Crane Guild. He's good: he knows how the sea moves around a Gate the way mainland Hunters don't. <N:npc_kiho_dong> has offered him a permanent place. He keeps not saying yes.",
		choices = {
			{ label = "Tell him to take it", clash = chk("charisma", 2, 6, 3, "An island heart"),
				win = { close = true, setFlags = { "@crane" }, next = { "3", 2 }, log = "He took it, 'until the island'. Kiho said, 'Until the island,' and they shook on it." },
				lose = { next = { "3", 2 }, log = "'Not yet,' he said. 'Not while it's still there, waiting.'" } },
			{ label = "Ask what he's waiting for", result = { close = true, next = { "3", 2 }, log = "'For someone to take it back,' he said. 'And for me to be there when they do.'" } },
		},
	},
	{
		key = "3", title = "Jeju Is Free", always = true, twin = false,
		when = { minYear = 11, maxYear = 12 },
		text = "Midnight, and <N> is on the phone, laughing and crying at once: the news says the fourth raid killed the Ant King, at a terrible price, and Jeju is free. The Association will let people back in months. He's already booked a ferry for the first day they do.",
		choices = {
			{ label = "Go with him", requires = { min = { money = 3 } }, result = { money = -3, close = true, setFlags = { "@with" }, next = { "4", 1 }, log = "You booked the seat next to his. He held the flag on his lap the whole crossing." } },
			{ label = "Tell him to take a photo of the grove", result = { close = true, next = { "4", 1 }, log = "'I'll send you the first tangerine,' he said. 'If there's a tree left.'" } },
		},
	},
	{
		key = "4", title = "Under the Trees",
		text = "The grove behind <N>'s grandfather's house is overgrown and half of it is gone. The other half is in fruit. He stands under the trees a long time without speaking. Then he takes out the guild's flag, shakes it out, and ties it to the gatepost.",
		choices = {
			{ label = "Help him clear the grove", requires = { flags = { "@with" } }, result = { close = true, sanity = 8, vitality = 2, setFlags = { "@grove" }, log = "A week of clearing brambles. On the last day nine members of the Tangerine Guild came up the road in a borrowed van. He gave you the first tangerine off the oldest tree. It was the best thing you've ever eaten." } },
			{ label = "Open the parcel he sent you", result = { close = true, sanity = 6, log = "A box of tangerines, each wrapped in newspaper, and a photo: the flag on the gatepost, twelve people under the trees. On the back: 'Home. Come visit.'" } },
		},
	},
}, { after = {
	text = "On a farm road near Seogwipo, a man is selling tangerines from the back of a van with a faded flag tied to the wing mirror. He's telling a tourist about his grandfather's grove like it's the most important place on Earth. To him it plainly is.",
	hello = "Buy a bag",
	helloLog = "He added three extra 'for the road'. They tasted like someone else's memory of home. You ate all of them before you reached the car.",
} }))

-- ── Haeri Jegal: the rankings ───────────────────────────────────────────────
add(K.story("npc_haeri_jegal", {
	{
		key = "1", title = "The Rankings",
		text = "<N> runs a guild ranking blog in her lunch breaks: clear rates, casualty rates, which guilds take the Gates nobody else will. Three guild scouts read it. She wants to know what you think of her method, and whether you've ever seen a raid report from the inside.",
		choices = {
			{ label = "Explain how raid reports really get filed", requires = { form = HUNTERS }, result = { close = true, intelligence = 1, next = "2", log = "You told her which numbers guilds round up and which they leave out. She rewrote her whole method that night, delighted." } },
			{ label = "Tell her it's brilliant", result = { close = true, next = "2", log = "She went bright red and printed out her best chart to show you. It was, honestly, brilliant." } },
			{ label = "Tell her it's a strange hobby", result = { next = "2", log = "'Everybody has one,' she said, unbothered. 'Yours is probably worse.'" } },
		},
	},
	{
		key = "2", title = "The Numbers Don't Add Up",
		text = "<N> has found something. A major guild's clear count for the year is higher than the number of Gates it held the rights to. Either it's raiding without rights, or it's filing other guilds' clears as its own. The guild is Ironvale. She wants to publish.",
		choices = {
			{ label = "Help her check every number twice", clash = chk("intelligence", 2, 7, 3, "A year of raid reports"),
				win = { close = true, intelligence = 2, setFlags = { "@solid" }, next = { "3", 1 }, log = "Two weeks of checking. It held. Forty-one clears that weren't theirs. She sat back and said, 'Oh. Oh, this is real.'" },
				lose = { next = { "3", 1 }, log = "Half of it held. Half of it might have been typos. She didn't know which half." } },
			{ label = "Tell her to be careful", result = { next = { "3", 1 }, log = "She said she would be. Her blog post went up that night anyway, with a lot of question marks in it." } },
		},
	},
	{
		key = "3", title = "Two Offers",
		text = "Two emails in one morning. Gold Thread wants <N> as a ranking analyst at three times her salary, starting Monday, 'and of course we'd ask you to stop the blog'. A small reporter at a newspaper wants the Ironvale numbers on the front page.",
		choices = {
			{ label = "Tell her to take the paper's front page", requires = { flags = { "@solid" } }, result = { close = true, setFlags = { "@published" }, next = { "4", 1 }, log = "It ran on a Tuesday. The Association opened an inquiry on Wednesday. On Thursday, her blog had forty thousand readers." } },
			{ label = "Tell her to take the job", result = { money = { 1, 3 }, setFlags = { "@hired" }, next = { "4", 1 }, log = "She took it. She stopped the blog. She was very good at the job, and very quiet at lunch." } },
			{ label = "Tell her to do neither yet", result = { next = { "4", 1 }, log = "She waited. Both offers expired. She kept the blog going, and kept the numbers in a drawer." } },
		},
	},
	{
		key = "4", title = "Analyst",
		text = "A year on. <N> has quit the insurance firm.",
		choices = {
			{ label = "Ask where she ended up", requires = { flags = { "@published" } }, result = { close = true, sanity = 4, log = "The Association hired her to audit guild clear records, all of them. Ironvale's numbers are very ordinary now. Her mother says it's a real job." } },
			{ label = "Ask where she ended up", requires = { flags = { "@hired" } }, result = { close = true, sanity = 2, log = "Gold Thread promoted her twice. Late one night she sent you a file: the Ironvale numbers, updated, with a note. 'In case someone ever asks.'" } },
			{ label = "Ask where she ended up", requires = { notFlags = { "@published", "@hired" } }, result = { close = true, sanity = 3, log = "She runs the blog full-time now, paid by readers. It's the most trusted guild ranking in the country. The guilds hate it and read it every morning." } },
		},
	},
}, { after = {
	text = "An accountant in the next seat on the train is building a spreadsheet of baseball statistics, with colour-coding, at eleven at night, perfectly happy. She sees you looking and turns the screen so you can see it better.",
	hello = "Ask who's top",
	helloLog = "She told you, and why the official rankings had it wrong, and you missed your stop and didn't mind at all.",
} }))

-- ── Kenta Morioka: the exchange ─────────────────────────────────────────────
add(K.story("npc_kenta_morioka", {
	{
		key = "1", title = "Spicy",
		text = "<N> has been in Seoul four months and has eaten convenience-store rice balls for every meal because he doesn't know how to order anything else. He asks you, very politely, whether you'd help him eat something real.",
		choices = {
			{ label = "Take him for the spiciest thing you know", result = { close = true, sanity = 2, next = "2", log = "He cried, sweated through his shirt, and ordered a second bowl. He's been chasing that bowl ever since." } },
			{ label = "Teach him to order", clash = chk("charisma", 2, 5, 3, "A noodle shop's very fast owner"),
				win = { close = true, charisma = 1, next = "2", log = "Three tries and he ordered for both of you. The owner gave him extra dumplings for effort." },
				lose = { next = "2", log = "He ordered something nobody at the table could identify. He ate all of it, proudly." } },
		},
	},
	{
		key = "2", title = "The Joint Raid",
		text = "An exchange raid, half Korean Hunters, half Kawasemi: a C-rank in Incheon. <N> is leading the Japanese half, and the two halves have different words for 'fall back' and very different ideas about when to say them.",
		choices = {
			{ label = "Fight beside him", hint = "A C-rank Gate.", requires = { form = HUNTERS }, clash = mon(3, 0.8, "A C-rank, in two languages"),
				win = { close = true, strength = 2, charisma = 1, next = { "3", 1 }, log = "You worked out a set of hand signals in the second chamber. By the boss room, the two halves were one team. The Association wrote it up as a model." },
				lose = { vitality = hurt(3, 0.5), next = { "3", 1 }, log = "A misheard order put you in the wrong place. <N> got you out, apologising the whole way in two languages." } },
			{ label = "Translate the briefing for them", clash = chk("intelligence", 2, 6, 3, "Two raid plans and one map"),
				win = { close = true, intelligence = 2, next = { "3", 1 }, log = "You and <N:npc_ana_lima> turned two plans into one. Nobody said 'fall back' at the wrong time. Everyone came home." },
				lose = { next = { "3", 1 }, log = "The plan was mostly clear. The parts that weren't sorted themselves out, loudly." } },
		},
	},
	{
		key = "3", title = "Tokyo", always = true, twin = false, tags = { "people", "story", "danger" },
		when = { minYear = 11, maxYear = 11 },
		text = "The news is all Tokyo: an S-rank break, giants in Shinjuku, Japan asking the world for Hunters. <N>'s family live four streets from the station. He's at your door at six in the morning with his bag packed, trying to work out how to get on a flight nobody's selling seats on.",
		choices = {
			{ label = "Get him on the Association's flight", clash = chk("charisma", 2, 7, 3, "A closed airport"),
				win = { close = true, setFlags = { "@home" }, next = { "4", 1 }, log = "You made calls until a Kawasemi contact got him a seat on a cargo flight for volunteers. He hugged you at the gate so hard your back clicked." },
				lose = { setFlags = { "@home" }, next = { "4", 1 }, log = "No seats. He took a ferry to Fukuoka and a train from there. It took two days. He made it." } },
			{ label = "Drive him to the airport and wait with him", result = { close = true, setFlags = { "@home" }, next = { "4", 1 }, log = "Nine hours in a departure hall. He got a standby seat at three in the morning. You watched the plane until you couldn't see it." } },
		},
	},
	{
		key = "4", title = "Letters from Shinjuku", always = true, twin = false,
		when = { minYear = 11, maxYear = 12, flags = { "@home" } },
		text = "A letter, handwritten, from an evacuation shelter in Tokyo. <N>'s family are safe; a Healer called <N:npc_sayaka_oda> has been looking after his grandmother. He spent a week moving people out of the streets around the station. 'I saw something on the news nobody will believe,' he writes. 'One Hunter. I'll tell you when I'm home.'",
		choices = {
			{ label = "Write back every week", result = { close = true, sanity = 3, next = { "5", 1 }, log = "You wrote about nothing: the weather, the noodle shop, the owner asking after him. He said those letters were the best part of the shelter." } },
			{ label = "Send a box of the spicy noodles", requires = { min = { money = 1 } }, result = { money = -1, close = true, next = { "5", 1 }, log = "He shared them with the whole shelter. Forty people cried, sweated and asked for more." } },
		},
	},
	{
		key = "5", title = "Back",
		text = "<N>'s exchange is over. Kawasemi wants him in Tokyo, rebuilding. Your noodle shop's owner wants to know if he's coming back. He comes to your door with a box of something from Tokyo and a question he's clearly rehearsed.",
		choices = {
			{ label = "Tell him to go home and rebuild", result = { close = true, sanity = 4, log = "He went. He sends a postcard every month, and on your birthday a box of something spicy, from Tokyo, that he swears is hotter than anything in Seoul. It isn't. You tell him it is." } },
			{ label = "Tell him there's room for him here", result = { close = true, sanity = 4, log = "He applied for a second exchange year that afternoon. The noodle shop owner put his photo on the wall." } },
		},
	},
}, { after = {
	text = "A Japanese tourist at a noodle shop in Mapo is ordering the spiciest thing on the menu in very careful Korean, against the owner's advice. He cries, sweats, and orders a second bowl.",
	hello = "Tell him he's braver than you",
	helloLog = "'I've always wanted to try it,' he said, laughing, eyes streaming. 'I feel like I've been here before.' You didn't tell him you felt the same.",
} }))

return out
