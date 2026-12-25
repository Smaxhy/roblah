--!strict
--[[
	THE PRACTICE GATE (BitLeveling, ORIGINAL GAME CONTENT): the Association keeps a few low Gates
	open under guard, measured and mapped, for Hunters to train in. Walking one is a real dungeon
	(server/HunterLive/Dungeon: these are story Gates, read like pack.storyDungeons) with one
	difference: it is SAFE. Fall in there and the proctors pull you out; nobody dies in practice.

	One per rank (Events/Practice.luau's cards, from the DO tab: "Train in the practice Gate"):
	a hall of the rank's monsters, then the Association's sparring construct, a golem built and
	kept for this, that fights like a boss of that rank.
]]

local RANKS = { "E", "D", "C", "B", "A", "S" }
-- the construct: a golem that stands for a boss of each rank
local CONSTRUCT = { "mud_golem", "mud_golem", "mud_golem", "iron_golem", "stone_golem", "magma_golem" }
local SCALE = { 1.6, 1.8, 2.0, 1.5, 1.4, 1.5 }
local THEME = { "mine", "fort", "ruin", "forge", "ice", "throne" }

local gates: { [string]: any } = {}
for r = 1, 6 do
	local L = RANKS[r]
	gates["practice_" .. L] = {
		safe = true,
		theme = THEME[r],
		title = "The Association's practice Gate (" .. L .. "-rank)",
		bossName = "Sparring Construct " .. L .. "-" .. tostring(r * 7),
		bossTitle = "Built to be hit, and to hit back",
		bossKind = CONSTRUCT[r],
		bossScale = SCALE[r],
		rooms = { { name = "The drill hall" }, { name = "The proving floor" } },
		beats = {
			enter = {
				{ who = "Proctor Ha", line = "This Gate is ours. Measured, mapped, guarded. Fall and we pull you out. Fight like it isn't.", tone = "party" },
			},
			cleared = { [1] = { { who = "Proctor Ha", line = "Good. The construct is through there. It doesn't hold back, and it doesn't get tired." } } },
			boss = { { who = "Proctor Ha", line = "Watch the floor. Everything it does, it shows you first." } },
			phase = { [2] = { { who = "Proctor Ha", line = "It's changing its pattern. So should you." } } },
			won = { { who = "Proctor Ha", line = "That's the construct down. Not bad, {you}. Come back when you want to be better." } },
			lost = { { who = "Proctor Ha", line = "We've got you. Up. Breathe. That's what this place is for." } },
			fled = { { who = "Proctor Ha", line = "Walking out is allowed in here. Out there, remember why you did." } },
		},
	}
end

-- (the child's dream of being a Hunter: safe like these, walked once at six: Dream.luau)
gates.practice_dream = (require(script.Parent:WaitForChild("Dream")) :: any).gate

return gates
