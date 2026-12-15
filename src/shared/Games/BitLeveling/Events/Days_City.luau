--[[
	DAYS: THE CITY AND THE YEAR (BitLeveling, ORIGINAL GAME CONTENT). Random encounters on the
	street, people who come to a Hunter for help (a lost dog past the tape, a cellar that hums, a
	shopkeeper's leaking crystal), the seasons and the holidays (New Year, the harvest moon, the
	first snow, cherry blossom, the summer rains, the lantern festival), and the places a life
	keeps: a home of its own, a ride, the forge, the auction house, a guild hall.

	Built with Events/Npc_Kit.luau (Kit.world). A request to hunt only comes to a Hunter, never to
	anyone under 16; a civilian's version asks for a different kind of help. Every name here is
	the game's own.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	-- ── encounters on the street ───────────────────────────────────────────
	{
		id = "dc_street_lost_tourist", title = "Lost at the Station", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 13 },
		text = "A tourist with a huge rucksack is turning a paper map round and round outside the station. She looks close to tears.",
		choices = {
			{ label = "Walk her there", result = { charisma = 2, sanity = 2, log = "Twenty minutes out of your way. She sent a postcard from home, addressed to 'the kind one at the station'." } },
			{ label = "Point the way", result = { charisma = 1, log = "Left, left again, past the bakery. She bowed three times." } },
		},
	},
	{
		id = "dc_street_dropped_wallet", title = "A Fat Wallet", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 13 },
		text = "There's a wallet on the pavement, stuffed with cash and cards. The name on the cards is Ma Doyun.",
		choices = {
			{ label = "Hand it in", result = { charisma = 1, sanity = 3, luck = 1, log = "Mr. Ma came to thank you himself, with a box of peaches the size of fists." } },
			{ label = "Keep the cash", result = { money = 2, sanity = -4, log = "You spent it in a week. You thought about it for a year." } },
		},
	},
	{
		id = "dc_street_market_haggle", title = "The Night Market", weight = 3, once = true, tags = { "life" },
		when = { minAge = 14, minYear = 3 },
		text = {
			"The night market is busy: skewers, socks, phone cases, and a stall selling 'lucky' monster teeth that are clearly painted pebbles.",
			"Under strings of bulbs the night market sells everything: hotteok, hair clips, and 'Gate-proof' umbrellas that are just umbrellas.",
		},
		choices = {
			{ label = "Haggle for fun", clash = chk("charisma", 2, 4, 2, "a stallholder who's heard it all"),
				win = { charisma = 1, money = 1, log = "Half price and a free sample. The stallholder said you'd make a good trader." },
				lose = { log = "You paid full price and somehow bought two of them." } },
			{ label = "Just eat", requires = { min = { money = 1 } }, result = { money = -1, sanity = 3, vitality = 1, log = "Fish cakes, tteokbokki and a hotteok for the walk home. Perfect evening." } },
		},
	},
	{
		id = "dc_street_busker_duet", title = "The Busker's Guitar", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 13 },
		text = "A busker in the square holds out her guitar. 'Anyone? One song?' The crowd looks at its feet. She looks right at you.",
		choices = {
			{ label = "Sing", clash = chk("charisma", 2, 5, 2, "a square full of strangers"),
				win = { charisma = 3, sanity = 2, log = "You sang. People stopped. Somebody filmed it. Strangers say hello to you sometimes now." },
				lose = { charisma = 1, sanity = 1, log = "Your voice cracked on the high note. The crowd cheered louder for it." } },
			{ label = "Shake your head and smile", result = { log = "Someone else got up. They were terrible. Everyone loved it." } },
		},
	},
	-- ── people who ask a Hunter for help ──────────────────────────────────
	{
		id = "dc_ask_lost_dog", title = "The Dog Past the Tape", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 16, minYear = 2 },
		text = "A girl of about nine grabs your sleeve outside a taped-off Gate zone. Her dog, Bori, slipped his collar and ran in. The Association team says they'll look 'after the sweep'.",
		choices = {
			{ label = "Go in and find Bori", clash = K.monster(1, 0.8, "an E-rank beast nosing round the rubble", "agility"),
				win = { charisma = 2, sanity = 4, setFlags = { "dc_found_bori" }, log = "Bori was under a car, shaking and fine. The girl hugged the dog, then you, then the dog again." },
				lose = { vitality = K.hurt(1, 0.5), charisma = 1, log = "You got scratched up, but you came out with Bori under one arm. The girl cried. The good kind." } },
			{ label = "Talk to the team for her", clash = chk("charisma", 2, 4, 2, "a tired team leader"),
				win = { charisma = 1, sanity = 2, log = "They sent a ranger in first thing. Bori came out wagging." },
				lose = { log = "'Rules are rules.' Bori turned up the next morning anyway, hungry and proud." } },
		},
	},
	{
		id = "dc_ask_humming_cellar", title = "The Cellar That Hums", weight = 4, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 16, minYear = 3 },
		text = "Old Mr. Gong from the noodle shop comes to you, not the Association. His cellar has hummed for three nights. 'They'll close my shop if they find a Gate. Please look first.'",
		choices = {
			{ label = "Take a look", clash = chk("intelligence", 2, 5, 2, "a hum with no source"),
				win = { intelligence = 2, money = 1, log = "Not a Gate. A dead mana crystal in the old fridge, buzzing against the pipes. Free noodles for life." },
				lose = { willpower = 1, log = "You couldn't find it, so you called the Association. It was only a crystal. The shop stayed open." } },
			{ label = "Report it properly", result = { intelligence = 1, log = "It was nothing, in the end. Mr. Gong was cross with you for a month, then forgot." } },
		},
	},
	{
		id = "dc_ask_town_beast", title = "The Village Asks", weight = 4, once = true, tags = { "hunter", "danger" },
		when = { form = { "hunter_d", "hunter_c", "hunter_b" }, minAge = 18, minYear = 4 },
		text = "A farming village up north writes to you by name. A beast that slipped out of a broken Gate has been taking their goats. The Association says it's 'on the list'.",
		choices = {
			{ label = "Take the train north", clash = K.monster(2, 0.9, "a D-rank beast in the hills", "strength"),
				win = { money = { 2, 4 }, charisma = 2, setFlags = { "dc_village_saved" }, log = "Three nights in the hills, and then it was done. The village sent you kimchi every winter after." },
				lose = { vitality = K.hurt(2, 0.6), willpower = 1, log = "It got the better of you, and an Association team finished it. The village still thanked you." } },
			{ label = "Push the Association", clash = chk("charisma", 2, 5, 3, "an office with a long list"),
				win = { charisma = 2, log = "A team went the next week. The village wrote you a thank-you letter anyway." },
				lose = { sanity = -2, log = "It stayed on the list. You heard the village moved the goats into town." } },
		},
	},
	{
		id = "dc_ask_civilian_help", title = "Can You Help Carry?", weight = 3, once = true, tags = { "people" },
		when = { form = "human", minAge = 16, minYear = 2 },
		text = "A Gate opened two streets away and the old block on the corner is being cleared. A grandmother on the fourth floor needs help with her things, and the lift is off.",
		choices = {
			{ label = "Carry her things", result = { strength = 2, charisma = 1, sanity = 2, log = "Four floors, twelve boxes, one very heavy cat. She made you tea in the shelter afterwards." } },
			{ label = "Find a Hunter to help", clash = chk("charisma", 2, 4, 2, "a busy street"),
				win = { charisma = 2, log = "A big D-rank carried the whole lot in one go and asked if there was anything else." },
				lose = { strength = 1, log = "Nobody stopped, so you did it yourself. Slowly." } },
		},
	},
	-- ── the year: seasons and holidays ────────────────────────────────────
	{
		id = "dc_season_new_year", title = "New Year's Morning", weight = 3, once = true, tags = { "family", "life" }, era = "any",
		when = { minAge = 6 },
		text = {
			"New Year. The family gathers in its best clothes, everyone bows to the eldest, and there is far too much rice cake soup.",
			"It's the first morning of the year. The streets are quiet, the shops are shut, and every kitchen smells of soup.",
		},
		choices = {
			{ label = "Bow to the elders", result = { charisma = 1, sanity = 3, money = { 0, 1 }, log = { "Envelopes of money, and advice you didn't ask for. Both welcome.", "A grandmother pressed a coin into your hand and said, 'Be good this year.' You tried." } } },
			{ label = "Watch the first sunrise", result = { willpower = 2, sanity = 2, log = "You went up the hill in the cold dark and saw the year begin. It looked like a good one." } },
		},
	},
	{
		id = "dc_season_harvest_moon", title = "The Harvest Moon", weight = 3, once = true, tags = { "family" }, era = "any",
		when = { minAge = 6 },
		text = "Harvest festival: three days off, half-moon rice cakes and the whole family in one small flat. The moon is huge and orange.",
		choices = {
			{ label = "Make rice cakes together", result = { sanity = 3, charisma = 1, log = "Yours were lumpy. Everyone said they were the best. That's what family's for." } },
			{ label = "Visit the old graves", result = { sanity = 2, willpower = 1, log = "You swept the stones and told them the news. The wind seemed to listen." } },
		},
	},
	{
		id = "dc_season_first_snow", title = "First Snow", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 5 },
		text = "The first snow of the year comes down soft and slow, and the whole city goes quiet under it.",
		choices = {
			{ label = "Build a snowman", result = { sanity = 3, log = { "His nose was a carrot. His eyes were bottle caps. He lasted two whole days.", "A small, lopsided snowman, wearing your scarf. Worth being cold for." } } },
			{ label = "Text someone you miss", result = { charisma = 1, sanity = 2, log = "'It's snowing.' 'I know. I thought of you.' That was all. It was enough." } },
		},
	},
	{
		id = "dc_season_blossom", title = "Cherry Blossom", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 5 },
		text = "The cherry trees along the river burst into pink overnight. Everyone in the city seems to be walking under them at once.",
		choices = {
			{ label = "Have a picnic", result = { sanity = 4, log = "Kimbap, strawberries and petals in everything. A perfect day." } },
			{ label = "Go at dawn, alone", result = { sanity = 3, willpower = 1, log = "Nobody else there but a man walking a very old dog. The petals fell like snow." } },
		},
	},
	{
		id = "dc_season_monsoon", title = "The Summer Rains", weight = 3, once = true, tags = { "life" },
		when = { minAge = 13, minYear = 2 },
		text = "The summer rains come in hard. The river rises, the low roads close, and the Association warns that Gates like the wet.",
		choices = {
			{ label = "Help fill sandbags", result = { strength = 2, charisma = 1, log = "A whole street of strangers passing bags hand to hand. You knew all their names by night." } },
			{ label = "Stay in and stay dry", result = { sanity = 2, intelligence = 1, log = "Rain on the window, a pot of tea, a long book. The river went down on its own." } },
			{ label = "Patrol the river paths", requires = { form = HUNTERS }, result = { willpower = 2, money = 1, log = "Two small breaks by the water, both shut fast. The Association sent a thank-you, and a bill for your boots." } },
		},
	},
	{
		id = "dc_season_lanterns", title = "The Lantern Festival", weight = 3, once = true, tags = { "life", "people" }, era = "any",
		when = { minAge = 6 },
		text = "For the lantern festival the river is full of floating lights, one for every wish. A stall sells paper lanterns and pens.",
		choices = {
			{ label = "Wish for yourself", result = { willpower = 2, luck = 1, log = "You wrote it small, so nobody would see. Your lantern floated further than any of the others." } },
			{ label = "Wish for someone else", result = { sanity = 3, charisma = 1, log = "You wrote a name. You won't say whose. The lantern went round the bend and out of sight." } },
		},
	},
	{
		id = "dc_season_winter_market", title = "The Winter Market", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 6 },
		text = "At the end of the year the square fills with a winter market: lights in every tree, hot chestnuts, a choir of kids in red hats.",
		choices = {
			{ label = "Buy gifts for everyone", requires = { min = { money = 1 } }, result = { money = -1, charisma = 2, sanity = 2, log = "Socks, mostly. Very good socks. Everyone was delighted." } },
			{ label = "Listen to the choir", result = { sanity = 3, log = "They sang slightly out of tune and completely from the heart." } },
		},
	},
	-- ── places a life keeps: home, ride, forge, auction, guild hall ───────
	{
		id = "dc_home_housewarming", title = "A Housewarming", weight = 3, once = true, tags = { "people", "life" }, era = "any",
		when = { minAge = 20 },
		text = "You finally have a home that feels like yours. Your friends want a housewarming. Your home has four chairs.",
		choices = {
			{ label = "Throw a big party", result = { charisma = 2, sanity = 3, money = -1, log = "Twenty people, four chairs, toilet paper as gifts like the old custom. A wonderful mess." } },
			{ label = "A quiet dinner for two", result = { sanity = 4, log = "One friend, one pot of stew, one long talk. The place felt like home after that." } },
		},
	},
	{
		id = "dc_home_hunter_flat", title = "The Flat Above the Gate Office", weight = 3, once = true, tags = { "hunter", "life" },
		when = { form = HUNTERS, minAge = 19, minYear = 3 },
		text = "The Association rents cheap flats to Hunters above its district office. Thin walls, a siren on the roof, and a gym in the basement that never closes.",
		choices = {
			{ label = "Move in", result = { strength = 1, money = 1, sanity = -1, setFlags = { "dc_assoc_flat" }, log = "The siren woke you twice a month. The gym made up for it." } },
			{ label = "Find somewhere quiet", result = { sanity = 3, money = -1, log = "A small place by the park, a long way from any siren. You sleep like a stone." } },
		},
	},
	{
		id = "dc_ride_hunter_bike", title = "A Ride of Your Own", weight = 3, once = true, tags = { "hunter", "life" },
		when = { form = HUNTERS, minAge = 18, minYear = 3 },
		text = "A Gate call comes across town and the taxi takes forty minutes. Every other Hunter on the team has a bike. Yours is a bus pass.",
		choices = {
			{ label = "Buy a used motorbike", requires = { min = { money = 3 } }, result = { money = -3, agility = 2, setFlags = { "dc_hunter_ride" }, log = "Second hand, matte black, one dent. You were first at the next Gate by a mile." } },
			{ label = "Ask the team for lifts", result = { charisma = 1, log = "You learned everybody's music taste. Some of it was a mistake." } },
		},
	},
	{
		id = "dc_ride_race", title = "The Midnight Challenge", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 18, flags = { "dc_hunter_ride" } },
		text = "A cocky C-rank with a very loud bike pulls up next to you at the lights and revs his engine. 'Race you to the river?'",
		choices = {
			{ label = "Race him, safely", clash = chk("agility", 2, 5, 2, "a very loud bike"),
				win = { agility = 2, charisma = 1, log = "You won by a length and kept to the limit. He bought you coffee and asked for tips." },
				lose = { charisma = 1, log = "He won. He was so pleased he told the whole guild. You let him." } },
			{ label = "Wave him on", result = { sanity = 2, log = "He roared off and got a ticket two streets later. You saw it happen. Lovely." } },
		},
	},
	{
		id = "dc_forge_apprentice", title = "The Forge Wants Hands", weight = 3, once = true, tags = { "work" },
		when = { minAge = 15, minYear = 3 },
		text = "The smith at the district forge, a broad woman called Maeng Ok-ja, needs an apprentice to work the bellows and sweep the crystal dust. Hard work, honest pay.",
		choices = {
			{ label = "Take the job", result = { strength = 2, money = 1, setFlags = { "dc_forge_friend" }, log = "Your arms got strong and your eyebrows got singed. Ok-ja says you've got a feel for the heat." } },
			{ label = "Ask her to teach you", clash = chk("intelligence", 2, 5, 2, "a craft with no shortcuts"),
				win = { intelligence = 2, setFlags = { "dc_forge_friend" }, log = "She showed you how to read a blade's temper by its colour. You'll never unsee it." },
				lose = { strength = 1, log = "You burned the first three tries. She said that was normal. She lied, kindly." } },
		},
	},
	{
		id = "dc_forge_favour", title = "Ok-ja's Favour", weight = 3, once = true, tags = { "hunter", "work" },
		when = { form = HUNTERS, minAge = 18, flags = { "dc_forge_friend" } },
		text = "Ok-ja from the forge calls. A customer left a cursed-looking sword and never came back. She wants a Hunter to test it before she melts it down.",
		choices = {
			{ label = "Test the sword", clash = chk("willpower", 2, 6, 3, "a blade that whispers"),
				win = { willpower = 2, money = { 1, 3 }, log = "It whispered, then gave up. Just a bad enchantment. Ok-ja reforged it and gave you half the price." },
				lose = { sanity = -3, log = "It made your hand shake for a day. Ok-ja melted it that night and made you soup." } },
			{ label = "Tell her to melt it", result = { intelligence = 1, log = "'Good,' she said. 'I didn't like its face.'" } },
		},
	},
	{
		id = "dc_auction_first_bid", title = "The Auction House", weight = 3, once = true, tags = { "hunter", "life" },
		when = { form = HUNTERS, minAge = 18, minYear = 4 },
		text = "Your first time in the Hunter auction house: velvet seats, numbered paddles, and a glass case holding a C-rank dagger everyone wants.",
		choices = {
			{ label = "Bid for the dagger", requires = { min = { money = 4 } }, clash = chk("willpower", 2, 5, 3, "a bidding war"),
				win = { money = -4, strength = 1, willpower = 1, log = "You held your paddle up longer than anyone. It's yours. It fits your hand like it was made for it." },
				lose = { money = -1, log = "A guild buyer beat you by a little. You bought a nice whetstone on the way out, to feel better." } },
			{ label = "Just watch and learn", result = { intelligence = 2, log = "Who bids early, who bids late, who never bids at all. You learned more than you would have spent." } },
		},
	},
	{
		id = "dc_auction_fake", title = "Too Good a Price", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 18, minYear = 4 },
		text = "Outside the auction house a smooth man offers you 'an A-rank ring, half price, no paperwork'. The ring glows a bit too brightly.",
		choices = {
			{ label = "Look closely", clash = chk("intelligence", 2, 5, 2, "a very good fake"),
				win = { intelligence = 2, charisma = 1, log = "Paint and a battery. You told the auction guards. He ran so fast he lost a shoe." },
				lose = { money = -1, log = "You bought it. The glow ran out on Tuesday. Lesson learned." } },
			{ label = "Walk away", result = { sanity = 1, log = "If it's too good to be true, it's a battery." } },
		},
	},
	{
		id = "dc_guild_hall_night", title = "A Night at the Guild Hall", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 18, minYear = 3 },
		text = {
			"The guild hall after a raid: boots by the door, a pot of stew on the stove, and somebody's terrible singing.",
			"It's late at the guild hall. The board is full of next week's Gates and the long table is full of tired Hunters.",
		},
		choices = {
			{ label = "Cook for everyone", result = { charisma = 2, sanity = 2, log = { "You made a mountain of fried rice. It vanished in four minutes.", "Ramen for twelve. Somebody started a toast to the cook." } } },
			{ label = "Plan the next raid", result = { intelligence = 2, log = "You stayed up with the maps until the others had gone. The next raid went perfectly." } },
			{ label = "Sing along, badly", result = { sanity = 3, log = "You were worse than the singer. Everybody joined in to drown you out." } },
		},
	},
	{
		id = "dc_guild_newbie", title = "The Guild's New Recruit", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 20, minYear = 3, flags = { "gd_member" } },
		text = "Your guild has a new recruit, an E-rank called Ham Bitna who's too proud to ask anyone for help. She's going to get hurt.",
		choices = {
			{ label = "Partner her up with you", result = { charisma = 2, willpower = 1, log = "She learned fast once she stopped pretending she knew everything. She brings you coffee now." } },
			{ label = "Let her learn the hard way", result = { intelligence = 1, sanity = -1, log = "She learned. It took a broken arm. You wish you'd said something." } },
		},
	},
})
