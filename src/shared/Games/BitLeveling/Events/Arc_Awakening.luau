--[[
	ARCS OF THE AWAKENING YEARS (ORIGINAL GAME CONTENT; act 2, ages 12 to 21). A life is dealt one
	that fits who it is by then (Story.luau):
		THE OTHER ONE           Maru, one mark ahead of you for ten years       any world    arc_rival_*
		LETTERS TO SOL          a friend six hours away, and a stamp book        any world    arc_letters_*
		THE ONE WHO WOKE        your cousin Nari lights the stone; you didn't    never awakened, Gates
		THE CLOSED GATE         Mr Eom went back in for 'one more'              Gates        arc_lost_*
		THE LAST RAID           old Bae, a dented shield, Gate number 300         a Hunter     arc_mentor_*
	Everyone in these is an original, made for this game. Built with Events/Arc_Kit.luau.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))
local chk = A.check

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── THE OTHER ONE ───────────────────────────────────────────────────────────
add(A.arc({
	id = "rival", name = "The Other One", act = 2, era = "any", open = { 12, 15 },
	tokens = {
		rivalRace = { { "@won", "kept running and won" }, { "@stopped", "stopped and pulled Maru up" }, "ran your race" },
		rivalNote = { { "@won", "'Kept running. Good. So would I.'" }, { "@stopped", "'Stopped for me. I still don't know why.'" }, "'Watch this one.'" },
	},
	endings = {
		arms = { "Maru and {first} raced 400 metres once a year for the rest of their lives. Nobody else was allowed to win.", fate = "fate_rival_arms" },
		respect = { "Maru and {first} nodded to each other across rooms for forty years. Each knew the other's scores by heart." },
		enemy = { "Maru never spoke to {first} again. Each kept the other's scores anyway.", fate = "fate_rival_enemy" },
	},
	beats = {
		{ key = "1", title = "The Other One", art = "school",
			text = "You got 95. The best mark you've ever had. Maru, one desk over, got 96, and slides the paper across so you can see it properly. Again.",
			choices = {
				{ "'Next time, it's mine.'", { intelligence = 1, willpower = 1, setFlags = { "@chase" }, next = { "2", 1 }, log = "Maru wrote 'next time' on a scrap of paper and pinned it inside the desk lid. You saw it there all year." } },
				{ "Laugh, and shake Maru's hand", { charisma = 1, sanity = 2, setFlags = { "@laugh" }, next = { "2", 1 }, log = "Maru looked confused, then shook. 'You're supposed to be cross,' Maru said. 'I've been practising my face.'" } },
			} },
		{ key = "2", title = "The Last Bend", art = "school",
			text = "Sports day, the 400 metres. By the last bend there are two of you left: you, and of course Maru, one stride ahead. Then Maru's foot catches the line, and Maru goes down hard.",
			choices = {
				{ "Keep running. Win.", { agility = 1, setFlags = { "@won" }, next = { "3", 2 }, log = "First place. Your first win over Maru, ever. Maru limped in fourth and looked at you for a long moment, and nodded." } },
				{ "Stop. Pull Maru up.", { charisma = 1, sanity = 2, setFlags = { "@stopped" }, next = { "3", 2 }, log = "You both came last. Maru's knee was green for a week. 'Why did you do that?' Maru said. You didn't have a good answer." } },
			} },
		{ key = "3", title = "The Notebook", art = "school", when = { minAge = 14 },
			text = "Maru has left a notebook on the desk. One page has your name on it: every mark you've had since you were twelve, in neat columns. And under the 400 metres: {rivalNote}",
			choices = {
				{ "Put it back and say nothing", { intelligence = 1, setFlags = { "@quiet" }, next = { "4", 2 }, log = "You started a page of your own that night. Maru's marks, in neat columns. It turned out you knew them all." } },
				{ "Correct two of the marks", { charisma = 1, setFlags = { "@wrote" }, next = { "4", 2 }, log = "You fixed a 91 that should have been a 93, in red. The next day there was a tick beside it, and 'thanks'." } },
			} },
		{ key = "4", title = "One Place", art = "office", when = { minAge = 16 },
			text = "One place on the city's training scheme, and two names on the shortlist. The woman behind the desk taps Maru's file. 'You know this one. If it weren't you, should it be them?'",
			choices = {
				{ "'Yes. Maru's better than Maru knows.'", { charisma = 1, setFlags = { "@vouched" }, next = { "5", 4 }, log = "Maru got the place. Then the scheme found money for a second. Maru never said who'd asked them to." } },
				{ "'I'm the one you want.'", clash = chk("charisma", 2, 4, 3, "A woman with two files"),
					win = { intelligence = 1, money = 1, setFlags = { "@self" }, next = { "5", 4 }, log = "You got the place. Maru shook your hand in the corridor with a face you couldn't read." },
					lose = { setFlags = { "@self" }, next = { "5", 4 }, log = "Maru got the place. You'd said nothing kind, and it had been in the room with you the whole time." } },
			} },
		{ key = "5", title = "Somebody Else's Mistake", art = "office", when = { minAge = 20 },
			text = "Maru's in trouble. A costly mistake at Maru's work has Maru's name on it, and you happen to know whose mistake it was. Saying so will cost you a friend there, and maybe more.",
			choices = {
				{ "Speak up for Maru", { charisma = -1, willpower = 2, setFlags = { "@stood" }, next = { "6a", 2 }, log = "It cost you a friend and a good reference. Maru found out it was you from a third person, a month late." } },
				{ "Stay out of it", { money = 1, setFlags = { "@away" }, next = { "6b", 3 }, log = "Maru lost the job. You kept your friend. You were surprised how little you enjoyed it." } },
			} },
		{ key = "6a", title = "400 Metres", art = "school", when = { minAge = 22 },
			text = "Maru is on your doorstep with two pairs of running shoes. 'Sports day. You {rivalRace}. We never did find out who was faster.' The old school track is five minutes away. It's raining.",
			choices = {
				{ "Race, flat out", clash = chk("agility", 2, 5, 3, "Maru, in the rain"),
					win = { agility = 1, sanity = 5, ending = "arms", log = "You won by a shoe. Maru demanded a rematch before either of you could breathe. That was the first of forty." },
					lose = { sanity = 5, ending = "arms", log = "Maru won by a shoe, and was unbearable about it for a year. You have never trained so hard for anything." } },
				{ "'We both know. Come in, it's wet.'", { sanity = 4, ending = "respect", log = "Maru came in and dripped on the floor. You talked till two. Neither of you would say who 'we both know' meant." } },
			} },
		{ key = "6b", title = "Across the Room", art = "hall", when = { minAge = 23 },
			text = "The school's ten-year reunion. Maru is by the window with a paper cup. Maru sees you, and turns to look at the car park instead. Everyone here remembers you {rivalRace}.",
			choices = {
				{ "Cross the room", clash = chk("charisma", 2, 5, 3, "Ten years and one silence"),
					win = { sanity = 3, ending = "respect", log = "'You knew,' Maru said. 'Yes,' you said. It took an hour. At the end of it Maru handed you the paper cup to hold." },
					lose = { sanity = -3, ending = "enemy", log = "'You knew,' Maru said, 'and you kept your friend.' Maru put the cup down and left. You deserved the cup." } },
				{ "Look at the car park too", { sanity = -2, ending = "enemy", log = "You both studied the car park. It was a very ordinary car park. Neither of you ever crossed that room." } },
			} },
	},
}))

