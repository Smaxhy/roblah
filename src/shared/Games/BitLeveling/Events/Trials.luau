--[[
	THE CLASS TRIALS (BitLeveling, ORIGINAL GAME CONTENT): the cards that send a Hunter into one
	of the three sealed Gates behind a class upgrade (TrialGates.luau: safe story Gates, walked
	and fought for real; Hunter/Ladder says who may try which).

	They never come up by themselves (weight 0). The UPGRADE prompt (client/UI/LadderPanel, the
	server's hwUpTrial) and the DO tab's "Class trial" (Activities.luau) bring one up once the
	server has marked the life ready for it (flag up_ready_<tier>: the constellation charted, a
	subclass chosen, the Hunter Level reached, and the rank allows it). Clearing the boss room
	upgrades the class (server/HunterLive/Upgrades); the win's flag (up_won_<tier>) does the same
	for a trial fought on the card.
]]

local MARK = { "S+", "SS+", "SSS+" }
local HALLS = { 3, 4, 5 }
local FOE = { { 48, 4, 12 }, { 56, 5, 13 }, { 64, 5, 14 } }
local WIN = {
	"The first sealed door opened for you. Your class is not what it was: you are S+ now, and every move you know has grown.",
	"The Mirror Judge broke, and with it something in you that had been holding back. SS+: a handful of Hunters in the world.",
	"You walked out of the last sealed Gate. The wardens didn't say anything. They bowed. You are a Monarch now.",
}
local TEXT = {
	"The Association's Trial Hall is a plain room under the branch building with three steel doors in the far wall. Warden Seo checks your record twice, then unlocks the first. 'The S+ trial. Inside is a Gate that was sealed so nobody would wander in. Clear it and come back changed.'",
	"Warden Seo is waiting at the second door before you get there. 'The SS+ trial. I've sent four people through this door. Two came out the other side.' She holds the door open.",
	"The third door has no handle. Warden Seo puts both hands flat on it, and it swings in on its own. 'The SSS+ trial. What's in there was waiting for a Monarch. It's going to find out if you are one.'",
}

local cards = {}
for t = 1, 3 do
	local halls = {}
	for _ = 1, HALLS[t] do
		table.insert(halls, "halls_s")
	end
	table.insert(cards, {
		id = "bl_trial_" .. t,
		title = "The " .. MARK[t] .. " Trial",
		text = TEXT[t],
		art = "hall",
		weight = 0,
		when = { flags = { "up_ready_" .. t } },
		tags = { "gate" },
		choices = {
			{
				label = "Open the sealed Gate",
				hint = "Far harder than any S-rank Gate. Fall and the wardens pull you out.",
				go = true,
				story = "trial_" .. t,
				halls = halls,
				stageName = "the sealed Gate's keepers",
				battle = "trial_boss_" .. t,
				clash = { stat = "strength", foe = "The trial's keeper", enemy = "gate_s", coins = FOE[t][2], base = FOE[t][1], coinPower = FOE[t][3], fight = true, fixed = true, boss = true },
				win = { strength = { 1, 3 }, agility = { 1, 2 }, setFlags = { "up_won_" .. t }, log = WIN[t] },
				lose = { strength = { 0, 1 }, setFlags = { "up_tried_" .. t }, log = "The wardens pulled you out of the sealed Gate. The halls you took stay taken, and you have three tries a year." },
				fled = { setFlags = { "up_tried_" .. t }, log = "You walked back out of the sealed Gate. Warden Seo locked it behind you. You have three tries a year." },
			},
			{
				label = "Not yet",
				hint = "The door will still be there.",
				result = { log = "You looked at the sealed door for a long time, then went home to train." },
			},
		},
	})
end
return cards
