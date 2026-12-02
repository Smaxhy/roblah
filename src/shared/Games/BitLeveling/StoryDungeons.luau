--[[
	THE HUNTER'S CHAPTERS: THEIR GATES (BitLeveling, ORIGINAL GAME CONTENT). Each chapter's raid
	(Events/Chapter_*.luau: the GO IN choice's `story`) is walked in its own dungeon, and this is
	what that dungeon is, keyed by chapter id (hc_01 .. hc_12). server/HunterLive/Dungeon.luau
	reads it (pack.storyDungeons; see the comment above its storyOf):

		theme      the place (a DungeonBuilder theme)
		title      the Gate's name on the HUD
		bossName, bossTitle, bossKind (the Monsters kind that stands for the boss), bossScale
		rooms      one entry a stage, in order: the halls ({ name, kinds, count }), then the boss
		           room ({ name }). As many as the GO IN choice makes stages (its halls, + 1).
		beats      what's SAID in there: enter, room[i] (a room waking), cleared[i] (a room
		           cleared), boss (the boss room), phase[n] (the boss's phase n begins), won,
		           lost, fled. A line is { who, line, tone? }: who is a name, "{ally}" / "{ally2}"
		           (the first and second party members who came in: a line for one who isn't
		           there is skipped), "{boss}", or "{you}" (the Hunter's first name, which works
		           inside a line too). tone: "party", "boss", or nil.

	Who talks: the party, always; the people of the chapter who are in the raid with you (Taeri
	on her raids, Areum and Hyeongjun on Kestrel's), and Doyeon from the Gate's mouth (radios die
	inside Gates, so she only shouts at the door). The bosses that would talk do: the crypt's
	Bell-Warden, the orc warchief, the elf, the dwarf, the naga, the dragon-kin steward, the giant
	and the Warden. The beasts (goblins, kobolds, spiders, the bear) only make their noises.
	Nothing here is a canon place, monster or person. tests/chapters_check.luau holds the shape.
]]

return {
	-- ══ E ═══════════════════════════════════════════════════════════════════════
	hc_01 = {
		theme = "cavern",
		title = "The Probation Gate",
		bossName = "Brassjaw",
		bossTitle = "Chieftain of the probation warren, and a magpie",
		bossKind = "goblin_warboss",
		bossScale = 2.2,
		rooms = {
			{ name = "The Dripping Hall", kinds = { "goblin", "giant_rat" }, count = 6 },
			{ name = "Brassjaw's Hollow" },
		},
		beats = {
			enter = {
				{ who = "Doyeon", line = "Halls first, then the boss. Watch the floor, {you}. The floor tells you what's coming." },
				{ who = "{ally}", line = "Is it meant to drip like this? It's dripping on me specifically.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally}", line = "Goblins! Lots of small, very rude goblins!", tone = "party" } },
			},
			cleared = {
				[1] = {
					{ who = "{ally}", line = "That's the hall. There's a light at the back. And a jingling.", tone = "party" },
					{ who = "{ally2}", line = "Something back there has been collecting.", tone = "party" },
				},
			},
			boss = {
				{ who = "{boss}", line = "*a shriek, and the jingle of a hundred stolen things*", tone = "boss" },
				{ who = "{ally}", line = "It's wearing keys. And spoons. Is that somebody's phone?", tone = "party" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "*it stuffs something shiny into its cheek and starts to bounce*", tone = "boss" },
					{ who = "{ally}", line = "Why is it faster? Why does shiny make it faster?", tone = "party" },
				},
			},
			won = {
				{ who = "{ally}", line = "We did it. We actually did it. {you}, look at all this stuff.", tone = "party" },
				{ who = "Doyeon", line = "Whatever you find in there, bring it out and show me." },
			},
			lost = {
				{ who = "Doyeon", line = "I've got you. Walk back out. That's the whole test." },
			},
			fled = {
				{ who = "{ally}", line = "Out, out, out! Okay. We're out. We're fine.", tone = "party" },
				{ who = "Doyeon", line = "Everyone passes who walks back out. Breathe." },
			},
		},
	},

	hc_02 = {
		theme = "mine",
		title = "The Kobold Seam",
		bossName = "Foreman Skrit",
		bossTitle = "Tunnel-boss of the seam under the car park",
		bossKind = "kobold_foreman",
		bossScale = 2.6,
		rooms = {
			{ name = "The First Gallery", kinds = { "kobold", "kobold_slinger", "kobold_trapper" }, count = 7 },
			{ name = "Skrit's Seam" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "Rails, props, carts. They've been digging a long time down here.", tone = "party" },
				{ who = "Taeri", line = "Taeri Dokgo. Try to keep up." },
			},
			room = {
				[1] = {
					{ who = "{ally2}", line = "Slings! Keep your guard up, they're throwing rocks!", tone = "party" },
					{ who = "Taeri", line = "Left gallery's mine. Take the right if you can manage it." },
				},
			},
			cleared = {
				[1] = {
					{ who = "{ally}", line = "{you}, look at the wall by the cart. Is that... a bird?", tone = "party" },
					{ who = "Taeri", line = "Stop looking at walls. The boss is that way." },
				},
			},
			boss = {
				{ who = "{boss}", line = "*a whistle, and every pick in the seam goes quiet*", tone = "boss" },
				{ who = "{ally}", line = "The props! It's going for the props!", tone = "party" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "*a long whistle, and the night shift comes running*", tone = "boss" },
					{ who = "Taeri", line = "Fine. Fine! Together, then. Just this once." },
				},
			},
			won = {
				{ who = "Taeri", line = "...That was mine. That was going to be mine." },
				{ who = "{ally}", line = "Behind its seat, {you}. Look. Seven marks.", tone = "party" },
			},
			lost = {
				{ who = "Taeri", line = "Get them out. I'll finish it. Go!" },
			},
			fled = {
				{ who = "{ally}", line = "Back up the gallery. Slowly. Mind the props.", tone = "party" },
			},
		},
	},

	-- ══ D ═══════════════════════════════════════════════════════════════════════
	hc_03 = {
		theme = "nest",
		title = "The Silk Rooms",
		bossName = "The Silk Widow",
		bossTitle = "Mother of the warehouse web",
		bossKind = "weaver_spider",
		bossScale = 2.6,
		rooms = {
			{ name = "The Grey Sheets", kinds = { "spiderling", "spider" }, count = 8 },
			{ name = "The Cocoon Gallery", kinds = { "spider", "weaver_spider" }, count = 6 },
			{ name = "The Widow's Loom" },
		},
		beats = {
			enter = {
				{ who = "Areum", line = "Chalk arrows. The porters marked their way in. Follow the arrows, {you}." },
				{ who = "{ally}", line = "It sounds like knitting. Why does it sound like knitting?", tone = "party" },
			},
			room = {
				[1] = {
					{ who = "{ally}", line = "Little ones! Hundreds of little ones!", tone = "party" },
					{ who = "Areum", line = "Cut the sheets, not the cocoons. The cocoons might be ours." },
				},
				[2] = { { who = "Areum", line = "Big ones in the gallery. Stay off the threads: they feel where you are." } },
			},
			cleared = {
				[1] = { { who = "{ally2}", line = "The arrows go on through there. And someone's shouting. Someone's alive!", tone = "party" } },
				[2] = { { who = "{ally}", line = "Four cocoons at the back, {you}. One of them is complaining very loudly. That's good, right?", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "*a sound like knitting, very fast, from every thread at once*", tone = "boss" },
				{ who = "{ally}", line = "The roof. Look at the roof. That isn't a roof.", tone = "party" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "*the whole web goes taut, and she climbs*", tone = "boss" },
					{ who = "Areum", line = "She's going up! Watch above you, she'll drop!" },
				},
			},
			won = {
				{ who = "Areum", line = "Porters! Kestrel's here! Everyone talk to me!" },
				{ who = "{ally}", line = "Four of them. All four, {you}. All four!", tone = "party" },
			},
			lost = { { who = "Areum", line = "I've got you. Out along the arrows. Don't look up." } },
			fled = { { who = "{ally}", line = "Back along the chalk. Steady. The strike team's coming in behind us.", tone = "party" } },
		},
	},

	hc_04 = {
		theme = "crypt",
		title = "The Low Crypt",
		bossName = "The Bell-Warden",
		bossTitle = "Keeper of the bell under the market",
		bossKind = "grave_knight",
		bossScale = 1.8,
		rooms = {
			{ name = "The Candle Stair", kinds = { "skeleton", "skeleton_archer" }, count = 8 },
			{ name = "The Vaults", kinds = { "skeleton_mage", "ghoul" }, count = 6 },
			{ name = "The Bell Room" },
		},
		beats = {
			enter = {
				{ who = "Doyeon", line = "I'm at the mouth. Listen for the bell, {you}. Count between the rings." },
				{ who = "{ally}", line = "The candles are already lit. Who lit the candles?", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "They're standing up. They're all standing up at once!", tone = "party" } },
				[2] = { { who = "{ally}", line = "Mages at the back! Something's been teaching the dead.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Down another level. The bell's louder. I can feel it in my teeth.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "Every time it rings, the flames lean toward it. Like they're listening.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Who rings for the living, down here?", tone = "boss" },
				{ who = "{boss}", line = "Seven came down my stair. Seven went into my wall. Now you.", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Rise. The bell rings for you.", tone = "boss" },
					{ who = "{ally}", line = "It's calling them back up! Break the bell, {you}!", tone = "party" },
				},
			},
			won = {
				{ who = "{boss}", line = "The seven... wrote on my wall. Tell them... I minded it for them.", tone = "boss" },
				{ who = "{ally}", line = "There's writing behind its seat. {you}, come and look at this.", tone = "party" },
			},
			lost = { { who = "Doyeon", line = "Up the stairs! Follow the candles up! I'm here, I'm at the mouth!" } },
			fled = { { who = "{ally}", line = "Up, up, up. The candles are leaning the wrong way now.", tone = "party" } },
		},
	},
}
