--[[
	NOBODY'S NUMBER (BitLeveling, ORIGINAL GAME CONTENT): the cards of the Measure's fifth and last act, from the
	last morning to the three endings, the year after each, and what the next life finds on the plaza's wall.
	Games/BitLeveling/MeasureEnd says who gets them and when. They never come up by themselves (weight 0), and
	nothing deals them while MeasureEnd.LIVE is false.
]]
local function go(story: string, label: string, hint: string, base: number, win: any, lose: string, fled: string): any
	return {
		label = label, hint = hint, go = true, story = story,
		halls = { "halls_s" }, stageName = "the Measure's own", battle = "measure_end",
		clash = { stat = "strength", foe = "The Measure", enemy = "gate_s", coins = 6, base = base, coinPower = 14, fight = true, fixed = true, boss = true },
		win = win, lose = { log = lose }, fled = { log = fled },
	}
end

return {
	{
		id = "te_morning",
		title = "They Are Going Down",
		text = "The numbers are back. They're over every head in the street, thin and white, and this time you don't have to look at them for long to see it. The baker is a 9. The baker is an 8. All the way up the stair in the sky, behind the door with no handle, somebody is counting out loud, and it's nearly at nought.",
		art = "street", weight = 0, once = true, special = "story", tags = { "gate" },
		choices = {
			{
				label = "Ask everybody to come",
				hint = "All of them, on the stair. At the very end they fill your Reign twice as fast.",
				result = { setFlags = { "te_all" }, charisma = { 2, 4 }, log = "You asked the baker first. By noon there was a queue across the plaza. Nobody could set foot on that stair without a crown, everybody knew that. They all went and tried anyway. It held." },
			},
			{
				label = "Only the ones who've been in there with you",
				hint = "They know what it takes. A gray move comes back sooner.",
				result = { setFlags = { "te_few" }, willpower = { 2, 4 }, log = "It wasn't a long list. Every one of them had their boots on already. 'We weren't waiting for you to ask,' they said. They had been waiting for you to ask." },
			},
			{
				label = "Go up before anybody's awake",
				hint = "It only knows about you, then. The numbers it calls are smaller.",
				result = { setFlags = { "te_alone" }, intelligence = { 2, 4 }, log = "You went out with your boots in your hand so as not to wake the house. There was a sandwich on the bottom step, wrapped in paper, with your name on it. It was still warm." },
			},
		},
	},
	{
		id = "te_door",
		title = "The Door With No Handle",
		text = "It has never had a handle. This evening it's open by the width of a finger, and there's light in the gap, the flat white kind. The counting has stopped. Warden Seo sits down on the top step with her back against the arch. 'I'm no good at this bit,' she says. 'I'll be here after it.'",
		art = "night", weight = 0, special = "story", tags = { "gate" },
		choices = {
			go("measure_5", "Go in", "One hall, and what has been looking at you since you were twelve. Four stages. Bring your party.", 90,
				-- (te_beaten is Measure/Prize's to give: a guest who couldn't have started this shares the win, not the chair)
				{ willpower = { 4, 8 }, log = "It tried on every face it had ever read, faster and faster, and then it had none left. What was behind them all was a chair. An ordinary wooden one, with a cushion." },
				"It looked at you until you weren't sure who you were. Somebody got hold of your collar. Warden Seo said she hadn't, but she was out of breath.",
				"You came out backwards. It didn't follow. It just started counting again, from a bit lower down."),
			{ label = "Sit down on the step next to her for tonight", hint = "It has waited this long.", result = { log = "You both looked at the city. She told you what she had wanted to be, before the orb said Warden. It was a good story, and it had a boat in it." } },
		},
	},
	{
		id = "te_end",
		title = "The Empty Chair",
		text = "It's very quiet. There's a room with one chair in it, and drawers up every wall as far as you can see, and all the drawers hum. Behind you the stair is full of people, and not one of them says a word. They've been told what they are all their lives. They want to know what you're going to do.",
		art = "night", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Break it",
				hint = "No more orbs. Your next lives are read by people, and people are a little kinder.",
				result = {
					setFlags = { "te_break" }, strength = { 5, 9 }, mark = { k = "wall", at = "plaza", text = "NOBODY'S NUMBER. {first} BROKE IT." },
					log = "You picked up the chair and you hit the wall with it. It took all night. People came up and helped. In the morning every orb in the country was a glass ball with nothing in it, and a boy somewhere asked if he could have one to play with.",
				},
			},
			{
				label = "Sit down in its place",
				hint = "You keep count from now on. Your next lives begin with a star to chart.",
				result = {
					setFlags = { "te_sit" }, intelligence = { 5, 9 }, mark = { k = "wall", at = "plaza", text = "SOMEBODY KEEPS COUNT. IT'S {first}. IT'S ALL RIGHT NOW." },
					log = "It was a perfectly ordinary chair. You sat down, and you could see them, every one, all the way down the stair and out across the city, each with a number. You had a good look. Then you turned all the numbers over so they faced the other way.",
				},
			},
			{
				label = "Let everybody go",
				hint = "Every drawer, open. The four worlds come back, and their Monarchs stop being your enemies.",
				result = {
					setFlags = { "te_free" }, charisma = { 5, 9 }, mark = { k = "wall", at = "plaza", text = "THE DOOR IS OPEN. {first} LEFT IT THAT WAY." },
					log = "You started with the bottom row. Bells came out of the first one. Rain out of the next. Then wheat, and then the sea, and you had to hold on to the arch. Four people with crowns walked past you down the stair. The last one stopped, and gave you back a bent brass weight you'd dropped.",
				},
			},
		},
	},
	{
		id = "te_after_break",
		title = "What Do You Like Doing?",
		text = "It's Rank Day. There's no orb in the exam hall. There's a table with a cloth on it, and Warden Seo behind it with a notebook and a pair of glasses you didn't know she had. A girl of twelve sits down opposite her, very straight, and waits to be told what she is. 'So,' says Warden Seo. 'What do you like doing?'",
		art = "hall", weight = 0, once = true, special = "story",
		choices = {
			{ label = "Stay and listen", hint = "You've got all day.", result = { charisma = { 2, 4 }, sanity = 8, log = "She liked climbing things. It took her a quarter of an hour to say all of it. Warden Seo wrote down every word, and then she wrote one letter at the bottom, quite small, and drew a flower next to it." } },
			{ label = "Take a turn at the table", hint = "There's a second chair.", result = { intelligence = { 2, 4 }, sanity = 6, log = "You did eleven of them before lunch. It's much harder than looking into a ball. You got one of them wrong, you think. You went round to his house that evening and said so." } },
			{ label = "Go and look at the wall in the plaza", hint = "Somebody has written on it.", result = { willpower = { 2, 4 }, log = "It's your name. Somebody has gone over it in better paint. There's a flower under it in a jam jar, and a very old rank card, torn in half." } },
		},
	},
	{
		id = "te_after_sit",
		title = "You Know How Many",
		text = "You see them all day long. The baker's number, the dog's. You've turned them round so nobody else can. But you know. This morning there's a boy at the crossing, and his is the smallest you've ever seen, and he's looking up at the air over your head as if he could see something too. 'Is it a good one?' he says.",
		art = "street", weight = 0, once = true, special = "story",
		choices = {
			{ label = "'It's yours. That's the good bit.'", hint = "It's true.", result = { charisma = { 2, 4 }, sanity = 8, log = "He thought about that. The light changed. Halfway across he turned round and shouted that yours was a good one too. You hadn't told him you had one." } },
			{ label = "Tell him his number, very quietly", hint = "You have never told anybody theirs.", result = { willpower = { 2, 4 }, log = "'That's tiny!' he said, and he was delighted. 'I'm going to be SO surprised.' You've thought about it every day since. You have kept an eye on that number. It's going up." } },
			{ label = "Leave the chair for an hour and walk with him", hint = "They'll all still be there.", result = { sanity = 12, log = "You lost count for a whole hour. When you came back you started again from one. Nobody had gone missing. You do it every week now." } },
		},
	},
	{
		id = "te_after_free",
		title = "Post From Four Worlds",
		text = "There are four parcels on your doorstep, and none of them have a stamp. One rings when you pick it up. One is wet, and stays wet. One smells of bread. The last has sand in it, and something that turns out to be alive. There's no letter. There's one line, on the bread's paper: 'Once a day, when it's a big one. We take turns.'",
		art = "home", weight = 0, once = true, special = "story",
		choices = {
			{ label = "Hang the bell by your door", hint = "You'll know when one of them is about.", result = { charisma = { 2, 4 }, sanity = 6, log = "It rings by itself now and then, when there's no wind. You put the kettle on. Sooner or later somebody very tall is standing in your kitchen, trying not to touch the lamp." } },
			{ label = "Share the bread with the whole street", hint = "It's a big loaf.", result = { luck = { 2, 4 }, sanity = 8, log = "It fed forty-one people, and there was some left. The baker cried. She asked what was in it, and you said, a whole summer, as far as you knew." } },
			{ label = "Take the live one down to the sea", hint = "It's looking at you.", result = { vitality = { 2, 4 }, log = "It went in without a splash, and then every wave as far as the harbor wall stood up for a moment, and sat down again. The fishermen talk about it. They haven't had a bad day since." } },
		},
	},
	{
		id = "te_again",
		title = "There's Always A Bit Of It Left",
		text = "Somebody put a new scale up in a shop in the harbor, and last night it said a number nobody had asked it for. Warden Seo has the shop shut and the street roped off. 'It's only a bit of it,' she says. 'There'll be a bit of it as long as people want to be told. Have you got an hour?'",
		art = "night", weight = 0, tags = { "gate" },
		choices = {
			go("measure_5r", "Go in", "The Measure, all four stages. The hardest raid there is. Alone or with your party.", 94,
				{ willpower = { 2, 4 }, log = "You brought it down again. It had a new face on this time. It was nobody's in particular." },
				"It counted you out. Warden Seo had you by the collar before it said nought.",
				"You left it talking to itself in the dark. It got as far as three."),
			{ label = "Buy an ordinary scale and give it to the shop", hint = "One that only knows about apples.", result = { log = "It says how heavy the apples are. The shopkeeper says he doesn't miss the other one. It used to sigh." } },
		},
	},
	-- ── the next life, at the wall ──
	{
		id = "te_wall_break",
		title = "The Name On The Wall",
		text = "There's a wall in the plaza you've walked past all your life, and today you can read it. NOBODY'S NUMBER, it says, and then a name: {teBy}. Your teacher has stopped too. 'Before that,' she says, 'a glass ball looked at you for one second, and that was that.' She's got a notebook in her bag. She'll have it on the table on your Rank Day.",
		art = "street", weight = 0, once = true, special = "story",
		choices = {
			{ label = "'What did it look like?'", hint = "The glass ball.", result = { intelligence = 1, log = "She took one out of her desk the next day. There was nothing in it. You all had a turn at looking through it. Everybody was upside down, and quite small, and very clear." } },
			{ label = "Start on a list of what you like doing", hint = "You've got a few years.", result = { willpower = 1, log = "It was four pages long by the time you were twelve. You'd crossed out 'being a dog'. You put it back in." } },
		},
	},
	{
		id = "te_wall_sit",
		title = "The Name On The Wall",
		text = "There's a wall in the plaza you've walked past all your life, and today you can read it. SOMEBODY KEEPS COUNT, it says, and then a name: {teBy}. You look up, because everybody does when they've read it. There's nothing there but sky, and one star that has come out much too early.",
		art = "street", weight = 0, once = true, special = "story",
		choices = {
			{ label = "Wave", hint = "You never know.", result = { luck = 1, log = "The star went out, and came on again. Your friends said it was a cloud. There wasn't a cloud." } },
			{ label = "'How many are we?'", hint = "You ask it quietly.", result = { intelligence = 1, log = "You didn't hear anything. But that night you dreamed a very big number, and that you were in it, and that it wouldn't have been right without you." } },
		},
	},
	{
		id = "te_wall_free",
		title = "The Name On The Wall",
		text = "There's a wall in the plaza you've walked past all your life, and today you can read it. THE DOOR IS OPEN, it says, and then a name: {teBy}. Somebody very tall is reading it as well, with a hood up. There's a bit of a crown showing under it. 'I knew them,' they say. 'You've got the same way of standing.'",
		art = "street", weight = 0, once = true, special = "story",
		choices = {
			{ label = "'What were they like?'", hint = "They seem to want to say.", result = { charisma = 1, log = "They told you, for an hour. Some of it was about bells, and some of it was about the sea. When you looked round to call your friends over, there was only a wet place on the stones, and a smell of bread." } },
			{ label = "Ask if you can see the crown", hint = "It's rude. You're nine.", result = { luck = 1, log = "They took it off and put it on your head. It came down over your ears. 'Not yet,' they said, and took it back, quite gently." } },
		},
	},
}
