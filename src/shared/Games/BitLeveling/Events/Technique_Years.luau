--[[
	TECHNIQUES: THE YEARS ON THE LICENCE (ORIGINAL GAME CONTENT). The refresher yard behind the
	branch, and what its Senior Instructor teaches at a Hunter's renewals: Veteran's Craft
	(Games/BitLeveling/Techniques.luau, group tq_veteran).

	THE CLOCK. A licence is renewed every year, but only some renewals are a morning in the yard:
	the first, and then the third, sixth, tenth, fifteenth and twentieth years. tq_year_1 comes by
	itself the year after a Hunter is licensed (always, once); each one schedules the next, and
	sets tq_y1, tq_y3, tq_y6, tq_y10, tq_y15, tq_y20: the marks of "years active" that other
	technique cards wait on (a season abroad wants three years, a mentor wants to see you last).

	    year 1    Breath Count or Second Wind (the other one later, back in the yard)
	    year 3    Marked Exit
	    year 6    Measured Strike (D-rank and up)
	    year 10   Everything You've Got: an ultimate, for any rank at all
	    year 15   Veteran's Wall (B-rank and up)
	    year 20   The Long Road (A-rank and up)
	  and between them, for those with the years: Callout, Old Hand's Read, Economy of Motion.

	A rank that can't use a renewal's technique gets a different morning (and says why: rank is
	fixed at awakening, and nobody in the yard pretends otherwise). Mangil Ryu, Eunsol Maeng and
	Dohyun Gyeong are this game's own.
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash, nxt = T.chk, T.teach, T.learn, T.learnClash, T.next

return T.cards({
	-- ── year 1 ──
	{
		id = "tq_year_1", title = "The First Renewal", always = true, once = true, weight = 1,
		-- (tq_woke: the year after the card about the age they awakened at, Technique_Awakening.luau,
		-- so a new Hunter's first year isn't two of these at once)
		when = { flags = { "licensed", "tq_woke" }, notFlags = { "tq_y1" } },
		text = "Your licence's first renewal comes with a morning in the refresher yard behind the branch: a painted car park, padded posts, and Senior Instructor Mangil Ryu, a retired B-rank with a whistle and a bad shoulder. He walks down the line of first-years and stops at you. 'Everybody gets one thing from me in their first year,' he says. 'It isn't a spell. It's a habit. Pick.'",
		choices = {
			{ label = "The breathing", hint = "Learn Breath Count.", result = teach("breath_count", { sanity = 2, setFlags = { "tq_y1" }, schedule = nxt("tq_year_3", 2), log = "Four in, four out, until the yard went quiet inside your head. 'Before every Gate,' he said. 'You'll forget. Then one day you won't, and that'll be the day it matters.'" }) },
			{ label = "The second breath, mid-fight", hint = "Learn Second Wind.", result = teach("second_wind", { vitality = 3, setFlags = { "tq_y1" }, schedule = nxt("tq_year_3", 2), log = "He had you sprint the yard until you saw spots, then made you breathe once, properly, and go again. The second sprint was faster. 'There's always one more in there,' he said. 'Finding it is the whole job.'" }) },
			{ label = "Ask him which one kept him alive", clash = chk("charisma", 2, 4, 3, "A retired B-rank's patience"),
				win = teach({ "breath_count", "second_wind" }, { charisma = 1, setFlags = { "tq_y1" }, schedule = nxt("tq_year_3", 2), log = "He looked at you for a long moment, and then he laughed. 'Both. On the same day.' He kept you an hour after the others had gone and taught you the two of them together, the way he'd needed them." }),
				lose = teach("breath_count", { setFlags = { "tq_y1" }, schedule = nxt("tq_year_3", 2), log = "'Clever,' he said, not kindly. 'Breathing. Go and stand over there.' You stood over there, and breathed, and by noon it had started to work." }) },
		},
	},
	-- ── year 3 ──
	{
		id = "tq_year_3", title = "Three Years on the Licence", weight = 0, once = true,
		when = { flags = { "licensed", "tq_y1" }, notFlags = { "tq_y3" } },
		text = "Third renewal. Mangil Ryu looks at your card, then at you, as if checking the two still match. 'Three years. Good. Most of what gets a Hunter in the first three is going in. After that it's getting out.' He points across the yard, where somebody has painted a door on the far wall.",
		choices = {
			{ label = "Learn where the door is", hint = "Learn Marked Exit.", result = teach("marked_exit", { agility = 1, setFlags = { "tq_y3" }, schedule = nxt("tq_year_6", 3), log = "He walked you round the yard blindfolded and asked, every ten steps, where the door was. By noon you could point at it with your eyes shut. You've pointed at one in every room since." }) },
			{ label = "Try to reach the door past him", clash = chk("agility", 2, 5, 3, "Mangil Ryu, between you and the door"),
				win = teach("marked_exit", { agility = 2, setFlags = { "tq_y3" }, schedule = nxt("tq_year_6", 3), log = "You went left, he went left, and you were already going right. Your palm hit the painted door. 'There,' he said, pleased and a little out of breath. 'That. Every time.'" }),
				lose = teach("marked_exit", { vitality = -2, setFlags = { "tq_y3" }, schedule = nxt("tq_year_6", 3), log = "He put you on the tarmac twice without seeming to move. The third time you didn't go at him at all; you went round. 'Took you long enough,' he said, and helped you up." }) },
			{ label = "Renew and go", result = { setFlags = { "tq_y3" }, schedule = nxt("tq_year_6", 3), log = "You signed and left. The painted door is still on the wall. So is he, most mornings." } },
		},
	},
	-- ── year 6 ──
	{
		id = "tq_year_6", title = "Six Years", weight = 0, once = true,
		when = { flags = { "licensed", "tq_y3" }, notFlags = { "tq_y6" } },
		text = "Sixth renewal. There are fewer faces from your first morning in the yard every time. Mangil Ryu has a clipboard this year and a brace on one knee. 'You've stopped being new,' he says. 'So now I can teach you something, as well as just keeping you breathing. One blow. Where it goes.'",
		choices = {
			learn("measured_strike", "Spend the morning on one blow", nil, { strength = 1, setFlags = { "tq_y6" }, schedule = nxt("tq_year_10", 4), log = "One blow, on one padded post, four hundred times, while he moved your elbow a finger's width at a time. The four hundred and first split the post. He wrote something on the clipboard." }),
			{ label = "Hold the pads for everyone else", hint = "An E-rank's morning: the blow needs more mana than your rank carries.", requires = { form = T.below(2) },
				result = { willpower = 2, charisma = 1, setFlags = { "tq_y6" }, schedule = nxt("tq_year_10", 4), log = "An E-rank's mana doesn't carry that blow far enough to matter, and you both knew it. You held the pads all morning, and learned more from watching fifty people get it wrong than they did. 'Six years at E,' he said at the end. 'Do you know how rare that is?'" } },
			{ label = "Ask what the clipboard is for", result = { intelligence = 1, sanity = -1, setFlags = { "tq_y6" }, schedule = nxt("tq_year_10", 4), log = "He turned it round. A list of every Hunter he'd ever had in the yard, in his small square handwriting, most of them with a line through. Your name didn't have one. 'Keep it that way,' he said." } },
		},
	},
	-- ── year 10 ──
	{
		id = "tq_year_10", title = "Ten Years", weight = 0, once = true,
		when = { flags = { "licensed", "tq_y6" }, notFlags = { "tq_y10" } },
		text = "Ten years on the licence. The Association sends a letter and a pin that nobody wears. Mangil Ryu, who is properly old now, doesn't bother with the yard. He takes you to the canteen, buys two bowls of noodles, and says: 'Ten years. Whatever it says on your card, you know exactly how much you've got. Most people never find out. I'm going to show you how to spend all of it at once.'",
		choices = {
			{ label = "Learn to spend all of it", hint = "Learn Everything You've Got: an ultimate, whatever your rank.", result = teach("everything_youve_got", { willpower = 2, setFlags = { "tq_y10" }, schedule = nxt("tq_year_15", 5), log = "It took the whole afternoon, in the empty yard, and when it finally went the padded posts leaned outward in a ring. You sat down on the tarmac. He nodded. 'Once a fight. No more. And never first.'" }) },
			{ label = "Ask what it cost him", clash = chk("willpower", 2, 6, 3, "The answer"),
				win = teach("everything_youve_got", { willpower = 2, sanity = 2, setFlags = { "tq_y10" }, schedule = nxt("tq_year_15", 5), log = "'A shoulder,' he said. 'And I'd spend it again.' He told you the whole of it, the break at the bus depot, the nine people behind him. Then he showed you how. You listened to all of it and didn't look away." }),
				lose = teach("everything_youve_got", { sanity = -2, setFlags = { "tq_y10" }, schedule = nxt("tq_year_15", 5), log = "He told you, and you wished you hadn't asked, and he saw that, and was kind about it. He showed you how anyway. You've thought about the bus depot every time you've used it." }) },
			{ label = "Finish the noodles and say you'd rather not know", result = { sanity = 1, setFlags = { "tq_y10", "tq_ten_later" }, schedule = nxt("tq_year_15", 5), log = "'Fair enough,' he said. 'It's there when you want it.' He paid for the noodles. He's never once let you pay." } },
		},
	},
	-- ── year 15 ──
	{
		id = "tq_year_15", title = "Fifteen Years", weight = 0, once = true,
		when = { flags = { "licensed", "tq_y10" }, notFlags = { "tq_y15" } },
		text = "The yard has a new Senior Instructor: Eunsol Maeng, who stood two places down the line from you at your first renewal. Mangil Ryu sits on a folding chair by the fence with a flask of barley tea, correcting her corrections. This year's morning is for the fifteen-year Hunters only, and there are six of you. 'A wall,' says Maeng. 'Not a spell. You, standing where it matters, for longer than is sensible.'",
		choices = {
			learn("veterans_wall", "Stand where she tells you", nil, { vitality = 4, setFlags = { "tq_y15" }, schedule = nxt("tq_year_20", 5), log = "You stood. The rookies were told to get past you, and then the instructors were, and then all of them at once. Nobody did. From the fence, the old man said, 'Feet,' once, and then nothing else all morning." }),
			{ label = "Stand in the wall with the others", hint = "The wall takes more mana than your rank holds alone.", requires = { form = T.below(4) },
				result = { vitality = 3, willpower = 2, setFlags = { "tq_y15" }, schedule = nxt("tq_year_20", 5), log = "The wall needs more mana than your rank gives you to hold by yourself. Held by the six of you, shoulder to shoulder, it stood all morning. Maeng says that's the real lesson, and that the higher ranks never learn it." } },
			{ label = "Sit by the fence with the old man", result = { sanity = 3, charisma = 1, setFlags = { "tq_y15" }, schedule = nxt("tq_year_20", 5), log = "He poured you barley tea from the flask without asking and the two of you watched the wall hold. 'She's better at this than I was,' he said. 'Don't tell her. Tell her next year.'" } },
		},
	},
	-- ── year 20 ──
	{
		id = "tq_year_20", title = "Twenty Years", weight = 0, once = true,
		when = { flags = { "licensed", "tq_y15" }, notFlags = { "tq_y20" } },
		text = "Twenty years on the licence. There's a small ceremony you tried to get out of. The folding chair by the fence is empty this year: Mangil Ryu isn't well enough to come, but he has sent a note, in his small square handwriting. 'I have nothing left to teach you. You have one thing left to learn. Walk the yard once, slowly, with everyone you ever raided with in your head. All of them.'",
		choices = {
			learn("the_long_road", "Walk the yard", nil, { sanity = 4, charisma = 2, setFlags = { "tq_y20" }, log = "You walked it. The ones who are still raiding, and the ones who aren't, and the ones with a line through their names on his clipboard. By the far wall there was light coming off you, and off everyone standing near you. Eunsol Maeng didn't say anything. She took the note and folded it into her pocket." }),
			{ label = "Walk the yard anyway", hint = "It isn't a move your rank can make. Walk it all the same.", requires = { form = T.below(5) },
				result = { sanity = 5, willpower = 2, setFlags = { "tq_y20" }, log = "It isn't a move your rank can make, and it doesn't matter. You walked the yard with every one of them in your head, and came back to the gate lighter than you'd been in years. Twenty years. Most people with a card like yours never see five." } },
			{ label = "Read the note again and go home", result = { sanity = 2, setFlags = { "tq_y20" }, log = "You read it twice more on the bus. You'll walk the yard some other morning, when nobody's watching. He'd understand that. He'd probably prefer it." } },
		},
	},

	-- ── between the renewals ──
	{
		id = "tq_vet_callout", title = "The Raid Leader Who Lost His Voice", weight = 6, cooldown = 6,
		when = { minAge = 18, form = T.from(2), flags = { "licensed", "tq_y3" }, noTrait = T.id("callout") },
		text = "Dohyun Gyeong led freelance raids for twenty years by shouting over them. An operation on his throat has left him with a whisper, and he's selling his van. Before he goes, he is teaching a handful of Hunters the only thing he says he ever really knew: what to shout, and when. The class is in a car park. He conducts it with a whistle and a whiteboard.",
		choices = {
			learn("callout", "Join the class", nil, { charisma = 1, log = "Three words, never four. The name of the person, the thing to do, and 'now'. He made you shout it across the car park until a window opened two streets away. He wrote on the whiteboard: GOOD." }),
			learnClash("callout", "Lead his old party for one raid while he listens", "Charisma, against a party that has only ever followed one voice.", chk("charisma", 2, 5, 3, "A party that has only ever followed one voice"),
				teach("callout", { charisma = 2, money = { 2, 5 }, log = "You called it clean from the first room to the last, and his old Tanker turned on your word without looking round. Outside, Gyeong shook your hand for a long time. He gave you the whistle." }),
				{ sanity = -1, log = "You shouted the wrong thing at the wrong moment and the Tanker went left. Nobody was hurt. Gyeong patted your arm and whispered, 'Again next week.' Next week he'd sold the van." }),
			{ label = "Wish him well and leave him to it", result = { sanity = 1, log = "You shook his hand. His grip was the loudest thing about him now." } },
		},
	},
	{
		id = "tq_vet_read", title = "The Notebook of Shapes", weight = 6, cooldown = 6,
		when = { minAge = 18, form = T.from(3), flags = { "licensed", "tq_y6", "hw_was_raid" }, noTrait = T.id("old_hands_read") },
		text = "At the end of a raid you catch yourself telling the rookies where the thing will be weak before it has finished coming out of the dark. You're right. You've been right for a while. You've never written any of it down: the way a kind of monster carries its weight, the place its mana runs thin.",
		choices = {
			learn("old_hands_read", "Write all of it down", nil, { intelligence = 2, log = "It filled a notebook: sketches, arrows, where each kind is thin. Writing it down made it something you could do on purpose. The rookies started asking to borrow the notebook. You started saying no." }),
			learnClash("old_hands_read", "Test it: call the weak point before every fight for a season", "Intelligence, against a season of Gates.", chk("intelligence", 2, 6, 3, "A season of Gates"),
				teach("old_hands_read", { intelligence = 2, money = { 3, 8 }, log = "Twenty-three raids, twenty-two right calls. Your team's clear times dropped by a third and somebody at the guild office noticed. The one you got wrong, you drew twice." }),
				{ sanity = -2, log = "You called it wrong in the second week, loudly, and a rookie believed you. No lasting harm. You stopped calling them out loud. You haven't stopped noticing." }),
			{ label = "Keep it to yourself", result = { log = "It's still in your head, where it works well enough. Some things get worse when you look at them." } },
		},
	},
	{
		id = "tq_vet_economy", title = "Counting Steps", weight = 6, cooldown = 6,
		when = { minAge = 26, form = T.from(3), flags = { "licensed", "tq_y10" }, noTrait = T.id("economy_of_motion") },
		text = "The physiotherapist at the branch clinic treats old Hunters and has opinions about all of them. She watches you cross her room once and says: 'You walk like someone carrying a shield he put down ten years ago. Half of what you do in a fight, you do twice. I can fix that. You won't enjoy it.'",
		choices = {
			learn("economy_of_motion", "Do the exercises", nil, { vitality = 4, agility = 1, log = "Six months of walking across her room with a book on your head and a metronome ticking. You felt ridiculous. Then one raid you noticed you'd finished a fight and weren't out of breath, and that the claw that should have caught you hadn't." }),
			learnClash("economy_of_motion", "Race the rookies round the yard, her way", "Agility, against people half your age.", chk("agility", 2, 6, 3, "People half your age"),
				teach("economy_of_motion", { agility = 2, log = "They ran. You did what she'd shown you: no step that wasn't needed. You came in second of thirty, breathing through your nose. The rookie who won asked how old you were. You told him. He sat down." }),
				{ vitality = -3, log = "You tried to run it the old way, with everything. Your knee said no on the second lap. She didn't say 'I told you so.' She wrote it on your chart." }),
			{ label = "Tell her you've managed this long", result = { log = "'So have my other patients,' she said, and went back to her notes. You noticed, on the way out, that you were counting your steps." } },
		},
	},

	-- ── back in the yard: the habit you didn't pick, the door you walked past ──
	{
		id = "tq_yard_breath", title = "The Yard, Off Season", weight = 5, cooldown = 4,
		when = { flags = { "licensed", "tq_y1" }, noTrait = T.id("breath_count") },
		text = "The refresher yard is open to any licensed Hunter on weekday mornings, and almost nobody comes. Mangil Ryu is there anyway, hosing down the padded posts. He sees you and doesn't stop. 'You never did learn to breathe,' he says. 'I've got twenty minutes.'",
		choices = {
			learn("breath_count", "Give him twenty minutes", nil, { sanity = 2, log = "Four in, four out. It took the full twenty. He went back to hosing the posts as if nothing had happened, and you stood in the yard for a while, breathing, feeling stupid and much better." }),
			{ label = "Help him with the posts and skip the lesson", result = { strength = 1, log = "You scrubbed forty posts. He told you which Hunter had split which one, and when, and what had become of them. It was a kind of lesson." } },
		},
	},
	{
		id = "tq_yard_wind", title = "One More Lap", weight = 5, cooldown = 4,
		when = { flags = { "licensed", "tq_y1" }, noTrait = T.id("second_wind") },
		text = "A weekday morning in the refresher yard, nearly empty. Mangil Ryu is timing two rookies round the painted track with a stopwatch older than they are. He waves you over. 'You took the breathing, your first year. Sensible. Want the other one? It's unpleasant.'",
		choices = {
			learn("second_wind", "Run the laps", nil, { vitality = 3, log = "He ran you until the edges of the yard went grey, and then said, 'Now. One breath. All the way down.' The next lap was your fastest. The rookies watched with their mouths open. You pretended it was easy." }),
			{ label = "Time the rookies for him", result = { charisma = 1, log = "You held the stopwatch. One of the rookies took four seconds off her lap because a real Hunter was watching. He noticed. 'You can come again,' he said." } },
		},
	},
	{
		id = "tq_yard_exit", title = "The Painted Door", weight = 5, cooldown = 4,
		when = { flags = { "licensed", "tq_y3" }, noTrait = T.id("marked_exit") },
		text = "You're early for an appointment at the branch, and the refresher yard is empty. The door somebody painted on the far wall is still there, a little faded. You remember not bothering with it. You remember, too, a raid last year where you turned round in a cave and for one long second had no idea which way was out.",
		choices = {
			learn("marked_exit", "Walk the yard with your eyes shut until you can point at it", nil, { agility = 1, log = "It took most of the morning and you walked into two posts. You missed the appointment. You can find the way out of any room now without looking, and you check, every time, before anything else." }),
			{ label = "Go to your appointment", result = { log = "You went in. The door stayed on the wall. You did look for the exit in the waiting room, though, before you sat down." } },
		},
	},
	{
		id = "tq_ten_again", title = "The Pin Nobody Wears", weight = 6, cooldown = 3,
		when = { flags = { "licensed", "tq_y10", "tq_ten_later" }, noTrait = T.id("everything_youve_got") },
		text = "You find the ten-year pin at the bottom of a drawer, and with it the memory of two bowls of noodles and an offer you turned down. The old instructor is in the canteen most lunchtimes still, at the same table. He said it would be there when you wanted it.",
		choices = {
			{ label = "Sit down at his table", hint = "Learn Everything You've Got.", result = teach("everything_youve_got", { willpower = 2, clearFlags = { "tq_ten_later" }, log = "He didn't ask what had changed your mind. He finished his noodles, walked you to the empty yard, and showed you how to spend all of it at once. The posts leaned outward in a ring. 'Once a fight,' he said. 'And never first.'" }) },
			{ label = "Put the pin back in the drawer", result = { log = "Not yet. It's there when you want it. So, for now, is he." } },
		},
	},
})
