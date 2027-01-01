--[[
	WEAPON PASSIVES (BitLeveling). Every A-grade and S-grade weapon has one, and it changes how
	its Hunter plays: when to press, where to stand, what to do next. ORIGINAL to this game.

	It is beside the weapon's buff (Hunter/WeaponBuffs: a small effect many weapons share) and it
	wakes with everything the weapon asks being met (Hunter/Attributes). It has three ranks:
		I    the weapon's stats are met
		II   its first stat is 350 or more (Attributes.STEPS, the third)
		III  500 or more
	`v` holds its number at each rank; `text` has %s where that number goes.

	The server carries them out (server/HunterLive/Traits). Damage they add to a Hunter's own
	blows goes into the model's groups (Hunter/Scaling MOMENT and TARGET); what they strike with
	of their own is a share of one plain blow, under the same ceiling as any blow. No Roblox
	globals here.

		WeaponTraits.of(base)          the passive of a weapon (nil: none), { id, name, text, v, ... }
		WeaponTraits.words(t, rank)    its line at a rank
		WeaponTraits.rank(steps, met)  0 (asleep), 1, 2, 3
]]

local T = {}

T.LIST = {
	-- ── when to press ──
	{ id = "patience", name = "Held Breath", v = { 0.35, 0.45, 0.6 }, pct = true, text = "Strike nothing for a second and a half: your next blow is a sure crit and lands %s harder.", need = 1.5 },
	{ id = "answer", name = "The Answer", v = { 0.4, 0.5, 0.65 }, pct = true, text = "A parry or a perfect dodge: your next move costs no MP and is ready again %s sooner.", last = 6 },
	{ id = "carry", name = "Carried Word", v = { 0.25, 0.32, 0.4 }, pct = true, text = "After a move, your next three blows land %s harder.", last = 5, blows = 3 },
	{ id = "threefold", name = "Threefold", v = { 2.2, 2.8, 3.5 }, blows = true, text = "Three different moves on one foe within ten seconds call down a strike worth %s blows.", last = 10 },
	{ id = "secondbell", name = "Second Bell", v = { 3, 3.8, 4.8 }, blows = true, text = "Your ultimate rings again a moment later where it was aimed, worth %s blows to all there.", radius = 15 },
	{ id = "opengate", name = "Open Gate", v = { 0.3, 0.38, 0.5 }, pct = true, text = "Break a guard and your R is ready at once; the next move after it lands %s harder.", last = 8 },
	{ id = "ironroot", name = "Iron Root", v = { 0.5, 0.6, 0.7 }, pct = true, text = "While a heavy blow is being drawn back you take %s less, so you can swing through theirs." },

	-- ── where to stand ──
	{ id = "farsight", name = "Far Sight", v = { 0.07, 0.09, 0.11 }, pct = true, text = "From 25 studs away, each 10 more adds %s to what you do, up to three times.", from = 25, most = 3 },
	{ id = "armslength", name = "Arm's Length", v = { 0.3, 0.4, 0.5 }, pct = true, text = "A move that lands on a foe within 10 studs throws it back, and you take %s less for two seconds.", near = 10, last = 2, cd = 5 },
	{ id = "blindside", name = "Blind Side", v = { 0.25, 0.32, 0.4 }, pct = true, text = "The first blow within a second of a dash always counts as from behind, and lands %s harder.", last = 1.1 },
	{ id = "thorns", name = "Thorn Trail", v = { 0.25, 0.32, 0.4 }, pct = true, text = "Where you dash from, thorns stay for four seconds: they slow, and take %s of a blow twice a second.", last = 4, radius = 8 },
	{ id = "gather", name = "Reaching Hand", v = { 15, 18, 22 }, studs = true, text = "A heavy string ender pulls every foe within %s studs to your feet." , cd = 4 },
	{ id = "shepherd", name = "Shepherd", v = { 0.2, 0.26, 0.34 }, pct = true, text = "While someone under half Health is within 25 studs of you, you take %s less and heal them that much more.", radius = 25 },

	-- ── what you do to them ──
	{ id = "rime", name = "Frost Tithe", v = { 0.02, 0.026, 0.034 }, pct = true, text = "Blows on a slowed or frozen foe keep it slowed, and give back %s of your MP.", cd = 0.4 },
	{ id = "kindle", name = "Kindling", v = { 2, 3, 4 }, text = "A string ender on a burning foe sets off all of the burn at once and lights up to %s more foes." },
	{ id = "sunder", name = "Sunder", v = { 0.05, 0.065, 0.08 }, pct = true, text = "Each heavy blow leaves the foe %s more open to everyone, up to four times, for six seconds.", most = 4, last = 6 },
	{ id = "redthread", name = "Red Thread", v = { 0.22, 0.28, 0.35 }, pct = true, text = "Your move ties a thread to the first foe it lands on: %s of what you do to others reaches it too, for eight seconds.", last = 8 },
	{ id = "grudge", name = "Giant's Grudge", v = { 0.035, 0.045, 0.055 }, pct = true, text = "Each string ender on the same elite or boss adds %s, up to six times. Turn to another foe and it is gone.", most = 6 },
	{ id = "ricochet", name = "Ricochet", v = { 0.45, 0.6, 0.75 }, pct = true, text = "A crit springs on to another foe within 20 studs for %s of a blow.", range = 20, cd = 0.5 },
	{ id = "pyre", name = "Last Rites", v = { 0.7, 0.95, 1.25 }, pct = true, text = "A foe that falls bursts for %s of a blow on everything near it. One burst can set off the next, three deep.", radius = 10, deep = 3 },

	-- ── what it costs ──
	{ id = "bloodprice", name = "Blood Price", v = { 0.12, 0.16, 0.21 }, pct = true, text = "Moves cost half their MP and 4%% of your Health. Under half Health they land %s harder.", hp = 0.04 },
	{ id = "clearmind", name = "Clear Mind", v = { 4, 3, 2 }, text = "Every %s string enders that land, your next move costs no MP.", last = 12 },
	{ id = "manaedge", name = "Mana Edge", v = { 0.2, 0.26, 0.33 }, pct = true, text = "Above half your MP, each blow burns 2%% of it and lands %s harder.", burn = 0.02 },
	{ id = "drinker", name = "Deep Drinker", v = { 0.04, 0.05, 0.065 }, pct = true, text = "A string ender that lands brings back %s of your MP.", cd = 1 },

	-- ── what you carry on ──
	{ id = "harvest", name = "Harvest", v = { 2, 2.5, 3.2 }, text = "A foe you finish brings your Q and E back %s seconds sooner." },
	{ id = "rampage", name = "Blood Up", v = { 0.045, 0.055, 0.07 }, pct = true, text = "Each foe you finish makes you %s stronger and lighter on your feet for eight seconds, up to five times.", last = 8, most = 5 },
	{ id = "banner", name = "Raised Banner", v = { 0.035, 0.045, 0.06 }, pct = true, text = "String enders raise you and every Hunter near you by %s for eight seconds, up to four times.", last = 8, most = 4, radius = 30 },
	{ id = "moons", name = "Small Moons", v = { 0.6, 0.8, 1 }, pct = true, text = "Each move you cast leaves a light circling you, three at most. Your next string ender throws them all: %s of a blow each, and they find their own way.", most = 3, range = 34 },
	{ id = "afterimage", name = "Afterimage", v = { 1.2, 1.6, 2 }, blows = true, text = "A perfect dodge leaves your image where you stood; a moment later it strikes everything round it for %s blows.", radius = 11, wait = 0.55 },

	-- ── what keeps you up ──
	{ id = "turnshell", name = "Turning Shell", v = { 0.09, 0.12, 0.15 }, pct = true, text = "A perfect dodge or a parry gives you a barrier of %s of your Health. When it breaks, it bursts outward.", last = 6, radius = 11, share = 1.6 },
	{ id = "ledger", name = "Payback", v = { 0.6, 0.8, 1 }, pct = true, text = "What you are hurt is written down. Your next string ender pays back %s of it, up to three blows' worth.", most = 3, last = 12 },
	{ id = "lastlight", name = "Last Light", v = { 0.2, 0.28, 0.36 }, pct = true, text = "The blow that would end you leaves you standing at %s of your Health and throws everything back. Once in two minutes.", cd = 120, radius = 14 },
	{ id = "overflow", name = "Overflow", v = { 0.12, 0.16, 0.22 }, pct = true, text = "Healing past full becomes a barrier, up to %s of Health, on whoever it was for.", last = 10 },
	{ id = "mercy", name = "Stern Mercy", v = { 0.6, 0.8, 1.05 }, pct = true, text = "When you heal someone, the foe nearest them takes %s of a blow. Once a second.", range = 22, cd = 1 },
}
-- (the Gate arms bring their own, one each and from C-grade up: Hunter/WeaponsGate, server/HunterLive/GateGear)
local Gate = require(script.Parent:WaitForChild("WeaponsGate")) :: any
for _, t in Gate.TRAITS do
	t.gate = true
	table.insert(T.LIST, t)
