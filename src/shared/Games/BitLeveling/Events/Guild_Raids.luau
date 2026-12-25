--[[
	THE GUILD ROUTES' RAID CARDS (ORIGINAL GAME CONTENT, on canon's rules of raid rights).

	Never drawn at random (weight 0). Guilds.act (Games/BitLeveling/Guilds.luau) puts one up
	when a Hunter acts on a Hunter-app alert they have access to by one of the routes the
	Association's own raid cards (Events/Incidents.luau) don't cover:
		hw_raid_<L>_lic        YOUR LICENCE: you won it at auction. The fee is paid; every
		                       crystal is yours, and so is the risk.
		hw_raid_<L>_contract   A GUILD CONTRACT: a guild that holds the licence hires you for
		                       a fee to go in, and a share.
		hw_raid_<L>_paid       ANOTHER GUILD'S GATE: go in for its fee, taken only on a clear;
		                       the rest is yours. Its people stay outside.
		hw_raid_<L>_crew       A CREWMATE'S LICENCE: they asked you in on their permit.
	The words come from the incident ({gRank}, {gPlace}, {gOwner}...: Engine/HunterWorld's
	tokens, with the route's own opening from Guilds.SCENES). GO IN walks your character into
	the Gate's dungeon (server/HunterLive/Dungeon), or plays the raid where there's no live city.
	The pay is the raid cards' own scale (Guilds.PAY, the same as Incidents.luau's).
]]

local HW = require(script.Parent.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("HunterWorld"))
local Guilds = require(script.Parent.Parent:WaitForChild("Guilds"))

