--[[
	HOW THE SHATTERED SKY'S STORY ENDS, AND WHAT IT LEAVES (BitLeveling, ORIGINAL GAME CONTENT; SkyStory.luau).
	Five ends, one of them hidden, each in two ways (the answer on its last card). The shape is CarnivalEnds'.
]]

local K = require(script.Parent:WaitForChild("LifeStoryKit"))

local E: any = {}

E.ORDER = { "seam", "weather", "street", "walk", "herd_home" }
E.ENDS = {
	seam = {
		title = "The Seam",
		told = "Sixty islands came down and lay side by side, and somebody walked from the snow to your front door in one afternoon.",
		place = { k = "wall", at = "pond", text = "It used to be a long way down." },
		door = { k = "district", name = "the seam", line = "Anywhere along the seam, a kitchen door is open for you.", why = "you brought the islands down" },
		after = {
			hedge = { "In spring even the oldest pilots need a map to find the seam.", "The last two islands of the Shattered Sky touched on Sunday. A hedge has been planted." },
			path = { "People stop at the brass pins to read how far apart their kitchens used to be.", "There's a stone path where the edge of the Shattered Sky was. Bring good shoes." },
		},
		fate = { "fate_sy_seam", "The Seam", 4, "Brought sixty broken islands down out of the sky, and laid them side by side.", "{first} lived to see people walk where they used to jump.", "Send the wind back into the land, and lower the fields." },
		next = "There's a line of brass pins in a meadow outside the city. Your grandmother says there was a mile of air there once. She holds your hand when you cross it.", gift = "vitality",
	},
	weather = {
		title = "Different Weather",
		told = "The islands stopped where they liked it best. Snow came down to the fruit farms, and warm plums went up.",
		place = { k = "door", at = "plaza", text = "TODAY: SNOW ABOVE, PLUMS BELOW." },
		door = { k = "person", name = "the high farms", line = "The high farms send you a basket every summer, and won't hear of money.", why = "you let them keep their snow" },
		after = {
			weather = { "A new rider learns to pack both a scarf and a sun hat.", "The Shattered Sky prints its first weather book. It has sixty pages, one for each island." },
			soft = { "You spend quiet days handing lost gloves back to their owners.", "Lost a glove up there? Ask on Soft Quay. Somebody has it, and is glad to see you." },
		},
		fate = { "fate_sy_weather", "Different Weather", 4, "Let sixty islands choose how high they wanted to live.", "{first} always packed both a scarf and a sun hat.", "Send the wind back into the land, and keep the heights." },
		next = "On the day you're born it snows on one half of the street, and somebody up there sends plums to say sorry.", gift = "charisma",
	},
	street = {
		title = "A Street That Moves",
		told = "One long floor crossed the whole sky, and anybody could get on. Your old rope bench was on it.",
		place = { k = "door", at = "hq_entrance", text = "PLEASE SIT. IT'S MOVING, NOT YOU." },
		door = { k = "job", id = "construction", name = "the moving floor", line = "The crew of the moving floor would give you a shift tomorrow.", why = "you laid the first plank" },
		after = {
			first_shift = { "Every morning somebody saves the bench for a worker on their first day.", "The moving street of the Shattered Sky carried its ten thousandth rider. She brought a chair of her own." },
			gave_bench = { "A place to sit becomes part of every new stop.", "Every stop in the Shattered Sky has a bench now. Nobody remembers who asked for it." },
		},
		fate = { "fate_sy_street", "A Street That Moves", 4, "Laid a floor across the whole sky, so that nobody had to be brave to visit their aunt.", "{first} saved a seat for whoever was new.", "Turn the wind into a road, or lay a floor on the river of air." },
		next = "High up, a street goes by. You wave at it from your cot, and a whole row of people on a bench waves back.", gift = "luck",
	},
	walk = {
		title = "The Long Walk",
		told = "You put a stone outside every lonely door in the sky. After that you could walk the whole of it, and it took all summer.",
		place = { k = "wall", at = "pond", text = "Sign the book. Take your time." },
		door = { k = "person", name = "the walkers", line = "Whoever walks the stones knows your name, and moves up on the step.", why = "you put a stone at every door" },
		after = {
			journey = { "People start leaving little books at each stone for walkers to sign.", "Two old riders walked all sixty islands this summer. They say the third bell is the best." },
			rest_yard = { "Your old water bucket wears through. The next walker brings a new one.", "Sore feet? The first yard on the long walk has a bench, a bucket and no clock." },
		},
		fate = { "fate_sy_walk", "The Long Walk", 4, "Set a chain of stones through the sky, close enough to reach on foot.", "{first} walked slowly enough to hear every bell.", "Turn the wind into a road, and build it out of stones." },
		next = "The children in your street can hop before they can walk. It's the stones. Everybody has an aunt six stones up.", gift = "agility",
	},
	herd_home = {
		title = "Beyond The Bend",
		told = "You opened the river of air, and something out past the sky answered. A whole lost herd of whales came home by it.",
		place = { k = "wall", at = "plaza", text = "Lamps down, please. They have calves." },
		door = { k = "person", name = "Tidehome", line = "The old whale turns her head when you come to the wharf. She does it for nobody else.", why = "you found the way home for her herd" },
		after = {
			herd = { "The calves learn to wait five minutes for their turn at the dock.", "The lamps of the Shattered Sky went out for one night. Forty whales went by in the dark." },
			nursery = { "The last blank spot on the map gets a name, the Cradle Bend.", "The new map of the Shattered Sky has a quiet place on it. Please don't blow the horn there." },
		},
		fate = { "fate_sy_herd", "Beyond The Bend", 5, "Let the wind go free, and a lost herd of sky whales followed it home.", "{first} turned down the lamps, and the whole sky went by.", "Mark the old river, count the silent beats, cut a test vent, share the count, and let the whale choose." },
		next = "The night you're born every window in the street goes dark at once. Nobody is afraid. They're all outside, looking up, and something very big is singing.", gift = "willpower",
	},
}

