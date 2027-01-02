--[[
	THE LIFE'S OWN STORY: OTHER WAYS IT GOES (BitLeveling, ORIGINAL GAME CONTENT; LifeStory.luau and WorldStory.luau
	deal them). The owner: "story also nearly is the same every single life i have played". Where every life had the
	one card (the red circle, the box in the hall, the walk home, who comes back, a year after a loss), it has one of
	several now, and something else happens in each. What a later card reads is the same flag:

		ls_forecast_2 / _3     ls_fc_people, ls_fc_drill, ls_fc_doors
		ls_morning_*_2         ls_peak_done
		ls_box_2 / _3          ls_box_family, ls_box_pal, ls_box_street
		ls_last_2 / _3         ls_end_*, ls_ended
		mem_*                  (Memory.luau: {memWho}, {memWhere}, {memAgo})
	Which one comes: LifeStory's oneOf and echo, by what this player has gone longest without (Variety.least).
]]
local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card
local out = {}
local function add(e: any)
	table.insert(out, e)
end

-- ══ 2. THE WALK HOME ══
add(card("ls_walk_high_3", "market", "One Free Bun", "The orb gave you {lsRank}. It gave {lsPal} an E. The baker gives every new Hunter a bun with their rank on it in icing. Yours is enormous. {lsPal}'s would fit in a matchbox.", {
	{ "Cut yours in half", { charisma = 1, person = { role = "pal", bond = 15 }, page = "The orb gave you more than {lsPal}. You cut your bun in half.", log = "Half a letter each. 'Now nobody can read what we are,' said {lsPal}, with icing on their chin." } },
	{ "Trade buns", { luck = 1, person = { role = "pal", bond = 12 }, page = "The orb gave you more than {lsPal}. You traded buns.", log = "{lsPal} couldn't finish it. You were starving till supper. They've never forgotten that you didn't say so." } },
	{ "'Race you to the bridge.'", { agility = 2, person = { role = "pal", bond = 8 }, page = "The orb gave you more than {lsPal}. They still beat you to the bridge.", log = "You had mana in your legs. {lsPal} had a shortcut. 'E,' they said, sitting on the bridge, 'is for early.'" } },
}, { gate = true }))
add(card("ls_walk_low_3", "school", "Two Lines", "The orb gave you {lsRank}. It gave {lsPal} a C. On Monday there are two lines in the school yard: one for the guild scouts, and one for lunch. {lsPal} is in the wrong one. They're in yours.", {
	{ "Push them into the other line", { willpower = 2, person = { role = "pal", bond = 8 }, page = "{lsPal} got the better rank. You pushed them into the scouts' line.", log = "'I don't know what to say to them,' said {lsPal}. 'Say hello,' you said. They got three offers. They saved you the free pen." } },
	{ "Share your lunch", { charisma = 1, person = { role = "pal", bond = 14 }, page = "{lsPal} got the better rank, and ate lunch with you.", log = "The scouts waited. {lsPal} had seconds. One of the scouts came and sat down in the end, and asked if anyone wanted his egg." } },
	{ "Go to the scouts yourself", { intelligence = 1, willpower = 1, person = { role = "pal", bond = 4 }, page = "{lsPal} got the better rank. You walked up to the scouts anyway.", log = "'You're not on the list,' said the scout. 'Put me on,' you said. She wrote your name at the bottom, and underlined it." } },
}, { gate = true }))
add(card("ls_walk_same_3", "park", "The Last Crust", "You got {lsRank}, and {lsPal} got the same. An old Hunter is feeding the ducks. 'Same rank,' he says. 'I had a friend with the same rank. We always said we'd see who'd stop first.' He throws the last crust. 'I lost.'", {
	{ "Say the same to {lsPal}", { willpower = 2, person = { role = "pal", bond = 10 }, page = "You and {lsPal} got the same rank, and promised to see who'd stop first.", log = "You shook on it. The old man was the witness. He wrote it on a bread bag." } },
	{ "Ask what happened to his friend", { intelligence = 1, sanity = 1, person = { role = "pal", bond = 10 }, page = "An old Hunter told you and {lsPal} about his friend.", log = "'He's over there,' said the old man. 'He's the one with the better bench.' The two of them waved at each other, quite rudely." } },
	{ "'We'll stop together.'", { charisma = 1, person = { role = "pal", bond = 16 }, page = "You and {lsPal} promised to stop on the same day.", log = "{lsPal} went red. The ducks didn't care. The old man got out another crust, and broke it in two." } },
}, { gate = true }))

