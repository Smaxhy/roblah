--[[
	THE WORLD'S STORY: GUILD WARS, AND THE HUNTERS WHO KILL HUNTERS (BitLeveling, ORIGINAL GAME
	CONTENT). Every guild here is this game's own ({gdRival}: your guild's rival, GuildList.luau),
	and every Hunter is too. Nobody canon.

	A GUILD WAR (a guild member, at every rank):
		ws_gw_start_<rank>   your guild's rival wants your side of the river: stand with the
		                     guild, try to make peace, or keep your head down
		ws_gw_fight_<rank>   a year on, at a Gate: duel their hired ace, Nam Doha (a duel in
		                     turns: stronger than you, and losing can be the end of the life), race them
		                     through the Gate (a raid), or report them
		ws_gw_won_<rank> / ws_gw_lost_<rank>   how it ended (both are scheduled; the one that
		                     fits what happened comes: ws_gw_ahead)
	THE HUNTERS WHO KILL HUNTERS (real danger, even for an S-rank: each duel is fought against
	someone a good deal stronger than you, and losing it can end the life):
		ws_rogue_<rank>      Seo Garam, the Grey Wind: a rogue who hunts high-rank Hunters (C up)
		ws_smiler_<rank>     Ryu Hyeon, the Smiling One: a partner whose partners don't come back
		ws_needle_<rank>     Maren Holt, the Glass Needle: a hired killer, paid to come for you
		                     (B up)
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))

local NOT = { "world_rewritten" }
local BOSSES = {
	{ "goblin_chief", "bat_matriarch", "kobold_tunnel_boss" },
	{ "brood_mother", "hob_captain", "bone_captain" },
	{ "orc_warlord", "naga_matriarch", "elf_huntmaster" },
	{ "frost_bear", "wraith_lord", "forge_lord" },
	{ "golem_lord", "wyvern_queen", "hive_matron" },
	{ "dragonkin_tyrant", "hollow_king", "frost_jarl" },
}

