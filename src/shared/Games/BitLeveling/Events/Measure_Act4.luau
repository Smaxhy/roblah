--[[
	THE CLIMB (BitLeveling, ORIGINAL GAME CONTENT): the cards of the Measure's fourth act, one for each floor and
	the camp half way. Games/BitLeveling/MeasureClimb has the floors. They never come up by themselves (weight 0),
	and nothing deals them while MeasureClimb.LIVE is false.
]]
local function floor(n: number, title: string, text: string, label: string, hint: string, win: any, lose: string, fled: string, stay: any): any
	return {
		id = "tc_go_" .. n, title = title, text = text, art = "night", weight = 0, special = "story", tags = { "gate" },
		choices = {
			{
				label = label, hint = hint, go = true, story = "measure_4_" .. n,
				halls = { "halls_s" }, stageName = "the Measure's own", battle = ({ "measure_weigher", "measure_auditor", "measure_long", "measure_crown", "measure_gatewright" })[n],
				clash = { stat = "strength", foe = "Whoever is on the landing", enemy = "gate_s", coins = 6, base = 80, coinPower = 14, fight = true, fixed = true, boss = true },
				win = win, lose = { log = lose }, fled = { log = fled },
			},
			stay,
		},
	}
end

-- (a floor that is won, again, by itself: from the Hunter record)
local function again(n: number, name: string, hint: string): any
	return {
		id = "tc_again_" .. n, title = "The Stair Is Still There",
		text = "It never went back up. People have their lunch on the bottom step. Warden Seo has a chalk board by it now, with the floors down one side and times down the other. Next to floor " .. n .. " she has left a good deal of room.",
		art = "night", weight = 0, tags = { "gate" },
		choices = {
			{
				label = "Floor " .. n .. ": " .. name, hint = hint .. " Harder than the first time. Alone or with your party.", go = true, story = "measure_4_" .. n .. "r",
				halls = { "halls_s" }, stageName = "the Measure's own", battle = ({ "measure_weigher", "measure_auditor", "measure_long", "measure_crown", "measure_gatewright" })[n],
				clash = { stat = "strength", foe = name, enemy = "gate_s", coins = 6, base = 84, coinPower = 14, fight = true, fixed = true, boss = true },
				win = { willpower = { 1, 2 }, log = "Floor " .. n .. " of the stair, again. The steps have started to wear where you put your feet." },
				lose = { log = "Warden Seo caught you, and didn't say a word about it." }, fled = { log = "You came down before the end. The stair doesn't mind." },
			},
			{ label = "Have your lunch on the bottom step", hint = "It's warm in the sun.", result = { log = "You shared a sandwich with somebody who had no idea who you were. It was a very good sandwich." } },
		},
	}
end