end
-- (and what the Monarchs leave in theirs, one for each of the four: Hunter/Invasion/Regalia)
local Regalia = require(script.Parent:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any
for _, t in Regalia.gifts() do
	table.insert(T.LIST, t)
end
T.byId = {}
for _, t in T.LIST do
	T.byId[t.id] = t
end

-- which weapon has which: chosen for its element and its class, and never the same one twice in a
-- family (tests/weapon_growth_check)
T.WEAPON = {
	-- fighter
	world_splitter = "ironroot", eclipse_twin_axes = "ledger", tempest_falchion = "threefold", aegis = "turnshell",
	ruinmaker = "gather", cinder_drake_fang = "pyre", dragonkin_fang = "rampage", kiln = "kindle",
	ashen_oath_katana = "banner", sunder = "grudge", heavenrend = "sunder", jr_eventide_scythe = "blindside",
	starfall_edge = "harvest", abyssal_trident = "opengate", twin_comets = "carry", sealbreaker_maul = "patience",
	titan_cleaver = "drinker", cinderfang_falchion = "pyre", titan_fists = "ironroot", thunderhead = "threefold",
	gatebreaker_claymore = "ledger", jr_sevenbridge_greatsword = "rime", thousand_cut = "carry", jr_second_dawn_odachi = "banner",
	stormcutter = "gather", wraith_harvester = "grudge", wyvern_lance = "sunder", golem_heart_blade = "opengate",
	jr_tidewall_trident = "turnshell", stormfork = "harvest", sun_moon_blades = "patience", stormanvil = "rampage",
	-- mage
	jr_crownless_codex = "moons", last_page = "secondbell", abyss_lens = "redthread", long_nights_hourglass = "manaedge",
	crater_heart_orb = "bloodprice", eclipse_orb = "farsight", hollow_star_orb = "clearmind", quiet_sun_orb = "kindle",
	null_prism = "armslength", first_word_quill = "answer", hundred_rune_gauntlet = "pyre", dawnfire_runestones = "drinker",
	astral_spellblade = "threefold", deep_gate_staff = "moons", orbit_staff = "carry", sunbreak_staff = "bloodprice",
	deep_rune_tablet = "redthread", pulse_ledger = "secondbell", binary_star_orbs = "answer", vesper_wand = "manaedge",
	ninth_wind_fan = "farsight", codex_of_thunders = "threefold", rimeheart = "rime", aurora_lens = "armslength",
	toxin_glass_prism = "clearmind", stormwriter_quill = "pyre", gale_runestones = "carry", emberscript_spellblade = "kindle",
	sage_staff = "rime", tidecaller_staff = "drinker", furnace_tablet = "bloodprice", void_codex = "moons",
	starlight_wand = "secondbell", frost_lotus_fan = "clearmind", jr_vicemaster_warfan = "armslength",
	-- assassin
	starchain_blade = "answer", wyrmclaw = "rampage", fang_of_the_deep = "blindside", coil_fangs = "ricochet",
	glasswing_lancets = "thorns", rift_fangs = "rime", thunderhook_swords = "threefold", nightclaw_karambits = "afterimage",
	thunderclaw = "patience", thunderchain_kusarigama = "harvest", night_needle = "redthread", starneedle = "bloodprice",
	stormprong_sai = "carry", voidstar_shuriken = "pyre", eclipse_sickles = "blindside", flicker_tanto = "ricochet",
	shadowguard_tonfas = "afterimage", voidcoil = "redthread", second_shadow_daggers = "patience", shadowglass = "harvest",
	jade_serpent_hooks = "thorns", silent_moon_katars = "rampage", whisperwind_rapier = "carry", moonless_sai = "answer",
	venomstar_shuriken = "bloodprice", wasp_sting_tanto = "threefold", emberlash = "kindle",
	-- tanker
	titanmoon_bardiche = "shepherd", meteor_flail = "ledger", voidmoon_glaive = "turnshell", earthshaker = "ironroot",
	grandfathers_hand = "gather", iron_vow = "lastlight", dawnbreaker = "banner", stormwall_round = "sunder",
	sunwall_set = "answer", sunspike_armshield = "opengate", bastion = "rime", last_line_aegis = "grudge",
	mountain_root_club = "ledger", skyfallen_pick = "drinker", galewall_bardiche = "pyre", gale_buckler = "turnshell",
	thornstar = "ironroot", solar_glaive = "shepherd", glacier_halberd = "rime", golem_maul = "sunder",
	warden_mace = "lastlight", frostfjord_round = "gather", bulwark = "banner", tidewall_set = "opengate",
	harbor_wall_shield = "turnshell", jr_irontide_rampart = "ledger", obsidian_rampart = "ironroot",
	-- ranger
	eclipse_arbalest = "afterimage", silent_star_blowgun = "secondbell", starbind_bolas = "redthread", solar_arc_boomerang = "farsight",
	skypiercer = "armslength", jr_comet_chakrams = "ricochet", frostline_compound = "rime", starbolt_crossbow = "thorns",
	meteor_crossbows = "kindle", galeforce_kunai = "grudge", aurora_longbow = "patience", long_horizon_bow = "harvest",
	queens_lattice_bow = "moons", redline_bow = "pyre", dawnwing_recurve = "secondbell", gravity_sling = "afterimage",
	magma_hatchets = "kindle", thunder_arbalest = "ricochet", chainspark_bolas = "moons", wyvern_longbow = "thorns",
	sunwheel_chakrams = "farsight", vipercam_compound = "redthread", windrunner_javelins = "armslength", jr_glasswood_longbow = "grudge",
	sunfire_longbow = "kindle", comet_sling = "pyre", thunderbit_axes = "patience",
	-- healer
	starlight_beads = "overflow", dawnsong_bell = "mercy", last_ferry_bell = "shepherd", long_night_lantern = "lastlight",
	last_light = "secondbell", rainmaker_wand = "moons", storm_roc_fan = "threefold", dawn_chord_harp = "banner",
	thousand_petal_staff = "answer", eclipse_mirror = "clearmind", seraph_book = "armslength", moonshade_parasol = "rime",
	dawn_scepter = "drinker", dawnbloom = "carry", jr_daybreak_scepter = "overflow", zenith_sun_disc = "mercy",
	thousand_mornings = "shepherd", deep_spring_vessel = "moons", tide_pearl_beads = "clearmind", clear_morning_bell = "lastlight",
	morning_bell = "secondbell", halo_crescent = "banner", morning_dew_wand = "answer", sunbird_feather_fan = "armslength",
	snow_lotus_staff = "rime", blossom_parasol = "drinker", sanctum_rod = "overflow", stillwater_scepter = "clearmind",
	jr_lamplight_vessel = "mercy",
	-- won on Kettlehorn (Hunter/WeaponsMore)
	long_beat = "threefold", pane_captains_glaive = "lastlight", lowharbor_hooks = "redthread", eel_spine_bow = "ricochet",
	last_breath = "patience", last_lamp = "lastlight",
	-- and from the Measure (Hunter/Measure/Arms)
	mz_longbeam = "opengate", mz_even_ground = "answer", mz_two_grains = "redthread", mz_plumbline = "farsight",
	mz_awake_orb = "afterimage", mz_true_bell = "banner", ml_last_word = "carry", ml_closed_book = "lastlight",
	ml_two_nibs = "carry", ml_strike_out = "armslength", ml_open_page = "clearmind", ml_reading_lamp = "clearmind",
	mk_dead_weight = "ironroot", mk_white_ground = "armslength", mk_two_cuts = "blindside", mk_straight_down = "secondbell",
	mk_crown_shard = "moons", mk_cut_loose = "overflow",
	-- and THE SYSTEM's
	bn_last_rule = "grudge", bn_shut_door = "ironroot", bn_no_face = "afterimage", bn_broken_orbit = "ricochet",
	bn_bare_core = "secondbell", bn_undo = "mercy",
}

for id, trait in Gate.TRAIT_OF do
	T.WEAPON[id] = trait
end
-- (a fallen Monarch's: Hunter/Invasion/Regalia)
for id, passive in Regalia.PASSIVE do
	T.WEAPON[id] = passive
end

function T.of(base: any): any?
	local id = type(base) == "string" and T.WEAPON[base] or nil
	return id and T.byId[id] or nil
end
function T.rank(steps: number?, met: boolean?): number
	if not met then
		return 0
	end
	local n = steps or 0
	return if n >= 4 then 3 elseif n >= 3 then 2 else 1
end
T.ROMAN = { "I", "II", "III" }
local function number(t: any, x: number): string
	if t.pct then
		local n = x * 100
		return (if math.abs(n - math.floor(n + 0.5)) < 0.05 then string.format("%d", math.floor(n + 0.5)) else string.format("%.1f", n)) .. "%"
	elseif math.abs(x - math.floor(x + 0.5)) < 0.01 then
		return tostring(math.floor(x + 0.5))
	end
	return string.format("%.1f", x)
end
function T.words(t: any, rank: number?): string
	local out = string.format(t.text, number(t, t.v[math.clamp(rank or 1, 1, 3)]))
	return out
end
-- what the card shows: { id, name, text, rank } (rank 0: asleep, its first rank's words)
function T.view(base: any, rank: number?): any?
	local t = T.of(base)
	if not t then
		return nil
	end
	return { id = t.id, name = t.name, rank = rank or 1, text = T.words(t, math.max(1, rank or 1)), more = if (rank or 1) < 3 then T.words(t, math.max(1, rank or 1) + 1) else nil }
end

return T
