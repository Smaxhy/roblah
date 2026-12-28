--[[
	OLD CARDS YOU PLAY (BitLeveling, ORIGINAL GAME CONTENT): important cards that were only read before there was a
	word for it (docs/CONTENT_GUIDE.md, "A card you play"; every field is at the top of Engine/Scenes). What each
	choice brings stays in the card's own file; here is only how you get to it. All of them are soft: played when
	nothing was for three years, and read like any other card else.
	Installed by Games/BitLeveling after everything that adds cards. tests/tales_check looks at them.
]]

local Played = {}

local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
local CHILD = { name = "The small person", title = "From downstairs", age = 7, look = { figure = "feminine", hairDye = "black", skin = "light", eyes = "dark", build = "slim", top = "hoodie", topColor = "yellow", bottom = "jeans" } }

Played.list = {
	-- ── home ──
	fam_new_sibling = {
		kind = "talk", who = { rel = "mother" }, start = "a",
		nodes = {
			a = { say = "Well? Come and look. You can come closer than that. It doesn't bite. It hasn't got anything to bite with.", mood = "tired", replies = {
				{ "'Is it always that colour?'", to = "colour", warm = 1 },
				{ "'What does it do?'", to = "does" },
				{ "'When is it going back?'", to = "back" },
			} },
			colour = { say = "You were that colour. You were louder, too. Sit down on the bed, right back. Now put your arms like this.", mood = "smile", replies = {
				{ "Put your arms like that", ends = 1 },
				{ "'I'll drop it.'", to = "drop", warm = 1 },
			} },
			does = { say = "It sleeps, and then it shouts, and then it sleeps. In about ten years, it'll take your things without asking. Would you like a turn?", mood = "smirk", replies = {
				{ "'A short turn.'", ends = 1 },
				{ "'Which things?'", to = "back" },
			} },
			back = { say = "It isn't going back. I asked. They said that I couldn't send you back either, and look how that went.", mood = "playful", replies = {
				{ "'Fine. Give it here.'", ends = 1 },
				{ "Go to your room, and guard your things", ends = 2 },
			} },
			drop = { say = "I thought so too, with you. I sat still for four hours. My tea went cold in front of me. You won't drop it.", mood = "soft", replies = {
				{ "Sit very still", ends = 1 },
				{ "'I'd rather just look.'", ends = { { 2, 1 }, { -9, 2 } } },
			} },
		},
	},
	fam_moving_out = {
		kind = "look", most = 3, line = "The agent's outside, on the phone. You've got the room to yourself for a minute.",
		spots = {
			{ id = "window", name = "The one window", prop = "photo", say = "There's a wall outside, and over the wall there's a tree, and somebody's put a chair under the tree. You could look at that every day." },
			{ id = "kettle", name = "The kettle", prop = "kettle", say = "The last people left it behind. There's a note on it: 'Kick it.' You kick it. It works. That's the first thing in here that's yours." },
			{ id = "key", name = "The key", prop = "key", say = "It's lighter than you thought. You try it in the lock, twice, for the sound. At home nobody's ever given you a key. There was always somebody in." },
			{ id = "lunchbox", name = "Your lunchbox", prop = "lunchbox", say = "You didn't pack it. It's got your name on it, in that writing, and it's still warm. There's enough in there for two." },
		},
	},
	fam_parents_retire = {
		kind = "look", most = 2, line = "They're both asleep on the sofa, sitting up, with their coats on. It's six o'clock.",
		spots = {
			{ id = "boots", name = "By the door", prop = "boots", say = "Forty years they've stood just there, with the toes to the door. Tonight somebody's put them the other way round." },
			{ id = "tin", name = "The tin on the shelf", prop = "tin", say = "It says SUGAR. It's got tickets in it: a boat, a mountain, a town by the sea. Not one of them's been used. The oldest is older than you." },
			{ id = "photo", name = "Under the magnet", prop = "photo", say = "It's a dance hall. They're both very thin, and one of them's upside down. On the back it says: 'Again soon!' It doesn't look like it was soon." },
			{ id = "clock", name = "The alarm clock", prop = "clock", say = "Five o'clock, every day, for as long as you can remember. It's in the bin. It's still ticking." },
		},
	},
	llh_match = {
		kind = "look", most = 2, line = "{llWho}'s gone to look for the good cups. You look round your own kitchen.",
		spots = {
			{ id = "brush", name = "The cup by the sink", prop = "cup", say = "Two toothbrushes. Yours has been moved over a bit, to make room. You never noticed when. It looks as if it's always stood like that." },
			{ id = "coat", name = "The hook", prop = "coat", say = "There are three coats on it, and one of them's yours. There's a glove in the pocket that you've been looking for since March. It's {llWho}'s pocket." },
			{ id = "key", name = "The bowl of keys", prop = "key", say = "Four keys, two doors. You've both been standing outside the wrong one with the right shopping since the winter." },
			{ id = "note", name = "On the fridge", prop = "note", say = "'WE HAVE NO EGGS.' That's {llWho}'s writing. You look at it for a while. It isn't the eggs. It's the 'we'." },
		},
	},
	-- ── somebody is gone ──
	lsk_gone = {
		kind = "look", most = 3, line = "It still smells the way it did. You keep the light in the hall off.",
		spots = {
			{ id = "ticket", name = "The bus ticket", prop = "ticket", say = "Two stops. You could walk it in ten minutes. There's a bench at the first one, though, with the sun on it till four. You know which bench." },
			{ id = "note", name = "The list", prop = "note", say = "'Milk, stamps, ring {first}.' Milk's been crossed out. Stamps have been crossed out. The pen stops there." },
			{ id = "tin", name = "The other pocket", prop = "tin", say = "One sweet, stuck to its paper. There was always one, and it was always 'the last one, so don't tell'. You both knew about the drawer." },
			{ id = "coat", name = "The lining", prop = "coat", say = "Somebody's mended it, badly, with blue thread. You remember that. You were nine. You were so proud of it that it was never mended again." },
		},
	},
	bn_lost = {
		kind = "look", most = 2, line = "It isn't a big box. You lift things out one at a time, and put them on the step.",
		spots = {
			{ id = "note", name = "The note", prop = "note", say = "'You'll know what to do with it.' It's been written twice. The first time's been crossed out, and all that you can read of it is your name." },
			{ id = "box", name = "What's under the paper", prop = "box", say = "{bnThing}. {bnWho} never let anybody hold it. It's been cleaned, and not long ago. There's a cloth in with it, folded very small." },
			{ id = "photo", name = "At the bottom", prop = "photo", say = "The two of you, outside a Gate, both looking the wrong way. You didn't know that there was a photo. You're laughing at something. You can't remember what." },
		},
	},
	pt_memorial = {
		kind = "clock", seconds = 15, late = 3, line = "The tea on the bench is going cold. Nobody's going to say it before you do.",
	},
	-- ── the Gates, and the people in them ──
	cn_first_gates = {
		kind = "look", most = 2, line = "It's half past two in the afternoon, and there isn't a car on the road.",
		spots = {
			{ id = "radio", name = "The news", prop = "radio", say = "The man reading it has stopped reading. He's looking at something behind the camera. Then he says, quite quietly: 'Is that ours?'" },
			{ id = "window", name = "Over the roofs", prop = "torch", say = "Blue at the edges, and still. The birds go round it. A man's walking his dog underneath, and he hasn't looked up, and the dog has." },
			{ id = "phone", name = "Your phone", prop = "phone", say = "Thirty-one messages. Thirty of them say 'ARE YOU SEEING THIS'. One of them says: 'have you eaten'." },
			{ id = "bag", name = "The bag by the door", prop = "bag", say = "Somebody's packed it: water, socks, a torch, the photo album, and a whole melon. It's what you'd grab, if you'd only got a minute. It's a very good melon." },
		},
	},
	ws_fam_trapped = {
		kind = "clock", seconds = 14, late = 3, line = "The rescue team's an hour away. The floor hasn't finished falling.",
	},
	ws_fam_sibling_wakes = {
		kind = "talk", who = { rel = "sibling" }, start = "a",
		nodes = {
			a = { say = "I picked up the kettle, and the handle came off. Then the tap came off. I've been standing here since, not touching anything.", mood = "afraid", replies = {
				{ "'Give me your hands.'", to = "hands", warm = 2 },
				{ "'What does the paper say?'", to = "paper" },
				{ "'You broke the TAP?'", to = "tap", warm = 1 },
			} },
			hands = { say = "They're shaking. Are they meant to do that? The doctor said congratulations. She said it to the wall.", mood = "shy", replies = {
				{ "'We'll start with something soft. Tomorrow, at six.'", ends = 4, requires = { form = HUNTERS } },
				{ "'Congratulations. There. That one was to you.'", ends = 2 },
			} },
			paper = { say = "It says that I'm a Hunter. It's got a stamp. Everybody keeps reading it, and nobody'll look at me. You're doing it as well.", mood = "sad", replies = {
				{ "Put the paper down. Look at them.", to = "hands", warm = 1 },
				{ "Go on reading the paper", ends = 3 },
			} },
			tap = { say = "It's in my pocket. I didn't know where you put a tap. Don't laugh. Don't. I'm holding a tap. Stop it, it isn't funny.", mood = "smile", replies = {
				{ "'Party. I'll bring the water.'", ends = 2 },
				{ "'Tomorrow, at six, in the park. Nothing with taps.'", ends = 4, requires = { form = HUNTERS } },
				{ "Stop laughing, all at once, and go upstairs", ends = 3 },
			} },
		},
	},
	-- ── work, and what it costs ──
	ls_cost_quiet = {
		kind = "clock", seconds = 14, late = 2, line = "The train goes in twenty minutes. You can hear the platform down the phone.",
	},
	llw_retire = {
		kind = "clock", seconds = 14, late = 3, line = "They're coming down the corridor. Somebody's hiding a clock. You can hear it.",
	},
	-- ── the end ──
	ls_last = {
		kind = "talk", who = CHILD, start = "a",
		nodes = {
			a = { say = "My teacher says that it was all fighting. She did the voices. Was it all fighting?", mood = "curious", replies = {
				{ "'There was a bus in it, mostly.'", to = "bus", warm = 1 },
				{ "'What else did she say?'", to = "teacher" },
				{ "'Is that biscuit for me?'", to = "biscuit", warm = 1 },
			} },
			bus = { say = "She didn't say that there was a bus. Who was on it?", mood = "surprised", replies = {
				{ "'Somebody I'd made a promise to.'", ends = 1 },
				{ "'Somebody I didn't like at all.'", ends = 3 },
				{ "'Everybody, on the last night.'", ends = 5, requires = { flags = { "ls_peak_done" } } },
			} },
			teacher = { say = "That you weren't scared. I said that everybody gets scared. She said not you. So I came to ask.", mood = "resolute", replies = {
				{ "'I was scared the whole time. I'll tell you who wasn't.'", ends = 1 },
				{ "'There was one night. Get comfortable.'", ends = 5, requires = { flags = { "ls_peak_done" } } },
				{ "'Sit down. Shh. Listen.'", to = "quiet" },
			} },
			biscuit = { say = "One each. You can have the one with more on it. I had a bit of it on the stairs, but only the edge.", mood = "smile", replies = {
				{ "'Do you know who used to do that? With the edges?'", ends = 1 },
				{ "'I once shared one with my worst enemy.'", ends = 3 },
				{ "Eat it, and say nothing for a bit", to = "quiet", warm = 1 },
			} },
			quiet = { say = "(very quietly) What are we listening for?", mood = "curious", replies = {
				{ "'This.'", ends = 4 },
				{ "'Somebody who used to come up these stairs.'", ends = 1 },
			} },
		},
	},
} :: { [string]: any }

