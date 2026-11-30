--[[
	THE WORLD: HUNTERS (ORIGINAL GAME CONTENT). Hunter culture and Hunter law, from the inside:
	licences and renewals, the rituals nobody admits to, the rank on the card and how people look
	at it, the Association's rules and the temptation to break them, fame, money and getting old.
	Canon's own Hunters (the S-ranks on the news) are never here: these are everyone else.

	Built with Events/Npc_Kit.luau's Kit.world.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS, LOW, CD_UP = K.HUNTERS, K.LOW, K.CD_UP
local LIC = { "licensed" }

return K.worlds({
	{
		id = "wl_hu_tally", title = "The Tally Notebook", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 1, form = LOW, flags = LIC },
		text = "An old E-rank at the canteen by the branch sees you writing the date on your hand after a raid, the way new Hunters do, and pushes a little black notebook across the table. 'Start at one,' he says. 'Date, Gate, rank, and what you ate after. Every one. You'll want it later.'",
		codex = "lx_hunter_e_rank",
		choices = {
			{ label = "Start the notebook", result = { willpower = 1, sanity = 2, setFlags = { "wl_tally" }, log = "1. D-rank, cave, goblins. Fishcakes. You wrote it carefully. He nodded, as if you'd passed a test." } },
			{ label = "Ask what number he's on", result = { charisma = 1, setFlags = { "wl_tally" }, log = "'Two hundred and six,' he said. 'Fourteen years.' He showed you page one, in faded pencil. You took the notebook." } },
			{ label = "Say you don't need to count", result = { log = "'Nobody does,' he said, 'until they do.' He left the notebook on the table. You didn't pick it up. Someone else did." } },
		},
	},
	{
		id = "wl_hu_routine", title = "Don't Say Routine", weight = 4, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 2, form = HUNTERS, flags = LIC },
		text = {
			"Outside a D-rank Gate, kitting up, a rookie on your team says brightly, 'Should be routine, right?' and the whole raid party goes silent. The Tanker puts his helmet down. The Healer closes her eyes. The rookie looks round, bewildered.",
			"Kitting up at the frame of a D-rank Gate, a new porter says cheerfully, 'Easy one today, routine,' and every Hunter in the party stops what they're doing. The Mage closes her eyes. The Tanker taps his shield three times. The porter looks round, baffled.",
		},
		codex = "lx_hunter_customs",
		choices = {
			{ label = "Explain the rule kindly", result = { charisma = 1, sanity = 1, log = "'Nobody says it,' you told him. 'Nobody knows why. Everybody knows someone who said it.' He nodded very seriously and didn't say anything else all day. The raid was routine." } },
			{ label = "Make him tap the frame", result = { sanity = 2, log = "He tapped the Gate's edge three times, red-faced, while the whole party watched. The Healer opened her eyes. The Tanker picked his helmet back up. Everyone came out." } },
			{ label = "Laugh it off", result = { willpower = 1, log = "You laughed, and so, after a second, did everyone else, and you all went in. You all came out. You still haven't said the word since." } },
		},
	},
	{
		id = "wl_hu_names_read", title = "The Names", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 2, form = HUNTERS, flags = LIC },
		text = "A big multi-guild raid has come out of a B-rank Gate with two people missing. At the collection point, by custom, the raid's dead are named aloud before anyone leaves. The raid leader's voice has gone. He looks along the line and his eyes stop on you.",
		codex = "lx_hunter_customs",
		choices = {
			{ label = "Read the names", result = { willpower = 2, sanity = -3, charisma = 1, log = "You read both names, and their ranks, and their guilds, and the line was silent, and then somebody said 'thank you' and people began to go. The raid leader shook your hand and didn't let go for a while." } },
			{ label = "Shake your head", result = { sanity = -1, log = "You couldn't. A porter at the end of the line stepped forward and did it instead, steadily, as if he'd done it many times. He probably had." } },
		},
	},
	{
		id = "wl_hu_licence_photo", title = "The Licence Photograph", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 2, form = HUNTERS, flags = LIC },
		text = {
			"Licence renewal. The branch photographer, who has taken eleven thousand Hunter photographs and liked none of them, makes you sit down three times. 'Not like that,' he says. 'You look like you're about to go into a Gate.' 'I am,' you say. 'Then look like you're coming out of one.'",
			"Renewal day, and the branch's photographer, who has photographed more Hunters than anyone alive and liked none of the results, has made you take your helmet off, then your scarf, then your scowl. 'You look like a Gate's about to open behind me,' he says. 'It isn't. Relax your face. Think of dinner.'",
		},
		codex = "lx_orgs_licence",
		choices = {
			{ label = "Try to look like you're coming out of one", result = { sanity = 2, charisma = 1, log = "You thought about the end of a good raid: the light at the exit, the noise of the crew, food. He took it. It's the only photograph of you that you've ever liked." } },
			{ label = "Ask what the worst one was", result = { charisma = 1, log = "He showed you, from a drawer: a B-rank Mage, mid-sneeze, licensed for five years like that. 'She refused to retake it,' he said fondly. 'Said it was honest.'" } },
		},
	},
	{
		id = "wl_hu_refresher", title = "Refresher Week", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 4, form = HUNTERS, flags = LIC },
		text = "Your licence renewal comes with a mandatory refresher week at the Association academy: Gate law, rope work, triage, and two days of drills in a decommissioned car park where the instructors play monsters in padded suits. Half the class are veterans who think it's beneath them.",
		codex = "lx_hunter_academy",
		choices = {
			{ label = "Take it seriously", result = { intelligence = 2, vitality = 1, log = "You re-learned the knot that holds a falling body, which you'd forgotten. Eight months later, in a collapsing cave, you used it. You never told the instructor. You should." } },
			{ label = "Fight the instructor in the padded suit properly", clash = chk("strength", 2, 5, 3, "A retired A-rank in a padded suit"),
				win = { strength = 1, charisma = 1, log = "You put him on the ground, padded suit and all, and he lay there laughing and said, 'Finally. Somebody who meant it.'" },
				lose = { vitality = -2, sanity = 1, log = "He put you on the ground, very gently, and helped you up, and said, 'That's what the week's for.'" } },
			{ label = "Sit at the back with the veterans", result = { sanity = 1, log = "The veterans were very funny and knew everything, and on the last day, in the car park drill, two of them forgot the shelter route." } },
		},
	},
	{
		id = "wl_hu_autograph", title = "An Autograph", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, flags = LIC },
		text = "Coming out of a convenience store, you're stopped by a girl of about nine and her mortified father. She's seen your licence on your lanyard. She has a notebook and a pen and a very determined face. 'Are you a real Hunter?' she says. 'Can you sign it as a Hunter?'",
		codex = "lx_hunter_fame",
		choices = {
			{ label = "Sign it with your rank and class", result = { charisma = 2, sanity = 3, log = "You signed it with your rank and class and the date, like a raid log. She held it up to her father as if it were a crystal. You walked home very slightly taller." } },
			{ label = "Tell her what it's really like", result = { intelligence = 1, charisma = 1, log = "You told her about the walking and the dark and the porters and the noodles after, and she listened, and at the end she said, 'I'm going to be a Healer,' and her father looked at you with enormous gratitude." } },
		},
	},
	{
		id = "wl_hu_streamer_ride", title = "The Camera on Your Shoulder", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 4, form = HUNTERS, flags = LIC },
		text = "A streamer with half a million followers wants to come on your next raid: a camera on your shoulder, a microphone in your collar, and her voice in your ear the whole time asking what that noise was. The fee would pay a month's rent. The Association's filming guidance is eleven pages long.",
		codex = "lx_hunter_fame",
		choices = {
			{ label = "Say yes, with rules", result = { money = { 2, 4 }, charisma = 1, sanity = -1, log = "Rule one: when you say quiet, she's quiet. She kept to it, mostly. The stream got a million views, mostly of forty minutes of walking in the dark, which people loved, for reasons you'll never understand." } },
			{ label = "Say no", result = { willpower = 1, log = "She found another Hunter. You watched the stream, out of curiosity. They'd edited out the part where the camera fell off." } },
		},
	},
	{
		id = "wl_hu_outbid", title = "Outbid", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, form = HUNTERS, flags = LIC },
		text = "At the Association's morning raid-rights sale, you've saved for months to bid on a C-rank Gate with a known crystal seam. A buyer from a big guild, who has never been inside a Gate in his life, raises the bid by one million won without looking up from his phone. The auctioneer looks at you.",
		codex = "lx_orgs_auction",
		choices = {
			{ label = "Go higher", requires = { min = { money = 4 } }, clash = chk("willpower", 2, 5, 3, "A buyer with a guild's money"),
				win = { money = { -3, 4 }, charisma = 1, log = "You went higher, and he looked up from his phone for the first time, and shrugged, and let you have it. The seam was good. You broke even and earned a reputation." },
				lose = { money = -1, sanity = -1, log = "He went higher again without looking up. You let it go. The auctioneer gave you a tiny nod, as if to say, 'Next time.'" } },
			{ label = "Let it go", result = { intelligence = 1, log = "You let it go. The guild sent a team that read it wrong. You heard later the seam had been half the size the listing said. Some days you're lucky by losing." } },
		},
	},
	{
		id = "wl_hu_second_reading", title = "The Second Reading", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = CD_UP, flags = LIC },
		text = "Your team is about to go into a Gate listed as D-rank. Your Ranger has a handheld sensor, the cheap kind, and takes a reading at the frame out of habit. She frowns. It says C. Not quite C. Nearly C. The raid rights you hold are for a D.",
		codex = "lx_gates_reading",
		choices = {
			{ label = "Report it and wait for a re-read", result = { intelligence = 1, willpower = 1, money = -1, log = "The van came back in three hours and re-read it at C. The raid was re-listed. You lost the rights and the day. A C-rank team went in and came out with two wounded. You were glad it wasn't yours." } },
			{ label = "Go in carefully anyway", clash = chk("intelligence", 2, 6, 3, "A Gate a rank above its listing"),
				win = { money = { 2, 4 }, intelligence = 1, log = "It was a C, and you raided it as a C, slowly, with everyone on edge, and came out with everybody. You filed the reading with your report. Nobody thanked you. The Association changed the listing." },
				lose = { vitality = { -18, -8 }, sanity = -3, log = "It was a C, and you weren't ready for it, and you got out with everyone but not with everything. You filed the reading with your report." } },
		},
	},
	{
		id = "wl_hu_unclaimed", title = "An Unclaimed Gate", weight = 3, once = true, tags = { "people", "crime" },
		when = { minAge = 18, minYear = 2, form = HUNTERS },
		text = "There's a tiny Gate in a dead-end alley behind the market, E-rank by the look of it, too small even for a measurement van to bother with yet. Nobody holds the rights. Nobody's even reported it. It would take you an hour to clear and the crystals would be yours. It would also be a crime.",
		codex = "lx_hunter_law",
		choices = {
			{ label = "Report it and stand guard until the van comes", result = { willpower = 1, charisma = 1, log = "You stood at the alley's mouth for two hours turning people away. The van came. A licensed E-rank team cleared it by dinner. One of them bought you a fishcake." } },
			{ label = "Go in and clear it", clash = chk("strength", 2, 4, 3, "An E-rank Gate, unsanctioned"),
				win = { money = { 1, 3 }, sanity = -2, setFlags = { "wl_unsanctioned" }, log = "You cleared it in forty minutes and sold the crystals to a man who asked no questions. It felt like nothing. That was the part that bothered you." },
				lose = { vitality = { -10, -4 }, sanity = -3, setFlags = { "wl_unsanctioned" }, log = "It wasn't as small inside as it looked from out. You got out. Nobody knew you'd been in. That was the problem: nobody would have known if you hadn't." } },
			{ label = "Walk away", result = { log = "You walked away. Someone else reported it the next morning." } },
		},
	},
	{
		id = "wl_hu_provoked", title = "The Man Who Wants a Fight", weight = 3, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 2, form = HUNTERS },
		text = "A man outside a restaurant has noticed your licence and wants to prove something. He's shouting that Hunters think they're better than everyone, and shoving, and his friends are filming. Every Hunter knows the law: use mana on a civilian and it's assault with a weapon, whatever your fists actually did.",
		codex = "lx_hunter_law",
		choices = {
			{ label = "Walk away", clash = chk("willpower", 2, 5, 3, "Your temper"),
				win = { willpower = 2, charisma = 1, log = "You walked away. He followed for a block, shouting, and then gave up. The video his friends posted made him look very foolish and you look very calm, which you were, on the outside." },
				lose = { sanity = -2, log = "You walked away, shaking with anger, and kicked a bin round the corner, and dented it. A bin isn't a civilian. You checked." } },
			{ label = "Hold him off without mana", clash = chk("agility", 2, 5, 3, "A man who wants to be hit"),
				win = { agility = 1, log = "You kept your hands open and your feet moving until he tired himself out. He sat down on the kerb, out of breath. You bought him a bottle of water. You don't know why." },
				lose = { vitality = -2, log = "He got one punch in. You didn't hit back. The police came. The video was evidence, and it was on your side." } },
		},
	},
	{
		id = "wl_hu_regional_callup", title = "The Call-Up", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, flags = LIC },
		text = "An emergency call-up: a B-rank break in another city has spread further than its guilds can hold, and the Association is asking every licensed Hunter in the region to report to the bus station by five tomorrow morning. You can say no. Saying no is legal. The text message says so, twice.",
		codex = "lx_hunter_law",
		choices = {
			{ label = "Be on the bus at five", result = { willpower = 2, strength = 1, sanity = -2, money = { 1, 2 }, log = "Three days of cordon work in a city you'd never visited, sleeping in a school gym. The break was held. You came home on the same bus with the same people, and now you know forty Hunters you'd never have met." } },
			{ label = "Stay and cover your own city", result = { intelligence = 1, log = "Somebody had to. Two Gates opened in your district that weekend, with half its Hunters gone. You took both." } },
			{ label = "Say no", result = { sanity = 1, log = "You said no. The break was held without you. You watched it on the news, and didn't sleep well, and didn't regret it as much as you'd expected." } },
		},
	},
	{
		id = "wl_hu_pitying_look", title = "The Look", weight = 3, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 2, form = "hunter_e", flags = LIC },
		text = "At a bank, the woman at the desk asks for ID, and you hand over your licence. She reads the rank. Her face does the thing that everybody's face does: a tiny, kind, pitying drop at the corners of the mouth. 'Oh,' she says. 'Well. Every rank matters!'",
		codex = "lx_hunter_e_rank",
		choices = {
			{ label = "Tell her how many Gates you've cleared", result = { willpower = 1, charisma = 1, log = "You told her. She stopped looking pitying and started looking impressed, and then frightened, and then she gave you a better rate on the account, for reasons that were never made clear." } },
			{ label = "Let it go", result = { sanity = -1, log = "You let it go. You've let it go a hundred times. You'll let it go a hundred more. You're keeping count, though." } },
			{ label = "Agree with her", result = { sanity = 1, log = "'It does,' you said. 'Every rank goes in first.' She didn't understand. You didn't need her to." } },
		},
	},
	{
		id = "wl_hu_reunion", title = "The Reunion", weight = 3, once = true, tags = { "people" },
		when = { minAge = 25, minYear = 5, form = { "hunter_b", "hunter_a", "hunter_s" } },
		text = "Your school reunion. You walk into the room and it goes quiet. Your old classmates know your rank from the news, and nobody quite knows how to talk to you: as the kid who sat at the back, or as the Hunter on the guild's poster. Somebody asks for a selfie before they've said hello.",
		codex = "lx_hunter_fame",
		choices = {
			{ label = "Ask about everyone else's lives", result = { charisma = 2, sanity = 3, log = "You spent the whole night asking. A teacher, a baker, a bus driver, two parents of twins. By the end nobody was looking at your licence. It was the best night you'd had in a year." } },
			{ label = "Tell the old stories", result = { charisma = 1, log = "You told the stories they wanted, the big raids, and they loved them. On the way home you wished you'd asked about the twins." } },
			{ label = "Leave early", result = { sanity = -1, log = "You left after an hour. Your best friend from school texted, 'You looked lonely.' You were." } },
		},
	},
	{
		id = "wl_hu_mana_hunger", title = "Mana Hunger", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 17, minYear = 2, form = HUNTERS },
		text = {
			"After a long raid you're hungrier than you've ever been: mana burns it, the old hands say. The cart outside the branch has your order going before you've reached it. The owner just raises an eyebrow and adds a second bowl.",
			"You've come out of the Gate so hungry your hands are shaking. The canteen by the branch is open. The woman behind the counter takes one look at you and starts filling a tray without asking.",
		},
		codex = "lx_life_food",
		result = { vitality = 2, money = -1, sanity = 2, log = {
			"Three bowls. You don't remember eating the second one.",
			"She charged you for one and gave you three. 'Raid day,' she said. 'House rule.'",
			"You ate standing up, next to a porter who was doing the same, neither of you speaking. It was a good kind of silence.",
		} },
	},
	{
		id = "wl_hu_naming", title = "A Name for It", weight = 2, once = true, tags = { "people" },
		when = { minAge = 17, minYear = 2, form = HUNTERS },
		text = "Your raid party has found out that you've never named your weapon, and is horrified. Everyone else's has a name. The Tanker's shield is called Grandmother. The Mage's staff is called Invoice. They're not going in until yours has one.",
		choices = {
			{ label = "Name it after someone you love", result = { sanity = 3, log = "You named it after someone. You didn't tell them who. They didn't ask. They all nodded as if it were the right answer, and it was." } },
			{ label = "Let the party name it", result = { charisma = 2, log = "They named it Tuesday. Nobody knows why. It's been Tuesday ever since, and it has never let you down." } },
		},
	},
	{
		id = "wl_hu_shadow_rookie", title = "The Rookie Who Wants to Follow You", weight = 3, once = true, tags = { "people" },
		when = { minAge = 22, minYear = 3, form = CD_UP, flags = LIC },
		text = "A newly licensed E-rank, nineteen, with a brand-new sword still in its plastic, asks whether she can shadow you on low-rank raids for a season: carry your kit, watch what you do, learn. She's already been turned down by six other Hunters. She's counting.",
		codex = "lx_hunter_academy",
		choices = {
			{ label = "Take her on", result = { charisma = 2, willpower = 1, sanity = 2, log = "She was terrible for a month and good by summer. By the end of the year she was correcting your knots. She sends you a message after every raid she comes back from, still, years later." } },
			{ label = "Teach her one thing and send her on", result = { intelligence = 1, log = "You taught her the rope knot that holds a falling body, and told her to practise it a thousand times. She did. She told you so, years later, after a cave-in." } },
			{ label = "Say no", result = { log = "She thanked you, very politely, and wrote a seventh name in her notebook." } },
		},
	},
	{
		id = "wl_hu_unpaid_porter", title = "The Porter's Pay", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, flags = LIC },
		text = "The porter on your last three raids, a quiet unawakened man with two jobs and a daughter, still hasn't been paid by the guild that hired him. He isn't asking you for anything. He's just told you, because you asked why he looked so tired.",
		codex = "lx_hunter_porters",
		choices = {
			{ label = "Pay him out of your own share", requires = { min = { money = 2 } }, result = { money = -2, charisma = 2, sanity = 2, log = "He tried to refuse. You'd already put it in his hand. Three weeks later the guild paid him, and he paid you back to the won, and brought a cake his daughter had made." } },
			{ label = "Go to the guild's office with him", clash = chk("charisma", 2, 5, 3, "A guild's accounts department"),
				win = { charisma = 2, log = "You stood beside him at the desk, in armour, and said nothing at all. He was paid that afternoon, in full." },
				lose = { sanity = -1, log = "They told you both it was 'in processing'. You reported the guild to the porters' association. It went on the list." } },
			{ label = "Tell him about the porters' association", result = { intelligence = 1, log = "He hadn't known it existed. They had the guild paying within a month, and him a member within two." } },
		},
	},
	{
		id = "wl_hu_stipend_forms", title = "The Stipend", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 3, form = HUNTERS, flags = LIC },
		text = "The household of a Hunter you raided with, who died in a Gate last month, has asked you for help with the survivor's stipend forms, because the Association needs a teammate to sign that the raid was sanctioned. It was. You remember the paperwork. You remember the raid.",
		codex = "lx_hunter_households",
		choices = {
			{ label = "Sign it, and help with the rest", result = { charisma = 1, sanity = -2, willpower = 1, log = "It took three visits to the branch and a whole afternoon at their kitchen table. The stipend came through in the spring. They sent you a photograph of their son in his new school uniform." } },
			{ label = "Sign it and go", result = { sanity = -1, log = "You signed it at the counter and left as quickly as you could. You regretted the quickly for a long time." } },
		},
	},
	{
		id = "wl_hu_old_hunter", title = "The Old Hunter at the Branch", weight = 3, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 6 },
		text = "There's an old man on the bench outside the Association branch most mornings, in a coat with a faded guild patch, telling first-year stories to whoever sits down: paper licences, folding chairs, raids planned on the back of a menu. People mostly walk past. Today the bench is empty except for him.",
		codex = "lx_history_founding",
		choices = {
			{ label = "Sit down and listen", result = { intelligence = 1, sanity = 2, log = "He told you about the gym that became a guild, and the friends in it, and the wall they're on now. He didn't cry. He just stopped, every so often, as if he'd come to a door." } },
			{ label = "Ask about his guild patch", result = { charisma = 1, log = "The guild doesn't exist any more. 'Five of us,' he said. 'We called it the Morning Star. Terrible name. We were very young.'" } },
		},
	},
	{
		id = "wl_hu_knees", title = "Your Knees Have Opinions", weight = 3, once = true, tags = { "people" },
		when = { minAge = 42, minYear = 4, form = HUNTERS, flags = LIC },
		text = "Coming down the stairs out of a Gate, your knees make a noise like a dropped bag of gravel. Your Healer looks at you. The rookie looks at you. You've been thinking about it for a year: how many more raids, and what you'd do with the years after.",
		codex = "lx_hunter_after",
		choices = {
			{ label = "Start planning for after", result = { intelligence = 1, sanity = 3, log = "You started small: a course, a conversation with the academy, a list of what you'd want. You're not finished yet. But you know there's an after now, which is new." } },
			{ label = "Keep going while the knees hold", result = { willpower = 2, vitality = -2, log = "They held. Mostly. You went to physiotherapy twice a week and lied to everyone about how often you went." } },
		},
	},
	{
		id = "wl_hu_gate_smell", title = "The Smell", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 20, minYear = 3, form = HUNTERS },
		text = "Every Gate you've ever walked into has smelled the same: cold stone and something like metal. This one, a C-rank cave by the listing, smells of rain on a summer garden. Grass, earth, flowers. There are no flowers. Nobody else on the team can smell it.",
		codex = "lx_gates_inside",
		choices = {
			{ label = "Tell the team", result = { intelligence = 1, sanity = -1, log = "They took you seriously, which you hadn't expected. The raid went slowly and nothing happened. The smell faded as the boss died. You've never smelled it again, and you've never stopped waiting to." } },
			{ label = "Keep it to yourself", result = { willpower = 1, sanity = 1, log = "You kept it. It stayed with you the whole raid, faint and lovely, like a memory of somewhere you'd never been. You don't know what it was. You've decided it was kind." } },
		},
	},
	{
		id = "wl_hu_double_day", title = "Two Gates in a Day", weight = 3, cooldown = 6, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, flags = LIC },
		text = {
			"A raid in the morning and a dispatch call in the afternoon: a second Gate, two streets from the first, nobody else close. You're already tired. The dispatcher sounds sorry.",
			"You've just come out of one Gate when your phone buzzes with the dispatch line's number. Another, across the river, no team within forty minutes.",
		},
		codex = "lx_orgs_dispatch",
		choices = {
			{ label = "Take it", clash = chk("vitality", 2, 5, 3, "A second Gate on an empty tank"),
				win = { money = { 1, 3 }, willpower = 1, vitality = -2, log = { "You took it. You cleared it. You slept fourteen hours.", "You took it, slower than usual, and came out at midnight to the dispatcher's voice saying thank you." } },
				lose = { vitality = { -12, -5 }, sanity = -2, log = { "You took it, and you shouldn't have. You got out. The next team finished it.", "Tired hands miss. You got out with a cut you'll have for a while, and a lesson you already knew." } } },
			{ label = "Say you can't", result = { sanity = 1, log = { "'Understood,' said the dispatcher, and meant it. Someone else went.", "You said no. It was the right answer. You still lay awake until the dispatcher's app showed it closed." } } },
		},
	},
	{
		id = "wl_hu_lost_licence", title = "Lost Licence", weight = 3, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 2, form = HUNTERS, flags = LIC },
		text = "Your licence went through the washing machine. It's now a soft white rectangle with a faint ghost of your face. The replacement counter at the branch wants a form, a fee, a photograph, and an explanation, in writing, of how it happened.",
		codex = "lx_orgs_licence",
		choices = {
			{ label = "Write an honest explanation", result = { charisma = 1, sanity = 2, log = "'Washing machine, forty degrees, with a red sock,' you wrote. The clerk read it and laughed until she had to sit down. It's pinned up in the staff room, apparently, with eleven others." } },
			{ label = "Write a heroic one", result = { intelligence = 1, log = "'Lost in the line of duty,' you wrote. The clerk read it, looked at the soft white rectangle, and said, 'Forty degrees?' You paid the fee." } },
		},
	},
	{
		id = "wl_hu_foreign_test", title = "The Test Again", weight = 4, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, district = { "tokyo", "us_west", "new_york", "beijing", "mumbai" } },
		text = "You've moved countries, and your rank came with you, but your licence didn't. To work here you have to sit the local Association's licence test again from the beginning: written law, practical drills, and a measurement, in a language you're still learning.",
		codex = "lx_orgs_international",
		choices = {
			{ label = "Study the law in the local language", clash = chk("intelligence", 2, 6, 3, "Gate law in a foreign language"),
				win = { intelligence = 2, charisma = 1, setFlags = { "licensed" }, log = "You passed on the first try. The examiner told you that most foreign Hunters fail the written part twice. You framed the certificate, in both languages." },
				lose = { sanity = -2, setFlags = { "licensed" }, log = "You failed the written part, and passed it on the second try, and now you know the local word for 'cordon' better than any word in your own language." } },
		},
	},
	{
		id = "wl_hu_goblin_wave", title = "Goodbye", weight = 2, once = true, rare = true, tags = { "strange" },
		when = { minAge = 18, minYear = 3, form = HUNTERS },
		text = "At the end of a D-rank raid, with the boss dead and the Gate beginning to close, one last goblin (small, unarmed, in a ragged cloak) stands at the far end of the cavern and watches your party leave. As you reach the exit it raises one hand. It looks, unmistakably, like a wave.",
		codex = "lx_beyond_monsters",
		choices = {
			{ label = "Wave back", result = { sanity = 1, willpower = 1, log = "You waved back. Your Tanker saw you do it and said nothing at all, then, at the canteen that night, quietly, 'I saw it too.' Neither of you has ever told anyone else." } },
			{ label = "Walk out without looking back", result = { sanity = -1, log = "You walked out. The Gate closed behind you. You've thought about that raised hand more often than about any boss you've ever fought." } },
		},
	},
	{
		id = "wl_hu_first_kill_crystal", title = "Your First Crystal", weight = 3, once = true, tags = { "people" },
		when = { minAge = 14, minYear = 1, form = HUNTERS, flags = LIC },
		text = "After your first proper raid the collection supervisor hands you your share, and on top of it, a single small crystal on a string. It's a tradition in this branch, he says: the first crystal you take out of a Gate is yours to keep. Most people give it to someone.",
		codex = "lx_hunter_customs",
		choices = {
			{ label = "Give it to your family", result = { charisma = 1, sanity = 3, log = "It hangs by the front door now. Everyone who leaves the house touches it on the way out. Nobody planned that. It just started." } },
			{ label = "Keep it yourself", result = { willpower = 1, sanity = 1, log = "You wear it under your armour on every raid. It's dark now. You've never taken it off." } },
		},
	},
	{
		id = "wl_hu_quiet_branch", title = "The Branch at Night", weight = 2, once = true, tags = { "people" },
		when = { minAge = 18, minYear = 3, form = HUNTERS, flags = LIC },
		text = "Three in the morning, filing a raid report at the branch. The night shift is two clerks, a dispatcher with a headset, a security guard doing a crossword and a vending machine humming. It's the quietest place you've ever been, and it's the place where every alarm in the city ends up.",
		codex = "lx_orgs_branches",
		choices = {
			{ label = "Help the guard with the crossword", result = { intelligence = 1, sanity = 2, log = "Seven across was 'cordon'. He'd known that one. He'd left it for you. The dispatcher's line didn't ring once while you were there, and everyone in the room noticed." } },
			{ label = "File and go home", result = { sanity = 1, log = "You filed it. On the way out, the dispatcher said 'safe home' without looking up, the way she said it to everyone. It helped, as it was meant to." } },
		},
	},
	{
		id = "wl_hu_surveillance_badge", title = "The Grey Badge", weight = 3, once = true, tags = { "people" },
		when = { minAge = 19, minYear = 4, form = HUNTERS, flags = LIC },
		text = "A woman with a Surveillance Team badge sits down opposite you at the canteen. She isn't here for you, she says. She'd like to know whether you've ever seen a particular C-rank sell crystals at the back of the night market. She has a photograph. You have, in fact, seen him.",
		codex = "lx_orgs_surveillance",
		choices = {
			{ label = "Tell her what you saw", result = { intelligence = 1, charisma = 1, log = "She wrote it down without comment and thanked you and paid for your soup. A month later the C-rank's licence was revoked. You hadn't liked him. You still felt strange about it." } },
			{ label = "Say you'd rather not say", result = { willpower = 1, log = "'That's allowed,' she said, and left you her card. You kept the card." } },
		},
	},
})
