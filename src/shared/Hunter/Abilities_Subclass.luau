--[[
	SUBCLASS MOVES AND THE CLASS UPGRADES' MOVES (BitLeveling, ORIGINAL game content). Merged
	into Hunter/Abilities (rows in its own form: { id, name, slot, tier, shape, desc, extras }),
	through the same formula as every other move.

	Each of the eighteen subclasses (Hunter/Subclasses) has:
	  - SIX moves of its own (Q E R T G and a second R), open once the subclass is charted
	    (ab.subclass; the server's trait set says "@sub_<id>")
	  - FOUR more with the S+ upgrade (upTier = 1) and FOUR with the SS+ (upTier = 2): the class
	    upgrades' "whole new moveset", far bigger, some of them city-sized (the cataclysm shape:
	    a blow on a whole district, marked on the ground seconds before it lands)
	The SSS+ upgrade's moves (the Monarchs') are in Hunter/Abilities_Monarchs.

	Ids are "sc_<subclass>_<slug>". Ideas and feel from many stories of sword and sorcery; every
	name, look and number here is this game's own.
]]

local Sub = require(script.Parent:WaitForChild("Subclasses"))

local sets = {}
local groups = {}
local function moves(subId: string, rows: { any })
	local s = Sub.byId[subId]
	assert(s, "no subclass " .. subId)
	local out = {}
	for _, r in rows do
		table.insert(out, { "sc_" .. subId .. "_" .. r[1], r[2], r[3], r[4], r[5], r[6], r[7] or {} })
	end
	table.insert(sets, { base = { class = s.class, group = "sub_" .. subId, subclass = subId, subName = s.name, element = s.element }, rows = out })
	table.insert(groups, { id = "sub_" .. subId, name = s.name, kind = "subclass", subclass = subId })
end
local U1, U2 = { upTier = 1 }, { upTier = 2 }
local function up(t: number, ex: any?): any
	local o = table.clone(ex or {})
	o.upTier = t
	return o
end
local _ = U1
local _2 = U2

