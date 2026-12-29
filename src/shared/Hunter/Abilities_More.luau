--[[
	MORE MOVES (BitLeveling, ORIGINAL game content): a second set of weapon arts for every one
	of the ninety weapon families, and new arts and spell schools for every class. Merged into
	Hunter/Abilities (rows in its own form: { id, name, slot, tier, shape, desc, extras }).

	WEAPON ARTS II ("wx_<family>_<slug>"): two more per family, filling the slots the first set
	left open (most families get their first ultimate here). Like the first set: only with a
	weapon of the family in hand, and the A- and S-tier ones need Weapon Mastery.

	NEW ARTS (open by class, rank and Hunter Level, like the class moves):
	  Line Magic       mage: long thin beams, layered volleys of beams, piercing shots that go
	                   through barriers (the precise, quiet kind of magic a very old mage uses)
	  Ward Magic       mage, healer, tanker: barriers shaped as an orb, a ring, a half dome
	  Weight Magic     mage: pull, crush, hold, drop things from the sky
	  Star Magic       mage, healer: starlight in beams, rain and falling stars
	  Crystal Magic    mage: shards, crystal walls, a crystal garden
	  Stone Shaping    mage, tanker: a spinning stone shot, a mire, a fort out of the street
	  Hand of Command  fighter, assassin, mage: grip a monster with your will, lift it, throw it
	  Forge Dance      fighter, tanker: a smith's moves on the battlefield, every swing a strike
	                   of the hammer that made the weapon
	  Knife Dance      assassin: a storm of knives in the air
	  Sky Archery      ranger: arrows of light, rows of them
	  Mending Arts     healer: quick heals, a healing beam, a bond that shares hurt

	Ideas and feel from many stories of magic and swords; every name, look and number is this
	game's own.
]]

local Weapons = require(script.Parent:WaitForChild("Weapons"))

local function called(name: string): string
	local last = string.match(name, "(%a+)$") or name
	if string.sub(last, -1) == "s" and string.sub(last, -2) ~= "us" then
		return name
	end
	return (if string.find("AEIOU", string.sub(name, 1, 1), 1, true) then "an " else "a ") .. name
end

local MASTERY = "sk_weapon_mastery"
local sets = {}
local function arts(fam: string, element: string, rows: { any })
	local f = Weapons.FAMILIES[fam]
	assert(f, "no weapon family " .. fam)
	local out = {}
	for _, r in rows do
		local ex = table.clone(r[7] or {})
		if r[4] >= 5 and ex.unlock == nil then
			ex.unlock = MASTERY
		end
		table.insert(out, { "wx_" .. fam .. "_" .. r[1], r[2], r[3], r[4], r[5], r[6], ex })
	end
	table.insert(sets, {
		base = { class = "any", classes = { f.class }, family = fam, familyName = called(f.name), group = "weapon", element = element },
		rows = out,
	})
end

-- ══ WEAPON ARTS II: FIGHTER ══════════════════════════════════════════════════
arts("sword", "physical", {
	{ "guard_break", "Guard-Breaking Cut", "R", 3, "strike", "A cut that knocks their guard wide, then two more.", { hits = 3, expose = true, duration = 4 } },
	{ "bright_line", "Bright Line", "Q", 4, "wave", "Swing, and a line of light runs out from the edge.", { range = 40, power = 1.1 } },
})
arts("katana", "physical", {
	{ "sheathed_storm", "Sheathed Storm", "T", 3, "aura", "Keep the blade sheathed. When it comes out, it hits much harder.", { duration = 7 } },
	{ "crescent_draw", "Crescent Moon Draw", "G", 5, "wave", "A draw so fast it leaves a crescent of light in the air for a whole street.", { range = 60, width = 7, power = 1.2 } },
})
arts("odachi", "physical", {
	{ "long_shadowless", "Long Step Cut", "E", 3, "dash", "Close a long gap with the long blade leading.", { range = 30 } },
	{ "field_cutter", "Field Cutter", "G", 5, "cone", "One cut that clears everything in front of you.", { range = 30, arc = 0.75, power = 1.2 } },
})
arts("twinswords", "physical", {
	{ "mirror_steps", "Mirror Steps", "E", 2, "dash", "Two blades, two steps, four cuts.", { width = 6 } },
	{ "cross_hurricane", "Cross Hurricane", "Q", 4, "strike", "Both blades cross over and over.", { hits = 6, power = 1.05 } },
})
arts("greatsword", "physical", {
	{ "plant_and_turn", "Plant and Turn", "E", 3, "leap", "Vault on the blade and come down cutting.", { radius = 8 } },
	{ "mountain_cutter", "Mountain Cutter", "T", 4, "ward", "Hold the flat of the blade up. Blows ring off it.", { duration = 5 } },
})
arts("cleaver", "physical", {
	{ "butchers_rush", "Cleaving Rush", "E", 2, "dash", "Charge, swinging the whole way.", {} },
	{ "great_chop", "Great Chop", "G", 4, "smite", "One chop from overhead, so hard the ground splits.", { radius = 8, stun = 0.8 } },
})
arts("scythe", "void", {
	{ "harvest_step", "Harvest Step", "E", 3, "dash", "Glide through them with the blade trailing.", { pull = true } },
	{ "dusk_field", "Dusk Field", "T", 4, "curse", "The blade's arc leaves a dark ring that drains mana.", { radius = 12, weaken = true } },
})
arts("spear", "physical", {
	{ "hundred_thrusts", "Hundred Thrusts", "R", 3, "strike", "Thrusts so fast the tip looks like a fan.", { hits = 6 } },
	{ "dragoon_fall", "Falling Spear", "G", 5, "leap", "Jump high and come down spear first.", { radius = 12, stun = 0.8, power = 1.2 } },
})
arts("trident", "water", {
	{ "tide_thrust", "Tide Thrust", "E", 2, "lance", "A thrust that pushes a wave ahead of it.", { knock = 25 } },
	{ "three_currents", "Three Currents", "T", 4, "orbit", "Three streams of water circle you and lash out.", { radius = 9, duration = 4 } },
})
arts("axe", "physical", {
	{ "hewing_leap", "Hewing Leap", "E", 2, "leap", "Leap in, axe first.", {} },
	{ "splitting_maul", "Split the Ground", "T", 4, "shockwave", "Bury the axe in the street. The ground splits around it.", { stun = 0.6 } },
})
arts("axes", "physical", {
	{ "twin_throw", "Twin Throw", "E", 2, "volley", "Throw both and catch them on the way back.", { count = 2 } },
	{ "whirlwind_feast", "Whirlwind of Axes", "G", 5, "orbit", "Spin with both axes out for three long seconds.", { radius = 12, duration = 3 } },
})
arts("greataxe", "physical", {
	{ "skull_splitter", "Overhead Splitter", "E", 2, "smite", "One overhead blow on the nearest monster.", {} },
	{ "red_harvest", "Red Harvest", "T", 4, "aura", "Every swing makes the next one heavier.", { duration = 8 } },
})
arts("warhammer", "earth", {
	{ "ringing_bell", "Ringing Bell", "E", 2, "shockwave", "Hit the ground. The ring knocks them back.", { radius = 12 } },
	{ "anvil_strike", "Anvil Strike", "T", 4, "smite", "A blow that sets a monster ringing so hard it can't move.", { stun = 1.2 } },
})
arts("gauntlets", "physical", {
	{ "iron_rain", "Rain of Fists", "E", 2, "strike", "A rain of short punches.", { hits = 5, power = 0.9 } },
	{ "shockwave_palm", "Rolling Palm", "G", 5, "wave", "One open palm, and the air rolls out like a wave.", { range = 40, width = 8, knock = 40 } },
})
arts("falchion", "physical", {
	{ "hooked_cut", "Hooked Cut", "Q", 2, "slash", "A cut that pulls them in on the way back.", { pull = true } },
	{ "falling_crescent", "Crescent Drop", "G", 5, "smite", "Jump and bring the curved blade down.", { radius = 9, power = 1.2 } },
})

