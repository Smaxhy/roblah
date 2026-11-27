--[[
	THE WORLD: AFTER THE REWRITE (ORIGINAL GAME CONTENT). Canon's ending turns time back to before
	the Gates, and nobody remembers. A life that lets it happen goes on, for decades, in an
	ordinary world: work, households, neighbours, illness, small joys, getting old. This file is
	those decades, so a long life after the rewrite has as much to live as one before it.

	Rules for these words: there is no Gate, no Hunter, no rank, no siren in that world, so the
	cards never use the words. Now and then (this game's own, and rarely) a feeling comes through:
	a reflex, a dream, a familiar weight in the hand. It's never a memory. Nobody remembers;
	canon is clear. A few of those feelings follow what the life was before (its class, a dream
	it had as a child): it doesn't know why it's good at standing in doorways. Built with
	Events/Npc_Kit.luau's Kit.world, era "rewritten".
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check

local function rw(e: any): any
	e.era = "rewritten"
	e.tags = e.tags or { "people", "rewritten" }
	if e.once == nil and e.cooldown == nil then
		e.once = true
	end
	e.codex = e.codex or "lx_history_rewritten"
	return e
end

return K.worlds({
	rw({
		id = "wl_rwx_first_morning", title = "The First Ordinary Morning", weight = 8,
		when = { minAge = 13 },
		text = "You wake up early, with your heart going, sure you've overslept something important. You haven't. It's a Tuesday. The radio is talking about traffic. Your household is making breakfast and complaining about the toaster. Everything is exactly where it should be, and you sit on the edge of the bed for a long time.",
		result = { sanity = 4, willpower = 1, log = "By lunchtime the feeling had gone. You couldn't have said what it had been. You ate everything on your plate, slowly, as if it might be taken away." },
	}),
	rw({
		id = "wl_rwx_job_change", title = "Something Else to Do", weight = 6,
		when = { minAge = 18, maxAge = 55, career = "none" },
		text = "You've been out of work since the morning everything seemed to shift, and you can't explain, even to yourself, what it was you thought you did for a living. The job centre's adviser is very patient. She slides three leaflets across the desk: a delivery firm, a hospital porter's post, a college course in anything you like.",
		choices = {
			{ label = "The hospital porter's job", result = { strength = 1, charisma = 1, sanity = 2, log = "You push trolleys and wheelchairs all day, and talk to everyone, and you're good at it in a way you can't account for: you always know where the exits are, and who needs a hand on the stairs." } },
			{ label = "The college course", result = { intelligence = 2, money = -1, log = "You chose history. You don't know why. You sat in the first lecture with a notebook and the strangest sense of looking for something that should be there and isn't." } },
			{ label = "The delivery firm", result = { agility = 1, money = 2, log = "You learned every street in the city in a month. Your manager said you drove like you were outrunning something. You took it as a compliment." } },
		},
	}),
	rw({
		id = "wl_rwx_doorways", title = "The Doorway Habit", weight = 5,
		when = { minAge = 16, flags = { "class_tanker" } },
		text = "Your household has started teasing you: in every doorway, every lift, every crowded crossing, you step in front of whoever you're with. You have no idea why you do it. You've tried to stop. Your body won't let you.",
		result = { charisma = 1, sanity = 2, log = "A cyclist came round a corner on the pavement at speed, and you were already there, and the person behind you never even saw it. Nobody teased you about it after that." },
	}),
	rw({
		id = "wl_rwx_hands", title = "Good Hands", weight = 5,
		when = { minAge = 16, flags = { "class_healer" } },
		text = "A child falls off a wall in the park and everyone freezes, and you're kneeling beside her before you've decided to move, hands steady, voice calm, checking the things that need checking in an order nobody taught you. Her mother asks if you're a nurse.",
		choices = {
			{ label = "Say no, but you should be", result = { intelligence = 1, sanity = 3, setFlags = { "wl_rwx_nurse" }, log = "You enrolled in the nursing course that autumn. You were the oldest in the class and the best at the practical. The tutor asked where you'd trained before. 'Nowhere,' you said. It felt like a lie, and it wasn't." } },
			{ label = "Say you're just good in a crisis", result = { charisma = 1, sanity = 2, log = "She was fine: a sprained wrist and a fright. Her mother sent a card to your building, addressed to 'the calm one on the third floor'." } },
		},
	}),
	rw({
		id = "wl_rwx_nurse", title = "Night Shift on the Ward", weight = 5,
		when = { minAge = 20, flags = { "wl_rwx_nurse" } },
		text = "Your first night shift as a qualified nurse. At three in the morning the ward is dark and quiet and full of people breathing, and you walk it with a torch, bed by bed, and something in you settles that you hadn't known was unsettled.",
		result = { willpower = 2, sanity = 4, money = 1, log = "An old man in the corner bed woke and asked who you were. 'The night nurse,' you said. 'Good,' he said, 'then I can sleep,' and he did. You've thought of that as the whole job ever since." },
	}),
	rw({
		id = "wl_rwx_quick_hands", title = "Quick", weight = 5,
		when = { minAge = 16, flags = { "class_assassin" } },
		text = "A glass falls off the café table and you catch it before it's travelled a hand's width, without looking, the coffee still in it. The waiter stares. Your friend stares. You stare at the glass, as surprised as anyone.",
		result = { agility = 1, sanity = 1, log = "You laughed it off. On the walk home you tried it with a pebble, tossing it and catching it with your eyes shut, and didn't miss once, and didn't know what to make of that." },
	}),
	rw({
		id = "wl_rwx_aim", title = "The Fairground", weight = 5,
		when = { minAge = 14, flags = { "class_ranger" } },
		text = "At the fairground's shooting stall, with a cork rifle that pulls to the left, you knock down every tin on the shelf, ten for ten, the left-hand pull corrected without a thought. The stallholder hands over the biggest prize with very bad grace.",
		result = { charisma = 1, sanity = 3, log = "You gave the enormous bear to a small boy who'd missed all ten. His face was worth more than the bear. The stallholder took down the sign that said EVERYONE'S A WINNER." },
	}),
	rw({
		id = "wl_rwx_strong", title = "The Jar", weight = 5,
		when = { minAge = 16, flags = { "class_fighter" } },
		text = "Your whole street brings you its stuck jar lids now, its wardrobes and stuck windows and cars in the snow. You're stronger than you look, people say, and you can't argue: you've always felt as though you were built for something heavier than what you lift.",
		result = { strength = 1, charisma = 1, log = "You moved a piano for the old woman at number nine and she paid you in dumplings and a story about her grandmother. It was a good trade. Most of them are." },
	}),
	rw({
		id = "wl_rwx_puzzle", title = "The Puzzle Book", weight = 5,
		when = { minAge = 14, flags = { "class_mage" } },
		text = "On a long train journey you finish a whole book of logic puzzles, the hard ones at the back first, in two hours. The woman opposite has been watching. She's a maths teacher, it turns out, and she wants to know where you learned to see a pattern like that, all at once.",
		result = { intelligence = 2, sanity = 1, log = "'I don't know,' you said. 'It's as if the answer's warm.' She wrote her number on the inside cover of the puzzle book. 'We need people who think like that,' she said. 'Come and teach on Saturdays.'" },
	}),
	rw({
		id = "wl_rwx_allotment", title = "The Allotment", weight = 5,
		when = { minAge = 25 },
		text = "A plot comes free on the community allotment by the railway: a strip of earth, a water butt, a shed with a door that sticks. The waiting list was four years long. The man in the next plot, eighty, has already come over to tell you everything you're going to do wrong.",
		choices = {
			{ label = "Let him teach you", result = { sanity = 4, vitality = 1, setFlags = { "wl_rwx_garden" }, log = "Tomatoes, beans, a row of sunflowers he said were a waste of space and then sat beside every evening. By August you had more courgettes than anyone could want, and you gave them to the whole street." } },
			{ label = "Do it your own way", result = { willpower = 1, sanity = 2, setFlags = { "wl_rwx_garden" }, log = "Everything you planted came up crooked and grew anyway. He was furious and then, slowly, impressed. 'Beginner's luck,' he said, every year, for eleven years." } },
		},
	}),
	rw({
		id = "wl_rwx_harvest", title = "The Harvest Table", weight = 4,
		when = { minAge = 26, flags = { "wl_rwx_garden" } },
		text = "The allotment society holds its harvest supper in the shed by the gate: one long table, everybody's vegetables, forty people who know each other only by their plots. Somebody's grandmother has made a pumpkin soup that people will still talk about in ten years.",
		result = { sanity = 4, charisma = 2, log = "You sat between the eighty-year-old who taught you everything and a nine-year-old who'd grown one carrot, which was passed round the whole table like a trophy. It was a perfect evening, and nothing at all happened in it." },
	}),
	rw({
		id = "wl_rwx_reunion", title = "The Class Reunion", weight = 4,
		when = { minAge = 28, maxAge = 60 },
		text = "Your old school is holding a reunion. Name badges, a slideshow of terrible photographs, the head teacher's speech, the same arguments about the same football match. Everyone's older. Everyone's a little more themselves.",
		choices = {
			{ label = "Find the people you'd lost touch with", result = { charisma = 2, sanity = 3, log = "Three of them, at a corner table, as if no time had passed. You swapped numbers and actually used them. One of them is your closest friend now, again." } },
			{ label = "Look at the old photographs", result = { sanity = 2, intelligence = 1, log = "There you were, at sixteen, squinting at the camera under a perfectly empty sky. You stood in front of that slide longer than anyone else, and couldn't have told them why." } },
		},
	}),
	rw({
		id = "wl_rwx_flat_hunt", title = "A Bigger Flat", weight = 4,
		when = { minAge = 24, maxAge = 50 },
		text = "You're looking at a bigger flat across town: two bedrooms, a balcony, a park opposite. The estate agent shows off the kitchen, the light, the views. She doesn't mention the basement at all. You realise, halfway round, that you were waiting for her to.",
		choices = {
			{ label = "Take it", requires = { min = { money = 4 } }, result = { money = -4, sanity = 4, log = "You moved in a month later. The basement had bicycles in it and a spider. You stood in it on the first evening for no reason at all, and then went upstairs and slept very well." } },
			{ label = "Stay where you are", result = { money = 1, sanity = 1, log = "You stayed. Your own flat, with its stuck window and its noisy pipes, felt suddenly very precious." } },
		},
	}),
	rw({
		id = "wl_rwx_storm", title = "The Storm", weight = 4,
		when = { minAge = 12 },
		text = "The worst storm in twenty years: trees down, the power out, the river over its banks in the low streets. The whole neighbourhood is in the community hall with candles, blankets and a camping stove, and you're the one, somehow, who has organised everyone, without anyone deciding you should.",
		choices = {
			{ label = "Keep everyone fed and counted", result = { charisma = 2, willpower = 1, sanity = 2, log = "You made a list of everyone in the hall and checked it every hour, and sent people to knock on the doors of the ones who weren't. By morning everyone was accounted for. The council sent a letter. You've no idea why you were so good at it." } },
			{ label = "Go and check on the old people in the low streets", clash = chk("vitality", 2, 5, 3, "A flooded street at night"),
				win = { vitality = 1, charisma = 2, log = "Four of them, in two houses, frightened and dry upstairs. You brought them back to the hall one at a time. One gave you a scarf she'd knitted for her late household, and wouldn't take it back." },
				lose = { vitality = { -8, -3 }, condition = "fever", log = "The water was colder and faster than you'd thought. You got the old man out and got yourself a week in bed with a fever, and he visited you with soup." } },
		},
	}),
	rw({
		id = "wl_rwx_strange_dream", title = "A Dream of a Long Corridor", weight = 2, rare = true, tags = { "people", "rewritten", "strange" },
		when = { minAge = 16 },
		text = "You dream of a long stone corridor, dark, with chalk marks on the walls in your own handwriting, and of people walking ahead of you whose faces you can't see, and of being very afraid and not alone. You wake up with your hand closed, as though you'd been holding something.",
		result = { willpower = 1, sanity = -1, log = "It was only a dream. You lay awake until it got light, though, and found you'd drawn the chalk mark on the steamed-up bathroom mirror without thinking. You wiped it off. You've never had the dream again." },
	}),
	rw({
		id = "wl_rwx_stranger_hello", title = "The Stranger on the Bus", weight = 3, rare = true, tags = { "people", "rewritten", "strange" },
		when = { minAge = 16 },
		text = "A stranger on the bus, a woman about your age in a nurse's uniform, looks up from her book, sees you, and for a second her face does something complicated, as if she knows you and can't place you. Then she smiles a polite stranger's smile and goes back to her book.",
		choices = {
			{ label = "Say hello", result = { charisma = 1, sanity = 2, log = "'Sorry,' she said. 'For a moment I thought...' She didn't finish. You talked until her stop. You never saw her again, and you thought about her for a week." } },
			{ label = "Let it go", result = { sanity = 1, log = "You let it go. She got off two stops later and looked back once, through the window, frowning, as the bus pulled away." } },
		},
	}),
	rw({
		id = "wl_rwx_volunteer", title = "The Volunteer Rota", weight = 4,
		when = { minAge = 18 },
		text = "The community centre needs volunteers: the lunch club for the elderly, the after-school club, the Saturday repair café where people bring broken toasters and leave with mended ones. The coordinator has a clipboard and the look of someone who has been let down a lot.",
		choices = {
			{ label = "The lunch club", result = { charisma = 2, sanity = 3, log = "Every Thursday, forty lunches and forty conversations. One old man told you the same story about a bicycle every single week, and you laughed every time, and meant it every time." } },
			{ label = "The repair café", result = { intelligence = 2, sanity = 2, log = "You fixed eleven toasters, four lamps and a child's music box. The music box played a tune you didn't recognise and somehow knew all the words to." } },
			{ label = "The after-school club", result = { charisma = 1, sanity = 3, log = "You ran a game in the playground that you made up on the spot: one child stands in the middle with their arms out and the others have to bring them something kind. It's still played there, years later." } },
		},
	}),
	rw({
		id = "wl_rwx_promotion", title = "The Promotion", weight = 4,
		when = { minAge = 26, maxAge = 60, anyCareer = true },
		text = "Your manager calls you in: there's a promotion, more responsibility, more money, more hours, a team of eight. She says you're the one everyone goes to when something goes wrong, because you never seem frightened. You've never thought of yourself that way.",
		choices = {
			{ label = "Take it", result = { money = 3, charisma = 1, sanity = -1, log = "You took it. The team of eight turned out to be wonderful and exhausting. You never did seem frightened. You often were." } },
			{ label = "Turn it down for the hours", result = { sanity = 3, log = "You turned it down and went home at six every night that year, and cooked, and walked, and slept, and didn't regret it once." } },
		},
	}),
	rw({
		id = "wl_rwx_parent_old", title = "Your Parent's Hands", weight = 5,
		when = { minAge = 35, hasRelation = { "mother", "father" } },
		text = "Your parent is getting old: slower on the stairs, quieter at dinner, holding your arm on the walk to the shops in a way they never used to. One evening, out of nowhere, they say: 'I always worried about you. I never knew what I was worried about. Isn't that strange?'",
		choices = {
			{ label = "Say you worried about them too", result = { charisma = 1, sanity = 3, log = "'Good,' they said. 'Then we were even.' You walked the long way home, arm in arm, past the park, and neither of you said anything else, and you didn't need to." } },
			{ label = "Ask what they mean", result = { sanity = 1, willpower = 1, log = "'I don't know,' they said. 'Like waiting for a phone call that never came. Since you were small.' Then they laughed it off. You didn't." } },
		},
	}),
	rw({
		id = "wl_rwx_grandchild", title = "The Sky Is Big", weight = 5,
		when = { minAge = 50, hasRelation = "child" },
		text = "A grandchild, four years old, lying on their back in the park beside you, points at the sky and says, 'It's big.' Then, very seriously: 'Is there anything up there?' The sky is enormous and blue and completely empty.",
		choices = {
			{ label = "Say: just clouds, and birds, and stars at night", result = { sanity = 5, log = "'Good,' they said, and fell asleep in the sun. You stayed there until they woke, watching the clouds, naming them: a rabbit, a boat, a dragon." } },
			{ label = "Ask what they think is up there", result = { charisma = 1, sanity = 4, log = "'A giant cat,' they said, 'who's very kind.' You agreed that was probably it. They told everyone at dinner that you'd agreed." } },
		},
	}),
	rw({
		id = "wl_rwx_retire", title = "The Last Day at Work", weight = 4,
		when = { minAge = 60, anyCareer = true },
		text = "Your last day at work after a long time there. There's a cake, a card signed by everyone, a speech from someone who joined last year and has clearly been briefed. At the end they ask you to say a few words, and the room goes quiet.",
		choices = {
			{ label = "Tell them to say goodbye properly, every evening", result = { charisma = 2, sanity = 3, log = "'Before you go home,' you said. 'Every evening. Out loud.' They laughed. Some of them do it now, you've heard, and the ones who started it don't know it was you." } },
			{ label = "Just say thank you", result = { sanity = 2, log = "You said thank you, and meant it, and cut the cake, and went home with the card in your coat pocket, and read it on the bus twice." } },
		},
	}),
	rw({
		id = "wl_rwx_illness", title = "The Waiting Room", weight = 4,
		when = { minAge = 45 },
		text = "A test result that needs another test, and another, and then a waiting room for a whole afternoon with a ticket in your hand and a television showing a cooking programme. Everyone in the room is pretending not to be frightened, and you find you know exactly how to sit with that.",
		choices = {
			{ label = "Talk to the person next to you", result = { charisma = 1, sanity = 3, log = "A woman with a crossword who'd been waiting four hours. You did the crossword together. Your results were both good. You still send each other a crossword every Christmas." } },
			{ label = "Wait it out quietly", clash = chk("willpower", 2, 4, 3, "An afternoon of waiting"),
				win = { willpower = 2, sanity = 2, log = "It was nothing: a shadow on a scan, and a doctor who apologised for the afternoon. You walked out into the evening and it was the most beautiful evening you'd ever seen." },
				lose = { sanity = -3, vitality = -2, log = "It was something, a small something, and a course of treatment, and a long winter. You came through it. The waiting room was the worst part, and you knew it would be." } },
		},
	}),
	rw({
		id = "wl_rwx_choir", title = "The Choir", weight = 4,
		when = { minAge = 20 },
		text = "The neighbourhood choir is short of voices and has put a poster up in the bakery: NO AUDITIONS. NO EXPERIENCE. JUST COME. It rehearses on Wednesdays in the school hall. Your household says you sing in the shower like a goose.",
		choices = {
			{ label = "Go on Wednesday", result = { charisma = 2, sanity = 4, log = "You were a goose among geese, and it was glorious. At the winter concert you sang a song with a two-note refrain that made half the audience go very still, and nobody could say why." } },
			{ label = "Stay home and sing in the shower", result = { sanity = 1, log = "You sang in the shower. Like a goose. It was still the best part of the day." } },
		},
	}),
	rw({
		id = "wl_rwx_market", title = "The Sunday Market", weight = 3, cooldown = 6, once = false,
		when = { minAge = 10 },
		text = {
			"The Sunday market by the river: fruit stalls, a man who sharpens knives, a woman selling honey from her own hives, a busker with a battered keyboard, and the smell of hot sugar from the doughnut van.",
			"Sunday, and the market by the river is packed: kimchi in tubs, second-hand books, a stall of old maps, children with balloons, and the knife-sharpener shouting his prices like a song.",
		},
		result = { sanity = 3, log = {
			"You bought honey, peaches and a second-hand book with someone else's name in the front. A perfect Sunday.",
			"The busker played a slow two-note tune you couldn't place, and you stood listening to it until your ice cream melted.",
			"You bought an old map of the city and found, in the corner, a park that isn't there any more. You walked to where it had been. It's a car park now. You stood there anyway.",
			"The honey woman remembered you from last time and gave you a taste of the new batch. 'Clover,' she said. 'Summer in a jar.'",
		} },
	}),
	rw({
		id = "wl_rwx_neighbour_new", title = "The New Family Upstairs", weight = 4,
		when = { minAge = 16 },
		text = "A family moves in upstairs: two parents, a grandmother, three children and a potted tangerine tree that won't fit in the lift. They're from an island in the south. The grandmother is directing the whole operation in a dialect you barely understand.",
		choices = {
			{ label = "Help carry the tree", result = { strength = 1, charisma = 1, sanity = 3, log = "Six floors, four of you, the grandmother scolding the tree all the way up. She picked the one ripe tangerine and gave it to you. You can't explain why that made you want to cry." } },
			{ label = "Bring them dinner", result = { charisma = 2, log = "The grandmother said your soup needed salt and invited you in, and told you about her house on the island, where her slippers are still by the door, waiting for the summer." } },
		},
	}),
	rw({
		id = "wl_rwx_blackout", title = "The Power Cut", weight = 3,
		when = { minAge = 10 },
		text = "A power cut across the whole district on a winter evening: no lights, no heating, no phones charging. People come out of their buildings with torches and candles, and for once everyone talks to everyone.",
		result = { charisma = 1, sanity = 3, log = "You went down to the street with a torch and found you were the one telling people which way to walk and checking on the old woman at number nine, as if you'd done it a hundred times. The lights came back at ten. Everyone cheered, and was slightly sorry." },
	}),
	rw({
		id = "wl_rwx_letter_box", title = "Letters You Never Sent", weight = 3,
		when = { minAge = 40 },
		text = "Clearing out a cupboard you find a shoebox of letters you wrote years ago and never sent: to old friends, to family, to people you'd fallen out with. Some of them you'd forgotten. Some of them you hadn't.",
		choices = {
			{ label = "Send one of them now", result = { charisma = 2, sanity = 3, log = "You sent the one to the friend you'd fallen out with over nothing. She rang you the day it arrived. 'Twenty years,' she said. 'Twenty years, and you were right, and I was right, and it was nothing.'" } },
			{ label = "Read them all and keep them", result = { sanity = 2, intelligence = 1, log = "You read every one. The person who wrote them was younger and more frightened than you remembered being, of things you can't now name." } },
		},
	}),
	rw({
		id = "wl_rwx_late_learning", title = "Never Too Late", weight = 4,
		when = { minAge = 55 },
		text = "The college down the road runs evening classes for anyone over fifty-five: painting, a language, local history, swimming. The brochure has a photograph of a seventy-year-old woman doing a backflip into a pool. Underneath it says: NEVER TOO LATE.",
		choices = {
			{ label = "Painting", result = { intelligence = 1, sanity = 4, log = "You painted the sky over the river, again and again, all year, a plain blue sky with nothing in it. The tutor said it was the most unsettling thing in the end-of-year show. You took it as praise." } },
			{ label = "Swimming", result = { vitality = 2, sanity = 3, log = "You learned to swim at fifty-six. You've never felt so free. You haven't done a backflip. Yet." } },
			{ label = "A language", result = { intelligence = 2, charisma = 1, log = "You learned enough to order dinner, apologise, and say 'I think I know you from somewhere', which the teacher said was an odd thing to want to say. It came in useful twice." } },
		},
	}),
	rw({
		id = "wl_rwx_anniversary_day", title = "A Day You Can't Place", weight = 3, rare = true, tags = { "people", "rewritten", "strange" },
		when = { minAge = 20 },
		text = "Every year, on one particular day in late spring, you feel heavy and restless from waking up, as if it's the anniversary of something. You've checked: it isn't anyone's birthday, anyone's funeral, anything at all. This year you decide to do something about it.",
		choices = {
			{ label = "Take the day off and walk", result = { sanity = 4, willpower = 1, log = "You walked across the whole city and ended up, without meaning to, at a little park by the river with a bench and a wall with nothing on it. You sat there until dusk. On the way home the heaviness lifted." } },
			{ label = "Spend it with the people you love", result = { charisma = 1, sanity = 4, log = "You took your household out for dinner, for no reason, and said, for no reason, how much you loved them, out loud. They were alarmed and pleased. You're going to do it every year." } },
		},
	}),
	rw({
		id = "wl_rwx_old_age", title = "The Bench by the River", weight = 4,
		when = { minAge = 72 },
		text = "You've started sitting on the same bench by the river most afternoons. The regulars know you: the man with the dog, the two women with the chessboard, the boy who skips school to fish. You watch the water and the sky, and the sky is always just the sky.",
		result = { sanity = 5, log = "The boy who fishes asked you once what the best thing was about being old. You thought about it. 'Nothing happening,' you said. 'Nothing happening, all day, and knowing what that's worth.' He didn't understand. You hope he never has to." },
	}),
	rw({
		id = "wl_rwx_hobby_class", title = "The Self-Defence Class", weight = 3,
		when = { minAge = 16, maxAge = 60 },
		text = "A friend has dragged you to a self-defence class at the community centre. The instructor, a stocky man with a broken nose, watches you do the first drill and stops the whole class. 'Where did you train?' he asks. You haven't. You've never thrown a punch in your life.",
		result = { strength = 1, agility = 1, willpower = 1, log = "He made you his assistant by the third week. 'Some people just have it,' he said, 'like they've been somewhere.' You come every Saturday now. You're not sure what you're practising for. It feels like rest." },
	}),
	rw({
		id = "wl_rwx_quiet_year", title = "A Year with Nothing in It", weight = 3,
		when = { minAge = 30 },
		text = "You realise, at the end of the year, that nothing much happened in it. No great drama. Work, home, friends, a holiday by the sea, a cold in February, a new recipe, a long summer. An ordinary year. You sit with that for a while.",
		result = { sanity = 5, log = "You wrote it all down in the back of a diary, everything you could remember, every small good thing. It filled four pages. You've done it every year since." },
	}),
})
