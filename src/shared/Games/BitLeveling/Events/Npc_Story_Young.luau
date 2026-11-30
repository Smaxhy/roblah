--[[
	THEIR STORIES: GROWING UP UNDER THE GATES (ORIGINAL GAME CONTENT). Classmates, late
	awakeners, the kids who never awaken, and the one who wants to more than anything.

		Haram Yang      a delivery rider who awakens at twenty, and his first raid
		Seoyun Heo      an E-rank awakened on her school's measurement day, who wants to study
		Junseok Gong    a classmate with zero mana and six notebooks of Gates, who sees a pattern
		Minji Ra        a girl born under the Gates who wants to be a Hunter: her story goes on in
		                whichever world your life is in (the rewritten one, or the kept line,
		                non-canon), and in both she ends up running towards trouble
		Dongjun Mo      the school footballer who awakened B-rank at seventeen and was signed
		Beomsoo Yuk     a retired A-rank coaching a children's team, and the kid who bends a goalpost

	Children in these stories are never hurt and never in a fight: when a Gate comes near them,
	the story is about getting them out, and they always get out. Nobody under sixteen goes into
	a Gate. Built with Events/Npc_Kit.luau.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local mon, hurt, chk = K.monster, K.hurt, K.check
local HUNTERS = K.HUNTERS

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── Haram Yang: late ──────────────────────────────────────────────────────────
add(K.story("npc_haram_yang", {
	{
		key = "1", title = "The Red Light", always = true,
		when = { minYear = 6 },
		text = "<N> calls you from a kerb in Guro, voice shaking. He was waiting at a red light on his scooter when the pressure came, and now the handlebars are bent into a shape like a pretzel. 'I think,' he says, 'I think it happened. At twenty. Is that allowed?'",
		choices = {
			{ label = "Take him to the Association", result = { close = true, setFlags = { "@licensed" }, next = "2", log = "The device read D-rank, Fighter. The technician said, 'Late, but here,' which became the thing he says about himself." } },
			{ label = "Tell him to sit on it for a week", result = { next = "2", log = "He lasted three days. Then he walked in on his own and came out with a licence and a stunned face." } },
		},
	},
	{
		key = "2", title = "The Interviews",
		text = "Guild interviews. Every other Hunter in the waiting room is nineteen and C-rank and has a highlight reel. <N> is twenty, D-rank, and has a scooter. He comes out of the third interview and sits on the stairs with his helmet in his lap.",
		choices = {
			{ label = "Coach him for the next one", clash = chk("charisma", 2, 6, 3, "A guild's interview panel"),
				win = { close = true, setFlags = { "@guild" }, next = { "3", 1 }, log = "You made him tell them about the delivery routes: every alley in Guro, every shortcut, every block a Gate's ever opened in. A small guild hired him on the spot as a scout." },
				lose = { setFlags = { "@free" }, next = { "3", 1 }, log = "No offers. He signed up for the Association's public raids instead. 'Late, but here,' he said, a bit less brightly." } },
			{ label = "Tell him to freelance", result = { setFlags = { "@free" }, next = { "3", 1 }, log = "Public raids, the night shift on the scooter, and nobody to answer to. He liked that more than he expected." } },
		},
	},
	{
		key = "3", title = "First Raid", tags = { "people", "story", "danger" },
		text = "A D-rank in a car park, <N>'s first real raid. He was fine in the first room and the second. At the boss room door he stops, and he can't make his legs move, and everyone else is already through.",
		choices = {
			{ label = "Go in beside him", hint = "A D-rank boss room.", requires = { form = HUNTERS }, clash = mon(2, 0.9, "A D-rank boss"),
				win = { close = true, strength = 2, willpower = 1, setFlags = { "@through" }, next = { "4", 1 }, log = "You took his elbow and walked him in. Once he was in, he was brilliant. He landed the last blow on the boss and then had to sit down very quickly." },
				lose = { vitality = hurt(2, 0.6), setFlags = { "@through" }, next = { "4", 1 }, log = "The boss knocked you flat in the doorway. <N> stopped freezing because he was too busy pulling you out of the way." } },
			{ label = "Talk to him through the radio", clash = chk("willpower", 2, 6, 3, "A frozen doorway"),
				win = { close = true, setFlags = { "@through" }, next = { "4", 1 }, log = "You told him freezing is normal and moving anyway is the job. He moved. He was the last one through the door and the first one to make the boss turn round." },
				lose = { next = { "4", 1 }, log = "He didn't go in. The others cleared it. He sat in the car park for an hour afterwards and you sat with him." } },
		},
	},
	{
		key = "4", title = "The Old Route", tags = { "people", "story", "danger" },
		text = "A Gate breaks on <N>'s old delivery route, in a street of noodle shops he used to deliver for. He knows every alley. He knows which door the old couple at number nine never locks. He's on his scooter before the sirens start.",
		choices = {
			{ label = "Ride with him", clash = chk("agility", 2, 7, 3, "A break in a street of alleys"),
				win = { close = true, agility = 2, charisma = 2, next = { "5", 1 }, log = "He knew where everyone would be. You got the old couple from number nine out the back while he led the break the other way, down an alley it couldn't fit through. Twenty-three people got out on a scooter route." },
				lose = { vitality = { -14, -6 }, next = { "5", 1 }, log = "You came off the back of the scooter on a corner. He went back for you. The old couple got out with the neighbours. Everyone made it." } },
			{ label = "Call it in and point the response team the right way", clash = chk("intelligence", 2, 6, 3, "A response team that doesn't know the street"),
				win = { intelligence = 2, next = { "5", 1 }, log = "You gave them his alley map down the phone. They came in from exactly the right side. He held the end of the street until they did." },
				lose = { next = { "5", 1 }, log = "They came in the long way round. He held the street anyway, on his own, longer than a D-rank should." } },
		},
	},
	{
		key = "5", title = "Late, but Here",
		text = "The street of noodle shops held a party for <N>. The old couple from number nine made him a cake shaped like a scooter. He still rides deliveries two nights a week because he likes the people, and raids four, and has stopped saying 'late' at all.",
		result = { sanity = 5, close = true, log = "He sent you a photo of the cake. It was a terrible cake. He ate all of it.", codex = "lx_hunter_late" },
	},
}, { after = {
	text = "A delivery rider waits at a red light on a scooter piled with food, drumming on the handlebars, completely ordinary. When the light changes he's off like a shot, waving to an old couple outside a noodle shop as he passes.",
	hello = "Wave back",
	helloLog = "He waved again over his shoulder, grinning, as if he knew you. You found yourself grinning too.",
} }))

-- ── Seoyun Heo: only ──────────────────────────────────────────────────────────
add(K.story("npc_seoyun_heo", {
	{
		key = "1", title = "Only",
		when = { minYear = 2 },
		text = "A week after the measurement day, the class has started calling <N> 'Only'. Only an E-rank. Only a light. Someone has written ONLY on her desk in marker. She's scrubbing at it with her sleeve when you come in.",
		choices = {
			{ label = "Help her scrub it, loudly", clash = chk("charisma", 2, 5, 3, "A classroom watching"),
				win = { close = true, charisma = 2, next = "2", log = "You scrubbed it with her and said, to the whole room, that she was the only one of them who'd awakened at all. Nobody wrote anything on her desk again." },
				lose = { close = true, next = "2", log = "It didn't stop them. It did mean she wasn't scrubbing on her own." } },
			{ label = "Ask her what she can do", result = { close = true, next = "2", log = "She cupped her hands and made a small, warm light, the colour of a candle. 'That's it,' she said. 'That's all.' You said it was beautiful. It was." } },
		},
	},
	{
		key = "2", title = "The Recruiter",
		text = "A collection company has offered <N> a porter contract for after school: E-ranks carry crystals, and the pay is more than her mother earns at the factory. Her parents want her to sign. She wants to sit the university exam in chemistry.",
		choices = {
			{ label = "Help her tell her parents", clash = chk("charisma", 2, 7, 3, "Two tired parents and a contract"),
				win = { close = true, setFlags = { "@study" }, next = { "3", 1 }, log = "She told them she wanted to understand what had happened to her, not carry it in a crate. Her father went quiet and then said, 'Then understand it.'" },
				lose = { setFlags = { "@porter" }, next = { "3", 1 }, log = "She signed. Weekends only. She studies on the bus." } },
			{ label = "Help her do both", result = { close = true, setFlags = { "@both" }, intelligence = 1, next = { "3", 1 }, log = "Saturdays on the crew, every evening at her books. She was exhausted for a year. She was also, she said, 'never bored again'." } },
		},
	},
	{
		key = "3", title = "The Science Fair",
		text = "<N> has entered the city science fair with an experiment nobody else could do: she measured her own light against a spectrometer every day for a year. The judges have never seen anything like it. Neither has the Association researcher standing at the back of the hall with a business card.",
		choices = {
			{ label = "Push her to talk to the researcher", clash = chk("charisma", 2, 5, 3, "<N>'s shyness"),
				win = { close = true, setFlags = { "@lab" }, next = { "4", 1 }, log = "The researcher was <N:npc_hana_gi>. She offered <N> a summer place in her lab, and a sentence <N> repeated for weeks: 'We need people who can see it from the inside.'" },
				lose = { next = { "4", 1 }, log = "She hid behind her poster until the researcher left. The card was on the table. She kept it." } },
			{ label = "Let her enjoy the prize", result = { close = true, sanity = 2, next = { "4", 1 }, log = "She won second place and cried, and you went for ice cream. The business card went in her pencil case." } },
		},
	},
	{
		key = "4", title = "Inside the Light",
		text = "A letter from <N>: university, chemistry, a scholarship. She's writing her first paper on mana light, from the inside, and the acknowledgements have one name in them that isn't a professor's.",
		result = { sanity = 5, intelligence = 1, close = true, log = "It was yours. Next to it she'd written: 'For saying it was beautiful.'" },
	},
}, { after = {
	text = "A chemistry student is giving a public talk at a library about why candles glow the colours they do. She's nervous and brilliant, and at the end she cups her hands around a flame as if she's holding something precious.",
	hello = "Ask her a question afterwards",
	helloLog = "She answered it so happily that you stayed for the next talk too. You walked home thinking about light.",
} }))

-- ── Junseok Gong: the notebook ───────────────────────────────────────────────
add(K.story("npc_junseok_gong", {
	{
		key = "1", title = "Six Notebooks",
		when = { minYear = 2 },
		text = "<N> has filled six notebooks with every Gate in the city: where, when, the rank, how long until it was cleared or broke. He spreads them across the library table and points, very quietly. 'Gates near old Gates break faster. Look. Look.'",
		choices = {
			{ label = "Check his numbers with him", clash = chk("intelligence", 2, 6, 3, "Six notebooks of handwriting"),
				win = { close = true, intelligence = 2, setFlags = { "@checked" }, next = "2", log = "You went through all six in a weekend. He was right, or right enough to be frightening." },
				lose = { close = true, next = "2", log = "The handwriting defeated you by notebook three. He laughed for the first time you can remember." } },
			{ label = "Tell him it's probably chance", result = { next = "2", log = "'Probably,' he said, and kept writing." } },
		},
	},
	{
		key = "2", title = "Nobody Listens",
		text = "<N> sent his findings to the Association. He got an automated reply. He sent them again. He got the same automated reply, with a different number. He's sixteen, he has no mana and no title, and nobody reads past the first line.",
		choices = {
			{ label = "Take him to <N:npc_hana_gi>", requires = { flags = { "met_npc_hana_gi" } }, hint = "She studies where Gates open.", result = { close = true, setFlags = { "@hana" }, next = { "3", 1 }, log = "<N:npc_hana_gi> read all six notebooks without speaking. Then she said, 'I've been looking for someone who'd counted.' He went home and couldn't sleep." } },
			{ label = "Help him write it properly", clash = chk("intelligence", 2, 7, 3, "A government inbox"),
				win = { close = true, intelligence = 1, next = { "3", 1 }, log = "Graphs, a summary, a title that didn't sound like a schoolboy. A researcher wrote back: 'Interesting. Keep counting.'" },
				lose = { next = { "3", 1 }, log = "Another automated reply. He started a seventh notebook." } },
		},
	},
	{
		key = "3", title = "The Prediction", tags = { "people", "story", "danger" },
		text = "<N> comes to you shaking: by his numbers, the D-rank Gate in an apartment courtyard two streets over, opened on the site of an old one, will break tonight, three days earlier than the Association's clock says. The Association has told him the clock is the clock.",
		choices = {
			{ label = "Knock on every door in the block", clash = chk("charisma", 2, 7, 3, "Two hundred people who've been told it's fine"),
				win = { close = true, charisma = 2, setFlags = { "@right" }, next = { "4", 1 }, log = "Half the block went to relatives for the night because a schoolboy and you asked. At two in the morning the Gate broke. The courtyard was empty. The response team arrived to a building full of nobody." },
				lose = { setFlags = { "@right" }, next = { "4", 1 }, log = "Most people stayed. The Gate broke at two. The response team was quick, and the residents were frightened and fine, and everyone asked how the schoolboy knew." } },
			{ label = "Call the branch with his numbers", clash = chk("intelligence", 2, 7, 3, "A night-shift supervisor"),
				win = { setFlags = { "@right" }, next = { "4", 1 }, log = "The supervisor listened. She moved a team to stand by, 'just in case'. It broke at two. They were there in a minute." },
				lose = { setFlags = { "@right" }, next = { "4", 1 }, log = "They said thank you and changed nothing. It broke at two. He was right. Being right felt terrible." } },
		},
	},
	{
		key = "4", title = "Counted",
		text = "The Association has written to <N>, properly this time, on paper, from someone with a title: they'd like his notebooks, and they'd like him, for a research traineeship, when he finishes school. He brings you the letter and doesn't say anything for a long time.",
		choices = {
			{ label = "Tell him to take it", result = { close = true, sanity = 5, log = "He took it. His first job was to type all six notebooks into a database. He says it's the best boring job in the world.", codex = "lx_gates_science" } },
			{ label = "Tell him to make them pay for the notebooks", result = { close = true, sanity = 4, charisma = 1, log = "He did. Not much, but something. He bought a better pen with it, and a seventh notebook, and kept counting." } },
		},
	},
}, { after = {
	text = "A young man on a park bench is writing down every bird that lands on the path in a notebook, with the time. He's on his sixth notebook, he tells you without being asked, and there's a pattern. There's always a pattern.",
	hello = "Ask him what the pattern is",
	helloLog = "He told you for twenty minutes. You understood about half. It was the happiest you've seen anyone be about pigeons.",
} }))

-- ── Minji Ra: the girl who wanted to be a Hunter ─────────────────────────────
add(K.story("npc_minji_ra", {
	{
		key = "1", title = "The Pose", twin = false,
		when = { minYear = 6, maxYear = 12 },
		text = "<N>, who is small and fierce and has every famous Hunter's trading card, has invented a Hunter pose and wants an expert opinion on it. You are the expert. It involves a lot of pointing.",
		choices = {
			{ label = "Give it ten out of ten", result = { close = true, sanity = 2, next = "2", log = "She did it eleven more times to make sure it was still ten. It was." } },
			{ label = "Suggest an improvement", result = { close = true, next = "2", log = "'More pointing,' you said. She took it extremely seriously and came back the next day with even more pointing." } },
		},
	},
	{
		key = "2", title = "The Siren Drill", twin = false,
		when = { maxYear = 12 },
		text = "The siren drill at <N>'s school. She's in the front of her class's line, helping the little ones hold hands, even though she told you afterwards she was scared the whole time. 'Hunters are scared too,' she says. 'They just go first.'",
		choices = {
			{ label = "Tell her that's exactly right", result = { close = true, willpower = 1, next = { "3", 1 }, log = "She stood up straighter. 'I'm going to go first my whole life,' she said." } },
			{ label = "Tell her she doesn't have to go first", result = { close = true, next = { "3", 1 }, log = "She thought about it seriously. 'I want to,' she said. 'Somebody has to.'" } },
		},
	},
	{
		key = "3", title = "The Shelter", always = true, twin = false,
		when = { minYear = 12, maxYear = 12, flags = { "monarch_war" } },
		text = "Gates everywhere at once, and every school in the city is in the shelters. <N> is in the one under her school with her mother and two hundred other people. When you visit with blankets she's organising the little kids into teams, and the teams have names, and she is the captain of all of them.",
		choices = {
			{ label = "Join a team", result = { close = true, sanity = 3, next = { "4", 5 }, log = "You were put on Team Dragon with three six-year-olds. You were not the captain. Everyone in that shelter came out when it was over, and every one of them was fine." } },
			{ label = "Bring the shelter supplies", requires = { min = { money = 2 } }, result = { money = -2, close = true, charisma = 1, next = { "4", 5 }, log = "Rice, blankets and a box of trading cards. <N> gave every kid one card and kept none for herself." } },
		},
	},
	{
		key = "4", title = "The Test", keptOnly = true,
		text = "<N> is sixteen, still fierce, and on this world line the Gates never stopped. She's been measured four times. Zero mana every time. She comes to you with a letter in her hand, and it isn't from the Association.",
		choices = {
			{ label = "Read it", result = { close = true, sanity = 4, next = { "5", 3 }, log = "The fire service's Gate-response cadet scheme. 'No rank needed,' she said. 'You still go first.'" } },
		},
	},
	{
		key = "5", title = "First In", keptOnly = true,
		text = "<N> has finished her cadet training: the fire service's Gate-response unit, no mana, a helmet with her name on it. At the passing-out parade she does the pose, the one from when she was small, and her whole unit does it with her.",
		result = { sanity = 6, close = true, log = "She sent you a photo of the pose. More pointing than ever. Ten out of ten." },
	},
}, { minAge = 6, after = {
	minAge = 12,
	text = "A girl in a fire-cadet uniform is practising rescue drills in a park, small and fierce, going first every time. When her instructor tells her to take a break she says, 'In a minute,' and goes first again.",
	hello = "Tell her she's very good",
	helloLog = "'I'm going to be the best,' she said, completely seriously. 'Somebody has to go first.' You believed her absolutely.",
} }))

-- ── Dongjun Mo: the draft ────────────────────────────────────────────────────
add(K.story("npc_dongjun_mo", {
	{
		key = "1", title = "The Burst Ball",
		when = { minYear = 2 },
		text = "<N> awakened B-rank, a Tanker, and the first time he kicked a football afterwards it burst like a balloon. Guild cars are parked outside the school gate. His father is negotiating like it's a transfer fee. <N> is sitting on the empty pitch with the flat ball in his hands.",
		choices = {
			{ label = "Sit with him", result = { close = true, next = "2", log = "He didn't say anything for a long time. Then: 'I was going to play for the national team.' You said he still might, of something." } },
			{ label = "Ask what he wants", clash = chk("charisma", 2, 6, 3, "A seventeen-year-old's pride"),
				win = { close = true, setFlags = { "@asked" }, next = "2", log = "Nobody had asked. He didn't know. You said that was allowed." },
				lose = { next = "2", log = "'What I want doesn't matter now,' he said. 'Look at the cars.'" } },
		},
	},
	{
		key = "2", title = "Ironvale Youth",
		text = "<N> signed with Ironvale's youth squad. You see him on the news sometimes, at the front of a raid team, shield up, a crowd chanting his name at a guild exhibition. He invites you to the next one and saves you a seat in the front row.",
		choices = {
			{ label = "Go and cheer", result = { close = true, sanity = 2, next = { "3", 2 }, log = "He waved at you from the arena floor in front of four thousand people. Afterwards he said it was nearly as good as a football crowd. Nearly." } },
			{ label = "Ask him if he's happy", clash = chk("charisma", 2, 6, 3, "A guild's golden boy"),
				win = { close = true, next = { "3", 2 }, log = "'Mostly,' he said, which was the first honest thing he'd said in a year." },
				lose = { next = { "3", 2 }, log = "'Of course!' he said, too fast." } },
		},
	},
	{
		key = "3", title = "The Knee", tags = { "people", "story", "danger" },
		text = "A B-rank raid. <N> held the line for six minutes against something that should have needed two Tankers, and his knee went. Ironvale's Healers have done what they can. He can raid, slowly. He can't be the wall any more, and the wall was the whole of who he'd become.",
		choices = {
			{ label = "Find him at the park at night", result = { close = true, sanity = -1, next = { "4", 1 }, log = "He was tapping a cheap ball against a fence, very gently, so it wouldn't burst. You sat on the grass and he kept tapping and neither of you said anything until the lights went off." } },
			{ label = "Tell him there's more than the wall", clash = chk("charisma", 2, 7, 3, "A twenty-year-old's grief"),
				win = { close = true, willpower = 1, next = { "4", 1 }, log = "'Like what?' he said. You didn't have an answer yet. He said he'd think about it, and you could tell he would." },
				lose = { cold = true, next = { "4", 1 }, log = "He told you to go home. You did. He didn't call for months." } },
		},
	},
	{
		key = "4", title = "Coach Mo",
		text = "A message from <N>, with a photo: a pitch in the outer districts, a dozen kids in mismatched bibs, him on the touchline with a clipboard and the knee in a brace. A retired Tanker, <N:npc_beomsoo_yuk>, has been showing him how to coach. 'They pass the ball,' he writes. 'They actually pass it.'",
		result = { sanity = 5, close = true, log = "You went to watch a match. He shouted 'PASS IT' for ninety minutes and lost his voice and was happier than you'd ever seen him." },
	},
}, { after = {
	text = "A young man with a knee brace is coaching a children's football team on a scrappy pitch, shouting 'PASS IT' with enormous joy. When the ball comes his way he taps it back so gently it barely rolls.",
	hello = "Watch the rest of the match",
	helloLog = "His team lost four-nil and he celebrated every pass. You cheered louder than the parents.",
} }))

-- ── Beomsoo Yuk: the youth team ──────────────────────────────────────────────
add(K.story("npc_beomsoo_yuk", {
	{
		key = "1", title = "Oranges",
		text = "Saturday morning on a pitch in Gwangju. <N> needs someone to cut up the half-time oranges, mind the cones and stop the under-tens from all chasing the ball at once. He offers you a whistle like it's a knighthood.",
		choices = {
			{ label = "Take the whistle", result = { close = true, sanity = 3, next = "2", log = "You blew it far too much. The children loved you. The parents tolerated you. <N> said you were a natural." } },
			{ label = "Cut the oranges", result = { close = true, next = "2", log = "Forty oranges, eight to a plate. You were, he said, the best orange-cutter the club has ever had." } },
		},
	},
	{
		key = "2", title = "The Goalpost",
		text = "Mid-match, a fourteen-year-old on <N>'s team, Jaewon, jumps for a header, lands, and the goalpost behind him bends like wire. He's awakened. Next Saturday there are three guild recruiters on the touchline in good coats.",
		choices = {
			{ label = "Help <N> keep them off the pitch", clash = chk("charisma", 2, 6, 3, "Three guild recruiters"),
				win = { close = true, charisma = 2, next = { "3", 1 }, log = "'He's fourteen,' you said. 'Come back when he's eighteen and ask him yourself.' <N> nodded behind you like a wall." },
				lose = { next = { "3", 1 }, log = "They stayed on the touchline all match. Jaewon played terribly. Afterwards <N> had a word with them, quietly, and they left." } },
			{ label = "Talk to Jaewon's mother", result = { close = true, next = { "3", 1 }, log = "She was terrified. You told her nobody could make him sign anything until he was ready. <N> told her the same thing, with the authority of an A-rank, and she breathed out." } },
		},
	},
	{
		key = "3", title = "The Corner Flag", tags = { "people", "story", "danger" },
		text = "A Gate breaks in the park next to the pitch during the Saturday match. Thirty children, a dozen parents, and one retired A-rank Tanker with bad knees. <N> doesn't hesitate: 'Everybody to the clubhouse, walk, don't run.' Then he picks up a corner flag and walks towards the noise.",
		choices = {
			{ label = "Get the children into the clubhouse", clash = chk("willpower", 2, 6, 3, "Thirty children and their parents"),
				win = { close = true, willpower = 2, charisma = 1, next = { "4", 1 }, log = "You counted them in: thirty. Every one. You locked the door and sang the club song until the sirens came. Nobody was hurt. Not one." },
				lose = { next = { "4", 1 }, log = "It was chaos, but it was the clubhouse's chaos. Thirty children inside, every one of them fine." } },
			{ label = "Stand with him", hint = "A C-rank break.", requires = { form = HUNTERS }, clash = mon(3, 0.75, "A C-rank break in a park"),
				win = { close = true, strength = 2, next = { "4", 1 }, log = "You stood either side of the park gate. He held it with a corner flag, which should not have been possible. Nothing got near the clubhouse." },
				lose = { vitality = hurt(3, 0.5), next = { "4", 1 }, log = "You went down. He didn't. Nothing got near the clubhouse. The children were fine." } },
		},
	},
	{
		key = "4", title = "Half-Time",
		text = "The club gave <N> a new tracksuit with COACH on the back and a medal from the city, which he put in the orange box. Jaewon has decided, at fifteen, that he'll be a Hunter when he's eighteen, and a footballer until then, and that <N> will coach him at both.",
		result = { sanity = 5, close = true, log = "'Pass the ball, not the problem,' <N> told you at the next match. You still don't know what it means. You've started saying it." },
	},
}, { after = {
	text = "A big, cheerful man is coaching an under-tens football team in Gwangju, with a whistle, a clipboard and a box of oranges. When a ball rolls under a parked car he gets down on his bad knees to fish it out, groaning, and for a moment he looks at his own hands as though they've forgotten something.",
	hello = "Offer to cut the oranges",
	helloLog = "'Best offer I've had all week,' he said, and handed you the knife. The children were very loud. It was perfect.",
} }))

return out