-- ══ WEAPON ARTS II: TANKER ═══════════════════════════════════════════════════
arts("shield", "physical", {
	{ "shield_toss", "Shield Toss", "R", 2, "chain", "Throw the shield. It bounces through three monsters and back.", { chains = 3 } },
	{ "bulwark_step", "Step Behind the Shield", "E", 3, "dash", "Step in behind the shield.", { guards = true, duration = 2 } },
})
arts("buckler", "physical", {
	{ "rim_strike", "Buckler Dart", "E", 2, "dash", "Dart in and hit with the rim.", {} },
	{ "spinning_guard", "Spinning Guard", "R", 3, "orbit", "Spin the buckler round you; it catches blows and cuts.", { radius = 7, duration = 3 } },
})
arts("towershield", "earth", {
	{ "fortress_step", "Fortress Step", "R", 3, "wall", "Plant the great shield. It stands as a wall.", { duration = 6 } },
	{ "siege_breaker", "Siege Breaker", "Q", 4, "shockwave", "Slam the shield's foot into the ground.", { radius = 14, knock = 30 } },
})
arts("mace", "holy", {
	{ "blessed_blow", "Blessed Blow", "E", 2, "smite", "A blow that rings with light.", {} },
	{ "chapel_bell", "Chapel Bell", "G", 4, "shockwave", "Strike the ground like a great bell. Light rings out.", { radius = 20, stun = 0.8 } },
})
arts("hammer", "earth", {
	{ "nail_driver", "Nail Driver", "E", 2, "strike", "Three blows that drive them into the ground.", { hits = 3, stun = 0.3 } },
	{ "forge_fall", "Forge Fall", "G", 5, "meteor", "Throw the hammer up. It comes down like a falling anvil.", { radius = 14 } },
})
arts("flail", "physical", {
	{ "chain_whirl", "Chain Whirl", "E", 2, "orbit", "Whirl the head round you.", { radius = 7, duration = 2 } },
	{ "wrecking_ball", "Wrecking Ball", "G", 4, "eruption", "Swing it up and over into the ground.", { radius = 12 } },
})
arts("halberd", "physical", {
	{ "hook_and_drag", "Hook and Drag", "E", 2, "cone", "Hook the front rank and pull them close.", { pull = true } },
	{ "line_holder", "Line Holder", "G", 5, "wall", "Plant the halberd. Nothing gets past the reach of it.", { duration = 8, power = 1.2 } },
})
arts("glaive", "physical", {
	{ "reaping_turn", "Reaping Turn", "E", 3, "nova", "A full turn with the long blade.", { radius = 12 } },
	{ "moon_glaive", "Moon Glaive", "G", 5, "wave", "A sweep that leaves a moon of light in the air.", { range = 45, width = 8 } },
})
arts("lance", "physical", {
	{ "couched_charge", "Lowered Lance", "Q", 2, "lance", "Lower the lance and run them through.", { range = 30 } },
	{ "jousting_line", "Jousting Line", "G", 5, "dash", "One long charge, lance down, through everything in the street.", { range = 50, width = 7, power = 1.3, knock = 40 } },
})
arts("warpick", "physical", {
	{ "armour_bite", "Armor Bite", "E", 2, "strike", "Bite through the armor and leave it open.", { hits = 1, expose = true, duration = 5 } },
	{ "quarry_strike", "Quarry Strike", "G", 4, "spikes", "Drive the pick in and crack the ground open.", { range = 30, stun = 0.8 } },
})
arts("bardiche", "physical", {
	{ "headsman", "Headsman's Drop", "E", 3, "smite", "One long drop of the blade.", { power = 1.15 } },
	{ "crescent_wall", "Crescent Wall", "G", 5, "cone", "Sweep the whole front with the long blade.", { range = 24, arc = 0.8 } },
})
arts("spikeshield", "physical", {
	{ "spike_rush", "Spiked Charge", "Q", 2, "dash", "Charge, spikes first.", { knock = 25 } },
	{ "hedgehog", "Hedgehog Stance", "G", 4, "taunt", "Curl behind the spikes. They come, and they bleed.", { radius = 26 } },
})
arts("roundshield", "physical", {
	{ "hew_and_hold", "Hew and Hold", "R", 3, "strike", "Axe, shield, axe.", { hits = 3 } },
	{ "shield_wall_call", "Shield Wall Call", "G", 5, "dome", "Call the shield wall. Everyone near gets behind it.", { radius = 20 } },
})
arts("warclub", "earth", {
	{ "stone_breaker", "Stone Breaker", "E", 2, "shockwave", "Hit the ground; the stones jump up.", { radius = 10 } },
	{ "giants_swing", "Giant's Swing", "G", 5, "cone", "One wide swing like a giant's.", { range = 22, arc = 0.7, knock = 50 } },
})
arts("shieldspear", "physical", {
	{ "phalanx_thrust", "Thrust From Cover", "R", 2, "lance", "Thrust from behind the shield.", {} },
	{ "living_wall", "Wall That Stabs", "G", 5, "wall", "Shield up, spear out. A wall that stabs.", { duration = 8 } },
})

