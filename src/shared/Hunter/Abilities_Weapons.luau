--[[
	WEAPON ARTS (BitLeveling, ORIGINAL game content). Merged into Hunter/Abilities (see where it
	merges this file): { groups, sets }, rows in Abilities' own form ({ id, name, slot, tier,
	shape, desc, extras }), through the same formula as every other move.

	Every one of the ninety weapon families (Hunter/Weapons.FAMILIES) has two or three arts of
	its own: a Hunter of the family's class can use them only while a weapon of that family is
	in hand (ab.family; Abilities.usable takes the family in hand), at a rank of at least the
	art's tier. The A- and S-tier ones are a master's: they also need Weapon Mastery (a Hunter
	craft skill, Games/BitLeveling/Skills.luau). An art's ultimate is B-tier or higher.

	Ids are "wa_<family>_<slug>"; the loadout's filter has one group for them all, "Weapon Arts".
	Launchers (launch = true) and aerial finishers (aerial = true) are resolved by the server.
]]

local Weapons = require(script.Parent:WaitForChild("Weapons"))

-- "a Sword", "an Axe", "Twin Swords": what the loadout says to equip
local function called(name: string): string
	local last = string.match(name, "(%a+)$") or name
	if string.sub(last, -1) == "s" and string.sub(last, -2) ~= "us" then
		return name
	end
	return (if string.find("AEIOU", string.sub(name, 1, 1), 1, true) then "an " else "a ") .. name
end

local MASTERY = "sk_weapon_mastery"
local sets = {}
-- one family's arts: rows are { slug, name, slot, tier, shape, desc, extras }
local function arts(fam: string, element: string, rows: { any })
	local f = Weapons.FAMILIES[fam]
	assert(f, "no weapon family " .. fam)
	local out = {}
	for _, r in rows do
		local ex = table.clone(r[7] or {})
		if r[4] >= 5 and ex.unlock == nil then
			ex.unlock = MASTERY
		end
		table.insert(out, { "wa_" .. fam .. "_" .. r[1], r[2], r[3], r[4], r[5], r[6], ex })
	end
	table.insert(sets, {
		base = { class = "any", classes = { f.class }, family = fam, familyName = called(f.name), group = "weapon", element = element },
		rows = out,
	})
end

