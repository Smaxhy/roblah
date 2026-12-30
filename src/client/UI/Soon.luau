--[[
	WHAT AN EMPTY LIST WILL HOLD (the owner: "dont have empty uis"). Where a window has nothing in it
	yet, it shows the things that go there as quiet cards, each with its picture and how you get it:
		Kit.empty(list, "one short line", order, way?, "sell")
	A card is { title, line, value?, and one of
		gear = "shortsword"          a thing's own picture (UI/ItemPreview)
		thing = { kind = "crystal" } ... or a material's
		icon = "act.gate"            a sign (UI/Emblem)
		scene = "cafe" }             a place: the whole list is then drawn as pictures (Kit.pictureCards)
	Every line says something true about the game: check it when a rule changes.
]]
local SWORD, BOW, STAFF = "shortsword", "plain_katana", "riverstone_odachi"
local CAPE, BELT = "wr_rookie_rain_cape", "wr_recruit_s_utility_belt"
local BLUE = Color3.fromRGB(143, 211, 255) -- art: a mana crystal's own blue
local CRYSTAL, CORE = { kind = "crystal", grade = 1 }, { kind = "core", grade = 2 }

local Soon: { [string]: { any } } = {
	-- the Auction House
	sell = {
		{ title = "Weapons", line = "Shops sell plain ones. Gates drop the rest.", gear = SWORD },
		{ title = "Things you wear", line = "Gates drop them. The Jeweler has a few.", gear = CAPE },
		{ title = "Mana crystals", line = "In every Gate you clear.", thing = CRYSTAL, tint = BLUE },
		{ title = "Monster cores", line = "The boss of a Gate carries one.", thing = CORE },
	},
	browse = {
		{ title = "Weapons", line = "From other Hunters, most with stars on them.", gear = BOW },
		{ title = "Things you wear", line = "Capes, belts, rings and more.", gear = BELT },
		{ title = "Mana crystals", line = "For the Forge.", thing = CRYSTAL, tint = BLUE },
		{ title = "Monster cores", line = "For the strongest weapons.", thing = CORE },
	},
	listings = {
		{ title = "Up for sale", line = "Up to 8 things at once.", icon = "act.shop" },
		{ title = "Sold", line = "The money finds you, even while you're away.", icon = "misc.check" },
	},
	bids = {
		{ title = "You lead", line = "The highest bid wins when time is up.", icon = "act.medal" },
		{ title = "Someone beat you", line = "Your money comes back at once.", icon = "misc.clock" },
	},
	trades = {
		{ title = "What you bought", line = "With what you paid for it.", icon = "act.shop" },
		{ title = "What you sold", line = "With what it brought you.", icon = "misc.check" },
	},
	-- news
	incidents = {
		{ title = "A Gate opens", line = "Where it was, and how strong.", icon = "act.gate" },
		{ title = "Who cleared it", line = "A guild, the Association, or you.", icon = "tab.crew" },
		{ title = "A Gate breaks", line = "When nobody comes in time.", icon = "misc.skull" },
	},
	record = {
		{ title = "Gates you lived through", line = "They count from the first one near you.", icon = "act.gate" },
		{ title = "Raids", line = "Every Gate you fight in.", icon = "misc.fight" },
		{ title = "People you saved", line = "Help when a Gate opens near you.", icon = "act.shield" },
	},
	live = {
		{ title = "Gates open now", line = "How strong, and how far to walk.", icon = "act.gate" },
		{ title = "Gates about to break", line = "They pay more. Bring friends.", icon = "misc.clock" },
	},
	ranks = {
		{ title = "The strongest Hunter", line = "By power, then by level.", icon = "tab.ranks" },
		{ title = "Their guilds", line = "A Hunter's guild stands beside the name.", icon = "act.flag" },
	},
	kept = {
		{ title = "Prizes", line = "What you won, and when.", icon = "act.medal" },
		{ title = "Messages", line = "From friends, your party and your guild.", icon = "tab.people" },
		{ title = "City news", line = "Gates, bosses and big days.", icon = "tab.city" },
	},
	bigGates = {
		{ title = "A-rank and S-rank Gates", line = "The Association sells some of them.", icon = "act.gate" },
		{ title = "Your bid", line = "Win, and only you may go in.", icon = "act.medal" },
	},
	alerts = {
		{ title = "A Gate near you", line = "Go, or let someone else take it.", icon = "act.gate" },
		{ title = "Your guild calls", line = "For a raid, or for a war.", icon = "act.flag" },
	},
	-- people
	team = {
		{ title = "Fight side by side", line = "Every friend makes a Gate easier.", scene = "gate_street" },
		{ title = "The leader calls the Gate", line = "Everyone says ready, then you go in.", scene = "hunter_plaza" },
		{ title = "Start new lives together", line = "Born in the same city, in the same year.", scene = "home" },
	},
	guild = {
		{ title = "Pay every year", line = "Even in a year without a big Gate.", scene = "hall" },
		{ title = "Bigger Gates", line = "Your guild bids for them, and calls you.", scene = "gate_street" },
		{ title = "A way up", line = "From trainee to the ones who lead.", scene = "hunter_training" },
	},
	hunt = {
		{ title = "Fight together", line = "Every Hunter in the city, at the same time.", scene = "hunter_plaza" },
		{ title = "Clear Gates fast", line = "Each one counts for the whole city.", scene = "gate_street" },
		{ title = "Everybody is paid", line = "The more you clear, the more you get.", scene = "market" },
	},
	online = {
		{ title = "Go to them", line = "One press and you stand beside them.", scene = "street" },
		{ title = "Clear a Gate together", line = "Friends make every fight easier.", scene = "gate_street" },
	},
	party = {
		{ title = "Family", line = "People who love you say yes more easily.", icon = "act.house" },
		{ title = "Friends", line = "Spend time together: a yes gets likelier.", icon = "tab.people" },
		{ title = "Hunters you meet", line = "They take a share of what you win.", icon = "misc.fight" },
	},
	people = {
		{ title = "Family", line = "From your first day.", icon = "act.house" },
		{ title = "Friends", line = "From school, work and the city.", icon = "tab.people" },
	},
	visit = {
		{ title = "Talk", line = "It brings you closer.", icon = "tab.people" },
		{ title = "Eat together", line = "Good for both of you.", icon = "act.coffee" },
	},
	linked = {
		{ title = "Live side by side", line = "Your friend is part of your life, and you of theirs.", scene = "cafe" },
		{ title = "Grow up together", line = "See how old they are and what they do.", scene = "park" },
	},
	-- your life
	goals = {
		{ title = "Your license", line = "At 12, after Rank Day.", icon = "tab.ranks" },
		{ title = "A first Gate", line = "Walk the city with your license.", icon = "act.gate" },
		{ title = "A job, a home, a family", line = "They come as you grow up.", icon = "act.house" },
	},
	story = {
		{ title = "Chapter one", line = "When you are old enough to choose.", icon = "tab.story" },
		{ title = "What you choose", line = "It comes back later in the story.", icon = "tab.goals" },
	},
	side = {
		{ title = "Friends", line = "Someone you know needs a hand.", icon = "tab.people" },
		{ title = "Gates", line = "A thing to find, a boss to beat.", icon = "act.gate" },
		{ title = "Your guild and the Forge", line = "Work for people who pay well.", icon = "act.flag" },
	},
	page = {
		{ title = "Home and family", line = "Who you live with, and where.", icon = "act.house" },
		{ title = "School and work", line = "What you learn, and what you earn.", icon = "tab.work" },
		{ title = "Hunter", line = "From 12: your rank, your class, your Gates.", icon = "tab.ranks" },
	},
	records = {
		{ title = "Every life you finish", line = "How old you got, and what you did.", icon = "tab.story" },
	},
	houses = {
		{ title = "Your family's house", line = "Each surname has one. Every life builds it up.", scene = "home" },
	},
	lives = {
		{ title = "The longest life", line = "Live one to the end, and it can be yours.", icon = "act.medal" },
		{ title = "The richest family", line = "Money, homes and what you hand down.", icon = "act.house" },
	},
	shop = {
		{ title = "Weapons", line = "One for each class, better every few years.", gear = SWORD },
		{ title = "Armor", line = "So a blow takes less.", gear = CAPE },
	},
	-- a Hunter's own
	moves = {
		{ title = "Your class's moves", line = "From Rank Day, the day you awaken.", icon = "misc.fight" },
		{ title = "Your weapon's skills", line = "Hold it in a fight, and it teaches you.", gear = STAFF },
		{ title = "One big move", line = "It takes a lot of MP. It is worth it.", icon = "act.star" },
	},
	build = {
		{ title = "Strength", line = "Harder blows.", icon = "misc.fight" },
		{ title = "Agility", line = "Faster feet and hands.", icon = "act.run" },
		{ title = "Intelligence", line = "Stronger spells, more MP.", icon = "act.book" },
		{ title = "Vitality", line = "More Health.", icon = "act.heal" },
	},
	forge = {
		{ title = "Stars", line = "Up to five. Each one makes it hit harder.", icon = "act.star" },
		{ title = "Enchants", line = "Every star opens a place for one more.", thing = CRYSTAL, tint = BLUE },
		{ title = "Crafting", line = "Crystals and scrolls, from what Gates drop.", thing = CORE },
	},
	skills = {
		{ title = "Skills of its own", line = "Every kind of weapon has different ones.", gear = SWORD },
		{ title = "More as you use it", line = "At weapon level 4, 8 and 14.", gear = BOW },
		{ title = "On your skill bar", line = "Put them there from Skills.", icon = "misc.fight" },
	},
	quests = {
		{ title = "They count by themselves", line = "Live your life. The bars fill up.", icon = "misc.check" },
		{ title = "Each one pays", line = "Money, stats, titles, sometimes gear.", icon = "act.medal" },
		{ title = "Side quests", line = "People, Gates and guilds give you those.", icon = "tab.people" },
	},
	bounties = {
		{ title = "Three a day", line = "Each pays the moment it is done.", icon = "act.medal" },
	},
}

return Soon