-- ══ WEAPON ARTS II: ASSASSIN ═════════════════════════════════════════════════
arts("dagger", "physical", {
	{ "fan_of_steel", "Fan of Steel", "R", 3, "volley", "Five knives from one hand.", { count = 5 } },
	{ "heart_seeker", "Heart Seeker", "G", 5, "smite", "One thrust at the one spot that matters.", { power = 1.4, radius = 4 } },
})
arts("daggers", "physical", {
	{ "twin_fangs", "Twin Fangs", "R", 3, "strike", "Both blades, six times.", { hits = 6 } },
	{ "blade_tempest", "Twin Dagger Gale", "G", 5, "orbit", "Spin through the crowd with both daggers out.", { radius = 10, duration = 3 } },
})
arts("rapier", "physical", {
	{ "needlepoint", "Needlepoint", "Q", 2, "needle", "A thrust so fine it leaves a line of light.", { range = 30 } },
	{ "fleche", "Running Lunge", "G", 4, "dash", "A long running lunge.", { range = 34, width = 4, power = 1.2 } },
})
arts("sai", "physical", {
	{ "trap_blade", "Trap the Blade", "E", 2, "curse", "Catch their weapon. They're open and slow.", { weaken = true, radius = 6 } },
	{ "tines", "Rain of Tines", "G", 4, "strike", "A storm of short stabs.", { hits = 8 } },
})
arts("katar", "physical", {
	{ "punching_blade", "Punching Blades", "R", 2, "strike", "Punch, and the blades go in.", { hits = 4 } },
	{ "spiral_drive", "Spiral Drive", "G", 5, "dash", "Drill through the crowd.", { range = 30, width = 5, power = 1.25 } },
})
arts("claws", "physical", {
	{ "shred", "Shred", "R", 3, "strike", "Rake and rake again.", { hits = 6 } },
	{ "night_pounce", "Night Pounce", "G", 4, "leap", "Pounce from the dark.", { radius = 9, stun = 0.6 } },
})
arts("whip", "physical", {
	{ "crack", "Crack", "E", 2, "chain", "One crack that jumps from monster to monster.", { chains = 3 } },
	{ "lashing_storm", "Lashing Storm", "G", 4, "orbit", "The whip snaps round you in every direction.", { radius = 12, duration = 3 } },
})
arts("chainblade", "physical", {
	{ "reel_in", "Reel In", "R", 3, "lance", "Throw the blade, hook a monster, pull it in.", { pull = true } },
	{ "chain_dance", "Chain Dance", "G", 5, "orbit", "The chain and blade fly round you.", { radius = 13, duration = 3 } },
})
arts("kusarigama", "physical", {
	{ "weight_throw", "Weight Throw", "E", 2, "projectile", "Throw the weight. It stuns what it hits.", { stun = 0.5 } },
	{ "sickle_storm", "Sickle Storm", "G", 5, "orbit", "Spin the chain wide with the sickle on the end.", { radius = 14, duration = 3 } },
})
arts("tanto", "physical", {
	{ "close_cut", "Inside the Guard", "R", 2, "strike", "Inside their guard, three quick cuts.", { hits = 3 } },
	{ "last_cut", "The Last Cut", "G", 5, "smite", "One quiet cut that ends it.", { power = 1.4, radius = 4 } },
})
arts("karambit", "physical", {
	{ "hook_spin", "Hook Spin", "R", 2, "nova", "Spin on the ring of the blade.", { radius = 8 } },
	{ "talon_flurry", "Talon Flurry", "G", 4, "strike", "A flurry of hooking cuts.", { hits = 8 } },
})
arts("hookswords", "physical", {
	{ "linked_hooks", "Linked Hooks", "E", 2, "dash", "Hook the swords together and swing them as one.", { range = 22 } },
	{ "hooking_wheel", "Hooking Wheel", "G", 5, "orbit", "The linked swords turn like a wheel round you.", { radius = 12, duration = 3 } },
})
arts("sickles", "physical", {
	{ "crossing_sickles", "Crossing Sickles", "E", 2, "dash", "Cross both and cut through.", {} },
	{ "reaping_pair", "Reaping Pair", "T", 3, "haste", "Light on your feet, both sickles ready.", { duration = 6 } },
})
arts("shuriken", "physical", {
	{ "star_spread", "Star Spread", "E", 2, "volley", "Five stars in a fan.", { count = 5 } },
	{ "star_storm", "Rows of Stars", "G", 5, "barrage", "Stars fly from your hands in rows.", { count = 12 } },
})
arts("tonfa", "physical", {
	{ "turning_blades", "Turning Blades", "R", 2, "strike", "Spin the tonfas; the blades turn with them.", { hits = 4 } },
	{ "guard_counter", "Guard and Counter", "G", 4, "taunt", "Block everything, then hit back.", { radius = 18 } },
})