local events = {}
for r = 1, 6 do
	local l = C.LETTER[r]
	local form = "hunter_" .. l
	local ends = { { event = "ws_gw_won_" .. l, inYears = 1 }, { event = "ws_gw_lost_" .. l, inYears = 1 } }
	-- ── the guild war ──
	table.insert(events, {
		id = "ws_gw_start_" .. l, title = "War with {gdRival}{nc}", weight = 2, once = true, tags = { "danger", "people" }, art = "hunter_office",
		text = "{gdRival} wants the Gates on your guild's side of the river. First it was rude words at the Association. Then one of your teams was jumped coming out of a Gate and lost everything they'd carried out. Tonight {gdMaster} has called everyone in.",
		when = { form = form, flags = { "licensed", "gd_member" }, minAge = 18, minYear = 3, notFlags = { "ws_gw_on", "world_rewritten" } },
		choices = {
			{ label = "Stand with the guild", hint = "It will come to a fight. Maybe more than one.",
				result = { setFlags = { "ws_gw_on", "ws_gw_in" }, willpower = 1, schedule = { event = "ws_gw_fight_" .. l, inYears = 1 }, log = "You stood up when {gdMaster} asked who was with them. So did everyone else. Nobody sat down for a long time." } },
			{ label = "Try to make peace", clash = C.talk("charisma", 5 + r * 2, "the other guild's master"),
				win = { setFlags = { "ws_gw_on", "ws_gw_peace" }, charisma = 3, log = "You sat down with their master over bad coffee for six hours. In the end you split the river down the middle. Nobody got hurt." },
				lose = { setFlags = { "ws_gw_on", "ws_gw_in" }, schedule = { event = "ws_gw_fight_" .. l, inYears = 1 }, log = "Their master laughed at you. \"Peace? Tell that to the Gates we're taking.\"" } },
			{ label = "Keep your head down", result = { setFlags = { "ws_gw_on" }, log = "Guild business. You kept closing your Gates and stayed out of it." } },
		},
	})
	table.insert(events, {
		id = "ws_gw_fight_" .. l, title = "The Fight at the Gate{nc}", weight = 0, once = true, tags = { "danger", "people" }, art = "gate_cave",
		text = "{gdRival} got to a Gate on your side of the river first, and their team won't let yours in. Their hired ace steps out in front: Nam Doha, a quiet Hunter with a long spear. They say Doha has never lost a duel. They say an S-rank tried once, and was carried home.",
		when = { form = form, flags = { "licensed", "ws_gw_in" }, notFlags = NOT },
		choices = {
			{ label = "Duel their ace", hint = "Doha is stronger than you. Losing could be the end of this life.",
				spar = { name = "Nam Doha", strength = 1.2, class = "fighter" },
				clash = C.monster(r, 1.2, "Nam Doha"),
				win = { setFlags = { "ws_gw_ahead", "ws_gw_duel_won" }, money = C.share(r, 0.5), charisma = 2, strength = 2, schedule = ends, log = "Doha's spear hit the ground. Doha looked at it for a long time, then bowed, and walked away. Their whole team followed." },
				lose = { vitality = C.HURT(r, 1.0), setFlags = { "ws_gw_duel_lost" }, schedule = ends, log = "Doha didn't miss. Your team carried you home.", cause = "Killed in a duel with a rival guild's ace" } },
			{ label = "Race them through the Gate", hint = "Whoever clears the boss room first keeps the Gate.",
				go = true, halls = { "halls_" .. l }, battle = BOSSES[r], stageName = "The Gate's monsters",
				clash = C.monster(r, 1.0),
				win = { setFlags = { "ws_gw_ahead" }, money = C.share(r, 0.6), loot = { rank = r, chance = 0.6 }, schedule = ends, log = "You came out with the boss's core while their team was still in the second hall." },
				lose = { vitality = C.HURT(r, 0.7), schedule = ends, log = "You went down in the boss room. Their team stepped over you.", cause = "Killed racing a rival guild through a Gate" },
				fled = { schedule = ends, log = "You pulled out. Their team got the boss." } },
			{ label = "Report them to the Association", result = { setFlags = { "ws_gw_reported" }, schedule = ends, log = "The Association sent an inspector. It took a month. The other guild got a fine and kept the Gate." } },
		},
	})
	table.insert(events, {
		id = "ws_gw_won_" .. l, title = "The Guild War Ends{nc}", weight = 0, once = true, tags = { "people" }, art = "hunter_office",
		text = "{gdRival} asks for a meeting, and backs off. The Gates on your side of the river stay yours. {gdMaster} writes your name on the board in the guild hall, at the top.",
		when = { flags = { "ws_gw_on", "ws_gw_ahead" }, notFlags = NOT },
		choices = {
			{ label = "Shake hands with them", result = { setFlags = { "ws_gw_won" }, charisma = 3, chronicle = "ws_guild_war", log = "You shook their master's hand in front of the press. The war was over by the evening news." } },
			{ label = "Take their Gates too", result = { setFlags = { "ws_gw_won", "ws_gw_greedy" }, money = C.share(r, 0.6), chronicle = "ws_guild_war", log = "You took the Gates east of the river as well. They'll remember that." } },
		},
	})
	table.insert(events, {
		id = "ws_gw_lost_" .. l, title = "The Guild War Ends{nc}", weight = 0, once = true, tags = { "people" }, art = "hunter_office",
		text = "It's over, and your guild lost. {gdRival} keeps the Gates east of the river. {gdMaster} says nothing for a whole meeting, then says, \"We go again next year.\"",
		when = { flags = { "ws_gw_on" }, notFlags = { "ws_gw_ahead", "world_rewritten" } },
		choices = {
			{ label = "Swear to win them back", result = { setFlags = { "ws_gw_lost" }, willpower = 3, strength = 1, log = "You trained twice as hard. Next year, you said. Next year." } },
			{ label = "Let it go", result = { setFlags = { "ws_gw_lost" }, sanity = 4, log = "There are other Gates. There are always other Gates." } },
		},
	})
	-- ── the Grey Wind (C up) ──
	if r >= 3 then
		table.insert(events, {
			id = "ws_rogue_" .. l, title = "The Grey Wind{nc}", weight = 1, once = true, tags = { "danger", "people" }, art = "night",
			text = "Three high-rank Hunters have gone missing this year, one of them an S-rank. The Association whispers a name: Seo Garam, the Grey Wind, who left the Association years ago and hunts Hunters now. Tonight, on your way home, the street lights go out one by one. Someone is standing at the end of the street.",
			when = { form = form, flags = { "licensed" }, minAge = 20, minYear = 3, notFlags = NOT },
			choices = {
				{ label = "Fight", hint = "The Grey Wind is stronger than you. Much stronger. Losing could be the end of this life.",
					spar = { name = "Seo Garam, the Grey Wind", strength = 1.3, class = "assassin", live = true },
					clash = C.monster(r, 1.35, "the Grey Wind"),
					win = { setFlags = { "ws_rogue_on", "ws_rogue_stopped" }, chronicle = "ws_rogue_stopped", money = C.share(r, 1.0), strength = 3, willpower = 3, log = "The Grey Wind went down on one knee, then tried to run, and couldn't. The Association's van came with its lights off. You sat on the kerb and shook for an hour." },
					lose = { vitality = C.HURT(r, 1.4), condition = "broken_ribs", setFlags = { "ws_rogue_on", "ws_rogue_scarred" }, trigger = "ws_rogue_mercy_" .. l, log = "You went down hard on the cold street, and couldn't get up.", cause = "Killed by the rogue Hunter called the Grey Wind" } },
				{ label = "Run", clash = C.check("agility", r, r * 4, "the Grey Wind"),
					win = { setFlags = { "ws_rogue_on", "ws_rogue_fled" }, agility = 2, log = "You ran, and didn't stop until the lights of the Association were over your head. Something laughed, far behind you." },
					lose = { vitality = C.HURT(r, 1.0), setFlags = { "ws_rogue_on" }, log = "Not fast enough. You woke up in an alley at dawn, alive.", cause = "Killed by the rogue Hunter called the Grey Wind" } },
				{ label = "Shout for help", clash = C.talk("charisma", 6 + r, "an empty street at night"),
					win = { setFlags = { "ws_rogue_on" }, log = "Windows lit up. Doors opened. When you looked back, the end of the street was empty." },
					lose = { vitality = C.HURT(r, 0.8), setFlags = { "ws_rogue_on" }, log = "Nobody came. Someone did, in the end, but late.", cause = "Killed by the rogue Hunter called the Grey Wind" } },
			},
		})
	end
	-- ── the Smiling One (D up) ──
	if r >= 2 then
		table.insert(events, {
			id = "ws_smiler_" .. l, title = "The Smiling Partner{nc}", weight = 1, once = true, tags = { "danger", "people" }, art = "hunter_plaza",
			text = "A Hunter called Ryu Hyeon asks you to partner up for a Gate. Friendly, funny, always smiling. Later, at the Association café, a porter pulls your sleeve: \"The last three Hunters who went in with him didn't come out. He did. Every time.\"",
			when = { form = form, flags = { "licensed" }, minAge = 18, minYear = 3, notFlags = NOT },
			choices = {
				{ label = "Go with him, and watch him", hint = "If the porter's right, it'll be you or him in the boss room. He's stronger than he looks.",
					spar = { name = "Ryu Hyeon", strength = 1.2, class = "assassin", live = true },
					clash = C.monster(r, 1.2, "Ryu Hyeon"),
					win = { setFlags = { "ws_smiler_caught" }, money = C.share(r, 0.6), willpower = 2, log = "In the boss room, he stopped smiling and came at you. You were ready. The Association has three families to call now, and something to tell them." },
					lose = { vitality = C.HURT(r, 1.2), condition = "scarred", setFlags = { "ws_smiler_hurt" }, trigger = "ws_smiler_mercy_" .. l, log = "The porter was right. In the boss room he stopped smiling, and you went down.", cause = "Killed in a Gate by the Hunter called the Smiling One" } },
				{ label = "Report him", clash = C.talk("intelligence", 6 + r, "the Association's desk"),
					win = { setFlags = { "ws_smiler_reported" }, intelligence = 2, log = "You brought the porter, the dates and the names. The Association arrested him the next morning." },
					lose = { log = "\"No proof,\" said the clerk. You don't partner with strangers any more." } },
				{ label = "Say no", result = { log = "You said you were busy. He smiled, and said maybe next time." } },
			},
		})
	end
	-- ── the Glass Needle (B up) ──
	if r >= 4 then
		table.insert(events, {
			id = "ws_needle_" .. l, title = "The Glass Needle{nc}", weight = 1, once = true, tags = { "danger", "people" }, art = "night",
			text = "Someone has paid Maren Holt, the hired killer people call the Glass Needle, to come for you. You find out the way most people do: a needle of blue glass, stuck in your front door, with a card that says SOON.",
			when = { form = form, flags = { "licensed" }, minAge = 22, minYear = 3, notFlags = NOT },
			choices = {
				{ label = "Hunt her first", hint = "She has killed A-ranks. She is stronger than you. Losing could be the end of this life.",
					spar = { name = "Maren Holt, the Glass Needle", strength = 1.25, class = "assassin", live = true },
					clash = C.monster(r, 1.3, "the Glass Needle"),
					win = { setFlags = { "ws_needle_caught" }, money = C.share(r, 0.8), agility = 3, log = "You found her on a rooftop at three in the morning, waiting for you. You were early. She wasn't ready." },
					lose = { vitality = C.HURT(r, 1.3), condition = "broken_ribs", setFlags = { "ws_needle_hurt" }, trigger = "ws_needle_mercy_" .. l, log = "She was waiting for you, not the other way round. You went down on the roof.", cause = "Killed by the hired killer called the Glass Needle" } },
				{ label = "Hire guards", result = { money = { -math.max(4, C.share(r, 0.3)[2]), -math.max(2, C.share(r, 0.3)[1]) }, sanity = -4, setFlags = { "ws_needle_guarded" }, log = "Two guards at the door for a year. She never came. Maybe she never meant to." } },
				{ label = "Leave the city for a while", result = { sanity = -3, willpower = 1, setFlags = { "ws_needle_hid" }, log = "A year in a small town by the sea. Nobody there had heard of you. It was nice, and very long." } },
			},
		})
	end
	-- ── at their mercy: a lost duel with a killer isn't over (each can end the life) ──
	local MERCY = {
		{ "ws_rogue_mercy_", 3, "At the Grey Wind's Feet", "You're on the ground. The Grey Wind stands over you, quite calm, and looks down at you as if deciding something. The street lights are still out.", "the Grey Wind", "Killed by the rogue Hunter called the Grey Wind",
			"The Grey Wind didn't expect that. You were round the corner and running before it got up.", "It looked at you a long time. Then it nodded, as if you'd passed a test, and walked off into the dark.", "It stepped over you and walked away. You lay there until the lights came back on." },
		{ "ws_smiler_mercy_", 2, "The Smile in the Boss Room", "You're down in the boss room. Ryu Hyeon crouches beside you, still smiling. \"Nothing personal,\" he says. \"Gates are dangerous. Everyone knows that.\"", "Ryu Hyeon", "Killed in a Gate by the Hunter called the Smiling One",
			"You caught him off guard, and the boss room's door was closer than he thought. You crawled out into the daylight.", "\"Huh,\" he said, and stopped smiling, and left you there. The next team found you.", "He went to check the door. You weren't where he left you when he came back." },
		{ "ws_needle_mercy_", 4, "The Glass Needle's Choice", "You're down on the roof. Maren Holt turns a blue glass needle in her fingers and looks at you. \"They paid me a lot,\" she says. \"Tell me why I shouldn't.\"", "the Glass Needle", "Killed by the hired killer called the Glass Needle",
			"You knocked the needle out of her hand. It broke on the roof. You were off the roof before she'd found another.", "\"Fine,\" she said. \"I'll give them their money back.\" She was gone before you'd got up.", "She waited, then put the needle away. \"Next time,\" she said." },
	}
	for _, m in MERCY do
		if r >= m[2] then
			table.insert(events, {
				id = m[1] .. l, title = m[3] .. "{nc}", weight = 0, once = true, tags = { "danger", "people" }, art = "night",
				text = m[4],
				when = { form = form, notFlags = NOT },
				choices = {
					{ label = "One last blow", hint = "If it fails, this is the end.", clash = C.monster(r, 1.0, m[5]),
						win = { setFlags = { "ws_killer_escaped" }, log = m[7] },
						lose = { die = m[6], log = "It wasn't enough." } },
					{ label = "Look them in the eye", hint = "If it fails, this is the end.", clash = C.talk("willpower", 4 + r * 3, m[5]),
						win = { setFlags = { "ws_killer_spared" }, willpower = 3, log = m[8] },
						lose = { die = m[6], log = "You looked away first." } },
					{ label = "Lie still", hint = "If it fails, this is the end.", clash = C.talk("luck", 4 + r * 3, m[5]),
						win = { setFlags = { "ws_killer_spared" }, log = m[9] },
						lose = { die = m[6], log = "You moved. Only a little. It was enough." } },
				},
			})
		end
	end
end

return events
