--[[
	KINGS WITHOUT WORLDS (BitLeveling, ORIGINAL GAME CONTENT): the cards of the Measure's third act. Games/
	BitLeveling/MeasureKings says who gets them and when (they never come up by themselves: weight 0), which of
	the four Monarchs it is, and what each choice on the roof does in there.
		tk_roof_<king>    it stands on your roof: trust it, make it pay, send it away
		tk_door           the way in            tk_again   the raid
		tk_piece_<king>   a piece of its crown, given or taken
]]
local function go(story: string, label: string, hint: string, win: any, lose: string, fled: string): any
	return {
		label = label, hint = hint, go = true, story = story,
		halls = { "halls_s", "halls_s", "halls_s" }, stageName = "the Measure's own", battle = "measure_plumb",
		clash = { stat = "strength", foe = "The Plumb Line", enemy = "gate_s", coins = 5, base = 76, coinPower = 14, fight = true, fixed = true, boss = true },
		win = win, lose = { log = lose }, fled = { log = fled },
	}
end

-- the four of them, on a roof and afterwards. t: what the card says; trust, pay, away: { what you say, what comes of it }
local ROOFS = {
	corrow = {
		t = "Eleven at night. A bell rings, softly, right over your kitchen. Corrow is sitting on the edge of your roof with his legs over the street, a crown of bell metal in his lap. 'I didn't come for your city,' he says. 'I came because it's the last one. Mine was finished. So were theirs. It will be yours next, and I know the way back in. Truce?'",
		trust = { "Hold out your hand", "His hand was cold and rang a little when you took it. 'Then we go together,' said Corrow. 'I'll ring when it's time. You'll be the only one who knows what for.' He was gone before the neighbours had their lights on." },
		pay = { "'You broke eleven houses. You owe us.'", "He looked at the street for a long time, house by house. 'Eleven,' he said. 'I counted fourteen.' He put a purse of bell metal down on the tiles. 'I pay what I owe. After that I owe nobody anything. Not you either.'" },
		away = { "'Get off my roof.'", "'That's fair,' said Corrow. He stood up, and every window in the street hummed. 'Then I'll go back alone. If you come after me, come armed. I won't know who you are. I won't ask.'" },
		give = { "The Crown Of Bell Metal", "There's a bell on your windowsill this morning, no bigger than an egg. It's a piece of a crown; you can see where it was broken off. It doesn't ring when you shake it. It rings at eleven at night, once, very softly, and somewhere over the roofs something much bigger answers." },
	},
	isaura = {
		t = "It rains on your roof and nowhere else. When you climb out, Isaura is standing in the middle of it with her spear laid down at her feet. Her mask is on. 'I'm not good at this,' she says. 'My world is finished. Yours is next. It's the last one, so I came here to hide, and I broke things. I would like to stop. Would you?'",
		trust = { "Put your own weapon down next to hers", "You stood in the rain together and neither of you said anything for a while. 'I have never had company in this,' said Isaura. When she went she left one drop hanging in the air over your chimney. 'So you'll know when,' she said." },
		pay = { "'People got hurt. That costs something.'", "'Yes,' said Isaura. She broke a piece off her own sleeve and it turned to clear stones in your hand, a great many of them. 'For the windows. And for the people behind them. I'll fight what did this. I won't be fighting it for you.'" },
		away = { "'Then hide somewhere else.'", "The rain stopped, all at once, half way down. 'There isn't anywhere else,' said Isaura. 'But I see what you mean.' She picked up her spear. 'If you follow me home, don't be kind to me first. It would only make it harder.'" },
		give = { "The Crown Of Clear Glass", "A pane of glass is leaning against your door, as long as a finger, wrapped in a page of an old music book. It's from the top of a crown. When you hold it to the window you can see rain through it, and people with cups in their hands, looking up. It isn't raining outside." },
	},
	marrowen = {
		t = "Something red is growing in your gutter. Marrowen sits on the chimney with her scythe across her knees, looking down at the street like a farmer over a fence. 'Good city,' she says. 'Tall. I had one field, you know. It went to the edge of the sky. They mowed it. One line, and done. This is the last place that isn't. So. Shall we help each other?'",
		trust = { "Offer her a hand down", "She took it, and her grip was like a gate shutting. 'Hard hands,' said Marrowen. 'Good. I'll walk on the left. That's the side I cut from.' In the morning there was a row of red grass along your gutter, neat as a hedge." },
		pay = { "'You owe this city a harvest.'", "Marrowen laughed so loudly that a dog started up three streets away. 'I do!' she said, and shook out her coat, and what fell out of it bought the street a new roof. 'There. Now I'm even, and I'll go and cut what cut me. Don't stand in the way.'" },
		away = { "'You're a weed. Out.'", "'Ha,' said Marrowen, quite softly. She pulled the red grass out of your gutter by the roots, all of it, and put it in her pocket. 'I'll be at home, then, in the white. You know how it is with weeds. You have to come and get them yourself.'" },
		give = { "The Crown Of Red Thorn", "One thorn, as long as your thumb, stuck in the wood of your door just under the handle. It's off a crown. You put it in a glass of water without thinking about it. By the evening it had a leaf. By the end of the week the whole windowsill was red, and it smelled of hay." },
	},
	saverne = {
		t = "The drainpipe is running upwards. At the top of it stands Saverne in green bronze, dripping, with his anchor set down so gently that not one tile has cracked. 'My sea is gone,' he says. 'All of it. In one line. I've looked for another, and there's only this one left, and the thing that took mine is on its way here. I don't ask twice. Truce.'",
		trust = { "'Come in out of the wet.'", "It took him a moment. Then something under the bronze made a sound like a harbor at night, and you understood that he was laughing. 'I'll take you there,' said Saverne. 'You'll be dry the whole way. That's the worst part of it.'" },
		pay = { "'You flooded half the lower town.'", "'I did,' said Saverne. He turned out one gauntlet over your roof: water, a crab, and more old coins than you could count. 'That's a ship's worth. I was keeping it. Now we are level, and what I do down there I do for my own.'" },
		away = { "'Go back to the bottom.'", "'There is no bottom,' said Saverne. 'That's what I came to tell you.' He lifted the anchor onto his shoulder. The drainpipe ran the right way again. 'I'll be where it was. Come down if you like. Hold your breath, from habit.'" },
		give = { "The Crown Of Green Bronze", "There's a wet ring on your kitchen table and in the middle of it a spike of green bronze, off a crown. It's always a little damp. If you put it to your ear you'd expect the sea, and you'd be right, but there's somebody whistling in it too, a long way out, on his way home." },
	},
}
local ROOF_TITLE = { corrow = "A Bell Over The Kitchen", isaura = "Rain On One Roof", marrowen = "Red Grass In The Gutter", saverne = "The Drain Runs Upwards" }
local TAKE = {
	corrow = { "Hang it over the front door", "Leave it on the sill, facing out", "It rings when somebody you love is nearly home. Nobody asked it to.", "In the evenings, now, the whole street goes quiet at eleven to hear it. Nobody could tell you who started that." },
	isaura = { "Set it in the kitchen window", "Give it to the children to look through", "When the sun is low there is one blue square on your table. You've started putting your cup in it.", "They came back an hour later and said they had waved, and somebody in there had waved back." },
	marrowen = { "Plant it by the gate", "Pin it to your coat", "Nobody has been able to mow within a yard of it since. You told them not to try.", "People step out of your way without knowing why. Dogs don't. Dogs like it." },
	saverne = { "Put it in the fish tank", "Carry it in your pocket", "The fish swim in a circle around it, all in one direction, twice a day. You checked. It's the tide.", "Your pocket is always a little wet. You've stopped minding. You haven't been thirsty once." },
}

