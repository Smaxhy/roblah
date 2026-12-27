--[[
	TALE: SALT (whoever was on Saltwind Island at its end: server/HunterLive/IslandLast puts the first
	card into their next year; never dealt by itself). A year to the day after it, Captain Ros is at
	the door with a biscuit tin. Who is in the boat, and what lies on top of the salt, is what the crew
	did out there (flags isle_sw_birk, isle_sw_min, isle_sw_both). And twelve years on, thirty children:
	one of them has grown up and counts your shoes, or none of them has grown a day.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))
local CAST = require(script.Parent.Parent:WaitForChild("IslandStory")).ARC.saltwind.cast

local ROS = T.who("Captain Ros", "Sails the Tern", 51, CAST.ros.look)

-- what she says: a, her son is still out there; b, he's down in the boat; and in the tin (_m) Min's drawing or
-- (_n) one of the class's lamps
local TALK: { [string]: any } = {}
for _, tin in { "_m", "_n" } do
	TALK["a" .. tin] = { say = "Birk's still out there, on the reef, in the glass. Asleep, the doctor says. Not gone. I put a lamp out on the pier for him, every night. He always forgets his key.", mood = "soft", replies = {
		{ "'What's he like?'", to = "a2" .. tin, warm = 1 },
		{ "'I should have gone to the reef first.'", to = "a3" .. tin },
	} }
	TALK["a2" .. tin] = { say = "He's seasick. On a boat. My own boy. He'd like to be a baker. He's terrible at it, and we eat every crumb.", mood = "soft", replies = {
		{ "'Then he'll be hungry when he wakes up.'", to = "c" .. tin, warm = 1 },
		{ "(Look at the tin.)", to = "c" .. tin },
	} }
	TALK["a3" .. tin] = { say = "You can't be on both sides of an island. I've tried it, and I've got the boat for it. Don't you carry that about. It's heavy, and it isn't yours.", mood = "stern", replies = {
		{ "'I still think about it.'", to = "c" .. tin, warm = 1 },
		{ "(Look at the tin.)", to = "c" .. tin },
	} }
	TALK["b" .. tin] = { say = "Birk's down in the boat. He won't come up. He's been sick twice, and it's a river.", mood = "smile", replies = {
		{ "'Tell him thanks for the bang.'", to = "c" .. tin, warm = 1 },
		{ "'How is he, really?'", to = "b2" .. tin, warm = 1 },
	} }
	TALK["b2" .. tin] = { say = "He wakes up at four. So I wake up at four, and we have toast. It isn't bad, four o'clock. I'd recommend the toast.", mood = "soft", replies = {
		{ "'I wake up at four as well.'", to = "c" .. tin, warm = 1 },
		{ "(Look at the tin.)", to = "c" .. tin },
	} }
	TALK["c" .. tin] = { say = "Anyway. It's from the island. It's salt. It's only salt. Everybody who's back put some in. And there's something on top.", mood = "shy", replies = {
		{ "(Take the rubber band off.)", to = "tin" .. tin },
		{ if tin == "_m" then "'Is Min still counting things?'" else "'Is there any news of the class?'", to = "tin" .. tin, warm = 1 },
	} }
end
TALK.tin_m = { say = "That's by Min. It's all thirty of them, up on the roof. The enormous one's you. She's very good at counting. She isn't very good at sizes.", mood = "smile", replies = {
	{ "(Look at it for a long time.)", ends = 1 },
	{ "'What am I meant to do with the salt?'", ends = 2 },
} }
TALK.tin_n = { say = "It's one of their paper lamps. We go over on Sundays, with a torch, and we knock on the glass, so they know. I thought somebody here ought to have one.", mood = "sad", replies = {
	{ "'I'll put it in the window.'", ends = 3 },
	{ "'Put it out on the pier, next to yours.'", ends = 4 },
} }

