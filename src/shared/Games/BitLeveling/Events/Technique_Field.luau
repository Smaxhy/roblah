--[[
	TECHNIQUES: WHAT THE FIELD TEACHES (ORIGINAL GAME CONTENT). Three groups nobody can enrol in
	(Games/BitLeveling/Techniques.luau):

	SELF-MADE (tq_self). The notes a Hunter keeps after raids, and where they lead:
	    tq_self_1            three years on the licence and a raid behind you: Raid Rhythm
	    tq_self_<class>      two years on, the move your class's notes were about (one a class:
	                         Worn Groove, Margin Notes, Blind Spot, Standing Order, Ranging Shot,
	                         Rounds); a failed try comes round again in two years
	    tq_self_sig          three years after that: Signature, an ultimate (D-rank and up)

	SURVIVOR'S ARTS (tq_survivor). Each waits on a mark the engine leaves on a life that came
	through an incident (Engine/HunterWorld.afterChoice):
	    hw_was_break   a Dungeon Break               Street Sense > Hold the Corner
	    hw_saved       you got people out            Carry Out > Stand Over; with a break: Breakwater
	    hw_was_red     a Red Gate                    Sealed Calm > Red Hour; an S-rank: Last One Out
	    hw_was_double  a Double Dungeon (this game's own, never the Cartenon Temple): Hollow Echo

	MONSTER STUDIES (tq_beast). Now and then one monster doesn't fight like the rest of its kind.
	Nine cards for Hunters who have raided, each a choice between fighting it and watching it:
	a wolf that circled, a web under tension, harpies with the high ground, a golem that waited,
	a blade mantis, a sea-serpent, a basilisk, a marsh drake, the white lycan.

	Nobody under 18 is in any of the fights here.
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash, nxt = T.chk, T.teach, T.learn, T.learnClash, T.next

local cards = {}
local function add(list: { any })
	for _, c in T.cards(list) do
		table.insert(cards, c)
	end
end

-- ══ SELF-MADE ══════════════════════════════════════════════════════════════
local CLASS_CARDS = { "tq_self_fighter", "tq_self_mage", "tq_self_assassin", "tq_self_tanker", "tq_self_ranger", "tq_self_healer" }
add({
	{
		id = "tq_self_1", title = "Something You Keep Doing", weight = 7, cooldown = 4,
		when = { minAge = 18, flags = { "licensed", "tq_y3", "hw_was_raid" }, noTrait = T.id("raid_rhythm") },
		text = "You've started keeping notes after raids: what went right, what you'd do again. Reading back through a year of them, you find the same line a dozen times in a dozen states of tiredness: 'found the pace.' Every raid that went well had a moment when the whole party stopped needing to speak. You've never looked at what you do in that moment.",
		choices = {
			learn("raid_rhythm", "Work out what you do in that moment", nil, { intelligence = 1, setFlags = { "tq_self_a" }, schedule = T.nextAll(CLASS_CARDS, 2), log = "It's a breath, and a half-step, and something you do with your mana that the others feel without knowing they feel it. You can do it on purpose now. You wrote it on a fresh page and underlined it twice. There are a lot of pages left." }),
			learnClash("raid_rhythm", "Try to set the pace on purpose, in a real raid", "Charisma, against a party that doesn't know it's being conducted.", chk("charisma", 2, 5, 3, "A party that doesn't know it's being conducted"),
				teach("raid_rhythm", { charisma = 2, money = { 1, 4 }, setFlags = { "tq_self_a" }, schedule = T.nextAll(CLASS_CARDS, 2), log = "You set it in the first room and held it to the last, and the raid took forty minutes less than the listing said. At the exit the party's leader said, puzzled, 'That was easy.' You wrote that down too." }),
				{ sanity = -1, setFlags = { "tq_self_a" }, schedule = T.nextAll(CLASS_CARDS, 2), log = "You pushed the pace and the party pushed back, and for one room everyone was half a step wrong. So it's real, at least: you can't break something that isn't there. You kept the notebook." }),
			{ label = "Stop keeping notes", result = { sanity = 1, log = "You put the notebook in a drawer. Some Hunters do better not looking at how they do it. You may be one. The drawer isn't locked." } },
		},
	},
})

-- the move each class's notes were about: { class, slug, title, text, the plain way, the test's stat and foe, its win, its loss }
local OWN = {
	{
		"fighter", "worn_groove", "The Cut Again",
		"Two more years of notes, and one line keeps turning up: 'the cut again.' It isn't any of the academy's cuts. It's a cut your arm has made in every raid since your first, without being asked, until it has worn smooth.",
		"Stop correcting it. Make it on purpose", "You stopped trying to fix it into something from a manual. It is what it is: wider than it should be and a little late, and nothing in front of it has ever got out of the way in time. You gave it a page of its own.",
		"strength", "A practice post that has seen every cut in the book", "Use it on the yard's oldest post, in front of everyone",
		"The post had stood through twenty years of Hunters. It came off at the height of your hip. Somebody behind you said a word the Association doesn't print. The yard has a new post now, with your name on it in marker pen.",
		"In front of everyone, your arm did the academy's cut after all, neat and narrow and wrong. The old post didn't even shake. The other cut is still in there. It doesn't like being watched.",
	},
	{
		"mage", "margin_notes", "In the Margins",
		"Two more years of notes. The spells are all in order at the front of the notebook, as the schools teach them. The interesting thing is in the margins: the same small diagram, redrawn fifty times, getting a little less wrong each time. It isn't in any school's book.",
		"Draw it one more time, properly", "You gave it a clean page and drew it with a ruler. Then you went out to the range and cast it, and a column of mana came up exactly where the diagram said it would. You'd invented a spell. You sat down on the gravel for a bit.",
		"intelligence", "A spell nobody has ever checked", "Show the diagram to a school's examiner",
		"The examiner turned the page three ways up, did some arithmetic on her cuff, and looked at you over her glasses. 'This shouldn't work,' she said. 'It does. I don't like it. May I copy it?' You said no. She seemed to respect that.",
		"The examiner found the mistake in four minutes and explained it kindly for twenty. She was right. It's a real mistake, and the spell half-works anyway. You've gone back to the margins.",
	},
	{
		"assassin", "blind_spot", "Where It Can't See",
		"Two more years of notes, and the same four words at the end of a great many of them: 'it never saw me.' Everything has a place it can't see. Somewhere in a few hundred raids, finding that place stopped being something you decide to do.",
		"Work out how you find it", "It's the shoulders. Whatever it is, however many legs, it turns from the shoulders, and for half a breath there's a place just behind them that doesn't exist for it. You can be in that place before the half-breath is up. You wrote: 'shoulders.'",
		"agility", "A sparring partner who knows you're coming", "Try it on a partner who knows it's coming",
		"She knew exactly what you were going to do, and turned to stop it, and you were already behind the turn. She said a rude word and then laughed. 'Again,' she said, six times. It worked six times.",
		"She knew it was coming and she was simply there first, with a practice blade against your ribs. So it only works on things that don't know. You wrote that down. Most things don't know.",
	},
	{
		"tanker", "standing_order", "Behind Me",
		"Two more years of notes. Yours are short, since a Tanker's raid is mostly standing still, but one phrase is in nearly all of them, in quotation marks: 'behind me.' You've said it so many times, to so many people, that lately something happens when you do.",
		"Say it, and pay attention to what happens", "You said it in an empty hall, to nobody, and the air behind you went thick, like standing in the lee of a wall. It's not the shield. It's you. Everything in front of you looked your way at once, even the pigeons.",
		"vitality", "A whole training squad told to get past you", "Say it with a squad told to get past you",
		"'Behind me,' you said to the trainee at your back, and nine people spent ten minutes failing to get round you. The trainee didn't get touched once. She's told everyone. You're a little embarrassed about how pleased you are.",
		"You said it, and they came round both sides at once, and the trainee behind you got tagged out in a minute. It only holds when you mean it, it turns out, and that day you were thinking about lunch. You've written: 'mean it.'",
	},
	{
		"ranger", "ranging_shot", "The Second Arrow",
		"Two more years of notes, with little sketches of arcs in them. One habit is in every sketch: you loose once to find out, and the second arrow is always in the air before the first has landed. The first is a question. Nobody ever taught you the second.",
		"Work out what the second one knows", "The first arrow tells you the wind, the range and which way it'll flinch. The second already knows all three. You stopped thinking of them as two shots. It's one shot with a question in front of it.",
		"agility", "A moving target at the far end of the range", "Try it on the range's far moving target",
		"The first went a hand's width wide, as it was meant to. The second took the target off its rail. The range officer walked the whole length to look at it and walked back shaking his head. 'You missed on purpose,' he said. 'Who does that?'",
		"The first arrow went wide, as meant, and so did the second, as not meant. The range officer was polite about it. The idea's right. Your hands need another year.",
	},
	{
		"healer", "rounds", "Walking the Line",
		"Two more years of notes. A Healer's are mostly names and what was wrong with them. But every entry ends the same way, whatever happened in the raid: 'walked the line.' After every fight you go down the party one by one and check everyone, yourself last. Lately the light has been going with you.",
		"Let the light walk the line with you", "You stopped sending it and let it follow. It went down the party the way you do, one by one, staying a moment with each, and it didn't stop when you did. The Tanker said it felt like being tucked in. He asked you not to repeat that.",
		"willpower", "A long raid with no time to stop", "Keep it going through a whole raid",
		"Six hours, eleven rooms, and the light never stopped walking the line. Nobody in the party noticed until the exit, when they realised nobody was limping. You were so tired you fell asleep on the collection truck. They let you.",
		"It held for three rooms, then went out like a lamp with no oil, and you finished the raid with nothing left for anybody. Everyone got home. It needs more of you than you had that day.",
	},
}
local own = {}
for _, o in OWN do
	local class, slug, title, text, plain, plainLog, stat, foe, testLabel, winLog, loseLog = o[1], o[2], o[3], o[4], o[5], o[6], o[7], o[8], o[9], o[10], o[11]
	local id = "tq_self_" .. class
	table.insert(own, {
		id = id, title = title, weight = 0, cooldown = 2,
		when = { minAge = 18, flags = { "licensed", "tq_self_a", "class_" .. class }, noTrait = T.id(slug) },
		text = text,
		choices = {
			learn(slug, plain, nil, { [stat] = 1, setFlags = { "tq_self_b" }, schedule = nxt("tq_self_sig", 3), log = plainLog }),
			learnClash(slug, testLabel, nil, chk(stat, 2, 5, 3, foe),
				teach(slug, { [stat] = 2, charisma = 1, setFlags = { "tq_self_b" }, schedule = nxt("tq_self_sig", 3), log = winLog }),
				{ sanity = -1, schedule = nxt(id, 2), log = loseLog }),
			{ label = "Leave it in the notebook for now", result = { schedule = nxt(id, 2), log = "Not yet. You turned the page. It'll still be there in a couple of years, a little more worn in." } },
		},
	})
end
add(own)
add({
	{
		id = "tq_self_sig", title = "The Last Page", weight = 0, once = true,
		when = { minAge = 21, flags = { "licensed", "tq_self_b" }, noTrait = T.id("signature") },
		text = "Other Hunters have started describing you by a move. Not your class, not your rank: the thing you do. You overhear it at a collection point. 'You know, the one who...' and then a gesture with both hands. Three more years of notes, and the notebook has one page left.",
		choices = {
			learn("signature", "Fill the last page", nil, { willpower = 2, charisma = 1, log = "It took a month to write and a season to get right: everything you have, outward, once. It isn't in any book and it won't be, since you've decided not to write a second copy. When you do it now, people who've never met you know who you are." }),
			{ label = "Fill the last page with what you have", hint = "It would take more mana than an E-rank's.", requires = { form = T.below(2) },
				result = { willpower = 2, sanity = 3, log = "An E-rank's mana won't carry a move like the one they describe, and you know it better than anyone. You filled the last page anyway, with everything the notebook had taught you, in order, in your best handwriting. A rookie asked to read it. You let her. She copied all of it." } },
			{ label = "Leave the last page blank", result = { sanity = 2, log = "You closed the notebook with a page to spare. A blank page is a kind of signature too. You bought a second notebook the same week." } },
		},
	},
})

-- ══ SURVIVOR'S ARTS ════════════════════════════════════════════════════════
add({
	{
		id = "tq_surv_street", title = "It Comes Back at Crossings", weight = 7, cooldown = 4,
		when = { flags = { "licensed", "hw_was_break" }, noTrait = T.id("street_sense") },
		text = "Weeks after the break, it still happens at crossings: the lights change, the crowd steps off the kerb, and your legs want to run. Not from anything. Only to run, the way they ran that day, down the one street that turned out to be clear. Your legs knew which street. You didn't. You still don't know how.",
		choices = {
			learn("street_sense", "Run it out, on purpose, every morning", nil, { agility = 1, sanity = 2, log = "You started running before work: no route, wherever your legs chose. They choose well. They always take the street with the open end. After a month the thing at crossings had stopped being a fright and become something you could call on." }),
			learnClash("street_sense", "Go back and stand where it happened", "Willpower, against the street where the Gate broke.", chk("willpower", 2, 5, 3, "The street where the Gate broke"),
				teach("street_sense", { willpower = 1, sanity = 3, log = "The road has been resurfaced. There's a flower shop where the cordon was. You stood on the spot for a long time, and then you walked, not ran, down the street your legs had picked that day, and at the end of it something in you let go." }),
				{ sanity = -3, log = "You got as far as the corner and your legs took you home by the fastest way they knew. It was very fast. You'll try again, when you can stand to." }),
			{ label = "Wait for it to fade", result = { sanity = 1, log = "It's fading. Slowly, the way these things do. You still cross with the crowd, never ahead of it." } },
		},
	},
	{
		id = "tq_surv_corner", title = "Ninety Seconds", weight = 7, cooldown = 4,
		when = { minAge = 18, flags = { "licensed", "hw_was_break" }, trait = T.id("street_sense"), noTrait = T.id("hold_the_corner") },
		text = "The Association reviews every break, and its incident reviewer has asked you in. She plays you a piece of street-camera footage with no sound. A corner. Monsters coming up the road. A figure at the corner with both hands out, and for ninety seconds nothing gets past. 'That's you,' she says. 'Would you like to tell me how?' You don't remember any of it.",
		choices = {
			learn("hold_the_corner", "Watch it until you remember", nil, { willpower = 1, intelligence = 1, log = "She played it eleven times. On the twelfth your hands moved along with the figure's, and you felt it: a line, drawn across the road, that you had simply decided nothing would cross. She stopped the tape. 'There it is,' she said. She wrote it up under your name." }),
			learnClash("hold_the_corner", "Try to do it again, there in the review room", "Willpower, against a thing you did without knowing how.", chk("willpower", 2, 5, 3, "A thing you did without knowing how"),
				teach("hold_the_corner", { willpower = 2, log = "You put both hands out, the way the figure had, and thought about the people who'd been behind you that day. A line of mana went down across the reviewer's carpet and her chair rolled back half a metre by itself. 'Please warn me next time,' she said. She was smiling." }),
				{ sanity = -2, log = "Nothing came. You stood in a small office with your hands out, feeling foolish, while the figure on the screen did it without effort. 'It was real,' the reviewer said. 'It'll come back.' She gave you a copy of the tape." }),
			{ label = "Ask her to turn it off", result = { sanity = 1, log = "She turned it off straight away and apologised. Not everyone wants to see it. She kept the file open, all the same." } },
		},
	},
	{
		id = "tq_surv_breakwater", title = "The Push", weight = 6, cooldown = 5,
		when = { minAge = 18, form = T.from(3), flags = { "licensed", "hw_was_break", "hw_saved" }, noTrait = T.id("breakwater") },
		text = "There's a moment from the break you've never told anyone about. The air came out of the Gate like a wave, and everyone around you went down, and you didn't. You pushed. You don't know with what. The people behind you got up and ran, and they got away, and today one of them has found you, to say thank you.",
		choices = {
			learn("breakwater", "Find out what you pushed with", nil, { willpower = 2, log = "She told you what it had looked like from behind: the wave coming, and breaking on you like the sea on a harbour wall. With that picture in your head you found it in a week. It needs somebody behind you. You've tested it. It only works when there's somebody behind you." }),
			learnClash("breakwater", "Try it against the practice range's pressure wall", "Willpower, against a wall built to knock Hunters down.", chk("willpower", 3, 6, 3, "A wall built to knock Hunters down"),
				teach("breakwater", { willpower = 2, vitality = 3, log = "The range's pressure wall is built to knock a C-rank flat. You put the woman's face in your mind, and pushed, and the wall's own blast went back into its housing and tripped every breaker in the building. They've asked you to give notice next time." }),
				{ vitality = -4, sanity = -1, log = "It knocked you flat, the way it's built to. There was nobody behind you, and you think that may be the whole of the reason. The range has billed you for the mat." }),
			{ label = "Take the thanks, and leave it there", result = { charisma = 1, sanity = 3, log = "You had tea with her. She has two children, who you met. That was enough. It was a great deal." } },
		},
	},
	{
		id = "tq_surv_carry", title = "How Heavy a Person Is", weight = 7, cooldown = 4,
		when = { minAge = 18, form = T.from(2), flags = { "licensed", "hw_saved" }, noTrait = T.id("carry_out") },
		text = "You know exactly how heavy a person is. You found out at an incident, with somebody over your shoulder who couldn't walk, and a long way to the tape. What you can't account for is the way things kept failing to hit you both. The paramedic who took them off you said, 'You were glowing a bit.' You've been thinking about that.",
		choices = {
			learn("carry_out", "Practise it with a sandbag until the glow comes back", nil, { strength = 1, vitality = 2, log = "Eighty kilos of sand, a car park, and a neighbour's child throwing tennis balls at you for pocket money. In the second week the balls started going wide by themselves. You paid her double. She says you're her best customer." }),
			learnClash("carry_out", "Volunteer for the paramedics' carry-out drill", "Strength, against a full kit, a casualty and four flights of stairs.", chk("strength", 2, 5, 3, "A casualty, a kit bag and four flights of stairs"),
				teach("carry_out", { strength = 2, charisma = 1, log = "Four flights down with a volunteer over your shoulder, while the instructors threw foam blocks. None landed. At the bottom the volunteer said, 'Was that warm, or was that me?' The crew chief asked if you'd ever thought about changing careers." }),
				{ vitality = -3, log = "You made three flights. The volunteer was very understanding about the fourth. It's harder when nobody's really in danger, you've found. You're not sure what to do with that." }),
			{ label = "Decide once was enough", result = { sanity = 2, log = "Once was enough. You hope it's the only time. You do still look, in any crowd, for who you'd carry." } },
		},
	},
	{
		id = "tq_surv_stand", title = "Standing Over", weight = 6, cooldown = 4,
		when = { minAge = 18, form = T.from(2), flags = { "licensed", "hw_saved" }, trait = T.id("carry_out"), noTrait = T.id("stand_over") },
		text = "Carrying somebody out is one thing. There was a different moment, at a different incident, when there was nowhere to carry them to: a stranger on the ground, and you standing over them, and help four minutes away. You've never stood so still. A part of you is still standing there.",
		choices = {
			learn("stand_over", "Let that part of you teach the rest", nil, { willpower = 2, sanity = 1, log = "It isn't a shield, exactly. It's a refusal, with mana in it, the shape of a small room. You stood in your kitchen and made it over an empty chair, and the cat walked in and sat down under it, and wouldn't come out all evening." }),
			learnClash("stand_over", "Go and see the stranger", "Charisma, against four minutes neither of you talks about.", chk("charisma", 2, 5, 3, "Four minutes neither of you talks about"),
				teach("stand_over", { charisma = 2, sanity = 3, log = "They run a stationery shop. They knew you before you'd got through the door. Neither of you said much. When you left there was light round both of you, and they pressed a notebook into your hands and wouldn't take anything for it." }),
				{ sanity = -2, log = "You got as far as the shop's window and saw them inside, serving somebody, perfectly well. You couldn't go in. It was enough to see. The rest can wait." }),
			{ label = "Leave that part of you standing where it is", result = { sanity = 1, log = "It's doing no harm there. Somebody should be standing over that spot. It may as well be you." } },
		},
	},
	{
		id = "tq_surv_calm", title = "No Way Out", weight = 7, cooldown = 4,
		when = { minAge = 18, form = T.from(3), flags = { "licensed", "hw_was_red" }, noTrait = T.id("sealed_calm") },
		text = "Everyone who comes out of a Red Gate is asked the same thing by the same Association counsellor: what was the worst part? You surprise her. The worst part was the first hour, looking for a way out. After that, once you'd understood there wasn't one, something in you went completely quiet. 'That's unusual,' she says, and puts her pen down. 'Has it come back since?'",
		choices = {
			learn("sealed_calm", "Tell her yes, and learn to call it", nil, { willpower = 2, sanity = 2, log = "It took a winter of her office and a breathing exercise that felt like nothing at all. Now you can shut a door inside yourself and stand behind it, and blows land on the door. Wounds close a little, in there. She has written a paper. You're 'Hunter R'." }),
			learnClash("sealed_calm", "Go back to the Gate's old site and find it there", "Willpower, against the place the Gate stood.", chk("willpower", 3, 6, 3, "The place the Red Gate stood"),
				teach("sealed_calm", { willpower = 3, sanity = 3, log = "A car park now, with new tarmac. You stood on bay 14, which is where the frame was, and shut your eyes, and the quiet came up through your shoes. A man asked if you were all right. You told him the truth: never better." }),
				{ sanity = -4, log = "It wasn't quiet that came. It was the first hour. You left. The counsellor has you twice a week now, and says the quiet's still in there, under it." }),
			{ label = "Tell her you'd rather not look at it", result = { sanity = 1, log = "'That's allowed,' she said, and picked up her pen. You talked about your sleep. You sleep fine. That, apparently, is also unusual." } },
		},
	},
	{
		id = "tq_surv_hour", title = "The Red Hour", weight = 6, cooldown = 4,
		when = { minAge = 18, form = T.from(4), flags = { "licensed", "hw_was_red" }, trait = T.id("sealed_calm"), noTrait = T.id("red_hour") },
		text = "There was the quiet. And then there was the other hour, the one you don't describe to the counsellor: when the Gate went red and the thing on the far side of the chamber stood up, and you fought like something cornered. You were stronger in that hour than you've ever been. You've been afraid of it ever since. Lately you've wondered if it's afraid of you.",
		choices = {
			learn("red_hour", "Call it up, on your own terms, in an empty hall", nil, { strength = 2, willpower = 1, log = "It came when you called it. It came like heat. For seven seconds everything you hit broke, and then you sent it away, and it went. That was what you'd needed to find out: that it goes. You sat on the floor of the hall and laughed until the caretaker came." }),
			learnClash("red_hour", "Call it up in a real raid, where it's wanted", "Willpower, against the hour itself.", chk("willpower", 3, 7, 3, "The hour itself"),
				teach("red_hour", { strength = 2, willpower = 2, money = { 5, 14 }, log = "A B-rank boss room, and a moment when the raid was about to go wrong. You let the hour in. Seven seconds. The boss room was cleared and you were yourself again, and your Healer, who'd seen your eyes, asked no questions and stood a little closer after." }),
				{ sanity = -4, vitality = -5, log = "It came, and it didn't go when you told it to. Your party held you back from the last of the fight. It went in the end. You've agreed with yourself: an empty hall first, next time." }),
			{ label = "Leave it where it is", result = { sanity = 2, log = "Some doors should stay shut. You know where this one is, and you know that you could open it. For now, that's all you need." } },
		},
	},
	{
		id = "tq_surv_last", title = "Last One Out", weight = 6, cooldown = 5,
		when = { minAge = 20, form = T.from(6), flags = { "licensed", "hw_was_red" }, noTrait = T.id("last_one_out") },
		text = "The report on the Red Gate has a gap in it. Everyone else on the raid was down. The thing on the throne was up. Then the Gate opened, and you walked out, last. The report says 'cleared'. The Association has never asked what you did in that gap, because nobody asks an S-rank that. Tonight, alone, you ask yourself.",
		choices = {
			learn("last_one_out", "Remember all of it", nil, { strength = 3, sanity = -2, log = "Five blows. You remember each of them now, and what each one cost, and that there was nobody left standing to see. You did it once more, on a slab of dungeon stone they keep at the range for S-ranks. The slab is gravel. Nobody will ever see you do it in a raid unless every other thing has failed." }),
			learnClash("last_one_out", "Do it in front of the one person who was there and woke up", "Willpower, against being seen.", chk("willpower", 3, 8, 4, "Being seen"),
				teach("last_one_out", { strength = 3, charisma = 2, sanity = 2, log = "Your raid's Healer came round first, that day, and has never said what she saw. You asked her to the range. You did it. She watched all five. 'That's what I thought,' she said. 'I wasn't sure I hadn't dreamed it. Thank you.' You hadn't known how much you needed someone else to know." }),
				{ sanity = -3, log = "With somebody watching, you couldn't. Four blows, and the fifth wouldn't come. 'It's all right,' the Healer said. 'It wasn't for showing.' She's right. It's in you, all the same." }),
			{ label = "Leave the gap in the report", result = { sanity = 1, log = "Some things can stay a gap. The report says 'cleared'. That's true, as far as it goes." } },
		},
	},
	{
		id = "tq_surv_echo", title = "A Way Nothing Should Move", weight = 6, cooldown = 5,
		when = { minAge = 20, form = T.from(5), flags = { "licensed", "hw_was_double" }, noTrait = T.id("hollow_echo") },
		text = "You've told the Association everything about the second dungeon, the one inside the first, that shouldn't have been there. Everything but one thing. Something in that place moved in a way nothing should: it folded the room toward itself, for an instant, and let go. You saw how. You've been drawing it in the steam on the bathroom mirror for a year.",
		tags = { "strange" },
		choices = {
			learn("hollow_echo", "Try it, once, somewhere nothing can be harmed", nil, { intelligence = 2, sanity = -2, log = "A quarry, at night. The air folded toward a point in front of you, and a ton of loose stone slid a metre inward, and then it let go. Your ears rang for an hour. It's yours now. You've decided nobody needs to know where it came from, and you've stopped drawing on the mirror." }),
			learnClash("hollow_echo", "Tell the Association's researchers, and try it in their lab", "Intelligence, against a thing nobody has words for.", chk("intelligence", 3, 7, 3, "A thing nobody has words for"),
				teach("hollow_echo", { intelligence = 3, money = { 10, 30 }, log = "Four researchers, a sealed room and nine instruments. It folded; it let go; three instruments gave readings their makers say are impossible. They paid you, and they named it, and the name is nothing like what it was. You prefer yours." }),
				{ sanity = -4, log = "In a bright lab, with people watching, you couldn't make yourself do it. Your hands shook. The researchers were kind, and wrote 'subject declined'. You've gone back to the mirror." }),
			{ label = "Wipe the mirror, and stop", result = { sanity = 3, log = "You wiped the mirror and bought a new shower curtain, as if that had anything to do with it. Some things are better left where you found them." } },
		},
	},
})

-- ══ MONSTER STUDIES ════════════════════════════════════════════════════════
add({
	{
		id = "tq_beast_wolf", title = "The One That Circled", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 18, flags = { "licensed", "hw_was_raid" }, noTrait = T.id("wolfs_circle") },
		text = "A low-rank raid in a dungeon like a pine wood, and a pack of dire wolves doing what packs do. One of them isn't. An old grey one, that never once comes straight at anybody. It circles. It has been circling you, in particular, for some minutes, patient as weather, and you realise that you are watching a technique.",
		choices = {
			{ label = "Fight it, and watch how it moves while you do", clash = T.monster(1, 1, "An old grey dire wolf"),
				win = teach("wolfs_circle", { agility = 1, money = { 1, 3 }, log = "It never came straight. You stopped going straight at it, and that was when it was over. You've used its circle ever since. You went back for a look afterwards; it had gone down facing you, which you thought was right." }),
				lose = { vitality = T.hurt(1, 0.8), sanity = -1, cause = "Killed by a dire wolf in a low-rank raid", log = "It came from where you weren't looking, because that's what the circling was for. Your party drove it off. You learned what it does. You'd have liked to learn how." } },
			learnClash("wolfs_circle", "Let the Tanker hold the pack, and only watch", "Intelligence, against an old wolf's patience.", chk("intelligence", 2, 4, 3, "An old wolf's patience"),
				teach("wolfs_circle", { intelligence = 1, agility = 1, log = "Twenty minutes behind the Tanker's shield, watching one wolf's feet. It's the angle: always a little outside where you can turn to. You tried it on a practice dummy that evening and came at it from a place it didn't have." }),
				{ log = "You watched for twenty minutes and saw a wolf walking in a circle. Whatever it was doing, it was doing it somewhere you couldn't see. The Tanker would like you to help next time." }),
			{ label = "Deal with it quickly, like the others", result = { money = { 1, 2 }, log = "A wolf's a wolf. The raid was done by lunchtime. You did notice it was the last one standing." } },
		},
	},
	{
		id = "tq_beast_spider", title = "The Web That Sang", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 18, flags = { "licensed", "hw_was_raid" }, noTrait = T.id("spiders_line") },
		text = "A nest dungeon, low rank, the kind collection crews hate. Most cave spiders' webs are glue, and a torch deals with them. Deep in this one a broodmother has strung something else across a gallery: dry lines, taut as wire, that hum when the air moves. A porter brushes one, and every line in the gallery tightens round him at once.",
		choices = {
			{ label = "Cut him out, and deal with her when she comes down", clash = T.monster(1, 1.1, "A broodmother coming down her own lines"),
				win = teach("spiders_line", { strength = 1, charisma = 1, log = "She came down fast and you were ready, and the porter was out before the lines had finished singing. Afterwards you went back and plucked one. It isn't sticky at all. It's tension, all of it. You can lay mana the same way now, and whatever walks in stays." }),
				lose = { vitality = T.hurt(1, 0.9), sanity = -2, cause = "Killed in a spider nest", log = "The lines took you as well. The rest of the party burned the gallery clear and pulled you both out. You spent a week picking dry thread off your kit, and some of that time thinking." } },
			learnClash("spiders_line", "Study the lines before anybody else touches one", "Intelligence, against a web built by something patient.", chk("intelligence", 2, 4, 3, "A web built by something patient"),
				teach("spiders_line", { intelligence = 2, log = "You held everyone still and traced it by torchlight: one line touched pulls the rest. You freed the porter by cutting a single thread at the anchor. The broodmother never came down. You drew the whole web in your notebook that night." }),
				{ sanity = -1, log = "You traced it for ten minutes and cut the wrong anchor. The porter was fine, in the end, though you wouldn't call him pleased. The broodmother got away up a shaft." }),
			{ label = "Burn the whole gallery from the doorway", result = { money = { 1, 2 }, log = "The party's Mage cleared it from the door in one go and the porter dropped out of it unharmed and furious. Quick, and safe. The lines sang as they went." } },
		},
	},
	{
		id = "tq_beast_harpy", title = "The Ledge", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 18, form = T.from(2), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("harpys_dive") },
		text = "A Gate above a reservoir opens onto cliffs, and the cliffs belong to harpies. Most of them wheel and screech. A few, older, with grey in their wings, do something else: they go straight up until they're a dot, fold, and come down on one spot with all their weight. One of those has just taken your party's shield clean off the ledge.",
		choices = {
			{ label = "Meet the next one coming down", clash = T.monster(2, 1, "A grey-winged harpy in a dive"),
				win = teach("harpys_dive", { agility = 1, strength = 1, money = { 2, 5 }, log = "You stepped aside at the last half-second and it hit the ledge where you'd been, hard enough to crack it. Before it could rise you'd seen the whole of the trick: it doesn't fall, it throws itself. Up, then down, with everything. Yours cracks pavement." }),
				lose = { vitality = T.hurt(2, 0.8), sanity = -1, cause = "Killed by harpies on a cliff raid", log = "It was faster coming down than anything has a right to be. You kept your footing on the ledge, barely. The party got the shield back. Nobody volunteered to go and get the harpy." } },
			learnClash("harpys_dive", "Get under an overhang and time the dives", "Agility, against the long second before one lands.", chk("agility", 2, 5, 3, "The long second before one lands"),
				teach("harpys_dive", { agility = 2, log = "From under the overhang you counted: four wingbeats up, a fold, two seconds down. On the fifth dive you jumped as it folded, and came down beside it, and for an instant you were doing exactly what it did. It looked more surprised than you were." }),
				{ vitality = -2, log = "You timed it well and jumped badly, and learned how hard a ledge is. The Ranger dealt with the harpy. You've got the count in your head, at least." }),
			{ label = "Have the Ranger deal with them from cover", result = { money = { 2, 4 }, log = "Six arrows, six harpies, no heroics. Your Ranger doesn't understand why you kept looking up." } },
		},
	},
	{
		id = "tq_beast_golem", title = "Forty Blows", weight = 5, cooldown = 6,
		when = { minAge = 18, form = T.from(2), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("golems_patience") },
		text = "A crystal golem in a mine dungeon, and it won't fight. Your party has been hitting it for five minutes. It stands in the middle of the gallery, taking everything, and it has not once moved. The party's leader is counting blows aloud, mostly for something to do. She's reached thirty-six.",
		choices = {
			learnClash("golems_patience", "Stop hitting it, and watch what it's waiting for", "Intelligence, against something that has all day.", chk("intelligence", 2, 5, 3, "Something that has all day"),
				teach("golems_patience", { intelligence = 1, vitality = 3, log = "At forty, it moved: one step, one swing, at the exact moment the party's rhythm had gone slack. You'd seen it coming because you'd stopped hitting and started counting. It lets you spend yourself. You can stand like that now, and wait for the fortieth blow." }),
				{ vitality = -3, log = "At forty, it moved, and you were the one who'd stepped closest to look. The party took it apart after that. You'd seen that it was waiting. You hadn't seen what for." }),
			learn("golems_patience", "Stand in front of it, the way it stands, and take a turn", nil, { vitality = 4, willpower = 1, log = "You planted your feet where it could reach you and did nothing. It did nothing. For two full minutes the two of you stood there, and you understood it: it isn't strong, it's still. When it finally swung you were more settled than it was." }),
			{ label = "Keep hitting it; it has to break sometime", result = { strength = 1, money = { 2, 4 }, log = "It broke at sixty-one. The leader lost count twice. The crystal was good. Your arms weren't, for a few days." } },
		},
	},
	{
		id = "tq_beast_mantis", title = "The Arm That Wasn't There", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 18, form = T.from(3), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("mantis_draw") },
		text = "In the long grass of a C-rank Gate there are blade mantises taller than a van, and they are fast, and that's all right: fast can be watched. One of them is something else. Its arm is in one place. Then it's in another. There is no swing between. Your Tanker's shield has a clean line through its top third, and he hasn't worked out yet when it happened.",
		choices = {
			{ label = "Stand in front of it and try to see the cut", clash = T.monster(3, 1, "A blade mantis that doesn't swing"),
				win = teach("mantis_draw", { agility = 2, money = { 4, 10 }, log = "You saw it on the fourth cut, because you'd stopped watching the arm and watched the shoulder. There's no swing because it doesn't wind up: the blade leaves from wherever it is. You tried it that night with a practice sword. The sword was in one place. Then it was in another." }),
				lose = { vitality = T.hurt(3, 0.8), sanity = -2, cause = "Killed by a blade mantis", log = "You didn't see it. Nobody sees it. Your armour did its job, mostly, and the party did the rest. You'll know to watch the shoulder, if there's a next time." } },
			learnClash("mantis_draw", "Look at what it did to the shield, afterwards", "Intelligence, against a single clean line.", chk("intelligence", 2, 6, 3, "A single clean line"),
				teach("mantis_draw", { intelligence = 2, log = "The line through the shield was flat. No arc. A swing leaves a curve, and this was as straight as a ruled margin. So the blade never travelled, it was only sent. It took you a month with a practice sword to send one. You kept the piece of shield." }),
				{ log = "A clean cut through a shield. You turned it over for an evening and it told you nothing but that the thing was sharp. The Tanker would like his shield back." }),
			{ label = "Have the Mage burn the grass, and the mantises with it", result = { money = { 3, 8 }, log = "Fire isn't interested in how fast anything is. The raid was cleared from the edge of the field. The Tanker has ordered a new shield." } },
		},
	},
	{
		id = "tq_beast_naga", title = "The Flooded Hall", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 18, form = T.from(3), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("nagas_coil") },
		text = "The boss room of a flooded Gate is a hall waist-deep in water, and the thing that rules it is a sea-serpent with a woman's shoulders and a crown of shell. She never comes at your party. She swims round it, in slow rings, and the water turns with her, and whatever steps out of line is simply cut, by nothing you can see.",
		choices = {
			{ label = "Step into the ring and fight her in it", clash = T.monster(3, 1.1, "A sea-serpent in her own water"),
				win = teach("nagas_coil", { agility = 1, willpower = 1, money = { 5, 12 }, log = "Inside her ring the water was the weapon: a current with an edge on it. You turned with it, and not against it, and after a while it was turning with you. She seemed almost pleased, at the end. You've kept the circles. They work on dry land, if you bring the water." }),
				lose = { vitality = T.hurt(3, 0.8), sanity = -2, cause = "Killed in a flooded Gate", log = "The ring closed on you like a hand. Your party dragged you out by the collar and finished her from the steps. You came away with a thing you'd felt and couldn't do." } },
			learnClash("nagas_coil", "Stand on the steps and watch the water, not her", "Intelligence, against a current with an edge on it.", chk("intelligence", 2, 6, 3, "A current with an edge on it"),
				teach("nagas_coil", { intelligence = 2, log = "It's the water. She only steers. You threw a glove in and watched it go round, twice, and come apart on the third ring. That night you filled the bath and made a small one, with a finger, and it took the plug out of the plughole very neatly." }),
				{ sanity = -1, log = "You watched the water until you were dizzy and understood only that it was going round. Your party finished the raid without you, and without comment." }),
			{ label = "Have the party stay on the steps and use arrows", result = { money = { 4, 9 }, log = "It took an hour and most of the Ranger's quiver. Nobody got wet. The water kept turning for a little while after she'd stopped." } },
		},
	},
	{
		id = "tq_beast_basilisk", title = "The Moment Before", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 20, form = T.from(4), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("basilisks_stare") },
		text = "Everybody knows about a basilisk's eyes, and so everybody fights one looking at the floor. Your raid is doing it now, in a B-rank den full of very lifelike statues. But you were a fraction slow to look away, and you saw it, and you aren't stone. You're only slow. Heavy. For three seconds your sword weighed what a car weighs. The stone comes after. There's a moment before it.",
		choices = {
			{ label = "Look again, on purpose, for exactly one second", clash = chk("willpower", 3, 7, 3, "A basilisk's eyes"),
				win = teach("basilisks_stare", { willpower = 3, log = "One second. You felt it land on you, the weight and the slowness, and you felt how it was made, the way you feel the shape of a key in a lock. Then you looked at the floor. That night you gave the moment-before to a houseplant. It didn't turn to stone. It did stop growing for a week." }),
				lose = { vitality = -8, sanity = -3, cause = "Turned to stone in a basilisk's den", log = "One second was half a second too many. The party's Healer got you back before it set. Your left hand was grey to the wrist for a month, and it still aches in the cold." } },
			learnClash("basilisks_stare", "Study what it did to you, afterwards", "Intelligence, against three seconds you won't forget.", chk("intelligence", 3, 6, 3, "Three seconds you won't forget"),
				teach("basilisks_stare", { intelligence = 2, willpower = 1, log = "You wrote down everything you'd felt in those three seconds, in order, and then worked backwards to what would do that. It's not the eyes. It's attention, with weight in it. You've learned to look at something that way. Things you look at that way don't move well." }),
				{ sanity = -1, log = "You wrote down what you'd felt and it read like a bad dream, which is no use to anyone. The den was cleared. The statues have been taken somewhere to be looked after." }),
			{ label = "Keep your eyes on the floor like everyone else", result = { money = { 6, 14 }, log = "The raid went by the book: mirrors, eyes down, the Mage's flare. It works. There's a reason it's the book." } },
		},
	},
	{
		id = "tq_beast_drake", title = "Low and Wide", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 20, form = T.from(4), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("drakes_breath") },
		text = "Dragon-kin breathe upward, in a column, for show: every Hunter knows to go in low. The marsh drake in this B-rank Gate hasn't read the same manual. It lays its jaw along the mud and breathes flat, a hand's height off the ground and as wide as the clearing, and the reeds for forty metres are standing ash. It isn't fire in its lungs. You can feel that from here. It's mana, shaped.",
		choices = {
			{ label = "Get close enough to see how it shapes it", clash = T.monster(4, 1, "A marsh drake with its jaw on the mud"),
				win = teach("drakes_breath", { intelligence = 1, strength = 1, money = { 8, 20 }, log = "You went in over the top of the breath, which nobody does, and from a metre away you saw its throat: it doesn't blow, it pours, and lets the ground spread it. You've a scorched boot and a new way to throw fire. Yours goes low and wide, and it clears a street." }),
				lose = { vitality = T.hurt(4, 0.8), sanity = -2, cause = "Killed by a marsh drake", log = "You went in over the breath, and it lifted its head. Your Healer has opinions about how close you got. So do your eyebrows." } },
			learnClash("drakes_breath", "Read it from the ash afterwards", "Intelligence, against forty metres of burnt reeds.", chk("intelligence", 3, 6, 3, "Forty metres of burnt reeds"),
				teach("drakes_breath", { intelligence = 2, log = "The ash told it: an even burn, edge to edge, no hot centre. So it isn't thrown from a point, it's laid down like a carpet. You practised with a watering can before you tried it with mana. The neighbours think you've taken up gardening." }),
				{ log = "Ash is ash. You walked the burn twice and learned that reeds burn. The drake had been dealt with by then, from a sensible distance." }),
			{ label = "Stay back and let the Mage out-range it", result = { money = { 6, 16 }, log = "The Mage's reach is longer than the drake's. It was over in ten minutes, from the far side of the marsh. You still don't know how it did that." } },
		},
	},
	{
		id = "tq_beast_lycan", title = "The White One", weight = 5, cooldown = 6, tags = { "danger" },
		when = { minAge = 21, form = T.from(5), flags = { "licensed", "hw_was_raid" }, noTrait = T.id("lycans_second_wind") },
		text = "The boss of an A-rank Gate in the snow is a white lycan, and your raid has it beaten. It's on one knee. Its breath is coming in rags. Every Hunter in the party knows what a finished thing looks like, and starts to close. And it stands up, and it is faster than it was at the start, and stronger, and for the next minute an A-rank raid party is fighting for its life against something that should be over.",
		choices = {
			{ label = "Go at it in that last minute, when it's at its worst", clash = T.monster(5, 1.1, "A white lycan in its last minute"),
				win = teach("lycans_second_wind", { strength = 2, willpower = 2, money = { 30, 70 }, log = "You were nose to nose with it in the minute that should have been its weakest. You saw what it did: it stopped saving anything. Whatever it had been keeping back for afterwards, it spent. You know how to do that now. You try to remember that there has to be an afterwards." }),
				lose = { vitality = T.hurt(5, 0.7), sanity = -3, cause = "Killed by the white lycan", log = "It went through the party's front line as if it weren't there, and you were in the front line. The Healers earned their share that day. It was beaten, in the end, by people who kept their distance." } },
			learnClash("lycans_second_wind", "Hold the line and watch it, to the end", "Willpower, against the longest minute of the raid.", chk("willpower", 3, 8, 4, "The longest minute of the raid"),
				teach("lycans_second_wind", { willpower = 3, log = "You held, and you watched. It wasn't rage. It was arithmetic: nothing left to save for. At the very end it looked straight at you, and you had the absurd thought that it knew it was being studied, and didn't mind." }),
				{ sanity = -3, vitality = -5, log = "You held for most of it. Not all. What you saw in the part you saw, you can't quite put together. You dream about snow." }),
			{ label = "Fall back and let it burn itself out", result = { money = { 20, 50 }, log = "The raid leader called everybody back thirty metres, and the white lycan spent its last minute on empty snow. Sensible. It looked, you thought, disappointed." } },
		},
	},
})

return cards