-- ══ 4. THE LAST POCKET ══
local pocket = {
	{ "Something from home", { sanity = 2, setFlags = { "ls_pk_photo", "ls_pocket" }, page = "You packed for the worst day. You took a photo from home.", log = "It's a bad photo. Somebody's moving, and somebody's shouting about it. {lsMentor} said it was the right one." } },
	{ "A second whistle", { intelligence = 1, setFlags = { "ls_pk_whistle", "ls_pocket" }, page = "You packed for the worst day. You took two whistles.", log = "'One's for you,' said {lsMentor}. 'Who's the other for?' You said you didn't know yet. That was the right answer as well." } },
	{ "Leave it empty", { agility = 1, setFlags = { "ls_pk_empty", "ls_pocket" }, page = "You packed for the worst day, and left one pocket empty.", log = "{lsMentor} zipped it up for you, very gently, with nothing in it." } },
}
add(card("ls_pocket_h_3", "gate_street", "What He Carried", "A Hunter you didn't know has retired. His bag's on the table at the tape: take what you like. The team takes the rope, and the good knife. {lsMentor} holds up the bag. There's one pocket he'd never used. 'So what goes in yours?'", pocket, { gate = true }))
add(card("ls_pocket_c_3", "market", "Forty Seconds", "The siren went at noon, and it was only a test. You got to the shelter in forty seconds with a frying pan. 'Why a frying pan?' asks {lsMentor}. You don't know. They buy you a proper bag on the way home. It's got one pocket too many.", table.clone(pocket), { gate = true }))