-- ══ WEAPON ARTS II: RANGER ═══════════════════════════════════════════════════
arts("bow", "physical", {
	{ "quick_draw", "Sidestep Draw", "E", 2, "volley", "Two arrows as you step aside.", { count = 2 } },
	{ "falcon_line", "Falcon Line", "Q", 4, "needle", "An arrow that leaves a thin bright line.", { range = 100 } },
})
arts("longbow", "physical", {
	{ "high_arc", "High Arc", "E", 2, "rain", "Shoot high; the arrows come down on the spot.", { radius = 9 } },
	{ "sky_splitter", "Line Past the Clouds", "G", 5, "piercer", "An arrow through everything in a line.", { range = 130 } },
})
arts("crossbow", "physical", {
	{ "bolt_pin", "Bolt Pin", "E", 2, "bind", "A bolt that pins a monster where it stands.", { stun = 1 } },
	{ "bolt_storm", "Bolt Storm", "G", 4, "barrage", "Reload, fire, reload, fire, faster than you should.", { count = 8 } },
})
arts("arbalest", "physical", {
	{ "heavy_bolt", "Iron Bolt", "Q", 2, "lance", "A heavy bolt that goes through the first one.", {} },
	{ "wall_breaker", "Wall Breaker", "T", 3, "piercer", "A bolt that breaks guards and walls.", { expose = true, duration = 5 } },
})
arts("javelin", "physical", {
	{ "skewer", "Skewer", "E", 2, "lance", "Throw it through two at once.", {} },
	{ "thunder_spear", "Thundering Javelin", "G", 5, "meteor", "Throw it high. It comes down like lightning.", { element = "lightning", radius = 12 } },
})
arts("kunai", "physical", {
	{ "kunai_step", "Kunai Step", "E", 2, "blink", "Throw a knife and step to where it lands.", { radius = 4, power = 0.6 } },
	{ "kunai_rows", "Knife Rows", "G", 4, "barrage", "Rows of throwing knives.", { count = 10 } },
})
arts("chakram", "physical", {
	{ "ricochet", "Ricochet", "E", 2, "chain", "It bounces from one to the next.", { chains = 4 } },
	{ "ring_dance", "Ring Dance", "T", 3, "orbit", "The rings fly round you.", { radius = 9, duration = 4 } },
})
arts("recurve", "physical", {
	{ "snap_shot", "Hip Shot", "E", 2, "projectile", "A quick shot from the hip.", { speed = 200 } },
	{ "wind_arrow", "Wind Arrow", "G", 4, "wave", "An arrow riding a blade of wind.", { element = "wind", range = 60 } },
})
arts("compound", "physical", {
	{ "steady_aim", "Steady Aim", "T", 2, "aura", "Breathe. Every arrow hits harder.", { duration = 8 } },
	{ "pulley_storm", "Pulley Storm", "G", 5, "barrage", "Arrows in rows, each one a perfect shot.", { count = 14 } },
})
arts("handbows", "physical", {
	{ "both_hands", "Both Hands", "R", 2, "volley", "Shoot both at once.", { count = 4 } },
	{ "bolt_wheel", "Bolt Wheel", "G", 4, "nova", "Spin and shoot in every direction.", { radius = 18 } },
})
arts("sling", "earth", {
	{ "stone_hail", "Stone Hail", "E", 2, "volley", "Three stones, fast.", {} },
	{ "giant_stone", "Giant's Stone", "G", 4, "meteor", "A stone far too big for a sling.", { radius = 11 } },
})
arts("boomerang", "wind", {
	{ "return_cut", "Return Cut", "E", 2, "chain", "Out and back, through everything in the way.", { chains = 3 } },
	{ "gale_return", "Gale Return", "G", 4, "storm", "It keeps turning in the wind over the area.", { radius = 14 } },
})
arts("throwingaxes", "physical", {
	{ "axe_rain", "Axe Rain", "E", 2, "rain", "Throw them high. They fall on the spot.", { radius = 8 } },
	{ "spinning_pair", "Spinning Pair", "T", 3, "orbit", "Two axes circle you before you throw them.", { radius = 8, duration = 3 } },
})
arts("blowgun", "venom", {
	{ "sleeping_dart", "Sleeping Dart", "E", 2, "bind", "A dart that makes a monster sleep for a moment.", { stun = 1.2 } },
	{ "venom_cloud", "Cloud of Darts", "G", 4, "field", "Darts and venom fill the air.", { radius = 12, burn = 0.06 } },
})
arts("bolas", "physical", {
	{ "tangle", "Tangle", "E", 2, "bind", "Weights and cord wrap round their legs.", { stun = 1 } },
	{ "spinning_net", "Spinning Net", "G", 4, "implode", "A great net of cord pulls them in a heap.", { radius = 12 } },
})

