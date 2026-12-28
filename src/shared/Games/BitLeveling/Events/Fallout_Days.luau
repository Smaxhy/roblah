--[[
	WHAT IT DOES TO EVERYBODY'S DAYS (BitLeveling, ORIGINAL GAME CONTENT): the cards of Fallout.luau
	that need no deed of yours (fo_d_...). A Gate broke in your streets, or the city is uneasy or in chaos,
	and this is what a day is like then: a class with eleven children in it, a curfew, one egg each. And
	the first night it's quiet again. FalloutData.DAYS says when and at what age, FalloutData.AFTER what an
	answer does. Each comes once in a life, every other year at most, and ends by saying why it's like
	that: {foWhy}.

	{foNear} is somebody of yours (fo_d_cases).
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))

local out = {}
local function card(id: string, special: string?, art: string, title: string, text: string, choices: { any })
	local e = K.card(id, art, title, text .. " {foWhy}", choices, { notFlags = { "world_rewritten" } })
	e.special = special
	table.insert(out, e)
end

-- ── while you're small ──
card("fo_d_desks", nil, "school", "Eleven Children", "There are thirty desks in your class, and eleven children. The others have gone to stay with an aunt somewhere quiet. The teacher reads out every name all the same, and waits after each one.", {
	{ "Answer for the ones who aren't there", { charisma = 2, sanity = 2, way = { heart = 1 }, page = "You answered the register for nineteen children who'd gone away.", log = "'Here,' you said, nineteen times, in nineteen voices. By the fourth she had to look out of the window for a bit. In spring, when they came back, she told every one of them what they'd said." } },
	{ "Feed the class hamster", { vitality = 1, intelligence = 1, page = "You fed the class hamster for nineteen other children.", log = "It was somebody's turn, and somebody was at an aunt's. So you did that turn, and the next, and all the rest. By spring the hamster couldn't get into its wheel." } },
	{ "'When are we going?'", { intelligence = 1, sanity = -1, way = { nerve = 1 }, page = "You asked when you'd be going away too. You weren't.", log = "'We're not,' they said at home. 'Somebody has to be here when everyone gets back.' It was the first time anybody had said it out loud. After that it was true." } },
})
card("fo_d_bag", nil, "home", "The Bag By The Door", "Everybody sleeps with their shoes by the door now. There's a bag, too: water, a torch, and a packet of biscuits. Nobody may open the bag. You know exactly which biscuits they are.", {
	{ "Eat just one", { agility = 1, sanity = 1, page = "You ate one biscuit out of the bag by the door.", log = "You turned the packet round so that it didn't show. When the bell went for real, you all sat on the stairs and had one each, and there was one short. 'I'm not hungry,' you said. It was a long night." } },
	{ "Put your bear in the bag", { sanity = 3, way = { heart = 1 }, page = "You put your bear in the bag by the door.", log = "Nobody said anything. But when you looked again, somebody had taken out a bottle of water to make room, and his head was sticking out so that he could breathe." } },
	{ "Practise the shoes in the dark", { agility = 2, page = "You could put both shoes on in the dark in four seconds.", log = "Four seconds, both feet, no light. The whole landing heard about it. An old man from number six came down in his socks and asked if you gave lessons." } },
})
card("fo_d_curfew", nil, "street", "Twenty Minutes To Go", "At nine a car goes round with a loudspeaker, and every door shuts. It's four minutes to. You're across the road at a friend's, and the film has twenty minutes to go.", {
	{ "Run home", { agility = 2, page = "You ran home after nine, with a siren behind you.", log = "You ran. The loudspeaker said your name. It was your neighbour's cousin at the wheel, and he put the siren on for you, all the way to your own front door." } },
	{ "Stay the night", { charisma = 1, sanity = 2, page = "The curfew shut you in at a friend's, with seven other people.", log = "There were eight of you in one room, in a row, like spoons. You can't remember how the film ended. You remember all the rest of it." } },
	{ "Watch the end from your own window", { intelligence = 1, sanity = 2, way = { heart = 1 }, page = "You watched the end of a film through two windows.", log = "They turned the screen round to face the street, and held up what everybody said on bits of card. One of them was spelled wrong. It was the best part of the film." } },
})
card("fo_d_exam", nil, "hall", "Question Nine", "The big exam is in the shelter under the station this year: two hundred desks and one clock. Halfway through question nine the lights go out. 'Carry on,' says somebody in the dark, who may not be a teacher.", {
	{ "Carry on writing", { intelligence = 2, page = "You wrote half an exam in the dark.", log = "You wrote two pages. When the light came back, one was on top of the other, and the last line was on the desk. They marked it all the same. 'Clear,' it says at the bottom, 'once you turn it round.'" } },
	{ "Hum something", { charisma = 2, sanity = 2, page = "You started two hundred people humming, in the dark, in an exam.", log = "It was only because it was so quiet. By the second verse it was two hundred people. The teacher wrote down: 'Disturbance, four minutes.' And then, smaller: 'In tune.'" } },
	{ "Feel for the next desk", { sanity = 3, way = { heart = 1 }, page = "You held somebody's hand in the dark, during question nine.", log = "There was a hand there, looking for one. You held on. Then the lights came back, and it was the biggest boy in the school. You've never told anybody. He always holds the door for you." } },
})

