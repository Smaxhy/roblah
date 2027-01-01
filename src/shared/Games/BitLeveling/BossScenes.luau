--[[
	BOSS SCENES (BitLeveling, ORIGINAL staging): what each boss of Bosses.luau is in the world, and
	where it is fought. Pure data. The server's dungeons read it: HunterLive/Dungeon stands the
	boss up from `kind` and `scale`; HunterLive/DungeonBuilder builds its place from `theme` (and
	makes the boss room tall enough for `tall` and `hover`, and lights a `red` Gate red).

	  BossScenes[bossId] (the same as BossScenes.bosses[bossId]) = {
	    kind      the monster it is (Hunter/Monsters kind id: the game's own model)
	    tall      how tall it stands, in studs (a Hunter is about five and a half: a boss towers)
	    scale     the same thing as a multiple of the kind's own model (what a spawner passes on:
	              tall / the model's own height, measured on the built models)
	    rank      the Gate's real rank, 1 (E) to 6 (S)          red  a Red Gate's boss
	    theme     its dungeon (BossScenes.themes; built from parts by server/HunterLive/DungeonBuilder)
	    variant   a turn on the theme, hover (how high a flier or a wraith rides), dais, entrance
	              ("stand" | "stride" | "drop" | "rise" | "wake": how it could be revealed), minion (its
	              kin, a Monsters kind) and moves ([move id] = { style, element?, minion? }: how each
	              of its moves could be drawn) are notes for whoever stages its fight; nothing reads
	              them yet
	  }
	  BossScenes.familyTheme[family]: where a monster family lives (its dungeon's theme).
	  BossScenes.foes[foeId], BossScenes.kindFor(enemy, name, Monsters) and BossScenes.placeFor(...)
	  work out a monster kind and a place for any other foe the engine names.

	Nothing here is a canon individual or a canon place: the bosses are the game's own, and so are
	their rooms.
]]

local BossScenes = {}

-- ── the chambers ─────────────────────────────────────────────────────────────
-- (what a theme is called, and a line for the docs; the parts are server/HunterLive/DungeonBuilder's)
BossScenes.themes = {
	cavern = { name = "Limestone Cavern", line = "Stalactites, a rough stone floor, mana crystals in the walls." },
	mine = { name = "Crystal Mine", line = "Timber frames down a tunnel, rails, a cart, seams of crystal." },
	nest = { name = "Web Nest", line = "A great web behind the brood, egg sacs on threads, cocoons." },
	fort = { name = "Timber Fort Hall", line = "A palisade, roof trusses, banners and braziers." },
	crypt = { name = "Crypt", line = "Vaults on square pillars, stone coffins, candles." },
	ruin = { name = "Drowned Ruin", line = "Black water over the floor, broken columns, a stair to an altar." },
	grove = { name = "Forest Shrine", line = "Great trunks, a shrine gate, lanterns in the dark." },
	ice = { name = "Ice Hall", line = "Pillars of ice, icicles, a frozen fall behind the boss." },
	forge = { name = "Deep Forge", line = "Rune pillars, channels of molten metal, a furnace mouth." },
	hive = { name = "Hive Heart", line = "Walls of amber cells, ribs of resin, the royal chamber." },
	throne = { name = "Tower Throne", line = "A long hall of tall pillars, a stair, a throne, banners." },
	snowfield = { name = "Snowfield", line = "Open snow under a strange sky, dead pines, standing ice." },
	ridge = { name = "Sky Ridge", line = "A ledge above the clouds, rock spires, a nest of branches." },
	lair = { name = "Volcanic Lair", line = "Basalt columns round a lake of fire, a hoard, embers." },
	-- (a Dungeon Break, and places a fight outside a Gate could be: only the street has a dungeon)
	street = { name = "The Street", line = "Asphalt, lamps, shopfronts; a Gate's light down the road." },
	alley = { name = "Back Alley", line = "Brick walls, a fire escape, one lamp." },
	dojo = { name = "Training Hall", line = "A sparring ring on a wooden floor, racks, banners." },
	rooftop = { name = "Rooftop", line = "A roof at night, the city below, tanks and vents." },
}

-- ── the bosses ───────────────────────────────────────────────────────────────
BossScenes.bosses = {
	-- the class trials' keepers (Bosses_Trials.luau, TrialGates.luau): far stronger than any S-rank Gate's
	trial_boss_1 = { kind = "rune_sentinel", tall = 32.6, scale = 2.6, rank = 6, theme = "ruin", entrance = "wake", dais = 1.4 },
	trial_boss_2 = { kind = "crystal_golem", tall = 28.7, scale = 2.8, rank = 6, theme = "ice", entrance = "rise", dais = 1.4 },
	trial_boss_3 = { kind = "colossus", tall = 50.2, scale = 2.2, rank = 6, theme = "throne", entrance = "stride", dais = 1.6 },
	-- E
	goblin_chief = {
		kind = "goblin_warboss", tall = 14, scale = 2.15, rank = 1, theme = "cavern", variant = "warren", entrance = "stride", dais = 1.2, minion = "goblin",
		moves = { stab = { style = "strike" }, call = { style = "summon", minion = "goblin" } },
	},
	bat_matriarch = {
		kind = "shriek_bat", tall = 10.5, scale = 3.62, rank = 1, red = true, theme = "cavern", variant = "roost", entrance = "drop", hover = 7, minion = "cave_bat",
		moves = { dive = { style = "dive" }, shriek = { style = "roar", element = "sound" }, swarm = { style = "summon", minion = "cave_bat" } },
	},
	kobold_tunnel_boss = {
		kind = "kobold_foreman", tall = 13.5, scale = 3.14, rank = 1, theme = "mine", entrance = "stride", dais = 1.0, minion = "kobold",
		moves = { pick = { style = "strike", element = "earth" }, cave_in = { style = "collapse", element = "earth" }, swarm = { style = "summon", minion = "kobold" } },
	},
	-- D
	brood_mother = {
		kind = "weaver_spider", tall = 12, scale = 2.67, rank = 2, theme = "nest", entrance = "drop", minion = "spiderling",
		moves = { fangs = { style = "strike", element = "venom" }, web = { style = "web" }, brood = { style = "summon", minion = "spiderling" } },
	},
	hob_captain = {
		kind = "hobgoblin", tall = 15, scale = 2.94, rank = 2, red = true, theme = "fort", entrance = "stride", dais = 1.4, minion = "goblin",
		moves = { pike = { style = "strike" }, drill = { style = "summon", minion = "goblin" } },
	},
	bone_captain = {
		kind = "skeleton", tall = 15.5, scale = 3.3, rank = 2, theme = "crypt", entrance = "wake", dais = 1.4, minion = "skeleton",
		moves = { blade = { style = "strike" }, rank = { style = "summon", minion = "skeleton" } },
	},
	-- C
	orc_warlord = {
		kind = "orc_warchief", tall = 17.5, scale = 1.72, rank = 3, theme = "fort", variant = "warcamp", entrance = "stride", dais = 1.6, minion = "orc",
		moves = { cleave = { style = "slam" }, roar = { style = "roar" } },
	},
	naga_matriarch = {
		kind = "naga_tidecaller", tall = 15, scale = 1.97, rank = 3, red = true, theme = "ruin", entrance = "rise", dais = 1.6,
		moves = { trident = { style = "strike", element = "water" }, coil = { style = "sweep", element = "water" }, tide = { style = "wave", element = "water" } },
	},
	elf_huntmaster = {
		kind = "forest_elf_ranger", tall = 16, scale = 2.58, rank = 3, theme = "grove", entrance = "stand", dais = 1.8, minion = "forest_elf_scout",
		moves = { arrow = { style = "shot", element = "wind" }, volley = { style = "rain", element = "wind" }, twin = { style = "sweep", element = "wind" } },
	},
	-- B
	frost_bear = {
		kind = "ice_bear_alpha", tall = 16, scale = 1.67, rank = 4, theme = "ice", entrance = "stride", dais = 0.8,
		moves = { maul = { style = "slam", element = "frost" }, blizzard = { style = "rain", element = "frost" } },
	},
	wraith_lord = {
		kind = "wraith", tall = 18, scale = 2.2, rank = 4, red = true, theme = "crypt", variant = "catacomb", entrance = "rise", hover = 1.2,
		moves = { scythe = { style = "sweep", element = "void" }, dread = { style = "gaze", element = "void" }, phantoms = { style = "phantoms", element = "void" } },
	},
	forge_lord = {
		kind = "dwarf_forgelord", tall = 18, scale = 2.47, rank = 4, theme = "forge", entrance = "stand", dais = 1.8, minion = "dwarf_axeguard",
		moves = { hammer = { style = "slam", element = "fire" }, wall = { style = "summon", minion = "dwarf_axeguard" }, fire = { style = "nova", element = "fire" } },
	},
	-- A
	golem_lord = {
		kind = "stone_golem", tall = 22, scale = 1.55, rank = 5, theme = "ruin", variant = "sanctum", entrance = "wake", dais = 0.8,
		moves = { slam = { style = "slam", element = "earth" }, shards = { style = "storm", element = "earth" } },
	},
	wyvern_queen = {
		kind = "wyvern", tall = 13, scale = 1.57, rank = 5, red = true, theme = "ridge", entrance = "drop", hover = 8,
		moves = { talons = { style = "dive" }, sting = { style = "sweep", element = "venom" }, breath = { style = "breath", element = "fire" } },
	},
	ice_elf_warchief = {
		kind = "ice_elf_warchief", tall = 20, scale = 2.15, rank = 5, theme = "snowfield", entrance = "stride", dais = 1.4, minion = "ice_elf_hunter",
		moves = { axe = { style = "sweep", element = "frost" }, hunt = { style = "summon", minion = "ice_elf_hunter" }, nova = { style = "nova", element = "frost" } },
	},
	hive_matron = {
		kind = "ant_royal_guard", tall = 17, scale = 3.86, rank = 5, theme = "hive", entrance = "stand", dais = 0.8, minion = "ant_soldier",
		moves = { mandibles = { style = "strike" }, acid = { style = "rain", element = "venom" }, guards = { style = "summon", minion = "ant_soldier" } },
	},
	dark_matriarch = {
		kind = "dark_elf_matriarch", tall = 19.5, scale = 2.1, rank = 5, red = true, theme = "throne", variant = "obsidian", entrance = "stand", dais = 3.2, minion = "phase_spider",
		moves = { drain = { style = "shot", element = "void" }, spiders = { style = "summon", minion = "phase_spider" } },
	},
	-- S
	dragonkin_tyrant = {
		kind = "dragonkin", tall = 23, scale = 1.41, rank = 6, theme = "lair", entrance = "wake", dais = 1.0,
		moves = { jaws = { style = "strike", element = "fire" }, flame = { style = "breath", element = "void" }, wing = { style = "nova", element = "wind" }, inferno = { style = "rain", element = "fire" } },
	},
	hollow_king = {
		kind = "hollow_king", tall = 23, scale = 1.48, rank = 6, red = true, theme = "throne", entrance = "wake", dais = 3.4, hover = 0.6, minion = "grave_knight",
		moves = { decree = { style = "shot", element = "void" }, court = { style = "summon", minion = "grave_knight" }, collapse = { style = "collapse", element = "earth" } },
	},
	frost_jarl = {
		kind = "frost_giant_jarl", tall = 30, scale = 0.88, rank = 6, theme = "snowfield", variant = "glacier", entrance = "stride",
		moves = { axe = { style = "slam", element = "frost" }, breath = { style = "breath", element = "frost" }, avalanche = { style = "collapse", element = "frost" } },
	},
	lich_archivist = {
		kind = "lich", tall = 21, scale = 1.86, rank = 6, theme = "ruin", variant = "archive", entrance = "rise", dais = 2.2, hover = 1.4, minion = "grave_knight",
		moves = { word = { style = "gaze", element = "void" }, raise = { style = "summon", minion = "grave_knight" }, frost = { style = "wave", element = "frost" } },
	},
	demon_noble = {
		kind = "demon_noble", tall = 25, scale = 1.56, rank = 6, theme = "throne", variant = "infernal", entrance = "stride", dais = 3.0, minion = "demon_soldier",
		moves = { sword = { style = "slam", element = "fire" }, host = { style = "summon", minion = "demon_soldier" }, meteor = { style = "rain", element = "fire" } },
	},
	-- the high levels' new Gate bosses
	stormwing_lord = {
		kind = "storm_wyvern", tall = 21.6, scale = 1.9, rank = 5, theme = "ridge", entrance = "drop", hover = 6,
		moves = { dive = { style = "dive", element = "lightning" }, storm = { style = "storm", element = "lightning" }, skyfall = { style = "rain", element = "lightning" } },
	},
	last_furnace = {
		kind = "inferno_elemental", tall = 23.9, scale = 1.5, rank = 6, theme = "throne", variant = "infernal", entrance = "rise", dais = 2.0,
		moves = { fist = { style = "slam", element = "fire" }, flare = { style = "nova", element = "fire" }, slag = { style = "rain", element = "fire" }, meltdown = { style = "collapse", element = "fire" } },
	},
	labyrinth_lord = {
		kind = "minotaur_champion", tall = 24.3, scale = 1.3, rank = 6, theme = "ruin", entrance = "stride", dais = 1.5,
		moves = { axe = { style = "slam", element = "earth" }, charge = { style = "sweep", element = "earth" }, stampede = { style = "collapse", element = "earth" } },
	},
	-- the Hunter's Chapters (Events/Chapter_*.luau): the same monster, size and place as the
	-- chapter's own Gate (StoryDungeons.luau), for the fallback fight and the boss room's height
	hc_brassjaw = {
		kind = "goblin_warboss", tall = 14.4, scale = 2.2, rank = 1, theme = "cavern", variant = "warren", entrance = "stride", dais = 1.2, minion = "goblin",
		moves = { club = { style = "strike" }, hoard = { style = "rain" } },
	},
	hc_skrit = {
		kind = "kobold_foreman", tall = 11.3, scale = 2.6, rank = 1, theme = "mine", entrance = "stride", dais = 1.0, minion = "kobold",
		moves = { pick = { style = "strike", element = "earth" }, props = { style = "collapse", element = "earth" }, shift = { style = "summon", minion = "kobold" } },
	},
	hc_silk_widow = {
		kind = "weaver_spider", tall = 11.6, scale = 2.6, rank = 2, theme = "nest", entrance = "drop", minion = "spiderling",
		moves = { fangs = { style = "strike", element = "venom" }, wrap = { style = "web" }, drop = { style = "dive" } },
	},
	hc_bell_warden = {
		kind = "grave_knight", tall = 17.7, scale = 1.8, rank = 2, theme = "crypt", entrance = "wake", dais = 1.4, minion = "skeleton",
		moves = { blade = { style = "strike" }, toll = { style = "roar", element = "sound" } },
	},
	hc_gral = {
		kind = "orc_warchief", tall = 18.4, scale = 1.8, rank = 3, theme = "fort", variant = "warcamp", entrance = "stride", dais = 1.6, minion = "orc",
		moves = { axe = { style = "slam" }, drums = { style = "roar" } },
	},
	hc_ilvaren = {
		kind = "forest_elf_druid", tall = 16.6, scale = 2.4, rank = 3, theme = "grove", entrance = "stand", dais = 1.8, minion = "forest_elf_scout",
		moves = { thorn = { style = "shot", element = "wind" }, roots = { style = "web", element = "earth" }, wood = { style = "storm", element = "earth" } },
	},
	hc_white_sow = {
		kind = "ice_bear_alpha", tall = 17.3, scale = 1.8, rank = 4, theme = "ice", entrance = "stride", dais = 0.8,
		moves = { maul = { style = "slam", element = "frost" }, quake = { style = "rain", element = "frost" } },
	},
	hc_hrodmar = {
		kind = "dwarf_forgelord", tall = 17.5, scale = 2.4, rank = 4, theme = "forge", entrance = "stand", dais = 1.8, minion = "dwarf_axeguard",
		moves = { hammer = { style = "slam", element = "fire" }, guard = { style = "summon", minion = "dwarf_axeguard" }, runes = { style = "nova", element = "fire" } },
	},
	hc_sivhra = {
		kind = "naga_tidecaller", tall = 14.5, scale = 1.9, rank = 5, theme = "ruin", entrance = "rise", dais = 1.6,
		moves = { trident = { style = "strike", element = "water" }, tide = { style = "wave", element = "water" }, flood = { style = "wave", element = "water" } },
	},
	hc_vathrek = {
		kind = "dragonkin_flamecaller", tall = 22, scale = 1.9, rank = 5, theme = "lair", entrance = "stand", dais = 1.0,
		moves = { quill = { style = "shot", element = "fire" }, audit = { style = "breath", element = "fire" }, lake = { style = "rain", element = "fire" } },
	},
	hc_hrimgar = {
		kind = "giant_youngling", tall = 34.1, scale = 1.8, rank = 6, theme = "snowfield", variant = "glacier", entrance = "stride",
		moves = { axe = { style = "slam", element = "frost" }, snow = { style = "rain", element = "frost" }, avalanche = { style = "collapse", element = "frost" } },
	},
	-- (the Night Carnival's host, on the night of the last show: Bosses_Carnival)
	last_guest = {
		kind = "last_guest", tall = 23.1, scale = 1, -- (26 to the tip of its crown)
		rank = 6, theme = "lastshow", entrance = "stand", dais = 0.4,
		moves = { saved_seat = { style = "strike", element = "void" }, paper_gale = { style = "sweep", element = "wind" } },
	},
	hc_warden = {
		kind = "rune_sentinel", tall = 30.1, scale = 2.4, rank = 6, theme = "throne", entrance = "wake", dais = 2.0, minion = "living_armor",
		moves = { keys = { style = "storm" }, file = { style = "gaze", element = "void" }, lockdown = { style = "collapse", element = "void" } },
	},
}

-- ── the places' own bosses (Bosses.luau tb_<place>_<rank letter>, from DungeonTypes.luau) ──────
-- Each stands in its own place as the monster DungeonTypes names, as tall as it says: its scale is
-- that height over the model's own (HEIGHT: the built models' heights in studs, measured by
-- tests/dungeon_types_check, which holds them to it).
local HEIGHT = {
	basilisk = 4.050, blade_mantis = 3.968, bog_toad = 3.154, cave_bear = 4.527, colossus = 24.720, crowned_slime = 4.707,
	crystal_golem = 9.774, dark_elf_sorceress = 6.854, demon_knight = 10.169, demon_noble = 14.988, demon_warlock = 9.800,
	dragonkin_flamecaller = 10.572, dwarf_runesmith = 4.469, elder_treant = 29.385, forest_elf_druid = 5.582,
	frost_elemental = 4.986, frost_troll = 10.393, goblin_warboss = 5.623, grave_knight = 9.468, harpy_shrieker = 5.024,
	hill_giant = 21.287, hobgoblin = 5.165, ice_elf_warchief = 8.290, inferno_elemental = 10.489,
	ironback_centipede = 2.105, kraken_spawn = 9.173, lich = 9.521, magma_golem = 14.442, merfolk_tidecaller = 8.774,
	minotaur = 12.812, minotaur_champion = 16.307, mud_golem = 5.241, naga_siren = 6.651, phase_spider = 4.321,
	rune_sentinel = 15.264, sabre_cat = 4.279, spore_shambler = 3.903, stone_golem = 13.956, storm_wyvern = 14.723,
	thunderbird = 6.996, treant = 18.664, troll = 9.089, warlord = 11.894, winged_ant = 3.043, wraith = 7.621,
	wyvern = 9.254,
	giant_rat = 1.001, wild_boar = 1.885, fold_dragon = 3.293, mimic = 2.643, abyss_serpent = 19.735, masque_of_the_court = 9.126,
	grand_orrery = 12.708, duskcrown_stag = 16.715, bone_drake = 11.938, deep_lantern = 7.958, curtain_king = 9.789, hollow_king = 13.359,
	jester_doll = 2.660, weeping_masque = 3.250, bell_hermit = 2.997, twin_masque = 6.701, planet_wheel = 4.523,
	ant_royal_guard = 4.046, dark_elf_matriarch = 8.212, dragonkin = 14.239, dwarf_forgelord = 6.150, forest_elf_ranger = 5.939,
	frost_giant_jarl = 29.972, giant_youngling = 15.360, ice_bear_alpha = 7.557, kobold_foreman = 3.158, naga_tidecaller = 8.716,
	-- (the Night Carnival's: their stand-in shapes, which end below a crown's or a spire's very tip)
	stubbit = 5.201, ratchet = 6.101, drub = 7.800, giltstride = 8.014, sundial = 8.899, pavilion = 7.431, last_guest = 23.103,
	orc_warchief = 8.892, shriek_bat = 2.652, skeleton = 4.334, weaver_spider = 4.662,
}
BossScenes.HEIGHT = HEIGHT
-- (a scene says how tall its boss stands; what that is of its model is worked out here, so a model
-- made again changes one number above and nothing else)
for _, scene in BossScenes.bosses do
	if HEIGHT[scene.kind] and scene.tall then
		scene.scale = math.floor(scene.tall / HEIGHT[scene.kind] * 1000 + 0.5) / 1000
	end
end
do
	local Types = require(script.Parent:WaitForChild("DungeonTypes"))
	for _, t in Types.list do
		if not BossScenes.themes[t.id] then
			BossScenes.themes[t.id] = { name = t.name, line = t.lore }
		end
		for _, r in if t.boss then Types.ownBossRanks(t) else {} do
			local tb = Types.ownBoss(t, r)
			if HEIGHT[tb.kind] then
				BossScenes.bosses[Types.bossId(t.id, r)] = {
					kind = tb.kind, tall = tb.tall, scale = math.floor(tb.tall / HEIGHT[tb.kind] * 1000 + 0.5) / 1000, rank = r, theme = t.id,
					hover = tb.hover, entrance = if tb.hover then "drop" else "stride", dais = 1.2,
					moves = { [tb.moves[1].id] = { style = "strike" }, [tb.moves[2].id] = { style = "rain" } },
				}
			end
		end
	end
end

-- ── the world's story bosses (Bosses_World.luau ws_<id>_<e..s>) ─────────────────────────────
-- Each is fought in the walked Gate its card sends you to (WorldStoryDungeons.luau: the island's
-- beach and hive, the Old Crowns' fronts, the five places abroad; a Dungeon Break's keeper under
-- the wrecked district), and stands there as that place's own boss stands, at every rank.
BossScenes.WORLD_PLACE = {
    breaker="subway",echo="graveyard",
	isle_knight = "coral", isle_queen = "hive", herald = "warcamp", tide = "drowned", stone = "quarry", thorn = "thornmaze",
	far_ash = "caldera", far_flood = "subway", far_frost = "crevasse", far_sand = "saltflat", far_silent = "graveyard",
	["break"] = "subway",
}
do
	local Types = require(script.Parent:WaitForChild("DungeonTypes"))
	for id, place in BossScenes.WORLD_PLACE do
		local t = Types.byId[place]
		local tb = t and t.boss
		if tb and HEIGHT[tb.kind] then
			for r, l in { "e", "d", "c", "b", "a", "s" } do
				BossScenes.bosses["ws_" .. id .. "_" .. l] = {
					kind = tb.kind, tall = tb.tall, scale = math.floor(tb.tall / HEIGHT[tb.kind] * 1000 + 0.5) / 1000, rank = r, theme = place,
					hover = tb.hover, entrance = if tb.hover then "drop" else "stride", dais = 1.2, moves = {},
				}
			end
		end
	end
end

-- ── the Measure's own (Bosses_Measure.luau; the story: MeasureArc.luau) ──
BossScenes.bosses.measure_weigher = { kind = "measure_weigher", tall = 47, scale = 2.3, rank = 6, theme = "examhall", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_auditor = { kind = "measure_auditor", tall = 44, scale = 2.2, rank = 6, theme = "ledgerhall", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_plumb = { kind = "measure_plumb", tall = 46, scale = 1.65, rank = 6, theme = "kw_marrowen", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_long = { kind = "measure_long", tall = 45, scale = 2.2, rank = 6, theme = "stairhall", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_crown = { kind = "measure_crown", tall = 44, scale = 2.7, rank = 6, theme = "stairhall", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_gatewright = { kind = "measure_gatewright", tall = 44, scale = 2.2, rank = 6, theme = "stairhall", entrance = "stand", dais = 1.2 }
BossScenes.bosses.measure_end = { kind = "measure_end", tall = 44, scale = 2, rank = 6, theme = "measureroom", entrance = "stand", dais = 1.2 }
-- (the dungeon beneath: BeneathGate.luau, Bosses_System.luau. Its way in is a film: client/Films/System)
BossScenes.bosses.the_system = { kind = "the_system", tall = 32, scale = 1, rank = 6, theme = "beneath", entrance = "stand", dais = 1.2, light = { 232, 230, 246 } }

-- a boss nobody wrote a scene for (a new one added to Bosses.luau): its Gate's rank from its
-- title, an everyday cavern, a monster of that rank
local RANK_KIND = { "hobgoblin", "troll", "orc_warchief", "ogre", "stone_golem", "colossus" }
function BossScenes.forBoss(bossId: string?, boss: any?): any
	local scene = bossId and BossScenes.bosses[bossId]
	if scene then
		return scene
	end
	local title = string.lower(tostring(boss and boss.title or ""))
	local letter = string.match(title, "(%a)%-rank")
	local rank = letter and string.find("edcbas", letter, 1, true) or 3
	return { kind = RANK_KIND[rank], tall = 12 + rank * 2, scale = 1.5, rank = rank, red = string.find(title, "red gate", 1, true) ~= nil, theme = "cavern", entrance = "stride", moves = {} }
end

-- the Gate rank's own light (E grey, D green, C blue, B violet, A orange, S red and gold), and a
-- Red Gate's
BossScenes.RANK_LIGHT = { { 170, 180, 205 }, { 96, 214, 136 }, { 92, 164, 255 }, { 172, 116, 255 }, { 255, 152, 64 }, { 255, 84, 72 } }
BossScenes.RED_LIGHT = { 255, 52, 58 }
BossScenes.RANK_LETTERS = { "E", "D", "C", "B", "A", "S" }
function BossScenes.lightOf(scene: any): { number }
	if scene.light then
		return scene.light
	end
	if scene.red then
		return BossScenes.RED_LIGHT
	end
	return BossScenes.RANK_LIGHT[math.clamp(scene.rank or 1, 1, 6)]
end

-- ── ordinary fights: the foe on the stage, and where ─────────────────────────
-- the fight screen's foe ids (Foes.luau) that aren't a bestiary family's
BossScenes.foes = {
	gate_e = { kind = "goblin", theme = "cavern", rank = 1 },
	gate_d = { kind = "beetle", theme = "cavern", rank = 2 },
	gate_c = { kind = "orc", theme = "fort", rank = 3 },
	gate_b = { kind = "ice_bear", theme = "ice", rank = 4 },
	gate_a = { kind = "stone_golem", theme = "ruin", rank = 5 },
	gate_s = { kind = "abyss_serpent", theme = "ruin", rank = 6 },
	foe_imps = { kind = "imp", theme = "lair", rank = 1 },
	foe_wyrms = { kind = "sand_wyrm", theme = "cavern", rank = 6 },
	foe_undead_low = { kind = "skeleton", theme = "crypt", rank = 1 },
	foe_undead_high = { kind = "grave_knight", theme = "crypt", rank = 5 },
	foe_dwarves_low = { kind = "dwarf_miner", theme = "mine", rank = 2 },
	foe_insects = { kind = "blade_mantis", theme = "hive", rank = 3 },
}
-- where a family lives (its chamber, for a fight inside a Gate)
BossScenes.familyTheme = {
	goblins = "cavern", kobolds = "mine", vermin = "cavern", orcs = "fort", high_orcs = "fort", ogres = "cavern", trolls = "cavern",
	giants = "snowfield", ice_elves = "snowfield", forest_elves = "grove", dark_elves = "throne", dwarves = "forge", lizardfolk = "ruin",
	naga = "ruin", ants = "hive", beetles = "cavern", mantises = "hive", centipedes = "cavern", scorpions = "cavern", spiders = "nest",
	wolves = "grove", bears = "ice", boars = "grove", great_cats = "grove", lycans = "grove", harpies = "ridge", drakes = "ridge",
	dragonkin = "lair", golems = "ruin", elementals = "lair", slimes = "cavern", undead = "crypt", demons = "throne", hounds = "lair",
	plants = "grove", aquatic = "ruin", constructs = "ruin", minotaurs = "fort", centaurs = "grove", basilisks = "cavern",
	sporefolk = "nest", wasps = "hive", shellbacks = "ruin", gremlins = "forge",
	-- (the newer ORIGINAL families: Hunter/MonsterKin.HOME)
	gloomhorns = "grove", cinderfolk = "forge", hermits = "coral", glassborn = "mirror", rollbacks = "quarry",
	marionettes = "toybox", anglers = "drowned", skyrays = "skyisle", masques = "sanctum", rimemoths = "ice",
	orreries = "clockwork", gourdlings = "graveyard", driftjellies = "coral", totems = "jungle", woolhorns = "snowfield",
	foldwings = "library", glimmersnails = "mushroom", carnival = "carnival", carnival_cast = "carnival", steppe_cast = "mirror", steppe_last = "mirror", ga_cast = "cavern",
}
-- words in a foe's name that say its family ("a dwarf shield wall", "ice elf hunters")
local FAMILY_WORDS = {
	{ "ice elf", "ice_elves" }, { "forest elf", "forest_elves" }, { "dark elf", "dark_elves" }, { "high orc", "high_orcs" },
	{ "goblin", "goblins" }, { "hobgoblin", "goblins" }, { "kobold", "kobolds" }, { "rat", "vermin" }, { "bat", "vermin" },
	{ "crawler", "vermin" }, { "orc", "orcs" }, { "ogre", "ogres" }, { "troll", "trolls" }, { "giant", "giants" }, { "dwarf", "dwarves" },
	{ "lizardman", "lizardfolk" }, { "lizardmen", "lizardfolk" }, { "toad", "lizardfolk" }, { "naga", "naga" }, { "ant", "ants" },
	{ "beetle", "beetles" }, { "scarab", "beetles" }, { "mantis", "mantises" }, { "centipede", "centipedes" }, { "wyrm", "centipedes" },
	{ "scorpion", "scorpions" }, { "spider", "spiders" }, { "wolf", "wolves" }, { "wolves", "wolves" }, { "bear", "bears" },
	{ "boar", "boars" }, { "razorback", "boars" }, { "panther", "great_cats" }, { "cat", "great_cats" }, { "tiger", "great_cats" },
	{ "lycan", "lycans" }, { "harpy", "harpies" }, { "harpies", "harpies" }, { "crow", "harpies" }, { "thunderbird", "harpies" },
	{ "wyvern", "drakes" }, { "drake", "drakes" }, { "dragon", "dragonkin" }, { "golem", "golems" }, { "colossus", "golems" },
	{ "elemental", "elementals" }, { "wisp", "elementals" }, { "slime", "slimes" }, { "skeleton", "undead" }, { "ghoul", "undead" },
	{ "wraith", "undead" }, { "lich", "undead" }, { "knight", "undead" }, { "dead", "undead" }, { "demon", "demons" }, { "imp", "demons" },
	{ "hound", "hounds" }, { "warhound", "hounds" }, { "treant", "plants" }, { "mandrake", "plants" }, { "vine", "plants" },
	{ "shambler", "plants" }, { "plant", "plants" }, { "merfolk", "aquatic" }, { "kraken", "aquatic" }, { "serpent", "aquatic" },
	{ "crab", "aquatic" }, { "armour", "constructs" }, { "armor", "constructs" }, { "mimic", "constructs" }, { "gargoyle", "constructs" },
	{ "sentinel", "constructs" }, { "construct", "constructs" }, { "minotaur", "minotaurs" }, { "centaur", "centaurs" },
	{ "basilisk", "basilisks" }, { "cockatrice", "basilisks" },
	{ "sporefolk", "sporefolk" }, { "fungal", "sporefolk" }, { "wasp", "wasps" }, { "hornet", "wasps" },
	{ "tortoise", "shellbacks" }, { "turtle", "shellbacks" }, { "shellback", "shellbacks" }, { "gremlin", "gremlins" },
	{ "gloomhorn", "gloomhorns" }, { "stag", "gloomhorns" }, { "cinderfolk", "cinderfolk" }, { "hermit", "hermits" },
	{ "glassborn", "glassborn" }, { "rollback", "rollbacks" }, { "marionette", "marionettes" }, { "puppet", "marionettes" },
	{ "angler", "anglers" }, { "skyray", "skyrays" }, { "manta", "skyrays" }, { "masque", "masques" },
	{ "rimemoth", "rimemoths" }, { "orrery", "orreries" }, { "gourdling", "gourdlings" },
	{ "gourd", "gourdlings" }, { "driftjelly", "driftjellies" }, { "jellyfish", "driftjellies" }, { "totem", "totems" },
	{ "totemkin", "totems" }, { "woolhorn", "woolhorns" }, { "yak", "woolhorns" }, { "ram", "woolhorns" },
	{ "foldwing", "foldwings" }, { "glimmersnail", "glimmersnails" }, { "snail", "glimmersnails" }, { "carnival", "carnival" },
}
-- a role that stands for its family in a fight (the pack's fighter, not its runt or its chief)
local ROLE_WEIGHT = { warrior = 5, elite = 4, brute = 4, archer = 2, caster = 2, shaman = 2, flier = 3, ambusher = 3, burrower = 2, summoner = 1, swarm = 2, leader = 1 }

-- words of a name, lower case, plurals folded ("Dire Wolves" -> dire, wolf)
local function words(text: string): { string }
	local out = {}
	for w in string.gmatch(string.lower(text), "[%a]+") do
		if w == "wolves" then
			w = "wolf"
		elseif w == "men" then
			w = "man"
		elseif string.sub(w, -3) == "men" and #w > 4 then
			w = string.sub(w, 1, -4) .. "man"
		elseif string.sub(w, -3) == "ies" and #w > 4 then
			w = string.sub(w, 1, -4) .. "y"
		elseif string.sub(w, -4) == "sses" then
			w = string.sub(w, 1, -3)
		elseif string.sub(w, -3) == "ses" and #w > 5 then
			w = string.sub(w, 1, -3)
		elseif string.sub(w, -1) == "s" and string.sub(w, -2) ~= "ss" and #w > 3 then
			w = string.sub(w, 1, -2)
		end
		table.insert(out, w)
	end
	return out
end
BossScenes.words = words

-- the family's kind that stands for it at a rank (at or under it, the nearest; a fighter first)
function BossScenes.familyKind(Monsters: any, family: string, rank: number?): string?
	local best, bestScore = nil, -math.huge
	for _, kind in (Monsters.FAMILIES and Monsters.FAMILIES[family]) or {} do
		local d = Monsters.DEFS[kind]
		if d then
			local gap = (rank or d.rank) - d.rank
			local score = (ROLE_WEIGHT[d.role] or 1) - math.abs(gap) * 3 - (if gap < 0 then 4 else 0)
			if score > bestScore then
				best, bestScore = kind, score
			end
		end
	end
	return best
end

-- An ordinary fight's foe as a monster kind: by its name ("a pack of dire wolves" is a Dire
-- Wolf), then by its family's words, then by its foe id, then by its Gate's rank. nil for a
-- person (the scene draws a Hunter, or someone off the street).
--   enemy = the clash's enemy { id, name, kind }     name = the foe's name as the card wrote it
function BossScenes.kindFor(enemy: any, name: string?, Monsters: any, Bestiary: any?): (string?, string?)
	local id = type(enemy) == "table" and enemy.id or nil
	if type(enemy) == "table" and enemy.kind ~= "creature" and enemy.kind ~= nil and not BossScenes.foes[id or ""] then
		return nil, nil
	end
	local preset = id and BossScenes.foes[id]
	local letter = type(id) == "string" and string.match(id, "^gate_(%a)$")
	local rank = (letter and string.find("edcbas", letter, 1, true)) or (preset and preset.rank) or nil
	local text = tostring(name or (type(enemy) == "table" and enemy.name) or "")
	local have = {}
	for _, w in words(text) do
		have[w] = true
	end
	-- 1. a kind whose whole name is in the foe's name: the longest name wins, then the nearest rank
	local best, bestN, bestGap = nil, 0, math.huge
	for _, kind in Monsters.ORDER or {} do
		local d = Monsters.DEFS[kind]
		local ws = words(d.name)
		local all = #ws > 0
		for _, w in ws do
			if not have[w] then
				all = false
				break
			end
		end
		if all then
			local gap = math.abs((rank or d.rank) - d.rank)
			if #ws > bestN or (#ws == bestN and gap < bestGap) then
				best, bestN, bestGap = kind, #ws, gap
			end
		end
	end
	if best then
		return best, Monsters.DEFS[best].family
	end
	-- 2. its family's word
	local lower = " " .. table.concat(words(text), " ") .. " "
	for _, fw in FAMILY_WORDS do
		if string.find(lower, " " .. fw[1] .. " ", 1, true) then
			local kind = BossScenes.familyKind(Monsters, fw[2], rank)
			if kind then
				return kind, fw[2]
			end
		end
	end
	-- 3. the foe's own family (Foes.luau's foe_<family>, through the bestiary)
	if preset then
		local d = Monsters.DEFS[preset.kind]
		return preset.kind, d and d.family or nil
	end
	if Bestiary and type(id) == "string" then
		for family, foeId in Bestiary.FOES or {} do
			if foeId == id then
				local kind = BossScenes.familyKind(Monsters, family, rank)
				if kind then
					return kind, family
				end
			end
		end
	end
	-- 4. anything out of a Gate: the rank's own
	if rank then
		local kind = RANK_KIND[rank]
		return kind, Monsters.DEFS[kind] and Monsters.DEFS[kind].family or nil
	end
	if type(enemy) == "table" and enemy.kind == "creature" then
		return "hobgoblin", "goblins"
	end
	return nil, nil
end

-- where an ordinary fight happens: a Gate in the street or a break is fought in the street;
-- inside a Gate, in the family's own kind of place; people, where the card was (its art)
local ART_PLACE = { street = "street", night = "alley", alley = "alley", home = "alley", hall = "dojo", office = "rooftop", entrance = "street", underpass = "street", gym = "dojo", school = "dojo", rooftop = "rooftop" }
function BossScenes.placeFor(enemy: any, family: string?, art: string?): string
	local id = type(enemy) == "table" and enemy.id or nil
	local creature = family ~= nil
	if creature then
		-- (a raid's fight is under the Gate; a Gate in the street and a break are in the street)
		if art == "street" or art == "night" or art == "entrance" then
			return "street"
		end
		local preset = id and BossScenes.foes[id]
		return (family and BossScenes.familyTheme[family]) or (preset and preset.theme) or "cavern"
	end
	return ART_PLACE[art or ""] or "alley"
end

-- BossScenes[bossId] is the boss's own entry (kind, tall, scale, theme...): the server's dungeon
-- reads it to stand the boss up
setmetatable(BossScenes, { __index = function(_, key)
	return BossScenes.bosses[key]
end })

return BossScenes
