--[[
	SCHOOL TOMORROW, A GATE TONIGHT (BitLeveling, ORIGINAL GAME CONTENT; ../AfterSchool.luau deals them between a young
	Hunter's Gates). Four small stories in three cards. What you answer on the first two is something to do in your next
	Gate (server/HunterLive/AfterSchool), or something that goes in there with you (Carry), or nothing at all; and what came of it
	is how the next card begins: {asBack}. The rows of answers are AfterSchool.STORIES', in the same order.
	Wim and Mrs. Dot are met once more, years later (as_later_*, scheduled by the third card), with something for a Gate again.
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card
local LATER = { gate = true, minAge = 18, tags = { "story" } }
local AGES = { gate = true, minAge = 12, maxAge = 18, flags = { "licensed" }, tags = { "story", "school" } }

return {
	-- ── the trumpet ──
	card("as_band_1", "school", "The Empty Case", "Last spring a Gate opened in the music room. It shut again with the trumpet still inside. Now a very small girl called Wim is standing at your desk with the trumpet's case. It's empty. 'Things get lost in one Gate and turn up in another,' she says. 'And you go in them.'", {
		{ "'I'll bring it back.'", { charisma = 1, log = "'It's gold,' says Wim. 'It goes BAAARP.' She does it twice, so that you'll know it when you hear it." }, "Next Gate: find the trumpet. Don't get hit while you carry it." },
		{ "'Is anything else missing?'", { charisma = 1, intelligence = 1, log = "'The triangle,' whispers Wim. 'You're the first one who's asked.'" }, "Next Gate: two things to find, in two halls. Don't get hit while you carry them." },
		{ "'It's gone, Wim.'", { willpower = 1, sanity = -1, log = "'Okay,' says Wim, and shuts the case very quietly. You can tell that she's going to do something." }, "She looks at the case. Then she looks at you." },
	}, AGES),
	card("as_band_2", "school", "Friday at Six", "{asBack} The concert is on Friday at six. There's a Gate on Friday at five. 'So you can't come,' says Wim. She says it like somebody who doesn't mind at all.", {
		{ "'Gate first. Then I'll run.'", { agility = 1, log = "'I'm the second song,' says Wim. 'I'll play it slowly.'" }, "Next Gate: be quick, and you hear all of it." },
		{ "'I'll be in the front row.'", { charisma = 1, sanity = 3, log = "It was the worst trumpet you've ever heard. You stood up and shouted. Everybody else stood up, because you had." }, "Next Gate: you've still got the tune in your head. Healing does you more good." },
		{ "'Play it out of the window.'", { willpower = 1, log = "'It's a long way,' says Wim. She thinks about it. 'I'll play LOUD.'" }, "Next Gate: if it goes badly in there, you'll hear her." },
	}, AGES),
	card("as_band_3", "school", "The Spare One", "{asBack} Now Wim is at your desk again. She holds out something small and shiny. 'It's the spare bit,' she says. 'The bit you blow in. I've washed it.'", {
		{ "Hang it round your neck", { sanity = 2, page = "You looked for a trumpet in a Gate, for a girl called Wim. She gave you the spare bit.", schedule = { event = "as_later_band", inYears = 9 }, log = "You can feel it there all through math. If you breathe out hard it goes 'pip'. You breathe out hard a lot." }, "{asGift}" },
		{ "'Keep it. Teach me.'", { charisma = 3, sanity = 4, page = "A girl called Wim taught you one note on the trumpet.", schedule = { event = "as_later_band", inYears = 9 }, log = "It takes eleven lunches. You can play one note now. Wim says that it's a good one, and that you should stop there." }, "You learn something" },
	}, AGES),

	-- ── the school paper ──
	card("as_paper_1", "school", "Page One", "{lsPal} runs the school paper. It has four readers, and one of them is {lsPal}'s gran. 'You've been IN one,' says {lsPal}, and hangs a camera round your neck. 'Nobody's ever had a boss on page one. Not in focus. Everybody's always running.'", {
		{ "'One boss, in focus.'", { charisma = 1, person = { role = "pal", bond = 4 }, log = "'Don't shut your eyes,' says {lsPal}. 'I'm not the one in the picture,' you say. 'No,' says {lsPal}. 'But you do it.'" }, "Next Gate: stand still near the boss for two seconds." },
		{ "'How close?'", { agility = 1, person = { role = "pal", bond = 5 }, log = "'TEETH,' says {lsPal}. 'I want to see what it had for lunch.'" }, "Next Gate: the same, but right in front of its teeth." },
		{ "'You draw it. I'll tell you.'", { intelligence = 1, person = { role = "pal", bond = 3 }, log = "'How many legs?' says {lsPal}. 'I didn't count,' you say. 'So, a lot,' says {lsPal}, and draws a lot." } },
	}, AGES),
	card("as_paper_2", "school", "Four Hundred Readers", "{asBack} Now the paper has four hundred readers, and one of them is the principal. She's got it on her desk. 'Which one of you,' she says, 'thought that this was safe?'", {
		{ "'It's safe when I do it.'", { willpower = 1, person = { role = "pal", bond = 4 }, log = "'Then show me,' she says. She rings the Association. She knows the number by heart." }, "Next Gate: a warden is watching. One hall without a scratch." },
		{ "'{lsPal} did.'", { intelligence = 1, person = { role = "pal", bond = -8 }, log = "'It WAS my idea,' says {lsPal} at once, very loudly, and gets a week in detention. You bring sandwiches. You still said it." }, "It's true." },
		{ "'Would you like one for your wall?'", { charisma = 2, person = { role = "pal", bond = 4 }, log = "She looks at you over her glasses. 'A big one,' she says." }, "Next Gate: one more picture, right in front of its teeth." },
	}, AGES),
	card("as_paper_3", "school", "Final Edition", "{asBack} {lsPal} has kept the first copy for you, folded in four. There's a card clipped to it. PRESS, it says, and your name. It's spelled right. {lsPal} checked.", {
		{ "Wear the card", { charisma = 1, person = { role = "pal", bond = 5 }, page = "{lsPal} ran the school paper, and you took the pictures. You've still got the card.", log = "A guard at the yellow tape reads it. 'There's a school paper?' he says. 'There is now,' you say." }, "{asGift}" },
		{ "'Put my name under yours.'", { charisma = 2, sanity = 3, person = { role = "pal", bond = 12 }, page = "{lsPal} ran the school paper. Your name was on page one, very small, under {lsPal}'s.", log = "There it is, on page one, very small. Right under it there's a crossword. {lsPal}'s gran has done it in pen." }, "{lsPal} would like that a lot" },
	}, AGES),

	-- ── the dare ──
	card("as_dare_1", "school", "Both Bags", "{lsRival} is sitting on your desk. 'I heard that you got hit eleven times in there,' says {lsRival}. It was nine. 'I dare you. One hall, without a scratch. Whoever's wrong carries both bags. For a week.'", {
		{ "'One hall. Easy.'", { willpower = 1, person = { role = "rival", bond = 3 }, log = "You shake on it. {lsRival} squeezes. You squeeze back. It goes on till the bell." }, "Next Gate: get through the first hall without being hit." },
		{ "'TWO halls.'", { agility = 1, person = { role = "rival", bond = 4 }, log = "'Two,' says {lsRival}. 'TWO,' says {lsRival} to everybody on the stairs. You're going to be very popular, or very tired." }, "Next Gate: the first two halls. Not one hit." },
		{ "'I don't do dares in Gates.'", { intelligence = 1, person = { role = "rival", bond = 1 }, log = "'No,' says {lsRival}, after a while. 'No. That's fine.' {lsRival} doesn't get off the desk. {lsRival} had really wanted you to say yes." } },
	}, AGES),
	card("as_dare_2", "street", "Again", "{asBack} 'Again,' says {lsRival} on the way home. 'The boss, this time. I say it gets you.'", {
		{ "'Five times. Not once more.'", { willpower = 1, person = { role = "rival", bond = 3 }, log = "'Five,' says {lsRival}, and writes it on the back of a hand, and shows it to you, and then to a man at the bus stop." }, "Next Gate: the boss may hit you five times, and no more." },
		{ "'Same day, two Gates. First one out.'", { agility = 1, person = { role = "rival", bond = 5 }, log = "'You're going to be SO late,' says {lsRival}, and starts to run. It's Tuesday. The Gate is on Friday." }, "Next Gate: be quick. {lsRival} is in the one next door." },
		{ "'I'll carry both. I want to.'", { strength = 2, person = { role = "rival", bond = 7 }, log = "'That's not how it WORKS,' says {lsRival}. You've already got both bags. {lsRival} walks next to you with two empty hands, and doesn't know where to put them." } },
	}, AGES),
	card("as_dare_3", "school", "Nobody Carries", "{asBack} On Friday there's something tied to your bag. It's a tag. PROPERTY OF THE OTHER ONE, it says. {lsRival}'s bag has got one too. They're the same.", {
		{ "Leave it on", { willpower = 1, person = { role = "rival", bond = 6 }, page = "You had a dare going with {lsRival}, about who carries the bags. You've both still got the tags.", log = "Neither of you says one word about it. The two bags get mixed up at once, and stay that way for years." }, "{asGift}" },
		{ "'Did you MAKE this?'", { charisma = 2, sanity = 3, person = { role = "rival", bond = 12 }, page = "{lsRival} made two tags, and said that they came from a shop.", log = "'No,' says {lsRival}. There's ink on all ten fingers. You look at the ink. {lsRival} looks at the ink. 'It was a SHOP,' says {lsRival}." }, "{lsRival} goes very red" },
	}, AGES),

	-- ── the soup ──
	card("as_soup_1", "school", "Gray Soup", "The soup at school is gray. It's been gray for as long as anybody can remember. Mrs. Dot, who makes it, catches you by the sleeve. 'There are mushrooms in those Gates,' she whispers. 'Blue ones. My cousin ate one. She hummed for a week.'", {
		{ "Bring her three", { charisma = 1, log = "She gives you a paper bag. BREAD, it says. 'Nobody must know,' whispers Mrs. Dot. There are forty people in the line." }, "Next Gate: blue mushrooms, one in each hall." },
		{ "'What goes with mushrooms?'", { agility = 1, log = "'Pepper,' says Mrs. Dot, and her eyes go small and bright. 'It grows where it's dangerous. That's why it's hot.'" }, "Next Gate: a pepper grows near the boss. Pick it before the boss falls." },
		{ "'I like it gray.'", { vitality = 1, sanity = -1, log = "'Nobody likes it gray,' says Mrs. Dot. But she gives you a second spoonful for that, and you have to eat it." } },
	}, AGES),
	card("as_soup_2", "school", "The Inspector", "{asBack} The line goes right out of the door now. On Thursday a food inspector is coming. 'Somebody,' says his letter, 'has been HUMMING in class.'", {
		{ "Bring three more, just for him", { charisma = 1, log = "'Fresh ones,' says Mrs. Dot. 'He'll know.' This time the bag says NOT BREAD." }, "Next Gate: three more mushrooms. Get hit, and they burst." },
		{ "Stand next to him and look strong", { strength = 1, vitality = 1, log = "You get two bowls first. 'It works better on a full stomach,' says Mrs. Dot. You don't know if she means the soup or the looking." }, "Next Gate: you're full of soup. Blows hurt you less." },
		{ "'Tell him what's in it.'", { willpower = 2, sanity = 2, log = "'Mushrooms, out of a Gate,' says Mrs. Dot. He puts down his pen. 'My mother used to hum,' he says." } },
	}, AGES),
	card("as_soup_3", "school", "Soup Day", "{asBack} Today the soup's as blue as the sky. The whole school is humming, and the teachers are pretending that they aren't. Mrs. Dot comes out from behind the hatch. Nobody has ever seen her feet before. She pins something on you.", {
		{ "Wear it", { vitality = 1, page = "You brought Mrs. Dot things for the soup. You're in the Order of the Ladle.", schedule = { event = "as_later_soup", inYears = 10 }, log = "ORDER OF THE LADLE, it says. There are two members. The other one is her cousin." }, "{asGift}" },
		{ "'What was in the GRAY one?'", { sanity = 6, vitality = 2, page = "You brought Mrs. Dot things for the soup. She told you what was in the gray one.", schedule = { event = "as_later_soup", inYears = 10 }, log = "'Love,' says Mrs. Dot. You look at her. 'And a sock, once,' says Mrs. Dot. 'But that was in the winter.'" }, "You may be sorry" },
	}, AGES),

	-- ── years later ──
	card("as_later_band", "street", "The Empty Seat", "There's a poster in your street. WIM AND THE BIG NOISE, it says. SOLD OUT. Under it somebody is sitting on a trumpet case, with a sandwich. It takes you a moment. She's as tall as you now. 'I've kept you a seat,' says Wim. 'In every town. It's always been empty. The band thinks I made you up.'", {
		{ "Sit in it tonight", { sanity = 5, page = "Wim has a band now. You sat in the seat she kept for you.", log = "She plays the second song slowly. In the middle it goes BAAARP, on purpose. Two thousand people stand up, because you have." }, "Next Gate: you've got her tune in your head. Healing does you more good." },
		{ "'Play the triangle one.'", { charisma = 3, sanity = 3, page = "Wim has a band now. The song with the triangle was your idea.", log = "'That's not a song,' says Wim. 'That's a triangle.' She stops chewing. 'They'd LOVE that,' she says. They do. It's on the radio all summer. It's one 'ting'." }, "She may even do it" },
	}, LATER),
	card("as_later_soup", "street", "Members Don't Wait", "There's a line of Hunters right round the corner. It ends at a blue door, and behind the door is Mrs. Dot, with one pot and four cousins. ORDER OF THE LADLE, says the sign. MEMBERS DON'T WAIT. Everybody in the line turns around and looks at you.", {
		{ "Walk in, and have a bowl", { vitality = 2, sanity = 3, page = "Mrs. Dot has a shop now. Members of the Order don't wait.", log = "It's as blue as it ever was. The whole room hums. A very big man with an axe is crying into his. 'It tastes like Thursdays,' he says." }, "Next Gate: you're full of soup. Blows hurt you less." },
		{ "Stand in the line like everybody", { charisma = 2, sanity = 5, page = "Mrs. Dot has a shop now. You stood in the line, and heard all about yourself.", log = "It takes an hour. You hear eleven stories about that soup. You're in four of them. In one of them you're a mushroom." }, "It's a long line" },
	}, LATER),
}
