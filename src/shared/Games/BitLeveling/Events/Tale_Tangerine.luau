--[[
	TALE: TANGERINES (whoever was on Jeju at its end: server/HunterLive/IslandLast puts the first card into their
	next year; never dealt by itself). A year to the day after it, Granny Oh sits on your stairs, on a crate of
	tangerines. There are holes in the crate, or there's one place in it that nobody has filled: what the crew did
	up there in the ash (flags isle_jj_boram, isle_jj_both; isle_jj_sixth for him who walked). And ten years on, a
	small bell comes down the road.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))
local CAST = require(script.Parent.Parent:WaitForChild("IslandStory")).ARC.jeju.cast

local OH = T.who("Granny Oh", "Dives off Jeju", 78, CAST.oh.look)

local TALK: { [string]: any } = {}
-- (_b: the girl and her pony are both home; _g: only the girl; _n: neither)
for _, k in { "_b", "_g", "_n" } do
	local he = "'How's the sixth one?'"
	TALK["a" .. k] = { say = "A hundred and nine stairs. I counted. I've been seventy-eight since Tuesday, and I've brought you fifty tangerines. Don't get up. ...I see. You haven't sat down yet. Sit down.", mood = "stern", replies = {
		{ "(Sit down next to her.)", to = "b" .. k, warm = 1 },
		{ he, to = "six" .. k, warm = 1, requires = { flags = { "isle_jj_sixth" } } },
		{ "'Is it still growling?'", to = "sleep" .. k },
	} }
	TALK["six" .. k] = { say = "He's got a mouth now. Ko did it. It's a bit crooked, so he looks as if he knows something. The birds sit on his hat. He's never once moved while they're on it.", mood = "smile", replies = {
		{ "'I hid behind him. All of us did.'", to = "b" .. k, warm = 1 },
		{ "(Look at the crate.)", to = "b" .. k },
	} }
	TALK["sleep" .. k] = { say = "It snores. It's a big old thing, and it had a bad dream. I go up on Sundays and give it a talking-to, and then I eat my lunch.", mood = "smile", replies = {
		{ "'Isn't it a long way up?'", to = "b" .. k, warm = 1 },
		{ "(Look at the crate.)", to = "b" .. k },
	} }
end
TALK.b_b = { say = "There are holes in that crate, yes. I didn't make them. I said, you're staying at home. I said it twice. And then, on the ferry, the tangerines sneezed.", mood = "stern", replies = {
	{ "(Knock on the lid.)", to = "c_b", warm = 1 },
	{ "'Hello, Boram.'", to = "c_b", warm = 1 },
} }
TALK.c_b = { say = "'It's me,' says the crate. 'I left a note.' Two hands come out, and then a scarf. 'Cloud's downstairs. He doesn't do stairs. He's eaten your doormat. He's only a bit sorry.'", mood = "smile", replies = {
	{ "'There's a park round the corner.'", ends = 1 },
	{ "'Nobody's had lunch yet.'", ends = 2 },
} }
TALK.b_g = { say = "The girl sent them. She picked them all herself. She'd have come, but somebody has to be at home. She puts one out on the wall every night, for him, and in the morning it's gone.", mood = "soft", replies = {
	{ "'It could be a bird.'", to = "c_g" },
	{ "'I should have gone slower, with both of them.'", to = "c_g", warm = 1 },
} }
TALK.c_g = { say = "It could be a bird. I haven't told her that, and nor will you. She's alive, and she's cross, and she's grown out of her boots. You did that. There. That's from her, on top.", mood = "soft", replies = {
	{ "(It's a small brass bell.)", ends = 3 },
	{ "'What does she want me to do with it?'", ends = 3, warm = 1 },
} }
TALK.b_n = { say = "There are fifty, and there's room for fifty-one. That's Boram's place. The gray's still up there on the pasture, one patch of it, no bigger than a school. It won't blow away.", mood = "sad", replies = {
	{ "'Has anybody been in?'", to = "c_n", warm = 1 },
	{ "(Say nothing. Hold her hand.)", to = "c_n", warm = 1 },
} }
TALK.c_n = { say = "Everybody's been in. You go in one side, and you come out of the other. But at night, if there isn't any wind, you can hear his bell. It's not a sad bell. It's a walking bell. So we wait.", mood = "soft", replies = {
	{ "'Ponies know the way.'", ends = 4, warm = 1 },
	{ "'I'll wait as well.'", ends = 4 },
} }

