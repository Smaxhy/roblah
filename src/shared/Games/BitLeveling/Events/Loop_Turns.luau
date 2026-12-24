--[[
	THREE TURNS IN A LIFE (BitLeveling, ORIGINAL GAME CONTENT; LifeLoops.luau deals them): at
	about 35, 50 and 65 a life is asked what it's been for, by something that happens, and the
	answer stays: it changes what comes first, what the last years have in them, and what is said
	at the end (LifeLoops.TURNS). Nobody's story is ended by one, and there's no wrong answer.
	First is which way the life had leaned (LifeLoops.lean).
]]
local K = require(script.Parent.Parent:WaitForChild("LifeLoopsKit"))
local function turn(id: string, at: number, when: any, title: string, art: string, text: string, choices: { any }): any
	when.age = { at, at + 6 }
	when.notFlags = { "ll_turned_" .. at }
	for _, c in choices do
		c[3].setFlags = c[3].setFlags or {}
		table.insert(c[3].setFlags, "ll_turned_" .. at)
	end
	return K.card(id, "turn", when, art, title, text, choices)
end

return {
	-- ── thirty-five: the same week, twice ──
	turn("llt_35_work", 35, { lean = "work" }, "The Photograph In The Paper", "office", "It's a good photograph. It's you, at work, doing the thing you do. {llKin} has cut it out. 'You look tired,' says {llKin}. Then you see it. There's a clock behind you in the picture. It says ten past nine. It was somebody's birthday, that night. It was yours.", {
		{ "Go home at five, from now on", "They managed without you after five. It hurt a bit, how well they managed. You've been to every birthday since.", { home = 16, work = -9, act = "first home", setFlags = { "llt_came_home" } } },
		{ "This is who I am, then", "You put it on the wall at work. You've had a cake sent up on the day, every year since. You always cut it at ten past nine.", { work = 14, name = 4, home = -6, act = "first work", setFlags = { "llt_all_in" } } },
		{ "Leave. Start your own.", "One room, one phone, and a sign that you painted yourself. The first year you ate rice. The second year, you hired somebody who had been you.", { act = "own", means = -2, body = -6, setFlags = { "llt_own" } } },
	}),
	turn("llt_35_home", 35, { lean = "home" }, "What You Might Have Been", "street", "You meet somebody from school. They're famous for something now. They're kind, and they remember you. 'You were the clever one,' they say. 'We all thought that you'd...' and then they stop. You've got a bag of onions, and there's somebody waiting for them.", {
		{ "'I still might.'", "You said it to be funny. You were up all night. You put your name down for something in the morning, with onions on your hands.", { intelligence = 3, act = "first craft", home = -5, setFlags = { "llt_began" } } },
		{ "'I did. It's this.'", "They looked at the onions, and at your face. They walked home with you, and stayed for supper, and didn't want to go.", { home = 14, charisma = 1, work = -4, act = "first home", setFlags = { "llt_this" } } },
	}),
	turn("llt_35_hunt", 35, { hunter = true, prio = 2 }, "The Empty Chair At The Table", "home", "You've come in late from a Gate, with ash all down your sleeve. There's supper under a plate. There's a drawing next to it, by the smallest cousin: the whole family, holding hands. You're in it. You've been drawn on a separate piece of paper and stuck on.{nc}", {
		{ "Fewer Gates. More suppers.", "They get other people, for some of them. You're in the next drawing. You're a bit too big, and you're holding a fish.", { home = 18, name = -7, act = "first home", setFlags = { "llt_came_home" } } },
		{ "Go on. Somebody has to.", "You kept the drawing in your coat. It's been in forty Gates. It's got teeth marks on it.", { name = 9, strength = 2, willpower = 2, home = -5, setFlags = { "llt_all_in" } } },
		{ "Bring the table to the Gate", "It's a tent, by the tape, with a stove in it. It began with {llKin} and a pot. There's one at every Gate in the city now. Nobody goes in hungry.", { home = 10, luck = 2, means = -1.5, page = "You put a kitchen at the tape.", setFlags = { "llt_kitchen" } } },
	}),
	turn("llt_35_any", 35, {}, "The Boat Called ENOUGH", "market", "There's a boat for sale. It's small, and it's green, and it's called ENOUGH. The man would swap it for about what you've got. You can't sail. It's Tuesday. Your whole life is over there, on the other side of the road, waiting for the lights to change.", {
		{ "Buy the boat", "You sank it twice, both times quite near the edge. You've met more people by sinking than you ever did by staying dry.", { means = -2, body = 10, luck = 3, work = -6, act = "first body", setFlags = { "llt_boat" } } },
		{ "Ask why it's called that", "He told you. It took all afternoon. You crossed back over the road with nothing in your hands, and you've never been in a hurry since.", { willpower = 3, home = 6, act = "first home", setFlags = { "llt_this" } } },
		{ "Cross the road. You've got a bus.", "You think about it, on Tuesdays. You got the next post, and the one after. You named your office cat Enough.", { work = 10, means = 0.6, act = "first work", setFlags = { "llt_all_in" } } },
	}),

	-- ── fifty: something breaks ──
	turn("llt_50_street", 50, {}, "The Night Your Street Went", "gate_street", "It wasn't a big one. It opened in the laundry, and it was shut by morning. But there's no laundry now, and no noodle shop, and there's thirty families standing in the road in blankets. It's very quiet. Slowly, one after another, they all start looking at you.", {
		{ "'Right. Everybody to mine.'", "You had thirty families in four rooms. You had a rota. It took two years to build the street back, and you knew the name of every brick.", { home = 12, name = 8, means = -2, body = -6, setFlags = { "llt_street" }, page = "You put the street back." } },
		{ "Get them all somewhere better, and close it", "It took everything you'd ever learned, and every person who'd ever owed you one. There's thirty front doors, all over the city, with a photo of the old street in the hall.", { name = 5, work = -6, time = -1, setFlags = { "llt_doors" }, page = "You found thirty families thirty front doors." } },
		{ "'I'm only one person.'", "You were. You gave them all your blankets. Somebody else stood on the wall and shouted. It was the quiet lad from the tyre shop. You held the wall steady.", { body = 5, charisma = 1, money = -3, setFlags = { "llt_wall" } } },
	}),
	turn("llt_50_boss", 50, { job = { "any" }, prio = 1 }, "They Want To Cut The Alarm", "office", "It's costing too much, the night alarm. Nobody's needed it for four years. They'd like you to sign. It's just the one signature. You're fifty years old, and this is what it was all for: this chair, this pen. There's a cleaner in the doorway, listening.", {
		{ "Sign, and pay for it yourself", "It's the most expensive bell in the city, and it's yours. Nobody knows. You hear them test it on Mondays, and you turn over, and go back to sleep.", { means = -2.5, work = 4, luck = 3, setFlags = { "llt_bell" } } },
		{ "Don't sign. Lose the chair.", "You carried your own box down. The cleaner carried the plant. In the winter the alarm went, at four in the morning, and got two hundred people out of bed. The cleaner rang to tell you.", { act = "quit", name = 10, willpower = 4, page = "You lost your chair over an alarm. It rang.", setFlags = { "llt_alarm" } } },
		{ "Sign", "You got a bigger chair. Nothing's happened. Nothing has happened for years. You're always awake at four.", { means = 2, work = 9, body = -9, setFlags = { "llt_signed" } } },
	}),
	turn("llt_50_hunt", 50, { hunter = true, prio = 2 }, "The One You Can't Lift", "hunter_office", "You dropped it. It's only the practice blade, the one by the door, and you dropped it, in front of the whole team. It went right on ringing. Nobody laughed. That was the worst thing: how quickly nobody laughed. The youngest one picked it up, and held it out to you, handle first.{nc}", {
		{ "'You keep hold of that.'", "You run the yard now. They're the best team in the district, and they all stand the way that you used to. You hear it ringing, sometimes. It's a good noise.", { name = 6, home = 9, strength = -2, charisma = 2, setFlags = { "llt_yard" }, page = "You handed the practice blade to the youngest one." } },
		{ "Take it back. Train twice as hard.", "You were up at five every day for a year. You're not faster. You're just never, ever in the wrong place.", { willpower = 4, body = -5, strength = 2, name = 4, home = -5, setFlags = { "llt_still" } } },
	}),
	turn("llt_50_kid", 50, { kid = { 16, 30 } }, "It Was {llKid} On The Line", "night", "It's four in the morning. 'I'm fine,' says {llKid}, which means the other thing. They've done something. It's bad. It isn't the worst. They'll lose everything if it comes out, and somebody else will if it doesn't. 'I just wanted to hear you,' says {llKid}.", {
		{ "'I'm coming. We'll tell them together.'", "You drove all night. They lost the job, the flat and the friends. They kept the kettle, and you. They'll tell you now it was the best thing you ever did. It took them six years.", { kid = 18, body = -6, means = -1, setFlags = { "llt_together" } } },
		{ "'I'll say it was me.'", "You knew as you said it that it was wrong. You'd do it again before the phone was down. They've never been able to look at you for very long.", { kid = -8, trouble = 30, name = -9, setFlags = { "llt_took_it" }, home = -4 } },
		{ "'What do you think you should do?'", "There was a long, long quiet. 'I know what I should do,' said {llKid}. 'I just wanted to hear you.' It's what they did.", { kid = 9, willpower = 1, body = -3, setFlags = { "llt_asked" } } },
	}),

	-- ── sixty-five: what's left on the table ──
	turn("llt_65_offer", 65, {}, "The Last Good Offer", "hall", "They want to write it down. All of it: the winter, the Gates, you. There's a young woman with a machine, and she's got a year. Or the city's asked if you'd sit on the council, and shout. Or you could just go home. You've been going to go home for forty years.", {
		{ "Tell it. All of it.", "It's a fat book. It's got a coffee ring on the front, because she used your copy for the photo. Children do it at school, and draw you wrong.", { name = 9, intelligence = 2, home = -4, setFlags = { "llt_book" }, page = "You told it all, to a girl with a machine." } },
		{ "Sit on the council, and shout", "You've been thrown out of nine meetings. There's a shelter in every school, and a bench at every stop. You're banned from the biscuit table.", { name = 5, luck = 3, body = -7, setFlags = { "llt_council" }, page = "You shouted until every school had a shelter." } },
		{ "Go home", "You put the kettle on. You sat down. It was a Wednesday. It went on being Wednesday, in the best way, for years.", { home = 18, body = 8, name = -6, act = "first home", setFlags = { "llt_kettle" } } },
	}),
	turn("llt_65_gate", 65, { hunter = true, prio = 1 }, "One More Door", "underpass", "There's a small one in the underpass. It's an E. It's nothing. The team's an hour off, and there's a boy in there, after his ball. You've got a stick, and a bad hip, and forty years. You haven't been through one since you gave it up. It hums at you like a friend's kitchen.{nc}", {
		{ "Go and get the ball", "Eleven minutes. You came out with the boy, the ball, and no stick. 'You're OLD,' he said. The team stood along both sides of the road, and nobody had told them to.", { name = 14, body = -12, luck = 2, setFlags = { "llt_last_door" }, page = "You went back in once, with a stick, for a boy's ball." } },
		{ "Talk him out from here", "You sat down on the kerb, and put your face near it, and told him which way was warm. It took an hour. He walked out holding your voice like a rope.", { charisma = 3, willpower = 2, home = 3, body = -2, setFlags = { "llt_voice" }, page = "You talked a boy out of a Gate from the kerb." } },
	}),
	turn("llt_65_rich", 65, { rich = 10, prio = 1 }, "The Man With The Two Pens", "office", "It's a lot of money. He's laid it out in two piles, on paper, with two pens. One pile's a tower with your name down the side of it. The other's got no name on. It's four thousand beds, and it'd need to be all of it. 'People do usually like the tower,' he says.", {
		{ "The beds. All of it.", "You had to borrow your bus fare home. There's a hospital with no name on it. On the third floor there's a nurse who knows, and she always calls you 'sir', or 'ma'am', or 'trouble'.", { means = -9, luck = 5, home = 8, setFlags = { "llt_beds" }, page = "You gave it all away, and borrowed the bus fare." } },
		{ "The tower", "It's a very good tower. You can see it from the sea. Pigeons love it. People meet each other under your name.", { means = -5, name = 16, setFlags = { "llt_tower" }, home = -3 } },
		{ "Leave it to the family", "They had one good argument, and one bad one. Then there was a big house by the water with everybody in it, every summer, and a chair that's yours.", { home = 13, means = -4, setFlags = { "llt_house" } } },
	}),
}
