--[[
	THE OPENING: WORDS AND THREADS (BitLeveling, ORIGINAL GAME CONTENT). The data behind
	Opening.luau (the deal, the tokens, the NEXT GOAL) and Events/Opening_Threads.luau (the cards).

	THE DAY THE GATES OPENED. Right after the birth, one card says where this life stands in the
	world's story (how long before or after the first Gate it was born) and how its own family is
	tied to that day (TIES: a grandparent who saw the first Gate, a parent who stood in the first
	cordon, a family that ran from a Gate, an aunt or uncle lost in a Dungeon Break...). The tie is
	dealt from the birth year and the family it was born into.

	THE THREAD. The same card hands the life a small mystery (THREADS: a locket that hums, a
	sealed letter for the twelfth birthday, a lost Hunter's licence, a mark on the hand, a compass
	that never points north). It comes back at Rank Day (12), at the licence (16), in the
	twenties, and pays off in the thirties with a real choice: three endings, each with its own
	reward and a KEEPSAKE the next life is born with. A thread left open at death is handed on:
	the next life finds the same thing, and the mystery goes on.

	Beats: { title, text, choices = { { label, result } } }. Beat 0 is the opening card (its text
	follows {opDay} {opTie}), 1 Rank Day, 2 the licence, 3 the twenties, 4 the payoff (each of its
	choices names an `ending` and the KEEPSAKE it leaves). Nobody under 13 is in any danger here.
	Every name is the game's own; the Gates' own history is only ever the news.
]]

local D = {}

-- ── the family's tie to the day the Gates opened ──
-- era: "before" (born before the first Gate), "gate" (born the year it opened, or the next),
-- "after". who: the words a tie uses for the person it's about ({kin} the living family member
-- who hands over the thread's thing, {lost} an aunt or uncle). origin: weight x4 for these births.
D.TIES = {
	{ id = "dreams", eras = { before = true }, text = "Your grandmother keeps dreaming of a blue door in the sky. Everyone laughs. Not for long." },
	{ id = "quiet", eras = { before = true }, text = "For now, your family's life is quiet and ordinary. The sky is just the sky." },
	{ id = "watcher", eras = { before = true }, text = "{kinC} is a light sleeper, and some nights stands at the window, watching the sky, not sure why." },
	{ id = "saw_first", eras = { gate = true, after = true }, text = "Your grandfather saw the first Gate open from a bus stop. He still tells the story every New Year." },
	{ id = "nurse", eras = { gate = true, after = true }, origin = { "doctor" }, text = "{kinC} was a nurse on the night the first Gate opened, and never talks about it." },
	{ id = "cordon", eras = { gate = true, after = true }, origin = { "military" }, text = "{kinC} stood in the first line around the first Gate, and still keeps the dented helmet." },
	{ id = "ran", eras = { gate = true, after = true }, origin = { "single", "ordinary" }, text = "When a Gate opened on their street, your family ran with one bag each and started again here." },
	{ id = "first_hunter", eras = { after = true }, text = "{kinC} was one of the first Hunters, and still has the scars to prove it." },
	{ id = "lost_break", eras = { after = true }, text = "{lostC} went missing in a Dungeon Break before you were born. The family keeps a candle lit." },
	{ id = "snack_shop", eras = { after = true }, origin = { "shop" }, text = "{kinC} sells snacks to Hunters outside the Gate cordons. Business is good, and a little scary." },
	{ id = "walls", eras = { after = true }, origin = { "wealthy" }, text = "Your family got rich building walls around Gates. Everyone says you're lucky." },
}

-- ── the mysteries ──
local function beat(title: string, text: string, choices: { any }): any
	return { title = title, text = text, choices = choices }
end
local function pick(label: string, result: any, hint: string?): any
	return { label = label, result = result, hint = hint }
end
-- a payoff's ending: its flag (ot_end_<thread>_<ending>) and the keepsake it leaves
local function ending(id: string, keep: string, label: string, result: any, hint: string?): any
	return { label = label, result = result, hint = hint, ending = id, keep = keep }
end