local cards: { any } = {}
for _, id in { "corrow", "isaura", "marrowen", "saverne" } do
	local r = ROOFS[id]
	local with = "tk_with_" .. id
	table.insert(cards, {
		id = "tk_roof_" .. id,
		title = ROOF_TITLE[id],
		text = r.t,
		art = "rooftop", weight = 0, once = true, special = "story", tags = { "gate" },
		choices = {
			{ label = r.trust[1], hint = "Trust. It fights beside you in there, all the way.", result = { setFlags = { "tk_trust", with }, charisma = { 2, 4 }, log = r.trust[2] } },
			{ label = r.pay[1], hint = "It pays, and owes you nothing: at the end it fights the Measure on its own, whoever is standing there.", result = { setFlags = { "tk_pay", with }, money = { 400, 600 }, log = r.pay[2] } },
			{ label = r.away[1], hint = "No truce. You'll meet it in there, in the third hall.", result = { setFlags = { "tk_away", with }, willpower = { 2, 4 }, log = r.away[2] } },
		},
	})
	table.insert(cards, {
		id = "tk_piece_" .. id,
		title = r.give[1],
		text = r.give[2],
		art = "home", weight = 0, once = true, special = "story",
		choices = {
			{ label = TAKE[id][1], hint = "It'll know it's somewhere.", result = { setFlags = { "tk_piece_home" }, charisma = { 3, 6 }, log = TAKE[id][3] } },
			{ label = TAKE[id][2], hint = "It was never meant for a drawer.", result = { setFlags = { "tk_piece_out" }, willpower = { 3, 6 }, log = TAKE[id][4] } },
		},
	})
