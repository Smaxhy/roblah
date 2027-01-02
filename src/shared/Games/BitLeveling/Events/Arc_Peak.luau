--[[
	ARCS OF THE PEAK AND THE LEGACY (ORIGINAL GAME CONTENT; act 4, ages 36 to 55, and act 5, 56 on).
	A life is dealt one in each act that fits who it is by then (Story.luau):
		THE CALL LIST           first on the list for every red Gate            a Hunter, B to S  arc_weight_*
		THE SIGNATURE           Pil, a rookie with a record, and your name      a Hunter          arc_vouch_*
		THE FLAT NEXT DOOR      Mrs Ra, who fed you a thousand dinners          any world         arc_return_*
		THE PIGEONS             the under-elevens nobody wanted: 19-0           any world         arc_bench_*
		THE KID ON THE WALL     Rin, twelve, who asks 'why' about everything    any world         arc_pupil_*
		THE BOAT IN THE YARD    half a boat, forty miles from the sea       any world         arc_boat_*
		EVERYONE WHO'S LEFT     one hall, forty chairs, the people of a life    any world         arc_reunion_*
	The last one calls back to the arcs the life had before it. Everyone in these is an original,
	made for this game. Built with Events/Arc_Kit.luau.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))
local chk = A.check

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── THE CALL LIST ───────────────────────────────────────────────────────────
add(A.arc({
	id = "weight", name = "The Call List", act = 4, era = "gates", who = "hunter",
	open = { 34, 50, when = { form = { "hunter_b", "hunter_a", "hunter_s" } } },
	tokens = {
		weightTwo = { { "@mall", "You went to the mall. The village held for an hour, alone, and lost its school." }, { "@village", "You went to the village. The mall's own guards held, and it was close." }, "You chose." },
		weightKid = { { "@truth", "the Gate where you lost someone" }, { "@signed", "your signature, on page one" }, "every Gate you've shut" },
	},
	endings = {
		shared = { "{first} was the strongest Hunter in the district, and the first to say a district shouldn't hang on one person.", fate = "fate_weight" },
		alone = { "{first} carried the call list alone until the phone stopped ringing. Nobody ever knew what it weighed.", fate = "fate_weight_alone" },
		kid = { "A boy with a notebook grew up to be the Hunter who covers {first}'s old district. He writes everything down." },
	},
	beats = {
		{ key = "1", title = "The Call List", art = "apartment",
			text = "You're first on the district's call list now. When a red Gate opens anywhere near, your phone rings before anyone's. Tonight it rings in the middle of a friend's birthday dinner. Twice.",
			choices = {
				{ "Answer on the first ring, always", { willpower = 1, sanity = -2, setFlags = { "@always" }, next = { "2", 1 }, log = "You left before the cake. They saved you a slice, as they always do. There is a whole shelf of saved slices by now." } },
				{ "Set hours. Tell the Association.", { sanity = 2, charisma = -1, setFlags = { "@hours" }, next = { "2", 1 }, log = "The Association was shocked. Then it found two other Hunters for your nights off. It had always been able to." } },
			} },
		{ key = "2", title = "The Kid at the Tape", art = "gate_site",
			text = "A boy waits at the tape of every Gate you shut, with a notebook. He has logged a hundred and forty of them. 'You've never lost anybody,' he says. It isn't true. He doesn't know about last spring.",
			choices = {
				{ "Tell him about the one you lost", { willpower = 1, sanity = -1, setFlags = { "@truth" }, next = { "3", 1 }, log = "He wrote it down, slowly, and the name. 'Does it still count as a clear?' he asked. 'Yes,' you said. 'That's the hard part.'" } },
				{ "Sign the notebook", { charisma = 1, setFlags = { "@signed" }, next = { "3", 1 }, log = "You signed page one. He held the book as if it might spill. You felt like a fraud all the way home." } },
			} },
		{ key = "3", title = "Two Gates", art = "gate_site",
			text = "Two red Gates in the same hour. One is over the biggest mall in the district, and on every screen. One is over a village of sixty people, and on none. The Association says: the mall.",
			choices = {
				{ "The mall", clash = A.monster(4, 1, "The Gate over the mall"),
					win = { strength = 1, money = 6, setFlags = { "@mall" }, next = { "4", 1 }, log = "Four thousand people walked out of that mall. It was on every screen for a week. You watched none of it." },
					lose = { vitality = A.hurt(4, 0.6), setFlags = { "@mall" }, next = { "4", 1 }, log = "It cost you three ribs and a month. Four thousand people walked out. You asked about the village before you asked for water." } },
				{ "The village", clash = A.monster(4, 1, "The Gate over the village"),
					win = { strength = 1, willpower = 1, setFlags = { "@village" }, next = { "4", 1 }, log = "Sixty people, a dog, and a school with its roof still on. Nobody filmed it. An old man gave you a bag of pears." },
					lose = { vitality = A.hurt(4, 0.6), setFlags = { "@village" }, next = { "4", 1 }, log = "It cost you three ribs and a month. Sixty people carried you to the road on a door. The Association rang, furious." } },
			} },
		{ key = "4", title = "The Doorstep", art = "apartment",
			text = "{weightTwo} The papers know which way you went. A woman from the place you didn't go is on your doorstep. She isn't shouting. She wants to know how somebody chooses.",
			choices = {
				{ "Tell her how, honestly", { willpower = 2, sanity = -2, setFlags = { "@how" }, next = { "5", 1 }, log = "You told her about the numbers, and that the numbers were not enough. She stayed for tea. She writes to you still." } },
				{ "'I'm sorry.' Nothing more.", { sanity = -1, setFlags = { "@sorry" }, next = { "5", 1 }, log = "She waited for more. There wasn't any more that was true. She nodded, in the end, and went down the stairs." } },
			} },
		{ key = "5", title = "Half the List", art = "training_hall",
			text = "There's a young A-rank who could take half your calls, if you trained them. Half your calls, and half your sponsors, and half your name. Your manager says don't. Your knees say do.",
			choices = {
				{ "Train them. Share the list.", { charisma = 1, sanity = 3, money = -3, setFlags = { "@shared" }, next = { "6", 2 }, log = "They were faster than you inside a year. It stung for a week. Then you slept eight hours, for the first time in a decade." } },
				{ "Carry it alone a while longer", { strength = 1, money = 4, sanity = -3, setFlags = { "@carried" }, next = { "6", 2 }, log = "A while longer. The phone agreed. The young A-rank signed with another district, and did well there." } },
			} },
		{ key = "6", title = "The Notebook, Full", art = "gate_site",
			text = "The kid from the tape is twenty now, with a license of his own. He holds out the notebook: full, to the last page. He has written down {weightKid}. 'What do I do with it?'",
			choices = {
				{ "'Start a new one. I'll share the list.'", req = { flags = { "@shared" } }, { sanity = 6, ending = "shared", log = "Three names on the list now. The phone rings a third as often. You eat the cake at birthdays, and ask for seconds." } },
				{ "'Keep it. It's yours to carry.'", { sanity = 3, charisma = 1, ending = "kid", log = "He kept it in his kit bag, for luck. He started a second one the same day. Page one is his own first clear." } },
				{ "'Put it away. The phone's ringing.'", req = { flags = { "@carried" } }, { strength = 1, sanity = -3, ending = "alone", log = "It was ringing. It was always ringing. You went. He stood at the tape with the notebook shut, and watched you go in." } },
			} },
	},
	after = {
		title = "The Boy with the Notebook", text = "A boy at a bus stop is writing down bus numbers in a notebook, with great care. He looks up at you as if he ought to know you, and then holds out the pen.",
		hello = "Sign it", helloLog = "You signed, under the 143 bus. 'Why did I ask you that?' he said. You said you got that a lot. You don't.",
		pass = "Tell him which bus is late", passLog = "'The 9 is always late,' you said. He wrote it down. Your phone was quiet in your pocket. It is always quiet now.",
		line = "In a world without Gates, {first}'s phone doesn't ring at birthday dinners.",
	},
}))

