--[[
	SOMETHING FOR LATER (BitLeveling, ORIGINAL GAME CONTENT): the card of nine birthdays (Birthday.luau deals it at 7, 14,
	18, 25, 30, 40, 50, 60 and 70). Each answer puts one thing away, and it opens by itself on the next of those days:
	what comes out is in Birthdays_Kit.GIFTS, by the flag the answer leaves (bdi_<gift>). Which card comes is the one this
	player has gone longest without (Variety.least). Nothing of a Hunter at seven.
]]
local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

return {
	-- ── seven ──
	{
		id = "bd_kid_1", title = "Seven", weight = 0, once = true, art = "home", tags = { "milestone" },
		text = "You're seven. You've got a cake with a candle that won't stay lit, and an empty tin from your gran. 'Put something in it,' she says. 'Then don't look. Not till you're big.' She's got the key on a ribbon.",
		choices = {
			{ label = "One coin a week", hint = "Opens when you're 14: money and luck.", result = { setFlags = { "bdi_k_coins" }, log = "You put in a coin. It made a wonderful noise. You put in a button too, to keep it company." } },
			{ label = "A letter to the big you", hint = "Opens when you're 14: a good laugh.", result = { setFlags = { "bdi_k_letter" }, log = "It took all afternoon and both sides of the paper. There's a drawing of a horse. It could be a dog." } },
			{ label = "Your wobbly tooth", hint = "Opens when you're 14: luck.", result = { setFlags = { "bdi_k_tooth" }, log = "It came out on the cake. Everybody cheered. In it went." } },
		},
	},
	{
		id = "bd_kid_2", title = "The Birthday Seed", weight = 0, once = true, art = "park", tags = { "milestone" },
		text = "The man at the garden shop gives every birthday child one thing for nothing. He's got a seed the size of your thumb, a book with no pictures in it, and an old pair of running shoes that are much too big.",
		choices = {
			{ label = "The seed", hint = "Opens when you're 14: Strength and Health.", result = { setFlags = { "bdi_k_seed" }, log = "You planted it behind the bins, where there's sun at four o'clock. You told it your name." } },
			{ label = "The book", hint = "Opens when you're 14: Intelligence.", result = { setFlags = { "bdi_k_book" }, log = "You got as far as 'the'. You put it under your bed with a leaf in, to mark the place." } },
			{ label = "The shoes", hint = "Opens when you're 14: Agility.", result = { setFlags = { "bdi_k_race" }, log = "The big kid next door laughed at them. 'Race you,' you said. 'When they fit.' You shook hands on it." } },
		},
	},
	{
		id = "bd_kid_3", title = "The Thing You'll Do Later", weight = 0, once = true, art = "school", tags = { "milestone" },
		text = "It's your birthday at school, so you get to stand on the chair. 'And what will you do when you're big?' asks the teacher. Everybody's looking. The chair's a bit wobbly. You've got three ideas.",
		choices = {
			{ label = "'Everybody has to meet me under the clock!'", hint = "Opens when you're 14: Charisma.", result = { setFlags = { "bdi_k_promise" }, log = "They all swore it. Even the boy who never talks. Even the teacher." } },
			{ label = "'I'm going to find out what's THERE.'", hint = "Opens when you're 14: Intelligence and Agility.", result = { setFlags = { "bdi_k_map" }, log = "You'd already drawn the map. You put an X on it, in red, a long way from your house." } },
			{ label = "Sing it", hint = "Opens when you're 14: Charisma, and a lighter heart.", result = { setFlags = { "bdi_k_song" }, log = "You'd only got half a song. You sang it twice. They clapped in the right place." } },
		},
	},
	-- ── fourteen ──
	{
		id = "bd_teen_1", title = "Fourteen", weight = 0, once = true, art = "street", tags = { "milestone" },
		text = "Fourteen. You've got four summers till you're grown up. You lie on the roof and add it up: it's a lot of mornings. You could do nothing with them. You'd be very good at that.",
		choices = {
			{ label = "Work the summers", hint = "Opens when you're 18: money.", result = { setFlags = { "bdi_t_jar" }, log = "You put a card up in the shop: WILL WALK ANYTHING. Somebody's already rung, about a goose." } },
			{ label = "Get up at six, every day", hint = "Opens when you're 18: Strength and Agility.", result = { setFlags = { "bdi_t_dawn" }, log = "The first one was horrible. There was a fox, though. It looked at you as if you were late." } },
			{ label = "Write down every question you have", hint = "Opens when you're 18: Intelligence.", result = { setFlags = { "bdi_t_notes" }, log = "You bought a notebook. The first question is 'why this one and not the blue one'." } },
		},
	},
	{
		id = "bd_teen_2", title = "Say It Out Loud", weight = 0, once = true, art = "school", tags = { "milestone" },
		text = "There are nine of you on the wall by the pool, eating your birthday cake with your fingers. Everyone has to say one thing they'll do before they're eighteen. It's got to be a bit frightening. It's your turn.",
		choices = {
			{ label = "'The high board.'", hint = "Opens when you're 18: MP.", result = { setFlags = { "bdi_t_dare" }, log = "It went very quiet. You can see it from here. You can see it from everywhere, really." } },
			{ label = "'A photo of us, every month. Here.'", hint = "Opens when you're 18: Charisma, and good days.", result = { setFlags = { "bdi_t_wall" }, log = "They groaned. They all budged up. You put the camera on a bin, and ran." } },
			{ label = "'I'll tell ONE of you. In secret.'", hint = "Opens when you're 18: Luck, and a friend's half.", result = { setFlags = { "bdi_t_secret" }, log = "You got a tin with two locks. You've each got a key, on a string, under your shirt." } },
		},
	},
	{
		id = "bd_teen_3", title = "What The Old Man Said", weight = 0, once = true, art = "workshop", tags = { "milestone" },
		text = "You're fourteen and you're bored, and you've kicked a ball over the wall. The old man has it. He's got a bad back, half a bicycle, and a stack of letters with foreign stamps. 'You can have it back,' he says. 'Or you can come in.'",
		choices = {
			{ label = "Ask about the bicycle", hint = "Opens when you're 18: Agility and Intelligence.", result = { setFlags = { "bdi_t_bike" }, log = "'It wants a wheel,' he said. 'And a frame. And the rest of it.' He gave you the bell to start with." } },
			{ label = "Ask about the letters", hint = "Opens when you're 18: Charisma and Luck.", result = { setFlags = { "bdi_t_pen" }, log = "He's been writing to the same family for fifty years. They've got somebody your age. You used his stamps." } },
			{ label = "Do his garden for him", hint = "Opens when you're 18: Health and Strength.", result = { setFlags = { "bdi_t_knock" }, log = "'Only till I'm better,' he said. You came back on Sunday. He'd put out two cups." } },
		},
	},
	-- ── eighteen, twenty-five ──
	{
		id = "bd_young_1", title = "The Long Game", weight = 0, once = true, art = "street", tags = { "milestone" },
		text = "It's your birthday, and it's four in the morning, and you're walking home with your shoes in your hand. Nobody's told you what to do for a whole year. It occurs to you that you could start something now that isn't for now.",
		choices = {
			{ label = "Save a little, every month", hint = "Opens on a later birthday: money. Better if you're clever.", requires = { min = { money = 8 } }, result = { money = -8, setFlags = { "bdi_y_save" }, log = "You set it up on your phone, sitting on a wall, before you could talk yourself out of it." } },
			{ label = "Order a blade from the slow smith", hint = "Opens on a later birthday: a weapon, three stars or better.", requires = { form = HUNTERS }, result = { setFlags = { "bdi_y_smith" }, log = "'When d'you want it?' he said. 'When it's ready,' you said. He put down his hammer and shook your hand." } },
			{ label = "Go back to your old teacher", hint = "Opens on a later birthday: Strength and Agility.", result = { setFlags = { "bdi_y_teacher" }, log = "'You're not ready,' she said, and shut the door. Then she opened it again. 'Come back when you've stopped hurrying.'" } },
			{ label = "Sign up for evening class", hint = "Opens on a later birthday: Intelligence.", result = { setFlags = { "bdi_y_class" }, log = "It's on Tuesdays, in a cold room. You've got a desk with somebody else's name carved in it." } },
		},
	},
	{
		id = "bd_young_2", title = "An Empty Roof", weight = 0, once = true, art = "home", tags = { "milestone" },
		text = "There's a door at the top of the stairs, and nobody's ever asked what's behind it. It's a roof. It's huge, and flat, and there's nothing on it but one broken chair and the whole city. Happy birthday.",
		choices = {
			{ label = "Carry up some earth", hint = "Opens on a later birthday: Charisma and Health.", result = { setFlags = { "bdi_y_flat" }, log = "Forty buckets, and a neighbor on every landing asking what you were doing. By the third floor, two of them were carrying." } },
			{ label = "Stand under cold water up there, every day", hint = "Opens on a later birthday: MP.", result = { setFlags = { "bdi_y_mana" }, log = "You lasted nine seconds. There was a hum in it, though, just at the end, like a far-off engine." } },
			{ label = "Write down what you're scared of", hint = "Opens on a later birthday: MP, the hard way.", result = { setFlags = { "bdi_y_list" }, log = "You got to ten, and you wrote them down very small. Then you put your coat on and went down, and you'd done number four by lunch." } },
		},
	},
	{
		id = "bd_young_3", title = "In On It", weight = 0, once = true, art = "market", tags = { "milestone" },
		text = "Your friend's got a cart, a pan, and a way with noodles. 'Put something in,' says your friend, 'and a bit of it's yours.' They've got flour on their nose. Behind them, the drummer from your old band is eating his third bowl.",
		choices = {
			{ label = "Put some money in", hint = "Opens on a later birthday: money. A lot more, if you're lucky.", requires = { min = { money = 8 } }, result = { money = -8, setFlags = { "bdi_y_shop" }, log = "You signed it on a napkin. There's soup on the signature. It's legal, apparently." } },
			{ label = "Ask the drummer about one more show", hint = "Opens on a later birthday: Charisma, and one good night.", result = { setFlags = { "bdi_y_band" }, log = "'One day,' he said. 'When it's been long enough to be sorry.' You shook on it. His hand was very sticky." } },
			{ label = "Just eat. Then walk it off, up a mountain.", hint = "Opens on a later birthday: Strength and Health.", result = { setFlags = { "bdi_y_climb" }, log = "You got as far as the sign at the bottom. It said SIX HOURS. 'When I'm fit,' you told it." } },
		},
	},
	{
		id = "bd_young_4", title = "Somebody Small And Brown", weight = 0, once = true, art = "park", tags = { "milestone" },
		text = "There's a stand in the park with a banner, and behind it eleven puppies in a pen. They need homes for some years, to be taught to lead somebody who can't see. Next to it is a stand with old records: LEARN A LANGUAGE IN YOUR SLEEP.",
		choices = {
			{ label = "Take a puppy, and teach her", hint = "Opens on a later birthday: MP, and something to be proud of.", result = { setFlags = { "bdi_y_dog" }, log = "She ate the lead on the way home. She ate the book on how to train her. You started from there." } },
			{ label = "Buy the records", hint = "Opens on a later birthday: Intelligence and Charisma.", result = { setFlags = { "bdi_y_lang" }, log = "You don't learn it in your sleep. You've learned to ask for a fish, though, and for a doctor. In that order." } },
			{ label = "Put the money in the bank instead", hint = "Opens on a later birthday: money. Better if you're clever.", requires = { min = { money = 8 } }, result = { money = -8, setFlags = { "bdi_y_save" }, log = "It wasn't much. The man at the bank wrote it in a little book, very neatly, as if it were." } },
		},
	},
	-- ── thirty, forty ──
	{
		id = "bd_grown_1", title = "Ten Years Is A Long Time", weight = 0, once = true, art = "workshop", tags = { "milestone" },
		text = "Everybody sang, and then everybody went home, and you're doing the dishes. In ten years you'll be standing here again. It's a strange thing to be able to do something about.",
		choices = {
			{ label = "Buy the little house nobody wants", hint = "Opens in ten years: money. More, if you're lucky.", requires = { min = { money = 25 } }, result = { money = -25, setFlags = { "bdi_g_house" }, log = "It's got one room and a lemon tree. The agent drove off very fast, in case you changed your mind." } },
			{ label = "Put a bar of steel in the deep forge", hint = "Opens in ten years: a weapon, four stars or better.", requires = { form = HUNTERS }, result = { setFlags = { "bdi_g_blade" }, log = "They lowered it on a chain. You couldn't see the bottom. 'See you in ten years,' said the smith, and she meant it." } },
			{ label = "Make a bet with your doctor", hint = "Opens in ten years: Health and Strength.", result = { setFlags = { "bdi_g_heart" }, log = "'Ten years younger?' she said. 'In ten years?' She wrote it down, with both your names, and stuck it on the wall." } },
			{ label = "Start the ten-year sauce", hint = "Opens in ten years: Health and Charisma.", result = { setFlags = { "bdi_g_recipe" }, log = "It's one onion, one bone, and every Sunday for ten years. It smells of boots. It's supposed to, at first." } },
		},
	},
	{
		id = "bd_grown_2", title = "Saturday People", weight = 0, once = true, art = "park", tags = { "milestone" },
		text = "You've been up since six, for no reason. In the park there's a kid trying to do what you do for a living, and doing it all wrong, with great feeling. An old woman's doing something very slow under a tree. She stops, and nods at you.",
		choices = {
			{ label = "Teach the kid, on Saturdays", hint = "Opens in ten years: Intelligence and Charisma.", result = { setFlags = { "bdi_g_apprentice" }, log = "'Like this?' they said. It wasn't. You took off your coat, and that was your Saturdays gone." } },
			{ label = "Learn the old woman's hundred and eight forms", hint = "Opens in ten years: Agility and MP.", result = { setFlags = { "bdi_g_dojo" }, log = "She showed you the first. It's how to stand up out of a chair. You'd been doing it wrong." } },
			{ label = "Book a month by a lake, for when you'll need it", hint = "Opens in ten years: MP, and rest.", result = { setFlags = { "bdi_g_quiet" }, log = "'For what date?' said the woman on the phone. You told her. There was a silence. 'I'll write it on the wall,' she said." } },
		},
	},
	{
		id = "bd_grown_3", title = "A Napkin", weight = 0, once = true, art = "office", tags = { "milestone" },
		text = "You're waiting for your birthday lunch, and your bag strap's slipped again. You draw a small clip on a napkin that would stop it doing that. Then you look at it. Then you look round, to see if anybody else has noticed.",
		choices = {
			{ label = "Send it to the patent office", hint = "Opens in ten years: money. Far more, if you're clever.", requires = { min = { money = 10 } }, result = { money = -10, setFlags = { "bdi_g_invent" }, log = "You sent them the napkin. They wrote back asking for another one without the sauce on." } },
			{ label = "Draw a star on it, and go and buy one", hint = "Opens in ten years: Luck.", result = { setFlags = { "bdi_g_star" }, log = "It's got a number, and your name, and a certificate. It was cloudy that night. And the next." } },
			{ label = "Draw a table on it, as long as the street", hint = "Opens in ten years: Charisma.", result = { setFlags = { "bdi_g_street" }, log = "You showed it to the waiter. 'I'd come,' he said. You said you'd put him down. He gave you his address." } },
		},
	},
	{
		id = "bd_grown_4", title = "The Hole In The Yard", weight = 0, once = true, art = "school", tags = { "milestone" },
		text = "Your old school's burying a box, and they've asked everyone to bring a thing. There's a line. The one in front of you has a shoe. The one behind you has a bottle with a ribbon on, and isn't at all sure about it.",
		choices = {
			{ label = "Put in a whistle and a note", hint = "Opens in ten years: Luck and Charisma.", result = { setFlags = { "bdi_g_kids" }, log = "'What does the note say?' asked a very small girl. 'You'll have to wait,' you said. She's written down the date." } },
			{ label = "Swap for the bottle, and keep it", hint = "Opens in ten years: Charisma, and somebody to open it with.", result = { setFlags = { "bdi_g_wine" }, log = "You gave them your hat for it. It went into the hole. You think it suits the hole." } },
			{ label = "Skip it, and run ten laps of the yard", hint = "Opens in ten years: Health and Strength.", result = { setFlags = { "bdi_g_heart" }, log = "You did six. 'In ten years,' you told the school nurse, with your hands on your knees, 'I'll do twelve.' She said she'd be there, with a clock." } },
		},
	},
	-- ── fifty, sixty, seventy ──
	{
		id = "bd_old_1", title = "Still Time", weight = 0, once = true, art = "hunter_riverside", tags = { "milestone" },
		text = "They've given you a chair for your birthday. It's a very good chair. You sit in it. It tips back. You can see exactly how the next ten years would go. You get out of it again, and it isn't easy.",
		choices = {
			{ label = "Walk round the country, two miles a day", hint = "Opens in ten years: Health and Strength.", result = { setFlags = { "bdi_o_walk" }, log = "You put a map on the wall and a pin where your house is. You got as far as the bakery. It counts." } },
			{ label = "Learn the piano", hint = "Opens in ten years: Intelligence and Agility.", result = { setFlags = { "bdi_o_piano" }, log = "The teacher's eleven. She's very strict. 'Curved fingers,' she said. 'Like you're holding a mouse.'" } },
			{ label = "Build a boat in the yard", hint = "Opens in ten years: Strength and MP.", result = { setFlags = { "bdi_o_boat" }, log = "You drew it on the back of the chair's instructions. Somebody said it would never get through the gate. You told them to mind their own gate." } },
		},
	},
	{
		id = "bd_old_2", title = "For Somebody Else", weight = 0, once = true, art = "home", tags = { "milestone" },
		text = "You've got everything. You said so, and they all brought you socks. It's late, there's a drawer full of socks, and you've got a pen. There are one or two things that you could start now, and not for you.",
		choices = {
			{ label = "Put money by for a stranger's first day", hint = "Opens in ten years: Luck, and a good deal more.", requires = { min = { money = 25 } }, result = { money = -25, setFlags = { "bdi_o_fund" }, log = "The lawyer asked who it was for. 'I don't know yet,' you said. He put his pen down and looked at you for some time." } },
			{ label = "Write to the one you hurt", hint = "Opens in ten years: peace, and MP.", result = { setFlags = { "bdi_o_peace" }, log = "It was four pages, and then it was one. You didn't ask for anything. You stood at the mailbox for the length of a whole song." } },
			{ label = "Tell the stairs' children a story, in parts", hint = "Opens in ten years: Charisma and Intelligence.", result = { setFlags = { "bdi_o_story" }, log = "'And then?' they said. 'Thursday,' you said. You had no idea what came on Thursday." } },
		},
	},
	{
		id = "bd_old_3", title = "The Man With The Maps", weight = 0, once = true, art = "market", tags = { "milestone" },
		text = "There's a stall with things that nobody's meant to need. A tin with a lock. Six beehives, flat in a box. A brass plate with nothing on it yet. 'All long jobs,' says the man. He's about a hundred. 'You look like you've got the time.'",
		choices = {
			{ label = "The tin. Bury something in it.", hint = "Opens in ten years: money and luck.", requires = { min = { money = 25 } }, result = { money = -25, setFlags = { "bdi_o_gold" }, log = "You paced it out from the oak tree at night, in a hat. Somebody's dog watched the whole thing." } },
			{ label = "The bees", hint = "Opens in ten years: Health, and a bit of money.", result = { setFlags = { "bdi_o_bee" }, log = "They came up in the elevator. Nobody else got in. You introduced yourself, one box at a time." } },
			{ label = "The brass plate, for a bench", hint = "Opens in ten years: Charisma, and a good place to sit.", result = { setFlags = { "bdi_o_bench" }, log = "'What'll it say?' said the man. 'Nothing,' you said. 'It's for whoever's tired.' He breathed on it, and gave it a rub." } },
		},
	},
	{
		id = "bd_old_4", title = "Good Numbers", weight = 0, once = true, art = "clinic", tags = { "milestone" },
		text = "'These are good numbers,' says the doctor. She looks at them again, in case. 'What are you going to do with them?' You've never been asked that by anybody holding a clipboard. Happy birthday.",
		choices = {
			{ label = "'Show people things. On Saturdays.'", hint = "Opens in ten years: Charisma.", result = { setFlags = { "bdi_o_class" }, log = "Three came. One was lost, and wanted the post office. She stayed." } },
			{ label = "'Exactly what you tell me.'", hint = "Opens in ten years: Health.", result = { setFlags = { "bdi_o_sleep" }, log = "She told you. It was a long list. You did it all that same night, and were asleep by nine, feeling smug." } },
			{ label = "'I'm going to write down one wish.'", hint = "Opens in ten years: Luck, and peace.", result = { setFlags = { "bdi_o_wish" }, log = "You borrowed her pen. You folded it until it wouldn't fold. She didn't ask. She did give you an envelope." } },
		},
	},
}
