--[[
	HOW EACH BOSS COMES IN, and how long the fight waits for it. The server holds the boss and its
	pack still for exactly this long (HunterLive/Dungeon), the client films it (client/BossStagings):
	both read this one table, so a scene can never outlast the peace it was given.

		BossEntrances.pick(id, kind, theme, seed?) -> staging
		BossEntrances.seconds(staging, seen, mid) -> how long the boss is held
]]
local E = {}

-- a staging: its length, and which bodies can play it (nil: any)
E.list = {
	throne = { len = 6.10 },
	snow = { len = 5.95 },
	hoard = { len = 5.90 },
	book = { len = 6.00 },
	bow = { len = 5.50 },
	maze = { len = 5.85 },
	pane = { len = 5.80 },
	count = { len = 5.70 },
	ember = { len = 5.75 },
	runes = { len = 6.10 },
	shards = { len = 5.75 },
	fall = { len = 6.20 },
	chrysalis = { len = 6 },
	crater = { len = 6 },
	snowdrift = { len = 5.57 },
	ceiling = { len = 5.25 },
	feast = { len = 5.70 },
	wall = { len = 5.75 },
	statue = { len = 5.60 },
	dark = { len = 5.50 },
	swoop = { len = 5.20 },
	chains = { len = 5.55 },
	molten = { len = 5.45 },
	deep = { len = 5.65 },
	souls = { len = 5.50 },
	ranks = { len = 5.80 },
	hunter = { len = 5.60 },
	bloom = { len = 5.65 },
	burrow = { len = 5.30 },
	storm = { len = 5.15 },
	anvil = { len = 5.75 },
	thread = { len = 5.45 },
	mirror = { len = 5.70 },
	titan = { len = 5.80 },
	pour = { len = 5.40 },
}
E.MOST = 5 -- (none is longer than this on screen: a longer one is played that much quicker)
E.SEEN = 1.5 -- (met before: its name and its voice; you keep the camera)
E.MID = 3.6 -- (a mid-boss's is cut to this)
E.TAIL = 0.45 -- (the hold lasts a little past the scene, so the first blow is never blind)

-- one boss, one way in
E.own = {
	hollow_king = "throne",
	frost_jarl = "snow",
	dragonkin_tyrant = "hoard",
	lich_archivist = "book",
	demon_noble = "bow",
	labyrinth_lord = "maze",
	hc_hrimgar = "pane",
	hc_warden = "count",
	last_furnace = "ember",
	trial_boss_1 = "runes",
	trial_boss_2 = "shards",
	trial_boss_3 = "fall",
}
-- a class trial's keeper, by its tier (`trial` on the scene; held for E.seconds of it)
E.trials = { "dark", "souls", "fall" }
-- the two island bosses, by their island (server/HunterLive/IslandOps holds them for ISLAND seconds)
E.islands = { saltwind = "chrysalis", jeju = "crater" }
E.ISLAND = 5.4
-- a kind's ways in (which: by the boss's own name, so it is always the same one)
E.kinds = {
	ant_royal_guard = { "ranks" }, winged_ant = { "bloom", "swoop" }, basilisk = { "burrow", "statue", "feast" }, blade_mantis = { "hunter", "ceiling" },
	bog_toad = { "deep" }, cave_bear = { "feast", "dark" }, sabre_cat = { "hunter", "feast" }, ice_bear_alpha = { "feast", "snowdrift" },
	colossus = { "titan" }, hill_giant = { "titan" }, giant_youngling = { "titan" }, frost_giant_jarl = { "snowdrift" }, frost_troll = { "snowdrift" },
	crowned_slime = { "pour" }, crystal_golem = { "statue", "souls" }, stone_golem = { "statue", "wall", "titan" }, mud_golem = { "burrow", "pour" }, magma_golem = { "molten" },
	rune_sentinel = { "statue", "souls" }, dark_elf_matriarch = { "dark" }, dark_elf_sorceress = { "mirror" }, demon_knight = { "chains", "dark" },
	demon_noble = { "dark" }, demon_warlock = { "souls", "molten" }, dragonkin = { "feast" }, dragonkin_flamecaller = { "molten", "swoop" },
	dwarf_forgelord = { "anvil" }, dwarf_runesmith = { "anvil" }, elder_treant = { "bloom", "titan" }, treant = { "bloom", "burrow" }, forest_elf_druid = { "bloom" },
	forest_elf_ranger = { "hunter" }, spore_shambler = { "bloom", "pour" }, frost_elemental = { "storm", "souls", "snowdrift" }, inferno_elemental = { "molten" },
	goblin_warboss = { "feast", "ranks" }, hobgoblin = { "ranks", "chains" }, kobold_foreman = { "burrow", "wall" }, troll = { "feast", "chains" },
	grave_knight = { "statue", "dark", "souls" }, skeleton = { "burrow" }, harpy_shrieker = { "swoop" }, thunderbird = { "storm", "swoop" }, wyvern = { "swoop" },
	storm_wyvern = { "storm" }, shriek_bat = { "ceiling" }, ironback_centipede = { "burrow", "wall", "ceiling" }, kraken_spawn = { "deep" }, merfolk_tidecaller = { "deep" },
	naga_siren = { "deep" }, naga_tidecaller = { "deep" }, lich = { "souls" }, wraith = { "souls", "dark" }, hollow_king = { "dark" }, minotaur = { "wall", "chains" },
	minotaur_champion = { "wall" }, orc_warchief = { "ranks", "chains" }, warlord = { "ranks", "chains", "dark" }, ice_elf_warchief = { "ranks", "snowdrift" },
	phase_spider = { "thread", "dark" }, weaver_spider = { "thread" },
}
-- a kind nobody listed: by its room
E.themes = { throne = "dark", snowfield = "snowdrift", ice = "snowdrift", nest = "thread", crypt = "statue", forge = "molten", drowned = "deep", hive = "bloom" }