D.THREAD_ORDER = { "locket", "letter", "licence", "mark", "compass" }
D.THREADS = {
	locket = {
		name = "The Humming Locket",
		item = "the locket",
		eras = { before = true, gate = true, after = true },
		open = "The locket still hums. Nobody ever found out why.",
		heir = "{heir} still carries the locket. It hums when Gates are near.",
		beats = {
			[0] = beat("The Humming Locket", "{opKinC} hangs an old silver locket over your cot. It hums three notes whenever a train passes. One night a fourth note answers from the baby monitor. Nobody can open the locket.", {
				pick("Grab the locket", { luck = 2, log = "Your tiny fist closes round it. The humming stops, as if it's listening. {opTease}" }),
				pick("Fall asleep to the hum", { willpower = 2, log = "The hum sounds like a lullaby. You sleep better than any baby on the street. {opTease}" }),
			}),
			[1] = beat("The Locket Wakes", "On the way home from Rank Day, the locket in your pocket turns warm. When you hold it next to your new rank card, it hums one clear note, like it's saying hello.", {
				pick("Hum back", { willpower = 2, log = "You hum the same note. The locket goes quiet and warm, like a cat that got its way." }),
				pick("Ask {opKin} about it", { intelligence = 2, log = "{opKinC} sighs. 'It came from a shop that closed the week the Gates opened. That's all I know.'" }),
			}),
			[2] = beat("The Locket Opens", "At the Association office, the clerk stares at your locket. 'That's mana stone,' she says. 'Very old.' She taps it once, and it clicks open. Inside is a tiny map of a street you've never seen.", {
				pick("Keep the map to yourself", { intelligence = 2, log = "You copy the map into the back of a notebook, then hide the notebook too." }),
				pick("Show the clerk the map", { charisma = 2, log = "She copies it into a file marked ODD THINGS. 'Come back if it gets louder,' she says." }),
			}),
			[3] = beat("The Humming Street", "You find the street from the map: a quiet lane with an old Gate scar on one wall, like a burn. The locket hums so loud that people turn and look. Something behind the wall is humming back.{nc}", {
				pick("Come back with friends", { vitality = 3, charisma = 1, log = "Three friends, two torches, one plan. The wall hums all night. Next time, you'll be ready." }),
				pick("Leave a note on the wall", { willpower = 3, log = "You chalk WHO ARE YOU? on the bricks. In the morning, the chalk has been rubbed out, very neatly." }),
			}),
			[4] = beat("The Second Locket", "The scar opens into a tiny, quiet Gate, the kind the Association calls a pocket. Inside, on a stone shelf, lies a second locket, the twin of yours. When the two touch, both stop humming, for good.{nc}", {
				ending("keep", "twin_lockets", "Keep both lockets", { luck = 4, maxHealth = 10, log = "You wear them together. The quiet feels like a promise kept." }, "+4 Luck, +10 Most Health"),
				ending("give", "lane_name", "Give the twin to the Association", { money = 25, charisma = 2, log = "The Association pays well, and names the little Gate after your family." }, "+25 money, +2 Charisma"),
				ending("leave", "quiet_heart", "Leave them on the shelf together", { willpower = 5, vitality = 2, log = "You close the shelf. Whoever made them, they're together now. You walk home lighter." }, "+5 Willpower, +2 Vitality"),
			}),
		},
	},
	letter = {
		name = "The Sealed Letter",
		item = "the sealed letter",
		eras = { before = true, gate = true, after = true },
		open = "The clock tower's door still waits for a knock.",
		heir = "{heir} keeps the old letters in a tin. The tower is still there.",
		beats = {
			[0] = beat("The Sealed Letter", "{opKinC} tucks a sealed letter into your baby book. On the front, in neat writing: ‘For your twelfth birthday. Not one day sooner.’ No stamp. Just a tower drawn in blue ink and a return address on the coast.", {
				pick("Chew the corner", { luck = 2, log = "{opKinC} saves the letter just in time. One corner stays a little bent forever. {opTease}" }),
				pick("Smile at {opKin}", { charisma = 2, log = "{opKinC} smiles back and puts the letter up high. {opTease}" }),
			}),
			[1] = beat("The Letter, at Last", "Rank Day is also the day you may open the letter. Inside: 'Whatever the orb says, it's only a number. When you're grown, find the clock tower on the hill. Knock three times.' No name. Just a little drawn key.", {
				pick("Read it again and again", { intelligence = 2, log = "You know it by heart before bedtime." }),
				pick("Keep it with your rank card", { willpower = 2, log = "Letter and card, side by side. Both say who you might be." }),
			}),
			[2] = beat("The Second Letter", "A second letter comes on your sixteenth birthday. Same writing, no stamp: 'The tower door has no handle. That's on purpose. Knock, and say your name.'", {
				pick("Go and knock now", { agility = 2, log = "You knock. Nothing. But high up in the tower, a light comes on." }),
				pick("Wait until you're ready", { intelligence = 2, log = "You put both letters in a tin. Not yet. But soon." }),
			}),
			[3] = beat("The Letter Keepers", "The tower door opens for you. Inside are thousands of letters, all to children, all waiting. A tired old woman, Odile Varga, says she is the last of the Letter Keepers. 'We started the year the Gates opened.'", {
				pick("Help her deliver them", { charisma = 3, log = "You deliver forty letters in a month. Thirty-nine people cry. One laughs so hard she has to sit down." }),
				pick("Ask who wrote yours", { intelligence = 3, log = "Odile smiles. 'Someone who loved you before you were born. That's all the rules let me say.'" }),
			}),
			[4] = beat("The Key to the Tower", "Odile is retiring. She holds out the tower's key. 'Someone has to keep writing,' she says. 'Children still need a letter that says it's only a number.'", {
				ending("keep", "tower_key", "Take the key", { charisma = 5, intelligence = 2, log = "You become the newest Letter Keeper. Your first letter takes a week to write." }, "+5 Charisma, +2 Intelligence"),
				ending("one", "your_letter", "Write one letter, then go", { willpower = 3, luck = 3, log = "You write one letter, to a child not born yet, and leave the key on the desk." }, "+3 Willpower, +3 Luck"),
				ending("pass", "keepers_friend", "Find someone younger", { charisma = 3, money = 10, log = "You find a girl from your street who loves stories. Odile likes her at once." }, "+3 Charisma, +10 money"),
			}),
		},
	},
	licence = {
		name = "The Missing Licence",
		item = "the old licence",
		-- (a Hunter lost before this life began: only lives born a few years after the first Gate)
		eras = { after = true },
		minBorn = 3,
		open = "Somewhere, {opLost} may still be out there.",
		heir = "{heir} keeps the old licence on a shelf, next to the family photos.",
		beats = {
			[0] = beat("The Missing Licence", "{opKinC} keeps an old Hunter's licence in a shoebox. It belonged to {opLost}, who went missing on a Gate job. Someone scratched a tiny bell beside the licence number.", {
				pick("Reach for the photo", { luck = 2, log = "You grab the photo and won't let go. {opKinC} laughs for the first time in weeks. {opTease}" }),
				pick("Fall asleep on the box", { vitality = 2, log = "You fall asleep with your cheek on the lid. The box stays by your bed after that. {opTease}" }),
			}),
			[1] = beat("A Name on File", "After Rank Day, the tester sees your family name and goes quiet. 'There was a Hunter with that name,' she says. 'One of the brave ones, back at the start.' She gives you a small badge from her own desk.", {
				pick("Ask about {opLost}", { intelligence = 2, log = "'Fast, funny, and always first through the Gate,' she says. 'Like you'll be, maybe.'" }),
				pick("Pin the badge on", { willpower = 2, log = "You wear it every day. Nobody at school knows what it means. You do." }),
			}),
			[2] = beat("MISSING", "At the licence office, the clerk finds an old file under your family name. One word is stamped across it: MISSING. Under it, a Gate code, 0-117, and a note: 'Last seen at the bottom of the stairs.'", {
				pick("Ask for a copy", { intelligence = 2, log = "The clerk makes you a copy, and tells you not to say who gave it to you." }),
				pick("Look for the old team", { charisma = 2, log = "The file lists one teammate who retired: a Hunter called Brannoc Hale." }),
			}),
			[3] = beat("Brannoc Hale", "Brannoc Hale runs a noodle stall now. When he sees the old licence, he puts down his ladle. 'Gate 0-117 had a door at the bottom that we never opened. {opLostC} went to look. We waited three days.'{nc}", {
				pick("Ask him to show you where", { vitality = 3, log = "He draws the way on a napkin, very carefully, and won't take your money for the noodles." }),
				pick("Thank him and listen", { charisma = 3, log = "He tells stories until the stall closes. {opLostC} was brave, and very, very bad at cooking." }),
			}),
			[4] = beat("The Door at the Bottom", "Gate 0-117 opens again, after all these years. At the bottom of the stairs is the door. Scratched into it, deep: {opLost}'s name, and the words I GOT OUT THE OTHER WAY.{nc}", {
				ending("door", "open_door", "Open the door", { strength = 3, agility = 3, maxHealth = 10, log = "Behind the door: a long tunnel, then daylight, in a field far from the city. {opLostC} walked out here once. Maybe still out there." }, "+3 Strength, +3 Agility, +10 Most Health"),
				ending("home", "two_licences", "Take the licence home", { willpower = 5, money = 10, log = "You put the old licence next to yours on the shelf. Two Hunters, one family name." }, "+5 Willpower, +10 money"),
				ending("news", "family_letter", "Tell the newspapers", { charisma = 4, money = 20, log = "The story runs everywhere. Weeks later, a letter comes from far away, in handwriting {opKin} knows at once." }, "+4 Charisma, +20 money"),
			}),
		},
	},
	mark = {
		name = "The Mark on Your Hand",
		item = "the mark on your hand",
		eras = { before = true, gate = true, after = true },
		open = "Somewhere, six other people still carry the same mark.",
		heir = "{heir} was born with a pale mark on one hand. Just like yours.",
		beats = {
			[0] = beat("The Mark on Your Hand", "You're born with a pale mark on your left hand, like a tiny open door. When the nurse closes the nursery door, the mark fades. She opens it. The mark comes back.", {
				pick("Grab {opKin}'s finger", { vitality = 2, log = "You grip hard. {opKinC} laughs. 'Strong already.' {opTease}" }),
				pick("Wave the hand around", { luck = 2, log = "The mark catches the light like silver. Just for a second. {opTease}" }),
			}),
			[1] = beat("The Mark Glows", "When you touch the orb on Rank Day, the mark on your hand glows blue. The tester writes something in a small notebook and closes it fast.", {
				pick("Ask what she wrote", { charisma = 2, log = "'Just a note,' she says. 'Probably nothing.' She doesn't look like it's nothing." }),
				pick("Hide your hand", { willpower = 2, log = "You keep your hand in your pocket all the way home. It feels warm." }),
			}),
			[2] = beat("The Itch", "The mark itches when a Gate opens nearby. Today it itches before the news says anything. Ten minutes later, a Gate opens across town.{nc}", {
				pick("Tell the Association", { charisma = 2, log = "They take a photo of your hand and say thank you, a little too politely." }),
				pick("Keep a secret notebook", { intelligence = 2, log = "Date, time, itch. You write it all down. The mark is right every time." }),
			}),
			[3] = beat("The Same Mark", "On the night bus, the driver's hand is on the wheel, and on it is your mark. His name is Teodor Quill. 'There are seven of us that I know of,' he says. 'All born the same week.'", {
				pick("Find the other five", { luck = 3, log = "It takes a year of phone calls. In the end, all seven of you meet in a cafe, and nobody knows what to say." }),
				pick("Learn what he knows", { intelligence = 3, log = "Teodor has a box of notes, older than you are. Half of it is guesses. Some of it is right." }),
			}),
			[4] = beat("Seven Hands", "All seven of you stand round a brand-new Gate in a park. Your marks glow. The Gate shrinks, and closes, quiet as a door. Seven people, one week, one gift: together, you can close small Gates.{nc}", {
				ending("team", "seven_marks", "Start a team of seven", { charisma = 3, strength = 2, money = 15, log = "The Seven Hands close nine Gates in their first year. Nobody gets hurt in any of them." }, "+3 Charisma, +2 Strength, +15 money"),
				ending("world", "famous_hand", "Tell the whole world", { charisma = 5, money = 20, log = "Your hand is on every news channel by dinner. The Association calls twelve times." }, "+5 Charisma, +20 money"),
				ending("quiet", "quiet_mark", "Help, but in secret", { willpower = 5, luck = 3, log = "Small Gates start closing all over the city. Nobody knows why. You do." }, "+5 Willpower, +3 Luck"),
			}),
		},
	},
	compass = {
		name = "The Wrong-Way Compass",
		item = "the compass",
		eras = { before = true, gate = true, after = true },
		open = "The compass still points east, at a lighthouse nobody opened.",
		heir = "{heir} has the old compass now. It still never points north.",
		beats = {
			[0] = beat("The Wrong-Way Compass", "{opKinC} puts an old brass compass in your cot. The needle ignores north. In the family video, {opKin} turns the cot around twice. Each time the needle finds the same stretch of sea.", {
				pick("Shake the compass", { luck = 2, log = "The needle wobbles, then swings back to the same spot. Stubborn, like you. {opTease}" }),
				pick("Watch the needle", { intelligence = 2, log = "You stare at the needle for an hour. {opKinC} says you'll be a thinker. {opTease}" }),
			}),
			[1] = beat("The Needle Turns", "On Rank Day, the compass goes wild. The moment you touch the orb, the needle spins, then points straight at you. It hasn't moved since.", {
				pick("Turn round and round", { agility = 2, log = "However you turn, it points at you. It's a bit rude, really." }),
				pick("Write it down", { intelligence = 2, log = "You start a notebook called THE COMPASS. Page one: 'It likes me.'" }),
			}),
			[2] = beat("Follow When Ready", "The needle moves at last. Now it points east, every day, toward the edge of the city. On the back, under the dirt, you find three words: FOLLOW WHEN READY.", {
				pick("Follow it a little way", { agility = 2, log = "You follow it to the end of the bus line. The needle points on, past the houses, toward the sea." }),
				pick("Wait until you're ready", { willpower = 2, log = "You put the compass on your shelf, needle east. It can wait. So can you." }),
			}),
			[3] = beat("The Lighthouse", "You follow the needle to an old lighthouse by the sea. The door is locked, and the compass shakes so hard it nearly jumps out of your hand. Someone carved a little compass on the door.", {
				pick("Look for a way in", { agility = 3, log = "There's a window, high up, that doesn't quite close. Not today. But you know it's there." }),
				pick("Find who owns it", { charisma = 3, log = "The owner is an old fisher called Ysolde Marr. 'Took you long enough,' she says, and gives you a key." }),
			}),
			[4] = beat("The Map Room", "Inside the lighthouse is a map room. Every Gate that ever opened is marked with a pin, and a line of pins runs toward one spot nobody has found. The compass fits a slot made just for it.{nc}", {
				ending("secret", "map_room", "Keep the map secret", { intelligence = 5, luck = 2, log = "You learn the map by heart. Some nights, you can almost see the next pin." }, "+5 Intelligence, +2 Luck"),
				ending("share", "lighthouse_thanks", "Share it with the Association", { money = 25, charisma = 2, log = "The Association moves three cordons because of your map. Nobody in those streets ever knows why." }, "+25 money, +2 Charisma"),
				ending("sail", "sea_compass", "Sail toward the last pin", { agility = 3, vitality = 3, maxHealth = 10, log = "You sail for a week and find only an empty island and a warm wind. But the needle is pointing north now." }, "+3 Agility, +3 Vitality, +10 Most Health"),
			}),
		},
	},
}

