--[[
	THE FAMILY, in words (BitLeveling, ORIGINAL GAME CONTENT): what Family.luau deals to each of
	them. Nobody is a row of numbers: a habit, a wish, a worry, and one thing you did that they
	remember. Second person, dry, warm. Nothing sugary, no romance.
]]
local D = {}

-- what they always do ("Mum waters the plastic plant"), and what's left of it when they're gone.
-- who: "old" (parents, grandparents), "young" (brothers, sisters, children), nil = anybody
D.HABITS = {
	{ k = "plant", does = "waters the plastic plant", after = "You water the plastic plant. It'd feel rude not to.", who = "old" },
	{ k = "stairs", does = "counts the stairs out loud", after = "You count the stairs out loud now. There are fourteen." },
	{ k = "lights", does = "turns off lights with people still in the room", after = "The lights are on in every room. Nobody turns them off.", who = "old" },
	{ k = "bags", does = "keeps every bag inside another bag", after = "There are two hundred bags in the cupboard. You keep them all.", who = "old" },
	{ k = "radio", does = "argues with the radio", after = "The radio says something wrong, and waits. Nobody argues.", who = "old" },
	{ k = "shoes", does = "turns everybody's shoes to face the door", after = "You turn the shoes round to face the door. All of them." },
	{ k = "weather", does = "rings to tell you your own weather", after = "It rains, and nobody rings to tell you.", who = "old" },
	{ k = "tea", does = "makes tea and loses it", after = "You find a cup of tea behind the washing machine. It's been there since March." },
	{ k = "clock", does = "sets every clock seven minutes fast", after = "You're seven minutes early for everything. You leave the clocks as they are.", who = "old" },
	{ k = "song", does = "hums the first half of one song", after = "You hum the second half, in the kitchen, so it's been done." },
	{ k = "string", does = "saves string that's too short to use", after = "There's a box marked 'String, too short'. You put it back on the shelf.", who = "old" },
	{ k = "birds", does = "knows the names of all the sparrows", after = "The sparrows come at eight. You don't know which is which. You say sorry.", who = "old" },
	{ k = "coins", does = "leaves coins in other people's coats", after = "There's a coin in your coat. You leave it there." },
	{ k = "lists", does = "writes lists and loses them", after = "There's a list in the bread bin. It says 'Bread'." },
	{ k = "hat", does = "tells people on TV to put a hat on", after = "The man on the news has no hat on. You tell him.", who = "old" },
	{ k = "crust", does = "eats the middle out of the bread", after = "The loaf has a middle now. You don't know what to do with it.", who = "young" },
	{ k = "lift", does = "says good morning to the lift", after = "You say good morning to the lift. It's only manners.", who = "young" },
	{ k = "eyes", does = "draws eyes on the fruit", after = "You buy a melon, and find a pen, and draw it some eyes.", who = "young" },
	{ k = "debts", does = "keeps a list of what you owe, in sweets", after = "You owe forty-one sweets. You've still got the list.", who = "young" },
	{ k = "sock", does = "loses one sock of every pair", after = "There's a drawer with thirty socks in it, all left ones.", who = "young" },
	{ k = "ending", does = "reads the last page first, and tells you", after = "You read a book to the end without being told. It's a long way.", who = "young" },
	{ k = "buses", does = "gives every bus a name", after = "The number nine goes past. Its name is Gerald. Nobody else knows that now.", who = "young" },
}

-- a year under one roof with somebody ({n}): one a year, the next one next year, so none comes
-- round again for as long as there are lines (Family.yearWith; Engine/Market.householdYear)
D.UNDER = {
	"{n} has moved the cups. You've both been opening the wrong cupboard since March.",
	"You and {n} had one row this year. It was about a spoon. It lasted nine days.",
	"{n} knows which stair you skip. You know what {n} hums.",
	"There's a shelf at home that's been going up since spring. You and {n} have stopped seeing it.",
	"You and {n} bought a lamp. Nobody likes it. It's staying.",
	"{n} told everybody who came the story about the ladder. It gets higher every time.",
	"The kettle broke. You and {n} talked about the new one for three weeks. It's a kettle.",
	"You and {n} each thought that it was the other one's turn. The plant didn't make it.",
	"{n} has started using your words. You've started finding {n}'s socks in your boots.",
	"Nothing much happened at home this year. You and {n} agreed that it was a good one.",
	"{n} put a note in your coat in January. You found it in June. It said: 'Bread.'",
	"You and {n} painted a wall. It was going to be four walls.",
	"{n} sat up for you six times this year, and said every time that it was the book.",
	"You and {n} own nine blankets. There's always one missing, and it's always on {n}.",
	"{n} counted. You said 'five minutes' four hundred times this year.",
	"{n} keeps your side of the table clear. There's a lot on the other side.",
	"You and {n} learned one card game this year. {n} says you haven't.",
	"The neighbours asked if you and {n} could laugh a bit more quietly.",
}
D.UNDER_COLD = {
	"You and {n} barely speak at home any more.",
	"{n} eats at six. You eat at eight. It's the same table.",
	"You and {n} leave each other notes. They're about the bins.",
	"There was a light under {n}'s door. You stood outside it for a bit, and went to bed.",
}