-- WHAT ONLY SOMEBODY WHO PLAYS IT CAN DO: a choice more, under the card's own. found = what has to have been looked at.
-- like = n: it brings what the card's choice n brings (what a talk leads to can't ask for anything itself: the answer
-- that goes there does)
Played.more = {
	fam_moving_out = { { label = "Take it, for the kettle", found = "kettle", like = 1, result = { luck = 2, log = "You kicked that kettle every morning for six years. When you moved out you left it there, with the note." } } },
	fam_parents_retire = { { label = "Wake them up, and tip the tin out on the table", found = "tin", result = { money = -2, relationBond = { kind = "family", amount = 14 }, log = "You'd written this year's dates on every one of them. They took the boat first. They sent you a single photo. It was upside down, and they were both in it." } } },
	llh_match = { { label = "Go out and buy eggs", found = "note", like = 1, result = { luck = 1, log = "You put twelve eggs in the fridge, and under the note you wrote: 'WE DO NOW.' {llWho} has kept it. It's moved house with you both, twice." } } },
	lsk_gone = { { label = "Take the bus to the bench", found = "ticket", result = { sanity = 4, luck = 1, page = "You took {lsKin}'s bus, two stops, to the bench with the sun on it.", log = "You got there at ten to four. A stranger moved over, without being asked, as if somebody usually sat there." } } },
	bn_lost = { { label = "Hang the photo by your own door", found = "photo", like = 1, result = { log = "It hangs there, not quite straight. You say good morning to it. You've remembered what it was that you were both laughing at, and you've told nobody." } } },
	cn_first_gates = { { label = "Answer the one that says 'have you eaten'", found = "phone", result = { charisma = 1, sanity = 2, relationBond = { kind = "family", amount = 4 }, codex = { "lore_gates" }, log = "The other thirty could wait. You stayed on the phone till it got dark. You talked about soup. Neither of you said a word about the sky." } } },
	ws_fam_sibling_wakes = { { label = "Six o'clock, in the park", like = 1, result = {} } },
	ls_last = { { label = "You told them about the long night", like = 2, result = {} } },
} :: { [string]: { any } }

-- where it happens, when the card itself never said and got a street: all of these are indoors
Played.home = { fam_new_sibling = true, fam_moving_out = true, fam_parents_retire = true, cn_first_gates = true }

function Played.install(pack: any)
	local left = {}
	for id in Played.list do
		left[id] = true
	end
	for _, e in pack.events or {} do
		local play = Played.list[e.id]
		if play then
			left[e.id] = nil
			e.art = if Played.home[e.id] then "home" else e.art
			if e.play == nil and e.dialogue == nil then
				play.soft = true
				e.play = play
				for _, c in Played.more[e.id] or {} do
					local row = table.clone(c)
					local as = c.like and e.choices[c.like]
					if as then
						row.result = table.clone(as.result or {})
						for k, v in c.result do
							row.result[k] = v
						end
					end
					row.like, row.played = nil, true
					table.insert(e.choices, row)
				end
			end
		end
	end
	Played.missing = left -- (ids here that aren't a card any more: tests/tales_check says so)
end

return Played
