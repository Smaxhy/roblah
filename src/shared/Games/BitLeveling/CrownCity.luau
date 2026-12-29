--[[
	A MONARCH OUTSIDE A FIGHT (BitLeveling, ORIGINAL GAME CONTENT): what the city says to them, the
	one thing only they can do for it (the DO tab, once a year: Activities_Crown), and the small
	lasting perk of their crown while they walk the streets (server/HunterLive/CrownStreet).

		CrownCity.byId[id] = { say = { lines }, act = { name, desc, log, result, icon }, perk }
		CrownCity.PERKS[kind] = { line, ... }
		CrownCity.anyone    what people say to any Monarch       CrownCity.upgraded    to an SS+ Hunter

	perks   mend    out of a fight, Health comes back to you and to everyone near you
	        road    every journey is free, and you are quick on your feet in the city
	        hands   people in the street hand you things: a little money, now and then
	Kept small on purpose: none of them does anything inside a fight or a Gate.
]]
local MP = "willpower" -- the Mana stat (MP)
local C: any = {}

C.PERKS = {
	mend = { line = "Out of a fight, Health comes back to you and to everyone near you.", share = 0.02, reach = 24 },
	road = { line = "Every journey is free, and you walk the city faster.", speed = 1.22 },
	hands = { line = "People in the street hand you a little money now and then.", every = 240, first = 45 },
}
C.anyone = {
	"Is that a real crown?", "Make way. That's a Monarch.", "My daughter has your poster.", "I'm shaking. Are you shaking?",
	"You're shorter on the news.", "Thank you for the last one.", "They say you can feel a Gate from here.", "Don't stare. Okay, stare a little.",
}
C.upgraded = { "I saw you on the news!", "S-rank and then some.", "You're the one from the trials.", "Careful with my shop, please.", "Good hunting out there." }
C.awake = { "Somebody just hit S-rank!", "Did you feel that?", "That's an S-rank. A real one.", "Get a photo!" }
C.gift = { "For you. It isn't much.", "On the house. Always.", "Take it. You saved my shop.", "My grandmother says you have to eat." }

local function one(say: { string }, perk: string, act: any): any
	return { say = say, perk = perk, act = act }