-- ── LETTERS TO SOL ──────────────────────────────────────────────────────────
add(A.arc({
	id = "letters", name = "Letters to Sol", act = 2, era = "any", open = { 12, 14 },
	tokens = {
		solNews = { { "@detail", "a whole page about the bus driver's new hat" }, { "@fib", "a school fire that never happened" }, "your news" },
		solGap = { { "@gap", "the one you never opened" }, { "@answered", "the one you answered four months late" }, "the one with the crab" },
	},
	endings = {
		kid = { "{first} wrote one letter a month to Sol's family for fifty years. Most were about nothing. All of them were kept.", fate = "fate_letters" },
		box = { "{first} and Sol read forty years of letters out loud on a harbour wall, and laughed at how young they'd been." },
		late = { "{first} and Sol lost years to one unopened letter, and were glad of the years they got back." },
	},
	beats = {
		{ key = "1", title = "The Moving Van", art = "street",
			text = "Sol, your best friend since you were six, is moving to a harbour town six hours away. The van is running. Sol holds out a book of stamps. 'One letter a month. Promise.'",
			choices = {
				{ "'One a month. I promise.'", { willpower = 1, setFlags = { "@promised" }, next = { "2", 1 }, log = "You shook on it. Sol's little brother shook on it too, though nobody had asked him." } },
				{ "'I'll write when there's news.'", { charisma = 1, setFlags = { "@loose" }, next = { "2", 1 }, log = "'There's always news,' Sol said, and gave you the stamps anyway. The van turned the corner." } },
			} },
		{ key = "2", title = "Three Pages and a Crab", art = "apartment",
			text = "Sol's first letter is three pages long, with a drawing of a crab that Sol has named after you. Your turn. You look back over your month. Nothing has happened. Nothing at all.",
			choices = {
				{ "Write about nothing, in detail", { intelligence = 1, sanity = 2, setFlags = { "@detail" }, next = { "3", 2 }, log = "You wrote a whole page about the bus driver's new hat. Sol wrote back: 'MORE HAT.'" } },
				{ "Make something up", { luck = 1, setFlags = { "@fib" }, next = { "3", 2 }, log = "You invented a fire at school. Sol wrote back, worried. You had to invent a fireman, and then his dog." } },
			} },
		{ key = "3", title = "Under the Bed", art = "apartment", when = { minAge = 14 },
			text = "Looking for a sock, you find one of Sol's letters under the bed. Unopened. The postmark is four months old. You have been busy. You hadn't noticed the letters had stopped.",
			choices = {
				{ "Open it. Answer tonight.", { willpower = 1, sanity = 2, setFlags = { "@answered" }, next = { "4", 2 }, log = "It said: 'Are you cross with me?' You wrote six pages. The first word was 'No'. The next forty were 'sorry'." } },
				{ "It's too late now. Leave it.", { sanity = -2, setFlags = { "@gap" }, next = { "4", 3 }, log = "You put it in a drawer, still shut. It was a very quiet drawer. You knew exactly where it was for years." } },
			} },
		{ key = "4", title = "The Postmark", art = "apartment", when = { minAge = 16 },
			text = "A letter in Sol's writing, with a hospital postmark. Sol's dad is ill. Sol is running the family's boat hire alone, at your age. 'Don't come. I mean it. Just write to me.'",
			choices = {
				{ "Go anyway", { money = -1, charisma = 1, setFlags = { "@went" }, next = { "5", 5 }, log = "Six hours on the bus. Sol said, 'I told you not to come,' and then didn't let go of your sleeve all day." } },
				{ "Write every week instead", { willpower = 2, setFlags = { "@weekly" }, next = { "5", 5 }, log = "Fifty-two letters that year, mostly about hats. Sol's dad asked to have them read out. He got better. Sol says it was the hats." } },
			} },
		{ key = "5", title = "The Shoebox", art = "apartment", when = { minAge = 21 },
			text = "Moving house, you find the shoebox: every letter from Sol, including {solGap}. On top, a new one. Sol is opening a boat shop of their own. 'Come to the opening. Bring the crab.'",
			choices = {
				{ "Turn the flat over for the crab", { luck = 1, setFlags = { "@crab" }, next = { "6", 9 }, log = "It was in a school book, pressed flat, a little faded. The crab had your eyebrows. You had never noticed that." } },
				{ "Draw Sol a new crab", { charisma = 1, setFlags = { "@newcrab" }, next = { "6", 9 }, log = "Yours had seven legs. Sol hung it by the till, next to a copy of the first one. Sol had kept a copy all along." } },
			} },
		{ key = "6", title = "A Child's Handwriting", art = "apartment", when = { minAge = 30 },
			text = "A letter from the harbour in wobbly pencil. 'Sol says you write the best letters about nothing. Sol says you once sent {solNews}. Can I have one? I am seven.' It's from Sol's nephew.",
			choices = {
				{ "Write to the kid, every month", { sanity = 5, ending = "kid", log = "You started with the bus driver. He has a new hat. Some things you don't need to make up." } },
				{ "Take the shoebox to the harbour", { sanity = 4, charisma = 1, ending = "box", log = "You and Sol read them out on the harbour wall till it got dark. The nephew fell asleep at 'MORE HAT'." } },
				{ "Open the old letter, and go", req = { flags = { "@gap" } }, { sanity = 5, ending = "late", log = "'Are you cross with me?' it said. You carried it six hours and handed it over. Sol read it, and laughed, and cried." } },
			} },
	},
}))

