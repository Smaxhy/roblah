--[[
	THE WORLD'S STORY: A LIFE'S OTHER STORIES (BitLeveling, ORIGINAL GAME CONTENT). More happens in
	a year than Gates: school, love and friends, rivals, mentors, work, scandals, a case to dig
	into, politics. Each comes by itself, once a life, if it fits; choices have consequences
	later (flags the news, the epilogue and other cards read).

		school         the class election, the answer sheet, the new kid, the Gate drill
		people         a letter in your locker, an old flame, a friend's wedding
		rivals         {rival}'s challenge, the rumour
		mentors        the old Hunter on the bench, {mentor}'s last lesson
		work           the headhunter, the promotion fight
		scandals       the video, the fake rank papers
		a case         the missing porters -> the broker's secret book (a year later)
		politics       the council seat, the Gate fence protest
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local HUNTERS = K.HUNTERS
local NOT = { "world_rewritten" }

return {
	-- ── school ──
	{
		id = "ws_life_election", title = "The Class Election", weight = 3, once = true, tags = { "people", "school" }, art = "school",
		text = "Your class is choosing a class president, and your best friend has put your name down without asking. The other one running has promised everyone free sweets.",
		when = { minAge = 9, maxAge = 16 },
		choices = {
			{ label = "Give a real speech", clash = K.check("charisma", 2, 4, 3, "a class that wants sweets"),
				win = { charisma = 3, setFlags = { "ws_class_president" }, log = "You promised a longer lunch break and a class pet. You won by four votes. The class pet is a fish called Gate." },
				lose = { charisma = 1, log = "Sweets won. They always do. You clapped for the winner anyway." } },
			{ label = "Promise even more sweets", result = { charisma = 1, money = { -1, 0 }, log = "A sweets war. Everyone won except the dentist." } },
			{ label = "Take your name off", result = { log = "You helped count the votes instead. Nobody cheats when you're watching." } },
		},
	},
	{
		id = "ws_life_answers", title = "The Answer Sheet", weight = 3, once = true, tags = { "people", "school" }, art = "school",
		text = "Someone has the answers to tomorrow's big test, and they're going round the class on a phone. Your friends have all looked. They're waiting to see if you will.",
		when = { minAge = 12, maxAge = 18 },
		choices = {
			{ label = "Look", result = { intelligence = -1, setFlags = { "ws_cheated" }, log = "Top marks. It felt like nothing. Then the teacher made everyone take it again." } },
			{ label = "Study instead", result = { intelligence = 2, willpower = 1, log = "You stayed up and learned it. The answers on the phone were wrong anyway." } },
			{ label = "Tell the teacher", result = { willpower = 2, charisma = -1, setFlags = { "ws_told_teacher" }, log = "The test was changed. Half the class didn't talk to you for a month. The other half did, quietly." } },
		},
	},
	{
		id = "ws_life_new_kid", title = "The New Kid", weight = 3, once = true, tags = { "people", "school" }, art = "school",
		text = "A new kid joins your class in the middle of the year. Their family moved from a town that a Gate swallowed. They sit alone at lunch and don't talk.",
		when = { minAge = 7, maxAge = 15, minYear = 2 },
		choices = {
			{ label = "Sit with them", result = { charisma = 2, addRelation = { kind = "friend", bond = 62 }, log = "They didn't talk for a week. Then they didn't stop. You have a best friend now: {newRelation}." } },
			{ label = "Say hello in the hall", result = { charisma = 1, remember = { k = "kind", what = "the new kid", where = "the school hall" }, log = "They said hello back. It's a start." } },
			{ label = "Leave them be", result = { log = "Someone else sat with them in the end." } },
		},
	},
	{
		id = "ws_life_drill", title = "The School Gate Drill", weight = 2, once = true, tags = { "people", "school" }, art = "school",
		text = "The alarm goes, the lights flash blue, and the whole school has to get to the shelter in the basement in four minutes. It's only a drill. Probably.",
		when = { minAge = 7, maxAge = 17, minYear = 1, notFlags = NOT },
		choices = {
			{ label = "Help the little ones", result = { charisma = 2, log = "You had two first-years by the hand and one on your back. Three minutes forty." } },
			{ label = "Race to be first", clash = K.check("agility", 1, 4, 2, "the whole school"),
				win = { agility = 2, log = "First down the stairs. The teacher wrote down your time." },
				lose = { vitality = { -3, -1 }, log = "You tripped on the second step. Everyone saw." } },
			{ label = "Hide in the toilets", result = { sanity = -2, log = "They found you. You had to do the whole drill again, alone, while everyone watched." } },
		},
	},
	-- ── people ──
	{
		id = "ws_life_letter", title = "A Letter in Your Locker", weight = 3, once = true, tags = { "people" }, art = "school",
		text = "There's a letter in your locker. Pink envelope. No name. Inside: \"Meet me by the old tree after school. If you want to.\"",
		when = { minAge = 14, maxAge = 19 },
		choices = {
			{ label = "Go to the tree", result = { charisma = 2, sanity = 4, addRelation = { kind = "friend", bond = 68 }, log = "It was {newRelation}, from the class next door, holding a second letter they were too scared to give you. You read it together." } },
			{ label = "Don't go", result = { log = "You'll always wonder who it was." } },
		},
	},
	{
		id = "ws_life_old_flame", title = "An Old Flame", weight = 2, once = true, tags = { "people" }, art = "cafe",
		text = "In a café queue you bump into someone you went out with years ago. They laugh at the same moment you do. They ask if you want to sit down.",
		when = { minAge = 25, maxAge = 60 },
		choices = {
			{ label = "Sit down", result = { charisma = 1, sanity = 5, log = "Two hours. You talked about everything except why it ended. Maybe that's for next time." } },
			{ label = "Say you're late", result = { log = "You weren't late. You walked round the block twice anyway." } },
		},
	},
	{
		id = "ws_life_wedding", title = "{friend}'s Wedding", weight = 3, once = true, tags = { "people" }, art = "park",
		text = "{friend} is getting married, and they want you to give a speech. In front of two hundred people. And their grandmother.",
		when = { hasRelation = "friend", minAge = 22, maxAge = 60 },
		choices = {
			{ label = "Give the speech", clash = K.check("charisma", 2, 6, 3, "two hundred people and a grandmother"),
				win = { charisma = 3, relationBond = { kind = "friend", amount = 12 }, log = "Laughing, then crying, then laughing again. The grandmother asked for a copy." },
				lose = { charisma = 1, relationBond = { kind = "friend", amount = 6 }, log = "You forgot the middle bit. {friend} didn't care. They hugged you so hard you couldn't breathe." } },
			{ label = "Ask someone else to do it", result = { relationBond = { kind = "friend", amount = -4 }, log = "You danced all night instead. {friend} forgave you by the cake." } },
		},
	},
	-- ── rivals ──
	{
		id = "ws_life_rival_dare", title = "{rival}'s Challenge", weight = 3, once = true, tags = { "people" }, art = "street",
		text = "{rival} has been telling everyone they're better than you. Today, in front of everyone, they say it to your face, and dare you to prove them wrong.",
		when = { hasRelation = "rival", minAge = 12 },
		choices = {
			{ label = "Prove it", clash = K.check("strength", 2, 6, 3, "{rival}"),
				win = { strength = 2, charisma = 1, relationBond = { kind = "rival", amount = 6 }, log = "You won, fair and square. {rival} shook your hand. They looked almost glad." },
				lose = { strength = 1, sanity = -4, relationBond = { kind = "rival", amount = 4 }, log = "They won. They didn't gloat. Somehow that was worse." } },
			{ label = "Walk away", result = { willpower = 2, log = "\"Scared?\" they called after you. You didn't look back. It was the hardest thing you did all year." } },
		},
	},
	{
		id = "ws_life_rumour", title = "The Rumour", weight = 2, once = true, tags = { "people" }, art = "street",
		text = "Someone is telling people you cheated your way into something. It isn't true, but it's everywhere, and people are looking at you differently.",
		when = { minAge = 14 },
		choices = {
			{ label = "Find who started it", clash = K.check("intelligence", 2, 6, 3, "a story with no start"),
				win = { intelligence = 2, charisma = 1, log = "You traced it back, person by person. It was someone you barely knew, who was scared of you. You talked. It stopped." },
				lose = { sanity = -4, log = "You never found out. It faded in the end. They always do." } },
			{ label = "Let your work speak", result = { willpower = 2, sanity = -2, log = "You kept your head down and did good work. A year later, nobody remembered the rumour." } },
		},
	},
	-- ── mentors ──
	{
		id = "ws_life_bench", title = "The Old Hunter on the Bench", weight = 2, once = true, tags = { "people" }, art = "park",
		text = "An old woman feeds the pigeons in the park every morning. Today she watches you go past and says, \"You walk like a fighter who hasn't been taught. Sit down.\"",
		when = { minAge = 13, maxAge = 30, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Sit down", result = { willpower = 2, agility = 1, addRelation = { kind = "mentor", bond = 52, age = { 62, 75 } }, log = "She was an A-rank once, she says, in the first years. Now she's your teacher, whether you like it or not. {newRelation} doesn't take no for an answer." } },
			{ label = "Keep walking", result = { log = "She shrugged and went back to the pigeons." } },
		},
	},
	{
		id = "ws_life_last_lesson", title = "{mentor}'s Last Lesson", weight = 2, once = true, tags = { "people" }, art = "park",
		text = "{mentor} says there's nothing left to teach you, and that they're going to live by the sea. One last lesson first, they say. The most important one.",
		when = { hasRelation = "mentor", minAge = 22 },
		choices = {
			{ label = "Listen", result = { willpower = 4, intelligence = 2, relationBond = { kind = "mentor", amount = 10 }, log = "\"Come home,\" they said. \"That's all. Whatever you do in there, come home.\" You've never forgotten it." } },
			{ label = "Ask them to stay", result = { relationBond = { kind = "mentor", amount = 14 }, sanity = 3, log = "They stayed another year. Then they went to the sea anyway, and sent you postcards of it." } },
		},
	},
	-- ── work ──
	{
		id = "ws_life_headhunter", title = "The Headhunter", weight = 2, once = true, tags = { "people" }, art = "office",
		text = "A woman in a very good coat sits down next to you on the train. She knows your name, your job and your pay. \"I can double it,\" she says. \"But you start Monday, in a city you've never been to.\"",
		when = { minAge = 22, maxAge = 55 },
		choices = {
			{ label = "Take the card", result = { money = { 4, 12 }, sanity = -4, setFlags = { "ws_moved_for_work" }, log = "Monday. A new city, a new desk, double the pay, and nobody to have dinner with. It got better." } },
			{ label = "Say no", result = { sanity = 3, log = "\"Your loss,\" she said. Maybe. You had dinner with your friends that night." } },
		},
	},
	{
		id = "ws_life_promotion", title = "The Promotion Fight", weight = 2, once = true, tags = { "people" }, art = "office",
		text = "There's one promotion, and two names on the list: yours, and someone at work who has been there longer and has a new baby at home.",
		when = { minAge = 24, maxAge = 60, anyCareer = true },
		choices = {
			{ label = "Go for it", clash = K.check("intelligence", 2, 6, 3, "the boss's meeting"),
				win = { money = { 3, 9 }, intelligence = 1, log = "You got it. They shook your hand and said well done. You brought them coffee every day for a month." },
				lose = { sanity = -2, log = "They got it. It was probably right. You'll get the next one." } },
			{ label = "Step aside for them", result = { charisma = 3, willpower = 1, log = "They named the baby's teddy after you. That's worth something." } },
		},
	},
	-- ── scandals ──
	{
		id = "ws_life_video", title = "The Video", weight = 2, once = true, tags = { "people" }, art = "street",
		text = "Somebody filmed you doing something silly on the bus. Now it has a million views and a song made out of it. People are singing it at you in the street.",
		when = { minAge = 15, maxAge = 50 },
		choices = {
			{ label = "Lean into it", clash = K.check("charisma", 2, 5, 3, "the whole internet"),
				win = { charisma = 3, money = { 1, 4 }, log = "You made your own video, singing along. It got two million views. A crisps company called." },
				lose = { sanity = -4, log = "Your video made it worse. It faded in a month. Your friends still sing it." } },
			{ label = "Stay offline for a while", result = { sanity = 2, intelligence = 1, log = "A month without your phone. You read four books. The world forgot." } },
		},
	},
	{
		id = "ws_life_fake_rank", title = "The Fake Rank Papers", weight = 2, once = true, tags = { "people" }, art = "hunter_office",
		text = "You find out a guild is selling fake rank papers: C-rank Hunters on paper with E-rank Mana, sent into Gates they can't come back from. You have the proof on a memory stick.",
		when = { minAge = 18, minYear = 4, notFlags = NOT },
		choices = {
			{ label = "Send it to the newspapers", clash = K.check("willpower", 2, 6, 3, "the guild's lawyers"),
				win = { willpower = 3, charisma = 2, setFlags = { "ws_scandal_out" }, log = "Front page. The guild lost its licence. Two families came to thank you." },
				lose = { setFlags = { "ws_scandal_out" }, sanity = -6, money = { -3, -1 }, log = "The story came out, but the guild sued you. You won in the end. It took a year." } },
			{ label = "Take it to the Association", result = { intelligence = 2, setFlags = { "ws_scandal_out" }, log = "Quietly, with the right forms. It took longer. It worked." } },
			{ label = "Throw it away", result = { sanity = -4, log = "Not your business. You tell yourself that a lot, afterwards." } },
		},
	},
	-- ── a case ──
	{
		id = "ws_life_case_1", title = "The Missing Porters", weight = 2, once = true, tags = { "people" }, art = "hunter_site",
		text = "Three porters who carried loot for the small teams have gone missing this year. The police say they just moved away. Their families say no. One of the mothers stops you in the street and asks for help.",
		when = { minAge = 18, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Dig into it", result = { intelligence = 2, schedule = { event = "ws_life_case_2", inYears = 1 }, setFlags = { "ws_case_open" }, log = "You started with the last Gate each of them went into. All three had the same loot broker." } },
			{ label = "Say it isn't your business", result = { log = "She nodded as if she expected that. It stays with you." } },
		},
	},
	{
		id = "ws_life_case_2", title = "The Broker's Secret Book", weight = 0, once = true, tags = { "people" }, art = "hunter_market",
		text = "A year of asking questions, and you've found it: the broker's secret notebook. The porters saw him cheat the guilds, and he made sure they'd never tell. It's all in there. Then the broker finds out you have it, and offers you a great deal of money.",
		when = { minAge = 18, flags = { "ws_case_open" } },
		choices = {
			{ label = "Take it to the police", clash = K.check("willpower", 2, 6, 3, "a frightened broker"),
				win = { willpower = 3, charisma = 2, setFlags = { "ws_case_closed" }, log = "He was arrested at breakfast. The three mothers came to court together, and held hands when the judge spoke." },
				lose = { vitality = { -10, -3 }, setFlags = { "ws_case_closed" }, log = "His men caught you on the way. You got there anyway, bleeding. It held up in court.", cause = "Killed carrying evidence to the police" } },
			{ label = "Take the money", result = { money = { 10, 30 }, sanity = -12, setFlags = { "ws_bribed" }, log = "You took it. You can't look at a porter any more." } },
		},
	},
	-- ── politics ──
	{
		id = "ws_life_council", title = "A Seat on the Council", weight = 2, once = true, tags = { "people" }, art = "office",
		text = "A seat on the city council is open, and people on your street are asking you to run. \"You actually listen,\" they say. The other side has posters on every bus.",
		when = { minAge = 30, maxAge = 70 },
		choices = {
			{ label = "Run", clash = K.check("charisma", 3, 8, 4, "the other side's posters"),
				win = { charisma = 3, intelligence = 2, setFlags = { "ws_council" }, log = "You won by six hundred votes. Your first law put a shelter on every street within five minutes' walk." },
				lose = { charisma = 1, money = { -3, -1 }, log = "You lost. But you came closer than anyone thought, and the shelter law passed anyway." } },
			{ label = "Help someone else run", result = { charisma = 2, log = "Your neighbour won. She calls you every time she has to vote on something." } },
			{ label = "Stay out of politics", result = { log = "Politics is for other people." } },
		},
	},
	{
		id = "ws_life_fence", title = "The Gate Fence Protest", weight = 2, once = true, tags = { "people" }, art = "street",
		text = "The city wants to put a fence round a whole district because of its Gates, and move everyone out. The people who live there are marching tomorrow. Some of them are your friends.",
		when = { minAge = 14, minYear = 5, notFlags = NOT },
		choices = {
			{ label = "March with them", clash = K.check("willpower", 2, 5, 3, "a long day on the march"),
				win = { willpower = 2, charisma = 2, setFlags = { "ws_marched" }, log = "Ten thousand people. The city changed its plan: more Hunters for the district, and no fence." },
				lose = { sanity = -3, log = "The fence went up. But the district got a new clinic out of it, and a promise." } },
			{ label = "Bring water to the marchers", result = { charisma = 1, vitality = 1, log = "It was hot. You were very popular." } },
			{ label = "Stay home", result = { log = "You watched it on the news." } },
		},
	},
}