-- ── keepsakes: what a finished thread leaves the next life (applied at its birth) ──
D.KEEPSAKES = {
	twin_lockets = { name = "Twin Lockets", desc = "+3 Luck", result = { luck = 3 } },
	lane_name = { name = "A Lane with Your Name", desc = "+3 Charisma", result = { charisma = 3 } },
	quiet_heart = { name = "A Quiet Heart", desc = "+3 Willpower", result = { willpower = 3 } },
	tower_key = { name = "The Tower Key", desc = "+3 Intelligence", result = { intelligence = 3 } },
	your_letter = { name = "A Letter From You", desc = "+3 Luck", result = { luck = 3 } },
	keepers_friend = { name = "A Letter Keeper's Thanks", desc = "+3 Charisma", result = { charisma = 3 } },
	open_door = { name = "The Open Door", desc = "+3 Agility", result = { agility = 3 } },
	two_licences = { name = "Two Licences", desc = "+3 Strength", result = { strength = 3 } },
	family_letter = { name = "A Letter From Far Away", desc = "+3 Vitality", result = { vitality = 3 } },
	seven_marks = { name = "The Seventh Mark", desc = "+3 Vitality", result = { vitality = 3 } },
	famous_hand = { name = "A Famous Hand", desc = "+3 Charisma", result = { charisma = 3 } },
	quiet_mark = { name = "A Quiet Mark", desc = "+3 Willpower", result = { willpower = 3 } },
	map_room = { name = "The Map Room", desc = "+3 Intelligence", result = { intelligence = 3 } },
	lighthouse_thanks = { name = "The Lighthouse Key", desc = "+3 Luck", result = { luck = 3 } },
	sea_compass = { name = "A Compass That Points North", desc = "+3 Agility", result = { agility = 3 } },
}
-- a thread still open at death is handed on: the next life finds the same thing, and a little luck
D.HANDED_ON = { desc = "+1 Luck, and the mystery goes on", result = { luck = 1 } }

-- ── the guided first session: starter goals, in order, each paid once ──
-- (Opening.check pays them; NEXT GOAL shows the first one not met)
D.STARTER = {
	{ id = "open", text = "Read your family's story", reward = { luck = 2 }, rewardWord = "+2 Luck" },
	{ id = "year", text = "Age up once", reward = { vitality = 2 }, rewardWord = "+2 Vitality" },
	{ id = "do", text = "Try one thing in DO", reward = { intelligence = 2 }, rewardWord = "+2 Intelligence" },
	{ id = "rank", text = "Rank Day", reward = { willpower = 3 }, rewardWord = "+3 Willpower" },
	{ id = "licence", text = "Get your Hunter licence", reward = { money = 5 }, rewardWord = "+5 money" },
	{ id = "gate", text = "Clear your first Gate", reward = { money = 10 }, rewardWord = "+10 money" },
}

return D
