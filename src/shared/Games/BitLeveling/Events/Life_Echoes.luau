--[[
	WHAT COMES BACK (BitLeveling, ORIGINAL GAME CONTENT; LifeStory.luau queues them, Memory.luau
	keeps what they're about). A card here is about ONE memory: {memWho} is the person,
	{memWhere} the place, {memWhat} what they were, {memAgo} how long it's been. Each comes once a
	life at most, and only ever about someone this life really met.
	What a choice does to them is written with person = { role = "mem", kind = ... }: they become
	one of your people, by name, and can turn up at a Gate or on the long night.
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card
local A = { minAge = 14 }

return {
	-- someone you got out
	card("mem_saved_1", "market", "I Know You", "Someone stops dead in the market and drops a bag of onions. 'It's you,' they say. '{memWhereC}. {memAgoC}. I was {memWhat}.' Their name's {memWho}. They never got to tell you.", {
		{ "Help with the onions", { charisma = 1, person = { role = "mem", kind = "friend", bond = 62 }, page = "{memWho} found you in the market. You'd got them out of {memWhere}.", log = "You chased onions round the fish stall together. {memWho} made you come home and eat them. You've got a place at that table now." } },
		{ "'You'd have done the same.'", { sanity = 3, page = "{memWho} found you, years after {memWhere}.", log = "'No,' said {memWho}. 'I wouldn't. That's why I think about it.' They gave you an onion." } },
		{ "'You've got the wrong person.'", { sanity = -2, willpower = 1, page = "{memWho} came to thank you, and you said it wasn't you.", log = "'Oh,' said {memWho}. 'Sorry.' They walked off, and looked back, twice. They weren't sorry. They knew." } },
	}, A),
	card("mem_saved_2", "office", "Someone Put In a Word", "The letter offers you work you never applied for. Good work. At the bottom, in pen: 'They got me out of {memWhere}. They'll do.' It's signed by {memWho}, who's on the second floor now, with a plant.", {
		{ "Take it", { money = 18, person = { role = "mem", kind = "friend", bond = 55 }, page = "{memWho}, from {memWhere}, got you a job.", log = "Six weeks, well paid. {memWho} waters the plant and tells everybody who you are, in a whisper they can all hear." }, "+18 million won" },
		{ "Pass it to someone who needs it", { charisma = 2, sanity = 2, page = "{memWho} got you a job, and you gave it to someone else.", log = "{memWho} rang up. 'Is this what you're like all the time?' they said. 'It must be exhausting.'" } },
	}, A),
	card("mem_saved_kid", "hunter_office", "Sign Here", "There's a young person at your door with a form. Tall, now. They were {memWhat}, at {memWhere}, {memAgo}. {memWho}. 'It says I need a Hunter to sign for me,' they say. 'Or anyone who'd know if I was brave.'", {
		{ "Sign it", { charisma = 1, sanity = -1, person = { role = "mem", kind = "friend", bond = 68, rank = 2 }, page = "{memWho} grew up, and you signed their Hunter's form.", log = "Under 'how do you know the applicant' there was one line. You wrote: 'I've seen them scared.'" }, "They'll go into Gates." },
		{ "'You don't owe anybody this.'", { willpower = 1, person = { role = "mem", kind = "friend", bond = 60 }, page = "{memWho} wanted to be a Hunter like you. You talked them out of it.", log = "You talked till the street lights came on. {memWho} is a nurse now. They say you're the reason, and pretend to be cross." } },
		{ "Close the door", { sanity = -4, page = "{memWho} asked you to sign a form, and you closed the door.", log = "Somebody else signed it. You saw their name on a list, in the spring. You read the whole list, twice, to see if it was still there." } },
	}, { minAge = 20, gate = true }),
	card("mem_saved_3", "home", "Every Year, on the Day", "A jar of soup on the step. No note. It comes every year on the same day. This year you got up at five to see who it was. {memWho}, from {memWhere}, in slippers, putting it down very carefully, so as not to wake you.", {
		{ "Open the door", { sanity = 4, person = { role = "mem", kind = "friend", bond = 66 }, page = "Every year {memWho} left you soup, for {memWhere}. One year you opened the door.", log = "'Ah,' said {memWho}. You both looked at the soup. 'I'll get two spoons,' you said." } },
		{ "Leave the jar out, washed", { charisma = 1, sanity = 3, page = "Every year {memWho} left you soup. You never let on that you knew.", log = "You put a flower in it. The next year there was a bigger jar." } },
	}, A),

	-- someone was hurt where you walked away
	card("mem_left_1", "bus", "You Were There", "The stranger on the bus has been looking at you for six stops. '{memWhereC},' they say at last. '{memAgoC}. You were by the tape. You walked right past {memWhat} of mine.' Their name's {memWho}. They're not shouting. It'd be easier if they were.", {
		{ "'Yes. I did.'", { willpower = 2, sanity = -3, person = { role = "mem", kind = "acquaintance", bond = 35 }, page = "{memWho} asked if you'd walked away at {memWhere}. You said yes.", log = "'Thank you,' said {memWho}, after a while. 'Everyone else says they don't remember.' They rode on to the end of the line with you. Neither of you lives there." } },
		{ "'I was scared.'", { sanity = 2, person = { role = "mem", kind = "acquaintance", bond = 45 }, page = "You told {memWho} you'd been scared, at {memWhere}.", log = "'So was he,' said {memWho}. Then they told you what he's like now. He's learning the trumpet. He's awful." } },
		{ "'I don't remember.'", { sanity = -5, remember = { k = "grudge", what = "a lie on a bus", where = "the number six bus" }, page = "{memWho} asked you about {memWhere}. You said you didn't remember.", log = "{memWho} nodded, and got off at the next stop, and it wasn't theirs. You remember it every time you take a bus." } },
	}, A),
	card("mem_left_2", "clinic", "The Back of Your Head", "There's a famous photo of {memWhere}, {memAgo}. Everybody's seen it. People running, one person lying down. In the corner is the back of someone's head, walking away. It's your head. {memWho}, who's lying down, is having an exhibition.", {
		{ "Go to the exhibition", { sanity = -1, charisma = 1, willpower = 1, person = { role = "mem", kind = "friend", bond = 50 }, page = "You were in the famous photo of {memWhere}, walking away. You went and told {memWho}.", log = "'I know,' said {memWho}. 'I've known since the first print. I called it Someone Who Got Home.' They showed you. That's what it's called." } },
		{ "Buy the photo", { money = -10, sanity = -2, page = "You bought the photo of yourself walking away.", log = "It's in the cupboard, facing the wall. You check it, now and then, to see if you've turned round." }, "-10 million won", { min = { money = 10 } } },
		{ "Get a haircut", { sanity = -3, luck = 1, page = "You were in the famous photo of {memWhere}. You got a haircut.", log = "Very short. The barber asked if you'd ever seen that picture. You said no." } },
	}, { minAge = 20 }),

	-- someone got YOU out
	card("mem_debt_1", "home", "The Favour", "{memWho} carried you out of {memWhere}, {memAgo}. They've never mentioned it. Tonight they're at your door with a small child, a bag, and a look. 'Two nights,' they say. 'I wouldn't ask.'", {
		{ "'As long as you like.'", { charisma = 1, sanity = 2, person = { role = "mem", kind = "friend", bond = 72 }, page = "You paid back {memWho}, who'd carried you out of {memWhere}, with two nights' babysitting.", log = "It was eleven nights. The child ate only things that were yellow. When {memWho} came back, neither of them wanted to go." } },
		{ "'Two nights. Then we're even.'", { willpower = 1, person = { role = "mem", kind = "acquaintance", bond = 40 }, page = "You and {memWho} are even, for {memWhere}.", log = "Two nights, exactly. {memWho} shook your hand at the door. 'Even,' they said. It sounded like something being put down." } },
		{ "'It's a bad time.'", { sanity = -5, remember = { k = "grudge", what = "two nights", where = "your doorstep" }, page = "{memWho} once carried you out of {memWhere}. When they asked for help, you said it was a bad time.", log = "'Of course,' said {memWho}. 'Of course it is.' You listened to the child's shoes all the way down." } },
	}, { minAge = 16 }),
	card("mem_debt_2", "clinic", "Bed Four", "You're visiting somebody else when you see the name on the board. {memWho}, bed four. The one who carried you out of {memWhere}. The bill is clipped to the end of the bed, and it's a long one. They're asleep.", {
		{ "Pay it. Don't say.", { money = -12, sanity = 4, person = { role = "mem", kind = "friend", bond = 60 }, page = "You paid {memWho}'s hospital bill, and never said.", log = "They worked it out in a week. There was a bag of oranges on your step, and a note: 'I KNOW IT WAS YOU. WE ARE NOT EVEN.'" }, "-12 million won", { min = { money = 12 } } },
		{ "Sit with them till they wake", { sanity = 3, charisma = 1, person = { role = "mem", kind = "friend", bond = 64 }, page = "You sat with {memWho}, who'd once carried you out of {memWhere}.", log = "'Am I dead?' they said. 'No,' you said. 'Oh, good,' said {memWho}. 'You're heavy. I've been meaning to tell you for years.'" } },
		{ "Leave before they see you", { sanity = -4, willpower = 1, page = "You saw {memWho}'s name over a hospital bed, and left.", log = "You were in the car park before you knew you'd decided. You sat there with the engine off, looking for the right window." } },
	}, { minAge = 16 }),

	-- the team that went in without you
	card("mem_passed_1", "hunter_office", "The Empty Hook", "There's a hook in the changing room with no coat on it. {memWho} went in at {memWhere}, {memAgo}, one short. You were the one. 'We managed,' says {memWho}. 'Mostly.' They roll their sleeve down.", {
		{ "'What happened to your arm?'", { sanity = -2, charisma = 1, person = { role = "mem", kind = "friend", bond = 48 }, page = "{memWho} went in one short, because of you. You asked about the arm.", log = "They told you. Then they told you the funny bit. There was a funny bit. You've got a coat on that hook now, on Tuesdays." } },
		{ "'I had a reason.'", { willpower = 1, person = { role = "mem", kind = "acquaintance", bond = 30 }, page = "{memWho} went in one short. You had your reasons.", log = "'I'm sure you did,' said {memWho}. 'It'd have been nice to hear it on the day.'" } },
	}, { minAge = 17, gate = true }),

	-- someone you helped
	card("mem_kind_1", "diner", "On the House", "'You can't pay here,' says the person at the till. 'Orders.' They point. {memWho} is at the back, in an apron, waving. You met at {memWhere}, {memAgo}. There's a photo of you over the coffee machine. You're blinking.", {
		{ "Eat everything", { sanity = 4, vitality = 2, person = { role = "mem", kind = "friend", bond = 62 }, page = "{memWho}, from {memWhere}, won't ever let you pay.", log = "You had the soup, the pie, and the other pie. {memWho} sat with you and told the story of {memWhere} to three tables. It's got better." } },
		{ "Hide money under the plate", { money = -1, charisma = 1, sanity = 2, person = { role = "mem", kind = "friend", bond = 54 }, page = "{memWho} won't let you pay, so you hide it.", log = "You've been doing it for a year. They've been putting it back in your coat. It's always the same note." } },
		{ "Ask them to take the photo down", { sanity = 1, page = "{memWho} put up a photo of you. You asked for a better one.", log = "'I've got others,' said {memWho}. They had. In the next one, you're blinking AND sneezing." } },
	}, A),
	card("mem_kind_2", "office", "They Could Use Someone", "{memWho} rings. You haven't spoken since {memWhere}. 'I've got a business now,' they say. 'It's small. It's doing all right. I'd like you to own a bit of it, because you were there before it was.'", {
		{ "Buy in", { money = { -8, 40 }, luck = 1, person = { role = "mem", kind = "friend", bond = 58 }, page = "You own a small bit of {memWho}'s business.", log = "You own six per cent of it. You've never understood what it makes. Every month there's an envelope, and a drawing of a graph with a smile on it." }, "It could go either way.", { min = { money = 8 } } },
		{ "'Give my share to the staff.'", { charisma = 2, sanity = 2, page = "{memWho} offered you a share of the business. You gave it to the staff.", log = "They named the break room after you. It's got a kettle and one chair. You've never been so proud of a room." } },
		{ "'I'd only break it. Tell me about it.'", { sanity = 4, person = { role = "mem", kind = "friend", bond = 56 }, page = "{memWho} offered you a share of the business. You asked for the story instead.", log = "It took two hours. You still don't know what it makes. You know the names of everyone who works there, and which one of them sings." } },
	}, { minAge = 22 }),
	card("mem_kind_kid", "school", "My Hero, by {memWho}", "The school has a wall of essays. One is about you. 'My Hero', by {memWho}, from {memWhere}. It says you're ten feet tall. It says you're never scared. The teacher asks if you'd say a few words. They're all looking at you.", {
		{ "Tell them you're scared a lot", { willpower = 2, sanity = 3, person = { role = "mem", kind = "friend", bond = 60 }, page = "{memWho} wrote an essay about you. You put the record straight.", log = "Thirty hands went up. They were all scared of something. {memWho}'s was geese. You talked about geese for forty minutes." } },
		{ "Stand on a chair", { charisma = 2, person = { role = "mem", kind = "friend", bond = 56 }, page = "{memWho} wrote that you were ten feet tall, so you stood on a chair.", log = "'See?' said {memWho} to the whole class. The teacher measured you. She wrote down ten feet." } },
	}, { minAge = 14 }),

	-- someone with something against you
	card("mem_grudge_1", "alley", "Something Under the Door", "A letter comes under your door with no name on it. It says what you did, {memAgo}: {memWhat}. It's fair. That's what's so awful about it. At the bottom it says: 'I don't want anything. I wanted you to have to read it.' You know it's {memWho}.", {
		{ "Write back", { willpower = 1, sanity = 2, person = { role = "mem", kind = "acquaintance", bond = 40 }, page = "You wrote back to {memWho}, about {memWhat}.", log = "Twelve drafts. The one you sent said: 'You're right. I'm sorry. I read it standing up.' They wrote back in the spring." } },
		{ "Go and see them", { charisma = 2, sanity = -1, person = { role = "mem", kind = "friend", bond = 42 }, page = "You went to see {memWho}, about {memWhat}.", log = "They opened the door on the chain. You said it through the gap. It took a while. Then you heard the chain." } },
		{ "Keep it", { sanity = -4, intelligence = 1, page = "{memWho} wrote to you about {memWhat}. You never answered.", log = "It's in a book on the second shelf. You lend people books all the time. Not that one." } },
	}, { minAge = 18 }),

	-- someone who died
	card("mem_lost_1", "home", "Their Number", "You still have {memWho}'s number in your phone. Tonight your thumb finds it by itself. It rings. It isn't supposed to ring. 'Hello?' says somebody. A kid. 'I just got this phone. Who's this?'", {
		{ "Tell them whose it was", { sanity = 4, charisma = 1, remember = { k = "kind", what = "the kid with the number", where = "the phone", kid = true }, page = "{memWho}'s number belongs to a kid now. You told them about {memWho}.", log = "'Were they nice?' asked the kid. You talked for an hour. 'I'll look after it,' they said. They meant the number." } },
		{ "'Wrong number. Sorry.'", { sanity = -2, willpower = 1, page = "You rang {memWho}'s number, by accident.", log = "You didn't delete it. You changed the name. It says 'Kid' now, and in brackets, '{memWho}'." } },
	}, { minAge = 18 }),
}
