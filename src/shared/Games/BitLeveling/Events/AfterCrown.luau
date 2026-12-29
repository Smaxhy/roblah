--[[
	AFTER THE CROWN (BitLeveling, ORIGINAL GAME CONTENT): the cards that lead to the week's Crown Gate
	and to the rival (Games/BitLeveling/CrownGates, server/HunterLive/AfterCrown). Only a Monarch's life
	has the flag they ask for (up_monarch).
]]
return {
	{
		id = "bl_crown_gate",
		title = "The Crown Gate",
		text = "There is a fourth door in the Trial Hall. It isn't on any plan of the building. Warden Seo gives you a stopwatch, and nothing else. 'One Gate a week, for people with a crown. It's never the same one twice in a row. I can't go in with you, so I'll keep time.'",
		art = "hall",
		weight = 0,
		when = { flags = { "up_monarch" } },
		tags = { "gate" },
		choices = {
			{
				label = "Start the clock",
				hint = "One go, no halls kept. The best times this week go on the board.",
				go = true,
				story = "crown_gate",
				halls = { "halls_s", "halls_s" },
				stageName = "the Crown Gate's keepers",
				battle = "trial_boss_3",
				clash = { stat = "strength", foe = "The Crown Gate's keeper", enemy = "gate_s", coins = 5, base = 66, coinPower = 14, fight = true, fixed = true, boss = true },
				win = { strength = { 0, 2 }, charisma = { 2, 4 }, log = "You came out of the fourth door, and Warden Seo stopped the watch. She wrote your time on the wall in chalk." },
				lose = { log = "They pulled you out of the Crown Gate. The watch had stopped by itself." },
				fled = { log = "You walked back out of the Crown Gate. Warden Seo put the watch away without a word." },
			},
			{ label = "Not this week", hint = "There's another one next week.", result = { log = "You left the fourth door shut." } },
		},
	},
	{
		id = "bl_rival",
		title = "Another Crown",
		text = "The letter has no stamp on it. Somebody put it under your door by hand. 'There's a crown in this city, and I've got one too. I'd like to know which of us it's for. No crowd, no cameras. You'll know the place when you get there.'",
		art = "hall",
		weight = 6,
		cooldown = 5,
		when = { flags = { "up_monarch" } },
		tags = { "gate" },
		choices = {
			{
				label = "Go and meet them",
				hint = "One fight with another Monarch. They fight the way you like least.",
				go = true,
				story = "crown_rival",
				halls = {},
				stageName = "another Monarch",
				battle = "trial_boss_3",
				clash = { stat = "strength", foe = "Another Monarch", enemy = "gate_s", coins = 5, base = 66, coinPower = 14, fight = true, fixed = true, boss = true },
				win = { strength = { 1, 2 }, charisma = { 4, 8 }, setFlags = { "rival_met" }, log = "Two Monarchs met on an empty field, and one of them walked home smiling. It was you." },
				lose = { charisma = { -3, -1 }, setFlags = { "rival_met" }, log = "The other Monarch helped you up. That was the worst part." },
				fled = { charisma = { -4, -2 }, log = "You left before it was over. The next letter was shorter." },
			},
			{ label = "Burn the letter", hint = "Some people will hear about it.", result = { charisma = { -2, 0 }, log = "You burned the letter. The next morning there was another one under the door, exactly the same." } },
		},
	},
}
