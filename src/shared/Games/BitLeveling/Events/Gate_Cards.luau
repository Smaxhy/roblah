--[[
	WHAT A GATE DOES TO A LIFE (BitLeveling, ORIGINAL GAME CONTENT): cards of MemoryGates.luau, dealt
	by Returns.luau, one in two years at most. {rtWho} is who it's about, {rtWhere} the Gate or the
	street, {rtAt} how old you were ("at thirty").
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card

return {
	-- ── somebody came in for you ──
	card("rt_g_hurt", "clinic", "Two Pillows", "{rtWho} is in the ward, with one leg up on two pillows. They walked into {rtWhere} because you were in it, {rtAt}. They were carried out. You weren't. 'Don't look at me like that,' says {rtWho}. 'Did you bring grapes?'", {
		{ "Sit there till they're let out", { sanity = 3, charisma = 1, way = { heart = 1 }, loop = { work = -6 }, page = "{rtWho} got hurt coming into a Gate for you. You sat with them till they were let out.", log = "Eleven days. You lost at cards on nine of them. {rtWho} has your spare key now. It's for emergencies. They use it for biscuits." }, "they're your friend after this" },
		{ "Pay for the best doctor there is", { money = -10, willpower = 1, way = { word = 1 }, page = "{rtWho} got hurt coming into a Gate for you. You paid for the best doctor there is.", log = "The best doctor had very cold hands, says {rtWho}. They can run again. They run past your window every morning, so that you know." }, "-10 million won", { min = { money = 10 } } },
		{ "Send grapes", { sanity = -3, way = { heart = -1 }, loop = { work = 4 }, page = "{rtWho} got hurt coming into a Gate for you. You sent grapes.", log = "You meant to go on the Friday. A card came back. 'They were very good grapes,' it said. That was all it said." } },
	}, { gate = true }),
	card("rt_g_tea", "home", "Not Going", "{rtWho} came into {rtWhere} with you, {rtAt}, because of something you did for them once. Tonight they're on your step in the rain, with a bag of oranges. 'So we're even,' says {rtWho}. They don't go. 'It's odd, being even,' they say.", {
		{ "Put the kettle on", { sanity = 4, way = { heart = 1 }, loop = { home = 3 }, page = "{rtWho} came to say you were even, and stayed to tea.", log = "They stayed till ten, and told you about the dog. They come on Thursdays now. You've stopped asking if they're hungry. They're always hungry." }, "they're your friend after this" },
		{ "'Come in with me again. Every time.'", { charisma = 1, way = { nerve = 1 }, page = "{rtWho} came to say you were even. You asked them on to your team.", log = "'What, every time?' said {rtWho}. 'Every time,' you said. They'd already had your team's name sewn on the coat. They'd been wearing it inside out." }, "they join your team, if there's room" },
		{ "'We're even.' Shake hands", { willpower = 1, sanity = 1, page = "You and {rtWho} shook hands in the rain, and were even.", log = "You shook hands in the rain, like two people who've sold a horse. You got to keep the oranges. It was a good clean ending. You don't get many." } },
	}, { gate = true }),
	card("rt_g_letter", "home", "Mind Your Head", "A letter comes, in very careful writing. 'You won't know my name. It's {rtWho}. I was in the cage in {rtWhere}. You opened it, and you said, mind your head. I think about that every day.' You were there {rtAt}. You don't remember saying it.", {
		{ "Write back", { charisma = 1, sanity = 4, way = { heart = 1 }, page = "{rtWho}, who you let out of a cage, wrote to you. You wrote back.", log = "You wrote four lines. It took all evening. {rtWho} wrote eleven pages. You're on page six. There's a goat in it now." } },
		{ "Put it in your kit", { willpower = 1, way = { nerve = 1 }, page = "{rtWho}, who you let out of a cage, wrote to you. The letter goes into Gates with you.", log = "It's in the inside pocket, with the plasters. It's got a bit of blood on one corner, and it's been wet twice. You can still read the bit that matters." }, "it goes into Gates with you" },
		{ "Let the papers have it", { money = 4, way = { word = -1 }, loop = { name = 6 }, page = "{rtWho} wrote to you, and you gave the letter to the papers.", log = "'HERO SAYS MIND YOUR HEAD,' said page three. People shout it at you from vans. {rtWho} didn't write again. It had been a letter. It wasn't a story." } },
	}, { gate = true }),

	-- ── somebody was waiting at the exit ──
	card("rt_g_bench", "park", "Paid For", "You paid {rtWho} at the exit of a Gate, {rtAt}. You never asked what it was for. Now there's a new bench by the pond, with a name cut in it. {rtWho} is sitting at one end. The other end's free.", {
		{ "Sit down", { sanity = 5, way = { heart = 1 }, page = "{rtWho} spent your money on a bench with a name on it. You sat on it together.", log = "Nobody talked. A duck came, and left. 'He'd have hated this bench,' said {rtWho}. You both laughed until the duck came back." } },
		{ "Come back after dark, with flowers", { willpower = 1, sanity = 1, page = "{rtWho} spent your money on a bench with a name on it. You took flowers there, after dark.", log = "You went at eleven at night, with tulips. There was a jam jar there already, full of water. 'FOR WHEN YOU COME,' it said on the lid." } },
		{ "Walk round the other way", { sanity = -4, way = { heart = -1 }, page = "{rtWho} spent your money on a bench with a name on it. You walk round the pond the other way.", log = "It's longer, that way round. You've walked it ever since. You know that side of the pond very well." } },
	}, { gate = true }),
	card("rt_g_film", "diner", "Eleven Seconds", "Somebody filmed it. You at the exit of a Gate, {rtAt}, two people on the ground, and {rtWho} holding a helmet. It's eleven seconds long. It doesn't say why. They're playing it in the noodle shop when you walk in.", {
		{ "Tell the whole shop why", { willpower = 2, way = { word = 1 }, loop = { name = -5 }, page = "They filmed you beating two Hunters. You told a noodle shop what you'd done to {rtWho}.", log = "All of it, standing up. Nobody said anything. The cook put an egg in your bowl. You still don't know what the egg meant." } },
		{ "'They started it.'", { sanity = -3, way = { word = -1 }, loop = { name = 4 }, page = "They filmed you beating two Hunters. 'They started it,' you said.", log = "It was true. You said it eleven times that week. It sounded worse every time." } },
		{ "Take {rtWho} a pot of soup", { money = -1, sanity = 3, way = { heart = 1 }, page = "You beat two Hunters {rtWho} had hired. Then you took {rtWho} some soup.", log = "You left it on the step, rang the bell, and ran. A grown adult. The pot was on your own step in the morning, washed, with an onion in it." } },
	}, { gate = true }),

	-- ── what they heard at home, and at school ──
	card("rt_g_worry", "home", "Ten Past Six", "{rtWho} has started ringing at ten past six. That's when Gates let out. There's never any news. There's a sale on towels. The cat next door is fat. {rtWho} goes on until you've said three whole sentences. Then it's 'right, well,' and they hang up. It started {rtAt}.", {
		{ "Ring first. Every time.", { sanity = 3, way = { heart = 1 }, loop = { home = 10, work = -4 }, page = "{rtWho} used to ring at ten past six to hear if you were alive. Now you ring first.", log = "'Oh! It's you,' says {rtWho}, every single time, as if it could be anyone. Nobody has mentioned towels since." } },
		{ "Say what it's really like in there", { willpower = 2, way = { word = 1 }, loop = { home = 5 }, page = "You told {rtWho} what it's really like in a Gate. They come to the tape now, with a flask.", log = "You talked for an hour. {rtWho} didn't say a word. Then: 'And do you eat?' These days they stand at the tape with a flask. They've made friends with the policeman." } },
		{ "Let it ring", { sanity = -4, way = { heart = -1 }, loop = { home = -10, work = 5 }, page = "{rtWho} used to ring at ten past six. You let it ring.", log = "It rang for eleven weeks. Then it didn't. You still look at the phone at ten past six." } },
	}, { gate = true }),
	card("rt_g_school", "school", "Assembly", "The head has heard that you were in a Gate, {rtAt}. She has you up on the stage, in front of six hundred people, next to the netball cup. 'And was it frightening?' she says, in the voice she uses for small children. Your whole year is looking at you.", {
		{ "'Yes.'", { willpower = 2, sanity = 3, way = { word = 1 }, page = "The head asked you in front of the whole school if the Gate was frightening. You said yes.", log = "It went very quiet. A boy from the top year came and found you after. 'Me too,' he said. He didn't say what about. You sit together now." } },
		{ "'No. It was brilliant.'", { charisma = 2, way = { nerve = 1 }, loop = { name = 5 }, page = "The head asked if the Gate was frightening. 'It was brilliant,' you told the whole school.", log = "They cheered so hard that the cup fell over. On Monday there were nine little ones waiting for you, with saucepans on their heads. You walked every one of them home." } },
		{ "Give the mic back. You've got maths.", { intelligence = 2, page = "The head had you up on the stage about the Gate. You said you had maths.", log = "'Well,' said the head. You did have maths. You got a B. It's the only thing from that year that they put up on the fridge." } },
	}, { gate = true, maxAge = 19 }),
	card("rt_g_class", "school", "What My Parent Does", "{rtWho}'s class has drawn what their parents do. There's a baker, a bus, and a lady with a very big pencil. {rtWho} has drawn a door with light all round it, and nobody in it. 'You're not back yet, in that one,' says {rtWho}. The date's on it. You were late that night, {rtAt}.", {
		{ "Go in, and talk to the class", { charisma = 1, sanity = 2, way = { word = 1 }, loop = { home = 6 }, page = "{rtWho} drew an empty door at school. You went in and talked to the class.", log = "They asked if monsters have birthdays. They asked who feeds them. One asked if you're ever late. 'Not yet,' you said. {rtWho} did a new drawing. There's somebody in the door." } },
		{ "Be at the school gate. Every day.", { sanity = 3, way = { heart = 1 }, loop = { home = 11, work = -8 }, page = "{rtWho} drew an empty door at school. You were at the school gate every day for a month.", log = "Ten past three, for twenty-two days. On the ninth day, {rtWho} came out talking to somebody, and forgot to look for you. It was the best day of the year." } },
		{ "Put it up on the fridge", { sanity = -2, willpower = 1, page = "{rtWho} drew an empty door at school. It's on your fridge.", log = "It's a good drawing. You see it every time you get the milk." } },
	}, { gate = true }),
}