-- ── THE SIGNATURE ───────────────────────────────────────────────────────────
add(A.arc({
	id = "vouch", name = "The Signature", act = 4, era = "gates", who = "hunter", open = { 34, 50 },
	tokens = {
		vouchSearch = { { "@pockets", "You'd had everybody turn out their pockets, you first" }, { "@aside", "You'd asked Pil alone, and Pil had sworn" }, "You'd asked about it" },
		vouchSign = { { "@signed", "signed for Pil on the spot" }, { "@month", "made Pil carry for a month first" }, "signed for Pil" },
	},
	endings = {
		chain = { "Pil signed for eleven rookies in the end. Every one of the forms says, under 'vouched by': ask {first}.", fate = "fate_vouch" },
		one = { "{first} vouched for one rookie in a whole career. It was the right one." },
		gone = { "Pil left the team with a packed bag, and {first} never did find out where Pil went." },
	},
	beats = {
		{ key = "1", title = "The Signature", art = "assoc_plaza",
			text = "A rookie called Pil needs a licensed Hunter to sign for a second chance. The first license was lost at fifteen, for selling Gate scrap. Pil chose you from the list. 'You looked tired. So, experienced.'",
			choices = {
				{ "Sign", { charisma = 1, setFlags = { "@signed" }, next = { "2", 1 }, log = "Pil read your signature three times, as though it might be a trick. Then Pil folded the form very small and kept a hand on it." } },
				{ "'Carry for a month. Then I'll sign.'", { willpower = 1, setFlags = { "@month" }, next = { "2", 1 }, log = "Thirty days of crates. Pil dropped one, on the first day, and none after. You signed on day thirty, at the tape." } },
			} },
		{ key = "2", title = "Late", art = "gate_site",
			text = "Pil is late for the first three raids. On the fourth, Pil is an hour early, with hot breakfast for the whole team, which Pil plainly can't afford. The team is eating it and saying nothing.",
			choices = {
				{ "Ask why Pil was late", { charisma = 1, setFlags = { "@asked" }, next = { "3", 1 }, log = "Two buses and a long walk, from a room with no clock. You gave Pil your old alarm clock. Pil was never late again." } },
				{ "Dock the pay. Eat the breakfast.", { money = 1, setFlags = { "@docked" }, next = { "3", 1 }, log = "Fair is fair, you said. Pil nodded. It was a good breakfast. You noticed Pil hadn't kept any of it back." } },
			} },
		{ key = "3", title = "The Missing Crystal", art = "guild_office",
			text = "A mana crystal is missing from the team's haul. Nobody says a name. Everybody looks at Pil. Pil looks at the floor. Your signature is on Pil's license, and everyone here knows it.",
			choices = {
				{ "'Pockets out. All of us. Me first.'", { willpower = 1, setFlags = { "@pockets" }, next = { "4", 1 }, log = "You turned yours out first: keys, a mint, a receipt. Then the rest. Nothing. Pil's pockets held a bus pass and your old alarm clock." } },
				{ "Take Pil aside, later", { intelligence = 1, setFlags = { "@aside" }, next = { "4", 1 }, log = "'No,' said Pil. Just the one word. You wanted to believe it more than you did believe it, and Pil could tell." } },
			} },
		{ key = "4", title = "Under the Seat", art = "gate_site",
			text = "The crystal was in the porter's van all along, under a seat: a bag had split. {vouchSearch}. By the time anyone finds it, Pil has packed a bag, and is standing at the bus stop.",
			choices = {
				{ "Say sorry, in front of the team", { charisma = 1, sanity = 2, setFlags = { "@sorry" }, next = { "5", 1 }, log = "You said it loudly, at the bus stop, with the team behind you. The bus came. Pil let it go. Then let the next one go too." } },
				{ "'Unpack. You're on shield tomorrow.'", { willpower = 1, setFlags = { "@gruff" }, next = { "5", 1 }, log = "Pil looked at you for a long moment. 'That's your sorry, is it?' 'Yes.' 'It's rubbish,' said Pil, and unpacked." } },
				{ "Let the bus come", req = { flags = { "@aside" } }, { sanity = -4, ending = "gone", log = "You stood there with the right words in your mouth, and the bus came, and Pil got on it. The license came back by post." } },
			} },
		{ key = "5", title = "Pil's Gate", art = "gate",
			text = "A C-rank Gate. Your lead is down. Pil, in the second rank, has the only clear line to the boss. Pil doesn't move. Pil looks back at you, the way you once looked back at somebody, for the word.",
			choices = {
				{ "'Go.'", clash = A.monster(3, 0.9, "The C-rank boss"),
					win = { strength = 1, charisma = 1, setFlags = { "@clear" }, next = { "6", 3 }, log = "Pil went. It was over in four seconds. Pil stood there looking at both hands as if they belonged to someone else." },
					lose = { vitality = A.hurt(3, 0.6), setFlags = { "@clear" }, next = { "6", 3 }, log = "Pil went, and it turned on you instead. You kept it busy. Pil finished it, and then carried you out, crying and furious." } },
				{ "'Hold. Wait for me.'", { agility = 1, setFlags = { "@held" }, next = { "6", 3 }, log = "Pil held. You got there, and you took it together. 'I could have,' Pil said afterwards. 'I know,' you said. 'Next time.'" } },
			} },
		{ key = "6", title = "The Form", art = "assoc_plaza",
			text = "Pil is in the directory now: C-rank, team lead. Today Pil is at your door with a form, and behind Pil is a rookie with a record. You once {vouchSign}. 'What do I do?' says Pil.",
			choices = {
				{ "'What I did. I'll sign under you.'", { sanity = 6, charisma = 1, ending = "chain", log = "Two signatures. The rookie read them three times, as though they might be a trick, and folded the form very small." } },
				{ "'Your name, your choice.'", { sanity = 4, willpower = 1, ending = "one", log = "Pil thought about it on your doorstep for an hour. Then Pil made the rookie carry crates for a month. You laughed all day." } },
			} },
	},
	after = {
		title = "The Alarm Clock", text = "A young stranger at a market stall is selling old clocks, very seriously. One of them is exactly like an alarm clock you used to own. The stranger sees you looking, and winds it for you.",
		hello = "Buy the clock back", helloLog = "'Never been late since I got it,' said the stranger. 'Don't know where it came from.' You paid double. It felt like owing.",
		pass = "'Keep it. It suits you.'", passLog = "'It's for sale,' said the stranger, puzzled. 'Not that one,' you said. The stranger put it back under the counter, carefully.",
		line = "In a world without Gates, a clock seller called Pil is never late, and doesn't know why.",
	},
}))