-- ══ 7. THE FORECAST, AND THE MORNING ══
add(card("ls_forecast_2", "school", "What The Birds Did", "All the birds left {district} on Tuesday. A woman from the Association sits down at your table with a thermos. 'It's under the school,' she says. 'It isn't open yet. It'll be at night when it is. Nobody's supposed to know. I've got a son there.'", {
	{ "Tell everyone you trust", { charisma = 1, setFlags = { "ls_fc_people" }, page = "All the birds left {district}. You told everyone you trusted.", log = "You'd thought it would be five people. It was a list. You had to turn the paper over." }, "The people you helped will be asked." },
	{ "Practice walking the children out", { intelligence = 1, setFlags = { "ls_fc_drill" }, page = "All the birds left {district}. You taught a whole school to walk out in the dark.", log = "You called it the Mole Game. Two hundred children, hand in hand, eyes shut, no talking. Her son was at the front. He won." }, "Fewer people get hurt." },
	{ "Pay for steel under the school", { money = -25, setFlags = { "ls_fc_doors" }, page = "All the birds left {district}. You put a steel floor under the school.", log = "You told them it was for dancing. They've started dancing." }, "-25 million won", { min = { money = 25 } } },
}, { gate = true }))
add(card("ls_forecast_3", "home", "The Letter With Your Handwriting", "A builder found it inside the wall. It's to you. It's in your handwriting, and you've never written it. 'IT COMES UP IN {district},' it says. 'AT NIGHT. YOU HAVE A FEW YEARS. I DIDN'T ASK FOR HELP. ASK FOR HELP.'", {
	{ "Ask for help", { willpower = 1, charisma = 1, setFlags = { "ls_fc_people" }, page = "A letter in your own hand told you to ask for help. You did.", log = "You were bad at it. You said 'never mind' eleven times. They all came round anyway, to find out what you didn't want." }, "The people you helped will be asked." },
	{ "Do what the letter-writer didn't: plan", { intelligence = 2, setFlags = { "ls_fc_drill" }, page = "A letter in your own hand warned you. You walked the whole street through the night to come.", log = "You drew every stair in the street. You found a way out through the laundry that nobody knew about, not even the laundry." }, "Fewer people get hurt." },
	{ "Brick the letter back in, with an answer", { luck = 2, sanity = 2, setFlags = { "ls_fc_people" }, page = "You got a letter from yourself, and you wrote back.", log = "'THANK YOU,' you wrote. 'WHAT SHOULD I BRING?' In the morning there was a smell of wet paint, and under your answer, one word: SOUP." } },
}, { gate = true }))
add(card("ls_morning_many_2", "school", "Too Many For Breakfast", "Morning. The school hall was for forty. There are three hundred in it, and {lsCrewShort} are frying eggs on a door. Somebody's put a list on the wall, EVERYONE WHO IS ALL RIGHT. There isn't a second list. Nobody needed one.", {
	{ "Sign it", { sanity = 8, willpower = 1, setFlags = { "ls_peak_done" }, page = "In the morning there was one list, and everybody was on it.", log = "You were number three hundred and one. Your hand shook so much it looks like somebody else's name. They cheered anyway." } },
	{ "Eat an egg", { sanity = 7, vitality = 3, setFlags = { "ls_peak_done" }, page = "In the morning everyone was there, and there were eggs.", log = "It tasted of door. You've had dinners since that cost a month's pay. You'd swap all of them." } },
}, { flags = { "ls_crew_many" } }))
add(card("ls_morning_few_2", "clinic", "The Waiting Room", "Morning. You're the only one in the waiting room with any shoes on. {lsCrewShort} are asleep on each other. {lsHurt} is in the third room. A doctor comes out, looks at all of you, and goes to find the good biscuits. So it's good news.", {
	{ "Go in and be rude to {lsHurt}", { sanity = 4, charisma = 1, setFlags = { "ls_peak_done" }, page = "In the morning {lsHurt} was in the third room, and would be fine.", log = "'You look terrible,' you said. 'You should see the other door,' said {lsHurt}. You both laughed till a nurse came." } },
	{ "Carry everybody home", { strength = 1, sanity = 3, setFlags = { "ls_peak_done" }, page = "In the morning you got everyone home, one by one.", log = "Six streets, four pairs of stairs, and one goldfish. You slept on the last person's floor. They put a blanket on you with trains on it." } },
}, { flags = { "ls_crew_few" } }))
add(card("ls_morning_none_2", "gate_street", "The Only Footprints", "Morning. There's gray dust from one end of the street to the other, and one line of footprints in it, going back and forth, back and forth, to every door. They're yours. {lsHurt} is in the hospital. Everybody else is looking at the footprints.", {
	{ "Sweep the street", { willpower = 2, sanity = 2, setFlags = { "ls_peak_done" }, page = "You'd done the long night alone. In the morning you swept up.", log = "You'd done ten feet when somebody came out with another broom. By the corner there were twenty of you. Nobody had come in the night. They all came for that." } },
	{ "Visit {lsHurt}", { charisma = 2, sanity = 3, setFlags = { "ls_peak_done" }, remember = { k = "kind", what = "the one you couldn't reach in time", where = "the end of the street" }, page = "You'd done the long night alone. You went to see the one you couldn't reach in time.", log = "'You came back four times,' said {lsHurt}. 'I counted the boots.' You'd thought that it was three." } },
}, { flags = { "ls_crew_none" } }))

