--[[
	A CHILDHOOD YOU PLAY, IN WORDS (BitLeveling, ORIGINAL GAME CONTENT; ../Childhood.luau deals them at 5, 8 and 11,
	../ChildhoodPlays has the places). Each is a card like any other: its choices are the endings of the walk, in
	the order of the play's `ends`. What it writes on the life is the same whether it was played or read.
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card

return {
	-- ── eight: the siren ──
	card("ch_siren_1", "market", "The Siren", "You're walking home with {lsPal} when the siren starts. It isn't a drill. A Gate has broken two streets away. The shelter's door is open, and it won't be for long. {lsPal}'s bag is caught on the market shutter. Bo, from the noodle shop, has hurt his foot.", {
		{ "Go back for {lsPal}", { agility = 1, willpower = 1, person = { role = "pal", bond = 18 }, remember = { k = "kind", who = "pal", what = "the day of the siren", where = "the market shutter" }, page = "When the siren went, you ran back for {lsPal}.", log = "You pulled. The bag tore, and you both ran, with {lsPal}'s homework flying behind you like birds." } },
		{ "Go back for Bo", { charisma = 1, strength = 1, person = { role = "pal", bond = 2 }, remember = { k = "saved", who = "Bo", what = "Bo from the noodle shop", where = "the market, on the day of the siren", kid = true }, page = "When the siren went, you helped Bo from the noodle shop to the shelter.", log = "He was twice your size, and he leaned on you the whole way. {lsPal} got the bag off the hook alone, and held the door." } },
		{ "Run for the shelter", { agility = 2, sanity = -2, person = { role = "pal", bond = -6 }, page = "When the siren went, you ran for the shelter and held the door.", log = "You held the door and shouted until you had no voice. They both came in under your arm. {lsPal} didn't say anything until Thursday." } },
	}, { gate = true }),
	card("ch_siren_2", "bus", "The Siren", "It's raining, and the school bus has stopped across the road, with the doors open. Then you hear why. A Gate has broken two streets away. The shelter is just past the builders' scaffold. {lsPal} has gone back for something. A very small boy called Pip is standing at the bus stop, all by himself, waiting for a bus.", {
		{ "Go back for {lsPal}", { agility = 1, willpower = 1, person = { role = "pal", bond = 18 }, remember = { k = "kind", who = "pal", what = "the day of the siren", where = "the school bus" }, page = "When the siren went, you ran back for {lsPal}.", log = "It was your bag {lsPal} had gone back for. You shouted at each other all the way to the shelter, and held hands." } },
		{ "Go and get Pip", { charisma = 1, willpower = 1, remember = { k = "saved", who = "Pip", what = "the boy at the bus stop", where = "the bus stop, on the day of the siren", kid = true }, page = "When the siren went, you carried a small boy called Pip to the shelter.", log = "'Is this the 12?' said Pip. You said it was. He held on to your ear the whole way, like a handle." } },
		{ "Run for the shelter", { agility = 2, sanity = -2, person = { role = "pal", bond = -6 }, page = "When the siren went, you ran for the shelter, and told them who was still outside.", log = "You told the grown-ups at the door who was missing, and where, and what they were wearing. They found them both. You're good at that. It doesn't feel good." } },
	}, { gate = true }),
	card("ch_siren_3", "apartment", "The Siren", "Saturday morning. You and {lsPal} are watching some people move house when the siren starts. A Gate has broken two streets away. The shelter's at the end of the road. {lsRival}, who has never once said hello to you, has got a foot stuck in the builders' boards. And {lsKinWho} has come out to look for you, and is looking the wrong way.", {
		{ "Help {lsRival}", { strength = 1, willpower = 1, person = { role = "rival", bond = 14 }, remember = { k = "kind", who = "rival", what = "the day of the siren", where = "the builders' boards" }, page = "When the siren went, you got {lsRival} out from under the builders' boards.", log = "You lifted. {lsRival} looked at you as if you'd done something rude. Then they ran beside you, all the way, a little bit in front." } },
		{ "Run to {lsKinWho}", { charisma = 1, agility = 1, page = "When the siren went, you ran to {lsKinWho}, and you got to the shelter together.", log = "You took their hand and pulled. They let you be the one who pulled. They told that story for years." } },
		{ "Run for the shelter", { agility = 2, sanity = -2, person = { role = "rival", bond = -4 }, page = "When the siren went, you ran for the shelter, and held the door for the whole street.", log = "Forty people came in under your arm. You counted. {lsRival} was the last one, with one shoe, and looked right through you." } },
	}, { gate = true }),
}
