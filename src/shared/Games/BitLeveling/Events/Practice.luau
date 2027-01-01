--[[
	THE PRACTICE GATE (BitLeveling, ORIGINAL GAME CONTENT): the cards that send a Hunter into the
	Association's practice Gate of their rank (PracticeGates.luau: a safe story Gate, walked and
	fought for real; falling there means being pulled out). From the DO tab's "Train in the
	practice Gate" (Activities.luau), any year.
]]

local RANKS = { "E", "D", "C", "B", "A", "S" }
local BOSSES = { "goblin_chief", "brood_mother", "orc_warlord", "frost_bear", "golem_lord", "dragonkin_tyrant" }
-- a foe the card can show the danger of (the construct fights like a boss of the rank)
local FOE = { { 4, 2, 3 }, { 8, 2, 4 }, { 13, 3, 5 }, { 19, 3, 6 }, { 28, 4, 8 }, { 42, 4, 11 } }

local cards = {}
for r = 1, 6 do
	local L = RANKS[r]
	local lower = string.lower(L)
	table.insert(cards, {
		id = "bl_practice_" .. L,
		title = "The Practice Gate",
		text = "The Association keeps " .. (if L == "E" or L == "A" or L == "S" then "an " else "a ") .. L .. "-rank Gate open behind its branch building, measured to the meter and guarded day and night. A proctor checks your license, hands you a numbered band, and points at the door. Inside: a hall of the real thing, and a construct built to fight like a boss.",
		art = "hall",
		weight = 0,
		when = { form = "hunter_" .. lower },
		tags = { "gate" },
		choices = {
			{
				label = "Go in and train",
				hint = "A real fight, for real, but nobody dies in here: the proctors pull you out.",
				go = true,
				story = "practice_" .. L,
				halls = "halls_" .. lower,
				stageName = "the practice Gate's monsters",
				battle = BOSSES[r],
				clash = { stat = "strength", foe = "Sparring Construct", enemy = "gate_" .. lower, coins = FOE[r][2], base = FOE[r][1], coinPower = FOE[r][3], fight = true, fixed = true, boss = true },
				win = { strength = { 1, 2 }, agility = { 0, 1 }, log = "You put the construct down. The proctor wrote something on a clipboard and, for the first time, looked at you." },
				lose = { strength = { 0, 1 }, log = "The proctors pulled you out of the proving floor. You lay on a mat and looked at the ceiling and went over every mistake." },
				fled = { log = "You walked out of the practice Gate before the construct. Nobody said anything. Nobody had to." },
			},
			{
				label = "Watch someone else's run first",
				hint = "The gallery over the proving floor is open to licensed Hunters.",
				result = { intelligence = 1, log = { "You watched a B-rank Hunter take the construct apart from the gallery, and took notes on where she stood.", "A rookie went in with his helmet on backwards. He won. You wrote that down, too.", "From up here you can see the thing it does with its left shoulder, just before. You'd never have seen it from the floor." } },
			},
		},
	})
end
return cards
