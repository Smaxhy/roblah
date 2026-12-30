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

	-- ── five: a game in your own street ──
	card("ch_street_1", "home", "The New Kid", "Somebody new has moved in across the road, behind the blue door. The new kid walks up to you, looks you in the eye and hits you on the arm. 'You're it,' says {lsPal}. So that's {lsPal}. You play until the lamps come on. Then somebody calls you in for dinner.", {
		{ "One more game", { agility = 1, sanity = 2, person = { role = "pal", bond = 12 }, page = "You met {lsPal}. You played tag until the lamps came on, and then one more.", log = "One more game is four more games. Your dinner was cold, and it was the best dinner you ever had." } },
		{ "Go in when you're called", { willpower = 1, happiness = 2, person = { role = "pal", bond = 6 }, page = "You met {lsPal}, who lives behind the blue door.", log = "You waved from the door. {lsPal} waved back from the blue one, and went on waving until somebody pulled them in." } },
	}),
	card("ch_street_2", "home", "The Ball", "A ball comes over the wall. Then {lsPal} comes over the wall after it. You kick it, {lsPal} kicks it, you kick it, and it lands on top of the highest boxes in the street. You're the one who climbs up. It's a very good ball. It's getting dark.", {
		{ "Give {lsPal} the ball", { strength = 1, sanity = 2, person = { role = "pal", bond = 12 }, page = "You climbed up for {lsPal}'s ball, and gave it back.", log = "'It's half yours now,' said {lsPal}. You both thought hard about which half." } },
		{ "Keep it, just for tonight", { agility = 1, happiness = 3, person = { role = "pal", bond = 2 }, flags = { ch_ball = true }, page = "You climbed up for {lsPal}'s ball. You gave it back the next day, mostly.", log = "It slept next to you. In the morning {lsPal} was already at your door, in one shoe, looking worried." } },
	}),
	card("ch_street_3", "home", "The Floor Is Lava", "{lsPal} is standing on a box in the middle of the road. 'Get up here! The floor is lava!' You've never met. You get up there. You both go all the way down the street without touching the ground, nearly. At the last big gap {lsPal} stops. 'I can't. It's too far.'", {
		{ "Go back and hold out your hand", { strength = 1, sanity = 2, person = { role = "pal", bond = 12 }, page = "The floor was lava. You went back for {lsPal}.", log = "You jumped together and landed on your knees. 'I'd have been soup,' said {lsPal}. You've been friends since then." } },
		{ "Jump to the last one and win", { agility = 1, happiness = 2, person = { role = "pal", bond = 5 }, page = "The floor was lava. You won. {lsPal} was soup.", log = "'I'm haunting you,' said {lsPal}, and did, every day after school, for years." } },
	}),

	-- ── eleven: the night before ──
	card("ch_race_1", "street", "The Bell", "{lsRival} is waiting at the end of the street, stretching, like somebody on television. 'To the bell. Whoever loses says so, out loud.' You're ahead, and then you're not, and then {lsRival} goes over a box and doesn't get up. The bell is right there.", {
		{ "Help {lsRival} up", { strength = 1, willpower = 1, person = { role = "rival", bond = 14 }, page = "You raced {lsRival} to the bell. You stopped to help. You both rang it.", log = "'Why did you STOP?' said {lsRival}, hanging on to your neck. 'You were winning!' {lsRival} was angry about it for a year." } },
		{ "Run on and ring it", { agility = 2, person = { role = "rival", bond = -4 }, page = "You raced {lsRival} to the bell, and you won.", log = "It rang down the whole street. 'You won,' said {lsRival}, out loud, looking at the wall." } },
		{ "Slow down, and let them win", { charisma = 1, sanity = 1, person = { role = "rival", bond = 4 }, page = "You raced {lsRival} to the bell, and you lost.", log = "{lsRival} rang it with one hand and pointed at you with the other. You said it, out loud. It didn't hurt as much as you thought." } },
	}),
	card("ch_race_2", "rooftop", "The Tower With No Walls", "There's a bell at the top of the new tower, and {lsRival} knows a way in. You climb. It's higher than it looked. Near the top, {lsRival} stops with both arms round a post. 'I can't move,' says {lsRival}, very quietly. The bell is one floor up.", {
		{ "Go back and hold their hand", { strength = 1, willpower = 1, person = { role = "rival", bond = 14 }, page = "You climbed the tower with {lsRival}. {lsRival} got scared. You told nobody.", log = "'I wasn't scared,' said {lsRival}, at the bottom. 'I was thinking.' You said you'd been thinking too." } },
		{ "Go on up and ring it", { agility = 2, person = { role = "rival", bond = -4 }, page = "You climbed the tower with no walls, and rang the bell at the top.", log = "You could hear it in the next district. You could also hear {lsRival}, one floor down, saying you'd won, and could you please come back now." } },
		{ "Go down and call it a draw", { charisma = 1, sanity = 1, person = { role = "rival", bond = 5 }, page = "You climbed the tower with {lsRival}. Nobody rang the bell. You both say so.", log = "You said your hands were cold. {lsRival} let go of the post one finger at a time. 'Mine too,' said {lsRival}." } },
	}),
	card("ch_race_3", "market", "Lantern Night", "Lantern Night. Whoever lights five paper lanterns first rings the bell. You've lit your fifth when you hear {lsRival}. 'No, no, no!' {lsRival}'s matches fell in a puddle. There's one lantern left, and {lsRival} is standing in front of it with nothing.", {
		{ "Share your fire", { charisma = 1, willpower = 1, person = { role = "rival", bond = 14 }, page = "On Lantern Night you shared your fire with {lsRival}.", log = "You held it still, and {lsRival} held their breath. It caught. 'I'd still have won,' said {lsRival}, 'with dry matches.'" } },
		{ "Ring the bell", { agility = 2, person = { role = "rival", bond = -4 }, page = "On Lantern Night you rang the bell.", log = "You rang it so hard that three lanterns went out. 'My matches were WET,' {lsRival} told everybody, one at a time." } },
		{ "Blow one of yours out", { sanity = 2, person = { role = "rival", bond = 4 }, page = "On Lantern Night you let {lsRival} ring the bell. {lsRival} doesn't know.", log = "'It went out!' you said. {lsRival} looked at it, and at you, for a long time. Then {lsRival} rang the bell." } },
	}),
}