-- ══ 8. WHAT YOU LEAVE ══
add(card("ls_box_2", "market", "The Whole Lot For A Coin", "You've got a stall at the Sunday market, for one day. Everything must go. A girl has picked the one box you'd meant to hide under the table. {lsBox} 'How much?' she says. 'For all of it?'", {
	{ "'It's for my family. Sorry.'", { sanity = 5, luck = 1, setFlags = { "ls_box_family" }, page = "You nearly sold the box. You gave it to {lsHeir}.", log = "You closed the stall and walked it over to {lsHeir} the same night. Somebody had to hold it on the bus. {lsHeirC} wouldn't put it down." } },
	{ "Ring {lsPal} first", { sanity = 5, charisma = 1, setFlags = { "ls_box_pal" }, person = { role = "pal", bond = 10 }, page = "You nearly sold the box. {lsPal} came and bought it.", log = "{lsPal} came in their slippers, paid one coin, and made you write a receipt. It's framed." }, nil, { flags = { "ls_has_pal" } } },
	{ "'One coin. And you have to ask me about it.'", { charisma = 2, sanity = 4, setFlags = { "ls_box_street" }, page = "You sold the box to a girl at the market, for a coin and nine questions.", log = "She asked nine questions. She comes by on Sundays with more. Half the street knows what's in that box now." } },
}))
add(card("ls_box_3", "office", "The Museum Rings", "The city museum is doing a room about your street. They've got a case with a light in it, and nothing to put inside. 'Have you got anything?' asks the young man. You've got one box. {lsBox}", {
	{ "Lend it. {lsHeirC} holds the key.", { sanity = 4, charisma = 1, setFlags = { "ls_box_family" }, page = "Your box is in the museum. {lsHeirC} has the key to the case.", log = "The card says 'ON LOAN FROM THE FAMILY'. {lsHeirC} goes in on free days to dust it, and tells people things that aren't on the card." } },
	{ "'Put {lsPal}'s name on the card as well.'", { sanity = 5, setFlags = { "ls_box_pal" }, person = { role = "pal", bond = 14 }, page = "Your box is in the museum, with two names on the card.", log = "{lsPal} went to look, and came back very quiet. 'They spelled me right,' said {lsPal}." }, nil, { flags = { "ls_has_pal" } } },
	{ "Take the glass out of the case", { charisma = 2, luck = 1, setFlags = { "ls_box_street" }, page = "Your box is in the museum, and anybody can touch it.", log = "They argued for a month. Now it's the only room where people are allowed to pick things up. It's always full, and nothing's ever gone missing." } },
}))
add(card("ls_last_2", "school", "Somebody Who Was There", "They've asked you to the school, to talk for ten minutes. There's a microphone, and it squeaks. Ninety children on the floor. You had some notes. You've left them on the bus. 'What was it LIKE?' says somebody at the front.", {
	{ "Start with {lsPal}", { sanity = 8, setFlags = { "ls_end_pal", "ls_ended" }, remember = { k = "deed", what = "ten minutes at a school", where = "the school hall" }, page = "At the end you told ninety children about {lsPal}, and a promise to {lsPromise}.", log = "You talked for an hour. At the back two of them were making a promise of their own. You could tell by the spit." } },
	{ "Show them how to stand at a door", { sanity = 8, setFlags = { "ls_end_night", "ls_ended" }, remember = { k = "deed", what = "ten minutes at a school", where = "the school hall" }, page = "At the end you showed ninety children how to hold a door.", log = "You used the real door. Ninety of them on one side, and you on the other. You let them win. You had to, a bit, by then." }, nil, { flags = { "ls_peak_done" } } },
	{ "Tell them about {lsRival}", { sanity = 8, setFlags = { "ls_end_rival", "ls_ended" }, remember = { k = "deed", what = "ten minutes at a school", where = "the school hall" }, page = "At the end you told ninety children about {lsRival}.", log = "'Who won?' they all said. You thought about that for so long that the microphone squeaked. 'We're still playing,' you said." } },
	{ "'What's it like being you?'", { sanity = 8, charisma = 2, setFlags = { "ls_end_quiet", "ls_ended" }, page = "At the end, you asked them instead.", log = "It took all afternoon. One of them has a snail. You wrote everything down, and the headmaster asked if he could have a copy." } },
}))
add(card("ls_last_3", "bus", "The Last Stop", "You've gone past your stop. The driver has turned the big lights off and left one on, over you. 'End of the line,' she says. She's not in a hurry. She gets her sandwiches out. 'Go on, then,' she says. 'You look like you've got a story.'", {
	{ "The one with {lsPal} in it", { sanity = 8, setFlags = { "ls_end_pal", "ls_ended" }, remember = { k = "deed", what = "a story on the last bus", where = "the end of the line" }, page = "At the end you told a bus driver about {lsPal}, and a promise to {lsPromise}.", log = "She drove you all the way home, off her route, with the sign saying SORRY. 'So did you do it?' she asked at your door. You were still smiling in bed." } },
	{ "The one about the long night", { sanity = 8, setFlags = { "ls_end_night", "ls_ended" }, remember = { k = "deed", what = "a story on the last bus", where = "the end of the line" }, page = "At the end you told a bus driver about the long night. She'd been there.", log = "She stopped chewing. 'Number nine,' she said. 'Third floor. You told me to hold on to the rail.' She'd been six." }, nil, { flags = { "ls_peak_done" } } },
	{ "The one with {lsRival} in it", { sanity = 8, setFlags = { "ls_end_rival", "ls_ended" }, remember = { k = "deed", what = "a story on the last bus", where = "the end of the line" }, page = "At the end you told a bus driver about {lsRival}.", log = "'I know them,' she said. 'Tuesdays. Same seat. Goes past their stop as well.' You went back on the Tuesday." } },
	{ "Share the sandwiches", { sanity = 8, luck = 2, setFlags = { "ls_end_quiet", "ls_ended" }, page = "At the end you shared a sandwich at the end of the line, and didn't say much.", log = "Cheese and pickle. You could see the whole city from there, all lit up. 'That's us,' she said, after a bit. 'That's all of us.'" } },
}))

