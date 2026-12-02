--[[
	THE HUNTER'S CHAPTERS, E-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		1  The Probation Gate    a rookie's first Gate, the instructor at its mouth, a partner
		                         for the halls, and a brass pin under a goblin's hoard
		2  Seven Marks           a kobold seam under a car park, a spear prodigy who doesn't
		                         wait for anyone, and a bird scratched into the rock
	The Wren Team (seven Hunters of the Kestrel Guild, lost in a Gate in the second year) is
	the campaign's own mystery: nothing here is canon, and no canon person is in it.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local UJIN = C.CAST.ujin.id
local UJIN_HERE = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN } }

return C.join(
	-- ══ 1. THE PROBATION GATE ═══════════════════════════════════════════════════
	C.chapter({
		n = 1,
		title = "The Probation Gate",
		minAge = 17,
		chance = 0.7,
		when = { maxAge = 50 },
		cards = {
			{
				key = "open",
				title = "Probation",
				text = "Every licence comes with a probation raid, sooner or later: an E-rank Gate the Association keeps back for its newest Hunters, and an instructor at its mouth who has seen everything a rookie can do wrong. Yours is Doyeon Maeng, a Ranger who stopped going into Gates years ago, with a brass pin on her collar and a clipboard she never writes on. Six others wait at the tape. One of them, a Tanker as broad as a door, is trying very hard not to look nervous.",
				dialogue = { { who = "Doyeon", line = "Rule one: nobody here is a hero today. Rule two: whatever you find in there, you show me." } },
				choices = {
					{
						label = "Ask her what rookies get wrong",
						hint = "She's done this a thousand times.",
						result = { intelligence = 1, setFlags = { "hc_by_the_book" }, meet = { who = "doyeon", kind = "mentor", bond = 40 }, next = "raid", log = "'They look at the boss,' Doyeon said. 'Look at the floor. The floor tells you what's coming.' You wrote it on the back of your hand." },
					},
					{
						label = "Introduce yourself to the nervous Tanker",
						hint = "Somebody should.",
						result = { charisma = 1, setFlags = { "hc_ujin_first" }, meet = { who = "doyeon", kind = "mentor", bond = 34 }, next = "raid", log = "His name was Ujin Seong, and his handshake nearly broke your fingers. 'Sorry! Sorry. Mana. I'm still getting used to it.' You decided you'd go in beside him." },
					},
					{
						label = "Step up to the Gate first",
						hint = "Let the instructor see who you are.",
						result = { strength = 1, setFlags = { "hc_noticed" }, meet = { who = "doyeon", kind = "mentor", bond = 28 }, next = "raid", log = "You walked up to the Gate before anyone else. Doyeon looked at you for a long second and wrote nothing on her clipboard, which was somehow worse than a note." },
					},
				},
			},
			{
				key = "raid",
				title = "The Probation Gate",
				art = "underpass",
				tags = { "gate", "story" },
				text = "Through the Gate it's a limestone cave that drips. Goblins, the reading says: a nest of them in the hall, and a chieftain at the back who has been collecting shiny things. 'Hall first, then the boss,' Doyeon says. 'I'm at the mouth. Past the first bend nothing electric works, so if you need me, shout.'",
				choices = {
					C.goIn({
						n = 1,
						label = "Go in",
						hint = "Your first Gate: an E-rank, its hall and then its boss. Whoever you raid with comes in behind you.",
						halls = 1,
						boss = "hc_brassjaw",
						stageName = "the goblins",
						win = { strength = 2, willpower = 1, money = share(1, 1), loot = { rank = 1, chance = 0.6 }, setFlags = { "hc_01_won" }, next = "won", log = "The chieftain went down in a heap of stolen trinkets: keys, spoons, a phone, a bicycle bell. In the middle of it, something brass, shaped like a small bird." },
						lose = { vitality = hurt(1, 1), sanity = -3, next = "lost", cause = "Killed on a probation raid", log = "The chieftain was faster than anything that size should be. Doyeon came in at the shout and carried you out over her shoulder like a sack of rice." },
						fled = { sanity = -2, next = "lost", log = "You backed out of the boss room. Doyeon went past you the other way, and the chieftain was down four arrows later. She didn't say a word about it, which was kind." },
					}),
					{
						label = "Carry for the others",
						hint = "The crystal bags and the rope back. Nobody fails probation for being careful.",
						clash = C.check("intelligence", 1, 2, "A cave that drips in the dark"),
						win = { intelligence = 1, money = { 1, 1 }, next = "aside", log = "You hauled crystal bags and kept the rope taut while the others took the chieftain." },
						lose = { vitality = { -8, -3 }, next = "aside", log = "A goblin came out of a crack at the bag line. You kept the bags. The bruise kept you company for a week." },
					},
				},
			},
			{
				key = "won",
				title = "The Brass Wren",
				text = "At the Gate's mouth you show Doyeon the pin, as she told you to. She turns it over, and for a moment she stops breathing. Scratched small on the back: J.S. WREN 1. 'This came from a Gate in another part of the city,' she says. 'Years ago. It closed with seven people still inside.' The Tanker from the tape is hovering beside you with two cans of coffee, one of them for you.",
				dialogue = { { who = "Doyeon", line = "You did well in there. That's the other thing I'm meant to say. You did well." } },
				choices = {
					{
						label = "Ask her about the seven",
						result = { intelligence = 1, setFlags = { "hc_wren_known", "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 42, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation", "lx_hc_wren_team" }, log = "'The Wren Team,' she said. 'The Kestrel Guild's first strike team. I was their eighth. I wasn't in there that day.' She didn't say anything else, and you didn't ask. Ujin Seong gave you the coffee and stayed until she'd gone." },
					},
					{
						label = "Give her the pin, and let it be",
						result = { charisma = 1, setFlags = { "hc_pin_given", "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 40, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation" }, log = "She closed her hand around it. 'Thank you,' she said, in a voice that meant a great deal more than thank you. Ujin Seong, the Tanker, gave you the coffee and asked if you wanted to raid together sometime." },
					},
					{
						label = "Keep the pin until she tells you what it is",
						hint = "It's yours. You found it.",
						result = { setFlags = { "hc_pin_kept", "hc_clue_pin", "hc_wren_known" }, meet = { who = "ujin", kind = "friend", bond = 36, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation", "lx_hc_wren_team" }, log = "'Fair,' she said, after a while. 'That's fair. Come to the branch on Friday. I'll tell you over noodles.' On Friday she told you about the Wren Team, and you kept the pin, and she let you." },
					},
				},
			},
			{
				key = "lost",
				title = "Probation, Passed",
				text = "You come to on a folding cot at the Gate's mouth with a cold pack on your head. Doyeon finished the chieftain. Now she's sitting on an upturned crate, turning something over in her fingers: a brass pin shaped like a bird, from the chieftain's hoard. She is very quiet. On the next cot, the big Tanker from the tape gives you a thumbs up with a bandaged hand.",
				choices = {
					{
						label = "Ask her what it is",
						result = { setFlags = { "hc_wren_known", "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 40, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation", "lx_hc_wren_team" }, log = "'Something that shouldn't be here,' she said. Later, over noodles, she told you: the Wren Team, seven people, a Gate that closed with them inside. The Tanker on the cot, Ujin Seong, listened to the whole thing and cried a bit." },
					},
					{
						label = "Ask whether you passed",
						result = { sanity = 2, setFlags = { "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 38, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation" }, log = "'You walked back out,' Doyeon said, not looking up from the pin. 'That's the whole test.' The Tanker on the next cot introduced himself as Ujin Seong and asked if you were free next week." },
					},
				},
			},
			{
				key = "aside",
				title = "What the Hoard Held",
				text = "Sorting the chieftain's hoard at the Gate's mouth, under the keys and the spoons and somebody's bicycle bell, you find a brass pin shaped like a small bird, and hand it to Doyeon. She goes very still. 'Where exactly?' Under the nest, you tell her. Under everything. She looks at the closing Gate as if it has just said her name.",
				choices = {
					{
						label = "Ask her what's wrong",
						result = { intelligence = 1, setFlags = { "hc_wren_known", "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 40, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation", "lx_hc_wren_team" }, log = "'The Wren Team,' she said at last. 'Seven people. I was meant to be the eighth.' The Tanker who'd fought the chieftain, Ujin Seong, sat down on the kerb beside you both and didn't say anything, which was exactly right." },
					},
					{
						label = "Give her a minute",
						result = { charisma = 1, setFlags = { "hc_clue_pin" }, meet = { who = "ujin", kind = "friend", bond = 38, age = { 19, 24 } }, done = true, codex = { "lx_hc_probation" }, log = "You gave her the minute, and then another. The Tanker from the boss room, Ujin Seong, brought three cans of coffee and handed them round without asking." },
					},
				},
			},
		},
	}),
	C.side({
		n = 1,
		key = "ujin",
		title = "Ujin's Offer",
		when = UJIN_HERE,
		text = "Ujin Seong finds you outside the branch with a printout of the public raid board and three Gates circled in red pen. 'I'm a Tanker,' he says. 'Tankers need someone to stand in front of. I mean, behind. In front of me. You know what I mean.' He's gone a bit pink.",
		choices = {
			{ label = "Raid with him", hint = "A Tanker who turns up early with sandwiches.", result = { charisma = 1, strength = 1, setFlags = { "hc_ujin_pair", "close_" .. UJIN }, log = "You did all three Gates with him that month. He stood in front of everything and apologised to most of it." } },
			{ label = "Maybe later", result = { log = "'Later's good,' he said. 'Later's great.' He kept the printout, folded small, in his wallet." } },
		},
	}),

	-- ══ 2. SEVEN MARKS ══════════════════════════════════════════════════════════
	C.chapter({
		n = 2,
		title = "Seven Marks",
		minAge = 17,
		cards = {
			{
				key = "open",
				title = "The Mine Under the Car Park",
				text = "A Gate has opened on the lowest level of a car park: an E-rank, a kobold mine, the reading says. Doyeon calls you herself. 'There's something I want looked at in there, and I don't go into Gates any more.' She sends a sketch: a small bird, seven marks beside it, an arrow. 'If you see this on a wall, remember where.'",
				choices = {
					{
						label = "Call Ujin",
						hint = "He's been waiting for a reason.",
						requires = UJIN_HERE,
						result = { setFlags = { "hc_02_ujin", "close_" .. UJIN }, next = "raid", log = "Ujin turned up with a headlamp, a spare headlamp, and a sandwich for each of you." },
					},
					{
						label = "Sign the public roster for it",
						result = { setFlags = { "hc_02_roster" }, next = "raid", log = "The roster filled in an hour. One name at the bottom made the clerk sit up: Taeri Dokgo, the spear prodigy every big guild had called the week she measured." },
					},
					{
						label = "Read the old file first",
						hint = "The Association keeps everything.",
						result = { intelligence = 1, setFlags = { "hc_02_file" }, next = "raid", log = "The file on the Wren Team was nine pages. Six were blacked out. The last line said: Gate closed, 14:02. Raid presumed lost. Someone had underlined presumed, in pencil, a long time ago." },
					},
				},
			},
			{
				key = "raid",
				title = "Kobold Seam",
				art = "underpass",
				tags = { "gate", "story" },
				text = "Rail lines, timber props and the tick-tick of picks in the dark: the kobolds have been mining this place since long before anyone opened a door into it. Halfway down the first gallery, a young Hunter with a spear and a famous guild's jacket strides past your party without slowing down. 'Taeri Dokgo,' she says over her shoulder. 'Try to keep up.'",
				choices = {
					C.goIn({
						n = 2,
						label = "Go in after the boss",
						hint = "An E-rank seam: a gallery of kobolds, then their tunnel-boss.",
						halls = 1,
						boss = "hc_skrit",
						stageName = "the kobolds",
						win = { strength = 2, willpower = 1, money = share(1, 1.1), loot = { rank = 1, chance = 0.7 }, setFlags = { "hc_02_won" }, next = "won", log = "The tunnel-boss went down under a fall of loose rock. Taeri Dokgo arrived a breath later, furious, and found you standing on its pick." },
						lose = { vitality = hurt(1, 1), sanity = -3, next = "lost", cause = "Killed in a kobold seam under a car park", log = "A prop gave way and the gallery came down on you. Your party dug you out. Somewhere ahead, Taeri finished the boss without you." },
						fled = { sanity = -2, next = "lost", log = "You pulled your party back from the boss's gallery. Taeri Dokgo didn't pull back. She came out twenty minutes later, dusty and smug, with the boss's whistle round her neck." },
					}),
					{
						label = "Follow the walls instead of the fight",
						hint = "Doyeon asked you to look. The side galleries go deeper than the boss room.",
						clash = C.check("intelligence", 1, 3, "Side galleries in the dark"),
						win = { intelligence = 2, next = "marks", log = "You let the others take the boss and followed the walls down." },
						lose = { vitality = { -8, -3 }, next = "marks", log = "A gallery floor gave way under you. You climbed out of the hole into a dead end, and stopped, because of what was on its wall." },
					},
				},
			},
			{
				key = "won",
				title = "Seven Marks",
				text = "Behind the boss's seat, where the kobolds had been digging toward something, the rock is scratched with a small bird, seven marks, and an arrow pointing down into solid stone. Taeri Dokgo looks at it over your shoulder. 'Graffiti,' she says. Then, more quietly: 'In a Gate that opened this morning?'",
				choices = {
					{
						label = "Tell her what it is",
						result = { charisma = 1, setFlags = { "hc_rival_respect", "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 34, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "You told her about the Wren Team. She listened all the way through, which you hadn't expected. 'Seven people,' she said. 'Huh.' Then she gave you her number, like a challenge." },
					},
					{
						label = "Tell her it's nothing",
						result = { setFlags = { "hc_rival_grudge", "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 22, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "'Fine,' she said, and looked at it for a long moment, memorising it. She walked out ahead of you as if the boss had been hers, and told the clerk it nearly was." },
					},
				},
			},
			{
				key = "lost",
				title = "Taeri's Boss",
				text = "You come round at the Gate's mouth. Taeri Dokgo finished the tunnel-boss; her name is first on the report, and she makes sure you see it. A porter hands you a phone with a photo on it, taken behind the boss's seat: a bird scratched into the rock, seven marks beside it, an arrow pointing down. 'Your instructor said you'd want this,' the porter says.",
				choices = {
					{
						label = "Thank Taeri for finishing it",
						result = { charisma = 1, setFlags = { "hc_rival_respect", "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 32, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "She blinked, as if nobody had ever thanked her for anything. 'You were in the way,' she said. 'But you went in. Most of them didn't.' She walked off before you could answer." },
					},
					{
						label = "Say nothing to her",
						result = { setFlags = { "hc_rival_grudge", "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 20, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "You said nothing. She said nothing back, very loudly. By the next morning the clip of her with the boss's whistle had half a million views." },
					},
				},
			},
			{
				key = "marks",
				title = "The Long Way Round",
				text = "While the others fight, you follow the side galleries down, and down. At the bottom of a dead end, under a kobold's lamp, someone has scratched a small bird into the rock, and seven marks, and an arrow pointing deeper than the dungeon goes. When you climb back up, Taeri Dokgo is sitting on the tunnel-boss with her name already on the report.",
				choices = {
					{
						label = "Show her what you found",
						result = { intelligence = 1, setFlags = { "hc_rival_respect", "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 34, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "She came down to look, grumbling all the way, and then stood in front of the wall for a full minute. 'You came in here for that,' she said. 'Not the boss.' She sounded like she was revising something." },
					},
					{
						label = "Let her have her boss",
						result = { setFlags = { "hc_clue_marks" }, meet = { who = "taeri", kind = "rival", bond = 26, age = { 19, 23 } }, done = true, codex = { "lx_hc_marks" }, log = "You photographed the wall and said nothing. Taeri Dokgo looked at your dusty knees and your empty hands and decided, visibly, that you weren't worth worrying about. She'd find out." },
					},
				},
			},
		},
	}),
	C.side({
		n = 2,
		key = "news",
		title = "On the News",
		when = { hasRelation = { "mother", "father" } },
		text = "A clip from the kobold raid has gone around: Taeri Dokgo on top of a tunnel-boss, and in the background, small and covered in dust, you. Your family has watched it eleven times. Somebody has paused it on the frame where you're most visible and sent a photo of the screen to everyone they know.",
		choices = {
			{ label = "Call your mother", requires = { hasRelation = "mother" }, result = { sanity = 3, charisma = 1, log = "Your mother asked if you were eating, if you were sleeping, and if the girl with the spear was nice. You said yes, mostly, and no." } },
			{ label = "Call your father", requires = { hasRelation = "father" }, result = { sanity = 3, willpower = 1, log = "Your father said he'd watched it eleven times and then admitted it was fourteen. He asked what the kobolds smelled like. He's like that." } },
			{ label = "Let them watch it a twelfth time", result = { sanity = 1, log = "You didn't call. You heard about it anyway, at the next family dinner, in great detail, with the clip playing on the television." } },
		},
	})
)
