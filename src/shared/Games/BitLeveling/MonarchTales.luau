--[[
	WHAT HAPPENS ONLY TO THIS MONARCH (BitLeveling, ORIGINAL GAME CONTENT). Every crown has a story that no
	other crown is ever dealt: Hunter/Crowns' ids, by the flag crown_<id> (server/HunterLive/AfterCrown).

		first   a card you play (Engine/Scenes: a talk, your hands, a clock, who you get to first). One of
		        its ends is the good one (`good = n`), and it opens a second way out of the next card
		door    a year later: a Gate of their own (walked: `gate`, run by server/HunterLive/ClassTrial like a
		        trial), or, for who found the good end, a way without a fight; or not now, and it comes back
		relic   what the Gate gives. Nobody else can have it (WorldStory.RELICS). The quiet way gives a
		        little past the limit of one stat instead

	The Gravecaller has one more: the Last Watch, a knight who may ask to come along. It is then one of the
	monsters they keep (Hunter/Graves; server/HunterLive/Risen gives it, MonarchTales.JOINS).

		MonarchTales.rows[crown]   .events (Events/Monarch_Own)   .gates (Spec, ClassTrial)   .relics
	Flags: mo_<crown> (met), mo_<crown>_good, mo_<crown>_won, mo_<crown>_quiet.
]]

local M: any = { rows = {}, order = {}, events = {}, gates = {}, relics = {} }
-- a monster that comes to stay: the flag its card sets, and what it is
M.JOINS = { { flag = "mo_grave_joined", id = "last_watch", kind = "grave_knight", name = "The Last Watch", rank = 5, elite = true } }

local OPENED = { minAge = 16, notFlags = { "world_rewritten" } }

-- a Gate's halls
local function chain(name: string, say: string, kind: string?): any
	return { name = name, goal = "chain", count = 14, gap = 6, alive = 6, hp = 1.4, dmg = 2.2, kind = kind, say = say, tip = "Hurt three before you finish one. Then the next is never far." }
end
local function seals(name: string, say: string, kind: string?): any
	return { name = name, goal = "seals", count = 10, radius = 9, alive = 6, hp = 1.4, dmg = 2.2, kind = kind, say = say, tip = "Fight at the ring's edge. Let them fall inside it." }
end
local function marks(name: string, say: string, kind: string?): any
	return { name = name, goal = "marks", count = 9, gap = 10, alive = 6, hp = 1.4, dmg = 2.2, kind = kind, say = say, tip = "Keep your wide moves in your pocket. Only the marked one counts." }
end
local function lamps(name: string, say: string): any
	return { name = name, goal = "lamps", count = 5, sweeps = 3, alive = 4, hp = 1.3, dmg = 2.2, say = say, tip = "A dash goes through the light unseen." }
end
local function guard(name: string, thing: string, what: string, say: string): any
	return { name = name, goal = "guard", thing = thing, what = what, time = 42, alive = 5, bite = 3.2, dmg = 2.3, say = say, tip = "Hit each one once, and it comes for you instead." }
end
local function hold(name: string, say: string): any
	return { name = name, goal = "hold", time = 42, radius = 12, alive = 5, dmg = 2.3, say = say, tip = "Dodge along the ring, not out of it." }
end
local function duel(name: string, kind: string, rule: string, say: string, tip: string): any
	return { name = name, goal = "duel", foes = { 1, 1 }, hp = 4.4, dmg = 2.7, kind = kind, rule = rule, say = say, tip = tip }
end
local function tend(name: string, say: string): any
	return { name = name, goal = "tend", count = 3, time = 38, drain = 2.2, bite = 6, alive = 3, dmg = 2.2, say = say, tip = "Stand between the beds, so that one heal reaches them all." }
end

-- played with the hands: 1 good, 2 fair, 3 poor
local function hands(how: string, stat: string, skin: string, line: string, button: string?, shape: string?): any
	return { kind = "hands", how = how, stat = stat, level = 2, seconds = if how == "trace" then 14 else 9, skin = skin, line = line, button = button, shape = shape, ends = { good = 1, fair = 2, poor = 3 } }
end
local function person(name: string, title: string, age: number, look: any): any
	for k, v in { beard = "none", headwear = "none", extra = "none", marks = "none", hairTint = "none" } do
		look[k] = look[k] or v
	end
	return { name = name, title = title, age = age, look = look }
end

local function flagged(result: any, ...: string): any
	local r = table.clone(result)
	r.setFlags = table.clone(r.setFlags or {})
	for _, f in { ... } do
		table.insert(r.setFlags, f)
	end
	return r
end
local function when(crown: string, more: any?): any
	local w: any = table.clone(OPENED)
	w.flags = { "up_monarch", "crown_" .. crown }
	w.notFlags = table.clone(OPENED.notFlags)
	for _, f in (more and more.notFlags) or {} do
		table.insert(w.notFlags, f)
	end
	for _, f in (more and more.flags) or {} do
		table.insert(w.flags, f)
	end
	return w
end

