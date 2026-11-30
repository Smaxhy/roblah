--[[
	TECHNIQUES: WHAT THE JOB TEACHES (ORIGINAL GAME CONTENT). Guild Secrets
	(Games/BitLeveling/Techniques.luau, group tq_guild): the arts crews, guilds and the
	Association keep to themselves and hand down only to people on the payroll. Each waits on a
	career and how far up it you've come (a rank in a career takes about two years):

	    Mining & Collection Crew    Miner (2)             Porter's Brace
	                                Crew Lead (3)         Miner's Strike
	    Guild Hunter / Major Guild  Member (2)            Guild Formation        D-rank and up
	    Guild Hunter                Strike Team (3)       Strike Team Breach     C-rank and up
	                                Squad Leader (4)      Squad Leader's Volley  B-rank and up
	    Freelance Hunter            Veteran (3)           Jack of All Raids      D-rank and up
	    Major Guild Strike Team     Strike Lead (2)       Vault Technique        B-rank and up
	                                Assault Captain (3)   Assault Captain's Charge  A-rank and up
	    Association Surveillance    Senior Agent (2)      Surveillance Hold      C-rank and up

	No guild here has a name: it is whichever guild the life works for. No canon guild teaches
	anything (their arts are theirs, and nobody in this game was there to learn them).
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash = T.chk, T.teach, T.learn, T.learnClash

return T.cards({
	-- ── the collection crews ──
	{
		id = "tq_crew_brace", title = "A Hundred Kilos", weight = 8, cooldown = 4,
		when = { flags = { "licensed" }, career = "collection_crew", minRank = 2, noTrait = T.id("porters_brace") },
		text = "The crew lead watches you take a full crystal frame down a wet slope, and winces. 'You carry like you're apologising to it,' she says. 'Stand under it. Let it sit on your bones, not your back. And when something hits you while you're loaded, and one day it will, you don't fall. You brace.'",
		choices = {
			learn("porters_brace", "Carry the frame her way for a month", nil, { vitality = 3, log = "A month of walking like a table. Then a loose rock the size of a football came down a shaft and hit you square between the shoulders, frame and all, and you were still standing when the dust cleared. The crew lead didn't even look up. 'Told you,' she said." }),
			learnClash("porters_brace", "Take the heaviest frame to show you've got it", "Vitality, against a hundred and ten kilos of crystal.", chk("vitality", 2, 4, 3, "A hundred and ten kilos of crystal"),
				teach("porters_brace", { vitality = 4, strength = 1, log = "You got it to the surface without setting it down once. Your legs shook for an hour. The old porters, who don't nod at anyone, nodded." }),
				{ vitality = -3, log = "You set it down on the third switchback, and then you sat down next to it. The crew lead carried it the rest of the way. She's fifty-three." }),
			{ label = "Carry it your own way", result = { log = "Your back has opinions about that decision. It shares them every morning." } },
		},
	},
	{
		id = "tq_crew_seam", title = "The Seam", weight = 8, cooldown = 4,
		when = { minAge = 18, flags = { "licensed" }, career = "collection_crew", minRank = 3, noTrait = T.id("miners_strike") },
		text = "You've been cracking crystal seams for so long that you hear where one will split before the pick lands. Today, in a dungeon the strike team swore was clear, a straggler comes out of a side tunnel straight at your crew. You have a pick in your hands, and the floor under the thing is rock like any other rock.",
		tags = { "danger" },
		choices = {
			{ label = "Hit the floor where it will split", clash = T.monster(1, 0.8, "A straggler in a cleared dungeon"),
				win = teach("miners_strike", { strength = 1, money = { 1, 3 }, log = "The pick went into the floor a metre in front of it and the floor did what seams do. The thing went down in a mess of broken stone, and the escort finished it. Your crew have told the story so often that the straggler is now the size of a bus." }),
				lose = { vitality = T.hurt(1, 0.8), sanity = -2, cause = "Killed by a straggler on a collection crew", log = "You read the rock right and the timing wrong. The escort got there. You spent a week on your back thinking about half a second." } },
			{ label = "Get your crew behind the escort, then work out what your hands nearly did", result = teach("miners_strike", { charisma = 1, intelligence = 1, log = "You got them out, all of them, and the escort dealt with it. That night in the yard you took a pick to a paving slab and found the thing your hands had been about to do. It works. You've checked, on a great many paving slabs." }) },
			{ label = "Shout for the escort and run", result = { agility = 1, log = "Everybody ran, the escort came, nobody was hurt. It was the right call. You did keep looking at the floor, all the way out." } },
		},
	},

	-- ── a guild ──
	{
		id = "tq_guild_formation", title = "Where to Stand", weight = 8, cooldown = 4,
		when = { minAge = 17, form = T.from(2), flags = { "licensed" }, career = { "guild_hunter", "elite_guild" }, minRank = 2, noTrait = T.id("guild_formation") },
		text = "The Association teaches you how to fight. A guild teaches you where to stand while you do it. Your guild's drill hall has the formation painted on the floor in four colours, worn through to the concrete along the lines people actually walk. The drill master, who has been here longer than the paint, hands you a bib.",
		choices = {
			learn("guild_formation", "Walk the lines until you stop looking at the floor", nil, { charisma = 1, log = "Six weeks of drill. Then a raid where nobody said a word for the first ten minutes because nobody needed to: everyone was simply where they should be. You hit harder for it. Everybody did." }),
			learnClash("guild_formation", "Call the drill yourself", "Charisma, against a hall of people who know it better than you.", chk("charisma", 2, 5, 3, "A drill hall that knows it better than you do"),
				teach("guild_formation", { charisma = 2, log = "You called it from the middle of the floor, and they moved on your voice. The drill master listened with her eyes shut. 'Half a beat slow on the turn,' she said. From her, that's a medal." }),
				{ sanity = -1, log = "You called the turn early and forty people walked into each other. The drill master took the whistle back, not unkindly. There's another drill on Thursday." }),
			{ label = "Skip drill; you've raided for years", result = { log = "You skipped it. On the next raid you were a step out of place all day, and everyone was too polite to say so." } },
		},
	},
	{
		id = "tq_guild_breach", title = "First Through the Door", weight = 8, cooldown = 4,
		when = { minAge = 18, form = T.from(3), flags = { "licensed" }, career = "guild_hunter", minRank = 3, noTrait = T.id("strike_team_breach") },
		text = "You're on the strike team now, and the strike team has a rota for who goes through a boss room's door first. This week it's you. The team's old point man, moved to the back after one door too many, has spent the morning showing you how he did it: shoulder low, at a run, and already past the first thing before it has decided anything.",
		tags = { "danger" },
		choices = {
			{ label = "Take the door at a run", clash = T.monster(3, 0.9, "Whatever is behind a C-rank boss room's door"),
				win = teach("strike_team_breach", { strength = 1, money = { 3, 8 }, log = "Shoulder low, at a run. The thing behind the door was on the floor before the rest of the team was through the frame. The old point man, at the back, was grinning like a man watching his own youth go by." }),
				lose = { vitality = T.hurt(3, 0.8), sanity = -2, cause = "Killed going first through a boss room's door", log = "It was waiting closer to the door than anyone had thought. The team pulled you back out by your harness. The old point man sat with you in the infirmary and told you about the door that did the same to him." } },
			learn("strike_team_breach", "Drill it on the practice door for a month first", nil, { agility = 1, log = "The guild has a practice door: a steel frame in the yard with a padded dummy behind it. You went through it four hundred times. On the real one, the next month, your body had done it before you'd thought about it." }),
			{ label = "Swap your turn on the rota", result = { money = -1, log = "It cost you a favour and a dinner. Somebody else went through the door. They were fine. You've kept thinking about the door." } },
		},
	},
	{
		id = "tq_guild_volley", title = "On Your Word", weight = 8, cooldown = 4,
		when = { minAge = 20, form = T.from(4), flags = { "licensed" }, career = "guild_hunter", minRank = 4, noTrait = T.id("squad_leaders_volley") },
		text = "A squad leader's real weapon is four other people. Your guild's squad leaders have a thing they do, which none of them will explain to anyone below the rank: one word, and everything the squad has lands on one point in the same instant. Tonight the guild's senior squad leader has booked the range, and told you to bring your squad and no questions.",
		choices = {
			learn("squad_leaders_volley", "Spend the night on the range", nil, { charisma = 2, log = "The trick is that you don't shout when you want it. You shout a breath before, every time, by exactly the same breath, until four people know your lungs as well as you do. By two in the morning five bolts were landing as one. The target was not recovered." }),
			learnClash("squad_leaders_volley", "Call it against the senior squad's time", "Charisma, against the best squad in the guild.", chk("charisma", 3, 6, 3, "The best squad in the guild"),
				teach("squad_leaders_volley", { charisma = 2, money = { 4, 10 }, log = "Your squad's volley landed tighter than theirs. The senior squad leader looked at the target for a long time, then at your squad, then paid for everybody's supper out of her own pocket, which the guild has talked about ever since." }),
				{ sanity = -1, log = "Five bolts, five moments. The senior squad leader winced. 'You shouted when you wanted it,' she said. 'Shout before.' She's booked the range again for next month." }),
			{ label = "Tell her your squad does things its own way", result = { willpower = 1, log = "She shrugged. 'It works until it doesn't,' she said. Your squad's way does work. Mostly." } },
		},
	},

	-- ── a freelancer ──
	{
		id = "tq_free_jack", title = "Every Party's Spare", weight = 8, cooldown = 4,
		when = { minAge = 18, form = T.from(2), flags = { "licensed" }, career = "freelance_hunter", minRank = 3, noTrait = T.id("jack_of_all_raids") },
		text = "A freelancer fills gaps. You've stood in for a Tanker who was ill, a Ranger who was late and a Mage who'd fallen out with her party, and kept a little of each. Packing your kit for the hundredth pick-up raid, you realise you've been doing something for months that no one of those parties ever taught you: a bit of all of them, at once.",
		choices = {
			learn("jack_of_all_raids", "Work out what it is you do", nil, { intelligence = 1, agility = 1, log = "A Tanker's shove, a Ranger's reach and a Mage's spread, thrown out in front of you in one go. It isn't elegant. A guild instructor who saw it asked which school it was from. 'All of them,' you said. 'Badly.' It works." }),
			learnClash("jack_of_all_raids", "Try it in a real raid first", "Agility, against a pick-up raid with nobody in charge.", chk("agility", 2, 5, 3, "A pick-up raid with nobody in charge"),
				teach("jack_of_all_raids", { agility = 1, money = { 2, 6 }, log = "The party fell apart in the second room, the way pick-up parties do, and you did the thing, and held the gap by yourself for as long as it took them to remember they were Hunters. Three of them asked for your number afterwards." }),
				{ vitality = -4, sanity = -1, log = "It came apart in your hands, half a Tanker's shove and none of the rest. You got out with a cracked rib and a clearer idea of which half needed work." }),
			{ label = "Decide that a spare is all you are, and that it's fine", result = { sanity = 1, log = "There's no shame in being the one who can stand anywhere. You packed your kit. You do stand a little differently in each party, still." } },
		},
	},

	-- ── a major guild ──
	{
		id = "tq_elite_vault", title = "The Vault", weight = 8, cooldown = 4,
		when = { minAge = 20, form = T.from(4), flags = { "licensed" }, career = "elite_guild", minRank = 2, noTrait = T.id("vault_technique") },
		text = "Every major guild has one: a room under the tower with a door like a bank's, where the guild keeps the manuals it has written for itself and shows to nobody. You've made Strike Lead. An archivist with white gloves signs you in, sets a single bound manual on the table, and starts an egg timer. 'One hour. No notes. No copies. You may read it as often as you can.'",
		choices = {
			learn("vault_technique", "Read it until the timer rings", nil, { intelligence = 2, log = "Eleven pages, and you read them nine times. A line of force with nothing wasted: no flare, no sound, nothing spent on looking impressive. The timer rang. The archivist closed the manual. You've never written a word of it down, and never needed to." }),
			learnClash("vault_technique", "Read it once, then ask the archivist what it leaves out", "Intelligence, against a manual written to be incomplete.", chk("intelligence", 3, 6, 3, "A manual written to be incomplete"),
				teach("vault_technique", { intelligence = 2, charisma = 1, log = "The archivist looked at you for the first time. 'Page seven,' she said. 'The stance is drawn wrong, on purpose. Almost nobody asks.' She corrected it with one gloved finger. Yours is cleaner than most of the guild's." }),
				teach("vault_technique", { sanity = -1, log = "'It leaves out nothing,' said the archivist coldly, and you spent what was left of the hour reading under her stare. You learned it. You learned it with page seven's stance, which you later found out is drawn wrong on purpose." })),
			{ label = "Tell her you'd rather earn your own", result = { willpower = 2, log = "The archivist stopped the timer and looked almost respectful. The manual went back on its shelf. The door is still there, and you still have the clearance." } },
		},
	},
	{
		id = "tq_elite_charge", title = "From the Front", weight = 8, cooldown = 4,
		when = { minAge = 22, form = T.from(5), flags = { "licensed" }, career = "elite_guild", minRank = 3, noTrait = T.id("assault_captains_charge") },
		text = "An Assault Captain leads an A-rank raid's first charge, and by the guild's oldest custom leads it from the front, where everybody can see whether they mean it. The guild's last captain, promoted upstairs to a desk, walks you out onto the training field with the whole strike team formed up behind. 'They'll go as far as you go,' she says, 'and not one step further. So.'",
		tags = { "danger" },
		choices = {
			{ label = "Lead the charge on the next raid", clash = T.monster(5, 0.9, "An A-rank dungeon's front line"),
				win = teach("assault_captains_charge", { strength = 2, charisma = 2, money = { 20, 50 }, log = "You went, and they came with you, all of them, and the front line of the dungeon simply stopped being there. Afterwards the old captain had the raid footage played in the canteen. She didn't say anything. She watched it twice." }),
				lose = { vitality = T.hurt(5, 0.7), sanity = -3, cause = "Killed leading a major guild's charge", log = "You went, and they came with you, and it wasn't enough, and they carried you back out. Nobody blamed you. The old captain said every one of hers had started the same way, and that the second is the one that counts." } },
			learn("assault_captains_charge", "Run it on the field until they'd follow you into a wall", nil, { strength = 1, charisma = 1, log = "Forty charges across the training field, the last ten in the dark. On the fortieth you didn't look back to see if they were with you, and that, said the old captain, was the whole of it." }),
			{ label = "Tell her you'd rather lead from where you can see", result = { intelligence = 1, log = "'Then you'll be a good executive,' she said, 'and a poor captain. We need both.' She didn't sound disappointed. She didn't sound anything." } },
		},
	},

	-- ── the Association's Surveillance Team ──
	{
		id = "tq_assoc_hold", title = "The Hold", weight = 8, cooldown = 4,
		when = { minAge = 21, form = T.from(3), flags = { "licensed" }, career = "assoc_surveillance", minRank = 2, noTrait = T.id("surveillance_hold") },
		text = "The Surveillance Team arrests Hunters, and a Hunter who doesn't want to be arrested is the most dangerous thing in the country that isn't behind a Gate. So the team has a technique that isn't in any academy syllabus. Your team leader teaches it in a windowless room in the basement, after you've signed a form about when you may use it.",
		choices = {
			learn("surveillance_hold", "Sign the form and learn it", nil, { willpower = 2, log = "Mana closed round the practice dummy like a fist and held it a full two seconds off the floor. 'It's built for people,' said your team leader. 'You'll mostly use it on monsters, and you'll be glad. Remember which it was built for.'" }),
			learnClash("surveillance_hold", "Ask to have it used on you first", "Willpower, against two seconds of not being able to move.", chk("willpower", 2, 6, 3, "Two seconds of not being able to move at all"),
				teach("surveillance_hold", { willpower = 3, log = "Two seconds. They were long. You didn't shout. When it let go you understood exactly what you'd be doing to somebody, and your team leader, who makes every recruit this offer and has had four takers in ten years, shook your hand." }),
				teach("surveillance_hold", { sanity = -3, log = "Two seconds. You shouted, and you aren't ashamed of it. You learned the hold afterwards with your hands still shaking. You're very careful with it. That, your team leader says, is the idea." })),
			{ label = "Don't sign", result = { sanity = 1, log = "You didn't sign. Nobody made you. You work the cases that don't end in arrests, and there are plenty." } },
		},
	},
})