-- ── THE ONE WHO WOKE ────────────────────────────────────────────────────────
add(A.arc({
	id = "sibling", name = "The One Who Woke", act = 2, era = "gates", who = "civ", open = { 14, 20, when = { notFlags = { "awakened" } } },
	tokens = {
		nariBag = { { "@note", "the note you hid in the kit bag" }, { "@taught", "the way you taught Nari to pack" }, "the kit bag" },
		nariJob = { { "@job", "You keep the team's lists now, so you saw the Gate's number first." }, { "@family", "You're not on the team, so you heard it from your aunt." }, "You heard this morning." },
	},
	endings = {
		anchor = { "Nari made A-rank. In every interview: 'Ask my cousin. {first} packs the bag.'", fate = "fate_sibling" },
		own = { "{first} never had a drop of mana, and built a life that didn't need Nari's. They stayed cousins first." },
		apart = { "Nari and {first} grew apart politely, the way families can, and sent cards at New Year." },
	},
	beats = {
		{ key = "1", title = "The One Who Woke", art = "assoc_plaza",
			text = "Test day. Your cousin Nari, two years younger, who shares your room and steals your socks, puts a hand on the stone. It blazes. C-rank. Yours stayed dark. Nari looks at you before anyone else.",
			choices = {
				{ "Cheer the loudest", { charisma = 1, sanity = 1, setFlags = { "@cheer" }, next = { "2", 1 }, log = "You cheered until an official asked you to stop. Nari went red to the ears, and grinned." } },
				{ "Clap, and go quiet", { willpower = 1, setFlags = { "@quiet" }, next = { "2", 1 }, log = "You clapped. It was the right number of claps. Nari counted them, you could tell." } },
			} },
		{ key = "2", title = "The Kit Bag", art = "apartment",
			text = "Nari's first raid is tomorrow. The guild's kit bag is nearly as big as Nari. Your aunt can't look at it. 'Pack it for me?' Nari says. 'You always know where everything is.'",
			choices = {
				{ "Pack it, and hide a note inside", { charisma = 1, setFlags = { "@note" }, next = { "3", 1 }, log = "The note said: 'Come home. You still owe me socks.' Nari found it in the Gate, and read it twice." } },
				{ "Teach Nari to pack it", { intelligence = 1, setFlags = { "@taught" }, next = { "3", 1 }, log = "Heavy things low, bandages on top, snacks where you can reach. Nari packed it four times. The fourth was right." } },
			} },
		{ key = "3", title = "The Envelope", art = "apartment",
			text = "Nari's first pay is more than your family earns in a year. There's an envelope on your pillow. 'For your course,' Nari says from the doorway. 'Don't be weird about it.'",
			choices = {
				{ "Take it. Say thank you.", { money = 3, intelligence = 1, setFlags = { "@took" }, next = { "4", 1 }, log = "You were a bit weird about it. Then you paid your fees, and bought Nari six pairs of socks." } },
				{ "'Keep it. Buy better armour.'", { willpower = 1, setFlags = { "@refused" }, next = { "4", 1 }, log = "Nari bought the armour. And then, the sneak, paid your fees anyway, straight to the office." } },
			} },
		{ key = "4", title = "The Hospital Chair", art = "clinic",
			text = "A raid went wrong. Nari has a broken arm and is fine. Two of the team are not coming back. Nari won't talk to the guild's counsellor or to your aunt. There's a chair by the bed.",
			choices = {
				{ "Sit. Say nothing. Stay all night.", { sanity = -1, willpower = 1, setFlags = { "@stayed" }, next = { "5", 1 }, log = "Around four, Nari said, 'They had a dog.' You said, 'We'll go and see about the dog.' You did, too." } },
				{ "'Tell me their names.'", { charisma = 1, setFlags = { "@names" }, next = { "5", 1 }, log = "Nari told you their names, and then everything else, until the tea trolley came round. You remember all of it." } },
			} },
		{ key = "5", title = "The Team's Lists", art = "guild_office",
			text = "Nari's team needs someone to run its lists: kit, pay, who is where. 'No mana needed,' says the team's lead. 'Just somebody Nari listens to.' It means every raid day by a radio, waiting.",
			choices = {
				{ "Take the job", { money = 2, intelligence = 1, setFlags = { "@job" }, next = { "6", 2 }, log = "You were good at it at once, which annoyed you. Nobody on that team ever ran out of bandages again." } },
				{ "'I'm Nari's family, not Nari's staff.'", { willpower = 1, setFlags = { "@family" }, next = { "6", 2 }, log = "Nari nodded slowly. 'Good,' Nari said. 'I've got staff. I've only got one of you.'" } },
			} },
		{ key = "6", title = "A Rank Too High", art = "gate_site",
			text = "Nari's team has taken a Gate one rank above them, because the pay is huge. {nariJob} They go in in ten minutes. Nari is checking straps and not looking at you.",
			choices = {
				{ "Talk Nari out of it", clash = chk("charisma", 2, 5, 3, "Nari, with the straps done up"),
					win = { charisma = 1, setFlags = { "@out" }, next = { "7", 1 }, log = "Nari heard you out, then went and talked to the team's lead. They handed the Gate to a bigger guild. Nobody thanked you. Everybody lived." },
					lose = { sanity = -3, setFlags = { "@went" }, next = { "7", 1 }, log = "Nari went in. You stood at the tape for six hours. They came out carrying each other, all of them, just." } },
				{ "Trust Nari. Wait at the tape.", { willpower = 1, sanity = -2, setFlags = { "@trusted" }, next = { "7", 1 }, log = "Six hours. You counted them out one by one. Nari was last, and held up a hand: all here." } },
			} },
		{ key = "7", title = "Socks", art = "apartment",
			text = "Nari is moving out, to the guild's own flats. The room is half empty. Nari holds up a pair of your socks, and stops. 'I kept thinking about {nariBag}. In there. Every time.'",
			choices = {
				{ "'Keep the socks. Come home often.'", { sanity = 5, ending = "anchor", log = "Nari kept the socks. Nari came home every Sunday the Gates allowed, for thirty years." } },
				{ "Tell Nari what you want for yourself", { sanity = 4, intelligence = 1, ending = "own", log = "Nari listened to all of it, and then said, 'So do that. I'll pack YOUR bag.' It was a terrible packing job." } },
				{ "Shake hands at the door", req = { flags = { "@quiet" } }, { sanity = 1, ending = "apart", log = "You shook hands, like neighbours. The room was very tidy afterwards. You had always wanted it tidy." } },
			} },
	},
	after = {
		title = "Someone Familiar", text = "A teenager at the bus stop is complaining loudly about exams. No guild badge, no scar on the arm. Just your cousin Nari, wearing your socks.",
		hello = "'Those are my socks.'", helloLog = "'Prove it,' said Nari. You couldn't. You have never been so happy to lose an argument.",
		pass = "Let Nari keep them", passLog = "You said nothing. Some debts you are glad to be owed.",
		line = "In a world without Gates, Nari still steals {first}'s socks.",
	},
}))