-- what they remember you for, till you do something (mem on a card, a talk, a visit)
D.MEMORY = {
	mother = { "You were born in a taxi. The driver sends a card.", "You came two weeks early and looked cross about it.", "You bit the doctor. She tells everybody." },
	father = { "You slept on his chest all one winter. He didn't move.", "Your first word was 'no'. He was very proud.", "You held his thumb for the whole of a train ride." },
	grandparent = { "You fell asleep on their coat, and they stood in the cold.", "You ate a whole jar of their plums and blamed the cat.", "You called them by the dog's name for a year." },
	sibling = { "You broke their kite. It was an accident. It was.", "You took the blame for the window.", "You told them the moon was following them. They still check." },
	partner = { "You ate the last dumpling and blamed the draught.", "You carried their boxes up five floors, the wrong five." },
	child = { "You let go of the bike too early, and they didn't fall.", "You did all the voices. They remember all the voices." },
	guardian = { "You turned up with one bag and asked where to put it.", "You ate three bowls and said you weren't hungry." },
	parent = { "You asked if you could call them by their name. You still do.", "You fixed their radio. It only gets one station now." },
}

-- what they'd like for you. ok: may be wished now; met: it has come true. (f: life.fam, L: life.loops)
local function living(life: any): number
	local n = 0
	for _, r in life.relations do
		if r.alive and r.fy then
			n += 1
		end
	end
	return n
end
local function rankOf(life: any): number
	return table.find({ "e", "d", "c", "b", "a", "s" }, string.match(tostring(life.form), "^hunter_(%a)$") or "") or 0
end
D.rankOf = rankOf
local function seen(life: any, r: any): boolean
	for _, at in r.talked or {} do
		if at == life.age or at == life.age - 1 then
			return true
		end
	end
	return false
end
D.seenLately = seen
local RAISED = { mother = 1, father = 1, parent = 1, guardian = 1, grandparent = 1 }
D.RAISED = RAISED
D.WISHES = {
	{ k = "school", text = "You, finishing school", ok = function(life, r) return life.age >= 7 and life.age <= 16 and RAISED[r.kind] end, met = function(life) return life.age >= 18 end, say = "{fy} framed your last school report. The frame cost more than the bag you carried it in." },
	{ k = "quiet", text = "One whole year with no Gate in it", ok = function(life) return life.age >= 20 and life.flags.licensed == true end, met = function(life, _, f) return f.raids == 0 end, say = { "A whole year, and not one Gate. {fy} didn't say anything. {fy} baked.", "Not one Gate all year. {fy} has started sleeping with the window open.", "A year with no Gate in it. {fy} has put the radio back in the kitchen, and it plays music now." } },
	{ k = "letter", text = "A better letter on your licence", ok = function(life) return life.flags.licensed == true and rankOf(life) >= 1 and rankOf(life) <= 4 end, met = function(life, r) return rankOf(life) > (r.fy.wN or 9) end, mark = rankOf, say = "{fy} got a better letter to talk about, and has been talking about it since Monday." },
	{ k = "door", text = "A front door that's yours", ok = function(life) return life.age >= 19 and not life.home and (life.flags.homeTier or 0) <= 0 end, met = function(life) return life.home ~= nil or (life.flags.homeTier or 0) >= 1 end, say = "{fy} came to see your front door. {fy} opened it and shut it eleven times." },
	{ k = "debt", text = "You, owing nobody anything", ok = function(life) return life.loops ~= nil and (life.loops.debt or 0) > 0 end, met = function(life) return life.loops ~= nil and (life.loops.debt or 0) <= 0 end, say = "You owe nobody anything. {fy} slept till ten." },
	{ k = "table", text = "Everybody at one table, once", ok = function(life) return living(life) >= 3 and life.age >= 14 end, met = function(life) return life.loops ~= nil and life.loops.bar.home >= 85 and living(life) >= 3 end, say = "One table, everybody at it, nobody shouting. {fy} went out to the hall for a minute, about the coats." },
	{ k = "chair", text = "You, in a job with a chair", ok = function(life, r) return life.age >= 18 and life.career == nil and RAISED[r.kind] end, met = function(life) return life.career ~= nil end, say = "You've got a job. {fy} has told the greengrocer, twice, slowly." },
	{ k = "visit", text = "You at the door, for no reason", ok = function(life, r) return life.age >= 19 and RAISED[r.kind] end, met = function(life, r) return seen(life, r) and life.age > (r.fy.wAt or 0) end, say = "You came round for no reason. {fy} kept asking what the reason was, and was very happy." },
	{ k = "sea", text = "To see the sea, once", ok = function(life, r) return life.age >= 16 and (r.age or 0) >= 52 end },
	{ k = "told", text = "To be told how it really goes in there", ok = function(life) return life.age >= 13 and life.flags.licensed == true end },
	{ k = "beat", text = "To beat you at something, anything", ok = function(_, r) return r.kind == "sibling" and (r.age or 0) >= 8 end },
	{ k = "team", text = "A place in your party", ok = function(life, r) return r.kind == "sibling" and (r.rank or 0) > 0 and life.age >= 16 and rankOf(life) >= 1 end, met = function(life, r)
		for _, m in (life.party and life.party.members) or {} do
			if m.rel == r.id then
				return true
			end
		end
		return false
	end, say = "{fy} is in your party, and has ironed the name badge." },
	{ k = "bed", text = "You, home before bedtime", ok = function(life, r) return r.kind == "child" and (r.age or 0) >= 3 and (r.age or 0) <= 13 end, met = function(life, r) return seen(life, r) and life.age > (r.fy.wAt or 0) end, say = "You were home before bedtime. {fy} had saved up nine questions, and asked all of them." },
	{ k = "seen", text = "To be asked, and not told", ok = function(_, r) return r.kind == "child" and (r.age or 0) >= 13 and (r.age or 0) <= 24 end, met = function(life, r) return (r.bond or 0) >= 72 and life.age > (r.fy.wAt or 0) + 1 end, say = "You asked {fy} instead of telling. {fy} looked round to see who you were talking to." },
}
D.WISH = {}
for _, w in D.WISHES do
	D.WISH[w.k] = w
