--[[
	DAYS: A WHOLE LIFE (BitLeveling, ORIGINAL GAME CONTENT). What happens between the Gates: work,
	money, a first flat, the family that needs you and the family you make, a Hunter's life at
	every rank (an E-rank's long days, a C-rank's first offers, an A-rank's fame, an S-rank's
	weight), a civilian's life beside it, and growing old in a city that still has sirens.

	Built with Events/Npc_Kit.luau (Kit.world). {mother} {father} {sibling} {child} {spouse}
	{grandparent} are the life's own (each card asks for the person it names). Danger only for
	adults; every name here is the game's own.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	-- ── adult life, anyone ─────────────────────────────────────────────────
	{
		id = "dl_first_flat", title = "Your Own Place", weight = 4, once = true, tags = { "life" }, era = "any",
		when = { minAge = 19, maxAge = 30 },
		text = {
			"You've found a tiny flat: one room, a window that sticks, and a view of a wall. It's yours.",
			"A studio above a noodle shop comes up for rent. The stairs smell of broth all day. The rent is almost fair.",
		},
		choices = {
			{ label = "Take it", requires = { min = { money = 2 } }, result = { money = -2, sanity = 4, setFlags = { "dl_own_flat" }, log = "The first night you ate dinner on the floor because you had no table. It was the best dinner of the year." } },
			{ label = "Stay at home and save", result = { money = 2, sanity = 1, log = "Home cooking and no rent. You put the money away and told yourself: next year." } },
		},
	},
	{
		id = "dl_flat_neighbours", title = "The Neighbours", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 20, flags = { "dl_own_flat" } },
		text = "The man upstairs plays the trumpet at eleven at night. Badly. Every night.",
		choices = {
			{ label = "Knock and ask nicely", clash = chk("charisma", 2, 4, 2, "a man with a dream"),
				win = { charisma = 1, sanity = 3, log = "His name was Mr. Gil. He moved practice to seven o'clock, and gave you a ticket to his first concert." },
				lose = { sanity = -1, log = "He apologised and played a little quieter. A very little." } },
			{ label = "Buy earplugs", requires = { min = { money = 1 } }, result = { money = -1, sanity = 2, log = "Problem solved. Sort of. You could still feel the high notes." } },
			{ label = "Learn to like it", result = { willpower = 2, log = "By spring you could hum along. He was getting better, too." } },
		},
	},
	{
		id = "dl_car_trouble", title = "Your First Ride", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 20, maxAge = 45 },
		text = "A colleague is selling an old scooter. It's dented and it rattles, but it starts first time, mostly.",
		choices = {
			{ label = "Buy it", requires = { min = { money = 2 } }, result = { money = -2, agility = 1, sanity = 2, setFlags = { "dl_has_ride" }, log = "You named it Biscuit. Biscuit got you everywhere, slowly, loudly, always." } },
			{ label = "Take the bus", result = { money = 1, intelligence = 1, log = "You read a book a week on the bus. Not a bad deal." } },
		},
	},
	{
		id = "dl_ride_breakdown", title = "Biscuit Breaks Down", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 21, flags = { "dl_has_ride" } },
		text = "Your scooter coughs, shudders and stops in the middle of a busy road. Horns everywhere.",
		choices = {
			{ label = "Fix it yourself", clash = chk("intelligence", 2, 4, 2, "an engine older than you"),
				win = { intelligence = 2, log = "A bent wire. You fixed it with a hair tie. It ran better than ever." },
				lose = { money = -1, log = "You pushed it two kilometres to a garage. The mechanic laughed, kindly." } },
			{ label = "Call a tow truck", requires = { min = { money = 1 } }, result = { money = -1, sanity = 1, log = "The tow driver had a dog in the cab. The dog liked you. Small mercies." } },
		},
	},
	{
		id = "dl_wedding_invite", title = "A Wedding", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 22, maxAge = 50 },
		text = {
			"An old school friend is getting married and wants you to give a speech. You have a week.",
			"A wedding invitation comes in a gold envelope. Your cousin wants you at the head table, and in the photos, and on the dance floor.",
		},
		choices = {
			{ label = "Give a great speech", clash = chk("charisma", 2, 5, 2, "two hundred guests"),
				win = { charisma = 2, sanity = 2, log = "Half the room laughed, the other half cried. Your friend hugged you so hard your tie came off." },
				lose = { sanity = 1, log = "You forgot the middle bit. Everyone clapped anyway. Weddings are kind like that." } },
			{ label = "Dance all night", result = { agility = 1, sanity = 3, log = "Your feet hurt for two days. Worth every step." } },
			{ label = "Send a gift", requires = { min = { money = 1 } }, result = { money = -1, log = "A rice cooker, the good kind. They sent a thank-you card with a photo." } },
		},
	},
	{
		id = "dl_child_first_steps", title = "{child}'s First Steps", weight = 4, once = true, tags = { "family", "people" }, era = "any",
		when = { hasRelation = "child", minAge = 20 },
		text = "{child} lets go of the sofa, wobbles, and takes three whole steps toward you before sitting down hard and laughing.",
		choices = {
			{ label = "Film it", result = { relationBond = { kind = "child", amount = 6 }, sanity = 4, log = "You watched the video a hundred times. You sent it to everyone you've ever met." } },
			{ label = "Just watch", result = { relationBond = { kind = "child", amount = 8 }, sanity = 5, log = "No phone. Just you and {child} and three wobbly steps. You'll remember it better than any video." } },
		},
	},
	{
		id = "dl_child_rank_day", title = "{child}'s Rank Day", weight = 4, once = true, tags = { "family", "people" },
		when = { hasRelation = "child", minAge = 30, minYear = 3 },
		text = "{child} is twelve and it's their Rank Day. You wait outside the exam centre with all the other parents, holding a bag of their favourite snacks.",
		choices = {
			{ label = "Tell them any rank is fine", result = { relationBond = { kind = "child", amount = 10 }, sanity = 3, log = "They came out and ran straight into your arms. Whatever the card said, you were proud. You told them so." } },
			{ label = "Hope for a high rank", result = { relationBond = { kind = "child", amount = 2 }, willpower = 1, log = "You saw their face fall when they saw yours. You'll do better next time. There's no next Rank Day." } },
		},
	},
	{
		id = "dl_sibling_loan", title = "{sibling} Needs a Loan", weight = 3, once = true, tags = { "family", "people" }, era = "any",
		when = { hasRelation = "sibling", minAge = 22 },
		text = "{sibling} calls, embarrassed. Their café is a month from closing. They need money, and they hate asking.",
		choices = {
			{ label = "Lend it", requires = { min = { money = 3 } }, result = { money = -3, relationBond = { kind = "sibling", amount = 12 }, log = "The café made it. There's a drink on the menu named after you now." } },
			{ label = "Help them plan instead", clash = chk("intelligence", 2, 5, 2, "a café's sums"),
				win = { relationBond = { kind = "sibling", amount = 8 }, intelligence = 1, log = "You found the money in their own costs. They're still open, and still smug about it." },
				lose = { relationBond = { kind = "sibling", amount = 2 }, log = "It closed. But you were there, with a calculator and a lot of coffee." } },
			{ label = "Say no", result = { relationBond = { kind = "sibling", amount = -10 }, log = "'Fine,' they said. It wasn't." } },
		},
	},
	{
		id = "dl_parent_hospital", title = "{father} in Hospital", weight = 3, once = true, tags = { "family", "people" }, era = "any",
		when = { hasRelation = "father", minAge = 25 },
		text = "{father} is in hospital for a small operation. They say it's nothing. They've said that about everything their whole life.",
		choices = {
			{ label = "Stay by the bed", result = { relationBond = { kind = "father", amount = 10 }, sanity = 1, log = "You played cards all night. They cheated. You let them." } },
			{ label = "Visit after work", result = { relationBond = { kind = "father", amount = 5 }, log = "Every evening, an hour. They pretended not to look at the clock waiting for you." } },
		},
	},
	-- ── a Hunter's life, rank by rank ──────────────────────────────────────
	{
		id = "dl_e_long_day", title = "An E-Rank's Long Day", weight = 4, once = true, tags = { "hunter", "work" },
		when = { form = "hunter_e", minAge = 16 },
		text = {
			"Three Gates today, all E-rank, all mud. Your boots will never be clean again.",
			"An E-rank's work: a cleanup crew, a crystal count, a long wait outside a Gate for someone else's raid to finish.",
		},
		choices = {
			{ label = "Take every job going", result = { money = { 1, 2 }, vitality = -2, willpower = 1, log = { "You came home too tired to eat. The money was good, though.", "Your feet hurt. Your bank account didn't." } } },
			{ label = "Train between jobs", result = { strength = 1, agility = 1, log = "Push-ups in a car park. The other Hunters laughed. Then they joined in." } },
		},
	},
	{
		id = "dl_d_mentor_kid", title = "The Kid Who Follows You", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = { "hunter_d", "hunter_c" }, minAge = 18 },
		text = "A new E-rank, all elbows and nerves, keeps turning up at your Gates. His name is Seo-jun and he wants you to teach him everything.",
		choices = {
			{ label = "Teach him", result = { charisma = 2, willpower = 1, setFlags = { "dl_mentored_seojun" }, log = "You taught him how to stand, how to wait, how to run. He learned all three." } },
			{ label = "Send him to a guild", result = { intelligence = 1, log = "A guild would teach him properly. He waved every time he saw you, for years." } },
		},
	},
	{
		id = "dl_c_guild_offer", title = "An Offer on Paper", weight = 4, once = true, tags = { "hunter", "work" },
		when = { form = { "hunter_c", "hunter_b" }, minAge = 18 },
		text = "A mid-sized guild sends a contract: a salary, a flat, a team. Page six says you can't raid with anyone else for three years.",
		choices = {
			{ label = "Sign it", result = { money = { 3, 6 }, sanity = -1, setFlags = { "dl_guild_contract" }, log = "Steady money, steady work, the same five faces every day. Mostly good faces." } },
			{ label = "Ask for better terms", clash = chk("charisma", 2, 6, 3, "a guild's lawyer"),
				win = { money = { 4, 7 }, charisma = 1, log = "Two years, not three, and a bigger flat. They respected you more for asking." },
				lose = { log = "They took the offer back, politely. Another one will come." } },
			{ label = "Stay free", result = { willpower = 2, log = "You like choosing your own Gates. The money can wait." } },
		},
	},
	{
		id = "dl_b_fans", title = "Someone Knows Your Name", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = { "hunter_b", "hunter_a" }, minAge = 18 },
		text = "In the supermarket, a girl of about ten tugs her dad's sleeve and points at you. 'That's a real B-rank! I saw them on the news!'",
		choices = {
			{ label = "Sign her receipt", result = { charisma = 2, sanity = 2, log = "She held it like it was made of gold. Her dad mouthed 'thank you' over her head." } },
			{ label = "Smile and keep shopping", result = { sanity = 1, log = "You smiled. She waved all the way to the till." } },
		},
	},
	{
		id = "dl_a_interview", title = "The TV Interview", weight = 3, once = true, tags = { "hunter", "people" },
		when = { form = { "hunter_a", "hunter_s" }, minAge = 18 },
		text = "A morning TV show wants you on the sofa. Bright lights, a host with very white teeth, and questions you didn't agree to.",
		choices = {
			{ label = "Be honest", clash = chk("charisma", 2, 6, 3, "a live studio"),
				win = { charisma = 3, sanity = 1, log = "You talked about the fear, the friends, the jobs nobody films. The clip went everywhere." },
				lose = { charisma = 1, sanity = -2, log = "You froze on the second question. The host filled the silence. You watched it back once and never again." } },
			{ label = "Make them laugh", result = { charisma = 2, log = "You told the story about the slime and the boots. The host cried laughing." } },
			{ label = "Turn it down", result = { sanity = 2, log = "Some Hunters like cameras. You like quiet mornings." } },
		},
	},
	{
		id = "dl_s_weight", title = "What an S-Rank Carries", weight = 3, once = true, tags = { "hunter", "self" },
		when = { form = "hunter_s", minAge = 18 },
		text = "You can't buy coffee without a crowd any more. People stop talking when you walk into a room. Tonight you sit on the roof and look at the city, and it looks back.",
		choices = {
			{ label = "Call an old friend", result = { sanity = 5, charisma = 1, log = "They didn't care what rank you were. They talked about their cat for an hour. Perfect." } },
			{ label = "Go and help somewhere small", result = { willpower = 2, sanity = 3, log = "You spent the night carrying sandbags at a flood shelter. Nobody asked for a photo." } },
			{ label = "Train until dawn", result = { strength = 2, sanity = -2, log = "Stronger. Lonelier. The sun came up anyway." } },
		},
	},
	{
		id = "dl_hunter_injury_rest", title = "Doctor's Orders", weight = 3, once = true, tags = { "hunter", "self" },
		when = { form = HUNTERS, minAge = 18 },
		text = "The Association doctor taps your scan. 'Two weeks off. Not one Gate. I mean it.' Your phone is already buzzing with raid offers.",
		choices = {
			{ label = "Rest properly", result = { vitality = 6, sanity = 3, log = "You slept, you ate, you watched terrible films. You came back stronger." } },
			{ label = "Sneak one small Gate", clash = K.monster(1, 0.8, "an E-rank, on a bad shoulder", "agility"),
				win = { money = { 1, 2 }, sanity = -1, log = "You got away with it. The doctor knew. The doctor always knows." },
				lose = { vitality = K.hurt(1, 0.7), log = "The shoulder went. Two weeks became six. The doctor said nothing, loudly." } },
		},
	},
	{
		id = "dl_civilian_crew", title = "The Cleanup Crew", weight = 3, once = true, tags = { "work" },
		when = { form = "human", minAge = 18, maxAge = 55, minYear = 2 },
		text = "The city is hiring civilians for Gate cleanup: hard hats, buckets, and a lot of very strange goo. The pay is better than the café.",
		choices = {
			{ label = "Sign up", result = { money = { 2, 3 }, strength = 1, setFlags = { "dl_cleanup_crew" }, log = "You've seen things nobody puts on the news. Mostly goo. You've got good stories now." } },
			{ label = "Stay at the café", result = { charisma = 1, sanity = 1, log = "Coffee is safer than goo. Your regulars are glad you stayed." } },
		},
	},
	{
		id = "dl_civilian_shelter_hero", title = "The Shelter Warden", weight = 3, once = true, tags = { "people" },
		when = { form = "human", minAge = 25, minYear = 3 },
		text = "Your building needs a shelter warden: someone who keeps the keys, the torches and the list of who lives where. Nobody else has put their hand up.",
		choices = {
			{ label = "Put your hand up", result = { charisma = 2, willpower = 2, setFlags = { "dl_warden" }, log = "You know every name in the building now. And every cat." } },
			{ label = "Leave it to someone else", result = { log = "Mrs. Ha from the third floor did it in the end. She was very good at it." } },
		},
	},
	-- ── growing old ────────────────────────────────────────────────────────
	{
		id = "dl_old_grandchild", title = "A Grandchild's Questions", weight = 4, once = true, tags = { "family", "people" },
		when = { minAge = 58, hasRelation = "child" },
		text = "{child}'s little one climbs onto your lap with a picture book about Hunters. 'Were you there when the first Gates came?'",
		choices = {
			{ label = "Tell the true story", result = { sanity = 4, charisma = 1, log = "The sirens, the queues, the first awakened kids on the news. They listened with their mouth open." } },
			{ label = "Make it an adventure", result = { sanity = 3, log = "In your version there was a dragon, and you were very brave. Nobody checked." } },
		},
	},
	{
		id = "dl_old_reunion", title = "The Class Reunion", weight = 3, once = true, tags = { "people" }, era = "any",
		when = { minAge = 55, maxAge = 80 },
		text = "Your old class is meeting again, fifty years on. Half of them you'd never know in the street. The other half haven't changed at all.",
		choices = {
			{ label = "Go and dance", result = { sanity = 4, agility = 1, log = "The same songs, slower knees. You danced until they turned the lights on." } },
			{ label = "Find your old best friend", result = { sanity = 5, log = "You talked as if it had been a week. It had been forty years." } },
		},
	},
	{
		id = "dl_old_garden", title = "The Rooftop Garden", weight = 3, once = true, tags = { "life" }, era = "any",
		when = { minAge = 60 },
		text = "The building's flat roof is empty and sunny. You have seeds, some old pots and a lot of time.",
		choices = {
			{ label = "Grow vegetables", result = { vitality = 2, sanity = 3, log = "Peppers, lettuce, one enormous pumpkin. You gave most of it away to the neighbours." } },
			{ label = "Grow flowers", result = { sanity = 5, log = "By summer the roof was a riot of colour. People came up just to sit." } },
		},
	},
	{
		id = "dl_old_hunter_retire", title = "Hanging Up the Gear", weight = 4, once = true, tags = { "hunter", "self" },
		when = { form = HUNTERS, minAge = 55 },
		text = "Your knees ache before every Gate now. The young ones are faster. Your old weapon sits by the door like a dog waiting for a walk.",
		choices = {
			{ label = "Retire and teach", result = { charisma = 2, sanity = 4, setFlags = { "dl_retired_teacher" }, log = "You teach at the Association's academy now. The kids think you're ancient. You are. They listen anyway." } },
			{ label = "One more year", result = { willpower = 2, vitality = -2, log = "One more year. Then another. Your knees file a complaint every morning." } },
		},
	},
})
