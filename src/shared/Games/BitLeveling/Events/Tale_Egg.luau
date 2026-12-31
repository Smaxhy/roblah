--[[
	TALE: VICTOR (school, fourteen to eighteen; anybody; Tales.luau). One egg to every pair, and on
	Friday it goes off the roof. You've been put with your rival, who has already drawn a face on it.
	A talk, a bus ride with an egg in your arms, ten seconds on the edge of a roof; and thirteen years
	on, a parcel, or a small girl with her arm out who won't let go.
	How it can end: the egg that won, or the one that nobody could bring themselves to drop.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

return {
	T.card({
		id = "tl_egg_1", art = "school", takesSlot = true,
		when = { minAge = 14, maxAge = 18 },
		title = "One Egg to Every Pair",
		text = "Every pair in science gets one egg. On Friday it goes off the roof of the school, four floors down, and it mustn't break. You don't get to pick who you work with. You've got {lsRival}. {lsRival} has already drawn a face on it.",
		play = {
			kind = "talk", who = { role = "rival" }, start = "a",
			nodes = {
				a = { say = "His name's Victor. Because he's going to win. Don't hold him like that.", mood = "stern", replies = {
					{ "'It's an egg.'", to = "b" },
					{ "'He's got your eyebrows.'", to = "b", warm = 1 },
					{ "'What's the plan?'", to = "c", warm = 1 },
				} },
				b = { say = "That's what the other pairs say about theirs. Look at them. Omelets, every one. Are we doing this, or not?", mood = "smirk", replies = {
					{ "'We're doing it. Properly.'", to = "c", warm = 1 },
					{ "'I'm doing it. You can watch.'", to = "d" },
				} },
				c = { say = "I say a box with springs in. And you're going to say a parachute. You always say a parachute.", mood = "curious", replies = {
					{ "'Springs AND a parachute.'", ends = 1 },
					{ "'Because it's always a parachute.'", ends = 2 },
				} },
				d = { say = "Fine. Then I'll get my own egg, and we'll see whose Victor is left on Friday.", mood = "resolute", replies = {
					{ "'Fine.'", ends = 3 },
					{ "'...Sit down. What's your plan?'", to = "c", warm = 1 },
				} },
			},
		},
		choices = {
			{ label = "Springs and a parachute", result = { intelligence = 2, person = { role = "rival", bond = 6 }, log = "It took till nine at night. It looked like a spider in a wedding dress. You were both extremely proud of it, and neither of you said so.", setFlags = { "tl_egg_both" }, trigger = "tl_egg_2" } },
			{ label = "A very good parachute", result = { intelligence = 1, luck = 1, person = { role = "rival", bond = 3 }, log = "You made it out of your second-best shirt. {lsRival} cut a hole in the middle of it, on purpose. 'For the wind,' they said. You looked it up that night. They were right.", trigger = "tl_egg_2" } },
			{ label = "One each, then", result = { willpower = 2, person = { role = "rival", bond = -3 }, log = "So now there were two Victors. Yours had a mustache.", setFlags = { "tl_egg_two" }, trigger = "tl_egg_2" } },
		},
	}),
	T.card({
		id = "tl_egg_2", art = "bus",
		title = "Victor Takes the Bus",
		text = "Victor has to get home, and back again in the morning. The bus is full. There's a man with a ladder, and eleven very small children, and the driver has never liked Fridays. You hold Victor against your chest with both arms.",
		play = { kind = "hands", how = "hold", stat = "agility", level = 2, seconds = 9, skin = "carry", line = "Not too tight, and not too loose.", button = "Hold", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "Not a mark on him", result = { agility = 2, log = "At the last corner the ladder went over your head, and you went under it like a dancer. A very small child clapped. Victor didn't have a mark on him.", trigger = "tl_egg_3" } },
			{ label = "A very small crack", result = { agility = 1, sanity = -1, log = "It was only a small one. You put a bandage on it, the kind with stars. He looked as if he'd been in a fight, and won.", setFlags = { "tl_egg_star" }, trigger = "tl_egg_3" } },
			{ label = "Victor the Second", result = { luck = 1, charisma = 1, log = "At seven in the morning you were in a shop, with a pen. 'What are you doing to that egg?' said the man. 'Nothing,' you said, and drew the eyebrows on. {lsRival} knew at once. 'His eyebrows were smaller,' they said. They didn't tell.", setFlags = { "tl_egg_second" }, trigger = "tl_egg_3" } },
		},
	}),
	T.card({
		id = "tl_egg_3", art = "rooftop",
		title = "Four Floors",
		text = "The whole school's looking up at you. Nine eggs have gone over the edge, and there are nine wet places on the ground. You hold Victor out. The wind gets up. 'Not yet,' says {lsRival}. 'Next!' shouts the teacher. 'You've got ten seconds!'",
		play = { kind = "clock", seconds = 10, late = 4, line = "The wind's going round." },
		choices = {
			{ label = "Wait till {lsRival} says", result = { charisma = 2, sanity = 2, person = { role = "rival", bond = 10 }, log = "'Now,' said {lsRival}. You let go. It took forever. He came down on his box, rolled over twice, and stopped. The teacher opened the lid. Nobody breathed. 'Well,' she said. 'He's smiling.' You'd drawn that on.", page = "You and {lsRival} dropped an egg off a roof. It smiled the whole way.", setFlags = { "tl_egg_won" }, schedule = { event = "tl_egg_4", inYears = 13 } } },
			{ label = "Let go right now", result = { luck = 3, person = { role = "rival", bond = 2 }, log = "The wind took him, and he went UP. Nobody had ever seen an egg go up. He went over the gym, and over the road, and in at a window of the town office. He came down in somebody's hat. He wasn't broken. It's still the record.", page = "Your egg went up. It's still the school record.", setFlags = { "tl_egg_won" }, schedule = { event = "tl_egg_4", inYears = 13 } } },
			{ label = "'I can't. He's got a face.'", result = { willpower = 3, person = { role = "rival", bond = 12 }, log = "You put him back in your pocket, in front of four hundred people. 'That's a zero,' said the teacher. {lsRival} looked at you for quite a long time. 'Good,' they said.", page = "You wouldn't drop the egg. It was the best zero that you ever got.", setFlags = { "tl_egg_kept" }, schedule = { event = "tl_egg_5", inYears = 13 } } },
			{ label = "Your arm got tired", result = { sanity = -2, luck = 1, log = "A pigeon landed on your arm. That did it. Ten wet places. {lsRival} went down and stood next to it with their cap off. Nobody laughed. Well, the pigeon did.", page = "You dropped an egg off a roof because of a pigeon.", setFlags = { "tl_egg_lost" }, schedule = { event = "tl_egg_5", inYears = 13 } } },
		},
	}),
	T.card({
		id = "tl_egg_4", art = "home",
		when = { flags = { "tl_egg_won" } },
		title = "Still Winning",
		text = "A parcel comes, with no letter in it. It's a box with springs, very old, and in the box is an egg with a face. It's a wooden one this time. On the bottom it says VICTOR. STILL WINNING. Then there's the name of a hill, and a day, and BRING A PARACHUTE.",
		choices = {
			{ label = "Go, and bring a parachute", result = { sanity = 5, charisma = 1, log = "There were nineteen people on the hill, and they'd all been in that class. Everybody had an egg. It turned out that everybody had always wanted another go. You came second. You're still arguing about it.", page = "Once a year there are nineteen people on a hill, with eggs. You came second.", setFlags = { "tl_k_egg" } } },
			{ label = "Send a better egg back", result = { intelligence = 2, sanity = 3, log = "You made it out of bread. It had a hat. It took three weeks, and it was twice as good. A month later there was another parcel. It's been going on for years now. Neither of you has ever put a letter in.", page = "You've been sending the same person eggs for years. There's never been a letter.", setFlags = { "tl_k_egg" } } },
			{ label = "Stand him by the window", result = { sanity = 2, willpower = 1, log = "You didn't go. You meant to. He stands where he can see out. When it's windy, you turn him round.", page = "There's a wooden egg by your window. When it's windy, you turn him round." } },
		},
	}),
	T.card({
		id = "tl_egg_5", art = "school",
		when = { notFlags = { "tl_egg_won" } },
		title = "It's Got a Face",
		text = "You're walking past your old school. There's a crowd in the yard, and they're all looking up. A small girl's on the roof with her arm out, and she isn't letting go. 'I CAN'T!' she shouts. 'IT'S GOT A FACE!' The teacher looks round for help. She's been here a long time. She looks at you. 'Oh,' she says. 'It's YOU.'",
		choices = {
			{ label = "'SHE'S RIGHT!' you shout", result = { charisma = 2, sanity = 4, log = "There was a silence. Then somebody at the back said, 'Mine's got a face as well.' Nobody dropped anything that Friday. The teacher gave the whole class a zero. She's got the list up on her wall.", page = "You shouted at a school, and nobody dropped their egg.", setFlags = { "tl_k_egg" } } },
			{ label = "Hold your coat out", result = { agility = 2, sanity = 3, log = "'LET GO!' you shouted. 'I'VE GOT HIM!' You'd never been less sure of anything. He came down four floors, right in the middle, with hardly a noise at all. She ran down all the stairs to get him. She let you hold him for a minute.", page = "You caught an egg in your coat, from four floors up.", setFlags = { "tl_k_egg" } } },
			{ label = "Tell her about pigeons", result = { intelligence = 1, sanity = 1, log = "'WATCH OUT FOR THE PIGEONS,' you shouted. It was the only thing that you knew about it. There was a pause. Then, from the roof, very small: 'Thank you.'", page = "You warned a small girl about pigeons. You're the only one who knows." } },
		},
	}),
}