function E.pick(id: string?, kind: string?, theme: string?, seed: number?): string
	local own = id and E.own[id]
	if own then
		return own
	end
	local ways = kind and E.kinds[kind]
	if ways then
		local n = 0
		for i = 1, #tostring(id or kind) do
			n += string.byte(tostring(id or kind), i)
		end
		return ways[(n + (seed or 0)) % #ways + 1]
	end
	return (theme and E.themes[theme]) or "dark"
end
function E.seconds(staging: string?, seen: boolean?, mid: boolean?): number
	if seen then
		return E.SEEN
	end
	local s = staging and E.list[staging]
	local len = if s then s.len else 3
	return (if mid then math.min(len, E.MID) else math.min(len, E.MOST)) + E.TAIL
end

-- ── it changes (client/BossPhases), it falls (client/LastBlow) ──
-- (whole the first time a life sees this boss's phase, or brings this boss down; after that the
-- change is only its roar and its words, and the fall is one short look)
E.PHASE, E.PHASE_SEEN = 2.6, 1.1
E.FALL, E.FALL_SEEN = 3.1, 0
local GROWS = { cave_bear = true, sabre_cat = true, wyvern = true, storm_wyvern = true, thunderbird = true, basilisk = true, ice_bear_alpha = true, kraken_spawn = true, elder_treant = true, treant = true, phase_spider = true, weaver_spider = true, ironback_centipede = true, bog_toad = true, dragonkin = true }
local ARMS = { warlord = true, demon_knight = true, hollow_king = true, demon_noble = true, grave_knight = true, orc_warchief = true, minotaur_champion = true, frost_giant_jarl = true, ice_elf_warchief = true, hobgoblin = true, blade_mantis = true, dwarf_forgelord = true }
-- which way it changes at this phase, of so many: its last is always the lights
function E.phaseWay(kind: string?, phase: number, of: number): string
	if of >= 3 and phase >= of then
		return "dark"
	end
	local own = if ARMS[kind or ""] then { "shed", "blade", "blaze", "horns" } elseif GROWS[kind or ""] then { "horns", "blaze", "shed" } else { "blaze", "shed", "horns" }
	return own[(math.max(2, phase) - 2) % #own + 1]
end

return E
