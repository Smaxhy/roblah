--[[
	TALE: THE SHELF (anybody, sixty-four to eighty; Tales.luau). What the other tales left you is on
	it: a tortoise's button, half a birthday candle, a stranger's umbrella. Mari from 4A comes to help
	you dust, and asks. A year later the shelf comes down, with her under it, and you've got two hands.
	How it can end: everything goes to her, everything goes home, or it stays where it is.

	A thing of a life's own is a spot with `requires`: up to four of them stand there; a life that has
	none has three things that everybody has.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))

local MARI_ = { figure = "feminine", hairDye = "chestnut", skin = "warm", eyes = "brown", eyeShape = "round", build = "slim", bottom = "joggers" }
local MARI = T.who("Mari", "4A", 8, MARI_, { hair = "k_pigtails_short", top = "cardigan", topColor = "red" })

-- what each thing is, and what it says when you're old
local function kept(flag: string, id: string, name: string, prop: string, say: string): any
	return { id = id, name = name, prop = prop, say = say, requires = { flags = { flag } } }
end

return {
	T.card({
		id = "tl_shelf_1", art = "home", takesSlot = true,
		when = { minAge = 64, maxAge = 80 },
		title = "The Shelf",
		text = "The shelf wants dusting. Mari from 4A has come up to help. She's seven. Helping means that she picks things up, and says 'What's THIS?', and doesn't put them down again until you've told her. It's going to take all afternoon.",
		play = {
			kind = "look", most = 2, line = "She'll hold up two things before she gets bored.",
			spots = {
				kept("tl_k_button", "button", "A button", "jar", "A coat button, chewed all along one side. He gave it back in the end. He walked right up out of the river with it, one April, and he put it on your shoe."),
				kept("tl_k_soup", "soup", "In your shoe", "tortoise", "It isn't a thing, it's General Soup. He's asleep in your good shoe. He's a hundred and thirty, or so. He'll outlive Mari, and she's only seven."),
				kept("tl_k_collar", "collar", "A big red collar", "collar", "MONSTER, it says on the tag. It was an honest mistake. It still smells of him, if you're quick, and if it's raining."),
				kept("tl_k_knock", "knock", "A torch", "torch", "It works if you hit it. Byul gives you a new one every birthday, in case. You've got eleven of them. This is the one that you'd keep."),
				kept("tl_k_sixty", "sixty", "In a frame", "photo", "It's a math exam. Sixty-one. It isn't yours. It's Sori Han's, and she gave it to you on the day that she got a ward of her own."),
				kept("tl_k_fish", "fish", "Something fishy", "fish", "It's an exam paper with the shape of a mackerel on it. It has never stopped smelling. It's the best thing that anybody's ever wrapped a fish in."),
				kept("tl_k_salt", "salt", "A biscuit tin", "tin", "It's salt. It's only salt. If you put your ear to it you can hear a bell. You can't, of course. Put your ear to it."),
				kept("tl_k_tangerine", "tangerine", "An orange paper", "note", "It's what a tangerine came wrapped in. There were fifty, and an old woman carried them up a hundred and nine stairs. If you scratch it, it still smells of an island."),
				kept("tl_k_kettle", "kettle", "A soup spoon", "cup", "It's got a dent in it. That's where the mountain is. If you hang it over the stove it swings a bit in the evenings. He isn't bothering anybody. He only turns over."),
				kept("tl_k_picks", "picks", "Two bits of wire", "tin", "You can open any door in this building in four seconds. You've only ever done it for other people. Ona made you practice, nine times, on the stairs."),
				kept("tl_k_flask", "flask", "An old flask", "cup", "It's Mr. Tak's. On the bottom he's scratched a number, with a pin. 263. If anybody ever tells you that it's 262, you're to send them up there."),
				kept("tl_k_sticks", "sticks", "Two drumsticks", "drum", "WHAT? it says on one of them. WHAT? it says on the other. You played one song, once, and you were terrible. You could have been terrible for a living."),
				kept("tl_k_form", "form", "A school form", "note", "WHO IS THIS PERSON TO YOU? it says, and there's a line to write on. 'Upstairs,' it says, in very careful writing. Jisu's got two of his own now. They're never late."),
				kept("tl_k_flag", "flag", "A very small flag", "jar", "You need the magnifying glass. It's a flag, and there's a sock on it. If you leave some cheese next to it on a Friday, you'll want a new bit of cheese by Saturday."),
				kept("tl_k_egg", "egg", "An egg with a face", "toy", "That's Victor. Because he's going to win. Don't hold him like that. No, like this. Mari holds him with both arms, all the way across the room."),
				kept("tl_k_count", "count", "A phone with a crack", "phone", "It doesn't ring anybody now. There's one message on it, and all it says is a number. 'What comes next?' says Mari. You tell her. She types it in."),
				kept("tl_k_umbrella", "umbrella", "A yellow umbrella", "umbrella", "FOR WHEN IT IS, says the label. You've never once put it up in the rain. That isn't what it's for."),
				kept("tl_k_key", "key", "A key", "key", "It says 41 on it. It doesn't open anything of yours. It means that there's somebody who'd come and look, and she'd look at the boots."),
				kept("tl_k_verse", "verse", "A tape", "radio", "It's forty verses about a goat. You can only play it when everybody in the building's awake, because by the end of it they will be."),
				kept("tl_k_candle", "candle", "Half a candle", "candle", "It's off a birthday cake. It's the one that Chilsu went back for. He got to be a hundred and four. He blamed you for this candle every single year."),
				kept("tl_k_sword", "sword", "A cardboard sword", "sword", "It used to be a box of cereal. A boy walked right across the city with it, to ask you one thing. It's got 'EAT YOUR DINNER' on the back, in felt pen."),
				kept("tl_k_leaf", "leaf", "A paper leaf", "leaf", "You found it in the toaster. It's from a tree that saw it all. The tree's quite famous now. You taught him everything that he knows about falling on castles."),
				kept("tl_k_knocks", "knocks", "A page of a handbook", "book", "'Before you shut it, knock.' It's in small print, right at the back. Nobody at the Association remembers who put that in. You do. So does somebody else."),
				kept("tl_k_bell", "bell", "A bicycle bell", "clock", "It's off the bicycle. It fell on some tomatoes, and there was a war about it for six years. It was the wind."),
				kept("tl_k_fourteen", "fourteen", "A bell off a bus", "bell", "DING. It's off the last number 14. When you ring it, everybody in the kitchen stands up, as if it were their stop."),
				kept("tl_k_stones", "stones", "One black stone", "board", "Put it down. No, not like that. That's how you put down a cup of tea. Put it down as if it's going to be there tomorrow."),
				kept("tl_k_needle", "needle", "A needle, with thread in", "tin", "It's been threaded for years. Yewon did it. You haven't the heart to use it up. SIT STILL, it says, on the bit of cloth that it's stuck through."),
				{ id = "photo", name = "An old photo", prop = "photo", say = "There are nine people in it, all squinting, and you're the one who moved. She wants to know who the blurry one is. 'That's me,' you say. 'I was busy.'" },
				{ id = "clock", name = "A clock that's stopped", prop = "clock", say = "It stopped on a Tuesday, years ago, and you never got it mended. It was the nicest ten to four that you'd ever had. You thought you'd keep it." },
				{ id = "cup", name = "A cup with no handle", prop = "cup", say = "The handle came off the day that you moved in. You were laughing. You can't remember what about. You've tried." },
			},
		},
		choices = {
			{ label = "Tell her exactly how it was", result = { willpower = 1, sanity = 2, log = "You told her all of it, even the bit where you weren't very good. She listened with her mouth open. 'Is that TRUE?' said Mari. She put it back exactly where it had been, with both hands.", setFlags = { "tl_shelf_true" }, schedule = { event = "tl_shelf_2", inYears = 1 } } },
			{ label = "Tell her a better one", result = { charisma = 2, sanity = 1, log = "There weren't any wolves in it, really. There weren't any pirates either. By the time that you'd finished, there were nine of each. Mari said that hers were better at school, and she'd tell them that one.", setFlags = { "tl_shelf_tall" }, schedule = { event = "tl_shelf_2", inYears = 1 } } },
			{ label = "Give her the cup with no handle", found = "cup", result = { sanity = 3, luck = 1, log = "'But it's broken,' said Mari. 'No,' you said. 'It's finished.' She carried it down to 4A in both hands. She keeps her pencils in it. She says that she can't remember what's so funny about it either.", setFlags = { "tl_shelf_cup" }, schedule = { event = "tl_shelf_2", inYears = 1 } } },
		},
	}),
	T.card({
		id = "tl_shelf_2", art = "home",
		title = "Two Hands",
		text = "It's Wednesday. Mari's standing on a chair, putting something of her own up there: a stone, with a face on it. There's a crack, and then a sort of groan. The whole shelf's coming down. Everything that you've got is on it. You've got two hands.",
		play = {
			kind = "first", most = 2, line = "You've got two hands.",
			at = {
				{ who = MARI, line = "She's right underneath it, and she's looking up.", mood = "surprised" },
				{ mark = "act.medal", line = "All of it, in one box. It took you your whole life." },
				{ mark = "misc.star", line = "The stone with the face. She did it for you. It took her a week." },
			},
		},
		choices = {
			{
				label = "Mari",
				result = { vitality = -2, sanity = 3, log = "You had her off that chair before you knew that you could still move like that. You sat on the floor with her, with dust in your hair. 'That was FAST,' said Mari. You were as surprised as she was.", page = "The shelf came down. You caught Mari first.", setFlags = { "tl_shelf_mari" }, schedule = { event = "tl_shelf_3", inYears = 4 } },
				second = { vitality = -1, sanity = 1, log = "Mari had jumped. She's seven; she'd seen it coming before you had. She was standing in the doorway with her hands over her ears." },
				missed = { sanity = -4, log = "It caught her on the arm. She didn't cry until she saw your face. It was a very small plaster, in the end. You didn't sleep for a week." },
			},
			{
				label = "The box",
				result = { strength = 1, sanity = -1, log = "You caught it against your chest, the way you'd catch a child. Then you thought about that. You put it down, quite carefully, and you didn't look at it for a while.", page = "The shelf came down. You caught the box first.", setFlags = { "tl_shelf_box" }, schedule = { event = "tl_shelf_3", inYears = 4 } },
				second = { luck = 1, log = "The box came down on your foot, the right way up. Nothing was broken but the foot, and that was only a toe." },
				missed = { sanity = -2, luck = -1, log = "It went everywhere. You and Mari picked it all up, on your hands and knees, and she asked you what every single thing was. It took till supper. It was one of the best afternoons you've ever had." },
			},
			{
				label = "The stone with the face",
				result = { luck = 1, charisma = 1, sanity = 1, log = "You caught it in one hand. You'd never caught anything in one hand in your life. It smiled at you. Everything else that you owned came down round the two of you like rain.", page = "The shelf came down. You caught a stone with a face on it.", setFlags = { "tl_shelf_stone" }, schedule = { event = "tl_shelf_3", inYears = 4 } },
				second = { charisma = 1, log = "The stone rolled to the end, and stopped, and thought about it. You got your hand under it. 'You saved HIM,' said Mari." },
				missed = { sanity = -1, log = "The stone broke in two, right across the smile. 'It's all right,' said Mari. 'Now there's one each.' You've got the half with the eyes." },
			},
		},
	}),
	T.card({
		id = "tl_shelf_3", art = "home",
		title = "Who Gets It?",
		text = "It's a new shelf. Mari put it up herself, with a drill, and she's twelve. Everything's back on it. She's dusting, and she's being very careful not to say something. She's been not saying it since she came in.",
		play = {
			kind = "talk", who = T.who("Mari", "4A", 12, MARI_, { hair = "k_ponytail_high", top = "hoodie", topColor = "red" }), start = { { "tl_shelf_tall", "tall" }, "a" },
			nodes = {
				a = { say = "Mom says that I'm not to ask you. So I'm not asking. I'm only wondering. What happens to all of it? After?", mood = "shy", replies = {
					{ "'After I'm dead? You can say it.'", to = "b", warm = 2 },
					{ "'After what?'", to = "b" },
				} },
				tall = { say = "There weren't any pirates, were there? I worked it out. I don't mind. I just want to know the real ones, before. You know. Before after.", mood = "shy", replies = {
					{ "'Before I'm dead? You can say it.'", to = "b", warm = 2 },
					{ "'There was ONE pirate.'", to = "b", warm = 1 },
				} },
				b = { say = "I don't want you to be. But if you are, somebody'll come with a big bag. They did with my gran's. They didn't even ask what anything was.", mood = "sad", replies = {
					{ "'Then you'd better have it.'", ends = 1 },
					{ "'Let's take it all back where it came from.'", ends = 2 },
					{ "'Nobody's coming with a bag. Pass me that.'", ends = 3 },
				} },
			},
		},
		choices = {
			{ label = "It's all Mari's, one day", result = { charisma = 1, sanity = 5, log = "She got a pencil, and she wrote it all down, one thing at a time: what it is, and who, and what they said. It took eleven Wednesdays. It's a very thick book. On the front it says THE SHELF, BY MARI, and under that, very small, it says: 'all true'.", page = "Mari's written down what everything on your shelf is. She'll know what to say to the man with the bag.", setFlags = { "tl_shelf_heir" } } },
			{ label = "Take it all back where it came from", result = { vitality = -2, money = -1, sanity = 6, log = "It took the two of you all summer, on buses, with a rucksack. You knocked on doors. 'You won't remember this,' you said, every time, and every time you were wrong. When you got home the shelf was empty, and you've never seen anything so full.", page = "You took everything on your shelf back to where it had come from. Everybody remembered.", setFlags = { "tl_shelf_empty" } } },
			{ label = "It stays right where it is", result = { willpower = 2, sanity = 2, log = "'I'm not finished with it,' you said. Mari looked at you, and she looked at the shelf. Then she took out her stone, or what there was of it, and put it back at the front. 'Good,' she said. 'Neither am I.'", page = "Your shelf's staying where it is. You're not finished with it." } },
		},
	}),
}