end
table.insert(cards, {
	id = "tk_door",
	title = "A Door With Nothing Behind It",
	text = "Your roof has a door on it. It stands by itself between the chimney and the washing, and through it everything is white: the ground, the sky, all of it, with one thin line across. Warden Seo has walked round it twice. 'There's no back to it,' she says. 'And something in there is hanging straight down. I don't mean from anything.'",
	art = "rooftop", weight = 0, special = "story", tags = { "gate" },
	choices = {
		go("measure_3", "Step through", "Three halls of a world that was finished, and what finished it. Your party can come. Fall, and Warden Seo pulls you out.",
			{ setFlags = { "tk_plumbed" }, strength = { 1, 3 }, charisma = { 3, 6 }, log = "The Plumb Line leaned. Only a little, and only once, and that was the end of it. Behind you somebody was standing in a field that had been a floor that morning." },
			"The Plumb Line came down where you stood, and Warden Seo pulled you out by the sleeve.",
			"You stepped back onto your own roof. It had never looked so crooked, or so good."),
		{ label = "Shut the door for tonight", hint = "It's in your Hunter record whenever you want it.", result = { log = "You hung a towel over it, so nobody would walk in by accident. It was still white behind the towel." } },
	},
})
table.insert(cards, {
	id = "tk_again",
	title = "It Hangs Straight Again",
	text = "The door is back on the roof, and what is behind it isn't the world it was last time. There were four of them, and the Measure finished every one. Warden Seo has brought a level, a little brass one, and holds it against the frame. 'Dead straight,' she says. 'I can't stand that. Go and bend something.'",
	art = "rooftop", weight = 0, tags = { "gate" },
	choices = {
		go("measure_3r", "Go in", "The raid: harder than the first time, and each hour another of the four worlds. Win, and your piece of the Plumb Line gets a star, up to five.",
			{ strength = { 1, 2 }, log = "The Plumb Line had been hung up again with great care. You left it leaning." },
			"It came straight down, and it didn't miss. Warden Seo pulled you out.",
			"You left the Plumb Line hanging over an empty floor."),
		{ label = "Leave it hanging", hint = "That's all it does.", result = { log = "You and Warden Seo turned the level over and over until the bubble sat somewhere else." } },
	},
})
return cards
