--[[
	THE HUNTER'S CHAPTERS, B-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		7  The Frozen Camp       an ice Gate whose reading crept up, seven sleeping bags round
		                         a dead stove, and the Wren Team's notebook; Ujin pays for it
		8  Accounts              the Kestrel Guild's master asks you to stop; a dwarf forge that
		                         sold the seven a key, and wants its account settled
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local UJIN, DOYEON, AREUM, HYEONGJUN = C.CAST.ujin.id, C.CAST.doyeon.id, C.CAST.areum.id, C.CAST.hyeongjun.id
local UJIN_HERE = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN } }

return C.join(
	-- ══ 7. THE FROZEN CAMP ══════════════════════════════════════════════════════
	C.chapter({
		n = 7,
		title = "The Frozen Camp",
		minAge = 20,
		cards = {
			{
				key = "open",
				title = "A Cold Reading",
				text = "A Gate has opened in a cold-storage depot by the docks, and its reading crept: C at first, then B within the hour. Inside, ice, and bears, the scouts say, big ones. And something else they photographed and couldn't explain: a ring of seven sleeping bags frozen to the floor of the second hall. The photo reached the Kestrel Guild within the hour, and Areum within the minute.",
				choices = {
					{
						label = "Go in on Kestrel's strike team",
						requires = { flags = { "hc_kestrel" } },
						result = { charisma = 1, setFlags = { "hc_07_kestrel" }, next = "raid", log = "Areum handed out hand-warmers at the tape like it was a school trip. Hyeongjun wasn't there. He'd said he didn't want to see the sleeping bags." },
					},
					{
						label = "Sign for it under your own licence",
						result = { setFlags = { "hc_07_party" }, next = "raid", log = "You signed for the raid on your own licence. Areum met you at the tape anyway, with a bag of hand-warmers and a face that hadn't slept." },
					},
					{
						label = "Ask Ujin to sit this one out",
						hint = "A cold one, and a big one.",
						requires = UJIN_HERE,
						result = { setFlags = { "hc_07_ujin_out" }, next = "raid", log = "Ujin looked at you for a long time. 'I'll be at the mouth,' he said. He didn't say it happily, and he didn't leave the mouth once." },
					},
				},
			},
			{
				key = "raid",
				title = "The Frozen Camp",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Pillars of ice, a frozen waterfall at the back of the cavern, and breath that hangs in the air and doesn't move. In the second hall, the camp: seven sleeping bags in a ring round a stove that went out long ago, a kettle, a tin of biscuits, a notebook frozen shut. Then the floor shakes, and the bears come out of the ice to see who's touching their things.",
				choices = {
					C.goIn({
						n = 7,
						label = "Go in",
						hint = "A B-rank cavern: two halls of bears and ice, then the one they answer to.",
						boss = "hc_white_sow",
						stageName = "the bears",
						win = { strength = 4, willpower = 2, money = share(4, 1), loot = { rank = 4, chance = 0.85, shinyBoost = 1.5 }, setFlags = { "hc_07_won" }, next = "won", log = "The Sow went down across the frozen waterfall and the cavern finally stopped shaking. Behind you somebody had already got the old stove going, for the look of it, in the middle of the ring of sleeping bags." },
						lose = { vitality = hurt(4, 1), sanity = -6, next = "lost", cause = "Killed by a great white bear in a B-rank Gate", log = "The Sow came up out of the ice beneath you. The cold did the rest. Your party carried you out wrapped in somebody else's coat." },
						fled = { sanity = -4, next = "lost", log = "You pulled your party back to the first hall. The strike team took the Sow without you, and brought the notebook out in a sock so it wouldn't crack." },
					}),
					{
						label = "Get the notebook out while Kestrel holds the bears",
						hint = "Areum's strike team knows what's in that camp. They'll hold for you.",
						requires = { flags = { "hc_07_kestrel" } },
						clash = C.check("agility", 4, 7, "Bears coming out of the ice"),
						win = { agility = 2, intelligence = 1, setFlags = { "close_" .. AREUM }, next = "aside", log = "Kestrel's strike team made a wall round the camp and didn't move from it. You slid the notebook inside your jacket and ran. It was the coldest thing you have ever held." },
						lose = { vitality = { -50, -20 }, next = "aside", log = "A bear came through the Kestrel line and through you. The notebook made it out. So did you, on Areum's shoulder." },
					},
					{
						label = "Get the notebook out while the strikers hold the bears",
						hint = "Something frozen for years, carried at a run.",
						requires = { notFlags = { "hc_07_kestrel" } },
						clash = C.check("agility", 4, 9, "Bears coming out of the ice"),
						win = { agility = 2, intelligence = 1, next = "aside", log = "You slid the notebook inside your jacket against your chest and ran. It was the coldest thing you have ever held." },
						lose = { vitality = { -50, -20 }, next = "aside", log = "A bear came out of the ice between you and the door. The notebook made it out. Most of you did too." },
					},
				},
			},
			{
				key = "won",
				title = "Day Thirty-One",
				text = "The notebook thaws on the dashboard of the Association's van one page at a time. Most of it is lists: food, water, who's hurt, which way. On the last written page, in small careful handwriting: Day 31. Dongil thinks we're walking in a circle the size of the world. Sena found another door today. It opened on snow and a bear and we came back. Jiwon says the next one. Always the next one.",
				choices = {
					{
						label = "Take it to Hyeongjun yourself",
						result = { setFlags = { "hc_diary_hyeongjun", "hc_clue_diary", "close_" .. HYEONGJUN }, done = true, codex = { "lx_hc_diary" }, log = "He read it at the long table with his glasses pushed up on his forehead, so he couldn't see it, and didn't need to. 'The next one,' he said. 'That's her. That's exactly her.'" },
					},
					{
						label = "Read every page before anyone else",
						result = { intelligence = 2, setFlags = { "hc_diary_read", "hc_clue_diary" }, done = true, codex = { "lx_hc_diary" }, log = "You found it on page forty: a drawing of a long hall, a tall figure at the end of it made entirely of keys, and one word, WARDEN, underlined twice." },
					},
					{
						label = "Give it to Doyeon",
						result = { setFlags = { "hc_clue_diary", "close_" .. DOYEON }, done = true, codex = { "lx_hc_diary" }, log = "Doyeon found the page with the list of who was hurt and read the names out loud, one at a time. 'They had each other,' she said. 'Good. Good.'" },
					},
				},
			},
			{
				key = "lost",
				title = "Out of the Cold",
				text = "You come round in the back of an ambulance under three foil blankets. The strike team finished the Sow, and the notebook came out in a sock so it wouldn't crack. Areum is reading it in the ambulance doorway, one thawed page at a time. She reads you the last one: Day 31. Jiwon says the next one. Always the next one.",
				choices = {
					{
						label = "Ask her to read you all of it",
						result = { intelligence = 1, setFlags = { "hc_diary_read", "hc_clue_diary" }, done = true, codex = { "lx_hc_diary" }, log = "She read you all of it, lists and all. On page forty there was a drawing of a long hall and a figure made of keys, and one word, WARDEN, underlined twice." },
					},
					{
						label = "Ask about the sleeping bags",
						result = { setFlags = { "hc_clue_diary", "close_" .. AREUM }, done = true, codex = { "lx_hc_diary" }, log = "'Seven,' Areum said. 'All seven. Nobody was missing yet.' She said yet very carefully, as if it might break." },
					},
				},
			},
			{
				key = "aside",
				title = "The Notebook",
				text = "Outside, the notebook thaws in your hands one page at a time while the strike team finishes the Sow inside. Lists of food and water and who was hurt. On the last written page: Day 31. Dongil thinks we're walking in a circle the size of the world. Jiwon says the next one. Always the next one. Areum reads it over your shoulder and doesn't speak for a long time.",
				choices = {
					{
						label = "Give it to Areum",
						result = { setFlags = { "hc_clue_diary", "close_" .. AREUM }, done = true, codex = { "lx_hc_diary" }, log = "She held it against her coat the way you had, to keep it warm, though there was no need any more." },
					},
					{
						label = "Keep reading",
						result = { intelligence = 2, setFlags = { "hc_diary_read", "hc_clue_diary" }, done = true, codex = { "lx_hc_diary" }, log = "Page forty: a long hall, a figure made of keys, and the word WARDEN, underlined twice. Areum saw it over your shoulder and went very still." },
					},
				},
			},
		},
	}),
	C.side({
		n = 7,
		key = "ujin",
		title = "Six Months",
		when = { flags = { "met_" .. UJIN }, notFlags = { "gone_" .. UJIN, "hc_07_ujin_out" } },
		text = "Ujin was on the raid's line in the second hall, holding the bears off the sleeping bags, when the ice gave way under him. He's fine, he says, from a hospital bed with his leg in a frame. The Healers say six months before he can hold a shield again. He's already asked whether you'll wait for him.",
		choices = {
			{ label = "Visit him every week", result = { sanity = 2, setFlags = { "hc_ujin_waited", "close_" .. UJIN }, log = "You went every week. He beat you at chess every single time and pretended he hadn't been practising." } },
			{
				label = "Pay for the best Healer in the city",
				hint = "40 million won.",
				requires = { min = { money = 40 } },
				result = { money = -40, setFlags = { "hc_ujin_healed", "close_" .. UJIN }, log = "Three sessions with a B-rank Healer from one of the big guilds. He walked out in six weeks carrying his own shield, and tried to pay you back in sandwiches." },
			},
			{ label = "Tell him to think about stopping", result = { setFlags = { "hc_ujin_doubt" }, log = "'I've thought about it,' he said. 'Every night.' He didn't tell you what he'd decided, and you didn't ask." } },
		},
	}),

	-- ══ 8. ACCOUNTS ════════════════════════════════════════════════════════════
	C.chapter({
		n = 8,
		title = "Accounts",
		minAge = 20,
		cards = {
			{
				key = "open",
				title = "Hyeongjun Says Stop",
				text = "Hyeongjun Seonu comes to see you himself, which he has never done, and asks you to stop. 'Every pin on Doyeon's map is a Gate somebody nearly didn't walk out of. I lost my sister to that hall. I won't lose my niece to it, and I won't lose you.' Two days later a B-rank Gate opens in a foundry, and the scouts come out carrying an iron plate the dwarves inside gave them. Stamped into it: SEVEN OWE US. WHO PAYS?",
				choices = {
					{
						label = "Promise him this is the last one",
						result = { setFlags = { "hc_08_promise" }, next = "raid", log = "'The last one,' you said. He looked at you the way he looks at the photographs on the guild hall wall, and said, 'All right.'" },
					},
					{
						label = "Tell him Areum is right",
						result = { setFlags = { "hc_08_defy", "cold_" .. HYEONGJUN }, next = "raid", log = "'Then she can go without my blessing,' he said, 'and so can you.' He left his tea untouched, which for Hyeongjun is shouting." },
					},
					{
						label = "Ask him to come in with you",
						result = { setFlags = { "hc_08_hyeongjun_in", "close_" .. HYEONGJUN }, next = "raid", log = "'I hold shields,' he said. 'I'm not a hero.' Then, after a long while: 'All right. Once. For Jiwon.'" },
					},
				},
			},
			{
				key = "raid",
				title = "The Deep Forge",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Rune pillars, channels of molten metal, and an anvil ringing somewhere below like a slow heart. The dwarves wait in ranks behind their shields. Beyond them, on a chair of iron with a ledger across his knee, sits their forge-lord. 'Seven came through,' he calls. 'They worked my forge a month for passage and a key, and the key was never paid for. Will you settle their account, Hunter, or fight me for it?'",
				choices = {
					C.goIn({
						n = 8,
						label = "Fight for it",
						hint = "A B-rank forge: two halls of dwarves behind their shields, then the forge-lord.",
						boss = "hc_hrodmar",
						stageName = "the dwarves",
						win = { strength = 4, willpower = 2, money = share(4, 1), loot = { rank = 4, chance = 0.85, shinyBoost = 1.5 }, setFlags = { "hc_08_won" }, next = "won", log = "Hrodmar went down on one knee beside his anvil and laughed into his beard. 'Paid,' he said. 'Paid in full. Dwarves take that kind of payment too.'" },
						lose = { vitality = hurt(4, 1), sanity = -6, next = "lost", cause = "Killed by a dwarf forge-lord settling an old account", log = "The forge-lord's hammer came down and the floor of the forge came up. Your party carried you out past the anvil, still ringing." },
						fled = { sanity = -4, next = "lost", log = "You pulled back to the forge doors. The strike team went in after you, and the dwarves, being dwarves, fought them strictly by the book." },
					}),
					{
						label = "Pay the seven's debt",
						hint = "Dwarves take crystals, and a great many of them: 60 million won.",
						requires = { min = { money = 60 } },
						result = { money = -60, setFlags = { "hc_08_paid" }, next = "paid", log = "You had the crystals carried in by the crate. The dwarves counted every one of them twice." },
					},
					{
						label = "Hold the forge doors beside Hyeongjun",
						hint = "He came. Two shields hold a door better than one.",
						requires = { flags = { "hc_08_hyeongjun_in" } },
						clash = C.check("vitality", 4, 6, "A dwarf shield line"),
						win = { willpower = 2, strength = 2, setFlags = { "close_" .. HYEONGJUN }, next = "aside", log = "The shield line pushed for twenty minutes against two shields, and gave up first. Hyeongjun didn't say anything afterwards. He just nodded at you, once, the way he nods at the photographs." },
						lose = { vitality = { -50, -20 }, next = "aside", log = "The line pushed you both back into the foundry yard. Hyeongjun picked you up by the collar and set you on your feet, and you went back in together." },
					},
					{
						label = "Hold the forge doors for the raid",
						hint = "Dwarf shield lines push, and they don't stop pushing.",
						requires = { notFlags = { "hc_08_hyeongjun_in" } },
						clash = C.check("vitality", 4, 9, "A dwarf shield line"),
						win = { willpower = 2, strength = 2, next = "aside", log = "The shield line pushed for twenty minutes. You didn't move. Neither, in the end, did they." },
						lose = { vitality = { -50, -20 }, next = "aside", log = "The shield line pushed you clean out of the forge doors and into the foundry yard. The strike team stepped over you on their way in." },
					},
				},
			},
			{
				key = "won",
				title = "The Lodestone",
				text = "Hrodmar Ashbeard sits back on his iron chair, beaten and, it seems, satisfied. From between the pages of his ledger he takes a stone on a chain, dark and heavy, that turns in your hand to point at nothing you can see. 'The twin of the key I made them,' he says. 'It points where they went: where all the forgotten things go. Tell the seven that Hrodmar keeps his accounts.'",
				choices = {
					{
						label = "Hang it round your neck",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "It sat cold against your chest and turned, all the way home, toward something you couldn't see. You stopped noticing it after a week. You never stopped feeling it." },
					},
					{
						label = "Give it to Areum",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_kestrel", "close_" .. AREUM }, done = true, codex = { "lx_hc_lodestone" }, log = "Areum hung it from the lamp over the long table, where it turned slowly all night, like a compass that had found a north nobody else could see." },
					},
					{
						label = "Ask him what the seven were like",
						result = { charisma = 1, setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "'Bad smiths,' he said. 'Good workers. The leader sang while she worked, badly, every day of the month. I miss it.' He gave you the stone and turned the page of his ledger." },
					},
				},
			},
			{
				key = "paid",
				title = "Paid in Full",
				text = "When the last crate is counted the forge-lord closes his ledger, and the dwarves lower their shields. He takes a dark stone on a chain from between the pages and puts it in your hand; it turns by itself to point at nothing you can see. 'The twin of the key I made them,' he says. 'Now send in whoever is going to close my door. I'll not make it easy for them. Accounts are accounts.'",
				choices = {
					{
						label = "Let the strike team close it",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "The strike team went in. The dwarves fought them strictly by the book, and the Gate closed an hour later with the forge-lord's ledger balanced to the last crystal." },
					},
					{
						label = "Ask him what the seven were like",
						result = { charisma = 1, setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "'Bad smiths,' he said. 'Good workers. The leader sang while she worked, badly, every day of the month. I miss it.'" },
					},
				},
			},
			{
				key = "lost",
				title = "Settled Without You",
				text = "You come round on the foundry floor. The strike team finished the forge-lord, and one of them presses something cold into your hand: a dark stone on a chain, turning slowly to point at nothing. 'The dwarf said to give it to whoever came for the seven,' she says. 'He said that was you. And to tell them Hrodmar keeps his accounts.'",
				choices = {
					{
						label = "Wear it",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "You put it on in the ambulance. It turned against your chest the whole way to hospital, toward something you couldn't see." },
					},
					{
						label = "Give it to Areum",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_kestrel" }, done = true, codex = { "lx_hc_lodestone" }, log = "Areum hung it from the lamp over the long table, where it turned slowly all night." },
					},
				},
			},
			{
				key = "aside",
				title = "The Account Is Closed",
				text = "When the anvil stops ringing, the strike team comes out to the foundry yard carrying a dark stone on a chain. The forge-lord gave it to them at the end, they say, and asked for it to go to whoever came for the seven. It turns in your hand, slowly, to point at nothing anyone can see.",
				choices = {
					{
						label = "Wear it",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_mine" }, done = true, codex = { "lx_hc_lodestone" }, log = "It sat cold against your chest and turned all the way home." },
					},
					{
						label = "Give it to Areum",
						result = { setFlags = { "hc_lodestone", "hc_lodestone_kestrel", "close_" .. AREUM }, done = true, codex = { "lx_hc_lodestone" }, log = "Areum hung it from the lamp over the long table, where it turned slowly all night, like a compass with its own idea of north." },
					},
				},
			},
		},
	})
)
