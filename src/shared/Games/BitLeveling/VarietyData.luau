--[[
	A LIFE OF ITS OWN: THE DEAL (BitLeveling, ORIGINAL GAME CONTENT). What Variety.luau deals a
	life at birth, and the cards that come with it. Every person, place, guild move and world
	change here is this game's own; canon's events stay on the canon news, untouched.

		BEGINNINGS   how a life starts: a home, a family's work, a habit of the house. Two
		             cards of its own in the first years (ages 1-3 and 4-7).
		INCITING     one thing that happens at 6-10, and comes back at 14-19 (its echo).
		TEEN         a turning point at 11-15, and its echo at 20-26.
		FIRST        the first thing a baby does (one of them, once a life, ages 1-2).
		EARLY        small things at 2-7, so the first years are never the same few cards.
		JOURNAL      ways a life gets its first notebook (the Journal's start).
		TWISTS       how this life's world leans (three a life, from different slots): a Gate
		             storm, quiet years, a city booming, a guild feud, a festival...
		PEOPLE       made people (a friend, a rival, a mentor, a neighbour): their own names,
		             traits and a goal of their own, with a small story.
		GOALS        what a made person wants, told in three cards (the goal, then how it went).

	Words are short on purpose: the cards are read by young players. A choice is written
	{ label, result }. Builders at the end turn these into events (Events/Var_*.luau).
]]

local D = {}

-- ── beginnings ─────────────────────────────────────────────────────────────────────────────
-- origins: only for these families. gates: needs Gates in early childhood. quiet: a childhood
-- before the Gates. cities: only born in these.
local COAST = { "busan", "jeju", "incheon", "us_west", "tokyo", "mumbai" }
local WITH_PARENT = { "ordinary", "single", "shop", "military", "doctor", "wealthy" }

D.BEGINNINGS = {
	{ id = "bakery", name = "The Bakery Below", sub = "You grow up above a bakery.",
		a = { "Warm Bread", "Every morning starts with the smell of warm bread from downstairs.", {
			{ "Reach for the crusts", { sanity = 2, log = "The baker always saved you the crusts." } },
			{ "Watch the oven glow", { intelligence = 1, log = "You watched the oven like it was TV." } } } },
		b = { "Flour Hands", "The baker lets you shape your first bun. It looks like a frog.", {
			{ "Bake it anyway", { charisma = 1, log = "Everyone ate the frog bun. It was good." } },
			{ "Try again and again", { willpower = 1, log = "By the tenth try, it looked like a bun." } } } } },
	{ id = "river", name = "By the River", sub = "Your window looks over the river.",
		a = { "Boats at Night", "Lights drift past your window on the river every night.", {
			{ "Count the boats", { intelligence = 1, log = "You counted to forty, then fell asleep." } },
			{ "Wave at them", { charisma = 1, log = "One boat honked back. You never forgot it." } } } },
		b = { "Skipping Stones", "A neighbor shows you how to skip stones on the river.", {
			{ "Practice all day", { agility = 1, log = "Four skips. Then five." } },
			{ "Collect flat stones", { luck = 1, log = "You kept the flattest one in your pocket for years." } } } } },
	{ id = "rooftop", name = "The Rooftop Garden", sub = "Your family grows food on the roof.",
		a = { "Tiny Tomatoes", "Your family grows tomatoes on the roof. You eat one right off the plant.", {
			{ "Eat another", { sanity = 2, log = "Sun-warm tomatoes. The best taste of your childhood." } },
			{ "Water the plants", { willpower = 1, log = "You watered them every day, and some of the stairs too." } } } },
		b = { "The Scarecrow", "Birds keep stealing the beans. You are asked to make a scarecrow.", {
			{ "Make it scary", { intelligence = 1, log = "It was more funny than scary. The birds agreed." } },
			{ "Make it look like you", { charisma = 1, log = "The neighbors kept waving at it." } } } } },
	{ id = "stairs", name = "Twelfth Floor", sub = "No lift. Lots of stairs.",
		a = { "The Long Climb", "The lift in your building has been broken since before you were born.", {
			{ "Climb them yourself", { strength = 1, log = "Your legs got strong before your words did." } },
			{ "Count every step", { intelligence = 1, log = "Two hundred and sixteen steps. You still know it." } } } },
		b = { "Stair Races", "The kids on your floor race down all twelve floors after school.", {
			{ "Race them", { agility = 1, log = "You won on the ninth try." } },
			{ "Time them", { intelligence = 1, log = "You kept the records in a little book." } } } } },
	{ id = "bus", name = "The Night Bus", sub = "A parent drives the night bus.", origins = { "ordinary", "single" },
		a = { "The Big Wheel", "Your parent drives the night bus. On Sundays you sit in the big seat.", {
			{ "Honk twice", { charisma = 1, log = "Honk, honk. Best day ever." } },
			{ "Hold the wheel", { willpower = 1, log = "You held it very still, like a real driver." } } } },
		b = { "The Last Stop", "Once a year you ride the whole route, to the last stop and back.", {
			{ "Watch the city go by", { intelligence = 1, log = "You learned every street by its lights." } },
			{ "Talk to the night riders", { charisma = 1, log = "A nurse, a cook and a cleaner. They all knew your name by the end." } } } } },
	{ id = "library", name = "Library Kid", sub = "Your family works at the library.",
		a = { "Quiet, Please", "You learn to whisper before you learn to shout. The library is your playground.", {
			{ "Hide in the picture books", { intelligence = 1, log = "You fell asleep in the picture books most days." } },
			{ "Stamp the cards", { willpower = 1, log = "Stamp. Stamp. Stamp. You were very serious about it." } } } },
		b = { "The Top Shelf", "One shelf is off limits. It holds the oldest maps in the city.", {
			{ "Ask to see one", { intelligence = 1, luck = 1, log = "The map showed a river that isn't there any more." } },
			{ "Leave it be", { sanity = 1, log = "Some things are nice to wonder about." } } } } },
	{ id = "repair", name = "The Repair Shop", sub = "Your family fixes radios and phones.",
		a = { "Screws Everywhere", "Your cot sat in the back of a repair shop. Your first toy was a radio dial.", {
			{ "Turn the dial", { intelligence = 1, log = "Music, then talk, then music. You loved the click." } },
			{ "Shake the radio", { strength = 1, log = "It worked better after. Nobody knows why." } } } },
		b = { "Your First Fix", "A customer's clock has stopped. You are handed the tiny screwdriver.", {
			{ "Try to fix it", { intelligence = 1, log = "It ticked again. The customer paid you in sweets." } },
			{ "Ask for help", { charisma = 1, log = "You fixed it together. You held the light." } } } } },
	{ id = "laundry", name = "The Laundromat", sub = "Your family runs a laundromat.", origins = { "ordinary", "single", "shop" },
		a = { "Warm Towels", "You nap on warm towels while the machines spin.", {
			{ "Sleep some more", { sanity = 2, log = "The hum of the dryers still makes you sleepy." } },
			{ "Watch the spin", { willpower = 1, log = "Round and round. You could watch it for hours." } } } },
		b = { "Lost and Found", "The lost-and-found box is full of socks, coins and one toy robot.", {
			{ "Keep the robot", { luck = 1, log = "Nobody came for it. It's still on a shelf somewhere." } },
			{ "Put up a sign for it", { charisma = 1, log = "A little kid came for it, crying with joy." } } } } },
	{ id = "harbour", name = "Harbor Town", sub = "You grow up by the sea.", cities = COAST,
		a = { "Gulls", "The gulls by the harbor scream louder than you do.", {
			{ "Scream back", { charisma = 1, log = "It was a draw." } },
			{ "Feed them", { luck = 1, log = "Fifty gulls. One cracker. A lesson." } } } },
		b = { "The Fishing Boat", "A fisher lets you hold the net for a whole morning.", {
			{ "Pull hard", { strength = 1, log = "Three fish and a boot. You were proud of all four." } },
			{ "Watch the waves", { willpower = 1, log = "The sea was calm. So were you." } } } } },
	{ id = "hills", name = "Up in the Hills", sub = "A small village outside the city.",
		a = { "Chickens", "Your village has more chickens than people. One follows you everywhere.", {
			{ "Name it", { charisma = 1, log = "You named it Captain. It answered to nothing." } },
			{ "Race it", { agility = 1, log = "The chicken won. Every time." } } } },
		b = { "The Bus to Town", "Twice a week the bus goes down to {district}. You beg to go.", {
			{ "Beg harder", { charisma = 1, log = "You went. The city was the loudest place you'd ever seen." } },
			{ "Wait for your turn", { willpower = 1, log = "Your turn came. It was worth the wait." } } } } },
	{ id = "market", name = "The Night Market", sub = "Your family has a market stall.",
		a = { "Lanterns", "You fall asleep under the stall, under a row of paper lanterns.", {
			{ "Count the lanterns", { intelligence = 1, log = "Thirty-one. One was always out." } },
			{ "Listen to the crowd", { charisma = 1, log = "You learned to talk from the market. Loud and fast." } } } },
		b = { "Calling Out", "You're old enough to call out prices now.", {
			{ "Shout the loudest", { charisma = 1, money = 1, log = "People came just to see the loud kid." } },
			{ "Count the change", { intelligence = 1, log = "You never got it wrong. Not once." } } } } },
	{ id = "fullhouse", name = "A Full House", sub = "Cousins, aunts and lots of noise.",
		a = { "Too Many Shoes", "There are fourteen pairs of shoes at the door. Seven are your cousins'.", {
			{ "Hide one of each", { luck = 1, log = "It took them a week to work it out." } },
			{ "Line them up", { willpower = 1, log = "Neat rows. Everyone was amazed." } } } },
		b = { "The Cousin Club", "Your cousins start a secret club. You want in.", {
			{ "Pass their test", { agility = 1, log = "You climbed the tree. You were in." } },
			{ "Start your own club", { charisma = 1, log = "Your club had snacks. Half of theirs joined." } } } } },
	{ id = "moving", name = "Always Moving", sub = "A new home every year.",
		a = { "Boxes", "Your family moves again. You sit in a box and call it a ship.", {
			{ "Sail the box", { sanity = 2, log = "The box ship sailed through three homes." } },
			{ "Help pack", { strength = 1, log = "You carried the pillows. Very important work." } } } },
		b = { "New School Again", "Your third new school. The whole class turns to look at you.", {
			{ "Wave at everyone", { charisma = 1, log = "Half of them waved back. A good start." } },
			{ "Sit and watch", { intelligence = 1, log = "By lunch you knew who was who." } } } } },
	{ id = "hospital", name = "Hospital Halls", sub = "A parent works night shifts.", origins = { "ordinary", "single", "doctor" },
		a = { "The Night Shift", "Your parent leaves at night in a clean blue uniform. You wave from the window.", {
			{ "Wave until they turn the corner", { charisma = 1, log = "They always turned and waved back." } },
			{ "Wait up", { willpower = 1, log = "You never made it. You always tried." } } } },
		b = { "Visiting Day", "You visit the hospital and meet a sick kid with no stickers.", {
			{ "Give them your stickers", { charisma = 1, sanity = 1, log = "They stuck them all on their cast." } },
			{ "Draw them a picture", { intelligence = 1, log = "They put it on the wall by the bed." } } } } },
	{ id = "dojo", name = "The Dojo Next Door", sub = "Shouts and drums every evening.",
		a = { "Drums", "Every evening the dojo next door bangs its drum. You bang a pot along with it.", {
			{ "Bang louder", { strength = 1, log = "Your family bought ear plugs." } },
			{ "Bang in time", { agility = 1, log = "The teacher next door heard. She smiled." } } } },
		b = { "The Open Door", "The dojo's teacher sees you watching at the door.", {
			{ "Copy the moves", { agility = 1, strength = 1, log = "You copied them in the hall at home for years." } },
			{ "Bow, like they do", { willpower = 1, log = "She bowed back. You felt ten feet tall." } } } } },
	{ id = "piano", name = "A House of Music", sub = "An old piano fills the flat.",
		a = { "The Old Piano", "There's an old piano in the hall. You press every key, one by one.", {
			{ "Press the low ones", { strength = 1, log = "BONG. You loved it." } },
			{ "Press the high ones", { intelligence = 1, log = "Plink. Plink. Like rain." } } } },
		b = { "Your First Tune", "Someone in the family teaches you a short tune.", {
			{ "Play it every day", { willpower = 1, log = "Every day for a year. Nobody minded. Mostly." } },
			{ "Make up your own", { charisma = 1, log = "It had no name. Everyone hummed it anyway." } } } } },
	{ id = "olddog", name = "The Old Dog", sub = "The family dog is older than you.",
		a = { "Big Gray Dog", "The family dog is big, gray and very patient. You use it as a pillow.", {
			{ "Nap on the dog", { sanity = 2, log = "It never once moved." } },
			{ "Share your snack", { charisma = 1, log = "Friends for life, from that day." } } } },
		b = { "Slow Walks", "The old dog walks slowly now. You walk with it every day.", {
			{ "Walk slow with it", { willpower = 1, log = "The slow walks were the best ones." } },
			{ "Carry its toy", { strength = 1, log = "It liked that. Its tail said so." } } } } },
	{ id = "fire", name = "Fire Station Family", sub = "A parent is a firefighter.", origins = { "ordinary", "single", "military" },
		a = { "The Red Truck", "Your parent takes you to the station. You sit in the big red truck.", {
			{ "Ring the bell", { charisma = 1, log = "Everyone cheered. Then laughed." } },
			{ "Try on the helmet", { willpower = 1, log = "It covered your whole head. You loved it." } } } },
		b = { "The Drill", "You watch the crew practice. They are fast and calm.", {
			{ "Practice being calm", { willpower = 1, log = "Calm and fast. You tried it at school." } },
			{ "Race the crew", { agility = 1, log = "They let you win. You knew. You didn't mind." } } } } },
	{ id = "teacher", name = "The Teacher's Kid", sub = "A parent teaches at your school.",
		a = { "Red Pens", "There are red pens everywhere at home, and stacks of homework.", {
			{ "Draw with the red pens", { intelligence = 1, log = "Red suns. Red cats. Red everything." } },
			{ "Stack the papers", { willpower = 1, log = "Very neat. Very helpful. Sort of." } } } },
		b = { "Same School", "Your parent teaches at your school. Everyone knows it.", {
			{ "Be extra good", { willpower = 1, log = "It was hard work being extra good." } },
			{ "Make them laugh", { charisma = 1, log = "The class loved it. Your parent tried not to smile." } } } } },
	{ id = "newtown", name = "New in Town", sub = "Your family moved from far away.",
		a = { "Two Languages", "At home your family speaks one language. Outside, everyone speaks another.", {
			{ "Learn both", { intelligence = 1, log = "You mixed them up for years, and then never again." } },
			{ "Copy the other kids", { charisma = 1, log = "You learned the playground words first." } } } },
		b = { "The Home Dish", "You bring a dish from your family's old home to school. Nobody has seen it before.", {
			{ "Share it", { charisma = 1, log = "By Friday, the whole class wanted some." } },
			{ "Eat it quietly", { sanity = 1, log = "It tasted like home. That was enough." } } } } },
	{ id = "shelter", name = "Born in a Shelter", sub = "You were born during a siren.", gates = true,
		a = { "Siren Baby", "You were born in a Gate shelter while the siren rang. The nurses still tell the story.", {
			{ "Grin at everyone", { charisma = 1, log = "The shelter people called you the siren baby." } },
			{ "Sleep through it all", { willpower = 1, log = "You slept through everything. You still can." } } } },
		b = { "Back to the Shelter", "Your family takes you back to the shelter you were born in. It's a community hall now.", {
			{ "Look at the old photos", { intelligence = 1, log = "There you were, a tiny baby in a big blanket." } },
			{ "Play with the other kids", { charisma = 1, log = "A whole hall of kids. Best day." } } } } },
	{ id = "closedblock", name = "The Closed Block", sub = "Your old street was evacuated.", gates = true,
		a = { "A New Home", "Your family had to leave their street after a Gate broke nearby. Now you live in a new flat.", {
			{ "Explore every room", { agility = 1, log = "It took you five minutes. You did it ten times." } },
			{ "Hug the old blanket", { sanity = 2, log = "The blanket came from the old flat. It smelled like it." } } } },
		b = { "The Fence", "Your old street is behind a tall fence now. You can see your old window.", {
			{ "Wave at the window", { sanity = 1, log = "Hello, old home." } },
			{ "Ask what happened", { intelligence = 1, log = "Your family told you, gently. You understood some of it." } } } } },
	{ id = "hunternext", name = "A Hunter Next Door", sub = "An E-rank Hunter lives next door.", gates = true,
		a = { "The Tired Neighbor", "The man next door is an E-rank Hunter. He comes home late, very tired, and always says hi.", {
			{ "Say hi back", { charisma = 1, log = "He always smiled, however tired he was." } },
			{ "Stare at his gear", { intelligence = 1, log = "Dented, scratched and very cool." } } } },
		b = { "His Old Gloves", "The Hunter next door gives you his old gloves. They are huge.", {
			{ "Wear them anyway", { strength = 1, log = "You wore them to bed. You were a Hunter in every dream." } },
			{ "Hang them on the wall", { willpower = 1, log = "They hung there for years." } } } } },
	{ id = "clerk", name = "Association Family", sub = "A parent stamps Hunter forms.", gates = true, origins = WITH_PARENT,
		a = { "The Stamp", "Your parent works at the Hunter Association, stamping forms all day.", {
			{ "Stamp your hand", { charisma = 1, log = "APPROVED, it said, on your hand, for a week." } },
			{ "Play office", { intelligence = 1, log = "You stamped every paper in the house." } } } },
		b = { "Take Your Kid to Work", "You visit the Association office. Hunters wait in line for forms.", {
			{ "Watch the Hunters", { willpower = 1, log = "They looked normal. Then you saw their gear." } },
			{ "Help hand out forms", { charisma = 1, log = "A Hunter called you 'boss'. You liked that." } } } } },
	{ id = "ordinary", name = "An Ordinary Street", sub = "Nothing strange ever happens. Yet.", quiet = true,
		a = { "The Same Street", "Your street is quiet. The bins go out on Tuesdays. The cat sits on the wall.", {
			{ "Wave at the cat", { sanity = 1, log = "The cat did not wave back. It never would." } },
			{ "Count the bins", { intelligence = 1, log = "Eleven bins. Always eleven." } } } },
		b = { "The Old Tree", "There's one big tree on your street. It's the tallest thing you know.", {
			{ "Climb the lowest branch", { agility = 1, log = "Just the lowest one. For now." } },
			{ "Sit under it", { willpower = 1, log = "The best shade on the street." } } } } },
	{ id = "tv", name = "Behind the TV", sub = "A parent works at a TV station.", origins = WITH_PARENT,
		a = { "The Studio", "Your parent takes you to the TV studio. The lights are brighter than the sun.", {
			{ "Wave at the camera", { charisma = 1, log = "You were on TV for one second. Famous." } },
			{ "Touch all the wires", { intelligence = 1, log = "Somebody moved you very fast." } } } },
		b = { "The Weather Map", "You get to stand in front of the weather map.", {
			{ "Do the weather", { charisma = 1, log = "Sunny, with a chance of you." } },
			{ "Ask how it works", { intelligence = 1, log = "It's just a green wall. Magic." } } } } },
	{ id = "delivery", name = "The Delivery Scooter", sub = "Your family delivers food all night.",
		a = { "The Scooter", "Your family's delivery scooter is parked by the door. It smells like noodles.", {
			{ "Sit on it", { agility = 1, log = "Vroom, vroom, said you." } },
			{ "Guess the orders", { intelligence = 1, log = "Black bean noodles. Always the noodles." } } } },
		b = { "The Map in Their Head", "Your family knows every street by heart. They quiz you on the way home.", {
			{ "Learn the shortcuts", { intelligence = 1, log = "You knew the alleys better than the roads." } },
			{ "Spot the landmarks", { luck = 1, log = "The red door. The big tree. The cat shop." } } } } },
	{ id = "comics", name = "The Comic Shop", sub = "Your family rents out comics.",
		a = { "Walls of Comics", "Your family runs a comic rental shop. The walls are made of stories.", {
			{ "Look at the pictures", { intelligence = 1, log = "You read the pictures before you could read the words." } },
			{ "Sort them by color", { willpower = 1, log = "A rainbow wall. The customers loved it." } } } },
		b = { "The Missing Book", "Book three of a favorite series is missing. Readers keep asking.", {
			{ "Hunt for it", { luck = 1, log = "It was behind the heater. You were a hero." } },
			{ "Draw your own book three", { charisma = 1, log = "Your version was very short. People still liked it." } } } } },
	{ id = "telescope", name = "The Telescope", sub = "An old telescope on the balcony.",
		a = { "The Shiny Tube", "There's an old telescope on the balcony. You look through the wrong end.", {
			{ "Try the other end", { intelligence = 1, log = "Oh. The moon. Huge." } },
			{ "Keep the wrong end", { sanity = 1, log = "Everything looked tiny. You liked that too." } } } },
		b = { "Star Names", "Someone in the family teaches you the names of the stars.", {
			{ "Learn them all", { intelligence = 1, log = "You still know nine of them." } },
			{ "Make up new names", { charisma = 1, log = "One star is called Big Toast. Forever." } } } } },
	{ id = "allotment", name = "The Allotment", sub = "A garden plot by the train tracks.",
		a = { "Muddy Boots", "Your family has a little garden plot by the train tracks. You get tiny boots.", {
			{ "Jump in the mud", { sanity = 2, log = "Muddy and very happy." } },
			{ "Wave at the trains", { charisma = 1, log = "A driver waved back. Every day after, too." } } } },
		b = { "Your Own Row", "You get your own row to plant.", {
			{ "Plant carrots", { willpower = 1, log = "Small, twisty carrots. You were so proud." } },
			{ "Plant sunflowers", { luck = 1, log = "They grew taller than you." } } } } },
}

-- ── inciting events (6-10) and their echoes (14-19) ────────────────────────────────────────
D.INCITING = {
	{ id = "dog", t = "The Lost Dog", x = "A small dog with a red collar is shaking at the bus stop. No owner in sight.", c = {
		{ "Look for the owner", { charisma = 1, log = "It took all afternoon. The owner cried and hugged the dog." } },
		{ "Take it home for now", { sanity = 2, log = "It slept on your feet. The owner saw your poster two days later." } } },
		echo = { "The Red Collar", "An old woman stops you in the street. 'You found my dog, years ago,' she says.", {
			{ "Ask about the dog", { sanity = 2, log = "Old now, and very spoiled. She showed you photos." } },
			{ "Carry her bags home", { strength = 1, log = "She made you tea and told you about the dog all evening." } } } } },
	{ id = "kite", t = "The Kite Contest", x = "The park holds a kite contest. Yours is made of newspaper and tape.", c = {
		{ "Run as fast as you can", { agility = 1, log = "It flew! For a bit. Then it found a tree." } },
		{ "Wait for the wind", { willpower = 1, log = "You waited. The wind came. Third place." } } },
		echo = { "Kites Again", "You find your old newspaper kite in a cupboard. The contest is on this weekend.", {
			{ "Enter again", { luck = 1, log = "Same kite, more tape. Second place." } },
			{ "Teach a kid to fly it", { charisma = 1, log = "The kid won. You cheered the loudest." } } } } },
	{ id = "window", t = "The Broken Window", x = "Your ball goes right through a neighbor's window. Nobody saw.", c = {
		{ "Knock and tell them", { willpower = 1, log = "He was cross, then kind. You swept up the glass together." } },
		{ "Leave a sorry note", { charisma = 1, log = "He kept the note. He told you years later." } } },
		echo = { "The Glass Shop", "The neighbor with the window runs a glass shop now. He waves you in.", {
			{ "Go in and say hi", { charisma = 1, log = "He still had your ball. He gave it back." } },
			{ "Ask for a summer job", { money = 1, log = "He hired you. 'You're careful with glass now,' he said." } } } } },
	{ id = "letter", t = "The Letter in the Wall", x = "A loose brick in a wall hides an old letter, forty years old.", c = {
		{ "Try to find who wrote it", { intelligence = 1, log = "Just a first name. You kept looking." } },
		{ "Put it back", { sanity = 1, log = "Some letters should stay where they are." } } },
		echo = { "The Name on the Sign", "You see the name from the old letter on a shop sign.", {
			{ "Go in and ask", { charisma = 1, log = "It was her. She laughed and laughed. Then she cried a little." } },
			{ "Walk on, smiling", { sanity = 2, log = "You knew where the letter's story went. That was enough." } } } } },
	{ id = "licence", gates = true, t = "The Lost License", x = "You find a Hunter license in the gutter. E-rank. The photo is of a tired man.", c = {
		{ "Take it to the Association", { charisma = 1, log = "The clerk said she'd make sure he got it back." } },
		{ "Look up his name first", { intelligence = 1, log = "You found him on a raid list and took it to his guild." } } },
		echo = { "A Thank-You", "A letter comes for you. It's from the Hunter whose license you found.", {
			{ "Write back", { charisma = 1, log = "He wrote back again. Pen pals, sort of." } },
			{ "Pin it on the wall", { willpower = 1, log = "It's still there." } } } } },
	{ id = "play", t = "The School Play", x = "Your class is doing a play. You can be the hero or the tree.", c = {
		{ "Be the hero", { charisma = 1, log = "You forgot one line. Nobody noticed." } },
		{ "Be the best tree ever", { willpower = 1, log = "You didn't move once. The teacher said it was art." } } },
		echo = { "Stage Lights", "The school needs help with this year's play. The teacher asks for you by name.", {
			{ "Run the lights", { intelligence = 1, log = "Every cue right. The cast cheered you at the end." } },
			{ "Help the little ones", { charisma = 1, log = "One of them was a tree. A very good tree." } } } } },
	{ id = "rain", t = "The Big Rain", x = "Rain floods the street. A neighbor's shop is filling with water.", c = {
		{ "Help carry boxes", { strength = 1, log = "Wet to the knees. The shop was saved." } },
		{ "Run for help", { agility = 1, log = "You brought six grown-ups back. They saved the shop." } } },
		echo = { "High Water", "The rain comes again. This time the street is ready, and the shop owner remembers you.", {
			{ "Stack sandbags", { strength = 1, log = "The street stayed dry. The owner gave you lunch." } },
			{ "Check on the old folks", { charisma = 1, log = "Everyone was fine. They all knew your name." } } } } },
	{ id = "chess", t = "The Park Chess Player", x = "An old man in the park plays chess against himself. He offers you a game.", c = {
		{ "Play him", { intelligence = 1, log = "He won in nine moves. Then taught you all nine." } },
		{ "Just watch", { willpower = 1, log = "You watched every day for a month." } } },
		echo = { "The City Cup", "There's a chess cup in {district}. The old man's name is on the winners' board.", {
			{ "Enter it", { intelligence = 1, log = "You won two games. He would have liked that." } },
			{ "Bring him to watch", { charisma = 1, log = "He watched every move and said nothing. Then he hugged you." } } } } },
	{ id = "alarm", t = "The Fire Alarm", x = "The school alarm rings, and this time there's real smoke.", c = {
		{ "Help the little ones out", { willpower = 1, charisma = 1, log = "Everyone got out. A small kid held your hand the whole way." } },
		{ "Do just what the teacher says", { sanity = 1, log = "Calm, quiet, out. Just like the drill." } } },
		echo = { "The Card", "A kid from that day is in high school now. They still have a card with your name on it.", {
			{ "Say hi", { charisma = 1, log = "They told everyone you were a hero. You went red." } },
			{ "Laugh it off", { sanity = 1, log = "Still, it was nice." } } } } },
	{ id = "pebble", gates = true, t = "The Glowing Pebble", x = "A pebble near an old Gate site glows a faint blue.", c = {
		{ "Keep it", { luck = 1, log = "It glowed under your pillow for weeks." } },
		{ "Give it to a grown-up", { charisma = 1, log = "They took it to the Association. You got a sticker." } } },
		echo = { "What It Was", "You learn the pebble was a tiny mana stone. Shops buy those.", {
			{ "Find out what it's worth", { money = 1, log = "Not a lot. But more than a pebble." } },
			{ "Keep the story instead", { sanity = 2, log = "Some things are worth more as stories." } } } } },
	{ id = "newkid", t = "The New Kid", x = "A new kid sits alone at lunch every day.", c = {
		{ "Sit with them", { charisma = 1, log = "They talked about trains for an hour. It was great." } },
		{ "Share your snack", { sanity = 1, log = "They smiled for the first time all week." } } },
		echo = { "A Familiar Face", "The new kid from back then is back in town, taller and louder.", {
			{ "Catch up", { charisma = 1, log = "Still talking about trains. You didn't mind at all." } },
			{ "Show them the town", { agility = 1, log = "All the old spots. Some were gone. Most were not." } } } } },
	{ id = "drawing", t = "The Drawing Contest", x = "The city holds a drawing contest: 'My Street'.", c = {
		{ "Draw every window", { intelligence = 1, log = "Every window, every pot plant. It took a week." } },
		{ "Draw it bright and wild", { charisma = 1, log = "Purple roads and a green sky. You got a ribbon." } } },
		echo = { "The Old Drawing", "Your old drawing is still pinned up at the community center.", {
			{ "Draw a new one next to it", { intelligence = 1, log = "Then and now, side by side." } },
			{ "Leave it as it is", { sanity = 1, log = "Your street, the way it was." } } } } },
	{ id = "wallet", t = "The Found Wallet", x = "A fat wallet lies on the pavement. There's a name card inside.", c = {
		{ "Return it yourself", { charisma = 1, log = "The owner gave you a big thank-you and a cake." } },
		{ "Hand it to a police officer", { willpower = 1, log = "They wrote down your name. 'Good kid,' they said." } } },
		echo = { "A Small Favor", "The wallet's owner runs a shop now. They offer you a summer job.", {
			{ "Take the job", { money = 2, log = "Fair pay and free cake." } },
			{ "Ask for a reference instead", { intelligence = 1, log = "A glowing letter. It helped later." } } } } },
	{ id = "bird", t = "The Hurt Bird", x = "A sparrow with a hurt wing hops in circles under a tree.", c = {
		{ "Make it a box nest", { willpower = 1, log = "It flew away a week later. You watched it go." } },
		{ "Take it to a vet", { intelligence = 1, log = "The vet fixed the wing for free." } } },
		echo = { "Sparrows", "A sparrow lands on your window every spring. You like to think it's family.", {
			{ "Leave out seeds", { luck = 1, log = "Now there are four of them." } },
			{ "Draw it", { intelligence = 1, log = "Your best drawing yet." } } } } },
	{ id = "dark", t = "The Dark Night", x = "The power goes out across the block. The little kids are scared.", c = {
		{ "Tell them a story", { charisma = 1, log = "By the end, nobody was scared. Some were asleep." } },
		{ "Find the torches", { intelligence = 1, log = "Shadow puppets on the ceiling. A great night." } } },
		echo = { "Story Time", "The kids from that night ask for a story again. They're too old for it.", {
			{ "Tell one anyway", { charisma = 1, log = "Same story. They still knew every word." } },
			{ "Make them tell one", { sanity = 1, log = "Their story was better than yours." } } } } },
	{ id = "map", t = "The Secret Map", x = "You start drawing a map of every alley near home.", c = {
		{ "Map them all", { intelligence = 1, log = "Six pages of alleys, taped together." } },
		{ "Give them secret names", { luck = 1, log = "Cat Alley. Echo Lane. The Shortcut of Doom." } } },
		echo = { "The Map Still Works", "You find your old alley map. Every shortcut is still there.", {
			{ "Use the shortcuts", { agility = 1, log = "Ten minutes saved, every day." } },
			{ "Update it", { intelligence = 1, log = "Three new alleys. One old one gone." } } } } },
}

-- ── a turning point in the teen years (11-15), and its echo (20-26) ─────────────────────────
D.TEEN = {
	{ id = "poster", t = "The Band Poster", x = "A band poster says they need a drummer. You've never played the drums.", c = {
		{ "Turn up anyway", { charisma = 1, log = "You were terrible. They let you stay. You got better." } },
		{ "Practice on books first", { willpower = 1, log = "A month of drumming on books. Then you went." } } },
		echo = { "The Reunion Show", "The band from that old poster plays a reunion show, and asks you up on stage.", {
			{ "Play one song", { charisma = 1, log = "You still remembered it. The crowd sang along." } },
			{ "Cheer from the front", { sanity = 2, log = "Loudest one in the room." } } } } },
	{ id = "phone", t = "The Lost Phone", x = "You find a phone on a bench. It rings. 'Mom' is calling.", c = {
		{ "Answer and help", { charisma = 1, log = "Her son had left it. You met them at the station." } },
		{ "Take it to the shop nearby", { willpower = 1, log = "The shop called the number. Sorted." } } },
		echo = { "The Call Back", "A stranger stops you: 'You found my son's phone, years ago!'", {
			{ "Laugh about it", { sanity = 1, log = "He still loses everything, she said." } },
			{ "Ask how he is", { charisma = 1, log = "Studying to be a vet. Still losing phones." } } } } },
	{ id = "roof", t = "The Rooftop Club", x = "Some older kids watch the sunset from a flat roof. They let you join.", c = {
		{ "Bring snacks", { charisma = 1, log = "Snacks made you a member for life." } },
		{ "Bring a camera", { intelligence = 1, log = "Fifty sunsets. You kept every photo." } } },
		echo = { "Sunset Again", "You go up to the old roof again. The view is still the best in town.", {
			{ "Take a photo", { luck = 1, log = "Fifty-one sunsets." } },
			{ "Just watch", { sanity = 2, log = "Some things don't change." } } } } },
	{ id = "fence", gates = true, t = "The Fence", x = "A Gate closed on an empty lot years ago. Kids dare each other to climb its fence.", c = {
		{ "Say no to the dare", { willpower = 1, log = "They called you boring. You didn't mind." } },
		{ "Tell the guard", { charisma = 1, log = "The guard thanked you, and moved everyone on." } } },
		echo = { "The Park", "The fenced lot where the Gate closed is a park now.", {
			{ "Walk through it", { sanity = 2, log = "Kids play where the fence was." } },
			{ "Read the sign", { intelligence = 1, log = "It has the date the Gate closed, and the team who closed it." } } } } },
	{ id = "talent", t = "The Talent Show", x = "Your school has a talent show. You have one week.", c = {
		{ "Do a magic trick", { charisma = 1, log = "The card trick worked. Mostly." } },
		{ "Juggle", { agility = 1, log = "Three balls. Then four. Big cheer." } } },
		echo = { "Your Old Act", "A kid at the community center is doing your old talent show act.", {
			{ "Teach them the ending", { charisma = 1, log = "Now it has a better ending." } },
			{ "Watch, and clap", { sanity = 1, log = "It was better than yours." } } } } },
	{ id = "bike", t = "The Old Bike", x = "You find a rusty bike by the bins. It just needs everything fixed.", c = {
		{ "Fix it up", { intelligence = 1, log = "A month of evenings. It rides like new." } },
		{ "Ride it as it is", { agility = 1, log = "Squeaky, wobbly, fast." } } },
		echo = { "Still Rolling", "The old bike you found still works. Mostly.", {
			{ "Give it to a kid", { charisma = 1, log = "They rode off grinning." } },
			{ "Ride it to work", { agility = 1, log = "Twenty minutes faster than the bus." } } } } },
	{ id = "papers", t = "The Swapped Papers", x = "Your test paper gets swapped with someone else's. Theirs has a better mark.", c = {
		{ "Tell the teacher", { willpower = 1, log = "The teacher swapped them back and said, 'Thank you.'" } },
		{ "Find the other kid first", { charisma = 1, log = "You sorted it out together." } } },
		echo = { "The Letter", "The teacher from that day writes you a letter for a job you want.", {
			{ "Thank them", { charisma = 1, log = "'You were honest,' they wrote. 'That's rare.'" } },
			{ "Keep it safe", { sanity = 1, log = "You read it on bad days." } } } } },
	{ id = "lastbus", t = "The Last Bus", x = "You miss the last bus home. It's a long walk.", c = {
		{ "Walk, and call home", { willpower = 1, log = "Two hours. Your legs hurt. You made it." } },
		{ "Ask at the bus office", { charisma = 1, log = "A driver going home gave you a lift on the empty bus." } } },
		echo = { "Someone Else's Last Bus", "Years later, on a late bus, you see a kid who missed their stop.", {
			{ "Help them get home", { charisma = 1, log = "You rode with them all the way." } },
			{ "Lend them your phone", { luck = 1, log = "Their family came. They waved at you from the car." } } } } },
	{ id = "roofcat", t = "The Roof Cat", x = "A cat is stuck on a shed roof and crying.", c = {
		{ "Climb up carefully", { agility = 1, log = "Slow and careful. The cat came down in your arms." } },
		{ "Get a ladder and a grown-up", { intelligence = 1, log = "Safe and sound." } } },
		echo = { "The Big Cat", "The roof cat is huge now, and lives at the corner shop.", {
			{ "Say hello", { sanity = 2, log = "It remembered you. Maybe." } },
			{ "Bring it a treat", { luck = 1, log = "It purred like an engine." } } } } },
	{ id = "fair", t = "The Science Fair", x = "Your science fair volcano is ready. Mostly.", c = {
		{ "Add more fizz", { luck = 1, log = "The fizz hit the ceiling. You got a prize anyway." } },
		{ "Explain it well", { intelligence = 1, log = "The judges loved the explaining part." } } },
		echo = { "The Judge", "You're asked to judge a school science fair.", {
			{ "Be kind", { charisma = 1, log = "Every kid left smiling." } },
			{ "Be fair", { intelligence = 1, log = "The best one won. It was a volcano." } } } } },
	{ id = "weekend", t = "The First Job", x = "A shop needs help on weekends. The pay is small.", c = {
		{ "Take it", { money = 1, log = "Your first wage. You counted it twice." } },
		{ "Keep weekends free", { sanity = 1, log = "Weekends are for being a kid." } } },
		echo = { "The Old Boss", "Your first boss sees you in the street and waves you over.", {
			{ "Stop and chat", { charisma = 1, log = "'Best helper I ever had,' they said." } },
			{ "Visit the shop", { sanity = 1, log = "It smells the same." } } } } },
	{ id = "hike", t = "The Class Hike", x = "Your class climbs a big hill. Halfway up, a friend's legs give out.", c = {
		{ "Carry their bag", { strength = 1, log = "Two bags, one top. You both made it." } },
		{ "Sing to keep going", { charisma = 1, log = "The whole class sang. Everyone made it." } } },
		echo = { "The Photo", "The class photo from the top of the hill turns up in a box.", {
			{ "Send it to everyone", { charisma = 1, log = "Twenty replies in an hour." } },
			{ "Put it in a frame", { sanity = 1, log = "Everyone looks so young." } } } } },
	{ id = "contest", t = "The Comic Contest", x = "A comic magazine runs a contest for young artists.", c = {
		{ "Enter a funny one", { charisma = 1, log = "A cat, a pigeon and a pizza. Runner-up." } },
		{ "Enter a serious one", { intelligence = 1, log = "A quiet story about a lighthouse. Honorable mention." } } },
		echo = { "Printed", "The magazine prints its best old contest entries. Yours is in it.", {
			{ "Buy a copy for everyone", { luck = 1, log = "Your whole family has one now." } },
			{ "Show your family", { sanity = 1, log = "They pinned it to the fridge." } } } } },
	{ id = "garden", t = "The Hidden Garden", x = "Behind your school is a locked garden nobody uses.", c = {
		{ "Ask the caretaker", { charisma = 1, log = "'Nobody ever asked,' he said, and gave you a key." } },
		{ "Peek through the gate", { luck = 1, log = "Roses, gone wild. Beautiful." } } },
		echo = { "The Open Garden", "The hidden garden behind your old school is open to everyone now.", {
			{ "Plant something", { willpower = 1, log = "A small tree. It will be big one day." } },
			{ "Sit a while", { sanity = 2, log = "It's the quietest place in town." } } } } },
}

-- ── a baby's first thing (ages 1-2, one a life: group "first_moment") ─────────────────────
D.FIRST = {
	{ id = "steps", t = "First Steps", x = "You take three steps and sit down hard. Everyone cheers anyway.", r = { agility = 1, log = "Three steps. Then thirty. Then you never stopped." } },
	{ id = "laugh", t = "The Big Laugh", x = "Something about the cat makes you laugh until you hiccup.", r = { charisma = 1, sanity = 1, log = "The cat did not see the joke." } },
	{ id = "spoon", t = "The Spoon Drum", x = "You find out that pots make noise. The whole building finds out too.", r = { strength = 1, log = "Your family hid the spoons. You found them." } },
	{ id = "box", t = "The Cardboard Box", x = "The box is better than the toy that came in it.", r = { intelligence = 1, log = "It was a car, a boat and a castle, in one week." } },
	{ id = "light", t = "The Night Light", x = "You won't sleep unless the little star light is on.", r = { willpower = 1, log = "The star light stayed on for years." } },
	{ id = "rain", t = "Rain on the Window", x = "You watch raindrops race down the window for an hour.", r = { willpower = 1, log = "You always picked a winner." } },
	{ id = "song", t = "The First Song", x = "You hum the same three notes all day. Your family hums them back.", r = { charisma = 1, log = "Your song. The family still hums it." } },
	{ id = "shoes", t = "The Shoe Hider", x = "Every shoe in the house goes missing. They're all in the oven.", r = { luck = 1, log = "Nobody knows how you reached the oven." } },
	{ id = "pigeon", t = "The Pigeon", x = "A pigeon on the balcony becomes your best friend.", r = { sanity = 2, log = "You called it Bird. It came back every day." } },
	{ id = "peekaboo", t = "Peekaboo", x = "You learn peekaboo, and play it with everyone on the bus.", r = { charisma = 1, log = "Strangers smiled the whole ride." } },
}

-- ── small early things (ages 2-7) ──────────────────────────────────────────────────────────
-- age = { from, to }; not = cities it can't happen in
D.EARLY = {
	{ id = "puddle", age = { 2, 5 }, t = "Puddle Day", x = "The biggest puddle in the world is right outside.", c = {
		{ "Jump in", { sanity = 2, log = "Splash. Worth it." } }, { "Go around it", { willpower = 1, log = "Dry socks. A small win." } } } },
	{ id = "sandpit", age = { 2, 5 }, t = "The Sandpit", x = "Another kid wants your spade.", c = {
		{ "Share it", { charisma = 1, log = "Two kids, one spade, one big hole." } }, { "Dig faster", { strength = 1, log = "The deepest hole in the sandpit." } } } },
	{ id = "book", age = { 2, 5 }, t = "The Picture Book", x = "You ask for the same picture book every night.", c = {
		{ "Read it again", { intelligence = 1, log = "You knew every word. You still do." } }, { "Pick a new one", { luck = 1, log = "The new one was about a bear. Good choice." } } } },
	{ id = "why", age = { 3, 6 }, t = "Bedtime Questions", x = "Why is the sky blue? Where does the moon go? You have questions.", c = {
		{ "Ask all of them", { intelligence = 1, log = "Your family ran out of answers before you ran out of questions." } }, { "Fall asleep asking", { sanity = 1, log = "Why do we have to slee..." } } } },
	{ id = "fort", age = { 3, 7 }, t = "The Blanket Fort", x = "You build a fort out of every blanket in the house.", c = {
		{ "Make it bigger", { intelligence = 1, log = "It had two rooms and a door." } }, { "Invite everyone in", { charisma = 1, log = "Everyone fit. Somehow." } } } },
	{ id = "snow", age = { 3, 7 }, nots = { "mumbai", "us_west" }, t = "Snow Day", x = "Snow covers everything. It's the first snow you remember.", c = {
		{ "Build a snow friend", { charisma = 1, log = "It had a carrot nose and your hat." } }, { "Lie down and make shapes", { sanity = 2, log = "Cold, wet and perfect." } } } },
	{ id = "tooth", age = { 5, 7 }, t = "The Wobbly Tooth", x = "Your first tooth is wobbly.", c = {
		{ "Wiggle it all day", { willpower = 1, log = "It came out in an apple." } }, { "Leave it alone", { sanity = 1, log = "It fell out in your sleep. A coin was under your pillow." } } } },
	{ id = "bike", age = { 3, 6 }, t = "The Little Bike", x = "You get a little bike with no pedals.", c = {
		{ "Go fast", { agility = 1, log = "Fast and wobbly. Mostly fast." } }, { "Go careful", { willpower = 1, log = "Slow and steady. No falls." } } } },
	{ id = "toy", age = { 3, 7 }, t = "The Broken Toy", x = "Your favorite toy breaks in two.", c = {
		{ "Try to fix it", { intelligence = 1, log = "Lots of tape. It worked." } }, { "Keep both halves", { sanity = 1, log = "Now you had two toys." } } } },
	{ id = "slide", age = { 3, 6 }, t = "The Tall Slide", x = "The big kids' slide is very tall.", c = {
		{ "Climb up", { willpower = 1, log = "Scary at the top. Amazing at the bottom." } }, { "Use the small one", { sanity = 1, log = "The small slide was fun too." } } } },
	{ id = "boats", age = { 4, 7 }, t = "Paper Boats", x = "You fold paper boats and race them down the gutter.", c = {
		{ "Fold a better one", { intelligence = 1, log = "Yours won. It was a very good boat." } }, { "Race the other kids", { agility = 1, log = "You ran alongside it all the way." } } } },
	{ id = "thunder", age = { 2, 6 }, t = "The Thunderstorm", x = "Thunder shakes the windows.", c = {
		{ "Count to the next boom", { intelligence = 1, log = "Five, six... BOOM. You liked counting it." } }, { "Hide under a blanket", { sanity = 1, log = "Safe under the blanket." } } } },
	{ id = "hide", age = { 3, 7 }, t = "Hide and Seek", x = "You find the best hiding spot ever.", c = {
		{ "Stay hidden", { willpower = 1, log = "Nobody found you for an hour. You won." } }, { "Jump out and shout", { charisma = 1, log = "Everyone screamed, then laughed." } } } },
	{ id = "ants", age = { 2, 5 }, t = "The Ant Line", x = "A line of ants marches across the kitchen floor.", c = {
		{ "Follow them", { intelligence = 1, log = "They lived under the back step. Mystery solved." } }, { "Give them a crumb", { luck = 1, log = "They were very busy with it." } } } },
	{ id = "bigdog", age = { 3, 6 }, t = "The Big Dog", x = "A huge dog sniffs your hand in the park.", c = {
		{ "Pat it", { willpower = 1, log = "Soft and friendly. Not scary at all." } }, { "Step back", { sanity = 1, log = "It wagged at you from far away." } } } },
	{ id = "bubbles", age = { 2, 5 }, t = "Bubble Wand", x = "You get a bubble wand.", c = {
		{ "Make giant bubbles", { willpower = 1, log = "One was as big as your head." } }, { "Chase every bubble", { agility = 1, log = "You popped a hundred." } } } },
	{ id = "pool", age = { 4, 7 }, t = "The Swimming Pool", x = "It's your first time at the pool.", c = {
		{ "Jump in", { agility = 1, log = "Splash! Armbands for the win." } }, { "Hold the side", { sanity = 1, log = "Kicking your legs was fun too." } } } },
	{ id = "dressup", age = { 3, 6 }, t = "Dress-Up Day", x = "It's dress-up day at nursery.", c = {
		{ "Go as a dragon", { charisma = 1, log = "Roar. Everyone was scared. A bit." } }, { "Go as a robot", { intelligence = 1, log = "Beep boop. Made of boxes." } } } },
	{ id = "icecream", age = { 3, 7 }, t = "The Ice Cream Drop", x = "Your ice cream falls on the ground.", c = {
		{ "Laugh it off", { willpower = 1, log = "The pigeons had a good day." } }, { "Ask for another", { charisma = 1, log = "The shop gave you one for free." } } } },
	{ id = "wall", age = { 2, 4 }, t = "Wall Art", x = "You draw a big sun on the living-room wall.", c = {
		{ "Say sorry", { charisma = 1, log = "Your family took a photo before they cleaned it." } }, { "Add a moon", { intelligence = 1, log = "Day and night. Art." } } } },
	{ id = "cat", age = { 3, 7 }, t = "The Cat on the Wall", x = "A cat sits on the same wall every day.", c = {
		{ "Name it", { charisma = 1, log = "Mr Biscuits. It ignored its name." } }, { "Bring it a snack", { luck = 1, log = "It let you pat it. Once." } } } },
	{ id = "stars", age = { 4, 7 }, t = "Counting Stars", x = "You try to count the stars from the balcony.", c = {
		{ "Keep counting", { willpower = 1, log = "You got to 212." } }, { "Make up shapes", { intelligence = 1, log = "A star shaped like a noodle bowl." } } } },
	{ id = "haircut", age = { 2, 5 }, t = "The First Haircut", x = "It's time for your first real haircut.", c = {
		{ "Sit very still", { willpower = 1, log = "Very neat. A lollipop after." } }, { "Wriggle", { agility = 1, log = "One side was shorter. For a month." } } } },
	{ id = "snack", age = { 3, 7 }, t = "Market Snacks", x = "A market stall gives you a free snack.", c = {
		{ "Say thank you", { charisma = 1, log = "You got another one next time too." } }, { "Ask how they make it", { intelligence = 1, log = "Flour, sugar and a secret." } } } },
}

-- ── the first notebook (the Journal's start): one is dealt for ages 6-8, or none, and then
-- jr_notebook (Journey_Crisis) comes at 9 (one a life: group "journal_intro")
D.JOURNAL = {
	{ id = "school", t = "A Gift from School", x = "Your teacher gives every kid a notebook. 'Write down what you want to do,' she says.", c = {
		{ "Write a list", { intelligence = 1, codex = { "lx_jr_journal" }, log = "Your first list. Your Journal starts here." } },
		{ "Draw a map instead", { luck = 1, codex = { "lx_jr_journal" }, log = "A map of things to do. Your Journal starts here." } } } },
	{ id = "shop", t = "The Spare Notebook", x = "A shopkeeper gives you a spare notebook from the back room.", c = {
		{ "Write your name", { willpower = 1, codex = { "lx_jr_journal" }, log = "Your name, very neat. Your Journal starts here." } },
		{ "Draw the shop", { charisma = 1, codex = { "lx_jr_journal" }, log = "The shopkeeper loved it. Your Journal starts here." } } } },
	{ id = "box", t = "The Empty Diary", x = "You find an empty diary in a box of old things at home.", c = {
		{ "Write in it", { intelligence = 1, codex = { "lx_jr_journal" }, log = "Page one: today. Your Journal starts here." } },
		{ "Keep it for something big", { willpower = 1, codex = { "lx_jr_journal" }, log = "You waited for something big. Your Journal starts here." } } } },
	{ id = "prize", t = "The Prize", x = "You win a quiz at school. The prize is a notebook with a gold cover.", c = {
		{ "Write the date on page one", { intelligence = 1, codex = { "lx_jr_journal" }, log = "The day you won. Your Journal starts here." } },
		{ "Show everyone", { charisma = 1, codex = { "lx_jr_journal" }, log = "Then you wrote in it. Your Journal starts here." } } } },
	{ id = "swap", t = "The Swap", x = "A friend swaps you a notebook for your best marble.", c = {
		{ "Fill it with plans", { willpower = 1, codex = { "lx_jr_journal" }, log = "Big plans, small writing. Your Journal starts here." } },
		{ "Fill it with drawings", { luck = 1, codex = { "lx_jr_journal" }, log = "Drawings of everything. Your Journal starts here." } } } },
	{ id = "tv", gates = true, t = "Every Hunter Keeps One", x = "A Hunter on TV says every Hunter keeps a notebook. You start one that night.", c = {
		{ "Write down your dreams", { willpower = 1, codex = { "lx_jr_journal" }, log = "A long list. Your Journal starts here." } },
		{ "Write down Gate news", { intelligence = 1, codex = { "lx_jr_journal" }, log = "Every Gate in the news. Your Journal starts here." } } } },
}

-- ── the world's twists ─────────────────────────────────────────────────────────────────────
-- slot (gates, place, guilds, society, mana, weather): one twist per slot a life. gate: about the Gates (its cards wait for them). window:
-- lasts ten years of this life. mode: how the Gate world leans while it holds (HunterWorld
-- mode fields: localGates, red, double; awaken: the chance to awaken). guild: "war" | "rise" |
-- "fall" (Guilds.claim leans). city: "home" | "away". news: lines for the news.
-- kid: a card at 6-15; grown: a card at 16-60. Names with {vw...} tokens are filled per life.
D.TWISTS = {
	{ id = "storm", slot = "gates", gate = true, window = true, name = "Gate Storm Years", text = "Ten years with more Gates than ever.",
		mode = { localGates = 1.6, red = 1.3, awaken = 1.15 },
		news = { "Gate numbers hit a new high this year.", "The Gate storm goes on. Shelters stay open all night." },
		kid = { "Sirens Again", "The Gate siren rings for the third time this week. School sends everyone home early.", {
			{ "Walk the little ones home", { charisma = 1, log = "Every one of them got home safe." } },
			{ "Watch the sky", { willpower = 1, log = "No Gate near you. This time." } } } },
		grown = { "The Storm Years", "Gates open every week now. Everyone knows someone who had to move.", {
			{ "Help a family move", { strength = 1, log = "Boxes all day. They gave you dinner." } },
			{ "Stock up the house", { intelligence = 1, log = "Water, torches, a radio. Ready." } } } } },
	{ id = "quiet", slot = "gates", gate = true, window = true, name = "Quiet Years", text = "Ten calm years with few Gates.",
		mode = { localGates = 0.5, red = 0.6 },
		news = { "Fewest Gates in years, the Association says.", "Another quiet year. Some guilds cut their teams." },
		kid = { "A Calm Summer", "No sirens all summer. The shelter is used for table tennis now.", {
			{ "Join a game", { agility = 1, log = "You got good at table tennis." } },
			{ "Read in the cool shelter", { intelligence = 1, log = "The coolest reading room in town." } } } },
		grown = { "Too Quiet?", "Some say the quiet years make people careless.", {
			{ "Stay ready", { willpower = 1, log = "Ready, just in case." } },
			{ "Enjoy the calm", { sanity = 2, log = "A calm year is a gift." } } } } },
	{ id = "red", slot = "gates", gate = true, name = "Red Gate Season", text = "Red Gates come more often here.",
		mode = { red = 3, double = 1.6 },
		news = { "Another Red Gate this year. Experts are worried.", "The Association trains more teams for Red Gates." },
		kid = { "The Red Warning", "Your teacher explains Red Gates: once inside, you can't leave until it's cleared.", {
			{ "Ask how to stay safe", { intelligence = 1, log = "Stay away. Tell a grown-up. Easy rules." } },
			{ "Remember the color", { willpower = 1, log = "Red means stay away. You never forgot." } } } },
		grown = { "Red Gate Drill", "The city runs a Red Gate drill. Everyone practices staying put.", {
			{ "Join the drill", { willpower = 1, log = "Calm and quiet. Everyone did well." } },
			{ "Help run it", { charisma = 1, log = "You handed out water and kept people calm." } } } } },
	{ id = "boom_home", slot = "place", gate = true, city = "home", name = "{vwCity} Is Booming", text = "Your city grows fast: more Gates, more jobs.",
		mode = { localGates = 1.25 },
		news = { "{vwCity} grows faster than any city this year.", "New guild offices open across {vwCity}." },
		kid = { "Cranes Everywhere", "New towers go up all over {vwCity}. You count the cranes from your window.", {
			{ "Count them all", { intelligence = 1, log = "Seventeen cranes. A record." } },
			{ "Wave at the drivers", { charisma = 1, log = "One waved back from very high up." } } } },
		grown = { "The New Jobs", "Guild offices in {vwCity} hire anyone who can carry a box.", {
			{ "Take a shift", { money = 1, strength = 1, log = "Hard work, fair pay." } },
			{ "Study for a better job", { intelligence = 1, log = "The boom won't last. Skills will." } } } } },
	{ id = "boom_away", slot = "place", city = "away", name = "{vwCity} Is Booming", text = "Everyone talks about moving there.",
		news = { "{vwCity} is the fastest-growing city this year.", "Trains to {vwCity} are full every morning." },
		kid = { "Moving Talk", "Half your class says they're moving to {vwCity}.", {
			{ "Ask what it's like", { intelligence = 1, log = "Big, busy and shiny, they said." } },
			{ "Say you'll stay", { sanity = 1, log = "Home is home." } } } },
		grown = { "A Letter from {vwCity}", "A friend in {vwCity} writes that there's work for everyone.", {
			{ "Think about it", { intelligence = 1, log = "You kept the letter in a drawer, just in case." } },
			{ "Write back with news", { charisma = 1, log = "Two long letters a year, after that." } } } } },
	{ id = "feud", slot = "guilds", gate = true, guild = "war", name = "{vwGuildA} vs {vwGuildB}", text = "{vwGuildA} and {vwGuildB} feud for years.",
		news = { "{vwGuildA} and {vwGuildB} clash over Gate rights again.", "{vwGuildB} outbids {vwGuildA} for a big Gate." },
		kid = { "Two Logos", "Kids at school wear {vwGuildA} shirts or {vwGuildB} shirts. You have to pick.", {
			{ "Pick {vwGuildA}", { charisma = 1, log = "Team {vwGuildA}. Loudly." } },
			{ "Pick neither", { willpower = 1, log = "Team nobody. Calm and happy." } } } },
		grown = { "The Feud", "{vwGuildA} and {vwGuildB} bid for the same Gates all year. The news loves it.", {
			{ "Follow the story", { intelligence = 1, log = "You learned a lot about guilds." } },
			{ "Ignore it", { sanity = 1, log = "Guild news, every night. You switched it off." } } } } },
	{ id = "rising", slot = "guilds", gate = true, guild = "rise", name = "{vwGuild} Rising", text = "{vwGuild} rises fast in this world.",
		news = { "{vwGuild} signs its biggest raid deal yet.", "{vwGuild} opens three new offices." },
		kid = { "The Poster", "{vwGuild}'s poster is on every bus stop.", {
			{ "Take one home", { luck = 1, log = "It hung over your bed for years." } },
			{ "Draw your own logo", { intelligence = 1, log = "Your guild. One member. You." } } } },
		grown = { "Rising Fast", "{vwGuild} opens a new office near you.", {
			{ "Go to the open day", { charisma = 1, log = "Free pens and a long talk about raids." } },
			{ "Read about them", { intelligence = 1, log = "Fast, careful, and hiring." } } } } },
	{ id = "falling", slot = "guilds", gate = true, guild = "fall", name = "{vwGuild} Falling", text = "{vwGuild} has hard years ahead.",
		news = { "{vwGuild} loses another big contract.", "{vwGuild} sells its old training hall." },
		kid = { "Empty Office", "{vwGuild}'s big office is half empty now. The sign is missing a letter.", {
			{ "Wonder why", { intelligence = 1, log = "Guilds rise and fall, your family said." } },
			{ "Look at the old trophies", { willpower = 1, log = "Dusty, but still shiny." } } } },
		grown = { "Hard Times", "{vwGuild} sells off its old gear. The sale is open to anyone.", {
			{ "Have a look", { luck = 1, log = "A good bag for a low price." } },
			{ "Leave it", { sanity = 1, log = "It felt sad to watch." } } } } },
	{ id = "reform", slot = "society", gate = true, window = true, name = "Association Reform", text = "The Association changes its rules.",
		news = { "The Association announces new safety rules for raids.", "New license rules start this year." },
		kid = { "New Rules on TV", "The news is all about new Association rules. Your family talks about it at dinner.", {
			{ "Ask what changed", { intelligence = 1, log = "More checks. More safety." } },
			{ "Change the channel", { sanity = 1, log = "Cartoons. Much better." } } } },
		grown = { "The New Forms", "The Association's new forms are twelve pages long.", {
			{ "Read every page", { intelligence = 1, log = "Page nine had the important bit." } },
			{ "Help a neighbor fill them in", { charisma = 1, log = "They were very grateful." } } } } },
	{ id = "festival", slot = "society", gate = true, name = "Hunter Festival", text = "Your city holds a Hunter festival every year.",
		news = { "The Hunter Festival fills the streets again.", "Record crowds at this year's Hunter Festival." },
		kid = { "Festival Night", "The Hunter Festival is on: lights, food stalls and fireworks.", {
			{ "Watch the fireworks", { sanity = 2, log = "The sky lit up blue and gold." } },
			{ "Try every stall", { charisma = 1, log = "You tried nine. Then you felt full." } } } },
		grown = { "A Festival Stall", "You could run a stall at this year's Hunter Festival.", {
			{ "Sell snacks", { money = 1, log = "Sold out by eight." } },
			{ "Just enjoy it", { sanity = 2, log = "Lights, music, friends." } } } } },
	{ id = "blackouts", slot = "society", window = true, name = "Power Cut Years", text = "Power cuts are common for years.",
		news = { "More power cuts across the country this year.", "The power grid gets a big repair plan." },
		kid = { "Candles Again", "Another power cut. Your family lights candles and plays cards.", {
			{ "Play along", { charisma = 1, log = "You won three games." } },
			{ "Make shadow puppets", { intelligence = 1, log = "A rabbit, a dog, and a very bad dragon." } } } },
		grown = { "The Generator", "Your block buys a shared generator. Someone has to run it.", {
			{ "Learn to run it", { intelligence = 1, log = "The block's lights stayed on." } },
			{ "Carry the fuel cans", { strength = 1, log = "Heavy work, happy neighbors." } } } } },
	{ id = "stoneboom", slot = "mana", gate = true, name = "Mana Stone Boom", text = "Mana stones sell high in this world.",
		news = { "Mana stone prices reach a new high.", "Factories race to use more mana stones." },
		kid = { "Shiny Stones", "Kids trade glass beads and pretend they're mana stones.", {
			{ "Trade smart", { intelligence = 1, log = "You ended with the shiniest bead in school." } },
			{ "Give yours away", { charisma = 1, log = "A little kid was very happy." } } } },
		grown = { "Stone Prices", "Mana stone prices are on every news screen.", {
			{ "Save up", { money = 1, log = "A small pile, growing." } },
			{ "Learn how it works", { intelligence = 1, log = "Supply, demand and Gates." } } } } },
	{ id = "wave", slot = "mana", gate = true, window = true, name = "Awakening Wave", text = "More people awaken than ever.",
		mode = { awaken = 1.7 },
		news = { "More awakenings this year than any year before.", "Awakening tests are booked for months." },
		kid = { "Another Awakening", "A kid from the next school awakened. Everyone wants to see.", {
			{ "Go and look", { charisma = 1, log = "They looked normal. Just very surprised." } },
			{ "Wonder about yourself", { willpower = 1, log = "Maybe one day. Maybe not." } } } },
		grown = { "The Queue", "The awakening test queue goes round the block.", {
			{ "Bring people water", { charisma = 1, log = "Everyone in line knew you by noon." } },
			{ "Read the news about it", { intelligence = 1, log = "Nobody knows why it's happening." } } } } },
	{ id = "few", slot = "mana", gate = true, name = "Few Awakenings", text = "Very few people awaken here.",
		mode = { awaken = 0.55 },
		news = { "Awakenings fall again this year.", "Guilds fight to hire the few new Hunters." },
		kid = { "Nobody New", "Nobody at your school has awakened. Not one.", {
			{ "Shrug", { sanity = 1, log = "Normal kids, normal school." } },
			{ "Read about Hunters", { intelligence = 1, log = "A whole shelf of Hunter books." } } } },
		grown = { "Every Hunter Counts", "With so few Hunters, every one is famous here.", {
			{ "Learn their names", { intelligence = 1, log = "You knew them all." } },
			{ "Thank one", { charisma = 1, log = "They seemed surprised. And happy." } } } } },
	{ id = "double", slot = "gates", gate = true, name = "Hidden Rooms", text = "Some Gates hide a second dungeon.",
		mode = { double = 3 },
		news = { "A Gate hid a second dungeon again, the Association says.", "Teams now check every Gate twice." },
		kid = { "The Secret Room", "A Hunter on TV says some Gates hide a second room inside.", {
			{ "Ask how they find it", { intelligence = 1, log = "Look twice, they said. Then look again." } },
			{ "Draw a secret room", { luck = 1, log = "Your map had three secret rooms." } } } },
		grown = { "Check Twice", "The Association asks every team to check Gates twice now.", {
			{ "Read the new guide", { intelligence = 1, log = "Short and clear. Good." } },
			{ "Tell a Hunter you know", { charisma = 1, log = "They said thanks. They hadn't seen it." } } } } },
	{ id = "calm_home", slot = "place", gate = true, city = "home", name = "Calm {vwCity}", text = "Few Gates open in your city.",
		mode = { localGates = 0.65 },
		news = { "{vwCity} has the fewest Gates in the country again.", "Families move to calm {vwCity}." },
		kid = { "No Sirens Here", "Cousins from far away visit. They can't believe how calm {vwCity} is.", {
			{ "Show them the park", { charisma = 1, log = "They wanted to stay forever." } },
			{ "Show them the shelter", { intelligence = 1, log = "Clean, quiet and never used." } } } },
		grown = { "Moving In", "New families move into {vwCity} every week.", {
			{ "Welcome a new family", { charisma = 1, log = "They brought you a plant." } },
			{ "Help at the school", { willpower = 1, log = "New kids, new friends." } } } } },
	{ id = "new_line", slot = "place", city = "home", name = "{vwCity} Gets a Train", text = "A new train line crosses your city.",
		news = { "The new {vwCity} train line opens this year.", "The {vwCity} train is full every morning." },
		kid = { "The First Ride", "The new train opens. Kids ride free on the first day.", {
			{ "Ride to the end", { luck = 1, log = "You saw the whole city from the window." } },
			{ "Sit at the front", { agility = 1, log = "You waved at every station." } } } },
		grown = { "The Long Line", "The new train goes all the way across {vwCity}.", {
			{ "Take a job across town", { money = 1, log = "A longer trip, better pay." } },
			{ "Ride it to the end", { sanity = 2, log = "A quiet day out." } } } } },
	{ id = "sports", slot = "guilds", gate = true, name = "Guild Sports Day", text = "Guilds race each other every year.",
		news = { "Guild Sports Day fills the stadium again.", "A small guild wins Guild Sports Day." },
		kid = { "Sports Day", "Guild Hunters race at the stadium. You watch from the top seats.", {
			{ "Cheer the loudest", { charisma = 1, log = "Your voice was gone by night." } },
			{ "Watch how they run", { agility = 1, log = "You ran home the same way." } } } },
		grown = { "The Fun Run", "Guild Sports Day has a fun run for everyone this year.", {
			{ "Run it", { agility = 1, log = "You finished. That's what counts." } },
			{ "Hand out water", { charisma = 1, log = "A thousand thank-yous." } } } } },
	{ id = "museum", slot = "society", gate = true, name = "The Gate Museum", text = "A museum about Gates opens.",
		news = { "The Gate Museum opens its doors.", "Record visitors at the Gate Museum this year." },
		kid = { "School Trip", "Your class visits the Gate Museum. A real mana stone sits behind glass.", {
			{ "Stare at the stone", { willpower = 1, log = "It glowed a little. Or you thought it did." } },
			{ "Read every sign", { intelligence = 1, log = "The guide said you asked the best questions." } } } },
		grown = { "Museum Helper", "The Gate Museum needs weekend helpers.", {
			{ "Sign up", { charisma = 1, log = "You gave tours every Sunday." } },
			{ "Just visit", { intelligence = 1, log = "A new room opened. You saw it first." } } } } },
	{ id = "hunter_tv", slot = "society", gate = true, name = "Hunter TV Craze", text = "Hunter shows are on every channel.",
		news = { "A Hunter show is the most watched show this year.", "Hunter TV gets a new season." },
		kid = { "Hunter Show Night", "Everyone watches the new Hunter show. Your class talks about nothing else.", {
			{ "Watch it too", { charisma = 1, log = "Now you can join every chat." } },
			{ "Make your own show", { intelligence = 1, log = "Starring you and a cardboard sword." } } } },
		grown = { "On Camera", "A Hunter show films on your street.", {
			{ "Watch them film", { luck = 1, log = "You're in the back of one scene." } },
			{ "Bring the crew tea", { charisma = 1, log = "The crew loved you." } } } } },
	{ id = "mana_lamps", slot = "mana", gate = true, name = "Blue Street Lights", text = "Mana lamps light the streets.",
		news = { "More streets switch to mana lamps.", "Mana lamps cut power bills, the city says." },
		kid = { "Blue Lights", "The new mana lamps make the streets glow blue at night.", {
			{ "Walk under every one", { sanity = 1, log = "Blue, blue, blue, all the way home." } },
			{ "Ask how they work", { intelligence = 1, log = "A tiny mana stone in each one." } } } },
		grown = { "Lamp Work", "The city hires people to fit mana lamps.", {
			{ "Take the job", { money = 1, strength = 1, log = "Up the ladder, down the ladder." } },
			{ "Read about it", { intelligence = 1, log = "Stones, wires and a lot of blue." } } } } },
	{ id = "snow", slot = "weather", window = true, name = "Snowy Winters", text = "Ten winters of deep snow.",
		news = { "The biggest snow in years.", "Schools close for snow again." },
		kid = { "Snow Day", "Snow up to your knees. School is closed.", {
			{ "Build a snow Hunter", { intelligence = 1, log = "It had a stick sword and a stone badge." } },
			{ "Sled down the hill", { agility = 1, log = "Fast, cold and the best day." } } } },
		grown = { "Shovel Duty", "Snow blocks the street again.", {
			{ "Clear the old folks' steps", { strength = 1, charisma = 1, log = "Hot tea in every house." } },
			{ "Stay in and read", { intelligence = 1, log = "A warm book, a cold window." } } } } },
	{ id = "heat", slot = "weather", window = true, name = "Hot Summers", text = "Ten long, hot summers.",
		news = { "The hottest summer on record.", "Cool rooms open across the country." },
		kid = { "Too Hot", "It's too hot to sleep. The whole street sits outside at night.", {
			{ "Count the stars", { willpower = 1, log = "You lost count at ninety." } },
			{ "Play with the hose", { agility = 1, log = "Everyone got wet. Nobody minded." } } } },
		grown = { "The Cool Room", "The library stays open late as a cool room.", {
			{ "Help run it", { charisma = 1, log = "Fans, water and quiet." } },
			{ "Bring a neighbor", { sanity = 1, log = "They stayed until it closed." } } } } },
	{ id = "rain", slot = "weather", window = true, name = "Rainy Years", text = "Ten years of heavy rain.",
		news = { "Record rain again this year.", "New drains are built across the country." },
		kid = { "Puddle Week", "It rains all week. The puddles are huge.", {
			{ "Jump in every one", { agility = 1, log = "Wet socks, big grin." } },
			{ "Sail paper boats", { intelligence = 1, log = "One boat made it all the way down the street." } } } },
		grown = { "Sandbags", "The river is high. The street fills sandbags.", {
			{ "Carry sandbags", { strength = 1, log = "The water stayed out." } },
			{ "Bring hot soup", { charisma = 1, log = "A long, wet, kind day." } } } } },
}

-- ── made people: a life's own cast ─────────────────────────────────────────────────────────
-- kind: the relation kind. meet: the ages they turn up. age: how much older than you.
-- intros: five ways to meet them ({who} is their name). Meeting them adds them to your people.
D.PEOPLE = {
	pal = { kind = "friend", token = "vpPal", meet = { 4, 8 }, age = { -1, 1 }, bond = { 60, 45 }, intros = {
		{ "The Sandpit Friend", "A kid named {who} shares a bucket with you. Then a spade. Then lunch.", "Build a castle together", "Build one each" },
		{ "The Bus Seat", "{who} sits next to you on the school bus every day and talks the whole way.", "Talk back", "Just listen" },
		{ "The Lost Shoe", "{who} helps you look for your lost shoe for a whole hour.", "Share your snack with them", "Help them the next day" },
		{ "The Rainy Porch", "You and {who} wait out the rain under the same porch, and talk for an hour.", "Talk about everything", "Race to the next porch" },
		{ "The Same Dragon", "{who} draws the exact same dragon as you, on the same day.", "Draw one together", "Swap drawings" } } },
	rival = { kind = "rival", token = "vpRival", meet = { 8, 13 }, age = { -1, 1 }, bond = { 40, 30 }, intros = {
		{ "The Race", "{who} beats you in the school race by one step, then laughs.", "Ask for a rematch", "Shrug it off" },
		{ "Top of the Class", "{who} gets one more point than you on every test.", "Study harder", "Ask how they do it" },
		{ "The Same Seat", "{who} wants the same seat as you every single day.", "Get there first", "Let them have it" },
		{ "The Spelling Bee", "{who} spells one more word than you at the school spelling bee.", "Train for next year", "Clap for them" },
		{ "Kick-Ups", "{who} can do forty kick-ups with a football. You can do thirty-nine.", "Practice every day", "Challenge them to a race" } } },
	mentor = { kind = "mentor", token = "vpMentor", meet = { 11, 17 }, age = { 20, 40 }, bond = { 55, 45 }, intros = {
		{ "The Coach", "{who}, a coach at the sports hall, watches you train. 'Again,' they say.", "Do it again", "Ask what you did wrong" },
		{ "The Corner Shop", "{who} runs the corner shop and teaches you to count change fast.", "Learn every trick", "Help out in the shop" },
		{ "The Old Teacher", "{who}, a retired teacher, lends you a new book every week.", "Read them all", "Ask for stories instead" },
		{ "The Bike Fixer", "{who} fixes bikes on the corner and lets you hand over the tools.", "Learn every tool", "Ask to fix one yourself" },
		{ "The Swim Coach", "{who} runs the swim club and spots you at the pool.", "Join the club", "Ask for one tip" } } },
	neighbor = { kind = "acquaintance", token = "vpNeighbor", meet = { 3, 8 }, age = { 15, 50 }, bond = { 50, 40 }, intros = {
		{ "Next Door", "{who} from next door waters the plants and says hello every morning.", "Say hello back", "Help water the plants" },
		{ "Downstairs", "{who} downstairs bangs on the ceiling when you jump. Then gives you sweets.", "Say sorry", "Jump more softly" },
		{ "The Dog Walker", "{who} walks three dogs at once past your door.", "Ask to help", "Count the dogs" },
		{ "The Rose Gate", "{who} grows roses by the gate, and has a name for every one.", "Learn the names", "Help pull weeds" },
		{ "The Night Baker", "{who} upstairs bakes at night. The whole stairwell smells of bread.", "Knock and say thanks", "Sniff and smile" } } },
}
D.PEOPLE_ORDER = { "pal", "rival", "mentor", "neighbor" }
-- the stat each intro choice gives (first choice, second choice)
D.INTRO_GAINS = {
	pal = { { "charisma", "intelligence" }, { "charisma", "intelligence" }, { "sanity", "willpower" }, { "charisma", "agility" }, { "intelligence", "luck" } },
	rival = { { "agility", "sanity" }, { "intelligence", "charisma" }, { "agility", "willpower" }, { "intelligence", "charisma" }, { "agility", "strength" } },
	mentor = { { "strength", "intelligence" }, { "intelligence", "charisma" }, { "intelligence", "charisma" }, { "intelligence", "strength" }, { "agility", "willpower" } },
	neighbor = { { "charisma", "willpower" }, { "charisma", "agility" }, { "strength", "sanity" }, { "intelligence", "willpower" }, { "charisma", "sanity" } },
}

-- what they want ({who} is their name). want: the card that tells you; help / pass: the two
-- answers, each { label, what came of it, the stats it gives }; yes: how it went with your help;
-- no: how it went without you. Some goals aren't for every role (nots = roles).
D.GOALS = {
	{ id = "noodle", t = "The Noodle Plan", want = "{who} has a plan for a noodle stall. It's drawn on a napkin. The napkin has a drawing of a queue on it, and you're in the queue.",
		help = { "Sit down and do the sums", "It could work, if nobody ever ate seconds. You both decided to risk it.", "intelligence" },
		pass = { "'I'll be in the queue.'", "{who} drew you a bigger bowl.", "sanity" },
		yes = { "Opening Day", "{who}'s noodle stall opens. The first bowl is yours. You're also washing up, because it turns out nobody planned for that." },
		no = { "The New Stall", "There's a queue round the corner. {who} is at the front of it, in an apron, looking terrified and very happy." } },
	{ id = "marathon", t = "The Long Run", want = "{who} is going to run a marathon. {who} gets out of breath on the stairs. 'So I'll need somebody slow to train with,' they say, and look at you.",
		help = { "Buy shoes. Regret it.", "Two streets, on the first day. You both lay on the pavement and a dog came to check.", "agility" },
		pass = { "Offer to hold the water", "You're in charge of oranges. It's a serious job. There's a hat.", "charisma" },
		yes = { "The Finish Line", "{who} comes in second to last. You're last. It took you the whole day, and you've never been so proud of anybody." },
		no = { "The Medal", "{who} wears the medal to the shops for a week. Nobody asks. On the eighth day, you ask." } },
	{ id = "comic", t = "The Cat Comic", want = "{who} is drawing a comic about a cat who closes doors that monsters come out of. The cat needs a partner. 'Something useless,' says {who}. 'Like you.'",
		help = { "Pose for it", "You held one arm up for an hour. In the picture, you're a duck.", "sanity" },
		pass = { "'I'm a person, thanks.'", "{who} wrote that down and gave it to the duck.", "willpower" },
		yes = { "Issue One", "Forty copies, stapled by hand, all sold. A kid on the bus is reading it. She gets to the duck and laughs out loud." },
		no = { "In the Window", "{who}'s comic is in the bookshop window. The duck looks a lot like somebody." } },
	{ id = "robot", t = "The Tea Robot", want = "{who} is building a robot that makes tea. So far it has made a hole in the wall. 'It wants to,' says {who}. 'You can tell.'",
		help = { "Hold the torch", "At two in the morning, it lifted a cup. You didn't breathe. It put the cup down again. You both screamed.", "intelligence" },
		pass = { "Make {who} some tea", "The robot watched you do it. It felt a bit unkind.", "charisma" },
		yes = { "It Works!", "The robot makes tea. It's cold and there's a screw in it. It's the best cup you've ever had." },
		no = { "The Robot", "{who} finished it alone. It mostly spins. When you come in, it holds out a cup." } },
	{ id = "band", t = "The Band Plan", want = "{who} is starting a band. They've got a name, a poster and a list of songs. They haven't got anybody who can play anything.",
		help = { "Learn the tambourine", "It's harder than it looks. You practiced on a bus. You won't be doing that again.", "agility" },
		pass = { "Put up the posters", "Every lamp post in {district}. Two people rang. One of them wanted his lamp post back.", "charisma" },
		yes = { "First Show", "Eleven people come. You drop the tambourine in the quiet bit, and it's the only part they clap." },
		no = { "Sunday, in the Park", "{who}'s band is playing by the pond. They aren't good. They're so happy that nobody moves." } },
	{ id = "pumpkin", t = "The Pumpkin Plan", want = "{who} is growing a pumpkin for the {district} show. It lives on the balcony. It has a name, a blanket and a bedtime.",
		help = { "Babysit the pumpkin", "You read to it. It had grown by the morning. You've never told anybody that you read to it.", "luck" },
		pass = { "Ask how it's going, every day", "{who} sends you a photo each evening. You've got sixty photos of one pumpkin.", "sanity" },
		yes = { "Second Prize", "It takes four of you to carry it. It wins second prize. First prize goes to a leek, and {who} will never get over it." },
		no = { "The Leek", "{who} came second, to a leek. They tell you about the leek for an hour. You say all the right things about the leek." } },
	{ id = "swim", t = "The Deep End", want = "{who} can't swim. They've told everyone they can. The class trip is to a lake, in June. They're telling you because you've never once told a secret.",
		help = { "Teach them, before anyone's up", "Six in the morning, every Tuesday. {who} holds the side and says very rude things to the water.", "strength" },
		pass = { "'Tell them. I'll stand next to you.'", "They did. It turned out that half the class couldn't either.", "charisma" },
		yes = { "Across the Pool", "One whole length. {who} gets to the other side, holds on, and looks back at you as if you were the one who'd moved." },
		no = { "The Swimmer", "{who} learned on their own. They dive in now, showing off. They always look round to see if you saw." } },
	{ id = "walk", t = "The Long Walk", want = "{who} wants to walk down every single street in {district}, and color each one in on a map. There are eight hundred and six. They've done four.",
		help = { "Bring your own pen", "You do Sundays. You've met nineteen cats and a man who sells one kind of nail.", "agility" },
		pass = { "Give them good socks", "'These are the best thing anyone's ever given me,' said {who}, on street two hundred.", "charisma" },
		yes = { "The Last Street", "It's a very short one, behind a bakery. You both slow down so that it'll last. Then you color it in together." },
		no = { "Eight Hundred and Six", "{who} has the map on the wall, all colored in. One tiny street is left white. 'That's yours,' they say. 'Whenever.'" } },
	{ id = "teach", t = "The Teacher Plan", want = "{who} is going to be a teacher. They practice on you. You've been told off twice today, and you've got homework.", nots = { "mentor" },
		help = { "Do the homework", "You got a B. {who} wrote 'You can do better' on it. You can, too. That's what's annoying.", "intelligence" },
		pass = { "Be the bad kid at the back", "{who} needed the practice. You were very, very good at it.", "sanity" },
		yes = { "Their First Class", "{who} rings you at lunch, from a cupboard. 'One of them is exactly like you,' they whisper. 'What do I DO?'" },
		no = { "A Teacher Now", "A small child stops {who} in the street and hides behind their own mother, waving. {who} is a teacher now, all right." } },
	{ id = "cake", t = "The Cake Plan", want = "{who} is trying to bake a cake their grandmother used to make. She never wrote it down. They've got it wrong fifteen times. You've eaten all fifteen.",
		help = { "Number sixteen. Take notes.", "Too much salt. You wrote it down. You're the only person alive with a full set of notes.", "intelligence" },
		pass = { "'Please, no more cake.'", "There was one more cake. You ate it. You're only human.", "vitality" },
		yes = { "Number Thirty-One", "{who} takes one bite and puts the fork down, and can't talk. It's the one. You don't say anything either. You cut another slice." },
		no = { "The Slice", "There's a slice on your doorstep with a note. 'THIS IS IT.' It is. You can tell, and you never met her." } },
	{ id = "game", t = "The Game Plan", want = "{who} is making a video game. In it, you're a stone, and you roll. That's the whole game. 'It's about patience,' says {who}.",
		help = { "Test it for bugs", "You rolled off the edge of the world on your second go. {who} was delighted.", "intelligence" },
		pass = { "'Could the stone jump?'", "{who} didn't speak to you for a day. Then the stone could jump.", "charisma" },
		yes = { "Nine Players", "Nine people are playing it tonight, all over the world. One's been rolling for four hours. You both watch the number, and won't go to bed." },
		no = { "The Stone", "{who}'s game is on somebody's list of the hundred best small games. The stone's got a hat now." } },
	{ id = "mountain", t = "The Mountain Plan", want = "{who} has a photo of a mountain over their bed. They've got the boots. They've had the boots for three years. 'I'm waiting for the right weather,' they say.",
		help = { "Book two bus tickets", "You put them on the table. {who} looked at the tickets for a long time, and went to find the boots.", "willpower" },
		pass = { "Look at the forecast together", "It was sunny. It was sunny for weeks. Neither of you mentioned it.", "sanity" },
		yes = { "The Top", "It's cold, and there's a cloud in the way, and somebody's left a sandwich. {who} sits down on a rock and laughs until they cry." },
		no = { "The Photo", "The photo over {who}'s bed has changed. It's the same mountain. It's the view from the other end." } },
	{ id = "shop", t = "The Shop Plan", want = "{who} can mend anything. They've got a list of what they want: one small shop, one big window, one bell on the door. The rent on the small shop is not small.",
		help = { "Ask the owner yourself", "You took him his own broken radio, mended. He listened to it all through the meeting.", "charisma" },
		pass = { "Give them the bell", "It's brass. It's got nowhere to hang yet. {who} rings it in the kitchen.", "luck" },
		yes = { "Open for Business", "The bell goes, and somebody comes in with a toaster. {who} looks at you as if it were the crown jewels." },
		no = { "The Bell", "You walk past a small shop with a big window. The bell on the door is brass, and you know it." } },
	{ id = "bridges", t = "The Bridge Plan", want = "{who} wants a photo of every bridge in the country. They've got forty-one. They hate heights. 'That's why it's interesting,' they say, holding on to a lamp post.",
		help = { "Hold their coat while they lean", "You held on very tight. The photo's of the river, and your knuckles.", "strength" },
		pass = { "Send them any you see", "You've started to notice bridges. You can't stop now. There are so many.", "intelligence" },
		yes = { "The Last Bridge", "It's a plank over a ditch. {who} checked: it counts. You're both in the photo, holding on to nothing at all." },
		no = { "The Album", "{who} shows you the album. On the last page is a gap, and under it: 'the one we never went to'. 'Are you busy?' they say." } },
}

-- ── retellings: the same activity, told another way ────────────────────────────────────────
-- An activity's scene (Events/Act_*.luau) has these other tellings: the same choices and the
-- same results, a new title and opening. Variety.retell picks the telling this player met
-- least lately. Each is { title, text }; the choices are the scene's own (read at load).
D.RETELL = {
	acx_baduk = { { "Baduk in the Rain", "Rain on the park roof, and the stone tables are still full." }, { "The Long Game", "A crowd stands round one table. The old champion is winning again." }, { "First Stone", "A new board under the old tree. Who will play first?" }, { "The Quiet Table", "Only one player left at the tables. They point at the empty seat." } },
	acx_holiday = { { "New Year's Day", "Coats in a pile by the door. The new year starts today." }, { "A Full Table", "Three generations, one small flat, and soup on the stove." }, { "The Big Clean", "The house is clean for the new year. Now the fun part." }, { "Kites and Soup", "Wind outside, soup inside, and the whole family home." } },
	acx_shelter = { { "Night at the Shelter", "The shelter is full tonight. A Gate broke near the river." }, { "Shelter Morning", "Breakfast for sixty in the shelter hall. Many hands needed." }, { "Blankets and Tea", "The shelter needs hands. The kettle is already on." }, { "Full House", "Every cot is taken tonight. Kids are wide awake." } },
	acx_5k = { { "Race Morning", "Cold air, a crowd at the start line, and a whistle." }, { "The Fun Run", "Half the runners are in costumes. You have a number on." }, { "Number Pinned On", "Your shoes are tied twice. The start line is busy." }, { "The Hill Course", "This year's race has a hill in the middle. Everyone groans." } },
	acx_stream = { { "Stream Night", "The light is on. Thirty viewers tonight. A new record." }, { "Live Again", "Camera on. Someone in the chat asked for you by name." }, { "Camera Check", "New lamp, old chair. The chat says hello." }, { "Late Stream", "A late stream. A few night owls drop in." } },
	acx_cook = { { "Dinner Is On You", "Everyone is out, and dinner is up to you." }, { "The Recipe Card", "An old recipe card in neat writing. Time to try it." }, { "Empty Fridge", "Three eggs, one onion and a lot of ideas." }, { "Cooking for Guests", "Guests at six. The kitchen is yours." } },
	acx_festival = { { "Festival Vote", "Your class votes on its festival idea. It's a tie." }, { "One Room, One Idea", "The festival is in two weeks. Your class still has no plan." } },
	acx_gametourney = { { "The Final Round", "Two teams left. Yours is one of them." }, { "Bracket Night", "Your name is on the bracket. The first match starts now." }, { "Match Point", "One more win and you're in the final." }, { "Headset On", "The headset is on. The countdown starts." } },
	acx_comic = { { "New Chapter", "The next chapter is done. Your finger is on the post button." }, { "The Readers", "Your comic has readers now. Real ones." }, { "Page One Again", "A fresh page and a new idea for the story." }, { "The Cliffhanger", "Last week's chapter ended on a big moment. Readers are waiting." } },
	acx_sciencefair = { { "Fair Day", "Tables in rows, posters on boards, and a judge with a clipboard." }, { "The Project", "The science fair is next month. You need an idea." } },
	acx_screening = { { "Scanner Day", "The whole class lines up. The scanner beeps for everyone." }, { "The Mana Check", "A school nurse and an Association tech set up in the gym." } },
	acx_trip = { { "Two Free Days", "A long weekend, and nowhere you have to be." }, { "Pack a Bag", "The bag is by the door. The map is on the table." }, { "A Free Weekend", "No plans, a bus pass and a sunny sky." }, { "The Road Out", "The city gets smaller in the window. Where to stop?" } },
	acx_drill = { { "Siren Test", "The siren test is at noon. Your building needs a helper." }, { "The Drill Again", "Another drill. Half the block forgot where the shelter is." }, { "Noon Siren", "The noon siren sounds. Doors open all down the hall." }, { "Drill Leader", "The block asks you to run this year's drill." } },
	acx_raise = { { "The Meeting", "Your boss has a free slot today. It's now or never." }, { "Asking for More", "A year of good work. Time to ask for a raise." }, { "Ten Minutes", "The boss looks up from a pile of papers. 'Ten minutes.'" }, { "Review Day", "It's review day. Your notes are ready." } },
	acx_abroad = { { "Far From Home", "A new country, and a week to see it." }, { "The Travel Week", "You land in a city where you can't read a single sign." }, { "Passport Stamp", "A fresh stamp, a new city and a map you can't read." }, { "The Night Market", "A night market in a city far from home." } },
	acx_pet_old = { { "Gray Whiskers", "Your pet has gray whiskers now, and naps all day." }, { "Slow Days", "Your old pet waits by the door, slower than before." }, { "Slow Walks", "Your pet walks slower now. You slow down too." }, { "Sunny Spot", "Your old pet has found the warmest spot in the house again." } },
	acx_sibgames = { { "Board Game Night", "{sibling} has picked the longest game in the cupboard." }, { "The Rematch", "{sibling} wants a rematch. They've been practicing." }, { "Game Night Again", "{sibling} shuffles the cards with a big grin." }, { "The Family Cup", "{sibling} made a paper trophy for tonight's winner." } },
	acx_reunion = { { "The Big Get-Together", "The whole family in one hall, and a lot of food." }, { "Cousins Everywhere", "Name tags, because nobody remembers all the cousins." }, { "The Long Table", "Every chair in the house is at one long table." }, { "Old Photos", "Someone brought a box of old photos. Everyone crowds round." } },
	acx_fieldtrip = { { "Trip Day", "The permission slips are in. Where is the bus going?" }, { "The Class Trip", "Your teacher holds up three tickets. Pick one." } },
	acx_exams = { { "Test Week", "A week of tests. Everyone is quiet." }, { "Exam Season", "Exam timetables are up on every wall." }, { "Five Days", "Five tests, five days. The timetable is on the fridge." }, { "Quiet Halls", "Exam week. Even the hallways whisper." } },
	acx_uni_apply = { { "Big Exam Day", "Pencils ready. The exam hall is silent." }, { "The Application", "The forms are due next week. Where will you aim?" } },
	acx_signing = { { "The Hunter at the Mall", "A Hunter is meeting fans at the mall today." }, { "Fan Day", "A long line, and a Hunter at the end of it." } },
	acx_petadopt = { { "Adoption Day", "The shelter has an open day. Three animals are left." }, { "A New Friend", "You've saved up for a pet. The shelter is open." }, { "The Open Pens", "The shelter has new arrivals. One looks at you." }, { "Home Visit", "You passed the home check. Now you choose." } },
	acx_jobfair = { { "Career Day", "The hall is full of booths, and everyone wants your name." }, { "The Job Hall", "A big hall of booths. Where first?" } },
	acx_sportsday = { { "The Last Events", "Two events left on sports day. Your class needs points." }, { "The Comeback", "Your class is losing. The crowd goes quiet." }, { "Points Board", "The points board is close. Every event counts now." }, { "Last Chance", "One last event. Your class looks at you." } },
	acx_busk = { { "Open Case", "Guitar out, case open, and people walking past." }, { "The Busy Square", "A sunny square, full of people. A good spot." } },
	acx_memoir = { { "Your Story", "A new notebook for your life story. Where to start?" }, { "The First Line", "The first line is the hardest. You pick up the pen." } },
	acx_shop_open = { { "The Empty Shop", "Fresh paint, empty shelves. What goes on them?" }, { "Your Own Sign", "The sign is up. The shelves are still bare." } },
	acx_forge_apply = { { "The Smith's Test", "The smith hands you a hammer. 'Why this work?'" }, { "At the Anvil", "The forge is hot. The smith waits for your answer." } },
	acx_gintern_apply = { { "The Interview", "A guild officer reads your form twice." }, { "Guild Office", "The guild's waiting room is full. Your name is called." } },
	acx_academy_exam = { { "Entrance Day", "The academy gate opens. Everyone looks nervous." }, { "The Test Hall", "A big hall, many teens, one test." } },
	acx_cafe_shift = { { "Morning Rush", "The café door keeps opening. The line keeps growing." }, { "Busy Counter", "Orders on every screen. Your apron is on." } },
	acx_cards = { { "Binder Day", "Binders out at lunch. Someone has a shiny one." }, { "Trade Table", "A trade table in the yard, and a crowd round it." } },
	acx_clerk_apply = { { "The Office", "A branch office with tall stacks of forms. The manager waves you in." }, { "Form Day", "The Association office smells of paper. Your turn." } },
	acx_council_run = { { "Speech Day", "Posters up, speech ready. The hall fills up." }, { "Vote Tomorrow", "Tomorrow the school votes. Tonight you plan." } },
}

-- ── builders (Events/Var_*.luau) ───────────────────────────────────────────────────────────
local function choices(list: any): any
	local out = {}
	for _, c in list do
		table.insert(out, { label = c[1], result = table.clone(c[2]) })
	end
	return out
end

local function withFlag(list: any, flag: string): any
	for _, c in list do
		local r = c.result
		r.setFlags = r.setFlags or {}
		table.insert(r.setFlags, flag)
	end
	return list
end

-- the life's own beginning: two cards, dealt for a year each (Variety.luau schedules them)
function D.beginningCards(): { any }
	local out = {}
	for _, b in D.BEGINNINGS do
		for i, part in { b.a, b.b } do
			table.insert(out, {
				id = "vb_" .. b.id .. "_" .. i, title = part[1], text = part[2], weight = 0, once = true, takesSlot = true,
				when = { flags = { "vb_" .. b.id } }, choices = choices(part[3]),
			})
		end
	end
	return out
end

-- inciting events and their echoes, first moments, small early things, first notebooks
function D.earlyCards(): { any }
	local out = {}
	for _, ev in D.INCITING do
		local gate = if ev.gates then { minYear = 0 } else {}
		table.insert(out, {
			id = "vi_" .. ev.id, title = ev.t, text = ev.x, weight = 0, once = true, takesSlot = true,
			when = { flags = { "vi_" .. ev.id .. "_dealt" }, minYear = gate.minYear }, choices = withFlag(choices(ev.c), "vi_" .. ev.id),
		})
		table.insert(out, {
			id = "vi_" .. ev.id .. "_echo", title = ev.echo[1], text = ev.echo[2], weight = 0, once = true, takesSlot = true,
			when = { flags = { "vi_" .. ev.id } }, choices = choices(ev.echo[3]),
		})
	end
	for _, ev in D.TEEN do
		table.insert(out, {
			id = "vn_" .. ev.id, title = ev.t, text = ev.x, weight = 0, once = true, takesSlot = true,
			when = { flags = { "vn_" .. ev.id .. "_dealt" }, minYear = if ev.gates then 0 else nil }, choices = withFlag(choices(ev.c), "vn_" .. ev.id),
		})
		table.insert(out, {
			id = "vn_" .. ev.id .. "_echo", title = ev.echo[1], text = ev.echo[2], weight = 0, once = true, takesSlot = true,
			when = { flags = { "vn_" .. ev.id } }, choices = choices(ev.echo[3]),
		})
	end
	for _, f in D.FIRST do
		table.insert(out, {
			id = "vf_" .. f.id, title = f.t, text = f.x, weight = 6, once = true, group = "first_moment",
			when = { minAge = 1, maxAge = 2 }, result = table.clone(f.r),
		})
	end
	for _, e in D.EARLY do
		table.insert(out, {
			id = "ve_" .. e.id, title = e.t, text = e.x, weight = 5, once = true,
			when = { minAge = e.age[1], maxAge = e.age[2], notDistrict = e.nots }, choices = choices(e.c),
		})
	end
	for _, j in D.JOURNAL do
		table.insert(out, {
			id = "vj_" .. j.id, title = j.t, text = j.x, weight = 0, once = true, takesSlot = true, group = "journal_intro",
			when = { flags = { "vj_" .. j.id .. "_dealt" }, minYear = if j.gates then 0 else nil }, choices = choices(j.c),
		})
	end
	return out
end

-- the world's twists: a card while young, and one grown (only in a life dealt the twist)
function D.worldCards(): { any }
	local out = {}
	for _, t in D.TWISTS do
		for _, part in { { t.kid, 6, 15, "kid" }, { t.grown, 16, 60, "grown" } } do
			local card = part[1]
			table.insert(out, {
				id = "vw_" .. t.id .. "_" .. part[4], title = card[1], text = card[2], weight = 9, once = true,
				when = {
					flags = { "vt_" .. t.id }, minAge = part[2], maxAge = part[3],
					minYear = if t.gate then 0 else nil, notFlags = if t.gate then { "world_rewritten" } else nil,
				},
				choices = choices(card[3]),
			})
		end
	end
	return out
end

-- made people: how you meet each, and their goal in three cards
function D.peopleCards(): { any }
	local out = {}
	for _, role in D.PEOPLE_ORDER do
		local p = D.PEOPLE[role]
		local who = "{" .. p.token .. "}"
		local met = "vp_" .. role .. "_met"
		for i, intro in p.intros do
			local gains = D.INTRO_GAINS[role][i]
			local function meet(bond: number, stat: string): any
				return { [stat] = 1, setFlags = { met }, addRelation = { kind = p.kind, made = role, bond = bond },
					log = "You met " .. who .. "." }
			end
			table.insert(out, {
				id = "vp_" .. role .. "_" .. i, title = intro[1], text = (string.gsub(intro[2], "{who}", who)), weight = 0, once = true, takesSlot = true,
				when = { flags = { "vp_" .. role .. "_" .. i .. "_dealt" } },
				choices = {
					{ label = intro[3], result = meet(p.bond[1], gains[1]) },
					{ label = intro[4], result = meet(p.bond[2], gains[2]) },
				},
			})
		end
		for _, g in D.GOALS do
			if not (g.nots and table.find(g.nots, role)) then
				local base = "vg_" .. role .. "_" .. g.id
				local asked = "vg_" .. role .. "_asked"
				local help = "vg_" .. role .. "_help"
				local function fill(s: string): string
					return (string.gsub(s, "{who}", who))
				end
				table.insert(out, {
					id = base .. "_1", title = g.t or "A Big Dream", text = fill(g.want), weight = 0, once = true, takesSlot = true,
					when = { flags = { met, base .. "_dealt" } },
					choices = {
						{ label = fill(g.help[1]), result = { [g.help[3]] = 1, setFlags = { asked, help }, log = fill(g.help[2]) } },
						{ label = fill(g.pass[1]), result = { [g.pass[3]] = 1, setFlags = { asked }, log = fill(g.pass[2]) } },
					},
				})
				table.insert(out, {
					id = base .. "_y", title = fill(g.yes[1]), text = fill(g.yes[2]), weight = 0, once = true, takesSlot = true,
					when = { flags = { met, asked, help, base .. "_dealt" } },
					result = { sanity = 3, charisma = 1, log = fill("You were part of it. " .. who .. " tells everybody so.") },
				})
				table.insert(out, {
					id = base .. "_n", title = fill(g.no[1]), text = fill(g.no[2]), weight = 0, once = true, takesSlot = true,
					when = { flags = { met, asked, base .. "_dealt" }, notFlags = { help } },
					result = { sanity = 1, log = "You'd nearly forgotten. They hadn't." },
				})
			end
		end
	end
	return out
end

-- other tellings of activity scenes: the scene's own choices, a new title and opening.
-- `lists` are the event lists the scenes are in, by the name of their file (Events/Act_*.luau).
local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, x in t do
		out[k] = deepCopy(x)
	end
	return out
end
-- (cards that come to nearly every life, and read the same in each: the day the first Gates opened, the war, a new
-- Hunter's first Saturday and first year. "_k" is a card's twin on the kept line: it is told the same ways)
D.RETELL.cn_first_gates = {
	{ "Blue Light on the Ceiling", "You wake up, and the ceiling is blue. So is the whole street. There's a tear in the air over the bakery, as tall as a house, and it isn't making a sound. There's a face in every window. Every phone in the building is ringing at once." },
	{ "Everybody Looked Up", "The bus stops in the middle of the road, and the driver gets out and just stands there. So does everybody else. Very high up, over the roofs, the air has come open. It's blue at the edges. Somebody's shopping rolls away down the hill, and nobody goes after it." },
	{ "Nobody Knows the Word for It", "Every screen in the house is on, and they're all showing the same thing: a hole in the sky, with blue edges, and a man in a helmet walking up to it with a stick. Nobody knows what to call it. Then somebody shouts from the street. There's one three roads from here." },
}
D.RETELL.cn_war = {
	{ "The Sky Full of Doors", "You count eleven of them from your window, and then you stop. Every one is open. What comes out walks in rows, and what walks in front of the rows can talk. Every Hunter on Earth has been called up. Everybody else has been told to find a shelter, and to stay in it." },
	{ "Every Siren at Once", "Every siren in the city goes at the same time. Then, on the radio, you can hear all the other cities. They aren't monsters this time. They're armies, and somebody is giving them orders. Hunters are to go to the front. Everybody else is to get under something, and stay there." },
}
D.RETELL.tq_wake_child = {
	{ "The Girl on the Ceiling", "There's a gym behind the Association with thick mats on the floor, and on the walls, and on the ceiling. That's for the girl who floats. Twelve of you go there on Saturday mornings, all of you awakened young. The teacher has got a whistle and two games: Tag, and Statues." },
	{ "Bring Soft Shoes", "YOUTH PROGRAM, says the letter. SATURDAYS. BRING SOFT SHOES. There's a scorch mark on one wall, and a hole in the other with a picture hung over it. 'That was Thursday's group,' says the teacher. 'We're careful.' Then she sorts you out, for Tag and for Statues." },
	{ "Everybody Here Says Sorry", "A boy sneezes, and all the lights go out. 'Sorry,' he says. It's the Association's Saturday club for awakened children, and everybody in it has got a 'sorry' like that. You haven't needed yours yet. The teacher claps her hands. 'Tag on this side. Statues on that.'" },
}
D.RETELL.tq_year_1 = {
	{ "Mangil Ryu's Whistle", "One year on the license means one morning in the refresher yard. Mangil Ryu runs it. He used to be a B-rank, he's got a bad shoulder, and he blows his whistle at pigeons. 'You get one habit from me,' he says. 'One. People who want two go home with none. Pick.'" },
	{ "First-Years, in the Rain", "It's raining on the refresher yard, and nobody has been told to go in. Twenty first-years stand in a row. Old Mangil Ryu walks along it with his whistle, and stops at you. 'You're still here,' he says. 'So one thing's working. Let's make it two. Which?'" },
}
for _, id in { "tq_wake_child", "tq_year_1" } do
	D.RETELL[id .. "_k"] = D.RETELL[id]
end

function D.retellCards(lists: { [string]: any }): { any }
	local byId, from = {}, {}
	for name, list in lists do
		for _, e in list do
			if type(e) == "table" and type(e.id) == "string" then
				byId[e.id], from[e.id] = e, name
			end
		end
	end
	local out = {}
	for id, tellings in D.RETELL do
		local e = byId[id]
		if e then
			for i, tell in tellings do
				local copy = deepCopy(e)
				copy.id = id .. "_r" .. i
				copy.title = tell[1]
				copy.text = tell[2] .. (string.match(tostring(e.text), " %(non%-canon%)$") or "")
				copy.weight = 0
				copy.source = from[id] -- (told another way it's still about the family, if it was)
				copy.always = nil -- (it comes in the first one's place, not next to it)
				copy.scene, copy.cutscene, copy.dialogue = nil, nil, nil
				table.insert(out, copy)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

return D