-- ══ FIGHTER ══════════════════════════════════════════════════════════════════
arts("sword", "physical", {
	{ "crescent", "Crescent Edge", "Q", 2, "slash", "A curved cut that's quick to recover.", {} },
	{ "riposte", "Riposte", "E", 3, "dash", "Step aside, then cut back in.", { power = 1.1 } },
	{ "oath", "Oath of Steel", "G", 5, "wave", "One long cut that runs down the street.", { size = 1.4, width = 6 } },
})
arts("katana", "physical", {
	{ "iaido", "Iaido Flash", "Q", 1, "slash", "Draw, cut and sheathe in one breath.", { power = 1.2 } },
	{ "moonstep", "Moon Shadow Step", "E", 4, "dash", "Pass straight through them, blade already out.", { power = 1.1 } },
	{ "blossom", "Quiet Blossom", "R", 5, "strike", "Six cuts so quick they look like one.", { hits = 6, element = "wind" } },
})
arts("odachi", "physical", {
	{ "reach", "Long Reach Cut", "Q", 2, "wave", "A cut that reaches twice as far as it should.", {} },
	{ "horizon", "Horizon Sweep", "R", 4, "cone", "Sweep the whole front in one long arc.", { power = 1.1 } },
})
arts("twinswords", "physical", {
	{ "rush", "Twin Rush", "Q", 1, "strike", "Four quick cuts, left and right.", { hits = 4 } },
	{ "crossing", "Crossing Blades", "R", 3, "orbit", "Spin with both blades out.", { duration = 2.5, radius = 11 } },
	{ "tempest", "Paired Tempest", "G", 5, "orbit", "Both blades become a storm around you.", { radius = 15, duration = 3.5 } },
})
arts("greatsword", "physical", {
	{ "arc", "Wide Arc", "Q", 2, "slash", "A slow, wide cut that clears the front.", { size = 1.2, power = 1.15 } },
	{ "colossus", "Colossus Cleave", "R", 4, "shockwave", "Bring it down so hard the street jumps.", { stun = 0.4, element = "earth" } },
	{ "skybreaker", "Skybreaker", "G", 6, "smite", "Leap up and bring the blade down on one foe.", { aerial = true, stun = 1 } },
})
arts("cleaver", "physical", {
	{ "chop", "Heavy Chop", "Q", 1, "strike", "Two heavy chops on whatever's closest.", { hits = 2, power = 1.1 } },
	{ "whirl", "Iron Whirl", "R", 3, "nova", "Swing it round you in one heavy circle.", {} },
})
arts("scythe", "void", {
	{ "reap", "Reaping Arc", "Q", 2, "slash", "A long, sweeping cut that hooks them in.", { arc = -0.3, pull = true } },
	{ "moon", "Half-Moon Sweep", "R", 4, "cone", "The blade sweeps a half-moon and drags them close.", { pull = true } },
	{ "gloaming", "Gloaming Arc", "G", 5, "nova", "One full turn of the blade, and the air goes dark.", { radius = 18 } },
})
arts("spear", "physical", {
	{ "jab", "Quick Jab", "Q", 1, "strike", "Two fast jabs at arm's length.", { hits = 2, range = 13 } },
	{ "vault", "Vaulting Strike", "E", 3, "leap", "Vault in and land spear first.", { aerial = true } },
})
arts("trident", "water", {
	{ "prongs", "Three-Prong Thrust", "Q", 2, "strike", "Three prongs, three quick thrusts.", { hits = 3 } },
	{ "tide", "Tide Sweep", "R", 3, "wave", "A thrust that sends a wave down the street.", { knock = 25 } },
	{ "whirlpool", "Whirlpool Spin", "G", 5, "implode", "Spin the trident and the street spins with it.", {} },
})
arts("axe", "physical", {
	{ "hew", "Hew", "Q", 1, "slash", "One honest, heavy chop.", { power = 1.1 } },
	{ "throw", "Returning Axe", "R", 3, "projectile", "Throw the axe; it comes back to your hand.", { splash = 6, power = 1.1 } },
	{ "timber", "Timber Fall", "G", 4, "smite", "Bring the axe down like a falling tree.", { stun = 0.6, element = "earth" } },
})
arts("axes", "physical", {
	{ "chop", "Twin Chop", "Q", 2, "strike", "Four chops, both axes at once.", { hits = 4 } },
	{ "cyclone", "Axe Cyclone", "R", 4, "orbit", "Spin with both axes out.", { duration = 2.5 } },
})
arts("greataxe", "physical", {
	{ "cleave", "Cleaving Arc", "Q", 3, "slash", "A heavy arc that bites deep.", { power = 1.2 } },
	{ "splitter", "Ground Splitter", "R", 4, "spikes", "Drive the axe in; the street splits in a line.", { element = "earth" } },
	{ "mountain", "Mountain Cleaver", "G", 6, "spikes", "One blow that opens the street to the far end.", { element = "earth", size = 1.3, width = 9 } },
})
arts("warhammer", "earth", {
	{ "fall", "Hammer Fall", "Q", 2, "smite", "Bring the hammer down on the nearest foe.", { stun = 0.4 } },
	{ "ring", "Shatter Ring", "R", 3, "shockwave", "Strike the ground; a ring of force breaks out.", { stun = 0.5 } },
	{ "quake", "Quakebringer", "G", 5, "shockwave", "Every swing shakes the ground for a block.", { size = 1.4, stun = 0.8 } },
})
arts("gauntlets", "physical", {
	{ "onetwo", "One-Two", "Q", 1, "strike", "A jab, then a straight right.", { hits = 2 } },
	{ "uppercut", "Uppercut", "Q", 3, "slash", "A rising punch that lifts them off the ground.", { range = 9, arc = 0.3, launch = true } },
	{ "comet", "Comet Fist", "R", 4, "wave", "Throw a punch; the force flies down the street.", { width = 5 } },
})
arts("falchion", "physical", {
	{ "slice", "Curved Slice", "Q", 1, "slash", "A quick slice with the curve of the blade.", {} },
	{ "crescent", "Falling Crescent", "E", 3, "leap", "Leap and come down edge first.", { aerial = true } },
	{ "gale", "Gale Edge", "R", 5, "wave", "A cut so fast the air keeps cutting.", { element = "wind", size = 1.3 } },
})

