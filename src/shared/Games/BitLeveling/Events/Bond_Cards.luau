--[[
	BONDS (BitLeveling, ORIGINAL GAME CONTENT): the cards of Bonds.luau. {bnWho} is the person,
	{bnThing} what they leave, {bnStill} what stays of what they gave, {bnOther} the next closest.
	bn = { bond, keep, next, friend, exam } lands on them (Bonds.afterChoice).
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card

return {
	-- a Bound person is gone
	card("bn_lost", "home", "What {bnWho} Left", "There's a box at your door, with your name on it in {bnWho}'s writing. You sit on the step with it till it gets dark. Inside is {bnThing}. There's a note too. 'You'll know what to do with it,' it says. You don't. Not today.", {
		{ "Keep it with you", { sanity = -2, bn = { keep = true }, page = "{bnWho} left you {bnThing}. You kept it.", log = "You carry it everywhere. People ask, and you tell them, and it takes a while, and nobody minds." }, "what they gave you stays: {bnStill}" },
		{ "Give it to {bnOther}", { charisma = 1, way = { heart = 1 }, bn = { next = 15 }, page = "{bnWho} left you {bnThing}. You gave it to {bnOther}.", log = "'Are you sure?' said {bnOther}. You weren't. You told them about {bnWho}, from the start. It was light again when you finished." }, "you grow closer to {bnOther}" },
		{ "Leave it with {bnWho}", { willpower = 3, sanity = 5, way = { nerve = 1 }, page = "{bnWho} left you {bnThing}. You took it back to them.", log = "You put it on the grass, and told {bnWho} it was theirs. It was a good talk. You did most of it." }, "you make your peace with it" },
	}, { tags = { "people" } }),
	-- somebody you let go quiet
	card("bn_away", "home", "The Phone's Been Quiet", "You find {bnWho}'s coat on the back of your door. They left it here the last time. You count on your fingers when that was. You run out of fingers. {bnWho} used to ring every Sunday. When did they stop?", {
		{ "Take the coat round. Now", { sanity = 3, way = { heart = 1 }, loop = { work = -4 }, bn = { bond = 16 }, page = "You took {bnWho}'s coat round, years late.", log = "'It's June,' said {bnWho}, and put it on. You stood in the doorway for an hour, being shouted at, very kindly." }, "costs you a day's work" },
		{ "Post it, with a letter in the pocket", { charisma = 1, way = { word = 1 }, bn = { bond = 7 }, page = "You posted {bnWho}'s coat back, with a letter in the pocket.", log = "It took {bnWho} three weeks to find the letter. They'd thought the pocket felt funny. They rang on the Sunday." } },
		{ "Keep the coat", { willpower = 1, sanity = -3, way = { heart = -1 }, bn = { bond = -12 }, page = "You kept {bnWho}'s coat, and never rang.", log = "It's a good coat. It fits you. You wear it when it rains, and you don't walk past their street." } },
	}, { tags = { "people" } }),
	-- somebody who trusts you says it was them
	card("bn_cover", "office", "It Was Me", "You overslept, and a whole team stood in the rain for two hours. In the boss's room {bnWho} is there before you. 'It was me,' {bnWho} is saying. 'I gave them the wrong time.' It wasn't. {bnWho} doesn't even work here.", {
		{ "'No. It was me.'", { charisma = 1, way = { word = 1 }, loop = { work = -5 }, bn = { bond = 6 }, page = "{bnWho} took the blame for you. You took it back.", log = "The boss looked from one of you to the other. 'Who are you?' he asked {bnWho}. You were both sent home. You had chips." }, "the boss won't forget it" },
		{ "Let {bnWho} have it", { money = 3, way = { word = -1 }, loop = { work = 6 }, bn = { bond = -14 }, page = "{bnWho} took the blame for you, and you let them.", log = "You got the bonus. {bnWho} said it was nothing, and it was nothing, and they said so again, and went home early." }, "the bonus, and what it costs" },
		{ "Say nothing. Pay {bnWho} back in dinners", { money = -2, sanity = 2, way = { heart = 1 }, bn = { bond = 9 }, page = "{bnWho} took the blame for you. You paid in dinners.", log = "Eleven dinners, by {bnWho}'s count. You made it nine. You've stopped arguing, and you've stopped oversleeping." } },
	}, { tags = { "people" } }),
	-- somebody who trusts you opens the trial
	card("bn_trial", "hunter_office", "A Chair In The Corridor", "{bnWho} has been sitting outside the examiners' room since seven, with a flask. 'They'll look at you again,' says {bnWho}. 'I said I'd sit here till they did.' There's a clipboard on the next chair. It's got your name on it.", {
		{ "Sign it", { willpower = 1, way = { nerve = 1 }, bn = { exam = true, bond = 4 }, page = "{bnWho} sat outside the examiners' door till they said yes. You signed.", log = "'Took you long enough,' said {bnWho}, about you, or the examiners. The flask was empty. It had been empty since eight." }, "your next rank exam: sooner, and easier" },
		{ "'Teach me first. Then I'll sign.'", { strength = 2, intelligence = 2, way = { word = 1 }, bn = { bond = 8 }, page = "{bnWho} got you an exam. You asked to be taught first.", log = "You trained in the corridor till a man came with a mop. {bnWho} says that you hold your breath. You do. You did." } },
		{ "Write {bnOther}'s name on it", { charisma = 2, way = { heart = 1 }, bn = { next = 14, bond = -4 }, page = "{bnWho} got you an exam. You gave it to {bnOther}.", log = "{bnWho} read the clipboard twice. 'Seven o'clock,' they said. 'I've been here since seven.' Then they laughed, in the end." }, "you grow closer to {bnOther}" },
	}, { gate = true, tags = { "hunter", "people" } }),
	-- a rival who is close to you
	card("bn_rival", "gate_street", "Two Behind", "{bnWho} is leaning on your gate with two coffees. You've been trying to beat each other for {bnYears}. 'I worked it out,' says {bnWho}. 'If I'd been any good at letting you lose, I'd have no one to talk to.' One of the coffees is yours. It's cold.", {
		{ "Drink it. Call it even", { sanity = 4, way = { heart = 1 }, bn = { bond = 10, friend = true }, page = "You and {bnWho}, your rival, called it even.", log = "It was the worst coffee you've ever had. You told {bnWho} so. 'I know,' they said. 'I've been holding it for an hour.'" }, "they're your friend after this" },
		{ "'You're two behind. Come on.'", { strength = 1, agility = 2, way = { nerve = 1 }, bn = { bond = 6 }, page = "{bnWho} came to make peace. You raced them to the bridge.", log = "They won. They'd been wearing running shoes the whole time, under a long coat. You're one ahead now. You're counting." } },
		{ "'Go home, {bnWho}.'", { willpower = 2, way = { heart = -1 }, bn = { bond = -20 }, page = "{bnWho} came to make peace. You sent them home.", log = "{bnWho} put your cup down on the wall, very carefully, and went. It was still there in the morning, with ice on it." } },
	}, { tags = { "people" } }),
}
