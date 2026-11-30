--[[
	THE REIGN (NON-CANON): the years after a dead Monarch's crown is taken (Saga_Monarch.luau:
	"Take the crown" sets fate_monarch_<key> and sgm_crowned, gives the first authority, and
	schedules mr_<key>_01). Every card here says "(non-canon)" in its text; the builder below
	refuses one that doesn't.

	Each Monarch's reign is a chain of eleven cards over eighteen years, the same shape for all
	five and written for each (the beasts are not the Snow Folk, and an iron body is not a hive):

		01  +1  holding the power          mr_<key>_held; leaning in: mr_hold_1
		02  +2  the kind gathers           take them (mr_<key>_kind + _followers), bind them to
		                                   their Gates (mr_<key>_kind + _bound), or send them back
		                                   (a fight; win = mr_<key>_refused_kind: that path stays shut)
		03  +3  measured                   the Association's reading: S-rank either way (form
		                                   hunter_s); mr_known / mr_hidden / mr_trusted / mr_feared
		04  +4  the memories               mr_<key>_memory (opens the third path); mr_hold_2
		05  +6  the Hunters come           mr_tested; fight (mr_feared), talk (mr_trusted), leave
		06  +8  ruling or protecting       mr_guardian (stand in front of the city) or mr_ruler
		                                   (claim the Gate with your kind)
		07  +10 the other vessel           another dead Monarch's power found someone else:
		                                   mr_rival_met, mr_rival_beaten / _ally / _lost / _wary
		08  +12 the crown's weight         losing yourself: mr_self_kept, or mr_hold_3
		09  +14 the last vessel            end the vessels' war: fate_reign_last_vessel
		10  +16 what the reign was for     fate_reign_guardian / _kingdom / _wanderer, or live
		11  +18 the crown at the last      give it back (fate_reign_returned: every authority
		                                   goes, mr_reign_over), let it take you (fate_reign_consumed),
		                                   go through the last Gate (fate_reign_beyond), or keep it

	The authorities (MonarchSkills.luau) are learned beside this, by the reign's years
	(Monarch_Clock.luau) and these deeds. Shared reign cards: Monarch_Shared.luau.

	Never Ashborn, Antares, Baran or Yogumunt; never the player as Sung Jinwoo; no card says who
	killed any Monarch or how (a memory always stops before its end); the Monarch's kind are
	mana-bound followers from the Gates, never the dead raised.
]]

local MonarchSkills = nil
do
	local root = script.Parent and script.Parent.Parent
	local m = root and root:FindFirstChild("MonarchSkills")
	if m then
		MonarchSkills = require(m :: any)
	end
end

local function beat(e)
	e.weight = 0
	e.once = true
	local w = e.when or {}
	w.minAge = w.minAge or 18
	w.notFlags = w.notFlags or {}
	table.insert(w.notFlags, "world_rewritten")
	table.insert(w.notFlags, "done_" .. e.id)
	e.when = w
	local function mark(r)
		if r then
			r.setFlags = r.setFlags or {}
			table.insert(r.setFlags, "done_" .. e.id)
		end
	end
	mark(e.result)
	for _, c in e.choices or {} do
		mark(c.result)
		mark(c.win)
		mark(c.lose)
	end
	assert(string.find(e.text, "(non-canon)", 1, true), e.id .. ": a reign card must say it's non-canon")
	return e
end

-- a new result from several (flag lists are joined, and always copied: beat() adds to them)
local function merge(...)
	local out: any = {}
	for _, t in { ... } do
		for k, v in t do
			if k == "setFlags" then
				out.setFlags = out.setFlags or {}
				for _, f in v do
					if not table.find(out.setFlags, f) then
						table.insert(out.setFlags, f)
					end
				end
			else
				out[k] = v
			end
		end
	end
	return out
end
local function flags(...)
	return { ... }
end

--[[ THE FIVE REIGNS. For each: who they are, the foes their cards fight, and the words of every
	card (cN = the Nth card above). ]]
