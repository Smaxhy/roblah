--[[
	A NEW MOVE AT EVERY RANK (BitLeveling, ORIGINAL game content). Merged into Hunter/Abilities
	the same way as Hunter/Abilities_Classes: { sets = { { base = {...}, rows = { ... } } } },
	rows in Abilities' own form ({ id, name, slot, tier, shape, desc, extras }).

	Every class gets three more moves at every rank, E to S: two for the Q, E, R or T slots and
	one ULTIMATE (G). They need no skill: reaching the rank opens them, so a rank up always
	brings something new to the bar. An ultimate is the class's big moment at that rank: a long
	wind-up, a huge release and a hit that shakes the screen (client/FxMoves gives every
	ultimate its own extra layers: a pillar of light while it gathers, a crown as it goes off, a
	quake where it lands and embers after; client/AbilitySfx gives it a riser, the class's own
	stinger and a boom).

	Healers' moves heal friends AND hurt foes (hit = a share of a hit), so a healer alone can
	still clear a room; a few bring the fallen back up (revive = true: server/HunterLive lifts
	downed Hunters and party members in reach).

	Never the System's skills, never the Shadow Monarch's, never the dead raised.
]]

local function class(id: string): any
	return { class = id, group = id, rankMove = true }
end

return {
	sets = {
		-- ── FIGHTER: heavy blades, big swings, the ground breaking ──
		{
			base = class("fighter"),
			rows = {
				-- E
				{ "pommel_jab", "Pommel Jab", "Q", 1, "strike", "A quick jab with the hilt. It flinches.", { element = "physical", hits = 1, stun = 0.25 } },
				{ "steady_feet", "Steady Feet", "T", 1, "ward", "Plant your feet and shrug off blows.", { element = "physical", duration = 4 } },
				{ "street_breaker", "Street Breaker", "G", 1, "shockwave", "Swing so hard the whole street shakes.", { element = "earth", radius = 16, stun = 0.5 } },
				-- D
				{ "hook_step", "Hook Step", "E", 2, "dash", "Swing round its side and cut as you pass.", { element = "physical", power = 1.05 } },
				{ "split_ground", "Split Ground", "R", 2, "spikes", "Drag the blade along the ground. Stone jumps up.", { element = "earth", range = 34 } },
				{ "tower_drop", "Tower Drop", "G", 2, "leap", "Jump as high as a house and land blade first.", { element = "earth", radius = 13, stun = 0.6, aerial = true } },
				-- C
				{ "double_cleave", "Double Cleave", "Q", 3, "slash", "Two wide cuts, one back and one forth.", { element = "physical", power = 1.15, arc = 0.05 } },
				{ "rally_beat", "Rally Beat", "T", 3, "aura", "Shout a beat. Everyone near swings harder.", { element = "physical", allies = true, radius = 24 } },
				{ "blazing_comet", "Blazing Comet", "G", 3, "meteor", "Leap to the sky and fall like a comet.", { element = "fire", radius = 15, burn = 0.25 } },
				-- B
				{ "lion_pounce", "Lion Pounce", "E", 4, "leap", "Spring onto the biggest one and knock it flat.", { element = "physical", stun = 0.5, power = 1.1 } },
				{ "grinding_spin", "Grinding Spin", "R", 4, "orbit", "Spin with the blade low. It grinds through them.", { element = "physical", radius = 12, duration = 3 } },
				{ "titan_breaker", "Titan Breaker", "G", 4, "shockwave", "Hit the ground so hard it lifts and falls back.", { element = "earth", radius = 22, stun = 0.9, power = 1.1 } },
				-- A
				{ "hundred_cuts", "Hundred Cuts", "Q", 5, "strike", "So many cuts it looks like one long flash.", { element = "physical", hits = 5 } },
				{ "warlord_stance", "Warlord Stance", "T", 5, "ward", "Stand like iron and get your breath back.", { element = "earth", duration = 6, heals = true, healMul = 0.45 } },
				{ "red_horizon", "Red Horizon", "G", 5, "wave", "One huge swing sends a wall of fire down the street.", { element = "fire", width = 10, range = 60, burn = 0.3 } },
				-- S
				{ "storm_charge", "Storm Charge", "E", 6, "dash", "Charge so fast the air cracks behind you.", { element = "lightning", range = 44, stun = 0.4 } },
				{ "mountain_splitter", "Mountain Splitter", "R", 6, "spikes", "Cut the ground open as far as a block.", { element = "earth", range = 60, width = 9, stun = 1 } },
				{ "world_cleaver", "World Cleaver", "G", 6, "cone", "One swing that cuts through all in front of you.", { element = "physical", range = 38, arc = 0.25, power = 1.3, knock = 50 } },
			},
		},
		-- ── MAGE: bolts, storms, stars from the sky ──
		{
			base = class("mage"),
			rows = {
				-- E
				{ "spark_dart", "Spark Dart", "Q", 1, "projectile", "A tiny bolt that jumps from your finger.", { element = "lightning", speed = 170, stun = 0.15 } },
				{ "glimmer_ward", "Glimmer Ward", "T", 1, "ward", "A thin skin of mana that softens blows.", { element = "mana", duration = 5 } },
				{ "little_star", "Little Star", "G", 1, "meteor", "Call a small star of mana down on one spot.", { element = "mana", radius = 12 } },
				-- D
				{ "spell_skip", "Spell Skip", "E", 2, "blink", "Skip a few steps away. A small burst stays behind.", { element = "mana", back = true, radius = 7, slow = 0.5, slowFor = 1.5 } },
				{ "frost_lattice", "Frost Lattice", "R", 2, "field", "A web of frost on the ground slows all inside.", { element = "frost", slow = 0.5, slowFor = 1 } },
				{ "ember_rain", "Ember Rain", "G", 2, "rain", "Hot sparks rain down on one wide spot.", { element = "fire", radius = 16, burn = 0.2 } },
				-- C
				{ "prism_bolts", "Prism Bolts", "Q", 3, "volley", "Four bolts, each a different colour.", { element = "mana", count = 4, arc = 0.6 } },
				{ "gravity_knot", "Gravity Knot", "R", 3, "implode", "Tie the air in a knot. Monsters are pulled in.", { element = "void", stun = 0.3 } },
				{ "thunder_crown", "Thunder Crown", "G", 3, "storm", "Storm clouds crown the street and strike.", { element = "lightning", radius = 22, stun = 0.2 } },
				-- B
				{ "glacier_spear", "Glacier Spear", "Q", 4, "lance", "A spear of ice that flies through the whole line.", { element = "frost", slow = 0.6, slowFor = 2 } },
				{ "mana_mirror", "Mana Mirror", "T", 4, "dome", "A dome of mirrors turns blows from your team.", { element = "mana", radius = 20 } },
				{ "sky_furnace", "Sky Furnace", "G", 4, "meteor", "The sky opens and pours fire on one huge spot.", { element = "fire", radius = 20, burn = 0.35, power = 1.1 } },
				-- A
				{ "void_needle", "Void Needle", "Q", 5, "projectile", "A dark needle that pops into a small black hole.", { element = "void", splash = 9, speed = 160 } },
				{ "storm_weave", "Storm Weave", "R", 5, "chain", "Lightning leaps five times from foe to foe.", { element = "lightning", chains = 5, jump = 20 } },
				{ "frozen_world", "Frozen World", "G", 5, "nova", "Everything near you freezes still for a moment.", { element = "frost", radius = 26, stun = 1.2, power = 1.1 } },
				-- S
				{ "astral_walk", "Astral Walk", "E", 6, "blink", "Step through the stars and land in a burst.", { element = "mana", range = 34, radius = 10, stun = 0.4 } },
				{ "solar_ray", "Solar Ray", "R", 6, "lance", "A beam as hot and bright as the sun.", { element = "fire", size = 1.5, burn = 0.3 } },
				{ "grand_arcanum", "Grand Arcanum", "G", 6, "storm", "Every spell you know falls from a giant rune.", { element = "mana", radius = 28, power = 1.2 } },
			},
		},
		-- ── ASSASSIN: fast cuts, shadows, venom ──
		{
			base = class("assassin"),
			rows = {
				-- E
				{ "quick_nick", "Quick Nick", "Q", 1, "strike", "Two tiny cuts, too fast to see.", { element = "physical", hits = 2 } },
				{ "side_step", "Side Step", "E", 1, "blink", "Duck aside, out of its reach.", { element = "wind", back = true, range = 14 } },
				{ "shadow_frenzy", "Shadow Frenzy", "G", 1, "chain", "Dart from one foe to the next, and the next.", { element = "void", chains = 3, jump = 16 } },
				-- D
				{ "poison_fan", "Poison Fan", "R", 2, "volley", "A fan of four darts dipped in venom.", { element = "venom", count = 4, burn = 0.2 } },
				{ "veil_step", "Veil Step", "T", 2, "haste", "Go quiet and quick. Nothing keeps up.", { element = "void" } },
				{ "night_bloom", "Night Bloom", "G", 2, "nova", "Dark petals burst out of you and cut all around.", { element = "void", radius = 15 } },
				-- C
				{ "fang_feint", "Fang Feint", "Q", 3, "strike", "Fake one way, cut the other. It's left open.", { element = "physical", hits = 2, expose = true } },
				{ "ghost_dash", "Ghost Dash", "E", 3, "dash", "Pass right through them like a ghost.", { element = "void", power = 1.1 } },
				{ "thousand_needles", "Thousand Needles", "G", 3, "volley", "A cloud of needles flies out all at once.", { element = "venom", count = 10, arc = 0.4, burn = 0.2 } },
				-- B
				{ "mark_of_dusk", "Mark of Dusk", "R", 4, "curse", "Mark it. Every blow after lands deeper.", { element = "void", expose = true } },
				{ "smoke_double", "Smoke Double", "T", 4, "ward", "A smoke copy of you takes the hits.", { element = "void", duration = 5 } },
				{ "eclipse_waltz", "Eclipse Waltz", "G", 4, "orbit", "Spin through the crowd in a ring of dark blades.", { element = "void", radius = 12, duration = 3.5 } },
				-- A
				{ "viper_bite", "Viper Bite", "Q", 5, "strike", "One fast bite of venom.", { element = "venom", hits = 2, burn = 0.35 } },
				{ "moon_step", "Moon Step", "E", 5, "dash", "Appear above it and drop, blades first.", { element = "void", center = "target", range = 36, width = 3, aerial = true, power = 1.15 } },
				{ "silent_storm", "Silent Storm", "G", 5, "chain", "Seven foes, seven cuts, and not a sound.", { element = "void", chains = 7, jump = 22, power = 1.15 } },
				-- S
				{ "black_lotus", "Black Lotus", "R", 6, "implode", "A dark flower opens and pulls them to its heart.", { element = "void", stun = 0.5 } },
				{ "phantom_veil", "Phantom Veil", "T", 6, "haste", "So fast you leave copies of yourself.", { element = "wind" } },
				{ "last_midnight", "Last Midnight", "G", 6, "strike", "Eight cuts land at once as the clock strikes.", { element = "void", hits = 8, power = 1.3, expose = true } },
			},
		},
		-- ── TANKER: shields, stone, holding the line ──
		{
			base = class("tanker"),
			rows = {
				-- E
				{ "shield_shove", "Shield Shove", "Q", 1, "slash", "Shove them back with the flat of your shield.", { element = "physical", knock = 30 } },
				{ "thick_skin", "Thick Skin", "T", 1, "ward", "Tense up. Blows bounce off.", { element = "earth", duration = 5 } },
				{ "stand_firm", "Stand Firm", "G", 1, "taunt", "Shout so they all come at you, and hold.", { element = "physical", radius = 26, allies = true } },
				-- D
				{ "wall_rush", "Wall Rush", "E", 2, "dash", "Run in shield first. Nothing gets past.", { element = "physical", knock = 40, guards = true, duration = 2 } },
				{ "stone_stomp", "Stone Stomp", "R", 2, "shockwave", "Stamp down. The ground throws them back.", { element = "earth", radius = 14, stun = 0.4 } },
				{ "stone_rampart", "Stone Rampart", "G", 2, "dome", "A dome of stone rises over the whole team.", { element = "earth", radius = 20 } },
				-- C
				{ "anvil_blow", "Anvil Blow", "Q", 3, "strike", "One heavy blow, like a hammer on an anvil.", { element = "earth", hits = 1, stun = 0.5, power = 1.1 } },
				{ "guardian_glow", "Guardian Glow", "T", 3, "dome", "A soft gold shield over everyone near.", { element = "holy", radius = 18 } },
				{ "quake_call", "Quake Call", "G", 3, "shockwave", "Call the ground up. The street rolls like a wave.", { element = "earth", radius = 24, stun = 0.8 } },
				-- B
				{ "iron_challenge", "Iron Challenge", "R", 4, "taunt", "Hit your shield. Every monster near looks at you.", { element = "physical", power = 1.2 } },
				{ "boulder_roll", "Boulder Roll", "E", 4, "dash", "Curl behind your shield and roll right through.", { element = "earth", knock = 55 } },
				{ "fortress_dome", "Fortress Dome", "G", 4, "dome", "A fortress of light nothing breaks for a while.", { element = "holy", radius = 26 } },
				-- A
				{ "gate_slam", "Gate Slam", "Q", 5, "strike", "Slam into it like a battering ram.", { element = "earth", hits = 1, stun = 0.8, power = 1.15, job = "build" } },
				{ "lion_heart", "Lion Heart", "T", 5, "ward", "Roar and stand. You heal as you hold.", { element = "holy", duration = 6, heals = true, healMul = 0.5 } },
				{ "wall_of_titans", "Wall of Titans", "G", 5, "taunt", "They all come at you, and bounce right off.", { element = "earth", radius = 44, stun = 0.8, allies = true } },
				-- S
				{ "crushing_weight", "Crushing Weight", "R", 6, "implode", "Press down with mana. They're pulled flat.", { element = "earth", stun = 0.6 } },
				{ "hero_landing", "Hero Landing", "E", 6, "leap", "Land in front of your team in a ring of light.", { element = "holy", stun = 0.8, radius = 12 } },
				{ "unbroken_sky", "Unbroken Sky", "G", 6, "dome", "A sky of light covers your team. They heal under it.", { element = "holy", radius = 30, heals = true, healMul = 0.5 } },
			},
		},
		-- ── RANGER: far shots, rains of arrows, the wind ──
		{
			base = class("ranger"),
			rows = {
				-- E
				{ "swift_loose", "Swift Loose", "Q", 1, "projectile", "Draw and loose in one breath.", { element = "physical", speed = 190 } },
				{ "bird_step", "Bird Step", "T", 1, "haste", "Light as a bird, quick as the wind.", { element = "wind" } },
				{ "arrow_shower", "Arrow Shower", "G", 1, "rain", "Arrows fall like rain on one spot.", { element = "physical", radius = 13 } },
				-- D
				{ "fork_arrow", "Fork Arrow", "R", 2, "volley", "One arrow that splits in three in the air.", { element = "physical", count = 3, arc = 0.75 } },
				{ "wind_vault", "Wind Vault", "E", 2, "leap", "Vault high on a gust and land far off.", { element = "wind", range = 30 } },
				{ "hawk_storm", "Hawk Storm", "G", 2, "volley", "Seven arrows, fast as diving hawks.", { element = "wind", count = 7, arc = 0.5 } },
				-- C
				{ "fire_arrow", "Fire Arrow", "Q", 3, "projectile", "An arrow tipped with fire.", { element = "fire", burn = 0.3, splash = 6 } },
				{ "eagle_focus", "Eagle Focus", "T", 3, "aura", "Breathe slow. Every shot hits harder.", { element = "wind" } },
				{ "thunder_arrow", "Thunder Arrow", "G", 3, "lance", "One arrow becomes lightning down the line.", { element = "lightning", size = 1.4, stun = 0.4 } },
				-- B
				{ "snare_volley", "Snare Volley", "R", 4, "volley", "Arrows with nets that slow what they hit.", { element = "physical", count = 4, slow = 0.5, slowFor = 2.5 } },
				{ "cliff_leap", "Cliff Leap", "E", 4, "leap", "Leap up and shoot straight down.", { element = "wind", aerial = true } },
				{ "storm_of_arrows", "Storm of Arrows", "G", 4, "storm", "For five seconds, arrows never stop falling.", { element = "physical", radius = 22 } },
				-- A
				{ "rail_shot", "Rail Shot", "Q", 5, "lance", "One shot so fast it goes through the line.", { element = "lightning", size = 1.6 } },
				{ "wind_cloak", "Wind Cloak", "T", 5, "ward", "A coat of wind pushes blows aside.", { element = "wind", duration = 6 } },
				{ "phoenix_arrow", "Phoenix Arrow", "G", 5, "meteor", "An arrow of fire turns into a great bird and dives.", { element = "fire", radius = 18, burn = 0.3, power = 1.1 } },
				-- S
				{ "chain_arrow", "Chain Arrow", "R", 6, "chain", "One arrow jumps from foe to foe like lightning.", { element = "lightning", chains = 5, jump = 22 } },
				{ "sky_step", "Sky Step", "E", 6, "leap", "Walk up the wind and land far away.", { element = "wind", range = 42, radius = 10 } },
				{ "sky_breaker", "Sky Breaker", "G", 6, "volley", "Twelve lightning arrows at once.", { element = "lightning", count = 12, arc = 0.35, power = 1.2 } },
			},
		},
		-- ── HEALER: mend friends, burn foes, lift the fallen ──
		{
			base = class("healer"),
			rows = {
				-- E
				{ "small_mend", "Small Mend", "Q", 1, "motes", "A little light that closes small cuts.", { element = "life", radius = 16, hit = 0.25 } },
				{ "light_tap", "Light Tap", "R", 1, "smite", "Tap the nearest foe with a sting of light.", { element = "holy" } },
				{ "morning_light", "Morning Light", "G", 1, "renew", "Soft light heals your team and stings monsters.", { element = "holy", radius = 24, hit = 0.45 } },
				-- D
				{ "calm_water", "Calm Water", "T", 2, "cleanse", "Cool water washes off slows and fear.", { element = "water" } },
				{ "helping_wind", "Helping Wind", "E", 2, "haste", "A warm wind. Everyone near moves quicker.", { element = "wind", allies = true, radius = 22 } },
				{ "spring_rain", "Spring Rain", "G", 2, "renew", "Warm rain keeps healing all under it.", { element = "water", radius = 30, hit = 0.45 } },
				-- C
				{ "halo_toss", "Halo Toss", "Q", 3, "projectile", "Throw a ring of light at a foe.", { element = "holy", splash = 6 } },
				{ "healing_bloom", "Healing Bloom", "R", 3, "pillar", "Flowers burst up. They heal friends and hit foes.", { element = "life", heals = true, healMul = 0.6 } },
				{ "bright_choir", "Bright Choir", "G", 3, "motes", "Light sings. Friends heal and monsters burn.", { element = "holy", radius = 34, hit = 0.6 } },
				-- B
				{ "guardian_wings", "Guardian Wings", "T", 4, "dome", "Wings of light fold over your team.", { element = "holy", radius = 22 } },
				{ "sun_step", "Sun Step", "E", 4, "blink", "Step through light. It flashes where you land.", { element = "holy", radius = 8, stun = 0.3 } },
				{ "second_chance", "Second Chance", "G", 4, "motes", "Light lifts every fallen friend back up.", { element = "life", radius = 36, hit = 0.5, revive = true } },
				-- A
				{ "dawn_needle", "Dawn Needle", "Q", 5, "lance", "A thin beam of morning light.", { element = "holy" } },
				{ "life_wave", "Life Wave", "R", 5, "nova", "A wave of life rolls out. Friends heal, foes reel.", { element = "life", heals = true, healMul = 0.6, radius = 20 } },
				{ "dawn_sanctum", "Dawn Sanctum", "G", 5, "field", "A ring of dawn. Friends heal inside, foes burn.", { element = "holy", center = "self", radius = 20, heals = true, healMul = 0.8 } },
				-- S
				{ "wing_step", "Wing Step", "E", 6, "leap", "Fly in on wings of light and land softly.", { element = "holy", radius = 11, stun = 0.4 } },
				{ "endless_ward", "Endless Ward", "T", 6, "dome", "A ward of light holds the whole team.", { element = "holy", radius = 26 } },
				{ "rebirth", "Rebirth", "G", 6, "renew", "Light floods the room. The fallen rise; all heal.", { element = "life", radius = 40, hit = 0.6, revive = true, cleanse = true } },
			},
		},
	},
}