-- ── THE FLAT NEXT DOOR ──────────────────────────────────────────────────────
add(A.arc({
	id = "return", name = "The Flat Next Door", act = 4, era = "any", open = { 36, 50 },
	tokens = {
		raCards = { { "@cooked", "You cooked every card with her, one by one" }, { "@recorded", "You have her voice telling every card, on tape" }, "You have all her recipe cards" },
		raToast = { { "@toast", "written out exactly, in your writing" }, { "@made", "left blank, with a jam stain where you made it instead" }, "the last one" },
	},
	endings = {
		cards = { "{first} cooked Mrs Ra's recipes for a street's worth of children who came home to empty flats.", fate = "fate_return" },
		box = { "{first} kept a box of recipe cards. The last card says: toast, jam, both sides." },
	},
	beats = {
		{ key = "1", title = "The Flat Next Door", art = "clinic",
			text = "The hospital rings. Mrs Ra from the flat next door, who fed you a thousand dinners when you were small, has had a fall. She has no family. She gave them your name. Her first words to you: 'You're thin.'",
			choices = {
				{ "Visit every Sunday", { sanity = 2, charisma = 1, setFlags = { "@sundays" }, next = { "2", 1 }, log = "Every Sunday at two. She was dressed and waiting by one. She said she wasn't. Her coat was on." } },
				{ "Pay for a good carer", { money = -3, setFlags = { "@carer" }, next = { "2", 1 }, log = "The carer lasted a month. 'She can't cook,' said Mrs Ra. So you came on Sundays after all, to be fed." } },
			} },
		{ key = "2", title = "The Recipe Cards", art = "apartment",
			text = "Mrs Ra's memory is going at the edges. She's writing every recipe on cards, while she can. One of them has a note: 'Too much salt. The way the child next door likes it.' That's you.",
			choices = {
				{ "Cook with her, card by card", { sanity = 3, strength = 1, setFlags = { "@cooked" }, next = { "3", 1 }, log = "She wouldn't let you measure. 'Hands know,' she said. Yours didn't. By the fortieth card, they were starting to." } },
				{ "Record her telling them", { intelligence = 1, sanity = 2, setFlags = { "@recorded" }, next = { "3", 1 }, log = "Nine hours of tape. Half of it is recipes. Half is her telling you that you hold a knife like a pencil." } },
			} },
		{ key = "3", title = "Chul", art = "apartment",
			text = "Today Mrs Ra thinks you are her brother Chul, who went to sea before you were born and never wrote. She's so glad he's come. She has made his soup. She is holding your sleeve.",
			choices = {
				{ "Be Chul for one afternoon", { charisma = 1, sanity = -1, setFlags = { "@chul" }, next = { "4", 1 }, log = "You told her the sea was fine, and you were sorry you hadn't written. She said she'd known you'd say that. She slept well." } },
				{ "Gently, tell her who you are", { willpower = 1, setFlags = { "@told" }, next = { "4", 1 }, log = "'Oh,' she said. 'The salty one.' She was sad for a minute, and then she gave you Chul's soup. It needed salt." } },
			} },
		{ key = "4", title = "The Nice Pen", art = "apartment",
			text = "The landlord could double the rent on Mrs Ra's flat. He has brought her a paper to sign, and a very nice pen. She has the pen in her hand when you walk in.",
			choices = {
				{ "Read the paper out, slowly", clash = chk("intelligence", 2, 5, 3, "A landlord and four pages of small print"),
					win = { intelligence = 1, setFlags = { "@read" }, next = { "5", 1 }, log = "Page three, line nine. You read it twice. Mrs Ra put down the pen, and then kept it. 'Nice pen,' she told him. 'Out.'" },
					lose = { money = -2, setFlags = { "@read" }, next = { "5", 1 }, log = "You missed the clause. You paid a lawyer to find it. Worth every won. Mrs Ra kept the pen." } },
				{ "Move her in with you", { money = -2, sanity = 2, setFlags = { "@moved" }, next = { "5", 1 }, log = "She brought one suitcase and four pans. Your kitchen has been hers ever since. You have been told where things go." } },
			} },
		{ key = "5", title = "The Last Card", art = "apartment",
			text = "She's very tired now. There's one card left, blank. She wants your dish on it: the first thing you ever made her. You were nine. It was burnt toast, with jam on both sides.",
			choices = {
				{ "Write it down exactly", { sanity = 3, setFlags = { "@toast" }, next = { "6", 1 }, log = "'Burn the toast. Jam, both sides. Serve with pride.' She read it, and laughed until she had to be patted on the back." } },
				{ "Make it for her instead", { sanity = 3, charisma = 1, setFlags = { "@made" }, next = { "6", 1 }, log = "She ate all of it. 'Still terrible,' she said, and licked the jam off her thumb. She kept the plate by her bed." } },
			} },
		{ key = "6", title = "A Thousand Dinners", art = "apartment",
			text = "Mrs Ra died in her sleep, at eighty-six, with her coat on a chair. She left you one box. {raCards}. The last card is {raToast}. Outside, a child is sitting on the stairs with a door key on a string.",
			choices = {
				{ "Ask the child if they're hungry", { sanity = 6, charisma = 1, ending = "cards", log = "'A bit,' said the child. You made card number one. Too much salt. The child had seconds, and came back on Tuesday." } },
				{ "Put the box where you'll see it", { sanity = 4, ending = "box", log = "On the shelf over the cooker, where the steam gets it. She'd have said that was the wrong place. It's the right place." } },
			} },
	},
}))

