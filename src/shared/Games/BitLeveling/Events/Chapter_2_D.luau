--[[
	THE HUNTER'S CHAPTERS, D-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		3  The Silk Rooms        four porters lost in a web, the Kestrel Guild that pays for
		                         the rescue, a letter that shouldn't be dry; and Kestrel's offer
		4  Still Walking         Doyeon's map of red pins, a crypt where a bell rings, words cut
		                         into a wall, and what really happened to Doyeon's wrist
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local UJIN, DOYEON, AREUM = C.CAST.ujin.id, C.CAST.doyeon.id, C.CAST.areum.id
local UJIN_HERE = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN } }
local D_UP = { "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return C.join(
	-- ══ 3. THE SILK ROOMS ═══════════════════════════════════════════════════════
	C.chapter({
		n = 3,
		title = "The Silk Rooms",
		minAge = 18,
		cards = {
			{
				key = "open",
				title = "The Crew Under the Web",
				text = "A D-rank Gate in an old textile warehouse closed its first raid badly: the strike team came out, and the collection crew behind them didn't. Four porters are still in there, somewhere in a nest the reading calls spiders, and the break clock is running. The Kestrel Guild, a small old guild with a bird on its patch, has offered to pay for a rescue party. Its vice-master is at the tape, asking for you by name.",
				dialogue = { { who = "Areum", line = "Doyeon says you find things. Find me four porters, and the Kestrel Guild owes you." } },
				choices = {
					{
						label = "Go in for the porters",
						result = { setFlags = { "hc_03_rescue" }, meet = { who = "areum", kind = "acquaintance", bond = 36 }, next = "raid", log = "'Good,' said Areum Seonu, and pinned a Kestrel patch to your sleeve for the day. 'So the porters know who's ours.'" },
					},
					{
						label = "Ask why Kestrel cares about porters",
						result = { intelligence = 1, meet = { who = "areum", kind = "acquaintance", bond = 40 }, next = "raid", log = "'Because once, nobody came for ours,' she said. 'My aunt's team. The Wren Team.' Under the kestrel on her patch, stitched very small, was a wren." },
					},
					{
						label = "Call Ujin: his cousin works the crews",
						requires = UJIN_HERE,
						result = { setFlags = { "hc_03_ujin", "close_" .. UJIN }, meet = { who = "areum", kind = "acquaintance", bond = 34 }, next = "raid", log = "Ujin was at the tape in twenty minutes. His cousin wasn't one of the four, but she'd worked with all of them. He held his shield so tight it creaked." },
					},
				},
			},
			{
				key = "raid",
				title = "The Silk Rooms",
				art = "underpass",
				tags = { "gate", "story" },
				text = "The warehouse Gate opens on a forest of web: grey sheets of it from floor to roof, cocoons swinging on threads, and somewhere under it all a sound like knitting, very fast. The porters' chalk arrows lead in. Spiders, the reading says. The Association's timer says nine hours to the break.",
				choices = {
					C.goIn({
						n = 3,
						label = "Go in after the porters",
						hint = "A D-rank web: two halls of spiders, then the thing that spun it.",
						boss = "hc_silk_widow",
						stageName = "the spiders",
						win = { strength = 3, willpower = 1, money = share(2, 1), loot = { rank = 2, chance = 0.75 }, setFlags = { "hc_03_won" }, next = "won", log = "The Widow came down off her web and didn't go back up. Behind her, in a dry cocoon, you found four porters: stuck fast, furious, and very much alive." },
						lose = { vitality = hurt(2, 1), sanity = -4, next = "lost", cause = "Killed in a spider's web in a D-rank Gate", log = "Something came down a thread behind you and the web closed like a hand. Your party cut you out, and the strike team behind you finished the job." },
						fled = { sanity = -3, next = "lost", log = "You pulled back through the web with your party. The strike team behind you went on, following your chalk." },
					}),
					{
						label = "Cut the porters free while Ujin draws the spiders",
						hint = "He came for this. He'll stand in front of anything for the crews.",
						requires = { flags = { "hc_03_ujin" } },
						clash = C.check("agility", 2, 3, "Webs that tighten when you pull"),
						win = { agility = 2, setFlags = { "close_" .. UJIN }, next = "aside", log = "Ujin stood in the middle of the web and shouted at the spiders until every one of them came for him. You cut four porters free behind his back, one after another." },
						lose = { vitality = { -18, -8 }, next = "aside", log = "A thread caught your arm and the web pulled. Ujin cut you loose with the edge of his shield. The porters came out anyway." },
					},
					{
						label = "Cut the porters free while the strikers draw the spiders",
						hint = "Knife work, in the dark, on threads that tighten when you pull.",
						requires = { notFlags = { "hc_03_ujin" } },
						clash = C.check("agility", 2, 5, "Webs that tighten when you pull"),
						win = { agility = 2, next = "aside", log = "You went from cocoon to cocoon with a knife while the strike team made noise. Four porters, every one of them, cut free and passed back along the line." },
						lose = { vitality = { -18, -8 }, next = "aside", log = "A thread caught your arm and the web pulled. Two strikers cut you loose. The porters came out anyway." },
					},
				},
			},
			{
				key = "won",
				title = "Four Porters and a Letter",
				text = "The porters come out blinking into the floodlights, and the last one presses something into your hand: a folded letter in a waxed envelope, found in the cocoon beside her. 'It's dry,' she says. 'Everything in there is damp. How is it dry?' A kestrel is drawn on the envelope, and a wren. Inside, in tired handwriting: To whoever finds this. We are the Wren Team of the Kestrel Guild. Day nine. The halls keep changing.",
				dialogue = { { who = "Areum", line = "That's my aunt's writing. That's Jiwon's writing." } },
				choices = {
					{
						label = "Give the letter to Areum",
						result = { charisma = 1, setFlags = { "hc_letter_kestrel", "hc_clue_letter", "close_" .. AREUM }, next = "offer", codex = { "lx_hc_letter" }, log = "Areum held it in both hands, as if it might break. 'Kestrel owes you,' she said. 'Come to the guild hall. I mean it. Come and see us.'" },
					},
					{
						label = "Take it to Doyeon first",
						result = { setFlags = { "hc_letter_doyeon", "hc_clue_letter", "close_" .. DOYEON }, next = "offer", codex = { "lx_hc_letter" }, log = "Doyeon read it nine times in her car with the engine off. On the tenth she copied out every word, and then she drove you to the Kestrel Guild's hall herself." },
					},
					{
						label = "Read it aloud, there at the tape",
						result = { charisma = 2, setFlags = { "hc_letter_read", "hc_clue_letter" }, next = "offer", codex = { "lx_hc_letter" }, log = "You read it out, all of it, to the porters and the strike team and Areum. Nobody spoke for a while. Then one of the porters said 'Day nine,' very quietly, and Areum turned away to wipe her eyes." },
					},
				},
			},
			{
				key = "lost",
				title = "Out of the Web",
				text = "Your party drags you out through the web with your arm burning from the bite. Behind you the strike team finishes the Widow, and the porters come out one by one. The last of them finds your stretcher and presses something into your good hand: a folded letter in a waxed envelope, bone dry, with a kestrel and a wren drawn on it. 'It was in the cocoon with us,' she says.",
				choices = {
					{
						label = "Give it to the woman with the Kestrel patch",
						result = { setFlags = { "hc_letter_kestrel", "hc_clue_letter", "close_" .. AREUM }, next = "offer", codex = { "lx_hc_letter" }, log = "Areum Seonu opened it on the bonnet of the ambulance, read the first line, and had to sit down. 'Day nine,' she said. 'That's Jiwon's handwriting. Day nine.'" },
					},
					{
						label = "Keep it for Doyeon",
						result = { setFlags = { "hc_letter_doyeon", "hc_clue_letter" }, next = "offer", codex = { "lx_hc_letter" }, log = "You kept it inside your jacket all the way to hospital. Doyeon came that evening, read it at your bedside, and didn't say anything for an hour." },
					},
				},
			},
			{
				key = "aside",
				title = "Cut Loose",
				text = "The last porter you cut free grabs your sleeve before you can move on. 'Wait. This was in the cocoon with me.' A folded letter in a waxed envelope, bone dry in a Gate full of damp silk, with a kestrel drawn on it, and a wren. When you're all out, Areum Seonu reads it under the floodlights with her hand over her mouth.",
				choices = {
					{
						label = "Let Areum keep it",
						result = { setFlags = { "hc_letter_kestrel", "hc_clue_letter", "close_" .. AREUM }, next = "offer", codex = { "lx_hc_letter" }, log = "She folded it along its old creases and put it in her inside pocket, over her heart, without seeming to notice she'd done it." },
					},
					{
						label = "Ask her what it means",
						result = { intelligence = 1, setFlags = { "hc_letter_kestrel", "hc_clue_letter" }, next = "offer", codex = { "lx_hc_letter" }, log = "'It means my aunt was alive on day nine,' she said. 'It means she was writing letters.' She looked back at the Gate. 'It means it isn't over.'" },
					},
				},
			},
			{
				key = "offer",
				title = "The Kestrel Guild",
				text = "The Kestrel Guild's hall is two floors above a noodle shop: a trophy case with very few trophies, a long table, and on the wall seven photographs with a black ribbon across one corner. The guild master, Hyeongjun Seonu, is a Tanker with hands like shovels, and he doesn't stand up when you come in. Areum puts a contract on the long table. 'A place on our strike team. We're small. We don't leave people behind.'",
				dialogue = { { who = "Hyeongjun", line = "She wants you because of the letter. I want you because the porters say you went back for the last one." } },
				choices = {
					{
						label = "Sign with Kestrel",
						hint = "A Guild Hunter's job: Kestrel buys the licences, and you go where it sends you. D-rank and up.",
						requires = { form = D_UP },
						result = { career = "guild_hunter", setFlags = { "hc_kestrel" }, meet = { who = "hyeongjun", kind = "acquaintance", bond = 38 }, done = true, codex = { "lx_hc_kestrel" }, log = "You signed. Hyeongjun shook your hand once, hard, and went back to his paperwork. Areum grinned for the first time since the warehouse and wrote your name on a chair." },
					},
					{
						label = "Stay freelance, but keep a chair at the table",
						result = { setFlags = { "hc_kestrel_friend" }, meet = { who = "hyeongjun", kind = "acquaintance", bond = 32 }, done = true, codex = { "lx_hc_kestrel" }, log = "'Freelancers are welcome at the long table,' Hyeongjun said. 'Just not on the payroll.' Areum wrote your name on a chair anyway." },
					},
					{
						label = "Turn them down",
						result = { setFlags = { "hc_kestrel_no" }, meet = { who = "hyeongjun", kind = "acquaintance", bond = 22 }, done = true, codex = { "lx_hc_kestrel" }, log = "Hyeongjun nodded as if he'd expected it. Areum walked you down the stairs and said, at the door, 'The chair's still there. If you change your mind.'" },
					},
				},
			},
		},
	}),

	-- ══ 4. STILL WALKING ════════════════════════════════════════════════════════
	C.chapter({
		n = 4,
		title = "Still Walking",
		minAge = 18,
		cards = {
			{
				key = "open",
				title = "Doyeon's Kitchen Table",
				text = "Doyeon has turned her kitchen table into a map: every Gate in the country where a small bird and seven marks have ever been found, each one pinned in red. There are eleven pins, and some of them are yours. 'They're walking,' she says. 'Somewhere underneath all of it, they're walking.' The twelfth pin went in this morning: a D-rank crypt Gate under a night market, where a cleaner swears she heard a bell.",
				choices = {
					{
						label = "Ask why she never looked for them herself",
						result = { intelligence = 1, setFlags = { "hc_04_asked" }, next = "raid", log = "'I did,' she said. 'For two years. Then I stopped, because I was the reason I was looking.' She didn't explain. You'd find out what she meant soon enough." },
					},
					{
						label = "Ask her to come as far as the mouth",
						result = { setFlags = { "hc_04_mouth", "close_" .. DOYEON }, next = "raid", log = "She looked at you for a long time. 'The mouth,' she said. 'I can do the mouth.'" },
					},
					{
						label = "Take the job, and the fee",
						result = { money = share(2, 0.6), setFlags = { "hc_04_fee" }, next = "raid", log = "'Six million won,' you said, 'and the bell's yours if there is one.' Doyeon laughed out loud, for the first time since you'd met her." },
					},
				},
			},
			{
				key = "raid",
				title = "The Low Crypt",
				art = "underpass",
				tags = { "gate", "story" },
				text = "Stone stairs under the market, then vaults on square pillars, and candles that are already lit when you get there. Skeletons stand up out of their niches in rows, like a class getting to its feet. Somewhere below, slow and very deep, a bell is ringing, and every time it rings the candle flames lean toward it.",
				choices = {
					C.goIn({
						n = 4,
						label = "Go down to the bell",
						hint = "A D-rank crypt: two vaults of the dead, then whatever rings the bell.",
						boss = "hc_bell_warden",
						stageName = "the dead",
						win = { strength = 3, willpower = 2, money = share(2, 1), loot = { rank = 2, chance = 0.75 }, setFlags = { "hc_04_won" }, next = "won", log = "The Warden's bell cracked when it fell. In the quiet afterwards you could hear water dripping, and see, cut deep into the wall behind its seat, words." },
						lose = { vitality = hurt(2, 1), sanity = -4, next = "lost", cause = "Killed by the Bell-Warden in a crypt under a market", log = "The bell rang once, right over you, and the floor came up to meet you. Your party carried you up the stairs between the candles." },
						fled = { sanity = -3, next = "lost", log = "You backed up the stairs with the bell ringing behind you. The strike team that came down after you finished it." },
					}),
					{
						label = "Hold the stair for the strike team",
						hint = "The dead come up as well as down.",
						clash = C.check("vitality", 2, 5, "The dead coming up the stair"),
						win = { willpower = 2, strength = 1, next = "aside", log = "You held the turn of the stair for forty minutes. Nothing got past you that wasn't already dead twice over." },
						lose = { vitality = { -20, -8 }, next = "aside", log = "Something got past you on the stair. The strike team caught it. You caught your breath, eventually." },
					},
				},
			},
			{
				key = "won",
				title = "Still Walking",
				text = "Behind the Bell-Warden's seat, cut deep into the wall with something hard: WREN 7. STILL WALKING. DON'T LET THEM CLOSE THE DOOR. Under it, newer, in a different hand: DAY 23. At the Gate's mouth Doyeon reads your photo of it, and sits down on the kerb very suddenly, as if someone has cut a string.",
				dialogue = { { who = "Doyeon", line = "I told them it was my wrist. It wasn't my wrist. I was afraid of that Gate, and I let them go in without me." } },
				choices = {
					{
						label = "Tell her she'd be in there too, if she'd gone",
						result = { setFlags = { "hc_doyeon_forgiven", "hc_clue_wall", "close_" .. DOYEON }, done = true, codex = { "lx_hc_still_walking" }, log = "'Maybe,' she said. 'Maybe that's the point.' But she let you walk her to her car, and held your arm the whole way, and didn't let go when you got there." },
					},
					{
						label = "Ask her what she wants to do now",
						result = { intelligence = 1, setFlags = { "hc_doyeon_search", "hc_clue_wall" }, done = true, codex = { "lx_hc_still_walking" }, log = "'Find them,' she said. 'Even if it's only their names on a wall. I'm finished being afraid of a door.'" },
					},
					{
						label = "Sit with her until the Gate closes",
						result = { sanity = 4, setFlags = { "hc_clue_wall", "close_" .. DOYEON }, done = true, codex = { "lx_hc_still_walking" }, log = "You sat on the kerb beside her until the Gate shut, an hour later. Neither of you said anything. It was exactly the right amount." },
					},
				},
			},
			{
				key = "lost",
				title = "The Bell Stops",
				text = "You come round on the market's loading bay, between crates of cabbages. The strike team finished the Warden; one of them shows you a photo from behind its seat, cut deep into the wall: WREN 7. STILL WALKING. DON'T LET THEM CLOSE THE DOOR. Doyeon is sitting on a cabbage crate with the phone in her lap, and before you can ask anything, she starts talking about a wrist that was never broken.",
				choices = {
					{
						label = "Let her say all of it",
						result = { setFlags = { "hc_doyeon_forgiven", "hc_clue_wall", "close_" .. DOYEON }, done = true, codex = { "lx_hc_still_walking" }, log = "'I was afraid,' she said. 'That's all. I was afraid and they weren't.' You let her say it all, and then you told her the only thing that mattered: that they'd be glad she was outside." },
					},
					{
						label = "Tell her you'll find them",
						result = { willpower = 1, setFlags = { "hc_doyeon_search", "hc_clue_wall" }, done = true, codex = { "lx_hc_still_walking" }, log = "It was a stupid thing to promise from a stretcher. Doyeon looked at you as if it was the first sensible thing anyone had said to her in years." },
					},
				},
			},
			{
				key = "aside",
				title = "From the Stair",
				text = "When the bell stops, the strike team calls you down. Behind the Bell-Warden's seat the wall has writing on it, cut deep: WREN 7. STILL WALKING. DON'T LET THEM CLOSE THE DOOR. And under it: DAY 23. You photograph it for Doyeon. At the mouth she looks at the photo for a long time, and then tells you the truth about her wrist.",
				choices = {
					{
						label = "Tell her it wasn't her fault",
						result = { setFlags = { "hc_doyeon_forgiven", "hc_clue_wall", "close_" .. DOYEON }, done = true, codex = { "lx_hc_still_walking" }, log = "'It wasn't my fault,' she repeated, slowly, as if trying the words on. 'Nobody's said that to me. I never let anyone close enough to say it.'" },
					},
					{
						label = "Ask what she wants to do now",
						result = { intelligence = 1, setFlags = { "hc_doyeon_search", "hc_clue_wall" }, done = true, codex = { "lx_hc_still_walking" }, log = "'Find them,' she said. 'Even if it's only their names on a wall.'" },
					},
				},
			},
		},
	}),
	C.side({
		n = 4,
		key = "ujin",
		title = "Ujin's Question",
		when = UJIN_HERE,
		text = "Ujin is quiet for a whole bowl of noodles, which has never happened before. 'If you knew a Gate might not let you out,' he says eventually, 'would you still go in? I'm asking for me. I'm asking for me.'",
		choices = {
			{ label = "Tell him yes, if someone needed you", result = { willpower = 1, setFlags = { "hc_ujin_steady", "close_" .. UJIN }, log = "'Okay,' he said. 'Okay. Me too.' He ate the rest of your noodles, which you allowed, because it seemed important." } },
			{ label = "Tell him nobody should go in alone", result = { charisma = 1, setFlags = { "hc_ujin_pair", "close_" .. UJIN }, log = "'Right,' he said. 'Right. Not alone.' He wrote it on a napkin and kept the napkin." } },
			{ label = "Tell him the truth: you don't know", result = { sanity = 2, log = "'Good,' he said, to your surprise. 'I'd worry if you knew.'" } },
		},
	})
)
