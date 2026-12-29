--[[
	MORE ARCS FOR THE EARLY ACTS (ORIGINAL GAME CONTENT). The first thirty cards of a life are
	the ones a player compares with the last life, so childhood and the awakening years get the
	most arcs to deal from. None of these has a Gate in its words: they read true in every world.
		THE YELLOW BIKE        third-hand, stolen, found, and passed on         act 1   arc_bike_*
		THE VACANT LOT         one bean in a cup, and old Mr Chu's weeds        act 1   arc_bean_*
		THE WET SOCKS          three chords, a garage, and Wan's big chance     act 2   arc_band_*
		NOTES IN THE MARGIN    somebody called K. has read this book before     act 2   arc_margin_*
	Everyone in these is an original, made for this game. Built with Events/Arc_Kit.luau.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))
local chk = A.check

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── THE YELLOW BIKE ─────────────────────────────────────────────────────────
add(A.arc({
	id = "bike", name = "The Yellow Bike", act = 1, era = "any", open = { 7, 10 },
	tokens = {
		bikeHoon = { { "@shared", "the kid who shared it with Hoon" }, { "@raced", "the kid who raced Hoon for it and won" }, "the kid who had it first" },
		bikeWhere = { { "@gave", "You let the small kid keep it" }, { "@took", "You took it back that day" }, "You found it again" },
	},
	endings = {
		on = { "A yellow bike has gone round {first}'s old street for forty years. Nobody owns it. Everybody has had it." },
		kept = { "{first} kept a yellow bike in the hall for life, and mended it every spring, and never rode it far." },
	},
	beats = {
		{ key = "1", title = "The Yellow Bike", art = "street",
			text = "A cousin's cousin's old bike has reached you at last: yellow, third-hand, with a bell that goes 'clonk'. Across the road Hoon, who has no bike, is watching you wheel it out. He is trying not to.",
			choices = {
				{ "'Hoon! One lap each!'", { charisma = 1, sanity = 2, setFlags = { "@shared" }, next = { "1b", 1 }, log = "One lap each, all summer. Hoon was faster. You had the bell. It seemed fair to both of you." } },
				{ "'Race you for it. On foot.'", { agility = 1, setFlags = { "@raced" }, next = { "1b", 1 }, log = "You won by a nose. Hoon said, 'Again tomorrow.' He said it every day. Some days you let him have a go anyway." } },
			} },
		{ key = "1b", title = "Station Hill", art = "street",
			text = "Station Hill: the steepest road in town. The yellow bike's brakes have never worked. Hoon is at the bottom, with his arms out, shouting that he'll catch you. Hoon weighs about the same as a cat.",
			choices = {
				{ "Go down it", clash = chk("agility", 1, 3, 3, "Station Hill, with no brakes"),
					win = { agility = 1, sanity = 2, setFlags = { "@hill" }, next = { "2", 1 }, log = "You flew. The bell went clonk the whole way down. Hoon didn't catch you, because you didn't need catching. Legends, both of you." },
					lose = { vitality = -3, setFlags = { "@hill" }, next = { "2", 1 }, log = "A hedge caught you. The front wheel was shaped like an egg. Hoon took it home and hammered it round. It was his first repair." } },
				{ "Walk it down, ringing the bell", { intelligence = 1, setFlags = { "@walked" }, next = { "2", 1 }, log = "Clonk, clonk, clonk, all the way down, like a very slow parade. Hoon said it was the bravest walking he'd ever seen." } },
			} },
		{ key = "2", title = "Gone", art = "street",
			text = "You left the yellow bike outside the shop for one minute. One. The pavement is very empty. The bell is lying in the gutter. Hoon picks it up and gives it to you without a word.",
			choices = {
				{ "Search every street till dark", { agility = 1, willpower = 1, setFlags = { "@searched" }, next = { "3", 2 }, log = "Hoon came too. You found four bikes, none yellow, and one very angry goose. You kept the bell in your pocket." } },
				{ "Go home and tell them", { charisma = 1, setFlags = { "@told" }, next = { "3", 2 }, log = "Nobody shouted. That was worse. 'One minute,' you said. 'It only ever takes one,' they said. You kept the bell." } },
			} },
		{ key = "3", title = "Found", art = "street", when = { minAge = 10 },
			text = "Two years on, across town, you see it: yellow, with a new red seat. A kid of six is riding it, with a grin as wide as the handlebars. The mother bought it fair, from a man at a market.",
			choices = {
				{ "'Keep it. But it needs its bell.'", { sanity = 3, charisma = 1, setFlags = { "@gave" }, next = { "4", 6 }, log = "You fitted the bell there and then. Clonk. The kid rang it all the way down the road. You walked home very light." } },
				{ "'That's my bike.'", { strength = 1, setFlags = { "@took" }, next = { "4", 6 }, log = "The mother gave it back, and was decent about it. The kid didn't cry until you were round the corner. You heard it, though." } },
			} },
		{ key = "4", title = "Too Small", art = "street", when = { minAge = 16 },
			text = "Your knees hit the handlebars of any bike that size now. Hoon is fixing engines these days, and says a yellow bike has come into his yard for scrap. It has a bell that goes 'clonk'.",
			choices = {
				{ "Mend it together, like new", { strength = 1, sanity = 2, setFlags = { "@mended" }, next = { "5", 9 }, log = "Three weekends. Hoon did the wheels. You did the paint, badly. It was yellow again, and it was faster than it had ever been." } },
				{ "'Let it go, Hoon. It's had its day.'", { intelligence = 1, setFlags = { "@scrap" }, next = { "5", 9 }, log = "Hoon nodded, and wheeled it round the back. You found out later that he never did scrap it." } },
			} },
		{ key = "5", title = "Your Turn Again", art = "street", when = { minAge = 25 },
			text = "A yellow bike is leaning on your gate, freshly painted. On the seat, a note in Hoon's writing: 'For {bikeHoon}. {bikeWhere}. Whose turn is it now?' A child from next door is watching it. Trying not to.",
			choices = {
				{ "'One lap. Then pass it on.'", { sanity = 6, charisma = 1, ending = "on", log = "The child did eleven laps. Then gave it to a smaller one, without being told. Clonk, clonk, all down the street." } },
				{ "Wheel it into the hall", { sanity = 4, ending = "kept", log = "It stands by the coats. Visitors hang their hats on it. On the first warm day each year you take it once round the block." } },
			} },
	},
}))