-- ── THE PIGEONS ─────────────────────────────────────────────────────────────
add(A.arc({
	id = "bench", name = "The Pigeons", act = 4, era = "any", open = { 36, 50 },
	tokens = {
		benchDal = { { "@angle", "'You shouted the angle. I went left.'" }, { "@proud", "'You shouted that you were proud either way.'" }, "'You were my first coach.'" },
		benchHalf = { { "@onegoal", "asked them for just one goal" }, { "@swap", "swapped all their positions for a laugh" }, "got them through a 6-0 half-time" },
	},
	endings = {
		pigeons = { "The Pigeons have never won the league. They have had the same coach for thirty years, and a waiting list.", fate = "fate_bench" },
		season = { "{first} coached one season of under-elevens, came eighth out of nine, and kept the whistle." },
	},
	beats = {
		{ key = "1", title = "The Pigeons", art = "school",
			text = "The youth league needs a coach for the under-elevens nobody wants: the Pigeons, who lost every game last year, one of them 19-0. The last coach left a whistle, and a note. The note says 'Sorry.'",
			choices = {
				{ "Take the whistle", { charisma = 1, sanity = 1, setFlags = { "@whistle" }, next = { "2", 1 }, log = "Eleven children looked up at you. One was eating grass. 'Are you staying?' said the smallest. It was a fair question." } },
				{ "Take it for one season", { intelligence = 1, setFlags = { "@oneseason" }, next = { "2", 1 }, log = "'One season,' you told them. 'That's what the last four said,' said the smallest. 'They didn't last one.'" } },
			} },
		{ key = "2", title = "Dal and Yuna", art = "school",
			text = "Your goalkeeper, Dal, is frightened of the ball, and very good at sums. Your striker, Yuna, can score from anywhere, and has never passed to anyone in her life. The first game is on Saturday.",
			choices = {
				{ "Teach Yuna to pass", clash = chk("charisma", 2, 4, 3, "Yuna, with the ball under her arm"),
					win = { charisma = 1, setFlags = { "@pass" }, next = { "3", 1 }, log = "She passed once, on Saturday, to see what would happen. Someone else scored. She stared at them as if they'd done a magic trick." },
					lose = { setFlags = { "@pass" }, next = { "3", 1 }, log = "She said passing was 'giving up, but sideways'. She scored four on Saturday. The Pigeons lost 9-4. A record." } },
				{ "Teach Dal the angles", { intelligence = 1, setFlags = { "@angles" }, next = { "3", 1 }, log = "You drew the goal as a sum. Dal's face cleared. 'Oh,' said Dal. 'It's just triangles coming at you.' He saved three." } },
			} },
		{ key = "3", title = "Half-Time", art = "school",
			text = "Half-time against the best team in the league. Six-nil down. Their coach is laughing with the parents. Eleven Pigeons are looking at their boots. One of them is, again, eating grass.",
			choices = {
				{ "'Second half: get me one goal.'", { willpower = 1, setFlags = { "@onegoal" }, next = { "4", 1 }, log = "They got it in the last minute, off somebody's knee. 11-1. The Pigeons did a lap of honor. The other team just watched." } },
				{ "Swap all their positions, for fun", { luck = 1, sanity = 2, setFlags = { "@swap" }, next = { "4", 1 }, log = "Dal went up front and scored with his face. Yuna went in goal and saved everything, crossly. It finished 6-3." } },
			} },
		{ key = "4", title = "The Nephew", art = "school",
			text = "A dad offers you his nephew for the cup game: 'ten', by the form. The boy is fourteen if he's a day, and has the start of a mustache. The Pigeons have never won a cup game. Not one.",
			choices = {
				{ "Send the nephew home", { willpower = 1, sanity = 2, setFlags = { "@fair" }, next = { "5", 1 }, log = "The Pigeons lost 5-2, as themselves. Yuna passed twice. The nephew watched from the fence, and clapped. Good lad." } },
				{ "Play him for ten minutes", { luck = 1, sanity = -3, setFlags = { "@ringer" }, next = { "5", 1 }, log = "He scored four. The Pigeons won, and didn't cheer. 'That wasn't us,' said the smallest. You gave the cup back on Monday." } },
			} },
		{ key = "5", title = "The Last Saturday", art = "school",
			text = "Last game of the season. A draw gets the Pigeons off the bottom, for the first time ever. One-all. Last minute. A penalty against you. In goal, Dal turns round and looks at you.",
			choices = {
				{ "Shout the angle", { intelligence = 1, setFlags = { "@angle" }, next = { "6", 8 }, log = "'LEFT!' Dal went left. So did the ball. Nobody has ever looked so surprised to be holding a football. Eighth out of nine!" } },
				{ "'I'm proud of you either way!'", { charisma = 1, sanity = 2, setFlags = { "@proud" }, next = { "6", 8 }, log = "The ball went in. Dal grinned anyway. Ninth again. The Pigeons carried you off the pitch regardless, and dropped you." } },
			} },
		{ key = "6", title = "The Photograph", art = "apartment",
			text = "A photo in the post: a university team, with a tall goalkeeper in the middle. Dal. On the back: {benchDal} And in another hand, Yuna's: 'I pass now. Sometimes.' You once {benchHalf}.",
			choices = {
				{ "Pin it up in the Pigeons' hut", req = { flags = { "@whistle" } }, { sanity = 6, ending = "pigeons", log = "It's next to thirty team photos. This year's smallest asked who they were. 'Pigeons,' you said. 'Same as you.'" } },
				{ "Go and blow the whistle, once", { sanity = 5, charisma = 1, ending = "pigeons", log = "You went down to the pitch on Saturday, just to watch. They were short of a coach. Somebody handed you a note. It said 'Sorry.'" } },
				{ "Hang it by the old whistle", { sanity = 4, ending = "season", log = "One season. Eleven children. You can still name every one of them, and the one who ate grass is a gardener now." } },
			} },
	},
}))

