--[[
	WHAT YOUR CHOICES DO: the numbers and the short words (Fallout.luau is the engine, the cards are
	Events/Fallout_*.luau). ORIGINAL GAME CONTENT. Everything a player reads here is one plain sentence.
]]

local D = {}

D.NUM = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
D.NTH = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth" }

-- ── the odds ──
-- how likely somebody else clears a Gate you said no to, by its reading (E to S)
D.OTHERS = { 0.74, 0.7, 0.64, 0.57, 0.48, 0.38 }
-- fail: how much likelier nobody comes. dead: how many a break takes. close: what it does to somebody
-- you know. heal: how fast a city calms down in a year. give: how many you let break in one district
-- before its streets are given up. win: how many cleared there open them again
D.DIFF = {
	easy = { fail = 0.6, dead = 0.5, close = 0.4, heal = 34, give = 4, win = 1 },
	normal = { fail = 1, dead = 1, close = 1, heal = 26, give = 3, win = 2 },
	crisis = { fail = 1.2, dead = 1.25, close = 1.2, heal = 20, give = 3, win = 2 },
	extreme = { fail = 1.35, dead = 1.6, close = 1.5, heal = 15, give = 2, win = 3 },
}
-- a break nobody stopped, in a full street: who dies and who's hurt, by the Gate's real rank
D.DEAD = { { 0, 2 }, { 0, 3 }, { 1, 6 }, { 3, 12 }, { 9, 32 }, { 40, 170 } }
D.HURT = { { 2, 8 }, { 4, 14 }, { 8, 28 }, { 20, 60 }, { 50, 160 }, { 200, 900 } }
-- what it costs the ones who went instead of you: { somebody dies, somebody's hurt }
D.COST = { { 0.02, 0.22 }, { 0.03, 0.28 }, { 0.06, 0.32 }, { 0.09, 0.38 }, { 0.13, 0.42 }, { 0.2, 0.45 } }
-- people who are alive because a Gate was cleared in time, in a full street
D.SAVES = { { 1, 3 }, { 2, 6 }, { 4, 11 }, { 9, 24 }, { 20, 45 }, { 70, 160 } }
-- how much a break shakes the city it's in (0 to 100: uneasy from 25, chaos from 60)
D.SHAKE = { 20, 26, 34, 46, 62, 85 }
D.UNEASY, D.CHAOS = 25, 60
-- prices, while a city is like that
D.PRICE = { [1] = 0.05, [2] = 0.13, given = 0.08 }

-- the roster asks a licensed Hunter: years it leaves you alone first, the odds of a year after that,
-- the age it stops at, how many cards may be waiting, and how far from your own rank the Gate is
D.ASK = { gap = 3, odds = 0.7, last = 62, room = 2, offset = { 0, 0, 0, -1, 1 } }

-- ── before you choose ──
D.STAKE = {
	many = "About {n} people live here.",
	some = "About {n} people live near it.",
	none = "Hardly anybody lives near it.",
	hold = "If nobody goes, it breaks in about {days} days.",
	out = "About {n} people live in these streets.",
	-- (a district that has lost nearly as many as it can take, and one that's given up already)
	brink = "One more lost here, and the city gives these streets up.",
	win = "Clear it, and the streets round {place} open again.",
	winning = "Clear it and {n} more, and the streets round {place} open again.",
}
-- how sure it is that somebody else goes: by the real odds
D.SKIP = {
	{ at = 0.8, line = "Somebody else will almost surely go." },
	{ at = 0.62, line = "Somebody else will probably go." },
	{ at = 0.42, line = "Somebody else might go. They might not." },
	{ at = -1, line = "There may be nobody else." },
}
D.SHORT = "They've asked you a few times now, and the list is getting short."
D.FAR = "It's too strong for you. Bigger Hunters are on their way."
-- somebody you know is near it: {W} is who, {w} how far
D.NEAR = {
	nursery = "{W}'s nursery is {w}.",
	school = "{W}'s school is {w}.",
	work = "{W} works {w}.",
	home = "{W} lives {w}.",
	hunter = "{W} lives {w}, and won't wait for a team.",
}
-- ── a Gate in the walked city that you left to others ──
-- its card says who lives there and how likely it is that somebody else goes (Fallout.liveStake); what
-- you hear when it's over (Fallout.liveLeft). {Gate}, {toll} (who died), {who} and {Team} (who went instead)
D.LIVE = {
	titles = { others = "SOMEBODY ELSE WENT", broke = "THE GATE YOU LEFT", now = "THE GATE YOU LEFT BROKE", call = "{W} IS CALLING", back = "YOU CAME BACK" },
	shut = {
		"{Team} shut {Gate}. One of them was {who}, who had the night off.",
		"{Gate} is shut. {who} saw your name crossed out on the list, and signed under it.",
		"{Gate} is shut, and nobody in the street was hurt. {who} went in instead of you.",
	},
	hurt = "{Gate} is shut. {who} went instead of you, and is in hospital.",
	died = "{Gate} is shut. {who} went instead of you, and didn't come out.",
	never = "{Team} went into {Gate} instead of you. Nobody has come out.",
	broke = "{Gate} broke. {toll}",
	now = "It's out in the street. You can still go.",
	call = "'It's humming,' says {f}. 'I can feel it in the floor. Is anybody coming?'",
	back = "You left it, and then you came after all. {n} alive because of that.",
	-- (what became of the one you know near it)
	near = {
		hurt = "{W} is in hospital, and says it's nothing.",
		shaken = "{W} saw it, and is fine. Go home tonight.",
		alone = "{W} stood at the tape with half a shield until it was over.",
		missed = "{W} had missed the bus. That's the only reason.",
	},
	inside = "A team is already on its way in.",
	press = { "You left it to others.", "You left it to others. The list is getting short." },
}
D.FARWORD = { "two streets away", "across the road", "round the corner", "one stop down the line", "behind the next block" }

-- ── people ──
-- somebody who was there. {name}, who <this>. No two begin the same way
D.WHAT = {
	"drove the night bus", "sold umbrellas by the station", "taught the violin on the third floor", "mended watches in a booth as wide as a door",
	"knew every dog in the street by name", "was two weeks from retiring", "kept pigeons on the roof", "cooked for four hundred children a day",
	"had just bought a bicycle", "sang in the lift", "carried everybody's shopping up", "played the tuba, badly, on Sundays",
	"opened the bakery at five", "wrote the answers in the crossword in pen", "swept the steps nobody asked them to sweep", "had a joke for every customer",
	"looked after the flowers on the roundabout", "was learning to swim at sixty", "lent out books and never asked for them back", "ran the key and shoe stall",
	"fed half the cats in the district", "always held the door", "painted the numbers on the houses", "waved at trains",
}
-- a child who was there and is fine: {name}, who <this>
D.KID = {
	"was at the window with a telescope", "had a frog in a lunchbox", "was up a tree", "had two different shoes on", "was selling lemonade", "had just lost a tooth",
	"was asleep on a pile of coats", "had learned to whistle that morning",
}

-- ── the day somebody else went ──
-- {day} the day it was cleared, {who} the one who led it, {team} the ones who went in
D.CLEARED = {
	"Day {day}: {who} took the place you left, and led six people in. Seven came out. {who} sent the list back to the desk with a tick by each name.",
	"{Team} cleared it on day {day}. Nobody was hurt, and the buses were running again by the evening.",
	"Day {day}: {who} went in, and came out with everyone, and a fish. Nobody ever explained the fish.",
	"It was cleared on day {day}. {who} did it with a team who'd met that morning. They have dinner together now, on Thursdays.",
	"{Team} had it shut by day {day}. The street put out chairs for them. They were too tired to sit up in them.",
}
D.CLEARED_HURT = {
	"{Team} cleared it on day {day}. Two of them are in hospital. One is {who}, who signed on the line under yours.",
	"Day {day}, second try: cleared. {who} went in both times, and has a cast up to the elbow.",
	"It was cleared on day {day}. {who} held the way out until the rest were through. The doctors say {who} will walk. They say it carefully.",
}
D.CLEARED_DIED = {
	"{Team} cleared it on day {day}. Five went in and four came out. The fifth was {who}.",
	"The Gate was cleared on day {day}. {who} went back in for somebody, and that somebody came out.",
}
-- a friend with a licence took your place
D.CLEARED_FRIEND = "{who} went instead of you, on day {day}. {who} came round after, smelling of smoke, to say it was easy. It took three goes to pick up the cup."
-- one that was never yours to clear, and broke
D.BROKE_FAR = "{Gate} broke on the {nth} day. {toll} It was {rank}. Nobody your size could have stopped it."
D.BROKE_PLAIN = "{Gate} broke on the {nth} day. {toll}"
-- you weren't there to clear it, but you did something
D.STAYED_FINE = {
	"You kept people back till the van came. The Gate was cleared on day {day}, and nobody in the street was hurt.",
	"Because the street was empty when the team got there, they went straight in. Cleared on day {day}. Nobody hurt.",
}
D.CALLED_FINE = {
	"Because it was called in so fast, a team was there by lunch. Cleared on day {day}. Nobody hurt.",
	"The operator rang you back on day {day}. 'It's shut,' she said. 'I thought you'd like to know.' They never ring back.",
}
D.STAYED_BROKE = "{Gate} broke on the {nth} day all the same. The street was already empty. {toll}"

-- ── the streets ──
D.LEVEL = { [0] = "calm", "uneasy", "chaos" }
D.LEVEL_LINE = {
	[0] = "Shops open, buses on time.",
	"Some shops are shut. People walk home before dark.",
	"Shops are shut. Curfew at nine. People are leaving.",
}
D.TURN = {
	up = { "{city} is uneasy. Half the shutters stay down, and people walk home before it's dark.", "{city} is in chaos. There's a curfew at nine, the schools are shut, and the queue for bread goes round the corner." },
	down = { "{city} is calm again. The buses are on time. Everybody complains about them, just like before.", "{city} is quieter now. The curfew's gone. The shutters go up one at a time." },
}

-- ── streets given up ──
-- so many Gates broke there that nobody goes back. {place} is what people call it, {More} how many
-- cleared Gates in that district would open it again, {k} how many this life let go there
D.GIVEN = {
	shake = 90, -- how the streets are the day it happens (0 to 100)
	warn = "The Mayor was on the News, in front of a map. 'One more like that round {place},' she said, 'and we'll have to give those streets up.'",
	news = "The streets round {place} have been given up. There's a fence, and nobody lives behind it.",
	you = "You let {k} Gates go there.",
	line = "The streets round {place} are given up. {More} cleared in {city} would open them again.",
	far = "The streets round {place} are given up.",
	left = "{More} cleared in {city} would open them again.",
	one = "{More}, and the fence at {place} comes down.",
	won = "They've taken the fence down at {place}. People are moving back in.",
	wonYou = "You cleared the last Gate that was in the way.",
	stays = "The streets round {place} are still behind a fence.",
	back = "The streets round {place} were given up once. People live there again.",
	price = "Prices are up. The streets round {place} are given up.",
	deed = "The streets round {place} are open again.",
}
-- two cards of its own: the fence goes up, and it comes down. And the ones that only make sense while
-- it's there
D.GIVE_CARDS = { up = "fo_g_up", back = "fo_g_back" }
D.GIVE_ONLY = { "fo_g_up", "fo_g_key", "fo_g_upstairs" }

-- ── the News page: under a headline, what you did about that Gate ──
D.NEWS = {
	came = "You went in.", let = "You let this one go.", left = "You walked away from this one.", ran = "You ran. Most people did.", there = "You were in that street.",
	others = "You let it go. {who} went instead.", called = "You called it in.", stood = "You kept people back.",
	one = "One of them was {who}.", late = "You got there on the last day.",
	alive = "{n} alive because of it.", alone = "{n} alive because of it: {who}.", is = "One of them is {who}.",
	shut = "{Gate} is shut. Nobody in the street was hurt.", held = "{Gate} broke, and the street was held until the last one was down.",
}
-- ── the page, and the last line of a life ──
D.EMPTY = {
	kid = "Nothing yet. When a Gate opens near you one day, what you do about it is written here: who got out, who didn't, and what they said years later.",
	grown = "Nothing yet. The first Gate you go into, or let go, is written here: who's alive because of it, who isn't, and what came of it years later.",
}
-- {a}: how many are alive because of this life; {L}: how many died in Gates it let go
D.END = {
	only = "{a} alive because of this life. Most of them never knew the name.",
	none = "{L} died in Gates this life let go. Somebody painted {lt} on a wall.",
	more = "{a} alive because of this life. {L} died in Gates it let go, and it never forgot that either.",
	less = "{L} died in Gates this life let go. {a} alive because of the times it went.",
	both = "{a} alive because of this life. {L} died in the Gates it let go. It could have told you every name.",
}

-- ── the last call, and coming in time ──
D.CALL = {
	nursery = "{W}'s nursery hasn't shut. Nobody has told them to.",
	school = "The bell has just gone at {f}'s school. Nobody has told them to close.",
	work = "{W} is at work, two streets from it, and has put the sign out as usual.",
	home = "{W}'s light is on. You can see it from your window, if you lean.",
	hunter = "{W} has gone to look for a torch.",
}
D.CAME_NEAR = {
	nursery = "{W}'s nursery sent you a card. It's mostly handprints.",
	school = "{W}'s school opened on Monday, as if nothing had happened. There was a maths test. {f} says that's your fault.",
	work = "{W} was late home, and cross about the buses. You didn't say anything. You put the kettle on.",
	home = "{W} had slept through the whole of it, and wanted to know why there was a van outside.",
	hunter = "{W} was at the tape with a torch and half a shield. 'I was just about to,' said {f}. You both knew.",
}

-- near it, and fine: by luck, or because somebody else was there
D.MISSED = {
	"{W} missed the bus that morning. That's the only reason.",
	"A man with a broom got {f} out through a kitchen window. {f} never got his name. {f} still looks for him.",
	"{W} had gone back for an umbrella. It didn't even rain.",
	"A bus driver counted heads, and went back for one more. That one was {f}.",
}
-- it broke in their city, and nobody of yours was near: one of them rings
D.RINGS = {
	"{W} rang before you could. Not a scratch. 'Have you eaten?' said {f}.",
	"You rang home four times. {f} had been on the other phone, ringing you.",
	"{W} is fine, and has filled the bath, all the pans and a boot with water. Just in case.",
	"'I'm fine,' said {f}, before you'd said hello. Then neither of you hung up for a while.",
}
-- you were in the street when it broke, and so were they
D.STREET_SAFE = {
	"{W} was four doors down from where you stood, under a table, with the radio on. 'Was that YOU?' said {f}.",
	"{W} had seen all of it from a window. {f} has told everybody. It gets longer.",
	"You found {w} at the bus stop when it was over. {f} was holding two bags and somebody else's cat.",
}
D.STREET_HURT = "{W} was in that street too. It's a broken arm. 'It's nothing,' says {f}. {f} says it a lot."
D.STREET_SHAKEN = "{W} was in that street too, and is fine. {f} wants the light left on, just for now."

-- ── which card tells the day after ──
-- first: it goes before all the others when it fits. fate: what became of the one you know.
-- dead = 0: only when nobody died; else at least that many. field: out of town
D.NOW = {
	{ id = "fo_now_gone", first = true, fate = "dead" },
	{ id = "fo_now_ward", first = true, fate = "hurt" },
	{ id = "fo_now_gym", first = true, fate = "shaken" },
	{ id = "fo_now_rang", first = true, fate = "rang" },
	{ id = "fo_now_alone", first = true, fate = "alone" },
	{ id = "fo_now_clip", first = true, film = true, dead = 1 },
	{ id = "fo_now_again", first = true, again = true },
	{ id = "fo_now_blankets", first = true, rank = 4, dead = 3, street = true },
	{ id = "fo_now_field", first = true, field = true },
	{ id = "fo_now_table", guild = true, dead = 1 },
	{ id = "fo_now_names", dead = 1 },
	{ id = "fo_now_phones", dead = 1, street = true },
	{ id = "fo_now_row", dead = 1 },
	{ id = "fo_now_nobody", dead = 0, street = true },
	{ id = "fo_now_form", k = "let" },
	{ id = "fo_now_tape", k = "left", street = true },
}

-- ── what an answer does besides what its card says ──
-- calm: how much quieter the city gets. mood: how you answered, for the cards that come later.
-- near, pal: closer to (or further from) the one it's about. over: this deed won't come back again.
-- away: that many years at most in a quieter place, where no Gate here can reach them (Fallout.yours)
D.AFTER = {
	fo_now_names = { { calm = 8, mood = "helped" }, { calm = 3, mood = "paid" }, { mood = "away" } },
	fo_now_phones = { { mood = "helped" }, { calm = 4, mood = "helped" }, { mood = "away" } },
	fo_now_row = { { mood = "sat" }, { mood = "stood" }, { mood = "paid" } },
	fo_now_nobody = { { calm = 6, mood = "helped" }, { mood = "away" }, { mood = "told" } },
	fo_now_blankets = { { calm = 8, mood = "helped" }, { calm = 5, mood = "helped" }, { mood = "away" } },
	fo_now_field = { { calm = 6, mood = "helped" }, { calm = 6, mood = "helped" }, { mood = "away" } },
	fo_now_table = { { mood = "told" }, { mood = "away" }, { calm = 6, mood = "helped" } },
	fo_now_again = { { calm = 8, mood = "helped" }, { calm = 4, mood = "told" }, { mood = "away" } },
	fo_now_clip = { { mood = "told" }, { mood = "away" }, { mood = "away" } },
	fo_now_form = { { mood = "told" }, { mood = "told" }, { mood = "ill" } },
	fo_now_tape = { { mood = "helped" }, { calm = 6, mood = "helped" }, { mood = "away" } },
	fo_now_gone = { { mood = "told" }, { calm = 6, mood = "helped" }, { mood = "away" } },
	fo_now_ward = { { near = 8, mood = "told" }, { near = 10, mood = "helped" }, { near = -2, mood = "hid" } },
	fo_now_gym = { { near = 10, mood = "helped" }, { near = 7, mood = "helped" }, { near = -4, mood = "away" } },
	fo_now_rang = { { near = 3, mood = "told" }, { mood = "hid" }, { near = 5, calm = 10, mood = "helped" } },
	fo_now_alone = { { near = 8, mood = "told" }, { near = 5, calm = 3, mood = "helped" }, { near = -14, mood = "away" } },
	fo_l_wall = { { calm = 5, mood = "helped" }, { calm = 5, mood = "promised" }, { mood = "away" } },
	fo_l_mother = { { mood = "told", over = true }, { mood = "told", over = true }, { mood = "liedtoher" } },
	fo_l_reporter = { { calm = 12, over = true }, { over = true }, { over = true } },
	fo_l_let = { { calm = 14, over = true }, { calm = 6 }, {} },
	fo_l_drill = { { calm = 12, alive = 5 }, { calm = 8, alive = 5 }, {} },
	fo_l_file = { { calm = 10, streak = 0, mood = "first" }, {}, {} },
	fo_l_next = { { over = true }, { calm = 5, over = true }, { over = true } },
	fo_l_kept = { { calm = 6, over = true }, { over = true }, { over = true } },
	fo_l_rang = { { calm = 4, mood = "first" }, {}, {} },
	fo_l_battery = { { near = 8, mood = "told" }, { near = -6 }, { near = -12 } },
	fo_l_shoulder = { {}, {}, { calm = 3, over = true } },
	fo_d_watch = { { calm = 8 }, { calm = 8 }, {} },
	fo_d_eggs = { { calm = 4 }, {}, {} },
	fo_d_cases = { { near = -4, away = 4 }, { near = 9 }, { near = 5 } },
	fo_l_near = { { near = 9 }, { near = 5 } },
	fo_g_up = { { mood = "key" }, { mood = "helped" }, { mood = "away" } },
	fo_g_key = { { over = true }, {}, {} },
	fo_g_back = { { calm = 20 }, { calm = 20 }, { calm = 20 } },
	fo_c_soup = { { alive = 1, over = true }, { over = true }, { over = true } },
	fo_c_crossing = { { alive = 2 }, {}, {} },
	fo_c_near = { { near = 6 }, { near = 10 } },
	fo_o_pal = { { pal = 6 }, { pal = 12 }, { pal = -4 } },
}

-- ── in the walked city: somebody who's alive because of you ──
-- (LifeStreet: they wave, come over, and say it once.) open: over their head, anybody may read it
D.STREET = {
	open = { "It's you! It IS you!", "Wait! Please wait!", "You won't remember me.", "Not you. Well, yes. You!", "I've been looking for you!" },
	say = {
		"'You won't know me,' says {foF}. 'I {foWhat}. I was up on the third floor.' {foF} shakes your hand, and doesn't let go of it till the lights change.",
		"{foF} has a bag of oranges, and gives you all of them. 'I only came out for one,' says {foF}.",
		"'I've practised this,' says {foF}. {foF} gets a bit of paper out, and looks at it, and can't read it just now. 'Well. Thank you. That's what it says.'",
		"'You lost your hat in there,' says {foF}. 'I went back for it.' It isn't your hat. It's a good hat, though. You put it on.",
		"'Do you get tired of people saying thank you?' says {foF}. You say no. 'Thank you,' says {foF}. 'Thank you. Thank you. Thank you.'",
		"{foF} doesn't say anything. {foF} points up at a window with a light on, and then at you, and then at the window. Then {foF} goes in to dinner.",
		"'My sister says I made you up,' says {foF}, and takes a photo of you both. It's mostly thumb. 'There,' says {foF}.",
		"'I moved away after,' says {foF}. 'Then I moved back. It's a nice street. It's even got a bakery.' {foF} says it all as if that was your idea.",
	},
}

-- ── years later ──
-- k: what you did (let, left, ran, there, came, others, called). from, to: years after. dead: at
-- least so many died; none: nobody did. near: about somebody you know. w: how much it wants to come.
-- after: you had said something before (that mood), and then you let this one go. kept: you said it
-- then, and haven't let one go for that many years
local LET = { "let", "left", "ran" }
local ANY = { "let", "left", "ran", "there" }
D.LATER = {
	{ id = "fo_l_wall", k = ANY, from = 1, to = 6, dead = 2, w = 1.4 },
	{ id = "fo_l_mother", k = LET, from = 2, to = 9, dead = 1, licensed = true, w = 1.6 },
	{ id = "fo_l_found", k = LET, from = 3, to = 14, mood = "liedtoher", w = 4 },
	{ id = "fo_l_ill", k = "let", from = 1, to = 8, mood = "ill", licensed = true, w = 4 },
	{ id = "fo_l_reporter", k = LET, from = 3, to = 12, dead = 1, w = 1.2 },
	{ id = "fo_l_bench", k = ANY, from = 2, to = 25, dead = 1, urban = true },
	{ id = "fo_l_let", k = LET, from = 1, to = 6, urban = true, minAge = 20 },
	{ id = "fo_l_drill", k = LET, from = 4, to = 16, dead = 1, w = 1.2 },
	{ id = "fo_l_file", k = LET, from = 1, to = 10, licensed = true, lets = 3, w = 1.4 },
	{ id = "fo_l_near", k = ANY, from = 2, to = 12, near = "hurt", w = 2 },
	{ id = "fo_l_next", k = LET, from = 1, to = 3, dead = 1, after = "promised", w = 6 },
	{ id = "fo_l_kept", k = ANY, from = 6, to = 40, mood = "promised", kept = 5, w = 4 },
	{ id = "fo_l_rang", k = LET, from = 1, to = 3, after = "first", licensed = true, w = 5 },
	{ id = "fo_l_battery", k = LET, from = 1, to = 9, mood = "hid", near = "hurt", w = 5 },
	{ id = "fo_l_shoulder", k = "left", from = 1, to = 12, licensed = true, w = 1.6 },
	{ id = "fo_g_key", k = LET, from = 2, to = 14, given = true, mood = "key", w = 6 },
	{ id = "fo_g_upstairs", k = LET, from = 2, to = 14, given = true, w = 4 },
	{ id = "fo_l_coat", k = LET, from = 2, to = 15, gone = true, w = 3 },
	{ id = "fo_c_noodles", k = "came", from = 2, to = 14, urban = true, kid = false, w = 1.2 },
	{ id = "fo_c_first", k = "came", from = 9, to = 22, kid = true, licensed = true, w = 2.4 },
	{ id = "fo_c_queue", k = "came", from = 1, to = 15, kid = false },
	{ id = "fo_c_bus", k = "came", from = 1, to = 20, urban = true, kid = false },
	{ id = "fo_c_soup", k = "came", from = 3, to = 25, kid = false, minAge = 21 },
	{ id = "fo_c_rent", k = "came", from = 1, to = 20, kid = false, poor = true, w = 3 },
	{ id = "fo_c_crossing", k = "came", from = 2, to = 20, urban = true, rank = 3, w = 1.6 },
	{ id = "fo_c_near", k = "came", from = 1, to = 8, near = true, w = 2 },
	{ id = "fo_c_drawing", k = "came", from = 1, to = 4, kid = true, w = 2 },
	{ id = "fo_c_hook", k = "came", from = 3, to = 18, urban = true, kid = false, minAge = 20, maxAge = 55, licensed = true, w = 1.6 },
	{ id = "fo_c_name", k = "came", from = 5, to = 14, kid = false, minAge = 24, w = 1.6 },
	{ id = "fo_c_count", k = "came", from = 20, to = 60, kid = false, minAge = 48, w = 3 },
	{ id = "fo_c_operator", k = "called", from = 1, to = 15, minAge = 16 },
	{ id = "fo_o_stick", k = "others", from = 1, to = 7, cost = "hurt", licensed = true, w = 1.4 },
	{ id = "fo_o_helmet", k = "others", from = 1, to = 4, cost = "died", licensed = true, w = 2 },
	{ id = "fo_o_captain", k = "others", from = 4, to = 20, whole = true },
	{ id = "fo_o_pal", k = "others", from = 1, to = 6, pal = true, w = 2 },
}
-- (why it came, in its own words: {ago} is when you said it)
D.WHY = { fo_l_kept = "Because you promised her there wouldn't be a next time, {ago}." }

-- ── what it does to everybody's days ──
-- broke: in a year a Gate broke in your own streets. level: while the city is uneasy (1) or in chaos
-- (2). quiet: the night it's over, after chaos. min, max: your age. near: about somebody of yours.
-- At most one every other year, each once in a life (Fallout.days)
D.DAYS = {
	{ id = "fo_d_bag", broke = true, min = 5, max = 10 },
	{ id = "fo_d_desks", broke = true, min = 6, max = 11 },
	{ id = "fo_d_curfew", broke = true, min = 12, max = 17 },
	{ id = "fo_d_exam", broke = true, min = 14, max = 17 },
	{ id = "fo_d_eggs", level = 1, min = 18, max = 80 },
	{ id = "fo_d_watch", level = 1, min = 18, max = 75 },
	{ id = "fo_d_lift", level = 2, min = 18, max = 90 },
	{ id = "fo_d_cases", level = 1, min = 18, max = 70, near = true, w = 1.6 },
	{ id = "fo_d_quiet", quiet = true, min = 8, max = 99, w = 3 },
}
D.SINCE = {
	now = "It's been like this since {gate} broke.",
	quiet = "It's the first quiet month since {gate} broke.",
	many = "Too many Gates have broken here.",
}
-- (who goes away till it's over, and comes home)
D.LEAVES = { mother = true, father = true, grandparent = true, partner = true }
D.HOME = "{W} came home on the evening train, with both suitcases. 'Well?' said {f}. 'Is it over?' It was."

return D
