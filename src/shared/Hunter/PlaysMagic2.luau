--[[
	PLAYS OF SHOT AND SPELL, the second part (BitLeveling, ORIGINAL). Joined by Hunter/PlaysMagic; what
	each does is in server/HunterLive/PlaysMagic2, how it looks in client/PlayFxMagic2.
]]
local PLAYS: { [string]: any } = {}

-- ══ your next skill is another ══
PLAYS.prelude = {
	name = "Before the next", like = "aura", dmg = 1.1, timing = "lasts", ask = "next",
	def = { duration = 6 },
	forms = {
		free = { like = "blink", ask = "next free", def = { range = 15, radius = 8 }, words = "Skip back; light bursts where you stood. Your next skill within six seconds costs no MP." },
		wide = { like = "dash", ask = "next wide", def = { range = 16, radius = 7.5 }, words = "Roll the way you were going. Your next skill within six seconds is half as wide again." },
		twice = { ask = "next twice", def = { radius = 10, duration = 8 }, words = "Your next skill goes off a second time by itself, at near half its strength." },
	},
}
-- ══ two of them, and what is between ══
PLAYS.poles = {
	name = "Between two", like = "implode", dmg = 1.15, timing = "again", ask = "between",
	def = {},
	forms = {
		fold = { like = "blink", timing = "press", ask = "between step", def = { range = 28, width = 5.5 }, words = "Step through them. Everything between where you were and where you are is pulled together." },
		iron = { ask = "between pull", def = { range = 42, width = 6, radius = 9, span = 34, duration = 4 }, words = "Set a pole, then press to set another. Everything between them slams together." },
		storm = { like = "field", ask = "between burn", def = { range = 42, width = 3.4, radius = 9, span = 34, duration = 4, stays = 4, tick = 0.5, slow = 0.6 }, words = "Set a pole, then press to set another. Lightning runs between them for four seconds." },
		silk = { like = "field", ask = "between friend", def = { range = 38, width = 4.5, radius = 9, span = 30, duration = 4, stays = 5, tick = 0.5, slow = 0.4 }, words = "Set two poles, a press each. In the web between them foes crawl and friends run." },
	},
}
-- ══ stars, a press each ══
PLAYS.figure = {
	name = "Draw a shape", like = "barrage", dmg = 1.15, timing = "again", ask = "shape",
	def = { count = 4 },
	forms = {
		lines = { ask = "shape", def = { range = 44, radius = 7, width = 3, duration = 4 }, words = "Set four stars, a press each. The lines between them burn, and then all that is inside." },
		fall = { like = "rain", ask = "shape far", def = { range = 58, radius = 11, width = 5, duration = 4 }, words = "Mark four corners, a press each. Arrows fall on everything inside them, wave after wave." },
	},
}
-- ══ this time one half, next time the other ══
PLAYS.halves = {
	name = "Two halves", like = "smite", dmg = 1.15, timing = "press", ask = "turns",
	def = { splash = 5 },
	forms = {
		sunmoon = { ask = "turns aim", def = { range = 44, radius = 6, width = 3.4 }, words = "One time the sun falls where you aim, the next a moon flies ahead. Hit one foe with both: it bursts." },
		tide = { like = "shockwave", ask = "turns near", def = { radius = 14, mercy = true, heals = true, healMul = 0.6 }, words = "One time a wave throws them back, the next it draws them in and mends you. Both, and they burst." },
		seed = { like = "volley", ask = "turns plant", def = { range = 34, count = 6, mercy = true, heals = true, healMul = 0.7 }, words = "One time you plant seeds in them, the next every seed blooms, wherever they are, and mends you." },
	},
}
-- ══ off the floor, and down on them from there ══
PLAYS.glide = {
	name = "In the air", like = "leap", dmg = 1.15, timing = "again", ask = "air",
	def = { duration = 3 },
	forms = {
		kite = { ask = "air aim", def = { range = 46, radius = 10, splash = 5, count = 3 }, words = "The wind lifts you and you hang there. Press three times: a blade of wind down where you aim." },
		wings = { ask = "air over", def = { radius = 9, tick = 0.3, mercy = true, heals = true, healMul = 0.8, hot = true }, words = "Glide on wings of light. Foes you fly over burn, friends mend. Press to dive." },
	},
}
-- ══ three over your head, used one a press ══
PLAYS.triad = {
	name = "Three over you", like = "motes", dmg = 1.15, timing = "again", ask = "order",
	def = { duration = 8 },
	forms = {
		songs = { ask = "order near", def = { radius = 12, mercy = true, heals = true, healMul = 1 }, words = "Three notes over your head, used in order: the first mends, the second guards, the third strikes." },
		elements = { like = "volley", ask = "order aim", def = { range = 46, splash = 5 }, words = "Fire, frost and lightning over your head. Each press throws the next. All three on one foe: a burst." },
	},
}

