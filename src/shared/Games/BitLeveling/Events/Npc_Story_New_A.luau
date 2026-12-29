--[[
	THEIR STORIES: THE NEW PEOPLE, A (ORIGINAL GAME CONTENT). Children, elders, neighbours and
	family friends (RosterNew_A.luau):

		Dodam Seong      the playground's guard, and what happens to the cardboard shield
		Saebyeok Nam     a girl who draws what is inside a Gate she has never seen
		Nabi Ok          a child detective: a crow, then a real case, then a card through your door
		Sarang Bu        the classmate who has to beat you, and the one race nobody could win
		Malsoon Bae      forty-four neighbours, one clipboard, and who holds it after her
		Geumja Hwangbo   the dry-cleaner who wants someone worth teaching
		Agnes Okafor     the kettle at every shelter, and the nurse who won't sit down
		Dalja Seomun     awakened at seventy: one cleared Gate, and something to be careful for
		Yunjae Bo        the 'uncle' paying back a year of dinners in pears
		Dongha Lee       a firefighter who only counts the ones he didn't reach

	Every story is four beats along any path, branches on what you do, and its last beat has a
	choice that is only there if you made a certain earlier one (it names it). Children here are
	never hurt and never in a fight. Built with Events/Npc_Kit.luau.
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

-- ── Dodam Seong: the guard ────────────────────────────────────────────────────
add(K.story("npc_dodam_seong", {
	{ key = "1", title = "The Soggy Shield",
		text = "It rained on <N>'s shield. The fridge box has gone soft and sad, and guard duty starts at four. <N> is holding it up with both arms so it looks all right. It doesn't look all right.",
		choices = {
			{ label = "Build a new one together", result = { close = true, setFlags = { "@built" }, next = "2", sanity = 1, log = "Three boxes, a roll of tape, and a handle made from a coat hanger. <N> painted an eye on it 'so it can keep watch'. It's lopsided. It's perfect." } },
			{ label = "Buy a plastic one", result = { next = "2", log = "A real toy shield, red, with a lion. <N> turned it over. 'It's very nice,' <N> said, politely, and put it under the bench. The soggy one went back on guard." } },
		} },
	{ key = "2", title = "The Plan",
		text = "The siren test goes off, and eleven small children on the playground freeze. <N> shouts 'EVERYBODY BEHIND ME!' Then <N> remembers the plan: shout very loud, and get a grown-up. <N> looks round for one. <N> is looking at you.",
		choices = {
			{ label = "Walk them to the shelter, guard last", clash = chk("charisma", 2, 5, 3, "Eleven children and a siren"),
				win = { close = true, charisma = 1, next = "3", log = "Eleven children in a line, and <N> at the back, walking backwards 'to guard the rear'. It was only a test. Nobody told <N>. The shelter warden saluted." },
				lose = { next = "3", log = "They scattered like marbles. Lucky it was only a test. <N> found four of them personally, and has not let you forget it." } },
			{ label = "Say it's only a test", result = { next = "3", log = "'I KNOW,' said <N>, who hadn't. 'I was testing YOU.'" } },
		} },
	{ key = "3", title = "Guarding Is for Babies",
		text = "<N> is bigger now. The other kids say guarding is for babies. The shield is behind the bins, and <N> is on the swings, not looking at it. 'I don't even care,' <N> says, before you've said a word.",
		choices = {
			{ label = "Say a guard is a guard at any size", result = { close = true, next = { "4a", 2 }, log = "<N> thought about it for a whole day. Next afternoon the shield was back, with a second eye painted on. 'For older guards,' <N> said. 'Don't make it a thing.'" } },
			{ label = "Say it's all right to grow out of it", result = { next = { "4b", 2 }, log = "<N> nodded, very grown up about it. The shield stayed behind the bins till the bin men came. You saw <N> watch the lorry go." } },
		} },
	{ key = "4a", title = "The Real Guard",
		text = "A very small child is lost by the swings, crying. <N> gets there before any grown-up, kneels down, and says, 'The password's please. You're safe. I'm the guard.' The crying slows down. It's the plan. It's a good plan.",
		choices = {
			{ label = "Bring the shield you built together", requires = { flags = { "@built" } }, result = { close = true, sanity = 3, log = "The coat-hanger handle still held. <N> gave it to the small one to carry to the lost-child desk. 'Deputy,' <N> explained. 'You start by holding the shield.'" } },
			{ label = "Let the guard work", result = { close = true, sanity = 2, log = "<N> stayed at the desk till the mum came. 'How did you know what to do?' she asked. 'It's the plan,' said <N>." } },
		} },
	{ key = "4b", title = "Retired",
		text = "You pass the playground. A new, tiny child is at the gate behind a cardboard shield, shouting 'Halt!' at pigeons. <N>, all legs now, is leaning on the fence and very carefully not watching. There's tape on <N>'s fingers.",
		choices = {
			{ label = "Ask the new guard for the password", result = { close = true, sanity = 2, log = "'Please,' you said. You were let in. <N> looked at the sky and tried very hard not to grin." } },
			{ label = "Ask <N> who made the shield", result = { close = true, sanity = 2, log = "'Dunno,' said <N>. 'Somebody good.' The eye on it was painted the same way as the old one." } },
		} },
}, { after = {
	text = "A child stands at the playground gate holding a dustbin lid like a shield. 'Halt!' Nothing has ever come out of a slide in this world. The child guards it anyway. You nearly say a password. You can't think why.",
	hello = "Say 'please'", helloLog = "'Correct!' said <N>, amazed. 'How did you KNOW?' You've no idea.",
} }))

-- ── Saebyeok Nam: page nine ───────────────────────────────────────────────────
add(K.story("npc_saebyeok_nam", {
	{ key = "1", title = "Page Nine",
		text = "A Gate has stood by the bus depot for three days, taped off. The raid's on Friday. <N> shows you page nine: six things with long arms, and a big one at the back 'that the others are scared of'. She's never been within a street of it. 'What if I'm right?'",
		choices = {
			{ label = "Take the page to the Association", result = { setFlags = { "@told" }, next = "2", log = "The clerk nearly laughed. Then he copied it. On Friday the team found six with long arms and a big one at the back. A man in a suit came to school asking for <N>." } },
			{ label = "Keep it between you", result = { close = true, setFlags = { "@kept" }, next = "2", log = "Friday's news: six monsters with long arms, and a boss at the back. 'They'd make it a job,' she said. You kept page nine in your maths book." } },
		} },
	{ key = "2", title = "The Art Cupboard",
		text = "Somebody's found out. There's an Association tester in the head's office with a measuring device, and <N> is in the art cupboard with the door shut. 'I don't want a rank,' she says through the door. 'I only want to know why.'",
		choices = {
			{ label = "Go in with her", clash = chk("charisma", 2, 5, 3, "A girl in a cupboard"),
				win = { close = true, next = "3", log = "You held the sketchbook. She held the device. No mana at all. The tester frowned at page nine. 'Not a Hunter. I don't know what you are.' She looked oddly pleased." },
				lose = { next = "3", log = "She went in alone, sleeves pulled over her hands. No mana. No rank. The tester kept a copy of page nine. She didn't speak to you till Thursday." } },
			{ label = "Tell them she's gone home", result = { close = true, next = "3", log = "The tester left a card. She came out at four with paint on her elbow. That week she drew you. You looked better than you do." } },
		} },
	{ key = "3", title = "The Contract",
		text = "A small guild offers <N> money to sit near each Gate before a raid and draw what's inside. It would save lives. It would also mean every picture she makes is a monster. She's written them a contract of her own: Tuesdays and Fridays only.",
		choices = {
			{ label = "Back her terms", clash = chk("intelligence", 2, 6, 3, "A guild's contract man"),
				win = { close = true, intelligence = 1, next = { "4", 2 }, log = "You read the small print aloud until he gave in. Two days a week. The other five she draws what she likes. That month it was mostly hands." },
				lose = { next = { "4", 2 }, log = "He wouldn't budge. She wouldn't sign. Now she does it for nothing, for one porter team she likes. They bring her pencils." } },
			{ label = "Say she owes nobody her pencils", result = { next = { "4", 2 }, log = "She tore the contract in four, neatly. 'I'll draw for the ones who ask nicely.' A porter team asked nicely." } },
		} },
	{ key = "4", title = "The Show",
		text = "A small gallery, a Tuesday: <N>'s first show. One wall is monsters, each with a date and the words 'nobody was hurt'. The other wall is everything else: hands, buses, a rabbit, the back of your head in maths. She's hiding behind the drinks table.",
		choices = {
			{ label = "Bring page nine, from your maths book", requires = { flags = { "@kept" } }, result = { close = true, sanity = 3, log = "She laughed out loud. People turned round, which she hated. She pinned it up herself, in the middle. Under it she wrote: 'First one. A friend kept it.'" } },
			{ label = "Stand with her till she comes out", result = { close = true, sanity = 2, log = "It took twenty minutes. Then someone asked about the rabbit, and she talked for half an hour. She still doesn't know why she can draw them. She's stopped minding." } },
		} },
}, { after = {
	text = "A young woman on the bus is sketching the other passengers, fast and very well. She catches you looking and covers the page with her arm, a habit from somewhere. There has never been a Gate to draw here. The page has a rabbit on it.",
	hello = "Say it's a good rabbit", helloLog = "'It's a terrible rabbit,' said <N>, and showed you a better one.",
} }))

-- ── Nabi Ok: inquiries ────────────────────────────────────────────────────────
add(K.story("npc_nabi_ok", {
	{ key = "1", title = "The Missing Parcels",
		text = "Parcels are going missing from your building's hall. <N> has a list of suspects (you're on it, 'for fairness'), a timeline, and a hair. 'It's the man in 402. He looks shifty.' The man in 402 is a night porter. He looks tired.",
		choices = {
			{ label = "Help her find real proof", result = { close = true, intelligence = 1, next = "2", log = "You taught her that 'shifty' isn't 'did it'. She crossed out 402. She was cross for a day. Then she ruled a new column: PROOF." } },
			{ label = "Tell her to leave 402 alone", result = { next = "2", log = "'That's what an accomplice would say.' She moved you up the list." } },
		} },
	{ key = "2", title = "The Stake-Out",
		text = "Four hours behind the hall radiator with a torch and a flask of barley tea, and <N> has her answer. A crow. It comes in the top window and takes the small parcels. She has a feather. She's a bit let down. 'I wanted a mastermind.'",
		choices = {
			{ label = "Say a crow IS a mastermind", result = { close = true, next = "3", log = "She thought about it. 'It did plan a route.' The residents' committee gave her a certificate. It's pinned over her bed, next to the feather." } },
			{ label = "Help her write it up for the board", result = { charisma = 1, next = "3", log = "CASE CLOSED: CROW. Three pages and a diagram. The man in 402 read it all and left her a bag of sweets: 'From a former suspect.'" } },
		} },
	{ key = "3", title = "A Real One",
		text = "<N> knocks, white in the face, notebook shut. She's seen something real: a guild man paying a broker in the car park, and the rank on a Gate's sign changed after. It's on page thirty, with times. 'I wrote it down. Now I wish I hadn't.'",
		choices = {
			{ label = "Take it to the Association together", clash = chk("willpower", 2, 6, 3, "A front desk that doesn't want to know"),
				win = { close = true, willpower = 2, next = { "4", 3 }, log = "You stood at the desk till someone senior came down. A week later the sign was changed back and the guild man was gone. Nobody told <N> she'd done it. She knew." },
				lose = { next = { "4", 3 }, log = "The desk took a copy and said they'd 'look into it'. <N> wrote: 'Day 9. Still looking into it.' She kept counting. On day 40, the sign changed." } },
			{ label = "Tell her to tear the page out", result = { cold = true, setFlags = { "@tore" }, next = { "4", 3 }, log = "She tore it out, folded it small, and gave it to you. 'You keep it, then.' She wrote nothing down for a month. That wasn't like her." } },
		} },
	{ key = "4", title = "N. Ok, Inquiries",
		text = "A card comes through your door. N. OK, INQUIRIES. LOST THINGS FOUND. FEES BY ARRANGEMENT. On the back, in handwriting you know: 'First client free. You were my first witness.'",
		choices = {
			{ label = "Give her back page thirty", requires = { flags = { "@tore" } }, result = { close = true, sanity = 2, log = "The page you'd told her to tear out. 'I should've been braver.' 'You were ten.' It hangs behind her desk now: the one she didn't solve." } },
			{ label = "Hire her to find something small", result = { close = true, sanity = 2, charisma = 1, log = "You'd lost a glove in March. She found it in four days, with a written report. Page one began: 'The client came in at 7:42.'" } },
		} },
}, { after = {
	text = "A girl of about ten sits on a doorstep with a notebook, writing down number plates. There's nothing to investigate in this quiet world. She's investigating it anyway. She looks up at you, narrows her eyes, and writes something.",
	hello = "Ask what she wrote", helloLog = "'Suspicious person, friendly,' <N> read out. 'You're on the list. For fairness.'",
} }))

-- ── Sarang Bu: a win she's sure of ────────────────────────────────────────────
add(K.story("npc_sarang_bu", {
	{ key = "1", title = "Lane Four",
		text = "Sports day, the two hundred metres. <N> is in lane four and you're in five. She's trained since March. She has new spikes. On the line she says, without turning her head, 'If you let me win, I'll know. And I'll never forgive you.'",
		choices = {
			{ label = "Run flat out", clash = chk("strength", 2, 5, 3, "<N> in new spikes"),
				win = { strength = 1, next = "2", log = "You won by a shoulder. She shook your hand so hard it hurt. 'Again next year.' She'd never looked happier." },
				lose = { close = true, next = "2", log = "She won by a shoulder. She looked at you for a long second. 'You ran. You really ran.' The ribbon lived in her pencil case for a year." } },
			{ label = "Ease off at the bend", result = { cold = true, setFlags = { "@threw" }, next = "2", log = "She won by three metres and knew at once. She dropped the ribbon at your feet. 'Don't you EVER,' she said. She didn't speak to you till summer." } },
		} },
	{ key = "2", title = "Top of the Board",
		text = "Exam results are up in the corridor. Two names at the top, one mark apart. You can't see which is which, because <N> is standing in front of it with her arms folded. 'Guess.' She's either furious or delighted. With her it's the same face.",
		choices = {
			{ label = "Say you hope it's her", result = { next = { "3", 2 }, log = "'Liar,' she said, and moved. It was her, by one mark. 'I'd have hated it if you'd meant that.' She walked off whistling." } },
			{ label = "Say you hope it's you", result = { close = true, next = { "3", 2 }, log = "'GOOD.' It was her, by one mark. 'Next term, try harder. I mean it. It's no fun otherwise.'" } },
		} },
	{ key = "3", title = "Nothing to Beat",
		text = "<N>'s mother is ill. There's nothing to beat: no time, no mark, no rank. So she's doing lengths at the pool at six in the morning, because she doesn't know what else to do with it. She sees you on the side. 'Don't be nice to me.'",
		choices = {
			{ label = "Get in and race her", result = { close = true, strength = 1, next = { "4", 2 }, log = "Forty lengths. You lost count of who was ahead. Afterwards you both ate a huge breakfast and said nothing about anything. 'Same time tomorrow,' she said." } },
			{ label = "Sit on the side till she's done", result = { close = true, next = { "4", 2 }, log = "She did eighty. Then she sat down next to you, dripping. 'I can't win this one.' 'No.' Her mother got better, slowly. It took a year." } },
		} },
	{ key = "4", title = "Dead Level",
		text = "A charity fun run. <N> turns up at your elbow on the start line, of course. Near the end you're dead level, the finish is in sight, and there's a small boy sitting on the road ahead of you both, holding his ankle.",
		choices = {
			{ label = "Say: this time, nobody eases off", requires = { flags = { "@threw" } }, result = { close = true, sanity = 3, log = "You'd eased off at the bend once. Not today. You both carried the boy to a marshal. Then she said 'NOW,' and you raced the last bit flat out. She won by a shoulder." } },
			{ label = "Stop for the boy", result = { close = true, sanity = 3, log = "You both stopped. You carried him over the line between you, joint four-hundred-and-twelfth. 'A draw,' she said, grinning. 'I think I earned that one.'" } },
			{ label = "Sprint; she'll stop", result = { cold = true, strength = 1, log = "She stopped. You won. She carried the boy in and didn't look at you. A card came later: 'You ran. I'll give you that.' It took a year to mend." } },
		} },
}, { after = {
	text = "At the supermarket, a woman reaches the queue one second after you and gives you a look, as if you've taken something of hers. Then she laughs at herself. 'Sorry. I don't know why I did that.' Nor do you. You nearly said, 'Tomorrow.'",
	hello = "Let her go first", helloLog = "'Don't LET me,' said <N>. Then she looked puzzled. You both stood there, sure you'd done this before.",
} }))

-- ── Malsoon Bae: forty-four ───────────────────────────────────────────────────
add(K.story("npc_malsoon_bae", {
	{ key = "1", title = "Forty-Four",
		text = "<N> has a list of the building's forty-four people: who's deaf, who has bad hips, who won't leave without the bird. She's run every drill herself for six years. Today she's halfway up the stairs, holding the rail, out of breath, and not letting go of the clipboard.",
		choices = {
			{ label = "Offer to take the top two floors", clash = chk("charisma", 2, 5, 3, "<N> and her clipboard"),
				win = { close = true, setFlags = { "@deputy" }, next = "2", log = "She looked at you for a long time. Then she tore off the top sheet, only the top one, and handed it over. 'Lose it, and I'll know.'" },
				lose = { next = "2", log = "'I've done it six years,' she said, and climbed the rest. It took her nine minutes. You walked behind, not too close." } },
			{ label = "Carry her bag and say nothing", result = { next = "2", log = "She let you carry the bag. Not the clipboard. Never the clipboard." } },
		} },
	{ key = "2", title = "Not a Drill",
		text = "It isn't a drill. Sirens, a break four streets off, and the lift's out. <N> is at the door with her whistle. 'Forty-four. I've forty-one.' Missing: Mr Pi in 501, who's deaf. The twins' gran. And the bird woman.",
		choices = {
			{ label = "Run up for all three", clash = chk("strength", 2, 6, 3, "Five flights, three doors, one bird"),
				win = { close = true, strength = 1, willpower = 1, next = "3", log = "You banged on 501 till the floor shook. You carried the gran. The bird woman carried the bird. Forty-four in the car park in six minutes. <N> ticked the last box and sat down on the kerb, hard." },
				lose = { next = "3", log = "You got Mr Pi and the gran. The bird woman wouldn't leave the cage, so <N> went up herself, at seventy-odd, and came down with both. Forty-four. She made you soup." } },
			{ label = "Take the clipboard; send her out", result = { next = "3", log = "You took it out of her hands, and she let you: that's how frightened she was. You found all three. She's never quite forgiven you, or thanked you. Both are true." } },
		} },
	{ key = "3", title = "Somebody Has to Hold It",
		text = "The stairs have won. There's a committee meeting in <N>'s flat: nine neighbours, barley tea, and the clipboard in the middle of the table like a crown. 'Somebody has to hold it,' she says, looking at nobody. Everybody looks at you.",
		choices = {
			{ label = "Take it, and ask her to check your lists", result = { close = true, next = "4", log = "'Check them? I'll MARK them.' She does, in red, every Sunday. You've never had full marks. The building's never been safer." } },
			{ label = "Say it should go by turns", result = { next = "4", log = "A rota. She hated it. Then number 203 turned out to be good with a whistle, and she hated it a bit less. She keeps a spare copy of every list. 'In case.'" } },
		} },
	{ key = "4", title = "Timing from the Window",
		text = "A card under your door, in very neat writing: 'Drill, Sunday, 7 A.M. I shall be timing from the window.' On Sunday you look up. There she is at the third-floor glass, in a cardigan, with a stopwatch and a cup of tea.",
		choices = {
			{ label = "Carry the fourth-floor cat yourself", requires = { flags = { "@deputy" } }, result = { close = true, sanity = 3, log = "The cat she promoted you to, the day she tore off that top sheet. She saw. She raised her teacup one inch. It's the highest honour the building has." } },
			{ label = "Get all forty-four out in ninety seconds", clash = chk("charisma", 2, 6, 3, "Forty-four neighbours on a Sunday"),
				win = { close = true, sanity = 3, log = "Eighty-eight seconds. At the window she held up the stopwatch and then, slowly, one thumb. The fourth floor says she was smiling. The third won't confirm it." },
				lose = { sanity = 1, log = "Two minutes four. A slip came under your door by eight: '304 AGAIN. Speak to 304.' And at the bottom, smaller: 'Not bad.'" } },
		} },
}, { after = {
	text = "An old woman in your building has a clipboard with every neighbour's name on it. 'For the fire drill,' she says, in a world where nobody has ever needed one. She ticks you. 'Ninety seconds to the car park. In case.' In case of what, she can't say.",
	hello = "Do it in eighty", helloLog = "<N> wrote it down and underlined it. 'I don't know why it matters,' she said. 'It does.'",
} }))

-- ── Geumja Hwangbo: blot ──────────────────────────────────────────────────────
add(K.story("npc_geumja_hwangbo", {
	{ key = "1", title = "Blot",
		text = "<N> puts a stained cloth in front of you, and a bottle. 'Ink? No. That's Gate dust, the blue sort. One wrong move and it's in there for good. Go on, then. You've been watching me for a month.'",
		choices = {
			{ label = "Blot, from the outside in", clash = chk("intelligence", 2, 5, 3, "A blue stain and <N>'s eyebrows"),
				win = { close = true, intelligence = 1, next = "2", log = "She said nothing for a full minute, which from her is a medal. 'Tuesday afternoons. Wear an apron.'" },
				lose = { next = "2", log = "You rubbed. Just once. The blue went through like a bruise. 'Hm.' She got it out in four minutes and nine words." } },
			{ label = "Ask her to show you first", result = { next = "2", log = "'Sensible. Dull, but sensible.' She showed you twice. You were allowed to hold the bottle." } },
		} },
	{ key = "2", title = "The White Coat",
		text = "A top guild's man throws a white raid coat on the counter. It's a ruin: dust, scorch, something green. 'By tomorrow.' <N> looks at it, then at him. 'You rubbed it. With your SLEEVE.' He tells her to mind her tongue. She turns to you. 'Well? Do we take it?'",
		choices = {
			{ label = "Take it, and charge him triple", result = { money = { 2, 4 }, next = "3", log = "It took you both till two in the morning. It came up like snow. He paid triple without a word and sent four friends. She was rude to all of them. They all came back." } },
			{ label = "Hand it back", result = { close = true, setFlags = { "@refused" }, next = "3", log = "'We're full,' you said. She nearly smiled. He went to the big chain down the road. They rubbed it. You heard about that for weeks, in detail." } },
		} },
	{ key = "3", title = "Sixty-Year-Old Silk",
		text = "<N>'s hands have begun to shake. She hides them under the counter when customers come. The pressing she can still do. The fine work, she can't. Today a wedding hanbok comes in, sixty years old, with a tea stain on the ribbon.",
		choices = {
			{ label = "Do it, with her talking you through", clash = chk("intelligence", 2, 6, 3, "Sixty-year-old silk"),
				win = { close = true, intelligence = 2, next = "4", log = "'Left. Less. LESS. There.' It took an hour. The stain went. <N> looked at your hands for a while. 'They'll do,' she said." },
				lose = { next = "4", log = "The stain faded but didn't go. <N> told the customer straight: 'It's sixty years old. Some marks stay.' The customer took it well. You didn't." } },
			{ label = "Tell her to send it to a specialist", result = { next = "4", log = "'I AM the specialist.' Then she looked at her hands, and wrote down an address. It was the hardest thing you ever saw her do." } },
		} },
	{ key = "4", title = "And Apprentice",
		text = "<N> has had the shop sign repainted. Under HWANGBO DRY-CLEANING, in smaller letters: AND APPRENTICE. 'Don't get ideas. Apprentice. For ten more years at least.' She is holding out the shop keys.",
		choices = {
			{ label = "Ask: can we still turn guild men away?", requires = { flags = { "@refused" } }, result = { close = true, sanity = 3, log = "'Can? You MUST.' She tapped the counter where the white coat had lain. 'Best thing you ever did, handing that back. I've told everybody.'" } },
			{ label = "Take the keys", result = { close = true, sanity = 3, log = "'Open at seven. Not five past.' She still comes in every day, sits by the press with her tea, and tells customers exactly how they ruined it. They'd miss it if she stopped." } },
			{ label = "Say it's still her shop", result = { close = true, sanity = 2, log = "'Sentimental.' But she hung the keys on a hook by the door, where either of you could reach. That was her way of saying it." } },
		} },
}, { after = {
	text = "The dry-cleaner looks at your coat, then at you. 'You rubbed it.' It's only coffee; there's nothing worse to spill in this world. But she holds it to the light like something that matters, and you find you're standing up straight.",
	hello = "Own up", helloLog = "'Honest, at least,' said <N>. It came back spotless, with a note pinned on: NEVER RUB. BLOT.",
} }))

-- ── Agnes Okafor: nobody sits alone ───────────────────────────────────────────
add(K.story("npc_agnes_okafor", {
	{ key = "1", title = "The Second Kettle",
		text = "<N> has bought a second kettle, and it's for you. 'One person can do forty cups an hour. Two can do a hundred, and one of them can sit down.' Sirens tonight. She's packed sugar, paper cups, and shortbread 'for the ones who say they're fine'.",
		choices = {
			{ label = "Take the kettle", result = { close = true, charisma = 1, next = "2", log = "A hundred and six cups. You learned the rule: start with whoever's looking at the floor. By midnight a man who hadn't said a word was showing you photos of his dog." } },
			{ label = "Carry the bags; let her pour", result = { next = "2", log = "She poured. You carried. She didn't sit down once. You noticed. She noticed you noticing." } },
		} },
	{ key = "2", title = "I'm Fine",
		text = "<N> is grey in the face and holding the tea table with one hand. It's the fourth shelter night this month. 'I'm fine,' she says. It's the one thing she never lets anybody else get away with.",
		choices = {
			{ label = "Tell her what she tells everyone", clash = chk("charisma", 2, 6, 3, "A nurse who won't sit down"),
				win = { close = true, charisma = 1, next = "3", log = "'People who say I'm fine get shortbread and a chair.' She laughed so hard she had to sit, which was the idea. A doctor in the next row sent her home for a week." },
				lose = { next = "3", log = "'Don't you quote me at me,' she said, and poured another forty cups. She was off sick the week after. She blamed the weather." } },
			{ label = "Take over the table without asking", result = { willpower = 1, next = "3", log = "You just started pouring. After ten minutes she sat. After twenty she was asleep, upright, cup in hand. Nobody in that shelter let anyone wake her." } },
		} },
	{ key = "3", title = "Eleven Shelters",
		text = "<N> wants to go home to Lagos for her sister's eightieth: three weeks. She hasn't booked. 'Who does the kettle? This district has eleven shelters. There's one of me.'",
		choices = {
			{ label = "Start a rota: a kettle for every shelter", clash = chk("charisma", 2, 6, 3, "Eleven shelters' worth of volunteers"),
				win = { close = true, charisma = 2, setFlags = { "@rota" }, next = "4", log = "Eleven kettles, forty names, a phone list. She checked it four times, found nothing wrong, and booked the flight looking almost cross. She sent a photo: two sisters and a very large pot of stew." },
				lose = { next = "4", log = "You found people for six shelters out of eleven. She went for ten days, not three weeks, and rang every night there was a siren. But she went." } },
			{ label = "Say you'll do every night yourself", result = { willpower = 1, next = "4", log = "Nine nights in three weeks. By the last you were grey in the face, holding the table with one hand. She took one look at you at the airport. 'Ah. So now you know.'" } },
		} },
	{ key = "4", title = "Feet Up",
		text = "A shelter night. You come in late, and it's already running: kettles on, cups out, strangers talking. Somebody's teenager is doing the pouring. And in the corner, in a chair, with her feet up and a cup of her own, is <N>.",
		choices = {
			{ label = "Show her the rota you started", requires = { flags = { "@rota" } }, result = { close = true, sanity = 3, log = "Forty names had become ninety. She read every one. 'You started this. I only owned a kettle.' That wasn't true. You both knew it. She let you say so." } },
			{ label = "Sit down next to her", result = { close = true, sanity = 3, log = "'I'm supervising,' she said. Then: 'No. I'm sitting.' She patted the next chair. 'Nobody sits alone. That includes us. I forgot that bit.'" } },
		} },
}, { after = {
	text = "At the bus station, a woman with a Lagos accent is pouring tea from a flask for people whose bus is late. No sirens in this world, no shelters: only a cold night and a delay. 'You. Tea. You look like someone I used to pour for.'",
	hello = "Take the tea", helloLog = "It was strong and very sweet. 'Nobody waits alone,' said <N>. 'I don't know where I learned that.'",
} }))

-- ── Dalja Seomun: something to be careful for ─────────────────────────────────
add(K.story("npc_dalja_seomun", {
	{ key = "1", title = "A Gate That Takes Beginners",
		text = "<N> has found an E-rank Gate that'll take her: a team that's one short. Her son has hidden her trainers. Her granddaughter has found them again. 'One Gate, with my name on the sheet. Are you coming, or are you going to tell me to be careful?'",
		choices = {
			{ label = "Go in with her", hint = "An E-rank Gate.", requires = { form = HUNTERS }, clash = mon(1, 0.8, "An E-rank Gate, and a rookie of seventy"),
				win = { close = true, strength = 1, next = "2", log = "She hit a goblin with a walking stick she doesn't need, then with a sword she does. Down it went. 'Well!' she said. The sheet reads: SEOMUN, D. CLEARED." },
				lose = { vitality = hurt(1, 0.5), next = "2", log = "It went badly. You got her out with a turned ankle. 'Next time,' she said in the ambulance. The medic said there'd be no next time. She patted his hand." } },
			{ label = "Wait at the tape with her son", result = { close = true, next = "2", log = "Fifty minutes. Her son didn't say a word. She came out last, dusty, grinning, holding the sheet. He burst into tears. 'Oh, stop it,' she said, and hugged him." } },
			{ label = "Tell her to be careful", result = { cold = true, next = "2", log = "'There it is,' she said. She went anyway. She cleared it. She showed the sheet to everybody but you." } },
		} },
	{ key = "2", title = "What Am I Saving Myself For?",
		text = "<N> has signed for a D-rank. It's too much. Everyone says so. 'I'm seventy-odd,' she says, lacing the trainers. 'What am I saving myself for? The bus?' Her granddaughter, who's twelve, is sitting on the stairs, saying nothing, very loudly.",
		choices = {
			{ label = "Point at the stairs", result = { close = true, setFlags = { "@stairs" }, next = "3", log = "She looked. She sat down on the step by the girl. 'Sports day's in June?' 'June.' 'Hm.' She crossed her name off the D-rank sheet. 'E-ranks only. Till June, anyway.'" } },
			{ label = "Say it's her life", result = { next = "3", log = "She went. She came back with a wrist in plaster and a story she tells at every family dinner. Her granddaughter has heard it nine times, and still goes pale." } },
		} },
	{ key = "3", title = "A Short Word on Safety",
		text = "The Association asks <N> to give the new rookies 'a short word about staying safe'. She stands up in front of twenty teenagers, in her granddaughter's trainers, with no notes. She looks at you, by the door.",
		choices = {
			{ label = "Mouth: 'the room in the house'", result = { close = true, charisma = 1, next = "4", log = "'Awakening is finding a room in your own house you've never been in. Lovely. But you still live in the rest of the house. Go home for dinner.' Three wrote it down. One rang his mum." } },
			{ label = "Let her say what she likes", result = { next = "4", log = "She told them how to hit a goblin with a walking stick. They loved it. The safety officer didn't. She's been asked back twice, 'with supervision'." } },
		} },
	{ key = "4", title = "The Grandparents' Race",
		text = "June. The school field. The grandparents' race is sixty metres, and it's a joke: walking sticks, a man in slippers. <N> is on the line in the trainers, stretching. Her granddaughter has her face in her hands. 'Gran. Don't awaken at them.'",
		choices = {
			{ label = "Remind her why she crossed her name off", requires = { flags = { "@stairs" } }, result = { close = true, sanity = 3, log = "She looked at the girl who'd sat on the stairs. She ran it at a jog, waving. Then she gave her the E-rank sheet, framed. 'For your wall. One was enough.'" } },
			{ label = "Tell her to hold back", result = { close = true, sanity = 2, log = "She came second, on purpose, to the man in slippers, and helped him over the line. 'See? I can be careful. I only needed something to be careful FOR.'" } },
			{ label = "Tell her to go for it", result = { close = true, sanity = 3, log = "Sixty metres in six seconds. The head teacher dropped his clipboard. Her granddaughter screamed 'THAT'S MY GRAN!' and has never been embarrassed by her since." } },
		} },
}, { after = {
	text = "A tiny grandmother in bright trainers is first in the queue for the over-seventies' hiking club. 'Never done it before. Woke up one morning and thought: why not?' There's nothing to awaken to in this world. She's found something anyway.",
	hello = "Ask how it feels", helloLog = "'Like finding a room in my own house,' said <N>. 'Come up the hill. I'll race you.'",
} }))

-- ── Yunjae Bo: paid in pears ──────────────────────────────────────────────────
add(K.story("npc_yunjae_bo", {
	{ key = "1", title = "I Know a Man",
		text = "Your family needs a van for Saturday. <N> says he knows a man. On Saturday there's no van. There's <N>, a borrowed hand cart, a box of tangerines, and an apology so long that you've all forgiven him by the second paragraph.",
		choices = {
			{ label = "Push the cart with him", result = { close = true, strength = 1, setFlags = { "@cart" }, next = "2", log = "Eleven trips. He sang. He told you about the year your gran fed him, when he'd lost his job and his flat in one month. 'I said I'd pay her back. I'm slow. But I'm still paying.'" } },
			{ label = "Ring a real van", result = { money = -1, next = "2", log = "The van came in an hour. <N> carried more boxes than anyone, and paid the driver before you could. He couldn't afford it. He did it anyway." } },
		} },
	{ key = "2", title = "A Sure Thing",
		text = "<N> has promised money he hasn't got, to a cousin with a 'sure thing'. The cousin's gone, and a man in a good coat wants it back by Friday. He hasn't told your family. He's told you, on the stairs, with a pear in each hand, as if they'd help.",
		choices = {
			{ label = "Tell the family; face it together", clash = chk("charisma", 2, 6, 3, "A family dinner with bad news"),
				win = { close = true, next = "3", log = "Your gran would have hit him with a spoon and then fed him. The family did much the same. They paid it between them. He washed up for a year. Nobody asked him to." },
				lose = { next = "3", log = "It was a hard evening. Things were said. The debt got paid, in bits. He stayed away two months. Then he came, with fruit, and stood at the door till somebody laughed." } },
			{ label = "Lend him what you can, quietly", result = { money = { -4, -2 }, next = "3", log = "He paid you back in eleven instalments and forty kilos of fruit. Your family never knew. You're not sure that was right. He's sure it was kind." } },
		} },
	{ key = "3", title = "The Corridor",
		text = "Someone in your family is in hospital. <N> hates hospitals; he goes white at the smell. He's in the corridor. He's been there since six. He's brought so much fruit that the nurses have asked him to stop.",
		choices = {
			{ label = "Sit with him in the corridor", result = { close = true, sanity = 1, next = "4", log = "'I promised I'd go in. I can't.' So you sat with him outside the door, and that turned out to be enough. He was there every day for two weeks. In the corridor." } },
			{ label = "Walk him in", clash = chk("willpower", 2, 5, 3, "<N> and a hospital door"),
				win = { close = true, willpower = 1, next = "4", log = "He held your sleeve like a child. He got to the chair by the bed, sat, and told a joke so bad the whole ward groaned. It was the best medicine anyone had that week." },
				lose = { next = "4", log = "He got as far as the door. He left the fruit with you. 'I always promise more than I can carry,' he said in the car park. 'I'm sorry.' You said the fruit was good." } },
		} },
	{ key = "4", title = "Three Hundred and Sixty-Four",
		text = "A big family dinner. <N> stands up with a glass of barley tea and a piece of paper. 'I've done the sums. Your gran fed me three hundred and sixty-five dinners. As of tonight, counting the pears, I've paid back three hundred and sixty-four.'",
		choices = {
			{ label = "Say: remember the hand cart?", requires = { flags = { "@cart" } }, result = { close = true, sanity = 3, log = "'Eleven trips. No van.' 'Best move we ever had.' He laughed till he cried. 'I knew a man,' he said. 'It was me. I turned out to be the man.'" } },
			{ label = "Tell him it was never a debt", result = { close = true, sanity = 3, log = "He sat down slowly. 'Then what have I been doing, all these years?' 'Being family,' said somebody. He had to go and stand in the kitchen for a bit." } },
			{ label = "Say: one more, then. Next Sunday", result = { close = true, sanity = 3, log = "He came next Sunday. And the one after. The sum never did reach three hundred and sixty-five. Everybody made sure of it." } },
		} },
}, { after = {
	text = "A cheerful man stands on your landing with a box of pears, reading the door numbers. 'I'm sure I owe somebody here a dinner. I've the oddest feeling.' He holds one out. It's a very good pear.",
	hello = "Ask him in", helloLog = "<N> stayed for dinner, washed up without being asked, and said he'd be back on Sunday. He was.",
} }))

-- ── Dongha Lee: the other number ──────────────────────────────────────────────
add(K.story("npc_dongha_lee", {
	{ key = "1", title = "The Card in the Helmet",
		text = "<N> keeps a number on a card in his helmet. Not the ones he got out. The other number. It's small. It isn't small to him. 'Everybody says, look at the first number. I can't find it. I never wrote it down.'",
		choices = {
			{ label = "Help him work out the first number", result = { close = true, intelligence = 1, setFlags = { "@first" }, next = "2", log = "Two years of call sheets on his kitchen table. Two hundred and eleven. He looked at it for a long time. It went in the helmet, on a second card, in front of the other." } },
			{ label = "Say the small number means he cares", result = { next = "2", log = "'That's what the counsellor said.' He put the card back. 'Thanks, though. For not saying hero.'" } },
		} },
	{ key = "2", title = "The Chained Door", tags = { "people", "story", "danger" },
		text = "A break at a market. <N>'s team is first in, before any Hunter. You're at the cordon when his voice comes over a radio beside you: a fire door's chained shut from outside, there are people behind it, and the bolt cutters are on the other engine.",
		choices = {
			{ label = "Run the cutters round yourself", clash = chk("agility", 2, 6, 3, "Two hundred metres of market, the wrong way"),
				win = { close = true, agility = 1, willpower = 1, next = "3", log = "Under the tape, cutters on your shoulder. Nobody had time to stop you. He cut the chain in one. Nineteen people came out, the last with a tray of eggs. Not one broken." },
				lose = { next = "3", log = "A guard caught you at the tape and took the cutters on himself, slower. Nineteen out. <N> said later it cost a minute. He didn't blame you." } },
			{ label = "Shout for a Hunter to break it", clash = chk("charisma", 2, 5, 3, "A cordon full of people not listening"),
				win = { charisma = 1, next = "3", log = "A D-rank who'd just arrived heard you, went in, and took the door off with one hand. Nineteen out. 'First time one of you got here before we'd finished,' <N> told her." },
				lose = { next = "3", log = "Nobody heard. His team got the door open with an axe and their shoulders. Nineteen out. He never mentioned that you'd shouted. He'd heard." } },
		} },
	{ key = "3", title = "Four Chains",
		text = "Chained fire doors: <N> has now found four in one district. Landlords do it to stop thieves. It's against the rules; nobody checks. He's off shift, at your kitchen table, with a map and a red pen and the look of a man about to do something by himself.",
		choices = {
			{ label = "Take it to the district office with him", clash = chk("charisma", 2, 6, 3, "A district office on a Friday"),
				win = { close = true, charisma = 2, next = { "4", 2 }, log = "Six visits. On the seventh, a tired woman in Safety read the whole file and said, 'Right.' Forty-one chains came off by spring. He keeps one link on his key ring." },
				lose = { next = { "4", 2 }, log = "Six visits, six forms. Nothing moved. So he and three mates spend their days off going door to door with a polite letter and a pair of cutters. Nobody's stopped them." } },
			{ label = "Go round and cut them tonight", result = { willpower = 1, next = { "4", 2 }, log = "Four chains, four notes: THIS DOOR SAVES LIVES. LEAVE IT. One landlord rang the police. The officer looked at the chain, and wrote down the landlord's name." } },
		} },
	{ key = "4", title = "One More Out",
		text = "A break, a bad one. When it's over, <N> finds you. His face is black with smoke. He takes off the helmet and holds out the card with the small number on it. Nothing new is written there. He's looking at it as if it might change.",
		choices = {
			{ label = "Read him the first number", requires = { flags = { "@first" } }, result = { close = true, sanity = 3, log = "'Two hundred and eleven,' you read, off the card from his kitchen table. 'Plus today.' He took a pen and added today's on the front. He didn't turn it over. First time ever." } },
			{ label = "Tell him to say it out loud", result = { close = true, sanity = 3, log = "'Everyone,' he said. 'We got everyone.' He said it twice. Then he sat on the kerb and laughed like a boy. 'One more out than last time.'" } },
			{ label = "Sit with him", result = { close = true, sanity = 2, log = "On the kerb, like the first morning. He didn't count on his fingers this time." } },
		} },
}, { minAge = 15, after = {
	text = "The neighbours' son is a firefighter. In this world his worst call this year was a chip pan. He's on the front step after a shift, and for some reason he's counting on his fingers, and for some reason you sit down next to him.",
	hello = "Ask what he's counting", helloLog = "'I don't know,' said <N>. 'Whatever it is, it comes out right.' He looked relieved.",
} }))

return out