-- ══ TANKER ═══════════════════════════════════════════════════════════════════
arts("shield", "physical", {
	{ "counter", "Hard Counter", "Q", 2, "slash", "Turn a blow aside and hit back with the rim.", { stun = 0.5, power = 0.9 } },
	{ "guardup", "Guard Up", "T", 1, "ward", "Raise the shield and brace.", { duration = 5 } },
	{ "bastion", "Shield Bastion", "G", 5, "dome", "Lock the shield in place; light covers everyone near.", { element = "holy", radius = 22 } },
})
arts("buckler", "physical", {
	{ "punch", "Buckler Punch", "Q", 1, "strike", "Punch with the buckler, then the blade.", { hits = 2 } },
	{ "deflect", "Deflect", "T", 2, "ward", "Turn the next blows aside with a flick.", {} },
})
arts("towershield", "earth", {
	{ "push", "Wall Push", "E", 2, "dash", "Push forward behind the shield.", { knock = 60, guards = true, duration = 2 } },
	{ "line", "Shield Line", "T", 3, "dome", "Plant the shield; everyone behind it takes less.", {} },
	{ "fortress", "Walking Fortress", "G", 5, "taunt", "Every monster near must come at the wall.", { radius = 40 } },
})
arts("mace", "holy", {
	{ "flange", "Flange Strike", "Q", 1, "strike", "Two blows with the flanged head.", { hits = 2, stun = 0.2 } },
	{ "bell", "Bell Strike", "R", 3, "nova", "A blow that rings out and dazes everything near.", { stun = 0.6 } },
})
arts("hammer", "earth", {
	{ "anvil", "Anvil Drop", "Q", 2, "smite", "Drop the hammer on one foe like an anvil.", { stun = 0.3 } },
	{ "quake", "Hammer Quake", "R", 4, "shockwave", "Strike the street; it ripples out around you.", { stun = 0.5 } },
})
arts("flail", "physical", {
	{ "swing", "Chain Swing", "Q", 1, "slash", "A wide swing of the chain and head.", { arc = -0.2 } },
	{ "orbit", "Spiked Orbit", "R", 3, "orbit", "The head circles you, striking anything near.", { duration = 2.5 } },
})
arts("halberd", "physical", {
	{ "hook", "Hook and Pull", "Q", 2, "cone", "Hook them with the blade and drag them in.", { size = 0.7, pull = true } },
	{ "sweep", "Pole Sweep", "R", 3, "cone", "A long sweep that clears a half-circle.", { knock = 30 } },
	{ "gate", "Halberd Gate", "T", 4, "wall", "Plant it like a gate; the line behind takes less.", { guards = true, power = 0.5 } },
})
arts("glaive", "physical", {
	{ "spin", "Glaive Spin", "R", 2, "nova", "Spin the glaive around you once.", {} },
	{ "cleave", "Long Cleave", "Q", 3, "wave", "A long cut out to the end of the blade.", { size = 0.8 } },
})
arts("lance", "physical", {
	{ "couched", "Couched Charge", "E", 2, "dash", "Lance down, charge straight through.", { power = 1.2, knock = 50 } },
	{ "thunder", "Thundering Charge", "E", 5, "dash", "A charge that hits like a storm front.", { element = "lightning", size = 1.3, knock = 70 } },
})
arts("warpick", "physical", {
	{ "spike", "Pick Spike", "Q", 1, "strike", "One hard spike through the armor.", { hits = 1, power = 1.2, expose = true } },
	{ "plate", "Plate Breaker", "R", 3, "strike", "Two blows that leave its armor cracked.", { hits = 2, expose = true } },
})
arts("bardiche", "physical", {
	{ "chop", "Crescent Chop", "Q", 2, "slash", "A broad half-moon chop.", { power = 1.1 } },
	{ "sweep", "Watchman's Sweep", "R", 4, "cone", "Sweep the whole front clear.", {} },
})
arts("spikeshield", "physical", {
	{ "rush", "Spike Rush", "E", 1, "dash", "Charge with the spiked shield in front.", { knock = 30, guards = true, duration = 2 } },
	{ "thorns", "Thorn Guard", "T", 3, "ward", "Brace behind the spikes; blows land softer.", {} },
})
arts("roundshield", "physical", {
	{ "hatchet", "Shield and Hatchet", "Q", 1, "strike", "Block with one hand, chop with the other.", { hits = 2 } },
	{ "ring", "Shield Ring", "T", 2, "dome", "Lock shields with anyone near.", {} },
	{ "rampage", "Raider's Charge", "E", 4, "dash", "Shield first, axe after, through the line.", { knock = 45 } },
})
arts("warclub", "earth", {
	{ "swing", "Club Swing", "Q", 1, "slash", "One big, simple swing.", { power = 1.1, knock = 25 } },
	{ "root", "Root Smash", "R", 4, "eruption", "Smash the ground and it heaves them up.", { stun = 0.4 } },
})
arts("shieldspear", "physical", {
	{ "thrust", "Phalanx Thrust", "Q", 2, "lance", "Thrust past the shield's edge.", { size = 0.5, width = 3 } },
	{ "hold", "Hold Formation", "T", 3, "wall", "Shield and spear; the line behind takes less.", { guards = true, power = 0.5 } },
})

