--[[
	TECHNIQUES: THE EXCHANGE LIST (ORIGINAL GAME CONTENT). Exchange Arts
	(Games/BitLeveling/Techniques.luau, group tq_abroad). Every spring the Association's exchange
	list offers a few Hunters with three years on the licence (tq_y3) a season abroad with a
	foreign school. Each school teaches a guest its first art, and its second only to a guest who
	is asked back, years later. All five schools, and everyone in them, are invented for this game:

	    the Kogetsu school, Kanazawa (a sword school)          Kogetsu First Form: Ebb   D-rank up
	        four years on                                      Final Form: Flood Tide    S-rank
	    the Foundry, outside Pittsburgh (the heavy style)      Foundry Hook              any rank
	        three years on                                     Freight Line              B-rank up
	    the Nine Bends lineage, the upper Yangtze              Nine Bends Palm           D-rank up
	        four years on                                      River Returns             B-rank up
	    the Monsoon Breath, a rooftop in Pune                  Monsoon Breath            any rank
	        three years on                                     Still Water Form          C-rank up
	    the Lantern Order, Bruges (a knightly order)           Lantern Oath              D-rank up
	        four years on                                      Vigil of the Order        A-rank up

	A life that already lives in a school's country isn't offered that school as an exchange
	(it would be no exchange). A season is a season: the first art is learned either way a guest
	goes about it; the choice is how. The return visit is where rank decides, and a guest whose
	rank can't carry the second art is still asked back, and told why.
]]

local T = require(script.Parent:WaitForChild("Technique_Kit"))
local chk, teach, learn, learnClash, nxt = T.chk, T.teach, T.learn, T.learnClash, T.next
local LIST = { "licensed", "tq_y3" }

