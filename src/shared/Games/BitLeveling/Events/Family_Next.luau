--[[
	THE FAMILY, AND THE LIFE AFTER YOURS (BitLeveling, ORIGINAL GAME CONTENT): what's told about you,
	a little wrong; the name people know; a box in the attic, or on a market stall; somebody you
	carried once. For an heir (Family.inherit, life.fam.before) and for a new life (life.fam.left).
	{famWas} is who that was, {famDid} what's told about them, {famThing} what they left.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local OLD = { "mother", "father", "parent", "guardian", "grandparent" }
local GROWN = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }

local function heir(life: any): any?
	return if type(life.fam) == "table" and type(life.fam.before) == "table" then life.fam.before else nil
end
local function left(life: any, same: boolean): boolean
	local l = life.fam and life.fam.left
	return type(l) == "table" and heir(life) == nil and (l.last == life.last) == same
end

return {
	K.card("fy_told_wrong", { kinds = GROWN, their = { 14, 120 }, age = { 7, 60 }, w = 14, special = "family", want = function(life)
		return heir(life) ~= nil or left(life, true)
	end }, "home", "Told Wrong", "{fy} is telling the one about {famWas} again. You know it by heart: {famWas} {famDid}. Tonight there's a boat in it. There has never been a boat in it. {fy} looks at you over the top of the boat, and waits to see if you'll say so.", {
		{ "'There wasn't a boat.'", "'You weren't there,' said {fy}. You'd been told by somebody who was. You told it again, the right way round, and halfway through {fy} went and found a pen.", { willpower = 1, name = 4, mem = "You tell the old story the right way now." } },
		{ "Ask what kind of boat", "A small red one, with a name. By the end of the evening the two of you had been in it.", { home = 6, bond = 6 } },
		{ "Write it down, boat and all", "It went in the notebook between a bus timetable and a recipe. In fifty years it'll be true.", { intelligence = 2, bond = 2 } },
	}),
	K.card("fy_any_relation", { age = { 12, 45 }, w = 12, flags = { "licensed" }, want = function(life)
		local b = heir(life) or (if left(life, true) then life.fam.left else nil)
		return b ~= nil and (b.rank or 0) >= 3
	end }, "office", "Any Relation?", "The clerk types in your name, and stops typing. 'Any relation?' Behind you the queue goes quiet, the way queues do. There's a photograph of {famWas} by the lift. Somebody has put a plant under it, and somebody waters it.", {
		{ "'Yes.'", "They let you go to the front. Everybody in the room watched how you walked. You've been walking like that ever since, and it's hard on the knees.", { name = 10, sanity = -3 }, nil, "People know the name" },
		{ "'It's a common name.'", "'It isn't,' said the clerk, and gave you the form. You filled it in like anybody. It was the best ten minutes of the week.", { luck = 1, sanity = 4, name = -2 }, nil, "Nobody's child, for once" },
		{ "'Did you get your pen back?'", "The clerk stared. Then the clerk opened a drawer, and there was an empty box in it, with '{famWas} HAS THIS' on the lid. The whole queue laughed. By Friday it was your story, not theirs.", { charisma = 2, name = 5 }, { min = { charisma = 35 } } },
	}),
	K.card("fy_attic", { kinds = { "mother", "father", "parent", "guardian", "grandparent" }, age = { 6, 14 }, w = 14, special = "family", want = function(life)
		return left(life, true)
	end }, "home", "Somebody Nosy", "In the attic, behind the good suitcase, there's a box with your name on it. It's your last name. The first name isn't yours: {famWas}. {fy} has stopped on the ladder and isn't coming any higher. 'Go on,' says {fy}. 'It's been waiting for somebody nosy.'", {
		{ "Open it", "Newspaper, and newspaper, and then {famThing}. 'So that's where that went,' said {fy}, and sat down on the ladder, and was there a good while.", { keep = "left" } },
		{ "Ask who {famWas} was first", "'{famWas} {famDid},' said {fy}. It took till it was dark. You opened the box last of all, and by then you knew whose it was.", { keep = "left", bond = 3 } },
		{ "Put it back for the next one", "You wrote your name under the other one, smaller, and pushed the suitcase in front. Somebody nosy will be along.", { willpower = 2, luck = 2 } },
	}),
	K.card("fy_market_box", { age = { 14, 44 }, w = 12, want = function(life)
		return left(life, false)
	end }, "market", "Everything In It", "The man on the market won't say what's in the box, only what he wants for it. There's a name on the side in black pen: {famWas} {famLast}. You've never heard it before in your life. It's odd. You'd know that handwriting anywhere.", {
		{ "Pay the man", "A scarf, a bus pass and {famThing}. The scarf fitted. When you put the coat back you knew which pocket the bus pass went in.", { keep = "left", means = -0.3 } },
		{ "Read the list on top", "It said: milk, boots, ring home. You didn't buy the box. You rang home.", { home = 5, all = 3 } },
		{ "'Who was that, then?'", "'{famWas} {famDid},' said the man, and then he looked at you for a bit too long, and gave you a bag of plums, and wouldn't be paid for them.", { intelligence = 1, luck = 3 } },
	}),
	K.card("fy_eleven_floors", { age = { 16, 60 }, w = 10, want = function(life)
		local b = heir(life)
		return b ~= nil and (b.n or 0) >= 5
	end }, "hall", "Eleven Floors", "There's a woman on the stairs with a pie. 'You won't know me,' she says. '{famWas} carried me down eleven floors. I was four, and I was sick on the coat.' She holds out the pie. 'I've been learning to make one ever since. This is the first I'm not ashamed of.'", {
		{ "Ask her in", "She stayed till the pie was gone, and came back on Thursday with another. By the winter nobody could remember that she wasn't a relation.", { take = "who was carried down eleven floors", home = 4 }, nil, "Somebody new at the table" },
		{ "Show her the coat", "The mark was still on it. She held it by both shoulders, the way you'd hold a person. Then she gave it back. 'It'll want to be going out,' she said.", { willpower = 2, name = 3 } },
		{ "'It was never mentioned.'", "'No,' she said. 'I heard that. I heard there were too many of us to mention.' You ate it on the stairs, out of the dish, the two of you. It was a very good pie.", { sanity = 6, charisma = 1 } },
	}),
	K.card("fy_unsent", { age = { 14, 60 }, w = 14, special = "turn", want = function(life)
		local b = heir(life)
		return b ~= nil and b.raised == false
	end }, "night", "Did You Take A Coat", "You get {famWas}'s old phone to switch on. There are forty-one messages in it, all to you, and none of them were ever sent. You read the last one. It says: 'Did you take a coat'. You read the one before it. It says: 'Did you take a coat'.", {
		{ "Send one", "Your own phone buzzed on the table. You let it lie there for an hour. Then you answered it. 'Yes,' you wrote. 'The green one.'", { sanity = 7, willpower = 1, home = 3 } },
		{ "Shut it in the drawer", "You shut the drawer, put your coat on, and went for a very long walk in it.", { willpower = 3, sanity = -3 } },
		{ "Ask somebody else the same thing", "You rang, and didn't say why. 'Have you got a coat on?' There was a silence. 'Yes,' they said. 'Have you?'", { all = 6, sanity = 3 } },
	}),
}