-- ══ ASSASSIN ═════════════════════════════════════════════════════════════════
arts("dagger", "physical", {
	{ "thrust", "Swift Thrust", "Q", 1, "strike", "Two quick thrusts before it can turn.", { hits = 2 } },
	{ "toss", "Knife Toss", "Q", 3, "projectile", "Flick the dagger out and catch it again.", { speed = 180 } },
	{ "vanish", "Vanishing Cut", "E", 5, "dash", "There, then behind it, then gone.", { element = "void", center = "target", power = 1.2 } },
})
arts("daggers", "physical", {
	{ "flurry", "Dual Flurry", "Q", 2, "strike", "Five cuts from two blades.", { hits = 5 } },
	{ "crossing", "Crossing Step", "E", 3, "dash", "Slip past and cut with both blades.", { center = "target" } },
})
arts("rapier", "physical", {
	{ "lunge", "Lunge", "Q", 1, "lance", "A long, straight lunge.", { size = 0.4, width = 2 } },
	{ "flying", "Flying Lunge", "E", 3, "dash", "Run and lunge in one motion.", { power = 1.2, width = 3 } },
	{ "points", "Hundred Points", "R", 5, "strike", "A blur of points, each one exact.", { hits = 8, element = "wind" } },
})
arts("sai", "physical", {
	{ "catch", "Prong Catch", "Q", 2, "strike", "Catch the blow on the prongs, then strike.", { hits = 2, stun = 0.3 } },
	{ "toss", "Twin Toss", "R", 3, "volley", "Throw both sai and a third from the belt.", {} },
})
arts("katar", "physical", {
	{ "punch", "Punch Blade", "Q", 1, "strike", "Three punches, each with a blade in it.", { hits = 3 } },
	{ "drive", "Piercing Drive", "E", 4, "dash", "Drive in fists first, straight to it.", { center = "target", power = 1.2 } },
})
arts("claws", "physical", {
	{ "rake", "Rake", "Q", 1, "strike", "Three quick rakes of the claws.", { hits = 3 } },
	{ "pounce", "Pounce", "E", 2, "leap", "Leap on it like a cat.", { aerial = true } },
	{ "frenzy", "Claw Frenzy", "R", 5, "strike", "Rake after rake until it falls back.", { hits = 7, knock = 20 } },
})
arts("whip", "physical", {
	{ "lash", "Lash", "Q", 1, "cone", "A crack of the whip across the front.", { size = 0.6 } },
	{ "coil", "Coil Pull", "R", 3, "cone", "Wrap them up and drag them close.", { pull = true } },
})
arts("chainblade", "physical", {
	{ "arc", "Chain Arc", "Q", 2, "slash", "The blade swings out wide on its chain.", { arc = -0.4 } },
	{ "reel", "Reeling Strike", "E", 3, "dash", "Throw the blade, then reel yourself in.", { center = "target" } },
})
arts("kusarigama", "physical", {
	{ "weight", "Weighted Chain", "Q", 2, "projectile", "Throw the weight; it knocks them flat.", { stun = 0.4 } },
	{ "reel", "Sickle Reel", "R", 4, "chain", "The chain wraps one foe, then the next.", { chains = 2 } },
})
arts("tanto", "physical", {
	{ "close", "Close Cut", "Q", 1, "strike", "One short cut from very close.", { hits = 1, power = 1.2 } },
	{ "shoulder", "Behind the Shoulder", "E", 4, "dash", "Slip round to its back and cut.", { center = "target", power = 1.2, element = "void" } },
})
arts("karambit", "physical", {
	{ "hook", "Hook Cut", "Q", 1, "strike", "Hook and cut, three times.", { hits = 3 } },
	{ "spiral", "Spiral Step", "E", 3, "dash", "Spin past them, blades out.", {} },
})
arts("hookswords", "physical", {
	{ "pair", "Hooked Pair", "Q", 2, "strike", "Hook the guard aside and cut.", { hits = 4 } },
	{ "linked", "Linked Swing", "R", 4, "orbit", "Link the hooks and swing them round as one.", { duration = 2.5 } },
})
arts("sickles", "physical", {
	{ "hook", "Twin Hook", "Q", 1, "strike", "Two hooked cuts.", { hits = 2 } },
	{ "wheel", "Sickle Wheel", "R", 3, "nova", "Spin with both sickles out.", {} },
	{ "eclipse", "Eclipse Dance", "G", 5, "chain", "Cut from shadow to shadow across the crowd.", { element = "void", chains = 5 } },
})
arts("shuriken", "physical", {
	{ "toss", "Star Toss", "Q", 1, "volley", "Three stars from a flick of the wrist.", {} },
	{ "storm", "Star Storm", "R", 4, "volley", "A spray of stars across the front.", { count = 5 } },
})
arts("tonfa", "physical", {
	{ "spin", "Tonfa Spin", "Q", 2, "strike", "Spin the tonfas and strike three times.", { hits = 3 } },
	{ "turn", "Guard Turn", "T", 2, "ward", "Lay the tonfas along your arms and turn blows.", {} },
})