-- ── THE KID ON THE WALL ─────────────────────────────────────────────────────
add(A.arc({
	id = "pupil", name = "The Kid on the Wall", act = 5, era = "any", open = { 56, 70 },
	tokens = {
		pupilTale = { { "@tall", "Rin has told the whole school the exciting version of you" }, { "@true", "Rin has told the whole school about you, and made it a bit bigger" }, "Rin has told the school about you" },
		pupilFix = { { "@together", "the radio you mended together" }, { "@alone", "the radio Rin took apart alone" }, "that old radio" },
	},
	endings = {
		pupil = { "Rin tells people about an old neighbor who answered every 'why'. Rin answers them too, now.", fate = "fate_pupil" },
		wall = { "There's a low wall outside {first}'s old door. Children still sit on it, and kick it, and ask things." },
	},
	beats = {
		{ key = "1", title = "The Kid on the Wall", art = "street",
			text = "A kid sits on the wall outside your door every day after school, kicking it. Twelve or so, called Rin, with a door key on a string. Today the kicking stops. 'What did you used to be?'",
			choices = {
				{ "Tell the true version", { sanity = 2, setFlags = { "@true" }, next = { "2", 1 }, log = "It took ten minutes. 'Is that it?' said Rin. 'That's most of it.' Rin thought about it. 'Why?' said Rin. So it began." } },
				{ "Tell the exciting version", { charisma = 1, setFlags = { "@tall" }, next = { "2", 1 }, log = "You put in a chase and took out the paperwork. Rin's eyes went round. You felt wonderful, and slightly worried." } },
			} },
		{ key = "2", title = "The Broken Radio", art = "apartment",
			text = "Rin has brought you a broken radio from a skip, 'to see if you're any good'. You are not sure you are, any more. Your glasses are on your head. The screwdriver is somewhere.",
			choices = {
				{ "Mend it together, slowly", { intelligence = 1, sanity = 2, setFlags = { "@together" }, next = { "3", 1 }, log = "Three afternoons. It only gets one station, and that one is all trumpets. Rin carries it everywhere." } },
				{ "Let Rin take it apart alone", { willpower = 1, setFlags = { "@alone" }, next = { "3", 1 }, log = "Forty-one pieces on your table, and a child who now knows what each one does. It never worked again. Worth it." } },
			} },
		{ key = "3", title = "The Report Card", art = "apartment",
			text = "Rin's report card is bad, apart from one line from one teacher: 'Asks why. Constantly.' Rin's mother works two jobs. She asks, at your door, if you would mind keeping an eye.",
			choices = {
				{ "Homework at your table, daily", { intelligence = 1, setFlags = { "@table" }, next = { "4", 1 }, log = "Four o'clock, every day. You relearned long division. You had been doing it wrong for fifty years, and nobody had said." } },
				{ "Teach Rin what you really know", { charisma = 1, setFlags = { "@trade" }, next = { "4", 1 }, log = "Everything your working life had taught you, a bit at a time. Rin's marks stayed bad. Rin's questions got very good." } },
			} },
		{ key = "4", title = "The Talk", art = "school",
			text = "{pupilTale}. Now the school has asked you to give a talk. Two hundred children. Rin has gone gray with fright, and is studying the floor of your kitchen.",
			choices = {
				{ "Give the talk as yourself", { willpower = 1, sanity = 2, setFlags = { "@honest" }, next = { "5", 2 }, log = "The plain version. Somewhere in the middle the hall went quiet, the good kind. Rin sat up straighter, row by row." } },
				{ "Play along, just this once", { charisma = 1, luck = 1, setFlags = { "@played" }, next = { "5", 2 }, log = "You did the chase, with actions. Two hundred children cheered. Rin whispered 'thank you'. You both knew it was a loan." } },
			} },
		{ key = "5", title = "Midnight", art = "apartment",
			text = "Rin is fifteen, and doesn't sit on the wall now. There's a crowd Rin runs with. Tonight a shop window got broken. It's midnight, and Rin is at your door, not saying why.",
			choices = {
				{ "Let Rin in. Ask nothing till morning.", { sanity = 1, charisma = 1, setFlags = { "@in" }, next = { "6", 3 }, log = "Rin slept on your sofa with the radio on. In the morning Rin told you all of it, and then went and told the shop." } },
				{ "'Tell me what happened first.'", { willpower = 1, setFlags = { "@first" }, next = { "6", 3 }, log = "Rin told you on the doorstep, in the cold. It hadn't been Rin. It had been near enough. You went to the shop together." } },
			} },
		{ key = "6", title = "The Wall", art = "street",
			text = "Rin is eighteen, and off to a job in another city in the morning. Rin sits on your wall one last time, with {pupilFix} in a bag. The kicking stops. 'What did you used to be?'",
			choices = {
				{ "'Somebody's neighbor. Best job I had.'", { sanity = 7, ending = "pupil", log = "Rin nodded for a while. 'Why?' said Rin, and grinned, and didn't wait for an answer. Rin rings on Sundays." } },
				{ "'Ask me when you're back.'", { sanity = 5, charisma = 1, ending = "wall", log = "Rin came back at New Year, and asked. By then there was a new kid on the wall. Rin sat down next to them." } },
			} },
	},
}))