return T.cards({
	-- ── JAPAN: the Kogetsu school ──
	{
		id = "tq_ex_japan", title = "The Exchange List: Kanazawa", weight = 5, cooldown = 7,
		when = { minAge = 20, form = T.from(2), flags = LIST, notDistrict = "tokyo", noTrait = T.id("kogetsu_ebb") },
		text = "This spring's exchange list has one place in Japan: a season at the Kogetsu school in Kanazawa, a sword school founded the year after the Gates came, in a hall that smells of cedar and floor polish. The letter that comes with the place is short. 'Guests sweep the floor for the first month. Guests learn one form. Guests do not ask about the others.' They teach it with a wooden blade; what you do with it afterwards, with a staff or a bow or your bare hands, is your own business.",
		choices = {
			learn("kogetsu_ebb", "Go, and sweep the floor", nil, { willpower = 1, agility = 1, setFlags = { "tq_ex_japan" }, schedule = nxt("tq_ex_japan_2", 4), log = "A month of sweeping. Then one form, Ebb, three hundred times a day: draw, cut, and the blade already back before the cut is finished. On your last morning the master watched you do it once and said a single word, which the other students told you afterwards was 'acceptable', and that she had last said it in the spring." }),
			{ label = "Go, and ask to spar with the youngest student", requires = { noTrait = T.id("kogetsu_ebb") }, clash = chk("agility", 2, 6, 3, "The youngest student of the Kogetsu school"),
				win = teach("kogetsu_ebb", { agility = 2, charisma = 1, setFlags = { "tq_ex_japan" }, schedule = nxt("tq_ex_japan_2", 4), log = "She was fourteen and came up to your shoulder, and it took everything you had to touch her sleeve once. The hall was silent. Then the master laughed, and you were excused the sweeping, and taught Ebb by the fourteen-year-old herself, who was merciless." }),
				lose = teach("kogetsu_ebb", { vitality = -2, setFlags = { "tq_ex_japan" }, schedule = nxt("tq_ex_japan_2", 4), log = "She was fourteen, and she put a wooden blade against your throat four times in one minute, with a look of polite regret. You swept the floor for two months, not one. You learned Ebb in the end, properly, from the floor up." }) },
			{ label = "Leave the place for somebody else", result = { log = "You left your name off the list. A Mage from another branch went. She came back walking differently." } },
		},
	},
	{
		id = "tq_ex_japan_2", title = "The Second Letter from Kanazawa", weight = 0, once = true,
		when = { minAge = 24, flags = { "licensed", "tq_ex_japan" }, noTrait = T.id("kogetsu_flood_tide") },
		text = "A letter from Kanazawa, four years on, in the same brief hand. 'The master is old. She would like to show the final form once more while she is able, and she has asked for the guests who swept well.' There is a train ticket in the envelope.",
		choices = {
			learn("kogetsu_flood_tide", "Go, and ask to be taught it", nil, { agility = 2, willpower = 2, log = "She showed it in the garden, once: one cut, and for a breath the whole garden was under water that wasn't there. Then she looked along the row of guests, and stopped at you, and held out the wooden blade. It took you the whole summer. The school has put your name on a small plaque by the door, below eleven others." }),
			{ label = "Go, and watch", hint = "Only an S-rank could carry the final form.", requires = { form = T.below(6) },
				result = { agility = 1, willpower = 1, sanity = 3, log = "She showed it once, in the garden, to nine guests from six countries. Only an S-rank could carry it, and none of you was one. That wasn't why she'd asked you. 'Somebody should have seen it,' she said. 'Now nine people have.' You swept the hall once more before you left, without being told to." } },
			{ label = "Send your regrets", result = { sanity = -1, log = "You wrote a polite letter. A polite letter came back. You've kept the train ticket." } },
		},
	},

	-- ── THE UNITED STATES: the Foundry ──
	{
		id = "tq_ex_usa", title = "The Exchange List: Pittsburgh", weight = 5, cooldown = 7,
		when = { minAge = 20, flags = LIST, notDistrict = { "us_west", "new_york" }, noTrait = T.id("foundry_hook") },
		text = "The Foundry is a guild gym in an old steel town outside Pittsburgh: a brick shed with chains hanging from the roof beams and a heavy bag made out of a boiler. The American heavy style was invented here by steelworkers who awakened in their forties and saw no reason to learn anything fancy. Its coach, a woman everybody calls Big Marge Kowalczyk, shakes your hand, and your whole arm goes numb.",
		choices = {
			learn("foundry_hook", "Throw one punch, her way, for a whole season", nil, { strength = 2, setFlags = { "tq_ex_usa" }, schedule = nxt("tq_ex_usa_2", 3), log = "One punch. Not from the arm: from the floor, up through the hip, with the arm only there to deliver it. She wouldn't show you a second thing all season. On your last day you hit the boiler and it rang like a bell, and every head in the shed turned." }),
			{ label = "Ask to hit the boiler on your first day", requires = { noTrait = T.id("foundry_hook") }, clash = chk("strength", 2, 5, 3, "A heavy bag made out of a boiler"),
				win = teach("foundry_hook", { strength = 2, charisma = 1, setFlags = { "tq_ex_usa" }, schedule = nxt("tq_ex_usa_2", 3), log = "It moved. Not far, but a boiler doesn't have to move far. Big Marge looked at the dent, and then at you. 'Wrong,' she said, 'but loud.' She spent the season making it right, and she let you sign the boiler, next to forty other names." }),
				lose = teach("foundry_hook", { vitality = -2, setFlags = { "tq_ex_usa" }, schedule = nxt("tq_ex_usa_2", 3), log = "The boiler did not move. Your wrist did. Big Marge strapped it herself, humming, and started you on the light bag with the other hand. By the end of the season you could hit the boiler properly, and you'd learned which end of a punch does the work." }) },
			{ label = "Leave the place for somebody else", result = { log = "You left your name off the list. A Tanker from another branch went, and came back unable to stop talking about a boiler." } },
		},
	},
	{
		id = "tq_ex_usa_2", title = "Back to the Foundry", weight = 0, once = true,
		when = { minAge = 23, flags = { "licensed", "tq_ex_usa" }, noTrait = T.id("freight_line") },
		text = "A postcard of a steel bridge, three years on, in block capitals: 'YOU STILL THROW IT RIGHT? COME AND SHOW ME. BRING A COAT. MARGE.' The Foundry has a second lesson, it turns out, that it only gives to people who come back: not a punch, this time. A line.",
		choices = {
			learn("freight_line", "Go back, and learn the line", nil, { strength = 2, vitality = 3, log = "The heavy style's whole argument, she said, is that the shortest way through a thing is through it. She stood eight of her biggest in a row across the shed and told you to be on the other side. You were, on the fourth try. They bought you dinner. All eight." }),
			{ label = "Go back, and hold the bag for the big ones", hint = "The line takes a B-rank's mana to finish.", requires = { form = T.below(4) },
				result = { strength = 1, vitality = 3, charisma = 1, log = "The line takes a B-rank's weight of mana to finish, and you'd both read your card. She had you hold the boiler steady while her heavy hitters ran it. 'Nobody learns the line without somebody holding the bag,' she said. 'Half of what I know I learned holding it.'" } },
			{ label = "Send a postcard back", result = { charisma = 1, log = "You sent a postcard of your own branch, which is a concrete box. 'STILL THROW IT RIGHT,' you wrote. She sent back a photograph of the boiler. Your name's still on it." } },
		},
	},

	-- ── CHINA: the Nine Bends lineage ──
	{
		id = "tq_ex_china", title = "The Exchange List: The Upper Yangtze", weight = 5, cooldown = 7,
		when = { minAge = 20, form = T.from(2), flags = LIST, notDistrict = "beijing", noTrait = T.id("nine_bends_palm") },
		text = "The Nine Bends lineage has taught in the same courtyard, in a river town above Chongqing, for four generations: three generations longer than there have been Gates. Its art was made for river boatmen. Mana, says its teacher, is only a faster river. Old Master Fei has agreed to take one exchange guest this year, and would like it understood that he did not want to.",
		choices = {
			learn("nine_bends_palm", "Carry water up from the river until he relents", nil, { vitality = 2, willpower = 1, setFlags = { "tq_ex_china" }, schedule = nxt("tq_ex_china_2", 4), log = "Forty days of buckets. On the forty-first he took one from you, set it on the wall, and pushed the air a hand's width in front of it. The bucket stayed where it was. The water left. 'The hand stops,' he said. 'The push arrives afterwards. Again.'" }),
			{ label = "Push hands with his granddaughter", requires = { noTrait = T.id("nine_bends_palm") }, clash = chk("agility", 2, 5, 3, "Old Master Fei's granddaughter"),
				win = teach("nine_bends_palm", { agility = 2, setFlags = { "tq_ex_china" }, schedule = nxt("tq_ex_china_2", 4), log = "She was a civil engineer, home for the holidays, and plainly bored. You kept your feet for a full minute, which nobody from outside the lineage does. Old Master Fei, who'd been pretending to read a newspaper, folded it. You were taught the palm without carrying one bucket." }),
				lose = teach("nine_bends_palm", { sanity = -1, setFlags = { "tq_ex_china" }, schedule = nxt("tq_ex_china_2", 4), log = "You were sitting in the fish pond before you knew she'd moved. She helped you out, apologised, and went back to her drawings. You carried water for sixty days after that, not forty. You have the palm. You have great respect for civil engineers." }) },
			{ label = "Leave the place for somebody else", result = { log = "You left your name off the list. Nobody else put theirs down either. Old Master Fei is said to have been delighted." } },
		},
	},
	{
		id = "tq_ex_china_2", title = "The Tenth", weight = 0, once = true,
		when = { minAge = 24, flags = { "licensed", "tq_ex_china" }, noTrait = T.id("river_returns") },
		text = "A parcel from the river town, four years on: a jar of pickled mustard greens and a note in the granddaughter's neat engineer's hand. 'He says you may come back. He says he didn't say that. Come in the autumn, when the river is low, and he'll show you the thing about the tenth.'",
		choices = {
			learn("river_returns", "Go back in the autumn", nil, { willpower = 2, vitality = 3, log = "'Yield nine times,' he said, 'and the tenth is yours.' He had the granddaughter push you across the courtyard nine times. The tenth time you didn't go anywhere, and she sat down in the fish pond herself, laughing. He pretended not to see. He was not pretending very hard." }),
			{ label = "Go back, and learn to yield", hint = "The tenth takes a B-rank's mana to hold.", requires = { form = T.below(4) },
				result = { willpower = 2, agility = 1, sanity = 2, log = "The tenth, he said, needs more river than your rank has. 'The nine, anyone can learn. Most people's trouble is the nine.' You spent the autumn being pushed across a courtyard and learning not to mind. It's helped with more than fighting." } },
			{ label = "Eat the mustard greens and write to thank them", result = { sanity = 1, log = "They were very good. You wrote. The granddaughter wrote back with a diagram of a bridge she's building. It has nine bends in it, she says, for no engineering reason." } },
		},
	},

	-- ── INDIA: the Monsoon Breath ──
	{
		id = "tq_ex_india", title = "The Exchange List: Pune", weight = 5, cooldown = 7,
		when = { minAge = 20, flags = LIST, notDistrict = "mumbai", noTrait = T.id("monsoon_breath") },
		text = "The Monsoon Breath is taught on a rooftop in Pune at five in the morning by a retired railway clerk, Mr Deshpande, who awakened at fifty-eight as an E-rank and has outlasted two A-ranks from his own street. He takes exchange guests because the Association pays for the tea. 'I cannot make you stronger,' he says. 'I can make you less tired. In my experience that is worth more.'",
		choices = {
			learn("monsoon_breath", "Breathe on the rooftop every morning for a season", nil, { willpower = 1, sanity = 3, setFlags = { "tq_ex_india" }, schedule = nxt("tq_ex_india_2", 3), log = "In for the rain, out for the flood. It sounded like nothing. By the third week you were sleeping eight hours and waking before the alarm, and by the last the fear that had lived in your shoulders since your first raid had gone out with the breath and not come back." }),
			{ label = "Try it in a real downpour, the way he says it was made", requires = { noTrait = T.id("monsoon_breath") }, clash = chk("willpower", 2, 5, 3, "A monsoon downpour at five in the morning"),
				win = teach("monsoon_breath", { willpower = 2, sanity = 2, setFlags = { "tq_ex_india" }, schedule = nxt("tq_ex_india_2", 3), log = "The rain came down like a wall and you stood in it and breathed, and somewhere in the second minute you stopped being a person in the rain and were simply part of the weather. Mr Deshpande watched from under an umbrella. 'Yes,' he said. 'That. Now come in, you'll catch a cold.'" }),
				lose = teach("monsoon_breath", { vitality = -1, setFlags = { "tq_ex_india" }, schedule = nxt("tq_ex_india_2", 3), log = "You caught a cold. He brought ginger tea and taught you the breath sitting on the stairs, indoors, with a blanket round you, which he said was how he'd learned it himself, and that the downpour was mostly a story he told guests." }) },
			{ label = "Leave the place for somebody else", result = { log = "You left your name off the list. Five in the morning is five in the morning in any country." } },
		},
	},
	{
		id = "tq_ex_india_2", title = "The Bottom of the Breath", weight = 0, once = true,
		when = { minAge = 23, flags = { "licensed", "tq_ex_india" }, noTrait = T.id("still_water_form") },
		text = "A letter from Pune, three years on, typed, with two corrections in ink. Mr Deshpande has a new exchange guest who cannot sit still, and it has reminded him that there's a second half he never showed you: what happens if, at the bottom of the breath, you simply wait. 'It is not difficult,' he writes. 'It is only that nobody your age will do it.'",
		choices = {
			learn("still_water_form", "Go back, and wait at the bottom of the breath", nil, { willpower = 2, sanity = 3, log = "At the bottom of the breath, if you wait, the mana pools like rain in a courtyard. You sat on the rooftop for an hour with a scraped knee and watched it close. The new guest, who can't sit still, sat still to watch. 'There,' said Mr Deshpande to her. 'You see what patience looks like. It looks boring.'" }),
			{ label = "Go back, and learn to wait", hint = "The pool takes more mana than your rank has.", requires = { form = T.below(3) },
				result = { willpower = 2, sanity = 4, log = "'For you and me,' he said, one low rank to another, 'the pool is small. A cupful. But you can still sit by it.' You sat by it every morning for a month. A cupful, it turns out, is a good deal more than most people ever have." } },
			{ label = "Write back that you'll come next year", result = { sanity = 1, log = "You wrote. He replied by return: 'Next year is also good.' He's been saying that about everything for seventy years, and so far he's been right." } },
		},
	},

	-- ── EUROPE: the Lantern Order ──
	{
		id = "tq_ex_europe", title = "The Exchange List: Bruges", weight = 5, cooldown = 7,
		when = { minAge = 20, form = T.from(2), flags = LIST, noTrait = T.id("lantern_oath") },
		text = "The Lantern Order keeps a chapter house on a canal in Bruges. It was founded the winter after the first Gates by a retired sergeant and four night-shift nurses, and it has ranks, vows, a kitchen rota and a rule that nobody eats until the watch has been fed. It takes one exchange guest a year, for a season, as a lay squire. The first vow is spoken aloud in a cold hall at dawn, and the Order would like you to know that it is not a formality.",
		choices = {
			learn("lantern_oath", "Take the first vow, and mean it", nil, { willpower = 2, setFlags = { "tq_ex_europe" }, schedule = nxt("tq_ex_europe_2", 4), log = "'I will hold a light over whoever is behind me.' You said it in a hall where your breath showed, in front of forty knights and the kitchen staff, and a light came up over your shoulder that you hadn't put there. The Order's oldest knight, who is seventy and does the accounts, nodded and went back to her ledger." }),
			{ label = "Ask to stand the cold watch on the canal first", requires = { noTrait = T.id("lantern_oath") }, clash = chk("willpower", 2, 5, 3, "A January night on a canal wall"),
				win = teach("lantern_oath", { willpower = 2, vitality = 2, setFlags = { "tq_ex_europe" }, schedule = nxt("tq_ex_europe_2", 4), log = "Eight hours on the canal wall in January, with a lantern and a flask. At dawn the watch-knight who relieved you looked at the frost on your shoulders and took you straight to the hall. You made the vow with your teeth chattering. They say it took at once. They fed you first." }),
				lose = teach("lantern_oath", { vitality = -2, setFlags = { "tq_ex_europe" }, schedule = nxt("tq_ex_europe_2", 4), log = "You lasted until four. The watch-knight found you asleep against the lantern and carried you in. Nobody mentioned it. You made the vow a week later, when you'd stopped sneezing, and were put on the kitchen rota for the rest of the season, which you came to like." }) },
			{ label = "Leave the place for somebody else", result = { log = "You left your name off the list. A Healer from another branch went. She writes to them still." } },
		},
	},
	{
		id = "tq_ex_europe_2", title = "The Vigil", weight = 0, once = true,
		when = { minAge = 24, flags = { "licensed", "tq_ex_europe" }, noTrait = T.id("vigil_of_the_order") },
		text = "A letter from Bruges, four years on, sealed with a lantern in blue wax. A lay squire who keeps the first vow for four years may be asked to stand the vigil: one whole night, alone, in the hall, before the Order's knights go through their first Gate of the season. Very few guests are asked. The letter doesn't say what happens at dawn.",
		choices = {
			learn("vigil_of_the_order", "Go, and stand the vigil", nil, { willpower = 3, vitality = 3, log = "One night, alone, standing. Somewhere before dawn the whole of it gathered: every hour of the watch, in one breath. When the knights filed in, you let it out, and every one of them straightened as though a hand had been laid on their shoulder. They knighted you at breakfast. There was a certificate. The oldest knight did the accounts for it." }),
			{ label = "Go, and stand it as a squire", hint = "The vigil's light is an A-rank's.", requires = { form = T.below(5) },
				result = { willpower = 3, sanity = 3, charisma = 1, log = "The light of the vigil is an A-rank's, the letter had said, in a postscript, kindly. You stood the night anyway. At dawn the knights filed past and each of them touched your shoulder. No light came. They said that wasn't the part that mattered, and at breakfast they fed you first." } },
			{ label = "Write that you can't leave your own city this year", result = { sanity = 1, log = "They understood. An order that keeps a watch knows about not leaving. The blue seal is on your shelf." } },
		},
	},
})