-- ══ FIGHTER ══════════════════════════════════════════════════════════════════
moves("blade_master", {
	{ "first_light", "First Light Draw", "Q", 1, "slash", "Draw and cut in one clean line.", { power = 1.15, range = 14 } },
	{ "flowing_step", "Flowing Step", "E", 2, "dash", "Glide through the front rank, cutting as you pass.", { width = 6 } },
	{ "hundred_cuts", "Blur of Cuts", "R", 2, "strike", "Cuts so fast they blur into one sound.", { hits = 7, power = 1.1 } },
	{ "steel_mind", "Steel Mind", "T", 3, "aura", "Calm your breath. Your cuts land harder for a while.", { duration = 9 } },
	{ "moon_splitter", "Moon Splitter", "G", 3, "wave", "One huge cut that runs down the whole street.", { size = 1.5, width = 7, power = 1.3 } },
	{ "crossing_edges", "Crossing Edges", "R", 4, "cone", "Two cuts that cross in an X in front of you.", { power = 1.2, stun = 0.3 } },
	{ "sky_rending", "Sky-Rending Draw", "Q", 4, "wave", "A draw so fast the air splits along its line.", up(1, { range = 50, width = 4, power = 1.25 }) },
	{ "petal_storm", "Petal Storm Steps", "E", 4, "dash", "Seven steps, seven cuts, and you're behind them.", up(1, { range = 34, width = 7, power = 1.3 }) },
	{ "edge_lattice", "Edge Lattice", "R", 4, "field", "The air fills with standing cuts. Walk into it and bleed mana.", up(1, { radius = 13, duration = 5 }) },
	{ "saint_verdict", "Saint's Verdict", "G", 4, "smite", "One cut from far above lands on the biggest foe.", up(1, { power = 1.6, radius = 10, stun = 1 }) },
	{ "thousandfold", "Thousandfold Line", "E", 5, "lance", "A cut that keeps going long after the blade stops.", up(2, { range = 90, width = 5, power = 1.4 }) },
	{ "sword_rain", "Rain of Edges", "R", 5, "rain", "Blades of light fall like rain on the area.", up(2, { radius = 18, power = 1.3 }) },
	{ "perfect_guard", "Perfect Guard", "T", 5, "ward", "Every blow meets your blade first.", up(2, { duration = 7, guardMul = 1.3 }) },
	{ "district_cleave", "District Cleave", "G", 5, "cataclysm", "Raise the blade. A line of light marks the district. Then it falls.", up(2, { power = 1.5, size = 1.2 }) },
})
moves("iron_breaker", {
	{ "rivet_punch", "Rivet Punch", "Q", 1, "strike", "Two blows like a hammer driving rivets.", { hits = 2, power = 1.25 } },
	{ "ram_charge", "Ram Charge", "E", 2, "dash", "Charge shoulder first. Anything in the way is knocked flat.", { knock = 50, power = 1.1 } },
	{ "anvil_drop", "Anvil Stomp", "R", 2, "shockwave", "Drop your weight on the ground and the street jumps.", { stun = 0.5, element = "earth" } },
	{ "forged_skin", "Forged Skin", "T", 3, "ward", "Your skin goes hard as cooling iron.", { duration = 7, guardMul = 1.2 } },
	{ "breaker_blow", "Breaker Blow", "G", 3, "smite", "One blow that breaks armour, guards and walls.", { power = 1.5, expose = true, duration = 6 } },
	{ "slag_wave", "Slag Wave", "R", 4, "wave", "Kick up a wave of hot slag across the front.", { element = "fire", burn = 0.06, power = 1.05 } },
	{ "molten_knuckle", "Molten Knuckle", "Q", 4, "strike", "Fists glowing like metal in the forge.", up(1, { hits = 4, power = 1.35, element = "fire" }) },
	{ "earthsplitter", "Iron Furrow", "E", 4, "spikes", "Stamp, and a crack runs out with iron spikes in it.", up(1, { range = 44, stun = 0.8 }) },
	{ "hammerfall", "Hammerfall", "R", 4, "meteor", "Leap high and come down like a falling hammer.", up(1, { power = 1.4, radius = 16, aerial = true }) },
	{ "anvil_oath", "Anvil Oath", "G", 4, "taunt", "Strike your chest. Every monster near comes to you and breaks on you.", up(1, { radius = 40, power = 1.2 }) },
	{ "forge_rush", "Forgeheart Rush", "E", 5, "leap", "Land like a meteor of iron.", up(2, { radius = 15, power = 1.4, stun = 1 }) },
	{ "quench", "Quenching Roar", "T", 5, "aura", "Steam rises off you. Everyone near hits harder.", up(2, { allies = true, radius = 30, duration = 10 }) },
	{ "crucible", "Crucible Field", "R", 5, "field", "The ground turns red-hot under the monsters.", up(2, { element = "fire", radius = 16, power = 1.3, burn = 0.08 }) },
	{ "worldbreaker", "Worldbreaker Fist", "G", 5, "cataclysm", "Lift your fist. The ground of the whole district glows. Then you punch it.", up(2, { element = "earth", power = 1.6, stun = 1.5 }) },
})
moves("wildheart", {
	{ "rake", "Wild Rake", "Q", 1, "strike", "Three raking blows like claws.", { hits = 3, power = 1.1 } },
	{ "pounce", "Wildheart Pounce", "E", 2, "leap", "Jump on them from far off.", { radius = 7, stun = 0.5 } },
	{ "maul", "Maul", "R", 2, "strike", "Grab and tear: five heavy blows.", { hits = 5, power = 1.15 } },
	{ "wild_blood", "Wild Blood", "T", 3, "haste", "Your heart pounds. Run and strike faster.", { duration = 8 } },
	{ "great_roar", "Great Roar", "G", 3, "taunt", "A roar that shakes the windows. Monsters freeze, then come.", { radius = 34, power = 0.9, slow = 0.5, slowFor = 3 } },
	{ "gore_rush", "Horn Rush", "R", 4, "dash", "Charge low and toss them over your head.", { launch = true, power = 1.15 } },
	{ "feral_frenzy", "Feral Frenzy", "Q", 4, "orbit", "Spin through them, claws out, for three long seconds.", up(1, { radius = 10, duration = 3 }) },
	{ "alpha_leap", "Alpha Leap", "E", 4, "leap", "A leap that lands like a falling bull.", up(1, { radius = 13, power = 1.3, stun = 0.8 }) },
	{ "spirit_pack", "Spirit Pack", "R", 4, "construct", "Three wolves of mana run out ahead of you.", up(1, { construct = { style = "wolfpack", speed = 24, reach = 7 }, duration = 10 }) },
	{ "champion_howl", "Champion's Howl", "G", 4, "aura", "Howl. Everyone near you fights like a pack.", up(1, { allies = true, radius = 32, duration = 12, buffMul = 1.3 }) },
	{ "stampede", "Stampede", "E", 5, "wave", "A line of mana beasts thunders down the street.", up(2, { range = 70, width = 10, power = 1.35, knock = 40 }) },
	{ "primal_hide", "Primal Hide", "T", 5, "ward", "A thick hide of mana. Blows slide off.", up(2, { duration = 8, heals = true, healMul = 0.6 }) },
	{ "rending_storm", "Rending Storm", "R", 5, "storm", "A storm of claw marks tears up the area.", up(2, { element = "wind", radius = 20 }) },
	{ "wild_hunt", "The Wild Hunt", "G", 5, "cataclysm", "Howl at the sky. A great hunt of mana beasts runs across the district.", up(2, { power = 1.5, knock = 35 }) },
})

