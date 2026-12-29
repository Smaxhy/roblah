--[[
	NOBODY AT HOME (BitLeveling, ORIGINAL GAME CONTENT): the other road. No plate kept warm; more
	time, a harder arm, and people who aren't family yet. {take} = somebody who becomes as good as
	(kind "guardian"): Family.apply.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
-- (nobody else has a key: a cold home with somebody in it is another story)
local function EMPTY(life: any, _: any, api: any): boolean
	return api.housemate(life) == nil
end

return {
	card("fy_contact", { mood = { "alone" }, age = { 16, 60 }, w = 9, special = "turn" }, "office", "In Case Of Emergency", "There's one line left on the form. 'Person to ring in an emergency.' The man at the desk has his stamp ready. You've left that line empty on every form since you were small. 'It doesn't have to be family,' he says, to the stamp.", {
		{ "Write down the caretaker", "You told him that evening, by the bins. He took his hat off. By Friday he'd bought a telephone.", { take = "who looks after your building", sanity = 4 }, nil, "somebody who'd come" },
		{ "Write your own number", "'So if something happens to you,' said the man, 'we ring you.' 'I'd want to know,' you said. He stamped it.", { willpower = 4 } },
		{ "'Who's on yours?'", "It took him a while. His was empty too. You wrote each other down. He sends a card every New Year. 'Still fine,' it says. 'You?'", { charisma = 2, sanity = 3, addRelation = { kind = "friend", bond = 58, age = { 34, 58 } } } },
	}),
	card("fy_new_year", { mood = { "cold", "alone" }, age = { 17, 70 }, w = 7, want = EMPTY }, "night", "The Pot Was Big Enough", "It's New Year's Eve. You've cooked for one, and it's gone well. Then there's a knock. It's the night shift from the depot: three porters, a driver, and a woman with a drill. 'Our heater's broken,' she says. 'And you've got a light on.' They've brought a pot. It's a very big pot.", {
		{ "Let them in", "At midnight they all said what they were glad of. You said, 'The pot.' They've kept you a chair at the depot ever since. It's got a cushion.", { sanity = 6, charisma = 1, take = "who runs the night shift" } },
		{ "Lend them your heater", "They stood in the door, all five of them. 'Won't you be cold?' You said that you'd be fine. The heater came back with a fresh coat of paint, and a flower on it.", { willpower = 2, home = 3 } },
		{ "'I've got people coming.'", "'Ah,' said the woman with the drill. She looked at the one plate. 'Good,' she said, very kindly. You heard them singing on the stairs, all the way down.", { willpower = 3, sanity = -3 } },
	}),
	card("fy_spare_key", { mood = { "alone" }, age = { 18, 70 }, w = 6 }, "street", "Eleven Hooks", "You've locked yourself out. In your socks. The caretaker takes you down to his room. There's a board with eleven hooks, and a key on each. Yours says NOBODY, in pencil. 'It says who I give it to if you're not back in three days,' he says. 'I'm out of rubber.'", {
		{ "'Put your own name.'", "He wrote it very slowly. Then he found a cup, and washed it, and asked how you took your tea, now that he'd need to know.", { take = "who has your spare key", sanity = 3 } },
		{ "Rub it out yourself", "You did it with your thumb. The hook's got nothing on it now but the key. You like it better. So does he.", { willpower = 3 } },
		{ "Look at the other ten", "Number four says HER SISTER. Number nine says THE DOG. You know everybody in the building now, a bit, from the outside.", { intelligence = 2, charisma = 1 } },
	}),
	card("fy_half_year", { mood = { "alone", "cold" }, age = { 18, 50 }, notFlags = { "fy_went" }, w = 5, special = "turn", want = EMPTY }, "bus", "Nobody To Ask", "A woman in a long coat needs somebody for half a year, a long way off, starting tonight. 'You'll want to ask at home first,' she says. You think about it. The plant's plastic. The milk's nearly finished. 'No,' you say. 'I don't have to ask anybody.' It sounds different, out loud.", {
		{ "Go. Tonight", "You learned to mend a boat, and two songs, and how to sleep anywhere. When you got back there was one letter on the mat. It was for next door.", { strength = 3, willpower = 3, agility = 2, money = 4, time = -1, setFlags = { "fy_went" } }, nil, "half a year of your life" },
		{ "'Give me till tomorrow.'", "You spent the night working out who you'd have asked. There was a name, in the end. You rang it. It was four in the morning. It was picked up.", { sanity = 5, charisma = 2, home = 4 } },
	}),
	-- a home with eleven children in it
	card("fy_home_list", { mood = { "alone" }, age = { 7, 15 }, w = 12 }, "home", "The List On The Kitchen Wall", "At the home there's a list on the kitchen wall: who likes what on their birthday. It goes back forty years. Some of those people are grandparents now. Next to your name it says '?'. Cook is standing there with a pencil. 'I've been waiting for you to say,' says Cook.", {
		{ "Say it", "It took two eggs, and it was a bit burnt on one side. You had it every year. It's still up there, with your name, in case.", { sanity = 5, charisma = 1, take = "who cooks at the home" } },
		{ "'What did the first one have?'", "'Toast,' said Cook. 'With the crusts off. He's a judge.' You had toast. It's good luck, or it's toast.", { intelligence = 2, sanity = 2 } },
		{ "'I don't mind. Anything.'", "Cook wrote that down too: 'Doesn't mind.' On your birthday there was one of everything, very small, on a very big plate.", { willpower = 2, sanity = 3 } },
	}),
}