return {
	T.card({
		id = "tl_salt_1", art = "home", special = "turn",
		when = { flags = { "isle_sw" } },
		title = "A Tin of Salt",
		text = "There's sand on your doormat. In the sand there's a pair of boots, and in the boots there's Captain Ros. It's a year to the day since Saltwind. She's got a biscuit tin under her arm, with a rubber band round it. She won't come in. If she sits down, she says, she'll stay.",
		play = {
			kind = "talk", who = ROS, start = { { "isle_sw_both", "b_m" }, { "isle_sw_birk", "b_n" }, { "isle_sw_min", "a_m" }, "a_n" },
			nodes = TALK,
		},
		choices = {
			{ label = "Hang the drawing up", result = { sanity = 4, charisma = 1, log = "It's by your door now, next to your licence. People who visit always ask about the licence. You always tell them about the drawing. It's thirty small people on a roof, and one enormous one, with your hair.", page = "There's a drawing by your door of thirty people on a roof, and one enormous one. That's you.", setFlags = { "tl_k_salt" }, schedule = { event = "tl_salt_2", inYears = 12 } } },
			{ label = "Put the salt on your chips", result = { sanity = 3, vitality = 1, log = "'It isn't a prize,' said Ros. 'It's for chips.' It took you a whole month to dare. Then you did, and there it all was: the wind, and the bell, and the boat. They were the best chips that you've ever had.", page = "A year after Saltwind, the captain brought you a tin of salt. You put it on your chips.", setFlags = { "tl_k_salt" }, schedule = { event = "tl_salt_2", inYears = 12 } } },
			{ label = "The lamp goes in the window", result = { sanity = 3, willpower = 1, log = "You light it once a year, on the day. The first time there was only yours. Then the woman across the road asked what it was for, and you told her. This year you counted eleven, all the way down the street.", page = "There's a paper lamp in your window, once a year. This year you counted eleven down the street.", setFlags = { "tl_k_salt" }, schedule = { event = "tl_salt_3", inYears = 12 } } },
			{ label = "The lamp goes on the pier", result = { sanity = 2, willpower = 2, log = "'They'll want to see where they're going,' you said. Ros didn't say anything. She went off down the road with the lamp held out in front of her, as if it was lit. She'd left you the salt.", page = "You kept the salt. The lamp stands on a pier, for thirty people who'll want to see where they're going.", setFlags = { "tl_k_salt" }, schedule = { event = "tl_salt_3", inYears = 12 } } },
		},
	}),
	T.card({
		id = "tl_salt_2", art = "hall",
		when = { flags = { "isle_sw_min" } },
		title = "Nine Shoes",
		text = "A tall young woman in a yellow hoodie is standing in your hall. She's looking at the floor, and her lips are moving. 'Nine shoes,' says Min. 'Where's the other one?' She's the teacher on Saltwind now. School opens again on Monday, and she wants you there.",
		choices = {
			{ label = "Go, and ring the bell", result = { sanity = 5, charisma = 1, log = "You rang it on Monday, at nine. Thirty-one children came up the hill, and one of them was late. Miss Maud sat right at the back, in her coat. She looked at her watch. You'd been four seconds early.", page = "You rang the school bell on Saltwind, on its first day back. You were four seconds early." } },
			{ label = "Find the other shoe first", result = { sanity = 4, intelligence = 1, log = "It was under the cooker, and it took you both an hour. 'I didn't count the wasps, that day,' said Min, on her knees. 'I counted who was coming up the stairs for us.' She held up the shoe. 'One,' she said.", page = "Min told you what she'd counted, up on that roof. It was the people coming to get them. One." } },
			{ label = "'I'd only cry.'", result = { sanity = 3, willpower = -1, log = "Min thought about it. 'That's all right,' she said. 'On the first day, most of them do.' So on Monday at nine she rang you up, and she held the telephone out of the window. You could hear it perfectly.", page = "Min held the telephone out of the window at nine o'clock, so you could hear the school bell." } },
		},
	}),
	T.card({
		id = "tl_salt_3", art = "night", special = "turn",
		when = { flags = { "isle_sw" }, notFlags = { "isle_sw_min" } },
		title = "Are We Late?",
		text = "The telephone rings at six in the morning. It's the harbour. In the night the glass on the mountain came open, all by itself, like a flower. Some children have walked down to the pier in their school things. They'd like to know if they're late.",
		choices = {
			{ label = "Go, and count them", result = { sanity = 6, charisma = 1, log = "They hadn't grown a day. A small girl in a yellow hoodie was going along the row with her finger out. 'Twenty-nine. Thirty,' said Min. Then she looked up at you, for quite a while. 'You've got old,' she said. 'Did we miss anything?'", page = "Twelve years late, thirty children walked down to the pier, and asked you if they'd missed anything." } },
			{ label = "Ring everybody who's waited", result = { sanity = 5, willpower = 1, log = "It took forty-one calls, and you didn't sit down once. Nobody asked who you were. Nobody said a word. All you could hear at the other end, every time, was somebody looking for their shoes.", page = "You made forty-one telephone calls before breakfast. At the other end, everybody was looking for their shoes." } },
			{ label = "Bring breakfast", result = { sanity = 5, money = -1, vitality = 1, log = "You bought all the bread that there was in the street. It wasn't enough. They'd last had something to eat twelve years ago. 'Is it still Tuesday?' somebody asked, with their mouth full. You said that it was near enough.", page = "Thirty children came back from Saltwind after twelve years. You brought them breakfast." } },
		},
	}),
}