local RANKS = HW.RANKS
local PAY = Guilds.PAY
local HURT = { { -14, -6 }, { -26, -11 }, { -44, -20 }, { -75, -34 }, { -130, -60 }, { -240, -110 } }
local FAME = { 1, 2, 4, 7, 12, 25 }
-- (the boss rooms are the Association raid cards': Bosses.luau)
local RAID_BOSS = {
	{ "goblin_chief", "kobold_tunnel_boss" },
	{ "brood_mother", "bone_captain" },
	{ "orc_warlord", "elf_huntmaster" },
	{ "frost_bear", "forge_lord" },
	{ "golem_lord", "ice_elf_warchief", "hive_matron" },
	{ "dragonkin_tyrant", "frost_jarl", "lich_archivist", "demon_noble" },
}

local function share(range, f: number)
	return { math.max(1, math.floor(range[1] * f)), math.max(1, math.floor(range[2] * f)) }
end
local function hurt(r: number, f: number)
	local h = HURT[r]
	return { math.floor(h[1] * f), math.floor(h[2] * f) }
end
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
local function check(stat: string, r: number, base: number, foe: string)
	return { stat = stat, foe = foe, coins = 1 + math.floor(r / 3), base = base, coinPower = 2 + math.floor(r / 2), fixed = true, party = { rank = r, kind = "raid" } }
end
local function hi(r: number): number
	return math.min(6, r + 1)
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
	local function strike(label: string, hint: string, win: any, lose: any, fled: any): any
		return {
			label = label,
			hint = hint,
			hw = "raided",
			go = true,
			halls = "halls_" .. lower,
			battle = RAID_BOSS[r],
			stageName = "{gMonster}",
			clash = monster(r, 0.95, { boss = true, party = { rank = r, kind = "raid" } }),
			win = win,
			lose = lose,
			fled = fled,
		}
	end
	local bossMeet = { role = "a Hunter from the boss room at {gPlace}", hunter = true, rank = { r, hi(r) }, chance = 0.3, bond = { 28, 42 }, age = { 21, 48 } }
	local rear = {
		label = "Go in with the collection team",
		hint = "Carry, mine crystals, watch the flanks behind the strikers. Safer, and it pays less.",
		hw = "raided",
		clash = check("intelligence", r, r * 2, "The dungeon's stragglers"),
		win = { intelligence = 1, money = share(pay, 0.35), loot = { rank = r, chance = 0.15 }, log = "You mined the boss room's crystals while the strikers rested. Honest work, and nobody bled for it." },
		lose = { vitality = hurt(r, 0.35), sanity = -3, log = "A straggler came out of a side tunnel at the collection team. You took the worst of it.", cause = "Killed on a collection team" },
	}

	-- ── your licence: won at auction ─────────────────────────────────────
	add({
		id = "hw_raid_" .. L .. "_lic",
		title = "Your Licence: {gRank} Gate at {gPlace}",
		text = "{gScene} {gWarn}",
		art = "gate_cave",
		tags = if r >= 3 then { "danger", "gate" } else { "gate" },
		choices = {
			strike("Lead the raid", "The licence is paid for. Every crystal that comes out is yours, and so is every choice in there.",
				{ strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 2.6), sanity = 1, charisma = 1 + math.floor(FAME[r] / 5), loot = { rank = r, chance = 0.9, shinyBoost = 1.6 }, meet = bossMeet, log = "You took the boss on your own licence. The collection team filled every crate, and the Association's clerk signed your clear without looking up: the Gate was yours, start to finish." },
				{ vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The party you'd hired dragged you out, and the Gate went back on the roster with your licence spent.", cause = "Killed by a Gate's boss" },
				{ sanity = -4, log = "You called it off at the boss room door. The licence is spent; the Gate goes back on the Association's roster, and your people are alive." }
			),
			{
				label = "Hire a strike team to run it for you",
				hint = "A team on day rates goes in on your licence. You wait at the Gate's mouth, and the crates come out to you.",
				hw = "raided",
				clash = check("charisma", r, r * 2, "A raid you can't see"),
				win = { charisma = 2, money = share(pay, 1.4), log = "They came out in four hours with the crates full and nobody carried. You paid them on the spot and kept the rest." },
				lose = { sanity = -5, charisma = -1, log = "They came out early, carrying one of their own, with nothing. A licence wasted, and day rates still owed." },
			},
			{ label = "Sell the licence back to the Association", hint = "It buys back unused licences at a third of the price.", hw = "declined", result = { money = { math.max(1, math.floor(Guilds.FEE[r] * 0.6)), math.max(1, math.floor(Guilds.FEE[r] * 0.8)) }, log = "The clerk took the permit back and counted out a third of what you paid. Someone else's Gate now." } },
		},
	})

	-- ── a guild's contract ───────────────────────────────────────────────
	add({
		id = "hw_raid_" .. L .. "_contract",
		title = "Guild Contract: {gRank} Gate at {gPlace}",
		text = "{gScene} {gWarn}",
		art = "gate_cave",
		tags = if r >= 3 then { "danger", "gate" } else { "gate" },
		choices = {
			strike("Go in as their contractor", "{gOwner}'s licence, {gOwner}'s strike list, and you on it: the fee up front, a share of the crystals after.",
				{ strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 1.3), sanity = 1, charisma = 1 + math.floor(FAME[r] / 6), loot = { rank = r, chance = 0.7, shinyBoost = 1.3 }, meet = bossMeet, log = "You took the boss for a guild that isn't yours. Their strike captain shook your hand outside and asked, carefully, whether you were happy where you were." },
				{ vitality = hurt(r, 1), sanity = -7, money = share(pay, 0.2), log = "The boss put you through a wall. The guild's Healer kept you breathing, and they still paid the fee.", cause = "Killed by a Gate's boss" },
				{ sanity = -4, money = share(pay, 0.2), log = "You backed out of the boss room. The guild finished it without you and paid the fee, and nothing more." }
			),
			rear,
			{ label = "Turn the contract down", hint = "There'll be other contracts.", hw = "declined", result = { sanity = 1, log = "You said no thanks. The recruiter wrote something in a notebook and moved on to the next name." } },
		},
	})

	-- ── another guild's Gate: its fee, on a clear ─────────────────────────
	add({
		id = "hw_raid_" .. L .. "_paid",
		title = "{gOwnerShort}'s Gate: {gRank} at {gPlace}",
		text = "{gScene} {gWarn}",
		art = "gate_cave",
		tags = if r >= 3 then { "danger", "gate" } else { "gate" },
		choices = {
			strike("Go in", "{gOwner} takes {gdFee} million won if you clear it, and nothing if you don't. The rest, and everything you find, is yours.",
				{ strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 1.1), sanity = 1, charisma = 1 + math.floor(FAME[r] / 6), loot = { rank = r, chance = 0.85, shinyBoost = 1.5 }, meet = bossMeet, log = "You took the boss in a Gate that was somebody else's. Their two at the door read the reading twice, then one of them held out a hand to shake." },
				{ vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The guild's people at the door heard it, and came in for you.", cause = "Killed by a Gate's boss" },
				{ sanity = -4, log = "You backed out of the boss room. The guild's own team went in after you, and nobody asked you for a fee." }
			),
			rear,
			{ label = "Leave it to them", hint = "Their team goes in if nobody else does.", hw = "declined", result = { sanity = 1, log = "You nodded to the two at the door and walked on. Their team had it cleared by evening." } },
		},
	})

	-- ── a crewmate's licence ─────────────────────────────────────────────
	add({
		id = "hw_raid_" .. L .. "_crew",
		title = "Team Raid: {gRank} Gate at {gPlace}",
		text = "{gScene} {gWarn}",
		art = "gate_cave",
		tags = if r >= 3 then { "danger", "gate" } else { "gate" },
		choices = {
			strike("Go in with the team", "Their licence, your name on the permit. The halls first, then the boss room; the crates are split evenly.",
				{ strength = 2 + math.floor(r / 2), willpower = 1 + math.floor(r / 3), money = share(pay, 1.2), sanity = 2, charisma = 1, loot = { rank = r, chance = 0.85, shinyBoost = 1.4 }, meet = bossMeet, log = "The team took the boss together. You split the crates on the pavement outside, evenly, the way teams do." },
				{ vitality = hurt(r, 1), sanity = -7, log = "The boss put you through a wall. The team carried you out between them.", cause = "Killed by a Gate's boss" },
				{ sanity = -4, log = "You pulled out at the boss room door. The team finished it, and kept your share for next time." }
			),
			rear,
			{ label = "Sit this one out", hint = "They'll ask again.", hw = "declined", result = { sanity = 1, log = "You told the team to go without you. They sent pictures of the crates." } },
		},
	})
end

return cards