-- ── THE CLOSED GATE ─────────────────────────────────────────────────────────
add(A.arc({
	id = "lost", name = "The Closed Gate", act = 2, era = "gates", open = { 13, 19 },
	tokens = {
		lostAsk = { { "@twins", "The twins told you" }, { "@file", "The file told you" }, "You found out" },
		lostTold = { { "@truth", "She knows the whole truth, and thanked you for it" }, { "@gentle", "She knows he saved three, which is true" }, "She knows what you told her" },
	},
	endings = {
		rounds = { "{first} did Mr Eom's rounds for forty years: the bins, the bulbs, and walking the small ones to school.", fate = "fate_lost" },
		wall = { "'ONE MORE' is painted on a car park wall behind {first}'s old building. Four people know what it means." },
		cho = { "Dan drives a rescue van at Gate sites now. Dan says it's because of a caretaker, and a neighbour who told the truth." },
	},
	beats = {
		{ key = "1", title = "The Closed Gate", art = "street",
			text = "A Gate opened in the car park behind your building, and shut within the hour. Mr Eom, the caretaker, ran in after the Yoon twins. The twins walked out. He didn't. The report is one word: LOST.",
			choices = {
				{ "Ask the twins what they saw", { charisma = 1, setFlags = { "@twins" }, next = { "2", 1 }, log = "They're six. It took a bag of sweets and a whole afternoon, and you had to be a horse for some of it." } },
				{ "Ask the Association for the file", { intelligence = 1, setFlags = { "@file" }, next = { "2", 1 }, log = "Three counters and a form in triplicate. The clerk at the last one looked both ways, and copied a page for you." } },
			} },
		{ key = "2", title = "One More", art = "apartment",
			text = "{lostAsk}: he pushed both twins out through the light. Then he turned round and went back. He said two words. 'One more.' One more what? There were only two twins.",
			choices = {
				{ "Work out who else was there", { intelligence = 1, setFlags = { "@count" }, next = { "3", 1 }, log = "You drew the car park from memory, car by car. Your family started knocking before they came into your room." } },
				{ "Take his keys. Do his rounds.", { willpower = 1, strength = 1, setFlags = { "@keys" }, next = { "3", 1 }, log = "Bins on Tuesday. The bulb on the third floor. He'd left a list inside the cupboard door, in pencil, with ticks." } },
			} },
		{ key = "3", title = "The Fourth Name", art = "apartment",
			text = "In Mr Eom's cupboard is the sign-in sheet for the car park. That afternoon: the twins' mother. A plumber. And a delivery rider, signed in as 'Dan', who nobody has asked about at all.",
			choices = {
				{ "Find the delivery rider", clash = chk("intelligence", 2, 4, 3, "Every noodle shop in the district"),
					win = { intelligence = 1, setFlags = { "@kid" }, next = { "4", 1 }, log = "The eleventh shop. A kid your own age with a helmet too big, who went white when you said 'car park'." },
					lose = { setFlags = { "@kid" }, next = { "4", 1 }, log = "It took all winter and thirty-one shops. You were sick of noodles. Then a kid in a too-big helmet went white." } },
				{ "Hand the sheet to the Association", { charisma = 1, setFlags = { "@gave" }, next = { "4", 1 }, log = "They found Dan in two days and let you sit in. A kid your own age, with a helmet too big, staring at the table." } },
			} },
		{ key = "4", title = "Dan", art = "alley",
			text = "Dan is sixteen. Dan saw the Gate open, dropped the bike and went over the back fence, before Mr Eom ever turned round. Dan never knew. Dan is finding out now, from your face.",
			choices = {
				{ "'It wasn't your fault.'", { charisma = 1, setFlags = { "@kind" }, next = { "5", 1 }, log = "Dan didn't believe you. But Dan wrote your number on the back of a hand, and rang it a week later." } },
				{ "Tell Dan all of it, plainly", { willpower = 1, setFlags = { "@plain" }, next = { "5", 1 }, log = "Dan listened without moving. Then: 'He went back for me.' 'Yes.' 'Then I'd better be worth it,' said Dan." } },
			} },
		{ key = "5", title = "Mrs Eom's Kitchen", art = "apartment",
			text = "Mrs Eom has made tea. She has waited two years to ask. 'You've been finding things out. Why did he go back?' The true answer is: for somebody who was already safe.",
			choices = {
				{ "Tell her the truth", { willpower = 2, sanity = -2, setFlags = { "@truth" }, next = { "6", 2 }, log = "She was quiet for a long time. 'That's him,' she said. 'He never could leave without counting.'" } },
				{ "'He saved three. Then he made sure.'", { charisma = 1, setFlags = { "@gentle" }, next = { "6", 2 }, log = "Every word of it was true. She patted your hand. You think she knew there was more, and let you keep it." } },
			} },
		{ key = "6", title = "The Car Park", art = "street",
			text = "Two years on. The building wants to mark the place. {lostTold}. The twins are eight. Dan has turned up with a tin of white paint, and is looking at you to say what happens.",
			choices = {
				{ "Paint ONE MORE on the wall", { sanity = 4, ending = "wall", log = "The twins did the O's. They are not good O's. Nobody has ever painted over them." } },
				{ "Keep his keys, for good", req = { flags = { "@keys" } }, { sanity = 4, willpower = 1, ending = "rounds", log = "Mrs Eom gave you his torch as well. It still had his pencil list taped to it. You added a tick." } },
				{ "Ask Dan what Dan wants to do", { sanity = 3, charisma = 1, ending = "cho", log = "'Drive,' Dan said. 'Towards them, this time.' Dan passed the rescue driver's test first go." } },
			} },
	},
	after = {
		title = "The Caretaker", text = "Mr Eom, the caretaker, is up a ladder changing the bulb on the third floor. He has done it a thousand times. You have the strangest urge to thank him for something.",
		hello = "Thank him anyway", helloLog = "'For what?' he said. 'The bulbs,' you said. He looked pleased about it all week, and walked the small ones to school.",
		pass = "Hold the ladder", passLog = "You held the ladder. He counted the rungs on the way down, out loud. 'Habit,' he said.",
		line = "In a world without Gates, Mr Eom is still changing the bulb on the third floor.",
	},
}))

