--[[
	FAMILY AND THE PEOPLE CLOSE TO YOU (BitLeveling, ORIGINAL GAME CONTENT).

	THE DO TAB'S FAMILY CARDS (weight 0, opened by Activities_Life.luau): the family restaurant,
	a family trip, sibling game night, a grandparent's house, the holidays, a reunion.
	FAMILY EVENTS BY AGE (the year's own cards): six small ones for the years before you walk (fam_tiny_), meeting a grandparent (or being raised by one),
	sibling rivalry, the summer trip, a grandparent's lesson and their first-Gate story, asking
	for a pet, moving out, parents retiring.
	SCENES WITH SOMEONE (`social`, weight 0): what "Spend the day together" opens in the people
	list (Interactions.luau), for parents, siblings, grandparents, friends, mentors, rivals,
	children and neighbours. {rel} is the person; a `bond` lands on them.
]]
local MP = "willpower" -- the Mana stat (MP)
local PARENTS = { "mother", "father" }
local HOME = { "mother", "father", "grandparent" }
local PET_FLAGS = { "ac_pet", "ac_pet_dog", "ac_pet_cat", "ac_pet_small", "ac_pet_smart" }

return {
	-- ══ THE DO TAB'S FAMILY CARDS ══
	{ id = "acx_famshop", title = "The Family Restaurant", text = "Friday night. Every table is full, and the kitchen is loud.", weight = 0,
		choices = {
			{ label = "Wait tables", result = { money = 1, charisma = 1, relationBond = { kind = "family", amount = 3 }, log = "You carried forty bowls without spilling one." } },
			{ label = "Cook in the back", result = { strength = 1, setFlags = { "ac_cook_good" }, relationBond = { kind = "family", amount = 4 }, log = "You learned the family recipe, and it's yours now too." } },
			{ label = "Fix the menu board", result = { intelligence = 1, relationBond = { kind = "family", amount = 2 }, log = "The new menu board is neat, and spelled right for once." } },
		} },
	{ id = "acx_famtrip", title = "Family Road Trip", text = "The car is packed. Someone forgot the snacks.", weight = 0,
		choices = {
			{ label = "To the beach", result = { vitality = 2, relationBond = { kind = "family", amount = 5 }, log = "You built a sandcastle with a moat and a tiny Gate." } },
			{ label = "To the mountains", result = { strength = 1, [MP] = 1, relationBond = { kind = "family", amount = 5 }, log = "Everyone complained on the climb and cheered at the top." } },
			{ label = "Take the shortcut", clash = { stat = "luck", foe = "A very long road", coins = 2, base = 3, coinPower = 2 },
				win = { luck = 1, relationBond = { kind = "family", amount = 6 }, log = "The shortcut worked, and you got there first." },
				lose = { relationBond = { kind = "family", amount = 4 }, log = "You got lost for three hours, and everyone sang the whole way." } },
		} },
	{ id = "acx_sibgames", title = "Sibling Game Night", text = "{sibling} has the board out. The trash talk has begun.", weight = 0, when = { hasRelation = "sibling" },
		choices = {
			{ label = "Play to win", clash = { stat = "intelligence", foe = "{sibling}", coins = 2, base = 3, coinPower = 2 },
				win = { intelligence = 1, relationBond = { kind = "sibling", amount = 2 }, log = "You won, and {sibling} demanded a rematch." },
				lose = { relationBond = { kind = "sibling", amount = 4 }, log = "{sibling} won and talked about it for a week." } },
			{ label = "Let them win", result = { [MP] = 1, relationBond = { kind = "sibling", amount = 6 }, log = "{sibling} won, and suspected nothing." } },
			{ label = "Team up against the grown-ups", result = { charisma = 1, relationBond = { kind = "family", amount = 4 }, log = "You and {sibling} crushed the grown-ups, and it was glorious." } },
		} },
	{ id = "acx_grandvisit", title = "Grandparent's House", text = "{grandparent} had the kettle on before you knocked.", weight = 0, when = { hasRelation = "grandparent" },
		choices = {
			{ label = "Ask about the old days", result = { intelligence = 1, relationBond = { kind = "grandparent", amount = 6 }, log = "{grandparent} told you about life before the Gates." } },
			{ label = "Help in the garden", result = { vitality = 1, strength = 1, relationBond = { kind = "grandparent", amount = 5 }, log = "You pulled weeds while {grandparent} told you which ones were secretly herbs." } },
			{ label = "Eat everything they cook", result = { vitality = 2, relationBond = { kind = "grandparent", amount = 7 }, log = "{grandparent} kept bringing food until you couldn't move." } },
		} },
	{ id = "acx_holiday", title = "New Year at Home", text = "The house smells of rice cake soup. Everyone is home.", weight = 0,
		choices = {
			{ label = "Bow to the elders", result = { money = { 0, 1 }, relationBond = { kind = "family", amount = 5 }, log = "You bowed, got a red envelope, and a lecture about saving it." } },
			{ label = "Make dumplings together", result = { charisma = 1, relationBond = { kind = "family", amount = 5 }, log = "Your dumplings were lumpy, and everyone ate them anyway." } },
			{ label = "Fly kites outside", result = { agility = 1, [MP] = 1, relationBond = { kind = "family", amount = 4 }, log = "Your kite flew higher than anyone's, until the tree." } },
		} },
	{ id = "acx_reunion", title = "Family Reunion", text = "Cousins you barely know, and one very long table.", weight = 0,
		choices = {
			{ label = "Help in the kitchen", result = { strength = 1, relationBond = { kind = "family", amount = 5 }, log = "You chopped vegetables for forty people and earned an aunt's respect." } },
			{ label = "Play with the little cousins", result = { charisma = 1, [MP] = 1, log = "The little cousins made you their horse for three hours." } },
			{ label = "Listen to the old stories", result = { intelligence = 1, codex = { "lx_life_neighbours" }, log = "You learned your family once ran a tiny shop by the sea." } },
		} },

	-- ══ FAMILY EVENTS BY AGE ══
	-- a grandparent: the one who raises you, or one who moves in nearby
	{ id = "fam_gran_home", title = "Grandmother's House", text = "Your grandmother's apartment is small, warm, and full of photos.", weight = 1, always = true, once = true,
		when = { flags = { "origin_gran" }, noRelation = "grandparent", maxAge = 4 },
		result = { [MP] = 1, addRelation = { kind = "grandparent", bond = 80, age = { 56, 64 } }, log = "Your grandmother sang you to sleep every night." } },
	-- (the years before you walk anywhere: who's at home. One place a year, so it's as often one of these as a puddle)
	{ id = "fam_tiny_shoulders", title = "On {father}'s Shoulders", text = "From up here you can see everything: the market, the tram, and a small blue light at the end of the street that nobody goes near.", weight = 20, once = true,
		when = { hasRelation = "father", minAge = 2, maxAge = 4 },
		choices = {
			{ label = "Point at the light", result = { [MP] = 1, relationBond = { kind = "father", amount = 5 }, log = "'That's a Gate,' says {father}. 'We go the other way.' You looked back at it until the corner." } },
			{ label = "Steer by the ears", result = { charisma = 1, relationBond = { kind = "father", amount = 6 }, log = "Left ear, left. Right ear, right. {father} walked into a lamp post." } },
		} },
	{ id = "fam_tiny_song", title = "The Siren Song", text = "Some nights a siren goes, far away. {mother} always sings the same song over it, a bit louder than the siren.", weight = 20, once = true,
		when = { hasRelation = "mother", minAge = 2, maxAge = 4 },
		choices = {
			{ label = "Sing it too", result = { charisma = 1, relationBond = { kind = "mother", amount = 6 }, log = "You only know one word of it. You sang that one very loud." } },
			{ label = "Ask what the siren wants", result = { intelligence = 1, relationBond = { kind = "mother", amount = 5 }, log = "'It wants everybody to go inside,' says {mother}. 'And look. We're inside.'" } },
		} },
	{ id = "fam_tiny_bed", title = "Under the Bed", text = "There's a monster under your bed. {father} has gone in after it with a slipper.", weight = 20, once = true,
		when = { hasRelation = "father", minAge = 3, maxAge = 4 },
		choices = {
			{ label = "Go in and help", result = { strength = 1, relationBond = { kind = "father", amount = 6 }, log = "It was a sock. You both agreed that it was a big one." } },
			{ label = "Hold the light", result = { [MP] = 1, relationBond = { kind = "father", amount = 5 }, log = "You held it with both hands and didn't drop it once. {father} says every team needs one of you." } },
		} },
	{ id = "fam_tiny_window", title = "The Last Tram", text = "{mother} works late. You're allowed to stay up until the last tram, if you stand at the window and don't blink.", weight = 20, once = true,
		when = { hasRelation = "mother", minAge = 3, maxAge = 4 },
		choices = {
			{ label = "Wave until she sees", result = { [MP] = 1, relationBond = { kind = "mother", amount = 6 }, log = "She waved back with her whole bag. Somebody's dinner fell out." } },
			{ label = "Hide behind the door", result = { agility = 1, relationBond = { kind = "mother", amount = 5 }, log = "You jumped out. She screamed. You were both very happy with that." } },
		} },
	{ id = "fam_tiny_tower", title = "The Tallest Tower", text = "{sibling} has built a tower of everything in the kitchen. 'Don't touch it,' says {sibling}. 'Don't even breathe.'", weight = 20, once = true,
		when = { hasRelation = "sibling", minAge = 2, maxAge = 4 },
		choices = {
			{ label = "Touch it", result = { luck = 1, relationBond = { kind = "sibling", amount = 2 }, log = "It took four seconds to fall and an hour to pick up. {sibling} still talks about it." } },
			{ label = "Hand up a cup", result = { agility = 1, relationBond = { kind = "sibling", amount = 6 }, log = "'...All right,' says {sibling}. 'You can be the crane.' It reached the lamp." } },
		} },
	{ id = "fam_tiny_soup", title = "Stir It Slowly", text = "{grandparent} puts you on a chair by the stove and gives you the long spoon. This is an important job.", weight = 20, once = true,
		when = { hasRelation = "grandparent", minAge = 2, maxAge = 4 },
		choices = {
			{ label = "Stir it slowly", result = { [MP] = 1, relationBond = { kind = "grandparent", amount = 6 }, log = "You stirred until your arm went to sleep. {grandparent} told everybody that you made it." } },
			{ label = "Put something in it", result = { luck = 1, relationBond = { kind = "grandparent", amount = 5 }, log = "It was a button. {grandparent} ate around it and said it needed salt." } },
		} },
	{ id = "fam_gran_meet", title = "Grandparent Moves Nearby", text = "A taxi stops two streets away and your grandparent gets out with one suitcase, a rice cooker and a bag of sweets with your name on it. 'I'm not here to be looked after,' they tell your parents. 'I'm here to keep an eye on this one.' They point at you.", weight = 1, always = true, once = true,
		when = { minAge = 3, maxAge = 10, noRelation = "grandparent", notFlags = { "origin_gran", "vx_nogran" }, chance = 0.3 },
		result = { charisma = 1, addRelation = { kind = "grandparent", bond = 60, age = { 56, 66 } }, log = "Sundays are theirs now: sweets in the left pocket, questions about school in the right. You've learned to answer the questions first." } },
	{ id = "fam_first_gate", title = "The First Gate Story", text = "{grandparent} tells you where they were the day the first Gate opened.", weight = 1, always = true, rests = true, once = true,
		when = { hasRelation = "grandparent", minAge = 8, maxAge = 20, minYear = 2, chance = 0.3 },
		choices = {
			{ label = "Listen to every word", result = { [MP] = 1, codex = { "lx_history_first_year" }, relationBond = { kind = "grandparent", amount = 6 }, log = "{grandparent} was buying fish when the sky split. They still remember the silence." } },
			{ label = "Write it down", result = { intelligence = 2, setFlags = { "ac_family_story" }, relationBond = { kind = "grandparent", amount = 5 }, log = "You wrote it all down, and {grandparent} corrected your spelling." } },
		} },
	{ id = "fam_gran_lesson", title = "Grandparent's Lesson", text = "{grandparent} wants to teach you something old.", weight = 6, cooldown = 3,
		when = { hasRelation = "grandparent", minAge = 8, maxAge = 25 },
		choices = {
			{ label = "Calligraphy", result = { intelligence = 1, [MP] = 1, relationBond = { kind = "grandparent", amount = 5 }, log = "Your brush strokes wobbled, and {grandparent} said they were perfect." } },
			{ label = "Folding dumplings", result = { charisma = 1, setFlags = { "ac_cook_good" }, relationBond = { kind = "grandparent", amount = 5 }, log = "Fifty dumplings later, yours finally looked like dumplings." } },
			{ label = "Fishing at dawn", result = { [MP] = 2, relationBond = { kind = "grandparent", amount = 5 }, log = "You caught nothing, and talked about everything." } },
		} },
	{ id = "fam_gran_slow", title = "Slowing Down", text = "{grandparent} walks slower now, and naps more.", weight = 5, once = true,
		when = { hasRelation = "grandparent", minAge = 14 },
		choices = {
			{ label = "Visit every week", result = { [MP] = 1, relationBond = { kind = "grandparent", amount = 10 }, log = "Every Sunday, tea with {grandparent}. You never missed one." } },
			{ label = "Teach them video calls", result = { intelligence = 1, relationBond = { kind = "grandparent", amount = 6 }, log = "{grandparent} calls you every day now, mostly by accident." } },
		} },
	-- siblings
	{ id = "fam_sib_rivalry", title = "Sibling Rivalry", text = "{sibling} says they're the favorite. They might be right.", weight = 6, cooldown = 4,
		when = { hasRelation = "sibling", minAge = 8, maxAge = 18 },
		choices = {
			{ label = "Race them to prove it", clash = { stat = "agility", foe = "{sibling}", coins = 2, base = 3, coinPower = 2 },
				win = { agility = 1, relationBond = { kind = "sibling", amount = 2 }, log = "You won the race. Nobody's the favorite, apparently." },
				lose = { relationBond = { kind = "sibling", amount = 3 }, log = "{sibling} won, and is now unbearable." } },
			{ label = "Make peace with snacks", result = { charisma = 1, relationBond = { kind = "sibling", amount = 6 }, log = "Shared snacks ended the war, for now." } },
			{ label = "Out-study them", result = { intelligence = 1, log = "Your report card spoke for itself." } },
		} },
	{ id = "fam_new_sibling", title = "A New Baby", text = "There's a tiny, loud new person in the house.", weight = 3, once = true,
		when = { hasRelation = "mother", minAge = 3, maxAge = 11 },
		choices = {
			{ label = "Hold the baby", result = { charisma = 1, [MP] = 1, addRelation = { kind = "sibling", bond = 60, age = 0 }, log = "The baby grabbed your finger and wouldn't let go." } },
			{ label = "Ask if it can go back", result = { charisma = 1, addRelation = { kind = "sibling", bond = 45, age = 0 }, log = "The answer was no. You got used to it." } },
		} },
	{ id = "fam_sib_help", title = "Sibling Needs a Hand", text = "{sibling} is moving flats and has no one else to ask.", weight = 5, cooldown = 4,
		when = { hasRelation = "sibling", minAge = 18, maxAge = 50 },
		choices = {
			{ label = "Carry every box", result = { strength = 1, relationBond = { kind = "sibling", amount = 8 }, log = "Forty boxes, four floors, and {sibling} bought dinner." } },
			{ label = "Lend them some money", result = { money = -1, relationBond = { kind = "sibling", amount = 10 }, log = "{sibling} paid you back a year later, with interest in dumplings." } },
			{ label = "Give advice instead", result = { intelligence = 1, relationBond = { kind = "sibling", amount = 3 }, log = "{sibling} ignored your advice, and it worked out anyway." } },
		} },
	-- parents and home
	{ id = "fam_summer_trip", title = "The Summer Trip", text = "Your parents want a family trip. Everyone wants somewhere else.", weight = 5, cooldown = 4,
		when = { hasRelation = PARENTS, minAge = 6, maxAge = 16 },
		choices = {
			{ label = "Vote for the beach", result = { vitality = 2, relationBond = { kind = "family", amount = 4 }, log = "Sunburn, shaved ice, and a perfect week." } },
			{ label = "Vote for the city", result = { intelligence = 1, relationBond = { kind = "family", amount = 4 }, log = "Museums, markets, and too much walking." } },
			{ label = "Let your sibling pick", result = { charisma = 1, relationBond = { kind = "family", amount = 6 }, log = "Your sibling picked a theme park. Nobody complained." } },
		} },
	{ id = "fam_game_night", title = "Family Game Night", text = "The board game is out. Someone always cheats.", weight = 5, cooldown = 3,
		when = { hasRelation = { "mother", "father", "sibling", "grandparent" }, minAge = 6, maxAge = 16 },
		choices = {
			{ label = "Play fair", result = { intelligence = 1, relationBond = { kind = "family", amount = 4 }, log = "You lost fairly, and felt very noble about it." } },
			{ label = "Catch the cheater", result = { charisma = 1, relationBond = { kind = "family", amount = 3 }, log = "It was a grown-up. It's always a grown-up." } },
		} },
	{ id = "fam_parent_worry", title = "A Worried Call", text = "{mother} saw a Gate on the news near your school.", weight = 5, cooldown = 4,
		when = { hasRelation = "mother", minAge = 12, maxAge = 19, minYear = 1 },
		choices = {
			{ label = "Promise to text her", result = { relationBond = { kind = "mother", amount = 6 }, log = "You texted {mother} every hour. She replied with hearts." } },
			{ label = "Show her the drill map", result = { intelligence = 1, relationBond = { kind = "mother", amount = 4 }, codex = { "lx_life_drills" }, log = "{mother} studied the shelter map, then made you study it too." } },
		} },
	{ id = "fam_parent_birthday", title = "A Parent's Birthday", text = "{father}'s birthday is tomorrow, and you forgot. The shops shut in an hour, the oven has a mind of its own, and all you have is some card, a pen and what's in your pocket. {father} is whistling in the next room and suspects nothing.", weight = 5, cooldown = 5,
		when = { hasRelation = "father", minAge = 8 },
		choices = {
			{ label = "Bake a cake", clash = { stat = "intelligence", foe = "The oven", coins = 2, base = 3, coinPower = 2 },
				win = { relationBond = { kind = "father", amount = 8 }, log = "{father} ate three slices and asked for the recipe." },
				lose = { relationBond = { kind = "father", amount = 6 }, log = "The cake sank in the middle. {father} called it a crater cake and loved it." } },
			{ label = "Make a card", result = { charisma = 1, relationBond = { kind = "father", amount = 5 }, log = "{father} kept the card on the fridge for a year." } },
			{ label = "Buy a gift", result = { money = -1, relationBond = { kind = "father", amount = 6 }, log = "A warm scarf. {father} wore it in summer." } },
		} },
	{ id = "fam_pet_ask", title = "Can We Get a Pet?", text = "You've asked for a pet every day for a month.", weight = 5, once = true,
		when = { hasRelation = HOME, notFlags = { "ac_pet" }, minAge = 7, maxAge = 14 },
		choices = {
			{ label = "Promise to walk a dog daily", clash = { stat = "charisma", foe = "The grown-ups", coins = 2, base = 4, coinPower = 2 },
				win = { [MP] = 1, setFlags = { "ac_pet", "ac_pet_dog" }, schedule = { event = "acx_pet_old", inYears = 13 }, log = "A scruffy shelter dog came home, and chose your bed." },
				lose = { [MP] = 1, log = "'When you're older,' they said. You'll remember that." } },
			{ label = "Ask for a hamster", result = { [MP] = 1, setFlags = { "ac_pet", "ac_pet_small" }, schedule = { event = "acx_pet_old", inYears = 3 }, log = "A hamster came home in a tiny box, very pleased with itself." } },
		} },
	-- a pet's goodbye, scheduled when it comes home (here, or from the DO tab's shelter visit)
	{ id = "acx_pet_old", title = "Old Friend", text = "Your pet is old now, and sleeps in the sun all day.", weight = 0, when = { flags = { "ac_pet" } },
		choices = {
			{ label = "Spend every day together", result = { [MP] = 1, clearFlags = PET_FLAGS, log = "One quiet spring morning, your old friend didn't wake up. You planted a tree for them." } },
			{ label = "Make a photo album", result = { intelligence = 1, clearFlags = PET_FLAGS, log = "You filled an album with their photos, and keep it by your bed." } },
		} },
	{ id = "fam_shop_rush", title = "Raid Team at the Restaurant", text = "A raid team walks into your family's restaurant, starving.", weight = 8, cooldown = 2,
		when = { flags = { "origin_shop" }, hasRelation = PARENTS, minAge = 10, maxAge = 22, minYear = 1 },
		choices = {
			{ label = "Serve them fast", result = { agility = 1, money = 1, log = "Eight bowls in four minutes. The Tanker tipped double." } },
			{ label = "Ask about their raid", result = { intelligence = 1, codex = { "lore_ranks" }, log = "The Healer drew you a map of the Gate on a napkin." } },
			{ label = "Ask for a photo", result = { charisma = 1, log = "The photo hangs by the till now, with all eight signatures." } },
		} },
	{ id = "fam_shop_future", title = "The Restaurant's Future", text = "Your parents ask if you'd keep the restaurant going someday.", weight = 10, once = true,
		when = { flags = { "origin_shop" }, hasRelation = PARENTS, minAge = 17, maxAge = 24 },
		choices = {
			{ label = "Promise to keep it going", result = { setFlags = { "ac_cook_good", "ac_family_shop_heir" }, relationBond = { kind = "family", amount = 8 }, log = "Your parents hugged you, and handed you an apron." } },
			{ label = "Follow your own path", result = { [MP] = 1, relationBond = { kind = "family", amount = 3 }, log = "They understood, and said the door is always open." } },
		} },
	{ id = "fam_moving_out", title = "Moving Out?", text = "A flat has come up: one room, one window, a sink you could wash one bowl in. At home there's hot soup every night and someone who asks where you've been. The agent wants an answer by Friday. So, you can tell, do your parents.", weight = 8, once = true,
		when = { hasRelation = PARENTS, minAge = 19, maxAge = 27 },
		choices = {
			{ label = "Get your own place", result = { [MP] = 1, charisma = 1, money = -1, log = "Your first flat had one window and felt like a palace. You ate noodles on the floor and rang home twice, just to say the kettle worked." } },
			{ label = "Stay and save money", result = { money = 2, relationBond = { kind = "family", amount = 4 }, log = "You saved a lot, and ate very well. Some nights you lay awake and wondered what your own key would sound like." } },
		} },
	{ id = "fam_parents_retire", title = "Your Parents Retire", text = "Your parents have worked their last day.", weight = 6, once = true,
		when = { hasRelation = PARENTS, minAge = 28, maxAge = 50 },
		choices = {
			{ label = "Throw them a party", result = { money = -1, charisma = 1, relationBond = { kind = "family", amount = 8 }, log = "Your parents danced at their own party, badly and happily." } },
			{ label = "Plan them a trip", result = { money = -2, relationBond = { kind = "family", amount = 10 }, log = "Your parents sent you a hundred photos of the sea." } },
		} },

	-- ══ SCENES WITH SOMEONE ("Spend the day together") ══
	{ id = "sc_mother_cook", title = "Cooking with {rel}", text = "{rel} hands you an apron and a wooden spoon.", weight = 0, social = { kinds = { "mother" } },
		choices = {
			{ label = "Learn her stew", result = { bond = { 5, 8 }, intelligence = 1, setFlags = { "ac_cook_good" }, log = "{rel}'s stew is yours now too." } },
			{ label = "Talk while she cooks", result = { bond = { 6, 9 }, [MP] = 1, log = "You talked for an hour, and the stew burned a little." } },
		} },
	{ id = "sc_father_fix", title = "Fixing the Bike", text = "{rel} has the bike upside down and a box of tools.", weight = 0, social = { kinds = { "father" } },
		choices = {
			{ label = "Hand him the tools", result = { bond = { 5, 8 }, intelligence = 1, log = "{rel} named every tool, and you remembered most of them." } },
			{ label = "Fix it yourself", result = { bond = { 4, 7 }, strength = 1, log = "You fixed the chain, and {rel} pretended he wasn't proud." } },
		} },
	{ id = "sc_parent_news", title = "Gate News at Dinner", text = "{rel} turns the Gate report up during dinner.", weight = 0, social = { kinds = { "mother", "father" }, minAge = 8 },
		choices = {
			{ label = "Ask what they remember", result = { bond = { 4, 7 }, codex = { "lx_history_first_year" }, log = "{rel} told you about the first year of Gates, quietly." } },
			{ label = "Switch to a comedy", result = { bond = { 5, 8 }, [MP] = 1, log = "You and {rel} laughed until dessert." } },
		} },
	{ id = "sc_sibling_secret", title = "A Sibling Secret", text = "{rel} wants help hiding a bad test score.", weight = 0, social = { kinds = { "sibling" }, relMinAge = 8, relMaxAge = 20 },
		choices = {
			{ label = "Help them study instead", result = { bond = { 6, 9 }, intelligence = 1, log = "You and {rel} studied all week, and the next test went fine." } },
			{ label = "Tell them to own up", result = { bond = { 1, 3 }, charisma = 1, [MP] = 1, log = "{rel} owned up, grumbling, and felt better after." } },
		} },
	{ id = "sc_sibling_arcade", title = "Arcade Showdown", text = "{rel} points at the racing game. 'Loser buys snacks.'", weight = 0, social = { kinds = { "sibling" }, relMinAge = 8 },
		choices = {
			{ label = "Race them", clash = { stat = "agility", foe = "{rel}", coins = 2, base = 3, coinPower = 2 },
				win = { bond = { 3, 5 }, agility = 1, log = "You won by a car length, and {rel} bought the snacks." },
				lose = { bond = { 5, 7 }, log = "{rel} won and ate the snacks very slowly, at you." } },
			{ label = "Play the co-op game", result = { bond = { 6, 9 }, log = "You and {rel} beat the co-op game together, shouting." } },
		} },
	{ id = "sc_grand_garden", title = "In the Garden", text = "{rel}'s garden is full of beans, peppers and opinions.", weight = 0, social = { kinds = { "grandparent" } },
		choices = {
			{ label = "Pull weeds together", result = { bond = { 6, 9 }, vitality = 1, log = "{rel} showed you which weeds you can eat." } },
			{ label = "Ask about the old house", result = { bond = { 5, 8 }, intelligence = 1, log = "{rel} drew you a map of a house that isn't there anymore." } },
		} },
	{ id = "sc_grand_recipe", title = "The Secret Recipe", text = "{rel} hands you a notebook of recipes, held together with tape.", weight = 0, social = { kinds = { "grandparent" }, minAge = 10 },
		choices = {
			{ label = "Cook one together", result = { bond = { 7, 10 }, setFlags = { "ac_cook_good" }, log = "You and {rel} made the soup from page one, and it tasted like home." } },
			{ label = "Copy it carefully", result = { bond = { 5, 8 }, intelligence = 1, log = "You copied every recipe, and {rel} added notes in the margins." } },
		} },
	{ id = "sc_friend_rooftop", title = "Rooftop Talk", text = "You and {rel} on a rooftop, watching the city lights.", weight = 0, social = { kinds = { "friend" }, minAge = 12 },
		choices = {
			{ label = "Talk about the future", result = { bond = { 6, 9 }, [MP] = 1, log = "{rel} wants to see the world. You want to come too." } },
			{ label = "Plan a trip together", result = { bond = { 5, 8 }, charisma = 1, log = "You and {rel} planned a trip down to the last snack." } },
		} },
	{ id = "sc_friend_quarrel", title = "A Small Quarrel", text = "{rel} is upset. You missed their big day.", weight = 0, social = { kinds = { "friend" }, maxBond = 70 },
		choices = {
			{ label = "Apologize properly", result = { bond = { 7, 10 }, charisma = 1, log = "You said sorry, and {rel} said it was okay, and meant it." } },
			{ label = "Make it up with a surprise", clash = { stat = "charisma", foe = "A hurt friend", coins = 2, base = 3, coinPower = 2 },
				win = { bond = { 8, 12 }, log = "Your surprise made {rel} laugh, and all was forgiven." },
				lose = { bond = { 2, 4 }, log = "The surprise fell flat, but {rel} saw you tried." } },
		} },
	{ id = "sc_friend_project", title = "A Shared Project", text = "{rel} has a big idea, and wants your help.", weight = 0, social = { kinds = { "friend" }, minAge = 10 },
		choices = {
			{ label = "Build a model Gate", result = { bond = { 5, 8 }, intelligence = 1, log = "You and {rel} built a glowing model Gate from a lamp and cardboard." } },
			{ label = "Start a band", result = { bond = { 5, 8 }, charisma = 1, setFlags = { "ac_guitar" }, log = "Your band with {rel} knows two songs, and plays them loudly." } },
		} },
	{ id = "sc_mentor_lesson", title = "A Hard Lesson", text = "{rel} sets you a task you can't do yet.", weight = 0, social = { kinds = { "mentor" } },
		choices = {
			{ label = "Ask the hard question", result = { bond = { 4, 7 }, intelligence = 2, log = "{rel} smiled. 'Good. Now you're learning.'" } },
			{ label = "Practice until dark", result = { bond = { 5, 8 }, strength = 1, agility = 1, log = "You practiced until dark, and {rel} stayed the whole time." } },
		} },
	{ id = "sc_rival_rematch", title = "Rematch", text = "{rel} is waiting at the track. Again.", weight = 0, social = { kinds = { "rival" } },
		choices = {
			{ label = "Race them", clash = { stat = "agility", foe = "{rel}", coins = 2, base = 4, coinPower = 2 },
				win = { bond = { 5, 8 }, agility = 1, log = "You won, and {rel} shook your hand for the first time." },
				lose = { bond = { 3, 5 }, agility = 1, log = "{rel} won, and said you're getting faster." } },
			{ label = "Call a truce", result = { bond = { 7, 10 }, [MP] = 1, log = "You and {rel} sat on the bleachers and talked instead." } },
		} },
	{ id = "sc_child_homework", title = "Homework Night", text = "{rel} is stuck on math, and close to tears.", weight = 0, social = { kinds = { "child" }, relMinAge = 6, relMaxAge = 17 },
		choices = {
			{ label = "Explain it slowly", result = { bond = { 6, 9 }, intelligence = 1, log = "It clicked for {rel}, and they did a little dance." } },
			{ label = "Turn it into a game", result = { bond = { 7, 10 }, charisma = 1, log = "Math with snacks as points. {rel} won, and learned it." } },
		} },
	{ id = "sc_child_park", title = "Park Afternoon", text = "{rel} drags you to the playground.", weight = 0, social = { kinds = { "child" }, relMaxAge = 11 },
		choices = {
			{ label = "Push the swings", result = { bond = { 6, 9 }, [MP] = 1, log = "Higher, said {rel}, a hundred times." } },
			{ label = "Race to the slide", result = { bond = { 6, 9 }, agility = 1, log = "{rel} won. You made sure of it." } },
		} },
	{ id = "sc_neighbour_tea", title = "Tea on the Bench", text = "{rel} waves you over to the bench outside.", weight = 0, social = { kinds = { "acquaintance" } },
		choices = {
			{ label = "Swap stories", result = { bond = { 5, 8 }, log = "You and {rel} swapped stories until the tea went cold." } },
			{ label = "Share your snacks", result = { bond = { 6, 9 }, charisma = 1, log = "{rel} loved your snacks, and brought some next time." } },
		} },
}
