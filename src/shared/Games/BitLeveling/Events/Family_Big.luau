--[[
	THE FAMILY, on a big day (BitLeveling, ORIGINAL GAME CONTENT): the licence, the first Gate, a
	better letter, a crown, a first home, a bad loss. Who comes, who stays away, and why. One of these
	comes the year after the day itself (Family.year), by how things are at home.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local PARENTS = { "mother", "father", "parent", "guardian" }
local GROWN = { "mother", "father", "parent", "guardian", "grandparent", "partner" }

return {
	-- ── the night before Rank Day ──
	card("fyb_lunches", { day = "eve", kinds = PARENTS, bond = { 40, 100 }, w = 5 }, "home", "Two Lunches", "It's the night before Rank Day. {fy} is making two lunches. 'This one's for if you get a good letter,' says {fy}. 'This one's for if you don't.' You look in both boxes. It's the same lunch.", {
		{ "Take the good-letter lunch", "You ate it in the queue. Egg, rice, one plum. You'd have known it anywhere.", { willpower = 2, bond = 4, mem = "You took the good-letter lunch, very calmly." } },
		{ "Take the other one", "'Just in case,' you said. {fy} laughed till a lid came off. You weren't half as scared after that.", { sanity = 4, bond = 6, mem = "You took the other lunch, and made them laugh." } },
		{ "'Now make one for you.'", "There were three boxes in the end. {fy} ate standing up, at six, by the window, with the light off.", { charisma = 2, bond = 9, mem = "You asked where their lunch was." } },
	}),
	card("fyb_polish", { day = "eve", kinds = { "mother", "father", "parent", "guardian", "grandparent" }, bond = { 30, 100 } }, "home", "The Man Next To The Orb", "Rank Day's tomorrow. It's nearly midnight, and there's a light on in the kitchen. {fy} is polishing your shoes. 'It's an orb,' you say. 'It doesn't look at your shoes.' 'No,' says {fy}, and breathes on the left one. 'But the man next to it does.'", {
		{ "Sit down and do the other one", "Yours came out nearly as well. In the morning you couldn't tell which was which. {fy} could.", { bond = 7, willpower = 1, mem = "You polished one shoe each, at midnight." } },
		{ "'What if it's a bad letter?'", "'Then you'll have a bad letter,' said {fy}, 'and good shoes.' {fy} held one up to the lamp. There was a small, worried face in it. It was yours, and it had to laugh.", { sanity = 5, bond = 5, mem = "You saw your own face in a shoe, and laughed." } },
		{ "Put {fy}'s next to them", "{fy} looked at the four shoes in a row. 'Nobody'll be looking at mine,' said {fy}. {fy} did them, though. You both squeaked all the way there.", { bond = 9, home = 2, mem = "You put their shoes next to yours." } },
	}),
	card("fyb_bowl", { day = "eve", kinds = { "sibling" }, their = { 6, 22 }, bond = { 30, 100 }, two = true, w = 7 }, "home", "The Goldfish Is In The Jug", "Rank Day's tomorrow. {fy} has turned the goldfish bowl upside down on the table, with a torch in it. The goldfish is in the jug. 'Put your hand on it,' says {fy}. 'Then you'll have done it once.'", {
		{ "Put your hand on it", "{fy} pulled the torch out, looked at it, and shouted, 'S!' The goldfish jumped. Whatever they say tomorrow, somebody has shouted that about you.", { bond = 8, sanity = 3, mem = "You were an S-rank once, in the kitchen." } },
		{ "'You first.'", "{fy} got a C, and was very happy with it. Then you had to do {fy2}, and the goldfish. The goldfish got an A. 'It's the jug,' said {fy}.", { charisma = 1, bond = 6, home = 2, mem = "You gave them a C with a torch." } },
		{ "Shut your eyes and practise walking up", "You did it nine times, from the door to the table. The tenth time {fy} said, 'You can stop. That's what it looks like when you're not scared.'", { willpower = 3, bond = 4, mem = "You walked up to the goldfish bowl ten times." } },
	}),
	-- ── the licence ──
	card("fyb_licence", { day = "licence", kinds = GROWN, mood = { "close", "fine" }, two = true, special = "family" }, "hunter_office", "Behind The Yellow Line", "One more form to sign at the licence office. Nobody without a card is allowed past the yellow line. Your whole family is standing on it. {fy} has brought a flask, a folding chair, and the man from downstairs. 'We're not here,' {fy} calls out.", {
		{ "Wave", "They all waved. So did the man from downstairs, and three people who'd come about parking.", { bond = 5, all = 2, sanity = 3, mem = "You waved, in front of everybody." } },
		{ "Pretend you don't know them", "They pretended too. They were very bad at it. {fy} said in a loud voice what a nice ceiling it was, and that they'd come for the ceiling.", { charisma = 2, bond = 2, mem = "You pretended not to know them. They still laugh." } },
		{ "Hold the card up so they can read it", "'What does it say?' shouted {fy2}. {fy} said that it said your name. {fy} said it again, with the letter, all the way home.", { willpower = 2, bond = 7, mem = "You held your licence up over the line." } },
	}),
	card("fyb_blink", { day = "licence", kinds = GROWN, mood = { "close", "fine" }, special = "family" }, "hunter_office", "The Blink", "You blinked. For the next ten years your Hunter's licence says that you've got your eyes shut. {fy} is delighted. {fy} has asked the man behind the glass for a copy, a big one. Now {fy} is asking what a very big one would cost.", {
		{ "'NOT in the hall.'", "It's in the hall. It's the first thing that anybody sees. They all say the same thing. They say, 'Aah.'", { bond = 6, home = 3, mem = "Your licence is in the hall, very big, eyes shut." } },
		{ "Ask him to take it again", "You blinked again. Some people are blinkers, the man said. {fy} bought both.", { charisma = 1, bond = 4, sanity = 2, mem = "You blinked twice. They bought both." } },
		{ "Shut your eyes next to it", "Now there's a picture of you under the picture of you. {fy} took that one. It isn't straight. {fy} says it's the best one of you there is.", { bond = 9, mem = "You stood under your picture with your eyes shut." } },
	}),
	card("fyb_plates", { day = "licence", kinds = GROWN, mood = { "close", "fine" }, two = true, special = "family" }, "home", "The Good Plates", "The good plates are out. The licence goes round the table from hand to hand, like a photograph of a baby. Everybody says something nice about it. {fy2} holds it the longest. {fy2} turns it over, and looks at the back, and hasn't said anything yet.", {
		{ "'Say something.'", "'It's a good photo,' said {fy2}. Then {fy2} went out to see to the bins, for half an hour. You could hear the bins not being seen to.", { other = 6, willpower = 2, mem = "The good plates were out, and {fy2} saw to the bins." } },
		{ "Take it back. 'Who wants potatoes?'", "It went into the drawer with the string, and dinner was dinner. {fy} asked how school was, for the first time in a month. School was fine.", { all = 3, home = 4, mem = "You put the licence in the drawer, and passed the potatoes." } },
		{ "Follow {fy2} out", "{fy2} was sitting on the back step. 'It's got a place on it for who to ring,' said {fy2}. 'It's got my number on it. I just hadn't thought that somebody might.'", { other = 11, sanity = -2, mem = "You both sat on the back step for a while." } },
	}),
	card("fyb_licence_alone", { day = "licence", mood = { "cold", "alone" } }, "hunter_office", "Both Pens", "The woman at the licence desk has a space on her form. 'And who's come with you today?' She looks at the chair beside yours. You look at it too. There's a coat on it. The coat's yours.", {
		{ "'They're parking.'", "'Parking's terrible round here,' she said. She waited a good while. Then she signed on the family's line herself, very small.", { charisma = 2, sanity = 2 } },
		{ "'It's just me.'", "'Then you get both pens,' she said. You've still got them. One of them works.", { willpower = 4 } },
	}),
	-- ── the first Gate ──
	card("fyb_gate", { day = "gate", kinds = GROWN, mood = { "close", "fine" } }, "home", "A Great Deal Of Bread", "You're home from your first Gate. Nobody asks. There's a bath run, and a plate with a plate on top. {fy} is slicing bread. {fy} has sliced two loaves already, and is starting on a third, without looking up from the knife.", {
		{ "'It was fine.'", "'Good,' said {fy}, and put the knife down. You had toast for nine days. Nobody complained.", { sanity = 3, bond = 4, mem = "You came home and said it was fine." } },
		{ "Tell it, from the start", "{fy} listened to all of it. When you got to the dark part {fy} moved the bread out of the way and held on to the table.", { bond = 9, wish = true, sanity = 5, mem = "You told them all of it, even the dark part." } },
		{ "Pick up the butter, and help", "You did one side and {fy} did the other. There were forty slices. At about thirty {fy}'s shoulders came down.", { bond = 8, home = 3, meal = true, mem = "You buttered forty slices and didn't say why." } },
	}),
	card("fyb_shoes", { day = "gate", kinds = GROWN, mood = { "close", "fine" } }, "hall", "I Wasn't Going Anywhere", "It's four in the morning, and you're home from your first Gate. {fy} is sitting on the bottom stair with a coat on, and outdoor shoes, and a packed bag. 'I wasn't going anywhere,' says {fy}.", {
		{ "Look in the bag", "A torch. A rope. A flask, and enough cheese sandwiches for two. Your old school scarf. A map, with the street marked on it in pencil.", { bond = 10, sanity = 3, mem = "You found the bag: a torch, a rope, your old scarf." } },
		{ "'Where weren't you going?'", "'In,' said {fy}.", { bond = 12, sanity = -1, wish = true, mem = "You asked where they weren't going." } },
		{ "Sit down on the stair", "It's a narrow stair. You both looked at the front door for a while. 'It's a good door,' said {fy}. You ate the sandwiches there.", { bond = 8, meal = true, sanity = 3, mem = "You sat on the bottom stair till it got light." } },
	}),
	card("fyb_mat", { day = "gate", kinds = GROWN, mood = { "close", "fine" } }, "hall", "On The Mat", "You've been told to stand on the mat. You smell of something that doesn't have a name yet. {fy} is going through your pockets over a bucket, with the kitchen tongs. A tooth. A bus ticket. Another tooth.", {
		{ "'That one's a present.'", "It's a very big tooth. It's on the shelf next to the good glasses. {fy} dusts it on Fridays.", { bond = 8, luck = 1, mem = "You brought them a tooth. It gets dusted." } },
		{ "Stand still", "You'd been first through a Gate. You were hosed down in the yard like a dog, and rolled in a towel, and given soup. You stood where you were told.", { bond = 5, home = 3, body = 3, mem = "You stood still for the hose." } },
		{ "Hug {fy} anyway", "'Not in my good COAT,' said {fy}, and hugged back. That coat's never been the same. {fy} won't have it cleaned.", { bond = 10, sanity = 4, mem = "You ruined the good coat. They won't have it cleaned." } },
	}),
	card("fyb_gate_alone", { day = "gate", mood = { "cold", "alone" }, want = function(life, _, api) return api.housemate(life) == nil end }, "bus", "Two Missed Stops", "You went into a Gate, and you came out again, and there's nobody to tell. It's the last bus. There's dust in your ears. The driver looks at you in his mirror. 'Long day?' he says.", {
		{ "Tell him all of it", "He missed two stops. There was nobody else on, so nobody minded. At the end he got up and shook your hand, and then he had to sit down.", { charisma = 2, sanity = 5 } },
		{ "'Long day.'", "He turned the heating up and the radio down. He drove the last bit very smoothly, for a bus.", { willpower = 2, sanity = 2 } },
		{ "Get off early, and walk", "You walked the whole way, down the middle of the road. You weren't even tired. It was yours, all of it, and nobody asked.", { strength = 2, vitality = 2 } },
	}),
	-- ── a better letter ──
	card("fyb_rank", { day = "rank", kinds = PARENTS, mood = { "close", "fine" }, two = true, want = function(life, _, api) local n = api.DATA.rankOf(life) return n == 2 or n == 3 end }, "home", "Well Done On Your B", "There's a cake. WELL DONE ON YOUR B, it says. You didn't get a B. {fy} ordered it before the letter came, to be on the safe side. 'I'll scrape it off,' says {fy}, with a knife. 'Don't you dare,' says {fy2}.", {
		{ "Eat the B first", "You had the B, and most of the WELL. Whatever you got, it tasted of lemon.", { sanity = 5, bond = 5, all = 2, mem = "You ate the B." } },
		{ "'Leave it. I'll go and get the B.'", "It's in the freezer. It's been there since. It says WELL DONE ON YOUR B to the peas, every time somebody opens the door.", { willpower = 4, bond = 4, mem = "There's a cake in the freezer with a B on it." } },
		{ "Move the letters round with a spoon", "WELL DONE YOU, it said, by the end. There was a small heap of spare letters. {fy} ate those.", { intelligence = 2, bond = 7, mem = "You fixed the cake with a spoon." } },
	}),
	card("fyb_rank_cold", { day = "rank", mood = { "cold" }, kinds = { "mother", "father", "parent", "sibling" }, their = { 16, 90 } }, "street", "From The Woman In Number Six", "You moved up a rank, and it was in the paper, on page nine, in small letters. You didn't ring anybody. {fy} heard it from the woman in number six. Now you've got one message. 'Number six says well done,' it says.", {
		{ "'Tell number six thank you.'", "'I will,' said the next one. Then nothing. Then, at eleven at night: 'I said it first.'", { bond = 10, sanity = 3, mem = "You sent a thank-you to number six." } },
		{ "Send {fy} page nine", "You cut it out yourself, not very straight. You saw it a year later, on the fridge, under a magnet shaped like a prawn.", { bond = 13, mem = "You sent them page nine." } },
		{ "Don't answer", "You read it four times. Then you put the phone in a drawer, with the pens, and went back to work.", { willpower = 3, bond = -5, mem = "They wrote. You didn't." } },
	}),
	-- ── a bad loss ──
	card("fyb_loss", { day = "loss", kinds = { "mother", "father", "parent", "guardian", "grandparent", "partner", "sibling" }, their = { 14, 95 }, mood = { "close", "fine" }, special = "family", want = function(life) return life.fam.how ~= "let" end }, "home", "The Other Side Of The Door", "It went wrong in there. You came home and shut your door. Now it's morning, and somebody has been sitting on the other side of it all night. You can hear {fy} not saying anything. A cup goes down on the floor, very carefully.", {
		{ "Open it", "{fy} fell in backwards, cup and all. You both sat there in the tea. It was the first thing that had been funny for days.", { sanity = 7, bond = 7, mem = "You opened the door, and they fell in." } },
		{ "Sit down on your side", "Back to back, with a door in between. After an hour you said a name. After a while {fy} said it too.", { willpower = 3, sanity = 4, bond = 9, mem = "You sat with your back to the same door." } },
		{ "Go out by the window", "You walked till your legs hurt. When you got back the cup was still there, full, with a saucer on top to keep it warm.", { strength = 2, bond = -3, sanity = 1, mem = "You went out of the window. They pretended not to know." } },
	}),
	-- (the Gate you were asked to, and didn't go: people died there. Fallout)
	card("fyb_paper", { day = "loss", kinds = { "mother", "father", "parent", "guardian", "grandparent", "partner", "sibling" }, their = { 14, 95 }, mood = { "close", "fine" }, want = function(life) return life.fam.how == "let" end }, "home", "Sitting On The Paper", "They asked you to go to that Gate, and you didn't go. This morning it's in the paper, with a number. The paper isn't on the mat. {fy} is at the kitchen table, sitting up very straight. {fy} is sitting on it.", {
		{ "'Get up.'", "{fy} got up. You read it on your feet. Then {fy} took it, and read it out loud, every name, slowly, so that you weren't the only one who had.", { willpower = 3, sanity = -3, bond = 7, mem = "You read the names together, standing up." } },
		{ "'I was asked to go.'", "'I know,' said {fy}. {fy} didn't say that it was all right. {fy} made you an egg, and stayed till you'd eaten it.", { bond = 9, sanity = 2, mem = "You said it out loud: you'd been asked to go." } },
		{ "Let {fy} sit there", "{fy} had breakfast on it, and lunch. You both knew what it said. In the evening it went under the cat's dish, name side down.", { sanity = 3, bond = 2, home = -3, mem = "They sat on the newspaper all day." } },
	}),
	card("fyb_paper_alone", { day = "loss", mood = { "cold", "alone" }, want = function(life) return life.fam.how == "let" end }, "bus", "You've Read More Of It", "They asked you to go to that Gate, and you didn't go. It's in the paper, with a number. You're reading it over a man's shoulder on the bus. After three stops he folds it up and holds it out to you. 'You have it,' he says. 'You've read more of it than me.'", {
		{ "'They asked me to go.'", "He got off at your stop. It wasn't his stop. 'I drive a digger,' he said. 'They've asked me to go to things, too.' You walked twice round the block.", { sanity = 4, charisma = 1 } },
		{ "Read out the names", "The bus was full. You read them quite quietly. By the third one somebody had turned the radio off. Nobody got off till you'd finished.", { willpower = 3, sanity = -2, name = 2 } },
		{ "Get off, and go to that street", "There were flowers, and people with brooms. Nobody asked you who you were. There was one broom left over.", { willpower = 2, strength = 1, body = -2, name = 3 } },
	}),
	card("fyb_loss_alone", { day = "loss", mood = { "cold", "alone" }, want = function(life, _, api) return life.fam.how ~= "let" and api.housemate(life) == nil end }, "night", "Table For One", "It went wrong in there, and it's two in the morning, and you're not going home, because there's nobody in it. The diner by the depot is open. The cook looks at your coat. He turns the sign round to CLOSED, and starts frying something.", {
		{ "Eat, and say nothing", "It was eggs. He sat two tables away and did his crossword till it got light. He asked you for a word with nine letters.", { sanity = 6, vitality = 2 } },
		{ "Wash up afterwards", "You did every pan he had. It was a good thing to do with your hands. The next week there was an apron on the hook, and nobody said whose.", { willpower = 3, sanity = 3, take = "cook at the diner by the depot" } },
	}),
	-- ── a first home ──
	card("fyb_home", { day = "home", kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, their = { 14, 95 }, mood = { "close", "fine" }, two = true, special = "family" }, "home", "Everybody Brings A Chair", "It's your first night with your own front door. You own a kettle. At seven the bell goes. They've each brought a chair, and none of them match. {fy} carried one across the whole city on the bus, and sat on it.", {
		{ "Put them round the kettle", "You ate noodles off a door that wasn't up yet. There are nine chairs now. You've only bought one of them.", { sanity = 5, all = 3, home = 5, mem = "You ate noodles off a door." } },
		{ "Give {fy} a key", "{fy} looked at it and put it on the ring, between two others. {fy} has never used it. {fy} takes it out on the bus, sometimes.", { bond = 12, mem = "You gave them a key." } },
		{ "'Leave them. I want it empty.'", "They took the chairs home again, on the bus. {fy} forgot one. {fy} says that it was forgotten.", { willpower = 3, bond = -5, mem = "You sent the chairs home. All but one." } },
	}),
	card("fyb_home_alone", { day = "home", mood = { "cold", "alone" }, want = function(life, _, api) return api.housemate(life) == nil end }, "home", "A Very Quiet Doorbell", "Your own front door. You own a kettle. At seven you try the doorbell, from outside, to hear what it's like when somebody comes. It's a nice bell. You go in and say, 'Who is it?'", {
		{ "Ring at the door across the hall", "A man with a spoon opened it. 'Are you the bell?' he said. You had half of what was in the pan. It was meant for two, he told you. It usually was.", { charisma = 3, sanity = 4, take = "from across the hall" } },
		{ "Lock it, and sleep in every room", "One night in each. The kitchen was best. Nobody knows where you are, and it's like having a coat with a good lining.", { willpower = 3, sanity = 2 } },
	}),
	-- ── a crown ──
	card("fyb_crown", { day = "crown", kinds = GROWN, mood = { "close", "fine" }, special = "crown" }, "hall", "Does It Come Off", "There were bells, and cameras, and eleven people who bowed. You're a Monarch. {fy} got in by the kitchen, with a covered dish. {fy} looks at the crown for a long time, from the left, and then from the right. 'Does it come off?' says {fy}. 'For washing?'", {
		{ "Take it off", "{fy} held it like a hot pan. You ate with your hair flat, out of the dish, standing up. The eleven people didn't know where to look.", { bond = 10, sanity = 5, mem = "You took the crown off to eat." } },
		{ "'No. It doesn't.'", "'Well,' said {fy}, and tucked a cloth into your collar instead. 'Mind it, then.' There's a photograph of that. It's the only one you keep.", { willpower = 4, bond = 6, mem = "You kept the crown on, and let them tuck a cloth in." } },
		{ "Put it on {fy}", "It came down over the ears. {fy} walked up and down the hall in it, twice, and gave two orders. They were both about shoes.", { charisma = 3, bond = 12, all = 2, mem = "They were Monarch for four minutes." } },
	}),
	card("fyb_crown_alone", { day = "crown", mood = { "cold", "alone" }, special = "crown" }, "hall", "Seat 14A", "There were bells, and cameras. You're a Monarch. There was a row of seats with your name on, for family. You'd told them that you wouldn't need it. They'd kept it anyway, all six, with a card on each. In seat 14A there's somebody's umbrella.", {
		{ "Find out whose it is", "It belonged to the woman who cleans the hall. She'd sat down for a minute, because her feet hurt, and stayed for all of it. 'I clapped,' she said.", { charisma = 3, sanity = 5, take = "who cleans the great hall" } },
		{ "Keep the umbrella", "It's by your door. It's a very ordinary one. It's the only thing you took home from that day.", { willpower = 5 } },
	}),
}