-- ── THE VACANT LOT ──────────────────────────────────────────────────────────
add(A.arc({
	id = "bean", name = "The Vacant Lot", act = 1, era = "any", open = { 6, 9 },
	tokens = {
		beanFirst = { { "@talked", "talked to a bean in a cup every morning" }, { "@measured", "measured a bean in a cup every morning" }, "grew a bean in a cup" },
		beanChu = { { "@asked", "You asked him before you planted" }, { "@sneaked", "You planted first and got caught" }, "He let you plant there" },
	},
	endings = {
		garden = { "There are forty plots on a vacant lot behind a laundry. Plot one has a sign: BEANS. ASK {first}." },
		cup = { "{first} grew one bean in a cup on a windowsill every year of their life, and gave each one away." },
		bench = { "A bench on a vacant lot says: MR CHU SAT HERE AND COMPLAINED. {first} paid for the letters." },
	},
	beats = {
		{ key = "1", title = "A Bean in a Cup", art = "school",
			text = "Everyone in class gets a bean in a paper cup. The tallest bean by June wins a gold star. Yours has come up bent, like a question mark. The one next to yours is already a hand high.",
			choices = {
				{ "Talk to it every morning", { charisma = 1, sanity = 2, setFlags = { "@talked" }, next = { "2", 1 }, log = "You told it the news. It grew sideways, towards you. It came ninth, and you were the only one who cried when term ended." } },
				{ "Measure it every morning", { intelligence = 1, setFlags = { "@measured" }, next = { "2", 1 }, log = "A chart, with a ruler taped to the cup. It grew two days in three. It came ninth. You had the best chart by miles." } },
			} },
		{ key = "2", title = "The Vacant Lot", art = "street",
			text = "Your bean has outgrown its cup. Behind the laundry there's a vacant lot, all weeds and one old bath. An old man called Mr Chu sits there on a crate every day, and glares at everyone equally.",
			choices = {
				{ "Ask Mr Chu if you can plant it", { charisma = 1, setFlags = { "@asked" }, next = { "3", 1 }, log = "'It's not my lot,' he said. 'Then why do you guard it?' 'Somebody has to.' He pointed with his stick. 'There. Not by the bath.'" } },
				{ "Sneak in and plant it at dusk", { agility = 1, setFlags = { "@sneaked" }, next = { "3", 1 }, log = "A stick came down across your path. 'Wrong place,' said Mr Chu. 'No sun there. Honestly. Children.' He showed you where." } },
			} },
		{ key = "3", title = "Slugs", art = "street",
			text = "Slugs. Your bean plant has four leaves left, and Mr Chu is counting slugs out loud, with what sounds a lot like respect. 'Thirty-one. They've organised.' He looks at you. 'Well, general?'",
			choices = {
				{ "Pick them off by hand, at night", { willpower = 1, strength = 1, setFlags = { "@picked" }, next = { "3b", 1 }, log = "A torch, a bucket, and Mr Chu holding the bucket and complaining. You moved all thirty-one to the far wall. Twice." } },
				{ "Plant ten more beans as spares", { intelligence = 1, luck = 1, setFlags = { "@spares" }, next = { "3b", 1 }, log = "The slugs ate three. Seven came up. By August Mr Chu was eating your beans off the plant, and calling them 'adequate'." } },
			} },
		{ key = "3b", title = "The Gold Star", art = "school",
			text = "Bean contest time again. Your bean on the vacant lot is taller than the teacher. But the rule says a bean must be in a paper cup to count. The class next door has a bean a whole hand high.",
			choices = {
				{ "Enter a cup bean, fair and square", { willpower = 1, setFlags = { "@fair" }, next = { "4", 3 }, log = "It came ninth. Again. You are the only person ever to come ninth twice. Mr Chu said ninth was a good honest number." } },
				{ "Take the whole class to the lot", { charisma = 1, sanity = 2, setFlags = { "@class" }, next = { "4", 3 }, log = "Thirty children looked up at one bean plant. The teacher gave the gold star to the lot. Mr Chu wore it on his hat for a year." } },
			} },
		{ key = "4", title = "The Sign", art = "street", when = { minAge = 11 },
			text = "There's a sign on the vacant lot: SOLD. A car park. Half the street grows things there by now. Mr Chu is on his crate, glaring at the sign as if he might win. The council meets on Thursday.",
			choices = {
				{ "Speak at the council meeting", clash = chk("charisma", 1, 4, 3, "Nine councillors and a clock"),
					win = { charisma = 1, setFlags = { "@spoke" }, next = { "5", 12 }, log = "You held up a bean. You said it had come ninth. They laughed, and then they listened. The car park got a smaller lot up the road." },
					lose = { setFlags = { "@lost" }, next = { "5", 12 }, log = "They heard you out, kindly, and built the car park. They left one strip by the wall. Mr Chu moved his crate on to it." } },
				{ "Dig up what you can and save it", { strength = 1, setFlags = { "@dug" }, next = { "5", 12 }, log = "Forty plants in buckets, all down your stairwell. The neighbours each took one. Mr Chu took the bath." } },
			} },
		{ key = "5", title = "Mr Chu's Crate", art = "street", when = { minAge = 23 },
			text = "Mr Chu died in the spring, at ninety-one, complaining. He left you his crate. {beanChu}, years ago, when you were the child who {beanFirst}. There's a seed packet nailed inside the crate.",
			choices = {
				{ "Dig plot number one again", req = { flags = { "@spoke" } }, { sanity = 5, strength = 1, ending = "garden", log = "The packet was beans, of course. You sat on the crate afterwards and glared at a slug. Somebody has to." } },
				{ "Plant one in a cup, for a child", { sanity = 5, charisma = 1, ending = "cup", log = "It came up bent, like a question mark. The child asked if that was all right. 'That's the best kind,' you said." } },
				{ "Put a bench where the crate was", { money = -1, sanity = 4, ending = "bench", log = "The council wanted 'In loving memory'. You held out for the truth. People sit on it and complain, which is what it's for." } },
			} },
	},
}))

