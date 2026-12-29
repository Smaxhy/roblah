--[[
	MONEY (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them). Every amount is in the
	life's own size (means). What's put away comes back years later (LifeLoops.BETS), by how it was
	chosen and how the life was lived, never by a throw of the dice. Nothing here is bought with,
	or costs, anything outside the life.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function c(id: string, when: any, title: string, art: string, text: string, choices: { any }): any
	return K.card(id, "money", when, art, title, text, choices)
end

return {
	c("llm_jar", { age = { 16, 19 } }, "The Jar", "home", "You've got money of your own for the first time. {llKin} has put an empty jar on the shelf. It doesn't say what for. It's just there, looking at you.", {
		{ "A bit in the jar, every week", "It makes a lovely sound to begin with, and then it stops making a sound at all, and that's better.", { habits = "careful", willpower = 1, money = 2 } },
		{ "It's yours. Enjoy it.", "Noodles, a jacket, a taxi in the rain. You were nineteen for a whole year. Not everybody manages it.", { habits = "normal", charisma = 1, relationBond = { kind = "friend", amount = 5 } } },
		{ "Put something in for the house", "You put it under the fruit bowl, and nobody said a word. The good biscuits started turning up again.", { home = 7, money = -1 } },
	}),
	c("llm_habits", { age = { 24, 45 }, rich = 3 }, "What You're Used To", "home", "You used to walk past that cafe. Now they know your name, and how you take it. You add it up one evening on the back of a receipt. It's {llM1} a year. On cafes.", {
		{ "Go back to the flask", "The first month was awful. After that you had a flask, and {llM1}, and a small smug feeling at the bus stop.", { habits = "careful", willpower = 1 } },
		{ "Keep the cafe. Drop the rest.", "You kept the table by the window. You sold a machine that made four kinds of ice.", { habits = "normal" } },
		{ "What's it all for, then?", "You bought the good coat as well. It fits like an apology. You've stopped adding things up.", { habits = "big", body = 5, name = 4 } },
	}),
	c("llm_lend", { age = { 19, 60 } }, "It's Only Till March", "diner", "{llPal} pays for the noodles, which is how you know. 'It's {llM1},' {llPal} says. 'I wouldn't ask.' There's a folded letter by the bowl with a red line on it.", {
		{ "Lend it, and don't ask", "It took till the March after the March. It came in an envelope, all of it, with a noodle voucher.", { means = -1, schedule = { event = "llm_lend_back", inYears = 3 }, relationBond = { kind = "friend", amount = 10 }, setFlags = { "llm_lent" } } },
		{ "Read the letter with them", "Half of it wasn't even owed. You wrote back to the red line in a very polite pen. They let the rest go.", { time = -1, intelligence = 1, relationBond = { kind = "friend", amount = 8 } }, { min = { intelligence = 45 } } },
		{ "Say you can't", "You could, a bit. {llPal} said 'no, no, of course', and asked about your week, and listened to all of it.", { relationBond = { kind = "friend", amount = -10 } } },
	}),
	c("llm_lend_back", { chain = true }, "The Envelope", "diner", "{llPal} slides an envelope across the table. It's every coin. 'And I've got a thing starting,' {llPal} says. 'I'm asking you first. I'd have asked you first anyway.'", {
		{ "Put it straight back in", "You shook on it over the empty bowls. Neither of you said what happens if it doesn't work.", { act = "invest friend 1", relationBond = { kind = "friend", amount = 6 } }, nil, "It comes back in 4 years, or some of it does" },
		{ "Take the money, wish them luck", "You meant it. You went to the opening, and stood in the queue like everybody else.", { means = 1, relationBond = { kind = "friend", amount = 2 } } },
	}),
	c("llm_stall", { age = { 20, 55 }, rich = 1.5 }, "A Window With A Shutter", "market", "The hatch by the station is for rent. Somebody could sell hot food from it to every tired person in the city. It costs {llM2} to start. It'd need you smiling at five in the morning.", {
		{ "Start the stall", "You burned the first batch and gave it away. They came back the next day to see if you'd burn it again.", { means = -2, act = "invest stall 2", time = -1, charisma = 1 } },
		{ "Lend a hand to whoever does", "She sells fish cakes. You wrote her sign. You haven't paid for a fish cake since, and never will.", { luck = 1, remember = { k = "kind", what = "the fish cake woman", where = "the station" } } },
		{ "Keep walking", "You smell it every morning on the way past. You think: that could've been me. Then you think: at five.", { body = 3 } },
	}),
	c("llm_shares", { age = { 24, 62 }, rich = 2 }, "The Wall Company", "office", "They make shelter walls. Everybody's buying a piece. You've read their report, which almost nobody has. Page nine says 'sand', and it says it very quietly.", {
		{ "Buy in anyway", "Everyone at work had some too. It was nice to have something to talk about in the lift.", { means = -2, act = "invest shares 2" } },
		{ "Ring them and ask about page nine", "You were on hold for an hour. Then a man said 'who is this?' in a different sort of voice. A year later there were new walls.", { intelligence = 2, name = 5, time = -1, page = "You asked a wall company about the sand." } },
		{ "Put it in the savings account", "It grew the way a tree does. You never once saw it move.", { means = -2, act = "invest safe 2" } },
	}),
	c("llm_flat", { age = { 28, 60 }, rich = 3 }, "Half Of A Door", "home", "{llPal} has found a flat to rent out. You'd own half. It's {llM3} each. It has a good roof, a bad bath, and an old man in it who's lived there for thirty years.", {
		{ "Buy half. The old man stays.", "He pays on the first of the month, in coins, with a cake. It isn't what it could've been. You wouldn't change it.", { means = -3, act = "invest flat 3", home = 3 } },
		{ "Buy half, and put the rent up", "A young couple moved in. They're nice. He left his plants on the stairs with a note about the watering.", { means = -3, act = "invest flat 3.6", willpower = -2, remember = { k = "grudge", what = "the man from the flat", where = "the flat with the bad bath" } } },
		{ "It's not for you", "{llPal} found someone else. You're still asked round to look at the bath.", { relationBond = { kind = "friend", amount = -2 } } },
	}),
	c("llm_kin", { age = { 22, 60 } }, "They Won't Ask", "home", "{llKin} has a bucket in the hall. It's been there for a while, because there's a second bucket, for when you empty the first. A new roof is {llM2}. 'It's fine,' they say. 'It's quite soothing.'", {
		{ "Pay for the roof", "You told them it was a mistake at the bank. They didn't believe you for one second. The buckets have flowers in them now.", { means = -2, home = 12 } },
		{ "Fix it yourselves", "It took nine Sundays, and one of you went through it. It leaks somewhere else now, but only when it means it.", { time = -1, home = 8, body = -4, strength = 1 } },
		{ "Ask why nobody told you", "It came out louder than you meant. You left with the roof still leaking and a bag of food for the bus.", { home = -6 } },
	}),
	c("llm_broke1", { age = { 18, 40 }, broke = true, prio = 3 }, "Four Days", "home", "There's four days till there's money again. There's rice, an onion, and something in foil. The electric meter is ticking like it's enjoying itself.", {
		{ "Go home for supper", "'I was just passing,' you said. They looked at the bag you'd brought, and filled it.", { home = 6, vitality = 1 } },
		{ "Take every shift going", "You slept standing up on a train and woke up in another city. But the lights stayed on.", { money = 7, body = -7 } },
		{ "Borrow {llM2} from the bank", "The man was very kind. He had a very nice pen. You'll be hearing from him.", { act = "borrow 2" } },
		{ "Onion soup", "You can make an onion last four days. You wouldn't tell anybody how. It's one of the things you're proudest of.", { willpower = 2, habits = "careful" } },
	}),
	c("llm_broke2", { age = { 30, 70 }, broke = true, prio = 3 }, "The Second Drawer", "home", "The bills live in the second drawer. This morning it wouldn't shut. You sit on the floor and open them one at a time, like cards from people who don't like you.", {
		{ "Ring them all, one by one", "Eleven phone calls. Nine of them were just people, with a list, having a day. It was half as bad as the drawer.", { willpower = 2, charisma = 1, time = -1, habits = "careful" } },
		{ "Sell what you don't use", "The guitar went last. The boy who bought it could really play. You stood in the hall and listened to him go down the stairs.", { means = 1, home = -2 } },
		{ "Borrow enough to shut the drawer", "It shut. It's a very quiet drawer. There's just the one letter in it now, every month.", { act = "borrow 3" } },
	}),
	c("llm_debt1", { debt = true, prio = 3 }, "A Man With A Folder", "street", "He's from the bank, he's early, and he's got wet feet. You owe {llDebt}. 'You're not in trouble,' he says, which is what people say. 'I just wondered if there's a plan.'", {
		{ "Pay a big piece now", "He wrote you a receipt on his knee. You both felt it get lighter.", { act = "clear" }, { means = 0.5 }, "It takes what you've got" },
		{ "Give him tea and tell him the truth", "He moved the numbers about. It'll take longer, and it won't bite. He left his umbrella. You're keeping it.", { charisma = 1, willpower = 1 } },
		{ "Hide behind the door", "He knew. You could see his feet under it. He put the folder through the letterbox, gently.", { home = -3, body = -4 } },
	}),
	c("llm_debt2", { debt = true, age = { 26, 70 } }, "The Other Offer", "alley", "A shop with no name will buy your whole debt tomorrow. No forms. Everybody in the queue is looking at the floor. The man smiles with only the bottom half of his face.", {
		{ "Walk out", "The bank's letters are rude, but they come through the door, and they've never once asked where you live.", { willpower = 2 } },
		{ "Ask the queue to walk out with you", "Four of them did. You had tea, and added up the numbers on one napkin. One of you turned out to be an accountant, crying.", { charisma = 2, name = 3, remember = { k = "kind", what = "the accountant in the queue", where = "the shop with no name" } }, { min = { charisma = 50 } } },
		{ "Sign", "It was very quick. Now there's a car at the end of your road on Fridays.", { means = 2, trouble = 26, home = -4 } },
	}),
	c("llm_rich", { age = { 26, 70 }, rich = 9 }, "The Number", "home", "You look at the number in the bank, and it doesn't look like money any more. It looks like a phone number. {llKin} still cuts the tops off old toothpaste tubes to get the last bit out.", {
		{ "Buy them somewhere with a garden", "They said it was far too much. They said it every day, from the garden.", { means = -5, home = 15 } },
		{ "Open a place for the street", "A laundry, a kitchen, and a room with a heater that anyone can sit in. Your name isn't on it. Everybody knows.", { means = -5, name = 14, luck = 2, page = "You opened a warm room for the whole street." } },
		{ "Let it sit there", "It's a comfort, having it. You check on it, some nights, the way you'd check on a child.", { willpower = 1 } },
		{ "Live like the number says", "There's a man who opens the door. You never got his name. You keep meaning to.", { habits = "big", name = 6, home = -4 } },
	}),
	c("llm_tax", { age = { 24, 65 }, job = { "any" } }, "A Mistake In Your Favour", "office", "Your pay slip is wrong. They've given you {llM1} too much. The woman who does the pay slips has a photograph of a baby on her desk, and hasn't slept since it was born.", {
		{ "Tell her quietly", "She went white, and fixed it, and cried. There was a cake on your desk on Monday with a very uneven top.", { work = 6, remember = { k = "kind", what = "who does the pay slips", where = "work" } } },
		{ "Wait and see", "It was May before they noticed. They took it back in one go. The desk with the photograph was empty by then.", { means = 0.5, work = -5 } },
		{ "Tell everyone it's happening", "It wasn't just you. There was a meeting, and a man with charts. She got a week off, and a computer that adds up.", { name = 3, work = 1, time = -1 } },
	}),
	c("llm_class", { age = { 22, 50 }, rich = 1 }, "Room Nine, Wednesdays", "school", "The night school has a class on doing accounts. It's {llHalf}, and it's every Wednesday for two years. Everybody in the photograph on the leaflet looks tired, and pleased.", {
		{ "Sign up", "You sat next to a butcher. He's got two shops now. You can read a contract like other people read a menu.", { means = -0.5, intelligence = 4, home = -4 } },
		{ "Send {llPal} instead", "'You what?' said {llPal}. Then {llPal} went. You got two years of Wednesday phone calls about invoices, and you'd give a lot to have them back.", { means = -0.5, relationBond = { kind = "friend", amount = 14 } } },
		{ "Keep your Wednesdays", "Wednesdays are for soup, and the programme with the boats.", { home = 4 } },
	}),
	c("llm_will", { age = { 55, 80 }, rich = 2 }, "Who Gets The Clock", "office", "The lawyer has a form with a lot of empty boxes. 'People leave it too late,' she says. 'And then there are three of them, in here, and one clock.'", {
		{ "Give it away now, while you can see", "You had them all round, and handed things out like a very odd birthday. You got to watch their faces.", { means = -4, home = 15 } },
		{ "Split it fair, to the penny", "It came to four pages. Everyone will be exactly as cross as each other.", { willpower = 1, home = 3 } },
		{ "Leave them a list of jokes too", "The lawyer laughed at number six, and had to start the page again.", { charisma = 2, home = 6, time = -1 } },
	}),
}
