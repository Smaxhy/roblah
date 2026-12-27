--[[
	SITTING DOWN AT HOME (BitLeveling, ORIGINAL GAME CONTENT): what somebody at home says when you
	come in, by what you did last, and the few things you can say back. In the walked city it opens
	as a panel (server/HunterLive/HomeTable, UI/TalkBox) from the prompt beside each of them.

		T.SAY[why][kind or "any"] = { a line, ... }      {fy} is what you call them
		T.BACK[id] = { label, hint, once = { ... what it moves, once a year each }, text = { ... } }
	why: "ill", "lost", "won", "left" (a Gate you stayed away from broke), "rank", "sent", "cold",
	"row", "visit", "mem", "wish", "habit". Family.luau picks it (api.sit) and pays out (api.sat).
]]
local T = {}

T.SAY = {
	ill = {
		any = { "The plate comes over before you can ask. {fy} {fySign}. 'Eat,' says {fy}. 'It's nothing.'", "{fy} {fySign}. You both look at it, and then you both look at the window." },
	},
	lost = {
		mother = { "'Show me both hands.' You show her both hands. She counts the fingers anyway. 'It was in the paper,' she says. 'It didn't say your name. I rang everybody.'" },
		father = { "Dad's ironing a shirt. He doesn't iron. 'I heard it went badly,' he says, to the shirt." },
		grandparent = { "'I've lost bigger ones than that,' says {fy}, who has never been inside a Gate. 'Sit. Tell me what it smelled like.'" },
		sibling = { "'You look awful,' says {fy}, and moves the good cushion over to your side without being asked." },
		partner = { "It's four in the morning and the light's on. {fy} is doing a jigsaw, and has put nine pieces in the wrong place." },
		child = { "'Did you lose?' says {fy}. 'I lost at school too. We can have the same biscuit.'" },
		any = { "{fy} has heard. You can tell, because {fy} is talking about the weather, and there isn't any." },
	},
	won = {
		mother = { "The cutting's on the fridge already. It has your name in it, spelled wrong. She's put it right, in pen.", "'And was it dangerous?' says Mum. You say no. She writes something on the calendar. It says 'Yes'." },
		father = { "'Was it a big one?' says Dad. Quite big, you say. He goes out to the garage to tell somebody. There's nobody in the garage." },
		grandparent = { "'And did you wear the scarf?' That's the first question. The Gate is the ninth." },
		sibling = { "'I told them at work it was you,' says {fy}. 'They said who. So I've brought photographs. You're going to hate them.'" },
		partner = { "There's a plate with another plate on top of it, and it's still warm. 'I guessed,' says {fy}." },
		child = { "{fy} has drawn it. You're very tall. The monster is saying sorry." },
		any = { "'It was on the radio,' says {fy}. 'I said, that one eats at my table. They said which one. I said, the hungry one.'" },
	},
	left = {
		any = { "The news is on with no sound. {fy} turns it off when you come in. 'You're home, anyway,' says {fy}. It's meant kindly. It's very loud.", "'Nobody can go to all of them,' says {fy}, before you've said anything at all." },
		grandparent = { "'Nobody can go to all of them,' says {fy}. A bit later: 'The fish shop's gone.' A bit later: 'Eat.'" },
		child = { "'Were you there?' says {fy}. 'They said on TV that nobody was there.' {fy} waits. {fy} is very good at waiting." },
	},
	rank = {
		mother = { "'Say it again,' says Mum. 'Slower. I want to do it like that when I ring my sister.'" },
		father = { "Dad has measured the wall for the certificate. There's no certificate. 'There should be,' says Dad." },
		grandparent = { "{fy} has looked your new letter up in the big dictionary. 'It doesn't mention you,' says {fy}, very put out." },
		sibling = { "'So do I have to salute now?' {fy} salutes. It's the wrong hand. It's been the wrong hand all week." },
		child = { "'Are you the best one now?' You say no. {fy} thinks about it. 'Are you the best one in this flat?'" },
		any = { "'I knew the day I met you,' says {fy}, who said nothing of the kind the day you met." },
	},
	sent = {
		any = { "'We didn't need it,' says {fy}. There's a new kettle. You both look at the kettle. 'That was on offer,' says {fy}." },
		grandparent = { "Your money's in the envelope, in the tin, in the other tin. 'It's for when you need it,' says {fy}." },
		sibling = { "'I'm paying you back,' says {fy}, and gives you a list. It says what you owe. It starts when you were six." },
	},
	cold = {
		any = { "'Tea?' says {fy}. It's what you'd say to the man who reads the meter." },
		child = { "'Hello,' says {fy}, to the wall beside you." },
		sibling = { "{fy} looks up, and looks down again. The TV's off. {fy} goes on watching it." },
	},
	row = {
		any = { "Everybody's being very polite. Somebody has dried the same cup three times.", "'I'm not cross,' says {fy}. The saucepans go away one by one. You can hear each of them." },
	},
	visit = {
		any = { "{fy} opens the door and doesn't say how long it's been. The calendar in the hall says it. Somebody's been crossing off the Sundays." },
		sibling = { "'Oh. It's you,' says {fy}. 'I thought you'd be taller by now.' And then {fy} doesn't let go of your sleeve." },
	},
	mem = {
		any = { "{fyMem} {fy} hasn't forgotten: your chair's pulled out before you're through the door." },
	},
	wish = {
		any = { "'I don't want anything,' says {fy}. And then, to the window: '{fyWish}.'", "You ask what {fy} would like. 'Nothing.' You wait. The clock goes round. '{fyWish},' says {fy}. 'If you're asking.'" },
	},
	habit = {
		any = { "Nothing's changed. {fy} still {fyHabit}. You find you'd been counting on it.", "It's an ordinary evening. {fy} {fyHabit}. Nothing breaks, all evening long." },
		child = { "'You can sit here,' says {fy}, and moves a bear. The bear had been there first. The bear's fine about it." },
	},
}