-- ══ RANGER ═══════════════════════════════════════════════════════════════════
arts("bow", "physical", {
	{ "snap", "Snap Shot", "Q", 2, "projectile", "Draw and loose in a single motion.", { speed = 200, power = 1.1 } },
	{ "arc", "Arcing Shot", "R", 3, "projectile", "Loose high; it drops on them from above.", { splash = 6 } },
	{ "sky", "Sky Splitter", "G", 5, "lance", "An arrow that splits the sky in two.", { element = "wind", size = 1.4 } },
})
arts("longbow", "physical", {
	{ "draw", "Long Draw", "Q", 3, "lance", "Draw to the ear; it flies through them.", { size = 1.3 } },
	{ "plunge", "Plunging Arrow", "R", 4, "pillar", "Loosed straight up, it comes down hard.", {} },
})
arts("crossbow", "physical", {
	{ "burst", "Bolt Burst", "Q", 2, "volley", "Three bolts in quick succession.", {} },
	{ "heavy", "Heavy Bolt", "R", 3, "projectile", "A heavy bolt that knocks them back.", { knock = 40, power = 1.1 } },
})
arts("arbalest", "physical", {
	{ "siege", "Siege Bolt", "R", 4, "lance", "A bolt that goes through a whole line.", { size = 1.2 } },
	{ "breach", "Breaching Bolt", "G", 5, "lance", "One bolt that could punch through a wall.", { size = 1.5, width = 6 } },
})
arts("javelin", "physical", {
	{ "throw", "Javelin Throw", "Q", 1, "projectile", "Throw it hard and straight.", { power = 1.1 } },
	{ "skyfall", "Skyfall Javelin", "R", 4, "smite", "Throw it high; it falls on the target.", { aerial = true } },
})
arts("kunai", "physical", {
	{ "fan", "Kunai Fan", "Q", 1, "volley", "Three knives in a fan.", {} },
	{ "pin", "Pinning Kunai", "R", 3, "projectile", "A knife that pins it in place.", { stun = 0.6 } },
})
arts("chakram", "physical", {
	{ "ring", "Ring Throw", "Q", 2, "chain", "The ring bounces from foe to foe.", { chains = 2 } },
	{ "return", "Returning Ring", "R", 4, "chain", "It flies out, strikes three, and comes home.", { chains = 3 } },
	{ "sunwheel", "Sun Wheel Throw", "G", 5, "chain", "A blazing ring that won't stop bouncing.", { element = "holy", chains = 5 } },
})
arts("recurve", "physical", {
	{ "draw", "Quick Draw", "Q", 1, "projectile", "Draw and loose before they move.", { speed = 200 } },
	{ "volley", "Recurve Volley", "R", 3, "volley", "Three arrows, one smooth draw.", {} },
})
arts("compound", "physical", {
	{ "power", "Power Draw", "Q", 3, "projectile", "A full draw; the arrow hits like a hammer.", { speed = 200, power = 1.2 } },
	{ "cam", "Cam Shot", "R", 4, "lance", "A shot so fast it passes through a line.", {} },
})
arts("handbows", "physical", {
	{ "twin", "Twin Shot", "Q", 1, "volley", "One bolt from each hand.", { count = 2 } },
	{ "spray", "Bolt Spray", "R", 3, "volley", "Fire both crossbows until they're empty.", { count = 4 } },
	{ "dance", "Crossfire Roll", "E", 5, "dash", "Roll back and empty both crossbows.", { back = true, power = 1.2 } },
})
arts("sling", "earth", {
	{ "stone", "Stone Shot", "Q", 1, "projectile", "A stone, whirled and loosed.", { knock = 25 } },
	{ "skip", "Skipping Stone", "R", 3, "chain", "A stone that bounces from one to the next.", { chains = 3 } },
})
arts("boomerang", "wind", {
	{ "return", "Returning Throw", "Q", 1, "chain", "Out and back, hitting twice.", { chains = 1 } },
	{ "arc", "Wide Arc Throw", "R", 3, "chain", "A long curve through the crowd and home.", { chains = 3 } },
})
arts("throwingaxes", "physical", {
	{ "toss", "Axe Toss", "Q", 1, "projectile", "A hatchet thrown end over end.", { power = 1.15 } },
	{ "volley", "Hatchet Volley", "R", 3, "volley", "Three axes thrown in a fan.", {} },
	{ "rain", "Hatchet Rain", "G", 4, "rain", "Throw axes high until the sky is full of them.", {} },
})
arts("blowgun", "venom", {
	{ "dart", "Numbing Dart", "Q", 2, "projectile", "A dart that leaves it slow and sluggish.", { slow = 0.5, slowFor = 3 } },
	{ "cloud", "Dart Cloud", "R", 3, "field", "A puff of darts that keeps them stumbling.", { center = "front", range = 12, radius = 10, slow = 0.6, slowFor = 1 } },
})
arts("bolas", "physical", {
	{ "snare", "Bola Snare", "Q", 2, "projectile", "Tangle its legs from a distance.", { stun = 0.6 } },
	{ "spin", "Spinning Bolas", "R", 3, "chain", "The bolas wrap one foe, then another.", { chains = 2, stun = 0.3 } },
})

