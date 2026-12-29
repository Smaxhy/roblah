--[[
	TALE: THE KETTLE (whoever was on Kettlehorn at its end: server/HunterLive/IslandLast puts the first card into
	their next year; never dealt by itself). A year to the day after it, your kettle taps. It isn't on. Every kettle in
	the street is doing it: he's talking in his sleep, and Juno has run all the way with two spoons (flags isle_kh_drum:
	the last drummer had got his song right; isle_kh_both: Sabine and Marn both came home). And nine years on, either
	the mountain has a school at its foot, or somebody wants to say good morning to it once more.
]]

local T = require(script.Parent.Parent:WaitForChild("TaleKit"))
local CAST = require(script.Parent.Parent:WaitForChild("KettlehornStory")).cast

local JUNO = T.who("Juno", "Has two spoons", 12, CAST.juno.look)

local TALK: { [string]: any } = {}
-- (_b: Sabine and Marn are both home; _n: not both of them)
for _, k in { "_b", "_n" } do
	TALK["a" .. k] = { say = "Is yours doing it? OURS is doing it. The whole STREET'S doing it. Grandpa says he's talking in his sleep. I ran all the way. I fell over twice. ...Can I come in? I brought both spoons.", mood = "smile", replies = {
		{ "(Hold the door open.)", to = "b" .. k, warm = 1 },
		{ "'That's the old drummer's song.'", to = "song" .. k, warm = 1, requires = { flags = { "isle_kh_drum" } } },
		{ "'Who's talking in his sleep?'", to = "who" .. k },
	} }
	TALK["song" .. k] = { say = "And he's got it RIGHT! He always got lost after the third one. He went tap, tap-tap, and then he'd sort of fall down some stairs. Somebody showed him. You did. And me. Mostly me.", mood = "smile", replies = {
		{ "'Mostly you.'", to = "b" .. k, warm = 1 },
		{ "(Look at the kettle.)", to = "b" .. k },
	} }
	TALK["who" .. k] = { say = "HIM. Old Bellows. He's under a whole mountain, and he's having a dream, and it comes out in the kettles. Grandpa looked it up. He didn't, really. He said it in the voice that he uses for things he's looked up.", mood = "smile", replies = {
		{ "'What does a mountain dream about?'", to = "b" .. k, warm = 1 },
		{ "'Can he stop?'", to = "b" .. k },
	} }
end
TALK.b_b = { say = "Marn does pancakes in the Dorothy now. She's a boat, on a hill. Sabine hung up all the lamps. When he snores, the cups walk along the table by themselves, and you have to catch yours before it gets to the end. ...He's getting louder.", mood = "smile", replies = {
	{ "'Has anybody asked him what's wrong?'", to = "c", warm = 1 },
	{ "'It's on the fourth one that the lid jumps.'", to = "c" },
} }
TALK.b_n = { say = "The Dorothy's still up on the cape. There isn't anybody in her. I put a lamp in the window. It's silly. But if you came home late, and it was dark, and there was one lamp, you'd be glad. ...He's getting louder.", mood = "soft", replies = {
	{ "'It isn't silly.'", to = "c", warm = 1 },
	{ "(Give her something hot to drink. Not from the kettle.)", to = "c", warm = 1 },
} }
TALK.c = { say = "I think he had a bad bit. You know, in the middle, where you don't know that it's a dream. When I do that, Grandpa comes and sits on the bed. But who's going to go and sit on HIS bed? ...So. What do we tell him?", mood = "soft", replies = {
	{ "'Good morning.'", ends = 1, warm = 1 },
	{ "(Take one of the spoons.)", ends = 2, warm = 1 },
	{ "'Nothing. Let him talk.'", ends = 3 },
} }

