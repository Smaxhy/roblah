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
	guardian = { len = 3.20 },
	throne = { len = 6.80 },
	snow = { len = 6.60 },
	hoard = { len = 6.35 },
	book = { len = 6.50 },
	bow = { len = 6.20 },
	maze = { len = 6.45 },
	pane = { len = 6.35 },
	count = { len = 6.35 },
	ember = { len = 6.35 },
	runes = { len = 6.65 },
	shards = { len = 6.55 },
	fall = { len = 6.70 },
	balance = { len = 6.95 },
	ledger = { len = 6.95 },
	plumb = { len = 6.9 },
	halves = { len = 6.95 },
	vacant = { len = 6.95 },
	builder = { len = 6.95 },
	reading = { len = 6.95 },
	seat = { len = 6.95 },
	chrysalis = { len = 6.95 },
	crater = { len = 7.00 },
	hollow = { len = 5.70 },
	drover = { len = 6.20 },
	snowdrift = { len = 6.20 },
	ceiling = { len = 6.10 },
	feast = { len = 6.35 },
	wall = { len = 6.05 },
	statue = { len = 6.35 },
	dark = { len = 6.30 },
	swoop = { len = 5.90 },
	chains = { len = 6.15 },
	molten = { len = 6.15 },
	deep = { len = 6.30 },
	souls = { len = 6.25 },
	ranks = { len = 6.35 },
	hunter = { len = 6.20 },
	bloom = { len = 6.25 },
	burrow = { len = 6.05 },
	storm = { len = 6.10 },
	anvil = { len = 6.40 },
	thread = { len = 6.00 },
	mirror = { len = 6.25 },
	titan = { len = 6.35 },
	pour = { len = 6.05 },
	-- (the one that got away, client/GotAwayScenes: named by server/HunterLive/GotAway, picked for nobody else)
	ga_e = { len = 5.55 },
	ga_d = { len = 3.15 },
	ga_c = { len = 3.40 },
	ga_b = { len = 6.20 },
	ga_take = { len = 5.90 },
	ga_end = { len = 4.50 },
}
E.MOST = 7 -- (none is longer than this on screen. They are played at their own speed: hurried, they looked it)
E.SEEN = 1.5 -- (met before: its name and its voice; you keep the camera)
E.MID = 3.2 -- (a mid-boss's own, S.guardian)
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
	measure_weigher = "balance",
	measure_auditor = "ledger",
	measure_plumb = "plumb",
	measure_long = "halves",
	measure_crown = "vacant",
	measure_gatewright = "builder",
	measure_end = "reading",
	last_guest = "seat",
}
-- the ones whose changes are their own too, by their kind: { at the second stage, at the third } (client/BossPhases)
E.ownPhase = { measure_weigher = { "pan", "nought" }, measure_auditor = { "pens", "reads" }, measure_plumb = { "quarters", "swings" }, measure_long = { "trade", "shed" }, measure_crown = { "snuff", "dark" }, measure_gatewright = { "gates", "shed" }, measure_end = { "takes", "tips", "cant" }, last_guest = { "fans", "split" }, last_drover = { "team", "breaks" }, the_system = { "administrator", "failing" } }
-- a class trial's keeper, by its tier (`trial` on the scene; held for E.seconds of it)
E.trials = { "dark", "souls", "fall" }
-- the two island bosses, by their island (server/HunterLive/IslandOps holds them for ISLAND seconds)
E.islands = { saltwind = "chrysalis", jeju = "crater", steppe = "hollow", steppe_edge = "drover" }
E.ISLAND = 5.4
-- A WORLD BOSS COMES UP THROUGH THE STREET (server/HunterLive/WorldBoss lifts it, client/BossStagingsOwn
-- films it, both by this): how much of it is out, 0 to 1, at `k` of the way. The road heaves; its head and
-- shoulders burst through and stop there, looking round; then it climbs out.
E.STREET = { burst = 0.22, out = 0.33, climb = 0.52 }
E.FAR = 260 -- (from further off than this there is nothing to film: its name alone)
function E.rise(k: number): number
	k = math.clamp(k, 0, 1)
	local s = E.STREET
	if k < s.burst then
		local q = k / s.burst
		return 0.04 * q * q
	elseif k < s.out then
		local q = 1 - (k - s.burst) / (s.out - s.burst)
		return 0.04 + 0.36 * (1 - q * q * q)
	elseif k < s.climb then
		return 0.4 + 0.03 * (k - s.out) / (s.climb - s.out)
	end
	local q = (k - s.climb) / (1 - s.climb)
	return 0.43 + 0.57 * q * q * (3 - 2 * q)
end
-- a kind's ways in (which: by the boss's own name, so it is always the same one)
E.kinds = {
	measure_long = { "mirror" }, measure_crown = { "souls" }, measure_gatewright = { "titan" }, measure_end = { "souls" },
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
	-- (the Night Carnival's: a ticket that eats what was left lying, a ride under the boards, a band on the march, a horse off its stand)
	stubbit = { "feast" }, ratchet = { "burrow" }, drub = { "ranks" }, giltstride = { "statue" }, sundial = { "wall" }, pavilion = { "titan" },
}
-- a kind nobody listed: by its room
E.themes = { throne = "dark", snowfield = "snowdrift", ice = "snowdrift", nest = "thread", crypt = "statue", forge = "molten", drowned = "deep", hive = "bloom" }

function E.pick(id: string?, kind: string?, theme: string?, seed: number?, mid: boolean?): string
	-- (a room's own boss halfway in: three looks and its name, never a boss's own way in hurried through)
	if mid then
		return "guardian"
	end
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
E.PHASE, E.PHASE_SEEN = 3, 1.1
-- (whose change is longer, and is whole every time: client/Beneath/PhaseScenes)
E.phaseSecs = { the_system = 6.4 }
E.FALL, E.FALL_SEEN = 3.75, 0
local GROWS = { cave_bear = true, sabre_cat = true, wyvern = true, storm_wyvern = true, thunderbird = true, basilisk = true, ice_bear_alpha = true, kraken_spawn = true, elder_treant = true, treant = true, phase_spider = true, weaver_spider = true, ironback_centipede = true, bog_toad = true, dragonkin = true }
local ARMS = { warlord = true, demon_knight = true, hollow_king = true, demon_noble = true, grave_knight = true, orc_warchief = true, minotaur_champion = true, frost_giant_jarl = true, ice_elf_warchief = true, hobgoblin = true, blade_mantis = true, dwarf_forgelord = true }
-- which way it changes at this phase, of so many: its last is always the lights
function E.phaseWay(kind: string?, phase: number, of: number): string
	local mine = E.ownPhase[kind or ""]
	if mine and mine[phase - 1] then
		return mine[phase - 1]
	end
	if of >= 3 and phase >= of then
		return "dark"
	end
	local own = if ARMS[kind or ""] then { "shed", "blade", "blaze", "horns" } elseif GROWS[kind or ""] then { "horns", "blaze", "shed" } else { "blaze", "shed", "horns" }
	return own[(math.max(2, phase) - 2) % #own + 1]
end

return E