-- ══ WHAT BECOMES OF {lsRival} ══
add(card("lsr_end_ally_2", "gate_street", "Two Tickets", "{lsRival} has bought two tickets for the boat that goes all the way round. 'It was cheaper than one,' they say, which can't be true. You've never spent longer than a fight together. It's eleven weeks.", {
	{ "Pack", { luck = 2, sanity = 5, page = "You went round the world with {lsRival}, who used to be your rival.", log = "You argued about the map in nine countries. You've got one photo with both of you in it. You're both pointing, different ways." } },
	{ "'Send me a card from everywhere.'", { charisma = 1, sanity = 4, page = "{lsRival} went round the world, and wrote to you from all of it.", log = "Forty-one cards. Every one says 'You'd have hated it.' The last one says 'You'd have liked this one.'" } },
}, { flags = { "ls_rival_ally" } }))
add(card("lsr_end_even_2", "hunter_training", "The Last Score", "{lsRival} kept count. All of it, since school, in one thin notebook. It's four hundred and six each. They've got it open on the table, with a pencil. 'One more,' they say. 'Anything you like. You pick.'", {
	{ "Who can sit still the longest", { willpower = 2, sanity = 4, page = "You and {lsRival} sat still to settle it. It's still going.", log = "It got dark. Somebody brought a blanket for each of you. Neither of you has ever said it's over." } },
	{ "Tear out the page", { sanity = 5, charisma = 1, page = "You tore the last page out of {lsRival}'s notebook.", log = "'You can't do that!' said {lsRival}. Then they tore out the one before it. By midnight there was only the cover left." } },
}, { flags = { "ls_rival_even" } }))
add(card("lsr_end_enemy_2", "street", "The House For Sale", "{lsRival} is moving away. There's a van, and nobody helping. They see you across the road. They've got one end of a sofa. They stand there, holding it up, with nobody on the other end, and they won't ask.", {
	{ "Take the other end", { strength = 1, sanity = 5, person = { role = "rival", bond = 35 }, page = "{lsRival} was moving away. You took the other end of the sofa.", log = "'Left,' said {lsRival}. 'MY left.' It was all you said to each other. At the end they gave you a lamp you'd once broken." } },
	{ "Hold the door of the van", { willpower = 1, sanity = 2, page = "{lsRival} was moving away. You held the door.", log = "It was windy, so it was a help. They nodded at the door. The door nodded back." } },
	{ "Watch till they've gone", { sanity = -3, intelligence = 1, page = "{lsRival} moved away. You watched from across the road.", log = "It took them two hours on their own. They got it in. You noticed you'd been holding your breath on the corners." } },
}, { flags = { "ls_rival_enemy" } }))

