--[[
	IT COMES BACK (BitLeveling, ORIGINAL GAME CONTENT): the cards of Fallout.luau that come years
	after a Gate you let go (fo_l_...), one you went into (fo_c_...), or one that somebody else went
	into for you (fo_o_...). FalloutData.LATER says which fits what happened, FalloutData.AFTER what an
	answer does. Each comes once in a life, two years apart at least, and says why it came: {foWhy}.

	{foWho} is who died there (fo_l_), who's alive because of you (fo_c_), or who went (fo_o_);
	{foWhat} is one thing about them; {foNear} somebody of yours.
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))

local out = {}
local function card(id: string, special: string?, art: string, title: string, text: string, choices: { any })
	local e = K.card(id, art, title, text .. " {foWhy}", choices, { notFlags = { "world_rewritten" } })
	e.special = special
	table.insert(out, e)
end

-- ── one you let go ──
card("fo_l_wall", nil, "street", "A Gap On The Wall", "Somebody has painted names on the long wall at {foPlace}. {foWho} is up there, who {foWhat}. After the last name there's a gap, painted white and ready. A girl looks down from the ladder. 'That's for next time,' she says.", {
	{ "Hold the ladder", { sanity = 2, way = { heart = 1 }, page = "You held the ladder while a girl painted {foWho}'s name again.", log = "One letter was crooked, so she did it again. You held on till the street lamps came on. She never asked who you were. You nearly said." } },
	{ "'There won't be a next time.'", { willpower = 2, way = { nerve = 1, word = 1 }, page = "You told a girl on a ladder that there won't be a next time.", log = "'Promise?' said the girl. You'd only meant to be nice. You go past that wall every week now, to check that the gap's still a gap." } },
	{ "Buy her some more paint", { money = -1, sanity = -1, way = { word = -1 }, page = "You bought the paint for the wall at {foPlace}.", log = "Blue, white, and a better ladder. 'What are you painting?' said the man in the shop. 'A fence,' you said." } },
})
card("fo_l_mother", "turn", "home", "Her Best Coat", "There's a woman at your door in her best coat, holding a cake. She's {foWho}'s mother. She isn't angry. 'They told me who the desk rang, that week,' she says. 'I only want to know where you were.'", {
	{ "'At home. I'd said no.'", { willpower = 2, sanity = 2, way = { word = 2 }, page = "{foWho}'s mother asked where you'd been. You told her.", log = "She nodded for a while. 'Thank you,' she said. 'Everybody else told me it was complicated.' Then she cut the cake, and gave you the big piece." } },
	{ "'I thought somebody else would go.'", { intelligence = 1, sanity = -1, way = { word = 1 }, page = "{foWho}'s mother asked where you'd been. You'd thought somebody else would go.", log = "'So did they all,' she said. She had a list with eleven names on it, and she put a tick by yours. 'You're the first one who's said it.'" } },
	{ "'I was ill that week.'", { sanity = -4, way = { word = -2 }, page = "You told {foWho}'s mother you'd been ill that week.", log = "'Oh, you poor thing,' she said, and left you the whole cake. It took you nine days. It was a very good cake, every single day." } },
})
card("fo_l_found", "turn", "home", "She Wants Her Tin Back", "It's {foWho}'s mother again. 'I've come for my cake tin,' she says. Then she puts a page on your table. It's out of the gym's book, from the week you told her you were ill. There's your name. Tuesday. Three hours.", {
	{ "'I lied to you.'", { willpower = 2, sanity = 4, way = { word = 3 }, page = "You told {foWho}'s mother that you'd lied to her. She knew.", log = "'I know,' she said. 'I've known for a year. I wanted to see if you'd say.' She took the tin. At the door she turned round. 'It was a good cake, though, wasn't it?'" } },
	{ "'That must be somebody else.'", { sanity = -6, way = { word = -3 }, page = "You lied to {foWho}'s mother twice.", log = "She folded the page up small, put it in the tin, and put the lid on. She still says good morning to you in the street. She says it to everybody." } },
})
card("fo_l_ill", nil, "clinic", "What With?", "The doctor at the licence desk has your file open. It says that you were ill, the week {foGate} broke. 'It doesn't say what with,' says the doctor, and gets out a very cold-looking thing on a tube. 'It might matter.'", {
	{ "'I wasn't ill. I said no.'", { willpower = 1, sanity = 3, way = { word = 2 }, page = "You had 'ill' crossed out of your file.", log = "The doctor crossed it out, and wrote a shorter word. It says WELL now. You've never minded a word so much. You both looked at it till the ink dried." } },
	{ "'It was... my ear.'", { sanity = -2, way = { word = -1 }, page = "You told a doctor it had been your ear. They still check it.", log = "They looked in it for two hours. Now it's twice a year. There's a specialist. She's written a paper about it." } },
})
card("fo_l_reporter", "turn", "market", "Ten Out Of Eleven", "A reporter sits down at your table, and puts a pen on her notebook. 'The desk rang eleven Hunters before {foGate} broke,' she says. 'I've talked to ten. They all say it was somebody else's turn.' She pushes the pen across.", {
	{ "'It was mine.'", { charisma = 2, sanity = -1, way = { word = 2 }, loop = { name = 4 }, page = "You told a reporter that it had been your turn, at {foPlace}.", log = "It was the last line of the piece, and the only one anybody remembered. Some people crossed the road. A lot more rang the desk, and asked to be put on the list." } },
	{ "'No comment.'", { sanity = -2, loop = { name = -6 }, page = "You had no comment about {foPlace}. She printed it.", log = "She wrote down 'no comment', and the time, and what was on your plate. The piece was called WHAT ELEVEN HUNTERS HAD FOR LUNCH." } },
	{ "'Write about {foF} instead.'", { sanity = 2, way = { heart = 2 }, page = "You asked a reporter to write about {foWho} instead. She did.", log = "So she did, a whole page. {foF}, who {foWhat}. You weren't in it at all. You cut it out, and you've still got it." } },
})
card("fo_l_bench", nil, "park", "Nine Minutes Till The Bus", "There's a new bench at {foPlace}. The brass plate says: {foWho}, who {foWhat}. A man is asleep on one half of it, with a newspaper on his knees. The other half's free.", {
	{ "Sit down on it", { sanity = 3, way = { heart = 1 }, page = "You sat on {foWho}'s bench, and let two buses go.", log = "You sat very quietly. Your bus came and went, and so did the next one. Then the man woke up. 'Lovely bench,' he said. You said it was." } },
	{ "Polish the plate", { charisma = 1, sanity = 1, page = "You polished {foWho}'s plate with your sleeve.", log = "You did it with your sleeve. It came up so bright that it shone right in the man's eyes, and woke him up. You both read it out loud." } },
	{ "Stand", { sanity = -2, way = { heart = -1 }, page = "You stood by {foWho}'s bench for nine minutes.", log = "You stood for nine minutes beside an empty half of a bench. A woman with six bags looked at it, and then at you, and sat down." } },
})
card("fo_l_let", nil, "street", "To Let", "The corner shop at {foPlace} is to let, for a third of what it should be. The agent unlocks it, and stays outside. There's still an apron on the hook. 'Do you know about this street?' says the agent.", {
	{ "Take it. Keep the apron.", { means = -1, charisma = 2, way = { heart = 1, nerve = 1 }, loop = { work = 4 }, door = { k = "shop", name = "the corner shop at {foPlace}", line = "The corner shop at {foPlace} never charges you full price.", why = "you put its light back on" }, page = "You opened the corner shop at {foPlace} again.", log = "You kept the apron, and you kept the sign, because nobody could think of a better one. By spring there were three lights on in the street. The agent comes inside now." } },
	{ "'Who had it before?'", { charisma = 1, sanity = 2, way = { heart = 1 }, page = "You found the family who'd had the shop at {foPlace}.", log = "They'd been living in a cousin's garage. You gave them the key. They put the light on before they'd even carried the chairs in." } },
	{ "Give the key back", { sanity = -2, page = "You looked at a shop at {foPlace}, and gave the key back.", log = "'They all do,' said the agent. There was a board in the car with forty hooks on it. The agent hung it on the only empty one." } },
})
card("fo_l_drill", nil, "park", "Five Minutes Fifty", "Every first Monday a bell goes at {foPlace}, and the whole street walks to the park. A boy of twelve has the stopwatch. He looks at it, and then at three hundred people. 'Nine minutes,' he says. 'We need six. Again.'", {
	{ "Do it again", { vitality = 2, sanity = 2, page = "You did the drill at {foPlace} five times, for a boy with a stopwatch.", log = "You did it four more times, all of you, with a lady of ninety on her son's back. The last one was five minutes fifty. The boy wrote it down. Only then did he smile." } },
	{ "Show him the way through the school", { intelligence = 1, charisma = 1, way = { heart = 1 }, page = "You found the street at {foPlace} a quicker way out.", log = "Nobody had thought of it, because of the sign that said NO RUNNING. It took three minutes off. He got up on a chair and took the sign down." } },
	{ "'When did you start this?'", { sanity = -2, way = { heart = 1 }, page = "You asked the boy with the stopwatch when he'd started.", log = "'The day after,' said the boy. He showed you the watch. There's a scratch on it. 'It stopped,' he said. 'I got it mended.'" } },
})
card("fo_l_file", nil, "hunter_office", "Not Cross", "The woman at the roster desk has a card for every Hunter. She turns yours round. There's a tick for each Gate you went into, and a small, neat cross for each one you let go. 'I'm not cross,' she says. 'I just need to know if I should still ring.'", {
	{ "'Ring me first.'", { willpower = 2, way = { nerve = 2 }, loop = { name = 4 }, page = "You told the roster desk to ring you first.", log = "She moved your card to the front of the box. The phone went before you'd got to the stairs." } },
	{ "'Only for the small ones.'", { intelligence = 1, sanity = 2, way = { word = 1 }, page = "You told the roster desk to ring you for the small ones.", log = "'That's a proper answer,' she said, and wrote SMALL ONES on it in green. Most people, she told you, just stop picking up." } },
	{ "'Not this year.'", { sanity = 1, way = { nerve = -1 }, page = "You asked the roster desk not to ring for a year.", log = "She put your card at the back, behind a divider that said RESTING. There were a lot of cards behind it. 'They mostly come back,' she said." } },
})
card("fo_l_near", "family", "home", "The Wrong Arm", "{foNearC} can't lift that arm any higher than the shoulder, not since {foPlace}. Tonight the kitchen light has gone. {foNearF} has pulled out a chair, and climbed up on it, and is looking at the bulb. Then at you.", {
	{ "Change the bulb", { sanity = 2, way = { heart = 1 }, page = "You changed every bulb in {foNearF}'s house.", log = "You changed it. Then you did the hall, and the stairs, and one on the landing that had been dead for years. 'You can stop now,' said {foNearF}. You did the cellar." } },
	{ "Hold the chair", { willpower = 1, sanity = 4, page = "{foNearF} changed a bulb with the wrong arm. You held the chair.", log = "It took eleven minutes and the wrong arm. Then the light came on, and {foNearF} yelled so loud that the neighbours came. They saw the light, and they yelled as well." } },
})
card("fo_l_coat", "loss", "home", "Eggs, Stamps", "It's been {foYears} years, and {foNearF}'s coat is still on the hook. It was raining this morning, and you took it by mistake. There's a shopping list in the pocket. Eggs. Stamps. Then your name, with a question mark.", {
	{ "Buy the eggs and the stamps", { sanity = 5, way = { heart = 1 }, page = "You did {foNearF}'s shopping, {foYears} years late.", log = "You bought six eggs and a book of stamps. That left one thing on the list. You stood in the rain and thought about it, and you didn't know the answer either." } },
	{ "Wear it", { charisma = 1, sanity = 3, page = "You wear {foNearF}'s coat when it rains.", log = "It's short in the arms. People who knew {foNearF} see it come round the corner, and stop. Then they see it's you. They always wave anyway." } },
	{ "Put it back, just as it was", { sanity = -1, page = "{foNearF}'s coat is on its hook, with the list in the pocket.", log = "You folded the list the way it had been folded. You bought an umbrella. You've got three now. The coat's still dry." } },
})

