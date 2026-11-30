--[[
	THE REIGN, SHARED (NON-CANON): cards any of the five Monarchs' vessels can draw in the
	years after the crown (Saga_Monarch.luau: sgm_crowned), beside each reign's own chain
	(Monarch_Reign.luau). Every card here says "(non-canon)" in its text.

	They come by weight in the reign's later years (the clock's mr_y<N>, Monarch_Clock.luau),
	once each: the power slipping in public, the people you live with noticing, a guild begging
	for help, researchers, people who want to kneel, the Association's register and its
	ultimatum, the far side calling, the Monarch's voice in your mouth, names you lose, tribute,
	a break abroad, an old raid partner, remembrance day, Gates drawn to you, the way out, an
	offer of a kingdom, an apprentice, a bounty. They feed the reign's deeds and fates: mr_hold_*
	(how much of you the power has), mr_guardian and mr_ruler, mr_known, mr_trusted, mr_feared.

	The Monarch's kind are followers bound in mana from the Gates; nothing here is the dead raised.
	Children in these cards are safe and unafraid; nobody is shown hurt in detail.
]]

local function card(e)
	e.once = true
	e.weight = e.weight or 24
	local w = e.when or {}
	w.minAge = w.minAge or 18
	local need = { "sgm_crowned" }
	if e.year and e.year > 0 then
		table.insert(need, "mr_y" .. e.year)
	end
	for _, f in w.flags or {} do
		table.insert(need, f)
	end
	w.flags = need
	w.notFlags = w.notFlags or {}
	table.insert(w.notFlags, "mr_reign_over")
	table.insert(w.notFlags, "world_rewritten")
	e.when = w
	e.year = nil
	assert(string.find(e.text, "(non-canon)", 1, true), e.id .. ": a reign card must say it's non-canon")
	return e
end

local KILLED = "Killed in a Monarch's reign (non-canon)"

