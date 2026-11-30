--[[
	TECHNIQUES: THE AGE YOU AWAKENED AT (ORIGINAL GAME CONTENT). Awakening Arts
	(Games/BitLeveling/Techniques.luau, group tq_age): nobody chooses the age it happens at, and
	what it leaves in you depends on it.

	The year after a Hunter is licensed, one card comes by itself (always, once), by the age they
	are then, and sets tq_woke and one of four marks:
	    tq_woke_child   12 to 16   the Association's youth programme: a gym, crash mats, games
	                               (never a Gate, never a fight)       Playground Step, and grown
	                                                                   up, Second Nature
	    tq_woke_youth   17 to 23   an academy cohort                   Cohort Drill, and at the
	                                                                   last exam, Graduation Piece
	    tq_woke_prime   24 to 34   a working life already behind you   Shift Worker's Pace, and
	                                                                   later, Trade Hands
	    tq_woke_late    35 and up  the device ran three times          Late Bloom, and later,
	                                                                   Unhurried
	  and for the very few who awaken twice (the engine's `reawakened`): Second Dawn.
	Each mark's arts can only ever be learned by a life with that mark: four lives, four sets.

	A choice that passes a technique by leaves a way back to it (a Saturday at the old gym, night
	classes, an evening with the intake officer), so a life can still collect its own set.
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash, nxt = T.chk, T.teach, T.learn, T.learnClash, T.next
local WOKE = { "awakened", "licensed" }

return T.cards({
	-- ── as a child: the youth programme (no Gates, no fights, nobody hurt) ──
	{
		id = "tq_wake_child", title = "The Youth Programme", always = true, once = true, weight = 1,
		when = { minAge = 12, maxAge = 16, flags = WOKE, notFlags = { "tq_woke" } },
		text = "Children who awaken aren't sent anywhere near a Gate. The Association's youth programme meets in a school gym on Saturday mornings: crash mats, plastic cones, a retired teacher with a clipboard, and eleven other children who can do things nobody's parents know how to talk about. Nobody says 'training'. The games have names like Tag and Statues.",
		choices = {
			{ label = "Play Tag like you mean it", hint = "Learn Playground Step.", result = teach("playground_step", { agility = 1, sanity = 2, setFlags = { "tq_woke", "tq_woke_child" }, log = "You were It for nine seconds. Then you worked out that the floor would let you go faster if you asked it to, and nobody caught you again all morning. The teacher wrote something on her clipboard and tried not to smile." }) },
			{ label = "Play Statues, and don't move for anything", result = { willpower = 2, sanity = 1, setFlags = { "tq_woke", "tq_woke_child" }, log = "You stood still for eleven minutes while a boy who could throw sparks tried to make you laugh. You won. The prize was a sticker. You still have it." } },
			{ label = "Sit on the bench and watch the others", result = { intelligence = 1, sanity = 1, setFlags = { "tq_woke", "tq_woke_child" }, log = "You watched the whole morning from the bench. The teacher sat down beside you at the end and said that watching counted, and that the gym was open every Saturday, for as long as you liked." } },
		},
	},
	{
		id = "tq_child_again", title = "Saturday Mornings", weight = 6, cooldown = 3,
		when = { minAge = 12, flags = { "licensed", "tq_woke_child" }, noTrait = T.id("playground_step") },
		text = "The youth programme keeps its Saturdays open for old members, even the grown ones. The gym smells the same. The cones are the same cones. A new set of children is playing Tag with the kind of joy that leaves scuff marks on the ceiling, and the teacher, older now, holds out a spare bib.",
		choices = {
			learn("playground_step", "Put on the bib", nil, { agility = 1, sanity = 2, log = "A seven-year-old caught you twice before you remembered how it went: you don't push the floor, you ask it. After that nobody caught you. You stayed to stack the mats." }),
			{ label = "Help her run the session", result = { charisma = 2, log = "You held the stopwatch and refereed a dispute about whether flying counts as running. It does not. The teacher said you'd have made a good one of these, and meant it." } },
		},
	},
	{
		id = "tq_child_nature", title = "Second Nature", always = true, once = true, weight = 1,
		when = { minAge = 20, flags = { "licensed", "tq_woke_child" }, noTrait = T.id("second_nature") },
		text = "A new Hunter on your team asks how you 'switch it on' so fast, and you realise you don't know what she means. You've never switched it on. It has been on since you were a child, the way hearing is on. You have had mana for longer than you haven't.",
		choices = {
			{ label = "Try to put it into words for her", clash = chk("intelligence", 2, 4, 3, "Explaining something you've never had to think about"),
				win = teach("second_nature", { intelligence = 1, charisma = 1, log = "'Stop reaching for it,' you said at last. 'It isn't over there. You're standing in it.' She went quiet, and then her hands lit. Saying it aloud changed it for you too: you'd never known it was something you did." }),
				lose = teach("second_nature", { sanity = 1, log = "You couldn't explain it. You talked for ten minutes and she nodded politely through all of them. But trying to find the words made you look at it properly for the first time, and that was enough for you, if not for her." }) },
			{ label = "Show her instead", result = teach("second_nature", { charisma = 1, log = "You didn't say anything. You picked up a practice blade and let her watch your hands. 'Oh,' she said, after a while. 'You don't start. You just don't stop.' You hadn't known that either, until she said it." }) },
			{ label = "Shrug, and think about it all night", result = teach("second_nature", { sanity = 1, log = "You shrugged. Then you lay awake and thought about a school gym on a Saturday morning, and a game of Tag, and how long ago that was. By morning you understood something about yourself you'd never needed to." }) },
		},
	},

	-- ── young: an academy cohort ──
	{
		id = "tq_wake_youth", title = "The Cohort", always = true, once = true, weight = 1,
		when = { minAge = 17, maxAge = 23, flags = WOKE, notFlags = { "tq_woke" } },
		text = "The Association's academy takes new Hunters your age in cohorts of forty: a term of dormitory bunks, runs at six in the morning, and the same three-blow drill until the instructors stop wincing. It isn't compulsory. You could do the term, or sign the waiver and go straight to work, the way half of them do.",
		choices = {
			{ label = "Do the term", hint = "Learn Cohort Drill.", result = teach("cohort_drill", { strength = 1, vitality = 2, setFlags = { "tq_woke", "tq_woke_youth", "tq_cohort" }, schedule = nxt("tq_youth_exam", 2), log = "Three blows, ten thousand times, in a line of forty people all doing the same three blows. By the end of term you could do it asleep, and one night, according to the bunk below, you did." }) },
			{ label = "Sign the waiver and learn on the job", result = { money = 2, intelligence = 1, setFlags = { "tq_woke", "tq_woke_youth" }, log = "You signed. Your first real raid taught you four things the academy takes a month over, and missed out one it teaches on the first day. You found out which one later." } },
			{ label = "Do the term, and get to know all thirty-nine of them", clash = chk("charisma", 2, 4, 3, "Forty strangers in one dormitory"),
				win = teach("cohort_drill", { charisma = 2, setFlags = { "tq_woke", "tq_woke_youth", "tq_cohort" }, schedule = nxt("tq_youth_exam", 2), log = "You learned the drill, and thirty-nine names, and who snored. For years afterwards there has been somebody from your cohort in nearly every raid party you've joined, and they've always saved you a place." }),
				lose = teach("cohort_drill", { sanity = -1, setFlags = { "tq_woke", "tq_woke_youth", "tq_cohort" }, schedule = nxt("tq_youth_exam", 2), log = "You learned the drill. The names went less well: forty tired people in one dormitory don't all want a friend. You kept the drill. You kept two of the names." }) },
		},
	},
	{
		id = "tq_youth_exam", title = "The Last Exam", weight = 0, once = true,
		when = { minAge = 18, flags = { "licensed", "tq_cohort" }, noTrait = T.id("graduation_piece") },
		text = "Two years after your term, the academy calls its cohorts back for the last exam. It has one question: show us something we didn't teach you. Forty graduates, a sand pit, and three instructors with their arms folded.",
		choices = {
			learnClash("graduation_piece", "Show them the thing you've been working on at night", "Intelligence, against three instructors who have seen everything.", chk("intelligence", 2, 5, 3, "Three instructors with folded arms"),
				teach("graduation_piece", { intelligence = 1, charisma = 1, log = "It went off cleanly, a ring of mana outward across the sand, and the youngest instructor unfolded her arms. 'Where did you get that?' 'I made it.' She wrote it down in the cohort book, under your name, where it will stay." }),
				teach("graduation_piece", { sanity = -1, log = "It went off lopsided and knocked a clipboard out of an instructor's hand. They passed you anyway. 'It needs work,' said the oldest, 'which is the point of having one.' You've been working on it ever since." })),
			{ label = "Show them the drill, done perfectly", hint = "A new move takes more mana than an E-rank has to spare.", requires = { form = T.below(2) },
				result = { strength = 1, willpower = 2, log = "You can't build a new move on an E-rank's mana, and you didn't pretend to. You did the three-blow drill, once, and it was flawless. The oldest instructor nodded slowly. 'That,' he told the rest of them, 'is what it's supposed to look like.'" } },
			{ label = "Skip it: you have a raid that day", result = { money = { 1, 3 }, log = "You raided. The cohort book has a blank under your name. One of the instructors sent a message afterwards: 'There's always next year.' There isn't, but it was kind." } },
		},
	},
	{
		id = "tq_cohort_again", title = "Night Classes", weight = 6, cooldown = 3,
		when = { minAge = 18, flags = { "licensed", "tq_woke_youth" }, noTrait = T.id("cohort_drill") },
		text = "The academy runs an evening class for the ones who signed the waiver: a cold hall, a row of padded posts, and an instructor who has clearly lost an argument about who has to teach it. 'Three blows,' he says to the room. 'You all think you know them. None of you know them.'",
		choices = {
			learn("cohort_drill", "Do the three blows until he stops wincing", nil, { strength = 1, log = "It took six weeks of Tuesdays. On the last one he walked down the row, stopped behind you, and didn't wince. He didn't say anything either. From him, you gathered, that was praise." }),
			{ label = "Decide you've managed fine without", result = { log = "You went home. You have managed fine without. You do sometimes notice, in a raid, the way the cohort Hunters all move alike, and wonder." } },
		},
	},

	-- ── a working adult: a life already behind you ──
	{
		id = "tq_wake_prime", title = "A Second Career", always = true, once = true, weight = 1,
		when = { minAge = 24, maxAge = 34, flags = WOKE, notFlags = { "tq_woke" } },
		text = "You had a job, a routine and a favourite seat on the bus when it happened. The Association's intake officer has seen a hundred like you: people who awaken in the middle of a life. 'The young ones have reflexes,' she says, stamping your form. 'You've got something better. You already know how to turn up tired and do the work.'",
		choices = {
			{ label = "Train the way you used to work: long shifts, steady", hint = "Learn Shift Worker's Pace.", result = teach("shift_workers_pace", { vitality = 3, willpower = 1, setFlags = { "tq_woke", "tq_woke_prime" }, schedule = nxt("tq_prime_hands", 3), log = "You didn't try to be fast. You tried to still be going at hour ten, the way you always had. Somewhere in the third month your mana learned the same trick: it stopped spiking and started lasting." }) },
			{ label = "Try to keep up with the twenty-year-olds", clash = chk("vitality", 2, 5, 3, "A training hall full of twenty-year-olds"),
				win = teach("shift_workers_pace", { agility = 1, vitality = 2, setFlags = { "tq_woke", "tq_woke_prime" }, schedule = nxt("tq_prime_hands", 3), log = "You kept up. Not by matching them: by still being there when they'd burned out. By the end of the month three of them were copying how you paced yourself, and calling it a technique." }),
				lose = { vitality = -3, setFlags = { "tq_woke", "tq_woke_prime" }, schedule = nxt("tq_prime_hands", 3), log = "You pulled something in the first week and spent the second on a bench with an ice pack, watching them. The intake officer brought you a coffee. 'Told you,' she said. 'Different race.'" } },
			{ label = "Keep your day job for now", result = { money = 3, setFlags = { "tq_woke", "tq_woke_prime" }, schedule = nxt("tq_prime_hands", 3), log = "You went back to work on Monday with a Hunter's licence in your wallet and told nobody. It lasted four months. It's a good story now." } },
		},
	},
	{
		id = "tq_prime_hands", title = "Trade Hands", weight = 0, once = true,
		when = { minAge = 26, flags = { "licensed", "tq_woke_prime" }, noTrait = T.id("trade_hands") },
		text = "Three years in, you catch yourself doing it in the middle of a raid: bracing a cracked pillar the way you'd have shored a wall, rigging a line the way you'd have run a cable. Your old trade never left your hands. Lately there has been mana in them when it happens.",
		choices = {
			learn("trade_hands", "Lean into it", nil, { intelligence = 1, strength = 1, log = "You stopped being embarrassed about it. The next time something came down a tunnel at your team you built a snare across it, out of mana, in about the time it takes to tie a boot. Your Tanker asked where you'd trained. 'Night shifts,' you said." }),
			{ label = "Do it by hand, the old way", hint = "A snare of mana is more than an E-rank's mana will hold.", requires = { form = T.below(2) },
				result = { intelligence = 1, strength = 1, money = 2, log = "E-rank mana won't hold a shape like that, so you did it with rope, wedges and a car jack, the way you always had. It held. The collection crews started asking for you by name." } },
			{ label = "Leave the old job where it belongs", result = { sanity = 1, log = "That was another life. You let your hands forget. Mostly they have." } },
		},
	},
	{
		id = "tq_prime_again", title = "The Intake Officer", weight = 6, cooldown = 3,
		when = { minAge = 24, flags = { "licensed", "tq_woke_prime" }, noTrait = T.id("shift_workers_pace") },
		text = "You run into the intake officer who stamped your first form, in the queue at the branch canteen. She remembers you; she remembers everyone. 'You're one of my middle-of-a-life ones,' she says. 'You're pacing yourself like a twenty-year-old. Sit down. I'll tell you what the ones who last do.'",
		choices = {
			learn("shift_workers_pace", "Sit down and listen", nil, { vitality = 3, log = "It wasn't complicated. Eat before you're hungry, rest before you're tired, and never spend in the first hour what you'll want in the eighth. You'd known all of it once, in another job. Your mana took to it at once." }),
			{ label = "Say you're in a hurry", result = { log = "'Exactly,' she said, and let you go. You thought about that 'exactly' for the rest of the day." } },
		},
	},

	-- ── late: the device ran three times ──
	{
		id = "tq_wake_late", title = "Late to It", always = true, once = true, weight = 1,
		when = { minAge = 35, flags = WOKE, notFlags = { "tq_woke" } },
		text = "Most people who awaken at your age assume the device is broken. The technician ran it three times. In the waiting room afterwards a girl of nineteen with a brand-new licence looked at you with open pity. A year on, you have a mortgage, a bad back, and mana, and you still aren't used to the third.",
		choices = {
			{ label = "Let it out once, all the way, to see", hint = "Learn Late Bloom.", result = teach("late_bloom", { sanity = 2, setFlags = { "tq_woke", "tq_woke_late" }, schedule = nxt("tq_late_unhurried", 3), log = "You went out to an empty lot at night and let go of it, the way it had first come: all at once. A wave of it rolled across the gravel and flattened the weeds. You stood there laughing like a much younger person." }) },
			{ label = "Ask what people your age are good at", clash = chk("intelligence", 2, 4, 3, "A technician with a queue"),
				win = teach("late_bloom", { intelligence = 2, setFlags = { "tq_woke", "tq_woke_late" }, schedule = nxt("tq_late_unhurried", 3), log = "'Not dying,' said the technician, and then, because you'd asked properly, she pulled the numbers. Late awakeners spend less and waste less. She showed you the one thing they all seem to find by themselves, and saved you finding it." }),
				lose = { sanity = -1, setFlags = { "tq_woke", "tq_woke_late" }, schedule = nxt("tq_late_unhurried", 3), log = "'Paperwork,' said the technician, and called the next number. You went home and looked at your hands for a while." } },
			{ label = "Go home and think about it", result = { sanity = 1, setFlags = { "tq_woke", "tq_woke_late" }, schedule = nxt("tq_late_unhurried", 3), log = "You thought about it for most of a year, which is how you've always decided things. It has usually worked." } },
		},
	},
	{
		id = "tq_late_unhurried", title = "Unhurried", weight = 0, once = true,
		when = { minAge = 37, flags = { "licensed", "tq_woke_late" }, noTrait = T.id("unhurried") },
		text = "A raid goes wrong in the ordinary way: a second pack where the map said there'd be none. The young Hunters around you are all moving at once, in six directions. You notice that you aren't. You had a whole life before this. You have been late for trains, sat through bad news and waited in hospital corridors. Nothing behind a Gate has yet managed to rush you.",
		choices = {
			learn("unhurried", "Stand where you are and let it come", nil, { willpower = 2, sanity = 2, log = "You planted your feet and let the first of them hit you, and it was like a wave hitting a harbour wall. The young ones formed up behind you without being told. Afterwards one of them asked how you'd stayed so calm. You said you'd raised teenagers." }),
			{ label = "Talk the young ones back into a line", hint = "Standing through it takes more mana than your rank has.", requires = { form = T.below(3) },
				result = { charisma = 2, willpower = 1, log = "Your rank won't stand through a blow like that, so you did the other thing your age is good for: you used the voice. 'You. Left. You. With her.' They lined up. Nobody argued. Nobody ever argues with that voice." } },
			{ label = "Move with the rest of them", result = { agility = 1, log = "You ran when they ran. It worked out. You did notice that you were the only one who wasn't frightened, only busy." } },
		},
	},
	{
		id = "tq_late_again", title = "An Empty Lot at Night", weight = 6, cooldown = 3,
		when = { minAge = 35, flags = { "licensed", "tq_woke_late" }, noTrait = T.id("late_bloom") },
		text = "You've used your mana carefully ever since it came, the way you'd use anything expensive. But you remember the first night, before you knew what it was: the whole of it arriving at once, like a held breath let go. There's an empty lot behind the bus depot, and nobody about.",
		choices = {
			learn("late_bloom", "Let it out, once, all the way", nil, { sanity = 2, log = "A wave of it rolled across the gravel and laid the weeds flat. You stood in the dark grinning. Then you went home and didn't tell anyone, and slept better than you had in a year." }),
			{ label = "Go home; you have work tomorrow", result = { log = "You went home. The lot will be there. You do keep walking past it." } },
		},
	},

	-- ── twice: the very few ──
	{
		id = "tq_second_dawn", title = "What the Second One Left", always = true, once = true, weight = 1,
		when = { minAge = 18, form = T.from(2), flags = { "reawakened" }, noTrait = T.id("second_dawn") },
		text = "A second awakening is so rare that most of the people who study them have never met one. A year after yours, the fever is long gone, but something stayed behind: a warmth under the breastbone that wasn't there the first time. When you pay attention to it, it brightens.",
		choices = {
			{ label = "Pay attention to it", result = teach("second_dawn", { sanity = 2, willpower = 1, log = "You sat with it for a whole evening, and when you stopped holding it in, light went out of you in a ring, and the cut on your hand from that morning closed. You sat very still for a while afterwards." }) },
			{ label = "Let the Association's researchers look", result = teach("second_dawn", { intelligence = 2, money = { 2, 6 }, log = "They put you in a room with eleven instruments and asked you to do nothing. Then they asked you to do something. Four of the instruments stopped working. They paid you for your time and asked, very politely, if you would come back." }) },
			{ label = "Tell nobody, and find out what it does by yourself", result = teach("second_dawn", { luck = 1, log = "You found out by accident, in a bad moment of a bad raid: light, outward, and everyone near you standing straighter. Your team has agreed not to mention it. They do look at you differently." }) },
		},
	},
})