local REIGNS = {
	-- ── RAKAN, MONARCH OF FANGS ──
	{
		key = "rakan",
		title = "the Monarch of Fangs",
		stat = "strength",
		kindFoe = "foe_lycans",
		breakFoe = "foe_great_cats",
		rival = "Ryu Sangmin, the iron vessel",
		gain = { agility = 3 },
		returnCost = { strength = -12, agility = -12 },
		c1 = {
			title = "Claws Under the Table",
			text = "A year since the crown (non-canon). At dinner your hands keep changing under the table: fingers too long, nails too dark, a heat in your palms that wants to close on something. Your family is talking about the weekend. You haven't heard a word.",
			hold = { label = "Hold it down, every day", win = "(non-canon) You learned to breathe it back into your chest, a hundred times a day. By winter nobody at the table noticed anything.", lose = "(non-canon) You held it down until the night you didn't, and the table had five deep lines across it in the morning." },
			loose = { label = "Let it run, somewhere far from people", stats = { strength = 4, agility = 4 }, log = "(non-canon) Mountains at night, mostly. You ran until the hunger quieted. It quieted a little less each time." },
			tell = { label = "Tell one person the truth", log = "(non-canon) You told the person you trust most. They held your hand, the one with the claws, and didn't let go." },
		},
		c2 = {
			title = "The Beasts Come Home",
			text = "It starts with one dire wolf that walks out of a cleared Gate and lies down at your door (non-canon). By the end of the month there are great cats on the roof, lycans in the stairwell, and a bear the size of a van sleeping in the car park. Beasts bound in mana, waiting for their king to say what they're for.",
			take = { label = "Take them as your pack", log = "(non-canon) You whistled once and they rose together. They run where you point now. The neighbours have opinions." },
			bind = { label = "Bind them to guard their own Gates", win = "(non-canon) You sent each one back to its Gate with an order: nothing comes out of here without my leave. They went.", lose = "(non-canon) You tried to send them back. They wouldn't go. They follow you anyway, a little behind, the way a pack does." },
			send = { label = "Send them back where they came from", win = "(non-canon) You showed them your teeth, all of them, and they went back into the Gates with their tails low. The hunger howled for a week.", lose = "(non-canon) They didn't want to go, and they made the point with their claws. Afterwards they stayed by their Gates anyway, guarding them, as if that had been your idea." },
		},
		c3 = {
			title = "The Reading",
			text = "The Association calls you in for a routine re-measurement (non-canon). Somebody has noticed that no beast Gate in your district has broken in two years. The technician straps the reader to your wrist and goes very quiet.",
			measure = { label = "Let them measure you", log = "(non-canon) The reading came back S. Then the technician read it three more times, and it kept going up. You're an S-rank now, officially, with a note in the file nobody shows you." },
			cover = { label = "Let them file it as a reawakening", log = "(non-canon) You let them believe it was one of those rare late reawakenings. The file says S-rank and nothing else. You know what's underneath." },
			tell = { label = "Tell them exactly what you are", win = "(non-canon) You told the branch director everything, quietly, in her office. She thought for a long time, then shook your hand. 'Then we'll need to work together,' she said.", lose = "(non-canon) You told them. The director's hand went to the alarm under her desk before she could stop it. You're registered S-rank now, and someone follows you home." },
		},
		c4 = {
			title = "The Hunts It Remembers",
			text = "The dreams come every night now (non-canon): a forest that never ended under a red moon, and a hunt a thousand beasts long, and you at the front of it, running, not tired, never tired. The memory always stops before the end. You've started to want to know how it ends.",
			look = { label = "Look further into them", log = "(non-canon) You followed the hunt further each night. You learned how the pack thought, and you started thinking that way at breakfast." },
			hold = { label = "Face them, and keep them at arm's length", win = "(non-canon) You learned the dreams the way you'd learn a dangerous street: where it was safe to walk, and where it wasn't.", lose = "(non-canon) You tried to keep them at arm's length. They came closer anyway. Some mornings you wake up already running." },
		},
		c5 = {
			title = "The Hunters Come",
			text = "A coalition of guilds has decided that whatever you are, it's a monster (non-canon). Four S-ranks and a team behind them, waiting in the park across from your building at dawn, with a warrant from nobody and a lot of weapons.",
			fight = { label = "Go down and meet them", foe = "A guild coalition's strike team", win = "(non-canon) It was over before the sun cleared the buildings. Nobody died. They will all remember what it was like to be hunted.", lose = "(non-canon) Four S-ranks are four S-ranks. They didn't finish it, but they left you in the grass with the hunger screaming." },
			talk = { label = "Walk out with your hands open and talk", win = "(non-canon) You talked for an hour while the beasts sat quietly behind you. By the end their leader was asking how the packs kept the Gates closed.", lose = "(non-canon) Somebody's nerve broke halfway through a sentence, and then nobody was talking." },
			leave = { label = "Be gone before they arrive", log = "(non-canon) You were three cities away by dawn. The hunger was furious with you. You started over in a new street." },
		},
		c6 = {
			title = "The Stampede",
			text = "A beast Gate in the city centre breaks at rush hour (non-canon): great cats and worse, hundreds of them, in the streets. They're your kind. If you told them to stop, they'd stop, and kneel, and the Gate would be yours, and the city would know exactly whose leave it lives by.",
			protect = { label = "Fight them yourself, so the city owes no king", foe = "A stampede of S-rank beasts", win = "(non-canon) You fought them back into the Gate street by street, with your own claws. Nobody saw you give an order, because you didn't give one.", lose = "(non-canon) You held the avenue until the Association arrived, and then you couldn't stand. The city doesn't know how many it would have lost." },
			rule = { label = "Tell them to kneel, and claim the Gate", log = "(non-canon) One word, and five hundred beasts knelt in the street. The Gate is yours now. The city council sends a letter every month, very politely, asking permission for things." },
			aside = { label = "Let the Association handle it", log = "(non-canon) You watched from a rooftop with your hands shaking. The Association handled it. Not all of it." },
		},
		c7 = {
			title = "The Iron Vessel",
			text = "He finds you at a noodle stall (non-canon): Ryu Sangmin, a former A-rank Tanker from Busan, whose skin went grey a year after the war. Another dead Monarch's power found him, he says, the one with the iron body. He thinks there should only be one of you. He's not sure yet which one.",
			fight = { label = "Settle it now", win = "(non-canon) You settled it on a construction site at midnight. The iron cracked first. He walked away limping, and he won't be back.", lose = "(non-canon) Iron is very hard to bite. He left you in the rubble and told you to think about it." },
			pact = { label = "Offer a pact", win = "(non-canon) Two vessels, one rule: the Gates stay closed, and the people stay safe. He shook your hand. His was very cold.", lose = "(non-canon) He listened, and laughed, and said he'd be watching. He is." },
			walk = { label = "Finish your noodles and walk away", log = "(non-canon) You paid for both bowls and left. He let you. You can feel him out there, somewhere, like a storm on the horizon." },
		},
		c8 = {
			title = "The Pack Leader",
			text = "Twelve years (non-canon). Your neighbour's dog bows when you pass. So do some of the people. You caught yourself, last week, wondering which of your friends would make good prey. You laughed it off. You've been laughing it off for a while.",
			hold = { label = "Hold on to who you are" },
			late = { label = "Hold on to what's left of who you are" },
			holdWin = "(non-canon) You went back to everyone you'd stopped calling, one by one, and asked about their lives, and listened. The hunger sulked. You were still you.",
			holdLose = "(non-canon) You tried. Halfway through a friend's birthday dinner you found yourself watching the door the way a wolf watches a herd.",
			give = { label = "Let it have a little more", stats = { strength = 6, agility = 6 }, log = "(non-canon) You stopped arguing with it. You've never been faster. You've never been lonelier, and you don't mind that as much as you should." },
		},
		c9 = {
			title = "The Last Hunt",
			text = "The vessels have started finding each other (non-canon), and every time two of them meet, a city has a very bad night. Ryu Sangmin sends word: someone has to end it, the war of the vessels, before it ends the Gates' cities for them.",
			endit = { label = "End it", foe = "The other vessels", win = "(non-canon) It took a winter. When it was done there were no more vessels fighting over the Gates, only you, and the packs, and a lot of very quiet mountains.", lose = "(non-canon) The last of them was stronger than you'd thought. You lived. The war didn't end." },
			together = { label = "End it together, with Ryu Sangmin", foe = "What's left of the war's armies", win = "(non-canon) Beast and iron, side by side, through the last Gate where the war's leftovers had gathered. When you walked out, the vessels' war was over, and nobody had to be the last one.", lose = "(non-canon) You held the Gate together until you couldn't. It closed. Neither of you is sure it's over." },
			leave = { label = "Let the vessels fight it out without you", log = "(non-canon) You stayed home and kept your street safe. The war went on somewhere else, for a while, and then you stopped hearing about it." },
		},
		c10 = {
			title = "What the Hunt Was For",
			text = "Sixteen years a king (non-canon). The packs run in every forest Gate in the world. You could do anything. You've started asking yourself what the point of all of it was.",
			guard = { label = "Guard this city, for as long as you live", log = "(non-canon) You decided the point was the street outside. The packs guard every Gate in the city now, and you walk the night shift yourself." },
			kingdom = { label = "Rule openly, with the beasts at your back", log = "(non-canon) You stopped hiding. A King of Beasts on this side of the Gates, with a territory and a treaty and a seat at the table. Some people sleep easier. Some don't sleep at all." },
			wander = { label = "Walk away from people, into the wild places", log = "(non-canon) You went north, into the mountains, where the packs can run and nobody has to be afraid of you. You send postcards. They have paw prints on them." },
			live = { label = "None of it: just keep living", log = "(non-canon) You decided you didn't need an answer. You went to work, and came home, and fed the wolf on the balcony." },
		},
		c11 = {
			title = "The Crown at the Last",
			text = "Eighteen years (non-canon). The hunger is old now, and so are you, and it's asking the question it's been asking since the first night: are you going to let it run, or let it go?",
			giveback = { label = "Open your hands and give it back", win = "(non-canon) You knelt in the forest where it first spoke to you and opened your hands. The hunger went out of you like a tide going out, howling, and then it was quiet, and you were tired, and slow, and only yourself, and free.", lose = "(non-canon) You opened your hands, and the hunger didn't go. It came the rest of the way in instead." },
			surrender = { label = "Stop fighting it", log = "(non-canon) You stopped. The hunger ran the rest of the way in, and nothing of you was left to tell it no." },
			beyond = { label = "Go through the Gate that's waited for you", log = "(non-canon) There's a Gate that has opened every night for years, just for you. You walked into it with the packs behind you. It closed. This world never saw you again." },
			keep = { label = "Keep it, and live", log = "(non-canon) You told it: not yet, maybe not ever. It grumbled, and lay down, and you went to make breakfast." },
		},
	},
	-- ── SILLAD, THE FROST MONARCH ──
	{
		key = "sillad",
		title = "the Frost Monarch",
		stat = "intelligence",
		kindFoe = "foe_ice_elves",
		breakFoe = "foe_elementals",
		rival = "Mira Adeyemi, the hive's vessel",
		gain = { willpower = 3 },
		returnCost = { intelligence = -12, willpower = -8 },
		c1 = {
			title = "Frost on the Kettle",
			text = "A year since the crown (non-canon). The kettle won't boil when you hold it. Frost creeps across every window you stand near. At the bus stop this morning a stranger's breath fogged, and yours didn't, and she looked at you for a long moment.",
			hold = { label = "Learn to keep the cold inside", win = "(non-canon) You learned to keep it folded up small in your chest, like a letter you don't open. The kettle boils again.", lose = "(non-canon) You tried. The pipes in your building froze solid in July, and everyone blamed the landlord." },
			loose = { label = "Let it out in the frozen Gates", stats = { intelligence = 4, willpower = 4 }, log = "(non-canon) You spent your weekends in frozen Gates, letting the cold run. It ran further each time, and came back a little more slowly." },
			tell = { label = "Tell one person the truth", log = "(non-canon) You told them, and put their hand on your cold one. They laughed, a little scared, and then they knitted you gloves. You wear them every day." },
		},
		c2 = {
			title = "The Snow Folk Kneel",
			text = "In a frozen A-rank Gate, the ice elves put down their bows (non-canon). Then the next Gate's do. By spring, Snow Folk in every frozen Gate within a hundred kilometres are coming to its mouth to wait for you: tall, silent, bound in mana, asking with their eyes what their king wants of them.",
			take = { label = "Take them into your court", log = "(non-canon) You raised your hand and they knelt, all of them, and the snow stopped falling while they did it. You have a court now. It is very, very quiet." },
			bind = { label = "Bind them to guard their own Gates", win = "(non-canon) You gave them one command: let nothing out. They have kept it more perfectly than any guild ever has.", lose = "(non-canon) You told them to stay. They follow you instead, a few steps behind, in the snow that follows you now too." },
			send = { label = "Send them back into the cold", win = "(non-canon) You told them, in a voice like a lake freezing, to go home. They went. The cold in you sulked for a month.", lose = "(non-canon) They wouldn't go. They have their own ideas about what a king owes his court, and they argued them with arrows. In the end they stayed by their Gates, guarding them." },
		},
		c3 = {
			title = "The Reading",
			text = "The Association wants to re-measure you (non-canon). Somebody noticed the frozen Gates near you stopped breaking. The reader goes white with frost the moment it touches your skin.",
			measure = { label = "Let them measure you", log = "(non-canon) The reader thawed and read S, and then kept climbing until the technician took it off. You're S-rank now, officially, with a sealed note in the file." },
			cover = { label = "Let them file it as a reawakening", log = "(non-canon) A late reawakening, the file says. Very rare. You agreed it was very rare." },
			tell = { label = "Tell them exactly what you are", win = "(non-canon) The branch director listened to all of it with her coffee going cold. 'Thank you for telling me,' she said, and meant it. You're S-rank, and you have someone's direct number.", lose = "(non-canon) The director listened, and her hands shook, and the next week there was a car outside your building that never moved." },
		},
		c4 = {
			title = "The Long Winters",
			text = "It remembers a white kingdom under a white sun (non-canon), where it never stopped snowing and a court a thousand strong never spoke above a whisper. It shows you the long winters, one after another, beautiful and empty. The memory always stops before the end.",
			look = { label = "Walk further into the winters", log = "(non-canon) You walked its winters every night. You learned their silence. You stopped finding it strange that you never feel cold any more." },
			hold = { label = "Face them, and keep them at arm's length", win = "(non-canon) You learned to watch the winters through a window, warm inside, and close the curtains when you'd seen enough.", lose = "(non-canon) The window frosted over. Some mornings you wake up and can't remember, for a minute, what warm feels like." },
		},
		c5 = {
			title = "The Cold Snap",
			text = "A cold snap killed a province's harvest, and a guild coalition has decided it was you (non-canon). It wasn't. Four S-ranks and their team are waiting on the frozen river below your building, at dawn, with every fire-mage they could hire.",
			fight = { label = "Go down onto the ice", foe = "A guild coalition's strike team", win = "(non-canon) Fire doesn't do much against what you are. Nobody died. They went home with frost in their hair, very quiet.", lose = "(non-canon) Enough fire is enough fire. You lay on the cracked ice afterwards, steaming, and the cold in you was furious." },
			talk = { label = "Show them the weather records", win = "(non-canon) You'd brought the records, all of them: the snap came from a broken Gate two provinces away. Their leader read them twice and apologised.", lose = "(non-canon) They didn't want records. They wanted someone to blame. The ice broke under all of you." },
			leave = { label = "Be gone before they arrive", log = "(non-canon) You left in the night, in a snowstorm nobody else could see through. A new city. A new name on the door." },
		},
		c6 = {
			title = "The Heatwave Break",
			text = "In the worst heatwave in years, a fire Gate in the city breaks (non-canon): elementals in the streets, and the air itself catching. Your cold could end it in a minute. Or you could freeze the Gate solid and let it stay frozen, yours, a winter in the middle of the city that answers only to you.",
			protect = { label = "Put out the fire, and give the city back its summer", foe = "A fire Gate's break", win = "(non-canon) You walked through the burning streets and they went white behind you, then thawed. By evening it was only a hot day again. Nobody knew whom to thank.", lose = "(non-canon) Fire and frost, all afternoon. You held three streets. The fourth burned." },
			rule = { label = "Freeze the Gate, and keep it frozen", log = "(non-canon) A winter stands in the middle of the city now, around a Gate that will never break, and everyone knows whose winter it is. They pay their respects. You didn't ask them to." },
			aside = { label = "Let the Association handle it", log = "(non-canon) You stood in your kitchen with the frost creeping across the floor. The Association handled it. Mostly." },
		},
		c7 = {
			title = "The Hive's Vessel",
			text = "She sits down across from you on the train (non-canon): Mira Adeyemi, once a Healer, and you can hear the hum under her voice. Another dead Monarch's power found her, the one with the swarms. 'The cold and the hive never got along,' she says. 'I'd like to see if we do.'",
			fight = { label = "Settle it now", win = "(non-canon) Insects slow down in the cold. All of them. She left with frost on her lashes and a new respect for winter.", lose = "(non-canon) There were more of them than there was cold. You got off the train three stops late, very slowly." },
			pact = { label = "Offer a pact", win = "(non-canon) Cold and hive: the Gates stay shut, the people stay safe. She agreed. You swapped numbers. She texts you photos of beetles.", lose = "(non-canon) She smiled, and said she'd think about it, and the hum under her voice said she wouldn't." },
			walk = { label = "Get off at the next stop", log = "(non-canon) You got off. She let you. You hear the hum sometimes, at the edge of the city, and it's always listening." },
		},
		c8 = {
			title = "Dry Eyes at the Funeral",
			text = "Twelve years (non-canon). At an old friend's funeral, everyone was crying, and you were trying very hard to feel anything at all. The cold has been so kind. It took the grief first. You're not sure what it took after that.",
			hold = { label = "Hold on to who you are" },
			late = { label = "Hold on to what's left of who you are" },
			holdWin = "(non-canon) You sat with your friend's family for a week, and on the fifth day you finally cried, and it hurt, and it was yours.",
			holdLose = "(non-canon) You tried to feel it. You felt the snow instead, falling quietly on everything, and you let it.",
			give = { label = "Let the cold take the rest of the grief", stats = { intelligence = 6, willpower = 6 }, log = "(non-canon) You let it. You've never thought more clearly. You can't remember, any more, why the funeral mattered." },
		},
		c9 = {
			title = "The Thaw",
			text = "The vessels are finding each other (non-canon), and when two of them meet, a city has a very bad night. Mira Adeyemi sends word: someone has to end the vessels' war before it ends the Gates' cities for them.",
			endit = { label = "End it", foe = "The other vessels", win = "(non-canon) It took a long winter. When it thawed, there were no more vessels fighting over the Gates, only you and the snow and the quiet.", lose = "(non-canon) The last of them burned hot enough. You lived, barely. The war didn't end." },
			together = { label = "End it together, with Mira Adeyemi", foe = "What's left of the war's armies", win = "(non-canon) Frost and swarm, through the last Gate where the war's leftovers had gathered. When you walked out, the vessels' war was over, and nobody had to be alone at the end of it.", lose = "(non-canon) You held the Gate together until it closed on its own. Neither of you is sure it's over." },
			leave = { label = "Let the vessels fight it out without you", log = "(non-canon) You stayed in your city and kept its Gates frozen shut. The war went on elsewhere, and then you stopped hearing about it." },
		},
		c10 = {
			title = "What the Winter Was For",
			text = "Sixteen years a king (non-canon). Snow falls on every frozen Gate in the world when you're sad, which is never any more. You've started asking what all of this was for.",
			guard = { label = "Guard this city, for as long as you live", log = "(non-canon) You decided it was for the city. Its frozen Gates are sealed, its summers are its own, and you walk its streets at night with your gloves on." },
			kingdom = { label = "Rule openly, with the Snow Folk at your back", log = "(non-canon) A court of snow on this side of the Gates: an embassy, a treaty, a throne of ice you mostly don't sit on. The world negotiates with winter now." },
			wander = { label = "Walk away from people, into the snow", log = "(non-canon) You went to the far north, where nobody needs you to feel anything and the snow never stops. It's beautiful. It's very quiet." },
			live = { label = "None of it: just keep living", log = "(non-canon) You went back to work, wore the gloves, and boiled the kettle with both hands. It's enough. It has to be." },
		},
		c11 = {
			title = "The Crown at the Last",
			text = "Eighteen years (non-canon). The cold is very old now, and so are you, and it asks, as gently as snow: will you let it close the last of the wound, or let it go?",
			giveback = { label = "Open your hands and give it back", win = "(non-canon) You knelt in the snow where it first spoke to you and opened your hands. The cold left all at once, and you wept for every grief it had held for eighteen years, and it was wonderful, and you were only yourself.", lose = "(non-canon) You opened your hands, and the cold didn't leave. It closed the last of you instead." },
			surrender = { label = "Let it close the wound", log = "(non-canon) You let it. Perfect stillness, perfectly clear, and nobody left inside it to notice." },
			beyond = { label = "Go through the Gate that's waited for you", log = "(non-canon) A Gate of white light has opened in your kitchen every winter for years. This winter you walked into it, and the court went with you. It closed. This world never saw you again." },
			keep = { label = "Keep it, and live", log = "(non-canon) You told it: not yet. It was patient about it. It's always patient. You made tea." },
		},
	},
	-- ── QUEREHSHA, MONARCH OF PLAGUES ──
	{
		key = "querehsha",
		title = "the Monarch of Plagues",
		stat = "agility",
		kindFoe = "foe_insects",
		breakFoe = "foe_plants",
		rival = "Tobias Lindqvist, the giant's vessel",
		gain = { intelligence = 3 },
		returnCost = { intelligence = -12, agility = -10 },
		c1 = {
			title = "The Hum at Night",
			text = "A year since the crown (non-canon). Every night the insects gather at your window: moths, beetles, things you don't have names for, perfectly still on the glass, listening. In the mornings the hum takes a long time to go quiet enough for you to think.",
			hold = { label = "Learn to quiet the hum", win = "(non-canon) You found a place in your head where the hum couldn't follow, and you go there when you need to think.", lose = "(non-canon) You tried to quiet it. It got louder. You've started answering it without meaning to." },
			loose = { label = "Let the hum run, out in the nest Gates", stats = { agility = 4, intelligence = 4 }, log = "(non-canon) You spent your nights in nest Gates, letting the swarms move through you. It felt like singing. You came home later every time." },
			tell = { label = "Tell one person the truth", log = "(non-canon) You told them. They didn't flinch when a beetle landed on your shoulder. They named it. It's still around." },
		},
		c2 = {
			title = "The Swarm Gathers",
			text = "The nest Gates near you stop breaking (non-canon). Instead their swarms come out in perfect order and settle on the roofs of your street: mantises, giant beetles, things with too many wings, all bound in mana, all waiting for their queen to say what they're for.",
			take = { label = "Take them into your hive", log = "(non-canon) You hummed one note and they rose together, a cloud over the whole street, and settled again. You have a hive now. It's very loud and very loyal." },
			bind = { label = "Bind them to guard their own nests", win = "(non-canon) You gave the hive one command: nothing leaves the nests. They obey it better than any wall could.", lose = "(non-canon) You told them to stay. They followed you anyway, in a slow, polite cloud." },
			send = { label = "Send them back into the nests", win = "(non-canon) You told them to go home in a voice that made every window in the street buzz. They went. The hum sulked.", lose = "(non-canon) A swarm doesn't argue; it just doesn't go. In the end they stayed by their nests, guarding them, as if that had been the plan." },
		},
		c3 = {
			title = "The Reading",
			text = "The Association re-measures you (non-canon): the nest Gates near you have gone quiet and somebody wants to know why. While the reader warms up, a beetle crawls across the technician's desk and sits on your knee.",
			measure = { label = "Let them measure you", log = "(non-canon) S, then higher, until the reader shut itself off. You're S-rank now, with a sealed note in the file and a beetle in your pocket." },
			cover = { label = "Let them file it as a reawakening", log = "(non-canon) A late reawakening: very rare, the file says. You agreed. The beetle stayed quiet." },
			tell = { label = "Tell them exactly what you are", win = "(non-canon) The branch director listened to all of it and then asked, very seriously, whether the swarms could find people trapped in collapsed buildings. They can. You work together now.", lose = "(non-canon) She listened, and turned pale, and the next morning there was a fumigation van parked outside your building. Pointedly." },
		},
		c4 = {
			title = "The Hives It Remembers",
			text = "It remembers a hive as big as a mountain (non-canon), and a song sung by a million voices that never once disagreed. It shows you the song every night. It is the most beautiful thing you've ever heard. The memory always stops before the end.",
			look = { label = "Listen to more of the song", log = "(non-canon) You listened every night. You learned the song. You hum it in the shower now, and the drains hum back." },
			hold = { label = "Face the song, and keep it at arm's length", win = "(non-canon) You learned to listen to the song the way you'd listen to music in another room: beautiful, and not yours.", lose = "(non-canon) The song got into the room. Sometimes you think 'we' when you mean 'I', and you don't always notice." },
		},
		c5 = {
			title = "The Exterminators",
			text = "A guild that specialises in insect Gates has decided you're the worst nest in the country (non-canon). Four S-ranks and a team in sealed suits, waiting in the market below your flat at dawn, with enough fire and venom-ward to empty a mountain.",
			fight = { label = "Go down and meet them", foe = "An exterminator guild's strike team", win = "(non-canon) The swarm came out of every drain in the market at once. Nobody died. Their suits will never be the same.", lose = "(non-canon) They'd planned for swarms. You crawled home through the drains, and the hive mourned every one of its own." },
			talk = { label = "Show them the quiet nests", win = "(non-canon) You took them to three nest Gates that hadn't broken in years. Their leader stood there a long time, then asked how you did it.", lose = "(non-canon) They didn't want to see. The market had a very bad morning." },
			leave = { label = "Be gone before they arrive", log = "(non-canon) The hive carried you out of the city in a cloud. New city, new flat, the same beetle in your pocket." },
		},
		c6 = {
			title = "The Blight",
			text = "A Gate opens under the city's biggest park and a blight comes out of it (non-canon): grey, creeping, killing every tree it reaches and spreading towards the houses. You can feel it. It's yours, almost. You could pull it out of the ground, or take it, and keep it, and let the city know whose blight it is.",
			protect = { label = "Pull the blight out, root and all", foe = "A Gate's blight", win = "(non-canon) You knelt in the grey grass for three days and pulled it out of the ground thread by thread. The park is green again. Nobody knows whom to thank.", lose = "(non-canon) You pulled out most of it. The park lost half its trees. The houses were spared." },
			rule = { label = "Take the blight, and keep the Gate", log = "(non-canon) The blight stopped at your word, and stays stopped. The park is a wild grey garden now, around a Gate that's yours, and the city asks your permission to mow." },
			aside = { label = "Let the Association handle it", log = "(non-canon) You watched it spread from your window. The Association burned the park to save the streets. You could have saved both." },
		},
		c7 = {
			title = "The Giant's Vessel",
			text = "The floor of the café shakes a little when he sits down (non-canon): Tobias Lindqvist, once a raid leader from Gothenburg, a head taller than he was last year. Another dead Monarch's power found him, the one that was king of giants. 'Insects,' he says, as if it's a joke. 'Let's see.'",
			fight = { label = "Settle it now", win = "(non-canon) Giants are very big, and swarms get everywhere. He left the alley picking beetles out of his ears, and he won't be back.", lose = "(non-canon) He stepped on the problem, more or less. The hive carried you home." },
			pact = { label = "Offer a pact", win = "(non-canon) Hive and giant: the Gates stay shut and the people stay safe. He shook your hand carefully, the way a man that big has learned to.", lose = "(non-canon) He laughed so hard the windows rattled, and said he'd think about it. He won't." },
			walk = { label = "Finish your coffee and leave", log = "(non-canon) You left. He let you. You feel his footsteps through the ground sometimes, a long way off, always walking." },
		},
		c8 = {
			title = "We",
			text = "Twelve years (non-canon). You said 'we' at a meeting today, and nobody knew whom you meant, and neither did you. The hive has been so good to you. You haven't been lonely in years. You haven't been only yourself in years either.",
			hold = { label = "Hold on to who you are" },
			late = { label = "Hold on to what's left of who you are" },
			holdWin = "(non-canon) You spent a month alone in a cabin with no insects and no hum, only your own small voice. On the last day you liked it. You were still you.",
			holdLose = "(non-canon) You tried to be alone. A moth found the cabin on the first night, and you were so glad to see it you cried.",
			give = { label = "Let the hive in a little further", stats = { intelligence = 6, agility = 6 }, log = "(non-canon) You let it in. A thousand minds agree with you about everything now. It's so easy. It's so quiet." },
		},
		c9 = {
			title = "The Last Swarm",
			text = "The vessels are finding each other (non-canon), and when two meet, a city has a very bad night. Tobias Lindqvist sends word: someone has to end the vessels' war before it ends the Gates' cities for them.",
			endit = { label = "End it", foe = "The other vessels", win = "(non-canon) It took a long summer. When it was done there were no more vessels fighting over the Gates, only you and the hum.", lose = "(non-canon) The last of them was too much, even for a hive. You lived. The war didn't end." },
			together = { label = "End it together, with Tobias Lindqvist", foe = "What's left of the war's armies", win = "(non-canon) Hive and giant, through the last Gate where the war's leftovers had gathered. When you came out, the vessels' war was over, and the hive sang a song you'd never heard before.", lose = "(non-canon) You held the Gate together until it closed on its own. Neither of you is sure it's over." },
			leave = { label = "Let the vessels fight it out without you", log = "(non-canon) You kept your own city's nests quiet. The war went on elsewhere, and then you stopped hearing about it." },
		},
		c10 = {
			title = "What the Hive Was For",
			text = "Sixteen years a queen (non-canon). Every swarm behind every Gate in the world knows your name. You've started asking what all of it was for.",
			guard = { label = "Guard this city, for as long as you live", log = "(non-canon) You decided it was for the city. Its nests are quiet, its parks are green, and the swarms find people trapped under rubble faster than any machine." },
			kingdom = { label = "Rule openly, with the hive at your back", log = "(non-canon) A queen on this side of the Gates: a territory, a treaty, a hive the size of a district. The world negotiates with the swarm now, carefully." },
			wander = { label = "Walk away from people, into the wild places", log = "(non-canon) You went into the jungles, where the swarms can be as loud as they like and nobody has to be afraid of them. The hum is happy. You think you are too." },
			live = { label = "None of it: just keep living", log = "(non-canon) You decided it didn't need to be for anything. You went to work. The beetle in your pocket is very old now." },
		},
		c11 = {
			title = "The Crown at the Last",
			text = "Eighteen years (non-canon). The hum is very old now, and so are you, and it asks, in a thousand voices that sound like yours: will you let us in the rest of the way, or let us go?",
			giveback = { label = "Open your hands and give it back", win = "(non-canon) You knelt in the nest where it first spoke to you and opened your hands. The thousand voices went silent one by one until there was only yours. It sounded very small. You'd never been so glad to hear it.", lose = "(non-canon) You opened your hands, and the voices didn't leave. They came the rest of the way in." },
			surrender = { label = "Let them in the rest of the way", log = "(non-canon) You let them in. A thousand voices, perfectly agreed, and none of them was yours any more." },
			beyond = { label = "Go through the Gate that's waited for you", log = "(non-canon) A Gate has hummed at the bottom of the hive for years, waiting. You walked into it with the swarms around you like a cloak. It closed. This world never saw you again." },
			keep = { label = "Keep it, and live", log = "(non-canon) You told them: not yet. They hummed, disappointed, and settled, and you went out for breakfast." },
		},
	},
	-- ── LEGIA, MONARCH OF THE BEGINNING ──
	{
		key = "legia",
		title = "the Monarch of the Beginning",
		stat = "strength",
		kindFoe = "foe_giants",
		breakFoe = "foe_golems",
		rival = "Aiko Morita, the frost vessel",
		gain = { vitality = 40 },
		returnCost = { strength = -14, vitality = -100 },
		c1 = {
			title = "The Floor Cracks",
			text = "A year since the crown (non-canon). You're two centimetres taller than you were. The kitchen tiles crack where you stand too long. Door handles come off in your hand. You've started walking very, very carefully.",
			hold = { label = "Learn to stay your own size", win = "(non-canon) You learned to keep the weight inside, folded small. The tiles stopped cracking. Mostly.", lose = "(non-canon) You tried. You grew another centimetre that month and broke the bathroom door." },
			loose = { label = "Let it grow, in the deep Gates", stats = { strength = 4, vitality = 30 }, log = "(non-canon) In the deep Gates, where nobody could see, you let yourself be as big as it wanted. It wanted to be very big." },
			tell = { label = "Tell one person the truth", log = "(non-canon) You told them. They measured you against the door frame, the way you do with children, and drew a line. Every year since, they draw another." },
		},
		c2 = {
			title = "The Giants Wake",
			text = "In a deep S-rank Gate, the giants put down their clubs (non-canon). Then the next Gate's do. Giants bound in mana, each one as tall as a building, come to the mouths of their Gates and kneel when you pass, and wait to be told what they're for.",
			take = { label = "Take them as your own", log = "(non-canon) You raised your hand, and the ground shook as they stood. You have giants now. The seismologists have questions." },
			bind = { label = "Bind them to guard their own Gates", win = "(non-canon) You gave them one command: nothing gets out. Nothing ever has, since.", lose = "(non-canon) You told them to stay. They walk behind you instead, very slowly, a long way back, so the ground only trembles a little." },
			send = { label = "Send them back into the deep", win = "(non-canon) You told them to go home in a voice like a landslide. They went. The power grumbled for a month.", lose = "(non-canon) Giants are stubborn. They argued it with their fists, and in the end they stayed by their Gates, guarding them, as if that had been your order all along." },
		},
		c3 = {
			title = "The Reading",
			text = "The Association re-measures you (non-canon). The deep Gates near you have stopped breaking, and the chair you're sitting in is creaking. The technician asks you, nervously, to stand.",
			measure = { label = "Let them measure you", log = "(non-canon) S, and climbing, until the reader cracked down the middle. You're S-rank now, officially, with a sealed note in the file and a bill for the reader." },
			cover = { label = "Let them file it as a reawakening", log = "(non-canon) A late reawakening, they wrote, very rare. You agreed, and bought them a new chair." },
			tell = { label = "Tell them exactly what you are", win = "(non-canon) The branch director listened, then asked whether the giants could hold up a collapsing tower. They can. You work together now.", lose = "(non-canon) She listened, and her face went grey, and the Association started measuring the ground under your building every week." },
		},
		c4 = {
			title = "The Beginning It Remembers",
			text = "It remembers the first mountains (non-canon), rising out of a world so young nothing in it had a name yet, and giants walking across it like weather. It shows you the beginning, over and over. It's the oldest thing you've ever seen. The memory always stops before the end.",
			look = { label = "Walk further into the beginning", log = "(non-canon) You walked its first mornings every night. You understand stone now, the way it thinks. People seem very small, and very quick." },
			hold = { label = "Face it, and keep it at arm's length", win = "(non-canon) You learned to visit the beginning like a museum: amazed, and careful, and glad to come home.", lose = "(non-canon) The beginning is very big, and you are not. Some days you forget your neighbours' names, they seem so small." },
		},
		c5 = {
			title = "The Hunters Come",
			text = "A coalition of guilds has seen what you're becoming and decided to stop it while they still can (non-canon). Four S-ranks and a team behind them, waiting in the empty lot across from your building at dawn, with every earth-mage they could find.",
			fight = { label = "Go down and meet them", foe = "A guild coalition's strike team", win = "(non-canon) The lot became a valley, then a lot again. Nobody died. None of them will ever stand on open ground again without checking it.", lose = "(non-canon) Four S-ranks dig deep. They left you half-buried in the lot, with the power rumbling." },
			talk = { label = "Sit down on the ground and talk", win = "(non-canon) You sat down so you'd be their size and talked until the sun was high. Their leader ended up asking how the giants keep the Gates closed.", lose = "(non-canon) Someone panicked. The lot is a valley now, permanently." },
			leave = { label = "Be gone before they arrive", log = "(non-canon) You left in the night, carefully, so the ground wouldn't shake. A new city. Reinforced floors." },
		},
		c6 = {
			title = "The Quake",
			text = "A Gate opens deep under the city and the ground starts to move (non-canon): golems of living rock coming up through the foundations, towers tilting. You can feel the deep ground. You could hold it still, or take it, all of it, and let the city stand on ground that answers to you.",
			protect = { label = "Hold the ground still with your own hands", foe = "A quake from below", win = "(non-canon) You knelt with both hands on the street and held the ground still for a day and a night while the Association cleared the towers. Not one fell.", lose = "(non-canon) You held most of it. One tower went. The rest stood." },
			rule = { label = "Take the deep ground, and the Gate under it", log = "(non-canon) The ground went still at your word, and stays still. The city stands on your ground now, and its engineers ask your permission to dig." },
			aside = { label = "Let the Association handle it", log = "(non-canon) You felt every tremor in your bones and stayed where you were. The Association handled it. Not every building." },
		},
		c7 = {
			title = "The Frost Vessel",
			text = "It starts snowing in your living room (non-canon), and then she's there: Aiko Morita, once a Mage from Sapporo, with frost in her hair. Another dead Monarch's power found her, the cold one. 'Stone cracks in the cold,' she says. 'Shall we find out how much?'",
			fight = { label = "Settle it now", win = "(non-canon) Stone cracks in the cold. Mountains don't. She left through the window, shivering, and won't be back.", lose = "(non-canon) Ice in every crack. You'll be finding frost in your joints for a year." },
			pact = { label = "Offer a pact", win = "(non-canon) Stone and frost: the Gates stay shut, the people stay safe. She agreed. She leaves snow on your doorstep on your birthday.", lose = "(non-canon) She smiled, and the snow kept falling, and she said she'd think about it." },
			walk = { label = "Open the door for her", log = "(non-canon) You opened the door and waited. She went. You feel the cold at the edge of the city sometimes, always watching." },
		},
		c8 = {
			title = "Too Small to See",
			text = "Twelve years (non-canon). You've grown another hand's width. You can't remember your neighbours' names. They're so small, and they move so fast, and they're gone so quickly. The power has been so patient with you. It's waiting for you to stop noticing them at all.",
			hold = { label = "Hold on to who you are" },
			late = { label = "Hold on to what's left of who you are" },
			holdWin = "(non-canon) You learned every name in your building again, and wrote them on the inside of your hand, and said them every morning. You were still you, and still your size.",
			holdLose = "(non-canon) You wrote the names down. By evening the ink had faded, and so had the names.",
			give = { label = "Let it grow a little more", stats = { strength = 8, vitality = 60 }, log = "(non-canon) You let it. You're stronger than anything alive. You don't know anyone's name any more, and from up here it hardly matters." },
		},
		c9 = {
			title = "The Last Giant",
			text = "The vessels are finding each other (non-canon), and when two meet, a city has a very bad night. Aiko Morita sends word: someone has to end the vessels' war before it ends the Gates' cities for them.",
			endit = { label = "End it", foe = "The other vessels", win = "(non-canon) It took a year. When it was done there were no more vessels fighting over the Gates, only you and the giants and the very old ground.", lose = "(non-canon) The last of them was quicker than a mountain. You lived. The war didn't end." },
			together = { label = "End it together, with Aiko Morita", foe = "What's left of the war's armies", win = "(non-canon) Stone and frost, through the last Gate where the war's leftovers had gathered. When you came out, the vessels' war was over, and it was snowing on the mountains you'd raised.", lose = "(non-canon) You held the Gate together until it closed on its own. Neither of you is sure it's over." },
			leave = { label = "Let the vessels fight it out without you", log = "(non-canon) You kept your own city's ground still. The war went on elsewhere, and then you stopped hearing about it." },
		},
		c10 = {
			title = "What the Beginning Was For",
			text = "Sixteen years a king (non-canon). Every giant behind every Gate knows your footsteps, and the ground of half the world leans towards you. You've started asking what it was all for.",
			guard = { label = "Guard this city, for as long as you live", log = "(non-canon) You decided it was for the city. Its ground is still, its towers stand, and you walk its streets every night, very carefully, saying the names of everyone you pass." },
			kingdom = { label = "Rule openly, with the giants at your back", log = "(non-canon) A King of Giants on this side of the Gates: a territory, a treaty, mountains where there weren't any. The world negotiates with the ground now." },
			wander = { label = "Walk away from people, into the mountains", log = "(non-canon) You went into the high mountains, where you can be as big as you are and nobody has to be small next to you. The giants visit. The ground is happy." },
			live = { label = "None of it: just keep living", log = "(non-canon) You decided it didn't need to be for anything. The line on the door frame is very high now. They keep drawing it." },
		},
		c11 = {
			title = "The Crown at the Last",
			text = "Eighteen years (non-canon). The power is the oldest thing there is, and it asks, as patient as bedrock: will you grow the rest of the way, or let it go?",
			giveback = { label = "Open your hands and give it back", win = "(non-canon) You knelt in the deep Gate where it first spoke and opened your hands. The weight lifted, all of it, and you were your own size again: small enough to be hurt, small enough to know everyone's name.", lose = "(non-canon) You opened your hands, and the weight didn't lift. It settled the rest of the way instead." },
			surrender = { label = "Grow the rest of the way", log = "(non-canon) You grew until there was nothing small left in you at all, not even you." },
			beyond = { label = "Go through the Gate that's waited for you", log = "(non-canon) A Gate as tall as a mountain has stood open behind the deep Gates for years. You walked into it with the giants behind you. It closed. This world never saw you again." },
			keep = { label = "Keep it, and live", log = "(non-canon) You told it: not yet. It rumbled, and settled, and you went to work, ducking under the door." },
		},
	},
	-- ── TARNAK, MONARCH OF IRON BODY ──
	{
		key = "tarnak",
		title = "the Monarch of Iron Body",
		stat = "vitality",
		kindFoe = "foe_high_orcs",
		breakFoe = "foe_orcs",
		rival = "Daniel Okafor, the beast's vessel",
		gain = { vitality = 40 },
		returnCost = { vitality = -120, strength = -10 },
		c1 = {
			title = "The Broken Chair",
			text = "A year since the crown (non-canon). Chairs break under you. Your skin goes grey when you're startled. When your oldest friend hugged you at the station, you felt it the way you'd feel a hug through a suit of armour: a pressure, very far away.",
			hold = { label = "Learn to keep the iron in", win = "(non-canon) You learned to keep the iron under the skin, where nobody can see it. Chairs survive you now. Most hugs reach you.", lose = "(non-canon) You tried. The iron spread anyway, a little each week, grey at your wrists and your neck." },
			loose = { label = "Let it harden, in the war band Gates", stats = { vitality = 40, strength = 4 }, log = "(non-canon) You went into orc Gates and let them break their axes on you. Every axe made the iron a little thicker." },
			tell = { label = "Tell one person the truth", log = "(non-canon) You told them. They knocked on your arm, like a door, and it rang, and you both laughed until you couldn't breathe." },
		},
		c2 = {
			title = "The Horde Stands to Attention",
			text = "War band Gates stop breaking near you (non-canon). Instead their hordes march out in ranks and stand to attention in the street: orcs, ogres, high orcs, things with too many arms, all bound in mana, waiting for their king to tell them what they're for.",
			take = { label = "Take them as your horde", log = "(non-canon) You beat your chest once and they roared once, all of them together. You have a horde now. It drills in a quarry outside the city and is very proud of its marching." },
			bind = { label = "Bind them to guard their own Gates", win = "(non-canon) One command: nothing leaves. They guard their Gates like soldiers guard a border, which is to say perfectly and very loudly.", lose = "(non-canon) You told them to stay. They march behind you instead, at a respectful distance, in step." },
			send = { label = "Send them back into the Gates", win = "(non-canon) You told them to go home in a voice like a forge. They went, in good order. The iron grumbled for a month.", lose = "(non-canon) A horde has its own ideas about honour, and argued them with axes. In the end they stayed by their Gates, guarding them, as if that had been your order." },
		},
		c3 = {
			title = "The Reading",
			text = "The Association re-measures you (non-canon). The war band Gates near you have gone quiet, and somebody wants to know why. The technician's needle bends against your arm.",
			measure = { label = "Let them measure you", log = "(non-canon) S, and climbing, until the reader started smoking. You're S-rank now, officially, with a sealed note in the file and a lot of bent needles." },
			cover = { label = "Let them file it as a reawakening", log = "(non-canon) A late reawakening, the file says. Very rare. You agreed, and rolled your sleeve back down over the grey." },
			tell = { label = "Tell them exactly what you are", win = "(non-canon) The branch director listened, then asked whether the horde could hold a line at a Dungeon Break. It can. You work together now.", lose = "(non-canon) She listened, and stood up very slowly, and the Association started sending someone to count the horde every week." },
		},
		c4 = {
			title = "The Wars It Remembers",
			text = "It remembers iron halls and war drums (non-canon), and a horde that marched across a world and never once retreated, and a king at the front of it whom nothing could break. It shows you the wars every night. The memory always stops before the end.",
			look = { label = "March further into the wars", log = "(non-canon) You marched with the old horde every night. You understand iron now, and drums, and orders. You've started giving them at work." },
			hold = { label = "Face them, and keep them at arm's length", win = "(non-canon) You learned to watch the wars like an old film: loud, and long ago, and somebody else's.", lose = "(non-canon) The drums followed you out of the dream. Some mornings you wake up already standing at attention." },
		},
		c5 = {
			title = "The Hunters Come",
			text = "A coalition of guilds wants to know if the iron can be broken (non-canon). Four S-ranks and a team behind them, waiting in the train yard by your building at dawn, with every weapon that has ever been sharpened.",
			fight = { label = "Walk out and let them try", foe = "A guild coalition's strike team", win = "(non-canon) They tried everything. You stood there. When they were tired, you sent them home. Nobody died, and none of them sleeps well.", lose = "(non-canon) Iron dents, it turns out, if enough S-ranks hit it. You walked home very slowly." },
			talk = { label = "Walk out with your hands open and talk", win = "(non-canon) You talked while the horde stood silent behind you. By the end their leader was asking whether the horde could hold a gate line. It can.", lose = "(non-canon) Someone swung first. The train yard is closed for repairs." },
			leave = { label = "Be gone before they arrive", log = "(non-canon) You marched out in the night with the horde in step behind you. A new city. Sturdier chairs." },
		},
		c6 = {
			title = "The Siege",
			text = "A war band Gate breaks in the industrial district (non-canon): a horde of orcs besieging the factories with the night shift still inside. They're your kind. If you beat the drum, they'd stand to attention, and the district would be yours, and everyone in it would know whose drum keeps them safe.",
			protect = { label = "Stand at the factory gates yourself", foe = "A war band's siege", win = "(non-canon) You stood at the gates all night and nothing got past you. The night shift went home at dawn. They don't know whom to thank.", lose = "(non-canon) You held the main gate. They came over the back wall. Most of the night shift got out." },
			rule = { label = "Beat the drum, and take the district", log = "(non-canon) One beat, and the horde stood to attention in the middle of the siege. The district is yours now. The factory owners send you a share, very respectfully." },
			aside = { label = "Let the Association handle it", log = "(non-canon) You stood at your window with the iron creeping up your arms. The Association handled it. Not all of it." },
		},
		c7 = {
			title = "The Beast's Vessel",
			text = "He's waiting on your roof (non-canon): Daniel Okafor, once a Ranger from Lagos, crouched on the railing like something that's never needed to balance. Another dead Monarch's power found him, the hungry one. 'Iron,' he says, and smiles too widely. 'I've always wanted to bite iron.'",
			fight = { label = "Settle it now", win = "(non-canon) He bit iron. It didn't go well for his teeth. He left over the rooftops and won't be back.", lose = "(non-canon) He was faster than you'd known anything could be. You're still finding claw marks in the iron." },
			pact = { label = "Offer a pact", win = "(non-canon) Iron and fang: the Gates stay shut, the people stay safe. He shook your hand and winced. 'Cold,' he said.", lose = "(non-canon) He laughed and said he'd think about it, and he was gone before you saw him move." },
			walk = { label = "Go back inside", log = "(non-canon) You went inside and locked a door that wouldn't stop him. He didn't come in. You hear him howling at the edge of the city sometimes." },
		},
		c8 = {
			title = "The Iron Heart",
			text = "Twelve years (non-canon). Your friend called with terrible news last night, and you listened, and said the right things, and felt nothing at all. The iron has reached your heart. It's been so kind: nothing hurts any more. Nothing.",
			hold = { label = "Hold on to who you are" },
			late = { label = "Hold on to what's left of who you are" },
			holdWin = "(non-canon) You went to your friend and sat with them for a week, until something under the iron finally cracked, and it hurt, and it was yours.",
			holdLose = "(non-canon) You went to your friend and sat with them. It was like watching someone cry through very thick glass.",
			give = { label = "Let the iron finish the job", stats = { vitality = 80, strength = 6 }, log = "(non-canon) You let it. Nothing can hurt you now. Nothing can reach you either, and you've stopped wanting it to." },
		},
		c9 = {
			title = "The Last March",
			text = "The vessels are finding each other (non-canon), and when two meet, a city has a very bad night. Daniel Okafor sends word: someone has to end the vessels' war before it ends the Gates' cities for them.",
			endit = { label = "End it", foe = "The other vessels", win = "(non-canon) It took a hard year. When it was done there were no more vessels fighting over the Gates, only you and the horde and the drums.", lose = "(non-canon) The last of them found the crack in the iron. You lived. The war didn't end." },
			together = { label = "End it together, with Daniel Okafor", foe = "What's left of the war's armies", win = "(non-canon) Iron and fang, through the last Gate where the war's leftovers had gathered. When you marched out, the vessels' war was over, and the horde sang the whole way home.", lose = "(non-canon) You held the Gate together until it closed on its own. Neither of you is sure it's over." },
			leave = { label = "Let the vessels fight it out without you", log = "(non-canon) You kept your own city's Gates under guard. The war went on elsewhere, and then you stopped hearing about it." },
		},
		c10 = {
			title = "What the Iron Was For",
			text = "Sixteen years a king (non-canon). Every horde behind every Gate knows your drum. You've started asking what it was all for.",
			guard = { label = "Guard this city, for as long as you live", log = "(non-canon) You decided it was for the city. The horde holds every gate line in it, and you stand on the worst one yourself, every night." },
			kingdom = { label = "Rule openly, with the horde at your back", log = "(non-canon) A King of the Monstrous Humanoids on this side of the Gates: a territory, a treaty, a horde that marches in parades. The world negotiates with iron now." },
			wander = { label = "Walk away from people, into the wild places", log = "(non-canon) You marched into the empty steppe with the horde, where nobody has to be afraid of an iron king. The drums carry a long way out there." },
			live = { label = "None of it: just keep living", log = "(non-canon) You decided it didn't need to be for anything. You bought sturdier chairs and went back to work." },
		},
		c11 = {
			title = "The Crown at the Last",
			text = "Eighteen years (non-canon). The iron is very old now, and so are you, and it asks, grinding: will you let it finish, or let it go?",
			giveback = { label = "Open your hands and give it back", win = "(non-canon) You knelt in the Gate where it first spoke and opened your hands. The iron ran out of you like rain off a roof, and the first thing you felt was a cold wind on your face, and it was wonderful, and you were only yourself.", lose = "(non-canon) You opened your hands, and the iron didn't run. It closed over the last of you instead." },
			surrender = { label = "Let the iron finish", log = "(non-canon) It finished. Iron all the way through, and nobody inside it any more to be hurt, or to be anything." },
			beyond = { label = "Go through the Gate that's waited for you", log = "(non-canon) A Gate with iron doors has stood open in the quarry for years. You marched into it with the horde behind you. The doors closed. This world never saw you again." },
			keep = { label = "Keep it, and live", log = "(non-canon) You told it: not yet. It ground its teeth, and settled, and you went to sit very carefully on a chair." },
		},
	},
}