-- ══ MAGE ═════════════════════════════════════════════════════════════════════
moves("arcanist", {
	{ "thread_bolt", "Thread Bolt", "Q", 1, "needle", "A thin line of mana, straight through.", { power = 1.05 } },
	{ "fold_space", "Folded Step", "E", 2, "blink", "Fold the space in front of you and step across.", { size = 1.2, radius = 6, power = 0.6 } },
	{ "five_lines", "Five Lines", "R", 2, "barrage", "Five circles behind you fire five beams at once.", { count = 5, power = 1.1 } },
	{ "glyph_wall", "Glyph Wall", "T", 3, "dome", "A wall of written mana stands round your team.", { duration = 6 } },
	{ "piercing_word", "Piercing Word", "G", 3, "piercer", "One word of mana that pierces everything in a line.", { power = 1.5 } },
	{ "orbit_script", "Orbiting Script", "R", 4, "orbit", "Lines of light circle you and cut what comes close.", { element = "mana", radius = 10, duration = 6 } },
	{ "seeker_lines", "Seeker Lines", "Q", 4, "barrage", "Eight thin beams, each finding its own monster.", up(1, { count = 8, power = 1.15 }) },
	{ "star_chart", "Star Chart Step", "E", 4, "blink", "Read the stars, step along their lines, and land in a ring of light.", up(1, { range = 40, radius = 9, power = 1.05 }) },
	{ "codex_lance", "Codex Lance", "R", 4, "needle", "A beam so long and thin you can barely see it. It never misses.", up(1, { range = 130, power = 1.4 }) },
	{ "great_formula", "The Great Formula", "G", 4, "barrage", "Twenty circles open in the sky. Twenty beams fall in layers.", up(1, { count = 20, arc = 0.6, power = 1.25, range = 85 }) },
	{ "null_seal", "Null Seal", "E", 5, "bind", "A circle of script locks a monster in place.", up(2, { stun = 2.4, weaken = true, duration = 6 }) },
	{ "prism_volley", "Prism Volley", "R", 5, "barrage", "Beams split through a prism and rain on everything ahead.", up(2, { count = 14, power = 1.35 }) },
	{ "ward_of_lines", "Ward of Lines", "T", 5, "dome", "A barrier of crossing lines. Nothing gets through it.", up(2, { duration = 8, guardMul = 1.3 }) },
	{ "starlit_judgement", "Starlit Judgement", "G", 5, "cataclysm", "A rune the size of the district lights the ground. Then the sky answers.", up(2, { power = 1.6 }) },
})
moves("tempest_weaver", {
	{ "spark_needle", "Spark Needle", "Q", 1, "chain", "A thin spark that jumps between monsters.", { chains = 2 } },
	{ "storm_step", "Storm Step", "E", 2, "blink", "Become lightning for a moment and land in a flash.", { radius = 7, power = 0.8 } },
	{ "thunder_fan", "Thunder Fan", "R", 2, "cone", "A fan of crackling bolts in front of you.", { stun = 0.3 } },
	{ "static_cloak", "Static Cloak", "T", 3, "ward", "Lightning crawls over you. Whatever hits you gets a shock.", { duration = 6 } },
	{ "lightning_court", "Lightning Court", "G", 3, "storm", "A storm settles over the area and strikes on its own.", { radius = 18, power = 1.2 } },
	{ "ball_lightning", "Rolling Thunderball", "R", 4, "projectile", "A slow ball of lightning that bursts on the crowd.", { splash = 10, speed = 50, power = 1.3 } },
	{ "forked_sky", "Forked Sky", "Q", 4, "chain", "One bolt splits into many.", up(1, { chains = 6, power = 1.25 }) },
	{ "thunder_dash", "Thunderline Dash", "E", 4, "dash", "Ride the lightning through the crowd.", up(1, { range = 36, stun = 0.6, power = 1.2 }) },
	{ "storm_eye", "Eye of the Storm", "R", 4, "implode", "The storm pulls everything into its eye, then strikes.", up(1, { radius = 15, power = 1.35 }) },
	{ "caller_spear", "Caller's Spear", "G", 4, "piercer", "A spear of lightning thrown from the clouds.", up(1, { power = 1.7, range = 120 }) },
	{ "nine_bolts", "Nine Bolts", "E", 5, "barrage", "Nine bolts fall in a fan in front of you.", up(2, { count = 9, power = 1.3 }) },
	{ "conductor", "The Conductor", "T", 5, "aura", "Lightning answers you faster. Everyone near you strikes harder.", up(2, { allies = true, radius = 28, duration = 10 }) },
	{ "thunderhead", "Thunderhead", "R", 5, "storm", "A black cloud over the area that strikes and strikes.", up(2, { radius = 24, power = 1.4 }) },
	{ "sky_falls", "The Sky Falls", "G", 5, "cataclysm", "The clouds over the district go black and drop their lightning all at once.", up(2, { power = 1.55, stun = 1.2 }) },
})
moves("emberwright", {
	{ "ember_dart", "Ember Dart", "Q", 1, "projectile", "A hot little dart of fire.", { burn = 0.05 } },
	{ "flame_skate", "Flame Skate", "E", 2, "dash", "Skate on a trail of fire that keeps burning.", { burn = 0.05 } },
	{ "forge_bloom", "Forge Bloom", "R", 2, "nova", "Fire opens around you like a flower.", { burn = 0.05 } },
	{ "heat_shield", "Heat Shield", "T", 3, "ward", "A shell of hot air turns blows aside.", { duration = 6 } },
	{ "kiln", "The Kiln", "G", 3, "field", "Turn the ground into an oven.", { radius = 14, burn = 0.08, power = 1.2 } },
	{ "slag_spit", "Slag Spit", "R", 4, "volley", "Spit three globs of molten stone.", { count = 3, splash = 6 } },
	{ "spark_shower", "Spark Shower", "Q", 4, "barrage", "A shower of sparks like a smith's hammer.", up(1, { count = 8, burn = 0.05 }) },
	{ "ember_wings", "Ember Wings", "E", 4, "leap", "Wings of fire carry you over them, then you land.", up(1, { radius = 12, burn = 0.07, power = 1.2 }) },
	{ "crimson_pillar", "Crimson Pillar", "R", 4, "pillar", "A tower of red fire bursts up where you point.", up(1, { radius = 11, power = 1.45, launch = true }) },
	{ "artisans_sun", "Artisan's Sun", "G", 4, "meteor", "Forge a small sun in your hands and throw it.", up(1, { radius = 18, power = 1.6, burn = 0.1 }) },
	{ "fire_lines", "Lines of Fire", "E", 5, "barrage", "Twelve thin lines of fire from circles at your back.", up(2, { count = 12, power = 1.3 }) },
	{ "furnace_heart", "Furnace Heart", "T", 5, "aura", "Your heart burns hot. Every spell burns harder.", up(2, { duration = 10, buffMul = 1.3 }) },
	{ "firestorm", "Firestorm", "R", 5, "storm", "Burning wind tears round the area.", up(2, { radius = 22, burn = 0.08 }) },
	{ "red_dawn", "Red Dawn", "G", 5, "cataclysm", "The district glows red, like the sky before a storm. Then it all catches.", up(2, { power = 1.6, burn = 0.12 }) },
})