-- ── THE BOAT IN THE YARD ────────────────────────────────────────────────────
add(A.arc({
	id = "boat", name = "The Boat in the Yard", act = 5, era = "any", open = { 56, 70 },
	tokens = {
		boatName = { { "@sorry", "the SORRY" }, { "@maybe", "the MAYBE" }, "the boat" },
		boatCrew = { { "@alone", "Nobody has helped you with any of it, and it shows in the left side" }, { "@street", "Half the street has hammered a nail into it, and some of them hit it" }, "It's nearly a boat" },
	},
	endings = {
		sailed = { "{first} built a boat in a yard forty miles from the sea, and sailed it. Once. It was enough." },
		moored = { "There's a boat in the school yard with {first}'s name under the seat. It's been to the moon, mostly." },
	},
	beats = {
		{ key = "1", title = "The Boat in the Yard", art = "street",
			text = "There's half a boat for sale. It's the front half. The man wants nothing for it, and he'll even bring it round. You live forty miles from the sea. You've never been on a boat.",
			choices = {
				{ "Say yes before you can think", { luck = 1, sanity = 2, setFlags = { "@sorry" }, next = { "2", 1 }, log = "It wouldn't go through the gate, so they took the gate off. You painted a name on it that night, for the neighbors: SORRY." } },
				{ "Measure the yard first", { intelligence = 1, setFlags = { "@maybe" }, next = { "2", 1 }, log = "It fits, if you never want to open the back door again. You thought about that for a week. You called it MAYBE." } },
			} },
		{ key = "2", title = "The Other Half", art = "workshop",
			text = "You've read three books. They all start: 'First, take your boat.' It needs a back, a floor, and a great many things you can't pronounce. It's raining into it. It holds the rain very well.",
			choices = {
				{ "Learn it alone, plank by plank", { willpower = 2, setFlags = { "@alone" }, next = { "3", 1 }, log = "You made one plank eleven times. The twelfth one fitted. You went and sat in the boat in the dark, and didn't tell anybody." } },
				{ "Put a sign up: HELP. TEA GIVEN.", { charisma = 2, setFlags = { "@street" }, next = { "3", 1 }, log = "A baker, two sisters and a man who was only lost. None of them knew anything about boats either. It took four pots of tea." } },
			} },
		{ key = "3", title = "What It's For", art = "street",
			text = "{boatCrew}. A woman stops at the fence. She looks at {boatName} for a long time. 'My brother had one of those,' she says. 'In the yard. Thirty years. He never put it in the water. He always said: next summer.'",
			choices = {
				{ "Write a date on the side", { willpower = 1, sanity = 1, setFlags = { "@date" }, next = { "4", 1 }, log = "The first of June. In big letters, in the paint that doesn't come off. You've felt sick ever since. It's lovely." } },
				{ "Ask her what his was called", { charisma = 1, sanity = 2, setFlags = { "@his" }, next = { "4", 1 }, log = "'HURRY UP,' she said. 'I painted it on myself.' She came back the next day with his good hammer." } },
			} },
		{ key = "4", title = "Forty Miles", art = "street",
			text = "It's done. It's a boat. It's also a foot wider than the road, and the sea's where it always was. The police have been very nice about it. 'You could take it apart again,' says one of them.",
			choices = {
				{ "Move it at night, with everybody", { strength = 1, charisma = 1, setFlags = { "@night" }, next = { "5", 1 }, log = "Forty miles at walking speed, with a lamp at each corner. People came out in their slippers. Some of them walked along for a bit." } },
				{ "Ask the river", { luck = 1, intelligence = 1, setFlags = { "@river" }, next = { "5", 1 }, log = "The stream behind the bins joins a river. The river goes to the sea. Nobody had ever asked it. You got stuck under nine bridges." } },
			} },
		{ key = "5", title = "The Water", art = "hunter_riverside",
			text = "The first of June. {boatName} is on the sand. Everybody's come, and somebody's brought a flag. The water's gray, and a lot bigger than it looked in the books. You can see your own hands shaking.",
			choices = {
				{ "Push off", { sanity = 7, willpower = 1, ending = "sailed", log = "It floated. It went round in a circle, and then it went round in a better one. You were out for nineteen minutes. You shouted the whole time." } },
				{ "Let the children have it", { sanity = 6, charisma = 2, ending = "moored", log = "Eleven of them climbed in, there on the sand, and were pirates until it got dark. You never did put it in the water. It didn't seem to mind." } },
			} },
	},
}))

