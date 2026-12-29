--[[
	EVERYDAY LIFE (BitLeveling, ORIGINAL GAME CONTENT): hobbies, the city by district, health and
	fitness, family and pets, home, and the later years. Cards in Events/Act_Life.luau and
	Events/Act_Family.luau. Money in million won. [MP] is the Mana stat.

	CHAINS: cooking for the neighbours, then a food stall; a webcomic, then a printed book;
	guitar, busking, then a gig; streaming, a milestone, then sponsors; a 5K, a half, then a
	marathon; a pet, its tricks, then a pet show; memoirs, then a book signing; a quiet shop,
	then its regulars. Family activities (family = true) spend the year's time for people.
	A pet lives with you for years; Events/Act_Family.luau says goodbye, gently, when it's old.
]]
local MP = "willpower" -- the Mana stat (MP)
local SEOUL = { "seoul_gangnam", "seoul_mapo", "seoul_guro" }
local PARENTS = { "mother", "father" }
local FAMILY = { "mother", "father", "sibling", "grandparent", "child" }

local list = {}
local function add(a)
	table.insert(list, a)
end

-- ── hobbies ──
add({ id = "ac_cook", category = "hobby", icon = "act.pan", name = "Cook something new", desc = "A recipe, a pan, and hope.", minAge = 12, cooldown = 1, result = { trigger = "acx_cook", log = "You tried a new recipe." } })
add({ id = "ac_cook_share", category = "hobby", icon = "act.pan", name = "Cook for the neighbors", desc = "Share a big pot with the whole floor.", minAge = 16, cooldown = 1, when = { flags = { "ac_cook_good" } },
	result = { charisma = { 1, 2 }, setFlags = { "ac_cook_fans" }, log = { "Your whole floor came back for seconds.", "The neighbor who never smiles asked for your recipe." } } })
add({ id = "ac_food_stall", category = "work", icon = "act.stall", name = "Open a food stall", desc = "Your cooking, your stall, your name.", minAge = 20, cost = 5, cooldown = 1, when = { flags = { "ac_cook_fans" }, notFlags = { "ac_stall" } }, result = { trigger = "acx_stall", log = "You opened a food stall." } })
add({ id = "ac_stall_run", category = "work", icon = "act.stall", name = "Run your food stall", desc = "Long days and loyal customers.", minAge = 20, cooldown = 1, when = { flags = { "ac_stall" } },
	result = { money = { 2, 6 }, charisma = { 0, 1 }, vitality = { -1, 0 }, log = { "A raid team ate at your stall at three in the morning.", "Your line stretched round the corner." } } })
add({ id = "ac_draw", category = "hobby", icon = "act.brush", name = "Draw in your sketchbook", desc = "Doodles, faces, and monsters from the news.", minAge = 12, cooldown = 1,
	result = { intelligence = { 1, 2 }, [MP] = { 0, 1 }, log = { "You filled a page with goblins, and one looked like your teacher.", "You drew the view from your window, and it was good." } } })
add({ id = "ac_comic", category = "hobby", icon = "act.comic", name = "Post a webcomic", desc = "Draw a chapter, post it, read the comments.", minAge = 14, cooldown = 1, result = { trigger = "acx_comic", log = "You posted a new chapter." } })
add({ id = "ac_comic_book", category = "hobby", icon = "act.comic", name = "Print your comic", desc = "Your readers want a real book.", minAge = 16, cost = 2, cooldown = 1, when = { flags = { "ac_comic_fans" }, notFlags = { "ac_comic_book" } }, result = { trigger = "acx_comic_book", log = "You planned a printed book." } })
add({ id = "ac_games", category = "hobby", icon = "act.gamepad", name = "Play video games", desc = "One more level. Then bed.", minAge = 10, cooldown = 1,
	result = { intelligence = { 0, 1 }, agility = { 0, 1 }, [MP] = { 0, 1 }, log = { "You beat the final boss at two in the morning.", "You built a whole city in a game, then flooded it." } } })
add({ id = "ac_game_tourney", category = "hobby", icon = "act.gamepad", name = "Gaming tournament", desc = "Online brackets against the whole city.", minAge = 13, maxAge = 50, cooldown = 2, result = { trigger = "acx_gametourney", log = "You entered a gaming tournament." } })
add({ id = "ac_garden", category = "hobby", icon = "act.leaf", name = "Tend a rooftop garden", desc = "Tomatoes, peppers and patient mornings.", minAge = 14, cooldown = 1,
	result = { vitality = { 1, 2 }, [MP] = { 1, 2 }, setFlags = { "ac_garden" }, log = { "Your first tomato was tiny and perfect.", "The peppers came up hotter than expected." } } })
