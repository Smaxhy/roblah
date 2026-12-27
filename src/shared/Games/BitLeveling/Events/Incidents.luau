--[[
	GATE INCIDENT CARDS (ORIGINAL GAME CONTENT, built on canon rules).

	These cards are never drawn at random (weight 0). Engine/HunterWorld.luau queues one when
	the world's own simulation puts this life somewhere a Gate is: a Gate opening in its
	street, a raid it's called to, a Dungeon Break around it, a Gate that turns red behind
	the raid, a dungeon with a second dungeon inside. Its words come from the incident
	({gRank}, {gPlace}, {gMonster}, {gScene}... see pack.hunterWorld.lines in Spec.luau), so
	the same card reads differently every time.

	HOW A HUNTER GETS INTO A GATE (canon's own way of it). Nobody strolls into a Gate: the
	Association measures it and sells the LICENCE to raid it; a guild that buys one sends its
	strike team; Gates nobody bought are put on the Association's own ROSTER, for whoever signs;
	and when a Gate breaks, the Association sends an EMERGENCY CALL to every Hunter in range. So
	a raid card comes in three kinds, by who the Hunter is (pack.hunterWorld.affiliation):
	hw_raid_<L> the roster, hw_raid_<L>_guild a guild member's, hw_raid_<L>_own a guild master's,
	who pays for the licence. And a fight is never a way of fighting picked off a list: you GO
	IN (`go = true`), and the raid plays out in stages (Engine/Battle's raid mode: the Gate's
	halls, `halls`, then the boss room, `battle`), pausing for you to push on or pull out.

	One card per situation per Gate rank (E to S): the fight on it is as strong as the rank,
	whoever you are. An E-rank Hunter can be standing in front of an A-rank break; the odds
	preview will say so, and so will the card. Choices that need a Hunter licence say so.
	`hw` on a choice tells the incident what the player did (Engine/HunterWorld.afterChoice).

	(v0.19) YOUR PARTY: a clash with `party = { rank, kind }` is fought with the party members
	who are there (Engine/Party.luau): all of them in a raid, a Red Gate or a Double Dungeon,
	whoever was nearby for a Gate in the street or a break. They add to the clash by their rank
	and class (in the odds before you choose), a Tanker and a Healer take some of a loss, they
	take their share of the pay, and they can be hurt or worse, more often in a Gate above their
	rank, a Red Gate or a Double Dungeon. The rank is what's really inside (a Red Gate's true
	rank). And the people you were in it with (the Hunters on the raid team, the stranger you
	pulled clear, the porter from the collection crew) may stay in your life: `meet`.
]]

local HW = require(script.Parent.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("HunterWorld"))
-- money in words (Engine/Money): "1.25 billion won" past a thousand million
local Money = require(script.Parent.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Money"))
local function cash(n: any): string
	return Money.say(tonumber(n) or 0)
end

local RANKS = HW.RANKS
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

-- what a Gate of each rank pays (million won) and what it does to a body that loses to it
local PAY = { { 1, 3 }, { 3, 9 }, { 10, 30 }, { 40, 120 }, { 200, 600 }, { 2000, 8000 } }
local HURT = { { -14, -6 }, { -26, -11 }, { -44, -20 }, { -75, -34 }, { -130, -60 }, { -240, -110 } }
local FAME = { 1, 2, 4, 7, 12, 25 }
-- the boss rooms (Bosses.luau): a raid's boss by the Gate's rank, a Red Gate's by its real rank
-- the boss rooms, by rank: a raid meets one of its rank's bosses; a Red Gate's throne one of the
-- rank above the reading (Bosses.luau; each list is picked from when the room opens)
local RAID_BOSS = {
	{ "goblin_chief", "kobold_tunnel_boss" },
	{ "brood_mother", "bone_captain" },
	{ "orc_warlord", "elf_huntmaster" },
	{ "frost_bear", "forge_lord" },
	{ "golem_lord", "ice_elf_warchief", "hive_matron", "stormwing_lord" },
	{ "dragonkin_tyrant", "frost_jarl", "lich_archivist", "demon_noble", "last_furnace", "labyrinth_lord" },
}
local RED_BOSS = {
	{ "bat_matriarch" },
	{ "hob_captain" },
	{ "naga_matriarch" },
	{ "wraith_lord" },
	{ "wyvern_queen", "dark_matriarch" },
	{ "hollow_king" },
}

local function share(range, f: number)
	return { math.max(1, math.floor(range[1] * f)), math.max(1, math.floor(range[2] * f)) }
end
local function hurt(r: number, f: number)
	local h = HURT[r]
	return { math.floor(h[1] * f), math.floor(h[2] * f) }
end
-- a monster of the Gate's rank (fixed: the card doesn't grow with your age, the rank does)
local function monster(r: number, f: number?, extra: any?)
	local foe = HW.foe(r)
	local c = {
		stat = "strength",
		foe = "{gMonster}",
		enemy = "gate_" .. string.lower(RANKS[r]),
		coins = foe.coins,
		base = math.max(1, math.floor(foe.base * (f or 1) + 0.5)),
		coinPower = foe.coinPower,
		fight = true,
		fixed = true,
	}
	for k, v in extra or {} do
		c[k] = v
	end
	return c