-- ── one you went into ──
card("fo_c_noodles", "wonder", "market", "Nearly Your Name", "There's a noodle shop at {foPlace} with your name over the door. Nearly your name. There's a letter wrong, in red, a metre high. {foWho} runs it, who {foWhat}. You push the door open, and eleven people stop eating.", {
	{ "Don't mention the letter", { charisma = 2, sanity = 5, door = { k = "shop", name = "{foF}'s noodle shop", line = "There's always a bowl for you at {foF}'s.", why = "you went in, at {foPlace}" }, page = "{foWho} named a noodle shop after you, with a letter wrong.", log = "{foF} tells everyone that's how it's really spelled, and that everybody else has it wrong. You get letters addressed to it now. You've started to answer them." } },
	{ "'There's a letter wrong.'", { sanity = 6, door = { k = "shop", name = "{foF}'s noodle shop", line = "There's always a bowl for you at {foF}'s.", why = "you went in, at {foPlace}" }, page = "You told {foWho} there was a letter wrong. Now there are two.", log = "{foF} fetched a ladder and a brush, and made it worse. It means 'wet horse' now, in a language {foF} doesn't speak. People come from miles away for a photo." } },
	{ "Pay for your noodles", { money = -1, sanity = 4, way = { word = 1 }, page = "{foWho} won't let you pay. You've tried.", log = "{foF} wouldn't take it, so you left it under the bowl. The week after, it was in your soup, folded into a very small boat." } },
})
card("fo_c_first", "wonder", "hunter_office", "Somebody Came", "'Why do you want a licence?' asks the examiner. {foWho} is grown up now, and {foWhat} on the day you went into {foGate}. 'Because somebody came,' says {foF}, and points. The whole room turns round to look at you.", {
	{ "Stand up", { charisma = 2, sanity = 7, way = { nerve = 1 }, door = { k = "person", name = "{foWho}", line = "{foWho} will be right behind you, at your next Gate.", why = "you came, when it mattered" }, page = "{foWho} became a Hunter because you came.", log = "Once you were standing, you didn't know what came next. So you waved. The examiner had written PASS before anybody had done a single test." } },
	{ "'I nearly didn't.'", { willpower = 1, sanity = 7, way = { word = 1 }, door = { k = "person", name = "{foWho}", line = "{foWho} will be right behind you, at your next Gate.", why = "you came, and told the truth about it" }, page = "{foWho} had seen you sit on the kerb first. And become a Hunter anyway.", log = "'I know,' said {foF}. 'You sat on the kerb first, for ages. I was watching.' Then, to the examiner: 'That's why.'" } },
})
card("fo_c_queue", nil, "office", "Eleventh In The Queue", "The man at the front is telling the whole queue what he thinks of Hunters. He's loud, and he's got a list. 'Name me ONE who ever turned up,' he says. Somebody behind you puts a hand up. It's {foWho}, who {foWhat}.", {
	{ "Look at your shoes", { sanity = 4, page = "{foWho} stood up for you, in front of a whole queue.", log = "{foF} told them all of it, and some of it you'd forgotten. The man at the front folded up his list. Then he asked {foF} if you'd really had only one boot on." } },
	{ "'He's right about some of us.'", { charisma = 2, sanity = 2, way = { word = 1 }, page = "You agreed with a man who was shouting about Hunters.", log = "It's hard to go on shouting at somebody who agrees with you. He tried for a bit. Then he let you go first." } },
	{ "Give {foF} your place", { charisma = 1, sanity = 3, way = { heart = 1 }, page = "You gave {foWho} your place in the queue. It spread.", log = "So the one in front gave {foF} theirs, and so did the next. By the end the whole queue had turned round, and nobody knew who was first." } },
})
card("fo_c_bus", nil, "bus", "Machine's Broken", "{foWho} drives your bus now. When you get on, {foF} puts a hand over the ticket machine. 'Broken,' says {foF}. It's been broken for {foYears} years, but only for you. Today there's an inspector on board.", {
	{ "'It's broken,' you tell the inspector", { charisma = 1, sanity = 5, way = { word = -1 }, page = "{foWho}'s ticket machine is only ever broken for you.", log = "The inspector put a coin in. It worked. 'It's only just been mended,' said {foF}. The inspector looked at you for a long time. 'Oh,' said the inspector. 'It's YOU.' And hit it with a shoe." } },
	{ "Pay for everyone on the bus", { money = -1, sanity = 4, way = { heart = 1 }, page = "You paid for everyone on {foWho}'s bus.", log = "It came to less than you'd thought. There were four people and a duck. {foF} said the duck had a pass." } },
	{ "Get off, and walk", { vitality = 1, sanity = 3, page = "You got off {foWho}'s bus. It came with you.", log = "{foF} drove along beside you at walking pace, with the doors open, right to your street. There were nineteen people on it. Nobody said a word." } },
})
card("fo_c_soup", nil, "home", "No Soup", "Every year {foWho} brings you a pot of soup, on the day you went into {foGate}. It's terrible soup. It has never once been late. It's ten at night now, and there's been no soup.", {
	{ "Go round there", { sanity = 5, way = { heart = 1 }, page = "{foWho}'s soup was late. You went round, and it's a good thing you did.", log = "{foF} was on the kitchen floor with one leg bent the wrong way, and had been since four. 'The soup's still on,' said {foF}. You turned it off. You held {foF}'s hand till the ambulance came." } },
	{ "Ring {foF}", { sanity = 3, page = "{foWho}'s soup was late. You rang till somebody picked up.", log = "It rang and rang. Then there was a clatter. 'I had to pull it down by the wire,' said {foF}. 'I'm on the floor. Can you come? Bring a spoon.'" } },
	{ "Go to bed", { sanity = -4, way = { heart = -1 }, page = "{foWho}'s soup was late. You went to bed.", log = "It came in the morning. A neighbour brought it. She'd found {foF} on the kitchen floor with a broken leg. 'All night,' she said. It was terrible soup. You ate all of it." } },
})
card("fo_c_rent", nil, "home", "An Elastic Band", "There's a fat envelope on your mat, with an elastic band round it. It's all small notes and coins. There's no name. On the back somebody has only written: {foPlace}. You've got eleven days till the rent.", {
	{ "Keep it. You need it.", { means = 1, sanity = 4, page = "Somebody from {foPlace} paid your rent, in coins.", log = "You paid the rent with it. The landlord counted it twice, and got two different numbers. You put the elastic band round your wrist. It's still there." } },
	{ "Find out who it's from", { means = 1, charisma = 1, sanity = 5, page = "You tried to find out who'd paid your rent. 'What envelope?' they said.", log = "You asked at every door in the street. 'What envelope?' they all said. At the last one {foWho} opened up, with a second envelope in one hand and an elastic band in the other." } },
	{ "Put it through the next door", { sanity = 6, way = { heart = 2 }, page = "You passed an envelope on. In spring it came back.", log = "You weren't the only one who was short that winter. It went all the way up the street and down the other side. In spring it was on your mat again, with the same elastic band." } },
})
card("fo_c_crossing", nil, "street", "Scissors", "They've named something after you, at {foPlace}. It isn't a square, or a street. It's a place to cross the road. There's a ribbon, a brass band, and the mayor with the biggest scissors you've ever seen. It has started to rain.", {
	{ "Walk across it", { charisma = 2, sanity = 4, loop = { name = 5 }, page = "There's a road crossing at {foPlace} with your name on it.", log = "Everybody cheered. So you walked back. They cheered again. You couldn't think how to stop. The traffic was held up for forty minutes." } },
	{ "Let the children cut the ribbon", { charisma = 1, sanity = 6, page = "Thirty children cut the ribbon on your road crossing.", log = "There were thirty of them, and one pair of scissors. They cut the ribbon, the mayor's tie, and quite a lot of the flag." } },
	{ "'Could it have a light?'", { intelligence = 1, sanity = 3, page = "You asked for a light on your road crossing. They gave you a slow one.", log = "They put one in. It takes four minutes to go green. Forty people stand there every morning, and say your name. Not all of them nicely." } },
})
card("fo_c_near", "family", "home", "An Egg Sandwich", "{foNearC} has found out. It was in an old newspaper, wrapped round some plates: {foGate}, the date, and your name. {foNearF} has read it twice. 'I was right there,' says {foNearF}. 'I was eating a sandwich.'", {
	{ "'You'd have done the same.'", { sanity = 4, way = { word = 1 }, page = "{foNearF} found out which Gate it was.", log = "'I would not,' said {foNearF}. 'I had a SANDWICH.' Then {foNearF} had to go and look at something in the other room for a bit." } },
	{ "'What was in it?'", { sanity = 6, page = "{foNearF} found out which Gate it was. There'd been a sandwich.", log = "'Egg,' said {foNearF}, and sat down on the floor, in the middle of all the plates. You sat down as well. It was a good half hour before anybody unwrapped another one." } },
})
card("fo_c_drawing", nil, "home", "Three Arms", "There's an envelope with eleven stamps on it. It's from {foWho}, who's seven, and {foWhat} on the day you went into {foGate}. It's a drawing of you. You're taller than the houses, and you've got three arms.", {
	{ "Put it up on the wall", { sanity = 5, page = "{foWho}, who's seven, drew you with three arms.", log = "Visitors always ask about the third arm. You tell them it was a very long day." } },
	{ "Draw one back", { charisma = 1, sanity = 5, page = "You drew {foWho}. {foF} does not have a beard.", log = "You drew {foF}, and took a lot of trouble over it. The answer came by the next post. 'I do NOT have a beard,' it said." } },
	{ "Keep it in your coat", { willpower = 2, sanity = 2, way = { nerve = 1 }, page = "{foWho}'s drawing goes into every Gate with you.", log = "It's been into Gates with you since. There's a hole burned right through one of the arms. 'That's what the third one's for,' wrote {foF}." } },
})
card("fo_c_hook", nil, "clinic", "The Clean One", "There are ten jackets on hooks at the ambulance station. Nine have coffee on them. The tenth is clean, and it's got your name in the collar. {foWho} runs the place now. 'It's been there since {foPlace},' says {foF}. 'In case you ever want a job with a siren.'", {
	{ "Try it on", { charisma = 1, sanity = 3, door = { k = "job", id = "paramedic", name = "the ambulance station", line = "There's a jacket for you on the tenth hook. They'd have you tomorrow.", why = "you went in, at {foPlace}" }, page = "There's a jacket with your name in it at the ambulance station.", log = "It fits. It fits so well that you ask how. 'You were asleep on the stretcher next to mine,' says {foF}. 'I measured you with a bandage.'" } },
	{ "'Give it to whoever asks next.'", { charisma = 1, sanity = 4, way = { heart = 2 }, page = "You gave your jacket at the ambulance station to whoever asked next.", log = "The next one who asked was nineteen, and had run all the way there. {foF} turned the collar out, and wrote a second name under yours. There are six in it now." } },
	{ "Spill some coffee on it", { sanity = 5, page = "Your jacket at the ambulance station has coffee on it, like all the others.", log = "Now you can't tell which one's yours. {foF} laughed so hard that two of the crew came running with a bag. You look in when you're passing. It's always been washed. You always bring coffee." } },
})
card("fo_c_name", "wonder", "park", "Two Of You", "Somebody shouts your name across the park, the way you shout at someone who's up a tree. You stop. So does a very small person with one shoe on. {foWho} comes running with the other one, sees you, and goes red. 'It seemed like a good name,' says {foF}.", {
	{ "'Which tree was it?'", { luck = 1, sanity = 5, page = "{foWho} gave a child your name. It climbs.", log = "It was that one. It's very tall. The three of you stood under it with your heads back. 'It's the name that does it,' said {foF}. 'We should have gone for something calm.'" } },
	{ "Do the shoe up", { charisma = 1, sanity = 6, way = { heart = 1 }, page = "You did up the shoe of somebody small with your name.", log = "'Are you the big one?' said the small one. You said you thought so. 'I'm going to be bigger,' said the small one, and was off again before you'd finished the bow." } },
	{ "Give them your old badge", { sanity = 6, way = { nerve = 1 }, page = "A very small person has your old badge, and your name to go with it.", log = "It's got the right name on it, so nobody can say it isn't theirs. It's been to school every day since. A Gate was reported there in May. It was a cupboard, but it was reported very well." } },
})
card("fo_c_count", "wonder", "hall", "Thirty-One", "{foWho} is very old now, and has asked you to dinner. There are thirty-one people at the table, down to a baby with a spoon. {foF} taps a glass. 'You'd none of you be here,' says {foF}, 'if somebody hadn't gone into {foGate}, one wet Tuesday.'", {
	{ "Count them", { sanity = 10, page = "There were thirty-one people at {foWho}'s table, because of one Tuesday.", log = "You'd got to thirty when somebody at the far end said, 'It'll be thirty-two in May.' Then everybody was shouting and standing up, and you had to start again." } },
	{ "Eat your dinner, and say nothing", { charisma = 2, sanity = 9, page = "A small girl at {foWho}'s table asked if you were why there were so many of them.", log = "A very small girl looked at you all through dinner. 'Are you why there's so MANY of us?' she said in the end. You said you were sorry about the noise." } },
})
card("fo_c_operator", nil, "market", "You Spelled It For Me", "You know that voice. You can't think from where. She's buying onions. 'Gate at {foPlace},' she says. 'Twenty past four. You spelled the street for me.' She's the one who picked up the phone.", {
	{ "'Did I spell it right?'", { charisma = 1, sanity = 4, page = "You met the woman who'd picked up, when you rang about {foPlace}.", log = "'No,' she said. 'But you stayed on till I'd got it. Nobody ever stays on.' She gave you half her onions." } },
	{ "'Do many people ring?'", { intelligence = 1, sanity = 2, way = { heart = 1 }, page = "Not many people ring in a Gate. You did.", log = "'Fewer than you'd think,' she said. 'They all think somebody else has.' She held an onion up to the light. 'It's usually nobody.'" } },
})