-- ══ WEAPON ARTS II: MAGE ═════════════════════════════════════════════════════
arts("staff", "mana", {
	{ "staff_beam", "Staff Beam", "E", 2, "needle", "A thin beam out of the staff's head.", {} },
	{ "ground_glyph", "Ground Glyph", "R", 3, "field", "Draw a glyph with the staff's foot. It burns what stands on it.", { radius = 10 } },
})
arts("wand", "mana", {
	{ "flick", "Flick", "E", 2, "barrage", "A flick of the wand, five little beams.", { count = 5 } },
	{ "wand_storm", "Wand Storm", "G", 4, "barrage", "A storm of little beams.", { count = 14 } },
})
arts("orb", "mana", {
	{ "orb_pulse", "Orb Pulse", "E", 2, "nova", "The orb pulses and pushes everything back.", { knock = 25 } },
	{ "orb_ray", "Orb Ray", "R", 4, "piercer", "A ray straight out of the orb.", {} },
})
arts("crystal", "mana", {
	{ "shard_burst", "Shard Burst", "E", 2, "volley", "Shards of the crystal fly out.", { count = 4 } },
	{ "crystal_bloom", "Crystal Bloom", "G", 5, "eruption", "Crystals burst up out of the ground.", { radius = 14 } },
})
arts("tome", "mana", {
	{ "page_storm", "Page Storm", "E", 2, "orbit", "Pages fly round you and cut.", { radius = 7, duration = 3 } },
	{ "closing_chapter", "Closing Chapter", "G", 5, "barrage", "Every page becomes a beam.", { count = 16 } },
})
arts("codex", "mana", {
	{ "margin_note", "Margin Note", "E", 2, "needle", "A thin line of mana written in the air.", {} },
	{ "index_of_lines", "Index of Lines", "R", 3, "barrage", "The book opens and fires its lines in order.", { count = 7 } },
})
arts("tablet", "mana", {
	{ "carved_word", "Carved Word", "E", 2, "smite", "A word carved in light drops on a monster.", {} },
	{ "tablet_wall", "Tablet Wall", "G", 4, "wall", "A wall of glowing stone tablets.", { duration = 8 } },
})
arts("warfan", "wind", {
	{ "fan_cut", "Fan Cut", "E", 2, "wave", "Snap the fan; the air cuts.", {} },
	{ "fan_storm", "Fan Storm", "T", 3, "orbit", "The fan's wind circles you.", { radius = 9, duration = 4 } },
})
arts("spellblade", "mana", {
	{ "rune_edge", "Rune Edge", "R", 3, "wave", "Runes along the blade run out ahead of the cut.", {} },
	{ "blade_of_lines", "Blade of Lines", "T", 4, "barrage", "Every cut throws a beam.", { count = 6 } },
})
arts("twinorbs", "mana", {
	{ "twin_pulse", "Twin Pulse", "E", 2, "barrage", "Each orb fires three beams.", { count = 6 } },
	{ "orbit_pair", "Orbiting Pair", "G", 4, "orbit", "Both orbs circle you, firing.", { radius = 10, duration = 5 } },
})
arts("prism", "holy", {
	{ "split_light", "Split Light", "E", 2, "barrage", "Light splits into seven colours of beam.", { count = 7 } },
	{ "spectrum", "Spectrum", "G", 5, "barrage", "A wide fan of coloured beams.", { count = 16 } },
})
arts("hourglass", "earth", {
	{ "sand_slip", "Sand Slip", "E", 2, "blink", "Slip through the sand and come out over there.", { radius = 5, power = 0.6 } },
	{ "falling_sand", "Falling Sands", "Q", 3, "rain", "Sand pours down and grinds them.", { radius = 9 } },
})
arts("quill", "mana", {
	{ "written_line", "Written Line", "E", 2, "needle", "Draw a line in the air. It flies.", {} },
	{ "signature", "The Signature", "G", 5, "cataclysm", "Sign your name in light across the district.", { power = 0.9 } },
})
arts("runegauntlet", "mana", {
	{ "rune_fist", "Rune Fist", "R", 2, "strike", "Fists glowing with runes.", { hits = 3 } },
	{ "seal_palm", "Seal Palm", "G", 5, "bind", "Press a rune on a monster. It cannot move.", { stun = 2 } },
})
arts("runestones", "earth", {
	{ "stone_circle", "Stone Circle", "E", 2, "field", "Throw the stones in a ring. The ring burns.", { radius = 9 } },
	{ "standing_stones", "Standing Stones", "G", 5, "spikes", "Great stones rise in a line.", { range = 40, stun = 0.8 } },
})

