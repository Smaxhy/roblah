--[[
	THE SPINE (BitLeveling, ORIGINAL GAME CONTENT): the six questions a life can be about. Each
	life is dealt one at birth (Story.luau). It is ASKED in childhood, TESTED at the awakening
	(the hunter card) or at not awakening (the civ card), PRESSED in mid-career and ANSWERED
	late. Each choice leans one of two ways (a or b: both are ways to live, neither is wrong) and
	leaves words (`as`, finishing "you ...") that the later cards and the epilogue repeat:
	{spAsk}, {spTest}, {spPress}. Three stages the same way make a verdict, and a fate.

	Hunter cards need the Gates (the kit adds {nc}); the others have no Gates in their words,
	so they read true before the Gates, under them and in the rewritten world.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── COURAGE ─────────────────────────────────────────────────────────────────
add(A.spine({
	id = "courage", name = "Courage", question = "When it's time to step forward, do you?",
	ask = { title = "The High Board", art = "school",
		text = "The pool's high board is as tall as a house. Your whole class is watching. Behind you on the ladder, a smaller kid has started to sniff.",
		choices = {
			{ "Shut your eyes and jump", { agility = 1, sanity = 2, log = "You hit the water like a dropped bag. Everyone cheered anyway." }, as = "jumped off the high board with your eyes shut", lean = "a" },
			{ "Take the small kid's hand", { charisma = 1, sanity = 2, log = "You counted to three together. You both jumped on two." }, as = "held a smaller kid's hand and jumped together", lean = "a" },
			{ "Climb back down", { intelligence = 1, log = "The ladder down was longer than the ladder up. You looked at that board all summer." }, as = "climbed back down the ladder past everyone", lean = "b" },
		} },
	test = {
		hunter = { title = "First Through", art = "gate",
			text = "Your first real Gate. The tank is stuck in traffic and the hall beyond the blue is dark. Somebody has to look. Long ago you {spAsk}. Your knees remember.",
			choices = {
				{ "Step through first", { strength = 1, vitality = -4, log = "Two goblins and a lot of dark. You held the door until the tank came, grinning like a fool." }, as = "walked into your first Gate ahead of everyone", lean = "a" },
				{ "Wait for the tank", { intelligence = 1, log = "Nine minutes. The tank arrived with a sandwich. Nobody got hurt, and that was your doing too." }, as = "waited for the tank, like the manual says", lean = "b" },
			} },
		civ = { title = "Smoke on the Stairs", art = "apartment",
			text = "Smoke in the stairwell. The fire engine is four minutes out, and Mrs. Lim on the fourth floor can't manage stairs. Long ago you {spAsk}.",
			choices = {
				{ "Go up for Mrs. Lim", { vitality = -6, charisma = 2, log = "You carried her down with her cat in your hood. She still sends you kimchi." }, as = "went up through the smoke for Mrs. Lim", lean = "a" },
				{ "Knock on every door going down", { intelligence = 1, charisma = 1, log = "Eleven doors. The firefighters carried Mrs. Lim out. They said the knocking saved the third floor." }, as = "knocked on every door on your way out", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "The Rookie Froze", art = "gate",
			text = "Deep in a raid, the leader calls retreat. A rookie has frozen in the open, and the boss is turning. Once, you {spTest}. There are three seconds to choose.",
			choices = {
				{ "Run back for the rookie", { vitality = -12, charisma = 2, log = "You dragged the kid out by the collar. Your shoulder still clicks when it rains." }, as = "ran back for a frozen rookie", lean = "a" },
				{ "Follow the call and count heads", { intelligence = 1, sanity = -3, log = "The healer reached the rookie in time. You counted every head at the Gate mouth, twice." }, as = "followed the retreat call and counted every head", lean = "b" },
			} },
		civ = { title = "The Meeting", art = "office",
			text = "The manager blames his own mistake on the new hire, who has gone white. Twelve people study the table. Once, you {spTest}.",
			choices = {
				{ "Say whose mistake it was", { charisma = 2, money = -2, log = "Your bonus went missing that year. The new hire brings you coffee to this day." }, as = "stood up in a meeting and said whose mistake it was", lean = "a" },
				{ "Help quietly afterwards", { intelligence = 1, log = "You stayed late and fixed the numbers together. Nobody was fired. Nothing was said." }, as = "kept quiet in the meeting and helped after", lean = "b" },
			} },
	},
	answer = { title = "The High Board, Again", art = "school",
		text = "You take a child you love to the pool. Same board, new paint. You once {spAsk}; later you {spTest}. The child looks up. 'Were you ever scared?'",
		choices = {
			{ "'Always. I went anyway.'", { sanity = 4, log = "The child nodded, climbed, and jumped with their eyes shut. You cheered the loudest." }, lean = "a" },
			{ "'Always. So I learned to look first.'", { sanity = 4, log = "The child looked for a long time. Then jumped. Looking first is not the same as staying down." }, lean = "b" },
		} },
	verdict = {
		a = "{first} was scared every single time, and went anyway.",
		b = "{first} looked before every leap, which is why there were so many of them.",
		mixed = "{first} was brave on some days and careful on others, like most people worth knowing.",
	},
	fate = { a = "fate_sp_forward", b = "fate_sp_steady" },
}))

-- ── LOYALTY ─────────────────────────────────────────────────────────────────
add(A.spine({
	id = "loyalty", name = "Loyalty", question = "Who do you stand by when it costs you?",
	ask = { title = "Picking Teams", art = "school",
		text = "You get to pick the school relay team. Your best friend runs like a wardrobe falling downstairs. The fastest kid in the year is standing right there.",
		choices = {
			{ "Pick your friend first", { charisma = 1, sanity = 2, log = "You came fourth of five. Your friend ran the whole way with a grin like a slice of melon." }, as = "picked your slow best friend first for the relay", lean = "a" },
			{ "Pick the fastest kid", { agility = 1, log = "You won. Your friend clapped from the wall, a bit too hard." }, as = "picked the fastest kid and won the relay", lean = "b" },
		} },
	test = {
		hunter = { title = "Two Letters", art = "guild_office",
			text = "Two letters on your bed. A big guild, with a signing bonus. And the tiny team that trained with you before your rank was known. Long ago you {spAsk}.",
			choices = {
				{ "Stay with the tiny team", { charisma = 1, sanity = 2, log = "They bought you fried chicken with the last of the kitty. It tasted like a medal." }, as = "turned down a big guild for your first team", lean = "a" },
				{ "Sign with the big guild", { money = 6, log = "You sent the old team a cake. The card took you an hour to write." }, as = "signed with the big guild and sent your old team a cake", lean = "b" },
			} },
		civ = { title = "The Better Offer", art = "street",
			text = "The corner shop gave you your first job when nobody would. Now a chain store offers double. The shop's fridge is held shut with tape. Long ago you {spAsk}.",
			choices = {
				{ "Stay one more year", { charisma = 1, sanity = 2, log = "You fixed the fridge yourself. The owner cried a little, and blamed the onions." }, as = "stayed at the corner shop that gave you a start", lean = "a" },
				{ "Take the chain job", { money = 4, log = "You trained your replacement for a week first. It was the least and the most you could do." }, as = "left the corner shop for double pay", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "The Inquiry", art = "assoc_plaza",
			text = "A teammate's bad call got a porter hurt. The Association asks what you saw. The whole truth ends her licence. She has saved your life twice. Once, you {spTest}.",
			choices = {
				{ "'I didn't see it clearly.'", { sanity = -3, charisma = 1, log = "She kept her licence. She also took the porter's hospital bill, and never made that call again." }, as = "told an inquiry you saw nothing, for a friend", lean = "a" },
				{ "Tell it kindly, but tell it", { intelligence = 1, sanity = -2, log = "A year's suspension. She didn't speak to you for most of it. Then she rang, and said thanks." }, as = "told an inquiry what your friend did", lean = "b" },
			} },
		civ = { title = "The List", art = "office",
			text = "Your boss lets you see the layoff list early, as a favour. Your friend of ten years is third from the top. Warn them and you lose the boss's trust. Once, you {spTest}.",
			choices = {
				{ "Ring your friend tonight", { money = -3, charisma = 2, log = "They had a new job before the list came out. Your promotion went to someone quieter." }, as = "warned a friend about the layoff list", lean = "a" },
				{ "Keep the secret", { money = 3, sanity = -3, log = "You wrote them the best reference of your life. It didn't feel like enough. It helped anyway." }, as = "kept the layoff list a secret", lean = "b" },
			} },
	},
	answer = { title = "The Relay Photo", art = "apartment",
		text = "An old photo falls out of a book: the relay team. You once {spAsk}; later you {spTest}. A young relative asks who is still in your phone.",
		choices = {
			{ "'The people. Always the people.'", { sanity = 4, log = "You rang three of them that evening. Two picked up. One cried. It was a good evening." }, lean = "a" },
			{ "'I chose my road. Some came along.'", { sanity = 4, log = "You looked at the photo a long time. No regrets, you decided. Well. One small one." }, lean = "b" },
		} },
	verdict = {
		a = "{first} was the one who stayed.",
		b = "{first} walked a road of their own, and never pretended otherwise.",
		mixed = "{first} stayed when it mattered and left when it had to be done.",
	},
	fate = { a = "fate_sp_stayed", b = "fate_sp_own_road" },
}))

-- ── WORTH ───────────────────────────────────────────────────────────────────
add(A.spine({
	id = "worth", name = "Worth", question = "Are you enough without being the star?",
	ask = { title = "Tree Number Two", art = "school",
		text = "The cast list for the school play is up. Your best friend is the hero. You are Tree Number Two. Tree Number One has a line.",
		choices = {
			{ "Be the best tree ever", { willpower = 1, sanity = 2, log = "You swayed in the storm scene so well a teacher wiped her eyes. Possibly from laughing." }, as = "played Tree Number Two like it was the lead", lean = "a" },
			{ "Ask for a bigger part", { charisma = 1, log = "You got a line: 'Look out!' You said it so loud the hero fell over." }, as = "marched up and asked for a bigger part", lean = "b" },
		} },
	test = {
		hunter = { title = "The Carry", art = "gate",
			text = "A famous party offers to carry you through a big Gate: hold a bag, be in the photo. Or you can clear a tiny Gate nobody will film. Long ago you {spAsk}.",
			choices = {
				{ "Clear the tiny Gate yourself", { strength = 1, sanity = 2, log = "Four goblins and a damp cave. Nobody clapped. You have never been prouder." }, as = "cleared a tiny Gate alone instead of being carried", lean = "a" },
				{ "Take the carry and watch", { intelligence = 1, money = 3, log = "You watched every move the A-rank made. The photo is still on your mother's fridge." }, as = "let a famous party carry you, and watched everything", lean = "b" },
			} },
		civ = { title = "The Names on the Wall", art = "school",
			text = "The list goes up. Your friend's name is on it. Yours is not. People are hugging in the corridor. Long ago you {spAsk}.",
			choices = {
				{ "Find what you ARE good at", { intelligence = 1, sanity = 2, log = "It turned out to be fixing things nobody else had the patience for. That is rarer than a name on a wall." }, as = "missed the list and went to find your own thing", lean = "a" },
				{ "Swear to make it next year", { willpower = 2, sanity = -2, log = "You pinned the list above your desk. Every morning it looked back at you." }, as = "missed the list and swore to make it next year", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "Desk or Strike Team", art = "guild_office",
			text = "Two offers. Train the rookies: steady, unseen, needed. Or a place on the strike team: cameras, danger, your name on the board. Once, you {spTest}.",
			choices = {
				{ "Train the rookies", { charisma = 2, log = "Eleven rookies that year. All eleven came home. That is not a number the news reads out." }, as = "chose to train rookies over the strike team", lean = "a" },
				{ "Join the strike team", { strength = 2, vitality = -6, log = "Your name went on the board. Your mother stopped watching the news." }, as = "took the place on the strike team", lean = "b" },
			} },
		civ = { title = "Somebody Else's Bow", art = "office",
			text = "A colleague presents your idea as their own. The room claps. Your notes are in your bag, dated. Once, you {spTest}.",
			choices = {
				{ "Let it go. You know.", { sanity = 2, intelligence = 1, log = "The idea worked. People were helped. You had three more by spring." }, as = "let someone else take the bow for your idea", lean = "a" },
				{ "Stand up and claim it", { charisma = 2, sanity = -2, log = "It got loud. It got fixed. Your name is on the door now, and the colleague takes the stairs." }, as = "stood up and said the idea was yours", lean = "b" },
			} },
	},
	answer = { title = "A Small Sad Tree", art = "school",
		text = "A child you love is a tree in the school play, and sad about it. You once {spAsk}; later you {spTest}. The child asks if trees matter.",
		choices = {
			{ "'Trees hold the whole stage up.'", { sanity = 4, log = "The child swayed in the storm scene so well that a teacher wiped her eyes." }, lean = "a" },
			{ "'Then ask for more. I did.'", { sanity = 4, log = "The child got a line: 'Look out!' It was very loud. You led the applause." }, lean = "b" },
		} },
	verdict = {
		a = "{first} never needed the spotlight to know what they were worth.",
		b = "{first} kept asking for the bigger part, and often got it.",
		mixed = "{first} took the bow some nights and held the stage up on others.",
	},
	fate = { a = "fate_sp_tree", b = "fate_sp_bigger_part" },
}))

-- ── TRUTH ───────────────────────────────────────────────────────────────────
add(A.spine({
	id = "truth", name = "Truth", question = "Will you tell the truth when a lie is easier?",
	ask = { title = "Birthday Soup", art = "apartment",
		text = "Your aunt made her birthday soup. It tastes like a wet coat. Every grown-up says 'Lovely!' Then she turns to you, spoon raised.",
		choices = {
			{ "'It needs salt.'", { intelligence = 1, log = "Silence. Then your aunt tasted it, laughed, and fetched the salt. Your uncle mouthed 'thank you'." }, as = "told your aunt her soup needed salt", lean = "a" },
			{ "Ask for seconds", { charisma = 1, sanity = 1, log = "She beamed. You ate two bowls of wet coat. You have never been so loved or so full." }, as = "asked for seconds of the worst soup in the world", lean = "b" },
		} },
	test = {
		hunter = { title = "The Clean Report", art = "guild_office",
			text = "Your first raid report. You tripped, and the team covered for you. The leader has written 'flawless' so everyone gets the bonus. Long ago you {spAsk}.",
			choices = {
				{ "Write in what happened", { intelligence = 1, money = -2, log = "No bonus. The healer read your line twice and said, 'Good. Now we can fix it.'" }, as = "wrote your own mistake into the raid report", lean = "a" },
				{ "Sign it as it is", { money = 3, sanity = -2, log = "Everyone got paid. You practised that step two hundred times, alone, at night." }, as = "signed a raid report that left out your mistake", lean = "b" },
			} },
		civ = { title = "The Reference", art = "street",
			text = "A friend needs you to tell their new boss they're always on time. They have never once been on time. Long ago you {spAsk}.",
			choices = {
				{ "Say what's true, and what's good", { intelligence = 1, log = "'Late, but worth waiting for,' you said. They got the job. And an alarm clock, from you." }, as = "gave an honest reference for a friend who's always late", lean = "a" },
				{ "'Never late. Not once.'", { charisma = 1, sanity = -2, log = "They got the job. They were late on day one. You both pretended to be surprised." }, as = "swore a late friend was always on time", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "The Number", art = "gate_site",
			text = "After the break, a reporter asks how many your team got out. The guild wants you to say 'everyone'. Two families are still waiting. Once, you {spTest}.",
			choices = {
				{ "Say the real number", { charisma = 1, money = -4, log = "The guild was furious. The two families stood beside you at the memorial, and held your arm." }, as = "gave a reporter the real number", lean = "a" },
				{ "'We did all we could.'", { money = 2, sanity = -4, log = "It was true, in its way. You went to see the two families yourself, without a camera." }, as = "told a reporter 'we did all we could'", lean = "b" },
			} },
		civ = { title = "The Fire Door", art = "apartment",
			text = "The building passed its check because the landlord swore the fire door works. It sticks. He asks you to sign as a witness. Once, you {spTest}.",
			choices = {
				{ "Report the door", { money = -2, charisma = 1, log = "Your rent went up. The door got fixed. Somebody will walk through it one day and never know." }, as = "reported the fire door that sticks", lean = "a" },
				{ "Sign, then fix it yourself", { strength = 1, sanity = -1, log = "A Saturday, a borrowed plane and a tin of oil. It swings like a dream. The form is still a lie." }, as = "signed the form and fixed the door yourself", lean = "b" },
			} },
	},
	answer = { title = "Your Own Soup", art = "apartment",
		text = "You've made soup for the family. A child tastes it and says, 'It needs salt.' The table goes quiet. You once {spAsk}; later you {spTest}.",
		choices = {
			{ "'Good. Never stop doing that.'", { sanity = 4, log = "You fetched the salt yourself. The soup was better. The child sat up very straight." }, lean = "a" },
			{ "'A kind word is true too.'", { sanity = 4, log = "The child thought about it. 'It's warm,' they said. 'And you made it.' Both true." }, lean = "b" },
		} },
	verdict = {
		a = "{first} said the soup needed salt, all their life.",
		b = "{first} chose kindness over being right, and slept well.",
		mixed = "{first} told the truth when it mattered, and a kind fib when it didn't.",
	},
	fate = { a = "fate_sp_salt", b = "fate_sp_kind_word" },
}))

-- ── HOME ────────────────────────────────────────────────────────────────────
add(A.spine({
	id = "home", name = "Home", question = "Do you stay for your own, or go where you're needed?",
	ask = { title = "The Trip to the Sea", art = "apartment",
		text = "The class trip to the sea leaves at seven tomorrow. Tonight your little cousin has a fever, and has asked for you, only you, four times.",
		choices = {
			{ "Stay with your cousin", { charisma = 1, sanity = 1, log = "You read the same dinosaur book nine times. The class brought you back a shell." }, as = "missed the sea trip to sit with a sick cousin", lean = "a" },
			{ "Go, and bring back shells", { agility = 1, sanity = 2, log = "You filled both pockets. Your cousin lined the shells up on the blanket by size." }, as = "went to the sea and came back with pockets of shells", lean = "b" },
		} },
	test = {
		hunter = { title = "The Posting", art = "assoc_plaza",
			text = "The Association offers a posting three cities away: more Gates, better pay. Your own street has no Hunter for ten blocks. Long ago you {spAsk}.",
			choices = {
				{ "Stay near home", { sanity = 2, charisma = 1, log = "The grocer started calling you 'our Hunter'. You pretended to mind." }, as = "turned down a far posting to guard your own street", lean = "a" },
				{ "Go where the Gates are", { strength = 1, money = 4, log = "You rang home every Sunday. The Gates there were worse than the brochure said." }, as = "took a far posting where the Gates were worst", lean = "b" },
			} },
		civ = { title = "The Ticket", art = "subway",
			text = "A place in a far city: the thing you wanted. The ticket is in your hand. At home, the family could really use another pair of hands. Long ago you {spAsk}.",
			choices = {
				{ "Stay and help at home", { charisma = 1, sanity = 1, log = "You gave the ticket to the station office. Home got easier. You kept the timetable." }, as = "gave back a ticket to stay and help at home", lean = "a" },
				{ "Get on the train", { intelligence = 2, sanity = -1, log = "You waved until the platform was a dot. You sent money home from the first month." }, as = "got on the train to a far city", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "Two Sirens", art = "street",
			text = "Two sirens at once. One is your home district: small, close. One is downtown: big, crowded, far. You are one Hunter. Once, you {spTest}.",
			choices = {
				{ "Run home", { sanity = 2, charisma = -1, log = "You held your street until the guild came. Downtown held too, barely. Nobody asked where you'd been." }, as = "ran home when two sirens rang at once", lean = "a" },
				{ "Go downtown", { charisma = 2, sanity = -3, log = "Hundreds walked out behind you. Your street lost a bakery and a wall. Your family was fine. You checked nine times." }, as = "went where the crowd was when two sirens rang", lean = "b" },
			} },
		civ = { title = "Three Years Abroad", art = "office",
			text = "The company wants you overseas for three years. It is the big chance. Your mother's knees are bad now, and she says, 'Go, go,' too quickly. Once, you {spTest}.",
			choices = {
				{ "Turn it down", { sanity = 2, money = -3, log = "You carried the shopping every Saturday. She told the whole market you were 'too soft'. Proudly." }, as = "turned down three years abroad for your mother's knees", lean = "a" },
				{ "Go, and fly back often", { money = 5, intelligence = 1, log = "You flew home eleven times in three years. She kept every boarding pass in a biscuit tin." }, as = "went abroad and flew home eleven times", lean = "b" },
			} },
	},
	answer = { title = "The Shell Jar", art = "apartment",
		text = "A child shakes the old jar of shells on your shelf and asks where you've been in your life. You once {spAsk}; later you {spTest}.",
		choices = {
			{ "'Not far. Home was the point.'", { sanity = 4, log = "The child looked round the room as if seeing it for the first time. 'It's a good home,' they said." }, lean = "a" },
			{ "'Far. The world needed walking.'", { sanity = 4, log = "You told them about every place. They fell asleep at the third city, smiling." }, lean = "b" },
		} },
	verdict = {
		a = "{first} was never far from home, and home knew it.",
		b = "{first} went where the need was, and rang home every Sunday.",
		mixed = "{first} left when the world called and came back when home did.",
	},
	fate = { a = "fate_sp_near_home", b = "fate_sp_far_road" },
}))

-- ── PROMISE ─────────────────────────────────────────────────────────────────
add(A.spine({
	id = "promise", name = "A Promise", question = "Do you keep your word after it stops being easy?",
	ask = { title = "Admiral the Goldfish", art = "apartment",
		text = "Your friend is away all summer and has left you Admiral, a goldfish. One pinch of food, every morning at seven. Cartoons are also at seven.",
		choices = {
			{ "Seven sharp, every morning", { willpower = 1, sanity = 1, log = "Sixty-one mornings. Admiral got fat and glossy. You never did learn how the cartoon ended." }, as = "fed a friend's goldfish at seven every morning all summer", lean = "a" },
			{ "Feed him when you remember", { luck = 1, log = "Admiral lived. He looked at you strangely for the rest of his life." }, as = "fed a friend's goldfish whenever you remembered", lean = "b" },
		} },
	test = {
		hunter = { title = "Ten Gates", art = "training_hall",
			text = "You and three rookies swore to clear your first ten Gates together. After Gate three, a guild offers you a fast track. You alone. Long ago you {spAsk}.",
			choices = {
				{ "Finish the ten", { charisma = 1, sanity = 2, log = "Gate ten was a wet cellar full of rats. The four of you took a photo anyway. It's still up." }, as = "finished ten Gates with your rookie friends, as sworn", lean = "a" },
				{ "Take the fast track", { strength = 1, money = 4, log = "They said they understood. One of them even meant it." }, as = "left your rookie friends for the fast track", lean = "b" },
			} },
		civ = { title = "Saturdays", art = "street",
			text = "You promised old Mr. Ha next door you'd carry his shopping every Saturday. Now there's a paid Saturday job going. Long ago you {spAsk}.",
			choices = {
				{ "Keep Saturdays for Mr. Ha", { sanity = 2, charisma = 1, log = "He paid you in boiled sweets and stories about trains. You'd have done it for the trains." }, as = "kept your Saturdays for an old neighbour's shopping", lean = "a" },
				{ "Take the job, find him help", { money = 3, log = "You found a kid on the third floor to do it. Mr. Ha said the kid was 'fine'. He meant 'not you'." }, as = "took a Saturday job and found the neighbour other help", lean = "b" },
			} },
	},
	press = {
		hunter = { title = "The Favour Owed", art = "gate",
			text = "Years ago a Hunter took a blow meant for you, and you swore to come if ever called. The call comes tonight. Your big trial raid is tomorrow. Once, you {spTest}.",
			choices = {
				{ "Go tonight", { charisma = 2, money = -4, log = "You missed the trial. You held a door in a cellar until dawn. 'Knew you'd come,' was all they said." }, as = "missed your trial raid to answer an old promise", lean = "a" },
				{ "Send help, keep your date", { strength = 1, sanity = -3, log = "You sent the best two people you knew. They were enough. You passed the trial and felt half of it." }, as = "sent others to keep a promise for you", lean = "b" },
			} },
		civ = { title = "The Favour Owed", art = "street",
			text = "When you had nothing, a friend lent you rent and said, 'One day, help me move.' The day is this weekend, across the country. So is your big chance. Once, you {spTest}.",
			choices = {
				{ "Carry the boxes", { strength = 1, charisma = 1, money = -2, log = "Six flights, no lift, one piano. The big chance went to someone else. The friend is still your friend." }, as = "missed your big chance to help a friend move", lean = "a" },
				{ "Pay for movers instead", { money = -1, sanity = -2, log = "The movers were careful. Your friend said it was fine. The piano arrived with one new scratch." }, as = "paid movers to keep a promise for you", lean = "b" },
			} },
	},
	answer = { title = "Admiral the Second", art = "apartment",
		text = "A child is going away and holds out a bowl: one goldfish. 'Seven every morning. Promise?' You once {spAsk}; later you {spTest}.",
		choices = {
			{ "'Seven sharp. I promise.'", { sanity = 4, log = "You set an alarm you didn't need. Admiral the Second got fat and glossy." }, lean = "a" },
			{ "'I'll try.' That's the honest one.", { sanity = 4, log = "The child thought about it and shook your hand. You did your best. It was plenty." }, lean = "b" },
		} },
	verdict = {
		a = "{first}'s word was a thing you could build a house on.",
		b = "{first} promised less as the years went by, and meant all of it.",
		mixed = "{first} kept most promises, broke a few, and remembered every one.",
	},
	fate = { a = "fate_sp_word", b = "fate_sp_honest_maybe" },
}))

return out