-- ══ WHAT COMES BACK ══
local A = { minAge = 14 }
add(card("mem_kind_3", "street", "The Wrong Statue", "They're putting up a statue, and {memWho} was asked who it should be. You met at {memWhere}, {memAgo}. So there you are in the square in gray stone, holding a loaf. You've never held a loaf like that in your life.", {
	{ "Pose next to it", { charisma = 2, sanity = 3, person = { role = "mem", kind = "friend", bond = 58 }, page = "{memWho} had a statue made of you, with a loaf.", log = "A tourist asked you to move, because you were spoiling the picture." } },
	{ "'Make it of all of them.'", { willpower = 2, luck = 1, person = { role = "mem", kind = "friend", bond = 60 }, page = "{memWho} wanted a statue of you. It's of the whole street now.", log = "There are nineteen people and a dog. You're at the back. Somebody's put a real scarf on the dog." } },
}, { minAge = 24 }))
add(card("mem_kind_4", "gate_street", "Stuck In The Mud", "Your car's in a ditch, it's raining, and it's nowhere. A tractor stops. The driver gets down, looks at the wheel, looks at you, and starts to laugh. It's {memWho}. {memWhereC}. {memAgoC}. 'My turn,' they say.", {
	{ "Push while they pull", { strength = 1, sanity = 3, person = { role = "mem", kind = "friend", bond = 60 }, page = "{memWho} pulled you out of a ditch. 'My turn,' they said.", log = "It came out with a noise like a wet boot. You were mud from the eyebrows down. They had soup at the farm." } },
	{ "Ride home on the tractor", { luck = 2, person = { role = "mem", kind = "friend", bond = 62 }, page = "{memWho} drove you home on a tractor, at nine miles an hour.", log = "It took three hours. You know everything about beets now. The car's still there. Things grow in it." } },
}, { minAge = 20 }))
add(card("mem_kind_5", "hall", "Is There A Doctor", "You've fainted at somebody's wedding. When you open your eyes there's a ring of faces, and one of them's giving orders. 'I've got this one,' says {memWho}, from {memWhere}. They've got a white coat on over a party dress. That's new.", {
	{ "'When did you get to be a doctor?'", { vitality = 6, sanity = 2, person = { role = "mem", kind = "friend", bond = 60 }, page = "{memWho}, who you'd once helped, is a doctor now. You found out from the floor.", log = "'After you,' they said. 'Somebody had been decent, and I wanted to know how it was done. Put your head down.'" } },
	{ "Get up and dance", { agility = 1, charisma = 1, vitality = -2, person = { role = "mem", kind = "friend", bond = 54 }, page = "You fainted at a wedding, and {memWho} told you to lie down. You danced.", log = "You lasted one song. {memWho} danced beside you the whole way through, with two fingers on your wrist." } },
}, { minAge = 20 }))
add(card("mem_lost_2", "market", "The Same Laugh", "You hear {memWho} laugh. In the fish market, on a Thursday. It can't be, and you know that it can't, and you've dropped your shopping. It's a boy of about ten. He's got it exactly.", {
	{ "Tell him a joke", { sanity = 5, charisma = 1, page = "You heard {memWho}'s laugh, in a fish market, from a boy of ten.", log = "You did your worst one. He laughed for a whole minute. You had to go and look very hard at some crabs." } },
	{ "Ask who he is", { intelligence = 1, sanity = 3, page = "A boy in the market had {memWho}'s laugh. It wasn't a coincidence.", log = "'Everyone asks me that,' he said. His gran had worked with {memWho} for years. He'd caught it off her. She'd caught it off them." } },
	{ "Stand there till it stops", { willpower = 1, sanity = 1, page = "For a minute, in the fish market, you heard {memWho} laugh.", log = "Then it was just a market. You picked up the oranges. Somebody had already put most of them back in the bag." } },
}, { minAge = 18 }))
add(card("mem_lost_3", "hunter_riverside", "The Key That Fits Nothing", "There's a key on your ring you've never known the use of. Today the old boat shed by the river's being pulled down, and there's a blue door with a lock. It turns. Inside, in {memWho}'s writing: 'I KNEW YOU'D GET HERE. YOU TOOK YOUR TIME.'", {
	{ "Take the boat out", { luck = 2, sanity = 4, page = "{memWho} had left you a boat, and told nobody.", log = "It leaks. It's got your name on the back, spelled the way only they spelled it. You go out on it in the evenings, with a bucket." } },
	{ "Give the boat to the builders' kids", { charisma = 2, sanity = 3, page = "{memWho} had left you a boat. You gave it to some children.", log = "They painted it green, and then red, and then both. You kept the door. It's leaning on your wall, and it's locked." } },
}, { minAge = 22 }))
add(card("mem_saved_4", "hall", "Order In The Court", "You've got a parking fine, and you've got a good excuse. The judge puts her glasses on. She takes them off again. It's {memWho}. {memWhereC}, {memAgo}. The whole court sees her see you. 'I may not be the right person for this,' she says.", {
	{ "'Be fair. Fine me.'", { willpower = 2, money = -1, person = { role = "mem", kind = "friend", bond = 56 }, page = "The judge was {memWho}. You'd once got her out of {memWhere}. She fined you.", log = "She did, to the last coin. Then she came down the steps after you, paid for lunch, and it was a very long lunch." } },
	{ "Tell the court how you met", { charisma = 2, person = { role = "mem", kind = "friend", bond = 60 }, page = "You told a whole courtroom how you'd met the judge.", log = "'Objection,' said the lawyer, wiping his eyes. 'Carry on,' said {memWho}. The fine got lost under a handkerchief." } },
}, { minAge = 22 }))
add(card("mem_saved_kid_2", "school", "Row Twelve", "The plane's been on the runway for an hour, and it's hot, and everybody's cross. Then the captain speaks. 'Good evening. This is {memWho}. There's somebody in row twelve who carried me out of {memWhere}, {memAgo}. I'd like to do this one right.'", {
	{ "Wave at the ceiling", { sanity = 5, charisma = 1, person = { role = "mem", kind = "friend", bond = 64 }, page = "{memWho} grew up to be a pilot. You were in row twelve.", log = "The whole plane waved. It was the softest landing anyone had ever had. She was standing at the door in her hat, crying, pretending it was the wind." } },
	{ "Ask to see the front", { intelligence = 1, luck = 2, person = { role = "mem", kind = "friend", bond = 66 }, page = "{memWho} grew up to be a pilot, and showed you every button.", log = "'What's that one?' 'That's the one we never press,' said {memWho}. She'd taped a drawing above it. It was of you, and it was very old." } },
}, { minAge = 24, gate = true }))
add(card("mem_kind_kid_2", "street", "Lemonade, One Coin", "A box on the pavement, and a jug. {memWho}, from {memWhere}, is selling lemonade. There's a sign: FREE FOR HUNTERS, NURSES, AND THIS ONE. There's a drawing under it. It's you. You can tell by the coat.", {
	{ "Pay anyway", { money = -1, charisma = 1, person = { role = "mem", kind = "friend", bond = 58 }, page = "{memWho} wouldn't take your money for lemonade. You got round it.", log = "You bought the sign. It cost more than the lemonade would have all summer. {memWho} had a better one up by four." } },
	{ "Stay and help", { sanity = 4, luck = 1, person = { role = "mem", kind = "friend", bond = 62 }, page = "You sold lemonade with {memWho} for an afternoon.", log = "You did the shouting. {memWho} did the money. You were told you could come back tomorrow, if you were on time." } },
}, { minAge = 14 }))
add(card("mem_grudge_2", "diner", "The Table By The Door", "You've booked a table for your birthday. The waiter's very polite. It's {memWho}, and they've never forgiven you: {memWhat}, {memAgo}. The soup comes. It looks all right. They're watching you look at it.", {
	{ "Eat the soup", { willpower = 2, sanity = 1, person = { role = "mem", kind = "acquaintance", bond = 34 }, page = "{memWho} had a grudge, and served you soup. You ate it.", log = "It was wonderful. That was the awful part. 'I'm a professional,' said {memWho}. 'I just wanted you to wonder.'" } },
	{ "Ask them to sit down", { charisma = 2, person = { role = "mem", kind = "acquaintance", bond = 44 }, page = "{memWho} had a grudge, so you asked them to sit down.", log = "They had twenty minutes before the tables turned. You used nineteen of them listening. They had the cake." } },
	{ "Leave by the kitchen", { agility = 1, sanity = -4, page = "{memWho} had a grudge, and you left by the kitchen.", log = "You left a very big tip. They posted it back to you, in coins, with the bill for the soup." } },
}, { minAge = 18 }))
add(card("mem_passed_2", "hunter_training", "One Short", "They still line up with a gap in the row. {memWho} started it, after {memWhere}, {memAgo}: the day they went in one short, and you were the one. Nobody's ever said whose gap it is. Today you walk past, and they're all looking straight ahead.", {
	{ "Step into it", { willpower = 2, sanity = 2, person = { role = "mem", kind = "friend", bond = 50 }, page = "They still left a gap in the row for you. You stepped into it.", log = "Nobody turned round. {memWho} moved over, about an inch, to make it the right size." } },
	{ "'Close it up.'", { charisma = 1, intelligence = 1, person = { role = "mem", kind = "acquaintance", bond = 34 }, page = "They still left a gap for you. You told them to close it.", log = "They did. It took them a second. You heard {memWho} breathe out. You hadn't known that it was holding them up as well." } },
}, { minAge = 17, gate = true }))

return out