-- ══ ASSASSIN ═════════════════════════════════════════════════════════════════
moves("phantom", {
	{ "ghost_cut", "Unheard Cut", "Q", 1, "strike", "A cut from nowhere.", { hits = 2, power = 1.2 } },
	{ "vanish_step", "Vanish Step", "E", 2, "blink", "Gone. Behind them.", { radius = 5, power = 0.7 } },
	{ "hush", "Hush", "R", 2, "curse", "Steal the sound around a monster. It stumbles, lost.", { weaken = true, slow = 0.6, slowFor = 3 } },
	{ "veil", "Veil", "T", 3, "ward", "Wrap yourself in quiet. Blows go through the empty air.", { duration = 5, guardMul = 1.2 } },
	{ "unseen_hour", "The Unseen Hour", "G", 3, "dash", "Pass through every monster on the street, then turn.", { range = 40, width = 8, power = 1.4 } },
	{ "silent_fan", "Silent Fan", "R", 4, "volley", "Five knives you never hear thrown.", { count = 5 } },
	{ "after_image", "After Image", "Q", 4, "strike", "Your shadowless double cuts with you.", up(1, { hits = 6, power = 1.3 }) },
	{ "veil_walk", "Veil Walk", "E", 4, "blink", "Step through the veil and come out far away.", up(1, { range = 40, radius = 9, power = 1.1 }) },
	{ "quiet_ring", "Ring of Quiet", "R", 4, "nova", "Everything near you goes silent, then falls.", up(1, { radius = 16, power = 1.35, stun = 0.6 }) },
	{ "walker_mark", "Walker's Mark", "G", 4, "smite", "Mark one monster. Every cut after it hits harder.", up(1, { power = 1.5, expose = true, duration = 8 }) },
	{ "hundred_steps", "Hundred Steps", "E", 5, "dash", "A hundred steps in a blink, a cut on every one.", up(2, { range = 46, width = 10, power = 1.45 }) },
	{ "hushed_field", "Hushed Field", "R", 5, "field", "A silent fog where monsters cannot find you.", up(2, { radius = 16, weaken = true }) },
	{ "fade_ward", "Fade", "T", 5, "ward", "You fade almost all the way out.", up(2, { duration = 6, guardMul = 1.4 }) },
	{ "the_long_hush", "The Long Hush", "G", 5, "cataclysm", "The district goes quiet. Every monster in it is cut at once.", up(2, { power = 1.5, delay = 2.5 }) },
})
moves("venom_dancer", {
	{ "sting", "Sting", "Q", 1, "projectile", "A quick dart dipped in venom.", { burn = 0.06 } },
	{ "dancing_cut", "Dancing Cut", "E", 2, "dash", "Spin through them and leave poison in every cut.", { burn = 0.05 } },
	{ "venom_bloom", "Venom Bloom", "R", 2, "field", "A green cloud opens where you point.", { radius = 11, burn = 0.05 } },
	{ "light_feet", "Dancer's Feet", "T", 3, "haste", "Your steps barely touch the ground.", { duration = 7 } },
	{ "wilting_waltz", "Wilting Waltz", "G", 3, "orbit", "Dance in a circle of poison blades.", { radius = 12, duration = 4, burn = 0.06 } },
	{ "fang_volley", "Needle Volley", "R", 4, "volley", "Six poisoned needles in a fan.", { count = 6, burn = 0.04 } },
	{ "viper_coil", "Viper Coil", "Q", 4, "strike", "Coil round a monster and bite four times.", up(1, { hits = 4, burn = 0.06, power = 1.25 }) },
	{ "serpent_line", "Serpent Line", "E", 4, "wave", "A snake of venom slides down the street.", up(1, { range = 50, burn = 0.06 }) },
	{ "rot_garden", "Rot Garden", "R", 4, "field", "Poison flowers bloom across the ground.", up(1, { radius = 16, burn = 0.07, weaken = true }) },
	{ "saints_kiss", "Viper Saint's Kiss", "G", 4, "smite", "One cut, and the venom stops its heart of mana.", up(1, { power = 1.6, burn = 0.1, stun = 0.8 }) },
	{ "venom_rain", "Green Rain", "E", 5, "rain", "Green rain that eats through armour.", up(2, { radius = 18, expose = true }) },
	{ "mantle", "Venom Mantle", "T", 5, "aura", "Venom coats every weapon near you.", up(2, { allies = true, radius = 26, duration = 10 }) },
	{ "dance_of_ruin", "Dance of Ruin", "R", 5, "orbit", "A long dance of poison through the crowd.", up(2, { radius = 15, duration = 5, burn = 0.08 }) },
	{ "green_tide", "The Green Tide", "G", 5, "cataclysm", "A green mist rolls over the district. Nothing in it is well.", up(2, { power = 1.4, burn = 0.12, weaken = true }) },
})
moves("rimeblade", {
	{ "chill_cut", "Chill Cut", "Q", 1, "slash", "A cold cut that slows them.", { slow = 0.7, slowFor = 2 } },
	{ "ice_glide", "Ice Glide", "E", 2, "dash", "Slide on a line of ice right through them.", { slow = 0.6, slowFor = 2 } },
	{ "frost_knives", "Frost Knives", "R", 2, "volley", "Three knives of ice, thrown flat." },
	{ "cold_shell", "Cold Shell", "T", 3, "ward", "A thin shell of ice over your skin.", { duration = 6 } },
	{ "shatter", "Shatter", "G", 3, "nova", "Everything frozen near you breaks apart.", { radius = 14, power = 1.35, stun = 0.5 } },
	{ "rime_trap", "Rime Trap", "R", 4, "bind", "Ice grows up round a monster and holds it.", { stun = 1.8 } },
	{ "reaper_frost", "Reaper's Frost", "Q", 4, "cone", "A sweep of cold that freezes the front.", up(1, { stun = 0.8, power = 1.25 }) },
	{ "mirror_ice", "Mirror Ice", "E", 4, "blink", "Step into the ice and out of another piece of it.", up(1, { range = 36, radius = 8, slow = 0.5 }) },
	{ "glacier_lances", "Glacier Lances", "R", 4, "spikes", "A line of ice spears bursts out of the street.", up(1, { range = 48, stun = 1, power = 1.3 }) },
	{ "white_silence", "White Silence", "G", 4, "implode", "The cold pulls them together and freezes them as one.", up(1, { radius = 17, stun = 1.6, power = 1.4 }) },
	{ "winter_steps", "Winter Steps", "E", 5, "dash", "Every step freezes the ground behind you.", up(2, { range = 44, stun = 1, power = 1.35 }) },
	{ "snowfall", "Snowfall", "R", 5, "rain", "Snow that cuts.", up(2, { radius = 20, slow = 0.4, slowFor = 3 }) },
	{ "rime_ward", "Rime Ward", "T", 5, "dome", "A dome of ice over your team.", up(2, { duration = 7 }) },
	{ "pale_winter", "The Long Freeze", "G", 5, "cataclysm", "Frost spreads across the district in a great white ring. Then it freezes solid.", up(2, { power = 1.45, stun = 2.2 }) },
})

