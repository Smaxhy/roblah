--[[
	THE HUNTER'S CHAPTERS, A-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		9  The Sunken Stair      the lodestone points at the harbour; Taeri's licence, her
		                         sponsor's camera, a drowned temple, Jiwon's sword, and a green
		                         door that only opens from the other side
		10 The Ember Steward     the Warden's own steward asks to talk, and tells you where the
		                         Long Hall will open, and when
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local UJIN, DOYEON, TAERI, HYEONGJUN = C.CAST.ujin.id, C.CAST.doyeon.id, C.CAST.taeri.id, C.CAST.hyeongjun.id
local DOYEON_HERE = { flags = { "met_" .. DOYEON }, notFlags = { "gone_" .. DOYEON } }

return C.join(
	-- ══ 9. THE SUNKEN STAIR ════════════════════════════════════════════════════
	C.chapter({
		n = 9,
		title = "The Sunken Stair",
		minAge = 21,
		cards = {
			{
				key = "open",
				title = "Where the Stone Points",
				text = "The lodestone stops turning on a Tuesday and points, hard, at the harbour. Three days later an A-rank Gate opens under the water off the breakwater: a drowned ruin, the divers say, with a stair going down and a door at the bottom of it. Taeri Dokgo calls you before the Association does. Her guild has the licence, and her sponsor wants her to find 'the lost team' on camera.",
				dialogue = { { who = "Taeri", line = "I don't care about the camera. I care that you've got there first every time. Not this time. Come with me." } },
				choices = {
					{
						label = "Go in as Taeri's second",
						result = { setFlags = { "hc_09_taeri", "close_" .. TAERI }, next = "raid", log = "'Second,' she said. 'Good. Stay on my left and don't argue.' You argued. She seemed to like it." },
					},
					{
						label = "Bring your own party, under her licence",
						result = { setFlags = { "hc_09_own" }, next = "raid", log = "'Fine,' she said. 'Separate parties, same door. Race you to the bottom.'" },
					},
					{
						label = "Tell Hyeongjun before you go",
						hint = "You promised him the forge was the last one.",
						requires = { flags = { "hc_08_promise", "met_" .. HYEONGJUN }, notFlags = { "gone_" .. HYEONGJUN } },
						result = { setFlags = { "hc_09_told_h", "close_" .. HYEONGJUN }, next = "raid", log = "He didn't shout. He said 'Come back,' twice, like a man checking a lock, and went to stand on the harbour wall where he could see the water." },
					},
				},
			},
			{
				key = "raid",
				title = "The Sunken Stair",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Black water to the knee over a floor of broken columns, and a stair that goes down into darker water. The naga have made a temple of it; their singing comes up the stair like steam. At the bottom the matriarch lies coiled round a door of green stone carved with keys, and across her coils, like a trophy, lies a sword with a kestrel on the guard.",
				choices = {
					C.goIn({
						n = 9,
						label = "Go down the stair",
						hint = "An A-rank temple: two flooded halls, then the matriarch at the door.",
						boss = "hc_sivhra",
						stageName = "the naga",
						win = { strength = 5, willpower = 3, money = share(5, 1), loot = { rank = 5, chance = 0.9, shinyBoost = 1.5 }, setFlags = { "hc_09_won" }, next = "won", log = "The matriarch slid down into the black water and didn't come up. The sword lay on the bottom step where her coils had been, with the green door behind it." },
						lose = { vitality = hurt(5, 1), sanity = -7, next = "lost", cause = "Drowned at the bottom of a stair in an A-rank Gate", log = "The water rose to your chest, then over your head. Somebody's hand found your collar in the dark and didn't let go." },
						fled = { sanity = -5, next = "lost", log = "You pulled back up the stair with the water rising behind you. Taeri didn't. She came up an hour later, soaked, with a sword in both hands." },
					}),
					{
						label = "Get the sword while Taeri holds her",
						hint = "Under the black water and across her coils, and back.",
						requires = { flags = { "hc_09_taeri" } },
						clash = C.check("agility", 5, 14, "A naga matriarch's coils"),
						win = { agility = 3, next = "aside", log = "You went under the black water and across her coils while Taeri kept the matriarch busy, and came up on the bottom step with the sword in your hands and no air left in you at all." },
						lose = { vitality = { -90, -40 }, next = "aside", log = "Her coils caught you on the way back. Taeri cut you loose. The sword came up with you, somehow." },
					},
					{
						label = "Hold the top of the stair",
						hint = "Somebody has to keep the way out open.",
						requires = { notFlags = { "hc_09_taeri" } },
						clash = C.check("vitality", 5, 12, "Naga coming up the stair"),
						win = { willpower = 3, strength = 2, next = "aside", log = "You held the top of the stair while the water rose to your waist. Nothing came up it that went back down." },
						lose = { vitality = { -90, -40 }, next = "aside", log = "Something came up the stair under the water. You found out what it was the hard way. The way out stayed open." },
					},
				},
			},
			{
				key = "won",
				title = "Jiwon's Sword",
				text = "The sword is Jiwon Seonu's: her name is on the blade, worn almost smooth. Behind it the green door is carved with a thousand small keys, and in its middle is a keyhole shaped exactly like a lodestone. It doesn't open. Taeri lays her palm flat on it. 'It's a one-way door,' she says. 'It only opens from the other side.' Over the stair her sponsor's camera drone circles, recording.",
				choices = {
					{
						label = "Let Taeri carry the sword out, on camera",
						result = { setFlags = { "hc_sword_taeri", "hc_rival_respect", "hc_clue_sword", "close_" .. TAERI }, clearFlags = { "hc_rival_grudge" }, done = true, codex = { "lx_hc_one_way_door" }, log = "She carried it up out of the water in both hands and said nothing to the camera at all. Her sponsor was furious. She took the sword straight to the Kestrel Guild and laid it on the long table." },
					},
					{
						label = "Carry it out yourself, for the Kestrel Guild",
						result = { setFlags = { "hc_sword_kestrel", "hc_clue_sword" }, done = true, codex = { "lx_hc_one_way_door" }, log = "You carried it up the stair yourself. Taeri walked behind you and for once said nothing. At the long table, Hyeongjun held his sister's sword across his knees for an hour without speaking." },
					},
					{
						label = "Turn the drone off",
						result = { charisma = 2, setFlags = { "hc_09_no_camera", "hc_clue_sword", "close_" .. TAERI }, done = true, codex = { "lx_hc_one_way_door" }, log = "Taeri watched you do it and laughed, the first real laugh you'd ever heard from her. 'They'll sue me,' she said. 'Good.'" },
					},
					{
						label = "Try the lodestone in the keyhole",
						requires = { flags = { "hc_lodestone_mine" } },
						result = { intelligence = 2, setFlags = { "hc_knock", "hc_clue_sword" }, done = true, codex = { "lx_hc_one_way_door" }, log = "It fitted. It turned. The door didn't open. But from somewhere very far behind it, faint as a pulse, something knocked back: three times, then twice. Taeri went white. 'That's a knock,' she said. 'That's somebody's knock.'" },
					},
				},
			},
			{
				key = "lost",
				title = "Brought Up the Stair",
				text = "You come round on the breakwater wrapped in foil, coughing up harbour water. Taeri sits beside you, soaked to the skin, with a sword across her knees: Jiwon Seonu's, the name worn almost smooth on the blade. 'There's a door down there,' she says, before you can ask. 'Green. Carved with keys. It doesn't open from our side.'",
				choices = {
					{
						label = "Thank her",
						result = { setFlags = { "hc_rival_respect", "hc_clue_sword", "hc_sword_taeri", "close_" .. TAERI }, clearFlags = { "hc_rival_grudge" }, done = true, codex = { "lx_hc_one_way_door" }, log = "'You'd have done it for me,' she said. And then, because she was Taeri: 'Slower. You'd have done it slower.'" },
					},
					{
						label = "Ask her to give the sword to Kestrel",
						result = { setFlags = { "hc_sword_kestrel", "hc_clue_sword" }, done = true, codex = { "lx_hc_one_way_door" }, log = "She looked at the sword for a long moment, then at the camera drone overhead, then at you. 'Fine,' she said. 'Not for you. For her.'" },
					},
				},
			},
			{
				key = "aside",
				title = "The Sword on the Step",
				text = "When the singing stops, the strike team brings up the last of it: word of a green door at the bottom carved with a thousand keys, which doesn't open from this side; and the sword the matriarch was lying on, with a kestrel on the guard and Jiwon Seonu's name worn almost smooth on the blade.",
				choices = {
					{
						label = "Take the sword to the Kestrel Guild",
						result = { setFlags = { "hc_sword_kestrel", "hc_clue_sword" }, done = true, codex = { "lx_hc_one_way_door" }, log = "Hyeongjun held his sister's sword across his knees at the long table for an hour without speaking. Then he hung it on the wall, under her photograph." },
					},
					{
						label = "Give it to Taeri to carry",
						result = { setFlags = { "hc_sword_taeri", "hc_clue_sword", "close_" .. TAERI }, done = true, codex = { "lx_hc_one_way_door" }, log = "Taeri carried it to the Kestrel Guild herself, and refused to let her sponsor's camera crew in through the door." },
					},
				},
			},
		},
	}),
	C.side({
		n = 9,
		key = "sponsor",
		title = "Taeri's Sponsor",
		when = { flags = { "hc_rival_respect", "met_" .. TAERI }, notFlags = { "gone_" .. TAERI } },
		text = "Taeri Dokgo's sponsor has dropped her: the sword went to a small guild instead of a highlight reel, and the contract had a clause about that. She tells you this sitting on the kerb outside your building at eleven at night, eating convenience-store kimbap, as if it's funny. It's mostly funny.",
		choices = {
			{ label = "Tell her to talk to the Kestrel Guild", result = { charisma = 1, setFlags = { "hc_taeri_kestrel", "close_" .. TAERI }, log = "'Kestrel can't afford me,' she said. Then, after a while: 'Do you think they'd have me anyway?' Areum signed her the following week, for a tenth of what she used to make." } },
			{ label = "Tell her she never needed one", result = { setFlags = { "close_" .. TAERI }, log = "'I know,' she said. 'I just liked the cars.' She finished the kimbap and challenged you to a race to the end of the street. She won. Probably." } },
			{ label = "Buy her a second kimbap", result = { money = -1, sanity = 2, log = "She ate it in four bites and said it was the best thing anyone had done for her all year. She might have meant it." } },
		},
	}),

	-- ══ 10. THE EMBER STEWARD ══════════════════════════════════════════════════
	C.chapter({
		n = 10,
		title = "The Ember Steward",
		minAge = 21,
		cards = {
			{
				key = "open",
				title = "A Polite Messenger",
				text = "An A-rank Gate opens in a burned-out power station, and the thing inside sends out a messenger: a small, courteous fire elemental that walks through the tape and stands in front of the Association's van, crackling patiently, until someone fetches you. 'The Steward of the Ember Hall would like a word,' it says, 'with the one who has been following the seven.'",
				choices = {
					{
						label = "Go and hear the Steward out",
						result = { intelligence = 1, setFlags = { "hc_10_hear" }, next = "raid", log = "You followed the little elemental through the tape. It held the edge of the Gate aside for you like a curtain, which was unexpectedly kind." },
					},
					{
						label = "Go in to close the Gate, and listen if it talks",
						result = { strength = 1, setFlags = { "hc_10_close" }, next = "raid", log = "'Very sensible,' said the messenger, and walked back in ahead of you, lighting the way." },
					},
					{
						label = "Ask Ujin to come with you",
						requires = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN, "hc_ujin_doubt" } },
						result = { setFlags = { "hc_10_ujin", "close_" .. UJIN }, next = "raid", log = "He'd been back on his feet for a long time. 'I was waiting for you to ask,' he said. His shield was already in the car." },
					},
				},
			},
			{
				key = "raid",
				title = "The Ember Hall",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Basalt columns round a lake of fire, and embers drifting upward like snow falling the wrong way. Hounds of smoke and cinder pace the shore. On an island of black glass in the middle of the lake waits the Steward: a dragon-kin in a scholar's robe, wearing spectacles. 'The Warden of the Long Hall is my employer,' it says. 'I find it tiresome. Let us talk while you deal with my hounds. Then, I'm afraid, we must fight. It's in my contract.'",
				choices = {
					C.goIn({
						n = 10,
						label = "Cross to the island",
						hint = "An A-rank lair: two shores of hounds and fire, then the Steward.",
						boss = "hc_vathrek",
						stageName = "the hounds and the fire",
						win = { strength = 5, willpower = 3, money = share(5, 1), loot = { rank = 5, chance = 0.9, shinyBoost = 1.5 }, setFlags = { "hc_10_won" }, next = "won", log = "The Steward lay down on its island of black glass with its spectacles cracked, and seemed, more than anything, relieved." },
						lose = { vitality = hurt(5, 1), sanity = -7, next = "lost", cause = "Burned by a dragon-kin steward who was only doing its job", log = "The lake rose over the island and over you. Your party carried you back across the black glass while the Steward politely looked the other way." },
						fled = { sanity = -5, next = "lost", log = "You pulled back to the shore. 'Quite right,' the Steward called after you. 'Send someone else. I'll tell them everything anyway.'" },
					}),
					{
						label = "Hold the shore with Ujin while the raid crosses",
						hint = "He's a Tanker. Holding a shore is what he's for, he says.",
						requires = { flags = { "hc_10_ujin" }, notFlags = { "gone_" .. UJIN } },
						clash = C.check("vitality", 5, 9, "Hounds of smoke and cinder"),
						win = { willpower = 3, strength = 2, setFlags = { "close_" .. UJIN }, next = "aside", log = "Ujin planted his shield in the sand and the hounds broke on it like weather. 'Told you,' he said, every time one did. Eleven times." },
						lose = { vitality = { -90, -40 }, next = "aside", log = "A hound went through you both like smoke, because it was smoke. Ujin got up first and stood over you until the Healer came." },
					},
					{
						label = "Hold the shore while the raid crosses",
						hint = "The hounds go for whoever is on the sand.",
						requires = { notFlags = { "hc_10_ujin" } },
						clash = C.check("vitality", 5, 12, "Hounds of smoke and cinder"),
						win = { willpower = 3, strength = 2, next = "aside", log = "You held the shore while the raid crossed the causeway. The hounds tried you eleven times. You counted." },
						lose = { vitality = { -90, -40 }, next = "aside", log = "A hound went through your guard like smoke, because it was smoke. The raid's Healer sorted you out on the sand." },
					},
				},
			},
			{
				key = "won",
				title = "Terms of Employment",
				text = "'The seven have found the Hall's own door,' the Steward says from its island, cleaning its cracked spectacles on its robe. 'They push on it every day. Soon it will open on your side, where they went in: a Gate, and your Association will call it S. My employer will be standing in it, to put them back on their shelf. You will want to be there.' It puts the spectacles back on. 'Do give the Warden my notice.'",
				choices = {
					{
						label = "Ask where",
						result = { intelligence = 1, setFlags = { "hc_hall_where", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "'Where they went in,' it said. 'The Kestrel Guild will remember the street. Families always remember the street.'" },
					},
					{
						label = "Ask what the Warden is",
						result = { intelligence = 2, setFlags = { "hc_hall_what", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "'A filing cabinet that grew teeth,' it said. 'Tidy. Thorough. Not cruel, never cruel. It simply does not give things back.'" },
					},
					{
						label = "Ask why it's telling you",
						result = { charisma = 2, setFlags = { "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "'Because they were polite to me,' it said, 'and nobody is polite to me. Also, I have wanted to resign for nine hundred years.'" },
					},
				},
			},
			{
				key = "lost",
				title = "The Steward Talks Anyway",
				text = "You wake on the power station's cracked forecourt. The strike team finished the Steward, and they look a little dazed. 'It talked the whole time,' one of them says. 'It wanted us to tell you: the seven have found the Hall's door. It'll open on our side, where they went in. An S-rank. And its boss will be standing in it.'",
				choices = {
					{
						label = "Ask where",
						result = { setFlags = { "hc_hall_where", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "'Where they went in,' the striker said. 'That's all it said. It said you'd know.' You did." },
					},
					{
						label = "Ask what else it said",
						result = { intelligence = 1, setFlags = { "hc_hall_what", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "'It said to give the Warden its notice,' the striker said. 'I don't know what that means.' You did." },
					},
				},
			},
			{
				key = "aside",
				title = "Notes From the Shore",
				text = "When the lake settles, the raid comes back across the causeway with a page of notes and the look of people who have been lectured. The Steward talked the whole time. The seven have found the Long Hall's own door. Soon it will open on this side, where they went in, as an S-rank Gate, and the Warden will be standing in it.",
				choices = {
					{
						label = "Take the notes to the Kestrel Guild",
						result = { setFlags = { "hc_hall_where", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "Areum read them out at the long table. When she got to 'where they went in', Hyeongjun got up and went to the window and stood there looking at the street for a long time." },
					},
					{
						label = "Read them twice",
						result = { intelligence = 2, setFlags = { "hc_hall_what", "hc_clue_steward" }, done = true, codex = { "lx_hc_warden" }, log = "The second time through you noticed the last line, in the strike leader's handwriting: it said to give the Warden its notice." },
					},
				},
			},
		},
	}),
	C.side({
		n = 10,
		key = "street",
		title = "The Street",
		when = DOYEON_HERE,
		text = "Doyeon takes you to an ordinary street: a coffee chain, a pharmacy, a bus stop, a pedestrian crossing that beeps. She stops on one particular patch of road, between the crossing and the bus stop, and stands there as people walk round her. 'Here,' she says. 'It was here.'",
		choices = {
			{ label = "Stand there with her", result = { sanity = 3, setFlags = { "close_" .. DOYEON }, log = "You stood on the patch of road with her until the crossing had beeped thirty times. A bus driver waved at you both. She waved back." } },
			{ label = "Ask what Jiwon said before she went in", result = { intelligence = 1, setFlags = { "hc_last_words" }, log = "'The next one,' Doyeon said. 'She always said that, every Gate. The next one. As if there'd always be a next one.' She smiled. 'There's going to be.'" } },
		},
	})
)