return {
	floor(1, "The Stair",
		"The sky over the plaza opened this evening, the way an eyelid does. A stair came down out of it, white, with a brass edge to every step. Nobody can set foot on it. Their boots just go through. Then somebody noticed that yours don't. Warden Seo looks at your crown, and at the stair, and hands you a lamp.",
		"Climb", "One flight, and the Weigher on the landing, risen. Fall, and Warden Seo catches you.",
		{ setFlags = { "tc_floor_1" }, willpower = { 1, 3 }, log = "You stood on the first landing of the sky with the Weigher in pieces round your feet. The city was a handful of lights down there. The stair went on." },
		"The stair let you go, and Warden Seo caught you. The first landing is still up there.",
		"You came down again backwards, a step at a time, holding on to the rail.",
		{ label = "Look at it from down here tonight", hint = "It isn't going anywhere.", result = { log = "You sat on the curb and counted the steps till you lost count. Half the city was sitting there too." } }),
	floor(2, "The Second Flight",
		"The stair goes on. It's colder up here, and there are books on the steps, thousands of them, every one open at the last page. Somebody is reading out loud, quite far up, and only ever the last line.",
		"Climb on", "The Auditor, risen: only the last blow of a string counts.",
		{ setFlags = { "tc_floor_2" }, intelligence = { 1, 3 }, log = "The Auditor read out your last line, and it was a good one. It shut the book itself." },
		"It read your last line and closed you. Warden Seo caught you, two floors down.",
		"You went down past all those books without looking at one spine.",
		{ label = "Go down for tonight", hint = "The first landing stays yours.", result = { log = "Down is quicker than up. Warden Seo had soup." } }),
	{
		id = "tc_camp",
		title = "The Camp On The Stair",
		text = "Half way up there's a landing with nothing on it but the wind. Somebody carries up a stove, and somebody a kettle. There are three jobs to do before the next flight, and enough night left for one of them.",
		art = "night", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Fill the lamp and trim the wick",
				hint = "It'll be dark further up. Your lamp reaches further.",
				result = { setFlags = { "tc_oil" }, intelligence = { 1, 2 }, log = "You filled it to the brim and cut the wick straight. It lit the whole landing, and a bit of the night." },
			},
			{
				label = "Chalk the soles of your boots",
				hint = "Whatever opens under you up there, you'll feel it sooner.",
				result = { setFlags = { "tc_chalk" }, vitality = { 1, 2 }, log = "White dust on white stone. After that you could feel every join in the steps, and which of them were real." },
			},
			{
				label = "Watch the next landing till it gets light",
				hint = "You'll know how they walk. Short is slower to come after you.",
				result = { setFlags = { "tc_watched" }, willpower = { 1, 2 }, log = "There were two of them up there, a tall one and a small one, walking up and down. They never once met. You started to see why." },
			},
		},
	},
	floor(3, "The Third Flight",
		"The steps are ruled up here, end to end. Two shapes are walking about on the landing above you, one as tall as a mast and one no higher than its knee. Whenever they come near each other, the whole stair hums.",
		"Climb on", "Long and Short. Don't let them stand together.",
		{ setFlags = { "tc_floor_3" }, strength = { 1, 3 }, log = "Long fell one way and Short fell the other. The stair stopped humming." },
		"They stood together, and that was that. Warden Seo caught you.",
		"You left the two of them walking up and down.",
		{ label = "Go back to the camp", hint = "There's tea.", result = { log = "You went back down to the stove. The tall one waved, or measured something." } }),
	floor(4, "The Fourth Flight",
		"There are no stars on this one. Your lamp is the only light there is. On the landing somebody is standing with their back to you, in a coat like yours, with a crown like yours, the way you stand when you think nobody's looking.",
		"Climb on", "The Empty Crown. It has your Ultimate, and it can only be hurt in the light.",
		{ setFlags = { "tc_floor_4" }, charisma = { 1, 3 }, log = "It put its crown down on the stone in front of you. There was nobody in the coat. You stepped over it." },
		"The lamp went out. Warden Seo caught you.",
		"You backed away from it, and it backed away from you.",
		{ label = "Not without more light", hint = "It'll wait. It's you, after all.", result = { log = "You turned round. When you looked back, so had it." } }),
	floor(5, "The Last Flight",
		"Hammering. It gets louder with every step. The stair isn't finished up here: some of it is chalk lines and string. At the top somebody very big is putting an arch together, stone by stone, and through the arch you can see your own street.",
		"Climb to the top", "The Gatewright, who built every Gate there is.",
		{ setFlags = { "tc_floor_5" }, willpower = { 3, 6 }, charisma = { 3, 6 }, log = "The hammering stopped. You'd heard it all your life, you noticed, under everything, and never known what it was. You stood at the top of the stair in the quiet." },
		"It opened one right under you. Warden Seo caught you, at the very bottom.",
		"You climbed down to the sound of somebody building.",
		{ label = "Listen for a while, and go down", hint = "One more floor. It can wait for a night.", result = { log = "It hummed while it worked. It wasn't a bad tune." } }),
	{
		id = "tc_top",
		title = "The Top Step",
		text = "It's quiet up here. Behind the arch the Gatewright never finished there is a door with no handle and no keyhole, only a round hole the size of an eye. Somebody on the other side of it is counting out loud. They aren't counting up.",
		art = "night", weight = 0, once = true, special = "story",
		choices = {
			{
				label = "Look through the hole",
				hint = "It's at just the right height for you.",
				result = { setFlags = { "tc_looked" }, intelligence = { 3, 6 }, log = "You looked through, and something on the other side was looking through as well. Neither of you blinked first. Then you both went away, quite slowly." },
			},
			{
				label = "Hang your lamp on the arch and go home",
				hint = "So that whoever climbs next can see where it goes.",
				result = { setFlags = { "tc_lamp" }, charisma = { 3, 6 }, log = "You can see it from the city, if you know where to look. Children point at it and say it's a new star. Nobody tells them it isn't." },
			},
		},
	},
	again(1, "the Weigher, Risen", "Half the floor turned over."),
	again(2, "the Auditor, Risen", "Only the last blow of a string counts."),
	again(3, "Long and Short", "Never let them stand together."),
	again(4, "the Empty Crown", "One lamp, and your own Ultimate."),
	again(5, "the Gatewright", "Go through its Gates."),
}