add({ id = "ac_garden_market", category = "work", icon = "act.basket", name = "Sell at the farmers' market", desc = "Your vegetables on a folding table.", minAge = 16, cooldown = 1, when = { flags = { "ac_garden" } },
	result = { money = { 1, 3 }, charisma = { 0, 1 }, log = "You sold out of peppers and gave away the ugly ones." } })
add({ id = "ac_guitar", category = "hobby", icon = "act.guitar", name = "Practice guitar", desc = "Sore fingers, then a real song.", minAge = 12, cooldown = 1,
	result = { charisma = { 1, 2 }, [MP] = { 0, 1 }, setFlags = { "ac_guitar" }, log = { "You played a whole song without stopping.", "Your neighbor knocked on the wall, in time with the beat." } } })
add({ id = "ac_busk", category = "hobby", icon = "act.music", name = "Busk on the street", desc = "Open the case and play for strangers.", minAge = 16, cooldown = 1, when = { flags = { "ac_guitar" } }, result = { trigger = "acx_busk", log = "You took your guitar to the street." } })
add({ id = "ac_gig", category = "hobby", icon = "act.stage", name = "Play a small gig", desc = "A real stage in a tiny venue.", minAge = 17, cooldown = 1, when = { flags = { "ac_busk_fans" } }, result = { trigger = "acx_gig", log = "You played a small gig." } })
add({ id = "ac_stream", category = "hobby", icon = "act.camera", name = "Go live online", desc = "Chat, play, and hope people show up.", minAge = 14, cooldown = 1, result = { trigger = "acx_stream", log = "You went live." } })
add({ id = "ac_stream_big", category = "hobby", icon = "act.star", name = "Milestone stream", desc = "A twelve-hour stream for your followers.", minAge = 16, cooldown = 1, when = { flags = { "ac_stream_grow" }, notFlags = { "ac_stream_big" } }, result = { trigger = "acx_stream_big", log = "You planned a milestone stream." } })
add({ id = "ac_stream_sponsor", category = "work", icon = "act.camera", name = "Sponsored stream", desc = "A brand pays you to stream.", minAge = 16, cooldown = 1, when = { flags = { "ac_stream_big" } },
	result = { money = { 2, 6 }, charisma = { 0, 1 }, log = "You said the sponsor's name forty times, and they paid." } })
add({ id = "ac_photo", category = "hobby", icon = "act.photo", name = "Photograph the city", desc = "Neon, old alleys and far-off Gates.", minAge = 12, cooldown = 1,
	result = { intelligence = { 0, 1 }, charisma = { 0, 1 }, luck = { 0, 1 }, log = { "You caught a Gate's blue glow behind a church spire.", "A stranger asked to buy your photo of the night market." } } })
add({ id = "ac_read", category = "hobby", icon = "act.book", name = "Read a novel", desc = "A long story and a quiet corner.", minAge = 10, cooldown = 1,
	result = { intelligence = { 1, 2 }, [MP] = { 0, 1 }, log = { "You stayed up to finish the last chapter.", "The book made you cry on the bus." } } })
add({ id = "ac_fish", category = "hobby", icon = "act.fish", name = "Go fishing", desc = "A rod, a river and no hurry.", minAge = 10, cooldown = 1,
	result = { [MP] = { 1, 2 }, luck = { 0, 1 }, log = { "You caught nothing and had a wonderful day.", "You caught one fish and let it go." } } })
add({ id = "ac_baduk", category = "hobby", icon = "act.stones", name = "Play baduk in the park", desc = "Old players, stone boards, sharp moves.", minAge = 10, cooldown = 1, result = { trigger = "acx_baduk", log = "You went to play baduk in the park." } })
add({ id = "ac_knit", category = "hobby", icon = "act.yarn", name = "Learn to knit", desc = "Scarves for everyone you know.", minAge = 12, cooldown = 2,
	result = { [MP] = { 1, 2 }, charisma = { 0, 1 }, log = "Your first scarf was lumpy, and your grandmother wore it anyway." } })
add({ id = "ac_model_kit", category = "hobby", icon = "act.model", name = "Build a Gate model", desc = "A tiny raid scene in glue and paint.", minAge = 12, cost = 1, cooldown = 2,
	result = { intelligence = { 1, 2 }, agility = { 0, 1 }, log = "Your little raid diorama won a spot in the shop window." } })