-- ── THE WET SOCKS ───────────────────────────────────────────────────────────
add(A.arc({
	id = "band", name = "The Wet Socks", act = 2, era = "any", open = { 12, 15 },
	tokens = {
		bandGig = { { "@played", "played all three chords with your eyes shut" }, { "@talkedit", "talked to the crowd until Wan stopped shaking" }, "got through the first gig" },
		bandWan = { { "@go", "You told Wan to go" }, { "@stay", "You asked Wan to stay" }, "Wan had a choice to make" },
	},
	endings = {
		socks = { "The Wet Socks play one gig a year, in a garage. They have never learned a fourth chord. Tickets are free, and hard to get." },
		wan = { "Wan plays to thousands, and says on every stage that it started in a garage, with {first} counting in." },
		tape = { "{first} kept one tape labelled THE WET SOCKS, LIVE. It is eleven minutes long, and three of them are tuning." },
	},
	beats = {
		{ key = "1", title = "The Wet Socks", art = "home",
			text = "Dori has a drum, more or less. Wan has a guitar with five strings. You have a garage and nothing else to do. A band needs a name. Dori's wet socks are drying on the amplifier.",
			choices = {
				{ "'We're the Wet Socks.' Count us in.", { charisma = 1, sanity = 2, setFlags = { "@count" }, next = { "2", 1 }, log = "'One, two, three...' Nobody came in. 'Four,' you said. Everybody came in. It was the worst noise on the street, and yours." } },
				{ "'I'll sing. How hard can it be?'", { willpower = 1, setFlags = { "@sing" }, next = { "2", 1 }, log = "Very hard. A dog three doors down joined in. Wan said the dog had better pitch. You kept the dog on, as a Wet Sock." } },
			} },
		{ key = "2", title = "The School Fair", art = "school",
			text = "The Wet Socks' first gig: the school fair, between the cake stall and the raffle. Forty people. Wan has gone grey, and cannot feel his hands. You know three chords. The head is tapping her watch.",
			choices = {
				{ "Shut your eyes and play all three", { willpower = 1, setFlags = { "@played" }, next = { "2b", 1 }, log = "Three chords, eleven minutes. When you opened your eyes Wan was playing, and a toddler was dancing. One toddler. A crowd!" } },
				{ "Talk to the crowd till Wan's ready", { charisma = 1, setFlags = { "@talkedit" }, next = { "2b", 1 }, log = "You introduced the band, the dog, and the cake stall. By then Wan's hands were back. The cake stall got the biggest cheer." } },
			} },
		{ key = "2b", title = "The Petition", art = "home",
			text = "The neighbours have got up a petition about the garage. Fourteen names. One of them is in your own family's handwriting. The Wet Socks have until Sunday to become quieter, or better.",
			choices = {
				{ "Play the street a free concert", { charisma = 1, sanity = 2, setFlags = { "@concert" }, next = { "3", 1 }, log = "Fourteen deckchairs. You played all three chords, slowly. At the end an old man said, 'Is that the tune?' It was. He hummed it home." } },
				{ "Line the garage with egg boxes", { intelligence = 1, setFlags = { "@eggs" }, next = { "3", 1 }, log = "Three hundred egg boxes. The whole street saved them for you, which you felt was a comment. It worked. It smelled of egg all summer." } },
			} },
		{ key = "3", title = "Wan's Chance", art = "home", when = { minAge = 15 },
			text = "It turns out Wan is good. Really good. A proper band in the city has heard a tape, and wants a guitarist: Wan, and only Wan. Dori has stopped drumming. Wan is looking at you.",
			choices = {
				{ "'Go. We'll find a fifth string.'", { charisma = 1, sanity = -1, setFlags = { "@go" }, next = { "4", 3 }, log = "Wan went on the Tuesday. The garage was very quiet. Dori drummed on a bucket for a while, and then you both went home." } },
				{ "'Stay one more year. Finish school.'", { intelligence = 1, setFlags = { "@stay" }, next = { "4", 3 }, log = "Wan stayed the year. The city band waited, which told you how good Wan was. You learned a lot that year. Not a fourth chord." } },
			} },
		{ key = "4", title = "The Poster", art = "street", when = { minAge = 18 },
			text = "A poster on a wall, with a band's name in letters a foot high. Third from the left, with all six strings: Wan. They're playing your town on Saturday. {bandWan}. Dori has two tickets, and a bucket.",
			choices = {
				{ "Go, and shout the loudest", { charisma = 1, sanity = 3, setFlags = { "@went" }, next = { "5", 7 }, log = "Wan saw you from the stage, and played three chords you knew very well. Nobody else in the hall understood why you two were crying." } },
				{ "Send the old tape backstage", { luck = 1, sanity = 2, setFlags = { "@tape" }, next = { "5", 7 }, log = "'THE WET SOCKS, LIVE.' Wan played it to the whole band in the van. They wanted to know about the dog." } },
			} },
		{ key = "5", title = "One Night Only", art = "home", when = { minAge = 25 },
			text = "The garage is being sold. Dori rings. Wan rings, from a hotel somewhere. 'One night only,' they both say. You once {bandGig}. The amplifier still works. There's a sock on it.",
			choices = {
				{ "'One night a year. Every year.'", { sanity = 6, charisma = 1, ending = "socks", log = "The new owners let you keep the garage one night each spring. The dog's grandson comes. He has the family pitch." } },
				{ "'Wan, take the song with you.'", { sanity = 5, ending = "wan", log = "Wan plays it last, every night, on every tour. Three chords. The crowd sings it back. They think Wan wrote it." } },
				{ "Just play it once, and tape it", { sanity = 4, ending = "tape", log = "Eleven minutes. Three of tuning. At the end you can hear Dori say, 'Was that it?' and then all of you laughing." } },
			} },
	},
}))

