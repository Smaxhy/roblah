--[[
	THE NIGHT CARNIVAL'S SIX PEOPLE (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau brings them into a life
	and keeps them there until the story is over). They are people like everybody else in pack.party.cast: in the
	list, with a bond, to talk to, to help. None is canon.

	CAST    who they are, in the shape of Interactions' CAST
	LIFE    kind, how much older than you (0: your age), the bond they start with, and the card you meet them on,
	        and what a bond with them is good for (Bonds.TRADES)
	ROLES   what the people list says about them: `first`, and then by what your answers did
	TOLD    how it went for each of them (the page the day it's decided, and the epilogue): { flag, words }
	(what they look like: Hunter/PersonLooks)
]]

local P = {}

P.CAST = {
	{
		id = "npc_cv_iva", first = "Iva", last = "Lorn", gender = "f",
		role = "your aunt, who mends the town's clocks",
		personality = { "loyal", "honest", "cautious" },
		likes = { "green tea", "quiet mornings", "puzzles" },
		dislikes = { "being late", "small talk" },
		backstory = {
			"I'd sooner take a clock apart than say sorry. Clocks tell you what you did wrong.",
			"The shop was my mother's. The lot across the road was always empty. I liked it empty.",
			"Every clock in this street is three seconds slow on purpose. It gives people time to shut the door.",
			"There's a minute I took once. I won't say from where. I'd take it again.",
		},
		lines = {
			greet = { "You're early. Good. Hold this spring.", "Shoes off. The tea's nearly ready." },
			accept = { "If it's broken, bring it here. If it's you that's broken, bring that too." },
			refuse = { "Me, in a Gate? I have eleven clocks waiting." },
			farewell = { "Mind the step. And the time." },
			gift = { "You wound it already. You remembered to wind it." },
		},
		look = { preset = "shopkeeper" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_cv_kit", first = "Kit", last = "Vale", gender = "m",
		role = "your friend from class, with a coat full of pencils",
		personality = { "loyal", "honest", "proud" },
		likes = { "photography", "handwritten letters", "night markets" },
		dislikes = { "being lied to", "waiting" },
		backstory = {
			"I write everything down. If I don't, somebody else will, and they'll spell it wrong.",
			"My dad used to argue about supper every single night. It was the best part of the day.",
			"The green arm on my glasses is a pencil. The old one broke. This one's more useful.",
			"I kept a tape once. I listened to it more than I said.",
		},
		lines = {
			greet = { "Say that again, slowly. I'm writing.", "There you are. I've got a question, and it's a good one." },
			accept = { "Yes. Can I bring a notebook?" },
			refuse = { "I'd only stop to write it down, and then where would we be?" },
			farewell = { "I'll send you a copy." },
			gift = { "Blank pages! Nobody ever gives me the blank ones." },
		},
		look = { preset = "student" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_cv_moss", first = "Moss", last = "Derry", gender = "m",
		role = "the bus driver, who knows every stop by its smell",
		personality = { "kind", "cheerful", "loyal" },
		likes = { "home cooking", "maps", "stargazing" },
		dislikes = { "waiting", "the cold" },
		backstory = {
			"Bakery, river, school, fish market. I could drive it with my eyes shut. I don't.",
			"I keep one seat back for whoever's running. There's always somebody running.",
			"I used to hate pea soup. Ask anybody. I said so, out loud, every Tuesday.",
			"The last bus is the important one. All the others are just practice.",
		},
		lines = {
			greet = { "Seat's free. I kept it.", "You look like someone who needs the long way round." },
			accept = { "Where to?" },
			refuse = { "I only drive where there's a stop." },
			farewell = { "Last bus is mine. You know where I am." },
			gift = { "For me? I'll hang it by the mirror." },
		},
		look = { preset = "office" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_cv_sen", first = "Sen", last = "Orra", gender = "f", rank = "B", class = "tanker",
		role = "a Hunter with white thread sewn down one sleeve",
		personality = { "cautious", "honest" },
		likes = { "good boots", "quiet mornings" },
		dislikes = { "being pitied", "show-offs", "loud crowds" },
		backstory = {
			"Two doors, one window, one hatch. Sorry. I always count first.",
			"People call me a hero. It's quicker than asking me what I did.",
			"The thread? It holds the sleeve on. That's what I tell people.",
			"The best order I ever gave was 'go home'. It took me years to learn how.",
		},
		lines = {
			greet = { "Stand by the door, would you? Habit.", "You came. Good. Have you slept?" },
			accept = { "I'll hold the way out. You do the rest." },
			refuse = { "I don't lead people into Gates any more. I get them out." },
			battle = { "Behind me. The way out's behind you." },
			hurt = { "It's only an arm. Keep going." },
			farewell = { "Know where the door is. Always." },
			gift = { "White thread. You noticed." },
		},
		look = { preset = "assoc_field" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_cv_pell", first = "Pell", last = "Doss", gender = "m",
		role = "the mask maker, in a scarf made of scraps",
		personality = { "honest", "cheerful", "proud" },
		likes = { "drawing", "music", "night markets" },
		dislikes = { "being lied to", "guild politics" },
		backstory = {
			"Anybody can make a face smile. Go on, try making one that's allowed to stop.",
			"I take things apart. Then I know who made them, and what they were cross about.",
			"The scarf's all my mistakes. It's very warm.",
			"I sold a mask once that I should have burned. I'm still looking for the money. I put it somewhere so I'd never spend it.",
		},
		lines = {
			greet = { "Don't smile. I'm measuring.", "Hold this. No, the other way. Never mind, that's better." },
			accept = { "I'll bring the good scissors." },
			refuse = { "I make masks. I don't fight what wears them." },
			farewell = { "Take a scrap. Everybody takes a scrap." },
			gift = { "Is that cloth? That's going straight in the scarf." },
		},
		look = { preset = "shopkeeper" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_cv_ona", first = "Ona", last = "Reed", gender = "f",
		role = "the city clerk, with ink on her thumb",
		personality = { "honest", "cautious", "kind" },
		likes = { "books", "handwritten letters", "green tea" },
		dislikes = { "being late", "gossip" },
		backstory = {
			"A good rule is a roof. It's there so people can stand under it.",
			"I date everything. Even the shopping. You'd be surprised how often it matters who bought the eggs, and when.",
			"The coat was my brother's. It's a size too big. I keep forms in the extra size.",
			"There's one day I can't find in my own diary. The page is there. It's very clean.",
		},
		lines = {
			greet = { "Sign here. No, I'm joking. Sit down.", "You're on my list. The good one." },
			accept = { "I'll need that in writing." },
			refuse = { "There's no form for that, and I've looked." },
			farewell = { "Mind the date. Everything has one." },
			gift = { "A pen that works. Do you know how rare that is in a city office?" },
		},
		look = { preset = "salaryman" },
		recruit = { difficulty = 5 },
	},
}

P.ORDER = { "iva", "kit", "moss", "sen", "pell", "ona" }
P.LIFE = {
	iva = { kind = "aunt", older = 30, bond = 46, card = "c01", trade = "shop" },
	kit = { kind = "friend", older = 0, bond = 40, card = "c02", trade = "reporter" },
	ona = { kind = "acquaintance", older = 24, bond = 24, card = "c03", trade = "clerk" },
	moss = { kind = "acquaintance", older = 28, bond = 28, card = "c04", trade = "cook" },
	pell = { kind = "acquaintance", older = 21, bond = 24, card = "c05", trade = "scholar" },
	sen = { kind = "acquaintance", older = 19, bond = 22, card = "c06", trade = "guard" },
}
-- (before the Gates there are no Hunters: Sen is somebody else until then)
P.BEFORE = { sen = "the one from the night rescue, with white thread down one sleeve" }
P.ROLES = {
	iva = { mended = "your aunt. She gave you the clock key", distant = "your aunt, on the coast now" },
	kit = {
		kit_back = "your friend from class, who prints a small paper", kit_hates = "who was your friend, and wrote about it",
		kit_close = "your oldest friend, who prints the paper", kit_away = "who runs a paper across the sea now",
	},
	moss = { moss_home = "who runs the late bus line", moss_lost = "the bus driver" },
	sen = { sen_free = "who runs the rescue school in the Hunter hall", sen_lost = "the Hunter who held the brace" },
	pell = { pell_named = "the mask maker, who signs every one", pell_gone = "the mask maker, who left by the back road" },
	ona = { ona_stays = "the city clerk, who hears every claim", ona_exile = "who helps strangers write letters in another city" },
}
P.TOLD = {
	iva = {
		{ "mended", "Iva gives you the clock key. Years later you still have tea on repair days, even when nothing needs fixing." },
		{ "distant", "Iva moves to the coast. Her shop sign comes in the mail, addressed to the next owner." },
	},
	kit = {
		{ "kit_back", "Kit comes back to print a small paper. Every correction gets the same space as the mistake." },
		{ "kit_hates", "Kit never forgives you. Their last column calls you the one person who knew better." },
		{ "kit_close", "Kit retires from the paper and brings you a blank page every birthday. You fill it together." },
		{ "kit_away", "Kit runs a paper across the sea. You know the byline, but the two of you never speak again." },
	},
	moss = {
		{ "moss_home", "Moss opens a late bus line. Nobody has to explain why they want to go home." },
		{ "moss_lost", "Moss died at the wheel. Drivers leave his seat empty for one minute on the first night of every fair." },
	},
	sen = {
		{ "sen_free", "Sen turns the Hunter hall into a rescue school. The first lesson is how to refuse an order." },
		{ "sen_lost", "Sen died holding the line. The hall keeps a plain white sleeve by its door, with no rank on it." },
	},
	pell = {
		{ "pell_named", "Pell signs every mask from then on. A tiny frown under each chin gives the wearer a way out." },
		{ "pell_gone", "Pell leaves by the back road. Years later, unsigned masks arrive in the market with the mouths cut free." },
	},
	ona = {
		{ "ona_stays", "Ona stays to hear every claim. She pins the last settled form above her desk, then retires." },
		{ "ona_exile", "Ona gives up her desk. She spends her last working years helping strangers write letters of refusal in another city." },
	},
}
-- (what the story's own answers end a life with; nothing else may, until it's over)
P.LOST = { moss_lost = { "moss", "Moss Derry died at the wheel of the last bus." }, sen_lost = { "sen", "Sen Orra died holding the Gate shut." } }

return P