-- ── the city, by district ──
local DISTRICTS = {
	{ "seoul_gangnam", "act.mall", "Mall day at COEX", "The aquarium, the library, the crowds.", "You saw a shark, a giant bookshelf and a famous Hunter's ad." },
	{ "seoul_mapo", "act.music", "Hongdae street music", "Buskers on every corner, every night.", "You danced with strangers to a band you'd never heard of." },
	{ "seoul_guro", "act.lantern", "Guro night market", "Skewers and chatter under strip lights.", "You ate four skewers and made friends with the cook." },
	{ "incheon", "act.lantern", "Chinatown food walk", "Dumplings and red lanterns by the port.", "You ate black-bean noodles under a red gate." },
	{ "busan", "act.wave", "Haeundae beach day", "Sand, waves and a long boardwalk.", "You swam until the lifeguard waved you in." },
	{ "gwangju", "act.mountain", "Hike Mudeungsan", "Rocky peaks above the city.", "You reached the rocks at the top as the sun came out." },
	{ "daegu", "act.basket", "Daegu herb market", "Old stalls and strange-smelling roots.", "A stall owner made you a tea that tasted like a forest." },
	{ "jeju", "act.orange", "Jeju tangerine farm", "Pick tangerines in volcanic fields.", "You picked a whole crate and ate half of it." },
	{ "tokyo", "act.crossing", "Shibuya crossing", "A thousand people cross at once.", "You crossed with a thousand people and lost your umbrella." },
	{ "us_west", "act.ferris", "Santa Monica pier", "Fairground lights over the ocean.", "You rode the big wheel at sunset." },
	{ "new_york", "act.tree", "Central Park walk", "Trees, joggers and a skyline.", "You walked until the skyline turned gold." },
	{ "beijing", "act.bike", "Hutong bike ride", "Narrow lanes and old courtyards.", "You got lost in the lanes and found the best dumplings." },
	{ "mumbai", "act.wave", "Juhu beach snacks", "Street food by the sea at sunset.", "You ate spicy snacks and watched the sun drop into the sea." },
	-- the birth cities the creator's WHERE step added (Countries.luau): one outing each
	{ "osaka", "act.stall", "Dotonbori food night", "Neon signs and hot snacks by the canal.", "You burned your tongue on takoyaki and ordered more." },
	{ "sapporo", "act.mountain", "Snow festival", "Giant snow castles, lit up at night.", "You built a tiny snowman next to a giant snow castle." },
	{ "fukuoka", "act.stall", "River food stalls", "Tiny stalls with a bench and a lamp.", "You squeezed onto a bench and ate ramen with strangers." },
	{ "shanghai", "act.camera", "The Bund at night", "Old buildings and glowing towers over the river.", "You took a photo of the towers lighting up across the water." },
	{ "guangzhou", "act.coffee", "Morning dim sum", "Tea and little steamed baskets.", "You lost count of the baskets, and the tea kept coming." },
	{ "chengdu", "act.paw", "Panda park visit", "Pandas eating bamboo and rolling around.", "A panda rolled over, and the whole crowd cheered." },
	{ "chicago", "act.bike", "Lakefront bike ride", "Wind off the lake and a long shore path.", "You raced the wind along the lake and lost." },
	{ "houston", "act.map", "Space center trip", "Real rockets you can stand right under.", "You stood under a rocket and felt very small." },
	{ "delhi", "act.stall", "Old market walk", "Spice stalls, bells and busy lanes.", "You bought a bag of spices you can't pronounce." },
	{ "bengaluru", "act.leaf", "Garden city picnic", "Big old trees and a glass house of flowers.", "You napped under a tree older than the city." },
	{ "london", "act.map", "Ride the top deck", "A red bus, the front seat, the whole city.", "You saw every landmark from the top deck of a bus." },
	{ "manchester", "act.music", "Live music night", "A small club, a loud band.", "Your ears were still ringing on the bus home." },
	{ "edinburgh", "act.mountain", "Climb Arthur's Seat", "An old volcano right in the middle of town.", "You reached the top in the wind and saw the whole city." },
	{ "paris", "act.camera", "Riverside walk", "Bridges, book stalls and the big tower.", "You took the same photo of the tower nine times." },
	{ "marseille", "act.wave", "Old Port boat trip", "Fishing boats and white cliffs.", "You rode a little boat out to the cliffs and back." },
	{ "lyon", "act.coffee", "Food hall lunch", "Cheese, bread and sweet pink pastries.", "You ate a pink praline tart and wanted another." },
	{ "berlin", "act.bike", "Wall art bike ride", "Bright paintings along an old wall.", "You rode past a kilometre of paintings and picked a favourite." },
	{ "munich", "act.leaf", "English Garden day", "A huge park with a river you can surf.", "You watched surfers ride a wave in the middle of a park." },
	{ "hamburg", "act.wave", "Harbour ferry", "Ships, cranes and the river's wind.", "You rode the ferry and counted the giant ships." },
	{ "moscow", "act.camera", "Metro station tour", "Stations like palaces, underground.", "You rode the metro just to see the next station." },
	{ "st_petersburg", "act.map", "White nights walk", "The sun barely sets in summer.", "You walked by the canals at midnight, and it was still light." },
	{ "vladivostok", "act.wave", "Bay bridge lookout", "Sea, ships and a giant bridge.", "You watched the ships pass under the bridge at sunset." },
	{ "sao_paulo", "act.stall", "Market hall snacks", "Fruit towers and giant sandwiches.", "You tried a fruit you'd never seen and loved it." },
	{ "rio", "act.mountain", "Cable car up the mountain", "Up the rock, over the beaches.", "You rode the cable car up and saw the whole bay." },
	{ "toronto", "act.leaf", "Island ferry picnic", "A short ferry to beaches and parks.", "You had a picnic on the island with the city across the water." },
	{ "vancouver", "act.leaf", "Seawall walk", "Ocean on one side, forest on the other.", "You walked the seawall and spotted a seal." },
	{ "montreal", "act.coffee", "Bagel and market morning", "Warm bagels and a busy market.", "You ate a warm bagel straight from the oven." },
}
for _, d in DISTRICTS do
	add({ id = "ac_city_" .. d[1], category = "city", icon = d[2], name = d[3], desc = d[4], minAge = 10, cooldown = 1, when = { district = d[1] },
		result = { [MP] = { 1, 2 }, charisma = { 0, 1 }, codex = { "lx_life_neighbours" }, log = d[5] } })