-- ══ TANKER ═══════════════════════════════════════════════════════════════════
moves("sentinel", {
	{ "stone_jab", "Stone Jab", "Q", 1, "strike", "A short blow with a fist of stone.", { hits = 2, power = 1.1 } },
	{ "landslide_step", "Landslide Step", "E", 2, "dash", "Push forward like a sliding hill.", { knock = 40 } },
	{ "stone_pillars", "Stone Pillars", "R", 2, "spikes", "Pillars burst out of the ground in a line.", { stun = 0.6 } },
	{ "bedrock", "Bedrock", "T", 3, "ward", "Root yourself. Nothing moves you.", { duration = 8, guardMul = 1.25 } },
	{ "stone_wall", "Stone Wall", "G", 3, "wall", "Raise a wall of stone that crushes what's in front.", { duration = 8, power = 1.1 } },
	{ "quake", "Sentinel Quake", "R", 4, "shockwave", "The ground rolls like a wave.", { stun = 0.8 } },
	{ "warden_fist", "Warden's Fist", "Q", 4, "smite", "A fist of stone rises under a monster.", up(1, { radius = 7, launch = true, power = 1.3 }) },
	{ "rockslide", "Warden's Rockslide", "E", 4, "wave", "A slide of rocks down the street.", up(1, { range = 46, width = 9, power = 1.25, knock = 30 }) },
	{ "stone_court", "Stone Court", "R", 4, "construct", "A stone guardian stands up out of the street.", up(1, { construct = { style = "golem", speed = 12, reach = 9 }, duration = 12 }) },
	{ "mountain_stance", "Mountain Stance", "G", 4, "taunt", "Become the mountain. Everything comes at you and breaks.", up(1, { radius = 42, power = 1.2 }) },
	{ "cliff_rise", "Cliff Rise", "E", 5, "eruption", "A cliff shoots up under them and throws them high.", up(2, { radius = 15, power = 1.4 }) },
	{ "living_stone", "Living Stone", "T", 5, "dome", "Stone skin for your whole team.", up(2, { duration = 8, guardMul = 1.3 }) },
	{ "avalanche", "Avalanche", "R", 5, "meteor", "Bring down a hill on them.", up(2, { radius = 20, power = 1.45, stun = 1 }) },
	{ "mountain_falls", "When the Mountain Falls", "G", 5, "cataclysm", "The district shakes. Stone rises everywhere, then crashes down.", up(2, { element = "earth", power = 1.5, stun = 1.8 }) },
})
moves("bulwark", {
	{ "shield_tap", "Shield Tap", "Q", 1, "slash", "A short push with the shield's edge.", { knock = 20 } },
	{ "bulwark_rush", "Bulwark Rush", "E", 2, "dash", "Charge with the shield up.", { guards = true, duration = 2 } },
	{ "light_wall", "Wall of Light", "R", 2, "wall", "A wall of gold light that burns.", { duration = 5 } },
	{ "sanctuary_shield", "Sanctuary Shield", "T", 3, "dome", "A dome of gold over everyone near.", { duration = 6 } },
	{ "judgement_bash", "Judgement Bash", "G", 3, "shockwave", "Slam the shield down. Light bursts out.", { stun = 0.8, power = 1.35 } },
	{ "hold_the_line", "Rampart Call", "R", 4, "taunt", "Call them all. Stand firm.", { radius = 30, allies = true } },
	{ "bastion_strike", "Bastion Strike", "Q", 4, "smite", "Drop the shield's edge on one monster from above.", up(1, { power = 1.4, stun = 0.6 }) },
	{ "gate_of_light", "Gate of Light", "E", 4, "wall", "A gate of light slams shut in front of you.", up(1, { duration = 8, radius = 12, power = 1.2 }) },
	{ "aegis_ring", "Aegis Ring", "R", 4, "nova", "A ring of shields bursts out around you.", up(1, { radius = 16, knock = 35, power = 1.3 }) },
	{ "great_bastion", "The Great Bastion", "G", 4, "dome", "A huge gold dome. Everyone under it is safe.", up(1, { radius = 30, duration = 10 }) },
	{ "rampart_march", "Rampart March", "E", 5, "dash", "March forward behind a wall of light.", up(2, { width = 10, power = 1.3, guards = true, duration = 3 }) },
	{ "unbroken_wall", "The Unbroken Wall", "T", 5, "ward", "For a while, nothing breaks you.", up(2, { duration = 9, guardMul = 1.5 }) },
	{ "lightfall", "Lightfall", "R", 5, "rain", "Gold light falls like rain.", up(2, { radius = 18, heals = true, healMul = 0.5 }) },
	{ "last_bastion", "The Last Shield", "G", 5, "cataclysm", "A gold shield the size of the district comes down on every monster in it.", up(2, { power = 1.4, heals = true, healMul = 0.6 }) },
})
moves("tidewall", {
	{ "tide_slap", "Tide Slap", "Q", 1, "slash", "A slap of water off your shield.", { knock = 18 } },
	{ "surf", "Surf", "E", 2, "dash", "Ride a wave forward.", { knock = 30 } },
	{ "undertow", "Undertow", "R", 2, "implode", "Water pulls them in close.", { radius = 11 } },
	{ "water_skin", "Water Skin", "T", 3, "ward", "Blows sink into water and lose their force.", { duration = 6, heals = true, healMul = 0.4 } },
	{ "breaker_wave", "Breaker Wave", "G", 3, "wave", "A wave crashes down the street.", { range = 50, width = 10, knock = 40 } },
	{ "water_orb", "Water Orb", "R", 4, "dome", "An orb of water closes round your team.", { duration = 6 } },
	{ "riptide", "Riptide", "Q", 4, "cone", "A sideways rush of water that drags them.", up(1, { pull = true, power = 1.25 }) },
	{ "tidal_leap", "Tidal Leap", "E", 4, "leap", "Ride a wave up and crash down.", up(1, { radius = 13, power = 1.25, knock = 30 }) },
	{ "whirlpool", "Whirlpool", "R", 4, "field", "A whirlpool on dry ground.", up(1, { radius = 15, slow = 0.5, slowFor = 2 }) },
	{ "tide_guardian", "Tide Guardian", "G", 4, "taunt", "Stand in a pillar of water. They all come, and they all slow.", up(1, { radius = 40, slow = 0.5, slowFor = 4 }) },
	{ "deep_current", "Deep Current", "E", 5, "wave", "A deep, heavy current runs out ahead.", up(2, { range = 70, width = 12, power = 1.35, knock = 45 }) },
	{ "half_dome", "Deepwater Dome", "T", 5, "dome", "A half-dome of deep water. Blows fade in it.", up(2, { duration = 8, guardMul = 1.4, heals = true, healMul = 0.5 }) },
	{ "maelstrom_wall", "Maelstrom Wall", "R", 5, "wall", "A spinning wall of water.", up(2, { duration = 8, power = 1.35 }) },
	{ "high_water", "High Water", "G", 5, "cataclysm", "The district floods with mana, knee-high, then chest-high. Then the wave breaks.", up(2, { power = 1.45, knock = 50 }) },
})

