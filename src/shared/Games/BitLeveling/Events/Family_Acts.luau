--[[
	THE FAMILY, BY THEMSELVES (BitLeveling, ORIGINAL GAME CONTENT): they lock a door, pack a bag,
	move to the sea, move in with a budgie, write about you on the internet, go up on the roof at
	seventy. Family.luau decides when one comes and who it's about. Written with FamilyKit.luau.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local PARENTS = { "mother", "father", "parent", "guardian" }
local OLD = { "mother", "father", "parent", "guardian", "grandparent" }
local GROWN = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }

local function raids(life: any): number
	return life.gw and life.gw.counts and life.gw.counts.raids or 0
end

return {
	-- the licence, through a door: a talk
	card("fy_door", {
		kinds = PARENTS, age = { 12, 16 }, flags = { "licensed" }, w = 14,
		play = { kind = "talk", who = { fam = true, title = "Behind the door" }, start = "a", nodes = {
			a = { say = "It's only till you're thirty.", mood = "stern", replies = {
				{ "'That isn't funny.'", to = "safe" },
				{ "(Sit down against the door.)", to = "floor", warm = 2 },
				{ "'They'll just give me another one.'", to = "fee" },
			} },
			safe = { say = "I'm not being funny. I've put it somewhere safe. I'm sitting on it.", mood = "playful", replies = {
				{ "'What are you so scared of?'", to = "nearly", warm = 1 },
				{ "'Open the door. Please.'", to = "nearly" },
			} },
			floor = { say = "...Are you sitting on the floor? Get up. You'll catch cold.", mood = "soft", replies = {
				{ "'You first.'", to = "nearly", warm = 1 },
				{ "(Say nothing. Stay where you are.)", ends = 1 },
			} },
			fee = { say = "They charge for those.", mood = "stern", replies = {
				{ "'I've got money.'", ends = 2 },
				{ "'I didn't mean it.'", to = "nearly", warm = 1 },
			} },
			nearly = { say = "I rang that office. I asked how many of you come back. 'Nearly all of them,' he said. Nearly. What sort of a word is that?", mood = "sad", replies = {
				{ "'I'll only take the ones I can win.'", ends = 3 },
				{ "'It's a rotten word.'", ends = 1 },
				{ "'I'm going anyway.'", ends = 2 },
			} },
		} },
	}, "home", "Only Till You're Thirty", "The bathroom door's locked. {fy} is on the inside, and so is your licence. You can hear the tap running. {fy} always runs the tap when there's something you're not supposed to hear.", {
		{ "You stayed by the door", "The tap went off. After an hour the licence came out underneath, very slowly, with a plaster stuck on the back of it. The plaster's still there.", { bond = 9, sanity = 2, mem = "You sat outside the bathroom till it got dark." } },
		{ "You got yourself another one", "They do charge for those. The door was open when you got back. Nobody said anything till Sunday, and then it was about potatoes.", { bond = -8, willpower = 3, name = 1, mem = "You went and got another licence." } },
		{ "You put it in writing", "You wrote it on the back of a receipt, and pushed it under: only the ones you can win. A pen came back out, so that you could sign it.", { vow = true, bond = 6, mem = "You signed a promise on the back of a receipt." } },
	}),
	-- a brother or sister wants to come along
	card("fy_bag", { kinds = { "sibling" }, their = { 14, 60 }, age = { 15, 60 }, hunts = true, flags = { "licensed" }, w = 14, want = function(life, r)
		for _, m in (life.party and life.party.members) or {} do
			if m.rel == r.id then
				return false
			end
		end
		return true
	end }, "hall", "Nine Sandwiches", "{fy} is on your doorstep with a bag. In it there's rope, plasters, a whistle and nine sandwiches. 'I've read the rules,' says {fy}. 'It says anybody can be in a party. It doesn't say anybody GOOD.' There's egg on the rule book.", {
		{ "'Which ones are egg?'", "{fy} has been in your party ever since, and has blown the whistle twice. Both times {fy} was right.", { join = true, bond = 8, mem = "You asked which sandwiches were egg." } },
		{ "Pay for a good teacher first", "{fy} came back in the spring with a straight back and a very boring way of putting on boots. It turns out that's the right way.", { means = -1, up = true, bond = 6, mem = "You paid for somebody to teach them properly." }, nil, "One letter better" },
		{ "'One of us stays out of there.'", "{fy} gave you six of the sandwiches and went home. There's been somebody at the tape since then, at every Gate, with a whistle round their neck, not blowing it.", { bond = -4, willpower = 2, home = 2, mem = "You said one of you had to stay out." } },
	}),
	-- they move away
	card("fy_boxes", { kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, their = { 22, 88 }, age = { 20, 66 }, near = true, bond = { 35, 100 }, w = 4, want = function(_, r)
		return not r.fy.live
	end }, "hall", "That One", "{fy} is moving to a town with a beach and one bus. There are boxes all the way down the stairs, and {fy} has written on every one: PANS. BOOKS. HEAVY. THAT ONE. You pick up THAT ONE. It's everything you ever made at school.", {
		{ "Carry it down, and don't look", "{fy} put it on the front seat and did the belt up round it.", { away = true, bond = 8, mem = "You carried THAT ONE down, and never looked." }, nil, "Safe from anything that breaks here" },
		{ "'What if you didn't go?'", "{fy} sat down on HEAVY, and thought about it till it was dark. The boxes went back up one at a time. THAT ONE went first.", { home = 7, bond = 4, luck = -1, mem = "You asked them to stay, and they stayed." } },
		{ "Ask for a key to the new place", "'It doesn't lock,' said {fy}. You got one anyway, cut specially, with a fish on it. You've never needed it. You've used it eleven times.", { away = true, bond = 11, time = -1, mem = "You've got a key to a door that doesn't lock." } },
	}),
	card("fy_halfway", { kinds = GROWN, their = { 18, 95 }, age = { 20, 75 }, near = false, flags = { "licensed" }, w = 12 }, "bus", "Halfway", "It's four hours to {fy}'s, so you meet halfway, in a motorway café with one good table. {fy} is always early, and always orders for both of you. Your plate's there. So is your tea. They've both gone cold. You're two hours late. There was a Gate.", {
		{ "Eat it cold. All of it", "It was egg. {fy} got happier with every forkful, and then ordered you another.", { bond = 9, sanity = 2, mem = "You ate cold egg, and asked for more." } },
		{ "'There was a Gate.'", "'I know,' said {fy}. 'It was on that TV. I sat here and watched you be late.' {fy} had asked them to turn the sound off.", { bond = 4, willpower = 1, mem = "They watched you be late, on a café TV." } },
		{ "Bring {fy} the rest of the way", "{fy} stayed nine days, and cleaned something on each of them, and on the tenth sat down. 'I could live in a city,' said {fy}. 'Not this one.'", { bond = 7, home = 6, time = -1, mem = "You brought them home for nine days." } },
	}),
	-- they move in
	card("fy_budgie", { kinds = OLD, their = { 60, 96 }, age = { 24, 70 }, near = true, bond = { 45, 100 }, w = 6, want = function(life, r)
		return not r.fy.live and (life.home ~= nil or (life.flags.homeTier or 0) >= 1)
	end }, "home", "Only For The Weekend", "{fy} is staying for the weekend. {fy} has brought one case, one lamp and one budgie. 'He doesn't travel well,' says {fy}, and hangs him in your window. On Monday {fy}'s name is on your letterbox, in pencil. 'Pencil doesn't count,' says {fy}.", {
		{ "Go over it in pen", "The budgie can say two things now. One of them is your name. The other is 'shoes'.", { live = true, home = 8, bond = 9, mem = "You went over their name in pen." } },
		{ "Give {fy} the big room", "You're in the small one. It gets the sun till nine. You can lie there and hear two people and a bird all being told to wipe their feet.", { live = true, bond = 14, home = 5, body = -3, mem = "You gave them the big room." } },
		{ "Rub it out, kindly", "{fy} went home on Wednesday. The budgie stayed. 'He's used to you,' said {fy}, and comes to see him on Sundays, and stays for lunch.", { bond = 3, sanity = 2, mem = "You kept the budgie." } },
	}),
	-- somebody of fifty-eight
	card("fy_jam_jars", { kinds = { "mother", "father" }, their = { 45, 66 }, age = { 16, 60 }, hunts = false, w = 4, special = "turn", want = function(life, _, api)
		return api.gates(life)
	end }, "hunter_office", "That Explains The Jam Jars", "{fy} put a hand on the machine at the licence office, to do up a shoe, and it rang. It rang like a till. They've done it again, twice. {fy} is {fyTheir}, and an E. {fy} looks at both hands. 'Well,' says {fy}. 'That explains the jam jars.'", {
		{ "'You're going nowhere near one.'", "'No, no,' said {fy}. That afternoon {fyHe} carried the washing machine up four floors by {fyHim}self, humming.", { wakes = 1, bond = 2, home = 3, mem = "You said no Gates. The washing machine went up by itself." } },
		{ "Queue with {fyHim} for the card", "The clerk asked for next of kin, and you both said each other. The photograph is terrible. It's in {fyHis} wallet, in front of the one of you.", { wakes = 1, bond = 10, mem = "You stood in the queue together, and both said each other." } },
		{ "'Show me how you open them.'", "You'd always thought it was the wrists. It's what you do with your breath, just before. You've opened worse things than jars that way since.", { wakes = 1, strength = 3, bond = 5, mem = "You asked how to open a jam jar, properly." } },
	}),
	-- a member of the public
	card("fy_three_stars", { kinds = OLD, their = { 38, 92 }, age = { 16, 60 }, flags = { "licensed" }, w = 7, want = function(life)
		return raids(life) >= 3
	end }, "home", "Three Stars", "Somebody has written under the video of your last Gate. Three stars. 'Very brave. No scarf. The tall one should let the young one go first sometimes. Good boots.' It's signed A Member Of The Publik. You only know one person who spells it like that.", {
		{ "Answer: 'Thank you. Noted.'", "'Somebody wrote back to me,' said {fy} at supper, very casually. 'Very polite. A good home, I expect.'", { charisma = 1, bond = 6, name = 2, mem = "You wrote back. You were very polite." } },
		{ "Wear the scarf to the next one", "Four stars. It said: 'Better.'", { bond = 10, home = 2, mem = "You wore the scarf. Four stars." } },
		{ "Ring up about the other two stars", "'I can't discuss it,' said {fy}. 'I'm a member of the public.' There was a TV on behind {fy}. It was your Gate again.", { sanity = 5, bond = 3, mem = "You rang to complain about two stars." } },
	}),
	-- how much flour
	card("fy_enough", { kinds = OLD, their = { 42, 96 }, age = { 13, 60 }, near = true, bond = { 45, 100 }, w = 6 }, "home", "Enough", "You ask {fy} how to make the dumplings. 'Flour,' says {fy}. How much? 'Enough.' And water? 'Till it's right.' And how long for? {fy} looks at you as if you'd asked how long a street is. 'Till you've finished talking,' says {fy}.", {
		{ "Write it down exactly like that", "It's on your wall. 'Enough. Till it's right. Till you've finished talking.' Yours come out like stones. But they're your stones.", { home = 5, bond = 6, mem = "You wrote it down word for word." } },
		{ "Weigh everything {fy} picks up", "Four hundred and ten grams, every time, to the gram. You never told {fy}. It would be like telling somebody how they walk.", { intelligence = 2, bond = 3, mem = "You weighed the flour, and thought nobody saw." } },
		{ "Stand next to {fy} and do it", "It isn't in your head at all. It's in your shoulder. Round about midnight {fy} stopped looking at your hands. Then you ate all of them.", { meal = true, bond = 9, time = -1, mem = "You stood at the table and did it till midnight." } },
	}),
	-- who rings who
	card("fy_arrows", { kinds = OLD, their = { 36, 90 }, age = { 16, 60 }, two = true, flags = { "licensed" }, mood = { "fine", "close" }, w = 7, want = function(life)
		return raids(life) >= 4
	end }, "home", "The Last Arrow", "When you come out of a Gate you ring {fy}. {fy} rings {fy2}, {fy2} rings the shop, the shop rings the street. It's on a card by the phone, with arrows. Today you forgot. It's been three hours. There's one more arrow at the bottom, that you'd never seen. It points to: hospitals.", {
		{ "Ring them all now, one by one", "It took the whole evening. The man from the fish shop cried, and you'd only ever bought one fish from him.", { all = 5, name = 2, sanity = -2, mem = "You rang everybody on the card, and said sorry to each." } },
		{ "Put an alarm on your boot", "It goes off after every Gate, and sometimes in the middle. The monsters don't like it either.", { all = 4, home = 4, luck = -1, mem = "There's an alarm on your boot now." } },
		{ "'I can't ring every single time.'", "'No,' said {fy}. The card stayed up. Somebody has gone over the last arrow again, in red.", { willpower = 2, all = -4, home = -2, mem = "You said you can't ring every time." } },
	}),
	-- my hero
	card("fy_mr_bae", { kinds = { "child" }, their = { 6, 11 }, age = { 22, 60 }, flags = { "licensed" }, w = 12 }, "school", "My Hero", "{fy}'s class has written about heroes, and {fy}'s is up on the wall. You've put on the good coat. 'My hero is very brave,' it says. 'My hero goes out in all weathers, and has never said no to anybody.' You get your phone out. 'My hero is Mr Bae. He drives the bus.'", {
		{ "Ask to meet Mr Bae", "He let you wear the hat. He IS very brave. You'd never seen that roundabout from the front.", { bond = 9, charisma = 1, mem = "You went to meet Mr Bae." } },
		{ "Read it to the very end", "'I have got another one who goes in Gates,' it said, right at the bottom, very small. 'But I am not saying who. It might make them go more.'", { bond = 6, sanity = -2, willpower = 2, mem = "You read it right to the end." } },
		{ "Take the picture anyway", "It's on the fridge. Mr Bae has got one too. He rings his bell twice now, when he goes past your street.", { home = 5, luck = 1, mem = "Mr Bae is on the fridge." } },
	}),
	-- the thing you do when it goes wrong
	card("fy_sofa", { kinds = { "child", "sibling" }, their = { 8, 17 }, age = { 16, 60 }, flags = { "licensed" }, near = true, w = 7, want = function(life, r)
		return life.age > (r.age or 0)
	end }, "home", "Move The Sofa", "{fy} wants you to teach something. Not the big shiny thing. 'The thing you do when it goes wrong,' says {fy}. Nobody has ever asked you for that one. You have to stop, and think about where you put your feet. You move the sofa.", {
		{ "Teach {fy} how to fall over", "It took eleven goes and a lamp. In March {fy} came off a bike in front of a van, rolled, stood up, and said 'Ha.' You had to go and sit down.", { bond = 9, agility = 1, home = -2, mem = "You taught them how to fall over." } },
		{ "Teach {fy} to run, and where to", "Front door to shelter: four minutes ten. {fy} has got it down to three. You've never been so proud of anybody for leaving.", { bond = 6, home = 5, mem = "You timed them to the shelter till it was three minutes." } },
		{ "'When you're older.'", "'You weren't,' said {fy}. It's true. You weren't.", { bond = -6, willpower = 2, sanity = -2, mem = "You said when you're older. They're keeping count." } },
	}),
	-- up there
	card("fy_roof", { kinds = OLD, their = { 66, 94 }, age = { 18, 70 }, near = true, w = 6 }, "rooftop", "I Am There", "{fy} is {fyTheir}, and on the roof. There's a ladder. The picture on the TV is bad, and {fy} is putting it right, with a coat hanger and no doubt at all. 'Stay THERE,' you shout. 'I AM there,' {fy} shouts back.", {
		{ "Go up as well", "It's a very good view. You'd had no idea. The two of you watched the lights come on, and nobody mended anything.", { bond = 11, sanity = 3, body = -2, mem = "You came up on the roof, and forgot the TV." } },
		{ "Hold the ladder, and say nothing", "It took an hour and a half. You've stood in front of things with nine eyes and been less scared. The picture's worse.", { bond = 5, willpower = 3, mem = "You held the ladder, and never said a word." } },
		{ "Buy {fy} a new TV", "{fy} was very pleased with it. {fy} stands the old one on it.", { means = -0.5, sent = 1, bond = 4, home = 2, mem = "You bought a very good stand for the old TV." } },
	}),
	-- a word with the guild
	card("fy_hot_lunch", { kinds = OLD, their = { 40, 92 }, age = { 16, 60 }, near = true, bond = { 50, 100 }, flags = { "licensed" }, w = 6, want = function(life)
		return type(life.gd) == "table" and life.gd.guild ~= nil
	end }, "office", "And A Hot Lunch", "There's a meeting going on at your guild. You look in through the glass. Your guild master is standing up. {fy} is in the guild master's chair, with a list. '...AND a hot lunch,' says {fy}. The guild master is writing it down.", {
		{ "Back away, very quietly", "There's hot lunch on Tuesdays and Thursdays now. The whole guild thinks somebody important complained. Somebody did.", { meal = true, work = 4, bond = 4, mem = "You saw them at your guild, and pretended you hadn't." } },
		{ "Go in and introduce everybody", "'We've met,' said the guild master, faintly. {fy} is on a committee now. Nobody can remember voting.", { charisma = 2, bond = 7, name = 2, mem = "You introduced them to your guild master. Too late." } },
		{ "'You can't DO this.'", "{fy} took you home by the sleeve. The next day there was hot lunch. Nobody at the table would look at you.", { bond = -6, willpower = 2, work = -2, home = 1, mem = "You were ashamed of them, for about a day." } },
	}),
	-- who held the camera
	card("fy_camera", { kinds = GROWN, their = { 12, 96 }, age = { 12, 75 }, w = 9, special = "family", want = function(life)
		for _, x in life.relations or {} do
			if not x.alive and type(x.fy) == "table" and x.fy.gone then
				return true
			end
		end
		return false
	end }, "home", "Somebody's Missing", "It's a photograph of all of you on a beach. You're all laughing at somebody. You and {fy} are trying to work out who's missing. You count, and you count again. Then {fy} puts a finger on the empty sand in front. 'Somebody had to hold the camera,' says {fy}.", {
		{ "Put it at the front of the album", "You look for {fyLost} in the other ones now. There's a thumb, on the edge of one. You put that next to it.", { bond = 6, sanity = 4, mem = "You found a thumb in the corner of a photograph." } },
		{ "Ask what was so funny", "{fy} told you. It was about a crab. You'd heard it before, and you'd always thought it was about somebody else.", { bond = 9, home = 3, mem = "You asked what was so funny. It was a crab." } },
		{ "Take one like it. You hold it", "They're all laughing at you. When you look at it you can still hear what you said.", { all = 5, charisma = 1, mem = "You held the camera." } },
	}),
	-- a cutting, and nothing else
	card("fy_ruler", { kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, their = { 16, 92 }, bond = { 0, 44 }, age = { 18, 70 }, flags = { "licensed" }, w = 10, want = function(life)
		return raids(life) >= 1
	end }, "home", "Nobody Seriously", "There's an envelope with no note in it. There's just a cutting from the paper, about your last Gate, cut out very straight. One line has been underlined in pencil: 'Nobody was seriously hurt.' You know that ruler. You did your homework with it.", {
		{ "Send one back", "You cut out the weather for {fy}'s street, and underlined 'dry'. There's been an envelope every month since. Nobody has written a word on any of them.", { bond = 13, mem = "You send each other the newspaper, with nothing written on it." } },
		{ "Ring. Say it was only a scratch", "'WHAT was only a scratch?' said {fy}. You were shouted at for an hour. It was wonderful.", { bond = 18, sanity = 2, mem = "You rang about a scratch, and got shouted at for an hour." } },
		{ "Put it with the others", "There are nineteen now. You've never told anybody that you keep them. They're in order.", { willpower = 3, sanity = 1, mem = "They send cuttings. They don't know if you get them." } },
	}),
	-- a bus station two towns away
	card("fy_bun", { kinds = { "grandparent", "mother", "father", "parent", "guardian" }, their = { 72, 97 }, age = { 16, 75 }, near = true, w = 6, special = "turn" }, "bus", "Wanting Your Supper", "A man rings you from a bus station two towns away. 'I've got somebody here,' he says. 'Lovely. A bit lost. Keeps telling me you'll be wanting your supper.' It's {fy}. You can hear {fy} telling him to do up his coat.", {
		{ "'Don't move. Twenty minutes.'", "It took you forty. They were sharing a bun. 'THERE you are,' said {fy}, as if it had been you who was lost. You let it have been you.", { bond = 10, sanity = -2, mem = "You were lost, and they found you. That's how they tell it." } },
		{ "Ask him to find the right bus", "He did better than that. He came too. His name's Mr Ko, and he's been to lunch twice.", { luck = 2, home = 3, bond = 2, mem = "You sent them home with Mr Ko. They like Mr Ko." } },
		{ "Sew your number into {fy}'s coat", "And the street, and the bus. In the winter you found {fy}'s in yours, in the same place, in very small neat stitches.", { bond = 7, home = 4, mem = "Your number's in their coat. Theirs is in yours." } },
	}),
}