-- ── one that somebody else went into ──
card("fo_o_stick", nil, "bus", "Only When It Rains", "Somebody's getting on the bus with a stick, one step at a time, and everybody waits. It's {foWho}. That's the name that was on the list under yours, for {foPlace}. {foF} sees you looking. 'It only hurts when it rains.' It's raining.", {
	{ "Give {foF} your seat", { sanity = 2, way = { heart = 1 }, page = "You gave {foWho} your seat. {foF} had taken your place once.", log = "'I'm not ill,' said {foF}, and sat down in it at once. You held the stick. It's heavier than it looks. There's a Gate's name cut in the handle." } },
	{ "'You took my place that day.'", { charisma = 1, sanity = 4, way = { word = 1 }, page = "You told {foWho}: you took my place, that day.", log = "'Did I?' said {foF}. 'Was it a good one?' You both had to hold on to the pole, laughing. The rest of the bus thought somebody should do something." } },
	{ "Get off at the next stop", { sanity = -4, way = { word = -1 }, page = "You saw {foWho}'s stick, and got off the bus.", log = "It was four miles home, and it rained for all of them. You thought about that knee the whole way. Both of yours were fine." } },
})
card("fo_o_helmet", "loss", "home", "The Line Above", "A parcel has come. It's {foWho}'s helmet. {foF} went into {foGate}, and didn't come out. There's a note from the team. 'There's nobody at home to send it to,' it says. 'Your name was on the line above.'", {
	{ "Wear it, next time", { willpower = 2, way = { nerve = 1 }, page = "You wear {foWho}'s helmet. Your name's in it now, under {foF}'s.", log = "It's a bit tight. {foF}'s name is written inside it, and now yours is, underneath. You always take it off last." } },
	{ "Take it back to the team", { charisma = 1, sanity = 2, way = { heart = 1 }, page = "You took {foWho}'s helmet back to the team, and hung it up.", log = "They'd kept the hook free, and nobody could bear to hang it up. So you did. They gave you tea in a green mug, and told you whose it was when you'd finished." } },
	{ "Put it on top of the cupboard", { sanity = -4, way = { heart = -1 }, page = "{foWho}'s helmet is on top of your cupboard.", log = "You can see it from your bed. It isn't looking at you. It's a helmet. You've turned it round twice now." } },
})
card("fo_o_captain", nil, "hunter_plaza", "A Free Line", "The new captain in the paper is {foWho}. 'I'd nearly gone home that day,' {foF} tells them. 'Then somebody crossed their name off for {foPlace}, and there was a line free.' {foF} says they'd love to know who it was.", {
	{ "Send flowers. 'From the line above.'", { charisma = 2, sanity = 5, page = "You sent Captain {foWho} flowers, from the line above.", log = "{foF} rang you within the hour. You've been to dinner four times now. When there's anything to sign, {foF} always waits, and then signs underneath." } },
	{ "Tell everyone it was you", { sanity = -1, way = { word = 1 }, page = "You told everyone who'd made room for Captain {foWho}.", log = "'So you did {foF} a favour,' they all said. It's hard to say what you'd been hoping they'd say." } },
	{ "Look at today's list", { willpower = 2, way = { nerve = 1 }, page = "You read about Captain {foWho}, and then you signed today's list.", log = "There was a line free on today's, too. You looked at it for quite a long time. Then you signed it, and you pressed so hard that it went through to the next page." } },
})
card("fo_o_pal", nil, "home", "Double Six", "{foF} went into {foGate} instead of you, and came out without a scratch. Everybody says so. Tonight you're playing dominoes. {foF} can't get them to stand up. They keep falling over. 'It comes and goes,' says {foF}.", {
	{ "Stand them up for {foF}", { sanity = 2, way = { heart = 1 }, page = "You stand {foF}'s dominoes up, on Thursdays, and never look.", log = "You stood up all seven of them, and didn't look at one. You lost. You play every Thursday now. You've got very good at not looking." } },
	{ "'That should have been me.'", { sanity = 3, way = { word = 1 }, page = "{foF} told you about {foPlace}, from the start.", log = "'Don't be daft,' said {foF}. 'You can't even play dominoes.' Then {foF} put both hands flat on the table, and told you all of it from the start. It got light outside." } },
	{ "Look at your own dominoes", { sanity = -3, way = { heart = -1 }, page = "{foF}'s hands shook. You looked at your dominoes.", log = "{foF} won, with a double six, and put it down with both hands. 'Good game,' you said. You both looked at it for a bit." } },
})

return out
