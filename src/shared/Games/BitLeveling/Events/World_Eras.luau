--[[
	THE WORLD: THE ERAS (ORIGINAL GAME CONTENT). The same life can be lived in four worlds, and
	each has its own ordinary days:
	  before   the years before the first Gates (only a life born early enough sees them): an
	           ordinary world, written knowing what's coming, which nobody in it does
	  year 0   the first year, and the founding years after it (canon: the Gates came and the
	           Associations were founded; the details of daily life are this game's)
	  rewritten  canon's ending: time turned back, a world where the Gates never opened, and
	           nobody remembers. No Gate in these words: nobody in that world has the word.
	           Only, now and then, a feeling (this game's, and no more than a feeling)
	  kept     the world line a life can keep instead (NOT canon): rebuilding after the war,
	           and every card says "(non-canon)"
	Built with Events/Npc_Kit.luau's Kit.world.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check

return K.worlds({
	-- ── before the Gates ───────────────────────────────────────────────────────
	{
		id = "wl_bf_clouds", era = "before", title = "Nothing in the Sky", weight = 4, once = true, tags = { "people" },
		when = { minAge = 4, maxAge = 12 },
		text = {
			"You're lying on your back on the warm roof of the apartment block with a friend, naming clouds: a rabbit, a boat, a dragon. The sky is enormous and blue and completely empty. Nobody in the whole city is looking up except the two of you.",
			"A hot afternoon in the park, lying in the long grass by the pond with a friend and an ice lolly melting down your wrist, naming the clouds as they go over: a whale, a teapot, a dragon. There's nothing else in the sky at all.",
		},
		result = { sanity = 3, intelligence = 1, log = "You named forty-one clouds. The dragon was the best one. Years later you'd remember that afternoon very exactly, and not be able to say why it mattered so much." },
	},
	{
		id = "wl_bf_dream_job", era = "any", title = "What Do You Want to Be?", weight = 5, once = true, tags = { "people" },
		when = { minAge = 6, maxAge = 10 },
		text = {
			"Your teacher asks the whole class to draw what they want to be when they grow up. Thirty children bend over thirty pieces of paper. You hold your crayon over yours for a long time.",
			"It's careers week at school, and every child has to draw what they want to be when they grow up, then stand up and show it. The boy before you holds up a footballer and gets a round of applause. Your turn's next, and your crayon is hovering over a blank page.",
		},
		choices = {
			{ label = "A firefighter", result = { strength = 1, setFlags = { "wl_dream_fire" }, log = "You drew a red engine and a ladder taller than the building and yourself at the top of it, rescuing a cat. The teacher put it on the wall." } },
			{ label = "A teacher", result = { charisma = 1, setFlags = { "wl_dream_teach" }, log = "You drew yourself in front of a class, pointing at a board. Your teacher was very touched and pretended not to be." } },
			{ label = "A doctor", result = { intelligence = 1, setFlags = { "wl_dream_doctor" }, log = "You drew yourself in a white coat with an enormous stethoscope and a smiling patient. The patient was your grandmother." } },
			{ label = "Someone who goes to space", result = { willpower = 1, setFlags = { "wl_dream_sky" }, log = "You drew a rocket going up through the clouds, and the sky above them dark and full of stars. You coloured the whole top of the page black." } },
		},
	},
	{
		id = "wl_bf_first_phone", era = "before", title = "Your First Phone", weight = 4, once = true, tags = { "people" },
		when = { minAge = 11, maxAge = 16 },
		text = "You've saved for a year and you finally have your own phone. It has a camera, a cracked case your cousin gave you, and every single one of your friends in it. The most urgent message you get all week is about a quiz.",
		result = { charisma = 1, sanity = 2, log = "You sent four hundred messages that first week, mostly about nothing. Nobody in the world ever had to text anyone 'I'm out, I'm safe'. You didn't know that was a thing a person might need to say." },
	},
	{
		id = "wl_bf_exam_year", era = "before", title = "The Exam Year", weight = 4, once = true, tags = { "people" },
		when = { minAge = 17, maxAge = 18 },
		text = "It's the year of the big exam, the one everybody says decides your whole life. Cram school every night, flashcards on the bus, your mother bringing you fruit at midnight. It feels like the most important thing that will ever happen to you.",
		choices = {
			{ label = "Give it everything", clash = chk("intelligence", 2, 5, 3, "The exam"),
				win = { intelligence = 3, sanity = 1, log = "You did well, very well. Your family took you out for dinner. You thought the hard part of life was over." },
				lose = { intelligence = 1, sanity = -2, log = "You did worse than you'd hoped. It felt like the end of the world. It wasn't. You'd find out, later, what the end of the world looks like." } },
			{ label = "Do your best and sleep properly", result = { intelligence = 1, sanity = 3, log = "You did fine. You slept. You've thought since that it was the wisest thing you did that year." } },
		},
	},
	{
		id = "wl_bf_first_pay", era = "before", title = "First Pay Packet", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, maxAge = 24 },
		text = "Your first real pay. Not much, after rent, but it's yours. You stand in the street outside the bank holding the receipt, wondering what grown-ups do on the first evening they've earned their own money.",
		choices = {
			{ label = "Take your family to dinner", result = { money = -1, charisma = 1, sanity = 3, log = "You paid for everybody. Your father tried to pay. You wouldn't let him. He looked at you all evening as if he'd never seen you before." } },
			{ label = "Save every won", result = { money = 2, willpower = 1, log = "You put it all away. You're glad, later, that you did, for reasons nobody at the bank that evening could have imagined." } },
		},
	},
	{
		id = "wl_bf_door_dream", era = "before", title = "A Dream of a Door", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 6, minYear = -1, maxYear = -1, hasRelation = "mother" },
		text = "You dream that a door has opened in the sky above the city: not a hole, a door, round and blue and turning slowly, and the whole city is standing in the street looking up at it, and nobody is afraid yet. You wake with your heart going like a drum.",
		result = { willpower = 1, sanity = -1, log = "It was only a dream. Everybody has strange dreams. You told {mother} at breakfast and she laughed and said you'd been watching too many films. Months later, neither of you laughed about it." },
	},
	{
		id = "wl_bf_last_summer", era = "before", title = "The Last Ordinary Summer", weight = 5, once = true, tags = { "people" },
		when = { minAge = 5, minYear = -1, maxYear = -1 },
		text = {
			"It's a hot, slow summer: the beach, the river, watermelon on the balcony, the news on television about nothing much at all, a heatwave, an election, a football result. Nothing is happening anywhere. You're a little bored.",
			"The summer holidays: long days at the swimming pool, a trip to the seaside, a garden barbecue where the grown-ups argue about politics and the children run through the sprinkler. The news is about a heatwave. Nothing is happening anywhere.",
		},
		result = { sanity = 4, log = "You were a little bored all summer. You'd give a great deal, later, to be that bored again, for one afternoon." },
	},
	{
		id = "wl_bf_grandfather_mountain", era = "before", title = "The Mountain Path", weight = 3, once = true, tags = { "people" },
		when = { minAge = 8, maxAge = 30 },
		text = "You walk the long path up the mountain behind the city with an old relative who has done it every week for fifty years. No maps, no checking, no app to tell you whether the slopes are safe. Just the path, the trees, and the city getting small below.",
		result = { vitality = 2, sanity = 3, log = "At the top, looking down, they said, 'Nothing changes up here.' You remembered that, later, when everything did." },
	},
	-- ── year zero, and the founding years ──────────────────────────────────────
	{
		id = "wl_y0_phones", era = "any", title = "The Night Every Phone Buzzed", weight = 6, once = true, tags = { "people", "strange" },
		when = { minAge = 6, minYear = 0, maxYear = 0 },
		text = {
			"In the middle of the night every phone in the country buzzes at once: a government alert, the first of its kind, telling everyone to stay indoors. Nobody knows why. In every apartment block in the city, lights come on, one window after another, until the whole street is lit.",
			"Three in the morning, and every phone in the building goes off at once, the same harsh tone, a government alert nobody has ever heard before: STAY INDOORS. AWAIT FURTHER INSTRUCTIONS. Down the corridor a baby starts crying, then a dog, then the whole block is awake.",
		},
		codex = "lx_history_first_year",
		choices = {
			{ label = "Go to the window", result = { sanity = -2, willpower = 1, log = "Everyone was at a window. Across the street a man you'd never spoken to raised his hand to you. You raised yours. Neither of you knew anything. It helped." } },
			{ label = "Wake the whole household", result = { charisma = 1, sanity = -1, log = "You sat in the kitchen together with the television on until it got light. Someone made dumplings, because their hands needed something to do." } },
		},
	},
	{
		id = "wl_y0_bread", era = "any", title = "The Price of Bread", weight = 5, once = true, tags = { "people" },
		when = { minAge = 8, minYear = 0, maxYear = 0 },
		text = {
			"The supermarket shelves are empty for the third day running: water, rice, tins, batteries, all gone. There's a queue round the block for the bakery. The baker is limiting everyone to one loaf, and writing down every customer's name, 'so I know who to save one for tomorrow'.",
			"There's nothing left on the supermarket shelves: water, rice, batteries, candles, all gone. The only queue still moving is the one at the bakery on the corner, where the baker has written a sign in marker pen, ONE LOAF A FAMILY, WE'LL BAKE ALL NIGHT, and is writing down every customer's name.",
		},
		codex = "lx_history_first_year",
		choices = {
			{ label = "Queue, and take one loaf", result = { willpower = 1, log = "You queued for two hours. The woman behind you had three children at home. You gave her half. The baker saw, and wrote your name down twice." } },
			{ label = "Help the baker hand them out", result = { charisma = 2, sanity = 1, log = "You stood behind the counter all afternoon. When the last loaf went, he gave you the burnt one he'd kept for himself, and you ate it on the step together." } },
		},
	},
	{
		id = "wl_y0_school_shut", era = "any", title = "No School", weight = 5, once = true, tags = { "people" },
		when = { minAge = 5, maxAge = 15, minYear = 0, maxYear = 0 },
		text = {
			"School is shut, for a month, the announcement says, 'while the situation is assessed'. Nobody is allowed outside much. The whole household is in the flat together, all day, every day. Someone has found an old board game in a cupboard.",
			"The school has sent everyone home with a letter: closed until further notice. Your parents read it three times. Nobody's allowed out after dark, the television says. The flat suddenly feels very small, and very full of family. In the back of a cupboard, somebody finds an old board game.",
		},
		choices = {
			{ label = "Play the board game", result = { charisma = 1, sanity = 3, log = "You played it every day for a month. By the end, everyone in the house had a nickname from it that stuck for life." } },
			{ label = "Read everything in the flat", result = { intelligence = 2, log = "You read every book in the flat, then the encyclopaedia, then the instructions for the washing machine. You were never bored again in the same way." } },
		},
	},
	{
		id = "wl_y0_the_word", era = "any", title = "The Word", weight = 4, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 0, maxYear = 1 },
		text = "At work, or school, or the bus stop, you hear somebody use the word 'Hunter' seriously for the first time, about a real person: a man who lifted a car off a cyclist, a woman who walked into one of the tears in the air and came out. Somebody else laughs. Then nobody does.",
		codex = "lx_history_first_year",
		result = { intelligence = 1, log = "Within six weeks the word was on the news every night. Within a year it was a job title. You remember the moment nobody laughed." },
	},
	{
		id = "wl_y1_ballroom", era = "any", title = "The Ballroom", weight = 4, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 1, maxYear = 2 },
		text = "The new Association's first sale of raid rights is held in a hotel ballroom, on folding chairs, with a hand-painted board of Gates and a man reading readings off a clipboard. Members of the public are allowed in to watch. Half of them think it's obscene. Half of them have brought sandwiches.",
		codex = "lx_history_founding",
		choices = {
			{ label = "Watch from the back", result = { intelligence = 1, log = "A Gate in a farmer's field went for the price of a car. A Gate in a station went for the price of a house. A man near you said, 'That's it, then. That's the world now.' He was right." } },
			{ label = "Talk to the people bidding", result = { charisma = 1, log = "The bidders were gym owners, a retired police officer and three university friends in matching jackets. 'We're a guild,' they told you. They'd decided that morning." } },
		},
	},
	{
		id = "wl_y1_gym_guild", era = "any", title = "The Gym That Became a Guild", weight = 4, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 1, maxYear = 3 },
		text = "The boxing gym on your street has a new sign over the door, hand-painted: THE MORNING STAR GUILD. The five regulars who awakened that year have founded it themselves. They're very proud. They're giving free self-defence lessons to the neighbourhood on Saturdays.",
		codex = "lx_history_founding",
		choices = {
			{ label = "Go to the Saturday lessons", result = { strength = 1, agility = 1, sanity = 2, setFlags = { "wl_morning_star" }, log = "You went every Saturday. They were brilliant teachers and terrible businessmen. They knew everyone's name." } },
			{ label = "Wish them luck", result = { charisma = 1, setFlags = { "wl_morning_star" }, log = "'We'll need it,' said the one with the broken nose, cheerfully, and painted another star on the sign." } },
		},
	},
	{
		id = "wl_y1_licence_queue", era = "any", title = "The Queue at the Registry", weight = 4, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 1, maxYear = 2 },
		text = "There's a queue round the block outside the new Association registry: people who think they might have awakened, people who are sure they have, and people who just want to know. A woman in front of you is holding a cup of coffee that's been steaming for an hour. She hasn't noticed.",
		codex = "lx_orgs_licence",
		choices = {
			{ label = "Point out the coffee", result = { charisma = 1, sanity = 1, log = "She looked down, laughed, and nearly dropped it. 'I didn't want to know,' she said. 'Now I suppose I do.' She went in. You never found out what she was." } },
			{ label = "Ask people why they're queuing", result = { intelligence = 1, log = "A boy who could hear things from three streets away. A grandmother whose hands had gone warm. A man who'd broken his own front door. A woman who just wanted to be sure she hadn't." } },
		},
	},
	-- ── the rewritten world (canon's ending: no Gates, and nobody remembers) ──────
	{
		id = "wl_rw_tuesday", era = "rewritten", title = "An Ordinary Tuesday", weight = 5, once = true, tags = { "people", "rewritten" },
		when = { minAge = 14 },
		text = {
			"Nothing happens all day. The bus is on time. Lunch is fine. Someone at work complains about the printer. The news is about a festival. On the way home you have to stop on the pavement for a moment, because for some reason it's all slightly too much.",
			"A completely ordinary day: errands, a phone call, the washing. In the evening you sit by the window with tea and watch the street go about its business, and feel, for no reason you could explain, very lucky.",
		},
		codex = "lx_history_rewritten",
		result = { sanity = 4, log = {
			"You stood there until the feeling passed. It was a good feeling. You didn't know what to do with it.",
			"You don't know why you were so moved by a printer complaint. You just were.",
			"An old woman on the bench beside you said, 'Lovely evening.' 'It is,' you said, and meant it more than she could know. More than you could, either.",
		} },
	},
	{
		id = "wl_rw_look_up", era = "rewritten", title = "Looking Up", weight = 4, once = true, tags = { "people", "rewritten", "strange" },
		when = { minAge = 14 },
		text = "You catch yourself on a street corner, stopped dead, looking up at the sky, scanning it, the way you'd scan a road before crossing. There's nothing there. A man waiting for the lights follows your gaze, sees nothing, and looks at you curiously.",
		codex = "lx_history_rewritten",
		choices = {
			{ label = "Say you thought you saw a bird", result = { charisma = 1, log = "'Big one?' he said. 'Very,' you said. He looked up again, hopefully, all the way across the crossing." } },
			{ label = "Keep looking a little longer", result = { sanity = 2, willpower = 1, log = "You looked until the lights changed twice. It was only sky. It was all sky. You walked home feeling lighter, and not knowing why you'd been heavy." } },
		},
	},
	{
		id = "wl_rw_fire_drill", era = "rewritten", title = "The Fire Drill", weight = 4, once = true, tags = { "people", "rewritten" },
		when = { minAge = 16, anyCareer = true },
		text = "Your workplace has a fire drill. While everyone else is grumbling and looking for their coats, you're already at the stairwell, counting heads, holding the door, checking on the colleague who uses a crutch, without having decided to do any of it.",
		codex = "lx_history_rewritten",
		choices = {
			{ label = "Shrug it off", result = { charisma = 1, log = "'You've done this before,' said the fire warden, impressed. 'Have I?' you said, and genuinely didn't know." } },
			{ label = "Volunteer to be the fire warden", result = { charisma = 2, willpower = 1, log = "They gave you the vest. You're very good at it. Nobody can work out where you learned." } },
		},
	},
	{
		id = "wl_rw_park_bench", era = "rewritten", title = "The Patch of Grass", weight = 3, once = true, tags = { "people", "rewritten", "strange" },
		when = { minAge = 14 },
		text = "There's a patch of grass in the park you always walk round, never across. You've never thought about it. Today a child runs straight across it, laughing, chasing a ball, and you find you've taken a step towards them before you know what you're doing.",
		codex = "lx_history_rewritten",
		choices = {
			{ label = "Walk across it yourself", result = { sanity = 3, willpower = 1, log = "You walked across it. It was grass. The child's ball rolled to your feet and you threw it back. You've walked across it every day since." } },
			{ label = "Sit on the bench beside it", result = { sanity = 2, log = "You sat there an hour. It was a lovely patch of grass, very ordinary, with daisies. You still walk round it. You don't mind not knowing why." } },
		},
	},
	{
		id = "wl_rw_boring_news", era = "rewritten", title = "The News", weight = 4, once = true, tags = { "people", "rewritten" },
		when = { minAge = 12 },
		text = {
			"The evening news leads with a traffic jam, then a festival, then a long item about a panda. You watch the whole thing, every minute, unreasonably happy.",
			"Tonight's top story is a delayed train. The second is the weather. You turn the sound up to hear about the weather.",
		},
		codex = "lx_history_rewritten",
		result = { sanity = 3, log = {
			"You laughed at the panda until you had to wipe your eyes. Your household looked at you as if you'd gone strange. You might have.",
			"Rain tomorrow. Just rain. You went to bed smiling.",
		} },
	},
	{
		id = "wl_rw_neighbours_door", era = "rewritten", title = "Everyone Says Goodbye", weight = 3, once = true, tags = { "people", "rewritten" },
		when = { minAge = 16 },
		text = "You've noticed you do something nobody else in your building does: every time someone in your household leaves the flat, you say goodbye properly, out loud, all the way to the door. Your neighbour has noticed too. She asks you about it on the stairs.",
		codex = "lx_life_households",
		choices = {
			{ label = "Say you just like to", result = { charisma = 1, sanity = 2, log = "She started doing it too. Then her son did. By the end of the year half the building was saying goodbye on the stairs like it mattered. It does." } },
			{ label = "Say you don't know why", result = { sanity = 1, willpower = 1, log = "'Feels like something you learned,' she said. 'From somewhere.' You agreed. You have no idea where." } },
		},
	},
	-- ── the kept world line (NOT canon) ─────────────────────────────────────────
	{
		id = "wl_kp_rebuild", era = "kept", title = "Rebuilding", weight = 5, once = true, tags = { "people" },
		when = { minAge = 14, maxYear = 18 },
		text = "After the war, the city is rebuilding, street by street. Volunteers are clearing rubble on weekends with wheelbarrows and gloves the city hands out at the town hall. Somebody has painted on a hoarding, in letters three metres high: WE'RE STILL HERE.",
		codex = "lx_history_kept",
		choices = {
			{ label = "Clear rubble every weekend", result = { strength = 2, charisma = 1, sanity = 3, log = "Every weekend for a year. Your street went back up, wall by wall. You put your hand on the new bricks of the bakery the day it reopened." } },
			{ label = "Cook for the volunteers", result = { charisma = 2, sanity = 2, log = "You fed forty people every Saturday from a folding table. They called you the canteen. It's still your nickname on the street." } },
		},
	},
	{
		id = "wl_kp_new_s_rank", era = "kept", title = "A New Name", weight = 4, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 15 },
		text = "The Association registers a new S-rank Hunter, the first in years, a quiet woman from a small city in the south nobody had heard of yesterday. There are cameras outside her mother's shop. Her mother is giving them all tea.",
		codex = "lx_history_kept",
		choices = {
			{ label = "Watch the interview", result = { sanity = 2, log = "'I'd like to keep working at the shop on Saturdays,' she told the cameras. Everyone in the country laughed, kindly. She did, apparently. For a while." } },
			{ label = "Wonder what it's like", result = { intelligence = 1, willpower = 1, log = "You thought about the cameras outside the shop, and the guild cars, and decided you wouldn't swap. Then you thought about it again at night." } },
		},
	},
	{
		id = "wl_kp_war_memorial", era = "kept", title = "The War Memorial", weight = 4, once = true, tags = { "people" },
		when = { minAge = 12, minYear = 14, flags = { "monarch_war" } },
		text = "The city unveils the war memorial: not a wall of names, there are too many, but a wide plaza of white stones, one for every street that lost someone, each with the street's name on it. People wander through it looking for their own street.",
		codex = "lx_history_memorials",
		choices = {
			{ label = "Find your street's stone", result = { sanity = -1, willpower = 2, log = "It was there, between the bakery's street and the school's. Someone had already left a crystal on it. You left one beside it." } },
			{ label = "Stand at the edge and watch people find theirs", result = { sanity = 1, charisma = 1, log = "A boy found his and shouted for his grandmother. She came very slowly and sat down on the stone, and he sat beside her, and they stayed there until it got dark." } },
		},
	},
	{
		id = "wl_kp_quiet_year", era = "kept", title = "The First Quiet Year", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 16 },
		text = "For the first year since the war, the Gates are back to what people still call normal: a few a month, measured, raided, closed. The news has stopped running the counter. Children are allowed to walk to school on their own again. Everybody is waiting for something worse, and it doesn't come.",
		codex = "lx_history_kept",
		result = { sanity = 5, log = "By the end of the year people had started complaining about ordinary things again: the bus, the rent, the neighbours' music. It was the best sign anybody could think of." },
	},
	{
		id = "wl_kp_textbook", era = "kept", title = "History Class", weight = 3, once = true, tags = { "people" },
		when = { minAge = 30, minYear = 28, hasRelation = "child" },
		text = "{child}'s history textbook has a chapter on the war. It's four pages long. There's a map with arrows, a list of dates and a photograph of a famous Hunter, and none of it is what it was like. {child} wants help with the homework.",
		codex = "lx_history_kept",
		choices = {
			{ label = "Tell them what it was like", result = { charisma = 1, sanity = -1, willpower = 1, log = "You told them about the queue for bread and the stairwell and the night the phones went. They wrote it all down. Their teacher gave them full marks and wrote, at the bottom, 'Thank you for this.'" } },
			{ label = "Help them learn the dates", result = { intelligence = 1, log = "They learned the dates. They got the marks. You wondered, afterwards, whether that's how it starts: a war becoming four pages and a map." } },
		},
	},
	{
		id = "wl_kp_charter", era = "kept", title = "The New Charter", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 14 },
		text = "After the war the Association is being re-founded under a new charter, and for the first time it's asking the public: what should change? There are meetings in every school hall. Yours is packed. A porter stands up first.",
		codex = "lx_history_kept",
		choices = {
			{ label = "Speak about the porters' pay", result = { charisma = 2, log = "You said what the porter had said, louder, with numbers. The new charter has a minimum day rate in it, clause nine. You read clause nine sometimes, just to see it there." } },
			{ label = "Speak about warnings for ordinary people", result = { intelligence = 1, charisma = 1, log = "You talked about the night the phones went and how nobody knew anything. The new charter has a public warning rule in it. It isn't perfect. It's there." } },
			{ label = "Listen", result = { sanity = 1, log = "You listened for three hours. Everybody wanted something different, and everybody wanted the same thing: to be told the truth sooner." } },
		},
	},
	{
		id = "wl_kp_children_play", era = "kept", title = "Children Who Never Saw It", weight = 3, once = true, tags = { "people" },
		when = { minAge = 25, minYear = 25 },
		text = "In the park, children who were born after the war are playing a game you don't recognise. It isn't Hunters and Gates any more. It's something about rebuilding: one child is a wall and the others have to put her back together. They're laughing.",
		codex = "lx_history_kept",
		result = { sanity = 4, log = "You watched them for a long time. Nobody was the Gate. You hadn't realised how long you'd been waiting for a game where nobody was the Gate." },
	},
})