-- ══ WEAPON ARTS II: HEALER ═══════════════════════════════════════════════════
arts("censer", "holy", {
	{ "smoke_veil", "Sweet Smoke", "T", 2, "dome", "Sweet smoke covers everyone near.", {} },
	{ "lantern_road", "Lantern Road", "E", 3, "dash", "Run, and lanterns light up behind you; friends heal.", { heals = true, healMul = 0.4 } },
})
arts("thurible", "life", {
	{ "green_smoke", "Green Smoke", "R", 2, "field", "Smoke that mends friends and chokes monsters.", { radius = 10, heals = true, healMul = 0.4 } },
	{ "swinging_bloom", "Swinging Bloom", "G", 4, "motes", "Swing it wide. Flowers fall on everyone.", { radius = 26 } },
})
arts("bell", "sound", {
	{ "toll", "Toll", "R", 2, "shockwave", "One toll that knocks them back.", { radius = 12 } },
	{ "great_toll", "The Great Toll", "G", 4, "cleanse", "The bell clears every bad thing off your team.", { radius = 28 } },
})
arts("rod", "holy", {
	{ "rod_ray", "Rod Ray", "E", 2, "needle", "A thin ray of light from the rod.", {} },
	{ "judgement_rod", "Rod of Judgement", "G", 4, "pillar", "A pillar of light on the monster you point at.", { radius = 9 } },
})
arts("scepter", "holy", {
	{ "royal_decree", "Royal Decree", "E", 2, "curse", "Point. The monster bows.", { weaken = true } },
	{ "court_light", "Court of Light", "G", 5, "dome", "A great dome of light, like a throne room.", { radius = 26 } },
})
arts("crescent", "holy", {
	{ "moon_arc", "Moon Arc", "E", 2, "wave", "A sweep that throws a crescent of light.", {} },
	{ "full_moon", "Full Moon", "G", 4, "motes", "A full moon rises over the team.", { radius = 28 } },
})
arts("lotus", "life", {
	{ "lotus_step", "Lotus Step", "E", 2, "blink", "Step from one lotus to another.", { radius = 6, heals = true, healMul = 0.4, power = 0.5 } },
	{ "lotus_pond", "Lotus Pond", "R", 3, "field", "A pond of light; friends in it heal.", { radius = 12, heals = true, healMul = 0.5 } },
})
arts("sundisc", "holy", {
	{ "sun_flash", "Disc Flash", "E", 2, "nova", "The disc flashes; they can't see.", { stun = 0.4 } },
	{ "noon_disc", "Disc of Noon", "G", 5, "barrage", "The disc throws rays in rows.", { count = 12 } },
})
arts("beads", "life", {
	{ "bead_shot", "Bead Shot", "E", 2, "volley", "Throw three beads; they burst.", {} },
	{ "prayer_circle", "Prayer Circle", "G", 4, "renew", "A circle of beads heals everyone in it.", { radius = 24 } },
})
arts("vessel", "holy", {
	{ "spill", "Spill", "E", 2, "wave", "Spill light along the ground.", { heals = true, healMul = 0.3 } },
	{ "font", "Font of Light", "G", 5, "renew", "The vessel never empties.", { radius = 28, duration = 10 } },
})
arts("dewwand", "water", {
	{ "dew_bind", "Dew Bind", "R", 3, "bind", "A bubble of dew holds a monster.", { stun = 1.4 } },
	{ "morning_rain", "Morning Rain", "G", 4, "renew", "Soft rain that heals.", { radius = 26 } },
})
arts("harp", "sound", {
	{ "string_cut", "String Cut", "E", 2, "needle", "A string of sound, sharp as wire.", {} },
	{ "lullaby_strings", "Lullaby Strings", "R", 3, "curse", "A slow tune; monsters grow heavy.", { slow = 0.5, slowFor = 3 } },
})
arts("featherfan", "wind", {
	{ "feather_storm", "Feather Storm", "R", 3, "storm", "A storm of feathers.", { radius = 14 } },
	{ "wing_shelter", "Wing Shelter", "G", 4, "dome", "Feathers fold over the team like wings.", {} },
})
arts("mirror", "holy", {
	{ "mirror_ray", "Mirror Ray", "R", 2, "piercer", "Bounce the light into one hard ray.", {} },
	{ "hall_of_mirrors", "Hall of Mirrors", "G", 5, "barrage", "Mirrors in the air, a ray from each.", { count = 12 } },
})
arts("parasol", "wind", {
	{ "parasol_glide", "Parasol Glide", "E", 2, "leap", "Open it, float, land softly behind them.", {} },
	{ "rain_dance", "Rain Dance", "G", 4, "storm", "Spin it in the rain; the rain cuts.", { element = "water", radius = 14 } },
})

-- ══ NEW ARTS (by class) ═══════════════════════════════════════════════════════
local groups = {}
local function art(id: string, name: string, classes: { string }, element: string, rows: { any })
	table.insert(groups, { id = id, name = name, kind = "art" })
	local out = {}
	for _, r in rows do
		table.insert(out, { id .. "_" .. r[1], r[2], r[3], r[4], r[5], r[6], r[7] or {} })
	end
	local base: any = { group = id, element = element }
	if #classes == 1 then
		base.class = classes[1]
	else
		base.class = "any"
		base.classes = classes
	end
	table.insert(sets, { base = base, rows = out })
end