return {
	plays = PLAYS,
	short = {
		["prelude.free"] = "Skip back with a burst. Your next skill costs no MP.",
		["prelude.wide"] = "Roll. Your next skill is half as wide again.",
		["prelude.twice"] = "Your next skill goes off twice.",
		["poles.fold"] = "Step through them: all you passed is pulled together.",
		["poles.iron"] = "Two poles, a press each. All between them slams together.",
		["poles.storm"] = "Two poles, a press each. Lightning runs between them.",
		["poles.silk"] = "Two poles, a press each. Foes crawl between them, friends run.",
		["figure.lines"] = "Set four stars, a press each. The shape burns.",
		["figure.fall"] = "Mark four corners, a press each. Arrows fall on all inside.",
		["halves.sunmoon"] = "Now the sun, next time the moon. Both on one foe: burst.",
		["halves.tide"] = "Now it throws them back, next time it pulls and mends.",
		["halves.seed"] = "Now plant seeds in them, next time they all bloom.",
		["glide.kite"] = "Hang in the air. Press three times: wind where you aim.",
		["glide.wings"] = "Fly over foes to burn them, over friends to mend them.",
		["triad.songs"] = "Three notes, a press each: mend, guard, strike.",
		["triad.elements"] = "A press each: fire, frost, lightning. All on one: burst.",
	} :: { [string]: string },
	carry = { prelude = true } :: { [string]: boolean },
	moves = {
		spell_skip = "prelude free",
		evasive_roll = "prelude wide",
		battle_focus = "prelude twice",
		arcane_step = "poles fold",
		star_magic_star_lines = "figure lines",
		arrow_shower = "figure fall",
		smite = "halves sunmoon",
		purifying_wave = "halves tide",
		gale_step = "glide kite",
		soft_light = "triad songs",

		-- a Mage's
		storm_relay = "poles storm",
		winter_dial = "garden frost",
		crystal_magic_garden = "garden frost",
		sc_arcanist_seeker_lines = "locks darts",
		sc_arcanist_archsage_bolt = "longshot still",
		sc_emberwright_kiln_burst = "garden coals",
		mo_codex_sky_thread = "longshot lane",
		mo_furnace_molten_lines = "paint river",
		-- a Ranger's
		kite_wire = "poles silk",
		mana_hawk = "guided bird",
		explosive_arrow = "guided comet",
		sky_archery_dawn_arrow = "paint rain",
		sc_marksman_horizon_line = "longshot lane",
		sc_marksman_last_light_shot = "longshot far",
		sc_marksman_falling_stars = "locks stars",
		sc_pathfinder_storm_kite = "glide kite",
		sc_pathfinder_gale_trap = "poles iron",
		mo_host_hawk_host = "locks darts",
		mo_sky_great_wind_hawk = "guided bird",
		mo_sky_open_sky = "glide kite",
		-- a Healer's
		guiding_rush = "glide wings",
		sc_lifebinder_garden_wall = "paint wall",
		sc_lifebinder_thorn_lances = "garden vines",
		mo_dawn_lances_of_noon = "figure lines",
		mo_dawn_lances_of_day = "locks darts",
		-- the schools anyone may learn
		astral_barrage = "locks stars",
		radiant_judgement = "sun noon mends",
		verdant_touch = "halves seed",
		toxic_bloom = "halves seed",
		thousand_stings = "locks darts",
		sky_render = "longshot lane",
		hand_of_command_crush = "locks hands",
		stone_shaping_stone_spears = "paint burst",
		stone_shaping_earth_fort = "paint wall",
		pinning_shot = "tether pair",
		mon_querehsha_queen_of_insects = "guided swarm",
		mon_legia_primordial_ground = "garden light",
		mon_sillad_long_stillness = "garden frost",
		-- bows, guns, staffs, wands and what else sends a thing far or mends
		wa_arbalest_siege = "longshot still",
		wx_crossbow_bolt_pin = "poles iron",
		wx_longbow_high_arc = "longshot far",
		wx_runestones_stone_circle = "figure lines",
		wx_wand_wand_storm = "triad elements",
		wx_quill_signature = "paint burst",
		wt_harp_bright_bonk = "bounce home",
		wt_harp_clear_light = "locks stitch",
		wt_lotus_clear_light = "halves seed",
		wt_parasol_clear_light = "glide wings",
		wt_sundisc_clear_light = "guided pillar",
		wt_bell_clear_light = "bond give",
		wt_crescent_sanctum = "halves tide",
		wt_scepter_sanctum = "bond share",
		wt_sundisc_sanctum = "garden light",
	} :: { [string]: string },
}