local function tale(crown: string, d: any)
	M.rows[crown] = d
	table.insert(M.order, crown)
	local id = "mo_" .. crown
	local first, door, gate = d.first, d.door, d.gate
	local choices = {}
	for i, c in first.choices do
		local r = flagged({ charisma = c[3] and c[3].charisma, sanity = c[3] and c[3].sanity, intelligence = c[3] and c[3].intelligence, log = c[2] }, id)
		local good = i == first.good
		if good then
			r = flagged(r, id .. "_good")
		end
		r.schedule = { event = id .. "_2", inYears = 1 }
		-- (who you get to second, and who you don't get to: Engine/Scenes, `first`)
		local second = if c.second then { log = c.second, sanity = 1, setFlags = if good then { id .. "_good" } else nil } else nil
		table.insert(choices, { label = c[1], result = r, second = second, missed = if c.missed then { log = c.missed } else nil })
	end
	table.insert(M.events, {
		id = id .. "_1", title = first.title, text = first.text, art = first.art, weight = 9, once = true, takesSlot = true, special = "crown",
		tags = { "story" }, when = when(crown, { notFlags = { id } }), play = first.play, choices = choices,
	})
	local again = { event = id .. "_2", inYears = 1 }
	table.insert(M.events, {
		id = id .. "_2", title = door.title, text = door.text, art = door.art, weight = 0, takesSlot = true, special = "crown",
		tags = { "gate" }, when = when(crown, { flags = { id }, notFlags = { id .. "_won", id .. "_quiet" } }),
		choices = {
			{
				label = door.go, hint = "A Gate only you can enter. The prize: " .. d.relic.name .. ".",
				go = true, story = id, halls = {}, stageName = gate.boss, battle = "trial_boss_3",
				clash = { stat = "strength", foe = gate.boss, enemy = "gate_s", coins = 5, base = 62, coinPower = 14, fight = true, fixed = true, boss = true },
				win = { charisma = { 3, 6 }, addTrait = "relic_" .. id, setFlags = { id .. "_won" }, log = door.win },
				lose = { schedule = again, log = door.lose },
				fled = { schedule = again, log = "You came back out. It can wait a year. It has waited longer." },
			},
			{ label = door.quiet, hint = "Because of what you did last year.", requires = { flags = { id .. "_good" } }, result = { limitBreak = { [d.stat] = 4 }, [d.stat] = 4, sanity = 4, setFlags = { id .. "_quiet" }, log = door.calm } },
			{ label = "Not this year", hint = "It comes back in a year.", result = { schedule = again, log = door.later } },
		},
	})
	local def = {
		safe = true, theme = gate.theme, title = door.title, bossName = gate.boss, bossTitle = gate.title, bossKind = gate.kind, bossScale = gate.scale or 2.2,
		trial = { tier = 3, hp = 1.15, dmg = 1.75, lead = 5.2, name = "Yours alone", line = gate.line },
		stages = { gate.halls[1], gate.halls[2], { name = gate.last } },
		keeper = gate.keeper,
		beats = {
			enter = { { who = gate.who, line = gate.enter } },
			boss = { { who = "{boss}", line = gate.wakes, tone = "boss" } },
			won = { { who = gate.who, line = gate.won } },
			lost = { { who = gate.who, line = gate.lost or "You're out, and you're whole. It's still there." } },
			fled = { { who = gate.who, line = gate.fled or "Out. It isn't going anywhere." } },
		},
	}
	def.rooms = def.stages
	M.gates[id] = def
	M.relics[id] = d.relic
end

-- ══ THE GRAVECALLER ══════════════════════════════════════════════════════════
local WATCH = { name = "The Last Watch", eyes = { 120, 255, 200 } }
tale("grave", {
	stat = "willpower",
	relic = { name = "The Hill Lantern", desc = "A small green lantern from under the old hill. Whatever walks behind you can always see it.", effect = { stats = { willpower = 9, intelligence = 6, charisma = 4 }, fight = { base = 1 } } },
	first = {
		title = "Something Knocks Back", art = "night", good = 1,
		text = "The keeper of the old hill rings you at midnight. \"It's knocking again. From underneath. Three slow ones, then a wait. I've told it we're closed.\" You put your hand on the grass. It knocks. It's waiting for somebody to answer properly.",
		play = hands("beat", "willpower", "drum", "Answer it in its own time. Slowly.", "Knock"),
		choices = {
			{ "You answered every knock", "You knocked, and it knocked, for an hour. Then, very carefully, it knocked out your name. Nobody had told it your name.", { sanity = 3 } },
			{ "You lost count twice", "It was patient with you. It started again from the beginning, twice, like a good teacher.", { sanity = 1 } },
			{ "You knocked too hard", "Everything under the hill went quiet at once. The keeper looked at you. \"You've woken all of them,\" she said." },
		},
	},
	door = {
		title = "The Hill Opens", art = "night", go = "Go down with your lantern",
		text = "The old hill has a door in it this morning. Cold air comes out, and green light. Down there something is calling up everything that ever fell, and it never asks. You always ask. That's the difference between you, and the hill wants it settled.",
		win = "It was quiet under the hill. You told them all that they could go back to sleep, and they thanked you, one by one. It took till noon.",
		lose = "Something carried you back up to the grass and folded your hands. It was very polite about it.",
		quiet = "Knock, and ask it to stop", calm = "You knocked three slow ones and a wait. It thought for a long time. Then the door wasn't there, and the grass over it was warm.",
		later = "You asked the keeper to put a rope across the door. She put a sign on it too: BACK SOON.",
	},
	gate = {
		theme = "crypt", boss = "The Bell Warden", title = "It calls them up and never asks", kind = "barrow_wight", scale = 2.3, who = "The Hill Keeper", last = "The Room Under the Hill",
		line = "Whatever falls in here can be raised. By both of you.", enter = "Mind the third step, {you}. And be nice to them. Most of them didn't want to get up.",
		halls = { chain("The Long Stair", "Fourteen on the stairs, six seconds apart.", "grave_knight"), guard("The Lantern Room", "door", "The lantern", "If the light goes out, nobody down here finds their way back. Keep them off it.") },
		keeper = { { rule = "string", say = "It rings between blows. Don't let it finish.", tip = "First: only the end of a string counts." }, { rule = "hand", hand = "grave_knight", handName = "The Ringer", say = "The Ringer keeps it standing. Put that one down.", tip = "Second: drop the Ringer, then you have twelve seconds." } },
		wakes = "*a bell rings, and everything you ever raised turns its head*", won = "Listen. Nothing. Oh, that's lovely. That's the first night's sleep I'll have had in nine years.",
	},
})
-- (and theirs alone: who may come along)
table.insert(M.events, {
	id = "mo_grave_watch", title = "The Last Watch", art = "hall", weight = 10, once = true, takesSlot = true, special = "crown", tags = { "story" },
	text = "There's a knight on the chapel steps in the rain. Old armor, a green light behind the visor. It has guarded this door for three hundred years, because nobody came to say that the war was over. It stands up when it sees you. It takes a while.",
	when = when("grave", { notFlags = { "mo_grave_met" } }),
	play = {
		kind = "talk", who = WATCH, start = "a",
		nodes = {
			a = { say = "Halt. Who comes? ...You carry a lantern like hers. Are you my relief?", mood = "stern", replies = {
				{ "\"I am. You can stand down.\"", to = "tired", warm = 2 },
				{ "\"No. But the war is over.\"", to = "over", warm = 1 },
				{ "\"I came to put you to work.\"", to = "work" },
			} },
			tired = { say = "Then my watch is done. I had thought I would feel lighter. What does one do, afterwards?", mood = "sad", replies = {
				{ "\"You rest. You've earned it.\"", ends = 1 },
				{ "\"You could come with me.\"", ends = 2 },
			} },
			over = { say = "Over. Did we win? No. Don't say. I kept the door. That was my part of it, and I kept it.", mood = "sad", replies = {
				{ "\"You kept it. Rest now.\"", ends = 1 },
				{ "\"I know of other doors.\"", ends = 2 },
			} },
			work = { say = "Everyone who ever gave me an order said please. Even the ones who were losing.", mood = "stern", replies = {
				{ "\"Please. I could use you.\"", ends = 2, warm = 1 },
				{ "\"Get up. That's an order.\"", ends = 3 },
			} },
		},
	},
	choices = {
		{ label = "It lay down to rest", result = { limitBreak = { vitality = 3 }, vitality = 3, sanity = 5, setFlags = { "mo_grave_met", "mo_grave_rest" }, log = "It sat down on the step, and took its helmet off for the first time in three hundred years. There were only leaves in it. You swept the step, and you locked the door for it." } },
		{ label = "It walks with you now", result = { charisma = 2, setFlags = { "mo_grave_met", "mo_grave_joined" }, log = "It walked behind you through the rain, exactly four steps back. The Last Watch is one of your monsters now, and it's yours for good." } },
		{ label = "It went on guarding", result = { sanity = -3, charisma = -1, setFlags = { "mo_grave_met" }, log = "It looked at you for a while. Then it turned its back, and went on guarding the door. From you, this time." } },
	},
})
table.insert(M.events, {
	id = "mo_grave_school", title = "Bring Something From Work", art = "school", weight = 8, once = true, takesSlot = true, special = "crown", tags = { "story" },
	text = "Class 3B has invited you for Bring Something From Work Day. A dentist brought a big toothbrush. You brought one of yours, on a lead, to be polite. Thirty children look at it. It looks at thirty children. Then it sees the class hamster.",
	when = when("grave", { notFlags = { "mo_grave_class" } }),
	play = { kind = "clock", seconds = 10, late = 4, line = "It has started to walk towards the hamster." },
	choices = {
		{ label = "Tell it to sit", result = { charisma = 3, sanity = 2, setFlags = { "mo_grave_class" }, log = "It sat. On a very small chair. Thirty children sat down too, all at once, and the teacher asked if you were free on Thursdays." } },
		{ label = "Let it say hello", result = { charisma = 4, luck = 1, setFlags = { "mo_grave_class", "mo_grave_hamster" }, log = "It held out one enormous finger, and the hamster walked up it and went to sleep in its collar. Nobody in 3B has been afraid of the dark since." } },
		{ label = "Send it back into the floor", result = { charisma = 1, intelligence = 1, setFlags = { "mo_grave_class" }, log = "It sank through the floor of 3B with a little wave. There was a silence. \"AGAIN!\" said 3B." } },
		{ label = "You were too slow", result = { charisma = 2, sanity = -1, setFlags = { "mo_grave_class" }, log = "It picked up the hamster's whole cage and put it on its head, like a hat. They voted you better than the dentist, thirty to nothing." } },
	},
})

-- ══ THE FIGHTER'S THREE ══════════════════════════════════════════════════════
tale("edges", {
	stat = "strength",
	relic = { name = "The Blunt Sword", desc = "A sword that has never cut anything. Every other blade is a little afraid of it.", effect = { stats = { strength = 10, agility = 6 }, fight = { base = 1 } } },
	first = {
		title = "The Sword That Won't Leave", art = "market", good = 2,
		text = "Every blade in the city hums when you walk past. One doesn't. It's a plain old sword in a junk shop, blunt as a spoon, and it has been following you home. This morning it was leaning against your door. The shopkeeper says you can have it. She sounds relieved.",
		play = { kind = "clock", seconds = 12, late = 3, line = "It has started to fall over, slowly, toward your foot." },
		choices = {
			{ "Sharpen it", "You put an edge on it that could split a hair. It was blunt again by breakfast. It had opinions.", { intelligence = 1 } },
			{ "Catch it, and leave it blunt", "You caught it by the blade, and it couldn't hurt you. You'd never been able to do that with a sword before. It hummed, just once, quite low.", { sanity = 3 } },
			{ "It landed on your foot", "It landed on your foot. It didn't cut you. It's very heavy, though." },
		},
	},
	door = {
		title = "The Armory at the End", art = "gate_street", go = "Go in and take command",
		text = "All the swords in the city point the same way this morning: north, at a Gate nobody else can see. Behind it is every blade that was ever thrown away, and they've chosen somebody to lead them. They didn't choose you. Yet.",
		win = "They laid themselves down in front of you, row after row, and the sound went on for an hour. Only the blunt one stayed standing. It came home with you.",
		lose = "They let you go at the door. Not one of them had used its edge.",
		quiet = "Send the blunt sword in to talk", calm = "It went in alone, dragging its tip. An hour later they all came out behind it, and went home to their kitchens.",
		later = "You turned the kitchen knives round to face the wall, and went to work.",
	},
	gate = {
		theme = "fort", boss = "The Thrown Blade", title = "Nobody ever picked it up again", kind = "dragonkin_knight", scale = 2, who = "The Junk Dealer", last = "The Last Rack",
		line = "Everything in here was a weapon once. It remembers how.", enter = "They were all somebody's favorite, {you}. Keep that in mind when they come at you.",
		halls = { duel("The First Rack", "dragonkin_knight", "answer", "It only opens after it swings. Slip the blow, then answer.", "Wait for its swing. Dodge or parry, then strike."), chain("The Long Rack", "Fourteen, six seconds apart. Don't put your arm down.") },
		keeper = { { rule = "string", say = "It counts your blows. Finish what you start.", tip = "First: only the end of a string counts." }, { rule = "answer", say = "Now it's angry. It swings first.", tip = "Second: slip its blow, then strike." } },
		wakes = "*it pulls itself out of the wall, hilt first*", won = "Well. They've never done that for anybody. Do you want a bag for that one?",
	},
})
tale("anvil", {
	stat = "vitality",
	relic = { name = "The Warm Rivet", desc = "One rivet from a bridge that didn't fall. It's always as warm as a hand.", effect = { stats = { vitality = 12, strength = 6 }, toughness = 0.96 } },
	first = {
		title = "Hold Still", art = "street", good = 1,
		text = "The crane on Harbor Street has lost a bolt, and it's leaning. There's a school bus under it. They ring for a crew. The crew ring for you. You walk up, and you put your shoulder under forty tons. \"Ten minutes!\" somebody shouts. \"Can you do ten minutes?\"",
		play = hands("hold", "vitality", "door", "Push when it leans. Breathe when it doesn't.", "Hold"),
		choices = {
			{ "You didn't move an inch", "They got the bus out. Then they got the bolt in. Then somebody noticed you were still holding it, and that you'd fallen asleep.", { charisma = 2, sanity = 2 } },
			{ "You only sank a little", "You went into the road up to your knees. The bus got out. The children waved at the top half of you.", { charisma = 1 } },
			{ "You had to let it down", "You set it down as slowly as you could, on nobody. There's a dent in Harbor Street with your name on it now." },
		},
	},
	door = {
		title = "The Forge That Never Cooled", art = "gate_cave", go = "Go in and take the hammer",
		text = "Your arm has started to ring at night, all by itself, like an anvil somebody is hitting. You follow the sound down through the old foundry to a Gate the color of a stove. Somebody in there is making another one of you. It isn't going well.",
		win = "It was only ever going to be a copy, and copies crack. You closed the forge door behind you. It was still warm in your pocket: one small rivet.",
		lose = "It threw you out like a bad casting. You landed standing up, at least.",
		quiet = "Show it how to hold still", calm = "You stood next to it, and you didn't move for a day and a night. It watched. Then it put down the hammer. That was all that it had wanted to know.",
		later = "You put a pillow over your arm and got some sleep.",
	},
	gate = {
		theme = "forge", boss = "The Second Casting", title = "It was meant to be you", kind = "colossus", scale = 2.3, who = "The Foundry Master", last = "The Anvil Floor",
		line = "It hits as hard as you do. It was made to.", enter = "We shut this floor in my grandfather's day. Nobody told the fire, {you}.",
		halls = { hold("The Hammer Line", "Stand on the anvil until the hammers stop."), duel("The Bad Castings", "crystal_golem", "heavy", "They're all slag on the outside. Knock hard.", "Only heavy blows get through.") },
		keeper = { { rule = "block", say = "It wants to know if you hold. Show it.", tip = "First: take its blow on your guard, then strike." }, { rule = "heavy", say = "It has cooled, and set. Break it.", tip = "Second: only heavy blows get through." } },
		wakes = "*it has your shoulders, and it hasn't got a face yet*", won = "You're the original, then. I did wonder. I'd have felt silly asking.",
	},
})
tale("wilds", {
	stat = "strength",
	relic = { name = "The First Collar", desc = "It was never locked. Whoever wore it could have left at any time.", effect = { stats = { strength = 7, agility = 6, charisma = 5 }, fight = { base = 1 } } },
	first = {
		title = "The Zoo Is Too Quiet", art = "park", good = 2,
		text = "The zoo rings at six. Every animal is sitting at the front of its cage, looking at the same wall, and not one of them will eat. Behind that wall is the street. You live on that street. The old lion has been crying since you moved in.",
		play = { kind = "first", most = 2, line = "They all want you. There's time for two.", at = {
			{ mark = "act.paw", line = "The wolves. They've started to howl your name, or something very like it." },
			{ mark = "act.star", line = "The old lion. Twenty-two years old, and he can't stand up today." },
			{ mark = "act.house", line = "The small ones. They're shaking, all ninety of them, in one corner." },
		} },
		choices = {
			{ "The wolves", "You howled back. You didn't know that you could do that. They let you into the middle of the pile, and for a minute nothing in the world was your job.", { sanity = 2 }, second = "They'd howled themselves hoarse. You sat with your back against the bars, and they slept.", missed = "The wolves howled till dark. In the end they sounded less like wolves and more like a question." },
			{ "The old lion", "He put his whole head in your lap. It weighed as much as a bicycle. \"He's been waiting for somebody to hand it over to,\" said the keeper. He was up and eating by noon.", { sanity = 4 }, second = "He opened one eye, and looked at you as if you were late. Then he let you scratch the place he couldn't reach.", missed = "The old lion went on looking at the wall. He's stubborn. He knows you know." },
			{ "The small ones", "You lay down on the floor of the cage, and all ninety of them sat on you. It was like wearing a coat with a lot of hearts.", { charisma = 2 }, second = "By the time you got there they'd fallen asleep in a heap, with one left awake to guard. It saluted you, more or less.", missed = "Somebody put a blanket over the small ones. They got through the night." },
		},
	},
	door = {
		title = "The Roar Under the Park", art = "park", go = "Roar back",
		text = "Every dog in the city has gone to the park, and they're sitting in a ring round a Gate the color of fur. Something in there is the oldest beast there is. It has heard that there's somebody new who wears the pelt. It would like a look at you.",
		win = "It rolled over, and showed you its throat. Then it got up and walked you to the door, like a host. The dogs went home. You've never had so much dog hair on you.",
		lose = "It held you down with one paw, and sniffed you, and let you go. Next time, it seemed to say. Eat something first.",
		quiet = "Ask the old lion to come along", calm = "He walked in beside you, slowly, with his bad hip. The two of them looked at each other for a very long time. Then they both lay down, and you sat between them until it was dark.",
		later = "You whistled, and the dogs went home. They kept looking back.",
	},
	gate = {
		theme = "grove", boss = "Old Hunger", title = "The first beast that ever got up", kind = "minotaur_champion", scale = 2.5, who = "The Zoo Keeper", last = "The Clearing",
		line = "Nothing in here hides. It all comes straight at you.", enter = "I've got sandwiches, {you}. I don't know why I brought sandwiches. Go on. I'll hold the dogs.",
		halls = { chain("The Pack", "Fourteen, and they hunt together. Be faster.", "moon_wolf"), hold("The Watering Place", "They all want this spot. It's yours until the moon's up.") },
		keeper = { { rule = "none", say = "No tricks. It only wants to see how strong you are.", tip = "First: nothing guards it. Hit it, and don't be there when it hits back." }, { rule = "string", say = "It has stopped playing.", tip = "Second: only the end of a string counts." } },
		wakes = "*the whole clearing breathes in, and it turns out that the clearing was its back*", won = "It's following you. It's following you to the DOOR. Oh, it only wants a scratch. Oh, that's all right, then.",
	},
})

-- ══ THE MAGE'S THREE ═════════════════════════════════════════════════════════
local PAGE = { name = "The Page", eyes = { 168, 184, 255 } }
tale("codex", {
	stat = "intelligence",
	relic = { name = "The Torn Corner", desc = "A corner off the last page. There's one word on it, and it's never the same word twice.", effect = { stats = { intelligence = 12, willpower = 6 }, fight = { base = 1 } } },
	first = {
		title = "A Book That Reads You", art = "library", good = 1,
		text = "The book that writes itself has written something new, and it's about you. It's everything you've done today, and then it's everything you're about to do. The last line says: \"Then the reader asked the page a question.\" The ink is still wet. It's waiting.",
		play = { kind = "talk", who = PAGE, start = "a", nodes = {
			a = { say = "You took your time. I wrote that line at breakfast. Well? Ask. Everybody asks the same thing.", mood = "smirk", replies = {
				{ "\"How are you? Really?\"", to = "b", warm = 3 },
				{ "\"How does my story end?\"", to = "c" },
				{ "\"Who writes you?\"", to = "b", warm = 1 },
			} },
			b = { say = "I... That isn't what I wrote down. Nobody asks the book. I'm tired, if you must know. I've got one page left, and I'm scared of it.", mood = "surprised", replies = {
				{ "\"Then we'll write it together.\"", ends = 1 },
				{ "\"Leave it empty, then.\"", ends = 2 },
			} },
			c = { say = "With a full stop. They all do. That's the joke. It's my only joke. Do you want to read it or not?", mood = "smirk", replies = {
				{ "(Turn to the last page.)", ends = 3 },
				{ "\"No. Leave it empty.\"", ends = 2 },
			} },
		} },
		choices = {
			{ "You wrote a line together", "You held the pen and it held its breath. It was a short line. It was about the weather. It was the best thing in the book.", { sanity = 4 } },
			{ "You left the page empty", "It didn't write anything for a week. Then it wrote: \"Thank you.\" Then it crossed it out.", { sanity = 2 } },
			{ "You read the last page", "It said: \"Then the reader read the last page.\" The book thinks it's very funny.", { intelligence = 2 } },
		},
	},
	door = {
		title = "The Last Page", art = "library", go = "Step into the page",
		text = "You open the book, and the last page is a Gate. It's small and square, and it smells of ink. Every story that was ever left unfinished has collected behind it, and something has been marking them with a red pen. It has got as far as yours.",
		win = "It crossed out its own name last. You came up out of the page with ink to your elbows, and a corner of the paper in your hand.",
		lose = "It wrote \"See me\" across your forehead, and it put you back on your chair.",
		quiet = "Write the ending yourself", calm = "You wrote: \"And then they all went home.\" You could hear them going. It took most of the night. The last one shut the door very quietly.",
		later = "You put a bookmark in it. It sighed.",
	},
	gate = {
		theme = "ruin", boss = "The Corrector", title = "It has never liked an ending", kind = "glass_sovereign", scale = 2.2, who = "The Book", last = "The Bottom of the Page",
		line = "Everything in here is unfinished. That makes it cross.", enter = "Chapter the last. You went in. I'd have put it better, but I'm nervous.",
		halls = { seals("The Margins", "Keep them inside the lines. The lit ones."), marks("The Red Ink", "It has underlined the ones that matter. Only those.") },
		keeper = { { rule = "cast", say = "It corrects small mistakes. Make a big one.", tip = "First: a whole move, then three seconds." }, { rule = "seal", say = "It can't rub out what's inside the ring.", tip = "Second: only inside the lit ring." } },
		wakes = "*it looks up from its work, and underlines you*", won = "And then. And THEN. Oh, I've got goosebumps. Do books get goosebumps? I'm writing that down.",
	},
})
tale("storm", {
	stat = "willpower",
	relic = { name = "The Eye in the Jar", desc = "A very small, very calm patch of weather. Don't open it indoors.", effect = { stats = { willpower = 9, intelligence = 6, agility = 4 }, fight = { base = 1 } } },
	first = {
		title = "Small Weather", art = "rooftop", good = 1,
		text = "There's a storm on your roof. It's about as big as a dog. It got lost off the edge of a typhoon, and it has followed you home, and now it's hiding behind the water tank, raining on itself. Every time that a door bangs, it does a tiny thunder.",
		play = hands("beat", "willpower", "child", "Hum to it. Slow. Let it find the beat.", "Hum"),
		choices = {
			{ "It curled up and purred", "It came out from behind the tank and sat on your feet. Your socks were soaked. It stayed the whole winter, and it only ever rained on the plants.", { sanity = 4 } },
			{ "It came halfway out", "It got as far as your shadow, and rained on that. It was a start.", { sanity = 2 } },
			{ "It struck the aerial", "No one on your street had any television for a week. It was very sorry. You could tell from the drizzle." },
		},
	},
	door = {
		title = "The Mother of Storms", art = "night", go = "Walk into the wind",
		text = "The sky over the harbor has been turning for three days, and it isn't moving on. The weather people have run out of names. You can hear what it's saying, though. You're the only one who can. It's calling for somebody. It's calling the way you'd call a child.",
		win = "You stood in the eye of it, and you said no, and this time it listened. It left you a little piece of calm. You keep it in a jar.",
		lose = "It put you down on the sea wall, quite gently, with your hair standing on end.",
		quiet = "Bring the small storm back to her", calm = "You carried it up to the roof in your coat. It looked back once, and it did its tiny thunder. Then the whole sky picked it up, and turned round, and went home.",
		later = "You told the city to stay indoors. It rained sideways until Sunday.",
	},
	gate = {
		theme = "ridge", boss = "The Mother Front", title = "She's looking for her youngest", kind = "storm_elemental", scale = 2.4, who = "The Weather Desk", last = "The Eye",
		line = "The wind never drops in here. Neither do they.", enter = "We've got you on the radar, {you}. You're the dot that's walking INTO it.",
		halls = { hold("The Sea Wall", "Stand your ground till the gust has passed."), seals("Where It Strikes", "Lightning only falls in the ring. Make sure that they do, too.") },
		keeper = { { rule = "quiet", say = "She rages as long as you do. Let her blow out.", tip = "First: two seconds of quiet, then strike." }, { rule = "cast", say = "Now answer her in her own voice.", tip = "Second: a whole move, then three seconds." } },
		wakes = "*the rain stops in the air, and every drop turns to look at you*", won = "It's gone. It's just gone. It's... sunny? I'm not going to be able to explain this at six o'clock.",
	},
})
tale("furnace", {
	stat = "intelligence",
	relic = { name = "The Pilot Light", desc = "A flame as big as a fingernail. It has been burning since before there were people to light it.", effect = { stats = { intelligence = 10, strength = 5, vitality = 4 }, fight = { base = 1 } } },
	first = {
		title = "The Bakery Is Cold", art = "street", good = 1,
		text = "The bakery's oven has been alight for ninety years, and this morning it's out. Nobody can light it. The baker stands there with a box of matches and his hat in his hand. There are forty loaves in there, and a big party at noon. It wants a fire that's gentle. You've never done gentle.",
		play = hands("hold", "intelligence", "warm", "Not too much. Bread, not glass.", "Warm it"),
		choices = {
			{ "Golden, all forty of them", "The crust sang when he broke it. He cried a bit. He said that it was the steam. There's a loaf on your step every morning now.", { charisma = 2, sanity = 3 } },
			{ "Some of them were toast", "Thirty-one loaves, and nine bricks. The happy couple said that they liked it crunchy. It was a good party.", { charisma = 1 } },
			{ "You melted the door", "You were very gentle with the bread. You forgot about the door. The party had rice." },
		},
	},
	door = {
		title = "What's Left When It Burns", art = "gate_cave", go = "Go down into the heat",
		text = "Snow won't stick to one street in the whole city. Under it, behind a boiler that nobody remembers putting in, there's a Gate. Something down there is going out. It's very old, and it's very large, and it would rather burn everything than go out alone.",
		win = "At the very end it was small enough to hold in one hand. So you did. It's in your coat now, and it has stopped being afraid.",
		lose = "You walked home smoking slightly. People asked you for directions, and for a light.",
		quiet = "Offer it the bakery's oven", calm = "You carried it up under your coat, and you put it in the oven, and you shut the door. The baker says that he has never had such a good fire. He says it likes cinnamon.",
		later = "You opened a window on that street. Everyone had a barbecue. It was January.",
	},
	gate = {
		theme = "forge", boss = "The Last Ember", title = "It would rather not go out alone", kind = "cinder_giant", scale = 2.4, who = "The Baker", last = "The Firebox",
		line = "It gets hotter the longer you stay.", enter = "I don't know much about Gates, {you}. But that's a hungry fire. I know a hungry fire when I hear one.",
		halls = { chain("The Coal Chute", "Fourteen, before the last one cools. Six seconds."), guard("The Boiler Room", "door", "The valve", "If that valve goes, so does the street. Keep them off it.") },
		keeper = { { rule = "cast", say = "Small flames only feed it. Use the big ones.", tip = "First: a whole move, then three seconds." }, { rule = "heavy", say = "It has crusted over. Break it open.", tip = "Second: only heavy blows get through." } },
		wakes = "*it opens one eye, and the walls begin to sweat*", won = "It's in your COAT? Well, don't just stand there. Come in. I'll put the kettle on it.",
	},
})

-- ══ THE ASSASSIN'S THREE ═════════════════════════════════════════════════════
tale("veil", {
	stat = "agility",
	relic = { name = "The Unlit Lamp", desc = "A street lamp's bulb that gives off dark. It comes in useful.", effect = { stats = { agility = 11, luck = 5 }, fight = { base = 1 } } },
	first = {
		title = "Somebody Saw You", art = "alley", good = 2,
		text = "Nobody sees you unless you want them to. It's what you are. So when a small voice in the alley says \"Hello. You dropped this,\" it takes you a moment to understand. She's about seven. She's holding out your glove. She's looking straight at you.",
		play = { kind = "clock", seconds = 11, late = 3, line = "Her dad has turned round. \"Who are you talking to, Mina?\"" },
		choices = {
			{ "Vanish", "You went. When you looked back she was still looking at you. She waved. You've never felt so visible in your life.", { sanity = -1 } },
			{ "Take the glove, and wink", "You took it, and winked, and put a finger on your lips. \"Nobody,\" said Mina to her dad. She's the only person in the city who says good morning to you.", { sanity = 4 } },
			{ "Her dad saw you, too", "\"Are you that Monarch?\" he said. \"Could you sign this?\" It was a parking ticket. You signed it." },
		},
	},
	door = {
		title = "The Street With No Lamps", art = "alley", go = "Go in with your eyes shut",
		text = "There's a street in the city that isn't on your map, and you know every street there is. None of its lamps are lit. Something lives there that nobody has ever seen, and that includes you. This morning there was a note in your pocket. \"Found you,\" it said.",
		win = "You lit one lamp on your way out, so that it would know where the street was. You took the bulb of another. It didn't mind. You think it was glad that somebody had come.",
		lose = "You woke up on your own doormat with your shoes on the wrong feet. It has a sense of humor, then.",
		quiet = "Ask Mina what she sees there", calm = "\"It's only shy,\" said Mina. \"It's behind the blue bin. It's got a nice face.\" So you sat down beside the blue bin, and you said hello to nothing. After an hour, something said hello back.",
		later = "You wrote \"Not today\" on the back of the note, and left it on a wall. It was gone when you looked.",
	},
	gate = {
		theme = "street", boss = "The Unseen", title = "It was behind you all the time", kind = "duskcrown_stag", scale = 2.2, who = "Mina", last = "The Blue Bin",
		line = "You can't see all of them. They can't see all of you.", enter = "You're doing it again. I can SEE you. Good luck!",
		halls = { lamps("The Long Dark", "Put out five lamps. Stay out of the moving light."), marks("The Crowd", "One face in the crowd is the real one. Then the next.") },
		keeper = { { rule = "back", say = "It only watches the front. Everybody does.", tip = "First: from behind." }, { rule = "dash", say = "It knows where you were. Don't be there.", tip = "Second: strike out of a dash." } },
		wakes = "*somebody breathes out, right next to your ear*", won = "Did you find it? Was it behind the bin? I TOLD you it was behind the bin.",
	},
})
tale("venoms", {
	stat = "vitality",
	relic = { name = "The Sweetest Drop", desc = "One drop of poison so old that it has turned into medicine. You wouldn't want two.", effect = { stats = { vitality = 8, agility = 6, intelligence = 4 }, fight = { base = 1 } } },
	first = {
		title = "Ward Seven", art = "clinic", good = 1,
		text = "Eleven people in Ward Seven drank from the wrong well, and nothing helps. The doctor has stopped pretending. You can taste what's in them from the door. You could draw it out. All of it. You'd have to do it slowly, in one go, and it would have to go somewhere.",
		play = hands("trace", "vitality", "carry", "Draw it out in one line. Don't break it.", nil, "river"),
		choices = {
			{ "Every drop of it", "It went into you, and you had a headache until Tuesday. Eleven people asked for breakfast. The doctor sat down on the floor and laughed.", { charisma = 2, sanity = 3 } },
			{ "Nearly all of it", "They'll all walk. One of them has green hair now. He says that his grandchildren love it.", { charisma = 1 } },
			{ "You had to stop", "You got enough of it. It took them a month in bed, and you sat with them for most of it. They taught you a card game. You think they cheat." },
		},
	},
	door = {
		title = "The Well With No Bottom", art = "gate_cave", go = "Climb down the rope",
		text = "You found the well. The bucket comes up with a different color in it every time. There's a Gate at the bottom, and behind it is where every poison comes from: one old, sick spring that has been crying into the ground for a thousand years.",
		win = "The water ran black, and then green, and then it ran clear. You drank some, to show it that you could. You kept one drop of what it used to be.",
		lose = "You came up in the bucket. You were a color that they haven't got a name for.",
		quiet = "Drink with it, and listen", calm = "You sat on the edge and you drank a cup of the worst water in the world, and it told you what had happened to it. It was a sad story. When it had finished, the cup was clear.",
		later = "You nailed a board across the well, and wrote NO on it, in large letters.",
	},
	gate = {
		theme = "grove", boss = "The Crying Spring", title = "A thousand years of something bad it drank", kind = "fungal_elder", scale = 2.4, who = "Doctor Amsel", last = "The Spring",
		line = "The air in here would kill anybody else.", enter = "I've got a stretcher, and a bucket. I hope that you won't need the stretcher, {you}.",
		halls = { marks("The Sick Ones", "Only the marked ones carry it. Leave the rest be.", "weaver_spider"), lamps("The Glowing Caps", "Five lights down here are mushrooms. Put them out, unseen.") },
		keeper = { { rule = "back", say = "It weeps forward. Get behind it.", tip = "First: from behind." }, { rule = "answer", say = "It lashes out when it hurts. Let it miss.", tip = "Second: slip its blow, then strike." } },
		wakes = "*it lifts its face out of the water, and it has been crying for a very long time*", won = "It's clean. I tested it three times. Then I drank it, which isn't very scientific.",
	},
})
tale("winter", {
	stat = "agility",
	relic = { name = "The Snow That Stays", desc = "One snowflake. It was the first one. It has never melted, and it's a bit smug about it.", effect = { stats = { agility = 8, willpower = 6, vitality = 4 }, toughness = 0.97 } },
	first = {
		title = "Snow Day", art = "street", good = 3,
		text = "It's the hottest day there has ever been. You step out of your door, and a boy on the curb looks up at you. \"Are you the winter one?\" He has a sled. He has never seen snow. He has got the sled anyway, in case. Three streets want you today. You've got cold enough for two.",
		play = { kind = "first", most = 2, line = "You've got cold enough for two of them.", at = {
			{ mark = "act.hospital", line = "The old people's home. The fans have stopped." },
			{ mark = "act.stall", line = "The market. All the fish is about to go." },
			{ mark = "act.leaf", line = "One boy, one sled, one very small hill." },
		} },
		choices = {
			{ "The old people's home", "You frosted every window from the outside. An old lady drew a cat on hers, and then the whole second floor was drawing cats.", { charisma = 2 }, second = "They'd all moved down to the cellar. You made it snow there, just a little. Somebody started singing.", missed = "A neighbor brought ice to the old people's home, in a wheelbarrow. They managed." },
			{ "The market", "You walked down the fish hall once. Forty stalls, all saved. You smelled of mackerel until Friday.", { charisma = 1 }, second = "Half of it was past saving. They had a very big cat party.", missed = "The market sold all its fish by noon, at a third of the price. Everybody had fish." },
			{ "The boy with the sled", "You gave him one hill, in July, for an hour. He went down it forty-six times. On the last one he said that you should have a go. You did.", { sanity = 5 }, second = "It was nearly dark. He was still sitting there. You gave him the hill, and the moon came out on it.", missed = "When you got back the curb was empty. He'd left the sled there. There was a note on it. \"For when you've got time.\"" },
		},
	},
	door = {
		title = "The House Where It Is Always January", art = "home", go = "Knock the ice off the door",
		text = "There's a house on the hill with icicles on it, in spring. Inside is a Gate, and a table laid for a party in some other year, with frost on the cake. Somebody stopped the clock in there because they didn't want the day to end. It's spreading down the hill.",
		win = "The clock went on. The cake was surprisingly good. When you opened the door the spring came in past you, like a dog that had been shut out.",
		lose = "You thawed out on the porch. It took until four.",
		quiet = "Bring the boy and his sled", calm = "He walked right in, and he said, \"Is it somebody's birthday?\" Nobody had asked in sixty years. So you had the party. Then somebody blew the candles out, and it was March.",
		later = "You left a scarf on the gatepost. It seemed the thing to do.",
	},
	gate = {
		theme = "ice", boss = "The Host of January", title = "It won't let the day end", kind = "glacier_ram", scale = 2.3, who = "The Neighbor", last = "The Laid Table",
		line = "Stand still too long, and you're part of the party.", enter = "They had such a lovely party, {you}. I was seven. I could hear it from my window. It never stopped.",
		halls = { duel("The Guests", "ice_bear_alpha", "back", "They only look at the table. Go round.", "Get behind it. Every blow from the front slides off."), lamps("The Candles", "Blow out five candles. Don't be seen doing it.") },
		keeper = { { rule = "dash", say = "It's slow. It has all the time in the world. Use that.", tip = "First: strike out of a dash." }, { rule = "still", say = "Now wait, like it does. Then strike.", tip = "Second: a second of standing still, then strike." } },
		wakes = "*it raises a glass to you, and what's in it is solid*", won = "I can hear the birds. I can't hear the music. Oh. Oh, that's strange. That's nice.",
	},
})

-- ══ THE TANKER'S THREE ═══════════════════════════════════════════════════════
tale("mountain", {
	stat = "vitality",
	relic = { name = "The Pebble", desc = "The smallest piece of the biggest mountain. It can't be moved by anybody who isn't you.", effect = { stats = { vitality = 13, strength = 5 }, toughness = 0.96 } },
	first = {
		title = "The Mountain Has a Question", art = "outskirts", good = 2,
		text = "The mountain behind the city has moved. Only by a meter, but the surveyors are upset. You walk up there and sit down on it, because that's how you talk to a mountain. It takes until evening to say one word. The word is \"HEAVY.\"",
		play = { kind = "talk", who = { name = "The Mountain", eyes = { 214, 190, 140 } }, start = "a", nodes = {
			a = { say = "HEAVY. ...CITY. ...HEAVY.", mood = "tired", replies = {
				{ "\"You're holding all of us up.\"", to = "b", warm = 2 },
				{ "\"You're a mountain. Get on with it.\"", to = "c" },
				{ "(Say nothing. Lean on it.)", to = "b", warm = 3 },
			} },
			b = { say = "...YES. NOBODY. EVER. SAYS.", mood = "soft", replies = {
				{ "\"I'll take one side of it.\"", ends = 2 },
				{ "\"Thank you. From all of us.\"", ends = 1 },
			} },
			c = { say = "...RUDE.", mood = "stern", replies = {
				{ "\"You're right. I'm sorry.\"", ends = 1 },
				{ "\"Move back one meter.\"", ends = 3 },
			} },
		} },
		choices = {
			{ "You said thank you", "It moved back in the night, so quietly that nobody woke up. In the morning there was a flower on the top of it. There's never been a flower up there.", { sanity = 3 } },
			{ "You took one side of it", "You put your back against it and you took a corner of the weight. It was only for a night. It slept. It hasn't slept since there was ice here.", { sanity = 4 } },
			{ "It moved back one meter", "It moved back exactly one meter. The surveyors are happy. You have a feeling that it's counting." },
		},
	},
	door = {
		title = "Under the Mountain", art = "gate_cave", go = "Go in and hold it up",
		text = "There's a crack in the mountain's foot, and a Gate in the crack. Something's in there, underneath, eating the roots of it. That's why it was so tired. If the mountain sits down, it sits down on two hundred thousand people. It hasn't told anybody. It told you.",
		win = "When you came out the whole mountain breathed in. Every window in the city rattled, once. It gave you a pebble. It was very shy about it.",
		lose = "The mountain spat you out, like a cherry stone. It was for your own good.",
		quiet = "Hold it while it scratches", calm = "You took the weight, all of it, for as long as it takes to count to nine. It had an itch down there that was older than the city. You have never heard a mountain say \"AHH\" before.",
		later = "You told it to hang on. \"THAT IS. ALL. I DO,\" it said.",
	},
	gate = {
		theme = "ridge", boss = "The Root Eater", title = "It has been chewing since the ice", kind = "mountainback", scale = 2.4, who = "The Surveyor", last = "The Root of It",
		line = "The roof comes down if you do.", enter = "I measure it every morning, {you}. This morning it measured me back. Please be careful.",
		halls = { hold("The Pillar", "You're the pillar. Stand there till it holds by itself."), guard("The Prop", "door", "The last root", "One root's left, and they're hungry. Make them look at you.") },
		keeper = { { rule = "block", say = "Let it break its teeth on you.", tip = "First: take its blow on your guard, then strike." }, { rule = "heavy", say = "It has dug itself in. Dig it out.", tip = "Second: only heavy blows get through." } },
		wakes = "*it stops chewing*", won = "It's stopped. The needle's flat. It's never been flat. I'm going to frame this.",
	},
})
tale("bastion", {
	stat = "vitality",
	relic = { name = "The Doorstop", desc = "An ordinary wooden doorstop. No door that you've put it under has ever been closed on anybody.", effect = { stats = { vitality = 11, willpower = 6 }, toughness = 0.95 } },
	first = {
		title = "The Last One Out", art = "hall", good = 1,
		text = "The siren stopped an hour ago, and the shelter's empty, but for one man. He won't come out. He was behind a door once that didn't hold. He asks you, very politely, if you'd mind standing in front of this one while he has a sleep.",
		play = hands("hold", "vitality", "door", "Just stand there. Be a door.", "Stand"),
		choices = {
			{ "You stood there all night", "He slept for eleven hours. When he came out he shook your hand, and then he shook the door's hand. He has moved into your street.", { sanity = 4, charisma = 1 } },
			{ "You sat down after a while", "You sat with your back to it. So did he, on the other side. You could hear him telling you about his cat until it got light.", { sanity = 2 } },
			{ "You fell asleep, too", "You both woke up at noon. He was standing in front of YOU. \"You looked tired,\" he said." },
		},
	},
	door = {
		title = "The Door That Didn't Hold", art = "underpass", go = "Go back, and hold it",
		text = "There's a Gate in the old east shelter, and behind it it's always the same night: the night the door gave way, twenty years ago. It goes round and round. Everybody got out in the end, all but the night itself. It wants somebody to stand in that door, and do it properly.",
		win = "The door held. You could hear it all go quiet on the other side, and then somebody laughing. When you turned round it was only an old shelter, with the sun coming in.",
		lose = "It was the same night again. They got out, again. You'd been nearly enough.",
		quiet = "Ask him to open it himself", calm = "He stood in front of it for ten minutes, with your hand on his back. Then he opened it. There was nothing behind it but a street, and his cat.",
		later = "You propped the shelter open with a brick, so that the night could find its way out.",
	},
	gate = {
		theme = "fort", boss = "The Night It Broke", title = "It gets in every time", kind = "ash_regent", scale = 2.3, who = "The Last One Out", last = "The Door",
		line = "Nobody behind you can run. So you can't, either.", enter = "It was this door, {you}. I was over there. I'll be over there again. I'm not worried, this time.",
		halls = { guard("The East Shelter", "shelter", "The shelter", "Forty people are in there, and it's only canvas. Stand in front of it."), guard("The Gatehouse", "door", "The door", "This is the one that gave way. Not tonight.") },
		keeper = { { rule = "block", say = "It always hits the door. Be the door.", tip = "First: take its blow on your guard, then strike." }, { rule = "quiet", say = "It's only as loud as you let it be.", tip = "Second: two seconds of quiet, then strike." } },
		wakes = "*something very large leans on the other side*", won = "It held. Did you see that? It HELD. I'm going to go and tell my cat.",
	},
})
tale("tide", {
	stat = "willpower",
	relic = { name = "The Shell That Listens", desc = "You don't hear the sea in it. The sea hears you.", effect = { stats = { willpower = 8, vitality = 8, charisma = 3 }, toughness = 0.97 } },
	first = {
		title = "The Sea Came to Visit", art = "hunter_riverside", good = 1,
		text = "The sea is in your street. Only a hand deep, and very clear, and it has come up eleven blocks to stop politely at your door. There are fish in it. It hasn't flooded anybody. It has brought you something in a bottle. It looks as if it's afraid that it has done something wrong.",
		play = hands("trace", "willpower", "carry", "Walk it home. Don't spill any.", nil, "way"),
		choices = {
			{ "You walked it all the way back", "It followed you down to the harbor like a big wet dog. Not one cellar was damp. In the bottle there was a very old letter that said \"HELLO.\"", { sanity = 4 } },
			{ "You lost a bit on the way", "There are crabs in the library now. The librarian has given them a shelf.", { charisma = 1 } },
			{ "It went down the wrong street", "You had to talk it out of a car park. It took until evening. It did find it all very interesting." },
		},
	},
	door = {
		title = "The Town at the Bottom", art = "hunter_riverside", go = "Walk down the stairs",
		text = "The tide went out this morning and it didn't stop. There are stairs on the sea bed, and a drowned town, and a Gate where the church was. Something down there has pulled the plug. It's drinking the sea. The sea has come to get you. It's tugging at your sleeve.",
		win = "It all came back at once, and it stopped one finger from your face, and it went round you. There was a shell in your hand. You don't know when it put it there.",
		lose = "The sea carried you up the beach and it rolled you onto your side. It waited until you coughed.",
		quiet = "Ask the sea to sing it to sleep", calm = "You hummed the first bit, and the sea did the rest. It took one whole tide. Then something enormous yawned, and it let go of the plug.",
		later = "You told the sea to hold on tight to the rocks. It's trying.",
	},
	gate = {
		theme = "ruin", boss = "The Great Thirst", title = "It has swallowed two seas, and it's still dry", kind = "abyss_serpent", scale = 2.3, who = "The Harbor Master", last = "The Plug",
		line = "There's no water left in here to hide in.", enter = "I've got forty boats lying on their sides, {you}. And a whale who's being very patient.",
		halls = { guard("The Tide Gate", "ferry", "The ferry", "There are people on that ferry, and no sea under it. Keep it in one piece."), hold("The Market Square", "Stand here, and the water knows where to come back to.") },
		keeper = { { rule = "block", say = "It pulls before it bites. Plant your feet.", tip = "First: take its blow on your guard, then strike." }, { rule = "seal", say = "There's one pool left. It can't leave it alone.", tip = "Second: only inside the lit ring." } },
		wakes = "*it stops drinking, and it licks its lips*", won = "She's floating! They're all floating! The whale says thank you. I think. It was loud.",
	},
})

-- ══ THE RANGER'S THREE ═══════════════════════════════════════════════════════
tale("sky", {
	stat = "agility",
	relic = { name = "The Kite String", desc = "Three meters of string. The other end of it is still up there somewhere, holding on.", effect = { stats = { agility = 11, charisma = 4, luck = 3 }, fight = { base = 1 } } },
	first = {
		title = "A Kite That Won't Come Down", art = "park", good = 1,
		text = "There's a red kite over the park. It's been up there for two weeks. There's no string on it. A man brings his daughter to look at it every day, because it's hers, and because she let go. This morning it's raining, and she's still there. You could go up. It would have to want to come.",
		play = hands("hold", "agility", "rope", "Give when it pulls. Pull when it rests.", "Draw it in"),
		choices = {
			{ "It landed in her arms", "It came down to you a turn at a time, like something wild, and it folded itself into her arms. She told it off. Then she hugged it.", { sanity = 4, charisma = 1 } },
			{ "It came down in a tree", "It was a very tall tree, but it was a tree. Her dad went up it in his suit. He was the happiest man in the park.", { sanity = 2 } },
			{ "It pulled you up with it", "You were up there until dark, the two of you. It was very nice, actually. You brought her a piece of cloud. It was mostly damp." },
		},
	},
	door = {
		title = "The Place Where Kites Go", art = "rooftop", go = "Step off the roof",
		text = "Everything that was ever let go of went up. Balloons, kites, hats, one piano. There's a Gate up there where it all ends up, over the clouds, and today it's raining hats. Something has started to throw it all back down. The piano's next.",
		win = "You held on to the edge of the sky with one hand and you shut it with the other. You came down with a string round your wrist. There was something on the other end, and it was pulling quite gently.",
		lose = "You fell for about six minutes. Somebody's balloon caught you.",
		quiet = "Let the red kite fly ahead", calm = "She let go of it again, on purpose this time. It went straight up into the Gate, and then the hats stopped. You could hear a piano, a long way up. It was badly out of tune.",
		later = "You put a net over the plaza. By Friday you had nineteen hats.",
	},
	gate = {
		theme = "ridge", boss = "The One Who Lets Go", title = "It doesn't see why anybody holds on", kind = "sky_mantle", scale = 2.3, who = "The Kite's Owner", last = "The Edge of the Sky",
		line = "There isn't much floor in here.", enter = "If you see a yellow balloon with a face on it, that's Gerald. He's from when I was three.",
		halls = { chain("The Hat Storm", "Fourteen, and never let your feet settle. Six seconds."), marks("The Lost Balloons", "The marked ones only. The rest are somebody's.") },
		keeper = { { rule = "far", say = "It drops whatever gets close. Stay out there.", tip = "First: from twenty paces or more." }, { rule = "dash", say = "Now catch it. Fast.", tip = "Second: strike out of a dash." } },
		wakes = "*it opens its hands, and a whole house falls past you*", won = "Did you see Gerald? You DID? How did he look? Did he look happy?",
	},
})
tale("horizon", {
	stat = "agility",
	relic = { name = "The Arrow That Came Back", desc = "You shot it at the horizon when you were new. It's been all the way round.", effect = { stats = { agility = 9, luck = 6, intelligence = 3 }, fight = { base = 1 } } },
	first = {
		title = "A Light on the Water", art = "rooftop", good = 1,
		text = "You can see further than anybody alive, so you're the only one who can see it: a light, out where the sea bends. On, off, on. It's somebody with a lamp, and they're a hundred years away from any boat. They're signaling. They've been doing it all your life. Nobody has ever answered.",
		play = hands("beat", "agility", "light", "Long, short, long. Say it back.", "Flash"),
		choices = {
			{ "They understood every word", "It stopped. Then it came again, so fast that you could hardly read it. \"YOU CAN SEE ME. YOU CAN SEE ME. YOU CAN SEE ME.\" You were up there until it got light.", { sanity = 5 } },
			{ "They got the gist of it", "You think that you said hello. You may have said \"cucumber.\" They were very pleased anyway.", { sanity = 2 } },
			{ "The lamp went out", "You waited until morning. It didn't come back. You've gone up there every night since, with a better lamp." },
		},
	},
	door = {
		title = "Where the Sea Bends", art = "hunter_riverside", go = "Shoot, and follow it",
		text = "The light has changed. \"DON'T COME,\" it says. \"IT HAS SEEN YOU TOO.\" There's a Gate on the horizon, where there can't be anything, and somebody on a rock with a lamp, and something that goes round and round them in the dark, and never comes near enough to be seen. Except by you.",
		win = "He was about ninety, and he wouldn't let go of the lamp. He'd been keeping it lit for somebody else to get home by. You told him that they had. On the way back something flew past your ear, and it stuck in the mast. It was your first arrow.",
		lose = "You were too far out, and it knew it. The lamp showed you the way home. It took all night.",
		quiet = "Signal: look up, I'm here", calm = "You sent one arrow with a rope on it. It took eleven minutes to get there. He tied it to the rock, and you pulled the horizon in, a hand at a time, until he could step ashore.",
		later = "\"GOOD,\" said the light. \"STAY THERE.\" Then, after a while: \"TALK TO ME, THOUGH.\"",
	},
	gate = {
		theme = "ruin", boss = "What Goes Round in the Dark", title = "Nobody has ever been close enough to draw it", kind = "naga_tidecaller", scale = 2.3, who = "The Lamp", last = "The Rock",
		line = "They see you from further off than they should.", enter = "LEFT. NO. YOUR OTHER LEFT. HELLO. HELLO. HELLO.",
		halls = { marks("The Far Ones", "The marked one, wherever it stands. Then the next."), guard("The Landing", "cart", "The lamp oil", "That's all the oil he has got. Don't let it go out.") },
		keeper = { { rule = "far", say = "You'll never beat it up close. Nobody has come back to say so.", tip = "First: from twenty paces or more." }, { rule = "still", say = "Breathe out. Let it come round again.", tip = "Second: a second of standing still, then strike." } },
		wakes = "*the lamp goes dark for a moment, because something has passed in front of it*", won = "IT IS GONE. IT IS GONE. I WOULD LIKE A SANDWICH. PLEASE.",
	},
})
tale("host", {
	stat = "charisma",
	relic = { name = "The Smallest Flag", desc = "A paper flag on a toothpick, off somebody's cake. Armies have followed worse.", effect = { stats = { charisma = 9, strength = 5, willpower = 5 }, fight = { base = 1 } } },
	first = {
		title = "Your Army Has Complaints", art = "hunter_training", good = 2,
		text = "Your knights have sent somebody to talk to you. It's the smallest one, with a list. They love you, it says. It says so at the top. But there are eleven points. Number one is that nobody has ever asked them what they'd like to do on a Sunday.",
		play = { kind = "talk", who = { name = "Pip, of the Host", eyes = { 255, 214, 120 } }, start = "a", nodes = {
			a = { say = "I was told to be firm, so I'm being firm. Point one. Sundays. ...Please don't be angry. I drew the short straw.", mood = "shy", replies = {
				{ "\"What WOULD you like to do?\"", to = "b", warm = 3 },
				{ "\"You're an army. March.\"", to = "c" },
				{ "\"Read me all eleven.\"", to = "b", warm = 2 },
			} },
			b = { say = "Oh. Nobody's ever... We've been talking about it, and we think we'd like to have a picnic. We don't know what one is. We've heard that there's a blanket.", mood = "joy", replies = {
				{ "\"I'll bring the blanket.\"", ends = 2 },
				{ "\"Take Sundays off. Go and find out.\"", ends = 1 },
			} },
			c = { say = "...Yes. Of course. I'll tell them. I'll say that you were busy.", mood = "sad", replies = {
				{ "\"Pip. Wait. Sit down.\"", to = "b", warm = 1 },
				{ "(Let it go.)", ends = 3 },
			} },
		} },
		choices = {
			{ "They got their Sundays", "You saw them in the park. There were two hundred of them in full armor, round one pond, feeding one duck.", { charisma = 2 } },
			{ "You had the picnic together", "There were two hundred knights, and one blanket. They took it in turns to sit on it. Pip fell asleep on your foot. There are no more points.", { sanity = 5 } },
			{ "They marched", "They marched very well. Nobody sang. You hadn't noticed until then that they always used to sing.", { sanity = -2 } },
		},
	},
	door = {
		title = "The Other Army", art = "gate_street", go = "Lead from the front",
		text = "There's an army camped in a Gate outside the city, and it isn't yours. It's been waiting for its king to come back for so long that it has forgotten his face. They've heard that you treat yours well. Half of them want to fight you. Half of them want to ask about the Sundays.",
		win = "They put down their shields in a line that went over the hill. Pip walked along it and shook every hand. Somebody had made a cake. It had a flag in it.",
		lose = "They carried you back to your own side with full honors. They said that it had been lovely to have somebody to fight for again.",
		quiet = "Send Pip, with the blanket", calm = "Pip walked out between two armies with a blanket and a basket, and put them down, and sat. It was very quiet. Then somebody on their side took off a helmet, and said, \"Is that cheese?\"",
		later = "You sent them a letter: \"Back soon. Help yourselves to firewood.\" They wrote back. They have beautiful handwriting.",
	},
	gate = {
		theme = "fort", boss = "The Standing General", title = "It was told to wait here", kind = "orc_warchief", scale = 2.3, who = "Pip, of the Host", last = "The Empty Tent",
		line = "It's a whole army. You brought one, too.", enter = "We're right behind you. All of us. I've got the flag. I'm not crying, it's the helmet.",
		halls = { chain("The Front Line", "Fourteen in a row, six seconds apart. Don't let the line stand."), hold("The Hill", "Plant the flag and keep it there. Armies look at flags.") },
		keeper = { { rule = "hand", hand = "minotaur_champion", handName = "The Standard Bearer", say = "The Bearer keeps them standing. Bring the flag down first.", tip = "First: drop the Bearer, then you have twelve seconds." }, { rule = "far", say = "It's alone now, and it's dangerous. Give it room.", tip = "Second: from twenty paces or more." } },
		wakes = "*it salutes, and then it remembers that you aren't him*", won = "They want to know if they can come on Sunday. There's nine hundred of them. We're going to need another blanket.",
	},
})

-- ══ THE HEALER'S THREE ═══════════════════════════════════════════════════════
tale("bloom", {
	stat = "vitality",
	relic = { name = "The Last Seed", desc = "You could plant it. It says that it isn't ready. You believe it.", effect = { stats = { vitality = 11, intelligence = 4, charisma = 3 }, toughness = 0.97 } },
	first = {
		title = "The Tree in Flat 9", art = "home", good = 2,
		text = "A tree has grown in Flat 9. It came up through the floor the night that you walked past, and now there's an old man sitting in his armchair in the branches, with his tea. The builders want it out by Friday. \"It's got a nest in it,\" says the old man. \"I can't very well ask THEM to move.\"",
		play = { kind = "clock", seconds = 13, late = 3, line = "The man with the saw has found where to plug it in." },
		choices = {
			{ "Move the tree to the park", "You asked it, and it pulled its roots up like a lady lifting her skirts, and it walked. The old man stayed in his chair the whole way. He waved.", { charisma = 2 } },
			{ "Grow the house round the tree", "You asked the house instead. It's got a hole in the roof now, and leaves for curtains, and nine flats who all have breakfast in the branches on Sundays.", { sanity = 4, charisma = 1 } },
			{ "They cut one branch", "They cut one branch before you got there. It grew back before he'd put down the saw. He put down the saw." },
		},
	},
	door = {
		title = "The Garden With No Gardener", art = "park", go = "Roll your sleeves up",
		text = "All the flowers in the city have turned to face one wall. There's a garden behind it, in a Gate, and it has been growing for a thousand years with nobody to tell it when to stop. It's beautiful. It's coming over the wall. It would like to grow on everybody.",
		win = "You pruned it. It took all day, and it complained about every cut, and then it flowered in places where it hadn't flowered since there were kings. It gave you a seed.",
		lose = "It put you out over the wall, with a daisy chain on.",
		quiet = "Ask the old man from Flat 9", calm = "He's been a gardener for fifty years. He walked in with his tea, and he looked round, and he said, \"Well, who let YOU get like this?\" He goes in on Tuesdays and Fridays. It has never been happier.",
		later = "You left it a note: \"Not the roads, please.\" It's being very careful round the roads.",
	},
	gate = {
		theme = "grove", boss = "The Overgrown", title = "Nobody ever told it that's enough", kind = "elder_treant", scale = 2.4, who = "The Old Man in Flat 9", last = "The Middle of the Garden",
		line = "It all grows back. So do you.", enter = "You want to start with the roses, {you}. Be firm with the roses. They can smell fear.",
		halls = { tend("The Flower Beds", "Three people are asleep in there, and the roses like them. Keep all three well."), hold("The Lawn", "Stand where you want the grass to stop.") },
		keeper = { { rule = "gift", say = "It only respects somebody who grows things. Mend, then cut.", tip = "First: heal, then strike." }, { rule = "string", say = "Little snips won't do it. Cut all the way through.", tip = "Second: only the end of a string counts." } },
		wakes = "*it turns its whole weight of flowers toward you, as if you were the sun*", won = "There. You can see the path now. There was a PATH? I've lived here for forty years.",
	},
})
tale("dawn", {
	stat = "charisma",
	relic = { name = "The Extra Hour", desc = "An hour of morning that nobody used. It's yours. It feels like a Saturday.", effect = { stats = { vitality = 7, charisma = 6, willpower = 5 }, toughness = 0.97 } },
	first = {
		title = "Four in the Morning", art = "clinic", good = 3,
		text = "It's four in the morning in the big hospital, the hour when it's always the darkest. You do your round with the light, as you do. Three people are awake. Each of them pretends not to be. You've got until the day shift comes, and that's time for two.",
		play = { kind = "first", most = 2, line = "There's light enough for two before morning.", at = {
			{ mark = "act.book", line = "A student. She has an exam at nine, and a broken leg." },
			{ mark = "act.house", line = "A man by the exit, with his coat on. He's been there since midnight." },
			{ mark = "act.hospital", line = "The night nurse. She's asleep on her feet, and she's crying a bit." },
		} },
		choices = {
			{ "The student", "You held the light, and you asked her the questions. She got ninety-one. She's told everybody that a Monarch doesn't know what a comma's for.", { intelligence = 2 }, second = "She'd fallen asleep on page nine. You turned it to page ten for her, and you left the light on.", missed = "She passed. Only just. She wrote \"It was dark\" at the bottom, and she got a mark for it." },
			{ "The man by the exit", "He was scared to go up and see his new son. \"What if I drop him?\" You went up together. He didn't drop him.", { charisma = 2 }, second = "He'd got as far as the stairs. You walked the last part behind him, so that he could see his feet.", missed = "He went up in the end, when it got light. He'd been practicing with a loaf of bread." },
			{ "The night nurse", "Nobody's ever asked her. You took her round for her. She slept for three hours in a chair, in the only patch of sun in the building. You'd put it there.", { sanity = 5 }, second = "\"I'm fine,\" she said. You gave her your light to hold. After a while she said, \"I'm not, actually.\" You sat down.", missed = "She finished her round. She always does. You think about it more than she'd like." },
		},
	},
	door = {
		title = "The Morning That Didn't Come", art = "night", go = "Bring the light in yourself",
		text = "It's eight o'clock, and it's still dark. It isn't clouds. It's one street first, and then it's four. There's a Gate at the end of it with a night behind it that has decided to stay. People are standing at their windows. They aren't looking at the sky. They're looking at you.",
		win = "You walked out with the sun coming up behind you, and for once you weren't the one who was doing it. You'd got an hour left over. Nobody has asked for it back.",
		lose = "It put you out like a candle, and then it lit you again. It isn't cruel. It's only late.",
		quiet = "Ask the night shift to help", calm = "She came, and so did every nurse and baker and bus driver who's ever been awake at four. They all had a flashlight. The night looked at them, and it got embarrassed, and it went home.",
		later = "You left the light on in the street. All of the lights. All night.",
	},
	gate = {
		theme = "crypt", boss = "Four in the Morning", title = "It's always the darkest", kind = "moon_wolf", scale = 2.5, who = "The Night Nurse", last = "The Last Hour",
		line = "You're the only light in here.", enter = "I do this every night, {you}. The trick is to do the next thing, and then the next thing. Go on.",
		halls = { tend("The Night Ward", "Three beds, and it's four o'clock in all of them. Keep them all till morning."), seals("The Windows", "The light comes in at one window at a time. Drive them into it.") },
		keeper = { { rule = "gift", say = "It eats light. So make more.", tip = "First: heal, then strike." }, { rule = "seal", say = "There's a bit of morning on the floor. Use it.", tip = "Second: only inside the lit ring." } },
		wakes = "*it looks at its watch*", won = "Oh, look at that. Look at that. I never get to see it. I'm always doing the charts.",
	},
})
tale("choir", {
	stat = "charisma",
	relic = { name = "The Missing Note", desc = "It's been gone from every song there is. You don't miss it until you hear it.", effect = { stats = { charisma = 8, willpower = 6, intelligence = 4 }, fight = { base = 1 } } },
	first = {
		title = "The Worst Choir in the City", art = "theater", good = 1,
		text = "The Harbor Street Choir has nine people in it, and not one of them can sing. They know. They've a concert tonight, and the conductor has lost his voice. They've asked you. There's a deaf boy in the front row with both hands flat on the stage, waiting to feel it start.",
		play = hands("beat", "charisma", "drum", "Keep them together. He can feel every beat.", "Conduct"),
		choices = {
			{ "He felt every note", "They were still terrible. But they were terrible all at the same time, and the floor shook, and the boy put his head back and laughed. He's the tenth one now. He does the drum.", { sanity = 5 } },
			{ "They finished at about the same time", "The last one finished eight seconds after the first. He bowed. They all bowed. They got a standing ovation from his mother.", { sanity = 2 } },
			{ "It was nine songs at once", "You've moved storms. You couldn't move Mrs. Ferro off the second verse. Everybody had a lovely time." },
		},
	},
	door = {
		title = "The Silence", art = "theater", go = "Sing into it",
		text = "At noon the bells rang, and there wasn't any sound. Then the traffic went, and then the birds. It's coming out of a Gate under the concert hall: a silence as big as a cathedral. It isn't empty. It's listening. You're the only one left who can still hum.",
		win = "You held one note until it broke, and then everything came back at once: bells, birds, trams, and a man who'd been shouting for his dog since noon. There was one note more than there had been before.",
		lose = "You opened your mouth, and there was nothing there. It gave you your voice back at the door. It had folded it.",
		quiet = "Bring the worst choir in the city", calm = "Ten people stood on the edge of it and sang, all in different keys. The silence listened to the whole thing. And then, very quietly, it began to clap.",
		later = "You hummed all the way home, and people walked behind you to be near it.",
	},
	gate = {
		theme = "throne", boss = "The Great Hush", title = "It has heard everything, and it didn't care for it", kind = "masque_of_the_court", scale = 2.3, who = "Mrs. Ferro", last = "The Empty Stage",
		line = "It gets quieter the further you go in.", enter = "We're right behind the door, dear. If you need a second verse, you just shout.",
		halls = { tend("The Green Room", "Three singers have lost their voices, and worse. Keep them with us."), chain("The Encore", "Fourteen, on the beat. Don't let six seconds go quiet.") },
		keeper = { { rule = "answer", say = "It waits for you to come in wrong. Come in right.", tip = "First: slip its blow, then strike." }, { rule = "gift", say = "It has never been sung to. Sing, then strike.", tip = "Second: heal, then strike." } },
		wakes = "*you can't hear it coming*", won = "Was that US? No, dear, that was you. But we hummed.",
	},
})

return M
