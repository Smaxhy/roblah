--[[
	THE AUTHORITY'S FIVE TRIALS (BitLeveling, ORIGINAL GAME CONTENT; docs/LEVELER.md part B). Each opens one step of the
	path, and only an heir has its card (Events/HeirTrials). In there the ability it is about is lent to them: nothing in
	the place can be beaten without it, and little of it is needed anywhere else.

	They are sealed Gates like a class's trials (ClassTrials.luau says what `stages` and `keeper` mean; server/HunterLive/
	ClassTrial runs them), with rules of their own that server/HunterLive/AuthorityArts answers:
	  weak      struck in the side it shows you              thrown    hit by something you threw, or thrown itself
	  hushed    for a few seconds after it was hushed        undone    for a few seconds after you went back
	  ordered   while the Order stands, and a breath after
	heir = n: which step. What else happens in there is in AuthorityArts (TW).

	Somebody walked this path before. You only ever meet them at its end.
]]
local BEFORE = "The one before"

local gates: { [string]: any } = {
	heir_1 = {
		theme = "ruin", title = "What Comes Next", bossName = "The Patient One", bossTitle = "It has all the time there is",
		bossKind = "rune_sentinel", bossScale = 2.4,
		trial = { tier = 1, hp = 1, dmg = 2.2, lead = 1.5, line = "Something in here tells you what will happen. It is never wrong." },
		stages = {
			{ name = "Two Who Wait", goal = "duel", foes = { 1, 1 }, hp = 8, dmg = 1.3, kind = "orc_warchief", rule = "weak", say = "One side of it is lit, and only you can see it. Strike there.", tip = "Walk round it. The pale side is the weak one, and it changes." },
			{ name = "Two at Once", goal = "duel", foes = { 2 }, hp = 7, dmg = 1.2, kind = "naga_myrmidon", rule = "weak", say = "Two of them. You know both, so use that.", tip = "Keep them apart. Each has a side of its own." },
			{ name = "The Room Without Clocks" },
		},
		keeper = {
			{ rule = "weak", say = "You are told what it does next. Be somewhere else, and strike its pale side.", tip = "First half: read the line, step, then strike the pale side." },
			{ rule = "weak", say = "It has understood that you know. It gets quicker.", tip = "Second half: the same, faster. Don't strike where it is dark." },
		},
		beats = {
			enter = { { who = BEFORE, line = "*a voice, close to your ear* You hear that? That's the next thing it does. I never trusted it. You should." } },
			boss = { { who = "{boss}", line = "*it looks at the place where you will stand*", tone = "boss" } },
			won = { { who = BEFORE, line = "So now you know a little more than everybody else. It isn't much. It's a start." } },
			lost = { { who = BEFORE, line = "It told you. You were looking at your hands." } },
			fled = { { who = BEFORE, line = "It knew you would leave, too." } },
		},
	},
	heir_2 = {
		theme = "ridge", title = "Nothing On the Floor", bossName = "Old Ballast", bossTitle = "No blade has ever marked it",
		bossKind = "mountainback", bossScale = 1.5,
		helpers = { "dwarf_thane", "dwarf_stonebinder", "ice_elf_hunter" }, -- (who it calls up: all of them light enough)
		trial = { tier = 2, hp = 1, dmg = 2.2, lead = 1.8, line = "You can't scratch it. What it calls up can." },
		stages = {
			{ name = "Loose Things", goal = "duel", foes = { 2, 2 }, hp = 7.5, dmg = 1.3, kind = "dwarf_thane", rule = "thrown", say = "Lift them. Then press again, and throw one into the other.", tip = "Lift first, press again to throw. What was thrown can be hurt for five seconds." },
			{ name = "Three in the Air", goal = "duel", foes = { 3 }, hp = 8, dmg = 1.3, kind = "ice_elf_hunter", rule = "thrown", say = "Three. It is the same thing, only quicker.", tip = "Throw two at the third." },
			{ name = "The Scales" },
		},
		keeper = {
			{ rule = "thrown", say = "It feels nothing you carry. Throw what it calls up.", tip = "First half: wait for its helpers, lift them, throw them at it, then strike." },
			{ rule = "thrown", say = "It is stamping. Keep something in the air.", tip = "Second half: keep one of its helpers alive, so there is something to throw." },
		},
		beats = {
			enter = { { who = BEFORE, line = "I carried a sword for eleven years. In here I put it down for the first time. Look around you. What's loose?" } },
			boss = { { who = "{boss}", line = "*it sits down on the road, and the road gives way*", tone = "boss" } },
			won = { { who = BEFORE, line = "Nothing in the world is nailed down. People get frightened when they see that you know it." } },
			lost = { { who = BEFORE, line = "You hit it with what you hold. Hit it with what it holds." } },
			fled = { { who = BEFORE, line = "It's still sitting there. It isn't going anywhere." } },
		},
	},
	heir_3 = {
		theme = "throne", title = "The Loud One", bossName = "Mother Clamor", bossTitle = "Whoever hears all of it forgets their own name",
		bossKind = "storm_bell", bossScale = 2,
		trial = { tier = 3, hp = 1.3, dmg = 2, lead = 2.3, line = "It wins by what it says. Don't let it finish." },
		stages = {
			{ name = "A Quarrel", goal = "duel", foes = { 1, 1 }, hp = 10, dmg = 1.3, kind = "ice_elf_warchief", rule = "hushed", say = "When it draws breath, hush it. Then it is open.", tip = "Keep the Hush for the breath. It opens for six seconds." },
			{ name = "Two Voices", goal = "duel", foes = { 2 }, hp = 9, dmg = 1.3, kind = "dark_elf_inquisitor", rule = "hushed", say = "Two of them, and one breath between them.", tip = "Hush whoever draws breath, and strike that one." },
			{ name = "The Listening Hall" },
		},
		keeper = {
			{ rule = "hushed", say = "It is going to tell you something. Don't hear the end of it.", tip = "First half: hush it while it draws breath. Then strike." },
			{ rule = "hushed", say = "It has begun to shout.", tip = "Second half: the same. If it gets to the end, it mends and you don't." },
		},
		beats = {
			enter = { { who = BEFORE, line = "They'll tell you how strong they are. They can't help it. That's when you take the word out of their mouth." } },
			boss = { { who = "{boss}", line = "*every door in the hall opens by itself*", tone = "boss" } },
			won = { { who = BEFORE, line = "Listen. No, listen. That's what it was like before anybody gave an order." } },
			lost = { { who = BEFORE, line = "You let it finish. Nobody gets up from the whole sentence." } },
			fled = { { who = BEFORE, line = "You can still hear it from out here, can't you?" } },
		},
	},
	heir_4 = {
		theme = "crypt", title = "The Same Hour Twice", bossName = "The Gravedigger", bossTitle = "It has buried you once already",
		bossKind = "grave_knight", bossScale = 2.3,
		trial = { tier = 3, hp = 1.3, dmg = 2, lead = 3, line = "You lose this one. Then you don't." },
		stages = {
			{ name = "The First Time", goal = "duel", foes = { 1 }, hp = 9, dmg = 1.3, kind = "dwarf_deepking", rule = "undone", say = "It will hit you, and you can't help that. Go back, and strike while it wonders.", tip = "Wait for the blow nobody can dodge. Then go four seconds back: it is open for eight." },
			{ name = "The Second Time", goal = "duel", foes = { 2 }, hp = 7, dmg = 1.3, kind = "ice_elf_warchief", rule = "undone", say = "You have been here before. So have they.", tip = "One Four Seconds opens both." },
			{ name = "An Open Grave" },
		},
		keeper = {
			{ rule = "undone", say = "It has dug this one for you. Let it think it is right.", tip = "First half: take the great blow, go back, strike for eight seconds." },
			{ rule = "undone", say = "It doesn't believe it a second time. It digs faster.", tip = "Second half: the same. Don't waste the way back on a small wound." },
		},
		beats = {
			enter = { { who = BEFORE, line = "I've died in this room. I'd like you to know that it only hurts the first time." } },
			boss = { { who = "{boss}", line = "*it reads your name off a stone, and waits for you to lie down*", tone = "boss" } },
			won = { { who = BEFORE, line = "There's a stone in there with your name on it and no date. Leave it. It's good luck." } },
			lost = { { who = BEFORE, line = "Too late is the only thing you can't take back." } },
			fled = { { who = BEFORE, line = "Wise. I didn't leave, and look at me." } },
		},
	},
	heir_5 = {
		theme = "throne", title = "The Empty Seat", bossName = "The One Before", bossTitle = "They chose this one, too",
		bossKind = "glass_sovereign", bossScale = 1,
		helpers = { "dark_elf_inquisitor", "ice_elf_warchief", "ice_elf_rimesinger" },
		hunter = { class = "mage", sub = "tempest_weaver", tier = 3, name = "The One Before" },
		trial = { tier = 3, hp = 1.3, dmg = 2, lead = 3.4, line = "The last one who sat there wants to see who comes." },
		stages = {
			{ name = "The Petitioners", goal = "duel", foes = { 3 }, hp = 5.5, dmg = 1.3, kind = "dark_elf_inquisitor", rule = "ordered", say = "Nobody here listens to a blade. Tell them to stand still.", tip = "Give the Order, then strike them while they stand." },
			{ name = "The Guard of the Seat", goal = "duel", foes = { 4 }, hp = 4, dmg = 1.3, kind = "dragonkin_knight", rule = "ordered", say = "They were given an order once. Give them a better one.", tip = "All of them at once, then strike. Keep the other four for when it is away." },
			{ name = "The Empty Seat" },
		},
		keeper = {
			{ rule = "ordered", say = "I know all five. Show me yours.", tip = "First: the Order opens them for seven seconds. Keep your strongest moves for it." },
			{ rule = "weak", say = "Good. Now without the big one.", tip = "Second: read them, and strike the pale side." },
			{ rule = "ordered", say = "One of us two gives the last one.", tip = "Last: the Order again. Use everything." },
		},
		beats = {
			enter = { { who = BEFORE, line = "Here we are, then. I've talked to you all this way. Did you never wonder why I can't come out?" } },
			boss = { { who = "{boss}", line = "I was told to sit here until somebody made me stand up.", tone = "boss" } },
			won = { { who = BEFORE, line = "*they stand up, slowly, like somebody who had forgotten how* Don't sit down. That's all I know. Just don't ever sit down." } },
			lost = { { who = BEFORE, line = "Not yet. I'm sorry. I so hoped it was today." } },
			fled = { { who = BEFORE, line = "I'll be here. I'm always here." } },
		},
	},
}
for i = 1, 5 do
	gates["heir_" .. i].heir, gates["heir_" .. i].safe = i, true -- (who falls in one is carried out alive)
	-- (the rooms by name, as every written Gate has them)
	local rooms = {}
	for _, st in gates["heir_" .. i].stages do
		table.insert(rooms, { name = st.name })
	end
	gates["heir_" .. i].rooms = rooms
end

return { gates = gates }
