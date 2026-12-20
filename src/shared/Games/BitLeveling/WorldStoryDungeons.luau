--[[
	THE WORLD'S STORY: ITS GATES (BitLeveling, ORIGINAL GAME CONTENT). The walked dungeons of the
	world's arcs and disasters (Events/WS_*.luau: a GO IN choice's `story`), in StoryDungeons'
	shape (see the comment at its top). Spec merges them into pack.storyDungeons.

		ws_isle_beach, ws_isle_hive        Saltwind Island, cut off by the Glasswing swarm
		ws_crown_vanguard                  the Old Crowns' herald, first through
		ws_crown_tide / _stone / _thorn    the three fronts of the war of the Old Crowns
		ws_far_ash / _flood / _frost / _sand / _silent   the five disasters abroad

	Who talks: the party ({ally}, {ally2}: whoever came in with you, the Hunter who asked you
	along among them), the boss when it would, and the strike leader at the door. Nothing here is
	a canon place, monster or person.
]]

return {
    ws_breaker={
        theme="subway",title="Undertow",bossName="The Bell Eater",bossTitle="Undertow",
        bossKind="abyss_serpent",bossScale=3.2,
        rooms={{name="Ticket hall at low tide",kinds={"reef_crab","merfolk_harpooner"},count=6},{name="Under the false ferry"}},
        beats={
            enter={{who="{ally}",line="Water above us. Tracks below. Who built a station under the sea?",tone="party"}},
            cleared={[1]={{who="{you}",line="Those lights are teeth. Run!"}}},
            boss={{who="{boss}",line="All thirty aboard. Shall I count again?",tone="boss"}},
            phase={[2]={{who="{ally}",line="It’s turning the wreck over. Move!",tone="danger"}}},
            won={{who="{you}",line="There’s a phone inside its jaw. It’s ringing."}},
            lost={{who="{ally}",line="Grab my hand!",tone="party"}},
            fled={{who="{you}",line="Everyone out!"}},
        },
    },
    ws_echo={
        theme="graveyard",title="The last call",bossName="The Borrowed Voice",bossTitle="The last call",
        bossKind="barrow_wight",bossScale=3.2,
        rooms={{name="The switchboard",kinds={"skeleton","ghoul"},count=6},{name="The missing minute"}},
        beats={
            enter={{who="{ally}",line="Thousands of lines. All calling the same number. Yours.",tone="party"}},
            cleared={[1]={{who="{you}",line="Cut the wires before it learns another voice."}}},
            boss={{who="{boss}",line="I know what you will say before you say it.",tone="boss"}},
            phase={[2]={{who="{ally}",line="The phones are ringing together. Watch the floor!",tone="danger"}}},
            won={{who="{you}",line="One working phone. One minute. Make it count."}},
            lost={{who="{ally}",line="Grab my hand!",tone="party"}},
            fled={{who="{you}",line="Everyone out!"}},
        },
    },
	-- ══ SALTWIND ISLAND ════════════════════════════════════════════════════════
	ws_isle_beach = {
		theme = "coral",
		title = "The Beach at Saltwind",
		bossName = "Glasswing Knight",
		bossTitle = "Guard of the beach",
		bossKind = "wasp_hornet_guard",
		bossScale = 2.2,
		rooms = {
			{ name = "The Landing Sand", kinds = { "wasp_drone", "brine_crab" }, count = 7 },
			{ name = "The Cliff Path", kinds = { "wasp_lancer", "wasp_drone" }, count = 6 },
			{ name = "The Lighthouse Steps" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "Boats are in. Off the sand fast, {you}. They see us on the sand.", tone = "party" },
				{ who = "{you}", line = "Light's still on in the lighthouse. Someone is up there." },
			},
			room = {
				[1] = { { who = "{ally}", line = "Here they come! Down off the cliffs!", tone = "party" } },
				[2] = { { who = "{ally2}", line = "Lancers on the path. Keep your back to the rock.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Sand's ours. The second boat can land.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "Steps ahead. Something big is sitting on them.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "*a hum you feel in your teeth*", tone = "boss" },
				{ who = "{ally}", line = "That's the guard. Down it and the beach is ours.", tone = "party" },
			},
			phase = { [2] = { { who = "{ally}", line = "It called the cliffs! Watch the sky!", tone = "party" } } },
			won = {
				{ who = "{ally}", line = "Beach is ours! Light the flare!", tone = "party" },
				{ who = "{you}", line = "Lighthouse! You can come down now!" },
			},
			lost = { { who = "{ally}", line = "Back to the boats! I've got you, I've got you.", tone = "party" } },
			fled = { { who = "{ally}", line = "Pull back to the water. The next wave will take it.", tone = "party" } },
		},
	},
	ws_isle_hive = {
		theme = "hive",
		title = "The Hive of Saltwind",
		bossName = "The Glasswing Queen",
		bossTitle = "Heart of the hive",
		bossKind = "wasp_matriarch",
		bossScale = 3.2,
		rooms = {
			{ name = "The Paper Halls", kinds = { "wasp_drone", "wasp_spitter" }, count = 8 },
			{ name = "The Brood Rooms", kinds = { "wasp_lancer", "wasp_hornet_guard" }, count = 6 },
			{ name = "The Glass Throne" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "The whole island hums in here. Stay close.", tone = "party" },
				{ who = "{ally2}", line = "The walls are made of paper. Old maps. Old books. The town's.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally}", line = "Spitters up top! Keep moving!", tone = "party" } },
				[2] = { { who = "{ally}", line = "The brood rooms. If we stop here, we stop the swarm.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally2}", line = "Quiet. Too quiet. She knows we're here.", tone = "party" } },
				[2] = { { who = "{ally}", line = "No more brood. Just her now.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "*the whole hive goes silent*", tone = "boss" },
				{ who = "{you}", line = "There she is. All of this was her." },
			},
			phase = {
				[2] = { { who = "{ally}", line = "The walls are opening! Guards!", tone = "party" } },
				[3] = { { who = "{ally2}", line = "She's tearing the hive down on us! Finish it, {you}!", tone = "party" } },
			},
			won = {
				{ who = "{ally}", line = "She's down. Listen. The humming is stopping. All over the island.", tone = "party" },
				{ who = "{you}", line = "Saltwind is free." },
			},
			lost = { { who = "{ally}", line = "Out! Out the way we came! Don't stop!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Back to the beach. We'll come again with more.", tone = "party" } },
		},
	},

	-- ══ THE OLD CROWNS ═════════════════════════════════════════════════════════
	ws_crown_vanguard = {
		theme = "warcamp",
		title = "The Herald's Camp",
		bossName = "The Crowned Herald",
		bossTitle = "First through, for the Old Crowns",
		bossKind = "demon_knight",
		bossScale = 2.4,
		rooms = {
			{ name = "The Black Banners", kinds = { "imp", "demon_soldier" }, count = 7 },
			{ name = "The Herald's Tent" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "They built a camp. In one night. In the middle of the park.", tone = "party" },
				{ who = "{you}", line = "Then we take it down in one morning." },
			},
			room = { [1] = { { who = "{ally}", line = "Banner guards! Cut the banners, they burn near them!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "Banners are down. The tent. It's in the tent.", tone = "party" } } },
			boss = {
				{ who = "{boss}", line = "Kneel. Your new rulers are coming.", tone = "boss" },
				{ who = "{you}", line = "Nobody here is kneeling." },
			},
			phase = { [2] = { { who = "{boss}", line = "Hear me, Crowns! This world fights!", tone = "boss" } } },
			won = { { who = "{ally}", line = "The horn's broken. Whatever was coming heard that.", tone = "party" } },
			lost = { { who = "{ally}", line = "Pull back to the road! The army is coming up behind us!", tone = "party" } },
			fled = { { who = "{ally}", line = "Out. We tell them what we saw. That matters too.", tone = "party" } },
		},
	},
	ws_crown_tide = {
		theme = "drowned",
		title = "The Drowned Front",
		bossName = "Ismaer, the Drowned Queen",
		bossTitle = "One of the Old Crowns",
		bossKind = "naga_tidecaller",
		bossScale = 3.0,
		rooms = {
			{ name = "The Flooded Square", kinds = { "merfolk_warrior", "merfolk_harpooner" }, count = 7 },
			{ name = "The Sunken Station", kinds = { "naga", "naga_siren" }, count = 6 },
			{ name = "The Tide Throne" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "This was the harbour market. The water came up in an hour.", tone = "party" },
				{ who = "{you}", line = "Then it goes back down when she does." },
			},
			room = {
				[1] = { { who = "{ally}", line = "Harpoons! Stay behind the stalls!", tone = "party" } },
				[2] = { { who = "{ally2}", line = "Don't listen to the singing. Hum something. Anything.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Square's clear. The water's going the wrong way. Towards her.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "The throne is past the platform. I can hear waves. Inside.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Your world is dry. I will fix that.", tone = "boss" },
				{ who = "{you}", line = "We like it dry." },
			},
			phase = {
				[2] = { { who = "{boss}", line = "Come, tide. Come.", tone = "boss" } },
				[3] = { { who = "{ally}", line = "She's letting the whole sea in! Now, {you}! Now!", tone = "party" } },
			},
			won = { { who = "{ally}", line = "The water's going down. It's really going down!", tone = "party" } },
			lost = { { who = "{ally}", line = "Grab on to me! Swim for the stairs!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Up the stairs, everyone! Up!", tone = "party" } },
		},
	},
	ws_crown_stone = {
		theme = "quarry",
		title = "The Stone Front",
		bossName = "Dolgrim, the Stone King",
		bossTitle = "One of the Old Crowns",
		bossKind = "dwarf_deepking",
		bossScale = 2.8,
		rooms = {
			{ name = "The Broken Road", kinds = { "cobble_golem", "dwarf_stonebreaker" }, count = 6 },
			{ name = "The King's Cut", kinds = { "stone_golem", "dwarf_rockcaller" }, count = 5 },
			{ name = "The Stone Throne" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "He's digging the city out from under itself. Block by block.", tone = "party" },
				{ who = "{you}", line = "Then we stop the digging." },
			},
			room = {
				[1] = { { who = "{ally}", line = "The rocks are walking! Hit the cracks!", tone = "party" } },
				[2] = { { who = "{ally2}", line = "Rockcallers. Watch the ceiling.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Road's clear. He's at the bottom of the cut.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "I can hear him. Like a mountain breathing.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Small people. Small walls. I will take them.", tone = "boss" },
				{ who = "{you}", line = "Come and try." },
			},
			phase = {
				[2] = { { who = "{boss}", line = "Enough. Now I stop playing.", tone = "boss" } },
				[3] = { { who = "{ally}", line = "He's bringing the cut down! Finish him!", tone = "party" } },
			},
			won = { { who = "{ally}", line = "A king. You just brought down a king.", tone = "party" } },
			lost = { { who = "{ally}", line = "Up the road! Go, go, go!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Out of the cut before it falls!", tone = "party" } },
		},
	},
	ws_crown_thorn = {
		theme = "thornmaze",
		title = "The Thorn Front",
		bossName = "Ysolde, the Thorn Mother",
		bossTitle = "One of the Old Crowns",
		bossKind = "elder_treant",
		bossScale = 2.6,
		rooms = {
			{ name = "The Overgrown Park", kinds = { "vine_lasher", "forest_elf_thornblade" }, count = 7 },
			{ name = "The Briar Gate", kinds = { "treant", "forest_elf_snarer" }, count = 5 },
			{ name = "The Thorn Throne" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "Three days ago this was a car park. Look at it.", tone = "party" },
				{ who = "{ally2}", line = "The air is sweet. Too sweet. Cover your mouth.", tone = "party" },
			},
			room = {
				[1] = { { who = "{ally}", line = "The vines are grabbing! Cut, don't pull!", tone = "party" } },
				[2] = { { who = "{ally2}", line = "The trees are moving. All of them.", tone = "party" } },
			},
			cleared = {
				[1] = { { who = "{ally}", line = "Park's clear. There's a gate made of briars ahead.", tone = "party" } },
				[2] = { { who = "{ally2}", line = "She's past this. I can smell gold.", tone = "party" } },
			},
			boss = {
				{ who = "{boss}", line = "Shh. Grow quiet. Grow still.", tone = "boss" },
				{ who = "{you}", line = "No. Wake up, everyone. Stay awake." },
			},
			phase = {
				[2] = { { who = "{boss}", line = "Bloom, my children.", tone = "boss" } },
				[3] = { { who = "{ally}", line = "She's becoming the whole forest! Hit the heart, {you}!", tone = "party" } },
			},
			won = { { who = "{ally}", line = "The vines are letting go. Everywhere. Listen to the cars!", tone = "party" } },
			lost = { { who = "{ally}", line = "Out of the briars! Keep your eyes open!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Back! The roots are closing behind us!", tone = "party" } },
		},
	},

	-- ══ ABROAD ═════════════════════════════════════════════════════════════════
	ws_far_ash = {
		theme = "caldera",
		title = "The Burning Mountain",
		bossName = "The Ash Titan",
		bossTitle = "What climbed out of the mountain",
		bossKind = "cinder_giant",
		bossScale = 2.4,
		rooms = {
			{ name = "The Ash Road", kinds = { "fire_elemental", "magma_slime" }, count = 7 },
			{ name = "The Crater" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "The town is at the bottom of this road. Everything up here is ours to stop.", tone = "party" },
				{ who = "{you}", line = "It's hot enough to cook on the rocks." },
			},
			room = { [1] = { { who = "{ally}", line = "The fire's alive! Keep moving!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "Crater's up ahead. The ground's shaking.", tone = "party" } } },
			boss = { { who = "{boss}", line = "*a roar like a mountain falling*", tone = "boss" } },
			phase = { [2] = { { who = "{ally}", line = "It's cracking open! Stay out of the glow!", tone = "party" } } },
			won = { { who = "{ally}", line = "It's cooling. It's going grey. We did it!", tone = "party" } },
			lost = { { who = "{ally}", line = "Back down the road! Go!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Off the mountain! The local teams are holding the town.", tone = "party" } },
		},
	},
	ws_far_flood = {
		theme = "subway",
		title = "The Flooded City",
		bossName = "The River Serpent",
		bossTitle = "What came up the river",
		bossKind = "abyss_serpent",
		bossScale = 2.0,
		rooms = {
			{ name = "The Flooded Platform", kinds = { "merfolk_harpooner", "reef_crab" }, count = 7 },
			{ name = "The Pump Hall" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "Water's up to the second step. The pumps are below us.", tone = "party" },
				{ who = "{you}", line = "Then we go down." },
			},
			room = { [1] = { { who = "{ally}", line = "In the water! Under the water!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "The pump hall. Something is wrapped round the pumps.", tone = "party" } } },
			boss = { { who = "{boss}", line = "*the river rises*", tone = "boss" } },
			phase = { [2] = { { who = "{ally}", line = "It's under! Watch the current!", tone = "party" } } },
			won = { { who = "{ally}", line = "The pumps are turning! The water's going down!", tone = "party" } },
			lost = { { who = "{ally}", line = "Up! Up the stairs! Hold on to me!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Back up! Boats are waiting.", tone = "party" } },
		},
	},
	ws_far_frost = {
		theme = "crevasse",
		title = "The Frozen Pass",
		bossName = "The Winter Wolf",
		bossTitle = "What led the winter down the pass",
		bossKind = "moon_wolf",
		bossScale = 2.6,
		rooms = {
			{ name = "The Snow Road", kinds = { "frost_wolf", "storm_wolf" }, count = 7 },
			{ name = "The Pass" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "The villages are under the snow line. The pass is the only road out.", tone = "party" },
				{ who = "{you}", line = "Then the pass stays open." },
			},
			room = { [1] = { { who = "{ally}", line = "Wolves! In the snow! Backs together!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "Something big is at the top. It's calling them.", tone = "party" } } },
			boss = { { who = "{boss}", line = "*a howl across the whole mountain*", tone = "boss" } },
			phase = { [2] = { { who = "{ally}", line = "The pack's coming back! Hold!", tone = "party" } } },
			won = { { who = "{ally}", line = "The snow's stopping. The road is open!", tone = "party" } },
			lost = { { who = "{ally}", line = "Down the pass! Don't stop till the village!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Back to the trucks! Get the families moving!", tone = "party" } },
		},
	},
	ws_far_sand = {
		theme = "saltflat",
		title = "The Sinking City",
		bossName = "The Dune Emperor",
		bossTitle = "What woke under the desert city",
		bossKind = "emperor_scorpion",
		bossScale = 2.2,
		rooms = {
			{ name = "The Sunk Market", kinds = { "scorpling", "sand_scorpion" }, count = 8 },
			{ name = "The Pit" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "The whole old town has sunk a floor. The sand's still moving.", tone = "party" },
				{ who = "{you}", line = "Stay on the hard ground." },
			},
			room = { [1] = { { who = "{ally}", line = "Under the sand! Feel for it!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "The pit. It's digging the city down from there.", tone = "party" } } },
			boss = { { who = "{boss}", line = "*the sand starts to move on its own*", tone = "boss" } },
			phase = { [2] = { { who = "{ally}", line = "It's digging! The floor is going! Jump!", tone = "party" } } },
			won = { { who = "{ally}", line = "The sand's still. The city's still standing!", tone = "party" } },
			lost = { { who = "{ally}", line = "Grab the rope! Climb!", tone = "party" } },
			fled = { { who = "{ally2}", line = "Back to the wall! The locals have ropes!", tone = "party" } },
		},
	},
	ws_far_silent = {
		theme = "graveyard",
		title = "The Silent City",
		bossName = "The Hush Lord",
		bossTitle = "What emptied the silent city",
		bossKind = "barrow_wight",
		bossScale = 2.6,
		rooms = {
			{ name = "The Empty Streets", kinds = { "skeleton", "ghoul" }, count = 7 },
			{ name = "The Bell Square" },
		},
		beats = {
			enter = {
				{ who = "{ally}", line = "Not a bird. Not a car. A whole city, and nothing.", tone = "party" },
				{ who = "{you}", line = "The people got out. That's what matters. Now we take it back." },
			},
			room = { [1] = { { who = "{ally}", line = "They're coming out of the doors! Stay in the light!", tone = "party" } } },
			cleared = { [1] = { { who = "{ally2}", line = "The square. The bells. That's where it is.", tone = "party" } } },
			boss = { { who = "{boss}", line = "*one bell, far away, then closer*", tone = "boss" } },
			phase = { [2] = { { who = "{ally}", line = "Every bell is ringing! Cover your ears and hit it!", tone = "party" } } },
			won = { { who = "{ally}", line = "Hear that? Birds. The birds are back.", tone = "party" } },
			lost = { { who = "{ally}", line = "Out of the square! Keep talking, don't go quiet!", tone = "party" } },
			fled = { { who = "{ally2}", line = "To the gate! The city can wait one more day.", tone = "party" } },
		},
	},
}