-- what you can say back. eat: whenever you haven't. The others by why. do: Family.luau's own effects
T.BACK = {
	eat = {
		label = "Eat with {fy}", hint = "Your next Gate: blows hurt 4% less, healing does 5% more", fx = { fed = true, bond = 1 },
		text = {
			"You eat. {fy} watches you do it. It's {fy}'s favourite programme. You'll go in full.", "There was soup, and then there was the soup that was being kept for you. You'll go in full.",
			"You say you're not hungry. There's a plate in front of you before you've finished saying it. You'll go in full.", "{fy} gives you the big piece, and says it's the small one. You'll go in full.",
		},
		child = { "{fy} has made toast. It has everything on it. Everything. You eat it. You'll go in full." },
	},
	tell = {
		label = "Tell {fy} how it really was", hint = "Closer, and it weighs less", fx = { bond = 3, sanity = 3 },
		text = { "You tell it properly, with the bad part in. {fy} doesn't say anything clever. {fy} moves up on the bench until you're both warm.", "It takes an hour. The tea goes cold, and so does the next one. {fy} doesn't get up to make a third. 'Go on,' says {fy}." },
		child = { "You tell {fy} the part with the stairs, and leave out the rest. 'And then you came home,' says {fy}, to finish it." },
	},
	sorry = {
		label = "Say sorry", hint = "Closer, and home's warmer", fx = { bond = 4, home = 3 },
		text = { "You say it to the teapot. {fy} says it back, also to the teapot. It's a start. The teapot looks pleased.", "It comes out in the wrong order. {fy} puts it in the right one, and keeps it, and passes you the bread." },
	},
	ask = {
		label = "Ask what's wrong", hint = "What would help", fx = { bond = 2 },
		text = { "'{fySays},' says {fy}. A good doctor would help. So would your Sundays. (Your FAMILY page has both.)" },
	},
	wish = {
		label = "Say you'll see what you can do", hint = "They'll remember it", fx = { bond = 2, mem = "You said you'd see what you could do." },
		text = { "'Don't you dare,' says {fy}, and is happy until Thursday." },
	},
	again = {
		label = "Let {fy} tell it again", hint = "Home's warmer", fx = { home = 2, bond = 1 },
		text = { "It gets better every time. There's a dog in it now. There was never a dog.", "{fy} does all the voices. Yours is very squeaky. You let it go." },
	},
	sit = {
		label = "Just sit for a while", hint = nil, fx = { home = 1, sanity = 1 },
		text = { "You don't say much. The kettle does most of the talking.", "Nobody asks you anything for an hour. You hadn't known how much you wanted that.", "It rains. You watch it do it. 'It's coming down,' says {fy}, after a while, and you agree that it is." },
	},
}
T.FOR = { ill = "ask", lost = "tell", won = "tell", left = "tell", cold = "sorry", row = "sorry", visit = "sorry", wish = "wish", mem = "again" }

return T