-- ══ MAGE ═════════════════════════════════════════════════════════════════════
arts("staff", "mana", {
	{ "pulse", "Staff Pulse", "Q", 1, "nova", "A pulse of mana from the staff's tip.", { size = 0.7 } },
	{ "ley", "Ley Line", "R", 3, "wave", "Draw a line of mana down the street.", {} },
	{ "channel", "Grand Channel", "G", 5, "lance", "Pour everything into one long beam.", { size = 1.4 } },
})
arts("wand", "mana", {
	{ "flick", "Wand Flick", "Q", 1, "projectile", "A quick spark from the wand.", { speed = 180 } },
	{ "fan", "Spark Fan", "R", 3, "volley", "A fan of sparks from a sweep of the wand.", { element = "lightning", count = 4 } },
})
arts("orb", "mana", {
	{ "shot", "Orb Shot", "Q", 2, "projectile", "The orb throws out a ball of itself.", { splash = 6 } },
	{ "lights", "Orbiting Lights", "T", 3, "orbit", "Small lights circle you and burn what comes close.", {} },
	{ "sun", "Small Sun", "G", 6, "meteor", "The orb grows into a sun, and drops.", { element = "fire" } },
})
arts("crystal", "mana", {
	{ "shard", "Crystal Shard", "Q", 1, "projectile", "A shard fired off the focus.", {} },
	{ "burst", "Crystal Burst", "R", 3, "nova", "The focus cracks with light around you.", {} },
})
arts("tome", "mana", {
	{ "pages", "Page Cut", "Q", 2, "volley", "Pages of light fly out like blades.", {} },
	{ "seal", "Written Seal", "R", 4, "curse", "A written seal that saps their strength.", { weaken = true } },
})
arts("codex", "mana", {
	{ "script", "Floating Script", "Q", 2, "projectile", "A line of script flies off the page.", {} },
	{ "chapter", "Chapter's End", "G", 5, "meteor", "The book slams shut and the sky answers.", {} },
})
arts("tablet", "mana", {
	{ "press", "Rune Press", "Q", 1, "smite", "Press a rune; light drops on the nearest foe.", {} },
	{ "ward", "Tablet Ward", "T", 3, "dome", "The tablet's runes spread into a shield.", {} },
})
arts("warfan", "wind", {
	{ "gust", "Fan Gust", "Q", 1, "wave", "A snap of the fan sends a blade of air.", {} },
	{ "typhoon", "Typhoon Fan", "R", 4, "field", "Sweep the fan and a whirlwind follows.", { pull = true } },
	{ "gale", "Ninefold Gale", "G", 6, "cone", "Nine sweeps of the fan, nine walls of wind.", { size = 1.6, knock = 60 } },
})
arts("spellblade", "mana", {
	{ "rune", "Runic Cut", "Q", 2, "slash", "A cut that leaves glowing runes behind.", {} },
	{ "dash", "Spell Edge Dash", "E", 3, "dash", "Dash through, the blade trailing mana.", {} },
	{ "inscription", "Final Inscription", "G", 5, "wave", "One cut of written light that splits the street.", { size = 1.6, width = 7 } },
})
arts("twinorbs", "mana", {
	{ "bolt", "Twin Orb Bolt", "Q", 1, "volley", "One bolt from each orb.", { count = 2 } },
	{ "pulse", "Binary Pulse", "R", 3, "nova", "The orbs circle and pulse together.", {} },
})
arts("prism", "holy", {
	{ "split", "Split Beam", "Q", 2, "volley", "A beam split three ways.", {} },
	{ "refract", "Refraction", "R", 4, "chain", "Light bends from foe to foe.", { chains = 3 } },
})
arts("hourglass", "earth", {
	{ "sand", "Slow Sand", "R", 2, "curse", "Turn the glass; time drags for them.", { weaken = true, slow = 0.5, slowFor = 3 } },
	{ "moment", "Stopped Moment", "T", 4, "haste", "For a moment, everything else is slow.", { element = "mana" } },
	{ "eternity", "Last Grain", "G", 5, "field", "Time stops in one spot; whatever is there is held.", { slow = 0.2, slowFor = 1 } },
})
arts("quill", "mana", {
	{ "ink", "Inkline", "Q", 1, "wave", "Draw a line in the air; it cuts.", {} },
	{ "signature", "Signature Strike", "R", 3, "smite", "Sign your name in light over the target.", {} },
})
arts("runegauntlet", "mana", {
	{ "punch", "Rune Punch", "Q", 1, "strike", "Two punches, each with a rune behind it.", { hits = 2 } },
	{ "glyph", "Glyph Fist", "E", 3, "dash", "Close the distance fist first.", {} },
})
arts("runestones", "earth", {
	{ "toss", "Rune Toss", "Q", 1, "projectile", "Throw a runestone; it bursts on impact.", { splash = 5 } },
	{ "circle", "Rune Circle", "R", 3, "field", "Lay the stones in a ring that burns what's inside.", { element = "mana" } },
})

