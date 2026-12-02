--[[
	THE HUNTER'S CHAPTERS, S-RANK (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds the cards).
		11 The Outer Door        an S-rank Gate on the street where the Wren Team went in, a
		                         knock behind it, a snowfield, and the giant who keeps the door
		12 The Long Hall         everything the closing Gates ever left behind, on shelves; the
		                         Warden; seven people in a cage of keys; and the way home
	The mystery resolves here, for the Hunters whose rank lets them reach it (A and S). For
	everyone else, Chapter_Coda.luau brings the news of how it ended.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local hurt, share = C.HURT, C.share
local DOYEON, TAERI, AREUM, HYEONGJUN = C.CAST.doyeon.id, C.CAST.taeri.id, C.CAST.areum.id, C.CAST.hyeongjun.id
local TAERI_HERE = { flags = { "met_" .. TAERI }, notFlags = { "gone_" .. TAERI } }

return C.join(
	-- ══ 11. THE OUTER DOOR ═════════════════════════════════════════════════════
	C.chapter({
		n = 11,
		title = "The Outer Door",
		minAge = 22,
		cards = {
			{
				key = "open",
				title = "Where They Went In",
				text = "The Gate opens on the street where the Wren Team went in, years ago, on the same patch of road between the crossing and the bus stop. The Association measures it three times and gets S three times. Stand close to it and you can hear something behind it, faint and regular: a knock. Three, then two. The Association is putting together the biggest raid the city has ever seen, in two parts: the outer door first, then whatever is behind it.",
				dialogue = { { who = "Doyeon", line = "That's a knock. Somebody's knocking. Do you hear it? That's our knock." } },
				choices = {
					{
						label = "Put your name first on the raid list",
						result = { charisma = 2, setFlags = { "hc_11_first" }, next = "raid", log = "You signed first. By the end of the afternoon there were forty names under yours, and half of them had come because they'd heard yours was there." },
					},
					{
						label = "Go in with Taeri's team",
						requires = TAERI_HERE,
						result = { setFlags = { "hc_11_taeri", "close_" .. TAERI }, next = "raid", log = "She held out her hand. 'Together,' she said. 'Just this once. Don't make it weird.'" },
					},
					{
						label = "Go in under the Kestrel patch",
						requires = { flags = { "met_" .. AREUM }, notFlags = { "gone_" .. AREUM, "hc_kestrel_no" } },
						result = { setFlags = { "hc_11_kestrel", "close_" .. AREUM }, next = "raid", log = "Areum sewed the Kestrel patch onto your sleeve herself. Her hands were shaking. 'For luck,' she said. 'And so they know you're ours.'" },
					},
					{
						label = "Knock back: three, then two",
						hint = "The green door at the bottom of the stair answered you that way once.",
						requires = { flags = { "hc_knock" } },
						result = { willpower = 3, charisma = 2, setFlags = { "hc_11_knocked" }, next = "raid", log = "You put your knuckles to the surface of the Gate and knocked: three, then two. For a long moment nothing happened. Then someone behind it knocked back, faster, over and over, as if they were laughing." },
					},
				},
			},
			{
				key = "raid",
				title = "The Outer Door",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "Through the Gate: open snow under a sky the colour of a bruise, dead pines, standing stones of ice. Ice elves watch from the treeline and do nothing, as if waiting to see who wins. At the far end of the snowfield stands a door as tall as an apartment block, and in front of it, sitting on a boulder and sharpening an axe, a giant. 'I keep the outer door,' he says. 'I have kept it a very long time. Nobody has ever wanted to go in.'",
				choices = {
					C.goIn({
						n = 11,
						label = "Go in",
						hint = "An S-rank Gate: two fields of snow and the things that hunt in it, then the giant at the door.",
						boss = "hc_hrimgar",
						stageName = "the snowfield's hunters",
						win = { strength = 6, willpower = 4, money = share(6, 0.6), loot = { rank = 6, chance = 0.9, shinyBoost = 2 }, setFlags = { "hc_11_won" }, next = "won", log = "The giant went down in the snow like a landslide, and the door behind him groaned, and began, by itself, to open." },
						lose = { vitality = hurt(6, 1), sanity = -8, next = "lost", cause = "Killed by the giant at an S-rank Gate's outer door", log = "The giant's axe came down and the snowfield went white. The raid dragged you back to the Gate on a sled made of somebody's shield." },
						fled = { sanity = -6, next = "lost", log = "You fell back to the Gate. The raid's second line went past you, and the giant, in the end, fell to forty Hunters at once." },
					}),
					{
						label = "Hold the treeline against the elves",
						hint = "They're only watching. If they stop watching, somebody has to be there.",
						clash = C.check("vitality", 6, 18, "Ice elves on the treeline"),
						win = { willpower = 4, strength = 3, next = "aside", log = "You stood between the raid and the treeline for an hour, and the elves never moved, and neither did you." },
						lose = { vitality = { -160, -70 }, next = "aside", log = "The elves didn't move. The cold did. The raid's Healers found you half-buried in the snow by the pines." },
					},
				},
			},
			{
				key = "won",
				title = "The Door Opens Inward",
				text = "The great door behind the giant creaks open, inward, onto a hall so long its end is a point of light. From very far away, the knocking stops. Then a voice, tiny with distance, shouting something you can't make out, over and over. The raid commander calls a halt: the second raid goes in at dawn, fresh. Nobody wants to leave the door.",
				choices = {
					{
						label = "Shout back",
						result = { charisma = 2, setFlags = { "hc_shouted" }, done = true, codex = { "lx_hc_outer_door" }, log = "You shouted your own name down the hall, as loud as you have ever shouted anything. A long time later, very faint, came a laugh." },
					},
					{
						label = "Go home and sleep",
						result = { sanity = 4, done = true, codex = { "lx_hc_outer_door" }, log = "You went home and slept nine hours, which surprised you. In the morning the raid commander said the knocking had started again. Three, then two." },
					},
					{
						label = "Have dinner with your mother",
						requires = { hasRelation = "mother" },
						result = { sanity = 6, done = true, codex = { "lx_hc_outer_door" }, log = "You didn't tell her about the door. She knew anyway. She made you eat twice and walked you to the bus stop." },
					},
					{
						label = "Have dinner with your father",
						requires = { hasRelation = "father" },
						result = { sanity = 6, done = true, codex = { "lx_hc_outer_door" }, log = "Your father talked about football for two hours, steadily, the way he does when he's frightened. At the door he held on to you a moment longer than usual." },
					},
				},
			},
			{
				key = "lost",
				title = "Pulled Back Through the Snow",
				text = "You wake in a field hospital tent pitched in the middle of the street. The raid finished the giant without you, and the door at the end of the snowfield stands open on a hall so long its end is a point of light. They say someone down there is shouting. The second raid goes in at dawn. The Healer says you can go with it if you can stand.",
				choices = {
					{
						label = "Stand",
						result = { willpower = 2, done = true, codex = { "lx_hc_outer_door" }, log = "You stood. The Healer sighed, wrote something on a clipboard, and told you to drink some water." },
					},
					{
						label = "Rest until dawn",
						result = { sanity = 3, vitality = { 30, 60 }, done = true, codex = { "lx_hc_outer_door" }, log = "You slept four hours on a camp bed, with the knocking going on in your dreams. Three, then two." },
					},
				},
			},
			{
				key = "aside",
				title = "The Treeline",
				text = "The elves on the treeline never move. You hold them anyway, for an hour, while the raid takes the giant at the door. When he falls, the great door swings inward onto a hall so long its end is a point of light, and from very far down it, faint, comes a voice, shouting.",
				choices = {
					{
						label = "Run to the door",
						result = { agility = 2, setFlags = { "hc_shouted" }, done = true, codex = { "lx_hc_outer_door" }, log = "You got there out of breath and shouted down the hall. A long time later, very faint, someone shouted back." },
					},
					{
						label = "Bow to the elves",
						result = { charisma = 2, done = true, codex = { "lx_hc_outer_door" }, log = "The elves bowed back, every one of them at once, and melted into the pines. Whatever they had been waiting to see, they'd seen it." },
					},
				},
			},
		},
	}),

	-- ══ 12. THE LONG HALL ══════════════════════════════════════════════════════
	C.chapter({
		n = 12,
		title = "The Long Hall",
		minAge = 22,
		chance = 0.9,
		cards = {
			{
				key = "open",
				title = "The Morning After",
				text = "The second raid gathers at dawn on the street where the Wren Team went in. Doyeon is at the tape in her old Ranger's jacket, which no longer closes. Areum has seven blankets folded over her arm. Taeri is stretching as if it's an ordinary Tuesday. Through the Gate, down the hall behind the outer door, someone is knocking. Three, then two.",
				dialogue = { { who = "Doyeon", line = "Bring them out. Or bring yourself out. At least one of those." } },
				choices = {
					{
						label = "Promise Doyeon you'll bring them out",
						result = { setFlags = { "hc_12_promise", "close_" .. DOYEON }, next = "raid", log = "She held your face in both hands for a second, the way family does. 'Don't promise,' she said. 'Just go.'" },
					},
					{
						label = "Wear the brass pin",
						requires = { flags = { "hc_pin_kept" } },
						result = { setFlags = { "hc_12_pin" }, next = "raid", log = "You pinned the brass wren to your collar. Doyeon saw it and laughed, and then had to turn away for a moment." },
					},
					{
						label = "Ask Hyeongjun to wait at the tape",
						requires = { flags = { "met_" .. HYEONGJUN }, notFlags = { "gone_" .. HYEONGJUN } },
						result = { setFlags = { "hc_12_hyeongjun", "close_" .. HYEONGJUN }, next = "raid", log = "He had brought his shield, though nobody had asked him to. 'Someone has to be here when she comes out,' you said. He looked at the Gate for a long time, and put the shield down." },
					},
				},
			},
			{
				key = "raid",
				title = "The Long Hall",
				art = "underpass",
				tags = { "gate", "danger", "story" },
				text = "A hall so long its far end is a rumour, lined both sides with shelves to the ceiling, and on the shelves everything every closing Gate has ever left behind: pickaxes, jackets, lunchboxes, a child's shoe, a bicycle, a whole ambulance. Things made of keys stand guard between the shelves and turn to watch you. At the end, in a cage of keys, seven people sit very still. In front of the cage, the Warden turns round.",
				choices = {
					C.goIn({
						n = 12,
						label = "Go in",
						hint = "The S-rank Gate behind the outer door: two lengths of the Hall and its guards, then the Warden.",
						boss = "hc_warden",
						stageName = "the Hall's guards",
						win = { strength = 6, willpower = 5, money = share(6, 0.6), loot = { rank = 6, chance = 1, minStars = 2, shinyBoost = 2 }, setFlags = { "hc_12_won" }, next = "won", log = "The Warden came apart into ten thousand keys that rang on the floor of the Long Hall like rain, and every lock in the place turned at once." },
						lose = { vitality = hurt(6, 1), sanity = -8, next = "lost", cause = "Filed away in the Long Hall", log = "The Warden's keys locked round you one at a time. The raid broke them one at a time, and carried you back down the hall." },
						fled = { sanity = -6, next = "lost", log = "You fell back down the Long Hall with keys ringing behind you. The raid's second line went past you the other way." },
					}),
					{
						label = "Open the cage while the raid holds the Warden",
						hint = "Hrodmar's lodestone was made as the twin of their key.",
						requires = { flags = { "hc_lodestone" } },
						clash = C.check("intelligence", 6, 16, "A cage made of keys"),
						win = { intelligence = 4, willpower = 3, next = "aside", log = "The lodestone found the lock by itself, the way it had found everything else. The cage of keys swung open." },
						lose = { vitality = { -160, -70 }, next = "aside", log = "The cage fought back: keys turning against your hands, one after another. It opened in the end. Your hands took a week to work properly." },
					},
				},
			},
			{
				key = "won",
				title = "The Wren Team Comes Home",
				text = "The cage of keys opens. Jiwon Seonu stands up first, stiff, squinting, a woman who has been walking in the dark for what she'll tell you was forty-one days. 'Who are you?' she asks. Then she looks past you, down the hall, at the people running toward her from the door, and stops asking. Behind her, the six others are getting to their feet, holding on to each other.",
				choices = {
					{
						label = "Walk them out",
						result = { charisma = 3, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 50, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "Seven people walked out of the Gate into a street they didn't recognise, under a sky full of news helicopters. The people from the door got to them first, and for a long time nobody said anything at all." },
					},
					{
						label = "Give Jiwon her pin",
						requires = { flags = { "hc_pin_kept" } },
						result = { charisma = 2, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 62, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "She turned it over and laughed at her own initials. 'I dropped this in a goblin cave,' she said. 'Day two. I was so annoyed.' She pinned it back on her collar, crooked, and walked out." },
					},
					{
						label = "Tell her how long it's been",
						result = { willpower = 2, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 54, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "You told her. She sat down on the floor of the Long Hall and was quiet for a long time. Then she said, 'Right. The next one, then,' and stood up." },
					},
					{
						label = "Walk her to Doyeon",
						requires = { flags = { "met_" .. DOYEON }, notFlags = { "gone_" .. DOYEON } },
						result = { sanity = 8, setFlags = { "hc_wren_home", "close_" .. DOYEON }, meet = { who = "jiwon", kind = "friend", bond = 56, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "Doyeon was halfway down the hall already, in her jacket that didn't close. Jiwon looked at her for a long moment, at the years on her face. 'You got older,' she said. 'You waited.' Doyeon couldn't answer, so she didn't." },
					},
				},
			},
			{
				key = "lost",
				title = "The Seven Walk Out",
				text = "You come to on the street with a Healer's hands on your chest and the Gate still open. The rest of the raid went back in. Nobody says anything for a long time. Then, in the Gate's light, seven figures walk out slowly, holding on to each other, squinting at the sky, and behind them the raid, carrying a ring of keys like a trophy.",
				choices = {
					{
						label = "Get up",
						result = { willpower = 2, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 50, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "You got up. The woman at the front of the seven, Jiwon Seonu, looked at you on the stretcher. 'You're the one who kept finding our marks,' she said. 'They told us. Thank you.'" },
					},
					{
						label = "Ask who brought them out",
						requires = TAERI_HERE,
						result = { setFlags = { "hc_wren_home", "close_" .. TAERI }, meet = { who = "jiwon", kind = "friend", bond = 48, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "Taeri walked straight past the cameras to your stretcher and dropped the ring of keys on your chest. 'Yours,' she said. 'You found the door. I only kicked it.' Behind her, Jiwon Seonu was laughing at something, as if she'd forgotten how." },
					},
				},
			},
			{
				key = "aside",
				title = "The Cage of Keys",
				text = "With the lodestone in the cage's lock and the raid holding the Warden off, the door of keys swings open. Seven people stand up inside, stiff and squinting. The woman at the front looks at the stone in your hand and says, in a voice worn hoarse from shouting down a very long hall: 'Hrodmar's stone. He kept his accounts, then.' Behind you, the Warden falls.",
				choices = {
					{
						label = "Walk them out",
						result = { charisma = 3, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 54, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "Seven people walked out of the Gate into a street they didn't recognise, under a sky full of news helicopters. Jiwon held on to your sleeve the whole length of the Long Hall, and only let go at the door." },
					},
					{
						label = "Tell her how long it's been",
						result = { willpower = 2, setFlags = { "hc_wren_home" }, meet = { who = "jiwon", kind = "friend", bond = 52, age = { 28, 28 } }, done = true, codex = { "lx_hc_wren_home" }, log = "You told her. She sat down on the floor of the cage and was quiet for a long time. Then she said, 'Right. The next one, then,' and stood up." },
					},
				},
			},
		},
	})
)