end
C.byId = {
	edges = one({ "My kitchen knives turned to look at you.", "Every blade in the shop is humming." }, "hands",
		{ name = "Sharpen the whole market", desc = "One pass of your hand, and every knife is new.", icon = "act.swords", result = { charisma = { 2, 4 }, strength = 1 }, log = "You walked through the market once, and every blade in it could split a hair." }),
	anvil = one({ "The street rang when you stepped on it.", "Can I knock on your arm? Just once?" }, "hands",
		{ name = "Hold up the old bridge", desc = "They fix it from below while you stand there.", icon = "act.hammer", result = { strength = { 2, 3 }, charisma = { 1, 3 } }, log = "You held the bridge on your shoulders for six hours, and the workers brought you lunch." }),
	wilds = one({ "All the dogs sat down at once.", "The pigeons are following you." }, "hands",
		{ name = "Find every lost pet", desc = "You call once, and they all come home.", icon = "act.paw", result = { charisma = { 3, 5 } }, log = "You called once from the plaza, and forty-one lost pets came running to their owners." }),
	codex = one({ "Is it true you can read the sky?", "My son did his homework because of you." }, "hands",
		{ name = "Teach from the sky", desc = "A whole school looks up and learns.", icon = "act.star", result = { intelligence = { 2, 4 }, charisma = { 1, 2 } }, log = "You wrote the lesson across the night in light, and the whole district read along." }),
	storm = one({ "Could you do something about Tuesday's rain?", "My hair is standing up. It's you, isn't it?" }, "road",
		{ name = "Move the storm away", desc = "The typhoon turns around because you asked.", icon = "act.wave", result = { [MP] = { 2, 3 }, charisma = { 1, 3 } }, log = "You stood on the sea wall and told the typhoon no, and it went somewhere else." }),
	furnace = one({ "It's warm next to you.", "We turned the heating off when you moved in." }, "hands",
		{ name = "Heat the old district", desc = "One cold night, nobody pays for heating.", icon = "act.campfire", result = { charisma = { 3, 5 } }, log = "On the coldest night of the year you warmed three hundred homes from one rooftop." }),
	veil = one({ "Were you there the whole time?", "I didn't see you come in. Nobody did." }, "road",
		{ name = "Empty a den in silence", desc = "The police find them all asleep.", icon = "act.moon", result = { agility = { 2, 3 }, money = { 4, 10 } }, log = "By morning the whole gang was asleep at the station door, and nobody had seen who left them." }),
	venoms = one({ "The rats left the day you moved in.", "Is it safe to shake your hand?" }, "road",
		{ name = "Mix a cure from poison", desc = "The hospital sends you what it can't treat.", icon = "act.flask", result = { intelligence = { 1, 3 }, vitality = { 2, 4 }, charisma = 1 }, log = "You turned the poison round into a cure, and a ward full of people went home." }),
	winter = one({ "It's snowing. It's August.", "Could you stand next to my ice cream cart?" }, "road",
		{ name = "Freeze the river for skating", desc = "In the middle of summer.", icon = "act.river", result = { charisma = { 3, 5 } }, log = "You froze the river in August, and the whole city came to skate on it." }),
	mountain = one({ "The ground feels safer with you on it.", "My wall is straight again. Was that you?" }, "mend",
		{ name = "Raise a sea wall", desc = "The flood season comes and nothing floods.", icon = "act.mountain", result = { strength = { 1, 3 }, charisma = { 2, 3 } }, log = "You pulled a wall of rock out of the sea bed, and the flood stopped at it." }),
	bastion = one({ "I sleep better on your street.", "Nothing bad happens within a block of you." }, "mend",
		{ name = "Shield the city overnight", desc = "Every siren stays quiet until morning.", icon = "act.shield", result = { vitality = { 2, 4 }, charisma = { 2, 3 } }, log = "For one night nothing got through, and the evacuation teams went home to sleep." }),
	tide = one({ "The fountain bowed. I swear it did.", "The sea was calm all week." }, "mend",
		{ name = "Fill the empty reservoir", desc = "The drought ends in an afternoon.", icon = "act.wave", result = { [MP] = { 1, 3 }, charisma = { 2, 3 } }, log = "You brought the water up out of the deep, and the taps ran again by evening." }),
	sky = one({ "You don't use stairs, do you?", "My kite went up when you walked by." }, "road",
		{ name = "Take a class flying", desc = "Thirty children, one gust of wind.", icon = "act.kite", result = { charisma = { 3, 4 }, agility = 1 }, log = "You took a whole class up over the rooftops, and not one of them wanted to come down." }),
	horizon = one({ "Can you see my house from here?", "They say you never miss. Never?" }, "road",
		{ name = "Watch the coast from here", desc = "One arrow for a boat nobody else can see.", icon = "act.bow", result = { agility = { 1, 3 }, luck = 1, charisma = { 1, 2 } }, log = "You saw the boat go under from forty kilometers away, and your line reached it in time." }),
	host = one({ "One of your knights helped me carry my shopping.", "Is that beast friendly?" }, "hands",
		{ name = "Lend the city your army", desc = "Your knights dig, carry and sweep all day.", icon = "act.flag", result = { charisma = { 2, 4 }, strength = 1 }, log = "Your host rebuilt a broken street in one day and asked for nothing." }),
	grave = one({ "My grandfather says hello. He says you're very polite.", "That thing behind you waved at me." }, "mend",
		{ name = "Tend the old cemetery", desc = "Forgotten stones, clean again by morning.", icon = "act.moon", result = { charisma = { 2, 4 }, intelligence = { 1, 2 } }, log = "You read out every name on the old hill, one by one, and by morning there were flowers on all of them." }),
	bloom = one({ "There are flowers where you walked.", "My bad knee stopped hurting." }, "mend",
		{ name = "Wake the burnt hills", desc = "A dead forest is green by evening.", icon = "act.tree", result = { vitality = { 3, 5 }, charisma = { 1, 3 } }, log = "You walked the burnt hills from end to end, and they were green behind you." }),
	dawn = one({ "It got brighter. Did it get brighter?", "I feel better just standing here." }, "mend",
		{ name = "Visit every hospital bed", desc = "You leave the light on in each room.", icon = "act.hospital", result = { charisma = { 2, 4 }, vitality = { 1, 3 } }, log = "You went from bed to bed all night, and in the morning half of them were empty." }),
	choir = one({ "I had that song in my head all day. Yours.", "Hum something. Please." }, "mend",
		{ name = "Sing the city to sleep", desc = "A song everyone hears, wherever they are.", icon = "act.music", result = { charisma = { 3, 5 }, [MP] = 1 }, log = "You sang one song from the tower, and for once the whole city slept through." }),
}
return C