return {
	card({
		id = "mr_sh_slip",
		year = 1,
		title = "The Power Slips",
		text = "At the bank counter, the power slips (non-canon): the glass between you and the teller frosts, or cracks, or hums, or bends, the way the thing inside you would have done it. Everyone in the queue is looking at you.",
		tags = { "strange" },
		choices = {
			{ label = "Laugh it off", clash = { stat = "charisma", foe = "A queue of staring people", coins = 2, base = 8, coinPower = 4 }, win = { charisma = 2, sanity = 2, log = "(non-canon) 'Hunters,' you said, and shrugged, and the queue laughed with you. The teller asked for an autograph." }, lose = { sanity = -3, setFlags = { "mr_filmed" }, log = "(non-canon) Nobody laughed. Somebody filmed it." } },
			{ label = "Leave, quickly", result = { sanity = -2, log = "(non-canon) You left without your money and walked for an hour until your hands were your own again." } },
			{ label = "Pay for the glass and apologise", result = { money = -5, charisma = 1, sanity = 2, log = "(non-canon) You paid for the glass and apologised to everyone in the queue, one at a time. It helped more than you expected." } },
		},
	}),
	card({
		id = "mr_sh_child",
		year = 1,
		title = "The Kid Who Waves",
		text = "There's a kid in your building, about eight, who waves at you every morning (non-canon). Today, waiting for the lift with her father, she asks you straight out: 'Are you a monster? Mum says you might be. I don't think so.'",
		tags = { "home" },
		choices = {
			{ label = "Show her something small and beautiful", result = { sanity = 6, charisma = 1, log = "(non-canon) You made her something small out of mana, a snowflake or a pebble of light or a beetle with glass wings, and it lasted all day. Her father didn't know what to say. She did: 'Told you.'" } },
			{ label = "Tell her you're just a Hunter", result = { sanity = 2, log = "(non-canon) 'Just a Hunter,' you said. She looked at you for a long time, the way children do, and decided to let you have that one." } },
			{ label = "Ask her father to keep her away from you", result = { sanity = -4, setFlags = { "mr_feared" }, log = "(non-canon) Her father nodded, too quickly. She still waves, from across the lobby. You can't always make yourself wave back." } },
		},
	}),
	card({
		id = "mr_sh_household",
		year = 1,
		title = "The People You Live With",
		text = "The people you share a household with have noticed (non-canon): the cold, or the heat, or the hum, or the weight, the nights you don't come home. Tonight they're sitting at the kitchen table, waiting for you, with the light on.",
		tags = { "home" },
		choices = {
			{ label = "Sit down and tell them everything", result = { sanity = 6, charisma = 1, setFlags = { "mr_confided" }, log = "(non-canon) You told them all of it. It took until morning. Nobody left the table." } },
			{ label = "Tell them it's a new Hunter technique", result = { sanity = -4, log = "(non-canon) They nodded. They didn't believe you. You all went to bed and lay awake." } },
			{ label = "Move out, to keep them safe", result = { sanity = -6, setFlags = { "mr_alone" }, log = "(non-canon) You packed one bag and left a note. You've been safe ever since, and lonely, and you tell yourself that's the price." } },
		},
	}),
	card({
		id = "mr_sh_footage",
		year = 2,
		title = "Caught on Camera",
		text = "Someone filmed you on a raid (non-canon), doing something no Hunter should be able to do, and it's everywhere: forty million views and a thousand theories, some of them close.",
		tags = { "strange" },
		choices = {
			{ label = "Own it, publicly", result = { charisma = 3, sanity = -2, setFlags = { "mr_known", "mr_public" }, log = "(non-canon) You gave one interview: yes, it was you; no, you won't explain; yes, the Gates near you are safe. The theories got wilder. The Gates stayed safe." } },
			{ label = "Deny everything", result = { sanity = -3, setFlags = { "mr_hidden" }, log = "(non-canon) A clever edit, you said. Most people believed you. The ones who didn't started watching." } },
			{ label = "Ask the Association to quietly bury it", clash = { stat = "charisma", foe = "A bureaucracy with opinions", coins = 3, base = 14, coinPower = 5 }, win = { sanity = 2, setFlags = { "mr_trusted" }, log = "(non-canon) The video vanished in a week. The Association asked for one favour in return. You owed them." }, lose = { sanity = -3, setFlags = { "mr_known" }, log = "(non-canon) They didn't bury it. They opened a file instead." } },
		},
	}),
	card({
		id = "mr_sh_begs",
		year = 2,
		title = "A Guild Begs",
		text = "A guild master you barely know is at your door at midnight (non-canon), shaking: her strike team is trapped in an S-rank Gate that's closing, and every S-rank she's called has said no. She's heard rumours about you. She's past caring what they mean.",
		tags = { "danger", "strange" },
		choices = {
			{ label = "Go in after them", hint = "(non-canon) An S-rank Gate, alone.", clash = { stat = "strength", foe = "An S-rank Gate, closing", enemy = "gate_s", coins = 4, base = 44, coinPower = 11, fight = true, fixed = true }, win = { charisma = 4, sanity = 4, money = { 100, 400 }, setFlags = { "mr_trusted", "mr_guardian" }, log = "(non-canon) You walked out with eleven Hunters behind you, a minute before it closed. The guild master didn't ask what you'd done in there. She just held on to your sleeve." }, lose = { vitality = { -240, -100 }, sanity = -6, cause = KILLED, log = "(non-canon) You got eight of them out. The Gate closed on the other three, and on part of you." } },
			{ label = "Send your kind in after them", hint = "(non-canon) Needs your kind at your back.", requires = { flags = { "mr_followers" } }, result = { sanity = -2, charisma = 2, setFlags = { "mr_trusted" }, log = "(non-canon) Your kind went in, and came out carrying eleven Hunters, very gently. The guild master stared at them for a long time." } },
			{ label = "Say no", result = { sanity = -6, log = "(non-canon) You said no, and closed the door, and listened to her walk away. The Gate closed at dawn." } },
		},
	}),
	card({
		id = "mr_sh_scholars",
		year = 3,
		title = "The Researchers",
		text = "A university's Gate research institute has worked out that something about you is very unusual (non-canon). They'd like to study you: nothing invasive, they promise, just readings, and a lot of questions. They've brought a contract and a very large cheque.",
		tags = { "strange" },
		choices = {
			{ label = "Let them study you", result = { intelligence = 4, sanity = -4, money = { 40, 120 }, setFlags = { "mr_studied" }, log = "(non-canon) A year of readings and questions. They learned a great deal and understood very little. So did you." } },
			{ label = "Only on your terms", clash = { stat = "charisma", foe = "An institute that wants everything", coins = 3, base = 12, coinPower = 5 }, win = { intelligence = 2, money = { 60, 160 }, sanity = 2, setFlags = { "mr_studied" }, log = "(non-canon) One day a month, your questions first, and the readings stay sealed. They agreed. Their findings helped three cities forecast breaks." }, lose = { sanity = -3, log = "(non-canon) They didn't like your terms. They left, and published a paper about you anyway, with your name taken out." } },
			{ label = "Send them away", result = { sanity = 1, log = "(non-canon) You sent them away. They left the cheque on your table, in case you changed your mind." } },
		},
	}),
	card({
		id = "mr_sh_devotees",
		year = 4,
		title = "The People Who Kneel",
		text = "Twelve people are kneeling on the pavement outside your building at dawn (non-canon). They've decided you're something holy, or something to be afraid of, and they'd like to follow you, either way. More come every week.",
		tags = { "strange" },
		choices = {
			{ label = "Tell them to stand up and go home", result = { charisma = 1, sanity = 2, log = "(non-canon) You told them, kindly and firmly, that you were a person and they should go home. Most of them did." } },
			{ label = "Let them follow you", result = { money = { 20, 80 }, sanity = -4, setFlags = { "mr_ruler", "mr_devotees" }, log = "(non-canon) They follow you now. They bring offerings. They call you by the Monarch's name. You've stopped correcting them." } },
			{ label = "Give them work: running the Gate shelters", result = { charisma = 3, sanity = 3, setFlags = { "mr_guardian" }, log = "(non-canon) If they want to serve something, they can serve the shelters. Forty basements on your side of the city now have someone at the door every night." } },
		},
	}),
	card({
		id = "mr_sh_register",
		year = 3,
		title = "The Association's Register",
		text = "The Association wants you on a new register (non-canon): 'strategic assets', a short list, with a tracker on your wrist, a duty phone, and a promise to answer when they call. The file they slide across the desk is very thin. Yours is the first name on it.",
		when = { flags = { "mr_known" } },
		choices = {
			{ label = "Sign, and wear the tracker", result = { money = { 60, 200 }, sanity = -2, setFlags = { "mr_trusted", "mr_registered" }, log = "(non-canon) You signed. The phone rings about once a month. Every time, a city has a better night than it would have." } },
			{ label = "Answer when they call, but no tracker", clash = { stat = "charisma", foe = "The Association's caution", coins = 3, base = 14, coinPower = 5 }, win = { sanity = 2, setFlags = { "mr_trusted" }, log = "(non-canon) They agreed: your word instead of a tracker. You've kept it every time." }, lose = { sanity = -3, setFlags = { "mr_feared" }, log = "(non-canon) They didn't agree, and they wrote down that you'd refused." } },
			{ label = "Refuse", result = { willpower = 2, setFlags = { "mr_feared" }, log = "(non-canon) You refused. The director wrote something on the thin file. It got thicker after that." } },
		},
	}),
	card({
		id = "mr_sh_ultimatum",
		year = 7,
		title = "The Ultimatum",
		text = "A letter with the Association's seal (non-canon): you're asked to leave the city within a month, 'for public safety'. If you don't, a joint task force of every S-rank they can borrow will escort you out. The letter is very polite.",
		tags = { "danger" },
		when = { flags = { "mr_known", "mr_feared" } },
		choices = {
			{ label = "Leave", result = { district = "random", sanity = -4, setFlags = { "mr_exiled" }, log = "(non-canon) You left. The new city doesn't know you yet. You're trying to keep it that way." } },
			{ label = "Stay, and let them try", hint = "(non-canon) A task force of S-ranks.", clash = { stat = "strength", foe = "The Association's task force", enemy = "rogue_hunter", coins = 4, base = 46, coinPower = 12, fight = true, fixed = true }, win = { sanity = -6, setFlags = { "mr_ruler" }, log = "(non-canon) They came, and they couldn't, and nobody died. The Association stopped sending letters. The city knows who it can't make leave." }, lose = { vitality = { -260, -120 }, sanity = -8, district = "random", cause = KILLED, log = "(non-canon) They could, just. You woke up in another city with a polite note on the pillow." } },
			{ label = "Go to the director and talk", clash = { stat = "charisma", foe = "A frightened institution", coins = 3, base = 18, coinPower = 6 }, win = { charisma = 3, sanity = 4, clearFlags = { "mr_feared" }, setFlags = { "mr_trusted" }, log = "(non-canon) You talked all night. By morning the letter was withdrawn and you had the director's private number." }, lose = { sanity = -4, log = "(non-canon) She listened, and was sorry, and the letter stood. You have three weeks." } },
		},
	}),
	card({
		id = "mr_sh_far_side",
		year = 2,
		title = "The Far Side Calls",
		text = "Every Gate you pass now (non-canon), you can feel the far side of it, pulling, the way a tide pulls: not dangerous, exactly, just insistent. Home, it says, in the Monarch's voice. Come home. Tonight it's louder than usual.",
		tags = { "strange" },
		choices = {
			{ label = "Stand at a Gate's mouth and listen", result = { intelligence = 2, sanity = -5, setFlags = { "mr_hold_1" }, log = "(non-canon) You listened until dawn. It sounded so much like somewhere you'd lived once." } },
			{ label = "Tell it no, out loud", clash = { stat = "willpower", foe = "The far side of every Gate", coins = 3, base = 18, coinPower = 6, fixed = true }, win = { willpower = 3, sanity = 3, log = "(non-canon) 'No,' you said, in your own voice. The pull eased off, for a while." }, lose = { sanity = -5, setFlags = { "mr_hold_1" }, log = "(non-canon) You said no. It didn't sound like your voice." } },
			{ label = "Spend the night with friends, far from any Gate", result = { charisma = 1, sanity = 3, log = "(non-canon) You couldn't feel it at all from the karaoke booth, and your friends sang terribly, and it was perfect." } },
		},
	}),
	card({
		id = "mr_sh_voice",
		year = 5,
		title = "The Voice in Your Mouth",
		text = "In a meeting, you hear yourself say something in a voice that isn't yours (non-canon): older, colder, used to being obeyed. Everybody at the table goes quiet. You're not sure what you said.",
		tags = { "strange" },
		choices = {
			{ label = "Take your own voice back", clash = { stat = "willpower", foe = "A dead king's voice", coins = 3, base = 22, coinPower = 7, fixed = true }, win = { willpower = 3, sanity = 3, log = "(non-canon) 'Sorry,' you said, in your own voice, and made a joke, and the meeting went on. Your hands shook under the table for an hour." }, lose = { sanity = -6, setFlags = { "mr_hold_2" }, log = "(non-canon) You tried to take it back. The voice finished the meeting for you. Everyone agreed with it." } },
			{ label = "Let it finish what it was saying", result = { charisma = 3, sanity = -6, setFlags = { "mr_hold_2" }, log = "(non-canon) It finished. Everyone agreed with it. You'd never been so persuasive, and you'd never been so frightened." } },
		},
	}),
	card({
		id = "mr_sh_name",
		year = 6,
		title = "A Name You Lost",
		text = "An old friend waves at you across the market, and you wave back, and you can't remember their name (non-canon). You've known them for twenty years. The power has been taking little things for a while. This is not a little thing.",
		when = { flags = { "mr_hold_1" } },
		choices = {
			{ label = "Call them tonight and ask", result = { charisma = 2, sanity = 3, log = "(non-canon) You called and asked. They told you, and didn't laugh, and you talked for an hour, and you wrote their name on your hand." } },
			{ label = "Let it go", result = { sanity = -5, setFlags = { "mr_hold_2" }, log = "(non-canon) You let it go. It hasn't come back. Neither have a few others." } },
		},
	}),
	card({
		id = "mr_sh_tribute",
		year = 4,
		title = "Tribute",
		text = "Your kind have started bringing you things from their Gates (non-canon): mana crystals, mostly, laid on your doorstep at dawn, big ones, the kind guilds fight over. They seem to think this is what a king is owed.",
		when = { flags = { "mr_followers" } },
		choices = {
			{ label = "Accept it", result = { money = { 150, 500 }, sanity = -2, setFlags = { "mr_ruler", "mr_tribute" }, log = "(non-canon) You accepted it. They were very pleased. There's more every month." } },
			{ label = "Give it all to the Gate shelters", result = { charisma = 3, sanity = 4, setFlags = { "mr_guardian" }, log = "(non-canon) Every crystal went to the shelters and the families of Hunters lost in the war. Your kind didn't understand, and brought more." } },
			{ label = "Tell them to stop", result = { willpower = 2, log = "(non-canon) You told them a king is owed nothing. They argued, in their way, and stopped." } },
		},
	}),
	card({
		id = "mr_sh_abroad",
		year = 5,
		title = "A Break Abroad",
		text = "An S-rank Dungeon Break in a city on the other side of the world (non-canon), and its own Hunters are losing. Nobody has asked you. Nobody knows to. You could be there by morning.",
		tags = { "danger" },
		choices = {
			{ label = "Go", clash = { stat = "strength", foe = "An S-rank break abroad", enemy = "gate_s", coins = 4, base = 46, coinPower = 12, fight = true, fixed = true }, win = { charisma = 3, sanity = 3, money = { 200, 700 }, setFlags = { "mr_guardian" }, log = "(non-canon) You were there by morning and gone by night. The city's news called it a miracle. A few people there know better." }, lose = { vitality = { -240, -100 }, sanity = -6, cause = KILLED, log = "(non-canon) You held it until their reserves arrived, and then slept for a week in a hospital whose language you didn't speak." } },
			{ label = "Stay where you're needed", result = { sanity = -2, log = "(non-canon) You stayed. You watched the news all night. They held it, at a cost." } },
		},
	}),
	card({
		id = "mr_sh_partner",
		year = 3,
		title = "An Old Raid Partner",
		text = "Someone you used to raid with, back when you were only a Hunter, finds you at your usual noodle shop (non-canon). They sit down and look at you for a long time. 'Is it still you in there?' they ask.",
		choices = {
			{ label = "Tell them a story only you would know", result = { charisma = 2, sanity = 5, log = "(non-canon) You told them about the time you both got lost in a C-rank Gate and argued about a map for two hours. They laughed until they cried. 'It's you,' they said." } },
			{ label = "Tell them the truth: you're not sure", result = { willpower = 3, sanity = 2, setFlags = { "mr_confided" }, log = "(non-canon) 'I'm not sure,' you said. They nodded, and ordered for both of you, and came back the next week to check." } },
			{ label = "Tell them to leave", result = { sanity = -4, setFlags = { "mr_alone" }, log = "(non-canon) They left. They didn't come back. You eat at a different noodle shop now." } },
		},
	}),
	card({
		id = "mr_sh_memorial",
		year = 1,
		title = "Remembrance Day",
		text = "The anniversary of the war's end (non-canon). The whole city stands silent for a minute at noon, for the people the war took. You stand in the plaza with everyone else, with what you carry now inside you, and nobody around you knows.",
		choices = {
			{ label = "Stand with them", result = { sanity = 5, log = "(non-canon) A minute of silence, shoulder to shoulder with strangers. For one minute you were exactly as human as everyone else." } },
			{ label = "Speak at the memorial", clash = { stat = "charisma", foe = "A plaza full of grief", coins = 2, base = 10, coinPower = 4 }, win = { charisma = 3, sanity = 4, log = "(non-canon) You spoke about the people who didn't come home, and about keeping the Gates shut so nobody else has to stand here. People came up afterwards to shake your hand." }, lose = { sanity = -2, log = "(non-canon) Your voice went strange halfway through, and you stopped, and somebody else finished for you." } },
			{ label = "Stay home", result = { sanity = -2, log = "(non-canon) You stayed home and watched it on television. It felt like watching from very far away." } },
		},
	}),
	card({
		id = "mr_sh_drawn",
		year = 6,
		title = "Gates That Open for You",
		text = "Gates have started opening near wherever you live (non-canon): small ones, mostly, one or two a month, as if the power in you were pulling them through. The neighbours have noticed. So has the Association.",
		tags = { "danger" },
		choices = {
			{ label = "Guard the street yourself, every night", clash = { stat = "vitality", foe = "Gates that come to you", enemy = "gate_a", coins = 4, base = 32, coinPower = 9, fight = true, fixed = true }, win = { charisma = 2, sanity = 2, setFlags = { "mr_guardian" }, log = "(non-canon) Every Gate that opened near you closed before dawn. The street started leaving its lights on for you." }, lose = { vitality = { -160, -60 }, sanity = -4, setFlags = { "mr_guardian" }, cause = KILLED, log = "(non-canon) One of them broke before you got there. You closed it, at a cost." } },
			{ label = "Let your kind guard them", hint = "(non-canon) Needs your kind at your back.", requires = { flags = { "mr_followers" } }, result = { sanity = -1, setFlags = { "mr_ruler" }, log = "(non-canon) Your kind guard the Gates that come to you now. The street is safe. The street is also, very clearly, yours." } },
			{ label = "Move somewhere with fewer people", result = { district = "random", sanity = -3, log = "(non-canon) You moved somewhere quieter. The Gates followed you there too, but there's nobody near them now except you." } },
		},
	}),
	card({
		id = "mr_sh_way_out",
		year = 8,
		title = "The Way Out",
		text = "An old woman who used to measure Gates for the Association finds you (non-canon). She's spent her retirement studying the vessels, quietly, and she's sure of one thing: the power can be given back, but only by someone who still knows exactly who they are.",
		choices = {
			{ label = "Listen to all of it", result = { intelligence = 2, willpower = 3, sanity = 4, setFlags = { "mr_knows_way" }, log = "(non-canon) She talked for an afternoon. It's not a method, exactly; it's a condition. You have to still be you at the end. You wrote that down." } },
			{ label = "Tell her you don't want to know", result = { sanity = -2, log = "(non-canon) She nodded and left her number on the table. You haven't thrown it away." } },
		},
	}),
	card({
		id = "mr_sh_rescue",
		year = 3,
		title = "The Bus on the Bridge",
		text = "During a Dungeon Break downtown, something of your kind pulls a bus full of commuters back from the edge of a broken bridge and sets it down very gently (non-canon), and then simply leaves. The news is showing it on a loop. Nobody can explain it. You can.",
		choices = {
			{ label = "Say it was yours", result = { charisma = 4, sanity = 2, setFlags = { "mr_known", "mr_trusted" }, log = "(non-canon) You said, in one short statement, that it was yours, and that it would happen again if it needed to. Some people were frightened. More of them were grateful." } },
			{ label = "Say nothing", result = { sanity = 3, log = "(non-canon) You said nothing, and watched the footage again at home, and felt something you hadn't in a while: proud." } },
		},
	}),
	card({
		id = "mr_sh_mirror",
		year = 10,
		title = "The Mirror",
		text = "You don't recognise the face in the bathroom mirror this morning (non-canon). It takes you a full minute. It's still your face, mostly. The eyes are the Monarch's.",
		tags = { "strange" },
		choices = {
			{ label = "Look until you find yourself", clash = { stat = "willpower", foe = "A stranger in the mirror", coins = 3, base = 24, coinPower = 7, fixed = true }, win = { willpower = 3, sanity = 6, log = "(non-canon) You looked until the face was yours again: the scar, the crooked tooth, the frown line. You laughed at yourself. It was your laugh." }, lose = { sanity = -6, setFlags = { "mr_hold_2" }, log = "(non-canon) You looked until it didn't matter whose face it was. You went to work." } },
			{ label = "Cover the mirror", result = { sanity = -3, log = "(non-canon) You covered the mirror with a towel. You've covered a lot of mirrors since." } },
		},
	}),
	card({
		id = "mr_sh_kingdom_offer",
		year = 11,
		title = "An Offer of a Kingdom",
		text = "A government you won't name in your diary makes you an offer (non-canon): an island ringed with Gates that nobody can hold, and sovereignty over it, flag and all, if you'll hold it. A kingdom, on this side of the Gates, signed and sealed.",
		choices = {
			{ label = "Accept the island", result = { money = { 500, 1500 }, sanity = -4, setFlags = { "mr_ruler", "mr_island" }, log = "(non-canon) You accepted. The island's Gates are quiet now, and its people are safe, and they call you by a title you never asked for." } },
			{ label = "Hold its Gates, but refuse the crown", result = { charisma = 3, sanity = 3, setFlags = { "mr_guardian" }, log = "(non-canon) You'll hold its Gates, you said, but nobody's king. They didn't understand. The island is safe anyway." } },
			{ label = "Refuse", result = { willpower = 2, log = "(non-canon) You refused. One kingdom was enough, and you already carry it." } },
		},
	}),
	card({
		id = "mr_sh_apprentice",
		year = 7,
		title = "The Apprentice",
		text = "A young A-rank, barely twenty, asks you to teach her (non-canon). She doesn't know what you are. She only knows that you're the best Hunter she's ever seen, and that you're kind to rookies, and she'd like to be both.",
		choices = {
			{ label = "Teach her", result = { charisma = 3, sanity = 5, log = "(non-canon) You taught her everything a Hunter should know and nothing a Monarch should. She's very good now. She visits on your birthday." } },
			{ label = "Tell her to find someone safer", result = { sanity = -2, log = "(non-canon) You told her to find someone safer. She did. You watch her raids on the news." } },
		},
	}),
	card({
		id = "mr_sh_bounty",
		year = 9,
		title = "The Bounty",
		text = "Someone abroad has put a price on the vessels (non-canon): a fortune for proof of any one of them, alive or otherwise. Rogue Hunters have started arriving in your city in ones and twos, asking questions in the wrong tea houses and the wrong guild halls.",
		tags = { "danger" },
		choices = {
			{ label = "Meet them, one by one", clash = { stat = "strength", foe = "Bounty-hunting rogues", enemy = "rogue_hunter", coins = 4, base = 40, coinPower = 11, fight = true, fixed = true }, win = { sanity = -3, setFlags = { "mr_feared" }, log = "(non-canon) They stopped coming after the fourth. The word got around. Nobody collects on you." }, lose = { vitality = { -200, -80 }, sanity = -5, cause = KILLED, log = "(non-canon) The sixth one was good. You'll be more careful now." } },
			{ label = "Hand them to the Association", hint = "(non-canon) Needs the Association's trust.", requires = { flags = { "mr_trusted" } }, result = { charisma = 2, sanity = 2, log = "(non-canon) The Surveillance Team took them in, one by one, and the Association quietly made the bounty illegal." } },
			{ label = "Disappear for a year", result = { district = "random", sanity = -4, log = "(non-canon) You disappeared for a year. When you came back, someone else had paid the bounty off. You never found out who." } },
		},
	}),
	card({
		id = "mr_sh_quiet",
		year = 4,
		title = "A Quiet Year",
		text = "Nothing happens this year (non-canon). No Hunters at the door, no breaks, no voices. The power sleeps, mostly. You'd forgotten what an ordinary year felt like.",
		choices = {
			{ label = "Enjoy every day of it", result = { sanity = 7, log = "(non-canon) You cooked, and walked, and slept late, and called everyone you love. It was the best year in a long time." } },
			{ label = "Spend it with family", result = { charisma = 2, sanity = 4, log = "(non-canon) You spent it with the people who knew you before the crown. They still do." } },
			{ label = "Train", result = { strength = { 1, 3 }, willpower = { 1, 3 }, sanity = 2, log = "(non-canon) You trained, for the sheer pleasure of getting better at something the ordinary way." } },
		},
	}),
}