end

-- their voice, when you're nearly done (once a Gate; Carry turn)
D.VOICE = {
	mother = { "'Up. I didn't carry you up five floors for this.'", "'Shoes on. We're leaving.'" },
	father = { "'Come on. One more step. That's what we said.'", "'Get up. I'm not telling your mother.'" },
	grandparent = { "'I've been up since five. What's your excuse?'", "'On your feet. The soup's on.'" },
	sibling = { "'If you die in there I'm having your room.'", "'You owe me forty sweets. Get UP.'" },
	partner = { "'You said seven o'clock.'", "'Both hands. Show me both hands.'" },
	child = { "'You said you'd do the voices.'", "'Are you coming home now?'" },
	guardian = { "'I kept you a plate. I don't keep plates for nobody.'" },
	parent = { "'Up. I've only got the one of you.'" },
}

-- what they leave you: a small thing that counts for good. gate/life: where, n: how much
D.KEEPS = {
	flask = { name = "The Dented Flask", gate = "mana", n = 0.04, does = "Mana comes back 4% faster", story = "It has been at the tape of every Gate you went into. It still smells of tea." },
	watch = { name = "The Slow Watch", gate = "heal", n = 0.04, does = "Healing does 4% more", story = "It loses a minute a day. They always said there was no rush." },
	tin = { name = "The Biscuit Tin", life = "price", n = 0.03, does = "Everything costs you 3% less", story = "No biscuits. Receipts, forty years of them, and a list of who gives a fair price." },
	apron = { name = "The Apron", gate = "hp", n = 0.04, does = "You go in fed: 4% more Health", story = "One burn, two pockets, a recipe in biro on the inside. You wear it under the coat." },
	whistle = { name = "The Whistle", gate = "guardPts", n = 0.04, does = "Blows hurt you 4% less", story = "For calling you in for supper. You could hear it from the river." },
	notebook = { name = "The Squared Notebook", life = "training", n = 0.05, does = "You learn 5% more from training", story = "Every mistake they ever made, with the date, and what they did instead." },
	key = { name = "The Key To Nothing", gate = "fortune", n = 0.04, does = "You find 4% more in Gates", story = "Nobody knows what it opens. They tried it on everything, all their life." },
	thimble = { name = "The Thimble", gate = "crit", n = 0.03, does = "3% more of your blows land where it hurts", story = "'It's not about pushing hard,' they said. 'It's about where.'" },
	gloves = { name = "The Work Glove", gate = "dmg", n = 0.03, does = "You hit 3% harder in Gates", story = "The left one. Nobody ever found the other. It fits you now. It never used to." },
	-- (only ever from a life before this one: Family.inherit, life.fam.left)
	licence = { name = "The Old Licence", life = "training", n = 0.04, does = "You learn 4% more from training", story = "The corner's been chewed. Somebody was very small, and very interested." },
	song = { name = "The Music Box", gate = "skill", n = 0.03, does = "Your moves hit 3% harder", story = "It plays half of one song. You know the rest, and where to breathe." },
}
D.KEEP_ORDER = { "flask", "watch", "tin", "apron", "whistle", "notebook", "key", "thimble", "gloves", "song" }
D.KEEP_MOST = 4 -- (this many count at once: the newest)

-- growing old, before anything happens: what you can see, and what they say about it
D.SIGNS = {
	stairs = { see = "Stops at the top of the stairs", says = "It's the stairs. They've got steeper." },
	names = { see = "Calls you by three names before yours", says = "I know who you are. I'm warming up." },
	hands = { see = "Fills the cup only half full", says = "I like it half full." },
	coat = { see = "Wears a coat two sizes too big. It used to fit", says = "Coats grow." },
	cough = { see = "Has a cough that came in autumn and stayed", says = "It's a tickle. It's the dust from your boots." },
}
D.SIGN_ORDER = { "stairs", "names", "hands", "coat", "cough" }

return D
