--[[
	THE WORLD: WORK AND MONEY (ORIGINAL GAME CONTENT). Every job changed a little when the Gates
	came: a card for each career where the Gates touch the work, and the economy everyone lives
	in (Gate days, hazard clauses, the price of crystals, the heating bill, the grey market).

	Built with Events/Npc_Kit.luau's Kit.world.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	{
		id = "wl_wk_gate_day", title = "A Gate Day", weight = 3, cooldown = 5, tags = { "people" },
		when = { minAge = 18, minYear = 2, anyCareer = true },
		text = {
			"The city has shut for the day: two Gates across the river and a break in the north, every bus off, every office told to stay home. A 'Gate day'. The question at every kitchen table in the city is the same: does work pay for it?",
			"The emergency alert says all non-essential workers stay home until further notice. By ten in the morning your work chat has three hundred messages, none of them about work, all of them about whether today counts as holiday.",
		},
		codex = "lx_life_work",
		choices = {
			{ label = "Spend it properly at home", result = { sanity = 4, log = { "You cooked, slept, read and watched the news with the sound off. You felt guilty about enjoying it, and enjoyed it anyway.", "You did nothing at all, beautifully. The city was so quiet you could hear birds." } } },
			{ label = "Check your contract", result = { intelligence = 1, money = 1, log = { "Clause 14b: a declared Gate day is paid. You pointed this out to payroll politely, in writing. They paid.", "It was there in small print: paid, if declared. You forwarded it to the whole office, and became briefly the most popular person in the building." } } },
			{ label = "Check on the people who live alone", result = { charisma = 1, sanity = 2, log = { "You knocked on four doors. Three people were fine. One was not fine, and was very glad of the company and the soup.", "You phoned round everyone you knew who lived alone. It took the whole morning. It was the most useful morning of the year." } } },
		},
	},
	{
		id = "wl_wk_hazard_clause", title = "The Hazard Clause", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 2, anyCareer = true },
		text = "Your new contract has a whole page you've never seen before: GATE PROVISIONS. What happens to your pay if your workplace is inside a cordon. What happens if you're 'unable to attend due to mana activity'. Whether the company is responsible if a Gate opens in the lift. You're supposed to sign it by Friday.",
		choices = {
			{ label = "Read every word", clash = chk("intelligence", 2, 4, 3, "Six paragraphs of legal language"),
				win = { intelligence = 2, money = 1, log = "Paragraph four said the company could dock pay for a cordon you were inside. You crossed it out, initialled it and handed it back. Nobody said a word. Your pay went up slightly with the next review." },
				lose = { log = "You read it twice and understood about half. You signed anyway. Everyone does." } },
			{ label = "Ask a colleague what they did", result = { charisma = 1, log = "'Signed it,' said the woman at the next desk. 'Then I bought insurance.' She showed you the policy. You bought the same one." } },
			{ label = "Sign it", result = { log = "You signed. It went in a drawer. You hope you never have to read it again." } },
		},
	},
	{
		id = "wl_wk_crystal_slump", title = "Crystal Prices", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS },
		text = {
			"A big guild has cleared an A-rank Gate with a crystal vein the size of a train carriage, and the price of mana crystals has fallen by a third overnight. Every Hunter's next pay packet just got smaller, and the guild that cleared it is on every front page, beaming.",
			"Crystal prices have dropped: a run of big clears all over the country, the market's flooded, and the Association's buy rate is down again. In the canteen by the branch, nobody is ordering the expensive soup.",
		},
		codex = "lx_orgs_economics",
		choices = {
			{ label = "Take the extra raids to make it up", result = { money = { 1, 3 }, vitality = -2, sanity = -1, log = { "You did two extra raids a month until prices came back. You were tired all the time, and solvent.", "Extra raids, smaller crystals, longer days. Prices recovered in the spring. Your knees didn't, entirely." } } },
			{ label = "Hold your crystals until prices recover", result = { intelligence = 1, money = { 0, 4 }, log = { "You kept your share in a locker for three months and sold when the price came back. It was worth it, barely.", "You held. Prices came back slower than you'd hoped. You learned more about patience than about markets." } } },
			{ label = "Shrug: the Gates will keep coming", result = { sanity = 1, log = { "They did. Prices came back. They always do.", "You'd been through three slumps. You knew how this went." } } },
		},
	},
	{
		id = "wl_wk_porter_walkout", title = "The Porters' Walkout", weight = 3, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 3 },
		text = "The porters have walked out on a big guild that's three months behind on their day rates. There's a picket line at the guild tower's door: thirty porters with flasks and placards, PAY THE PEOPLE WHO CARRY YOU, and a news van, and the guild's raid team trying to look as if they hadn't noticed.",
		codex = "lx_hunter_porters",
		choices = {
			{ label = "Bring the picket line food", result = { charisma = 2, sanity = 2, money = -1, log = "You brought a crate of kimbap. A porter with a moustache like a broom made a speech about solidarity with his mouth full. The guild paid in nine days." } },
			{ label = "Ask both sides what happened", result = { intelligence = 2, log = "The guild's spokesman said it was a cash-flow issue. The porters said it was the third cash-flow issue this year. You believed the porters, mostly because of the spreadsheet one of them had." } },
			{ label = "Walk past", result = { log = "You walked past. The porter with the broom moustache wished you a good day anyway." } },
		},
	},
	{
		id = "wl_wk_office_shelter", title = "The Shelter Floor", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, career = { "office", "researcher", "assoc_staff" } },
		text = "Your office tower runs its annual shelter drill: everyone down eleven floors of stairs to the reinforced level, in order, by department. Your department's fire warden, appointed because nobody else volunteered, has a clipboard, a vest and an expression of total panic.",
		choices = {
			{ label = "Help the warden", result = { charisma = 2, log = "You took the back of the line and she took the front, and between you nobody went the wrong way. Next year you were the warden. You have the vest." } },
			{ label = "Time how long it takes", result = { intelligence = 1, log = "Eighteen minutes. The Association's guidance is six. You wrote a memo. It's been forwarded nine times and nothing has changed." } },
			{ label = "Notice who doesn't come down", result = { willpower = 1, sanity = -1, log = "Two directors stayed upstairs on a call. Nobody said anything. You thought about it every time you took the stairs for a year." } },
		},
	},
	{
		id = "wl_wk_foundation_dust", title = "The Foundation Pit", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 5, career = "construction" },
		text = "Digging the foundations for a new block, your crew hits a seam of sparkling grey dust: a Gate opened on this lot four years ago, and the raid's crystals left their dust in the soil. The site manager wants it kept quiet. The surveyor wants it reported. Everyone else wants to go home.",
		codex = "lx_gates_scars",
		choices = {
			{ label = "Report it to the Association", result = { charisma = 1, intelligence = 1, log = "They sent a technician, who measured it, declared it harmless, took a sample and left. The site manager didn't speak to you for a week, then bought the whole crew lunch." } },
			{ label = "Keep digging", result = { money = 1, log = "You kept digging. The dust got in everything for a month. The block went up on schedule. People live there now and say it's lovely." } },
			{ label = "Fill a jar for yourself", result = { sanity = 1, log = "It never glowed. It looks, on the shelf, like a jar of stars that have gone out." } },
		},
	},
	{
		id = "wl_wk_regular_gone", title = "The Regular", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, career = "shop" },
		text = "A Hunter who came into the shop every Thursday for three years (a C-rank Tanker, always the same order, always a joke about his shield) has stopped coming. It's been five Thursdays.",
		choices = {
			{ label = "Ask around at the branch", clash = chk("luck", 1, 4, 2, "Five Thursdays"),
				win = { sanity = 4, charisma = 1, log = "He'd broken his leg in a C-rank collapse and been in hospital a month. The next Thursday he was back on crutches, with the same order and a new joke about the crutches." },
				lose = { sanity = -4, willpower = 1, log = "A clerk at the branch told you, gently, that his licence had been brought in to be cancelled. You put his order on the counter the next Thursday anyway, and gave it to the first porter who came in." } },
			{ label = "Keep his usual ready on Thursdays", result = { sanity = 1, log = "You kept it ready for two months. Then, one Thursday, he came in, thinner, with a stick, and saw it on the counter, and had to sit down for a minute." } },
		},
	},
	{
		id = "wl_wk_tape_duty", title = "Tape Duty", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 2, career = "police" },
		text = "Nine hours on a cordon outside a B-rank Gate, holding tape and repeating PLEASE STAY BACK to people who are, mostly, already back. It's raining. Your feet have gone. A small girl on the other side of the tape has been drawing you, very carefully, for an hour.",
		choices = {
			{ label = "Ask to see the drawing", result = { sanity = 4, charisma = 1, log = "It was you, with a cape and a sword, holding back a monster with one hand. Her mother tore it out and gave it to you. It's in your locker. It will always be in your locker." } },
			{ label = "Stay professional", result = { willpower = 1, log = "You stayed professional for nine hours. When the raid came out, filthy and laughing, the girl held the drawing up to the window so you could see it as they drove her away." } },
		},
	},
	{
		id = "wl_wk_ambulance_wait", title = "The Waiting Ambulance", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 2, career = "paramedic" },
		text = "All night at a cordon, parked fifty metres from an A-rank Gate, with the engine running, the back doors open and every piece of kit you have laid out. The raid has been inside for seven hours. You and your partner have run out of things to say and started reading the kit labels aloud.",
		choices = {
			{ label = "Keep watch on the Gate", result = { willpower = 2, sanity = -1, log = "At five in the morning they came out, all of them, walking, and the raid leader looked at your ambulance and laughed with relief and waved you off. You drove back with the siren off and the windows down." } },
			{ label = "Share the night's noodles with the crew", result = { charisma = 1, sanity = 3, log = "The fire crew and the police and the two of you ate cup noodles on the kerb at three in the morning. Nobody was hurt that night. It was one of the best nights of the job." } },
		},
	},
	{
		id = "wl_wk_contained", title = "The Word 'Contained'", weight = 4, once = true, tags = { "people" },
		when = { minAge = 21, minYear = 3, career = "reporter" },
		text = "The Association's bulletin about last night's break says the incident was 'contained'. You were there. It was contained in the sense that it eventually stopped. Your editor wants the bulletin's word in the headline, because the Association is the source and the Association buys advertising.",
		codex = "lx_life_press",
		choices = {
			{ label = "Write what you saw", clash = chk("charisma", 2, 5, 3, "An editor with a budget"),
				win = { charisma = 2, intelligence = 1, log = "BREAK SPREAD FOUR BLOCKS BEFORE RESPONSE, said the headline. The Association's press office rang your editor. Your editor, to your astonishment, defended you." },
				lose = { sanity = -2, log = "The headline said CONTAINED. Your story underneath said what you saw, in paragraph nine. Some people read paragraph nine. You know because they wrote to you." } },
			{ label = "Use their word, in quotation marks", result = { intelligence = 1, log = "'CONTAINED': ASSOCIATION, said the headline. Everybody who read it knew exactly what the quotation marks meant." } },
			{ label = "Use their word", result = { money = 1, sanity = -2, log = "You used it. Your editor was pleased. You weren't." } },
		},
	},
	{
		id = "wl_wk_reading_drift", title = "Reading Drift", weight = 4, once = true, tags = { "people" },
		when = { minAge = 22, minYear = 4, career = "researcher" },
		text = "Your data on five thousand Gate readings shows something odd: in their first three hours, most Gates read slightly higher every hour. Not much. Enough that a Gate measured early and raided late could be a rank harder than its listing. You've checked it four times.",
		codex = "lx_gates_science",
		choices = {
			{ label = "Publish it carefully", clash = chk("intelligence", 2, 6, 3, "Peer review"),
				win = { intelligence = 3, log = "Two years later the Association changed its rules: a Gate is re-read if a raid goes in more than three hours after the first reading. Your name isn't on the rule. Your paper is in the footnotes." },
				lose = { intelligence = 1, sanity = -2, log = "Reviewers said your sample was biased. They might have been right. You kept collecting readings." } },
			{ label = "Send it straight to the Association", result = { intelligence = 1, log = "A polite acknowledgement came back after six weeks. A year later the rule changed anyway. You'll never know whether it was you." } },
		},
	},
	{
		id = "wl_wk_tonnage", title = "Tonnage", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 2, career = "collection_crew" },
		text = "Collection work is paid by the tonne. Tonight's break left something in the street that nobody on the crew has seen before: a long, armoured, many-legged thing, still faintly warm, with a crystal in its forehead the size of a fist. The supervisor wants it cut up and loaded in an hour.",
		codex = "lx_life_collection",
		choices = {
			{ label = "Sketch it before it's loaded", result = { intelligence = 2, log = "You drew it in your notebook, carefully, every plate and leg. A researcher from the university paid you for the sketch the next month. Collection crews see more monsters than anyone. Nobody ever asks them." } },
			{ label = "Get it loaded and get paid", result = { money = { 1, 2 }, strength = 1, log = "Two tonnes, a bonus for the crystal, and a long hot shower. You slept until noon." } },
			{ label = "Ask the old hands what it is", result = { charisma = 1, log = "Nobody knew. The oldest of them, a woman who'd been on the crews since the first year, said, 'Every year there's a new one. Every year.'" } },
		},
	},
	{
		id = "wl_wk_counter_six", title = "Counter Six", weight = 4, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, career = { "assoc_staff", "assoc_surveillance" } },
		text = "It's your turn on counter six, the one with no sign: the counter people come to when someone didn't come back. Your first visitor of the morning is a teenage boy in a school uniform, holding his father's licence in both hands.",
		codex = "lx_orgs_branches",
		choices = {
			{ label = "Do the paperwork slowly and kindly", result = { charisma = 2, sanity = -3, log = "You did every form with him, explaining each one, and made him a cup of tea, and walked him to the door. At lunch you sat in the stairwell for a while. Everybody on counter six does, sometimes." } },
			{ label = "Find out about the survivor's stipend for him", result = { intelligence = 1, sanity = -1, log = "His father had been on a sanctioned raid. The stipend would cover school. You made sure the forms were filed that day, and checked on them every week until it came through." } },
		},
	},
	{
		id = "wl_wk_interview", title = "The Gate Question", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, maxAge = 40, minYear = 4 },
		text = "Job interview, final round. Three people in suits. The last question is apparently standard now: 'A Gate opens in this office during a meeting. What do you do?'",
		choices = {
			{ label = "Talk them through the drill", result = { intelligence = 1, charisma = 1, log = "Shelter route, headcount, the colleague who uses a wheelchair, the lift that mustn't be used. One of them wrote something down and underlined it. You got the job." } },
			{ label = "Say you'd hold the door for everyone", result = { charisma = 2, log = "'And then?' said the one in the middle. 'Then I'd go through it last,' you said. She smiled. You got the job, or something like it." } },
			{ label = "Say you'd run", result = { sanity = 1, log = "There was a pause, and then the oldest of them laughed and said, 'Honest. Good.' You didn't get the job, but you got a very kind email." } },
		},
	},
	{
		id = "wl_wk_rented_licence", title = "Weekend Porter", weight = 3, once = true, tags = { "people", "crime" },
		when = { minAge = 19, maxAge = 45, minYear = 3, form = "human" },
		text = "A man at the night market offers you weekend work as a porter on a D-rank raid. Good money, cash, no questions. You're not awakened, you say. That's fine, he says: he has a licence you can 'borrow'. You'd be carrying crates into a Gate on someone else's name, with no insurance at all.",
		codex = "lx_orgs_black_market",
		choices = {
			{ label = "Refuse", result = { willpower = 1, log = "You said no. He shrugged and moved on to the next table. You saw his raid on the news three weeks later. The porters were fine. You were glad you hadn't been one." } },
			{ label = "Do it, once", clash = chk("agility", 2, 5, 3, "A D-rank Gate, unawakened"),
				win = { money = { 3, 5 }, sanity = -2, log = "You carried crates for nine hours in the dark and came out with cash and an ache in your back and a new respect for porters. You never did it again." },
				lose = { vitality = { -16, -6 }, money = 1, sanity = -4, log = "A crate slipped on the cave stairs and so did you. Nobody from the raid stayed with you; they couldn't, on paper you weren't there. You got home on your own. You never told anyone." } },
			{ label = "Report him to the Surveillance Team", result = { charisma = 1, intelligence = 1, log = "The Team took your statement. Six weeks later the man had gone from the market, and so had a lot of borrowed licences." } },
		},
	},
	{
		id = "wl_wk_heating_bill", title = "The Heating Bill", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 20, minYear = 4 },
		text = {
			"The winter heating bill is higher than last year's, and the leaflet with it explains, cheerfully, that this is because there were fewer Gates. Fewer Gates, fewer crystals cleared, fewer crystals in the grid.",
			"Your electricity bill has a new line on it: CRYSTAL SUPPLY ADJUSTMENT. It went up because the autumn was quiet. You're being charged, effectively, for nobody getting hurt.",
		},
		codex = "lx_life_energy",
		result = { money = -1, sanity = -1, log = {
			"You paid it, and put on a jumper, and felt like a very strange kind of citizen.",
			"You paid. Your neighbour said she'd rather be cold than have a Gate in the street. Then the radiator clanked and she wasn't sure.",
			"You paid it and grumbled about it and then felt bad about grumbling, which is the usual sequence.",
		} },
	},
	{
		id = "wl_wk_crystal_fund", title = "The Crystal Fund", weight = 2, once = true, tags = { "people" }, lucky = true,
		when = { minAge = 24, minYear = 4, min = { money = 6 } },
		text = "A colleague is very excited about a crystal fund: it invests in guilds' future raid takes, pays out every quarter, and has gone up every year since it started. He shows you a graph. The graph only goes up. That's what worries you about it.",
		choices = {
			{ label = "Put a little in", clash = chk("luck", 2, 5, 3, "The crystal market"),
				win = { money = { 3, 6 }, log = "It did well, for two years, and you took your money out just before a run of misread Gates sent it down by half. Your colleague didn't." },
				lose = { money = { -5, -3 }, sanity = -2, log = "Three big raids failed in one quarter. The fund lost forty percent. Your colleague bought you lunch, by way of apology, and didn't mention it again." } },
			{ label = "Ask who runs it", result = { intelligence = 2, log = "A guild's own finance office, it turned out, which meant it was a guild selling shares in its own future. You kept your money in the bank. The bank's rate was boring and it stayed boring." } },
		},
	},
	{
		id = "wl_wk_internship", title = "The Guild Internship", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, maxAge = 20, minYear = 3 },
		text = "You've landed a summer internship in a mid-size guild's office: filing raid reports, scanning crystal receipts and fetching coffee for people in armour. The reports are supposed to be dull. They are mostly dull. Some of them, you notice, are not.",
		choices = {
			{ label = "Read every report you file", result = { intelligence = 2, log = "You learned more about Gates that summer than in all your years at school. You also learned which raid leader always came back with everyone, and why." } },
			{ label = "Make friends with the porters", result = { charisma = 2, log = "The porters adopted you. By August you knew everyone's children's names and were being given the good biscuits." } },
			{ label = "Notice the report that doesn't add up", clash = chk("intelligence", 2, 5, 3, "A report someone has edited"),
				win = { intelligence = 2, willpower = 1, log = "The crystal tally on one raid was a third lower than the porters' own count. You showed the office manager. She went very still and said, 'Thank you. Leave it with me.' The guild's quartermaster left in September." },
				lose = { log = "You thought something was wrong, but you couldn't say what. You've wondered since." } },
		},
	},
	{
		id = "wl_wk_translator", title = "Translating at the Branch", weight = 2, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 4, min = { intelligence = 25 } },
		text = "At the Association branch, a foreign Hunter on an exchange is trying to file an injury claim at a counter where nobody speaks her language, and she's getting louder and the clerk's getting quieter. You speak enough of it to help.",
		codex = "lx_orgs_international",
		choices = {
			{ label = "Translate the whole claim", result = { charisma = 2, intelligence = 1, log = "It took an hour. The clerk thanked you; the Hunter hugged you, which was like being hugged by a door. She sent you a postcard from home the following year." } },
			{ label = "Write down the key words for both of them", result = { intelligence = 1, log = "You wrote out twenty words on the back of a form, both languages. The clerk taped it to the counter. It's still there, laminated now." } },
		},
	},
	{
		id = "wl_wk_hunter_tax", title = "Tax Season", weight = 3, once = true, tags = { "people" },
		when = { minAge = 19, minYear = 3, form = HUNTERS, flags = { "licensed" } },
		text = "Hunter tax returns are due. Raid shares, crystal sales, loot sold at auction, a retainer, injury payouts (which are exempt, unless they aren't), and a whole schedule for 'mana-derived income'. The form is forty pages. The guidance is sixty.",
		choices = {
			{ label = "Do it yourself, properly", clash = chk("intelligence", 2, 5, 3, "Forty pages of form"),
				win = { intelligence = 2, money = { 1, 3 }, log = "You found two allowances nobody had told you about, and a refund that paid for a new pair of boots." },
				lose = { money = { -2, -1 }, sanity = -1, log = "You got schedule nine wrong and paid a small fine and a large amount of embarrassment." } },
			{ label = "Pay an accountant who does Hunters", result = { money = -1, sanity = 2, log = "She had a whole wall of Hunter clients' licences, framed, as if they were diplomas. She did it in an afternoon and found you a refund." } },
		},
	},
	{
		id = "wl_wk_sponsorship", title = "A Sponsorship Offer", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, maxAge = 45, minYear = 4, form = { "hunter_c", "hunter_b", "hunter_a", "hunter_s" } },
		text = "A noodle brand wants your face on its packaging for a year: you, in armour, holding a bowl, under the words FUEL FOR THE GATES. The money is real. The photograph would be on every supermarket shelf in the country.",
		codex = "lx_hunter_fame",
		choices = {
			{ label = "Take it", result = { money = { 4, 8 }, charisma = 2, sanity = -1, log = "You were on every shelf in the country for a year. Children recognised you in the street. A man at a petrol station asked you to sign a packet. You signed it." } },
			{ label = "Take it, for the porters' fund", result = { money = { 1, 2 }, charisma = 3, log = "You gave half of it to the porters' association. The noodle brand made a second advert about that. You hated it. It raised a lot of money." } },
			{ label = "Decline", result = { willpower = 1, log = "You declined. A rival took it. Every time you went to the supermarket for a year, there they were, holding a bowl, looking very slightly ashamed." } },
		},
	},
	{
		id = "wl_wk_moving_south", title = "The Office Moves", weight = 2, once = true, tags = { "people" },
		when = { minAge = 22, minYear = 5, anyCareer = true },
		text = "Your company is moving its whole office out of the district: too many Gates nearby, the insurer says, and the premium has tripled. The new office is ninety minutes away by bus, in a business park with fewer Gates, fewer restaurants and fewer reasons to live.",
		choices = {
			{ label = "Do the commute", result = { money = 1, sanity = -2, log = "Three hours a day on a bus. You read eleven books that year. You'd rather have had the time." } },
			{ label = "Ask to work from home", clash = chk("charisma", 2, 5, 3, "A manager who likes to see faces"),
				win = { sanity = 3, log = "She said yes, for three days a week. You've never been so productive or so close to your own kitchen." },
				lose = { sanity = -1, log = "She said no. You did the commute, and looked at the job listings on the bus." } },
		},
	},
	{
		id = "wl_wk_retirement", title = "The Retirement Speech", weight = 2, once = true, tags = { "people" },
		when = { minAge = 28, minYear = 6, anyCareer = true },
		text = "The oldest person at your work is retiring after thirty-one years. In the speech she says something nobody expected: that she started the week before the first Gates, and that in all the years since, the job has never once been the same job two days running.",
		choices = {
			{ label = "Ask her what changed most", result = { intelligence = 1, charisma = 1, log = "'Everyone says goodbye properly now,' she said. 'Every evening. Before, people just left.'" } },
			{ label = "Raise a glass of barley tea", result = { sanity = 2, log = "Forty people raised paper cups of barley tea in a meeting room, and she cried, and pretended it was the tea." } },
		},
	},
	{
		id = "wl_wk_guild_receptionist", title = "Front Desk", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, career = { "guild_hunter", "elite_guild" } },
		text = "The guild's receptionist has worked the front desk since the guild was a rented room. She knows every Hunter's coffee, every porter's birthday and every raid's call sign, and she writes everyone's name on a whiteboard when they go into a Gate and rubs it off when they come back out.",
		choices = {
			{ label = "Thank her after a bad raid", result = { charisma = 1, sanity = 3, log = "She came round the desk and held both your hands and said, 'I rubbed it off.' That was all. It was enough." } },
			{ label = "Ask about the names she never rubbed off", result = { sanity = -2, willpower = 1, log = "She keeps them in a notebook, in pencil, with the date. 'Somebody should,' she said, 'who isn't the Association.'" } },
		},
	},
})
