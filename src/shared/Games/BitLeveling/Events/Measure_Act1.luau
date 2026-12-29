--[[
	THE NUMBER OVER YOUR HEAD (BitLeveling, ORIGINAL GAME CONTENT): the cards of the Measure's first act.
	Games/BitLeveling/MeasureArc says who gets them and when (they never come up by themselves: weight 0),
	and what each choice of the first one does in there.
]]
local function go(story: string, label: string, hint: string, win: any, lose: string, fled: string): any
	return {
		label = label, hint = hint, go = true, story = story,
		halls = { "halls_s", "halls_s", "halls_s" }, stageName = "the Measure's own", battle = "measure_weigher",
		clash = { stat = "strength", foe = "The Weigher", enemy = "gate_s", coins = 5, base = 66, coinPower = 14, fight = true, fixed = true, boss = true },
		win = win, lose = { log = lose }, fled = { log = fled },
	}
end

return {
	{
		id = "tm_number",
		title = "The Number Over Your Head",
		text = "It's ten past seven, and the street is busy. Then it goes quiet. Over every head there's a number, thin and white, like something written with a ruler. The baker is a 9. The dog is a 2. At your own window the people you live with are looking down at you, and theirs are so small. Theirs aren't what they're looking at. Then it's over. It took one second. You saw yours in the glass of the bus stop. It had more digits than anybody's.",
		art = "street", weight = 0, once = true, special = "story", tags = { "gate" },
		choices = {
			{
				label = "Go back up and tell them",
				hint = "Your family counts with you. Once, when you're nearly down, they call you back up.",
				result = { setFlags = { "tm_told" }, charisma = { 1, 3 }, log = "You told them what you saw. Nobody laughed. 'What was mine?' somebody asked, and you said you hadn't looked. 'Then we'll count for you,' they said. 'Out loud. You'll hear us.'" },
			},
			{
				label = "Write them all down for Warden Seo",
				hint = "She'll know what it does before it does it. You get longer to move.",
				result = { setFlags = { "tm_wrote" }, intelligence = { 1, 3 }, log = "You wrote down forty-one numbers before you forgot them. Warden Seo read the list twice. 'It's weighing us,' she said. 'And I've seen this handwriting. It's on every rank card in the city.'" },
			},
			{
				label = "Say nothing, and watch who else saw it",
				hint = "Nobody knows you're coming. The first hall is half empty.",
				result = { setFlags = { "tm_quiet" }, willpower = { 1, 3 }, log = "Nobody said a word about it all day. You didn't either. But at the crossing a boy of twelve looked at the air over your head, and then at you, and he took his hat off." },
			},
		},
	},
	{
		id = "tm_centre",
		title = "The Exam Centre Is Empty",
		text = "The Hunter exam centre is locked, and there's a light on in it. Warden Seo has the key. 'Nobody's been read here since that morning,' she says. 'The orb won't. It just looks at the door.' You can see it from the street: the big hall, the rank cards on the walls, row over row, and the orb at the far end, awake. All the cards are facing the window. All of them are facing you.",
		art = "hall", weight = 0, special = "story", tags = { "gate" },
		choices = {
			go("measure_1", "Go in", "Three halls and what's behind the orb. Your party can come. Fall, and Warden Seo pulls you out.",
				{ setFlags = { "tm_weighed" }, strength = { 1, 3 }, charisma = { 3, 6 }, log = "The Weigher put you in one pan and everything it knew in the other, and it came out wrong. It fell apart into numbers. The last one was a date." },
				"The Weigher found your weight, and Warden Seo pulled you out. The light in the exam centre stayed on.",
				"You walked back out of the exam centre. Every card on the wall turned to watch you go."),
			{ label = "Not today", hint = "The key's in your Hunter record whenever you want it.", result = { log = "You gave the key back. 'It isn't going anywhere,' said Warden Seo. 'I wish it were.'" } },
		},
	},
	{
		id = "tm_date",
		title = "The Last Number",
		text = "You've got it on a piece of paper: what the Weigher wrote before it went. A day, a month, a year. It's a year from now. Warden Seo has turned the paper over to see if there's anything on the back. 'It isn't when it comes,' she says. 'It's when it's finished counting. It thinks we owe it something, and that's the day it wants it.'",
		art = "hunter_office", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Tell the city",
				hint = "They'll be frightened. They'll be ready, too.",
				result = { setFlags = { "tm_date_told" }, charisma = { 3, 6 }, log = "You read the date out on the steps of the Association. It was quiet for a long time. Then somebody at the back shouted, 'A year's ages!' and by the evening there were lists on every door of who could carry what." },
			},
			{
				label = "Keep it between the two of you",
				hint = "Nobody else has to lie awake. You do.",
				result = { setFlags = { "tm_date_kept" }, willpower = { 3, 6 }, log = "Warden Seo folded the paper small and put it in the drawer with the stopwatch. 'Two of us, then,' she said. She rings you on the first of every month and says how many are left." },
			},
		},
	},
	{
		id = "tm_date_quiet",
		title = "The Last Number",
		text = "You've got it on a piece of paper: what the Weigher wrote before it went. A day, a month, a year. It's a year from now. You never told anybody at home about that morning. You come in, and the paper's on the kitchen table, and everybody's sitting round it. 'It was in your coat,' they say. 'We saw them too, you know. We saw yours. We've been waiting for you to say.'",
		art = "home", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Tell them everything, now",
				hint = "It's late. It still counts.",
				result = { setFlags = { "tm_told", "tm_date_told" }, clearFlags = { "tm_quiet" }, charisma = { 3, 6 }, log = "You told it from the start. It took till two in the morning. 'Next time,' they said, 'you say it at breakfast.' They'll be counting with you from now on." },
			},
			{
				label = "'I didn't want you to be frightened.'",
				hint = "They were already.",
				result = { setFlags = { "tm_date_kept" }, willpower = { 3, 6 }, log = "'We know,' they said. 'That's why we didn't say either.' Somebody put the kettle on. The paper stayed on the table, under the sugar, and nobody moved it." },
			},
		},
	},
	{
		id = "tm_again",
		title = "It Wants To Weigh You Again",
		text = "The light's on in the exam centre. Warden Seo is on the steps with the key and a flask of tea. 'Same halls,' she says. 'Same scales. It's brought more to put in them, that's all. Every time it's wrong about you it goes and gets a bigger weight.'",
		art = "hall", weight = 0, tags = { "gate" },
		choices = {
			go("measure_1r", "Go in", "The raid: harder than the first time. Win, and your Weigher's piece gets a star, up to five.",
				{ charisma = { 1, 2 }, log = "The Weigher tried you against a bigger weight. It was wrong again." },
				"The Weigher had brought enough this time. Warden Seo pulled you out.",
				"You left the Weigher with its pans empty."),
			{ label = "Let it wait", hint = "It's good at that.", result = { log = "You had a cup of Warden Seo's tea on the steps and went home." } },
		},
	},
}