-- ── EVERYONE WHO'S LEFT ─────────────────────────────────────────────────────
add(A.arc({
	id = "reunion", name = "Everyone Who's Left", act = 5, era = "any", open = { 58, 70 },
	tokens = {
		reunionOld = {
			{ "arc_stall_on", "Granny Oh's daughter, with a tray of dumplings" }, { "arc_club_on", "Jun from the roof, with a pigeon badge on" },
			{ "arc_stray_on", "the kid from your street, with a dog that has one ear up" }, { "arc_rival_on", "Maru, in running shoes" },
			{ "arc_letters_on", "Sol, who came six hours by bus" }, "a school friend you'd half forgotten",
		},
		reunionWork = {
			{ "arc_class_on", "Geon, with his shoes in his hand" }, { "arc_desk_on", "Ms Tak, with a red pen" },
			{ "arc_bench_on", "Dal the goalkeeper, who is very tall now" }, { "arc_return_on", "a child you fed from Mrs Ra's cards, grown up" },
			"somebody from your first job",
		},
		reunionHwan = { { "@mended", "Hwan is here, with the ladder, as a joke" }, { "@posted", "Hwan sent a card, and an apology for the ladder" }, "Hwan isn't here" },
	},
	endings = {
		saturday = { "On the last Saturday of every month, a hall fills with people who met because of {first}. The urn is always on.", fate = "fate_reunion" },
		once = { "{first} filled a hall three years running, and then let it go. The hall got booked anyway." },
	},
	beats = {
		{ key = "1", title = "Everyone Who's Left", art = "hall",
			text = "The community hall is free on the last Saturday of the month. You have an idea you can't shake: everyone, in one room, once. The list starts with {reunionOld}, and {reunionWork}.",
			choices = {
				{ "Invite everyone, even the hard ones", { charisma = 1, willpower = 1, setFlags = { "@everyone" }, next = { "2", 1 }, log = "Forty-one names. You ran out of stamps twice. The woman at the post office asked if you were standing for something." } },
				{ "Only the ones you're sure of", { sanity = 2, setFlags = { "@safe" }, next = { "2", 1 }, log = "Nineteen names. You crossed one out, wrote it in again, and crossed it out. The paper's nearly through at that spot." } },
			} },
		{ key = "2", title = "The First Saturday", art = "hall",
			text = "The hall. Forty chairs. Twenty past, and nobody. The urn is boiling. Then the door bangs: {reunionOld}, an hour early by mistake, and furious with the bus.",
			choices = {
				{ "Put them in charge of the urn", { charisma = 1, setFlags = { "@urn" }, next = { "3", 1 }, log = "By four there were thirty people, and one very bossy urn. Somebody had brought a cake shaped like nothing on earth." } },
				{ "Sit and wait together", { sanity = 2, setFlags = { "@waited" }, next = { "3", 1 }, log = "You sat on two of forty chairs and talked for an hour. Then the rest came, all at once. It was the same bus." } },
			} },
		{ key = "3", title = "The Hard Letter", art = "apartment",
			text = "One name isn't on any list: Hwan. You fell out thirty years ago over a borrowed ladder, and a word said in temper. This year's invitation is written. The stamp is on. It's in your hand.",
			choices = {
				{ "Post it", { willpower = 1, setFlags = { "@posted" }, next = { "4", 1 }, log = "You let go of it at the box before you could think. It made the small sound letters make. No taking it back." } },
				{ "Take it round by hand", clash = chk("charisma", 2, 5, 3, "Hwan, and thirty years"),
					win = { charisma = 1, sanity = 3, setFlags = { "@mended" }, next = { "4", 1 }, log = "Hwan opened the door, looked at you, and said: 'I've still got your ladder.' You both laughed until a neighbor came out." },
					lose = { sanity = -1, setFlags = { "@posted" }, next = { "4", 1 }, log = "Hwan took the letter through a gap in the door, and shut it. But Hwan took it. You heard it being opened as you left." } },
				{ "Put it in the drawer", { sanity = -2, setFlags = { "@drawer" }, next = { "4", 1 }, log = "It's in the drawer with the stamp on. A stamp doesn't go off. That's what you tell yourself." } },
			} },
		{ key = "4", title = "The Speech", art = "hall",
			text = "The second Saturday, and the hall is full. {reunionHwan}. Then {reunionWork} climbs on a chair. 'I asked around! As a child, this one {spAsk}.' Everyone looks at you.",
			choices = {
				{ "Stand up and tell the whole story", { charisma = 1, sanity = 3, setFlags = { "@story" }, next = { "5", 1 }, log = "You told it properly, with the bad parts in. Nobody left. Somebody at the back said, 'That explains a lot.'" } },
				{ "Throw a bread roll", { luck = 1, sanity = 3, setFlags = { "@roll" }, next = { "5", 1 }, log = "A direct hit. The hall cheered. The speech went on anyway, with crumbs, and got worse, and you loved all of it." } },
			} },
		{ key = "5", title = "The Empty Chair", art = "hall",
			text = "The third Saturday. One chair is empty this year. Everyone in the hall knows whose it was, and nobody has moved it. They are waiting to see what you do with it.",
			choices = {
				{ "Keep the chair at the table", { sanity = 2, willpower = 1, setFlags = { "@chair" }, next = { "6", 1 }, log = "You put a cup of tea in front of it. By the end somebody had finished the tea. Nobody owned up. That felt right." } },
				{ "Give the chair to someone new", { charisma = 1, sanity = 2, setFlags = { "@new" }, next = { "6", 1 }, log = "A girl of nine who'd come with her grandfather. She asked whose chair it was. Eleven people told her, all at once." } },
			} },
		{ key = "6", title = "The Last Saturday of the Month", art = "hall",
			text = "You're tired this year, and the hall wants booking for the next. The list is by the urn. People who met in this room have started things: a choir, a football team, one very bad band.",
			choices = {
				{ "Book it, and hand someone the list", { sanity = 7, charisma = 1, ending = "saturday", log = "You gave the list to the bossy one from the urn. They'd wanted it for years. You get to just turn up now, and eat cake." } },
				{ "Let this one be the last", { sanity = 5, ending = "once", log = "You said so at the end, and thanked them. They clapped for a long time. Then they went and booked the hall themselves." } },
			} },
	},
}))

return out
