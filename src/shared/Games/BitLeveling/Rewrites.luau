--[[
	THE SHARED CARDS, IN THIS GAME'S OWN WORDS (ORIGINAL GAME CONTENT). Base/Events.luau is shared
	by every game built from the blueprint, so its cards are short and general on purpose. In
	BitLeveling they are among the cards most lives see (tools/story_audit's top_cards.txt), so
	this file gives the main-path ones new words: a picture you can see, a small joke, a choice
	that costs something. Only words change here: never an id, a number, a condition or a clash.

	Story.install(pack) applies it:
		[id] = { title?, text?, log? (a card with no choices),
		         choices = { [n] = { label?, log?, win?, lose? } } }

	Rules as for any card: text 300 characters or fewer, labels 40 or fewer.
]]

local Rewrites = {}

Rewrites.cards = {
	base_fever_child = {
		text = "A fever comes on in the night, high and frightening. The ceiling keeps moving. The grown-ups talk in low voices outside the door, and somebody puts a cold cloth on your head every hour, all night long, without once being asked.",
		log = "The fever broke on the third night. You were thinner, and very hungry, and somebody had slept in the chair by your bed.",
	},
	base_lessons = {
		text = "There's a test tomorrow, and you understand about half of it. It's the first half. Your book is open, your pencil is sharp, and the clock on the wall has started to tick much louder than it did an hour ago.",
		choices = {
			{ win = "By two in the morning the second half made sense. By nine it was on the paper. You fell asleep on the bus home with your mouth open.", lose = "You studied all night and went blank on page two. You could remember the page. You could even remember the coffee stain on it." },
			{ win = "The teacher went easy on you. She also gave you a look that said she knew exactly what you were doing.", lose = "The teacher had heard it all before, from better actors." },
			{ log = "You winged it. The result was exactly as good as that sounds. The first half was lovely, though." },
		},
	},
	base_robbed = {
		text = "A man steps out of a doorway on your way home and shows you a kitchen knife. His hand is shaking more than yours. 'Wallet,' he says. 'Please.' He doesn't look as if he's done this before. The street lamp flickers, and the road is empty both ways.",
		choices = {
			{ log = "You handed it over. He said sorry, twice, and ran. You stood there shaking until a bus came." },
			{ win = "He dropped the knife and ran. He dropped his own wallet, too. It had a bus pass in it, and a photo of a dog.", lose = "You lost the fight and the wallet. It was over very quickly." },
			{ win = "You ran, and kept running, past your own street, and didn't stop until the lights of the all-night shop.", lose = "He caught you two streets down. He was faster than he looked, and just as sorry." },
		},
	},
	base_stranger_help = {
		text = "An old man is sitting on the kerb outside the station with his shopping all over the road. Tangerines are rolling under a bus. People step round him without slowing, eyes on their phones. He's trying to stand, and it isn't working.",
		choices = {
			{ log = "You picked up every tangerine, got him home and paid for the clinic. He wrote your name on the back of his hand, so he wouldn't forget it." },
			{ log = "You walked on like everyone else. You looked back once. A tangerine had rolled as far as your shoe." },
		},
	},
	base_windfall = {
		text = "A thick envelope from a lawyer. A great-aunt you met once, at a family dinner when you were five, has left you something. The letter says she remembered you: you were the only child who ate her fish soup and asked for more.",
		log = "A small sum from someone you barely knew. You made fish soup that night, badly, and ate all of it.",
	},
	base_old_friend = {
		text = "Someone you grew up with is at the next market stall, squeezing the same pears. Older, a bit rounder, the same laugh. They always had a plan, and a plaster on one knee. They've seen you. They're pretending to read the price of pears.",
		choices = {
			{ log = "You talked until the stall-keeper threw you both out. Neither of you bought any pears." },
			{ log = "You pretended you hadn't seen them. They pretended too. You both bought pears you didn't want." },
		},
	},
	base_promotion_test = {
		text = "Somebody has to give the big talk to the visitors on Friday. The last person who did it fainted into the flip chart. Everyone at the meeting is suddenly very interested in their own shoes. The boss's eye is going round the table, and it's slowing down near you.",
		choices = {
			{ win = "Your voice shook for a minute, and then it didn't. It went better than anyone expected, you included. The flip chart lived.", lose = "It went wrong in front of everyone. You didn't faint, at least. The flip chart did fall over." },
			{ log = "Someone else took it, and did fine. You slept well, and wondered about it for a week." },
		},
	},
	base_hard_winter = {
		text = "The cold comes early and stays. There's ice on the inside of the window, the heating bill has doubled, and everyone on your stair is coughing. The family downstairs has put on every coat they own and is watching television in them.",
		choices = {
			{ log = "You paid what it cost and kept the place warm. The winter passed. Your savings noticed." },
			{ win = "You toughed it out under every blanket you had, in a hat, like a very tired bear.", lose = "The cold got into your chest and stayed there until spring." },
		},
	},
	base_aches = {
		text = "Your knees have started forecasting the weather, and they're better at it than the television. Stairs are a thing you plan for now. This morning you made a noise getting out of a chair, and looked round to see who it was.",
		choices = {
			{ label = "See a doctor about it", log = "The doctor gave you a cream, a sheet of exercises and a lecture. You did the exercises for nine days." },
			{ log = "You ignored it. It didn't ignore you. Rain on Thursday, say the knees." },
		},
	},
	base_tell_stories = {
		text = "The children on your street have started asking what it was like, back then. Five of them are on your step with their chins in their hands. The smallest wants to know if you were ever brave. The biggest wants to know if you were ever scared.",
		log = "You told them. You made some of it up, and they knew, and they didn't mind. You told the true part about being scared, and they went quiet.",
	},
	base_lucky_day = {
		text = "Everything goes right today, for no reason at all. The bus waits for you. The lift is working. There's one bun left at the bakery, and it's the kind you like. A stranger hands back a glove you didn't know you'd dropped.",
		choices = {
			{ win = "You pushed it, and it held: money in an old coat pocket, and a seat on the train. A very good day.", lose = "You pushed it, and it stopped. The bus home drove straight past you." },
			{ log = "You just enjoyed it. Some days are like that. You ate the bun slowly." },
		},
	},
}

-- Gives the cards their new words. Returns how many cards it changed, and the ids it could not find.
-- the bad luck of a year: each kind told several ways (the engine turns a list of lines with the
-- years), and none of it before 13
local HAZARDS = {
	base_hz_robbed = { "Three shapes in the dark took your coat, your coins, and some of your nerve.", "'Phone,' he said. You gave it to him. 'What's the code?' he said. You told him that as well.", "They ran past you, and your bag went with them. An old man chased them with a baguette." },
	base_hz_fire = { "A lamp tipped over on the floor below. You got out with the clothes you were wearing.", "Somebody's toast. Four fire engines. You stood on the pavement in one slipper, holding a houseplant.", "The alarm had gone off so often that nobody moved. This time you could smell it." },
	base_hz_fever = { "The winter got into your chest and stayed there.", "You said it was nothing for a week. Then you had a conversation with the wardrobe.", "Everyone at work had it. You had it best." },
	base_hz_fall = { "You missed a step in the dark. Your arm took the fall.", "Ice, a bag of oranges, and a flight of steps. You saved the oranges.", "You were showing somebody how to do it safely." },
	base_hz_lost_pay = { "Your pay went missing between the office and your hand. Nobody knows anything.", "'It's a computer error,' they said. It's been a computer error since March.", "You were paid. You were paid into the account of a man in another city with your name. He's gone on holiday." },
}
local function hazards(pack: any)
	for _, h in pack.hazards or {} do
		local lines = HAZARDS[h.id]
		if lines and h.result then
			h.result = table.clone(h.result)
			h.result.log = lines
			h.when = table.clone(h.when or {})
			h.when.minAge = math.max(13, h.when.minAge or 0)
		end
	end
end

function Rewrites.apply(pack: any): (number, { string })
	hazards(pack)
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local done, missing = 0, {}
	for id, w in Rewrites.cards do
		local e = byId[id]
		if not e then
			table.insert(missing, id)
			continue
		end
		done += 1
		e.title = w.title or e.title
		e.text = w.text or e.text
		if w.log and type(e.result) == "table" then
			e.result.log = w.log
		end
		for i, cw in w.choices or {} do
			local c = e.choices and e.choices[i]
			if c then
				c.label = cw.label or c.label
				if cw.log and type(c.result) == "table" then
					c.result.log = cw.log
				end
				if cw.win and type(c.win) == "table" then
					c.win.log = cw.win
				end
				if cw.lose and type(c.lose) == "table" then
					c.lose.log = cw.lose
				end
			end
		end
	end
	table.sort(missing)
	return done, missing
end

return Rewrites
