--[[
	DAYS: THE GATE WORLD AROUND YOU (BitLeveling, ORIGINAL GAME CONTENT). The Gates as a city lives
	with them, away from the raids: a Gate that opens on the school run, a break that closes the
	market, the crystal trade, the Association's queues; gear and how it gets better (a whetstone,
	an enchanter's stall, a second-hand upgrade); more of the city's chance meetings; and, for a
	life that took a dead Monarch's crown (Events/Saga_Monarch.luau, sgm_crowned; never canon's
	Monarchs, never the Shadow Monarch), the ordinary days of a reign.

	Built with Events/Npc_Kit.luau (Kit.world). Danger only from 13; every name here is the game's
	own.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS
local REIGN = { flags = { "sgm_crowned" }, notFlags = { "mr_reign_over" } }

local function reign(w: any): any
	local out = table.clone(w)
	out.flags = REIGN.flags
	out.notFlags = REIGN.notFlags
	return out
end

return K.worlds({
	-- ── the Gates, seen from the street ───────────────────────────────────
	{
		id = "dw_gate_school_run", title = "A Gate on the School Run", weight = 4, once = true, tags = { "gate", "people" },
		when = { minAge = 25, minYear = 2 },
		text = "A small blue Gate has opened at the end of the road, right where the school buses stop. Police tape, a dozen worried parents, and no Hunters yet.",
		choices = {
			{ label = "Walk the kids round the back way", result = { charisma = 2, sanity = 1, log = "You led a line of twenty children round two streets, singing. They thought it was a treat." } },
			{ label = "Close it yourself", requires = { form = HUNTERS }, clash = K.monster(1, 0.7, "the little Gate's goblins", "strength"),
				win = { money = 1, charisma = 2, log = "In and out before the bell rang. The parents clapped. The bus driver honked twice." },
				lose = { vitality = K.hurt(1, 0.5), log = "Harder than it looked. The Association team finished it while a medic wrapped your arm." } },
			{ label = "Call it in and wait", result = { intelligence = 1, log = "A team came in twenty minutes and shut it in ten. The buses ran late. Nobody minded." } },
		},
	},
	{
		id = "dw_break_market", title = "The Market Is Closed", weight = 3, once = true, tags = { "gate", "life" },
		when = { minAge = 13, minYear = 3 },
		text = "A Gate broke open under the fish market last night. Nobody was hurt, but the whole market is fenced off and the stallholders are standing outside with nowhere to sell.",
		choices = {
			{ label = "Buy from them on the pavement", requires = { min = { money = 1 } }, result = { money = -1, charisma = 1, sanity = 2, log = "By noon there was a pavement market down the whole street. Some of them never went back inside." } },
			{ label = "Help move their stock", result = { strength = 1, charisma = 1, log = "Ice boxes, crates and one very angry octopus. They gave you lunch." } },
		},
	},
	{
		id = "dw_crystal_queue", title = "The Crystal Exchange", weight = 3, once = true, tags = { "hunter", "work" },
		when = { form = HUNTERS, minAge = 16, minYear = 2 },
		text = {
			"The Association's crystal exchange is one long queue of tired Hunters with bags. The clerk at window four is famous for her fair weights.",
			"Selling crystals: a ticket, a queue, a scale, a clerk who has seen every trick there is.",
		},
		choices = {
			{ label = "Wait for window four", result = { money = { 1, 2 }, sanity = 1, log = "Forty minutes. A fair price. She remembered your name." } },
			{ label = "Sell to a private buyer", clash = chk("intelligence", 2, 4, 2, "a buyer with a quick smile"),
				win = { money = { 2, 3 }, log = "A better price than the Association, and a business card for next time." },
				lose = { money = 1, log = "He short-weighted you, and you only noticed on the bus home." } },
		},
	},
	{
		id = "dw_red_rumour", title = "The Red Gate Rumour", weight = 3, once = true, tags = { "gate", "people" },
		when = { minAge = 13, minYear = 4 },
		text = "Everyone at work is sure a red Gate opened in the hills last week and the Association is hushing it up. Everyone has a cousin who saw it.",
		choices = {
			{ label = "Check the Association notices", result = { intelligence = 2, log = "A blue C-rank, closed on day two. The cousin was wrong. The rumour lived another month anyway." } },
			{ label = "Join in the gossip", result = { charisma = 1, sanity = -1, log = "By Friday the Gate was red, huge, and had eaten a car. Nobody had seen any of it." } },
		},
	},
	{
		id = "dw_siren_test", title = "Siren Test Day", weight = 3, once = true, tags = { "gate", "life" },
		when = { minAge = 6, minYear = 2 },
		text = "First Monday of the month: the city tests every Gate siren at noon. The pigeons know. They leave at 11:59.",
		choices = {
			{ label = "Cover your ears", result = { sanity = 1, log = "Three long notes, then the pigeons came back like nothing happened." } },
			{ label = "Time it with the pigeons", result = { intelligence = 1, sanity = 1, log = "11:59 and twelve seconds. Every month. You've started a notebook." } },
		},
	},
	-- ── gear, and making it better ────────────────────────────────────────
	{
		id = "dw_upgrade_whetstone", title = "A Proper Edge", weight = 3, once = true, tags = { "hunter", "work" },
		when = { form = HUNTERS, minAge = 16, minYear = 2 },
		text = "An old Hunter at the board watches you hack at a whetstone and sighs. 'Give it here. You're ruining a good blade.'",
		choices = {
			{ label = "Let her show you", result = { intelligence = 1, strength = 1, log = "Long strokes, one angle, patience. Your blade has never been sharper." } },
			{ label = "Say you're fine", result = { willpower = 1, log = "You kept hacking. It got sharper eventually. Mostly." } },
		},
	},
	{
		id = "dw_upgrade_enchanter", title = "The Enchanter's Stall", weight = 3, once = true, tags = { "hunter", "work" },
		when = { form = HUNTERS, minAge = 18, minYear = 4 },
		text = "In the arcade behind the station, a mage called Yun Dasol carves runes into Hunters' gear while they wait. Her sign says: 'One rune. One try. No refunds.'",
		choices = {
			{ label = "Pay for a rune", requires = { min = { money = 2 } }, clash = chk("luck", 2, 4, 2, "one rune, one try"),
				win = { money = -2, strength = 2, log = "The rune took first time and glowed a soft blue. Your weapon hits harder now, and hums when you draw it." },
				lose = { money = -2, sanity = -1, log = "The rune fizzled. 'No refunds,' she said, kindly, and gave you a sweet." } },
			{ label = "Watch her work", result = { intelligence = 2, log = "You watched for an hour. She let you hold the chisel at the end." } },
		},
	},
	{
		id = "dw_upgrade_secondhand", title = "Second-Hand Armour", weight = 3, once = true, tags = { "hunter", "life" },
		when = { form = { "hunter_e", "hunter_d", "hunter_c" }, minAge = 16, minYear = 3 },
		text = "A retiring Hunter is selling her armour cheap in the guild car park: dented, well kept, a size too big.",
		choices = {
			{ label = "Buy it", requires = { min = { money = 2 } }, result = { money = -2, vitality = 3, setFlags = { "dw_secondhand_armour" }, log = "You padded the gaps with socks. It stopped a claw in your first week. Best money you ever spent." } },
			{ label = "Save for new", result = { money = 1, willpower = 1, log = "New armour, one day, fitted. Until then, care." } },
		},
	},
	-- ── more of the city's chance meetings ────────────────────────────────
	{
		id = "dw_meet_grandma_hunter", title = "The Grandmother on the Bench", weight = 3, once = true, tags = { "people" },
		when = { minAge = 13, minYear = 6 },
		text = "An old woman on a park bench is feeding the pigeons. Her walking stick has a crystal set in the handle, and a Hunter's licence number carved down the side.",
		choices = {
			{ label = "Sit and ask her", result = { intelligence = 1, sanity = 3, log = "She was one of the first. D-rank, eight years, never a scratch. 'Luck and good boots,' she said." } },
			{ label = "Nod and walk on", result = { log = "She nodded back. The pigeons ignored you both." } },
		},
	},
	{
		id = "dw_meet_lost_kid", title = "Lost in the Mall", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 16 },
		text = "A small boy is standing very still in the middle of the shopping centre, trying very hard not to cry. He's lost his mum.",
		choices = {
			{ label = "Take him to the help desk", result = { charisma = 2, sanity = 2, log = "His mum came running in three minutes. He waved at you the whole way out." } },
			{ label = "Wait with him and look", result = { charisma = 1, sanity = 3, log = "You played I-spy until his mum found you both. He was winning." } },
		},
	},
	{
		id = "dw_meet_rival_porter", title = "The Other Porter", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = HUNTERS, minAge = 16, maxAge = 30, minYear = 3 },
		text = "Another young Hunter keeps beating you to the good jobs on the board: Ryu Hana, same rank, same age, always one minute earlier.",
		choices = {
			{ label = "Get up earlier", result = { willpower = 2, agility = 1, log = "Five a.m. She was there at 4:58. You both started laughing." } },
			{ label = "Suggest you team up", clash = chk("charisma", 2, 4, 2, "someone who likes to win"),
				win = { charisma = 2, setFlags = { "dw_partner_hana" }, log = "Two of you, twice the jobs. You argue about everything and work brilliantly." },
				lose = { willpower = 1, log = "'Nice try,' she said, and took the next job too." } },
		},
	},
	{
		id = "dw_home_power_cut", title = "The Building's Lights Go Out", weight = 3, once = true, tags = { "people", "life" },
		when = { minAge = 13, minYear = 2 },
		text = "A Gate opening across the river knocks out power to your whole block. It's dark, the lift is stuck, and someone on the sixth floor needs their medicine kept cold.",
		choices = {
			{ label = "Organise the building", clash = chk("charisma", 2, 5, 2, "forty worried neighbours"),
				win = { charisma = 3, setFlags = { "dw_building_hero" }, log = "Torches on every floor, the medicine in a cool box from the café, a rota for the stairs. Lights back by midnight." },
				lose = { charisma = 1, log = "It was chaos. But everybody got through the night, and the medicine stayed cold." } },
			{ label = "Light candles and wait", result = { sanity = 2, log = "You sat on the stairs with the neighbours and told stories until the lights came back." } },
		},
	},
	-- ── a reign's ordinary days (a life that took a dead Monarch's crown) ─
	{
		id = "dw_reign_market", title = "Shopping, Crowned", weight = 3, once = true, tags = { "self" },
		when = reign({ minAge = 18 }),
		text = "You still buy your own groceries. The greengrocer has stopped charging you and started leaving the best apples at the top, just in case.",
		choices = {
			{ label = "Insist on paying", result = { charisma = 1, sanity = 2, log = "You leave the money on the counter every week. Every week, an extra apple." } },
			{ label = "Send your power home with him", result = { willpower = 1, sanity = 1, log = "No beast has come near his shop since. He's never asked why." } },
		},
	},
	{
		id = "dw_reign_old_friend", title = "An Old Friend Isn't Afraid", weight = 3, once = true, tags = { "people", "self" },
		when = reign({ minAge = 20 }),
		text = "A friend from before the crown turns up at your door with a bag of takeaway and doesn't once look at your eyes. 'You still owe me ten thousand won,' they say.",
		choices = {
			{ label = "Pay them back, laughing", result = { sanity = 6, charisma = 1, log = "You ate on the floor like you used to. For three hours, you were just you." } },
			{ label = "Ask them why they came", result = { sanity = 4, intelligence = 1, log = "'Because you'd have come for me,' they said. That was the whole answer." } },
		},
	},
	{
		id = "dw_reign_child_question", title = "A Child's Question", weight = 3, once = true, tags = { "people", "self" },
		when = reign({ minAge = 20 }),
		text = "A girl of about seven walks right up to you in the park. 'Are you the scary one from the news?' Her mother has gone white.",
		choices = {
			{ label = "Say 'only to monsters'", result = { charisma = 2, sanity = 2, log = "She thought about it and nodded. 'Good,' she said, and went back to the swings." } },
			{ label = "Show her something gentle", result = { charisma = 1, sanity = 3, log = "A small light, floating, warm, like a firefly. She chased it round the swings until it faded." } },
		},
	},
})