local cards = {}
local add = function(e)
	table.insert(cards, beat(e))
end

for _, m in REIGNS do
	local k = m.key
	local crown = "fate_monarch_" .. k
	local function id(n: number): string
		return string.format("mr_%s_%02d", k, n)
	end
	local function nxt(n: number, years: number): any
		return { event = id(n), inYears = years }
	end
	local KILLED = "Killed in the reign of " .. m.title .. " (non-canon)"
	local function when(extra: { string }?): any
		local f = { crown, "sgm_crowned" }
		for _, x in extra or {} do
			table.insert(f, x)
		end
		return { flags = f, notFlags = { "mr_reign_over" } }
	end
	local held, kind = "mr_" .. k .. "_held", "mr_" .. k .. "_kind"
	local authorities = (MonarchSkills and MonarchSkills.byMonarch and MonarchSkills.byMonarch[k]) or {}

	-- 01 holding the power
	local c = m.c1
	add({
		id = id(1),
		title = c.title,
		text = c.text,
		tags = { "strange" },
		when = when(),
		choices = {
			{
				label = c.hold.label,
				hint = "(non-canon) Willpower against the power you took.",
				clash = { stat = "willpower", foe = "The power, wanting out", coins = 3, base = 20, coinPower = 6, fixed = true },
				win = { willpower = 4, sanity = 2, setFlags = flags(held), schedule = nxt(2, 1), log = c.hold.win },
				lose = { sanity = -6, setFlags = flags(held, "mr_hold_1"), schedule = nxt(2, 1), log = c.hold.lose },
			},
			{ label = c.loose.label, hint = "(non-canon) Stronger, and a little less yourself.", result = merge(c.loose.stats, { sanity = -4, setFlags = flags(held, "mr_hold_1"), schedule = nxt(2, 1), log = c.loose.log }) },
			{ label = c.tell.label, result = { charisma = 2, sanity = 4, setFlags = flags(held, "mr_confided"), schedule = nxt(2, 1), log = c.tell.log } },
		},
	})

	-- 02 the kind gathers
	c = m.c2
	add({
		id = id(2),
		title = c.title,
		text = c.text,
		tags = { "strange" },
		when = when(),
		choices = {
			{ label = c.take.label, hint = "(non-canon) Followers bound in mana. Opens the second path of authorities.", result = { charisma = 3, sanity = -3, setFlags = flags(kind, "mr_" .. k .. "_followers", "mr_followers"), schedule = nxt(3, 1), log = c.take.log } },
			{
				label = c.bind.label,
				hint = "(non-canon) Opens the second path of authorities either way.",
				clash = { stat = "willpower", foe = "A king's whole kind", coins = 3, base = 22, coinPower = 7, fixed = true },
				win = { willpower = 3, sanity = 2, setFlags = flags(kind, "mr_" .. k .. "_bound", "mr_bound"), schedule = nxt(3, 1), log = c.bind.win },
				lose = { sanity = -4, setFlags = flags(kind, "mr_" .. k .. "_followers", "mr_followers"), schedule = nxt(3, 1), log = c.bind.lose },
			},
			{
				label = c.send.label,
				hint = "(non-canon) A fight. If you win, the second path stays closed.",
				clash = { stat = m.stat, foe = "Your kind, refusing to go", enemy = m.kindFoe, coins = 4, base = 34, coinPower = 10, fight = true, fixed = true },
				win = { willpower = 4, sanity = 4, setFlags = flags("mr_" .. k .. "_refused_kind"), schedule = nxt(3, 1), log = c.send.win },
				lose = { vitality = { -150, -60 }, sanity = -4, setFlags = flags(kind, "mr_" .. k .. "_bound", "mr_bound"), schedule = nxt(3, 1), cause = KILLED, log = c.send.lose },
			},
		},
	})

	-- 03 measured: S-rank either way
	c = m.c3
	add({
		id = id(3),
		title = c.title,
		text = c.text,
		when = when(),
		choices = {
			{ label = c.measure.label, hint = "(non-canon) S-rank, and the Association knows something.", result = { form = "hunter_s", setFlags = flags("mr_measured", "mr_known"), schedule = nxt(4, 1), log = c.measure.log } },
			{ label = c.cover.label, hint = "(non-canon) S-rank, and a secret to keep.", result = { form = "hunter_s", sanity = -2, setFlags = flags("mr_measured", "mr_hidden"), schedule = nxt(4, 1), log = c.cover.log } },
			{
				label = c.tell.label,
				hint = "(non-canon) S-rank either way. How they take it is up to you.",
				clash = { stat = "charisma", foe = "The Association's fear", coins = 3, base = 14, coinPower = 5 },
				win = { form = "hunter_s", charisma = 3, sanity = 3, setFlags = flags("mr_measured", "mr_known", "mr_trusted"), schedule = nxt(4, 1), log = c.tell.win },
				lose = { form = "hunter_s", sanity = -4, setFlags = flags("mr_measured", "mr_known", "mr_feared"), schedule = nxt(4, 1), log = c.tell.lose },
			},
		},
	})

	-- 04 the memories
	c = m.c4
	add({
		id = id(4),
		title = c.title,
		text = c.text,
		tags = { "strange" },
		when = when(),
		choices = {
			{ label = c.look.label, hint = "(non-canon) Opens the third path of authorities, and it takes something.", result = { intelligence = 4, sanity = -6, setFlags = flags("mr_" .. k .. "_memory", "mr_hold_2"), schedule = nxt(5, 2), log = c.look.log } },
			{
				label = c.hold.label,
				hint = "(non-canon) Opens the third path either way.",
				clash = { stat = "willpower", foe = "A dead king's memories", coins = 3, base = 24, coinPower = 7, fixed = true },
				win = { willpower = 3, sanity = 2, setFlags = flags("mr_" .. k .. "_memory"), schedule = nxt(5, 2), log = c.hold.win },
				lose = { sanity = -8, setFlags = flags("mr_" .. k .. "_memory", "mr_hold_2"), schedule = nxt(5, 2), log = c.hold.lose },
			},
		},
	})

	-- 05 the Hunters come
	c = m.c5
	add({
		id = id(5),
		title = c.title,
		text = c.text,
		tags = { "danger", "strange" },
		when = when(),
		choices = {
			{
				label = c.fight.label,
				hint = "(non-canon) Four S-ranks and a team. You'll be feared after.",
				clash = { stat = m.stat, foe = c.fight.foe, enemy = "rogue_hunter", coins = 4, base = 46, coinPower = 12, fight = true, fixed = true },
				win = { [m.stat] = 4, sanity = -6, setFlags = flags("mr_tested", "mr_feared"), schedule = nxt(6, 2), log = c.fight.win },
				lose = { vitality = { -260, -120 }, sanity = -8, setFlags = flags("mr_tested"), schedule = nxt(6, 2), cause = KILLED, log = c.fight.lose },
			},
			{
				label = c.talk.label,
				hint = "(non-canon) If it goes wrong, it goes wrong all at once.",
				clash = { stat = "charisma", foe = "Four frightened S-ranks", coins = 3, base = 18, coinPower = 6 },
				win = { charisma = 4, sanity = 4, setFlags = flags("mr_tested", "mr_trusted"), schedule = nxt(6, 2), log = c.talk.win },
				lose = { vitality = { -160, -60 }, sanity = -6, setFlags = flags("mr_tested", "mr_feared"), schedule = nxt(6, 2), cause = KILLED, log = c.talk.lose },
			},
			{ label = c.leave.label, hint = "(non-canon) A new city.", result = { district = "random", sanity = -3, setFlags = flags("mr_tested", "mr_fled"), schedule = nxt(6, 2), log = c.leave.log } },
		},
	})

	-- 06 ruling or protecting
	c = m.c6
	add({
		id = id(6),
		title = c.title,
		text = c.text,
		tags = { "danger", "strange" },
		when = when(),
		choices = {
			{
				label = c.protect.label,
				hint = "(non-canon) Protect them, with your own hands.",
				clash = { stat = m.stat, foe = c.protect.foe, enemy = m.breakFoe, coins = 4, base = 48, coinPower = 12, fight = true, fixed = true },
				win = { charisma = 5, sanity = 4, money = { 200, 600 }, setFlags = flags("mr_guardian", "mr_trusted"), schedule = nxt(7, 2), log = c.protect.win },
				lose = { vitality = { -240, -100 }, sanity = -6, setFlags = flags("mr_guardian"), schedule = nxt(7, 2), cause = KILLED, log = c.protect.lose },
			},
			{ label = c.rule.label, hint = "(non-canon) Rule them. Needs your kind at your back.", requires = { flags = { kind } }, result = { money = { 400, 1200 }, sanity = -5, setFlags = flags("mr_ruler", "mr_feared"), schedule = nxt(7, 2), log = c.rule.log } },
			{ label = c.aside.label, result = { sanity = -4, setFlags = flags("mr_stood_aside"), schedule = nxt(7, 2), log = c.aside.log } },
		},
	})

	-- 07 the other vessel
	c = m.c7
	add({
		id = id(7),
		title = c.title,
		text = c.text,
		tags = { "danger", "strange" },
		when = when(),
		choices = {
			{
				label = c.fight.label,
				hint = "(non-canon) Another Monarch's vessel.",
				clash = { stat = m.stat, foe = m.rival, enemy = "rogue_hunter", coins = 5, base = 52, coinPower = 13, fight = true, fixed = true },
				win = { sanity = -4, setFlags = flags("mr_rival_met", "mr_rival_beaten"), schedule = nxt(8, 2), log = c.fight.win },
				lose = { vitality = { -280, -130 }, sanity = -8, setFlags = flags("mr_rival_met", "mr_rival_lost"), schedule = nxt(8, 2), cause = KILLED, log = c.fight.lose },
			},
			{
				label = c.pact.label,
				clash = { stat = "charisma", foe = "Another vessel's pride", coins = 3, base = 20, coinPower = 6 },
				win = { charisma = 3, sanity = 3, setFlags = flags("mr_rival_met", "mr_rival_ally"), schedule = nxt(8, 2), log = c.pact.win },
				lose = { sanity = -3, setFlags = flags("mr_rival_met", "mr_rival_wary"), schedule = nxt(8, 2), log = c.pact.lose },
			},
			{ label = c.walk.label, result = { willpower = 2, setFlags = flags("mr_rival_met"), schedule = nxt(8, 2), log = c.walk.log } },
		},
	})

	-- 08 the crown's weight: losing yourself
	c = m.c8
	local kept = { sanity = 10, willpower = 4, setFlags = flags("mr_self_kept"), schedule = nxt(9, 2), log = c.holdWin }
	local lost = { sanity = -12, setFlags = flags("mr_hold_3"), schedule = nxt(9, 2), log = c.holdLose }
	add({
		id = id(8),
		title = c.title,
		text = c.text,
		tags = { "strange" },
		when = when(),
		choices = {
			{
				label = c.hold.label,
				hint = "(non-canon) If you lose, it takes more of you.",
				requires = { notFlags = { "mr_hold_2" } },
				clash = { stat = "willpower", foe = "The crown's weight", coins = 4, base = 26, coinPower = 8, fixed = true },
				win = merge(kept),
				lose = merge(lost),
			},
			{
				label = c.late.label,
				hint = "(non-canon) You let its memories in once. Harder now.",
				requires = { flags = { "mr_hold_2" } },
				clash = { stat = "willpower", foe = "The crown's weight, and its memories", coins = 4, base = 32, coinPower = 9, fixed = true },
				win = merge(kept),
				lose = merge(lost),
			},
			{ label = c.give.label, hint = "(non-canon) Stronger. Less of you.", result = merge(c.give.stats, { sanity = -10, setFlags = flags("mr_hold_3"), schedule = nxt(9, 2), log = c.give.log }) },
		},
	})

	-- 09 the last vessel: the vessels' war
	c = m.c9
	add({
		id = id(9),
		title = c.title,
		text = c.text,
		tags = { "danger", "strange" },
		when = when({ "mr_rival_met" }),
		choices = {
			{
				label = c.endit.label,
				hint = "(non-canon) Every vessel who wants a war.",
				clash = { stat = m.stat, foe = c.endit.foe, enemy = "rogue_hunter", coins = 5, base = 58, coinPower = 14, fight = true, fixed = true },
				win = { money = { 800, 2400 }, sanity = -4, setFlags = flags("fate_reign_last_vessel"), schedule = nxt(10, 2), log = c.endit.win },
				lose = { vitality = { -300, -140 }, sanity = -8, schedule = nxt(10, 2), cause = KILLED, log = c.endit.lose },
			},
			{
				label = c.together.label,
				hint = "(non-canon) Needs the pact.",
				requires = { flags = { "mr_rival_ally" } },
				clash = { stat = m.stat, foe = c.together.foe, enemy = "gate_s", coins = 5, base = 54, coinPower = 13, fight = true, fixed = true },
				win = { money = { 600, 1800 }, sanity = 4, setFlags = flags("fate_reign_last_vessel", "mr_guardian"), schedule = nxt(10, 2), log = c.together.win },
				lose = { vitality = { -280, -130 }, sanity = -6, schedule = nxt(10, 2), cause = KILLED, log = c.together.lose },
			},
			{ label = c.leave.label, result = { sanity = 2, schedule = nxt(10, 2), log = c.leave.log } },
		},
	})

	-- 10 what the reign was for
	c = m.c10
	add({
		id = id(10),
		title = c.title,
		text = c.text,
		when = when(),
		choices = {
			{ label = c.guard.label, hint = "(non-canon) You've stood in front of a city before.", requires = { flags = { "mr_guardian" } }, result = { charisma = 4, sanity = 6, setFlags = flags("fate_reign_guardian"), schedule = nxt(11, 2), log = c.guard.log } },
			{ label = c.kingdom.label, hint = "(non-canon) Needs your kind at your back.", requires = { flags = { kind } }, result = { money = { 600, 2000 }, sanity = -2, setFlags = flags("fate_reign_kingdom"), schedule = nxt(11, 2), log = c.kingdom.log } },
			{ label = c.wander.label, hint = "(non-canon) Away from everyone.", result = { district = "random", sanity = 6, charisma = -3, setFlags = flags("fate_reign_wanderer"), schedule = nxt(11, 2), log = c.wander.log } },
			{ label = c.live.label, result = { sanity = 3, schedule = nxt(11, 2), log = c.live.log } },
		},
	})

	-- 11 the crown at the last
	c = m.c11
	add({
		id = id(11),
		title = c.title,
		text = c.text,
		tags = { "strange" },
		when = when(),
		choices = {
			{
				label = c.giveback.label,
				hint = "(non-canon) Only someone who still knows who they are can. Every authority goes with it. If your will breaks, it takes you.",
				requires = { flags = { "mr_self_kept" } },
				clash = { stat = "willpower", foe = "A dead king's will, eighteen years strong", coins = 4, base = 30, coinPower = 8, fixed = true },
				win = merge(m.returnCost, { sanity = 15, willpower = 6, removeTrait = authorities, setFlags = flags("fate_reign_returned", "mr_reign_over"), log = c.giveback.win }),
				lose = { setFlags = flags("fate_reign_consumed"), die = "Consumed by the power of " .. m.title .. ", eighteen years into the reign (non-canon)", log = c.giveback.lose },
			},
			{ label = c.surrender.label, hint = "(non-canon) Your life ends here.", requires = { flags = { "mr_hold_3" } }, result = { setFlags = flags("fate_reign_consumed"), die = "Consumed by the power of " .. m.title .. ", eighteen years into the reign (non-canon)", log = c.surrender.log } },
			{ label = c.beyond.label, hint = "(non-canon) Your life in this world ends here.", result = { setFlags = flags("fate_reign_beyond"), die = "Went through the Gate that had waited for them, to rule beyond it as " .. m.title .. " (non-canon)", log = c.beyond.log } },
			{ label = c.keep.label, result = merge(m.gain, { sanity = 2, setFlags = flags("mr_kept_crown"), log = c.keep.log }) },
		},
	})
end

return cards