E.NEXT_AGE = { 10, 13 }
E.NEXT = {
	K.card("sy_next_seam", "skyc_field", "The Brass Pins", "Your class walks along a line of brass pins in the grass. 'On this side it always snowed,' says the teacher. 'On that side they'd never seen any. Then {syBy} brought the islands down.' You have one foot on each side.", {
		{ "Jump over it", { agility = 1, page = "You jumped over the seam, where there used to be a mile of air.", log = "You take a run at it, as if it was still a mile. The whole class does it after you. The old man who sweeps the path claps every single one." } },
		{ "Count the pins", { intelligence = 1, page = "You counted the brass pins along the seam, and somebody had left a glove on the last one.", log = "There are four hundred and six. On the last one hangs a yellow glove, very old. You leave it there. It looks like it's waiting for somebody." } },
	}),
	K.card("sy_next_weather", "skyc_quay", "A Basket From Above", "A basket comes down on a rope outside your window. Somebody up there has got the wrong street. There are warm plums in it, and a note: 'For {syBy}, as always.'", {
		{ "Send something back up", { charisma = 1, page = "You sent your own scarf up in a basket, and got a plum stone back.", log = "You put your scarf in and pull twice. Up it goes. Next year the basket comes to your window on purpose, with a hat in it, too big, and a plum stone to plant." } },
		{ "Find the right street", { intelligence = 1, page = "You carried a basket of plums to the right door.", log = "It takes all afternoon. The door is an old lift hut, and nobody lives there now. The woman who sweeps it says to eat them, then. So you do, on the step, the two of you." } },
	}),
	K.card("sy_next_street", "skyc_whale", "The Floor Goes By", "The moving street comes low over the school today. There's one free place on an old rope bench. 'That's for whoever is new,' the conductor calls. '{syBy} said so. Are you new?'", {
		{ "Say yes, and get on", { luck = 1, page = "You rode the moving street round the whole sky on the bench for somebody new.", log = "You go all the way round. It takes five minutes, and it's most of the world. When you get off you're not new any more, and a boy with a lunch box is." } },
		{ "Give the place to somebody", { charisma = 1, page = "You gave the bench on the moving street to somebody who needed it more.", log = "There's a girl behind you with a cast on her leg. She waves from up there until you can't see the hand any more, only the waving." } },
	}),
	K.card("sy_next_walk", "skyc_stones", "Sixty Bells", "At the bottom step of the long walk there's a small book on a string. The first page says: 'Walk it slowly. {syBy}.' A bell rings, high up, and then one above that.", {
		{ "Walk to the first bell", { agility = 1, page = "You walked to the first bell on the long walk, and signed the book.", log = "It's nine stones. On the fifth you look down, and on the sixth you don't. You ring the bell so hard that somebody rings back." } },
		{ "Read the book", { intelligence = 1, page = "You read the walkers' book at the first stone from front to back.", log = "'Hot.' 'Rained.' 'Asked her on the ninth stone. She said yes.' 'Third bell is the best.' You write: 'Eleven years old. Will be back.'" } },
	}),
	K.card("sy_next_herd_home", "skyc_herd", "Lamps Down", "Somebody knocks on every door in the street. 'Lamps down, please, they're coming by.' You stand outside in the dark. 'That's what {syBy} started,' your neighbor whispers. Then half the stars go out, because something is in front of them.", {
		{ "Sing back", { charisma = 1, luck = 1, page = "You sang to a herd of whales going over your house, and one of them answered.", log = "You only know one song, and it's about a bus. You sing it anyway. The smallest one slows down. For years after that, once a winter, something hums about a bus." } },
		{ "Keep very still", { willpower = 1, page = "You kept so still that a young whale looked at you.", log = "It comes low, over the roofs, slower than the rest. It has one eye the size of your door. It looks at you the way you look at a cat. Then it goes after its mother." } },
	}),
}

-- (up to this card, in the story's order)
E.STOPPED = {
	{ "t08", "{first} once sorted ropes on a quay in the sky. The glove hook still has a name on it." },
	{ "a12", "The islands were still climbing when {first} died. Somebody has the frame, and two pins to look for." },
	{ "a29", "The great pump outlived {first}, but not by much. The crew had the notes." },
	{ "l03", "The islands had stopped climbing. {first} would have liked to see what they did next." },
}

return E