end
add({ id = "ac_han_river", category = "city", icon = "act.river", name = "Han River picnic", desc = "Blankets, fried chicken and city lights.", minAge = 10, cooldown = 1, when = { district = SEOUL },
	result = { [MP] = { 1, 2 }, charisma = { 0, 1 }, log = "You watched the bridge lights come on from a picnic blanket." } })
add({ id = "ac_arcade", category = "city", icon = "act.arcade", name = "Go to the arcade", desc = "Racing games and dance machines.", minAge = 10, cost = 1, cooldown = 1,
	result = { agility = { 1, 2 }, log = { "You set a high score on the dance machine.", "You lost every race and laughed every time." } } })
add({ id = "ac_movies", category = "city", icon = "act.film", name = "Catch a movie", desc = "A Hunter blockbuster and extra popcorn.", minAge = 10, cost = 1, cooldown = 1,
	result = { [MP] = { 0, 1 }, intelligence = { 0, 1 }, log = { "The Hunters in the movie got everything wrong, and it was great.", "You cried at the ending and pretended you didn't." } } })
add({ id = "ac_karaoke", category = "city", icon = "act.mic", name = "Karaoke room night", desc = "Sing badly with friends. Loudly.", minAge = 12, cost = 1, cooldown = 1,
	result = { charisma = { 1, 2 }, log = "You sang the same song three times, and it got worse each time." } })
add({ id = "ac_theme_park", category = "city", icon = "act.ferris", name = "Theme park day", desc = "Rollercoasters and very long queues.", minAge = 10, cost = 2, cooldown = 2,
	result = { agility = { 0, 1 }, [MP] = { 0, 1 }, charisma = { 0, 1 }, log = "You screamed on every ride and wanted to go again." } })
add({ id = "ac_cafe_hop", category = "city", icon = "act.cup", name = "Café hopping", desc = "Three cafés, three desserts, one afternoon.", minAge = 14, cost = 1, cooldown = 1,
	result = { charisma = { 0, 1 }, [MP] = { 0, 1 }, log = "You rated every cake out of ten, very seriously." } })
add({ id = "ac_explore", category = "city", icon = "act.map", name = "Explore a new district", desc = "Take the subway somewhere new.", minAge = 12, cooldown = 1,
	result = { intelligence = { 0, 1 }, luck = { 0, 1 }, meet = { text = "someone you asked for directions" }, log = "You found a tiny bookshop at the end of a strange line." } })

-- ── health and fitness ──
add({ id = "ac_checkup", category = "health", icon = "act.stetho", name = "Yearly check-up", desc = "Blood pressure, height, and a sticker.", minAge = 10, cost = 1, cooldown = 1,
	result = { vitality = { 3, 6 }, cure = "fever", log = "The doctor said you're doing fine, and meant it." } })
add({ id = "ac_dentist", category = "health", icon = "act.tooth", name = "Visit the dentist", desc = "Open wide. It won't hurt. Much.", minAge = 10, cost = 1, cooldown = 2,
	result = { vitality = { 1, 2 }, charisma = { 0, 1 }, log = "No fillings, and a very clean smile." } })
add({ id = "ac_sleep", category = "health", icon = "act.moon", name = "Sleep in all weekend", desc = "Phone off, curtains shut.", minAge = 10, cooldown = 1,
	result = { vitality = { 2, 4 }, [MP] = { 0, 1 }, log = "You slept twelve hours and woke up a new person." } })
add({ id = "ac_eat_well", category = "health", icon = "act.apple", name = "Eat healthy for a month", desc = "Vegetables, water, fewer snacks.", minAge = 12, cooldown = 1,
	result = { vitality = { 2, 4 }, strength = { 0, 1 }, log = "A month of vegetables, and you felt lighter on your feet." } })
