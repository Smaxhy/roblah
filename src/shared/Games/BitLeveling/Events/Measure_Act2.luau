--[[
	THE DEBT (BitLeveling, ORIGINAL GAME CONTENT): the cards of the Measure's second act. Games/BitLeveling/
	MeasureDebt says who gets them and when (they never come up by themselves: weight 0), and what each choice
	of the first one does in there.
]]
local function go(story: string, label: string, hint: string, win: any, lose: string, fled: string): any
	return {
		label = label, hint = hint, go = true, story = story,
		halls = { "halls_s", "halls_s", "halls_s" }, stageName = "the Measure's own", battle = "measure_auditor",
		clash = { stat = "strength", foe = "The Auditor", enemy = "gate_s", coins = 5, base = 72, coinPower = 14, fight = true, fixed = true, boss = true },
		win = win, lose = { log = lose }, fled = { log = fled },
	}
end

return {
	{
		id = "td_name",
		title = "The Debt",
		text = "Your plate at the Association said one level less this morning. An hour later, two. The baker looked right at you and asked what name to put on the bag. Then he laughed, and knew you, and the plate was right again. Nothing was really gone. But all down the street people stop in the middle of a word, trying to think who it was they meant.",
		art = "street", weight = 0, once = true, special = "story", tags = { "gate" },
		choices = {
			{
				label = "Ring everybody, and have them say your name",
				hint = "They'll be saying it while you're in there. Two of the first hall's four books open at once.",
				result = { setFlags = { "td_called" }, charisma = { 1, 3 }, log = "You rang everyone you'd ever stood next to in a Gate. 'It's you,' they said, 'who else would ring at this hour?' By midnight you had heard your own name sixty times, and it had stopped slipping." },
			},
			{
				label = "Write every move you know up your arm",
				hint = "What gets taken in there comes back much stronger.",
				result = { setFlags = { "td_copied" }, intelligence = { 1, 3 }, log = "You wrote them in the order you learned them, wrist to shoulder. By the time you got to the first one ever, you were smiling. If it wants these, it'll have to read them off you." },
			},
			{
				label = "Sit up tonight with the light on",
				hint = "You'll see how it writes. The Auditor's answers come slower.",
				result = { setFlags = { "td_waited" }, willpower = { 1, 3 }, log = "At ten past three something small in a long coat stood in the street and wrote in a book. It wrote the way a slow child writes, one stroke and then a look up. You counted the strokes. It never saw you counting." },
			},
		},
	},
	{
		id = "td_ledger",
		title = "The Clerk In The Street",
		text = "Ten past three, under the lamp: a Clerk, with your book open. It reads your moves out one by one, quite politely, and at one of them it stops, and draws a line through it. You feel it go, like a word you can't think of. Then it walks into a door that wasn't there before, and leaves it open. Warden Seo is on the corner with her coat on.",
		art = "street", weight = 0, special = "story", tags = { "gate" },
		choices = {
			go("measure_2", "Follow it in", "Three halls, and in each it holds a move of yours. Win it back and it's stronger. Your party can come. Fall, and Warden Seo pulls you out.",
				{ setFlags = { "td_paid" }, intelligence = { 1, 3 }, charisma = { 3, 6 }, log = "The Auditor read you back to yourself, and you were somebody else by then. Its pages came off. There were a great many names on them, and every one went home." },
				"The Auditor closed your book, and Warden Seo pulled you out. Out here everything you know is yours again.",
				"You walked out between the shelves. Behind you a pen went on writing."),
			{ label = "Let it keep the page tonight", hint = "Your moves are all yours out here. The door's in your Hunter record whenever you want it.", result = { log = "The door stayed where it was till it got light. In the morning you still knew every move you ever learned, and you checked them twice." } },
		},
	},
	{
		id = "td_page",
		title = "Four Names",
		text = "One page wouldn't burn. It's on your kitchen table. Corrow. Isaura. Marrowen. Saverne: the Monarchs who came to take your city, each with a line drawn through. They had worlds of their own once. They were in the book before you. But one line stops half way, as if the pen had been pulled off the paper. It's nearly midnight. There's a knock at the door.",
		art = "home", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Open it",
				hint = "Whoever it is, they knocked.",
				result = { setFlags = { "td_opened" }, charisma = { 3, 6 }, log = "There was nobody there. There was a crown on the step, a real one, set down carefully with the points away from the door. Next to it somebody had written in frost, or ash, or salt: NOT TONIGHT. SOON. THANK YOU FOR THE PAGE." },
			},
			{
				label = "Ask who it is, through the door",
				hint = "And keep your weapon where you can reach it.",
				result = { setFlags = { "td_asked" }, willpower = { 3, 6 }, log = "'You've got my name on your table,' said a voice you had only ever heard from the top of a broken wall. 'Keep it dry. I'll want it.' When you opened up, the street was empty and all the lamps along it were bent, very slightly, as if they had bowed." },
			},
		},
	},
	{
		id = "td_again",
		title = "It Has Turned The Page",
		text = "The door is back in the wall under the lamp. Warden Seo has got a chair out of the cafe and is sitting next to it. 'It's bought a bigger book,' she says. 'I can hear it ruling the lines. If you're going in, don't do what you did last time. It'll have learned that bit by heart.'",
		art = "street", weight = 0, tags = { "gate" },
		choices = {
			go("measure_2r", "Go in", "The raid: harder than the first time. Win, and your Auditor's piece gets a star, up to five.",
				{ intelligence = { 1, 2 }, log = "The Auditor had a whole new page about you. None of it was true any more." },
				"The Auditor got to the bottom of the page this time. Warden Seo pulled you out.",
				"You left the Auditor with its pen in the air."),
			{ label = "Let it write", hint = "It'll run out of paper one day.", result = { log = "You sat with Warden Seo till it got light. She had brought two cups." } },
		},
	},
}
