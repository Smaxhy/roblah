--[[
	THE ASSOCIATION, CRAFTING AND ASSETS, ON THE LIFE SCREEN (BitLeveling, ORIGINAL GAME CONTENT).
	Story cards for what Association.luau, Crafting.luau and Assets.luau do to a life. Each needs
	a flag those modules set when the thing really happened, so none is ever drawn for a life
	that didn't do it. Each comes once.

		assoc_tier_2 .. assoc_tier_5   standing reached that tier
		assoc_fined, assoc_suspended, assoc_lapsed   the rules, broken
		assoc_medal_bronze / _gold     medals
		assoc_call_1 .. 3              a national emergency the Association posted
		assoc_quest                    a crystal quest handed in
		crafted_first                  the first thing crafted from mana crystals
		owns_asset, owns_wonder, owns_relic, inherited_estate, estate_revived

	What a choice does to your standing goes through flags the yearly report reads
	(assoc_answered +20 merit, assoc_refused -8, assoc_helped +10, assoc_claim: a fine, with the
	Association's legal cover). Every person named is the game's own (Association.PEOPLE and the
	branch heads): Chairwoman Seol Ha-won, Inspector Bae Do-gyun, Registrar Noh Mi-rae.
	Nobody under 16 is in any of these (the inheritance card alone can come at 12: it has no danger in it).
]]

local function card(id: string, flag: string, title: string, text: string, choices: { any }, minAge: number?): any
	return { id = id, title = title, weight = 9, once = true, tags = { "association" }, when = { flags = { flag }, minAge = minAge or 16 }, text = text, choices = choices }
end

return {
	card("as_member", "assoc_tier_2", "A Card With Your Name On It",
		"A new card comes from the Association: MEMBER, under your name, signed by Registrar Noh Mi-rae. The letter with it lists what changed. Your levy is a little lower. You get one more Gate permit a year.",
		{
			{ label = "Read the whole rule book", result = { intelligence = 2, log = "You read the Association's rule book cover to cover. You know exactly what a permit lets you do now." } },
			{ label = "Go and use the extra permit", result = { strength = 1, charisma = 1, log = "You were at the desk the same afternoon, asking which Gate was yours." } },
		}),
	card("as_chair_letter", "assoc_tier_3", "A Letter From the Chair",
		"The envelope is plain. The letter is handwritten. \"I read every report with your name in it. The collection teams say you are careful with them. Keep being careful. Seol Ha-won.\" The Chairwoman of the Hunter Association wrote to you herself.",
		{
			{ label = "Write back", result = { charisma = 2, setFlags = { "assoc_helped" }, log = "You wrote back to Chairwoman Seol. A month later, a short reply: \"Good. Come by the head office.\"" } },
			{ label = "Frame it", result = { willpower = 2, log = "The Chairwoman's letter hangs by your door. You see it every time you leave for a Gate." } },
		}),
	card("as_inspection", "assoc_tier_2", "Papers, Please",
		"Inspector Bae Do-gyun is waiting at the cordon with a notebook. \"Licence. Permit. Slowly.\" He is checking every Hunter at this Gate, and he is not in a hurry.",
		{
			{ label = "Hand them over and wait", result = { willpower = 1, setFlags = { "assoc_helped" }, log = "Inspector Bae read every line twice, nodded once, and wrote your name in the good column." } },
			{ label = "Help him check the others", result = { charisma = 2, setFlags = { "assoc_helped" }, log = "You held the clipboard for Inspector Bae for an hour. He said \"hm\" in a way that sounded pleased." } },
			{ label = "Tell him you are busy", result = { setFlags = { "assoc_refused" }, log = "\"So am I,\" said Inspector Bae, and wrote something down. It did not look like praise." } },
		}),
	card("as_wreck", "assoc_tier_2", "The Wall That Came Down",
		"Your last raid ended well, except for one thing: a wall inside the Gate came down as you left, and outside a parked delivery truck is under the rubble. Nobody was hurt. The driver is looking at you.",
		{
			{ label = "Report it to the Association yourself", hint = "A fine, but their lawyers pay part.", result = { charisma = 2, setFlags = { "assoc_claim" }, log = "You filed the report yourself. The Association will send the bill, and its lawyers will take their share of it." } },
			{ label = "Pay the driver right now", hint = "Costs money.", requires = { min = { money = 6 } }, result = { money = -6, log = "You paid for the truck on the spot. The driver shook your hand, a little dazed." } },
		}),
	card("as_mediation", "assoc_tier_3", "Two Guilds, One Gate",
		"Two guilds both say the same Gate is theirs. Before it turns into a guild war, the Association calls a meeting and asks for you: a Hunter both sides trust. The branch head opens the door. \"Sit. Listen. Tell me who is right.\"",
		{
			{ label = "Go by the permit dates", result = { intelligence = 2, setFlags = { "assoc_helped" }, log = "You read out the permit dates. One guild was three hours earlier. Nobody liked it, and nobody argued." } },
			{ label = "Get them to share the Gate", result = { charisma = 3, setFlags = { "assoc_helped" }, log = "Two guilds went into one Gate together, grumbling. They came out with twice the crystals and no war." } },
			{ label = "Stay out of it", result = { log = "You said it wasn't your place. The branch head sighed and picked someone else." } },
		}),
	card("as_rankings", "assoc_tier_4", "The Rankings Are Posted",
		"Every year the Association posts the national rankings on the big board in the hall. This year a clerk taps your shoulder before you find your name. \"You moved up. A lot.\"",
		{
			{ label = "Find the name above yours", result = { strength = 2, log = "You read the name above yours three times. Next year, you thought." } },
			{ label = "Thank the clerks who keep the board", result = { charisma = 2, log = "You brought the clerks lunch. They told you which names are about to move." } },
		}),
	card("as_branch_dinner", "assoc_tier_5", "The Branch Head's Table",
		"Honoured Members are asked to the branch head's table once a year. The talk is about Gates, budgets, and which city needs Hunters most. Halfway through, the branch head turns to you. \"And what would you change?\"",
		{
			{ label = "\"Pay the collection teams more.\"", result = { charisma = 3, setFlags = { "assoc_helped" }, log = "It was quiet for a second. Then the branch head wrote it down. The collection teams got a raise that spring." } },
			{ label = "\"More practice Gates for new Hunters.\"", result = { intelligence = 2, strength = 1, setFlags = { "assoc_helped" }, log = "Two more practice Gates opened that year. New Hunters use them every day." } },
		}),
	card("as_fined", "assoc_fined", "The Inspector's Notebook",
		"The fine comes in a brown envelope, with a note from Inspector Bae Do-gyun. \"Rules are how people come home. Pay at the desk. Don't make me write to you again.\"",
		{
			{ label = "Pay it and say sorry", result = { willpower = 1, log = "You said sorry at the desk. The clerk said most people don't." } },
			{ label = "Keep the note as a reminder", result = { intelligence = 1, log = "The Inspector's note went in your wallet, behind your licence." } },
		}),
	card("as_suspended", "assoc_suspended", "The Licence in the Drawer",
		"Three strikes. Your licence is in a drawer at the Association for a year: no missions, no exams, no permits. Registrar Noh Mi-rae hands you the receipt. \"It will be here when you come back. Come back better.\"",
		{
			{ label = "Train every day until then", result = { strength = 2, willpower = 2, log = "A year of training with no Gates. You counted the days, and you used them." } },
			{ label = "Help at the shelters while you wait", result = { charisma = 3, setFlags = { "assoc_helped" }, log = "You carried boxes at the shelters all year. People there never asked about your licence." } },
		}),
	card("as_lapsed", "assoc_lapsed", "Out of Date",
		"The clerk slides your licence back across the desk. \"This ran out. I can't put you on a job with it.\" The fee to renew it is on a little sign you have walked past a hundred times.",
		{
			{ label = "Sort it out this week", result = { intelligence = 1, log = "You went to renew it. The queue was long, and worth it." } },
			{ label = "Ask how you missed it", result = { charisma = 1, log = "The clerk showed you the date on the back of the card. It had always been there." } },
		}),
	card("as_medal_bronze", "assoc_medal_bronze", "The Bronze Shield",
		"A small hall, a short speech, and a bronze shield the size of your palm. The Association gives it for steady work: quests handed in, calls answered, rules kept. Your family is in the second row.",
		{
			{ label = "Wear it on your coat", result = { charisma = 2, log = "The Bronze Shield is on your coat. Collection crews wave when they see it." } },
			{ label = "Give it to your family to keep", result = { willpower = 2, log = "The Bronze Shield sits on your family's shelf, between the school photos." } },
		}),
	card("as_medal_gold", "assoc_medal_gold", "The Gold Star of Service",
		"This time the hall is full and Chairwoman Seol Ha-won pins the medal on herself. \"I gave out four of these in ten years,\" she says, quietly, so only you hear. \"Don't lose it in a Gate.\"",
		{
			{ label = "\"I'll keep it safe.\"", result = { charisma = 3, willpower = 1, log = "The Gold Star of Service stays in its box, in a drawer, wrapped in a sock. It is the safest thing you own." } },
			{ label = "\"It belongs to my team too.\"", result = { charisma = 4, log = "You said the team's names into the microphone, one by one. The hall clapped for each." } },
		}),
	card("as_call_flood", "assoc_call_1", "NATIONAL EMERGENCY: The River Gates",
		"Every phone in the country buzzes at once. The Association has posted a national emergency: four Gates have opened along the river in one night, and the city is asking for every licensed Hunter. Your standing puts your name near the top of the call list.",
		{
			{ label = "Answer the call", hint = "Dangerous. Pays well. The Association remembers.", result = { vitality = { -10, -4 }, money = { 6, 14 }, strength = 1, setFlags = { "assoc_answered" }, log = "You were on the river wall by dawn. It was a long two days, and the city held." } },
			{ label = "Help move people to the shelters", result = { charisma = 2, setFlags = { "assoc_helped" }, log = "You spent the night walking families to the shelters. Not one was left behind on your street." } },
			{ label = "Stay home", result = { setFlags = { "assoc_refused" }, log = "You stayed in. The Association's list has a mark by your name now." } },
		}),
	card("as_call_blackout", "assoc_call_2", "NATIONAL EMERGENCY: The Long Night",
		"A Dungeon Break has taken out the power in three districts, and things are moving in the dark. The Association's emergency board lights up with your name on it. A van is already waiting outside.",
		{
			{ label = "Get in the van", hint = "Dangerous. Pays well.", result = { vitality = { -12, -5 }, money = { 8, 18 }, agility = 1, setFlags = { "assoc_answered" }, log = "You hunted by torchlight until the lamps came back on. The morning news used your team's footage." } },
			{ label = "Guard the hospital doors", result = { willpower = 2, setFlags = { "assoc_helped" }, log = "Nothing got through the hospital doors that night. A nurse brought you tea at four in the morning." } },
			{ label = "Stay home", result = { setFlags = { "assoc_refused" }, log = "You watched it on the news. So did the clerk who keeps the call list." } },
		}),
	card("as_call_storm", "assoc_call_3", "NATIONAL EMERGENCY: Gate Storm Warning",
		"The Association's readers say a Gate storm is coming: a dozen Gates in one week. Chairwoman Seol Ha-won is on every screen. \"If you hold a licence, we need you. If you don't, we need you indoors.\"",
		{
			{ label = "Sign up for the whole week", hint = "Dangerous. Pays very well.", result = { vitality = { -14, -6 }, money = { 12, 26 }, strength = 1, intelligence = 1, setFlags = { "assoc_answered" }, log = "Seven days, nine Gates. You slept in the Association's hall between them, on a folding bed with your name taped to it." } },
			{ label = "Take the night watch on the readers", result = { intelligence = 2, setFlags = { "assoc_helped" }, log = "You watched the needles all week and called three Gates before they opened." } },
			{ label = "Stay home", result = { setFlags = { "assoc_refused" }, log = "You sat the storm out. Your name was not on the thank-you list they read out after." } },
		}),
	card("as_quest_thanks", "assoc_quest", "The Research Wing Says Thanks",
		"A parcel from the Association's research wing: a thank-you note signed by eleven people, and a photo of the barrier they built with the crystals you handed in. It is holding a C-rank Gate shut over a school.",
		{
			{ label = "Go and see the barrier", result = { intelligence = 1, charisma = 1, log = "You stood under the barrier for a while. Your crystals are in there somewhere, humming." } },
			{ label = "Ask what they need next", result = { intelligence = 2, log = "They gave you a list. Radiant crystals are always at the top." } },
		}),
	card("cr_first_craft", "crafted_first", "Made With Your Own Hands",
		"The first thing you ever crafted from mana crystals sits on the bench, still warm. It isn't perfect. The smith looks it over. \"Crooked. But it will hold. Everyone's first one is crooked.\"",
		{
			{ label = "Make another, straighter", result = { intelligence = 2, log = "The second one was straighter. The smith only said \"hm\", which is high praise from a smith." } },
			{ label = "Keep the crooked one", result = { willpower = 1, charisma = 1, log = "You kept the crooked one. It is the only thing you own that you made from nothing." } },
		}),
	card("es_keys", "owns_asset", "The Keys",
		"A heavy ring of keys, a stack of papers, and your name on a door. Owning a place that works for you is a new kind of feeling: part pride, part worry about the bills.",
		{
			{ label = "Meet everyone who works there", result = { charisma = 2, log = "You learned every name on the payroll. They work harder for someone who knows them." } },
			{ label = "Go through the books line by line", result = { intelligence = 2, log = "You read the books twice. You know what the place costs to the last won." } },
		}, 18),
	card("es_wonder", "owns_wonder", "The Sort of Thing People Point At",
		"What you just bought is on the evening news. \"...paid for in full, by a Hunter,\" says the reporter, standing in front of it. Your phone has not stopped buzzing.",
		{
			{ label = "Give one interview, then go back to work", result = { charisma = 3, log = "One interview. You talked about the people who work there, not the price." } },
			{ label = "Turn the phone off", result = { willpower = 2, log = "You turned your phone off and went for a walk round your new place. It took a while." } },
		}, 18),
	card("es_hammer", "owns_relic", "The Hammer Falls",
		"The grand auction's hall goes silent when the hammer comes down. \"Sold.\" The relic is carried to you on a cushion by two Association guards. It is older than the Gates, and now it is yours.",
		{
			{ label = "Hold it for a moment", result = { willpower = 2, intelligence = 1, log = "It was heavier than it looked, and warm. You understood why people pay what they pay." } },
			{ label = "Have it locked away at once", result = { intelligence = 2, log = "It went straight into a vault. You sleep better knowing where it is." } },
		}, 18),
	card("es_inherited", "inherited_estate", "What They Left You",
		"A lawyer reads the list out loud: the buildings, the businesses, the things in the vault. All of it has your name on it now. All of it was built by someone who is not here to see you take it.",
		{
			{ label = "Promise to look after it", result = { willpower = 3, log = "You walked through every door they left you, and promised each room you would look after it." } },
			{ label = "Ask the staff to tell you about them", result = { charisma = 2, intelligence = 1, log = "Everyone who worked for them had a story. You listened to all of them." } },
		}, 12),
	card("es_second_morning", "estate_revived", "The Second Morning",
		"You wake up in a clean white room. A healer is writing on a chart. \"That should have been the end of you,\" she says. \"It wasn't. Try not to make it a habit.\"",
		{
			{ label = "Thank everyone in the building", result = { charisma = 2, log = "You thanked every healer on the floor by name. It took all afternoon." } },
			{ label = "Think about what you'd have missed", result = { willpower = 3, log = "You lay there a long time, counting the people you would have left. Then you got up." } },
		}),
}