return {
	T.card({
		id = "tl_kettle_1", art = "home", special = "turn",
		when = { flags = { "isle_kh" } },
		title = "The Kettle",
		text = "Your kettle's tapping. It isn't on. Tap. Tap-tap. ...Tap, it goes, on a cold stove, and at the last one the lid jumps. It's a year to the day since Kettlehorn. Then somebody knocks at your door, and they knock in exactly the same way.",
		play = { kind = "talk", who = JUNO, start = { { "isle_kh_both", "a_b" }, "a_n" }, nodes = TALK },
		choices = {
			{ label = "Say good morning into the spout", result = { sanity = 5, charisma = 1, log = "It was half past four in the afternoon, but you both bent down and said it. The lid went up. It stayed up, as if somebody was thinking. Then it came down, very gently. 'He knows your voice,' said Juno. All along the street it went quiet. Upstairs somebody said, 'Well!'", page = "You said good morning to a mountain, down the spout of a kettle. It went back to sleep.", setFlags = { "tl_k_kettle" }, codex = { "lx_isle_kettlehorn" }, schedule = { event = "tl_kettle_3", inYears = 9 } } },
			{ label = "Play it back to him", result = { sanity = 5, willpower = 1, log = "You played it on the kettle, and she played it on the sink. Tap. Tap-tap. ...Tap. Somebody next door joined in on a radiator. By the end it was the whole street, and a dog. When you stopped, he'd stopped. 'You can keep that spoon,' said Juno. 'It's the soup one.'", page = "The whole street played a mountain back to sleep, on pans, on pipes and on one radiator.", setFlags = { "tl_k_kettle" }, codex = { "lx_isle_kettlehorn" }, schedule = { event = "tl_kettle_2", inYears = 9 } } },
			{ label = "Sit down and listen to him", result = { sanity = 4, intelligence = 1, log = "You sat on the kitchen floor, one each side of the stove. It took him forty minutes. You couldn't make out the words. It sounded like somebody going through a house and shutting the windows, one after the other. Then the lid sat down. 'He only wanted to tell somebody,' said Juno.", page = "You sat on the floor for forty minutes and listened to a kettle. It had a lot to get off its chest.", setFlags = { "tl_k_kettle" }, codex = { "lx_isle_kettlehorn" }, schedule = { event = "tl_kettle_3", inYears = 9 } } },
		},
	}),
	T.card({
		id = "tl_kettle_2", art = "hall", special = "turn",
		when = { flags = { "isle_kh" } },
		title = "The Fourth One",
		text = "There's a school at the foot of Kettlehorn now. It's got eleven children and one teacher, and she's twenty-one, and she wears a spoon on a string. 'We've got a drum for you,' says Juno. 'We do the first three. He does the fourth. He's never once been late. Don't you be.' The floor's warm. Eleven children look at you.",
		play = { kind = "hands", how = "beat", stat = "charisma", level = 1, seconds = 8, skin = "drum", line = "Tap. Tap-tap. ...And leave the last one for him.", button = "Drum", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "The mountain came in on time", result = { sanity = 6, charisma = 1, log = "Tap. Tap-tap. ...And up through the floor, and through your shoes, and through all eleven chairs: BOOM. Very soft. Just the one. Nobody laughed. They'd heard it every morning of their lives, and they still held their breath for it.", page = "You played three beats with eleven children, and a mountain played the fourth." } },
			{ label = "He waited for you", result = { sanity = 5, willpower = 1, log = "You were late with the third. There was a long, polite silence under the floor. You did it again, and then it came. 'He does that,' said Juno. 'He waited three hundred years for somebody. He doesn't mind a bit more.'", page = "You came in late, and Old Bellows waited for you. He's good at waiting." } },
			{ label = "You played the fourth one yourself", result = { sanity = 5, intelligence = 1, log = "Eleven children put their hands over their mouths. Nothing came from below. And then something did: tap-tap-tap-tap-tap, very fast, all over the place. 'Oh, no,' said Juno. She had to sit down. 'He's LAUGHING. I didn't know that he could do that!'", page = "You played his note by mistake, and a volcano laughed at you. Nobody had known that it could." } },
		},
	}),
	T.card({
		id = "tl_kettle_3", art = "night", special = "turn",
		when = { flags = { "isle_kh" } },
		title = "Good Morning",
		text = "It's still dark when Juno telephones. She's twenty-one. 'It's Grandpa,' she says. 'He's all right. He's ninety-three, and he's got his shoes on, and he wants to go up and say it himself. He hasn't been up in four years. His knees say no. I can't carry him by myself.' Six hours later you're standing at the foot of Kettlehorn. Old Pell looks at you. 'You're late,' he says. 'Bend down.'",
		play = { kind = "hands", how = "hold", stat = "vitality", level = 1, seconds = 9, skin = "carry", line = "He weighs about as much as a coat. The mountain's quite a lot of stairs.", button = "Carry", ends = { good = 1, fair = 2, poor = 3 } },
		choices = {
			{ label = "You got him there for the sun", result = { sanity = 6, vitality = 1, log = "You put him down at the edge just as the light came over the sea. He took his hat off. 'Good morning,' said Old Pell. It was quiet for as long as it takes to fill a kettle. Then the whole island went, once, very low, under your feet. 'There,' he said. 'He never used to answer.'", page = "You carried Old Pell up Kettlehorn before the sun, so that he could say good morning to it. It said it back." } },
			{ label = "You had to sit down halfway", result = { sanity = 5, willpower = 1, log = "The three of you sat on a black step and ate his sandwiches. The sun came up without anybody's help. 'Well, it can hear me from here,' said Old Pell, and he said it, with his mouth full. The step went warm. It stayed warm until you'd all finished.", page = "You got Old Pell halfway up a mountain. It turned out that halfway was near enough." } },
			{ label = "He ended up walking", result = { sanity = 5, charisma = 1, log = "You went down on one knee at the third bend, and you didn't get up. 'Give me that,' said Old Pell, and took your bag, and then he took your arm. He grumbled the whole way. At the top he said good morning, and then he looked at his knees. 'You two never said a word about this,' he told them.", page = "You were going to carry Old Pell up a mountain. He carried your bag." } },
		},
	}),
}