-- ── when you're grown ──
card("fo_d_eggs", nil, "market", "One Each", "There's a sign on the eggs: ONE EACH. It doesn't say one what. The woman in front of you has eleven people at home. She's asking the boy at the till, very politely, whether it could mean a box.", {
	{ "Give her your box", { charisma = 1, sanity = 3, way = { heart = 1 }, page = "You gave your eggs to a woman with eleven people at home.", log = "So did the man behind you, and then the whole queue did. She had so many that she had to come back and hand some out. It took her all afternoon. You got two." } },
	{ "'It means one egg.'", { sanity = -3, way = { heart = -1 }, page = "You told a woman with eleven people at home that it meant one egg.", log = "'I see,' she said, and bought one egg. The boy had to open a box for it. He found it a little bag. You've thought about that egg a good deal since." } },
	{ "Buy a dozen from the man outside", { money = -1, sanity = -1, page = "You bought eggs from a man with a lot of pockets.", log = "He had a dozen, in a coat with a lot of pockets, for what a chair costs. You carried them home like a baby. Four of them were hard-boiled." } },
})
card("fo_d_watch", nil, "street", "Number Nine", "Your street has a list now: two people a night on the corner, with a whistle and a flask. Tonight it's you and the man from number nine. You haven't spoken since the thing with the hedge.", {
	{ "Bring cake", { charisma = 2, sanity = 2, page = "You and the man from number nine made it up, on the corner, at midnight.", log = "Nobody said a word till midnight. Then he said, 'It was a good hedge.' 'It was,' you said. You do every Tuesday together now. Nobody has ever had to blow the whistle." } },
	{ "Walk the street till morning", { vitality = 2, page = "You walked up and down your street all night, so that it could sleep.", log = "You walked, and he stood. By four you'd met every cat. When you came by again, he'd moved your chair round, out of the wind. He never said he had." } },
	{ "Swap your night", { sanity = -2, page = "You swapped your night on the street watch.", log = "You see them out there on Tuesdays, your swap and number nine, with the flask, crying with laughter. You still don't know what about." } },
})
card("fo_d_lift", nil, "home", "Goodbye, Lift", "The family downstairs is moving somewhere quieter. The van's full, and the engine's on. The smallest one won't get in. She hasn't said goodbye to the lift.", {
	{ "Ride it with her", { sanity = 4, way = { heart = 1 }, page = "You rode the lift with a small girl, so that she could say goodbye to it.", log = "You did every floor. She said goodbye to each of them, and to the button that sticks. It still stops at four, where she used to live. You always say hello for her." } },
	{ "Offer to buy their table", { money = -1, charisma = 1, sanity = 1, page = "You kept a table for the family downstairs till they came home.", log = "They'd only take half of what it was worth. There's a horse drawn on it, underneath. Two winters later they came home, and you carried it down again. There were two horses by then." } },
	{ "'I'd go too, if I could.'", { sanity = -3, page = "The family downstairs offered you a place in their van.", log = "'Then come,' said the father. 'There's room.' He meant it. He held the door for quite a long time. In the end it was the smallest one who shut it." } },
})
card("fo_d_cases", "family", "home", "Two Suitcases", "{foNearC} has packed two suitcases and put them in the hall. One of them is yours. 'Only till it's over,' says {foNearF}. The train goes at six.", {
	{ "See {foNearF} off at the station", { sanity = -2, way = { heart = 1 }, page = "You sent {foNear} away on the six o'clock train, till it was over.", log = "You waved till there was nothing left to wave at. {foNearF} rings every night at eight, to hear that you've eaten. By then, you have. Whatever breaks here now, {foNearF} isn't in it." } },
	{ "'Stay. I'll look after you.'", { sanity = 2, way = { word = 1 }, page = "You asked {foNear} to stay, and said you'd look after everything.", log = "{foNearF} unpacked one of them, and left the other in the hall, just in case. You walk round it every morning. Nobody has ever moved it." } },
	{ "Take the train together", { vitality = 2, sanity = 3, money = -2, way = { nerve = -1 }, page = "You went away with {foNear} for three weeks, and came back.", log = "There was a pond. You slept nine hours a night, and you both felt terrible about it. After three weeks you came home, on the same train as half your street." } },
})

-- ── the night it's over ──
card("fo_d_quiet", "wonder", "street", "Nobody Can Sleep", "There hasn't been a siren for a month. It's two in the morning, and nobody can sleep for the quiet. The whole street's out on its front steps in pyjamas, listening to nothing.", {
	{ "Make tea for everybody", { charisma = 1, sanity = 4, way = { heart = 1 }, page = "The first quiet night, you made tea for a whole street in its pyjamas.", log = "You used all your cups, and then the vases. Somebody brought a cake they'd been keeping for something. 'For what?' you asked. They looked down the street, and up it. 'This, I think,' they said." } },
	{ "Just listen", { sanity = 5, page = "The first quiet night, you sat on the step and listened to it.", log = "You could hear a fridge. You could hear somebody's clock, and somebody else's, one second behind. Then, a long way off, a train. Everybody clapped." } },
	{ "Fetch a football", { vitality = 1, agility = 1, sanity = 3, page = "The first quiet night, your street played football in its slippers till it was light.", log = "It was nineteen against twenty-four, in slippers. A lady of eighty went in goal, and nobody got anything past her. It was light before anybody thought to ask the score." } },
})

return out