art("line_magic", "Line Magic", { "mage" }, "mana", {
	{ "thread", "Mana Thread", "Q", 1, "needle", "The plainest spell there is: a thin line of mana, straight and true." },
	{ "step", "Line Step", "E", 2, "blink", "Draw a line and slide along it.", { radius = 4, power = 0.5 } },
	{ "layers", "Layered Lines", "R", 2, "barrage", "Three rows of circles, a thin beam from each.", { count = 6 } },
	{ "cutting_screen", "Cutting Screen", "T", 3, "dome", "A screen of crossing lines stands round the team." },
	{ "through_line", "Through-Line", "R", 3, "piercer", "A line that goes through barriers as if they were paper." },
	{ "twin_thread", "Twin Thread", "Q", 4, "barrage", "Two thin beams that cross on the target.", { count = 2, power = 1.3 } },
	{ "sky_of_lines", "Sky of Lines", "G", 5, "barrage", "The sky fills with circles. Beam after beam comes down in layers.", { count = 24, range = 90 } },
	{ "ending_line", "The Line That Ends It", "G", 6, "piercer", "One long beam, slow to draw and impossible to stop.", { range = 150, power = 1.1 } },
})
art("ward_magic", "Ward Magic", { "mage", "healer", "tanker" }, "water", {
	{ "orb", "Ward Orb", "T", 1, "ward", "A ball of clear water closes round you.", {} },
	{ "ring", "Arc Ring", "E", 2, "shockwave", "A ring of water bursts out and pushes them back.", { radius = 12, power = 0.8 } },
	{ "half_dome", "Half Dome", "T", 3, "dome", "A half dome of water over everyone near, bright at the rim." },
	{ "turning_ward", "Turning Ward", "R", 3, "orbit", "Rings of water turn round you and slap away what comes close.", { radius = 8, duration = 5 } },
	{ "great_dome", "Great Half Dome", "G", 4, "dome", "A half dome as wide as a square.", { radius = 30, duration = 9 } },
	{ "seal_sphere", "Sealing Sphere", "R", 5, "bind", "A sphere of water closes over a monster.", { stun = 2.2 } },
	{ "mirror_ward", "Water Skin Ward", "T", 4, "ward", "A thin skin of water that throws blows back.", { guardMul = 1.1 } },
	{ "rain_canopy", "Rain Canopy", "G", 6, "dome", "A dome of falling water over a whole square.", { radius = 34, duration = 10 } },
})
art("weight_magic", "Weight Magic", { "mage" }, "void", {
	{ "press", "Press", "Q", 1, "smite", "The air over a monster gets heavy, all at once." },
	{ "pull", "Inward Weight", "R", 2, "implode", "Everything nearby falls toward one point." },
	{ "heavy_field", "Heavy Ground", "T", 3, "curse", "The ground gets so heavy they can hardly walk.", { slow = 0.4, slowFor = 2 } },
	{ "lift", "Lift and Drop", "E", 3, "eruption", "Lift them up, then let go.", {} },
	{ "hold", "Weight Hold", "R", 4, "bind", "So heavy it can't move a finger.", { stun = 2 } },
	{ "falling_sky", "The Falling Sky", "G", 5, "meteor", "Make the sky itself heavy, and let it fall.", { radius = 20 } },
	{ "heavy_step", "Heavy Step", "E", 2, "leap", "Make yourself heavy in the air and drop.", { radius = 8 } },
	{ "crushing_well", "Crushing Well", "G", 6, "implode", "A well of weight that swallows the area.", { radius = 22, stun = 1 } },
})
art("star_magic", "Star Magic", { "mage", "healer" }, "holy", {
	{ "starshot", "Starshot", "Q", 1, "projectile", "A little star, thrown." },
	{ "star_lines", "Star Lines", "R", 2, "barrage", "Lines of starlight between the stars you point at.", { count = 5 } },
	{ "starlight", "Starlight", "T", 3, "renew", "Soft starlight that keeps healing.", {} },
	{ "constellation", "Constellation", "R", 4, "chain", "Starlight jumps from one monster to the next like a constellation.", { chains = 5 } },
	{ "shooting_stars", "Shooting Stars", "E", 4, "rain", "Stars fall on the spot.", { radius = 14 } },
	{ "falling_star", "Fallen Star", "G", 6, "meteor", "Bring a star down.", { radius = 22 } },
	{ "star_step", "Star Step", "E", 2, "blink", "Step from one star to the next.", { radius = 5, power = 0.5 } },
	{ "star_veil", "Star Veil", "T", 4, "dome", "A veil of stars over the team.", {} },
})
art("crystal_magic", "Crystal Magic", { "mage" }, "mana", {
	{ "shard", "Faceted Shard", "Q", 1, "projectile", "A faceted shard that shatters on impact.", { splash = 4 } },
	{ "spray", "Crystal Spray", "R", 2, "volley", "A spray of sharp shards.", { count = 5 } },
	{ "crystal_wall", "Crystal Wall", "T", 3, "wall", "A wall of crystal stands up out of the ground.", { duration = 7 } },
	{ "garden", "Crystal Garden", "R", 4, "spikes", "A line of crystals grows out of the street.", { stun = 0.6 } },
	{ "prison", "Crystal Prison", "E", 4, "bind", "Crystal grows over a monster.", { stun = 1.8 } },
	{ "crystal_heart", "Heart of Crystal", "G", 5, "eruption", "Huge crystals burst out of the ground and shatter.", { radius = 18 } },
	{ "crystal_step", "Crystal Step", "E", 2, "blink", "Step through a crystal and out of another.", { radius = 5, power = 0.6 } },
	{ "crystal_rain", "Crystal Rain", "G", 6, "rain", "Crystals fall like hail, blue, pink and gold.", { radius = 20 } },
})
art("stone_shaping", "Stone Shaping", { "mage", "tanker" }, "earth", {
	{ "stone_shot", "Spinning Stone Shot", "Q", 1, "projectile", "A stone shaped into a point and spun hard. Simple, and it hurts.", { speed = 220, power = 1.1 } },
	{ "mire", "Mire", "R", 2, "field", "The street turns to mud under them.", { slow = 0.5, slowFor = 2 } },
	{ "earth_fort", "Earth Fort", "T", 3, "wall", "Raise walls of packed earth in front of you.", { duration = 8 } },
	{ "stone_spears", "Stone Spears", "R", 3, "spikes", "Spears of stone jump out of the ground.", {} },
	{ "great_stone_shot", "Great Stone Shot", "E", 4, "projectile", "A stone the size of a car, spun and fired.", { splash = 9, speed = 160 } },
	{ "earth_dragon_back", "Ridge Raise", "G", 5, "spikes", "A ridge of rock tears up the whole street.", { range = 60, width = 10, stun = 1 } },
	{ "stone_step", "Stone Step", "E", 2, "leap", "A pillar of stone throws you forward.", {} },
	{ "earth_shell", "Earth Shell", "T", 4, "ward", "A shell of packed stone round you.", {} },
})
art("hand_of_command", "Hand of Command", { "fighter", "assassin", "mage" }, "void", {
	{ "grip", "Unseen Grip", "Q", 2, "bind", "Close your hand. A monster far away stops moving.", { stun = 0.8 } },
	{ "throw", "Unseen Throw", "R", 3, "eruption", "Lift a monster with your will and throw it down.", {} },
	{ "push", "Unseen Push", "E", 3, "cone", "Push the air in front of you. Everything flies back.", { knock = 45 } },
	{ "crush", "Unseen Crush", "R", 4, "implode", "Squeeze them together.", { stun = 0.5 } },
	{ "levitate_all", "Lift Them All", "G", 5, "nova", "Everything near you floats up, then drops hard.", { radius = 20, launch = true } },
	{ "pull_close", "Unseen Pull", "E", 2, "implode", "Pull a crowd toward you with one hand.", { radius = 9 } },
	{ "hold_still", "Hold Still", "T", 3, "curse", "Every monster near you slows, as if held.", { slow = 0.5, slowFor = 3 } },
	{ "hurl_away", "Hurl Away", "Q", 4, "shockwave", "Open your hand. Everything near flies away.", { radius = 14, knock = 50 } },
})
art("forge_dance", "Forge Dance", { "fighter", "tanker" }, "fire", {
	{ "hammer_beat", "Hammer Beat", "Q", 1, "strike", "Two blows in the rhythm of a smith at work.", { hits = 2 } },
	{ "temper", "Temper", "T", 2, "aura", "Heat your blood like steel in the forge.", {} },
	{ "quench_cut", "Quench Cut", "R", 3, "wave", "A cut that hisses like hot steel in water.", { element = "water" } },
	{ "spark_dance", "Spark Dance", "E", 3, "dash", "Sparks fly from every step.", {} },
	{ "forge_linked", "Linked Strikes", "R", 4, "strike", "Every blow sets up the next, nine in a row.", { hits = 9, power = 0.85 } },
	{ "masterwork", "Masterwork", "G", 5, "smite", "One perfect blow, like the last strike that finishes a masterwork.", { power = 1.4, expose = true, duration = 6 } },
	{ "ember_guard", "Ember Guard", "T", 4, "ward", "Hot steel skin for a while.", {} },
	{ "anvil_ring", "Anvil Ring", "E", 2, "shockwave", "Strike the ground like an anvil; it rings.", { radius = 10 } },
})
art("knife_dance", "Knife Dance", { "assassin" }, "physical", {
	{ "first_knife", "First Knife", "Q", 1, "projectile", "One knife, from nowhere.", { speed = 200 } },
	{ "knife_ring", "Ring of Knives", "R", 2, "nova", "Knives fly out in every direction.", {} },
	{ "hanging_knives", "Hanging Knives", "T", 3, "orbit", "Knives hang in the air round you, turning.", { radius = 7, duration = 6 } },
	{ "knife_rows", "Hanging Rows", "R", 4, "barrage", "Rows of knives in the air, thrown one row after another.", { count = 10 } },
	{ "knife_rain", "Knife Rain", "E", 4, "rain", "Throw them up. They come down all over.", { radius = 12 } },
	{ "thousand_knives", "A Thousand Knives", "G", 5, "barrage", "The air fills with knives, and then they fly.", { count = 22, keyHit = 0.82 } },
	{ "knife_step", "Knife Step", "E", 2, "blink", "Step to where your knife landed.", { radius = 4, power = 0.6 } },
	{ "quiet_knives", "Quiet Knives", "Q", 4, "volley", "Five knives nobody hears.", { count = 5 } },
})
art("sky_archery", "Sky Archery", { "ranger" }, "holy", {
	{ "light_arrow", "Thin Light Arrow", "Q", 1, "needle", "An arrow of light, thin and straight." },
	{ "arrow_rows", "Arrow Rows", "R", 2, "barrage", "Arrows of light in rows.", { count = 6 } },
	{ "sky_mark", "Sky Mark", "T", 3, "curse", "Mark a spot. Arrows of light keep finding it.", { expose = true } },
	{ "through_arrow", "Through-Arrow", "E", 3, "piercer", "An arrow that goes through all of them." },
	{ "sky_volley", "Sky Volley", "R", 4, "rain", "A volley of light falls from the sky.", { radius = 15 } },
	{ "dawn_arrow", "Arrow of the Dawn", "G", 5, "barrage", "Twenty arrows of morning light, row on row.", { count = 20 } },
	{ "light_step", "Step Into Light", "E", 2, "blink", "Become light for a step.", { radius = 4, power = 0.5 } },
	{ "light_aura", "Archer of Light", "T", 4, "aura", "Every arrow becomes light.", {} },
})
art("mending_arts", "Mending Arts", { "healer" }, "life", {
	{ "quick_mend", "Quick Mend", "Q", 1, "motes", "A quick heal for everyone close.", { radius = 12 } },
	{ "mending_beam", "Mending Line", "R", 2, "needle", "A thin line of green light. Friends it touches heal.", { heals = true, healMul = 0.4 } },
	{ "shared_hurt", "Shared Hurt", "T", 3, "ward", "Take some of everyone's hurt onto yourself.", { allies = true } },
	{ "green_rings", "Green Rings", "E", 3, "nova", "Rings of green light heal as they pass.", { heals = true, healMul = 0.5 } },
	{ "full_mend", "Full Mend", "R", 4, "cleanse", "Mend everything, wash away every curse.", {} },
	{ "second_life", "Second Life", "G", 5, "cleanse", "A light that lifts the fallen back to their feet.", { radius = 30, revive = true, healMul = 1.3 } },
	{ "mend_step", "Mending Step", "E", 2, "blink", "Step to a friend and heal them.", { heals = true, healMul = 0.3, radius = 5, power = 0.3 } },
	{ "steady_heart", "Steady Heart", "Q", 4, "renew", "A quiet heal that lasts.", { radius = 16 } },
})

return { groups = groups, sets = sets }
