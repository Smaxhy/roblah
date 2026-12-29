--[[
	WHICH BOSS HAS WHICH RULE (BitLeveling, server; ORIGINAL GAME CONTENT). Read by server/HunterLive/
	BossRules, which says who gets them: every boss at S and above, and at A the ones with `a = true`.

	ROWS[id] (without the rank letter at its end: tb_tomb for tb_tomb_s) = {
	  own  = { rule, say, ... }   ONE THING OF ITS OWN, in one stage of the fight:
	         rule    one of BossRules.KINDS (most of them are the class trials' guards)
	         say     the line when it starts: what to do, in a few words
	         phase   the stage it is for (its second, if nothing is said)
	         break only: kind, n, name    what has to be broken, how many, what they are called
	  move = id    its own attack (BossMoves.MOVES)
	  last = id    the last tenth (BossMoves.LAST)
	  a    = true  it has its own thing at A as well
	}
	A boss with no row here takes its family's (FAMILY), by how it thinks (BossMind.styleOf).
]]
local Book = {}

Book.ROWS = {
	-- the places' own
	tb_choir = { own = { rule = "still", say = "It hates a rest. Stand still for a second, then strike." }, move = "four_beats", last = "last_curtain" },
	tb_kingsroad = { own = { rule = "answer", say = "It lets nobody strike first. Slip its blow, then strike." }, move = "kings_lanes", last = "last_grave" },
	tb_firstgate = { own = { rule = "back", say = "The front of it is all stone. Strike it from behind." }, move = "first_steps", last = "last_roof" },
	tb_dyingstar = { own = { rule = "lit", say = "One warm ring is left. Fight from inside it." }, move = "collapse", last = "last_sun" },
	tb_glasssea = { own = { rule = "break", say = "Its two lanterns shield it. Put them out!", kind = "lamp_angler", n = 2, name = "lanterns" }, move = "tides", last = "last_flood" },
	tb_worldspine = { own = { rule = "after", say = "It lifts its head after each blow. Strike then." }, move = "ribs", last = "last_grave" },
	tb_glasswood = { own = { rule = "dash", say = "Too quick for a plain blow. Strike it out of a dash." }, move = "three_rushes", last = "last_storm" },
	tb_eclipse = { own = { rule = "lit", say = "A ring of daylight is left. Fight from inside it." }, move = "clock_hands", last = "last_wheel" },
	tb_upturned = { own = { rule = "turns", say = "It is only solid when it glows. Strike then." }, move = "quarters", last = "last_curtain" },
	tb_lichtower = { own = { rule = "break", say = "Two wards keep it alive. Break them!", kind = "eye_totem", n = 2, name = "wards" }, move = "wrong_square", last = "last_grave" },
	tb_carnival = { own = { rule = "after", say = "It hangs open after each blow. Strike then." }, move = "four_beats", last = "last_curtain", a = true },
	last_guest = { own = { rule = "still", say = "It likes a quiet house. Stand still, then strike." }, move = "wrong_square", last = "last_curtain" }, -- (in its own house it has a fight of its own: CarnivalGuest)
	tb_library = { own = { rule = "string", say = "Read to the end: only the last blow of a string counts." }, move = "pages", last = "last_curtain", a = true },
	tb_stormpeak = { own = { rule = "after", say = "It comes low when it strikes. Hit it right after." }, move = "walking_bolts", last = "last_storm", a = true },
	tb_drowned = { own = { rule = "break", say = "Two arms guard it. Cut them down!", kind = "gulper", n = 2, name = "arms" }, move = "four_arms", last = "last_flood", a = true },
	tb_tomb = { own = { rule = "back", say = "The wrappings are loose behind. Strike from there." }, move = "sand_coil", last = "last_grave", a = true },
	tb_celestial = { own = { rule = "seal", say = "Lead it into the lit ring. It can only be hurt there." }, move = "eight_beams", last = "last_wheel" },
	tb_rift = { own = { rule = "answer", say = "It is only here when it strikes. Slip its blow, then hit." }, move = "folded", last = "last_glass" },
	tb_caldera = { own = { rule = "after", say = "Its crust cracks after each blow. Strike then." }, move = "lava_waves", last = "last_sun", a = true },
	tb_giant = { own = { rule = "heavy", say = "His hide is thick. Only heavy blows get through." }, move = "clear_table", last = "last_roof", a = true },
	tb_hive = { own = { rule = "break", say = "Her two nurses shield her. Bring them down!", kind = "wasp_matriarch", n = 2, name = "nurses" }, move = "sting_rows", last = "last_swarm" },
	tb_skyisle = { own = { rule = "after", say = "It is only low after it strikes. Hit it then." }, move = "gale", last = "last_storm", a = true },
	tb_bastion = { own = { rule = "break", say = "Two chain posts guard it. Break them!", kind = "crusher_totem", n = 2, name = "chain posts" }, move = "chains", last = "last_swarm", a = true },
	tb_cathedral = { own = { rule = "string", say = "It rings only at the end of a string. Finish yours." }, move = "prism_walls", last = "last_glass", a = true },
	tb_observatory = { own = { rule = "turns", say = "Its rings line up when it glows. Strike then." }, move = "orbits", last = "last_wheel", a = true },
	tb_leviathan = { own = { rule = "seal", say = "Lead it into the lit ring. It can only be hurt there." }, move = "coil", last = "last_flood" },
	tb_starfall = { own = { rule = "heavy", say = "Its shell is thick. Only heavy blows crack it." }, move = "orbits", last = "last_sun" },
	tb_hourglass = { own = { rule = "turns", say = "When it glows, its sand has run out. Strike then." }, move = "turned_glass", last = "last_roof", a = true },
	tb_colosseum = { own = { rule = "answer", say = "The crowd wants a duel. Slip its blow, then strike." }, move = "three_rushes", last = "last_stampede", a = true },
	tb_obsidian = { own = { rule = "dash", say = "It guards every slow blow. Strike it out of a dash." }, move = "three_rushes", last = "last_stampede", a = true },
	-- the old bosses, by name
	hollow_king = { own = { rule = "break", say = "Three of the court shield him. Bring them down!", kind = "barrow_wight", n = 3, name = "court" }, move = "court", last = "last_grave" },
	dragonkin_tyrant = { own = { rule = "answer", say = "Its scales open when it strikes. Slip it, then hit." }, move = "black_fire", last = "last_sun" },
	demon_noble = { own = { rule = "still", say = "It strikes at whatever moves. Stand still, then strike." }, move = "folded", last = "last_curtain" },
	frost_jarl = { own = { rule = "heavy", say = "Ice all over him. Only heavy blows break it." }, move = "split_ground", last = "last_roof" },
	lich_archivist = { own = { rule = "break", say = "Two wards keep it alive. Break them!", kind = "eye_totem", n = 2, name = "wards" }, move = "wrong_square", last = "last_grave" },
	labyrinth_lord = { own = { rule = "back", say = "Horns in front. Strike it from behind." }, move = "three_rushes", last = "last_stampede" },
	last_furnace = { own = { rule = "after", say = "Its doors open after each blow. Strike then." }, move = "lava_waves", last = "last_sun" },
	hc_hrimgar = { own = { rule = "heavy", say = "The door on his arm stops light blows. Hit hard." }, move = "split_ground", last = "last_roof" },
	hc_warden = { own = { rule = "lit", say = "It hides in the dark. Fight from inside the lit ring." }, move = "clock_hands", last = "last_wheel" },
	trial_boss_1 = { own = { rule = "heavy", say = "Its stone is thick. Only heavy blows get through." }, move = "eight_beams", last = "last_roof" },
	trial_boss_2 = { own = { rule = "string", say = "It copies half a string. Finish yours." }, move = "prism_walls", last = "last_glass" },
	trial_boss_3 = { own = { rule = "answer", say = "It wants you to strike first. Slip its blow, then hit." }, move = "court", last = "last_grave" },
	-- the world's story
	ws_breaker = { own = { rule = "after", say = "It has to breathe after each blow. Strike then." }, move = "coil", last = "last_flood" },
	ws_break = { own = { rule = "back", say = "All its teeth are in front. Strike from behind." }, move = "coil", last = "last_stampede" },
	ws_echo = { own = { rule = "still", say = "It hears you move. Stand still for a second, then strike." }, move = "echoes", last = "last_curtain" },
	ws_far_ash = { own = { rule = "after", say = "Its crust cracks after each blow. Strike then." }, move = "lava_waves", last = "last_sun", a = true },
	ws_far_flood = { own = { rule = "seal", say = "Lead it into the lit ring. It can only be hurt there." }, move = "coil", last = "last_flood", a = true },
	ws_far_frost = { own = { rule = "dash", say = "The wind turns slow blows. Strike it out of a dash." }, move = "three_rushes", last = "last_storm", a = true },
	ws_far_sand = { own = { rule = "back", say = "Shell in front. Strike it from behind." }, move = "sand_coil", last = "last_stampede", a = true },
	ws_far_silent = { own = { rule = "still", say = "It hears every step. Stand still for a second, then strike." }, move = "echoes", last = "last_grave", a = true },
	ws_herald = { own = { rule = "break", say = "Its two banners shield it. Tear them down!", kind = "drum_totem", n = 2, name = "banners" }, move = "kings_lanes", last = "last_curtain", a = true },
	ws_isle_knight = { own = { rule = "answer", say = "It lets nobody strike first. Slip its blow, then strike." }, move = "sting_rows", last = "last_swarm" },
	ws_isle_queen = { own = { rule = "break", say = "Her two guards shield her. Bring them down!", kind = "wasp_matriarch", n = 2, name = "guards" }, move = "sting_rows", last = "last_swarm" },
	ws_stone = { own = { rule = "heavy", say = "His skin is iron. Only heavy blows get through." }, move = "split_ground", last = "last_roof", a = true },
	ws_thorn = { own = { rule = "break", say = "Two roots feed her. Cut them!", kind = "treant", n = 2, name = "roots" }, move = "thorn_rings", last = "last_swarm", a = true },
	ws_tide = { own = { rule = "turns", say = "The water thins when she glows. Strike then." }, move = "tides", last = "last_flood", a = true },
	-- at A alone (their own thing; the last tenth from Hard up)
	golem_lord = { own = { rule = "heavy", say = "Solid rock. Only heavy blows get through." }, move = "split_ground", last = "last_roof", a = true },
	hc_sivhra = { own = { rule = "turns", say = "The water thins when she glows. Strike then." }, move = "tides", last = "last_flood", a = true },
	hc_vathrek = { move = "black_fire", last = "last_sun" },
	stormwing_lord = { own = { rule = "after", say = "It comes low when it strikes. Hit it right after." }, move = "walking_bolts", last = "last_storm", a = true },
	wyvern_queen = { move = "gale", last = "last_storm" },
	hive_matron = { move = "sting_rows", last = "last_swarm" },
	dark_matriarch = { move = "echoes", last = "last_curtain" },
	ice_elf_warchief = { move = "split_ground", last = "last_storm" },
	tb_citadel = { own = { rule = "answer", say = "She waits for you to strike. Slip her blow, then hit." }, move = "split_ground", last = "last_storm", a = true },
	tb_clockwork = { own = { rule = "turns", say = "It vents when it glows. Strike then." }, move = "clock_hands", last = "last_wheel", a = true },
	tb_mirror = { own = { rule = "string", say = "She copies half a string. Finish yours." }, move = "prism_walls", last = "last_glass", a = true },
	tb_opera = { move = "quarters", last = "last_curtain" },
	tb_warcamp = { move = "three_rushes", last = "last_stampede" },
	tb_lair = { move = "black_fire", last = "last_sun" },
	tb_lavatube = { move = "lava_waves", last = "last_sun" },
	tb_crevasse = { move = "split_ground", last = "last_storm" },
	tb_saltflat = { move = "sand_coil", last = "last_stampede" },
	tb_roost = { move = "gale", last = "last_storm" },
	tb_ridge = { move = "walking_bolts", last = "last_storm" },
	tb_roots = { move = "thorn_rings", last = "last_swarm" },
	tb_throne = { move = "court", last = "last_curtain" },
	-- the Crown Gate's four (they have guards of their own: BL/CrownGates), by the Gate's title
	["The Regent"] = { move = "court", last = "last_glass" },
	["The Front"] = { move = "walking_bolts", last = "last_storm" },
	["The Terminus"] = { move = "three_rushes", last = "last_stampede" },
	["The Host of the House"] = { move = "quarters", last = "last_curtain" },
}

-- how it thinks -> what it has when it isn't named above
Book.FAMILY = {
	beast = { own = { rule = "dash", say = "Too quick for a plain blow. Strike it out of a dash." }, move = "three_rushes", last = "last_stampede" },
	brute = { own = { rule = "heavy", say = "Its hide is thick. Only heavy blows get through." }, move = "split_ground", last = "last_roof" },
	swarm = { own = { rule = "back", say = "All its stings are in front. Strike from behind." }, move = "sting_rows", last = "last_swarm" },
	flier = { own = { rule = "after", say = "It comes low when it strikes. Hit it right after." }, move = "gale", last = "last_storm" },
	caster = { own = { rule = "turns", say = "It is only solid when it glows. Strike then." }, move = "eight_beams", last = "last_sun" },
	tactician = { own = { rule = "answer", say = "It waits for you to strike. Slip its blow, then hit." }, move = "kings_lanes", last = "last_curtain" },
}

-- the row of a boss: by its id, by its name (a trial's keeper has no id of its own), or by its family
function Book.of(id: string?, name: string?, style: string?): (any, string)
	local base = string.gsub(tostring(id or ""), "_[edcbas]$", "")
	local row = Book.ROWS[tostring(name or "")] or Book.ROWS[base]
	if row then
		return row, base
	end
	return Book.FAMILY[style or "brute"] or Book.FAMILY.brute, base
end

return Book