add({ id = "ac_physio", category = "health", icon = "act.heal", name = "See a physio", desc = "Stretches for an old injury.", minAge = 16, cost = 2, cooldown = 1,
	result = { vitality = { 6, 12 }, cure = "broken_arm", log = "The physio found the knot and got it out." } })
add({ id = "ac_morning_run", category = "health", icon = "act.run", name = "Morning runs", desc = "Laps of the park before the day starts.", minAge = 12, cooldown = 1,
	result = { agility = { 1, 2 }, vitality = { 1, 3 }, log = { "You ran every morning, even in the rain.", "You beat your best lap by a whole minute." } } })
add({ id = "ac_swim", category = "health", icon = "act.wave", name = "Swim laps", desc = "Chlorine and steady breathing.", minAge = 10, cooldown = 1,
	result = { vitality = { 2, 3 }, agility = { 0, 1 }, log = "You swam a kilometre without stopping." } })
add({ id = "ac_yoga", category = "health", icon = "act.lotus", name = "Stretch and breathe class", desc = "Slow moves and deep breaths.", minAge = 14, cost = 1, cooldown = 1,
	result = { [MP] = { 1, 2 }, agility = { 0, 1 }, log = "You touched your toes for the first time in years." } })
add({ id = "ac_hike", category = "health", icon = "act.mountain", name = "Hike a mountain trail", desc = "Up early, up high, home tired.", minAge = 10, cooldown = 1,
	result = { vitality = { 1, 3 }, strength = { 0, 1 }, [MP] = { 0, 1 }, log = "You ate lunch at the top and watched clouds below you." } })
add({ id = "ac_tai_chi", category = "health", icon = "act.lotus", name = "Tai chi in the park", desc = "Slow, steady moves with the morning group.", minAge = 45, cooldown = 1,
	result = { [MP] = { 1, 2 }, vitality = { 1, 2 }, log = "The morning group nodded, and you were one of them." } })
add({ id = "ac_seniors_walk", category = "health", icon = "act.walk", name = "Seniors' walking club", desc = "Brisk walks and very loud gossip.", minAge = 60, cooldown = 1,
	result = { vitality = { 2, 4 }, charisma = { 0, 1 }, log = "You walked five kilometres and heard every story in the district." } })
add({ id = "ac_5k", category = "health", icon = "act.medal", name = "Run a 5K race", desc = "Your first race with a number on.", minAge = 12, cooldown = 1, when = { notFlags = { "ac_5k" } }, result = { trigger = "acx_5k", log = "You entered a 5K." } })
add({ id = "ac_half", category = "health", icon = "act.medal", name = "Run a half marathon", desc = "Twenty-one kilometres. Pace yourself.", minAge = 15, cooldown = 1, when = { flags = { "ac_5k" }, notFlags = { "ac_half" } }, result = { trigger = "acx_half", log = "You entered a half marathon." } })
add({ id = "ac_marathon", category = "health", icon = "act.trophy", name = "Run a full marathon", desc = "Forty-two kilometres. The big one.", minAge = 18, cooldown = 1, when = { flags = { "ac_half" }, notFlags = { "ac_marathon" } }, result = { trigger = "acx_marathon", log = "You entered a marathon." } })

-- ── training, for anyone ──
add({ id = "ac_gym", category = "training", icon = "act.dumbbell", name = "Join a gym", desc = "Weights, mirrors and loud music.", minAge = 16, cost = 1, cooldown = 1, when = { form = "human" },
	result = { strength = { 1, 3 }, vitality = { 0, 1 }, log = "You lifted a little more every week." } })
add({ id = "ac_taekwondo", category = "training", icon = "act.fist", name = "Taekwondo lessons", desc = "Kicks, forms and a new belt.", minAge = 10, cost = 1, cooldown = 1,
	result = { strength = { 1, 2 }, agility = { 1, 2 }, log = { "You earned your next belt, and your instructor almost smiled.", "You broke a board with a kick and couldn't stop grinning." } } })
add({ id = "ac_climb", category = "training", icon = "act.rope", name = "Climbing gym", desc = "Plastic holds and chalky hands.", minAge = 12, cost = 1, cooldown = 1,
	result = { strength = { 1, 2 }, agility = { 0, 1 }, log = "You topped the purple route on your tenth try." } })
add({ id = "ac_self_defense", category = "training", icon = "act.shield", name = "Self-defense class", desc = "Break holds, run fast, shout loud.", minAge = 14, cost = 1, cooldown = 2, when = { form = "human" },
	result = { agility = { 1, 2 }, strength = { 0, 1 }, log = "You learned three ways out of a grab and practiced all of them." } })
add({ id = "ac_coach", category = "training", icon = "act.whistle", name = "Coach a youth team", desc = "Kids, cones and endless whistles.", minAge = 28, cooldown = 1,
	result = { charisma = { 1, 2 }, [MP] = { 0, 1 }, log = { "Your team lost every game, and had the best season ever.", "A shy kid scored, and the whole team piled on." } } })