-- ── THE LAST RAID ───────────────────────────────────────────────────────────
add(A.arc({
	id = "mentor", name = "The Last Raid", act = 2, era = "gates", who = "hunter", open = { 14, 21 },
	tokens = {
		guExits = { { "@counted", "You count the exits out loud, the way he taught you. Three." }, { "@head", "You count the exits in your head. Three. You hope." }, "You look for the exits." },
		guBroom = { { "@swept", "You swept that floor for a month" }, { "@argued", "You told him you'd come to fight, not sweep" }, "You remember your first day" },
	},
	endings = {
		broom = { "{first} taught rookies with a broom, the way old Bae did, and never lost one of them.", fate = "fate_mentor" },
		call = { "Old Bae answered {first}'s calls every Sunday until he was ninety. He always asked about the exits." },
		shield = { "A dented shield hangs in a training hall, with a card in {first}'s writing: 'Ugly. Works.'" },
	},
	beats = {
		{ key = "1", title = "The Old Shield", art = "training_hall",
			text = "Every rookie gets a veteran. Yours is Bae: D-rank, fifty-eight, with a dented shield and a flask of barley tea. Lesson one. He holds something out to you. It's a broom.",
			choices = {
				{ "Sweep", { willpower = 1, setFlags = { "@swept" }, next = { "2", 1 }, log = "A month of floors. On the last day he said: 'Now you know where every loose board in this hall is. So will your feet.'" } },
				{ "'I came to fight, not sweep.'", { strength = 1, setFlags = { "@argued" }, next = { "2", 1 }, log = "'Good,' said Bae. 'Sweep angrily.' You did. He said it was the best sweeping he'd seen in years." } },
			} },
		{ key = "2", title = "Lesson Two: Doors", art = "gate",
			text = "Inside the Gate, Bae stops you at every doorway. 'Exits. Count them. Out loud.' The rest of the team is trying not to laugh. One of them is not trying very hard.",
			choices = {
				{ "Count them out loud", { intelligence = 1, setFlags = { "@counted" }, next = { "3", 1 }, log = "'Two. No, three.' 'Three,' said Bae. By the boss room the whole team was counting. Nobody was laughing." } },
				{ "Count them in your head", { agility = 1, setFlags = { "@head" }, next = { "3", 1 }, log = "Bae watched your lips move. 'It'll do,' he said. 'Out loud is for when you're too scared to think.'" } },
			} },
		{ key = "3", title = "Two Hundred and Ninety-Nine", art = "guild_office",
			text = "Bae has cleared 299 Gates. The guild doctor says his knee is finished. The guild has a gold watch ready. Bae looks at you, of all people. 'One more? Or is that an old man being vain?'",
			choices = {
				{ "'One more. I'll carry the shield.'", { strength = 1, setFlags = { "@onemore" }, next = { "4a", 1 }, log = "He picked a small D-rank Gate by the river. 'A nice one,' he said, 'to finish on.' You both pretended to believe it." } },
				{ "'Take the watch, Bae.'", { willpower = 1, setFlags = { "@watch" }, next = { "4b", 1 }, log = "He took it. He looked at it the way you'd look at a parking ticket. He wore it, though. Every day." } },
			} },
		{ key = "4a", title = "Gate Three Hundred", art = "gate",
			text = "A small D-rank Gate, easy on paper. Then the floor drops, and the boss room comes up to meet you. Bae's knee goes. {guExits} Four rookies are behind you, waiting to be told.",
			choices = {
				{ "Hold the door. Bae gets them out.", clash = A.monster(2, 1, "The thing in the boss room"),
					win = { strength = 1, willpower = 1, setFlags = { "@held" }, next = { "5", 1 }, log = "You held it until Bae's voice said 'Six out. Come home.' Then you ran for exit three, the one he'd made you count." },
					lose = { vitality = A.hurt(2), setFlags = { "@held" }, next = { "5", 1 }, log = "It went through you like a door. But six were out by then. Bae came back in on one leg, the old fool, and dragged you to exit three." } },
				{ "Get Bae out first", { agility = 1, setFlags = { "@gufirst" }, next = { "5", 1 }, log = "You carried him. He complained the whole way, and counted rookies over your shoulder. 'Four. Good. Now put me down.'" } },
			} },
		{ key = "4b", title = "The Voice Outside", art = "gate",
			text = "Bae is retired. Your Gate is going wrong: smoke, shouting, the lead down. Then the radio crackles. A voice from outside the tape, where an old man with a broom is not supposed to be. 'Exits. Count them.'",
			choices = {
				{ "Count them out loud", { intelligence = 1, willpower = 1, setFlags = { "@voice" }, next = { "5", 1 }, log = "'Three,' you said. 'Take the second,' said the radio. 'I swept this district for thirty years. I know that building.'" } },
				{ "'Bae, get off this channel!'", { strength = 1, setFlags = { "@channel" }, next = { "5", 1 }, log = "'Make me,' said the radio. 'Second exit. Go.' You went. He was right. He was insufferable about it at the tape." } },
			} },
		{ key = "5", title = "The Shield", art = "training_hall",
			text = "Bae's leaving do. Barley tea, and a cake shaped like a shield. He hands you the real one, dents and all. 'It's ugly. It works. Like me.' Then, quietly: 'Who gets the broom next?'",
			choices = {
				{ "'I'll take a rookie of my own.'", { charisma = 1, setFlags = { "@rookie" }, next = { "6", 3 }, log = "Bae nodded, as if you'd passed something. 'Pick a loud one,' he said. 'The loud ones listen in the end.'" } },
				{ "'Hang the shield in the hall.'", { sanity = 2, setFlags = { "@hall" }, next = { "6", 3 }, log = "You hung it by the door, where rookies hit their heads on it. Bae said that was the point of a shield." } },
			} },
		{ key = "6", title = "Lesson One", art = "training_hall",
			text = "A new rookie has arrived: loud, quick, and sure they came here to fight. {guBroom}. You look down. Somehow there is a broom in your hand.",
			choices = {
				{ "Hand over the broom", { sanity = 4, charisma = 1, ending = "broom", log = "'I came to fight,' said the rookie. 'Good,' you said. 'Sweep angrily.' You heard Bae laughing, and he wasn't even there." } },
				{ "Ring Bae and ask what to do", { sanity = 4, ending = "call", log = "'You know what to do,' said Bae. 'You just want me to say it. Exits. Broom. Tea. Now tell me about your week.'" } },
				{ "Point at the dented shield", req = { flags = { "@hall" } }, { sanity = 3, ending = "shield", log = "'What's that?' said the rookie. 'Three hundred Gates,' you said. The rookie went and read the card. Twice." } },
			} },
	},
	after = {
		title = "The Man with the Broom", text = "An old man is sweeping the steps of a gym, slowly, favouring one knee. As you pass he says, 'Count the exits,' and then looks surprised at himself.",
		hello = "'Three,' you say", helloLog = "'Three,' he agreed, and frowned. 'Do I know you?' You both stood there. Then he offered you some barley tea.",
		pass = "Count them on your way past", passLog = "Three. You counted them in your head. You don't know why you were so sure he'd be pleased.",
		line = "In a world without Gates, an old man sweeps a gym's steps, and {first} still counts the exits.",
	},
}))

return out
