--[[
	THE FAMILY, on an ordinary day (BitLeveling, ORIGINAL GAME CONTENT): what they do by themselves,
	and what you do about it. Family.luau decides when one comes, and who it is about: never more
	than one every few years. How they are written: FamilyKit.luau.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local PARENTS = { "mother", "father", "parent", "guardian" }
local OLD = { "mother", "father", "parent", "guardian", "grandparent" }

return {
	-- the night before Rank Day
	card("fy_two_lunches", { kinds = PARENTS, age = { 11, 11 }, bond = { 40, 100 }, w = 14, want = function(life, _, api) return api.gates(life) end }, "home", "Two Lunches", "It's the night before Rank Day. {fy} is making two lunches. 'This one's for if you get a good letter,' says {fy}. 'This one's for if you don't.' You look in both boxes. It's the same lunch.", {
		{ "Take the good-letter lunch", "You ate it in the queue. Egg, rice, one plum. You'd have known it anywhere.", { willpower = 2, bond = 4, mem = "You took the good-letter lunch, very calmly." } },
		{ "Take the other one", "'Just in case,' you said. {fy} laughed till a lid came off. You weren't half as scared after that.", { sanity = 4, bond = 6, mem = "You took the other lunch, and made them laugh." } },
		{ "'Now make one for you.'", "There were three boxes in the end. {fy} ate standing up, at six, by the window, with the light off.", { charisma = 2, bond = 9, mem = "You asked where their lunch was." } },
	}),
	-- a grandparent who isn't only sweeping
	card("fy_broom", { kinds = { "grandparent" }, age = { 8, 12 }, bond = { 55, 100 }, w = 12 }, "home", "What The Broom Is For", "{fy} sweeps the yard every morning at six. Today {fy} stops, turns the broom round, and taps you behind the knee. You're on the ground. You don't know how. 'That's not sweeping,' you say. 'No,' says {fy}.", {
		{ "'Again.'", "You went down eleven times. The twelfth time you stepped, and the broom hit the bucket. {fy} swept the rest of the yard with a very straight back.", { agility = 2, taught = true, bond = 6, mem = "You got up twelve times in one morning." } },
		{ "'Who taught you that?'", "'Somebody else who wasn't sweeping.' {fy} told you about a town that isn't on the map now. Then {fy} showed you where your feet go.", { intelligence = 1, taught = true, bond = 8, mem = "You asked about the town that isn't on the map." } },
		{ "Take the broom, and sweep", "You did the whole yard. {fy} sat down, for once, and watched somebody else do it wrong.", { vitality = 3, home = 3, bond = 4, mem = "You swept the yard, badly, all of it." } },
	}),
	-- out of work, and not saying so
	card("fy_pigeons", { kinds = PARENTS, age = { 9, 17 }, two = true, w = 5 }, "park", "Eight O'Clock", "{fy} goes to work at eight, same as ever: shined shoes, lunch in a bag. You've got the morning off, so you're on the bus that goes past the park. {fy} is on a bench there, in the good coat, giving the lunch to pigeons.", {
		{ "Get off, and sit down", "'It's been three weeks,' said {fy}. You shared what the pigeons had left. 'I got off at the wrong stop,' you said.", { job = "lost", bond = 11, mem = "You sat on the bench, and didn't ask." }, nil, "no money for lessons for a while" },
		{ "Stay on the bus", "At six the key went in the door. 'Good day?' you said. 'Busy,' said {fy}. There was a feather on the good coat. You picked it off.", { job = "lost", willpower = 2, bond = 4, mem = "You picked a feather off their coat, and said nothing." }, nil, "no money for lessons for a while" },
		{ "Tell {fy2} tonight", "It was a loud evening, and then a quiet one. In the morning there was a list on the fridge: three jobs, in two handwritings.", { bond = -7, other = 5, home = 3, mem = "You told on them. It helped. It still stings." } },
	}),
	-- a brother or sister wakes up different
	card("fy_washing", { kinds = { "sibling" }, their = { 13, 26 }, age = { 10, 40 }, hunts = false, two = true, w = 6, special = "family", want = function(life, _, api) return api.gates(life) end }, "home", "The Washing Machine", "Two in the morning. Something is thumping. {fy} is sitting on the washing machine in the dark. It's shaking. It isn't plugged in. There's about a hand of air between it and the floor. 'I can't make it stop,' says {fy}.", {
		{ "Climb up next to {fy}", "Two was too heavy for it. It came down with a bang. You sat up there till it got light, talking about socks. It has never washed better.", { wakes = true, bond = 12, mem = "You climbed up on the washing machine." } },
		{ "Wake everybody up", "They all stood round it in their pyjamas. {fy2} brought towels. Nobody knows why. On Monday you all went for the licence, all of you, in one queue.", { wakes = true, all = 4, home = 4, mem = "You woke everybody up, thank goodness." } },
		{ "'I'll help you hide it.'", "It's been spoons since then, mostly. They lean when {fy} walks past. You've both got very good at coughing.", { trouble = 3, bond = 9, mem = "You kept the thing about the spoons to yourself." }, nil, "nobody will know. Nobody will help, either" },
	}),
	-- somebody opens a shop
	card("fy_shop_sign", { kinds = { "sibling", "mother", "father", "parent" }, their = { 19, 64 }, age = { 16, 60 }, hunts = false, near = true, job = "fine", w = 5 }, "market", "Grand Opening", "{fy} has opened a shop. It sells everything, in no order. The sign over the door cost more than what's inside. It says GENERAL STROE. {fy} is standing under it with a pair of scissors and a ribbon, waiting for you to say something.", {
		{ "'It's perfect.'", "You bought a mop you didn't need. By summer the whole street called it the Stroe. People come from two stops away to see the sign.", { job = "shop", money = -1, bond = 9, mem = "You said the sign was perfect." } },
		{ "Point at the sign", "{fy} looked up. {fy} looked for a long time. It was right by lunch. You did it, on a ladder, in the rain, with a bread knife.", { job = "shop", vitality = 2, bond = 5, mem = "You went up the ladder in the rain." } },
		{ "Lend {fy} some money for shelves", "'It's a loan,' you said. 'It's a shelf,' said {fy}, and wrote your name on it. Shelf four. Beans.", { job = "shop", means = -1, bond = 11, home = 3, mem = "Shelf four has your name on it." } },
	}),
	-- the heating is off, and it's fashion
	card("fy_cold_flat", { kinds = OLD, age = { 19, 70 }, their = { 44, 99 }, near = true, bond = { 25, 100 }, w = 4, want = function(life, r) return not r.fy.live and life.home ~= false end }, "home", "Indoor Coats", "You drop in on {fy} without ringing first. {fy} opens the door in a coat, a hat and two scarves. 'Going out?' you say. 'No,' says {fy}. 'It's very good for you, cold.' There's a red letter under the fruit bowl.", {
		{ "Take the letter with you, and pay it", "In spring there was a card. 'The heating came back by itself,' it said. 'Strange.' There was a drawing of a radiator. It was smiling.", { means = -1, sent = 1, bond = 9, mem = "The heating came back by itself. They know it was you." } },
		{ "Keep your coat on, and stay", "You played cards in gloves, which is very hard. By nine you were both warm, or you both said so.", { bond = 11, sanity = 3, time = -1, mem = "You played cards in gloves." } },
		{ "'What's the letter?'", "'An old one.' You read out the date. 'Well,' said {fy}. You worked it out at the table, to the last coin, and it was a shorter winter for it.", { intelligence = 1, home = 3, bond = 3, mem = "You did the sums with them, and didn't sigh." } },
	}),
	-- where all that money went
	card("fy_tin", { kinds = OLD, age = { 24, 70 }, sent = 2, w = 16, special = "family" }, "home", "No Biscuits", "There's a biscuit tin on top of {fy}'s cupboard. You'd like a biscuit. Inside is all the money you ever sent home, in rolls, and round every roll a rubber band, and under every band the month. {fy} comes in with the tea. 'Ah,' says {fy}.", {
		{ "'This was for YOU.'", "'It was,' said {fy}. 'I had a lot out of it. I counted it every Sunday.' You had a row about it, a good one. The heating went on in the end.", { bond = 7, willpower = 1, home = 2, mem = "You shouted at them for not being cold enough to spend it." } },
		{ "Spend it on something daft for {fy}", "You bought a chair that goes up and down with a button. 'What a waste,' said {fy}. {fy} has been up twice today.", { bond = 12, sanity = 3, mem = "You bought the chair with the button." } },
		{ "Put the lid on. Ask for a biscuit", "There was a packet behind the rice. You had four each. Neither of you looked at the cupboard.", { bond = 9, sanity = 4, mem = "You put the lid back on." } },
	}),
	-- the sea, once
	card("fy_sea", { kinds = OLD, age = { 16, 70 }, two = true, w = 15, special = "family", want = function(life, r) return r.fy.w == "sea" and (life.career ~= nil or life.flags.licensed == true) end }, "bus", "Three Hours On The Train", "{fy} has never seen the sea. It's three hours by train. {fy} has packed for nine days: a lamp, an iron, four boiled eggs. 'You can't be too careful.' The train's at ten. Your phone buzzes. It's work. It says NOW.", {
		{ "Phone off. Get on the train", "{fy} stood in it up to the ankles, holding the lamp. 'It's bigger than they said.' {fy} said so again on the way home, and at Easter.", { wish = true, bond = 10, work = -6, sanity = 4, mem = "You took them to the sea. They took the lamp." } },
		{ "'Next week. I promise.'", "{fy} unpacked the iron first. 'It isn't going anywhere,' {fy} said, about the sea. The eggs stood on the side for a while.", { bond = -9, work = 6, means = 1, mem = "You said next week, about the sea." } },
		{ "Give {fy2} your ticket", "You got a photograph. Two people, one lamp, a lot of grey. Your name's on the back with theirs, as if you'd been there.", { wish = true, other = 7, bond = 2, mem = "You gave your ticket away, so they could go." } },
	}),
	-- something you brought home
	card("fy_claw", { kinds = { "child", "sibling" }, their = { 5, 12 }, age = { 14, 60 }, flags = { "licensed" }, w = 7 }, "home", "The Smell In The Small Room", "There's a smell in {fy}'s room. It isn't socks. You follow it to a shoebox under the bed. Inside, on cotton wool, is a claw as long as your hand. It must have come home on your coat. It has a name. The name is Kevin.", {
		{ "'Kevin needs fresh air.'", "You buried him by the wall at sunset. {fy} made a speech. It was mostly about you. It turns out the whole class knows who won.", { bond = 8, charisma = 1, mem = "You came to Kevin's funeral." } },
		{ "Boil it, varnish it, give it back", "It took all of Sunday, and the good pan. Kevin hangs over the bed now. {fy} has told him that he can stay if he's good.", { bond = 10, home = -2, mem = "You varnished Kevin." } },
		{ "Throw it out while {fy} is at school", "The box was back the next day, with the lid on and nothing in it. You check, sometimes. Still nothing.", { bond = -9, home = 3, mem = "You threw out Kevin." } },
	}),
	-- your number didn't copy over
	card("fy_number", { kinds = { "mother", "father", "parent", "sibling" }, their = { 16, 80 }, bond = { 0, 44 }, age = { 20, 70 }, w = 9 }, "street", "A New Phone", "You ring {fy}, for once. 'Hello?' says {fy}. 'Who's this, please?' Nobody means anything by it. {fy} has a new phone, and the numbers didn't all copy over. Yours didn't.", {
		{ "'It's me.'", "There was a pause, and a tap running. 'Me who?' Then: 'Oh. It's YOU.' You talked for two hours. When you hung up the tap was still going.", { bond = 15, sanity = 2, mem = "You rang. The bath ran over. It was worth it." } },
		{ "'Sorry. Wrong number.'", "'No trouble,' said {fy}. 'Wrap up warm.' {fy} says that to everybody. You'd forgotten that.", { bond = -4, willpower = 3, sanity = -3, mem = "Somebody rang, and said wrong number. They knew." } },
		{ "Go round and type it in yourself", "You put yourself under A, so you'd come first. 'You're not an A,' said {fy}. 'I am now,' you said. {fy} put a pan on.", { bond = 17, time = -1, mem = "You're under A in their phone." } },
	}),
}
