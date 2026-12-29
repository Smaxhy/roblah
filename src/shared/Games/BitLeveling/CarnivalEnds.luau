--[[
	HOW THE NIGHT CARNIVAL ENDS, AND WHAT IT LEAVES (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau). Five
	ends, one of them hidden, each in two ways (the answer on its last card).

	ENDS[id]    title, told (the epilogue), place (what it leaves in the walked city, Marks), door (what this
	            life has from it, Ways), fate (what the life is remembered as), and by its last answer:
	            after = { [answer] = { what it's like a year later, the headline that year } }
	            next = what the next life hears at birth, and `gift`: one point more of something
	NEXT        the card a child of the next life meets, once
	STOPPED     what the epilogue says of a life that ended in the middle, by how far it got
]]

local K = require(script.Parent:WaitForChild("LifeStoryKit"))

local E: any = {}

E.ORDER = { "depart", "watch", "claims", "rain", "invitation" }
E.ENDS = {
	depart = {
		title = "The Last Train Out",
		told = "The Night Carnival left on a train you sent it. The city was safe, and the train is still going.",
		place = { k = "wall", at = "plaza", text = "The fair has gone. Eat your lunch." },
		door = { k = "district", name = "the old lot", line = "Round the old lot, people move up on the bench for you.", why = "you sent the fair away on a train" },
		after = {
			garden = { "People eat lunch where the last train left. A gardener is the only person with a key.", "The old fairground lot opens as a garden. The red flowers get their water at eight." },
			beacon = { "A reply arrives from a distant valley. They saw the signal and declined the invitation.", "A valley town writes to say thank you for the warning light. Nobody there went in." },
		},
		fate = { "fate_cv_depart", "The Last Train Out", 4, "Laid rails past the end of town, and sent the Night Carnival away on them.", "{first} saw the fair off, and stayed to sweep the platform.", "Send the fair down the empty track." },
		next = "Some nights, very high up, there's a train where no train goes. People here wave at it. Nobody gets on.", gift = "luck",
	},
	watch = {
		title = "Keeper Of The Lot",
		told = "The Gate stayed in town, and every year somebody sat up with it so that nobody else had to. For years that was you.",
		place = { k = "door", at = "plaza", text = "KEEPER. KNOCK IF YOU CAN'T SAY NO." },
		door = { k = "person", name = "the keepers", line = "The keepers of the lot would sit up a night for you.", why = "you kept the watch" },
		after = {
			keepers = { "You sleep through eight for the first time in years. In the morning there is warm tea on the step.", "Forty people have put their names down to watch the old lot, one night each." },
			lone_watch = { "Years go by. When the paper host comes to bow, it sets out a cup for you too.", "The light in the old ticket booth has not gone out once this year." },
		},
		fate = { "fate_cv_watch", "Keeper Of The Lot", 4, "Sat facing an empty chair, one night a year, so that a whole city could sleep.", "{first} knew the sound of every loose board in that booth.", "Take the night watch over the empty chair." },
		next = "There's a booth in an empty lot with a lamp in it. Every child here gets shown it once, and told whose turn it is tonight.", gift = "vitality",
	},
	claims = {
		title = "Office Of Small Refusals",
		told = "Everybody the fair had taken a word from came to a desk and asked for it back. The last one closed the Gate.",
		place = { k = "door", at = "hq_entrance", text = "ASK FOR TIME TO THINK. WE HAVE PLENTY." },
		door = { k = "job", id = "assoc_staff", name = "the claims office", line = "The claims office keeps a desk for you, and the Association would take you on tomorrow.", why = "you gave the words back" },
		after = {
			open_desk = { "A painted hand on the office door means anyone inside can ask for time to think.", "City hall will keep its smallest office. It has helped nine hundred people say no." },
			street_meal = { "The meal becomes a yearly feast. Every invitation has two boxes, and both answers are welcome.", "Three streets close for a supper where you may leave whenever you please." },
		},
		fate = { "fate_cv_claims", "Office Of Small Refusals", 4, "Gave a stolen word back to everybody who came and asked for it.", "{first} had a small office, a big kettle and a very good stamp.", "Carry the book to city hall, and open the desk." },
		next = "At school here they teach you two words on the first day. The second one is no.", gift = "intelligence",
	},
	rain = {
		title = "A Town With No Fair",
		told = "Once, a whole city got its voice back and forgot why. So did you. There was a note.",
		-- (nothing in the city says so: nobody remembers it)
		door = { k = "person", name = "somebody you can't place", line = "People smile at you in the street, and can't say what it is they're thanking you for.", why = "you gave up a memory, and a note in a drawer says so" },
		after = {
			note_saved = { "The drawer stays shut, but you ask who sent every new invitation. The lot grows wild.", "The council asks who owns the empty lot by the clock shop. Nobody can remember." },
			clock_fixed = { "The whole city keeps good time. Nobody remembers why the first full minute made you cry.", "The town clock is right for the first time in living memory. People stopped to listen." },
		},
		fate = { "fate_cv_rain", "A Town With No Fair", 4, "Gave up every memory of the best thing they ever did, so that a city could have its voice back.", "{first} chose to forget something. It must have been important.", "Wash the pages of the book clean." },
		next = "There's a lot in town where nothing has ever been built. Ask anybody why. They stop, and think, and change the subject.", gift = "willpower",
	},
	invitation = {
		title = "A Guest At Its Own Door",
		told = "You asked the fair what it wanted, which nobody ever had. It said no. After that it only came when it was asked, and so did everybody else.",
		place = { k = "wall", at = "pond", text = "You are invited. You may say no." },
		door = { k = "person", name = "the Last Guest", line = "Somewhere there's a chair that would walk a very long way for you.", why = "you asked it what it wanted" },
		after = {
			afternoon = { "The host visits by request only. Each year a different chair brings the tea.", "A very small fair was seen in a back yard on Sunday. The chairs went home by themselves." },
			kind_no = { "Nothing bad follows. The next morning a letter arrives with two words. Thank you.", "A folded paper bird has been left on the clock shop roof. It seems to be looking after it." },
		},
		fate = { "fate_cv_invitation", "A Guest At Its Own Door", 5, "Asked the Night Carnival whether it wanted to stay. It was the first time anybody had.", "{first} set a place for a chair, and the chair said thank you.", "Keep a blank ticket, a minute of silence and still hands, and ask the chair itself." },
		next = "On the day you're born a paper tent the size of a thimble turns up on the window sill. It has two boxes on it. Somebody has ticked 'yes, please'.", gift = "charisma",
	},
}

E.TOKENS = { cvBy = 1 }
E.NEXT_AGE = { 10, 13 }
E.NEXT = {
	K.card("cv_next_depart", "sky_rail", "The Train With No Rails", "It goes over your house at eight o'clock, very high, with all its lamps lit. An old woman at the bus stop takes off her hat to it. '{cvBy} sent that away,' she says. 'It's never stopped here since.'", {
		{ "Wave at it", { luck = 1, page = "You waved at a train in the sky, and somebody on it lowered a blind.", log = "One blind goes down, and up again. It might have been anybody. You've waved every year since, just in case." } },
		{ "'Where does it go?'", { intelligence = 1, page = "You asked where the train in the sky goes.", log = "'Wherever they don't say no fast enough,' she says. Then she makes you practise. You say it eleven times, until she's happy with it, and miss two buses." } },
	}),
	K.card("cv_next_watch", "empty_lot", "Whose Turn Is It?", "There's a lamp on in the booth at the empty lot. A keeper is sitting there with a flask, looking at a chair. '{cvBy} did this for years,' she says. 'Alone, at the start. Do you want to see how it's done?'", {
		{ "Sit with her till nine", { willpower = 1, page = "You sat up with the empty chair until nine o'clock.", log = "Nothing happens. She says that's the whole idea. At nine she signs a book, and writes your name under hers, very small, in the same ink." } },
		{ "Bring her a blanket", { charisma = 1, page = "You brought the keeper of the lot a blanket.", log = "It's the one off your bed. She has it back to you by morning, folded, with a biscuit in it. There's a second fold in it that neither of you made." } },
	}),
	K.card("cv_next_claims", "office", "The Smallest Office", "Your class visits city hall. At the end of a corridor there's a door with a painted hand on it. '{cvBy} started this one,' says the clerk. 'You can practise in here, if you like. Go on. I'll ask you for something.'", {
		{ "Say no, thank you", { charisma = 1, page = "You said no in the smallest office in city hall, and got a stamp for it.", log = "'Would you like to do all my filing?' 'No, thank you.' He's delighted. He stamps a card for you: ONE REFUSAL, GOOD QUALITY. You keep it in your shoe." } },
		{ "Ask for time to think", { intelligence = 1, page = "You asked for time to think, and got it.", log = "'Take all you want,' he says, and he means it. The class goes home. He makes tea. An hour later you tell him your answer, and he says it's a good one." } },
	}),
	K.card("cv_next_rain", "empty_lot", "The Lot Nobody Built On", "You cut across the empty lot on the way home. Everybody else walks round it. In the long grass there's a ring where nothing grows, as wide as a big tent. Your grown-ups don't know why. They look sad about it, and then surprised.", {
		{ "Stand in the middle", { willpower = 1, page = "You stood in the ring where nothing grows, and heard a band tuning up.", log = "It's quiet. Then, for as long as it takes to breathe in, it isn't. A band, tuning up. You step out, and it's a field. You go back every year. It never does it twice." } },
		{ "Plant something in it", { luck = 1, page = "You planted a seed in the ring where nothing grows.", log = "One bean, from school, in a paper cup. You know it won't take. In June there's a red flower there that isn't a bean at all, and it opens at eight." } },
	}),
	K.card("cv_next_invitation", "carnival", "You Are Invited", "A card comes under the door with your name on it. THE NIGHT CARNIVAL. ONE AFTERNOON. There are two boxes, yes and no, the same size. On the back, in different ink: 'A friend of {cvBy}'s is a friend of ours.'", {
		{ "Tick yes", { charisma = 1, luck = 1, page = "You went to the Night Carnival for one afternoon, and it saw you home.", log = "There's a wheel, and a band, and a chair that bows. Nobody asks you to stay. At five it walks you to your own gate, holding its hat, and says it had a lovely time." } },
		{ "Tick no", { willpower = 1, page = "You said no to the Night Carnival, and it wrote back.", log = "The answer comes the same night. 'Quite right,' it says. 'Thank you for telling us.' There's a sweet in the envelope. It's the good kind." } },
	}),
}

-- (up to this card, in the story's order)
E.STOPPED = {
	{ "c10", "There was a fair in the empty lot when {first} was small. Somebody else will have to find out what it wanted." },
	{ "t12", "The Night Carnival was still open when {first} died. Iva keeps the drawings in a clock box." },
	{ "a30", "The Night Carnival outlived {first}. The people {first} got out of it still set a place." },
	{ "l08", "It was nearly over, with the Night Carnival. {first} would have liked to see the end of it." },
}

return E