-- ══ RANGER ═══════════════════════════════════════════════════════════════════
moves("marksman", {
	{ "true_shot", "True Shot", "Q", 1, "projectile", "One careful arrow.", { power = 1.2 } },
	{ "step_and_shoot", "Step and Shoot", "E", 2, "dash", "Jump back and shoot whatever follows.", { back = true } },
	{ "split_arrow", "Fourfold Arrow", "R", 2, "volley", "One arrow that splits into four.", { count = 4 } },
	{ "eagle_focus", "Still Breath", "T", 3, "aura", "Breathe out. Everything slows. Your arrows hit harder.", { duration = 8 } },
	{ "long_mile", "The Long Mile", "G", 3, "needle", "An arrow that flies further than you can see.", { range = 140, power = 1.5 } },
	{ "pin_down", "Pin Down", "R", 4, "bind", "Arrows pin a monster's shadow to the ground.", { stun = 1.4, range = 70 } },
	{ "star_arrow", "Star Arrow", "Q", 4, "lance", "An arrow that leaves a line of light.", up(1, { range = 90, power = 1.35 }) },
	{ "skyline_shot", "Skyline Shot", "E", 4, "dash", "Leap back off the wall and fire three.", up(1, { back = true, power = 1.35 }) },
	{ "arrow_rain", "Archer's Rain", "R", 4, "rain", "A rain of arrows on the area.", up(1, { radius = 17 }) },
	{ "heaven_piercer", "Heaven Piercer", "G", 4, "piercer", "A shot that goes through every monster in a line.", up(1, { range = 140, power = 1.7 }) },
	{ "horizon_line", "Horizon Line", "E", 5, "barrage", "Twelve arrows fly out in a perfect line.", up(2, { count = 12, power = 1.3 }) },
	{ "eye_of_horizon", "Eye of the Horizon", "T", 5, "aura", "You see everything. Every arrow finds its mark.", up(2, { duration = 12, buffMul = 1.4 }) },
	{ "meteor_shot", "Meteor Shot", "R", 5, "meteor", "Shoot straight up. It comes down like a meteor.", up(2, { radius = 18, power = 1.45 }) },
	{ "thousand_arrows", "A Thousand Arrows", "G", 5, "cataclysm", "Shoot into the sky. A thousand arrows come down across the district.", up(2, { power = 1.5 }) },
})
moves("pathfinder", {
	{ "gust_arrow", "Gust Arrow", "Q", 1, "projectile", "An arrow riding a gust.", { knock = 20 } },
	{ "wind_leap", "Wind Leap", "E", 2, "leap", "The wind throws you where you want.", { radius = 6 } },
	{ "snare_line", "Snare Line", "R", 2, "wall", "A line of wind snares that holds them.", { slow = 0.5, slowFor = 3 } },
	{ "tailwind", "Strider's Tailwind", "T", 3, "haste", "The wind is at your back. Everyone runs faster.", { allies = true, radius = 24, duration = 8 } },
	{ "cyclone", "Standing Cyclone", "G", 3, "storm", "A cyclone that spins in place.", { radius = 16 } },
	{ "crosswind", "Crosswind", "R", 4, "cone", "A sideways wind that throws them off their feet.", { launch = true } },
	{ "strider_volley", "Strider's Volley", "Q", 4, "volley", "Shoot five arrows while you run.", up(1, { count = 5, power = 1.25 }) },
	{ "sky_step", "Wind Stair", "E", 4, "blink", "Step on the wind itself.", up(1, { range = 38, radius = 7 }) },
	{ "gale_trap", "Gale Trap", "R", 4, "implode", "A trap of wind pulls them in, then throws them up.", up(1, { radius = 15, launch = true }) },
	{ "storm_kite", "Storm Kite", "G", 4, "construct", "A great hawk of wind hunts over the area.", up(1, { construct = { style = "hawk", speed = 30, reach = 9 }, duration = 12 }) },
	{ "sky_road", "The Sky Road", "E", 5, "dash", "Run up the wind and across the street.", up(2, { range = 50, power = 1.3 }) },
	{ "wind_shelter", "Wind Shelter", "T", 5, "dome", "A wall of turning wind keeps blows off your team.", up(2, { duration = 7 }) },
	{ "tempest_arrows", "Tempest Arrows", "R", 5, "storm", "Arrows ride a storm and fall everywhere.", up(2, { radius = 22 }) },
	{ "endless_gale", "The Endless Gale", "G", 5, "cataclysm", "A wall of wind gathers at the district's edge, then sweeps it clean.", up(2, { power = 1.45, knock = 60 }) },
})
moves("beastcaller", {
	{ "whistle_hawk", "Whistle Hawk", "Q", 1, "construct", "Whistle, and a hawk of mana dives for you.", { construct = { style = "hawk", speed = 26, reach = 8 }, duration = 6, power = 0.8 } },
	{ "pack_run", "Pack Run", "E", 2, "dash", "Run with your beasts through the crowd.", { width = 7 } },
	{ "call_wolf", "Call the Wolf", "R", 2, "construct", "A wolf of mana fights beside you.", { construct = { style = "wolf", speed = 22, reach = 7 }, duration = 10 } },
	{ "bond", "Bond of Mana", "T", 3, "renew", "Your summons and your team heal together.", { duration = 6 } },
	{ "beast_banner", "Beast Banner", "G", 3, "legion", "Three beasts of mana answer your horn.", { army = 3, construct = { style = "wolf", speed = 22, reach = 7 } } },
	{ "knight_call", "Knight Call", "R", 4, "construct", "A knight of mana stands in front of you.", { construct = { style = "knight", speed = 16, reach = 8 }, duration = 12 } },
	{ "summon_mount", "Summon Mount", "T", 4, "haste", "A great beast of mana to ride. Much faster on its back.", up(1, { mount = "stag", duration = 60, buffMul = 1 }) },
	{ "hawk_flight", "Hawk Flight", "Q", 4, "legion", "Three hawks of mana dive on the crowd.", up(1, { army = 3, construct = { style = "hawk", speed = 30, reach = 8 }, duration = 9 }) },
	{ "host_horn", "Host Horn", "R", 4, "legion", "Blow the horn. Four knights of mana march out.", up(1, { army = 4, construct = { style = "knight", speed = 18, reach = 8 } }) },
	{ "great_stag", "The Great Stag", "G", 4, "construct", "A stag of mana as big as a bus charges through them.", up(1, { construct = { style = "titan", speed = 22, reach = 12 }, duration = 14, power = 1.5 }) },
	{ "legion_charge", "Legion Charge", "E", 5, "wave", "Your whole host charges down the street.", up(2, { range = 60, width = 12, power = 1.35, knock = 40 }) },
	{ "legion_banner", "Legion Banner", "T", 5, "aura", "Your host and your team fight harder under your banner.", up(2, { allies = true, radius = 34, duration = 12 }) },
	{ "war_pack", "War Pack", "R", 5, "legion", "Five wolves of mana run the area down.", up(2, { army = 5, construct = { style = "wolfpack", speed = 24, reach = 7 } }) },
	{ "the_host_marches", "The Host Marches", "G", 5, "legion", "Eight knights and beasts of mana march with you.", up(2, { army = 8, construct = { style = "horde", speed = 20, reach = 8 }, duration = 16, power = 1.2 }) },
})

