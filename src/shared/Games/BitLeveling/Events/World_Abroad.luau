--[[
	THE WORLD: ABROAD (ORIGINAL GAME CONTENT). Life under the Gates in the other cities a life can
	be born in (Tokyo, the California coast, New York, Beijing, Mumbai), the canon story's public
	world events as ordinary people lived them (only what the news could know, in the years
	Spec's canon timeline puts them), and postcards from the roster's people abroad, once you've
	met them.

	Built with Events/Npc_Kit.luau's Kit.world.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS
local KOREA = { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon", "busan", "gwangju", "daegu", "jeju" }

return K.worlds({
	-- ── the cities abroad ──────────────────────────────────────────────────────
	{
		id = "wl_ab_salvage_beach", title = "The Salvage Coast", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 4, district = "us_west" },
		text = "Every spring the salvage guilds of the California coast run a beach day: volunteers in orange vests walking the sand in long lines, picking up whatever the sea has brought back from the year of the dragon. Mostly it's concrete and glass. Sometimes it's somebody's front door, still with its number on.",
		codex = "lx_history_dragon",
		choices = {
			{ label = "Walk the line", result = { vitality = 1, sanity = 2, charisma = 1, log = "You found a ceramic house number, 14, and handed it in. Somebody from the salvage guild matched it to an address in an hour. Somebody's grandson came to collect it that afternoon." } },
			{ label = "Talk to the old salvagers", result = { intelligence = 1, log = "The oldest of them had been on the first cleanup crews. 'We didn't know what we were picking up,' he said. 'We just knew someone would want it back.'" } },
		},
	},
	{
		id = "wl_ab_monsoon", title = "Monsoon Gates", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 2, district = "mumbai" },
		text = "Monsoon, and the streets are knee-deep, and a Gate has opened in the middle of a flooded crossing, turning slowly in the water like a whirlpool in a whirlpool. The neighbourhood has done this before. Shopkeepers are passing children hand to hand over the water to the upper floors.",
		choices = {
			{ label = "Join the human chain", result = { strength = 1, charisma = 2, sanity = 2, log = "You passed eleven children and a goat up the chain. The goat was the hardest. The Monsoon Guild's raid team waded in an hour later to a round of applause from every balcony." } },
			{ label = "Help the chai seller keep his stall dry", result = { charisma = 1, sanity = 2, log = "He kept serving the whole time, from an upper step, for free, to anyone who'd been in the water. 'Monsoon and Gates,' he said, 'and still people want chai.'" } },
		},
	},
	{
		id = "wl_ab_hutong_drill", title = "The Brigade's Drill", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 3, district = "beijing" },
		text = "The Western Hills Brigade is running a Gate drill through the narrow lanes of your old neighbourhood: state Hunters in matching uniforms, moving in absolute silence, while the grandmothers of the lane sit outside on stools and rate their technique out loud.",
		codex = "lx_orgs_abroad_guilds",
		choices = {
			{ label = "Sit with the grandmothers", result = { charisma = 2, sanity = 2, log = "They gave the drill a six. The brigade's commander heard, came over, and asked what would make it a seven. 'Smile,' said the eldest. He didn't. They gave him a seven anyway." } },
			{ label = "Watch how they move", result = { agility = 1, intelligence = 1, log = "Every one of them knew where every other one was without looking. You'd never seen anything like it. You practised walking like that down your own lane for a week, and walked into a bicycle." } },
		},
	},
	{
		id = "wl_ab_subway_map", title = "The Subway Map", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 3, district = "new_york" },
		text = "Someone has been marking the subway map at your station with tiny red stickers: one for every Gate that has ever opened on the line. There are a lot of stickers. The transit authority keeps peeling them off. They keep coming back, in the right places, overnight.",
		choices = {
			{ label = "Add the one you saw", result = { sanity = 1, charisma = 1, log = "You put a sticker on your own station, where you'd seen one open on the platform. The next morning someone had written the date beside it in tiny handwriting." } },
			{ label = "Try to find out who does it", clash = chk("intelligence", 2, 5, 3, "A city of eight million"),
				win = { intelligence = 2, log = "A retired signalman. He'd kept a list since the first year. 'People should know which stations,' he said. 'Not to be scared. To know.'" },
				lose = { log = "You never found out. The stickers are still there." } },
		},
	},
	{
		id = "wl_ab_shinjuku_flowers", title = "Shinjuku's Flowers", weight = 4, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 12, district = "tokyo" },
		text = "On the corner where the giants walked, the city has put up a plain stone with no words on it. Every morning someone leaves fresh flowers there before the first train. Nobody knows who. People have tried to find out and stopped trying, out of courtesy.",
		codex = "lx_history_tokyo",
		choices = {
			{ label = "Leave flowers of your own", result = { sanity = 3, log = "You came at dawn with a bunch of chrysanthemums. There were already fresh ones there. You put yours beside them and bowed and went to work." } },
			{ label = "Stand there for a minute on the way to work", result = { willpower = 1, sanity = 1, log = "A salaryman stood next to you, then a schoolgirl, then a delivery rider, for exactly one minute. Then everyone went on. Nobody spoke. It happens every morning." } },
		},
	},
	{
		id = "wl_ab_holiday", title = "A Holiday Somewhere Quiet", weight = 2, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 4, min = { money = 8 } },
		text = "You take a holiday somewhere with hardly any Gates: a small country, a mountain town, a hotel with no shelter floor at all. The locals are friendly and curious. Every single one of them, when they hear where you're from, asks the same question: 'Is it true? Is it really like that?'",
		choices = {
			{ label = "Tell them honestly", result = { money = -3, sanity = 6, charisma = 1, log = "You told them about the sirens and the vans and the night markets, and they listened, appalled and fascinated. On the last night you realised you'd slept nine hours every night for a week, and that you missed home anyway." } },
			{ label = "Talk about anything else", result = { money = -3, sanity = 7, log = "You talked about food, weather and football for a fortnight and didn't once look up at the sky. It was the most restful thing you've ever done." } },
		},
	},
	{
		id = "wl_ab_coast_family", title = "The Family from the Coast", weight = 3, once = true, tags = { "people" },
		when = { minAge = 10, minYear = 3, maxYear = 6, district = KOREA },
		text = "A family from the American West Coast has moved into your building: they lost their house the year the dragon came, and their relatives here took them in. The children don't speak Korean yet. The youngest has been sitting on the stairs every afternoon, watching the door.",
		codex = "lx_history_dragon",
		choices = {
			{ label = "Teach the youngest some words", result = { charisma = 2, intelligence = 1, log = "You started with 'hello', 'thank you' and 'tteokbokki'. By autumn the youngest was correcting your English. They still send you a card every New Year." } },
			{ label = "Ask the parents what it was like", result = { willpower = 1, sanity = -1, log = "The father told you, quietly, about the sky that day. Then he said, 'We were lucky. We had somewhere to go.' He said it twice, as if he'd been practising." } },
		},
	},
	{
		id = "wl_ab_visa_office", title = "The Visa Office", weight = 3, once = true, tags = { "people" },
		when = { minAge = 20, minYear = 4, form = HUNTERS, flags = { "licensed" } },
		text = "A guild abroad has offered you a contract: a year of joint raids in a city with more Gates than Hunters. The pay is excellent. The visa for an awakened person takes four months, three interviews, a medical, a mana reading and a form that asks you to list every Gate you've ever entered.",
		codex = "lx_orgs_international",
		choices = {
			{ label = "Apply, and fill in every Gate", clash = chk("intelligence", 2, 5, 3, "Four months of paperwork"),
				win = { intelligence = 1, money = { 3, 6 }, willpower = 1, log = "Visa granted. You spent a hard, strange, good year abroad, learned to say 'behind me' in another language, and came home with savings and a second family of Hunters." },
				lose = { sanity = -2, log = "The visa came through a month after the contract had been given to someone else. You framed the rejection letter from the guild. It was very polite." } },
			{ label = "Stay home", result = { sanity = 1, log = "You stayed. The Gates here need people too. That's what you told yourself, and it was true." } },
		},
	},
	-- ── the canon story's public world events, as ordinary people lived them ────
	{
		id = "wl_ab_dragon_tv", title = "The Night of the Dragon", weight = 6, once = true, era = "canon", tags = { "people" },
		when = { minAge = 6, minYear = 2, maxYear = 2, notDistrict = "us_west" },
		text = "Every television in the country is showing the same thing: the American West Coast, from a helicopter, very far away. Something enormous in the smoke. A newsreader who has stopped reading and is just watching, like everyone else.",
		codex = "lx_history_dragon",
		choices = {
			{ label = "Watch it all night", result = { sanity = -3, willpower = 1, log = "You watched until dawn. You learned the word 'S-rank' that night, like everyone did. The next morning the whole country went to work and nobody talked about anything else." } },
			{ label = "Turn it off and call your family", result = { charisma = 1, sanity = -1, log = "You called everyone. Nobody was near it. Everyone was watching it. You stayed on the phone with each other for a long time, not saying much, the television on in every background." } },
		},
	},
	{
		id = "wl_ab_jeju_news_abroad", title = "Jeju on the Radio", weight = 6, once = true, era = "canon", tags = { "people" },
		when = { minAge = 8, minYear = 6, maxYear = 6, district = { "tokyo", "us_west", "new_york", "beijing", "mumbai" } },
		text = "The radio says an island in South Korea has fallen to a Dungeon Break and is being evacuated. The newsreader mispronounces its name. A map comes up on the screen at the café: a small island, very far away, coloured red.",
		codex = "lx_history_jeju",
		choices = {
			{ label = "Find a way to donate", result = { charisma = 1, money = -1, sanity = 1, log = "There was a donation drive at the Korean grocery on the corner. The owner's sister lived on the island. She'd got out. He cried when he told you, and then charged you for the kimchi anyway, which you respected." } },
			{ label = "Look up the island", result = { intelligence = 1, log = "Volcanic, tangerines, stone walls, a mountain in the middle. More than half a million people. You looked at the photographs for a long time." } },
		},
	},
	{
		id = "wl_ab_conference", title = "The Conference", weight = 6, once = true, era = "canon", tags = { "people" },
		when = { minAge = 14, minYear = 11, maxYear = 11 },
		text = "The International Guild Conference in America is on every screen at work: the world's biggest guilds in one room, cameras outside the hotel, commentators guessing which Korean guild will sign which foreign Hunter. Then, in the middle of the afternoon, the coverage changes. A National Level Hunter has been found dead.",
		codex = "lx_orgs_international",
		choices = {
			{ label = "Keep watching", result = { sanity = -2, intelligence = 1, log = "Nobody on the news knew anything. They said so, over and over, for hours. That was the most frightening part: that the people who were supposed to know didn't." } },
			{ label = "Turn it off and get back to work", result = { willpower = 1, log = "You turned it off. Somebody turned it back on. Nobody did any work that afternoon, anywhere, you suspect." } },
		},
	},
	{
		id = "wl_ab_tokyo_blankets", title = "Blankets for Tokyo", weight = 6, once = true, era = "canon", tags = { "people" },
		when = { minAge = 8, minYear = 11, maxYear = 11, notDistrict = "tokyo" },
		text = "After the giants in Tokyo, a donation drive has filled the community hall: blankets, tins, baby formula, torches, all being packed into boxes addressed in two languages. The grandmothers of the neighbourhood have taken over the tape guns and are packing the boxes fastest.",
		codex = "lx_history_tokyo",
		choices = {
			{ label = "Pack boxes all weekend", result = { charisma = 1, sanity = 3, log = "Two hundred and forty boxes. An old man next to you wrote 'from your neighbours' on every one of his, in careful Japanese he'd learned from a phrasebook that morning." } },
			{ label = "Give what you can", result = { money = -1, sanity = 2, log = "You gave money and a box of torches. The torches, you heard later, went to a shelter in Shinjuku. You like to think about them, lit." } },
		},
	},
	{
		id = "wl_ab_hired_abroad", title = "Hunters for Hire", weight = 4, once = true, era = "canon", tags = { "people" },
		when = { minAge = 14, minYear = 11, maxYear = 11 },
		text = "The news is all about foreign Hunters being flown into Japan for the S-rank Gate in Tokyo, and how much they're being paid. A man at the next table in the café is outraged. 'It's a disaster,' he says, 'and they're running an auction.' The woman with him says that's how it's always worked.",
		codex = "lx_orgs_economics",
		choices = {
			{ label = "Side with him", result = { charisma = 1, log = "'Somebody should do it for nothing,' he said. 'Somebody always does,' said the woman, 'and they're the ones on the memorial walls.' Nobody said anything for a while." } },
			{ label = "Side with her", result = { intelligence = 1, log = "'S-ranks are a country's army,' she said. 'Nobody lends their army for free.' He didn't have an answer. Neither did you." } },
		},
	},
	-- ── postcards from the roster's people abroad, once you've met them ────────────
	{
		id = "wl_ab_card_aiko", title = "A Postcard from Tokyo", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 4, flags = { "met_npc_aiko_mori" }, notFlags = { "gone_npc_aiko_mori" } },
		text = "A postcard from <N:npc_aiko_mori>, of a Tokyo shrine in the rain: 'Writing a long piece about Korea's small guilds for a paper that wants a short one. I quoted you, anonymously, as a source who knows. I hope that's all right. You do know. Come and visit. I'll show you the good noodles.'",
		choices = {
			{ label = "Write back", result = { charisma = 1, sanity = 2, log = "You wrote back with three corrections to her article and a list of noodle places in your city. She sent the article with the corrections in it, and a photograph of her eating at one of the places." } },
			{ label = "Put it on the fridge", result = { sanity = 2, log = "The shrine in the rain is on your fridge. Every so often you read the line about knowing, and feel as if you do." } },
		},
	},
	{
		id = "wl_ab_card_marisol", title = "A Photograph from the Air", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 4, flags = { "met_npc_marisol_vega" }, notFlags = { "gone_npc_marisol_vega" } },
		text = "An envelope from <N:npc_marisol_vega> with a photograph inside, taken from a light aircraft over the California coast at dawn: the whole shoreline, rebuilt, gold in the early light, and in the corner of the frame, very small, a Gate in the hills. On the back: 'Found this one before anyone else. Thought of you.'",
		choices = {
			{ label = "Frame it", result = { sanity = 3, log = "It's the most beautiful photograph you own, and there's a Gate in it, and you've decided that's what the world looks like now: beautiful, with a Gate in the corner." } },
			{ label = "Ask how she found it", result = { intelligence = 1, log = "She wrote back four pages about wind, light and the way the air shimmers over a new Gate before the instruments can see it. You read it three times." } },
		},
	},
	{
		id = "wl_ab_card_wei", title = "A Letter on Lab Paper", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 5, flags = { "met_npc_wei_zhao" }, notFlags = { "gone_npc_wei_zhao" } },
		text = "A long letter from <N:npc_wei_zhao>, written on lab paper, half of it equations about how a crystal core holds its charge. The other half is about the city in autumn, the persimmons in the market, and one sentence in the middle that she's underlined twice: 'Nobody believes a core could light a city. I'll show them.'",
		codex = "lx_life_energy",
		choices = {
			{ label = "Write back about the persimmons", result = { charisma = 1, sanity = 2, log = "You wrote two pages about the persimmons at your own market and none about cores. She wrote back that it was the most useful letter she'd had all year." } },
			{ label = "Try to follow the equations", clash = chk("intelligence", 2, 6, 3, "Mana physics"),
				win = { intelligence = 3, log = "You followed about two-thirds of them, and wrote back with a question about the other third. She replied with a single line: 'Nobody has asked me that. Thank you.'" },
				lose = { intelligence = 1, log = "You followed the first line. You framed the rest. It looks very impressive on the wall." } },
		},
	},
	{
		id = "wl_ab_card_meera", title = "Row Nine Million", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 6, flags = { "met_npc_meera_iyer" }, notFlags = { "gone_npc_meera_iyer" } },
		text = "A thick envelope from <N:npc_meera_iyer> in Mumbai: the published results of her awakening survey, ten million rows. A sticky note on page one: 'Nobody could find a pattern. That IS the finding. Thank you for being a row.' Underneath, smaller: 'Rain here. Come in winter.'",
		codex = "lx_gates_science",
		choices = {
			{ label = "Read the whole report", result = { intelligence = 2, log = "Awakenings in every age, every city, every walk of life, at random, as far as anyone could tell. It was strangely comforting: nobody had been chosen, and nobody had been passed over." } },
			{ label = "Write back about winter", result = { charisma = 1, sanity = 2, log = "She sent back a list of everywhere you should eat in Mumbai in winter, ranked, with a statistical confidence interval for each." } },
		},
	},
	{
		id = "wl_ab_card_tobias", title = "From the Tunnels", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 5, flags = { "met_npc_tobias_greene" }, notFlags = { "gone_npc_tobias_greene" } },
		text = "A postcard of the New York subway from <N:npc_tobias_greene>, in handwriting like a ransom note: 'Platform at 14th Street. Gate in the tunnel, everyone out, nobody hurt, and the kids on the platform cheered. My shield's got a new dent, looks like Florida. Thought you'd want to know some days are good ones.'",
		choices = {
			{ label = "Send him a drawing of the dent", result = { charisma = 1, sanity = 3, log = "You drew Florida, badly, and he put your drawing up in the Hudson Line's locker room, and the guild started calling the shield Florida." } },
			{ label = "Keep it in your pocket for bad days", result = { sanity = 2, willpower = 1, log = "On a bad day months later you found it in your coat. Some days are good ones. You'd needed telling." } },
		},
	},
	{
		id = "wl_ab_card_kenta", title = "Kenta's Sword Lesson", weight = 4, once = true, tags = { "people" },
		when = { minAge = 16, minYear = 4, flags = { "met_npc_kenta_morioka" }, notFlags = { "gone_npc_kenta_morioka" } },
		text = "A parcel from <N:npc_kenta_morioka>, wrapped like a present, very precisely: a wooden practice sword, a little dented, the one he learned on as a boy, and a note in careful Korean. 'For practice. Every morning, one hundred. You will hate it. Then you will not.'",
		choices = {
			{ label = "Do the hundred, every morning", result = { strength = 1, agility = 1, willpower = 1, log = "You hated it for a month. Then you didn't. You still do them, most mornings, before anyone else is awake." } },
			{ label = "Hang it on the wall", result = { sanity = 2, log = "It hangs over the door. You took it down once, did ten, and put it back up, and wrote to him that you were doing a hundred. You suspect he knows." } },
		},
	},
})
