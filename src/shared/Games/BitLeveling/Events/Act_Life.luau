--[[
	EVERYDAY LIFE: THE CARDS (BitLeveling, ORIGINAL GAME CONTENT). Hobbies, races, pets, the
	later years. Opened from the DO tab (Activities_Life.luau). Every card here is a
	follow-up: weight 0. A pet's goodbye (acx_pet_old, in Act_Family.luau) is scheduled when
	it comes home.
]]
local MP = "willpower" -- the Mana stat (MP)

return {
	-- ── cooking, then a stall ──
	{ id = "acx_cook", title = "In the Kitchen", text = "A new recipe, every pan in the house, and hope.", weight = 0,
		choices = {
			{ label = "Follow the recipe exactly", result = { intelligence = 1, setFlags = { "ac_cook_good" }, log = "It came out exactly like the picture. Almost." } },
			{ label = "Add your own twist", clash = { stat = "intelligence", foe = "A risky recipe", coins = 2, base = 3, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_cook_good" }, log = "Your twist worked, and your family asked for seconds." },
				lose = { [MP] = 1, log = "It was edible. Mostly. You ordered noodles." } },
			{ label = "Cook something simple", result = { vitality = 1, log = "Fried rice. Perfect, every time." } },
		} },
	{ id = "acx_stall", title = "Opening Day", text = "Your food stall's first morning. The grill is hot.", weight = 0,
		choices = {
			{ label = "Sell your best dish", clash = { stat = "charisma", foe = "A quiet street", coins = 2, base = 3, coinPower = 2 },
				win = { money = 2, setFlags = { "ac_stall" }, log = "You sold out by lunch on your first day." },
				lose = { setFlags = { "ac_stall" }, log = "A slow first day, but the few customers came back." } },
			{ label = "Keep prices low", result = { charisma = 1, setFlags = { "ac_stall" }, log = "Cheap and good: the students found you fast." } },
		} },
	-- ── a webcomic, then a book ──
	{ id = "acx_comic", title = "Chapter Posted", text = "Your new chapter is live. The comments start coming in.", weight = 0,
		choices = {
			{ label = "Post every single week", clash = { stat = "intelligence", foe = "The deadline", coins = 2, base = 3, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_comic_fans" }, log = "Fifty weeks in a row. Your readers wait for you now." },
				lose = { intelligence = 1, log = "You missed two weeks, and a few readers drifted off." } },
			{ label = "Reply to every comment", clash = { stat = "charisma", foe = "A quiet comments section", coins = 2, base = 3, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_comic_fans" }, log = "Your readers became a little club." },
				lose = { charisma = 1, log = "Mostly crickets, and one very kind reader." } },
			{ label = "Draw just for you", result = { [MP] = { 1, 2 }, log = "No readers, no pressure, just the drawing." } },
		} },
	{ id = "acx_comic_book", title = "A Real Book", text = "Your readers want your comic on paper.", weight = 0,
		choices = {
			{ label = "Print a small run", result = { money = { 1, 3 }, setFlags = { "ac_comic_book" }, log = "Five hundred copies, all sold, all signed." } },
			{ label = "Ask readers to fund it", clash = { stat = "charisma", foe = "The funding goal", coins = 2, base = 4, coinPower = 2 },
				win = { money = { 3, 6 }, setFlags = { "ac_comic_book" }, log = "Your readers funded it in a day, and the book is real." },
				lose = { charisma = 1, log = "Short of the goal this year. Your readers promised to try again." } },
		} },
	-- ── games, music, streams ──
	{ id = "acx_gametourney", title = "Tournament Night", text = "Online brackets. Your hands are sweaty.", weight = 0,
		choices = {
			{ label = "Play aggressive", clash = { stat = "agility", foe = "The bracket", coins = 2, base = 4, coinPower = 2 },
				win = { agility = 1, money = { 1, 2 }, log = "You won your bracket, and a small prize." },
				lose = { agility = 1, log = "Out in round two. Good games, though." } },
			{ label = "Play smart", clash = { stat = "intelligence", foe = "The bracket", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 1, money = { 1, 2 }, log = "You out-thought everyone and took the title." },
				lose = { intelligence = 1, log = "Someone smarter got you in the semi-final." } },
			{ label = "Play for fun", result = { [MP] = 1, charisma = 1, log = "You lost early and made three new online friends." } },
		} },
	{ id = "acx_busk", title = "Street Corner", text = "An open guitar case and a busy street.", weight = 0,
		choices = {
			{ label = "Play your own song", clash = { stat = "charisma", foe = "Busy people", coins = 2, base = 3, coinPower = 2 },
				win = { charisma = 1, money = { 0, 1 }, setFlags = { "ac_busk_fans" }, log = "A crowd stopped, and someone asked when you'd be back." },
				lose = { charisma = 1, log = "A dog listened. Only the dog." } },
			{ label = "Play crowd favourites", result = { money = 1, charisma = 1, log = "Everyone sang along to the chorus." } },
			{ label = "Duet with another busker", result = { charisma = 1, meet = { text = "a busker who shared your corner" }, log = "You harmonised with a stranger, and now you're friends." } },
		} },
	{ id = "acx_gig", title = "Gig Night", text = "A small venue, forty people, and your name on a poster.", weight = 0,
		choices = {
			{ label = "Play the loud songs", clash = { stat = "charisma", foe = "Stage nerves", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, money = { 1, 2 }, setFlags = { "ac_gig_done" }, log = "The crowd jumped, and the owner booked you again." },
				lose = { charisma = 1, log = "A string broke mid-song, and you finished anyway." } },
			{ label = "Play the quiet songs", clash = { stat = MP, foe = "Stage nerves", coins = 2, base = 4, coinPower = 2 },
				win = { [MP] = 1, charisma = 1, setFlags = { "ac_gig_done" }, log = "The room went silent, then roared." },
				lose = { [MP] = 1, log = "People talked over the quiet songs. Next time, louder." } },
		} },
	{ id = "acx_stream", title = "Going Live", text = "Camera on. Twelve viewers. Say something.", weight = 0,
		choices = {
			{ label = "Play a really hard game", clash = { stat = "agility", foe = "A brutal level", coins = 2, base = 3, coinPower = 2 },
				win = { agility = 1, setFlags = { "ac_stream_grow" }, log = "You beat it live, and the chat went wild." },
				lose = { agility = 1, log = "You lost forty times. The chat loved that too." } },
			{ label = "Just chat", clash = { stat = "charisma", foe = "A quiet chat", coins = 2, base = 3, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_stream_grow" }, log = "Your chat grew into a little community." },
				lose = { charisma = 1, log = "Twelve viewers became ten. Still friends, though." } },
			{ label = "Draw on stream", result = { intelligence = 1, log = "You drew the chat's ideas, and they were very strange." } },
		} },
	{ id = "acx_stream_big", title = "Milestone Stream", text = "Twelve hours. Your biggest stream ever.", weight = 0,
		choices = {
			{ label = "Raise money for shelters", result = { charisma = 2, setFlags = { "ac_stream_big" }, log = "Your followers raised enough to feed a shelter for a month." } },
			{ label = "Twelve hours of games", clash = { stat = MP, foe = "Hour eleven", coins = 2, base = 4, coinPower = 2 },
				win = { [MP] = 1, setFlags = { "ac_stream_big" }, log = "You made it all twelve hours, and brands noticed." },
				lose = { vitality = -1, log = "You fell asleep at hour nine. The chat kept going without you." } },
		} },
	{ id = "acx_baduk", title = "Park Baduk", text = "The old players at the stone tables wave you over.", weight = 0,
		choices = {
			{ label = "Play the old champion", clash = { stat = "intelligence", foe = "The park's champion", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 2, meet = { text = "an old baduk champion from the park", kind = "mentor", rank = 0, age = { 66, 80 }, bond = 40 }, log = "You won one game, and the champion offered to teach you." },
				lose = { intelligence = 1, log = "The champion won in forty moves and explained every one." } },
			{ label = "Play someone your age", result = { intelligence = 1, charisma = 1, log = "You played until the streetlights came on." } },
			{ label = "Just watch", result = { intelligence = 1, [MP] = 1, log = "You watched a game so slow and good it felt like music." } },
		} },
	-- ── races ──
	{ id = "acx_5k", title = "Race Day: 5K", text = "A paper number pinned to your shirt. Go.", weight = 0,
		choices = {
			{ label = "Start fast", clash = { stat = "agility", foe = "Five kilometres", coins = 2, base = 3, coinPower = 2 },
				win = { agility = 1, vitality = 2, setFlags = { "ac_5k" }, log = "You finished in the top twenty." },
				lose = { vitality = 1, setFlags = { "ac_5k" }, log = "You started too fast and walked a bit, but you finished." } },
			{ label = "Run with a friend", result = { charisma = 1, vitality = 1, setFlags = { "ac_5k" }, log = "You and a friend crossed the line holding hands up." } },
		} },
	{ id = "acx_half", title = "Race Day: Half Marathon", text = "Twenty-one kilometres. The hills come at the end.", weight = 0,
		choices = {
			{ label = "Pace yourself", clash = { stat = MP, foe = "The long middle", coins = 2, base = 4, coinPower = 2 },
				win = { vitality = 3, [MP] = 1, setFlags = { "ac_half" }, log = "Steady all the way, and a strong finish." },
				lose = { vitality = 1, log = "You stopped at sixteen kilometres. Next year." } },
			{ label = "Attack the hills", clash = { stat = "agility", foe = "The hills", coins = 2, base = 4, coinPower = 2 },
				win = { agility = 1, vitality = 2, setFlags = { "ac_half" }, log = "You passed fifty people on the last hill." },
				lose = { vitality = 1, log = "The hills won this year." } },
		} },
	{ id = "acx_marathon", title = "Race Day: Marathon", text = "Forty-two kilometres. The whole city is cheering.", weight = 0,
		choices = {
			{ label = "Steady all the way", hint = "Finish, and earn a perk.", clash = { stat = MP, foe = "The wall at 30K", coins = 2, base = 5, coinPower = 2 },
				win = { vitality = 4, setFlags = { "ac_marathon" }, addTrait = "ac_perk_runner", log = "You crossed the line and cried, and so did your family." },
				lose = { vitality = 2, log = "You hit the wall at thirty. You'll be back." } },
			{ label = "Chase a personal best", clash = { stat = "agility", foe = "The clock", coins = 2, base = 5, coinPower = 2 },
				win = { agility = 2, setFlags = { "ac_marathon" }, addTrait = "ac_perk_runner", log = "A personal best, and a medal bigger than your hand." },
				lose = { agility = 1, log = "Too fast too soon. You'll run smarter next year." } },
		} },
	-- ── pets ──
	{ id = "acx_petadopt", title = "The Animal Shelter", text = "Three animals look up at you from their pens.", weight = 0,
		choices = {
			{ label = "The shy dog", result = { [MP] = 1, setFlags = { "ac_pet", "ac_pet_dog" }, schedule = { event = "acx_pet_old", inYears = 13 }, log = "The shy dog leaned on your leg the whole way home." } },
			{ label = "The sleepy cat", result = { [MP] = 1, setFlags = { "ac_pet", "ac_pet_cat" }, schedule = { event = "acx_pet_old", inYears = 15 }, log = "The cat ignored you for a week, then slept on your face." } },
			{ label = "The tiny hamster", result = { [MP] = 1, setFlags = { "ac_pet", "ac_pet_small" }, schedule = { event = "acx_pet_old", inYears = 3 }, log = "The hamster stuffed its cheeks and looked delighted." } },
		} },
	{ id = "acx_pettrick", title = "Trick Training", text = "A bag of treats and a pet who is very interested.", weight = 0,
		choices = {
			{ label = "Lots of treats", clash = { stat = MP, foe = "A short attention span", coins = 2, base = 3, coinPower = 2 },
				win = { [MP] = 1, setFlags = { "ac_pet_smart" }, log = "Your pet learned to spin on command." },
				lose = { [MP] = 1, log = "Your pet learned to stare at the treat bag." } },
			{ label = "Patience and praise", clash = { stat = "intelligence", foe = "A short attention span", coins = 2, base = 3, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_pet_smart" }, log = "Your pet learned to wave hello." },
				lose = { intelligence = 1, log = "Not yet, but your pet loved the attention." } },
			{ label = "Let them teach you", result = { [MP] = 2, log = "Your pet taught you how to nap properly." } },
		} },
	{ id = "acx_petshow", title = "The Pet Show", text = "Brushed, fed, and lined up for the judges.", weight = 0,
		choices = {
			{ label = "Show off the trick", clash = { stat = "charisma", foe = "The judges", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_pet_show" }, addTrait = "ac_perk_pet", log = "Your pet did the trick perfectly and won a blue ribbon." },
				lose = { charisma = 1, log = "Your pet did the trick perfectly, right after the judges left." } },
			{ label = "Just enjoy the day", result = { [MP] = 2, log = "No ribbon, but your pet made forty friends." } },
		} },
	-- ── the later years ──
	{ id = "acx_memoir", title = "The Memoir", text = "A blank page. Where does your story start?", weight = 0,
		choices = {
			{ label = "Your childhood", result = { [MP] = 1, setFlags = { "ac_memoir_draft" }, log = "You wrote about your first home, and remembered things you'd forgotten." } },
			{ label = "The years of the Gates", result = { intelligence = 1, setFlags = { "ac_memoir_draft" }, codex = { "lx_history_first_year" }, log = "You wrote about the first Gates, and the world before them." } },
			{ label = "The people you knew", result = { charisma = 1, setFlags = { "ac_memoir_draft" }, log = "Every chapter is a name, and every name made you smile." } },
		} },
	{ id = "acx_memoir_pub", title = "Finding a Publisher", text = "A finished manuscript and a stack of addresses.", weight = 0,
		choices = {
			{ label = "Send it to publishers", clash = { stat = "intelligence", foe = "A tall slush pile", coins = 2, base = 4, coinPower = 2 },
				win = { money = { 2, 5 }, setFlags = { "ac_memoir_out" }, log = "A publisher said yes, and your book is in shops." },
				lose = { intelligence = 1, log = "Polite letters saying no. You'll polish it and try again." } },
			{ label = "Print it yourself", result = { money = -1, setFlags = { "ac_memoir_out" }, log = "You printed three hundred copies, and the library took ten." } },
		} },
	{ id = "acx_shop_open", title = "Your Quiet Shop", text = "An empty shopfront, freshly painted. What will it sell?", weight = 0,
		choices = {
			{ label = "Tea and cakes", result = { charisma = 1, setFlags = { "ac_shop" }, log = "Your tea shop smelled of ginger and warm sugar." } },
			{ label = "Second-hand books", result = { intelligence = 1, setFlags = { "ac_shop" }, log = "Your bookshop filled up with books and quiet readers." } },
			{ label = "Tools and repairs", result = { strength = 1, setFlags = { "ac_shop" }, log = "Your repair shop fixed half the street's kettles." } },
		} },
	{ id = "acx_shop_regulars", title = "The Regulars", text = "The same faces every morning. Each one has a story.", weight = 0,
		choices = {
			{ label = "Learn every name", result = { charisma = 2, setFlags = { "ac_shop_known" }, meet = { text = "a regular at your shop", bond = 45 }, log = "You know every regular's name, and their favourite." } },
			{ label = "Start a little club", result = { charisma = 1, [MP] = 1, setFlags = { "ac_shop_known" }, log = "Your shop's Thursday club has twelve members and a waiting list." } },
			{ label = "Keep to yourself", result = { [MP] = 1, log = "Quiet suits you. The regulars like it too." } },
		} },
}