end
-- a check against the situation (running, hiding, keeping a crowd moving)
local function check(stat: string, r: number, base: number, foe: string)
	return { stat = stat, foe = foe, coins = 1 + math.floor(r / 3), base = base, coinPower = 2 + math.floor(r / 2), fixed = true }
end

-- (v0.19) your party is in this one with you (Engine/Party): the Gate's rank, and what kind
-- of place it is (how much it helps, how much it risks them)
local function party(clash: any, r: number, kind: string)
	clash.party = { rank = math.clamp(r, 1, 6), kind = kind }
	return clash
end
-- (v0.19) the higher of two ranks, the lower of two, for the people you meet in there
local function lo(r: number): number
	return math.max(1, r - 1)
end
local function hi(r: number): number
	return math.min(6, r + 1)
end

-- what the Association asks for a Gate's licence (million won; pack.hunterWorld.licence)
local FEE = { 1, 2, 8, 30, 150, 1800 }
-- a guild master's haul: every crystal is the guild's, less the licence
local function haul(range, fee: number)
	return { math.floor(range[1] * 2.8) - fee, math.floor(range[2] * 2.8) - fee }
end

local cards = {}
local function add(e)
	e.weight = 0
	e.when = { flags = { "hw_on_" .. e.id } }
	table.insert(cards, e)
end

