--[[
	THE PEOPLE AROUND YOU (ORIGINAL GAME CONTENT). Not friends on the roster, not rivals, not anyone
	with a story of their own: the classmate at the next desk, the co-worker by the microwave, the
	neighbour through the wall, the guildmate who packs the bags. Twelve of them, three small
	moments each, years apart. The first comes by lot; each one then brings the next `gap` years
	later (scheduled, so they really do come back, if the life still fits: still at school, still
	in the job, still in the guild). The third remembers what you chose the first time (a flag
	set by that choice).

	`gates = true` on a person or on one moment says its words need the Gates (a cordon, a
	siren, a guild): it never comes in canon's rewritten world. The others have no Gates in
	their words and come in every world.

	Ids: amb_<who>_1..3. Flags: amb_<who>_1, amb_<who>_2 (the moment happened) and one
	amb_<who>_<word> for the choice the last moment calls back to.

	Built with Events/Npc_Kit.luau's Kit.world (era "all": these happen in any year).
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local GUILD = { "guild_hunter", "elite_guild" }

local out: { any } = {}

-- one person, three moments: { who, weight, gap = { years to the 2nd, years to the 3rd }, gates?, when = { w1, w2, w3 }, { title, text, gates?, choices }, ... }
local function person(d: any)
	for i = 1, 3 do
		local m = d[i]
		local w = table.clone(d.when[i])
		local flags = table.clone(w.flags or {})
		local nots = table.clone(w.notFlags or {})
		if i > 1 then
			table.insert(flags, "amb_" .. d.who .. "_" .. (i - 1))
		end
		-- a moment with Gates in its words never comes in canon's rewritten world; one without
		-- them does (a desk-mate is a desk-mate in every world)
		if (d.gates or m.gates) and not table.find(nots, "world_rewritten") then
			table.insert(nots, "world_rewritten")
		end
		w.flags = if #flags > 0 then flags else nil
		w.notFlags = if #nots > 0 then nots else nil
		local choices = {}
		for _, c in m.choices do
			local r = table.clone(c[2])
			local set = table.clone(r.setFlags or {})
			table.insert(set, "amb_" .. d.who .. "_" .. i)
			r.setFlags = set
			if i < 3 then
				-- whatever you chose, they come back: the next moment, some years on
				r.schedule = { event = "amb_" .. d.who .. "_" .. (i + 1), inYears = d.gap[i] }
			end
			table.insert(choices, { label = c[1], requires = c.requires, result = r })
		end
		for _, e in K.world({
			id = "amb_" .. d.who .. "_" .. i, era = "all", title = m.title, weight = if i == 1 then d.weight else 0, once = true,
			tags = { "people" }, when = w, text = m.text, choices = choices,
		}) do
			table.insert(out, e)
		end
	end
end

-- ── classmates ───────────────────────────────────────────────────────────────

person({
	who = "bada", weight = 10, gap = { 3, 4 },
	when = { { minAge = 7, maxAge = 10 }, { minAge = 10, maxAge = 13 }, { minAge = 14, maxAge = 18 } },
	{
		title = "The Desk-Mate",
		text = "Bada sits next to you and owns nothing. Not a pencil, not a rubber, not, today, a lunch. 'Lend me your blue pen? I'll give it back.' Bada has never given anything back. Bada also shares every sweet he has ever been given, straight down the middle.",
		choices = {
			{ "Lend the pen. Again.", { charisma = 1, setFlags = { "amb_bada_lent" }, log = "You never saw the pen again. At break he split a rice cake with you so exactly that he measured it with a ruler. Your ruler." } },
			{ "Say no, and mean it", { willpower = 1, log = "He nodded, not hurt at all, and asked the girl behind you. She said no too. He wrote the test in crayon and got a seven." } },
		},
	},
	{
		title = "Bada's Box",
		text = "Bada turns up at your desk with a shoebox. Inside: eleven pens, four rubbers, a compass and a glove. 'Mum found my drawer,' he says. 'She says these are other people's.' Three of the pens are yours. One has your name on it in your own writing.",
		choices = {
			{ "Take yours and laugh", { sanity = 2, log = "You took your three pens. He looked so relieved you gave him one back. 'On loan,' you said. You both knew what that meant." } },
			{ "Help him give the rest back", { charisma = 2, sanity = 1, log = "It took all of lunch. Nobody was cross: everyone knew Bada. The glove turned out to be the teacher's. That one, he took back by himself, very slowly." } },
		},
	},
	{
		title = "The Last Day of Term",
		text = "Last day before the long break. Bada is going to a different school across the river. He stands at your desk turning something over in his hands, and for the first time in his life he looks as if he doesn't know how to ask for something.",
		choices = {
			{ "'You still owe me a blue pen.'", { sanity = 3, charisma = 1, log = "He grinned and held out what was in his hand: a new blue pen, still in the wrapper, bought with his own pocket money. 'I kept count,' he said. 'It was nineteen. This is for all of them.'" }, requires = { flags = { "amb_bada_lent" } } },
			{ "Give him your spare pencil case", { charisma = 2, log = "'Start the new school with your own things,' you said. He held it as if it were made of glass. You heard later he lent a pen to somebody on his first day." } },
			{ "Shake hands and wish him luck", { sanity = 1, log = "He shook your hand very formally, the way he'd seen men do it on television. Then he borrowed your rubber, out of habit, and took it across the river." } },
		},
	},
})

person({
	who = "chorong", weight = 10, gap = { 3, 4 },
	when = { { minAge = 8, maxAge = 11 }, { minAge = 11, maxAge = 14 }, { minAge = 14, maxAge = 18 } },
	{
		title = "The Class Monitor",
		text = "Chorong is class monitor and keeps a notebook: who talked, who ran, who fed the class hamster a crisp. You fed the hamster a crisp. She saw. Her pencil is hovering. 'Rules are rules,' she says, but she hasn't written anything yet.",
		choices = {
			{ "Own up before she writes it", { willpower = 1, charisma = 1, setFlags = { "amb_chorong_owned" }, log = "'I did it. Put me down.' She stared, then wrote very small: 'told the truth'. You still had to clean the cage. She helped, and pretended she was only checking your work." } },
			{ "Offer her half your snack to forget it", { sanity = 1, log = "She took the snack, ate it, and wrote your name down anyway. 'That was a second rule,' she said. You had to admire it." } },
		},
	},
	{
		title = "Chorong's Bad Day",
		text = "Chorong has lost the class trip money: the whole envelope. She is standing by the coat pegs, white as paper, notebook shut. Nobody has noticed yet. She notices you noticing. 'Don't,' she says. It isn't clear what she is asking you not to do.",
		choices = {
			{ "Help her search, quietly", { intelligence = 1, sanity = 2, log = "You retraced her whole morning. It was in the hamster's cupboard, under the food. She'd put it down to check his water. She didn't say thank you. She walked you home, though, which she'd never done." } },
			{ "Fetch the teacher", { willpower = 1, log = "The teacher found it in ten minutes and was kind about it. Chorong didn't speak to you for a week, then left a note in your desk: 'It was the right rule. I hated it.'" } },
		},
	},
	{
		title = "The Vote",
		text = "School council vote. Chorong is standing, of course, against a boy who has promised longer breaks and can't deliver them. She's losing. She finds you at the school doors with her notebook, looking as if she'd rather eat it. 'I need someone to say I'm fair.'",
		choices = {
			{ "Tell the hamster story to the class", { charisma = 2, sanity = 2, log = "You told them how you owned up and she wrote 'told the truth' instead of your crime, then cleaned the cage with you. People laughed, then they voted. She won by six. She wrote your name in the notebook, under 'owed'." }, requires = { flags = { "amb_chorong_owned" } } },
			{ "Stand up and say it plainly", { charisma = 2, log = "'She's strict with everyone, and hardest on herself.' It wasn't a clever speech. It was true, and people know true when they hear it. She lost by two votes and said it was the best anyone had done for her." } },
			{ "Say you don't do speeches", { sanity = -1, log = "She nodded as if she'd expected it, and that was worse than if she'd been cross. The break times did not get longer." } },
		},
	},
})

person({
	who = "ujin", weight = 10, gap = { 3, 3 },
	when = { { minAge = 9, maxAge = 12 }, { minAge = 12, maxAge = 15 }, { minAge = 15, maxAge = 18, minYear = 1 } },
	{
		title = "Last One Picked",
		text = "Teams for football. You're picking. There's one boy left against the fence, as there is every week: Ujin, who runs like a folding chair and knows the name of every beetle in the school field. The other side is already groaning on your behalf.",
		choices = {
			{ "Pick him first next time, loudly", { charisma = 2, setFlags = { "amb_ujin_first" }, log = "The next week you called his name before anyone's. He looked behind him to see who you meant. You lost four-nil. He talked about it for a month as if you'd won the cup." } },
			{ "Put him in goal and hope", { sanity = 1, log = "He let in five. He also caught a cricket in the goalmouth and showed it to the striker, who missed an open net from the shock." } },
		},
	},
	{
		title = "Ujin's Notebook",
		text = "Ujin has filled a whole notebook with drawings of bugs, labelled in three colours. Some older boys have it and are reading it out in silly voices by the bike sheds. Ujin is standing very still with his hands in fists, not crying, which is costing him a lot.",
		choices = {
			{ "Walk in and ask for it back", { willpower = 2, vitality = -1, log = "You held your hand out and said nothing. It took a long, long time. One of them gave it back to see what you'd do. You gave it to Ujin and walked off with him, knees like water." } },
			{ "Tell them the drawings are good", { charisma = 2, log = "'That one's a stag beetle. He drew it from memory. Can you?' It's hard to mock something once somebody's said it's good. They got bored. One of them asked Ujin what a stag beetle eats." } },
		},
	},
	{
		title = "The Field Guide", gates = true,
		text = "The Gates have brought new creatures, and the Association has put out a call for anyone who can draw what Hunters describe. Ujin has sent in forty pages. He's waiting for the post and can't sit down. 'They'll want a grown-up,' he says. 'They always want a grown-up.'",
		choices = {
			{ "'I picked you first. So will they.'", { sanity = 3, charisma = 1, log = "He laughed for the first time that week. The letter came on the Friday: a card, a desk and a small wage for after school. He put your name down as his reference. Under 'relationship' he wrote 'team'." }, requires = { flags = { "amb_ujin_first" } } },
			{ "Wait for the post with him", { sanity = 2, log = "You sat on his step for three afternoons. The letter said yes. He read it four times, then made you read it, in case he had it wrong." } },
			{ "Tell him not to get his hopes up", { intelligence = 1, sanity = -1, log = "'I know,' he said. 'I only have the one, though.' The letter said yes. He didn't tell you for a week." } },
		},
	},
})

-- ── co-workers ───────────────────────────────────────────────────────────────

person({
	who = "mansik", weight = 6, gap = { 3, 4 },
	when = {
		{ minAge = 19, form = "human", anyCareer = true },
		{ minAge = 22, form = "human", anyCareer = true },
		{ minAge = 26, form = "human", anyCareer = true },
	},
	{
		title = "The Microwave",
		text = "Mansik from accounts heats mackerel in the shared microwave every single day at noon. The smell reaches the lifts. There have been notes. There has been a meeting. Today you're next in the queue and he turns round, beaming: 'Want some? My mother makes too much.'",
		choices = {
			{ "Try the mackerel", { sanity = 2, vitality = 1, setFlags = { "amb_mansik_ate" }, log = "It was the best fish you've ever eaten. This was a problem. You now had to defend him at the next meeting, and you did, with your mouth full." } },
			{ "Say no thanks, and open a window", { willpower = 1, log = "He wasn't offended. He's never offended. He ate at his desk, humming, and the whole floor smelled of the sea until three." } },
		},
	},
	{
		title = "The Numbers Don't Add Up",
		text = "End of the month. Your figures are out by a sum you can't find, and it's seven in the evening. A lunchbox lands on your desk. 'Third column,' says Mansik, not even looking at your screen. 'You've done it twice. Everyone does. Eat first.'",
		choices = {
			{ "Eat first, then fix it", { sanity = 2, intelligence = 1, log = "Third column. He was right. You were home by eight. He stayed, as he always does, checking other people's sums without being asked or thanked." } },
			{ "Fix it first, then thank him properly", { intelligence = 1, charisma = 1, log = "You found it, and bought him coffee the next day. He looked at the cup as if nobody had ever bought him one. Possibly nobody had." } },
		},
	},
	{
		title = "Mansik's Last Day",
		text = "Mansik is retiring. Thirty-one years, one desk, one microwave. The office has bought him a card and a clock. He looks at the clock for a while. 'Very nice,' he says. You can tell he doesn't know what to do with a Tuesday that has no sums in it.",
		choices = {
			{ "Ask for the mackerel recipe", { sanity = 3, charisma = 1, log = "'You remember that?' He wrote it out on the back of his leaving card, in an accountant's tidy hand, and then invited the whole floor to lunch on Sunday. Forty people came. There was enough." }, requires = { flags = { "amb_mansik_ate" } } },
			{ "Ask him to check your sums by post", { charisma = 2, log = "He lit up. You send him a page a month, most of them right on purpose. He sends them back marked in red, with a note about the weather." } },
			{ "Sign the card and shake his hand", { sanity = 1, log = "You wrote 'Good luck'. Everyone wrote 'Good luck'. The microwave has been clean ever since, and nobody likes it." } },
		},
	},
})

person({
	who = "ahyoung", weight = 6, gap = { 3, 4 },
	when = {
		{ minAge = 24, form = "human", anyCareer = true },
		{ minAge = 26, form = "human", anyCareer = true },
		{ minAge = 30, form = "human", anyCareer = true },
	},
	{
		title = "The New Starter",
		text = "You've been given a new starter to train: Ahyoung, first job, writes down everything you say, including 'um'. By Wednesday she has made one mistake, a big one, with your name on the form beside hers. The boss wants to know whose it was.",
		choices = {
			{ "Say it was yours: you signed it off", { willpower = 1, charisma = 1, money = -1, setFlags = { "amb_ahyoung_cover" }, log = "It cost you a telling-off and a bonus. Ahyoung said nothing in the room. Afterwards she said, very quietly, 'I'll never make that one again.' She never did." } },
			{ "Tell it straight: hers, and fixable", { intelligence = 1, log = "The boss was fair about it. Ahyoung went red to the ears and stayed late for a fortnight. She stopped writing down your 'um's. You missed it, a bit." } },
		},
	},
	{
		title = "A Better Way",
		text = "Ahyoung has found a quicker way to do the weekly report. A much quicker way. It also shows that the way you taught her, the way you've done it for years, wastes about three hours a week. She's put it on your desk with a note: 'Sorry. Is this all right?'",
		choices = {
			{ "Take it to the boss with her name on it", { charisma = 2, sanity = 1, log = "'Hers, not mine,' you said. The whole floor does it her way now. Somebody called it 'the Ahyoung'. She pretends to hate that." } },
			{ "Use it, and say nothing", { money = 1, sanity = -2, log = "You got three hours a week back. She never mentioned it. She stopped leaving things on your desk, though." } },
		},
	},
	{
		title = "Your Desk, Her Office",
		text = "Six years on, Ahyoung has been made head of the department. Your department. Her first act is to ask you into the office with the door shut. She's nervous. 'I've got to pick a deputy,' she says. 'People will say I'm playing favourites.'",
		choices = {
			{ "'I covered for you once. Not this time.'", { sanity = 3, willpower = 1, money = 2, log = "'Pick whoever's best. If that's me, I'll take it. If it isn't, I'll train them.' She laughed until she had to sit down. 'That form,' she said. 'I've still got it.' It was you. She showed the board her sums." }, requires = { flags = { "amb_ahyoung_cover" } } },
			{ "Tell her to pick someone else", { charisma = 1, sanity = 1, log = "'I'm better where I am.' You meant it, mostly. She picked a sharp young man from the second floor and sent him to you for training. He writes down your 'um's." } },
			{ "Say you've earned it", { money = 2, charisma = -1, log = "You had. She gave it to you, and somebody did say 'favourites', and you both worked twice as hard for a year to prove them wrong." } },
		},
	},
})

person({
	who = "pilho", weight = 6, gap = { 3, 5 },
	when = {
		{ minAge = 20, form = "human", anyCareer = true },
		{ minAge = 23, form = "human", anyCareer = true },
		{ minAge = 28, form = "human", anyCareer = true, minYear = 1 },
	},
	{
		title = "A Quick Word",
		text = "Your manager, Pilho, stops by your desk. 'Quick word?' Nothing good has ever followed those two words. He wants you to work Saturday, again, and he's brought a pastry, which he always does when he knows he's in the wrong.",
		choices = {
			{ "Say no to Saturday, yes to the pastry", { willpower = 2, setFlags = { "amb_pilho_no" }, log = "He blinked. Nobody had said no before. 'Fair,' he said, and did the Saturday himself. On Monday he looked terrible and treated you with a new kind of respect." } },
			{ "Take the Saturday", { money = 1, sanity = -2, log = "You worked the Saturday. And the next. The pastries were good, at least. He started bringing two." } },
		},
	},
	{
		title = "Pilho's Quick Word, Reversed",
		text = "You find Pilho in the stairwell at eight in the evening, tie off, staring at a list. Head office wants one person gone from the team by Friday. He's written six names and crossed out all of them, and then written his own.",
		choices = {
			{ "Sit on the stairs and go through it", { intelligence = 2, sanity = 1, log = "You found three hours a week in everyone's job that nobody needed doing. He took the numbers upstairs instead of a name. Nobody went. He never told the team how close it was." } },
			{ "Tell him it isn't your problem to fix", { willpower = 1, sanity = -1, log = "It wasn't. He let the newest go, by the book, and gave her the best reference you've ever read. He didn't bring pastries for a month." } },
		},
	},
	{
		title = "The Day the Sirens Went", gates = true,
		text = "A Gate has opened two streets from the office and the sirens are going. Everybody is heading for the stairs. Pilho is standing at the door counting heads with a clipboard, shaking so much the pen rattles. He's one short. 'Stockroom,' he says. 'Someone's in the stockroom.'",
		choices = {
			{ "'You did my Saturday. I'll do this.'", { willpower = 2, sanity = 2, agility = 1, log = "You ran. The work-experience lad was in there with headphones on, pricing staplers. You were both on the stairs in a minute. Pilho ticked the last box, and his hands stopped shaking only then." }, requires = { flags = { "amb_pilho_no" } } },
			{ "Go with him to the stockroom", { willpower = 1, charisma = 1, log = "The two of you went, because neither would let the other go alone. A lad with headphones looked up from a box of staplers. 'Is it lunch?' Pilho has never said 'quick word' so gently." } },
			{ "Take the clipboard and get them out", { charisma = 2, log = "'Go. I'll count.' He went for the stockroom. You got thirty-one people down six floors and out to the shelter. He turned up ten minutes later with a boy and a box of staplers." } },
		},
	},
})

-- ── neighbours ───────────────────────────────────────────────────────────────

person({
	who = "sookja", weight = 5, gap = { 3, 4 },
	when = { { minAge = 18 }, { minAge = 21 }, { minAge = 25, minYear = 1 } },
	{
		title = "The Broom",
		text = "Thump. Thump. Thump. The woman downstairs, Mrs. Sookja, is knocking on her ceiling with a broom again. You dropped one spoon. It is half past eight in the evening. There's a note on your door most weeks, in beautiful handwriting, signed 'Below'.",
		choices = {
			{ "Go down with a plate of something", { charisma = 2, money = -1, setFlags = { "amb_sookja_plate" }, log = "She took the plate through a door on a chain. An hour later the plate was outside your door, washed, with a note: 'Too salty. Thank you. Below.'" } },
			{ "Buy slippers and a rug", { money = -1, sanity = 1, log = "It helped. The thumping went down to twice a week. The notes kept coming, though. One just said: 'Better.'" } },
			{ "Thump back", { sanity = 1, charisma = -1, log = "Three thumps down. A long pause. Then four thumps up, in a rhythm. You think you lost that one." } },
		},
	},
	{
		title = "No Thumping",
		text = "It's been quiet for four days. No broom. No notes. You dropped a pan on purpose on Wednesday to check, and nothing happened. Mrs. Sookja's post is sticking out of her letterbox and her light is on at noon.",
		choices = {
			{ "Knock until she answers", { willpower = 1, sanity = 2, log = "It took a long time. She'd hurt her hip and been too proud to phone anybody. You called the clinic and stayed till they came. 'Took you four days,' she said. From her, that was a medal." } },
			{ "Get the building manager to check", { intelligence = 1, log = "He had a key. She was on the floor by the bed, cross and thirsty and all right. He got the thanks. You got a note a week later: 'I heard the pan. Below.'" } },
		},
	},
	{
		title = "Above and Below", gates = true,
		text = "The shelter siren, the middle of the night. The stairwell is full of people in coats and pyjamas. Mrs. Sookja is on the second landing with her stick, going down one step at a time, letting everyone push past. She sees you and looks away on purpose.",
		choices = {
			{ "'I owe you a plate. Take my arm.'", { sanity = 3, charisma = 1, log = "'It was too salty,' she said, and took your arm. You went down together, slowly. In the shelter she handed out boiled sweets from her coat like a general giving medals, and saved you two." }, requires = { flags = { "amb_sookja_plate" } } },
			{ "Carry her bag and walk beside her", { charisma = 2, vitality = -1, log = "She let you take the bag and not the arm. It took eleven minutes to do four floors. In the shelter she told everyone you'd thumped like an ox for years, and patted the seat next to her." } },
			{ "Clear the way and shout for room", { willpower = 1, log = "'Mind the stairs! Lady coming down!' People made room. She came down the middle like a ship, not looking at you. The next note said: 'Loud. Useful. Below.'" } },
		},
	},
})

person({
	who = "garam", weight = 5, gap = { 3, 5 },
	when = { { minAge = 16 }, { minAge = 19 }, { minAge = 24 } },
	{
		title = "The Recorder",
		text = "The child upstairs has been given a recorder. Garam is six and plays one song, the same nine notes, from four o'clock until tea. The seventh note is always wrong. You have started to hum it at work, with the wrong note in.",
		choices = {
			{ "Go up and teach the seventh note", { intelligence = 1, sanity = 2, setFlags = { "amb_garam_note" }, log = "It was a finger too far along. Garam fixed it in a minute and played it right forty times in a row to prove it. That was worse, somehow, but you were proud." } },
			{ "Buy earplugs", { money = -1, sanity = 1, log = "The earplugs worked. You still knew when it was four o'clock. Your foot tapped in the wrong place." } },
		},
	},
	{
		title = "The Trumpet",
		text = "Garam is nine and has moved on to the trumpet. The whole building knows. There's a school concert on Friday and a small, serious face at your door: 'Mum's working. Dad's working. It's two songs. You don't have to clap if it's bad.'",
		choices = {
			{ "Go, and sit at the front", { sanity = 3, charisma = 1, log = "It was bad. You clapped till your hands hurt. Garam bowed towards you and nobody else, and a teacher asked whose parent you were. 'Downstairs,' you said." } },
			{ "Say you're busy; listen at the window", { sanity = 1, log = "You heard the practice all week, so you knew every note. On Friday night there was a programme pushed under your door with 'I did it' written on it in felt pen." } },
		},
	},
	{
		title = "Quiet Upstairs",
		text = "Garam is going away to a music school on the coast, on a full scholarship. The flat upstairs is all boxes. You've complained about that trumpet for years, and you find you're standing on the landing with nothing to say and your hands in your pockets.",
		choices = {
			{ "Hum the nine notes, wrong note and all", { sanity = 3, charisma = 1, log = "Garam burst out laughing, got the old recorder out of a box and played it back, wrong note and all, on purpose. 'You fixed that,' Garam said. 'I've told everyone at the new school about my first teacher.'" }, requires = { flags = { "amb_garam_note" } } },
			{ "Ask for one last song", { sanity = 2, log = "On the landing, with the neighbours' doors opening one by one. It wasn't bad any more. It hadn't been bad for years, and you had never noticed the day it changed." } },
			{ "Carry boxes down to the van", { strength = 1, charisma = 1, log = "You carried eleven boxes and one trumpet case, which you carried as if it had a baby in it. It's very quiet at four o'clock now. You've started humming to fill it." } },
		},
	},
})

person({
	who = "dokyun", gates = true, weight = 5, gap = { 3, 4 },
	when = { { minAge = 17, minYear = 1 }, { minAge = 20, minYear = 3 }, { minAge = 24, minYear = 5 } },
	{
		title = "The Delivery Rider",
		text = "Dokyun next door delivers food on a scooter and keeps the worst hours in the building. He also knows every Gate cordon in the city before the news does: he has to ride round them. Tonight he's on the step with a flat tyre, a cold order and twelve minutes.",
		choices = {
			{ "Lend him your bike", { charisma = 2, setFlags = { "amb_dokyun_bike" }, log = "He was gone before you'd finished the sentence. The bike came back at midnight, cleaned, oiled, with a bag of fried chicken hanging on the handlebar." } },
			{ "Help him patch the tyre", { intelligence = 1, agility = 1, log = "Nine minutes. He made the drop with one to spare, and came back to show you the tip as if you'd won it together. You more or less had." } },
		},
	},
	{
		title = "The Long Way Round",
		text = "You're late and the main road is shut: a cordon, red lights, Association vans. A scooter pulls up beside you. 'Get on,' says Dokyun. 'I know a way. It goes through a car park, a fish market and somebody's garden. Hold the soup.'",
		choices = {
			{ "Get on and hold the soup", { agility = 1, sanity = 2, log = "A car park, a fish market, somebody's garden. The somebody waved. You were four minutes early and smelled of mackerel for the whole day. You did not spill the soup." } },
			{ "Walk: you've seen how he rides", { vitality = 1, sanity = -1, log = "You were forty minutes late. He passed you twice, going different ways, and beeped both times." } },
		},
	},
	{
		title = "The Map in His Head",
		text = "The Association wants to hire Dokyun: a rider who knows every back way in the district is worth more than a siren on a break day. It's steady pay and a desk. He's on the step again, turning the letter over. 'I'd have to give up the scooter. Mostly.'",
		choices = {
			{ "'You borrowed my bike. Borrow my nerve.'", { sanity = 3, charisma = 1, log = "He laughed. 'I gave the bike back.' 'Then give this a year, and give it back if it's bad.' He took it. On the next break day the evacuation buses went by way of a fish market. Nobody was late." }, requires = { flags = { "amb_dokyun_bike" } } },
			{ "Tell him to ask for both", { intelligence = 2, log = "A desk three days, the scooter two. They said yes: nobody had asked before. He draws the routes on paper now, and still tests every one himself, with soup." } },
			{ "Say stay free: desks change people", { sanity = 1, log = "He stayed on the scooter. He still tells the Association the back ways, for nothing, by phone, while riding. You've told him not to do that." } },
		},
	},
})

-- ── guildmates ───────────────────────────────────────────────────────────────

person({
	who = "sebin", gates = true, weight = 9, gap = { 2, 3 },
	when = {
		{ minAge = 18, flags = { "gd_member" }, career = GUILD },
		{ minAge = 20, flags = { "gd_member" }, career = GUILD },
		{ minAge = 23, flags = { "gd_member" }, career = GUILD },
	},
	{
		title = "The Porter Who Names the Bags",
		text = "Your guild's head porter, Sebin, names every pack. The big blue one is Grandfather. The medical bag is Auntie. He talks to them while he loads the van. The raid team thinks this is very funny. Today you're carrying one. 'That's Little Brother,' he says. 'Be nice.'",
		choices = {
			{ "Say good morning to Little Brother", { charisma = 2, sanity = 1, setFlags = { "amb_sebin_hello" }, log = "'Morning, Little Brother.' Sebin nodded as if you'd passed a test. Your pack was the best balanced on the raid, every raid, from then on. That was not luck." } },
			{ "Carry it and keep quiet", { strength = 1, log = "You carried it. It was a good pack. You caught yourself patting it at the Gate, and hoped nobody had seen." } },
		},
	},
	{
		title = "What Auntie Had",
		text = "Mid-raid, third chamber, a Hunter down with a bad leg and the healer out of mana. Everyone is shouting. Sebin is not. He's kneeling over the medical bag, the one he calls Auntie, pulling out a splint, a blanket and a flask nobody asked him to pack.",
		choices = {
			{ "Hold the light and do what he says", { intelligence = 1, sanity = 2, log = "Splint, blanket, hot barley tea. He'd packed for this exact bad day, as he does for every raid. The Hunter walked out between you. Nobody laughed at the bags' names for a good while." } },
			{ "Guard the door so he can work", { willpower = 1, strength = 1, log = "You stood in the doorway with your back to them and counted shadows. Behind you, a calm voice: 'Auntie's got you.' When you turned round the leg was splinted and Sebin was repacking, in order." } },
		},
	},
	{
		title = "A New Bag",
		text = "The guild has bought new packs, light ones, a famous make, and wants the old ones thrown out. Sebin is in the store room with Grandfather on his knee, the blue canvas gone grey, one strap mended eleven times. He has a pair of scissors and can't do it.",
		choices = {
			{ "Say good morning to Grandfather", { sanity = 3, charisma = 1, log = "'Morning, Grandfather.' Sebin's shoulders came down. You cut the name patches off the old packs together and sewed them onto the new ones. The guild master asked why the new bags had names. Nobody told him." }, requires = { flags = { "amb_sebin_hello" } } },
			{ "Ask to keep one for the wall", { charisma = 2, log = "Grandfather hangs in the mess hall now, over the door, with a small brass plate. Rookies are told to say good morning to it. Most of them do, in case." } },
			{ "Do the cutting for him", { willpower = 1, sanity = -1, log = "It needed doing. You did it quickly and he looked away. He named the new ones inside a week. He's never told you what your new pack is called." } },
		},
	},
})

person({
	who = "hyobin", gates = true, weight = 9, gap = { 2, 4 },
	when = {
		{ minAge = 18, flags = { "gd_member" }, career = GUILD },
		{ minAge = 20, flags = { "gd_member" }, career = GUILD },
		{ minAge = 24, flags = { "gd_member" }, career = GUILD },
	},
	{
		title = "Stretch First",
		text = "Your guild's second healer, Hyobin, will not let anyone through a Gate until they've stretched. Ten minutes, in the car park, in full kit, in front of the public. Tanks complain. A-ranks complain. 'I can mend a pulled muscle,' she says. 'I'd rather not have to.'",
		choices = {
			{ "Stretch properly, at the front", { vitality = 2, agility = 1, setFlags = { "amb_hyobin_stretch" }, log = "You did all ten minutes, toes and all. A small boy behind the cordon copied you. Hyobin put a tick by your name. She keeps a list. Of course she does." } },
			{ "Do half and hide behind a tank", { sanity = 1, log = "She saw. She sees everything. You pulled something in the second chamber and she mended it without a word, which was the worst lecture you've ever had." } },
		},
	},
	{
		title = "Hyobin Off Duty",
		text = "You find Hyobin in the guild kitchen at two in the morning after a hard raid, eating cold rice from the pot, standing up. She healed fourteen people today. Her hands won't stop shaking. 'Don't tell them,' she says. 'A healer who looks tired frightens people.'",
		choices = {
			{ "Heat the rice and sit with her", { sanity = 2, charisma = 1, log = "You fried it with an egg. She ate two bowls and fell asleep at the table. You put a coat over her and told the morning shift she'd been up early." } },
			{ "Tell the raid lead she needs a day off", { willpower = 1, intelligence = 1, log = "She was furious for an hour and slept for fourteen. The rota has a healers' rest day now. She's never thanked you, but your name went to the top of her list." } },
		},
	},
	{
		title = "The Rookie Who Won't Stretch",
		text = "A new signing, B-rank, proud of it, is refusing the car-park stretches. 'I'm not doing star jumps for the cameras.' Hyobin has her arms folded. The raid's due in. The rookie looks at you, the senior Hunter, for backup.",
		choices = {
			{ "Get down and stretch, at the front", { vitality = 1, charisma = 2, sanity = 2, log = "You said nothing. You did all ten minutes as you did on your own first day, toes and all. By minute three the rookie was beside you, red in the face. Hyobin gave you two ticks. A record." }, requires = { flags = { "amb_hyobin_stretch" } } },
			{ "Tell the rookie what she mends, and how", { intelligence = 1, charisma = 1, log = "'Fourteen people, one day, her hands shaking after. Give her ten minutes.' The rookie stretched. Badly, but honestly. It's a start." } },
			{ "Back the rookie: we're late", { agility = 1, sanity = -2, log = "You went in cold. The rookie tore a shoulder in the first chamber. Hyobin mended it without one word to either of you, the whole way home." } },
		},
	},
})

person({
	who = "noeul", gates = true, weight = 9, gap = { 2, 4 },
	when = {
		{ minAge = 19, flags = { "gd_member" }, career = GUILD },
		{ minAge = 21, flags = { "gd_member" }, career = GUILD },
		{ minAge = 25, flags = { "gd_member" }, career = GUILD },
	},
	{
		title = "The Tank and the Spider",
		text = "Noeul is the biggest tank in the guild: he once held a door against an ogre with his back. There is a spider in the kit room, an ordinary one, the size of a coin. Noeul is standing on a bench. 'Don't tell the others,' he says, with dignity.",
		choices = {
			{ "Put it outside and keep his secret", { charisma = 2, sanity = 1, setFlags = { "amb_noeul_secret" }, log = "A cup, a card, the window. He got down off the bench and shook your hand with both of his. You've never told. It's been hard, at parties." } },
			{ "Laugh till you have to sit down", { sanity = 3, charisma = -1, log = "You couldn't help it. He stood on the bench with his arms folded and waited for you to finish. Then you put it outside. The story was round the guild by supper, and not from you." } },
		},
	},
	{
		title = "Spider Gate",
		text = "The board says it plainly: C-rank Gate, cave type, giant spiders. Noeul reads it twice. He's the only tank free. He goes and sits in the van with his helmet on, very early, looking straight ahead, like a man waiting for the dentist.",
		choices = {
			{ "Stand at his shoulder the whole raid", { willpower = 2, strength = 1, log = "You called every one before he saw it: 'Left. High. Two.' He held the line with his eyes half shut and his teeth set. Nothing got past him. In the van home he shook for an hour and said it was the cold." } },
			{ "Ask the lead to swap him out", { intelligence = 1, log = "The lead found another tank, no questions. Noeul was grateful and ashamed, both at once. 'Next one,' he said. 'I'll do the next one.'" } },
		},
	},
	{
		title = "The Rookie on the Bench",
		text = "A new porter is standing on the kit-room bench, white-faced, pointing at the floor. A spider, coin-sized. The raid team is starting to grin. Noeul comes in, sees it, and goes quite still. Then he looks at you.",
		choices = {
			{ "Hand him the cup and the card", { sanity = 3, charisma = 1, log = "You'd kept his secret for years. You held out a cup. His hand shook the whole way down. Out of the window it went. 'Happens to the best,' he told the porter. Nobody but you knew what that cost him." }, requires = { flags = { "amb_noeul_secret" } } },
			{ "Put it out yourself, no fuss", { charisma = 1, sanity = 1, log = "Cup, card, window. The grins faded for want of a show. Noeul helped the porter down off the bench as if it were the most ordinary thing in the world." } },
			{ "Tell the room to find something to do", { willpower = 1, charisma = 1, log = "'Kit check. Now.' They went. Noeul sat down next to the porter on the bench and the two of them watched the spider cross the floor, from a safe height, together." } },
		},
	},
})

return out