add({ id = "ac_coach_club", category = "training", icon = "act.trophy", name = "Coach your old club", desc = "Your school club wants its champion back.", minAge = 24, cooldown = 1, when = { flags = { "ac_trophy" } },
	result = { charisma = { 1, 2 }, strength = { 0, 1 }, log = "Your old club's trophy case had your name in it, and the kids noticed." } })

-- ── family (the year's time for people) ──
add({ id = "ac_fam_dinner", category = "family", icon = "act.table", name = "Family dinner night", desc = "Everyone home, everyone talking at once.", minAge = 12, family = true, cooldown = 1, when = { hasRelation = FAMILY },
	result = { relationBond = { kind = "family", amount = 4 }, [MP] = { 0, 1 }, log = { "Everyone talked at once, and nobody minded.", "Someone burned the rice, and it became a family joke." } } })
add({ id = "ac_fam_shop", category = "family", icon = "act.shop", name = "Help at the family shop", desc = "Your parents' restaurant needs hands.", minAge = 12, maxAge = 30, family = true, cooldown = 1, when = { flags = { "origin_shop" }, hasRelation = PARENTS }, result = { trigger = "acx_famshop", log = "You helped at the family restaurant." } })
add({ id = "ac_fam_trip", category = "family", icon = "act.car", name = "Plan a family trip", desc = "Pack the car. Someone forgot the snacks.", minAge = 12, family = true, cost = 2, cooldown = 3, when = { hasRelation = PARENTS }, result = { trigger = "acx_famtrip", log = "Your family went on a road trip." } })
add({ id = "ac_fam_games", category = "family", icon = "act.meeple", name = "Sibling game night", desc = "Board games, rivalry and loud accusations.", minAge = 12, family = true, cooldown = 1, when = { hasRelation = "sibling" }, result = { trigger = "acx_sibgames", log = "You set up a game night." } })
add({ id = "ac_fam_grand", category = "family", icon = "act.elder", name = "Visit your grandparent", desc = "Tea, old stories and too much food.", minAge = 12, family = true, cooldown = 1, when = { hasRelation = "grandparent" }, result = { trigger = "acx_grandvisit", log = "You visited your grandparent." } })
add({ id = "ac_fam_call", category = "family", icon = "act.phone", name = "Call home", desc = "Your parents want to hear your voice.", minAge = 18, family = true, cooldown = 1, when = { hasRelation = PARENTS },
	result = { relationBond = { kind = "family", amount = 3 }, log = { "Your mother asked if you were eating properly, three times.", "Your father put you on speaker so the whole house could shout hello." } } })
add({ id = "ac_fam_treat", category = "family", icon = "act.gift", name = "Treat your parents", desc = "Dinner on you, for once.", minAge = 22, family = true, cost = 2, cooldown = 2, when = { hasRelation = PARENTS },
	result = { relationBond = { kind = "family", amount = 8 }, charisma = { 0, 1 }, log = "Your parents ordered the cheapest thing until you made them stop." } })
add({ id = "ac_fam_photo", category = "family", icon = "act.photo", name = "Family photo day", desc = "Matching shirts. Nobody blinks. Almost.", minAge = 12, family = true, cooldown = 4, when = { hasRelation = FAMILY },
	result = { relationBond = { kind = "family", amount = 5 }, charisma = { 0, 1 }, log = "The best photo was the one where everyone was laughing." } })
add({ id = "ac_fam_chores", category = "family", icon = "act.broom", name = "Do the family chores", desc = "Dishes, laundry, and no complaining.", minAge = 12, maxAge = 22, family = true, cooldown = 1, when = { hasRelation = { "mother", "father", "grandparent" } },
	result = { relationBond = { kind = "family", amount = 3 }, strength = { 0, 1 }, log = "You did the dishes without being asked, and your parents were suspicious." } })
add({ id = "ac_fam_holiday", category = "family", icon = "act.lantern", name = "Holiday at home", desc = "New Year bows and rice cake soup.", minAge = 12, family = true, cooldown = 2, when = { hasRelation = { "mother", "father", "grandparent", "sibling" } }, result = { trigger = "acx_holiday", log = "The holidays came, and everyone came home." } })
add({ id = "ac_fam_babysit", category = "family", icon = "act.blocks", name = "Look after your sibling", desc = "Snacks, cartoons and nothing on fire.", minAge = 12, maxAge = 30, family = true, cooldown = 1, when = { hasRelation = "sibling" },
	result = { relationBond = { kind = "sibling", amount = 5 }, charisma = { 0, 1 }, log = "You built a blanket fort big enough for both of you." } })
add({ id = "ac_fam_kids", category = "family", icon = "act.kite", name = "Day out with your kids", desc = "Kites, ice cream and a nap after.", minAge = 20, family = true, cooldown = 1, when = { hasRelation = "child" },
	result = { relationBond = { kind = "family", amount = 4 }, [MP] = { 0, 1 }, log = "The kite got stuck in a tree, and that was the best part." } })
add({ id = "ac_fam_reunion", category = "family", icon = "act.house", name = "Family reunion", desc = "Cousins, aunts and a very long table.", minAge = 16, family = true, cooldown = 3, result = { trigger = "acx_reunion", log = "You went to a family reunion." } })
add({ id = "ac_fam_album", category = "family", icon = "act.album", name = "Sort old photo albums", desc = "Faces you forgot, and some you never could.", minAge = 40, family = true, cooldown = 2,
	result = { [MP] = { 1, 2 }, relationBond = { kind = "family", amount = 3 }, log = "You found a photo of yourself at six, holding a cardboard sword." } })
add({ id = "ac_host_dinner", category = "family", icon = "act.table", name = "Host a dinner party", desc = "Friends, family and your best dish.", minAge = 20, family = true, cost = 1, cooldown = 1,
	result = { relationBond = { kind = "all", amount = 3 }, charisma = { 1, 2 }, log = "Everyone stayed until midnight and took leftovers home." } })

-- ── pets ──
add({ id = "ac_pet_adopt", category = "family", icon = "act.paw", name = "Adopt a pet", desc = "A shelter has animals waiting for homes.", minAge = 12, family = true, cost = 1, cooldown = 1, when = { notFlags = { "ac_pet" } }, result = { trigger = "acx_petadopt", log = "You visited an animal shelter." } })
add({ id = "ac_pet_walk", category = "family", icon = "act.leash", name = "Walk your dog", desc = "Same route, new smells every day.", minAge = 10, family = true, cooldown = 1, when = { flags = { "ac_pet_dog" } },
	result = { vitality = { 1, 3 }, agility = { 0, 1 }, [MP] = { 0, 1 }, log = { "Your dog greeted every other dog in the park.", "Your dog found a stick twice its size and carried it home." } } })
add({ id = "ac_pet_cat", category = "family", icon = "act.cat", name = "Play with your cat", desc = "String, boxes, and sudden zooming.", minAge = 10, family = true, cooldown = 1, when = { flags = { "ac_pet_cat" } },
	result = { [MP] = { 1, 2 }, agility = { 0, 1 }, log = { "Your cat ignored the toy and played with the box.", "Your cat fell asleep on your homework." } } })
add({ id = "ac_pet_small", category = "family", icon = "act.hamster", name = "Clean the hamster cage", desc = "Fresh bedding and a tiny wheel.", minAge = 10, family = true, cooldown = 1, when = { flags = { "ac_pet_small" } },
	result = { [MP] = { 0, 1 }, intelligence = { 0, 1 }, log = "Your hamster ran on its wheel all night, very proudly." } })
add({ id = "ac_pet_vet", category = "family", icon = "act.stetho", name = "Pet check-up at the vet", desc = "A check-up for a brave little patient.", minAge = 12, family = true, cost = 1, cooldown = 2, when = { flags = { "ac_pet" } },
	result = { [MP] = { 0, 1 }, luck = { 0, 1 }, log = "The vet said your pet was healthy and a little bit spoiled." } })
add({ id = "ac_pet_trick", category = "family", icon = "act.paw", name = "Teach your pet a trick", desc = "Treats, patience, and one more try.", minAge = 10, family = true, cooldown = 1, when = { flags = { "ac_pet" } }, result = { trigger = "acx_pettrick", log = "You tried to teach your pet a trick." } })
add({ id = "ac_pet_show", category = "family", icon = "act.trophy", name = "Enter a pet show", desc = "Brushed, fed, and ready for the judges.", minAge = 12, family = true, cooldown = 1, when = { flags = { "ac_pet_smart" }, notFlags = { "ac_pet_show" } }, result = { trigger = "acx_petshow", log = "You entered your pet in a show." } })

-- ── home ──
add({ id = "ac_home_clean", category = "family", icon = "act.sparkle", name = "Deep clean your place", desc = "Every corner, even under the bed.", minAge = 16, cooldown = 1,
	result = { [MP] = { 1, 2 }, vitality = { 0, 1 }, log = "You found a lost sock, a coin and your old library card." } })
add({ id = "ac_redecorate", category = "family", icon = "act.lamp", name = "Redecorate your room", desc = "New posters, a new lamp, a new you.", minAge = 12, cost = 1, cooldown = 3,
	result = { charisma = { 0, 1 }, [MP] = { 1, 2 }, log = "Your room finally looked like you." } })
add({ id = "ac_fix_home", category = "family", icon = "act.wrench", name = "Fix things at home", desc = "A leaky tap and a wobbly chair.", minAge = 14, cooldown = 1,
	result = { intelligence = { 0, 1 }, strength = { 0, 1 }, money = { 0, 1 }, log = "You fixed the tap and only flooded the floor a little." } })

-- ── the later years ──
add({ id = "ac_memoir_write", category = "hobby", icon = "act.quill", name = "Write your memoirs", desc = "Your whole life, one page at a time.", minAge = 50, cooldown = 1, when = { notFlags = { "ac_memoir_out" } }, result = { trigger = "acx_memoir", log = "You sat down to write your memoirs." } })
add({ id = "ac_memoir_publish", category = "hobby", icon = "act.book", name = "Publish your memoirs", desc = "Find someone to print your story.", minAge = 50, cooldown = 1, when = { flags = { "ac_memoir_draft" }, notFlags = { "ac_memoir_out" } }, result = { trigger = "acx_memoir_pub", log = "You looked for a publisher." } })
add({ id = "ac_book_signing", category = "social", icon = "act.pen", name = "Book signing", desc = "Readers line up with your book.", minAge = 50, cooldown = 2, when = { flags = { "ac_memoir_out" } },
	result = { charisma = { 1, 2 }, money = { 1, 3 }, log = "A reader said your book helped her grandfather talk about the Gates." } })
add({ id = "ac_shop_open", category = "work", icon = "act.shop", name = "Open a quiet shop", desc = "A small shop of your own, at last.", minAge = 45, cost = 10, cooldown = 1, when = { notFlags = { "ac_shop" } }, result = { trigger = "acx_shop_open", log = "You opened a quiet shop." } })
add({ id = "ac_shop_run", category = "work", icon = "act.shop", name = "Mind the shop", desc = "Open the shutters, greet the regulars.", minAge = 45, cooldown = 1, when = { flags = { "ac_shop" } },
	result = { money = { 1, 4 }, charisma = { 0, 1 }, [MP] = { 0, 1 }, log = { "A quiet day, a full till, and a cat asleep in the window.", "A kid spent ten minutes choosing one thing, and you let them." } } })
add({ id = "ac_shop_regulars", category = "work", icon = "act.cup", name = "Know your regulars", desc = "Every regular has a story.", minAge = 45, cooldown = 1, when = { flags = { "ac_shop" }, notFlags = { "ac_shop_known" } }, result = { trigger = "acx_shop_regulars", log = "You got to know your regulars." } })
add({ id = "ac_community_garden", category = "hobby", icon = "act.leaf", name = "Community garden plot", desc = "Shared soil and shared advice.", minAge = 45, cooldown = 1,
	result = { vitality = { 1, 2 }, [MP] = { 1, 2 }, charisma = { 0, 1 }, log = "Your pumpkins were the talk of the garden." } })
add({ id = "ac_storyteller", category = "social", icon = "act.campfire", name = "Tell stories at the library", desc = "Kids sit close for the Gate stories.", minAge = 55, cooldown = 1,
	result = { charisma = { 1, 2 }, [MP] = { 0, 1 }, log = "The kids gasped at the right parts and asked for one more." } })
add({ id = "ac_crossing_guard", category = "social", icon = "act.sign", name = "Drill day crossing guard", desc = "Keep the kids safe on drill days.", minAge = 55, cooldown = 1,
	result = { charisma = { 1, 2 }, vitality = { 0, 1 }, log = "Every kid on the block knows your name and your whistle." } })

-- ── friends and people ──
add({ id = "ac_hangout", category = "social", icon = "act.chat", name = "Hang out after school", desc = "Snacks, gossip and the long way home.", minAge = 12, maxAge = 18, cooldown = 1,
	result = { charisma = { 1, 2 }, relationBond = { kind = "friend", amount = 4 }, log = { "You and your friends walked home the long way, twice.", "You shared one bag of chips between five people." } } })
add({ id = "ac_party", category = "social", icon = "act.balloon", name = "Throw a birthday party", desc = "Cake, games and too many balloons.", minAge = 12, cost = 1, cooldown = 1,
	result = { charisma = { 1, 2 }, relationBond = { kind = "all", amount = 2 }, log = "The cake leaned, the games got loud, and everyone had fun." } })
add({ id = "ac_neighbors", category = "social", icon = "act.house", name = "Help your neighbors", desc = "Carry boxes, fix a shelf, share a snack.", minAge = 12, cooldown = 2,
	result = { charisma = { 0, 1 }, strength = { 0, 1 }, meet = { text = "a neighbor you helped move a sofa" }, log = "You carried a sofa up four floors and made a friend." } })
add({ id = "ac_boardgames", category = "social", icon = "act.meeple", name = "Board game café", desc = "Snacks, friends and a game with too many rules.", minAge = 12, cost = 1, cooldown = 1,
	result = { intelligence = { 0, 1 }, charisma = { 1, 2 }, log = "You spent an hour reading the rules and loved every minute." } })

return list
