--[[
	TECHNIQUES: THREE RETIRED HUNTERS (ORIGINAL GAME CONTENT). Mentor's Arts
	(Games/BitLeveling/Techniques.luau, group tq_mentor). All three are this game's own; none is
	canon, and none is anybody's friend from the manhwa. They're retired, they teach when they feel
	like it, and each has one move that was theirs.

	    Jayeon Paeng ("Auntie Paeng"), a C-rank Ranger for nineteen years, mends raid gear at a stall
	        by the branch's side door. Any rank.
	        Needle and Thread  >  two years  >  Patchwork Ward  >  three years  >  The Long Stitch
	    Muyeol Eom, an A-rank Fighter until his knee went, corrects people's footing at a public
	        gym at five in the morning. C-rank and up.
	        Dawn Set  >  two years  >  Falling Mountain  >  three years  >  One Knee Down
	    Haesun Bae, a B-rank Healer who ran the field hospital at an industrial-zone break,
	        teaches a weekend stretcher course to any class. D-rank and up.
	        Triage Line  >  two years  >  Field Hospital  >  three years  >  Nobody Left Behind

	Each first card comes up by itself (and comes back, if you walked past); the later lessons are
	scheduled by the one before, so a mentor's whole set takes five years of being their student.
	A rank that can't use a lesson's move still gets the lesson: it's told why, and takes
	something else away. Nothing here is paid for.
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash, nxt = T.chk, T.teach, T.learn, T.learnClash, T.next

return T.cards({
	-- ── JAYEON MIN: a Ranger's thread ──
	{
		id = "tq_paeng_meet", title = "The Mending Stall", weight = 7, cooldown = 5,
		when = { flags = { "licensed" }, noTrait = T.id("needle_and_thread") },
		text = "There's a stall by the side door of the branch where a small, quick woman in her sixties mends raid gear: torn straps, split seams, a jacket with claw marks you could put your arm through. Everybody calls her Auntie Paeng. Jayeon Paeng was a C-rank Ranger for nineteen years, and she threads a needle without looking at it, first time, every time. You notice that the thread glows a little when she does.",
		choices = {
			learn("needle_and_thread", "Ask what she's doing with the thread", nil, { agility = 1, setFlags = { "tq_paeng" }, schedule = nxt("tq_paeng_ward", 2), log = "'Mana goes where you send it,' she said. 'Most people throw it. I was never strong enough to throw it, so I learned to draw it straight.' She made you thread forty needles before she let you try it on anything else." }),
			learnClash("needle_and_thread", "Carry her crates in from the van first", "Strength, against four crates of raid leather.", chk("strength", 1, 3, 2, "Four crates of raid leather"),
				teach("needle_and_thread", { strength = 1, charisma = 1, setFlags = { "tq_paeng" }, schedule = nxt("tq_paeng_ward", 2), log = "You carried all four in one trip. She looked at you over her glasses, decided something, and pulled out a second stool. By closing time you could draw a line of mana through the eye of a needle from across the stall." }),
				{ vitality = -1, log = "The fourth crate won. She laughed until she had to sit down, and told you to come back when your back was better. She meant it kindly. The offer, you understood, stays open." }),
			{ label = "Pay for the mending and go", result = { money = -1, log = "She mended your strap in four minutes and charged you almost nothing. The thread she used is still the strongest part of the jacket." } },
		},
	},
	{
		id = "tq_paeng_ward", title = "Offcuts", weight = 0, once = true,
		when = { flags = { "licensed", "tq_paeng" }, noTrait = T.id("patchwork_ward") },
		text = "Auntie Paeng keeps a bin of offcuts under the stall: a scrap of every jacket she has ever cut down. Two years after your first lesson she tips the whole bin out across the table. 'Nothing in a raid is ever whole,' she says. 'Not the plan, not the party, not you by the end of it. So you learn to make a cover out of pieces.'",
		choices = {
			learn("patchwork_ward", "Stitch until she says stop", nil, { willpower = 1, setFlags = { "tq_paeng2" }, schedule = nxt("tq_paeng_stitch", 3), log = "She had you sew scraps of leather together with a thread of mana until the join was stronger than the leather. Then she took the leather away. What was left hung in the air over the stall like a quilt, and kept the rain off both of you." }),
			{ label = "Ask her about her last raid while you sew", clash = chk("charisma", 2, 5, 3, "Nineteen years she doesn't talk about"),
				win = teach("patchwork_ward", { charisma = 1, sanity = 1, setFlags = { "tq_paeng2" }, schedule = nxt("tq_paeng_stitch", 3), log = "She told you, without looking up from her work: a tunnel, five of them, and nearly no mana left. 'I'll show you what I did. Not today. You're not ready and the story isn't finished.' She showed you the patchwork instead, and you understood it was a promise." }),
				lose = teach("patchwork_ward", { sanity = -1, setFlags = { "tq_paeng2" }, schedule = nxt("tq_paeng_stitch", 3), log = "Her needle stopped. 'Sew,' she said, and nothing else for an hour. You sewed. By the end you'd learned the patchwork, and learned not to ask." }) },
			{ label = "Sweep up the offcuts and watch", result = { intelligence = 1, setFlags = { "tq_paeng2" }, schedule = nxt("tq_paeng_stitch", 3), log = "You swept and watched her hands. You didn't pick up a needle. She didn't press you. 'Come back when you want to make something,' she said." } },
		},
	},
	{
		id = "tq_paeng_stitch", title = "The Long Stitch", weight = 0, once = true,
		when = { flags = { "licensed", "tq_paeng2" }, noTrait = T.id("the_long_stitch") },
		text = "Auntie Paeng is closing the stall. Her hands, she says, have earned it. On the last afternoon she clears the table, takes one long thread off the big spool, and tells you to stand well back. 'This is the one I retired on. Five of them in a tunnel, and me with one arrow's worth of mana left. I didn't have five arrows. I had one thread.'",
		choices = {
			learn("the_long_stitch", "Learn the stitch she retired on", nil, { agility = 2, sanity = 2, log = "One thread of mana, through five padded posts in a row, pulled tight. She did it once. You did it on the ninth try, and she let out a breath she seemed to have been holding for some years. She gave you the spool." }),
			{ label = "Hold the far end of the thread", hint = "A thread through five takes more mana than an E-rank has.", requires = { form = T.below(2) },
				result = { agility = 1, luck = 1, sanity = 3, log = "E-rank mana won't carry a thread through five, and she knew it. She had you hold the far end while she did it one last time, so that somebody would know exactly how it looked. Then she gave you her thimble. You carry it into every Gate." } },
			{ label = "Help her pack up, and ask for nothing", result = { charisma = 2, sanity = 2, log = "You carried the last crate out to the van. This time you managed all of them. She patted your cheek, as if you were twelve, and drove away with the spool on the passenger seat." } },
		},
	},

	-- ── MUYEOL EOM: a Fighter's weight ──
	{
		id = "tq_eom_meet", title = "Five in the Morning", weight = 7, cooldown = 5,
		when = { minAge = 18, form = T.from(3), flags = { "licensed" }, noTrait = T.id("dawn_set") },
		text = "The public gym by the river opens at five. At that hour it belongs to an old man with a walking stick and a ruined knee, who stands at the edge of the mat and corrects the footing of anyone foolish enough to train where he can see them. Muyeol Eom was an A-rank Fighter. He looks at your stance for one second and makes a noise of real pain.",
		choices = {
			learnClash("dawn_set", "Come back tomorrow at five. And the day after.", "Willpower, against five in the morning, every morning.", chk("willpower", 2, 5, 3, "Five in the morning, every morning"),
				teach("dawn_set", { strength = 1, willpower = 1, setFlags = { "tq_eom" }, schedule = nxt("tq_eom_mountain", 2), log = "Forty mornings. Four blows, the same four, with his stick tapping your ankle every time your weight was wrong. On the forty-first he didn't tap. He said, 'Tea,' which you learned was his word for 'well done'." }),
				{ sanity = -1, log = "You made four mornings out of the first seven. On the eighth he wasn't looking at you any more. The gym still opens at five." }),
			learnClash("dawn_set", "Hit the bag the way he says, until he stops making that noise", "Strength, against a retired A-rank's standards.", chk("strength", 2, 6, 3, "A retired A-rank's standards"),
				teach("dawn_set", { strength = 2, setFlags = { "tq_eom" }, schedule = nxt("tq_eom_mountain", 2), log = "It took the whole morning and most of the skin on your knuckles. At the end the bag had come off its chain. He looked at it, and at you, and said, 'Again tomorrow. Bring tape.'" }),
				{ vitality = -3, log = "You hit it harder and he winced harder. 'Not harder,' he said. 'Righter.' You went home with your hands in ribbons, none the wiser. You could go back." }),
			{ label = "Train somewhere he can't see you", result = { log = "You moved to the far end of the gym. You could feel him wincing from there." } },
		},
	},
	{
		id = "tq_eom_mountain", title = "Falling Mountain", weight = 0, once = true,
		when = { minAge = 20, flags = { "licensed", "tq_eom" }, noTrait = T.id("falling_mountain") },
		text = "Two years of mornings. Muyeol Eom has stopped correcting your feet, which is how you know they're right. Today he hands his stick to a bystander, which he never does, and stands on the mat without it. 'I had one move that was mine,' he says. 'I can't do it any more. I can still tell you where you're wrong.'",
		choices = {
			learn("falling_mountain", "Go up and come down until he stops telling you", nil, { strength = 2, setFlags = { "tq_eom2" }, schedule = nxt("tq_eom_knee", 3), log = "Up, and down with everything. 'Wrong.' Up. 'Wrong.' By the end of the week the gym had put a notice on the mat, and by the end of the month the notice said DO NOT STAND HERE. On the last morning he said nothing at all. He took his stick back and went to make tea." }),
			{ label = "Hold his stick and listen", hint = "It takes a B-rank's mana to come down that hard.", requires = { form = T.below(4) },
				result = { intelligence = 2, strength = 1, setFlags = { "tq_eom2" }, schedule = nxt("tq_eom_knee", 3), log = "It takes a B-rank's mana to come down that hard, and you both knew what your card says. He told you how it goes anyway, every part of it, slowly, like a man dictating a will. You wrote it down that night. Somebody you teach may be able to use it." } },
			{ label = "Ask about the knee instead", result = { sanity = 1, setFlags = { "tq_eom2" }, schedule = nxt("tq_eom_knee", 3), log = "'Later,' he said. 'When you've earned the answer.' He took his stick back. You'd lost the morning, and you weren't sure you'd lost anything." } },
		},
	},
	{
		id = "tq_eom_knee", title = "One Knee Down", weight = 0, once = true,
		when = { minAge = 23, flags = { "licensed", "tq_eom2" }, noTrait = T.id("one_knee_down") },
		text = "He tells it without looking at you. A break at a wholesale market, years ago; eleven people behind a shutter that wouldn't close; a thing the size of a truck. He put one knee on the ground and everything he had into the street. The thing went down. So did the knee. 'I never regretted the trade,' says Muyeol Eom. 'I want you to have the move. I do not want you to make the trade.'",
		choices = {
			learnClash("one_knee_down", "Do it once, properly, on the gym's concrete", "Strength, against the move that ended an A-rank's career.", chk("strength", 3, 8, 4, "The move that ended an A-rank's career"),
				teach("one_knee_down", { strength = 2, willpower = 2, log = "One knee down, and all of it into the floor. The shock went out through the walls and set off a car alarm in the street. You stood up. That was the part he'd been waiting to see. He nodded once, and his eyes were wet, and neither of you mentioned it." }),
				teach("one_knee_down", { vitality = -6, willpower = 1, log = "You got it, and it got you: your knee swelled like a melon for a month. He said nothing. He brought ice every morning and sat with you while you held it on. 'Now you know what it costs,' he said at last. 'Good. Spend it carefully.'" })),
			{ label = "Listen to the whole of it", hint = "It is an A-rank's move.", requires = { form = T.below(5) },
				result = { willpower = 2, sanity = 2, log = "It's an A-rank's move, and he knew you couldn't carry it. He told you anyway, because somebody should know, and because you'd turned up at five for five years. You're the only person alive who knows exactly what happened at the market." } },
			{ label = "Ask him if he'd do it again", result = { charisma = 1, sanity = 2, log = "'Every morning,' he said. 'I think about it every morning, and the answer's always the same.' He tapped your ankle with his stick, out of habit. Your weight was right." } },
		},
	},

	-- ── HAESUN BAE: a Healer's rule ──
	{
		id = "tq_bae_meet", title = "The Stretcher Course", weight = 7, cooldown = 5,
		when = { minAge = 18, form = T.from(2), flags = { "licensed" }, noTrait = T.id("triage_line") },
		text = "A flyer on the branch noticeboard: WEEKEND STRETCHER COURSE. ALL CLASSES. BRING LUNCH. It's taught in a school gym by Haesun Bae, a retired B-rank Healer with a voice like a door closing, who ran the field hospital at an industrial-zone break. 'I am not going to teach you to heal,' she tells the room. 'Most of you can't. I am going to teach you what order to do things in.'",
		choices = {
			learn("triage_line", "Take the course", nil, { intelligence = 1, setFlags = { "tq_bae" }, schedule = nxt("tq_bae_hospital", 2), log = "Worst first. Not loudest: worst. She walked you down a row of twelve sandbags with labels on, again and again, until your hands went to the right one before your eyes did. On Sunday afternoon there was a little light in your palms as you went. 'There,' she said. 'Everyone has that much.'" }),
			learnClash("triage_line", "Volunteer to lead the exercise", "Intelligence, against twelve casualties made of sandbags and a stopwatch.", chk("intelligence", 2, 5, 3, "Twelve sandbags and a stopwatch"),
				teach("triage_line", { intelligence = 1, charisma = 1, setFlags = { "tq_bae" }, schedule = nxt("tq_bae_hospital", 2), log = "You sent the right people to the right sandbags in the right order, and the stopwatch said four minutes. She looked at it twice. 'Name,' she said, and wrote yours in a small book you would hear about again." }),
				{ sanity = -1, log = "You went to the loudest one first. 'Wrong,' she said, to the whole gym. 'The loud ones are breathing.' You have not forgotten it. The course runs again next year." }),
			{ label = "It's the weekend", result = { sanity = 1, log = "You had a weekend. The flyer stayed up for a month. You read it every time you passed." } },
		},
	},
	{
		id = "tq_bae_hospital", title = "The Circle in the Yard", weight = 0, once = true,
		when = { minAge = 20, flags = { "licensed", "tq_bae" }, noTrait = T.id("field_hospital") },
		text = "Haesun Bae's second course has no flyer. She rings the people she thought were listening. It's held in the yard where it happened: a concrete apron between two warehouses, with a circle still faintly visible in old paint. 'Sixty-one people inside this line for four hours,' she says. 'Nobody inside it got any worse. I'll show you how the line was drawn.'",
		choices = {
			learn("field_hospital", "Draw the line", nil, { willpower = 2, setFlags = { "tq_bae2" }, schedule = nxt("tq_bae_rule", 3), log = "It isn't a wall and it isn't a heal. It's a decision, drawn on the ground in mana: inside here, things stop getting worse. You drew it eleven times before it held. She stepped inside it, stood a moment, and nodded." }),
			{ label = "Carry the water, and learn where the line goes", hint = "Holding the circle takes more mana than your rank has.", requires = { form = T.below(3) },
				result = { intelligence = 1, charisma = 1, vitality = 2, setFlags = { "tq_bae2" }, schedule = nxt("tq_bae_rule", 3), log = "Your rank can't hold a circle like that, so she taught you the other half of it: where it goes, who goes inside first, and who carries the water. 'I had forty people doing what you'll do,' she said. 'I couldn't have held it without one of them.'" } },
			{ label = "Stand at the edge of the circle for a while", result = { sanity = 2, setFlags = { "tq_bae2" }, schedule = nxt("tq_bae_rule", 3), log = "You stood with your toes on the old paint. She let you. After a while she came and stood beside you, and neither of you said anything about the course." } },
		},
	},
	{
		id = "tq_bae_rule", title = "Her One Rule", weight = 0, once = true,
		when = { minAge = 23, flags = { "licensed", "tq_bae2" }, noTrait = T.id("nobody_left_behind") },
		text = "The last time Haesun Bae rings, it isn't about a course. She's in the branch infirmary herself, for something she waves away, propped on pillows and annoyed about it. 'Say it,' she says. You know which words she means. Everyone who has ever taken her course knows them.",
		choices = {
			learn("nobody_left_behind", "Say it: nobody gets left behind", nil, { willpower = 2, sanity = 2, log = "You said it. 'Louder.' You said it louder, and the light came up out of the floor of the ward and every monitor on the corridor steadied at once. A nurse put her head round the door. 'Is she teaching again?' 'Yes,' said Haesun Bae. 'Go away.'" }),
			{ label = "Say it, and mean it anyway", hint = "The light is a B-rank's. The rule is anybody's.", requires = { form = T.below(4) },
				result = { willpower = 2, charisma = 1, sanity = 2, log = "The light she meant is a B-rank's, and you both knew it. You said the words anyway. 'Good,' she said. 'The light's the easy part. Any fool with the rank can do the light. I needed to hear you mean it.'" } },
			{ label = "Tell her she isn't going anywhere", result = { charisma = 1, sanity = 1, log = "'Obviously not,' she said. 'I have a course in March.' She did, too. You carried the sandbags." } },
		},
	},
})