-- ══ HEALER ═══════════════════════════════════════════════════════════════════
arts("censer", "holy", {
	{ "glow", "Lantern Glow", "Q", 1, "motes", "The lantern's light closes small wounds.", { size = 0.7 } },
	{ "flare", "Lantern Flare", "R", 3, "nova", "A flash of the lantern burns monsters close by.", {} },
	{ "vigil", "Long Vigil Light", "G", 5, "renew", "The lantern burns all night; wounds keep closing.", { radius = 30 } },
})
arts("thurible", "life", {
	{ "swing", "Thurible Swing", "Q", 1, "slash", "Swing the thurible in a bright arc.", { element = "holy" } },
	{ "haze", "Fragrant Haze", "T", 2, "renew", "A sweet haze that keeps mending.", {} },
})
arts("bell", "sound", {
	{ "tone", "Clear Tone", "Q", 1, "wave", "One clear ring that carries down the street.", {} },
	{ "peal", "Calming Peal", "T", 3, "cleanse", "A peal that steadies everyone who hears it.", {} },
})
arts("rod", "holy", {
	{ "tap", "Rod Tap", "Q", 1, "smite", "Tap the ground; light falls on the nearest foe.", {} },
	{ "mending", "Rod of Mending", "R", 3, "renew", "Plant the rod; health flows to everyone near.", { element = "life" } },
})
arts("scepter", "holy", {
	{ "ray", "Scepter Ray", "Q", 2, "lance", "A narrow ray of light from the scepter.", { size = 0.7 } },
	{ "ward", "Royal Ward", "T", 4, "dome", "Raise the scepter; light covers everyone near.", {} },
})
arts("crescent", "holy", {
	{ "light", "Crescent Light", "Q", 1, "projectile", "A sliver of moonlight flung at a foe.", {} },
	{ "bloom", "Moonlit Bloom", "R", 3, "renew", "Soft light that keeps healing those near you.", { element = "life" } },
})
arts("lotus", "life", {
	{ "petals", "Petal Shower", "Q", 2, "motes", "Petals of light drift down and mend.", {} },
	{ "ward", "Lotus Ward", "T", 3, "ward", "Close the petals around you.", {} },
	{ "garden", "Thousand-Petal Garden", "G", 5, "motes", "A garden of light opens under everyone near.", { radius = 34 } },
})
arts("sundisc", "holy", {
	{ "flash", "Sun Flash", "Q", 1, "nova", "The disc flashes; monsters close by are burned.", { size = 0.7 } },
	{ "noon", "Noon Beam", "R", 4, "lance", "The disc throws one beam of noon light.", {} },
})
arts("beads", "life", {
	{ "count", "Bead Count", "Q", 1, "motes", "Count the beads; each one mends a little.", {} },
	{ "circle", "Bead Circle", "T", 3, "renew", "The beads spin into a ring that mends.", {} },
})
arts("vessel", "holy", {
	{ "pour", "Pour Light", "Q", 1, "motes", "Pour light over everyone near.", {} },
	{ "overflow", "Overflow", "R", 4, "nova", "The vessel overflows; light heals and burns.", { heals = true, healMul = 0.5 } },
})
arts("dewwand", "water", {
	{ "drops", "Dew Drops", "Q", 1, "volley", "Three drops, hard as pearls.", {} },
	{ "mist", "Morning Mist", "T", 3, "renew", "A fine mist that mends whoever stands in it.", {} },
})
arts("harp", "sound", {
	{ "note", "Plucked Note", "Q", 1, "projectile", "One note, sharp enough to sting.", {} },
	{ "chord", "Healing Chord", "T", 2, "renew", "A chord that keeps everyone's wounds closing.", {} },
	{ "song", "Dawn Song", "G", 5, "motes", "A song that lifts everyone who hears it.", { element = "holy", radius = 32 } },
})
arts("featherfan", "wind", {
	{ "gust", "Feather Gust", "Q", 1, "wave", "A gust of feathers that cuts like glass.", {} },
	{ "lift", "Lifting Wind", "E", 2, "haste", "A wind at your back and your allies'.", { allies = true, radius = 22 } },
})
arts("mirror", "holy", {
	{ "flash", "Mirror Flash", "Q", 1, "smite", "Catch the light and throw it at a foe.", {} },
	{ "shell", "Mirror Shell", "T", 3, "dome", "A shell of reflected light over everyone near.", {} },
})
arts("parasol", "wind", {
	{ "spin", "Parasol Spin", "Q", 1, "slash", "Open it and spin; the edge cuts.", {} },
	{ "canopy", "Shade Canopy", "T", 2, "dome", "Open it wide; everyone under it is safe.", { element = "holy" } },
})

-- ══ A FALLEN MONARCH'S OWN: for any class, while what it left behind is held or worn (Hunter/Invasion/Regalia) ══
for _, set in (require(script.Parent:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any).MOVES do
	table.insert(sets, set)
end

return {
	groups = { { id = "weapon", name = "Weapon Arts", kind = "weapon" } },
	sets = sets,
}
