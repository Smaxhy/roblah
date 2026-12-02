--[[
	THE HUNTER'S CHAPTERS, C-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		5  The Red Palisade      Kestrel's licence on an orc fort, Taeri pinned in the second
		                         yard, and a map drawn on hide around the warchief's neck
		6  The Quiet Wood        a wood in the glasshouses, an elf who remembers seven walkers,
		                         and what she says about a hall with no other side
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local UJIN, DOYEON, TAERI = C.CAST.ujin.id, C.CAST.doyeon.id, C.CAST.taeri.id
local UJIN_HERE = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN } }
local TAERI_HERE = { flags = { "met_" .. TAERI }, notFlags = { "gone_" .. TAERI } }

return C.join(
	-- ══ 5. THE RED PALISADE ═════════════════════════════════════════════════════
	C.chapter({
		n = 5,
		title = "The Red Palisade",
		minAge = 19,
		cards = {
			{
				key = "open",
				title = "A Fort With a Map in It",
				text = "A C-rank Gate has opened on a ring-road verge: an orc fort, the reading says, a timber palisade around a hill. The licence went to the Kestrel Guild, the only bidder, because Hyeongjun Seonu paid more than it was worth. Kestrel can't field a full strike team on its own, so the Association has lent it one more spear: Taeri Dokgo, whose sponsor wants a fort on her highlight reel. Kestrel wants you on it too, member or not.",
				dialogue = { { who = "Hyeongjun", line = "Areum thinks there's something of my sister's in that fort. I think she's wrong. I paid for it anyway." } },
				choices = {
					{
						label = "Plan the raid with Taeri",
						result = { intelligence = 1, setFlags = { "hc_05_with_taeri" }, next = "raid", log = "She argued with every line of your plan, and then followed it exactly. 'It's a good plan,' she said, as if the words cost money." },
					},
					{
						label = "Plan it with Kestrel, without her",
						result = { charisma = 1, setFlags = { "hc_05_kestrel_plan" }, next = "raid", log = "Taeri found out at the briefing. She said nothing at all, and stood at the very front of the line." },
					},
					{
						label = "Ask Hyeongjun why he paid",
						result = { intelligence = 1, setFlags = { "hc_05_why" }, next = "raid", log = "'Because Areum asked,' he said. 'And because if there is something of Jiwon's in there, I don't want a stranger to be the one who finds it.'" },
					},
				},
			},
			{
				key = "raid",
				title = "The Red Palisade",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Behind the palisade, an orc warcamp: braziers, banners of red hide, drums. In the second yard the orcs have Taeri Dokgo backed against a wall with her spear snapped in two, and their warchief is climbing down from his platform to deal with her himself. Round his neck on a cord hangs a roll of hide with a small bird drawn in its corner.",
				choices = {
					C.goIn({
						n = 5,
						label = "Go in for the warchief",
						hint = "A C-rank fort: two yards of orcs, then their warchief. Taeri is in the second yard.",
						boss = "hc_gral",
						stageName = "the orcs",
						win = { strength = 3, willpower = 2, money = share(3, 1), loot = { rank = 3, chance = 0.8 }, setFlags = { "hc_05_won", "hc_saved_taeri" }, next = "won", log = "The warchief went over backwards onto his own drum. Taeri was on her feet before it stopped rolling, holding half a spear and looking at you as if you'd insulted her." },
						lose = { vitality = hurt(3, 1), sanity = -5, next = "lost", cause = "Killed by an orc warchief in a C-rank fort", log = "The warchief's axe found you in the second yard. The last thing you saw was Taeri, with half a spear, stepping between you and it." },
						fled = { sanity = -4, next = "lost", log = "You pulled your party back to the palisade gate. Behind you Kestrel's strike team pushed on, and Taeri, with half a spear, held the second yard until they got there." },
					}),
					{
						label = "Get Taeri out the way you planned it",
						hint = "She argued with the plan, then learned it. She'll know where you're coming from.",
						requires = { flags = { "hc_05_with_taeri" } },
						clash = C.check("agility", 3, 5, "An orc warcamp in uproar"),
						win = { agility = 2, charisma = 1, setFlags = { "hc_saved_taeri", "hc_rival_respect" }, clearFlags = { "hc_rival_grudge" }, next = "aside", log = "She was exactly where the plan said she'd fall back to, and she came over the wall the moment you got there. 'Your plan,' she panted. 'Fine. It worked. Don't look at me like that.'" },
						lose = { vitality = { -34, -14 }, setFlags = { "hc_saved_taeri" }, next = "aside", log = "The plan held. Your ribs didn't. You both got out." },
					},
					{
						label = "Get Taeri out, and leave the warchief to Kestrel",
						hint = "She won't thank you for it.",
						requires = { notFlags = { "hc_05_with_taeri" } },
						clash = C.check("agility", 3, 7, "An orc warcamp in uproar"),
						win = { agility = 2, charisma = 1, setFlags = { "hc_saved_taeri" }, next = "aside", log = "You went over the wall of the second yard and came back with Taeri over your shoulder, protesting. Kestrel's strike team took the warchief while she was still telling you she'd had it handled." },
						lose = { vitality = { -34, -14 }, setFlags = { "hc_saved_taeri" }, next = "aside", log = "You got her out. It cost you a cracked rib and most of your dignity." },
					},
				},
			},
			{
				key = "won",
				title = "The Hide Map",
				text = "The roll of hide round the warchief's neck is a map, drawn in charcoal: a long corridor with doors along both sides, and beside each door the name of a place. You know some of them. A goblin cave. A kobold seam. A web. A crypt under a market. At the end of the corridor, one word: HALL. Taeri reads it over your shoulder, still holding half a spear.",
				dialogue = {
					{ who = "Taeri", line = "You came for me. Don't think that means I owe you." },
					{ who = "Taeri", line = "...Fine. I owe you." },
				},
				choices = {
					{
						label = "Give the map to Hyeongjun",
						result = { setFlags = { "hc_map_kestrel", "hc_clue_map" }, done = true, codex = { "lx_hc_map" }, log = "Hyeongjun unrolled it on the long table and laid his hand flat on the last word. 'Jiwon drew this,' he said. 'She never could draw a straight line.' It was the first time you'd seen him smile." },
					},
					{
						label = "Show it to Taeri properly",
						result = { setFlags = { "hc_rival_respect", "hc_clue_map", "close_" .. TAERI }, clearFlags = { "hc_rival_grudge" }, done = true, codex = { "lx_hc_map" }, log = "Taeri looked at it for a long time. 'Every Gate on this is one you've cleared,' she said. 'That isn't luck.' 'They left marks everywhere,' you said. 'I just kept looking.' She didn't argue, which was new." },
					},
					{
						label = "Take it to Doyeon's kitchen table",
						result = { setFlags = { "hc_map_doyeon", "hc_clue_map", "close_" .. DOYEON }, done = true, codex = { "lx_hc_map" }, log = "Doyeon laid it over her map of red pins. The doors on the hide lined up with the pins, one after another, like stepping stones. At the end of the line there was no pin yet." },
					},
				},
			},
			{
				key = "lost",
				title = "Carried Out of the Fort",
				text = "You wake in the back of Kestrel's van with Taeri Dokgo sitting across from you, her arm in a sling and a roll of hide across her knees. She carried you out of the second yard on her back, the strike team says, and then went back in for the warchief. She drops the hide map into your lap without a word: a corridor of doors drawn in charcoal, a place's name by each, and at the end, HALL.",
				choices = {
					{
						label = "Thank her",
						result = { setFlags = { "hc_rival_respect", "hc_clue_map", "close_" .. TAERI }, clearFlags = { "hc_rival_grudge" }, done = true, codex = { "lx_hc_map" }, log = "'Don't,' she said. 'If you thank me I'll have to be nice to you.' But she stayed in the van until you could sit up." },
					},
					{
						label = "Tell her you had it handled",
						result = { setFlags = { "hc_rival_grudge", "hc_clue_map" }, done = true, codex = { "lx_hc_map" }, log = "She laughed, short and real. 'Sure you did.' At every raid briefing for a year she introduced you as the one she carried." },
					},
				},
			},
			{
				key = "aside",
				title = "Out of the Yard",
				text = "Outside the palisade Taeri Dokgo sits on the verge and refuses to look at you. Kestrel's strike team brings the warchief's necklace out to Hyeongjun: a roll of hide, drawn in charcoal. A long corridor with doors along both sides, a place's name by each, and at the end of it, HALL. Taeri reads it upside down from where she's sitting.",
				choices = {
					{
						label = "Sit down next to Taeri",
						result = { setFlags = { "hc_rival_respect", "hc_clue_map", "close_" .. TAERI }, clearFlags = { "hc_rival_grudge" }, done = true, codex = { "lx_hc_map" }, log = "'You didn't have to come over the wall,' she said eventually. 'I know,' you said. She handed you half of her broken spear, for some reason, and you kept it." },
					},
					{
						label = "Go and look at the map",
						result = { intelligence = 1, setFlags = { "hc_map_kestrel", "hc_clue_map" }, done = true, codex = { "lx_hc_map" }, log = "Hyeongjun had laid his hand flat on the last word. 'Jiwon drew this,' he said. 'She never could draw a straight line.'" },
					},
				},
			},
		},
	}),
	C.side({
		n = 5,
		key = "spear",
		title = "Two Spears",
		when = { flags = { "hc_saved_taeri", "met_" .. TAERI }, notFlags = { "gone_" .. TAERI } },
		text = "Taeri Dokgo turns up at your door with two new spears wrapped in cloth and no explanation. 'My sponsor is paying for one,' she says. 'Pick. I'll know what kind of Hunter you are by which one.' One is plain ash and steel. The other has a gold dragon on the shaft.",
		choices = {
			{ label = "Pick the plain one", result = { strength = 1, setFlags = { "close_" .. TAERI, "hc_rival_respect" }, clearFlags = { "hc_rival_grudge" }, log = "'Correct,' she said, sounding annoyed about it. She took the dragon one back to her sponsor and the plain one home." } },
			{ label = "Pick the dragon", result = { charisma = 1, log = "'Wrong,' she said, delighted, as if you'd finally given her something to beat. She came back the next week to spar." } },
			{ label = "Ask why she cares what you think", requires = TAERI_HERE, result = { setFlags = { "hc_rival_respect" }, log = "She opened her mouth, closed it, and handed you both spears. 'Keep them,' she said, and left before you could answer." } },
		},
	}),

	-- ══ 6. THE QUIET WOOD ══════════════════════════════════════════════════════
	C.chapter({
		n = 6,
		title = "The Quiet Wood",
		minAge = 19,
		cards = {
			{
				key = "open",
				title = "A Gate in the Glasshouses",
				text = "A C-rank Gate has opened in the botanical gardens, among the glasshouses, and the trees on the other side of it are older than any on Earth. Forest elves, the reading says, and wolves. The Association expects a hard raid: elves set traps, and they talk, and they don't like visitors. Doyeon asks to come as far as the tape. 'Elves remember things,' she says. 'Ask them about seven walkers.'",
				choices = {
					{
						label = "Plan to talk before you fight",
						result = { charisma = 1, setFlags = { "hc_06_talk" }, next = "raid", log = "You learned the one phrase of greeting the Association's linguists had ever got an elf to answer. It was mostly a bow." },
					},
					{
						label = "Plan to fight, and listen if it talks",
						result = { strength = 1, setFlags = { "hc_06_fight" }, next = "raid", log = "'Elves talk to the ones who win,' you said. Doyeon didn't argue, which you noticed." },
					},
					{
						label = "Bring Ujin to hold the glasshouse door",
						requires = UJIN_HERE,
						result = { setFlags = { "hc_06_ujin", "close_" .. UJIN }, next = "raid", log = "Ujin planted his shield in the doorway of the palm house. 'Nothing gets past me,' he said. 'Including butterflies. Sorry, butterflies.'" },
					},
				},
			},
			{
				key = "raid",
				title = "The Quiet Wood",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Inside it's dusk under trees as wide as houses, lanterns hung from the branches, and arrows already standing in the bark beside your head: a warning. Wolves pace you through the undergrowth, just out of sight. A voice comes out of the trees from somewhere far ahead, clear and unhurried. 'You walk like them,' it says. 'Like people looking for a door.'",
				choices = {
					C.goIn({
						n = 6,
						label = "Go in",
						hint = "A C-rank wood: two glades of elves and wolves, then the elf herself.",
						boss = "hc_ilvaren",
						stageName = "the elves and their wolves",
						win = { strength = 3, willpower = 2, money = share(3, 1), loot = { rank = 3, chance = 0.8 }, setFlags = { "hc_06_won" }, next = "won", log = "Ilvaren went down on one knee in the leaves with her staff broken across it, and laughed, as if she'd been waiting a long time to lose." },
						lose = { vitality = hurt(3, 1), sanity = -5, next = "lost", cause = "Killed by an elf warden in a C-rank wood", log = "The roots came up through the floor and closed over you. Your party cut you free and carried you out through the glasshouses." },
						fled = { sanity = -4, next = "lost", log = "You pulled back through the trees with arrows following you. The strike team behind you finished it, and listened, because she talked." },
					}),
					{
						label = "Call back into the trees, as you practised",
						hint = "You learned the greeting. Elves talk to some people.",
						requires = { flags = { "hc_06_talk" } },
						clash = C.check("charisma", 3, 5, "An elf who has heard every lie"),
						win = { charisma = 2, next = "parley", log = "You gave the greeting and the bow. After a long silence, the voice in the trees laughed." },
						lose = { sanity = -3, next = "aside", log = "'No,' said the voice, kindly, and the wolves came out of the trees. The strike team pulled you back and went in themselves." },
					},
					{
						label = "Call back into the trees",
						hint = "Elves talk to some people. Not many, and not strangers.",
						requires = { notFlags = { "hc_06_talk" } },
						clash = C.check("charisma", 3, 9, "An elf who has heard every lie"),
						win = { charisma = 2, next = "parley", log = "You called out that you were looking for seven people. After a long silence, the voice in the trees said: 'Then come and sit.'" },
						lose = { sanity = -3, next = "aside", log = "'No,' said the voice, kindly, and the wolves came out of the trees. The strike team pulled you back and went in themselves." },
					},
					{
						label = "Hold the glasshouse door for the raid",
						hint = "Wolves go round. Something has to be at the door.",
						clash = C.check("vitality", 3, 6, "Wolves at the door"),
						win = { willpower = 2, strength = 1, next = "aside", log = "Three wolves tried the door. None of them tried it twice." },
						lose = { vitality = { -34, -14 }, next = "aside", log = "A wolf the size of a pony went through the door, and through you. The strike team's Healer put you back together on a bench among the orchids." },
					},
				},
			},
			{
				key = "parley",
				title = "The Elf Who Talked",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "At the shrine gate in the heart of the wood an elf in grey sits on the steps with a staff of living wood across her knees, and tells you about seven walkers who came through her wood, tired and polite, following a bell, asking the way to a hall with no other side. Then she stands. 'Now,' she says, almost kindly, 'I am still the heart of this place, and your friends outside want their Gate closed.'",
				choices = {
					C.goIn({
						n = 6,
						label = "Pick your weapon up",
						hint = "She's told you what she knows. Now she'll fight you for the Gate.",
						boss = "hc_ilvaren",
						stageName = "the elves and their wolves",
						win = { strength = 3, willpower = 2, money = share(3, 1), loot = { rank = 3, chance = 0.8 }, setFlags = { "hc_06_won", "hc_06_talked" }, next = "won", log = "She fought the way she talked: clearly, without hurrying. When it was over she sat back down on the shrine steps, broken staff across her knees, and smiled." },
						lose = { vitality = hurt(3, 1), sanity = -5, setFlags = { "hc_06_talked" }, next = "lost", cause = "Killed by an elf warden in a C-rank wood", log = "The roots came up through the floor and closed over you. Your party cut you free and carried you out through the glasshouses." },
						fled = { sanity = -4, setFlags = { "hc_06_talked" }, next = "lost", log = "You stepped back. She inclined her head, as if that was an answer too, and let you go. The strike team finished it." },
					}),
					{
						label = "Leave her to the strike team",
						hint = "You came for what she knew.",
						result = { intelligence = 2, setFlags = { "hc_06_talked", "hc_clue_elf", "hc_elf_keeper" }, done = true, codex = { "lx_hc_long_hall" }, log = "You stepped back and let the strike team go in. Ilvaren met them at the shrine and fought them well, and the Gate closed an hour later with every word she'd said written in your notebook." },
					},
				},
			},
			{
				key = "won",
				title = "What the Elf Said",
				text = "Ilvaren kneels in the leaves with her staff broken across her knees. 'They came through my wood following a bell,' she says. 'Seven of them, tired and polite. They asked the way to a hall that has no other side. I told them the truth: that the hall keeps what the doors forget, and that its keeper does not give things back.' Around you, very slowly, the Gate begins to close.",
				choices = {
					{
						label = "Ask her where the door is",
						result = { intelligence = 2, setFlags = { "hc_elf_door", "hc_clue_elf" }, done = true, codex = { "lx_hc_long_hall" }, log = "'Where the doors forget,' she said. 'At the end of every Gate that closes with someone in the wrong room.' Then the light changed, the wood began to fold away like a book closing, and she let it take her." },
					},
					{
						label = "Ask her about the keeper",
						result = { intelligence = 1, setFlags = { "hc_elf_keeper", "hc_clue_elf" }, done = true, codex = { "lx_hc_long_hall" }, log = "'A warden,' she said. 'It keeps a long hall, and in the hall everything the closing doors leave behind. Lunchboxes. Pickaxes. People. It catalogues them. It is very tidy.' She said tidy as if it were the worst word she knew." },
					},
					{
						label = "Thank her",
						result = { charisma = 2, setFlags = { "hc_clue_elf" }, done = true, codex = { "lx_hc_long_hall" }, log = "She looked at you, surprised. 'No one thanks the heart of a Gate,' she said. 'The seven did.' The wood folded away around her, slowly, like a book closing." },
					},
				},
			},
			{
				key = "lost",
				title = "The Wood Lets You Go",
				text = "You wake up outside the glasshouses with leaves in your hair and the Gate already closed: the strike team finished it while your party carried you out. Doyeon is sitting beside your stretcher with a page of notes. 'The elf talked,' she says. 'Before the end. Seven walkers. A hall with no other side, and a keeper who doesn't give things back.'",
				choices = {
					{
						label = "Read Doyeon's notes",
						result = { intelligence = 1, setFlags = { "hc_clue_elf", "hc_elf_keeper" }, done = true, codex = { "lx_hc_long_hall" }, log = "Doyeon's handwriting got worse toward the end of the page. The last line said: it is very tidy. She'd underlined it twice." },
					},
					{
						label = "Ask Doyeon if she's all right",
						result = { setFlags = { "hc_clue_elf", "close_" .. DOYEON }, done = true, codex = { "lx_hc_long_hall" }, log = "'No,' she said. 'Yes. Ask me again when they're home.'" },
					},
				},
			},
			{
				key = "aside",
				title = "From the Door",
				text = "From the glasshouse door you hear the fight at the shrine go on a long time, and then stop. The strike team comes out with a page of notes: the elf talked before the end. Seven walkers, following a bell. A hall with no other side, where everything the closing doors forget is kept, and a keeper who doesn't give things back.",
				choices = {
					{
						label = "Copy the notes for Doyeon",
						result = { intelligence = 1, setFlags = { "hc_clue_elf", "hc_elf_keeper" }, done = true, codex = { "lx_hc_long_hall" }, log = "You copied them out twice, carefully, and drove one copy to Doyeon's kitchen table that night." },
					},
					{
						label = "Ask the strike team what she was like",
						result = { charisma = 1, setFlags = { "hc_clue_elf" }, done = true, codex = { "lx_hc_long_hall" }, log = "'Sad,' the strike leader said, after thinking about it. 'And polite. She said to tell whoever was asking that the seven said thank you.'" },
					},
				},
			},
		},
	}),
	C.side({
		n = 6,
		key = "dinner",
		title = "Your Favourite Food",
		when = { hasRelation = { "mother", "father" } },
		text = "Your family has made all your favourite food, which means they want to talk about something. They've read about the Gate in the glasshouses. They've read about elves. There's a newspaper folded beside your plate with a photo of the strike team carrying someone out, and they don't know it was you.",
		choices = {
			{ label = "Tell your mother about the Wren Team", requires = { hasRelation = "mother" }, result = { sanity = 4, charisma = 1, log = "Your mother listened all the way through and then said, 'Seven families have been waiting all this time.' She put more food on your plate, which is how she says be careful." } },
			{ label = "Tell your father about the Wren Team", requires = { hasRelation = "father" }, result = { sanity = 4, willpower = 1, log = "Your father was quiet for a long time. Then he asked whether anyone was helping the families. You said a guild was. He said good, and meant it." } },
			{ label = "Talk about anything else", result = { sanity = 2, log = "You talked about the neighbours, the price of cabbages and a cousin's new dog. It was the best evening you'd had in months." } },
		},
	})
)
