--[[
	TALE: TAP, TAP (five to eight; Tales.luau). The lights go out in the whole building, and somebody
	is crying on the other side of the wall. You look round in the dark, you knock on a wall, and a
	long time later somebody knocks back.
	How it can end: Byul gets you out of a lift, or Byul never finds out who you were.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local BYUL = T.who("Byul", "In the dark", 20, { figure = "feminine", hair = "k_ponytail_high", hairDye = "chestnut", skin = "warm", eyes = "brown", eyeShape = "round", build = "athletic", top = "uniform", topColor = "orange", bottom = "slacks", headwear = "hardhat" })

return {
	T.card({
		id = "tl_lights_1", art = "home", takesSlot = true,
		when = { minAge = 5, maxAge = 9 },
		title = "The Night the Lights Went",
		text = "Every light in the building goes out at once. The grown-ups have all gone down to the cellar to shout at the fuse box. 'Ten minutes,' they said. 'Don't touch anything.' You're {age}. It's very dark.",
		play = {
			kind = "look", most = 2, dark = true, line = "Ten minutes. You could look at two things. Quietly.",
			spots = {
				{ id = "torch", name = "The drawer", at = { -4, 0.6 }, prop = "torch", say = "There's a torch in here, under the takeaway menus. It works if you hit it. You hit it." },
				{ id = "wall", name = "The wall", at = { 4, 0.4 }, prop = "photo", say = "Somebody's crying on the other side of it. It's small crying. That's Byul, from next door. She's four." },
				{ id = "clock", name = "The clock", at = { -1.4, 0.3 }, prop = "clock", say = "It's stopped at seven minutes past eight. So now it's seven minutes past eight for ever, and nobody can send you to bed." },
				{ id = "candle", name = "The matches", at = { 1.4, 1 }, prop = "candle", say = "A candle, and one match. You remember very clearly what everybody's said about matches." },
			},
		},
		choices = {
			{ label = "Get under the table and wait", result = { willpower = 1, sanity = -2, log = "You sat under the table with a cushion on your head for ten minutes, which is a very long time when you're small. Somewhere, somebody else was having the same ten minutes.", schedule = { event = "tl_lights_3", inYears = 15 } } },
			{ label = "Knock on the wall", found = "wall", result = { charisma = 1, log = "You knocked. The crying stopped to listen.", setFlags = { "tl_lights_wall" }, trigger = "tl_lights_2" } },
			{ label = "Push the torch through her letterbox", found = { "torch", "wall" }, result = { charisma = 1, luck = 1, log = "It went through, and it landed on somebody's foot. 'Ow,' said Byul. Then the letterbox lit up. You felt your way home, and knocked on the wall to say you'd got there.", setFlags = { "tl_lights_wall", "tl_lights_torch" }, trigger = "tl_lights_2" } },
			{ label = "Light the candle", found = "candle", result = { willpower = 1, vitality = -1, log = "It burned your thumb, and then it burned beautifully. You had four whole minutes of being the bravest person in the building. Then the grown-ups came back, and you weren't.", schedule = { event = "tl_lights_3", inYears = 15 } } },
		},
	}),
	T.card({
		id = "tl_lights_2", art = "home",
		title = "The Other Side",
		text = "You can't see her, and she can't see you. There's only a wall. But you can knock on it, slowly, like somebody who isn't scared at all. And she can hear you.",
		play = { kind = "hands", how = "beat", stat = "charisma", level = 1, seconds = 8, skin = "child", line = "Knock slowly. Don't rush her.", button = "Knock", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "She knocked back", result = { charisma = 1, sanity = 3, log = "Tap, tap, tap-tap. And then, very small, from the other side: tap, tap, tap-tap. You kept it up until the lights came on. Neither of you noticed that they had.", page = "The lights went out, and you knocked on a wall till somebody stopped crying.", setFlags = { "tl_lights_code" }, schedule = { event = "tl_lights_3", inYears = 14 } } },
			{ label = "'What?' said the wall", result = { charisma = 1, sanity = 1, log = "'WHAT?' shouted Byul, through the wall. It wasn't what you'd meant. But you can't cry and shout 'what' at the same time. She shouted it eleven times.", page = "The lights went out, and you had a conversation with a wall.", setFlags = { "tl_lights_code" }, schedule = { event = "tl_lights_3", inYears = 14 } } },
			{ label = "She laughed at you", result = { luck = 1, sanity = 1, log = "It was the worst drumming in the history of the building. Somebody upstairs shouted at you to stop. On the other side of the wall, Byul was laughing so hard that she got hiccups.", page = "The lights went out, and your drumming was so bad that it cheered somebody up.", setFlags = { "tl_lights_code" }, schedule = { event = "tl_lights_3", inYears = 14 } } },
		},
	}),
	T.card({
		id = "tl_lights_3", art = "underpass", special = "turn",
		title = "Between Two Floors",
		text = "The lift stops between nine and ten, and the light goes out. You've been in here for an hour. There's a scrape above you, and a voice, and somebody in a hard hat hangs upside down through the hatch.",
		play = {
			kind = "talk", who = BYUL, start = { { "tl_lights_code", "code" }, "none" },
			nodes = {
				code = { say = "Don't move, I've got you. Are you scared? Here. I'll do what I always do.' And she knocks on the wall of the lift. Tap, tap, tap-tap.", mood = "soft", replies = {
					{ "(Knock back. Tap, tap, tap-tap.)", to = "who", warm = 3 },
					{ "'Where did you learn that?'", to = "where", warm = 1 },
					{ "'Can we just go, please?'", to = "go" },
				} },
				none = { say = "Don't move, I've got you. Are you scared of the dark? I was. The lights went once, when I was four. I cried for ten minutes, and nobody came.", mood = "calm", replies = {
					{ "'I was next door. I heard you.'", to = "sorry", warm = 1 },
					{ "'That sounds horrible.'", to = "go" },
					{ "'I was under a table.'", to = "sorry", warm = 2 },
				} },
				who = { say = "...Nobody knows that one. There's only one other person in the whole world who knows that one. You were next door.", mood = "surprised", replies = {
					{ "'You had hiccups for an hour.'", ends = 1 },
					{ "'You've got taller.'", ends = 1 },
				} },
				where = { say = "A kid next door did it, through the wall. I never found out who. I do it for everybody I get out. They all stop shaking.", mood = "smile", replies = {
					{ "'It was me, Byul.'", ends = 1 },
					{ "(Say nothing. Let it be anybody.)", ends = 2 },
				} },
				sorry = { say = "You were there? You heard me, and you didn't...", mood = "sad", replies = {
					{ "'I was little too. I'm sorry.'", ends = { { 1, 3 }, { -9, 2 } } },
					{ "'I didn't know what to do.'", ends = 3 },
				} },
				go = { say = "All right. Foot here, hand there. Don't look down. I went into this job because somebody ought to come, that's all.", mood = "resolute", replies = {
					{ "'Thank you for coming.'", ends = 2 },
					{ "'How long have you done this?'", ends = 2 },
				} },
			},
		},
		choices = {
			{ label = "She knew who you were", result = { sanity = 4, charisma = 1, addRelation = { kind = "friend", name = "Byul", age = 20, bond = 66 }, log = "She laughed until her hat fell down the shaft. It took a long time to land. Then she wrote her number on your hand. 'If you're ever stuck,' said Byul. 'Anywhere. I mean it. I've got a ladder.'", page = "The girl from the other side of the wall got you out of a lift. She'd kept your knock.", setFlags = { "tl_lights_friend", "tl_k_knock" } } },
			{ label = "She got you out", result = { vitality = 1, sanity = 1, willpower = 1, log = "She pulled you up into the light, and then she went down again for your bag. She knocked on the lift door before she left. Everybody does that, you thought. It took you until the bus to be sure that they don't.", page = "Somebody called Byul got you out of a lift. You didn't tell her who you were.", setFlags = { "tl_lights_stranger" } } },
			{ label = "You told her about the table", result = { sanity = 2, charisma = 1, addRelation = { kind = "friend", name = "Byul", age = 20, bond = 48 }, log = "She thought about it, upside down. 'You could've brought me under the table,' she said. 'Next time,' you said. 'Next time,' said Byul, and held out her hand.", page = "You told Byul that you'd heard her cry, that night. She held out her hand all the same.", setFlags = { "tl_lights_friend" } } },
		},
	}),
}
