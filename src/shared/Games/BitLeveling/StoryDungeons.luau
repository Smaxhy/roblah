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

	-- ══ C ═══════════════════════════════════════════════════════════════════════
	hc_05 = {
		theme = "fort",
		title = "The Red Palisade",
		bossName = "Gral Red-Palisade",
		bossTitle = "Warchief of the fort on the ring road",
		bossKind = "orc_warchief",
		bossScale = 1.8,
		rooms = {
			{ name = "The Outer Yard", kinds = { "orc_scout", "orc", "orc_archer" }, count = 8 },
			{ name = "The Second Yard", kinds = { "orc_berserker", "orc_shaman" }, count = 7 },
			{ name = "The Warchief's Platform" },
		},
		beats = {
			enter = {
				{ who = "Areum", line = "Two yards, then the platform. Kestrel, stay together. {you}, you're with me." },
				{ who = "Taeri", line = "I'm going on ahead. Don't wait for me." },
			},
			room = {
				[1] = { { who = "{ally}", line = "Drums! They know we're here!", tone = "party" } },
				[2] = {
					{ who = "Taeri", line = "Took your time! They've got me pinned. Left side!" },
					{ who = "{ally}", line = "Berserkers! Get between them and her!", tone = "party" },
				},
			},
			cleared = {
				[1] = {
					{ who = "Areum", line = "The second yard's through that gate. That's where Taeri went." },
					{ who = "{ally2}", line = "I can hear a spear. I can hear a spear breaking.", tone = "party" },
				},
				[2] = { { who = "Taeri", line = "I had it handled. I had it... Thank you. Don't make it a thing." } },
			},
			boss = {
				{ who = "{boss}", line = "Small Hunters. You want the bird-map? Come and take it.", tone = "boss" },
				{ who = "{boss}", line = "Seven walked past my fort and left this. Gral wears it for luck.", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Enough talk. Drums! DRUMS!", tone = "boss" },
					{ who = "Areum", line = "He's tearing the map off! Don't let it go in the mud!" },
				},
			},
			won = {
				{ who = "Taeri", line = "Fine. You were good. Write that down, because nobody will believe it." },
				{ who = "Areum", line = "The map. {you}, the map!" },
			},
			lost = { { who = "Taeri", line = "Up. Get up. Lean on me. I've got you." } },
			fled = { { who = "Areum", line = "Fall back to the palisade! Kestrel brings everyone home!" } },
		},
	},

	hc_06 = {
		theme = "grove",
		title = "The Quiet Wood",
		bossName = "Ilvaren",
		bossTitle = "Heart of the wood in the glasshouses",
		bossKind = "forest_elf_druid",
		bossScale = 2.4,
		rooms = {
			{ name = "The Lantern Glade", kinds = { "forest_elf_scout", "dire_wolf" }, count = 8 },
			{ name = "The Wolf Path", kinds = { "wolf_alpha", "forest_elf_ranger" }, count = 6 },
			{ name = "The Shrine Gate" },
		},
		beats = {
			enter = {
				{ who = "Doyeon", line = "Elves remember, {you}. Ask about the seven. Ask before it's too late to ask." },
				{ who = "{ally}", line = "Arrows in the bark, right by my head. That's a warning, isn't it?", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Wolves on the left! Elves in the branches!", tone = "party" } },
				[2] = { { who = "{boss}", line = "Turn back, walkers. Or come to the shrine and ask me your question.", tone = "boss" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "The lanterns all turned toward us. Something at the shrine is watching.", tone = "party" } },
				[2] = { { who = "{ally}", line = "The shrine gate's open. She's waiting. She's just... waiting.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "You walk like them. Like people looking for a door.", tone = "boss" },
				{ who = "{boss}", line = "Seven came through my wood, following a bell. Do you hear it too?", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Then let the wood decide.", tone = "boss" },
					{ who = "{ally}", line = "The trees are moving! The actual trees!", tone = "party" },
				},
			},
			won = {
				{ who = "{boss}", line = "Well fought. Sit with me a moment, before the doors forget us both.", tone = "boss" },
			},
			lost = { { who = "Doyeon", line = "Bring them out through the glass! Mind the glass!" } },
			fled = { { who = "{ally}", line = "Back through the trees. Don't run. Wolves chase what runs.", tone = "party" } },
		},
	},

	-- ══ B ═══════════════════════════════════════════════════════════════════════
	hc_07 = {
		theme = "ice",
		title = "The Frozen Camp",
		bossName = "The White Sow",
		bossTitle = "Matriarch of the cavern under the docks",
		bossKind = "ice_bear_alpha",
		bossScale = 1.8,
		rooms = {
			{ name = "The Cold Hall", kinds = { "cave_bear", "frost_wolf" }, count = 7 },
			{ name = "The Camp", kinds = { "ice_bear", "frost_elemental" }, count = 6 },
			{ name = "The Frozen Fall" },
		},
		beats = {
			enter = {
				{ who = "Areum", line = "Keep your hands moving or they'll freeze. The camp's in the second hall, {you}." },
				{ who = "{ally}", line = "My breath isn't moving. Why isn't my breath moving?", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Bears! Coming out of the walls! Out of the actual walls!", tone = "party" } },
				[2] = {
					{ who = "Areum", line = "Don't touch the camp! Fight round it! Nobody touches the camp!" },
					{ who = "{ally}", line = "They're guarding it. Why are the bears guarding it?", tone = "party" },
				},
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Through there. Sleeping bags. {you}... seven sleeping bags.", tone = "party" } },
				[2] = { { who = "Areum", line = "A tin of biscuits. My aunt hated those biscuits. She bought them anyway, every time." } },
			},
			boss = {
				{ who = "{boss}", line = "*a roar that cracks the frozen waterfall from top to bottom*", tone = "boss" },
				{ who = "{ally}", line = "That is the biggest bear I have ever seen, and I've seen a lot of bears today.", tone = "party" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "*frost climbs over her like armour, and she rears*", tone = "boss" },
					{ who = "Areum", line = "Keep moving! If you stop, the cold gets you before she does!" },
				},
			},
			won = {
				{ who = "Areum", line = "Get the stove going. I don't care if it's pointless. Get it going." },
				{ who = "{ally}", line = "The notebook, {you}. It's frozen shut. Careful with it.", tone = "party" },
			},
			lost = { { who = "Areum", line = "Wrap them up! Out, before the cold takes the rest!" } },
			fled = { { who = "{ally}", line = "Back to the first hall. Hands in your armpits. I'm serious.", tone = "party" } },
		},
	},

	hc_08 = {
		theme = "forge",
		title = "The Deep Forge",
		bossName = "Hrodmar Ashbeard",
		bossTitle = "Forge-lord, and keeper of accounts",
		bossKind = "dwarf_forgelord",
		bossScale = 2.4,
		rooms = {
			{ name = "The Shield Hall", kinds = { "dwarf_axeguard", "dwarf_miner" }, count = 7 },
			{ name = "The Rune Gallery", kinds = { "dwarf_thunderer", "dwarf_berserker" }, count = 6 },
			{ name = "The Anvil Seat" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "It's warm. After the last one, I'm not complaining. I'm not complaining at all.", tone = "party" },
				{ who = "{boss}", line = "Come down, Hunter. Bring your purse or your hammer. Hrodmar takes both.", tone = "boss" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Shield wall! They're locking shields!", tone = "party" } },
				[2] = {
					{ who = "{boss}", line = "My best axes. The seven never got past them either. They worked instead.", tone = "boss" },
					{ who = "{ally}", line = "Thunderers! Get behind the pillars!", tone = "party" },
				},
			},
			cleared = {
				[1] = { { who = "{ally}", line = "They're stepping back. Not running. Just stepping back, very politely.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "The anvil's still ringing. Like a heartbeat. {you}, is it a heartbeat?", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Accounts are accounts, Hunter. Let's see what you're worth.", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Rune-fire! Let the forge see who stands in it!", tone = "boss" },
					{ who = "{ally}", line = "The writing on the walls is on fire!", tone = "party" },
				},
			},
			won = { { who = "{boss}", line = "Paid in full. Ha! Paid in full. Somebody write it down.", tone = "boss" } },
			lost = { { who = "{ally}", line = "I've got you. Past the anvil. Mind the channels, they're molten.", tone = "party" } },
			fled = { { who = "{boss}", line = "Come back with your purse, then. The ledger waits.", tone = "boss" } },
		},
	},

	-- ══ A ═══════════════════════════════════════════════════════════════════════
	hc_09 = {
		theme = "ruin",
		title = "The Sunken Stair",
		bossName = "Sivhra of the Sunken Stair",
		bossTitle = "Matriarch of the drowned temple, coiled round the green door",
		bossKind = "naga_tidecaller",
		bossScale = 1.9,
		rooms = {
			{ name = "The Black Water", kinds = { "naga", "lizardman_crocguard" }, count = 7 },
			{ name = "The Singing Stair", kinds = { "naga_siren", "naga_myrmidon" }, count = 6 },
			{ name = "The Green Door" },
		},
		beats = {
			enter = {
				{ who = "Taeri", line = "Stay on my left. It's waist-deep by the stair. Don't let them pull you under." },
				{ who = "{ally}", line = "It's singing. The whole place is singing. I hate that it's beautiful.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Under the water! They're coming from under the water!", tone = "party" } },
				[2] = { { who = "{ally}", line = "Sirens! Don't listen to them! Listen to me! Listen to my voice!", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "Taeri", line = "The stair's ahead. Down. Of course it's down." } },
				[2] = { { who = "{ally}", line = "There's a door at the bottom. Green, covered in keys. And something coiled round it.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Another one with a stone that points. How tiresome.", tone = "boss" },
				{ who = "{boss}", line = "The seven left this sword with me. I have grown fond of it. Come and take it.", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Then drown, little walker, the way the door wants you to.", tone = "boss" },
					{ who = "Taeri", line = "She's flooding it! Get above the waterline, {you}!" },
				},
			},
			won = {
				{ who = "Taeri", line = "The sword. And a door. {you}... it's a door that only opens from the other side." },
				{ who = "{ally}", line = "I can't feel my legs. Is that the water or the singing?", tone = "party" },
			},
			lost = { { who = "Taeri", line = "I've got you. Breathe. I've got you. Breathe!" } },
			fled = { { who = "{ally}", line = "Up the stair! Before the water's over our heads!", tone = "party" } },
		},
	},

	hc_10 = {
		theme = "lair",
		title = "The Ember Hall",
		bossName = "Vathrek",
		bossTitle = "Steward of the Ember Hall, in the Warden's employ",
		bossKind = "dragonkin_flamecaller",
		bossScale = 1.9,
		rooms = {
			{ name = "The Cinder Shore", kinds = { "ember_hound", "fire_elemental" }, count = 8 },
			{ name = "The Glass Causeway", kinds = { "twinhead_hound", "dragonkin_drakeling" }, count = 5 },
			{ name = "The Steward's Island" },
		},
		beats = {
			enter = {
				{ who = "{boss}", line = "Do come in. Mind the hounds. They aren't mine, strictly; they came with the job.", tone = "boss" },
				{ who = "{ally}", line = "The embers are falling upward. Why are they falling upward?", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Hounds! Made of smoke! How do you hit smoke?", tone = "party" } },
				[2] = { { who = "{ally}", line = "The causeway's glass! Don't let them knock you into the lake!", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{boss}", line = "Very good. Do carry on. I've put the kettle on, so to speak.", tone = "boss" } },
				[2] = { { who = "{ally}", line = "There it is, on the island. It's... reading a book?", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "My employer keeps what the doors forget. I keep my employer's accounts. Tedious work.", tone = "boss" },
				{ who = "{boss}", line = "Now. Shall we get the unpleasant part over with?", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Apologies in advance. The lake is part of the contract.", tone = "boss" },
					{ who = "{ally}", line = "The lake's coming up! Get to the high glass!", tone = "party" },
				},
			},
			won = {
				{ who = "{boss}", line = "Thank you. Truly. Nine hundred years is a long time to work for a filing cabinet.", tone = "boss" },
			},
			lost = { { who = "{ally}", line = "Back across the glass! Carry them! Go!", tone = "party" } },
			fled = { { who = "{boss}", line = "Quite right. Send someone else. I'll tell them everything anyway.", tone = "boss" } },
		},
	},

	-- ══ S ═══════════════════════════════════════════════════════════════════════
	hc_11 = {
		theme = "snowfield",
		title = "The Outer Door",
		bossName = "Hrimgar of the Outer Door",
		bossTitle = "Keeper of the door nobody ever wanted to open",
		bossKind = "giant_youngling",
		bossScale = 1.8,
		rooms = {
			{ name = "The Bruised Field", kinds = { "ice_elf_hunter", "ice_elf_archer" }, count = 8 },
			{ name = "The Standing Stones", kinds = { "giant_youngling", "ice_elf_frostmage" }, count = 5 },
			{ name = "The Outer Door" },
		},
		beats = {
			enter = {
				{ who = "Taeri", line = "Snow. Of course it's snow. The door's at the far end, {you}. Don't stop walking." },
				{ who = "{ally}", line = "The sky's the wrong colour. Like a bruise. Like something hit it.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "Hunters in the snow! White on white, I can't see them!", tone = "party" } },
				[2] = { { who = "{ally}", line = "Those standing stones are getting up! Those aren't stones!", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "The elves on the treeline aren't moving. They're just watching us.", tone = "party" } },
				[2] = { { who = "Taeri", line = "There's the door. And there's him, sharpening an axe. Of course he is." } },
			},
			boss = {
				{ who = "{boss}", line = "I keep the outer door. I have kept it a very long time.", tone = "boss" },
				{ who = "{boss}", line = "Nobody has ever wanted to go in. Why do you?", tone = "boss" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "Then I shall stand. I have not stood up in a thousand winters.", tone = "boss" },
					{ who = "{ally}", line = "He's standing up. Oh, he's so much bigger standing up.", tone = "party" },
				},
				[3] = {
					{ who = "{boss}", line = "You will not move me from this door.", tone = "boss" },
					{ who = "Taeri", line = "Everyone at once! Now! All of us, at once!" },
				},
			},
			won = {
				{ who = "{boss}", line = "Seven came to my door from the other side, once. They knocked. I did not answer. I am sorry for it.", tone = "boss" },
			},
			lost = { { who = "Taeri", line = "Pull them back! Shields on the sled! Move!" } },
			fled = { { who = "{ally}", line = "Back to the Gate! Don't look at the sky, just run!", tone = "party" } },
		},
	},

	hc_12 = {
		theme = "throne",
		title = "The Long Hall",
		bossName = "The Warden",
		bossTitle = "Keeper of everything the closing Gates leave behind",
		bossKind = "rune_sentinel",
		bossScale = 2.4,
		rooms = {
			{ name = "The Shelves", kinds = { "living_armor", "gargoyle" }, count = 8 },
			{ name = "The Catalogue", kinds = { "rune_sentinel", "grave_knight" }, count = 5 },
			{ name = "The Cage of Keys" },
		},
		beats = {
			enter = {
				{ who = "Taeri", line = "Together. Just this once. Don't make it weird." },
				{ who = "{ally}", line = "Is that a whole ambulance? On a shelf?", tone = "party" },
				{ who = "{ally2}", line = "Somebody's lunchbox. With a name on it. Oh, {you}.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally2}", line = "The armour's moving! There's nothing inside it!", tone = "party" } },
				[2] = { { who = "{boss}", line = "You are not on my list. Everything in this hall is on my list.", tone = "boss" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Every shelf has a label. Every single thing in here has a label.", tone = "party" } },
				[2] = { { who = "Taeri", line = "I can see them. {you}, I can see them. In a cage at the end. Seven." } },
			},
			boss = {
				{ who = "{boss}", line = "These items are filed. Filed things stay filed.", tone = "boss" },
				{ who = "{boss}", line = "You will be filed also. Under: came looking.", tone = "boss" },
				{ who = "Jiwon", line = "Whoever you are, don't let it touch you with the keys!" },
			},
			phase = {
				[2] = {
					{ who = "{boss}", line = "The shelves will close.", tone = "boss" },
					{ who = "{ally}", line = "The shelves are moving! Stay in the aisle!", tone = "party" },
				},
				[3] = {
					{ who = "{boss}", line = "Lockdown.", tone = "boss" },
					{ who = "Taeri", line = "It's locking everything! Hit it before it locks us!" },
				},
			},
			won = {
				{ who = "{boss}", line = "Item... unfiled.", tone = "boss" },
				{ who = "Taeri", line = "The cage. {you}, the cage is open!" },
				{ who = "Jiwon", line = "Who are you? ...Never mind. Never mind. Is that Doyeon at the door?" },
			},
			lost = { { who = "Taeri", line = "Get them out! I'm going back in for the seven. Go!" } },
			fled = { { who = "{ally}", line = "Down the hall! Don't touch the shelves! Don't touch anything!", tone = "party" } },
		},
	},
}