for r = 1, 6 do
	local L = RANKS[r]
	local lower = string.lower(L)
	local pay = PAY[r]

	-- ── a Gate opens where you are ───────────────────────────────────────
	local cityGetClear = {
		label = "Get clear of the cordon",
		hint = "Do what the officers say. Nobody's a hero for walking.",
		hw = "evacuated",
		result = { sanity = -1 - math.floor(r / 2), log = { "You walked out past the tape with everyone else and didn't look back until you were three streets away.", "You left with the crowd. A man beside you was carrying a fish tank. Nobody asked him about it, and nobody asked you anything either.", "You went home by the long way. The kettle had boiled before you noticed your hands.", "You were on the first bus out. It was very quiet on that bus.", "You walked, then you walked faster. At the corner you looked back. Someone was going the other way." } },
	}
	-- (with a licence in your pocket it's a no, and what it's likely to mean is said first: {gSkip})
	local cityWalkOn = table.clone(cityGetClear)
	cityWalkOn.hint = "{gSkip}"
	local cityCrowd = {
		label = "Keep the crowd moving",
		hint = "Somebody has to stop the crush at the crossing.",
		hw = "helped",
		clash = party(check("charisma", r, 2 + r, "A panicking crowd"), r, "city"),
		win = { charisma = 2, sanity = 2, meet = { role = "someone you got through the crush at the {gRank} Gate in {gCity}", chance = 0.3, bond = { 26, 40 } }, log = { "You got an old man, two kids and a stroller through the crush. A patrol officer nodded at you on the way past.", "'This way,' you said, forty or fifty times. By the end your voice had gone, and they were following your hands.", "Someone fell. You stood over them like a gatepost until there was a gap, and then you got them up.", "You found out that if you say 'one at a time, please' in the right voice, four hundred people will do it." } },
		lose = { vitality = { -12, -4 }, sanity = -3, log = "The crowd surged. You went down on the curb and someone stepped on your hand.", cause = "Crushed in a crowd fleeing a Gate" },
	}
	local cityCards = {
		{ suffix = "", choices = {
			cityGetClear,
			cityCrowd,
			{
				label = "Film it",
				hint = if r >= 4 then "This close to a Gate this strong, the mana itself is a weight on your chest." else "Everyone else is.",
				hw = "filmed",
				clash = check("willpower", r, r * 2, "The pressure off the Gate"),
				win = { charisma = 1, money = { 0, 1 }, log = { "The clip got passed around for a week. You can see your own hand shaking in it.", "You filmed your thumb for four minutes. The sound is good, though.", "In the background of your clip a man is calmly eating a sandwich. He's famous now.", "You watched it back that night with the sound off. You hadn't noticed the little girl. She's all right. You checked, frame by frame." } },
				lose = { vitality = hurt(r, 0.18), sanity = -4, log = "The air went heavy. You woke up on the pavement with a paramedic shining a light in your eyes.", cause = "Collapsed beside a Gate" },
			},
			{
				label = "Call it in to the Association hotline",
				hint = "Location, size, colour. They'll want a reading.",
				hw = "reported",
				result = { intelligence = 1, log = { "You gave the operator the street, the size and the colour. A measurement team was there in minutes.", "'Is it humming?' asked the operator. You held the phone out. 'Ah,' she said. 'Walk away now, please.'", "You were the forty-first person to ring. They thanked you anyway. They send you a calendar every year.", "You read out the street name and the operator went quiet. 'That's mine,' she said. 'What number are you near?'" } },
			},
		} },
		{ suffix = "_h", choices = {
			{
				label = "Show your licence and hold the cordon",
				hint = "Keep people back until {gAssoc} arrives.",
				hw = "held",
				clash = party(check("willpower", r, 1 + r, "Holding a cordon"), r, "city"),
				win = { charisma = 2, money = share(pay, 0.1), meet = { role = "a measurement technician from the {gRank} Gate in {gCity}", rank = 0, work = "Gate measurement technician", chance = 0.3, bond = { 24, 36 }, age = { 23, 50 } }, log = { "You held the line at the tape until the Association's van pulled up. They thanked you and took your licence number.", "A woman tried to duck under the tape for her shopping. You went and got it for her. That was the bravest thing anyone did all day.", "Two hours, one roll of tape, and a small boy who asked you nineteen questions about Gates. You knew eleven of the answers.", "Nobody got past you. A TV crew tried twice. A pigeon managed it.", "You stood there till your feet went numb, and nothing happened, and that was the whole point of you standing there." } },
				lose = { sanity = -3, log = "People pushed past you to get a look. The Association team arrived to a mess, and said so." },
			},
			{
				label = "Go in before the Association arrives",
				hint = "Entering a Gate you don't hold the rights to is against the law. Whatever's inside is {gRank}.",
				hw = "entered",
				go = true,
				battle = "halls_" .. lower,
				stageName = "{gMonster}",
				clash = monster(r, 1.1, { party = { rank = r, kind = "city" } }),
				fled = { sanity = -3, log = "You backed out the way you came, before anyone with a clipboard saw you." },
				win = { strength = 2, money = share(pay, 0.6), sanity = -2, loot = { rank = r, chance = 0.4 }, log = "You came out with a pack of mana crystals and an Association officer waiting with a citation. The fine took a third of it." },
				lose = { vitality = hurt(r, 0.8), sanity = -6, log = "You got three rooms in before you knew you'd made a mistake. The measurement team found you at the entrance.", cause = "Killed alone inside an unregistered Gate" },
			},
			cityCrowd,
			cityWalkOn,
		} },
	}
	for _, v in cityCards do
		add({
			id = "hw_city_" .. L .. v.suffix,
			title = "{gARank} Gate in {gCity}",
			-- ({gStake}: who lives there, how long it holds, and who of yours is near it: Fallout.luau)
			text = "{gScene} {gWarn} {gStake}",
			art = "gate_street",
			tags = if r >= 4 then { "danger", "gate" } else { "gate" },
			choices = v.choices,
		})
	end

	-- ── the monsters are out ─────────────────────────────────────────────
	local breakRun = {
		label = "Run",
		hint = "Away from the noise. Don't stop.",
		hw = "fled",
		clash = party(check("agility", r, 1 + r * 2, "{gMonster} in the street"), r, "break"),
		win = { sanity = -2 - r, log = "You ran until your lungs gave out, and then you walked. You were alive when the all-clear came." },
		lose = { vitality = hurt(r, 0.6), sanity = -6, log = "Something caught up with you at the corner.", cause = "Killed in a Dungeon Break" },
	}
	local breakCards = {
		{ suffix = "", choices = {
			breakRun,
			{
				label = "Get inside and keep quiet",
				hint = "A locked door, a basement, a stairwell. Wait it out.",
				hw = "sheltered",
				clash = party(check("luck", r, 1 + r, "{gMonster} searching the block"), r, "break"),
				win = { sanity = -3 - r, meet = { role = "someone you sat out the {gPlace} break with, in the dark", chance = 0.3, bond = { 26, 38 } }, log = "You sat in the dark with strangers and listened to it go past the door. Twice." },
				lose = { vitality = hurt(r, 0.32), sanity = -8, log = "The door didn't hold. You got out through a back window, hurt.", cause = "Found by monsters in a Dungeon Break" },
			},
			{
				label = "Pull a stranger out with you",
				hint = "A kid has frozen in the middle of the road.",
				hw = "helped",
				clash = party(check("agility", r, 1 + r * 2, "{gMonster} closing in"), r, "break"),
				win = { charisma = 3, willpower = 2, sanity = 1, meet = { role = "the parent of the child you pulled out of the {gPlace} break", rank = 0, chance = 0.7, bond = { 42, 56 }, age = { 28, 46 }, traits = { "kind" } }, log = "You grabbed the kid and didn't let go until you found their mother at the evacuation point." },
				lose = { vitality = hurt(r, 0.7), sanity = -6, log = "You got the kid clear. You didn't get yourself clear.", cause = "Killed saving a child in a Dungeon Break" },
			},
		} },
		{ suffix = "_h", choices = {
			{
				label = "Answer the call: go in",
				hint = "{gAssoc}'s emergency call went to every Hunter in range. These are {gTrueRank} monsters, and they're already out.",
				hw = "fought",
				go = true,
				battle = "break_" .. lower,
				stageName = "{gMonster}",
				fled = { sanity = -5, log = "You pulled back behind the cordon. Somebody else finished it." },
				clash = monster(r, 1, { party = { rank = r, kind = "break" } }),
				win = { strength = 2 + math.floor(r / 2), money = share(pay, 0.5), sanity = -2, loot = { rank = r, chance = 0.3 }, meet = { role = "a Hunter who fought beside you when {gPlace} broke", hunter = true, rank = { lo(r), hi(r) }, chance = 0.35, bond = { 26, 40 }, age = { 19, 46 } }, log = "You put down what was in your street. The Association's response team arrived to find you sitting on a bus bench, shaking." },
				lose = { vitality = hurt(r, 1), sanity = -8, log = "There were more of them than you.", cause = "Killed fighting a Dungeon Break" },
			},
			{
				label = "Hold the line while people get out",
				hint = "Don't win. Just don't move.",
				hw = "held",
				clash = monster(r, 0.85, { stat = "vitality", party = { rank = r, kind = "break" } }),
				win = { vitality = { 1, 3 }, willpower = 3, charisma = 2, money = share(pay, 0.3), meet = { role = "a shop owner from the corner you held during the {gPlace} break", rank = 0, chance = 0.4, bond = { 36, 50 }, age = { 30, 64 }, work = "Runs a shop on the corner you held" }, log = "You held a street corner for eleven minutes. Every one of the people behind you got out." },
				lose = { vitality = hurt(r, 1.05), sanity = -6, log = "The line broke. You were where it broke.", cause = "Killed holding the line in a Dungeon Break" },
			},
			{
				label = "Guide the evacuation",
				hint = "You know how monsters move; the officers don't.",
				hw = "helped",
				clash = party(check("intelligence", r, 1 + r * 2, "A street in panic"), r, "break"),
				win = { intelligence = 2, charisma = 2, money = share(pay, 0.15), meet = { role = "the police captain from the evacuation at {gPlace}", rank = 0, chance = 0.3, bond = { 26, 40 }, age = { 36, 56 }, work = "Police captain" }, log = "You read where they were going and sent the crowd the other way. The police captain asked your name." },
				lose = { vitality = hurt(r, 0.5), sanity = -4, log = "You sent them the wrong way. You'll think about it for a long time.", cause = "Killed guiding an evacuation" },
			},
			breakRun,
		} },
	}
	for _, v in breakCards do
		add({
			id = "hw_break_" .. L .. v.suffix,
			title = if v.suffix == "_h" then "Emergency Call: Dungeon Break at {gPlace}" else "Dungeon Break: {gPlace}",
			text = "{gScene} {gWarn} {gStake}",
			art = "gate_street",
			tags = { "danger", "gate" },
			choices = v.choices,
		})
	end

	-- ── a raid ───────────────────────────────────────────────────────────
	-- the strike team's way in: the Gate's halls, then the boss room (friends on the server
	-- can join the fight)
	local function strike(label: string, hint: string, extra: any): any
		local c: any = {
			label = label,
			hint = hint,
			hw = "raided",
			go = true,
			halls = "halls_" .. lower,
			battle = RAID_BOSS[r],
			stageName = "{gMonster}",
			clash = monster(r, 0.95, { boss = true, party = { rank = r, kind = "raid" } }),
		}
		for k, v in extra do
			c[k] = v
		end
		return c
	end
	local rear = {
		label = "Go in with the collection team",
		hint = "Carry, mine crystals, watch the flanks behind the strikers. Safer, and it pays less.",
		hw = "raided",
		clash = party(check("intelligence", r, r * 2, "The dungeon's stragglers"), r, "raid"),
		win = { intelligence = 1, money = share(pay, 0.35), loot = { rank = r, chance = 0.15 }, meet = { role = "a porter from the collection team at {gPlace}", rank = 1, chance = 0.35, bond = { 26, 38 }, age = { 18, 40 }, work = "Porter" }, log = { "You mined the boss room's crystals while the strikers rested. Honest work, and nobody bled for it.", "You carried crates for six hours. On the way out one of the strikers held a door for you, which they don't usually.", "The crystals sing a bit when you cut them. Nobody tells you that. You hummed along, and so did the man next to you.", "You came out behind everyone else with a full crate, a blister, and a very good story about the healer." } },
		lose = { vitality = hurt(r, 0.35), sanity = -3, log = "A straggler came out of a side tunnel at the collection team. You took the worst of it.", cause = "Killed on a collection team" },
	}
	local fee = FEE[r]
	local raidCards = {
		-- the Association's roster: a Gate nobody bought, and whoever signed up this morning
		{ suffix = "", title = "Association Raid: {gRank} Gate at {gPlace}", choices = {
			strike("Sign the roster and go in", "A party of strangers assembled this morning. The halls first, then the boss room. A flat share of the crystals.", {
				win = { strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 1.1), sanity = 1, charisma = 1 + math.floor(FAME[r] / 6), loot = { rank = r, chance = 0.85, shinyBoost = 1.5 }, meet = { role = "a Hunter from the boss room at {gPlace}", hunter = true, rank = { r, hi(r) }, chance = 0.3, bond = { 28, 42 }, age = { 21, 48 } }, log = "You took the boss. The Gate shivered when it died, and an hour later it folded shut behind the collection team. Your name went on the report first." },
				lose = { vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The rest of the team finished it while a healer kept you breathing.", cause = "Killed by a Gate's boss" },
				fled = { sanity = -4, log = "You backed out of the boss room. The team finished it without you, and the share reflected it." },
			}),
			rear,
			{ label = "Leave your name off the roster", hint = "{gSkip}", hw = "declined", result = { sanity = 1, log = { "You didn't sign. The clerk turned the list round to the next in the queue.", "You read the list twice, and put the pen back. It was on a string anyway.", "You had dinner instead. It was a good dinner. You left the news on.", "You said no. The clerk said, 'Fair enough,' and seemed to mean it." } } },
		} },
		-- your guild bought the licence
		{ suffix = "_guild", title = "Guild Raid: {gRank} Gate at {gPlace}", choices = {
			strike("Go in with the strike team", "Your guild bought the licence. The halls first, then the boss room. Your share is by contribution, and so is the best of the drop.", {
				win = { strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 1.5), sanity = 1, charisma = 1 + math.floor(FAME[r] / 6), loot = { rank = r, chance = 0.85, shinyBoost = 1.5 }, meet = { role = "a Hunter from the boss room at {gPlace}", hunter = true, rank = { r, hi(r) }, chance = 0.3, bond = { 28, 42 }, age = { 21, 48 } }, log = "You took the boss. The Gate shivered when it died, and an hour later it folded shut behind the collection team. Your name went on the report first." },
				lose = { vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The rest of the team finished it while a healer kept you breathing.", cause = "Killed by a Gate's boss" },
				fled = { sanity = -4, log = "You backed out of the boss room. The team finished it without you, and the share reflected it." },
			}),
			rear,
			{ label = "Ask to sit this one out", hint = "{gSkip}", hw = "declined", result = { sanity = 1, charisma = -1, log = { "You asked off the list. The guild master said fine in the voice that means it has been noted.", "You said you had a thing. Everybody knew there wasn't a thing.", "'Fair enough,' said the guild master, and crossed you off, and ran a finger down the list for somebody else.", "You asked around for somebody to swap with. 'I'll see who's free,' said the healer, and went to look." } } },
		} },
		-- your own guild: the licence is yours to buy
		{ suffix = "_own", title = "Gate Licence: {gRank} Gate at {gPlace}", choices = {
			strike("Buy the licence and lead the raid", string.format("The licence is %s, paid to {gAssoc} whether you clear it or not. Every crystal that comes out is the guild's.", cash(fee)), {
				win = { strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = haul(pay, fee), sanity = 1, charisma = 1 + math.floor(FAME[r] / 6), loot = { rank = r, chance = 0.85, shinyBoost = 1.5 }, meet = { role = "a Hunter from the boss room at {gPlace}", hunter = true, rank = { r, hi(r) }, chance = 0.3, bond = { 28, 42 }, age = { 21, 48 } }, log = "You took the boss. The Gate shivered when it died, and an hour later it folded shut behind the collection team. Your name went on the report first." },
				lose = { money = -fee, vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The rest of the team finished it while a healer kept you breathing.", cause = "Killed by a Gate's boss" },
				fled = { money = -fee, sanity = -5, log = "You called the retreat. The licence fee is gone, the Gate goes back on the Association's list, and your people are alive." },
			}),
			{
				label = "Buy it; send the strike team without you",
				hint = string.format("The licence is %s. You run it from the Gate's mouth, on a radio that stops working ten metres in.", cash(fee)),
				hw = "raided",
				clash = party(check("charisma", r, r * 2, "A raid you can't see"), r, "raid"),
				win = { charisma = 2, money = { math.floor(pay[1] * 1.6) - fee, math.floor(pay[2] * 1.6) - fee }, log = { "They came out in four hours with the crates full and nobody carried. You signed the collection receipt with a hand that had finally stopped shaking.", "You waited by the phone and tidied the same shelf three times. They came back loud, and hungry, and all of them." } },
				lose = { money = -fee, sanity = -6, charisma = -1, log = "They came out early, carrying two of their own, with nothing. The licence was wasted, and you were the one who had sent them." },
			},
			{ label = "Let another guild have it", hint = "{gSkip}", hw = "declined", result = { sanity = 1, log = { "You left it for the auction. Ironvale sent a card to say thank you. It had glitter in it.", "You went home early instead, and nobody knew what to do with you.", "You did the sums again in bed. It still didn't add up. You did them once more.", "Your team had the evening off. One of them learned to juggle.", "You read the printout again over a very good soup, and then you stood the bowl on it.", "You slept badly. Then you slept very well.", "You passed. The desk said it would try the bigger guilds.", "You let it go. The driver had the van running already. He turned it off again, quite slowly.", "You put the printout in the bin. Your vice-master took it out again, and sighed, and put it back.", "Not this one. You kept the money, and slept." } } },
		} },
	}
	for _, v in raidCards do
		add({
			id = "hw_raid_" .. L .. v.suffix,
			title = v.title,
			-- ({gInside}: the kind of place the Gate opens onto, and a line about it: DungeonTypes)
			text = "{gScene} {gWarn} {gInside} {gStake}",
			art = "gate_cave",
			tags = if r >= 3 then { "danger", "gate" } else { "gate" },
			choices = v.choices,
		})
	end

	-- ── the Gate turned red ──────────────────────────────────────────────
	add({
		id = "hw_red_" .. L,
		title = "Red Gate",
		text = "{gScene} The way out stays shut until the boss is dead. The reading said {gRank}. It was wrong. {gInside}",
		art = "red_gate",
		tags = { "danger", "gate", "strange" },
		choices = {
			{
				label = "Push for the boss",
				hint = "The Gate has sealed: the only way out is through its boss, with whoever's left. This is {gTrueRank} now.",
				hw = "fought",
				go = true,
				halls = "halls_" .. string.lower(RANKS[math.min(6, r + 1)]),
				stageName = "{gMonster}",
				battle = RED_BOSS[math.min(6, r + 1)],
				clash = monster(math.min(6, r + 1), 0.8, { boss = true, party = { rank = math.min(6, r + 1), kind = "red" } }),
				fled = { sanity = -10, log = "You fell back from the throne room. Someone else ended it, days later by the Gate's clock. You were alive to see the sky go blue." },
				win = { strength = 3, willpower = 3, money = share(PAY[math.min(6, r + 1)], 1.2), sanity = -6, loot = { rank = math.min(6, r + 1), chance = 1, minStars = 2, shinyBoost = 2 }, meet = { role = "someone who came out of the Red Gate with you", hunter = true, rank = { r, hi(r) }, chance = 0.6, bond = { 42, 58 }, age = { 19, 50 } }, log = "You were there when the boss fell. The red went out of the sky, the Gate opened, and you walked out into an afternoon that hadn't noticed you were gone." },
				lose = { vitality = hurt(math.min(6, r + 1), 1), sanity = -10, log = "You didn't reach the boss.", cause = "Lost inside a Red Gate" },
			},
			{
				label = "Hold a shelter and keep the group alive",
				hint = "Ration, keep watch, keep people sane. Wait for the strikers.",
				hw = "held",
				clash = party(check("willpower", math.min(6, r + 1), 3 + r * 3, "The cold and the dark"), r + 1, "red"),
				win = { willpower = 4, charisma = 2, sanity = -4, money = share(pay, 0.5), meet = { role = "one of the nine you kept alive inside the Red Gate", hunter = true, rank = { 1, r }, chance = 0.7, bond = { 50, 64 }, age = { 18, 40 } }, log = "You kept a fire going and nine people talking. When the Gate opened, all nine walked out." },
				lose = { vitality = hurt(r, 0.8), sanity = -12, log = "The things outside the shelter found a way in.", cause = "Lost inside a Red Gate" },
			},
			{
				label = "Search for another way out",
				hint = "There isn't one. Everyone knows there isn't one.",
				hw = "fled",
				clash = party(check("luck", math.min(6, r + 1), 6 + r * 4, "A Red Gate's walls"), r + 1, "red"),
				win = { luck = 2, sanity = -6, log = "There was no other way out. But the search kept you away from where the worst of it happened." },
				lose = { vitality = hurt(r, 0.9), sanity = -10, log = "You wandered too far from the others.", cause = "Lost inside a Red Gate" },
			},
		},
	})

	-- ── a dungeon inside the dungeon ─────────────────────────────────────
	add({
		id = "hw_double_" .. L,
		title = "Double Dungeon",
		text = "{gScene} The reading was {gRank}. Whatever is through that second entrance is not. {gInside}",
		art = "gate_cave",
		tags = { "danger", "gate", "strange" },
		choices = {
			{
				label = "Go through",
				hint = "The others are going. What's inside reads like {gTrueRank}, and the door will close behind you.",
				hw = "entered",
				-- (walked into: a sealed second dungeon, its halls a rank above the first, its keeper two)
				go = true,
				halls = "halls_" .. string.lower(RANKS[math.min(6, r + 2)]),
				stageName = "{gMonster}",
				battle = RED_BOSS[math.min(6, r + 3)],
				fled = { sanity = -10, log = "You found the seam in the wall and pulled the others through it. Behind you, the second dungeon closed like a mouth." },
				clash = monster(math.min(6, r + 3), 0.7, { party = { rank = math.min(6, r + 3), kind = "double" } }),
				win = { strength = 3, willpower = 4, intelligence = 2, luck = 2, money = share(PAY[math.min(6, r + 2)], 1), sanity = -12, loot = { rank = math.min(6, r + 2), chance = 1, minStars = 2, shinyBoost = 6 }, meet = { role = "the only other one who came back out of the Double Dungeon", hunter = true, rank = { r, hi(r) }, chance = 0.5, bond = { 46, 60 }, age = { 20, 50 } }, log = "You came out. Most of them didn't. You don't talk about the room at the end, even to the Association's investigators." },
				lose = { vitality = hurt(math.min(6, r + 3), 1), sanity = -14, log = "Nobody who went through that door with you came back to say what happened.", cause = "Killed in a Double Dungeon" },
			},
			{
				label = "Study it before anyone moves",
				hint = "There's a pattern to the room. If you can find it before someone triggers it...",
				hw = "helped",
				clash = party(check("intelligence", math.min(6, r + 2), 4 + r * 3, "A room built to kill"), r + 2, "double"),
				win = { intelligence = 4, willpower = 2, sanity = -6, meet = { role = "a Hunter who made it back to the first dungeon because you shouted", hunter = true, rank = { lo(r), r }, chance = 0.5, bond = { 40, 54 }, age = { 19, 48 } }, log = "You saw it a second before anyone else did and shouted. Half the party made it back to the first dungeon because of you." },
				lose = { vitality = hurt(math.min(6, r + 2), 0.8), sanity = -12, log = "You were still working it out when it started.", cause = "Killed in a Double Dungeon" },
			},
			{
				label = "Turn back the way you came",
				hint = "Leave now, while the way back is still open.",
				hw = "declined",
				result = { sanity = -8, willpower = 1, log = "You turned around. Behind you, the door closed on everyone who'd gone in. You were questioned for three days." },
			},
		},
	})
end

return cards
