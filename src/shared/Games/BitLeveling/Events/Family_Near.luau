--[[
	THE FAMILY, AND WHAT COMES HOME WITH YOU (BitLeveling, ORIGINAL GAME CONTENT): the danger, and
	how they live next door to it. The day after a Gate you left breaks near one of them is the
	Fallout cards' (Events/Fallout_Break); these are the ordinary days on either side of it.
]]
local K = require(script.Parent.Parent:WaitForChild("FamilyKit"))
local card = K.card
local OLD = { "mother", "father", "parent", "guardian", "grandparent" }
local GROWN = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }

local function raids(life: any): number
	return life.gw and life.gw.counts and life.gw.counts.raids or 0
end

return {
	card("fy_elbows", { kinds = GROWN, their = { 14, 92 }, age = { 16, 65 }, near = true, flags = { "licensed" }, w = 8, want = function(life)
		return raids(life) >= 3
	end }, "home", "Too Many Elbows", "Something has followed you home from the Gate. It's in the kitchen. It's about as big as a cat, it's wet, and it has too many elbows. {fy} has given it a saucer of milk and a cushion. 'It was at the door,' says {fy}. 'It looked as if it was with you.'", {
		{ "Carry it back to the Gate", "It held on to your collar the whole way. At the tape it looked at you, with all of them, and went in. In the morning there was a very small fish on your mat.", { luck = 3, bond = 3, mem = "You carried it all the way back." } },
		{ "Ring the Association", "Six people came with a steel box. It went in by itself, turned round twice, and lay down. {fy} made them take the cushion as well.", { work = 5, money = 3, bond = -3, mem = "You had it taken away in a box, with the cushion." } },
		{ "One night. In the bath", "By morning it had eaten the soap, the sponge and the plug, and gone. The bath's never been so clean. On Fridays {fy} leaves the window open a bit.", { bond = 8, home = 3, trouble = 3, mem = "You let it stay in the bath for one night." } },
	}),
	card("fy_good_shelf", { kinds = { "mother", "father", "parent", "guardian", "grandparent", "partner" }, their = { 20, 92 }, age = { 16, 65 }, near = true, flags = { "licensed" }, w = 7, want = function(life)
		return raids(life) >= 5
	end }, "home", "The Good Shelf", "You've brought home the skull of the thing that nearly had you. It's got four horns, and it's magnificent. You've put it on the good shelf. {fy} is standing in front of it with a duster. {fy} moves it a hand's width to the left. 'It wants a cloth under it,' says {fy}.", {
		{ "Find it a cloth", "It has a cloth and a candle, and at New Year a paper hat. Visitors talk to it. It's got a name now. Nobody asked you.", { home = 6, name = 2, bond = 4, mem = "You found a cloth for the skull." } },
		{ "'It nearly HAD me.'", "The duster stopped. 'Which side?' said {fy}. You showed {fy} which side. The skull has been facing the wall ever since.", { bond = 10, sanity = 2, home = -2, mem = "You showed them which side." } },
		{ "Put it in the cellar", "You both sleep better. You go down there now and then, in your socks, and tell it 'Ha.'", { sanity = 4, willpower = 1, mem = "The skull's in the cellar. They know you go down." } },
	}),
	card("fy_jar_lid", { kinds = { "child", "sibling" }, their = { 10, 16 }, age = { 16, 60 }, near = true, flags = { "licensed" }, w = 9, want = function(life, r)
		return raids(life) >= 3 and life.age > (r.age or 0) and (r.rank or 0) == 0
	end }, "gate_street", "A Badge Made Of A Lid", "You're at the tape with your boots on. Somebody small ducks under it, in your old coat, wearing a badge made out of the lid of a jar. 'I'm with them,' says {fy} to the warden, and points at you. The warden looks at you. There's a queue.", {
		{ "'With me. As far as this tape.'", "{fy} held the stopwatch, the flask and the whole length of the tape. 'Nineteen minutes,' said {fy} when you came out, very calmly, and then was sick in a bush.", { bond = 9, name = 2, sanity = -1, mem = "You let them hold the stopwatch." } },
		{ "Pin the badge inside your coat", "'It works better in here,' you said. {fy} didn't speak to you for a week, and checked every morning that it was still there. It's still there.", { bond = 2, vitality = 2, mem = "You wear a jar lid on the inside of your coat." } },
		{ "Miss this one. Walk {fy} home", "Somebody else went in, and it went all right. The walk took two hours. {fy} wanted to know what every single thing on your belt is for.", { work = -6, bond = 13, mem = "You missed a Gate, and walked them home." } },
	}),
	card("fy_fourth_cup", { kinds = GROWN, their = { 20, 92 }, age = { 18, 65 }, near = true, flags = { "licensed" }, w = 7, special = "turn", want = function(life)
		return raids(life) >= 6
	end }, "hall", "A Fourth Cup", "There are two people on your doorstep, and {fy} is between them with a tray. The woman has brought flowers. You got her boy out. The man hasn't brought anything. You didn't get his. They came on the same bus, and they've only just found out. {fy} has poured three cups, and gone back for a fourth.", {
		{ "Sit down next to him", "Nobody said anything for a long time. Then she gave him half of the flowers. {fy} has never told anybody about it, and neither have you.", { willpower = 3, sanity = -3, name = 4, bond = 4, mem = "You sat down next to the right one." } },
		{ "Let {fy} ask the questions", "{fy} asked what his boy had liked. It was trains. They talked about trains till the last bus went, and by then you knew every one of the names.", { bond = 9, charisma = 1, intelligence = 1, mem = "You let them ask about the trains." } },
		{ "Stay out in the hall", "{fy} never said a word about it. The fourth cup stood there till morning. It was still full.", { bond = -6, sanity = -4, willpower = 1, time = 1, mem = "You stood in the hall till they'd gone." } },
	}),
	card("fy_ladle", { kinds = OLD, their = { 28, 92 }, age = { 16, 65 }, near = true, two = true, flags = { "licensed" }, mood = { "fine", "close" }, w = 8, play = { kind = "clock", seconds = 10, late = 2, line = "Somebody is going to have to say something." } }, "home", "In The Middle Of The Soup", "The siren goes in the middle of the soup. Nobody looks at you. They're all being very careful not to look at you. {fy} is holding the ladle perfectly still. {fy2} is reading the salt.", {
		{ "Get your coat", "{fy} already had it, and there was bread in the pocket. When you came back they were still at the table, and the soup was still hot. That isn't possible.", { name = 4, work = 3, home = -2, bond = 3, mem = "You got up in the middle of the soup, and came back for the rest." } },
		{ "Finish the bowl first", "It took six minutes. You'd never noticed how good it was. The other team held the door for you, and two of them have burnt hands.", { home = 6, all = 3, name = -5, mem = "You finished your soup first." } },
		{ "Take the whole pot with you", "One tape, eleven Hunters, one pot. They ask after it now, before they ask after you. {fy} has bought a bigger one.", { charisma = 2, name = 3, bond = 5, mem = "You took the soup to the Gate." } },
	}),
	card("fy_stopwatch", { kinds = OLD, their = { 28, 92 }, age = { 10, 60 }, near = true, two = true, w = 5, want = function(life, _, api)
		return api.gates(life)
	end }, "home", "Come Home After", "{fy} has made a plan for when the siren goes. It's on the back of the front door. {fy}: gas off. {fy2}: next door, and carry the cat. Everybody has got a job. Next to your name it only says: COME HOME AFTER. {fy} blows a whistle, and starts a stopwatch.", {
		{ "Do it properly", "Three minutes forty. The gas was off, the cat was furious, and everybody got a biscuit with the time written on it.", { all = 4, home = 3, agility = 1, mem = "You did the drill properly, at a run." } },
		{ "Cross yours out. Write: THE DOOR", "'That IS a job,' said {fy}, and moved the stopwatch over. You've got the best time in the house. Nobody else is allowed to touch the door.", { home = 5, vitality = 1, work = -2, mem = "You gave yourself the door." } },
		{ "'There won't be one here.'", "'No,' said {fy}, and hung the stopwatch on its nail. Some nights you hear it ticking. It's not supposed to tick.", { bond = -5, sanity = -2, willpower = 2, mem = "You said there wouldn't be one here." } },
	}),
	-- somebody who has lately said no to a Gate (Fallout keeps the list)
	card("fy_names", { kinds = GROWN, their = { 16, 92 }, age = { 16, 65 }, near = true, flags = { "licensed" }, w = 22, special = "turn", play = { kind = "clock", seconds = 14, late = 4, line = "The warden has licked the pencil." }, want = function(life)
		for _, th in (type(life.fo) == "table" and life.fo.list) or {} do
			if (th.k == "let" or th.k == "others" or th.k == "left") and life.age - (th.age or 0) <= 3 then
				return true
			end
		end
		return false
	end }, "underpass", "Ninety-One Names", "It broke two streets from home. In the shelter a warden with a torch is reading out the houses. 'Here.' 'Here.' 'Here, and the cat.' '{fyName}?' says the warden. Nobody says anything. You were eleven minutes away when it broke. You'd told them it was somebody else's turn.", {
		{ "Shout it again, louder", "'I'm HERE,' said {fy}, from right at the back, holding somebody else's baby and very annoyed. 'Some of us are busy.' You had to sit down on the floor.", { bond = 7, sanity = -3, mem = "You shouted their name till they answered." } },
		{ "Take the torch. Read out the rest", "{fy} was fourth from the end, and had been fetching water. You read every one of them down to the bottom. Your voice only went once.", { name = 5, bond = 3, charisma = 1, mem = "You read out ninety-one names." } },
		{ "Go back up and look", "{fy} was on the stairs at number nine, bringing somebody's grandmother down, one step at a time. You took her other arm. Nobody said where you should have been.", { bond = 8, strength = 1, body = -3, mem = "You came back up for them." } },
		{ "You can't say anything", "The pencil had touched the paper. 'I was in the TOILET,' said {fy}, from the doorway. You've never been so pleased with a word in your life.", { bond = 4, sanity = 1, mem = "They were in the toilet. You cried a bit." } },
	}),
	-- something of theirs, in there with you
	card("fy_in_the_pocket", { age = { 14, 70 }, flags = { "licensed" }, w = 14, special = "family", want = function(life)
		return #(life.fam and life.fam.keep or {}) >= 1 and raids(life) >= 1
	end }, "gate_cave", "No Business In Here", "It's the first time you've had {famKept} with you in a Gate. It was {famFrom}'s. It has no business in here. Something comes round the corner, all teeth, and you find that you've got one hand on it, to see if it's all right.", {
		{ "Fight with that elbow in", "You came out with a cut lip and two broken straps. It didn't have a mark on it. You've kept that elbow in ever since. It turns out that's how you're meant to do it.", { vitality = 2, agility = 1 } },
		{ "Hold it up, so it can see", "It's a daft thing to do. Nobody laughed. The healer had her father's glasses in her top pocket. The tank had a spoon.", { sanity = 6, charisma = 1 } },
		{ "Leave it at home after this", "It's on the shelf by the door. You touch it on your way out. You've missed two buses, going back to do it.", { home = 5, luck = 2 } },
	}),
}