return {
	T.card({
		id = "tl_tangerine_1", art = "home", special = "turn",
		when = { flags = { "isle_jj" } },
		title = "Fifty Tangerines",
		text = "There's an old woman asleep on your stairs. She's got diving goggles on her head, and she's sitting on a wooden crate that smells of oranges. It's a year to the day since Jeju. 'I'm not asleep,' says Granny Oh. 'I'm looking at the inside of my eyes.'",
		play = {
			kind = "talk", who = OH, start = { { "isle_jj_both", "a_b" }, { "isle_jj_boram", "a_g" }, "a_n" },
			nodes = TALK,
		},
		choices = {
			{ label = "Take them all to the park", result = { sanity = 5, charisma = 1, log = "There's a sign in that park. It says no dogs, no bicycles and no ball games. It doesn't say anything about ponies. By three o'clock half the street was there, and Cloud had learned what an ice cream is.", page = "A pony from Jeju spent the afternoon in the park round the corner. There wasn't a sign against it.", setFlags = { "tl_k_tangerine" }, schedule = { event = "tl_tangerine_2", inYears = 10 } } },
			{ label = "Cook for everybody", result = { sanity = 4, vitality = 1, log = "Boram ate four bowls. Granny Oh told you what was wrong with the soup, and then she had three. When they'd gone, there were fifty tangerines on your table, and a note. 'Sorry,' it said, on both sides.", page = "Granny Oh told you what was wrong with your soup, and had three bowls of it.", setFlags = { "tl_k_tangerine" }, schedule = { event = "tl_tangerine_2", inYears = 10 } } },
			{ label = "Hang the bell by the window", result = { sanity = 3, willpower = 1, log = "It's the other half of a pair. He's got the first one on. If there's any wind at all it rings, and you look up, every time. You've stopped feeling silly about it. You put out a tangerine as well.", page = "There's a small brass bell in your window. It's half of a pair. The other half's still out walking.", setFlags = { "tl_k_tangerine" }, schedule = { event = "tl_tangerine_3", inYears = 10 } } },
			{ label = "Plant the fifty-first", result = { sanity = 3, willpower = 1, log = "You ate the fifty between you, on the stairs, and you kept one seed. It's in a pot on your roof. You wrote her name on the pot, so that nobody else would eat what comes out of it. It's got two leaves already.", page = "There's a tangerine tree in a pot on your roof. It's got Boram's name on it. It's waiting for her.", setFlags = { "tl_k_tangerine" }, schedule = { event = "tl_tangerine_4", inYears = 10 } } },
		},
	}),
	T.card({
		id = "tl_tangerine_2", art = "hall",
		when = { flags = { "isle_jj_both" } },
		title = "This Way Up",
		text = "There's another crate on your doorstep. THIS WAY UP, it says, on the bottom. There are holes in it. Behind it stands a tall young vet in a red coat, holding a note up in front of her face. 'He's called Doormat,' says the note. 'He's Cloud's. He's three weeks old. Say hello.'",
		choices = {
			{ label = "Say hello to Doormat", result = { sanity = 5, charisma = 1, log = "He came out backwards, and he fell over your shoes, and then he fell over his own. 'Cloud's too old for ferries,' said Boram. 'He sends his love. He sends half of it. He ate the other half.'", page = "You've met Cloud's son. He's called Doormat. He fell over your shoes, and then he fell over his own." } },
			{ label = "'You left a note at home?'", result = { sanity = 4, intelligence = 1, log = "'I'm twenty-two,' said Boram. Then she went a bit red. 'Yes,' she said. 'On both sides.' She'd had one of yours in her pocket the whole time, the ferry ticket, from that day. You'd held it for her in the ash.", page = "Boram's a vet now. She's twenty-two, and she still leaves a note when she goes out." } },
			{ label = "Climb into the crate", result = { sanity = 5, willpower = -1, log = "It was a tight fit. 'I was in here for four hours,' said Boram, through a hole. 'I thought, if I'm quiet, nobody'll send me back. And nobody did. You held the lid open. You said, well, come on, then.'", page = "You sat in a crate with a very small pony, and somebody told you what you'd once said. 'Well, come on, then.'" } },
		},
	}),
	T.card({
		id = "tl_tangerine_3", art = "night", special = "turn",
		when = { flags = { "isle_jj_boram" }, notFlags = { "isle_jj_both" } },
		title = "Hooves",
		text = "The telephone rings at five in the morning. There's only somebody breathing, very fast. And then, far behind that, on a road, in the dark, there are hooves. 'Can you hear it?' whispers Boram. 'He's stopped. He doesn't know which way.' You take your small brass bell down from the window.",
		play = { kind = "hands", how = "beat", stat = "charisma", level = 1, seconds = 8, skin = "child", line = "Ring it into the telephone, the way he walks.", button = "Ring", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "A second bell answered", result = { sanity = 6, charisma = 1, log = "They're a pair, you see. You rang, and he rang, and every time it was a little nearer. Then you heard somebody of twenty-one tell a pony that he was LATE, and that he was in so much trouble.", page = "You rang a bell down the telephone at five in the morning, and on Jeju another one came home." } },
			{ label = "The hooves went on again", result = { sanity = 5, willpower = 1, log = "It wasn't quite the way he walks. But he's a polite pony, and he came to see who was ringing it so badly. You heard the gate. You heard nothing, for quite a while. 'He's eating my scarf,' said Boram.", page = "Ten years late, a small gray pony walked home on Jeju. You heard him come in, down the telephone." } },
			{ label = "You dropped the bell", result = { sanity = 4, intelligence = 1, log = "It went off like a tray of spoons. There was a silence, and then a very fast clip-clop: he'd never heard anything so interesting. 'You NEVER thought it was a bird,' said Boram. She'd put out three thousand, six hundred and fifty-two tangerines.", page = "Boram put out a tangerine every night for ten years. It was never a bird." } },
		},
	}),
	T.card({
		id = "tl_tangerine_4", art = "night", special = "turn",
		when = { flags = { "isle_jj" }, notFlags = { "isle_jj_boram" } },
		title = "Ponies Know the Way",
		text = "It's Granny Oh, on the telephone. She's eighty-eight, and she's shouting. 'It's lifting! The gray! Come and LOOK at it!' You can't, of course. You're four hundred miles away. So she tells you. There's grass. There's a gate. There's a bell. 'Oh,' says Granny Oh, in quite a different voice. 'Oh, there you are.'",
		choices = {
			{ label = "'Let me talk to her!'", result = { sanity = 6, charisma = 1, log = "'Hello?' said a small voice. 'We only went round twice. It was foggy. Am I in trouble?' She's still eleven. She'd saved you half a tangerine, from that day, and it was still good.", page = "Boram and Cloud came out of the gray after ten years. They'd only been round twice, she said." } },
			{ label = "Take her the tree", result = { sanity = 6, vitality = 1, log = "You carried it onto the ferry in its pot, and everybody looked. It's as tall as you are now. Boram read her name on it for a long time. 'I've never had a tree,' she said. Behind her, very quietly, Cloud ate a branch.", page = "You carried a tangerine tree to Jeju in its pot, and gave it to the girl whose name was on it." } },
			{ label = "Sit down on the stairs", result = { sanity = 5, willpower = 1, log = "You sat on the stairs, in the place where Granny Oh had sat. You could hear them all, down the telephone, forgetting that you were there. Somebody was crying, and somebody was cross, and somebody was eating. It was wonderful.", page = "You sat on your stairs and listened to an island being happy. They forgot to hang up. You didn't mind." } },
		},
	}),
}
