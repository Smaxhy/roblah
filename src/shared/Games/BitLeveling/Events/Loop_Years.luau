--[[
	THE REST OF A YEAR (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them): the body,
	friends, being known, trouble, and getting old.

	TROUBLE is what a shortcut costs, never how one is taken. It fades by itself, and every card
	about it has an honest way out. OLD AGE is nobody's waiting room: it has things to start.
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function of(loop: string): any
	return function(id: string, when: any, title: string, art: string, text: string, choices: { any }): any
		return K.card(id, loop, when, art, title, text, choices)
	end
end
local b, f, n, t, o = of("body"), of("friends"), of("name"), of("trouble"), of("old")

return {
	-- ── the body ──
	b("llb_swim", { age = { 14, 40 } }, "The Deep End", "hall", "Everyone else can swim. You've been saying you've got a cold for about six years. Today there's a sign up at the pool: ADULTS AND BIG KIDS, NO LAUGHING. There's a woman under it who looks like she means it.", {
		{ "Get in", "You held the rail for three weeks. In the fourth you forgot to. You were in the middle before you noticed.", { body = 9, vitality = 2, work = -2 } },
		{ "Keep the cold", "You're a very good watcher of coats. Everybody says so. You know what's in all the pockets.", { charisma = 1, home = 1 } },
		{ "Bring somebody else who can't", "You held each other's rail. You've never told anyone what the woman said to the two of you, but you'd put it on a flag.", { body = 6, relationBond = { kind = "friend", amount = 8 }, time = -1 } },
	}),
	b("llb_night", { age = { 16, 60 } }, "Two In The Morning Again", "night", "It's two in the morning again. You aren't doing anything. You're just not asleep. You've read the whole of the back of the cereal box. It turns out it's got a joke on it.", {
		{ "Lights out at eleven, every night", "It took nine days to work. You'd forgotten that mornings had a colour.", { body = 10, relationBond = { kind = "friend", amount = -4 } } },
		{ "Get up and use it", "You learned to bake at two in the morning. The whole stairs smelled of bread. You looked like a ghost who bakes.", { intelligence = 2, home = 3, body = -6 } },
		{ "Ring somebody else who's up", "There's always somebody. You talked about nothing till the bins came. You both fell asleep on the phone.", { charisma = 1, body = 1, relationBond = { kind = "friend", amount = 5 } } },
	}),
	b("llb_tooth", { age = { 20, 70 } }, "It Only Hurts On The Left", "clinic", "It only hurts when you eat on the left. So you eat on the right. You've been eating on the right since spring. {llPal} watched you do it to a peanut today, and put down their fork.", {
		{ "Go. Today.", "It took twenty minutes. You ate an apple on the left in the street, like a king.", { body = 7, means = -0.4 } },
		{ "It'll settle down", "It settled down on the first day of the holidays, at midnight, two hundred miles from a dentist.", { body = -7, money = 2, willpower = 1 } },
		{ "Get {llPal} to come with you", "{llPal} held your coat. It turned out {llPal} hadn't been for nine years either. You came out a matching pair.", { body = 6, means = -0.5, relationBond = { kind = "friend", amount = 6 } } },
	}),
	b("llb_run", { age = { 24, 58 } }, "The Woman In The Red Hat", "park", "Every morning a woman in a red hat runs past your window. She's about seventy. This morning you were running for the bus, and she went by you, going uphill, and said 'Morning.'", {
		{ "Go out tomorrow and catch her", "You couldn't. You couldn't the next day. It was June before you drew level. 'Took you long enough,' she said.", { body = 11, home = -3, time = -1 } },
		{ "Walk it instead", "You walk it every day now. She laps you. You've got a hat, too.", { body = 6, work = -1 } },
		{ "Get an earlier bus", "You see her from the window of it. She waves. She's gaining.", { work = 3, body = -2 } },
	}),
	b("llb_low1", { age = { 18, 70 }, low = 36, prio = 6 }, "The Third Stair", "home", "You sat down on the third stair to do up your shoe. That was ten minutes ago. The shoe's done up. You're looking at the front door as if it's a long way off.", {
		{ "Stop. A whole month.", "You slept, mostly. You ate eggs. In the third week you laughed at something, and it surprised you.", { body = 22, work = -7, means = -0.4 } },
		{ "Tell somebody", "'I thought so,' said {llKin}. 'I was waiting for you to say.' There was soup in your fridge by the time you got home, and there went on being.", { body = 13, home = 5, willpower = -1 } },
		{ "Get up", "You got up. You always do. You did up the other shoe on the bus.", { work = 5, body = -3 } },
	}),
	b("llb_low2", { age = { 26, 70 }, low = 30, prio = 7 }, "The Doctor Puts Her Pen Down", "clinic", "The doctor's been typing. Now she stops, and puts her pen down, which she hadn't even been using. 'I'm going to say this once,' she says, 'because I can see that you're a person who thinks it's about somebody else.'", {
		{ "Do every single thing on the sheet", "It was a dull sheet. Walk, sleep, greens, no. You've still got it. You can beat her up the stairs now.", { body = 26, home = -3, money = -2, time = -1 } },
		{ "Do half of it", "You chose the half with walking. You told her it was the whole of it. She wrote down 'half'.", { body = 13 } },
		{ "Ask her when she last had a day off", "She laughed until she had to take her glasses off. You go for a walk together on Mondays, her patients and her. It's quite a crowd.", { body = 15, charisma = 2, work = -5 }, { min = { charisma = 48 } } },
	}),
	b("llb_scar", { age = { 20, 60 }, hunter = true }, "It Knows When It's Going To Rain", "clinic", "The old wound knows when it's going to rain. It's better than the radio. The Association healer has it under a lamp. 'I can take it right out,' she says. 'You'd be off for a season. Or I can teach you to carry it.'", {
		{ "Take it out", "A season on the bench, eating other people's biscuits. It's smooth now. It still rains without telling you, which feels rude.", { body = 16, vitality = 4, name = -5, means = -0.6 } },
		{ "Learn to carry it", "You drop your left shoulder a little. Three people you've trained do it too. They don't know why.", { willpower = 3, strength = 1, body = -3 } },
	}),
	b("llb_back", { age = { 24, 62 }, job = { "hands", "care", "till" } }, "Lift With Your Knees", "workshop", "There's a poster at work of a man lifting a box with his knees. He's smiling. You've just lifted a box without your knees, and you're on the floor next to the poster. You've never seen it from this side.", {
		{ "Do the exercises. All of them.", "They look ridiculous. You do them behind the shed. There's four of you behind the shed now.", { body = 9, charisma = 1, work = -2 } },
		{ "Get up and finish the boxes", "You finished the boxes. You drew a moustache on the man.", { work = 6, body = -8 } },
		{ "Ask for the trolley they've been promising", "It came. It's got a bow on it, and one bad wheel. It's called Gerald.", { body = 5, work = 2, name = 1, time = -1 } },
	}),
	b("llb_fit", { age = { 28, 66 }, high = 72 }, "The City Race", "street", "It's the big race, right through the middle of the city. You're fit enough. You've been fit enough for years. {llPal} has put both your names down. You're in the same start pen as a man dressed as a noodle.", {
		{ "Race it", "You passed the noodle at the bridge. You've got a medal the size of a biscuit. You can't get down the stairs.", { body = 4, name = 4, agility = 2, work = -2 } },
		{ "Run it with {llPal}, at {llPal}'s speed", "Six hours. They were taking down the finish line. They put it back up.", { relationBond = { kind = "friend", amount = 14 }, body = 2, home = -1 } },
		{ "Hand out water", "You'd stood there an hour when you saw who came last. You ran the end of it with her, in your coat.", { charisma = 2, luck = 1, body = -1 } },
	}),
	b("llb_glass", { age = { 40, 64 } }, "The Small Print", "office", "They've started printing things smaller. Menus, bus times, all of it. You've been holding the paper further and further away. Today you ran out of arm.", {
		{ "Get the glasses", "There were leaves on trees. Single ones. You stood in the street with your mouth open.", { body = 5, means = -0.2, intelligence = 1 } },
		{ "'I'm fine. It's the lighting.'", "You had the fish, by mistake. You had it for years. You've grown to like it.", { luck = 1, body = -3, charisma = 1 } },
	}),

	-- ── friends ──
	f("llf_den", { age = { 7, 11 } }, "The Den", "underpass", "It's a really good den. It's got a roof and a password. {llPal} wants to let the little kid from downstairs in. He'll tell. He always tells. He's standing outside of it right now, telling nobody, being good.", {
		{ "Let him in", "He told. By the evening there were eleven of you in it, and it fell down, and it was the best day of the summer.", { charisma = 1, luck = 1, vitality = -1 } },
		{ "Make him the guard", "He guarded it all summer. He guarded it in the rain. He's grown up, and he guards a bank.", { intelligence = 1, relationBond = { kind = "friend", amount = 3 }, home = -1 } },
		{ "It's a secret den", "It stayed secret. There were two of you in it. It was a bit quiet.", { willpower = 1, relationBond = { kind = "friend", amount = 5 }, charisma = -1 } },
	}),
	f("llf_bike", { age = { 7, 11 } }, "One Bike", "street", "There's one bike. It used to be {llPal}'s cousin's. It's got a bell, and no brakes. There's two of you, and there's the hill.", {
		{ "Both get on", "You rang the bell all the way down. You stopped in a hedge. It took an hour to find the other shoe.", { luck = 1, relationBond = { kind = "friend", amount = 6 }, home = -2 } },
		{ "One rides, one runs", "You took turns. By the end of the summer you could both run nearly as fast as a bike.", { agility = 2, work = -2 } },
		{ "Mend the brakes first", "It took till tea, a ball of string and a man from the garage. It's the only bike in the street that stops.", { intelligence = 1, relationBond = { kind = "friend", amount = 3 }, time = -1 } },
	}),
	f("llf_swap", { age = { 7, 11 } }, "The Shiny One", "school", "{llPal} has got the only sticker you still need. It's the shiny one, and {llPal} knows it. 'You can have it,' says {llPal}, 'for your lunch. All week.'", {
		{ "'Done.'", "You were very hungry, and your page was full. On Thursday {llPal} couldn't stand it any more, and gave you half.", { luck = 2, relationBond = { kind = "friend", amount = 5 }, body = -3 } },
		{ "'One lunch. And a go of my torch.'", "It took all of break. You shook hands on it, like two old men.", { charisma = 1, intelligence = 1, work = -2 } },
		{ "Leave a gap on the page", "There's still a gap. You drew one in, in the end. Yours is better, {llPal} says.", { willpower = 1, relationBond = { kind = "friend", amount = 2 } } },
	}),
	f("llf_wall", { age = { 6, 10 } }, "The New Kid On The Wall", "school", "There's a new kid sitting on the wall at break, with a new coat and a new bag. He's been reading the back of a juice carton for ten minutes. The others have saved you a place in the game.", {
		{ "Go and sit on the wall", "It was in two languages, and he read you both. He's very funny. He's funny in both.", { addRelation = { kind = "friend", bond = 48 }, work = -2 } },
		{ "Shout for him to come over", "He was terrible at it. He laughed so much that he had to sit down. He had a place, though, and he kept it.", { charisma = 2, home = -1 } },
		{ "Play. There's only ten minutes.", "You won. When you looked round again, there was only the carton.", { agility = 1, relationBond = { kind = "friend", amount = 4 }, charisma = -1 } },
	}),
	f("llf_moved", { age = { 9, 14 } }, "The Lorry", "street", "{llPal}'s whole flat is going into a lorry. They're moving to the coast. It's three hours. It might as well be the moon. {llPal} is holding a fish tank, and trying to say something, and so are you.", {
		{ "Swap one thing each", "You've got their good marble. They've got your hat. You both know to the day how long it's been.", { relationBond = { kind = "friend", amount = 12 }, luck = -1 } },
		{ "Promise to write every week", "It was every week, and then every month. Then it was birthdays. But it was every birthday.", { relationBond = { kind = "friend", amount = 8 }, work = -2 } },
		{ "'Bye then.'", "'Bye then,' said {llPal}. You kicked a can all the way round the block, very hard, for an hour.", { strength = 1, relationBond = { kind = "friend", amount = -6 } } },
	}),
	f("llf_band", { age = { 14, 19 } }, "We've Got A Name", "workshop", "{llPal} has started a band. They've got a name (THE EVACUATION), a drum, and a cousin with a van. What they haven't got is anybody who can sing. They're all looking at you. You once hummed.", {
		{ "Sing", "You're awful. You were so awful, and so loud, that people came back to check. You played nine shows.", { charisma = 3, relationBond = { kind = "friend", amount = 9 }, work = -5 } },
		{ "Do the posters", "They're better than the band. One's in a museum now, in a glass case, under GATE YEARS: STREET ART.", { intelligence = 1, luck = 1, relationBond = { kind = "friend", amount = 5 }, work = -2 } },
		{ "'You'll need somebody who can count.'", "You ran it like a shop. You all made eleven coins each. They fired you, and then came round for tea.", { money = 3, intelligence = 1, relationBond = { kind = "friend", amount = -3 } } },
	}),
	f("llf_row", { age = { 16, 45 } }, "What You Said About Their Music", "diner", "You and {llPal} aren't speaking. It's been five weeks. It was about a coat. Somebody told somebody that you'd said something. You had, a bit. {llPal}'s just walked into the noodle shop, and there's one free table, and it's yours.", {
		{ "Push the other chair out with your foot", "They sat. You both read the menu for a very long time. 'It IS a horrible coat,' said {llPal}.", { relationBond = { kind = "friend", amount = 12 }, willpower = -1 } },
		{ "Say sorry first, before the chair", "You'd got it all written on your hand. {llPal} saw the hand. That did it, really, more than the sorry.", { relationBond = { kind = "friend", amount = 10 }, charisma = 1, luck = -1 } },
		{ "Read your paper", "You read the same line eleven times. It was about a duck. When you looked up there was only a wet place on the floor from the umbrella.", { relationBond = { kind = "friend", amount = -16 }, willpower = 2 } },
	}),
	f("llf_hunt", { age = { 19, 50 }, hunter = true }, "The Fourth Chair", "diner", "It's Thursday noodles. There's four of you, there's always four, and one chair's empty. Everybody's looking at it, and nobody will say. {llPal} has ordered for it anyway: extra egg.{nc}", {
		{ "Go and find them", "They were on a bench by the hospital, whole, with their hands shaking. You all had noodles on the bench. You brought the egg.", { relationBond = { kind = "friend", amount = 10 }, body = -3, time = -1 } },
		{ "Wait", "They came at ten, soaked through, holding a cat. It was the cat's fault. You've got a cat, on Thursdays.", { luck = 1, relationBond = { kind = "friend", amount = 5 }, home = -3 } },
	}),
	f("llf_new", { age = { 26, 55 } }, "People From The Course", "diner", "You worked it out on the bus. You haven't made one new friend in six years. You've got friends. They've got kids, and backs. There's a card up in the launderette: CHESS, BADLY. TUESDAYS. ALL WELCOME.", {
		{ "Go. Be bad at chess.", "They were very, very bad. There's nine of you. Nobody's ever finished a game.", { addRelation = { kind = "friend", bond = 60 }, luck = 1, home = -3 } },
		{ "Ring the old ones instead", "It took seven phone calls and a spreadsheet. You were all in one room by August. It was like putting on an old coat, and there's money in the pocket.", { relationBond = { kind = "friend", amount = 12 }, time = -1 } },
		{ "It's fine. It's just how it goes.", "It is how it goes. You kept the card, though. It's in your wallet, behind the bus pass.", { work = 3, body = 1, luck = -1 } },
	}),
	f("llf_debt", { age = { 24, 60 } }, "Can I Stay A Night?", "night", "{llPal} is at the door with a bag and a lamp. Just the one lamp. 'Can I stay a night?' says {llPal}. You both know it isn't a night. It's a very ugly lamp.", {
		{ "'As long as you like.'", "Seven months. They learned your washing machine, and you learned to sleep with the radio on. The lamp's still with you. It's grown on you. It hasn't, but you'd not give it back.", { relationBond = { kind = "friend", amount = 18 }, home = -4, means = -0.4 } },
		{ "'A week. Then we'll find you somewhere.'", "You did. It was damp, and then you both painted it. {llPal} rang on the first night to say it was very quiet.", { relationBond = { kind = "friend", amount = 8 }, time = -1 } },
		{ "'I can't. I'm so sorry.'", "'No, no,' said {llPal}. You watched the lamp go down the road, under the street lights, from the window.", { relationBond = { kind = "friend", amount = -14 }, body = 2 } },
	}),
	f("llf_ladder", { age = { 30, 62 } }, "When Did We Last", "rooftop", "'When did we last do something stupid?' says {llPal}. You both have to think. You're on the roof, mending the aerial. The next roof's not far. It's about as far as it was when you were twelve.", {
		{ "Jump", "You made it. {llPal} made it. Neither of you could then get down. The firemen were very decent about it.", { relationBond = { kind = "friend", amount = 13 }, body = -6, luck = 2 } },
		{ "'Not with my knees.'", "You had tea up there, and looked at the gap. It had got wider. You agreed it had definitely got wider.", { relationBond = { kind = "friend", amount = 6 }, body = 2, luck = -1 } },
	}),
	f("llf_speech", { age = { 48, 85 } }, "The Good Suit", "hall", "The good suit's out again. It used to be for weddings. This time it's for old Pyo from the noodle shop, who never once let anybody pay on their birthday. They've asked if somebody would like to say something. Nobody's got up yet.", {
		{ "Get up", "You said about the birthdays. A voice at the back said 'he told ME it was only me.' Then another did. It was sixty people, and every one of them had thought so.", { charisma = 2, home = 3, page = "You spoke for old Pyo, who let nobody pay on their birthday.", body = -2 } },
		{ "Pay for everybody's noodles after", "It's what he'd have hated the most. You could nearly hear him.", { means = -0.5, name = 3, relationBond = { kind = "friend", amount = 5 } } },
		{ "Stay for the washing up", "You and his daughter did two hundred bowls. She gave you the ladle. It's the best ladle in the city, and you can't cook.", { luck = 1, home = 2, time = -1 } },
	}),

	-- ── being known (the name bar; Hunters mostly) ──
	n("lln_kid", { age = { 17, 70 } }, "Sign My Arm", "street", "A small girl's holding out a pen, and then her arm. Not the plaster cast: the other one. 'It's in case,' she says. In case of what? 'In case I need to show somebody.' There's eleven more kids behind her. Your bus is coming.", {
		{ "Sign all twelve arms", "You missed three buses. One of them never washed it off. She told you so, twelve years later, at the licence desk.", { name = 6, charisma = 1, home = -3 } },
		{ "Sign hers, and run", "She stood at the stop with her arm in the air till the bus went round the corner.", { name = 2, agility = 1 } },
		{ "Swap: she signs yours", "HANA, it said, with a star. You went into a Gate on Monday with it still on. You came out with it still on.", { luck = 2, name = 3, work = -1 } },
	}),
	n("lln_advert", { age = { 18, 66 } }, "It Tastes Like Winning", "office", "It's a drink. It's green. They want your face on it, forty feet high, by the ring road. You've tried it. It tastes like a coin. The line they'd like you to say is 'It Tastes Like Winning.'", {
		{ "Say it", "It paid for the whole year. You drive past yourself most mornings. Somebody's given you a moustache.", { means = 3, name = 6, willpower = -2 } },
		{ "'It tastes like a coin.'", "There was a silence. Then the man who made it said 'It does, doesn't it?' They sold more than anybody ever had, with you, forty feet high, pulling that face.", { means = 1.5, name = 9 }, { min = { charisma = 62 } } },
		{ "No, thank you", "They got somebody else. He's very good at it. He's got lovely teeth. You've gone off him.", { willpower = 1, home = 2, name = -2 } },
	}),
	n("lln_fake", { age = { 20, 66 } }, "The Other You", "alley", "There's somebody going round being you. He's got the coat, and nearly the hair. He's been eating free in three districts. You've found him. He's halfway through a bowl. Close up he's about nineteen, and he's gone the colour of rice.", {
		{ "Sit down. Order the same.", "'You eat with your left,' you told him. He put it in the act. He does kids' parties. He sends you ten coins from each.", { luck = 1, charisma = 1, name = 3, work = -1 } },
		{ "Make him pay all three districts back", "It took him a year of washing up. He's a chef now. He cooks with his left hand, and nobody knows why.", { name = 2, willpower = 1, time = -1 } },
		{ "Have him taken in", "It was in the papers, with both of your pictures. Several people said that his was better.", { name = -4, trouble = -5, work = 2 } },
	}),
	n("lln_door", { age = { 20, 70 } }, "They've Found The House", "home", "There's four cameras on the pavement. {llKin} has gone out to take the bins in, and is being asked how it feels. You can see it on television. You can also see it out of the window. There's a small delay.", {
		{ "Go out and answer everything", "You were out there an hour. They got what they wanted, and left. {llKin}'s hand was cold. You held it till the kettle went.", { name = 7, home = 3, body = -4 } },
		{ "Bring {llKin} in, and shut the curtains", "It was a week. You played cards by lamplight. It turns out that {llKin} cheats.", { home = 8, name = -5 } },
		{ "Send out tea", "Four cups, on the good tray. They drank it. They washed the cups in the garden tap and went home. It's never happened before or since.", { charisma = 1, name = 3, luck = -1 } },
	}),
	n("lln_letter", { age = { 20, 72 } }, "The One That Wasn't Kind", "home", "You get letters. There's a box. Most of them have got hearts on. This one hasn't. It's four lines. It's from somebody whose street you didn't get to. It doesn't shout. You'd have preferred it if it had.{nc}", {
		{ "Go and see them", "They didn't let you in. You sat on the step. After a while the door opened, and somebody sat down next to you, and neither of you said anything for the whole afternoon.", { willpower = 3, body = -5, page = "You went to the door of someone you hadn't saved.", name = -1 } },
		{ "Keep it in your coat", "It's soft now, like cloth. You don't read it. You just know which pocket.", { willpower = 2, home = -4 } },
		{ "Put it at the bottom of the box", "It keeps on coming up to the top. You must be reading the others in the wrong order.", { body = -3, name = 1 } },
	}),
	n("lln_street", { age = { 34, 80 }, high = 45 }, "They'd Like To Name A Street", "hall", "They'd like to name a street after you. It isn't a big one. It's got a tyre shop on it, and a wall. A man from the council has brought the sign to show you. He's spelled it wrong. He hasn't noticed. He's so pleased.", {
		{ "'It's perfect.'", "There's a street with nearly your name. Sometimes you walk down it on purpose. The tyre man always comes out to say hello to nearly you.", { name = 9, luck = 1, home = -2 } },
		{ "'Name it after somebody who lives there.'", "It's called after the tyre man's mother. He can't talk about it. He does your tyres for nothing.", { name = -3, charisma = 2, luck = 2 } },
	}),
	n("lln_quiet", { age = { 24, 70 }, high = 40 }, "A Table For One", "diner", "You used to be able to eat noodles in here. Now the whole place goes quiet when you come in, and somebody always pays. You haven't paid for a bowl of noodles in two years. You haven't tasted one, either.", {
		{ "Put your apron on, and work the lunch rush", "'Two spicy, table six,' said the cook. Nobody looks twice at a person with nine bowls. You've got Wednesdays now.", { home = 5, name = -6, charisma = 1, time = -1 } },
		{ "Pay for everyone, every time", "It's a very good year for the noodle shop. You still can't taste it, but you can hear it.", { means = -0.8, name = 6 } },
		{ "Get it brought to the house", "It's never as hot. You eat it by the window. You can see the noodle shop from there.", { name = 2, body = -3 } },
	}),
	n("lln_use", { age = { 26, 72 }, high = 30 }, "What It's For", "hall", "A teacher's written to you. Her school's between two Gates, and it has no shelter. She's written to the council nine times. She's enclosed all nine. She says: 'I thought that, if it was you who asked.'", {
		{ "Ask. Loudly. On the television.", "They were digging within the week. The council man won't shake your hand. The kids have painted you on the shelter wall. You've got very big arms.", { name = -4, luck = 3, page = "You got a school its shelter.", work = -5 } },
		{ "Pay for it yourself, and say nothing", "It's got a slide down into it. That was your one condition.", { means = -2.5, luck = 3, home = 2 } },
		{ "Send a signed photo", "She put it up. She's a polite woman. She's written to the council eleven times.", { name = 3, willpower = -2 } },
	}),

	-- ── trouble ──
	t("llx_envelope", { age = { 18, 64 } }, "It Isn't Even A Favour", "diner", "'It isn't even a favour,' he says. There's an envelope under the menu. He only wants you to be somewhere else on Thursday. He doesn't say why. The envelope's quite thick, and he's paid for your soup.", {
		{ "Push it back", "'No harm done,' he said. He finished his soup. You were exactly where you always are on Thursday, with your heart going like a drum.", { willpower = 2, body = -2 } },
		{ "Take it", "Thursday was a very ordinary day, wherever it was you went. It's a lovely coat. You wear it with your collar up.", { means = 1.8, trouble = 24, home = -2 } },
		{ "Push it back, and tell somebody", "They were waiting for him on Thursday. He looked round the street, for a bit, as if he was counting windows.", { name = 4, trouble = 9, luck = 1, work = 2 } },
	}),
	t("llx_bag", { age = { 17, 50 } }, "Just For The Weekend", "home", "{llPal} would like you to keep a bag. Just for the weekend. Don't look in it. {llPal} is sweating, and it's snowing. You've known {llPal} for ever, and you've never once seen those shoes before.", {
		{ "Keep it, and don't look", "It went on Monday, and so did {llPal}, for two years. There was a postcard, with a boat on it.", { trouble = 14, relationBond = { kind = "friend", amount = 6 }, body = -3 } },
		{ "'What have you got into?'", "It took till morning. You walked in there together and put the bag on the desk, and {llPal} said all of it out loud. {llPal} got a year. You got every Sunday on the bus.", { relationBond = { kind = "friend", amount = 14 }, time = -1, willpower = 1 } },
		{ "'Not in my house.'", "{llPal} nodded, and went away in the snow. You'd have liked to see which way.", { relationBond = { kind = "friend", amount = -13 }, home = 3 } },
	}),
	t("llx_car", { age = { 18, 75 }, heat = 16, prio = 2 }, "The Car On Fridays", "street", "It's there again. It's grey, and it's got two people in it, and they aren't doing anything. {llKin} took them some tea last week. 'They seem nice,' says {llKin}. 'They wanted to know what time you get in.'", {
		{ "Go and get in the back", "'I'll tell you what I know,' you said. It took an hour. They dropped you at your door. It hasn't been back.", { trouble = -26, willpower = 1, work = -5 } },
		{ "Move your life half an hour to the left", "You got a different bus, and a different shop. After a while they got bored. After a while, so did you.", { trouble = -9, home = -5 } },
		{ "Wave", "One of them waved back. You think it was a mistake. The other one hit him.", { trouble = 3, charisma = 2, body = -1 } },
	}),
	t("llx_ask", { age = { 18, 75 }, heat = 20 }, "They'd Like Another", "alley", "You did something for them once. Now they'd like another. That's how it works; there wasn't a sign up. He's leaning on your gate. He's admiring the flowers. He knows the names of all of them.", {
		{ "'That's the end of it.'", "He went on leaning for a while. Then he shut the gate behind him, quite carefully. You changed the locks, and lost a friend or two. You sleep.", { trouble = -14, home = -4, means = -0.6 } },
		{ "One more", "It was the same as the last one. He left a plant. You don't know what it's called. He'd know.", { means = 2, trouble = 22 } },
		{ "Ask the neighbours round", "There were fourteen of them, leaning on your fence, talking about roses. He's never been back. You owe a great many people a cake.", { trouble = -20, charisma = 1, time = -1 }, { min = { charisma = 50 } } },
	}),
	t("llx_knock", { age = { 18, 80 }, heat = 42, prio = 8 }, "Six In The Morning", "home", "It's six in the morning, and somebody's knocking who isn't going to stop. 'You don't have to say anything,' says the woman at the door, and then she waits, as if she'd really like it if you did. {llKin} is on the stairs.", {
		{ "Say all of it", "It took four hours. It came to a fine, and a year of Saturdays picking up litter in a yellow coat. You found a wedding ring in October, and found out whose.", { trouble = -60, means = -1.5, work = -7, name = -3 } },
		{ "Ask for a lawyer", "She was good. She was very good. There's nothing on any paper. {llKin} hasn't asked you about it, and stops talking when you come in.", { trouble = -45, means = -3, home = -9 } },
		{ "'It was {llPal}.'", "They let you go before lunch. They'd let {llPal} go by Christmas.", { trouble = -40, relationBond = { kind = "friend", amount = -45 }, willpower = -3, remember = { k = "grudge", what = "whose name you gave", where = "the door at six" } } },
	}),
	t("llx_inside", { age = { 20, 75 }, heat = 60, prio = 10 }, "All Rise", "hall", "It's a small room, for something so big. The judge has got a cold. She reads it all out, and it's strange to hear it in a row like that, like somebody else's shopping. 'Is there anything you'd like to say?'", {
		{ "'Yes. I did it, and I'm sorry.'", "Seven months. You learned to make a chair. {llKin} came every second Sunday on two buses. The chair's in their kitchen.", { trouble = -80, act = "quit", home = 6, body = -7, name = -8, strength = 2 } },
		{ "Say nothing", "Ten months. Nobody could say you'd told. It was a very long time to be nobody.", { trouble = -80, act = "quit", home = -12, name = -8, willpower = 3 } },
	}),
	t("llx_after", { age = { 20, 80 }, flags = { "ll_straight" } }, "Somebody Else's Envelope", "diner", "You're in the noodle shop. At the next table a man's sliding an envelope under a menu. The kid across from him is about eighteen, and is looking at it the way you once did. The kid's soup is getting cold.", {
		{ "Pull up a chair", "'I took one of those,' you said. 'Can I tell you what it cost?' The man left. The kid paid for his own soup. It took him a while, in coins.", { luck = 2, charisma = 1, trouble = 4, page = "You sat down at somebody else's table, in time." } },
		{ "Knock the soup over", "It went everywhere. It went in the envelope. Nobody can prove a thing. The kid had gone by the time they'd found a cloth.", { agility = 1, money = -1, luck = 1 } },
		{ "Eat your noodles", "They were very good noodles. You didn't finish them.", { body = -4, willpower = -1 } },
	}),

	-- ── getting old ──
	o("llo_garden", { age = { 58, 80 } }, "A Square Of Mud", "park", "The council's giving out garden plots by the old wall. Yours is a square of mud with a boot in it. The man on the next one's grown a marrow the size of a dog. He's got it on a cushion.", {
		{ "Beat him", "It took three summers, and some things were said about manure. Yours was longer by a thumb. He came round with a cake, and wouldn't look at you.", { body = 9, luck = 1, home = -3 } },
		{ "Ask him how", "He'd been waiting eleven years for somebody to ask. You've got two chairs, and a shed, and a kettle in it. You hardly grow anything.", { body = 5, charisma = 1, addRelation = { kind = "friend", bond = 62 }, work = -1 } },
		{ "Plant flowers, for the bees", "Everybody's vegetables came up better that year. Nobody could work out why. You haven't said.", { body = 5, luck = 2, money = -1 } },
	}),
	o("llo_school", { age = { 58, 86 } }, "Did You Have Phones?", "school", "Thirty small faces. You've come to talk about The First Winter. They've done a drawing of it. 'Were you scared?' says a boy. 'Did you have phones?' says a girl. 'Is it true you're a hundred?'", {
		{ "Tell them you were scared", "The boy nodded for a long time. 'Me too,' he said, 'at night.' You told him what you used to do about it. He still does it. He's fifty.", { charisma = 1, luck = 2, body = -2 } },
		{ "'A hundred and four.'", "It's in the school magazine. You've been asked to open a fete, as the oldest person in the city.", { name = 6, luck = 1, home = -1 } },
		{ "Let them ask till the bell", "They'd got forty-one questions. Twelve of them were about toilets.", { intelligence = 1, home = 2, body = -1 } },
	}),
	o("llo_keys", { age = { 66, 88 } }, "The Car Keys", "home", "There's a new scratch on the car. There's a new scratch on the wall, as well, and they match. {llKin} hasn't said anything. {llKin} has just put the car keys in a different bowl, and is watching to see if you notice.", {
		{ "Give them up", "You walked home. It took an hour, and you met nine people that you used to drive past.", { body = 7, home = 6, agility = -1 } },
		{ "'It was the wall's fault.'", "You painted the wall white, with arrows. It's the safest wall in the city. You've hit it twice since.", { home = -5, willpower = 1, means = -0.3 } },
		{ "Teach somebody young to drive in it", "She only hit the wall once. She takes you anywhere you like. She plays her music, and you've started to know the words.", { luck = 1, home = 4, body = -2 } },
	}),
	o("llo_box", { age = { 60, 86 } }, "The Tin With The Letters In", "home", "You were looking for a screwdriver. It's three hours later. You're on the floor with a tin of letters, and you've found one that you wrote yourself, at nineteen, to be opened when you were old. It's got OLD on it, underlined.", {
		{ "Open it", "'Did you do it?' it said. That was all. No clue as to what. You thought about it all week, and in the end you decided that you had.", { willpower = 3, body = -1 } },
		{ "Write one back", "'Dear you. Stop worrying about the coat.' It was nine pages. You put it in the tin. You don't know who it's for.", { home = 5, intelligence = 1, time = -1 } },
		{ "Leave it shut", "It's on the mantelpiece. You like having something to look forward to.", { luck = 2, willpower = -1 } },
	}),
	o("llo_stairs", { age = { 64, 88 } }, "Somewhere With No Stairs", "home", "'Somewhere with no stairs,' says everybody. They've brought pictures. It's got a rail in the bath, and a cord to pull. Your place has got forty-one stairs. You know, because you've counted them, every day, for years.", {
		{ "Move", "It's got a cord. You pulled it by mistake on the first night, and six people came, and one had a cake in the freezer. You play cards till ten.", { body = 6, home = 4, means = -1, addRelation = { kind = "friend", bond = 60 } } },
		{ "Stay. Forty-one a day.", "You've got the best legs on the street. There's a chair now on the twentieth. Nobody admits to putting it there.", { body = 9, home = -5 } },
		{ "Swap with the young family downstairs", "They needed the light, and you needed the ground. You did it in one Saturday, passing things on the stairs. Your curtains are still up there. They look nice.", { home = 6, luck = 1, time = -1 } },
	}),
	o("llo_sea", { age = { 60, 90 } }, "You've Never Seen It", "bus", "You said it without thinking: that you've never seen the other sea. The warm one. There was a gap in the conversation. {llPal} has now got a map out, on top of the biscuits. It's a long way. It's got four ferries in it.", {
		{ "Go. All four ferries.", "It was warm. It was exactly as warm as they said. You stood in it with your trousers rolled up, both of you, till you'd gone wrinkly. Well. More wrinkly.", { means = -1.5, body = 6, luck = 2, relationBond = { kind = "friend", amount = 14 }, page = "You saw the other sea, the warm one." } },
		{ "'It'll still be there next year.'", "It was still there. It was {llPal} who couldn't, by then. {llPal} left you the map.", { means = 0.3, relationBond = { kind = "friend", amount = -3 }, body = 1 } },
		{ "Send somebody young, with your hat", "They took a picture of the hat, in the sea. It's framed. It looks like it's having a lovely time.", { means = -0.7, home = 6 } },
	}),
	o("llo_wrong", { age = { 60, 88 } }, "Forty Years Late", "park", "There's somebody on your bench. You know them. You did them wrong, forty years ago, over something small. They've got old, too. They haven't seen you. There's just enough bench.", {
		{ "Sit down and say it", "'Oh, THAT,' they said. Then, after a bit: 'I did mind, you know.' You feed the ducks together. They bring the wrong sort of bread.", { willpower = 2, body = 4, luck = -1 } },
		{ "Walk on", "You've got another bench now. It's in the shade. You can see the first one from it.", { body = -4, home = 1 } },
		{ "Leave something on the bench tomorrow", "It was the thing you'd borrowed. The next day there was something of yours there. You'd forgotten that you'd ever had it.", { luck = 2, time = -1 } },
	}),
	o("llo_learn", { age = { 58, 84 } }, "Beginners", "school", "The class is called BEGINNERS. Everybody in it's about eight. There's one big chair at the back, and it's got a bow on it. 'We didn't know if you'd come,' says the teacher. It's violins.", {
		{ "Take the chair", "The noise was indescribable. At the winter show you all played one song, nearly at the same time. Yours was the loudest cheer.", { body = 5, charisma = 1, intelligence = 1, home = -3 } },
		{ "'Is there a drum?'", "There was a drum. The other parents have written in about it. You're not a parent. You're the one they've written in about.", { luck = 2, body = 3, name = 1, home = -2 } },
		{ "Listen from the corridor", "You went every week. You know all the mistakes by heart.", { home = 1, willpower = 1, body = -1 } },
	}),
	o("llo_hero", { age = { 60, 90 }, hunter = true }, "They've Got Your First Blade", "hall", "They've got your first blade in a glass case. There's a card: USED IN THE EARLY YEARS. A boy's got his nose on the glass. 'It's a bit small,' he tells you. The guard is looking at the scars on your hands, and is starting to stand up straight.{nc}", {
		{ "'Would you like to hold it?'", "The guard opened the case. The boy held it with both hands, and didn't say anything, and then he gave it back to you, the right way round. Nobody had ever told him.", { luck = 3, name = 3, body = -1 } },
		{ "'It is, isn't it?'", "You agreed on all sorts of things. He's going to have a much bigger one. You bought him a pencil.", { charisma = 1, home = 2, name = -1 } },
		{ "Ask for it back", "They gave it you. There was a ceremony. You use it for the marrows.", { body = 5, name = -4, luck = 1 } },
	}),
	o("llo_grand", { age = { 58, 90 }, kid = { 26, 60 } }, "The Weekend Bag", "home", "{llKid} has dropped somebody off, with a bag, and a list, and has driven away quite fast. Somebody's four. Somebody's looking up at you with your own father's eyebrows. The list says NO SUGAR. It says it twice.", {
		{ "Follow the list", "It was a very healthy weekend. 'You're like Mum,' somebody told you, sadly. {llKid} hugged you for a long time.", { kid = 9, body = -3 } },
		{ "What list?", "You had cake for breakfast, under the table, in a tent. It's never been spoken of. It'll be told at your funeral.", { kid = -2, home = 9, body = -2, luck = 1 } },
		{ "Teach them the thing your own family taught you", "It took all of Sunday. You could feel it go across, like a coin being pressed into a hand.", { kid = 6, home = 4, time = -1, page = "You passed it on, whatever it was." } },
	}),
	o("llo_doc", { age = { 66, 92 } }, "The Good News Is", "clinic", "'The good news is,' says the doctor, and then he has to think. He's about twelve. You've been looking after yourself for longer than he's been alive. He'd like you to take nine pills a day and stop climbing on things.", {
		{ "Nine pills. No climbing.", "You've got a box with the days on. You rattle. You've never felt better, and you've never been so bored on a ladder that you weren't on.", { body = 12, luck = -1, means = -0.3 } },
		{ "Nine pills. Some climbing.", "You cleaned the gutters yourself in October. You could see him from up there, coming to check. You waved.", { body = 5, willpower = 1, home = -3 } },
		{ "'What would you do, in my shoes?'", "He went pink. Then he told you, and it was a good answer. You did that.", { body = 8, charisma = 1, time = -1 } },
	}),
	o("llo_list", { age = { 68, 95 } }, "Things To Do Before", "home", "You had a list once. You've found it. SEE A WHALE. LEARN TO WHISTLE. SAY SORRY TO THE CAT. There's nine, and you've done six without noticing. The three left are the hard ones. You've got a pencil.", {
		{ "Do the hard ones", "You can whistle now. It's not a nice whistle, but it carries. The whale looked at you. You won't say what the third one was.", { means = -0.8, body = 4, luck = 3 } },
		{ "Rub them out, and write three small ones", "Good bread. A nap in the sun. Ring everybody. You do it again every day.", { body = 5, home = 6, willpower = -1 } },
		{ "Give the list to somebody who's twenty", "She's seen a whale. She rang you from the boat, and held the phone out over the side.", { luck = 2, home = 3, time = -1 } },
	}),
	o("llo_party", { age = { 70, 98 } }, "Don't Make A Fuss", "home", "'Don't make a fuss,' you said. It's your birthday. The flat's dark, and it's got a great many people in it trying not to breathe. You can see a balloon. You've got one hand on the light switch. You can still pretend you don't know.", {
		{ "'OH!' Be very surprised", "You deserved a prize. Somebody cried. You ate the corner piece with the rose on it.", { home = 10, charisma = 1, body = -2 } },
		{ "Shout first", "Eleven people screamed. The cake's still on the ceiling. It was, everybody says, the best one yet.", { home = 6, luck = 2, money = -2 } },
		{ "Stand in the dark a minute longer", "You could hear them all, in there, being quiet for you. You've never told anybody that you waited. It was the best part.", { willpower = 2, home = 5, body = 1 } },
	}),
	o("llo_tree", { age = { 70, 99 } }, "Who'll Sit Under It", "park", "They're selling young trees at the market. The man looks at the tree, and he looks at you, and you can see him do the sum. 'That one takes forty years, before you'd get any shade,' he says, as nicely as he can.", {
		{ "'Then I'd better get on with it.'", "You planted it in the rain, by the bus stop, where there's never been any. It comes up to your chin. People tie ribbons on it.", { luck = 4, body = -2, page = "You planted a tree at the bus stop. It takes forty years." } },
		{ "Have the one with fruit on it now", "You ate a plum in the street, with the juice going up your sleeve. It was the right tree.", { body = 6, money = -1 } },
	}),
}
