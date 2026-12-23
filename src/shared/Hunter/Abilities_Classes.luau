--[[
	MORE MOVES FOR EVERY CLASS (BitLeveling, ORIGINAL game content). Merged into Hunter/Abilities
	(see where it merges this file): { sets = { { base = {...}, rows = { ... } } } }, rows in
	Abilities' own form ({ id, name, slot, tier, shape, desc, extras }), through the same formula
	as every other move. A base of { school = id } or { art = id } is filled in there (the
	school's element and spells, the art's classes).

	  - each class's own moves: four for every slot (Q E R T G), spread over the tiers, opened by
	    rank and class, the higher ones by a class skill of Games/BitLeveling/Skills.luau
	  - the thinner magic schools and physical arts filled out, so every slot has a choice
	  - a few moves a combo is built from: a LAUNCHER (launch = true) throws monsters into the
	    air, and an AERIAL finisher (aerial = true) hits an airborne one far harder
	    (server/HunterLive resolves both)

	Never the System's skills, never the Shadow Monarch's, never the dead raised.
]]

local function class(id: string): any
	return { class = id, group = id }
end

return {
	sets = {
		-- ── FIGHTER: burst. Heavy cuts, charges, and the last blow of a chain ──
		{
			base = class("fighter"),
			rows = {
				{ "overhead_cut", "Overhead Cut", "Q", 3, "slash", "Both hands, straight down; it staggers.", { element = "physical", stun = 0.3, power = 1.1, aerial = true } },
				{ "sundering_blow", "Sundering Blow", "Q", 5, "strike", "Two blows that crack armour wide open.", { element = "earth", unlock = "sk_sundering_blow", hits = 2, expose = true } },
				{ "charging_cut", "Charging Cut", "E", 2, "dash", "Run in low and cut on the way past.", { element = "physical", power = 1.1 } },
				{ "berserk_rush", "Berserk Rush", "E", 5, "dash", "Charge through the crowd and keep going.", { element = "fire", unlock = "sk_berserk", knock = 40, size = 1.2 } },
				{ "rending_arc", "Rending Arc", "R", 3, "cone", "A wide arc that tears through the front rank.", { element = "physical", power = 1.1 } },
				{ "crater_slam", "Crater Slam", "R", 4, "shockwave", "Leap and land weapon first; the street caves in.", { element = "earth", stun = 0.5, knock = false } },
				{ "battle_stance", "Battle Stance", "T", 1, "aura", "Set your feet; your blows land harder.", { element = "physical", duration = 6 } },
				{ "last_to_fall", "Last to Fall", "T", 6, "ward", "Nothing gets through; you stand, and breathe.", { element = "earth", unlock = "sk_unbowed", duration = 6, heals = true, healMul = 0.4 } },
				{ "crushing_descent", "Crushing Descent", "G", 3, "leap", "Jump high and come down on the crowd.", { element = "earth", radius = 14, stun = 0.8, aerial = true } },
				{ "warpath", "Warpath", "G", 4, "dash", "A charge the length of the street.", { element = "fire", range = 40, width = 7, knock = 60, power = 1.1 } },
			},
		},
		-- ── MAGE: area. Bolts, bursts, storms and runes ──
		{
			base = class("mage"),
			rows = {
				{ "woven_bolts", "Woven Bolts", "Q", 3, "volley", "Three bolts woven from one spell.", { element = "mana", unlock = "sk_spellweaving" } },
				{ "arcanum_ray", "Arcanum Ray", "Q", 6, "lance", "Every school you know, in one thin ray.", { element = "mana", unlock = "sk_arcanum", size = 1.3 } },
				{ "ley_step", "Ley Step", "E", 1, "blink", "Slip along a line of mana to a nearby spot.", { element = "mana", range = 22 } },
				{ "spellstride", "Spellstride", "E", 4, "dash", "Ride your own spell across the street.", { element = "lightning", unlock = "sk_deep_reserves", stun = 0.3 } },
				{ "comet_step", "Comet Step", "E", 5, "leap", "Leap like a falling star and land burning.", { element = "fire", burn = 0.3 } },
				{ "glacial_burst", "Glacial Burst", "R", 3, "nova", "Ice bursts out of you and holds them still.", { element = "frost", unlock = "sk_frost_nova", stun = 0.7 } },
				{ "arcane_torrent", "Arcane Torrent", "R", 5, "wave", "A flood of raw mana down the street.", { element = "mana", size = 1.3, width = 6 } },
				{ "mirror_ward", "Mirror Ward", "T", 3, "ward", "Panes of mana fold around you.", { element = "mana", duration = 6 } },
				{ "mana_font", "Mana Font", "T", 4, "aura", "Mana wells up; every spell hits harder.", { element = "mana", allies = true, radius = 22 } },
				{ "arcanum_shell", "Arcanum Shell", "T", 6, "dome", "Every ward you know, raised at once.", { element = "mana", unlock = "sk_arcanum", radius = 22 } },
				{ "rune_storm", "Rune Storm", "G", 3, "storm", "Runes circle overhead and strike what's under them.", { element = "lightning", stun = 0.2 } },
			},
		},
		-- ── ASSASSIN: crits and backstabs. In, out, and behind them ──
		{
			base = class("assassin"),
			rows = {
				{ "quickdraw_cut", "Quickdraw Cut", "Q", 2, "strike", "Two cuts before it sees you move.", { element = "physical", hits = 2, power = 1.1 } },
				{ "twin_fang_strike", "Twin Fang Strike", "Q", 3, "strike", "Both blades at once, in the same spot.", { element = "venom", unlock = "sk_twin_fangs", hits = 2, burn = 0.2 } },
				{ "shade_slip", "Shade Slip", "E", 3, "blink", "Step back into shadow; it stumbles after you.", { element = "void", unlock = "sk_stealth", back = true, radius = 9, slow = 0.5, slowFor = 2 } },
				{ "backstab_lunge", "Backstab Lunge", "E", 5, "dash", "Appear behind it, blade first.", { element = "void", unlock = "sk_shadow_step", center = "target", range = 38, width = 3, power = 1.2, aerial = true } },
				{ "hidden_blades", "Hidden Blades", "R", 1, "volley", "Three knives from nowhere.", { element = "physical", arc = 0.65 } },
				{ "shadow_cloak", "Shadow Cloak", "T", 1, "ward", "Wrap yourself in shadow; blows slide off.", { element = "void", duration = 5 } },
				{ "unseen_pace", "Unseen Pace", "T", 2, "haste", "Quiet, quick steps nobody follows.", { element = "wind", unlock = "sk_stealth" } },
				{ "smoke_veil", "Smoke Veil", "T", 4, "field", "A thick cloud where monsters lose their way.", { element = "physical", center = "self", radius = 14, slow = 0.4, slowFor = 1, hit = false, guards = true } },
				{ "knife_storm", "Knife Storm", "G", 3, "volley", "Six knives at once, then six more.", { element = "physical", count = 6, arc = 0.55 } },
				{ "crescent_waltz", "Crescent Waltz", "G", 4, "chain", "Dance from foe to foe, cutting each.", { element = "void", chains = 4, jump = 18 } },
			},
		},
		-- ── TANKER: guard and taunt. Hold them, and hold the line ──
		{
			base = class("tanker"),
			rows = {
				{ "taunting_strike", "Taunting Strike", "Q", 2, "slash", "A blow that makes it look only at you.", { element = "physical", unlock = "sk_taunt", taunt = 4, knock = 20 } },
				{ "fortress_blow", "Fortress Blow", "Q", 5, "strike", "One heavy blow that knocks it reeling.", { element = "earth", unlock = "sk_unbreakable", hits = 1, stun = 0.6, power = 1.1 } },
				{ "brace_step", "Brace Step", "E", 1, "dash", "Step in behind your guard.", { element = "physical", range = 20, guards = true, duration = 2 } },
				{ "iron_stride", "Iron Stride", "E", 4, "dash", "Walk straight through them; they bounce off.", { element = "earth", unlock = "sk_iron_skin", knock = 55 } },
				{ "rampart_leap", "Rampart Leap", "E", 5, "leap", "Land where you're needed, and the ground holds.", { element = "earth", unlock = "sk_rooted_stance", stun = 0.6 } },
				{ "shield_quake", "Shield Quake", "R", 3, "shockwave", "Slam the shield down; everything near is thrown.", { element = "earth", unlock = "sk_shield_bash", stun = 0.3 } },
				{ "unbreakable_roar", "Unbreakable Roar", "R", 5, "taunt", "A roar that pulls every monster near onto you.", { element = "physical", unlock = "sk_unbreakable", power = 1.1 } },
				{ "brace", "Brace", "T", 1, "ward", "Shoulder down; take it.", { element = "physical", duration = 5 } },
				{ "deep_roots", "Deep Roots", "T", 5, "ward", "Mana runs into the ground and holds you there.", { element = "earth", unlock = "sk_rooted_stance", duration = 7 } },
				{ "living_wall", "Living Wall", "G", 3, "taunt", "Become the wall: every monster near comes at you.", { element = "earth", radius = 40, stun = 0.4 } },
				{ "iron_front", "Iron Front", "G", 4, "dome", "A wall of mana that a whole crew fits behind.", { element = "physical", radius = 24 } },
			},
		},
		-- ── RANGER: kite. Shoot from far, step back, shoot again ──
		{
			base = class("ranger"),
			rows = {
				{ "steady_shot", "Steady Shot", "Q", 3, "projectile", "Breathe out, then loose.", { element = "physical", unlock = "sk_aimed_shot", speed = 200, power = 1.15 } },
				{ "gale_piercer", "Gale Piercer", "Q", 5, "lance", "An arrow riding a gust through the whole line.", { element = "wind", unlock = "sk_piercing_arrow", size = 1.4 } },
				{ "tumble_shot", "Tumble Shot", "E", 1, "dash", "Roll back and loose as you rise.", { element = "physical", back = true, range = 16, power = 0.9 } },
				{ "trackers_leap", "Tracker's Leap", "E", 2, "leap", "Bound to higher ground and shoot down.", { element = "wind", unlock = "sk_trackers_eye" } },
				{ "hawk_dive", "Hawk Dive", "E", 5, "leap", "Drop from above like a hawk on its prey.", { element = "wind", unlock = "sk_arrow_rain", aerial = true } },
				{ "volley_fire", "Volley Fire", "R", 4, "volley", "Five arrows loosed as fast as you can draw.", { element = "physical", unlock = "sk_piercing_arrow", count = 5, arc = 0.6 } },
				{ "light_feet", "Light Feet", "T", 1, "haste", "Stay out of reach and keep shooting.", { element = "wind" } },
				{ "trail_sense", "Trail Sense", "T", 5, "aura", "You see every weak spot before it moves.", { element = "wind", unlock = "sk_trackers_eye" } },
				{ "hail_of_arrows", "Hail of Arrows", "G", 3, "rain", "Arrows fall on one spot until it's empty.", { element = "physical" } },
				{ "barrage", "Barrage", "G", 4, "volley", "Six arrows, one after another, no pause.", { element = "physical", count = 6, arc = 0.5 } },
			},
		},
		-- ── HEALER: support. Mend, shield, steady, and burn what's left ──
		{
			base = class("healer"),
			rows = {
				{ "gentle_touch", "Gentle Touch", "Q", 2, "motes", "A light hand that closes wounds.", { element = "life", unlock = "sk_renewing_touch", radius = 18 } },
				{ "radiant_spark", "Radiant Spark", "Q", 4, "smite", "A spark of light falls on the nearest foe.", { element = "holy" } },
				{ "light_step", "Light Step", "E", 1, "blink", "Step through light to someone who needs you.", { element = "holy", range = 22 } },
				{ "guiding_rush", "Guiding Rush", "E", 3, "dash", "Run to them in a streak of light.", { element = "holy", knock = 30 } },
				{ "halo_leap", "Halo Leap", "E", 5, "leap", "Leap in; a ring of light lands with you.", { element = "holy", stun = 0.4 } },
				{ "pulse_of_light", "Pulse of Light", "R", 3, "nova", "A pulse that mends people and burns monsters.", { element = "holy", heals = true, healMul = 0.5 } },
				{ "sun_shower", "Sun Shower", "R", 5, "renew", "Warm light falls and keeps healing.", { element = "holy", unlock = "sk_sanctuary", radius = 26 } },
				{ "soft_light", "Soft Light", "T", 1, "renew", "A small light that keeps mending.", { element = "life", radius = 16 } },
				{ "mana_gift", "Mana Gift", "T", 4, "cleanse", "Share your mana; everyone near steadies.", { element = "mana", unlock = "sk_mana_transfer" } },
				{ "dawn_chorus", "Dawn Chorus", "G", 3, "motes", "Light sings out and everyone near gets back up.", { element = "holy", radius = 30 } },
			},
		},

		-- ── THE MAGIC SCHOOLS, filled out (every slot has a choice) ──
		{ base = { school = "fire" }, rows = {
			{ "flare_leap", "Flare Leap", "E", 3, "leap", "Burst into the air and land in flame.", { burn = 0.2 } },
			{ "heat_shimmer", "Heat Shimmer", "T", 2, "ward", "The air shimmers; blows land off target.", {} },
		} },
		{ base = { school = "frost" }, rows = {
			{ "hail_squall", "Hail Squall", "R", 3, "rain", "Hard hail falls on one spot.", { slow = 0.6, slowFor = 1 } },
			{ "rime_dome", "Rime Dome", "T", 5, "dome", "A dome of hard frost over everyone near.", {} },
		} },
		{ base = { school = "lightning" }, rows = {
			{ "storm_lash", "Storm Lash", "R", 3, "chain", "A whip of lightning that jumps three times.", { chains = 3 } },
			{ "arc_flash", "Arc Flash", "E", 4, "blink", "Vanish in a flash; it crackles where you land.", { radius = 8, stun = 0.3 } },
		} },
		{ base = { school = "wind" }, rows = {
			{ "updraft", "Updraft", "E", 3, "leap", "Ride a rising gust; it lifts them too.", { launch = true } },
			{ "downdraft", "Downdraft", "R", 3, "implode", "Air slams down and drags them in.", {} },
		} },
		{ base = { school = "earth" }, rows = {
			{ "gravel_spray", "Gravel Spray", "Q", 2, "volley", "A fistful of stones flung by mana.", {} },
			{ "rockslide", "Rockslide", "E", 2, "dash", "Slide forward on a wave of loose stone.", { knock = 30 } },
			{ "stone_leap", "Stone Leap", "E", 4, "leap", "Jump; the ground jumps up to meet them.", { stun = 0.5 } },
		} },
		{ base = { school = "water" }, rows = {
			{ "wave_rider", "Wave Rider", "E", 4, "dash", "Ride a wave down the street.", { knock = 40 } },
			{ "riptide_lash", "Riptide Lash", "R", 4, "chain", "A lash of water that drags from foe to foe.", { chains = 3 } },
		} },
		{ base = { school = "holy" }, rows = {
			{ "radiant_step", "Radiant Step", "E", 2, "blink", "Become light for a moment, and step on.", {} },
			{ "dawn_rush", "Dawn Rush", "E", 4, "dash", "A rush of morning light through them.", {} },
		} },
		{ base = { school = "void" }, rows = {
			{ "null_veil", "Null Veil", "T", 2, "ward", "A thin coat of nothing over your skin.", {} },
			{ "hollow_shell", "Hollow Shell", "T", 5, "dome", "A shell of nothing that blows sink into.", {} },
		} },
		{ base = { school = "venom" }, rows = {
			{ "venom_needles", "Venom Needles", "Q", 4, "volley", "A spray of needles dipped in venom.", { burn = 0.2 } },
			{ "viper_step", "Viper Step", "E", 4, "blink", "Strike and slip away like a snake.", { radius = 8, slow = 0.5, slowFor = 2 } },
		} },
		{ base = { school = "life" }, rows = {
			{ "seed_burst", "Seed Burst", "Q", 4, "projectile", "A seed of mana that bursts into thorns.", { splash = 7 } },
			{ "vine_swing", "Vine Swing", "E", 4, "leap", "A vine catches you and swings you in.", {} },
		} },
		{ base = { school = "arcane" }, rows = {
			{ "rune_leap", "Rune Leap", "E", 4, "leap", "A rune under your feet throws you forward.", {} },
			{ "mana_needle", "Mana Needle", "Q", 6, "projectile", "A needle of pure mana, too fast to see.", { speed = 240 } },
		} },
		{ base = { school = "sound" }, rows = {
			{ "sharp_note", "Sharp Note", "Q", 2, "projectile", "One sharp note that stuns.", { stun = 0.2 } },
			{ "resonant_leap", "Resonant Leap", "E", 4, "leap", "Land on a beat; the ground booms.", { stun = 0.4 } },
		} },

		-- ── THE PHYSICAL ARTS, filled out ──
		{ base = { art = "sword" }, rows = {
			{ "drawing_step", "Drawing Step", "E", 4, "dash", "Step through and draw the blade as you pass.", { power = 1.1 } },
			{ "parry_stance", "Parry Stance", "T", 2, "ward", "Blade up; every blow meets steel.", {} },
		} },
		{ base = { art = "spear" }, rows = {
			{ "twin_thrust", "Twin Thrust", "Q", 3, "strike", "Two thrusts, in and out.", { hits = 2 } },
			{ "spear_wall", "Spear Wall", "T", 4, "wall", "Plant the spear; the line behind it takes less.", { guards = true, power = 0.5 } },
		} },
		{ base = { art = "fist" }, rows = {
			{ "iron_step", "Iron Step", "E", 4, "dash", "One step in, shoulder first.", { knock = 40 } },
			{ "breath_of_iron", "Breath of Iron", "T", 4, "aura", "Breathe in; every punch lands heavier.", {} },
		} },
		{ base = { art = "archery" }, rows = {
			{ "steady_breath", "Steady Breath", "T", 3, "aura", "Slow your breath; every arrow lands true.", {} },
			{ "windstep_shot", "Windstep Shot", "E", 4, "dash", "Skip back on the wind and loose.", { back = true, element = "wind", power = 1.1 } },
		} },
		{ base = { art = "shield" }, rows = {
			{ "rim_strike", "Rim Strike", "Q", 3, "slash", "Swing the shield's rim like a blade.", { knock = 30 } },
			{ "bulwark_step", "Bulwark Step", "E", 4, "dash", "Shield up, three quick steps forward.", { guards = true, duration = 2 } },
		} },
		{ base = { art = "assassination" }, rows = {
			{ "pressure_point", "Pressure Point", "Q", 4, "strike", "One touch where it's weakest.", { hits = 1, expose = true, power = 1.1 } },
			{ "shadow_pin", "Shadow Pin", "R", 5, "projectile", "A needle pins its shadow; it can't move.", { element = "void", stun = 1.2 } },
		} },
	},
}
