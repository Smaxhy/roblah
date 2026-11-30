--[[
	THEIR STORIES: THE PEOPLE WHO KEEP OTHERS ALIVE (ORIGINAL GAME CONTENT). Healers, and the
	people with no rank at all who stand between the Gates and everyone else.

		Hyein Noh        a Healer hiding what's happening to her mana ("hollowing": the game's own
		                 illness, NOT canon, and NOT canon's Eternal Sleep)
		Priya Nair       a free ward in Mumbai's monsoon, and what it costs to keep it free
		Camille Laurent  a French Healer learning Korea's public wards, and taking them home
		Mikyung Cheong   a teacher's Gate drill, and the day it's real (every child gets out)
		Sangmin Ji       the night dispatcher, and the night with two breaks and one team
		Eunkyung Ju      a police inspector at the tape, and the Hunter who thought it was optional

	Built with Events/Npc_Kit.luau (beats once each, kept-line twins marked non-canon).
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

-- ── Hyein Noh: hollowing ─────────────────────────────────────────────────────
add(K.story("npc_hyein_noh", {
	{
		key = "1", title = "Half the Going Rate",
		text = "A public raid's collection point. <N> has just healed a porter's crushed hand for free, and now she's sitting on a crate with her head between her knees. When she looks up, the light at the back of her eyes is fainter than it should be.",
		choices = {
			{ label = "Ask her if she's all right", clash = chk("charisma", 2, 6, 3, "<N>'s 'I'm fine'"),
				win = { close = true, next = "2", log = "'Long week,' she said, and then, quietly, 'long year.' You sat with her until the colour came back." },
				lose = { next = "2", log = "'I'm fine! Sit down, you're the one limping.' She was very convincing. You almost believed her." } },
			{ label = "Put money in her clinic jar", requires = { min = { money = 2 } }, result = { money = -2, charisma = 1, next = "2", log = "You put in more than you meant to. She pretended not to see, which is how she says thank you." } },
			{ label = "Let her rest", result = { next = "2", log = "You left her a bottle of water. It was gone when you looked back." } },
		},
	},
	{
		key = "2", title = "The Cup",
		text = "<N> faints halfway through healing a miner on a D-rank raid. You get her out. In the car, shaking, she tells you: her mana's thinning, a little more every month, like a cup someone is drinking from. Healers call it hollowing. If the Association reads it, they'll pull her licence. 'Promise you won't tell,' she says.",
		tags = { "people", "story", "danger" },
		choices = {
			{ label = "Promise", result = { close = true, setFlags = { "@secret" }, next = { { "3s", 1 }, { "3s2", 1 } }, log = "You promised. She held your hand very tightly and said, 'Just a few more good years. That's all I want.'" } },
			{ label = "Make her see someone who knows", clash = chk("charisma", 2, 8, 3, "A Healer who won't be healed"),
				win = { close = true, setFlags = { "@treated" }, next = "3t", log = "You argued all the way back to Mapo. At the door she said, 'Fine. One doctor. One.'" },
				lose = { setFlags = { "@secret" }, next = { { "3s", 1 }, { "3s2", 1 } }, log = "She refused, and then made you promise anyway. You did." } },
			{ label = "Tell the Association", result = { cold = true, setFlags = { "@reported" }, next = "3r", log = "You told the branch. They suspended her licence the same week, pending a medical review. She found out it was you." } },
		},
	},
	{
		key = "3t", title = "The Pharmacist's Stairs",
		text = "The only Healer anyone knows who's studied hollowing is <N:npc_dukhwan_sa>, above a bakery in Busan. <N> climbs his stairs like they're a mountain. He listens to her mana for a long time with his eyes shut. 'You've been pouring from an empty jug,' he says. 'Stop pouring. For a year.'",
		choices = {
			{ label = "Pay for her year off", requires = { min = { money = 8 } }, result = { money = -8, close = true, next = { "4t", 1 }, log = "She tried to refuse. You'd already paid her rent. She called you a monster and then cried on your shoulder in the bakery." } },
			{ label = "Find her porters a free Healer for the year", clash = chk("charisma", 2, 7, 3, "Every Healer in Seoul"),
				win = { close = true, charisma = 2, next = { "4t", 1 }, log = "<N:npc_eunseo_ok> and two others took her porters in turns. <N> agreed to rest only when she saw the rota." },
				lose = { next = { "4t", 1 }, log = "Nobody would take the porters for nothing. <N> rested anyway, mostly, and worried constantly." } },
		},
	},
	{
		key = "4t", title = "Refilled",
		text = "A year. <N>'s mana has come back, not all of it, perhaps two-thirds. <N:npc_dukhwan_sa> says that's as good as it gets. She can heal again, carefully, three days a week. She asks whether she should go back to the public raids, or teach.",
		choices = {
			{ label = "Teach the porters first aid", result = { close = true, sanity = 5, willpower = 2, setFlags = { "@teaches" }, log = "Now forty porters in Guro can splint a leg and stop a bleed without a Healer. She says it's the best healing she's ever done.", codex = "lx_hunter_healers" } },
			{ label = "Back to the raids, three days a week", result = { close = true, sanity = 4, log = "Three days, no more. She keeps to it. You check. She hates that you check, and loves it." } },
		},
	},
	{
		key = "3s", title = "One More Raid", tags = { "people", "story", "danger" },
		when = { flags = { "@secret", "@close" } },
		text = "A C-rank raid goes wrong in the fourth chamber. Three wounded and only one Healer: <N>. She's already pale. She looks at you over the first of them, and you both know what healing all three would do to her.",
		choices = {
			{ label = "Tell her to heal one and you'll carry the rest", clash = chk("vitality", 2, 8, 3, "Two wounded Hunters and a long way out"),
				win = { close = true, vitality = 2, willpower = 2, next = { "4s", 1 }, log = "You carried two of them out, one at a time, while she kept the third alive. Everyone made it. She did too." },
				lose = { vitality = { -18, -8 }, next = { "4s", 1 }, log = "You couldn't carry them both. She healed the second anyway. She collapsed in the car park, and woke up in a hospital bed, and the Association read her." } },
			{ label = "Let her decide", result = { gone = true, condition = "grief", sanity = -8, log = "She healed all three. They all walked out. She sat down by the entrance with a smile on her face and didn't get up. The porters of Guro carried her at the funeral." } },
		},
	},
	{
		key = "3s2", title = "One More Year",
		when = { flags = { "@secret" }, notFlags = { "@close" } },
		text = "You haven't seen <N> in months. A porter you both know tells you she's still working the public raids, every day, and that she's 'gone thin, like paper'.",
		choices = {
			{ label = "Go and find her", clash = chk("charisma", 2, 8, 3, "A promise you made"),
				win = { close = true, setFlags = { "@treated" }, next = "3t", log = "You found her at the collection point and told her you were breaking your promise. She shouted. Then she let you take her to Busan." },
				lose = { gone = true, sanity = -6, log = "She wouldn't see you. A month later the porters held a collection for her funeral. They raised more than she'd ever charged anyone." } },
			{ label = "Keep your promise", result = { gone = true, sanity = -5, log = "You kept your promise. She kept hers to herself. The clinic in Mapo has her photograph by the door now, with a plant under it that someone waters every day." } },
		},
	},
	{
		key = "4s", title = "Read",
		text = "The Association's medical review reads <N>'s mana: hollowed, badly. Her licence is suspended for two years. She's furious, then frightened, then, after a few weeks, something else. 'I think,' she says, 'you might have saved my life by being bad at carrying people.'",
		result = { close = true, sanity = 4, log = "She rests. She complains about resting. She's alive to complain." },
	},
	{
		key = "3r", title = "The Suspension",
		text = "<N>'s licence is suspended pending review. The porters she worked with go into Gates without a Healer now. She won't answer your calls. A porter you don't know spits near your feet at the collection point.",
		choices = {
			{ label = "Keep trying to see her", clash = chk("charisma", 2, 8, 3, "<N>'s anger"),
				win = { close = true, next = { "4r", 1 }, log = "She opened the door on the fifth visit. 'The review read hollowing,' she said. 'Bad. They said six months more and I'd have collapsed in a Gate.' She didn't say thank you. She let you in." },
				lose = { cold = true, next = { "4r", 1 }, log = "She never opened the door." } },
			{ label = "Pay for a Healer for her porters", requires = { min = { money = 10 } }, result = { money = -10, charisma = 1, next = { "4r", 1 }, log = "You paid a Healer to work the public raids for a season. You didn't tell anyone it was you. <N> found out anyway." } },
		},
	},
	{
		key = "4r", title = "A Letter",
		text = "A letter from <N>, handwritten, on clinic paper. She's resting. The review gave her a year. She writes: 'I was so angry. I'm still angry. I'm also alive. Come for tea when you're ready to be shouted at.'",
		result = { sanity = 3, close = true, log = "You went. She shouted. Then she made tea, terrible tea, and you drank all of it." },
	},
}, { after = {
	text = "A care worker is pushing an old man's wheelchair along the river path, chatting to him about the first warm day of spring. She makes him wear a scarf he doesn't want. He grumbles, delighted.",
	hello = "Tell her it's a good day for it",
	helloLog = "'The best,' she said. 'Spring always comes. Even when you think it won't.' You found you had to look at the river for a while after.",
} }))

-- ── Priya Nair: the monsoon ward ─────────────────────────────────────────────
add(K.story("npc_priya_nair", {
	{
		key = "1", title = "The Rains", tags = { "people", "story", "danger" },
		text = "The monsoon has flooded the street outside <N>'s free ward, and a D-rank Gate has opened in the water two blocks down. People are being carried along by the current. <N> is waist-deep in it, pulling them out one at a time.",
		choices = {
			{ label = "Wade in beside her", clash = chk("vitality", 2, 7, 3, "A flooded street"),
				win = { close = true, vitality = 2, willpower = 2, next = "2", log = "You pulled out four people, she pulled out eleven. Afterwards she made you chai in the ward with her hands still shaking." },
				lose = { vitality = { -14, -6 }, condition = "fever", next = "2", log = "The current took your legs out from under you and she pulled you out too. You spent a week in her ward with a fever." } },
			{ label = "Run the line of people to the ward", clash = chk("charisma", 2, 6, 3, "A panicking street"),
				win = { charisma = 2, next = "2", log = "You turned a crowd into a chain, hand to hand, from the water to the ward door. She noticed. She notices everything." },
				lose = { next = "2", log = "The crowd wouldn't hold together. The water was faster. She saved who she could." } },
		},
	},
	{
		key = "2", title = "The Ward's Bill",
		text = "The free ward is three months behind on rent. <N> spends most of her guild pay on it, and the Monsoon Guild's master has started 'not noticing' less. She shows you the ledger, a little embarrassed. 'Free is expensive,' she says.",
		choices = {
			{ label = "Donate", requires = { min = { money = 6 } }, result = { money = -6, close = true, next = { "3", 1 }, log = "She wrote your name in the front of the ledger. Not the amount. Just the name." } },
			{ label = "Organise a fundraiser", clash = chk("charisma", 2, 7, 3, "A city that's tired of fundraisers"),
				win = { charisma = 3, close = true, next = { "3", 1 }, log = "A cricket match between the Monsoon Guild and the local fire station, ticketed. The fire station won. The ward paid its rent for a year." },
				lose = { next = { "3", 1 }, log = "Forty people came. It paid a month. It helped." } },
			{ label = "Bring in <N:npc_kavya_reddy>", requires = { flags = { "met_npc_kavya_reddy" } }, hint = "The Association officer who fights for the poorest wards.", result = { intelligence = 1, setFlags = { "@kavya" }, next = { "3", 1 }, log = "<N:npc_kavya_reddy> read the ledger and said, 'This should be ours to pay.' She went away with a copy and a look." } },
		},
	},
	{
		key = "3", title = "The Big Rain", tags = { "people", "story", "danger" },
		text = "The worst monsoon in years, and a C-rank Gate breaks in the flooded eastern wards. By midnight <N>'s ward has eighty patients and one A-rank Healer, and the generator is coughing.",
		choices = {
			{ label = "Keep the generator running", clash = chk("intelligence", 2, 7, 3, "A drowning generator"),
				win = { intelligence = 2, close = true, next = { "4", 1 }, log = "You kept it alive all night with tape and swearing under your breath. The lights never went out. Neither did anyone." },
				lose = { sanity = -3, next = { "4", 1 }, log = "It died at three. She healed by torchlight. Most of them made it." } },
			{ label = "Triage the door for her", clash = chk("willpower", 2, 8, 3, "Eighty people and one Healer"),
				win = { willpower = 3, close = true, next = { "4", 1 }, log = "You decided who she saw first, for eleven hours. She never questioned one of your calls. You'll question all of them, for years." },
				lose = { sanity = -5, next = { "4", 1 }, log = "You got some wrong. She told you, gently, that everyone does." } },
			{ label = "Go out into the break with the Monsoon Guild", requires = { form = HUNTERS }, clash = mon(3, 0.8, "A C-rank break in the floods"),
				win = { strength = 2, close = true, next = { "4", 1 }, log = "You and <N:npc_rohan_mehta> held a flooded junction until morning. Fewer patients reached her ward. That was the point." },
				lose = { vitality = hurt(3, 0.6), next = { "4", 1 }, log = "You ended the night as one of her eighty. She healed you third, and told you off first." } },
		},
	},
	{
		key = "4", title = "Strings",
		text = "<N> is exhausted, thinner than you've seen her, falling asleep standing up. The Association has offered to make the ward official: funding, staff, a building with a roof that doesn't leak. In exchange, an Association administrator decides who's treated free.",
		choices = {
			{ label = "Tell her to take it", clash = chk("charisma", 2, 7, 3, "<N>'s pride"),
				win = { close = true, setFlags = { "@official" }, next = { "5", 2 }, log = "She took it, on one condition, which she wrote into the contract herself: nobody is turned away for money." },
				lose = { setFlags = { "@free" }, next = { "5", 2 }, log = "She said no. 'The day someone else decides who's worth healing, it isn't my ward.'" } },
			{ label = "Tell her to keep it free", result = { close = true, setFlags = { "@free" }, next = { "5", 2 }, log = "She kept it free. You both knew what that would cost her." } },
		},
	},
	{
		key = "5", title = "The Nair Ward",
		text = "Two years on, the ward has a sign over the door now, painted by the children it's treated: THE NAIR WARD. It has four Healers and a generator that works. <N> is still the one who wades into the street when the rains come.",
		result = { sanity = 6, charisma = 1, close = true, log = "She sent you a photo of the sign, and a ledger page with your name on it, and a mango, by post, which arrived in a state." },
	},
}, { after = {
	text = "A nurse is handing out cups of chai to people sheltering from the rain under a hospital's awning. She seems to know half of them by name. When she gets to you she hands you a cup without asking, as if she knew you'd come.",
	hello = "Thank her for the chai",
	helloLog = "'Rain's better with chai,' she said. You stood under the awning a long time, watching her work, feeling looked after by a stranger.",
} }))

-- ── Camille Laurent: two wards ───────────────────────────────────────────────
add(K.story("npc_camille_laurent", {
	{
		key = "1", title = "Kimchi and Paperwork",
		text = "<N> has a notebook full of diagrams of Korean wards: who sees the patient first, who pays, what happens when nobody can. She needs someone to explain the parts that aren't written down. 'In Lyon,' she says, 'a Gate injury is a private matter. Here it's almost a public one. Almost is the interesting part.'",
		choices = {
			{ label = "Take her round the public wards", result = { close = true, intelligence = 1, next = "2", log = "Three wards in a week. She filled forty pages and ate kimchi at every one of them, out of politeness and then out of love." } },
			{ label = "Explain how it really works", clash = chk("intelligence", 2, 6, 3, "The Association's funding rules"),
				win = { close = true, intelligence = 2, next = "2", log = "You explained the bits nobody writes down: who you call, who owes whom, which ward director can be talked into anything. She wrote 'informal' and underlined it three times." },
				lose = { next = "2", log = "You got tangled in the funding rules halfway through. She laughed and said that was her finding too." } },
		},
	},
	{
		key = "2", title = "The Argument",
		text = "<N> has been volunteering at a public ward and has decided its triage is wrong: the ward sees Hunters before civilians 'because Hunters go back into Gates'. The administrator has told her to mind her own country. She wants you there when she argues back.",
		choices = {
			{ label = "Back her up", clash = chk("charisma", 2, 8, 3, "A ward administrator"),
				win = { close = true, charisma = 2, next = { "3", 1 }, log = "You both argued for an hour. The administrator agreed to a trial: sickest first, rank second. The trial is still running." },
				lose = { next = { "3", 1 }, log = "The administrator won. <N> went home and wrote nine pages about why he was wrong." } },
			{ label = "Tell her the reason behind it", result = { intelligence = 1, next = { "3", 1 }, log = "You told her about the year a break hit while the Hunters were all in hospital. She listened, and changed three pages of her notes, and still disagreed." } },
		},
	},
	{
		key = "3", title = "A Letter from Lyon",
		text = "Her old hospital in Lyon has written: they want <N> to come home and build a public Gate-injury ward, the first in France. She'd be its director. She's been in Seoul long enough that 'home' has started to mean two places.",
		choices = {
			{ label = "Tell her to go", clash = chk("charisma", 2, 6, 3, "Two homes"),
				win = { close = true, setFlags = { "@lyon" }, next = { "4", 1 }, log = "'Come and visit,' she said. 'You'll hate the coffee. You'll love the bread.' She started packing that night." },
				lose = { setFlags = { "@seoul" }, next = { "4", 1 }, log = "She couldn't decide. She stayed another year, which is a kind of deciding." } },
			{ label = "Ask her to stay", result = { close = true, setFlags = { "@seoul" }, next = { "4", 1 }, log = "She stayed. 'For now,' she said. She bought a second pot of kimchi to prove it." } },
		},
	},
	{
		key = "4", title = "The Model",
		text = "<N> has written it all down: a model for a public ward, Korean and French at once, with the informal parts made formal. Sixty pages. She wants someone to read it who'll tell her the truth.",
		choices = {
			{ label = "Read every page", clash = chk("intelligence", 2, 7, 3, "Sixty pages in two languages"),
				win = { close = true, intelligence = 2, next = { "5", 2 }, log = "You found three holes. She fixed two and argued about the third, and won." },
				lose = { next = { "5", 2 }, log = "You understood about half. She said that was the half that mattered." } },
			{ label = "Tell her it's ready", result = { next = { "5", 2 }, log = "It wasn't quite. It was close. She sent it anyway." } },
		},
	},
	{
		key = "5", title = "Two Wards",
		text = "A postcard: a hospital in Lyon with a new wing, and, in Seoul, a public ward in Mapo that sees the sickest first. Both have the same one-page charter on the wall, written in two languages. <N> runs one and visits the other every spring.",
		result = { sanity = 5, close = true, log = "On the back she'd written: 'The bread is better here. The kimchi is better there. The ward is the same. Thank you.'" },
	},
}, { after = {
	text = "A French tourist is lost in a market in Mapo, map upside down, completely delighted. She asks you the way in careful Korean, then asks what the red paste is, then buys three jars of it.",
	hello = "Walk her to where she's going",
	helloLog = "She talked the whole way about hospitals, of all things, and how some places just look after people better. You agreed without knowing why you felt so sure.",
} }))

-- ── Mikyung Cheong: the drill ────────────────────────────────────────────────
add(K.story("npc_mikyung_cheong", {
	{
		key = "1", title = "Three Minutes Forty",
		text = "<N> runs the Gate drill at her school like a stage play: every class has a part, every stairwell has a cue, the fastest class gets a sticker. She needs one more grown-up, or one more older pupil, to stand on the second-floor landing and keep the line moving.",
		choices = {
			{ label = "Take the landing", result = { close = true, charisma = 1, next = "2", log = "You stood on the landing with a laminated sign. Three minutes and forty-four seconds. She said it was a good start and meant it." } },
			{ label = "Suggest a faster route", clash = chk("intelligence", 2, 5, 3, "A school floor plan"),
				win = { close = true, intelligence = 2, next = "2", log = "The east stairwell, not the west. Three minutes thirty-one. She gave you a sticker. You still have it." },
				lose = { next = "2", log = "Your route had a locked fire door on it. She was very kind about it." } },
		},
	},
	{
		key = "2", title = "The Complaint",
		text = "A group of parents has complained: the drills are frightening the children. The head teacher wants to cut them to once a term. <N> asks for five minutes at the parents' meeting, and asks you to be there.",
		choices = {
			{ label = "Speak for the drills", clash = chk("charisma", 2, 7, 3, "Forty worried parents"),
				win = { close = true, charisma = 2, next = { "3", 1 }, log = "You told them children aren't frightened by drills, they're frightened by not knowing what to do. The drills stayed. Two parents asked how they could help." },
				lose = { next = { "3", 1 }, log = "The drills went to once a term. <N> started practising the cues in class instead, as a game." } },
			{ label = "Let her speak, and hand out her diagrams", result = { close = true, next = { "3", 1 }, log = "She was nervous for the first minute and brilliant for the other four. The diagrams helped. The drills stayed." } },
		},
	},
	{
		key = "3", title = "The Real One", tags = { "people", "story", "danger" },
		text = "Lunchtime. The alarm goes, and it isn't a drill: an E-rank Gate has opened in the gym, between the climbing ropes. <N> is already on the landing with her laminated sign, calling cues in a perfectly calm voice. Every class knows its part.",
		choices = {
			{ label = "Hold the gym doors", hint = "An E-rank Gate. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(1, 1, "Whatever's coming out of the gym"),
				win = { strength = 1, charisma = 2, close = true, next = { "4", 1 }, log = "You held the doors shut until the Association's team arrived. Behind you, three hundred children walked out of the building in three minutes and thirty-eight seconds. Not one was hurt." },
				lose = { vitality = hurt(1, 0.8), close = true, next = { "4", 1 }, log = "Something got a claw through the door and caught your arm. You held anyway. Every child was out in three thirty-eight." } },
			{ label = "Sweep the toilets and the music room", clash = chk("agility", 2, 5, 3, "Three floors and a ticking clock"),
				win = { close = true, willpower = 2, next = { "4", 1 }, log = "You found two Year 3s hiding in the music room, scared stiff, and walked them out holding hands. The headcount came out exact." },
				lose = { next = { "4", 1 }, log = "You took the long way. A teacher had already found the two in the music room. The headcount was exact anyway." } },
			{ label = "Keep the line moving on the landing", result = { charisma = 2, close = true, next = { "4", 1 }, log = "You did your part. So did everyone else. Three minutes thirty-eight. Every child out, every child home." } },
		},
	},
	{
		key = "4", title = "Citywide",
		text = "The education office wants <N>'s drill in every school in the city, and they want her on the evening news explaining it. She'd rather face another Gate in the gym than a camera. 'You do it,' she says, half joking.",
		choices = {
			{ label = "Coach her for the camera", clash = chk("charisma", 2, 6, 3, "A television studio"),
				win = { close = true, charisma = 2, next = { "5", 2 }, log = "She did it in one take, holding the laminated sign. The clip went round every parent's group chat in the country." },
				lose = { next = { "5", 2 }, log = "She froze for ten seconds on air, then held up the sign and said, 'Walk, don't run.' Somehow that was better." } },
			{ label = "Do the interview with her", result = { close = true, charisma = 1, next = { "5", 2 }, log = "You did it side by side. She talked about the children. You talked about her. The presenter cried a little." } },
		},
	},
	{
		key = "5", title = "Walk, Don't Run",
		text = "Every school in the city runs <N>'s drill now. The children call it the Cheong. She still teaches Year 5, still gives out stickers, still runs the drill once a month, and the record is three minutes and twenty-nine seconds.",
		result = { sanity = 6, close = true, log = "She sent you a sticker in an envelope. On the back: 'For the landing.'", codex = "lx_life_school" },
	},
}, { after = {
	text = "At a primary school's open day, a teacher is running a fire drill like a play: every class has a part, the fastest gets a sticker. The children are laughing. You stand at the gate watching, and your chest goes tight for no reason you can name.",
	hello = "Ask her what the record is",
	helloLog = "'Three minutes forty,' she said proudly. 'We'll get it lower.' You were sure, completely sure, that she would.",
} }))

-- ── Sangmin Ji: three in the morning ─────────────────────────────────────────
add(K.story("npc_sangmin_ji", {
	{
		key = "1", title = "The Voice",
		text = "You've heard <N>'s voice a hundred times without knowing it: the calm one on the emergency line that says which street, which Gate, which team. In person he's shorter than his voice, and very tired, and very glad someone wants to talk about anything else.",
		choices = {
			{ label = "Meet him at the river at dawn", result = { close = true, sanity = 2, next = "2", log = "You watched the sun come up over the Han with him after his shift. He talked about radio dramas for an hour. Not one word about Gates." } },
			{ label = "Ask what the job's like", clash = chk("charisma", 2, 5, 3, "A man who doesn't talk about work"),
				win = { close = true, next = "2", log = "'Like being the only one awake in a city of ten million,' he said. 'And they're all depending on you to stay awake.'" },
				lose = { next = "2", log = "He changed the subject to radio dramas. You let him." } },
		},
	},
	{
		key = "2", title = "Two Breaks, One Team", tags = { "people", "story", "danger" },
		text = "Three in the morning, and your phone rings: <N>, voice still calm. Two Gates have broken at once, one in a residential block, one in a train depot, and he has one team in range. 'I'm not asking you to decide,' he says. 'I'm asking you to be on the line while I do.'",
		choices = {
			{ label = "Stay on the line", clash = chk("willpower", 2, 8, 3, "Three in the morning"),
				win = { close = true, willpower = 2, next = { "3", 1 }, log = "He sent the team to the residential block. You stayed on the line while he talked the depot's night workers into a locked office for forty minutes. Everyone at both lived." },
				lose = { sanity = -4, next = { "3", 1 }, log = "He sent the team to the block. At the depot, not everyone made it into the office. He thanked you for staying on the line. His voice was still calm." } },
			{ label = "Go to the depot yourself", hint = "A D-rank break. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(2, 0.9, "A D-rank break in a train depot"),
				win = { close = true, strength = 2, next = { "3", 1 }, log = "You reached the depot six minutes before anyone else could have. He talked you through the building on the radio, door by door. Everyone lived." },
				lose = { vitality = hurt(2, 0.7), next = { "3", 1 }, log = "You got there and got hurt, and the night workers got out while it was busy with you. He called the ambulance before you'd finished falling." } },
		},
	},
	{
		key = "3", title = "The Inquiry",
		text = "A family has filed a complaint: their father died at a break on a night <N> sent the team somewhere else. The Association has opened an inquiry. He's suspended pending the outcome, and he hasn't slept since.",
		choices = {
			{ label = "Testify for him", clash = chk("charisma", 2, 7, 3, "An inquiry panel"),
				win = { close = true, charisma = 2, next = { "4", 1 }, log = "You told them what you'd heard on the line that night: a man making the least bad decision with no time to make it. The panel cleared him." },
				lose = { next = { "4", 1 }, log = "The panel cleared him, but slowly, and the family never accepted it. He doesn't blame them." } },
			{ label = "Go and see the family", clash = chk("willpower", 2, 8, 3, "A family's grief"),
				win = { close = true, willpower = 2, next = { "4", 1 }, log = "They didn't forgive anyone. But they withdrew the complaint after you told them about the other break, and the people who lived." },
				lose = { sanity = -3, next = { "4", 1 }, log = "They asked you to leave. You did." } },
		},
	},
	{
		key = "4", title = "Dawn",
		text = "<N> is back on nights, cleared, and thinking of leaving. There's a small cafe by the river for sale, the one where he watches the sun come up. 'I could make coffee for people coming off shift,' he says. 'I'd never have to decide anything worse than milk.'",
		choices = {
			{ label = "Tell him to buy the cafe", result = { close = true, sanity = 3, setFlags = { "@cafe" }, log = "He bought it. It opens at five in the morning. Every dispatcher in the city drinks there, and he plays radio dramas over the speakers." } },
			{ label = "Tell him to train the new dispatchers", clash = chk("charisma", 2, 6, 3, "A tired man"),
				win = { close = true, setFlags = { "@trainer" }, log = "He trains them now. The first thing he teaches is how to say 'which street?' calmly. The second is how to go to the river at dawn." },
				lose = { close = true, setFlags = { "@cafe" }, log = "He bought the cafe. He still answers the phone when a new dispatcher calls him at three in the morning. They all have his number." } },
		},
	},
}, { after = {
	text = "There's a little cafe by the Han that opens at five in the morning. The owner plays old radio dramas over the speakers and talks to the night-shift nurses and bus drivers like they're family. His voice is very calm. It's the kind of voice you'd trust in an emergency.",
	hello = "Order a coffee and stay for the sunrise",
	helloLog = "He brought it to the window seat without being asked. 'Best hour of the day,' he said. You watched the river go gold, and felt, for some reason, very safe.",
} }))

-- ── Eunkyung Ju: the tape ───────────────────────────────────────────────────
add(K.story("npc_eunkyung_ju", {
	{
		key = "1", title = "Behind the Tape",
		text = "At a cordon, a guild Hunter ducks under <N>'s tape to get his camera closer to an unmeasured Gate. She tells him to step back. He laughs and tells her what rank he is. She arrests him in front of forty people, and he lets her, because everyone's filming.",
		choices = {
			{ label = "Give her your statement", result = { close = true, setFlags = { "@witness" }, next = "2", log = "You told the officer taking statements exactly what you saw. <N> nodded at you over the crowd. It was the only thanks you were going to get, and you didn't need more." } },
			{ label = "Upload your own footage", result = { charisma = 1, setFlags = { "@witness" }, next = "2", log = "Your clip had the clearest angle. It was on the news by evening. The guild didn't enjoy that." } },
			{ label = "Keep walking", result = { next = "2", log = "You kept walking. You read about it later: 'Inspector arrests B-rank at cordon'." } },
		},
	},
	{
		key = "2", title = "The Guild's Lawyer",
		text = "The Hunter's guild is suing <N> personally: wrongful arrest, damage to reputation. Their lawyers are expensive. The police union's is not. She needs a witness who'll stand up in court and say what happened.",
		choices = {
			{ label = "Stand up in court", requires = { flags = { "@witness" } }, clash = chk("willpower", 2, 7, 3, "A guild's lawyers"),
				win = { close = true, willpower = 2, next = { "3", 1 }, log = "You told the court what you saw. The guild's lawyer tried for an hour to make it sound like something else. It didn't. The suit was dismissed." },
				lose = { next = { "3", 1 }, log = "The lawyer made you sound unsure. The judge didn't buy it. The suit was dismissed anyway, barely." } },
			{ label = "Find her a better lawyer", requires = { flags = { "met_npc_hyeonu_eun" } }, result = { close = true, next = { "3", 1 }, log = "<N:npc_hyeonu_eun> took the case for nothing, because he likes losing guilds' money. He won in a day." } },
			{ label = "Wish her luck", result = { next = { "3", 1 }, log = "She won, eventually, with the union's lawyer and a lot of footage." } },
		},
	},
	{
		key = "3", title = "The Market Line", tags = { "people", "story", "danger" },
		text = "A Gate breaks in a covered market, and the nearest Hunters are twelve minutes out. <N> and six officers with no rank and no mana are holding the market's back exit with a delivery van and a megaphone while three hundred people get out of the front.",
		choices = {
			{ label = "Hold the van with them", hint = "A D-rank break.", clash = chk("vitality", 2, 8, 3, "A D-rank break and a delivery van"),
				win = { close = true, willpower = 3, vitality = 1, next = { "4", 1 }, log = "Twelve minutes. You leaned on the van with six officers while something hit the other side of it. When the Hunters arrived, the market was empty and everyone in it was home." },
				lose = { vitality = { -22, -10 }, next = { "4", 1 }, cause = "Killed holding a market exit in a Dungeon Break", log = "The van shifted and something got through the gap. <N> pulled you back by the collar. Everyone still got out." } },
			{ label = "Fight it", hint = "A D-rank break. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(2, 1, "A D-rank break in a market"),
				win = { close = true, strength = 2, next = { "4", 1 }, log = "You went over the van and into the market. By the time the response team arrived you'd cleared it, and <N> was taking your statement." },
				lose = { vitality = hurt(2, 0.7), next = { "4", 1 }, log = "You went over the van and came back over it much faster. The officers held. The Hunters arrived." } },
			{ label = "Run the crowd out of the front", clash = chk("charisma", 2, 6, 3, "Three hundred frightened people"),
				win = { charisma = 2, next = { "4", 1 }, log = "You kept the front moving. Nobody fell. <N> found you afterwards and said, 'Good,' which from her is a speech." },
				lose = { next = { "4", 1 }, log = "There was a crush at the front door. Everyone got out with bruises." } },
		},
	},
	{
		key = "4", title = "A Desk",
		text = "<N> is being offered a promotion: a desk at headquarters, writing the Gate-response procedures for every police station in the country. No more tape. No more vans. She asks what you'd do, which is the first time she's asked anyone that.",
		choices = {
			{ label = "Take the desk and write it right", result = { close = true, sanity = 3, log = "She took it. The new procedures say, on page one, that a police cordon applies to everyone, whatever their rank. The guilds complained. The procedures stayed." } },
			{ label = "Stay at the tape", result = { close = true, sanity = 2, log = "She turned it down. She's still the first uniform at half the Gates in Guro, with a roll of tape and a megaphone and no rank at all." } },
		},
	},
}, { after = {
	text = "A traffic officer is directing cars around a burst water main, calm and absolutely immovable, while a man in an expensive car argues with her. She lets him finish, then points him the long way round. He goes.",
	hello = "Tell her she handled that well",
	helloLog = "'Rules are rules,' she said, not smiling, and then, after a moment, smiling a little. You felt like cheering, and didn't know why.",
} }))

return out