-- ── NOTES IN THE MARGIN ─────────────────────────────────────────────────────
add(A.arc({
	id = "margin", name = "Notes in the Margin", act = 2, era = "any", open = { 12, 15 },
	tokens = {
		marginHow = { { "@wrote", "wrote back in pencil" }, { "@slip", "left a slip of paper at page 90" }, "answered" },
		marginSave = { { "@saved", "The library stayed open, three days a week" }, { "@books", "You carried four hundred books home in a wheelbarrow" }, "The library changed" },
	},
	endings = {
		margin = { "In a small library there's a sea story with fifty years of pencil in its margins. The newest hand is {first}'s." },
		shelf = { "{first} had a shelf at home that anyone could borrow from. The books came back with notes in. That was the rule." },
		kam = { "Old Mr Kam read his last book out loud to {first}, a chapter a week, and argued with every page." },
	},
	beats = {
		{ key = "1", title = "Notes in the Margin", art = "library",
			text = "The library's oldest sea story has pencil all down its margins. 'RUBBISH. A ship can't DO that. -K.' And on page 90: 'Anyone who gets this far, say hello. -K.' The date beside it is forty years old.",
			choices = {
				{ "Write 'Hello' underneath", { charisma = 1, luck = 1, setFlags = { "@wrote" }, next = { "2", 1 }, log = "In pencil, very small, with the date. Ms Yum the librarian was watching. She turned a page of her own, and said nothing." } },
				{ "Leave a slip of paper at page 90", { intelligence = 1, setFlags = { "@slip" }, next = { "2", 1 }, log = "'Hello. I got this far. Can a ship really not do that?' You put the book back exactly where it had been, spine out." } },
			} },
		{ key = "2", title = "An Answer", art = "library",
			text = "You take the sea story down again. Under your hello, in fresh pencil, in the same square hand: 'NO IT CAN'T. Who's asking? -K.' K. is alive. K. is in this town. K. still reads this book.",
			choices = {
				{ "Ask Ms Yum who K. is", { charisma = 1, setFlags = { "@asked" }, next = { "3", 1 }, log = "'Borrowers are private,' said Ms Yum. Then she looked at the caretaker's cupboard for exactly two seconds, and went to make tea." } },
				{ "Hide, and watch the shelf", clash = chk("agility", 1, 4, 3, "A very long Saturday"),
					win = { agility = 1, setFlags = { "@watched" }, next = { "3", 1 }, log = "Four hours behind the atlases. Then a mop, a bucket, and an old man who took the book down like greeting a friend." },
					lose = { setFlags = { "@watched" }, next = { "3", 1 }, log = "You fell asleep behind the atlases. You woke with a blanket on you, and a note: 'YOU SNORE. -K.' Square hand. A mop in the corner." } },
			} },
		{ key = "3", title = "K.", art = "library",
			text = "K. is Mr Kam, the library's caretaker, seventy-one, who has read every book in the building and has an opinion on each. You {marginHow}; he knows it was you. He leans on his mop. 'Well? Can it?'",
			choices = {
				{ "'I think the ship could, actually.'", { intelligence = 1, willpower = 1, setFlags = { "@argued" }, next = { "3b", 1 }, log = "He went purple with joy. Nobody had argued with him in forty years. You were given a list of forty books to be wrong about." } },
				{ "'What should I read next?'", { charisma = 1, sanity = 2, setFlags = { "@nextbook" }, next = { "3b", 1 }, log = "He thought for a full minute. Then he walked the whole library and came back with one thin book. It took you all winter." } },
			} },
		{ key = "3b", title = "The Missing Book", art = "library",
			text = "One book on Mr Kam's list isn't on the shelf. It was borrowed twenty years ago and never brought back. He has kept the slip all this time. The name on it is the headmaster of your school.",
			choices = {
				{ "Go and ask the headmaster for it", clash = chk("charisma", 1, 4, 3, "A headmaster, twenty years overdue"),
					win = { charisma = 1, setFlags = { "@returned" }, next = { "4", 1 }, log = "He went pink, and found it in a drawer. Mr Kam worked out the fine out loud, to the last coin, and then let him off." },
					lose = { setFlags = { "@returned" }, next = { "4", 1 }, log = "He said he'd never borrowed it. A week later it was on the library step, in a paper bag, with no note. Mr Kam smiled at the bag." } },
				{ "Buy Mr Kam another copy", { money = -1, sanity = 2, setFlags = { "@bought" }, next = { "4", 1 }, log = "Three weeks' pocket money. He looked at it for a long time. 'Wrong edition,' he said, and read it twice that week." } },
			} },
		{ key = "4", title = "Closing", art = "library", when = { minAge = 15 },
			text = "The town is shutting the library, to save money. Ms Yum is boxing books with her mouth in a thin line. Mr Kam is mopping a floor nobody will walk on. The vote is on Friday.",
			choices = {
				{ "Get the whole town to borrow a book", clash = chk("charisma", 2, 4, 3, "A town that hasn't read since school"),
					win = { charisma = 1, setFlags = { "@saved" }, next = { "5", 9 }, log = "Six hundred books out in one week. The shelves were bare. 'You can't shut a library that's empty,' said Mr Kam. They didn't." },
					lose = { setFlags = { "@books" }, next = { "5", 9 }, log = "Ninety borrowers. Not enough. So you took a wheelbarrow, and Mr Kam chose which four hundred books could not be left." } },
				{ "Save the books. Start with K.'s.", { strength = 1, setFlags = { "@books" }, next = { "5", 9 }, log = "A wheelbarrow, eleven trips. The sea story went first, inside your coat. Mr Kam carried the atlases, and complained." } },
			} },
		{ key = "5", title = "Page 90", art = "library", when = { minAge = 24 },
			text = "{marginSave}. Mr Kam is eighty now, and his eyes aren't up to small print. The sea story is on the table between you, open at page 90. Under his line and yours there is a new one, in crayon. 'Hello.'",
			choices = {
				{ "Write back to the crayon", { sanity = 6, charisma = 1, ending = "margin", log = "'Hello. Can a ship do that?' you wrote. Mr Kam snorted. 'Don't lead the witness,' he said. He was very pleased." } },
				{ "Read to Mr Kam, a chapter a week", { sanity = 5, intelligence = 1, ending = "kam", log = "He interrupted every page. 'RUBBISH.' You wrote it in the margin for him, and signed it K. He checked your spelling." } },
				{ "Start a shelf of your own", { sanity = 4, ending = "shelf", log = "By the door, with a pencil on a string. The first book to come back had one word in it, on page one. 'Hello.'" } },
			} },
	},
}))

return out
