--[[
	DAYS: GROWING UP (BitLeveling, ORIGINAL GAME CONTENT). The small things that make a childhood
	in a city with Gates: school trips, sports days, a first phone, the kid next door, the year
	everyone wants to be a Hunter. Then the teen years: part-time jobs, the exam, first crushes,
	and the first time a Hunter's world comes close.

	Nobody under 13 is ever in danger here, and no child is ever hurt: the young cards are about
	people, school and wonder. Built with Events/Npc_Kit.luau (Kit.world): era "gates" (the
	default) has a "(non-canon)" twin for the kept world line; "any" has no Gates in its words.
	Every name here is the game's own.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check

return K.worlds({
	-- ── childhood (5..12): no danger, ever ──────────────────────────────────
	{
		id = "dy_kid_sports_day", title = "Sports Day", weight = 4, once = true, tags = { "school" }, era = "any",
		when = { minAge = 6, maxAge = 11 },
		text = {
			"It's sports day. The whole school is out on the field in coloured bibs, and your class has put you in the relay. The last leg.",
			"Sports day, and the teachers have painted lanes on the grass. Your team needs one more runner for the relay, and everyone is looking at you.",
		},
		choices = {
			{ label = "Run as fast as you can", clash = chk("agility", 2, 4, 2, "the other team's fastest kid"),
				win = { agility = 2, charisma = 1, log = "You crossed the line first, arms up. Your class carried you round the field on their shoulders. For a day, you were famous." },
				lose = { agility = 1, sanity = 1, log = "You came second by a nose. Your team said it was the best race of the day, and they meant it." } },
			{ label = "Cheer for everyone", result = { charisma = 2, log = "You shouted yourself hoarse for every single race. By the end, kids from other classes were cheering with you." } },
			{ label = "Hand out the water", result = { sanity = 1, intelligence = 1, log = "Somebody had to. The teachers gave you a sticker that said HELPER. You kept it for years." } },
		},
	},
	{
		id = "dy_kid_gate_drawing", title = "Draw a Hunter", weight = 4, once = true, tags = { "school" },
		when = { minAge = 6, maxAge = 10, minYear = 2 },
		text = {
			"Your class has to draw 'a Hunter' for the wall. Half the class draws swords. One boy draws his mum in her hard hat, because she cleans up after the Gates.",
			"Art class: 'Draw a Hunter.' The paper is big and the crayons are new. Everyone else is drawing swords and fire.",
		},
		choices = {
			{ label = "Draw a giant sword", result = { strength = 1, log = "The sword went off the edge of the paper. The teacher pinned it up anyway, with an extra sheet taped on for the tip." } },
			{ label = "Draw someone helping", result = { charisma = 1, sanity = 2, log = "You drew a Hunter carrying an old man's shopping out of a Gate zone. The teacher put it in the middle of the wall." } },
			{ label = "Draw yourself", result = { willpower = 2, log = "You drew yourself with a glowing hand and wrote 'ME, ONE DAY' at the top. You meant it." } },
		},
	},
	{
		id = "dy_kid_lost_tooth", title = "The Wobbly Tooth", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 5, maxAge = 8 },
		text = "Your front tooth has been wobbly for a week. At lunch it finally comes out, right in the middle of a rice ball.",
		choices = {
			{ label = "Put it under your pillow", result = { luck = 1, sanity = 1, log = "In the morning there was a coin and a tiny note in very careful handwriting. You kept the note." } },
			{ label = "Show the whole class", result = { charisma = 1, log = "You were the most interesting person in the room for a whole afternoon." } },
		},
	},
	{
		id = "dy_kid_new_neighbour", title = "The Kid Next Door", weight = 4, once = true, tags = { "people" }, era = "any",
		when = { minAge = 6, maxAge = 11 },
		text = {
			"A moving van pulls up next door. A kid about your age gets out holding a fishbowl with both hands, very carefully, looking scared of everything.",
			"New people move in across the hall. Their kid, Dal-im, stands in the doorway with a skipping rope and doesn't say anything at all.",
		},
		choices = {
			{ label = "Go and say hello", result = { charisma = 2, sanity = 2, setFlags = { "dy_kid_friend_next_door" }, log = "Their name was Dal-im. By the end of the week you had a secret knock and a shared snack drawer." } },
			{ label = "Watch from the window", result = { intelligence = 1, log = "You watched them carry boxes all afternoon. You'd say hello tomorrow. Tomorrow came round a lot." } },
		},
	},
	{
		id = "dy_kid_museum", title = "The Gate Museum Trip", weight = 4, once = true, tags = { "school" },
		when = { minAge = 8, maxAge = 12, minYear = 4 },
		text = "Your class goes on a trip to the new Gate museum. There's a dead E-rank crystal you can touch, a giant model of a monster's skull, and a gift shop full of toy swords.",
		choices = {
			{ label = "Touch the crystal", result = { willpower = 1, sanity = 1, log = "It was cold and smooth and did absolutely nothing. You were still thinking about it on the bus home." } },
			{ label = "Read every sign", result = { intelligence = 2, log = "You read every single sign. The guide asked if you wanted a job when you grew up." } },
			{ label = "Spend it all in the shop", requires = { min = { money = 1 } }, result = { money = -1, charisma = 1, log = "A plastic sword that lit up blue. It broke in a week. Best week ever." } },
		},
	},
	{
		id = "dy_kid_grandparent_story", title = "{grandparent}'s Stories", weight = 4, once = true, tags = { "people", "family" },
		when = { hasRelation = "grandparent", minAge = 5, maxAge = 12 },
		text = "{grandparent} tells you about the world before the Gates: when the sky was only ever sky, and nobody had a siren app on their phone.",
		choices = {
			{ label = "Ask for more stories", result = { relationBond = { kind = "grandparent", amount = 10 }, intelligence = 1, sanity = 2, log = "Every visit, one more story. You learned how to make their soup, too." } },
			{ label = "Say you like it better now", result = { relationBond = { kind = "grandparent", amount = 2 }, willpower = 1, log = "They laughed. 'Every young one says that,' they said, and ruffled your hair." } },
		},
	},
	{
		id = "dy_kid_hunter_visit", title = "A Hunter Comes to School", weight = 4, once = true, tags = { "school" },
		when = { minAge = 7, maxAge = 12, minYear = 3 },
		text = "A real Hunter visits your school: a tall C-rank called Mr. Pyo, with a scar on his chin and a very loud laugh. He answers questions for a whole hour.",
		choices = {
			{ label = "Ask if he's scared", result = { sanity = 2, intelligence = 1, log = "'Every time,' he said. 'Scared means you're paying attention.' Nobody laughed. Everybody remembered it." } },
			{ label = "Ask to hold his gauntlet", result = { strength = 1, log = "It was so heavy you nearly dropped it. He caught it with one finger and winked." } },
			{ label = "Ask how to become one", result = { willpower = 2, log = "'Eat your vegetables and wait till you're twelve,' he said. You ate your vegetables for a month." } },
		},
	},
	{
		id = "dy_kid_rain_day", title = "The Big Rain", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 5, maxAge = 10 },
		text = "It rains so hard that school closes early. The gutters are rivers, and every kid in the street has a paper boat.",
		choices = {
			{ label = "Race paper boats", result = { agility = 1, sanity = 2, log = "Yours went the furthest, all the way to the drain at the bottom of the hill. You cheered until you were soaked." } },
			{ label = "Stay in with a book", result = { intelligence = 2, log = "You read the whole thing with the rain on the window. It was the best afternoon of the year." } },
		},
	},
	{
		id = "dy_kid_piano", title = "Lessons", weight = 3, once = true, tags = { "school" }, era = "any",
		when = { minAge = 7, maxAge = 12 },
		text = "Your family has signed you up for after-school lessons. You get to pick: piano, taekwondo or the coding club.",
		choices = {
			{ label = "Piano", result = { intelligence = 1, sanity = 2, log = "Your hands learned a song before your head did. You can still play it." } },
			{ label = "Taekwondo", result = { strength = 1, agility = 1, log = "Yellow belt by spring. You practised kicks in the kitchen until you broke a cup." } },
			{ label = "Coding club", result = { intelligence = 2, log = "You made a game where a cat jumps over Gates. Your teacher played it twice." } },
		},
	},
	{
		id = "dy_kid_siren_drill", title = "The Siren Drill", weight = 3, once = true, tags = { "school" },
		when = { minAge = 6, maxAge = 12, minYear = 2 },
		text = "Twice a year the whole school practises the Gate drill: walk, don't run, follow your teacher to the basement. Today a little one in your line starts to cry.",
		choices = {
			{ label = "Hold their hand", result = { charisma = 1, sanity = 2, log = "You held their hand all the way down and all the way back up. They waved at you every day after that." } },
			{ label = "Make it a game", result = { charisma = 2, log = "'We're secret agents,' you whispered. 'Very quiet ones.' They stopped crying and started tiptoeing." } },
		},
	},
	-- ── teen years (13..17) ────────────────────────────────────────────────
	{
		id = "dy_teen_part_time", title = "A Part-Time Job", weight = 4, once = true, tags = { "work" }, era = "any",
		when = { minAge = 15, maxAge = 18 },
		text = {
			"The chicken shop on the corner has a sign up: HELP WANTED, EVENINGS. The owner, Mrs. Oh, looks like she hasn't slept in a week.",
			"The convenience store by the station needs someone for weekend nights. The pay is small. The snacks are free if they're out of date.",
		},
		choices = {
			{ label = "Take the job", result = { money = { 1, 3 }, willpower = 1, setFlags = { "dy_teen_had_job" }, log = { "You learned to carry four trays at once and to smile at people who don't smile back.", "Nights, mostly quiet. You did your homework between customers and got better at both." } } },
			{ label = "Keep your evenings free", result = { sanity = 2, log = "Being young only lasts so long. You spent it with your friends." } },
		},
	},
	{
		id = "dy_teen_exam", title = "Exam Season", weight = 4, once = true, tags = { "school" }, era = "any",
		when = { minAge = 14, maxAge = 18 },
		text = {
			"Exam season. The library is full, the cafes are full, and everyone you know looks like they haven't slept.",
			"The big exams are a month away. Your desk is a wall of notes and empty cans.",
		},
		choices = {
			{ label = "Study every night", clash = chk("intelligence", 2, 5, 2, "the hardest paper of the year"),
				win = { intelligence = 3, setFlags = { "dy_teen_top_marks" }, log = { "Top of your year. Your name went up on the board in the hall.", "Better marks than you'd dared to hope. The letter went straight on the fridge at home." } },
				lose = { intelligence = 1, sanity = -2, log = "You did fine. Not great. Fine. You slept for two days straight afterwards." } },
			{ label = "Study with friends", result = { intelligence = 1, charisma = 1, log = "You learned less than you meant to and laughed more than you should have. Worth it." } },
			{ label = "Wing it", result = { sanity = 1, luck = 1, log = "You passed, somehow. Nobody could quite work out how, least of all you." } },
		},
	},
	{
		id = "dy_teen_band", title = "The Band Needs a Drummer", weight = 3, once = true, tags = { "people", "school" }, era = "any",
		when = { minAge = 13, maxAge = 17 },
		text = "Three kids from your year have started a band. They practise in a garage that smells of paint, and they need a drummer for the school festival.",
		choices = {
			{ label = "Learn the drums", clash = chk("agility", 2, 4, 2, "a song with a very fast middle"),
				win = { agility = 1, charisma = 2, sanity = 2, log = "You played the festival. You kept the beat. The whole hall jumped on the fast bit." },
				lose = { charisma = 1, sanity = 2, log = "You lost the beat twice. Nobody cared. You were a band." } },
			{ label = "Be their manager", result = { intelligence = 1, charisma = 1, log = "Posters, a set list and a borrowed amp. They called you the boss. You liked it." } },
			{ label = "Cheer from the front", result = { sanity = 2, log = "Front row, loudest voice. They played your favourite song twice." } },
		},
	},
	{
		id = "dy_teen_rank_friend", title = "Your Friend's Rank", weight = 4, once = true, tags = { "people" },
		when = { minAge = 13, maxAge = 16, minYear = 3 },
		text = "Your best friend from class went for their Rank Day reading and came back a C-rank. Overnight, the whole school wants to sit with them.",
		choices = {
			{ label = "Stay their friend", result = { charisma = 1, sanity = 2, log = "You stayed the one who knew their middle name and their worst joke. They noticed." } },
			{ label = "Ask them to train you", result = { strength = 1, agility = 1, log = "They showed you how they warm up. You couldn't keep up, but you got fitter trying." } },
			{ label = "Feel left behind", result = { willpower = 2, sanity = -2, log = "You smiled for them and went home and lay on your bed for a long time. Then you got up." } },
		},
	},
	{
		id = "dy_teen_school_trip_gate", title = "The Field Trip", weight = 3, once = true, tags = { "school" },
		when = { minAge = 13, maxAge = 17, minYear = 4 },
		text = "Your class visits a closed Gate site with an Association guide. The ground still sparkles where the crystals were dug up. A boy keeps trying to sneak past the tape.",
		choices = {
			{ label = "Stop him", clash = chk("charisma", 2, 4, 2, "a boy who wants a story"),
				win = { charisma = 2, log = "You talked him back behind the tape. The guide gave you a nod you didn't forget." },
				lose = { willpower = 1, log = "He ducked under anyway and got marched back by the guide. He said it was worth it. It wasn't." } },
			{ label = "Ask the guide questions", result = { intelligence = 2, log = "She told you how a Gate closes: from the edges in, like ice. You wrote it all down." } },
		},
	},
	{
		id = "dy_teen_hunter_parttime", title = "Porter Work", weight = 4, once = true, tags = { "work", "hunter" },
		when = { minAge = 16, maxAge = 18, minYear = 3, form = K.HUNTERS },
		text = "A small team posts on the Hunter board: 'Porter wanted for a quiet E-rank. Carry bags, stay at the back, get paid.' You're old enough to sign up.",
		choices = {
			{ label = "Sign up", clash = K.monster(1, 0.7, "A slow E-rank beast at the back", "agility"),
				win = { money = { 1, 3 }, agility = 1, willpower = 1, log = "You carried the bags, kept your head down and dodged the one beast that wandered back. They asked for you again." },
				lose = { vitality = K.hurt(1, 0.5), money = 1, log = "A beast got round the line and knocked you flat. The team's healer patched you up and paid you anyway." } },
			{ label = "Wait till you're older", result = { intelligence = 1, log = "There'd be other Gates. There are always other Gates." } },
		},
	},
})