-- ══ HEALER ═══════════════════════════════════════════════════════════════════
moves("lifebinder", {
	{ "seed_shot", "Seed Shot", "Q", 1, "projectile", "A seed of light that bursts into green.", { heals = true, healMul = 0.3 } },
	{ "vine_step", "Vine Step", "E", 2, "blink", "Vines carry you to a friend.", { radius = 8, heals = true, healMul = 0.4, power = 0.5 } },
	{ "thorn_bed", "Thorn Bed", "R", 2, "field", "Thorns grow up under the monsters.", { radius = 11, slow = 0.6, slowFor = 2 } },
	{ "green_mend", "Green Mend", "T", 3, "renew", "Healing that keeps growing.", { duration = 8 } },
	{ "great_bloom", "Great Bloom", "G", 3, "motes", "A huge flower of light opens over your team.", { radius = 26, healMul = 1.3 } },
	{ "root_bind", "Root Bind", "R", 4, "bind", "Roots climb a monster and hold it still.", { element = "earth", stun = 1.8 } },
	{ "bloom_burst", "Bloom Burst", "Q", 4, "nova", "Flowers burst out around you and heal everyone near.", up(1, { radius = 16, heals = true, healMul = 0.6 }) },
	{ "saint_steps", "Saint's Steps", "E", 4, "dash", "Flowers grow where you run. Friends heal as you pass.", up(1, { heals = true, healMul = 0.5 }) },
	{ "living_grove", "Living Grove", "R", 4, "construct", "A guardian of the grove stands up to fight and heal.", up(1, { construct = { style = "warden", speed = 12, reach = 8 }, duration = 14, heals = true, healMul = 0.5 }) },
	{ "second_spring", "Spring Comes Again", "G", 4, "cleanse", "Spring comes back. Everyone stands up and breathes.", up(1, { radius = 34, revive = true, healMul = 1.4 }) },
	{ "grove_road", "Grove Road", "E", 5, "wave", "A road of flowers runs out. Friends heal, monsters choke.", up(2, { range = 60, heals = true, healMul = 0.5 }) },
	{ "evergreen", "Evergreen", "T", 5, "renew", "Healing that doesn't stop for a long time.", up(2, { duration = 14, radius = 28 }) },
	{ "garden_wall", "Garden Wall", "R", 5, "wall", "A wall of thick vines.", up(2, { duration = 9, slow = 0.4, slowFor = 3 }) },
	{ "world_bloom", "The World in Bloom", "G", 5, "cataclysm", "The whole district blooms. Friends heal, monsters are held in vines.", up(2, { power = 1.2, heals = true, healMul = 1, stun = 1.5 }) },
})
moves("exorcist", {
	{ "holy_needle", "Holy Needle", "Q", 1, "needle", "A thin ray of light.", { power = 1.05 } },
	{ "dawn_step", "Dawn Step", "E", 2, "blink", "Step through light.", { radius = 6, power = 0.7 } },
	{ "sunbeam", "Sunbeam", "R", 2, "pillar", "A column of sunlight falls where you point.", { radius = 8 } },
	{ "blessing", "Dawn Blessing", "T", 3, "aura", "Everyone near you hits harder.", { allies = true, radius = 24, duration = 8 } },
	{ "exorcism", "Exorcism", "G", 3, "bind", "Chains of light bind a monster and burn it.", { power = 1.3, stun = 2 } },
	{ "radiant_lances", "Radiant Lances", "R", 4, "barrage", "Six lances of light fall in layers.", { count = 6 } },
	{ "dawn_ray", "Dawn Ray", "Q", 4, "needle", "A ray of morning that goes very far.", up(1, { range = 120, power = 1.3 }) },
	{ "halo_step", "Halo Step", "E", 4, "blink", "A halo flashes, and you're there.", up(1, { range = 38, radius = 9, heals = true, healMul = 0.4 }) },
	{ "sanctum_field", "Sanctum Field", "R", 4, "field", "Holy ground that burns monsters and heals friends.", up(1, { radius = 16, heals = true, healMul = 0.5 }) },
	{ "saints_judgement", "Dawn Saint's Judgement", "G", 4, "barrage", "Sixteen beams of light fall in rings.", up(1, { count = 16, power = 1.3, arc = 0.6 }) },
	{ "radiant_chains", "Radiant Chains", "E", 5, "bind", "Chains of light spiral up and hold it fast.", up(2, { stun = 2.6, expose = true, duration = 6 }) },
	{ "sun_ward", "Sun Ward", "T", 5, "dome", "A dome of morning light.", up(2, { duration = 8, heals = true, healMul = 0.5 }) },
	{ "noon", "Noonfall", "R", 5, "rain", "Light falls straight down, hot as noon.", up(2, { radius = 20, power = 1.35 }) },
	{ "radiant_dawn", "Daybreak Over the City", "G", 5, "cataclysm", "The sun rises over the district, far too fast. Every monster in it burns.", up(2, { power = 1.5, heals = true, healMul = 0.6 }) },
})
moves("choirwarden", {
	{ "note", "Stone Note", "Q", 1, "projectile", "One sharp note that hits like a stone.", { power = 1.05 } },
	{ "echo_step", "Echo Stride", "E", 2, "blink", "Step where your echo lands.", { radius = 6, power = 0.6 } },
	{ "dissonance", "Wrong Chord", "R", 2, "cone", "A wrong chord that shakes them.", { stun = 0.4 } },
	{ "battle_hymn", "Warden's Hymn", "T", 3, "aura", "Sing. Everyone near hits harder.", { allies = true, radius = 26, duration = 9 } },
	{ "great_chord", "Great Chord", "G", 3, "shockwave", "One great chord that throws everything back.", { radius = 20, knock = 45, power = 1.2 } },
	{ "lullaby", "Lullaby", "R", 4, "curse", "A slow song that makes them heavy and slow.", { slow = 0.4, slowFor = 4, weaken = true } },
	{ "keeper_canon", "Keeper's Round", "Q", 4, "barrage", "Six notes, sung one after another.", up(1, { count = 6, power = 1.2 }) },
	{ "song_wind", "Song on the Wind", "E", 4, "haste", "Your song makes everyone fast.", up(1, { allies = true, radius = 30, duration = 10 }) },
	{ "resonance", "Resonance", "R", 4, "chain", "A note that rings from monster to monster.", up(1, { chains = 6, power = 1.3 }) },
	{ "anthem", "Anthem", "G", 4, "aura", "A song every Hunter knows. Your whole team fights like heroes.", up(1, { allies = true, radius = 40, duration = 14, buffMul = 1.4 }) },
	{ "choir_wall", "Wall of Song", "E", 5, "wall", "A wall of sound they can't push through.", up(2, { duration = 8, knock = 30 }) },
	{ "requiem_ward", "Chorus Ward", "T", 5, "dome", "The chorus wraps your team in sound.", up(2, { duration = 8, heals = true, healMul = 0.5 }) },
	{ "crescendo_fall", "Falling Crescendo", "R", 5, "rain", "The song climbs, then falls on them like rain.", up(2, { radius = 20, stun = 0.5 }) },
	{ "the_last_note", "The Last Note", "G", 5, "cataclysm", "The choir holds its breath over the district. Then the last note lands.", up(2, { power = 1.5, stun = 1.4 }) },
})

return { groups = groups, sets = sets }
